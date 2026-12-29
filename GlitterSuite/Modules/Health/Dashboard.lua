local _, Suite = ...
Suite:RegisterFile("Health", function(...)
local GlitterCore = Suite.core
local addonName, Health = ...

local theme=GlitterCore:SharedTheme()
local base,ink,accent=theme[2],theme[3],theme[4]
local function mix(k,alpha)
    return {base[1]+(accent[1]-base[1])*k,base[2]+(accent[2]-base[2])*k,base[3]+(accent[3]-base[3])*k,alpha or 1}
end
local panel=mix(.05,.99)
local surface=mix(.14)
local raised=mix(.24)
local border=mix(.42)
local white={ink[1],ink[2],ink[3],1}
local muted=mix(.72)
local pink={accent[1],accent[2],accent[3],1}
local RING_STEPS = 60
local ATLAS_COLUMNS = 8
local ART_PATH = "Interface\\AddOns\\" .. addonName .. "\\Art\\"
local STAR_TILE = RING_STEPS
local SETTING_TILE = RING_STEPS + 1
local GLINT_TILE = RING_STEPS + 2
local SHAPES = {
    { label = "Heart", cleft = true },
    { label = "Circle" },
    { label = "Diamond" },
    { label = "Hexagon" },
}
local OUTER_SIZE = 112
local MIN_SCALE, MAX_SCALE = 0.60, 1.60
local PERIODS = {
    { key = "daily", name = "Daily", range = "Today" },
    { key = "weekly", name = "Weekly", range = "This week · Monday through today" },
    { key = "monthly", name = "Monthly", range = "This calendar month" },
    { key = "lifetime", name = "Lifetime", range = "All recorded days" },
}

local ui = { selected = 1, cards = {}, rows = {}, inputs = {} }

local function fill(parent, color, layer, sublevel)
    local texture = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sublevel)
    texture:SetAllPoints()
    texture:SetColorTexture(unpack(color))
    return texture
end

local function frameSurface(frame, color, edge)
    fill(frame, edge)
    local inside = fill(frame, color, "BACKGROUND", 1)
    inside:ClearAllPoints()
    inside:SetPoint("TOPLEFT", 1, -1)
    inside:SetPoint("BOTTOMRIGHT", -1, 1)
    return inside
end

local function text(parent, font, color, point, x, y)
    local label = parent:CreateFontString(nil, "OVERLAY", font)
    label:SetPoint(point, x, y)
    label:SetTextColor(unpack(color))
    GlitterCore:ApplySharedFont(label,nil,nil,true)
    return label
end

local function button(parent, label, width, height, point, x, y, onClick)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(width, height)
    btn:SetPoint(point, x, y)
    btn:RegisterForClicks("LeftButtonUp")
    local background = frameSurface(btn, surface, border)
    btn:SetScript("OnEnter", function() background:SetColorTexture(unpack(raised)) end)
    btn:SetScript("OnLeave", function() background:SetColorTexture(unpack(surface)) end)
    text(btn, "GameFontHighlightSmall", white, "CENTER", 0, 0):SetText(label)
    btn:SetScript("OnClick", onClick)
    return btn
end

local function setAtlasTile(texture, index)
    local x, y = index % ATLAS_COLUMNS, math.floor(index / ATLAS_COLUMNS)
    local inset = 0.5 / 128
    texture:SetTexCoord((x + inset) / ATLAS_COLUMNS, (x + 1 - inset) / ATLAS_COLUMNS,
        (y + inset) / ATLAS_COLUMNS, (y + 1 - inset) / ATLAS_COLUMNS)
end

local function shapeTexture(parent, size, layer, sublevel)
    local texture = parent:CreateTexture(nil, layer, nil, sublevel)
    texture:SetSize(size, size)
    texture:SetPoint("CENTER")
    return texture
end

local function makeGlint(parent)
    local texture = shapeTexture(parent, 35, "ARTWORK", 2)
    texture:SetBlendMode("ADD")
    texture:SetAlpha(0)

    local twinkle = texture:CreateAnimationGroup()
    local fadeIn = twinkle:CreateAnimation("Alpha")
    fadeIn:SetOrder(1)
    fadeIn:SetFromAlpha(0)
    fadeIn:SetToAlpha(1)
    fadeIn:SetDuration(0.10)
    local fadeOut = twinkle:CreateAnimation("Alpha")
    fadeOut:SetOrder(2)
    fadeOut:SetFromAlpha(1)
    fadeOut:SetToAlpha(0)
    fadeOut:SetDuration(0.58)
    return texture, twinkle
end

