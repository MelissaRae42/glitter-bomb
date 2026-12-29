local _, Suite = ...
Suite:RegisterFile("Bomb", function(...)
local GlitterCore = Suite.core
local addon,G=...
local styles={
 PRIEST={"Priest",1,.89,.68},
 WARRIOR={"Warrior",1,.66,.34},
 MAGE={"Mage",.72,.83,1},
 PALADIN={"Paladin",1,.8,.85},
 ROGUE={"Rogue",1,.82,.36},
 DRUID={"Druid",.56,1,.79},
 SHAMAN={"Shaman",.42,.86,1},
 HUNTER={"Hunter",.55,1,.76},
 WARLOCK={"Warlock",.86,.65,1},
 default={"Starlight",1,.66,.82},
}
-- Pool the lights once. The strip owns the textures so they can cross
-- the painted skyline, and never pass over the central clock.
local function lights(strip,style,screen)
 local storm=style=="Shaman"
 local stars={}
 local sin,pi=math.sin,math.pi
 local function sprite(color)
  local t=strip:CreateTexture(nil,"ARTWORK")
  t:SetTexture("Interface\\AddOns\\"..addon.."\\Art\\Sparkle")
  t:SetBlendMode("ADD")
  GlitterCore:TintArtwork(t,color,.10)
  return t
 end
 for i=1,74 do
  local c=GlitterCore:ThemeColor(i)
  local p={star=sprite(c),phase=math.random()*6.28,offset=math.random(),
    period=6+math.random()*9,size=6+math.random()*11}
  if i<=2 then
   p.edge=true
   p.offset=(i-1)*.5
   p.size=27
   p.period=14
  elseif i<=54 then
   p.x=(i%2==0 and .02 or .69)+math.random()*.29
   p.y=.04+math.random()*.18
   p.rise=.24+math.random()*.54
   if storm then
    p.x=(i%2==0 and .075 or .765)+math.random()*.16
    p.wind=(i%2==0 and 1 or -1)*(.03+.065*math.random())
   end
  else
   p.x=.04+.92*math.random()
   p.y=.27+.55*math.random()
   p.rise=.13
  end
  if i%3==0 or p.edge then
   p.glow=sprite(c)
   p.glow:SetPoint("CENTER",p.star,"CENTER")
  end
  stars[i]=p
 end
 local nextDraw=0
 return function(now,enabled)
  if not enabled then
   for _,p in ipairs(stars) do p.star:Hide() if p.glow then p.glow:Hide() end end
   nextDraw=0
   return
  end
  if now<nextDraw then return end
  nextDraw=now+1/30
  local w,h=screen:GetWidth(),screen:GetHeight()
  for _,p in ipairs(stars) do
   local u=(now/p.period+p.offset)%1
   local x,y
   if p.edge then
    x,y=w*u,strip:GetHeight()
   else
    x=w*p.x+sin(now*.73+p.phase)*16+sin(now*.31+p.phase)*22
    if p.wind then x=x+w*p.wind*sin(pi*u) end
    y=h*(p.y+p.rise*u)+sin(now*1.2+p.phase)*6
   end
   local pulse=.5+.5*sin(now*2.6+p.phase)
   local a=sin(pi*u)*(.38+.62*pulse)
   local size=p.size*(.76+.52*pulse)*math.min(1.6,h/840)
   p.star:ClearAllPoints()
   p.star:SetPoint("CENTER",strip,"BOTTOMLEFT",x,y)
   p.star:SetSize(p.edge and size*2 or size,size)
   p.star:SetAlpha(a)
   p.star:Show()
   if p.glow then
    p.glow:SetSize(size*3,size*3)
    p.glow:SetAlpha(a*.23)
    p.glow:Show()
   end
  end
 end
end

local function elapsed(seconds)
 local n=math.max(0,math.floor(seconds))
 if n>=3600 then return ("%d:%02d:%02d"):format(math.floor(n/3600),math.floor(n/60)%60,n%60) end
 return ("%02d:%02d"):format(math.floor(n/60),n%60)
end

local channels={
 CHAT_MSG_GUILD={"Guild",.42,1,.52},
 CHAT_MSG_PARTY={"Party",.55,.82,1},
 CHAT_MSG_PARTY_LEADER={"Party Leader",.55,.82,1},
 CHAT_MSG_INSTANCE_CHAT={"Instance",1,.67,.4},
 CHAT_MSG_INSTANCE_CHAT_LEADER={"Instance Leader",1,.67,.4},
 CHAT_MSG_RAID={"Raid",1,.5,.28},
 CHAT_MSG_RAID_LEADER={"Raid Leader",1,.5,.28},
}
local function awayChat(parent,d)
 local box=CreateFrame("Frame",nil,parent)
 box:SetPoint("TOPLEFT",parent,"TOPLEFT",18,-18)
 local bg=box:CreateTexture(nil,"BACKGROUND")
 bg:SetAllPoints()
 local edge=box:CreateTexture(nil,"ARTWORK")
 edge:SetPoint("TOPLEFT")
 edge:SetPoint("TOPRIGHT")
 edge:SetHeight(2)
 local header=box:CreateFontString(nil,"OVERLAY","GameFontNormal")
 header:SetPoint("TOPLEFT",12,-11)
 header:SetText("Guild   •   Party   •   Instance   •   Raid")
 local log=CreateFrame("ScrollingMessageFrame",nil,box)
 log:SetPoint("TOPLEFT",box,"TOPLEFT",12,-34)
 log:SetPoint("BOTTOMRIGHT",box,"BOTTOMRIGHT",-12,12)
 log:SetJustifyH("LEFT")
 log:SetMaxLines(100)
 log:SetFading(false)
 log:EnableMouseWheel(true)
 log:SetScript("OnMouseWheel",function(self,delta)
  if delta>0 then self:ScrollUp() else self:ScrollDown() end
 end)
 local theme,body,stamp
 local tags={}
 local function color(r,g,b)
  return ("|cff%02x%02x%02x"):format(math.floor(r*255+.5),math.floor(g*255+.5),math.floor(b*255+.5))
 end
 local function applyTheme()
  local selected=G.themes[d.theme] or G.themes[1]
  if selected==theme then return end
  theme=selected
  local base,accent=theme[2],theme[4]
  body=theme[3]
  bg:SetColorTexture(base[1],base[2],base[3],.92)
  edge:SetColorTexture(accent[1],accent[2],accent[3],.9)
  header:SetTextColor(accent[1],accent[2],accent[3])
  stamp=color(body[1]*.74,body[2]*.74,body[3]*.74)
  -- Channel names still identify the source; all decorative colors come
  -- from the theme instead of Blizzard-inspired fixed channel colors.
  local colorIndex={Guild=1,Party=2,["Party Leader"]=2,Instance=3,["Instance Leader"]=3,Raid=4,["Raid Leader"]=4}
  for event,c in pairs(channels) do
   local tint=GlitterCore:ThemeColor(colorIndex[c[1]])
   tags[event]=color(tint[1],tint[2],tint[3]).."["..c[1].."]|r"
  end
 end
 log:SetScript("OnEvent",function(self,event,msg,author)
  local c=channels[event]
  if not c or not parent:IsShown() or not d.afkChat then return end
  if issecretvalue and (issecretvalue(msg) or issecretvalue(author)) then return end
  if type(msg)~="string" or type(author)~="string" then return end
  self:AddMessage(("%s%s|r %s %s: %s"):format(stamp,date("%H:%M"),tags[event],author,msg),body[1],body[2],body[3])
 end)
 box:Hide()
 local active=false
 return function(enable)
  if enable then
   applyTheme()
   box:SetSize(math.min(500,parent:GetWidth()*.46),math.min(230,parent:GetHeight()*.31))
   if not log:SetFont(d.fontPath or STANDARD_TEXT_FONT,d.fontSize or 14,"OUTLINE") then log:SetFont(STANDARD_TEXT_FONT,d.fontSize or 14,"OUTLINE") end
   GlitterCore:ApplySharedFont(header,12,"",true)
  end
  if active==enable then return end
  active=enable
  if enable then
   box:Show()
   log:ScrollToBottom()
   for event in pairs(channels) do log:RegisterEvent(event) end
  else
   box:Hide()
   log:UnregisterAllEvents()
   log:Clear()
  end
 end
end

-- The paintings are packed into power-of-two textures. Use the original
-- composition aspect, not the storage dimensions, for a centered cover crop.
local artAspect={Priest=2172/444,Warrior=2172/444,Mage=2172/444,Paladin=2172/444,Rogue=2172/444,Druid=2172/440,Shaman=2172/444}
local function fitArt(art,aspect,w,h)
 if w<=0 or h<=0 then return end
 local ratio=w/h/aspect
 local x=math.max(0,(1-ratio)/2)
 local y=math.max(0,(1-1/ratio)/2)
 art:SetTexCoord(x,1-x,y,1-y)
end

function G.initAway(d)
 for key,value in pairs({afkTimer=true,afkIdentity=true,afkHeight=25,afkSpeed=100,afkDim=28}) do
  if d[key]==nil then d[key]=value end
 end
 local shade,art,aspect
 local events=CreateFrame("Frame")
 local screen,strip,clock,title,who
 local started,preview,hiddenByUs,dismissed,last
 local draw,orbiting,chat
 local function stopOrbit()
  if orbiting then
   orbiting=false
   MoveViewLeftStop()
  end
 end
 local function close()
  stopOrbit()
  if chat then chat(false) end
  if screen then screen:Hide() end
  preview=nil
  if hiddenByUs then
   hiddenByUs=nil
   UIParent:Show()
  end
 end
 local function dismiss()
  dismissed=UnitIsAFK("player") or nil
  close()
 end
 local function resize()
  chat(d.afkChat==true)
  screen:SetScale(UIParent:GetEffectiveScale())
  local base=GlitterCore:SharedTheme()[2]
  shade:SetColorTexture(base[1],base[2],base[3],d.afkDim/100)
  local h=screen:GetHeight()*d.afkHeight/100
  strip:SetHeight(h)
  fitArt(art,aspect,screen:GetWidth(),h)
  local scale=math.min(h/200,screen:GetWidth()/1024)
  for _,pair in ipairs({{clock,48},{title,14},{who,18}}) do
   local size=math.max(10,math.floor(pair[2]*scale))
   pair[1]:SetFont(STANDARD_TEXT_FONT,size,"OUTLINE")
   GlitterCore:ApplySharedFont(pair[1],size,"OUTLINE",true)
  end
  title:ClearAllPoints()
  title:SetPoint("CENTER",strip,"CENTER",0,h*.22)
  who:ClearAllPoints()
  who:SetPoint("CENTER",strip,"CENTER",0,-h*.22)
 end
 local function tick()
  local seconds=math.floor(GetTime()-(preview or started))
  if preview and seconds>=12 then close() return end
  if d.afkLights then draw(GetTime(),true) end
  if seconds~=last then clock:SetText(d.afkTimer and elapsed(seconds) or "") last=seconds end
 end
 local function build()
  local _,token=UnitClass("player")
  local style=styles[token] or styles.default
  -- An independent frame stays visible even if a UI suite hides UIParent.
  screen=CreateFrame("Frame",nil,nil)
  screen:Hide()
  screen:SetFrameStrata("FULLSCREEN_DIALOG")
  -- Preview keeps the bar docked. Anchor to the full display so the
  -- hidden UIParent's reserved strip cannot offset the artwork.
  screen:SetPoint("TOPLEFT",nil,"TOPLEFT",0,0)
  screen:SetPoint("BOTTOMRIGHT",nil,"BOTTOMRIGHT",0,0)
  shade=screen:CreateTexture(nil,"BACKGROUND")
  shade:SetAllPoints()

  strip=CreateFrame("Frame",nil,screen)
  strip:SetPoint("BOTTOMLEFT")
  strip:SetPoint("BOTTOMRIGHT")
  -- Hunter, Warlock and Starlight share a three-row source painting.
  aspect=artAspect[style[1]] or 1931*3/814
  art=strip:CreateTexture(nil,"BACKGROUND")
  art:SetAllPoints()
  art:SetTexture("Interface\\AddOns\\"..addon.."\\Art\\Away"..style[1])
  local trim=strip:CreateTexture(nil,"ARTWORK")
  trim:SetPoint("TOPLEFT")
  trim:SetPoint("TOPRIGHT")
  trim:SetHeight(1)
  local shared=GlitterCore:SharedTheme()
  local accent=shared[4]
  GlitterCore:TintArtwork(art,accent,.35)
  trim:SetColorTexture(accent[1],accent[2],accent[3],.72)
  title=strip:CreateFontString(nil,"OVERLAY")
  title:SetTextColor(unpack(accent))
  clock=strip:CreateFontString(nil,"OVERLAY")
  clock:SetPoint("CENTER")
  clock:SetTextColor(unpack(shared[3]))
  who=strip:CreateFontString(nil,"OVERLAY")
  who:SetTextColor(unpack(accent))
  draw=lights(strip,style[1],screen)
  chat=awayChat(screen,d)
  screen:SetScript("OnHide",function() stopOrbit() chat(false) end)
  screen:EnableMouse(true)
  screen:SetScript("OnMouseDown",dismiss)
  if screen.SetPropagateKeyboardInput then
   screen:EnableKeyboard(true)
   screen:SetPropagateKeyboardInput(true)
   screen:SetScript("OnKeyDown",function(_,key)
    if key=="ESCAPE" or preview then dismiss() end
   end)
  end
  screen:SetScript("OnUpdate",tick)
 end
 local function show()
  if InCombatLockdown() or UnitIsDeadOrGhost("player") or
   (CinematicFrame and CinematicFrame:IsShown()) or (MovieFrame and MovieFrame:IsShown()) then return end
  if not screen then build() end
  resize()
  title:SetText(preview and "A F K   P R E V I E W" or "A W A Y")
  who:SetText(d.afkIdentity and ("%s   •   %d %s"):format(UnitName("player"),UnitLevel("player"),UnitClass("player")) or "")
  last=nil
  if not d.afkLights then draw(GetTime(),false) end
  tick()
  -- Leave another addon's hidden UI alone, including on return.
  if UIParent:IsShown() then
   hiddenByUs=true
   UIParent:Hide()
  end
  screen:Show()
  -- A UI suite which already hid UIParent may own the camera too.
  if hiddenByUs and d.afkOrbit and not orbiting and MoveViewLeftStart and MoveViewLeftStop then
   orbiting=pcall(MoveViewLeftStart,.035*d.afkSpeed/100)
  end
 end
 function G.syncAway()
  if not UnitIsAFK("player") then
   started,dismissed=nil,nil
   if not preview then close() end
   return
  end
  started=started or GetTime()
  preview=nil
  if not d.afkScreen or dismissed then close() return end
  show()
 end
 function G.previewAway()
  if preview then close() return end
  if UnitIsAFK("player") or InCombatLockdown() or UnitIsDeadOrGhost("player") then return end
  preview=GetTime()
  show()
  if not screen or not screen:IsShown() then preview=nil end
 end
 for _,event in ipairs({"PLAYER_FLAGS_CHANGED","PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","PLAYER_LOGOUT","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","PLAYER_DEAD","CINEMATIC_START","LFG_PROPOSAL_SHOW","DISPLAY_SIZE_CHANGED","UI_SCALE_CHANGED"}) do
  events:RegisterEvent(event)
 end
 events:SetScript("OnEvent",function(_,event,unit)
  if event=="UI_SCALE_CHANGED" or event=="DISPLAY_SIZE_CHANGED" then
   if screen and screen:IsShown() then C_Timer.After(0,resize) end
  elseif event=="PLAYER_FLAGS_CHANGED" or event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_REGEN_ENABLED" then
   if event~="PLAYER_FLAGS_CHANGED" or not unit or unit=="player" then C_Timer.After(0,G.syncAway) end
  elseif event=="PLAYER_REGEN_DISABLED" or event=="PLAYER_LEAVING_WORLD" then close()
  else dismiss() end
 end)
 C_Timer.After(0,G.syncAway)
end

end)
