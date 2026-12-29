local _, Suite = ...
local core=Suite.core
local accent={.96,.15,.51}
local white={.97,.97,.98}
local muted={.76,.77,.80}
local line={.29,.30,.33}
local dark={.075,.078,.087}
local sideColor={.055,.058,.067}
local surface={.104,.108,.120}
local raised={.145,.15,.166}
local WIDTH,HEIGHT=1120,740
local SIDE,HEADER,FOOTER=278,60,60
local CONTENT=WIDTH-SIDE-2
local BODY=HEIGHT-HEADER-FOOTER
local ART=[[Interface\AddOns\GlitterSuite\Art\UI\]]
local MENU={"Bomb","Bar","Health","Hugs","Notifications","Notepad"}
local function definition(id)
    for _,def in ipairs(Suite.definitions) do if def.id==id then return def end end
end

-- Shared theme accent on a dark control-panel surface.
core.settingsPalette={
    base=dark, text=white, accent=accent, black=sideColor,
    side=surface, raised=raised, selected=accent, line=line,
    disabled={.47,.48,.51}, muted=muted, shine={1,.45,.73},
}
function core:IsSettingsFrame(frame)
    while frame do
        if frame==self.window then return true end
        if not frame.GetParent then return false end
        frame=frame:GetParent()
    end
    return false
end
function core:StyleText(t,size)
    if not t.SetFont then return end
    local a=Suite.appearance
    if a and a.enabled then
        self:ApplySharedFont(t,size or 15,"",true)
        return
    end
    if not t:SetFont([[Fonts\ARIALN.TTF]],size or 15,"") then
        t:SetFont(STANDARD_TEXT_FONT or [[Fonts\FRIZQT__.TTF]],size or 15,"")
    end
end
local function tint(t,color,alpha)
    t:SetVertexColor(color[1],color[2],color[3],alpha or 1)
end
local function image(frame,name,w,h,x,y,color)
    local t=frame:CreateTexture(nil,"ARTWORK")
    t:SetTexture(ART..name..".tga")
    t:SetSize(w,h)
    t:SetPoint("TOPLEFT",x,-y)
    tint(t,color or white)
    return t
end
local function fill(frame,color,layer,sub)
    local t=frame:CreateTexture(nil,layer or "BACKGROUND",nil,sub)
    t:SetAllPoints()
    t:SetColorTexture(color[1],color[2],color[3],1)
    return t
end
local function mask(frame,name,color,layer,sub,inset)
    local t=frame:CreateTexture(nil,layer or "BACKGROUND",nil,sub)
    t:SetTexture(ART..name..".tga")
    if inset then
        t:SetPoint("TOPLEFT",inset,-inset)
        t:SetPoint("BOTTOMRIGHT",-inset,inset)
    else t:SetAllPoints() end
    tint(t,color)
    return t
end
local function rule(frame,x,y,w,h,color)
    local t=frame:CreateTexture(nil,"BORDER")
    t:SetSize(w,h)
    t:SetPoint("TOPLEFT",x,-y)
    t:SetColorTexture(unpack(color or line))
    return t
end
local function swatches(parent,x,y,w,h)
    local parts={}
    for i=1,11 do
        local t=parent:CreateTexture(nil,"ARTWORK")
        t:Hide()
        parts[i]=t
    end
    return function(colors)
        local count=#colors
        for i,t in ipairs(parts) do
            if i<=count then
                t:ClearAllPoints()
                t:SetPoint("TOPLEFT",x+(i-1)*w/count,-y)
                t:SetSize(w/count,h)
                local c=colors[i]
                t:SetColorTexture(c[1],c[2],c[3],1)
                t:Show()
            else t:Hide() end
        end
    end
end
local function label(parent,text,x,y,font,color,size)
    local t=parent:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight")
    t:SetPoint("TOPLEFT",x,-y)
    t:SetText(text)
    t:SetTextColor(unpack(color or white))
    core:StyleText(t,size or (font=="GameFontNormalLarge" and 22 or font=="GameFontHighlightSmall" and 13 or 15))
    t:SetJustifyH("LEFT")
    return t
end
local function button(parent,text,x,y,w,action,primary,height)
    local b=CreateFrame("Button",nil,parent)
    b:SetSize(w,height or 32)
    b:SetPoint("TOPLEFT",x,-y)
    local edge=mask(b,"Button",line,"BACKGROUND",0)
    local bg=mask(b,"Button",primary and accent or raised,"BACKGROUND",1,1)
    local caption=b:CreateFontString(nil,"OVERLAY","GameFontHighlight")
    caption:SetPoint("CENTER")
    caption:SetWidth(w-8)
    caption:SetMaxLines(1)
    caption:SetTextColor(unpack(white))
    core:StyleText(caption,16)
    b:SetFontString(caption)
    b:SetText(text)
    b:SetScript("OnClick",action)
    local function draw()
        local disabled=b.glitterDisabled
        tint(bg,disabled and surface or (b.glitterPrimary and accent or raised),disabled and .65 or 1)
        caption:SetTextColor(unpack(disabled and muted or b.glitterPrimary and Suite.appearance.theme~=1 and dark or white))
    end
    b.glitterPrimary=primary
    draw()
    b.paint=function(enabled,isPrimary)
        b.glitterDisabled=not enabled
        b.glitterPrimary=isPrimary
        b:SetEnabled(enabled)
        draw()
    end
    b:SetScript("OnEnter",function()
        if not b.glitterDisabled then tint(bg,b.glitterPrimary and {math.min(1,accent[1]+.1),math.min(1,accent[2]+.1),math.min(1,accent[3]+.1)} or {.21,.22,.24}) end
    end)
    b:SetScript("OnLeave",draw)
    b:SetScript("OnHide",draw)
    return b
