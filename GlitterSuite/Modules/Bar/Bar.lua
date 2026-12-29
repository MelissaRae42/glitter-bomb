local _, Suite = ...
Suite:RegisterFile("Bar", function(...)
local GlitterCore = Suite.core
local addonName, G = ...
local bar=CreateFrame("Frame",nil,UIParent)
local function background(f)
 local bg=f:CreateTexture(nil,"BACKGROUND")
 bg:SetAllPoints()
 local base=GlitterCore:SharedTheme()[2]
 bg:SetColorTexture(base[1],base[2],base[3],.96)
 return bg
end
local function init()
 Suite.character.modules.Bar=Suite.character.modules.Bar or {}
 local d=Suite.character.modules.Bar
 -- An initialized pre-factory Bar with no explicit order used the old
 -- implicit arrangement. Preserve that arrangement once on upgrade.
 local legacyLayout=d.order==nil and d.barLayoutVersion==nil and (d.bottom~=nil or d.locked~=nil or d.gear~=nil)
 G.migrateHealthStats(d)
 for k,v in pairs({font=1,fontSize=12,showShield=true,showImbue=true,showTotems=true,prFort=true,prFire=true,prSpirit=true,prShadow=false,warRage=true,warStance=true,warShout=true,warWeapons=true,mageArmor=true,mageInt=true,mageGem=true,mageRunes=true,pallyAura=true,pallyBless=true,pallySeal=true,pallyFury=false,showEnergy=false,showCombo=false,showStealth=false,showCoatings=false,showPoisons=true,showForm=true,showDruidMana=true,showMark=true,showThorns=true,locked=true,bottom=true,gear=true,gold=true,friends=false,guild=false,bags=true,hugStats=true,notes=true,mail=true,xp=false,zone=false,clock=true,ping=true,pingMode="Both",fps=true,clock24=false,realmClock=false,tips=true,theme=1,showHP=true,showAmmo=true,showCallPet=true,showPetXP=true,showFeedPet=true,showDemons=true,showSS=true,showShards=true,max=20,low=5,warLimit=90,mageLimit=5,prLimit=3,poisonLimit=5,}) do
  if d[k]==nil then d[k]=v end
 end
 d.alerts=false
 local hunter=select(2,UnitClass("player"))=="HUNTER"
 local lock=select(2,UnitClass("player"))=="WARLOCK"
 local panel=GlitterCore:CreatePage("GlitterBarOptions",660,608)
 panel:SetFrameStrata("DIALOG")
 panel:SetSize(660,608)
 panel:EnableMouse(true)
 G.skin.apply(d.theme)
 panel:Hide()
 local function toggle() GlitterCore:Toggle("GlitterBar") end
 bar:SetHeight(28)
 local surface=background(bar)
 local position=G.DockBar(bar,d)
 local tabs={}
 local dragging
 local arrange={}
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
  b.layoutTitle=title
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
 local utilityInfo=G.utilityCache()
 local utilities={}
 for _,item in ipairs({
  {"friends","Friends online","INV_Misc_GroupLooking",G.openFriends},
  {"guild","Guild members online","INV_Misc_TabardPVP_01",G.openGuild},
  {"bags","Free bag slots","INV_Misc_Bag_08",G.openBags},
  {"mail","New mail","INV_Letter_15"},
  {"xp","Experience","INV_Misc_Book_09"},
  {"zone","Current zone","INV_Misc_Map_01",G.openMap},
 }) do
  utilities[item[1]]=tab(item[1],"left",item[2],item[3],item[4],nil,item[4] and "Click to open the related game panel." or nil)
 end
 -- Resolve providers at refresh/click time: Bar loads before Health and Hugs.
 -- Disabled or failed providers never run, even if the character has history.
 local stats={}
 local function provider(id,capability)
  local module=GlitterCore.modules["Glitter"..id]
  if Suite.active[id] and module and type(module[capability or "barStats"])=="function" then return module end
 end
 for _,item in ipairs({
  {"healthMove","Health","move","Move"},
  {"healthExercise","Health","exercise","Exercise"},
  {"healthExplore","Health","explore","Explore"},
  {"hugStats","Hugs",nil,"Glitter Hugs"},
 }) do
  local key,id,metric,title=item[1],item[2],item[3],item[4]
  local function available() return provider(id)~=nil end
  local function openStats()
   local module=provider(id)
   if module and module.barOpen and not InCombatLockdown() then
    GlitterCore:Close()
    module.barOpen()
   end
  end
  local function openSettings()
   if available() and not InCombatLockdown() then GlitterCore:Open("Glitter"..id) end
  end
  stats[#stats+1]={key=key,id=id,metric=metric,display=tab(key,"left",title,false,openStats,openSettings,
   "Click for details. Right-click for settings.")}
  tabs[#tabs].available=available
  tabs[#tabs]:Hide()
 end
 -- Icon-only shortcut using the same line-art Notepad icon as the Suite menu.
 local function noteProvider() return provider("Notepad","barOpen") end
 local notes=tab("notes","right","Glitter Notepad",false,function()
  local module=noteProvider()
  if module and not InCombatLockdown() then module.barOpen() end
 end,function()
  if noteProvider() and not InCombatLockdown() then GlitterCore:Open("GlitterNotepad") end
 end,"Click to open or close Notepad. Right-click for settings.")
 local noteTab=tabs[#tabs]
 noteTab.available=function() return noteProvider()~=nil end
 noteTab.reserve=19
 local noteIcon=noteTab:CreateTexture(nil,"ARTWORK")
 noteIcon:SetSize(19,19)
 noteIcon:SetPoint("CENTER")
 noteIcon:SetTexture("Interface\\AddOns\\GlitterSuite\\Art\\UI\\Notepad.tga")
 noteTab:Hide()
 local function toggleGeneral() GlitterCore:Toggle("general") end
 local cog=tab(nil,"right","Glitter Suite",nil,toggleGeneral,toggleGeneral,"Click for Suite General settings.")
 local defaults=tabs
 local function combat() return (lock or hunter) and InCombatLockdown() end
 if lock then
  G.attachStones(defaults,tip,hideTip)
 end
 local factoryOrder=G.factoryOrder(defaults)
 if legacyLayout then d.order=G.legacyOrder(defaults) end
 d.barLayoutVersion=1
 tabs=G.orderTabs(defaults,d.order or factoryOrder)
 local wasLocked
 local function layout()
  if combat() then return end
  if wasLocked~=d.locked then
   wasLocked=d.locked
   GlitterCore:RequestControllerSync()
  end
  if lock then G.syncStones() syncDemons() end
  local sizes={left=0,center=0,right=0}
  for _,b in ipairs(tabs) do
   b:SetShown(not b.key or (d[b.key] and (not b.available or b.available())))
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
 local function refresh()
  if dragging then return end
  theme=G.themes[d.theme] or G.themes[1]
  surface:SetColorTexture(theme[2][1],theme[2][2],theme[2][3],.96)
  cog("",{"Theme   "..theme[1],"Type /gbar for Bar settings."})
  if d.gear then gear(G.durability()) end
  if d.gold then gold(G.money()) end
  if d.clock then clock(G.clock(d)) end
  if d.ping then ping(G.latency(d.pingMode)) end
  if d.fps then fps(G.frameRate()) end
  for key,display in pairs(utilities) do if d[key] then display(utilityInfo(key)) end end
  if d.notes and noteProvider() then
   notes("",{"Open your saved notes."})
   noteIcon:SetVertexColor(unpack(theme[4]))
  end
  for _,item in ipairs(stats) do
   local module=d[item.key] and provider(item.id)
   if module then item.display(module.barStats(item.metric)) end
  end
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
  if commit and not d.locked and not InCombatLockdown() then
   local group,before=target()
   if group then d.order=G.moveTab(tabs,dragging,group,before,d.order) or d.order end
  end
  dragging:SetAlpha(1)
  dragging=nil
  bar:SetScript("OnUpdate",nil)
  marker:Hide()
  ghost:Hide()
  tabs=G.orderTabs(defaults,d.order or factoryOrder)
  refresh()
  if arrange.redraw then arrange.redraw() end
 end
 for _,b in ipairs(tabs) do
  if b.key then
   b:RegisterForDrag("LeftButton")
   b:SetScript("OnDragStart",function(self)
    if InCombatLockdown() or d.locked or dragging or not self.startX then return end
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
 do
  local events=CreateFrame("Frame")
  events:RegisterEvent("PLAYER_REGEN_DISABLED")
  events:RegisterEvent("PLAYER_REGEN_ENABLED")
  events:SetScript("OnEvent",function(_,event)
   if event=="PLAYER_REGEN_DISABLED" then finish(false) else refresh() end
   if arrange.redraw then arrange.redraw() end
  end)
 end
 function arrange.list()
  local list={}
  for _,b in ipairs(tabs) do if b.key then list[#list+1]=b end end
  return list
 end
 local function find(key)
  for _,b in ipairs(tabs) do if b.key==key then return b end end
 end
 local function changed(order)
  if order then d.order=order end
  tabs=G.orderTabs(defaults,d.order or factoryOrder)
  refresh()
  if arrange.redraw then arrange.redraw() end
 end
 function arrange.move(key,group)
  if InCombatLockdown() then return end
  finish(false)
  local b=find(key)
  if b and b.group~=group then changed(G.moveTab(tabs,b,group,nil,d.order)) end
 end
 function arrange.step(key,direction)
  if InCombatLockdown() then return end
  finish(false)
  local b=find(key)
  if b then local order=G.stepTab(tabs,b,direction,d.order) if order then changed(order) end end
 end
 function arrange.visible(key,value)
  if InCombatLockdown() or not key or not find(key) then return end
  finish(false)
  d[key]=not not value
  changed()
 end
 G.syncPets=G.initPets(d)
 G.buildOptions(panel,d,lock,refresh,position,function() finish(false) refresh() end,function()
  if InCombatLockdown() then return end
  finish(false)
  d.order=nil
  tabs=G.orderTabs(defaults,factoryOrder)
  refresh()
  if arrange.redraw then arrange.redraw() end
 end,arrange)
 if lock then
  SLASH_GLITTERBARSHARDS1="/gbshards"
  SlashCmdList.GLITTERBARSHARDS=G.shardCommand
 end
 GlitterCore:TrackControllerFrame(bar,true,function() return d.locked end)
 GlitterCore:RegisterModule({id="GlitterBar",name="Glitter Bar",short="Bar",version=GlitterCore:AddonVersion("GlitterBar","1.1.0"),page=panel,db=d})
 SLASH_GLITTERBAR1="/gbar"
 SLASH_GLITTERBAR2="/glitterbar"
 SlashCmdList.GLITTERBAR=toggle
 C_Timer.After(3,function() C_Timer.NewTicker(1,refresh) refresh() end)
end
G.initialize=init

end)
