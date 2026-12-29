local _,Suite=...
local core=Suite.core
-- One shared catalog, also used by modules when their factories are activated.
Suite.themes={
 {"Pink Glitter",{.045,.015,.06},{1,.83,.94},{.96,.15,.51}},
 {"Fel Fire",{.025,.08,.04},{.81,1,.83},{.46,1,.22}},
 {"Void Bloom",{.095,.04,.18},{.94,.84,1},{.78,.53,1}},
 {"Frost",{.02,.085,.16},{.87,.96,1},{.33,.87,1}},
 {"Cosmic Orange",{.14,.045,.025},{1,.9,.78},{1,.53,.16}},
 {"Moonlight",{.06,.065,.085},{.92,.94,1},{.77,.81,.9}},
}
-- Never reorder the first six entries: saved profiles store numeric IDs.
-- Additional palettes are append-only for the same reason.
local function rgb(hex)
 return {math.floor(hex/65536)/255,math.floor(hex/256)%256/255,hex%256/255}
end
local function add(name,group,description,primary,background,flag)
 local accent,tint=rgb(primary),rgb(background)
 local base,ink={},{}
 for i=1,3 do
    base[i]=.025+tint[i]*.10
    ink[i]=.82+accent[i]*.18
 end
 local colors={}
 for _,hex in ipairs(flag or {primary}) do colors[#colors+1]=rgb(hex) end
 Suite.themes[#Suite.themes+1]={name,base,ink,accent,group=group,description=description,colors=colors}
end
local signatureDescriptions={"Hot pink, bubblegum pink and blush","Vivid fel green","Deep violet","Icy cyan","Bright orange","Cool silver"}
for i,theme in ipairs(Suite.themes) do
 theme.group="Signature"
 theme.description=signatureDescriptions[i]
 theme.colors={theme[4]}
end
-- Pink Glitter is deliberately three shades of pink instead of the generic
-- lighter/darker derivation. The first shade matches the control panel accent.
Suite.themes[1].colors={Suite.themes[1][4],rgb(0xFF70B4),rgb(0xFFC2E0)}
-- Class-color palettes. The Shaman blue is lifted a little for contrast
-- against dark UI surfaces; its swatch retains the original class blue.
add("Warrior", "Class Colors", "Warm bronze", 0xC79C6E, 0x79502D)
add("Paladin", "Class Colors", "Rosy pink", 0xF58CBA, 0xA52D69)
add("Hunter", "Class Colors", "Leaf green", 0xABD473, 0x42762C)
add("Rogue", "Class Colors", "Golden yellow", 0xFFF569, 0xA68F27)
add("Priest", "Class Colors", "Pearl white", 0xFFFFFF, 0x7C8296)
add("Shaman", "Class Colors", "Storm blue", 0x58A7FF, 0x0070DE, {0x0070DE,0x58A7FF})
add("Mage", "Class Colors", "Icy blue", 0x69CCF0, 0x236B94)
add("Warlock", "Class Colors", "Arcane lavender", 0x9482C9, 0x5A338D)
add("Druid", "Class Colors", "Wild orange", 0xFF7D0A, 0xA63D0A)

-- Pride flag palettes: a readable accent plus a distinct dark tinted surface.
-- The full stripe colors appear in the chooser and control-panel header.
add("Prism Party", "Pride", "Rainbow pride", 0xFF85C4, 0x753B9B, {0xE40303,0xFF8C00,0xFFED00,0x008026,0x004DFF,0x750787})
add("Everyone Sparkles", "Pride", "Progress pride", 0xFFC1E0, 0x4E3A80, {0xE40303,0xFF8C00,0xFFED00,0x008026,0x004DFF,0x750787,0x613915,0x000000,0x5BCEFA,0xF5A9B8,0xFFFFFF})
add("Cotton Candy Sky", "Pride", "Transgender", 0xF5A9D0, 0x5BCEFA, {0x5BCEFA,0xF5A9B8,0xFFFFFF,0xF5A9B8,0x5BCEFA})
add("Peachy Sunset", "Pride", "Lesbian", 0xFF9A83, 0xA30262, {0xD62900,0xFF9B55,0xFFFFFF,0xD462A6,0xA50062})
add("Minty Moonlight", "Pride", "Gay men", 0x71E4C6, 0x3D1A78, {0x078D70,0x26CEAA,0x98E8C1,0xFFFFFF,0x7BADE2,0x5049CC,0x3D1A78})
add("Berry Crush", "Pride", "Bisexual", 0xF477BE, 0x0038A8, {0xD60270,0x9B4F96,0x0038A8})
add("Sunshine Pop", "Pride", "Pansexual", 0xFFDA64, 0x21B1FF, {0xFF218C,0xFFD800,0x21B1FF})
add("Moonbeam Mischief", "Pride", "Nonbinary", 0xFFF17A, 0x9C59D1, {0xFFF430,0xFFFFFF,0x9C59D1,0x292929})
add("Lavender Night", "Pride", "Asexual", 0xC99FEF, 0x800080, {0x000000,0xA3A3A3,0xFFFFFF,0x800080})
add("Clover Kisses", "Pride", "Aromantic", 0xA8E786, 0x3DA542, {0x3DA542,0xA7D379,0xFFFFFF,0xA9A9A9,0x000000})
add("Mood Magic", "Pride", "Genderfluid", 0xFFA5D4, 0x333EAE, {0xFF75A2,0xFFFFFF,0xBE18D6,0x000000,0x333EBD})
add("Lavender Clover", "Pride", "Genderqueer", 0xC9AFEA, 0x4A8123, {0xB57EDC,0xFFFFFF,0x4A8123})
add("Golden Halo", "Pride", "Intersex", 0xFCE66D, 0x7902AA, {0xFFD800,0x7902AA,0xFFD800})
add("Mint Cloud", "Pride", "Agender", 0xB8F2A8, 0x797C81, {0x000000,0xB9B9B9,0xFFFFFF,0xB8F483,0xFFFFFF,0xB9B9B9,0x000000})
add("Starlit Heart", "Pride", "Demisexual", 0xD6B3FF, 0x6E0070, {0x000000,0xFFFFFF,0x6E0070,0xD3D3D3})

-- Shared effect and metric palettes are derived once per theme. Dark flag
-- stripes receive enough luminance to remain visible in tiny moving effects.
local function blend(a,b,k)
 return {a[1]+(b[1]-a[1])*k,a[2]+(b[2]-a[2])*k,a[3]+(b[3]-a[3])*k}
end
local function visible(c)
 local peak=math.max(c[1],c[2],c[3])
 if peak<.62 then return blend(c,{1,1,1},(.62-peak)/(1-peak)) end
 if c[1]+c[2]+c[3]<.85 then return blend(c,{1,1,1},.18) end
 return {c[1],c[2],c[3]}
end
for _,theme in ipairs(Suite.themes) do
 local primary=theme[4]
 local light=blend(primary,{1,1,1},.45)
 if primary[1]+primary[2]+primary[3]>2.85 then light=blend(primary,{.12,.12,.16},.14) end
 local deep=blend(primary,{.12,.12,.16},.30)
 local colors,seen={},{}
 local explicitPalette=theme.group=="Pride" or theme==Suite.themes[1]
 if explicitPalette then
    for _,c in ipairs(theme.colors) do
        local key=table.concat(c,",")
        if not seen[key] then colors[#colors+1]=visible(c) seen[key]=true end
    end
 end
 if #colors<2 then colors={primary,light,deep} end
 theme.effectColors=colors
 if #colors>=3 and explicitPalette then
    theme.ringColors={colors[1],colors[1+math.ceil((#colors-1)/2)],colors[#colors]}
 elseif #colors==2 then theme.ringColors={colors[1],colors[2],light}
 else theme.ringColors={primary,light,deep} end
end

Suite.fonts={
 {"Arial Narrow","Fonts\\ARIALN.TTF"},
 {"Friz Quadrata","Fonts\\FRIZQT__.TTF"},
 {"Morpheus","Fonts\\MORPHEUS.TTF"},
 {"Skurri","Fonts\\skurri.ttf"},
}
local folder="Interface\\AddOns\\GlitterBombFonts\\"
local function clampSize(n) return math.max(9,math.min(20,math.floor(tonumber(n) or 14))) end
local function normalize(a)
 a=type(a)=="table" and a or {}
 local r={enabled=a.enabled==true,theme=Suite.themes[a.theme] and a.theme or 1,
    fontSize=clampSize(a.fontSize),fontPath=type(a.fontPath)=="string" and a.fontPath~="" and a.fontPath or Suite.fonts[2][2],
    fontName=type(a.fontName)=="string" and a.fontName or Suite.fonts[2][1],customFonts={}}
 for _,file in ipairs(type(a.customFonts)=="table" and a.customFonts or {}) do
    if type(file)=="string" and not file:find("..",1,true) and file:lower():match("^[^/\\:|]+%.ttf$") then
        r.customFonts[#r.customFonts+1]=file
    end
 end
 return r
end
function Suite:InitializeAppearance(fresh)
 local c=self.character
 if type(c.appearance)~="table" then
    -- Seed one Suite theme from legacy preferences; retain legacy font
    -- choices until the player explicitly adopts shared fonts.
    local d=c.modules.Bar
    if not (d.theme or d.fontPath or d.fontSize) then d=c.modules.Notepad end
    if not (d.theme or d.fontPath or d.fontSize) then d=c.modules.Bomb end
    if not (d.theme or d.fontPath or d.fontSize) then d=c.modules.Notifications end
    local legacyOrder={Suite.fonts[2],Suite.fonts[1],Suite.fonts[3],Suite.fonts[4]}
    local known=legacyOrder[d.font]
    local path=d.fontPath or (known and known[2])
    local name=d.fontName
    if not name and path then
        for _,font in ipairs(Suite.fonts) do if font[2]==path then name=font[1] break end end
        name=name or path:match("[^/\\]+$") or path
    end
    c.appearance=normalize({enabled=fresh and not c.profileSeeded,theme=d.theme,fontSize=d.fontSize,
        fontPath=path,fontName=name})
 end
 c.appearance=normalize(c.appearance)
 self.appearance=c.appearance
 self.appearanceDraft=normalize(self.appearance)
 -- Theme is authoritative even when an upgraded character has not yet
 -- opted in to shared fonts. Cached module theme fields are derived only.
 for _,id in ipairs({"Bar","Bomb","Notepad","Notifications"}) do
    c.modules[id].theme=self.appearance.theme
 end
 if self.appearance.enabled then
    for _,id in ipairs({"Bar","Bomb","Notepad","Notifications"}) do
        local d=c.modules[id]
        d.fontPath=self.appearance.fontPath
        d.fontName=self.appearance.fontName
        d.fontSize=self.appearance.fontSize
    end
 else
    local legacyOrder={Suite.fonts[2],Suite.fonts[1],Suite.fonts[3],Suite.fonts[4]}
    for _,id in ipairs({"Bar","Notepad"}) do
        local d=c.modules[id]
        local font=legacyOrder[d.font] or legacyOrder[1]
        if not d.fontPath then d.fontPath=font[2] end
        if not d.fontName then
            for _,f in ipairs(Suite.fonts) do if f[2]==d.fontPath then d.fontName=f[1] break end end
            d.fontName=d.fontName or d.fontPath:match("[^/\\]+$") or d.fontPath
        end
    end
 end
end
function Suite:AppearancePending()
 local a,b=self.appearance,self.appearanceDraft
 return a.enabled~=b.enabled or a.theme~=b.theme or a.fontPath~=b.fontPath or
    a.fontSize~=b.fontSize or a.fontName~=b.fontName or #a.customFonts~=#b.customFonts
end
function Suite:ResetAppearance() self.appearanceDraft=normalize(self.appearance) end
function Suite:CommitAppearance() self.character.appearance=normalize(self.appearanceDraft) end
function Suite:EditAppearance(key,value)
 if key=="theme" and not Suite.themes[value] then return false end
 local a=self.appearanceDraft
 a.enabled=true
 a[key]=value
 if key=="fontSize" then a.fontSize=clampSize(value) end
 self.core:RefreshManager()
end
function Suite:FontCatalog()
 local list,seen={},{}
 local function add(name,path)
    if type(path)~="string" or path=="" then return end
    local key=path:lower():gsub("/","\\")
    if seen[key] then return end
    seen[key]=true
    list[#list+1]={type(name)=="string" and name or path,path}
 end
 for _,f in ipairs(self.fonts) do add(f[1],f[2]) end
 local function saved(d)
    add(d.fontName,d.fontPath)
    for _,file in ipairs(type(d.customFonts)=="table" and d.customFonts or {}) do
        if type(file)=="string" and not file:find("..",1,true) and file:lower():match("^[^/\\:|]+%.ttf$") then add(file,folder..file) end
    end
 end
 saved(self.appearanceDraft)
 for _,id in ipairs({"Bar","Bomb","Notepad","Notifications"}) do saved(self.character.modules[id]) end
 local media=LibStub and LibStub("LibSharedMedia-3.0",true)
 if media and media.List and media.Fetch then
    for _,name in ipairs(media:List("font") or {}) do add(name,media:Fetch("font",name,true)) end
 end
 return list
end
function Suite:CustomFont(file)
 file=(file or ""):match("^%s*(.-)%s*$")
 if not file:lower():match("^[^/\\:|]+%.ttf$") or file:find("..",1,true) then return nil end
 return {file,folder..file}
end
function Suite:SelectFont(font,custom)
 local a=self.appearanceDraft
 a.enabled=true
 a.fontName,a.fontPath=font[1],font[2]
 if custom then
    local found
    for _,file in ipairs(a.customFonts) do if file==font[1] then found=true end end
    if not found then table.insert(a.customFonts,font[1]) end
 end
 self.core:RefreshManager()
end
function core:SharedTheme()
 local a=Suite.appearance
 return Suite.themes[a and a.theme or 1] or Suite.themes[1]
end
function core:ThemeColor(index)
 local colors=self:SharedTheme().effectColors
 return colors[((index or 1)-1)%#colors+1]
end
function core:ThemeHex(color)
 local c=color or self:SharedTheme()[4]
 return ("%02x%02x%02x"):format(math.floor(c[1]*255+.5),math.floor(c[2]*255+.5),math.floor(c[3]*255+.5))
end
function core:TintArtwork(texture,color,softness)
 if not texture then return end
 local c=color or self:SharedTheme()[4]
 local white=softness or 0
 -- The original shape, luminance, transparency and faceting remain intact.
 -- Desaturation prevents embedded pink/class colors from muddying a new tint.
 if texture.SetDesaturated then texture:SetDesaturated(true) end
 texture:SetVertexColor(c[1]+(1-c[1])*white,c[2]+(1-c[2])*white,c[3]+(1-c[3])*white)
end
function core:ApplySharedFont(region,base,flags,layout)
 local a=Suite.appearance
 if not a or not a.enabled or not region.SetFont then return end
 local oldPath,oldSize,oldFlags
 if region.GetFont then oldPath,oldSize,oldFlags=region:GetFont() end
 base=tonumber(base) or oldSize or 12
 -- Fixed-size interface controls keep their visual hierarchy and a bounded
 -- adjustment. Gameplay text (Bar/Notepad/AFK chat) uses exact size.
 local delta=a.fontSize-12
 if layout then delta=math.max(-2,math.min(3,delta)) end
 local size=math.max(9,base+delta)
 if not region:SetFont(a.fontPath,size,flags or oldFlags or "") then
    region:SetFont(oldPath or STANDARD_TEXT_FONT or Suite.fonts[2][2],size,flags or oldFlags or "")
 end
end
function core:SwitchTexture()
 local a=Suite.appearance
 local index=a and a.theme or 1
 return "Interface\\AddOns\\GlitterSuite\\Art\\UI\\SwitchOn"..(index==1 and "" or index)..".tga"
end
