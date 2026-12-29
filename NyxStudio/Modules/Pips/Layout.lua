-- NyxStudio/Modules/Pips/Layout.lua
-- Last updated: December 24, 2026 2:41am Pacific
--
-- Pip Studio: where each pip of a pip group sits. A pip is a square, a
-- number of pixels on a side. A group has a shape (a row, a column, a
-- diagonal, an arch, a bowl or a circle) that places its pips for any
-- number of them, so the shape holds when a talent adds or removes a
-- point. Pips placed by hand are kept one layout per number of pips
-- (cfg.pip.layouts[count]), in pixels from the group's middle.
-- These functions only do arithmetic; Modules/Resources/Bar.lua draws.

local ADDON_NAME, NS = ...
local AP = NS:Module("pips")

AP.SIZE_MIN, AP.SIZE_MAX, AP.SIZE_DEFAULT = 12, 128, 36
AP.GAP_MIN, AP.GAP_MAX, AP.GAP_DEFAULT = -40, 80, 6
AP.RADIUS_MIN, AP.RADIUS_MAX, AP.RADIUS_DEFAULT = 20, 400, 90
-- How much of a circle an arch or bowl covers, in degrees (180 is a
-- semicircle).
AP.SPAN_MIN, AP.SPAN_MAX, AP.SPAN_DEFAULT = 30, 330, 180
-- A hand-sized pip against the group's pip size.
AP.SCALE_MIN, AP.SCALE_MAX = 0.25, 4
-- The furthest a hand-placed pip sits from the group's middle, in pixels.
AP.PLACE_MAX = 3000
AP.BACKING_PAD_MIN, AP.BACKING_PAD_MAX, AP.BACKING_PAD_DEFAULT = -40, 120, 10
-- How far the backing can be moved from the pips' middle, each way, and
-- the smallest and largest size it can be given (December 23, 2026: it
-- was held within 60 px; now it can go anywhere on screen).
AP.BACKING_MOVE_MAX = 3000
AP.BACKING_SIZE_MIN, AP.BACKING_SIZE_MAX = 8, 4000
-- The most backing layers a pip group or a bar can have.
AP.BACKING_LAYERS_MAX = 10
-- The most pips a group lays out (the same limit as a resource bar's).
AP.MAX_PIPS = 20

AP.SHAPES = {
    { value = "ROW", text = "Row" },
    { value = "COLUMN", text = "Column" },
    { value = "DIAG_UP", text = "Diagonal, rising" },
    { value = "DIAG_DOWN", text = "Diagonal, falling" },
    { value = "ARCH", text = "Arch (semicircle)" },
    { value = "BOWL", text = "Bowl (semicircle)" },
    { value = "CIRCLE", text = "Round" },
}
local SHAPE_OK = {}
for _, s in ipairs(AP.SHAPES) do SHAPE_OK[s.value] = true end

-- Returns true for a shape set by its radius (not by the gap).
function AP.IsRound(shape)
    return shape == "ARCH" or shape == "BOWL" or shape == "CIRCLE"
end

local function Clamp(v, lo, hi, default)
    v = tonumber(v) or default
    return math.max(lo, math.min(hi, v))
end

-- Puts one backing layer's settings in order and in range.
function AP.FixBackingLayer(b)
    b.show = b.show and true or false
    b.pad = Clamp(b.pad, AP.BACKING_PAD_MIN, AP.BACKING_PAD_MAX, AP.BACKING_PAD_DEFAULT)
    b.x = math.floor(Clamp(b.x, -AP.BACKING_MOVE_MAX, AP.BACKING_MOVE_MAX, 0) + 0.5)
    b.y = math.floor(Clamp(b.y, -AP.BACKING_MOVE_MAX, AP.BACKING_MOVE_MAX, 0) + 0.5)
    b.front = b.front and true or nil
    if AP.FixBackingSettings then AP.FixBackingSettings(b) end
end

-- Returns cfg.pip with every setting present and in range, creating it.
function AP.Settings(cfg)
    if type(cfg.pip) ~= "table" then cfg.pip = {} end
    local p = cfg.pip
    p.size = Clamp(p.size, AP.SIZE_MIN, AP.SIZE_MAX, AP.SIZE_DEFAULT)
    p.gap = Clamp(p.gap, AP.GAP_MIN, AP.GAP_MAX, AP.GAP_DEFAULT)
    p.radius = Clamp(p.radius, AP.RADIUS_MIN, AP.RADIUS_MAX, AP.RADIUS_DEFAULT)
    p.span = Clamp(p.span, AP.SPAN_MIN, AP.SPAN_MAX, AP.SPAN_DEFAULT)
    if not SHAPE_OK[p.shape] then p.shape = "ROW" end
    -- "ICON" (pip art) or "BLIZZARD" (the game's own pips, rebuilt).
    if p.style ~= "BLIZZARD" then p.style = nil end
    if p.animate == nil then p.animate = true end
    p.animate = p.animate and true or false
    -- Pip timing: nil is Together.
    if p.timing ~= "RIPPLE" and p.timing ~= "LOOSE" then p.timing = nil end
    -- Mirror now and then was removed December 22, 2026 (it looked
    -- jarring); a saved setting is dropped.
    p.mirror = nil
    if type(p.layouts) ~= "table" then p.layouts = {} end
    if type(p.backing) ~= "table" then p.backing = {} end
    AP.FixBackingLayer(p.backing)
    -- More layers, drawn over the first (AP.Layers in Backings.lua).
    local more = p.backing.more
    if more ~= nil then
        local kept = {}
        for _, l in ipairs(type(more) == "table" and more or {}) do
            if type(l) == "table" and #kept < AP.BACKING_LAYERS_MAX - 1 then
                l.more = nil
                AP.FixBackingLayer(l)
                kept[#kept + 1] = l
            end
        end
        p.backing.more = #kept > 0 and kept or nil
    end
    if AP.SplitLayers then AP.SplitLayers(p.backing) end
    return p
end

-- Returns the places { x, y } the shape gives n pips, in pixels from the
-- group's middle (x right, y up). An arch runs left to right over the
-- top; a bowl under the bottom; a circle starts at the top and goes
-- clockwise. An arch or bowl keeps its radius and its ends whatever n is,
-- so its pips only close up or spread out along it.
function AP.ShapeSpots(p, n)
    local out = {}
    local step = p.size + p.gap
    local mid = (n - 1) / 2
    if p.shape == "ARCH" or p.shape == "BOWL" then
        local R, half = p.radius, math.rad(p.span / 2)
        -- The curve's own middle, top to bottom, so it does not shift
        -- with the number of pips.
        local yc = (R + R * math.cos(half)) / 2
        for i = 1, n do
            local t = (n > 1) and (i - 1) / (n - 1) or 0.5
            local a = math.pi / 2 + half - 2 * half * t
            local y = R * math.sin(a) - yc
            out[i] = { x = R * math.cos(a), y = (p.shape == "BOWL") and -y or y }
        end
    elseif p.shape == "CIRCLE" then
        for i = 1, n do
            local a = math.pi / 2 - 2 * math.pi * (i - 1) / math.max(1, n)
            out[i] = { x = p.radius * math.cos(a), y = p.radius * math.sin(a) }
        end
    else
        local d = step * math.sqrt(0.5)
        for i = 1, n do
            local k = i - 1 - mid
            if p.shape == "COLUMN" then out[i] = { x = 0, y = k * step }
            elseif p.shape == "DIAG_UP" then out[i] = { x = k * d, y = k * d }
            elseif p.shape == "DIAG_DOWN" then out[i] = { x = k * d, y = -k * d }
            else out[i] = { x = k * step, y = 0 } end
        end
    end
    return out
end

-- Returns the hand-made layout for n pips, or nil.
local function Hand(p, n)
    local l = p.layouts[n] or p.layouts[tostring(n)]
    return type(l) == "table" and l or nil
end

-- Returns true when the group has a hand-made layout for n pips.
function AP.HasHandLayout(cfg, n)
    return Hand(AP.Settings(cfg), n) ~= nil
end

-- Returns pip i's place and size for n pips: x, y (pixels from the
-- group's middle) and scale (1 = the group's pip size).
function AP.PipPlace(cfg, n, i)
    local p = AP.Settings(cfg)
    local hand = Hand(p, n)
    local e = hand and hand[i]
    local s = AP.ShapeSpots(p, n)[i]
    local sx, sy = s and s.x or 0, s and s.y or 0
    if type(e) == "table" then
        -- A pip only sized by hand keeps the shape's place, so Space
        -- between pips and the shape still move it.
        local x = (e.x ~= nil) and Clamp(e.x, -AP.PLACE_MAX, AP.PLACE_MAX, 0) or sx
        local y = (e.y ~= nil) and Clamp(e.y, -AP.PLACE_MAX, AP.PLACE_MAX, 0) or sy
        return x, y, Clamp(e.size, AP.SCALE_MIN, AP.SCALE_MAX, 1)
    end
    return sx, sy, 1
end

-- Returns every pip's place for n pips as { x, y, size } (size in
-- pixels), and the width and height of a box round the group's middle
-- that holds them all. The box is the same distance each side of the
-- middle, so the middle stays put when a pip is moved.
function AP.Spots(cfg, n)
    local p = AP.Settings(cfg)
    n = math.max(0, math.min(AP.MAX_PIPS, math.floor(tonumber(n) or 0)))
    local out, hw, hh = {}, 0, 0
    for i = 1, n do
        local x, y, scale = AP.PipPlace(cfg, n, i)
        local size = p.size * scale
        out[i] = { x = x, y = y, size = size }
        hw = math.max(hw, math.abs(x) + size / 2)
        hh = math.max(hh, math.abs(y) + size / 2)
    end
    return out, hw * 2, hh * 2
end

-- Moves or sizes pip i by hand for n pips: x, y in pixels from the
-- group's middle, scale against the group's pip size; a nil keeps that
-- part. Only a pip that is moved keeps a place of its own; the others,
-- sized or not, stay where the shape puts them.
function AP.SetPipPlace(cfg, n, i, x, y, scale)
    local p = AP.Settings(cfg)
    if n < 1 or i < 1 or i > n then return end
    local hand = Hand(p, n)
    if not hand then
        hand = {}
        p.layouts[tostring(n)] = nil
        p.layouts[n] = hand
    end
    local e = hand[i]
    if type(e) ~= "table" then
        e = { size = 1 }
        hand[i] = e
    end
    -- Moving a pip fixes its place (starting from the shape's); sizing
    -- alone leaves it on the shape.
    if (x or y) and (e.x == nil or e.y == nil) then
        local s = AP.ShapeSpots(p, n)[i]
        e.x, e.y = e.x or (s and s.x) or 0, e.y or (s and s.y) or 0
    end
    if x then e.x = Clamp(x, -AP.PLACE_MAX, AP.PLACE_MAX, 0) end
    if y then e.y = Clamp(y, -AP.PLACE_MAX, AP.PLACE_MAX, 0) end
    if scale then e.size = Clamp(scale, AP.SCALE_MIN, AP.SCALE_MAX, 1) end
end

-- Makes a whole pip group bigger or smaller as one piece, by factor: the
-- pips, the space between them, the shape, pips placed by hand and every
-- backing layer. Stops where the pips or the shape reach their limits, so
-- nothing gets out of proportion. Returns the factor used.
function AP.ScaleAll(cfg, factor)
    local p = AP.Settings(cfg)
    local function Limit(v, lo, hi)
        if v and v > 0 then factor = math.max(lo / v, math.min(hi / v, factor)) end
    end
    Limit(p.size, AP.SIZE_MIN, AP.SIZE_MAX)
    if AP.IsRound(p.shape) then Limit(p.radius, AP.RADIUS_MIN, AP.RADIUS_MAX) end
    local layers = AP.Layers and AP.Layers(p.backing) or { p.backing }
    for _, b in ipairs(layers) do
        if b.w then
            Limit(math.max(b.w, b.h), AP.BACKING_SIZE_MIN, AP.BACKING_SIZE_MAX)
            Limit(math.min(b.w, b.h), AP.BACKING_SIZE_MIN, AP.BACKING_SIZE_MAX)
        end
    end
    if math.abs(factor - 1) < 0.001 then return 1 end
    p.size, p.gap, p.radius = p.size * factor, p.gap * factor, p.radius * factor
    for _, hand in pairs(p.layouts) do
        for _, e in pairs(type(hand) == "table" and hand or {}) do
            if type(e) == "table" then
                if tonumber(e.x) then e.x = e.x * factor end
                if tonumber(e.y) then e.y = e.y * factor end
            end
        end
    end
    for _, b in ipairs(layers) do
        b.x, b.y, b.pad = b.x * factor, b.y * factor, b.pad * factor
        if b.w then b.w, b.h = b.w * factor, b.h * factor end
    end
    AP.Settings(cfg)
    return factor
end

-- Forgets the hand-made layout for n pips, or every one when n is nil,
-- so the shape places the pips again.
function AP.ClearHandLayout(cfg, n)
    local p = AP.Settings(cfg)
    if n == nil then p.layouts = {} return end
    p.layouts[n], p.layouts[tostring(n)] = nil, nil
end

-- Returns true when pip i was moved or sized by hand for n pips.
function AP.HasPipPlace(cfg, n, i)
    local hand = Hand(AP.Settings(cfg), n)
    return hand ~= nil and type(hand[i]) == "table"
end

-- Forgets pip i's own place and size for n pips.
function AP.ClearPipPlace(cfg, n, i)
    local hand = Hand(AP.Settings(cfg), n)
    if not hand then return end
    hand[i] = nil
    if next(hand) == nil then AP.ClearHandLayout(cfg, n) end
end

-- Returns the numbers of pips that have a hand-made layout, in order.
function AP.HandLayoutCounts(cfg)
    local p, out = AP.Settings(cfg), {}
    for k, l in pairs(p.layouts) do
        if type(l) == "table" and tonumber(k) then out[#out + 1] = tonumber(k) end
    end
    table.sort(out)
    return out
end
