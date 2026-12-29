-- NyxStudio/Modules/Pips/BlizzardStyle.lua
-- Last updated: December 10, 2026 9:05pm Pacific
--
-- Pip Studio: "Use Blizzard style". The game's own pips rebuilt from the
-- game's atlas art, so a pip group can show them at any size, in any
-- shape, with a backing. A rebuilt pip is a stack of the game's
-- textures; each state it can be in (empty, filling, just filled, full,
-- just spent) is a list of tracks that fade, turn and shift those
-- textures over time, copied from the game's own animation timings
-- (read from the game's interface source, build 12.1.5). The tracks are plain numbers evaluated here
-- every frame, not the game's animation objects, so a recharging point
-- can follow the real recharge exactly.
-- Rebuilt: Essence, Combo Points (Rogue and Druid art), Chi, Holy Power,
-- Soul Shards, Arcane Charges and Runes. Not rebuilt (see the notes on
-- each): a Rogue's charged points, Holy Power's holder and its glow at 3
-- or more, a Destruction Warlock's part-filled shards and the full-bar
-- glow in combat, and a Rune's cooldown swipe and the runes re-sorting.

local ADDON_NAME, NS = ...
local AR = NS:Module("resources")
local AP = NS:Module("pips")

-- Returns true when a group asks for Blizzard style.
function AP.WantsBlizzardStyle(cfg)
    return AP.IsGroup(cfg) and type(cfg.pip) == "table" and cfg.pip.style == "BLIZZARD"
end

--------------------------------------------------------------------------
-- Definitions
-- point: the size of the game's own pip frame, which the textures' sizes
--   are measured against (a group's pip size scales everything).
-- gap: the game's own space between pips, as a share of point.
-- textures: back to front; w, h in the game's pixels; x, y an offset
--   right and up. flip = { rows, cols, frames } makes it a flipbook: the
--   atlas is a sheet of cells and w, h the size of one cell. "%s" in an
--   atlas name is the style's variant (a Death Knight's spec); "%d" is
--   the pip's number, with sizes = { {w, h}, ... } and ys = { ... } per
--   number (Holy Power's five runes are five different pictures).
-- states: base = each texture's opacity when the state starts (others
--   0); length in seconds (0 = it just rests); tracks:
--     { key, "alpha", from, to, t0, t1 }  fade between t0 and t1
--     { key, "turn", degrees, t0, t1 }    turn (negative is clockwise),
--                                         easing in and out; a sixth
--                                         value "linear" turns evenly
--     { key, "flip", t0, t1 }             play the flipbook's frames
--     { key, "rise", pixels, t0, t1 }     shift up
--   next = the state that follows when it ends.
--------------------------------------------------------------------------

AP.BLIZZARD_STYLES = {}

AP.BLIZZARD_STYLES.ESSENCE = {
    point = 24,
    gap = -1 / 24,
    textures = {
        { key = "bg", atlas = "UF-Essence-BG", w = 24, h = 24 },
        { key = "depBG", atlas = "UF-Essence-FX-DepletedBG", w = 26, h = 26 },
        { key = "spinOutBG", atlas = "UF-Essence-Spin-OutBG", w = 28, h = 28 },
        { key = "burst", atlas = "UF-Essence-FX-Burst", w = 43, h = 47 },
        { key = "bgActive", atlas = "UF-Essence-BG-Active", w = 24, h = 24 },
        { key = "trailIn", atlas = "UF-Essence-TimerSpin-Trail", w = 28, h = 28 },
        { key = "progB", atlas = "UF-Essence-Icon-ProgB", w = 28, h = 28 },
        { key = "progC", atlas = "UF-Essence-Icon-ProgC", w = 28, h = 28 },
        { key = "prog", atlas = "UF-Essence-Icon-Prog", w = 24, h = 24 },
        { key = "trail", atlas = "UF-Essence-Spinner", w = 24, h = 24 },
        { key = "icon", atlas = "UF-Essence-Icon", w = 24, h = 24 },
        { key = "rimGlow", atlas = "UF-Essence-FX-RimGlw", w = 24, h = 24 },
        { key = "rimGlowDep", atlas = "UF-Essence-FX-RimGlwDep", w = 24, h = 24 },
        { key = "iconDep", atlas = "UF-Essence-Icon-Dep", w = 28, h = 28 },
        { key = "iconGlow", atlas = "UF-Essence-Icon-Glw", w = 24, h = 24 },
        { key = "spinnerOut", atlas = "UF-Essence-SpinnerOut", w = 28, h = 28 },
        { key = "spinStar", atlas = "UF-Essence-Spin-Stars", w = 32, h = 32 },
        { key = "timer", atlas = "UF-Essence-TimerSpin", w = 24, h = 24 },
        { key = "smoke", atlas = "UF-Essence-FX-DepSmoke", w = 14, h = 26, y = 10 },
    },
    states = {
        EMPTY = { base = { bg = 1 }, length = 0 },
        FULL = { base = { bg = 1, bgActive = 1, prog = 1, icon = 1 }, length = 0 },
        -- The point that is recharging. Its 5 seconds are stretched over
        -- the real recharge (see AP.BlizzardProgress).
        FILLING = { base = { bg = 1 }, length = 5, follows = true, tracks = {
            { "timer", "turn", -360, 0, 5 },
            { "timer", "alpha", 0, 1, 0, 0.1 }, { "timer", "alpha", 1, 0, 2.8, 2.9 },
            { "timer", "rise", 20, 4.9, 5 },
            { "trail", "turn", -360, 0, 5 },
            { "trail", "alpha", 0, 1, 0.5, 2.5 }, { "trail", "alpha", 1, 0, 4.8, 5 },
            { "trailIn", "turn", -360, 0, 5 },
            { "trailIn", "alpha", 0, 1, 0.5, 1.5 }, { "trailIn", "alpha", 1, 0, 4.8, 5 },
            { "progB", "alpha", 0, 0.8, 2.2, 2.7 },
            { "progC", "alpha", 0, 0.8, 3.0, 3.5 },
            { "prog", "alpha", 0, 1, 4.3, 4.9 },
            { "spinOutBG", "alpha", 0, 1, 4.0, 4.3 }, { "spinOutBG", "alpha", 1, 0, 4.7, 4.9 },
            { "spinnerOut", "alpha", 0, 1, 4.3, 4.6 }, { "spinnerOut", "alpha", 1, 0, 4.6, 4.8 },
            { "spinnerOut", "turn", -260, 4.3, 4.9 },
            { "spinStar", "alpha", 0, 1, 4.3, 4.6 }, { "spinStar", "alpha", 1, 0, 4.6, 4.8 },
            { "spinStar", "turn", -260, 4.3, 5 },
        } },
        -- A point that has just filled.
        DONE = { base = { bg = 1, prog = 1 }, length = 1, next = "FULL", tracks = {
            { "iconGlow", "alpha", 0, 1, 0, 0.25 }, { "iconGlow", "alpha", 1, 0, 0.5, 1 },
            { "icon", "alpha", 0, 1, 0, 0.25 },
            { "rimGlow", "alpha", 0, 1, 0, 0.25 }, { "rimGlow", "alpha", 1, 0, 0.5, 0.8 },
            { "bgActive", "alpha", 0, 1, 0, 0.5 },
            { "burst", "alpha", 0, 0.8, 0, 0.2 }, { "burst", "alpha", 0.8, 0, 0.2, 0.6 },
            { "burst", "turn", -30, 0, 0.2 }, { "burst", "turn", -10, 0.2, 0.7 },
        } },
        -- A point that has just been spent.
        SPENT = { base = { bg = 1, depBG = 1, bgActive = 1, icon = 1, rimGlowDep = 1, iconDep = 1 }, length = 1, next = "EMPTY", tracks = {
            { "rimGlowDep", "alpha", 1, 0, 0.3, 0.8 },
            { "iconDep", "alpha", 1, 0, 0.3, 0.8 },
            { "depBG", "alpha", 1, 0, 0.3, 0.8 },
            { "bgActive", "alpha", 1, 0, 0, 0.8 },
            { "icon", "alpha", 1, 0, 0, 0.5 },
            { "smoke", "alpha", 0, 1, 0, 0.3 }, { "smoke", "alpha", 1, 0, 0.4, 0.9 },
            { "smoke", "rise", 2, 0, 0.3 }, { "smoke", "rise", 3, 0.3, 1 },
        } },
    },
}

-- A flipbook that shows from t0 and is gone at t1.
local function Flip(key, t0, t1)
    return { { key, "alpha", 1, 1, t0, t0 }, { key, "flip", t0, t1 }, { key, "alpha", 0, 0, t1, t1 } }
end

-- Combo Points with a Rogue's art. A charged point (the blue ones a
-- talent gives) has its own states, named with "_C". Of the game's 13
-- ways to go between the four looks, filling and spending are rebuilt
-- for each kind; a point that only changes kind while resting just
-- switches look.
local ROGUE = {
    point = 20, gap = 4 / 20, charged = true,
    textures = {
        { key = "shadow", atlas = "uf-roguecp-bg-shadow", w = 25, h = 25, y = -4 },
        { key = "bgDis", atlas = "uf-roguecp-bg-dis", w = 20, h = 20 },
        { key = "bgActive", atlas = "uf-roguecp-bg", w = 20, h = 20 },
        { key = "bgGlow", atlas = "uf-roguecp-bg", w = 20, h = 20 },
        { key = "icon", atlas = "uf-roguecp-icon-red", w = 14, h = 15 },
        { key = "fx", atlas = "uf-roguecp-fx-red", w = 14, h = 14 },
        { key = "frameGlow", atlas = "uf-roguecp-frame-glow", w = 23, h = 23 },
        { key = "chDis", atlas = "uf-roguecp-bg-anima-dis", w = 20, h = 20 },
        { key = "chActive", atlas = "uf-roguecp-bg-anima", w = 20, h = 20 },
        { key = "chGlow", atlas = "uf-roguecp-bg-animaglow", w = 24, h = 24 },
        { key = "iconC", atlas = "uf-roguecp-icon-blue", w = 14, h = 15 },
        { key = "fxC", atlas = "uf-roguecp-fx-blue", w = 14, h = 14 },
        { key = "slash", atlas = "uf-roguecp-slash-red", w = 43, h = 43, flip = { 3, 6, 17 } },
        { key = "slashC", atlas = "uf-roguecp-slash-blue", w = 43, h = 43, flip = { 3, 6, 17 } },
    },
    states = {
        EMPTY = { base = { shadow = 1, bgDis = 1 }, length = 0 },
        FULL = { base = { shadow = 1, bgActive = 1, icon = 1 }, length = 0 },
        DONE = { base = { shadow = 1, bgDis = 1 }, length = 0.57, next = "FULL", tracks = {
            Flip("slash", 0, 0.57),
            { "icon", "alpha", 0, 0.5, 0, 0.10 }, { "icon", "alpha", 0.5, 1, 0.27, 0.54 },
            { "bgActive", "alpha", 0, 1, 0.20, 0.37 },
            { "bgDis", "alpha", 1, 0, 0.37, 0.47 },
            { "bgGlow", "alpha", 0, 1, 0, 0.17 }, { "bgGlow", "alpha", 1, 0, 0.17, 0.57 },
        } },
        SPENT = { base = { shadow = 1, bgActive = 1, icon = 1, fx = 1, frameGlow = 1 }, length = 0.5, next = "EMPTY", tracks = {
            { "frameGlow", "alpha", 1, 0, 0, 0.50 },
            { "icon", "alpha", 1, 0, 0, 0.17 },
            { "fx", "alpha", 1, 0, 0, 0.40 },
            { "bgActive", "alpha", 1, 0, 0.20, 0.37 },
            { "bgDis", "alpha", 0, 1, 0.37, 0.47 },
        } },
        EMPTY_C = { base = { shadow = 1, chDis = 1 }, length = 0 },
        FULL_C = { base = { shadow = 1, chActive = 1, iconC = 1 }, length = 0 },
        DONE_C = { base = { shadow = 1, chDis = 1, bgGlow = 1 }, length = 0.57, next = "FULL_C", tracks = {
            Flip("slashC", 0, 0.57),
            { "chActive", "alpha", 0, 1, 0.20, 0.37 },
            { "iconC", "alpha", 0, 0.5, 0, 0.10 }, { "iconC", "alpha", 0.5, 1, 0.27, 0.54 },
            { "chDis", "alpha", 1, 0.5, 0, 0.10 }, { "chDis", "alpha", 0.5, 0, 0.37, 0.50 },
            { "bgGlow", "alpha", 1, 0, 0, 0.47 },
        } },
        SPENT_C = { base = { shadow = 1, chGlow = 1, iconC = 1, fxC = 1 }, length = 0.5, next = "EMPTY_C", tracks = {
            { "chGlow", "alpha", 1, 0, 0, 0.50 },
            { "iconC", "alpha", 1, 0, 0, 0.17 },
            { "fxC", "alpha", 1, 0, 0, 0.40 },
            { "chDis", "alpha", 0, 1, 0.17, 0.50 },
        } },
    },
}

