-- NyxStudio/Modules/SpecHUD/Kit.lua
-- Last updated: December 29, 2026 12:10pm Pacific
--
-- The parts the designed HUDs (one for each spec) are put together from,
-- so each design file (StormGlass.lua, ...) holds only its own idea. Every
-- part is something a player can make in NyxStudio.
--
-- /nyxdesign builds the design for the spec you're on (again);
-- /nyxdesign off takes it away and brings back what it hid. Other trackers
-- and bars are only turned off, never deleted.
--
-- /nyxdesign small, regular or large sets its size; middle, bottom, top,
-- left or right where it starts; always, combat or out when it shows; place
-- opens Move Mode to drag it. The Nyx HUD's guided setup (HUDGuide.lua)
-- offers the same choices. A rebuild keeps them, and where it was dragged.
--
-- State: NyxStudioDB.hudDesigns[character][specID].
-- The cast bar's place is one for the whole character, so a design's place
-- is swapped in on its spec and the character's own place comes back on
-- every other spec (record.castPlace, hudDesigns[character].castHome).

local ADDON_NAME, NS = ...
local AV = NS.AV
local K = { designs = {} }
NS.HUDKit = K

-- Finding spells and buffs by name (Apply.lua uses these too).
local SH = NS.SpecHUD or {}
NS.SpecHUD = SH

-- Returns a known spell's ID by its name, or nil. A name with choices
-- ("Bloodlust / Heroism") tries each.
function SH.SpellIDByName(name)
    if not (C_Spell and type(C_Spell.GetSpellInfo) == "function") then return nil end
    for part in (name .. " / "):gmatch("(.-) / ") do
        local ok, info = pcall(C_Spell.GetSpellInfo, part)
        if ok and type(info) == "table" and type(info.spellID) == "number" then return info.spellID end
    end
    return nil
end

-- Returns the Tracked Buffs entry (cooldownID, spellID, name, place) for a
-- buff name, or nil when the game's Cooldown Manager doesn't have it.
function SH.BuffByName(name)
    local cd = NS.Module and NS:Module("cooldowns")
    local BB = cd and cd.BuffBars
    if not BB then return nil end
    local list = BB.GetBuffStatus(true)
    for part in (name .. " / "):gmatch("(.-) / ") do
        local want = string.lower(part)
        for _, b in ipairs(list) do
            if type(b.name) == "string" and string.lower(b.name) == want then return b end
        end
    end
    return nil
end

K.GOLD, K.AMBER, K.FIRE = { 1, 0.86, 0.5, 1 }, { 1, 0.72, 0.25, 1 }, { 1, 0.33, 0.03, 1 }
K.CAST_PLACE = { "x", "y", "point", "relativePoint", "xFrac", "yFrac", "anchorFrameName", "snapped", "enabled", "showInstant", "instantIconOnly",
    "instantShowConsumables", "instantNamePos", "instantNameSize", "instantNameColor" }

local function Copy(t)
    if type(t) ~= "table" then return t end
    local o = {}
    for k, v in pairs(t) do o[k] = Copy(v) end
    return o
end
K.Copy = Copy

local function Char()
    local db = NS:GetDB()
    db.hudDesigns = db.hudDesigns or {}
    local key = (UnitName("player") or "?") .. "-" .. ((GetNormalizedRealmName and GetNormalizedRealmName()) or GetRealmName() or "?")
    db.hudDesigns[key] = db.hudDesigns[key] or {}
    return db.hudDesigns[key]
end

local function Center(cfg, x, y)
    cfg.point, cfg.relativePoint, cfg.anchorFrameName = "CENTER", "CENTER", nil
    cfg.x, cfg.y, cfg.xFrac, cfg.yFrac = x, y, nil, nil
end

--------------------------------------------------------------------------
-- Parts. h is the HUD being built: h.spec, h.name, h.rec, h.missing.
--------------------------------------------------------------------------

local Part = {}
Part.__index = Part

-- The sizes and places a design can be built in, the same as the Nyx HUD's.
K.SIZES = { SMALL = 0.74, REGULAR = 0.9, LARGE = 1.1 }
K.SIZE_ORDER, K.PLACE_ORDER = { "SMALL", "REGULAR", "LARGE" }, { "MIDDLE", "BOTTOM", "TOP", "LEFT", "RIGHT" }
-- One design can be drawn a little smaller than the rest (spec = share).
-- None needs it since they were pulled together on December 28, 2026.
K.FIT = {}
K.SHOW_ORDER = { "ALWAYS", "IN", "OUT" }
-- A design is one block just under your character: its attacks are about
-- ATTACK_Y from the middle of the screen, and it reaches about REACH to
-- each side and down.
K.ATTACK_Y, K.REACH = -150, { 195, 222 }
function K.PlaceOffset(place, k)
    if place == "MIDDLE" or not K.SIZES then return 0, 0 end
    local w, h = UIParent:GetWidth(), UIParent:GetHeight()
    local x, y = 0, 0
    local HUD = NS:Module("cooldowns").HUD
    if HUD and HUD.PlaceOffset then x, y = HUD.PlaceOffset(place) end
    y = y - K.ATTACK_Y * k
    -- Never off the screen.
    local mx, my = math.max(0, w / 2 - K.REACH[1] * k - 8), math.max(0, h / 2 - K.REACH[2] * k - 8)
    x, y = math.max(-mx, math.min(mx, x)), math.max(-my, math.min(my, y))
    return math.floor(x + 0.5), math.floor(y + 0.5)
end

-- A part's options at the HUD's size and place. Lengths are scaled; x and y
-- are also moved, unless the part sits on another one (o.on).
local LENGTHS = { w = true, h = true, size = true, gap = true, numberSize = true, iconSize = true, number = true, nx = true, ny = true, numberX = true }
local function Lengths(t, k, dx, dy, flat)
    for key, v in pairs(t) do
        if type(v) == "number" then
            if LENGTHS[key] then t[key] = v * k elseif key == "x" then t[key] = v * k + dx elseif key == "y" then t[key] = v * k + dy end
        elseif key == "bar" or key == "lit" then Lengths(v, k, dx, dy)
        elseif key == "flame" then Lengths(v, k, 0, 0)
        elseif key == "spots" and not flat then
            for _, s in ipairs(v) do s[1], s[2] = s[1] * k, s[2] * k end
        elseif key == "list" then
            for _, p in ipairs(v) do
                Lengths(p, k, 0, 0)
                if p.mask then for i = 1, 3 do p.mask[i] = p.mask[i] * k end end
            end
        end
    end
    return t
end
function Part:Fit(o)
    local k = self.k or 1
    o = Copy(o)
    Lengths(o, k, o.on and 0 or self.dx or 0, o.on and 0 or self.dy or 0)
    for _, spots in ipairs(o.layouts or {}) do for _, s in ipairs(spots) do s[1], s[2] = s[1] * k, s[2] * k end end
    return o
end

-- The part everything without a frame of its own hangs on, so all of it
-- moves together in Move Mode. The first bar is best, then a picture, then
-- an icon. (rank, kind, its ID, the place it was built at.)
function Part:Hold(rank, kind, id, x, y)
    local r = self.rec.ref
    if not r or rank < r.rank then self.rec.ref = { rank = rank, kind = kind, id = id, x = x, y = y } end
end
local function RefFrame(rec)
    local r = rec and rec.ref
    if not r then return end
    local b
    if r.kind == "BAR" then local M = NS:Module("resources").BarManager; b = M and M:GetBar(r.id)
    elseif r.kind == "PIECE" then local M = NS:Module("themes").PieceManager; b = M and M:GetPiece(r.id)
    else b = NS:Module("cooldowns").Tracker.GetBar(r.id) end
    return b and b.frame, r
end
-- Puts a frame at x, y of the HUD, wherever the player has dragged it.
local function Hang(box, rec, x, y)
    local f, r = RefFrame(rec)
    box:ClearAllPoints()
    if f then box:SetPoint("CENTER", f, "CENTER", x - r.x, y - r.y) else box:SetPoint("CENTER", UIParent, "CENTER", x, y) end
end
-- How far the player has dragged the HUD from where it was built.
function K.Dragged(rec)
    local f, r = RefFrame(rec)
    if not f then return 0, 0 end
    local ok, dx, dy = pcall(function()
        local x, y = f:GetCenter()
        local ux, uy = UIParent:GetCenter()
        local s = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
        return x * s - ux - r.x, y * s - uy - r.y
    end)
    if not ok or not dx or math.abs(dx) + math.abs(dy) < 2 then return 0, 0 end
    return math.floor(dx + 0.5), math.floor(dy + 0.5)
end

function Part:Rules(combat)
    local show = self.rec and self.rec.show
    return { specs = { [self.spec] = true }, combat = combat and "IN" or (show == "IN" or show == "OUT") and show or nil }
end

