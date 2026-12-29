-- NyxStudio/Modules/SpecHUD/TidePool.lua
-- Last updated: December 29, 2026 12:39am Pacific
--
-- "The Tide Pool": Restoration Shaman.
--
-- Mana is the water in a pool with stones and coral at its ends. Your totems stand
-- along its far shore, each with its time left, between the ones you plant
-- often (left) and the ones you save (right). Riptide and the heals you
-- choose between are on the near shore.

local ADDON_NAME, NS = ...
local K = NS.HUDKit
local PY = -117

-- A few stones at each end, so the water stays clear: the game's gray rocks (2530514, four on one sheet) and its
-- teal coral (1586224): x, y, width, height, which rock, mirrored, how light.
local ROCKS = {
    { -170, -14, 23, 14, 3, false, 1.00 }, { -159, -17, 16, 19, 1, true, 0.88 }, { 159, -15, 26, 16, 3, false, 1.00 }, { -169, 15, 18, 11, 3, false, 1.00 },
    { -178, -6, 30, 18, 3, false, 1.00 }, { -181, 7, 23, 14, 3, false, 0.88 }, { -192, -13, 23, 16, 4, false, 0.88 }, { 178, -6, 30, 18, 3, false, 0.88 },
    { 181, 7, 23, 14, 3, true, 0.88 }, { 192, -13, 23, 16, 4, true, 0.94 },
}
local SHAPES = { { 50, 215, 20, 240 }, { 325, 475, 30, 240 }, { 40, 235, 335, 470 }, { 305, 480, 330, 470 } }
local function Shore()
    local list = {}
    for side = -1, 1, 2 do
        list[#list + 1] = { file = 1586224, crop = { 129 / 256, 1, 140 / 256, 1 }, x = side * 144, y = 14, w = 50, h = 45, flip = side > 0, z = -2 }
    end
    for i, r in ipairs(ROCKS) do
        local c = SHAPES[r[5]]
        list[#list + 1] = { file = 2530514, crop = { c[1] / 512, c[2] / 512, c[3] / 512, c[4] / 512 }, x = r[1] - (r[1] < 0 and -45 or 45), y = r[2], w = r[3], h = r[4], flip = r[6], color = { r[7] * 0.92, r[7] * 0.97, r[7] }, z = i % 7 }
    end
    return list
end

K.designs[264] = {
    key = "TIDEPOOL", name = "The Tide Pool", resources = { MANA = true },
    build = function(h)
        local pool = h:Bar({ name = "Mana", resource = "MANA", x = 0, y = PY, w = 240, h = 24, from = { 0.02, 0.36, 0.62, 1 }, to = { 0.26, 0.95, 0.95, 1 },
            liquid = { pick = "PLAIN", foam = true, mix = "BUBBLE", mixAmount = 45 }, number = { 0.93, 1, 1, 1 }, numberSize = 34, percent = true })
        h:Cluster({ on = pool, strata = "MEDIUM", level = 20, list = Shore() })
        h:Standing({ x = 0, y = PY + 42, ring = "Storm", empty = "Relic-Water-Slot", spots = { { -76, 0, 32 }, { -38, 0, 32 }, { 0, 0, 32 }, { 38, 0, 32 }, { 76, 0, 32 } } })

        local ring = "PaintStorm"
        h:Spells({ name = "Healing Stream Totem", x = -116, y = PY + 42, size = 34, round = true, ring = ring, stacks = true }, { "Healing Stream Totem" })
        h:Spells({ name = "Surging Totem", x = -156, y = PY + 36, size = 30, round = true, ring = ring }, { "Surging Totem" })
        h:Spells({ name = "Spirit Link Totem", x = 116, y = PY + 42, size = 34, round = true, ring = ring }, { "Spirit Link Totem" })
        h:Spells({ name = "Healing Tide Totem", x = 156, y = PY + 36, size = 30, round = true, ring = ring }, { "Healing Tide Totem" })

        h:Spells({ name = "Riptide", x = 0, y = PY - 40, size = 42, round = true, ring = ring, stacks = true }, { 61295 })
        h:Spells({ name = "Near shore, left", x = -72, y = PY - 40, size = 32, round = true, ring = "EdgeRound", ringColor = { 0.36, 0.72, 0.78, 1 }, gap = 10 }, { "Healing Rain", "Ancestral Swiftness" })
        h:Spells({ name = "Near shore, right", x = 72, y = PY - 40, size = 32, round = true, ring = "EdgeRound", ringColor = { 0.36, 0.72, 0.78, 1 }, gap = 10 }, { "Unleash Life", "Purify Spirit" })

        h:Proc({ x = -27, y = -32, size = 42, round = true, ring = ring, stacks = true }, "Tidal Waves")
        h:Proc({ x = 27, y = -32, size = 42, round = true, ring = "PaintEmber", glow = { 1, 0.5, 0.2, 1 } }, "Lava Surge")

        local quiet = { 0.42, 0.66, 0.72, 1 }
        h:Spells({ name = "Stay alive", x = -95, y = -20, size = 22, ring = "EdgeCut", ringColor = quiet, combat = true, gap = 5 }, { "Astral Shift", "Spiritwalker's Grace", "Gust of Wind" })
        h:Spells({ name = "Stops / Crowd Control", x = 95, y = -20, size = 22, ring = "EdgeCut", ringColor = quiet, combat = true, gap = 5 }, { "Wind Shear", "Capacitor Totem", "Purge" })
        h:CastBar({ x = 0, y = -202, w = 300, h = 14 })
    end,
}
