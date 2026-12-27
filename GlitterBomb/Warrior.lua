local _,G=...
local ranks={25289,11551,11550,11549,6192,5242,6673}
local shoutIDs={}
for _,id in ipairs(ranks) do shoutIDs[id]=true end
local stances={[2457]="Battle",[71]="Defensive",[2458]="Berserker"}
local function read(fn,...)
 if not fn then return nil end
 local ok,value=pcall(fn,...)
 if ok and not (issecretvalue and issecretvalue(value)) then return value end
 return nil
end
local function stance()
 local index=read(GetShapeshiftForm)
 if not index or index==0 or not GetShapeshiftFormInfo then return "--" end
 local icon,active,_,id=GetShapeshiftFormInfo(index)
 local name
 if type(icon)=="table" then
  id,name,icon=icon.spellID,icon.name,icon.icon or icon.iconID
 elseif type(active)=="string" then name=active end
 if not name and type(id)=="number" then
  name=stances[id] or read(C_Spell and C_Spell.GetSpellName or GetSpellInfo,id)
 end
 name=name or ("Stance "..index)
 return (name:gsub(" Stance$","")),icon,id==71 or name=="Defensive Stance"
end
local function shout()
 for i=1,40 do
  local id,name,expiry,icon
  if C_UnitAuras and C_UnitAuras.GetBuffDataByIndex then
   local a=C_UnitAuras.GetBuffDataByIndex("player",i)
   if not a then return false end
   id,name,expiry,icon=a.spellId,a.name,a.expirationTime,a.icon
  elseif UnitBuff then
   local n,t,_,_,_,e,_,_,_,s=UnitBuff("player",i)
   if not n then return false end
   id,name,expiry,icon=s,n,e,t
  else return nil end
  if shoutIDs[id] or name=="Battle Shout" then
   return true,expiry and expiry>0 and math.ceil(expiry-GetTime()) or nil,icon
  end
 end
 return false
end
local function equip(slot)
 local id=GetInventoryItemID("player",slot)
 if not id then return "Empty" end
 local info=C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
 if not info then return "Unknown" end
 local _,_,_,kind=info(id)
 return kind or "Unknown"
end
local function weapons()
 if not GetInventoryItemID then return "--" end
 local main,off=equip(16),equip(17)
 if off=="INVTYPE_SHIELD" then return "Shield",true end
 if off=="Unknown" then return "--" end
 if main=="INVTYPE_2HWEAPON" then return "Two-handed",false end
 if main=="Empty" then return "Unarmed",false end
 if off=="INVTYPE_WEAPON" or off=="INVTYPE_WEAPONOFFHAND" then return "Dual wield",false end
 return off=="Empty" and "Main only" or "Off hand",false
end

function G.attachWarrior(d,tab)
 local rage=tab("warRage","center","Rage","Ability_Racial_BloodRage")
 local form=tab("warStance","center","Warrior stance","Ability_Warrior_OffensiveStance")
 local buff=tab("warShout","center","Battle Shout","Ability_Warrior_BattleShout")
 local gear=tab("warWeapons","center","Equipped weapons","INV_Shield_06")
 local learned,cost,high,warned,noShield
 local function learn()
  learned={}
  cost=10
  local known=IsPlayerSpell or IsSpellKnown or (C_SpellBook and C_SpellBook.IsSpellInSpellBook)
  for _,id in ipairs(ranks) do
   if read(known,id) then
    learned[1]=id
    local costs=read(C_Spell and C_Spell.GetSpellPowerCost or GetSpellPowerCost,id)
    if type(costs)=="table" then
     for _,v in ipairs(costs) do
      if v.type==1 and type(v.cost)=="number" then cost=v.cost end
     end
    end
    break
   end
  end
 end
 local function power()
  local kind=Enum and Enum.PowerType and Enum.PowerType.Rage or 1
  local n=read(UnitPower,"player",kind)
  local cap=read(UnitPowerMax,"player",kind)
  rage(n and (n.."/"..(cap or 100)) or "--",{"Battle Shout costs "..cost.." rage."})
  if not n or n<d.warLimit-5 then high=false
  elseif n>=d.warLimit and not high and d.alerts and d.warHigh and not UnitIsDeadOrGhost("player") then
   high=true
   G.alert("warHigh",n.." rage! Someone's feeling spicy.")
  end
  return n
 end
 local function update()
  local n=power()
  local ok,name,icon,defensive=pcall(stance)
  if not ok then name,icon,defensive="--",nil,nil end
  form(name,{name},icon)
  local readable,loadout,shield=pcall(weapons)
  if not readable then loadout,shield="--",nil end
  gear(loadout,{loadout,shield==false and "No shield equipped." or nil})
  local scanned,active,left,art=pcall(shout)
  if not scanned then active,left,art=nil,nil,nil end
  local text=active==nil and "--" or (learned[1] and "Missing" or "Unlearned")
  if active then
   text=left and left>0 and ("%d:%02d"):format(math.floor(left/60),left%60) or "Active"
  end
  buff(text,{"Battle Shout   "..text,"Cast cost   "..cost.." rage"},art)
  if InCombatLockdown() then return end
  local ready=d.alerts and not UnitIsDeadOrGhost("player")
  G.buffChoice("warShout","Cast Battle Shout","Ability_Warrior_BattleShout",learned,
   ready and d.warMissing and active==false and n and n>=cost,d)
  if not left or left>30 or left<=0 then warned=false
  elseif ready and d.warSoon and not warned then
   warned=true
   G.alert("warSoon","Battle Shout has "..left.." seconds left.")
  end
  if not defensive or shield~=false then noShield=false
  elseif ready and d.warShield and not noShield then
   noShield=true
   G.alert("warShield","Defensive Stance is on. Your shield is on vacation!")
  end
 end
 learn()
 local events=CreateFrame("Frame")
 for _,event in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","PLAYER_EQUIPMENT_CHANGED","SPELLS_CHANGED","UNIT_AURA","UNIT_POWER_UPDATE","UPDATE_SHAPESHIFT_FORM","PLAYER_DEAD","PLAYER_ALIVE"}) do
  events:RegisterEvent(event)
 end
 events:SetScript("OnEvent",function(_,event,unit,kind)
  if event=="UNIT_POWER_UPDATE" then
   if unit=="player" and (not kind or kind=="RAGE") then power() end
   return
  end
  if event=="UNIT_AURA" and unit~="player" then return end
  if event=="SPELLS_CHANGED" or event=="PLAYER_ENTERING_WORLD" then learn() end
  update()
 end)
 return update
end
