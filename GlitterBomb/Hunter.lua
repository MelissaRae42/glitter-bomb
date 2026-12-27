local _,G=...
local dietNames={"Meat","Fish","Cheese","Bread","Fungus","Fruit","Raw Meat","Raw Fish"}
local function spellName(id)
 return C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id) or GetSpellInfo and GetSpellInfo(id)
end
local function known(id)
 local fn=IsPlayerSpell or IsSpellKnown or (C_SpellBook and C_SpellBook.IsSpellInSpellBook)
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
 if not info or not effect or not C_Container or not level or level<1 then return end
 local accepts=diet()
 local best,score,label,amount=nil,-1,nil,0
 for b=0,NUM_BAG_SLOTS or 4 do
  for i=1,C_Container.GetContainerNumSlots(b) do
   local item=C_Container.GetContainerItemInfo(b,i)
   local id=item and item.itemID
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

local function action(tab,tip,hide)
 local b=CreateFrame("Button",nil,tab,"SecureActionButtonTemplate")
 b:SetAllPoints(tab)
 b:RegisterForClicks("LeftButtonDown","LeftButtonUp")
 b:SetAttribute("useOnKeyDown",false)
 b:SetScript("OnEnter",function() tip(tab) end)
 b:SetScript("OnLeave",function() hide(tab) end)
 b:Hide()
 return function(kind,value)
  if b.kindSet==kind and b.valueSet==value then return end
  b:SetAttribute("type1",kind)
  if kind then b:SetAttribute(kind=="macro" and "macrotext1" or "spell1",value) end
  b:SetShown(kind~=nil)
  b.kindSet,b.valueSet=kind,value
 end
end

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

function G.attachHunter(d,tab,tabs,tip,hide)
 local ammo=tab("showAmmo","center","Ammo","INV_Ammo_Arrow_01")
 local pet=tab("showCallPet","center","Call Pet","Ability_Hunter_BeastCall")
 local callTab=tabs[#tabs]
 local call=action(tabs[#tabs],tip,hide)
 local food=tab("showFeedPet","center","Feed Pet","Ability_Hunter_BeastTraining")
 local feed=action(tabs[#tabs],tip,hide)
 local xp=tab("showPetXP","center","Pet experience",false)
 local wasDead=false
 local function update()
  local amount,details,art=G.ammoStatus()
  if d.showAmmo then ammo(amount,details,art) end
  local exists=UnitExists and UnitExists("pet")
  local name=exists and UnitName("pet")
  local level=name and UnitLevel and UnitLevel("pet")
  if exists then wasDead=UnitIsDeadOrGhost("pet") and true or false end
  local dead=wasDead
  if d.showPetXP then xp(petProgress(name)) end
  local happiness=name and not dead and petMood()
  local mood=moods[happiness]
  local canCall,canRevive=known(883),known(982)
  local label=name and (name.." ("..(level or "?")..")") or "Call Pet"
  callTab.title=dead and "Revive Pet" or "Call Pet"
  if dead then
   pet("Revive Pet",{canRevive and "Click to revive your pet." or "Revive Pet not learned."},
    C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(982) or "Interface\\Icons\\Ability_Hunter_BeastSoothe")
  else
   pet(label,{name and "Pet is already with you." or
    (canCall and "Click to call your pet." or "Call Pet not learned.")})
  end
  if InCombatLockdown() then
   food(mood or "Feed",feedLines(name,"Feeding is unavailable in combat."))
   return
  end
  if not d.locked or not d.showCallPet then call()
  elseif dead and canRevive then call("spell",982)
  elseif canRevive and canCall then
   -- The secure condition can change mid-fight without rewriting protected attributes.
   call("macro","/cast [@pet,dead] "..(spellName(982) or "Revive Pet").."; [nopet] "..(spellName(883) or "Call Pet"))
  elseif not exists and canCall then call("spell",883)
  else call() end
  local id,meal,n,reason
  local spell=known(6991) and 6991 or known(1584) and 1584
  if not (d.showFeedPet or d.petContent or d.petUnhappy) then reason="Disabled"
  elseif not spell then reason="Feed Pet not learned."
  elseif not name then reason="Call your pet first."
  elseif dead then reason="Your pet is dead."
  elseif UnitAffectingCombat("pet") then reason="Your pet is in combat."
  else
   id,meal,n=G.petMeal(level)
   if not id then reason="No compatible non-buff food found." end
  end
  local macro
  if id then
   local condition="[@pet,exists,nodead,nocombat,nomounted]"
   macro="/cast "..condition.." "..(spellName(spell) or "Feed Pet").."\n/use "..condition.." item:"..id
  end
  if macro and d.locked and d.showFeedPet then feed("macro",macro) else feed() end
  if G.hunterAlerts then
   G.hunterAlerts(d,tonumber(amount),art,name,happiness,meal,macro,reason,id)
  end
  food(mood or (id and "Feed" or "|cff999999Feed|r"),feedLines(name,reason or ("Click to feed "..name.."."),id and (meal.."   x"..n)),
   id and ((C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)) or (GetItemIcon and GetItemIcon(id))))
 end
 local events=CreateFrame("Frame")
 for _,event in ipairs({"BAG_UPDATE_DELAYED","UNIT_PET","PLAYER_REGEN_ENABLED","SPELLS_CHANGED","PLAYER_EQUIPMENT_CHANGED","UNIT_HEALTH"}) do events:RegisterEvent(event) end
 events:SetScript("OnEvent",function(_,event,unit)
  if event=="UNIT_HEALTH" and (unit~="pet" or not UnitExists("pet") or (not not UnitIsDeadOrGhost("pet"))==wasDead) then return end
  if event~="UNIT_PET" or unit=="player" then update() end
 end)
 return update
end
