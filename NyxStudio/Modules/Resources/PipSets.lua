-- NyxStudio/Modules/Resources/PipSets.lua
-- Last updated: December 25, 2026 2:40am Pacific
--
-- The animated pip art sets. Each set is a picture for a lit pip and one
-- for an unlit pip, optionally a different picture for each pip slot (Death
-- Knight runes, Holy Power runes), and optionally a one-shot animation that
-- plays when a pip lights. The pictures are flipbook sheets that ship in the
-- separate NyxStudio_ResourceArt addon; this file only lists them. Still
-- sets (game pictures, no animation) are listed here too; see "Still
-- sets" below.

local ADDON_NAME, NS = ...
local AV = NS.AV
local AR = NS:Module("resources")

-- The art pack's folder name and where its sheets live.
AR.PIP_PACK_ADDON = "NyxStudio_ResourceArt"
AR.PIP_ART_FOLDER = "Interface\\AddOns\\NyxStudio_ResourceArt\\Art\\"

-- Every sheet is an 8 x 4 grid of 64 pixel frames (512 x 256). A looping
-- sheet plays 30 frames in about 2.3 seconds; an activation sheet plays
-- its first AR.PIP_ACTIVATE_FRAMES frames once at AR.PIP_ACTIVATE_FPS (20
-- frames in under half a second, so a fill finishes before a quick spend).
AR.PIP_SHEET = { columns = 8, rows = 4, frames = 30, fps = 13 }
AR.PIP_ACTIVATE_FRAMES = 20
AR.PIP_ACTIVATE_FPS = 42

-- Art size: the picture is square, as big as the pip's short side times
-- this scale.
AR.PIP_SET_SCALE_MIN = 0.5
AR.PIP_SET_SCALE_MAX = 2
AR.PIP_SET_SCALE_DEFAULT = 1

--------------------------------------------------------------------------
-- The sets
--   label    = the name the menu shows
--   class    = heading the set is listed under
--   lit      = sheet name, or a list of names (one per pip slot; slots past
--              the end of the list start the list again)
--   unlit    = the same for an unlit pip
--   activate = nil, or a sheet name, or a list of names taken in turn each
--              time a pip lights
--   covers   = true when the activation draws the whole pip, so the pip's
--              own picture hides while it plays
-- Sheet names are file names in the pack without the folder or ".tga".
--------------------------------------------------------------------------

local SETS, ORDER = {}, {}
AR.PipSets = SETS
AR.PipSetOrder = ORDER

-- Returns the list "NyxPip_<base>_<state>" for a single design, or one entry
-- per slot when slots lists the slot names.
local function Sheets(base, state, slots)
    if not slots then return "NyxPip_" .. base .. "_" .. state end
    local list = {}
    for i, slot in ipairs(slots) do list[i] = "NyxPip_" .. base .. slot .. "_" .. state end
    return list
end

