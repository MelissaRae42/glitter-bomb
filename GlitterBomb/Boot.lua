local _, G = ...
local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
G.externalHealth = loaded("GlitterHealth")
G.externalHugs = loaded("GlitterHugs")
function G.enabled(key)
 return not GlitterBombDB or GlitterBombDB[key]~=false
end
