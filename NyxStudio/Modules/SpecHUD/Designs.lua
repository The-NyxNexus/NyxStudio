-- NyxStudio/Modules/SpecHUD/Designs.lua
-- Last updated: December 29, 2026 11:10am Pacific
--
-- Twenty-six of the designed HUDs, one block for
-- each spec, put together from the parts in Kit.lua. /nyxdesign
-- builds the one for the spec you're on. The first fourteen have files of
-- their own (StormGlass.lua, ...).

local ADDON_NAME, NS = ...
local K = NS.HUDKit

-- n points side by side; bend lifts the ends (a cup) or drops them (an arch).
local function Row(n, step, bend)
    local out = {}
    for k = 1, n do
        local d = k - (n + 1) / 2
        out[k] = { d * step, d * d * bend }
    end
    return out
end

--------------------------------------------------------------------------
-- The Wick (Fire Mage)
-- A candle. The flame is Hot Streak: it catches when Pyroblast is free, and
-- Heating Up is the spark before it. The wax is Combustion, melting down as
-- its time runs out.
--------------------------------------------------------------------------

K.designs[63] = {
    key = "WICK", name = "The Wick", resources = {  },
    build = function(h)
        local ring = "PaintEmber"
        -- The flame: the game's own ring of fire.
        h:Timed({ spell = 48107, icon = 108853, x = 0, y = -87, size = 34 })
        h:Timed({ spell = 48108, icon = 11366, x = 0, y = -87, size = 46, ring = "Ember", ghost = true,
            lit = { file = "Interface\\UNITPOWERBARALT\\Fire_Circular_Frame", x = 0, y = -87, w = 104, h = 104, blend = true } })
        -- The wax.
        h:Timed({ spell = 190319, bar = { x = 0, y = -150, w = 24, h = 54, upright = true, back = true, from = { 0.80, 0.30, 0.06 }, to = { 1, 0.90, 0.66 }, edge = { 0.72, 0.56, 0.38 }, number = 18 } })

        h:Buttons({ ring = ring,
            { -48, -114, 40, 108853, loud = true, stacks = true }, { -98, -110, 36, "Scorch / Fireball" }, { -143, -102, 32, "Flamestrike / Fireball" },
            { 48, -114, 40, 190319, loud = true }, { 98, -110, 36, "Meteor / Phoenix Flames / Pyroblast" }, { 143, -102, 32, "Dragon's Breath / Blast Wave / Arcane Explosion" } })
        h:Proc({ x = -66, y = -64, size = 42, round = true, ring = ring, glow = K.AMBER }, 383874)
        h:Proc({ x = 66, y = -64, size = 42, round = true, ring = ring, glow = K.AMBER, stacks = true }, 269650)
        h:Quiet({ size = 22, row = true, x = 42, y = -24, ring = "EdgeRound", color = { 0.78, 0.48, 0.28, 1 }, round = true, keep = { "Blazing Barrier", "Ice Block", "Alter Time" }, stop = { "Counterspell", "Frost Nova", "Blink" } })
        h:CastBar({ x = 0, y = -198, w = 300, h = 14 })
    end,
}

--------------------------------------------------------------------------
-- Red Mist (Fury Warrior)
-- Two weapons, two swings: the attacks run down two arms and meet at
-- Rampage. Rage waits above them in an iron frame, crossed blades at both
-- ends, with Enrage burning down under it. Execute is the one not to miss.
--------------------------------------------------------------------------

K.designs[72] = {
    key = "REDMIST", name = "Red Mist", resources = { RAGE = true },
    build = function(h)
        h:Bar({ name = "Rage", resource = "RAGE", x = 0, y = -78, w = 200, h = 24, from = { 0.42, 0.02, 0.02, 1 }, to = { 1, 0.22, 0.12, 1 }, number = { 1, 0.95, 0.9, 1 }, numberSize = 30 })
        h:Frame({ name = "The iron", art = "Horde", x = 0, y = -78, w = 200, h = 24 })
        -- Crossed blades over the frame's two crests, so it takes no side.
        for side = -1, 1, 2 do
            h:Emblem({ x = side * 118, y = -78, size = 36, ring = "Ember", file = "Interface\\Icons\\Ability_DualWield", color = { 0.72, 0.60, 0.56 }, flip = side > 0 })
        end
        h:Timed({ spell = 184362, bar = { x = 0, y = -103, w = 150, h = 6, back = true, from = { 0.8, 0.1, 0.05 }, to = { 1, 0.55, 0.2 }, edge = { 0.4, 0.2, 0.18 } } })
        -- Two red swipes from one of the game's own claw marks.
        for side = -1, 1, 2 do
            h:Picture({ name = "A swing", file = 6226140, x = side * 104, y = -116, w = 150, h = 150, flip = side > 0, alpha = 0.42, strata = "LOW" })
        end
        h:Buttons({ ring = "PaintEmber",
            { 0, -154, 50, 184367, loud = true, strata = "HIGH" },
            { -57, -143, 40, 23881, strata = "HIGH" }, { 57, -143, 40, 85288, stacks = true, strata = "HIGH" },
            { -106, -122, 40, 5308, star = true, strata = "HIGH" }, { 106, -122, 40, 1719, loud = true, strata = "HIGH" },
            { -148, -98, 32, "Odyn's Fury / Bladestorm / Ravager / Whirlwind", strata = "HIGH" }, { 148, -98, 32, "Avatar / Champion's Spear / Heroic Leap / Charge", strata = "HIGH" } })
        h:Proc({ x = -27, y = -31, size = 42, round = true, ring = "PaintShadowIron", glow = K.AMBER, stacks = true }, 29725)
        h:Proc({ x = 27, y = -31, size = 42, round = true, ring = "PaintShadowIron", stacks = true }, 12950)
        h:Quiet({ size = 22, row = true, x = 95, y = -18, ring = "EdgeBevel", color = { 0.72, 0.34, 0.28, 1 }, keep = { "Enraged Regeneration", "Rallying Cry", "Spell Reflection" }, stop = { "Pummel", "Storm Bolt / Shockwave", "Berserker Rage" } })
        h:CastBar({ x = 0, y = -204, w = 300, h = 14 })
    end,
}

--------------------------------------------------------------------------
-- Twin Glaives (Havoc Demon Hunter)
-- The Illidari crest is the backdrop for your attacks, with a button on each
-- blade and Eye Beam in the middle. The Demon Hunter line, a blade at each
-- end, sits on your Fury.
--------------------------------------------------------------------------

K.designs[577] = {
    key = "TWINGLAIVES", name = "Twin Glaives", resources = { FURY = true },
    build = function(h)
        h:Picture({ name = "The crest", atlas = "Artifacts-DemonHunter-BG-rune", x = 0, y = -117, w = 190, h = 190, alpha = 1, add = true })
        h:Bar({ name = "Fury", resource = "FURY", x = 0, y = -93, w = 220, h = 13, from = { 0.10, 0.34, 0.02, 1 }, to = { 0.62, 1, 0.20, 1 }, edge = { 0.34, 0.52, 0.24, 1 }, number = { 0.94, 1, 0.86, 1 }, numberSize = 26 })
        h:Picture({ name = "The blades", atlas = "Artifacts-DemonHunter-Header", x = 0, y = -84, w = 400, h = 66, add = true, strata = "LOW" })

        local ring = "PaintShadowIron"
        h:Buttons({ ring = ring,
            { 0, -134, 46, 198013, loud = true },
            { -55, -130, 40, 188499 }, { 55, -130, 40, 162794 },
            { -104, -123, 34, "Essence Break / Glaive Tempest" }, { 104, -123, 34, 258920, stacks = true },
            { -147, -113, 30, "The Hunt / Sigil of Spite" }, { 147, -113, 30, 191427 } })
        h:Timed({ spell = 162264, icon = 191427, x = 0, y = -56, size = 46, ring = "ShadowIron" })
        h:Proc({ x = -52, y = -56, size = 36, round = true, ring = ring, glow = { 0.6, 1, 0.3, 1 } }, 427640)
        h:Proc({ x = 52, y = -56, size = 36, round = true, ring = ring, stacks = true }, 452402)
        h:Quiet({ size = 22, row = true, x = 117, y = -43, ring = "EdgeCut", color = { 0.46, 0.62, 0.34, 1 }, keep = { "Blur", "Darkness", "Fel Rush" }, stop = { "Disrupt", "Chaos Nova", "Sigil of Misery" } })
        h:CastBar({ x = 0, y = -181, w = 300, h = 14 })
    end,
}