local function addRing(parent, size)
    local track = shapeTexture(parent, size, "BACKGROUND", 1)

    local progress = shapeTexture(parent, size, "ARTWORK")
    progress:Hide()
    local star = shapeTexture(parent, 15, "OVERLAY")
    local glint, twinkle = makeGlint(parent)
    return { texture = progress, track = track, size = size, lit = 0,
        star = star, glint = glint, twinkle = twinkle }
end

local function updateRing(ring, progress)
    local lit = math.min(RING_STEPS, math.floor(progress * RING_STEPS))
    if lit == ring.lit then return end
    if lit > 0 then
        setAtlasTile(ring.texture, lit - 1)
        ring.texture:Show()
    else
        ring.texture:Hide()
    end
    ring.lit = lit
end

local function setShapeTexture(texture, shape, size, tile)
    -- The heart's inner outlines need a slightly lower center to clear the cleft.
    local y = shape.cleft and 5 - math.max(0, OUTER_SIZE - size) * 12 / 128 or 0
    texture:ClearAllPoints()
    texture:SetPoint("CENTER", 0, y)
    texture:SetTexture(ART_PATH .. shape.label .. "Atlas.tga")
    setAtlasTile(texture, tile)
end

local function setHudShape(state, shape)
    state.shape = shape.label
    setShapeTexture(ui.setting, shape, 124, SETTING_TILE)
    local atlas = ART_PATH .. shape.label .. "Atlas.tga"
    for i, ring in ipairs(ui.rings) do
        setShapeTexture(ring.track, shape, ring.size, RING_STEPS - 1)
        setShapeTexture(ring.texture, shape, ring.size, math.max(0, ring.lit - 1))
        local x, y = (i - 2) * 14, shape.cleft and 3 or 0
        ring.star:ClearAllPoints()
        ring.star:SetPoint("CENTER", x, y)
        ring.star:SetTexture(atlas)
        setAtlasTile(ring.star, STAR_TILE)
        ring.glint:ClearAllPoints()
        ring.glint:SetPoint("CENTER", x, y)
        ring.glint:SetTexture(atlas)
        setAtlasTile(ring.glint, GLINT_TILE)
    end
end

local function updateStar(ring, color, complete, sameDay)
    if ring.complete == complete then return end
    if complete then
        local r, g, b = unpack(color)
        ring.star:SetVertexColor(r, g, b, 1)
        if sameDay and ring.complete == false then
            ring.twinkle:Stop()
            ring.twinkle:Play()
        end
    else
        ring.twinkle:Stop()
        ring.star:SetVertexColor(color[1],color[2],color[3],0.48)
    end
    ring.complete = complete
end

local function applyPalette(palette)
    ui.palette = palette
    GlitterCore:TintArtwork(ui.setting,theme[4],.20)
    for i, color in ipairs(palette.colors) do
        local r, g, b = unpack(color)
        local ring, card = ui.rings[i], ui.cards[i]
        for _,texture in ipairs({ring.track,ring.texture,ring.glint,ring.star}) do
            if texture.SetDesaturated then texture:SetDesaturated(true) end
        end
        ring.track:SetVertexColor(r * 0.34, g * 0.34, b * 0.34)
        ring.texture:SetVertexColor(r, g, b)
        ring.glint:SetVertexColor(r, g, b)
        ring.star:SetVertexColor(r,g,b,ring.complete and 1 or .48)
        card.title:SetTextColor(r, g, b)
        card.status:SetTextColor(r, g, b)
        card.progress:SetColorTexture(r, g, b, 1)
        ui.goalLabels[i]:SetTextColor(r, g, b)
    end
end

local function setHudScale(state, scale)
    state.scale = scale
    local x = type(state.x) == "number" and state.x or 280
    local y = type(state.y) == "number" and state.y or 170
    ui.hud:SetScale(scale)
    ui.hud:ClearAllPoints()
    ui.hud:SetPoint("CENTER", UIParent, "CENTER", x / scale, y / scale)
end

local function targetText(metric, goal)
    if metric.key == "explore" and goal == 1 then return "1 area" end
    return ("%g %s"):format(goal, metric.unit)
end

local function toggleDashboard()
    if ui.dashboard:IsShown() then
        ui.dashboard:Hide()
    else
        ui.dashboard:Show()
        Health.Refresh()
    end
end

local function openSettings()
    ui.dashboard:Hide()
    GlitterCore:Open("GlitterHealth")
end

local function setHudVisible(state, visible)
    state.hidden = not visible
    ui.hud:SetShown(visible)
end

