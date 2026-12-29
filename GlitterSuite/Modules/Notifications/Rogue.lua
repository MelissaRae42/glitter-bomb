local _, Suite = ...
Suite:RegisterFile("Notifications", function(...)
local GlitterCore = Suite.core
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
-- Poison crafting can appear in a profession/skill list rather than as
-- spell 2842 in the spellbook. Remember confirmed eligibility on this
-- character so running out of the last dose does not silence reminders.
local function trained()
 for _,id in ipairs({2842,8681,8687,8691,2835,2837,3420,3421,5763,8694}) do
  if G.knows(id) then return true end
 end
 local n=G.read(GetNumSkillLines)
 if type(n)=="number" and GetSkillLineInfo then
  for i=1,n do
   local label=G.read(GetSkillLineInfo,i)
   if label=="Poisons" then return true end
  end
 end
 return false
end
local function stock()
 local total,usable=0,false
 local canUse=C_Item and C_Item.IsUsableItem or IsUsableItem
 for _,family in ipairs(poisons) do
  for _,id in ipairs(family[2]) do
   local count=G.itemCount(id)
   if not count then return nil end
   total=total+count
   if count>0 and G.read(canUse,id)==true then usable=true end
  end
 end
 return total,usable
end
local function bags()
 if InCombatLockdown() then return end
 local open=OpenAllBags or ToggleAllBags
 if open then open() end
end
function G.attachRogue(d)
 local total,nextScan=nil,0
 local eligible=d.poisonTrained==true or trained()
 local warned={}
 local detection="Waiting for a weapon scan."
 function G.poisonStatus()
  if not d.alerts then return "Notifications disabled.","Enable Rogue notifications to resume checking poisons." end
  if InCombatLockdown() then return "Poison checks resume after combat.",detection end
  if UnitIsDeadOrGhost("player") then return "Poison checks resume when alive.",detection end
  return eligible and "Poison training detected." or "Poison training not detected yet.",
   detection.."  /  Doses: "..(total~=nil and tostring(total) or "unknown")
 end
 local function update()
  if InCombatLockdown() then return end
  local ready=d.alerts and not UnitIsDeadOrGhost("player")
  if not ready then
   G.poisonCard(false,bags)
   warned={}
   return
  end
  local now=GetTime()
  if now>=nextScan then
   local usable
   total,usable=stock()
   nextScan=now+3
   -- Owning a traded poison is not proof the character can use it.
   local level=G.read(UnitLevel,"player")
   if usable and level and level>=20 then eligible=true end
  end
  local missing,soon,hands={},{},{}
  for slot=16,17 do
   local hand=slot==16 and "Main hand" or "Off hand"
   if G.weaponEquipped(slot) then
    local active,ms,name=G.imbue(slot,names)
   hands[#hands+1]=hand..": "..(name or (active==true and "coated" or active==false and "bare" or "unknown"))
    if active==false then missing[#missing+1]=hand end
    if name then eligible=true end
    local left=type(ms)=="number" and ms>0 and math.ceil(ms/1000)
    if not active or not name or not left or left>30 or not d.poisonSoon then warned[slot]=nil
    elseif not warned[slot] then
     warned[slot]=true
     soon[#soon+1]=hand.." "..name.." has "..left.." seconds left."
    end
   else warned[slot]=nil end
  end
  detection=#hands>0 and table.concat(hands,"  /  ") or "No known equipped weapons."
  if eligible then d.poisonTrained=true end
  G.poisonCard(eligible and d.poisonAlert and #missing>0 and table.concat(missing," + "),bags)
  if eligible and #soon>0 then G.alert("poisonSoon",table.concat(soon,"\n")) end
  if not total or total>d.poisonLimit or not d.poisonLow or not eligible then
   warned.low=nil
   if G.dismiss then G.dismiss("poisonLow") end
  elseif not warned.low then
   warned.low=true
   G.alert("poisonLow",total.." doses left. Time to restock the spicy stuff!")
  end
 end
 local events=CreateFrame("Frame")
 local learning={SPELLS_CHANGED=true,LEARNED_SPELL_IN_TAB=true,SKILL_LINES_CHANGED=true,PLAYER_LEVEL_UP=true,PLAYER_ENTERING_WORLD=true}
 for _,event in ipairs({"PLAYER_ENTERING_WORLD","BAG_UPDATE","BAG_UPDATE_DELAYED","PLAYER_EQUIPMENT_CHANGED","PLAYER_REGEN_ENABLED","SPELLS_CHANGED","LEARNED_SPELL_IN_TAB","SKILL_LINES_CHANGED","PLAYER_LEVEL_UP","PLAYER_DEAD","PLAYER_ALIVE","PLAYER_UNGHOST"}) do
  pcall(events.RegisterEvent,events,event)
 end
 events:SetScript("OnEvent",function(_,event)
  if learning[event] then eligible=eligible or trained() end
  if event=="BAG_UPDATE" then nextScan=0 return end
  if event=="BAG_UPDATE_DELAYED" or event=="PLAYER_ENTERING_WORLD" then nextScan=0 end
  update()
 end)
 return update
end

end)
