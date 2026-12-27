local _, G = ...
local messages = {
 breath={"Cute fins, gorgeous. Cast Unending Breath!", "You packed souls but forgot air! Cast Unending Breath.", "Fish cosplay requires Unending Breath!"},
 hug={"%d hugs today! The glitter is spreading.", "%d hugs! Somebody alert the cuddle authorities!", "%d hugs and still no restraining order from the plushies!"},
 ring={"%d/3 rings closed! Tiny victory wiggle!", "%d/3 rings! Look at you hauling glorious ass!", "%d/3 rings! Release the confetti goblins!"},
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
 if not active then
  if due[key] and G.dismiss then G.dismiss(key) end
  due[key]=nil
  return
 end
 local d=GlitterBombDB
 if InCombatLockdown() or GetTime() < (due[key] or 0) then return end
 due[key]=d.interval==0 and math.huge or GetTime()+60*d.interval
 G.celebrate(key,value)
end

local buffs={[20707]=true,[20762]=true,[20763]=true,[20764]=true,[20765]=true,[27239]=true}
local function scan(unit,breathOnly)
 if not UnitExists(unit) then return end
 for i=1,40 do
  local id,name,source,expires
  if C_UnitAuras and C_UnitAuras.GetBuffDataByIndex then
   local a=C_UnitAuras.GetBuffDataByIndex(unit,i)
   if not a then break end
   id,name,source,expires=a.spellId,a.name,a.sourceUnit,a.expirationTime
  elseif UnitBuff then
   local n,_,_,_,_,e,s,_,_,spell=UnitBuff(unit,i)
   if not n then break end
   id,name,source,expires=spell,n,s,e
  else break end
  if breathOnly then
   if id==5697 or name=="Unending Breath" then return true end
  elseif (buffs[id] or name=="Soulstone Resurrection") and source and UnitIsUnit(source,"player") then
   return {name=GetUnitName(unit,true),untilTime=expires and expires>0 and time()+math.ceil(expires-GetTime()) or nil}
  end
 end
end
function G.hasBreath()
 return scan("player",true)
end

local function recipient()
 local a=scan("player") or scan("target") or scan("focus")
 if a then return a end
 local prefix=IsInRaid() and "raid" or "party"
 for i=1,GetNumGroupMembers() do
  a=scan(prefix..i)
  if a then return a end
 end
end
local count=C_Item and C_Item.GetItemCount or GetItemCount
local SHARD=6265
-- The explicit slash command works independently of the bar's edit mode.
local function deleteOne(fromCommand)
 local d=GlitterBombDB
 if not fromCommand and (not d.locked or not d.showShards or InCombatLockdown()) then return end
 if type(d.max)~="number" or d.max<1 or d.max%1~=0 then return end
 if not C_Container or not DeleteCursorItem or not GetCursorInfo then
  print("Glitter Bomb: Shard deletion is unavailable on this client.")
  return
 end
 if count(SHARD,false)<=d.max then return end
 if GetCursorInfo() then
  if not fromCommand then print("Glitter Bomb: Empty your cursor first.") end
  return
 end
 -- Count only unlocked shards actually in carried bags, never bank stock.
 local total,bag,slot=0
 for b=0,NUM_BAG_SLOTS or 4 do
  for i=1,C_Container.GetContainerNumSlots(b) do
   local item=C_Container.GetContainerItemInfo(b,i)
   if item and item.itemID==SHARD and not item.isLocked then
    total=total+item.stackCount
    if item.stackCount==1 then bag,slot=b,i end
   end
  end
 end
 if total<=d.max then return end
 if not bag then
  if not fromCommand then print("Glitter Bomb: Separate one shard from the stack first.") end
  return
 end
 C_Container.PickupContainerItem(bag,slot)
 local kind,id=GetCursorInfo()
 if kind=="item" and id==SHARD then
  local ok=pcall(DeleteCursorItem)
  if not ok then print("Glitter Bomb: Could not delete the shard.") end
 end
 if GetCursorInfo() then ClearCursor() end
end
function G.deleteExcessShard()
 deleteOne(false)
end
function G.shardCommand(msg)
 if type(msg)=="string" and msg:lower():match("^%s*delete%s*$") then
  deleteOne(true)
 else
  print("Glitter Bomb: /gbshards delete permanently deletes one Soul Shard above your target per press, even if a spell fails.")
 end
end
local soul={22116,16896,16895,16893,16892,5232}
local cookie={22105,22104,22103,19013,19012,9421,19011,19010,5510,19009,19008,5509,19007,19006,5511,19005,19004,5512}
function G.stoneItem(key)
 for _,id in ipairs(key=="showSS" and soul or cookie) do
  if count(id)>0 then return id end
 end
end
function G.warlock()
 local d=GlitterBombDB
 local n=d.showShards~=false and count(SHARD) or 0
 local hp=d.showHP~=false and G.stoneItem("showHP")
 local ss=d.showSS~=false and G.stoneItem("showSS")
 local a=d.showSS~=false and recipient()
 if a then d.seen=a end
 if d.seen and (not d.seen.untilTime or d.seen.untilTime<=time()) then d.seen=nil end
 local left=a and a.untilTime and a.untilTime-time()
 local status=a and a.name or (d.seen and d.seen.name.."?") or (not ss and "None seen" or "")
 if left then status=status..(" %d:%02d"):format(math.floor(left/60),left%60) end
 if ss then status=status=="" and "Ready" or status.." + Ready" end
 G.remind("low",d.showShards~=false and d.shards and n>0 and n<=d.low,n)
 G.remind("empty",d.showShards~=false and d.shards and n==0)
 G.remind("hp",d.showHP~=false and d.healthstone and not hp)
 G.remind("ss",d.showSS~=false and d.soulstone and not ss and not a and not d.seen)
 G.remind("soon",d.showSS~=false and d.soulstone and left and left<=300,a and a.name)
 local color=n==0 and "ff5555" or n<=d.low and "ffbd54" or n>d.max and "d490ff" or "69efba"
 return "|cff"..color..n.."/"..d.max.."|r",status,hp and "Ready" or "|cffff7777Missing|r",ss,hp
end

-- Creation only stores text. The existing slash command checks the live target
-- and cursor each time the player actually presses the macro.
local shardSpells={
 agony={"GB Agony","Bane of Agony"},
 drain={"GB Drain","Drain Soul"},
}
local function saveMacro(choice)
 local combo=shardSpells[choice]
 local name=combo and combo[1] or "GB Shards"
 local body=combo and "#showtooltip\n/gbshards delete\n/cast "..combo[2] or "/gbshards delete"
 local existing=GetMacroIndexByName(name)
 if existing and existing>0 then
  local _,_,saved=GetMacroInfo(existing)
  if saved and saved:gsub("%s+$","")==body then
   return name.." already exists. Find it in /macro."
  end
  return name.." is taken. Rename the existing macro first."
 end
 if GetNumMacros and MAX_CHARACTER_MACROS then
  local _,used=GetNumMacros()
  if used and used>=MAX_CHARACTER_MACROS then return "Your character macros are full. Free a slot first." end
 end
 local id=CreateMacro(name,combo and 134400 or 134075,body,true)
 if not id or id<=0 then return "Couldn't create the macro. Check your character slots." end
 local created,_,text=GetMacroInfo(id)
 if created~=name or not text or text:gsub("%s+$","")~=body then
  return "Check "..name.." in /macro. Couldn't verify the saved text."
 end
 return "Created "..name..". Drag it from /macro to your action bar."
end
function G.createShardMacro(choice)
 if InCombatLockdown() then return "Create macros after combat." end
 if not CreateMacro or not GetMacroInfo or not GetMacroIndexByName then
  return "Macro creation is unavailable on this client."
 end
 local ok,message=pcall(saveMacro,choice)
 if ok then return message end
 return "Couldn't create the macro. Check /macro for a free slot."
end