end
function core:Label(...) return label(...) end
function core:Button(...) return button(...) end
function core:AddonVersion() return Suite.version end
function core:SwitchArt(b,w,h)
    b:SetSize(w,h)
    b:SetNormalTexture(ART.."SwitchOff.tga")
    b:SetCheckedTexture(self:SwitchTexture())
end
function core:Checkbox(parent,title,x,y,get,set,w,h)
    local b=CreateFrame("CheckButton",nil,parent)
    w,h=w or 40,h or 20
    b:SetPoint("TOPLEFT",x,-y)
    self:SwitchArt(b,w,h)
    if title~="" then
        local t=label(b,title,w+10,2,nil,white,15)
        b:SetHitRectInsets(0,-t:GetStringWidth()-12,0,0)
    end
    local function sync() b:SetChecked(not not get()) end
    b:SetScript("OnShow",sync)
    b:SetScript("OnClick",function() set(not not b:GetChecked()) sync() end)
    sync()
    return b
end
local function navButton(parent,title,y,id,icon)
    local b=CreateFrame("Button",nil,parent)
    b:SetSize(SIDE-24,47)
    b:SetPoint("TOPLEFT",12,-y)
    local edge=mask(b,"Button",{.16,.17,.185},"BACKGROUND",0)
    local bg=mask(b,"Button",surface,"BACKGROUND",1,1)
    local symbol=image(b,icon,29,29,13,9)
    local t=label(b,title,55,12,nil,white,20)
    t:SetWidth(SIDE-90)
    t:SetMaxLines(1)
    b:SetScript("OnClick",function() core:Open(id) end)
    b:SetScript("OnEnter",function()
        if core.selected~=id then tint(bg,raised) end
    end)
    b:SetScript("OnLeave",function() core:RefreshNavigation() end)
    b.paint=function(selected,enabled)
        tint(bg,selected and accent or surface)
        tint(edge,selected and accent or {.16,.17,.185})
        local color=enabled and (selected and Suite.appearance.theme~=1 and dark or white) or {.48,.49,.52}
        t:SetTextColor(unpack(color))
        tint(symbol,color)
        b:SetEnabled(enabled)
    end
    return b
end

function core:EnsureWindow()
    if self.window then return end
    local theme=self:SharedTheme()
    if theme and Suite.appearance.theme~=1 then
        for i=1,3 do
            accent[i]=theme[4][i]
            dark[i]=.065+theme[2][i]*.28
            sideColor[i]=.045+theme[2][i]*.19
            surface[i]=.085+theme[2][i]*.4
            raised[i]=.125+theme[2][i]*.48
            if Suite.appearance.theme>6 then
                core.settingsPalette.shine[i]=.5+theme[4][i]*.5
                line[i]=.21+theme[4][i]*.16
            end
        end
    end
    local f=CreateFrame("Frame","GlitterSuiteMainWindow",UIParent)
    self.window=f
    f:SetSize(WIDTH,HEIGHT)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:Hide()
    mask(f,"Window",line,"BACKGROUND",0)
    mask(f,"Window",dark,"BACKGROUND",1,2)
    f:SetScript("OnHide",function()
        if f:IsShown() then return end
        f:StopMovingOrSizing()
        for _,module in pairs(core.modules) do module.page:Hide() end
        for _,callback in pairs(core.closeCallbacks) do callback() end
    end)
    local header=CreateFrame("Frame",nil,f)
    header:SetPoint("TOPLEFT",3,-3)
    header:SetPoint("TOPRIGHT",-3,-3)
    header:SetHeight(HEADER-3)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart",function() f:StartMoving() end)
    header:SetScript("OnDragStop",function() f:StopMovingOrSizing() end)
    image(header,"Spark",39,39,22,8,accent)
    local brand=label(header,"Glitter Suite",76,10,nil,white,32)
    local dividerX=math.min(WIDTH-275,76+brand:GetStringWidth()+20)
    rule(header,dividerX,13,1,31)
    label(header,"Control Panel",dividerX+18,15,nil,muted,23)
    local x=button(header,"",WIDTH-49,9,34,function() core:Close() end,false,34)
    image(x,"Close",26,26,4,4)
    rule(f,2,HEADER,WIDTH-4,1)
    if theme and theme.group=="Pride" then
        -- Pride-inspired strips use the full palette, while the readable
        -- individual accent remains the primary color of interactive UI.
        swatches(f,2,HEADER-2,WIDTH-4,3)(theme.colors)
    end

    local side=CreateFrame("Frame",nil,f)
    side:SetSize(SIDE-2,BODY-1)
    side:SetPoint("TOPLEFT",2,-HEADER-1)
    fill(side,sideColor)
    rule(f,SIDE,HEADER,1,BODY)
    self.tabs.manager=navButton(side,"Overview",18,"manager","Overview")
    self.tabs.general=navButton(side,"General",72,"general","General")
    for i,id in ipairs(MENU) do
        self.tabs["Glitter"..id]=navButton(side,definition(id).name,72+i*54,"Glitter"..id,id)
    end
    rule(side,20,453,SIDE-42,1)
    self.tabs.profiles=navButton(side,"Profiles",469,"profiles","Profiles")
    self.tabs.about=navButton(side,"About",523,"about","About")

    local canvas=CreateFrame("Frame",nil,f)
    canvas:SetSize(CONTENT,BODY-1)
    canvas:SetPoint("TOPLEFT",SIDE+1,-HEADER-1)
    fill(canvas,dark)
    self.canvas=canvas
    self.manager=self:CreatePage(nil,CONTENT-38,BODY-20)
    self.general=self:CreatePage(nil,CONTENT-38,BODY-20)
    self.profiles=self:CreatePage(nil,CONTENT-38,BODY-20)
    self.about=self:CreatePage(nil,CONTENT-38,BODY-20)
    self:BuildManager()
    self:BuildGeneral()
    self:BuildProfiles()
    self:BuildAbout()

    local footer=CreateFrame("Frame",nil,f)
    footer:SetSize(WIDTH-4,FOOTER-2)
    footer:SetPoint("BOTTOMLEFT",2,2)
    rule(footer,0,0,WIDTH-4,1)
    label(footer,"/glitter",21,19,nil,muted,20)
    self.footerStatus=label(footer,"",128,20,nil,muted,15)
    self.reset=button(footer,"Reset",WIDTH-433,11,99,function() Suite:ResetPending() end,false,36)
    self.apply=button(footer,"Apply & reload",WIDTH-325,11,184,function() Suite:Apply() end,true,36)
    self.close=button(footer,"Close",WIDTH-132,11,112,function() core:Close() end,true,36)
    self.selected="manager"
    if UISpecialFrames then table.insert(UISpecialFrames,"GlitterSuiteMainWindow") end
    local launcher=CreateFrame("Frame",nil,UIParent)
    launcher.name="Glitter Suite"
    launcher:Hide()
    button(launcher,"Open Glitter Suite",20,20,240,function()
        if SettingsPanel and SettingsPanel:IsShown() then HideUIPanel(SettingsPanel)
        elseif InterfaceOptionsFrame and InterfaceOptionsFrame:IsShown() then HideUIPanel(InterfaceOptionsFrame) end
        core:Open()
    end)
    self:TrackControllerFrame(f,false,nil,function() core:Close() end)
    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutCategory(launcher,"Glitter Suite"))
    elseif InterfaceOptions_AddCategory then InterfaceOptions_AddCategory(launcher) end
