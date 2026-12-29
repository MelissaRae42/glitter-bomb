local _, Suite = ...
Suite:RegisterFile("Hugs", function(...)
local GlitterCore = Suite.core
local addonName, G = ...
local art = "Interface\\AddOns\\" .. addonName .. "\\Art\\"
local theme=GlitterCore:SharedTheme()
local ink=theme[3]
local accent=theme[4]
local hex=("%02x%02x%02x"):format(math.floor(accent[1]*255+.5),math.floor(accent[2]*255+.5),math.floor(accent[3]*255+.5))
local width, height = 164, 32
local hugMacro = "/cleartarget\n/targetfriendplayer\n/stopmacro [noexists][nohelp]\n/hug"
local db, prefs
local moving
local historyWindow
local historyPage = 0
local daysPerPage = 7

local function readable(value)
    return not issecretvalue or not issecretvalue(value)
end

local frame = CreateFrame("Frame", nil, UIParent)
frame:SetSize(width, height)
frame:SetMovable(true)
frame:SetClampedToScreen(true)
frame:SetFrameStrata("MEDIUM")
frame:SetPoint("TOP", UIParent, "TOP", 0, -74)

local left = frame:CreateTexture(nil, "BACKGROUND")
left:SetTexture(art .. "Pill")
left:SetTexCoord(0, 0.25, 0.25, 0.75)
left:SetPoint("TOPLEFT")
left:SetSize(16, height)

local right = frame:CreateTexture(nil, "BACKGROUND")
right:SetTexture(art .. "Pill")
right:SetTexCoord(0.75, 1, 0.25, 0.75)
right:SetPoint("TOPRIGHT")
right:SetSize(16, height)

local middle = frame:CreateTexture(nil, "BACKGROUND")
middle:SetTexture(art .. "Pill")
middle:SetTexCoord(0.25, 0.75, 0.25, 0.75)
middle:SetPoint("TOPLEFT", left, "TOPRIGHT")
middle:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT")

for _,texture in ipairs({left,middle,right}) do
    GlitterCore:TintArtwork(texture,accent,.10)
end
local button = CreateFrame("Button", nil, frame, "SecureActionButtonTemplate")
button:SetSize(32, 32)
button:SetPoint("LEFT", 5, 0)
button:SetNormalTexture(art .. "Heart")
button:SetHighlightTexture(art .. "Heart", "ADD")
GlitterCore:TintArtwork(button:GetNormalTexture(),accent,.12)
GlitterCore:TintArtwork(button:GetHighlightTexture(),accent,.35)
button:GetHighlightTexture():SetAlpha(0.28)
button:RegisterForClicks("LeftButtonDown", "LeftButtonUp")
button:SetAttribute("type", "macro")
button:SetAttribute("macrotext", hugMacro)

local grip = CreateFrame("Frame", nil, frame)
grip:SetPoint("TOPLEFT", button, "TOPRIGHT")
grip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -8, 0)
grip:EnableMouse(true)
grip:RegisterForDrag("LeftButton")
grip:SetScript("OnDragStart", function()
    if not prefs.lockBadge and not InCombatLockdown() then
        GameTooltip:Hide()
        moving = true
        frame:StartMoving()
    end
end)
grip:SetScript("OnDragStop", function()
    if moving then
        moving = false
        frame:StopMovingOrSizing()
        local x, y = frame:GetCenter()
        local parentX, parentY = UIParent:GetCenter()
        prefs.x, prefs.y = x - parentX, y - parentY
    end
end)

local counter = grip:CreateFontString(nil, "OVERLAY", "GameFontNormal")
counter:SetPoint("LEFT", 4, 0)
counter:SetPoint("RIGHT", -2, 0)
counter:SetJustifyH("LEFT")
counter:SetTextColor(unpack(ink))
GlitterCore:ApplySharedFont(counter,12,"",true)

local sparkle = button:CreateTexture(nil, "OVERLAY")
sparkle:SetTexture(art .. "Sparkle")
sparkle:SetBlendMode("ADD")
GlitterCore:TintArtwork(sparkle,GlitterCore:ThemeColor(2),.25)
sparkle:SetSize(22, 22)
sparkle:SetPoint("CENTER", button, "TOPRIGHT", -5, -6)
sparkle:SetAlpha(0)

