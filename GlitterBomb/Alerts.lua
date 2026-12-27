local addonName,G=...
local types={
 prFortSoon={"Fortitude fading","Spell_Holy_WordFortitude"},
 prFireSoon={"Inner Fire fading","Spell_Holy_InnerFire"},
 prSpiritSoon={"Divine Spirit fading","Spell_Holy_DivineSpirit"},
 prShadowSoon={"Shadow Protection fading","Spell_Shadow_AntiShadow"},
 prLow={"Low Inner Fire charges","Spell_Holy_InnerFire"},
 warSoon={"Battle Shout fading","Ability_Warrior_BattleShout"},
 warHigh={"High rage","Ability_Racial_BloodRage"},
 warShield={"Missing shield","INV_Shield_06"},
 mageArmorSoon={"Armor fading","Spell_Frost_FrostArmor02"},
 mageIntSoon={"Intellect fading","Spell_Holy_MagicalSentry"},
 mageRunetele={"Low teleport runes","INV_Misc_Rune_01"},
 mageRuneportal={"Low portal runes","INV_Misc_Rune_01"},
 pallySoon={"Blessing fading","Spell_Holy_FistOfJustice"},
 poisonSoon={"Poison fading","Ability_Poisons"},
 poisonLow={"Low poison supply","INV_Potion_19"},
 markSoon={"Mark fading","Spell_Nature_Regeneration"},
 thornsSoon={"Thorns fading","Spell_Nature_Thorns"},
 shieldSoon={"Shield fading","Spell_Nature_LightningShield"},
 imbueSoon={"Weapon imbue fading","Spell_Nature_Cyclone"},
 sample={"Glitter Bomb","INV_Misc_Gem_Amethyst_02"},
 low={"Low Soul Shards","INV_Misc_Gem_Amethyst_02"},
 empty={"Out of Soul Shards","INV_Misc_Gem_Amethyst_02"},
 ss={"Missing Soulstone","Spell_Shadow_SoulGem"},
 soon={"Soulstone expiring","Spell_Shadow_SoulGem"},
 hp={"Missing Healthstone","INV_Stone_04"},
 ring={"Activity goal reached","Ability_Rogue_Sprint"},
 hug={"Hug milestone","INV_ValentinesCandy"},
}
local choices={}
local queue={}
local card,mover,armor,breath,aspects,ammoCard,mealCard
local function anchor(f)
 local d=GlitterBombDB
 f:ClearAllPoints()
 local offset=(f.row or 0)*((d.alertY or 1)<.5 and 92 or -92)
 if d.alertX and d.alertY then
  f:SetPoint("CENTER",UIParent,"BOTTOMLEFT",d.alertX*UIParent:GetWidth(),d.alertY*UIParent:GetHeight()+offset)
 else
  f:SetPoint("TOP",UIParent,"TOP",0,-88+offset)
 end
end
local function stack()
 if InCombatLockdown() then return end
 local row=1
 local function place(f)
  if f and f:IsShown() then
   f.row=row
   anchor(f)
   row=row+1
  end
 end
 place(choices.prFort)
 place(choices.prFire)
 place(choices.prSpirit)
 place(choices.prShadow)
 place(choices.warShout)
 place(choices.mageArmor)
 place(choices.mageInt)
 place(choices.mageGem)
 place(choices.pallyAura)
 place(choices.pallyBless)
 place(choices.pallySeal)
 place(choices.pallyFury)
 place(choices.poison)
 place(aspects)
 place(choices.mark)
 place(choices.thorns)
 place(choices.shield)
 place(choices.imbue)
 place(mealCard)
 place(ammoCard)
 if armor and armor:IsShown() then
  armor.row=row
  anchor(armor)
  row=row+1
 end
 if breath and breath:IsShown() then
  breath.row=row
  anchor(breath)
 end
