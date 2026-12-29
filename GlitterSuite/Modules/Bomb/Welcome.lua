local _, Suite = ...
Suite:RegisterFile("Bomb", function(...)
local GlitterCore = Suite.core
local addon,G=...
local function route()
 local steps={
  {"extras","A little shimmer","Choose the edges that sparkle. Try a subtle shimmer or give all four edges the full glitter treatment."},
  {"mouse","Follow the magic","Try a trail, move your mouse and adjust the length and brightness. The preview works even with trails off."},
  {"afk","Away in style","Pick your camera speed, artwork height and chat options. Preview AFK lasts 12 seconds. Click to come back early."},
  {"love","Feel the love","Choose which incoming emotes bring floating hearts. Try Send me hearts to see the motion and size."},
  {"ding","Make a scene","Try a burst, fireworks or a star shower. Press Ding! to celebrate without having to earn a single point of XP."},
 }
 return steps
end

function G.buildTour(panel,side,d,selectPage,button)
 local steps=route()
 local skin=G.skin
 local function box(w,h,x,y)
  local f=CreateFrame("Frame",nil,panel)
  f:SetSize(w,h)
  f:SetPoint("TOPLEFT",x,-y)
  f:Hide()
  return f
 end
 local function text(f,y,w,msg,role,size)
  local t=f:CreateFontString(nil,"OVERLAY","GameFontHighlight")
  t:SetPoint("TOP",f,"TOP",0,-y)
  t:SetWidth(w)
  t:SetJustifyH("CENTER")
  if size then t:SetFont(STANDARD_TEXT_FONT,size,"OUTLINE") end
  skin.text(t,role)
  t:SetText(msg)
  return t
 end
 local welcome=box(620,490,20,20)
 local art=welcome:CreateTexture(nil,"ARTWORK")
 art:SetSize(594,198)
 art:SetPoint("TOP",0,-12)
 art:SetTexture("Interface\\AddOns\\"..addon.."\\Art\\Welcome")
 GlitterCore:TintArtwork(art,nil,.35)
 text(welcome,215,580,"Glitter Bomb","accent",38)
 text(welcome,264,580,"By: Melissa Rae","text",17)
 text(welcome,290,580,"https://thesmol.one","muted",13)
 skin.rule(welcome,62,322,496)
 text(welcome,341,580,"Welcome, "..UnitName("player").."!","shine",20)
 text(welcome,378,560,"Let's set up your sparkles and celebrations.","text",15)
 text(welcome,466,580,"Revisit setup anytime from Replay setup or type /gbsetup.","muted")
 local guide=box(612,88,24,7)
 local function guideText(x,y,w,role,size)
  local t=guide:CreateFontString(nil,"OVERLAY","GameFontHighlight")
  t:SetPoint("TOPLEFT",x,-y)
  t:SetWidth(w)
  t:SetJustifyH("LEFT")
  skin.text(t,role)
  GlitterCore:StyleText(t,size)
  return t
 end
 local count=guideText(0,0,420,"muted",13)
 local heading=guideText(0,19,420,"text",21)
 local hint=guideText(0,45,420,"muted",14)
 local progress={}
 for i=1,#steps do
  local dot=guide:CreateTexture(nil,"ARTWORK")
  dot:SetSize(90/#steps-2,3)
  dot:SetPoint("TOPLEFT",310+(i-1)*90/#steps,-7)
  progress[i]=dot
 end
 local current,nextButton
 local function finish()
  d.setupDone=true
  d.setupStep=nil
  current=nil
  welcome:Hide()
  guide:Hide()
  side:Show()
  selectPage("extras")
  GlitterCore:Close()
 end
 local function display(i)
  current=i
  d.setupStep=i==0 and "welcome" or steps[i][1]
  side:Hide()
  welcome:SetShown(i==0)
  guide:SetShown(i>0)
  if i==0 then return end
  count:SetText(("STEP  %d / %d"):format(i,#steps))
  heading:SetText(steps[i][2])
  hint:SetText(steps[i][3])
  for n,dot in ipairs(progress) do
   if n<=i then dot:SetColorTexture(unpack(G.themes[d.theme][4]))
   else dot:SetColorTexture(.35,.31,.39,.6) end
  end
  nextButton:SetText(i==#steps and "Finish setup" or "Next")
 end
 local function go(i)
  if i>#steps then finish() return end
  current=i
  selectPage(i==0 and "welcome" or steps[i][1])
  GlitterCore:Open("GlitterBomb")
 end
 button(welcome,93,420,190,"Skip setup",finish)
 button(welcome,305,420,222,"Let's sparkle!",function() go(1) end)
 nextButton=button(guide,450,0,160,"Next",function() go(current+1) end)
 button(guide,450,29,77,"Back",function() go(current-1) end)
 button(guide,533,29,77,"End tour",finish)
 -- Keep the guide in sync when a settings shortcut changes the page.
 function G.tourPage(key)
  if not current then return end
  if key=="welcome" then display(0) return end
  for i,step in ipairs(steps) do
   if step[1]==key then display(i) return end
  end
 end
 local events=CreateFrame("Frame")
 local pending=false -- suite owns initial setup; replay is still available
 function G.startTour()
  pending=false
  go(0)
 end
 SLASH_GLITTERBOMBSETUP1="/gbsetup"
 SlashCmdList.GLITTERBOMBSETUP=G.startTour
 local function launch()
  if not pending or d.setupDone or InCombatLockdown() or UnitIsAFK("player") or
   UnitIsDeadOrGhost("player") or not UIParent:IsShown() or GlitterCore:IsOpen() or
   (CinematicFrame and CinematicFrame:IsShown()) or (MovieFrame and MovieFrame:IsShown()) then return end
  pending=false
  for i,step in ipairs(steps) do
   if step[1]==d.setupStep then go(i) return end
  end
  go(0)
 end
 GlitterCore.closeCallbacks["GlitterBomb"]=function()
  if pending then C_Timer.After(1,launch) end
 end
 if pending then
  local entered=false
  for _,event in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","PLAYER_ALIVE","PLAYER_UNGHOST","CINEMATIC_STOP","PLAYER_FLAGS_CHANGED"}) do
   events:RegisterEvent(event)
  end
  events:SetScript("OnEvent",function(_,event,unit)
   if event=="PLAYER_ENTERING_WORLD" then entered=true end
   if entered and pending and (event~="PLAYER_FLAGS_CHANGED" or unit=="player") then C_Timer.After(1,launch) end
  end)
 end
end

end)