local twinkle = sparkle:CreateAnimationGroup()
local fade = twinkle:CreateAnimation("Alpha")
fade:SetFromAlpha(0)
fade:SetToAlpha(1)
fade:SetDuration(0.10)
fade:SetOrder(1)
local fadeOut = twinkle:CreateAnimation("Alpha")
fadeOut:SetFromAlpha(1)
fadeOut:SetToAlpha(0)
fadeOut:SetDuration(0.36)
fadeOut:SetOrder(2)

local function showTooltip(owner)
    GameTooltip:SetOwner(owner, "ANCHOR_BOTTOM")
    GameTooltip:SetText("Glitter Hugs",unpack(accent))
    GameTooltip:AddLine("Click the heart to hug a nearby friendly player.", 1, 1, 1, true)
    if not prefs.lockBadge then
        GameTooltip:AddLine("Drag the counter to move it.",ink[1],ink[2],ink[3],true)
    end
    GameTooltip:AddLine("Resets at local midnight.",ink[1],ink[2],ink[3],true)
    GameTooltip:Show()
end

for _, region in ipairs({button, grip}) do
    region:SetScript("OnEnter", showTooltip)
    region:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
end

local function rollOver()
    local today = date("%Y-%m-%d")
    if today < db.historyStart then
        db.historyStart = today
    end
    if db.day == today then
        return false
    end

    if db.day then
        db.history[db.day] = db.count
    end
    db.day, db.count = today, db.history[today] or 0
    return true
end

local function refreshHistory()
    local today = date("*t")
    today.hour, today.min, today.sec, today.isdst = 12, 0, 0, nil
    local noon = time(today)
    local maximum = 1
    local oldestDay
    for index, row in ipairs(historyWindow.rows) do
        local stamp = noon - (historyPage * daysPerPage + index - 1) * 86400
        local day = date("%Y-%m-%d", stamp)
        oldestDay = day
        row.date:SetText(day == db.day and "Today" or date("%b %d, %Y", stamp))
        row.hugs = nil
        if day >= db.historyStart then
            row.hugs = day == db.day and db.count or db.history[day] or 0
            maximum = math.max(maximum, row.hugs)
        end
    end

    for _, row in ipairs(historyWindow.rows) do
        row.total:SetText(row.hugs == nil and "–" or tostring(row.hugs))
        row.bar:SetShown(row.hugs ~= nil and row.hugs > 0)
        row.bar:SetWidth(math.max(1, (row.hugs or 0) / maximum * 156))
    end
    historyWindow.earlier.paint(oldestDay > db.historyStart,false)
    historyWindow.later.paint(historyPage > 0,false)
    historyWindow.note:SetText(oldestDay < db.historyStart and "– Before tracking began" or "")
end