--------------------------------------------------------------------------
-- The Pounce (Beast Mastery Hunter)
-- Lopsided on purpose. The attacks run downhill into your Focus and land on
-- Bestial Wrath. The pack circles above: whichever beast is next is awake.
--------------------------------------------------------------------------

K.designs[253] = {
    key = "POUNCE", name = "The Pounce", resources = { FOCUS = true },
    build = function(h)
        h:Bar({ name = "Focus", resource = "FOCUS", x = 22, y = -163, w = 170, h = 20, from = { 0.42, 0.18, 0.04, 1 }, to = { 1, 0.70, 0.26, 1 }, number = { 1, 0.97, 0.88, 1 }, numberSize = 28 })
        h:Frame({ name = "Bamboo", art = "Bamboo", x = 22, y = -163, w = 170, h = 20 })
        h:Timed({ spell = { 19574, 186254 }, bar = { x = 22, y = -132, w = 170, h = 6, back = true, from = { 0.75, 0.12, 0.05 }, to = { 1, 0.5, 0.2 }, edge = { 0.4, 0.26, 0.16 } } })

        local ring = "PaintFeathers"
        h:Buttons({ ring = ring,
            { 158, -153, 54, 19574, loud = true, ring = "PaintBranches" },
            { -107, -157, 40, 217200, stacks = true, loud = true }, { -135, -115, 40, 34026, stacks = true }, { -154, -71, 34, 193455 }, { -160, -29, 32, "Wild Thrash / Black Arrow" } })
        -- The pack shares one buff name, so each beast is found by its own ID.
        for i, id in ipairs({ 472324, 471878, 472325 }) do
            h:Timed({ spell = id, x = (i - 2) * 52 + 22, y = (i == 2 and -44 or -56) - 45, size = 40, ring = "Feathers" })
        end
        h:Spells({ name = "Stay alive", x = -58, y = -47, size = 22, round = true, ring = "EdgeRound", ringColor = { 0.66, 0.52, 0.32, 1 }, combat = true, gap = 5 }, { "Aspect of the Turtle", "Exhilaration", "Survival of the Fittest" })
        h:Spells({ name = "Stops", x = 80, y = -47, size = 22, round = true, ring = "EdgeRound", ringColor = { 0.66, 0.52, 0.32, 1 }, combat = true, gap = 9 }, { "Counter Shot" })
        h:Spells({ name = "Crowd Control", x = 126, y = -47, size = 22, round = true, ring = "EdgeRound", ringColor = { 0.66, 0.52, 0.32, 1 }, combat = true, gap = 5 }, { "Intimidation", "Freezing Trap" })
        h:CastBar({ x = 0, y = -199, w = 300, h = 14 })
    end,
}

--------------------------------------------------------------------------
-- Four Candles (Affliction Warlock)
-- Every curse is a candle burning down on your enemy, so the shortest one is
-- the next to renew. Its icon glows when it is time. Soul Shards stand in a
-- row above them, and Darkglare waits below for the moment all four are lit.
--------------------------------------------------------------------------

K.designs[265] = {
    key = "FOURCANDLES", name = "Four Candles", resources = { SOUL_SHARDS = true },
    build = function(h)
        h:Pips({ name = "Soul Shards", resource = "SOUL_SHARDS", set = "PAINT_WARLOCK_SOUL", x = 0, y = -60, size = 40, spots = Row(5, 38, 0) })
        -- The candles: Agony, Corruption, Unstable Affliction, Haunt.
        local flame = { file = 5531099, crop = { 0, 0.5, 0.5, 1 }, quarter = true, w = 46, h = 52, y = -14, color = { 0.55, 1, 0.75 } }
        for i, c in ipairs({ { 980, 980 }, { 146739, 172 }, { { 1259790, 316099, 342938 }, 1259790 }, { 48181, 48181 } }) do
            local x = (i - 2.5) * 62
            h:Timed({ unit = "target", spell = c[1], bar = { x = x, y = -110, w = 16, h = 40, upright = true, back = true, from = { 0.30, 0.12, 0.44 }, to = { 0.86, 0.74, 0.96 }, edge = { 0.42, 0.32, 0.5 }, flame = flame } })
            h:Timed({ unit = "target", spell = c[1], icon = c[2], x = x, y = -149, size = 28, ring = "Obsidian", ghost = true, stacks = i == 1 })
        end
        local ring = "PaintObsidian"
        h:Buttons({ ring = ring,
            { 0, -186, 32, 205180, loud = true }, { -44, -186, 32, "Dark Harvest / Soul Rot / Drain Soul" }, { 44, -186, 32, 48181 }, { -86, -186, 28, 1259790 }, { 86, -186, 28, "Malevolence / Seed of Corruption" } })
        h:Proc({ x = 0, y = -12, size = 46, round = true, ring = ring, glow = { 0.75, 0.4, 1, 1 }, stacks = true }, 264571)
        h:Quiet({ size = 22, x = 126, y = -118, ring = "EdgeCut", color = { 0.55, 0.42, 0.7, 1 }, keep = { "Unending Resolve", "Dark Pact", "Demonic Circle: Teleport" }, stop = { "Shadowfury", "Mortal Coil / Howl of Terror", "Command Demon" } })
        h:CastBar({ x = 0, y = -225, w = 230, h = 14 })
    end,
}

--------------------------------------------------------------------------
-- Five Vials (Destruction Warlock)
-- Destruction is the one warlock whose Soul Shards fill a tenth at a time,
-- so each shard is a vial of fire you can watch fill. Chaos Bolt hangs under
-- the middle one. Immolate and Havoc count down beside them.
--------------------------------------------------------------------------

K.designs[267] = {
    key = "FIVEVIALS", name = "Five Vials", resources = { SOUL_SHARDS = true },
    build = function(h)
        h:Pips({ name = "Soul Shards", resource = "SOUL_SHARDS", set = "PAINT_LOOK_DRAGONFLAMECOIL", x = 0, y = -94, size = 50, spots = Row(5, 46, 0) })
        local ring = "PaintEmber"
        h:Timed({ unit = "target", spell = { 157736, 445474 }, icon = 348, x = -146, y = -94, size = 34, ring = "Ember", ghost = true })
        h:Timed({ unit = "target", spell = 80240, icon = 80240, x = 146, y = -94, size = 34, ring = "Ember", ghost = true })
        h:Buttons({ ring = ring,
            { 0, -146, 46, 116858, loud = true },
            { -54, -144, 38, 17962, stacks = true }, { 54, -144, 38, 17877, stacks = true },
            { -101, -142, 34, 152108 }, { 101, -142, 34, 1122, loud = true },
            { -143, -138, 30, "Channel Demonfire / Soul Fire / Dimensional Rift / Incinerate" }, { 143, -138, 30, "Malevolence / Rain of Fire" } })
        h:Proc({ x = 0, y = -42, size = 46, round = true, ring = ring, glow = K.AMBER, stacks = true }, 117828)
        h:Quiet({ size = 22, row = true, x = 70, y = -28, ring = "EdgeBevel", color = { 0.7, 0.44, 0.26, 1 }, keep = { "Unending Resolve", "Dark Pact", "Demonic Circle: Teleport" }, stop = { "Shadowfury", "Mortal Coil / Howl of Terror", "Command Demon" } })
        h:CastBar({ x = 0, y = -194, w = 300, h = 14 })
    end,
}

--------------------------------------------------------------------------
-- Strike While It's Hot (Arms Warrior)
-- Your Rage bar is a blade heating from the hilt toward the tip, where
-- Execute waits. Mortal Strike and the rest hang under the steel, with the
-- Colossus Smash window running out along its edge.
--------------------------------------------------------------------------