end

function core:CreatePage(name,w,h)
    self:EnsureWindow()
    local page=CreateFrame("Frame",name,self.canvas)
    page:SetSize(w,h)
    page:SetPoint("TOPLEFT",(CONTENT-w)/2,-math.max(6,(BODY-h)/2))
    page:EnableMouse(true)
    page:Hide()
    return page
end

-- Transparent settings sections share the Suite canvas, never a second window.
-- Long sections get a clipped viewport and explicit scroll controls.
function core:CreateSettingsSection(panel,long)
    local height=508
    local parent=panel
    local view
    if long then
        view=CreateFrame("ScrollFrame",nil,panel)
        view:SetSize(580,height)
        view:SetPoint("TOPLEFT",24,-94)
        view:EnableMouseWheel(true)
        parent=view
    end
    local page=CreateFrame("Frame",nil,parent)
    page:SetSize(580,long and 570 or height)
    page.glitterSection=true
    if view then
        view:SetScrollChild(page)
        local offset=0
        local max=570-height
        local function scroll(delta)
            offset=math.max(0,math.min(max,offset+delta))
            view:SetVerticalScroll(offset)
        end
        view:SetScript("OnMouseWheel",function(_,delta) scroll(-delta*30) end)
        local up=button(panel,"^",613,94,28,function() scroll(-30) end,false,28)
        local down=button(panel,"v",613,128,28,function() scroll(30) end,false,28)
        page.glitterViewport=view
        page.glitterScrollButtons={up,down}
        view:Hide()
        up:Hide()
        down:Hide()
    else
        page:SetPoint("TOPLEFT",24,-94)
        page:Hide()
    end
    return page
end
function core:ShowSettingsSection(page,shown)
    if page.glitterViewport then
        page.glitterViewport:SetShown(shown)
        for _,b in ipairs(page.glitterScrollButtons) do b:SetShown(shown) end
    else page:SetShown(shown) end
end
function core:SectionY(parent,y)
    return parent.glitterSection and y-(parent.glitterSectionOffset or 48) or y
end
function core:SectionTab(parent,title,x,w,action)
    local b=button(parent,title,x,59,w,action,false,30)
    b.paint(true,false)
    return function(active) b.paint(true,active) end
end

function core:BuildManager()
    local p=self.manager
    self.managerTitle=label(p,"Overview",0,7,nil,white,34)
    self.managerHint=label(p,"",1,50,nil,muted,20)
    self.managerHint:SetWidth(p:GetWidth())
    self.rows={}
    local card=CreateFrame("Frame",nil,p)
    local w=p:GetWidth()
    card:SetSize(w,456)
    card:SetPoint("TOPLEFT",0,-91)
    mask(card,"Card",line,"BACKGROUND",0)
    mask(card,"Card",surface,"BACKGROUND",1,1)
    for i,id in ipairs(MENU) do
        local def=definition(id)
        local row=CreateFrame("Frame",nil,card)
        row:SetSize(w,76)
        row:SetPoint("TOPLEFT",0,-(i-1)*76)
        if i>1 then rule(row,1,0,w-2,1) end
        image(row,id,43,43,19,16)
        rule(row,78,17,1,42)
        label(row,def.name,99,11,nil,white,23)
        local desc=label(row,def.description,100,39,nil,muted,17)
        desc:SetWidth(w-192)
        local check=self:Checkbox(row,"",w-77,24,function() return Suite.pending[id] end,
            function(v) Suite:SetPending(id,v) end,58,29)
        local status=label(row,"",w-180,12,nil,muted,12)
        status:SetWidth(160)
        status:SetJustifyH("RIGHT")
        self.rows[id]={check=check,status=status}
    end
    button(p,"Enable all",0,559,96,function() Suite:SetAll(true) end,false,28)
    button(p,"Disable all",104,559,96,function() Suite:SetAll(false) end,false,28)
    self.managerStatus=label(p,"",220,563,nil,muted,14)
    self.managerStatus:SetWidth(w-220)
    p:SetScript("OnShow",function() core:RefreshManager() end)
