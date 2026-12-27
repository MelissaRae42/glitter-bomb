local _,G=...
local armor={{10220,10219,7320,7302,7301,7300,168},{22783,22782,6117},{30482}}
local intellect={{10157,10156,1461,1460,1459}}
local gems={{10054,8008,"Ruby"},{10053,8007,"Citrine"},{3552,5513,"Jade"},{759,5514,"Agate"}}
local teleports={3561,3562,3563,3565,3566,3567}
local portals={10059,11416,11417,11418,11419,11420}
local types={["Arcane Brilliance"]="mageInt",[23028]="mageInt",["Arcane Intellect"]="mageInt",
 ["Frost Armor"]="mageArmor",["Ice Armor"]="mageArmor",["Mage Armor"]="mageArmor",["Molten Armor"]="mageArmor"}
for key,groups in pairs({mageArmor=armor,mageInt=intellect}) do
 for _,family in ipairs(groups) do
  for _,id in ipairs(family) do types[id]=key end
 end
end
local function known(id)
 local fn=IsPlayerSpell or IsSpellKnown or (C_SpellBook and C_SpellBook.IsSpellInSpellBook)
 return fn and fn(id)
end
local function first(ids)
 for _,id in ipairs(ids) do if known(id) then return id end end
end
local function learned(groups)
 local result={}
 for _,family in ipairs(groups) do
  local id=first(family)
  if id then result[#result+1]=id end
 end
 return result
end
local function scan()
 local found={}
 for i=1,40 do
  local id,name,icon,expiry
  if C_UnitAuras and C_UnitAuras.GetBuffDataByIndex then
   local a=C_UnitAuras.GetBuffDataByIndex("player",i)
   if not a then break end
   id,name,icon,expiry=a.spellId,a.name,a.icon,a.expirationTime
  elseif UnitBuff then
   local n,t,_,_,_,e,_,_,_,s=UnitBuff("player",i)
   if not n then break end
   id,name,icon,expiry=s,n,t,e
  else return nil end
  local key=types[id] or types[name]
  if key then found[key]={name=name,icon=icon,expiry=expiry} end
 end
 return found
end
local function stock()
 local count=C_Item and C_Item.GetItemCount or GetItemCount
 if not count then return nil end
 local bag={tele=count(17031,false),portal=count(17032,false),lines={}}
 for _,gem in ipairs(gems) do
  if (count(gem[2],false) or 0)>0 then
   bag.gem=bag.gem or gem[3]
   bag.lines[#bag.lines+1]="Mana "..gem[3]
  end
 end
 return bag
end
function G.attachMage(d,tab)
 local buffs={
  {key="mageArmor",title="Choose an Armor",icon="Spell_Frost_FrostArmor02",display=tab("mageArmor","center","Active armor","Spell_Frost_FrostArmor02")},
  {key="mageInt",title="Cast Arcane Intellect",icon="Spell_Holy_MagicalSentry",display=tab("mageInt","center","Arcane Intellect","Spell_Holy_MagicalSentry")},
 }
 local gemTab=tab("mageGem","center","Mana gems","INV_Misc_Gem_Ruby_01")
 local runeTab=tab("mageRunes","center","Travel runes","INV_Misc_Rune_01")
 local gemSpells,travel,bag
 local function learn()
  buffs[1].ids=learned(armor)
  buffs[2].ids=learned(intellect)
  gemSpells={}
  for _,gem in ipairs(gems) do
   if known(gem[1]) then gemSpells[1]=gem[1] break end
  end
  travel={tele=first(teleports),portal=first(portals)}
 end
 local function restock()
  local ok,result=pcall(stock)
  bag=ok and result or nil
 end
 local warned={}
 local function update()
  local ok,found=pcall(scan)
  if not ok then found=nil end
  local combat=InCombatLockdown()
  local ready=not combat and d.alerts and not UnitIsDeadOrGhost("player")
  for _,b in ipairs(buffs) do
   local a=found and found[b.key]
   local text=not found and "--" or #b.ids==0 and "Unlearned" or "Missing"
   if a then
    text=b.key=="mageArmor" and (a.name or "Armor"):gsub(" Armor$","") or "Int"
    if a.expiry and a.expiry>0 then
     local left=math.max(0,math.ceil(a.expiry-GetTime()))
     text=text..(" %d:%02d"):format(math.floor(left/60),left%60)
     if ready and d.mageSoon and left>0 and left<=30 and b.warned~=a.expiry then
      b.warned=a.expiry
      G.alert(b.key.."Soon",(a.name or text).." has "..left.." seconds left.")
     end
    end
   end
   b.display(text,{a and a.name or text},a and a.icon)
   if not combat then
    G.buffChoice(b.key,b.title,b.icon,b.ids,ready and d[b.key.."Alert"] and found and not a,d)
   end
  end
  local gem=not bag and "--" or bag.gem or (#gemSpells>0 and "Missing" or "Unlearned")
  gemTab(gem,bag and bag.gem and bag.lines or {gem})
  local t,p=bag and bag.tele or "--",bag and bag.portal or "--"
  runeTab("T "..t.."  P "..p,{"Rune of Teleportation   "..t,"Rune of Portals   "..p})
  if combat then return end
  G.buffChoice("mageGem","Conjure a Mana Gem","INV_Misc_Gem_Ruby_01",gemSpells,ready and d.mageGemAlert and bag and not bag.gem,d)
  for key,spell in pairs(travel) do
   local count=bag and bag[key]
   if not count or count>d.mageLimit then warned[key]=nil
   elseif ready and d.mageLow and spell and not warned[key] then
    warned[key]=true
    G.alert("mageRune"..key,(key=="tele" and "Teleportation" or "Portal").." runes left: "..count)
   end
  end
 end
 learn()
 restock()
 local events=CreateFrame("Frame")
 for _,event in ipairs({"PLAYER_ENTERING_WORLD","SPELLS_CHANGED","PLAYER_REGEN_ENABLED","UNIT_AURA","PLAYER_DEAD","PLAYER_ALIVE","BAG_UPDATE_DELAYED"}) do
  events:RegisterEvent(event)
 end
 events:SetScript("OnEvent",function(_,event,unit)
  if event=="UNIT_AURA" and unit~="player" then return end
  if event=="SPELLS_CHANGED" or event=="PLAYER_ENTERING_WORLD" then learn() end
  if event=="BAG_UPDATE_DELAYED" or event=="PLAYER_ENTERING_WORLD" then restock() end
  update()
 end)
 return update
end
