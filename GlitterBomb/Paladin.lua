local _,G=...
-- Highest rank first. Only learned spells become secure buttons.
local groups={
 {key="pallyAura",title="Aura",icon="Spell_Holy_DevotionAura",spells={
  {"Devotion Aura",10293,10292,10291,1032,643,10290,465},
  {"Retribution Aura",10301,10300,10299,10298,7294},
  {"Concentration Aura",19746},
  {"Fire Resistance Aura",19899,19898,19891},
  {"Frost Resistance Aura",19897,19896,19888},
  {"Shadow Resistance Aura",19895,19894,19876},
  {"Sanctity Aura",20218}}},
 {key="pallyBless",title="Blessing",icon="Spell_Holy_FistOfJustice",spells={
  {"Blessing of Might",25291,19838,19837,19836,19835,19834,19740},
  {"Blessing of Wisdom",25290,19854,19853,19852,19850,19742},
  {"Blessing of Kings",20217},{"Blessing of Sanctuary",20914,20913,20912,20911},
  {"Blessing of Light",19979,19978,19977},{"Blessing of Salvation",1038}}},
 {key="pallySeal",title="Seal",icon="Ability_ThunderBolt",spells={
  {"Seal of Righteousness",20293,20292,20291,20290,20289,20288,20287,21084},
  {"Seal of Command",20920,20919,20918,20915,20375},
  {"Seal of the Crusader",20308,20307,20306,20305,20162,21082},
  {"Seal of Justice",20164},{"Seal of Light",20349,20348,20347,20165},
  {"Seal of Wisdom",20357,20356,20166}}},
 {key="pallyFury",title="Righteous Fury",icon="Spell_Holy_SealOfFury",spells={{"Righteous Fury",25780}}},
}
local lookup={}
for _,g in ipairs(groups) do
 for _,family in ipairs(g.spells) do
  for _,value in ipairs(family) do lookup[value]=g end
 end
end
for _,id in ipairs({25782,25916,25894,25918,25898,25899,25890,25895}) do lookup[id]=groups[2] end

local function learn()
 local known=IsPlayerSpell or IsSpellKnown or (C_SpellBook and C_SpellBook.IsSpellInSpellBook)
 for _,g in ipairs(groups) do
  g.ids={}
  for _,family in ipairs(g.spells) do
   for i=2,#family do
    local id=family[i]
    if known and known(id) then
     g.ids[#g.ids+1]=id
     local name=C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id) or GetSpellInfo and GetSpellInfo(id)
     if name then lookup[name]=g end
     break
    end
   end
  end
 end
end
local function scan()
 local found={}
 for i=1,40 do
  local name,id,source,ends,icon
  if C_UnitAuras and C_UnitAuras.GetBuffDataByIndex then
   local a=C_UnitAuras.GetBuffDataByIndex("player",i)
   if not a then break end
   name,id,source,ends,icon=a.name,a.spellId,a.sourceUnit,a.expirationTime,a.icon
  elseif UnitBuff then
   local n,t,_,_,_,e,s,_,_,spell=UnitBuff("player",i)
   if not n then break end
   name,id,source,ends,icon=n,spell,s,e,t
  else return nil end
  local g=lookup[id] or (name and lookup[name:gsub("^Greater ","")])
  if not g and name and name:match("^Seal of ") then g=groups[3] end
  local own=not source or source=="player" or (UnitIsUnit and UnitIsUnit(source,"player"))
  if g and (own or g==groups[2]) and (not found[g] or own) then
   found[g]={name=name or g.title,icon=icon,ends=ends}
  end
 end
 return found
end
local function short(name)
 return (name:gsub("^Greater ",""):gsub("^Blessing of ",""):gsub("^Seal of ",""):gsub(" Aura$",""):gsub(" Resistance$",""))
end
function G.attachPaladin(d,tab)
 for _,g in ipairs(groups) do
  g.display=tab(g.key,"center",g.title,g.icon)
 end
 learn()
 local function update()
  local ok,found=pcall(scan)
  if not ok then found=nil end
  local combat=InCombatLockdown()
  local ready=not combat and d.alerts and not UnitIsDeadOrGhost("player")
  for _,g in ipairs(groups) do
   local a=found and found[g]
   local text=not found and "--" or #g.ids==0 and "Unlearned" or "Missing"
   local time
   if a then
    text=g.key=="pallyFury" and "On" or short(a.name)
    if a.ends and a.ends>0 then
     local left=math.max(0,math.ceil(a.ends-GetTime()))
     time=("%d:%02d"):format(math.floor(left/60),left%60)
     text=text.." "..time
     if g.key=="pallyBless" and ready and d.pallySoon and left>0 and left<=30 and g.warned~=a.ends then
      g.warned=a.ends
      G.alert("pallySoon",a.name.." has "..left.." seconds left.")
     end
    end
   end
   g.display(text,{a and a.name or text,time and ("Remaining   "..time) or nil},a and a.icon)
   if not combat then
    local title=g.key=="pallyFury" and "Cast Righteous Fury" or "Choose "..(g.key=="pallyAura" and "an " or "a ")..g.title
    G.buffChoice(g.key,title,g.icon,g.ids,ready and d[g.key.."Alert"] and found and not a,d)
   end
  end
 end
 local events=CreateFrame("Frame")
 for _,event in ipairs({"PLAYER_ENTERING_WORLD","SPELLS_CHANGED","PLAYER_REGEN_ENABLED","UNIT_AURA","PLAYER_DEAD","PLAYER_ALIVE"}) do
  events:RegisterEvent(event)
 end
 events:SetScript("OnEvent",function(_,event,unit)
  if event=="UNIT_AURA" and unit~="player" then return end
  if event=="SPELLS_CHANGED" or event=="PLAYER_ENTERING_WORLD" then learn() end
  update()
 end)
 return update
end
