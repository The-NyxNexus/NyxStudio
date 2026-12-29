-- NyxStudio/Modules/SpecHUD/GoldenWings.lua
-- Last updated: December 29, 2026 12:39am Pacific
--
-- "On Golden Wings": Holy Priest. The pictures are the
-- game's own: Guardian Spirit's wing and a gold frame.
--
-- Mana is a bar of golden light between two wings. The Holy Words hang
-- beneath it like bells. The big rescues are off to the right, to
-- check and not to watch.

local ADDON_NAME, NS = ...
local K = NS.HUDKit
local BY = -62

local FRAME = "Interface\\UNITPOWERBARALT\\MetalGold_Horizontal_Frame"
local function Wings()
    local list = {}
    for side = -1, 1, 2 do
        list[#list + 1] = { file = 1032627, x = side * 130, y = 46, w = 144, h = 72, flip = side < 0, turn = side * 38 }
    end
    return list
end
-- The frame's ends stay close to their real size (256 x 64); the plain middle is
-- drawn twice, mirrored, to reach across the bar.
local function Frame()
    local list = {}
    for side = -1, 1, 2 do
        list[#list + 1] = { file = FRAME, x = side * 36.5, y = 0, w = 73, h = 70, crop = { 96 / 256, 160 / 256, 0, 1 }, flip = side > 0, z = 0 }
    end
    list[#list + 1] = { file = FRAME, x = -117, y = 0, w = 88, h = 70, crop = { 0, 80 / 256, 0, 1 }, z = 1 }
    list[#list + 1] = { file = FRAME, x = 117, y = 0, w = 88, h = 70, crop = { 176 / 256, 1, 0, 1 }, z = 1 }
    return list
end

K.designs[257] = {
    key = "GOLDENWINGS", name = "On Golden Wings", resources = { MANA = true },
    build = function(h)
        local mana = h:Bar({ name = "Mana", resource = "MANA", x = 0, y = BY, w = 230, h = 22, from = { 1, 0.60, 0.10, 1 }, to = { 1, 0.90, 0.42, 1 },
            liquid = { pick = "PLAIN", texture = "SMOOTH", glow = "STRONG", glitter = "FINE", glitterAmount = 35, mix = "SPARKLE", mixAmount = 45 }, number = { 1, 1, 1, 1 }, numberSize = 32, percent = true })
        h:Cluster({ on = mana, strata = "BACKGROUND", list = Wings(), breathe = { 0.82, 1, 4.5 } })
        h:Cluster({ on = mana, strata = "MEDIUM", level = 20, list = Frame() })

        local gold = "PaintGold"
        h:Spells({ name = "Serenity", x = -50, y = -116, size = 40, round = true, ring = gold, loud = true, stacks = true }, { 2050 })
        h:Spells({ name = "Sanctify", x = 50, y = -116, size = 40, round = true, ring = gold, loud = true, stacks = true }, { 34861 })
        h:Spells({ name = "Prayer of Mending", x = 0, y = -119, size = 32, round = true, ring = gold }, { 33076 })
        h:Spells({ name = "Halo", x = -100, y = -113, size = 34, round = true, ring = gold }, { "Halo / Divine Star" })
        h:Spells({ name = "Apotheosis", x = 100, y = -113, size = 34, round = true, ring = gold, loud = true }, { 200183 })

        h:Proc({ x = -30, y = -20, size = 44, round = true, ring = gold, glow = { 1, 0.95, 0.65, 1 }, stacks = true }, "Surge of Light / Divinity")
        h:Proc({ x = 30, y = -20, size = 44, round = true, ring = gold, glow = { 1, 0.85, 0.45, 1 }, stacks = true }, "Lightweaver / Empyreal Blaze")

        h:Spells({ name = "The big rescues", x = 0, y = -160, size = 30, round = true, ring = gold, gap = 9 }, { 47788, 64843, 10060 })
        local quiet = { 0.80, 0.68, 0.42, 1 }
        h:Spells({ name = "Stay alive", x = -101, y = -160, size = 22, ring = "EdgeDouble", ringColor = quiet, combat = true, gap = 5 }, { "Desperate Prayer", "Fade", "Angelic Feather" })
        h:Spells({ name = "Help and hinder", x = 141, y = -160, size = 22, ring = "EdgeDouble", ringColor = quiet, combat = true, gap = 5 }, { "Purify", "Leap of Faith" })
        h:Spells({ name = "Stops / Crowd Control", x = 87, y = -160, size = 22, ring = "EdgeDouble", ringColor = quiet, combat = true, gap = 5 }, { "Holy Word: Chastise", "Psychic Scream" })
        h:CastBar({ x = 0, y = -199, w = 300, h = 14 })
    end,
}
