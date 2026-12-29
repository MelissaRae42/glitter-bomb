local _, Suite = ...
Suite:RegisterFile("Bomb", function(...)
local GlitterCore = Suite.core
local addon,G=...
local sparkle="Interface\\AddOns\\"..addon.."\\Art\\Sparkle"
local pi,sin,cos=math.pi,math.sin,math.cos
local sides={
 {"edgeTop","TOPLEFT",true,1},
 {"edgeBottom","BOTTOMLEFT",true,-1},
 {"edgeLeft","TOPLEFT",false,1},
 {"edgeRight","TOPRIGHT",false,-1},
}
local function sprite(f)
 local t=f:CreateTexture(nil,"ARTWORK")
 t:SetTexture(sparkle)
 t:SetBlendMode("ADD")
 return t
end

local function reset(p,age)
 p.life=2.6+math.random()*2.7
 p.age=age*p.life
 p.origin=math.random()
 p.phase=math.random()*2*pi
 p.distance=.35+.65*math.random()
 p.size=math.random()<.22 and math.random(15,23) or math.random(5,12)
 p.drift=math.random(-13,13)
end

-- Positions are relative to the playable area. The docked bar stays clear.
local function place(texture,f,side,along,depth)
 local x,y
 if side[3] then x,y=along,-depth*side[4]
 else x,y=depth*side[4],-along end
 texture:ClearAllPoints()
 texture:SetPoint("CENTER",f,side[2],x,y)
end

function G.initExtras(d)
 local defaults={edgeTop=true,edgeBottom=true,edgeLeft=false,edgeRight=false,
  glitterDensity=4,glitterLight=85,glitterDepth=65,glitterStyle="Sparkles"}
 for k,v in pairs(defaults) do if d[k]==nil then d[k]=v end end
 local f=CreateFrame("Frame","GlitterBombEdgeLights",UIParent)
 f:SetAllPoints(UIParent)
 f:SetFrameStrata("LOW")
 f:EnableMouse(false)
 local pool,active={},{}
 local elapsed,clock=0,0
 local function draw(dt)
  clock=clock+dt
  local w,h=f:GetWidth(),f:GetHeight()
  local theme=G.themes[d.theme] or G.themes[1]
  local brightness=d.glitterLight/100
  for _,p in ipairs(active) do
   local side=p.side
   local length=side[3] and w or h
   local t=p.tex
   if p.theme~=theme then
    GlitterCore:TintArtwork(t,GlitterCore:ThemeColor(p.colorIndex),p.white)
    p.theme=theme
   end
   if p.shine then
    -- A narrow sweep along the rim, with a brighter point at its center.
    local u=(clock/11+p.phase)%1
    local fade=sin(pi*u)^2
    local pos=(side[4]==1 and u or 1-u)*length
    local span=math.min(length*.22,175)
    if p.core then t:SetSize(18,18)
    elseif side[3] then t:SetSize(span,7) else t:SetSize(7,span) end
    t:SetAlpha(brightness*fade*(p.core and 1 or .66))
    place(t,f,side,pos,3)
   else
    p.age=p.age+dt
    if p.age>=p.life then reset(p,0) end
    local u=p.age/p.life
    local pulse=.5+.5*sin(p.phase+clock*3.4)
    local fade=sin(pi*u)
    local size=p.size*(.68+.32*pulse)
    local along=10+p.origin*math.max(0,length-20)+p.drift*u+4*cos(p.phase+u*pi)
    t:SetSize(size,size)
    t:SetAlpha(brightness*fade*(.46+.54*pulse))
    place(t,f,side,along,3+d.glitterDepth*p.distance*(1-(1-u)^2))
   end
  end
 end
 local function tick(_,dt)
  elapsed=elapsed+dt
  if elapsed<1/30 then return end
  draw(math.min(elapsed,.15))
  elapsed=0
 end
 local function sync()
  -- Reuse textures across edge switches, density changes and resolution changes.
  for _,p in ipairs(active) do p.tex:Hide() end
  active={}
  for i,side in ipairs(sides) do
   if d[side[1]] then
    local bank=pool[i] or {}
    pool[i]=bank
    local function use(index,shine,core)
     local p=bank[index]
     if not p then
      p={tex=sprite(f),side=side,shine=shine,core=core,colorIndex=index+i,white=core and .86 or (index%4)*.16}
      if shine then p.phase=(i-1)*.23 else reset(p,math.random()) end
      bank[index]=p
     end
     p.tex:Show()
     active[#active+1]=p
    end
    if d.glitterStyle~="Sparkles" then use(1,true,false) use(2,true,true) end
    if d.glitterStyle~="Shimmer" then
     local length=side[3] and f:GetWidth() or f:GetHeight()
     local count=math.min(44,math.max(4,math.floor(length*d.glitterDensity/150)))
     for n=1,count do use(n+2,false,false) end
    end
   end
  end
  f:SetScript("OnUpdate",#active>0 and tick or nil)
  f:SetShown(#active>0)
  if #active>0 then draw(0) end
 end
 f:SetScript("OnSizeChanged",sync)
 sync()
 return sync
end

end)
