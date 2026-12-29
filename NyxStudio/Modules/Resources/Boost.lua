-- NyxStudio/Modules/Resources/Boost.lua
-- Last updated: December 14, 2026 10:09pm Pacific
--
-- Big cooldown appearance: a resource bar can take its own fill colors
-- and fill texture while one of the player's big cooldowns runs (Avatar,
-- Metamorphosis, Ascendance and so on). Requested December 13
-- and 14, 2026.
--
-- How the cooldown is seen [tested on the 12.2 PTR, December 14, 2026,
-- /studio probe bigcd, Vengeance Metamorphosis]: in combat the buff
-- itself can't be read (GetPlayerAuraBySpellID says nothing), but the
-- game's Cooldown Manager still says whether each of its tracked buffs is
-- active (item.isActive). So a cooldown works here once it is on the
-- player's Tracked Buffs or Tracked Bars (the game's Cooldown Settings).
-- Buffs other players cast on you (Bloodlust, Heroism) can't be tracked
-- there, so they can't be used.
--
-- Devourer is the exception [tested on the 12.2 PTR, December 14, 2026,
-- Ommu at the dummies]: its Cooldown Manager "Void Metamorphosis" entry
-- is really Dark Heart (the souls building toward it), active whenever
-- there are any souls. But the Void Metamorphosis buff itself stays
-- readable in combat, so Devourer bars read the buff directly
-- (Boost.Direct).
--
-- Saved per bar (cfg.boost):
--   enabled      true to use it
--   cooldownID   the Cooldown Manager entry to follow, or nil to pick one
--                for the spec from AR.BOOST_SPELLS
--   fillColor, fillColor2, blend   the fill colors while it runs
--   fillArt      a fill texture while it runs (an art cfg), or nil to
--                keep the bar's own
-- While it runs, AR.boostActive[cfg] is true; AR.BarFillColors and
-- Bar:ApplyArtLayer (Bar.lua) draw from cfg.boost then.

local ADDON_NAME, NS = ...
local AR = NS:Module("resources")
local AV = NS.AV

local Boost = {}
AR.Boost = Boost

-- Configs whose cooldown is running now (or previewed). Weak keys: a
-- deleted bar's config goes away on its own.
AR.boostActive = setmetatable({}, { __mode = "k" })
-- Configs previewing the look in the settings window.
AR.boostPreview = setmetatable({}, { __mode = "k" })

-- Each spec's big cooldowns, used to pick one when the player hasn't.
-- Spell IDs are from memory unless marked [tested] or [game code]; a wrong
-- one only means it isn't picked by itself (the player can still choose
-- it from the list of their tracked buffs).
AR.BOOST_SPELLS = {
    -- Demon Hunter
    [577] = { 162264, 191427 },          -- Havoc: Metamorphosis
    [581] = { 187827 },                  -- Vengeance: Metamorphosis [tested]
    [1480] = { 1217607 },                -- Devourer: Void Metamorphosis [game code]
    -- Shaman: Ascendance
    [262] = { 114050 }, [263] = { 114051 }, [264] = { 114052 },
    -- Warrior: Avatar (and Recklessness for Fury)
    [71] = { 107574 }, [72] = { 1719, 107574 }, [73] = { 107574 },
    -- Druid
    [102] = { 102560, 194223, 383410 },  -- Balance: Incarnation, Celestial Alignment
    [103] = { 102543, 106951 },          -- Feral: Incarnation, Berserk
    [104] = { 102558, 50334 },           -- Guardian: Incarnation, Berserk
    [105] = { 33891 },                   -- Restoration: Incarnation: Tree of Life
    -- Priest
    [256] = { 472433 },                  -- Discipline: Evangelism
    [257] = { 200183 },                  -- Holy: Apotheosis
    [258] = { 194249 },                  -- Shadow: Voidform
    -- Mage
    [62] = { 365362 }, [63] = { 190319 }, [64] = { 12472 },
    -- Hunter
    [253] = { 19574 }, [254] = { 288613 }, [255] = { 360952 },
    -- Rogue
    [259] = { 360194 }, [260] = { 13750 }, [261] = { 121471 },
    -- Death Knight
    [250] = { 81256, 49028 }, [251] = { 51271 }, [252] = { 63560 },
    -- Paladin: Avenging Wrath (Crusade, Sentinel)
    [65] = { 31884 }, [66] = { 31884, 389539 }, [70] = { 31884, 231895 },
    -- Monk
    [268] = { 132578 }, [269] = {}, [270] = { 322118, 325197 },
    -- Evoker
    [1467] = { 375087 }, [1468] = { 359816 }, [1473] = { 403631 },
    -- Warlock
    [265] = { 205180 }, [266] = { 265187 }, [267] = { 1122 },
}

