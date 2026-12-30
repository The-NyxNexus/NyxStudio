-- NyxStudio/Modules/Resources/Bar.lua
-- Last updated: December 29, 2026 10:30pm Pacific
--
-- One resource bar on screen. Builds its frames (a 3D model background, an
-- optional 2D art layer, a fill that is either smooth or a row of pips,
-- and an optional icon and ring), applies the bar's saved settings to
-- them, and shows new current and maximum values. The fill is one color, or a blend from the fill
-- color to the fill to color along the way the bar grows.

local ADDON_NAME, NS = ...
local AV = NS.AV
local AR = NS:Module("resources")

-- The Bar class. Every bar object uses this table for its methods.
local Bar = {}
Bar.__index = Bar
AR.Bar = Bar

--------------------------------------------------------------------------
-- Default settings for a new bar
--   orientation = "HORIZONTAL" | "VERTICAL" (which way the strip runs)
--   growth      = "FORWARD" | "REVERSE" | "CENTER" (which way it fills)
--------------------------------------------------------------------------

-- Each new bar is placed 24 pixels below the previous one so new bars do
-- not stack on top of each other.
local nextDefaultOffset = 0

-- Returns the settings of a bar's icon and ring: a round or square badge
-- on the bar with a ring round it, holding the resource's percent or
-- amount as text over a plain dark shape or the resource's icon.
--   shape    = "ROUND" | "SQUARE" | "TEXT" (the text alone, on the bar)
--   inside   = "PLAIN" (a dark shape) | "ICON" (the resource's icon) |
--              "CLASS" (the round class hall crest, in its gold frame) |
--              "HERO" (the icon of the hero talents in use)
--   position = "START" | "MIDDLE" | "END" along the bar
--   text     = "PERCENT" | "VALUE" | "NONE"
--   textSize = "SMALL" | "MEDIUM" | "LARGE"
--   font     = "" (the game's standard font) or a font file path
--   visibility = "ALWAYS" | "BELOW" | "ABOVE": the whole badge shows
--              always, or only while the percent (as shown, rounded) is
--              under or over threshold (1 to 100)
-- With matchBar on, the ring takes the bar's color (see AR.BadgeColor)
-- and the shape a very dark shade of it; otherwise both come from color.
function AR.CreateDefaultBadgeConfig()
    return {
        show = false,
        shape = "ROUND",
        inside = "PLAIN",
        showRing = true,
        -- The round ring's art ("DEFAULT" or a relic ring) and its glow
        -- ("NONE", "GLOW", "PULSE"); see AV.NewRingGlow.
        ringArt = "DEFAULT",
        glow = "NONE",
        -- The glow's color: with glowMatch on it takes the bar's fill
        -- color (AR.BadgeGlowColor); off, glowColor.
        glowMatch = true,
        glowColor = { 1, 1, 1, 1 },
        position = "START",
        size = 36,
        matchBar = true,
        color = { 0.2, 0.4, 1.0, 1 },
        text = "PERCENT",
        textSize = "MEDIUM",
        textColor = { 1, 1, 1, 1 },
        font = "",
        visibility = "ALWAYS",
        threshold = 75,
    }
end

-- Returns the settings table for a new bar with the given id.
function AR.CreateDefaultBarConfig(id)
    nextDefaultOffset = nextDefaultOffset + 24
    return {
        id = id,
        name = "New Bar",
        enabled = true,
        resource = "MANA",
        point = "CENTER",
        relativePoint = "CENTER",
        x = 0,
        y = -200 - nextDefaultOffset,
        -- anchorFrameName nil anchors the bar to the screen. xFrac and yFrac
        -- hold the offset as a share of the target's size; they are worked
        -- out from x and y the first time the bar is placed.
        anchorFrameName = nil,
        xFrac = nil,
        yFrac = nil,
        width = 200,
        height = 22,
        orientation = "HORIZONTAL",
        growth = "FORWARD",
        forceSmooth = false,
        locked = false,
        showText = true,
        fillColor = { 0.2, 0.4, 1.0, 1 },
        fillColor2 = { 0.2, 0.4, 1.0, 1 },
        fillBlend = false,
        -- How solid the fill is, from AR.FILL_OPACITY_MIN to 1. Below 1
        -- the backdrop art and the background show through it.
        fillOpacity = 1,
        -- How the fill gets to a new amount: "GLIDE" (slides there) |
        -- "JUMP" (at once) | "DRAIN" (at once, and the part that was
        -- spent drains away behind it).
        motion = "GLIDE",
        bgColor = { 0, 0, 0, 0.6 },     -- plain black, 60% solid (AV.DEFAULT_BAR_BG)
        -- The spark rides the moving edge of a smooth fill. A pip bar has no
        -- single edge and never shows one.
        sparkEnabled = true,
        sparkShowMode = "ALWAYS", -- "ALWAYS" | "NEVER" | "FULL_ONLY" | "EMPTY_ONLY" | "HIDE_EMPTY"
        -- "REGULAR" (as tall as the bar) | "LARGE" (a quarter taller)
        sparkSize = "REGULAR",
        model = {
            kind = "NONE", -- "NONE" | "SPELLVISUAL" | "FILEID"
            id = 0,
            scale = 1,
            -- Where the bar sits on the effect: the scene's center moves
            -- from the bar's center by this share of the bar's width and
            -- height (-1 to 1).
            offsetX = 0, offsetY = 0,
            yaw = 0, pitch = 0, roll = 0,
            cameraDistance = 3,
            fov = 60,
            alpha = 1, -- Visibility: 0 (see-through) to 1
            desaturate = false,
            loop = true,
            fillMode = "NONE", -- "NONE" (Static) | "REVEAL"
        },
        -- Optional 2D art across the whole bar (see Shared/Art.lua for the
        -- table's shape); nil means none.
        artLayer = nil,
        -- How the art layer follows the resource: nil (Static: it always
        -- shows whole) | "REVEAL" (more of it shows as the bar fills).
        artLayerFill = nil,
        -- Optional 2D art behind the fill, like a background (the same
        -- table shape as artLayer); nil means none.
        artBackdrop = nil,
        -- Optional glow and icon art shared by every pip.
        -- An animated pip set from Modules/Resources/PipSets.lua and its art
        -- size (setScale, AR.PIP_SET_SCALE_MIN to _MAX) are kept here too.
        -- With a set: mix = true and slots = { [pip] = set key } give pips
        -- their own designs; colorMode ("TINT", "RECOLOR"; nil is as
        -- drawn) with litColor and unlitColor ({ r, g, b }) color the set.
        pipArt = nil, -- { glow = art | nil, icon = art | nil, set = key | nil, setScale = n | nil }
        -- The icon and ring on the bar (see "Icon and ring" below).
        badge = AR.CreateDefaultBadgeConfig(),
        -- The border round the bar (a style in Shared/BarFrames.lua) or
        -- nil for the thin edge; its size, and its colour or Match (the
        -- bar's ring colour, as AR.BadgeColor works it out).
        edgeStyle = nil,
        edgeSize = AV.BORDER_SIZE_DEFAULT,
        edgeColor = { 1, 1, 1, 1 },
        edgeMatch = true,
    }
end

-- Copies a color table so two settings never share one.
local function CopyColor(c)
    if type(c) ~= "table" then return nil end
    return { c[1], c[2], c[3], c[4] }
end

--------------------------------------------------------------------------
-- Error reports
-- Each step of applying a bar's settings runs on its own, so one failing
-- step cannot stop the others. A failure prints one chat line, once per
-- error text, because the game hides Lua errors unless they are turned on.
--------------------------------------------------------------------------

local reportedErrors = {}

-- Prints "Resource Bars could not <what>: <error>" the first time that
-- exact text comes up.
function AR.ReportError(what, err)
    local text = "Resource Bars could not " .. tostring(what) .. ": " .. tostring(err)
    AR.lastError = text
    if reportedErrors[text] then return end
    reportedErrors[text] = true
    NS.Print(text)
end

-- Runs fn(...) and reports an error with AR.ReportError. Returns true
-- when fn ran without an error.
function AR.Try(what, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then AR.ReportError(what, err) end
    return ok
end

-- Returns true for the model kinds a bar can show.
function AR.IsUsableModelKind(kind)
    return kind == "SPELLVISUAL" or kind == "FILEID"
end

-- Returns v as a number held between -limit and limit (0 when it is not
-- a number).
local function ClampShare(v, limit)
    v, limit = tonumber(v) or 0, limit or 1
    return math.max(-limit, math.min(limit, v))
end

-- Fills in fields that settings saved before they existed are missing.
-- Returns cfg.
function AR.FillConfigDefaults(cfg)
    if type(cfg.fillColor) ~= "table" then cfg.fillColor = { 0.2, 0.4, 1.0, 1 } end
    if type(cfg.fillColor2) ~= "table" then cfg.fillColor2 = CopyColor(cfg.fillColor) end
    if cfg.fillBlend == nil then cfg.fillBlend = false end
    -- The big cooldown look (Modules/Resources/Boost.lua).
    if type(cfg.boost) ~= "table" then cfg.boost = {} end
    local bo = cfg.boost
    bo.enabled = bo.enabled == true
    if type(bo.cooldownID) ~= "number" then bo.cooldownID = nil end
    if type(bo.fillColor) ~= "table" then bo.fillColor = { 1, 0.78, 0.25, 1 } end
    if type(bo.fillColor2) ~= "table" then bo.fillColor2 = { 1, 0.35, 0.1, 1 } end
    bo.blend = bo.blend ~= false
    if bo.fillArt ~= nil and type(bo.fillArt) ~= "table" then bo.fillArt = nil end
    -- The glow: on unless turned off, white unless tinted, its shape on a
    -- smooth bar, and whether it pulses.
    bo.glow = bo.glow ~= false
    if type(bo.glowColor) ~= "table" then bo.glowColor = { 1, 1, 1, 1 } end
    bo.glowShape = AR.BoostGlowShape and AR.BoostGlowShape(bo.glowShape).key or bo.glowShape
    bo.glowPulse = bo.glowPulse == true
    bo.glowMatch = bo.glowMatch == true
    -- The blend runs along the bar unless set to the other direction.
    if cfg.fillGradientDir ~= "HORIZONTAL" and cfg.fillGradientDir ~= "VERTICAL" then cfg.fillGradientDir = nil end
    -- Layer order was removed: the art layer is always in front.
    cfg.artLayerOrder = nil
    cfg.fillOpacity = math.max(AR.FILL_OPACITY_MIN, math.min(1, tonumber(cfg.fillOpacity) or 1))
    -- Smooth unless set otherwise, on bars saved before the setting too.
    if cfg.motion ~= "JUMP" and cfg.motion ~= "DRAIN" then cfg.motion = "GLIDE" end
    -- A liquid fill (Liquid.lua).
    if AR.CleanLiquid then AR.CleanLiquid(cfg) end
    if type(cfg.bgColor) ~= "table" then cfg.bgColor = { 0, 0, 0, 0.6 } end
    if type(cfg.model) ~= "table" then cfg.model = { kind = "NONE", id = 0 } end
    -- A kind the bar cannot show (such as a saved creature) loads as none.
    if not AR.IsUsableModelKind(cfg.model.kind) then
        cfg.model.kind, cfg.model.id = "NONE", 0
    end
    cfg.model.alpha = math.max(0, math.min(1, tonumber(cfg.model.alpha) or 1))
    -- The bar can sit as far as the edge of its model scene.
    local limitX, limitY = AV.BarOffsetLimit(cfg.width or 200, cfg.height or 22)
    cfg.model.offsetX = ClampShare(cfg.model.offsetX, limitX)
    cfg.model.offsetY = ClampShare(cfg.model.offsetY, limitY)
    -- Fill modes are Static and Reveal; a saved Resize loads as Reveal.
    if cfg.model.fillMode ~= "REVEAL" then
        cfg.model.fillMode = (cfg.model.fillMode == "RESIZE") and "REVEAL" or "NONE"
    end
    if cfg.enabled == nil then cfg.enabled = true end
    -- The Nyx pip shapes and glows were removed; a bar that used one as
    -- its pip icon or glow shows its plain pips instead.
    if type(cfg.pipArt) == "table" then
        if AR.IsRetiredPipArt and AR.IsRetiredPipArt(cfg.pipArt.icon) then cfg.pipArt.icon = nil end
        if AR.IsRetiredPipArt and AR.IsRetiredPipArt(cfg.pipArt.glow) then cfg.pipArt.glow = nil end
        -- Art that followed the hero talents (removed November 30, 2026)
        -- becomes a plain set.
        if AR.RetireHeroPipArt then AR.RetireHeroPipArt(cfg.pipArt) end
    end
    if cfg.sparkEnabled == nil then cfg.sparkEnabled = true end
    if cfg.sparkShowMode == nil then cfg.sparkShowMode = "ALWAYS" end
    if not AR.SPARK_SIZES[cfg.sparkSize] then cfg.sparkSize = "REGULAR" end
    if cfg.artLayerFill ~= "REVEAL" then cfg.artLayerFill = nil end
    if cfg.animShapeFree ~= true then cfg.animShapeFree = nil end
    if cfg.orientation == nil then cfg.orientation = "HORIZONTAL" end
    if cfg.growth == nil then cfg.growth = "FORWARD" end
    AR.FillBadgeDefaults(cfg)
    AV.FixBorderSettings(cfg)
    -- A Pip Studio group (Modules/Pips) shows only its pips.
    if AR.IsPipGroup(cfg) then NS:Module("pips").Normalize(cfg) end
    return cfg
end

-- Returns true when settings are a Pip Studio pip group's: square pips
-- placed by a shape or by hand, each full or empty (Modules/Pips).
function AR.IsPipGroup(cfg)
    return type(cfg) == "table" and cfg.pipStudio == true
end

-- A resource bar's art settings (AV.SweepBarArt takes a Nyx fill that
-- no longer ships off them).
AR.ART_FIELDS = { "artLayer", "artBackdrop" }

-- The background a new bar starts with: see-through black for a smooth
-- bar (AV.DEFAULT_BAR_BG), fully clear for a bar of pips (each pip draws
-- its own box). OLD_SMOOTH_BG is the smooth default before December 6,
-- 2026, still treated as a default (not the player's choice).
AR.SMOOTH_DEFAULT_BG = { 0, 0, 0, 0.6 }
AR.OLD_SMOOTH_BG = { 0, 0, 0, 0.45 }
AR.PIP_DEFAULT_BG = { 0, 0, 0, 0 }

-- Returns true when color c is the same as d.
local function SameBG(c, d)
    if type(c) ~= "table" then return false end
    for i = 1, 4 do
        if math.abs((tonumber(c[i]) or (i == 4 and 1 or 0)) - d[i]) > 0.001 then return false end
    end
    return true
end

-- Gives cfg the default background of what it shows now, but only while
-- its background is still the other default: a bar turned into pips
-- gets the clear one, a bar turned smooth the see-through one. A
-- background the player chose is kept.
function AR.FitDefaultBackground(cfg)
    local pips = AR.IsSegmented(cfg)
    if pips and (SameBG(cfg.bgColor, AR.SMOOTH_DEFAULT_BG) or SameBG(cfg.bgColor, AR.OLD_SMOOTH_BG)) then
        cfg.bgColor = { unpack(AR.PIP_DEFAULT_BG) }
    elseif not pips and SameBG(cfg.bgColor, AR.PIP_DEFAULT_BG) then
        cfg.bgColor = { unpack(AR.SMOOTH_DEFAULT_BG) }
    end
    return cfg
end

-- Returns how solid the thin dark edge around a bar without a border is:
-- 0.8, or 0 when the bar has a border or a fully clear background (a
-- clear background asks for nothing around the bar).
function AR.ThinEdgeAlpha(cfg)
    if AV.ShownBorder(cfg) then return 0 end
    local _, _, _, a = AR.BackgroundColor(cfg)
    if (tonumber(a) or 0) <= 0 then return 0 end
    return 0.8
end

-- Returns a bar's background colour (r, g, b, a): bgColor.
function AR.BackgroundColor(cfg)
    local bg = cfg.bgColor or {}
    return bg[1] or 0, bg[2] or 0, bg[3] or 0, bg[4] or 0.6
end

-- Gives cfg.badge every setting it is missing and puts any setting with
-- a value the badge cannot use back to its default.
-- A bar switched to Devourer Souls shows the number of souls on its
-- icon (the Void Metamorphosis icon with the amount on it), since up to
-- 50 is hard to read from the fill alone. Requested December
-- 14, 2026. Only the badge's show, inside and text change; everything
-- else stays the player's.
function AR.SoulCountBadge(cfg)
    if type(cfg) ~= "table" or cfg.resource ~= "DEVOURER_SOULS" then return false end
    local b = AR.FillBadgeDefaults(cfg)
    b.show, b.inside, b.text = true, "ICON", "VALUE"
    return true
end

function AR.FillBadgeDefaults(cfg)
    if type(cfg.badge) ~= "table" then cfg.badge = {} end
    local b, d = cfg.badge, AR.CreateDefaultBadgeConfig()
    for k, v in pairs(d) do
        if b[k] == nil then b[k] = v end
    end
    if b.shape ~= "SQUARE" and b.shape ~= "TEXT" then b.shape = "ROUND" end
    if b.visibility ~= "BELOW" and b.visibility ~= "ABOVE" then b.visibility = "ALWAYS" end
    b.threshold = math.max(1, math.min(100, math.floor((tonumber(b.threshold) or d.threshold) + 0.5)))
    if b.inside ~= "ICON" and b.inside ~= "CLASS" and b.inside ~= "HERO" then b.inside = "PLAIN" end
    b.ringArt = AV.CleanRingArt(b.ringArt)
    b.glow = AV.CleanRingGlow(b.glow)
    if b.glowMatch ~= false then b.glowMatch = true end
    if type(b.glowColor) ~= "table" then b.glowColor = { 1, 1, 1, 1 } end
    if b.position ~= "MIDDLE" and b.position ~= "END" then b.position = "START" end
    if b.text ~= "VALUE" and b.text ~= "NONE" then b.text = "PERCENT" end
    if not AR.BADGE_TEXT_SIZES[b.textSize] then b.textSize = "MEDIUM" end
    b.size = math.max(AR.BADGE_MIN_SIZE, math.min(AR.BADGE_MAX_SIZE, tonumber(b.size) or d.size))
    if type(b.color) ~= "table" then b.color = d.color end
    if type(b.textColor) ~= "table" then b.textColor = d.textColor end
    if type(b.font) ~= "string" then b.font = "" end
    return b
end

--------------------------------------------------------------------------
-- Construction
--------------------------------------------------------------------------

-- Creates one fill texture with the spark-free ARTWORK look.
local function NewFillTexture(frame)
    local t = frame:CreateTexture(nil, "ARTWORK")
    t:SetColorTexture(1, 1, 1, 1)
    return t
end

-- Creates one spark texture.
local function NewSpark(frame)
    local s = frame:CreateTexture(nil, "OVERLAY")
    pcall(s.SetTexture, s, "Interface\\CastingBar\\UI-CastingBar-Spark")
    pcall(s.SetBlendMode, s, "ADD")
    s:SetSize(12, 30)
    return s
end

-- Builds a bar's frames, applies its settings and returns the Bar object.
-- opts (optional): parent, a frame to build a preview copy in. A preview
-- has no name, sits in the middle of its parent, cannot be dragged, always
-- shows, and loads a new model only after a short wait
-- (AV.LoadModelDebounced), since its settings change while being edited.
function AR.CreateBar(id, config, opts)
    opts = opts or {}
    local bar = setmetatable({}, Bar)
    bar.id = id
    bar.isPreview = opts.parent ~= nil
    -- A preview too low for a badge leaves it out (opts.noBadge).
    bar.noBadge = opts.noBadge == true
    bar.config = AR.FillConfigDefaults(config)
    bar.pips = {}
    bar.pipMax = 0
    bar.currentValue, bar.maxValue = 0, 0

    local frame
    if bar.isPreview then
        frame = CreateFrame("Frame", nil, opts.parent, "BackdropTemplate")
    else
        frame = CreateFrame("Frame", "NyxStudioResourcesBar" .. tostring(id), UIParent, "BackdropTemplate")
        frame:SetClampedToScreen(true)
        frame:SetFrameStrata("MEDIUM")
    end
    bar.frame = frame

    -- The 3D model sits in its own container (modelClip), which clips it
    -- to the bar, so Reveal can shrink the container alone while
    -- everything else keeps its size. The scene is larger than the bar
    -- and is anchored to the bar's center (see Bar:PlaceModelScene), so
    -- a shrinking container uncovers the model instead of moving it.
    -- The bar's solid area: the frame inside its border. The model and
    -- Reveal stay inside it (see Bar:ApplyInset).
    local inner = CreateFrame("Frame", nil, frame)
    inner:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
    inner:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)
    bar.inner = inner

    local modelClip = CreateFrame("Frame", nil, frame)
    modelClip:SetAllPoints(inner)
    pcall(modelClip.SetClipsChildren, modelClip, true)
    bar.modelClip = modelClip

    local modelScene = CreateFrame("ModelScene", nil, modelClip)
    modelScene:SetAllPoints(modelClip)
    pcall(modelScene.EnableMouse, modelScene, false)
    bar.modelScene = modelScene

    -- Flat 2D art layer, in its own frame so it can sit behind or in front
    -- of the model.
    -- Like the model, it sits in a container (artClip) that clips it, so
    -- Reveal can shrink the container while the art keeps its size and
    -- place on the bar.
    local artClip = CreateFrame("Frame", nil, frame)
    artClip:SetAllPoints(frame)
    pcall(artClip.SetClipsChildren, artClip, true)
    bar.artClip = artClip
    local artFrame = CreateFrame("Frame", nil, artClip)
    artFrame:SetAllPoints(frame)
    local artTex = artFrame:CreateTexture(nil, "ARTWORK")
    artTex:SetAllPoints(artFrame)
    artTex:Hide()
    bar.artFrame, bar.artTex = artFrame, artTex

    -- Backdrop art: on the bar's own frame, above the background color
    -- and under the fill, so it shows where the bar is empty.
    local backdropArt = frame:CreateTexture(nil, "BORDER")
    backdropArt:SetAllPoints(frame)
    backdropArt:Hide()
    bar.backdropArtTex = backdropArt

    -- Flat background color behind everything.
    local backdropTex = frame:CreateTexture(nil, "BACKGROUND")
    backdropTex:SetAllPoints(frame)
    bar.backdropTex = backdropTex

    -- Smooth fill. fillTexture2 is the second half of a bar that grows
    -- from the center, so each half can blend outward from the middle.
    bar.fillTexture = NewFillTexture(frame)
    bar.fillTexture2 = NewFillTexture(frame)
    bar.fillTexture2:Hide()
    -- The spent part of a Drain bar, under the fill (see "Movement").
    bar.trailTexture = frame:CreateTexture(nil, "ARTWORK", nil, -1)
    bar.trailTexture2 = frame:CreateTexture(nil, "ARTWORK", nil, -1)
    bar.trailTexture:Hide()
    bar.trailTexture2:Hide()

    -- A status bar for values the game keeps secret (see "Secret values"
    -- below). It takes such values directly, so no math runs on them.
    local secretBar = CreateFrame("StatusBar", nil, frame)
    secretBar:SetAllPoints(frame)
    secretBar:SetStatusBarTexture("Interface\\Buttons\\WHITE8x8")
    secretBar:Hide()
    bar.secretBar = secretBar

    -- The blend along the bar for a secret value: textures laid over the
    -- whole bar (two halves for a bar that grows from the center) inside a
    -- clipping frame whose moving side follows the secret fill's edge, so
    -- the fill shows the stretch of the blend it covers, as a plain fill
    -- does. No addon math runs on the value.
    local blendClip = CreateFrame("Frame", nil, frame)
    pcall(blendClip.SetClipsChildren, blendClip, true)
    blendClip:Hide()
    bar.secretBlendClip = blendClip
    bar.secretBlend = { blendClip:CreateTexture(nil, "ARTWORK"), blendClip:CreateTexture(nil, "ARTWORK") }

    -- Invisible status bars that move the Reveal edge (see "Model fill
    -- mode"); two for a bar that grows from the center.
    bar.revealBars = { AR.NewRevealBar(frame), AR.NewRevealBar(frame) }

    -- Covers for a Reveal model: flat pieces in the background color,
    -- drawn over the model where the bar is empty (two for a bar that
    -- grows from the center). They sit on their own frame above the model.
    local coverFrame = CreateFrame("Frame", nil, frame)
    coverFrame:SetAllPoints(frame)
    bar.coverFrame = coverFrame
    bar.modelCovers = { coverFrame:CreateTexture(nil, "ARTWORK"), coverFrame:CreateTexture(nil, "ARTWORK") }
    for _, cover in ipairs(bar.modelCovers) do cover:Hide() end
    -- The backdrop art, drawn again over each cover: a frame the size of
    -- the cover clips a copy of the art laid out over the whole bar, so
    -- the empty bar shows the art instead of a flat color.
    bar.coverArt = {}
    for i, cover in ipairs(bar.modelCovers) do
        local clip = CreateFrame("Frame", nil, coverFrame)
        clip:SetAllPoints(cover)
        pcall(clip.SetClipsChildren, clip, true)
        local tex = clip:CreateTexture(nil, "ARTWORK")
        tex:SetAllPoints(frame)
        tex:Hide()
        clip:Hide()
        bar.coverArt[i] = { clip = clip, tex = tex }
    end

    -- Two sparks, because a bar that grows from the center has two moving
    -- edges. They sit on their own frame, above the model and the art.
    local sparkFrame = CreateFrame("Frame", nil, frame)
    sparkFrame:SetAllPoints(frame)
    bar.sparkFrame = sparkFrame
    bar.spark = NewSpark(sparkFrame)
    bar.spark2 = NewSpark(sparkFrame)
    bar.spark2:Hide()

    -- The value text sits on its own frame above everything else; the
    -- layers below it are set by Bar:ApplyLevels.
    -- The border (Shared/BarFrames.lua), between the spark and the value
    -- text; hidden with no border.
    bar.barFrame = AV.NewBarBorder(frame)

    local textFrame = CreateFrame("Frame", nil, frame)
    textFrame:SetAllPoints(frame)
    bar.textFrame = textFrame
    local text = textFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    text:SetPoint("CENTER", frame, "CENTER", 0, 0)
    bar.text = text

    frame:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    frame:SetBackdropBorderColor(0, 0, 0, 0.8)

    AR.BuildBadge(bar, frame)

    -- The second half of a secret-value fill that grows from the center.
    local secretBar2 = CreateFrame("StatusBar", nil, frame)
    secretBar2:SetStatusBarTexture("Interface\\Buttons\\WHITE8x8")
    secretBar2:Hide()
    bar.secretBar2 = secretBar2
    -- The spent part of a Drain bar while the value is secret.
    bar.trailBars = {}
    for i = 1, 2 do
        local sb = CreateFrame("StatusBar", nil, frame)
        sb:SetStatusBarTexture("Interface\\Buttons\\WHITE8x8")
        sb:Hide()
        bar.trailBars[i] = sb
    end

    if not bar.isPreview then
        bar:SetupDragging()
        bar:SetupMoveCursor()
    end
    bar:WatchShown()
    bar:ApplyAll()
    -- At login the model could also stay blank until the settings were
    -- applied again (seen after /reload), so a new bar applies them once
    -- more a moment later.
    bar:ApplyAgainSoon(1)
    return bar
end

-- Hides the bar's frame and detaches it from the screen.
function Bar:Destroy()
    if self.badge then
        self.badge:Hide()
        self.badge:SetParent(nil)
    end
    if self.frame then
        self.frame:SetScript("OnUpdate", nil)
        self.frame:Hide()
        self.frame:SetParent(nil)
    end
end

--------------------------------------------------------------------------
-- Dragging and locking
-- A bar can be dragged when it is not locked, and always while Move mode
-- is on (AR.moveMode). Move mode never changes the saved Locked setting.
--------------------------------------------------------------------------

-- Returns true when the bar can be dragged right now.
function Bar:IsUnlocked()
    return AR.moveMode == true
end

-- Lets the user drag the bar while it is unlocked, and saves the new
-- position when the drag ends.
function Bar:SetupDragging()
    local frame = self.frame
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    -- Other pieces snap to it, and the Nudge window reads what it is
    -- snapped to (Shared/Snap.lua).
    AV.Snap.Register(frame, function() return self.config end)
    frame:SetScript("OnDragStart", function(f)
        if AV.MoveMode and AV.MoveMode.TakeDrag(f) then return end
        if self:IsUnlocked() then
            self.dragFromX, self.dragFromY = f:GetCenter()
            self.dragLastX, self.dragLastY = self.dragFromX, self.dragFromY
            f:StartMoving()
            AV.Snap.Begin(f)
            -- The rest of its group follows while it is dragged (December
            -- 20, 2026: they jumped there when it was let go).
            local gid = self.config.groupId
            local group = gid and AR.GetGroup and AR.GetGroup(gid)
            if group and group.moveTogether ~= false and AR.MoveGroup then
                -- Its own driver: the bar's frame runs test values.
                self.dragDriver = self.dragDriver or CreateFrame("Frame")
                self.dragDriver:SetScript("OnUpdate", function()
                    local x, y = f:GetCenter()
                    if not (x and self.dragLastX) then return end
                    local dx, dy = x - self.dragLastX, y - self.dragLastY
                    if math.abs(dx) > 0.01 or math.abs(dy) > 0.01 then
                        AR.MoveGroup(gid, dx, dy, self.config.id)
                        self.dragLastX, self.dragLastY = x, y
                    end
                end)
            end
        end
    end)
    frame:SetScript("OnDragStop", function(f)
        if AV.MoveMode and AV.MoveMode.DropDrag(f) then return end
        f:StopMovingOrSizing()
        if cursorOwner == f and not (f.IsMouseOver and f:IsMouseOver()) then AR.ResetMoveCursor() end
        -- Snapping (Shared/Snap.lua) may move it and attach it first.
        AV.Snap.Before(f, self.config)
        -- The offset is stored against the configured target, not the
        -- frame the drag reports, then the bar is anchored to it again.
        AV.SaveDraggedOffset(f, self.config)
        self:ApplyPosition()
        -- The other bars of its group move by as much, unless the group's
        -- moveTogether is false.
        local gid = self.config.groupId
        local group = gid and AR.GetGroup and AR.GetGroup(gid)
        if self.dragDriver then self.dragDriver:SetScript("OnUpdate", nil) end
        if group and group.moveTogether ~= false and self.dragLastX and AR.MoveGroup then
            -- What is left since the last frame (a snap on letting go).
            local x, y = f:GetCenter()
            if x then AR.MoveGroup(gid, x - self.dragLastX, y - self.dragLastY, self.config.id) end
        end
        self.dragFromX, self.dragFromY, self.dragLastX, self.dragLastY = nil, nil, nil, nil
        if AR.OnBarMoved then pcall(AR.OnBarMoved, self) end
        if AR.RefreshGroupBoxes then AR.RefreshGroupBoxes() end
    end)
end

--------------------------------------------------------------------------
-- Move cursor
-- While a bar can be dragged (Move mode, or an unlocked bar), hovering it
-- shows the game's move cursor; leaving it, ending a drag or turning Move
-- mode off puts the normal cursor back. AV.UI.AttachMoveCursor is used
-- when it exists.
--------------------------------------------------------------------------

AR.MOVE_CURSOR = "Interface\\CURSOR\\UI-Cursor-Move"
local cursorOwner -- the bar frame that set the move cursor, or nil

-- Puts the normal cursor back.
function AR.ResetMoveCursor()
    cursorOwner = nil
    if type(ResetCursor) == "function" then
        pcall(ResetCursor)
    elseif type(SetCursor) == "function" then
        pcall(SetCursor, nil)
    end
end

-- Shows the move cursor over the bar while it can be dragged.
function Bar:SetupMoveCursor()
    local bar = self
    local shared = AV.UI and AV.UI.AttachMoveCursor
    if type(shared) == "function" and pcall(shared, self.frame, function() return bar:IsUnlocked() end) then
        self.sharedMoveCursor = true
        return
    end
    self.frame:HookScript("OnEnter", function(f)
        if bar:IsUnlocked() and type(SetCursor) == "function" then
            cursorOwner = f
            pcall(SetCursor, AR.MOVE_CURSOR)
        end
    end)
    self.frame:HookScript("OnLeave", function(f)
        if cursorOwner == f then AR.ResetMoveCursor() end
    end)
end

--------------------------------------------------------------------------
-- Re-anchoring after settings are applied
-- Seen in game (November 18, 2026, Brew/WW energy bar, Reveal, values
-- hidden): after Save Changes the model was loaded and its scene shown,
-- yet drew nothing; anchoring the bar again in the same place (one
-- ClearAllPoints and SetPoint, from /run) brought it back at once, as
-- did dragging the bar. Why the game needs this is not known. So every
-- apply ends by anchoring the bar again, at once and a few more times
-- over the next 2 seconds (AR.REANCHOR_DELAYS), and again whenever the
-- game reports that the actor's model file has finished loading. With
-- only one extra pass on the next frame, Save Changes sometimes had to
-- be clicked twice (seen in game, 1.5.46): a new model can finish
-- loading later than that.
--------------------------------------------------------------------------

AR.REANCHOR_DELAYS = { 0, 0.3, 1, 2 }

-- Anchors the bar to its place again, now and after each delay in
-- AR.REANCHOR_DELAYS. A newer call replaces the waiting passes.
function Bar:ReanchorSoon()
    AR.Try("place the bar again", self.ApplyPosition, self)
    self.reanchorToken = (self.reanchorToken or 0) + 1
    local token = self.reanchorToken
    -- The tab's live preview is redrawn often and needs no extra passes.
    if self.isPreview or not (C_Timer and C_Timer.After) then return end
    for _, delay in ipairs(AR.REANCHOR_DELAYS) do
        C_Timer.After(delay, function()
            if self.reanchorToken == token then AR.Try("place the bar again", self.ApplyPosition, self) end
        end)
    end
end

-- Hooks the actor's "model finished loading" event (once per actor), so
-- the bar is anchored again when a model file arrives late.
function Bar:WatchModelLoaded(actor)
    if self.isPreview or not actor or self.loadHooked == actor then return end
    if type(actor.HookScript) ~= "function" then return end
    local bar = self
    if pcall(actor.HookScript, actor, "OnModelLoaded", function() bar:ReanchorSoon() end) then
        self.loadHooked = actor
    end
end

-- Applies every setting once more after delay seconds (default 0.2).
-- Seen in game (1.5.46 and 1.5.47): after Save Changes the model often
-- drew only once Save Changes was clicked a second time, with any model
-- and also after changing only a color scheme; the re-anchors alone did
-- not do it. Why a second apply works is not known, so it is simply done
-- for her. A newer call replaces a waiting one.
function Bar:ApplyAgainSoon(delay)
    if self.isPreview or not (C_Timer and C_Timer.After) then return end
    self.applyAgainToken = (self.applyAgainToken or 0) + 1
    local token = self.applyAgainToken
    C_Timer.After(delay or 0.2, function()
        if self.applyAgainToken ~= token then return end
        self.appliedAgain = (self.appliedAgain or 0) + 1
        AR.Try("apply the bar's settings again", self.ApplyAll, self)
        if AR.BarManager and AR.BarManager.RefreshBarValue then
            AR.Try("show the value", AR.BarManager.RefreshBarValue, AR.BarManager, self)
        end
    end)
end

-- Notes when the bar is hidden; when it shows again its model is loaded
-- again, since the game may let a hidden scene drop its model.
function Bar:WatchShown()
    self.frame:HookScript("OnHide", function() self.modelStale = true end)
    self.frame:HookScript("OnShow", function()
        if self.modelStale and self.modelKey then
            self.modelStale = false
            self.modelKey = nil
            AR.Try("show the 3D model layer", self.ApplyModel, self)
        end
    end)
end

-- How often (seconds) the manager checks that shown bars still have their
-- model, and how many times in a row a missing model is loaded again
-- before the bar gives up until its settings change.
AR.MODEL_CHECK_SECONDS = 3
AR.MODEL_REVIVE_MAX = 3

-- Loads the bar's model again from its settings.
function Bar:ReloadModel()
    self.modelKey = nil
    AR.Try("show the 3D model layer", self.ApplyModel, self)
    self.modelReloads = (self.modelReloads or 0) + 1
    self.modelReloadedAt = type(GetTime) == "function" and GetTime() or 0
end

-- Returns true when the bar is on screen and should show a model, but its
-- actor reports no model file: the game let go of it (a bar that is
-- always shown never gets the reload a hidden bar gets on showing).
function Bar:ModelDropped()
    if self.isPreview or not self.modelKey or not self.actor then return false end
    if not self.frame:IsVisible() then return false end
    if type(self.actor.GetModelFileID) ~= "function" then return false end
    local ok, fid = pcall(self.actor.GetModelFileID, self.actor)
    if not ok then return false end
    return fid == nil or fid == 0
end

-- Loads a dropped model again, at most AR.MODEL_REVIVE_MAX times in a row;
-- the count starts over once the model is seen in place. Returns true
-- when it asked for the model again.
function Bar:KeepModel()
    if not self:ModelDropped() then
        if self.actor and self.frame:IsVisible() then self.modelRevives = 0 end
        return false
    end
    if (self.modelRevives or 0) >= AR.MODEL_REVIVE_MAX then return false end
    self.modelRevives = (self.modelRevives or 0) + 1
    self:ReloadModel()
    return true
end

-- Shows whether the bar can be dragged: it takes the mouse and gets a
-- green border while unlocked.
function Bar:RefreshLock()
    if self.isPreview then
        self.frame:EnableMouse(false)
        self.frame:SetBackdropBorderColor(0, 0, 0, AR.ThinEdgeAlpha(self.config))
        return
    end
    local unlocked = self:IsUnlocked()
    self.frame:EnableMouse(unlocked)
    local kind = AR.IsPipGroup(self.config) and "Pip groups" or "Resource bars"
    self.moverColor = AV.UI.MoverColor(kind)
    self:ApplyOffShown()
    if not unlocked and cursorOwner == self.frame then AR.ResetMoveCursor() end
    -- The green border marks a bar only while Move mode is on. A bar
    -- that is merely unlocked keeps its own border.
    if self.barFrame then self:ApplyFrameArt() end
    if self:ShowsMoveBorder() then
        local c = self.moverColor
        self.frame:SetBackdropBorderColor(c[1], c[2], c[3], AR.IsPipGroup(self.config) and 0 or 1)
    else
        -- A border replaces the thin edge, which stays invisible.
        self.frame:SetBackdropBorderColor(0, 0, 0, AR.ThinEdgeAlpha(self.config))
    end
    -- The Move mode plate: dark cover, teal outline and the bar's name.
    -- With Move individual pips each pip shows its number, so the bar's
    -- name is left off its plate.
    local eachPip = AR.IsPipArtBar(self.config) and AR.MoveOptions().eachPip
    local id = self.config.id
    local cfg = self.config
    local bar = self
    AV.UI.ShowMoverPlate(self.frame, self:ShowsMoveBorder(), eachPip and "" or (self.config.name or "Resource bar"), {
        -- What Move Mode can do with it (Shared/MoveMode.lua).
        key = "res:" .. tostring(id),
        kind = kind,
        size = bar:MoveSize(),
        -- Its size is part of its appearance, which other characters using
        -- it share; the panel says so.
        shared = function() return AR.Library and AR.Library.OtherUsers(cfg.libraryId) or nil end,
        remove = function()
            if AR.Tab and AR.Tab.built then AR.Tab:DeleteBar(id) else AR.DeleteBar(id) end
            AR.RefreshGroupBoxes()
            if AR.OnGroupsChanged then pcall(AR.OnGroupsChanged) end
        end,
        -- Not loaded on this spec or hero talent: a faint ghost in Move
        -- mode that nothing snaps to, like a piece turned off (December
        -- 20, 2026).
        loaded = function() return AR.LoadsNow(cfg) end,
        shown = {
            get = function() return cfg.enabled ~= false end,
            set = function(on)
                if AR.Tab and AR.Tab.SetBarShown and AR.Tab.built then AR.Tab:SetBarShown(id, on)
                else cfg.enabled = on and true or false; AR.ApplyConfig(id) end
            end,
        },
        rename = function(name)
            cfg.name = name
            AR.ApplyConfig(id)
            if AR.Tab and AR.Tab.built and AR.Tab.RefreshList then pcall(AR.Tab.RefreshList, AR.Tab) end
            return name
        end,
        open = function()
            local AP = NS:Module("pips")
            if AR.IsPipGroup(AR.db and AR.db.bars[id]) and AP.Tab then
                NS:OpenTab("pips")
                AP.Tab:Select(id)
                return
            end
            NS:OpenTab("resources")
            if AR.Tab and AR.Tab.Select and AR.db and AR.db.bars[id] then AR.Tab:Select(id) end
        end })
    if self.UpdateMoveHandles then self:UpdateMoveHandles() end
end

-- Returns how Move Mode resizes this bar (opts.size, Shared/MoveMode.lua).
-- A bar takes a width and a height; with a painted moving fill it keeps
-- its 16:1 shape unless the player sized it freely. A pip group grows as
-- one: pips, spaces and backings together.
function Bar:MoveSize()
    if self.moveSize then return self.moveSize end
    local bar, start = self, nil
    self.moveSize = {
        get = function() return bar.frame:GetWidth(), bar.frame:GetHeight() end,
        begin = function()
            start = AR.IsPipGroup(bar.config) and { pip = NS.UI.Copy(NS:Module("pips").Settings(bar.config)), w = bar.frame:GetWidth(), h = bar.frame:GetHeight() } or nil
        end,
        keep = function()
            local cfg = bar.config
            return AR.IsPipGroup(cfg) or (AR.UsesAnimatedFill(cfg) and not cfg.animShapeFree)
        end,
        set = function(w, h)
            local cfg = bar.config
            if start then
                -- From how it was at the start of the pull each time, so
                -- rounding never adds up.
                cfg.pip = NS.UI.Copy(start.pip)
                NS:Module("pips").ScaleAll(cfg, math.max(w / math.max(1, start.w), h / math.max(1, start.h)))
            else
                cfg.width = math.floor(math.max(AR.BAR_SIZE_MIN, math.min(AR.BAR_SIZE_MAX, w)) + 0.5)
                cfg.height = math.floor(math.max(AR.BAR_SIZE_MIN, math.min(AR.BAR_SIZE_MAX, h)) + 0.5)
            end
            bar:ApplyAll()
        end,
        done = function()
            if AR.db and AR.db.bars[bar.config.id] then AR.ApplyConfig(bar.config.id) end
            if AR.OnBarMoved then pcall(AR.OnBarMoved, bar, "resize") end
        end,
    }
    -- A pip group has corner handles only: it always keeps its shape.
    self.moveSize.corners = AR.IsPipGroup(self.config) or nil
    return self.moveSize
end

-- Shows the bar when it is on. In Move mode a bar that is off, or not
-- loaded on this spec, is a faint ghost with no box that nothing snaps
-- to (UI.OffShade; December 20, 2026).
function Bar:ApplyOffShown()
    if self.isPreview then self.frame:Show(); return end
    -- A bar turned off, or not loaded on this spec or hero talent.
    local off = self.config.enabled == false or not AR.LoadsNow(self.config)
    self.frame:SetShown((not off and not self:HiddenOutOfCombat()) or AR.moveMode == true)
    if NS.UI and NS.UI.OffShade then NS.UI.OffShade(self.frame, off and AR.moveMode == true) end
end

-- Returns true when the bar's combat rule (Load on) hides it now.
function Bar:HiddenOutOfCombat()
    return AR.HiddenByCombat(self.config)
end

-- Returns true while the bar wears the green border that marks it in
-- Move mode.
function Bar:ShowsMoveBorder()
    return not self.isPreview and AR.moveMode == true
end

-- Saves the bar's Locked setting and shows it.
function Bar:SetLocked(locked)
    self.config.locked = locked and true or false
    self:RefreshLock()
end

--------------------------------------------------------------------------
-- Applying the settings to the frames
--------------------------------------------------------------------------

-- Anchors the bar to its target (the screen or a named frame). The pixel
-- offset comes from the stored share of the target's current size.
-- self.anchorLost is true when a named target cannot be found.
function Bar:ApplyPosition()
    -- Move Mode is moving or sizing it: it is placed when that ends.
    if self.frame.nyxHeld then return end
    local cfg = self.config
    if self.isPreview then
        self.frame:ClearAllPoints()
        -- previewShift (set by the tab) keeps the bar and its badge
        -- centered together.
        local sx, sy = 0, 0
        if type(self.previewShift) == "table" then sx, sy = self.previewShift[1] or 0, self.previewShift[2] or 0 end
        self.frame:SetPoint("CENTER", self.frame:GetParent(), "CENTER", sx, sy)
        return
    end
    -- The Layer setting: what the bar draws in front of.
    AV.ApplyLayer(self.frame, cfg.strata)
    local target, lost = AV.ResolveAnchorTarget(cfg)
    self.anchorLost = lost
    cfg.x, cfg.y = AV.ApplyFracOffset(cfg.xFrac, cfg.yFrac, target:GetWidth(), target:GetHeight(), cfg)
    AV.PlaceOnTarget(self.frame, cfg, target, ('The bar "%s"'):format(cfg.name or ""), 0, -200)
end

-- Shows the configured 3D model, or hides the scene when there is none.
-- The scene keeps one actor for its whole life (AV.GetSceneActor). A new
-- model goes on that actor through AV.LoadSceneModel, which sets nothing
-- while the bar is hidden and loads the model when the bar is shown.
-- The same model is not loaded again, so applying other settings only
-- poses it. self.actor is set only while it shows a model.
function Bar:ApplyModel()
    local cfg = self.config.model or {}
    local kind, id = cfg.kind, tonumber(cfg.id) or 0
    -- A pip art bar has no 3D model (AR.IsPipArtBar).
    if not AV.IsModelKindShown(kind) or id <= 0 or AR.IsPipArtBar(self.config) then
        self.actor, self.modelKey = nil, nil
        AV.ClearSceneModel(self.modelScene)
        self.modelScene:Hide()
        return
    end
    self.modelScene:Show()
    local key = tostring(kind) .. ":" .. tostring(id) .. ":" .. tostring(cfg.loop)
    -- The same model is never asked for again: while its load waits or
    -- after the game refused it, the bar keeps what it has.
    if key == self.modelKey then
        if self.actor then AV.ApplyActorTransform(self.actor, cfg) end
        return
    end
    self.modelKey, self.actor = key, nil
    self.modelStale = false
    local bar = self
    local function onLoaded(actor, ok)
        if bar.modelKey ~= key then return end
        bar.actor = ok and actor or nil
        if bar.actor then
            bar:WatchModelLoaded(bar.actor)
            AV.ApplyActorTransform(bar.actor, bar.config.model)
            bar.modelError = nil
        else
            bar.modelError = "the game did not take model " .. tostring(kind) .. " " .. tostring(id)
        end
    end
    if self.isPreview then
        AV.LoadModelDebounced(self.modelScene, kind, id, { loop = cfg.loop, onLoaded = onLoaded })
    else
        AV.LoadSceneModel(self.modelScene, kind, id, cfg.loop, onLoaded)
    end
end

-- Returns the thickness of the bar's border: the edge size of whatever
-- backdrop draws it (the thin border or the ElvUI look), at least 1.
function Bar:BorderSize()
    local ok, bd = pcall(self.frame.GetBackdrop, self.frame)
    local edge = ok and type(bd) == "table" and tonumber(bd.edgeSize) or 1
    return math.max(1, edge)
end

-- Fits the solid area inside the border, so the model and Reveal never
-- draw over it.
function Bar:ApplyInset()
    -- With a border there is no edge on the bar itself.
    local b = AV.ShownBorder(self.config) and 0 or self:BorderSize()
    self.inner:ClearAllPoints()
    self.inner:SetPoint("TOPLEFT", self.frame, "TOPLEFT", b, -b)
    self.inner:SetPoint("BOTTOMRIGHT", self.frame, "BOTTOMRIGHT", -b, b)
end

-- Sizes the model scene around the bar, centers it on the bar's frame
-- (moved by the model's offsets) and aims its camera. The scene stays a
-- child of the clipping container, so the container decides what shows.
function Bar:PlaceModelScene()
    AV.PlaceBarScene(self.modelScene, self.frame, self.frame:GetWidth(), self.frame:GetHeight(), self.config.model, 1)
end

-- Stacks the bar's layers from the bottom up, counted from the bar
-- frame's own level: the secret-value fill (where the plain fill
-- textures are), the model, the covers, the art layer (always in front
-- of the model), the spark and the value text. The invisible
-- Reveal status bars sit at the bottom.
function Bar:ApplyLevels()
    local base = self.frame:GetFrameLevel() or 0
    for _, sb in ipairs(self.revealBars) do sb:SetFrameLevel(base + 1) end
    for _, sb in ipairs(self.trailBars or {}) do sb:SetFrameLevel(base + 1) end
    self.secretBar:SetFrameLevel(base + 2)
    if self.secretBar2 then self.secretBar2:SetFrameLevel(base + 2) end
    self.secretBlendClip:SetFrameLevel(base + 2)
    self.artClip:SetFrameLevel(base + 6)
    self.artFrame:SetFrameLevel(base + 6)
    self.modelClip:SetFrameLevel(base + 3)
    self.modelScene:SetFrameLevel(base + 4)
    self.coverFrame:SetFrameLevel(base + 5)
    self.sparkFrame:SetFrameLevel(base + 7)
    self.barFrame.holder:SetFrameLevel(base + 8)
    self.textFrame:SetFrameLevel(base + 9)
end

-- Returns true when a liquid is the bar's own edge: a round glass, or one
-- framed in branches. The border and the thin edge are left out then.
function Bar:LiquidEdgeless()
    if not AR.LiquidOf then return false end
    local def, l = AR.LiquidOf(self.config)
    return def ~= nil and (l.shape ~= "BAR" or (l.frame ~= false and not def.metal))
end

-- Draws the border around the bar, or hides it (no border). In Move mode
-- the border is green, like the thin edge of a bar without one, so every
-- bar is marked.
function Bar:ApplyFrameArt()
    local cfg = self.config
    if self:ShowsMoveBorder() then
        self.barFrame:Apply(AV.ShownBorder(cfg), self.frame, cfg.edgeSize, (self.moverColor or AV.UI.MOVER_TEAL)[1], (self.moverColor or AV.UI.MOVER_TEAL)[2], (self.moverColor or AV.UI.MOVER_TEAL)[3], 1)
    elseif self:LiquidEdgeless() then
        self.barFrame:Apply(nil, self.frame)
    else
        self.barFrame:Apply(AV.ShownBorder(cfg), self.frame, cfg.edgeSize, AV.BorderColor(cfg, AR.FrameRGB(cfg)))
    end
end

-- Draws the 2D art layer and the backdrop art; Bar:ApplyLevels stacks
-- them.
function Bar:ApplyArtLayer()
    -- On a vertical bar a wide picture is turned to run along the bar.
    local vertical = AV.IsVerticalBar(self.config)
    -- During a big cooldown its fill texture, when it has one.
    local bo = AR.boostActive and AR.boostActive[self.config] and self.config.boost
    local art = (bo and bo.fillArt) or self.config.artLayer
    AV.ApplyArtLayer(self.artTex, AV.ArtForBar(art, vertical))
    AV.ApplyArtLayer(self.backdropArtTex, AV.ArtForBar(self.config.artBackdrop, vertical))
    self:SyncCoverArt()
    self:ApplyLevels()
end

--------------------------------------------------------------------------
-- Fill modes
--   "NONE"   Static: the layer is decoration and always shows whole.
--   "REVEAL" More of the layer shows as the bar fills.
-- Both the model and the art layer (artLayerFill) have them. Reveal is
-- moved by the game itself: an invisible status bar, laid out like the
-- bar, takes the raw value (readable or secret), and other pieces are
-- anchored to the leading edge of that status bar's fill. No addon math
-- runs on the value, so the same code works in and out of combat.
--   The art layer sits in a clipping container with one side anchored
--   to that edge.
--   The model is not clipped (the game does not draw a model scene
--   through a container whose edge follows a secret value). It shows
--   whole, and flat covers in the background color are drawn over it
--   from that edge to the bar's far end, hiding the part over the empty
--   bar.
--------------------------------------------------------------------------

-- Creates one invisible status bar for Reveal.
function AR.NewRevealBar(parent)
    local sb = CreateFrame("StatusBar", nil, parent)
    sb:SetStatusBarTexture("Interface\\Buttons\\WHITE8x8")
    pcall(sb.SetStatusBarColor, sb, 0, 0, 0, 0)
    local tex = sb:GetStatusBarTexture()
    if tex then tex:SetAlpha(0) end
    -- The whole status bar is see-through, so nothing it draws can show,
    -- whatever color the game gives its fill.
    sb:SetAlpha(0)
    pcall(sb.SetMinMaxValues, sb, 0, 1)
    pcall(sb.SetValue, sb, 0)
    sb:Hide()
    return sb
end

-- Lays out the invisible status bars and the clipping containers (clips:
-- the model's, the art layer's or both) for the bar's orientation and
-- growth. Returns false when an anchor call fails.
function Bar:LayoutReveal(clips)
    local frame = self.inner
    -- Every container is anchored the same way.
    local clip = {}
    function clip:ClearAllPoints() for _, c in ipairs(clips) do c:ClearAllPoints() end end
    function clip:SetPoint(...) for _, c in ipairs(clips) do c:SetPoint(...) end end
    local vertical = self.config.orientation == "VERTICAL"
    local growth = self.config.growth
    local a, b = self.revealBars[1], self.revealBars[2]
    for _, sb in ipairs(self.revealBars) do
        sb:ClearAllPoints()
        pcall(sb.SetOrientation, sb, vertical and "VERTICAL" or "HORIZONTAL")
    end
    clip:ClearAllPoints()
    local texA = a:GetStatusBarTexture()
    if not texA then return false end
    if growth == "CENTER" then
        -- Two half bars mirrored from the middle: a grows away from the
        -- middle toward the right (or top), b toward the left (or bottom).
        local texB = b:GetStatusBarTexture()
        if not texB then return false end
        if vertical then
            a:SetPoint("BOTTOMLEFT", frame, "LEFT", 0, 0)
            a:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
            b:SetPoint("TOPLEFT", frame, "LEFT", 0, 0)
            b:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
            pcall(a.SetReverseFill, a, false)
            pcall(b.SetReverseFill, b, true)
            clip:SetPoint("TOPLEFT", texA, "TOPLEFT", 0, 0)
            clip:SetPoint("BOTTOMRIGHT", texB, "BOTTOMRIGHT", 0, 0)
        else
            a:SetPoint("TOPLEFT", frame, "TOP", 0, 0)
            a:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
            b:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
            b:SetPoint("BOTTOMRIGHT", frame, "BOTTOM", 0, 0)
            pcall(a.SetReverseFill, a, false)
            pcall(b.SetReverseFill, b, true)
            clip:SetPoint("TOPLEFT", texB, "TOPLEFT", 0, 0)
            clip:SetPoint("BOTTOMRIGHT", texA, "BOTTOMRIGHT", 0, 0)
        end
        a:Show()
        b:Show()
        return true
    end
    a:SetAllPoints(frame)
    b:Hide()
    local reverse = growth == "REVERSE"
    pcall(a.SetReverseFill, a, reverse)
    -- One side of the container is the bar's fixed growth edge, the
    -- other the fill's leading edge.
    if vertical and not reverse then
        clip:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
        clip:SetPoint("TOPRIGHT", texA, "TOPRIGHT", 0, 0)
    elseif vertical then
        clip:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
        clip:SetPoint("BOTTOMRIGHT", texA, "BOTTOMRIGHT", 0, 0)
    elseif reverse then
        clip:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
        clip:SetPoint("BOTTOMLEFT", texA, "BOTTOMLEFT", 0, 0)
    else
        clip:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
        clip:SetPoint("BOTTOMRIGHT", texA, "BOTTOMRIGHT", 0, 0)
    end
    a:Show()
    return true
end

-- Anchors the covers of a Reveal model: each runs from the leading edge
-- of a Reveal status bar's fill to the bar's far end, inside the border.
-- Bar:LayoutReveal has laid the status bars out before this runs.
function Bar:LayoutModelCovers()
    local frame = self.inner
    local vertical = self.config.orientation == "VERTICAL"
    local growth = self.config.growth
    local texA = self.revealBars[1]:GetStatusBarTexture()
    local texB = self.revealBars[2]:GetStatusBarTexture()
    local c1, c2 = self.modelCovers[1], self.modelCovers[2]
    c1:ClearAllPoints()
    c2:ClearAllPoints()
    -- Past the end the fill grows toward (right, or top).
    local function High(cover, tex)
        if vertical then
            cover:SetPoint("BOTTOMLEFT", tex, "TOPLEFT", 0, 0)
        else
            cover:SetPoint("TOPLEFT", tex, "TOPRIGHT", 0, 0)
        end
        cover:SetPoint(vertical and "TOPRIGHT" or "BOTTOMRIGHT", frame, vertical and "TOPRIGHT" or "BOTTOMRIGHT", 0, 0)
    end
    -- Past the end a reversed fill grows toward (left, or bottom).
    local function Low(cover, tex)
        if vertical then
            cover:SetPoint("TOPRIGHT", tex, "BOTTOMRIGHT", 0, 0)
        else
            cover:SetPoint("BOTTOMRIGHT", tex, "BOTTOMLEFT", 0, 0)
        end
        cover:SetPoint(vertical and "BOTTOMLEFT" or "TOPLEFT", frame, vertical and "BOTTOMLEFT" or "TOPLEFT", 0, 0)
    end
    if growth == "CENTER" then
        High(c1, texA)
        Low(c2, texB)
        c1:Show()
        c2:Show()
    elseif growth == "REVERSE" then
        Low(c1, texA)
        c1:Show()
        c2:Hide()
    else
        High(c1, texA)
        c1:Show()
        c2:Hide()
    end
    -- The background color, opaque, so the model does not show through.
    local r, g, b = AR.BackgroundColor(self.config)
    for _, cover in ipairs(self.modelCovers) do
        cover:SetColorTexture(r, g, b, 1)
    end
    self:SyncCoverArt()
end

-- Shows the backdrop art over each shown cover (and hides it with the
-- covers or with no backdrop art), so a Reveal model does not hide the
-- bar's background picture behind a flat color.
function Bar:SyncCoverArt()
    if not self.coverArt then return end
    local art = self.config.artBackdrop
    for i, cover in ipairs(self.modelCovers) do
        local ca = self.coverArt[i]
        local on = art ~= nil and cover:IsShown()
        if on then
            AV.ApplyArtLayer(ca.tex, AV.ArtForBar(art, AV.IsVerticalBar(self.config)))
            on = ca.tex:IsShown()
        else
            ca.tex:Hide()
        end
        ca.clip:SetShown(on)
    end
end

-- How a Reveal model is cut off at the fill's edge (developer setting
-- NyxStudioDB.dev.revealStyle, set with /studio rbreveal clip|covers):
--   "CLIP"   (default) the model's container is anchored to the fill's
--            edge and clips it, so the empty bar shows the real
--            background and backdrop art.
--   "COVERS" (fallback) the model shows whole and covers in the
--            background color, with the backdrop art over them, hide it
--            over the empty bar.
function AR.RevealStyle()
    local dev = NS:GetDB().dev
    return (type(dev) == "table" and dev.revealStyle == "COVERS") and "COVERS" or "CLIP"
end

-- Sets the Reveal style ("CLIP" or "COVERS") and applies every bar.
function AR.SetRevealStyle(style)
    local db = NS:GetDB()
    if type(db.dev) ~= "table" then db.dev = {} end
    db.dev.revealStyle = (style == "COVERS") and "COVERS" or nil
    for _, bar in pairs(AR.BarManager and AR.BarManager.bars or {}) do
        AR.Try("apply the bar's settings", bar.ApplyAll, bar)
    end
    return AR.RevealStyle()
end

-- Sets the model and the art layer up for their fill modes. Runs when
-- the settings are applied, not on every value: under Reveal the game
-- moves the edge. Under the covers style the model's container covers
-- the whole bar; under the clip style it follows the fill's edge.
-- Returns true when a bar showing resource cfg.resource can use Reveal
-- for its 3D model. Not for Stagger: seen in game (November 18,
-- 2026), a Static model works on a Stagger bar and Reveal does not.
--------------------------------------------------------------------------
-- Animated fill shape (Shared/Art.lua, AV.ANIM_RATIO): a bar with a Nyx
-- animated fill as its fill texture or background keeps a 16:1 shape
-- unless the player chose to size it freely (cfg.animShapeFree).
--------------------------------------------------------------------------
AR.ANIM_RATIO = AV.ANIM_RATIO
AR.ANIM_SIZES = AV.ANIM_SIZES

-- Returns true when the bar's fill texture or background is a Nyx
-- animated fill.
function AR.UsesAnimatedFill(cfg)
    return AV.UsesAnimatedArt(cfg, { "artLayer", "artBackdrop" })
end
AR.HasAnimShape, AR.FitAnimShape, AR.SetAnimSize = AV.HasAnimShape, AV.FitAnimShape, AV.SetAnimSize
AR.AnimSizeOf, AR.AnimLockRatio = AV.AnimSizeOf, AV.AnimLockRatio

function AR.CanRevealModel(cfg)
    return type(cfg) ~= "table" or cfg.resource ~= "STAGGER"
end

function Bar:LayoutModelFill()
    local cfg = self.config.model or {}
    local modelReveal = cfg.fillMode == "REVEAL" and AV.IsModelKindShown(cfg.kind) and (tonumber(cfg.id) or 0) > 0
        and AR.CanRevealModel(self.config) and not AR.IsPipArtBar(self.config)
    local artReveal = self.config.artLayerFill == "REVEAL" and self.config.artLayer ~= nil
    -- A liquid replaces both, and its level is the Reveal edge.
    local liquid = self.liquidOn ~= nil
    if liquid then modelReveal, artReveal = false, false end
    self.revealing, self.modelRevealing, self.artRevealing = false, false, false
    self.modelClip:ClearAllPoints()
    self.modelClip:SetAllPoints(self.inner)
    for _, cover in ipairs(self.modelCovers) do cover:Hide() end
    self:SyncCoverArt()
    if not artReveal then
        self.artClip:ClearAllPoints()
        self.artClip:SetAllPoints(self.frame)
    end
    if modelReveal or artReveal or liquid then
        local clipStyle = modelReveal and AR.RevealStyle() == "CLIP"
        local clips = {}
        if artReveal then clips[#clips + 1] = self.artClip end
        if clipStyle then clips[#clips + 1] = self.modelClip end
        local ok, laid = pcall(self.LayoutReveal, self, clips)
        if ok and laid and modelReveal and not clipStyle then
            ok = pcall(self.LayoutModelCovers, self)
            laid = ok
        end
        if ok and laid and liquid then
            AR.Try("draw the liquid", self.LayoutLiquidLevel, self)
        end
        if ok and laid then
            self.revealing, self.modelRevealing, self.artRevealing = true, modelReveal, artReveal
            -- The status bars were just re-anchored; the next value is fed
            -- twice so the game redraws their fills (see Bar:FeedReveal).
            self.revealRelaid = true
            return
        end
    end
    -- Static, or Reveal could not be anchored: both layers show whole.
    for _, sb in ipairs(self.revealBars) do sb:Hide() end
    for _, cover in ipairs(self.modelCovers) do cover:Hide() end
    self:SyncCoverArt()
    self.artClip:ClearAllPoints()
    self.artClip:SetAllPoints(self.frame)
end

-- Gives the Reveal status bars the raw current and maximum value. Right
-- after Bar:LayoutModelFill re-anchored them, each bar is first set to a
-- different value (0 of 1): a status bar given the same value as before
-- does not move its fill, and the covers and clips stayed where they
-- were until the bar itself moved (seen in game, November 18, 2026). No
-- math runs on the value, so this works while it is secret.
function Bar:FeedReveal(cur, max)
    -- The raw values are kept (never compared or used in math) so the
    -- fills can be redrawn after the bar's inner area changes size.
    self.revealCur, self.revealMax = cur, max
    if not self.revealing then return end
    local relaid = self.revealRelaid
    self.revealRelaid = false
    local glides = self:Motion() == "GLIDE" and not AR.IsSegmented(self.config)
    if glides and not AR.IsSecret(cur) and not AR.IsSecret(max) and self.fillAt then
        -- A gliding fill the addon can read: the edge goes with the fill,
        -- which feeds it on every step (Bar:DrawMoved).
        if relaid then
            for _, sb in ipairs(self.revealBars) do
                pcall(sb.SetMinMaxValues, sb, 0, 1)
                pcall(sb.SetValue, sb, 0)
            end
        end
        self:FeedRevealShare(self.fillAt)
        return
    end
    for _, sb in ipairs(self.revealBars) do
        if relaid then
            pcall(sb.SetMinMaxValues, sb, 0, 1)
            pcall(sb.SetValue, sb, 0)
        end
        if glides and not relaid and AR.IsSecret(cur) then
            self:GiveStatusBar(sb, cur, max, true)
        else
            pcall(sb.SetMinMaxValues, sb, 0, max or 0)
            pcall(sb.SetValue, sb, cur or 0)
        end
    end
end

-- Puts the Reveal edge at a share of the bar (0 to 1).
function Bar:FeedRevealShare(share)
    for _, sb in ipairs(self.revealBars) do
        pcall(sb.SetMinMaxValues, sb, 0, 1)
        pcall(sb.SetValue, sb, share)
    end
end

-- Applies every setting: size, place, shown, colors, model, camera, art,
-- lock, the current value and the ElvUI look.
-- Each step runs through AR.Try, so a failing step is reported in chat
-- and the rest still apply; the bar is always shown or hidden at the end.
function Bar:ApplyAll()
    -- Art that isn't bar-shaped is taken off a real bar, with a chat line.
    if not self.isPreview and type(self.config) == "table" then
        AV.FixBorderSettings(self.config, AR.ART_FIELDS, ('the "%s" bar'):format(tostring(self.config.name or "resource")))
    end
    local cfg = AR.FillConfigDefaults(self.config)
    self.frame:SetSize(cfg.width or 200, cfg.height or 22)
    AR.Try("place the bar", self.ApplyPosition, self)
    self.backdropTex:SetColorTexture(AR.BackgroundColor(cfg))
    -- A bar that is turned off is hidden before its model is applied, so
    -- no model is set on it until it is shown.
    if (cfg.enabled == false or not AR.LoadsNow(cfg)) and not self.isPreview and not AR.moveMode then self.frame:Hide() end
    AR.Try("show the 3D model layer", self.ApplyModel, self)
    AR.Try("place the 3D model layer", self.PlaceModelScene, self)
    AR.Try("draw the art layer", self.ApplyArtLayer, self)
    AR.Try("draw the frame", self.ApplyFrameArt, self)
    -- The painted slab behind the bar (Modules/Pips/Backings.lua); a pip
    -- group has its own backing (Pip Studio).
    AR.Try("draw the backing", function()
        if not AV.ApplyBarBacking then return end
        if AR.IsPipGroup(cfg) then
            if self.barBacking then AV.ApplyBarBacking(self, { show = false }) end
        else
            -- Front layers go over the bar but under its text.
            self.frontAnchor = self.textFrame
            AV.ApplyBarBacking(self)
        end
    end)
    self.pipMax = nil -- the next value update lays the pips out again
    AR.Try("fill the bar with liquid", self.ApplyLiquid, self)
    AR.Try("set up the 3D model layer's fill", self.LayoutModelFill, self)
    AR.Try("set the lock", self.RefreshLock, self)
    AR.Try("draw the icon and ring", self.ApplyBadge, self)
    AR.Try("show the value", self.UpdateValue, self, self.currentValue or 0, self.maxValue or 0)
    AR.Try("apply the ElvUI appearance", function()
        if AR.SkinFrameForElvUI then AR.SkinFrameForElvUI(self.frame, NS:MatchElvUI(), AV.ShownBorder(cfg) ~= nil, AR.ThinEdgeAlpha(cfg) == 0) end
        -- The ElvUI look replaces the border; in Move mode a bar keeps
        -- its green border so it is easy to find.
        if self:ShowsMoveBorder() then
            local c = self.moverColor or AV.UI.MOVER_TEAL
            self.frame:SetBackdropBorderColor(c[1], c[2], c[3], AR.IsPipGroup(cfg) and 0 or 1)
        elseif self:LiquidEdgeless() then
            pcall(self.frame.SetBackdropColor, self.frame, 0, 0, 0, 0)
            self.frame:SetBackdropBorderColor(0, 0, 0, 0)
        end
    end)
    AR.Try("fit the model inside the border", self.ApplyInset, self)
    self:ReanchorSoon()
    -- ApplyInset can resize the area the Reveal status bars fill, so their
    -- fills are redrawn once more with the last value.
    if self.revealing then
        self.revealRelaid = true
        AR.Try("redraw Reveal", self.FeedReveal, self, self.revealCur or 0, self.revealMax or 0)
    end
    self:ApplyOffShown()
    self:SyncBadgeShown()
end

--------------------------------------------------------------------------
-- Icon and ring
-- A badge on the bar: a round or square shape (a very dark shade of its
-- color, or the resource's icon) with a ring round it and the resource's
-- percent or amount as text. It sits at the start, the middle or the end
-- of the bar, centered on the bar's edge like the cast bar's spell icon.
-- The bar's own value text moves clear of a badge at one end, and is
-- left out under a badge in the middle that shows text itself.
--------------------------------------------------------------------------

AR.BADGE_MIN_SIZE, AR.BADGE_MAX_SIZE = 20, 80
-- Text size for each choice, on a badge 36 pixels across; the text grows
-- and shrinks with the badge.
AR.BADGE_TEXT_SIZES = { SMALL = 9, MEDIUM = 12, LARGE = 15 }
AR.BADGE_BASE_SIZE = 36
-- How far text shown alone sits in from the end of the bar.
AR.BADGE_TEXT_PAD = 4
-- Width, as a share of the bar, of the step in the curve that shows and
-- hides the badge at its threshold while values are secret.
AR.BADGE_STEP = 0.0005
-- How dark the plain shape is: this share of its color.
AR.BADGE_DARK = 0.18
-- The ring for each shape: its texture, its size as a multiple of the
-- badge's size, and how far its center sits from the badge's center as a
-- share of the ring's size (x right, y up). The same rings as the cast
-- bar's icon.
AR.BADGE_RINGS = {
    ROUND = { texture = 136430, size = 2, x = 13 / 72, y = -14 / 72 },
    SQUARE = { texture = "Interface\\AddOns\\NyxStudio\\Media\\Borders\\NyxRing_Square", size = 1.24, x = 0, y = 0 },
}
-- The mask that crops the shape and the icon to a circle.
AR.BADGE_MASK = "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask"
-- How much of each edge a square icon trims off, hiding the icon's rim.
AR.BADGE_SQUARE_CROP = 0.07

-- The font list is shared by every tool (Shared/Panels.lua).
AR.GAME_FONTS = NS.AV.GAME_FONTS
AR.ListFonts = NS.AV.ListFonts

-- Returns how far a shown badge (icon and ring) reaches past each side of
-- the bar, in the bar's own units: left, right, top, bottom. All 0 with
-- no badge, or on a pip art bar (it has none). A ring counts as 1.4
-- times the badge's size (the visible ring; the round ring's picture has
-- a clear margin), a text-only badge as its size.
function AR.BadgeReach(cfg)
    if type(cfg) ~= "table" or AR.IsPipArtBar(cfg) then return 0, 0, 0, 0 end
    local b = AR.FillBadgeDefaults(cfg)
    if not b.show then return 0, 0, 0, 0 end
    local s = tonumber(b.size) or 30
    local k = (b.shape ~= "TEXT" and b.showRing ~= false) and 1.4 or 1
    local half = s * k / 2
    local w, h = tonumber(cfg.width) or 200, tonumber(cfg.height) or 22
    local vertical = cfg.orientation == "VERTICAL"
    local along, across = vertical and h or w, vertical and w or h
    -- Along the bar: the badge's center is at the start, the middle or
    -- the end.
    local c = (b.position == "START" and 0) or (b.position == "END" and along) or along / 2
    local lo, hi = math.max(0, half - c), math.max(0, c + half - along)
    local side = math.max(0, half - across / 2)
    if vertical then return side, side, hi, lo end
    return lo, hi, side, side
end

-- Returns the point of the bar the badge's center sits on.
function AR.BadgePoint(orientation, position)
    if position == "START" then return orientation == "VERTICAL" and "BOTTOM" or "LEFT" end
    if position == "END" then return orientation == "VERTICAL" and "TOP" or "RIGHT" end
    return "CENTER"
end

-- Returns the color (r, g, b) "Match the bar" uses: the fill picture's
-- when it is known (pips with art of their own show none), else the fill
-- color.
function AR.BarRGB(cfg)
    -- A Stagger bar turns green, yellow and red, so its fill colors are
    -- not used: the ring's color, unless a painted fill covers it.
    if cfg.resource == "STAGGER" and not AV.ArtRGB(cfg.artLayer) then return AR.BadgeColor(cfg) end
    return AV.BarMatchRGB(not AR.IsPipArtBar(cfg) and cfg.artLayer or nil, cfg.fillColor)
end

-- Returns the color the frame's Match uses: the bar's or the ring's.
function AR.FrameRGB(cfg)
    if cfg.edgeMatchBar then return AR.BarRGB(cfg) end
    local r, g, b = AR.BadgeColor(cfg)
    return AV.EdgeMatchRGB(type(cfg.badge) == "table" and cfg.badge.shape ~= "SQUARE" and cfg.badge.ringArt or nil, r, g, b)
end

-- Returns the badge's color. A badge that matches the bar takes a painted
-- fill's main color, or the
-- ring color of the color scheme the bar's two fill colors belong to
-- (the color the cast bar's ring takes from that scheme), or the bar's
-- fill color when they belong to none. Otherwise it is the badge's own.
-- Returns the badge glow's color: the bar's fill color while glowMatch is
-- on, else glowColor. A Stagger bar's fill colors are not used (it turns
-- green, yellow and red), so matched it takes the ring's color.
function AR.BadgeGlowColor(cfg)
    local b = cfg.badge or {}
    if b.glowMatch ~= false and cfg.resource == "STAGGER" then return AR.BadgeColor(cfg) end
    if b.glowMatch ~= false then return AR.BarRGB(cfg) end
    local c = b.glowColor
    c = type(c) == "table" and c or { 1, 1, 1, 1 }
    return c[1] or 1, c[2] or 1, c[3] or 1
end

function AR.BadgeColor(cfg)
    local b = cfg.badge or {}
    if b.matchBar ~= false then
        if not AR.IsPipArtBar(cfg) then
            local r, g, bl = AV.ArtRGB(cfg.artLayer)
            if r then return r, g, bl end
        end
        local scheme = NS.MatchPreset and NS.PresetNamed and NS.PresetNamed(NS.MatchPreset(cfg.fillColor, cfg.fillColor2))
        if scheme then return scheme.ring.r, scheme.ring.g, scheme.ring.b end
    end
    local c = (b.matchBar ~= false) and cfg.fillColor or b.color
    c = type(c) == "table" and c or { 0.2, 0.4, 1.0, 1 }
    return c[1] or 1, c[2] or 1, c[3] or 1
end

-- Creates the badge's pieces on bar: badge (its frame), badgeFill and
-- badgeFillSquare (the plain shape), badgeIcon and badgeIconSquare (the
-- resource's icon), badgeRing and badgeRingSquare, and badgeText. The
-- badge hangs over the bar's edge, so its frame sits beside the bar's
-- frame (under the same parent), is placed on it, and is shown and
-- hidden with it.
function AR.BuildBadge(bar, barFrame)
    local f = CreateFrame("Frame", nil, barFrame:GetParent())
    f:Hide()
    bar.badge = f
    barFrame:HookScript("OnShow", function() bar:SyncBadgeShown() end)
    barFrame:HookScript("OnHide", function() f:Hide() end)

    local function masked(layer, sub)
        local tex = f:CreateTexture(nil, layer, nil, sub)
        tex:SetAllPoints(f)
        local mask = f:CreateMaskTexture()
        mask:SetAllPoints(tex)
        pcall(mask.SetTexture, mask, AR.BADGE_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        pcall(tex.AddMaskTexture, tex, mask)
        return tex
    end
    bar.badgeFill = masked("BACKGROUND", 0)
    bar.badgeFillSquare = f:CreateTexture(nil, "BACKGROUND", nil, 0)
    bar.badgeFillSquare:SetAllPoints(f)
    bar.badgeIcon = masked("ARTWORK", 1)
    bar.badgeIconSquare = f:CreateTexture(nil, "ARTWORK", nil, 1)
    bar.badgeIconSquare:SetAllPoints(f)
    -- The round class icon brings its own background and thin ring, so it
    -- is drawn whole, not masked.
    bar.badgeGlow = AV.NewRingGlow(f)
    bar.badgeClass = f:CreateTexture(nil, "ARTWORK", nil, 2)
    bar.badgeClass:SetAllPoints(f)
    bar.badgeClass:Hide()
    local crop = AR.BADGE_SQUARE_CROP
    bar.badgeIconSquare:SetTexCoord(crop, 1 - crop, crop, 1 - crop)

    bar.badgeRing = f:CreateTexture(nil, "OVERLAY", nil, 1)
    pcall(bar.badgeRing.SetTexture, bar.badgeRing, AR.BADGE_RINGS.ROUND.texture)
    bar.badgeRingSquare = f:CreateTexture(nil, "OVERLAY", nil, 1)
    pcall(bar.badgeRingSquare.SetTexture, bar.badgeRingSquare, AR.BADGE_RINGS.SQUARE.texture)

    -- The text sits on its own frame, above the ring.
    local textFrame = CreateFrame("Frame", nil, f)
    textFrame:SetAllPoints(f)
    bar.badgeTextFrame = textFrame
    bar.badgeText = textFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bar.badgeText:SetPoint("CENTER", f, "CENTER", 0, 0)
    local path = bar.badgeText:GetFont()
    bar.badgeStandardFont = path
end

-- Tints a ring. The ring's picture is made gray first, so it takes the
-- color whatever its own colors are.
local function TintBadgeRing(ring, r, g, b)
    pcall(ring.SetDesaturated, ring, true)
    ring:SetVertexColor(r, g, b, 1)
end

-- Applies the badge's settings: shown or not, its place on the bar, its
-- shape, what is inside it, the ring, the colors and the text's font,
-- size and color.
function Bar:ApplyBadge()
    local cfg = self.config
    local b = AR.FillBadgeDefaults(cfg)
    local f = self.badge
    if not f then return end
    self:PlaceValueText()
    if not b.show or self:BadgeOff() then
        f:Hide()
        return
    end
    local size = b.size
    local textOnly = b.shape == "TEXT"
    local round = b.shape == "ROUND"
    f:ClearAllPoints()
    f:SetScale(self.frame:GetScale() or 1)
    f:SetSize(size, size)
    f:SetPoint("CENTER", self.frame, AR.BadgePoint(cfg.orientation, b.position), 0, 0)
    f:SetFrameStrata(self.frame:GetFrameStrata())
    f:SetFrameLevel((self.textFrame:GetFrameLevel() or 1) + 2)
    self.badgeTextFrame:SetFrameLevel(f:GetFrameLevel() + 1)

    local r, g, bl = AR.BadgeColor(cfg)
    local dark = AR.BADGE_DARK
    -- What is inside: the class icon (drawn whole), or a picture (the
    -- resource's icon, or the hero talents' icon) over the dark shape. A
    -- class or hero icon the game does not give falls back to the plain
    -- shape.
    local inside = textOnly and "PLAIN" or b.inside
    local classAtlas
    if inside == "CLASS" then classAtlas = AR.ClassIconAtlas() end
    local heroAtlas = (inside == "HERO") and AR.HeroTalentAtlas() or nil
    self.badgeFill:SetColorTexture(r * dark, g * dark, bl * dark, 1)
    self.badgeFillSquare:SetColorTexture(r * dark, g * dark, bl * dark, 1)
    self.badgeFill:SetShown(round and not classAtlas)
    self.badgeFillSquare:SetShown(not round and not textOnly and not classAtlas)

    if classAtlas then
        pcall(self.badgeClass.SetAtlas, self.badgeClass, classAtlas)
    end
    self.badgeClass:SetShown(classAtlas ~= nil)

    local icon = (inside == "ICON") and AR.ResourceIcon(cfg.resource) or nil
    if inside == "CLASS" and not classAtlas then icon = AR.ClassFallbackIcon() end
    local crop = AR.BADGE_SQUARE_CROP
    if heroAtlas then
        pcall(self.badgeIcon.SetAtlas, self.badgeIcon, heroAtlas)
        pcall(self.badgeIconSquare.SetAtlas, self.badgeIconSquare, heroAtlas)
    elseif icon then
        pcall(self.badgeIcon.SetTexture, self.badgeIcon, icon)
        self.badgeIcon:SetTexCoord(0, 1, 0, 1)
        pcall(self.badgeIconSquare.SetTexture, self.badgeIconSquare, icon)
        self.badgeIconSquare:SetTexCoord(crop, 1 - crop, crop, 1 - crop)
    end
    local picture = icon ~= nil or heroAtlas ~= nil
    self.badgeIcon:SetShown(picture and round)
    self.badgeIconSquare:SetShown(picture and not round and not textOnly)

    pcall(self.badgeRing.SetTexture, self.badgeRing, AR.BADGE_RINGS.ROUND.texture)
    pcall(self.badgeRingSquare.SetTexture, self.badgeRingSquare, AR.BADGE_RINGS.SQUARE.texture)
    for shape, ring in pairs({ ROUND = self.badgeRing, SQUARE = self.badgeRingSquare }) do
        local fit = AR.BADGE_RINGS[shape]
        ring:ClearAllPoints()
        ring:SetSize(size * fit.size, size * fit.size)
        ring:SetPoint("CENTER", f, "CENTER", size * fit.size * fit.x, size * fit.size * fit.y)
    end
    TintBadgeRing(self.badgeRing, r, g, bl)
    TintBadgeRing(self.badgeRingSquare, r, g, bl)
    -- Any other ring art replaces the ring's picture; white leaves it in
    -- its own colors.
    local ringUsed = round and self.badgeRing or self.badgeRingSquare
    if AV.ApplyRingArt(ringUsed, b.ringArt, f, size, size, round) then AV.TintRing(ringUsed, { r, g, bl }) end
    if textOnly then
        self.badgeGlow:Hide()
    else
        local gr, gg, gb = AR.BadgeGlowColor(cfg)
        self.badgeGlow:Apply(b.glow, round, b.ringArt, f, size, gr, gg, gb, b.showRing)
    end
    self.badgeRing:SetShown(b.showRing and round)
    self.badgeRingSquare:SetShown(b.showRing and not round and not textOnly)

    local text = self.badgeText
    -- Text alone sits inside the bar, against the end it is placed at;
    -- with a shape it sits on the middle of the shape.
    text:ClearAllPoints()
    if textOnly and b.position ~= "MIDDLE" then
        local point = AR.BadgePoint(cfg.orientation, b.position)
        local pad = (b.position == "START") and AR.BADGE_TEXT_PAD or -AR.BADGE_TEXT_PAD
        if cfg.orientation == "VERTICAL" then
            -- shiftX: a designed HUD can move it aside.
            text:SetPoint(point, self.frame, point, tonumber(b.shiftX) or 0, pad)
        else
            text:SetPoint(point, self.frame, point, pad, 0)
        end
    elseif textOnly then
        text:SetPoint("CENTER", self.frame, "CENTER", 0, 0)
    else
        text:SetPoint("CENTER", f, "CENTER", 0, 0)
    end
    local path = (b.font ~= "") and b.font or self.badgeStandardFont
    local points = AR.BADGE_TEXT_SIZES[b.textSize] * size / AR.BADGE_BASE_SIZE
    if not (path and pcall(text.SetFont, text, path, points, "OUTLINE") and text:GetFont()) then
        -- A font file that cannot be used falls back to the standard one.
        if self.badgeStandardFont then pcall(text.SetFont, text, self.badgeStandardFont, points, "OUTLINE") end
    end
    local tc = b.textColor
    text:SetTextColor(tc[1] or 1, tc[2] or 1, tc[3] or 1, tc[4] or 1)
    self:SyncBadgeShown()
end

-- Shows the badge when it is turned on and the bar is showing, and hides
-- it otherwise.
-- Returns true when the bar draws no icon and ring: a preview too low for
-- one, or a pip art bar (AR.IsPipArtBar).
function Bar:BadgeOff()
    return self.noBadge or AR.IsPipArtBar(self.config)
end

function Bar:SyncBadgeShown()
    local f, b = self.badge, self.config.badge
    if not f then return end
    f:SetShown(b ~= nil and b.show == true and not self:BadgeOff() and self.frame:IsShown())
end

-- Returns true when the badge sits on the middle of the bar with text of
-- its own, where the bar's value text would be drawn under it.
function Bar:BadgeCoversValueText()
    local b = self.config.badge
    return b ~= nil and b.show == true and not self:BadgeOff() and b.position == "MIDDLE" and b.text ~= "NONE"
end

-- Centers the value text on the part of the bar the badge leaves free:
-- a badge at one end moves the text a little toward the other end.
function Bar:PlaceValueText()
    local cfg = self.config
    local b = cfg.badge
    local shift = 0
    if b and b.show and not self:BadgeOff() and b.position ~= "MIDDLE" and b.shape ~= "TEXT" then
        shift = (b.position == "START") and (b.size / 4) or -(b.size / 4)
    end
    self.text:ClearAllPoints()
    if cfg.orientation == "VERTICAL" then
        self.text:SetPoint("CENTER", self.frame, "CENTER", 0, shift)
    else
        self.text:SetPoint("CENTER", self.frame, "CENTER", shift, 0)
    end
end

-- Shows a readable value on the badge: the percent, the amount, or
-- nothing.
function Bar:UpdateBadgeText(cur, max, pct)
    local b = self.config.badge
    local text = self.badgeText
    if not text or not b or not b.show or b.text == "NONE" then
        if text then text:Hide() end
        return
    end
    if b.text == "VALUE" then
        text:SetText(AR.FormatNumber(cur))
    else
        text:SetText(math.floor((pct or 0) * 100 + 0.5) .. "%")
    end
    text:Show()
end

-- Returns true when the badge shows only under or over its threshold.
-- The sample bars in the settings window always show it.
function Bar:BadgeHasThreshold()
    local b = self.config.badge
    return b ~= nil and b.show == true and not self:BadgeOff() and not self.isPreview
        and (b.visibility == "BELOW" or b.visibility == "ABOVE")
end

-- Shows or hides the whole badge for a readable fill between 0 and 1.
-- The percent is compared as the badge shows it, rounded: Below 75 hides
-- the badge at 75% and shows it at 74%. A hidden badge is fully clear,
-- not hidden, so the secret path can use the same switch.
function Bar:UpdateBadgeVisibility(pct)
    local f = self.badge
    if not f then return end
    if not self:BadgeHasThreshold() then
        f:SetAlpha(1)
        return
    end
    local b = self.config.badge
    local shown = math.floor((pct or 0) * 100 + 0.5)
    local on
    if b.visibility == "BELOW" then on = shown < b.threshold else on = shown > b.threshold end
    f:SetAlpha(on and 1 or 0)
end

-- Returns the points (x from 0 to 1, y the badge's alpha) of the curve
-- that shows and hides the badge at its threshold. The alpha changes
-- over a very short stretch ending where the rounded percent changes
-- side, so the curve matches Bar:UpdateBadgeVisibility.
function AR.BadgeThresholdPoints(visibility, threshold)
    local below = visibility == "BELOW"
    local edge = (threshold + (below and -0.5 or 0.5)) / 100
    local before, after = below and 1 or 0, below and 0 or 1
    if edge > 1 then return { { 0, before }, { 1, before } } end
    local points = { { 0, before } }
    if edge - AR.BADGE_STEP > 0 then points[#points + 1] = { edge - AR.BADGE_STEP, before } end
    points[#points + 1] = { edge, after }
    if edge < 1 then points[#points + 1] = { 1, after } end
    return points
end

-- Shows or hides the whole badge while the value is secret. No addon
-- code may compare a secret value, so the game does it: the resource's
-- percent goes through a curve that is 1 on the showing side of the
-- threshold and 0 on the other, and the result is handed to SetAlpha
-- untouched. When the game cannot do that, the badge stays showing.
function Bar:UpdateBadgeSecretVisibility()
    local f = self.badge
    if not f then return end
    if not self:BadgeHasThreshold() then
        f:SetAlpha(1)
        return
    end
    local b = self.config.badge
    local resource = self.config.resource
    local done = false
    pcall(function()
        -- Learns the percent scale while the percent is readable.
        if AR.ResourcePercent(resource) == nil then return end
        if not (C_CurveUtil and C_CurveUtil.CreateCurve) then return end
        local key = b.visibility .. ":" .. b.threshold .. ":" .. AR.percentScale
        if self.badgeAlphaKey ~= key then
            local curve = C_CurveUtil.CreateCurve()
            if Enum and Enum.LuaCurveType and Enum.LuaCurveType.Linear and curve.SetType then
                curve:SetType(Enum.LuaCurveType.Linear)
            end
            for _, p in ipairs(AR.BadgeThresholdPoints(b.visibility, b.threshold)) do
                curve:AddPoint(p[1] * AR.percentScale, p[2])
            end
            self.badgeAlphaCurve, self.badgeAlphaKey = curve, key
        end
        local alpha = AR.ResourcePercent(resource, self.badgeAlphaCurve)
        if alpha == nil then return end
        f:SetAlpha(alpha)
        done = true
    end)
    if not done then f:SetAlpha(1) end
end

-- Returns the resource's percent counted 0 to 100, possibly secret, or
-- nil when the game cannot give one. The game's percent runs 0 to 1 on
-- some clients; there a straight-line curve the game evaluates itself
-- turns it into 0 to 100, since no addon math may touch a secret value.
function Bar:SecretPercent()
    local resource = self.config.resource
    -- Learns the percent scale while the percent is readable.
    if AR.ResourcePercent(resource) == nil then return nil end
    if AR.percentScale == 100 then return AR.ResourcePercent(resource) end
    if not (C_CurveUtil and C_CurveUtil.CreateCurve) then return nil end
    local value
    local ok = pcall(function()
        if not self.badgeCurve then
            local curve = C_CurveUtil.CreateCurve()
            if Enum and Enum.LuaCurveType and Enum.LuaCurveType.Linear and curve.SetType then
                curve:SetType(Enum.LuaCurveType.Linear)
            end
            curve:AddPoint(0, 0)
            curve:AddPoint(1, 100)
            self.badgeCurve = curve
        end
        value = AR.ResourcePercent(resource, self.badgeCurve)
    end)
    if not ok then return nil end
    return value
end

-- Shows a secret value on the badge through the game's own formatting.
-- When the game gives no percent for the resource, the text is hidden.
function Bar:UpdateBadgeSecretText(cur)
    local b = self.config.badge
    local text = self.badgeText
    if not text or not b or not b.show or b.text == "NONE" then
        if text then text:Hide() end
        return
    end
    local ok = false
    if b.text == "VALUE" then
        ok = pcall(text.SetFormattedText, text, "%s", cur)
    else
        local pct = self:SecretPercent()
        if pct ~= nil then ok = pcall(text.SetFormattedText, text, "%.0f%%", pct) end
    end
    text:SetShown(ok)
end

--------------------------------------------------------------------------
-- Fill colors
-- A blended fill belongs to the bar, not to the current value: the fill
-- color sits where the bar starts growing and the fill to color where a
-- full bar ends, and the fill uncovers that blend as it grows. Smooth
-- bars and pip bars share this, so a pip bar reads as one blend split
-- into pips. Positions along the bar run from 0 (left or bottom) to 1.
--------------------------------------------------------------------------

-- Returns the color a share t (0 to 1) of the way from c1 to c2.
function AR.LerpColor(c1, c2, t)
    t = math.max(0, math.min(1, t or 0))
    local out = {}
    for i = 1, 4 do
        local a = c1[i] or (i == 4 and 1 or 0)
        local b = c2[i] or (i == 4 and 1 or 0)
        out[i] = a + (b - a) * t
    end
    return out
end

-- Returns how far along the growth a position on the bar is (0 where the
-- fill starts, 1 where a full bar ends).
function AR.GrowthSpot(growth, x)
    if growth == "REVERSE" then return 1 - x end
    if growth == "CENTER" then return math.abs(2 * x - 1) end
    return x
end

-- Returns the colors at the two ends (left or bottom first) of a stretch
-- of the bar from position a to position b.
function AR.StretchColors(c1, c2, growth, a, b)
    return AR.LerpColor(c1, c2, AR.GrowthSpot(growth, a)), AR.LerpColor(c1, c2, AR.GrowthSpot(growth, b))
end

-- The least solid a fill can be, so a bar's fill never vanishes.
AR.FILL_OPACITY_MIN = 0.1

-- Faded copies of colors, kept per color table so a value update makes
-- no new table while the color and the opacity stay the same.
local fadedColors = setmetatable({}, { __mode = "k" })

-- Returns color c with its alpha multiplied by opacity: c itself at full
-- opacity, otherwise a copy.
local function FadeColor(c, opacity)
    if opacity >= 1 then return c end
    local a = (c[4] or 1) * opacity
    local f = fadedColors[c]
    if not f or f[1] ~= c[1] or f[2] ~= c[2] or f[3] ~= c[3] or f[4] ~= a then
        f = { c[1], c[2], c[3], a }
        fadedColors[c] = f
    end
    return f
end

-- Returns the fill color and the fill to color the bar draws with for a
-- fill between 0 and 1. A bar that does not blend uses the fill color at
-- both ends. Stagger's warning colors replace both. The fill opacity is
-- carried in the alpha of both colors, so everything drawn from them
-- (smooth fill, pips, the secret-value fill and its color curve) takes it.
function AR.BarFillColors(cfg, pct, def)
    local opacity = math.max(AR.FILL_OPACITY_MIN, math.min(1, tonumber(cfg.fillOpacity) or 1))
    local c1 = cfg.fillColor or { 0.2, 0.4, 1.0, 1 }
    local c2 = (cfg.fillBlend and cfg.fillColor2) or c1
    -- During a big cooldown (Modules/Resources/Boost.lua) its colors.
    local bo = AR.boostActive and AR.boostActive[cfg] and cfg.boost
    if bo then
        c1 = bo.fillColor or c1
        c2 = (bo.blend and bo.fillColor2) or c1
    end
    if def and def.colorThresholds then
        local best
        for _, t in ipairs(def.colorThresholds) do
            if (pct or 0) >= t.pct and (not best or t.pct >= best.pct) then best = t end
        end
        if best then
            local c = { best.r, best.g, best.b, opacity }
            return c, c
        end
    end
    return FadeColor(c1, opacity), FadeColor(c2, opacity)
end

-- Fills a color object for SetGradient, reusing obj when given.
local function ColorObject(obj, c)
    local r, g, b, a = c[1] or 1, c[2] or 1, c[3] or 1, c[4] or 1
    if obj and obj.SetRGBA then
        obj:SetRGBA(r, g, b, a)
        return obj
    end
    if type(CreateColor) == "function" and not obj then
        local made = CreateColor(r, g, b, a)
        if type(made) == "table" then return made end
    end
    obj = obj or {}
    obj.r, obj.g, obj.b, obj.a = r, g, b, a
    return obj
end

-- Paints a texture with a blend from cMin (left or bottom) to cMax (right
-- or top). Each texture keeps two color objects it reuses, and its two
-- colors as fillMin and fillMax.
function AR.PaintStretch(tex, orientation, cMin, cMax)
    tex:SetColorTexture(1, 1, 1, 1)
    tex.minColorObject = ColorObject(tex.minColorObject, cMin)
    tex.maxColorObject = ColorObject(tex.maxColorObject, cMax)
    local ok, err = pcall(tex.SetGradient, tex, orientation == "VERTICAL" and "VERTICAL" or "HORIZONTAL", tex.minColorObject, tex.maxColorObject)
    if not ok then
        -- Without a gradient the stretch takes its first color, never white.
        tex:SetColorTexture(cMin[1] or 1, cMin[2] or 1, cMin[3] or 1, cMin[4] or 1)
        AR.ReportError("blend the fill colors", err)
    end
    tex.fillMin, tex.fillMax = cMin, cMax
end

--------------------------------------------------------------------------
-- Smooth fill
--------------------------------------------------------------------------

-- Sizes and anchors a fill texture for a fill between 0 and 1, following
-- the orientation and growth. With tex2 and center growth, tex is the half
-- after the middle (right or top) and tex2 the half before it. The fill is
-- never thinner than half a pixel.
function AR.ApplyFillGeometry(tex, frame, orientation, growth, pct, tex2)
    pct = math.max(0, math.min(1, pct or 0))
    local w, h = frame:GetWidth(), frame:GetHeight()
    local vertical = orientation == "VERTICAL"
    tex:ClearAllPoints()
    if growth == "CENTER" and tex2 then
        tex2:ClearAllPoints()
        if vertical then
            local half = math.max(0.25, h * pct / 2)
            tex:SetSize(w, half)
            tex:SetPoint("BOTTOM", frame, "CENTER", 0, 0)
            tex2:SetSize(w, half)
            tex2:SetPoint("TOP", frame, "CENTER", 0, 0)
        else
            local half = math.max(0.25, w * pct / 2)
            tex:SetSize(half, h)
            tex:SetPoint("LEFT", frame, "CENTER", 0, 0)
            tex2:SetSize(half, h)
            tex2:SetPoint("RIGHT", frame, "CENTER", 0, 0)
        end
        return
    end
    if vertical then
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

-- Returns the direction the fill's blend runs: "HORIZONTAL" (left to
-- right) or "VERTICAL" (bottom to top). Without fillGradientDir it runs
-- along the bar.
function AR.GradientDir(cfg)
    if cfg.fillGradientDir == "HORIZONTAL" or cfg.fillGradientDir == "VERTICAL" then return cfg.fillGradientDir end
    return cfg.orientation == "VERTICAL" and "VERTICAL" or "HORIZONTAL"
end

-- Returns true when the fill's blend runs across the bar instead of along
-- it: then every part of the fill shows the whole blend, side to side.
function AR.CrossGradient(cfg)
    local along = cfg.orientation == "VERTICAL" and "VERTICAL" or "HORIZONTAL"
    return AR.GradientDir(cfg) ~= along
end

-- The direction across a bar of orientation.
local function Across(orientation)
    return orientation == "VERTICAL" and "HORIZONTAL" or "VERTICAL"
end

-- Paints the smooth fill's colors for a fill between 0 and 1: each fill
-- texture shows the stretch of the bar's blend it covers. cross paints
-- the whole blend across the bar on each texture.
function AR.PaintSmoothFill(tex, tex2, orientation, growth, pct, c1, c2, cross)
    pct = math.max(0, math.min(1, pct or 0))
    if cross then
        AR.PaintStretch(tex, Across(orientation), c1, c2)
        if growth == "CENTER" and tex2 then AR.PaintStretch(tex2, Across(orientation), c1, c2) end
        return
    end
    if growth == "CENTER" and tex2 then
        AR.PaintStretch(tex, orientation, AR.StretchColors(c1, c2, growth, 0.5, 0.5 + pct / 2))
        AR.PaintStretch(tex2, orientation, AR.StretchColors(c1, c2, growth, 0.5 - pct / 2, 0.5))
    elseif growth == "REVERSE" then
        AR.PaintStretch(tex, orientation, AR.StretchColors(c1, c2, growth, 1 - pct, 1))
    else
        AR.PaintStretch(tex, orientation, AR.StretchColors(c1, c2, growth, 0, pct))
    end
end

-- Sizes and colors the smooth fill.
function Bar:UpdateSmoothFill(pct, c1, c2)
    local cfg = self.config
    if self.liquidOn then
        self.fillTexture:Hide()
        self.fillTexture2:Hide()
        self:PaintLiquid(c1, c2)
        return
    end
    local center = cfg.growth == "CENTER"
    AR.ApplyFillGeometry(self.fillTexture, self.frame, cfg.orientation, cfg.growth, pct, center and self.fillTexture2 or nil)
    self.fillTexture2:SetShown(center)
    AR.PaintSmoothFill(self.fillTexture, center and self.fillTexture2 or nil, cfg.orientation, cfg.growth, pct, c1, c2, AR.CrossGradient(cfg))
end

--------------------------------------------------------------------------
-- Movement
-- How a fill gets to a new amount (cfg.motion). A value the addon can
-- read is moved here, a little on every frame. A secret one is handed to
-- the game's status bars, which have a glide of their own; its speed is
-- the game's, and AR.GLIDE_RATE is set to look about the same. The value
-- text always shows the real amount at once.
--------------------------------------------------------------------------

-- How fast the fill and the spent part close in on the new amount: the
-- distance left shrinks by this many e-folds a second.
AR.GLIDE_RATE = 9
AR.DRAIN_RATE = 4
-- Closer than this share of the bar, the movement is over.
AR.GLIDE_DONE = 0.002

-- Returns how this bar moves now. Previews and test values jump.
function Bar:Motion()
    if self.isPreview or self.testMode then return "JUMP" end
    local m = self.config.motion
    -- Liquid has no spent part to drain; it sinks.
    if self.liquidOn and m == "DRAIN" then return "GLIDE" end
    return (m == "JUMP" or m == "DRAIN") and m or "GLIDE"
end

-- Returns the spent part's color: the fill's, much lighter.
function AR.TrailColor(c)
    local function Up(v) return (v or 1) + (1 - (v or 1)) * 0.6 end
    return Up(c and c[1]), Up(c and c[2]), Up(c and c[3]), 0.7 * ((c and c[4]) or 1)
end

-- Sends the fill to a share of the bar (0 to 1), as cfg.motion says.
function Bar:MoveFill(pct, c1, c2)
    self.moveTo, self.moveC1, self.moveC2 = pct, c1, c2
    local motion = self:Motion()
    if not self.fillAt or motion == "JUMP" or not self.frame:IsVisible() then
        self.fillAt, self.trailAt = pct, pct
    elseif motion == "DRAIN" then
        self.fillAt, self.trailAt = pct, math.max(self.trailAt or pct, pct)
    else
        self.trailAt = 0
    end
    self:DrawMoved()
    local moving = self.fillAt ~= pct or self.trailAt > pct
    if moving and not self.moveDriver then
        self.moveDriver = CreateFrame("Frame", nil, self.frame)
        self.moveDriver:SetScript("OnUpdate", function(_, dt) self:StepMove(dt) end)
    end
    if self.moveDriver then self.moveDriver:SetShown(moving) end
end

-- One step of the movement.
function Bar:StepMove(dt)
    local to = self.moveTo
    if not to or not self.fillAt then
        self.moveDriver:Hide()
        return
    end
    local function Step(at, rate)
        at = at + (to - at) * (1 - math.exp(-(dt or 0) * rate))
        return math.abs(at - to) <= AR.GLIDE_DONE and to or at
    end
    self.fillAt = Step(self.fillAt, AR.GLIDE_RATE)
    if (self.trailAt or 0) > to then self.trailAt = Step(self.trailAt, AR.DRAIN_RATE) end
    if self.fillAt == to and (self.trailAt or 0) <= to then self.moveDriver:Hide() end
    self:DrawMoved()
end

-- Draws the fill, the spent part, the spark and the Reveal edge where the
-- movement has got to.
function Bar:DrawMoved()
    local cfg = self.config
    self:UpdateSmoothFill(self.fillAt, self.moveC1, self.moveC2)
    self:PositionSpark(self.fillAt)
    local center = cfg.growth == "CENTER"
    local trail = (self.trailAt or 0) > self.fillAt
    if trail then
        AR.ApplyFillGeometry(self.trailTexture, self.frame, cfg.orientation, cfg.growth, self.trailAt, center and self.trailTexture2 or nil)
        local r, g, b, a = AR.TrailColor(self.moveC1)
        self.trailTexture:SetColorTexture(r, g, b, a)
        self.trailTexture2:SetColorTexture(r, g, b, a)
    end
    self.trailTexture:SetShown(trail)
    self.trailTexture2:SetShown(trail and center)
    if self.revealing and self:Motion() == "GLIDE" then self:FeedRevealShare(self.fillAt) end
end

-- Forgets where the fill was, so the next amount shows at once.
function Bar:StopMove()
    self.fillAt, self.trailAt, self.moveTo = nil, nil, nil
    if self.moveDriver then self.moveDriver:Hide() end
    self.trailTexture:Hide()
    self.trailTexture2:Hide()
end

-- Hands a status bar a secret amount. With glide the game slides its fill
-- there. The first secret amount after a readable one starts from where
-- the fill was, not from what the status bar held in the last fight.
function Bar:GiveStatusBar(sb, cur, max, glide)
    local how = glide and Enum and Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.ExponentialEaseOut
    if how and self.showingSecret then
        pcall(sb.SetMinMaxValues, sb, 0, max, how)
        if pcall(sb.SetValue, sb, cur, how) then return end
    elseif how and self.fillAt and not AR.IsSecret(max) then
        pcall(sb.SetMinMaxValues, sb, 0, max)
        pcall(sb.SetValue, sb, self.fillAt * max)
        if pcall(sb.SetValue, sb, cur, how) then return end
    end
    pcall(sb.SetMinMaxValues, sb, 0, max)
    pcall(sb.SetValue, sb, cur)
end

--------------------------------------------------------------------------
-- Spark
--------------------------------------------------------------------------

-- Returns whether the spark shows for a show mode and a fill. Full and
-- empty use 0.98 and 0.02 so the spark stays a moment at each end.
function AR.ComputeSparkVisible(mode, pct)
    pct = pct or 0
    if mode == "NEVER" then
        return false
    elseif mode == "FULL_ONLY" then
        return pct >= 0.98
    elseif mode == "EMPTY_ONLY" then
        return pct <= 0.02
    elseif mode == "HIDE_EMPTY" then
        return pct > 0
    end
    return true
end

-- How long the spark's line is for each size, as a share of the bar's
-- height (its width, on a vertical bar).
AR.SPARK_SIZES = { REGULAR = 1, LARGE = 1.25 }
-- How thick the spark is drawn.
AR.SPARK_THICKNESS = 12
-- The part of the spark texture, along its length, that holds the line.
-- The rest is see-through, so the whole texture drawn at the bar's
-- height shows a line only about half as long as the bar is tall. Only
-- this part is drawn, so a Regular spark's line spans the bar.
AR.SPARK_LINE_START, AR.SPARK_LINE_END = 0.25, 0.75

-- Sizes the sparks across the bar for the bar's spark size: as tall as a
-- horizontal bar (as wide as a vertical one) when Regular, a quarter more
-- when Large, and AR.SPARK_THICKNESS pixels along it. Only the line part
-- of the spark picture is drawn, turned a quarter turn on a vertical bar.
function Bar:SizeSparks()
    local cfg = self.config
    local vertical = cfg.orientation == "VERTICAL"
    local w, h = self.frame:GetWidth(), self.frame:GetHeight()
    local share = AR.SPARK_SIZES[cfg.sparkSize] or 1
    local a, b = AR.SPARK_LINE_START, AR.SPARK_LINE_END
    for _, sp in ipairs({ self.spark, self.spark2 }) do
        if vertical then
            sp:SetSize(w * share, AR.SPARK_THICKNESS)
            -- Corners in the order upper left, lower left, upper right,
            -- lower right: the line runs along the bar's width.
            pcall(sp.SetTexCoord, sp, 0, a, 1, a, 0, b, 1, b)
        else
            sp:SetSize(AR.SPARK_THICKNESS, h * share)
            pcall(sp.SetTexCoord, sp, 0, 1, a, b)
        end
    end
end

-- Moves the spark (two for center growth) to the fill's moving edge and
-- shows or hides it.
function Bar:PositionSpark(pct)
    local cfg = self.config
    pct = math.max(0, math.min(1, pct or 0))
    local visible = cfg.sparkEnabled and AR.ComputeSparkVisible(cfg.sparkShowMode, pct)
    local w, h = self.frame:GetWidth(), self.frame:GetHeight()
    self:SizeSparks()
    self.spark:ClearAllPoints()
    self.spark2:ClearAllPoints()
    self:FreeSpark(self.spark)
    self:FreeSpark(self.spark2)
    self.spark:SetAlpha(1)
    if cfg.growth == "CENTER" then
        if cfg.orientation == "VERTICAL" then
            local edge = (h * pct) / 2
            self.spark:SetPoint("CENTER", self.frame, "CENTER", 0, edge)
            self.spark2:SetPoint("CENTER", self.frame, "CENTER", 0, -edge)
        else
            local edge = (w * pct) / 2
            self.spark:SetPoint("CENTER", self.frame, "CENTER", edge, 0)
            self.spark2:SetPoint("CENTER", self.frame, "CENTER", -edge, 0)
        end
        self.spark:SetShown(visible)
        self.spark2:SetShown(visible)
    else
        if cfg.orientation == "VERTICAL" then
            local y = (cfg.growth == "REVERSE") and (h - h * pct) or (h * pct)
            self.spark:SetPoint("CENTER", self.frame, "BOTTOM", 0, y)
        else
            local x = (cfg.growth == "REVERSE") and (w - w * pct) or (w * pct)
            self.spark:SetPoint("CENTER", self.frame, "LEFT", x, 0)
        end
        self.spark:SetShown(visible)
        self.spark2:Hide()
    end
end

--------------------------------------------------------------------------
-- Pips
--------------------------------------------------------------------------

-- Space in pixels between two pips.
AR.PIP_GAP = 3
-- The most pips a bar draws.
AR.PIP_MAX_COUNT = 20

-- Returns a table mapping each pip's place (1 to total, left to right or
-- bottom to top) to its fill order, where 1 lights first. Reverse lights
-- the far pip first and center lights the middle first.
function Bar:ComputePipOrder(total)
    local order = {}
    if total <= 0 then return order end
    if self.config.growth == "REVERSE" then
        for i = 1, total do order[i] = total - i + 1 end
    elseif self.config.growth == "CENTER" then
        local mid = (total + 1) / 2
        local idxs = {}
        for i = 1, total do idxs[i] = i end
        table.sort(idxs, function(a, b)
            local da, db = math.abs(a - mid), math.abs(b - mid)
            if da ~= db then return da < db end
            return a < b
        end)
        for priority, i in ipairs(idxs) do order[i] = priority end
    else
        for i = 1, total do order[i] = i end
    end
    return order
end

-- Pip layout (pipArt.layout): gap is the space between pips in pixels
-- (AR.PIP_GAP when unset; below 0 the pips overlap); pips[i] = { x, y,
-- size } moves pip i by x and y times its short side and sizes it by size,
-- around its own middle.
AR.PIP_GAP_MIN, AR.PIP_GAP_MAX = -20, 40
AR.PIP_SHIFT_MAX = 3
-- A drag in Move mode can take a pip much further than the sliders do
-- (a thin bar's pips are small, so 3 pip heights was only a few dozen
-- pixels and the pip stopped dead under the cursor).
AR.PIP_DRAG_MAX = 60
AR.PIP_SIZE_MIN, AR.PIP_SIZE_MAX = 0.25, 3

-- Returns a bar's gap between pips in pixels.
function AR.PipGap(cfg)
    local l = cfg and type(cfg.pipArt) == "table" and cfg.pipArt.layout
    local g = l and tonumber(l.gap)
    if not g then return AR.PIP_GAP end
    return math.max(AR.PIP_GAP_MIN, math.min(AR.PIP_GAP_MAX, g))
end

-- Returns pip i's own place and size: x, y (shares of its short side) and
-- size (1 = as laid out).
function AR.PipPlace(cfg, i)
    local l = cfg and type(cfg.pipArt) == "table" and cfg.pipArt.layout
    local p = l and type(l.pips) == "table" and l.pips[i]
    if type(p) ~= "table" then return 0, 0, 1 end
    local m = AR.PIP_DRAG_MAX
    local x = math.max(-m, math.min(m, tonumber(p.x) or 0))
    local y = math.max(-m, math.min(m, tonumber(p.y) or 0))
    local size = math.max(AR.PIP_SIZE_MIN, math.min(AR.PIP_SIZE_MAX, tonumber(p.size) or 1))
    return x, y, size
end

-- Returns where pip i of total starts and ends along the bar, as shares
-- of the bar's length (0 to 1), for a bar length in pixels. gap defaults
-- to AR.PIP_GAP.
function AR.PipStretch(i, total, length, gap)
    gap = gap or AR.PIP_GAP
    local pipLen = math.max(1, (length - gap * (total - 1)) / math.max(1, total))
    local a = (i - 1) * (pipLen + gap)
    if length <= 0 then return (i - 1) / total, i / total end
    return a / length, math.min(1, (a + pipLen) / length)
end

-- Creates, shows and places the pip frames for this many pips, hides the
-- extras, and records the fill order.
function Bar:LayoutPipFrames(total)
    local gap = AR.PipGap(self.config)
    for i = 1, total do
        local pip = self.pips[i]
        if not pip then
            pip = CreateFrame("Frame", nil, self.frame)
            pip.tex = pip:CreateTexture(nil, "ARTWORK")
            pip.tex:SetAllPoints()
            -- The bar's fill texture, cut to this pip's stretch of the bar.
            pip.fillArtTex = pip:CreateTexture(nil, "ARTWORK", nil, 1)
            pip.fillArtTex:SetAllPoints()
            pip.fillArtTex:Hide()
            -- The part of a recharging pip already filled (Essence).
            pip.partTex = pip:CreateTexture(nil, "ARTWORK", nil, 2)
            pip.partTex:Hide()
            -- Pip art: the glow sits under the icon, and both draw above
            -- the pip's color, its fill texture and its recharge.
            pip.glowTex = pip:CreateTexture(nil, "ARTWORK", nil, 3)
            pip.glowTex:SetAllPoints()
            pip.glowTex:Hide()
            pip.iconTex = pip:CreateTexture(nil, "ARTWORK", nil, 4)
            pip.iconTex:SetAllPoints()
            pip.iconTex:Hide()
            -- Behind painted set art: a dim grey copy of the full pip,
            -- so an empty pip (a frame with a hollow middle) reads solid.
            pip.backTex = pip:CreateTexture(nil, "ARTWORK", nil, 4)
            pip.backTex:Hide()
            -- Animated set art over all of those, and its one-shot
            -- activation on top.
            pip.setTex = pip:CreateTexture(nil, "ARTWORK", nil, 5)
            pip.setTex:Hide()
            pip.fxTex = pip:CreateTexture(nil, "ARTWORK", nil, 6)
            pip.fxTex:Hide()
            -- Overcharge (Maelstrom Weapon stacks 6 to 10): the glow in the
            -- player's color, added on top.
            pip.ocTex = pip:CreateTexture(nil, "ARTWORK", nil, 7)
            pcall(pip.ocTex.SetBlendMode, pip.ocTex, "ADD")
            pip.ocTex:Hide()
            self.pips[i] = pip
        end
        pip:Show()
    end
    for i = total + 1, #self.pips do
        if self.pips[i] then self.pips[i]:Hide() end
    end
    -- Each pip is placed by its middle, so its own place and size
    -- (AR.PipPlace) move and size it around that middle.
    local w, h = self.frame:GetWidth(), self.frame:GetHeight()
    if AR.IsPipGroup(self.config) then
        self:LayoutPipGroup(total)
        w, h = self.frame:GetWidth(), self.frame:GetHeight()
    elseif self.config.orientation == "VERTICAL" then
        local pipH = math.max(1, (h - gap * (total - 1)) / math.max(1, total))
        local short = math.min(w, pipH)
        for i = 1, total do
            local pip = self.pips[i]
            local x, y, size = AR.PipPlace(self.config, i)
            pip:ClearAllPoints()
            pip:SetSize(w * size, pipH * size)
            pip:SetPoint("CENTER", self.frame, "BOTTOM", x * short, (i - 1) * (pipH + gap) + pipH / 2 + y * short)
        end
    else
        local pipW = math.max(1, (w - gap * (total - 1)) / math.max(1, total))
        local short = math.min(pipW, h)
        for i = 1, total do
            local pip = self.pips[i]
            local x, y, size = AR.PipPlace(self.config, i)
            pip:ClearAllPoints()
            pip:SetSize(pipW * size, h * size)
            pip:SetPoint("CENTER", self.frame, "LEFT", (i - 1) * (pipW + gap) + pipW / 2 + x * short, y * short)
        end
    end
    self.pipOrder = self:ComputePipOrder(total)
    self:LayoutBoostGlows(total)
    -- The pip art is drawn once here; value updates only change its opacity.
    local pipArt = self.config.pipArt
    local length = (self.config.orientation == "VERTICAL") and h or w
    for i = 1, total do
        AV.ApplyArtLayer(self.pips[i].glowTex, pipArt and pipArt.glow)
        AV.ApplyArtLayer(self.pips[i].iconTex, pipArt and pipArt.icon)
        for _, tex in ipairs({ self.pips[i].glowTex, self.pips[i].iconTex }) do
            tex:ClearAllPoints()
            tex:SetAllPoints(self.pips[i])
        end
        -- The fill texture: drawn as for the whole bar, then cut to this
        -- pip's stretch so the pips together show one picture.
        local fa = self.pips[i].fillArtTex
        self.pips[i].blockArt = nil
        if AV.ApplyArtLayer(fa, self.config.artLayer) ~= false and self.config.artLayer then
            local a, b = AR.PipStretch(i, total, length, gap)
            AR.CutTexCoord(fa, self.config.orientation == "VERTICAL", a, b)
        end
    end
    self:LayoutPipSet(total)
    -- Pip movers follow the pips (Move individual pips).
    if self.UpdateMoveHandles and not self.isPreview then self:UpdateMoveHandles() end
end

--------------------------------------------------------------------------
-- Pip Studio groups
-- A pip group's pips are squares placed round the frame's middle by the
-- group's shape or by hand (Modules/Pips/Layout.lua). The frame is made
-- just big enough to hold them, the same distance each side of its
-- middle, so the middle (where the group is anchored) never moves.
--------------------------------------------------------------------------

-- Places the first `total` pips of a pip group and its backing.
function Bar:LayoutPipGroup(total)
    local AP = NS:Module("pips")
    local spots, gw, gh = AP.Spots(self.config, total)
    gw, gh = math.max(8, gw), math.max(8, gh)
    -- A frame anchored by a corner would shift its middle when resized:
    -- it is put back on the middle it had.
    local cx, cy = self.frame:GetCenter()
    self.frame:SetSize(gw, gh)
    self.config.width, self.config.height = gw, gh
    if cx and not self.frame.nyxHeld and self.config.point ~= "CENTER" and not self.isPreview and not self.config.anchorFrameName then
        local nx, ny = self.frame:GetCenter()
        if nx and (math.abs(nx - cx) > 0.01 or math.abs(ny - cy) > 0.01) then
            self.frame:ClearAllPoints()
            self.frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx, cy)
            self.config.point, self.config.relativePoint = "CENTER", "BOTTOMLEFT"
            AV.SaveDraggedOffset(self.frame, self.config)
        end
    end
    for i = 1, total do
        local pip, s = self.pips[i], spots[i] or { x = 0, y = 0, size = 1 }
        pip:ClearAllPoints()
        pip:SetSize(s.size, s.size)
        pip:SetPoint("CENTER", self.frame, "CENTER", s.x, s.y)
        if pip.partTex then pip.partTex:Hide() end
    end
    self:ApplyPipBacking(total)
end

-- Draws a pip group's backing layers (Modules/Pips/Backings.lua).
function Bar:ApplyPipBacking(total)
    NS:Module("pips").DrawBackingLayers(self, total or self.pipMax or #(self.pips or {}))
end

-- Shows a recharging pip of a pip group: the next empty pip pulses dimly
-- while its resource comes back (never a part-filled pip).
function Bar:UpdatePipPulse()
    local AP = NS:Module("pips")
    -- Blizzard style shows the real recharge, not a pulse.
    if self.blizzStyle then
        AP.BlizzardUpdate(self, self.blizzStyle)
        return
    end
    local total, filled = self.pipMax or 0, self.pipFilled or 0
    local want = AP.Recharging(self.config, filled, total)
    local nextPip
    if want then
        for i = 1, total do
            if self.pipOrder and self.pipOrder[i] == filled + 1 then nextPip = self.pips[i] end
        end
    end
    for _, pip in ipairs(self.pips) do
        if pip.partTex then pip.partTex:Hide() end
        if pip ~= nextPip and pip.pulsing then
            pip.pulsing = nil
            pip:SetAlpha(1)
        end
    end
    if nextPip then
        nextPip.pulsing = true
        nextPip:SetAlpha(AP.PulseAlpha(GetTime()))
    end
    if nextPip and not self.pulseDriver then
        self.pulseDriver = CreateFrame("Frame", nil, self.frame)
        self.pulseDriver.elapsed = 0
        self.pulseDriver:SetScript("OnUpdate", function(d, dt)
            d.elapsed = d.elapsed + (dt or 0)
            if d.elapsed < 0.05 then return end
            d.elapsed = 0
            pcall(self.UpdatePipPulse, self)
        end)
    end
    if self.pulseDriver then self.pulseDriver:SetShown(nextPip ~= nil) end
end

-- Returns false when a pip group has its animations turned off: its pips
-- then swap between the full and the empty picture with nothing played.
local function PipAnimates(bar)
    local cfg = bar.config
    return not (cfg.pipStudio == true and type(cfg.pip) == "table" and cfg.pip.animate == false)
end

-- Returns a bar's Pip timing (TOGETHER, RIPPLE or LOOSE). Only Pip Studio
-- groups have the setting.
local function PipTiming(bar)
    local cfg = bar.config
    if cfg.pipStudio ~= true then return "TOGETHER" end
    return AR.PipTiming(cfg.pip)
end

-- Returns the looping frame pip shows now: its own with Ripple or Loose,
-- else the bar's.
local function LoopFrameOf(bar, pip)
    return (pip and pip.loopFrame) or bar.pipLoopFrame or 0
end

--------------------------------------------------------------------------
-- Animated pip sets
-- A set's sheets are flipbooks (AR.PIP_SHEET). One driver per bar steps
-- every pip to the same looping frame and plays each pip's activation
-- once when it lights. Which pips are lit still comes from UpdatePipFill,
-- so the set only changes the bar's own textures.
--------------------------------------------------------------------------

-- Shows one frame of a sheet on a texture.
local function ShowSheetFrame(tex, f)
    local l, r, t, b = AR.PipFrameCoords(f)
    tex:SetTexCoord(l, r, t, b)
end

-- Sets up the set art on the first `total` pips: square, centered on the
-- pip, as big as the pip's short side times the art size. The set takes
-- the place of the pip's color and fill texture. With no set the set
-- textures hide and the pips show their color again.
function Bar:LayoutPipSet(total)
    local pipArt = self.config.pipArt
    local set = AR.GetPipSet(pipArt and pipArt.set, pipArt)
    -- A pip group in Blizzard style draws the game's own pips, rebuilt
    -- (Modules/Pips/BlizzardStyle.lua), in place of any set.
    local AP = NS:Module("pips")
    local blizz = AP.BlizzardStyleFor and AP.BlizzardStyleFor(self.config)
    self.blizzStyle = blizz
    if blizz then
        self.pipSet = nil
        for i = 1, total do if self.pips[i].backTex then self.pips[i].backTex:Hide() end end
        AP.BlizzardLayout(self, blizz, total)
        self:UpdatePipDriver()
        return
    end
    for i = 1, total do
        if self.pips[i].blizzTex then AP.BlizzardClearPip(self.pips[i]) end
    end
    if AP.BlizzardHideHolder then AP.BlizzardHideHolder(self) end
    if self.blizzDriver then self.blizzDriver:Hide() end
    -- The art pack loads only once a bar uses an animated set.
    if set and AR.PipArtNeedsPack(pipArt) then AR.EnsurePipPack() end
    self.pipSet = set
    local scale = AR.PipSetScale(pipArt)
    for i = 1, total do
        local pip = self.pips[i]
        -- Each pip's own set (Mix designs), else the bar's.
        pip.pipSetEntry = AR.PipSetForSlot(pipArt, i)
        pip.setSheet = nil
        pip.setLit = nil
        pip.fxStart = nil
        pip.fxTex:Hide()
        self:ClearOvercharge(pip)
        if set then
            local side = math.max(1, math.min(pip:GetWidth(), pip:GetHeight()) * scale)
            -- A still picture keeps its own shape inside the square.
            local w, h = side, side
            local art = pip.pipSetEntry and pip.pipSetEntry.still and pip.pipSetEntry.litArt
            if art and art.w and art.h and art.w > 0 and art.h > 0 then
                if art.w >= art.h then h = side * art.h / art.w else w = side * art.w / art.h end
            end
            for _, tex in ipairs({ pip.setTex, pip.fxTex, pip.backTex, pip.ocTex }) do
                tex:ClearAllPoints()
                tex:SetSize(w, h)
                tex:SetPoint("CENTER", pip, "CENTER", 0, 0)
            end
            pip.setW, pip.setH = w, h
            pip.trStart = nil
            pip.setTex:SetAlpha(1)
            pip.setTex:Show()
            pip.tex:Hide()
            if pip.fillArtTex then pip.fillArtTex:Hide() end
            self:ShowPipBacking(pip, pipArt)
        else
            pip.setTex:Hide()
            pip.backTex:Hide()
            pip.tex:Show()
        end
    end
    self:UpdatePipDriver()
end

--------------------------------------------------------------------------
-- Overcharge
-- In a second round (Maelstrom Weapon stacks 6 to 10) a lit pip is
-- overcharged. A set with overcharge slices shows slice A (its glow grey)
-- in place of its fill sheet and slice B (its glow in white) on top in
-- the bar's overcharge color, added as light. Any other painted set shows
-- its own sheet greyed and tinted, with a tinted copy added on top. The
-- tint fades in and out over AR.OVERCHARGE_FADE seconds.
--------------------------------------------------------------------------

-- Shows cell c (a fill-sheet cell: 20-29 idle, 31 full, 30 empty) on a
-- flip pip and its overcharge layer, in the pip's overcharge mode.
function Bar:ShowFlipFrame(pip, c)
    local mode = pip.ocMode
    if mode == "SLICE" then
        local k = (c >= AR.FLIP_IDLE_FIRST and c < AR.FLIP_IDLE_FIRST + AR.FLIP_IDLE_COUNT) and (c - AR.FLIP_IDLE_FIRST) or nil
        ShowSheetFrame(pip.setTex, k and (AR.OVERCHARGE_A_IDLE + k) or AR.OVERCHARGE_A_FULL)
        ShowSheetFrame(pip.ocTex, k and (AR.OVERCHARGE_B_IDLE + k) or AR.OVERCHARGE_B_FULL)
    else
        ShowSheetFrame(pip.setTex, c)
        if mode == "TINT" then ShowSheetFrame(pip.ocTex, c) end
    end
end

-- Hides a pip's overcharge layer at once (the pips were laid out again).
function Bar:ClearOvercharge(pip)
    pip.ocMode, pip.ocStart, pip.ocOut = nil, nil, nil
    if pip.ocTex then pip.ocTex:Hide() end
    if pip.setTex then pcall(pip.setTex.SetDesaturated, pip.setTex, false) end
end

-- Starts the overcharge look (mode "SLICE" or "TINT") or ends it (nil):
-- the tinted layer fades in or out.
function Bar:StartOvercharge(pip, mode, fillSheet)
    local c = AR.OverchargeColor(self.config)
    if mode then
        local sheet = (mode == "SLICE") and pip.setSheet or fillSheet
        pcall(pip.ocTex.SetTexture, pip.ocTex, AR.PipSheetPath(sheet))
        pcall(pip.ocTex.SetDesaturated, pip.ocTex, mode == "TINT")
        pip.ocTex:SetVertexColor(c[1], c[2], c[3])
        if mode == "TINT" then
            -- The whole pip is greyed and tinted; the copy on top brightens it.
            pcall(pip.setTex.SetDesaturated, pip.setTex, true)
            pip.setTex:SetVertexColor(c[1], c[2], c[3])
        end
        self:ShowFlipFrame(pip, PipAnimates(self) and AR.FlipIdleCell(LoopFrameOf(self, pip)) or AR.FLIP_LIT_CELL)
        pip.ocTex:SetAlpha(0)
        pip.ocTex:Show()
        pip.ocOut = false
    elseif pip.ocTex:IsShown() then
        pip.ocOut = true
    else
        return
    end
    pip.ocStart = GetTime()
    self:UpdatePipDriver()
end

-- One step of an overcharge fade.
function Bar:StepOvercharge(pip, now)
    local t = math.min(1, (now - pip.ocStart) / AR.OVERCHARGE_FADE)
    local strength = (pip.ocMode == "TINT") and AR.OVERCHARGE_TINT_ADD or 1
    if pip.ocOut then
        pip.ocTex:SetAlpha((1 - t) * strength)
        if t >= 1 then pip.ocTex:Hide(); pip.ocStart, pip.ocOut = nil, nil end
    else
        pip.ocTex:SetAlpha(t * strength)
        if t >= 1 then pip.ocStart = nil end
    end
end
AR.OVERCHARGE_TINT_ADD = 0.55

-- Shows (or hides) the dim grey full pip behind a painted pip: the full
-- cell of its own sheet, greyed and darkened. Off with pipArt.emptyBack
-- false, and for art that is not painted.
AR.EMPTY_BACK_SHADE, AR.EMPTY_BACK_ALPHA = 0.32, 0.85
function Bar:ShowPipBacking(pip, pipArt)
    local set = self.pipSet and (pip.pipSetEntry or self.pipSet)
    if not (set and set.flip) or (pipArt and pipArt.emptyBack == false) then
        pip.backTex:Hide()
        return
    end
    pcall(pip.backTex.SetTexture, pip.backTex, AR.PipSheetPath(set.flip))
    ShowSheetFrame(pip.backTex, AR.FLIP_LIT_CELL)
    pip.backTex:SetDesaturated(true)
    local v = AR.EMPTY_BACK_SHADE
    pip.backTex:SetVertexColor(v, v, v)
    pip.backTex:SetAlpha(AR.EMPTY_BACK_ALPHA)
    pip.backTex:Show()
end

-- Shows the lit or unlit sheet for pip slot i and starts its activation
-- when it has just lit. wasLit is the pip's state before this update (nil
-- right after the pips were laid out, which never plays an activation).
function Bar:ApplyPipSet(pip, i, lit, wasLit)
    local set = self.pipSet and (pip.pipSetEntry or self.pipSet)
    if not set then return end
    if set.still then
        -- A still picture: the full or empty one, colored; an empty pip
        -- without its own picture shows the full one greyed and dimmed.
        local key = lit and "LIT" or "UNLIT"
        -- No sheet yet: the pips were just laid out (a settings change).
        local fresh = pip.setSheet == nil
        if pip.setSheet ~= key then
            pip.setSheet = key
            pip.setLit = nil
            AR.ShowStillArt(pip.setTex, (not lit and set.unlitArt) or set.litArt)
        end
        if pip.setLit ~= lit then
            pip.setLit = lit
            AR.ColorStillPip(pip.setTex, set, self.config.pipArt, lit)
        end
        -- A pip that filled or emptied since the last update plays the
        -- transition (never right after the pips were laid out).
        if not fresh and wasLit ~= nil and wasLit ~= lit then self:StartPipTransition(pip, set, lit) end
        return
    end
    if set.flip then
        -- A flip set: one sheet; the empty cell, or the idle loop when
        -- full. Filling plays the fill cells; emptying plays them back.
        -- Where points can be charged (a Rogue's combo points) a set
        -- with a charged sheet shows it on a full, charged point.
        local fillSheet, chargedSheet = AR.FlipSheets(set, self.chargedPoints ~= nil)
        local order = self.pipOrder and self.pipOrder[i] or i
        -- In a second round (Maelstrom Weapon) a pip lit again is
        -- overcharged: the set's own overcharge slices, or its fill sheet
        -- tinted (AR.OverchargeColor).
        local over = false
        if self.overflowCount then
            fillSheet, chargedSheet = set.flip, nil
            over = lit and self.chargedPoints[order] == true
        end
        local slice = over and set.flipOvercharge or nil
        local mode = slice and "SLICE" or (over and "TINT") or nil
        local charged = lit and chargedSheet ~= nil and self.chargedPoints[order] == true
        local sheet = slice or (charged and chargedSheet) or fillSheet
        if pip.setSheet ~= sheet then
            pip.setSheet = sheet
            pip.setLit = nil
            pcall(pip.setTex.SetTexture, pip.setTex, AR.PipSheetPath(sheet))
        end
        local modeChanged = pip.ocMode ~= mode
        if pip.setLit ~= lit or modeChanged then
            pip.setLit = lit
            pip.ocMode = mode
            AR.ApplyPipColor(pip.setTex, self.config.pipArt, lit)
            pcall(pip.setTex.SetDesaturated, pip.setTex, false)
            self:ShowFlipFrame(pip, lit and (PipAnimates(self) and AR.FlipIdleCell(LoopFrameOf(self, pip)) or AR.FLIP_LIT_CELL) or AR.FLIP_UNLIT_CELL)
            if modeChanged then self:StartOvercharge(pip, mode, fillSheet) end
        end
        if lit and wasLit == false then
            -- The fill plays over the empty pip (never over the dim
            -- backing), so its see-through parts show the empty frame.
            self:StartPipActivation(pip, set, false, fillSheet, true)
        elseif not lit and wasLit == true then
            -- A spent point shows its empty frame at once.
            if pip.fxStart then self:StopPipActivation(pip) end
        elseif lit and pip.flipCharged ~= nil and pip.flipCharged ~= charged then
            -- A full point became charged (its charged sheet plays from
            -- the full pip) or stopped being charged (it plays back).
            self:StartPipActivation(pip, set, not charged, chargedSheet)
        end
        pip.flipCharged = charged
        return
    end
    local name = AR.PickPipSheet(lit and set.lit or set.unlit, i)
    if pip.setSheet ~= name then
        pip.setSheet = name
        pcall(pip.setTex.SetTexture, pip.setTex, AR.PipSheetPath(name))
        ShowSheetFrame(pip.setTex, LoopFrameOf(self, pip))
    end
    if pip.setLit ~= lit then
        pip.setLit = lit
        AR.ApplyPipColor(pip.setTex, self.config.pipArt, lit)
    end
    if lit and wasLit == false and set.activate then
        self:StartPipActivation(pip, set)
    elseif not lit and pip.fxStart then
        self:StopPipActivation(pip)
    end
end

-- Colors a still set's picture on tex for a full or an empty pip: the
-- bar's color mode, and an empty pip with no empty picture of its own
-- greyed and dimmed.
function AR.ColorStillPip(tex, set, pipArt, lit)
    AR.ApplyPipColor(tex, pipArt, lit)
    if not lit and not set.unlitArt then
        local r, g, b = tex:GetVertexColor()
        local k = AR.STILL_UNLIT_SHADE
        pcall(tex.SetDesaturated, tex, true)
        tex:SetVertexColor((r or 1) * k, (g or 1) * k, (b or 1) * k)
    end
end

-- Starts a still pip's transition (AR.TransitionFrame): filling (lit) or
-- emptying. The overlay (fxTex) shows a bright copy of the full picture,
-- the empty picture fading out, or the full picture fading out as it
-- empties, as the style asks.
function Bar:StartPipTransition(pip, set, lit)
    local style = AR.PipTransition(self.config.pipArt)
    if style == "NONE" or not pip.setW or not PipAnimates(self) then return end
    pip.trStart, pip.trOn, pip.trStyle = GetTime(), lit, style
    local fx = pip.fxTex
    local first = AR.TransitionFrame(style, lit, 0).fx
    if first then
        local showUnlit = first.unlit
        AR.ShowStillArt(fx, (showUnlit and set.unlitArt) or set.litArt)
        pcall(fx.SetBlendMode, fx, first.add and "ADD" or "BLEND")
        if first.add then
            pcall(fx.SetDesaturated, fx, true)
            fx:SetVertexColor(1, 1, 1)
        else
            AR.ColorStillPip(fx, set, self.config.pipArt, not showUnlit)
        end
    end
    self:DrawPipTransition(pip, 0)
end

-- Draws a still pip's transition at share t (0 to 1).
function Bar:DrawPipTransition(pip, t)
    local f = AR.TransitionFrame(pip.trStyle, pip.trOn, t)
    local w, h = pip.setW or 1, pip.setH or 1
    local tex = pip.setTex
    tex:ClearAllPoints()
    tex:SetSize(math.max(0.5, w * f.scale), math.max(0.5, h * f.scale))
    tex:SetPoint("CENTER", pip, "CENTER", 0, f.rise * h)
    tex:SetAlpha(f.alpha)
    pcall(tex.SetRotation, tex, f.turn)
    local fx = pip.fxTex
    if f.fx then
        fx:ClearAllPoints()
        fx:SetSize(math.max(0.5, w * f.fx.scale), math.max(0.5, h * f.fx.scale))
        fx:SetPoint("CENTER", pip, "CENTER", 0, 0)
        fx:SetAlpha(f.fx.alpha)
        fx:Show()
    else
        fx:Hide()
    end
end

-- Ends a still pip's transition: the picture back at rest, the overlay
-- hidden.
function Bar:EndPipTransition(pip)
    pip.trStart = nil
    local tex = pip.setTex
    tex:ClearAllPoints()
    tex:SetSize(pip.setW or 1, pip.setH or 1)
    tex:SetPoint("CENTER", pip, "CENTER", 0, 0)
    tex:SetAlpha(1)
    pcall(tex.SetRotation, tex, 0)
    pip.fxTex:Hide()
    pcall(pip.fxTex.SetBlendMode, pip.fxTex, "BLEND")
end

-- Plays the set's activation on a pip. A list of activations is taken in
-- turn, one per lighting pip across the whole bar. overEmpty (a flip
-- set's fill): the pip shows its empty cell under the fill, instead of
-- hiding, until the fill ends.
function Bar:StartPipActivation(pip, set, reverse, sheet, overEmpty)
    if not PipAnimates(self) then return end
    set = set or pip.pipSetEntry or self.pipSet
    pip.fxReverse = reverse == true
    -- sheet names the sheet to play (a flip set's fill or charged sheet).
    local name = sheet or set.activate
    if type(name) == "table" then
        self.pipActivateTurn = ((self.pipActivateTurn or 0) % #name) + 1
        name = name[self.pipActivateTurn]
    end
    if not name then return end
    pcall(pip.fxTex.SetTexture, pip.fxTex, AR.PipSheetPath(name))
    AR.ApplyPipColor(pip.fxTex, self.config.pipArt, true)
    ShowSheetFrame(pip.fxTex, pip.fxReverse and (AR.PIP_ACTIVATE_FRAMES - 1) or 0)
    pip.fxTex:Show()
    pip.fxStart = GetTime()
    pip.fxOverEmpty = overEmpty == true and set.flip ~= nil or nil
    if pip.fxOverEmpty then
        self:ShowFlipFrame(pip, AR.FLIP_UNLIT_CELL)
        pip.setTex:SetAlpha(1)
    elseif set.covers then
        pip.setTex:SetAlpha(0)
    end
    self:UpdatePipDriver()
end

-- Ends a pip's activation and shows its own picture again.
function Bar:StopPipActivation(pip)
    local overEmpty = pip.fxOverEmpty
    pip.fxStart = nil
    pip.fxReverse = nil
    pip.fxOverEmpty = nil
    pip.fxTex:Hide()
    pip.setTex:SetAlpha(1)
    -- A fill that ran over the empty cell hands back to the full pip.
    if overEmpty and pip.setLit then
        self:ShowFlipFrame(pip, PipAnimates(self) and AR.FlipIdleCell(LoopFrameOf(self, pip)) or AR.FLIP_LIT_CELL)
    end
end

-- One step of the driver: moves every set pip to the looping frame for
-- now and steps or ends each running activation.
function Bar:StepPipSet()
    if not self.pipSet then return end
    local now = GetTime()
    local barFrame = AR.PipLoopFrame(now)
    local barMoved = barFrame ~= self.pipLoopFrame
    self.pipLoopFrame = barFrame
    local timing = PipTiming(self)
    local fps = AR.PIP_ACTIVATE_FPS
    for i = 1, self.pipMax or 0 do
        local pip = self.pips[i]
        if pip and pip:IsShown() then
            -- Each pip's own frame (Pip timing Ripple or Loose).
            local f, moved = barFrame, barMoved
            local t = now - AR.PipTimeOffset(timing, i)
            if timing ~= "TOGETHER" then
                f = AR.PipLoopFrame(t)
                moved = f ~= pip.loopFrame
            end
            pip.loopFrame = f
            local own = pip.pipSetEntry or self.pipSet
            if not PipAnimates(self) then
                -- Animations off: each pip keeps the picture it has.
            elseif own.flip then
                if moved and pip.setLit and not pip.fxOverEmpty then self:ShowFlipFrame(pip, AR.FlipIdleCell(f)) end
                -- A secret point's lit look keeps the idle loop too.
                local layer = pip.secretLayer
                if moved and self.showingSecretPips and layer and layer.flipSheet then
                    layer.lit:SetTexCoord(AR.PipFrameCoords(AR.FlipIdleCell(f)))
                end
                if moved and self.showingSecretPips and pip.secretOver and pip.secretOver.flipSheet then
                    self:ShowSecretOverFrame(pip.secretOver, f)
                end
            elseif moved and not own.still then
                ShowSheetFrame(pip.setTex, f)
            end
            if pip.ocStart then self:StepOvercharge(pip, now) end
            if pip.trStart then
                local dur = pip.trOn and AR.TRANSITION_ON_SECONDS or AR.TRANSITION_OFF_SECONDS
                local t = (now - pip.trStart) / dur
                if t >= 1 then self:EndPipTransition(pip) else self:DrawPipTransition(pip, t) end
            end
            if pip.fxStart then
                local speed = pip.fxReverse and AR.FLIP_EMPTY_SPEED or 1
                local af = math.floor((now - pip.fxStart) * fps * speed)
                if af >= AR.PIP_ACTIVATE_FRAMES then
                    self:StopPipActivation(pip)
                else
                    ShowSheetFrame(pip.fxTex, pip.fxReverse and (AR.PIP_ACTIVATE_FRAMES - 1 - af) or af)
                end
            end
        end
    end
end

-- Runs the driver while the bar shows a set, and stops it otherwise.
function Bar:UpdatePipDriver()
    if not self.pipDriver then
        local driver = CreateFrame("Frame", nil, self.frame)
        driver:Hide()
        driver:SetScript("OnUpdate", function() self:StepPipSet() end)
        self.pipDriver = driver
    end
    self.pipDriver:SetShown(self.pipSet ~= nil and (self.pipMax or 0) > 0)
end

-- Returns true when art is one of the retired Nyx pip shapes or glows
-- (Media/Pips, no longer shipped). A bar that still has one
-- drops it (AR.FillConfigDefaults).
function AR.IsRetiredPipArt(art)
    local v = type(art) == "table" and tostring(art.value or ""):lower():gsub("/", "\\") or ""
    return v:find("media\\pips\\nyxpip_", 1, true) ~= nil
end

-- Narrows a texture's current coordinates to the stretch from share a to
-- share b along the bar (left to right, or bottom to top on a vertical
-- bar), keeping whatever crop and rotation it already has.
function AR.CutTexCoord(tex, vertical, a, b)
    local ok, ulx, uly, llx, lly, urx, ury, lrx, lry = pcall(tex.GetTexCoord, tex)
    if not ok or not lry then return end
    local function lerp(p, q, t) return p + (q - p) * t end
    if vertical then
        -- Bottom edge LL-LR, top edge UL-UR.
        local nllx, nlly = lerp(llx, ulx, a), lerp(lly, uly, a)
        local nlrx, nlry = lerp(lrx, urx, a), lerp(lry, ury, a)
        local nulx, nuly = lerp(llx, ulx, b), lerp(lly, uly, b)
        local nurx, nury = lerp(lrx, urx, b), lerp(lry, ury, b)
        tex:SetTexCoord(nulx, nuly, nllx, nlly, nurx, nury, nlrx, nlry)
    else
        -- Left edge UL-LL, right edge UR-LR.
        local nulx, nuly = lerp(ulx, urx, a), lerp(uly, ury, a)
        local nllx, nlly = lerp(llx, lrx, a), lerp(lly, lry, a)
        local nurx, nury = lerp(ulx, urx, b), lerp(uly, ury, b)
        local nlrx, nlry = lerp(llx, lrx, b), lerp(lly, lry, b)
        tex:SetTexCoord(nulx, nuly, nllx, nlly, nurx, nury, nlrx, nlry)
    end
end

-- Returns how far the next point of a recharging resource has filled (0
-- to 1), or nil when the resource doesn't recharge one point at a time
-- or the game won't say. Essence, read with UnitPartialPower.
function AR.PartialPip(cfg)
    if cfg.resource ~= "ESSENCE" or type(UnitPartialPower) ~= "function" then return nil end
    local pt = Enum and Enum.PowerType and Enum.PowerType.Essence or 19
    local ok, v = pcall(UnitPartialPower, "player", pt)
    if not ok or AR.IsSecret(v) or type(v) ~= "number" then return nil end
    return math.max(0, math.min(1, v / 1000))
end

-- Shows how far the next pip has filled on the pip after the lit ones,
-- in its lit colors faded, and keeps it moving while it recharges.
function Bar:UpdatePartialPip()
    if AR.IsPipGroup(self.config) then return self:UpdatePipPulse() end
    local total = self.pipMax or 0
    local filled = self.pipFilled or 0
    local part = (total > 0 and filled < total) and AR.PartialPip(self.config) or nil
    local nextPip
    if part and part > 0 then
        for i = 1, total do
            if self.pipOrder and self.pipOrder[i] == filled + 1 then nextPip = self.pips[i] end
        end
    end
    for _, pip in ipairs(self.pips) do
        if pip ~= nextPip and pip.partTex then pip.partTex:Hide() end
    end
    if nextPip then
        local t = nextPip.partTex
        local vertical = self.config.orientation == "VERTICAL"
        local w, h = nextPip:GetWidth(), nextPip:GetHeight()
        t:ClearAllPoints()
        if vertical then
            t:SetSize(w, math.max(0.5, h * part)); t:SetPoint("BOTTOM", nextPip, "BOTTOM", 0, 0)
        else
            t:SetSize(math.max(0.5, w * part), h); t:SetPoint("LEFT", nextPip, "LEFT", 0, 0)
        end
        local c = self.pipLitColor or { 1, 1, 1, 1 }
        t:SetColorTexture(c[1] or 1, c[2] or 1, c[3] or 1, 0.55)
        t:Show()
    end
    -- Keep moving while a pip recharges.
    local want = part ~= nil and filled < total
    if want and not self.partialDriver then
        self.partialDriver = CreateFrame("Frame", nil, self.frame)
        self.partialDriver.elapsed = 0
        self.partialDriver:SetScript("OnUpdate", function(d, dt)
            d.elapsed = d.elapsed + (dt or 0)
            if d.elapsed < 0.05 then return end
            d.elapsed = 0
            pcall(self.UpdatePartialPip, self)
        end)
    end
    if self.partialDriver then self.partialDriver:SetShown(want) end
end

-- Opacity of the glow and icon on an unlit pip: dimmed, not hidden.
local UNLIT_ART_ALPHA = 0.35

-- Shows one pip's art full for a lit pip and dimmed for an unlit one.
-- The art itself is drawn when the pips are laid out.
function Bar:ApplyPipArt(pip, lit)
    local alpha = lit and 1 or UNLIT_ART_ALPHA
    pip.glowTex:SetAlpha(alpha)
    pip.iconTex:SetAlpha(alpha)
end

-- Puts the overcharge texture (art) on a block's fill texture, or the
-- bar's own fill texture back (art nil), cut to the block's stretch.
function Bar:ApplyBlockArt(pip, i, total, length, art)
    if pip.blockArt == art then return end
    pip.blockArt = art
    local layer = art or self.config.artLayer
    local fa = pip.fillArtTex
    if AV.ApplyArtLayer(fa, layer) ~= false and layer then
        local a, b = AR.PipStretch(i, total, length, AR.PipGap(self.config))
        AR.CutTexCoord(fa, self.config.orientation == "VERTICAL", a, b)
    end
end

-- Returns a color darkened for an unlit pip.
local function Unlit(c)
    return { (c[1] or 0) * 0.25, (c[2] or 0) * 0.25, (c[3] or 0) * 0.25, 0.65 }
end
AR.UnlitColor = Unlit

-- Big cooldown glow (Modules/Resources/Boost.lua): while the bar's big
-- cooldown runs, a soft glow sits behind each pip, or round the outside of
-- a smooth bar, so the cooldown shows even on painted pips and fill
-- textures. Requested December 14, 2026. White unless the player
-- tints it (cfg.boost.glowColor); it can pulse (cfg.boost.glowPulse); a
-- smooth bar's glow has a shape (cfg.boost.glowShape). The glows are the
-- bar frame's own textures, so they draw under every pip.
AR.BOOST_GLOW_TEX = "Interface\\AddOns\\NyxStudio\\Media\\Pips\\NyxPip_GlowSoft"
AR.BOOST_GLOW_SIZE = 2.0      -- times the pip's longer side
AR.BOOST_GLOW_CROP = 0.12     -- cut from each edge of a pip's glow picture, so more of it is bright
AR.BOOST_GLOW_LIT = 1         -- opacity behind a lit pip
AR.BOOST_GLOW_UNLIT = 0.5     -- opacity behind an empty pip
AR.BOOST_GLOW_SECRET = 0.8    -- opacity behind every pip while the count is secret
-- Pulsing: the glow's opacity swings between PULSE_LOW and full once
-- every PULSE_SECONDS.
AR.BOOST_GLOW_PULSE_LOW = 0.3
AR.BOOST_GLOW_PULSE_SECONDS = 1.6

-- The shapes of a smooth bar's glow, in menu order. ends: the glow's
-- opacity at the bar's ends (the middle is full); reach: how far past the
-- bar's edge it goes, times the bar's thickness.
AR.BOOST_GLOW_SHAPES = {
    { key = "SOFT",  text = "Soft edge",                 ends = 1,    reach = 0.9 },
    { key = "TAPER", text = "Fades toward the ends",     ends = 0.35, reach = 1.0 },
    { key = "OVAL",  text = "Oval, mostly in the middle", ends = 0.15, reach = 1.1 },
}
AR.BOOST_GLOW_SHAPE_DEFAULT = "TAPER"

-- Returns the shape entry for key (the default when unknown).
function AR.BoostGlowShape(key)
    for _, e in ipairs(AR.BOOST_GLOW_SHAPES) do if e.key == key then return e end end
    return AR.BoostGlowShape(AR.BOOST_GLOW_SHAPE_DEFAULT)
end

-- Returns the glow settings of cfg's big cooldown: on (the cooldown runs
-- and the glow is wanted), its color, and whether it pulses.
function AR.BoostGlowOf(cfg)
    local bo = type(cfg) == "table" and cfg.boost
    local on = bo and AR.boostActive and AR.boostActive[cfg] == true and bo.glow ~= false or false
    local c = (bo and bo.glowColor) or { 1, 1, 1, 1 }
    -- Match the bar: the color the bar has while the cooldown runs.
    if bo and bo.glowMatch then
        c = { AV.BarMatchRGB(not AR.IsPipArtBar(cfg) and (bo.fillArt or cfg.artLayer) or nil, bo.fillColor) }
    end
    return on, c, bo and bo.glowPulse == true or false
end

-- Returns how strong a pulsing glow is now, from PULSE_LOW to 1.
function AR.BoostGlowPulse(t)
    local low = AR.BOOST_GLOW_PULSE_LOW
    local wave = 0.5 + 0.5 * math.sin((tonumber(t) or 0) * 2 * math.pi / AR.BOOST_GLOW_PULSE_SECONDS)
    return low + (1 - low) * wave
end

-- Draws a glow piece's blend: color c, opacity a1 to a2 along
-- orientation, all times m. A texture with a blend ignores SetAlpha
-- [tested on the 12.2 PTR, December 14, 2026], so its opacity lives here.
local function DrawGlowFade(tex, m)
    local f = tex.nyxFade
    local c = f.c
    tex.minColorObject = ColorObject(tex.minColorObject, { c[1], c[2], c[3], f.a1 * m })
    tex.maxColorObject = ColorObject(tex.maxColorObject, { c[1], c[2], c[3], f.a2 * m })
    local ok = pcall(tex.SetGradient, tex, f.o, tex.minColorObject, tex.maxColorObject)
    if not ok then tex:SetVertexColor(c[1] or 1, c[2] or 1, c[3] or 1, (f.a1 + f.a2) / 2 * m) end
end

-- Colors a glow piece c, its opacity running from a1 to a2 along orientation.
local function GlowFade(tex, orientation, c, a1, a2)
    tex.nyxFade = { o = orientation, c = c, a1 = a1, a2 = a2 }
    DrawGlowFade(tex, 1)
end

-- Sets a glow texture's opacity to m: through its blend when it has one.
local function GlowAlpha(tex, m)
    if tex.nyxFade then DrawGlowFade(tex, m) else tex:SetAlpha(m) end
end

-- Sets a glow texture's opacity: base, times the pulse when it pulses.
function Bar:SetGlowAlpha(tex, base)
    tex.nyxGlowBase = base
    local pulse = self.glowPulsing and AR.BoostGlowPulse(GetTime and GetTime() or 0) or 1
    GlowAlpha(tex, base * pulse)
end

-- Every glow texture the bar has.
function Bar:EachGlow(fn)
    for _, g in ipairs(self.boostGlows or {}) do fn(g) end
    for _, g in ipairs(self.boostBarGlow or {}) do fn(g) end
end

-- Starts or stops the pulse: it runs while any glow shows and the
-- player asked for it.
function Bar:SyncGlowPulse()
    local _, _, pulse = AR.BoostGlowOf(self.config)
    local any = false
    self:EachGlow(function(g) if g:IsShown() then any = true end end)
    local want = pulse and any
    if want and not self.glowPulseDriver then
        local d = CreateFrame("Frame", nil, self.frame)
        d:SetScript("OnUpdate", function()
            local m = AR.BoostGlowPulse(GetTime and GetTime() or 0)
            self:EachGlow(function(g)
                if g:IsShown() and g.nyxGlowBase then GlowAlpha(g, g.nyxGlowBase * m) end
            end)
        end)
        self.glowPulseDriver = d
    end
    if self.glowPulseDriver then self.glowPulseDriver:SetShown(want) end
    if self.glowPulsing and not want then
        self:EachGlow(function(g) if g.nyxGlowBase then GlowAlpha(g, g.nyxGlowBase) end end)
    end
    self.glowPulsing = want
end

-- Sizes and places the glow behind each of the first `total` pips, and
-- hides the rest.
function Bar:LayoutBoostGlows(total)
    self.boostGlows = self.boostGlows or {}
    for i = 1, total do
        local pip = self.pips[i]
        local g = self.boostGlows[i]
        if not g then
            g = self.frame:CreateTexture(nil, "ARTWORK", nil, 7)
            g:SetTexture(AR.BOOST_GLOW_TEX)
            local k = AR.BOOST_GLOW_CROP
            g:SetTexCoord(k, 1 - k, k, 1 - k)
            pcall(g.SetBlendMode, g, "ADD")
            g:Hide()
            self.boostGlows[i] = g
        end
        local w, h = pip:GetSize()
        local size = math.max(tonumber(w) or 0, tonumber(h) or 0) * AR.BOOST_GLOW_SIZE
        g:ClearAllPoints()
        g:SetSize(math.max(1, size), math.max(1, size))
        g:SetPoint("CENTER", pip, "CENTER", 0, 0)
    end
    for i = total + 1, #self.boostGlows do self.boostGlows[i]:Hide() end
end

-- Shows or hides pip i's glow: in color c, brighter when lit.
function Bar:SetBoostGlow(i, on, c, lit)
    local g = self.boostGlows and self.boostGlows[i]
    if not g then return end
    if not on then g:Hide(); return end
    g:SetVertexColor(c[1] or 1, c[2] or 1, c[3] or 1)
    self:SetGlowAlpha(g, (lit and AR.BOOST_GLOW_LIT or AR.BOOST_GLOW_UNLIT) * (c[4] or 1))
    g:Show()
end

-- The glow round the outside of a smooth bar (one drawn as a single fill,
-- not pips). Four pieces of the glow picture: half the picture at each end,
-- and its middle column stretched along each half of the bar, so the glow
-- runs evenly along the sides; the shape sets how much it fades toward the
-- ends. The bar frame's lowest textures, so the bar covers the middle.
AR.BOOST_BAR_GLOW_MIN = 6     -- the shortest reach past the bar's edge
AR.BOOST_BAR_GLOW_MAX = 26    -- the longest reach

-- Shows the glow round a smooth bar, or hides it.
function Bar:SetBoostBarGlow(on)
    local parts = self.boostBarGlow
    if not on then
        if parts then for _, t in ipairs(parts) do t:Hide() end end
        return
    end
    local _, c = AR.BoostGlowOf(self.config)
    local shape = AR.BoostGlowShape(self.config.boost and self.config.boost.glowShape)
    if not parts then
        parts = {}
        for i = 1, 4 do
            local t = self.frame:CreateTexture(nil, "BACKGROUND", nil, -8)
            t:SetTexture(AR.BOOST_GLOW_TEX)
            pcall(t.SetBlendMode, t, "ADD")
            parts[i] = t
        end
        self.boostBarGlow = parts
    end
    local f = self.frame
    local w, h = f:GetWidth() or 0, f:GetHeight() or 0
    local vertical = self.config.orientation == "VERTICAL"
    local short = vertical and w or h
    local pad = math.max(AR.BOOST_BAR_GLOW_MIN, math.min(AR.BOOST_BAR_GLOW_MAX, short * shape.reach))
    local across = short + 2 * pad         -- the glow's thickness
    local cap = across / 2                 -- each end piece's length
    local e = shape.ends
    -- a: the start's end piece, z: the far end's, m1 and m2 the two halves
    -- of the middle (m1 next to a). The whole picture is used, so the glow
    -- fades out completely at its edge.
    local a, m1, m2, z = parts[1], parts[2], parts[3], parts[4]
    for _, t in ipairs(parts) do t:ClearAllPoints() end
    local o
    if vertical then
        o = "VERTICAL"
        a:SetSize(across, cap); a:SetPoint("TOP", f, "BOTTOM", 0, cap - pad); a:SetTexCoord(0, 1, 0.5, 1)
        z:SetSize(across, cap); z:SetPoint("BOTTOM", f, "TOP", 0, pad - cap); z:SetTexCoord(0, 1, 0, 0.5)
        m1:SetPoint("BOTTOMLEFT", a, "TOPLEFT"); m1:SetPoint("TOPRIGHT", f, "RIGHT", pad, 0)
        m2:SetPoint("BOTTOMLEFT", f, "LEFT", -pad, 0); m2:SetPoint("TOPRIGHT", z, "BOTTOMRIGHT")
        m1:SetTexCoord(0, 1, 0.5, 0.5); m2:SetTexCoord(0, 1, 0.5, 0.5)
    else
        o = "HORIZONTAL"
        a:SetSize(cap, across); a:SetPoint("RIGHT", f, "LEFT", cap - pad, 0); a:SetTexCoord(0, 0.5, 0, 1)
        z:SetSize(cap, across); z:SetPoint("LEFT", f, "RIGHT", pad - cap, 0); z:SetTexCoord(0.5, 1, 0, 1)
        m1:SetPoint("TOPLEFT", a, "TOPRIGHT"); m1:SetPoint("BOTTOMRIGHT", f, "BOTTOM", 0, -pad)
        m2:SetPoint("TOPLEFT", f, "TOP", 0, pad); m2:SetPoint("BOTTOMRIGHT", z, "BOTTOMLEFT")
        m1:SetTexCoord(0.5, 0.5, 0, 1); m2:SetTexCoord(0.5, 0.5, 0, 1)
    end
    GlowFade(a, o, c, e, e)
    GlowFade(z, o, c, e, e)
    GlowFade(m1, o, c, e, 1)
    GlowFade(m2, o, c, 1, e)
    -- With bars shorter than their glow is thick the middle has no room.
    local roomy = (vertical and h or w) > 2 * (cap - pad)
    m1:SetShown(roomy); m2:SetShown(roomy)
    a:Show(); z:Show()
    for _, t in ipairs(parts) do self:SetGlowAlpha(t, c[4] or 1) end
end

-- Lights the first `filled` pips in fill order and dims the rest. Each
-- pip shows its own stretch of the bar's blend.
-- Returns true when a bar shows its resource's points in two rounds on
-- the same pips: a pip group or a block-style Resource Bars bar on
-- Maelstrom Weapon, unless its "Stacks 6 to 10 on the same pips" is off
-- (cfg.pip.overflow on a group, cfg.overflow on a bar).
function AR.UsesOverflow(cfg)
    local def = cfg and AR.GetResourceDef(cfg.resource)
    if def and def.overflowHalf then return AR.IsPipGroup(cfg) and type(cfg.pip) == "table" and cfg.pip.overflow == true end
    if not (def and def.overflowAt) then return false end
    if AR.IsPipGroup(cfg) then
        return not (type(cfg.pip) == "table" and cfg.pip.overflow == false)
    end
    return AR.IsSegmented(cfg) and cfg.overflow ~= false
end

-- Returns how many pips a bar with a second round shows: the resource's
-- own number, or half its most points (Bone Shield).
function AR.OverflowAt(cfg, max)
    local def = AR.GetResourceDef(cfg.resource)
    return def.overflowAt or math.max(1, math.ceil((tonumber(max) or 0) / 2))
end

function Bar:UpdatePipFill(filled, total, c1, c2)
    -- No resource has more than a handful of pips; a larger maximum (a
    -- value left over from a smooth resource) is held at AR.PIP_MAX_COUNT
    -- instead of building a frame for each.
    total = math.max(0, math.min(AR.PIP_MAX_COUNT, math.floor(tonumber(total) or 0)))
    if self.pipMax ~= total then
        self.pipMax = total
        self:LayoutPipFrames(total)
    end
    local cfg = self.config
    local length = (cfg.orientation == "VERTICAL") and self.frame:GetHeight() or self.frame:GetWidth()
    local cross = cfg.fillBlend and AR.CrossGradient(cfg)
    local showArt = cfg.artLayer ~= nil
    local boosting, glowColor = AR.BoostGlowOf(cfg)
    self.pipFilled = filled
    self.pipLitColor = c1
    -- Which points are charged, where the resource has such a thing.
    self.chargedPoints = AR.ChargedPoints(cfg)
    -- With a second round the pips lit again are marked the same way and
    -- shown with the set's overflow sheet (or the overflow color).
    if self.overflowCount then
        self.chargedPoints = {}
        for n = 1, self.overflowCount do self.chargedPoints[n] = true end
    end
    local overColor = self.overflowCount and AR.OverchargeColor(cfg) or nil
    -- An overcharged block may show its own texture (cfg.overchargeArt).
    local overArt = self.overflowCount and cfg.overchargeArt or nil
    for i = 1, total do
        local pip = self.pips[i]
        local priority = self.pipOrder and self.pipOrder[i]
        local lit = priority ~= nil and priority <= filled
        -- The fill texture shows only on lit pips, so the count stays
        -- easy to read.
        local over = lit and overColor ~= nil and priority ~= nil and self.chargedPoints[priority] == true
        if pip.fillArtTex then
            self:ApplyBlockArt(pip, i, total, length, over and overArt or nil)
            pip.fillArtTex:SetShown((showArt or (over and overArt ~= nil)) and lit and not self.pipSet)
        end
        local a, b = AR.PipStretch(i, total, length, AR.PipGap(cfg))
        local cMin, cMax
        if cross then cMin, cMax = c1, c2 else cMin, cMax = AR.StretchColors(c1, c2, cfg.growth, a, b) end
        if over then cMin, cMax = overColor, overColor end
        -- The big cooldown glow, in this pip's stretch of the cooldown colors.
        self:SetBoostGlow(i, boosting, glowColor, lit)
        if not lit then cMin, cMax = Unlit(cMin), Unlit(cMax) end
        AR.PaintStretch(pip.tex, cross and Across(cfg.orientation) or cfg.orientation, cMin, cMax)
        local wasLit = pip.lit
        pip.lit = lit
        self:ApplyPipArt(pip, lit)
        self:ApplyPipSet(pip, i, lit, wasLit)
        pip.tex:SetShown(not self.pipSet)
    end
    self:SyncGlowPulse()
    self:UpdatePartialPip()
end

--------------------------------------------------------------------------
-- Value updates
--------------------------------------------------------------------------

-- Formats a whole number with thousands separators.
function AR.FormatNumber(n)
    local s = tostring(math.floor((tonumber(n) or 0) + 0.5))
    local sign, digits = s:match("^(%-?)(%d+)$")
    if not digits then return s end
    digits = digits:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
    return sign .. digits
end

-- Shows a new current and maximum value: the pips or the smooth fill, the
-- spark, the colors, the model fill mode and the value text.
function Bar:UpdateValue(cur, max)
    -- The raw values move Reveal before anything else touches them.
    self:FeedReveal(cur, max)
    -- A secret count of points (Soul Fragments in combat) is drawn on the
    -- pips by their status bars; any other secret value as a smooth fill.
    if AR.IsSecret(cur) and not AR.IsSecret(max) and self:UsesSecretPips() then
        self:ShowSecretPips(cur, max)
        return
    end
    if self.showingSecretPips then self:HideSecretPips() end
    if AR.IsSecret(cur) or AR.IsSecret(max) then
        self:ShowSecretValue(cur, max)
        return
    end
    if self.showingSecret then
        self.showingSecret = false
        self.secretBar:Hide()
        self.secretBlendClip:Hide()
        self.secretBar2:Hide()
        for _, sb in ipairs(self.trailBars) do sb:Hide() end
        self.pipMax = nil
    end
    cur = tonumber(cur) or 0
    max = tonumber(max) or 0
    self.currentValue, self.maxValue = cur, max
    local cfg = self.config
    -- A pip group can show one more pip than there is (Pip Studio's
    -- "Preview with the extra point").
    if AR.IsPipGroup(cfg) and not self.isPreview then max = NS:Module("pips").ShownMax(cfg, max) end
    local def = AR.GetResourceDef(cfg.resource)
    local segmented = AR.IsSegmented(cfg)
    local pct = (max > 0) and math.max(0, math.min(1, cur / max)) or 0
    local c1, c2 = AR.BarFillColors(cfg, pct, def)

    if segmented then
        self:StopMove()
        self.fillTexture:Hide()
        self.fillTexture2:Hide()
        -- The fill texture is drawn on the pips themselves.
        self.artFrame:Hide()
        -- A resource with a second round (Maelstrom Weapon): its points
        -- past overflowAt light the same pips again in the overflow look.
        local shownCur, shownMax = cur, max
        self.overflowCount = nil
        if AR.UsesOverflow(cfg) then
            shownMax = AR.OverflowAt(cfg, max)
            shownCur = math.min(cur, shownMax)
            self.overflowCount = math.max(0, cur - shownMax)
        end
        self:UpdatePipFill(shownCur, math.max(shownMax, 0), c1, c2)
        self.spark:Hide()
        self.spark2:Hide()
    else
        for _, pip in ipairs(self.pips) do pip:Hide() end
        for _, g in ipairs(self.boostGlows or {}) do g:Hide() end
        self.pipMax = 0
        if self.partialDriver then self.partialDriver:Hide() end
        if self.pipDriver then self.pipDriver:Hide() end
        self.artFrame:Show()
        self.fillTexture:Show()
        self:MoveFill(pct, c1, c2)
        -- A bar with no maximum yet (at login) has nothing to glide from.
        if max <= 0 then self:StopMove() end
    end
    self:SetBoostBarGlow(self.pipMax == 0 and (AR.BoostGlowOf(cfg)))
    self:SyncGlowPulse()

    if cfg.showText and not AR.IsPipArtBar(cfg) and not self:BadgeCoversValueText() then
        self.text:SetText(AR.FormatNumber(cur) .. " / " .. AR.FormatNumber(max))
        self.text:Show()
    else
        self.text:Hide()
    end
    self:UpdateBadgeText(cur, max, pct)
    self:UpdateBadgeVisibility(pct)
end

--------------------------------------------------------------------------
-- Secret values
-- In combat the game can hand out health and power as secret values: they
-- can be shown but no addon math or comparison may touch them. Such a
-- value goes straight into a status bar, which accepts it, and the text
-- shows it through the game's own formatting. Reveal already runs on the
-- game's own status bar. Pips and the spark need math, so the bar shows a
-- plain smooth fill until the value is readable again; with Blend on, the
-- fill color comes from a color curve the game evaluates on the resource's
-- percent.
--------------------------------------------------------------------------

-- Returns true when v is a secret value.
function AR.IsSecret(v)
    if type(issecretvalue) ~= "function" then return false end
    local ok, secret = pcall(issecretvalue, v)
    return ok and secret == true
end

-- Shows a secret current and maximum value without doing math on them.
function Bar:ShowSecretValue(cur, max)
    local cfg = self.config
    self.currentValue, self.maxValue = 0, 0
    self.fillTexture:Hide()
    self.fillTexture2:Hide()
    for _, pip in ipairs(self.pips) do pip:Hide() end
    for _, g in ipairs(self.boostGlows or {}) do g:Hide() end
    if self.partialDriver then self.partialDriver:Hide() end
    if self.pipDriver then self.pipDriver:Hide() end
    self.artFrame:Show()
    self.pipMax = 0
    local sb, sb2 = self.secretBar, self.secretBar2
    local center = self:LayoutSecretBars()
    local c1, c2 = AR.BarFillColors(cfg, 1, nil)
    if self.liquidOn then self:PaintLiquid(c1, c2) end
    self:SetBoostBarGlow((AR.BoostGlowOf(cfg)))
    self:SyncGlowPulse()
    local along = cfg.fillBlend and not AR.CrossGradient(cfg) and self:LayoutSecretBlend(center, c1, c2)
    if not along then self.secretBlendClip:Hide() end
    for _, bar in ipairs(center and { sb, sb2 } or { sb }) do
        local tex = bar:GetStatusBarTexture()
        if along then
            -- The blend textures draw the fill; the status bar only moves
            -- the edge (and carries the spark), so its own fill is clear.
            if tex then pcall(tex.SetColorTexture, tex, 1, 1, 1, 1) end
            pcall(bar.SetStatusBarColor, bar, 1, 1, 1, 0)
        elseif cfg.fillBlend and tex and AR.CrossGradient(cfg) then
            -- A blend across the bar does not depend on the value, so the
            -- fill texture can carry it even while the value is secret.
            pcall(bar.SetStatusBarColor, bar, 1, 1, 1, 1)
            AR.PaintStretch(tex, Across(cfg.orientation), c1, c2)
        elseif not (cfg.fillBlend and self:ColorFromCurve(bar, tex, c1, c2)) then
            -- The status bar color is the color its fill is drawn in (the
            -- game applies it to the fill texture), so the fill takes the
            -- fill color through it; a white texture keeps it true.
            if tex then pcall(tex.SetColorTexture, tex, 1, 1, 1, 1) end
            pcall(bar.SetStatusBarColor, bar, c1[1] or 1, c1[2] or 1, c1[3] or 1, c1[4] or 1)
        end
        self:GiveStatusBar(bar, cur, max, self:Motion() == "GLIDE")
        bar:Show()
    end
    sb2:SetShown(center)
    -- The spent part: the same amount, gliding, under a fill that jumps.
    local drains = self:Motion() == "DRAIN"
    if drains then
        self:LayoutSecretBars(self.trailBars[1], self.trailBars[2])
        local r, g, b, a = AR.TrailColor(c1)
        for _, bar in ipairs(self.trailBars) do
            pcall(bar.SetStatusBarColor, bar, r, g, b, a)
            self:GiveStatusBar(bar, cur, max, true)
        end
    end
    self.trailBars[1]:SetShown(drains)
    self.trailBars[2]:SetShown(drains and center)
    -- Only now: GiveStatusBar starts the first secret amount from where
    -- the readable fill was.
    self.showingSecret = true
    self:StopMove()
    self:PlaceSecretSpark(self.spark, sb:GetStatusBarTexture(), self:SecretEdge(false))
    if center then
        self:PlaceSecretSpark(self.spark2, sb2:GetStatusBarTexture(), self:SecretEdge(true))
    else
        self.spark2:Hide()
    end
    if AR.IsPipArtBar(cfg) then
        -- A pip art bar has no spark and no value text.
        self.spark:Hide()
        self.spark2:Hide()
        self.text:Hide()
    elseif cfg.showText and not self:BadgeCoversValueText() and pcall(self.text.SetFormattedText, self.text, "%s / %s", cur, max) then
        self.text:Show()
    else
        self.text:Hide()
    end
    self:UpdateBadgeSecretText(cur)
    self:UpdateBadgeSecretVisibility()
end

--------------------------------------------------------------------------
-- Secret points
-- A count of points that is secret in combat (Soul Fragments, Bone Shield) can't be
-- compared, so the pips can't be told apart by addon code. Each pip gets
-- a status bar running from its place minus one to its place, handed the
-- count as it is: the game fills it when the count reaches that pip. A
-- frame that clips to the status bar's fill holds the pip's lit look, so
-- the lit look shows on a full pip only. The pips underneath are drawn
-- empty. A lit flip set keeps its idle loop (Bar:StepPipSet); a pip that
-- fills or empties shows its new look at once, with no fill animation,
-- since nothing can tell which pip changed.
--------------------------------------------------------------------------

-- Returns true when the bar draws its points with the secret-point
-- layers: a bar of points for a resource that is secret in combat.
function Bar:UsesSecretPips()
    local def = AR.GetResourceDef(self.config.resource)
    return def ~= nil and def.secretPips == true and AR.IsSegmented(self.config)
end

-- Pip step fonts (Media/Fonts/NyxPipStep<N>.ttf, built by the project's
-- tools/make_pip_fonts.py). In font N every digit is 1 em wide, and digits
-- N and up are 6 em wide. From 12.2 the game no longer lets addon code
-- hand a secret count to a status bar, but a font string still takes it
-- and the game lays the text out at its own width. Each pip gets a
-- see-through font string in its own place's font showing the count
-- AR.PIP_FONT_REPEAT times in a row, and a clipping frame whose right edge
-- is the text's right edge pulled back by one em per copy: 0 wide while
-- the count is below the pip's place, 5 em per copy once it reaches it.
-- The pip's lit look sits in that frame.
-- The game draws each glyph into a texture page in screen pixels, and a
-- glyph wider than 255 px crashes the client (fatal error
-- "freedPixels >= pixelsNeeded" in GxuFont; 12.2 PTR, December 12, 2026:
-- 288 px at 1 pixel per unit, and 336 px from a 240 unit glyph at UI scale
-- 1.0 on 1080p). So the digits stay small (size 8, 48 units for the widest)
-- and the count is repeated to make the frame wide enough, and the size
-- drops further when a pixel is larger (AR.PipFontSizeFor).
AR.PIP_FONT_PATH = "Interface\\AddOns\\NyxStudio\\Media\\Fonts\\NyxPipStep%d.ttf"
AR.PIP_FONT_SIZE = 8
AR.PIP_FONT_REPEAT = 8
-- Hexadecimal, so 10 to 15 (a to f) stay one digit: Bone Shield goes to 12.
AR.PIP_FONT_FORMAT = string.rep("%x", AR.PIP_FONT_REPEAT)
AR.PIP_FONT_MAX = 12
-- The widest glyph allowed, in screen pixels (the client's limit is 255).
AR.PIP_GLYPH_MAX_PX = 200

-- Returns the font size for a font string, at most AR.PIP_FONT_SIZE and
-- small enough that its widest digit (6 em) stays within
-- AR.PIP_GLYPH_MAX_PX screen pixels at the region's scale.
function AR.PipFontSizeFor(region)
    local px = 1
    local okS, eff = pcall(region.GetEffectiveScale, region)
    local _, h = 0, 768
    if GetPhysicalScreenSize then _, h = GetPhysicalScreenSize() end
    if okS and type(eff) == "number" and eff > 0 and type(h) == "number" and h > 0 then
        px = eff * h / 768
    end
    local size = math.floor(AR.PIP_GLYPH_MAX_PX / (6 * px))
    return math.max(1, math.min(AR.PIP_FONT_SIZE, size))
end

-- The game opens a font file a moment after a font string first asks for
-- it: that SetFont returns false and the text measures 0 wide until the
-- font is in (12.2 PTR, December 12, 2026). So every step font is asked
-- for once while the add-on loads, on font strings that keep it, and the
-- check below only measures; it never sets the font again.
-- The game also lays text out by each glyph's drawn width, so the fonts
-- draw a bar across every digit.
do
    local holder = CreateFrame("Frame", nil, UIParent)
    holder:SetSize(1, 1)
    holder:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -100, 100)
    holder:SetAlpha(0)
    AR.pipFontPreload = {}
    for n = 1, AR.PIP_FONT_MAX do
        local t = holder:CreateFontString(nil, "OVERLAY")
        t:SetPoint("LEFT", holder, "LEFT", 0, 0)
        pcall(t.SetFont, t, AR.PIP_FONT_PATH:format(n), AR.PipFontSizeFor(t), "")
        pcall(t.SetText, t, ("%x"):format(n))
        AR.pipFontPreload[n] = t
    end
end

-- Whether the step fonts are in and measure as built: the readable "1" in
-- step font 1 is 6 em wide. Only a pass is kept, so a font still loading
-- is measured again later.
local pipFontsWork = false
function AR.PipFontsWork()
    if pipFontsWork then return true end
    local t = AR.pipFontPreload and AR.pipFontPreload[1]
    if not t then return false end
    local okF, _, size = pcall(t.GetFont, t)
    size = (okF and tonumber(size)) or AR.PIP_FONT_SIZE
    local ok, w = pcall(t.GetStringWidth, t)
    pipFontsWork = ok and type(w) == "number" and not AR.IsSecret(w) and w > size * 3
    return pipFontsWork
end

-- Builds the pip's font layer on first use: the see-through text and the
-- clipping frame that follows it (see AR.PIP_FONT_PATH).
function Bar:SecretPipFontLayer(pip, layer)
    if layer.fontClip then return end
    local text = pip:CreateFontString(nil, "BACKGROUND")
    pcall(text.SetTextColor, text, 1, 1, 1, 0)
    if text.SetWordWrap then text:SetWordWrap(false) end
    text:SetPoint("LEFT", pip, "LEFT", 0, 0)
    local clip = CreateFrame("Frame", nil, pip)
    clip:SetFrameLevel((pip:GetFrameLevel() or 1) + 2)
    clip:SetPoint("TOPLEFT", pip, "TOPLEFT", 0, 0)
    clip:SetPoint("BOTTOMLEFT", pip, "BOTTOMLEFT", 0, 0)
    if clip.SetClipsChildren then clip:SetClipsChildren(true) end
    layer.fontText, layer.fontClip = text, clip
end

-- Sets the pip's font for its place at a size safe for its scale, and
-- pulls the clip's right edge back by one em per copy of the count.
function Bar:SetSecretPipFont(layer, place)
    local size = AR.PipFontSizeFor(layer.fontText)
    if layer.fontPlace == place and layer.fontSize == size then return end
    pcall(layer.fontText.SetFont, layer.fontText, AR.PIP_FONT_PATH:format(place), size, "")
    layer.fontClip:SetPoint("RIGHT", layer.fontText, "RIGHT", -size * AR.PIP_FONT_REPEAT, 0)
    layer.fontPlace, layer.fontSize = place, size
end

-- Returns the pip's secret-point layer, building it on first use: a
-- status bar over the pip whose own fill is invisible, a frame clipped to
-- that fill and the lit-look texture inside it. Where the game refuses
-- the status bar (12.2), Bar:ShowSecretPips moves the lit look into the
-- font layer instead.
-- over: the layer for the second round (overcharge), above the first. Its
-- picture is two textures, like an overcharged pip's (Bar:ShowFlipFrame).
function Bar:SecretPipLayer(pip, over)
    local key = over and "secretOver" or "secretLayer"
    local layer = pip[key]
    if layer then return layer end
    local level = (pip:GetFrameLevel() or 1) + (over and 4 or 2)
    local sb = CreateFrame("StatusBar", nil, pip)
    sb:SetAllPoints(pip)
    sb:SetFrameLevel(level)
    sb:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    pcall(sb.SetStatusBarColor, sb, 1, 1, 1, 0)
    pcall(sb.SetOrientation, sb, "HORIZONTAL")
    local fill = sb:GetStatusBarTexture()
    local clip = CreateFrame("Frame", nil, sb)
    clip:SetPoint("TOPLEFT", sb, "TOPLEFT", 0, 0)
    clip:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", 0, 0)
    if clip.SetClipsChildren then clip:SetClipsChildren(true) end
    local lit = clip:CreateTexture(nil, "ARTWORK")
    layer = { bar = sb, clip = clip, lit = lit }
    if over then
        layer.lit2 = clip:CreateTexture(nil, "ARTWORK", nil, 1)
        layer.lit2:SetBlendMode("ADD")
        layer.lit2:SetAllPoints(lit)
    end
    pip[key] = layer
    return layer
end

-- Draws the overcharged look on the pip's second-round layer: the set's
-- overcharge slices, or its full picture greyed and tinted in the
-- overcharge color with a copy added as light.
function Bar:DrawSecretOver(pip)
    local layer = pip.secretOver
    local a, b = layer.lit, layer.lit2
    local set = self.pipSet and (pip.pipSetEntry or self.pipSet)
    local c = AR.OverchargeColor(self.config)
    a:ClearAllPoints()
    layer.flipSheet, layer.slice = nil, nil
    b:Hide()
    if set and (set.still or set.flip) then
        a:SetSize(pip.setW or pip:GetWidth(), pip.setH or pip:GetHeight())
        a:SetPoint("CENTER", pip, "CENTER", 0, 0)
        if set.still then
            AR.ShowStillArt(a, set.litArt)
            pcall(a.SetDesaturated, a, true)
            a:SetVertexColor(c[1], c[2], c[3])
        else
            local sheet = set.flipOvercharge or AR.FlipSheets(set, false)
            layer.flipSheet, layer.slice = sheet, set.flipOvercharge ~= nil
            for _, t in ipairs({ a, b }) do pcall(t.SetTexture, t, AR.PipSheetPath(sheet)) end
            pcall(a.SetDesaturated, a, not layer.slice)
            pcall(b.SetDesaturated, b, not layer.slice)
            if layer.slice then a:SetVertexColor(1, 1, 1) else a:SetVertexColor(c[1], c[2], c[3]) end
            b:SetVertexColor(c[1], c[2], c[3])
            b:SetAlpha(layer.slice and 1 or AR.OVERCHARGE_TINT_ADD)
            b:Show()
            self:ShowSecretOverFrame(layer, PipAnimates(self) and LoopFrameOf(self, pip) or nil)
        end
    else
        a:SetAllPoints(pip)
        pcall(a.SetTexCoord, a, 0, 1, 0, 1)
        pcall(a.SetColorTexture, a, c[1], c[2], c[3], 1)
    end
    a:Show()
end

-- Shows idle frame f (nil: the full picture) on a second-round layer.
function Bar:ShowSecretOverFrame(layer, f)
    if layer.slice then
        local k = f and (AR.FlipIdleCell(f) - AR.FLIP_IDLE_FIRST)
        layer.lit:SetTexCoord(AR.PipFrameCoords(k and (AR.OVERCHARGE_A_IDLE + k) or AR.OVERCHARGE_A_FULL))
        layer.lit2:SetTexCoord(AR.PipFrameCoords(k and (AR.OVERCHARGE_B_IDLE + k) or AR.OVERCHARGE_B_FULL))
    else
        local cell = f and AR.FlipIdleCell(f) or AR.FLIP_LIT_CELL
        layer.lit:SetTexCoord(AR.PipFrameCoords(cell))
        layer.lit2:SetTexCoord(AR.PipFrameCoords(cell))
    end
end

-- Hands one layer the count: its picture shows once the count is place.
function Bar:FeedSecretLayer(pip, layer, place, cur, useFont)
    if useFont and place <= AR.PIP_FONT_MAX then
        self:SecretPipFontLayer(pip, layer)
        self:SetSecretPipFont(layer, place)
        -- One argument per copy (AR.PIP_FONT_REPEAT, 8).
        pcall(layer.fontText.SetFormattedText, layer.fontText, AR.PIP_FONT_FORMAT,
            cur, cur, cur, cur, cur, cur, cur, cur)
        -- Level with the status bar's clip, above the empty pip art.
        layer.fontClip:SetFrameLevel(layer.clip:GetFrameLevel())
        layer.lit:SetParent(layer.fontClip)
        if layer.lit2 then layer.lit2:SetParent(layer.fontClip) end
        layer.bar:Hide()
        layer.fontClip:Show()
    else
        pcall(layer.bar.SetMinMaxValues, layer.bar, place - 1, place)
        pcall(layer.bar.SetValue, layer.bar, cur)
        layer.lit:SetParent(layer.clip)
        if layer.lit2 then layer.lit2:SetParent(layer.clip) end
        if layer.fontClip then layer.fontClip:Hide() end
        layer.bar:Show()
    end
end

local function HideSecretLayer(layer)
    if not layer then return end
    layer.bar:Hide()
    if layer.fontClip then layer.fontClip:Hide() end
end

-- Draws the pip's lit look on its secret-point layer's texture: the set's
-- full picture or idle loop, or the lit color.
function Bar:DrawSecretLit(pip, c1, c2)
    local layer = pip.secretLayer
    local tex = layer.lit
    local set = self.pipSet and (pip.pipSetEntry or self.pipSet)
    local pipArt = self.config.pipArt
    tex:ClearAllPoints()
    layer.flipSheet = nil
    if set and (set.still or set.flip) then
        tex:SetSize(pip.setW or pip:GetWidth(), pip.setH or pip:GetHeight())
        tex:SetPoint("CENTER", pip, "CENTER", 0, 0)
        if set.still then
            AR.ShowStillArt(tex, set.litArt)
            AR.ColorStillPip(tex, set, pipArt, true)
        else
            local fillSheet = AR.FlipSheets(set, false)
            pcall(tex.SetTexture, tex, AR.PipSheetPath(fillSheet))
            AR.ApplyPipColor(tex, pipArt, true)
            pcall(tex.SetDesaturated, tex, false)
            layer.flipSheet = fillSheet
            tex:SetTexCoord(AR.PipFrameCoords(PipAnimates(self) and AR.FlipIdleCell(LoopFrameOf(self, pip)) or AR.FLIP_LIT_CELL))
        end
    else
        tex:SetAllPoints(pip)
        pcall(tex.SetTexCoord, tex, 0, 1, 0, 1)
        pcall(tex.SetColorTexture, tex, 1, 1, 1, 1)
        local cfg = self.config
        AR.PaintStretch(tex, cfg.orientation, c1, c2)
    end
    tex:Show()
end

-- Shows a secret count on the pips: every pip drawn empty, and each
-- pip's status bar handed the count.
function Bar:ShowSecretPips(cur, max)
    local cfg = self.config
    if self.showingSecret then
        self.showingSecret = false
        self.secretBar:Hide()
        self.secretBlendClip:Hide()
        self.secretBar2:Hide()
        for _, sb in ipairs(self.trailBars) do sb:Hide() end
        self.pipMax = nil
    end
    max = tonumber(max) or 0
    if AR.IsPipGroup(cfg) and not self.isPreview then max = NS:Module("pips").ShownMax(cfg, max) end
    local def = AR.GetResourceDef(cfg.resource)
    local c1, c2 = AR.BarFillColors(cfg, 1, def)
    self.currentValue, self.maxValue = 0, max
    self.fillTexture:Hide()
    self.fillTexture2:Hide()
    self.artFrame:Hide()
    self.spark:Hide()
    self.spark2:Hide()
    self.overflowCount = nil
    -- Two rounds on the same pips: half the pips, each with a second layer.
    local half = AR.UsesOverflow(cfg) and AR.OverflowAt(cfg, max) or nil
    self:UpdatePipFill(0, math.max(half or max, 0), c1, c2)
    local total = self.pipMax or 0
    -- Which pips are lit isn't known, so every big cooldown glow is even.
    for i, g in ipairs(self.boostGlows or {}) do
        if i <= total and g:IsShown() then self:SetGlowAlpha(g, AR.BOOST_GLOW_SECRET) end
    end
    -- Status bars where the game still takes the count; the step fonts
    -- where it refuses (12.2).
    local useFont = AR.SecretCountRefused and AR.SecretCountRefused(cur) and AR.PipFontsWork()
    for i, pip in ipairs(self.pips) do
        if i <= total and pip:IsShown() then
            local layer = self:SecretPipLayer(pip)
            local place = (self.pipOrder and self.pipOrder[i]) or i
            self:FeedSecretLayer(pip, layer, place, cur, useFont)
            self:DrawSecretLit(pip, c1, c2)
            if half and place + half <= max then
                self:FeedSecretLayer(pip, self:SecretPipLayer(pip, true), place + half, cur, useFont)
                self:DrawSecretOver(pip)
            else
                HideSecretLayer(pip.secretOver)
            end
        else
            HideSecretLayer(pip.secretLayer)
            HideSecretLayer(pip.secretOver)
        end
    end
    self.showingSecretPips = true
    self.text:Hide()
    self:UpdateBadgeSecretText(cur)
    self:UpdateBadgeSecretVisibility()
end

-- Takes the secret-point layers away (the count is readable again).
function Bar:HideSecretPips()
    self.showingSecretPips = false
    for _, pip in ipairs(self.pips) do
        HideSecretLayer(pip.secretLayer)
        HideSecretLayer(pip.secretOver)
    end
end

-- Lays out the secret-value status bars for the bar's orientation and
-- growth. For center growth there are two half bars mirrored from the
-- middle, like Reveal's: secretBar grows toward the right (or top),
-- secretBar2 toward the left (or bottom). Each takes the whole value, so
-- each half fills by the same share. Returns true for center growth.
function Bar:LayoutSecretBars(first, second)
    local cfg, frame = self.config, self.frame
    local sb, sb2 = first or self.secretBar, second or self.secretBar2
    local vertical = cfg.orientation == "VERTICAL"
    for _, bar in ipairs({ sb, sb2 }) do
        bar:ClearAllPoints()
        pcall(bar.SetOrientation, bar, vertical and "VERTICAL" or "HORIZONTAL")
    end
    if cfg.growth == "CENTER" then
        if vertical then
            sb:SetPoint("BOTTOMLEFT", frame, "LEFT", 0, 0)
            sb:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
            sb2:SetPoint("TOPLEFT", frame, "LEFT", 0, 0)
            sb2:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
        else
            sb:SetPoint("TOPLEFT", frame, "TOP", 0, 0)
            sb:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
            sb2:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
            sb2:SetPoint("BOTTOMRIGHT", frame, "BOTTOM", 0, 0)
        end
        pcall(sb.SetReverseFill, sb, false)
        pcall(sb2.SetReverseFill, sb2, true)
        return true
    end
    sb:SetAllPoints(frame)
    pcall(sb.SetReverseFill, sb, cfg.growth == "REVERSE")
    return false
end

-- Returns the edge of a secret fill that moves: for the second half of a
-- center fill (second true) the left or bottom edge, otherwise the edge
-- the growth leads with.
function Bar:SecretEdge(second)
    local cfg = self.config
    local vertical = cfg.orientation == "VERTICAL"
    local back = second or cfg.growth == "REVERSE"
    if vertical then return back and "BOTTOM" or "TOP" end
    return back and "LEFT" or "RIGHT"
end

-- Spark points where each show mode's spark is seen (1) or not (0), as
-- shares of a full bar (times AR.percentScale). Read as steps: from each
-- point on, its value holds.
local SPARK_STEPS = {
    HIDE_EMPTY = { { 0, 0 }, { 0.001, 1 } },
    FULL_ONLY = { { 0, 0 }, { 0.98, 1 } },
    EMPTY_ONLY = { { 0, 1 }, { 0.0201, 0 } },
}

-- Puts spark on edge (the moving edge) of a secret status bar's fill
-- texture tex, which the game moves, so no math runs on the value. Always shows it;
-- Never hides it. The other modes need to know how full the bar is: the
-- game works that out with a step curve on the resource's percent and
-- the result becomes the spark's opacity. Where the game refuses that
-- (12.2), a window the game moves shows or hides it (Bar:WindowSpark).
function Bar:PlaceSecretSpark(spark, tex, edge)
    local cfg = self.config
    self:SizeSparks()
    self:FreeSpark(spark)
    spark:ClearAllPoints()
    spark:SetAlpha(1)
    local mode = cfg.sparkShowMode or "ALWAYS"
    if not cfg.sparkEnabled or mode == "NEVER" or not tex then
        spark:Hide()
        return
    end
    spark:SetPoint("CENTER", tex, edge, 0, 0)
    spark:Show()
    if SPARK_STEPS[mode] and not self:SparkAlphaFromCurve(mode, spark) then
        self:WindowSpark(spark, tex, edge, mode)
    end
end

-- Takes a spark out of its window (Bar:WindowSpark).
function Bar:FreeSpark(spark)
    if not spark.windowed then return end
    spark.windowed = nil
    spark:SetParent(self.sparkFrame)
    spark.window:Hide()
end

-- Shows or hides a secret bar's spark by where the fill's edge is, with
-- no value read: the spark sits in a clipping frame (its window) that
-- only has room for it when it should be seen.
--   Hide when empty: the spark rides the edge, and the window starts half
--     a spark past the bar's start, so an edge at the start is outside it.
--   Only when full: the spark waits at the bar's end, and the window runs
--     from there to the fill's edge.
--   Only when empty: the spark waits at the bar's start, and the window
--     runs from the fill's edge to there.
-- edge is the side of tex that moves (Bar:SecretEdge).
function Bar:WindowSpark(spark, tex, edge, mode)
    local cfg, frame = self.config, self.frame
    local win = spark.window
    if not win then
        win = CreateFrame("Frame", nil, self.sparkFrame)
        win:SetClipsChildren(true)
        spark.window = win
    end
    win:SetFrameLevel(self.sparkFrame:GetFrameLevel())
    local vertical = cfg.orientation == "VERTICAL"
    local back = edge == "LEFT" or edge == "BOTTOM"
    local half = AR.SPARK_THICKNESS / 2
    -- The bar's start and end for this edge: a center fill starts in the middle.
    local start = cfg.growth == "CENTER" and "CENTER" or (vertical and (back and "TOP" or "BOTTOM") or (back and "RIGHT" or "LEFT"))
    local near, far -- { relative to, its point, how far along the growth }
    if mode == "FULL_ONLY" then
        near, far = { frame, edge, -half }, { tex, edge, half }
    elseif mode == "EMPTY_ONLY" then
        near, far = { tex, edge, -half }, { frame, start, half }
    else
        near, far = { frame, start, half }, { frame, edge, half }
    end
    local low, high = vertical and "BOTTOM" or "LEFT", vertical and "TOP" or "RIGHT"
    local dir = back and -1 or 1
    win:ClearAllPoints()
    for side, at in pairs({ [back and high or low] = near, [back and low or high] = far }) do
        local d = at[3] * dir
        win:SetPoint(side, at[1], at[2], vertical and 0 or d, vertical and d or 0)
    end
    -- Room across the bar for a Large spark.
    if vertical then win:SetWidth(frame:GetWidth() * 2) else win:SetHeight(frame:GetHeight() * 2) end
    spark:SetParent(win)
    spark.windowed = true
    if mode == "FULL_ONLY" or mode == "EMPTY_ONLY" then
        spark:ClearAllPoints()
        spark:SetPoint("CENTER", frame, mode == "FULL_ONLY" and edge or start, 0, 0)
    end
    win:Show()
    spark:Show()
end

-- Sets the spark's opacity from a step curve the game evaluates on the
-- resource's percent (possibly secret) inside its own percent function,
-- since a curve refuses a secret value from addon code. Returns false
-- when the game lacks what it needs, does not return a number, or
-- refuses the result as an opacity (12.2; it is not asked again then).
function Bar:SparkAlphaFromCurve(mode, spark)
    spark = spark or self.spark
    if AR.sparkAlphaRefused then return false end
    if not (C_CurveUtil and C_CurveUtil.CreateCurve) then return false end
    -- Learns the percent scale while the percent is readable.
    if AR.ResourcePercent(self.config.resource) == nil then return false end
    local usable = false
    local ok, err = pcall(function()
        local key = mode .. ":" .. AR.percentScale
        if self.sparkCurveKey ~= key then
            local curve = C_CurveUtil.CreateCurve()
            if Enum and Enum.LuaCurveType and Enum.LuaCurveType.Step and curve.SetType then
                curve:SetType(Enum.LuaCurveType.Step)
            end
            for _, p in ipairs(SPARK_STEPS[mode]) do curve:AddPoint(p[1] * AR.percentScale, p[2]) end
            self.sparkCurve, self.sparkCurveKey = curve, key
        end
        local alpha = AR.ResourcePercent(self.config.resource, self.sparkCurve)
        if type(alpha) ~= "number" then return end
        spark:SetAlpha(alpha)
        usable = true
    end)
    if not ok then
        AR.sparkAlphaRefused = true
        AR.lastError = "The spark's opacity was refused: " .. tostring(err)
    end
    return ok and usable
end

-- The scale the game's percent functions use: 1 (0 to 1) unless a
-- readable result above 1 shows they count 0 to 100.
AR.percentScale = 1

-- Returns the resource's percent from the game (possibly secret), or nil
-- when the game has no percent function for it.
function AR.ResourcePercent(resource, curve)
    local def = AR.GetResourceDef(resource)
    if not def then return nil end
    local ok, pct
    if resource == "HEALTH" then
        if type(UnitHealthPercent) ~= "function" then return nil end
        -- UnitHealthPercent(unit, usePredicted, curve)
        ok, pct = pcall(UnitHealthPercent, "player", true, curve)
    elseif def.powerType ~= nil or resource == "POWER" then
        if type(UnitPowerPercent) ~= "function" then return nil end
        -- UnitPowerPercent(unit, powerType, unmodified, curve); no power
        -- type means the primary power.
        ok, pct = pcall(UnitPowerPercent, "player", def.powerType, false, curve)
    else
        return nil
    end
    if not ok or pct == nil then return nil end
    -- A readable percent (no curve) shows which scale the game uses.
    if curve == nil and not AR.IsSecret(pct) and type(pct) == "number" and pct > 1.0001 then
        AR.percentScale = 100
    end
    return pct
end

-- Lays out the blend along the bar for a secret value (see
-- bar.secretBlendClip): the textures cover the whole bar with the blend
-- colors a plain fill would show there, and the clipping frame runs from
-- the bar's fixed growth edge (or, from the center, between the two
-- halves' edges) to the secret fill's moving edge. Returns false when the
-- fill textures are not there or an anchor call fails.
function Bar:LayoutSecretBlend(center, c1, c2)
    local cfg, frame = self.config, self.frame
    local clip, t1, t2 = self.secretBlendClip, self.secretBlend[1], self.secretBlend[2]
    local texA = self.secretBar:GetStatusBarTexture()
    local texB = self.secretBar2 and self.secretBar2:GetStatusBarTexture()
    if not texA or (center and not texB) then return false end
    local vertical = cfg.orientation == "VERTICAL"
    local growth = cfg.growth
    local ok = pcall(function()
        clip:SetFrameLevel(self.secretBar:GetFrameLevel())
        clip:ClearAllPoints()
        t1:ClearAllPoints()
        t2:ClearAllPoints()
        if center then
            -- t1 is the half after the middle (right or top), t2 the half
            -- before it, each blending outward from the middle.
            if vertical then
                t1:SetPoint("BOTTOMLEFT", frame, "LEFT", 0, 0)
                t1:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
                t2:SetPoint("TOPLEFT", frame, "LEFT", 0, 0)
                t2:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
                clip:SetPoint("TOPLEFT", texA, "TOPLEFT", 0, 0)
                clip:SetPoint("BOTTOMRIGHT", texB, "BOTTOMRIGHT", 0, 0)
            else
                t1:SetPoint("TOPLEFT", frame, "TOP", 0, 0)
                t1:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
                t2:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
                t2:SetPoint("BOTTOMRIGHT", frame, "BOTTOM", 0, 0)
                clip:SetPoint("TOPLEFT", texB, "TOPLEFT", 0, 0)
                clip:SetPoint("BOTTOMRIGHT", texA, "BOTTOMRIGHT", 0, 0)
            end
            AR.PaintStretch(t1, cfg.orientation, AR.StretchColors(c1, c2, growth, 0.5, 1))
            AR.PaintStretch(t2, cfg.orientation, AR.StretchColors(c1, c2, growth, 0, 0.5))
            t2:Show()
        else
            t1:SetAllPoints(frame)
            AR.PaintStretch(t1, cfg.orientation, AR.StretchColors(c1, c2, growth, 0, 1))
            t2:Hide()
            local reverse = growth == "REVERSE"
            if vertical and not reverse then
                clip:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
                clip:SetPoint("TOPRIGHT", texA, "TOPRIGHT", 0, 0)
            elseif vertical then
                clip:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
                clip:SetPoint("BOTTOMRIGHT", texA, "BOTTOMRIGHT", 0, 0)
            elseif reverse then
                clip:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
                clip:SetPoint("BOTTOMLEFT", texA, "BOTTOMLEFT", 0, 0)
            else
                clip:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
                clip:SetPoint("BOTTOMRIGHT", texA, "BOTTOMRIGHT", 0, 0)
            end
        end
        t1:Show()
        clip:Show()
    end)
    if not ok then clip:Hide() end
    return ok
end

-- Colors a secret-mode status bar from a curve running from the fill
-- color (empty) to the fill to color (full). The game evaluates it on
-- the resource's percent inside its own percent function (the curve is
-- passed as its last argument), because a curve refuses a secret value
-- from addon code. Returns false, quietly, when the game lacks what it
-- needs or does not return a color.
function Bar:ColorFromCurve(sb, tex, c1, c2)
    if not (C_CurveUtil and C_CurveUtil.CreateColorCurve and type(CreateColor) == "function") then return false end
    -- Learns the percent scale while the percent is readable.
    if AR.ResourcePercent(self.config.resource) == nil then return false end
    local usable = false
    local ok, err = pcall(function()
        local key = table.concat({ c1[1], c1[2], c1[3], c1[4] or 1, c2[1], c2[2], c2[3], c2[4] or 1, AR.percentScale }, ",")
        if self.curveKey ~= key then
            local curve = C_CurveUtil.CreateColorCurve()
            if Enum and Enum.LuaCurveType and curve.SetType then curve:SetType(Enum.LuaCurveType.Linear) end
            curve:AddPoint(0, CreateColor(c1[1], c1[2], c1[3], c1[4] or 1))
            curve:AddPoint(AR.percentScale, CreateColor(c2[1], c2[2], c2[3], c2[4] or 1))
            self.curve, self.curveKey = curve, key
        end
        local color = AR.ResourcePercent(self.config.resource, self.curve)
        if type(color) ~= "table" or type(color.GetRGBA) ~= "function" then return end
        if tex then tex:SetColorTexture(1, 1, 1, 1) end
        sb:SetStatusBarColor(color:GetRGBA())
        usable = true
    end)
    if not ok then AR.ReportError("color the fill from the blend", err) end
    return ok and usable
end

--------------------------------------------------------------------------
-- State report
-- Two chat lines describing a bar, for /studio rbdebug.
--------------------------------------------------------------------------

-- Returns "yes" or "no".
local function YesNo(v) return v and "yes" or "no" end

-- Returns a frame's size as "WxH", rounded ("?" when it cannot be read).
local function SizeText(f)
    local ok, w, h = pcall(function() return f:GetWidth(), f:GetHeight() end)
    if not ok or AR.IsSecret(w) or AR.IsSecret(h) then return "?" end
    return string.format("%dx%d", math.floor((tonumber(w) or 0) + 0.5), math.floor((tonumber(h) or 0) + 0.5))
end

-- Returns two lines describing the bar: its name, whether it shows, the
-- value mode (secret or plain), growth and fill mode; then its model, the
-- model's actor, the scene (shown, size, frame level against the fill's),
-- the clipping container's size and the last error.
function Bar:DebugLines()
    local cfg = self.config
    local line1 = string.format("Bar %s \"%s\": shown %s (on screen %s), values %s, %s %s, model fill %s.",
        tostring(self.id), tostring(cfg.name), YesNo(self.frame:IsShown()), YesNo(self.frame:IsVisible()),
        self.showingSecret and "secret" or "plain", tostring(cfg.orientation), tostring(cfg.growth),
        (cfg.model and cfg.model.fillMode == "REVEAL") and ("Reveal (" .. AR.RevealStyle():lower() .. ")") or "Static")
    local m = cfg.model or {}
    local actor = self.actor
    local file = "none"
    if actor and actor.GetModelFileID then
        local ok, fid = pcall(actor.GetModelFileID, actor)
        if ok then file = tostring(fid) end
    end
    local scene = self.modelScene
    local fillLevel = self.showingSecret and (self.secretBar:GetFrameLevel() or 0) or (self.frame:GetFrameLevel() or 0)
    local line2 = string.format("Model %s %s: model set %s (model file %s), scene shown %s (on screen %s) %s level %d, fill level %d, clip %s. Last error: %s.",
        tostring(m.kind), tostring(m.id), YesNo(actor), file, YesNo(scene:IsShown()), YesNo(scene:IsVisible()),
        SizeText(scene), scene:GetFrameLevel() or 0, fillLevel, SizeText(self.modelClip),
        tostring(self.modelError or AR.lastError or "none"))
    local alphaOk, sceneAlpha = pcall(function() return scene:GetEffectiveAlpha() end)
    local actorShown, actorAlpha = "?", "?"
    if actor then
        local ok1, s1 = pcall(actor.IsShown, actor)
        local ok2, a2 = pcall(actor.GetAlpha, actor)
        if ok1 then actorShown = YesNo(s1) end
        if ok2 and type(a2) == "number" then actorAlpha = string.format("%.2f", a2) end
    end
    local since = self.modelReloadedAt and type(GetTime) == "function" and string.format("%.0fs ago", GetTime() - self.modelReloadedAt) or "never"
    local line3 = string.format("Model draw: actor shown %s, actor alpha %s, scene alpha %s, model list %s, reloads %d (last %s), second applies %d.",
        actorShown, actorAlpha, (alphaOk and type(sceneAlpha) == "number") and string.format("%.2f", sceneAlpha) or "?",
        type(NyxStudioIndex_Models) == "string" and "loaded" or "not loaded", self.modelReloads or 0, since, self.appliedAgain or 0)
    local lines = { line1, line2, line3 }
    if self.modelRevealing or self.artRevealing then
        local parts = {}
        for i, cover in ipairs(self.modelCovers) do
            parts[#parts + 1] = string.format("cover %d %s %s", i, YesNo(cover:IsShown()), SizeText(cover))
        end
        for i, sb in ipairs(self.revealBars) do
            local tex = sb:GetStatusBarTexture()
            parts[#parts + 1] = string.format("status bar %d %s %s, its fill %s", i, YesNo(sb:IsShown()), SizeText(sb), tex and SizeText(tex) or "none")
        end
        lines[#lines + 1] = "Reveal: " .. table.concat(parts, ", ") .. string.format(", cover level %d.", self.coverFrame:GetFrameLevel() or 0)
    end
    return lines
end

-- Developer check for /studio rbtest: hides one Reveal piece on every bar
-- until the next apply, to see which one stops the model from drawing.
-- what: "covers" or "bars". Returns how many bars were changed.
-- Loads every bar's model again now (/studio rbtest reload). Returns how
-- many bars have a model.
function AR.ReloadAllModels()
    local n = 0
    for _, bar in pairs(AR.BarManager and AR.BarManager.bars or {}) do
        if bar.modelKey then
            bar:ReloadModel()
            n = n + 1
        end
    end
    return n
end

function AR.HideRevealPieces(what)
    local n = 0
    for _, bar in pairs(AR.BarManager and AR.BarManager.bars or {}) do
        if bar.revealing then
            if what == "covers" then
                for _, cover in ipairs(bar.modelCovers) do cover:Hide() end
            elseif what == "bars" then
                for _, sb in ipairs(bar.revealBars) do sb:Hide() end
            end
            n = n + 1
        end
    end
    return n
end

--------------------------------------------------------------------------
-- Test values
-- Shows the bar's look without the real resource (a Soul Shard bar on a
-- Shaman): the value rises and falls in a slow wave.
--------------------------------------------------------------------------

-- Returns the maximum the test wave uses for this bar.
function Bar:TestMax()
    local max = AR.IsSegmented(self.config) and 5 or 100
    local def = AR.GetResourceDef(self.config.resource)
    if def and def.GetMax then
        local ok, realMax = pcall(def.GetMax, "player")
        if ok and type(realMax) == "number" and realMax > 0 then max = realMax end
    end
    return max
end

-- Turns the test wave on or off. Off restores the real value.
function Bar:SetTestMode(enabled)
    self.testMode = enabled and true or false
    if self.testMode then
        self.testT = 0
        local max = self:TestMax()
        self:UpdateValue(math.floor(max * 0.6 + 0.5), max)
        self.testWait = 0
        self.frame:SetScript("OnUpdate", function(_, elapsed)
            self.testT = self.testT + (elapsed or 0)
            -- Redrawn about 20 times a second.
            self.testWait = self.testWait + (elapsed or 0)
            if self.testWait < 0.05 then return end
            self.testWait = 0
            local m = self:TestMax()
            local pct = (math.sin(self.testT * 0.8) + 1) / 2
            self:UpdateValue(math.floor(pct * m + 0.5), m)
        end)
    else
        self.frame:SetScript("OnUpdate", nil)
        self:UpdateValue(self.currentValue, self.maxValue)
    end
end

--------------------------------------------------------------------------
-- Pip art bars in Move mode: resize and per-pip moving
-- A pip art bar in Move mode gets eight handles: one on each corner and
-- one on the middle of each edge. Dragging one resizes the whole group of
-- pips (the bar's width and height) while the opposite corner or edge
-- stays put; with Lock the ratio on (the Move mode panel) the bar
-- keeps its shape. With Move individual pips on, each pip gets its own
-- plate instead: dragging it moves that pip (pipArt.layout), and its
-- corner handle sizes it. Everything is saved when the drag ends.
--------------------------------------------------------------------------

-- The handles: which way each one grows the bar (x, y: -1, 0 or 1), the
-- point that stays put, and its cursor. The game's two diagonal size
-- cursors are used for every handle (not confirmed in game that the
-- client has them).
AR.RESIZE_CURSORS = {
    DOWN = "Interface\\CURSOR\\UI-Cursor-SizeLeft",
    UP = "Interface\\CURSOR\\UI-Cursor-SizeRight",
}
AR.RESIZE_HANDLES = {
    TOPLEFT = { x = -1, y = 1, fixed = "BOTTOMRIGHT", cursor = "DOWN" },
    TOPRIGHT = { x = 1, y = 1, fixed = "BOTTOMLEFT", cursor = "UP" },
    BOTTOMLEFT = { x = -1, y = -1, fixed = "TOPRIGHT", cursor = "UP" },
    BOTTOMRIGHT = { x = 1, y = -1, fixed = "TOPLEFT", cursor = "DOWN" },
    LEFT = { x = -1, y = 0, fixed = "RIGHT", cursor = "DOWN" },
    RIGHT = { x = 1, y = 0, fixed = "LEFT", cursor = "DOWN" },
    TOP = { x = 0, y = 1, fixed = "BOTTOM", cursor = "UP" },
    BOTTOM = { x = 0, y = -1, fixed = "TOP", cursor = "UP" },
}
AR.RESIZE_HANDLE_SIZE = 10
AR.BAR_SIZE_MIN, AR.BAR_SIZE_MAX = 8, 1200

-- Returns the Move mode options: { keepAspect, eachPip }.
function AR.MoveOptions()
    local db = AR.db
    if type(db) ~= "table" then return { keepAspect = true, eachPip = false } end
    if type(db.moveOptions) ~= "table" then db.moveOptions = {} end
    local o = db.moveOptions
    if o.keepAspect == nil then o.keepAspect = true end
    o.eachPip = o.eachPip == true
    return o
end

-- Returns the new width and height for a drag of handle key by dx, dy
-- pixels from a bar w0 by h0. keep keeps the shape. Both stay within
-- AR.BAR_SIZE_MIN and AR.BAR_SIZE_MAX.
function AR.ResizeSize(key, w0, h0, dx, dy, keep)
    local hd = AR.RESIZE_HANDLES[key]
    if not hd or w0 <= 0 or h0 <= 0 then return w0, h0 end
    local lo, hi = AR.BAR_SIZE_MIN, AR.BAR_SIZE_MAX
    local w, h = w0 + hd.x * dx, h0 + hd.y * dy
    if keep then
        local s
        if hd.x ~= 0 and hd.y ~= 0 then
            s = math.max(w / w0, h / h0)
        elseif hd.x ~= 0 then
            s = w / w0
        else
            s = h / h0
        end
        s = math.max(math.max(lo / w0, lo / h0), math.min(math.min(hi / w0, hi / h0), s))
        return w0 * s, h0 * s
    end
    return math.max(lo, math.min(hi, w)), math.max(lo, math.min(hi, h))
end

-- Returns the cursor in the frame's own units.
local function CursorIn(frame)
    local x, y = GetCursorPosition()
    local s = frame:GetEffectiveScale() or 1
    if s <= 0 then s = 1 end
    return (x or 0) / s, (y or 0) / s
end

-- Returns where a named point of frame is, in the frame's own units from
-- the bottom-left of the screen.
local function PointOf(frame, point)
    local l, r, t, b = frame:GetLeft() or 0, frame:GetRight() or 0, frame:GetTop() or 0, frame:GetBottom() or 0
    local x = point:find("LEFT") and l or (point:find("RIGHT") and r or (l + r) / 2)
    local y = point:find("TOP") and t or (point:find("BOTTOM") and b or (t + b) / 2)
    return x, y
end

-- Shows the move cursor's size cousin for a handle.
local function SizeCursor(key)
    local c = AR.RESIZE_CURSORS[AR.RESIZE_HANDLES[key].cursor]
    if type(SetCursor) == "function" then pcall(SetCursor, c) end
end

-- Lays the pips out again for the bar's current values.
function Bar:RedrawPips()
    self.pipMax = nil
    self:UpdateValue(self.currentValue or 0, self.maxValue or 0)
end

-- Saves the bar's place and size after a drag and tells the editor.
function Bar:FinishMoveDrag()
    AV.SaveDraggedOffset(self.frame, self.config)
    self:ApplyAll()
    if AR.OnBarMoved then pcall(AR.OnBarMoved, self, "resize") end
end

-- Builds one resize handle. Returns it, hidden.
function Bar:BuildResizeHandle(key)
    local bar, frame = self, self.frame
    local hdl = CreateFrame("Button", nil, frame)
    hdl:SetSize(AR.RESIZE_HANDLE_SIZE, AR.RESIZE_HANDLE_SIZE)
    hdl:SetPoint("CENTER", frame, key, 0, 0)
    local t = AV.UI.MOVER_TEAL
    hdl.tex = hdl:CreateTexture(nil, "OVERLAY")
    hdl.tex:SetPoint("CENTER")
    hdl.tex:SetSize(6, 6)
    hdl.tex:SetColorTexture(t[1], t[2], t[3], 1)
    hdl:EnableMouse(true)
    hdl:SetScript("OnEnter", function() hdl.tex:SetSize(8, 8); SizeCursor(key) end)
    hdl:SetScript("OnLeave", function()
        hdl.tex:SetSize(6, 6)
        if not hdl.drag then AR.ResetMoveCursor() end
    end)
    hdl:SetScript("OnMouseDown", function(_, button)
        if button ~= "LeftButton" then return end
        local cx, cy = CursorIn(frame)
        local fixed = AR.RESIZE_HANDLES[key].fixed
        local fx, fy = PointOf(frame, fixed)
        hdl.drag = { cx = cx, cy = cy, w = frame:GetWidth(), h = frame:GetHeight(), fixed = fixed, fx = fx, fy = fy }
        hdl:SetScript("OnUpdate", function() bar:StepResize(hdl, key) end)
    end)
    hdl:SetScript("OnMouseUp", function()
        if not hdl.drag then return end
        bar:StepResize(hdl, key)
        hdl.drag = nil
        hdl:SetScript("OnUpdate", nil)
        if not (hdl.IsMouseOver and hdl:IsMouseOver()) then AR.ResetMoveCursor() end
        bar:FinishMoveDrag()
    end)
    hdl:Hide()
    return hdl
end

-- Resizes the bar to where a handle's drag has got to.
function Bar:StepResize(hdl, key)
    local d = hdl.drag
    if not d then return end
    local cx, cy = CursorIn(self.frame)
    local w, h = AR.ResizeSize(key, d.w, d.h, cx - d.cx, cy - d.cy, AR.MoveOptions().keepAspect)
    w, h = math.floor(w + 0.5), math.floor(h + 0.5)
    self.config.width, self.config.height = w, h
    self.frame:SetSize(w, h)
    self.frame:ClearAllPoints()
    self.frame:SetPoint(d.fixed, UIParent, "BOTTOMLEFT", d.fx, d.fy)
    self:RedrawPips()
end

-- Returns the short side of one pip as laid out, in pixels.
function Bar:PipShortSide()
    local total = math.max(1, self.pipMax or 1)
    local gap = AR.PipGap(self.config)
    local w, h = self.frame:GetWidth(), self.frame:GetHeight()
    if self.config.orientation == "VERTICAL" then
        return math.max(1, math.min(w, (h - gap * (total - 1)) / total))
    end
    return math.max(1, math.min((w - gap * (total - 1)) / total, h))
end

-- Returns pip i's saved place, creating pipArt.layout.pips[i] when asked.
function Bar:PipLayoutEntry(i)
    local pa = self.config.pipArt
    if type(pa.layout) ~= "table" then pa.layout = {} end
    if type(pa.layout.pips) ~= "table" then pa.layout.pips = {} end
    if type(pa.layout.pips[i]) ~= "table" then pa.layout.pips[i] = { x = 0, y = 0, size = 1 } end
    return pa.layout.pips[i]
end

-- Builds pip i's mover: a plate over the pip that drags it, with a size
-- handle on its bottom-right corner. Returns it, hidden.
function Bar:BuildPipMover(i)
    local bar = self
    local m = CreateFrame("Button", nil, self.frame)
    m:EnableMouse(true)
    m:RegisterForDrag("LeftButton")
    m:SetScript("OnMouseDown", function(_, button)
        if button ~= "LeftButton" then return end
        local x, y = AR.PipPlace(bar.config, i)
        local short = bar:PipShortSide()
        -- A pip group's pips are placed in pixels from its middle.
        if AR.IsPipGroup(bar.config) then
            x, y = NS:Module("pips").PipPlace(bar.config, bar.pipMax or 0, i)
            short = 1
        end
        local cx, cy = CursorIn(bar.frame)
        m.drag = { cx = cx, cy = cy, x = x, y = y, short = short }
        m:SetScript("OnUpdate", function() bar:StepPipMove(m, i) end)
    end)
    m:SetScript("OnMouseUp", function()
        if not m.drag then return end
        bar:StepPipMove(m, i)
        m.drag = nil
        m:SetScript("OnUpdate", nil)
        bar:FinishMoveDrag()
    end)
    if AV.UI.AttachMoveCursor then AV.UI.AttachMoveCursor(m, function() return true end) end
    local hdl = CreateFrame("Button", nil, m)
    hdl:SetSize(AR.RESIZE_HANDLE_SIZE, AR.RESIZE_HANDLE_SIZE)
    hdl:SetPoint("CENTER", m, "BOTTOMRIGHT", 0, 0)
    local t = AV.UI.MOVER_TEAL
    hdl.tex = hdl:CreateTexture(nil, "OVERLAY")
    hdl.tex:SetPoint("CENTER")
    hdl.tex:SetSize(6, 6)
    hdl.tex:SetColorTexture(t[1], t[2], t[3], 1)
    hdl:EnableMouse(true)
    hdl:SetScript("OnEnter", function() hdl.tex:SetSize(8, 8); SizeCursor("BOTTOMRIGHT") end)
    hdl:SetScript("OnLeave", function()
        hdl.tex:SetSize(6, 6)
        if not hdl.drag then AR.ResetMoveCursor() end
    end)
    hdl:SetScript("OnMouseDown", function(_, button)
        if button ~= "LeftButton" then return end
        local _, _, size = AR.PipPlace(bar.config, i)
        if AR.IsPipGroup(bar.config) then
            size = select(3, NS:Module("pips").PipPlace(bar.config, bar.pipMax or 0, i))
        end
        local cx, cy = CursorIn(bar.frame)
        local mx, my = m:GetCenter()
        hdl.drag = { mx = mx or 0, my = my or 0, size = size,
            dist = math.max(1, math.sqrt((cx - (mx or 0)) ^ 2 + (cy - (my or 0)) ^ 2)) }
        hdl:SetScript("OnUpdate", function() bar:StepPipSize(hdl, i) end)
    end)
    hdl:SetScript("OnMouseUp", function()
        if not hdl.drag then return end
        bar:StepPipSize(hdl, i)
        hdl.drag = nil
        hdl:SetScript("OnUpdate", nil)
        AR.ResetMoveCursor()
        bar:FinishMoveDrag()
    end)
    m.sizeHandle = hdl
    m:Hide()
    return m
end

-- Moves pip i to where its drag has got to.
function Bar:StepPipMove(m, i)
    local d = m.drag
    if not d then return end
    local cx, cy = CursorIn(self.frame)
    if AR.IsPipGroup(self.config) then
        NS:Module("pips").SetPipPlace(self.config, self.pipMax or 0, i, d.x + (cx - d.cx), d.y + (cy - d.cy))
        self:RedrawPips()
        return
    end
    local lim = AR.PIP_DRAG_MAX
    local e = self:PipLayoutEntry(i)
    e.x = math.max(-lim, math.min(lim, d.x + (cx - d.cx) / d.short))
    e.y = math.max(-lim, math.min(lim, d.y + (cy - d.cy) / d.short))
    self:RedrawPips()
end

-- Sizes pip i by how far its handle's drag is from the pip's middle.
function Bar:StepPipSize(hdl, i)
    local d = hdl.drag
    if not d then return end
    local cx, cy = CursorIn(self.frame)
    local dist = math.sqrt((cx - d.mx) ^ 2 + (cy - d.my) ^ 2)
    if AR.IsPipGroup(self.config) then
        NS:Module("pips").SetPipPlace(self.config, self.pipMax or 0, i, nil, nil, d.size * dist / d.dist)
        self:RedrawPips()
        return
    end
    local e = self:PipLayoutEntry(i)
    e.size = math.max(AR.PIP_SIZE_MIN, math.min(AR.PIP_SIZE_MAX, d.size * dist / d.dist))
    self:RedrawPips()
end

-- Shows the resize handles or the per-pip movers on a pip art bar in
-- Move mode, and hides them otherwise.
function Bar:UpdateMoveHandles()
    local on = self:ShowsMoveBorder() and AR.IsPipArtBar(self.config)
    local each = on and AR.MoveOptions().eachPip
    self.moveHandles = self.moveHandles or {}
    local level = math.min(9000, (self.frame:GetFrameLevel() or 1) + 70)
    for key in pairs(AR.RESIZE_HANDLES) do
        local hdl = self.moveHandles[key]
        -- Move Mode draws handles of its own (Shared/MoveMode.lua).
        if on and not each and not AR.IsPipGroup(self.config) and not AV.MoveMode then
            hdl = hdl or self:BuildResizeHandle(key)
            self.moveHandles[key] = hdl
            hdl:SetFrameLevel(level + 2)
            hdl:Show()
        elseif hdl then
            hdl:Hide()
        end
    end
    self.pipMovers = self.pipMovers or {}
    local total = each and (self.pipMax or 0) or 0
    for i = 1, math.max(total, #self.pipMovers) do
        local m = self.pipMovers[i]
        if i <= total and self.pips[i] and self.pips[i]:IsShown() then
            m = m or self:BuildPipMover(i)
            self.pipMovers[i] = m
            m:ClearAllPoints()
            m:SetAllPoints(self.pips[i])
            m:SetFrameLevel(level)
            m:Show()
            m.nyxPipNumber = i
            AV.UI.ShowMoverPlate(m, true, tostring(i))
            -- Above the pip's plate, which sits 60 levels over the pip.
            m.sizeHandle:SetFrameLevel(math.min(9000, level + 65))
        elseif m then
            m:Hide()
        end
    end
end
