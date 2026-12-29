local _, Suite = ...
Suite:RegisterFile("Notifications", function(...)
local GlitterCore = Suite.core
local _,G=...
local dietNames={"Meat","Fish","Cheese","Bread","Fungus","Fruit","Raw Meat","Raw Fish"}
local function spellName(id)
 return C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id) or GetSpellInfo and GetSpellInfo(id)
end
local function known(id)
 local fn=G.knows
 return fn and fn(id)
end
-- Forever returns one list. Older clients return separate names.
local function foodTypes()
 local read=C_PetInfo and C_PetInfo.GetPetFoodTypes or GetPetFoodTypes
 if not read then return {} end
 local values={read()}
 if type(values[1])=="table" then return values[1] end
 return values
end
local function diet()
 if C_PetInfo and C_PetInfo.CanPetEatItem then
  return function(id) return C_PetInfo.CanPetEatItem(id)==true end
 end
 local eats={}
 for _,name in ipairs(foodTypes()) do
  for i,label in ipairs(dietNames) do if name==label then eats[i]=true end end
 end
 eats[7]=eats[7] or eats[1]
 eats[8]=eats[8] or eats[2]
 return function(_,kind) return eats[kind] end
end

-- Start with the non-buff list, then check live item data and the current pet.
function G.petMeal(level)
 local info=C_Item and C_Item.GetItemInfo or GetItemInfo
 local effect=C_Item and C_Item.GetItemSpell or GetItemSpell
 local slots=C_Container and C_Container.GetContainerNumSlots or GetContainerNumSlots
 local contents=C_Container and C_Container.GetContainerItemInfo or GetContainerItemInfo
 if not info or not effect or not slots or not contents or not level or level<1 then return end
 local accepts=diet()
 local best,score,label,amount=nil,-1,nil,0
 for b=0,NUM_BAG_SLOTS or 4 do
  for i=1,slots(b) do
   local item,n,locked,_,_,_,link=contents(b,i)
   if type(item)~="table" and link then item={itemID=tonumber(link:match("item:(%d+)")),stackCount=n,isLocked=locked} end
   local id=type(item)=="table" and item.itemID
   local row=G.petFoods[id]
   if row and not item.isLocked and row.level>=level-30 and row.level>=score and accepts(id,row.diet) then
    local name,_,_,_,_,_,_,_,_,_,_,class=info(id)
    if name and class and class~=12 then
     local use=effect(id)
     if not use or use==(spellName(433) or "Food") then
      if id==best then amount=amount+item.stackCount
      elseif row.level>score then
       best,score,label,amount=id,row.level,name,item.stackCount
      end
     end
    end
   end
  end
 end
 return best,label,amount
end

function G.ammoStatus()
 local id=GetInventoryItemID and GetInventoryItemID("player",0)
 if not id then return "0",{"No ammunition equipped."} end
 local count=C_Item and C_Item.GetItemCount or GetItemCount
 local info=C_Item and C_Item.GetItemInfo or GetItemInfo
 local name=info and info(id) or "Equipped ammunition"
 local n=math.max(count and count(id,false) or 0,GetInventoryItemCount and GetInventoryItemCount("player",0) or 0)
 return tostring(n),{name,"In bags   "..n},GetInventoryItemTexture and GetInventoryItemTexture("player",0)
end

local function action(tab,tip,hide) return function() end end

local function feedLines(name,status,meal)
 local lines={status}
 if meal then lines[#lines+1]=meal end
 if name then
  local foods=foodTypes()
  if #foods>0 then
   lines[#lines+1]=name.." eats "..table.concat(foods,", ").."."
  end
 end
 return lines
end

local moods={"|cffff6666Unhappy|r","|cffffcc55Content|r","|cff69efbaHappy|r"}
local function petMood()
 local read=C_PetInfo and C_PetInfo.GetPetHappiness or GetPetHappiness
 return read and read()
end

local function petProgress(name)
 if not name then return "Pet XP --",{"No active pet."} end
 local read=GetPetExperience or (C_PetInfo and C_PetInfo.GetPetExperience)
 if read then
  local current,total=read()
  if current and total and total>0 then
   local pct=math.floor(100*current/total)
   return "Pet XP "..pct.."%",{name.."   "..current.." / "..total.." XP",
    math.max(0,total-current).." XP to next level"}
  end
 end
 return "Pet XP --",{"No XP progress available for "..name.."."}
end

function G.attachHunter(d)
 local wasDead=false
 local function update()
  if InCombatLockdown() then return end
  local id=G.read(GetInventoryItemID,"player",0)
  local ranged=G.read(GetInventoryItemID,"player",18)
  local ammo
  if id then
   local bag=G.itemCount(id)
   local equipped=G.read(GetInventoryItemCount,"player",0)
   if bag or equipped then ammo=math.max(bag or 0,equipped or 0) end
  elseif G.knows(75) and ranged then ammo=0 end
  local art=G.read(GetInventoryItemTexture,"player",0)
  local exists=G.read(UnitExists,"pet")
  wasDead=exists and G.read(UnitIsDeadOrGhost,"pet") or false
  local name=exists and not wasDead and G.read(UnitName,"pet")
  local mood=name and G.read(C_PetInfo and C_PetInfo.GetPetHappiness or GetPetHappiness)
  local meal,foodID,macro,reason
  local spell=known(6991) and 6991 or known(1584) and 1584
  if name and d.alerts and ((mood==1 and d.petUnhappy) or (mood==2 and d.petContent)) then
   if not spell then reason="Feed Pet not learned."
   elseif G.read(UnitAffectingCombat,"pet") then reason="Your pet is in combat."
   else
    local level=G.read(UnitLevel,"pet")
    local ok,food,label=pcall(G.petMeal,level)
    if ok then foodID,meal=food,label end
    if not foodID then reason="No compatible food found."
    else
     local condition="[@pet,exists,nodead,nocombat,nomounted]"
     macro="/cast "..condition.." "..(spellName(spell) or "Feed Pet").."\n/use "..condition.." item:"..foodID
    end
   end
  end
  G.hunterAlerts(d,ammo,art,name,mood,meal,macro,reason,foodID)
 end
 local events=CreateFrame("Frame")
 for _,event in ipairs({"BAG_UPDATE_DELAYED","UNIT_PET","PLAYER_REGEN_ENABLED","SPELLS_CHANGED","PLAYER_EQUIPMENT_CHANGED","UNIT_HEALTH","PLAYER_ALIVE","PLAYER_UNGHOST","PLAYER_DEAD"}) do pcall(events.RegisterEvent,events,event) end
 events:SetScript("OnEvent",function(_,event,unit)
  if event=="UNIT_HEALTH" and (unit~="pet" or not G.read(UnitExists,"pet") or (not not G.read(UnitIsDeadOrGhost,"pet"))==wasDead) then return end
  if event~="UNIT_PET" or unit=="player" then update() end
 end)
 return update
end

end)
