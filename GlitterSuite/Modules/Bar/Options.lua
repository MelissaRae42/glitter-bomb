local _, Suite = ...
Suite:RegisterFile("Bar", function(...)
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

function G.buildOptions(panel,d,warlock,refresh,position,relock,reset,arrange)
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
  if key=="general" then key="bar" end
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
  selectPage(key or "bar")
  GlitterCore:Open("GlitterBar")
 end
 -- The Suite owns the only outer window. This header is flat, with
 -- horizontal section buttons and no old standalone sidebar or borders.
 local side=CreateFrame("Frame",nil,panel)
 side:SetSize(660,92)
 side:SetPoint("TOPLEFT",0,0)
 GlitterCore:Label(side,"Glitter Bar",24,16,nil,nil,30)
 local sections={{"bar","Bar layout"}}
 if arrange then sections[#sections+1]={"placement","Placement"} end
 local classes={{"lock","Warlock"},{"hunter","Hunter"},{"shammy","Shaman"},{"druid","Druid"},{"rogue","Rogue"},{"pally","Paladin"},{"mage","Mage"},{"warrior","Warrior"},{"priest","Priest"}}
 for _,item in ipairs(classes) do
  if not disabled[item[1]] then sections[#sections+1]=item end
 end
 local tabWidth=148
 for i,item in ipairs(sections) do
  local key,title=item[1],item[2]
  nav[key]=GlitterCore:SectionTab(side,title,24+(i-1)*(tabWidth+7),tabWidth,function() selectPage(key) end)
  pages[key]=GlitterCore:CreateSettingsSection(panel,key=="lock")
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
    print("|cff"..GlitterCore:ThemeHex().."Glitter Bar|r  Change action buttons and layout locks after combat.")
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
 local bar=pages.bar
 label(bar,0,72,"LAYOUT",accent)
 option(bar,0,110,"Position at bottom (off = top)","bottom",position)
 option(bar,300,110,"Lock modules","locked",relock)
 button(bar,0,163,434,arrange and "Arrange modules" or "Suite appearance settings",function()
  if arrange then selectPage("placement") else GlitterCore:Open("general") end
 end)
 button(bar,0,220,190,"Reset layout",reset)
 option(bar,224,217,"Bar tooltips","tips")
 label(bar,0,256,"Unlock to drag modules, or use the Placement tab.",muted)

 if arrange then
  local page=pages.placement
  GlitterCore:Label(page,"Module placement",0,3,nil,nil,23)
  GlitterCore:Label(page,"Choose a region, order, and visibility for every module.",0,34,nil,nil,15)
  GlitterCore:Label(page,"Module",0,65)
  GlitterCore:Label(page,"Show",199,65)
  GlitterCore:Label(page,"Position",300,65)
  GlitterCore:Label(page,"Order",474,65)
  local rows,offset,perPage={},0,7
  local sides={{"left","Left",247},{"center","Center",315},{"right","Right",383}}
  for i=1,perPage do
   local row=CreateFrame("Frame",nil,page)
   row:SetSize(580,40)
   row:SetPoint("TOPLEFT",0,-(88+(i-1)*44))
   row.title=GlitterCore:Label(row,"",0,8)
   row.title:SetWidth(191)
   row.title:SetMaxLines(1)
   row.visible=GlitterCore:Checkbox(row,"",204,6,function() return row.entry and d[row.entry.key] end,
    function(v) if row.entry then arrange.visible(row.entry.key,v) end end,36,20)
   for _,side in ipairs(sides) do
    local group=side[1]
    row[group]=GlitterCore:Button(row,side[2],side[3],2,64,function()
     if row.entry then arrange.move(row.entry.key,group) end
    end,false,30)
   end
   row.up=GlitterCore:Button(row,"^",458,2,35,function() if row.entry then arrange.step(row.entry.key,-1) end end,false,30)
   row.down=GlitterCore:Button(row,"v",499,2,35,function() if row.entry then arrange.step(row.entry.key,1) end end,false,30)
   rows[#rows+1]=row
  end
  local back=GlitterCore:Button(page,"Previous",0,410,105,function() offset=offset-perPage arrange.redraw() end)
  local nextPage=GlitterCore:Button(page,"Next",425,410,109,function() offset=offset+perPage arrange.redraw() end)
  local count=GlitterCore:Label(page,"",230,418)
  local status=GlitterCore:Label(page,"",0,460)
  status:SetWidth(570)
  function arrange.redraw()
   local list=arrange.list()
   local last=math.max(0,math.floor((#list-1)/perPage)*perPage)
   offset=math.max(0,math.min(last,offset))
   local allowed=not InCombatLockdown()
   for i,row in ipairs(rows) do
    local n=offset+i
    local entry=list[n]
    row.entry=entry
    row:SetShown(entry~=nil)
    if entry then
     row.title:SetText(entry.layoutTitle..(entry.available and not entry.available() and " (inactive)" or ""))
     row.visible:SetChecked(not not d[entry.key])
     row.visible:SetEnabled(allowed)
     for _,side in ipairs(sides) do
      local group=side[1]
      row[group].paint(allowed,entry.group==group)
     end
     row.up.paint(allowed and n>1 and list[n-1].group==entry.group,false)
     row.down.paint(allowed and n<#list and list[n+1].group==entry.group,false)
    end
   end
   back.paint(offset>0,false)
   nextPage.paint(offset<last,false)
   count:SetText(("Page %d / %d"):format(math.floor(offset/perPage)+1,math.floor(last/perPage)+1))
   status:SetText(allowed and "Inactive Suite modules stay hidden. Settings stays on the far right." or "Placement changes are available after combat.")
  end
  page.glitterRows=rows
  page.glitterNext=nextPage
  page.glitterPrevious=back
  page:SetScript("OnShow",arrange.redraw)
  arrange.redraw()
 end

 if warlock then
  local lock=pages.lock
  label(lock,0,60,"DEMONS",accent)
  option(lock,0,82,"Summon demon","showDemons")
  label(lock,0,119,"Lock the bar to use the summon menu.",muted)
  rule(lock,0,146,434)
  label(lock,0,253,"SHOW ON BAR",accent)
  for i,row in ipairs({{"showShards","Soul Shards","shards"},{"showSS","Soulstone","soulstone"},{"showHP","Healthstone","healthstone"}}) do
   local y=270+(i-1)*25
   option(lock,0,y,row[2],row[1])
  end
  label(lock,0,346,"Each macro press permanently deletes up to one excess shard.",muted)
  step(lock,363,"Shard target",function() return d.max end,function(n) d.max=math.max(d.low+1,math.min(200,d.max+n)) end,1)
  step(lock,395,"Low at or below",function() return d.low end,function(n) d.low=math.max(0,math.min(d.max-1,d.low+n)) end,1)
  rule(lock,0,465,434)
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
 rule(bar,0,281,434)
 label(bar,0,298,"FEATURES",accent)
 local function subpage(key,name,owner,back)
  local page=GlitterCore:CreateSettingsSection(panel,false)
  page.glitterSectionOffset=14
  featurePages[key]=page
  owners[key]=pages[owner] and owner or owners[owner]
  label(page,0,17,name,accent,"GameFontNormalLarge")
  button(page,305,14,170,back,function() selectPage(owner) end)
  return page
 end
 local function featurePage(index,key,name)
  button(bar,(index-1)*222,330,212,name,function() selectPage(key) end)
  return subpage(key,name,"bar","Back to Glitter Bar")
 end
 if arrange then
  local suiteStats=featurePage(2,"suiteStats","Suite tools")
  label(suiteStats,0,74,"GLITTER HEALTH",accent)
  option(suiteStats,0,104,"Move","healthMove")
  option(suiteStats,145,104,"Exercise","healthExercise")
  option(suiteStats,300,104,"Explore","healthExplore")
  label(suiteStats,0,147,"Choose which daily ring stats to show. Hover for details.",muted)
  label(suiteStats,0,177,"Arrange each stat independently in Placement.",muted)
  rule(suiteStats,0,206,475)
  option(suiteStats,0,222,"Glitter Hugs","hugStats")
  label(suiteStats,0,262,"Today's account-wide hugs. Hover for details.",muted)
  option(suiteStats,0,296,"Glitter Notepad","notes")
  label(suiteStats,0,336,"Click the icon to open or close your notes.",muted)
  rule(suiteStats,0,370,475)
  label(suiteStats,0,391,"Tools only appear when their Suite module is active.",muted)
  button(suiteStats,0,430,434,"Arrange modules",function() selectPage("placement") end)
 end
 local utility=featurePage(1,"utility","Utility")
 label(utility,0,67,"Use Placement to choose where each feature appears.",muted)
 label(utility,0,109,"SHOW ON BAR",accent)
 option(utility,0,135,"Durability","gear")
 option(utility,152,135,"Gold","gold")
 option(utility,302,135,"FPS","fps")
 option(utility,0,171,"Clock","clock")
 option(utility,152,171,"Ping","ping")
 option(utility,302,171,"Friends online","friends")
 option(utility,0,207,"Guild online","guild")
 option(utility,152,207,"Bag slots","bags")
 option(utility,302,207,"Mail","mail")
 option(utility,0,243,"Experience","xp")
 option(utility,152,243,"Zone","zone")
 rule(utility,0,278,434)
 label(utility,0,295,"CLOCK",accent)
 option(utility,0,320,"Realm time","realmClock")
 option(utility,218,320,"24-hour clock","clock24")
 rule(utility,0,362,434)
 label(utility,0,382,"LATENCY",accent)
 cycle(utility,409,"Ping display",{{"Home"},{"World"},{"Both"}},1,1,d.pingMode,
  function(choice) d.pingMode=choice[1] end)
 label(utility,0,454,"H = Home     W = World     ms = milliseconds",muted)

 if priest then
  local h=pages.priest
  label(h,0,66,"SHOW ON BAR",accent)
  for i,item in ipairs({{"prFort","Fortitude"},{"prFire","Inner Fire"},{"prSpirit","Divine Spirit"},{"prShadow","Shadow Protection"}}) do
   local y=94+(i-1)*42
   option(h,0,y,item[2],item[1])
  end
  rule(h,0,270,434)
  rule(h,0,431,434)
  label(h,0,451,"Group prayers count toward your buffs.",muted)
 end
 if warrior then
  local h=pages.warrior
  label(h,0,66,"SHOW ON BAR",accent)
  option(h,0,94,"Rage","warRage")
  option(h,218,94,"Current stance","warStance")
  option(h,0,134,"Battle Shout","warShout")
  option(h,218,134,"Equipped weapons","warWeapons")
  rule(h,0,187,434)
  rule(h,0,448,434)
 end
 if mage then
  local h=pages.mage
  label(h,0,66,"SHOW ON BAR",accent)
  for i,item in ipairs({{"mageArmor","Mage armor"},{"mageInt","Arcane Intellect"},{"mageGem","Mana gem"}}) do
   local y=94+(i-1)*42
   option(h,0,y,item[2],item[1])
  end
  option(h,0,220,"Travel runes","mageRunes")
  rule(h,0,345,434)
  label(h,0,449,"Arcane Brilliance also counts as Intellect.",muted)
  label(h,0,477,"Any mana gem counts. Hover to see the gems in your bags.",muted)
 end
 if pally then
  local h=pages.pally
  label(h,0,66,"SHOW ON BAR",accent)
  for i,item in ipairs({{"pallyAura","Paladin aura"},{"pallyBless","Blessing"},{"pallySeal","Seal"},{"pallyFury","Righteous Fury"}}) do
   local y=94+(i-1)*42
   option(h,0,y,item[2],item[1])
  end
  rule(h,0,270,434)
  label(h,0,402,"A blessing from another Paladin also counts.",muted)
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
  rule(h,0,231,434)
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
  rule(h,0,205,434)
  rule(h,0,375,434)
 end
 if shaman then
  local h=pages.shammy
  label(h,0,66,"SHOW ON BAR",accent)
  option(h,0,91,"Elemental shield","showShield")
  option(h,218,91,"Weapon imbue","showImbue")
  option(h,0,127,"Active totems","showTotems")
  label(h,0,173,"Hover over Totems for individual names and timers.",muted)
  rule(h,0,205,434)
  rule(h,0,375,434)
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
   rule(h,0,198,434)
   rule(h,0,372,434)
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
   rule(pets,0,414,434)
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
 button(bar,0,380,202,"Replay setup",G.startTour)
 selectPage("bar")
end

end)
