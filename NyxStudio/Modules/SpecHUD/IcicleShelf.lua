-- NyxStudio/Modules/SpecHUD/IcicleShelf.lua
-- Last updated: December 29, 2026 12:39am Pacific
--
-- "The Icicle Shelf": Frost Mage.
--
-- Everything hangs from one frozen ledge, and the ledge is your cast bar.
-- Icicles hang under it one by one, then the spells they feed. Brain Freeze
-- and Fingers of Frost sit at your temples. Icicles only come with the
-- Glacial Spike talent: five of them make the Spike.

local ADDON_NAME, NS = ...
local K = NS.HUDKit

K.designs[64] = {
    key = "ICICLESHELF", name = "The Icicle Shelf", resources = {},
    build = function(h)
        h:CastBar({ x = 0, y = -94, w = 196, h = 20, iconSize = 26, bare = true })
        -- The game's ice frame, a little over its real size (256 x 64).
        h:Picture({ name = "The ledge", file = "Interface\\UNITPOWERBARALT\\Ice_Horizontal_Frame", x = 0, y = -94, w = 272, h = 68, strata = "MEDIUM", level = 20 })
        local spots = {}
        for i = 1, 5 do spots[i] = { (i - 3) * 34, 0, nil, nil, "Painted_FrostShard" } end
        h:Stacks({ x = 0, y = -137, spell = 205473, count = 5, size = 34, spots = spots })

        local ring = "PaintFrost"
        h:Proc({ x = -28, y = -54, size = 44, round = true, ring = ring, glow = K.AMBER }, "Brain Freeze")
        h:Proc({ x = 28, y = -54, size = 44, round = true, ring = ring, glow = { 0.5, 0.85, 1, 1 }, stacks = true }, "Fingers of Frost")

        h:Spells({ name = "Ice Lance", x = -24, y = -175, size = 36, round = true, ring = ring }, { 30455 })
        h:Spells({ name = "Flurry", x = 24, y = -175, size = 36, round = true, ring = ring, stacks = true }, { 44614 })
        h:Spells({ name = "Frozen Orb", x = -72, y = -175, size = 36, round = true, ring = ring, loud = true }, { 84714 })
        h:Spells({ name = "Ray of Frost", x = 72, y = -175, size = 36, round = true, ring = ring, loud = true }, { 205021 })

        local quiet = { 0.45, 0.65, 0.82, 1 }
        h:Spells({ name = "Stay alive", x = -111, y = -42, size = 22, ring = "EdgeCut", ringColor = quiet, combat = true, gap = 5 }, { "Ice Block", "Ice Barrier", "Alter Time", "Blink" })
        h:Spells({ name = "Stops / Crowd Control", x = 111, y = -42, size = 22, ring = "EdgeCut", ringColor = quiet, combat = true, gap = 5 }, { "Counterspell", "Frost Nova", "Cone of Cold" })
    end,
}
