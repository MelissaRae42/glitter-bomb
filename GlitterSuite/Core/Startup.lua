local _,Suite=...
local core=Suite.core
local events=CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
pcall(events.RegisterEvent,events,"LOADING_SCREEN_ENABLED")
pcall(events.RegisterEvent,events,"LOADING_SCREEN_DISABLED")

-- PLAYER_LOGIN initializes the addon, but the client may still be behind
-- the loading screen and may close or hide UI panels. Offer the welcome
-- only after the world is ready and UIParent is actually visible.
local worldReady,loading,scheduled=false,false,false
local function needsOnboarding()
    return Suite.started and not core.onboardingOffered
        and (not Suite.character.welcomeAcknowledged or not Suite.character.setupDone)
end
local queueOnboarding
queueOnboarding=function()
    if not worldReady or loading or scheduled or not needsOnboarding() then return end
    if InCombatLockdown and InCombatLockdown() then return end
    scheduled=true
    local function offer()
        scheduled=false
        if not worldReady or loading or not needsOnboarding() then return end
        if InCombatLockdown and InCombatLockdown() then return end
        if UIParent:IsVisible() and UIParent:GetWidth()>0 and UIParent:GetHeight()>0 then
            core:ShowWelcome()
        end
        -- A hidden parent or a not-yet-visible window is not a successful
        -- presentation. Retry until the UI returns, but never after a
        -- deliberate settings open or a visible welcome in this session.
        if needsOnboarding() and C_Timer and C_Timer.After then queueOnboarding() end
    end
    if C_Timer and C_Timer.After then C_Timer.After(1,offer) else offer() end
end

events:SetScript("OnEvent",function(self,event)
    if event=="LOADING_SCREEN_ENABLED" then
        loading=true
        return
    elseif event=="LOADING_SCREEN_DISABLED" then
        loading=false
        queueOnboarding()
        return
    elseif event=="PLAYER_LOGIN" then
        self:UnregisterEvent("PLAYER_LOGIN")
        -- Running old standalone versions alongside the suite would duplicate
        -- frames, secure actions, commands and notifications. Fail closed.
        local loaded=C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
        local conflicts={}
        if loaded then
            for _,def in ipairs(Suite.definitions) do
                local id="Glitter"..def.id
                if loaded(id) then conflicts[#conflicts+1]=id end
            end
        end
        if #conflicts>0 then
            Suite.blocked=true
            print("|cffff70bdGlitter Suite|r  Disable the old standalone addons and reload: "..table.concat(conflicts,", "))
            return
        end
        Suite:InitializeData()
        core:EnsureWindow()
        Suite:StartModules()
        core:RefreshManager()
        core:RefreshNavigation()
        core:EnsureMinimap()
        SLASH_GLITTERSUITE1="/glitter"
        SlashCmdList.GLITTERSUITE=function(message)
            local key=(message or ""):match("^%s*(.-)%s*$"):lower()
            if key=="" then core:Toggle() return end
            if key=="welcome" or key=="setup" then core:ShowWelcome(true) return end
            if key=="controller on" or key=="controller off" then
                core:SetControllerNavigation(key=="controller on")
                print("|cffff70bdGlitter Suite|r  Controller navigation "..(Suite.character.controllerNavigation and "enabled." or "disabled."))
                return
            end
            if key=="manager" or key=="modules" or key=="overview" then core:Open("manager") return end
            if key=="general" or key=="profiles" or key=="about" then core:Open(key) return end
            for _,def in ipairs(Suite.definitions) do
                if key==def.id:lower() or key==("Glitter"..def.id):lower() then
                    core:Open("Glitter"..def.id)
                    return
                end
            end
            print("|cffff70bdGlitter Suite|r  Unknown module. Type /glitter to choose a module.")
        end
        Suite.started=true
    elseif Suite.started and (event=="PLAYER_REGEN_DISABLED" or event=="PLAYER_REGEN_ENABLED") then
        core:RefreshProfiles()
        if event=="PLAYER_REGEN_ENABLED" then queueOnboarding() end
    elseif Suite.started and event=="PLAYER_ENTERING_WORLD" then
        worldReady=true
        core:EnsureMinimap()
        core:UpdateMinimap()
        queueOnboarding()
    end
end)
