-- NyxStudio/Modules/SpecHUD/Moonbowl.lua
-- Last updated: December 29, 2026 12:39am Pacific
--
-- "The Moonbowl": Balance Druid.
--
-- Astral Power is a moon filling with light, its phases around it, with a
-- mark where Starsurge can be paid. Across from it stands the sun, with the
-- Eclipse button in its dark middle (the button itself turns solar or
-- lunar). What is spent lies on the path of stars between them.

local ADDON_NAME, NS = ...
local K = NS.HUDKit
local X, Y, GS = 92, -72, 92

-- The ring of phases, from eight small copies of the game's Nighthold moon
-- (1568902). Each is a dark moon with the lit part over it, cut out by a
-- circle. New moon at the bottom, full at the top.
local function Phases()
    local list, moon, S = {}, { 35 / 512, 485 / 512, 25 / 512, 475 / 512 }, 20
    local function Moon(x, y, light, z, extra)
        local p = { file = 1568902, crop = moon, x = x, y = y, w = S, h = S, color = light, z = z }
        for k, v in pairs(extra or {}) do p[k] = v end
        list[#list + 1] = p
    end
    local dark, lit = { 0.22, 0.23, 0.32, 1 }, { 1, 1, 1, 1 }
    for i = 0, 7 do
        local a = i * math.pi / 4
        local x, y = 58 * math.sin(a), 58 * math.cos(a)
        local side = i <= 4 and -1 or 1 -- the lit side faces the full moon
        if i == 0 then
            Moon(x, y, lit, 0) Moon(x, y, lit, 1, { add = true })
        elseif i == 4 then
            Moon(x, y, dark, 0)
        elseif i == 2 or i == 6 then
            local half = side < 0 and { moon[1], 260 / 512, moon[3], moon[4] } or { 260 / 512, moon[2], moon[3], moon[4] }
            local at = { crop = half, w = S / 2, x = x + side * S / 4 }
            Moon(x, y, dark, 0) Moon(x, y, lit, 1, at)
            at.add = true
            Moon(x, y, lit, 2, at)
        elseif i == 1 or i == 7 then
            local cut = { x + side * S * 0.22, y, S }
            Moon(x, y, dark, 0) Moon(x, y, lit, 1, { mask = cut }) Moon(x, y, lit, 2, { mask = cut, add = true })
        else
            Moon(x, y, lit, 0) Moon(x, y, lit, 1, { add = true }) Moon(x, y, dark, 2, { mask = { x - side * S * 0.24, y, S } })
        end
    end
    return list
end

K.designs[102] = {
    key = "MOONBOWL", name = "The Moonbowl", resources = { LUNAR_POWER = true },
    build = function(h)
        h:Picture({ name = "Path of stars", file = 1775785, crop = { 72 / 512, 372 / 512, 64 / 512, 152 / 512 }, x = 0, y = -150, w = 240, h = 70, add = true, breathe = { 0.18, 0.38, 5 } })
        h:Picture({ name = "The sun's ring", file = 1695105, x = -X, y = Y, w = 160, h = 160 })
        -- The game's own Eclipse sun, at its real size (128).
        h:Picture({ name = "The sun", file = 979912, x = -X, y = Y, w = 92, h = 92, level = 2 })
        local bowl = h:Glass({ name = "Astral Power", resource = "LUNAR_POWER", x = X, y = Y, size = GS, from = { 0.16, 0.26, 1, 1 }, to = { 0.62, 0.84, 1, 1 },
            liquid = { pick = "PLAIN", frame = false, mix = "SPARKLE", mixAmount = 70, glitter = "FINE", glitterAmount = 45 }, number = { 1, 1, 1, 1 }, numberSize = 46 })
        h:Cluster({ on = bowl, strata = "LOW", list = Phases() })
        -- Only adds a little light, so the liquid keeps its color.
        h:Picture({ name = "The moon's face", file = 1568902, crop = { 35 / 512, 485 / 512, 25 / 512, 475 / 512 }, x = X, y = Y, w = 95, h = 95, alpha = 0.30, add = true, strata = "MEDIUM", level = 20 })
        local share = h:CostShare(Enum.PowerType.LunarPower, { 78674 })
        if share then
            local r, dy = GS / 2, (share - 0.5) * GS
            local half = math.sqrt(math.max(0, r * r - dy * dy))
            for side = -1, 1, 2 do
                h:Picture({ name = side < 0 and "Enough for Starsurge, left" or "Enough for Starsurge, right", file = "Interface\\Buttons\\WHITE8X8", x = X + side * (half - 5), y = Y + dy, w = 9, h = 3,
                    color = { 1, 0.86, 0.45, 1 }, strata = "HIGH" })
            end
        end

        local star = "PaintStarryNight"
        h:Spells({ name = "Eclipse", x = -X, y = Y, size = 42, round = true, ring = "PaintGold", loud = true, stacks = true }, { 1233346 })
        h:Spells({ name = "Starsurge", x = 0, y = -118, size = 50, round = true, ring = star, loud = true }, { 78674 })
        h:Spells({ name = "Starfall", x = -62, y = -161, size = 40, round = true, ring = star }, { 191034 })
        h:Spells({ name = "Fury of Elune", x = 62, y = -161, size = 40, round = true, ring = star, stacks = true }, { "Fury of Elune / New Moon / Force of Nature / Wild Mushroom" })
        h:Spells({ name = "Celestial Alignment", x = -113, y = -163, size = 36, round = true, ring = "PaintGold", loud = true }, { "Incarnation: Chosen of Elune / Celestial Alignment" })
        h:Spells({ name = "Convoke", x = 113, y = -163, size = 36, round = true, ring = star, loud = true }, { "Convoke the Spirits / Warrior of Elune" })

        -- Only the Eclipse you're in lights up, with its time above it.
        h:Timed({ spell = 48517, x = -17, y = -167, size = 26, ring = "Gold", lit = { file = 979912, x = -X, y = Y, w = 92, h = 92, color = { 1, 0.86, 0.55, 0.9 } } })
        h:Timed({ spell = 48518, x = 17, y = -167, size = 26, ring = "Moon", lit = { file = 2037596, x = X, y = Y, w = 150, h = 150, color = { 0.72, 0.84, 1, 1 } } })
        h:Proc({ x = -28, y = -32, size = 44, round = true, ring = star, glow = { 0.6, 1, 0.85, 1 } }, "Starweaver / Nature's Grace / Starlord")
        h:Proc({ x = 28, y = -32, size = 44, round = true, ring = star, glow = { 0.6, 1, 0.85, 1 } }, "Touch the Cosmos / Umbral Embrace")

        local quiet = { 0.55, 0.60, 0.84, 1 }
        h:Spells({ name = "Stay alive", x = -97, y = -11, size = 22, ring = "EdgeCut", ringColor = quiet, combat = true, gap = 5 }, { "Barkskin", "Frenzied Regeneration", "Dash" })
        h:Spells({ name = "Stops / Crowd Control", x = 97, y = -11, size = 22, ring = "EdgeCut", ringColor = quiet, combat = true, gap = 5 }, { "Solar Beam", "Typhoon", "Soothe" })
        h:CastBar({ x = 0, y = -199, w = 260, h = 14 })
    end,
}
