local addon,G=...
local classes={
 WARLOCK={"lock","Glitter Lock","Set a shard target and choose reminders. Optional macros delete one excess shard per press. Pair cleanup with Bane of Agony or Drain Soul."},
 HUNTER={"hunter","Glitter Hunter","Choose your pet tools and ammo limit. Turn on Missing Aspect for a choice of learned spells. The X snoozes it for five minutes."},
 PRIEST={"priest","Glitter Priest","Choose personal buff timers and reminders. Group prayers count too. Set a low charge warning for Inner Fire if you like."},
 WARRIOR={"warrior","Glitter Warrior","Choose rage, stance and weapon trackers. The Battle Shout reminder waits for enough rage. Tanks can turn on the shield warning."},
 MAGE={"mage","Glitter Mage","Pick armor, Intellect and mana gem reminders. Set a travel rune limit for spells you know. T means teleport, P means portal."},
 PALADIN={"pally","Glitter Pally","Choose which buffs to track. Enable a reminder to pick a learned spell when yours is missing. Tanking? Try Righteous Fury."},
 ROGUE={"rogue","Glitter Rogue","Choose your combat stats and poison reminders. Hover over the poison supply for counts by type. Click to open your bags."},
 DRUID={"druid","Glitter Druid","Track mana while shifted. Choose Mark and Thorns reminders and decide if you want a warning before they expire."},
 SHAMAN={"shammy","Glitter Shammy","Track shields, weapon imbues and totems. Choose your reminders. Hover over Totems on the bar to see individual timers."},
}
local function route()
 local steps={
  {"general","Make it yours","Pick a theme and font. Try Preview alert, then move alerts where you like. Changes apply as you go. Open your notes anytime with /gbnotes."},
  {"bar","Find a home","Choose the top or bottom edge. Unlock the bar to drag items into place. Lock it again to use clickable buttons."},
  {"fun","The fun side","Choose which hugs and activity stats go on your bar. Hiding a number here keeps its tracker running."},
  {"utility","The useful bits","Choose the essentials for your adventures. Set your clock and ping display, and keep the notepad handy."},
  {"hugs","Hug patrol",G.externalHugs and "Your standalone Glitter Hugs handles the details. Choose whether to display hugs here." or "Count the hugs you give. Choose whether to show the badge and minimap button. Your hug history lives here too."},
  {"health","Daily goals",G.hudOptions and "Pick a tracker shape, size and colors. Edit your daily targets, then press Save goals before continuing." or "Choose whether to track activity. Your standalone Glitter Health manages its own goals."},
  {"extras","A little shimmer","Choose the edges that sparkle. Try a subtle shimmer or give all four edges the full glitter treatment."},
  {"mouse","Follow the magic","Try a trail, move your mouse and adjust the length and brightness. The preview works even with trails off."},
  {"afk","Away in style","Pick your camera speed, artwork height and chat options. Preview AFK lasts 12 seconds. Click to come back early."},
  {"love","Feel the love","Choose which incoming emotes bring floating hearts. Try Send me hearts to see the motion and size."},
  {"ding","Make a scene","Try a burst, fireworks or a star shower. Press Ding! to celebrate without having to earn a single point of XP."},
 }
 local class=classes[select(2,UnitClass("player"))]
 if class then steps[#steps+1]=class end
 if G.syncPets then
  steps[#steps+1]={"emotes","Little moments","These emotes are public. Leave frequency on Never for silence. Private preview lets you try a line without sharing it nearby."}
 end
 return steps,class
end

function G.buildTour(panel,side,d,selectPage,button)
 local steps,class=route()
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
 text(welcome,215,580,"Glitter Bomb","accent",38)
 text(welcome,264,580,"By: Melissa Rae","text",17)
 text(welcome,290,580,"https://thesmol.one","muted",13)
 skin.rule(welcome,62,322,496)
 text(welcome,341,580,"Welcome, "..UnitName("player").."!","shine",20)
 text(welcome,378,560,class and ("Let's set up your bar, sparkles and "..class[2]..".") or "Let's set up your bar, sparkles and celebrations.","text",15)
 text(welcome,466,580,"Revisit setup anytime from General or type /gbsetup.","muted")
 local guide=box(167,600,4,4)
 skin.sidebar(guide)
 local count=text(guide,24,151,"","accent",14)
 local gem=guide:CreateTexture(nil,"ARTWORK")
 gem:SetSize(48,48)
 gem:SetPoint("TOP",0,-88)
 gem:SetTexture("Interface\\AddOns\\"..addon.."\\Art\\Heart")
 local heading=text(guide,157,149,"","shine",16)
 local hint=text(guide,210,141,"","text",13)
 local progress={}
 for i=1,#steps do
  local dot=guide:CreateTexture(nil,"ARTWORK")
  dot:SetSize(131/#steps-2,4)
  dot:SetPoint("TOPLEFT",18+(i-1)*131/#steps,-50)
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
  selectPage("general")
  panel:Hide()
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
  panel:Show()
 end
 button(welcome,93,420,190,"Skip setup",finish)
 button(welcome,305,420,222,"Let's sparkle!",function() go(1) end)
 nextButton=button(guide,13,360,141,"Next",function() go(current+1) end)
 button(guide,13,396,141,"Back",function() go(current-1) end)
 button(guide,13,483,141,"End tour",finish)
 -- Keep the guide in sync when a settings shortcut changes the page.
 function G.tourPage(key)
  if not current then return end
  if key=="welcome" then display(0) return end
  for i,step in ipairs(steps) do
   if step[1]==key then display(i) return end
  end
 end
 local events=CreateFrame("Frame")
 local pending=not d.setupDone
 function G.startTour()
  pending=false
  go(0)
 end
 SLASH_GLITTERBOMBSETUP1="/gbsetup"
 SlashCmdList.GLITTERBOMBSETUP=G.startTour
 local function launch()
  if not pending or d.setupDone or InCombatLockdown() or UnitIsAFK("player") or
   UnitIsDeadOrGhost("player") or not UIParent:IsShown() or panel:IsShown() or
   (CinematicFrame and CinematicFrame:IsShown()) or (MovieFrame and MovieFrame:IsShown()) then return end
  pending=false
  for i,step in ipairs(steps) do
   if step[1]==d.setupStep then go(i) return end
  end
  go(0)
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
