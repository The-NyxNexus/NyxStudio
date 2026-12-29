-- NyxStudio/Modules/SpecHUD/SummoningCircle.lua
-- Last updated: December 29, 2026 11:10am Pacific
--
-- "The Summoning Circle": Demonology Warlock.
--
-- Your demons stand around you in a curve, each with its time left (no circle is drawn). The spells that call them are on the left,
-- what they are called for on the right, soul shards in front. Wild Imps
-- have no slot in the game, so they are not in it.

local ADDON_NAME, NS = ...
local K = NS.HUDKit
local CY = -67

K.designs[266] = {
    key = "SUMMONINGCIRCLE", name = "The Summoning Circle", resources = { SOUL_SHARDS = true },
    build = function(h)
        h:Standing({ x = 0, y = CY, ring = "Obsidian", spots = { { 0, -42, 50 }, { -62, -34, 46 }, { 62, -34, 46 }, { -118, -12, 42 }, { 118, -12, 42 } } })

        local ring = "PaintObsidian"
        h:Spells({ name = "Call Dreadstalkers", x = -118, y = -130, size = 44, round = true, ring = ring }, { 104316 })
        h:Spells({ name = "Implosion", x = -163, y = -107, size = 34, round = true, ring = ring }, { 196277 })
        h:Spells({ name = "Hand of Gul'dan", x = 118, y = -130, size = 44, round = true, ring = ring, loud = true }, { 105174 })
        h:Spells({ name = "Summon Demonic Tyrant", x = 164, y = -107, size = 36, round = true, ring = ring }, { 265187 })

        local shards = {}
        for i = 1, 5 do shards[i] = { (i - 3) * 37, 0 } end
        h:Pips({ name = "Soul Shards", resource = "SOUL_SHARDS", set = "PAINT_WARLOCK_SOUL", x = 0, y = -151, size = 47, spots = shards })

        h:Proc({ x = 0, y = -52, size = 48, round = true, ring = ring, glow = { 0.75, 0.4, 1, 1 }, stacks = true }, "Demonic Core")

        local quiet = { 0.6, 0.45, 0.82, 1 }
        h:Spells({ name = "Stay alive", x = -72, y = -44, size = 22, ring = "EdgeCut", ringColor = quiet, combat = true, gap = 5 }, { "Unending Resolve", "Dark Pact", "Demonic Circle: Teleport" })
        h:Spells({ name = "Stops / Crowd Control", x = 72, y = -44, size = 22, ring = "EdgeCut", ringColor = quiet, combat = true, gap = 5 }, { "Axe Toss", "Shadowfury", "Mortal Coil" })
        h:CastBar({ x = 0, y = -186, w = 250, h = 14 })
    end,
}