K.designs[71] = {
    key = "HOTSTEEL", name = "Strike While It's Hot", resources = { RAGE = true },
    build = function(h)
        h:Bar({ name = "Rage", resource = "RAGE", x = -20, y = -94, w = 250, h = 20, from = { 0.45, 0.06, 0.02, 1 }, to = { 1, 0.78, 0.36, 1 }, edge = { 0.62, 0.64, 0.68, 1 }, number = { 1, 0.96, 0.88, 1 }, numberSize = 30 })
        h:Picture({ name = "The steel", atlas = "Artifacts-Warrior-Header", x = 0, y = -82, w = 360, h = 50, strata = "LOW" })
        -- Colossus Smash on the enemy, along the edge of the blade.
        h:Timed({ unit = "target", spell = { 208086, 262161 }, bar = { x = -20, y = -110, w = 250, h = 5, back = true, from = { 1, 0.62, 0.2 }, to = { 1, 0.92, 0.6 }, edge = { 0.42, 0.34, 0.26 } } })
        local ring = "PaintShadowIron"
        h:Buttons({ ring = ring,
            { 136, -94, 46, 163201, loud = true, ring = "PaintEmber" },
            { -108, -143, 42, 12294 }, { -56, -142, 38, 7384, stacks = true }, { -8, -141, 36, "Colossus Smash / Warbreaker", loud = true }, { 37, -141, 34, "Avatar / Sweeping Strikes", loud = true }, { 81, -141, 34, "Bladestorm / Ravager / Demolish" } })
        h:Proc({ x = -26, y = -54, size = 44, round = true, ring = "PaintEmber", glow = K.AMBER, stacks = true }, 29725)
        h:Proc({ x = 28, y = -54, size = 40, round = true, ring = "PaintEmber", stacks = true }, 386634)
        h:Quiet({ size = 22, row = true, x = 95, y = -42, ring = "EdgeBevel", color = { 0.6, 0.58, 0.56, 1 }, keep = { "Die by the Sword", "Rallying Cry", "Spell Reflection" }, stop = { "Pummel", "Storm Bolt / Shockwave", "Berserker Rage" } })
        h:CastBar({ x = 0, y = -182, w = 300, h = 14 })
    end,
}

--------------------------------------------------------------------------
-- The Graveyard (Unholy Death Knight)
-- Green lightning along the ground, with your runes standing in it. What is
-- buried below comes up: Dark Transformation in the middle, the dead on each
-- side. Virulent Plague counts down on the enemy.
--------------------------------------------------------------------------

K.designs[252] = {
    key = "GRAVEYARD", name = "The Graveyard", resources = { RUNES = true, RUNIC_POWER = true },
    build = function(h)
        h:Picture({ name = "The ground", atlas = "Artifacts-DeathKnightFrost-Header", x = 0, y = -116, w = 360, h = 50, grey = true, color = { 0.55, 1, 0.42, 1 }, strata = "LOW" })
        h:Pips({ name = "Runes", resource = "RUNES", set = "PAINT_LOOK_SPECTRALSTEEDRING", x = 0, y = -80, size = 46, spots = Row(6, 43, 0) })
        h:Bar({ name = "Runic Power", resource = "RUNIC_POWER", x = 0, y = -116, w = 260, h = 14, from = { 0.06, 0.24, 0.05, 1 }, to = { 0.55, 1, 0.35, 1 }, edge = { 0.36, 0.52, 0.32, 1 }, number = { 0.94, 1, 0.9, 1 }, numberSize = 26 })
        local ring = "PaintMossyStone"
        h:Buttons({ ring = ring,
            { 0, -155, 48, 1233448, loud = true },
            { -56, -152, 40, 85948 }, { 56, -152, 40, 55090 },
            { -106, -147, 34, "Putrefy / Soul Reaper", stacks = true }, { 106, -147, 34, 42650, loud = true } })
        h:Timed({ unit = "target", spell = { 191587, 1240996 }, icon = 77575, x = 150, y = -100, size = 34, ring = "MossyStone", ghost = true })
        h:Timed({ unit = "pet", spell = { 1233448, 63560 }, x = -150, y = -100, size = 34, ring = "MossyStone", ghost = true, icon = 1233448 })
        h:Proc({ x = -26, y = -30, size = 44, round = true, ring = ring, glow = { 0.7, 0.4, 1, 1 }, stacks = true }, 49530)
        h:Proc({ x = 28, y = -30, size = 40, round = true, ring = ring, glow = { 0.5, 1, 0.4, 1 }, stacks = true }, 1242147)
        h:Quiet({ size = 22, row = true, x = 95, y = -18, ring = "EdgeCut", color = { 0.42, 0.58, 0.38, 1 }, keep = { "Anti-Magic Shell", "Icebound Fortitude", "Lichborne" }, stop = { "Mind Freeze", "Death Grip", "Asphyxiate" } })
        h:CastBar({ x = 0, y = -204, w = 239, h = 14 })
    end,
}

--------------------------------------------------------------------------
-- The Sigil (Vengeance Demon Hunter)
-- You stand in your own Sigil of Flame. Health and Fury rise on each side of
-- you, and the souls gather in one row at your feet, over the Spirit Bomb
-- and Soul Cleave they feed. Demon Spikes burns down under them.
--------------------------------------------------------------------------

K.designs[581] = {
    key = "FELSIGIL", name = "The Sigil", resources = { HEALTH = true, FURY = true, SOUL_FRAGMENTS = true },
    build = function(h)
        h:Picture({ name = "The sigil", file = 1344287, x = 0, y = -127, w = 200, h = 200, grey = true, color = { 1, 0.46, 0.16, 1 }, alpha = 0.7, add = true, breathe = { 0.55, 0.8, 7 } })
        h:Bar({ name = "Health", resource = "HEALTH", x = -134, y = -127, w = 20, h = 118, upright = true, percent = true, from = { 0.30, 0.03, 0.03, 1 }, to = { 0.92, 0.22, 0.16, 1 }, edge = { 0.56, 0.3, 0.2, 1 }, number = { 1, 0.95, 0.9, 1 }, numberSize = 28 })
        h:Bar({ name = "Fury", resource = "FURY", x = 134, y = -127, w = 20, h = 118, upright = true, from = { 0.34, 0.10, 0.02, 1 }, to = { 1, 0.62, 0.2, 1 }, edge = { 0.56, 0.3, 0.2, 1 }, number = { 1, 0.95, 0.9, 1 }, numberSize = 28 })
        h:Pips({ name = "Soul Fragments", resource = "SOUL_FRAGMENTS", set = "PAINT_LOOK_FELCRESCENTFLAME", x = 0, y = -85, size = 42, spots = Row(6, 38, 0) })
        h:Timed({ spell = 203819, bar = { x = 0, y = -109, w = 226, h = 5, back = true, from = { 0.14, 0.4, 0.06 }, to = { 0.6, 1, 0.3 }, edge = { 0.36, 0.46, 0.26 } } })
        local ring = "PaintEmber"
        h:Buttons({ ring = ring,
            { 0, -143, 44, 247454, loud = true },
            { -51, -142, 38, 263642, stacks = true }, { 51, -142, 38, 228477 },
            { -98, -140, 34, 203720, stacks = true, loud = true }, { 98, -140, 34, 212084 },
            { -68, -47, 30, "Fiery Brand", stacks = true }, { 68, -47, 30, 187827 } })
        h:Proc({ x = -24, y = -41, size = 38, round = true, ring = ring, glow = K.AMBER }, 442290)
        h:Proc({ x = 24, y = -41, size = 38, round = true, ring = ring, glow = K.AMBER }, 1253304)
        h:Quiet({ size = 22, x = 160, y = -119, ring = "EdgeBevel", color = { 0.66, 0.4, 0.26, 1 }, keep = { "Infernal Strike", "Darkness" }, stop = { "Disrupt", "Sigil of Silence", "Sigil of Misery" } })
        h:CastBar({ x = 0, y = -190, w = 230, h = 14 })
    end,
}

--------------------------------------------------------------------------
-- Claw Marks (Feral Druid)
-- Every combo point is a claw mark. Energy runs along a wooden plank below,
-- and the three wounds you keep open on your enemy count down under it. Each
-- one glows when it is time to renew.
--------------------------------------------------------------------------

