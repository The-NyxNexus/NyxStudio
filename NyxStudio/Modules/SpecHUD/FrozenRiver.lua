-- NyxStudio/Modules/SpecHUD/FrozenRiver.lua
-- Last updated: December 29, 2026 12:39am Pacific
--
-- "The Frozen River": Frost Death Knight.
--
-- Runic Power is a cold river across the screen, and the six runes stand on
-- it. Killing Machine and Rime light up at eye level, because they decide
-- the very next button. Attacks are under the ice. No other art: the river
-- is the picture.

local ADDON_NAME, NS = ...
local K = NS.HUDKit
local RY = -80

K.designs[251] = {
    key = "FROZENRIVER", name = "The Frozen River", resources = { RUNES = true, RUNIC_POWER = true },
    build = function(h)
        h:Bar({ name = "Runic Power", resource = "RUNIC_POWER", x = 0, y = RY - 37, w = 264, h = 22, from = { 0.04, 0.22, 0.52, 1 }, to = { 0.36, 0.80, 1, 1 }, edge = { 0.55, 0.74, 0.90, 1 },
            liquid = { pick = "PLAIN", thick = "THICK", glitter = "FINE", glitterAmount = 30 }, number = { 0.94, 0.98, 1, 1 }, numberSize = 32 })
        local share = h:CostShare(Enum.PowerType.RunicPower, { 49143 })
        if share then
            h:Picture({ name = "Enough for Frost Strike", file = "Interface\\Buttons\\WHITE8X8", x = (share - 0.5) * 264, y = RY - 37, w = 2, h = 26, color = { 1, 0.86, 0.45, 1 }, strata = "HIGH" })
        end
        h:Pips({ name = "Runes", resource = "RUNES", set = "PAINT_LOOK_FROSTSKULLRING", x = 0, y = RY + 34 - 37, size = 48,
            spots = { { -110, 0 }, { -66, 0 }, { -22, 0 }, { 22, 0 }, { 66, 0 }, { 110, 0 } } })

        local ring = "PaintFrost"
        h:Proc({ x = -31, y = -31, size = 48, round = true, ring = ring, glow = K.AMBER, stacks = true }, "Killing Machine")
        h:Proc({ x = 31, y = -31, size = 48, round = true, ring = ring, glow = { 0.45, 0.80, 1, 1 } }, "Rime")

        h:Spells({ name = "Pillar of Frost", x = 0, y = -158, size = 46, round = true, ring = ring, loud = true }, { 51271 })
        h:Spells({ name = "Obliterate", x = -54, y = -156, size = 40, round = true, ring = ring }, { 49020 })
        h:Spells({ name = "Remorseless Winter", x = 54, y = -156, size = 40, round = true, ring = ring }, { "Remorseless Winter" })
        h:Spells({ name = "Frostwyrm's Fury", x = -102, y = -152, size = 34, round = true, ring = ring }, { "Frostwyrm's Fury / Breath of Sindragosa" })
        h:Spells({ name = "Empower Rune Weapon", x = 102, y = -152, size = 34, round = true, ring = ring }, { "Reaper's Mark / Empower Rune Weapon" })

        local quiet = { 0.43, 0.63, 0.80, 1 }
        h:Spells({ name = "Stay alive", x = -102, y = -18, size = 22, ring = "EdgeCut", ringColor = quiet, combat = true, gap = 5 }, { "Anti-Magic Shell", "Icebound Fortitude", "Lichborne" })
        h:Spells({ name = "Stops / Crowd Control", x = 102, y = -18, size = 22, ring = "EdgeCut", ringColor = quiet, combat = true, gap = 5 }, { "Mind Freeze", "Death Grip", "Asphyxiate" })
        h:CastBar({ x = 0, y = -206, w = 231, h = 14 })
    end,
}
