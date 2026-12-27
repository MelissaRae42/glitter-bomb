local addon,G=...
local art="Interface\\AddOns\\"..addon.."\\Art\\"
local sin,cos,pi,random=math.sin,math.cos,math.pi,math.random
local verbs={hugs="loveHugs",pats="lovePats",pets="lovePats",kisses="loveKisses",
 cuddles="loveOther",snuggles="loveOther",comforts="loveOther",nuzzles="loveOther",
 squeezes="loveOther",tickles="loveOther"}
local function affection(text,d)
 if type(text)~="string" then return false end
 text=text:lower():gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
 if text:match("^%s*you%s") then return false end
 for verb,key in pairs(verbs) do
  local tail=text:match("%s"..verb.."%s+(.+)")
  if tail and (tail:match("^you%f[%A]") or tail:match("^your head%f[%A]")) then return d[key] end
 end
 return (d.loveKisses and text:find(" blows you a kiss",1,true)) or
  (d.loveHugs and text:find(" gives you a hug",1,true))
end
local palette={Pink={1,.12,.55},Lavender={.7,.38,1},["Ice blue"]={.25,.8,1},
 Mint={.23,1,.63},Gold={1,.77,.27}}
local rainbow={palette.Pink,palette.Lavender,palette["Ice blue"],palette.Mint,palette.Gold,{1,.38,.14}}
function G.initMouse(d)
 local defaults={mouseTrail=true,hugHearts=true,levelStars=true,trailStyle="Sparkles",
  trailColor="Theme",trailLength=100,trailDensity=100,trailSize=100,trailLight=100,
  loveHugs=true,lovePats=true,loveKisses=true,loveOther=true,loveStyle="Float",
  loveCount=38,loveTime=100,loveSize=100,dingCount=150,dingSize=100,dingTime=100,
  dingColor="Theme + gold",dingStyle="Burst",dingLight=100}
 for key,value in pairs(defaults) do if d[key]==nil then d[key]=value end end
 local f=CreateFrame("Frame","GlitterBombMouse",UIParent)
 f:SetAllPoints(UIParent)
 f:SetFrameStrata("TOOLTIP")
 f:EnableMouse(false)
 local trail,hearts,stars={},{},{}
 local lastX,lastY,index,preview=nil,nil,0,0
 local function reset(bank)
  for _,p in ipairs(bank) do p.t:Hide() p.live=false end
 end
 local function particle(bank,i)
  local p=bank[i]
  if not p then
   local t=f:CreateTexture(nil,"ARTWORK")
   t:SetTexture(art..(bank==hearts and "Heart" or "Sparkle"))
   if bank~=hearts then t:SetBlendMode("ADD") end
   p={t=t}
   bank[i]=p
  end
  p.live=true
  p.t:Hide()
  p.phase=random()*2*pi
  return p
 end
 local function paint(p,x,y,size,alpha)
  local t=p.t
  t:ClearAllPoints()
  t:SetPoint("CENTER",f,"BOTTOMLEFT",x,y)
  t:SetSize(size,size)
  t:SetAlpha(alpha)
  t:Show()
 end
 local function tint(p,white,color,i)
  local c=palette[color]
  if color=="Rainbow" then c=rainbow[1+(i-1)%#rainbow] end
  c=c or (G.themes[d.theme] or G.themes[1])[4]
  p.t:SetVertexColor(c[1]*(1-white)+white,c[2]*(1-white)+white,c[3]*(1-white)+white)
 end
 local function follow(dt)
  local x,y=GetCursorPosition()
  local scale=f:GetEffectiveScale()
  -- Cursor coordinates start at the screen edge. The particle frame
  -- follows UIParent, which moves when the bar docks at the bottom.
  local left,bottom=f:GetLeft(),f:GetBottom()
  if not left or not bottom then lastX=nil return end
  x,y=x/scale-left,y/scale-bottom
  if lastX then
   local dx,dy=x-lastX,y-lastY
   local distance=math.sqrt(dx*dx+dy*dy)
   if distance<1 then return end
   if distance<450 and dt<.15 then
    local n=math.min(24,math.ceil(distance*d.trailDensity/500))
    for j=1,n do
     index=index%math.max(96,math.min(256,math.ceil(.0096*d.trailDensity*d.trailLength)))+1
     local p=particle(trail,index)
     p.x,p.y=lastX+dx*j/n,lastY+dy*j/n
     p.age=-dt*(j/n)
     local glitter=index%5==0
     p.life=glitter and .44 or .21
     p.size=glitter and random(14,22) or 10
     p.drift=glitter and random(-14,14) or 0
     local style=d.trailStyle
     local gem=style=="Hearts" and index%7==0
     if gem~=p.gem then
      p.gem=gem
      p.t:SetTexture(art..(gem and "Heart" or "Sparkle"))
      p.t:SetBlendMode(gem and "BLEND" or "ADD")
     end
     if style=="Comet" then
      p.size,p.life,p.drift=16,.32,0
     elseif style=="Fairy dust" then
      p.size,p.life,p.drift=random(5,15),.55,random(-32,32)
     elseif style=="Hearts" then
      p.size,p.life,p.drift=gem and 18 or 7,gem and .56 or .19,gem and random(-18,18) or 0
     end
     p.size=p.size*d.trailSize/100
     p.life=p.life*d.trailLength/100
     if gem then p.t:SetVertexColor(1,1,1)
     else tint(p,glitter and .42 or .03,d.trailColor,math.ceil(index/4)) end
    end
   end
  end
  lastX,lastY=x,y
 end
 local function animate(bank,dt)
  local live=false
  for _,p in ipairs(bank) do
   if p.live then
    p.age=p.age+dt
    local u=p.age/p.life
    if u>=1 then p.live=false p.t:Hide()
    elseif u<0 then live=true
    else
     live=true
     if bank==trail then
      paint(p,p.x+p.drift*u,p.y+math.abs(p.drift)*u,p.size*(1-.72*u),.88*(1-u)^1.5*d.trailLight/100)
     elseif bank==hearts then
      local wave=sin(p.phase+u*(p.flutter and 15 or 6))
      paint(p,p.x+wave*(p.flutter and 62 or 27),p.y+u*p.dy,p.size*(.92+.08*wave),.89*math.min(1,u*6,(1-u)*3))
     else
      local r=p.shower and u or 1-(1-u)^3
      local flash=.7+.3*sin(p.phase+u*17)
      paint(p,p.x+p.dx*r,p.y+p.dy*r-65*u*u,p.size*flash,math.min(1,u*12,(1-u)*2)*flash*d.dingLight/100)
     end
    end
   end
  end
  return live
 end
 local function tick(_,dt)
  preview=math.max(0,preview-dt)
  if d.mouseTrail or preview>0 then follow(dt) else lastX=nil end
  local a=animate(trail,dt)
  local b=animate(hearts,dt)
  local c=animate(stars,dt)
  if not (a or b or c or d.mouseTrail or preview>0) then f:SetScript("OnUpdate",nil) end
 end
 local function burst(bank)
  local w,h=f:GetWidth(),f:GetHeight()
  reset(bank)
  if bank==hearts then
   for i=1,d.loveCount do
    local p=particle(bank,i)
    p.age,p.life=-random()*.85,2.1+random()*1.5
    p.x,p.y=w*((i-1+random())/d.loveCount),h*(random()*.79-.04)
    p.dy,p.size=h*(.19+.21*random()),random(14,36)
    p.flutter=d.loveStyle=="Flutter"
    if d.loveStyle=="Bubble up" then p.y=-20 p.dy=h*(.7+.45*random()) end
    p.size=p.size*d.loveSize/100
    p.life=p.life*d.loveTime/100
   end
  else
   for i=1,d.dingCount do
    local p=particle(bank,i)
    local angle=i*2.39996
    local radius=.52*math.sqrt(random())
    p.age,p.life=-random()*.36,1.25+random()*1.25
    p.x,p.y=w*.5,h*.53
    p.dx,p.dy=w*radius*cos(angle),h*radius*sin(angle)
    p.size=random(12,42)
    p.shower=d.dingStyle=="Star shower"
    if p.shower then
     p.x,p.y=w*random(),h+20
     p.dx,p.dy=random(-65,65),-h
     p.age=-random()*.9
    elseif d.dingStyle=="Fireworks" then
     local cluster=i%3
     p.x,p.y=w*(.2+.3*cluster),h*(cluster==1 and .69 or .44)
     p.dx,p.dy=p.dx*.48,p.dy*.65
     p.age=p.age-cluster*.27
    end
    p.life=p.life*d.dingTime/100
    p.size=p.size*d.dingSize/100
    local color=d.dingColor
    if color=="Theme + gold" and i%3==0 then color="Gold" end
    tint(p,random()*.55,color,i)
   end
  end
  f:SetScript("OnUpdate",tick)
 end
 local function sync()
  if not d.mouseTrail then preview=0 lastX=nil reset(trail) end
  if not d.hugHearts then reset(hearts) end
  if not d.levelStars then reset(stars) end
  f:SetScript("OnUpdate",tick)
 end
 function G.previewMouse(kind)
  if kind=="trail" then preview=5 f:SetScript("OnUpdate",tick)
  elseif kind=="heart" then burst(hearts)
  else burst(stars) end
 end
 f:RegisterEvent("CHAT_MSG_TEXT_EMOTE")
 f:RegisterEvent("PLAYER_LEVEL_UP")
 f:SetScript("OnEvent",function(_,event,text)
  if event=="PLAYER_LEVEL_UP" then
   if d.levelStars then burst(stars) end
  elseif d.hugHearts and affection(text,d) then burst(hearts) end
 end)
 f:SetScript("OnHide",function()
  lastX=nil
  reset(trail) reset(hearts) reset(stars)
 end)
 sync()
 return sync
end
