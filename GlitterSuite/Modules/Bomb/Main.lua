local _, Suite = ...
Suite:RegisterFile("Bomb", function(...)
local GlitterCore = Suite.core
local addonName,G=...
local function init()
 Suite.character.modules.Bomb=Suite.character.modules.Bomb or {}
 local d=Suite.character.modules.Bomb
 d.hugs,d.showHugs=nil,nil
 for k,v in pairs({font=1,fontSize=12,theme=1,afkScreen=true,afkChat=true,afkOrbit=true,afkLights=true}) do
  if d[k]==nil then d[k]=v end
 end
 local panel=GlitterCore:CreatePage("GlitterBombOptions",660,608)
 panel:SetFrameStrata("DIALOG")
 panel:SetSize(660,608)
 panel:EnableMouse(true)
 G.skin.apply(d.theme)
 panel:Hide()
 local function toggle() GlitterCore:Toggle("GlitterBomb") end
 local function noop() end
 G.initAway(d)
 G.syncMouse=G.initMouse(d)
 G.syncExtras=G.initExtras(d)
 G.buildOptions(panel,d,false,noop,noop,noop,noop)
 GlitterCore:RegisterModule({id="GlitterBomb",name="Glitter Bomb",short="Bomb",version=GlitterCore:AddonVersion("GlitterBomb","1.6.0"),page=panel,db=d})
 SLASH_GLITTERBOMB1="/gb"
 SLASH_GLITTERBOMB2="/glitterbomb"
 SlashCmdList.GLITTERBOMB=toggle
end
G.initialize=init

end)