K.designs[103] = {
    key = "CLAWMARKS", name = "Claw Marks", resources = { COMBO_POINTS = true, ENERGY = true },
    build = function(h)
        h:Pips({ name = "Combo Points", resource = "COMBO_POINTS", set = "PAINT_DRUID_CLAWS", x = 0, y = -75, size = 60, spots = Row(5, 50, 0) })
        h:Bar({ name = "Energy", resource = "ENERGY", x = 0, y = -123, w = 196, h = 20, from = { 0.42, 0.20, 0.04, 1 }, to = { 1, 0.74, 0.30, 1 }, number = { 1, 0.97, 0.88, 1 }, numberSize = 28 })
        h:Frame({ name = "The plank", art = "WoodVerticalPlanks", x = 0, y = -123, w = 196, h = 20 })
        -- Rip, Rake and Thrash.
        for i, c in ipairs({ { 1079, 1079 }, { 155722, 1822 }, { { 405233, 106830 }, 106830 } }) do
            h:Timed({ unit = "target", spell = c[1], icon = c[2], x = (i - 2) * 50, y = -163, size = 34, ring = "Branches", ghost = true })
        end
        local ring = "PaintBranches"
        h:Buttons({ ring = ring,
            { -106, -171, 42, 5217, loud = true }, { 106, -171, 42, "Feral Frenzy / Primal Wrath" },
            { -156, -157, 34, "Berserk / Incarnation: Avatar of Ashamane", loud = true }, { 156, -157, 34, "Convoke the Spirits / Adaptive Swarm" } })
        h:Proc({ x = -27, y = -26, size = 42, round = true, ring = ring, glow = { 1, 0.6, 0.2, 1 } }, 391872)
        h:Proc({ x = 27, y = -26, size = 42, round = true, ring = ring, glow = { 0.5, 1, 0.8, 1 } }, 16864)
        h:Quiet({ size = 22, row = true, x = 95, y = -25, ring = "EdgeRound", color = { 0.6, 0.48, 0.3, 1 }, round = true, keep = { "Survival Instincts", "Barkskin", "Frenzied Regeneration" }, stop = { "Skull Bash", "Maim", "Mighty Bash" } })
        h:CastBar({ x = 0, y = -209, w = 300, h = 14 })
    end,
}

--------------------------------------------------------------------------
-- Stone and Moss (Guardian Druid)
-- You sit between two stone posts: health on the left, rage on the right.
-- Ironfur is the bar you never let run out, with its stacks beside it, and
-- Mangle waits between your paws.
--------------------------------------------------------------------------

K.designs[104] = {
    key = "STONEPAWS", name = "Stone and Moss", resources = { HEALTH = true, RAGE = true },
    build = function(h)
        h:Bar({ name = "Health", resource = "HEALTH", x = -96, y = -102, w = 26, h = 92, upright = true, percent = true, from = { 0.05, 0.26, 0.06, 1 }, to = { 0.46, 0.92, 0.34, 1 }, number = { 0.95, 1, 0.92, 1 }, numberSize = 17 })
        h:Bar({ name = "Rage", resource = "RAGE", x = 96, y = -102, w = 26, h = 92, upright = true, from = { 0.34, 0.02, 0.03, 1 }, to = { 0.95, 0.22, 0.16, 1 }, number = { 1, 0.95, 0.92, 1 }, numberSize = 30 })
        for side = -1, 1, 2 do h:Frame({ name = side < 0 and "The left post" or "The right post", art = "Rock", x = side * 96, y = -102, w = 26, h = 92, upright = true }) end
        local ring = "PaintMossyStone"
        h:Timed({ spell = 192081, x = -146, y = -80, size = 40, ring = "MossyStone", ghost = true, stacks = true,
            bar = { x = 0, y = -170, w = 210, h = 9, back = true, from = { 0.16, 0.24, 0.36 }, to = { 0.62, 0.78, 0.95 }, edge = { 0.42, 0.46, 0.4 } } })
        h:Buttons({ ring = ring,
            { 0, -128, 48, 33917, loud = true },
            { -48, -94, 34, 77758 }, { 48, -94, 34, "Maul / Raze" },
            { -146, -130, 34, 22842, stacks = true }, { 146, -130, 34, 204066 },
            { 146, -80, 40, "Incarnation: Guardian of Ursoc / Berserk", loud = true } })
        h:Proc({ x = -26, y = -52, size = 40, round = true, ring = ring, glow = K.AMBER, stacks = true }, 372119)
        h:Proc({ x = 26, y = -52, size = 40, round = true, ring = ring, glow = K.AMBER }, 155835)
        h:Quiet({ size = 22, row = true, x = 92, y = -26, ring = "EdgeRound", color = { 0.5, 0.56, 0.4, 1 }, round = true, keep = { "Barkskin", "Survival Instincts", "Rage of the Sleeper / Renewal" }, stop = { "Skull Bash", "Incapacitating Roar", "Growl" } })
        h:CastBar({ x = 0, y = -196, w = 300, h = 14 })
    end,
}

--------------------------------------------------------------------------
-- The Grove (Restoration Druid)
-- Everyone in your party gets a small bed: Rejuvenation, Lifebloom and Wild
-- Growth, each with its time left. Mana is the soil under them, and what you
-- grow next is below.
--------------------------------------------------------------------------

K.designs[105] = {
    key = "GROVE", name = "The Grove", resources = { MANA = true },
    build = function(h)
        h:Friends({ x = 0, y = -74, gap = 80, size = 20, ring = "Branches", spells = { { 774, 155777 }, { 33763, 188550 }, 48438 } })
        h:Bar({ name = "Mana", resource = "MANA", x = 0, y = -116, w = 300, h = 11, percent = true, from = { 0.06, 0.22, 0.10, 1 }, to = { 0.42, 0.95, 0.52, 1 }, edge = { 0.42, 0.5, 0.3, 1 }, number = { 0.95, 1, 0.92, 1 }, numberSize = 24 })
        local ring = "PaintBranches"
        h:Buttons({ ring = ring,
            { 0, -152, 46, 18562, stacks = true, loud = true },
            { -54, -150, 38, 48438 }, { 54, -150, 38, "Grove Guardians / Efflorescence", stacks = true },
            { -102, -146, 34, 102342 }, { 102, -146, 34, "Nature's Swiftness" },
            { -146, -142, 30, 740 }, { 146, -142, 30, "Convoke the Spirits / Incarnation: Tree of Life", loud = true } })
        h:Proc({ x = -24, y = -34, size = 42, round = true, ring = ring, glow = { 0.5, 1, 0.8, 1 } }, 113043)
        h:Proc({ x = 27, y = -34, size = 38, round = true, ring = ring, glow = { 0.6, 1, 0.4, 1 }, stacks = true }, 158478)
        h:Quiet({ size = 22, row = true, x = 79, y = -49, ring = "EdgeRound", color = { 0.52, 0.62, 0.38, 1 }, round = true, keep = { "Barkskin", "Renewal" }, stop = { "Nature's Cure", "Typhoon" } })
        h:CastBar({ x = 0, y = -200, w = 300, h = 14 })
    end,
}

--------------------------------------------------------------------------
-- Borrowed Time (Augmentation Evoker)
-- Time is your resource. Ebon Might is one long bar of sand, and running out
-- is the only mistake. Essence turns in a row below it, and each friend
-- shows how long your Prescience has left.
--------------------------------------------------------------------------

K.designs[1473] = {
    key = "HOURGLASS", name = "Borrowed Time", resources = { ESSENCE = true, MANA = true },
    build = function(h)
        h:Timed({ spell = 395296, bar = { x = 0, y = -101, w = 214, h = 20, back = true, number = 17, from = { 0.42, 0.24, 0.04 }, to = { 1, 0.82, 0.36 }, edge = { 0.5, 0.38, 0.2 } } })
        h:Frame({ name = "The sand", art = "MetalGold", x = 0, y = -101, w = 214, h = 20 })
        h:Pips({ name = "Essence", resource = "ESSENCE", set = "PAINT_LOOK_BRONZEDRAGONSPIRAL", x = 0, y = -140, size = 48, layouts = { Row(5, 42, 0), Row(6, 41, 0) } })
        h:Friends({ x = 0, y = -44, gap = 54, size = 30, ring = "Gold", spells = { { 410089 } } })
        local ring = "PaintGold"
        h:Buttons({ ring = ring,
            { 0, -191, 40, 395152, loud = true },
            { -52, -190, 34, 409311, stacks = true, loud = true }, { 52, -190, 34, 396286 },
            { -100, -186, 34, 357208 }, { 100, -186, 34, "Breath of Eons / Deep Breath", loud = true },
            { -143, -182, 28, 395160 }, { 143, -182, 28, "Tip the Scales" } })
        h:Proc({ x = 0, y = 0, size = 34, round = true, ring = ring, glow = { 1, 0.8, 0.4, 1 }, stacks = true }, 392268)
        h:Quiet({ size = 22, row = true, x = 64, y = -9, ring = "EdgeBevel", color = { 0.62, 0.5, 0.28, 1 }, keep = { "Obsidian Scales", "Renewing Blaze", "Zephyr" }, stop = { "Quell", "Tail Swipe", "Wing Buffet" } })
        h:CastBar({ x = 0, y = -236, w = 300, h = 14 })
    end,
}

