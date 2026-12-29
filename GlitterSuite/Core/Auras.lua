local _,Suite=...

-- Forever can reject indexed aura queries outright while aura data is secret.
-- nil = scan unavailable, {} = confirmed empty. Never treat a partial scan
-- as proof that a buff is missing or use restricted values in Lua operations.
local function secret(v)
 return issecretvalue and issecretvalue(v)
end
local function field(v,kind)
 if not secret(v) and type(v)==kind then return v end
end
local function scan(unit,modern)
 local result={}
 for i=1,40 do
  local name,id,icon,charges,expiry,source,_
  if modern then
   local a=C_UnitAuras.GetBuffDataByIndex(unit,i)
   if secret(a) then return nil end
   if a==nil then break end
   if type(a)~="table" then return nil end
   name,id,icon,charges,expiry,source=a.name,a.spellId,a.icon,a.applications,a.expirationTime,a.sourceUnit
  else
   name,icon,charges,_,_,expiry,source,_,_,id=UnitBuff(unit,i)
   if secret(name) then return nil end
   if name==nil then break end
  end
  if secret(name) or secret(id) or secret(source) then return nil end
  name,id=field(name,"string"),field(id,"number")
  if not name and not id then return nil end
  icon=field(icon,"number") or field(icon,"string")
  charges,expiry,source=field(charges,"number"),field(expiry,"number"),field(source,"string")
  if not expiry or expiry<=0 or expiry>GetTime() then
   result[#result+1]={name=name,spellId=id,icon=icon,applications=charges,expirationTime=expiry,sourceUnit=source}
  end
 end
 return result
end

function Suite:ReadHelpfulAuras(unit)
 local restricted=C_Secrets and C_Secrets.ShouldAurasBeSecret
 if type(restricted)=="function" then
  local ok,value=pcall(restricted)
  if not ok or secret(value) or value~=false then return nil end
 end
 if C_UnitAuras and type(C_UnitAuras.GetBuffDataByIndex)=="function" then
  local ok,result=pcall(scan,unit,true)
  -- A successful call returning unknown (secret or partial data) must not
  -- be retried via a deprecated shim. Only fall back on API failure when
  -- the client has no restriction predicate (older clients).
  if ok then return result end
  if type(restricted)=="function" then return nil end
 end
 if type(UnitBuff)=="function" then
  local ok,result=pcall(scan,unit,false)
  if ok then return result end
 end
end