end
local function build(parent)
 local f=CreateFrame("Frame",nil,parent or UIParent)
 f:SetFrameStrata("TOOLTIP")
 f:SetSize(446,84)
 f:SetClampedToScreen(true)
 anchor(f)
 f:EnableMouse(false)
 f.icon=f:CreateTexture(nil,"ARTWORK")
 f.icon:SetSize(44,44)
 f.icon:SetPoint("LEFT",18,0)
 f.icon:SetTexCoord(.07,.93,.07,.93)
 f.glints={}
 for i,p in ipairs({{19,18,19},{-17,-17,14},{23,-7,11}}) do
  local star=f:CreateTexture(nil,"OVERLAY")
  star:SetTexture("Interface\\AddOns\\"..addonName.."\\Art\\Sparkle")
  star:SetBlendMode("ADD")
  star:SetSize(p[3],p[3])
  star:SetPoint("CENTER",f.icon,"CENTER",p[1],p[2])
  f.glints[i]=star
 end
 f.title=f:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
 f.title:SetPoint("TOPLEFT",79,-14)
 f.body=f:CreateFontString(nil,"OVERLAY","GameFontHighlight")
 f.body:SetPoint("TOPLEFT",79,-36)
 f.body:SetWidth(352)
 f.body:SetJustifyH("LEFT")
 f.timer=f:CreateTexture(nil,"ARTWORK")
 f.timer:SetPoint("BOTTOMLEFT",79,9)
 f.timer:SetHeight(2)
 G.skin.alert(f)
 f:Hide()
 return f
end
local function advance()
 local notice=table.remove(queue,1)
 if not notice then card:Hide() card.key=nil return end
 local spec=types[notice.key]
 anchor(card)
 card.key=notice.key
 card.preview=notice.preview
 card.icon:SetTexture("Interface\\Icons\\"..spec[2])
 card.title:SetText((notice.preview and "Preview   •   " or "")..spec[1])
 card.body:SetText(notice.text)
 card:SetAlpha(0)
 card:Show()
 local elapsed=0
 card:SetScript("OnUpdate",function(self,dt)
  elapsed=elapsed+dt
  if elapsed>=5 then advance() return end
  self:SetAlpha(math.min(1,elapsed/.22,(5-elapsed)/.5))
  for i,star in ipairs(self.glints) do
   star:SetAlpha(.55+.45*math.sin(5*elapsed+i*2))
  end
  self.timer:SetWidth(math.max(1,354*(1-elapsed/5)))
 end)
end
function G.dismiss(key)
 for i=#queue,1,-1 do
  if not key or queue[i].key==key then table.remove(queue,i) end
 end
 if card and (not key or card.key==key) and (not key or not card.preview) then advance() end
end
function G.alert(key,text,preview)
 if not preview and not GlitterBombDB.alerts then return end
 if not card then card=build() end
 local notice={key=key,text=text,preview=preview}
 if preview then table.insert(queue,1,notice) advance() return end
 for i,old in ipairs(queue) do
  if old.key==key then queue[i]=notice return end
 end
 table.insert(queue,notice)
 if not card:IsShown() then advance() end
end

function G.resetAlerts()
 GlitterBombDB.alertX,GlitterBombDB.alertY=nil,nil
 if card then anchor(card) end
 stack()
 G.alert("sample","Notification position restored.",true)
end

function G.moveAlerts(panel)
 if not mover then
  mover=build()
  mover:SetMovable(true)
  mover:EnableMouse(true)
  mover:RegisterForDrag("LeftButton")
  mover:SetScript("OnDragStart",function(self) self:StartMoving() end)
  local function finish(self,save)
   self:StopMovingOrSizing()
   if save then
    local x,y=self:GetCenter()
    GlitterBombDB.alertX=(x-UIParent:GetLeft())/UIParent:GetWidth()
    GlitterBombDB.alertY=(y-UIParent:GetBottom())/UIParent:GetHeight()
   end
   self:Hide()
   if card then anchor(card) end
   stack()
   panel:Show()
   if save then G.alert("sample","Your alerts will appear here.",true) end
  end
  mover:SetScript("OnDragStop",function(self) finish(self,true) end)
  mover:SetScript("OnMouseUp",function(self,button)
   if button=="RightButton" then finish(self,false) end
  end)
  mover.title:SetText("Move notifications")
  mover.body:SetText("Drag this card and release to save. Right-click to cancel.")
  mover.icon:SetTexture("Interface\\Icons\\INV_Misc_Gem_Amethyst_02")
  mover.timer:SetWidth(354)
 end
 anchor(mover)
 panel:Hide()
 mover:Show()
end

-- Keep the secure spell button separate from the rotating five-second alerts.
local ranks={11735,11734,11733,1086,706}
local function armorRank()
 local known=IsPlayerSpell or IsSpellKnown or (C_SpellBook and C_SpellBook.IsSpellInSpellBook)
 if known then
  for _,id in ipairs(ranks) do if known(id) then return id end end
 end
