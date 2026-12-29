-- NyxStudio/Modules/Resources/BarManager.lua
-- Last updated: December 14, 2026 6:09pm Pacific
--
-- Owns the live bars. Listens for the game events the shown bars need
-- (ResourceDefs.lua lists them per resource) and re-reads every shown
-- bar's value when one fires. Reading a value costs a couple of game
-- calls, so every bar is refreshed on every tracked event.

local ADDON_NAME, NS = ...
local AR = NS:Module("resources")
local AV = NS.AV

local Manager = {}
AR.BarManager = Manager

Manager.bars = {}   -- id -> Bar
Manager.order = {}  -- ids in creation order, so lists stay stable

--------------------------------------------------------------------------
-- Events and value refresh
-- The event frame is created the first time it is needed, so nothing is
-- created while the tool is off.
--------------------------------------------------------------------------

local eventFrame
local registeredEvents = {}
local ticker
local modelTicker

-- Re-reads every bar when an event about the player fires.
local function OnEvent(_, event, unit)
    -- After a loading screen every bar's model is loaded again (the game
    -- may have let go of it) and its value re-read. This event's first
    -- argument is not a unit.
    -- Entering or leaving combat shows or hides bars set to show only in
    -- combat.
    if event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
        AR.inCombat = (event == "PLAYER_REGEN_DISABLED")
        Manager:RefreshLoadOn()
        return
    end
    if event == "PLAYER_ENTERING_WORLD" then
        Manager:ReloadModels()
        Manager:RefreshAllValues()
        return
    end
    -- A talent or spec change may change the hero talents' icon.
    if event == "TRAIT_CONFIG_UPDATED" or event == "PLAYER_TALENT_UPDATE" or event == "PLAYER_SPECIALIZATION_CHANGED"
        or event == "ACTIVE_PLAYER_SPECIALIZATION_CHANGED" then
        Manager:RefreshBadges()
        -- Bars set to load on some specs or hero talents only show or hide.
        Manager:RefreshLoadOn()
    end
    -- A unit event for someone else is skipped; spell events carry a spell
    -- ID (a number) instead of a unit.
    if type(unit) == "string" and unit ~= "player" then return end
    Manager:RefreshAllValues()
end

-- Opening or closing the NyxStudio window shows or hides bars set to
-- show only in combat.
NS:OnWindowShown(function() Manager:RefreshLoadOn() end)
-- Mounting, joining a group and the other Visibility situations show or
-- hide bars too.
if AV and AV.OnShowWhenChanged then AV.OnShowWhenChanged(function() Manager:RefreshLoadOn() end) end

-- Shows or hides each bar by its "Load on" specs and hero talents, and
-- by combat for bars set to show only in combat.
function Manager:RefreshLoadOn()
    for _, bar in pairs(Manager.bars) do
        if bar.ApplyOffShown and not bar.isPreview then bar:ApplyOffShown() end
    end
end

-- Returns the event frame, creating it on first use.
local function EventFrame()
    if not eventFrame then
        eventFrame = CreateFrame("Frame")
        eventFrame:SetScript("OnEvent", OnEvent)
    end
    return eventFrame
end

-- Returns true when a shown bar tracks a resource that is also re-read on
-- a timer (poll = true in ResourceDefs.lua).
local function AnyResourceNeedsPolling()
    for _, bar in pairs(Manager.bars) do
        if bar.config.enabled then
            local def = AR.GetResourceDef(bar.config.resource)
            if def and def.poll then return true end
        end
    end
    return false
end

-- Returns true when a shown bar has a 3D model set.
local function AnyBarHasModel()
    for _, bar in pairs(Manager.bars) do
        local m = bar.config.enabled and bar.config.model
        if m and AV.IsModelKindShown(m.kind) and (tonumber(m.id) or 0) > 0 then return true end
    end
    return false
end

-- Loads every shown bar's model again.
function Manager:ReloadModels()
    for _, bar in pairs(self.bars) do
        if bar.config.enabled and bar.modelKey then
            bar.modelRevives = 0
            bar:ReloadModel()
        end
    end
end

-- Loads again any model the game let go of (see Bar:KeepModel).
function Manager:KeepModels()
    for _, bar in pairs(self.bars) do
        if bar.config.enabled then bar:KeepModel() end
    end
end

-- Registers the events the shown bars need, unregisters the rest, and
-- starts or stops the 0.2 second timer.
function Manager:UpdateEventRegistrations()
    local f = EventFrame()
    local needed = {
        PLAYER_ENTERING_WORLD = true,
        PLAYER_REGEN_DISABLED = true,
        PLAYER_REGEN_ENABLED = true,
        PLAYER_SPECIALIZATION_CHANGED = true,
        PLAYER_TALENT_UPDATE = true,
        TRAIT_CONFIG_UPDATED = true,
        ACTIVE_PLAYER_SPECIALIZATION_CHANGED = true,
    }
    for _, bar in pairs(self.bars) do
        if bar.config.enabled then
            local def = AR.GetResourceDef(bar.config.resource)
            for _, ev in ipairs(def and def.events or {}) do needed[ev] = true end
        end
    end
    for ev in pairs(registeredEvents) do
        if not needed[ev] then
            f:UnregisterEvent(ev)
            registeredEvents[ev] = nil
        end
    end
    for ev in pairs(needed) do
        if not registeredEvents[ev] then
            -- An event the running game lacks raises an error, so the call
            -- is wrapped.
            if pcall(f.RegisterEvent, f, ev) then registeredEvents[ev] = true end
        end
    end
    if AnyBarHasModel() then
        if not modelTicker and C_Timer and C_Timer.NewTicker then
            modelTicker = C_Timer.NewTicker(AR.MODEL_CHECK_SECONDS, function() Manager:KeepModels() end)
        end
    elseif modelTicker then
        modelTicker:Cancel()
        modelTicker = nil
    end
    if AnyResourceNeedsPolling() then
        if not ticker and C_Timer and C_Timer.NewTicker then
            ticker = C_Timer.NewTicker(0.2, function() Manager:RefreshAllValues() end)
        end
    elseif ticker then
        ticker:Cancel()
        ticker = nil
    end
