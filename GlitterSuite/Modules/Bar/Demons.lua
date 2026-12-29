local _, Suite = ...
Suite:RegisterFile("Bar", function(...)
local GlitterCore = Suite.core
local _,G=...
local demons={
 {688,"Summon Imp","Spell_Shadow_SummonImp"},
 {697,"Summon Voidwalker","Spell_Shadow_SummonVoidWalker"},
 {712,"Summon Succubus","Spell_Shadow_SummonSuccubus"},
 {713,"Summon Incubus","Spell_Shadow_SummonSuccubus"},
 {691,"Summon Felhunter","Spell_Shadow_SummonFelHunter"},
}

-- The secure opener and its spell buttons can operate without changing
-- protected attributes or anchors from ordinary Lua during combat.
function G.demonPicker(tab,tip,hideTip)
 local menu=CreateFrame("Frame",nil,UIParent,"SecureHandlerBaseTemplate")
 menu:SetFrameStrata("DIALOG")
 menu:SetClampedToScreen(true)
 menu:EnableMouse(true)
 menu:Hide()
 G.skin.fill(menu,"base")
 local opener=CreateFrame("Button",nil,tab,"SecureHandlerClickTemplate")
 opener:SetAllPoints(tab)
 opener:RegisterForClicks("LeftButtonUp")
 SecureHandlerSetFrameRef(opener,"picker",menu)
 opener:SetAttribute("_onclick",[[
  local menu=self:GetFrameRef("picker")
  if menu:IsShown() then menu:Hide() else menu:Show() end
 ]])
 opener:SetScript("OnEnter",function() tip(tab) end)
 opener:SetScript("OnLeave",function() hideTip(tab) end)
 local empty=menu:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
 empty:SetPoint("CENTER")
 empty:SetText("No summons learned yet")
 G.skin.text(empty,"muted")
 local rows={}
 for i,entry in ipairs(demons) do
  local row=CreateFrame("Button",nil,menu,"SecureActionButtonTemplate")
  row:SetSize(216,30)
  G.skin.control(row,216,30)
  row:RegisterForClicks("LeftButtonDown","LeftButtonUp")
  row:SetAttribute("useOnKeyDown",false)
  row:SetAttribute("type1","spell")
  row.caption=row:CreateFontString(nil,"OVERLAY","GameFontHighlight")
  row.caption:SetPoint("LEFT",8,0)
  G.skin.text(row.caption,"text")
  SecureHandlerWrapScript(row,"OnClick",opener,[[if not down then return button, true end]],[[self:GetParent():Hide()]])
  rows[i]=row
 end
 local function rebuild()
  if InCombatLockdown() then return end
  local known=IsPlayerSpell or IsSpellKnown or (C_SpellBook and C_SpellBook.IsSpellInSpellBook)
  local n=0
  for i,entry in ipairs(demons) do
   local row,id=rows[i],entry[1]
   local learned=known and known(id)
   row:SetShown(not not learned)
   if learned then
    local name=C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)
    local icon=C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(id)
    if not name and GetSpellInfo then name=GetSpellInfo(id) end
    name=name or entry[2]
    row:SetAttribute("spell1",name)
    row.caption:SetText("|T"..(icon or ("Interface\\Icons\\"..entry[3]))..":19|t  "..name)
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT",6,-6-n*33)
    n=n+1
   end
  end
  empty:SetShown(n==0)
  menu:SetSize(228,9+33*math.max(n,1))
 end
 local bottom,enabled
 local function sync()
  if InCombatLockdown() then return end
  local d=Suite.character.modules.Bar
  local active=d.locked and d.showDemons
  if enabled~=active or bottom~=d.bottom then
   enabled,bottom=active,d.bottom
   menu:Hide()
   opener:SetShown(active)
   menu:ClearAllPoints()
   menu:SetPoint(bottom and "BOTTOM" or "TOP",tab,bottom and "TOP" or "BOTTOM",0,bottom and 5 or -5)
  end
 end
 menu:RegisterEvent("SPELLS_CHANGED")
 menu:RegisterEvent("PLAYER_REGEN_ENABLED")
 menu:SetScript("OnEvent",function() rebuild() sync() end)
 rebuild()
 sync()
 GlitterCore:TrackControllerFrame(menu,false,nil,function() menu:Hide() end)
 return sync
end

end)
