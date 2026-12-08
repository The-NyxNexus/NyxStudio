-- NyxStudio/Modules/Resources/PipSets.lua
-- Last updated: December 4, 2026 10:44pm Pacific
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
Add("PALADIN_LIGHTSMITH_RUNES", "Holy", "Shield runes", "Paladin_Lightsmith", { slots = RUNES5 })
Add("PALADIN_TEMPLAR_RUNES", "Holy", "Azure runes", "Paladin_Templar", { slots = RUNES5 })
Add("PALADIN_HOLY_RUNES", "Holy", "Winged runes", "Paladin_Holy", { slots = RUNES5,
    activate = "NyxPip_Paladin_Holy_ActivateWings" })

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
        if not pcall(tex.SetTexture, tex, art.value) then return false end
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

-- Returns the set for a key, or nil. (pipArt is no longer used; it is
-- kept so callers need not change.)
function AR.GetPipSet(key, pipArt)
    return key and SETS[key] or nil
end

-- Returns true when key can be saved as a bar's set: a listed set.
function AR.ValidPipSetKey(key)
    return key ~= nil and SETS[key] ~= nil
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
-- Themes
-- Since November 30, 2026 pips are named for their look and listed by
-- theme, not by class. Each set
-- has a main theme and may have a second (it is listed under both), a
-- "suits" list of classes (kept in the data, not shown) and, for the rune
-- sets, isSet (a different design on each pip). The painted sheets are
-- traced versions of the hand-painted art, under its file names.
--------------------------------------------------------------------------

AR.PIP_THEMES = { "Fire", "Fel", "Void", "Arcane", "Holy", "Frost", "Storm", "Nature", "Jade", "Blood", "Time", "Shadow and Steel" }
-- The heading the game's still pictures are listed under.
AR.GAME_ART_THEME = "Game art"

-- Sets a set's themes and suits hint.
local function Theme(key, theme, theme2, suits)
    local set = SETS[key]
    set.theme, set.theme2, set.suits, set.class = theme, theme2, suits, theme
    set.isSet = type(set.lit) == "table" or nil
end

-- Adds a painted set and its themes. opts as AddFlip.
local function Paint(key, label, theme, theme2, suits, base, opts)
    AddFlip(key, theme, label, base, opts)
    Theme(key, theme, theme2, suits)
end

-- Fire
Paint("PAINT_WARLOCK_RITUAL", "Ritual Crystal", "Fire", "Fel", "Warlock", "Warlock_RitualCrystal")
Paint("PAINT_LOOK_INFERNALSPADESIGIL", "Infernal Spade Sigil", "Fire", nil, "Mage, Warlock, Evoker", "Painted_InfernalSpadeSigil")
Paint("PAINT_LOOK_EMBERRUNESTONE", "Ember Rune Stone", "Fire", nil, "Mage, Warlock, Evoker", "Painted_EmberRuneStone")
Paint("PAINT_LOOK_DRAGONFLAMECOIL", "Dragon Flame Coil", "Fire", nil, "Mage, Warlock, Evoker", "Painted_DragonFlameCoil")

-- Fel
Theme("DK_UNHOLY", "Fel", nil, "Death Knight")
Paint("PAINT_DK_DEATHBRINGER_UNHOLY", "Scythe Runestone (Unholy)", "Fel", nil, "Death Knight", "DK_Deathbringer_Unholy")
Paint("PAINT_DK_RIDER_UNHOLY", "Horse Runestone (Unholy)", "Fel", nil, "Death Knight", "DK_Rider_Unholy")
Paint("PAINT_DK_SANLAYN_UNHOLY", "Winged Gem (Unholy)", "Fel", nil, "Death Knight", "DK_Sanlayn_Unholy")
Paint("PAINT_WARLOCK_FEL", "Fel Crystal", "Fel", nil, "Warlock, Demon Hunter", "Warlock_FelCrystal")
Paint("PAINT_LOOK_HORNEDHEARTFEL", "Horned Heart Fel", "Fel", "Void", "Demon Hunter, Warlock", "Painted_HornedHeartFel", { pair = true })
Paint("PAINT_LOOK_FELSKULLHORNS", "Fel Skull Horns", "Fel", nil, "Demon Hunter, Warlock", "Painted_FelSkullHorns")
Paint("PAINT_LOOK_FELCRESCENTFLAME", "Fel Crescent Flame", "Fel", nil, "Demon Hunter, Warlock", "Painted_FelCrescentFlame")

