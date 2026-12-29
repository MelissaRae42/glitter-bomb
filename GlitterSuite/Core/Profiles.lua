local _,Suite=...

-- Character data remains the live profile. The account Default is a detached
-- settings-only snapshot, never a table shared with a live character.
local schema=1
local hugKeys={"hideBadge","hideSparkle","hideMilestones","lockBadge","x","y","historyX","historyY"}
local healthKeys={"goals","hud","tracking","celebrations"}
local localKeys={seen=true,setupDone=true,setupStep=true,glitterSuite=true,hugs=true,showHugs=true,poisonTrained=true}
local function tab(t) return type(t)=="table" and t or {} end
local function copy(value,ancestors)
    local kind=type(value)
    if kind=="number" or kind=="string" or kind=="boolean" then return value end
    if kind~="table" then return nil end
    ancestors=ancestors or {}
    if ancestors[value] then return nil end
    ancestors[value]=true
    local result={}
    for k,v in pairs(value) do
        if type(k)=="number" or type(k)=="string" then result[k]=copy(v,ancestors) end
    end
    ancestors[value]=nil
    return result
end
local function fields(source,keys)
    local result={}
    for _,k in ipairs(keys) do result[k]=copy(tab(source)[k]) end
    return result
end
local function moduleSettings(id,data)
    if id=="Health" then
        local settings=fields(data,healthKeys)
        if settings.hud then settings.hud.palette=nil end
        return settings
    end
    if id=="Hugs" then return fields(data,hugKeys) end
    local result={}
    for k,v in pairs(tab(data)) do
        if not localKeys[k] and not (id=="Bomb" and (k=="trailColor" or k=="dingColor")) then result[k]=copy(v) end
    end
    return result
end
local function valid(profile)
    return type(profile)=="table" and profile.schema==schema
        and type(profile.enabled)=="table" and type(profile.modules)=="table" and type(profile.map)=="table"
end

function Suite:CaptureProfile()
    local c=self.character
    local profile={schema=schema,enabled={},modules={},map=fields(c.map,{"angle","hidden"}),appearance=copy(c.appearance),controllerNavigation=c.controllerNavigation==true}
    for _,def in ipairs(self.definitions) do
        local id=def.id
        profile.enabled[id]=c.enabled[id]==true
        profile.modules[id]=moduleSettings(id,c.modules[id])
    end
    return profile
end

-- Run only BEFORE activation; cached module references never get swapped live.
function Suite:InstallProfile(profile)
    if not valid(profile) then return false end
    local c=self.character
    for _,def in ipairs(self.definitions) do
        local id=def.id
        c.enabled[id]=profile.enabled[id]==true
        local data=c.modules[id]
        local settings=moduleSettings(id,profile.modules[id])
        if id=="Health" or id=="Hugs" then
            -- Do not touch Health.days, badges, adventure or other history.
            for _,k in ipairs(id=="Health" and healthKeys or hugKeys) do data[k]=settings[k] end
            -- Legacy snapshots omitted nil (visible) badge preferences.
            if id=="Hugs" and c.enabled[id] and data.hideBadge==nil then data.hideBadge=false end
        else
            for k in pairs(data) do if not localKeys[k] then data[k]=nil end end
            for k,v in pairs(settings) do data[k]=v end
        end
    end
    c.appearance=copy(profile.appearance)
    if type(profile.controllerNavigation)=="boolean" then c.controllerNavigation=profile.controllerNavigation end
    c.map={angle=tonumber(profile.map.angle) or math.rad(225),hidden=profile.map.hidden==true}
    return true
end

function Suite:InitializeProfiles(fresh)
    local c=self.character
    -- Retain old account Hug layout/visibility as a one-time character seed;
    -- legacy account keys are kept for safe upgrade of other characters.
    if not c.hugPreferencesMigrated then
        local prefs=c.modules.Hugs
        for _,k in ipairs(hugKeys) do
            if prefs[k]==nil then prefs[k]=copy(self.account.hugs[k]) end
        end
        c.hugPreferencesMigrated=true
    end
    if valid(c.profileImport) then
        self:InstallProfile(c.profileImport)
        c.profileImport=nil
    elseif fresh and self:HasDefault() then
        self:InstallProfile(self.account.defaultProfile)
        -- Keep the first-run module chooser, preselected from the template.
        c.profileSeeded=true
    end
end
function Suite:HasDefault() return valid(self.account.defaultProfile) end
function Suite:HasPreviousProfile() return valid(self.character.previousProfile) end

function Suite:ProfileActionAllowed(needsReload)
    if not self.character.setupDone then return false,"Complete setup first." end
    if self:HasPending() then return false,"Apply or reset pending changes first." end
    if self.character.profileImport then return false,"A profile reload is already pending." end
    if needsReload and InCombatLockdown and InCombatLockdown() then return false,"Leave combat before loading a profile." end
    return true
end
function Suite:SaveDefaultProfile()
    local ok,message=self:ProfileActionAllowed(false)
    if not ok then return false,message end
    self.account.defaultProfile=self:CaptureProfile()
    return true,"Default saved. New characters will start with these settings."
end
function Suite:LoadProfile(which)
    local ok,message=self:ProfileActionAllowed(true)
    if not ok then return false,message end
    local profile=which=="previous" and self.character.previousProfile or which=="default" and self.account.defaultProfile
    if not valid(profile) then return false,"That profile is not available." end
    -- Queue a detached copy for startup. Old modules may still save settings
    -- during logout, but cannot overwrite the queued profile.
    self.character.profileImport=copy(profile)
    self.character.previousProfile=self:CaptureProfile()
    ReloadUI()
    return true
end
