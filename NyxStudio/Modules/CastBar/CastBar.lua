-- NyxStudio/Modules/CastBar/CastBar.lua
-- Last updated: December 28, 2026 11:30pm Pacific
--
-- The player cast bar: a fill that grows forward, in reverse or outward
-- from the center, in one color or a two-color gradient, a round spell
-- icon with a tinted ring at the middle of the bar, one or two sparks, an
-- optional 3D model background and an optional 2D art layer. Reads the
-- player's cast and channel state from the game and animates the bar
-- while a cast is in progress. Also holds the bar's default settings and
-- its ElvUI look.

local ADDON_NAME, NS = ...
local AV = NS.AV
local AC = NS:Module("castbar")

local UNIT = "player"

-- Returns true when v is a value the game hides from addons right now.
-- A hidden value is never compared or used in math, so v is only passed
-- to type() and issecretvalue.
local function IsHidden(v)
    if type(v) == "nil" or type(issecretvalue) ~= "function" then return false end
    local ok, hidden = pcall(issecretvalue, v)
    return ok and hidden == true
end

local CastBar = {}
AC.CastBar = CastBar

-- The sample spell shown by the preview cast and by test values: one per
-- class, picked by the character's class (the owner's picks, November 18,
-- 2026). Lightning Bolt is used when the class can't be read. The spell's
-- name comes from the game, so it shows in the game's language; the
-- English name is kept for when the game can't give it.
AC.SAMPLE_NAME = "Lightning Bolt"
AC.SAMPLE_SPELL_ID = 188196
AC.CLASS_SAMPLES = {
    WARRIOR     = { id = 227847, name = "Bladestorm" },
    PALADIN     = { id = 19750,  name = "Flash of Light" },
    HUNTER      = { id = 1515,   name = "Tame Beast" },
    ROGUE       = { id = 1804,   name = "Pick Lock" },
    PRIEST      = { id = 2006,   name = "Resurrection" },
    DEATHKNIGHT = { id = 42650,  name = "Army of the Dead" },
    SHAMAN      = { id = 188196, name = "Lightning Bolt" },
    MAGE        = { id = 133,    name = "Fireball" },
    WARLOCK     = { id = 686,    name = "Shadow Bolt" },
    MONK        = { id = 117952, name = "Crackling Jade Lightning" },
    DRUID       = { id = 8936,   name = "Regrowth" },
    DEMONHUNTER = { id = 198013, name = "Eye Beam" },
    EVOKER      = { id = 357208, name = "Fire Breath" },
}
-- The question mark icon, used when the sample spell's icon can't be read.
AC.FALLBACK_ICON = 134400

-- Returns the sample spell for the character's class: its spell ID and
-- its English name.
function AC.SampleSpell()
    local classFile
    if type(UnitClass) == "function" then
        local ok, _, file = pcall(UnitClass, "player")
        if ok then classFile = file end
    end
    local s = classFile and AC.CLASS_SAMPLES[classFile]
    if s then return s.id, s.name end
    return AC.SAMPLE_SPELL_ID, AC.SAMPLE_NAME
end

-- Returns the sample spell's name, in the game's language when it can be
-- read.
function AC.SampleName()
    local id, name = AC.SampleSpell()
    if C_Spell and C_Spell.GetSpellName then
        local ok, n = pcall(C_Spell.GetSpellName, id)
        if ok and type(n) == "string" and n ~= "" then return n end
    end
    return name
end

-- Returns the sample spell's icon, or the question mark icon.
function AC.SampleIcon()
    if C_Spell and C_Spell.GetSpellTexture then
        local ok, tex = pcall(C_Spell.GetSpellTexture, (AC.SampleSpell()))
        if ok and tex then return tex end
    end
    return AC.FALLBACK_ICON
end

-- The spell icon's size: cfg.castIconSize, ICON_SIZE unless changed.
-- The ring always keeps its fit to the icon.
AC.ICON_SIZE = 36
AC.ICON_SIZE_MIN, AC.ICON_SIZE_MAX = 12, 96
-- The ring for each icon shape (AV.ICON_RINGS in Shared/BarFrames.lua,
-- shared with the tracker bars' icons).
AC.RINGS = AV.ICON_RINGS
-- The mask that crops the spell icon (and a round border) to a circle.
AC.ICON_MASK = "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask"
-- The thickest border the Icon and Text tab offers.
AC.BORDER_MAX = 6
-- How much of each edge a square icon trims off, hiding the icon's own
-- rim.
AC.SQUARE_CROP = 0.07
AC.SPARK_TEXTURE = "Interface\\CastingBar\\UI-CastingBar-Spark"

--------------------------------------------------------------------------
-- Default settings
--------------------------------------------------------------------------

-- Returns a new settings table holding the default value of every cast
-- bar setting.
function AC.CreateDefaultCastBarConfig()
    return {
        enabled = true,
        point = "CENTER", relativePoint = "CENTER", x = 0, y = -260,

        -- anchorFrameName is the name of the frame the bar is attached to;
        -- nil attaches it to the screen. xFrac and yFrac hold the offset as
        -- a fraction of that frame's size, so a layout carries over to
        -- another resolution or UI scale. They start nil and are worked
        -- out from x and y the first time the settings are applied.
        anchorFrameName = nil,
        xFrac = nil,
        yFrac = nil,

        width = 240, height = 26,
        orientation = "HORIZONTAL", -- "HORIZONTAL" | "VERTICAL"
        growth = "FORWARD",         -- "FORWARD" | "REVERSE" | "CENTER"
        -- Whether the bar ignores the mouse and hides outside a cast. Move
        -- mode unlocks it; it is locked again at every login.
        locked = true,
        showIcon = true,
        -- "ROUND" (cropped to a circle) or "SQUARE".
        iconShape = "ROUND",
        showRing = true,
        -- The round ring's art: "DEFAULT" (NyxStudio's ring) or a relic
        -- ring ("Arcane", "Fire", ...; AV.RELIC_RINGS), and the ring's
        -- glow: "NONE", "GLOW" or "PULSE" (AV.NewRingGlow).
        ringArt = "DEFAULT",
        ringGlow = "NONE",
        -- The glow's color: with glowMatch on it takes the bar's fill
        -- color (AC.GlowRGB); off, glowColor.
        glowMatch = true,
        glowColor = { 1, 1, 1, 1 },
        -- Where the icon sits: "MIDDLE" (the middle of the bar), "START"
        -- (the left end, or the bottom end of a vertical bar) or "END"
        -- (the right end, or the top end).
        iconPosition = "MIDDLE",
        -- The icon's size in pixels (its ring fits itself to it).
        castIconSize = 36,

        -- The ring's tint. White leaves the ring texture's own colors.
        ringColor = { 1, 1, 1, 1 },
        -- Match the bar: the ring and the icon's border take the bar's
        -- color (AC.BarRGB).
        ringMatch = false,
        borderMatch = false,
        -- A solid border around the icon, in the icon's shape, borderSize
        -- pixels thick.
        showBorder = false,
        borderSize = 2,
        borderColor = { 0, 0, 0, 1 },

        showSpellName = true,
        showTime = true,
        -- Whether spells with no cast time show on the bar, full, for the
        -- length of the global cooldown.
        showInstant = true,
        -- An instant cast shows only the spell icon (and its ring), not
        -- the bar. Without the icon on, the whole bar shows.
        instantIconOnly = true,
        -- Where the spell's name shows beside an icon-only instant cast:
        -- "ABOVE", "BELOW", "LEFT", "RIGHT" or "NONE".
        instantNamePos = "ABOVE",
        -- Its font size and color.
        instantNameSize = 12,
        instantNameColor = { 1, 1, 1, 1 },
        -- What it draws in front of: "BAR" (the same layer as the bar),
        -- "HIGH" or "TOOLTIP" (above everything), whatever the bar's own
        -- layer is.
        instantNameLayer = "BAR",
        -- Instant casts never shown: spells by ID (instantHidden[id] =
        -- true), and whole kinds of spell.
        instantHidden = {},
        instantHideMounts = false,
        instantHideGeneral = false,
        instantHideOffGCD = false,
        instantHideGlide = true,
        -- Items you use (potions, healthstones, food, on-use trinkets and
        -- other items with a use) show as instant casts too.
        instantShowConsumables = false,
        sparkEnabled = true,
        -- Lines across an empowered cast (Evoker) where each stage starts.
        showEmpowerStages = true,
        -- How a channeled spell fills a bar that grows from the center:
        -- "OUT" from the middle out (like a cast), "SHRINK" starting full
        -- and emptying toward the middle, "EDGES" from both ends inward.
        channelCenterMode = "SHRINK",
        -- How a channeled spell fills a bar that grows forward or in
        -- reverse: "DRAIN" starting full and emptying back toward where
        -- the bar starts (the game's own cast bar does this), "FILL"
        -- filling like a cast.
        channelFill = "DRAIN",
        -- On an empowered cast the fill takes the color of the stage you
        -- have reached (stageColor1 to stageColor4); before stage 1 it
        -- keeps the normal fill colors.
        stageColorsOn = true,
        -- "WHOLE": the whole fill takes the stage reached's color.
        -- "SECTIONS": each stage's part of the fill keeps its own color.
        stageColorMode = "SECTIONS",
        stageColor1 = { 0.35, 0.75, 1, 1 },
        stageColor2 = { 0.35, 1, 0.55, 1 },
        stageColor3 = { 1, 0.85, 0.25, 1 },
        stageColor4 = { 1, 0.45, 0.25, 1 },
        -- The stage reached, as a big number on the spell icon.
        showStageNumber = true,
        -- A picture (an art setting, like fillArt) drawn over each stage's
        -- part of the fill, or nil for none. Before December 3, 2026 this
        -- was a Nyx fill's name; those are taken off at load.
        stageArt1 = nil, stageArt2 = nil, stageArt3 = nil, stageArt4 = nil,
        -- When the spark shows while sparkEnabled is on: "ALWAYS",
        -- "NEVER", "FULL_ONLY", "EMPTY_ONLY" or "HIDE_EMPTY" (see
        -- AC.ComputeSparkVisible).
        sparkShowMode = "ALWAYS",
        -- The spark at the fill's leading edge (with center growth, the
        -- right or top one): "NORMAL" or "THICK" (twice as thick; its
        -- length always matches the bar), and its tint. White leaves the
        -- spark texture's own colors.
        sparkSize = "NORMAL",
        sparkColor = { 1, 1, 1, 1 },
        -- The second spark, shown only with center growth: the left or
        -- bottom edge.
        spark2Size = "NORMAL",
        spark2Color = { 1, 1, 1, 1 },
        -- The lag zone: the part of the cast covered by your latency,
        -- where the next spell can already be queued. lagPlacement is
        -- "INSIDE" (within the bar) or "OUTSIDE" (sticking out past the
        -- bar's end). lagSide is "AUTO" (where the cast finishes, both ends
        -- with center growth), "LOW" (the left end, or the bottom of a
        -- vertical bar), "HIGH" (the right end, or the top) or "BOTH".
        showLag = true,
        lagColor = { 1, 0, 0, 0.5 },
        lagPlacement = "INSIDE",
        lagSide = "AUTO",
        fillColor = { 0.95, 0.75, 0.15, 1 },
        -- The direction of the blend: nil (along the bar), "HORIZONTAL" or
        -- "VERTICAL".
        fillGradientDir = nil,
        -- The gradient's second color, used while fillBlend is on.
        fillColor2 = { 0.95, 0.75, 0.15, 1 },
        fillBlend = false,
        notInterruptibleColor = { 0.6, 0.6, 0.6, 1 },
        failColor = { 0.85, 0.2, 0.2, 1 },
        -- A quick shake when a cast is cut short (interrupted, stunned,
        -- moved, cancelled, failed, or a channel stopped early), with the
        -- game's own cast bar shake. shakeStrength multiplies the game's 1
        -- to 2 pixel jolts: 1 (the game's), 2 or 4.
        shakeOnInterrupt = false,
        shakeStrength = 1,
        bgColor = { 0, 0, 0, 0.6 },         -- plain black, 60% solid (AV.DEFAULT_BAR_BG)

        -- 3D model background. kind "NONE" shows no model.
        model = {
            kind = "NONE",  -- "NONE" | "SPELLVISUAL" | "FILEID"
            id = 0,
            scale = 1,
            yaw = 0, pitch = 0, roll = 0,      -- degrees
            cameraDistance = 3,
            fov = 60,                          -- degrees
            alpha = 1,
            desaturate = false,
            loop = true,                       -- spell visuals: keep replaying
            fillMode = "NONE",                 -- "NONE" (static) | "REVEAL"
            -- Where the effect sits on the bar: how far the scene's center
            -- is moved from the bar's center, as a share of the bar's width
            -- and height (right and up), as far as the scene's edge
            -- (AV.BarOffsetLimit). See AV.PlaceBarScene.
            offsetX = 0,
            offsetY = 0,
        },

        -- Optional flat 2D texture or atlas layer (fields described in
        -- Shared/Art.lua), drawn under the fill and the 3D model like a
        -- background (the Background art). nil shows none.
        artLayer = nil,
        -- Optional 2D art over the fill and the 3D model (the Fill
        -- texture; the same table shape), and how it follows the cast:
        -- nil (Static: it always shows whole) or "REVEAL" (more of it
        -- shows as the cast fills).
        fillArt = nil,
        fillArtFill = nil,
        -- How solid the fill colour is, from AC.FILL_OPACITY_MIN to 1.
        fillOpacity = 1,
        -- The border round the bar (a style in Shared/BarFrames.lua) or
        -- nil for the thin edge; its size, and its colour or Match (the
        -- ring colour).
        edgeStyle = nil,
        edgeSize = AV.BORDER_SIZE_DEFAULT,
        edgeColor = { 1, 1, 1, 1 },
        edgeMatch = true,
    }
end

-- The game's interrupt shake (InterruptShakeAnim in the game's
-- CastingBarFrame.xml, 12.1.5): a still first step, then four jolts 0.05
-- seconds apart. Each is { x, y, duration, startDelay } in pixels and
-- seconds; the jolts add up to no move, so the bar ends where it started.
AC.SHAKE_STEPS = {
    { 0, 0, 0.1, 0 },
    { -1, 1, 0, 0.05 },
    { 1, -2, 0, 0.05 },
    { 1, 2, 0, 0.05 },
    { -1, -1, 0, 0.05 },
}
-- The strengths offered: the game's, twice it and four times it.
AC.SHAKE_STRENGTHS = { 1, 2, 4 }

-- The lag zone sides lagSide accepts.
AC.LAG_SIDES = { AUTO = true, LOW = true, HIGH = true, BOTH = true }

-- Returns v as a model offset: a number from -limit to limit (limit is 1
-- when left out; 0 when v is not a number).
function AC.ClampOffset(v, limit)
    limit = tonumber(limit) or 1
    return math.max(-limit, math.min(limit, tonumber(v) or 0))
end

-- Returns the farthest offsetX and offsetY of cfg's model: the offsets
-- that put the bar at the edge of its model scene.
function AC.OffsetLimits(cfg)
    return AV.BarOffsetLimit(math.max(1, tonumber(cfg and cfg.width) or 240), math.max(1, tonumber(cfg and cfg.height) or 26))
end

