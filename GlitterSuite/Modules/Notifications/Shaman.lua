local _, Suite = ...
Suite:RegisterFile("Notifications", function(...)
local GlitterCore = Suite.core
local _,G=...
-- Forever ranks in descending order. Offer one button per learned spell.
local shields={{10432,10431,8134,945,905,325,324},{408510},{408514}}
local weapons={
 {16362,10486,8235,8232},{16342,16341,16339,8030,8027,8024},
 {16356,16355,10456,8038,8033},{16316,16315,16314,10399,8019,8018,8017},
}
local shieldIDs={}
for _,group in ipairs(shields) do for _,id in ipairs(group) do shieldIDs[id]=true end end
local function learned(groups)
 local result={}
 local known=G.knows
 if known then
  for _,group in ipairs(groups) do
   for _,id in ipairs(group) do
    if known(id) then result[#result+1]=id break end
   end
  end
 end
 return result
end
local function duration(left)
 if not left then return "Active" end
 local n=math.max(0,math.ceil(left))
 return ("%d:%02d"):format(math.floor(n/60),n%60)
end
local function shieldState()
 local auras=G.auras("player")
 if not auras then return nil end
 for _,a in ipairs(auras) do
  if shieldIDs[a.spellId] or a.name=="Water Shield" or a.name=="Lightning Shield" or a.name=="Earth Shield" then
   return true,a.expirationTime and a.expirationTime>0 and a.expirationTime-GetTime() or nil,a.name,a.icon,a.applications
  end
 end
 return false
end
local function weaponState()
 if G.weaponEquipped(16)~=true then return nil,nil,"No known main-hand weapon" end
 local active,ms=G.imbue(16)
 return active,type(ms)=="number" and ms>0 and ms/1000 or nil
end
local function totemState()
 if not GetTotemInfo then return "Totems --",{"Totem information unavailable."} end
 local lines={}
 local first
 for i=1,4 do
  local active,name,start,seconds,icon=GetTotemInfo(i)
  if active and name and name~="" then
   local left=start and seconds and seconds>0 and start+seconds-GetTime() or nil
   if not left or left>0 then
    lines[#lines+1]=name.."   "..duration(left)
    first=first or icon
   end
  end
 end
 return "Totems "..#lines.."/4",#lines>0 and lines or {"No active totems."},first
end

function G.attachShaman(d,tab)
 local shield=tab("showShield","center","Elemental shield","Spell_Nature_LightningShield")
 local weapon=tab("showImbue","center","Main-hand imbue","Spell_Nature_Cyclone")
 local totems=tab("showTotems","center","Active totems","Spell_Nature_StoneClawTotem")
 local shieldList,weaponList
 local warned={}
 local function soon(key,seconds,text,ready,canCast)
  if not seconds or seconds>30 or seconds<=0 or not d.shamSoon or not d.alerts then warned[key]=nil
  elseif ready and d.shamSoon and not warned[key] then
   warned[key]=true
   if not canCast then G.alert(key,text.."   "..duration(seconds).." left.") end
  end
 end
 local function update()
  local active,left,name,art,n=shieldState()
  local imbued,remaining,reason=weaponState()
  local shieldText=active and duration(left) or (active==false and "Missing" or "--")
  if active and n and n>0 then shieldText=n.." • "..shieldText end
  shield(shieldText,{name or "Elemental shield",n and n>0 and ("Charges   "..n) or nil},art)
  weapon(imbued and duration(remaining) or reason or (imbued==false and "Missing" or "--"),{"Main hand",reason or (imbued and "Imbue active" or "No imbue detected")},
   G.read(GetInventoryItemTexture,"player",16))
  -- Totem display belongs to Glitter Bar, not the notification scan.
  if InCombatLockdown() then return end
  local ready=d.alerts and not UnitIsDeadOrGhost("player")
  local shieldFading=ready and d.shamSoon and left and left>0 and left<=30
  local imbueFading=ready and d.shamSoon and remaining and remaining>0 and remaining<=30
  G.buffChoice("shield",shieldFading and "Shield fading" or "Choose a Shield","Spell_Nature_LightningShield",shieldList,ready and ((d.shieldAlert and active==false) or shieldFading),d)
  G.buffChoice("imbue",imbueFading and "Weapon imbue fading" or "Choose a Weapon Imbue","Spell_Nature_Cyclone",weaponList,ready and ((d.imbueAlert and imbued==false) or imbueFading),d)
  soon("shieldSoon",left,name or "Shield",ready,#shieldList>0)
  soon("imbueSoon",remaining,"Main-hand imbue",ready,#weaponList>0)
 end
 local function learn()
  shieldList,weaponList=learned(shields),learned(weapons)
 end
 learn()
 local events=CreateFrame("Frame")
 for _,event in ipairs({"PLAYER_ENTERING_WORLD","SPELLS_CHANGED","PLAYER_REGEN_ENABLED","PLAYER_EQUIPMENT_CHANGED","UNIT_AURA","PLAYER_DEAD"}) do
  pcall(events.RegisterEvent,events,event)
 end
 events:SetScript("OnEvent",function(_,event,unit)
  if event=="UNIT_AURA" and unit~="player" then return end
  if event=="SPELLS_CHANGED" or event=="PLAYER_ENTERING_WORLD" then learn() end
  update()
 end)
 return update
end

end)
