-- NyxStudio/Modules/Resources/ResourceDefs.lua
-- Last updated: December 29, 2026 10:55am Pacific
--
-- The list of every resource a bar can track: health, primary power, each
-- class resource, and some that are not plain power values (Stagger,
-- Runes, Soul Fragments and Devourer Souls). A bar's saved settings hold only a resource key such as
-- "SOUL_SHARDS"; the entry for that key says how to read the current and
-- maximum value, which game events can change it, and whether the bar is
-- drawn as pips. Also the icon each resource shows on a bar's badge.

local ADDON_NAME, NS = ...
local AR = NS:Module("resources")

-- AR.ResourceDefs maps a resource key to its definition. AR.ResourceOrder
-- lists the keys in the order the Resource menu shows them.
AR.ResourceDefs = {}
local Defs = AR.ResourceDefs
local order = {}
AR.ResourceOrder = order

-- Registers a resource read with UnitPower for one Enum.PowerType entry,
-- looked up by name. A power type the running game lacks is skipped.
local function PowerDef(key, label, powerTypeName, segmented, color)
    local powerType = Enum and Enum.PowerType and Enum.PowerType[powerTypeName]
    if powerType == nil then return end
    Defs[key] = {
        key = key,
        label = label,
        segmented = segmented,
        color = color,
        powerType = powerType,
        events = { "UNIT_POWER_UPDATE", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER" },
        GetCurrent = function(unit) return (UnitPower(unit, powerType)) end,
        GetMax = function(unit) return (UnitPowerMax(unit, powerType)) end,
    }
    table.insert(order, key)
end

--------------------------------------------------------------------------
-- Health and primary power
--------------------------------------------------------------------------

Defs.HEALTH = {
    key = "HEALTH",
    label = "Health",
    segmented = false,
    color = { 0.1, 0.8, 0.1 },
    events = { "UNIT_HEALTH", "UNIT_MAXHEALTH" },
    GetCurrent = function(unit) return (UnitHealth(unit)) end,
    GetMax = function(unit) return (UnitHealthMax(unit)) end,
}
table.insert(order, "HEALTH")

-- Whatever primary power the player has right now, so it follows forms
-- and specs whose power changes (a Druid going from Mana to Energy).
Defs.POWER = {
    key = "POWER",
    label = "Primary Power (auto)",
    segmented = false,
    color = { 0.2, 0.4, 1.0 },
    events = { "UNIT_POWER_UPDATE", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER" },
    GetCurrent = function(unit) return (UnitPower(unit)) end,
    GetMax = function(unit) return (UnitPowerMax(unit)) end,
}
table.insert(order, "POWER")

--------------------------------------------------------------------------
-- Smooth power types
--------------------------------------------------------------------------

PowerDef("MANA", "Mana", "Mana", false, { 0.2, 0.4, 1.0 })
PowerDef("RAGE", "Rage", "Rage", false, { 0.9, 0.1, 0.1 })
PowerDef("FOCUS", "Focus", "Focus", false, { 0.9, 0.5, 0.2 })
PowerDef("ENERGY", "Energy", "Energy", false, { 0.9, 0.9, 0.1 })
PowerDef("RUNIC_POWER", "Runic Power", "RunicPower", false, { 0.1, 0.8, 0.9 })
PowerDef("LUNAR_POWER", "Astral Power", "LunarPower", false, { 0.2, 0.5, 0.9 })
PowerDef("MAELSTROM", "Maelstrom", "Maelstrom", false, { 0.1, 0.4, 0.9 })
PowerDef("INSANITY", "Insanity", "Insanity", false, { 0.6, 0.1, 0.8 })
PowerDef("FURY", "Fury", "Fury", false, { 0.7, 0.1, 0.6 })
PowerDef("PAIN", "Pain", "Pain", false, { 0.6, 0.2, 0.2 })

--------------------------------------------------------------------------
-- Pip resources (counted charges)
--------------------------------------------------------------------------

PowerDef("COMBO_POINTS", "Combo Points", "ComboPoints", true, { 1.0, 0.2, 0.2 })
-- A Rogue's combo points can be charged (talents); a change tells the bar.
table.insert(Defs.COMBO_POINTS.events, "UNIT_POWER_POINT_CHARGE")
PowerDef("SOUL_SHARDS", "Soul Shards", "SoulShards", true, { 0.5, 0.2, 0.8 })
PowerDef("HOLY_POWER", "Holy Power", "HolyPower", true, { 0.95, 0.85, 0.4 })
PowerDef("CHI", "Chi", "Chi", true, { 0.4, 0.9, 0.7 })
PowerDef("ARCANE_CHARGES", "Arcane Charges", "ArcaneCharges", true, { 0.4, 0.6, 1.0 })
PowerDef("ESSENCE", "Essence", "Essence", true, { 0.3, 0.9, 0.8 })

-- Returns which points of a bar's resource are charged, as a set
-- { [point number] = true }, or nil when the resource has no charged
-- points at all. Only Combo Points have them.
function AR.ChargedPoints(cfg)
    if type(cfg) ~= "table" or cfg.resource ~= "COMBO_POINTS" then return nil end
    if type(GetUnitChargedPowerPoints) ~= "function" then return nil end
    local ok, list = pcall(GetUnitChargedPowerPoints, "player")
    local set = {}
    if ok and type(list) == "table" then
        for _, n in ipairs(list) do
            if type(n) == "number" then set[n] = true end
        end
    end
    return set
end

--------------------------------------------------------------------------
-- Death Knight Runes
-- Each of the six runes recharges on its own, so the value is the number
-- of ready runes. poll = true also re-reads it on a short timer, because
-- RUNE_POWER_UPDATE alone can miss a change.
--------------------------------------------------------------------------

Defs.RUNES = {
    key = "RUNES",
    label = "Runes",
    segmented = true,
    color = { 0.3, 0.8, 0.9 },
    events = { "RUNE_POWER_UPDATE" },
    poll = true,
    GetCurrent = function(unit)
        if unit ~= "player" or not GetRuneCooldown then return 0 end
        local ready = 0
        for i = 1, 6 do
            local _, _, runeReady = GetRuneCooldown(i)
            if runeReady then ready = ready + 1 end
        end
        return ready
    end,
    GetMax = function() return 6 end,
}
table.insert(order, "RUNES")

--------------------------------------------------------------------------
-- Enhancement Maelstrom Weapon
-- A buff, not a power type: its stacks (0 to 10) are the value. The
-- Maelstrom Weapon buff is on the game's list of auras never hidden from
-- addons (the probe checks it); a hidden or missing count reads as 0.
-- overflowAt: a pip group or a block-style bar shows 5 pips, and stacks 6
-- to 10 light them a second time in the overcharge look (on by default;
-- off with cfg.pip.overflow false on a group, cfg.overflow false on a bar).
-- The overcharge color is the bar's own (AR.OverchargeColor).
-- The game has no pips of its own for it, so there is no Blizzard style.
--------------------------------------------------------------------------

AR.MAELSTROM_WEAPON_SPELL = 344179

Defs.MAELSTROM_WEAPON = {
    key = "MAELSTROM_WEAPON",
    label = "Maelstrom Weapon (Enhancement)",
    segmented = true,
    color = { 0.25, 0.55, 1.0 },
    overflowAt = 5,
    events = { "UNIT_AURA" },
    GetCurrent = function(unit)
        if unit ~= "player" or not (C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID) then return 0 end
        local ok, aura = pcall(C_UnitAuras.GetPlayerAuraBySpellID, AR.MAELSTROM_WEAPON_SPELL)
        if not ok or type(aura) ~= "table" then return 0 end
        local n = aura.applications
        if AR.IsSecret and AR.IsSecret(n) then return 0 end
        n = tonumber(n) or 0
        return math.max(0, math.min(10, n))
    end,
    GetMax = function() return 10 end,
}
table.insert(order, "MAELSTROM_WEAPON")

--------------------------------------------------------------------------
-- Vengeance Soul Fragments
-- The count of fragments, read from Soul Cleave's cast count (the way the
-- game's own fragment display reads it). In combat the count is secret
-- and is passed on untouched. Up to 12.1 the pips' status bars draw it
-- (Bar:ShowSecretPips); from 12.2 the game refuses that and the pip step
-- fonts draw it instead. The count kept by hand in SoulCount.lua is the
-- backup if those fonts don't load.
--------------------------------------------------------------------------

AR.SOUL_FRAGMENTS_SPELL = 228477 -- Soul Cleave
AR.SOUL_FRAGMENTS_MAX = 6

Defs.SOUL_FRAGMENTS = {
    key = "SOUL_FRAGMENTS",
    label = "Soul Fragments (Vengeance)",
    segmented = true,
    color = { 0.55, 0.25, 0.85 },
    -- In combat the count is secret; the pips draw it with status bars.
    secretPips = true,
    -- The count changes without a dependable event, so it is also re-read
    -- on the 0.2 second timer.
    poll = true,
    events = { "SPELL_UPDATE_USES", "SPELL_UPDATE_CHARGES", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_AURA" },
    GetCurrent = function(unit)
        if unit ~= "player" or not (C_Spell and C_Spell.GetSpellCastCount) then return 0 end
        local ok, n = pcall(C_Spell.GetSpellCastCount, AR.SOUL_FRAGMENTS_SPELL)
        if not ok or n == nil then return 0 end
        if AR.IsSecret and AR.IsSecret(n) then
            -- The secret count goes on as it is: the pips draw it with
            -- status bars, or from 12.2 with the pip step fonts (Bar.lua).
            -- Only if 12.2 refuses the status bars and the fonts don't load
            -- does the hand count stand in (SoulCount.lua).
            if AR.SoulCount and AR.SecretCountRefused and AR.SecretCountRefused(n)
                and not (AR.PipFontsWork and AR.PipFontsWork()) then
                return AR.SoulCount.Get()
            end
            return n
        end
        n = tonumber(n) or 0
        n = math.max(0, math.min(AR.SOUL_FRAGMENTS_MAX, n))
        if AR.SoulCount then AR.SoulCount.Sync(n) end
        return n
    end,
    GetMax = function() return AR.SOUL_FRAGMENTS_MAX end,
}
table.insert(order, "SOUL_FRAGMENTS")

--------------------------------------------------------------------------
-- Blood Bone Shield
-- The stacks of Bone Shield as points. The buff itself can't be read in
-- combat, but Marrowrend's cast count is the number of stacks, like Soul
-- Cleave's is the number of Soul Fragments: secret in combat, drawn by the
-- pips the same way. [tested in game on 12.1.7, December 29, 2026: the
-- count followed the buff through 5 and 9 stacks in combat]
-- The most stacks (10, or 12 with a talent) is asked of the game.
--------------------------------------------------------------------------

AR.BONE_SHIELD = { SPELL = 195182, BUFF = 195181, MAX = 10 } -- Marrowrend, Bone Shield

Defs.BONE_SHIELD = {
    key = "BONE_SHIELD",
    label = "Bone Shield (Blood)",
    segmented = true,
    color = { 0.86, 0.80, 0.68 },
    secretPips = true,
    -- A group can show half as many pips and overcharge them for the second
    -- half of the stacks (cfg.pip.overflow true; off unless picked).
    overflowHalf = true,
    poll = true,
    events = { "SPELL_UPDATE_USES", "SPELL_UPDATE_CHARGES", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_AURA" },
    GetCurrent = function(unit)
        if unit ~= "player" or not (C_Spell and C_Spell.GetSpellCastCount) then return 0 end
        local ok, n = pcall(C_Spell.GetSpellCastCount, AR.BONE_SHIELD.SPELL)
        if not ok or n == nil then return 0 end
        if AR.IsSecret and AR.IsSecret(n) then return n end
        return math.max(0, tonumber(n) or 0)
    end,
    GetMax = function()
        if C_Spell and C_Spell.GetSpellMaxCumulativeAuraApplications then
            local ok, n = pcall(C_Spell.GetSpellMaxCumulativeAuraApplications, AR.BONE_SHIELD.BUFF)
            if ok and n ~= nil and not (AR.IsSecret and AR.IsSecret(n)) and type(n) == "number" and n >= 1 and n <= 15 then
                AR.BONE_SHIELD.MAX = n
            end
        end
        return AR.BONE_SHIELD.MAX
    end,
}
table.insert(order, "BONE_SHIELD")

--------------------------------------------------------------------------
-- Brewmaster Stagger
-- The staggered damage pool shown as a share of maximum health. The fill
-- turns yellow at 30% and red at 60%, the same steps the game's own
-- stagger bar uses; these colors replace the bar's own.
--------------------------------------------------------------------------

Defs.STAGGER = {
    key = "STAGGER",
    label = "Stagger (Brewmaster)",
    segmented = false,
    color = { 0.2, 0.8, 0.2 },
    events = { "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_AURA" },
    poll = true,
    colorThresholds = {
        { pct = 0.00, r = 0.20, g = 0.80, b = 0.20 },
        { pct = 0.30, r = 0.95, g = 0.85, b = 0.20 },
        { pct = 0.60, r = 0.90, g = 0.15, b = 0.15 },
    },
    GetCurrent = function(unit)
        if unit ~= "player" or not UnitStagger then return 0 end
        return UnitStagger(unit)
    end,
    GetMax = function(unit) return (UnitHealthMax(unit)) end,
}
table.insert(order, "STAGGER")

--------------------------------------------------------------------------
-- Devourer Souls
-- The souls a Devourer Demon Hunter collects, read the way the game's own
-- bar reads them (Blizzard_UnitFrame/DemonHunterSoulFragmentsBar.lua,
-- live branch, December 2026): outside Void Metamorphosis, the stacks of
-- Dark Heart toward the transformation (out of 50, or 35 with Soul
-- Glutton: the most stacks Dark Heart can have); inside it, the stacks of
-- Silence the Whispers toward the next Collapsing Star (out of its cost).
-- Up to 50 is too many for pips, so it is a smooth bar only, like Fury.
-- If the game hides the stacks in combat they are passed on untouched and
-- drawn by the secret-value fill (Bar:ShowSecretValue).
--------------------------------------------------------------------------

AR.DEVOURER = {
    VOID_META = 1217607,     -- Void Metamorphosis
    DARK_HEART = 1225789,    -- Dark Heart: souls toward Void Metamorphosis
    WHISPERS = 1227702,      -- Silence the Whispers: souls toward Collapsing Star
    META_COST = 50,          -- Used only if the game's own number can't be read.
    STAR_COST = 30,
}

-- Returns the player's aura with spellID, or nil.
local function PlayerAura(spellID)
    if not (C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID) then return nil end
    local ok, aura = pcall(C_UnitAuras.GetPlayerAuraBySpellID, spellID)
    if ok and type(aura) == "table" then return aura end
    return nil
end

-- Returns true while the player is in Void Metamorphosis.
function AR.InVoidMetamorphosis()
    return PlayerAura(AR.DEVOURER.VOID_META) ~= nil
end

Defs.DEVOURER_SOULS = {
    key = "DEVOURER_SOULS",
    label = "Souls (Devourer)",
    segmented = false,
    color = { 0.42, 0.22, 0.95 },
    -- The stacks change with auras; the timer also catches the switch in
    -- and out of Void Metamorphosis.
    poll = true,
    events = { "UNIT_AURA", "UNIT_SPELLCAST_SUCCEEDED" },
    GetCurrent = function(unit)
        if unit ~= "player" then return 0 end
        local aura = PlayerAura(AR.InVoidMetamorphosis() and AR.DEVOURER.WHISPERS or AR.DEVOURER.DARK_HEART)
        if not aura then return 0 end
        local n = aura.applications
        if AR.IsSecret and AR.IsSecret(n) then return n end
        return tonumber(n) or 0
    end,
    GetMax = function(unit)
        if AR.InVoidMetamorphosis() then
            if type(GetCollapsingStarCost) == "function" then
                local ok, n = pcall(GetCollapsingStarCost)
                if ok and n ~= nil and (AR.IsSecret and AR.IsSecret(n) or (tonumber(n) or 0) > 0) then return n end
            end
            return AR.DEVOURER.STAR_COST
        end
        if C_Spell and C_Spell.GetSpellMaxCumulativeAuraApplications then
            local ok, n = pcall(C_Spell.GetSpellMaxCumulativeAuraApplications, AR.DEVOURER.DARK_HEART)
            if ok and n ~= nil and (AR.IsSecret and AR.IsSecret(n) or (tonumber(n) or 0) > 0) then return n end
        end
        return AR.DEVOURER.META_COST
    end,
}
table.insert(order, "DEVOURER_SOULS")

--------------------------------------------------------------------------
-- Icons
-- The game has no icon of its own for a resource, so each one borrows a
-- spell or item icon that reads as that resource. The numbers are the
-- icons' game file numbers.
--------------------------------------------------------------------------

AR.ResourceIcons = {
    HEALTH = 135907,         -- spell_holy_flashheal
    MANA = 132841,           -- inv_elemental_mote_mana
    RAGE = 237553,           -- spell_misc_emotionangry
    FOCUS = 461846,          -- ability_hunter_focusfire
    ENERGY = 136048,         -- spell_nature_lightning
    RUNIC_POWER = 135773,    -- spell_deathknight_frostpresence
    LUNAR_POWER = 136096,    -- spell_nature_starfall
    MAELSTROM = 136026,      -- spell_nature_earthshock
    INSANITY = 458969,       -- spell_priest_shadoworbs
    FURY = 1305156,          -- ability_demonhunter_eyebeam
    PAIN = 1344654,          -- ability_demonhunter_torment
    COMBO_POINTS = 132292,   -- ability_rogue_eviscerate
    SOUL_SHARDS = 134075,    -- inv_misc_gem_amethyst_02
    HOLY_POWER = 135920,     -- spell_holy_holybolt
    CHI = 606541,            -- ability_monk_chiwave
    ARCANE_CHARGES = 135728, -- spell_arcane_arcane01
    ESSENCE = 4630437,       -- ability_evoker_essenceburst
    RUNES = 237529,          -- spell_deathknight_runetap
    STAGGER = 611419,        -- monk_stance_drunkenox
    MAELSTROM_WEAPON = 237584, -- spell_shaman_maelstromweapon
}

-- Returns the icon for a resource key. Primary Power (auto) takes the
-- icon of the power the player has right now, and mana's when that
-- cannot be read.
function AR.ResourceIcon(key)
    -- Devourer Souls take Void Metamorphosis's icon, asked of the game.
    if key == "DEVOURER_SOULS" and C_Spell and C_Spell.GetSpellTexture then
        local ok, icon = pcall(C_Spell.GetSpellTexture, AR.DEVOURER.VOID_META)
        if ok and icon then return icon end
        return "Interface\\Icons\\Ability_DemonHunter_SoulCleave"
    end
    -- Soul Fragments take Soul Cleave's icon, asked of the game.
    if key == "SOUL_FRAGMENTS" and C_Spell and C_Spell.GetSpellTexture then
        local ok, icon = pcall(C_Spell.GetSpellTexture, AR.SOUL_FRAGMENTS_SPELL)
        if ok and icon then return icon end
        return "Interface\\Icons\\Ability_DemonHunter_SoulCleave"
    end
    -- Bone Shield takes its buff's icon.
    if key == "BONE_SHIELD" and C_Spell and C_Spell.GetSpellTexture then
        local ok, icon = pcall(C_Spell.GetSpellTexture, AR.BONE_SHIELD.BUFF)
        return ok and icon or "Interface\\Icons\\Ability_DeathKnight_BoneShield"
    end
    if key == "POWER" then
        local token
        if type(UnitPowerType) == "function" then
            local ok, _, name = pcall(UnitPowerType, "player")
            if ok and type(name) == "string" then token = name end
        end
        return AR.ResourceIcons[token] or AR.ResourceIcons.MANA
    end
    return AR.ResourceIcons[key]
end

--------------------------------------------------------------------------
-- Class and hero talent icons (the icon and ring's Class icon and Hero
-- talent choices)
--------------------------------------------------------------------------

-- Class tokens as the round class icon atlases spell them.
AR.CLASS_ICON_NAMES = {
    DEATHKNIGHT = "DeathKnight", DEMONHUNTER = "DemonHunter", DRUID = "Druid", EVOKER = "Evoker",
    HUNTER = "Hunter", MAGE = "Mage", MONK = "Monk", PALADIN = "Paladin", PRIEST = "Priest",
    ROGUE = "Rogue", SHAMAN = "Shaman", WARLOCK = "Warlock", WARRIOR = "Warrior",
}

-- Returns true when the game knows atlas (or can't say).
local function AtlasExists(atlas)
    if type(atlas) ~= "string" or atlas == "" then return false end
    if C_Texture and type(C_Texture.GetAtlasInfo) == "function" then
        local ok, info = pcall(C_Texture.GetAtlasInfo, atlas)
        return ok and info ~= nil
    end
    return true
end

-- Returns the player's round class crest: the class hall crest atlas
-- ("ClassHall-Circle-<Class>", a round class emblem in a gold frame). Evoker
-- has no class hall crest, so it gets the icon of the hero talents in use;
-- with none chosen it returns nil and AR.ClassFallbackIcon gives a round
-- picture instead. Returns the atlas, or nil when none is known.
function AR.ClassIconAtlas()
    local token
    if type(UnitClass) == "function" then
        local ok, _, t = pcall(UnitClass, "player")
        if ok then token = t end
    end
    local name = token and AR.CLASS_ICON_NAMES[token]
    if not name then return nil end
    if token == "EVOKER" then
        local hero = AR.HeroTalentAtlas()
        return hero
    end
    local atlas = "ClassHall-Circle-" .. name
    if AtlasExists(atlas) then return atlas end
    return nil
end

-- Returns the picture shown in a round Class icon when ClassIconAtlas gives
-- none (an Evoker with no hero talents, such as below their level): the
-- current spec's icon, or the square Evoker class icon. Both are drawn
-- through the round mask. Returns a texture (path or file ID), or nil.
AR.EVOKER_CLASS_ICON = "Interface\\Icons\\ClassIcon_Evoker"
function AR.ClassFallbackIcon()
    local token
    if type(UnitClass) == "function" then
        local ok, _, t = pcall(UnitClass, "player")
        if ok then token = t end
    end
    if token ~= "EVOKER" then return nil end
    if type(GetSpecialization) == "function" and type(GetSpecializationInfo) == "function" then
        local okS, index = pcall(GetSpecialization)
        if okS and index then
            local okI, _, _, _, icon = pcall(GetSpecializationInfo, index)
            if okI and icon then return icon end
        end
    end
    return AR.EVOKER_CLASS_ICON
end

-- Returns the atlas of the hero talents in use (the game's own icon for
-- the hero talent tree, such as talents-heroclass-mage-sunfury), or nil
-- with none chosen or where the game has no hero talents.
function AR.HeroTalentAtlas()
    if not (C_ClassTalents and type(C_ClassTalents.GetActiveHeroTalentSpec) == "function"
        and type(C_ClassTalents.GetActiveConfigID) == "function"
        and C_Traits and type(C_Traits.GetSubTreeInfo) == "function") then
        return nil
    end
    local ok, subTree = pcall(C_ClassTalents.GetActiveHeroTalentSpec)
    if not ok or not subTree then return nil end
    local okC, configID = pcall(C_ClassTalents.GetActiveConfigID)
    if not okC or not configID then return nil end
    local okI, info = pcall(C_Traits.GetSubTreeInfo, configID, subTree)
    local atlas = okI and type(info) == "table" and info.iconElementID or nil
    if AtlasExists(atlas) then return atlas end
    return nil
end

-- Returns the name of the hero talents in use (such as "Sunfury"), or nil.
function AR.HeroTalentName()
    if not (C_ClassTalents and type(C_ClassTalents.GetActiveHeroTalentSpec) == "function"
        and type(C_ClassTalents.GetActiveConfigID) == "function"
        and C_Traits and type(C_Traits.GetSubTreeInfo) == "function") then
        return nil
    end
    local ok, subTree = pcall(C_ClassTalents.GetActiveHeroTalentSpec)
    if not ok or not subTree then return nil end
    local okC, configID = pcall(C_ClassTalents.GetActiveConfigID)
    if not okC or not configID then return nil end
    local okI, info = pcall(C_Traits.GetSubTreeInfo, configID, subTree)
    local name = okI and type(info) == "table" and info.name or nil
    return type(name) == "string" and name ~= "" and name or nil
end

--------------------------------------------------------------------------
-- Lookup
--------------------------------------------------------------------------

-- Returns the definition for a resource key, or nil.
function AR.GetResourceDef(key)
    return Defs[key]
end

-- Returns the display label for a resource key.
function AR.ResourceLabel(key)
    local def = Defs[key]
    return def and def.label or tostring(key or "")
end

-- Returns true when the resource is drawn as pips (and the bar is not
-- set to smooth).
function AR.IsSegmented(cfg)
    local def = cfg and Defs[cfg.resource]
    return (def and def.segmented and not cfg.forceSmooth) and true or false
end

--------------------------------------------------------------------------
-- Resources offered in the Resource menu
-- In World of Warcraft: Forever the game still knows every power type, but
-- only the nine original classes are played, so the menu offers health,
-- primary power and the resources the player's class uses there. A bar
-- saved with any other resource keeps working; it is only left out of the
-- menu. The live game offers every resource.
--------------------------------------------------------------------------

AR.FOREVER_CLASS_RESOURCES = {
    WARRIOR = { "RAGE" },
    ROGUE   = { "ENERGY", "COMBO_POINTS" },
    DRUID   = { "MANA", "RAGE", "ENERGY", "COMBO_POINTS" },
    HUNTER  = { "MANA" },
    MAGE    = { "MANA" },
    PALADIN = { "MANA" },
    PRIEST  = { "MANA" },
    SHAMAN  = { "MANA" },
    WARLOCK = { "MANA" },
}

-- Returns the resource keys the Resource menu lists, in menu order. current
-- (a bar's saved resource) is always included so the menu can show it.
function AR.MenuResources(current)
    if not NS.IsForever then return AR.ResourceOrder end
    local allowed = { HEALTH = true, POWER = true }
    local classToken = select(2, UnitClass("player"))
    for _, key in ipairs(AR.FOREVER_CLASS_RESOURCES[classToken] or {}) do allowed[key] = true end
    if current then allowed[current] = true end
    local list = {}
    for _, key in ipairs(AR.ResourceOrder) do
        if allowed[key] then list[#list + 1] = key end
    end
    return list
end

-- Resources counted in points: they belong to Pip Studio, not to
-- Resource Bars.
AR.PIP_ONLY_RESOURCES = {
    COMBO_POINTS = true, SOUL_SHARDS = true, HOLY_POWER = true, CHI = true,
    ARCANE_CHARGES = true, ESSENCE = true, RUNES = true,
    MAELSTROM_WEAPON = true, SOUL_FRAGMENTS = true, BONE_SHIELD = true,
}

-- Returns the Resource Bars resource menu: AR.MenuResources without the
-- class points of AR.PIP_ONLY_RESOURCES and without resources the
-- character's class never has, except current (a bar saved with one
-- keeps it in its menu).
function AR.BarMenuResources(current)
    local list = {}
    for _, key in ipairs(AR.MenuResources(current)) do
        if (not AR.PIP_ONLY_RESOURCES[key] and AR.ClassCanUse(key)) or key == current then list[#list + 1] = key end
    end
    return list
end

-- Returns true when some spec of the character's class can use a
-- resource (Health and Primary Power always; every resource when the
-- class or its specs aren't known, and in WoW Forever). A druid can use
-- Mana, Energy, Rage, Combo Points and Astral Power; a rogue Energy and
-- Combo Points (December 20, 2026).
function AR.ClassCanUse(resource)
    if NS.IsForever then return true end
    local _, classToken = UnitClass("player")
    for _, c in ipairs(AR.CLASS_SPECS or {}) do
        if c[1] == classToken then
            for _, sp in ipairs(c[3]) do
                if AR.SpecCanUse(resource, sp[1]) then return true end
            end
            return false
        end
    end
    return true
end

--------------------------------------------------------------------------
-- Which specs can use which resource
-- A bar loads only in specs that can use its resource. The list is kept
-- here, by spec ID, instead of being read from the game: in Midnight a
-- power value can be secret in combat and a frame can't be shown or
-- hidden from a secret, while a spec ID is never secret.
--   main  the spec's own resources, the ones it plays around
--   has   resources the spec has but rarely watches (Mana for an
--         Elemental shaman, a Ret paladin or a Shadow priest; a druid's
--         other forms)
-- Every spec uses Health and Primary Power (auto). A resource a spec has
-- in neither list is one it can't use. A spec ID missing from the list
-- (a spec added after this list) can use every resource.
-- In World of Warcraft: Forever there are no specs, so every bar loads.
--------------------------------------------------------------------------

-- Classes in the game's order, each with its specs in the game's order:
-- { class token, class name, { { specID, spec name }, ... } }. The names
-- are used when the game can't name a spec (GetSpecializationInfoByID).
AR.CLASS_SPECS = {
    { "WARRIOR", "Warrior", { { 71, "Arms" }, { 72, "Fury" }, { 73, "Protection" } } },
    { "PALADIN", "Paladin", { { 65, "Holy" }, { 66, "Protection" }, { 70, "Retribution" } } },
    { "HUNTER", "Hunter", { { 253, "Beast Mastery" }, { 254, "Marksmanship" }, { 255, "Survival" } } },
    { "ROGUE", "Rogue", { { 259, "Assassination" }, { 260, "Outlaw" }, { 261, "Subtlety" } } },
    { "PRIEST", "Priest", { { 256, "Discipline" }, { 257, "Holy" }, { 258, "Shadow" } } },
    { "DEATHKNIGHT", "Death Knight", { { 250, "Blood" }, { 251, "Frost" }, { 252, "Unholy" } } },
    { "SHAMAN", "Shaman", { { 262, "Elemental" }, { 263, "Enhancement" }, { 264, "Restoration" } } },
    { "MAGE", "Mage", { { 62, "Arcane" }, { 63, "Fire" }, { 64, "Frost" } } },
    { "WARLOCK", "Warlock", { { 265, "Affliction" }, { 266, "Demonology" }, { 267, "Destruction" } } },
    { "MONK", "Monk", { { 268, "Brewmaster" }, { 270, "Mistweaver" }, { 269, "Windwalker" } } },
    { "DRUID", "Druid", { { 102, "Balance" }, { 103, "Feral" }, { 104, "Guardian" }, { 105, "Restoration" } } },
    { "DEMONHUNTER", "Demon Hunter", { { 577, "Havoc" }, { 581, "Vengeance" }, { 1480, "Devourer" } } },
    { "EVOKER", "Evoker", { { 1467, "Devastation" }, { 1468, "Preservation" }, { 1473, "Augmentation" } } },
}

local DRUID_FORMS = { "ENERGY", "COMBO_POINTS", "RAGE", "MANA" }
AR.SPEC_RESOURCES = {
    [71] = { main = { "RAGE" } }, [72] = { main = { "RAGE" } }, [73] = { main = { "RAGE" } },
    [65] = { main = { "MANA", "HOLY_POWER" } },
    [66] = { main = { "HOLY_POWER" }, has = { "MANA" } },
    [70] = { main = { "HOLY_POWER" }, has = { "MANA" } },
    [253] = { main = { "FOCUS" } }, [254] = { main = { "FOCUS" } }, [255] = { main = { "FOCUS" } },
    [259] = { main = { "ENERGY", "COMBO_POINTS" } }, [260] = { main = { "ENERGY", "COMBO_POINTS" } },
    [261] = { main = { "ENERGY", "COMBO_POINTS" } },
    [256] = { main = { "MANA" } }, [257] = { main = { "MANA" } },
    [258] = { main = { "INSANITY" }, has = { "MANA" } },
    [250] = { main = { "RUNIC_POWER", "RUNES", "BONE_SHIELD" } }, [251] = { main = { "RUNIC_POWER", "RUNES" } },
    [252] = { main = { "RUNIC_POWER", "RUNES" } },
    [262] = { main = { "MAELSTROM" }, has = { "MANA" } },
    [263] = { main = { "MAELSTROM_WEAPON" }, has = { "MANA" } },
    [264] = { main = { "MANA" } },
    [62] = { main = { "MANA", "ARCANE_CHARGES" } },
    [63] = { has = { "MANA" } }, [64] = { has = { "MANA" } },
    [265] = { main = { "SOUL_SHARDS" }, has = { "MANA" } }, [266] = { main = { "SOUL_SHARDS" }, has = { "MANA" } },
    [267] = { main = { "SOUL_SHARDS" }, has = { "MANA" } },
    [268] = { main = { "ENERGY", "STAGGER" }, has = { "MANA" } },
    [269] = { main = { "ENERGY", "CHI" }, has = { "MANA" } },
    [270] = { main = { "MANA" } },
    [102] = { main = { "LUNAR_POWER" }, has = DRUID_FORMS },
    [103] = { main = { "ENERGY", "COMBO_POINTS" }, has = DRUID_FORMS },
    [104] = { main = { "RAGE" }, has = DRUID_FORMS },
    [105] = { main = { "MANA" }, has = DRUID_FORMS },
    [577] = { main = { "FURY" } }, [581] = { main = { "FURY", "SOUL_FRAGMENTS" }, has = { "PAIN" } }, [1480] = { main = { "FURY", "DEVOURER_SOULS" } },
    [1467] = { main = { "ESSENCE" }, has = { "MANA" } },
    [1468] = { main = { "MANA", "ESSENCE" } },
    [1473] = { main = { "ESSENCE" }, has = { "MANA" } },
}

-- Resources every spec uses.
local EVERY_SPEC = { HEALTH = true, POWER = true }

-- Returns how a spec uses a resource: "MAIN", "HAS" or "NONE". nil when
-- the spec isn't in the list (it may use anything).
function AR.ResourceRole(resource, specID)
    if EVERY_SPEC[resource] then return "MAIN" end
    local entry = specID and AR.SPEC_RESOURCES[specID]
    if not entry then return nil end
    for _, key in ipairs(entry.main or {}) do if key == resource then return "MAIN" end end
    for _, key in ipairs(entry.has or {}) do if key == resource then return "HAS" end end
    return "NONE"
end

-- Returns true when a spec can use a resource.
function AR.SpecCanUse(resource, specID)
    return AR.ResourceRole(resource, specID) ~= "NONE"
end

-- Returns a spec's name, icon, class token and class name. The game's
-- own name and icon are used when it has them.
function AR.SpecInfo(specID)
    local name, icon, token, className
    for _, c in ipairs(AR.CLASS_SPECS) do
        for _, s in ipairs(c[3]) do
            if s[1] == specID then name, token, className = s[2], c[1], c[2] end
        end
    end
    if type(GetSpecializationInfoByID) == "function" then
        local ok, id, gName, _, gIcon, _, gToken, gClass = pcall(GetSpecializationInfoByID, specID)
        if ok and id == specID then
            name, icon = gName or name, gIcon
            token, className = gToken or token, gClass or className
        end
    end
    return name or ("Spec " .. tostring(specID)), icon, token, className
end

-- Returns the class token of a spec, or nil.
function AR.SpecClass(specID)
    for _, c in ipairs(AR.CLASS_SPECS) do
        for _, s in ipairs(c[3]) do
            if s[1] == specID then return c[1] end
        end
    end
    return nil
end
