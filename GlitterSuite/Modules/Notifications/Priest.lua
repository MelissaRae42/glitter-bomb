local _, Suite = ...
Suite:RegisterFile("Notifications", function(...)
local GlitterCore = Suite.core
local _,G=...
-- Only cast single-target ranks. Group prayers also satisfy the reminder.
local buffs={
 {key="prFort",name="Power Word: Fortitude",icon="Spell_Holy_WordFortitude",
  ranks={10938,10937,2791,1245,1244,1243},also={21562,21564,"Prayer of Fortitude"}},
 {key="prFire",name="Inner Fire",icon="Spell_Holy_InnerFire",
  ranks={10952,10951,1006,602,7128,588}},
 {key="prSpirit",name="Divine Spirit",icon="Spell_Holy_DivineSpirit",
  ranks={27841,14819,14818,14752},also={27681,"Prayer of Spirit"}},
 {key="prShadow",name="Shadow Protection",icon="Spell_Shadow_AntiShadow",
  ranks={10958,10957,976},also={27683,"Prayer of Shadow Protection"}},
}
local lookup={}
for _,b in ipairs(buffs) do
 lookup[b.name]=b
 for _,id in ipairs(b.ranks) do lookup[id]=b end
 for _,id in ipairs(b.also or {}) do lookup[id]=b end
end
local function learn()
 local known=G.knows
 for _,b in ipairs(buffs) do
  b.spells={}
  if known then
   for _,id in ipairs(b.ranks) do
    local ok,has=pcall(known,id)
    if ok and has then b.spells[1]=id break end
   end
  end
 end
end
local function scan()
 local auras=G.auras("player")
 if not auras then return nil end
 local found={}
 for _,a in ipairs(auras) do
  local b=lookup[a.spellId] or lookup[a.name]
  if b then
   found[b]={name=a.name or b.name,icon=a.icon,charges=a.applications and a.applications>0 and a.applications or nil,
    ends=a.expirationTime and a.expirationTime>0 and a.expirationTime or nil}
  end
 end
 return found
end
function G.attachPriest(d,tab)
 for _,b in ipairs(buffs) do b.display=tab(b.key,"center",b.name,b.icon) end
 local low
 local function update()
  local ok,found=pcall(scan)
  if not ok then found=nil end
  local combat=InCombatLockdown()
  local ready=not combat and d.alerts and not UnitIsDeadOrGhost("player")
  for _,b in ipairs(buffs) do
   local a=found and found[b]
   local left=a and a.ends and math.ceil(a.ends-GetTime())
   local text=not found and "--" or b.spells[1] and "Missing" or "Unlearned"
   local lines={b.name}
   if a then
    text=left and ("%d:%02d"):format(math.floor(left/60),left%60) or "Active"
    lines={a.name,"Remaining   "..text}
    if b.key=="prFire" and a.charges then
     text=a.charges.." • "..text
     lines[3]="Charges   "..a.charges
    end
   end
   b.display(text,lines,a and a.icon)
   local fading=ready and d.prSoon and d[b.key.."Alert"] and left and left>0 and left<=30
   local lowCharges=ready and d.prLow and b.key=="prFire" and a and a.charges and a.charges<=d.prLimit
   local canRefresh=#b.spells>0
   local short=b.key=="prFort" and "Fortitude" or b.name
   if not combat then
    local title=fading and (short.." fading") or lowCharges and "Low Inner Fire charges" or "Cast "..b.name
    G.buffChoice(b.key,title,b.icon,b.spells,ready and found and
     ((d[b.key.."Alert"] and not a) or (canRefresh and (fading or lowCharges))),d)
   end
   if not left or left>30 or not d.alerts or not d.prSoon then b.warned=nil
   elseif ready and d.prSoon and d[b.key.."Alert"] and b.warned~=a.ends then
    b.warned=a.ends
    if not canRefresh then G.alert(b.key.."Soon",a.name.." has "..left.." seconds left.") end
   end
   if b.key=="prFire" then
    local n=a and a.charges
    if not n or n>d.prLimit or not d.alerts or not d.prLow then low=false
    elseif ready and d.prLow and not low then
     low=true
     if not canRefresh then G.alert("prLow","Your halo needs a polish! Inner Fire charges left: "..n) end
    end
   end
  end
 end
 learn()
 local events=CreateFrame("Frame")
 for _,event in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","SPELLS_CHANGED","UNIT_AURA","PLAYER_DEAD","PLAYER_ALIVE","PLAYER_UNGHOST"}) do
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
