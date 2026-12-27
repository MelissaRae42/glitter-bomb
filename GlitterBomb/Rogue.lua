local _,G=...
-- Bag items and the corresponding weapon enchant IDs are different.
local poisons={
 {"Instant",{6947,6949,6950,8926,8927,8928},{323,324,325,623,624,625}},
 {"Deadly",{2892,2893,8984,8985,20844},{7,8,626,627,2630}},
 {"Crippling",{3775,3776},{22,603}},
 {"Wound",{10918,10920,10921,10922},{703,704,705,706}},
 {"Mind-numbing",{5237,6951,9186},{35,23,643}},
}
local names={}
for _,family in ipairs(poisons) do
 for _,id in ipairs(family[3]) do names[id]=family[1].." Poison" end
end
local function read(fn,...)
 if not fn then return end
 local ok,value=pcall(fn,...)
 if ok and not (issecretvalue and issecretvalue(value)) then return value end
end
local function stock()
 local count=C_Item and C_Item.GetItemCount or GetItemCount
 if not count then return nil,{"Bag count unavailable."} end
 local total,lines=0,{}
 for _,family in ipairs(poisons) do
  local n=0
  for _,id in ipairs(family[2]) do n=n+(read(count,id,false) or 0) end
  if n>0 then lines[#lines+1]=family[1].."   "..n end
  total=total+n
 end
 if total==0 then lines[1]="No tracked poisons in your bags." end
 return total,lines
end
local function coating(slot)
 if not GetInventoryItemID or not GetInventoryItemID("player",slot) then return "Empty" end
 local lookup=C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
 if lookup then
  local _,_,_,_,_,class=lookup(GetInventoryItemID("player",slot))
  if class and class~=2 then return "No weapon" end
 end
 local other=false
 if C_Item and C_Item.GetWeaponEnchantInfo then
  local slots=Enum and Enum.WeaponSlot or {}
  local kinds=Enum and Enum.ItemEnchantType or {}
  local hand=slot==16 and (slots.MainHand or 0) or (slots.OffHand or 1)
  local list=read(C_Item.GetWeaponEnchantInfo,hand)
  if type(list)=="table" then
   for _,v in ipairs(list) do
    if v.hasEnchant then
     local name=names[v.enchantID]
     if name then return name,v.timeLeft end
     if v.enchantType==(kinds.Imbue or 3) or v.enchantType==(kinds.Temporary or 1) then other=true end
    end
   end
   return other and "Coated" or "Missing"
  end
 end
 if GetWeaponEnchantInfo then
  local on,ms,_,id,off,oms,_,oid=GetWeaponEnchantInfo()
  if slot==17 then on,ms,id=off,oms,oid end
  if on then return names[id] or "Coated",ms end
  return "Missing"
 end
 return "Unknown"
end
local function bags()
 if InCombatLockdown() then return end
 local open=OpenAllBags or ToggleAllBags
 if open then open() end
end
function G.attachRogue(d,tab)
 local energy=tab("showEnergy","center","Energy","Spell_Shadow_ShadowWordDominate")
 local combo=tab("showCombo","center","Combo points","Ability_Rogue_Eviscerate")
 local stealth=tab("showStealth","center","Stealth","Ability_Stealth")
 local weapons=tab("showCoatings","center","Weapon poisons","Ability_Poisons",bags,nil,"Click to open bags outside combat.")
 local supplies=tab("showPoisons","center","Poison supply","INV_Potion_19",bags,nil,"Click to open bags outside combat.")
 local total,lines=stock()
 local warned={}
 local function resources()
  local power=Enum and Enum.PowerType or {}
  local e=power.Energy or 3
  local cp=power.ComboPoints or 4
  local value=read(UnitPower,"player",e)
  local max=read(UnitPowerMax,"player",e)
  energy(value and tostring(value) or "--",{"Maximum energy   "..(max or "--")})
  local points=read(GetComboPoints,"player","target") or read(UnitPower,"player",cp)
  local limit=read(UnitPowerMax,"player",cp)
  combo((points or "--").."/"..(limit and limit>0 and limit or 5),{"Combo points available for finishers."})
  local hidden=read(IsStealthed)
  local state=hidden and "Stealthed" or (hidden==false and "Visible" or "--")
  stealth(state,{state})
 end
 local function update()
  resources()
  local ready=d.alerts and not InCombatLockdown() and not UnitIsDeadOrGhost("player")
  local known=IsPlayerSpell or IsSpellKnown or (C_SpellBook and C_SpellBook.IsSpellInSpellBook)
  local trained=read(known,2842) or (total and total>0)
  local missing,details,timers={},{},{}
  for slot=16,17 do
   local hand=slot==16 and "Main hand" or "Off hand"
   local ok,name,ms=pcall(coating,slot)
   if not ok or (issecretvalue and issecretvalue(ms)) then name,ms="Unknown",nil end
   local left=type(ms)=="number" and ms>0 and math.ceil(ms/1000)
   local clock=left and ("%d:%02d"):format(math.floor(left/60),left%60)
   timers[#timers+1]=(slot==16 and "MH " or "OH ")..(clock or (name=="Missing" and "Bare" or (name:match("^(%S+) Poison$") or name)))
   details[#details+1]=hand.."   "..name..(clock and "   "..clock or "")
   if name=="Missing" then missing[#missing+1]=hand end
   if name:find(" Poison",1,true) then trained=true end
   if not left or left>30 or not name:find(" Poison",1,true) then warned[slot]=nil
   elseif ready and d.poisonSoon and warned[slot]~=name then
    warned[slot]=name
    G.alert("poisonSoon",hand.."   "..name.." has "..left.." seconds left.")
   end
  end
  weapons(table.concat(timers,"  "),details)
  supplies(tostring(total or "--"),lines)
  if InCombatLockdown() then return end
  G.poisonCard(ready and trained and d.poisonAlert and #missing>0 and table.concat(missing," + "),bags)
  if not total or total>d.poisonLimit then warned.low=nil
  elseif ready and trained and d.poisonLow and not warned.low then
   warned.low=true
   G.alert("poisonLow",total.." doses left. Time to restock the spicy stuff!")
  end
 end
 local f=CreateFrame("Frame")
 for _,event in ipairs({"PLAYER_ENTERING_WORLD","BAG_UPDATE_DELAYED","PLAYER_EQUIPMENT_CHANGED","PLAYER_REGEN_ENABLED","PLAYER_TARGET_CHANGED","UNIT_POWER_UPDATE","UPDATE_STEALTH"}) do
  -- The bar ticker also covers clients without individual resource events.
  pcall(f.RegisterEvent,f,event)
 end
 f:SetScript("OnEvent",function(_,event,unit)
  if event=="UNIT_POWER_UPDATE" and unit~="player" then return end
  if event=="BAG_UPDATE_DELAYED" or event=="PLAYER_ENTERING_WORLD" then total,lines=stock() end
  if event=="UNIT_POWER_UPDATE" or event=="PLAYER_TARGET_CHANGED" or event=="UPDATE_STEALTH" then resources() else update() end
 end)
 return update
end