-- Combo Points with a Druid's art (cat form).
local DRUID = {
    point = 20, gap = 4 / 20,
    textures = {
        { key = "shadow", atlas = "UF-DruidCP-BG-Shadow", w = 25, h = 25, y = -2 },
        { key = "bgDis", atlas = "UF-DruidCP-BG-Dis", w = 22, h = 22 },
        { key = "bgActive", atlas = "UF-DruidCP-BG-Active", w = 22, h = 22 },
        { key = "bgGlow", atlas = "UF-DruidCP-BG-Glow", w = 36, h = 36 },
        { key = "deplete", atlas = "UF-DruidCP-Deplete", w = 16, h = 15 },
        { key = "icon", atlas = "UF-DruidCP-Icon", w = 14, h = 14 },
        { key = "ringGlow", atlas = "UF-DruidCP-Ring-Glow", w = 23, h = 23 },
        { key = "slash", atlas = "UF-DruidCP-Slash", w = 26, h = 41, x = 1, y = 3, flip = { 3, 8, 20 } },
        { key = "smoke", atlas = "UF-DruidCP-Smoke", w = 22, h = 48, y = 15 },
    },
    states = {
        EMPTY = { base = { shadow = 1, bgDis = 1 }, length = 0 },
        FULL = { base = { shadow = 1, bgActive = 1, icon = 1 }, length = 0 },
        DONE = { base = { shadow = 1, bgDis = 1 }, length = 1.0, next = "FULL", tracks = {
            Flip("slash", 0, 1.0),
            { "icon", "alpha", 0, 0.5, 0, 0.10 }, { "icon", "alpha", 0.5, 1, 0.47, 0.67 },
            { "ringGlow", "alpha", 0, 1, 0, 0.27 }, { "ringGlow", "alpha", 1, 0, 0.27, 0.74 },
            { "bgActive", "alpha", 0, 1, 0.27, 0.28 },
            { "bgDis", "alpha", 1, 0, 0.27, 0.28 },
            { "bgGlow", "alpha", 0, 1, 0.17, 0.30 }, { "bgGlow", "alpha", 1, 0, 0.30, 0.70 },
        } },
        SPENT = { base = { shadow = 1, bgDis = 1, smoke = 1, ringGlow = 1, icon = 1, deplete = 1 }, length = 0.66, next = "EMPTY", tracks = {
            { "smoke", "alpha", 1, 0, 0.33, 0.56 }, { "smoke", "rise", 7, 0, 0.56 },
            { "ringGlow", "alpha", 1, 0, 0.43, 0.66 },
            { "icon", "alpha", 1, 0, 0, 0.20 },
            { "deplete", "alpha", 1, 0, 0.23, 0.43 },
        } },
    },
}