-- Void
Paint("PAINT_WARLOCK_SOUL", "Soul Crystal", "Void", nil, "Warlock", "Warlock_SoulCrystal")
Paint("PAINT_LOOK_HORNEDSKULLCRYSTAL", "Horned Skull Crystal", "Void", nil, "Priest, Warlock, Demon Hunter", "Painted_HornedSkullCrystal")
Paint("PAINT_LOOK_SOULSKULLWARD", "Soul Skull Ward", "Void", nil, "Priest, Warlock, Demon Hunter", "Painted_SoulSkullWard")
Paint("PAINT_LOOK_SILVERHEARTAMETHYST", "Silver Heart Amethyst", "Void", "Shadow and Steel", "Demon Hunter, Priest, Warlock", "Painted_SilverHeartAmethyst")
Paint("PAINT_LOOK_VOIDSTARCOMPASS", "Void Star Compass", "Void", nil, "Priest, Warlock, Demon Hunter", "Painted_VoidStarCompass")

-- Arcane
Paint("PAINT_MAGE_CRYSTAL", "Arcane Crystal", "Arcane", nil, "Mage", "Mage_ArcaneCrystal")
Paint("PAINT_MAGE_RUNES", "Arcane Runes", "Arcane", nil, "Mage", "Mage_ArcaneRunes")
Paint("PAINT_LOOK_ARCANESTARVORTEX", "Arcane Star Vortex", "Arcane", "Frost", "Mage, Priest", "Painted_ArcaneStarVortex")

-- Holy
Theme("PALADIN_LIGHTSMITH_RUNES", "Holy", nil, "Paladin")
Theme("PALADIN_TEMPLAR_RUNES", "Holy", nil, "Paladin")
Theme("PALADIN_HOLY_RUNES", "Holy", nil, "Paladin")
Paint("PAINT_PALADIN_SUNBURST", "Sunburst", "Holy", nil, "Paladin, Priest", "Paladin_HeraldSunburst")
Paint("PAINT_PALADIN_SUN", "Radiant Sun", "Holy", nil, "Paladin, Priest", "Paladin_HeraldSun")
Paint("PAINT_PALADIN_SHIELD", "Forged Shield", "Holy", nil, "Paladin, Warrior", "Paladin_LightsmithShield")
Paint("PAINT_LOOK_MOONSUNCOMPASS", "Moon Sun Compass", "Holy", nil, "Priest, Druid (Balance), Paladin", "Painted_MoonSunCompass")
Paint("PAINT_LOOK_ANVILHAMMERFORGE", "Anvil Hammer Forge", "Holy", "Fire", "Paladin, Warrior", "Painted_AnvilHammerForge")
Paint("PAINT_LOOK_HOLYCROSSCREST", "Holy Cross Crest", "Holy", nil, "Paladin, Priest", "Painted_HolyCrossCrest")
Paint("PAINT_LOOK_WINGEDSUNBURST", "Winged Sunburst", "Holy", nil, "Paladin, Priest", "Painted_WingedSunburst")

-- Frost
Theme("DK_FROST", "Frost", nil, "Death Knight")
Paint("PAINT_DK_DEATHBRINGER_FROST", "Scythe Runestone (Frost)", "Frost", nil, "Death Knight", "DK_Deathbringer_Frost")
Paint("PAINT_DK_RIDER_FROST", "Horse Runestone (Frost)", "Frost", nil, "Death Knight", "DK_Rider_Frost")
Paint("PAINT_DK_SANLAYN_FROST", "Winged Gem (Frost)", "Frost", nil, "Death Knight", "DK_Sanlayn_Frost")
Paint("PAINT_LOOK_FROSTSHARD", "Frost Shard", "Frost", nil, "Death Knight, Mage", "Painted_FrostShard")
Paint("PAINT_LOOK_FROSTFIRETALON", "Frostfire Talon", "Frost", "Fire", "Mage, Evoker", "Painted_FrostfireTalon")

