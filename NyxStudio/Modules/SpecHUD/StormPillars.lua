-- NyxStudio/Modules/SpecHUD/StormPillars.lua
-- Last updated: December 29, 2026 12:39am Pacific
--
-- "Storm and Fire": Enhancement Shaman.
--
-- Maelstrom Weapon is five lightning stones in one row. Stacks 1 to 5 light them blue, 6 to 10 overcharge them to gold one by
-- one. A full blue row means you can cast; a full gold row means you must. The game
-- counts the stacks itself, so it works in combat.

local ADDON_NAME, NS = ...
local K = NS.HUDKit

-- A pip painted with overcharge in mind: blue lightning, then gold.
local BOLT, GOLD = "Shaman_WindBolt", "Shaman_WindBolt_Overflow"

K.designs[263] = {
    key = "STORMPILLARS", name = "Storm and Fire", resources = { MAELSTROM_WEAPON = true },
    build = function(h)
        local spots = {}
        for i = 1, 5 do
            local d = i - 3
            spots[i] = { d * 50, -d * d * 2, nil, nil, BOLT }
        end
        h:Stacks({ x = 0, y = -98, spell = 344179, over = GOLD, count = 5, size = 56, spots = spots })

        h:Proc({ x = -49, y = -42, size = 50, round = true, ring = "PaintStorm", glow = K.AMBER, stacks = true }, "Tempest")
        h:Proc({ x = 7, y = -42, size = 38, round = true, ring = "PaintEmber", glow = { 1, 0.5, 0.2, 1 } }, "Hot Hand / Ascendance")
        h:Proc({ x = 56, y = -42, size = 38, round = true, ring = "PaintStorm" }, "Doom Winds")

        h:Spells({ name = "Stormstrike", x = -29, y = -156, size = 46, round = true, ring = "PaintStorm", stacks = true }, { "Stormstrike" })
        h:Spells({ name = "Lava Lash", x = 29, y = -156, size = 46, round = true, ring = "PaintEmber", stacks = true }, { "Lava Lash" })
        h:Spells({ name = "Crash Lightning", x = -81, y = -151, size = 36, round = true, ring = "PaintStorm" }, { "Crash Lightning" })
        h:Spells({ name = "Sundering", x = 81, y = -151, size = 36, round = true, ring = "PaintEmber" }, { "Sundering" })
        h:Spells({ name = "Ascendance", x = -126, y = -150, size = 32, round = true, ring = "PaintStorm" }, { "Ascendance / Doom Winds" })
        h:Spells({ name = "Voltaic Blaze", x = 126, y = -150, size = 32, round = true, ring = "PaintEmber" }, { "Voltaic Blaze / Flame Shock" })

        local quiet = { 0.47, 0.55, 0.74, 1 }
        h:Spells({ name = "Stay alive", x = -121, y = -30, size = 22, ring = "EdgeBevel", ringColor = quiet, combat = true, gap = 5 }, { "Astral Shift", "Earth Elemental", "Spirit Walk / Gust of Wind" })
        h:Spells({ name = "Stops / Crowd Control", x = 121, y = -30, size = 22, ring = "EdgeBevel", ringColor = quiet, combat = true, gap = 5 }, { "Wind Shear", "Capacitor Totem", "Cleanse Spirit" })
        h:CastBar({ x = 0, y = -196, w = 274, h = 14 })
    end,
}