AP.BLIZZARD_STYLES.COMBO_POINTS = { byClass = { ROGUE = ROGUE, DRUID = DRUID }, default = ROGUE }

AP.BLIZZARD_STYLES.CHI = {
    point = 21, gap = 3 / 21,
    textures = {
        { key = "bg", atlas = "uf-chi-bg", w = 25, h = 25, y = -2.5 },
        { key = "bgGlow", atlas = "uf-chi-fx-bgglow", w = 35, h = 35, y = -1 },
        { key = "bgActive", atlas = "uf-chi-bg-active", w = 25, h = 25, y = -2.5 },
        { key = "wind", atlas = "uf-chi-windfx", w = 37, h = 36, x = -1, y = 3, flip = { 3, 6, 17 } },
        { key = "fx2", atlas = "uf-chi-fx-2", w = 14, h = 14 },
        { key = "icon", atlas = "uf-chi-icon", w = 14, h = 15 },
        { key = "deplete", atlas = "uf-chi-fx-deplete", w = 14, h = 14 },
        { key = "outerGlow", atlas = "uf-chi-outerglow", w = 24, h = 24, y = -0.5 },
        { key = "smoke", atlas = "uf-chi-fx-smoke", w = 20, h = 40, y = 6 },
        { key = "gleam", atlas = "uf-chi-orbgleam", w = 14, h = 15 },
    },
    states = {
        EMPTY = { base = { bg = 1, gleam = 1 }, length = 0 },
        FULL = { base = { bgActive = 1, icon = 1, gleam = 1 }, length = 0 },
        DONE = { base = { bg = 1, gleam = 1 }, length = 0.83, next = "FULL", tracks = {
            Flip("wind", 0, 0.57),
            { "outerGlow", "alpha", 0, 1, 0, 0.17 }, { "outerGlow", "alpha", 1, 0, 0.18, 0.83 },
            { "icon", "alpha", 0, 1, 0.40, 0.83 },
            { "fx2", "alpha", 0, 1, 0, 0.40 }, { "fx2", "alpha", 1, 0, 0.40, 0.83 }, { "fx2", "turn", -65, 0, 0.43, "linear" },
            { "bgActive", "alpha", 0, 1, 0, 0.15 },
            { "bg", "alpha", 1, 0, 0.17, 0.27 },
            { "bgGlow", "alpha", 0, 1, 0, 0.17 }, { "bgGlow", "alpha", 1, 0, 0.50, 0.83 },
        } },
        SPENT = { base = { bg = 1, gleam = 1, outerGlow = 1, smoke = 1, icon = 1, deplete = 1 }, length = 0.5, next = "EMPTY", tracks = {
            { "outerGlow", "alpha", 1, 0, 0.33, 0.50 },
            { "smoke", "alpha", 1, 0, 0.30, 0.50 }, { "smoke", "rise", 5, 0, 0.50 },
            { "icon", "alpha", 1, 0, 0, 0.20 },
            { "deplete", "alpha", 1, 0, 0, 0.50 }, { "deplete", "turn", -30, 0, 0.50, "linear" },
        } },
    },
}