-- Fills in every setting cfg is missing from the defaults without
-- touching saved values. fillColor2 starts as a copy of the saved fill
-- color, so an existing bar keeps its look. Returns cfg.
function AC.FillDefaults(cfg)
    local defaults = AC.CreateDefaultCastBarConfig()
    if cfg.fillColor2 == nil and type(cfg.fillColor) == "table" then
        cfg.fillColor2 = { cfg.fillColor[1], cfg.fillColor[2], cfg.fillColor[3], cfg.fillColor[4] or 1 }
    end
    for k, v in pairs(defaults) do
        if cfg[k] == nil then cfg[k] = v end
    end
    if type(cfg.model) == "table" then
        for k, v in pairs(defaults.model) do
            if cfg.model[k] == nil then cfg.model[k] = v end
        end
        -- Any fill mode other than Static or Reveal loads as Reveal.
        if cfg.model.fillMode ~= "NONE" and cfg.model.fillMode ~= "REVEAL" then cfg.model.fillMode = "REVEAL" end
        -- Creature models are not offered; a saved one loads as no model.
        if cfg.model.kind == "CREATURE" then cfg.model.kind, cfg.model.id = "NONE", 0 end
        local limitX, limitY = AC.OffsetLimits(cfg)
        cfg.model.offsetX = AC.ClampOffset(cfg.model.offsetX, limitX)
        cfg.model.offsetY = AC.ClampOffset(cfg.model.offsetY, limitY)
        cfg.model.alpha = math.max(0, math.min(1, tonumber(cfg.model.alpha) or 1))
    end
    if cfg.lagPlacement ~= "OUTSIDE" then cfg.lagPlacement = "INSIDE" end
    if not AC.LAG_SIDES[cfg.lagSide] then cfg.lagSide = "AUTO" end
    -- The ElvUI look is one setting for every tool (NS:MatchElvUI).
    cfg.matchElvUI = nil
    -- Layer order was removed: the backdrop art is always behind.
    cfg.artLayerOrder = nil
    if cfg.fillGradientDir ~= "HORIZONTAL" and cfg.fillGradientDir ~= "VERTICAL" then cfg.fillGradientDir = nil end
    cfg.castIconSize = math.max(AC.ICON_SIZE_MIN, math.min(AC.ICON_SIZE_MAX, tonumber(cfg.castIconSize) or AC.ICON_SIZE))
    -- Settings from before castIconSize; the ring has a fixed fit.
    cfg.iconSize, cfg.ringScale, cfg.ringOffsetX, cfg.ringOffsetY = nil, nil, nil, nil
    if cfg.iconShape ~= "SQUARE" then cfg.iconShape = "ROUND" end
    cfg.ringArt = AV.CleanRingArt(cfg.ringArt)
    cfg.ringGlow = AV.CleanRingGlow(cfg.ringGlow)
    if cfg.glowMatch ~= false then cfg.glowMatch = true end
    if cfg.instantNameLayer ~= "HIGH" and cfg.instantNameLayer ~= "TOOLTIP" then cfg.instantNameLayer = "BAR" end
    cfg.ringMatch, cfg.borderMatch = cfg.ringMatch == true, cfg.borderMatch == true
    if type(cfg.glowColor) ~= "table" then cfg.glowColor = { 1, 1, 1, 1 } end
    -- Spark sizes are Normal or Thick; "LARGE" loads as Thick.
    if cfg.sparkSize == "LARGE" then cfg.sparkSize = "THICK" end
    if cfg.spark2Size == "LARGE" then cfg.spark2Size = "THICK" end
    if cfg.sparkSize ~= "THICK" then cfg.sparkSize = "NORMAL" end
    if cfg.spark2Size ~= "THICK" then cfg.spark2Size = "NORMAL" end
    cfg.borderSize = math.max(1, math.min(AC.BORDER_MAX, math.floor((tonumber(cfg.borderSize) or 2) + 0.5)))
    cfg.fillOpacity = math.max(AC.FILL_OPACITY_MIN, math.min(1, tonumber(cfg.fillOpacity) or 1))
    if cfg.fillArtFill ~= "REVEAL" then cfg.fillArtFill = nil end
    if cfg.animShapeFree ~= true then cfg.animShapeFree = nil end
    if cfg.fillArt ~= nil and type(cfg.fillArt) ~= "table" then cfg.fillArt = nil end
    -- A stage picture is an art setting; an old Nyx fill name goes.
    for i = 1, 4 do
        if type(cfg["stageArt" .. i]) ~= "table" then cfg["stageArt" .. i] = nil end
    end
    AV.FixBorderSettings(cfg)
    return cfg
end

-- The Cast Bar's art settings (AV.SweepBarArt takes a Nyx fill that no
-- longer ships off them).
AC.ART_FIELDS = { "fillArt", "artLayer", "stageArt1", "stageArt2", "stageArt3", "stageArt4" }

-- The least fill opacity offered, so the fill never disappears.
AC.FILL_OPACITY_MIN = 0.1

-- Returns the bar's background colour (r, g, b, a): bgColor.
function AC.BackgroundColor(cfg)
    local bg = cfg.bgColor or { 0, 0, 0, 0.5 }
    return bg[1] or 0, bg[2] or 0, bg[3] or 0, bg[4] or 0.5
end

--------------------------------------------------------------------------
-- Fill geometry
-- Turns a 0 to 1 progress fraction into the size and anchor of the fill
-- texture.
--------------------------------------------------------------------------

-- The point on the far side of each end of a bar.
local OPPOSITE = { LEFT = "RIGHT", RIGHT = "LEFT", TOP = "BOTTOM", BOTTOM = "TOP" }

-- Returns the ends of the bar (the points "LEFT", "RIGHT", "BOTTOM" or
-- "TOP") where the lag zone shows, one or two of them. side "AUTO" is the
-- end the fill finishes at, or both ends with center growth; "LOW" is the
-- left (bottom) end, "HIGH" the right (top) end, "BOTH" both.
function AC.LagEnds(orientation, growth, side)
    local vertical = orientation == "VERTICAL"
    local high, low = vertical and "TOP" or "RIGHT", vertical and "BOTTOM" or "LEFT"
    if side == "LOW" then return { low } end
    if side == "HIGH" then return { high } end
    if side == "BOTH" or growth == "CENTER" then return { high, low } end
    return { growth == "REVERSE" and low or high }
end

-- Returns the length of one lag zone: frac of the bar's length, or frac
-- of half of it with center growth.
function AC.LagLength(orientation, growth, w, h, frac)
    frac = math.max(0, math.min(1, tonumber(frac) or 0))
    return (orientation == "VERTICAL" and h or w) * frac * (growth == "CENTER" and 0.5 or 1)
end

-- Places the lag zone at each end from AC.LagEnds (t1 at the first, t2 at
-- the second), AC.LagLength long and as thick as the bar. placement
-- "OUTSIDE" puts each zone just past its end of the bar, like an
-- extension of it; anything else puts it inside the bar at that end.
-- Unused pieces, and both when frac is 0, hide.
function AC.PlaceLag(t1, t2, frame, orientation, growth, frac, placement, side)
    local w, h = frame:GetWidth(), frame:GetHeight()
    local vertical = orientation == "VERTICAL"
    local len = AC.LagLength(orientation, growth, w, h, frac)
    local ends = AC.LagEnds(orientation, growth, side)
    for i, t in ipairs({ t1, t2 }) do
        t:ClearAllPoints()
        local e = ends[i]
        if e and len >= 0.5 then
            if vertical then t:SetSize(w, len) else t:SetSize(len, h) end
            t:SetPoint(placement == "OUTSIDE" and OPPOSITE[e] or e, frame, e, 0, 0)
            t:Show()
        else
            t:Hide()
        end
    end
end

-- Returns your latency as a share (0 to 1) of a cast lasting durationMs:
-- the larger of home and world latency from GetNetStats.
function AC.LagFraction(durationMs)
    if not durationMs or durationMs <= 0 or not GetNetStats then return 0 end
    local ok, _, _, home, world = pcall(GetNetStats)
    if not ok then return 0 end
    local ms = math.max(tonumber(home) or 0, tonumber(world) or 0)
    return math.max(0, math.min(1, ms / durationMs))
end

-- The lag zone's share of the bar in previews.
AC.SAMPLE_LAG = 0.1

-- Sizes tex to pct of the frame along the bar's orientation and anchors
-- it to the edge (or the center) that the growth direction starts from.
-- w and h, when given, are the frame's size; otherwise it is read from
-- the frame.
function AC.ApplyFillGeometry(tex, frame, orientation, growth, pct, w, h)
    pct = math.max(0, math.min(1, pct or 0))
    if not (w and h) then w, h = frame:GetWidth(), frame:GetHeight() end
    tex:ClearAllPoints()

    if orientation == "VERTICAL" then
        tex:SetSize(w, math.max(0.5, h * pct))
        if growth == "REVERSE" then
            tex:SetPoint("TOP", frame, "TOP", 0, 0)
        elseif growth == "CENTER" then
            tex:SetPoint("CENTER", frame, "CENTER", 0, 0)
        else
            tex:SetPoint("BOTTOM", frame, "BOTTOM", 0, 0)
        end
    else
        tex:SetSize(math.max(0.5, w * pct), h)
        if growth == "REVERSE" then
            tex:SetPoint("RIGHT", frame, "RIGHT", 0, 0)
        elseif growth == "CENTER" then
            tex:SetPoint("CENTER", frame, "CENTER", 0, 0)
        else
            tex:SetPoint("LEFT", frame, "LEFT", 0, 0)
        end
    end
end

--------------------------------------------------------------------------
-- Fill colors
-- The fill is a white texture tinted with a gradient. A one-color fill is
-- a gradient whose two ends match, so every repaint replaces the last
-- gradient and nothing is left over from an earlier state.
--------------------------------------------------------------------------

-- Returns the two ends of the fill for a state: "NORMAL", "LOCKED" (the
-- cast cannot be interrupted) or "FAILED". Only NORMAL with fillBlend on
-- gives two different colors.
function AC.FillColors(cfg, state)
    local o = math.max(AC.FILL_OPACITY_MIN or 0.1, math.min(1, tonumber(cfg.fillOpacity) or 1))
    local function faded(c)
        if o >= 1 then return c end
        return { c[1], c[2], c[3], (c[4] or 1) * o }
    end
    if state == "LOCKED" then
        local c = faded(cfg.notInterruptibleColor or { 0.6, 0.6, 0.6, 1 })
        return c, c
    elseif state == "FAILED" then
        local c = faded(cfg.failColor or { 0.85, 0.2, 0.2, 1 })
        return c, c
    end
    local c1 = cfg.fillColor or { 0.95, 0.75, 0.15, 1 }
    if cfg.fillBlend then
        local c2 = cfg.fillColor2 or c1
        return faded(c1), faded({ c2[1], c2[2], c2[3], c1[4] or 1 })
    end
    c1 = faded(c1)
    return c1, c1
end

-- Returns a color object for CreateColor-style APIs from { r, g, b, a }.
local function ColorObject(c)
    local r, g, b, a = c[1] or 1, c[2] or 1, c[3] or 1, c[4] or 1
    if CreateColor then return CreateColor(r, g, b, a) end
    return { r = r, g = g, b = b, a = a }
end

-- Returns the direction the fill's blend runs for cfg: "HORIZONTAL" (left
-- to right) or "VERTICAL" (bottom to top). Without fillGradientDir it
-- runs along the bar.
function AC.GradientDir(cfg)
    if cfg.fillGradientDir == "HORIZONTAL" or cfg.fillGradientDir == "VERTICAL" then return cfg.fillGradientDir end
    return cfg.orientation == "VERTICAL" and "VERTICAL" or "HORIZONTAL"
end

-- Paints tex left to right (bottom to top when orientation is
-- "VERTICAL") from c1 to c2.
-- Falls back to a flat c1 when the game has no gradient call.
function AC.PaintGradient(tex, orientation, c1, c2)
    tex:SetColorTexture(1, 1, 1, 1)
    local dir = orientation == "VERTICAL" and "VERTICAL" or "HORIZONTAL"
    local ok = tex.SetGradient and pcall(tex.SetGradient, tex, dir, ColorObject(c1), ColorObject(c2 or c1))
    if not ok then
        tex:SetColorTexture(c1[1] or 1, c1[2] or 1, c1[3] or 1, c1[4] or 1)
    end
end

-- Whether a colour is white, and tinting a ring (Shared/BarFrames.lua).
AC.IsWhite = AV.IsWhite
AC.TintRing = AV.TintRing

--------------------------------------------------------------------------
-- Icon pieces
-- The spell icon in both shapes, a border and a ring for each shape. The
-- bar and the tab's preview both build and place them with these, so the
-- preview matches the bar. Only the pieces for the chosen shape show.
--------------------------------------------------------------------------

