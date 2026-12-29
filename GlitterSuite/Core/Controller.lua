local _,Suite=...
local core=Suite.core

-- Forever's native Smart Navigation owns input and secure clicks. Do not
-- bind gamepad keys, synthesize clicks or replace its focus manager.
local tracked,registered={},{}
local events,pending,lastManager,recheck
local function restricted()
    if InCombatLockdown and InCombatLockdown() then return true end
    local kind=Enum and Enum.AddOnRestrictionType and Enum.AddOnRestrictionType.Combat
    local check=C_RestrictedActions and C_RestrictedActions.IsAddOnRestrictionActive
    if kind~=nil and type(check)=="function" then
        local ok,active=pcall(check,kind)
        if not ok or active then return true end
    end
    return false
end
local function manager()
    local m=GamepadMode and GamepadMode.FrameControlsManager
    if not m or type(m.FrameShown)~="function" or type(m.FrameHidden)~="function"
        or type(m.SkipGamepadAutoFocus)~="function" then return nil end
    local check=InputUtil and InputUtil.IsGamepadUIEnabled
    if type(check)~="function" then return nil end
    local ok,enabled=pcall(check)
    if ok and enabled then return m end
end

function core:SyncControllerFrames()
    pending=false
    if restricted() then return end
    local m=manager()
    if not m then
        -- The native manager resets its panel registry when gamepad UI
        -- mode ends. Re-register on the next interface transition.
        registered={}
        lastManager=nil
        return
    end
    if lastManager~=m then registered={} lastManager=m end
    local enabled=Suite.character and Suite.character.controllerNavigation==true
    -- Withdraw before adding, so transitions between menus do not leave
    -- hidden controls in the native frame selection list.
    for _,entry in ipairs(tracked) do
        local f=entry.frame
        entry.wanted=enabled and f:IsVisible() and (not entry.available or entry.available())
        if registered[f] and not entry.wanted then
            local ok=pcall(m.FrameHidden,m,f)
            if ok then registered[f]=nil end
        end
    end
    if recheck then
        -- Native mode transitions may rebuild the registry. Keep unwanted
        -- entries tracked until removal, but offer visible frames again.
        for _,entry in ipairs(tracked) do
            if entry.wanted then registered[entry.frame]=nil end
        end
        recheck=false
    end
    -- Explicitly opened windows are added after HUD panels, and may focus.
    for _,passive in ipairs({true,false}) do
        for _,entry in ipairs(tracked) do
            local f=entry.frame
            if entry.passive==passive and entry.wanted and not registered[f] then
                local ok=true
                if passive then ok=pcall(m.SkipGamepadAutoFocus,m,f) end
                if ok then
                    -- Popup + skip-autofocus preserves gameplay focus and
                    -- prevents native "close all windows" from hiding the HUD.
                    ok=pcall(m.FrameShown,m,f,passive,not passive)
                    if ok then registered[f]=true end
                end
            end
        end
    end
end

function core:RequestControllerSync()
    if pending then return end
    pending=true
    local function sync()
        pending=false
        core:SyncControllerFrames()
    end
    -- Native navigation needs the final shown state and anchored children.
    if C_Timer and C_Timer.After then C_Timer.After(0,sync) else sync() end
end

function core:TrackControllerFrame(frame,passive,available,close)
    if not frame then return end
    for _,entry in ipairs(tracked) do if entry.frame==frame then return end end
    tracked[#tracked+1]={frame=frame,passive=not not passive,available=available}
    if passive then
        frame.SmartNavigationCloseHandler=function()
            -- Don't let native Back hide persistent HUDs or snooze alerts.
            -- The game's own UI-focus binding returns to character control.
            return true
        end
    elseif close then
        frame.SmartNavigationCloseHandler=function()
            if not restricted() then close() end
            return true
        end
    end
    frame:HookScript("OnShow",function() core:RequestControllerSync() end)
    frame:HookScript("OnHide",function() core:RequestControllerSync() end)
    if not events then
        events=CreateFrame("Frame")
        for _,event in ipairs({"ADDON_LOADED","PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED",
            "INPUT_DEVICE_INTERFACE_TRANSITION","ADDON_RESTRICTION_STATE_CHANGED"}) do
            pcall(events.RegisterEvent,events,event)
        end
        events:SetScript("OnEvent",function(_,event)
            if event=="INPUT_DEVICE_INTERFACE_TRANSITION" then
                -- Native focus lists can be rebuilt in either direction.
                recheck=true
            end
            core:RequestControllerSync()
        end)
    end
    self:RequestControllerSync()
end

function core:SetControllerNavigation(enabled)
    Suite.character.controllerNavigation=not not enabled
    if self.controllerCheck then self.controllerCheck:SetChecked(not not enabled) end
    self:RequestControllerSync()
end