local function makeHUD(state)
    local hud = CreateFrame("Button", nil, UIParent)
    ui.hud = hud
    hud:SetSize(116, 124)
    hud:SetFrameStrata("MEDIUM")
    hud:SetMovable(true)
    hud:SetClampedToScreen(true)
    hud:RegisterForDrag("RightButton")
    hud:RegisterForClicks("LeftButtonUp")
    local scale = tonumber(state.scale)
    setHudScale(state, scale and scale >= MIN_SCALE and scale <= MAX_SCALE and scale or 1)

    ui.rings = {}
    ui.setting = shapeTexture(hud, 124, "BACKGROUND", 0)
    for i in ipairs(Health.metrics) do
        ui.rings[i] = addRing(hud, OUTER_SIZE - (i - 1) * 16)
    end
    local chosen = SHAPES[1]
    for _, shape in ipairs(SHAPES) do
        if shape.label == state.shape then chosen = shape end
    end
    setHudShape(state, chosen)
    setHudVisible(state, not state.hidden)

    local dragging = false
    hud:SetScript("OnDragStart", function(self)
        if state.locked then return end
        dragging = true
        self:StartMoving()
    end)
    local function stopDrag(self)
        if not dragging then return end
        dragging = false
        self:StopMovingOrSizing()
        local x, y = self:GetCenter()
        local parentX, parentY = UIParent:GetCenter()
        if x and y and parentX and parentY then
            state.x, state.y = x * state.scale - parentX, y * state.scale - parentY
        end
    end
    hud:SetScript("OnDragStop", stopDrag)
    hud:SetScript("OnHide", stopDrag)
    hud:SetScript("OnClick", toggleDashboard)
    hud:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine(Health.title, unpack(pink))
        local day = Health.Today()
        local finished = 0
        for i, metric in ipairs(Health.metrics) do
            local value, goal, progress = Health.Progress(day, metric)
            if progress >= 1 then finished = finished + 1 end
            local r, g, b = unpack(ui.palette.colors[i])
            GameTooltip:AddDoubleLine(metric.label, metric.format(value) .. " / " .. targetText(metric, goal),
                r, g, b, unpack(white, 1, 3))
        end
        GameTooltip:AddLine(("%d of 3 goals closed"):format(finished), unpack(pink))
        GameTooltip:AddLine(state.locked and "Left click to open. Tracker position locked."
            or "Left click to open. Right drag to move.", unpack(muted))
        GameTooltip:Show()
    end)
    hud:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function makeCard(parent, metric, index)
    local card = CreateFrame("Button", nil, parent)
    card:SetSize(144, 85)
    card:SetPoint("TOPLEFT", 22 + (index - 1) * 156, -77)
    card:RegisterForClicks("LeftButtonUp")
    card.background = frameSurface(card, surface, border)
    card.title = text(card, "GameFontHighlightSmall", white, "TOPLEFT", 12, -10)
    card.title:SetText(metric.label)
    card.value = text(card, "GameFontNormalLarge", white, "TOPLEFT", 12, -26)
    card.target = text(card, "GameFontHighlightSmall", muted, "BOTTOMLEFT", 12, 19)
    card.status = text(card, "GameFontHighlightSmall", white, "TOPRIGHT", -12, -10)
    local track = CreateFrame("Frame", nil, card)
    track:SetSize(120, 3)
    track:SetPoint("BOTTOMLEFT", 12, 10)
    fill(track, border)
    card.progress = track:CreateTexture(nil, "ARTWORK")
    card.progress:SetPoint("LEFT")
    card.progress:SetHeight(3)
    card:SetScript("OnClick", function()
        ui.selected = index
        Health.Refresh()
    end)
    return card
end

local function makeHistoryRow(parent, index)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(456, 21)
    row:SetPoint("TOPLEFT", 22, -222 - (index - 1) * 22)
    row.label = text(row, "GameFontHighlightSmall", index == 7 and pink or muted, "LEFT", 0, 0)
    row.value = text(row, "GameFontHighlightSmall", white, "RIGHT", 0, 0)

    local track = CreateFrame("Frame", nil, row)
    track:SetPoint("LEFT", 78, 0)
    track:SetSize(214, 6)
    fill(track, surface)
    row.bar = track:CreateTexture(nil, "ARTWORK")
    row.bar:SetPoint("LEFT")
    row.bar:SetHeight(6)
    return row
end

local function showGoalEditor()
    local goals = Health.GetGoals()
    for _, metric in ipairs(Health.metrics) do
        local input = ui.inputs[metric.key]
        input:SetText(("%g"):format(goals[metric.key]))
        input:ClearFocus()
    end
    ui.goalError:SetText("")
    ui.goals:Show()
end

local function saveGoals()
    local values = {}
    for _, metric in ipairs(Health.metrics) do
        values[metric.key] = tonumber(ui.inputs[metric.key]:GetText())
    end
    local ok, message = Health.SetGoals(values)
    if not ok then
        ui.goalError:SetText(message)
        return
    end
    ui.goals:Hide()
    Health.Refresh()
end