end
local function armored()
 for i=1,40 do
  local id
  if C_UnitAuras and C_UnitAuras.GetBuffDataByIndex then
   local buff=C_UnitAuras.GetBuffDataByIndex("player",i)
   if not buff then return false end
   id=buff.spellId
  elseif UnitBuff then
   id=select(10,UnitBuff("player",i))
   if not id then return false end
  else return true end
  for _,rank in ipairs(ranks) do if rank==id then return true end end
 end
 return false
end

local function persistentCard(onClose)
  local holder=CreateFrame("Frame",nil,UIParent,"SecureHandlerStateTemplate")
  holder:SetAllPoints(UIParent)
  RegisterStateDriver(holder,"visibility","[combat] hide; show")
  local f=build(holder)
  -- Keep clickable reminders behind the setup and settings dialog.
  f:SetFrameStrata("HIGH")
  f.timer:Hide()
  local close=CreateFrame("Button",nil,f)
  close:SetPoint("TOPRIGHT",-9,-9)
  close:SetSize(28,26)
  G.skin.button(close,28)
  close:SetText("X")
  close:SetScript("OnClick",function()
   if not InCombatLockdown() then onClose() end
  end)
  return f
end

function G.poisonCard(missing,openBags)
 if InCombatLockdown() then return end
 local f=choices.poison
 if not missing or (f and GetTime()<f.snooze) then
  if f and f:IsShown() then f:Hide() stack() end
  return
 end
 if not f then
  f=persistentCard(function()
   f.snooze=GetTime()+300
   f:Hide()
   stack()
  end)
  choices.poison=f
  f.snooze=0
  f.icon:SetTexture("Interface\\Icons\\Ability_Poisons")
  local open=CreateFrame("Button",nil,f)
  open:SetAllPoints(f.icon)
  open:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
  open:SetScript("OnClick",openBags)
  f.body:SetText("Click the vial to open your bags.\nX snoozes for 5 minutes.")
  f:Hide()
 end
 f.title:SetText("Missing poison   "..missing)
 if not f:IsShown() then f:Show() stack() end
end

local function spellCard(title,onClose)
  local f=persistentCard(onClose)
  f.title:SetText("Missing "..title)
  f.body:SetText("Click the icon to cast "..title..".\nClick X to snooze for 5 minutes.")
  local cast=CreateFrame("Button",nil,f,"SecureActionButtonTemplate")
  cast:SetSize(44,44)
  cast:SetPoint("LEFT",18,0)
  cast:RegisterForClicks("LeftButtonDown","LeftButtonUp")
  cast:SetAttribute("useOnKeyDown",false)
  cast:SetAttribute("unit","player")
  cast:SetAttribute("type1","spell")
  cast:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
  f.cast=cast
  return f
end

local function display(f,rank,fallback)
 if not rank then
  if f and f:IsShown() then f:Hide() stack() end
  return
 end
 if f.rank~=rank or not f.hasTexture then
  local texture=C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(rank)
  if not texture and GetSpellTexture then texture=GetSpellTexture(rank) end
  if not texture and GetSpellInfo then texture=select(3,GetSpellInfo(rank)) end
  f.hasTexture=texture~=nil
  f.icon:SetTexture(texture or "Interface\\Icons\\"..fallback)
  f.cast:SetAttribute("spell1",rank)
  f.rank=rank
 end
 if not f:IsShown() then f:Show() stack() end
end

function G.initSpellAlerts(d)
 local events=CreateFrame("Frame")
 local armorUntil,breathUntil,drySince=0,0,nil
 function G.checkArmor()
  if InCombatLockdown() then return end
  local rank=d.armor and d.alerts and armorRank()
  if not rank or UnitIsDeadOrGhost("player") or armored() or GetTime()<armorUntil then
   display(armor,nil)
   return
  end
  if not armor then
   armor=spellCard("Demon Armor",function()
    armorUntil=GetTime()+300
    display(armor,nil)
    C_Timer.After(300,G.checkArmor)
   end)
  end
  display(armor,rank,"Spell_Shadow_RagingScream")
 end
 function G.checkBreath()
  if InCombatLockdown() then return end
  if not d.breath or not d.alerts or not IsSwimming then
   drySince=nil
   display(breath,nil)
   return
  end
  local now=GetTime()
  local wet=IsSwimming()
  -- Keep an existing reminder steady through brief jumps out of the water.
  if wet then drySince=nil
  elseif breath and breath:IsShown() then drySince=drySince or now
  else return end
  local known=IsPlayerSpell or IsSpellKnown or (C_SpellBook and C_SpellBook.IsSpellInSpellBook)
  if (drySince and now-drySince>=5) or now<breathUntil or not known or not known(5697)
    or UnitIsDeadOrGhost("player") or G.hasBreath() then
   display(breath,nil)
   return
  end
  if not breath then
   breath=spellCard("Unending Breath",function()
    breathUntil=GetTime()+300
    display(breath,nil)
    C_Timer.After(300,G.checkBreath)
   end)
  end
  display(breath,5697,"Spell_Shadow_DemonBreath")
 end
 local function update()
  G.checkArmor()
  G.checkBreath()
 end
 for _,event in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","SPELLS_CHANGED","PLAYER_DEAD","PLAYER_ALIVE","PLAYER_UNGHOST","UNIT_AURA"}) do
  events:RegisterEvent(event)
 end
 events:SetScript("OnEvent",function(_,event,unit)
  if event=="UNIT_AURA" and unit~="player" then return end
  if event=="PLAYER_REGEN_ENABLED" then stack() end
  update()
 end)
 C_Timer.NewTicker(300,update)
 C_Timer.NewTicker(1,G.checkBreath)
 update()