--------------------------------------------------------------------------
-- Two Breaths (Devastation Evoker)
-- Fire on the left, ice on the right, a colored edge on each, and Dragonrage
-- burning between them. Essence sits in one row above, under your feet.
--------------------------------------------------------------------------

K.designs[1467] = {
    key = "TWOBREATHS", name = "Two Breaths", resources = { ESSENCE = true },
    build = function(h)
        h:Pips({ name = "Essence", resource = "ESSENCE", set = "PAINT_LOOK_DRAGONFLAMECOIL", x = 0, y = -86, size = 44, layouts = { Row(5, 42, 0), Row(6, 42, 0) } })
        h:Buttons({
            { 0, -148, 50, 375087, loud = true, ring = "PaintEmber" },
            { -58, -144, 42, 357208, loud = true, ring = "PaintEmber" }, { 58, -144, 42, 356995, ring = "PaintFrost" },
            { -108, -134, 38, 357211, ring = "PaintEmber" }, { 108, -134, 38, 359073, ring = "PaintFrost" },
            { -152, -118, 32, "Living Flame", ring = "PaintEmber" }, { 152, -118, 32, "Azure Strike", ring = "PaintFrost" },
            { -150, -80, 28, "Deep Breath", ring = "PaintEmber" }, { 150, -80, 28, "Tip the Scales", ring = "PaintFrost" } })
        -- The ring of fire is only there while Dragonrage is.
        h:Timed({ spell = 375087, bar = { x = 0, y = -112, w = 70, h = 4, back = false, from = { 1, 0.4, 0.1 }, to = { 1, 0.85, 0.4 } },
            lit = { file = "Interface\\UNITPOWERBARALT\\Fire_Circular_Frame", x = 0, y = -148, w = 112, h = 112, blend = true } })
        local ring = "PaintFrost"
        h:Proc({ x = -24, y = -38, size = 44, round = true, ring = ring, glow = { 0.5, 0.8, 1, 1 }, stacks = true }, 359618)
        ring = "PaintEmber"
        h:Proc({ x = 28, y = -38, size = 38, round = true, ring = ring, glow = K.AMBER }, 375802)
        h:Quiet({ size = 22, row = true, x = 93, y = -24, ring = "EdgeCut", color = { 0.6, 0.46, 0.44, 1 }, keep = { "Obsidian Scales", "Renewing Blaze", "Verdant Embrace" }, stop = { "Quell", "Tail Swipe", "Wing Buffet" } })
        h:CastBar({ x = 0, y = -198, w = 300, h = 14 })
    end,
}

--------------------------------------------------------------------------
-- Echoes (Preservation Evoker)
-- Reversion and Echo on everyone in your party, each with its time left.
-- Essence in one row under them, mana in gold along the bottom, and Essence
-- Burst set in green above you.
--------------------------------------------------------------------------

K.designs[1468] = {
    key = "DREAMSTALKS", name = "Echoes", resources = { ESSENCE = true, MANA = true },
    build = function(h)
        h:Friends({ x = 0, y = -65, gap = 68, size = 25, ring = "Vines", spells = { { 366155, 367364 }, 364343 } })
        h:Pips({ name = "Essence", resource = "ESSENCE", set = "PAINT_LOOK_JADESCALEVORTEX", x = 0, y = -111, size = 40, layouts = { Row(5, 40, 0), Row(6, 40, 0) } })
        h:Bar({ name = "Mana", resource = "MANA", x = 0, y = -135, w = 240, h = 8, percent = true, from = { 0.42, 0.28, 0.06, 1 }, to = { 1, 0.82, 0.4, 1 }, edge = { 0.5, 0.44, 0.24, 1 } })
        local ring = "PaintVines"
        h:Buttons({ ring = ring,
            { 0, -167, 42, 355936, loud = true },
            { -51, -166, 36, 366155, stacks = true }, { 51, -166, 36, "Spiritbloom / Merithra's Blessing / Emerald Blossom" },
            { -98, -163, 34, "Verdant Embrace" }, { 98, -163, 34, 373861 },
            { -141, -159, 30, 370537 }, { 141, -159, 30, "Rewind", loud = true } })
        h:Proc({ x = 0, y = -24, size = 44, round = true, ring = ring, glow = { 0.4, 1, 0.6, 1 }, stacks = true }, 369299)
        h:Quiet({ size = 22, row = true, x = 69, y = -10, ring = "EdgeBracket", color = { 0.4, 0.62, 0.46, 1 }, keep = { "Obsidian Scales", "Renewing Blaze", "Zephyr" }, stop = { "Naturalize", "Quell", "Tail Swipe" } })
        h:CastBar({ x = 0, y = -212, w = 300, h = 14 })
    end,
}

--------------------------------------------------------------------------
-- Down the Scope (Marksmanship Hunter)
-- You are standing in the crosshairs. Focus rises on your left and Trueshot
-- runs out on your right, so your eyes never leave the target, with Aimed
-- Shot right under you.
--------------------------------------------------------------------------

K.designs[254] = {
    key = "SCOPE", name = "Down the Scope", resources = { FOCUS = true },
    build = function(h)
        h:Picture({ name = "The sight", file = 1616124, x = 0, y = -112, w = 156, h = 156, alpha = 0.55 })
        h:Bar({ name = "Focus", resource = "FOCUS", x = -84, y = -112, w = 14, h = 118, upright = true, from = { 0.46, 0.20, 0.03, 1 }, to = { 1, 0.72, 0.28, 1 }, edge = { 0.62, 0.6, 0.5, 1 }, number = { 1, 0.97, 0.9, 1 }, numberSize = 28 })
        h:Timed({ spell = 288613, bar = { x = 84, y = -112, w = 14, h = 118, upright = true, back = true, number = 17, from = { 0.10, 0.34, 0.08 }, to = { 0.6, 1, 0.42 }, edge = { 0.62, 0.6, 0.5 } } })
        local ring = "PaintShadowIron"
        h:Buttons({ ring = ring,
            { 0, -112, 52, 19434, stacks = true, loud = true },
            { -120, -88, 40, 257044, loud = true }, { 120, -88, 40, 288613, loud = true },
            { -120, -138, 34, "Volley / Black Arrow" }, { 120, -138, 34, "Kill Shot / Black Arrow", loud = true },
            { -160, -113, 30, "Explosive Shot / Salvo" }, { 160, -113, 30, "Multi-Shot / Steady Shot" } })
        h:Proc({ x = -26, y = -59, size = 40, round = true, ring = ring, glow = { 1, 0.4, 0.3, 1 }, stacks = true }, 260240)
        h:Proc({ x = 26, y = -59, size = 40, round = true, ring = ring, glow = K.AMBER }, 194594)
        h:Quiet({ size = 22, row = true, x = 92, y = -36, ring = "EdgeBracket", color = { 0.6, 0.56, 0.44, 1 }, keep = { "Aspect of the Turtle", "Exhilaration", "Survival of the Fittest" }, stop = { "Counter Shot", "Bursting Shot", "Freezing Trap" } })
        h:CastBar({ x = 0, y = -185, w = 300, h = 14 })
    end,
}

--------------------------------------------------------------------------
-- The Tripwire (Survival Hunter)
-- A tripwire is strung across the bottom of the screen, with everything you
-- set hanging from it: bombs on the left, Boomstick on the right, and
-- Takedown in the middle. Tip of the Spear stands above you, one spear for
-- each charge.
--------------------------------------------------------------------------

K.designs[255] = {
    key = "TRIPWIRE", name = "The Tripwire", resources = { FOCUS = true },
    build = function(h)
        h:Picture({ name = "The wire", atlas = "Artifacts-Hunter-Header", x = 0, y = -92, w = 360, h = 50, strata = "LOW" })
        h:Bar({ name = "Focus", resource = "FOCUS", x = 0, y = -76, w = 220, h = 14, from = { 0.42, 0.18, 0.04, 1 }, to = { 1, 0.70, 0.26, 1 }, edge = { 0.5, 0.4, 0.26, 1 }, number = { 1, 0.97, 0.88, 1 }, numberSize = 26 })
        h:Stacks({ x = 0, y = -46, spell = 260286, count = 3, size = 46, spots = { { -42, 0, nil, nil, "Painted_ThornLeaf" }, { 0, 0, nil, nil, "Painted_ThornLeaf" }, { 42, 0, nil, nil, "Painted_ThornLeaf" } } })
        h:Timed({ spell = 1250646, bar = { x = 0, y = -92, w = 220, h = 5, back = true, from = { 0.7, 0.12, 0.05 }, to = { 1, 0.5, 0.2 }, edge = { 0.42, 0.3, 0.18 } } })
        local ring = "PaintFeathers"
        h:Buttons({ ring = ring,
            { 0, -130, 52, 1250646, loud = true },
            { -60, -126, 42, 259495, stacks = true, loud = true }, { 60, -126, 42, 1261193, stacks = true },
            { -112, -122, 38, 259489, stacks = true }, { 112, -122, 38, 186270 },
            { -158, -118, 32, "Flamefang Pitch / Hatchet Toss" }, { 158, -118, 32, "Aspect of the Eagle / Harpoon" } })
        h:Quiet({ size = 22, row = true, x = 104, y = -46, ring = "EdgeRound", color = { 0.62, 0.5, 0.32, 1 }, round = true, keep = { "Aspect of the Turtle", "Exhilaration", "Survival of the Fittest" }, stop = { "Muzzle", "Intimidation", "Freezing Trap" } })
        h:CastBar({ x = 0, y = -182, w = 300, h = 14 })
    end,
}

