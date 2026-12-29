-- NyxStudio/Modules/SpecHUD/Orrery.lua
-- Last updated: December 29, 2026 12:39am Pacific
--
-- "The Orrery": Arcane Mage.
--
-- Arcane is the mage whose mana matters, so mana is the planet: a glass
-- globe with a galaxy in it. The four Arcane Charges ride its outer orbit.
-- What spends the charges is on the left, what begins the burst on the
-- right, and Clearcasting is a moon close to eye level.

local ADDON_NAME, NS = ...
local K = NS.HUDKit
local GY = -124

K.designs[62] = {
    key = "ORRERY", name = "The Orrery", resources = { MANA = true, ARCANE_CHARGES = true },
    build = function(h)
        -- The game's thin circle, drawn wide and short so it lies tilted: the
        -- far half behind the planet, the near half in front of it.
        for _, o in ipairs({ { "outer", 300, 70, { 0.66, 0.70, 1, 1 } }, { "inner", 196, 44, { 0.80, 0.58, 1, 1 } } }) do
            h:Picture({ name = "Orbit, behind, " .. o[1], file = 4696796, crop = { 64 / 512, 450 / 512, 60 / 512, 255 / 512 }, x = 0, y = GY + o[3] / 4, w = o[2], h = o[3] / 2, color = o[4], add = true, breathe = { 0.6, 1, 6 } })
        end
        h:Glass({ name = "Mana", resource = "MANA", x = 0, y = GY, size = 100, liquid = { pick = "GALAXY" }, number = { 1, 0.94, 1, 1 }, numberSize = 46, percent = true })
        for _, o in ipairs({ { "outer", 300, 70, { 0.66, 0.70, 1, 1 } }, { "inner", 196, 44, { 0.80, 0.58, 1, 1 } } }) do
            h:Picture({ name = "Orbit, in front, " .. o[1], file = 4696796, crop = { 64 / 512, 450 / 512, 255 / 512, 450 / 512 }, x = 0, y = GY - o[3] / 4, w = o[2], h = o[3] / 2, color = o[4], add = true, strata = "HIGH", breathe = { 0.7, 1, 6 } })
        end
        h:Pips({ name = "Arcane Charges", resource = "ARCANE_CHARGES", set = "PAINT_MAGE_CRYSTAL", x = 0, y = GY, size = 44,
            spots = { { -141, -10, 0.85 }, { -88, -34, 1 }, { 88, -34, 1 }, { 141, -10, 0.85 } } })

        local star = "PaintStarryNight"
        h:Spells({ name = "Arcane Barrage", x = -86, y = -86, size = 44, round = true, ring = star }, { 44425 })
        h:Spells({ name = "Arcane Orb", x = -138, y = -88, size = 32, round = true, ring = star, stacks = true }, { 153626 })
        h:Spells({ name = "Touch of the Magi", x = 86, y = -86, size = 44, round = true, ring = star, loud = true }, { 321507 })
        h:Spells({ name = "Arcane Surge", x = 138, y = -88, size = 32, round = true, ring = star, loud = true }, { 365350 })

        h:Proc({ x = -26, y = -45, size = 50, round = true, ring = star, glow = { 0.85, 0.5, 1, 1 }, stacks = true }, "Clearcasting")
        h:Proc({ x = 32, y = -45, size = 40, round = true, ring = star, stacks = true }, "Arcane Salvo")

        local quiet = { 0.63, 0.5, 0.86, 1 }
        h:Spells({ name = "Stay alive", x = -112, y = -44, size = 22, ring = "EdgeCut", ringColor = quiet, combat = true, gap = 5 }, { "Ice Block", "Prismatic Barrier", "Alter Time", "Blink" })
        h:Spells({ name = "Stops / Crowd Control", x = 112, y = -44, size = 22, ring = "EdgeCut", ringColor = quiet, combat = true, gap = 5 }, { "Counterspell", "Frost Nova", "Remove Curse" })
        h:CastBar({ x = 0, y = -193, w = 250, h = 14 })
    end,
}