end

-- Forever spell IDs, grouped by Aspect with highest rank first.
local aspectRanks={
 {13163},{25296,14322,14321,14320,14319,14318,13165},{5118},
 {1299447,1299446,1299445,13161},{13159},{20190,20043},{469145},{415423},
}
local aspectIDs={}
for _,group in ipairs(aspectRanks) do
 for _,id in ipairs(group) do aspectIDs[id]=true end
end
local function hasAspect()
 for i=1,40 do
  local id
  if C_UnitAuras and C_UnitAuras.GetBuffDataByIndex then
   local aura=C_UnitAuras.GetBuffDataByIndex("player",i)
   if not aura then return false end
   id=aura.spellId
  elseif UnitBuff then
   local name=UnitBuff("player",i)
   if not name then return false end
   id=select(10,UnitBuff("player",i))
  else return true end
  if aspectIDs[id] then return true end
 end
 return false
end

local function choiceButton(parent,index,d)
 local b=CreateFrame("Button",nil,parent,"SecureActionButtonTemplate")
 b:SetSize(36,36)
 b:SetPoint("TOPLEFT",79+(index-1)*43,-34)
 b:RegisterForClicks("LeftButtonDown","LeftButtonUp")
 b:SetAttribute("useOnKeyDown",false)
 b:SetAttribute("type1","spell")
 if parent~=choices.imbue then b:SetAttribute("unit","player") end
 b.icon=b:CreateTexture(nil,"ARTWORK")
 b.icon:SetAllPoints()
 b.icon:SetTexCoord(.07,.93,.07,.93)
 b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
 b:SetScript("OnEnter",function(self)
  if not d.tips then return end
  GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
  GameTooltip:SetSpellByID(self.id)
  GameTooltip:Show()
 end)
 local function leave(self)
  if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
 end
 b:SetScript("OnLeave",leave)
 b:SetScript("OnHide",leave)
 return b
end

local function showChoices(parent,buttons,learned,d)
  for i,id in ipairs(learned) do
   local b=buttons[i] or choiceButton(parent,i,d)
   buttons[i]=b
   if b.id~=id or not b.texture then
    b.id=id
    b.texture=C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(id)
     or GetSpellTexture and GetSpellTexture(id) or GetSpellInfo and select(3,GetSpellInfo(id))
    b.icon:SetTexture(b.texture or "Interface\\Icons\\INV_Misc_QuestionMark")
    b:SetAttribute("spell1",id)
   end
   b:Show()
  end
  for i=#learned+1,#buttons do buttons[i]:Hide() end
end

function G.buffChoice(key,title,icon,spells,active,d)
 if InCombatLockdown() then return end
 local f=choices[key]
 if not active or #spells==0 or (f and GetTime()<f.snooze) then
  if f and f:IsShown() then f:Hide() stack() end
  return
 end
 if not f then
  f=persistentCard(function()
   f.snooze=GetTime()+300
   f:Hide()
   stack()
  end)
  choices[key]=f
  f.snooze=0
  f.buttons={}
  f.icon:SetTexture("Interface\\Icons\\"..icon)
  f.title:SetText(title)
  f.body:Hide()
 end
 showChoices(f,f.buttons,spells,d)
 if not f:IsShown() then f:Show() stack() end
end

