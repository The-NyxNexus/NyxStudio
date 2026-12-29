-- NyxStudio/Modules/SpecHUD/Dance.lua
-- Last updated: December 29, 2026 11:10am Pacific
--
-- "The Dance": Windwalker Monk.
--
-- This spec never stops circling, so Chi curves under you like a sash of jade,
-- close together so you can count it at a glance. The Monk artifact line, a
-- fighting staff, lies between Chi and Energy, with the strikes beneath. The free kicks light up at eye level.

local ADDON_NAME, NS = ...
local K = NS.HUDKit

-- n points side by side, dipping a little in the middle.
local function Row(n)
    local out = {}
    for k = 1, n do
        local d = k - (n + 1) / 2
        out[k] = { d * 40, d * d * 1.6 }
    end
    return out
end

K.designs[269] = {
    key = "DANCE", name = "The Dance", resources = { CHI = true, ENERGY = true },
    build = function(h)
        h:Pips({ name = "Chi", resource = "CHI", set = "MONK_JADEORB", x = 0, y = -83, size = 44, layouts = { Row(4), Row(5), Row(6) } })
        h:Picture({ name = "The staff", atlas = "Artifacts-Monk-Header", x = 0, y = -108, w = 350, h = 56, add = true, strata = "LOW" })
        h:Bar({ name = "Energy", resource = "ENERGY", x = 0, y = -119, w = 230, h = 11, from = { 0.02, 0.36, 0.30, 1 }, to = { 0.36, 0.95, 0.72, 1 }, edge = { 0.34, 0.52, 0.42, 1 } })

        local ring = "PaintGold"
        h:Spells({ name = "Fists of Fury", x = 0, y = -154, size = 42, round = true, ring = ring, loud = true }, { "Fists of Fury" })
        h:Spells({ name = "Rising Sun Kick", x = -56, y = -153, size = 38, round = true, ring = ring }, { "Rising Sun Kick" })
        h:Spells({ name = "Strike of the Windlord", x = 56, y = -153, size = 38, round = true, ring = ring }, { "Strike of the Windlord / Slicing Winds" })
        h:Spells({ name = "Whirling Dragon Punch", x = -105, y = -150, size = 32, round = true, ring = ring }, { "Whirling Dragon Punch" })
        h:Spells({ name = "Zenith", x = 105, y = -150, size = 32, round = true, ring = ring }, { "Zenith" })

        h:Proc({ x = -28, y = -34, size = 44, round = true, ring = "PaintVines", glow = K.AMBER }, 116768)
        h:Proc({ x = 28, y = -34, size = 44, round = true, ring = "PaintVines", glow = { 0.45, 1, 0.75, 1 } }, "Dance of Chi-Ji")

        local quiet = { 0.66, 0.60, 0.40, 1 }
        h:Spells({ name = "Stay alive", x = -97, y = -22, size = 22, ring = "EdgeDouble", ringColor = quiet, combat = true, gap = 5 }, { "Touch of Karma", "Fortifying Brew", "Tiger's Lust" })
        h:Spells({ name = "Stops / Crowd Control", x = 97, y = -22, size = 22, ring = "EdgeDouble", ringColor = quiet, combat = true, gap = 5 }, { "Spear Hand Strike", "Leg Sweep", "Paralysis" })
        h:CastBar({ x = 0, y = -202, w = 237, h = 14 })
    end,
}