-- A glass of liquid: o = { resource, name, x, y, size, liquid, number }.
-- number is the amount's color, drawn in the middle of the glass (numberAt =
-- "START": at its bottom, numberX to the side). half = true for a dome, size
-- wide and flat side down; frame = a key of AR.LIQUID_FRAMES.
function Part:Glass(o)
    o = self:Fit(o)
    local AR = NS:Module("resources")
    local id = AR.NewBar(o.resource)
    local cfg = AR.db.bars[id]
    cfg.name, cfg.loadOn = self.name .. ": " .. o.name, self:Rules()
    cfg.width, cfg.height, cfg.orientation, cfg.growth = o.size, o.half and o.size / 2 or o.size, "VERTICAL", "FORWARD"
    Center(cfg, o.x, o.y)
    self:Hold(1, "BAR", id, o.x, o.y)
    cfg.liquid = Copy(o.liquid)
    cfg.strata = o.strata
    cfg.liquid.shape, cfg.liquid.frameArt = o.half and "HALF" or "ROUND", o.frame
    AR.CleanLiquid(cfg)
    cfg.showText, cfg.showSpark, cfg.sparkEnabled = false, false, false
    if o.from then cfg.fillColor, cfg.fillColor2, cfg.fillBlend, cfg.fillOpacity = Copy(o.from), Copy(o.to), true, 1 end
    local b = AR.FillBadgeDefaults(cfg)
    b.show, b.shape, b.position, b.text, b.textSize, b.size = o.number ~= nil, "TEXT", o.numberAt or "MIDDLE", o.percent and "PERCENT" or "VALUE", "LARGE", o.numberSize or 60 * (self.k or 1)
    b.textColor, b.shiftX = Copy(o.number or { 1, 1, 1, 1 }), o.numberX
    AR.FillConfigDefaults(cfg)
    if AR.Library and AR.Library.Push then pcall(AR.Library.Push, cfg) end
    AR.ApplyConfig(id)
    self.rec.bars[#self.rec.bars + 1] = id
    return id
end

-- A bar. o = { name, resource, x, y, w, h, upright, from, to, edge, liquid,
-- number }.
function Part:Bar(o)
    o = self:Fit(o)
    local AR = NS:Module("resources")
    local id = AR.NewBar(o.resource)
    local cfg = AR.db.bars[id]
    cfg.name, cfg.loadOn = self.name .. ": " .. o.name, self:Rules()
    cfg.width, cfg.height, cfg.orientation, cfg.growth = o.w, o.h, o.upright and "VERTICAL" or "HORIZONTAL", o.growth or "FORWARD"
    Center(cfg, o.x, o.y)
    self:Hold(1, "BAR", id, o.x, o.y)
    cfg.fillColor, cfg.fillColor2, cfg.fillBlend = Copy(o.from), Copy(o.to), true
    cfg.bgColor, cfg.showText = { 0.03, 0.02, 0.04, 0.85 }, false
    if o.edge then cfg.edgeStyle, cfg.edgeSize, cfg.edgeMatch, cfg.edgeColor = "Round", 6, false, Copy(o.edge) end
    if o.liquid then cfg.liquid = Copy(o.liquid); AR.CleanLiquid(cfg); cfg.fillOpacity = 1 end
    if o.number then
        local b = AR.FillBadgeDefaults(cfg)
        b.show, b.shape, b.position, b.text, b.textSize, b.size, b.textColor = true, "TEXT", "MIDDLE", o.percent and "PERCENT" or "VALUE", "LARGE", o.numberSize or 40 * (self.k or 1), Copy(o.number)
    end
    AR.FillConfigDefaults(cfg)
    if AR.Library and AR.Library.Push then pcall(AR.Library.Push, cfg) end
    AR.ApplyConfig(id)
    self.rec.bars[#self.rec.bars + 1] = id
    return id
end

-- One of the game's own bar frames around a bar. o = { art = "Fire", x, y, w,
-- h = the bar's place and size, upright }. The frames are 256 x 64 (64 x 128
-- upright), so a bar much over 215 x 27 (30 x 95) would blur.
local OPEN = { Bamboo = { 30, 220, 19, 43 }, Horde = { 36, 219, 20, 43 }, FancyPanda = { 46, 209, 19, 44 }, MetalGold = { 43, 211, 20, 43 },
    NZoth = { 30, 224, 29, 63 }, Druid = { 46, 220, 20, 40 }, Map = { 22, 228, 17, 51 }, BulletBar = { 39, 216, 23, 40 }, Alliance = { 38, 218, 20, 43 } }
function Part:Frame(o)
    local n = o.upright and { 19, 44, 23, 104 } or OPEN[o.art] or { 35, 220, 20, 43 }
    local W, H = o.upright and 64 or 256, o.upright and 128 or 64
    local kx, ky = (o.w + 2) / (n[2] - n[1]), (o.h + 2) / (n[4] - n[3])
    local cx, cy = (n[1] + n[2]) / 2 - W / 2, H / 2 - (n[3] + n[4]) / 2
    return self:Picture({ name = o.name or "The frame", file = "Interface\\UNITPOWERBARALT\\" .. o.art .. (o.upright and "_Vertical_Frame" or "_Horizontal_Frame"),
        x = o.x - cx * kx, y = o.y - cy * ky, w = W * kx, h = H * ky, strata = "HIGH", level = 1, color = o.color, grey = o.grey })
end

-- Pips, each in its own place. o = { name, resource, set, x, y, size,
-- spots = { { x, y, scale }, ... } }, spots from the group's middle.
function Part:Pips(o)
    o = self:Fit(o)
    local AR, AP = NS:Module("resources"), NS:Module("pips")
    local id = AP.NewGroup(o.resource)
    local cfg = AR.db.bars[id]
    cfg.name, cfg.loadOn = self.name .. ": " .. o.name, self:Rules()
    Center(cfg, o.x, o.y)
    cfg.pipArt = { set = o.set }
    cfg.strata = "HIGH"
    local p = AP.Settings(cfg)
    p.size = o.size
    -- layouts: one list of spots for each number of points a spec can have.
    for _, spots in ipairs(o.layouts or { o.spots }) do
        local list = {}
        for i, s in ipairs(spots) do list[i] = { x = s[1], y = s[2], size = s[3] or 1 } end
        p.layouts[#spots] = list
    end
    AR.FillConfigDefaults(cfg)
    AP.Apply(id)
    self.rec.bars[#self.rec.bars + 1] = id
    return id
end

-- Pictures lit by a buff's stacks, also while the game hides the number:
-- the game itself fills a small bar per picture from n - 1 to n stacks.
-- o = { on = bar id they sit on, or x and y on the screen, spell, count,
-- file or atlas, crop = { left, right, top, bottom } as shares of the file,
-- flipV, icon = a spell whose icon to use, dim = brightness when unlit (0.4), w and h (or size for both), spots = { { x, y, degrees turned to
-- the left or nil, color or nil, painted pip sheet or nil }, ... } }. With
-- a sheet (as "Painted_RuneStoneCircle") the place shows that pip instead.
-- over = the painted pip sheet for a second round of stacks on the same
-- places (overcharge): stack count + 1 is on the first place again.
function Part:Stacks(o)
    o = self:Fit(o)
    self.rec.stacks = self.rec.stacks or {}
    self.rec.stacks[#self.rec.stacks + 1] = Copy(o)
end

-- Several game textures put together into one thing (a hammer, a shore).
-- They sit on a bar and move with it. o = { on = bar id, strata, level,
-- breathe, list = { { file or atlas, x, y, w, h, ... }, ... } }, x and y from
-- the bar's middle. Each can have crop = { left, right, top, bottom } as
-- shares of the file, flip, flipV, quarter (a quarter turn to the left),
-- turn (degrees to the left), color, grey, add, mask = { x, y, size } (only
-- what is inside that circle shows) and z (-8 to 7, higher is in front).
function Part:Cluster(o)
    o = self:Fit(o)
    self.rec.clusters = self.rec.clusters or {}
    self.rec.clusters[#self.rec.clusters + 1] = Copy(o)
end

-- What the player has standing: totems, a warlock's demons, Consecration.
-- One place for each of the game's slots, with its time left; the game
-- draws both, so they work in combat too. An empty slot keeps its place.
-- o = { x, y, spots = { { x, y, size }, ... }, ring = a painted edge's file
-- name, empty = the game atlas for an empty place, or nil }.
function Part:Standing(o)
    o = self:Fit(o)
    for _, s in ipairs(o.spots) do s[3] = s[3] * (self.k or 1) end
    self.rec.standing = o
end

-- A buff or debuff with its time left, by its exact spell ID: the game finds
-- it and counts it down itself, so it works in combat too. o = { spell = its
-- ID or a list of them, unit = "player" (your buffs), "pet" (your
-- buffs on your pet) or "target" (your debuffs on the enemy), x, y, size, ring = a painted edge's file name or
-- nil, square, stacks, ghost = true: the icon stays there, dark, while it's
-- missing, icon = a spell ID whose picture to use, lit = a picture that
-- lights while it's up { file or atlas, x, y, w, h, color, crop, blend },
-- bar = a bar that empties with the time { x, y, w, h, upright, from, to,
-- edge, back = true: its dark back stays } }. Leave size out for a bar alone.
-- On an enemy, the icon glows when it's time to renew.
-- totem = a slot number in place of spell: what the game counts as a totem
-- (Consecration is slot 1), for a bar alone.
-- Your heals on each party member, with their time left. o = { x, y, gap,
-- size, ring, spells = { ID or a list of IDs, ... } side by side over each
-- name }. Shown only for people who are there; alone, only you.
function Part:Friends(o)
    o = self:Fit(o)
    self.rec.friends = Copy(o)
end

function Part:Timed(o)
    o = self:Fit(o)
    self.rec.timed = self.rec.timed or {}
    self.rec.timed[#self.rec.timed + 1] = Copy(o)
end

-- A round picture in a painted ring that only decorates: it isn't a button
-- and shows no time. It sits over the painted bar frames. o = { x, y, size,
-- ring, file, color, flip = mirrored }.
function Part:Emblem(o)
    o = self:Fit(o)
    self.rec.emblems = self.rec.emblems or {}
    self.rec.emblems[#self.rec.emblems + 1] = Copy(o)
end

-- A painted thing that loses one piece for each stack lost, and shows the
-- piece breaking off (made for Bone Shield; the picture, the break and this
-- way of playing it are Femur Bueller's, December 28, 2026). o = { x, y,
-- size, strata, spell, count, steps = pictures of the break, art = the start of its
-- files' names in NyxStudio_ResourceArt }: <art>_Base, <art>_Stack01 to
-- count, and <art>_Break01 to count, each a sheet of 4 x 4.
function Part:Shield(o)
    o = self:Fit(o)
    self.rec.shield = o
end

-- The share of a resource an ability costs, or nil when it's free or
-- unknown just now.
function Part:CostShare(power, spells)
    local most = UnitPowerMax("player", power)
    for _, id in ipairs(spells) do
        local ok, costs = pcall(C_Spell.GetSpellPowerCost, id)
        for _, c in ipairs(ok and type(costs) == "table" and costs or {}) do
            if c.type == power and (c.cost or 0) > 0 and most and most > 0 and c.cost < most then return c.cost / most end
        end
    end
    return nil
end

-- One icon in its own place, or a row or column of them.
-- o = { name, x, y, size, ring, ringColor, round, column, combat, gap }.
function Part:Icons(o)
    local T = NS:Module("cooldowns").Tracker
    local id = T.NewBar()
    if not id then return nil end
    o.gap = o.gap or 6
    o = self:Fit(o)
    self:Hold(3, "ICONS", id, o.x, o.y)
    local cfg = T.GetBar(id).config
    cfg.name, cfg.hudDesign, cfg.loadOn = self.name .. ": " .. o.name, self.key, self:Rules(o.combat)
    cfg.strata = o.strata
    cfg.orientation, cfg.growth, cfg.growFrom, cfg.closeGaps = o.column and "VERTICAL" or "HORIZONTAL", "FORWARD", "CENTER", true
    cfg.iconSize, cfg.iconHeight, cfg.spacing = o.size, 0, o.gap
    cfg.iconShape = o.round and "ROUND" or "SQUARE"
    cfg.showBorder, cfg.showRing, cfg.ringArt = false, true, o.ring
    cfg.ringColor, cfg.ringGlow = Copy(o.ringColor or { 1, 1, 1, 1 }), "NONE"
    cfg.edgeStyle, cfg.showBackdrop, cfg.fillArt, cfg.background = nil, false, nil, "NONE"
    Center(cfg, o.x, o.y)
    cfg.editModePositions = {}
    self.rec.trackers[#self.rec.trackers + 1] = id
    return id, cfg
end

local function Place(id)
    local T = NS:Module("cooldowns").Tracker
    T.ApplyBarConfig(id)
    T.ApplyBarPosition(id)
end

-- A talent can swap an ability for a version of its own that counts as
-- unlearned (Breath of Eons); the tracker wants the one it came from.
local function Learned(id)
    if not id or IsPlayerSpell(id) then return id end
    local base = C_Spell.GetBaseSpell and C_Spell.GetBaseSpell(id) or FindBaseSpellByID and FindBaseSpellByID(id)
    return base and base ~= id and IsPlayerSpell(base) and base or id
end

-- "A / B / C": the first of these the character has learned. The game can
-- find an ability by name that isn't learned, so learned ones win.
local function FirstLearned(names)
    local found
    for part in (names .. " / "):gmatch("(.-) / ") do
        local id = Learned(NS.SpecHUD.SpellIDByName(part))
        if id and IsPlayerSpell(id) then return id end
        found = found or id
    end
    return found
end

-- Abilities, by name or spell ID. loud: glows while it can be pressed;
-- star: the one button not to miss (true, or a color): the Blaze glow and
-- a steady beat for as long as it can be pressed;
-- charges or stacks are written on every icon that has them (K.DressText).
function Part:Spells(o, list)
    local T = NS:Module("cooldowns").Tracker
    local id, cfg = self:Icons(o)
    if not id then return end
    for _, s in ipairs(list) do
        local spellID = type(s) == "number" and Learned(s) or type(s) == "string" and FirstLearned(s) or nil
        local i = spellID and T.AddItem(id, spellID, "SPELL")
        local it = i and cfg.items[i]
        if it then
            it.needUsable, it.greyOnCooldown, it.castAnim = true, true, true
            it.unusableAlpha = 0.65
            K.DressText(it, o.size * (self.k or 1), self.spec)
            it.glow, it.glowLook, it.glowTint, it.glowColor = o.loud == true, "PULSE", true, Copy(K.AMBER)
            it.procGlow, it.procLook = true, "PROC"
            it.bounce, it.bounceStyle, it.bounceWhen = o.loud == true, "REGULAR", "ONCE"
            if o.star then
                it.glow, it.glowLook, it.glowTint, it.glowColor = true, "BLAZE", true, Copy(o.star == true and K.FIRE or o.star)
                it.procLook, it.procTint, it.procColor = "BLAZE", true, Copy(it.glowColor)
                it.glowPower, it.procPower = "HIGH", "HIGH"
                it.bounce, it.bounceWhen = true, "LOOP"
            end
        else
            self.missing[#self.missing + 1] = tostring(s)
        end
    end
    Place(id)
    return id
end

-- Several round attack buttons, each in its own place. o = { ring, { x, y,
-- size, ability, loud = true, star = true, stacks = true, ring = its own,
-- strata }, ... }.
function Part:Buttons(o)
    for _, b in ipairs(o) do
        self:Spells({ name = tostring(type(b[4]) == "number" and C_Spell.GetSpellName(b[4]) or b[4]):gsub(" / .*", ""), x = b[1], y = b[2], size = b[3], round = true,
            ring = b.ring or o.ring, loud = b.loud, star = b.star, stacks = b.stacks, strata = b.strata }, { b[4] })
    end
end

-- The quiet ones, seen only in combat: what keeps you alive on the left,
-- what stops them on the right. o = { x, y, ring, color, keep = names, stop =
-- names, size, row = true for rows in place of columns, round }.
function Part:Quiet(o)
    for side, list in pairs({ [-1] = o.keep, [1] = o.stop }) do
        self:Spells({ name = side < 0 and "Stay alive" or "Stops / Crowd Control", x = side * o.x, y = o.y, size = o.size or 26, ring = o.ring, ringColor = o.color, round = o.round,
            combat = true, column = not o.row, gap = o.gap or 5 }, list)
    end
end

-- The same proc drawn here, for when the game's Cooldown Manager doesn't
-- show it (not in its list, hidden by default, or the whole thing is off).
function Part:StandIn(o, ids)
    local f = self:Fit(o)
    return { spell = ids, icon = ids[1], x = f.x, y = f.y, size = f.size, ring = o.ring, square = not o.round, stacks = o.stacks, proc = true,
        lit = o.glow and { file = "Interface\\Cooldown\\star4", x = f.x, y = f.y, w = f.size * 2.1, h = f.size * 2.1, color = Copy(o.glow) } or nil }
end

-- A proc, by name or spell ID: seen only while it's up. o adds glow (a
-- color) and stacks.
function Part:Proc(o, buff)
    local cd = NS:Module("cooldowns")
    local T, BB = cd.Tracker, cd.BuffBars
    -- By ID first: several buffs can share one name (the hunter's pack).
    local b
    if type(buff) == "number" then
        for _, e in ipairs(BB.GetBuffStatus(true)) do
            local ok, info = pcall(C_CooldownViewer.GetCooldownViewerCooldownInfo, e.cooldownID)
            if e.spellID == buff or ok and info and info.spellID == buff then b = e break end
        end
        local id = buff
        buff = C_Spell.GetSpellName(buff) or tostring(buff)
        b = b or NS.SpecHUD.BuffByName(buff)
        if not b then
            self.rec.timed = self.rec.timed or {}
            self.rec.timed[#self.rec.timed + 1] = self:StandIn(o, { id })
            return
        end
    end
    b = b or NS.SpecHUD.BuffByName(buff)
    if not b then self.missing[#self.missing + 1] = buff return end
    o.name = o.name or buff
    local id, cfg = self:Icons(o)
    if not id then return end
    local i = T.AddItem(id, b.spellID, "BUFF")
    local it = i and cfg.items[i]
    if it then
        it.cdmID, it.auraUnit, it.auraName, it.hideOnCooldown = b.cooldownID, "player", nil, true
        it.glow, it.glowLook, it.glowTint, it.glowColor = o.glow ~= nil, "PULSE", true, Copy(o.glow or K.AMBER)
        it.bounce, it.bounceStyle, it.bounceWhen = true, "EXTRA", "ONCE"
        K.DressText(it, o.size * (self.k or 1), self.spec)
        self.rec.procs = self.rec.procs or {}
        self.rec.procs[id] = b.cooldownID
        local ok, info = pcall(C_CooldownViewer.GetCooldownViewerCooldownInfo, b.cooldownID)
        local ids = { b.spellID }
        if ok and info then
            ids[#ids + 1] = info.spellID
            ids[#ids + 1] = info.overrideSpellID
            for _, v in ipairs(info.linkedSpellIDs or {}) do ids[#ids + 1] = v end
        end
        self.rec.standIns = self.rec.standIns or {}
        self.rec.standIns[id] = self:StandIn(o, ids)
    end
    Place(id)
    return id
end

-- A picture. o = { name, file or atlas, x, y, w, h, alpha, color, add,
-- level, breathe, crop = { left, right, top, bottom } as shares of the file,
-- flip, grey (its own colors drained, so color tints it evenly) }.
-- breathe: { low, high, seconds }, a slow swell of its brightness.
function Part:Picture(o)
    o = self:Fit(o)
    local T = NS:Module("themes")
    local p = T.NewPiece()
    local cfg = p.config
    cfg.name, cfg.loadOn = self.name .. ": " .. o.name, self:Rules()
    Center(cfg, o.x, o.y)
    self:Hold(2, "PIECE", p.id, o.x, o.y)
    cfg.width, cfg.height, cfg.alpha = o.w, o.h, o.alpha or 1
    cfg.color = Copy(o.color or { 1, 1, 1, 1 })
    cfg.blendMode = o.add and "ADD" or "BLEND"
    cfg.strata, cfg.frameLevel, cfg.rotation = o.strata or "BACKGROUND", o.level or 0, o.turn or 0
    cfg.source.kind, cfg.source.value = o.atlas and "ATLAS" or "TEXTURE", o.atlas or o.file
    cfg.source.texCoords = Copy(o.crop or { 0, 1, 0, 1 })
    cfg.flipH, cfg.greyscale = o.flip == true, o.grey == true
    p:ApplyAll()
    self.rec.pieces[#self.rec.pieces + 1] = p.id
    if o.breathe then self.rec.breathe = self.rec.breathe or {}; self.rec.breathe[p.id] = Copy(o.breathe) end
    return p
end

-- The cast bar of a designed HUD. All of them start from the "Monk" and
-- "Lightning" bar style: the fill opens from the
-- middle, bright to deep, with the icon in its ring at the center, two thick
-- sparks, and either a 3D effect or one of NyxStudio's painted fills (with
-- its own dark painting behind it) that shows as the cast goes. Each spec
-- has its own colors, effect or painting, ring and border.
-- CAST_MODELS: file, scale, right, up, yaw, pitch, solid. right and up are
-- shares of a bar of CAST_SHAPE, the size the effects were framed at.
local CAST_SHAPE = { 455, 20 }
local CAST_MODELS = {
    LIGHTNING = { 6211619, 2.64, 0.081, -1.845, -44, 0, 1 },
    WATER = { 405297, 4.3, -0.05, 0, 0, -90, 1 },
    WIND = { 605795, 4.55, 0, 0, 0, 0, 1 },
    JADESEA = { 915803, 3, 0, 0, 0, 0, 1 },
    FROST = { 1381667, 2, 0, 0, 90, 0, 0.8 },
    SUN = { 1032585, 3, 0, 0, 0, 0, 1 },
    HOPE = { 1334018, 2, 0, 0, 90, 0, 0.7 },
    GROVE = { 1453148, 3, 0, 0, 0, 0, 1 },
    MOSS = { 3522396, 3, 0, 0, 0, 0, 1 },
    DRAGON = { 4630594, 1.64, 0.008, 3.505, 0, 0, 1 },
    DREAM = { 4334639, 1.5, 0, 0, 90, 0, 0.5 },
}
-- Each spec: effect (capitals) or painted fill, the middle's color, the ends' color, border color,
-- ring, border.
K.CASTS = {
    -- Death Knight
    [250] = { "ReapersArc", { 1, 0.62, 0.5, 1 }, { 0.62, 0.02, 0.06, 1 }, { 0.72, 0.42, 0.36, 1 }, "PaintEmber", "Cut" },
    [251] = { "NorthernLights", { 0.86, 0.97, 1, 1 }, { 0.1, 0.42, 0.9, 1 }, { 0.55, 0.74, 0.9, 1 }, "PaintFrost", "Cut" },
    [252] = { "FelFire", { 0.86, 1, 0.66, 1 }, { 0.16, 0.55, 0.1, 1 }, { 0.42, 0.58, 0.38, 1 }, "PaintMossyStone", "Cut" },
    -- Demon Hunter
    [577] = { "DemonSigils", { 0.92, 1, 0.7, 1 }, { 0.24, 0.66, 0.06, 1 }, { 0.46, 0.62, 0.34, 1 }, "PaintShadowIron", "Cut" },
    [581] = { "LivingFlame", { 1, 0.84, 0.5, 1 }, { 0.78, 0.24, 0.04, 1 }, { 0.66, 0.4, 0.26, 1 }, "PaintEmber", "Bevel" },
    [1480] = { "MidnightSmoke", { 0.95, 0.7, 1, 1 }, { 0.4, 0.2, 0.9, 1 }, { 0.42, 0.34, 0.6, 1 }, "PaintObsidian", "Round" },
    -- Druid
    [102] = { "MoonPhases", { 0.92, 0.95, 1, 1 }, { 0.26, 0.32, 0.92, 1 }, { 0.6, 0.65, 0.85, 1 }, "PaintStarryNight", "Cut" },
    [103] = { "WildRake", { 1, 0.86, 0.5, 1 }, { 0.72, 0.34, 0.06, 1 }, { 0.6, 0.48, 0.3, 1 }, "PaintBranches", "Bracket" },
    [104] = { "MOSS", { 0.86, 1, 0.66, 1 }, { 0.22, 0.5, 0.16, 1 }, { 0.5, 0.56, 0.4, 1 }, "PaintMossyStone", "Bracket" },
    [105] = { "BloomingVine", { 0.86, 1, 0.72, 1 }, { 0.14, 0.6, 0.26, 1 }, { 0.52, 0.62, 0.38, 1 }, "PaintBranches", "Bracket" },
    -- Evoker
    [1467] = { "DRAGON", { 1, 0.76, 0.5, 1 }, { 0.3, 0.42, 0.95, 1 }, { 0.6, 0.46, 0.44, 1 }, "PaintEmber", "Cut" },
    [1468] = { "DREAM", { 0.82, 1, 0.8, 1 }, { 0.06, 0.56, 0.36, 1 }, { 0.4, 0.62, 0.46, 1 }, "PaintVines", "Round" },
    [1473] = { "ClockworkSands", { 1, 0.93, 0.62, 1 }, { 0.72, 0.42, 0.08, 1 }, { 0.62, 0.5, 0.28, 1 }, "PaintGold", "Bevel" },
    -- Hunter
    [253] = { "WildRake", { 1, 0.86, 0.52, 1 }, { 0.76, 0.3, 0.05, 1 }, { 0.66, 0.52, 0.32, 1 }, "PaintFeathers", "Bracket" },
    [254] = { "GROVE", { 0.9, 1, 0.66, 1 }, { 0.24, 0.58, 0.16, 1 }, { 0.6, 0.56, 0.44, 1 }, "PaintShadowIron", "Bracket" },
    [255] = { "Earthshaker", { 1, 0.8, 0.46, 1 }, { 0.7, 0.26, 0.06, 1 }, { 0.62, 0.5, 0.32, 1 }, "PaintFeathers", "Bracket" },
    -- Mage
    [62] = { "Galaxies", { 0.98, 0.84, 1, 1 }, { 0.42, 0.16, 0.88, 1 }, { 0.6, 0.48, 0.85, 1 }, "PaintStarryNight", "Gem" },
    [63] = { "LivingFlame", { 1, 0.9, 0.56, 1 }, { 0.86, 0.2, 0.03, 1 }, { 0.78, 0.48, 0.28, 1 }, "PaintEmber", "Round" },
    [64] = { "FROST", { 0.9, 0.98, 1, 1 }, { 0.1, 0.42, 0.9, 1 }, { 0.55, 0.74, 0.9, 1 }, "PaintFrost", "Cut" },
    -- Monk
    [268] = { "ToxicBrew", { 1, 0.94, 0.66, 1 }, { 0.2, 0.55, 0.28, 1 }, { 0.6, 0.46, 0.28, 1 }, "PaintVines", "Bevel" },
    [269] = { "WIND", { 0.9, 1, 0.86, 1 }, { 0.04, 0.6, 0.45, 1 }, { 0.66, 0.6, 0.4, 1 }, "PaintVines", "Double" },
    [270] = { "JADESEA", { 0.84, 1, 0.94, 1 }, { 0.03, 0.52, 0.5, 1 }, { 0.36, 0.62, 0.52, 1 }, "PaintVines", "Round" },
    -- Paladin
    [65] = { "Dawnbreak", { 1, 0.97, 0.78, 1 }, { 0.86, 0.56, 0.12, 1 }, { 0.72, 0.6, 0.34, 1 }, "PaintGold", "Gem" },
    [66] = { "SUN", { 1, 0.94, 0.7, 1 }, { 0.78, 0.46, 0.1, 1 }, { 0.72, 0.6, 0.34, 1 }, "PaintGold", "Cut" },
    [70] = { "HOPE", { 1, 0.92, 0.6, 1 }, { 0.78, 0.38, 0.06, 1 }, { 0.7, 0.52, 0.28, 1 }, "PaintGold", "Double" },
    -- Priest
    [256] = { "SUN", { 1, 0.95, 0.74, 1 }, { 0.46, 0.28, 0.82, 1 }, { 0.62, 0.62, 0.72, 1 }, "PaintStone", "Line" },
    [257] = { "HOPE", { 1, 0.98, 0.82, 1 }, { 0.88, 0.56, 0.14, 1 }, { 0.8, 0.62, 0.34, 1 }, "PaintGold", "Double" },
    [258] = { "VoidGrasp", { 0.96, 0.76, 1, 1 }, { 0.42, 0.1, 0.7, 1 }, { 0.54, 0.4, 0.72, 1 }, "PaintObsidian", "Cut" },
    -- Rogue
    [259] = { "ToxicBrew", { 0.9, 1, 0.6, 1 }, { 0.2, 0.5, 0.08, 1 }, { 0.42, 0.58, 0.42, 1 }, "PaintObsidian", "Cut" },
    [260] = { "SUN", { 1, 0.9, 0.52, 1 }, { 0.72, 0.36, 0.06, 1 }, { 0.64, 0.5, 0.3, 1 }, "PaintGold", "Round" },
    [261] = { "MidnightSmoke", { 0.9, 0.8, 1, 1 }, { 0.34, 0.18, 0.62, 1 }, { 0.44, 0.46, 0.7, 1 }, "PaintMoon", "Line" },
    -- Shaman
    [262] = { "LIGHTNING", { 0.91, 0.97, 1, 1 }, { 0.12, 0.42, 1, 1 }, { 0.47, 0.63, 0.8, 1 }, "PaintStorm", "Cut" },
    [263] = { "ThunderPeaks", { 0.91, 0.97, 1, 1 }, { 0.16, 0.36, 0.95, 1 }, { 0.47, 0.55, 0.74, 1 }, "PaintStorm", "Bevel" },
    [264] = { "WATER", { 0.86, 1, 0.98, 1 }, { 0.03, 0.45, 0.62, 1 }, { 0.42, 0.66, 0.72, 1 }, "PaintStorm", "Round" },
    -- Warlock
    [265] = { "SoulStream", { 0.88, 0.76, 1, 1 }, { 0.34, 0.12, 0.56, 1 }, { 0.55, 0.42, 0.7, 1 }, "PaintObsidian", "Cut" },
    [266] = { "TrickstersFan", { 0.86, 0.68, 1, 1 }, { 0.38, 0.1, 0.76, 1 }, { 0.6, 0.45, 0.82, 1 }, "PaintObsidian", "Cut" },
    [267] = { "ChaosStorm", { 1, 0.88, 0.5, 1 }, { 0.8, 0.18, 0.03, 1 }, { 0.7, 0.44, 0.26, 1 }, "PaintEmber", "Bevel" },
    -- Warrior
    [71] = { "WitheringAsh", { 1, 0.9, 0.6, 1 }, { 0.76, 0.24, 0.04, 1 }, { 0.6, 0.58, 0.56, 1 }, "PaintShadowIron", "Bevel" },
    [72] = { "CrimsonFlurry", { 1, 0.6, 0.42, 1 }, { 0.66, 0.04, 0.04, 1 }, { 0.72, 0.34, 0.28, 1 }, "PaintEmber", "Bevel" },
    [73] = { "Earthshaker", { 1, 0.88, 0.6, 1 }, { 0.66, 0.2, 0.08, 1 }, { 0.6, 0.6, 0.64, 1 }, "PaintStone", "Bevel" },
}

-- One of NyxStudio's paintings as an art setting, or nil: field is "nyxAnim"
-- (an animated fill) or "nyxBack" (its dark background).
local function Painting(field, name)
    for _, p in ipairs(AV.ArtPresets or {}) do
        if p[field] == name then
            local a = AV.CreateDefaultArtLayerConfig()
            a.kind, a.value, a.nativeWidth, a.nativeHeight, a.fitMode = p.kind, p.value, p.width, p.height, "FILL"
            return a
        end
    end
    return nil
end

-- The look of spec's cast bar at a width and height. iconSize and bare (no
-- border or dark back, for a bar inside a frame of its own) can be left out.
function K.CastLook(spec, w, h, iconSize, bare)
    local AC, s = NS:Module("castbar"), K.CASTS[spec]
    local look = AV.SnapshotLook("castbar", AC.CreateDefaultCastBarConfig())
    look.width, look.height, look.orientation, look.growth = w, h, "HORIZONTAL", "CENTER"
    look.channelCenterMode = "SHRINK"
    look.showIcon, look.iconShape, look.iconPosition, look.castIconSize = true, "ROUND", "MIDDLE", iconSize or h * 1.85
    look.showRing, look.ringArt, look.ringMatch, look.ringColor = true, s[5], false, { 1, 1, 1, 1 }
    look.showBorder, look.ringGlow = false, "NONE"
    look.showSpellName, look.showTime, look.showLag = true, true, false
    look.sparkEnabled, look.sparkShowMode, look.sparkSize, look.spark2Size = true, "ALWAYS", "THICK", "THICK"
    look.sparkColor, look.spark2Color = Copy(s[2]), Copy(s[2])
    look.shakeOnInterrupt = true
    look.fillColor, look.fillColor2, look.fillBlend, look.fillOpacity = Copy(s[2]), Copy(s[3]), true, 1
    look.fillArt, look.artLayer, look.backing = Painting("nyxAnim", s[1]), Painting("nyxBack", s[1]), nil
    look.bgColor = { s[3][1] * 0.12, s[3][2] * 0.12, s[3][3] * 0.12, bare and 0 or 0.7 }
    if bare then look.edgeStyle = nil else look.edgeStyle, look.edgeSize, look.edgeMatch, look.edgeColor = s[6], 8, false, Copy(s[4]) end
    if bare then look.artLayer = nil end
    local m = CAST_MODELS[s[1]]
    if not m then
        look.fillArtFill = "REVEAL"
        return look
    end
    -- The effect keeps the place it was framed at on a bar of another shape.
    look.model = { kind = "FILEID", id = m[1], scale = m[2], offsetX = m[3], offsetY = m[4] * (w / CAST_SHAPE[1]) / (h / CAST_SHAPE[2]), yaw = m[5], pitch = m[6], roll = 0,
        cameraDistance = 3, fov = 60, alpha = m[7], desaturate = false, loop = true, fillMode = "REVEAL" }
    return look
end

--------------------------------------------------------------------------
-- Text on the icons: the seconds left in the
-- middle, the stacks or charges always in the bottom right corner. The time
-- wears a light tint of the HUD's own color, the stacks its opposite on the
-- color wheel, light enough to read over any icon.
--------------------------------------------------------------------------

local function Luma(r, g, b) return 0.2126 * r ^ 2.2 + 0.7152 * g ^ 2.2 + 0.0722 * b ^ 2.2 end
local function HSV(h, s, v)
    local function part(n)
        local k = (n + h * 6) % 6
        return v - v * s * math.max(0, math.min(k, 4 - k, 1))
    end
    return part(5), part(3), part(1)
end
-- Returns the time's color and the stacks' color for spec.
function K.TextColors(spec)
    local s = spec and K.CASTS[spec]
    if not s then return Copy(K.GOLD), { 1, 1, 1, 1 } end
    -- The time: lightened until it reads.
    local t = Copy(s[2])
    while Luma(t[1], t[2], t[3]) < 0.62 do for i = 1, 3 do t[i] = t[i] + (1 - t[i]) * 0.1 end end
    -- The stacks: the opposite of the HUD's deep color.
    local r, g, b = s[3][1], s[3][2], s[3][3]
    local hi, lo = math.max(r, g, b), math.min(r, g, b)
    local h = 0
    if hi > lo then
        if hi == r then h = ((g - b) / (hi - lo)) % 6 elseif hi == g then h = (b - r) / (hi - lo) + 2 else h = (r - g) / (hi - lo) + 4 end
    end
    h = (h / 6 + 0.5) % 1
    local sat, x, y, z = 0.75, nil, nil, nil
    repeat x, y, z = HSV(h, sat, 1); sat = sat - 0.02 until Luma(x, y, z) >= 0.6 or sat <= 0
    return t, { x, y, z, 1 }
end
-- The text's height on an icon of this size: the time, then the stacks.
function K.TextSizes(size)
    return math.max(11, math.min(21, size * 0.43)), math.max(size < 24 and 11 or 13, math.min(20, size * 0.42))
end
-- Both texts of a tracker's icon.
function K.DressText(it, size, spec)
    local time, stack = K.TextColors(spec)
    local th, sh = K.TextSizes(size)
    local _, base = NumberFontNormal:GetFont()
    base = tonumber(base) or 14
    it.showDuration, it.timeUnder, it.timePos = true, 0, "CENTER"
    it.timeScale, it.timeColor, it.timeOutline = th / base, time, "THICKOUTLINE"
    -- Nothing is written for an ability without charges or a single stack.
    it.showStacks, it.stackPos = true, "BOTTOMRIGHT"
    it.stackScale, it.stackColor, it.stackOutline = sh / base, stack, "THICKOUTLINE"
end

-- The cast bar on this spec. o = { x, y, w, h, iconSize, bare }.
function Part:CastBar(o)
    o = self:Fit(o)
    local AC = NS:Module("castbar")
    local Ap, char, db = AC.Appearances, Char(), AC.db
    if not char.castHome then
        char.castHome = {}
        for _, k in ipairs(K.CAST_PLACE) do char.castHome[k] = Copy(db[k]) end
    end
    local look = K.CastLook(self.spec, o.w, o.h, o.iconSize, o.bare)
    -- A bar of its own, used by this spec while the HUD is on.
    self.rec.castWas = Ap.BorrowSpec(self.spec, look, self.name)
    -- Instant casts: the icon alone, in the same ring in the middle of the
    -- bar's place, and the name under it, where nothing else is (beside it
    -- when the bar sits inside a frame of its own).
    self.rec.castPlace = { enabled = true, point = "CENTER", relativePoint = "CENTER", x = o.x, y = o.y, showInstant = true,
        instantIconOnly = true, instantShowConsumables = db.instantShowConsumables, instantNamePos = o.bare and "RIGHT" or "BELOW",
        instantNameSize = math.max(11, math.floor(12 * (self.k or 1) + 0.5)), instantNameColor = (K.TextColors(self.spec)) }
end

--------------------------------------------------------------------------
-- Stacks on the screen (made again at each login)
--------------------------------------------------------------------------

K.live = {}
function K.ShowStacks()
    if InCombatLockdown() then return end
    for _, b in ipairs(K.live) do b:Hide() end
    K.live = {}
    local rec = Char()[AV.CurrentSpecID() or 0]
    local AR = NS:Module("resources")
    if not (C_XMLUtil and C_XMLUtil.GetTemplateInfo and C_XMLUtil.GetTemplateInfo("CustomAuraContainerTemplate")) then return end
    for _, o in ipairs(type(rec) == "table" and rec.stacks or {}) do
        local bar = o.on and AR.BarManager and AR.BarManager:GetBar(o.on)
        local host = bar and bar.frame or not o.on and UIParent
        if host then
            local W, H = o.w or o.size, o.h or o.size
            local box = CreateFrame("Frame", nil, host)
            if o.on then
                box:SetAllPoints(host)
                box:SetFrameLevel(host:GetFrameLevel() + 12)
            else
                box:SetSize(10, 10)
                Hang(box, rec, o.x or 0, o.y or 0)
                box:SetFrameStrata("MEDIUM")
            end
            -- cell: 30 the empty pip on a painted sheet, 31 the full one.
            local function Dress(tex, n, cell, over)
                local sheet = over or o.spots[n][5]
                if sheet then
                    tex:SetTexture(AR.PipSheetPath("NyxFlip_" .. sheet))
                    local col, row = cell % 8, math.floor(cell / 8)
                    tex:SetTexCoord(col / 8, (col + 1) / 8, row / 4, (row + 1) / 4)
                elseif o.atlas then
                    tex:SetAtlas(o.atlas, false)
                else
                    tex:SetTexture(o.icon and C_Spell.GetSpellTexture(o.icon) or o.file)
                    local c = o.crop or o.icon and { 0.07, 0.93, 0.07, 0.93 } or { 0, 1, 0, 1 }
                    tex:SetTexCoord(c[1], c[2], o.flipV and c[4] or c[3], o.flipV and c[3] or c[4])
                end
                tex:SetSize(W, H)
                if o.spots[n][3] then tex:SetRotation(math.rad(o.spots[n][3])) end
            end
            K.live[#K.live + 1] = box
            local ok, err = pcall(function()
                local c = CreateFrame("AuraContainer", nil, box, "CustomAuraContainerTemplate")
                c:SetAllPoints(box)
                -- One place for one stack. past = 0 for the first round of
                -- stacks, o.count for the second, drawn over the first.
                local function Slot(n, past)
                    local x, y = o.spots[n][1], o.spots[n][2]
                    c:AddAuraSlot((past > 0 and "nyxover" or "nyx") .. n, "HELPFUL|PLAYER", {
                        candidateFilters = { includeSpellIDs = { [o.spell] = true } },
                        initializeFrame = function(button)
                            button:SetSize(W, H)
                            button:SetPoint("CENTER", box, "CENTER", x, y)
                            if button.SetMouseMotionEnabled then button:SetMouseMotionEnabled(false) end
                            local sb = CreateFrame("StatusBar", nil, button)
                            sb:SetAllPoints(button)
                            sb:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
                            sb:SetStatusBarColor(1, 1, 1, 0)
                            -- The bar itself is never seen: the lit picture
                            -- sits in a window as big as the bar's fill.
                            -- No scripts on the bar, or the game can't
                            -- show it with a hidden number.
                            local fill = sb:GetStatusBarTexture()
                            local clip = CreateFrame("Frame", nil, sb)
                            clip:SetPoint("TOPLEFT", fill, "TOPLEFT")
                            clip:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT")
                            clip:SetClipsChildren(true)
                            clip:SetFrameLevel(box:GetFrameLevel() + (past > 0 and 8 or 4))
                            -- Added over the dark one, so a lit bone is
                            -- brighter than the picture alone.
                            for pass = 1, (o.spots[n][5] or o.icon) and 1 or 2 do
                                local lit = clip:CreateTexture(nil, "ARTWORK", nil, pass)
                                Dress(lit, n, AR.FLIP_LIT_CELL, past > 0 and o.over)
                                local tint = o.spots[n][4]
                                if tint then lit:SetVertexColor(tint[1], tint[2], tint[3]) end
                                lit:SetPoint("CENTER", button, "CENTER")
                                lit:SetBlendMode(pass == 1 and "BLEND" or "ADD")
                            end
                            button:SetApplicationBar(sb, { minApplications = past + n - 1, maxApplications = past + n })
                        end,
                    })
                end
                for n = 1, o.count do
                    local x, y = o.spots[n][1], o.spots[n][2]
                    local dim = box:CreateTexture(nil, "BACKGROUND")
                    dim:SetPoint("CENTER", box, "CENTER", x, y)
                    Dress(dim, n, AR.FLIP_UNLIT_CELL)
                    if not o.spots[n][5] then local v = o.dim or 0.4; dim:SetVertexColor(v, v, v, 0.9); if o.icon then dim:SetDesaturated(true) end end
                    Slot(n, 0)
                    if o.over then Slot(n, o.count) end
                end
                c:SetEnabled(true)
                c:SetUnit("player")
                c:UpdateAllAuras()
            end)
            if not ok and not K.toldStacks then K.toldStacks = true; NS.Print("The stacks can't be shown: " .. tostring(err)) end
        end
    end
end

--------------------------------------------------------------------------
-- Clusters on the screen (made again at each login)
--------------------------------------------------------------------------

local CIRCLE = "Interface\\CharacterFrame\\TempPortraitAlphaMask"

local function PaintClusterPart(box, p)
    local tex = box:CreateTexture(nil, "ARTWORK", nil, p.z or 0)
    tex:SetSize(p.w, p.h)
    tex:SetPoint("CENTER", box, "CENTER", p.x, p.y)
    if p.atlas then
        tex:SetAtlas(p.atlas, false)
    else
        tex:SetTexture(p.file)
        local c = p.crop or { 0, 1, 0, 1 }
        local l, r, t, b = c[1], c[2], c[3], c[4]
        if p.flip then l, r = r, l end
        if p.flipV then t, b = b, t end
        if p.quarter then
            tex:SetTexCoord(r, t, l, t, r, b, l, b)
        else
            tex:SetTexCoord(l, r, t, b)
        end
    end
    if p.turn then
        -- The corners themselves are moved, so the picture keeps its shape.
        local a = math.rad(p.turn)
        local cos, sin, hw, hh = math.cos(a), math.sin(a), p.w / 2, p.h / 2
        for i, s in ipairs({ { -1, 1 }, { -1, -1 }, { 1, 1 }, { 1, -1 } }) do
            local x, y = s[1] * hw, s[2] * hh
            tex:SetVertexOffset(i, x * cos - y * sin - x, x * sin + y * cos - y)
        end
    end
    if p.grey then tex:SetDesaturated(true) end
    if p.color then tex:SetVertexColor(p.color[1], p.color[2], p.color[3], p.color[4] or 1) end
    tex:SetBlendMode(p.add and "ADD" or "BLEND")
    if p.mask then
        local m = box:CreateMaskTexture()
        m:SetTexture(CIRCLE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        m:SetSize(p.mask[3], p.mask[3])
        m:SetPoint("CENTER", box, "CENTER", p.mask[1], p.mask[2])
        tex:AddMaskTexture(m)
    end
end

K.clusters = {}
function K.ShowClusters()
    for _, b in ipairs(K.clusters) do b:Hide() end
    K.clusters = {}
    local rec = Char()[AV.CurrentSpecID() or 0]
    local AR = NS:Module("resources")
    for _, o in ipairs(type(rec) == "table" and rec.clusters or {}) do
        local bar = AR.BarManager and AR.BarManager:GetBar(o.on)
        local host = bar and bar.frame
        if host then
            local box = CreateFrame("Frame", nil, host)
            box:SetSize(10, 10)
            box:SetPoint("CENTER", host, "CENTER", 0, 0)
            box:SetFrameStrata(o.strata or "LOW")
            box:SetFrameLevel(o.level or 1)
            box.nyxBreathe = o.breathe
            K.clusters[#K.clusters + 1] = box
            for _, p in ipairs(o.list) do
                local ok, err = pcall(PaintClusterPart, box, p)
                if not ok and not K.toldClusters then K.toldClusters = true; NS.Print("A picture can't be shown: " .. tostring(err)) end
            end
        end
    end
end

--------------------------------------------------------------------------
-- Totems and demons on the screen (made again at each login)
--------------------------------------------------------------------------

local EDGES = "Interface\\AddOns\\NyxStudio\\Media\\Edges\\NyxEdge_"
local ROUND = "Interface\\CharacterFrame\\TempPortraitAlphaMask"

local function UpdateSlot(i)
    local b = K.posts and K.posts[i]
    if not b then return end
    local ok, _, _, _, _, icon = pcall(GetTotemInfo, i)
    local dOK, left
    if GetTotemDuration then dOK, left = pcall(GetTotemDuration, i) end
    local up = dOK and left ~= nil
    b.on:SetShown(up)
    b.empty:SetShown(not up)
    if up then
        if ok then pcall(b.icon.SetTexture, b.icon, icon) end
        if b.cd.SetCooldownFromDurationObject then pcall(b.cd.SetCooldownFromDurationObject, b.cd, left) end
    else
        b.cd:Clear()
    end
end

function K.ShowStanding()
    if K.stand then K.stand:Hide() end
    K.stand, K.posts = nil, nil
    local rec = Char()[AV.CurrentSpecID() or 0]
    local o = type(rec) == "table" and rec.standing
    if not o then return end
    local box = CreateFrame("Frame", "NyxStudioStanding", UIParent)
    box:SetSize(10, 10)
    Hang(box, rec, o.x, o.y)
    box:SetFrameStrata("MEDIUM")
    K.stand, K.posts = box, {}
    for i, s in ipairs(o.spots) do
        local b = CreateFrame("Frame", nil, box)
        b:SetSize(s[3], s[3])
        b:SetPoint("CENTER", box, "CENTER", s[1], s[2])
        b.empty = b:CreateTexture(nil, "BACKGROUND")
        b.empty:SetAllPoints()
        if o.empty then b.empty:SetAtlas(o.empty, false) end
        b.on = CreateFrame("Frame", nil, b)
        b.on:SetAllPoints()
        b.icon = b.on:CreateTexture(nil, "ARTWORK")
        b.icon:SetAllPoints()
        b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        local mask = b.on:CreateMaskTexture()
        mask:SetTexture(ROUND, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        mask:SetAllPoints(b.icon)
        b.icon:AddMaskTexture(mask)
        b.cd = CreateFrame("Cooldown", nil, b.on, "CooldownFrameTemplate")
        b.cd:SetAllPoints()
        b.cd:SetDrawEdge(false)
        pcall(b.cd.SetDrawBling, b.cd, false)
        pcall(b.cd.SetSwipeTexture, b.cd, ROUND)
        pcall(b.cd.SetSwipeColor, b.cd, 0, 0, 0, 0.28)
        pcall(b.cd.SetReverse, b.cd, true)
        b.cd.noCooldownCount = true -- other addons leave its numbers alone
        pcall(b.cd.SetHideCountdownNumbers, b.cd, false)
        for _, part in ipairs({ b.cd:GetRegions() }) do
            if part.GetObjectType and part:GetObjectType() == "FontString" then
                local font = part:GetFont()
                pcall(part.SetFont, part, font or STANDARD_TEXT_FONT, (K.TextSizes(s[3])), "THICKOUTLINE")
                part:SetTextColor(unpack((K.TextColors(AV.CurrentSpecID()))))
            end
        end
        local top = CreateFrame("Frame", nil, b.on)
        top:SetAllPoints()
        top:SetFrameLevel(b.cd:GetFrameLevel() + 1)
        local ring = top:CreateTexture(nil, "OVERLAY")
        ring:SetTexture(EDGES .. o.ring .. "_Paint")
        ring:SetPoint("CENTER")
        ring:SetSize(s[3] * 1.28, s[3] * 1.28)
        K.posts[i] = b
        UpdateSlot(i)
    end
end

-- Buffs with their time, each one place in a container the game fills.
local WHITE = "Interface\\Buttons\\WHITE8X8"

local function IDs(v)
    local t = {}
    for _, id in ipairs(type(v) == "table" and v or { v }) do t[id] = true end
    return t
end
local function First(v) return type(v) == "table" and v[1] or v end

-- Puts a round or square spell icon on a frame.
local function Face(f, o)
    local icon = f:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    icon:SetTexture(o.file or C_Spell.GetSpellTexture(o.icon or First(o.spell)))
    if not o.square then
        local mask = f:CreateMaskTexture()
        mask:SetTexture(ROUND, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        mask:SetAllPoints(icon)
        icon:AddMaskTexture(mask)
    end
    return icon
end

local function Ring(f, o)
    if not o.ring then return end
    local ring = f:CreateTexture(nil, "OVERLAY")
    ring:SetTexture(EDGES .. o.ring .. "_Paint")
    ring:SetPoint("CENTER")
    ring:SetSize(o.size * 1.28, o.size * 1.28)
    return ring
end

local function Numbers(cd, size)
    cd.noCooldownCount = true -- other addons leave its numbers alone
    pcall(cd.SetHideCountdownNumbers, cd, false)
    for _, part in ipairs({ cd:GetRegions() }) do
        if part.GetObjectType and part:GetObjectType() == "FontString" then
            local font = part:GetFont()
            pcall(part.SetFont, part, font or STANDARD_TEXT_FONT, size, "THICKOUTLINE")
            part:SetTextColor(unpack((K.TextColors(AV.CurrentSpecID()))))
        end
    end
end

local function Picture(t, l)
    if l.atlas then t:SetAtlas(l.atlas, false) else t:SetTexture(l.file) end
    local c = l.crop
    if c and l.quarter then
        t:SetTexCoord(c[2], c[3], c[1], c[3], c[2], c[4], c[1], c[4])
    elseif c then
        t:SetTexCoord(c[1], c[2], c[3], c[4])
    end
    if l.color then t:SetVertexColor(unpack(l.color)) end
    t:SetSize(l.w, l.h)
end

-- The dark back and the edge of a timer bar, always there.
local function BarBack(box, r, x, y)
    local f = CreateFrame("Frame", nil, box, "BackdropTemplate")
    f:SetSize(r.w + 4, r.h + 4)
    f:SetPoint("CENTER", box, "CENTER", x, y)
    f:SetFrameLevel(box:GetFrameLevel() + 1)
    f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } })
    f:SetBackdropColor(0.03, 0.02, 0.04, 0.85)
    local e = r.edge or { 0.4, 0.4, 0.45, 1 }
    f:SetBackdropBorderColor(e[1], e[2], e[3], e[4] or 1)
    return f
end

-- One buff or debuff in container c, drawn in box. key names its slot.
local function TimedSlot(c, box, key, o)
    local enemy = o.unit == "target"
    local size = o.size or 1
    -- A bar alone: its button sits on the bar, since the game puts the
    -- seconds in the middle of the button.
    local bx, by = o.x or o.bar and o.bar.x or 0, o.y or o.bar and o.bar.y or 0
    if o.ghost and o.size then
        local g = CreateFrame("Frame", nil, box)
        g:SetSize(size, size)
        g:SetPoint("CENTER", box, "CENTER", o.x, o.y)
        g:SetFrameLevel(box:GetFrameLevel() + 1)
        local icon = Face(g, o)
        icon:SetDesaturated(true)
        icon:SetVertexColor(0.42, 0.42, 0.42, 0.9)
        local ring = Ring(g, o)
        if ring then ring:SetVertexColor(0.6, 0.6, 0.6) end
    end
    if o.bar and o.bar.back then BarBack(box, o.bar, o.bar.x, o.bar.y) end
    c:AddAuraSlot(key, enemy and "HARMFUL|PLAYER" or "HELPFUL|PLAYER", {
        candidateFilters = { includeSpellIDs = IDs(o.spell) },
        initializeFrame = function(b)
            b:SetSize(size, size)
            b:SetPoint("CENTER", box, "CENTER", bx, by)
            if b.SetMouseMotionEnabled then b:SetMouseMotionEnabled(false) end
            if b.SetMouseClickEnabled then b:SetMouseClickEnabled(false) end
            if o.lit then
                local l = b:CreateTexture(nil, "BACKGROUND")
                Picture(l, o.lit)
                l:SetBlendMode(o.lit.blend and "BLEND" or "ADD")
                l:SetPoint("CENTER", b, "CENTER", o.lit.x - bx, o.lit.y - by)
            end
            if o.bar then
                local r = o.bar
                local bar = CreateFrame("StatusBar", nil, b)
                bar:SetSize(r.w, r.h)
                bar:SetPoint("CENTER", box, "CENTER", r.x, r.y)
                bar:SetFrameLevel(box:GetFrameLevel() + 3)
                bar:SetStatusBarTexture(r.file or WHITE)
                bar:SetOrientation(r.upright and "VERTICAL" or "HORIZONTAL")
                if r.reverse then bar:SetReverseFill(true) end
                local fill, from, to = bar:GetStatusBarTexture(), r.from, r.to or r.from
                pcall(fill.SetGradient, fill, r.upright and "VERTICAL" or "HORIZONTAL", CreateColor(from[1], from[2], from[3], 1), CreateColor(to[1], to[2], to[3], 1))
                b:SetDurationBar(bar, { direction = Enum.StatusBarTimerDirection and Enum.StatusBarTimerDirection.RemainingTime or nil })
                if r.flame then
                    local t = bar:CreateTexture(nil, "OVERLAY")
                    Picture(t, r.flame)
                    t:SetBlendMode(r.flame.blend and "BLEND" or "ADD")
                    t:SetPoint("BOTTOM", fill, "TOP", r.flame.x or 0, r.flame.y or 0)
                end
            end
            if o.size then
                Face(b, o)
                local cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
                cd:SetAllPoints()
                cd:SetDrawEdge(false)
                pcall(cd.SetDrawBling, cd, false)
                if not o.square then pcall(cd.SetSwipeTexture, cd, ROUND) end
                pcall(cd.SetSwipeColor, cd, 0, 0, 0, 0.45)
                pcall(cd.SetReverse, cd, true)
                Numbers(cd, (K.TextSizes(size)))
                local top = CreateFrame("Frame", nil, b)
                top:SetAllPoints()
                top:SetFrameLevel(cd:GetFrameLevel() + 1)
                Ring(top, o)
                if enemy and b.AddPandemicRegion then
                    local g = top:CreateTexture(nil, "BACKGROUND")
                    g:SetTexture("Interface\\Cooldown\\star4")
                    g:SetBlendMode("ADD")
                    g:SetVertexColor(1, 0.72, 0.2)
                    g:SetPoint("CENTER")
                    g:SetSize(size * 2, size * 2)
                    pcall(b.AddPandemicRegion, b, g)
                end
                b:SetDurationCooldown(cd)
                -- The game writes nothing for a single stack.
                local n = top:CreateFontString(nil, "OVERLAY")
                local _, sh = K.TextSizes(size)
                local _, color = K.TextColors(AV.CurrentSpecID())
                n:SetFont((NumberFontNormal:GetFont()), sh, "THICKOUTLINE")
                n:SetPoint("BOTTOMRIGHT", -2, 2)
                n:SetTextColor(unpack(color))
                pcall(b.SetApplicationCount, b, n)
            elseif o.bar and o.bar.number then
                local cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
                cd:ClearAllPoints() -- the template fills its parent
                cd:SetSize(40, 20)
                cd:SetPoint("CENTER", b, "CENTER", o.bar.nx or 0, o.bar.ny or 0)
                cd:SetFrameLevel(box:GetFrameLevel() + 6)
                cd:SetDrawEdge(false)
                cd:SetDrawSwipe(false)
                pcall(cd.SetDrawBling, cd, false)
                Numbers(cd, o.bar.number)
                b:SetDurationCooldown(cd)
            end
        end,
    })
end

-- Bars for what the game counts as totems. Its clock is hidden in combat,
-- but the game itself runs the bar and the seconds down.
local function RunTotems()
    for _, t in ipairs(K.totems or {}) do
        local ok, left = pcall(GetTotemDuration, t.slot)
        local up = ok and left ~= nil
        t.bar:SetShown(up)
        t.cd:SetShown(up)
        if up then
            pcall(t.bar.SetTimerDuration, t.bar, left, nil, Enum.StatusBarTimerDirection and Enum.StatusBarTimerDirection.RemainingTime or nil)
            pcall(t.cd.SetCooldownFromDurationObject, t.cd, left)
        else
            t.cd:Clear()
        end
    end
end
K.RunTotems = RunTotems

local function TotemBar(box, o)
    local r = o.bar
    if r.back then BarBack(box, r, r.x, r.y) end
    local bar = CreateFrame("StatusBar", nil, box)
    bar:SetSize(r.w, r.h)
    bar:SetPoint("CENTER", box, "CENTER", r.x, r.y)
    bar:SetFrameLevel(box:GetFrameLevel() + 3)
    bar:SetStatusBarTexture(WHITE)
    bar:SetOrientation(r.upright and "VERTICAL" or "HORIZONTAL")
    local from, to = r.from, r.to or r.from
    pcall(function() bar:GetStatusBarTexture():SetGradient(r.upright and "VERTICAL" or "HORIZONTAL", CreateColor(from[1], from[2], from[3], 1), CreateColor(to[1], to[2], to[3], 1)) end)
    local cd = CreateFrame("Cooldown", nil, box, "CooldownFrameTemplate")
    cd:ClearAllPoints() -- the template fills its parent
    cd:SetSize(40, 20)
    cd:SetPoint("CENTER", bar, "CENTER", r.nx or 0, r.ny or 0)
    cd:SetFrameLevel(box:GetFrameLevel() + 6)
    cd:SetDrawEdge(false)
    cd:SetDrawSwipe(false)
    pcall(cd.SetDrawBling, cd, false)
    if r.number then Numbers(cd, r.number) else pcall(cd.SetHideCountdownNumbers, cd, true) end
    K.totems[#K.totems + 1] = { slot = o.totem, bar = bar, cd = cd }
end

function K.ShowTimed()
    if InCombatLockdown() then return end
    K.totems = {}
    for _, box in ipairs(K.timedBoxes or {}) do box:Hide() end
    K.timedBoxes, K.targetBox = {}, nil
    local rec = Char()[AV.CurrentSpecID() or 0]
    if type(rec) ~= "table" or not (rec.timed or rec.friends or rec.standIns) then return end
    if not (C_XMLUtil and C_XMLUtil.GetTemplateInfo and C_XMLUtil.GetTemplateInfo("CustomAuraContainerTemplate")) then return end
    -- One container for each unit, made when it's first needed.
    local boxes = {}
    local function Box(unit)
        if boxes[unit] then return boxes[unit][1], boxes[unit][2] end
        local box = CreateFrame("Frame", nil, UIParent)
        box:SetSize(10, 10)
        Hang(box, rec, 0, 0)
        box:SetFrameStrata("MEDIUM")
        box:SetFrameLevel(40)
        local c = CreateFrame("AuraContainer", nil, box, "CustomAuraContainerTemplate")
        c:SetAllPoints(box)
        boxes[unit] = { box, c }
        K.timedBoxes[#K.timedBoxes + 1] = box
        return box, c
    end
    local ok, err = pcall(function()
        if rec.emblems then
            local box = CreateFrame("Frame", nil, UIParent)
            box:SetSize(10, 10)
            Hang(box, rec, 0, 0)
            box:SetFrameStrata("HIGH")
            box:SetFrameLevel(0)
            K.timedBoxes[#K.timedBoxes + 1] = box
            for _, o in ipairs(rec.emblems) do
                local f = CreateFrame("Frame", nil, box)
                f:SetSize(o.size, o.size)
                f:SetPoint("CENTER", box, "CENTER", o.x, o.y)
                f:SetFrameLevel(1) -- under any button on the same layer
                local icon = Face(f, o)
                if o.flip then icon:SetTexCoord(0.93, 0.07, 0.07, 0.93) end
                if o.color then
                    icon:SetDesaturated(true)
                    icon:SetVertexColor(o.color[1], o.color[2], o.color[3])
                end
                Ring(f, o)
            end
        end
        for n, o in ipairs(rec.timed or {}) do
            local box, c = Box(o.unit or "player")
            if o.totem then TotemBar(box, o) else TimedSlot(c, box, "nyxtimed" .. n, o) end
        end
        local T = NS:Module("cooldowns").Tracker
        for id, o in pairs(rec.standIns or {}) do
            local b = T.GetBar(id)
            if b and b.config.enabled == false then
                local box, c = Box("player")
                TimedSlot(c, box, "nyxproc" .. id, o)
            end
        end
        local f = rec.friends
        for i = 1, f and 5 or 0 do
            local unit = i == 1 and "player" or "party" .. (i - 1)
            local x = f.x + (i - 3) * f.gap
            local box, c = Box(i == 1 and "friend1" or unit)
            boxes[i == 1 and "friend1" or unit].unit = unit
            local name = box:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            name:SetPoint("CENTER", box, "CENTER", x, f.y - f.size / 2 - 9)
            box.friend, box.friendName, box.friendGap, box.friendRec = unit, name, f.gap, rec
            for j, spell in ipairs(f.spells) do
                TimedSlot(c, box, "nyxfriend" .. j, { spell = spell, x = x + (j - (#f.spells + 1) / 2) * (f.size + 5), y = f.y, size = f.size, ring = f.ring, ghost = true })
            end
        end
        for unit, t in pairs(boxes) do
            t[2]:SetEnabled(true)
            t[2]:SetUnit(t.unit or unit)
            t[2]:UpdateAllAuras()
        end
    end)
    K.targetBox, K.petBox = boxes.target and boxes.target[2], boxes.pet and boxes.pet[2]
    K.TimedUnits()
    RunTotems()
    if not ok and not K.toldTimed then K.toldTimed = true; NS.Print("The buff times can't be shown: " .. tostring(err)) end
end

-- The breaking shield. The game glides an unseen bar from full to empty when
-- a stack is lost. The bar is steps + 1 shields long, and each picture of
-- the break has its own window one shield further along, so they peel away
-- in order. No code reads the number.
-- over: stacks past count (Bone Shield goes to 12 with some setups) have no
-- piece of their own; each has a picture (Over11, Over12) laid over the whole
-- shield, breathing slowly: the bones overcharge, then the skull.
function K.ShowShield()
    if InCombatLockdown() then return end
    if K.shieldBox then K.shieldBox:Hide() end
    K.shieldBox = nil
    local rec = Char()[AV.CurrentSpecID() or 0]
    local o = type(rec) == "table" and rec.shield
    if not o or not (C_XMLUtil and C_XMLUtil.GetTemplateInfo and C_XMLUtil.GetTemplateInfo("CustomAuraContainerTemplate")) then return end
    local size, steps = o.size, o.steps
    local function Art(part) return AV.NyxFile("Interface\\AddOns\\NyxStudio_ResourceArt\\Art\\" .. o.art .. "_" .. part) end
    local box = CreateFrame("Frame", nil, UIParent)
    box:SetSize(size, size)
    Hang(box, rec, o.x, o.y)
    box:SetFrameStrata(o.strata or "LOW")
    if o.level then box:SetFrameLevel(o.level) end
    K.shieldBox = box
    local base = box:CreateTexture(nil, "BACKGROUND")
    base:SetTexture(Art("Base"))
    base:SetAllPoints()
    local glide = Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.ExponentialEaseOut
    local c = CreateFrame("AuraContainer", nil, box, "CustomAuraContainerTemplate")
    c:SetAllPoints(box)
    for n = 1, o.count + (o.over or 0) do
        local over = n > o.count
        c:AddAuraSlot("nyxshield" .. n, "HELPFUL|PLAYER", {
            candidateFilters = { includeSpellIDs = { [o.spell] = true } },
            initializeFrame = function(b)
                b:SetSize(size, size)
                b:SetPoint("CENTER", box, "CENTER")
                if b.SetMouseMotionEnabled then b:SetMouseMotionEnabled(false) end
                if b.SetMouseClickEnabled then b:SetMouseClickEnabled(false) end
                local bar = CreateFrame("StatusBar", nil, b)
                bar:SetSize(size * (steps + 1), size)
                bar:SetPoint("LEFT", box, "LEFT")
                bar:SetStatusBarTexture(WHITE)
                bar:SetStatusBarColor(1, 1, 1, 0)
                local fill, level = bar:GetStatusBarTexture(), box:GetFrameLevel() + 5 + (n - 1) * (steps + 4)
                local gate = CreateFrame("Frame", nil, bar)
                gate:SetAllPoints(box)
                gate:SetClipsChildren(true)
                gate:SetFrameLevel(level)
                for s = over and steps or 0, steps do
                    local window = CreateFrame("Frame", nil, gate)
                    window:SetSize(size * (steps + 1), size)
                    window:SetPoint("RIGHT", fill, "RIGHT", -s * size, 0)
                    window:SetClipsChildren(true)
                    window:SetFrameLevel(level + 1 + s)
                    local pic = window:CreateTexture(nil, "ARTWORK")
                    pic:SetSize(size, size)
                    pic:SetPoint("CENTER", box, "CENTER")
                    if s == steps then
                        pic:SetTexture(Art((over and "Over%02d" or "Stack%02d"):format(n)))
                        if over then
                            local breath = pic:CreateAnimationGroup()
                            breath:SetLooping("BOUNCE")
                            local a = breath:CreateAnimation("Alpha")
                            a:SetFromAlpha(1); a:SetToAlpha(0.72); a:SetDuration(1.1); a:SetSmoothing("IN_OUT")
                            breath:Play()
                        end
                    else
                        local cell = steps - 1 - s
                        local col, row = cell % 4, math.floor(cell / 4)
                        pic:SetTexture(Art(("Break%02d"):format(n)))
                        pic:SetTexCoord(col / 4, (col + 1) / 4, row / 4, (row + 1) / 4)
                    end
                end
                b:SetApplicationBar(bar, { minApplications = n - 1, maxApplications = n, interpolation = glide })
            end,
        })
    end
    c:SetEnabled(true)
    c:SetUnit("player")
    c:UpdateAllAuras()
end

-- Keeps up with a new target and with who is in the party.
function K.TimedUnits()
    if K.targetBox then pcall(K.targetBox.UpdateAllAuras, K.targetBox) end
    if K.petBox then pcall(K.petBox.UpdateAllAuras, K.petBox) end
    -- The posts are centered for however many are here.
    local here = IsInGroup() and not IsInRaid() and math.max(1, math.min(5, GetNumGroupMembers() or 1)) or 1
    for _, box in ipairs(K.timedBoxes or {}) do
        if box.friend then
            if not InCombatLockdown() then Hang(box, box.friendRec, (5 - here) / 2 * box.friendGap, 0) end
            local there = UnitExists(box.friend) and not IsInRaid()
            box:SetShown(there and true or false)
            if there then box.friendName:SetText(UnitName(box.friend) or "") end
        end
    end
end
local units = CreateFrame("Frame")
units:RegisterEvent("PLAYER_TARGET_CHANGED")
units:RegisterEvent("GROUP_ROSTER_UPDATE")
units:RegisterUnitEvent("UNIT_PET", "player")
units:SetScript("OnEvent", function() K.TimedUnits() end)

--------------------------------------------------------------------------
-- The cast bar's place, by spec
--------------------------------------------------------------------------

function K.SwapCastPlace()
    local AC = NS:Module("castbar")
    if not AC or not AC.db or InCombatLockdown() then return end
    local char, spec = Char(), AV.CurrentSpecID()
    if not char.castHome or not spec then return end
    local want = char[spec] and char[spec].castPlace and spec or 0
    if char.castAt == want then return end
    -- Keep what the player changed on the spec being left.
    local from = char.castAt == 0 and char.castHome or char.castAt and char[char.castAt] and char[char.castAt].castPlace
    if from then for _, k in ipairs(K.CAST_PLACE) do from[k] = Copy(AC.db[k]) end end
    local to = want == 0 and char.castHome or char[want].castPlace
    for _, k in ipairs(K.CAST_PLACE) do AC.db[k] = Copy(to[k]) end
    char.castAt = want
    -- The last place belongs to the other spec's design, so it isn't one
    -- to fall back on (AV.PlaceOnTarget).
    if AC.CastBar.frame then AC.CastBar.frame.nyxPlaced = nil end
    AC.Refresh()
end

--------------------------------------------------------------------------
-- On and off
--------------------------------------------------------------------------

function K.Off(quiet)
    local char, spec = Char(), AV.CurrentSpecID()
    local d = spec and K.designs[spec]
    if d and d.custom then return d.custom.Off(quiet) end
    local rec = spec and char[spec]
    if not rec then if not quiet then NS.Print("No designed HUD is on this spec.") end return end
    local AR, AC, Th = NS:Module("resources"), NS:Module("castbar"), NS:Module("themes")
    local T = NS:Module("cooldowns").Tracker
    for _, id in ipairs(rec.trackers) do
        local b = T.GetBar(id)
        if b and b.config.hudDesign then T.RemoveBar(id) end
    end
    for _, id in ipairs(rec.bars) do
        local c = AR.db.bars[id]
        if c then
            local lid = c.libraryId
            AR.DeleteBar(id)
            if lid and AR.Library and #AR.Library.OtherUsers(lid) == 0 then pcall(AR.Library.Delete, lid) end
        end
    end
    for _, id in ipairs(rec.pieces) do if Th.PieceManager:GetPiece(id) then Th.DeletePiece(id) end end
    for _, id in ipairs(rec.hidTrackers) do
        local b = T.GetBar(id)
        if b then b.config.enabled = true; T.ApplyBarConfig(id) end
    end
    for _, id in ipairs(rec.hidBars) do
        if AR.db.bars[id] then AR.db.bars[id].enabled = true; AR.ApplyConfig(id) end
    end
    T.SaveBarsToCharDB()
    T.UpdateAllBarVisibility()
    local M = AV.MoveMode
    if M and M.Groups and rec.group then M.Groups()[rec.group] = nil end
    if rec.castPlace then
        if rec.castWas ~= nil then
            AC.Appearances.ReturnSpec(spec, rec.castWas)
        else
            -- A HUD built before December 28, 2026, 8pm.
            AC.Appearances.CharEntry().own[spec] = rec.castLook or nil
        end
        rec.castPlace = nil
        K.SwapCastPlace()
        AC.Appearances.ApplyActive()
    end
    char[spec] = nil
    if not quiet then NS.Print(rec.name .. " is off, and what it hid is back.") end
end

-- choices (all optional): size, place, show, and moved = false to forget
-- where it was dragged. What's left out stays as it was last time.
function K.On(choices)
    if InCombatLockdown() then NS.Print("Not in combat. Try again after the fight.") return end
    local spec = AV.CurrentSpecID()
    local d = spec and K.designs[spec]
    if not d then NS.Print("There's no designed HUD for this spec yet.") return end
    choices = choices or {}
    local char = Char()
    char.choices = char.choices or {}
    local was = char.choices[spec] or {}
    local size, place = choices.size or was.size or "REGULAR", choices.place or was.place or "MIDDLE"
    local mx, my = 0, 0
    if not choices.place then
        mx, my = K.Dragged(d.custom and d.custom.Rec() or char[spec])
        mx, my = mx + (was.mx or 0), my + (was.my or 0)
    end
    char.choices[spec] = { size = size, place = place, show = choices.show or was.show or "ALWAYS", mx = mx, my = my }
    if d.custom then
        local k = K.SIZES[size] or 1
        local dx, dy = K.PlaceOffset(place, k)
        return d.custom.On(k, dx + mx, dy + my, char.choices[spec].show)
    end
    K.Off(true)
    local AR, T = NS:Module("resources"), NS:Module("cooldowns").Tracker
    local rec = { show = char.choices[spec].show, name = d.name, trackers = {}, bars = {}, pieces = {}, hidTrackers = {}, hidBars = {} }
    -- This spec's other trackers, and its own bars of the same resources, rest.
    for _, id in ipairs(T.GetBarIds()) do
        local c = T.GetBar(id).config
        local specs = c.loadOn and c.loadOn.specs
        if c.enabled ~= false and specs and specs[spec] then
            c.enabled = false
            rec.hidTrackers[#rec.hidTrackers + 1] = id
            T.ApplyBarConfig(id)
        end
    end
    for id, c in pairs(AR.db.bars) do
        local specs = c.loadOn and c.loadOn.specs
        if c.enabled ~= false and specs and specs[spec] and d.resources[c.resource] then rec.hidBars[#rec.hidBars + 1] = id end
    end
    for _, id in ipairs(rec.hidBars) do AR.db.bars[id].enabled = false; AR.ApplyConfig(id) end

    local k = (K.SIZES[size] or 1) * (K.FIT[spec] or 1)
    local dx, dy = K.PlaceOffset(place, k)
    local h = setmetatable({ spec = spec, name = d.name, key = d.key, rec = rec, missing = {}, k = k, dx = dx + mx, dy = dy + my }, Part)
    Char()[spec] = rec
    d.build(h)

    T.SaveBarsToCharDB()
    T.UpdateAllBarVisibility()
    if rec.castPlace then K.SwapCastPlace(); NS:Module("castbar").Appearances.ApplyActive() end
    local M = AV.MoveMode
    if M and M.Groups then
        local all, gid, keys = M.Groups(), 1, {}
        while all[gid] do gid = gid + 1 end
        for _, t in ipairs(rec.trackers) do keys[#keys + 1] = "trk:" .. t end
        for _, b in ipairs(rec.bars) do keys[#keys + 1] = "res:" .. b end
        for _, p in ipairs(rec.pieces) do keys[#keys + 1] = "thm:" .. p end
        if rec.castPlace then keys[#keys + 1] = "cast:1" end
        all[gid] = { id = gid, name = d.name, keys = keys }
        rec.group = gid
    end
    NS.Print(d.name .. " is on. /nyxdesign off takes it away." .. (#h.missing > 0 and (" Not found: " .. table.concat(h.missing, ", ") .. ".") or ""))
    return h
end

-- The choices the setup shows for a spec.
function K.Choices(spec)
    local c = Char().choices and Char().choices[spec] or {}
    return { size = c.size or "REGULAR", place = c.place or "MIDDLE", show = c.show or "ALWAYS" }
end
function K.IsOn(spec)
    local d = K.designs[spec or 0]
    if d and d.custom then return d.custom.Rec() ~= nil end
    return type(Char()[spec or 0]) == "table"
end

-- True when the game's own Cooldown Manager is on and shows this buff. Only
-- then can a tracker read it in combat; for any other buff it would look
-- lit all the time (seen on the 12.2 PTR, December 28, 2026).
local function CDMShows(cooldownID)
    local ok, v = pcall(C_CVar.GetCVar, "cooldownViewerEnabled")
    if ok and v == "0" then return false end
    return NS:Module("cooldowns").Tracker.ListedInCDM(cooldownID)
end

-- A proc the current talents can't give is hidden: without this the game
-- shows it as if it were always up. One the Cooldown Manager doesn't show is
-- drawn by K.ShowTimed instead. Returns true when any of them changed.
function K.KnownProcs()
    local rec = Char()[AV.CurrentSpecID() or 0]
    if InCombatLockdown() or type(rec) ~= "table" then return end
    local T, changed = NS:Module("cooldowns").Tracker, false
    for id, cooldownID in pairs(rec.procs or {}) do
        local b = T.GetBar(id)
        local ok, info = pcall(C_CooldownViewer.GetCooldownViewerCooldownInfo, cooldownID)
        local can = ok and info and info.isKnown == true and CDMShows(cooldownID)
        if b and ok and info and (b.config.enabled ~= false) ~= can then
            b.config.enabled = can
            changed = true
            T.ApplyBarConfig(id)
        end
    end
    T.UpdateAllBarVisibility()
    return changed
end

-- Draws everything the game doesn't keep itself.
function K.ShowAll()
    for _, fn in ipairs({ "KnownProcs", "ShowStacks", "ShowClusters", "ShowStanding", "ShowTimed", "ShowShield" }) do
        local ok, err = pcall(K[fn])
        if not ok and not K.toldShow then K.toldShow = true; NS.Print("Part of the HUD can't be shown: " .. tostring(err)) end
    end
    K.char, K.specNow, K.ready = Char(), AV.CurrentSpecID(), true
    K.Seen()
end

-- "When it shows" for the parts drawn here. Only see-through or not: that's
-- always allowed in combat.
function K.Seen(fighting)
    local rec = Char()[AV.CurrentSpecID() or 0]
    local show = type(rec) == "table" and rec.show
    if fighting == nil then fighting = InCombatLockdown() end
    local a = (show == "IN" and not fighting or show == "OUT" and fighting) and 0 or 1
    for _, list in ipairs({ K.live, K.timedBoxes or {}, K.stand and { K.stand } or {}, K.shieldBox and { K.shieldBox } or {} }) do
        for _, b in ipairs(list) do b:SetAlpha(a) end
    end
end

--------------------------------------------------------------------------
-- Breathing pictures, and spec changes
--------------------------------------------------------------------------

local f = CreateFrame("Frame")
f:SetScript("OnUpdate", function()
    if not K.ready then return end
    local spec = K.specNow
    local rec = spec and K.char and K.char[spec]
    if not rec then return end
    local PM = NS:Module("themes").PieceManager
    local t = GetTime()
    for _, box in ipairs(K.clusters) do
        local b = box.nyxBreathe
        if b then box:SetAlpha(b[1] + (b[2] - b[1]) * (0.5 + 0.32 * math.sin(t * 6.2832 / b[3]) + 0.18 * math.sin(t * 6.2832 / b[3] * 2.37 + 1))) end
    end
    for id, b in pairs(rec.breathe or {}) do
        local p = PM and PM:GetPiece(id)
        if p and p.frame and p.frame:IsShown() then
            -- Two slow waves out of step, so it never ticks like a clock.
            local w = 0.5 + 0.32 * math.sin(t * 6.2832 / b[3]) + 0.18 * math.sin(t * 6.2832 / b[3] * 2.37 + 1)
            p.frame:SetAlpha(b[1] + (b[2] - b[1]) * w)
        end
    end
end)
for _, ev in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_SPECIALIZATION_CHANGED", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED" }) do f:RegisterEvent(ev) end
f:RegisterEvent("PLAYER_TOTEM_UPDATE")
f:RegisterEvent("TRAIT_CONFIG_UPDATED")
f:SetScript("OnEvent", function(_, ev, unit)
    if ev == "PLAYER_TOTEM_UPDATE" then
        -- The slot number can be hidden in combat, so all are looked at.
        for i = 1, #(K.posts or {}) do UpdateSlot(i) end
        K.RunTotems()
        return
    end
    if ev == "TRAIT_CONFIG_UPDATED" then
        if K.ready and C_Timer and C_Timer.After then C_Timer.After(1.5, function() local ok, changed = pcall(K.KnownProcs); if ok and changed then pcall(K.ShowTimed); K.Seen() end end) end
        return
    end
    if ev == "PLAYER_SPECIALIZATION_CHANGED" and unit and unit ~= "player" then return end
    if not NS.GetDB or not AV.CurrentSpecID then return end
    if ev == "PLAYER_REGEN_DISABLED" then if K.ready then K.Seen(true) end return end
    if ev == "PLAYER_REGEN_ENABLED" and K.ready then K.Seen(false); pcall(K.TimedUnits) end
    K.char, K.specNow, K.ready = Char(), AV.CurrentSpecID(), true
    pcall(K.SwapCastPlace)
    if ev ~= "PLAYER_REGEN_ENABLED" and C_Timer and C_Timer.After then C_Timer.After(1, K.ShowAll) end
end)

--------------------------------------------------------------------------
-- Photo mode: /nyxphoto
-- Everything on the screen but the designed HUD turns see-through, for
-- pictures and video: the game's own frames, other addons, and NyxStudio's
-- other pieces. Nothing is moved, turned off or deleted, and see-through is
-- always allowed in combat. Nameplates, names and damage numbers aren't
-- frames, so those game settings are turned off meanwhile; what they were is
-- saved (NyxStudioDB.hudPhoto) and put back at the end, or at the next login.
--------------------------------------------------------------------------

local PHOTO_CVARS = { "nameplateShowAll", "nameplateShowEnemies", "nameplateShowFriends", "nameplateShowFriendlyPlayers", "nameplateShowFriendlyNPCs", "nameplateShowSelf",
    "enableFloatingCombatText", "floatingCombatTextCombatDamage", "floatingCombatTextCombatDamage_v2", "floatingCombatTextCombatHealing", "floatingCombatTextCombatHealing_v2",
    "floatingCombatTextCombatLogPeriodicSpells", "floatingCombatTextCombatLogPeriodicSpells_v2", "floatingCombatTextPetMeleeDamage", "floatingCombatTextPetMeleeDamage_v2",
    "floatingCombatTextPetSpellDamage", "floatingCombatTextPetSpellDamage_v2",
    "UnitNameOwn", "UnitNameNPC", "UnitNameFriendlySpecialNPCName", "UnitNameHostleNPC", "UnitNameInteractiveNPC", "UnitNameNonCombatCreatureName", "UnitNamePlayerGuild",
    "UnitNameGuildTitle", "UnitNamePlayerPVPTitle", "UnitNameFriendlyPlayerName", "UnitNameFriendlyPetName", "UnitNameFriendlyGuardianName", "UnitNameFriendlyTotemName",
    "UnitNameEnemyPlayerName", "UnitNameEnemyPetName", "UnitNameEnemyGuardianName", "UnitNameEnemyTotemName", "chatBubbles", "chatBubblesParty" }
-- Never hidden: the game may be waiting for an answer in these.
local PHOTO_STAYS = { "GameMenuFrame", "StaticPopup1", "StaticPopup2", "StaticPopup3", "StaticPopup4" }

-- The frames the HUD is made of.
local function PhotoFrames()
    local keep = {}
    local function Add(f) if f then keep[f] = true end end
    local d = K.designs[AV.CurrentSpecID() or 0]
    local rec = d and d.custom and d.custom.Rec() or Char()[AV.CurrentSpecID() or 0]
    if type(rec) ~= "table" then return nil end
    local T, BB = NS:Module("cooldowns").Tracker, NS:Module("cooldowns").BuffBars
    local BM, PM = NS:Module("resources").BarManager, NS:Module("themes").PieceManager
    for _, id in ipairs(rec.trackers or {}) do local b = T.GetBar(id); Add(b and b.frame) end
    for _, id in ipairs(rec.bars or {}) do local b = BM and BM:GetBar(id); Add(b and b.frame); Add(b and b.badge) end
    for _, id in ipairs(rec.pieces or {}) do local b = PM and PM:GetPiece(id); Add(b and b.frame) end
    for _, list in ipairs({ K.live, K.timedBoxes or {} }) do for _, b in ipairs(list) do Add(b) end end
    Add(K.stand); Add(K.shieldBox); Add(_G.NyxStudioCastBar)
    for _, cid in ipairs(rec.buffs or {}) do
        for _, o in pairs(BB and BB.overlays or {}) do if o.cooldownID == cid then Add(o) end end
    end
    for _, name in ipairs(PHOTO_STAYS) do Add(_G[name]) end
    return keep
end

local photo = CreateFrame("Frame")
photo:Hide()
local function Fade(f)
    if photo.was[f] == nil then
        local ok, a = pcall(f.GetAlpha, f)
        photo.was[f] = ok and not (issecretvalue and issecretvalue(a)) and tonumber(a) or 1
    end
    pcall(f.SetAlpha, f, 0)
end
-- Fades every child of parent the HUD isn't in. A child that ignores its
-- parent's fading is faded too.
local function Sweep(parent, keep, holds, faded, depth)
    -- The game locks some frames away from addons; those are skipped.
    local ok, kids = pcall(function() return { parent:GetChildren() } end)
    for _, f in ipairs(ok and kids or {}) do
        if not (f.IsForbidden and f:IsForbidden()) and not keep[f] then
            if holds[f] then
                Sweep(f, keep, holds, false, depth + 1)
            else
                local ok, own = pcall(f.IsIgnoringParentAlpha, f)
                own = ok and not (issecretvalue and issecretvalue(own)) and own
                if not faded or own then Fade(f) end
                if depth < 6 and photo.deep then Sweep(f, keep, holds, true, depth + 1) end
            end
        end
    end
end
photo:SetScript("OnUpdate", function(self, passed)
    -- Bars that fade themselves in are put back every frame, so they don't flash.
    for f in pairs(self.was) do pcall(f.SetAlpha, f, 0) end
    self.wait = (self.wait or 0) - passed
    if self.wait > 0 then return end
    self.wait = 0.15
    -- A look at every layer is heavier, so once in a while.
    self.count = (self.count or 0) + 1
    self.deep = self.count % 10 == 1
    local keep = PhotoFrames()
    if not keep then return end
    -- What the HUD's frames sit in can't fade, or they would too.
    local holds = {}
    for f in pairs(keep) do
        if self.was[f] ~= nil then pcall(f.SetAlpha, f, self.was[f]); self.was[f] = nil end
        local up = f:GetParent()
        while up and up ~= UIParent do
            holds[up] = true
            if self.was[up] ~= nil then pcall(up.SetAlpha, up, self.was[up]); self.was[up] = nil end
            up = up:GetParent()
        end
    end
    local ok, err = pcall(Sweep, UIParent, keep, holds, false, 1)
    if not ok and not self.told then self.told = true; NS.Print("Photo mode missed something: " .. tostring(err)) end
end)

local function PutBackCVars()
    local db = NS:GetDB()
    if not db.hudPhoto or InCombatLockdown() then return end
    for name, v in pairs(db.hudPhoto) do pcall(C_CVar.SetCVar, name, v) end
    db.hudPhoto = nil
end

function K.Photo(on)
    if on == nil then on = not photo:IsShown() end
    if on == photo:IsShown() then return end
    if on then
        if InCombatLockdown() then NS.Print("Start photo mode before the fight. It stays on through it.") return end
        if not PhotoFrames() then NS.Print("There's no designed HUD on this spec. /nyxdesign makes it.") return end
        local db = NS:GetDB()
        if not db.hudPhoto then
            db.hudPhoto = {}
            for _, name in ipairs(PHOTO_CVARS) do
                local ok, v = pcall(C_CVar.GetCVar, name)
                if ok and type(v) == "string" and v ~= "0" then
                    db.hudPhoto[name] = v
                    pcall(C_CVar.SetCVar, name, "0")
                end
            end
        end
        photo.was, photo.count, photo.wait, photo.told = {}, 0, 0, nil
        NS.Print("Photo mode is on: only the HUD shows. Type /nyxphoto again to bring everything back.")
        photo:Show()
    else
        photo:Hide()
        for f, a in pairs(photo.was) do pcall(f.SetAlpha, f, a) end
        photo.was = {}
        PutBackCVars()
        NS.Print("Photo mode is off." .. (InCombatLockdown() and " Nameplates and numbers come back after the fight." or ""))
    end
end
-- After a /reload or a crash in photo mode, or when it ended in a fight.
local back = CreateFrame("Frame")
back:RegisterEvent("PLAYER_ENTERING_WORLD")
back:RegisterEvent("PLAYER_REGEN_ENABLED")
back:SetScript("OnEvent", function() if not photo:IsShown() and NS.GetDB then pcall(PutBackCVars) end end)
-- The command is in the developer build only.
if not NS.RELEASE then
    SLASH_NYXPHOTO1 = "/nyxphoto"
    SlashCmdList.NYXPHOTO = function() K.Photo() end
end

SLASH_NYXDESIGN1 = "/nyxdesign"
local WORDS = { small = { size = "SMALL" }, regular = { size = "REGULAR" }, large = { size = "LARGE" },
    middle = { place = "MIDDLE" }, bottom = { place = "BOTTOM" }, top = { place = "TOP" }, left = { place = "LEFT" }, right = { place = "RIGHT" },
    always = { show = "ALWAYS" }, combat = { show = "IN" }, out = { show = "OUT" } }
SlashCmdList.NYXDESIGN = function(msg)
    msg = (msg or ""):lower()
    if msg:find("place") then if NS.SetMoveMode then NS:SetMoveMode(true) end return end
    if msg:find("off") then
        K.Off()
    else
        local choices = {}
        for word in msg:gmatch("%a+") do for k, v in pairs(WORDS[word] or {}) do choices[k] = v end end
        K.On(choices)
    end
    K.ShowAll()
end
