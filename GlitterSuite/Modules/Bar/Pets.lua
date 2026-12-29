local _, Suite = ...
Suite:RegisterFile("Bar", function(...)
local GlitterCore = Suite.core
local addon,G=...
local intervals={Sometimes={180,420},Rarely={900,1800}}
local moments={
 HUNTER={
  "wraps both arms around %s and gets a very wet nose to the cheek.",
  "pats the ground. %s sits on a boot instead.",
  "smiles at %s. A head tilts hopefully toward the treat bag.",
  "cheers for %s, who takes a proud little victory lap.",
  "tells %s who's the favorite and gets a nudge for scratches.",
  "crouches for a cuddle with %s and nearly gets knocked over.",
  "waves %s over. A blur races past and doubles back.",
  "thanks %s for standing guard. Apparently payment is due in snacks.",
 },
 WARLOCK={
  "smiles at %s. Suspicious eyes narrow in response.",
  "salutes %s and receives a disappointing performance review.",
  "bows to %s. The demon bows even lower. Apparently it's a competition.",
  "hugs %s. The demon checks for witnesses before hugging back.",
  "pats %s on the head. The demon mutters something about the contract.",
  "cheers for %s. Three bows later, the demon still expects more applause.",
  "waves at %s. The demon checks behind itself before waving back.",
  "thanks %s for the help and receives an itemized bill.",
 },
}
-- A summoned pet need not be within duel range. Never consume a scheduled
-- moment until both units are ready and the pet's name is available.
local function readyPet()
 if InCombatLockdown() or UnitAffectingCombat("player") then return nil,"Player in combat" end
 if not UnitExists("pet") then return nil,"No active pet" end
 if UnitAffectingCombat("pet") then return nil,"Pet in combat" end
 if UnitIsDeadOrGhost("player") then return nil,"Player is dead" end
 if UnitIsDeadOrGhost("pet") then return nil,"Pet is dead" end
 if IsMounted() then return nil,"Mounted" end
 if UnitOnTaxi("player") then return nil,"On a flight path" end
 local name=UnitName("pet")
 if not name or name=="" then return nil,"Waiting for pet name" end
 return name
end

function G.initPets(d)
 local class=select(2,UnitClass("player"))
 local pool=moments[class]
 if not pool then return end
 local prefix=class=="WARLOCK" and "Glitter Lock" or "Glitter Hunter"
 -- Previous builds did not ask to share on normal gameplay input.
 if not intervals[d.petInputFrequency] then d.petInputFrequency="Never" end
 local clock=CreateFrame("Frame")
 local keys,hooked,queued,left,blocked,attempt
 local elapsed=0
 local function clear()
  queued=nil
  if keys then keys:Hide() end
 end
 local function schedule()
  clear()
  local range=intervals[d.petInputFrequency]
  left=range and math.random(range[1],range[2])
  elapsed=0
 end
 local history={}
 local function line(name,preview)
  local choices=class=="WARLOCK" and G.demonMoments() or pool
  if preview and choices~=pool then return choices[math.random(#choices)]:format(name) end
  if choices==pool then
   local last=history[pool]
   local i=math.random(#pool-(last and 1 or 0))
   if last and i>=last then i=i+1 end
   history[pool]=i
   return pool[i]:format(name)
  end
  -- Keep a separate shuffled deck for each demon, even across summons.
  local deck=history[choices] or {}
  history[choices]=deck
  if #deck==0 then
   for i=1,#choices do
    local j=math.random(i)
    deck[i]=deck[j]
    deck[j]=i
   end
   if deck[#deck]==deck.last then
    local j=math.random(#deck-1)
    deck[j],deck[#deck]=deck[#deck],deck[j]
   end
  end
  deck.last=table.remove(deck)
  return choices[deck.last]:format(name)
 end
 local function eligible()
  if UnitIsAFK("player") then return nil,"Away" end
  return readyPet()
 end
 local function current()
  return queued and GetTime()<queued.expires and eligible()==queued.name
   and UnitGUID("pet")==queued.id
 end
 local function stop()
  blocked=true
  clear()
  clock:SetScript("OnUpdate",nil)
 end
 local function send(text)
  local api=C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage
  attempt={text=text,time=GetTime()}
  local ok=pcall(api,text,"EMOTE")
  if not ok and not blocked then stop() end
 end
 local function input()
  if not queued then return end
  if not current() then schedule() return end
  local focus=GetCurrentKeyBoardFocus or GetCurrentKeyboardFocus
  if focus and focus() then return end
  if ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow() then return end
  local text=queued.text
  schedule() -- Consume before sending, even if another input arrives immediately.
  send(text)
 end
 local function arm()
  if not keys then
   keys=CreateFrame("Frame")
   keys:Hide()
   if keys.SetPropagateKeyboardInput then
    keys:EnableKeyboard(true)
    keys:SetPropagateKeyboardInput(true)
    keys:SetScript("OnKeyDown",function(_,key)
     if key=="ENTER" or key=="ESCAPE" or key=="SLASH" then return end
     if not key:match("SHIFT$") and not key:match("CTRL$") and not key:match("ALT$") then input() end
    end)
   end
  end
  if not hooked and WorldFrame and WorldFrame.HookScript then
   WorldFrame:HookScript("OnMouseDown",input)
   hooked=true
  end
  if keys.SetPropagateKeyboardInput then keys:Show() end
 end
 local function tick(_,dt)
  elapsed=elapsed+dt
  if elapsed<.25 then return end
  local step=elapsed
  elapsed=0
  if queued then
   if not current() then schedule() end
   return
  end
  local name=eligible()
  if not name then return end
  left=left-step
  if left>0 then return end
  local id=UnitGUID("pet")
  if not id then return end
  queued={name=name,id=id,text=line(name),expires=GetTime()+60}
  arm()
 end
 for _,event in ipairs({"PLAYER_REGEN_DISABLED","PLAYER_LEAVING_WORLD","ADDON_ACTION_BLOCKED","ADDON_ACTION_FORBIDDEN","CHAT_MSG_EMOTE"}) do
  clock:RegisterEvent(event)
 end
 clock:SetScript("OnEvent",function(_,event,a,b,...)
  if event=="PLAYER_REGEN_DISABLED" or event=="PLAYER_LEAVING_WORLD" then
   if queued then schedule() end
  elseif attempt and GetTime()-attempt.time<5 then
   if event=="CHAT_MSG_EMOTE" then
    local guid=select(10,...)
    if issecretvalue and (issecretvalue(a) or issecretvalue(guid)) then return end
    if guid==UnitGUID("player") and type(a)=="string" and a:find(attempt.text,1,true) then attempt.seen=true end
   elseif a==addon and tostring(b):find("SendChatMessage",1,true) and not blocked then stop() end
  end
 end)
 function G.petStatus()
  if blocked then return "Sending paused for this session" end
  if not left then return "Automatic moments off" end
  if queued then return "Ready! Press a movement key or click in the world." end
  local name,why=eligible()
  if not name then return "Paused: "..why end
  local n=math.ceil(left)
  return ("Next moment in %d:%02d"):format(math.floor(n/60),n%60)
 end
 function G.petResult()
  if not attempt then return "No emotes attempted yet." end
  return attempt.seen and "Emote seen in chat" or "Emote attempted, chat unconfirmed"
 end
 function G.nextPetSoon()
  if left and not queued then left=math.min(10,left) end
 end
 function G.testPet()
  local name,why=readyPet()
  print(prefix.."   "..(name and (UnitName("player").." "..line(name,true)) or why))
 end
 function G.sendPet()
  if blocked then return end
  local name,why=eligible()
  if not name then print(prefix.."   "..why) return end
  local text=current() and queued.text or line(name)
  schedule()
  send(text)
 end
 local function sync()
  schedule()
  clock:SetScript("OnUpdate",left and not blocked and tick or nil)
 end
 sync()
 return sync
end

end)
