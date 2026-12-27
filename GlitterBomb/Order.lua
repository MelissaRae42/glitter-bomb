local _,G=...
local groups={"left","center","right"}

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

function G.moveTab(tabs,source,group,before)
 if before==source then return end
 local order={left={},center={},right={}}
 for _,b in ipairs(tabs) do
  if b==before then table.insert(order[group],source.key) end
  if b.key and b~=source then table.insert(order[b.group],b.key) end
 end
 if not before then table.insert(order[group],source.key) end
 return order
end
