local _, Suite = ...
Suite:RegisterFile("Notifications", function(...)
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
 local defaultPage
 local function selectPage(key)
  if not key or key=="general" then key=defaultPage end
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
  selectPage(key)
  GlitterCore:Open("GlitterNotifications")
 end
 -- The Suite owns the only outer window. This header is flat, with
 -- horizontal section buttons and no old standalone sidebar or borders.
 local side=CreateFrame("Frame",nil,panel)
 side:SetSize(660,92)
 side:SetPoint("TOPLEFT",0,0)
 GlitterCore:Label(side,"Glitter Notifications",24,16,nil,nil,30)
 local sections={}
 local classes={{"lock","Warlock"},{"hunter","Hunter"},{"shammy","Shaman"},{"druid","Druid"},{"rogue","Rogue"},{"pally","Paladin"},{"mage","Mage"},{"warrior","Warrior"},{"priest","Priest"}}
 for _,item in ipairs(classes) do
  if not disabled[item[1]] then sections[#sections+1]=item end
 end
 if #sections==0 then sections={{"alerts","Alerts"}} end
 defaultPage=sections[1][1]
 local tabWidth=148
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
   if (warlock or hunter) and InCombatLockdown() and (key=="showCallPet" or key=="showPetXP" or key=="showFeedPet" or key=="showAmmo" or key=="locked" or key=="showHP" or key=="showSS" or key=="showDemons") then
    sync()
    print("|cff"..GlitterCore:ThemeHex().."Glitter Notifications|r  Change action buttons and layout locks after combat.")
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
 -- Every class page exposes the same character-wide master switch.
 -- Individual reminder preferences remain intact when the master is off.
 local masters={}
 local function syncMasters()
  for _,control in ipairs(masters) do control:SetChecked(d.alerts==true) end
 end
 local function master(page,y,title)
  local control=option(page,0,y,title,"alerts",function()
   syncMasters()
   if not d.alerts and G.dismiss then G.dismiss() end
  end)
  masters[#masters+1]=control
  return control
 end
 local function preview(key,body)
  return function() G.alert(key,body,true) end
 end
 -- Common controls live beside the class tab, not on a second page.
 GlitterCore:Button(side,"Move alerts",186,59,140,function() G.moveAlerts(panel) end,false,30)
 GlitterCore:Button(side,"Reset alerts",336,59,140,G.resetAlerts,false,30)
 local function classHeader(page,name,kind,message)
  master(page,61,"Enable "..name.." notifications")
  button(page,345,61,165,"Preview alert",preview(kind,message))
  rule(page,0,106,510)
 end
 if pages.alerts then
  master(pages.alerts,61,"Enable class notifications")
  button(pages.alerts,345,61,165,"Preview alert",preview("sample","A little sparkle for your screen!"))
 end
 local function heading(page,y,title) label(page,0,y,title,accent) end
 local function hint(page,y,message)
  local t=label(page,0,y,message,muted)
  t:SetWidth(530)
  return t
 end
 if warlock then
  local h=pages.lock
  classHeader(h,"Warlock","hp","Preview: your Healthstone is missing.")
  heading(h,121,"SPELL AND ITEM REMINDERS")
  option(h,0,148,"Missing Unending Breath while swimming","breath")
  option(h,0,183,"Missing Demon Armor or Demon Skin","armor")
  option(h,0,218,"Low or missing Soul Shards","shards")
  option(h,0,253,"Missing or expiring Soulstone","soulstone")
  option(h,0,288,"Missing Healthstone","healthstone")
  step(h,332,"Soul Shards at or below",function() return d.low end,function(n) d.low=math.max(0,math.min(d.max-1,d.low+n)) end,1)
  step(h,375,"Shard & stone repeat (min)",function() return d.interval==0 and "Once" or d.interval end,function(n) d.interval=math.max(0,math.min(60,d.interval+n)) end,1)
  hint(h,420,"Click a spell reminder to cast outside combat. X snoozes for 5 minutes.")
 end
 if priest then
  local h=pages.priest
  classHeader(h,"Priest","prFortSoon","Preview: Fortitude has 30 seconds left.")
  heading(h,121,"BUFF REMINDERS")
  for i,item in ipairs({{"prFort","Fortitude"},{"prFire","Inner Fire"},{"prSpirit","Divine Spirit"},{"prShadow","Shadow Protection"}}) do
   option(h,0,148+(i-1)*35,"Missing "..item[2],item[1].."Alert")
  end
  option(h,0,293,"Warn 30 seconds before selected buffs expire","prSoon")
  option(h,0,328,"Low Inner Fire charges","prLow")
  step(h,371,"Charges at or below",function() return d.prLimit end,function(n) d.prLimit=math.max(1,math.min(20,d.prLimit+n)) end,1)
  hint(h,422,"Group prayers count. Click to cast outside combat. X snoozes for 5 minutes.")
 end
 if warrior then
  local h=pages.warrior
  classHeader(h,"Warrior","warSoon","Preview: Battle Shout has 30 seconds left.")
  heading(h,121,"COMBAT AND BUFF REMINDERS")
  option(h,0,148,"Missing Battle Shout when you have enough rage","warMissing")
  option(h,0,183,"Warn 30 seconds before Battle Shout expires","warSoon")
  option(h,0,218,"Defensive Stance without a shield","warShield")
  option(h,0,253,"High rage warning, including in combat","warHigh")
  step(h,297,"Rage at or above",function() return d.warLimit end,function(n) d.warLimit=math.max(10,math.min(100,d.warLimit+n)) end,5)
  hint(h,348,"A party member's shout counts. Click to cast outside combat.")
  hint(h,374,"X snoozes missing buff reminders for 5 minutes.")
 end
 if mage then
  local h=pages.mage
  classHeader(h,"Mage","mageArmorSoon","Preview: your armor has 30 seconds left.")
  heading(h,121,"BUFF AND SUPPLY REMINDERS")
  for i,item in ipairs({{"mageArmor","Mage armor"},{"mageInt","Arcane Intellect"},{"mageGem","Mana gem"}}) do
   option(h,0,148+(i-1)*35,"Missing "..item[2],item[1].."Alert")
  end
  option(h,0,253,"Warn 30 seconds before armor or Intellect expires","mageSoon")
  option(h,0,288,"Low teleportation or portal runes","mageLow")
  step(h,332,"Runes at or below",function() return d.mageLimit end,function(n) d.mageLimit=math.max(0,math.min(100,d.mageLimit+n)) end,1)
  hint(h,381,"Arcane Brilliance and any mana gem count toward your reminders.")
  hint(h,407,"Click to cast outside combat. X snoozes for 5 minutes.")
 end
 if pally then
  local h=pages.pally
  classHeader(h,"Paladin","pallySoon","Preview: your blessing has 30 seconds left.")
  heading(h,121,"BUFF REMINDERS")
  for i,item in ipairs({{"pallyAura","Paladin aura"},{"pallyBless","Blessing"},{"pallySeal","Seal"},{"pallyFury","Righteous Fury"}}) do
   option(h,0,148+(i-1)*35,"Missing "..item[2],item[1].."Alert")
  end
  option(h,0,293,"Warn 30 seconds before a blessing expires","pallySoon")
  hint(h,344,"Blessings from other Paladins count. Righteous Fury is optional for tanks.")
  hint(h,370,"Click to cast outside combat. X snoozes for 5 minutes.")
 end
 if rogue then
  local h=pages.rogue
  classHeader(h,"Rogue","poisonLow","Preview: only 5 poison doses remain.")
  heading(h,121,"POISON REMINDERS")
  option(h,0,148,"Missing weapon poison","poisonAlert")
  option(h,0,183,"Warn 30 seconds before poison expires","poisonSoon")
  option(h,0,218,"Low poison supply","poisonLow")
  step(h,262,"Doses at or below",function() return d.poisonLimit end,
   function(n) d.poisonLimit=math.max(0,math.min(100,d.poisonLimit+n)) end,1)
  hint(h,310,"X snoozes a missing poison reminder for 5 minutes.")
  rule(h,0,349,510)
  heading(h,365,"POISON DETECTION")
  local status=hint(h,392,"Checking poison training...")
  local details=hint(h,419,"")
  function G.refreshClassStatus()
   local summary,detail
   if G.poisonStatus then summary,detail=G.poisonStatus() end
   status:SetText(summary or "Poison detection not available yet.")
   details:SetText(detail or "")
  end
  h:HookScript("OnShow",G.refreshClassStatus)
  G.refreshClassStatus()
 end
 if druid then
  local h=pages.druid
  classHeader(h,"Druid","markSoon","Preview: Mark of the Wild has 30 seconds left.")
  heading(h,121,"BUFF REMINDERS")
  option(h,0,148,"Missing Mark of the Wild","markAlert")
  option(h,0,183,"Missing Thorns","thornsAlert")
  option(h,0,218,"Warn 30 seconds before either buff expires","druidSoon")
  hint(h,269,"Gift of the Wild counts. Click to cast outside combat.")
  hint(h,295,"X snoozes missing buff reminders for 5 minutes.")
 end
 if shaman then
  local h=pages.shammy
  classHeader(h,"Shaman","shieldSoon","Preview: your elemental shield has 30 seconds left.")
  heading(h,121,"SPELL REMINDERS")
  option(h,0,148,"Missing elemental shield","shieldAlert")
  option(h,0,183,"Missing main-hand imbue","imbueAlert")
  option(h,0,218,"Warn 30 seconds before either buff expires","shamSoon")
  hint(h,269,"Click a learned spell to cast outside combat. X snoozes for 5 minutes.")
 end
 if hunter then
  local h=pages.hunter
  classHeader(h,"Hunter","sample","Preview: your ammunition is running low.")
  heading(h,121,"AMMUNITION AND PET REMINDERS")
  option(h,0,148,"Missing Aspect","aspects",G.checkAspects)
  option(h,0,183,"Low ammunition","lowAmmo")
  step(h,226,"Ammo at or below",function() return d.ammoLimit end,function(n) d.ammoLimit=math.max(0,math.min(5000,d.ammoLimit+n)) end,10)
  option(h,0,273,"Pet unhappy","petUnhappy")
  option(h,0,308,"Pet content (not fully happy)","petContent")
  hint(h,359,"Click the food icon to feed outside combat. X snoozes for 5 minutes.")
 end
 selectPage(defaultPage)
end

end)
