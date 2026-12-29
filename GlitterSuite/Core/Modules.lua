local addonName, Suite = ...
Suite.name = addonName
Suite.version = "1.0.26"
Suite.definitions = {
    {id="Bar", name="Glitter Bar", description="Quick actions, tools, and class utilities in a customizable bar."},
    {id="Bomb", name="Glitter Bomb", description="Visual effects to add sparkle to your gameplay."},
    {id="Health", name="Glitter Health", description="Activity rings, daily goals, and wellbeing tracking."},
    {id="Hugs", name="Glitter Hugs", description="Daily hug counter, friendly interactions, and history."},
    {id="Notepad", name="Glitter Notepad", description="Searchable notes, nested tags, and Markdown."},
    {id="Notifications", name="Glitter Notifications", description="Class-specific alerts and reminders."},
}
Suite.files = {}
Suite.active = {}
Suite.errors = {}
Suite.core = {modules={}, tabs={}, closeCallbacks={}}

function Suite:RegisterFile(id, initializer)
    self.files[id] = self.files[id] or {}
    table.insert(self.files[id],initializer)
end

local function asTable(value) return type(value)=="table" and value or {} end

function Suite:InitializeData()
    GlitterSuiteDB = asTable(GlitterSuiteDB)
    GlitterSuiteCharacterDB = asTable(GlitterSuiteCharacterDB)
    local fresh = next(GlitterSuiteCharacterDB)==nil
    self.account = GlitterSuiteDB
    self.character = GlitterSuiteCharacterDB
    self.account.hugs = asTable(self.account.hugs)
    self.account.notes = asTable(self.account.notes)
    self.character.setupDone = self.character.setupDone == true
    self.character.modules = asTable(self.character.modules)
    self.character.enabled = asTable(self.character.enabled)
    for _,def in ipairs(self.definitions) do
        self.character.modules[def.id] = asTable(self.character.modules[def.id])
        self.character.enabled[def.id] = self.character.enabled[def.id] == true
    end
    -- One character-level minimap preference. Import previous embedded-core
    -- state (if supplied by the offline migration tool) only when missing.
    if type(self.character.map) ~= "table" then
        local newest
        for _,def in ipairs(self.definitions) do
            local old=self.character.modules[def.id].glitterSuite
            if type(old)=="table" and (not newest or (tonumber(old.revision) or 0)>(tonumber(newest.revision) or 0)) then newest=old end
        end
        local legacy = asTable(self.character.modules.Health.hud)
        self.character.map = {
            angle=tonumber(newest and newest.angle) or tonumber(legacy and legacy.minimapAngle) or tonumber(self.account.hugs.minimapAngle) or math.rad(225),
            hidden=newest and newest.hidden==true or false,
        }
    end
    self.character.map.angle=tonumber(self.character.map.angle) or math.rad(225)
    self.character.map.hidden=self.character.map.hidden==true
    self:InitializeProfiles(fresh)
    -- Old Hugs stored a shown badge as nil. Preserve it on existing
    -- enabled characters, but seed new characters before the setup reload.
    local hugs = self.character.modules.Hugs
    if hugs.hideBadge == nil then
        hugs.hideBadge = not (not fresh and self.character.setupDone and self.character.enabled.Hugs)
    end
    for _,key in ipairs({"hideSparkle","hideMilestones","lockBadge"}) do
        if hugs[key] == nil then hugs[key] = false end
    end
    self:InitializeAppearance(fresh)
    self.core.mapState=self.character.map
    self.pending={}
    for _,def in ipairs(self.definitions) do
        self.pending[def.id]=(not self.character.setupDone and not self.character.profileSeeded) or self.character.enabled[def.id]
    end
end

function Suite:HasPending()
    if not self.character.setupDone or self:AppearancePending() then return true end
    for _,def in ipairs(self.definitions) do
        if self.pending[def.id]~=self.character.enabled[def.id] then return true end
    end
    return false
end

function Suite:SetPending(id,enabled)
    self.pending[id]=not not enabled
    self.core:RefreshManager()
end

function Suite:SetAll(enabled)
    for _,def in ipairs(self.definitions) do self.pending[def.id]=not not enabled end
    self.core:RefreshManager()
end

function Suite:ResetPending()
    self:ResetAppearance()
    for _,def in ipairs(self.definitions) do
        self.pending[def.id]=(not self.character.setupDone and not self.character.profileSeeded) or self.character.enabled[def.id]
    end
    self.core:RefreshManager()
end

function Suite:Apply()
    if InCombatLockdown and InCombatLockdown() then
        print("|cffff70bdGlitter Suite|r  Leave combat before applying changes.")
        return false
    end
    if not self:HasPending() then return false end
    for _,def in ipairs(self.definitions) do
        self.character.enabled[def.id]=self.pending[def.id]==true
    end
    self:CommitAppearance()
    -- Completing initial setup via the direct settings shortcut is an
    -- intentional alternative to clicking Next on the welcome.
    if not self.character.setupDone then
        self.character.welcomeAcknowledged=true
        self.character.welcomeSeen=true
    end
    self.character.setupDone=true
    self.character.profileSeeded=nil
    ReloadUI()
    return true
end

-- Deferred activation: disabled modules never execute their source bodies.
-- Reload is the lifecycle boundary for safe teardown of hooks, timers and
-- secure frames. Runtime toggles only change pending configuration.
function Suite:Activate(id)
    if self.active[id] or self.errors[id] then return end
    local private={}
    local path=self.name.."\\Modules\\"..id
    local function start()
        assert(self.files[id] and #self.files[id]>0,"No module files registered")
        for _,initializer in ipairs(self.files[id]) do initializer(path,private) end
        assert(type(private.initialize)=="function","No module initializer")
        private.initialize()
        assert(self.core.modules["Glitter"..id],"No settings page registered")
    end
    local ok,err=pcall(start)
    if ok then self.active[id]=true
    else
        self.errors[id]=tostring(err)
        print("|cffff70bdGlitter Suite|r  "..id.." could not start: "..tostring(err))
    end
    -- Source closures are no longer needed after this attempt; per-file event
    -- callbacks and private exports stay alive only as required by the module.
    self.files[id]=nil
end

function Suite:StartModules()
    if self.character.setupDone then
        for _,def in ipairs(self.definitions) do
            if self.character.enabled[def.id] then self:Activate(def.id) end
        end
    end
    -- No live activation; discard disabled module factories until next reload.
    self.files={}
end