end

function core:RefreshManager()
    if not self.rows then return end
    local setup=Suite.character.setupDone==true
    self.managerTitle:SetText(setup and "Overview" or "Welcome to Glitter Suite")
    self.managerHint:SetText(setup and "Customize your Glitter Suite experience." or
        Suite.character.profileSeeded and "Starting with your Default profile. Choose your modules." or "Choose the modules you want to use.")
    local count=0
    for _,def in ipairs(Suite.definitions) do
        local row=self.rows[def.id]
        local wanted=Suite.pending[def.id]
        local active=Suite.active[def.id]
        if wanted then count=count+1 end
        row.check:SetChecked(wanted)
        local status=""
        if Suite.errors[def.id] then status="Startup error"
        elseif setup and wanted and not active then status="Enable on reload"
        elseif setup and not wanted and active then status="Disable on reload" end
        row.status:SetText(status)
        row.status:SetTextColor(unpack(Suite.errors[def.id] and {1,.45,.45} or muted))
    end
    local pending=Suite:HasPending()
    self.managerStatus:SetText(not setup and "Select your modules, then complete setup. The UI will reload." or
        pending and "Apply changes to update modules or appearance. Saved module data is preserved." or "")
    if self.profileButtons then self:RefreshProfiles() end
    if self.appearanceControls then self:RefreshAppearance() end
    if self.footerStatus then
        self.footerStatus:SetText(("%d of %d enabled%s"):format(count,#Suite.definitions,pending and "  •  Pending changes" or ""))
        self.reset:SetShown((self.selected=="manager" or self.selected=="general") and pending)
        self.apply:SetShown(pending)
        self.apply:SetText(setup and "Apply & reload" or "Complete setup")
        self.apply.paint(pending,true)
        self.close.paint(true,not pending)
    end
end

function core:BuildGeneral()
    local p=self.general
    local w=p:GetWidth()
    local main=CreateFrame("Frame",nil,p)
    main:SetAllPoints()
    self.appearanceMain=main
    label(main,"General",0,7,nil,white,34)
    label(main,"Manage appearance and preferences across Glitter Suite.",1,50,nil,muted,20)
    rule(main,0,88,w,1)
    label(main,"Appearance",3,106,nil,accent,23)
    local c={}
    self.appearanceControls=c
    label(main,"Theme",3,154,nil,white,17)
    c.theme=button(main,"",170,147,340,function() core:ToggleThemeDropdown() end,false,34)
    c.swatch=swatches(main,526,154,120,20)
    label(main,"Font",3,200,nil,white,17)
    c.font=button(main,"",170,193,382,function() core:OpenFontPicker() end,false,34)
    label(main,"Font size",3,246,nil,white,17)
    button(main,"-",170,239,52,function() Suite:EditAppearance("fontSize",Suite.appearanceDraft.fontSize-1) end,false,34)
    c.size=label(main,"",253,246,nil,white,18)
    button(main,"+",320,239,52,function() Suite:EditAppearance("fontSize",Suite.appearanceDraft.fontSize+1) end,false,34)
    c.sample=label(main,"Glitter Suite  /  Hugs today: 42",3,298,nil,white,18)
    c.sample:SetWidth(w-6)
    c.notice=label(main,"",3,338,nil,muted,16)
    c.notice:SetWidth(w-6)
    c.enable=button(main,"Use shared fonts",3,380,250,function() Suite:EditAppearance("enabled",true) end,true,32)
    rule(main,0,425,w,1)
    label(main,"Minimap",3,442,nil,accent,23)
    self.mapCheck=self:Checkbox(main,"Show the Glitter Suite minimap button",3,484,
        function() return not self.mapState.hidden end,function(visible) self:SaveMap(nil,not visible) end)
    button(main,"Reset minimap position",3,520,220,function() core:SaveMap(math.rad(225),nil) end)
    label(main,"Drag the minimap heart to move it. Type /glitter to reopen.",3,565,nil,muted,16)
    self.controllerCheck=self:Checkbox(main,"Controller navigation (beta)",400,520,
        function() return Suite.character.controllerNavigation==true end,
        function(v) core:SetControllerNavigation(v) end)
    self:BuildThemeDropdown(main)
    self:BuildFontPicker(p)
    p:SetScript("OnHide",function()
        core:CloseThemeDropdown()
        core:CloseFontPicker()
    end)
end

function core:RefreshAppearance()
    local c=self.appearanceControls
    local a=Suite.appearanceDraft
    if not c or not a then return end
    local theme=Suite.themes[a.theme]
    c.theme:SetText(theme[1].."    v")
    c.font:SetText(a.fontName.."    >")
    c.size:SetText(a.fontSize.." pt")
    c.swatch(theme.colors)
    if self.themeDropdown and self.themeDropdown:IsShown() then self:DrawThemes() end
    if not c.sample:SetFont(a.fontPath,a.fontSize,"") then
        c.sample:SetFont([[Fonts\ARIALN.TTF]],a.fontSize,"")
    end
    c.sample:SetTextColor(unpack(theme[4]))
    c.enable:SetShown(not a.enabled)
    c.notice:SetText(not a.enabled and "Suite theme is active. Adopt shared fonts to unify typefaces and font sizes." or
        Suite:AppearancePending() and "Preview only. Apply & reload to update the entire Suite." or
        "Every Glitter module follows your selected theme.")
end

-- A proper dropdown anchored beneath the theme button. Its three category
-- tabs and seven reusable rows keep the menu bounded on small displays.
local THEME_GROUPS={"Signature","Class Colors","Pride"}
local THEME_ROWS=7
function core:BuildThemeDropdown(parent)
    local level=parent:GetFrameLevel()
    local catcher=CreateFrame("Button",nil,parent)
    catcher:SetAllPoints()
    catcher:SetFrameLevel(level+5)
    catcher:SetScript("OnClick",function() core:CloseThemeDropdown() end)
    catcher:Hide()
    self.themeCatcher=catcher
    self.appearanceControls.theme:SetFrameLevel(level+15)
    local p=CreateFrame("Frame",nil,parent)
    p:SetSize(500,405)
    p:SetPoint("TOPLEFT",170,-181)
    p:SetFrameLevel(level+10)
    p:EnableMouse(true)
    p:EnableMouseWheel(true)
    p:SetScript("OnMouseWheel",function(_,delta) core:ScrollThemes(delta>0 and -1 or 1) end)
    mask(p,"Card",line,"BACKGROUND",0)
    mask(p,"Card",dark,"BACKGROUND",1,1)
    p:Hide()
    self.themeDropdown=p
    self.themeTabs={}
    for i,group in ipairs(THEME_GROUPS) do
        local key=group
        self.themeTabs[key]=button(p,key,10+(i-1)*160,9,156,function()
            core:ShowThemeGroup(key,1)
        end,false,31)
    end
    self.themeRows={}
    for i=1,THEME_ROWS do
        local rowIndex=i
        local row=button(p,"",10,49+(i-1)*44,480,function()
            local index=core.themeRows[rowIndex].themeIndex
            if not index then return end
            core:CloseThemeDropdown()
            Suite:EditAppearance("theme",index)
        end,false,40)
        row.name=label(row,"",10,0,nil,white,17)
        row.name:ClearAllPoints()
        row.name:SetPoint("LEFT",row,"LEFT",10,0)
        row.name:SetWidth(270)
        row.name:SetMaxLines(1)
        row.colors=swatches(row,292,10,174,20)
        self.themeRows[i]=row
    end
    self.themePrevious=button(p,"Previous",10,366,116,function() core:ScrollThemes(-THEME_ROWS) end,false,30)
    self.themeNext=button(p,"Next",374,366,116,function() core:ScrollThemes(THEME_ROWS) end,false,30)
    self.themePosition=label(p,"",154,373,nil,muted,15)
end

function core:ShowThemeGroup(group,offset)
    self.themeGroup=group
    self.themeList={}
    for i,theme in ipairs(Suite.themes) do
        if theme.group==group then self.themeList[#self.themeList+1]=i end
    end
    self.themeOffset=offset or 1
    self:DrawThemes()
end

function core:DrawThemes()
    local list=self.themeList or {}
    local maxOffset=math.max(1,#list-THEME_ROWS+1)
    self.themeOffset=math.max(1,math.min(maxOffset,self.themeOffset or 1))
    for group,b in pairs(self.themeTabs) do b.paint(true,group==self.themeGroup) end
    for i,row in ipairs(self.themeRows) do
        local index=list[self.themeOffset+i-1]
        row.themeIndex=index
        row:SetShown(index~=nil)
        if index then
            local theme=Suite.themes[index]
            local selected=index==Suite.appearanceDraft.theme
            row.name:SetText((selected and "> " or "")..theme[1])
            row.name:SetTextColor(unpack(selected and accent or white))
            row.colors(theme.colors)
        end
    end
    self.themePosition:SetText(("%d-%d of %d"):format(self.themeOffset,math.min(#list,self.themeOffset+THEME_ROWS-1),#list))
    self.themePrevious.paint(self.themeOffset>1,false)
    self.themeNext.paint(self.themeOffset<maxOffset,false)
end

function core:ScrollThemes(delta)
    self.themeOffset=(self.themeOffset or 1)+delta
    self:DrawThemes()
end

function core:ToggleThemeDropdown()
    if self.themeDropdown:IsShown() then self:CloseThemeDropdown() return end
    local index=Suite.appearanceDraft.theme
    local group=Suite.themes[index].group
    local offset=1
    for i=1,index-1 do if Suite.themes[i].group==group then offset=offset+1 end end
    self:ShowThemeGroup(group,offset)
    self.themeCatcher:Show()
    self.themeDropdown:Show()
end

function core:CloseThemeDropdown()
    if not self.themeDropdown then return end
    self.themeDropdown:Hide()
    self.themeCatcher:Hide()
end

function core:BuildFontPicker(parent)
    local w=parent:GetWidth()
    local p=CreateFrame("Frame",nil,parent)
    p:SetAllPoints()
    p:Hide()
    self.fontPicker=p
    label(p,"Choose a font",0,7,nil,white,34)
    button(p,"Back",w-112,9,112,function() core:CloseFontPicker() end,false,34)
    label(p,"Select a font to preview it in General.",1,50,nil,muted,20)
    rule(p,0,88,w,1)
    self.fontRows={}
    for i=1,6 do
        local row=button(p,"",3,103+(i-1)*49,w-6,function()
            local f=core.fontRows[i].font
            if f then core:ChooseFont(f,false) end
        end,false,41)
        row.name=label(row,"",12,10,nil,white,17)
        row.name:SetWidth(w*.48)
        row.name:SetMaxLines(1)
        row.sample=label(row,"",math.floor(w*.53),10,nil,white,16)
        row.sample:SetWidth(w*.44-16)
        row.sample:SetMaxLines(1)
        self.fontRows[i]=row
    end
    button(p,"Previous",3,403,120,function() core.fontPage=core.fontPage-1 core:DrawFonts() end,false,30)
    self.fontPageLabel=label(p,"",143,410,nil,muted,15)
    button(p,"Next",257,403,120,function() core.fontPage=core.fontPage+1 core:DrawFonts() end,false,30)
    rule(p,0,448,w,1)
    label(p,"Custom font",3,461,nil,accent,22)
    label(p,"Place a .ttf in Interface/AddOns/GlitterBombFonts/ and restart WoW.",3,491,nil,muted,16)
    local input=CreateFrame("EditBox",nil,p)
    input:SetSize(310,32)
    input:SetPoint("TOPLEFT",3,-522)
    input:SetAutoFocus(false)
    input:SetTextInsets(8,8,0,0)
    self:StyleText(input,16)
    input:SetTextColor(unpack(white))
    mask(input,"Button",raised,"BACKGROUND",1)
    self.fontInput=input
    local function add()
        local f=Suite:CustomFont(input:GetText())
        if f then core:ChooseFont(f,true)
        else core.fontStatus:SetText("Enter a valid .ttf filename.") end
    end
    input:SetScript("OnEnterPressed",add)
    input:SetScript("OnEscapePressed",function() input:ClearFocus() end)
    button(p,"Add & use",325,522,140,add,false,32)
    self.fontStatus=label(p,"",3,565,nil,muted,15)
    self.fontProbe=p:CreateFontString(nil,"OVERLAY","GameFontNormal")
    self.fontProbe:Hide()
end
function core:OpenFontPicker()
    self:CloseThemeDropdown()
    self.fontList=Suite:FontCatalog()
    self.fontPage=1
    for i,f in ipairs(self.fontList) do
        if f[2]==Suite.appearanceDraft.fontPath then self.fontPage=math.ceil(i/6) break end
    end
    self.fontStatus:SetText("")
    self.appearanceMain:Hide()
    self.fontPicker:Show()
    self:DrawFonts()
end
function core:CloseFontPicker()
    if not self.fontPicker then return end
    self.fontPicker:Hide()
    self.fontInput:ClearFocus()
    self.appearanceMain:Show()
end
function core:DrawFonts()
    local pages=math.max(1,math.ceil(#self.fontList/6))
    self.fontPage=math.max(1,math.min(pages,self.fontPage))
    self.fontPageLabel:SetText(("%d / %d"):format(self.fontPage,pages))
    for i,row in ipairs(self.fontRows) do
        local f=self.fontList[(self.fontPage-1)*6+i]
        row.font=f
        row:SetShown(f~=nil)
        if f then
            local selected=f[2]==Suite.appearanceDraft.fontPath
            row.name:SetText((selected and "> " or "")..f[1])
            local ok=row.sample:SetFont(f[2],Suite.appearanceDraft.fontSize+3,"")
            row.sample:SetText(ok and "Glitter Suite 123" or "Unavailable")
            row.paint(not not ok,false)
        end
    end
end
function core:ChooseFont(f,custom)
    if not self.fontProbe:SetFont(f[2],Suite.appearanceDraft.fontSize,"") then
        self.fontStatus:SetText("Cannot load this font. Check the filename and restart WoW.")
        return
    end
    Suite:SelectFont(f,custom)
    self:CloseFontPicker()
end
function core:BuildProfiles()
    local p=self.profiles
    label(p,"Profiles",0,7,nil,white,34)
    label(p,"Manage your character settings and account-wide starting defaults.",1,50,nil,muted,20)
    rule(p,0,88,p:GetWidth(),1)
    label(p,"Current character",3,110,nil,accent,23)
    local name=UnitName and UnitName("player") or "Current character"
    local realm=GetRealmName and GetRealmName()
    label(p,name..(realm and realm~="" and "  /  "..realm or ""),3,148,nil,white,22)
    label(p,"Your settings are automatically saved to this character.",3,181,nil,muted,17)
    rule(p,0,225,p:GetWidth(),1)
    label(p,"Default profile",3,246,nil,accent,23)
    self.defaultStatus=label(p,"",3,283,nil,white,18)
    label(p,"New characters start with a copy, then customize independently.",3,314,nil,muted,17)
    self.profileButtons={}
    local function action(key)
        local confirm=key~="save" or Suite:HasDefault()
        if confirm and core.profileConfirm~=key then
            core.profileConfirm=key
            core.profileMessage=nil
            core:RefreshProfiles()
            return
        end
        core.profileConfirm=nil
        local ok,message
        if key=="save" then ok,message=Suite:SaveDefaultProfile()
        else ok,message=Suite:LoadProfile(key) end
        core.profileMessage=message
        core:RefreshProfiles()
    end
    self.profileButtons.save=button(p,"Save as Default",3,355,228,function() action("save") end,true,36)
    self.profileButtons.default=button(p,"Load Default",244,355,208,function() action("default") end,false,36)
    self.profileButtons.previous=button(p,"Restore previous settings",3,408,228,function() action("previous") end,false,34)
    self.profileCancel=button(p,"Cancel",244,408,110,function()
        core.profileConfirm=nil
        core.profileMessage=nil
        core:RefreshProfiles()
    end,false,34)
    self.profileNotice=label(p,"",3,457,nil,muted,17)
    self.profileNotice:SetWidth(p:GetWidth()-6)
    rule(p,0,512,p:GetWidth(),1)
    label(p,"Profiles include module selections, appearance, positions and preferences.",3,531,nil,muted,16)
    label(p,"Activity history, earned badges, hug counts and notebook contents are kept.",3,558,nil,muted,16)
    p:SetScript("OnHide",function()
        core.profileConfirm=nil
        core.profileMessage=nil
    end)
end

function core:RefreshProfiles()
    local hasDefault=Suite:HasDefault()
    local canSave,reason=Suite:ProfileActionAllowed(false)
    local canLoad=Suite:ProfileActionAllowed(true)
    local hasPrevious=Suite:HasPreviousProfile()
    local confirm=self.profileConfirm
    if not canSave or (confirm~="save" and not canLoad) then
        confirm=nil
        self.profileConfirm=nil
    end
    self.defaultStatus:SetText(hasDefault and "Saved Default profile" or "No Default saved yet")
    local b=self.profileButtons
    b.save:SetText(confirm=="save" and "Confirm replace" or hasDefault and "Update Default" or "Save as Default")
    b.default:SetText(confirm=="default" and "Confirm load & reload" or "Load Default")
    b.previous:SetText(confirm=="previous" and "Confirm restore & reload" or "Restore previous settings")
    b.save.paint(canSave,true)
    b.default.paint(canLoad and hasDefault,confirm=="default")
    b.previous.paint(canLoad and hasPrevious,confirm=="previous")
    self.profileCancel:SetShown(confirm~=nil)
    local message=self.profileMessage or (not canSave and reason) or
        (not canLoad and "Leave combat before loading a profile.") or ""
    if confirm=="save" then message="Replace Default with this character's current settings?"
    elseif confirm=="default" then message="Replace this character's settings with Default and reload? Your previous settings are backed up."
    elseif confirm=="previous" then message="Restore this character's previous settings and reload?" end
    self.profileNotice:SetText(message)
end

function core:BuildAbout()
    local p=self.about
    label(p,"About",0,7,nil,white,34)
    -- Original creator illustration; retain its signature pink colors
    -- under every theme. Display at the source aspect ratio (1942:809)
    -- despite the power-of-two storage texture.
    local w=p:GetWidth()
    local h=w*809/1942
    p.aboutBanner=image(p,"AboutBanner",w,h,0,58,{1,1,1})
    label(p,"Glitter Suite  "..Suite.version,1,58+h+22,nil,white,23)
    label(p,"Created by Melissa Mikulas",1,58+h+59,nil,muted,19)
    label(p,"A modular addon for World of Warcraft: Forever.",1,58+h+96,nil,muted,17)
    -- An editable-looking, copyable URL works without assuming a browser
    -- launch API exists in the Forever client.
    local url="https://thesmol.one"
    local website=CreateFrame("EditBox",nil,p)
    website:SetSize(350,28)
    website:SetPoint("TOPLEFT",1,-(58+h+130))
    website:SetAutoFocus(false)
    self:StyleText(website,19)
    website:SetTextColor(unpack(accent))
    website:SetText(url)
    website:SetScript("OnEditFocusGained",function(box) box:HighlightText() end)
    website:SetScript("OnTextChanged",function(box,user)
        if user then box:SetText(url) box:HighlightText() end
    end)
    website:SetScript("OnEscapePressed",function(box) box:ClearFocus() end)
    website:SetScript("OnEnterPressed",function(box) box:ClearFocus() end)
    website:SetScript("OnHide",function(box) box:ClearFocus() end)
    p.website=website
    local thanks=label(p,"Thanks to Merlin, Ted, and Melanie for making this happen...",0,p:GetHeight()-30,nil,muted,18)
    thanks:SetWidth(w)
    thanks:SetJustifyH("CENTER")
end
function core:RefreshNavigation()
    for id,b in pairs(self.tabs) do
        b.paint(self.selected==id,id=="manager" or id=="general" or id=="profiles" or id=="about" or self.modules[id]~=nil and not Suite.errors[id:sub(8)])
    end
end
-- A lightweight, separate splash. The old welcomeSeen marker also covered
-- merely opening settings, so it cannot prove that Next was ever clicked.
-- On upgrade, offer one recovery welcome without re-running module setup.
function core:ShowWelcome(force)
    if not force and Suite.character.welcomeAcknowledged then
        if not Suite.character.setupDone then self:Open("manager") end
        return
    end
    self:EnsureWindow()
    self:Close()
    local f=self.welcome
    local width,height=840,420
    if not f then
        f=CreateFrame("Frame","GlitterSuiteWelcomeWindow",UIParent)
        self.welcome=f
        f:SetSize(width,height)
        f:SetPoint("CENTER")
        f:SetFrameStrata("FULLSCREEN_DIALOG")
        f:SetClampedToScreen(true)
        f:EnableMouse(true)
        f:Hide()
        mask(f,"Window",line,"BACKGROUND",0)
        mask(f,"Window",dark,"BACKGROUND",1,2)
        local artWidth=width-32
        f.banner=image(f,"AboutBanner",artWidth,artWidth*809/1942,16,16,{1,1,1})
        f.nextButton=button(f,"Next",(width-180)/2,366,180,function()
            Suite.character.welcomeAcknowledged=true
            Suite.character.welcomeSeen=true
            core:Open("manager")
        end,true,40)
        self:TrackControllerFrame(f,false,nil,function() core:Close() end)
        if UISpecialFrames then table.insert(UISpecialFrames,"GlitterSuiteWelcomeWindow") end
    end
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    if w and h and w>0 and h>0 then f:SetScale(math.min(1,math.max(0.01,(w-12)/width),math.max(0.01,(h-12)/height))) end
    f:Show()
    if f:IsVisible() then self.onboardingOffered=true end
end

function core:Open(id)
    -- Both windows are centered DIALOG roots. Never let their individual
    -- child-frame levels interleave; switching to settings hides the notebook
    -- without rebuilding its editor or changing its SavedVariables.
    local notebook=self.modules.GlitterNotepad
    if notebook and notebook.closeNotebook then notebook.closeNotebook() end
    self:EnsureWindow()
    -- A direct shortcut must not be interrupted by the delayed welcome.
    -- Only Next or intentional completion of initial setup persists an
    -- acknowledgement; merely opening settings suppresses this session.
    self.onboardingOffered=true
    if self.welcome then self.welcome:Hide() end
    if not Suite.character.setupDone then Suite.character.welcomeSeen=true end
    if not id or id=="overview" then id="manager" end
    if id~="manager" and id~="general" and id~="profiles" and id~="about" and (not self.modules[id] or Suite.errors[id:sub(8)]) then id="manager" end
    self.selected=id
    self.manager:SetShown(id=="manager")
    self.general:SetShown(id=="general")
    self.profiles:SetShown(id=="profiles")
    self.about:SetShown(id=="about")
    for key,module in pairs(self.modules) do module.page:SetShown(key==id) end
    self:RefreshManager()
    self:RefreshNavigation()
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    if w and h and w>0 and h>0 then self.window:SetScale(math.min(1,(w-12)/WIDTH,(h-12)/HEIGHT)) end
    self.window:Show()
end
function core:IsOpen(id) return self.window and self.window:IsShown() and (not id or self.selected==id) end
function core:Close()
    if self.welcome then self.welcome:Hide() end
    if self.window then self.window:Hide() end
end
function core:Toggle(id) if self:IsOpen(id) then self:Close() else self:Open(id) end end
function core:RegisterModule(module)
    self.modules[module.id]=module
    self:RefreshNavigation()
end

function core:SaveMap(angle,hidden)
    if angle~=nil then self.mapState.angle=angle end
    if hidden~=nil then self.mapState.hidden=hidden end
    self:UpdateMinimap()
end
function core:UpdateMinimap()
    local b,s=self.minimap,self.mapState
    if not b or not s or not Minimap then return end
    local x,y=math.cos(s.angle),math.sin(s.angle)
    if GetMinimapShape and GetMinimapShape()=="SQUARE" then
        local edge=math.max(math.abs(x),math.abs(y)); x,y=x/edge,y/edge
    end
    local scale=Minimap:GetEffectiveScale()/b:GetEffectiveScale()
    b:ClearAllPoints()
    b:SetPoint("CENTER",Minimap,"CENTER",x*(Minimap:GetWidth()*scale/2+3),y*(Minimap:GetHeight()*scale/2+3))
    b:SetShown(Minimap:IsVisible() and not s.hidden)
    if self.mapCheck then self.mapCheck:SetChecked(not s.hidden) end
end
function core:EnsureMinimap()
    if self.minimap or not Minimap then return end
    local b=CreateFrame("Button","GlitterSuiteMainMinimapButton",UIParent)
    self.minimap=b
    b:SetSize(28,28)
    b:SetFrameStrata("DIALOG")
    b:SetFrameLevel(12)
    b:SetNormalTexture("Interface\\AddOns\\GlitterSuite\\Modules\\Hugs\\Art\\Heart")
    if b.GetNormalTexture then self:TintArtwork(b:GetNormalTexture(),nil,.15) end
    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square","ADD")
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnClick",function() core:Toggle() end)
    b:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_LEFT")
        GameTooltip:SetText("Glitter Suite",unpack(accent))
        GameTooltip:AddLine("Click to open settings. Drag to move.",1,1,1,true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    b:SetScript("OnDragStart",function(self)
        GameTooltip:Hide()
        self:SetScript("OnUpdate",function()
            local x,y=Minimap:GetCenter()
            if not x or not y then return end
            local cx,cy=GetCursorPosition()
            local scale=Minimap:GetEffectiveScale()
            core:SaveMap((math.atan2 or math.atan)(cy/scale-y,cx/scale-x),nil)
        end)
    end)
    b:SetScript("OnDragStop",function(self) self:SetScript("OnUpdate",nil) end)
    b:SetScript("OnHide",function(self) self:SetScript("OnUpdate",nil) end)
    if Minimap.HookScript then
        for _,ev in ipairs({"OnSizeChanged","OnShow","OnHide"}) do
            Minimap:HookScript(ev,function() core:UpdateMinimap() end)
        end
    end
    if hooksecurefunc then hooksecurefunc(Minimap,"SetScale",function() core:UpdateMinimap() end) end
    self:UpdateMinimap()
end
