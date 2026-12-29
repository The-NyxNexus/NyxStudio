-- NyxStudio/Modules/SpecHUD/BloodWell.lua
-- Last updated: December 29, 2026 11:20am Pacific
--
-- "The Blood Well": Blood Death Knight.
--
-- A tank's first question is whether they are about to die, so Health is
-- the biggest thing here: a half round well of blood in the same steel and
-- ember frame as the icons, with Bone Shield lying over it, a bone lost at
-- a time. The icons follow the rim, the small ones in the dips along the
-- shield's top edge: attacks on the left, ways to stay alive on the right.
-- The runes stand on both sides of the shield's point and Runic Power runs
-- beneath them, with a mark where there is enough for Death Strike.
-- (The first version, a full round well, is in the project's _Shelf.)

local ADDON_NAME, NS = ...
local K = NS.HUDKit

local MOLTEN = { from = { 0.42, 0.10, 0.02, 1 }, to = { 1, 0.52, 0.14, 1 }, edge = { 0.52, 0.48, 0.47, 1 } }

K.designs[250] = {
    key = "BLOODWELL", name = "The Blood Well", resources = { HEALTH = true, RUNES = true, RUNIC_POWER = true },
    build = function(h)
        local red = { from = { 0.24, 0, 0.02, 1 }, to = { 0.80, 0.04, 0.07, 1 }, number = { 1, 0.95, 0.9, 1 } }
        local BY = -132
        h:Glass({ name = "Health", resource = "HEALTH", x = 0, y = BY + 42, size = 168, half = true, frame = "EMBER", strata = "LOW",
            liquid = { pick = "PLAIN", thick = "THICK" }, from = red.from, to = red.to, number = red.number, numberSize = 26, numberAt = "START", numberX = -48, percent = true })
        local E = "PaintEmber"
        local function S(name, x, y, size, loud, stacks) h:Spells({ name = name, x = x, y = y, size = size, round = true, ring = E, loud = loud, stacks = stacks }, { name }) end
        h:Shield({ x = 0, y = BY + 54, size = 160, strata = "LOW", level = 60, spell = 195181, count = 10, over = 2, steps = 15, art = "NyxBoneShield" })
        S("Blood Boil", -17, BY + 129, 26, nil, true) S("Dancing Rune Weapon", 17, BY + 129, 26)
        S("Death and Decay", -49, BY + 119, 26) S("Lichborne", 49, BY + 119, 26)
        S("Heart Strike", -84, BY + 96, 38) S("Anti-Magic Shell", 84, BY + 96, 38)
        S("Marrowrend", -112, BY + 57, 42) S("Icebound Fortitude", 112, BY + 57, 42)
        S("Death Strike", -124, BY + 8, 48, true) S("Vampiric Blood", 124, BY + 8, 48)
        local runes = {}
        for i = 1, 6 do runes[i] = { (i - 3.5) * 28 + (i < 4 and -14 or 14), 0 } end
        local RY = BY - 32
        h:Pips({ name = "Runes", resource = "RUNES", set = "PAINT_LOOK_BLOODSKULLRING", x = 0, y = RY, size = 30, spots = runes })
        local W = 196
        h:Bar({ name = "Runic Power", resource = "RUNIC_POWER", x = 0, y = RY - 21, w = W, h = 8, from = MOLTEN.from, to = MOLTEN.to, edge = MOLTEN.edge })
        local share = h:CostShare(Enum.PowerType.RunicPower, { 49998 })
        if share then
            h:Picture({ name = "Enough for Death Strike", file = "Interface\\Buttons\\WHITE8X8", x = (share - 0.5) * W, y = RY - 21, w = 2, h = 12, color = { 1, 0.96, 0.88, 1 }, strata = "HIGH" })
        end
        local PX, PY = 106, BY + 140
        h:Proc({ x = -PX, y = PY, size = 36, round = true, ring = E, glow = { 1, 0.3, 0.2, 1 } }, "Crimson Scourge")
        h:Spells({ name = "Stops / Crowd Control", x = PX + 14, y = PY, size = 22, ring = "EdgeCut", ringColor = { 0.66, 0.62, 0.62, 1 }, combat = true, gap = 5 }, { "Mind Freeze", "Death Grip", "Asphyxiate" })
        h:CastBar({ x = 0, y = RY - 44, w = 250, h = 14 })
    end,
}