--------------------------------------------------------------------------
-- On Tap (Brewmaster Monk)
-- A hanging pub sign with your health on the top plank and Stagger under it,
-- so you see both at once. The keg below is Purifying Brew. Brews to its
-- left, attacks to its right, and Shuffle runs out along the bottom of the
-- sign.
--------------------------------------------------------------------------

K.designs[268] = {
    key = "ONTAP", name = "On Tap", resources = { HEALTH = true, STAGGER = true },
    build = function(h)
        h:Bar({ name = "Health", resource = "HEALTH", x = 0, y = -83, w = 208, h = 21, percent = true, from = { 0.05, 0.28, 0.12, 1 }, to = { 0.40, 0.90, 0.52, 1 }, number = { 0.95, 1, 0.92, 1 }, numberSize = 28 })
        h:Bar({ name = "Stagger", resource = "STAGGER", x = 0, y = -120, w = 208, h = 21, percent = true, from = { 0.5, 0.16, 0.04, 1 }, to = { 1, 0.62, 0.24, 1 }, number = { 1, 0.96, 0.88, 1 }, numberSize = 28 })
        h:Frame({ name = "The top plank", art = "WoodBoards", x = 0, y = -83, w = 208, h = 21 })
        h:Frame({ name = "The lower plank", art = "WoodBoards", x = 0, y = -120, w = 208, h = 21 })
        h:Timed({ spell = 215479, bar = { x = 0, y = -57, w = 200, h = 6, back = true, from = { 0.42, 0.3, 0.14 }, to = { 0.95, 0.8, 0.5 }, edge = { 0.42, 0.32, 0.2 } } })
        local ring = "PaintBranches"
        h:Buttons({ ring = ring,
            { 0, -165, 40, 119582, stacks = true, loud = true, ring = "PaintVines" },
            { -53, -162, 36, "Celestial Brew / Celestial Infusion", ring = "PaintVines" }, { 53, -162, 36, 121253, stacks = true, loud = true },
            { -99, -160, 32, 115203, ring = "PaintVines" }, { 99, -160, 32, 205523 },
            { -140, -156, 30, "Black Ox Brew", ring = "PaintVines" }, { 140, -156, 30, "Breath of Fire" },
            { 177, -146, 28, "Invoke Niuzao, the Black Ox / Exploding Keg", loud = true } })
        h:Proc({ x = -27, y = -24, size = 42, round = true, ring = ring, glow = K.AMBER }, 196736)
        h:Proc({ x = 27, y = -24, size = 42, round = true, ring = ring, glow = K.AMBER, stacks = true }, 383785)
        h:Quiet({ size = 22, row = true, x = 95, y = -11, ring = "EdgeBevel", color = { 0.6, 0.46, 0.28, 1 }, keep = { "Diffuse Magic", "Expel Harm", "Vivify" }, stop = { "Spear Hand Strike", "Leg Sweep", "Paralysis" } })
        h:CastBar({ x = 0, y = -209, w = 300, h = 14 })
    end,
}

--------------------------------------------------------------------------
-- Lotus Pond (Mistweaver Monk)
-- A lotus for everyone in your party. Renewing Mist opens it, and it dims
-- when the mist is gone, with Enveloping Mist beside it. Mana is the water,
-- held in carved jade.
--------------------------------------------------------------------------

K.designs[270] = {
    key = "TEAHOUSE", name = "Lotus Pond", resources = { MANA = true },
    build = function(h)
        h:Friends({ x = 0, y = -68, gap = 68, size = 26, ring = "Vines", spells = { 119611, 124682 } })
        h:Bar({ name = "Mana", resource = "MANA", x = 0, y = -122, w = 204, h = 18, percent = true, from = { 0.03, 0.26, 0.26, 1 }, to = { 0.36, 0.95, 0.80, 1 }, number = { 0.94, 1, 0.98, 1 }, numberSize = 26 })
        h:Frame({ name = "The jade", art = "StoneGuardJade", x = 0, y = -122, w = 204, h = 18 })
        local ring = "PaintVines"
        h:Buttons({ ring = ring,
            { 0, -168, 46, 115151, stacks = true, loud = true },
            { -55, -166, 38, 107428, loud = true }, { 55, -166, 38, 116680 },
            { -103, -162, 34, 116849 }, { 103, -162, 34, "Invoke Yu'lon, the Jade Serpent / Invoke Chi-Ji, the Red Crane", loud = true },
            { -146, -156, 30, 443028 }, { 146, -156, 30, "Revival / Restoral", loud = true } })
        h:Proc({ x = -26, y = -26, size = 42, round = true, ring = ring, glow = { 0.4, 1, 0.7, 1 }, stacks = true }, 116645)
        h:Proc({ x = 27, y = -26, size = 40, round = true, ring = ring, glow = K.AMBER }, 443294)
        h:Quiet({ size = 22, row = true, x = 80, y = -39, ring = "EdgeRound", color = { 0.36, 0.62, 0.52, 1 }, round = true, keep = { "Fortifying Brew", "Diffuse Magic" }, stop = { "Detox", "Leg Sweep" } })
        h:CastBar({ x = 0, y = -216, w = 300, h = 14 })
    end,
}

--------------------------------------------------------------------------
-- The Risen Sun (Holy Paladin)
-- Holy Power is one tight sunrise over your head. Holy Shock is the
-- brightest thing under you, and your lights on everyone else stand between:
-- Beacon and Eternal Flame, with their time left.
--------------------------------------------------------------------------

K.designs[65] = {
    key = "RISENSUN", name = "The Risen Sun", resources = { HOLY_POWER = true, MANA = true },
    build = function(h)
        h:Pips({ name = "Holy Power", resource = "HOLY_POWER", set = "PAINT_PALADIN_SUNBURST", x = 0, y = -16, size = 46, spots = Row(5, 43, -4) })
        h:Friends({ x = 0, y = -69, gap = 66, size = 23, ring = "Gold", spells = { { 156322, 461432 }, { 53563, 156910, 200025, 1244893 } } })
        h:Bar({ name = "Mana", resource = "MANA", x = 0, y = -122, w = 214, h = 17, percent = true, from = { 0.42, 0.26, 0.05, 1 }, to = { 1, 0.84, 0.44, 1 }, number = { 1, 0.98, 0.9, 1 }, numberSize = 26 })
        h:Frame({ name = "The bronze", art = "MetalBronze", x = 0, y = -122, w = 214, h = 17 })
        local ring = "PaintGold"
        h:Buttons({ ring = ring,
            { 0, -170, 46, 20473, stacks = true, loud = true },
            { -56, -168, 38, 275773 }, { 56, -168, 38, "Divine Toll / Crusader Strike" },
            { -105, -164, 34, "Holy Prism / Barrier of Faith / Holy Light" }, { 105, -164, 34, "Avenging Wrath / Avenging Crusader / Consecration", loud = true },
            { -149, -158, 30, "Lay on Hands" }, { 149, -158, 30, "Aura Mastery" } })
        h:Proc({ x = -132, y = -32, size = 34, round = true, ring = ring, glow = { 1, 0.9, 0.5, 1 }, stacks = true }, 53576)
        h:Proc({ x = 132, y = -32, size = 34, round = true, ring = ring, glow = { 1, 0.8, 0.9, 1 } }, 223817)
        h:Quiet({ size = 22, x = 180, y = -110, ring = "EdgeCut", color = { 0.72, 0.6, 0.34, 1 }, keep = { "Divine Protection", "Divine Shield" }, stop = { "Cleanse", "Hammer of Justice" } })
        h:CastBar({ x = 0, y = -220, w = 300, h = 14 })
    end,
}

