local _,Suite=...
Suite:RegisterFile("Notifications",function(...)
local _,G=...
-- Forever 1.60.1 exposes modern spellbook APIs even when the deprecated
-- global shims are disabled. Never interpret unavailable data as missing.
function G.plain(value)
 if issecretvalue and issecretvalue(value) then return nil end
 return value
end
function G.read(fn,...)
 if type(fn)~="function" then return nil end
 local ok,value=pcall(fn,...)
 if ok then return G.plain(value) end
end
function G.knows(id)
 local book=C_SpellBook
 local bank=Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
 local function yes(v) return v==true or v==1 end
 return (book and (yes(G.read(book.IsSpellKnown,id,bank)) or yes(G.read(book.IsSpellInSpellBook,id,bank,false))))
  or yes(G.read(IsPlayerSpell,id)) or yes(G.read(IsSpellKnown,id)) or false
end

-- Aura scans are all-or-nothing if identifiers are withheld. A partial scan
-- must not trigger a missing-buff prompt. Use legacy tuples when available.
function G.auras(unit)
 local function scan(modern)
  local result={}
  for i=1,40 do
   local name,id,icon,charges,expiry,source
   if modern then
    local a=C_UnitAuras.GetBuffDataByIndex(unit,i)
    if a==nil then break end
    if type(G.plain(a))~="table" then return nil end
    name,id,icon,charges,expiry,source=a.name,a.spellId,a.icon,a.applications,a.expirationTime,a.sourceUnit
   else
    name,icon,charges,_,_,expiry,source,_,_,id=UnitBuff(unit,i)
    if name==nil then break end
   end
   name,id,icon,charges,expiry,source=G.plain(name),G.plain(id),G.plain(icon),G.plain(charges),G.plain(expiry),G.plain(source)
   if type(name)~="string" and type(id)~="number" then return nil end
   if type(expiry)~="number" or expiry<=0 or expiry>GetTime() then
    result[#result+1]={name=name,spellId=id,icon=icon,applications=charges,expirationTime=expiry,sourceUnit=source}
   end
  end
  return result
 end
 if C_UnitAuras and type(C_UnitAuras.GetBuffDataByIndex)=="function" then
  local ok,result=pcall(scan,true)
  if ok and result then return result end
 end
 if type(UnitBuff)=="function" then
  local ok,result=pcall(scan,false)
  if ok then return result end
 end
end

function G.weaponEquipped(slot)
 if not GetInventoryItemID then return nil end
 local ok,id=pcall(GetInventoryItemID,"player",slot)
 if not ok or (issecretvalue and issecretvalue(id)) then return nil end
 if not id then return false end
 local info=C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
 if not info then return true end
 local success,_,_,_,loc,_,class=pcall(info,id)
 if not success then return nil end
 loc,class=G.plain(loc),G.plain(class)
 if type(class)=="number" then return class==2 end
 if type(loc)=="string" and loc~="" then return loc:find("WEAPON",1,true)~=nil end
 return nil
end

-- Forever can carry both a temporary stone/oil and a distinct imbue
-- (poison or shaman spell). Do not mistake a known oil for a poison.
function G.imbue(slot,names)
 local modern=C_Item and C_Item.GetWeaponEnchantInfo
 if type(modern)=="function" then
  local slots=Enum and Enum.WeaponSlot or {}
  local kind=Enum and Enum.ItemEnchantType and Enum.ItemEnchantType.Imbue or 3
  local list=G.read(modern,slot==16 and (slots.MainHand or 0) or (slots.OffHand or 1))
  if type(list)=="table" then
   local unknown,active,remaining=false,false,nil
   for _,entry in ipairs(list) do
    local e=G.plain(entry)
    if type(e)~="table" then unknown=true
    else
     local on,category,id,ms=G.plain(e.hasEnchant),G.plain(e.enchantType),G.plain(e.enchantID),G.plain(e.timeLeft)
     if on==true or on==1 then
      local name=names and id and names[id]
      if name then return true,ms,name end
      if category==kind then active,remaining=true,ms
      elseif category==nil or (names and id==nil) then unknown=true end
     elseif on==nil then unknown=true end
    end
   end
   if active then return true,remaining end
   if unknown then return nil end
   return false
  end
  -- An unavailable Forever list is not proof of absence; old shims miss
  -- Forever-specific imbues, so do not report a missing coating.
  return nil
 end
 if type(GetWeaponEnchantInfo)=="function" then
  local ok,on,ms,_,id,off,oms,_,oid=pcall(GetWeaponEnchantInfo)
  if not ok then return nil end
  if slot==17 then on,ms,id=off,oms,oid end
  on,ms,id=G.plain(on),G.plain(ms),G.plain(id)
  if on==true or on==1 then return true,ms,names and id and names[id] end
  if on==false or on==0 then return false end
 end
end

function G.itemCount(id)
 local count=G.read(C_Item and C_Item.GetItemCount or GetItemCount,id,false)
 if type(count)=="number" and count>=0 then return count end
end
end)
