-- NyxStudio/Modules/Resources/Liquid.lua
-- Last updated: December 29, 2026 10:55am Pacific
--
-- Liquid fills for resource bars: the bar is a
-- glass, long or round, and the liquid in it rises and falls with the
-- resource. The first one is Dreamgrove: a pool of anima in a moonlit
-- grove, with blossoms, moths and drifting lights, and a frame of woven
-- branches.
--
-- The second, Any color, is a plain liquid in the bar's own fill colors,
-- with swirls, glow, thickness, foam, glitter and mix-ins to choose.
--
-- Galaxy and Constellations are windows (def.window): the sky never moves,
-- and what slides over it is the dark air above the level, whose lower edge
-- is the wave. Snap Crackle Pop is the plain liquid in its own colors, with
-- lightning.
--
-- cfg.liquid = { pick = a key of AR.LIQUIDS, shape = "BAR" | "ROUND" | "HALF" (a dome, flat side
--                down, twice as wide as high), frameArt = a key of
--                AR.LIQUID_FRAMES (a painted frame for a round or half glass),
--                frame = false for no branches or rim, life = false for no
--                moths, shooting stars, constellations or lightning,
--                calm = true for lightning that glows instead of flashing, was = the bar's size before it was made round,
--                and for PLAIN (nil is the first choice of each):
--                style = "FLAT", texture = "SMOOTH", glow = "OFF" | "STRONG",
--                thick = "WATERY" | "THICK", foam = true,
--                mix = key, mixSize and mixAmount (percent), mixColor,
--                mixRainbow = true, glitter = key, glitterAmount (percent),
--                glitterColor, glitterRainbow = true }
--
-- The level is the edge of the Reveal status bars (Bar.lua, "Fill modes"),
-- which the game moves itself, so it works while the amount is hidden in
-- combat. Everything that rides the level is anchored to that edge; no
-- addon math ever runs on the amount.

local ADDON_NAME, NS = ...
local AV = NS.AV
local AR = NS:Module("resources")
local Bar = AR.Bar

local DIR = "Interface\\AddOns\\NyxStudio\\Media\\Liquid\\"
local WHITE = "Interface\\Buttons\\WHITE8x8"
local TAU = math.pi * 2
local sin, cos, abs, max, min, floor = math.sin, math.cos, math.abs, math.max, math.min, math.floor

-- Pictures redrawn at most this many times a second.
AR.LIQUID_FPS = 30
-- The wave picture: where its crest line runs (share of its height from the
-- outside), how far under the line the body starts, and how many heights
-- long one wave is.
local CREST, DIP, WAVE_LONG = 20 / 128, 11 / 128, 2
-- The branch pictures: the line of the bar's edge and the corners, in
-- picture pixels (tools: liquidart/dreamgrove.py).
local BRANCH_LINE, BRANCH_CORNER = 36, 72
-- The side piece repeats along its length; both pieces sit in the top left
-- of a taller picture.
local SIDE_LONG, CORNER_SHARE, SIDE_SHARE = 512, 72 / 128, 72 / 128
local ROUND_LINE, ROUND_SPAN = 40, 432

-- Painted frames for a round or half glass: the pictures, and how far each
-- reaches past the glass (left and right, top, bottom, as shares of its
-- width). keep = the part of a half picture's height that is used.
AR.LIQUID_FRAMES = {
    EMBER = { round = "PL_EmberRound", half = "PL_EmberHalf", side = 68 / 376, bottom = 30 / 376, keep = 286 / 512 },
}

AR.LIQUIDS = {
    DREAMGROVE = {
        key = "DREAMGROVE", name = "Dreamgrove", art = "DG_", grove = true,
        life = "Moths and lights",
        lifeTip = "Drifting lights, and in bigger glasses moths and floating blossoms too.",
        depth = { 0.26, 0.04, 0.50, 0.50 },
        lights = { { 0.72, 0.96, 1 }, { 0.72, 0.96, 1 }, { 0.92, 0.62, 1 } },
        moon = { 0.80, 0.93, 1 },
    },
}
AR.LIQUIDS.PLAIN = {
    key = "PLAIN", name = "Any color", art = "DG_", plain = true, metal = true,
    depth = { 0, 0, 0, 0.30 },
    lights = {}, moon = { 1, 1, 1 },
}
local PLAIN_ART = DIR .. "PL_"
AR.LIQUIDS.GALAXY = {
    key = "GALAXY", name = "Galaxy", art = "DG_", window = true, metal = true,
    sky = "GX_Sky", air = { 0.055, 0.050, 0.085 }, crest = { 0.98, 0.78, 1 }, glow = { 0.55, 0.40, 1 }, solid = 0.42, rim = { 0.74, 0.70, 0.92 },
    depth = { 0, 0, 0, 0 }, lights = { { 1, 0.97, 0.92 }, { 0.86, 0.94, 1 }, { 1, 0.86, 0.98 } }, moon = { 1, 1, 1 },
    stars = 20, streaks = true,
    life = "Twinkles and shooting stars", lifeTip = "Stars that twinkle, and a shooting star now and then.",
}
AR.LIQUIDS.CONSTELLATIONS = {
    key = "CONSTELLATIONS", name = "Constellations", art = "DG_", window = true, metal = true,
    sky = "CN_Sky", air = { 0.050, 0.050, 0.080 }, crest = { 0.70, 0.82, 1 }, glow = { 0.32, 0.42, 1 }, solid = 0.36, rim = { 0.78, 0.80, 0.94 },
    depth = { 0, 0, 0, 0 }, lights = { { 1, 0.97, 0.92 }, { 0.86, 0.94, 1 } }, moon = { 1, 1, 1 },
    stars = 12, shapes = { "Cat", "Hat", "Bird", "Moth", "Stag" }, lines = { 0.62, 0.80, 1 },
    life = "Draw constellations", lifeTip = "Stars come out one picture at a time: a cat, a witch's hat, a bird, a moth and a stag. A long bar has one chain of stars.",
}
AR.LIQUIDS.SNAP = {
    key = "SNAP", name = "Snap Crackle Pop", art = "DG_", plain = true, metal = true,
    from = { 0.02, 0.14, 0.62, 1 }, to = { 0.09, 0.60, 1, 1 }, speed = 1.3, solid = 0.60, rim = { 0.66, 0.78, 0.94 },
    depth = { 0, 0, 0, 0.30 }, lights = {}, moon = { 1, 1, 1 },
    bolts = true,
    life = "Lightning", lifeTip = "Bolts that crack through the liquid.",
}
-- Lightning: one chance of a bolt every this many seconds (and when Calm).
local BOLT_EVERY, BOLT_CALM = 0.8, 1.9
-- Seconds each constellation takes to come out, stay and go.
local SHAPE_TIME = 9