end

-- Returns the names of the events registered right now, as a set.
function Manager:RegisteredEvents()
    return registeredEvents
end

-- Reads one bar's current and maximum value and shows them. Hidden bars
-- and bars showing test values are left alone.
function Manager:RefreshBarValue(bar)
    if not bar.config.enabled or bar.testMode then return end
    local def = AR.GetResourceDef(bar.config.resource)
    if not def then
        bar:UpdateValue(0, 0)
        return
    end
    -- The values may be secret (see Bar.lua), so they are passed on
    -- without being tested or compared here.
    local okCur, cur = pcall(def.GetCurrent, "player")
    local okMax, max = pcall(def.GetMax, "player")
    if not okCur then cur = 0 end
    if not okMax then max = 0 end
    bar:UpdateValue(cur, max)
end

-- Refreshes every bar's value.
function Manager:RefreshAllValues()
    for _, bar in pairs(self.bars) do self:RefreshBarValue(bar) end
end

-- Draws again the icon and ring of every bar showing a hero talent icon.
function Manager:RefreshBadges()
    for _, bar in pairs(self.bars) do
        local b = bar.config.badge
        if b and b.show and b.inside == "HERO" and bar.ApplyBadge then
            AR.Try("draw the icon and ring", bar.ApplyBadge, bar)
        end
    end
end

--------------------------------------------------------------------------
-- Bar lifecycle
--------------------------------------------------------------------------

-- Builds a live bar from saved settings, registers it and returns it.
function Manager:CreateBar(config)
    local bar = AR.CreateBar(config.id, config)
    self.bars[config.id] = bar
    table.insert(self.order, config.id)
    if AR.testMode then bar:SetTestMode(true) end
    self:UpdateEventRegistrations()
    self:RefreshBarValue(bar)
    return bar
end

-- Removes a live bar from the screen. The caller removes its settings.
function Manager:DeleteBar(id)
    local bar = self.bars[id]
    if bar then
        bar:Destroy()
        self.bars[id] = nil
        for i, existing in ipairs(self.order) do
            if existing == id then
                table.remove(self.order, i)
                break
            end
        end
    end
    self:UpdateEventRegistrations()
end

-- Returns the live bar with this id, or nil.
function Manager:GetBar(id)
    return self.bars[id]
end

-- Returns the live bars in creation order.
function Manager:GetOrderedBars()
    local list = {}
    for _, id in ipairs(self.order) do
        if self.bars[id] then table.insert(list, self.bars[id]) end
    end
    return list
end

-- Pushes a bar's saved settings into its frames, then updates the events
-- and re-reads its value.
function Manager:ApplyBarConfig(id)
    local bar = self.bars[id]
    if bar then
        bar:ApplyAll()
        self:UpdateEventRegistrations()
        self:RefreshBarValue(bar)
        -- Applied once more a moment later: the model often drew only
        -- after Save Changes was clicked twice (see Bar:ApplyAgainSoon).
        bar:ApplyAgainSoon()
    end
    if AR.Boost then AR.Boost.Check() end
end

-- Redraws every bar's lock look (Move mode on or off).
function Manager:RefreshLocks()
    for _, bar in pairs(self.bars) do
        bar:RefreshLock()
        if not bar:IsUnlocked() and AR.SkinFrameForElvUI then
            AR.SkinFrameForElvUI(bar.frame, NS:MatchElvUI(), AV.ShownBorder(bar.config) ~= nil, AR.ThinEdgeAlpha(bar.config) == 0)
        end
    end
end

-- Turns test values on or off for every bar. Off restores real values.
function Manager:SetAllTestMode(enabled)
    for _, bar in pairs(self.bars) do
        bar:SetTestMode(enabled)
        if not enabled then self:RefreshBarValue(bar) end
    end
end

-- Builds a live bar for every saved bar, in id order. Safe to run again:
-- it removes the existing bars first.
function Manager:LoadFromDB(db)
    for _, bar in pairs(self.bars) do bar:Destroy() end
    wipe(self.bars)
    wipe(self.order)
    local ids = {}
    for id in pairs(db.bars) do table.insert(ids, id) end
    table.sort(ids, function(a, b)
        if type(a) == "number" and type(b) == "number" then return a < b end
        return tostring(a) < tostring(b)
    end)
    for _, id in ipairs(ids) do
        local cfg = db.bars[id]
        if type(cfg) == "table" then
            cfg.id = cfg.id or id
            self:CreateBar(cfg)
        end
    end
    if AR.Boost then AR.Boost.Check() end
end
