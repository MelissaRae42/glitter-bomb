local _, Suite = ...
Suite:RegisterFile("Notepad", function(...)
local GlitterCore = Suite.core
local _, G = ...
-- Background, primary text and accent colors.
G.themes = Suite.themes
G.fonts={
 {"Friz Quadrata","Fonts\\FRIZQT__.TTF"},
 {"Arial Narrow","Fonts\\ARIALN.TTF"},
 {"Morpheus","Fonts\\MORPHEUS.TTF"},
 {"Skurri","Fonts\\skurri.ttf"},
}


end)