-- Storm
Paint("PAINT_SHAMAN_ORB", "Storm Orb", "Storm", nil, "Shaman, Evoker", "Shaman_StormOrb", { overcharge = true })
Paint("PAINT_SHAMAN_WINDBOLT", "Wind Bolt", "Storm", nil, "Shaman, Evoker", "Shaman_WindBolt", { overcharge = true })
Paint("PAINT_SHAMAN_CLOUD", "Storm Cloud", "Storm", nil, "Shaman, Evoker", "Shaman_StormCloud", { overcharge = true })
Paint("PAINT_SHAMAN_VORTEX", "Storm Vortex", "Storm", "Frost", "Shaman, Evoker", "Shaman_StormVortex", { overcharge = true })
Paint("PAINT_LOOK_STORMSWIRLRING", "Storm Swirl Ring", "Storm", nil, "Shaman, Evoker", "Painted_StormSwirlRing", { pair = true, overcharge = true })
Paint("PAINT_LOOK_STORMFEATHER", "Storm Feather", "Storm", nil, "Shaman, Druid (Balance), Hunter", "Painted_StormFeather", { pair = true, overcharge = true })
Paint("PAINT_LOOK_RUNESTONECIRCLE", "Rune Stone Circle", "Storm", "Frost", "Shaman, Mage, Death Knight", "Painted_RuneStoneCircle", { overcharge = true })

-- Nature
Paint("PAINT_SHAMAN_TOTEMFACE", "Totem Face", "Nature", nil, "Shaman", "Shaman_TotemFace", { overcharge = true })
Paint("PAINT_DRUID_BLOOM", "Bloom", "Nature", nil, "Druid, Evoker (Preservation)", "Druid_Bloom")
Paint("PAINT_DRUID_CLAWS", "Ember Claws", "Nature", "Fire", "Druid (Feral)", "Druid_EmberClaws", { overcharge = true })
Paint("PAINT_LOOK_TOTEMMASK", "Totem Mask", "Nature", "Storm", "Shaman, Monk", "Painted_TotemMask", { pair = true, overcharge = true })
Paint("PAINT_LOOK_THORNLEAF", "Thorn Leaf", "Nature", nil, "Druid, Monk", "Painted_ThornLeaf", { pair = true })

-- Jade
Paint("PAINT_MONK_DRAGON", "Gold Dragon", "Jade", nil, "Monk, Evoker", "Monk_GoldDragon")
Paint("PAINT_LOOK_JADEPAWRING", "Jade Paw Ring", "Jade", nil, "Monk", "Painted_JadePawRing")
Paint("PAINT_LOOK_JADEDRAGONMIRROR", "Jade Dragon Mirror", "Jade", nil, "Monk, Evoker", "Painted_JadeDragonMirror", { pair = true })
Paint("PAINT_LOOK_JADEYINYANG", "Jade Yin Yang", "Jade", nil, "Monk", "Painted_JadeYinYang", { pair = true })
Paint("PAINT_LOOK_JADESCALEVORTEX", "Jade Scale Vortex", "Jade", nil, "Monk", "Painted_JadeScaleVortex")
Paint("PAINT_LOOK_SPECTRALSTEEDRING", "Spectral Steed Ring", "Jade", nil, "Monk, Death Knight", "Painted_SpectralSteedRing")
Paint("PAINT_MONK_JADE", "Jade Orb", "Jade", nil, "Monk", "Monk_JadeOrb")

-- Blood
Theme("DK_BLOOD", "Blood", nil, "Death Knight")
Paint("PAINT_DK_DEATHBRINGER_BLOOD", "Scythe Runestone (Blood)", "Blood", nil, "Death Knight", "DK_Deathbringer_Blood")
Paint("PAINT_DK_RIDER_BLOOD", "Horse Runestone (Blood)", "Blood", nil, "Death Knight", "DK_Rider_Blood")
Paint("PAINT_DK_SANLAYN_BLOOD", "Winged Gem (Blood)", "Blood", nil, "Death Knight", "DK_Sanlayn_Blood")
Paint("PAINT_LOOK_SPADECREST", "Spade Crest", "Blood", "Shadow and Steel", "Rogue", "Painted_SpadeCrest", { pair = true })
Paint("PAINT_LOOK_CROSSEDSABRES", "Crossed Sabres", "Blood", "Shadow and Steel", "Rogue, Warrior", "Painted_CrossedSabres", { pair = true })
Paint("PAINT_LOOK_BLOODSKULLRING", "Blood Skull Ring", "Blood", nil, "Death Knight, Warlock", "Painted_BloodSkullRing")
Paint("PAINT_LOOK_CRIMSONBATRING", "Crimson Bat Ring", "Blood", nil, "Death Knight, Warlock", "Painted_CrimsonBatRing")

