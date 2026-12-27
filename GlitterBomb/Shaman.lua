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
 local known=IsPlayerSpell or IsSpellKnown or (C_SpellBook and C_SpellBook.IsSpellInSpellBook)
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
 for i=1,40 do
  local id,name,icon,n,expiry
  if C_UnitAuras and C_UnitAuras.GetBuffDataByIndex then
   local a=C_UnitAuras.GetBuffDataByIndex("player",i)
   if not a then return false end
   id,name,icon,n,expiry=a.spellId,a.name,a.icon,a.applications,a.expirationTime
  elseif UnitBuff then
   local title,art,count,_,_,ends,_,_,_,spell=UnitBuff("player",i)
   if not title then return false end
   id,name,icon,n,expiry=spell,title,art,count,ends
  else return nil end
  if shieldIDs[id] or name=="Water Shield" or name=="Lightning Shield" or name=="Earth Shield" then
   return true,expiry and expiry>0 and expiry-GetTime() or nil,name,icon,n
  end
 end
 return false
end
local function weaponState()
 if not GetInventoryItemID or not GetInventoryItemID("player",16) then return nil,nil,"No main hand" end
 if C_Item and C_Item.GetWeaponEnchantInfo then
  local slot=Enum and Enum.WeaponSlot and Enum.WeaponSlot.MainHand or 0
  local kind=Enum and Enum.ItemEnchantType and Enum.ItemEnchantType.Imbue or 3
  local list=C_Item.GetWeaponEnchantInfo(slot)
  if type(list)~="table" then return nil end
  for _,v in ipairs(list) do
   if v.hasEnchant and v.enchantType==kind then
    return true,v.timeLeft and v.timeLeft>0 and v.timeLeft/1000 or nil
   end
  end
  return false
 end
 if GetWeaponEnchantInfo then
  local on,ms=GetWeaponEnchantInfo()
  return not not on,on and ms and ms>0 and ms/1000 or nil
 end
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
 local function soon(key,seconds,text,ready)
  if not seconds or seconds>30 or seconds<=0 then warned[key]=nil
  elseif ready and d.shamSoon and not warned[key] then
   warned[key]=true
   G.alert(key,text.."   "..duration(seconds).." left.")
  end
 end
 local function update()
  local active,left,name,art,n=shieldState()
  local imbued,remaining,reason=weaponState()
  local shieldText=active and duration(left) or (active==false and "Missing" or "--")
  if active and n and n>0 then shieldText=n.." • "..shieldText end
  shield(shieldText,{name or "Elemental shield",n and n>0 and ("Charges   "..n) or nil},art)
  weapon(imbued and duration(remaining) or reason or (imbued==false and "Missing" or "--"),{"Main hand",reason or (imbued and "Imbue active" or "No imbue detected")},
   GetInventoryItemTexture and GetInventoryItemTexture("player",16))
  if d.showTotems then totems(totemState()) end
  if InCombatLockdown() then return end
  local ready=d.alerts and not UnitIsDeadOrGhost("player")
  G.buffChoice("shield","Choose a Shield","Spell_Nature_LightningShield",shieldList,ready and d.shieldAlert and active==false,d)
  G.buffChoice("imbue","Choose a Weapon Imbue","Spell_Nature_Cyclone",weaponList,ready and d.imbueAlert and imbued==false,d)
  soon("shieldSoon",left,name or "Shield",ready)
  soon("imbueSoon",remaining,"Main-hand imbue",ready)
 end
 local function learn()
  shieldList,weaponList=learned(shields),learned(weapons)
 end
 learn()
 local events=CreateFrame("Frame")
 for _,event in ipairs({"PLAYER_ENTERING_WORLD","SPELLS_CHANGED","PLAYER_REGEN_ENABLED","PLAYER_EQUIPMENT_CHANGED","UNIT_AURA","PLAYER_DEAD"}) do
  events:RegisterEvent(event)
 end
 events:SetScript("OnEvent",function(_,event,unit)
  if event=="UNIT_AURA" and unit~="player" then return end
  if event=="SPELLS_CHANGED" or event=="PLAYER_ENTERING_WORLD" then learn() end
  update()
 end)
 return update
end