-- Adds one set. opts.slots names the per-slot sheets (for example
-- { "_Rune1", "_Rune2" }); opts.activate and opts.covers as above.
local function Add(key, class, label, base, opts)
    opts = opts or {}
    SETS[key] = {
        key = key,
        class = class,
        label = label,
        lit = Sheets(base, "Filled", opts.slots),
        unlit = Sheets(base, "Empty", opts.slots),
        activate = opts.activate,
        covers = opts.covers == true,
    }
    ORDER[#ORDER + 1] = key
end

-- Slot name lists.
local function Numbered(prefix, n)
    local list = {}
    for i = 1, n do list[i] = prefix .. i end
    return list
end
local RUNES6 = Numbered("_Rune", 6)
local RUNES5 = Numbered("_Rune", 5)
local SIGILS5 = Numbered("_Sigil", 5)
local VARIANTS5 = Numbered("_V", 5)

-- The coded sets: a different design on each pip (the rune sets). Their
-- themes are set with the painted sets below.
Add("DK_UNHOLY", "Fel", "Unholy runes", "DK_Unholy", { slots = RUNES6 })
Add("DK_FROST", "Frost", "Frost runes", "DK_Frost", { slots = RUNES6 })
Add("DK_BLOOD", "Blood", "Blood runes", "DK_Blood", { slots = RUNES6 })
Add("PALADIN_TEMPLAR_RUNES", "Holy", "Azure runes", "Paladin_Templar", { slots = RUNES5 })
Add("PALADIN_HOLY_RUNES", "Holy", "Winged runes", "Paladin_Holy", { slots = RUNES5,
    activate = "NyxPip_Paladin_Holy_ActivateWings" })
-- Two single-design coded sets brought back (requested December 15, 2026):
-- Jade Orb, and the arcane rune circle as Arcane Ritual (its key kept, so
-- groups saved with the painted Arcane Ritual get the new art). Its full
-- sheet has swirling sparks added and its glow lifted (December 15, 2026).
Add("MONK_JADEORB", "Jade", "Jade Orb", "Monk_JadeOrb")
Add("PAINT_MAGE_RUNES", "Arcane", "Arcane Ritual", "Arcane_RuneCircle")

--------------------------------------------------------------------------
-- Hero talents
-- Pip art no longer follows hero talents (removed November 30, 2026: a
-- bar is assigned to a hero talent instead). The tree lookups stay for
-- that and for the badge. Saved "Follow my hero talents" art is turned
-- into a plain set by AR.RetireHeroPipArt.
--------------------------------------------------------------------------

-- Returns the key of a hero talent tree from its icon atlas (such as
-- talents-heroclass-monk-conduitofthecelestials): its letters only, after
-- the prefix. nil for no atlas.
function AR.HeroTreeKey(atlas)
    if type(atlas) ~= "string" or atlas == "" then return nil end
    local letters = atlas:lower():gsub("^talents%-heroclass%-", ""):gsub("[^a-z]", "")
    return letters ~= "" and letters or nil
end

-- Returns the key and the name of the hero talent tree in use, or nil.
function AR.HeroTree()
    local key = AR.HeroTreeKey(AR.HeroTalentAtlas and AR.HeroTalentAtlas())
    if not key then return nil end
    local name = AR.HeroTalentName and AR.HeroTalentName() or nil
    return key, name
end

-- The old "Follow my hero talents" set key, kept only to read saved
-- settings.
local RETIRED_HERO = "HERO"

-- Turns retired "Follow my hero talents" art into a plain set: the one
-- assigned to the hero talents in use, else any one assigned, else none.
-- Pips set to it (with a design on each pip) get the same. Returns true
-- when anything changed.
function AR.RetireHeroPipArt(pipArt)
    if type(pipArt) ~= "table" then return false end
    local changed = false
    local function Pick()
        local h = type(pipArt.heroSets) == "table" and pipArt.heroSets or {}
        local tree = AR.HeroTree()
        if tree and h[tree] and SETS[h[tree]] then return h[tree] end
        local keys = {}
        for _, k in pairs(h) do if SETS[k] then keys[#keys + 1] = k end end
        table.sort(keys)
        return keys[1]
    end
    if pipArt.set == RETIRED_HERO then pipArt.set = Pick(); changed = true end
    if type(pipArt.slots) == "table" then
        for i, k in pairs(pipArt.slots) do
            if k == RETIRED_HERO then pipArt.slots[i] = Pick(); changed = true end
        end
    end
    if pipArt.heroSets ~= nil then pipArt.heroSets = nil; changed = true end
    return changed
end

--------------------------------------------------------------------------
-- Still sets: game pictures used as pips
-- A still set shows one picture (a game texture or atlas, with its crop)
-- for a full pip and, for an empty pip, its own empty picture or the same
-- one greyed and dimmed. Nothing moves and there is no activation, and
-- no art pack is needed. Fields: still = true, litArt and unlitArt
-- ({ kind, value, crop, w, h }; w and h are the picture's size, kept so
-- it is drawn at its own shape; unlitArt may be nil).
-- Built-in still sets come from AR.BUILTIN_STILL_PIPS (PipStillData.lua,
-- written by tools/bake_pips.py). In developer mode the pictures flagged
-- in the Texture Viewer (AV.PipFlagList) are added too, under "Flagged
-- (dev)", until they are baked in.
--------------------------------------------------------------------------

-- How an empty still pip without its own picture is dimmed.
AR.STILL_UNLIT_SHADE = 0.4

-- Copies an art entry { kind, value, crop }.
local function ArtOf(a)
    if type(a) ~= "table" or a.value == nil then return nil end
    local crop = type(a.crop) == "table" and { a.crop[1], a.crop[2], a.crop[3], a.crop[4] } or nil
    return { kind = a.kind == "ATLAS" and "ATLAS" or "TEXTURE", value = a.value, crop = crop,
        w = tonumber(a.w), h = tonumber(a.h) }
end

-- The name pairs the game uses for a light and a dark (or a full and an
-- empty) version of the same atlas, light or full first.
AR.STILL_TWIN_SWAPS = {
    { "-w-", "-b-" }, { "_w_", "_b_" }, { "-w$", "-b$" }, { "_w$", "_b$" },
    { "White", "Black" }, { "white", "black" }, { "Light", "Dark" }, { "light", "dark" },
    { "Filled", "Empty" }, { "filled", "empty" }, { "Full", "Empty" }, { "full", "empty" },
    { "Active", "Inactive" }, { "active", "inactive" }, { "Lit", "Unlit" }, { "lit", "unlit" },
    { "_On", "_Off" }, { "_on", "_off" }, { "-On", "-Off" }, { "-on", "-off" },
    { "-hot", "-cold" }, { "flameon", "flameoff" },
}

-- Returns the atlas info's size (width, height), or nil.
local function AtlasSize(name)
    local info = AV.GetAtlasInfo and AV.GetAtlasInfo(name)
    if type(info) ~= "table" then return nil end
    return tonumber(info.width), tonumber(info.height)
end

-- Returns the empty-pip twin of a full-pip atlas: the same name with one
-- of AR.STILL_TWIN_SWAPS swapped, when the game knows that atlas and it
-- has the same proportions. nil for a texture (files have no such names) or when
-- no twin is found.
function AR.GuessStillTwin(lit)
    if type(lit) ~= "table" or lit.kind ~= "ATLAS" or type(lit.value) ~= "string" then return nil end
    local name = lit.value
    local w, h = AtlasSize(name)
    for _, pair in ipairs(AR.STILL_TWIN_SWAPS) do
        local from, to = pair[1], pair[2]
        local anchored = from:sub(-1) == "$"
        local plainFrom = anchored and from:sub(1, -2) or from
        local plainTo = anchored and to:sub(1, -2) or to
        local s, e = name:find(plainFrom, 1, true)
        if anchored then
            s = (#name >= #plainFrom and name:sub(-#plainFrom) == plainFrom) and (#name - #plainFrom + 1) or nil
            e = s and #name or nil
        end
        if s then
            local twin = name:sub(1, s - 1) .. plainTo .. name:sub(e + 1)
            if twin ~= name and AV.IsKnownAtlas(twin) then
                local tw, th = AtlasSize(twin)
                -- Same proportions (a bigger copy of the same picture is fine).
                if not (w and tw and h and th and h > 0 and th > 0) or math.abs(w / h - tw / th) < 0.03 then
                    return { kind = "ATLAS", value = twin, crop = lit.crop, w = lit.w, h = lit.h }
                end
            end
        end
    end
    return nil
end

-- Adds one still set (or replaces one with the same key). With no empty
-- picture, its twin is looked for (AR.GuessStillTwin); unlitGuessed marks
-- one found that way.
local function AddStill(key, class, label, litArt, unlitArt)
    local lit = ArtOf(litArt)
    if not lit then return end
    if not SETS[key] then ORDER[#ORDER + 1] = key end
    local unlit, guessed = ArtOf(unlitArt), nil
    if not unlit then
        unlit = AR.GuessStillTwin(lit)
        guessed = unlit ~= nil or nil
    end
    SETS[key] = { key = key, class = class, label = label, still = true, litArt = lit, unlitArt = unlit, unlitGuessed = guessed }
end

for _, e in ipairs(AR.BUILTIN_STILL_PIPS or {}) do
    AddStill("STILL:" .. tostring(e.key or e.label), e.class or "Game art", e.label, e.lit, e.unlit)
end

-- The class heading flagged pictures are listed under.
AR.FLAGGED_PIP_CLASS = "Flagged (dev)"

-- Brings the flagged sets up to date: drops every "FLAG:" set, then adds
-- one per flagged picture (Still or Flipbook: a flipbook flag is also kept
-- for review, and plays a transition meanwhile) while developer mode is on.
function AR.RefreshFlaggedPipSets()
    for i = #ORDER, 1, -1 do
        if ORDER[i]:sub(1, 5) == "FLAG:" then
            SETS[ORDER[i]] = nil
            table.remove(ORDER, i)
        end
    end
    if not (AV.DevMode and AV.DevMode() and AV.PipFlagList) then return end
    for _, item in ipairs(AV.PipFlagList()) do
        local f = item.flag
        -- One already baked in is listed once, as the built-in set.
        if not SETS["STILL:" .. item.key] then AddStill("FLAG:" .. item.key, AR.FLAGGED_PIP_CLASS, f.name or tostring(f.value), f, f.unlit) end
    end
end

-- Shows a still picture on tex: an atlas or a texture, cut to its crop.
function AR.ShowStillArt(tex, art)
    if not art then return false end
    local base
    if art.kind == "ATLAS" then
        if not AV.SetTextureAtlas(tex, tostring(art.value)) then return false end
        base = AV.AtlasRect(tostring(art.value))
    else
        if not pcall(tex.SetTexture, tex, NS.AV.NyxFile(art.value)) then return false end
        base = { 0, 1, 0, 1 }
    end
    local crop = art.crop or { 0, 1, 0, 1 }
    local c = AV.ArtCornerCoords(base, crop, 0)
    tex:SetTexCoord(c[1], c[2], c[3], c[4], c[5], c[6], c[7], c[8])
    return true
end

--------------------------------------------------------------------------
-- Lookups
--------------------------------------------------------------------------

-- Archived designs (45 on December 14, 2026, more on December 15) are gone
-- from the art pack. A bar saved with one shows the closest design that
-- ships: the first of these whose words are in the saved key, else the last
-- one. The saved key stays, so the bar gets its own design back if that one
-- returns.
local STAND_INS = {
    { "^PALADIN_", "PALADIN_HOLY_RUNES" }, { "_UNHOLY$", "DK_UNHOLY" }, { "_FROST$", "DK_FROST" }, { "_BLOOD$", "DK_BLOOD" },
    { "WARLOCK_RITUAL", "PAINT_WARLOCK_FEL" }, { "HORNEDHEARTFEL", "PAINT_WARLOCK_FEL" }, { "INFERNAL", "PAINT_LOOK_FELSKULLHORNS" },
    { "SOULSKULL", "PAINT_LOOK_HORNEDSKULLCRYSTAL" }, { "SOULCANDLE", "PAINT_WARLOCK_SOUL" }, { "AMETHYST", "PAINT_WARLOCK_SOUL" }, { "VOIDSTAR", "PAINT_LOOK_ARCANESTARVORTEX" },
    { "STARGLOBE", "PAINT_LOOK_ARCANESTARVORTEX" }, { "PHOENIX", "PAINT_PALADIN_SUNBURST" }, { "PALADIN", "PAINT_PALADIN_SUNBURST" }, { "SUNBURST", "PAINT_PALADIN_SUNBURST" },
    { "ANVIL", "PAINT_PALADIN_SUNBURST" }, { "HOLYCROSS", "PAINT_PALADIN_SUNBURST" }, { "MOON", "OIL_MOON_FULLMOON" },
    { "MONK", "PAINT_LOOK_JADEYINYANG" }, { "JADE", "PAINT_LOOK_JADEYINYANG" }, { "GOLDDRAGON", "PAINT_LOOK_BRONZEDRAGONSPIRAL" }, { "DRAGON", "PAINT_LOOK_DRAGONFLAMECOIL" },
    { "SHAMAN", "PAINT_LOOK_RUNESTONECIRCLE" }, { "STORM", "PAINT_LOOK_RUNESTONECIRCLE" }, { "FROST", "PAINT_LOOK_FROSTSKULLRING" }, { "ICE", "PAINT_LOOK_FROSTSKULLRING" },
    { "BAT", "PAINT_LOOK_BLOODSKULLRING" }, { "ROSE", "PAINT_ROGUE_BLADE" }, { "ROGUE", "PAINT_ROGUE_BLADE" }, { "BLADE", "PAINT_ROGUE_BLADE" }, { "SMOKE", "PAINT_ROGUE_BLADE" },
    { "LUNAMOTH", "PAINT_DRUID_BLOOM" }, { "DRUID", "PAINT_DRUID_BLOOM" }, { "FOX", "PAINT_DRUID_CLAWS" }, { "", "PAINT_MAGE_CRYSTAL" },
}

-- Returns the key of the design shown for a saved key: itself while it
-- ships, its stand-in when it's an archived one, else nil.
function AR.ShownPipSetKey(key)
    if type(key) ~= "string" then return nil end
    if SETS[key] then return key end
    if not (key:find("^PAINT_") or key:find("^OIL_") or key:find("^PALADIN_") or key:find("^DK_")) then return nil end
    for _, s in ipairs(STAND_INS) do
        if key:find(s[1]) and SETS[s[2]] then return s[2] end
    end
    return nil
end

-- Returns the set a key shows, or nil. (pipArt is no longer used; it is
-- kept so callers need not change.)
function AR.GetPipSet(key, pipArt)
    local k = AR.ShownPipSetKey(key)
    return k and SETS[k] or nil
end

-- Returns true when key can be saved as a bar's set: a listed set, or an
-- archived one with a stand-in.
function AR.ValidPipSetKey(key)
    return AR.ShownPipSetKey(key) ~= nil
end

-- Returns true when cfg is a pip art bar: a bar drawn as pips with a pip
-- set chosen (any listed set, or Follow my hero talents). A pip art bar is
-- about the pips themselves, so it has no value text, spark, 3D model or
-- icon and ring; the settings stay saved for when the set is taken off.
-- Plain pips (no set) keep every feature of a standard bar.
function AR.IsPipArtBar(cfg)
    -- A Pip Studio group is about its pips whatever art it has.
    if type(cfg) == "table" and cfg.pipStudio == true then return true end
    if type(cfg) ~= "table" or type(cfg.pipArt) ~= "table" then return false end
    if not (AR.IsSegmented and AR.IsSegmented(cfg)) then return false end
    return AR.ValidPipSetKey(cfg.pipArt.set)
end

-- Returns true when the art pack addon is loaded.
function AR.PipPackLoaded()
    local isLoaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    if not isLoaded then return false end
    local ok, loaded = pcall(isLoaded, AR.PIP_PACK_ADDON)
    return ok and loaded and true or false
end

-- Loads the art pack (a load-on-demand addon) the first time a set is
-- needed. Returns true when it is loaded. A failed load is not tried
-- again this session; AR.pipPackWhy keeps the game's reason
-- ("MISSING", "DISABLED" and so on).
function AR.EnsurePipPack()
    if AR.PipPackLoaded() then return true end
    if AR.pipPackTried then return false end
    AR.pipPackTried = true
    local load = (C_AddOns and C_AddOns.LoadAddOn) or LoadAddOn
    if not load then AR.pipPackWhy = "MISSING" return false end
    local ok, loaded, why = pcall(load, AR.PIP_PACK_ADDON)
    if ok and loaded then return true end
    AR.pipPackWhy = ok and why or "MISSING"
    return false
end

-- Returns the sheet name for pip slot i from a name or a list of names.
-- Slots past the end of a list start the list again.
local function Pick(entry, i)
    if type(entry) ~= "table" then return entry end
    local n = #entry
    if n == 0 then return nil end
    return entry[((math.max(1, i) - 1) % n) + 1]
end
AR.PickPipSheet = Pick

--------------------------------------------------------------------------
-- Flip sets
-- A flip set keeps one design on one sheet of the usual 8 by 4 grid:
-- cells 0 to 19 are the fill (played once when a pip lights, over the
-- empty cell; a spent pip shows the empty cell at once), cells 20 to 29
-- a short loop shown while the pip is full, cell 30 the empty pip and
-- cell 31 the full one at rest. tools/pip_flipbook.py cuts these sheets from painted strips.
--------------------------------------------------------------------------

AR.FLIP_IDLE_FIRST, AR.FLIP_IDLE_COUNT = 20, 10
AR.FLIP_UNLIT_CELL, AR.FLIP_LIT_CELL = 30, 31
-- Each idle cell shows for this many steps of the shared loop (13 a
-- second), so the 10 idle cells loop in about 1.5 seconds.
AR.FLIP_IDLE_HOLD = 2
-- A charged sheet played back (a point that stops being charged) runs
-- this many times faster.
AR.FLIP_EMPTY_SPEED = 2

-- Returns the idle cell shown at loop frame f.
function AR.FlipIdleCell(f)
    return AR.FLIP_IDLE_FIRST + (math.floor((f or 0) / AR.FLIP_IDLE_HOLD) % AR.FLIP_IDLE_COUNT)
end

-- Adds a flip set: one sheet, "NyxFlip_<base>". opts names its follow-on
-- sheets, each in the same layout and starting on the full pip:
--   opts.charged   "<base>_Charged": shown on a charged point (a
--                  Rogue's charged combo points)
--   opts.overcharge "<base>_Overcharge": for a second round of points on
--                  the same pips (Maelstrom Weapon stacks 6 to 10). Two
--                  slices on one sheet (tools/pip_overcharge_slices.py):
--                  the top half the pip with its glow grey (idle cells
--                  0-9, full 10), the bottom half the glow alone in white
--                  (idle 16-25, full 26), tinted by the player's color
--   opts.pair      a design also cut as "<base>_Lit" (the fill alone)
--                  and "<base>_Charged" (its color change): where points
--                  can be charged the fill uses _Lit and a charged point
--                  _Charged; elsewhere the one sheet plays it all.
local function AddFlip(key, class, label, base, opts)
    local sheet = "NyxFlip_" .. base
    opts = opts or {}
    SETS[key] = { key = key, class = class, label = label, flip = sheet,
        lit = sheet, unlit = sheet, activate = sheet, covers = true,
        flipCharged = (opts.charged or opts.pair) and (sheet .. "_Charged") or nil,
        flipLit = opts.pair and (sheet .. "_Lit") or nil,
        flipOvercharge = opts.overcharge and (sheet .. "_Overcharge") or nil }
    ORDER[#ORDER + 1] = key
end

-- Adds a painted set the galleries never list, for a designed HUD that
-- names it itself (Modules/SpecHUD).
function AR.AddUnlistedSet(key, label, base)
    AddFlip(key, "", label, base)
    ORDER[#ORDER] = nil
end

-- Overcharge (a second round of points on the same pips): where each
-- slice's cells start on the _Overcharge sheet.
AR.OVERCHARGE_A_IDLE, AR.OVERCHARGE_A_FULL = 0, 10
AR.OVERCHARGE_B_IDLE, AR.OVERCHARGE_B_FULL = 16, 26
-- The tint fades in (and out) over this many seconds.
AR.OVERCHARGE_FADE = 0.25
-- The default overcharge color: a fiery orange.
AR.OVERCHARGE_DEFAULT = { 1, 0.45, 0.1, 1 }

-- Returns a bar's overcharge color: its own, else fiery orange.
function AR.OverchargeColor(cfg)
    local c = cfg and cfg.overchargeColor
    if type(c) == "table" and c[1] then return c end
    return AR.OVERCHARGE_DEFAULT
end

-- Returns the sets with overcharge art of their own, in list order.
function AR.OverchargeSets()
    local out = {}
    for _, k in ipairs(ORDER) do if SETS[k].flipOvercharge then out[#out + 1] = SETS[k] end end
    return out
end

-- Returns the sheets a flip set uses: the fill sheet and the charged
-- sheet (nil without one). canCharge is true where points can be charged.
function AR.FlipSheets(set, canCharge)
    if not canCharge or not set.flipCharged then return set.flip, nil end
    return set.flipLit or set.flip, set.flipCharged
end

-- Returns every sheet a flip set can show.
function AR.FlipSetSheets(set)
    local out = { set.flip }
    for _, k in ipairs({ "flipLit", "flipCharged", "flipOvercharge" }) do
        if set[k] then out[#out + 1] = set[k] end
    end
    return out
end
AR.AddFlipSet = AddFlip

--------------------------------------------------------------------------
-- Themes and classes
-- Reworked December 14, 2026 after the painted pip review: 36 painted
-- sets (35 kept, renamed, and Ring of Frost, made to match Ring of Blood),
-- 45 archived to the project's _Shelf folder. Each set has a list of
-- themes (any number, none allowed) and a list of the classes it suits
-- (class file names such as "DEATHKNIGHT"). The Pip art menu lists a set
-- under each of its themes and can show just the player's class.
-- set.theme and set.theme2 stay as the first two themes, and set.class as
-- the heading the menu shows. isSet marks a rune set (a design on each
-- pip).
--------------------------------------------------------------------------

AR.PIP_THEMES = { "Fire", "Fel", "Void & Shadow", "Arcane", "Holy", "Frost", "Nature", "Jade", "Unholy", "Blood", "Cloak & Dagger", "Dragonflights" }
-- The heading the game's still pictures are listed under.
AR.GAME_ART_THEME = "Game art"
-- What a class file name reads as, for a set with classes but no theme.
AR.PIP_CLASS_NAMES = {
    DEATHKNIGHT = "Death Knight", DEMONHUNTER = "Demon Hunter", DRUID = "Druid", EVOKER = "Evoker", HUNTER = "Hunter",
    MAGE = "Mage", MONK = "Monk", PALADIN = "Paladin", PRIEST = "Priest", ROGUE = "Rogue", SHAMAN = "Shaman",
    WARLOCK = "Warlock", WARRIOR = "Warrior",
}

-- Sets a set's themes and classes.
local function Theme(key, themes, classes)
    local set = SETS[key]
    set.themes, set.classes = themes or {}, classes or {}
    set.theme, set.theme2 = set.themes[1], set.themes[2]
    -- The menu heading: the first theme, else the first class.
    set.class = set.theme or AR.PIP_CLASS_NAMES[set.classes[1] or ""] or set.class
    set.isSet = type(set.lit) == "table" or nil
end

-- Adds a painted set with its themes and classes. opts as AddFlip.
local function Paint(key, label, themes, classes, base, opts)
    AddFlip(key, themes[1] or "", label, base, opts)
    Theme(key, themes, classes)
end

-- The coded rune sets.
Theme("DK_UNHOLY", { "Unholy" }, { "DEATHKNIGHT" })
Theme("DK_FROST", { "Frost" }, { "DEATHKNIGHT" })
Theme("DK_BLOOD", { "Blood" }, { "DEATHKNIGHT" })
Theme("MONK_JADEORB", { "Jade" }, { "MONK" })
Theme("PAINT_MAGE_RUNES", { "Arcane" }, { "MAGE" })
Theme("PALADIN_TEMPLAR_RUNES", { "Holy" }, { "PALADIN" })
Theme("PALADIN_HOLY_RUNES", { "Holy" }, { "PALADIN" })

-- The painted sets (the oil paintings by Hespera are the OIL_ keys).
Paint("PAINT_LOOK_EMBERRUNESTONE", "Burning Runestone", { "Fire" }, { "SHAMAN" }, "Painted_EmberRuneStone")
Paint("PAINT_LOOK_DRAGONFLAMECOIL", "Coil of Flame", { "Fire", "Dragonflights" }, { "EVOKER" }, "Painted_DragonFlameCoil")
Paint("PAINT_WARLOCK_FEL", "The Fel Crystal", { "Fel" }, { "WARLOCK" }, "Warlock_FelCrystal")
Paint("PAINT_LOOK_FELSKULLHORNS", "Portal to Fel", { "Fel" }, { "WARLOCK", "DEMONHUNTER" }, "Painted_FelSkullHorns")
Paint("PAINT_LOOK_FELCRESCENTFLAME", "Fel Crescent Flame", { "Fel", "Void & Shadow" }, { "DEMONHUNTER", "WARLOCK" }, "Painted_FelCrescentFlame")
Paint("PAINT_WARLOCK_SOUL", "The Dark Crystal", { "Void & Shadow" }, { "WARLOCK" }, "Warlock_SoulCrystal")
Paint("PAINT_LOOK_HORNEDSKULLCRYSTAL", "Portal to the Abyss", { "Void & Shadow" }, { "WARLOCK", "DEMONHUNTER" }, "Painted_HornedSkullCrystal")
Paint("PAINT_MAGE_CRYSTAL", "Arcane Crystal", { "Arcane" }, { "MAGE" }, "Mage_ArcaneCrystal")
Paint("PAINT_LOOK_ARCANESTARVORTEX", "Vortex", { "Arcane" }, { "MAGE" }, "Painted_ArcaneStarVortex")
Paint("PAINT_PALADIN_SUNBURST", "Sacred Flame", { "Holy" }, { "PALADIN" }, "Paladin_HeraldSunburst")
Paint("PAINT_LOOK_FROSTFIRETALON", "Fire & Ice", { "Fire", "Frost" }, { "MAGE" }, "Painted_FrostfireTalon")
Paint("PAINT_LOOK_RUNESTONECIRCLE", "Shocking Runestone", { "Nature" }, { "SHAMAN" }, "Painted_RuneStoneCircle", { overcharge = true })
Paint("PAINT_SHAMAN_TOTEMFACE", "Can't Read My Totem Face", {}, { "SHAMAN" }, "Shaman_TotemFace", { overcharge = true })
Paint("PAINT_DRUID_BLOOM", "Wildbloom", { "Nature" }, { "DRUID" }, "Druid_Bloom")
Paint("PAINT_DRUID_CLAWS", "Wildclaw", { "Nature" }, { "DRUID" }, "Druid_EmberClaws", { overcharge = true })
Paint("PAINT_LOOK_THORNLEAF", "Emerald Thorn", { "Nature", "Dragonflights" }, { "EVOKER" }, "Painted_ThornLeaf", { pair = true })
Paint("PAINT_LOOK_JADEYINYANG", "Jade Harmony", { "Jade" }, { "MONK" }, "Painted_JadeYinYang", { pair = true })
Paint("OIL_JADELOTUS", "Lotus Bloom", { "Nature", "Jade" }, { "MONK" }, "Oil_JadeLotus")
Paint("PAINT_LOOK_JADESCALEVORTEX", "Emerald Scale", { "Dragonflights" }, { "EVOKER" }, "Painted_JadeScaleVortex")
Paint("PAINT_EVOKER_EGG", "Sands of Time", { "Dragonflights" }, { "EVOKER" }, "Evoker_ChronowardenEgg")
Paint("PAINT_LOOK_BRONZEDRAGONSPIRAL", "Bronze Scale", { "Dragonflights" }, { "EVOKER" }, "Painted_BronzeDragonSpiral")
Paint("PAINT_LOOK_SPECTRALSTEEDRING", "Ring of Undeath", { "Unholy" }, { "DEATHKNIGHT" }, "Painted_SpectralSteedRing")
Paint("PAINT_LOOK_BLOODSKULLRING", "Ring of Blood", { "Blood" }, { "DEATHKNIGHT" }, "Painted_BloodSkullRing")
Paint("PAINT_LOOK_FROSTSKULLRING", "Ring of Frost", { "Frost" }, { "DEATHKNIGHT" }, "Painted_FrostSkullRing")
Paint("PAINT_LOOK_SPADECREST", "Dead Man's Hand", { "Blood", "Cloak & Dagger" }, { "ROGUE" }, "Painted_SpadeCrest", { pair = true })
Paint("PAINT_LOOK_CROSSEDSABRES", "Corsair's Oath", { "Cloak & Dagger" }, { "ROGUE" }, "Painted_CrossedSabres", { pair = true })
Paint("PAINT_ROGUE_VIAL", "Poison Vial", { "Cloak & Dagger" }, { "ROGUE" }, "Rogue_DeathstalkerVial", { charged = true })
Paint("PAINT_ROGUE_SKULL", "Pick Your Poison", { "Cloak & Dagger" }, { "ROGUE" }, "Rogue_DeathstalkerSkull")
Paint("PAINT_ROGUE_BLADE", "Twilight Edge", { "Cloak & Dagger", "Void & Shadow" }, { "ROGUE" }, "Rogue_TricksterBlade")
Paint("PAINT_ROGUE_COIN", "Heads or Tails", { "Cloak & Dagger" }, { "ROGUE" }, "Rogue_FateboundCoin")
Paint("OIL_MOON_FULLMOON", "Full Moon", { "Nature" }, { "DRUID" }, "Oil_Moon_FullMoon")

-- Every set not given a theme above (the game's still pictures, and
-- flagged ones in developer mode) is listed under its own heading inside
-- "Game art".
-- The menu lists sets theme by theme in the order of AR.PIP_THEMES, then
-- the game's still pictures under their headings.
do
    local rank = {}
    for i, t in ipairs(AR.PIP_THEMES) do rank[t] = i end
    local themed, rest = {}, {}
    for _, key in ipairs(ORDER) do
        local st = SETS[key]
        if st.theme or (st.classes and #st.classes > 0) then themed[#themed + 1] = key else rest[#rest + 1] = key end
    end
    local pos = {}
    for i, key in ipairs(themed) do pos[key] = i end
    table.sort(themed, function(a, b)
        local ra, rb = rank[SETS[a].theme] or 98, rank[SETS[b].theme] or 98
        if ra ~= rb then return ra < rb end
        return pos[a] < pos[b]
    end)
    for i = #ORDER, 1, -1 do ORDER[i] = nil end
    for _, key in ipairs(themed) do ORDER[#ORDER + 1] = key end
    for _, key in ipairs(rest) do ORDER[#ORDER + 1] = key end
end

-- Returns true when set belongs under filter: a theme name (any of its
-- themes), "CLASS" (the sets that suit the player's class), "CLASS:<file
-- name>" (the sets that suit that class), "SETS" (a
-- design per pip), "GAME" (the game's still pictures) or nil / "ALL"
-- (everything).
function AR.PipSetInFilter(set, filter)
    if not set then return false end
    if filter == nil or filter == "ALL" then return true end
    if filter == "SETS" then return set.isSet == true end
    if filter == "GAME" then return set.still == true end
    if filter == "CLASS" then return AR.PipSetSuitsClass(set, AR.PlayerClassFile()) end
    if type(filter) == "string" and filter:sub(1, 6) == "CLASS:" then return AR.PipSetSuitsClass(set, filter:sub(7)) end
    for _, t in ipairs(set.themes or { set.theme, set.theme2 }) do
        if t == filter then return true end
    end
    return false
end

-- Returns the player's class file name ("DEATHKNIGHT"), or nil.
function AR.PlayerClassFile()
    if type(UnitClass) ~= "function" then return nil end
    local ok, _, file = pcall(UnitClass, "player")
    return ok and file or nil
end

-- Returns true when set suits class (a class file name).
function AR.PipSetSuitsClass(set, class)
    if not (set and class and set.classes) then return false end
    for _, c in ipairs(set.classes) do if c == class then return true end end
    return false
end

-- The classes in the browse menu's order.
AR.PIP_CLASS_ORDER = { "DEATHKNIGHT", "DEMONHUNTER", "DRUID", "EVOKER", "HUNTER", "MAGE", "MONK", "PALADIN", "PRIEST", "ROGUE", "SHAMAN", "WARLOCK", "WARRIOR" }

-- Returns true when any set suits class.
local function ClassHasSets(class)
    for _, key in ipairs(ORDER) do
        if AR.PipSetSuitsClass(SETS[key], class) then return true end
    end
    return false
end

-- Returns the browse menu's choices. Requested December 14, 2026: class is
-- the main way to browse. Everything (the player's class first), the
-- player's class alone, each class that has sets, then the themes, Sets
-- and Game art.
function AR.PipThemeChoices()
    local mine = AR.PIP_CLASS_NAMES[AR.PlayerClassFile() or ""]
    local list = {
        { value = "ALL", text = mine and ("Everything (" .. mine .. " first)") or "Everything" },
        { value = "CLASS", text = mine and ("My class: " .. mine) or "My class" },
    }
    for _, c in ipairs(AR.PIP_CLASS_ORDER) do
        if ClassHasSets(c) then list[#list + 1] = { value = "CLASS:" .. c, text = "Class: " .. AR.PIP_CLASS_NAMES[c] } end
    end
    for _, t in ipairs(AR.PIP_THEMES) do list[#list + 1] = { value = t, text = "Theme: " .. t } end
    list[#list + 1] = { value = "SETS", text = "Sets (a design on each pip)" }
    list[#list + 1] = { value = "GAME", text = AR.GAME_ART_THEME }
    return list
end

-- Returns the menu text of a set: "<heading>: <name>".
function AR.PipSetText(set)
    return (set.class or AR.GAME_ART_THEME) .. ": " .. set.label
end

-- Returns a set's tooltip text, or nil: whether each pip has its own
-- design, and whether it is a still picture from the game. (Themes and
-- the classes a set suits are not shown; the theme still files the set
-- under the Pip art menu's theme filter.)
function AR.PipSetTip(set)
    if not set then return nil end
    local lines = {}
    if set.isSet then lines[#lines + 1] = "A different design on each pip." end
    if set.still then lines[#lines + 1] = "A still picture from the game." end
    return #lines > 0 and table.concat(lines, "\n") or nil
end

-- Returns the full texture path of a sheet name.
function AR.PipSheetPath(name)
    -- As a .blp where it ships as one (AV.NyxFile).
    return name and NS.AV.NyxFile(AR.PIP_ART_FOLDER .. name) or nil
end

-- Returns the texture coordinates of frame f (0 based) of a sheet.
function AR.PipFrameCoords(f)
    local cols, rows = AR.PIP_SHEET.columns, AR.PIP_SHEET.rows
    local col, row = f % cols, math.floor(f / cols) % rows
    return col / cols, (col + 1) / cols, row / rows, (row + 1) / rows
end

-- Returns the looping frame shown at time t (seconds). With Pip timing
-- Together every pip of a bar shows the same frame; Ripple and Loose give
-- each pip its own time (AR.PipTimeOffset).
function AR.PipLoopFrame(t)
    local s = AR.PIP_SHEET
    return math.floor((t or 0) * s.fps) % s.frames
end

-- Pip timing (Pip Studio, Pip Art): how the pips' looping animations line
-- up. TOGETHER: all on the same frame. RIPPLE: each pip a little behind
-- the one before, so a wave runs along the group. LOOSE: each pip a small,
-- steady offset of its own, so they look unsynced but never jitter.
AR.PIP_TIMINGS = {
    { value = "TOGETHER", text = "Together" },
    { value = "RIPPLE", text = "Ripple" },
    { value = "LOOSE", text = "Loose" },
}
-- Ripple: seconds each pip runs behind the one before it.
AR.PIP_RIPPLE_STEP = 0.12
-- Loose: the largest offset, as a share of one loop.
AR.PIP_LOOSE_SPREAD = 0.6

-- Returns how many whole loops have run by time t (seconds).
function AR.PipLoopCount(t)
    local s = AR.PIP_SHEET
    return math.floor((t or 0) * s.fps / s.frames)
end

-- Returns a pip config's timing: TOGETHER, RIPPLE or LOOSE.
function AR.PipTiming(pip)
    local t = type(pip) == "table" and pip.timing
    if t == "RIPPLE" or t == "LOOSE" then return t end
    return "TOGETHER"
end

-- Returns how many seconds pip i (1 based) runs behind the bar's clock for
-- a timing. Loose uses a fixed spread (the golden ratio sequence), so each
-- pip keeps the same offset every time and neighbors never match.
function AR.PipTimeOffset(timing, i)
    i = tonumber(i) or 1
    if timing == "RIPPLE" then return (i - 1) * AR.PIP_RIPPLE_STEP end
    if timing == "LOOSE" then
        local loop = AR.PIP_SHEET.frames / AR.PIP_SHEET.fps
        local share = (i * 0.6180339887) % 1
        return share * AR.PIP_LOOSE_SPREAD * loop
    end
    return 0
end

-- Returns a set's art size scale, kept within its limits.
function AR.PipSetScale(pipArt)
    local s = tonumber(pipArt and pipArt.setScale) or AR.PIP_SET_SCALE_DEFAULT
    return math.max(AR.PIP_SET_SCALE_MIN, math.min(AR.PIP_SET_SCALE_MAX, s))
end

-- Returns the set pip slot i shows: its own design when Mix designs is on
-- and one is picked for it (pipArt.slots[i], a set key), otherwise the
-- bar's set. Nil when the bar has no set.
function AR.PipSetForSlot(pipArt, i)
    local main = AR.GetPipSet(pipArt and pipArt.set, pipArt)
    if not main then return nil end
    if pipArt.mix and type(pipArt.slots) == "table" then
        local own = AR.GetPipSet(pipArt.slots[i], pipArt)
        if own then return own end
    end
    return main
end

-- How a set's pictures are colored: "ORIGINAL" as drawn, "TINT" (the
-- picture times a color, keeping its own colors) or "RECOLOR" (turned grey,
-- then colored, so any design takes one color).
AR.PIP_COLOR_MODES = { ORIGINAL = true, TINT = true, RECOLOR = true }
AR.PIP_COLOR_DEFAULTS = { lit = { 1, 0.82, 0.3 }, unlit = { 0.55, 0.55, 0.6 } }

-- Returns the color mode of pipArt.
function AR.PipColorMode(pipArt)
    local m = pipArt and pipArt.colorMode
    return AR.PIP_COLOR_MODES[m] and m or "ORIGINAL"
end

-- Returns the lit or unlit color of pipArt as r, g, b.
function AR.PipSetColor(pipArt, lit)
    local key = lit and "litColor" or "unlitColor"
    local c = pipArt and pipArt[key]
    if type(c) ~= "table" then c = AR.PIP_COLOR_DEFAULTS[lit and "lit" or "unlit"] end
    return tonumber(c[1]) or 1, tonumber(c[2]) or 1, tonumber(c[3]) or 1
end

-- Colors a set texture for pipArt's mode: plain, tinted, or grey then
-- colored (Texture:SetDesaturated with SetVertexColor).
function AR.ApplyPipColor(tex, pipArt, lit)
    local mode = AR.PipColorMode(pipArt)
    if tex.SetDesaturated then pcall(tex.SetDesaturated, tex, mode == "RECOLOR") end
    if mode == "ORIGINAL" then
        tex:SetVertexColor(1, 1, 1)
    else
        tex:SetVertexColor(AR.PipSetColor(pipArt, lit))
    end
end

-- Returns the menu choices: "None" first,
-- then every set under its theme (or its heading in Game art), in the
-- order above, each with its tooltip. filter (optional) keeps only the
-- sets of a theme, "SETS" or "GAME" (AR.PipSetInFilter); keep, when
-- given, is a set key listed even if the filter leaves it out (the one
-- chosen now, so the menu still shows it).
function AR.PipSetChoices(filter, keep)
    local list = { { value = "NONE", text = "None" } }
    -- The player's class sets come first, then the rest in menu order.
    local mine = AR.PlayerClassFile()
    for pass = 1, 2 do
        for _, key in ipairs(ORDER) do
            local set = SETS[key]
            local first = mine ~= nil and AR.PipSetSuitsClass(set, mine)
            if (pass == 1) == first and (AR.PipSetInFilter(set, filter) or key == keep) then
                list[#list + 1] = { value = key, text = AR.PipSetText(set), tip = AR.PipSetTip(set) }
            end
        end
    end
    return list
end

-- Returns true when a bar's pips need the art pack: its set, or with Mix
-- designs on any pip's own set, is an animated one.
function AR.PipArtNeedsPack(pipArt)
    local main = AR.GetPipSet(pipArt and pipArt.set, pipArt)
    if not main then return false end
    if not main.still then return true end
    if pipArt.mix and type(pipArt.slots) == "table" then
        for _, key in pairs(pipArt.slots) do
            local set = AR.GetPipSet(key, pipArt)
            if set and not set.still then return true end
        end
    end
    return false
end

-- The flagged sets follow developer mode and the flags.
if AV.OnDevModeChanged then AV.OnDevModeChanged(AR.RefreshFlaggedPipSets) end
local flagLoader = CreateFrame("Frame")
flagLoader:RegisterEvent("PLAYER_LOGIN")
flagLoader:SetScript("OnEvent", function(self)
    self:UnregisterAllEvents()
    pcall(AR.RefreshFlaggedPipSets)
end)

--------------------------------------------------------------------------
-- Transitions: built-in animations made from the pip's own picture, so
-- they suit any shape and need no animation sheet. A full pip plays its
-- set's transition when it fills; every transition except None also
-- plays a short fade when a pip empties. They are for still sets (a set
-- with an activation of its own plays that instead).
--   pipArt.transition: a key below; nil means AR.TRANSITION_DEFAULT
--------------------------------------------------------------------------

AR.TRANSITIONS = {
    { key = "POP", text = "Pop", tip = "The picture springs up from small, a little past full size, and settles." },
    { key = "FLASH", text = "Flash", tip = "A bright copy of the picture flares outward and fades." },
    { key = "RIPPLE", text = "Ripple", tip = "The picture fades in while a bright copy spreads out wide behind it." },
    { key = "SPIN", text = "Spin", tip = "The picture turns into place a quarter turn while it grows." },
    { key = "RISE", text = "Rise", tip = "The picture slides up into place while it fades in." },
    { key = "FADE", text = "Fade", tip = "The empty picture fades into the full one." },
    { key = "NONE", text = "None", tip = "The pip switches at once, with no animation." },
}
AR.TRANSITION_DEFAULT = "POP"
-- How long a pip takes to fill and to empty, in seconds.
AR.TRANSITION_ON_SECONDS = 0.45
AR.TRANSITION_OFF_SECONDS = 0.3

local TRANSITION_KEYS = {}
for _, t in ipairs(AR.TRANSITIONS) do TRANSITION_KEYS[t.key] = true end

-- Returns pipArt's transition key.
function AR.PipTransition(pipArt)
    local t = pipArt and pipArt.transition
    return TRANSITION_KEYS[t] and t or AR.TRANSITION_DEFAULT
end

-- Returns the transition menu's choices.
function AR.TransitionChoices()
    local list = {}
    for _, t in ipairs(AR.TRANSITIONS) do list[#list + 1] = { value = t.key, text = t.text } end
    return list
end

-- Eases a share t (0 to 1) so it starts fast and slows down.
local function EaseOut(t) return 1 - (1 - t) * (1 - t) end

-- Returns how the pip's picture and its overlay look at share t (0 to 1)
-- of a transition: style, on (filling) or not. Returns a table of
-- { scale, alpha, turn (radians), rise (share of height),
--   fx = nil or { scale, alpha, add (true: a bright added copy),
--   unlit (true: the empty picture) } }.
function AR.TransitionFrame(style, on, t)
    t = math.max(0, math.min(1, t or 1))
    local e = EaseOut(t)
    if not on then
        return { scale = 1, alpha = 1, turn = 0, rise = 0, fx = { scale = 1 - 0.3 * e, alpha = 1 - e } }
    end
    if style == "POP" then
        local s
        if t < 0.6 then s = 0.4 + (1.15 - 0.4) * EaseOut(t / 0.6) else s = 1.15 - 0.15 * EaseOut((t - 0.6) / 0.4) end
        return { scale = s, alpha = math.min(1, t * 4), turn = 0, rise = 0 }
    elseif style == "FLASH" then
        return { scale = 1, alpha = 1, turn = 0, rise = 0, fx = { scale = 1 + 0.6 * e, alpha = 1 - e, add = true } }
    elseif style == "RIPPLE" then
        return { scale = 1, alpha = math.min(1, t / 0.3), turn = 0, rise = 0, fx = { scale = 1 + 1.2 * e, alpha = 0.8 * (1 - e), add = true } }
    elseif style == "SPIN" then
        return { scale = 0.6 + 0.4 * e, alpha = math.min(1, t * 3), turn = -math.pi / 2 * (1 - e), rise = 0 }
    elseif style == "RISE" then
        return { scale = 1, alpha = e, turn = 0, rise = -0.5 * (1 - e) }
    elseif style == "FADE" then
        return { scale = 1, alpha = e, turn = 0, rise = 0, fx = { scale = 1, alpha = 1 - e, unlit = true } }
    end
    return { scale = 1, alpha = 1, turn = 0, rise = 0 }
end