local function createHistoryWindow()
    historyWindow = CreateFrame("Frame", "GlitterHugsHistoryWindow", UIParent, "BackdropTemplate")
    historyWindow:SetSize(336, 356)
    if prefs.historyX and prefs.historyY then
        historyWindow:SetPoint("CENTER", UIParent, "CENTER", prefs.historyX, prefs.historyY)
    else
        historyWindow:SetPoint("TOPRIGHT", Minimap, "BOTTOMRIGHT", 0, -12)
    end
    historyWindow:SetFrameStrata("DIALOG")
    historyWindow:SetFrameLevel(24)
    historyWindow:SetClampedToScreen(true)
    historyWindow:SetMovable(true)
    historyWindow:EnableMouse(true)
    historyWindow:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    historyWindow:SetBackdropColor(theme[2][1],theme[2][2],theme[2][3],.98)
    historyWindow:SetBackdropBorderColor(accent[1],accent[2],accent[3],1)
    historyWindow:Hide()
    historyWindow:SetScript("OnShow", refreshHistory)
    tinsert(UISpecialFrames, historyWindow:GetName())

    local close = GlitterCore:Button(historyWindow,"×",0,0,28,function() historyWindow:Hide() end,false,26)
    close:ClearAllPoints()
    close:SetPoint("TOPRIGHT",-8,-8)
    local title = historyWindow:CreateFontString(nil, "ARTWORK", "GameFontHighlightLarge")
    title:SetPoint("TOPLEFT", 18, -18)
    title:SetTextColor(unpack(accent))
    GlitterCore:ApplySharedFont(title,nil,nil,true)
    title:SetText("Daily Hug Log")

    local header = CreateFrame("Frame", nil, historyWindow)
    header:SetPoint("TOPLEFT", 8, -8)
    header:SetPoint("BOTTOMRIGHT", historyWindow, "TOPRIGHT", -36, -46)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    local dragging
    local function stopHistoryDrag()
        if not dragging then
            return
        end
        dragging = false
        historyWindow:StopMovingOrSizing()
        local x, y = historyWindow:GetCenter()
        local parentX, parentY = UIParent:GetCenter()
        if x and parentX then
            prefs.historyX, prefs.historyY = x - parentX, y - parentY
            historyWindow:ClearAllPoints()
            historyWindow:SetPoint("CENTER", UIParent, "CENTER", prefs.historyX, prefs.historyY)
        end
    end
    header:SetScript("OnDragStart", function()
        dragging = true
        historyWindow:StartMoving()
    end)
    header:SetScript("OnDragStop", stopHistoryDrag)
    historyWindow:SetScript("OnHide", stopHistoryDrag)

    historyWindow.rows = {}
    for index = 1, daysPerPage do
        local row = CreateFrame("Frame", nil, historyWindow)
        row:SetPoint("TOPLEFT", 18, -52 - (index - 1) * 34)
        row:SetSize(300, 27)

        row.date = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        row.date:SetPoint("LEFT")
        row.date:SetTextColor(unpack(ink))
        GlitterCore:ApplySharedFont(row.date,nil,nil,true)
        local track = row:CreateTexture(nil, "BACKGROUND")
        track:SetColorTexture(accent[1]*.25,accent[2]*.25,accent[3]*.25,.85)
        track:SetPoint("LEFT", 105, 0)
        track:SetSize(156, 12)
        row.bar = row:CreateTexture(nil, "ARTWORK")
        local color=GlitterCore:ThemeColor(index)
        row.bar:SetColorTexture(color[1],color[2],color[3],1)
        row.bar:SetPoint("LEFT", track, "LEFT")
        row.bar:SetHeight(12)
        row.total = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        row.total:SetPoint("RIGHT", -2, 0)
        row.total:SetTextColor(unpack(ink))
        GlitterCore:ApplySharedFont(row.total,nil,nil,true)
        historyWindow.rows[index] = row
    end

    historyWindow.note = historyWindow:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    historyWindow.note:SetPoint("TOPLEFT", 18, -294)
    historyWindow.note:SetTextColor(ink[1]*.75,ink[2]*.75,ink[3]*.75)
    GlitterCore:ApplySharedFont(historyWindow.note,nil,nil,true)
    local function weekButton(label, point, offsetX, delta)
        local nav=GlitterCore:Button(historyWindow,label,0,0,108,function()
            historyPage=historyPage+delta
            refreshHistory()
        end,false,24)
        nav:ClearAllPoints()
        nav:SetPoint(point,offsetX,15)
        return nav
    end
    historyWindow.earlier = weekButton("Earlier", "BOTTOMLEFT", 18, 1)
    historyWindow.later = weekButton("Later", "BOTTOMRIGHT", -18, -1)
    GlitterCore:TrackControllerFrame(historyWindow,false,nil,function() historyWindow:Hide() end)
end

local function toggleHistory()
    if not historyWindow then
        createHistoryWindow()
    end
    if historyWindow:IsShown() then
        historyWindow:Hide()
    else
        historyPage = 0
        historyWindow:Show()
    end
end

local function updateDisplay()
    counter:SetFormattedText("Hugs today: |cff"..hex.."%d|r", db.count)
    if historyWindow and historyWindow:IsShown() then
        refreshHistory()
    end
end

-- Share the existing account-wide daily counter, not a separate bar count.
local function barStats()
    if rollOver() then updateDisplay() end
    return ("Hugs |cff%s%d|r"):format(hex,db.count), {
        ("%d hugs today (account-wide)"):format(db.count),
        "Resets at local midnight."
    }
end

local function countEmote(message)
    if not readable(message) or type(message) ~= "string" then
        return
    end

    -- The native emote event uses first-person text for our own targeted hugs.
    -- The recipient can be displayed as a character name or a roleplay name.
    local text = message:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[%w_]+:", ""):gsub("|r", "")
    if not text:match("^%s*You hug%s+%S") then
        return
    end

    rollOver()
    db.count = db.count + 1
    updateDisplay()
    if (db.count == 1 or db.count % 10 == 0) and not prefs.hideMilestones and UIErrorsFrame then
        UIErrorsFrame:AddMessage(string.format("%d hugs today! The glitter is spreading!", db.count), accent[1],accent[2],accent[3],1)
    end
    if not prefs.hideSparkle then
        twinkle:Stop()
        twinkle:Play()
    end
