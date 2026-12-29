-- NyxStudio/Modules/SpecHUD/Hammer.lua
-- Last updated: December 29, 2026 12:39am Pacific
--
-- "The Hammer": Retribution Paladin.
--
-- Holy Power is the head of a hammer: five sockets that catch fire one by
-- one. Avenging Wrath is the jewel at the end of its grip. What fills the
-- head is on the left of the grip, what it is swung for on the right.

local ADDON_NAME, NS = ...
local K = NS.HUDKit
local HY = -87

-- The hammer is put together from the game's own Retribution hammer, the
-- sheet its 3D model is wrapped in (1114588, 256 x 128), with the artifact
-- perk ring (1595550) as the sockets. Places are from the head's middle.
local function Head()
    local list = {}
    local function Cut(l, r, t, b, p) p.file, p.crop = 1114588, { l / 256, r / 256, t / 128, b / 128 }; list[#list + 1] = p end
    Cut(100, 157, 88, 119, { x = 0, y = -54, w = 28, h = 52, quarter = true, z = -4 })
    Cut(236, 252, 66, 126, { x = 0, y = -37, w = 50, h = 14, quarter = true, z = -3 })
    for side = -1, 1, 2 do
        local f = side > 0
        Cut(74, 98, 22, 62, { x = side * 62, y = 0, w = 124, h = 50, flip = f, z = -2 })
        Cut(74, 192, 1, 20, { x = side * 62, y = 25, w = 124, h = 19, flip = f, z = -1 })
        Cut(74, 192, 1, 20, { x = side * 62, y = -25, w = 124, h = 19, flip = f, z = -1 })
        Cut(2, 71, 1, 63, { x = side * 150, y = 0, w = 58, h = 72, flip = f, z = 0 })
    end
    for i = 1, 5 do list[#list + 1] = { file = 1595550, x = (i - 3) * 49, y = 0, w = 56, h = 56, z = 1 } end
    return list
end

K.designs[70] = {
    key = "HAMMER", name = "The Hammer", resources = { HOLY_POWER = true },
    build = function(h)
        local spots = {}
        for i = 1, 5 do spots[i] = { (i - 3) * 49, 0 } end
        local head = h:Pips({ name = "Holy Power", resource = "HOLY_POWER", set = "PAINT_PALADIN_SUNBURST", x = 0, y = HY, size = 44, spots = spots })
        h:Cluster({ on = head, strata = "LOW", list = Head() })

        local gold = "PaintGold"
        h:Spells({ name = "Avenging Wrath", x = 0, y = -155, size = 34, round = true, ring = gold }, { "Avenging Wrath" })
        h:Spells({ name = "Wake of Ashes", x = -50, y = -147, size = 38, round = true, ring = gold, loud = true }, { "Wake of Ashes" })
        h:Spells({ name = "Blade of Justice", x = -98, y = -143, size = 34, round = true, ring = gold, stacks = true }, { "Blade of Justice" })
        h:Spells({ name = "Judgment", x = -142, y = -139, size = 32, round = true, ring = gold }, { "Judgment" })
        h:Spells({ name = "Templar's Verdict", x = 50, y = -147, size = 38, round = true, ring = gold, loud = true }, { "Final Verdict / Templar's Verdict" })
        h:Spells({ name = "Divine Toll", x = 98, y = -143, size = 34, round = true, ring = gold }, { "Divine Toll" })
        h:Spells({ name = "Execution", x = 142, y = -139, size = 32, round = true, ring = gold }, { "Execution Sentence / Hammer of Wrath" })

        h:Proc({ x = -30, y = -40, size = 44, round = true, ring = gold, glow = { 1, 0.8, 0.35, 1 } }, "Art of War")
        h:Proc({ x = 30, y = -40, size = 44, round = true, ring = gold, glow = { 1, 0.8, 0.35, 1 } }, "Empyrean Power")

        local quiet = { 0.84, 0.67, 0.35, 1 }
        h:Spells({ name = "Stay alive", x = -101, y = -28, size = 22, ring = "EdgeDouble", ringColor = quiet, combat = true, gap = 5 }, { "Divine Shield", "Divine Protection / Shield of Vengeance", "Lay on Hands" })
        h:Spells({ name = "Stops / Crowd Control", x = 101, y = -28, size = 22, ring = "EdgeDouble", ringColor = quiet, combat = true, gap = 5 }, { "Rebuke", "Hammer of Justice", "Blinding Light" })
        h:CastBar({ x = 0, y = -196, w = 300, h = 14 })
    end,
}