-- The Cooldown Manager's frames whose items can be tracked buffs.
Boost.VIEWERS = { "BuffIconCooldownViewer", "BuffBarCooldownViewer", "EssentialCooldownViewer", "UtilityCooldownViewer" }

local function Secret(v)
    if type(issecretvalue) ~= "function" then return false end
    local ok, r = pcall(issecretvalue, v)
    return ok and r == true
end

local function InCombat()
    local ok, v = pcall(InCombatLockdown)
    return ok and v == true
end

-- Calls fn(item) for every item frame the Cooldown Manager shows now.
local function EachItem(fn)
    for _, name in ipairs(Boost.VIEWERS) do
        local v = _G[name]
        local pool = type(v) == "table" and v.itemFramePool
        if pool and pool.EnumerateActive then
            pcall(function()
                for item in pool:EnumerateActive() do fn(item, name) end
            end)
        end
    end
end

-- What we know of each Cooldown Manager entry, learned out of combat:
-- cooldownID -> { name, icon, spells = { [spellID] = true }, buff = true
-- when it sits in a buff frame }.
Boost.known = {}

-- Learns the entries the Cooldown Manager shows now (out of combat only).
function Boost.Learn()
    if InCombat() then return end
    if not (C_CooldownViewer and C_CooldownViewer.GetCooldownViewerCooldownInfo) then return end
    EachItem(function(item, viewer)
        local id = item.cooldownID
        if id == nil or Secret(id) then return end
        local k = Boost.known[id]
        if not k then
            local ok, info = pcall(C_CooldownViewer.GetCooldownViewerCooldownInfo, id)
            if not ok or type(info) ~= "table" then return end
            k = { spells = {} }
            for _, s in ipairs({ info.spellID, info.overrideSpellID, info.overrideTooltipSpellID }) do
                if s and not Secret(s) then k.spells[s] = true end
            end
            for _, s in ipairs(info.linkedSpellIDs or {}) do
                if s and not Secret(s) then k.spells[s] = true end
            end
            local main = info.overrideSpellID or info.spellID
            if main and not Secret(main) and C_Spell then
                local okN, n = pcall(C_Spell.GetSpellName, main)
                if okN and type(n) == "string" and not Secret(n) then k.name = n end
                local okT, t = pcall(C_Spell.GetSpellTexture, main)
                if okT and t and not Secret(t) then k.icon = t end
            end
            Boost.known[id] = k
        end
        if viewer == "BuffIconCooldownViewer" or viewer == "BuffBarCooldownViewer" then k.buff = true end
    end)
end

