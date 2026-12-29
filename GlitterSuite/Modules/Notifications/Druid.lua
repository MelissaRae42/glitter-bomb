local _, Suite = ...
Suite:RegisterFile("Notifications", function(...)
local GlitterCore = Suite.core
local _,G=...
local buffs={
 {key="mark",title="Mark of the Wild",icon="Spell_Nature_Regeneration",setting="showMark",
  ranks={9885,9884,8907,5234,6756,5232,1126},equivalent={21849,21850}},
 {key="thorns",title="Thorns",icon="Spell_Nature_Thorns",setting="showThorns",
  ranks={9910,9756,8914,1075,782,467}},
}
local bySpell={["Gift of the Wild"]="mark"}
for _,buff in ipairs(buffs) do
 bySpell[buff.title]=buff.key
 for _,id in ipairs(buff.ranks) do bySpell[id]=buff.key end
 for _,id in ipairs(buff.equivalent or {}) do bySpell[id]=buff.key end
end

local function scan()
 local auras=G.auras("player")
 if not auras then return nil end
 local found={}
 for _,a in ipairs(auras) do
  local key=bySpell[a.spellId] or bySpell[a.name]
  if key then found[key]={name=a.name,icon=a.icon,expiry=a.expirationTime} end
 end
 return found
end
function G.attachDruid(d,tab)
 local form=tab("showForm","center","Shapeshift form","Ability_Druid_CatForm")
 local mana=tab("showDruidMana","center","Druid mana","Spell_Nature_MoonGlow")
 local displays,learned,warned={},{},{}
 for _,b in ipairs(buffs) do displays[b.key]=tab(b.setting,"center",b.title,b.icon) end
 local function learn()
  local known=G.knows
  for _,b in ipairs(buffs) do
   local spells={}
   if known then
    for _,id in ipairs(b.ranks) do
     local ok,has=pcall(known,id)
     if ok and has then spells[1]=id break end
    end
   end
   learned[b.key]=spells
  end
 end
 -- Keep client-specific form and power APIs independent of aura checks.
 local function attempt(key,fn,...)
  local ok,result=pcall(fn,...)
  if ok then return result end
  -- Keep the latest diagnostic per feature available without chat spam.
  G.druidErrors=G.druidErrors or {}
  G.druidErrors[key]=tostring(result)
  return nil
 end
 local function updateForm()
  local index=GetShapeshiftForm and GetShapeshiftForm() or 0
  local name,art="Caster"
  if type(index)=="number" and index>0 and GetShapeshiftFormInfo then
   local icon,active,_,id=GetShapeshiftFormInfo(index)
   if type(icon)=="table" then
    name,art,id=icon.name,icon.icon or icon.iconID,icon.spellID
   else
    art=icon
    name=type(active)=="string" and active or nil
   end
   if not name and type(id)=="number" then
    name=C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id) or
     (GetSpellInfo and GetSpellInfo(id))
   end
   name=name or ("Form "..index)
  end
  form(name,{name},art)
  return true
 end
 local function updateMana()
  local maximum=UnitPowerMax and UnitPowerMax("player",0)
  local value=UnitPower and UnitPower("player",0)
  if maximum and maximum>0 and value then
   mana(math.floor(value*100/maximum+.5).."%",{value.." / "..maximum.." mana"})
   return true
  end
 end
 local function updateBuff(b,found,combat,ready)
  local key=b.key
  local aura=found and found[key]
  local expiry=aura and aura.expiry
  local left=expiry and expiry>0 and math.ceil(expiry-GetTime()) or nil
  local text=not found and "--" or not learned[key][1] and "Unlearned" or "Missing"
  if aura then text=left and ("%d:%02d"):format(math.floor(left/60),left%60) or "Active" end
  displays[key](text,{aura and aura.name or b.title,text},aura and aura.icon)
  if not combat then
   local fading=ready and d.druidSoon and left and left>0 and left<=30
   local title=fading and (key=="mark" and "Mark fading" or "Thorns fading") or "Cast "..b.title
   G.buffChoice(key,title,b.icon,learned[key],ready and found and ((d[key.."Alert"] and not aura) or fading),d)
  end
  if not left or left>30 or left<=0 or not d.alerts or not d.druidSoon then warned[key]=nil
  elseif ready and d.druidSoon and warned[key]~=expiry then
   warned[key]=expiry
   if #learned[key]==0 then G.alert(key.."Soon",(aura.name or b.title).."   "..left.." seconds left.") end
  end
  return true
 end
 local function update()
  local found=attempt("auras",scan)
  local combat=InCombatLockdown()
  local ready=not combat and d.alerts and not UnitIsDeadOrGhost("player")
  for _,b in ipairs(buffs) do
   if not attempt(b.key,updateBuff,b,found,combat,ready) then
    displays[b.key]("--",{b.title,"Unavailable"})
   end
  end
 end
 learn()
 local events=CreateFrame("Frame")
 for _,event in ipairs({"PLAYER_ENTERING_WORLD","SPELLS_CHANGED","PLAYER_REGEN_ENABLED","UNIT_AURA","PLAYER_DEAD","UPDATE_SHAPESHIFT_FORM"}) do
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
