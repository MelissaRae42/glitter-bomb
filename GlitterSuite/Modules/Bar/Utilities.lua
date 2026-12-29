local _,Suite=...
Suite:RegisterFile("Bar",function(...)
local _,G=...

-- Optional API adapters for the Forever client and older global APIs.
local function safe(fn,...)
 if type(fn)~="function" then return nil end
 local ok,a,b,c,d,e,f,g,h,i=pcall(fn,...)
 if ok then return a,b,c,d,e,f,g,h,i end
end
local function readable(v) return not issecretvalue or not issecretvalue(v) end
local function count(v)
 if readable(v) and type(v)=="number" and v>=0 then return math.floor(v) end
end
local function str(v)
 if readable(v) and type(v)=="string" and v~="" then return v:gsub("|","||") end
end
local function yes(v) return readable(v) and (v==true or v==1) end
local function unknown(title) return title.." --",{"Information is not available yet."} end
local function addPerson(rows,name,detail)
 if #rows>=12 then return end
 name=str(name)
 if name then rows[#rows+1]=name..(str(detail) and "  /  "..str(detail) or "") end
end
local function listStatus(title,online,total,rows,caption)
 local lines={caption,("%d online / %d total"):format(online,total)}
 for _,row in ipairs(rows) do lines[#lines+1]=row end
 if online>#rows then lines[#lines+1]=("... and %d more online"):format(online-#rows) end
 return ("%s %d"):format(title,online),lines
end

function G.friends()
 local modern=C_FriendList
 local total,legacyOnline=safe(modern and modern.GetNumFriends or GetNumFriends)
 total=count(total)
 if not total then return unknown("Friends") end
 local online=count(safe(modern and modern.GetNumOnlineFriends)) or count(legacyOnline)
 local rows,scanned,valid={},0,0
 for i=1,math.min(total,1000) do
  local name,area,connected
  if modern and modern.GetFriendInfoByIndex then
   local info=safe(modern.GetFriendInfoByIndex,i)
   if readable(info) and type(info)=="table" then
    name,area,connected=info.name,info.area,info.connected
   end
  else
   local n,_,_,a,c=safe(GetFriendInfo,i)
   name,area,connected=n,a,c
  end
  if str(name) then
   valid=valid+1
   if yes(connected) then scanned=scanned+1 addPerson(rows,name,area) end
  end
  if online and (scanned>=online or #rows>=12) then break end
 end
 if not online and valid<total then return unknown("Friends") end
 return listStatus("Friends",online or scanned,total,rows,"Character friends (not Battle.net).")
end

local lastRosterRequest
function G.guild()
 local inGuild=safe(IsInGuild)
 if readable(inGuild) and inGuild==false then return "Guild --",{"You are not in a guild."} end
 local now=GetTime and GetTime() or 0
 if (not lastRosterRequest or now-lastRosterRequest>=60) and yes(inGuild) then
  lastRosterRequest=now
  safe(C_GuildInfo and C_GuildInfo.GuildRoster or GuildRoster)
 end
 local total,online=safe(GetNumGuildMembers)
 total,online=count(total),count(online)
 if not total or (total==0 and yes(inGuild)) then return unknown("Guild") end
 local rows,scanned,valid={},0,0
 for i=1,math.min(total,2000) do
  local name,_,_,_,_,zone,_,_,connected=safe(GetGuildRosterInfo,i)
  if str(name) then
   valid=valid+1
   if yes(connected) then scanned=scanned+1 addPerson(rows,name,zone) end
  end
  if online and (scanned>=online or #rows>=12) then break end
 end
 if not online and valid<total then return unknown("Guild") end
 return listStatus("Guild",online or scanned,total,rows,"Guild members online.")
end

function G.bags()
 local container=C_Container
 local freeFn=container and container.GetContainerNumFreeSlots or GetContainerNumFreeSlots
 local sizeFn=container and container.GetContainerNumSlots or GetContainerNumSlots
 if not freeFn or not sizeFn then return unknown("Bags") end
 local last=count(NUM_TOTAL_EQUIPPED_BAG_SLOTS) or count(NUM_BAG_SLOTS) or 4
 last=math.min(5,last)
 if Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag==5 then last=5 end
 local free,total,general,special=0,0,0,0
 local rows={}
 for bag=0,last do
  local size=count(safe(sizeFn,bag))
  if size and size>0 then
   local n,family=safe(freeFn,bag)
   n,family=count(n),count(family)
   if not n then return unknown("Bags") end
   n=math.min(size,n)
   free,total=free+n,total+size
   if family and family~=0 then special=special+n else general=general+n end
   rows[#rows+1]=("%s: %d / %d free"):format(bag==0 and "Backpack" or bag==5 and "Reagent bag" or "Bag "..bag,n,size)
  end
 end
 if total==0 then return unknown("Bags") end
 table.insert(rows,1,("%d / %d empty carried slots"):format(free,total))
 table.insert(rows,2,("%d general / %d specialty slots free"):format(general,special))
 return ("Bags %d/%d"):format(free,total),rows
end

function G.mail()
 local new=safe(HasNewMail)
 if not readable(new) or new==nil then return unknown("Mail") end
 local lines={yes(new) and "New mail is waiting at a mailbox." or "No new mail indicator."}
 if yes(new) then
  local a,b,c=safe(GetLatestThreeSenders)
  local function sender(name)
   local text=str(name)
   if text then lines[#lines+1]="From: "..text end
  end
  sender(a) sender(b) sender(c)
 end
 return yes(new) and "Mail!" or "Mail --",lines
end

function G.experience()
 local current,maximum=count(safe(UnitXP,"player")),count(safe(UnitXPMax,"player"))
 if not current or not maximum or maximum==0 then return "XP --",{"No experience progress available."} end
 local rested=count(safe(GetXPExhaustion)) or 0
 local percent=math.min(100,math.floor(current*100/maximum))
 return ("XP %d%%"):format(percent),{
  ("%d / %d XP"):format(current,maximum),
  ("%d XP to next level"):format(math.max(0,maximum-current)),
  ("%d rested XP available"):format(rested)}
end

function G.zone()
 local zone=str(safe(GetRealZoneText)) or str(safe(GetZoneText))
 if not zone then return unknown("Zone") end
 local sub=str(safe(GetSubZoneText))
 return zone,{zone,sub and sub~=zone and sub or "Click to open the world map."}
end

local function open(first,second,frame)
 if InCombatLockdown and InCombatLockdown() then return end
 if type(first)=="function" then pcall(first)
 elseif type(second)=="function" then pcall(second)
 elseif frame and frame.Show then frame:Show() end
end
function G.openFriends() open(ToggleFriendsFrame,nil,FriendsFrame) end
function G.openGuild() open(ToggleGuildFrame,ToggleCommunitiesFrame,GuildFrame or CommunitiesFrame) end
function G.openBags() open(ToggleAllBags,OpenAllBags) end
function G.openMap() open(ToggleWorldMap,nil,WorldMapFrame) end

-- Read on demand and invalidate on events. Do not scan large social rosters
-- once per second or issue a guild roster request for every bar refresh.
function G.utilityCache()
 local cache,dirty={},{}
 local intervals={friends=15,guild=20,bags=3,mail=5,xp=2,zone=5}
 local readers={friends=G.friends,guild=G.guild,bags=G.bags,mail=G.mail,xp=G.experience,zone=G.zone}
 local events={FRIENDLIST_UPDATE="friends",GUILD_ROSTER_UPDATE="guild",PLAYER_GUILD_UPDATE="guild",
  BAG_UPDATE="bags",BAG_UPDATE_DELAYED="bags",UPDATE_PENDING_MAIL="mail",
  PLAYER_XP_UPDATE="xp",PLAYER_LEVEL_UP="xp",UPDATE_EXHAUSTION="xp",
  ZONE_CHANGED="zone",ZONE_CHANGED_INDOORS="zone",ZONE_CHANGED_NEW_AREA="zone"}
 local frame=CreateFrame("Frame")
 for event in pairs(events) do pcall(frame.RegisterEvent,frame,event) end
 frame:SetScript("OnEvent",function(_,event) if events[event] then dirty[events[event]]=true end end)
 return function(key)
  local now=GetTime and GetTime() or 0
  local old=cache[key]
  if not old or dirty[key] or now-old.stamp>=intervals[key] then
   local value,lines=readers[key]()
   old={stamp=now,value=value,lines=lines}
   cache[key]=old
   dirty[key]=nil
  end
  return old.value,old.lines
 end
end

end)