function G.initAspects(d)
 local events=CreateFrame("Frame")
 local buttons,learned={},{}
 local untilTime=0
 local function learn()
  learned={}
  local known=IsPlayerSpell or IsSpellKnown or (C_SpellBook and C_SpellBook.IsSpellInSpellBook)
  if not known then return end
  for _,group in ipairs(aspectRanks) do
   for _,id in ipairs(group) do
    if known(id) then learned[#learned+1]=id break end
   end
  end
 end
 function G.checkAspects()
  if InCombatLockdown() then return end
  if not d.alerts or not d.aspects or #learned==0 or GetTime()<untilTime or UnitIsDeadOrGhost("player") or hasAspect() then
   if aspects and aspects:IsShown() then aspects:Hide() stack() end
   return
  end
  if not aspects then
   aspects=persistentCard(function()
    untilTime=GetTime()+300
    aspects:Hide() stack()
    C_Timer.After(300,G.checkAspects)
   end)
   aspects.row=1
   aspects.icon:SetTexture("Interface\\Icons\\ClassIcon_Hunter")
   aspects.title:SetText("Choose an Aspect")
   aspects.body:Hide()
  end
  showChoices(aspects,buttons,learned,d)
  if not aspects:IsShown() then aspects:Show() stack() end
 end
 for _,event in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","SPELLS_CHANGED","PLAYER_DEAD","PLAYER_ALIVE","PLAYER_UNGHOST","UNIT_AURA"}) do
  events:RegisterEvent(event)
 end
 events:SetScript("OnEvent",function(_,event,unit)
  if event=="UNIT_AURA" and unit~="player" then return end
  if event~="UNIT_AURA" then learn() end
  G.checkAspects()
  if event=="PLAYER_REGEN_ENABLED" then stack() end
 end)
 learn()
 C_Timer.NewTicker(300,G.checkAspects)
 G.checkAspects()
end

local ammoUntil,mealUntil=0,0
local function snoozeHunter(f)
 if f==mealCard then mealUntil=GetTime()+300 else ammoUntil=GetTime()+300 end
 f:Hide()
 stack()
end
function G.hunterAlerts(d,count,art,name,mood,meal,macro,reason,id)
 if InCombatLockdown() then return end
 local enabled=d.alerts and not UnitIsDeadOrGhost("player")
 local now=GetTime()
 local low=enabled and d.lowAmmo and count and count<=d.ammoLimit and now>=ammoUntil
 local hungry=enabled and name and now>=mealUntil and
  ((mood==1 and d.petUnhappy) or (mood==2 and d.petContent))
 local changed=false
 if low then
  if not ammoCard then ammoCard=persistentCard(function() snoozeHunter(ammoCard) end) end
  ammoCard.icon:SetTexture(art or "Interface\\Icons\\INV_Ammo_Arrow_01")
  ammoCard.title:SetText(count==0 and "Out of ammunition" or "Low Ammo")
  ammoCard.body:SetText((count==0 and "No ammunition left or equipped." or count.." shots left. Time to restock!").."\nClick X to snooze for 5 minutes.")
  if not ammoCard:IsShown() then ammoCard:Show() changed=true end
 elseif ammoCard and ammoCard:IsShown() then ammoCard:Hide() changed=true end
 if hungry then
  if not mealCard then
   mealCard=persistentCard(function() snoozeHunter(mealCard) end)
   local b=CreateFrame("Button",nil,mealCard,"SecureActionButtonTemplate")
   b:SetSize(44,44)
   b:SetPoint("LEFT",18,0)
   b:RegisterForClicks("LeftButtonDown","LeftButtonUp")
   b:SetAttribute("useOnKeyDown",false)
   b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
   mealCard.cast=b
  end
  mealCard.title:SetText(name..(mood==1 and " is Unhappy" or " is Content"))
  mealCard.body:SetText(macro and ("Click the icon to feed "..meal..".") or reason or "No suitable food.")
  local b=mealCard.cast
  if b.mealMacro~=macro or not mealCard.ready then
   b:SetAttribute("type1",macro and "macro" or nil)
   b:SetAttribute("macrotext1",macro)
   b:SetShown(macro~=nil)
   b.mealMacro=macro
   mealCard.ready=true
   local icon=C_Item and C_Item.GetItemIconByID or GetItemIcon
   mealCard.icon:SetTexture(id and icon and icon(id) or "Interface\\Icons\\Ability_Hunter_BeastTraining")
  end
  if not mealCard:IsShown() then mealCard:Show() changed=true end
 elseif mealCard and mealCard:IsShown() then mealCard:Hide() changed=true end
 if changed then stack() end
end
