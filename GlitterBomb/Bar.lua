local addonName, G = ...
local bar=CreateFrame("Frame",nil,UIParent)
local function background(f)
 local bg=f:CreateTexture(nil,"BACKGROUND")
 bg:SetAllPoints()
 bg:SetColorTexture(.045,.015,.06,.96)
 return bg
end
local function init()
 GlitterBombDB=GlitterBombDB or {}
 local d=GlitterBombDB
 for k,v in pairs({font=1,fontSize=12,alerts=true,afkScreen=true,afkChat=true,afkOrbit=true,afkLights=true,armor=true,aspects=true,showShield=true,showImbue=true,showTotems=true,shieldAlert=true,imbueAlert=true,shamSoon=false,prFort=true,prFire=true,prSpirit=true,prShadow=false,prFortAlert=true,prFireAlert=true,prSpiritAlert=true,prShadowAlert=false,prLow=false,prLimit=3,prSoon=false,warRage=true,warStance=true,warShout=true,warWeapons=true,warMissing=true,warSoon=false,warHigh=false,warLimit=90,warShield=false,mageArmor=true,mageInt=true,mageGem=true,mageRunes=true,mageArmorAlert=true,mageIntAlert=true,mageGemAlert=true,mageSoon=false,mageLow=false,mageLimit=5,pallyAura=true,pallyBless=true,pallySeal=true,pallyFury=false,pallyAuraAlert=true,pallyBlessAlert=true,pallySealAlert=false,pallyFuryAlert=false,pallySoon=false,showEnergy=true,showCombo=true,showStealth=true,showCoatings=true,showPoisons=true,poisonAlert=true,poisonSoon=false,poisonLow=true,poisonLimit=5,showForm=true,showDruidMana=true,showMark=true,showThorns=true,markAlert=true,thornsAlert=true,druidSoon=false,locked=true,hugs=true,showHugs=true,rings=true,move=true,exercise=true,explore=true,gear=true,notes=true,gold=true,clock=true,ping=true,pingMode="Both",fps=true,clock24=false,realmClock=false,tips=true,theme=1,showHP=true,lowAmmo=true,ammoLimit=100,petContent=true,petUnhappy=true,showAmmo=true,showCallPet=true,showPetXP=true,showFeedPet=true,showDemons=true,showSS=true,showShards=true,max=20,low=5,interval=5,shards=true,soulstone=true,breath=true,healthstone=true}) do
  if d[k]==nil then d[k]=v end
 end
 local hunter=select(2,UnitClass("player"))=="HUNTER"
 local lock=select(2,UnitClass("player"))=="WARLOCK"
 local panel=CreateFrame("Frame","GlitterBombOptions",UIParent)
 panel:SetFrameStrata("DIALOG")
 panel:SetSize(660,608)
 panel:SetPoint("CENTER")
 panel:EnableMouse(true)
 G.skin.apply(d.theme)
 G.skin.frame(panel,660,608)
 panel:Hide()
 table.insert(UISpecialFrames,"GlitterBombOptions")
 local function toggle() panel:SetShown(not panel:IsShown()) end
 bar:SetHeight(28)
 local surface=background(bar)
 local position=G.DockBar(bar,d)
 local tabs={}
 local dragging
 local theme=G.themes[d.theme] or G.themes[1]
 local function tip(b)
  if dragging or not d.tips or not b:IsShown() then return end
  GameTooltip:SetOwner(b,"ANCHOR_NONE")
  GameTooltip:ClearAllPoints()
  local side=b.group=="right" and "RIGHT" or b.group=="left" and "LEFT" or ""
  local above=d.bottom
  GameTooltip:SetPoint((above and "BOTTOM" or "TOP")..side,b,(above and "TOP" or "BOTTOM")..side,0,above and 4 or -4)
  GameTooltip:SetText(b.title,unpack(theme[4]))
  for _,line in ipairs(b.lines or {}) do GameTooltip:AddLine(line,.93,.93,1,true) end
  if b.key and not d.locked then GameTooltip:AddLine("Drag to reorder.",1,.7,.9)
  elseif b.hint then GameTooltip:AddLine(b.hint,.65,.85,.95) end
  GameTooltip:Show()
 end
 local function hideTip(b)
  if GameTooltip:IsOwned(b) then GameTooltip:Hide() end
 end
 local samples={ping="H 888  W 888 ms",fps="888 FPS",clock="88:88 PM"}
 local function tab(key,group,title,icon,click,settings,hint)
  local b=CreateFrame("Button",nil,bar)
  tabs[#tabs+1]=b
  b.key,b.group,b.title,b.hint=key,group,title,hint
  b:SetHeight(28)
  b:RegisterForClicks("LeftButtonUp","RightButtonUp")
  b:SetScript("OnEnter",tip)
  b:SetScript("OnLeave",hideTip)
  b:SetScript("OnHide",hideTip)
  b:SetScript("OnClick",function(_,button)
   hideTip(b)
   if b.key and not d.locked then return end
   if button=="RightButton" then
    if settings then settings() end
   elseif click then click() end
  end)
  local texture=icon and ("Interface\\Icons\\"..icon) or ("Interface\\AddOns\\"..addonName.."\\Art\\Cog")
  local prefix=icon==false and "" or ("|T"..texture..":17|t"..(key and key~="showDemons" and key~="notes" and "  " or ""))
  local t=b:CreateFontString(nil,"OVERLAY","GameFontNormal")
  t:SetPoint("CENTER")
  b.text=t
  return function(s,lines,art)
   b.lines=lines
   if b.face~=d.fontPath or b.size~=d.fontSize or (key=="ping" and b.mode~=d.pingMode) then
    if key=="ping" then
     b.mode=d.pingMode
     samples.ping=b.mode=="Home" and "H 888 ms" or b.mode=="World" and "W 888 ms" or "H 888  W 888 ms"
    end
    local path=d.fontPath or G.fonts[1][2]
    if not t:SetFont(path,d.fontSize,"") then t:SetFont(STANDARD_TEXT_FONT,d.fontSize,"") end
    b.face,b.size=d.fontPath,d.fontSize
    if samples[key] then
     t:SetText(prefix..samples[key])
     b.reserve=t:GetStringWidth()
    end
   end
   t:SetText((art and ("|T"..art..":17|t  ") or prefix)..s)
   b.width=math.ceil(math.max(b.reserve or 0,t:GetStringWidth()))+22
   if d.tips and GameTooltip:IsOwned(b) then tip(b) end
  end
 end
 local hugs=tab("hugs","left","Glitter Hugs","INV_ValentinesCandy",function() SlashCmdList.GLITTERHUGS("history") end,function() SlashCmdList.GLITTERHUGS("") end,"Click for history. Right-click for settings.")
 local stats={}
 local icons={move="Ability_Rogue_Sprint",exercise="Ability_Warrior_Charge",explore="INV_Misc_Map_01"}
 for _,m in ipairs(G.metrics) do
  stats[m.key]=tab(m.key,"left",m.label,icons[m.key],
   function() SlashCmdList.GLITTERHEALTH("") end,
   function() SlashCmdList.GLITTERHEALTH("settings") end,
   "Click for dashboard. Right-click for settings.")
 end
 local shards,soul,hp,demons,syncDemons
 if lock then
  shards=tab("showShards","center","Soul Shards","INV_Misc_Gem_Amethyst_02",nil,function()
   if IsShiftKeyDown() then G.deleteExcessShard() end
  end,"Shift + right-click to permanently delete one shard above target.")
  soul=tab("showSS","center","Soulstone","Spell_Shadow_SoulGem")
  hp=tab("showHP","center","Healthstone","INV_Stone_04")
  demons=tab("showDemons","center","Summon demon","Spell_Shadow_SummonImp",nil,nil,"Click to choose a learned summon.")
  syncDemons=G.demonPicker(tabs[#tabs],tip,hideTip)
 end
 local updatePriest=select(2,UnitClass("player"))=="PRIEST" and G.attachPriest(d,tab)
 local updateWarrior=select(2,UnitClass("player"))=="WARRIOR" and G.attachWarrior(d,tab)
 local updateMage=select(2,UnitClass("player"))=="MAGE" and G.attachMage(d,tab)
 local updatePaladin=select(2,UnitClass("player"))=="PALADIN" and G.attachPaladin(d,tab)
 local updateRogue=select(2,UnitClass("player"))=="ROGUE" and G.attachRogue(d,tab)
 local updateDruid=select(2,UnitClass("player"))=="DRUID" and G.attachDruid(d,tab)
 local updateShaman=select(2,UnitClass("player"))=="SHAMAN" and G.attachShaman(d,tab)
 local updateHunter=hunter and G.attachHunter(d,tab,tabs,tip,hideTip)
 local gear=tab("gear","right","Equipment durability","Trade_BlackSmithing")
 local gold=tab("gold","right","Character money",false)
 local clock=tab("clock","right","Clock",false)
 local ping=tab("ping","right","Latency","Spell_Nature_FarSight")
 local fps=tab("fps","right","Frames per second","INV_Gizmo_02")
 local notes=tab("notes","right","Glitter Notes","INV_Misc_Note_01",G.toggleNotes,nil,"Click to open the notepad.  /gbnotes")
 local cog=tab(nil,"right","Glitter Bomb",nil,toggle,toggle,"Click for Glitter Bomb settings.")
 local defaults=tabs
 local function combat() return (lock or hunter) and InCombatLockdown() end
 if lock then
  G.attachStones(defaults,tip,hideTip)
  G.initSpellAlerts(d)
 elseif hunter then
  G.initAspects(d)
 end
 tabs=G.orderTabs(defaults,d.order)
 local function layout()
  if combat() then return end
  if lock then G.syncStones() syncDemons() end
  local sizes={left=0,center=0,right=0}
  for _,b in ipairs(tabs) do
   b:SetShown(not b.key or (d[b.key] and (b.key~="hugs" or d.showHugs) and (not stats[b.key] or d.rings)))
   if b:IsShown() then sizes[b.group]=sizes[b.group]+b.width end
  end
  local needed=sizes.center>0 and (2*math.max(sizes.left,sizes.right)+sizes.center) or (sizes.left+sizes.right+(d.locked and 0 or 48))
  local scale=math.min(1,math.max(1,bar:GetWidth()-8)/needed)
  local w=bar:GetWidth()/scale
  local x={left=4,center=math.max(4+sizes.left,math.min((w-sizes.center)/2,w-sizes.right-sizes.center-4)),right=w-sizes.right-4}
  for _,b in ipairs(tabs) do
   if b:IsShown() then
    b:SetScale(scale)
    b:SetWidth(b.width)
    b:ClearAllPoints()
    b:SetPoint("LEFT",bar,"LEFT",x[b.group],0)
    b.startX=x[b.group]*scale
    b.endX=b.startX+b.width*scale
    x[b.group]=x[b.group]+b.width
    b.text:SetTextColor(unpack(b.key and theme[3] or theme[4]))
    if not d.tips then hideTip(b) end
   end
  end
 end
 local previousDay,previousHugs,previousRings
 local function refresh()
  if dragging then return end
  theme=G.themes[d.theme] or G.themes[1]
  surface:SetColorTexture(theme[2][1],theme[2][2],theme[2][3],.96)
  notes("",{"Shared across characters on this account."})
  cog("",{"Theme   "..theme[1],"Type /gb for options."})
  local today=date("%Y-%m-%d")
  local total=GlitterHugsDB.count or 0
  if d.hugs then
   hugs(total.." hugs",{"Hugs today   "..total})
   if previousDay==today and previousHugs and total>previousHugs and (total==1 or total%10==0) then G.celebrate("hug",total) end
  end
  previousHugs=d.hugs and total or nil
  local closed=0
  if d.rings then
   local db=GlitterHealthForeverDB or {}
   local day=G.Today and G.Today() or (db.days and db.days[today]) or {}
   for _,m in ipairs(G.metrics) do
    local amount,goal,progress
    if G.Progress then
     amount,goal,progress=G.Progress(day,m)
    else
     -- The standalone Health addon owns its database when loaded.
     amount=day[m.key] or 0
     goal=(day.goals and day.goals[m.key]) or (db.goals and db.goals[m.key]) or m.default
     progress=amount/(goal*m.multiplier)
    end
    if progress>=1 then closed=closed+1 end
    local value=m.format(amount)
    stats[m.key](m.label.." "..value,{
     "Today   "..value.." / "..goal.." "..m.unit,
     math.floor(progress*100).."% of goal",m.detail})
   end
   if previousDay==today and previousRings and closed>previousRings then G.celebrate("ring",closed) end
  end
  previousDay,previousRings=today,d.rings and closed or nil
  if d.gear then gear(G.durability()) end
  if d.gold then gold(G.money()) end
  if d.clock then clock(G.clock(d)) end
  if d.ping then ping(G.latency(d.pingMode)) end
  if d.fps then fps(G.frameRate()) end
  if updatePriest then updatePriest() end
  if updateWarrior then updateWarrior() end
  if updateMage then updateMage() end
  if updatePaladin then updatePaladin() end
  if updateRogue then updateRogue() end
  if updateDruid then updateDruid() end
  if updateShaman then updateShaman() end
  if updateHunter then updateHunter() end
  if lock then
   local n,s,h,ssItem,hpItem=G.warlock()
   demons("",{"Choose a demon to cast its summon spell."})
   shards(n,{"Stock   "..n,"Low at "..d.low.." or fewer. Target   "..d.max})
   local hint=combat() and "Button actions update after combat." or nil
   local ssAction=ssItem and "Click to use on a living friendly target or yourself." or "Click to create a Soulstone."
   local hpAction=hpItem and "Click to use your Healthstone." or "Click to create a Healthstone."
   soul(s,{s,"? means the last recipient is out of view.",d.locked and (hint or ssAction) or nil})
   hp(h,{"In bags   "..h,d.locked and (hint or hpAction) or nil})
  end
  layout()
 end
 local marker=bar:CreateTexture(nil,"OVERLAY")
 marker:SetSize(3,26)
 marker:Hide()
 local ghost=bar:CreateFontString(nil,"OVERLAY","GameFontNormal")
 ghost:Hide()
 local function target()
  local x,y=GetCursorPosition()
  local scale=bar:GetEffectiveScale()
  x,y=x/scale-bar:GetLeft(),y/scale-bar:GetBottom()
  if y < -20 or y > bar:GetHeight()+20 then return end
  return G.dropTarget(tabs,bar:GetWidth(),x)
 end
 local function preview()
  local group,_,x=target()
  marker:SetShown(group~=nil)
  ghost:ClearAllPoints()
  if group then
   marker:ClearAllPoints()
   marker:SetPoint("CENTER",bar,"LEFT",math.max(2,math.min(x,bar:GetWidth()-2)),0)
   marker:SetColorTexture(unpack(theme[4]))
  end
  local cursor=GetCursorPosition()/bar:GetEffectiveScale()-bar:GetLeft()
  local pad=math.min(120,bar:GetWidth()/2)
  ghost:SetPoint("CENTER",bar,"LEFT",math.max(pad,math.min(cursor,bar:GetWidth()-pad)),d.bottom and 30 or -30)
  ghost:SetText(group and (dragging.title.."  •  "..group:upper()) or "Release to cancel")
 end
 local function finish(commit)
  if not dragging then return end
  if commit and not d.locked then
   local group,before=target()
   if group then d.order=G.moveTab(tabs,dragging,group,before) or d.order end
  end
  dragging:SetAlpha(1)
  dragging=nil
  bar:SetScript("OnUpdate",nil)
  marker:Hide()
  ghost:Hide()
  tabs=G.orderTabs(defaults,d.order)
  refresh()
 end
 for _,b in ipairs(tabs) do
  if b.key then
   b:RegisterForDrag("LeftButton")
   b:SetScript("OnDragStart",function(self)
    if combat() or d.locked or dragging or not self.startX then return end
    dragging=self
    hideTip(self)
    self:SetAlpha(.4)
    ghost:Show()
    preview()
    bar:SetScript("OnUpdate",preview)
   end)
   b:SetScript("OnDragStop",function(self) if dragging==self then finish(true) end end)
  end
 end
 bar:SetScript("OnHide",function() finish(false) end)
 if lock or hunter then
  local events=CreateFrame("Frame")
  events:RegisterEvent("PLAYER_REGEN_DISABLED")
  events:RegisterEvent("PLAYER_REGEN_ENABLED")
  events:SetScript("OnEvent",function(_,event)
   if event=="PLAYER_REGEN_DISABLED" then finish(false) else refresh() end
  end)
 end
 G.initAway(d)
 G.syncMouse=G.initMouse(d)
 G.syncExtras=G.initExtras(d)
 G.syncPets=G.initPets(d)
 G.buildOptions(panel,d,lock,refresh,position,function() finish(false) refresh() end,function()
  finish(false)
  d.order=nil
  tabs=G.orderTabs(defaults)
  refresh()
 end)
 if lock then
  SLASH_GLITTERBOMBSHARDS1="/gbshards"
  SlashCmdList.GLITTERBOMBSHARDS=G.shardCommand
 end
 SLASH_GLITTERBOMB1="/gb"
 SLASH_GLITTERBOMB2="/glitterbomb"
 SlashCmdList.GLITTERBOMB=toggle
 C_Timer.After(3,function() C_Timer.NewTicker(1,refresh) refresh() end)
end
bar:RegisterEvent("PLAYER_LOGIN")
bar:SetScript("OnEvent",init)
