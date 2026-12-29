-- NyxStudio/Modules/SpecHUD/StormGlass.lua
-- Last updated: December 29, 2026 12:39am Pacific
--
-- "The Storm Glass": Elemental Shaman.
--
-- Maelstrom is a storm in a round glass at your side (round, not oblong). Gold marks on the glass show where there is enough to
-- spend. One strike of lightning runs out of it, under your feet and
-- through the attacks toward the target, in the order to look at them.
-- Procs light up over your head; staying alive is by the glass, stopping
-- the enemy is by the target.

local ADDON_NAME, NS = ...
local K = NS.HUDKit
local GX, GY, GS = -98, -123, 104

local function SpendShare()
    -- The cost of Elemental Blast (or Earth Shock) over the most Maelstrom.
    local most = UnitPowerMax("player", Enum.PowerType.Maelstrom)
    for _, id in ipairs({ 117014, 8042 }) do
        local ok, costs = pcall(C_Spell.GetSpellPowerCost, id)
        for _, c in ipairs(ok and type(costs) == "table" and costs or {}) do
            if c.type == Enum.PowerType.Maelstrom and (c.cost or 0) > 0 and most and most > 0 then return math.min(1, c.cost / most) end
        end
    end
    return nil
end

K.designs[262] = {
    key = "STORMGLASS", name = "The Storm Glass", resources = { MAELSTROM = true },
    build = function(h)
        -- The game's lightning beam, twice, end to end.
        for i = 0, 1 do
            h:Picture({ name = i == 0 and "Lightning, near" or "Lightning, far", file = 797559, x = -74 + i * 152, y = -123, w = 152, h = 76, add = true, breathe = { 0.5, 1, 3.4 } })
        end
        h:Glass({ name = "Maelstrom", resource = "MAELSTROM", x = GX, y = GY, size = GS, liquid = { pick = "SNAP" }, number = { 1, 1, 1, 1 }, numberSize = 50 })
        local share = SpendShare()
        if share and share < 1 then
            local r, dy = GS / 2, (share - 0.5) * GS
            local half = math.sqrt(math.max(0, r * r - dy * dy))
            for side = -1, 1, 2 do
                h:Picture({ name = side < 0 and "Enough to spend, left" or "Enough to spend, right", file = "Interface\\Buttons\\WHITE8X8", x = GX + side * (half - 6), y = GY + dy, w = 11, h = 3,
                    color = { 1, 0.86, 0.45, 1 }, strata = "HIGH" })
            end
        end

        -- The strike.
        h:Spells({ name = "Stormkeeper", x = -22, y = -89, size = 40, round = true, ring = "PaintStorm" }, { 191634 })
        h:Spells({ name = "Spend", x = -8, y = -147, size = 52, round = true, ring = "PaintStorm", loud = true }, { 117014 })
        h:Spells({ name = "Lava Burst", x = 50, y = -155, size = 44, round = true, ring = "PaintEmber", stacks = true }, { 51505 })
        h:Spells({ name = "Ancestral Swiftness", x = 100, y = -150, size = 36, round = true, ring = "PaintStorm" }, { "Ancestral Swiftness" })
        h:Spells({ name = "Ascendance", x = 34, y = -101, size = 42, round = true, ring = "PaintEmber" }, { 114050 })
        h:Spells({ name = "Flame Shock", x = 81, y = -108, size = 30, round = true, ring = "EdgeRound", ringColor = { 0.95, 0.58, 0.36, 1 } }, { "Flame Shock" })

        -- Over your head, only while they're up.
        h:Proc({ x = -51, y = -41, size = 48, round = true, ring = "PaintEmber", glow = { 1, 0.5, 0.2, 1 } }, "Lava Surge")
        h:Proc({ x = 5, y = -41, size = 40, round = true, ring = "PaintEmber", glow = K.AMBER }, "Master of the Elements")
        h:Proc({ name = "Stormkeeper casts", x = 56, y = -41, size = 40, round = true, ring = "PaintStorm", stacks = true }, "Stormkeeper")

        local quiet = { 0.47, 0.63, 0.8, 1 }
        h:Spells({ name = "Stay alive", x = -123, y = -56, size = 22, ring = "EdgeCut", ringColor = quiet, combat = true, gap = 5 }, { "Astral Shift", "Earth Elemental", "Gust of Wind" })
        h:Spells({ name = "Stops / Crowd Control", x = 123, y = -56, size = 22, ring = "EdgeCut", ringColor = quiet, combat = true, gap = 5 }, { "Wind Shear", "Capacitor Totem", "Purge" })
        h:CastBar({ x = 0, y = -198, w = 270, h = 14 })
    end,
}