-- Holy Power. The game draws its five runes as five different pictures
-- on one holder; here each pip is its own rune (pip 6 and on start over
-- at rune 1). The holder is drawn behind five pips in a row (not for
-- other shapes, other counts or pips placed by hand): its active look
-- with 1 or more, its glow with 3 or more. The default gap spaces the
-- runes as the game does (their middles span 94.2 of the holder's 150).
AP.BLIZZARD_STYLES.HOLY_POWER = {
    point = 18, gap = (94.2 / 4 - 18) / 18, numbered = 5,
    holder = { w = 150, h = 43, x = 0.9, count = 5, textures = {
        { key = "bg", atlas = "uf-holypower-runeholder", at = 0 },
        { key = "active", atlas = "uf-holypower-runeholder-active", at = 1 },
        { key = "glow", atlas = "uf-holypower-runeholder-glow", at = 3 },
        { key = "thinGlow", atlas = "uf-holypower-runeholder-thinglow", at = 3 },
    } },
    textures = {
        { key = "bg", atlas = "uf-holypower-rune%d", sizes = { { 18, 18 }, { 20, 16 }, { 17, 15 }, { 15, 16 }, { 18, 16 } } },
        { key = "fx", atlas = "uf-holypower-rune%d-fx", y = 5, sizes = { { 30, 26 }, { 35, 24 }, { 28, 24 }, { 24, 25 }, { 28, 25 } } },
        { key = "deplete", atlas = "UF-HolyPower-DepleteRune%d", flip = { 5, 6, 26 }, ys = { 7, 7, 9, 7, 7 },
            sizes = { { 26, 43 }, { 28, 42 }, { 27, 43 }, { 27, 42 }, { 27, 44 } } },
        { key = "active", atlas = "uf-holypower-rune%d-active", sizes = { { 23, 23 }, { 24, 22 }, { 23, 21 }, { 21, 22 }, { 22, 23 } } },
        { key = "glow", atlas = "uf-holypower-rune%d-glow", sizes = { { 26, 26 }, { 27, 25 }, { 26, 25 }, { 24, 25 }, { 26, 26 } } },
        { key = "blur", atlas = "uf-holypower-rune%d-blur", sizes = { { 15, 20 }, { 16, 19 }, { 15, 19 }, { 13, 18 }, { 15, 20 } } },
    },
    states = {
        EMPTY = { base = { bg = 1 }, length = 0 },
        FULL = { base = { bg = 1, active = 1 }, length = 0 },
        DONE = { base = { bg = 1, blur = 1 }, length = 0.80, next = "FULL", tracks = {
            { "fx", "alpha", 0, 1, 0, 0.30 }, { "fx", "alpha", 1, 0, 0.30, 0.80 },
            { "blur", "alpha", 1, 0, 0.27, 0.80 }, { "blur", "rise", 2, 0, 0.80 },
            { "glow", "alpha", 0, 1, 0.10, 0.33 }, { "glow", "alpha", 1, 0, 0.33, 0.80 },
            { "active", "alpha", 0, 1, 0.10, 0.33 },
        } },
        SPENT = { base = { bg = 1 }, length = 0.87, next = "EMPTY", tracks = {
            Flip("deplete", 0, 0.87),
        } },
    },
}

-- Soul Shards. A pip is a square, so the game's 23 by 30 shard is fitted
-- by its height. Not rebuilt: a Destruction Warlock's part-filled shards
-- (shards show whole) and the glow of a full bar in combat.
AP.BLIZZARD_STYLES.SOUL_SHARDS = {
    point = 30, gap = -6 / 30,
    textures = {
        { key = "bg", atlas = "UF-SoulShard-Holder", w = 23, h = 30, y = -4.5 },
        { key = "frameGlow", atlas = "UF-SoulShard-FX-FrameGlow", w = 29, h = 36, y = -3.5 },
        { key = "icon", atlas = "UF-SoulShard-Icon", w = 15, h = 20, y = -3 },
        { key = "deplete", atlas = "UF-SoulShards-Flipbook-DepleteC", w = 29, h = 35, x = -1, y = 4, flip = { 3, 6, 15 } },
        { key = "fx2", atlas = "UF-SoulShard-FX2", w = 16, h = 20, y = -3 },
        { key = "iconGlow", atlas = "UF-SoulShard-IconGlow", w = 15, h = 20, y = -3 },
        { key = "fx3", atlas = "UF-SoulShard-FX3", w = 16, h = 23, y = -1 },
        { key = "soul", atlas = "UF-SoulShards-Flipbook-Soul", w = 34, h = 53, y = 15, flip = { 3, 7, 18 } },
    },
    states = {
        EMPTY = { base = { bg = 1 }, length = 0 },
        FULL = { base = { bg = 1, icon = 1 }, length = 0 },
        DONE = { base = { bg = 1 }, length = 0.67, next = "FULL", tracks = {
            Flip("soul", 0, 0.60),
            { "fx3", "alpha", 0, 1, 0.17, 0.34 }, { "fx3", "alpha", 0, 0, 0.34, 0.34 },
            { "iconGlow", "alpha", 0, 1, 0.17, 0.34 }, { "iconGlow", "alpha", 1, 0, 0.34, 0.67 },
            { "frameGlow", "alpha", 0, 1, 0.17, 0.37 }, { "frameGlow", "alpha", 1, 0, 0.37, 0.67 },
            { "fx2", "alpha", 0, 1, 0, 0.17 }, { "fx2", "alpha", 1, 0, 0.17, 0.52 },
            { "icon", "alpha", 0, 1, 0.47, 0.67 },
        } },
        SPENT = { base = { bg = 1, frameGlow = 1 }, length = 0.5, next = "EMPTY", tracks = {
            Flip("deplete", 0, 0.50),
            { "frameGlow", "alpha", 1, 0, 0, 0.50 },
        } },
    },
}

AP.BLIZZARD_STYLES.ARCANE_CHARGES = {
    point = 21, gap = 10 / 21,
    textures = {
        { key = "shadow", atlas = "UF-Arcane-BGShadow", w = 27, h = 27, y = -2.5 },
        { key = "bg", atlas = "UF-Arcane-BG", w = 21, h = 21 },
        { key = "circle", atlas = "UF-Arcane-MagicCirc", w = 37, h = 37 },
        { key = "triangle", atlas = "UF-Arcane-MagicTriangle", w = 38, h = 38 },
        { key = "square", atlas = "UF-Arcane-MagicSquare", w = 24, h = 24 },
        { key = "diamond", atlas = "UF-Arcane-MagicDiamond", w = 36, h = 36 },
        { key = "icon", atlas = "UF-Arcane-Icon", w = 19, h = 19 },
        { key = "orb", atlas = "UF-Arcane-Orb", w = 18, h = 18 },
        { key = "flare", atlas = "UF-Arcane-Flare", w = 35, h = 33 },
        { key = "shock", atlas = "UF-Arcane-ShockFX", w = 50, h = 45, y = 1, flip = { 5, 6, 28 } },
        { key = "outerFX", atlas = "UF-Arcane-OuterFX", w = 18, h = 18 },
        { key = "frameGlow", atlas = "UF-Arcane-FrameGlow", w = 29, h = 29 },
    },
    states = {
        EMPTY = { base = { shadow = 1, bg = 1, orb = 1 }, length = 0 },
        FULL = { base = { shadow = 1, bg = 1, orb = 1, icon = 1 }, length = 0 },
        DONE = { base = { shadow = 1, bg = 1, orb = 1 }, length = 1.17, next = "FULL", tracks = {
            { "frameGlow", "alpha", 0, 0.45, 0, 0.17 }, { "frameGlow", "alpha", 0.45, 0.7, 0.17, 0.77 }, { "frameGlow", "alpha", 0.7, 0, 0.97, 1.17 },
            Flip("shock", 0, 1.0),
            { "icon", "alpha", 0, 0.5, 0, 0.10 }, { "icon", "alpha", 0.5, 1, 0.47, 0.60 },
            { "flare", "alpha", 0, 1, 0.23, 0.46 }, { "flare", "alpha", 1, 0.65, 0.46, 0.73 }, { "flare", "alpha", 0.65, 0, 0.73, 1.00 },
            { "diamond", "alpha", 0, 1, 0, 0.33 }, { "diamond", "alpha", 1, 0, 0.33, 0.90 },
            { "square", "alpha", 0, 1, 0, 0.27 }, { "square", "alpha", 1, 0, 0.27, 0.90 },
            { "circle", "alpha", 0, 1, 0, 0.17 }, { "circle", "alpha", 1, 0, 0.50, 1.00 },
            { "triangle", "alpha", 0, 1, 0.17, 0.27 }, { "triangle", "alpha", 1, 0, 0.27, 0.80 },
        } },
        SPENT = { base = { shadow = 1, bg = 1, orb = 1, icon = 1, flare = 1, outerFX = 1 }, length = 0.385, next = "EMPTY", tracks = {
            { "frameGlow", "alpha", 0, 1, 0, 0.08 }, { "frameGlow", "alpha", 1, 0, 0.12, 0.355 },
            { "icon", "alpha", 1, 0, 0, 0.15 },
            { "flare", "alpha", 1, 0, 0, 0.25 },
            { "outerFX", "alpha", 1, 0, 0.15, 0.385 },
        } },
    },
}

-- Runes. The art follows the Death Knight's spec. The recharging rune is
-- the next pip, and follows the rune nearest to ready. Not rebuilt: the
-- cooldown swipe, several runes recharging at once (the game shows up to
-- three), and the runes re-sorting themselves.
AP.BLIZZARD_STYLES.RUNES = {
    point = 24, gap = -1 / 24, variant = "RUNE_SPEC",
    textures = {
        { key = "shadow", atlas = "UF-DKRunes-BGShadow", w = 25, h = 25, y = -3 },
        { key = "bgDis", atlas = "UF-DKRunes-BGDis", w = 27, h = 27 },
        { key = "bgActive", atlas = "UF-DKRunes-BGActive", w = 27, h = 27 },
        { key = "skullDis", atlas = "UF-DKRunes-SkullDis", w = 16, h = 17 },
        { key = "grad", atlas = "UF-DKRunes-%s-SkullGrad", w = 16, h = 17 },
        { key = "lines", atlas = "UF-DKRunes-%s-SkullLines", w = 16, h = 16 },
        { key = "active", atlas = "UF-DKRunes-%s-SkullActive", w = 16, h = 17 },
        { key = "mid", atlas = "UF-DKRunes-%s-SkullMid", w = 16, h = 17 },
        { key = "eyes", atlas = "UF-DKRunes-%s-Eyes", w = 18, h = 11, y = 1 },
        { key = "glow", atlas = "UF-DKRunes-%s-FilledGlwA", w = 27, h = 27 },
        { key = "glow2", atlas = "UF-DKRunes-%s-FilledGlwB", w = 27, h = 27 },
        { key = "smoke", atlas = "UF-DKRunes-%s-Smoke", w = 27, h = 23, y = -4 },
        { key = "deplete", atlas = "UF-DKRunes-%sDeplete", w = 20, h = 36, y = 10, flip = { 4, 6, 23 } },
    },
    states = {
        EMPTY = { base = { shadow = 1, bgDis = 1, skullDis = 0.4 }, length = 0 },
        FULL = { base = { shadow = 1, bgActive = 1, active = 1 }, length = 0 },
        -- The game's 6.83 second fill, stretched over the rune's cooldown.
        FILLING = { base = { shadow = 1, bgDis = 1, skullDis = 0.4 }, length = 6.83, follows = true, tracks = {
            { "grad", "alpha", 0, 0.3, 0.86, 4.04 },
            { "lines", "alpha", 0, 0.16, 0.86, 4.04 }, { "lines", "alpha", 0.16, 0.3, 4.04, 6.83 },
        } },
        -- The end of the game's "cooldown ending" flourish, from the
        -- moment the rune is ready.
        DONE = { base = { shadow = 1, bgActive = 1, mid = 1, eyes = 1, glow = 1, glow2 = 1, smoke = 0.66 }, length = 0.97, next = "FULL", tracks = {
            { "glow", "alpha", 1, 0, 0.17, 0.40 },
            { "glow2", "alpha", 1, 0, 0.33, 0.50 },
            { "active", "alpha", 0, 1, 0.10, 0.11 },
            { "mid", "alpha", 1, 0, 0.10, 0.50 },
            { "eyes", "alpha", 1, 0, 0.47, 0.97 },
            { "smoke", "alpha", 0.66, 1, 0, 0.17 }, { "smoke", "alpha", 1, 0, 0.17, 0.36 },
            { "smoke", "rise", 5.66, 0, 0 }, { "smoke", "rise", 6.34, 0, 0.37 },
        } },
        SPENT = { base = { shadow = 1, bgDis = 1, skullDis = 1, glow2 = 1, lines = 1 }, length = 1.1, next = "EMPTY", tracks = {
            { "skullDis", "alpha", 1, 0.4, 0, 0.67 },
            { "deplete", "alpha", 0, 1, 0, 0.10 }, { "deplete", "flip", 0, 1.0 }, { "deplete", "alpha", 1, 0, 1.0, 1.1 },
            { "glow2", "alpha", 1, 0, 0, 0.40 },
            { "lines", "alpha", 1, 0, 0.40, 0.83 },
        } },
    },
}

-- Flip() gives three tracks in one entry; a state's track list is
-- flattened here so each entry is one track.
local function Flatten(style)
    for _, st in pairs(style.states) do
        if st.tracks then
            local flat = {}
            for _, tr in ipairs(st.tracks) do
                if type(tr[1]) == "table" then
                    for _, inner in ipairs(tr) do flat[#flat + 1] = inner end
                else
                    flat[#flat + 1] = tr
                end
            end
            st.tracks = flat
        end
    end
end

-- What the rebuilt pips of a resource leave out, said on the Basics sub-tab.
AP.BLIZZARD_NOTES = {
    HOLY_POWER = "The holder behind the runes shows for five pips in a row; other shapes show the runes alone. Its glow at 3 or more is steady, not pulsing.",
    SOUL_SHARDS = "Not rebuilt: a Destruction Warlock's part-filled shards, and the glow of a full bar in combat.",
    RUNES = "Not rebuilt: the cooldown swipe; one rune shows recharging at a time, where the game shows up to three.",
}

-- Returns the rebuilt style for a resource on this character (Combo
-- Points have a Rogue's art and a Druid's), or nil when it has none.
function AP.BlizzardStyleDef(resource)
    local st = AP.BLIZZARD_STYLES[resource or ""]
    if st and st.byClass then
        local class = select(2, UnitClass("player"))
        st = st.byClass[class or ""] or st.default
    end
    return st
end

for _, st in pairs(AP.BLIZZARD_STYLES) do
    if st.byClass then
        for _, one in pairs(st.byClass) do Flatten(one) end
    else
        Flatten(st)
    end
end

-- Returns the rebuilt style for a group, or nil when the group does not
-- ask for Blizzard style or its resource has not been rebuilt.
function AP.BlizzardStyleFor(cfg)
    if not AP.WantsBlizzardStyle(cfg) then return nil end
    return AP.BlizzardStyleDef(cfg.resource)
end

-- Returns the resources Blizzard style is rebuilt for.
function AP.BlizzardStyleResources()
    local out = {}
    for key in pairs(AP.BLIZZARD_STYLES) do out[#out + 1] = key end
    table.sort(out)
    return out
end

-- Rune colors a Death Knight's Blizzard style runes can take. "SPEC"
-- follows the current spec, as the game does; "MIXED" is two of each
-- color in a row (Blood, Frost, Unholy); "EACH" is picked rune by rune.
AP.RUNE_COLORS = { "Blood", "Frost", "Unholy" }
AP.RUNE_MIXED = { "Blood", "Blood", "Frost", "Frost", "Unholy", "Unholy" }
function AP.RuneColorChoices()
    return {
        { value = "SPEC", text = "Follow my spec" },
        { value = "MIXED", text = "Two of each" },
        { value = "Blood", text = "Blood (red)" },
        { value = "Frost", text = "Frost (blue)" },
        { value = "Unholy", text = "Unholy (green)" },
        { value = "EACH", text = "Pick each rune" },
    }
end

-- Returns the rune color the current spec gives, or "Default" with none.
function AP.SpecRuneColor()
    local spec = type(GetSpecialization) == "function" and GetSpecialization() or nil
    return AP.RUNE_COLORS[spec or 0] or "Default"
end

-- Returns a group's rune color setting ("SPEC" when not set or unknown).
function AP.RuneColorMode(cfg)
    local p = cfg and AP.Settings(cfg)
    local m = p and p.runeColor
    if m == "MIXED" or m == "EACH" or m == "Blood" or m == "Frost" or m == "Unholy" then return m end
    return "SPEC"
end

-- Returns the word a style's "%s" atlas names take now: a Death Knight's
-- rune color for the pip in that place (1 is the first pip) by the
-- group's rune color setting, or the spec's when cfg is left out.
function AP.BlizzardVariant(style, cfg, place)
    if style.variant ~= "RUNE_SPEC" then return nil end
    local mode = AP.RuneColorMode(cfg)
    if mode == "Blood" or mode == "Frost" or mode == "Unholy" then return mode end
    local i = ((tonumber(place) or 1) - 1) % 6 + 1
    if mode == "MIXED" then return AP.RUNE_MIXED[i] end
    if mode == "EACH" then
        local list = AP.Settings(cfg).runeColors
        local pick = type(list) == "table" and list[i]
        if pick == "Blood" or pick == "Frost" or pick == "Unholy" then return pick end
    end
    return AP.SpecRuneColor()
end

--------------------------------------------------------------------------
-- Evaluating a state
--------------------------------------------------------------------------

local function Share(t, t0, t1)
    if t1 <= t0 then return (t >= t1) and 1 or 0 end
    return math.max(0, math.min(1, (t - t0) / (t1 - t0)))
end

-- Eases a share so it starts and ends gently.
local function InOut(s) return s * s * (3 - 2 * s) end

-- Returns { [key] = { alpha, turn, rise, frame } } for every texture of
-- a style in a state at t seconds: opacity 0 to 1, a turn in degrees, a
-- shift up in the game's pixels and a flipbook's cell. A fade holds its end value until a later fade
-- of the same texture starts.
function AP.BlizzardEval(style, stateName, t)
    if not style.byKey then
        style.byKey = {}
        for _, tex in ipairs(style.textures) do style.byKey[tex.key] = tex end
    end
    local state = style.states[stateName] or style.states.EMPTY
    local out = {}
    for _, tex in ipairs(style.textures) do
        out[tex.key] = { alpha = (state.base and state.base[tex.key]) or 0, turn = 0, rise = 0, frame = 0 }
    end
    for _, tr in ipairs(state.tracks or {}) do
        local v = out[tr[1]]
        if v then
            if tr[2] == "alpha" then
                if t >= tr[5] then v.alpha = tr[3] + (tr[4] - tr[3]) * Share(t, tr[5], tr[6]) end
            elseif tr[2] == "turn" then
                local sh = Share(t, tr[4], tr[5])
                v.turn = v.turn + tr[3] * ((tr[6] == "linear") and sh or InOut(sh))
            elseif tr[2] == "flip" then
                -- Which cell of the flipbook shows (0 is the first).
                local def = style.byKey and style.byKey[tr[1]]
                local frames = def and def.flip and def.flip[3] or 1
                v.frame = math.min(frames - 1, math.floor(Share(t, tr[3], tr[4]) * frames))
            elseif tr[2] == "rise" then
                v.rise = v.rise + tr[3] * Share(t, tr[4], tr[5])
            end
        end
    end
    return out
end

--------------------------------------------------------------------------
-- Drawing
--------------------------------------------------------------------------

-- Returns the size and offset a texture has on pip number n: w, h, x, y
-- in the game's pixels.
local function TexBox(def, n)
    local size = def.sizes and def.sizes[n]
    return size and size[1] or def.w, size and size[2] or def.h, def.x or 0, (def.ys and def.ys[n]) or def.y or 0
end

-- Builds (when the style, its variant or the pip's number changed) the
-- textures of a rebuilt pip on a pip frame, and sizes them for the pip.
-- order is the pip's number in fill order; variant is its rune color
-- (nil for styles without one).
local function BuildPip(pip, style, order, variant)
    local n = style.numbered and ((order - 1) % style.numbered + 1) or nil
    if pip.blizzStyle ~= style or pip.blizzVariant ~= variant or pip.blizzNumber ~= n then
        for _, t in pairs(pip.blizzTex or {}) do t:Hide() end
        pip.blizzAll = pip.blizzAll or {}
        pip.blizzTex, pip.blizzCoords = {}, {}
        pip.blizzStyle, pip.blizzVariant, pip.blizzNumber = style, variant, n
        for i, def in ipairs(style.textures) do
            -- One texture object per place in the stack, kept and reused.
            local t = pip.blizzAll[i] or pip:CreateTexture(nil, "ARTWORK", nil, math.max(-8, math.min(7, math.floor((i - 1) / 2) - 4)))
            pip.blizzAll[i] = t
            local atlas = def.atlas
            if atlas:find("%%s") then atlas = atlas:format(variant or "Default") end
            if atlas:find("%%d") then atlas = atlas:format(n or 1) end
            pcall(t.SetRotation, t, 0)
            if def.flip then
                -- A flipbook is drawn from its sheet a cell at a time, so
                -- the sheet's place in its file is needed.
                local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas)
                if info and (info.file or info.filename) then
                    t:SetTexture(info.file or info.filename)
                    pip.blizzCoords[def.key] = { info.leftTexCoord or 0, info.rightTexCoord or 1, info.topTexCoord or 0, info.bottomTexCoord or 1 }
                else
                    pcall(t.SetAtlas, t, atlas)
                    pip.blizzCoords[def.key] = false
                end
            else
                pcall(t.SetAtlas, t, atlas)
            end
            pip.blizzTex[def.key] = t
        end
        pip.blizzState, pip.blizzStart = nil, nil
    end
    local k = pip:GetWidth() / style.point
    pip.blizzScale = k
    for _, def in ipairs(style.textures) do
        local w, h = TexBox(def, n)
        pip.blizzTex[def.key]:SetSize(w * k, h * k)
    end
end

-- Shows a rebuilt pip in a state at t seconds.
local function DrawPip(pip, style, stateName, t)
    local vals = AP.BlizzardEval(style, stateName, t)
    local k = pip.blizzScale or 1
    for _, def in ipairs(style.textures) do
        local tex, v = pip.blizzTex[def.key], vals[def.key]
        local coords = def.flip and pip.blizzCoords[def.key]
        -- A flipbook whose sheet could not be found stays hidden (the
        -- whole sheet squeezed into one cell would look wrong).
        if v.alpha <= 0 or (def.flip and not coords) then
            tex:Hide()
        else
            local _, _, x, y = TexBox(def, pip.blizzNumber)
            tex:SetAlpha(v.alpha)
            tex:ClearAllPoints()
            tex:SetPoint("CENTER", pip, "CENTER", x * k, (y + v.rise) * k)
            if def.flip then
                local rows, cols = def.flip[1], def.flip[2]
                local col, row = v.frame % cols, math.floor(v.frame / cols)
                local l, r, top, bottom = coords[1], coords[2], coords[3], coords[4]
                local cw, ch = (r - l) / cols, (bottom - top) / rows
                tex:SetTexCoord(l + col * cw, l + (col + 1) * cw, top + row * ch, top + (row + 1) * ch)
            else
                pcall(tex.SetRotation, tex, math.rad(v.turn))
            end
            tex:Show()
        end
    end
end

-- Hides the rebuilt textures of a pip (a group that left Blizzard style).
function AP.BlizzardClearPip(pip)
    for _, t in pairs(pip.blizzTex or {}) do t:Hide() end
    pip.blizzState, pip.blizzStart = nil, nil
end

-- Returns how far the recharging point has got, 0 to 1, or nil when the
-- game can't say.
function AP.BlizzardProgress(cfg)
    if cfg.resource == "RUNES" then
        -- The rune nearest to ready.
        if type(GetRuneCooldown) ~= "function" then return nil end
        local best
        for i = 1, 6 do
            local ok, start, duration, ready = pcall(GetRuneCooldown, i)
            if ok and ready == false and type(start) == "number" and type(duration) == "number" and duration > 0 then
                local share = math.max(0, math.min(1, (GetTime() - start) / duration))
                if not best or share > best then best = share end
            end
        end
        return best
    end
    return AR.PartialPip(cfg)
end

-- Returns true when a group in this style shows the style's holder:
-- the holder's number of pips, in a row, none placed by hand.
function AP.BlizzardHolderFits(cfg, style, total)
    local h = style and style.holder
    if not h or total ~= h.count then return false end
    local s = AP.Settings(cfg)
    return s.shape == "ROW" and not AP.HasHandLayout(cfg, total)
end

-- Hides a group's holder (it left Blizzard style, or no longer fits).
function AP.BlizzardHideHolder(bar)
    if bar.blizzHolder then
        for _, t in pairs(bar.blizzHolder) do t:Hide() end
    end
end

-- Draws the holder behind the middle pip, sized like the pips, and shows
-- each of its textures from its number of points filled up.
function AP.BlizzardDrawHolder(bar, style, total)
    if not AP.BlizzardHolderFits(bar.config, style, total) then return AP.BlizzardHideHolder(bar) end
    local h = style.holder
    local mid = bar.pips[math.floor(total / 2) + 1]
    local k = mid:GetWidth() / style.point
    bar.blizzHolder = bar.blizzHolder or {}
    local filled = bar.pipFilled or 0
    for i, def in ipairs(h.textures) do
        local t = bar.blizzHolder[def.key]
        if not t then
            t = mid:GetParent():CreateTexture(nil, "BACKGROUND", nil, math.min(7, i - 6))
            bar.blizzHolder[def.key] = t
        end
        pcall(t.SetAtlas, t, def.atlas)
        t:SetSize(h.w * k, h.h * k)
        t:ClearAllPoints()
        t:SetPoint("CENTER", mid, "CENTER", h.x * k, 0)
        t:SetShown(filled >= def.at)
    end
end

-- Sets up a group's pips for Blizzard style after they were laid out.
function AP.BlizzardLayout(bar, style, total)
    for i = 1, total do
        local pip = bar.pips[i]
        BuildPip(pip, style, bar.pipOrder and bar.pipOrder[i] or i, AP.BlizzardVariant(style, bar.config, i))
        pip.tex:Hide()
        pip.setTex:Hide()
        pip.fxTex:Hide()
    end
    AP.BlizzardDrawHolder(bar, style, total)
end

-- Works out each pip's state from the points filled, starts the
-- "just filled" and "just spent" states where a pip changed, and draws.
function AP.BlizzardUpdate(bar, style)
    local total, filled = bar.pipMax or 0, bar.pipFilled or 0
    local now = GetTime()
    local animating = false
    local still = type(bar.config.pip) == "table" and bar.config.pip.animate == false
    local charged = AR.ChargedPoints(bar.config)
    for i = 1, total do
        local pip = bar.pips[i]
        local order = bar.pipOrder and bar.pipOrder[i] or i
        -- Runes: a new spec (or a changed rune color setting) rebuilds the
        -- pip in its new color. Before this, runes kept the color of the
        -- spec they were laid out in until the next layout.
        local variant = AP.BlizzardVariant(style, bar.config, i)
        if variant ~= pip.blizzVariant then BuildPip(pip, style, order, variant) end
        local want = (order <= filled) and "FULL" or ((order == filled + 1) and "FILLING" or "EMPTY")
        -- Only resources that come back by themselves have a recharging
        -- look.
        if want == "FILLING" and not style.states.FILLING then want = "EMPTY" end
        -- Animations off: a point is only full or empty, with nothing played.
        if still then
            want = (want == "FULL") and "FULL" or "EMPTY"
            if style.charged and charged and charged[order] then want = want .. "_C" end
            pip.blizzState, pip.blizzStart, pip.blizzAfter = want, now, nil
        end
        -- A charged point (a Rogue's) has its own looks.
        local kind = (style.charged and charged and charged[order]) and "_C" or ""
        if kind ~= "" and style.states[want .. kind] then want = want .. kind end
        local have = pip.blizzState
        local hst = have and style.states[have]
        -- What the pip is on its way to: a timed state's own end.
        local resting = have
        if hst and hst.length > 0 and not hst.follows then
            resting = (have:sub(1, 5) == "SPENT") and (pip.blizzAfter or hst.next or "EMPTY") or (hst.next or have)
        end
        local wantFull, restFull = want:sub(1, 4) == "FULL", resting ~= nil and resting:sub(1, 4) == "FULL"
        if have == nil then
            -- Just laid out: no flourish.
            pip.blizzState, pip.blizzStart = want, now
        elseif resting ~= want then
            if wantFull and not restFull then
                pip.blizzState, pip.blizzStart, pip.blizzAfter = "DONE" .. kind, now, nil
            elseif restFull and not wantFull then
                -- A full point that was spent plays its spending first,
                -- then rests empty or starts recharging.
                local was = (resting:sub(-2) == "_C") and "_C" or ""
                pip.blizzState, pip.blizzStart, pip.blizzAfter = "SPENT" .. was, now, want
            elseif have:sub(1, 5) == "SPENT" then
                pip.blizzAfter = want
            else
                -- The same fill, another look (charged or not; empty or
                -- recharging): it just switches.
                pip.blizzState, pip.blizzStart, pip.blizzAfter = want, now, nil
            end
        end
        -- A timed state that has run out moves on.
        local st = style.states[pip.blizzState]
        local t = now - (pip.blizzStart or now)
        if st.length > 0 and not st.follows and t >= st.length then
            pip.blizzState = (pip.blizzState:sub(1, 5) == "SPENT") and (pip.blizzAfter or st.next or "EMPTY") or (st.next or "EMPTY")
            pip.blizzStart, pip.blizzAfter = now, nil
            st, t = style.states[pip.blizzState], 0
        end
        if st.follows then
            -- The recharge sets the time: its share of the state's length.
            local share = AP.BlizzardProgress(bar.config)
            if share then t = share * st.length else t = math.min(t, st.length * 0.84) end
            animating = true
        elseif st.length > 0 then
            animating = true
        end
        pip.tex:Hide()
        if pip.pulsing then pip.pulsing = nil; pip:SetAlpha(1) end
        DrawPip(pip, style, pip.blizzState, t)
    end
    -- The holder's active look and glow follow the points filled.
    if bar.blizzHolder and style.holder and AP.BlizzardHolderFits(bar.config, style, total) then
        for _, def in ipairs(style.holder.textures) do
            local t = bar.blizzHolder[def.key]
            if t then t:SetShown(filled >= def.at) end
        end
    end
    if animating and not bar.blizzDriver then
        bar.blizzDriver = CreateFrame("Frame", nil, bar.frame)
        bar.blizzDriver:SetScript("OnUpdate", function()
            local s = AP.BlizzardStyleFor(bar.config)
            if s then pcall(AP.BlizzardUpdate, bar, s) else bar.blizzDriver:Hide() end
        end)
    end
    if bar.blizzDriver then bar.blizzDriver:SetShown(animating) end
end