-- Time
Paint("PAINT_EVOKER_EGG", "Time Sand Egg", "Time", nil, "Evoker", "Evoker_ChronowardenEgg")
Paint("PAINT_LOOK_BRONZEDRAGONSPIRAL", "Bronze Dragon Spiral", "Time", nil, "Evoker, Monk", "Painted_BronzeDragonSpiral")

-- Shadow and Steel
Paint("PAINT_ROGUE_VIAL", "Poison Vial", "Shadow and Steel", "Fel", "Rogue", "Rogue_DeathstalkerVial", { charged = true })
Paint("PAINT_ROGUE_SMOKE", "Smoke Dagger", "Shadow and Steel", nil, "Rogue, Demon Hunter", "Rogue_TricksterSmoke", { charged = true })
Paint("PAINT_ROGUE_SKULL", "Skull Crest", "Shadow and Steel", "Fel", "Rogue, Demon Hunter", "Rogue_DeathstalkerSkull")
Paint("PAINT_ROGUE_BLADE", "Smoke Blade", "Shadow and Steel", "Void", "Rogue, Demon Hunter", "Rogue_TricksterBlade")
Paint("PAINT_LOOK_SPIRITFOXFACE", "Spirit Fox Face", "Shadow and Steel", "Arcane", "Druid, Rogue, Monk", "Painted_SpiritFoxFace", { pair = true })
Paint("PAINT_LOOK_CRESCENTBLADES", "Crescent Blades", "Shadow and Steel", "Blood", "Rogue, Demon Hunter", "Painted_CrescentBlades")
Paint("PAINT_ROGUE_COIN", "Skull Coin", "Shadow and Steel", nil, "Rogue", "Rogue_FateboundCoin")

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
        if SETS[key].theme then themed[#themed + 1] = key else rest[#rest + 1] = key end
    end
    local pos = {}
    for i, key in ipairs(themed) do pos[key] = i end
    table.sort(themed, function(a, b)
        local ra, rb = rank[SETS[a].theme] or 99, rank[SETS[b].theme] or 99
        if ra ~= rb then return ra < rb end
        return pos[a] < pos[b]
    end)
    for i = #ORDER, 1, -1 do ORDER[i] = nil end
    for _, key in ipairs(themed) do ORDER[#ORDER + 1] = key end
    for _, key in ipairs(rest) do ORDER[#ORDER + 1] = key end
end

-- Returns true when set belongs under filter: a theme name (main or
-- second theme), "SETS" (a design per pip), "GAME" (the game's still
-- pictures) or nil / "ALL" (everything).
function AR.PipSetInFilter(set, filter)
    if not set then return false end
    if filter == nil or filter == "ALL" then return true end
    if filter == "SETS" then return set.isSet == true end
    if filter == "GAME" then return set.still == true end
    return set.theme == filter or set.theme2 == filter
end

-- Returns the Theme filter menu's choices.
function AR.PipThemeChoices()
    local list = { { value = "ALL", text = "All themes" } }
    for _, t in ipairs(AR.PIP_THEMES) do list[#list + 1] = { value = t, text = t } end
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
    return name and (AR.PIP_ART_FOLDER .. name) or nil
end

-- Returns the texture coordinates of frame f (0 based) of a sheet.
function AR.PipFrameCoords(f)
    local cols, rows = AR.PIP_SHEET.columns, AR.PIP_SHEET.rows
    local col, row = f % cols, math.floor(f / cols) % rows
    return col / cols, (col + 1) / cols, row / rows, (row + 1) / rows
end

-- Returns the looping frame shown at time t (seconds). Every pip of every
-- bar shows the same frame, so a bar's pips move together.
function AR.PipLoopFrame(t)
    local s = AR.PIP_SHEET
    return math.floor((t or 0) * s.fps) % s.frames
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
    for _, key in ipairs(ORDER) do
        local set = SETS[key]
        if AR.PipSetInFilter(set, filter) or key == keep then
            list[#list + 1] = { value = key, text = AR.PipSetText(set), tip = AR.PipSetTip(set) }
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