--------------------------------------------------------------------------
-- The Light Holds (Protection Paladin)
-- Three panes of colored glass in gold frames: your health between Shield of
-- the Righteous and Consecration, each draining as its time runs out. A dark
-- pane is what to fix next. Holy Power sits in one row above them.
--------------------------------------------------------------------------

K.designs[66] = {
    key = "LIGHTWINDOW", name = "The Light Holds", resources = { HOLY_POWER = true, HEALTH = true },
    build = function(h)
        h:Pips({ name = "Holy Power", resource = "HOLY_POWER", set = "PAINT_PALADIN_SUNBURST", x = 0, y = -63, size = 46, spots = Row(5, 42, 0) })
        h:Timed({ spell = 132403, bar = { x = -46, y = -142, w = 22, h = 74, upright = true, back = true, number = 15, from = { 0.5, 0.24, 0.02 }, to = { 1, 0.84, 0.36 }, edge = { 0.3, 0.22, 0.1 } } })
        h:Bar({ name = "Health", resource = "HEALTH", x = 0, y = -142, w = 26, h = 84, upright = true, percent = true, from = { 0.36, 0.02, 0.05, 1 }, to = { 0.98, 0.25, 0.25, 1 }, number = { 1, 0.95, 0.92, 1 }, numberSize = 17 })
        h:Timed({ totem = 1, bar = { x = 46, y = -142, w = 22, h = 74, upright = true, back = true, number = 15, from = { 0.22, 0.10, 0.44 }, to = { 0.74, 0.55, 1 }, edge = { 0.3, 0.22, 0.1 } } })
        h:Frame({ name = "The left pane", art = "MetalGold", x = -46, y = -142, w = 22, h = 74, upright = true })
        h:Frame({ name = "The middle pane", art = "MetalGold", x = 0, y = -142, w = 26, h = 84, upright = true })
        h:Frame({ name = "The right pane", art = "MetalGold", x = 46, y = -142, w = 22, h = 74, upright = true })
        local ring = "PaintGold"
        h:Buttons({ ring = ring,
            { -96, -112, 42, 31935, loud = true }, { 96, -112, 42, 275779, stacks = true },
            { -96, -162, 36, 53600, loud = true }, { 96, -162, 36, "Consecration" },
            { -146, -104, 34, 375576, loud = true }, { 146, -104, 34, "Blessed Hammer / Hammer of the Righteous", stacks = true },
            { -143, -148, 32, 31884, loud = true }, { 143, -148, 32, 432459 } })
        h:Proc({ x = 0, y = -16, size = 38, round = true, ring = ring, glow = K.AMBER, stacks = true }, 321136)
        h:Quiet({ size = 22, row = true, x = 112, y = -28, ring = "EdgeCut", color = { 0.72, 0.6, 0.34, 1 }, keep = { "Ardent Defender", "Guardian of Ancient Kings", "Lay on Hands" }, stop = { "Rebuke", "Hammer of Justice", "Blinding Light" } })
        h:CastBar({ x = 0, y = -218, w = 300, h = 14 })
    end,
}

--------------------------------------------------------------------------
-- Two Hands (Discipline Priest)
-- Holy work hangs on the left of the priest line and shadow on the right,
-- with Penance between them. Atonement counts down on everyone in your
-- party, and Shadow Word: Pain on your enemy.
--------------------------------------------------------------------------

K.designs[256] = {
    key = "TWOHANDS", name = "Two Hands", resources = { MANA = true },
    build = function(h)
        h:Picture({ name = "The line", atlas = "Artifacts-Priest-Header", x = 0, y = -121, w = 360, h = 50, strata = "LOW" })
        h:Friends({ x = 0, y = -81, gap = 58, size = 32, ring = "Gold", spells = { 194384 } })
        h:Buttons({
            { 0, -144, 50, 47540, stacks = true, loud = true, ring = "PaintStone" },
            { -58, -141, 42, 194509, stacks = true, loud = true, ring = "PaintGold" }, { 58, -141, 42, 8092, stacks = true, ring = "PaintObsidian" },
            { -109, -136, 36, 17, ring = "PaintGold" }, { 109, -136, 36, "Shadow Word: Death / Shadow Word: Pain", ring = "PaintObsidian" },
            { -154, -128, 32, 472433, loud = true, ring = "PaintGold" }, { 154, -128, 32, "Ultimate Penitence / Halo / Divine Star / Smite", loud = true, ring = "PaintObsidian" },
            { -170, -93, 28, 33206, ring = "PaintGold" }, { 170, -93, 28, "Power Word: Barrier", ring = "PaintObsidian" } })
        h:Timed({ unit = "target", spell = { 589, 204213 }, icon = 589, x = 2, y = -32, size = 36, ring = "Obsidian", ghost = true })
        h:Bar({ name = "Mana", resource = "MANA", x = 0, y = -178, w = 220, h = 9, percent = true, from = { 0.20, 0.30, 0.56, 1 }, to = { 0.82, 0.93, 1, 1 }, edge = { 0.6, 0.64, 0.76, 1 } })
        local ring = "PaintGold"
        h:Proc({ x = -49, y = -32, size = 40, round = true, ring = ring, glow = { 1, 0.9, 0.5, 1 }, stacks = true }, 114255)
        ring = "PaintObsidian"
        h:Proc({ x = 50, y = -32, size = 40, round = true, ring = ring, glow = { 0.7, 0.4, 1, 1 } }, 1253590)
        h:Quiet({ size = 22, row = true, x = 103, y = -20, ring = "EdgeLine", color = { 0.62, 0.62, 0.72, 1 }, keep = { "Desperate Prayer", "Fade" }, stop = { "Purify", "Psychic Scream" } })
        h:CastBar({ x = 0, y = -202, w = 300, h = 14 })
    end,
}

--------------------------------------------------------------------------
-- The Watcher (Shadow Priest)
-- Something under you is watching. Insanity runs through its carved frame,
-- and it opens its eye while you are in Voidform. The three things you keep
-- on your enemy count down in a row.
--------------------------------------------------------------------------

K.designs[258] = {
    key = "HORROR", name = "The Watcher", resources = { INSANITY = true },
    build = function(h)
        h:Timed({ spell = { 228264, 194249, 228260 }, lit = { file = 3209590, x = 0, y = -78, w = 116, h = 58, color = { 0.9, 0.55, 1 } }, bar = { x = 0, y = -42, w = 100, h = 4, back = false, from = { 0.6, 0.2, 0.9 }, to = { 1, 0.6, 1 } } })
        h:Bar({ name = "Insanity", resource = "INSANITY", x = 0, y = -114, w = 186, h = 24, from = { 0.18, 0.04, 0.30, 1 }, to = { 0.78, 0.42, 1, 1 }, number = { 0.98, 0.92, 1, 1 }, numberSize = 30 })
        h:Frame({ name = "The horror", art = "NZoth", x = 0, y = -114, w = 186, h = 24 })
        -- Vampiric Touch, Shadow Word: Pain, Shadow Word: Madness.
        for i, c in ipairs({ 34914, 589, 335467 }) do
            h:Timed({ unit = "target", spell = c, x = (i - 2) * 46, y = -15, size = 34, ring = "Obsidian", ghost = true })
        end
        local ring = "PaintObsidian"
        h:Buttons({ ring = ring,
            { 0, -167, 48, 335467, loud = true },
            { -57, -164, 40, 8092, stacks = true, loud = true }, { 57, -164, 40, "Void Torrent / Shadow Crash" },
            { -106, -158, 36, "Tentacle Slam / Shadow Crash", stacks = true }, { 106, -158, 36, "Shadow Word: Death" },
            { -150, -150, 32, 228260, loud = true }, { 150, -150, 32, "Halo / Power Infusion" } })
        h:Proc({ x = -92, y = -15, size = 38, round = true, ring = ring, glow = { 0.7, 0.4, 1, 1 }, stacks = true }, 373202)
        h:Proc({ x = 92, y = -15, size = 38, round = true, ring = ring, glow = { 0.7, 0.4, 1, 1 } }, 375888)
        h:Quiet({ size = 22, row = true, x = 101, y = -78, ring = "EdgeCut", color = { 0.54, 0.4, 0.72, 1 }, keep = { "Dispersion", "Desperate Prayer", "Vampiric Embrace" }, stop = { "Silence", "Psychic Scream", "Mass Dispel" } })
        h:CastBar({ x = 0, y = -216, w = 300, h = 14 })
    end,
}

