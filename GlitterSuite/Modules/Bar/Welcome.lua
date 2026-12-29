local _, Suite = ...
Suite:RegisterFile("Bar", function(...)
local GlitterCore = Suite.core
local addon,G=...
local classes={
 WARLOCK={"lock","Glitter Lock","Choose which class utilities appear on your bar. Hover over each module for details."},
 HUNTER={"hunter","Glitter Hunter","Choose which class utilities appear on your bar. Hover over each module for details."},
 PRIEST={"priest","Glitter Priest","Choose which class utilities appear on your bar. Hover over each module for details."},
 WARRIOR={"warrior","Glitter Warrior","Choose which class utilities appear on your bar. Hover over each module for details."},
 MAGE={"mage","Glitter Mage","Choose which class utilities appear on your bar. Hover over each module for details."},
 PALADIN={"pally","Glitter Pally","Choose which class utilities appear on your bar. Hover over each module for details."},
 ROGUE={"rogue","Glitter Rogue","Choose which class utilities appear on your bar. Hover over each module for details."},
 DRUID={"druid","Glitter Druid","Choose which class utilities appear on your bar. Hover over each module for details."},
 SHAMAN={"shammy","Glitter Shammy","Choose which class utilities appear on your bar. Hover over each module for details."},
}
local function route(placement)
 local steps={
  {"bar","Find a home","Choose the top or bottom edge. Unlock the bar to drag items; lock it to use clickable buttons."},
  {"utility","The useful bits","Choose the essentials for your adventures. Set your clock and ping display, to your preference."},
 }
 if placement then steps[#steps+1]={"placement","Arrange your modules","Choose Left, Center, or Right. Use the arrows to reorder, and switches to show or hide modules."} end
 local class=classes[select(2,UnitClass("player"))]
 if class then steps[#steps+1]=class end
 if G.syncPets then
  steps[#steps+1]={"emotes","Little moments","These emotes are public. Leave frequency on Never for silence. Private preview lets you try a line without sharing it nearby."}
 end
 return steps,class
end

function G.buildTour(panel,side,d,selectPage,button)
 local steps,class=route(panel.glitterPages and panel.glitterPages.placement)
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
 text(welcome,215,580,"Glitter Bar","accent",38)
 text(welcome,264,580,"By: Melissa Rae","text",17)
 text(welcome,290,580,"https://thesmol.one","muted",13)
 skin.rule(welcome,62,322,496)
 text(welcome,341,580,"Welcome, "..UnitName("player").."!","shine",20)
 text(welcome,378,560,class and ("Let's set up your bar and "..class[2]..".") or "Let's set up your bar and celebrations.","text",15)
 text(welcome,466,580,"Revisit setup anytime from Replay setup or type /gbarsetup.","muted")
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
  selectPage("bar")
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
  GlitterCore:Open("GlitterBar")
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
 SLASH_GLITTERBARSETUP1="/gbarsetup"
 SlashCmdList.GLITTERBARSETUP=G.startTour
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
 GlitterCore.closeCallbacks["GlitterBar"]=function()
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