-- Mix-ins: a few copies of one small picture. n is how many at the normal
-- amount in a 150 by 150 glass; lo to hi their size there; rise how many
-- glass heights a second they climb (below 0 they sink); float how many ride
-- on the surface instead.
AR.LIQUID_MIX = {
    BUBBLE  = { text = "Bubbles", art = "Bubble", n = 12, lo = 8, hi = 22, rise = 0.16, sway = 0.03, color = { 0.92, 0.96, 1 } },
    SPARKLE = { text = "Sparkles", art = "Sparkle", n = 14, lo = 12, hi = 26, rise = 0.07, sway = 0.03, color = { 1, 0.97, 1 }, twinkle = true },
    STAR    = { text = "Stars", art = "Star", n = 9, lo = 14, hi = 26, rise = 0.02, sway = 0.03, color = { 1, 0.87, 0.43 }, spin = 0.3 },
    MOON    = { text = "Moons", art = "Moon", n = 8, lo = 16, hi = 28, rise = 0.02, sway = 0.03, color = { 1, 0.95, 0.78 }, rock = 0.3 },
    HEART   = { text = "Hearts", art = "Heart", n = 10, lo = 12, hi = 26, rise = 0.08, sway = 0.05, color = { 1, 0.42, 0.62 }, rock = 0.25 },
    PETAL   = { text = "Petals", art = "Petal", n = 9, lo = 16, hi = 28, rise = -0.08, sway = 0.07, color = { 1, 0.75, 0.84 }, spin = 0.8 },
    LEAF    = { text = "Leaves", art = "Leaf", n = 8, lo = 18, hi = 30, rise = -0.06, sway = 0.08, color = { 0.62, 0.86, 0.40 }, spin = 0.6, float = 2 },
    SNOW    = { text = "Snowflakes", art = "Snow", n = 12, lo = 10, hi = 22, rise = -0.07, sway = 0.05, color = { 0.92, 0.98, 1 }, spin = 0.5 },
    PAW     = { text = "Paw prints", art = "Paw", n = 9, lo = 14, hi = 24, rise = 0.05, sway = 0.04, color = { 1, 1, 1 }, rock = 0.35 },
    BONE    = { text = "Bones", art = "Bone", n = 6, lo = 30, hi = 42, rise = 0, sway = 0.03, color = { 0.92, 0.88, 0.77 }, rock = 0.3, float = 2 },
    SKULL   = { text = "Skulls", art = "Skull", n = 5, lo = 24, hi = 36, rise = 0, sway = 0.03, color = { 0.94, 0.91, 0.82 }, rock = 0.25, float = 1 },
}
AR.LIQUID_MIX_CHOICES = { { value = "NONE", text = "None" } }
for _, k in ipairs({ "BUBBLE", "SPARKLE", "STAR", "MOON", "HEART", "PETAL", "LEAF", "SNOW", "PAW", "BONE", "SKULL" }) do
    AR.LIQUID_MIX_CHOICES[#AR.LIQUID_MIX_CHOICES + 1] = { value = k, text = AR.LIQUID_MIX[k].text }
end
-- Glitter: how wide one tile of each size is drawn.
AR.LIQUID_GLITTER = { FINE = { art = "GlitFine", tile = 150 }, MEDIUM = { art = "GlitMedium", tile = 170 }, SEQUIN = { art = "GlitSequin", tile = 190 } }
AR.LIQUID_GLITTER_CHOICES = {
    { value = "NONE", text = "None" }, { value = "FINE", text = "Fine" }, { value = "MEDIUM", text = "Medium" }, { value = "SEQUIN", text = "Sequins" },
}

-- Ready-made liquids: the colors at the bottom and at the surface, and the
-- settings. The shape and the rim stay the player's.
AR.LIQUID_PRESETS = {
    { name = "Beer", from = { 0.78, 0.40, 0.04 }, to = { 1, 0.70, 0.16 }, set = { texture = "SMOOTH", glow = "OFF", foam = true, mix = "BUBBLE", mixAmount = 70, mixSize = 60 } },
    { name = "Potion", from = { 0.03, 0.42, 0.14 }, to = { 0.42, 1, 0.28 }, set = { glow = "STRONG", mix = "BUBBLE" } },
    { name = "Blood", from = { 0.26, 0, 0.02 }, to = { 0.82, 0.05, 0.08 }, set = { thick = "THICK", mix = "BONE" } },
    { name = "Love", from = { 0.86, 0.12, 0.46 }, to = { 1, 0.56, 0.76 }, set = { mix = "HEART", mixColor = { 1, 0.88, 0.94 }, glitter = "FINE", glitterAmount = 50 } },
    { name = "Party", from = { 0.44, 0.16, 0.86 }, to = { 1, 0.44, 0.84 }, set = { texture = "SMOOTH", glitter = "SEQUIN", glitterRainbow = true, glitterAmount = 90 } },
    { name = "Honey", from = { 0.70, 0.32, 0 }, to = { 1, 0.74, 0.10 }, set = { thick = "THICK", texture = "SMOOTH", glitter = "FINE", glitterAmount = 35, glitterColor = { 1, 0.92, 0.6 } } },
    { name = "Winter", from = { 0.05, 0.24, 0.62 }, to = { 0.62, 0.92, 1 }, set = { mix = "SNOW", glitter = "FINE", glitterAmount = 60 } },
    { name = "Midnight", from = { 0.05, 0.04, 0.26 }, to = { 0.38, 0.22, 0.86 }, set = { thick = "THICK", mix = "STAR", glitter = "FINE", glitterAmount = 90 } },
}
local PLAIN_KEYS = { "style", "texture", "glow", "thick", "foam", "mix", "mixSize", "mixAmount", "mixColor", "mixRainbow", "glitter", "glitterAmount", "glitterColor", "glitterRainbow" }

AR.LIQUID_CHOICES = { { value = "NONE", text = "Off" }, { value = "DREAMGROVE", text = "Dreamgrove" }, { value = "GALAXY", text = "Galaxy" }, { value = "CONSTELLATIONS", text = "Constellations" },
    { value = "SNAP", text = "Snap Crackle Pop" }, { value = "PLAIN", text = "Any color" } }

-- Puts cfg.liquid right: nil when it is off or unknown.
function AR.CleanLiquid(cfg)
    local l = cfg.liquid
    if type(l) ~= "table" or not AR.LIQUIDS[l.pick] then cfg.liquid = nil return end
    if l.shape ~= "ROUND" and l.shape ~= "HALF" then l.shape = "BAR" end
    if not AR.LIQUID_FRAMES[l.frameArt or ""] then l.frameArt = nil end
    if l.frame ~= false then l.frame = nil end
    if l.life ~= false then l.life = nil end
    if l.calm ~= true then l.calm = nil end
    if type(l.was) ~= "table" then l.was = nil end
    if l.style ~= "FLAT" then l.style = nil end
    if l.texture ~= "SMOOTH" then l.texture = nil end
    if l.glow ~= "OFF" and l.glow ~= "STRONG" then l.glow = nil end
    if l.thick ~= "WATERY" and l.thick ~= "THICK" then l.thick = nil end
    if not AR.LIQUID_MIX[l.mix or ""] then l.mix = nil end
    if not AR.LIQUID_GLITTER[l.glitter or ""] then l.glitter = nil end
    for k, lim in pairs({ mixSize = { 50, 200 }, mixAmount = { 10, 100 }, glitterAmount = { 10, 100 } }) do
        if l[k] ~= nil then l[k] = max(lim[1], min(lim[2], tonumber(l[k]) or lim[1])) end
    end
    for _, k in ipairs({ "foam", "mixRainbow", "glitterRainbow" }) do if l[k] ~= true then l[k] = nil end end
    for _, k in ipairs({ "mixColor", "glitterColor" }) do if type(l[k]) ~= "table" then l[k] = nil end end
end

-- Puts a ready-made liquid on a bar's settings.
function AR.UseLiquidPreset(cfg, p)
    AR.SetLiquid(cfg, "PLAIN")
    for _, k in ipairs(PLAIN_KEYS) do cfg.liquid[k] = nil end
    for k, v in pairs(p.set) do cfg.liquid[k] = type(v) == "table" and { unpack(v) } or v end
    cfg.fillColor = { p.from[1], p.from[2], p.from[3], 1 }
    cfg.fillColor2 = { p.to[1], p.to[2], p.to[3], 1 }
    cfg.fillBlend, cfg.fillOpacity = true, 1
end

-- Returns the liquid a bar shows (its entry and its settings), or nil. A
-- row of points has no single level, so it never shows one.
function AR.LiquidOf(cfg)
    local l = type(cfg) == "table" and cfg.liquid
    if type(l) ~= "table" or not AR.LIQUIDS[l.pick] then return nil end
    if AR.IsPipGroup(cfg) or AR.IsSegmented(cfg) then return nil end
    return AR.LIQUIDS[l.pick], l
end

-- How big the branches are drawn: screen units for one picture pixel.
local function BranchScale(w, h)
    local short = min(w, h)
    return min(0.5 * max(0.4, min(1, short / 150)), short / (BRANCH_CORNER + 4))
end

-- Returns how far the branches and blossoms reach past the bar.
function AR.LiquidReach(cfg)
    local def, l = AR.LiquidOf(cfg)
    if not def or l.frame == false then return 0 end
    local w, h = cfg.width or 200, cfg.height or 22
    if l.frameArt and l.shape ~= "BAR" then return floor(w * AR.LIQUID_FRAMES[l.frameArt].side + 0.5) end
    if def.metal then return l.shape ~= "BAR" and floor(max(w, h) * ROUND_LINE / ROUND_SPAN + 0.5) or 0 end
    return floor(BRANCH_LINE * BranchScale(w, h) + max(16, min(90, min(w, h) * 0.42)) * 0.3 + 0.5)
end

-- Sets the liquid of a bar's settings. Making a long bar round turns it
-- into a 150 by 150 glass that fills upward; going back returns its size.
function AR.SetLiquid(cfg, pick)
    if not AR.LIQUIDS[pick] then
        if cfg.liquid and cfg.liquid.shape ~= "BAR" then AR.SetLiquidShape(cfg, "BAR") end
        cfg.liquid = nil
        return
    end
    cfg.liquid = type(cfg.liquid) == "table" and cfg.liquid or {}
    cfg.liquid.pick = pick
    AR.CleanLiquid(cfg)
end
function AR.SetLiquidShape(cfg, shape)
    local l = cfg.liquid
    if type(l) ~= "table" or l.shape == shape then return end
    l.shape = shape
    if shape ~= "BAR" then
        local w, h = cfg.width or 200, cfg.height or 22
        if not l.was and max(w, h) > 2 * min(w, h) then
            l.was = { w = w, h = h, orientation = cfg.orientation, growth = cfg.growth }
            w, h = 150, 150
        end
        cfg.width, cfg.height, cfg.orientation, cfg.growth = w, shape == "HALF" and floor(w / 2 + 0.5) or w, "VERTICAL", "FORWARD"
    elseif l.was then
        cfg.width, cfg.height = l.was.w or 200, l.was.h or 22
        cfg.orientation, cfg.growth = l.was.orientation or "HORIZONTAL", l.was.growth or "FORWARD"
        l.was = nil
    end
end

--------------------------------------------------------------------------
-- Building
--------------------------------------------------------------------------

local function Pic(host, layer, file, sub, add, wrapU, wrapV)
    local t = host:CreateTexture(nil, layer, nil, sub)
    t:SetTexture(file, wrapU, wrapV)
    if add then t:SetBlendMode("ADD") end
    return t
end

-- Builds the pieces every liquid uses. Pictures are set by Bar:LayoutLiquid.
local function Build(bar)
    local q = { bar = bar, masked = {} }
    q.host = CreateFrame("Frame", nil, bar.frame)
    q.host:SetAllPoints(bar.inner)
    q.clip = CreateFrame("Frame", nil, q.host)
    pcall(q.clip.SetClipsChildren, q.clip, true)
    q.top = CreateFrame("Frame", nil, q.host)
    q.top:SetAllPoints(bar.inner)
    -- What floats inside the plain liquid: in front of the surface, cut off
    -- just under it.
    q.inside = CreateFrame("Frame", nil, q.host)
    pcall(q.inside.SetClipsChildren, q.inside, true)
    -- Lightning, which reaches up to the waves.
    q.zap = CreateFrame("Frame", nil, q.host)
    pcall(q.zap.SetClipsChildren, q.zap, true)
    q.over = CreateFrame("Frame", nil, q.host)
    q.over:SetAllPoints(bar.inner)
    q.branch = CreateFrame("Frame", nil, q.host)
    q.sprays = CreateFrame("Frame", nil, q.host)
    q.sprays:SetAllPoints(bar.inner)
    q.mask = q.host:CreateMaskTexture()
    q.mask:SetAllPoints(bar.inner)
    local function Masked(t)
        q.masked[#q.masked + 1] = t
        t:AddMaskTexture(q.mask)
        return t
    end
    q.Masked = Masked
    q.back = Masked(Pic(q.host, "ARTWORK", WHITE, 0))
    q.back:SetAllPoints(bar.inner)
    -- The sky of a window: twinkling stars, a shooting star, constellations
    -- (lines and stars apart), all under the air.
    q.stars, q.shapes = {}, {}
    q.streak = Masked(Pic(q.host, "ARTWORK", WHITE, 3, true))
    for i = 1, 2 do q.shapes[i] = Masked(Pic(q.host, "ARTWORK", WHITE, 2, true)) end
    -- The air over a window's level, past its waves (one for each edge).
    q.air = { Masked(Pic(q.top, "ARTWORK", WHITE, 0)), Masked(Pic(q.top, "ARTWORK", WHITE, 0)) }
    -- The body: the painting, its bright currents sliding over it, a web of
    -- light, and a darker color toward the bottom.
    q.body = {}
    for i = 1, 4 do
        q.body[i] = Masked(Pic(q.clip, "ARTWORK", WHITE, i, i > 2))
        q.body[i]:SetAllPoints(bar.inner)
    end
    q.depth = Masked(Pic(q.clip, "ARTWORK", WHITE, 6))
    q.depth:SetAllPoints(bar.inner)
    -- Up to two moving edges (a bar that grows from the center), each with
    -- two waves passing one another.
    q.waves = {}
    for i = 1, 4 do q.waves[i] = Masked(Pic(q.top, "ARTWORK", WHITE, (i - 1) % 2)) end
    -- The plain liquid's own pieces: its colors (two halves for a bar that
    -- grows from the center), the light line on each wave, the light over the
    -- surface, foam, glitter, and the glow behind the glass.
    q.paint = { Masked(Pic(q.clip, "ARTWORK", WHITE, 0)), Masked(Pic(q.clip, "ARTWORK", WHITE, 0)) }
    q.crests, q.spill, q.foam, q.glitter, q.halo, q.mix = {}, {}, {}, {}, {}, {}
    for i = 1, 4 do q.crests[i] = Masked(Pic(q.top, "ARTWORK", WHITE, 2)) end
    for i = 1, 2 do
        q.spill[i] = Masked(Pic(q.top, "ARTWORK", WHITE, -1, true))
        q.foam[i] = Masked(Pic(q.top, "ARTWORK", WHITE, 4))
    end
    for i = 1, 3 do
        q.glitter[i] = Masked(Pic(q.inside, "ARTWORK", WHITE, 1))
        q.glitter[i]:SetAllPoints(bar.inner)
    end
    -- Two bolts, so one can fade while the next strikes.
    q.bolts = { Masked(Pic(q.zap, "ARTWORK", WHITE, 3, true)), Masked(Pic(q.zap, "ARTWORK", WHITE, 3, true)) }
    q.glow = CreateFrame("Frame", nil, q.host)
    q.glow:SetAllPoints(bar.inner)
    for i = 1, 8 do q.halo[i] = Pic(q.glow, "BACKGROUND", WHITE, 0, true) end
    q.moon = Masked(Pic(q.top, "ARTWORK", WHITE, 3, true))
    q.shade = Masked(Pic(q.over, "ARTWORK", WHITE, 7))
    q.shade:SetAllPoints(bar.inner)
    q.lights, q.floats, q.moths, q.buds = {}, {}, {}, {}
    q.frameTex = q.branch:CreateTexture(nil, "ARTWORK")
    q.sprayA = q.sprays:CreateTexture(nil, "ARTWORK")
    q.sprayB = q.sprays:CreateTexture(nil, "ARTWORK")
    -- Where each small thing starts and how it moves; kept, so changing a
    -- setting does not shuffle them.
    q.seed = {}
    for i = 1, 30 do q.seed[i] = { math.random(), math.random(), 0.6 + math.random() * 0.8, math.random() * TAU, math.random() } end
    q.driver = CreateFrame("Frame", nil, q.host)
    local wait = 1
    q.driver:SetScript("OnUpdate", function(_, dt)
        wait = wait + (dt or 0)
        if wait < 1 / AR.LIQUID_FPS then return end
        wait = 0
        bar:StepLiquid()
    end)
    return q
end

-- Returns item i of a list of small pictures, made when first needed.
local function Small(q, list, i, host, sub, add, masked)
    local t = list[i]
    if not t then
        t = Pic(host, "ARTWORK", WHITE, sub, add)
        if masked then q.Masked(t) end
        list[i] = t
    end
    t:Show()
    return t
end
local function HideFrom(list, n) for i = n + 1, #list do list[i]:Hide() end end

-- Hides the liquid.
function Bar:LiquidOff()
    self.liquidOn = nil
    if self.liquid then self.liquid.host:Hide() end
    for _, sb in ipairs({ self.secretBar, self.secretBar2, self.trailBars and self.trailBars[1], self.trailBars and self.trailBars[2] }) do sb:SetAlpha(1) end
    self.secretBlendClip:SetAlpha(1)
    self.sparkFrame:SetAlpha(1)
    self.artClip:SetAlpha(1)
    self.modelClip:Show()
    self.backdropTex:Show()
end

-- Weaves the branches round a bar: four corners and four sides, each side a
-- whole number of repeats so the ends meet the corners. (One stretched
-- picture with the game's own corner margins drew them far too small.)
function Bar:LayoutBranches(k, w, h, art)
    local q, inner = self.liquid, self.inner
    if not q.woven then
        q.woven = {}
        for i = 1, 8 do q.woven[i] = q.branch:CreateTexture(nil, "ARTWORK") end
    end
    local line, size = BRANCH_LINE * k, BRANCH_CORNER * k
    q.branch:SetAllPoints(inner)
    local c, e = CORNER_SHARE, SIDE_SHARE
    local corners = {
        { "TOPLEFT", -1, 1, { 0, 0, 0, c, c, 0, c, c } }, { "TOPRIGHT", 1, 1, { c, 0, c, c, 0, 0, 0, c } },
        { "BOTTOMLEFT", -1, -1, { 0, c, 0, 0, c, c, c, 0 } }, { "BOTTOMRIGHT", 1, -1, { c, c, c, 0, 0, c, 0, 0 } },
    }
    for i, p in ipairs(corners) do
        local t = q.woven[i]
        t:SetTexture(art .. "BranchCorner")
        t:SetTexCoord(unpack(p[4]))
        t:SetSize(size, size)
        t:ClearAllPoints()
        t:SetPoint(p[1], inner, p[1], p[2] * line, p[3] * line)
    end
    local function Repeats(long) return max(1, floor(long / (SIDE_LONG * k) + 0.5)) end
    local along, up = Repeats(w + 2 * line - 2 * size), Repeats(h + 2 * line - 2 * size)
    local sides = {
        { 1, "TOPRIGHT", 2, "BOTTOMLEFT", { 0, 0, 0, e, along, 0, along, e } },
        { 3, "TOPRIGHT", 4, "BOTTOMLEFT", { 0, e, 0, 0, along, e, along, 0 } },
        { 1, "BOTTOMLEFT", 3, "TOPRIGHT", { 0, 0, up, 0, 0, e, up, e } },
        { 2, "BOTTOMLEFT", 4, "TOPRIGHT", { 0, e, up, e, 0, 0, up, 0 } },
    }
    for i, p in ipairs(sides) do
        local t = q.woven[4 + i]
        t:SetTexture(art .. "BranchSide", "REPEAT", "CLAMP")
        t:SetTexCoord(unpack(p[5]))
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", q.woven[p[1]], p[2], 0, 0)
        t:SetPoint("BOTTOMRIGHT", q.woven[p[3]], p[4], 0, 0)
    end
end

-- Lays the liquid out for the bar's settings, or hides it. Runs in
-- Bar:ApplyAll once the other layers are drawn. Returns true when it shows.
function Bar:ApplyLiquid()
    local def, l = AR.LiquidOf(self.config)
    if not def then
        if self.liquidOn or self.liquid then self:LiquidOff() end
        return false
    end
    if not self.liquid then self.liquid = Build(self) end
    local q, cfg = self.liquid, self.config
    self.liquidOn = def
    q.def = def
    -- The glass is solid, so the bar's own fill, picture, model and spark
    -- are left out from under it.
    for _, sb in ipairs({ self.secretBar, self.secretBar2, self.trailBars and self.trailBars[1], self.trailBars and self.trailBars[2] }) do sb:SetAlpha(0) end
    self.secretBlendClip:SetAlpha(0)
    self.sparkFrame:SetAlpha(0)
    self.artClip:SetAlpha(0)
    self.modelClip:Hide()
    self.backdropTex:Hide()
    self.backdropArtTex:Hide()
    self.fillTexture:Hide()
    self.fillTexture2:Hide()

    local base = self.frame:GetFrameLevel() or 0
    q.glow:SetFrameLevel(max(0, base - 1))
    q.host:SetFrameLevel(base + 3)
    q.clip:SetFrameLevel(base + 4)
    q.top:SetFrameLevel(base + 5)
    q.inside:SetFrameLevel(base + 6)
    q.zap:SetFrameLevel(base + 6)
    q.over:SetFrameLevel(base + 7)
    q.branch:SetFrameLevel(base + 8)
    q.sprays:SetFrameLevel(base + 8)

    local w, h = cfg.width or 200, cfg.height or 22
    local short, long = min(w, h), max(w, h)
    local half = l.shape == "HALF"
    local round = l.shape == "ROUND" or half
    local art = DIR .. def.art
    local plain, flat = def.plain == true, def.plain and l.style == "FLAT"
    q.w, q.h = w, h
    q.painted = nil
    -- Only Any color has the choices of style; the painted ones are fixed.
    local own = def.key == "PLAIN" and l or {}
    local window = def.window == true
    flat = own.style == "FLAT"
    q.speed = def.speed or own.thick == "WATERY" and 1.7 or own.thick == "THICK" and 0.4 or 1
    q.mask:SetTexture(half and (PLAIN_ART .. "MaskHalf") or round and (art .. "MaskRound") or WHITE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")

    -- The grove behind the glass, cropped to the bar's shape.
    local wide = w > h * 3
    if plain then
        q.back:SetTexture(WHITE)
        q.back:SetVertexColor(AR.BackgroundColor(cfg))
    else
        q.back:SetTexture((def.sky and (DIR .. def.sky) or (art .. "Grove")) .. (wide and "Wide" or ""))
        q.back:SetVertexColor(1, 1, 1, 1)
    end
    local have, want = wide and 8 or 1, w / h
    if want < have then
        local cut = (1 - want / have) / 2
        -- A tall glass keeps the moon, right of the middle, in sight.
        local left = wide and cut or min(cut * 1.35, 1 - want / have)
        q.back:SetTexCoord(left, left + want / have, 0, 1)
    else
        local cut = (1 - have / want) / 2
        q.back:SetTexCoord(0, 1, cut, 1 - cut)
    end

    -- The body.
    q.tile = max(110, min(320, short * 1.7))
    local swirl = plain and not flat and own.texture ~= "SMOOTH"
    local pics = plain and { WHITE, PLAIN_ART .. "Dark", PLAIN_ART .. "Light", PLAIN_ART .. "Light" }
        or { art .. "Anima", art .. "Current", art .. "Web", art .. "Web" }
    local solid = plain and { 0, 0.42, 0.34, 0.24 } or { 1, 1, 0.20, 0.14 }
    for i, t in ipairs(q.body) do
        t:SetTexture(pics[i], "REPEAT", "REPEAT")
        t:SetVertexColor(1, 1, 1)
        t:SetAlpha(solid[i])
        t:SetShown(def.grove == true or (swirl and i > 1) or false)
    end
    for _, t in ipairs(q.paint) do t:Hide() end
    q.depth:SetShown(not flat and not window)
    q.shade:SetShown(not flat)
    local d = def.depth
    AR.PaintStretch(q.depth, "VERTICAL", { d[1], d[2], d[3], d[4] }, { d[1], d[2], d[3], 0 })

    -- The surface.
    q.strip = max(16, min(72, short * 0.84)) * (own.thick == "THICK" and 0.7 or 1)
    for _, t in ipairs(q.waves) do
        t:SetTexture(window and (DIR .. "SK_Air") or plain and (PLAIN_ART .. "Wave") or (art .. "Wave"), "REPEAT", "CLAMP")
        if window then t:SetVertexColor(def.air[1], def.air[2], def.air[3], 1) else t:SetVertexColor(1, 1, 1, 1) end
    end
    for _, t in ipairs(q.crests) do t:SetTexture(PLAIN_ART .. "Crest", "REPEAT", "CLAMP") end
    -- A window has one wave at each edge: the air covers what is over it.
    q.oneWave = window
    for _, t in ipairs(q.air) do t:SetTexture(WHITE) if window then t:SetVertexColor(def.air[1], def.air[2], def.air[3], 1) end end
    q.crested = window or (plain and not flat)
    q.spilled = window and 0.20 or def.bolts and 0.34 or plain and (own.glow == "STRONG" and 0.55 or own.glow == nil and 0.24) or 0
    for _, t in ipairs(q.spill) do t:SetTexture(PLAIN_ART .. "Spill") end
    q.foamed = own.foam and max(8, min(48, short * 0.30)) or nil
    for _, t in ipairs(q.foam) do t:SetTexture(PLAIN_ART .. "Foam", "REPEAT", "CLAMP") end
    self:LayoutLiquidGlow(def.solid or plain and (own.glow == "STRONG" and 0.75 or own.glow == nil and 0.34) or 0, w, h, round, half)
    self:LayoutLiquidGlitter(own.glitter and own or nil, short)
    self:LayoutLiquidMix(own.mix and own or nil, w, h)
    self:LayoutLiquidSky(def, l.life ~= false, w, h)
    q.calm = l.calm == true
    if window then
        local c, g = def.crest, def.glow
        for _, t in ipairs(q.crests) do t:SetVertexColor(c[1], c[2], c[3], 1) end
        for _, t in ipairs(q.spill) do t:SetVertexColor(g[1], g[2], g[3], q.spilled) end
        for _, t in ipairs(q.halo) do t:SetVertexColor(g[1], g[2], g[3], 1) end
    end

    -- Shade at the glass's edge.
    q.shade:SetTexture(half and (PLAIN_ART .. "ShadeHalf") or art .. (round and "ShadeRound" or "Shade"))
    if q.shade.SetTextureSliceMargins then
        local m = round and 0 or min(40, short * 0.45)
        pcall(q.shade.SetTextureSliceMargins, q.shade, m, m, m, m)
    end

    -- Lights drifting up through all of it.
    local life = def.grove == true and l.life ~= false
    local n = life and floor(max(6, min(26, w * h / 800))) or 0
    for i = 1, n do
        local t, s = Small(q, q.lights, i, q.over, 2, true, true), q.seed[i]
        local c = def.lights[i % #def.lights + 1]
        t:SetTexture(art .. "Mote")
        t:SetVertexColor(c[1], c[2], c[3])
        local z = (6 + 9 * s[5]) * max(0.6, min(1.2, short / 110))
        t:SetSize(z, z)
    end
    HideFrom(q.lights, n)
    q.drawnFor = nil

    -- The branches, the blossoms on them and their glowing buds.
    -- The plain liquid's round glass has a metal rim instead; its bar has the
    -- frame picked on the Frame tab.
    local framed = l.frame ~= false and (round or not def.metal)
    q.branch:SetShown(framed)
    q.sprays:SetShown(framed and not def.metal)
    if framed then
        local ft = q.frameTex
        ft:ClearAllPoints()
        q.branch:ClearAllPoints()
        if round then
            q.branch:SetAllPoints(self.inner)
            local fa = AR.LIQUID_FRAMES[l.frameArt or half and "EMBER" or ""]
            ft:SetTexture(fa and (DIR .. (half and fa.half or fa.round)) or def.metal and (PLAIN_ART .. "RimRound") or (art .. "BranchRound"))
            local c = def.metal and (type(l.rim) == "table" and l.rim or def.rim or { 0.80, 0.82, 0.92 }) or { 1, 1, 1 }
            if fa then c = { 1, 1, 1 } end
            ft:SetVertexColor(c[1], c[2], c[3])
            ft:SetTexCoord(0, 1, 0, half and fa.keep or 1)
            local ox, oy = w * ROUND_LINE / ROUND_SPAN, h * ROUND_LINE / ROUND_SPAN
            if fa then ox, oy = w * fa.side, (half and w or h) * fa.side end
            ft:SetPoint("TOPLEFT", self.inner, "TOPLEFT", -ox, oy)
            ft:SetPoint("BOTTOMRIGHT", self.inner, "BOTTOMRIGHT", ox, half and -w * fa.bottom or -oy)
        else
            self:LayoutBranches(BranchScale(w, h), w, h, art)
        end
        ft:SetShown(round)
        for _, t in ipairs(q.woven or {}) do t:SetShown(not round) end
        local z = max(26, min(96, short * 0.52))
        local k = round and cos(math.pi / 4) / 2 or 0.5
        for i, t in ipairs({ q.sprayA, q.sprayB }) do
            local side = i == 1 and -1 or 1
            t:SetTexture(art .. (i == 1 and "SprayA" or "SprayB"))
            t:SetSize(i == 1 and z or z * 0.8, i == 1 and z or z * 0.8)
            t:SetRotation(i == 1 and math.pi / 4 or -math.pi * 3 / 4)
            t:ClearAllPoints()
            t:SetPoint("CENTER", self.inner, "CENTER", side * (k * w + z * 0.02), -side * (k * h + z * 0.02))
        end
        local spots = { { 0.30, 1 }, { 0.78, 1 }, { 1, 0.62 }, { 0.62, 0 }, { 0.22, 0 }, { 0, 0.36 } }
        for i, p in ipairs(spots) do
            local t = Small(q, q.buds, i, q.sprays, 4, true, false)
            t:SetTexture(art .. "Mote")
            t:SetVertexColor(0.62, 0.95, 1)
            local g = max(8, min(20, short * 0.16))
            t:SetSize(g, g)
            local x, y = (p[1] - 0.5) * w, (p[2] - 0.5) * h
            if round then
                local a = math.atan2(p[2] - 0.5, p[1] - 0.5)
                x, y = cos(a) * w / 2, sin(a) * h / 2
            end
            t:ClearAllPoints()
            t:SetPoint("CENTER", self.inner, "CENTER", x, y)
        end
    end
    q.life = life
    q.round = round
    q.long = long
    q.host:Show()
    return true
end

--------------------------------------------------------------------------
-- The plain liquid: glow, glitter, mix-ins, colors
--------------------------------------------------------------------------

-- A soft light behind the glass: a ring for a round one; for a bar, four
-- corners and four sides cut from one round light.
function Bar:LayoutLiquidGlow(solid, w, h, round, half)
    local q, inner = self.liquid, self.inner
    q.glow:SetShown(solid > 0)
    q.glow:SetAlpha(solid)
    if solid <= 0 then return end
    for i, t in ipairs(q.halo) do
        t:ClearAllPoints()
        t:SetShown(not round or i == 1)
        t:SetTexture(PLAIN_ART .. (half and "HaloHalf" or round and "HaloRound" or "Halo"))
        t:SetTexCoord(0, 1, 0, 1)
    end
    local a = q.halo
    if round then
        a[1]:SetPoint("TOPLEFT", inner, "TOPLEFT", -w * 0.3, h * 0.3)
        a[1]:SetPoint("BOTTOMRIGHT", inner, "BOTTOMRIGHT", w * 0.3, -h * 0.3)
        return
    end
    local z = max(12, min(36, min(w, h) * 0.6))
    for i, p in ipairs({ { "TOPLEFT", "BOTTOMRIGHT", 0, 0 }, { "TOPRIGHT", "BOTTOMLEFT", 0.5, 0 }, { "BOTTOMLEFT", "TOPRIGHT", 0, 0.5 }, { "BOTTOMRIGHT", "TOPLEFT", 0.5, 0.5 } }) do
        a[i]:SetSize(z, z)
        a[i]:SetPoint(p[2], inner, p[1], 0, 0)
        a[i]:SetTexCoord(p[3], p[3] + 0.5, p[4], p[4] + 0.5)
    end
    for i, p in ipairs({ { 1, "TOPRIGHT", 2, "BOTTOMLEFT", 0.5, 0.5, 0, 0.5 }, { 3, "TOPRIGHT", 4, "BOTTOMLEFT", 0.5, 0.5, 0.5, 1 }, { 1, "BOTTOMLEFT", 3, "TOPRIGHT", 0, 0.5, 0.5, 0.5 }, { 2, "BOTTOMLEFT", 4, "TOPRIGHT", 0.5, 1, 0.5, 0.5 } }) do
        local t = a[4 + i]
        t:SetPoint("TOPLEFT", a[p[1]], p[2], 0, 0)
        t:SetPoint("BOTTOMRIGHT", a[p[3]], p[4], 0, 0)
        t:SetTexCoord(p[5], p[6], p[7], p[8])
    end
end

-- Glitter: up to three passes of one tile, drifting with the liquid and
-- brightening out of step. The amount fades passes in one after another.
function Bar:LayoutLiquidGlitter(l, short)
    local q = self.liquid
    local g = l and AR.LIQUID_GLITTER[l.glitter]
    q.glitterOn = g
    for i, t in ipairs(q.glitter) do
        t:SetShown(g ~= nil)
        if g then
            t:SetTexture(PLAIN_ART .. g.art .. (l.glitterRainbow and "Rainbow" or ""), "REPEAT", "REPEAT")
            local c = not l.glitterRainbow and l.glitterColor or { 1, 1, 1 }
            t:SetVertexColor(c[1] or 1, c[2] or 1, c[3] or 1)
            t.share = max(0, min(1, (l.glitterAmount or 60) / 100 * 3 - (i - 1)))
        end
    end
    if g then q.glitterTile = g.tile * max(0.55, min(1.3, short / 120)) end
end

-- The sky of a window, and lightning: which pieces there are and their
-- pictures. Stars stay where they are; only their light changes.
function Bar:LayoutLiquidSky(def, life, w, h)
    local q = self.liquid
    local short, wide = min(w, h), w > h * 3
    local n = life and def.stars or 0
    for i = 1, n do
        local t, m = Small(q, q.stars, i, q.host, 1, true, true), q.seed[i]
        local c = def.lights[i % #def.lights + 1]
        t:SetTexture(PLAIN_ART .. "MixSparkle")
        t:SetVertexColor(c[1], c[2], c[3])
        local z = (7 + 12 * m[5]) * max(0.6, min(1.5, short / 130))
        t:SetSize(z, z)
        t:ClearAllPoints()
        t:SetPoint("CENTER", self.inner, "BOTTOMLEFT", w * (0.06 + 0.88 * m[1]), h * (0.08 + 0.84 * m[2]))
    end
    HideFrom(q.stars, n)
    q.streaks = life and def.streaks and max(24, min(90, short * 0.55)) or nil
    q.streak:SetTexture(DIR .. "GX_Streak")
    q.streak:SetShown(q.streaks ~= nil)
    if q.streaks then q.streak:SetSize(q.streaks, q.streaks / 4) end
    q.shapeList = life and def.shapes and (wide and { "Chain" } or def.shapes) or nil
    q.shapeShown = nil
    for i, t in ipairs(q.shapes) do
        t:SetShown(q.shapeList ~= nil)
        if q.shapeList then
            t:ClearAllPoints()
            if wide then
                -- Eight long to one high, as painted, cut to the bar.
                t:SetAllPoints(self.inner)
                local part = min(1, w / (h * 8))
                t:SetTexCoord(0, part, 0, 1)
            else
                t:SetSize(short * 0.86, short * 0.86)
                t:SetPoint("CENTER", self.inner, "CENTER", 0, -short * 0.02)
                t:SetTexCoord(0, 1, 0, 1)
            end
            local c = i == 1 and def.lines or { 1, 0.96, 0.90 }
            t:SetVertexColor(c[1], c[2], c[3])
            t:SetAlpha(0)
        end
    end
    q.bolting = life and def.bolts or nil
    q.boltWide = wide or h > w * 3
    for _, t in ipairs(q.bolts) do
        t:SetShown(q.bolting ~= nil)
        t:SetTexture(DIR .. (q.boltWide and "SN_BoltsWide" or "SN_Bolts"))
        t:ClearAllPoints()
        if q.boltWide then t:SetAllPoints(self.inner)
        else
            t:SetSize(max(w, h) * 1.04, max(w, h) * 1.04)
            t:SetPoint("CENTER", self.inner, "CENTER", 0, 0)
        end
        t:SetAlpha(0)
    end
end

local function Rainbow(h)
    local function Ch(n)
        local k = (n + h * 6) % 6
        return 1 - 0.62 * max(0, min(1, min(k, 4 - k)))
    end
    return Ch(5), Ch(3), Ch(1)
end

-- Mix-ins: a few copies of one small picture (AR.LIQUID_MIX).
function Bar:LayoutLiquidMix(l, w, h)
    local q = self.liquid
    local k = l and AR.LIQUID_MIX[l.mix]
    q.mixKind = k
    if not k then HideFrom(q.mix, 0) return end
    local room = max(0.45, min(2, w * h / 22500))
    local n = max(2, min(30, floor(k.n * room * (l.mixAmount or 50) / 50 + 0.5)))
    local fit = max(0.42, min(1.7, min(w, h) / 130)) * (l.mixSize or 100) / 100
    q.mixCount = n
    for i = 1, n do
        local t, m = Small(q, q.mix, i, q.inside, 7, false, true), q.seed[i]
        t:SetTexture(PLAIN_ART .. "Mix" .. k.art)
        if l.mixRainbow then t:SetVertexColor(Rainbow((i * 0.38 + m[5] * 0.1) % 1))
        else
            local c = l.mixColor or k.color
            t:SetVertexColor(c[1] or 1, c[2] or 1, c[3] or 1)
        end
        local z = (k.lo + m[5] * (k.hi - k.lo)) * fit
        t:SetSize(z, z)
        t:SetAlpha(1)
        t.size = z
    end
    HideFrom(q.mix, n)
end

-- Colors the plain liquid: c1 at the far end, c2 at the surface. Repaints
-- only when they change.
function Bar:PaintLiquid(c1, c2)
    local q = self.liquid
    if not q or not self.liquidOn or not self.liquidOn.plain or not q.edges or not c1 or not c2 then return end
    local def = self.liquidOn
    if def.from then c1, c2 = def.from, def.to end
    local key = ("%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f"):format(c1[1] or 1, c1[2] or 1, c1[3] or 1, c1[4] or 1, c2[1] or 1, c2[2] or 1, c2[3] or 1)
    if q.painted == key then return end
    q.painted = key
    local r, g, b, a = c2[1] or 1, c2[2] or 1, c2[3] or 1, c1[4] or 1
    local deep, near = { c1[1] or 1, c1[2] or 1, c1[3] or 1, a }, { r, g, b, a }
    local function Up(v, k) return v + (1 - v) * k end
    for i, e in ipairs(q.edges) do
        local up = e.dir == "UP" or e.dir == "RIGHT"
        AR.PaintStretch(q.paint[i], (e.dir == "UP" or e.dir == "DOWN") and "VERTICAL" or "HORIZONTAL", up and deep or near, up and near or deep)
    end
    for _, t in ipairs(q.waves) do t:SetVertexColor(r, g, b, a) end
    for _, t in ipairs(q.crests) do t:SetVertexColor(Up(r, 0.72), Up(g, 0.72), Up(b, 0.72), 0.95) end
    for i = 3, 4 do q.body[i]:SetVertexColor(Up(r, 0.35), Up(g, 0.35), Up(b, 0.35), i == 3 and 0.34 or 0.24) end
    for _, t in ipairs(q.spill) do t:SetVertexColor(r, g, b, q.spilled) end
    for _, t in ipairs(q.halo) do t:SetVertexColor(r, g, b, 1) end
    for _, t in ipairs(q.foam) do t:SetVertexColor(Up(r, 0.88), Up(g, 0.88), Up(b, 0.88), 1) end
end

--------------------------------------------------------------------------
-- The level
--------------------------------------------------------------------------

-- Texture coordinates for a wave strip whose outside faces dir, with u from
-- u0 to u1 along the level.
local function WaveCoord(t, dir, u0, u1)
    if dir == "UP" then t:SetTexCoord(u0, 0, u0, 1, u1, 0, u1, 1)
    elseif dir == "DOWN" then t:SetTexCoord(u0, 1, u0, 0, u1, 1, u1, 0)
    elseif dir == "RIGHT" then t:SetTexCoord(u0, 1, u1, 1, u0, 0, u1, 0)
    else t:SetTexCoord(u0, 0, u1, 0, u0, 1, u1, 1) end
end

-- Which edge of a status bar's fill faces dir: its two corners.
local FACE = {
    UP = { "TOPLEFT", "TOPRIGHT", 0, 1 }, DOWN = { "BOTTOMLEFT", "BOTTOMRIGHT", 0, -1 },
    RIGHT = { "TOPRIGHT", "BOTTOMRIGHT", 1, 0 }, LEFT = { "TOPLEFT", "BOTTOMLEFT", -1, 0 },
}

local BACK = { UP = "DOWN", DOWN = "UP", RIGHT = "LEFT", LEFT = "RIGHT" }

-- Hangs the liquid on the edges of the Reveal status bars, which
-- Bar:LayoutReveal has just laid out.
function Bar:LayoutLiquidLevel()
    local q, cfg, inner = self.liquid, self.config, self.inner
    local vertical, growth = cfg.orientation == "VERTICAL", cfg.growth
    local texA, texB = self.revealBars[1]:GetStatusBarTexture(), self.revealBars[2]:GetStatusBarTexture()
    local ahead, behind = vertical and "UP" or "RIGHT", vertical and "DOWN" or "LEFT"
    local s = q.strip
    local dip = s * DIP
    q.edges = {}
    if growth == "CENTER" then
        q.edges[1], q.edges[2] = { tex = texA, dir = ahead }, { tex = texB, dir = behind }
    else
        q.edges[1] = { tex = texA, dir = growth == "REVERSE" and behind or ahead }
    end
    -- With foam the level can climb a little past the glass, so at full the
    -- whole foam has risen out of sight. No amount is ever read.
    local foot = q.foamed and q.foamed * 0.27 or 0
    if q.foamed and growth ~= "CENTER" then
        local sb, d = self.revealBars[1], q.edges[1].dir
        sb:ClearAllPoints()
        sb:SetPoint("TOPLEFT", inner, "TOPLEFT", d == "LEFT" and -foot or 0, d == "UP" and foot or 0)
        sb:SetPoint("BOTTOMRIGHT", inner, "BOTTOMRIGHT", d == "RIGHT" and foot or 0, d == "DOWN" and -foot or 0)
    end
    -- The body stops a little under the waves.
    local first = q.edges[1].dir
    local function Cut(clip, dip)
        clip:ClearAllPoints()
        if growth == "CENTER" then
            if vertical then
                clip:SetPoint("TOPLEFT", texA, "TOPLEFT", 0, -dip)
                clip:SetPoint("BOTTOMRIGHT", texB, "BOTTOMRIGHT", 0, dip)
            else
                clip:SetPoint("TOPLEFT", texB, "TOPLEFT", dip, 0)
                clip:SetPoint("BOTTOMRIGHT", texA, "BOTTOMRIGHT", -dip, 0)
            end
        elseif first == "UP" then
            clip:SetPoint("BOTTOMLEFT", inner, "BOTTOMLEFT", 0, 0)
            clip:SetPoint("TOPRIGHT", texA, "TOPRIGHT", 0, -dip)
        elseif first == "DOWN" then
            clip:SetPoint("TOPLEFT", inner, "TOPLEFT", 0, 0)
            clip:SetPoint("BOTTOMRIGHT", texA, "BOTTOMRIGHT", 0, dip)
        elseif first == "LEFT" then
            clip:SetPoint("TOPRIGHT", inner, "TOPRIGHT", 0, 0)
            clip:SetPoint("BOTTOMLEFT", texA, "BOTTOMLEFT", dip, 0)
        else
            clip:SetPoint("TOPLEFT", inner, "TOPLEFT", 0, 0)
            clip:SetPoint("BOTTOMRIGHT", texA, "BOTTOMRIGHT", -dip, 0)
        end
    end
    Cut(q.clip, dip)
    Cut(q.inside, dip + foot * 0.5)
    Cut(q.zap, dip * 0.2)
    -- Lays a strip along edge e, reaching out past it and inn under it.
    local function Along(t, e, out, inn)
        t:SetShown(e ~= nil)
        if e then
            local f = FACE[e.dir]
            t:ClearAllPoints()
            if e.dir == "UP" or e.dir == "RIGHT" then
                t:SetPoint(e.dir == "UP" and "TOPLEFT" or "TOPRIGHT", e.tex, f[1], f[3] * out, f[4] * out)
                t:SetPoint(e.dir == "UP" and "BOTTOMRIGHT" or "BOTTOMLEFT", e.tex, f[2], -f[3] * inn, -f[4] * inn)
            elseif e.dir == "DOWN" then
                t:SetPoint("BOTTOMLEFT", e.tex, f[1], 0, -out)
                t:SetPoint("TOPRIGHT", e.tex, f[2], 0, inn)
            else
                t:SetPoint("TOPLEFT", e.tex, f[1], -out, 0)
                t:SetPoint("BOTTOMRIGHT", e.tex, f[2], inn, 0)
            end
        end
    end
    for i = 1, 4 do
        local e = q.edges[math.ceil(i / 2)]
        if q.oneWave and i % 2 == 0 then e = nil end
        Along(q.waves[i], e, s * CREST, s * (1 - CREST))
        Along(q.crests[i], q.crested and e or nil, s * CREST, s * (1 - CREST))
    end
    for i = 1, 2 do
        local e = q.edges[i]
        if q.oneWave then
            -- In a window the light hangs under the surface and fades down
            -- into the sky; the air hides its top.
            Along(q.spill[i], q.spilled > 0 and e or nil, s * CREST, s * 0.6)
        else
            Along(q.spill[i], q.spilled > 0 and e or nil, s * 0.6, s * CREST * 0.5)
        end
        if e then WaveCoord(q.spill[i], q.oneWave and BACK[e.dir] or e.dir, 0, 1) end
        Along(q.foam[i], q.foamed and e or nil, (q.foamed or 0) - foot, foot)
        -- A window's air, from over the waves to the glass's far end.
        local a = q.air[i]
        a:SetShown(q.oneWave == true and e ~= nil)
        if q.oneWave and e then
            local up = s * CREST
            a:ClearAllPoints()
            if e.dir == "UP" then
                a:SetPoint("BOTTOMLEFT", e.tex, "TOPLEFT", 0, up)
                a:SetPoint("TOPRIGHT", inner, "TOPRIGHT", 0, up + 2)
            elseif e.dir == "DOWN" then
                a:SetPoint("TOPLEFT", e.tex, "BOTTOMLEFT", 0, -up)
                a:SetPoint("BOTTOMRIGHT", inner, "BOTTOMRIGHT", 0, -up - 2)
            elseif e.dir == "RIGHT" then
                a:SetPoint("TOPLEFT", e.tex, "TOPRIGHT", up, 0)
                a:SetPoint("BOTTOMRIGHT", inner, "BOTTOMRIGHT", up + 2, 0)
            else
                a:SetPoint("TOPRIGHT", e.tex, "TOPLEFT", -up, 0)
                a:SetPoint("BOTTOMLEFT", inner, "BOTTOMLEFT", -up - 2, 0)
            end
        end
        -- The colors run from the far end (or the middle) to the surface.
        local p = q.paint[i]
        p:SetShown(q.def.plain == true and e ~= nil)
        p:ClearAllPoints()
        if growth ~= "CENTER" then p:SetAllPoints(q.clip)
        elseif vertical then
            p:SetPoint(i == 1 and "TOPLEFT" or "BOTTOMLEFT", q.clip, i == 1 and "TOPLEFT" or "BOTTOMLEFT", 0, 0)
            p:SetPoint(i == 1 and "BOTTOMRIGHT" or "TOPRIGHT", inner, "RIGHT", 0, 0)
        else
            p:SetPoint(i == 1 and "TOPRIGHT" or "TOPLEFT", q.clip, i == 1 and "TOPRIGHT" or "TOPLEFT", 0, 0)
            p:SetPoint(i == 1 and "BOTTOMLEFT" or "BOTTOMRIGHT", inner, "BOTTOM", 0, 0)
        end
    end
    -- Moonlight on the water, blossoms floating on it and moths over it: only
    -- in a glass that fills upward and is big enough to see them in.
    local w, h = q.w, q.h
    local big = first == "UP" and growth ~= "CENTER" and min(w, h) >= 60
    local roomy = big and q.def.grove == true
    q.mixFloat = big and q.mixKind and q.mixKind.float or 0
    for i = 1, q.mixKind and q.mixCount or 0 do
        -- The ones that ride the surface sit over the waves.
        q.mix[i]:SetParent(i <= q.mixFloat and q.top or q.inside)
        q.mix[i]:SetDrawLayer("ARTWORK", i <= q.mixFloat and 5 or 7)
    end
    local art = DIR .. q.def.art
    q.moon:SetShown(roomy)
    if roomy then
        q.moon:SetTexture(art .. "Moonpath")
        q.moon:SetVertexColor(unpack(q.def.moon))
        q.moon:SetSize(w * 0.34, h * 0.42)
    end
    local spots = roomy and q.life and { { 0.29, 0.17, "BlossomA" }, { 0.54, 0.11, "BlossomB" }, { 0.76, 0.13, "BlossomA" } } or {}
    q.floatSpots = spots
    for i, p in ipairs(spots) do
        local t, z = Small(q, q.floats, i, q.top, 5, false, true), min(w, 260) * p[2]
        t:SetTexture(art .. p[3])
        t:SetSize(z, z)
        p.size = z
    end
    HideFrom(q.floats, #spots)
    local n = (q.life and min(w, h) >= 60) and (w * h >= 26000 and 3 or w * h >= 12000 and 2 or 1) or 0
    q.mothCount, q.mothLow = n, roomy
    for i = 1, n do Small(q, q.moths, i, q.over, 4, false, true):SetTexture(art .. "Moth") end
    HideFrom(q.moths, n)
    q.painted = nil
    self:PaintLiquid(AR.BarFillColors(self.config, 1, nil))
    self:StepLiquid()
end

--------------------------------------------------------------------------
-- Movement
--------------------------------------------------------------------------

-- The height of the wave picture's crest at u, in strip heights above the
-- level (the same sum the picture was painted with).
local function CrestAt(u)
    return -(6.0 * sin(TAU * u) + 3.2 * sin(TAU * 2 * u + 1.1) + 1.4 * sin(TAU * 5 * u + 2)) / 128
end

-- Draws everything at its place for this moment. Held still at one moment
-- while the player has the animated fills held still.
function Bar:StepLiquid()
    local q = self.liquid
    if not q or not self.liquidOn or not q.edges then return end
    local still = AV.FillAnimsStill and AV.FillAnimsStill()
    if still and q.drawnFor == "STILL" then return end
    q.drawnFor = still and "STILL" or nil
    local now = still and 4 or (GetTime and GetTime() or 0)
    local t = now * (q.speed or 1)
    local w, h, tile, s = q.w, q.h, q.tile, q.strip
    local tw, th = w / tile, h / tile
    -- The painting rises slowly, the currents and the web cross it.
    local function Slide(tex, u, v, k)
        u, v = u % 1, v % 1
        tex:SetTexCoord(u, u + tw * k, v, v + th * k)
    end
    Slide(q.body[1], 0.03 * sin(t * 0.21), t * 0.022, 1)
    Slide(q.body[2], t * 0.020 + 0.4, 0.7 - t * 0.013, 1)
    Slide(q.body[3], 0.05 * sin(t * 0.3) + t * 0.017, t * 0.040, 1.5)
    Slide(q.body[4], 0.5 - t * 0.024, t * 0.021 + 0.3, 1.2)
    local vertical = self.config.orientation == "VERTICAL"
    local run = (vertical and w or h) / (WAVE_LONG * s)
    for i, tex in ipairs(q.waves) do
        local e = q.edges[math.ceil(i / 2)]
        if e then
            local u = (i % 2 == 1 and t * 0.10 or 0.37 - t * 0.075) % 1
            WaveCoord(tex, e.dir, u, u + run)
            if q.crested then WaveCoord(q.crests[i], e.dir, u, u + run) end
        end
    end
    if q.foamed then
        local long = (vertical and w or h) / (8 * q.foamed)
        for i, e in ipairs(q.edges) do
            local u = (t * 0.02 + i * 0.4) % 1
            WaveCoord(q.foam[i], e.dir, u, u + long)
        end
    end
    if q.glitterOn then
        local gw, gh = w / q.glitterTile, h / q.glitterTile
        for i, tex in ipairs(q.glitter) do
            local u = (i * 0.37 + (i - 2) * 0.012 * t) % 1
            local v = (i * 0.61 + (0.014 + 0.007 * i) * t) % 1
            tex:SetTexCoord(u, u + gw, v, v + gh)
            tex:SetAlpha(tex.share * (0.70 + 0.30 * sin(now * (1.5 + 0.4 * i) + i * 2.1)))
        end
    end
    local edge = q.edges[1].tex
    self:StepLiquidMix(now, edge)
    self:StepLiquidSky(now, still)
    if q.moon:IsShown() then
        q.moon:ClearAllPoints()
        q.moon:SetPoint("TOP", edge, "TOPLEFT", w * 0.64 + 1.5 * sin(t * 1.3), -s * 0.11)
        q.moon:SetAlpha(0.42 + 0.12 * sin(t * 1.7) + 0.06 * sin(t * 3.1))
    end
    for i, p in ipairs(q.floatSpots or {}) do
        local tex, a = q.floats[i], i * 2.1
        local x = w * (p[1] + 0.03 * sin(t * 0.45 + a))
        local u1, u2 = t * 0.10 + x / (WAVE_LONG * s), 0.37 - t * 0.075 + x / (WAVE_LONG * s)
        -- Never read back from the picture: anything hung on the edge has a
        -- hidden size and place.
        local z = p.size
        tex:ClearAllPoints()
        tex:SetPoint("CENTER", edge, "TOPLEFT", x, max(CrestAt(u1), CrestAt(u2)) * s + z * 0.12)
        tex:SetRotation(0.10 * sin(t * 0.9 + a))
    end
    for i = 1, q.mothCount or 0 do
        local tex, m = q.moths[i], q.seed[i]
        local z = max(16, min(50, min(w, h) * 0.17)) * (0.8 + 0.3 * m[5])
        local x = w * (i / (q.mothCount + 1) + 0.16 * sin(t * (0.5 + 0.13 * i) + m[4]))
        local y = 5 * sin(t * 1.3 + m[4] * 2) + h * 0.05 * sin(t * 0.6 + m[4])
        tex:SetSize(z * (0.25 + 0.75 * abs(cos(t * 6 * m[3] + m[4]))), z)
        tex:SetRotation(0.25 * sin(t * 1.1 + m[4]))
        tex:ClearAllPoints()
        if q.mothLow then tex:SetPoint("CENTER", edge, "TOPLEFT", x, z * 0.8 + h * 0.07 * i + y)
        else tex:SetPoint("CENTER", self.inner, "BOTTOMLEFT", x, h * 0.6 + y) end
    end
    for i, tex in ipairs(q.lights) do
        if tex:IsShown() then
            local m = q.seed[i]
            local y = (m[2] + t * 0.045 * m[3]) % 1.1 - 0.05
            tex:ClearAllPoints()
            tex:SetPoint("CENTER", self.inner, "BOTTOMLEFT", w * (m[1] + 0.03 * sin(t * 0.8 * m[3] + m[4])), h * y)
            tex:SetAlpha((0.5 + 0.5 * sin(t * 2.0 * m[3] + m[4])) ^ 1.5 * 0.9)
        end
    end
    for i, tex in ipairs(q.buds) do tex:SetAlpha(0.35 + 0.55 * sin(t * 1.2 + i * 1.7) ^ 2) end
end

-- Moves the mix-ins.
function Bar:StepLiquidMix(t, edge)
    local q = self.liquid
    local k = q.mixKind
    if not k then return end
    local w, h, s, speed = q.w, q.h, q.strip, q.speed or 1
    for i = 1, q.mixCount do
        local tex, m = q.mix[i], q.seed[i]
        local x = w * (0.08 + 0.84 * m[1] + k.sway * sin(t * m[3] + m[4]))
        tex:ClearAllPoints()
        if i <= (q.mixFloat or 0) then
            x = w * (0.34 + 0.32 * (i - 1) + 0.03 * sin(t * 0.4 + m[4]))
            local u = t * speed
            local u1, u2 = u * 0.10 + x / (WAVE_LONG * s), 0.37 - u * 0.075 + x / (WAVE_LONG * s)
            tex:SetPoint("CENTER", edge, "TOPLEFT", x, max(CrestAt(u1), CrestAt(u2)) * s - tex.size * 0.08)
        else
            local y = (m[2] + k.rise * speed * m[3] * t) % 1.24 - 0.12
            if k.rise == 0 then y = 0.06 + 0.44 * m[2] + 0.025 * sin(t * speed + m[4]) end
            tex:SetPoint("CENTER", self.inner, "BOTTOMLEFT", x, h * y)
        end
        local turn = i % 2 == 0 and 1 or -1
        tex:SetRotation((k.spin and m[4] or 0) + turn * (k.spin or 0) * speed * t + (k.rock or 0) * sin(t * speed + m[4]))
        if k.twinkle then tex:SetAlpha((0.5 + 0.5 * sin(t * 3 * m[3] + m[4])) ^ 2) end
    end
end

-- A number from 0 to 1 that is always the same for n and k: which bolt comes
-- next, without keeping a list.
local function Chance(n, k)
    local v = sin(n * 12.9898 + k * 78.233) * 43758.5453
    return v - floor(v)
end

-- Moves a window's sky, and strikes lightning. Held still, the stars are out,
-- one constellation is drawn and there is no lightning.
function Bar:StepLiquidSky(t, still)
    local q = self.liquid
    local w, h = q.w, q.h
    for i, tex in ipairs(q.stars) do
        if tex:IsShown() then
            local m = q.seed[i]
            tex:SetAlpha(0.10 + 0.90 * (0.5 + 0.5 * sin(t * (0.7 + m[3]) + m[4])) ^ 4)
        end
    end
    if q.streaks then
        local every, long = 6.5, 0.8
        local n, at = floor(t / every), (t % every) / long
        if at < 1 and not still then
            -- Down and to the right, about 30 degrees, from a new spot each time.
            local x = w * (-0.05 + 0.45 * Chance(n, 1)) + at * w * 0.75
            local y = h * (0.95 - 0.45 * Chance(n, 2)) - at * w * 0.75 * 0.5
            q.streak:ClearAllPoints()
            q.streak:SetPoint("CENTER", self.inner, "BOTTOMLEFT", x, y)
            q.streak:SetRotation(-0.464)
            q.streak:SetAlpha(sin(math.pi * at))
        else
            q.streak:SetAlpha(0)
        end
    end
    if q.shapeList then
        local n, at = floor(t / SHAPE_TIME), (t % SHAPE_TIME) / SHAPE_TIME
        if still then n, at = 0, 0.5 end
        local name = q.shapeList[n % #q.shapeList + 1]
        if q.shapeShown ~= name then
            q.shapeShown = name
            q.shapes[1]:SetTexture(DIR .. "CN_" .. name .. "Lines")
            q.shapes[2]:SetTexture(DIR .. "CN_" .. name .. "Stars")
        end
        -- The stars first, then the lines between them, then both go. The
        -- chain of a long bar never goes; its lines only dim.
        local out = max(0, min(1, (1 - at) * 7))
        local stars, lines = min(max(0, min(1, at * 6)), out), min(max(0, min(1, (at - 0.18) * 5)), out)
        if #q.shapeList == 1 then stars, lines = 1, 0.55 + 0.45 * sin(t * 0.8) ^ 2 end
        q.shapes[1]:SetAlpha(lines * 0.85)
        q.shapes[2]:SetAlpha(stars * (0.88 + 0.12 * sin(t * 2.2)))
    end
    if q.bolting then
        local every = q.calm and BOLT_CALM or BOLT_EVERY
        for i, tex in ipairs(q.bolts) do
            -- The two take turns, each with twice the time.
            local clock = t / every + (i - 1)
            local n = floor(clock / 2) * 2 + (i - 1)
            local at = (clock % 2) * every
            local pick, chance = floor(Chance(n, 3) * 8), Chance(n, 4)
            local a = 0
            if not still and chance < 0.86 then
                at = at - Chance(n, 5) * every * 0.5
                local power = 0.72 + 0.28 * Chance(n, 6)
                if q.calm then
                    if at > 0 and at < 1.8 then a = 0.55 * power * sin(math.pi * at / 1.8) ^ 2 end
                elseif at > 0 and at < 0.5 then
                    -- One strike that fades: never a flicker, for eyes that
                    -- can't take fast flashes.
                    a = power * (at < 0.09 and 1 or 1 - (at - 0.09) / 0.41)
                end
            end
            if a > 0 and tex.shot ~= n then
                tex.shot = n
                local flip = Chance(n, 7) < 0.5
                if q.boltWide then
                    local v0, v1 = pick / 8, (pick + 1) / 8
                    local u0, u1 = flip and 1 or 0, flip and 0 or 1
                    if h > w then tex:SetTexCoord(u0, v0, u1, v0, u0, v1, u1, v1)
                    else tex:SetTexCoord(u0, v0, u0, v1, u1, v0, u1, v1) end
                else
                    local u, v = (pick % 4) / 4, floor(pick / 4) / 2
                    tex:SetTexCoord(flip and u + 0.25 or u, flip and u or u + 0.25, v, v + 0.5)
                end
            end
            tex:SetAlpha(a)
        end
    end
end
