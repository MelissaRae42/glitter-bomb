local _,G=...
local skin=G.skin
local accent,white,muted="accent","text","muted"

local function label(parent,x,y,value,color,font)
 local t=parent:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight")
 t:SetPoint("TOPLEFT",x,-y)
 skin.text(t,color or white)
 t:SetText(value)
 return t
end

local function button(parent,x,y,width,title,click)
 local b=CreateFrame("Button",nil,parent)
 b:SetSize(width,26)
 b:SetPoint("TOPLEFT",x,-y)
 skin.button(b,width)
 b:SetText(title)
 b:SetScript("OnClick",click)
 return b
end

function G.buildOptions(panel,d,warlock,refresh,position,relock,reset)
 local pages,nav,featurePages={},{},{}
 local hunter=select(2,UnitClass("player"))=="HUNTER"
 local shaman=select(2,UnitClass("player"))=="SHAMAN"
 local priest=select(2,UnitClass("player"))=="PRIEST"
 local warrior=select(2,UnitClass("player"))=="WARRIOR"
 local mage=select(2,UnitClass("player"))=="MAGE"
 local pally=select(2,UnitClass("player"))=="PALADIN"
 local rogue=select(2,UnitClass("player"))=="ROGUE"
 local druid=select(2,UnitClass("player"))=="DRUID"
 local owners={}
 local disabled={lock=not warlock,hunter=not hunter,shammy=not shaman,druid=not druid,rogue=not rogue,pally=not pally,mage=not mage,warrior=not warrior,priest=not priest}
 local function selectPage(key)
  if disabled[key] then return end
  for id,page in pairs(featurePages) do page:SetShown(id==key) end
  for id,page in pairs(pages) do
   page:SetShown(id==key)
   local active=id==key or owners[key]==id
   nav[id](active)
  end
  if G.tourPage then G.tourPage(key) end
 end
 function G.openOptions(key)
  selectPage(key or "general")
  panel:Show()
 end
 local side=CreateFrame("Frame",nil,panel)
 side:SetSize(167,600)
 side:SetPoint("TOPLEFT",4,-4)
 skin.sidebar(side,574)
 label(side,16,21,"Glitter Bomb",accent,"GameFontNormalLarge")
 label(side,16,48,UnitName("player"),muted)
 label(side,16,580,"v1.0.0",muted)
 local sections={{"general","General"},{"hugs","Glitter Hugs"},{"health","Glitter Health"},{"bar","Glitter Bar"}}
 sections[#sections+1]={"extras","Glitter Sparkle"}
 sections[#sections+1]={"mouse","Glitter Mouse"}
 sections[#sections+1]={"afk","Glitter AFK"}
 sections[#sections+1]={"love","Glitter Love"}
 sections[#sections+1]={"ding","Glitter DING"}
 local firstClass=#sections+1
 sections[firstClass]={"lock","Glitter Lock"}
 sections[firstClass+1]={"hunter","Glitter Hunter"}
 sections[firstClass+2]={"shammy","Glitter Shammy"}
 sections[firstClass+3]={"druid","Glitter Druid"}
 sections[firstClass+4]={"rogue","Glitter Rogue"}
 sections[firstClass+5]={"pally","Glitter Pally"}
 sections[firstClass+6]={"mage","Glitter Mage"}
 sections[firstClass+7]={"warrior","Glitter Warrior"}
 sections[firstClass+8]={"priest","Glitter Priest"}
 local y=73
 for i,item in ipairs(sections) do
  if i==firstClass then
   skin.rule(side,12,y+13,36)
   local heading=label(side,51,y+6,"Classes",accent)
   heading:SetWidth(70)
   heading:SetJustifyH("CENTER")
   skin.rule(side,124,y+13,36)
   y=y+30
  end
  local key,title=item[1],item[2]
  local b=CreateFrame("Button",nil,side)
  b:SetSize(148,24)
  b:SetPoint("TOPLEFT",12,-y)
  y=y+26
  nav[key]=skin.control(b,148,24,true,disabled[key])
  label(b,16,5,title,disabled[key] and "disabled" or white)
  if disabled[key] then b:Disable() end
  b:SetScript("OnClick",function() selectPage(key) end)
  local page=CreateFrame("Frame",nil,panel)
  page:SetSize(440,470)
  page:SetPoint("TOPLEFT",196,0)
  skin.rule(page,0,43,434)
  pages[key]=page
  label(page,0,22,title,accent,"GameFontNormalLarge")
 end
 button(panel,624,9,26,"×",function() panel:Hide() end)
 local function check(page,x,y,title,db,key,invert,apply)
  local b=CreateFrame("CheckButton",nil,page)
  skin.checkbox(b)
  b:SetPoint("TOPLEFT",x,-y)
  local t=label(b,35,9,title)
  b:SetHitRectInsets(0,-t:GetStringWidth()-6,0,0)
  local function sync() b:SetChecked((db[key]==true)~=invert) end
  sync()
  b:SetScript("OnShow",sync)
  b:SetScript("OnClick",function()
   if (warlock or hunter) and InCombatLockdown() and (key=="showCallPet" or key=="showPetXP" or key=="showFeedPet" or key=="showAmmo" or key=="locked" or key=="showHP" or key=="showSS" or key=="showDemons") then
    sync()
    print("|cffff67bfGlitter Bomb|r  Change action buttons and layout locks after combat.")
    return
   end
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
  skin.rule(page,0,116,434)
 end
 local colors={"Theme","Pink","Lavender","Ice blue","Mint","Gold","Rainbow"}
 local mouse=pages.mouse
 effect(mouse,"Sparkling cursor trail","mouseTrail","trail","Try for 5 seconds")
 label(mouse,0,137,"TRAIL DESIGN",accent)
 choose(mouse,164,"Style","trailStyle",{"Sparkles","Comet","Fairy dust","Hearts"})
 choose(mouse,205,"Color","trailColor",colors)
 adjust(mouse,251,"Trail length","trailLength",30,250,10,"%")
 adjust(mouse,293,"Particle size","trailSize",40,200,10,"%")
 adjust(mouse,335,"Density","trailDensity",40,180,10,"%")
 adjust(mouse,377,"Brightness","trailLight",10,100,5,"%")
 label(mouse,0,443,"Move your mouse to try the trail. Hearts use pink gems.",muted)

 local afk=pages.afk
 option(afk,0,65,"AFK screen","afkScreen",G.syncAway)
 button(afk,274,68,160,"Preview AFK",G.previewAway)
 skin.rule(afk,0,116,434)
 label(afk,0,138,"CAMERA AND ARTWORK",accent)
 option(afk,0,164,"AFK camera orbit","afkOrbit")
 option(afk,218,164,"AFK sparkles","afkLights")
 adjust(afk,212,"Orbit speed","afkSpeed",25,200,25,"%")
 adjust(afk,255,"Background dimming","afkDim",0,80,4,"%")
 adjust(afk,298,"Artwork height","afkHeight",18,35,1,"%")
 skin.rule(afk,0,348,434)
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
 skin.rule(love,0,252,434)
 choose(love,275,"Motion","loveStyle",{"Float","Bubble up","Flutter"})
 adjust(love,321,"Number of hearts","loveCount",6,78,4)
 adjust(love,363,"Heart size","loveSize",40,200,10,"%")
 adjust(love,405,"Duration","loveTime",40,200,10,"%")
 label(love,0,465,"Other affection includes cuddles, nuzzles and tickles.",muted)

 local ding=pages.ding
 effect(ding,"Level-up celebration","levelStars","level","Ding!")
 label(ding,0,138,"SPARKLE EXPLOSION",accent)
 choose(ding,164,"Pattern","dingStyle",{"Burst","Fireworks","Star shower"})
 choose(ding,205,"Color","dingColor",{"Theme + gold","Theme","Pink","Lavender","Ice blue","Mint","Gold","Rainbow"})
 adjust(ding,251,"Sparkle count","dingCount",30,240,15)
 adjust(ding,293,"Sparkle size","dingSize",40,200,10,"%")
 adjust(ding,335,"Duration","dingTime",40,250,10,"%")
 adjust(ding,377,"Brightness","dingLight",10,100,5,"%")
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
 skin.rule(extras,0,224,434)
 label(extras,0,243,"SPARKLE & SHIMMER",accent)
 cycle(extras,270,"Effect",{{"Both"},{"Sparkles"},{"Shimmer"}},1,1,d.glitterStyle,
  function(choice) d.glitterStyle=choice[1] G.syncExtras() end)
 step(extras,310,"Sparkle density",function() return d.glitterDensity end,
  function(n) d.glitterDensity=math.min(4,math.max(1,d.glitterDensity+n)) G.syncExtras() end,1)
 step(extras,349,"Brightness",function() return d.glitterLight.."%" end,
  function(n) d.glitterLight=math.min(100,math.max(5,d.glitterLight+n)) end,5)
 step(extras,388,"Inward drift",function() return d.glitterDepth end,
  function(n) d.glitterDepth=math.min(80,math.max(0,d.glitterDepth+n)) end,5)

 local hugs=pages.hugs
 option(hugs,0,58,"Enable Glitter Hugs","hugs",G.syncHugs)
 label(hugs,0,108,"BADGE & MINIMAP",accent)
 if G.externalHugs then
  button(hugs,0,138,220,"Standalone Hugs settings",function() panel:Hide() SlashCmdList.GLITTERHUGS("") end)
 else
  local db=GlitterHugsDB
  check(hugs,0,136,"Show the hug badge",db,"hideBadge",true,G.syncHugs)
  check(hugs,0,172,"Lock the badge in place",db,"lockBadge",false)
  check(hugs,0,208,"Sparkle when a hug is counted",db,"hideSparkle",true)
  check(hugs,0,244,"Show the minimap button",db,"hideMinimap",true,G.syncHugs)
  button(hugs,0,298,200,"Reset badge position",G.resetBadge)
 end
 button(hugs,0,390,200,"Hug history",function() panel:Hide() SlashCmdList.GLITTERHUGS("history") end)

 local health=pages.health
 option(health,0,52,"Enable Glitter Health","rings",G.syncRings)
 button(health,0,107,200,"Bar stats",function() selectPage("fun") end)
 local hud=G.hudOptions
 if hud then
  local state=hud.state
  label(health,0,175,"ACTIVITY TRACKER",accent)
  check(health,0,196,"Show tracker",state,"hidden",true,hud.show)
  check(health,214,196,"Lock position",state,"locked",false)
  cycle(health,240,"Shape",hud.shapes,"label","label",state.shape,hud.shape)
  cycle(health,274,"Ring theme",hud.palettes,"key","name",state.palette,hud.palette)
  step(health,310,"Tracker size",function() return math.floor(state.scale*100+.5).."%" end,
   function(delta) hud.resize(math.floor(state.scale*100+.5)+delta) end,5)
  label(health,0,357,"DAILY GOALS",accent)
  local fields={}
  for i,m in ipairs(G.metrics) do
   local x=(i-1)*147
   label(health,x,380,m.label.." ("..m.unit..")",muted)
   local input=CreateFrame("EditBox",nil,health)
   input:SetSize(105,24)
   skin.input(input,105)
   input:SetPoint("TOPLEFT",x+6,-399)
   input:SetAutoFocus(false)
   input:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
   fields[m.key]=input
  end
  local status=label(health,146,441,"",accent,"GameFontHighlightSmall")
  status:SetWidth(288)
  local function populate()
   local goals=G.GetGoals()
   for key,input in pairs(fields) do input:SetText(("%g"):format(goals[key])) input:ClearFocus() end
   status:SetText("")
  end
  health:SetScript("OnShow",populate)
  local function save()
   local values={}
   for key,input in pairs(fields) do values[key]=tonumber(input:GetText()) end
   local ok,message=G.SetGoals(values)
   if ok then populate() G.Refresh() refresh() end
   status:SetText(ok and "Daily goals saved." or message)
  end
  for _,input in pairs(fields) do input:SetScript("OnEnterPressed",save) end
  button(health,0,434,128,"Save goals",save)
  label(health,322,25,"For Merlin...",muted)
 elseif G.externalHealth then
  button(health,0,180,220,"Standalone Health settings",function() panel:Hide() SlashCmdList.GLITTERHEALTH("settings") end)
 end

 local bar=pages.bar
 local general=pages.general
 label(general,0,70,"APPEARANCE",accent)
 cycle(general,111,"Theme",G.themes,1,1,(G.themes[d.theme] or G.themes[1])[1],function(_,i) d.theme=i skin.apply(i) end)
 G.fontPicker(general,d,refresh,button,label)
 step(general,172,"Bar and notes font size",function() return d.fontSize end,
  function(n) d.fontSize=math.max(9,math.min(20,d.fontSize+n)) if G.refreshNoteFonts then G.refreshNoteFonts() end end,1)
 option(general,0,214,"Bar tooltips","tips")
 skin.rule(general,0,255,434)
 label(general,0,274,"NOTIFICATIONS",accent)
 option(general,0,295,"On-screen alerts","alerts",function()
  if not d.alerts then G.dismiss() end
  if G.checkAspects then G.checkAspects() end
  if G.checkArmor then G.checkArmor() G.checkBreath() end
 end)
 button(general,0,333,140,"Preview alert",function()
  G.alert("sample","A little sparkle for your screen!",true)
 end)
 button(general,147,333,140,"Move alerts",function() G.moveAlerts(panel) end)
 button(general,294,333,140,"Reset alerts",G.resetAlerts)
 skin.rule(general,0,379,434)
 label(general,0,397,"GLITTER NOTES",accent)
 label(general,0,432,"Account-wide   /gbnotes",muted)
 button(general,232,423,202,"Open notepad",function() panel:Hide() G.toggleNotes() end)
 label(bar,0,72,"LAYOUT",accent)
 option(bar,0,110,"Bottom bar","bottom",position)
 option(bar,220,110,"Lock modules","locked",relock)
 button(bar,0,163,434,"Appearance and notifications",function() selectPage("general") end)
 button(bar,0,220,190,"Reset layout",reset)
 label(bar,0,256,"Unlock modules to rearrange the bar.",muted)

 if warlock then
  local lock=pages.lock
  label(lock,0,60,"DEMONS",accent)
  option(lock,0,82,"Summon demon","showDemons")
  label(lock,0,119,"Lock the bar to use the summon menu.",muted)
  skin.rule(lock,0,146,434)
  label(lock,0,158,"SPELL REMINDERS",accent)
  option(lock,0,181,"Remind me to cast Unending Breath when swimming","breath",G.checkBreath)
  option(lock,0,215,"Missing Demon Armor (X snoozes for 5 minutes)","armor",G.checkArmor)
  label(lock,0,253,"SHOW ON BAR",accent)
  label(lock,264,253,"REMINDERS",accent)
  for i,row in ipairs({{"showShards","Soul Shards","shards"},{"showSS","Soulstone","soulstone"},{"showHP","Healthstone","healthstone"}}) do
   local y=270+(i-1)*25
   option(lock,0,y,row[2],row[1])
   option(lock,264,y,"Notify",row[3])
  end
  label(lock,0,346,"Each macro press permanently deletes up to one excess shard.",muted)
  step(lock,363,"Shard target",function() return d.max end,function(n) d.max=math.max(d.low+1,math.min(200,d.max+n)) end,1)
  step(lock,395,"Low at or below",function() return d.low end,function(n) d.low=math.max(0,math.min(d.max-1,d.low+n)) end,1)
  step(lock,427,"Shard & stone repeat (min)",function() return d.interval==0 and "Once" or d.interval end,function(n) d.interval=math.max(0,math.min(60,d.interval+n)) end,1)
  skin.rule(lock,0,465,434)
  label(lock,0,477,"CREATE CHARACTER MACROS",accent)
  local status=label(lock,0,563,"Find your character macros in /macro.",white)
  status:SetWidth(434)
  status:SetJustifyH("LEFT")
  button(lock,0,500,142,"Create GB Shards",function()
   status:SetText(G.createShardMacro("shards"))
  end)
  button(lock,147,500,141,"Create GB Agony",function()
   status:SetText(G.createShardMacro("agony"))
  end)
  button(lock,293,500,141,"Create GB Drain",function()
   status:SetText(G.createShardMacro("drain"))
  end)
  label(lock,0,537,"GB Agony and GB Drain delete first, even if the cast fails.",muted)
 end
 skin.rule(bar,0,281,434)
 label(bar,0,298,"FEATURES",accent)
 local function subpage(key,name,owner,back)
  local page=CreateFrame("Frame",nil,panel)
  page:SetSize(440,470)
  page:SetPoint("TOPLEFT",196,0)
  featurePages[key]=page
  owners[key]=pages[owner] and owner or owners[owner]
  label(page,0,22,name,accent,"GameFontNormalLarge")
  button(page,256,17,170,back,function() selectPage(owner) end)
  return page
 end
 local function featurePage(index,key,name)
  button(bar,(index-1)*222,330,212,name,function() selectPage(key) end)
  return subpage(key,name,"bar","Back to Glitter Bar")
 end
 local fun=featurePage(1,"fun","Glitter Fun")
 label(fun,0,67,"These features start on the left side of the bar.",muted)
 label(fun,0,109,"SHOW ON BAR",accent)
 option(fun,0,136,"Hugs","showHugs")
 option(fun,0,172,"Move","move")
 option(fun,0,208,"Exercise","exercise")
 option(fun,0,244,"Explore","explore")
 skin.rule(fun,0,294,434)
 label(fun,0,316,"Hiding a stat keeps its tracker running.",muted)
 label(fun,0,339,"Enable tracking in Glitter Hugs or Glitter Health.",muted)
 button(fun,0,378,198,"Hugs settings",function() selectPage("hugs") end)
 button(fun,214,378,218,"Health settings",function() selectPage("health") end)

 local utility=featurePage(2,"utility","Utility")
 label(utility,0,67,"These features start on the right side of the bar.",muted)
 label(utility,0,109,"SHOW ON BAR",accent)
 option(utility,0,135,"Durability","gear")
 option(utility,152,135,"Gold","gold")
 option(utility,302,135,"FPS","fps")
 option(utility,0,171,"Clock","clock")
 option(utility,152,171,"Ping","ping")
 option(utility,302,171,"Notepad","notes")
 skin.rule(utility,0,222,434)
 label(utility,0,243,"CLOCK",accent)
 option(utility,0,268,"Realm time","realmClock")
 option(utility,218,268,"24-hour clock","clock24")
 skin.rule(utility,0,318,434)
 label(utility,0,339,"LATENCY",accent)
 cycle(utility,369,"Ping display",{{"Home"},{"World"},{"Both"}},1,1,d.pingMode,
  function(choice) d.pingMode=choice[1] end)
 label(utility,0,414,"H = Home     W = World     ms = milliseconds",muted)

 if priest then
  local h=pages.priest
  label(h,0,66,"SHOW ON BAR",accent)
  label(h,224,66,"REMIND WHEN MISSING",accent)
  for i,item in ipairs({{"prFort","Fortitude"},{"prFire","Inner Fire"},{"prSpirit","Divine Spirit"},{"prShadow","Shadow Protection"}}) do
   local y=94+(i-1)*42
   option(h,0,y,item[2],item[1])
   option(h,224,y,"Missing "..item[2],item[1].."Alert")
  end
  skin.rule(h,0,270,434)
  option(h,0,290,"Warn with 30 seconds left on selected buffs","prSoon")
  option(h,0,332,"Low Inner Fire charges","prLow")
  step(h,379,"Charges at or below",function() return d.prLimit end,
   function(n) d.prLimit=math.max(1,math.min(20,d.prLimit+n)) end,1)
  skin.rule(h,0,431,434)
  label(h,0,451,"Group prayers count toward your buffs.",muted)
  label(h,0,479,"Click a spell to buff yourself out of combat.",muted)
  label(h,0,507,"X snoozes that reminder for 5 minutes.",muted)
 end
 if warrior then
  local h=pages.warrior
  label(h,0,66,"SHOW ON BAR",accent)
  option(h,0,94,"Rage","warRage")
  option(h,218,94,"Current stance","warStance")
  option(h,0,134,"Battle Shout","warShout")
  option(h,218,134,"Equipped weapons","warWeapons")
  skin.rule(h,0,187,434)
  label(h,0,207,"REMINDERS",accent)
  option(h,0,234,"Missing Battle Shout when you have enough rage","warMissing")
  option(h,0,272,"Warn when Battle Shout has 30 seconds left","warSoon")
  option(h,0,310,"Defensive Stance without a shield","warShield")
  option(h,0,348,"High rage warning, including in combat","warHigh")
  step(h,393,"Rage at or above",function() return d.warLimit end,
   function(n) d.warLimit=math.max(10,math.min(100,d.warLimit+n)) end,5)
  skin.rule(h,0,448,434)
  label(h,0,469,"Click the reminder to cast Battle Shout outside combat.",muted)
  label(h,0,496,"X snoozes it for 5 minutes. A party member's shout counts.",muted)
 end
 if mage then
  local h=pages.mage
  label(h,0,66,"SHOW ON BAR",accent)
  label(h,224,66,"REMIND WHEN MISSING",accent)
  for i,item in ipairs({{"mageArmor","Mage armor"},{"mageInt","Arcane Intellect"},{"mageGem","Mana gem"}}) do
   local y=94+(i-1)*42
   option(h,0,y,item[2],item[1])
   option(h,224,y,"Missing "..item[2],item[1].."Alert")
  end
  option(h,0,220,"Travel runes","mageRunes")
  option(h,224,220,"Low travel runes","mageLow")
  step(h,267,"Runes at or below",function() return d.mageLimit end,
   function(n) d.mageLimit=math.max(0,math.min(100,d.mageLimit+n)) end,1)
  label(h,0,311,"T = Teleportation     P = Portals. Alerts follow learned spells.",muted)
  skin.rule(h,0,345,434)
  option(h,0,365,"Warn when armor or Intellect has 30 seconds left","mageSoon")
  label(h,0,421,"Click a reminder spell to cast. X snoozes for 5 minutes.",muted)
  label(h,0,449,"Arcane Brilliance also counts as Intellect.",muted)
  label(h,0,477,"Any mana gem counts. Hover to see the gems in your bags.",muted)
 end
 if pally then
  local h=pages.pally
  label(h,0,66,"SHOW ON BAR",accent)
  label(h,224,66,"REMIND WHEN MISSING",accent)
  for i,item in ipairs({{"pallyAura","Paladin aura"},{"pallyBless","Blessing"},{"pallySeal","Seal"},{"pallyFury","Righteous Fury"}}) do
   local y=94+(i-1)*42
   option(h,0,y,item[2],item[1])
   option(h,224,y,"Missing "..item[2],item[1].."Alert")
  end
  skin.rule(h,0,270,434)
  option(h,0,290,"Warn when a blessing has 30 seconds left","pallySoon")
  label(h,0,348,"Click a learned spell to cast it on yourself out of combat.",muted)
  label(h,0,375,"The X snoozes that reminder for 5 minutes.",muted)
  label(h,0,402,"A blessing from another Paladin also counts.",muted)
  label(h,0,429,"Righteous Fury reminders are optional for tanks.",muted)
 end
 if rogue then
  local h=pages.rogue
  label(h,0,64,"SHOW ON BAR",accent)
  option(h,0,88,"Energy","showEnergy")
  option(h,218,88,"Combo points","showCombo")
  option(h,0,124,"Stealth status","showStealth")
  option(h,218,124,"Weapon poisons","showCoatings")
  option(h,0,160,"Poison supply","showPoisons")
  label(h,0,203,"Hover for details. Click a poison tracker to open bags.",muted)
  skin.rule(h,0,231,434)
  label(h,0,250,"POISON REMINDERS",accent)
  option(h,0,273,"Missing weapon poison","poisonAlert")
  option(h,0,309,"Warn with 30 seconds remaining","poisonSoon")
  option(h,0,345,"Low poison supply","poisonLow")
  step(h,387,"Doses at or below",function() return d.poisonLimit end,
   function(n) d.poisonLimit=math.max(0,math.min(100,d.poisonLimit+n)) end,1)
  label(h,0,441,"The X snoozes missing poison reminders for 5 minutes.",muted)
  label(h,0,465,"Coated means the weapon effect could not be identified.",muted)
 end
 if druid then
  local h=pages.druid
  label(h,0,66,"SHOW ON BAR",accent)
  option(h,0,91,"Current form","showForm")
  option(h,218,91,"Mana in all forms","showDruidMana")
  option(h,0,127,"Mark of the Wild","showMark")
  option(h,218,127,"Thorns","showThorns")
  label(h,0,173,"Gift of the Wild also counts as Mark of the Wild.",muted)
  skin.rule(h,0,205,434)
  label(h,0,224,"SPELL REMINDERS",accent)
  option(h,0,250,"Missing Mark of the Wild","markAlert")
  option(h,0,286,"Missing Thorns","thornsAlert")
  option(h,0,322,"Warn when either buff has 30 seconds left","druidSoon")
  skin.rule(h,0,375,434)
  label(h,0,395,"Click to cast on yourself. X snoozes for 5 minutes.",muted)
  label(h,0,420,"Missing buff reminders appear outside combat.",muted)
 end
 if shaman then
  local h=pages.shammy
  label(h,0,66,"SHOW ON BAR",accent)
  option(h,0,91,"Elemental shield","showShield")
  option(h,218,91,"Weapon imbue","showImbue")
  option(h,0,127,"Active totems","showTotems")
  label(h,0,173,"Hover over Totems for individual names and timers.",muted)
  skin.rule(h,0,205,434)
  label(h,0,224,"SPELL REMINDERS",accent)
  option(h,0,250,"Missing elemental shield","shieldAlert")
  option(h,0,286,"Missing main-hand imbue","imbueAlert")
  option(h,0,322,"Warn when either buff has 30 seconds left","shamSoon")
  skin.rule(h,0,375,434)
  label(h,0,395,"Click a learned spell to cast. X snoozes for 5 minutes.",muted)
  label(h,0,420,"Missing buff reminders appear outside combat.",muted)
 end
 if G.syncPets then
  local pets
  if hunter then
   local h=pages.hunter
   label(h,0,65,"SHOW ON BAR",accent)
   option(h,0,92,"Ammo","showAmmo")
   option(h,218,92,"Call Pet","showCallPet")
   option(h,0,126,"Feed Pet","showFeedPet")
   option(h,218,126,"Pet XP","showPetXP")
   label(h,0,168,"Call Pet switches to Revive Pet when your pet dies.",muted)
   skin.rule(h,0,198,434)
   label(h,0,210,"REMINDERS",accent)
   option(h,0,231,"Low Ammo","lowAmmo")
   option(h,218,231,"Missing Aspect","aspects",G.checkAspects)
   step(h,268,"Ammo at or below",function() return d.ammoLimit end,
    function(n) d.ammoLimit=math.max(0,math.min(5000,d.ammoLimit+n)) end,10)
   option(h,0,302,"Pet Unhappy","petUnhappy")
   option(h,218,302,"Pet Content","petContent")
   label(h,0,342,"Click the food icon to feed. X snoozes for 5 minutes.",muted)
   skin.rule(h,0,372,434)
   button(h,0,398,434,"Pet Emotes",function() selectPage("emotes") end)
   pets=subpage("emotes","Pet Emotes","hunter","Back to Glitter Hunter")
  end
  if warlock then
   pets=subpage("emotes","Demon Emotes","lock","Back to Glitter Lock")
   button(pages.lock,222,85,212,"Demon Emotes",function() selectPage("emotes") end)
  end
  label(pets,0,66,warlock and "PUBLIC DEMON EMOTES" or "PUBLIC PET EMOTES",accent)
  label(pets,0,94,"A keypress or world click shares a queued /em nearby.",white)
  label(pets,0,115,"No target needed. Unused moments expire after 60 seconds.",muted)
  cycle(pets,151,"Frequency",{{"Never"},{"Sometimes"},{"Rarely"}},1,1,d.petInputFrequency,
   function(choice) d.petInputFrequency=choice[1] G.syncPets() end)
  label(pets,0,193,"Sometimes: 3 to 7 minutes      Rarely: 15 to 30 minutes",muted)
  local status=label(pets,0,232,"",accent)
  button(pets,0,264,210,"Private preview",G.testPet)
  button(pets,220,264,214,warlock and "Send demon emote" or "Send pet emote",G.sendPet)
  button(pets,0,304,434,"Next moment in 10s",G.nextPetSoon)
  label(pets,0,347,"Choose Sometimes or Rarely to test the timer.",muted)
  local result=label(pets,0,388,"",white)
  local petInfo
  if hunter then
   skin.rule(pets,0,414,434)
   petInfo=label(pets,0,434,"",accent)
  end
  local function update()
   if petInfo then
    local name=UnitExists("pet") and UnitName("pet")
    local hp=name and UnitHealthMax("pet")
    local state="No active pet"
    if name then
     state=name
     if UnitIsDeadOrGhost("pet") then state=name.."   •   Dead"
     elseif hp and hp>0 then state=("%s   •   %.0f%% health"):format(name,100*UnitHealth("pet")/hp) end
    end
    petInfo:SetText(state)
   end
   status:SetText(G.petStatus())
   result:SetText(G.petResult())
  end
  local elapsed=0
  pets:SetScript("OnShow",update)
  pets:SetScript("OnUpdate",function(_,dt)
   elapsed=elapsed+dt
   if elapsed>=.25 then elapsed=0 update() end
  end)
 end
 G.buildTour(panel,side,d,selectPage,button)
 button(general,232,216,202,"Replay setup",G.startTour)
 selectPage("general")
 local launcher=CreateFrame("Frame")
 button(launcher,20,20,240,"Open Glitter Bomb options",function()
  if SettingsPanel and SettingsPanel:IsShown() then HideUIPanel(SettingsPanel) end
  G.openOptions("general")
 end)
 local category=Settings.RegisterCanvasLayoutCategory(launcher,"Glitter Bomb")
 Settings.RegisterAddOnCategory(category)
end