end

local function openSettings()
    if historyWindow then historyWindow:Hide() end
    GlitterCore:Open("GlitterHugs")
end

local function updateBadgeVisibility()
    if InCombatLockdown() then
        frame:RegisterEvent("PLAYER_REGEN_ENABLED")
    else
        frame:SetShown(not prefs.hideBadge)
    end
end

local function resetBadgePosition()
    if InCombatLockdown() then
        print("|cff"..GlitterCore:ThemeHex().."Glitter Hugs|r  The badge can be moved after combat.")
        return
    end

    prefs.x, prefs.y = nil, nil
    frame:ClearAllPoints()
    frame:SetPoint("TOP", UIParent, "TOP", 0, -74)
end

local function createSettings()
    local panel = GlitterCore:CreatePage("GlitterHugsOptions", 660, 608)
    GlitterCore:Label(panel, "Glitter Hugs", 24, 16, nil, nil, 30)

    local controls = {
        { label = "Show the hug badge", key = "hideBadge", inverted = true, apply = updateBadgeVisibility },
        { label = "Sparkle when a hug is counted", key = "hideSparkle", inverted = true },
        { label = "Celebrate hug milestones", key = "hideMilestones", inverted = true },
        { label = "Lock the hug badge in place", key = "lockBadge" },
    }
    for index, control in ipairs(controls) do
        local item=control
        GlitterCore:Checkbox(panel,item.label,24,68+(index-1)*38,
            function() return (prefs[item.key] == true) ~= (item.inverted == true) end,
            function(checked)
                prefs[item.key] = checked ~= (item.inverted == true)
                if item.apply then item.apply() end
            end)
    end
    GlitterCore:Button(panel,"Reset badge position",24,234,180,resetBadgePosition)

    GlitterCore:Button(panel, "Open hug history", 24, 272, 180, function()
        GlitterCore:Close()
        if historyWindow then historyWindow:Hide() end
        toggleHistory()
    end)
    Suite.character.modules.Hugs = Suite.character.modules.Hugs or {}
    GlitterCore:RegisterModule({
        id="GlitterHugs", name="Glitter Hugs", short="Hugs",
        version=GlitterCore:AddonVersion("GlitterHugs","0.5.0"),
        page=panel, db=Suite.character.modules.Hugs, legacyAngle=db.minimapAngle, legacyHidden=db.hideMinimap,
        barStats=barStats, barOpen=toggleHistory
    })
end

SLASH_GLITTERHUGS1 = "/glitterhugs"
SLASH_GLITTERHUGS2 = "/gh"
SlashCmdList.GLITTERHUGS = function(text)
    if text == "hug" then
        local isPlayer, isFriend, isSelf = UnitIsPlayer("target"), UnitIsFriend("player", "target"),
            UnitIsUnit("player", "target")
        if readable(isPlayer) and readable(isFriend) and readable(isSelf)
            and isPlayer and isFriend and not isSelf then
            C_ChatInfo.PerformEmote("HUG")
        end
    elseif text == "resetpos" then
        resetBadgePosition()
    elseif text == "history" then
        toggleHistory()
    else
        openSettings()
    end
end

local function onEvent(self, event, ...)
    if event == "ADDON_LOADED" then
        if ... ~= addonName then
            return
        end

        Suite.account.hugs = Suite.account.hugs or {}
        db = Suite.account.hugs
        prefs = Suite.character.modules.Hugs
        db.count = db.count or 0
        db.history = db.history or {}
        db.historyStart = db.historyStart or db.day or date("%Y-%m-%d")
        if prefs.x and prefs.y and not InCombatLockdown() then
            frame:ClearAllPoints()
            frame:SetPoint("CENTER", UIParent, "CENTER", prefs.x, prefs.y)
        end
        rollOver()
        updateDisplay()
        C_Timer.NewTicker(2, function()
            if rollOver() then
                updateDisplay()
            end
        end)
        self:RegisterEvent("CHAT_MSG_TEXT_EMOTE")
        createSettings()
        updateBadgeVisibility()
    elseif event == "CHAT_MSG_TEXT_EMOTE" then
        countEmote(...)
    elseif event == "PLAYER_REGEN_ENABLED" then
        self:UnregisterEvent(event)
        updateBadgeVisibility()
    end
end
frame:SetScript("OnEvent",onEvent)
G.initialize=function() onEvent(frame,"ADDON_LOADED",addonName) end

end)
