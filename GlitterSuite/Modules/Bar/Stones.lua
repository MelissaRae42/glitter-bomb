local _, Suite = ...
Suite:RegisterFile("Bar", function(...)
local GlitterCore = Suite.core
local _,G=...
local actions={}
local function update()
 if InCombatLockdown() then return end
 local d=Suite.character.modules.Bar
 for key,b in pairs(actions) do
  local enabled=d.locked and d[key]
  local item=enabled and G.stoneItem(key)
  local id=key=="showSS" and 693 or 6201
  local spell=C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)
  if not spell and GetSpellInfo then spell=GetSpellInfo(id) end
  spell=spell or (key=="showSS" and "Create Soulstone" or "Create Healthstone")
  local action=enabled and (item and "item" or "spell") or nil
  if b.action~=action or b.itemID~=item or b.spellName~=spell then
   b:SetAttribute("type1",action)
   b:SetAttribute("item1",item and ("item:"..item) or nil)
   b:SetAttribute("spell1",spell)
   b.action,b.itemID,b.spellName=action,item,spell
   b:SetShown(enabled)
  end
 end
end
function G.attachStones(tabs,tip,hideTip)
 for _,tab in ipairs(tabs) do
  if tab.key=="showSS" or tab.key=="showHP" then
   local b=CreateFrame("Button",nil,tab,"SecureActionButtonTemplate")
   b:SetAllPoints(tab)
   b:RegisterForClicks("LeftButtonDown","LeftButtonUp")
   b:SetAttribute("useOnKeyDown",false)
   if tab.key=="showSS" then
    RegisterAttributeDriver(b,"unit","[@target,help,nodead] target; player")
   else
    b:SetAttribute("unit","player")
   end
   b:SetScript("OnEnter",function(self) tip(self:GetParent()) end)
   b:SetScript("OnLeave",function(self) hideTip(self:GetParent()) end)
   actions[tab.key]=b
  end
 end
 local events=CreateFrame("Frame")
 events:RegisterEvent("BAG_UPDATE_DELAYED")
 events:RegisterEvent("PLAYER_REGEN_ENABLED")
 events:RegisterEvent("SPELLS_CHANGED")
 events:SetScript("OnEvent",update)
 update()
end
G.syncStones=update

end)