local function makeGoals(parent)
    local editor = CreateFrame("Frame", nil, parent)
    editor:SetAllPoints()
    editor:SetFrameLevel(parent:GetFrameLevel() + 10)
    editor:EnableMouse(true)
    frameSurface(editor, panel, border)

    text(editor, "GameFontNormalLarge", white, "TOPLEFT", 22, -22):SetText("Daily goals")
    text(editor, "GameFontHighlightSmall", muted, "TOPLEFT", 22, -50)
        :SetText("Changes apply to today and future days.")

    ui.goalLabels = {}
    for i, metric in ipairs(Health.metrics) do
        local y = -104 - (i - 1) * 64
        ui.goalLabels[i] = text(editor, "GameFontHighlight", white, "TOPLEFT", 24, y)
        ui.goalLabels[i]:SetText(metric.label)
        text(editor, "GameFontHighlightSmall", muted, "TOPLEFT", 24, y - 20):SetText(metric.detail)
        local input = CreateFrame("EditBox", nil, editor, "InputBoxTemplate")
        input:SetSize(76, 28)
        input:SetPoint("TOPRIGHT", -85, y + 4)
        input:SetAutoFocus(false)
        GlitterCore:ApplySharedFont(input,nil,nil,true)
        input:SetMaxLetters(9)
        input:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
        input:SetScript("OnEnterPressed", saveGoals)
        input:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        ui.inputs[metric.key] = input
        text(editor, "GameFontHighlightSmall", muted, "TOPLEFT", 420, y):SetText(metric.unit)
    end

    ui.goalError = text(editor, "GameFontHighlightSmall", pink, "BOTTOMLEFT", 22, 83)
    button(editor, "Back", 80, 28, "BOTTOMLEFT", 22, 24, function() editor:Hide() end)
    button(editor, "Save goals", 112, 28, "BOTTOMRIGHT", -22, 24, saveGoals)
    editor:Hide()
    return editor
end