-- Creates the icon frame on parent and its pieces, stored on P:
-- iconFrame, icon (round), iconSquare, borderRound, borderSquare,
-- ringRound, ringSquare and ringGlow.
function AC.BuildIconPieces(P, parent)
    local iconFrame = CreateFrame("Frame", nil, parent)
    P.iconFrame = iconFrame
    P.ringGlow = AV.NewRingGlow(iconFrame)

    -- Borders sit behind the icon; the icon covers all but their edge.
    local borderRound = iconFrame:CreateTexture(nil, "BACKGROUND")
    local borderMask = iconFrame:CreateMaskTexture()
    borderMask:SetAllPoints(borderRound)
    pcall(borderMask.SetTexture, borderMask, AC.ICON_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    pcall(borderRound.AddMaskTexture, borderRound, borderMask)
    P.borderRound = borderRound
    P.borderSquare = iconFrame:CreateTexture(nil, "BACKGROUND")

    local icon = iconFrame:CreateTexture(nil, "ARTWORK", nil, 1)
    icon:SetAllPoints(iconFrame)
    local mask = iconFrame:CreateMaskTexture()
    mask:SetAllPoints(icon)
    pcall(mask.SetTexture, mask, AC.ICON_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    pcall(icon.AddMaskTexture, icon, mask)
    P.icon = icon

    local square = iconFrame:CreateTexture(nil, "ARTWORK", nil, 1)
    square:SetAllPoints(iconFrame)
    local c = AC.SQUARE_CROP
    square:SetTexCoord(c, 1 - c, c, 1 - c)
    P.iconSquare = square

    P.ringRound = iconFrame:CreateTexture(nil, "OVERLAY")
    pcall(P.ringRound.SetTexture, P.ringRound, AC.RINGS.ROUND.texture)
    P.ringSquare = iconFrame:CreateTexture(nil, "OVERLAY")
    pcall(P.ringSquare.SetTexture, P.ringSquare, AC.RINGS.SQUARE.texture)
    return P
end

-- Shows tex (a spell icon) in both icon shapes on P.
function AC.SetIconTexture(P, tex)
    pcall(P.icon.SetTexture, P.icon, tex)
    pcall(P.iconSquare.SetTexture, P.iconSquare, tex)
end

-- Places P's icon on frame by layout L (from AC.IconLayout) and shows the
-- icon, border and ring for cfg's shape and switches.
function AC.ApplyIconPieces(P, cfg, L, frame)
    local round = cfg.iconShape ~= "SQUARE"
    P.iconFrame:ClearAllPoints()
    P.iconFrame:SetSize(L.iconSize, L.iconSize)
    P.iconFrame:SetPoint("CENTER", frame, L.point, 0, 0)
    P.iconFrame:SetShown(cfg.showIcon and true or false)
    P.icon:SetShown(round)
    P.iconSquare:SetShown(not round)

    local bs = L.iconSize + 2 * (L.border or 0)
    local bc = cfg.borderMatch and { AC.BarRGB(cfg) } or cfg.borderColor or { 0, 0, 0, 1 }
    for _, b in ipairs({ P.borderRound, P.borderSquare }) do
        b:ClearAllPoints()
        b:SetSize(bs, bs)
        b:SetPoint("CENTER", P.iconFrame, "CENTER", 0, 0)
        b:SetColorTexture(bc[1] or 0, bc[2] or 0, bc[3] or 0, bc[4] or 1)
    end
    -- A relic ring is the border itself: no other border with it.
    local showBorder = (cfg.showBorder and (L.border or 0) > 0
        and not AV.RelicIsBorder(round, cfg.ringArt, cfg.showRing)) and true or false
    P.borderRound:SetShown(showBorder and round)
    P.borderSquare:SetShown(showBorder and not round)

    pcall(P.ringRound.SetTexture, P.ringRound, AC.RINGS.ROUND.texture)
    pcall(P.ringSquare.SetTexture, P.ringSquare, AC.RINGS.SQUARE.texture)
    for _, r in ipairs({ P.ringRound, P.ringSquare }) do
        r:ClearAllPoints()
        r:SetSize(L.ringSize, L.ringSize)
        r:SetPoint("CENTER", P.iconFrame, "CENTER", L.ringX, L.ringY)
    end
    -- Any other ring art replaces the ring's picture.
    AV.ApplyRingArt(round and P.ringRound or P.ringSquare, cfg.ringArt, P.iconFrame, L.iconSize, L.iconSize, round)
    local ringRGB = { AC.RingRGB(cfg) }
    for _, r in ipairs({ P.ringRound, P.ringSquare }) do AC.TintRing(r, ringRGB) end
    local showRing = cfg.showRing and true or false
    P.ringRound:SetShown(showRing and round)
    P.ringSquare:SetShown(showRing and not round)
    local rc = cfg.ringColor or { 1, 1, 1, 1 }
    if P.ringGlow then
        if cfg.showIcon then
            local gr, gg, gb = AC.GlowRGB(cfg)
            P.ringGlow:Apply(cfg.ringGlow, round, cfg.ringArt, P.iconFrame, L.iconSize, gr, gg, gb,
                showRing, showBorder and L.border or 0)
        else
            P.ringGlow:Hide()
        end
    end
end

-- Gives a font string a dark outline at its current font and size, so it
-- reads on pale fills.
function AC.OutlineText(fs)
    local path, size = fs:GetFont()
    if path and size then pcall(fs.SetFont, fs, path, size, "OUTLINE") end
end

--------------------------------------------------------------------------
-- Icon layout
-- Where the icon, its ring and the two texts go on a bar of width w and
-- height h. The bar and the tab's preview both use it, so the preview
-- shows exactly what the bar shows (the preview passes a scale).
--------------------------------------------------------------------------

-- Returns the point of the bar the icon's center sits on.
function AC.IconPoint(orientation, position)
    if position == "START" then return orientation == "VERTICAL" and "BOTTOM" or "LEFT" end
    if position == "END" then return orientation == "VERTICAL" and "TOP" or "RIGHT" end
    return "CENTER"
end

-- How far the texts of a vertical bar sit from the bar (or the ring).
AC.TEXT_GAP = 3

-- Returns the ring fit (from AC.RINGS) for cfg's icon shape.
function AC.RingFit(cfg)
    local round = cfg.iconShape ~= "SQUARE"
    local e = AV.EdgeFor and AV.EdgeFor(round, cfg.ringArt)
    if e then return { size = e.size, x = 0, y = 0 } end
    return AC.RINGS[round and "ROUND" or "SQUARE"]
end

-- Returns the layout for cfg on a w by h bar, every size times scale
-- (1 by default): point (on the bar), iconSize (from cfg.castIconSize), border (its thickness, 0
-- when off), ringSize, ringX and ringY (the ring's center from the
-- icon's center), and name and time, each { point, relativePoint, x,
-- y, justify } for placing that text on the bar. On a horizontal bar the
-- name sits inside at the left and the time at the right, moved clear of
-- an icon at that end. On a vertical bar the name sits centered above the
-- bar and the time below it, pushed past the ring when the icon sits at
-- that end.
function AC.IconLayout(cfg, w, h, scale)
    scale = scale or 1
    local iconSize = (tonumber(cfg.castIconSize) or AC.ICON_SIZE) * scale
    local fit = AC.RingFit(cfg)
    local ringSize = iconSize * fit.size
    local ringX, ringY = ringSize * fit.x, ringSize * fit.y
    local border = cfg.showBorder and (cfg.borderSize or 2) * scale or 0
    local point = AC.IconPoint(cfg.orientation, cfg.iconPosition)
    local half = 0
    if cfg.showIcon then half = math.max(iconSize / 2 + border, cfg.showRing and ringSize / 2 or 0) end
    local name, time
    if cfg.orientation == "VERTICAL" then
        local gap = AC.TEXT_GAP
        local up = (point == "TOP") and (half + math.max(0, ringY) + gap) or gap
        local down = (point == "BOTTOM") and (half + math.max(0, -ringY) + gap) or gap
        name = { "BOTTOM", "TOP", 0, up, "CENTER" }
        time = { "TOP", "BOTTOM", 0, -down, "CENTER" }
    else
        local nameX = (point == "LEFT") and (half + 4) or 4
        local timeX = (point == "RIGHT") and (half + 4) or 4
        name = { "LEFT", "LEFT", nameX, 0, "LEFT" }
        time = { "RIGHT", "RIGHT", -timeX, 0, "RIGHT" }
    end
    return {
        point = point, iconSize = iconSize, border = border, ringSize = ringSize, ringX = ringX, ringY = ringY,
        name = name, time = time,
    }
end

-- Places a font string on a bar frame by a layout entry from AC.IconLayout.
function AC.PlaceText(fs, frame, spot)
    fs:ClearAllPoints()
    fs:SetPoint(spot[1], frame, spot[2], spot[3], spot[4])
    fs:SetJustifyH(spot[5])
end

--------------------------------------------------------------------------
-- Spark visibility
--------------------------------------------------------------------------

-- How close to 0 or 1 the progress must be to count as empty or full.
-- Cast timing is floating point and rarely lands on exactly 0 or 1.
local SPARK_EDGE_EPSILON = 0.02

-- Returns whether the spark shows for a show mode and a 0 to 1 progress.
function AC.ComputeSparkVisible(mode, pct)
    pct = pct or 0
    if mode == "NEVER" then
        return false
    elseif mode == "FULL_ONLY" then
        return pct >= (1 - SPARK_EDGE_EPSILON)
    elseif mode == "EMPTY_ONLY" then
        return pct <= SPARK_EDGE_EPSILON
    elseif mode == "HIDE_EMPTY" then
        return pct > SPARK_EDGE_EPSILON
    end
    return true
end

--------------------------------------------------------------------------
-- ElvUI look
-- With the ElvUI look on and ElvUI loaded, the bar gets ElvUI's flat frame
-- template; otherwise it keeps its own thin border. ElvUI's own cast bar
-- is left alone (the tab tells the player to turn it off in ElvUI).
--------------------------------------------------------------------------

-- Applies (enable true) or removes ElvUI's frame template on frame.
-- framed (a border is shown) keeps only an invisible thin edge,
-- which turns green in Move mode.
function AC.SkinFrameForElvUI(frame, enable, framed)
    if not frame then return end
    if framed then
        pcall(frame.SetBackdrop, frame, { edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
        pcall(frame.SetBackdropBorderColor, frame, 0, 0, 0, 0)
        return
    end
    if enable and NS.IsElvUILoaded() and frame.SetTemplate then
        pcall(frame.SetTemplate, frame, "Default")
        return
    end
    pcall(frame.SetBackdrop, frame, { edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    pcall(frame.SetBackdropBorderColor, frame, 0, 0, 0, 0.8)
end

-- The thickness of the bar's own edge when ElvUI's border size can't be
-- read.
AC.OWN_EDGE = 1
AC.ELVUI_EDGE_FALLBACK = 2

-- Returns how thick the bar's border is: ElvUI's border size (E.Border)
-- with the ElvUI look on and ElvUI loaded, otherwise the bar's own
-- one-pixel edge. The model is kept inside this border. With a border
-- shown on cfg (optional) there is no edge on the bar: 0.
function AC.BorderInset(cfg)
    if cfg and AV.ShownBorder(cfg) then return 0 end
    if NS:MatchElvUI() and NS.IsElvUILoaded() then
        local E = ElvUI[1]
        local b = type(E) == "table" and E.Border
        if type(b) == "number" and b > 0 and b < 10 then return b end
        return AC.ELVUI_EDGE_FALLBACK
    end
    return AC.OWN_EDGE
end

-- Restyles the bar for the current ElvUI setting, keeps the model inside
-- that look's border, then redraws the unlocked border when the bar is
-- unlocked.
function CastBar:ApplySkin()
    if not self.frame then return end
    AC.SkinFrameForElvUI(self.frame, NS:MatchElvUI(), AV.ShownBorder(self.config) ~= nil)
    self:LayoutModelArea()
    self:ApplyLevels()
    self.clipFull = false
    self:ApplyModelFillMode()
    if not self.config.locked then
        pcall(self.frame.SetBackdropBorderColor, self.frame, AV.UI.MoverColor("Cast bar")[1], AV.UI.MoverColor("Cast bar")[2], AV.UI.MoverColor("Cast bar")[3], 1)
    end
end

--------------------------------------------------------------------------
-- Construction
--------------------------------------------------------------------------

-- Creates the cast bar frame and every piece drawn on it: background,
-- model, art layer, fill, sparks, border, texts, icon and ring.
function CastBar:Build()
    local frame = CreateFrame("Frame", "NyxStudioCastBar", UIParent, "BackdropTemplate")
    frame:SetClampedToScreen(true)
    frame:SetFrameStrata("MEDIUM")
    self.frame = frame

    local backdropTex = frame:CreateTexture(nil, "BACKGROUND")
    backdropTex:SetAllPoints(frame)
    self.backdropTex = backdropTex

    -- The solid part of the bar inside its border (CastBar:LayoutModelArea).
    -- The model is drawn only there.
    local modelArea = CreateFrame("Frame", nil, frame)
    modelArea:SetPoint("CENTER", frame, "CENTER", 0, 0)
    self.modelArea = modelArea

    -- The fill sits on its own frame under the model (see
    -- CastBar:ApplyLevels), so an opaque fill never hides the model.
    local fillFrame = CreateFrame("Frame", nil, frame)
    fillFrame:SetAllPoints(frame)
    self.fillFrame = fillFrame

    -- 3D model layer: a ModelScene inside a holder, modelClip, which the
    -- Reveal fill mode resizes to show only part of the model.
    local modelClip = CreateFrame("Frame", nil, frame)
    modelClip:SetAllPoints(frame)
    pcall(modelClip.SetClipsChildren, modelClip, true)
    self.modelClip = modelClip

    -- The scene sits in modelClip but is placed on the bar's own center
    -- (see CastBar:LayoutModelScene), so shrinking modelClip uncovers it
    -- instead of moving or squeezing it.
    local modelScene = CreateFrame("ModelScene", nil, modelClip)
    self.modelScene = modelScene

    -- Flat 2D art layer on its own child frame, so it can sit behind or in
    -- front of the model by frame level. It starts hidden.
    local artFrame = CreateFrame("Frame", nil, frame)
    artFrame:SetAllPoints(frame)
    local artTex = artFrame:CreateTexture(nil, "ARTWORK")
    artTex:SetAllPoints(artFrame)
    artTex:Hide()
    self.artFrame, self.artTex = artFrame, artTex

    -- The Fill texture: 2D art over the fill and the model, in a
    -- container (fillArtClip) that Reveal shrinks to the filled part of
    -- the bar while the art keeps its size and place.
    local fillArtClip = CreateFrame("Frame", nil, frame)
    fillArtClip:SetAllPoints(frame)
    pcall(fillArtClip.SetClipsChildren, fillArtClip, true)
    local fillArtFrame = CreateFrame("Frame", nil, fillArtClip)
    fillArtFrame:SetAllPoints(frame)
    local fillArtTex = fillArtFrame:CreateTexture(nil, "ARTWORK")
    fillArtTex:SetAllPoints(fillArtFrame)
    fillArtTex:Hide()
    self.fillArtClip, self.fillArtFrame, self.fillArtTex = fillArtClip, fillArtFrame, fillArtTex

    -- Lag zones and sparks sit above the fill texture, under the
    -- border; texts, icon and ring sit on their own frame above everything.
    local sparkHolder = CreateFrame("Frame", nil, frame)
    sparkHolder:SetAllPoints(frame)
    self.sparkHolder = sparkHolder

    -- The border (Shared/BarFrames.lua), hidden with no border.
    self.barFrame = AV.NewBarBorder(frame)

    local top = CreateFrame("Frame", nil, frame)
    top:SetAllPoints(frame)
    self.top = top

    self.fillTexture = fillFrame:CreateTexture(nil, "ARTWORK")
    -- Lag zones over the fill: one or two, at the ends AC.LagEnds names.
    self.lag1 = sparkHolder:CreateTexture(nil, "ARTWORK", nil, 1)
    self.lag2 = sparkHolder:CreateTexture(nil, "ARTWORK", nil, 1)
    self.lag1:Hide()
    self.lag2:Hide()
    self.lagFrac = 0

    local spark = sparkHolder:CreateTexture(nil, "OVERLAY")
    pcall(spark.SetTexture, spark, AC.SPARK_TEXTURE)
    pcall(spark.SetBlendMode, spark, "ADD")
    spark:SetSize(12, 30)
    self.spark = spark

    -- Second spark for center growth, where the fill has two leading edges.
    local spark2 = sparkHolder:CreateTexture(nil, "OVERLAY")
    pcall(spark2.SetTexture, spark2, AC.SPARK_TEXTURE)
    pcall(spark2.SetBlendMode, spark2, "ADD")
    spark2:SetSize(12, 30)
    self.spark2 = spark2

    frame:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    frame:SetBackdropBorderColor(0, 0, 0, 0.8)

    local nameText = top:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    nameText:SetPoint("LEFT", frame, "LEFT", 4, 0)
    nameText:SetJustifyH("LEFT")
    AC.OutlineText(nameText)
    self.nameText = nameText

    local timeText = top:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    timeText:SetPoint("RIGHT", frame, "RIGHT", -4, 0)
    timeText:SetJustifyH("RIGHT")
    AC.OutlineText(timeText)
    self.timeText = timeText

    -- Spell icon (round or square) with its border and ring.
    AC.BuildIconPieces(self, top)

    -- Latest progress passed to ApplyModelFillMode; ApplyAll reuses it so
    -- re-applying settings mid-cast keeps the model at the cast's progress.
    self.lastPct = 0

    self:SetupDragging()
    self:WatchShown()
    -- A bar its Visibility rules hide stays hidden, casts included.
    frame:HookScript("OnShow", function(f)
        if self:HiddenByShowWhen() then f:Hide() end
    end)
    -- The bar stays hidden until CastBar:ApplyAll decides whether it shows.
    frame:Hide()
end

-- Returns true when the bar's Visibility rules (cfg.loadOn, see
-- Shared/ShowWhen.lua) hide it now. An unlocked bar (Move mode) always
-- shows, and the rules never hide it while the NyxStudio window is open.
function CastBar:HiddenByShowWhen()
    local cfg = self.config
    if type(cfg) ~= "table" then return false end
    if AC.IsDeleted() then return true end
    if cfg.locked == false then return false end
    return not AV.ShowsNow(cfg)
end

-- Hides the bar when its Visibility rules now hide it, or shows it again
-- mid-cast when they no longer do.
function CastBar:UpdateShowWhen()
    if not self.frame then return end
    if self:HiddenByShowWhen() then
        self.frame:Hide()
    elseif self.casting then
        self.frame:Show()
    end
end

AV.OnShowWhenChanged(function()
    if AC.CastBar and AC.CastBar.UpdateShowWhen then AC.CastBar:UpdateShowWhen() end
end)

-- Loads the model again each time the bar is shown after being hidden,
-- since the game may let a hidden scene drop its model.
function CastBar:WatchShown()
    self.frame:HookScript("OnHide", function() self.modelStale = true end)
    self.frame:HookScript("OnShow", function()
        if self.modelStale and self.modelKey then
            self.modelStale = false
            self.modelKey = nil
            self:ApplyModel()
        end
    end)
end

-- Lets the bar be dragged while unlocked, and saves the position when the
-- drag ends. AC.onMoved, when set, is told about the new position.
function CastBar:SetupDragging()
    local frame = self.frame
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(f)
        if AV.MoveMode and AV.MoveMode.TakeDrag(f) then return end
        if not self.config.locked then
            f:StartMoving()
            AV.Snap.Begin(f)
        end
    end)
    frame:SetScript("OnDragStop", function(f)
        if AV.MoveMode and AV.MoveMode.DropDrag(f) then return end
        f:StopMovingOrSizing()
        local cfg = self.config
        -- Snapping (Shared/Snap.lua) may move it and attach it first.
        AV.Snap.Before(f, cfg)
        -- The offset is stored against the configured attach target (the
        -- drag reports the screen), then the bar is re-attached to it.
        AV.SaveDraggedOffset(f, cfg)
        self:ApplyAll()
        if AC.onMoved then pcall(AC.onMoved, cfg) end
    end)
    -- The move pointer shows over the bar while it is unlocked.
    AV.UI.AttachMoveCursor(frame, function() return not self.config.locked end)
    AV.Snap.Register(frame, function() return self.config end)
end

--------------------------------------------------------------------------
-- Applying settings
-- Each function pushes one part of self.config onto the frames made by
-- CastBar:Build. CastBar:ApplyAll runs all of them.
--------------------------------------------------------------------------

-- A name too long for its half of a bar with the icon in the middle is
-- written a little smaller before it's cut short.
function CastBar:FitName()
    local fs = self.nameText
    if not (fs.SetTextScale and fs.IsTruncated) then return end
    pcall(function()
        fs:SetTextScale(1)
        if (fs:GetWidth() or 0) > 0 and self.config.showIcon and self.config.iconPosition == "MIDDLE" and fs:IsTruncated() then
            fs:SetTextScale(0.85)
            if fs:IsTruncated() then fs:SetTextScale(0.72) end
        end
    end)
end

-- Places the icon on the bar with its border and ring, and places the
-- texts.
function CastBar:ApplyIconLayout()
    local cfg = self.config
    local L = AC.IconLayout(cfg, cfg.width, cfg.height)
    AC.ApplyIconPieces(self, cfg, L, self.frame)

    AC.PlaceText(self.nameText, self.frame, L.name)
    AC.PlaceText(self.timeText, self.frame, L.time)
    -- With the icon in the middle of the bar, a long name stops before it
    -- (cut short with dots) rather than running on underneath.
    local middle = cfg.showIcon and cfg.iconPosition == "MIDDLE" and cfg.orientation ~= "VERTICAL"
    self.nameText:SetWordWrap(false)
    self.nameText:SetWidth(middle and math.max(20, cfg.width / 2 - (tonumber(cfg.castIconSize) or cfg.height) * 0.62 - 6) or 0)
end

-- Shows the configured model on the scene's one actor (AV.GetSceneActor),
-- kept for the bar's whole life. The model is loaded again (with
-- AV.LoadSceneModel) only when its kind, number or loop setting changed;
-- while the bar is hidden the load waits until it shows, so no model is
-- set on a hidden scene. Otherwise only the pose is applied. Hides the
-- model layer when there is no model or it cannot be set.
function CastBar:ApplyModel()
    local cfg = self.config.model or {}
    local scene = self.modelScene
    if not AV.IsModelKindShown(cfg.kind) then
        if self.modelKey then AV.ClearSceneModel(scene) end
        scene:Hide()
        self.modelKey, self.modelShown = nil, false
        return
    end
    scene:Show()
    local key = tostring(cfg.kind) .. ":" .. tostring(cfg.id) .. ":" .. tostring(cfg.loop)
    if key ~= self.modelKey then
        self.modelKey, self.modelShown = key, false
        AV.LoadSceneModel(scene, cfg.kind, cfg.id, cfg.loop, function(actor, ok)
            self.actor = actor or AV.GetSceneActor(scene)
            self.modelShown = ok and true or false
            self.modelStale = false
            if ok then
                AV.ApplyActorTransform(actor, self.config.model)
                self.modelError = nil
            else
                self.modelError = "the game did not take model " .. tostring(cfg.kind) .. " " .. tostring(cfg.id)
                scene:Hide()
            end
            self.clipFull = false
            self:ApplyModelFillMode()
        end)
    elseif self.modelShown and self.actor then
        AV.ApplyActorTransform(self.actor, cfg)
    end
end

-- Sizes the model scene for the bar (the bar plus a margin all round),
-- centers it on the bar moved by the model's offsets, and aims its camera
-- (AV.PlaceBarScene). modelClip, the bar's size or less, shows only the
-- part over the bar.
function CastBar:LayoutModelScene()
    local cfg = self.config
    AV.PlaceBarScene(self.modelScene, self.frame, cfg.width, cfg.height, cfg.model, 1)
end

-- Places modelArea inside the bar's border (AC.BorderInset) on every
-- side, so the model never covers the border. It has one anchor and a set
-- size, kept in self.areaW and self.areaH, so its size is known while the
-- bar is hidden.
function CastBar:LayoutModelArea()
    local cfg = self.config
    local inset = AC.BorderInset(cfg)
    local area = self.modelArea
    self.areaW = math.max(1, cfg.width - 2 * inset)
    self.areaH = math.max(1, cfg.height - 2 * inset)
    area:ClearAllPoints()
    area:SetPoint("CENTER", self.frame, "CENTER", 0, 0)
    area:SetSize(self.areaW, self.areaH)
end

-- Stacks the bar's layers from the bottom up, counted from the bar
-- frame's own level: the background art, the fill colour, the model, the
-- fill texture, the lag zones and sparks, the border, then the
-- texts and icon. The model is drawn above the fill colour, so an opaque
-- fill never hides it.
function CastBar:ApplyLevels()
    local base = self.frame:GetFrameLevel() or 0
    self.artFrame:SetFrameLevel(base + 1)
    self.fillFrame:SetFrameLevel(base + 2)
    self.modelArea:SetFrameLevel(base + 3)
    self.modelClip:SetFrameLevel(base + 3)
    self.modelScene:SetFrameLevel(base + 4)
    self.fillArtClip:SetFrameLevel(base + 5)
    self.fillArtFrame:SetFrameLevel(base + 5)
    self.sparkHolder:SetFrameLevel(base + 6)
    self.barFrame.holder:SetFrameLevel(base + 7)
    self.top:SetFrameLevel(base + 8)
end

-- Paints the background art and the fill texture, and stacks the layers
-- (CastBar:ApplyLevels).
function CastBar:ApplyArtLayer()
    -- Stage pictures are painted again on their next draw.
    self.stageArtGen = (self.stageArtGen or 0) + 1
    -- On a vertical bar a wide picture is turned to run along the bar.
    local vertical = AV.IsVerticalBar(self.config)
    AV.ApplyArtLayer(self.artTex, AV.ArtForBar(self.config.artLayer, vertical))
    AV.ApplyArtLayer(self.fillArtTex, AV.ArtForBar(self.config.fillArt, vertical))
    self.fillArtFull = false
    self:ApplyLevels()
end

-- Returns the color (r, g, b) "Match the bar" uses.
function AC.BarRGB(cfg)
    return AV.BarMatchRGB(cfg.fillArt, cfg.fillColor)
end

-- Returns the icon glow's color: the bar's while glowMatch is on, else
-- glowColor.
function AC.GlowRGB(cfg)
    cfg = type(cfg) == "table" and cfg or {}
    if cfg.glowMatch ~= false then return AC.BarRGB(cfg) end
    local c = cfg.glowColor
    c = type(c) == "table" and c or { 1, 1, 1, 1 }
    return c[1] or 1, c[2] or 1, c[3] or 1
end

-- Returns the ring's color: the bar's while ringMatch is on, else
-- ringColor.
function AC.RingRGB(cfg)
    if type(cfg) == "table" and cfg.ringMatch then return AC.BarRGB(cfg) end
    local c = type(cfg) == "table" and type(cfg.ringColor) == "table" and cfg.ringColor or { 1, 1, 1, 1 }
    return c[1] or 1, c[2] or 1, c[3] or 1
end

-- Returns the color the frame's Match uses: the bar's or the ring's.
function AC.FrameRGB(cfg)
    if type(cfg) == "table" and cfg.edgeMatchBar then return AC.BarRGB(cfg) end
    local r, g, b = AC.RingRGB(cfg)
    return AV.EdgeMatchRGB(type(cfg) == "table" and cfg.iconShape ~= "SQUARE" and cfg.ringArt or nil, r, g, b)
end

-- Draws the border around the bar, or hides it (no border).
-- An unlocked bar's border is green, like the thin edge of a bar without
-- one, so it is marked for moving.
function CastBar:ApplyFrameArt()
    local cfg = self.config
    if not cfg.locked then
        self.barFrame:Apply(AV.ShownBorder(cfg), self.frame, cfg.edgeSize, AV.UI.MoverColor("Cast bar")[1], AV.UI.MoverColor("Cast bar")[2], AV.UI.MoverColor("Cast bar")[3], 1)
    else
        self.barFrame:Apply(AV.ShownBorder(cfg), self.frame, cfg.edgeSize, AV.BorderColor(cfg, AC.FrameRGB(cfg)))
    end
end

-- Makes the fill texture follow the cast's 0 to 1 progress: with Reveal
-- its container covers only the filled part of the bar; Static (or no
-- fill texture) keeps it the bar's size, set once after each settings
-- change.
function CastBar:ApplyFillArtReveal(pct)
    local cfg = self.config
    if cfg.fillArt and cfg.fillArtFill == "REVEAL" then
        AC.ApplyFillGeometry(self.fillArtClip, self.frame, cfg.orientation, cfg.growth, pct, cfg.width, cfg.height)
        self.fillArtFull = false
    elseif not self.fillArtFull then
        self.fillArtClip:ClearAllPoints()
        self.fillArtClip:SetAllPoints(self.frame)
        self.fillArtFull = true
    end
end

-- Makes the model follow the cast's 0 to 1 progress by its fill mode.
-- NONE leaves it as set up; REVEAL shrinks modelClip to the filled part of
-- the bar's solid area (modelArea), uncovering the full-size scene inside
-- it. Without pct it reuses
-- the last progress seen. Outside Reveal the clip is set to full size once
-- after each settings change, since this runs every frame of a cast.
function CastBar:ApplyModelFillMode(pct)
    self.lastPct = pct or self.lastPct or 0
    pct = math.max(0, math.min(1, self.lastPct))

    local cfg = self.config.model or {}
    local mode = cfg.fillMode or "NONE"
    local hasModel = self.actor and self.modelShown and cfg.kind and cfg.kind ~= "NONE"

    self:ApplyFillArtReveal(pct)
    local w, h = self.areaW or self.config.width, self.areaH or self.config.height
    if mode == "REVEAL" and hasModel then
        AC.ApplyFillGeometry(self.modelClip, self.modelArea, self.config.orientation, self.config.growth, pct, w, h)
        self.clipFull = false
    elseif not self.clipFull then
        self.modelClip:ClearAllPoints()
        self.modelClip:SetPoint("CENTER", self.modelArea, "CENTER", 0, 0)
        self.modelClip:SetSize(w, h)
        self.clipFull = true
    end
end

-- Paints the fill for a state ("NORMAL", "LOCKED" or "FAILED").
function CastBar:PaintFill(state)
    local c1, c2 = AC.FillColors(self.config, state)
    local sc = state == "NORMAL" and self.config.stageColorMode == "WHOLE" and AC.StageColor(self.config, self.empowerStage)
    if sc then
        local o = math.max(AC.FILL_OPACITY_MIN or 0.1, math.min(1, tonumber(self.config.fillOpacity) or 1))
        c1 = { sc[1], sc[2], sc[3], (sc[4] or 1) * o }
        c2 = c1
    end
    AC.PaintGradient(self.fillTexture, AC.GradientDir(self.config), c1, c2)
    -- The second piece of a channel filling from both ends runs the other
    -- way, so the two ends match.
    if self.fillTexture2 then AC.PaintGradient(self.fillTexture2, AC.GradientDir(self.config), c2, c1) end
    self.fillState = state
end

-- Returns the fill state for the cast on the bar.
function CastBar:CurrentFillState()
    if self.failing then return "FAILED" end
    if self.casting and self.info and self.info.notInterruptible then return "LOCKED" end
    return "NORMAL"
end

-- Applies every setting: size, attach point and position, colors, text
-- and spark visibility, icon, model, art layer, ElvUI look and lock state.
-- Outside a cast it then hides a locked bar or shows the sample fill on an
-- unlocked one.
function CastBar:ApplyAll()
    local cfg = self.config
    -- A Nyx fill that no longer ships is taken off.
    AV.FixBorderSettings(cfg, AC.ART_FIELDS, "the Cast Bar")
    self.frame:SetSize(cfg.width, cfg.height)
    -- The Layer setting: what the bar draws in front of.
    AV.ApplyLayer(self.frame, cfg.strata)
    self:LayerInstantName()

    -- self.anchorLost is true when a named target cannot be found; the
    -- bar is then attached to the screen. It is not saved.
    local target, lost = AV.ResolveAnchorTarget(cfg)
    self.anchorLost = lost
    cfg.x, cfg.y = AV.ApplyFracOffset(cfg.xFrac, cfg.yFrac, target:GetWidth(), target:GetHeight(), cfg)
    AV.PlaceOnTarget(self.frame, cfg, target, "The cast bar", 0, -260)

    self.backdropTex:SetColorTexture(AC.BackgroundColor(cfg))

    self.nameText:SetShown(cfg.showSpellName)
    self.timeText:SetShown(cfg.showTime)
    self.spark:SetShown(cfg.sparkEnabled)
    self.spark2:SetShown(false)

    self:ApplyIconLayout()
    self.clipFull = false
    self:LayoutModelArea()
    self:LayoutModelScene()
    self:ApplyModel()
    self:ApplyArtLayer()
    self:ApplyFrameArt()
    -- The painted slab behind the bar (Modules/Pips/Backings.lua).
    -- Front layers go over the bar but under its text.
    self.frontAnchor = self.top
    if AV.ApplyBarBacking then AV.ApplyBarBacking(self) end
    self:ApplyModelFillMode(self.lastPct)
    self:PaintFill(self:CurrentFillState())
    self:ShowLag(self.lagFrac)
    self:ApplySkin()
    if AC.ApplyHideBlizzard then AC.ApplyHideBlizzard() end
    -- The bar moves only in Move mode; a saved unlocked state (from
    -- before Move mode was the only way) is not kept.
    self:SetLocked(not (NS.IsMoveModeOn and NS:IsMoveModeOn("castbar")))

    if not self.casting then
        if cfg.locked then
            self.frame:Hide()
        else
            self:PreviewFill()
        end
    end
end

-- Deleting a bar. The bars themselves and which spec uses which are in
-- Appearances.lua. A spec with no bar shows none, in Move Mode either, and
-- the game's own cast bar comes back for it.
function AC.IsDeleted()
    return AC.Appearances ~= nil and AC.Appearances.NoBar()
end

-- The question asked before deleting the bar of an appearance key.
function AC.DeleteQuestion(key)
    local Ap = AC.Appearances
    local id = tonumber(tostring(key):match("^spec:(%d+)$"))
    if not id then
        return "Take the Default cast bar off " .. AV.MyLabel() .. "? Your other characters keep it. Tick a spec under Visibility to use it here again."
    end
    local names = {}
    for _, spec in ipairs(Ap.UsersOf(id)) do names[#names + 1] = spec.name end
    local after = #names > 0 and (" " .. table.concat(names, ", ") .. (#names > 1 and " have" or " has") .. " no cast bar after this, and the game's own comes back there.") or ""
    return ("Delete the cast bar \"%s\"?%s This can't be undone."):format(Ap.BarName(id), after)
end

-- Shows what the spec being played uses now, on the bar and on the page.
function AC.BarsChanged()
    local cb = AC.CastBar
    AC.Appearances.ApplyActive()
    if cb.frame and AC.IsDeleted() then
        if cb.casting then cb:CastStop() end
        cb.frame:Hide()
    end
    if AC.onBarsChanged then pcall(AC.onBarsChanged) end
end

function AC.DeleteBar(key)
    local Ap = AC.Appearances
    local id = tonumber(tostring(key):match("^spec:(%d+)$"))
    if id then
        Ap.DeleteBar(id)
    else
        for _, spec in ipairs(Ap.UsersOf("default")) do Ap.Assign(spec.id, "none") end
    end
    AC.BarsChanged()
end

-- Locks or unlocks the bar. A locked bar ignores the mouse and hides
-- outside a cast. An unlocked bar has a green border, can be dragged, and
-- shows the sample fill outside a cast.
function CastBar:SetLocked(locked)
    -- A deleted bar shows nowhere, Move Mode included.
    locked = (locked or AC.IsDeleted()) and true or false
    self.config.locked = locked
    self.frame:EnableMouse(not locked)
    if self.barFrame then self:ApplyFrameArt() end
    AV.UI.ShowMoverPlate(self.frame, not locked, self.MoverLabel and self:MoverLabel() or "Cast bar",
        -- What Move Mode can do with it (Shared/MoveMode.lua).
        { key = "cast:1", kind = "Cast bar",
          open = function() NS:OpenTab("castbar") end,
          remove = function() AC.DeleteBar(AC.Appearances.ActiveKey()) end,
          removeText = AC.Appearances and AC.DeleteQuestion(AC.Appearances.ActiveKey()),
          size = {
              get = function() return self.frame:GetWidth(), self.frame:GetHeight() end,
              keep = function() return AV.UsesAnimatedArt(self.config, { "fillArt", "artLayer" }) and not self.config.animShapeFree end,
              set = function(w, h)
                  self.config.width = math.floor(math.max(20, math.min(1000, w)) + 0.5)
                  self.config.height = math.floor(math.max(4, math.min(300, h)) + 0.5)
                  self:ApplyAll()
              end,
              -- The size belongs to the appearance in use.
              done = function()
                  if AC.Appearances then pcall(AC.Appearances.SaveActiveFromBar) end
                  if AC.onMoved then pcall(AC.onMoved, self.config) end
              end,
          } })
    if locked then
        AV.UI.ResetMoveCursor()
        AC.SkinFrameForElvUI(self.frame, NS:MatchElvUI(), AV.ShownBorder(self.config) ~= nil)
        if not self.casting then self.frame:Hide() end
    else
        pcall(self.frame.SetBackdropBorderColor, self.frame, AV.UI.MoverColor("Cast bar")[1], AV.UI.MoverColor("Cast bar")[2], AV.UI.MoverColor("Cast bar")[3], 1)
        self.frame:Show()
        if not self.casting then self:PreviewFill() end
    end
end

-- Shows the bar with the sample spell and a 60% fill, so an unlocked bar
-- can be seen and dragged outside a cast.
function CastBar:PreviewFill()
    self.frame:Show()
    self.nameText:SetText(AC.SampleName())
    self.timeText:SetText("1.5")
    AC.SetIconTexture(self, AC.SampleIcon())
    self:PaintFill("NORMAL")
    AC.ApplyFillGeometry(self.fillTexture, self.frame, self.config.orientation, self.config.growth, 0.6)
    self:PositionSpark(0.6)
    self:ShowLag(AC.SAMPLE_LAG)
    self:ApplyModelFillMode(0.6)
end

--------------------------------------------------------------------------
-- Reading cast and channel state
-- Return values, in order:
--   UnitCastingInfo:  name, displayName, texture, startTimeMs, endTimeMs,
--                     isTradeskill, castID, notInterruptible, spellID,
--                     castBarID, delayTimeMs
--   UnitChannelInfo:  name, displayName, texture, startTimeMs, endTimeMs,
--                     isTradeskill, notInterruptible, spellID,
--                     isEmpowered, numEmpowerStages, castBarID
-- castID is the cast's GUID, the value the cast events carry as castGUID.
-- castBarID is a number the game never hides; the cast events carry it
-- too (see EventIDs). Times are in milliseconds on the GetTime() * 1000
-- clock. In raids and other restricted places the other values can be
-- hidden. Hidden values are never compared or used in math: hidden times
-- are replaced by an estimate (AC.EstimateCastMs) and the cast is marked
-- estimated.
--------------------------------------------------------------------------

-- How long a cast or a channel with hidden times is taken to last when
-- the spell's cast time can't be read either, in milliseconds.
AC.ESTIMATE_CAST_MS = 1500
AC.ESTIMATE_CHANNEL_MS = 3000

-- Returns v when it is a number the game doesn't hide, otherwise nil.
local function Readable(v)
    if type(v) ~= "number" or IsHidden(v) then return nil end
    return v
end

-- Returns v when it is a cast ID (a string or a number) the game doesn't
-- hide and isn't empty, otherwise nil.
local function ReadableID(v)
    local t = type(v)
    if (t ~= "string" and t ~= "number") or IsHidden(v) or v == "" then return nil end
    return v
end

-- Returns true when v holds a value, hidden or not. type() is safe on
-- hidden values; comparing them is not.
local function Present(v)
    return type(v) ~= "nil"
end

-- Returns whether two casts, each given by its cast GUID and castBarID,
-- are the same: true or false when the IDs can tell, nil when they
-- can't (missing or hidden). castBarID is compared first.
local function SameIDs(guid1, bar1, guid2, bar2)
    local b1, b2 = Readable(bar1), Readable(bar2)
    if b1 and b2 then return b1 == b2 end
    local g1, g2 = ReadableID(guid1), ReadableID(guid2)
    if g1 and g2 then return g1 == g2 end
    return nil
end

-- Returns the spell's cast time in milliseconds when it can be read,
-- otherwise AC.ESTIMATE_CHANNEL_MS for a channel or AC.ESTIMATE_CAST_MS.
function AC.EstimateCastMs(spellID, channeling)
    local id = Readable(spellID)
    if id and C_Spell and C_Spell.GetSpellInfo then
        local ok, si = pcall(C_Spell.GetSpellInfo, id)
        local ms = ok and type(si) == "table" and Readable(si.castTime) or nil
        if ms and ms > 0 and ms <= 60000 then return ms end
    end
    return channeling and AC.ESTIMATE_CHANNEL_MS or AC.ESTIMATE_CAST_MS
end

-- Returns a table describing the player's cast, or channel when there is
-- no cast, or nil when there is neither. Fields: channeling, empowered,
-- name and texture (possibly hidden; only shown, never tested), startTime
-- and endTime (readable numbers), estimated (true when the game hid the
-- times), notInterruptible (true or false), castGUID, castBarID and
-- spellID.
function CastBar:ReadCastInfo()
    local name, _, texture, startTime, endTime, _, castGUID, notInterruptible, spellID, castBarID = UnitCastingInfo(UNIT)
    local channeling, empowered, numStages = false, false, nil
    if not Present(name) then
        local isEmpowered
        name, _, texture, startTime, endTime, _, notInterruptible, spellID, isEmpowered, numStages, castBarID = UnitChannelInfo(UNIT)
        if not Present(name) then return nil end
        channeling, castGUID = true, nil
        empowered = not IsHidden(isEmpowered) and isEmpowered == true
    end
    local s, e = Readable(startTime), Readable(endTime)
    local estimated = not (s and e and e >= s)
    if estimated then
        s = GetTime() * 1000
        e = s + AC.EstimateCastMs(spellID, channeling)
    elseif empowered and GetUnitEmpowerHoldAtMaxTime then
        -- An empowered cast can be held at its last stage; the bar runs to
        -- the end of that hold, as the game's own bar does.
        local ok, hold = pcall(GetUnitEmpowerHoldAtMaxTime, UNIT)
        hold = ok and Readable(hold) or nil
        if hold then e = e + hold end
    end
    local locked = false
    if not IsHidden(notInterruptible) and notInterruptible then locked = true end
    local stages = (empowered and not estimated) and AC.EmpowerStageFracs(Readable(numStages), e - s) or nil
    return { channeling = channeling, empowered = empowered, name = name, texture = texture,
        startTime = s, endTime = e, estimated = estimated, notInterruptible = locked, stageFracs = stages,
        castGUID = ReadableID(castGUID), castBarID = Readable(castBarID), spellID = Readable(spellID) }
end

-- Returns where each stage of an empowered cast starts, as shares (0 to
-- 1) of a bar totalMs long: the end of every stage but the last, and the
-- end of the last when the bar runs on past it (the hold at full power).
-- Read with GetUnitEmpowerStageDuration. Returns nil when the stages
-- can't be read.
function AC.EmpowerStageFracs(numStages, totalMs)
    if type(GetUnitEmpowerStageDuration) ~= "function" then return nil end
    if not numStages or numStages < 1 or not totalMs or totalMs <= 0 then return nil end
    local out, sum = {}, 0
    for i = 0, numStages - 1 do
        local ok, ms = pcall(GetUnitEmpowerStageDuration, UNIT, i)
        ms = ok and Readable(ms) or nil
        if not ms then return nil end
        sum = sum + ms
        local f = sum / totalMs
        if f > 0.001 and f < 0.999 then out[#out + 1] = f end
    end
    return #out > 0 and out or nil
end

-- Places the stage lines (the textures in ticks) at the shares in fracs
-- along a bar in frame, measured the way the fill grows: from the left
-- (bottom), from the right (top) with REVERSE, or out from the middle
-- with CENTER (a line on each side). Unused lines hide.
function AC.PlaceStageTicks(ticks, frame, orientation, growth, fracs, w, h)
    if not (w and h) then w, h = frame:GetWidth(), frame:GetHeight() end
    local vertical = orientation == "VERTICAL"
    local len = vertical and h or w
    local spots = {}
    for _, f in ipairs(fracs or {}) do
        if growth == "CENTER" then
            spots[#spots + 1] = f * len / 2
            spots[#spots + 1] = -f * len / 2
        elseif growth == "REVERSE" then
            spots[#spots + 1] = len / 2 - f * len
        else
            spots[#spots + 1] = f * len - len / 2
        end
    end
    for i, t in ipairs(ticks) do
        local at = spots[i]
        t:ClearAllPoints()
        if at then
            if vertical then
                t:SetSize(w, 2)
                t:SetPoint("CENTER", frame, "CENTER", 0, at)
            else
                t:SetSize(2, h)
                t:SetPoint("CENTER", frame, "CENTER", at, 0)
            end
            t:Show()
        else
            t:Hide()
        end
    end
end

-- Returns the fill color for empowered stage n (1 and up; the last color
-- is kept past stage 4), or nil before stage 1 or when stage colors are
-- off.
function AC.StageColor(cfg, n)
    if not n or n < 1 or not cfg or cfg.stageColorsOn == false then return nil end
    local c = cfg["stageColor" .. math.min(n, 4)]
    return type(c) == "table" and c or nil
end

-- Returns how many of the stage lines in fracs the fill has passed at
-- progress pct (0 to 1): the stage reached.
function AC.StageAt(fracs, pct)
    local n = 0
    for _, f in ipairs(fracs or {}) do
        if pct >= f then n = n + 1 end
    end
    return n
end

-- Shows the stage reached as a number on the spell icon, or hides it
-- (no empowered cast, stage 0, the setting off or no icon).
function CastBar:ShowStageNumber()
    local n = self.empowerStage
    local on = n and n > 0 and self.config.showStageNumber ~= false and self.config.showIcon ~= false and self.iconFrame
    if not on then
        if self.stageText then self.stageText:Hide() end
        return
    end
    if not self.stageText then
        local layer = CreateFrame("Frame", nil, self.iconFrame)
        layer:SetAllPoints(self.iconFrame)
        layer:SetFrameLevel(self.iconFrame:GetFrameLevel() + 10)
        local fs = layer:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
        fs:SetPoint("CENTER", self.iconFrame, "CENTER", 0, 0)
        self.stageText = fs
    end
    local size = math.max(10, math.floor((self.iconFrame:GetHeight() or 20) * 0.62 + 0.5))
    local path = self.stageText:GetFont()
    if path then pcall(self.stageText.SetFont, self.stageText, path, size, "THICKOUTLINE") end
    local c = AC.StageColor(self.config, n) or { 1, 1, 1, 1 }
    self.stageText:SetTextColor(c[1], c[2], c[3], 1)
    self.stageText:SetText(tostring(n))
    self.stageText:Show()
end

-- Returns the parts of the fill past each stage line at progress pct:
-- { stage, from, to } as shares of the bar, stage 1 from the first line.
function AC.StageSpans(fracs, pct)
    local out = {}
    for i, f in ipairs(fracs or {}) do
        local to = math.min(fracs[i + 1] or 1, pct)
        if to > f then out[#out + 1] = { i, f, to } end
    end
    return out
end

-- Places tex over the part of the bar from share a to share b, measured
-- the way the fill grows. With CENTER growth side 1 is the right (top)
-- half and side -1 the left (bottom) half.
function AC.PlaceSpan(tex, frame, orientation, growth, a, b, side)
    local w, h = frame:GetWidth(), frame:GetHeight()
    local vertical = orientation == "VERTICAL"
    local len = vertical and h or w
    local p1, p2
    if growth == "CENTER" then
        p1, p2 = len / 2 + side * a * len / 2, len / 2 + side * b * len / 2
    elseif growth == "REVERSE" then
        p1, p2 = len - a * len, len - b * len
    else
        p1, p2 = a * len, b * len
    end
    local lo, hi = math.min(p1, p2), math.max(p1, p2)
    tex:ClearAllPoints()
    if vertical then
        tex:SetSize(w, math.max(0.5, hi - lo))
        tex:SetPoint("BOTTOM", frame, "BOTTOM", 0, lo)
    else
        tex:SetSize(math.max(0.5, hi - lo), h)
        tex:SetPoint("LEFT", frame, "LEFT", lo, 0)
    end
    -- The part's ends as shares of the bar, for lining up a texture.
    if len <= 0 then return 0, 1 end
    return lo / len, hi / len
end

-- Shows the part of a bar-length texture between shares u1 and u2 of the
-- bar on tex, so a texture split over several parts lines up. Vertical
-- bars turn the (horizontal) texture to run bottom to top.
function AC.SetSpanTexCoord(tex, vertical, u1, u2)
    if vertical then
        tex:SetTexCoord(u2, 0, u1, 0, u2, 1, u1, 1)
    else
        tex:SetTexCoord(u1, u2, 0, 1)
    end
end

-- Returns the picture (an art setting) set for empowered stage n, or nil.
function AC.StageArt(cfg, n)
    local art = cfg and cfg["stageArt" .. math.min(n or 0, 4)]
    if type(art) == "table" and art.value ~= nil and art.value ~= "" then return art end
    return nil
end

-- Returns stage art slot i (made on first use): a frame that clips to one
-- stage's part of the bar, holding the picture spread over the whole bar,
-- so a picture split over several parts lines up.
function CastBar:StageArtSlot(i)
    self.sectionArt = self.sectionArt or {}
    local slot = self.sectionArt[i]
    if slot then return slot end
    local clip = CreateFrame("Frame", nil, self.frame)
    pcall(clip.SetClipsChildren, clip, true)
    local inner = CreateFrame("Frame", nil, clip)
    inner:SetAllPoints(self.frame)
    local tex = inner:CreateTexture(nil, "ARTWORK")
    tex:SetAllPoints(inner)
    slot = { clip = clip, inner = inner, tex = tex }
    self.sectionArt[i] = slot
    return slot
end

-- Draws each stage's part of the fill in its own color (stage colors on,
-- set to Sections, on an empowered cast), or hides the parts. A stage
-- with a picture shows it over its part, spread over the whole bar so it
-- lines up across parts.
function CastBar:DrawStageSections(pct)
    local cfg = self.config
    local info = self.info
    local anyArt = AC.StageArt(cfg, 1) or AC.StageArt(cfg, 2) or AC.StageArt(cfg, 3) or AC.StageArt(cfg, 4)
    local on = info and info.stageFracs and self:CurrentFillState() == "NORMAL"
        and ((cfg.stageColorsOn ~= false and cfg.stageColorMode ~= "WHOLE") or anyArt)
    if not on and not self.sectionTex then return end
    self.sectionTex = self.sectionTex or {}
    self.sectionArt = self.sectionArt or {}
    local used, usedArt = 0, 0
    if on then
        local o = math.max(AC.FILL_OPACITY_MIN or 0.1, math.min(1, tonumber(cfg.fillOpacity) or 1))
        local sides = cfg.growth == "CENTER" and { 1, -1 } or { 1 }
        for _, span in ipairs(AC.StageSpans(info.stageFracs, pct)) do
            local c = (cfg.stageColorMode ~= "WHOLE") and AC.StageColor(cfg, span[1]) or nil
            local art = AC.StageArt(cfg, span[1])
            if c or art then
                for _, side in ipairs(sides) do
                    -- The stage color, then its picture over it.
                    if c then
                        used = used + 1
                        local t = self.sectionTex[used]
                        if not t then
                            t = self.fillTexture:GetParent():CreateTexture(nil, "ARTWORK", nil, 1)
                            self.sectionTex[used] = t
                        end
                        AC.PlaceSpan(t, self.frame, cfg.orientation, cfg.growth, span[2], span[3], side)
                        t:SetColorTexture(c[1], c[2], c[3], (c[4] or 1) * o)
                        t:Show()
                    end
                    if art then
                        usedArt = usedArt + 1
                        local slot = self:StageArtSlot(usedArt)
                        AC.PlaceSpan(slot.clip, self.frame, cfg.orientation, cfg.growth, span[2], span[3], side)
                        if slot.art ~= art or slot.gen ~= self.stageArtGen then
                            AV.ApplyArtLayer(slot.tex, AV.ArtForBar(art, AV.IsVerticalBar(cfg)))
                            slot.art, slot.gen = art, self.stageArtGen
                        end
                        local level = (self.frame:GetFrameLevel() or 0) + 5
                        slot.clip:SetFrameLevel(level)
                        slot.inner:SetFrameLevel(level)
                        slot.clip:SetAlpha(o)
                        slot.clip:Show()
                    end
                end
            end
        end
    end
    for i = used + 1, #self.sectionTex do self.sectionTex[i]:Hide() end
    for i = usedArt + 1, #self.sectionArt do self.sectionArt[i].clip:Hide() end
end

-- Returns how the cast in info fills the bar. For a channeled (not
-- empowered) spell: on a bar growing from the center, its Channels setting
-- ("OUT", "SHRINK" or "EDGES"); on a bar growing forward or in reverse,
-- "SHRINK" (full to empty) unless the bar's channels are set to fill.
-- Anything else fills like a cast ("OUT").
function AC.ChannelMode(cfg, info)
    if info and info.channeling and not info.empowered then
        if cfg.growth == "CENTER" then
            local m = cfg.channelCenterMode
            if m == "SHRINK" or m == "EDGES" then return m end
        elseif cfg.channelFill ~= "FILL" then
            return "SHRINK"
        end
    end
    return "OUT"
end

-- Fills the bar from both ends inward to progress pct: the fill texture
-- covers the low end (left or bottom) and a second piece the high end.
function CastBar:ApplyEdgesFill(pct)
    if not self.fillTexture2 then
        self.fillTexture2 = self.fillTexture:GetParent():CreateTexture(nil, "ARTWORK")
        self:PaintFill(self.fillState or "NORMAL")
    end
    local w, h = self.frame:GetWidth(), self.frame:GetHeight()
    local vertical = self.config.orientation == "VERTICAL"
    local half = math.max(0.5, (vertical and h or w) * pct / 2)
    local a, b = self.fillTexture, self.fillTexture2
    a:ClearAllPoints()
    b:ClearAllPoints()
    if vertical then
        a:SetSize(w, half); a:SetPoint("BOTTOM", self.frame, "BOTTOM", 0, 0)
        b:SetSize(w, half); b:SetPoint("TOP", self.frame, "TOP", 0, 0)
    else
        a:SetSize(half, h); a:SetPoint("LEFT", self.frame, "LEFT", 0, 0)
        b:SetSize(half, h); b:SetPoint("RIGHT", self.frame, "RIGHT", 0, 0)
    end
    b:Show()
end

-- Hides the second fill piece (used only while filling from both ends).
function CastBar:HideEdgesFill()
    if self.fillTexture2 then self.fillTexture2:Hide() end
end

-- Moves the bar to the stage reached at progress pct when it changed:
-- repaints the fill and the number on the icon.
function CastBar:UpdateStage(pct)
    local info = self.info
    local n = (info and info.stageFracs) and AC.StageAt(info.stageFracs, pct) or nil
    if n == self.empowerStage then return end
    self.empowerStage = n
    self:PaintFill(self:CurrentFillState())
    self:ShowStageNumber()
end

-- Where the stages of a sample empowered cast start (see PreviewCast).
AC.SAMPLE_STAGES = { 0.3, 0.52, 0.74, 0.9 }

-- The most stage lines a bar keeps (two per stage with center growth).
AC.MAX_STAGE_TICKS = 10

-- Shows the stage lines of the cast on the bar, or hides them when it is
-- not an empowered cast or the setting is off.
function CastBar:ShowStages()
    local info = self.info
    local fracs = info and self.config.showEmpowerStages ~= false and info.stageFracs or nil
    if not fracs and not self.stageTicks then return end
    if not self.stageTicks then
        self.stageTicks = {}
        local layer = self.stageLayer or CreateFrame("Frame", nil, self.frame)
        layer:SetAllPoints(self.frame)
        layer:SetFrameLevel(self.frame:GetFrameLevel() + 5)
        self.stageLayer = layer
        for i = 1, AC.MAX_STAGE_TICKS do
            local t = layer:CreateTexture(nil, "OVERLAY")
            t:SetColorTexture(1, 1, 1, 0.85)
            t:Hide()
            self.stageTicks[i] = t
        end
    end
    AC.PlaceStageTicks(self.stageTicks, self.frame, self.config.orientation, self.config.growth, fracs)
end

-- Returns whether info (from CastBar:ReadCastInfo) is the cast on the
-- bar: true, false, or nil when the IDs can't tell.
function CastBar:IsShownCast(info)
    local cur = self.info
    if not cur or not info then return nil end
    return SameIDs(info.castGUID, info.castBarID, cur.castGUID, cur.castBarID)
end

-- Returns whether an event's cast GUID and castBarID belong to the cast on
-- the bar: true, false, or nil when the IDs can't tell.
function CastBar:MatchEvent(castGUID, castBarID)
    local cur = self.info
    if not cur then return nil end
    return SameIDs(castGUID, castBarID, cur.castGUID, cur.castBarID)
end

--------------------------------------------------------------------------
-- Cast events
--------------------------------------------------------------------------

-- How far past its end time (milliseconds) a cast may run with no stop
-- event before the bar asks the game and ends it (CastBar:CheckOverdue).
AC.OVERDUE_MS = 500

-- Starts the per-frame update. An error in it is kept in self.lastError
-- (shown by /studio castdebug) and ends the cast display, so the bar
-- never stays up.
function CastBar:StartTicking()
    self.frame:SetScript("OnUpdate", function()
        local ok, err = pcall(self.OnUpdateTick, self)
        if not ok then
            self.lastError = tostring(err)
            pcall(self.CastStop, self)
        end
    end)
end

-- Starts showing a cast or channel: name, icon and fill, and the
-- per-frame update. info is the cast to show (read from the game when not
-- given); castGUID and castBarID, from a start event, fill in IDs the
-- game's reply leaves out. Ends the display when there is no cast or the
-- bar is off.
function CastBar:CastStart(castGUID, castBarID, info)
    info = info or self:ReadCastInfo()
    if not info or not self.config.enabled then
        self:CastStop()
        return
    end
    info.castGUID = info.castGUID or ReadableID(castGUID)
    info.castBarID = info.castBarID or Readable(castBarID)
    self.casting = true
    self.failing = false
    self.info = info
    self:RememberCast(info)

    self:SetIconOnly(false)
    self.frame:Show()
    if Present(info.name) then self.nameText:SetText(info.name) else self.nameText:SetText("") end
    self:FitName()
    if Present(info.texture) then AC.SetIconTexture(self, info.texture) end
    self.empowerStage = info.stageFracs and 0 or nil
    self:ShowStageNumber()
    self:PaintFill(info.notInterruptible and "LOCKED" or "NORMAL")
    self:ShowLag(info.estimated and 0 or AC.LagFraction(info.endTime - info.startTime))
    if info.estimated then self.timeText:SetText("") end
    self:ShowStages()
    self:StartTicking()
end

-- Re-reads the cast's timing after it is delayed or a channel updates.
-- The cast GUID from its start event is kept for a channel, whose reply
-- has none.
function CastBar:CastUpdate()
    if not self.casting then return end
    local info = self:ReadCastInfo()
    if not info or self:IsShownCast(info) == false then return end
    info.castGUID = info.castGUID or (self.info and self.info.castGUID)
    self.info = info
    self:ShowStages()
end

-- Ends the cast display, then hides a locked bar or shows the sample fill
-- on an unlocked one. Test values start their sample cast again. A
-- real cast's end is kept in self.lastStop (see CastBar:JustStopped).
function CastBar:CastStop()
    local ended = self.info
    if ended and not ended.instant and not ended.sample then
        self.lastStop = { time = GetTime(), spellID = ended.spellID }
    end
    self.casting = false
    self.failing = false
    self.info = nil
    self.frame:SetScript("OnUpdate", nil)
    self:ShowLag(0)
    self:ShowStages()
    self.empowerStage = nil
    self:ShowStageNumber()
    self:DrawStageSections(0)
    self:HideEdgesFill()
    self:SetIconOnly(false)
    if self.testing then
        self:PreviewCast(3, true)
    elseif self.config.locked then
        self.frame:Hide()
    else
        self:PreviewFill()
    end
end

-- Ends the cast on the bar, unless the game reports another cast or
-- channel going, which is then shown instead. ended names the channel or
-- empowered cast that just stopped: the game can still report it for a
-- moment after its stop, and it is not followed (that would start it over
-- with new times, as if it had not ended).
function CastBar:EndOrFollow(ended)
    local fresh = self:ReadCastInfo()
    if fresh and ended and fresh.channeling and ended.channeling
        and fresh.spellID and fresh.spellID == ended.spellID then
        fresh = nil
    end
    if fresh and self:IsShownCast(fresh) ~= true then
        self:CastStart(nil, nil, fresh)
    else
        self:CastStop()
    end
end

-- Handles a stop event. A stop that belongs to another cast (one that
-- ended after the next cast had started) is ignored. Otherwise the cast
-- ends, or the bar follows the cast the game reports going. A stop with
-- no cast on the bar hides a locked bar. channelStop is true for a
-- channel or empowered stop (see CastBar:EndOrFollow).
function CastBar:HandleStop(castGUID, castBarID, channelStop)
    if not self.casting then
        self:CastStop()
        return
    end
    if self.failing then return end
    if self.info.sample then return end
    if self:MatchEvent(castGUID, castBarID) == false then return end
    self:EndOrFollow(channelStop and self.info or nil)
end

-- How much of a channel (milliseconds) must be left when it stops for the
-- stop to count as cut short (moved, cancelled or stopped by the player).
AC.EARLY_STOP_MS = 250

-- Returns true when a channel or empowered cast on the bar stopped well
-- before its end time, or the game says it did not complete.
function CastBar:StoppedEarly(complete)
    if not IsHidden(complete) and complete == false then return true end
    local info = self.info
    if not info or info.estimated or not info.endTime or IsHidden(info.endTime) then return false end
    local ok, left = pcall(function() return info.endTime - GetTime() * 1000 end)
    return ok and type(left) == "number" and left > AC.EARLY_STOP_MS
end

-- Handles a channel or empowered cast stopping. One stopped by someone
-- else (interruptedBy is given) shows as interrupted, like the game's own
-- bar. One stopped early by the player shakes the bar (when the shake is
-- on) and ends. Otherwise it is handled like any stop.
function CastBar:HandleChannelStop(castGUID, castBarID, interruptedBy, complete)
    if self.casting and not self.failing and not self.info.sample
        and self:MatchEvent(castGUID, castBarID) ~= false then
        -- A hidden interrupter still means someone interrupted it; it is
        -- only checked with type(), never compared.
        if type(interruptedBy) ~= "nil" then
            self:CastFail("INTERRUPTED")
            return
        end
        if self:StoppedEarly(complete) then self:Shake() end
    end
    self:HandleStop(castGUID, castBarID, true)
end

-- Handles a failed or interrupted event. It shows only for the cast on
-- the bar. When the IDs can't tell, it is ignored while the game still
-- reports a cast going (a queued press failed) and on an instant cast or
-- a sample cast.
function CastBar:HandleFail(reason, castGUID, castBarID)
    if not self.casting or self.failing then return end
    local match = self:MatchEvent(castGUID, castBarID)
    if match == false then return end
    if match == nil then
        if self.info.instant or self.info.sample or self:ReadCastInfo() then return end
    end
    self:CastFail(reason)
end

-- Shakes the bar the way the game's cast bar shakes on an interrupt. It is
-- called whenever a cast is cut short: interrupted, failed, or a channel
-- or empowered cast stopped early.
-- Does nothing when the setting is off (unless force is true, for the
-- tab's test button) or when the game's "Shake UI" motion setting
-- (the ShakeStrengthUI setting) is 0, as the game's own bar does.
-- strength overrides the saved one (1, 2 or 4). Returns true when it
-- played.
function CastBar:Shake(force, strength)
    local cfg = self.config or {}
    if not force and not cfg.shakeOnInterrupt then return false end
    if not self.frame then return false end
    if type(GetCVar) == "function" then
        local ok, value = pcall(GetCVar, "ShakeStrengthUI")
        if ok and tonumber(value) == 0 then return false end
    end
    local m = tonumber(strength or cfg.shakeStrength) or 1
    if m <= 0 then m = 1 end
    if not self.shakeGroup then
        local ok, group = pcall(self.frame.CreateAnimationGroup, self.frame)
        if not ok or not group then return false end
        group:SetLooping("NONE")
        self.shakeGroup, self.shakeSteps = group, {}
        for i, step in ipairs(AC.SHAKE_STEPS) do
            local a = group:CreateAnimation("Translation")
            a:SetOrder(i)
            a:SetDuration(step[3])
            a:SetStartDelay(step[4])
            self.shakeSteps[i] = a
        end
    end
    for i, step in ipairs(AC.SHAKE_STEPS) do
        self.shakeSteps[i]:SetOffset(step[1] * m, step[2] * m)
    end
    self.shakeGroup:Stop()
    self.shakeGroup:Play()
    return true
end

-- Shows a failed or interrupted cast: a full bar in the fail color with
-- the game's Failed or Interrupted text and no spark, cleared after 0.8
-- seconds unless another failure replaced it.
function CastBar:CastFail(reason)
    if not self.casting then return end
    self.failing = true
    self:PaintFill("FAILED")
    self:DrawStageSections(0)
    self:HideEdgesFill()
    self.spark:Hide()
    self.spark2:Hide()
    self.nameText:SetText(reason == "FAILED" and FAILED or INTERRUPTED)
    self:Shake()
    AC.ApplyFillGeometry(self.fillTexture, self.frame, self.config.orientation, self.config.growth, 1)
    self:ApplyModelFillMode(1)
    self.frame:SetScript("OnUpdate", nil)

    local token = {}
    self._failToken = token
    C_Timer.After(0.8, function()
        if self._failToken == token and self.failing then self:CastStop() end
    end)
end

-- Records whether the cast can be interrupted and repaints the fill.
function CastBar:CastInterruptible(notInterruptible)
    if self.info then self.info.notInterruptible = notInterruptible end
    if self.casting and not self.failing then
        self:PaintFill(notInterruptible and "LOCKED" or "NORMAL")
    end
end

-- Runs when the cast on the bar is AC.OVERDUE_MS past its end with no
-- stop event. The game is asked: with no cast going the bar ends; a cast
-- whose times are hidden keeps the bar full until its stop; a cast that
-- ends later (delayed, or one whose start was missed) is shown. Returns
-- true when the bar ended.
function CastBar:CheckOverdue(now)
    local fresh = self:ReadCastInfo()
    if fresh and fresh.estimated then return false end
    if fresh and fresh.endTime > now then
        self:CastStart(nil, nil, fresh)
        return false
    end
    self:CastStop()
    return true
end

--------------------------------------------------------------------------
-- Instant casts
-- A spell with no cast time sends only UNIT_SPELLCAST_SUCCEEDED. With
-- showInstant on, the bar shows that spell full for the global cooldown,
-- then ends as a cast does. Skipped: a success that belongs to a cast or
-- channel the bar showed (it arrives around that cast's stop), a success
-- just after a cast ended whose IDs can't tell it apart from that cast
-- (CastBar:JustStopped), any success while a cast or channel is going (a
-- queued cast keeps the bar), auto attacks, passive spells, profession
-- crafts and spells that aren't the player's own (hidden spells the game
-- casts on its own, and items).
--------------------------------------------------------------------------

-- The global cooldown's spell; its cooldown is never hidden in combat.
AC.GCD_SPELL_ID = 61304
-- How long an instant cast shows when the global cooldown can't be read.
AC.INSTANT_FALLBACK = 1.5
-- Auto Attack, Auto Shot and Shoot.
AC.AUTO_ATTACK_SPELLS = { [6603] = true, [75] = true, [5019] = true }
-- How many recent casts' IDs are remembered.
local RECENT_CASTS = 4
-- How long (seconds) after a cast ends a success may still be that cast's.
AC.SUCCESS_WINDOW = 0.5

-- Returns the global cooldown's length in seconds, or the fallback when
-- it can't be read or isn't running.
function AC.GlobalCooldown()
    if C_Spell and C_Spell.GetSpellCooldown then
        local ok, cd = pcall(C_Spell.GetSpellCooldown, AC.GCD_SPELL_ID)
        local d = ok and type(cd) == "table" and Readable(cd.duration) or nil
        if d and d > 0 and d <= 5 then return d end
    end
    return AC.INSTANT_FALLBACK
end

-- Returns true when the game says yes to fn(...); false when fn is
-- missing, errors or answers with a hidden value.
local function Ask(fn, ...)
    if type(fn) ~= "function" then return false end
    local ok, v = pcall(fn, ...)
    if not ok or IsHidden(v) then return false end
    return v and true or false
end

-- Returns true when spellID has a place in the player's spellbook (a
-- class, spec or general spell), read with
-- C_SpellBook.FindSpellBookSlotForSpell.
function AC.HasSpellBookSlot(spellID)
    local book = C_SpellBook
    if type(book) ~= "table" or type(book.FindSpellBookSlotForSpell) ~= "function" then return false end
    local ok, slot = pcall(book.FindSpellBookSlotForSpell, spellID)
    slot = ok and Readable(slot) or nil
    return slot ~= nil and slot > 0
end

-- Returns true when spellID is a profession recipe: the game names a
-- profession for it, or has recipe details for it. A spell with a place
-- in the spellbook is never one: the game gives recipe details for some
-- class spells too.
function AC.IsCraftSpell(spellID)
    if AC.HasSpellBookSlot(spellID) then return false end
    local trade = C_TradeSkillUI
    if type(trade) ~= "table" then return false end
    if type(trade.GetProfessionInfoByRecipeID) == "function" then
        local ok, info = pcall(trade.GetProfessionInfoByRecipeID, spellID)
        local id = ok and type(info) == "table" and Readable(info.professionID) or nil
        if id and id > 0 then return true end
    end
    if type(trade.GetRecipeInfo) == "function" then
        local ok, info = pcall(trade.GetRecipeInfo, spellID)
        if ok and type(info) == "table" and not IsHidden(info) then return true end
    end
    return false
end

-- Returns the name and icon of a spell an instant cast may show, or nil
-- for auto attacks, passive spells, profession crafts and spells that
-- aren't in the player's spellbook (with talent replacements counted).
-- The third value is the reason, in plain words, when nothing is
-- returned (kept for /studio castdebug).
function AC.InstantSpellInfo(spellID)
    local hidden = IsHidden(spellID)
    spellID = Readable(spellID)
    if not spellID then return nil, nil, hidden and "the game hid the spell" or "no spell" end
    if AC.AUTO_ATTACK_SPELLS[spellID] then return nil, nil, "auto attack" end
    local book = C_SpellBook or {}
    local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
    if not Ask(book.IsSpellKnownOrInSpellBook, spellID, bank, true) then return nil, nil, "not in your spellbook" end
    if C_Spell and Ask(C_Spell.IsSpellPassive, spellID) then return nil, nil, "a passive spell" end
    if AC.IsCraftSpell(spellID) then return nil, nil, "a profession craft" end
    if not (C_Spell and C_Spell.GetSpellInfo) then return nil, nil, "no spell details" end
    local ok, si = pcall(C_Spell.GetSpellInfo, spellID)
    if not ok or type(si) ~= "table" or type(si.name) ~= "string" or IsHidden(si.name) then return nil, nil, "no spell details" end
    return si.name, si.iconID or si.originalIconID
end

-- Returns true when spellID summons a mount (C_MountJournal).
function AC.IsMountSpell(spellID)
    local mj = C_MountJournal
    if type(mj) ~= "table" or type(mj.GetMountFromSpell) ~= "function" then return false end
    local ok, id = pcall(mj.GetMountFromSpell, spellID)
    id = ok and Readable(id) or nil
    return id ~= nil and id > 0
end

-- Returns true when spellID is on the spellbook's first line, the
-- general spells (racials among them).
function AC.IsGeneralSpell(spellID)
    local book = C_SpellBook
    if type(book) ~= "table" or type(book.FindSpellBookSlotForSpell) ~= "function"
        or type(book.GetSpellBookSkillLineInfo) ~= "function" then return false end
    local ok, slot = pcall(book.FindSpellBookSlotForSpell, spellID)
    slot = ok and Readable(slot) or nil
    if not slot then return false end
    local okL, line = pcall(book.GetSpellBookSkillLineInfo, 1)
    if not okL or type(line) ~= "table" then return false end
    local first = (Readable(line.itemIndexOffset) or 0) + 1
    local last = first + (Readable(line.numSpellBookItems) or 0) - 1
    return slot >= first and slot <= last
end

-- Returns true when no global cooldown is running (the spell just cast
-- did not start one). A hidden or unreadable cooldown counts as running.
function AC.NoGlobalCooldown()
    if not (C_Spell and C_Spell.GetSpellCooldown) then return false end
    local ok, cd = pcall(C_Spell.GetSpellCooldown, AC.GCD_SPELL_ID)
    local d = ok and type(cd) == "table" and Readable(cd.duration) or nil
    return d ~= nil and d == 0
end

-- Items with a use (in your bags or worn: potions, healthstones, food,
-- on-use trinkets), by the spell each one casts: spellID -> { itemID,
-- name, icon }. Entries are only added, so a potion still counts after
-- you drink the last one.
AC.consumableSpells = {}

-- Adds itemID to AC.consumableSpells when it has a use.
local function KeepUsableItem(itemID)
    local item = C_Item
    local okS, _, spellID = pcall(item.GetItemSpell, itemID)
    spellID = okS and Readable(spellID) or nil
    if not spellID or AC.consumableSpells[spellID] then return end
    local okC, _, _, _, _, icon = pcall(item.GetItemInfoInstant, itemID)
    local okName, name = pcall(item.GetItemNameByID, itemID)
    AC.consumableSpells[spellID] = { itemID = itemID, icon = okC and icon or nil,
        name = (okName and type(name) == "string") and name or nil }
end

-- Reads every item with a use in your bags and on you (C_Container,
-- GetInventoryItemID, C_Item.GetItemSpell) into AC.consumableSpells.
function AC.ScanConsumables()
    local cont, item = C_Container, C_Item
    if type(item) ~= "table" or type(item.GetItemSpell) ~= "function" then return end
    if type(cont) == "table" and type(cont.GetContainerNumSlots) == "function" and type(cont.GetContainerItemID) == "function" then
        for bag = 0, 5 do
            local okN, n = pcall(cont.GetContainerNumSlots, bag)
            for slot = 1, (okN and tonumber(n) or 0) do
                local okI, itemID = pcall(cont.GetContainerItemID, bag, slot)
                itemID = okI and Readable(itemID) or nil
                if itemID then KeepUsableItem(itemID) end
            end
        end
    end
    if type(GetInventoryItemID) == "function" then
        for slot = 1, 19 do
            local ok, itemID = pcall(GetInventoryItemID, "player", slot)
            itemID = ok and Readable(itemID) or nil
            if itemID then KeepUsableItem(itemID) end
        end
    end
end

-- Returns the name and icon of the consumable that casts spellID, or nil.
-- The bags are read again when it isn't known yet.
function AC.ConsumableForSpell(spellID)
    if not spellID then return nil end
    local c = AC.consumableSpells[spellID]
    if not c then
        AC.ScanConsumables()
        c = AC.consumableSpells[spellID]
    end
    if not c then return nil end
    local name = c.name
    if not name and C_Spell and C_Spell.GetSpellInfo then
        local ok, si = pcall(C_Spell.GetSpellInfo, spellID)
        name = ok and type(si) == "table" and si.name or nil
    end
    return name or ("Item " .. tostring(c.itemID)), c.icon
end

-- Spells that go off when you jump again in the air: Glide (Evoker and
-- Demon Hunter) and Soar.
AC.GLIDE_SPELLS = { [358733] = true, [131347] = true, [369536] = true }

-- Returns why an instant cast of spellID is not shown under cfg's hide
-- settings, or nil when it may show.
function AC.InstantHiddenWhy(cfg, spellID)
    if type(cfg.instantHidden) == "table" and cfg.instantHidden[spellID] then return "on your hidden list" end
    if cfg.instantHideGlide ~= false and AC.GLIDE_SPELLS[spellID] then return "a glide from jumping" end
    if cfg.instantHideMounts and AC.IsMountSpell(spellID) then return "a mount" end
    if cfg.instantHideGeneral and AC.IsGeneralSpell(spellID) then return "a general or racial spell" end
    if cfg.instantHideOffGCD and AC.NoGlobalCooldown() then return "off the global cooldown" end
    return nil
end

-- How many instant casts the Instant Casts sub-tab lists as recent.
AC.RECENT_INSTANTS = 6

-- Keeps an instant cast the bar showed, newest first, for the sub-tab's
-- Recent list.
function CastBar:RememberInstant(spellID, name, icon)
    self.recentInstants = self.recentInstants or {}
    for i = #self.recentInstants, 1, -1 do
        if self.recentInstants[i].spellID == spellID then table.remove(self.recentInstants, i) end
    end
    table.insert(self.recentInstants, 1, { spellID = spellID, name = name, icon = icon })
    self.recentInstants[AC.RECENT_INSTANTS + 1] = nil
    if AC.OnRecentInstant then pcall(AC.OnRecentInstant) end
end

-- How many instant cast checks /studio castdebug lists.
AC.INSTANT_LOG_SIZE = 6

-- Keeps one line on what the bar did with a success event, newest first.
function CastBar:LogInstant(spellID, result)
    self.instantLog = self.instantLog or {}
    local id = Readable(spellID)
    table.insert(self.instantLog, 1, string.format("%.1f spell %s: %s", GetTime(), id and tostring(id) or "hidden", result))
    self.instantLog[AC.INSTANT_LOG_SIZE + 1] = nil
end

-- Remembers the IDs of a cast the bar showed, keeping the last few.
function CastBar:RememberCast(info)
    if not info.castGUID and not info.castBarID then return end
    self.recentCasts = self.recentCasts or {}
    table.insert(self.recentCasts, 1, { info.castGUID, info.castBarID })
    self.recentCasts[RECENT_CASTS + 1] = nil
end

-- Returns true when castGUID or castBarID belongs to a cast the bar
-- showed.
function CastBar:WasShown(castGUID, castBarID)
    for _, ids in ipairs(self.recentCasts or {}) do
        if SameIDs(castGUID, castBarID, ids[1], ids[2]) == true then return true end
    end
    return false
end

-- Returns true when a success for spellID may belong to the cast that
-- just ended: it came within AC.SUCCESS_WINDOW seconds of that end, and
-- the spell is the same one or either spell can't be read.
function CastBar:JustStopped(spellID)
    local last = self.lastStop
    if not last or GetTime() - last.time > AC.SUCCESS_WINDOW then return false end
    local id = Readable(spellID)
    return not id or not last.spellID or id == last.spellID
end

-- Where the instant cast name sits against the icon: its point, the
-- icon's point and the offset.
AC.INSTANT_NAME_SPOTS = {
    ABOVE = { "BOTTOM", "TOP", 0, 3 },
    BELOW = { "TOP", "BOTTOM", 0, -3 },
    LEFT = { "RIGHT", "LEFT", -4, 0 },
    RIGHT = { "LEFT", "RIGHT", 4, 0 },
}

-- Shows name beside the icon of an icon-only instant cast, where the
-- setting puts it, or hides it (name nil, or the setting "NONE").
function CastBar:ShowInstantName(name)
    local spot = name and AC.INSTANT_NAME_SPOTS[self.config.instantNamePos or "ABOVE"]
    if not spot or not self.iconFrame then
        if self.instantName then self.instantName:Hide() end
        return
    end
    if not self.instantName then
        local layer = CreateFrame("Frame", nil, self.iconFrame)
        self.instantNameFrame = layer
        layer:SetAllPoints(self.iconFrame)
        layer:SetFrameLevel(self.iconFrame:GetFrameLevel() + 10)
        local fs = layer:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        fs:SetWordWrap(false)
        self.instantName = fs
    end
    local fs = self.instantName
    self:LayerInstantName()
    local path = self.nameText:GetFont()
    local size = math.max(6, math.min(32, tonumber(self.config.instantNameSize) or 12))
    if path then pcall(fs.SetFont, fs, path, size, "OUTLINE") end
    local c = type(self.config.instantNameColor) == "table" and self.config.instantNameColor or { 1, 1, 1, 1 }
    fs:SetTextColor(c[1] or 1, c[2] or 1, c[3] or 1, c[4] or 1)
    fs:ClearAllPoints()
    fs:SetPoint(spot[1], self.iconFrame, spot[2], spot[3], spot[4])
    fs:SetText(name)
    fs:Show()
end

-- Puts the instant cast name on its own layer. A fixed strata stays when
-- the bar's changes.
function CastBar:LayerInstantName()
    local layer = self.instantNameFrame
    if not layer then return end
    local own = self.config.instantNameLayer
    local strata = (own == "HIGH" or own == "TOOLTIP") and own or nil
    pcall(function() layer:SetFixedFrameStrata(false) end)
    pcall(layer.SetFrameStrata, layer, strata or self.iconFrame:GetFrameStrata())
    pcall(layer.SetFrameLevel, layer, strata == "TOOLTIP" and 9000 or self.iconFrame:GetFrameLevel() + 10)
    if strata then pcall(function() layer:SetFixedFrameStrata(true) end) end
end

-- Shows only the spell icon (on) or the whole bar (off): the bar fades
-- out and the icon ignores the fade.
function CastBar:SetIconOnly(on)
    on = on and true or false
    if not on then self:ShowInstantName(nil) end
    if self.iconOnly == on then return end
    self.iconOnly = on
    self.frame:SetAlpha(on and 0 or 1)
    if self.iconFrame and self.iconFrame.SetIgnoreParentAlpha then
        pcall(self.iconFrame.SetIgnoreParentAlpha, self.iconFrame, on)
    end
end

-- Shows an instant cast of spellID: its name and icon on a full bar for
-- the global cooldown (AC.GlobalCooldown), then ends as a cast does.
-- Does nothing when the setting is off or the success isn't an instant
-- cast the bar should show (see the section notes).
function CastBar:InstantCast(castGUID, spellID, castBarID)
    if not self.config.showInstant then return end
    if self:WasShown(castGUID, castBarID) then return end
    if self.casting and self.info and not self.info.instant and not self.info.sample then
        self:LogInstant(spellID, "skipped, a cast was on the bar")
        return
    end
    if self:ReadCastInfo() then
        self:LogInstant(spellID, "skipped, the game still reports a cast")
        return
    end
    if self:JustStopped(spellID) then
        self:LogInstant(spellID, "skipped, the end of the cast just shown")
        return
    end
    local name, icon, why = AC.InstantSpellInfo(spellID)
    if not name and why == "not in your spellbook" and self.config.instantShowConsumables then
        name, icon = AC.ConsumableForSpell(Readable(spellID))
        if not name then why = "not in your spellbook or an item you have" end
    end
    if not name then
        self:LogInstant(spellID, "skipped, " .. tostring(why))
        return
    end
    local hidden = AC.InstantHiddenWhy(self.config, Readable(spellID))
    if hidden then
        self:LogInstant(spellID, "skipped, " .. hidden)
        return
    end
    self:RememberInstant(Readable(spellID), name, icon)

    local duration = AC.GlobalCooldown()
    self:LogInstant(spellID, string.format("shown for %.2fs", duration))
    local now = GetTime() * 1000
    local info = { channeling = false, instant = true, name = name, texture = icon,
        startTime = now, endTime = now + duration * 1000, notInterruptible = false,
        castGUID = ReadableID(castGUID), castBarID = Readable(castBarID), spellID = Readable(spellID) }
    self.casting = true
    self.failing = false
    self.info = info
    self:RememberCast(info)
    C_Timer.After(duration, function()
        if self.info == info then self:CastStop() end
    end)

    self.frame:Show()
    self:SetIconOnly(self.config.instantIconOnly ~= false and self.config.showIcon ~= false)
    if self.iconOnly then self:ShowInstantName(name) end
    self.nameText:SetText(name)
    AC.SetIconTexture(self, icon or AC.FALLBACK_ICON)
    self:PaintFill("NORMAL")
    self:ShowLag(0)
    self.timeText:SetText("")
    self:StartTicking()
    self:OnUpdateTick()
end

--------------------------------------------------------------------------
-- Spark, per-frame update and sample casts
--------------------------------------------------------------------------

-- Shows the lag zone at frac of the bar in the lag color, inside or
-- outside the bar at the chosen ends (see AC.PlaceLag), or hides it when
-- the lag zone is off. frac is kept for redraws.
function CastBar:ShowLag(frac)
    self.lagFrac = frac or 0
    local cfg = self.config
    if not cfg.showLag then
        self.lag1:Hide()
        self.lag2:Hide()
        return
    end
    local c = type(cfg.lagColor) == "table" and cfg.lagColor or { 1, 0, 0, 0.5 }
    for _, t in ipairs({ self.lag1, self.lag2 }) do t:SetColorTexture(c[1] or 1, c[2] or 0, c[3] or 0, c[4] or 0.5) end
    AC.PlaceLag(self.lag1, self.lag2, self.frame, cfg.orientation, cfg.growth, self.lagFrac, cfg.lagPlacement, cfg.lagSide)
end

-- A Normal spark's thickness, and how much thicker a Thick one is.
AC.SPARK_WIDTH = 8
AC.SPARK_THICK = 2
-- The part of the spark texture, along its length, that holds the line.
-- The rest is see-through, so drawing the whole texture at the bar's
-- height left the line only about half as long as the bar is tall
-- (seen in game). Only this part is drawn, so the line spans the bar.
AC.SPARK_LINE_START, AC.SPARK_LINE_END = 0.25, 0.75

-- Sets the spark texture's coordinates to draw only its line part:
-- upright on a horizontal bar, turned a quarter turn on a vertical bar.
function AC.SetSparkTexCoord(tex, vertical)
    local a, b = AC.SPARK_LINE_START, AC.SPARK_LINE_END
    if vertical then
        -- Corners in the order upper left, lower left, upper right, lower
        -- right: the texture's length runs along the bar's width.
        tex:SetTexCoord(0, a, 1, a, 0, b, 1, b)
    else
        tex:SetTexCoord(0, 1, a, b)
    end
end

-- Places the spark at the fill's leading edge, sizes and tints it, and
-- shows or hides it.
-- Center growth has two leading edges and uses both sparks, mirrored.
function CastBar:PositionSpark(pct)
    local cfg = self.config
    local w, h = self.frame:GetWidth(), self.frame:GetHeight()
    local visible = cfg.sparkEnabled and AC.ComputeSparkVisible(cfg.sparkShowMode, pct) or false
    local vertical = cfg.orientation == "VERTICAL"

    self.spark:ClearAllPoints()
    self.spark2:ClearAllPoints()
    for _, s in ipairs({ { self.spark, cfg.sparkSize, cfg.sparkColor }, { self.spark2, cfg.spark2Size, cfg.spark2Color } }) do
        local t = AC.SPARK_WIDTH * (s[2] == "THICK" and AC.SPARK_THICK or 1)
        if vertical then s[1]:SetSize(w, t) else s[1]:SetSize(t, h) end
        pcall(AC.SetSparkTexCoord, s[1], vertical)
        local c = type(s[3]) == "table" and s[3] or { 1, 1, 1, 1 }
        s[1]:SetVertexColor(c[1] or 1, c[2] or 1, c[3] or 1, 1)
    end

    if cfg.growth == "CENTER" then
        if vertical then
            self.spark:SetPoint("CENTER", self.frame, "BOTTOM", 0, h / 2 + (h * pct) / 2)
            self.spark2:SetPoint("CENTER", self.frame, "BOTTOM", 0, h / 2 - (h * pct) / 2)
        else
            self.spark:SetPoint("CENTER", self.frame, "LEFT", w / 2 + (w * pct) / 2, 0)
            self.spark2:SetPoint("CENTER", self.frame, "LEFT", w / 2 - (w * pct) / 2, 0)
        end
        self.spark:SetShown(visible)
        self.spark2:SetShown(visible)
    else
        local reverse = cfg.growth == "REVERSE"
        if vertical then
            self.spark:SetPoint("CENTER", self.frame, "BOTTOM", 0, reverse and (h - h * pct) or (h * pct))
        else
            self.spark:SetPoint("CENTER", self.frame, "LEFT", reverse and (w - w * pct) or (w * pct), 0)
        end
        self.spark:SetShown(visible)
        self.spark2:SetShown(false)
    end
end

-- Runs every frame during a cast: works out the progress from the start
-- and end times, then updates the fill, sparks, model and time left. A
-- looping sample cast starts over when it reaches the end. A real cast
-- AC.OVERDUE_MS past its end with no stop event is checked with the game
-- (CastBar:CheckOverdue), which ends it when nothing is going.
function CastBar:OnUpdateTick()
    local info = self.info
    if not info then return end
    local now = GetTime() * 1000
    if not info.sample and now > (info.endTime or 0) + AC.OVERDUE_MS then
        if self:CheckOverdue(now) then return end
        info = self.info
        if not info then return end
    end
    local duration = (info.endTime or 0) - (info.startTime or 0)
    if info.loop and duration > 0 and now >= info.endTime then
        info.startTime, info.endTime = now, now + duration
    end
    local pct = 0
    if info.instant then
        pct = 1
    elseif duration > 0 then
        pct = (now - info.startTime) / duration
    end
    pct = math.max(0, math.min(1, pct))

    local mode = AC.ChannelMode(self.config, info)
    if mode == "EDGES" then
        -- The 3D model and fill texture show whole; only the color fill and
        -- the sparks move in from the ends.
        self:ApplyEdgesFill(pct)
        self:PositionSpark(1 - pct)
        self:ApplyModelFillMode(1)
    else
        self:HideEdgesFill()
        local shown = mode == "SHRINK" and (1 - pct) or pct
        AC.ApplyFillGeometry(self.fillTexture, self.frame, self.config.orientation, self.config.growth, shown)
        if info.stageFracs or self.empowerStage then self:UpdateStage(pct) end
        if info.stageFracs or self.sectionTex then self:DrawStageSections(pct) end
        self:PositionSpark(shown)
        self:ApplyModelFillMode(shown)
    end
    if self.config.showTime and not info.instant and not info.estimated then
        self.timeText:SetText(string.format("%.1f", math.max(0, ((info.endTime or 0) - now) / 1000)))
    end
end

-- Plays a sample cast of the sample spell, duration seconds long (3 by
-- default), so the bar's look can be checked without casting. loop keeps
-- it repeating until the cast is stopped.
function CastBar:PreviewCast(duration, loop, empowered, channel)
    if AC.IsDeleted() then return end
    duration = duration or 3
    self.casting = true
    self.failing = false
    local now = GetTime() * 1000
    self.empowerStage = empowered and 0 or nil
    self:ShowStageNumber()
    self:SetIconOnly(false)
    self.info = {
        stageFracs = empowered and AC.SAMPLE_STAGES or nil,
        channeling = channel and true or false,
        name = AC.SampleName(),
        texture = AC.SampleIcon(),
        startTime = now,
        endTime = now + duration * 1000,
        notInterruptible = false,
        sample = true,
        loop = loop and true or false,
    }
    self.frame:Show()
    self.nameText:SetText(self.info.name)
    self:FitName()
    AC.SetIconTexture(self, self.info.texture)
    self:PaintFill("NORMAL")
    self:ShowLag(AC.SAMPLE_LAG)
    self:ShowStages()
    self:StartTicking()

    if not loop then
        local token = {}
        self._previewToken = token
        local info = self.info
        C_Timer.After(duration, function()
            if self._previewToken == token and self.info == info then self:CastStop() end
        end)
    end
end

-- Turns test values on or off: a looping sample cast while on.
function CastBar:SetTesting(on)
    self.testing = on and true or false
    if self.testing then
        if not self.casting then self:PreviewCast(3, true) end
    elseif self.info and self.info.sample then
        self:CastStop()
    end
end

--------------------------------------------------------------------------
-- State report
-- Two chat lines describing the bar, for /studio castdebug.
--------------------------------------------------------------------------

-- Returns "yes" or "no".
local function YesNo(v) return v and "yes" or "no" end

-- Returns a frame's size as "WxH", rounded.
local function SizeText(f)
    local ok, w, h = pcall(function() return f:GetWidth(), f:GetHeight() end)
    if not ok then return "?" end
    return string.format("%dx%d", math.floor((tonumber(w) or 0) + 0.5), math.floor((tonumber(h) or 0) + 0.5))
end

-- Returns three lines describing the bar: whether it shows, its lock and
-- cast state and the cast on it; then its model, the model's actor and
-- scene (shown, size, frame level against the fill's), the clipping
-- area, and the last error; then the last few instant cast checks.
function CastBar:DebugLines()
    if not self.frame then return { "Cast bar: not built." } end
    local cfg, info = self.config, self.info
    local cast = "none"
    if info then
        local kind = info.sample and "sample" or info.instant and "instant" or info.channeling and "channel" or "cast"
        local left = (info.endTime or 0) - GetTime() * 1000
        cast = string.format("%s %s, ends in %.1fs%s", kind, tostring(info.name), left / 1000,
            info.estimated and " (times hidden)" or "")
    end
    local line1 = string.format("Cast bar: shown %s (on screen %s), locked %s, casting %s, failing %s, cast: %s.",
        YesNo(self.frame:IsShown()), YesNo(self.frame:IsVisible()), YesNo(cfg.locked), YesNo(self.casting),
        YesNo(self.failing), cast)

    local m = cfg.model or {}
    local actor = self.actor
    local file = "none"
    if actor and actor.GetModelFileID then
        local ok, id = pcall(actor.GetModelFileID, actor)
        if ok then file = tostring(id) end
    end
    local scene = self.modelScene
    local line2 = string.format("Model %s %s, %s: loaded %s, actor %s (model file %s), scene shown %s (on screen %s) %s level %d, fill level %d, clip %s. Last error: %s.",
        tostring(m.kind), tostring(m.id), m.fillMode == "REVEAL" and "Reveal" or "Static",
        YesNo(self.modelShown), YesNo(actor), file, YesNo(scene:IsShown()), YesNo(scene:IsVisible()),
        SizeText(scene), scene:GetFrameLevel() or 0, self.fillFrame:GetFrameLevel() or 0, SizeText(self.modelClip),
        tostring(self.lastError or self.modelError or "none"))
    local lines = { line1, line2 }
    local log = self.instantLog or {}
    if #log == 0 then
        lines[#lines + 1] = "Instant casts: none seen since login or /reload."
    else
        lines[#lines + 1] = "Instant casts, newest first: " .. table.concat(log, "; ") .. "."
    end
    return lines
end

--------------------------------------------------------------------------
-- Setup
--------------------------------------------------------------------------

-- The player cast events the bar listens for.
local EVENTS = {
    "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_EMPOWER_START",
    "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_EMPOWER_STOP",
    "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_CHANNEL_UPDATE", "UNIT_SPELLCAST_EMPOWER_UPDATE",
    "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED",
    "UNIT_SPELLCAST_INTERRUPTIBLE", "UNIT_SPELLCAST_NOT_INTERRUPTIBLE",
    "UNIT_SPELLCAST_SUCCEEDED",
}

-- Returns an event's castGUID, spellID and castBarID from the values
-- after its unit. Most cast events carry castGUID, spellID, castBarID;
-- channel stops and interrupts have interruptedBy before castBarID, and
-- empowered stops have complete and interruptedBy before it.
local function EventIDs(event, a1, a2, a3, a4, a5)
    if event == "UNIT_SPELLCAST_CHANNEL_STOP" or event == "UNIT_SPELLCAST_INTERRUPTED" then return a1, a2, a4, a3 end
    if event == "UNIT_SPELLCAST_EMPOWER_STOP" then return a1, a2, a5, a4, a3 end
    return a1, a2, a3
end

-- Handles one player cast event with its IDs (see EventIDs). Channel and
-- empowered stops also carry who interrupted them and whether they
-- completed.
function CastBar:OnCastEvent(event, castGUID, spellID, castBarID, interruptedBy, complete)
    if event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_CHANNEL_START" or event == "UNIT_SPELLCAST_EMPOWER_START" then
        self:CastStart(castGUID, castBarID)
    elseif event == "UNIT_SPELLCAST_CHANNEL_STOP" or event == "UNIT_SPELLCAST_EMPOWER_STOP" then
        self:HandleChannelStop(castGUID, castBarID, interruptedBy, complete)
    elseif event == "UNIT_SPELLCAST_STOP" then
        self:HandleStop(castGUID, castBarID)
    elseif event == "UNIT_SPELLCAST_DELAYED" or event == "UNIT_SPELLCAST_CHANNEL_UPDATE" or event == "UNIT_SPELLCAST_EMPOWER_UPDATE" then
        self:CastUpdate()
    elseif event == "UNIT_SPELLCAST_FAILED" then
        self:HandleFail("FAILED", castGUID, castBarID)
    elseif event == "UNIT_SPELLCAST_INTERRUPTED" then
        self:HandleFail("INTERRUPTED", castGUID, castBarID)
    elseif event == "UNIT_SPELLCAST_INTERRUPTIBLE" then
        self:CastInterruptible(false)
    elseif event == "UNIT_SPELLCAST_NOT_INTERRUPTIBLE" then
        self:CastInterruptible(true)
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        self:InstantCast(castGUID, spellID, castBarID)
    end
end

-- Builds the bar for a settings table, registers the player's cast
-- events and applies the settings. Empowered casts show like channels;
-- a success with no cast going may be an instant cast. An error while
-- handling an event is kept in self.lastError (shown by /studio
-- castdebug) and ends the cast display, so the bar never stays up.
function CastBar:Init(config)
    self.config = config
    self:Build()

    local ev = CreateFrame("Frame")
    self.eventFrame = ev
    for _, e in ipairs(EVENTS) do pcall(ev.RegisterUnitEvent, ev, e, UNIT) end
    ev:SetScript("OnEvent", function(_, event, unit, ...)
        if IsHidden(unit) or unit ~= UNIT or not self.config.enabled then return end
        local ok, err = pcall(self.OnCastEvent, self, event, EventIDs(event, ...))
        if not ok then
            self.lastError = tostring(err)
            pcall(self.CastStop, self)
        end
    end)

    self:ApplyAll()
end
