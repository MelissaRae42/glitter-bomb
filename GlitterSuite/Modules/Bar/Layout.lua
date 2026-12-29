local _, Suite = ...
Suite:RegisterFile("Bar", function(...)
local GlitterCore = Suite.core
local _, G = ...

-- End caps can extend below the action bar or stay anchored to the display.
-- Remember only offsets we applied, and respect later anchor changes by other UIs.
local function endCaps()
    local moved = {}
    local function restore()
        for cap, points in pairs(moved) do
            if cap:GetNumPoints() == #points then
                local unchanged = true
                for i, p in ipairs(points) do
                    local a, r, b, x, y = cap:GetPoint(i)
                    if a ~= p[1] or r ~= p[2] or b ~= p[3] or x ~= p[4] or math.abs(y-p[6]) > .01 then
                        unchanged = false
                        break
                    end
                end
                if unchanged then
                    for _,p in ipairs(points) do cap:SetPoint(p[1],p[2],p[3],p[4],p[5]) end
                end
            end
            moved[cap] = nil
        end
    end
    local function lift(cap, edge)
        if not cap or moved[cap] or not cap.GetBottom or not cap:IsShown() then return end
        local bottom = cap:GetBottom()
        if not bottom then return end
        local parent = cap:GetParent()
        local scale = cap.GetEffectiveScale and cap:GetEffectiveScale() or parent:GetEffectiveScale()
        local delta = edge / scale - bottom
        if delta <= .01 then return end
        local points = {}
        for i=1,cap:GetNumPoints() do
            local a,r,b,x,y = cap:GetPoint(i)
            if not a or not y then return end
            points[i] = {a,r,b,x,y,y+delta}
        end
        if #points==0 then return end
        moved[cap]=points
        for _,p in ipairs(points) do cap:SetPoint(p[1],p[2],p[3],p[4],p[6]) end
    end
    local function fit(bar)
        local top = bar:GetTop()
        if not top then return end
        local edge = top * bar:GetEffectiveScale()
        local caps = MainActionBar and MainActionBar.EndCaps
        local art = MainMenuBarArtFrame
        for _,side in ipairs({"Left","Right"}) do
            local key=side.."EndCap"
            lift(caps and caps[key],edge)
            lift(MainActionBar and MainActionBar[key],edge)
            lift(art and art[key],edge)
            lift(_G["MainMenuBar"..key],edge)
        end
    end
    return restore,fit
end

-- Reserve one strip in UI coordinates. Rebuild from the screen edges
-- every time so scale changes and repeated switches never stack offsets.
function G.DockBar(bar, settings)
    local events = CreateFrame("Frame")
    local restore,fit=endCaps()
    local revision=0
    local away
    local function apply()
        if InCombatLockdown() then
            events:RegisterEvent("PLAYER_REGEN_ENABLED")
            return
        end
        events:UnregisterEvent("PLAYER_REGEN_ENABLED")
        revision=revision+1
        restore()
        -- AFK overlays can follow UIParent even while UIParent itself is hidden.
        -- Only toggle our bar. The overlay owns the visibility of its parent.
        away = not not UnitIsAFK("player")
        if away then bar:Hide() end
        local height = away and 0 or bar:GetHeight()
        local bottom = settings.bottom
        local edge = bottom and "BOTTOM" or "TOP"
        local outside = bottom and "TOP" or "BOTTOM"

        UIParent:ClearAllPoints()
        UIParent:SetPoint("TOPLEFT", nil, "TOPLEFT", 0, bottom and 0 or -height)
        UIParent:SetPoint("BOTTOMRIGHT", nil, "BOTTOMRIGHT", 0, bottom and height or 0)

        bar:ClearAllPoints()
        for _, side in ipairs({"LEFT", "RIGHT"}) do
            bar:SetPoint(outside .. side, UIParent, edge .. side, 0, 0)
        end
        if not away then bar:Show() end
        if bottom and not away then
            local pass=revision
            C_Timer.After(0,function()
                if pass~=revision then return end
                if InCombatLockdown() then events:RegisterEvent("PLAYER_REGEN_ENABLED") return end
                fit(bar)
            end)
        end
    end

    events:RegisterEvent("PLAYER_FLAGS_CHANGED")
    events:RegisterEvent("PLAYER_ENTERING_WORLD")
    events:RegisterEvent("DISPLAY_SIZE_CHANGED")
    events:RegisterEvent("UI_SCALE_CHANGED")
    events:SetScript("OnEvent", function(_, event, unit)
        if event == "PLAYER_FLAGS_CHANGED" then
            if unit and unit ~= "player" then return end
            if away == (not not UnitIsAFK("player")) then return end
        end
        C_Timer.After(0, apply)
    end)
    apply()
    return apply
end

end)