local function registerSettings(hudState)
    local page = GlitterCore:CreatePage("GlitterHealthOptions", 660, 608)
    local function heading(value, y)
        local t = GlitterCore:Label(page, value, 24, y, "GameFontNormalLarge",nil,y==16 and 30 or 20)
        if y~=16 then t:SetTextColor(unpack(GlitterCore.settingsPalette.accent)) end
    end
    local function cycle(y, title, options, keyField, labelField, get, apply)
        local b
        local function sync()
            for _, option in ipairs(options) do
                if option[keyField] == get() then
                    b:SetText(title .. ": " .. option[labelField])
                    return
                end
            end
        end
        b = GlitterCore:Button(page, "", 24, y, 350, function()
            local index = 1
            for i, option in ipairs(options) do if option[keyField] == get() then index = i break end end
            apply(options[index % #options + 1])
            sync()
        end)
        b:SetScript("OnShow", sync)
        sync()
    end
    heading("Glitter Health", 16)
    GlitterCore:Button(page, "Open activity dashboard", 24, 52, 350, function()
        GlitterCore:Close()
        ui.dashboard:Show()
        Health.Refresh()
    end)
    heading("Activity HUD", 100)
    cycle(132, "HUD shape", SHAPES, "label", "label", function() return hudState.shape end,
        function(shape) setHudShape(hudState, shape) end)
    local size = GlitterCore:Label(page, "", 24, 182)
    local function syncSize() size:SetText(("HUD size: %d%%"):format(math.floor(hudState.scale*100+.5))) end
    local function changeSize(amount)
        setHudScale(hudState, math.max(MIN_SCALE, math.min(MAX_SCALE, hudState.scale + amount)))
        syncSize()
    end
    GlitterCore:Button(page, "-", 230, 174, 64, function() changeSize(-.05) end)
    GlitterCore:Button(page, "+", 310, 174, 64, function() changeSize(.05) end)
    page:SetScript("OnShow", syncSize)
    syncSize()
    GlitterCore:Checkbox(page, "Show tracker", 24, 216, function() return not hudState.hidden end,
        function(visible) setHudVisible(hudState, visible) end)
    GlitterCore:Checkbox(page, "Lock tracker position", 24, 252, function() return hudState.locked end,
        function(locked) hudState.locked = locked end)
    heading("Activity tracking", 304)
    GlitterCore:Checkbox(page, "Track activity", 24, 338, Health.TrackingEnabled, Health.SetTracking)
    GlitterCore:Checkbox(page, "Celebrate closed rings", 24, 374, Health.CelebrationsEnabled, Health.SetCelebrations)
    GlitterCore:RegisterModule({
        id="GlitterHealth", name="Glitter Health", short="Health",
        version=GlitterCore:AddonVersion("GlitterHealth","2.2.0"),
        page=page, db=Suite.character.modules.Health, legacyAngle=hudState.minimapAngle,
        barStats=Health.BarStats, barOpen=toggleDashboard
    })
end

local function activityTime(seconds)
    local hours = math.floor(seconds / 3600)
    local minutes = math.floor(seconds / 60) % 60
    return hours > 0 and ("%d h %02d min"):format(hours, minutes)
        or ("%d min %02d sec"):format(minutes, math.floor(seconds) % 60)
end

local function refreshWellbeing()
    local period = PERIODS[ui.period]
    local totals = Health.WellbeingTotals(period.key)
    local jumps = (Health.jumpTracking or totals.jumps > 0) and tostring(totals.jumps) or "Unavailable"
    ui.wellbeingRange:SetText(period.range)
    ui.wellbeingValues[1]:SetText(Health.metrics[1].format(totals.move))
    ui.wellbeingValues[2]:SetText(activityTime(totals.exercise))
    ui.wellbeingValues[3]:SetText(totals.explore)
    ui.wellbeingValues[4]:SetText(totals.steps)
    ui.wellbeingValues[5]:SetText(jumps)
    ui.wellbeingValues[6]:SetText(totals.closed)
    for i = 1, 3 do
        ui.wellbeingLabels[i]:SetTextColor(unpack(ui.palette.colors[i]))
    end
end

local function makeCSVExport(parent)
    local view = CreateFrame("Frame", nil, parent)
    view:SetAllPoints()
    view:SetFrameLevel(parent:GetFrameLevel() + 10)
    view:EnableMouse(true)
    frameSurface(view, panel, border)

    text(view, "GameFontNormalHuge", white, "TOPLEFT", 22, -20):SetText("Export CSV")
    local summary = text(view, "GameFontHighlightSmall", muted, "TOPLEFT", 22, -54)
    text(view, "GameFontHighlightSmall", white, "TOPLEFT", 22, -74)
        :SetText("Copy the selected text into a .csv file, or paste it into a spreadsheet.")

    local field = CreateFrame("Frame", nil, view)
    field:SetPoint("TOPLEFT", 22, -101)
    field:SetPoint("BOTTOMRIGHT", -22, 68)
    frameSurface(field, surface, border)
    local scroll = CreateFrame("ScrollFrame", nil, field, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 9, -9)
    scroll:SetPoint("BOTTOMRIGHT", -28, 9)
    local box = CreateFrame("EditBox", nil, scroll)
    box:SetWidth(419)
    box:SetMultiLine(true)
    box:SetAutoFocus(false)
    box:SetMaxLetters(0)
    box:SetFontObject(ChatFontNormal)
    GlitterCore:ApplySharedFont(box,nil,nil,true)
    box:SetTextColor(unpack(white))
    scroll:SetScrollChild(box)

    local csv = ""
    local function selectAll()
        box:SetFocus()
        box:HighlightText()
    end
    box:SetScript("OnEscapePressed", function() view:Hide() end)
    box:SetScript("OnTextChanged", function(self, userInput)
        if userInput then
            self:SetText(csv)
            self:HighlightText()
        end
    end)
    view:SetScript("OnHide", function() box:ClearFocus() end)
    parent:HookScript("OnHide", function() view:Hide() end)
    button(view, "Back", 80, 28, "BOTTOMLEFT", 22, 22, function() view:Hide() end)
    button(view, "Select all", 92, 28, "BOTTOMRIGHT", -22, 22, selectAll)
    view:Hide()

    return function()
        local period = PERIODS[ui.period]
        local days
        csv, days = Health.ExportCSV(period.key)
        summary:SetText(("%s  ·  %d recorded %s"):format(period.name, days, days == 1 and "day" or "days"))
        box:SetText(csv)
        view:Show()
        box:SetCursorPosition(0)
        scroll:SetVerticalScroll(0)
        selectAll()
    end
end

local function makeWellbeingPage(parent, title)
    local view = CreateFrame("Frame", nil, parent)
    view:SetAllPoints()
    view:SetFrameLevel(parent:GetFrameLevel() + 10)
    view:EnableMouse(true)
    frameSurface(view, panel, border)
    text(view, "GameFontNormalHuge", white, "TOPLEFT", 22, -20):SetText(title)
    button(view, "Back", 80, 28, "BOTTOMLEFT", 22, 22, function() view:Hide() end)
    parent:HookScript("OnHide", function() view:Hide() end)
    view:Hide()
    return view
end

local function makeAdventureRecap(parent)
    local view = makeWellbeingPage(parent, "Adventure Recap")
    text(view, "GameFontHighlightSmall", muted, "TOPLEFT", 22, -52):SetText("Since you logged in")
    local values = {}
    for i, name in ipairs({ "Distance", "Exercise time", "Estimated steps", "Jumps" }) do
        local card = CreateFrame("Frame", nil, view)
        card:SetSize(222, 54)
        card:SetPoint("TOPLEFT", 22 + (i - 1) % 2 * 234, -75 - math.floor((i - 1) / 2) * 62)
        frameSurface(card, surface, border)
        text(card, "GameFontHighlightSmall", muted, "TOPLEFT", 12, -8):SetText(name)
        values[i] = text(card, "GameFontNormalLarge", white, "TOPLEFT", 12, -25)
    end

    local places = text(view, "GameFontHighlight", pink, "TOPLEFT", 22, -208)
    local scroll = CreateFrame("ScrollFrame", nil, view, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 22, -231)
    scroll:SetPoint("BOTTOMRIGHT", -45, 65)
    local list = CreateFrame("Frame", nil, scroll)
    list:SetSize(422, 1)
    local names = text(list, "GameFontHighlightSmall", white, "TOPLEFT", 0, -3)
    names:SetPoint("TOPRIGHT", -6, -3)
    names:SetJustifyH("LEFT")
    names:SetSpacing(6)
    scroll:SetScrollChild(list)

    local displayed, displayedCount
    local function refresh()
        if not view:IsShown() then return end
        local adventure = Health.Adventure()
        if not adventure then return end
        values[1]:SetText(Health.metrics[1].format(adventure.move))
        values[2]:SetText(activityTime(adventure.exercise))
        values[3]:SetText(Health.EstimatedSteps(adventure))
        values[4]:SetText(Health.jumpTracking and adventure.jumps or "Unavailable")
        local count = #adventure.areas
        if displayed == adventure and displayedCount == count then return end
        displayed, displayedCount = adventure, count
        places:SetText(("Areas visited  ·  %d"):format(count))
        local labels = {}
        for i, key in ipairs(adventure.areas) do labels[i] = Health.AreaLabel(key) end
        names:SetText(count == 0 and "No outdoor areas recorded this session yet." or table.concat(labels, "\n"))
        list:SetHeight(math.max(18, names:GetStringHeight() + 8))
    end
    return function()
        view:Show()
        scroll:SetVerticalScroll(0)
        refresh()
    end, refresh
end

local function makeBadges(parent)
    local view = makeWellbeingPage(parent, "Milestone Badges")
    local summary = text(view, "GameFontHighlightSmall", muted, "TOPLEFT", 22, -52)
    local scroll = CreateFrame("ScrollFrame", nil, view, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 22, -76)
    scroll:SetPoint("BOTTOMRIGHT", -46, 64)
    local list = CreateFrame("Frame", nil, scroll)
    local rowHeight, gap = 74, 8
    list:SetSize(432, #Health.badges * (rowHeight + gap) - gap)
    scroll:SetScrollChild(list)
    local cards = {}
    for i, badge in ipairs(Health.badges) do
        local card = CreateFrame("Frame", nil, list)
        card:SetSize(432, rowHeight)
        card:SetPoint("TOPLEFT", 0, -(i - 1) * (rowHeight + gap))
        frameSurface(card, surface, border)
        local icon = shapeTexture(card, 39, "ARTWORK")
        icon:ClearAllPoints()
        icon:SetPoint("LEFT", 11, 0)
        icon:SetTexture(ART_PATH .. "CircleAtlas.tga")
        setAtlasTile(icon, STAR_TILE)
        if icon.SetDesaturated then icon:SetDesaturated(true) end
        text(card, "GameFontNormalLarge", white, "TOPLEFT", 61, -12):SetText(badge.name)
        text(card, "GameFontHighlightSmall", muted, "TOPLEFT", 61, -37):SetText(badge.detail)
        local track = card:CreateTexture(nil, "ARTWORK")
        track:SetSize(357, 3)
        track:SetPoint("BOTTOMLEFT", 61, 11)
        track:SetColorTexture(unpack(border))
        local bar = card:CreateTexture(nil, "ARTWORK", nil, 1)
        bar:SetHeight(3)
        bar:SetPoint("LEFT", track, "LEFT")
        bar:SetColorTexture(pink[1],pink[2],pink[3],1)
        cards[i] = { icon = icon, bar = bar, status = text(card, "GameFontHighlightSmall", pink, "TOPRIGHT", -14, -18) }
    end
    local function refresh()
        if not view:IsShown() then return end
        local earnedCount = 0
        for i, badge in ipairs(Health.badges) do
            local progress, earned = Health.BadgeProgress(badge)
            local card = cards[i]
            if earned then earnedCount = earnedCount + 1 end
            local suffix = badge.unit and " " .. badge.unit or ""
            card.status:SetText(earned and "Earned" or ("%d / %d%s"):format(progress, badge.goal, suffix))
            card.icon:SetVertexColor(pink[1],pink[2],pink[3],earned and 1 or 0.32)
            if progress > 0 then card.bar:SetWidth(math.max(1, 357 * progress / badge.goal)) end
            card.bar:SetShown(progress > 0)
        end
        summary:SetText(("%d of %d earned"):format(earnedCount, #Health.badges))
    end
    return function()
        view:Show()
        scroll:SetVerticalScroll(0)
        refresh()
    end, refresh
end

local function makeWellbeing(parent)
    local view = CreateFrame("Frame", nil, parent)
    view:SetAllPoints()
    view:SetFrameLevel(parent:GetFrameLevel() + 10)
    view:EnableMouse(true)
    frameSurface(view, panel, border)

    text(view, "GameFontNormalHuge", white, "TOPLEFT", 22, -20):SetText("Wellbeing")
    ui.period = 1
    local tabs = {}
    for i, period in ipairs(PERIODS) do
        tabs[i] = button(view, period.name, 105, 26, "TOPLEFT", 22 + (i - 1) * 117, -61, function()
            ui.period = i
            for index, tab in ipairs(tabs) do tab:SetAlpha(index == i and 1 or 0.72) end
            refreshWellbeing()
        end)
        tabs[i]:SetAlpha(i == ui.period and 1 or 0.72)
    end

    ui.wellbeingRange = text(view, "GameFontHighlightSmall", muted, "TOPLEFT", 22, -103)
    ui.wellbeingValues, ui.wellbeingLabels = {}, {}
    local names = { "Distance", "Exercise time", "Area visits", "Estimated steps", "Jumps", "Goals closed" }
    for i, name in ipairs(names) do
        local card = CreateFrame("Frame", nil, view)
        card:SetSize(222, 70)
        card:SetPoint("TOPLEFT", 22 + (i - 1) % 2 * 234, -128 - math.floor((i - 1) / 2) * 81)
        frameSurface(card, surface, border)
        ui.wellbeingLabels[i] = text(card, "GameFontHighlightSmall", muted, "TOPLEFT", 14, -12)
        ui.wellbeingLabels[i]:SetText(name)
        ui.wellbeingValues[i] = text(card, "GameFontNormalLarge", white, "TOPLEFT", 14, -34)
    end

    local openRecap, refreshRecap = makeAdventureRecap(view)
    local openBadges, refreshBadges = makeBadges(view)
    ui.refreshRecap, ui.refreshBadges = refreshRecap, refreshBadges
    button(view, "Back", 78, 28, "BOTTOMLEFT", 22, 22, function() view:Hide() end)
    button(view, "Adventure Recap", 124, 28, "BOTTOMLEFT", 109, 22, openRecap)
    button(view, "Milestone Badges", 125, 28, "BOTTOMLEFT", 241, 22, openBadges)
    text(view, "GameFontHighlightSmall", muted, "BOTTOMLEFT", 22, 59)
        :SetText("Each named area counts once per day.")
    button(view, "Export CSV", 104, 28, "BOTTOMRIGHT", -22, 22, makeCSVExport(view))
    view:Hide()
    return view
end

local function makeDashboard()
    local dash = CreateFrame("Frame", "GlitterHealthDashboard", UIParent)
    dash:SetSize(500, 435)
    dash:SetPoint("CENTER")
    dash:SetFrameStrata("DIALOG")
    dash:SetClampedToScreen(true)
    dash:SetMovable(true)
    dash:EnableMouse(true)
    dash:RegisterForDrag("LeftButton")
    dash:SetScript("OnDragStart", dash.StartMoving)
    dash:SetScript("OnDragStop", dash.StopMovingOrSizing)
    frameSurface(dash, panel, border)
    dash:Hide()
    table.insert(UISpecialFrames, "GlitterHealthDashboard")

    text(dash, "GameFontNormalHuge", white, "TOPLEFT", 22, -20):SetText(Health.title)
    ui.summary = text(dash, "GameFontHighlightSmall", muted, "TOPLEFT", 23, -50)
    button(dash, "×", 28, 26, "TOPRIGHT", -22, -21, function() dash:Hide() end)
    button(dash, "HUD settings", 100, 26, "TOPRIGHT", -58, -21, openSettings)

    for i, metric in ipairs(Health.metrics) do
        ui.cards[i] = makeCard(dash, metric, i)
    end

    ui.historyTitle = text(dash, "GameFontNormal", white, "TOPLEFT", 22, -181)
    ui.historyDetail = text(dash, "GameFontHighlightSmall", muted, "TOPLEFT", 22, -200)
    for i = 1, 7 do ui.rows[i] = makeHistoryRow(dash, i) end

    local divider = dash:CreateTexture(nil, "ARTWORK")
    divider:SetSize(456, 1)
    divider:SetPoint("BOTTOMLEFT", 22, 61)
    divider:SetColorTexture(unpack(border))
    ui.extras = text(dash, "GameFontHighlightSmall", muted, "BOTTOMLEFT", 22, 32)
    ui.goals = makeGoals(dash)
    ui.wellbeing = makeWellbeing(dash)
    dash:SetScript("OnHide", function()
        ui.goals:Hide()
        ui.wellbeing:Hide()
    end)
    button(dash, "Wellbeing", 92, 28, "BOTTOMRIGHT", -134, 22, function()
        ui.wellbeing:Show()
        refreshWellbeing()
    end)
    button(dash, "Daily goals", 104, 28, "BOTTOMRIGHT", -22, 22, showGoalEditor)
    GlitterCore:TrackControllerFrame(dash,false,nil,function() dash:Hide() end)
    return dash
end

function Health.BuildUI(hudState)
    ui.dashboard = makeDashboard()
    makeHUD(hudState)
    applyPalette({colors=theme.ringColors})
    registerSettings(hudState)
    SLASH_GLITTERHEALTH1 = "/glitterhealth"
    SlashCmdList.GLITTERHEALTH = function(message)
        if message and message:match("^%s*settings%s*$") then
            openSettings()
        else
            toggleDashboard()
        end
    end
end

-- One reusable, non-interactive celebration; no Glitter Bomb alert dependency.
local celebration, celebrationText
local function celebrate(finished)
    if not Health.CelebrationsEnabled() then return end
    if not celebration then
        celebration = CreateFrame("Frame", nil, UIParent)
        celebration:SetSize(330, 68)
        celebration:SetPoint("TOP", UIParent, "TOP", 0, -88)
        celebration:SetFrameStrata("DIALOG")
        celebration:EnableMouse(false)
        frameSurface(celebration, panel, border)
        text(celebration, "GameFontNormalLarge", pink, "TOP", 0, -12):SetText("Activity goal reached!")
        celebrationText = text(celebration, "GameFontHighlight", white, "BOTTOM", 0, 13)
        celebration:SetScript("OnUpdate", function(self, elapsed)
            self.remaining = self.remaining - elapsed
            if self.remaining <= 0 then self:Hide() end
        end)
    end
    celebrationText:SetText(("%d/3 rings closed! Tiny victory wiggle!"):format(finished))
    celebration.remaining = 5
    celebration:Show()
end

function Health.Refresh()
    local day = Health.Today()
    local sameDay = ui.displayDay == day
    ui.displayDay = day
    local finished = 0
    local visible = ui.dashboard:IsShown()

    for i, metric in ipairs(Health.metrics) do
        local value, goal, progress = Health.Progress(day, metric)
        local ring, complete = ui.rings[i], progress >= 1
        if complete then finished = finished + 1 end
        updateRing(ring, progress)
        updateStar(ring, ui.palette.colors[i], complete, sameDay)
        if visible then
            local card = ui.cards[i]
            card.value:SetText(metric.format(value))
            card.target:SetText("Goal " .. targetText(metric, goal))
            card.status:SetText(complete and "Closed" or "")
            if progress > 0 then
                card.progress:SetWidth(math.max(1, 120 * math.min(1, progress)))
                card.progress:Show()
            else
                card.progress:Hide()
            end
            card.background:SetColorTexture(unpack(i == ui.selected and raised or surface))
        end
    end
    if sameDay and ui.finished and finished > ui.finished then celebrate(finished) end
    ui.finished = finished
    Health.UpdateBadges(day, finished)
    if not visible then return end

    ui.summary:SetText(("Today  ·  %d of 3 rings closed"):format(finished))
    local metric = Health.metrics[ui.selected]
    ui.historyTitle:SetText(metric.label .. " · Last 7 days")
    local r, g, b = unpack(ui.palette.colors[ui.selected])
    ui.historyTitle:SetTextColor(r, g, b)
    ui.historyDetail:SetText(metric.detail)

    for i, entry in ipairs(Health.History()) do
        local row = ui.rows[i]
        row.label:SetText(entry.label)
        local amount, goal, progress = Health.Progress(entry.day, metric)
        row.value:SetText(entry.day and (metric.format(amount) .. " / " .. targetText(metric, goal)) or "–")
        if progress > 0 then
            row.bar:SetColorTexture(r, g, b, 1)
            row.bar:SetWidth(math.max(1, 214 * math.min(1, progress)))
            row.bar:Show()
        else
            row.bar:Hide()
        end
    end

    local steps = Health.EstimatedSteps(day)
    local jumps = Health.jumpTracking and ("%d jumps"):format(day.jumps) or "Jump tracking unavailable"
    ui.extras:SetText(("%d estimated steps  ·  %s"):format(steps, jumps))
    if ui.wellbeing:IsShown() then
        refreshWellbeing()
        ui.refreshRecap()
        ui.refreshBadges()
    end
end

end)
