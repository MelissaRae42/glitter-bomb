local _, Suite = ...
Suite:RegisterFile("Bomb", function(...)
local GlitterCore = Suite.core
local _,G=...
local skin=G.skin
local accent,white,muted="accent","text","muted"

local function label(parent,x,y,value,color,font)
 local t=parent:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight")
 t:SetPoint("TOPLEFT",x,-GlitterCore:SectionY(parent,y))
 skin.text(t,color or white)
 GlitterCore:StyleText(t,font=="GameFontNormalLarge" and 22 or 15)
 t:SetText(value)
 return t
end

local function rule(parent,x,y,width)
 skin.rule(parent,x,GlitterCore:SectionY(parent,y),width)
end

local function button(parent,x,y,width,title,click)
 local b=CreateFrame("Button",nil,parent)
 b:SetSize(width,26)
 b:SetPoint("TOPLEFT",x,-GlitterCore:SectionY(parent,y))
 skin.button(b,width)
 b:SetText(title)
 b:SetScript("OnClick",click)
 return b
end

function G.buildOptions(panel,d,warlock,refresh,position,relock,reset)
 local pages,nav,featurePages={},{},{}
 local owners,disabled={},{}
 local function selectPage(key)
  if key=="general" then key="extras" end
  if disabled[key] then return end
  for id,page in pairs(featurePages) do GlitterCore:ShowSettingsSection(page,id==key) end
  for id,page in pairs(pages) do
   GlitterCore:ShowSettingsSection(page,id==key)
   local active=id==key or owners[key]==id
   if nav[id] then nav[id](active) end
  end
  if G.tourPage then G.tourPage(key) end
 end
 function G.openOptions(key)
  selectPage(key or "extras")
  GlitterCore:Open("GlitterBomb")
 end
 -- The Suite owns the only outer window. This header is flat, with
 -- horizontal section buttons and no old standalone sidebar or borders.
 local side=CreateFrame("Frame",nil,panel)
 side:SetSize(660,92)
 side:SetPoint("TOPLEFT",0,0)
 GlitterCore:Label(side,"Glitter Bomb",24,16,nil,nil,30)
 local sections={{"extras","Sparkle"},{"mouse","Mouse"},{"afk","AFK"},{"love","Love"},{"ding","DING"}}
 local tabWidth=96
 for i,item in ipairs(sections) do
  local key,title=item[1],item[2]
  nav[key]=GlitterCore:SectionTab(side,title,24+(i-1)*(tabWidth+7),tabWidth,function() selectPage(key) end)
  pages[key]=GlitterCore:CreateSettingsSection(panel,false)
 end
 panel.glitterPages=pages
 panel.glitterFeaturePages=featurePages
 panel.glitterSelectPage=selectPage
 local function check(page,x,y,title,db,key,invert,apply)
  local b=CreateFrame("CheckButton",nil,page)
  skin.checkbox(b)
  b:SetPoint("TOPLEFT",x,-GlitterCore:SectionY(page,y))
  local t=label(b,35,9,title)
  b:SetHitRectInsets(0,-t:GetStringWidth()-6,0,0)
  local function sync() b:SetChecked((db[key]==true)~=invert) end
  sync()
  b:SetScript("OnShow",sync)
  b:SetScript("OnClick",function()
   db[key]=(not not b:GetChecked())~=invert
   if apply then apply() end
   refresh()
  end)
  return b
 end
 local function option(page,x,y,title,key,apply)
  return check(page,x,y,title,d,key,false,apply)
 end
 local function step(page,y,title,get,set,amount)
  label(page,0,y+6,title)
  local value=label(page,312,y+6,"",accent)
  local function change(delta)
   if delta~=0 then set(delta) refresh() end
   value:SetText(get())
  end
  button(page,258,y,38,"-",function() change(-amount) end)
  button(page,396,y,38,"+",function() change(amount) end)
  change(0)
 end
 local function cycle(page,y,title,list,key,name,current,apply)
  local index=1
  for i,option in ipairs(list) do if option[key]==current then index=i end end
  local b
  local function draw() b:SetText(title.."   /   "..list[index][name].."     >") end
  b=button(page,0,y,434,"",function()
   index=index%#list+1
   apply(list[index],index)
   draw()
   refresh()
  end)
  draw()
 end

 local function choose(page,y,title,key,values)
  local list={}
  for i,v in ipairs(values) do list[i]={v} end
  cycle(page,y,title,list,1,1,d[key],function(row) d[key]=row[1] end)
 end
 local function adjust(page,y,title,key,lo,hi,delta,unit)
  step(page,y,title,function() return d[key]..(unit or "") end,
   function(n) d[key]=math.min(hi,math.max(lo,d[key]+n)) end,delta)
 end
 local function effect(page,title,key,preview,caption)
  option(page,0,65,title,key,G.syncMouse)
  button(page,274,68,160,caption,function() G.previewMouse(preview) end)
  rule(page,0,116,434)
 end
 local mouse=pages.mouse
 effect(mouse,"Sparkling cursor trail","mouseTrail","trail","Try for 5 seconds")
 label(mouse,0,137,"TRAIL DESIGN",accent)
 choose(mouse,164,"Style","trailStyle",{"Sparkles","Comet","Fairy dust","Hearts"})
 adjust(mouse,210,"Trail length","trailLength",30,250,10,"%")
 adjust(mouse,252,"Particle size","trailSize",40,200,10,"%")
 adjust(mouse,294,"Density","trailDensity",40,180,10,"%")
 adjust(mouse,336,"Brightness","trailLight",10,100,5,"%")
 label(mouse,0,443,"Move your mouse to try the trail.",muted)

 local afk=pages.afk
 option(afk,0,65,"AFK screen","afkScreen",G.syncAway)
 button(afk,274,68,160,"Preview AFK",G.previewAway)
 rule(afk,0,116,434)
 label(afk,0,138,"CAMERA AND ARTWORK",accent)
 option(afk,0,164,"AFK camera orbit","afkOrbit")
 option(afk,218,164,"AFK sparkles","afkLights")
 adjust(afk,212,"Orbit speed","afkSpeed",25,200,25,"%")
 adjust(afk,255,"Background dimming","afkDim",0,80,4,"%")
 adjust(afk,298,"Artwork height","afkHeight",18,35,1,"%")
 rule(afk,0,348,434)
 label(afk,0,367,"ON SCREEN",accent)
 option(afk,0,395,"AFK group chat","afkChat")
 option(afk,218,395,"Away timer","afkTimer")
 option(afk,0,439,"Character name, level and class","afkIdentity")

 local love=pages.love
 effect(love,"Floating hearts","hugHearts","heart","Send me hearts")
 label(love,0,138,"INCOMING EMOTES",accent)
 option(love,0,162,"Hugs","loveHugs")
 option(love,218,162,"Pats and pets","lovePats")
 option(love,0,202,"Kisses","loveKisses")
 option(love,218,202,"Other affection","loveOther")
 rule(love,0,252,434)
 choose(love,275,"Motion","loveStyle",{"Float","Bubble up","Flutter"})
 adjust(love,321,"Number of hearts","loveCount",6,78,4)
 adjust(love,363,"Heart size","loveSize",40,200,10,"%")
 adjust(love,405,"Duration","loveTime",40,200,10,"%")
 label(love,0,465,"Other affection includes cuddles, nuzzles and tickles.",muted)

 local ding=pages.ding
 effect(ding,"Level-up celebration","levelStars","level","Ding!")
 label(ding,0,138,"SPARKLE EXPLOSION",accent)
 choose(ding,164,"Pattern","dingStyle",{"Burst","Fireworks","Star shower"})
 adjust(ding,210,"Sparkle count","dingCount",30,240,15)
 adjust(ding,252,"Sparkle size","dingSize",40,200,10,"%")
 adjust(ding,294,"Duration","dingTime",40,250,10,"%")
 adjust(ding,336,"Brightness","dingLight",10,100,5,"%")
 label(ding,0,443,"Preview any pattern without waiting for a level-up.",muted)
 local extras=pages.extras
 label(extras,0,66,"SCREEN EDGES",accent)
 local edges={}
 for i,item in ipairs({{"edgeTop","Top"},{"edgeBottom","Bottom"},{"edgeLeft","Left"},{"edgeRight","Right"}}) do
  edges[item[1]]=option(extras,((i-1)%2)*218,91+math.floor((i-1)/2)*36,item[2],item[1],G.syncExtras)
 end
 local function setEdges(on)
  for key,box in pairs(edges) do
   d[key]=on
   box:SetChecked(on)
  end
  G.syncExtras()
 end
 button(extras,0,177,208,"All edges",function() setEdges(true) end)
 button(extras,224,177,210,"Turn off",function() setEdges(false) end)
 rule(extras,0,224,434)
 label(extras,0,243,"SPARKLE & SHIMMER",accent)
 cycle(extras,270,"Effect",{{"Both"},{"Sparkles"},{"Shimmer"}},1,1,d.glitterStyle,
  function(choice) d.glitterStyle=choice[1] G.syncExtras() end)
 step(extras,310,"Sparkle density",function() return d.glitterDensity end,
  function(n) d.glitterDensity=math.min(4,math.max(1,d.glitterDensity+n)) G.syncExtras() end,1)
 step(extras,349,"Brightness",function() return d.glitterLight.."%" end,
  function(n) d.glitterLight=math.min(100,math.max(5,d.glitterLight+n)) end,5)
 step(extras,388,"Inward drift",function() return d.glitterDepth end,
  function(n) d.glitterDepth=math.min(80,math.max(0,d.glitterDepth+n)) end,5)

 G.buildTour(panel,side,d,selectPage,button)
 button(side,466,16,170,"Replay setup",G.startTour)
 selectPage("extras")
end

end)