-- Returns the tracked buffs the player can pick, sorted by name:
-- { { cooldownID, name, icon } ... }.
function Boost.Choices()
    Boost.Learn()
    local list = {}
    for id, k in pairs(Boost.known) do
        if k.buff and k.name then list[#list + 1] = { cooldownID = id, name = k.name, icon = k.icon } end
    end
    table.sort(list, function(a, b) return a.name < b.name end)
    return list
end

-- Returns the player's current spec ID, or nil.
function Boost.SpecID()
    if type(GetSpecialization) ~= "function" or type(GetSpecializationInfo) ~= "function" then return nil end
    local okI, index = pcall(GetSpecialization)
    if not okI or not index then return nil end
    local ok, id = pcall(GetSpecializationInfo, index)
    return ok and tonumber(id) or nil
end

-- Returns the Cooldown Manager entry a bar follows: its own choice, or
-- the first tracked buff that is one of the spec's big cooldowns.
function Boost.Resolve(cfg)
    local b = type(cfg) == "table" and cfg.boost
    if not b then return nil end
    if b.cooldownID then return b.cooldownID end
    local spells = AR.BOOST_SPELLS[Boost.SpecID() or 0]
    if not spells then return nil end
    for id, k in pairs(Boost.known) do
        if k.buff then
            for _, s in ipairs(spells) do
                if k.spells[s] then return id end
            end
        end
    end
    return nil
end

-- Cooldowns read straight from the player's buffs instead of the
-- Cooldown Manager, for specs whose Cooldown Manager entry is the wrong
-- spell. Per spec: { spell = the buff, entry = the spell the Cooldown
-- Manager shows in its place, active = function() -> true while it runs }.
Boost.DIRECT = {
    [1480] = {   -- Devourer: Void Metamorphosis (entry shows Dark Heart)
        spell = 1217607, entry = 1225789,
        active = function() return AR.InVoidMetamorphosis and AR.InVoidMetamorphosis() or false end,
    },
}

-- Returns the direct-read entry for cfg, or nil: the spec has one and the
-- bar either picks for the spec or follows the entry it stands in for.
function Boost.Direct(cfg)
    local b = type(cfg) == "table" and cfg.boost
    if not b then return nil end
    local d = Boost.DIRECT[Boost.SpecID() or 0]
    if not d then return nil end
    if not b.cooldownID then return d end
    local k = Boost.known[b.cooldownID]
    if k and k.spells and (k.spells[d.entry] or k.spells[d.spell]) then return d end
    return nil
end

-- Returns the name of the entry a bar follows, or nil.
function Boost.ResolvedName(cfg)
    local d = Boost.Direct(cfg)
    if d then
        local ok, n = pcall(C_Spell.GetSpellName, d.spell)
        return ok and type(n) == "string" and n or "Void Metamorphosis"
    end
    local id = Boost.Resolve(cfg)
    return id and Boost.known[id] and Boost.known[id].name or nil
end

-- Returns true while cfg's cooldown runs.
function Boost.IsActiveFor(cfg)
    local d = Boost.Direct(cfg)
    if d then
        local ok, r = pcall(d.active)
        return ok and r == true
    end
    return Boost.IsActive(Boost.Resolve(cfg))
end

-- Returns true while the Cooldown Manager says entry cooldownID is
-- active. Works in combat (item.isActive stays readable).
function Boost.IsActive(cooldownID)
    if not cooldownID then return false end
    local active = false
    EachItem(function(item)
        if active then return end
        local id = item.cooldownID
        if Secret(id) or id ~= cooldownID then return end
        local a = item.isActive
        if a == nil and item.IsActive then
            local ok, r = pcall(item.IsActive, item)
            a = ok and r or nil
        end
        if not Secret(a) and a then active = true end
    end)
    return active
end

-- Redraws one bar's fill colors and fill texture.
local function Redraw(bar)
    if bar.ApplyArtLayer then pcall(bar.ApplyArtLayer, bar) end
    if AR.BarManager and AR.BarManager.RefreshBarValue then pcall(AR.BarManager.RefreshBarValue, AR.BarManager, bar) end
end

-- Sets whether cfg's big cooldown look shows, redrawing bar when it
-- changes. Returns true when it changed.
function Boost.Set(cfg, bar, on)
    on = on and true or nil
    if AR.boostActive[cfg] == on then return false end
    AR.boostActive[cfg] = on
    if bar then Redraw(bar) end
    return true
end

-- Checks every bar with a big cooldown look.
function Boost.Update()
    local bars = AR.BarManager and AR.BarManager.bars
    if not bars then return end
    for _, bar in pairs(bars) do
        local cfg = bar.config
        local b = cfg and cfg.boost
        if b and b.enabled then
            Boost.Set(cfg, bar, AR.boostPreview[cfg] or Boost.IsActiveFor(cfg))
        elseif cfg and AR.boostActive[cfg] then
            Boost.Set(cfg, bar, false)
        end
    end
end

-- The driver: learns out of combat and checks the bars ten times a
-- second while any bar uses a big cooldown look.
local driver
function Boost.Start()
    if driver then return end
    driver = CreateFrame("Frame")
    driver.wait, driver.learnWait = 0, 0
    driver:SetScript("OnUpdate", function(self, elapsed)
        self.wait = self.wait - elapsed
        if self.wait > 0 then return end
        self.wait = 0.1
        self.learnWait = self.learnWait - 0.1
        if self.learnWait <= 0 then
            self.learnWait = 2
            Boost.Learn()
        end
        Boost.Update()
    end)
end

-- Starts the driver when a bar uses the look (called after bars load and
-- after settings change).
function Boost.Check()
    local bars = AR.BarManager and AR.BarManager.bars
    if not bars then return end
    for _, bar in pairs(bars) do
        local b = bar.config and bar.config.boost
        if b and b.enabled then Boost.Start(); return end
    end
end
