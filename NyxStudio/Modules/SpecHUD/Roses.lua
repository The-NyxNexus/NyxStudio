-- NyxStudio/Modules/SpecHUD/Roses.lua
-- Last updated: December 29, 2026 12:39am Pacific
--
-- "Moonlight and Roses": Subtlety Rogue.
--
-- The quietest one. Your combo points are roses opening along a stem of
-- thorns (the Rogue artifact line), under a crescent moon. The middle is empty, because Subtlety is
-- about watching the target's back. The rose is the archived Midnight Rose
-- pip art, brought back for this HUD only.

local ADDON_NAME, NS = ...
local K = NS.HUDKit

NS:Module("resources").AddUnlistedSet("HUD_MIDNIGHTROSE", "Midnight Rose", "Oil_MidnightRose")

-- n roses along the stem, a little up and down like the stem itself.
local SWAY = { 5, -5, 4, -4, 6, -4, 4 }
local function Along(n)
    local out, step = {}, n > 6 and 41 or 47
    for i = 1, n do out[i] = { (i - (n + 1) / 2) * step, SWAY[i] } end
    return out
end

K.designs[261] = {
    key = "ROSES", name = "Moonlight and Roses", resources = { COMBO_POINTS = true, ENERGY = true },
    build = function(h)
        h:Picture({ name = "The moon", file = 7353487, x = -6, y = -66, w = 172, h = 172, grey = true, color = { 0.80, 0.70, 1, 1 }, alpha = 0.92, breathe = { 0.78, 1, 9 } })
        h:Picture({ name = "The stem", atlas = "Artifacts-Rogue-Header", x = 0, y = -94, w = 380, h = 42, grey = true, color = { 0.74, 0.52, 1, 1 }, strata = "LOW" })
        h:Pips({ name = "Combo Points", resource = "COMBO_POINTS", set = "HUD_MIDNIGHTROSE", x = 0, y = -88, size = 46, layouts = { Along(5), Along(6), Along(7) } })
        h:Bar({ name = "Energy", resource = "ENERGY", x = 0, y = -121, w = 210, h = 8, from = { 0.30, 0.14, 0.52, 1 }, to = { 0.80, 0.55, 1, 1 }, edge = { 0.42, 0.4, 0.6, 1 } })

        local moon = "PaintMoon"
        h:Spells({ name = "Shadow Dance", x = 0, y = -149, size = 36, round = true, ring = moon, stacks = true }, { 185313 })
        h:Spells({ name = "Secret Technique", x = -50, y = -147, size = 32, round = true, ring = moon, loud = true }, { "Secret Technique" })
        h:Spells({ name = "Eviscerate", x = 50, y = -147, size = 32, round = true, ring = moon, loud = true }, { "Eviscerate" })
        h:Spells({ name = "Shadow Blades", x = 94, y = -144, size = 28, round = true, ring = moon }, { 121471 })
        h:Spells({ name = "Goremaw's Bite", x = -94, y = -144, size = 28, round = true, ring = moon }, { "Goremaw's Bite / Vanish" })

        h:Proc({ x = 0, y = -44, size = 42, round = true, ring = "PaintStarryNight", stacks = true }, "Shadow Techniques")

        local quiet = { 0.44, 0.46, 0.7, 1 }
        h:Spells({ name = "Stay alive", x = -68, y = -46, size = 22, round = true, ring = "EdgeLine", ringColor = quiet, combat = true, gap = 5 }, { "Cloak of Shadows", "Evasion", "Crimson Vial" })
        h:Spells({ name = "Stops / Crowd Control", x = 68, y = -46, size = 22, round = true, ring = "EdgeLine", ringColor = quiet, combat = true, gap = 5 }, { "Kick", "Kidney Shot", "Blind" })
        h:CastBar({ x = 0, y = -190, w = 230, h = 14 })
    end,
}
