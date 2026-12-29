local _, Suite = ...
Suite:RegisterFile("Bar", function(...)
local GlitterCore = Suite.core
local _,G=...
local groups={"left","center","right"}

-- Upgrade the original combined Health tab without changing its visibility,
-- region or neighbors. Explicit metric preferences/placements win over old
-- data if an imported profile contains both schemas.
function G.migrateHealthStats(d)
 local keys={"healthMove","healthExercise","healthExplore"}
 local combined=d.healthStats
 if combined==nil and type(d.order)=="table" then
  for _,side in ipairs(groups) do
   if type(d.order[side])=="table" then
    for _,key in ipairs(d.order[side]) do if key=="healthStats" then combined=true end end
   end
  end
 end
 for _,key in ipairs(keys) do
  if d[key]==nil then
   if combined~=nil then d[key]=combined~=false
   else d[key]=key~="healthExplore" end
  end
 end
 d.healthStats=nil
 if type(d.order)~="table" then return end
 local explicit={}
 for _,side in ipairs(groups) do
  if type(d.order[side])=="table" then
   for _,key in ipairs(d.order[side]) do explicit[key]=true end
  end
 end
 local expanded=false
 for _,side in ipairs(groups) do
  local old=d.order[side]
  if type(old)=="table" then
   local new={}
   for _,key in ipairs(old) do
    if key=="healthStats" then
     if not expanded then
      for _,metric in ipairs(keys) do
       if not explicit[metric] then new[#new+1]=metric end
      end
      expanded=true
     end
    else new[#new+1]=key end
   end
   d.order[side]=new
  end
 end
end

-- Capture the original implicit order for an upgrade, before factory
-- placement is applied. Keep class-specific keys in their native order.
function G.legacyOrder(tabs)
 local result={left={},center={},right={}}
 for _,b in ipairs(tabs) do
  if b.key then table.insert(result[b.home or b.group],b.key) end
 end
 return result
end

function G.factoryOrder(tabs)
 local result={
  left={"friends","guild","xp","zone","healthMove","healthExercise","healthExplore","hugStats","bags","mail"},
  center={},
  right={"gold","ping","fps","notes"},
 }
 for _,b in ipairs(tabs) do
  if b.key and (b.home or b.group)=="center" then table.insert(result.center,b.key) end
 end
 table.insert(result.center,"clock")
 table.insert(result.center,"gear")
 return result
end

-- Store keys only. Hidden modules retain their place across edits.
function G.orderTabs(tabs,saved)
 local byKey,ordered,used={},{},{}
 local cog
 for _,b in ipairs(tabs) do
  if b.key then
   b.home=b.home or b.group
   byKey[b.key]=b
  else cog=b end
 end
 local buckets={left={},center={},right={}}
 local function add(b,group)
  if b and not used[b] then
   b.group=group
   table.insert(buckets[group],b)
   used[b]=true
  end
 end
 for _,group in ipairs(groups) do
  local keys=type(saved)=="table" and saved[group]
  if type(keys)=="table" then
   for _,key in ipairs(keys) do add(byKey[key],group) end
  end
 end
 for _,b in ipairs(tabs) do if b.key then add(b,b.home) end end
 for _,group in ipairs(groups) do
  for _,b in ipairs(buckets[group]) do ordered[#ordered+1]=b end
 end
 ordered[#ordered+1]=cog
 return ordered
end

-- Hit-test the original layout, keeping the drop marker steady during drag.
function G.dropTarget(tabs,width,x)
 local bounds={left={0,0},center={width/2,width/2},right={width,width}}
 for _,b in ipairs(tabs) do
  if b:IsShown() then
   local r=bounds[b.group]
   r[1]=math.min(r[1],b.startX)
   r[2]=math.max(r[2],b.endX)
  end
 end
 -- Leave an empty center reachable even when one side fills most of the bar.
 if bounds.center[1]==bounds.center[2] then
  local l,r=bounds.left[2],bounds.right[1]
  local mid=math.max(l,math.min(width/2,r))
  bounds.center={mid,mid}
  if x>=l and x<=r and math.abs(x-mid)<=14 then return "center",nil,mid end
 end
 local group="center"
 if x<(bounds.left[2]+bounds.center[1])/2 then group="left"
 elseif x>(bounds.center[2]+bounds.right[1])/2 then group="right" end
 local marker=bounds[group][1]
 for _,b in ipairs(tabs) do
  if b.group==group and b:IsShown() then
   if not b.key or x<(b.startX+b.endX)/2 then return group,b,b.startX end
   marker=b.endX
  end
 end
 return group,nil,marker
end

function G.moveTab(tabs,source,group,before,saved)
 if not source or not source.key or before==source or (group~="left" and group~="center" and group~="right") then return end
 local order={left={},center={},right={}}
 local known={}
 for _,b in ipairs(tabs) do
  if b.key then known[b.key]=true end
  if b==before then table.insert(order[group],source.key) end
  if b.key and b~=source then table.insert(order[b.group],b.key) end
 end
 if not before then table.insert(order[group],source.key) end
 -- A Default profile may contain class tabs that this character cannot use.
 -- Keep those keys and their region instead of silently dropping them.
 for _,side in ipairs(groups) do
  local prior=type(saved)=="table" and saved[side]
  if type(prior)=="table" then
   for _,key in ipairs(prior) do
    if type(key)=="string" and not known[key] then
     order[side][#order[side]+1]=key
     known[key]=true
    end
   end
  end
 end
 return order
end

-- Move one position in its current region, including hidden tabs.
function G.stepTab(tabs,source,direction,saved)
 local members,index={},nil
 for _,b in ipairs(tabs) do
  if b.key and b.group==source.group then
   members[#members+1]=b
   if b==source then index=#members end
  end
 end
 if not index or index+direction<1 or index+direction>#members then return end
 local before=direction<0 and members[index-1] or members[index+2]
 return G.moveTab(tabs,source,source.group,before,saved)
end

end)
