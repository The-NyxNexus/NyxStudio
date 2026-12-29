-- NyxStudio/Modules/Cooldowns/HUD.lua
-- Last updated: December 29, 2026 12:55am Pacific
--
-- Starting layouts (December 20, 2026): Luxthos's Cooldown Manager layout
-- for each spec (HUDLayouts.lua, luxthos.com), merged with the game's
-- defaults for whatever his layout leaves as it is; a spec without one
-- uses the game's defaults alone.
--
-- The Blizzard-style HUD (December 20, 2026; plan in the Project:
-- claude/blizzard-style-hud-plan.md). Builds a HUD for the spec in use from
-- the game's own Cooldown Manager defaults for that spec, in NyxStudio's
-- trackers and buff bars:
--   Main row        the spec's default Essential cooldowns, 45 by 35,
--                   bouncing with a glow while ready
--   Utility row     its default Utility cooldowns, round with a ring and no
--                   border, 30 by 30, a pulse once when ready
--   Totems row      Shaman only (HUD.TOTEMS, December 20, 2026): the totems
--                   the layout has in Utility, same look as Utility; totems
--                   on the main row stay there
--   Defensives row  the class's main defensives (HUD.DEFENSIVES), taken out
--                   of the two rows above, same look as Utility
--   Buff icons      its default Tracked Buffs, 45 by 35, a pulse once
--   Buff bars       its default Tracked Bars, as NyxStudio buff bars, in
--                   Nyx style (the class's NyxStudio look) or Blizzard
--                   style (the Nyx bar skinned like the game's)
-- Rows hold up to Tracker.MAX_ITEMS icons; a longer list takes more rows.
-- Spells not learned or not talented stay in the rows (learned ones
-- first) and are hidden by the tracker until they are learned. Every row
-- grows from the middle.
--
-- Each row is a normal tracker locked to its spec (loadOn.specs), so the
-- player's other trackers stay and switching spec swaps which HUD shows
-- (December 20, 2026: "Spec-locked rows"). The rows sit in two
-- groups: "Nyx HUD: <Spec> <Class>" (main, utility, defensives) and
-- "<Spec> <Class> Buffs" (buff icons and bars), snapped on top of it. Rows
-- in the HUD group keep their own Visibility (cfg.ownRules), so each part
-- can show in combat, out of combat or always (the guide's choice); "never"
-- turns the row off (its settings kept). The buff group's Visibility is
-- the buffs' choice; "never" leaves the buffs out.
--
-- Where the defaults come from (tested on retail and on the PTR,
-- December 20, 2026): row membership from C_CooldownViewer's category
-- sets (Essential 0, Utility 1, Tracked Buffs 2, Tracked Bars 3, unlearned
-- entries included), which always follow the spec in use; the entries the
-- game hides by default (-1, -2) are dropped using the defaults table of
-- the game's Cooldown Settings data provider
-- (CooldownViewerSettings:GetDataProvider().displayData.cooldownDefaultsByID),
-- once it is shown to belong to this spec (it can lag behind a spec change:
-- seen on Warrior, refreshed by opening the Cooldown Settings window).
-- Neither follows the player's own changes to the game's layout.

local ADDON_NAME, NS = ...
local AV = NS.AV
local CD = NS:Module("cooldowns")

local HUD = {}
CD.HUD = HUD

HUD.SEGMENTS = { "MAIN", "UTILITY", "TOTEMS", "DEFENSIVE", "BUFFS" }
HUD.SEGMENT_NAMES = { MAIN = "Main cooldowns", UTILITY = "Utility", TOTEMS = "Totems", DEFENSIVE = "Defensives", BUFFS = "Buffs" }
-- When a part shows: always, only in combat, only out of combat, or never.
HUD.SHOW_CHOICES = { "ALWAYS", "IN", "OUT", "NEVER" }
HUD.BAR_STYLES = { "NYX", "BLIZZARD" }
-- The HUD's size (December 20, 2026): every row's icons times this.
HUD.SIZE_CHOICES = { "SMALL", "REGULAR", "LARGE" }
HUD.SIZE_SCALE = { SMALL = 0.8, REGULAR = 1, LARGE = 1.25 }

-- Icon sizes (width, height) per part.
HUD.SIZES = {
    MAIN = { 45, 35 },
    UTILITY = { 30, 30 },
    TOTEMS = { 30, 30 },
    DEFENSIVE = { 30, 30 },
    BUFFS = { 45, 35 },
}
-- Where the main row sits (its middle, from the middle of the screen),
-- and the gaps between rows.
HUD.MAIN_Y = -150
-- Where the HUD starts (the guide's Placement, December 20, 2026): the
-- main row's middle, from the middle of the screen. Bottom and Top leave
-- room for the rows and bars above or below; Left and Right sit a
-- quarter of the screen across. Move mode fine-tunes it after.
HUD.PLACE_CHOICES = { "MIDDLE", "BOTTOM", "TOP", "LEFT", "RIGHT" }
function HUD.PlaceOffset(place)
    local w = (UIParent and UIParent.GetWidth and UIParent:GetWidth()) or 1920
    local h = (UIParent and UIParent.GetHeight and UIParent:GetHeight()) or 1080
    if place == "BOTTOM" then return 0, math.floor(-h / 2 + 200 + 0.5) end
    if place == "TOP" then return 0, math.floor(h / 2 - 260 + 0.5) end
    if place == "LEFT" then return math.floor(-w / 4 + 0.5), -60 end
    if place == "RIGHT" then return math.floor(w / 4 + 0.5), -60 end
    return 0, HUD.MAIN_Y
end
HUD.ROW_GAP = 6
HUD.SPACING = 4
-- The gap between stacked buff bars (7 from December 22, 2026: a little
-- more room between them).
HUD.BAR_GAP = 7
-- A HUD buff bar's thickness at Regular size, per bar style (times
-- HUD.SIZE_SCALE): about a fifth thinner than the bars' own defaults, and its length (the icon not included).
HUD.BAR_THICK = { NYX = 19, BLIZZARD = 24 }
HUD.BAR_LENGTH = 280

-- Makes a buff bar appearance HUD-sized: thinner than the bars' own
-- defaults, scaled with the HUD's size.
function HUD.SlimBarLook(look, barStyle, sizeChoice)
    if type(look) ~= "table" then return look end
    local k = HUD.SIZE_SCALE[sizeChoice or "REGULAR"] or 1
    look.barThickness = math.floor((HUD.BAR_THICK[barStyle] or HUD.BAR_THICK.NYX) * k + 0.5)
    look.barLength = math.floor(HUD.BAR_LENGTH * k + 0.5)
    return look
end

-- The game's default categories that mean "hidden by default".
HUD.HIDDEN_ACTIVE, HUD.HIDDEN_PASSIVE = -1, -2
-- How much of the current sets the defaults table must hold to count as
-- this spec's.
HUD.FRESH_SHARE = 0.9

-- Each class's main defensives, by spell name (Clod's short list,
-- December 20, 2026): personal defensives, externals and raid defensives.
-- A name the spec's defaults don't hold is skipped, so a name from
-- another spec or an older patch does no harm.
HUD.DEFENSIVES = {
    DEATHKNIGHT = { "Icebound Fortitude", "Anti-Magic Shell", "Anti-Magic Zone", "Vampiric Blood", "Lichborne", "Rune Tap", "Death Pact" },
    DEMONHUNTER = { "Blur", "Netherwalk", "Darkness", "Fiery Brand", "Demon Spikes" },
    DRUID = { "Barkskin", "Survival Instincts", "Frenzied Regeneration", "Renewal", "Ironbark", "Tranquility" },
    EVOKER = { "Obsidian Scales", "Renewing Blaze", "Zephyr", "Time Dilation", "Rewind" },
    HUNTER = { "Aspect of the Turtle", "Exhilaration", "Survival of the Fittest", "Fortitude of the Bear" },
    MAGE = { "Ice Block", "Ice Cold", "Alter Time", "Mirror Image", "Greater Invisibility", "Ice Barrier", "Blazing Barrier", "Prismatic Barrier", "Mass Barrier" },
    MONK = { "Fortifying Brew", "Diffuse Magic", "Dampen Harm", "Touch of Karma", "Celestial Brew", "Life Cocoon", "Zen Meditation" },
    PALADIN = { "Divine Shield", "Divine Protection", "Shield of Vengeance", "Ardent Defender", "Guardian of Ancient Kings", "Eye of Tyr",
        "Blessing of Protection", "Blessing of Sacrifice", "Blessing of Spellwarding", "Lay on Hands", "Aura Mastery" },
    PRIEST = { "Desperate Prayer", "Dispersion", "Fade", "Vampiric Embrace", "Pain Suppression", "Guardian Spirit", "Power Word: Barrier" },
    ROGUE = { "Cloak of Shadows", "Evasion", "Feint", "Crimson Vial" },
    -- Stone Bulwark Totem left out: removed in Midnight. Spirit Link Totem
    -- left out: Restoration keeps it on the main row (HUD.KEEP).
    SHAMAN = { "Astral Shift", "Earth Elemental", "Ancestral Guidance" },
    WARLOCK = { "Unending Resolve", "Dark Pact" },
    WARRIOR = { "Die by the Sword", "Enraged Regeneration", "Shield Wall", "Last Stand", "Rallying Cry", "Spell Reflection", "Bitter Immunity" },
}

-- Each class's totems, by spell name (December 20, 2026; only Shaman has
-- them). A totem the layout has in Utility goes to the Totems row; one on
-- the main row stays there (a cooldown). Names the spec doesn't offer do
-- no harm.
HUD.TOTEMS = {
    SHAMAN = { "Capacitor Totem", "Earthbind Totem", "Earthgrab Totem", "Tremor Totem", "Poison Cleansing Totem",
        "Wind Rush Totem", "Healing Stream Totem", "Healing Tide Totem", "Spirit Link Totem", "Surging Totem",
        "Earthen Wall Totem", "Ancestral Protection Totem", "Mana Tide Totem", "Cloudburst Totem", "Grounding Totem",
        "Counterstrike Totem", "Static Field Totem", "Skyfury Totem", "Totemic Projection" },
}

-- Spells that keep a row whatever the layout or the lists above say, per
-- spec ID (December 20, 2026, from a Shaman player): MAIN is the cooldown row.
HUD.KEEP = {
    [264] = { ["Healing Stream Totem"] = "MAIN", ["Spirit Link Totem"] = "MAIN", ["Surging Totem"] = "MAIN" }, -- Restoration Shaman
    [263] = { ["Surging Totem"] = "MAIN", ["Healing Stream Totem"] = "UTILITY" },                             -- Enhancement Shaman
    [262] = { ["Healing Stream Totem"] = "UTILITY" },                                                         -- Elemental Shaman
}

-- Returns the parts a class's HUD has: Totems only for a class with them.
function HUD.SegmentsFor(classFile)
    local out = {}
    for _, seg in ipairs(HUD.SEGMENTS) do
        if seg ~= "TOTEMS" or HUD.TOTEMS[classFile or ""] then out[#out + 1] = seg end
    end
    return out
end

local function Print(msg)
    if NS.Print then NS.Print(msg) else print("NyxStudio: " .. tostring(msg)) end
end

local function IsSecret(v)
    return type(issecretvalue) == "function" and issecretvalue(v) or false
end

--------------------------------------------------------------------------
-- The character
--------------------------------------------------------------------------

-- Returns the spec in use: id, name, and the class's name and file name.
function HUD.CurrentSpec()
    local specID = AV.CurrentSpecID and AV.CurrentSpecID()
    if not specID then return nil end
    local specName
    if type(GetSpecializationInfoByID) == "function" then
        local ok, _, name = pcall(GetSpecializationInfoByID, specID)
        if ok then specName = name end
    end
    if not specName and type(GetSpecializationInfo) == "function" and type(GetSpecialization) == "function" then
        local ok, _, name = pcall(GetSpecializationInfo, GetSpecialization())
        if ok then specName = name end
    end
    local className, classFile
    if type(UnitClass) == "function" then className, classFile = UnitClass("player") end
    return specID, specName or "Spec", className or "", classFile or ""
end

-- Returns the HUD's name for a spec ("Windwalker Monk").
function HUD.SpecLabel(specName, className)
    return strtrim(((specName or "") .. " " .. (className or "")))
end

--------------------------------------------------------------------------
-- Reading the game's defaults
--------------------------------------------------------------------------

-- Returns the game's category set (cooldown IDs, unlearned included), or
-- an empty list.
local function CategorySet(cat)
    local cv = C_CooldownViewer
    if type(cv) ~= "table" or type(cv.GetCooldownViewerCategorySet) ~= "function" then return {} end
    local ok, ids = pcall(cv.GetCooldownViewerCategorySet, cat, true)
    if not ok or type(ids) ~= "table" then return {} end
    local out = {}
    for _, id in ipairs(ids) do
        if type(id) == "number" and not IsSecret(id) then out[#out + 1] = id end
    end
    return out
end
HUD._CategorySet = CategorySet

-- Returns the game's Cooldown Settings data provider, or nil.
local function DataProvider()
    local s = _G.CooldownViewerSettings
    if type(s) ~= "table" or type(s.GetDataProvider) ~= "function" then return nil end
    local ok, dp = pcall(s.GetDataProvider, s)
    return ok and type(dp) == "table" and dp or nil
end

-- Returns { [cooldownID] = default category } from the data provider, or
-- nil.
function HUD.DefaultsTable()
    local dp = DataProvider()
    local t = dp and type(dp.displayData) == "table" and dp.displayData.cooldownDefaultsByID
    if type(t) ~= "table" then return nil end
    local out, n = {}, 0
    for id, v in pairs(t) do
        local cat = type(v) == "table" and v.category or v
        if type(id) == "number" and type(cat) == "number" then out[id] = cat; n = n + 1 end
    end
    return n > 0 and out or nil
end

-- Returns true when the defaults table belongs to the spec in use: it
-- holds (nearly) every ID of the current sets.
function HUD.DefaultsFresh(defaults, sets)
    if not defaults then return false end
    local have, total = 0, 0
    for _, ids in pairs(sets) do
        for _, id in ipairs(ids) do
            total = total + 1
            if defaults[id] ~= nil then have = have + 1 end
        end
    end
    return total == 0 or have / total >= HUD.FRESH_SHARE
end

-- Returns the same { [cooldownID] = default category }, worked out from the
-- game's own description of each entry, or nil. An entry hidden by default
-- gets a category no row uses. For when the data provider's table is
-- another spec's: having the game build it again from here would make its
-- buff code fail in combat (Tracker.ListedInCDM).
function HUD.DefaultsFromGame(sets)
    local cv = C_CooldownViewer
    if type(cv) ~= "table" or type(cv.GetCooldownViewerCooldownInfo) ~= "function" then return nil end
    local hide = Enum and Enum.CooldownSetSpellFlags and Enum.CooldownSetSpellFlags.HideByDefault
    if type(hide) ~= "number" then return nil end
    local out, n = {}, 0
    for _, ids in pairs(sets) do
        for _, id in ipairs(ids) do
            local ok, info = pcall(cv.GetCooldownViewerCooldownInfo, id)
            if ok and type(info) == "table" and type(info.category) == "number" and type(info.flags) == "number"
                and not IsSecret(info.category) and not IsSecret(info.flags) then
                out[id] = bit.band(info.flags, hide) ~= 0 and -1 or info.category
                n = n + 1
            end
        end
    end
    return n > 0 and out or nil
end

-- Returns the name of an entry's spell, its spell ID and whether it is
-- learned.
local function EntryInfo(id)
    local T = CD.Tracker
    local info = T and T.GetCDMInfo and T.GetCDMInfo(id)
    if not info then return nil end
    local spellID = T.CDMDisplaySpell(info)
    local name = spellID and T.GetSpellName and T.GetSpellName(spellID)
    -- Learned: the Cooldown Manager's word, or the tracker's own check
    -- (the one that hides the icon), which counts talent replacements: on
    -- Restoration the Cooldown Manager called Chain Heal unlearned, so it
    -- was put in a second row on its own (seen December 20, 2026).
    local known = info.isKnown ~= false
    if not known and T._IsSpellKnownSafe and info.spellID then
        known = T._IsSpellKnownSafe(info.spellID) == true
    end
    return { cooldownID = id, spellID = info.spellID or spellID, displaySpellID = spellID, name = name, known = known }
end

-- Puts learned entries first, keeping the game's order otherwise.
local function LearnedFirst(list)
    local out = {}
    for _, e in ipairs(list) do if e.known then out[#out + 1] = e end end
    for _, e in ipairs(list) do if not e.known then out[#out + 1] = e end end
    return out
end

-- Returns the spell IDs of every PvP talent the spec can pick (all its PvP
-- talent slots), so the HUD can leave PvP-only spells out (December 20,
-- 2026: the HUD omits PvP-only spells). Empty when the game can't say.
function HUD.PvpSpells()
    local set = {}
    local S = C_SpecializationInfo
    if not (S and type(S.GetPvpTalentSlotInfo) == "function" and type(GetPvpTalentInfoByID) == "function") then return set end
    for slot = 1, 4 do
        local ok, info = pcall(S.GetPvpTalentSlotInfo, slot)
        if ok and type(info) == "table" and type(info.availableTalentIDs) == "table" then
            for _, tid in ipairs(info.availableTalentIDs) do
                local ok2, _, _, _, _, _, spellID = pcall(GetPvpTalentInfoByID, tid)
                if ok2 and type(spellID) == "number" then set[spellID] = true end
            end
        end
    end
    return set
end

-- Drops entries that show the same spell as one before them (by name),
-- across the lists given in order, keeping a learned one over one not
-- learned: on Elemental the game offers two Ancestral Swiftness entries
-- and two Earthquake entries (talent versions), and both showed
-- (December 20, 2026).
local function Dedupe(...)
    local lists = { ... }
    local where = {}  -- name -> { list, index }
    for li, list in ipairs(lists) do
        for i, e in ipairs(list) do
            local n = string.lower(e.name or "")
            local w = where[n]
            if not w then
                where[n] = { li, i }
            elseif e.known and not lists[w[1]][w[2]].known then
                lists[w[1]][w[2]].drop = true
                where[n] = { li, i }
            else
                e.drop = true
            end
        end
    end
    for li, list in ipairs(lists) do
        local out = {}
        for _, e in ipairs(list) do if not e.drop then out[#out + 1] = e end end
        lists[li] = out
    end
    return unpack(lists)
end
HUD._Dedupe = Dedupe

-- Reads the spec's default HUD from the game. Returns
--   { MAIN = {...}, UTILITY = {...}, DEFENSIVE = {...}, BUFF_ICONS = {...},
--     BUFF_BARS = {...}, fresh = true|false }
-- where each list holds { cooldownID, spellID, name, known }. classFile
-- picks the defensives and totems lists; specID the kept spells (HUD.KEEP);
-- includePvp keeps the spec's PvP talents (left out by default).
function HUD.ReadDefaults(classFile, specID, includePvp)
    local sets = { [0] = CategorySet(0), [1] = CategorySet(1), [2] = CategorySet(2), [3] = CategorySet(3) }
    local defaults = HUD.DefaultsTable()
    local fresh = HUD.DefaultsFresh(defaults, sets)
    if not fresh then
        defaults = HUD.DefaultsFromGame(sets)
        fresh = HUD.DefaultsFresh(defaults, sets)
    end
    -- The starting layout (HUDLayouts.lua, Luxthos's): his order and the
    -- entries he moved; every other entry keeps the game's default.
    local layout = HUD.LayoutFor()
    local moved = layout and layout.moved or {}
    local rank = {}
    for i, id in ipairs(layout and layout.order or {}) do rank[id] = i end
    -- Every entry the game offers this spec, with its category: the one
    -- the layout moved it to, else the game's default (the set it is in
    -- when the defaults table can't be read).
    local catOf, seen, list = {}, {}, {}
    for cat = 0, 3 do
        for _, id in ipairs(sets[cat]) do
            if not seen[id] then
                seen[id] = true
                list[#list + 1] = id
                local d = cat
                if fresh and defaults[id] ~= nil then d = defaults[id] end
                catOf[id] = d
            end
        end
    end
    for id, cat in pairs(moved) do
        if not seen[id] then seen[id] = true; list[#list + 1] = id end
        catOf[id] = cat
    end
    local setPos = {}
    for i, id in ipairs(list) do setPos[id] = i end
    -- PvP-only spells are left out unless asked for (the guide's Include
    -- PvP spells).
    local pvp = includePvp and {} or HUD.PvpSpells()
    local function Pick(cat)
        local ids = {}
        for _, id in ipairs(list) do
            if catOf[id] == cat then ids[#ids + 1] = id end
        end
        -- The layout's order first; entries it doesn't hold after, in
        -- the game's order.
        table.sort(ids, function(a, b)
            local ra, rb = rank[a], rank[b]
            if ra and rb then return ra < rb end
            if ra or rb then return ra ~= nil end
            return setPos[a] < setPos[b]
        end)
        local out = {}
        for _, id in ipairs(ids) do
            local e = EntryInfo(id)
            if e and e.name and not (pvp[e.spellID or 0] or pvp[e.displaySpellID or 0]) then out[#out + 1] = e end
        end
        return out
    end
    local main, utility = Dedupe(Pick(0), Pick(1))
    -- Kept spells go to their row first, and nothing below moves them.
    local kept = {}
    for name, seg in pairs(HUD.KEEP[specID or 0] or {}) do kept[string.lower(name)] = seg end
    local function Keep(list, seg, other)
        local stay = {}
        for _, e in ipairs(list) do
            local k = kept[string.lower(e.name)]
            if k and k ~= seg then other[#other + 1] = e else stay[#stay + 1] = e end
        end
        return stay
    end
    local toUtil, toMain = {}, {}
    main, utility = Keep(main, "MAIN", toUtil), Keep(utility, "UTILITY", toMain)
    for _, e in ipairs(toMain) do main[#main + 1] = e end
    for _, e in ipairs(toUtil) do utility[#utility + 1] = e end
    local function Names(list)
        local t = {}
        for _, name in ipairs(list or {}) do t[string.lower(name)] = true end
        return t
    end
    -- The defensives come out of the main and utility rows; the totems
    -- out of the utility row only.
    local function Take(list, want, into)
        local stay = {}
        for _, e in ipairs(list) do
            local n = string.lower(e.name)
            if want[n] and not kept[n] then into[#into + 1] = e else stay[#stay + 1] = e end
        end
        return stay
    end
    local defensive, totems = {}, {}
    local wantDef = Names(HUD.DEFENSIVES[classFile or ""])
    main, utility = Take(main, wantDef, defensive), Take(utility, wantDef, defensive)
    utility = Take(utility, Names(HUD.TOTEMS[classFile or ""]), totems)
    local buffBars, buffIcons = Dedupe(Pick(3), Pick(2))
    return {
        MAIN = LearnedFirst(main),
        UTILITY = LearnedFirst(utility),
        TOTEMS = LearnedFirst(totems),
        DEFENSIVE = LearnedFirst(defensive),
        BUFF_ICONS = LearnedFirst(buffIcons),
        BUFF_BARS = LearnedFirst(buffBars),
        fresh = fresh,
        source = layout and "LAYOUT" or "GAME",
    }
end

-- Returns the starting layout for the spec in use (HUDLayouts.lua), or
-- nil: keyed by class ID times 10 plus the spec's index.
function HUD.LayoutFor()
    local data = CD.HUDLayouts
    if not (data and data.specs) then return nil end
    local classID
    if type(UnitClass) == "function" then classID = select(3, UnitClass("player")) end
    local index = type(GetSpecialization) == "function" and GetSpecialization() or nil
    if type(classID) ~= "number" or type(index) ~= "number" then return nil end
    return data.specs[classID * 10 + index]
end

--------------------------------------------------------------------------
-- Saved choices and records
-- CD.GetCharEntry().hud[specID] = {
--   show = { MAIN = "ALWAYS", ... }, barStyle = "NYX" | "BLIZZARD",
--   trackers = { ids }, groups = { hud = gid, buffs = gid }, bars = { cids },
--   when = time() }
--------------------------------------------------------------------------

-- Returns this character's HUD records, made when missing.
function HUD.Records()
    local entry = CD.GetCharEntry and CD.GetCharEntry()
    if not entry then return {} end
    if type(entry.hud) ~= "table" then entry.hud = {} end
    return entry.hud
end

-- Returns the choices the guide starts with: the spec's last ones, else
-- the defaults (every part always shown, Nyx style bars).
-- How the buffs show (December 22, 2026): as the layout has them (icons
-- and bars), all as icons, or all as bars.
HUD.BUFF_AS = { "LAYOUT", "ICONS", "BARS" }
HUD.BUFF_AS_OK = { LAYOUT = true, ICONS = true, BARS = true }

-- Moves the buffs between data.BUFF_ICONS and data.BUFF_BARS for a
-- "Buffs as" choice. Returns data.
function HUD.ApplyBuffAs(data, buffAs)
    local icons, bars = data.BUFF_ICONS or {}, data.BUFF_BARS or {}
    if buffAs == "ICONS" then
        for _, e in ipairs(bars) do icons[#icons + 1] = e end
        data.BUFF_ICONS, data.BUFF_BARS = icons, {}
    elseif buffAs == "BARS" then
        for _, e in ipairs(icons) do bars[#bars + 1] = e end
        data.BUFF_ICONS, data.BUFF_BARS = {}, bars
    end
    return data
end

function HUD.DefaultChoices(specID)
    local rec = specID and HUD.Records()[specID]
    local show = {}
    for _, seg in ipairs(HUD.SEGMENTS) do
        show[seg] = rec and rec.show and rec.show[seg] or "ALWAYS"
    end
    return { show = show, barStyle = rec and rec.barStyle or "NYX", size = rec and rec.size or "REGULAR", place = rec and rec.place or "MIDDLE",
        pvp = (rec and rec.pvp) == true, buffAs = rec and HUD.BUFF_AS_OK[rec.buffAs or ""] and rec.buffAs or "LAYOUT" }
end

--------------------------------------------------------------------------
-- Building
--------------------------------------------------------------------------

-- The Visibility rules for a part: its spec, and in or out of combat.
local function Rules(specID, show)
    local lo = { specs = { [specID] = true } }
    if show == "IN" or show == "OUT" then lo.combat = show end
    return lo
end

-- Returns a part's icon width and height at a size choice.
function HUD.IconSize(seg, sizeChoice)
    local k = HUD.SIZE_SCALE[sizeChoice or "REGULAR"] or 1
    local s = HUD.SIZES[seg]
    return math.floor(s[1] * k + 0.5), math.floor(s[2] * k + 0.5)
end

-- Dresses a tracker as a HUD row of a part.
local function DressRow(cfg, seg, name, specID, show, sizeChoice)
    local size = { HUD.IconSize(seg, sizeChoice) }
    cfg.name = name
    cfg.hudSpec = specID
    cfg.hudPart = seg
    cfg.loadOn = Rules(specID, show)
    -- Main, utility and defensives keep their own rules in the HUD group;
    -- the buff icons follow the buff group's.
    cfg.ownRules = (seg ~= "BUFFS") or nil
    cfg.enabled = show ~= "NEVER"
    cfg.orientation, cfg.growth = "HORIZONTAL", "FORWARD"
    cfg.growFrom = "CENTER"
    cfg.closeGaps = true
    cfg.iconSize = size[1]
    cfg.iconHeight = (size[2] ~= size[1]) and size[2] or 0
    cfg.spacing = HUD.SPACING
    if seg == "UTILITY" or seg == "TOTEMS" or seg == "DEFENSIVE" then
        cfg.iconShape = "ROUND"
        cfg.showRing = true
        cfg.showBorder = false
    else
        cfg.iconShape = "SQUARE"
        cfg.showRing = false
    end
    if seg == "BUFFS" then cfg.buffRow = true end
    cfg.point, cfg.relativePoint, cfg.anchorFrameName = "CENTER", "CENTER", nil
    cfg.xFrac, cfg.yFrac = nil, nil
    cfg.editModePositions = {}
end

-- Dresses one icon: the main row bounces with a glow while ready; the
-- others pulse once when ready (a buff: when it comes up).
local function DressItem(item, seg, sizeChoice)
    -- A spell counts as ready only when the game says it can be cast now
    -- ("Wait until usable", December 22, 2026): Touch of Death on a target
    -- with too much health, Execute-style spells, or a spell short of
    -- mana, Holy Power, Essence and so on, stays dim and doesn't glow.
    -- And it's drawn in gray while on cooldown (same day).
    if item.kind == nil or item.kind == "SPELL" then item.needUsable, item.greyOnCooldown = true, true end
    -- Calmer by default (December 22, 2026): the main row's spells get the
    -- soft Nyx glow in the class color while ready and pulse once, not the
    -- game's proc glow and a pulse that repeats. Every spell shows the
    -- game's proc glow while the game lights it (a free or empowered cast).
    if item.kind == nil or item.kind == "SPELL" then item.procGlow = true end
    -- The game's action button cast effects (December 23, 2026).
    if item.kind == nil or item.kind == "SPELL" then item.castAnim = true end
    -- The seconds left: the swipe first, then numbers once 10 seconds are
    -- left, centered and sized to the icon (the game's own numbers ignore
    -- the icon's size and were too big on Small; December 22, 2026).
    if item.kind == nil or item.kind == "SPELL" then
        item.showDuration, item.timeUnder, item.timePos = true, 10, "CENTER"
        local w = HUD.IconSize(seg, sizeChoice)
        item.timeScale = math.max(0.7, math.min(1.3, math.floor((w or 36) / 36 * 10 + 0.5) / 10))
    end
    if seg == "MAIN" then
        item.glow, item.glowLook, item.bounce, item.bounceWhen = true, "NYX", true, "ONCE"
    else
        item.glow, item.bounce, item.bounceWhen = false, true, "ONCE"
    end
end

-- The version of the HUD's icon settings (DressItem). A HUD built with an
-- older one gets the new settings at login (HUD.UpgradeLooks): 2 is the
-- December 22, 2026 set (wait until usable, gray on cooldown, the Nyx
-- glow, game procs, the time in the last 10 seconds); 3 adds the cast
-- animation (December 23, 2026).
HUD.LOOK_VERSION = 3

-- Gives the icons of every HUD built with older icon settings the current
-- ones, keeping its rows, spells and places. A HUD on version 2 only gets
-- the cast animation turned on, so changes made by hand since then stay.
-- Returns how many HUDs it updated.
function HUD.UpgradeLooks()
    local T = CD.Tracker
    if not T then return 0 end
    local n = 0
    for specID, rec in pairs(HUD.Records()) do
        local from = type(rec) == "table" and (tonumber(rec.look) or 1) or HUD.LOOK_VERSION
        if from < HUD.LOOK_VERSION then
            for _, id in ipairs(T.GetBarIds()) do
                local bar = T.GetBar(id)
                local cfg = bar and bar.config
                if cfg and cfg.hudSpec == specID and cfg.hudPart then
                    for _, it in ipairs(cfg.items or {}) do
                        if from < 2 then
                            DressItem(it, cfg.hudPart, rec.size)
                        elseif it.kind == nil or it.kind == "SPELL" then
                            it.castAnim = true
                        end
                    end
                    T.ApplyBarConfig(id)
                end
            end
            rec.look = HUD.LOOK_VERSION
            n = n + 1
        end
    end
    if n > 0 then T.SaveBarsToCharDB() end
    return n
end

-- Removes the HUD this character has for a spec: its rows and its
-- groups. Buff bars stay made (their look and spot are the player's).
function HUD.Remove(specID)
    local T = CD.Tracker
    local n = 0
    for _, id in ipairs(T.GetBarIds()) do
        local bar = T.GetBar(id)
        if bar and bar.config.hudSpec == specID then
            T.RemoveBar(id)
            n = n + 1
        end
    end
    local rec = HUD.Records()[specID]
    if rec and rec.groups and CD.Groups then
        for _, gid in pairs(rec.groups) do
            if CD.Groups.Get(gid) then CD.Groups.Delete(gid) end
        end
    end
    HUD.Records()[specID] = nil
    if n > 0 then T.SaveBarsToCharDB() end
    return n
end

-- Splits a list into rows of up to Tracker.MAX_ITEMS, balanced: the
-- learned spells take as few rows as they need, shared out evenly (11
-- learned make rows of 6 and 5, not 10 and a lone 1; seen on Restoration,
-- December 20, 2026), keeping their order; the unlearned ones (hidden
-- until learned) fill the room left, then more rows.
local function Chunks(list)
    local per = CD.Tracker.MAX_ITEMS
    local learned, other = {}, {}
    for _, e in ipairs(list) do
        if e.known == false then other[#other + 1] = e else learned[#learned + 1] = e end
    end
    if #list == 0 then return {} end
    -- As few rows as the learned spells need (9 learned stay one row even
    -- with 2 unlearned beside them; seen on Restoration, December 20).
    local rows = math.max(1, math.ceil(#learned / per))
    local out = {}
    for r = 1, rows do out[r] = {} end
    local i = 1
    for r = 1, rows do
        local take = math.floor(#learned / rows) + ((r <= #learned % rows) and 1 or 0)
        for _ = 1, take do out[r][#out[r] + 1] = learned[i]; i = i + 1 end
    end
    -- The unlearned fill the room left, and more rows past the end.
    local r = 1
    for _, e in ipairs(other) do
        while out[r] and #out[r] >= per do r = r + 1 end
        out[r] = out[r] or {}
        out[r][#out[r] + 1] = e
    end
    return out
end
HUD._Chunks = Chunks

-- Builds the HUD for the spec in use. choices: { show = { [part] = "ALWAYS"
-- | "IN" | "OUT" | "NEVER" }, barStyle = "NYX" | "BLIZZARD" }. Replaces the
-- HUD built before for this spec. Returns a report, or nil and why.
function HUD.Build(choices)
    local T, BB, Groups = CD.Tracker, CD.BuffBars, CD.Groups
    if not (T and BB and Groups) then return nil, "the Cooldowns tool isn't loaded." end
    if InCombatLockdown and InCombatLockdown() then return nil, "you're in combat. Try again after the fight." end
    local specID, specName, className, classFile = HUD.CurrentSpec()
    if not specID then return nil, "the game can't say which spec you're in yet." end
    choices = choices or HUD.DefaultChoices(specID)
    local show = choices.show or {}
    local barStyle = choices.barStyle == "BLIZZARD" and "BLIZZARD" or "NYX"
    local sizeChoice = HUD.SIZE_SCALE[choices.size or ""] and choices.size or "REGULAR"
    local place = choices.place or "MIDDLE"
    local px, py = HUD.PlaceOffset(place)
    local label = HUD.SpecLabel(specName, className)
    local includePvp = choices.pvp == true
    local buffAs = HUD.BUFF_AS_OK[choices.buffAs or ""] and choices.buffAs or "LAYOUT"
    local data = HUD.ApplyBuffAs(HUD.ReadDefaults(classFile, specID, includePvp), buffAs)
    -- Buffs the last HUD had as Nyx bars that are icons now lose their
    -- bar, or they'd show twice (a Nyx bar takes a buff off its tracker).
    local oldRec = HUD.Records()[specID]
    local oldBars = {}
    for _, cid in ipairs(oldRec and oldRec.bars or {}) do oldBars[cid] = true end
    local report = { spec = label, rows = 0, icons = 0, buffIcons = 0, bars = 0, reload = false, fresh = data.fresh, source = data.source }

    HUD.Remove(specID)
    local rec = { show = {}, barStyle = barStyle, size = sizeChoice, place = place, pvp = includePvp, buffAs = buffAs, look = HUD.LOOK_VERSION,
        trackers = {}, groups = {}, bars = {}, when = time and time() or 0 }
    for _, e in ipairs(data.BUFF_ICONS) do
        if oldBars[e.cooldownID] and BB.IsMade(e.cooldownID) and BB.RemoveBar then BB.RemoveBar(e.cooldownID) end
    end
    for _, seg in ipairs(HUD.SEGMENTS) do rec.show[seg] = show[seg] or "ALWAYS" end

    -- The rows, top to bottom: buff icons, main, utility, totems, defensives.
    local placed = {}  -- { id, seg, height }
    local function MakeRows(seg, list, title)
        local rows = Chunks(list)
        for i, part in ipairs(rows) do
            local id = T.NewBar()
            if not id then break end
            local cfg = T.GetBar(id).config
            DressRow(cfg, seg, ("%s: %s%s"):format(label, title, (#rows > 1) and (" " .. i) or ""), specID, rec.show[seg], sizeChoice)
            for _, e in ipairs(part) do
                local index
                if seg == "BUFFS" then
                    index = T.AddItem(id, e.displaySpellID or e.spellID, "BUFF")
                    local it = index and cfg.items[index]
                    if it then
                        it.cdmID, it.auraUnit, it.auraName = e.cooldownID, "player", nil
                        it.hideOnCooldown = true
                    end
                else
                    index = T.AddItem(id, e.spellID, "SPELL")
                end
                local it = index and cfg.items[index]
                if it then
                    DressItem(it, seg, sizeChoice)
                    report.icons = report.icons + 1
                    if seg == "BUFFS" then report.buffIcons = report.buffIcons + 1 end
                end
            end
            rec.trackers[#rec.trackers + 1] = id
            local _, h = HUD.IconSize(seg, sizeChoice)
            local learned = 0
            for _, e in ipairs(part) do if e.known ~= false then learned = learned + 1 end end
            placed[#placed + 1] = { id = id, seg = seg, h = h, empty = (learned == 0) }
            report.rows = report.rows + 1
        end
    end
    local wantBuffs = rec.show.BUFFS ~= "NEVER"
    if wantBuffs then MakeRows("BUFFS", data.BUFF_ICONS, "Buffs") end
    MakeRows("MAIN", data.MAIN, "Main")
    MakeRows("UTILITY", data.UTILITY, "Utility")
    MakeRows("TOTEMS", data.TOTEMS, "Totems")
    MakeRows("DEFENSIVE", data.DEFENSIVE, "Defensives")
    -- A row of only spells not learned yet shows nothing, so it goes at
    -- the bottom instead of leaving a gap between rows (seen on Elemental,
    -- December 20, 2026).
    do
        local full, empty = {}, {}
        for _, p in ipairs(placed) do
            if p.empty and p.seg ~= "BUFFS" then empty[#empty + 1] = p else full[#full + 1] = p end
        end
        for _, p in ipairs(empty) do full[#full + 1] = p end
        placed = full
    end

    -- Places the rows: the main row's first at the Placement's spot, the buff icons
    -- above it, the rest below, each row centered.
    local mainIndex
    for i, p in ipairs(placed) do if p.seg == "MAIN" then mainIndex = i; break end end
    mainIndex = mainIndex or 1
    local y = {}
    if placed[mainIndex] then y[mainIndex] = py end
    for i = mainIndex - 1, 1, -1 do
        y[i] = y[i + 1] + placed[i + 1].h / 2 + HUD.ROW_GAP + placed[i].h / 2
    end
    for i = mainIndex + 1, #placed do
        y[i] = y[i - 1] - placed[i - 1].h / 2 - HUD.ROW_GAP - placed[i].h / 2
    end
    for i, p in ipairs(placed) do
        local cfg = T.GetBar(p.id).config
        cfg.x, cfg.y = px, math.floor(y[i] + 0.5)
        T.ApplyBarConfig(p.id)
        T.ApplyBarPosition(p.id)
    end
    T.SaveBarsToCharDB()

    -- The buff bars: Nyx bars for the spec's default Tracked Bars. A buff
    -- the game's layout doesn't have on its Tracked Bars is put there
    -- (that needs a reload).
    local barIds = {}
    if wantBuffs then
        for _, e in ipairs(data.BUFF_BARS) do
            local cid = e.cooldownID
            local place = BB.LayoutPlaceOf and BB.LayoutPlaceOf(cid)
            if place and place ~= "BAR" and T.AddToCDM then
                local n = T.AddToCDM({ cid }, T.CDM_TRACKED_BAR)
                if n then report.reload = true end
            end
            -- Nyx style (the default, December 20, 2026: "showcase
            -- what nyx can do"): NyxStudio's default bar appearance.
            -- Blizzard style: the Nyx bar skinned like the game's. Each bar
            -- keeps an appearance of its own: only those are drawn
            -- (BB.IsMade).
            -- Slim, sized with the HUD (December 22, 2026: the bars'
            -- own defaults are too fat beside the icon rows).
            local look = (barStyle == "BLIZZARD") and BB.BlizzardStyleConfig() or BB.CreateDefaultConfig()
            HUD.SlimBarLook(look, barStyle, sizeChoice)
            BB.SetBarLook(cid, look)
            barIds[#barIds + 1] = cid
            rec.bars[#rec.bars + 1] = cid
            report.bars = report.bars + 1
        end
        -- The bars stack upward right above the top row (the buff icons),
        -- centered on the HUD, so the buff group starts tidy (a bar kept
        -- from before would otherwise stay at its old spot).
        local topY = y[1] and (y[1] + (placed[1] and placed[1].h or 0) / 2) or py
        local yAt = topY + HUD.ROW_GAP
        for _, cid in ipairs(barIds) do
            local look = BB.LookFor and BB.LookFor(cid)
            local thick = (type(look) == "table" and tonumber(look.barThickness)) or 24
            -- A snap kept from before would win over the spot: it goes.
            local e = BB.BarEntry and BB.BarEntry(cid)
            if e then e.snap = nil end
            local o = Groups.BuffOverlay and Groups.BuffOverlay(cid)
            if o then o.placedAt = nil end
            BB.SetBarSpot(cid, px, math.floor(yAt + thick / 2 + 0.5))
            yAt = yAt + thick + HUD.BAR_GAP
        end
        -- The buff icons follow the game's Tracked Buffs: a buff the
        -- layout doesn't show there is put there (a reload).
        for _, e in ipairs(data.BUFF_ICONS) do
            local place = BB.LayoutPlaceOf and BB.LayoutPlaceOf(e.cooldownID)
            if place and place ~= "ICON" and T.AddToCDM then
                local n = T.AddToCDM({ e.cooldownID }, T.CDM_TRACKED_BUFF)
                if n then report.reload = true end
            end
        end
    end

    -- The groups.
    local hudMembers, buffMembers = {}, {}
    for _, p in ipairs(placed) do
        if p.seg == "BUFFS" then buffMembers[#buffMembers + 1] = { kind = "T", id = p.id }
        else hudMembers[#hudMembers + 1] = { kind = "T", id = p.id } end
    end
    for _, cid in ipairs(barIds) do buffMembers[#buffMembers + 1] = { kind = "B", id = cid } end
    if #hudMembers > 0 then
        local gid = Groups.New("Nyx HUD: " .. label, hudMembers)
        local g = Groups.Get(gid)
        g.loadOn = { specs = { [specID] = true } }
        g.hudSpec = specID
        rec.groups.hud = gid
    end
    if #buffMembers > 0 then
        local gid = Groups.New(label .. " Buffs", buffMembers)
        local g = Groups.Get(gid)
        g.loadOn = Rules(specID, rec.show.BUFFS)
        g.hudSpec = specID
        g.stackFrom = "BOTTOM"
        -- Close gaps on (December 22, 2026): a buff that drops off leaves
        -- no hole; the bars above sink down toward the HUD.
        g.closeGaps = true
        rec.groups.buffs = gid
        -- Laid out by plan, not from where the frames happen to be (a bar
        -- not shown yet has no place on screen): the bars stacked upward,
        -- the buff icons under them, all centered on one line.
        HUD.LayoutBuffGroup(gid, buffMembers)
        -- Snapped on top of the HUD group, so the two move together.
        if rec.groups.hud then
            g.anchorFrameName = Groups.FRAME_PREFIX .. tostring(rec.groups.hud)
            g.point, g.relativePoint = "BOTTOM", "TOP"
            g.x, g.y, g.xFrac, g.yFrac = 0, HUD.ROW_GAP, nil, nil
            g.snapped = true
        end
    end
    for _, gid in pairs(rec.groups) do
        Groups.ApplyRules(gid)
        Groups.Layout(gid)
    end

    HUD.Records()[specID] = rec
    T.SaveBarsToCharDB()
    if T.UpdateAllBarVisibility then T.UpdateAllBarVisibility() end
    if CD.OnTrackerChanged then pcall(CD.OnTrackerChanged) end
    return report
end

-- Returns a buff bar's width and thickness (its icon included).
local function BarSize(cid)
    local look = CD.BuffBars.LookFor and CD.BuffBars.LookFor(cid)
    local len = type(look) == "table" and tonumber(look.barLength) or 314
    local thick = type(look) == "table" and tonumber(look.barThickness) or 24
    local hideIcon = type(look) == "table" and look.hideIcon
    return len + (hideIcon and 0 or (thick + 2)), thick
end
HUD._BarSize = BarSize

-- Lays the buff group out: its bars stacked upward (the first nearest
-- the icons), the buff icon row under them, each centered on the widest.
function HUD.LayoutBuffGroup(gid, members)
    local Groups, T = CD.Groups, CD.Tracker
    if not (Groups and Groups.SetMemberBox) then return end
    local bars, rowId = {}, nil
    for _, m in ipairs(members) do
        if m.kind == "B" then bars[#bars + 1] = m.id else rowId = m.id end
    end
    local width, rowW, rowH = 0, 0, 0
    if rowId then
        local bar = T.GetBar(rowId)
        local f = bar and bar.frame
        rowW = f and f.GetWidth and f:GetWidth() or 0
        rowH = f and f.GetHeight and f:GetHeight() or 0
        width = rowW
    end
    local sizes = {}
    for i, cid in ipairs(bars) do
        local w, t = BarSize(cid)
        sizes[i] = { w, t }
        width = math.max(width, w)
    end
    -- From the top: the last bar first.
    local dy = 0
    for i = #bars, 1, -1 do
        local w, t = sizes[i][1], sizes[i][2]
        Groups.SetMemberBox(gid, "B", bars[i], (width - w) / 2, dy, w, t)
        dy = dy + t + HUD.BAR_GAP
    end
    if rowId then Groups.SetMemberBox(gid, "T", rowId, (width - rowW) / 2, dy, nil, nil) end
    local g = Groups.Get(gid)
    if g then g.w, g.h = math.max(20, width), math.max(10, dy + rowH) end
end

-- Prints what a build did.
function HUD.Report(report)
    if not report then return end
    Print(("Nyx HUD for %s: %d rows, %d icons (%d buff icons) and %d buff bars."):format(
        report.spec, report.rows, report.icons, report.buffIcons, report.bars))
    if not report.fresh then
        Print("The game's default list couldn't be read for this spec, so every entry the game offers was used. Running the setup again after opening the game's Cooldown Settings once may trim it.")
    end
    if report.reload then
        Print("Some buffs were added to the game's Cooldown Manager: reload to finish (the reload question is up).")
    end
end

-- /nyxhud: opens the guide; /nyxhud build builds with the last choices;
-- /nyxhud remove removes this spec's HUD; /nyxhud list prints what each
-- part would hold (spells not learned yet in brackets).
SLASH_NYXBLIZZHUD1 = "/nyxhud"
SlashCmdList.NYXBLIZZHUD = function(msg)
    msg = (msg or ""):lower():match("^%s*(.-)%s*$")
    if msg == "build" then
        local report, why = HUD.Build()
        if report then HUD.Report(report) else Print("Couldn't build the HUD: " .. tostring(why)) end
    elseif msg == "list" then
        local specID, _, _, classFile = HUD.CurrentSpec()
        local d = HUD.ReadDefaults(classFile, specID, HUD.DefaultChoices(specID).pvp)
        local parts = { MAIN = d.MAIN, UTILITY = d.UTILITY, TOTEMS = d.TOTEMS, DEFENSIVE = d.DEFENSIVE, BUFFS = d.BUFF_ICONS }
        for _, seg in ipairs(HUD.SegmentsFor(classFile)) do
            local names = {}
            for _, e in ipairs(parts[seg] or {}) do names[#names + 1] = e.known == false and ("[" .. e.name .. "]") or e.name end
            Print(("%s: %s"):format(HUD.SEGMENT_NAMES[seg], #names > 0 and table.concat(names, ", ") or "none"))
        end
        local bars = {}
        for _, e in ipairs(d.BUFF_BARS) do bars[#bars + 1] = e.name end
        Print("Buff bars: " .. (#bars > 0 and table.concat(bars, ", ") or "none"))
    elseif msg == "remove" then
        local specID = HUD.CurrentSpec()
        local n = specID and HUD.Remove(specID) or 0
        Print(("Removed this spec's Nyx HUD (%d rows)."):format(n))
    elseif HUD.OpenGuide then
        HUD.OpenGuide()
    end
end
