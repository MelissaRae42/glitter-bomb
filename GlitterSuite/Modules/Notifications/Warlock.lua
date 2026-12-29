local _, Suite = ...
Suite:RegisterFile("Notifications", function(...)
local GlitterCore = Suite.core
local _, G = ...
local messages = {
 breath={"Cute fins, gorgeous. Cast Unending Breath!", "You packed souls but forgot air! Cast Unending Breath.", "Fish cosplay requires Unending Breath!"},
 low={"%d shards left. Time to go soul shopping!", "Down to %d shards. Who drank all the people juice?", "%d shards left. Your bag demands a sacrifice."},
 empty={"Zero shards. The soul pantry is bare!", "Out of people juice! Go murder something!", "No souls in stock. Your demons demand a manager."},
 hp={"Bake a Healthstone, cupcake!", "Where's your emergency cookie?!", "Healthstone missing. Fel bakery, get your ass in gear!"},
 ss={"Bottle a soul before somebody does something heroic.", "No Soulstone. Who's in charge of the afterlife here?!", "Make a Soulstone, gorgeous. Gravity is still a thing."},
 soon={"%s's Soulstone is almost out of sparkle!", "Death's checking the clock on %s. Soulstone expiring!", "Last call for %s's afterlife insurance!"}
}
local last, due = {}, {}
function G.celebrate(key,value)
 local pool=messages[key]
 local i=math.random(#pool-(last[key] and 1 or 0))
 if last[key] and i>=last[key] then i=i+1 end
 last[key]=i
 local text=pool[i]:format(value)
 if G.alert then G.alert(key,text) end
end

function G.remind(key, active, value)
 local d=Suite.character.modules.Notifications
 if not active or not d.alerts or UnitIsDeadOrGhost("player") then
  if due[key] and G.dismiss then G.dismiss(key) end
  due[key]=nil
  return
 end
 if InCombatLockdown() or GetTime() < (due[key] or 0) then return end
 due[key]=d.interval==0 and math.huge or GetTime()+60*d.interval
 G.celebrate(key,value)
end

local buffs={[20707]=true,[20762]=true,[20763]=true,[20764]=true,[20765]=true,[27239]=true}
local function scan(unit,breathOnly)
 if unit~="player" and not G.read(UnitExists,unit) then return false end
 local auras=G.auras(unit)
 if not auras then return nil end
 for _,a in ipairs(auras) do
  if breathOnly then
   if a.spellId==5697 or a.name=="Unending Breath" then return true end
  elseif (buffs[a.spellId] or a.name=="Soulstone Resurrection") and
   a.sourceUnit and (a.sourceUnit=="player" or G.read(UnitIsUnit,a.sourceUnit,"player")) then
   local name=G.read(GetUnitName,unit,true) or G.read(UnitName,unit)
   if name then return {name=name,untilTime=a.expirationTime and a.expirationTime>0 and time()+math.ceil(a.expirationTime-GetTime()) or nil} end
  end
 end
 return false
end
function G.hasBreath() return scan("player",true) end

local function recipient()
 local unknown=false
 local function check(unit)
  local a=scan(unit)
  if a==nil then unknown=true end
  return a
 end
 local a=check("player") or check("target") or check("focus")
 if a then return a end
 local prefix=G.read(IsInRaid) and "raid" or "party"
 for i=1,G.read(GetNumGroupMembers) or 0 do
  a=check(prefix..i)
  if a then return a end
 end
 if unknown then return nil end
 return false
end
local SHARD=6265
local soul={22116,16896,16895,16893,16892,5232}
local cookie={22105,22104,22103,19013,19012,9421,19011,19010,5510,19009,19008,5509,19007,19006,5511,19005,19004,5512}
function G.stoneItem(key)
 for _,id in ipairs(key=="showSS" and soul or cookie) do
  local count=G.itemCount(id)
  if count==nil then return nil end
  if count>0 then return id end
 end
 return false
end
local function learned(ids)
 for _,id in ipairs(ids) do if G.knows(id) then return true end end
 return false
end
local shardSpells={1120,8288,8289,11675}
local hpSpells={6201,6202,5699,11729,11730}
local ssSpells={693,20752,20755,20756,20757}
function G.warlock()
 local d=Suite.character.modules.Notifications
 local n=G.itemCount(SHARD)
 local hp=d.showHP~=false and G.stoneItem("showHP")
 local ss=d.showSS~=false and G.stoneItem("showSS")
 local a=recipient()
 if a then d.seen=a end
 if d.seen and (not d.seen.untilTime or d.seen.untilTime<=time()) then d.seen=nil end
 local left=a and a.untilTime and a.untilTime-time()
 local status=a and a.name or (d.seen and d.seen.name.."?") or (not ss and "None seen" or "")
 if left then status=status..(" %d:%02d"):format(math.floor(left/60),left%60) end
 if ss then status=status=="" and "Ready" or status.." + Ready" end
 G.remind("low",d.shards and learned(shardSpells) and n and n>0 and n<=d.low,n)
 G.remind("empty",d.shards and learned(shardSpells) and n==0)
 G.remind("hp",d.healthstone and learned(hpSpells) and hp==false)
 G.remind("ss",d.soulstone and learned(ssSpells) and ss==false and a==false and not d.seen)
 G.remind("soon",d.soulstone and left and left>0 and left<=300,a and a.name)
 if n==nil then return "--",status,hp and "Ready" or "--",ss,hp end
 local color=n==0 and "ff5555" or n<=d.low and "ffbd54" or n>d.max and "d490ff" or "69efba"
 return "|cff"..color..n.."/"..d.max.."|r",status,hp and "Ready" or "|cffff7777Missing|r",ss,hp
end


end)
