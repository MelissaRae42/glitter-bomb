local _, Suite = ...
Suite:RegisterFile("Notifications", function(...)
local GlitterCore = Suite.core
local addonName,G=...
local function init()
 Suite.character.modules.Notifications=Suite.character.modules.Notifications or {}
 local d=Suite.character.modules.Notifications
 -- New alerts start lower-center; saved/custom positions (including the
 -- old implicit top anchor) are left alone.
 if d.alerts==nil and d.alertX==nil and d.alertY==nil then
  d.alertX,d.alertY=.5,.32
 end
 d.hugs,d.showHugs=nil,nil
 for k,v in pairs({font=1,fontSize=12,alerts=true,afkScreen=true,afkChat=true,afkOrbit=true,afkLights=true,armor=true,aspects=true,showShield=true,showImbue=true,showTotems=true,shieldAlert=true,imbueAlert=true,shamSoon=false,prFort=true,prFire=true,prSpirit=true,prShadow=false,prFortAlert=true,prFireAlert=true,prSpiritAlert=true,prShadowAlert=false,prLow=false,prLimit=3,prSoon=false,warRage=true,warStance=true,warShout=true,warWeapons=true,warMissing=true,warSoon=false,warHigh=false,warLimit=90,warShield=false,mageArmor=true,mageInt=true,mageGem=true,mageRunes=true,mageArmorAlert=true,mageIntAlert=true,mageGemAlert=true,mageSoon=false,mageLow=false,mageLimit=5,pallyAura=true,pallyBless=true,pallySeal=true,pallyFury=false,pallyAuraAlert=true,pallyBlessAlert=true,pallySealAlert=false,pallyFuryAlert=false,pallySoon=false,showEnergy=true,showCombo=true,showStealth=true,showCoatings=true,showPoisons=true,poisonAlert=true,poisonSoon=false,poisonLow=true,poisonLimit=5,showForm=true,showDruidMana=true,showMark=true,showThorns=true,markAlert=true,thornsAlert=true,druidSoon=false,locked=true,gear=true,notes=true,gold=true,clock=true,ping=true,pingMode="Both",fps=true,clock24=false,realmClock=false,tips=true,theme=1,showHP=true,lowAmmo=true,ammoLimit=100,petContent=true,petUnhappy=true,showAmmo=true,showCallPet=true,showPetXP=true,showFeedPet=true,showDemons=true,showSS=true,showShards=true,max=20,low=5,interval=5,shards=true,soulstone=true,breath=true,healthstone=true}) do
  if d[k]==nil then d[k]=v end
 end
 -- Notification scans must not depend on the old bar visibility settings.
 for _,key in ipairs({"showShards","showSS","showHP","showAmmo","showFeedPet"}) do d[key]=true end
 local hunter=select(2,UnitClass("player"))=="HUNTER"
 local lock=select(2,UnitClass("player"))=="WARLOCK"
 local panel=GlitterCore:CreatePage("GlitterNotificationsOptions",660,608)
 panel:SetFrameStrata("DIALOG")
 panel:SetSize(660,608)
 panel:EnableMouse(true)
 G.skin.apply(d.theme)
 panel:Hide()
 local function toggle() GlitterCore:Toggle("GlitterNotifications") end
 local tabs={}
 local function tab() tabs[#tabs+1]={} return function() end end
 local function noop() end
 if lock then G.initSpellAlerts(d) elseif hunter then G.initAspects(d) end
 local updatePriest=select(2,UnitClass("player"))=="PRIEST" and G.attachPriest(d,tab)
 local updateWarrior=select(2,UnitClass("player"))=="WARRIOR" and G.attachWarrior(d,tab)
 local updateMage=select(2,UnitClass("player"))=="MAGE" and G.attachMage(d,tab)
 local updatePaladin=select(2,UnitClass("player"))=="PALADIN" and G.attachPaladin(d,tab)
 local updateRogue=select(2,UnitClass("player"))=="ROGUE" and G.attachRogue(d,tab)
 local updateDruid=select(2,UnitClass("player"))=="DRUID" and G.attachDruid(d,tab)
 local updateShaman=select(2,UnitClass("player"))=="SHAMAN" and G.attachShaman(d,tab)
 local updateHunter=hunter and G.attachHunter(d,tab,tabs,noop,noop)
 local function refresh()
  for _,update in pairs({updatePriest,updateWarrior,updateMage,updatePaladin,updateRogue,updateDruid,updateShaman,updateHunter}) do if update then update() end end
  if lock then G.warlock() G.checkArmor() G.checkBreath() end
  if hunter then G.checkAspects() end
  if G.refreshClassStatus then G.refreshClassStatus() end
 end
 G.buildOptions(panel,d,lock,refresh,noop,noop,noop)
 GlitterCore:RegisterModule({id="GlitterNotifications",name="Glitter Notifications",short="Notifications",version=GlitterCore:AddonVersion("GlitterNotifications","1.1.0"),page=panel,db=d})
 SLASH_GLITTERNOTIFICATIONS1="/gn"
 SLASH_GLITTERNOTIFICATIONS2="/glitternotifications"
 SlashCmdList.GLITTERNOTIFICATIONS=toggle
 C_Timer.After(3,function() C_Timer.NewTicker(1,refresh) refresh() end)
end
G.initialize=init

end)