--------------------------------------------------------------------------
-- The Poisoner (Assassination Rogue)
-- Three flasks on a shelf: Garrote, Rupture and your poison, each draining
-- as it wears off on your enemy. Your venom, in one row of vials, is under
-- them, and Energy is the shelf they stand on.
--------------------------------------------------------------------------

K.designs[259] = {
    key = "POISONSHELF", name = "The Poisoner", resources = { COMBO_POINTS = true, ENERGY = true },
    build = function(h)
        for i, c in ipairs({ { 703, 703 }, { 1943, 1943 }, { { 2818, 8680, 383414 }, 2823 } }) do
            local x = (i - 2) * 58
            h:Timed({ unit = "target", spell = c[1], icon = c[2], x = x, y = 36 - 78 - 38, size = 26, ring = "Obsidian", ghost = true,
                bar = { x = x + 27, y = -78, w = 9, h = 40, upright = true, back = true, from = { 0.08, 0.3, 0.06 }, to = { 0.6, 1, 0.35 }, edge = { 0.34, 0.44, 0.3 } } })
        end
        h:Bar({ name = "Energy", resource = "ENERGY", x = 0, y = -108, w = 236, h = 12, from = { 0.24, 0.18, 0.04, 1 }, to = { 0.86, 0.78, 0.34, 1 }, edge = { 0.46, 0.36, 0.2, 1 }, number = { 1, 0.98, 0.88, 1 }, numberSize = 24 })
        h:Pips({ name = "Combo Points", resource = "COMBO_POINTS", set = "PAINT_ROGUE_VIAL", x = 0, y = -134, size = 48, layouts = { Row(5, 36, 0), Row(6, 36, 0), Row(7, 33, 0) } })
        local ring = "PaintObsidian"
        h:Buttons({ ring = ring,
            { 0, -168, 30, 32645, loud = true },
            { -154, -124, 42, 360194, loud = true }, { 154, -124, 42, 385627, loud = true },
            { -140, -166, 32, 703 }, { 140, -166, 32, "Crimson Tempest / Thistle Tea", stacks = true } })
        h:Proc({ x = -24, y = -28, size = 42, round = true, ring = ring, glow = { 0.6, 1, 0.4, 1 } }, 328085)
        h:Proc({ x = 27, y = -28, size = 38, round = true, ring = ring, glow = { 0.6, 1, 0.4, 1 }, stacks = true }, 394095)
        h:Quiet({ size = 22, row = true, x = 92, y = -15, ring = "EdgeCut", color = { 0.42, 0.58, 0.42, 1 }, keep = { "Cloak of Shadows", "Evasion", "Crimson Vial" }, stop = { "Kick", "Kidney Shot", "Blind" } })
        h:CastBar({ x = 0, y = -206, w = 300, h = 14 })
    end,
}

--------------------------------------------------------------------------
-- Dead Man's Map (Outlaw Rogue)
-- A treasure map: your Energy is the trail, and at the X you are full. Under
-- it your combo points in one row of crossed sabres, and Between the Eyes in
-- the middle. Roll the Bones and Blade Flurry each run out in a bar of their
-- own.
--------------------------------------------------------------------------

K.designs[260] = {
    key = "DEADMANSMAP", name = "Dead Man's Map", resources = { COMBO_POINTS = true, ENERGY = true },
    build = function(h)
        -- The Energy shines through the dashes of the trail.
        h:Bar({ name = "Energy", resource = "ENERGY", x = 0, y = -75, w = 240, h = 36, from = { 1, 0.62, 0.12, 1 }, to = { 1, 0.95, 0.45, 1 } })
        h:Frame({ name = "The map", art = "Map", x = 0, y = -75, w = 240, h = 36 })
        h:Pips({ name = "Combo Points", resource = "COMBO_POINTS", set = "PAINT_LOOK_CROSSEDSABRES", x = 0, y = -120, size = 42, layouts = { Row(5, 42, 0), Row(6, 40, 0), Row(7, 36, 0) } })
        for i, c in ipairs({ { 1214909, -86 }, { 13877, 86 } }) do
            h:Timed({ spell = i == 1 and { 1214909, 315508, 1214933, 1214934, 1214935, 1214937 } or 13877, bar = { x = c[2], y = -140, w = 120, h = 5, back = true, from = { 0.5, 0.12, 0.05 }, to = { 1, 0.6, 0.2 }, edge = { 0.36, 0.24, 0.12 } } })
        end
        local ring = "PaintGold"
        h:Buttons({ ring = ring,
            { 0, -172, 38, 315341, loud = true },
            { -50, -171, 36, 1214909, loud = true }, { 50, -171, 36, 13877 },
            { -97, -169, 34, 13750, loud = true }, { 97, -169, 34, "Killing Spree / Coup de Grace / Keep It Rolling" },
            { -141, -166, 30, 271877 }, { 141, -166, 30, 185763 } })
        h:Proc({ x = -27, y = -20, size = 42, round = true, ring = ring, glow = K.AMBER }, "Opportunity")
        h:Proc({ x = 29, y = -20, size = 40, round = true, ring = ring, glow = K.AMBER }, 256170)
        h:Quiet({ size = 22, row = true, x = 97, y = -20, ring = "EdgeRound", color = { 0.64, 0.5, 0.3, 1 }, round = true, keep = { "Cloak of Shadows", "Evasion", "Crimson Vial" }, stop = { "Kick", "Between the Eyes", "Blind" } })
        h:CastBar({ x = 0, y = -216, w = 300, h = 14 })
    end,
}

--------------------------------------------------------------------------
-- The Last Wall (Protection Warrior)
-- Four walls, one behind the other: health, Shield Block, Ignore Pain and
-- Rage. The dark one is the one that is down. Shield Slam is the boss in the
-- middle.
--------------------------------------------------------------------------

K.designs[73] = {
    key = "LASTWALL", name = "The Last Wall", resources = { HEALTH = true, RAGE = true },
    build = function(h)
        h:Bar({ name = "Health", resource = "HEALTH", x = 0, y = -68, w = 214, h = 21, percent = true, from = { 0.32, 0.03, 0.03, 1 }, to = { 0.92, 0.24, 0.18, 1 }, number = { 1, 0.95, 0.92, 1 }, numberSize = 28 })
        h:Frame({ name = "The iron", art = "MetalEternium", x = 0, y = -68, w = 214, h = 21 })
        h:Timed({ spell = 132404, bar = { x = 0, y = -95, w = 184, h = 13, back = true, number = 14, from = { 0.12, 0.22, 0.4 }, to = { 0.6, 0.8, 1 }, edge = { 0.46, 0.5, 0.6 } } })
        h:Timed({ spell = 190456, bar = { x = 0, y = -113, w = 154, h = 13, back = true, number = 14, from = { 0.42, 0.26, 0.05 }, to = { 1, 0.8, 0.36 }, edge = { 0.56, 0.48, 0.34 } } })
        h:Bar({ name = "Rage", resource = "RAGE", x = 0, y = -129, w = 124, h = 13, from = { 0.42, 0.02, 0.02, 1 }, to = { 1, 0.28, 0.16, 1 }, edge = { 0.58, 0.36, 0.32, 1 }, number = { 1, 0.95, 0.9, 1 }, numberSize = 25 })
        local ring = "PaintStone"
        h:Buttons({ ring = ring,
            { 0, -165, 44, 23922, loud = true },
            { -53, -162, 36, 6343 }, { 53, -162, 36, 6572 },
            { -96, -141, 34, 2565, stacks = true, loud = true }, { 96, -141, 34, 190456 },
            { -134, -109, 32, 107574, loud = true }, { 134, -109, 32, "Demolish / Ravager / Shield Charge" } })
        h:Proc({ x = 0, y = -22, size = 42, round = true, ring = ring, glow = { 1, 0.5, 0.3, 1 }, stacks = true }, 386477)
        h:Quiet({ size = 22, row = true, x = 68, y = -36, ring = "EdgeBevel", color = { 0.6, 0.6, 0.64, 1 }, keep = { "Shield Wall", "Last Stand", "Spell Reflection" }, stop = { "Pummel", "Shockwave", "Storm Bolt" } })
        h:CastBar({ x = 0, y = -212, w = 289, h = 14 })
    end,
}

