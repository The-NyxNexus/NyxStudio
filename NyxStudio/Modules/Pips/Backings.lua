-- NyxStudio/Modules/Pips/Backings.lua
-- Last updated: December 24, 2026 3:05am Pacific
--
-- The Nyx backings: painted art drawn behind a pip group (Media/PipBacks).
-- Each material has a full circle, a dome (a half circle, flat edge down)
-- and a slab in three pieces (left cap, a plain middle that stretches,
-- right cap), so one slab fits any number of pips.
--   AP.NYX_BACKINGS        the materials, in the order the picker lists them
--   AP.NyxBacking(key)     one material's entry, or nil
--   AP.NyxBackingPath      the texture path of one piece
--   AP.ApplyNyxBacking     draws a group's Nyx backing (Bar:ApplyPipBacking)
--   AP.DrawNyxSlab         draws one slab behind any frame (the bar
--                          backings at the end of this file)
-- A group's backing settings (cfg.pip.backing, put in order by AP.Settings):
--   source   "NYX" (a Nyx backing) or "ART" (any picture, in art)
--   nyx      the material key
--   group    behind the whole group: "SLAB", "CIRCLE", "DOME" or "NONE"
--            (a dome turns upside down behind pips in a bowl, AP.IsBowl)
--   each     behind each pip: "NONE", "CIRCLE", "DOME" or "PICTURE",
--            whatever is behind the group (December 23, 2026)
--   eachNyx  the material of those circles and domes (nil: nyx)
--   eachArt  the picture behind every pip, and eachArts[i] pip i's own
--   eachSizes[i]  pip i's own eachSize
--   eachSize the piece behind each pip, as a share of the pip's size
--   tint     nil, or { r, g, b } multiplied into the art
--   x, y     how far the backing is moved from the pips (Layout.lua),
--            for a Nyx backing and any picture alike
--   w, h     nil: the backing's size follows the pips (pad). Two numbers:
--            its own size, whatever the pips do, centered x, y from the
--            group's middle (December 23, 2026)
--   front    true: the layer is drawn over the pips, not under them
--   more     further layers, each a table like this one, drawn over the
--            first in order (December 23, 2026)
--   ratioOff true: a corner stretches it freely; otherwise corners keep
--            its shape (sides always stretch)
--   stretched true: a picture pulled out of its own shape by a side
--   name     the layer's name, when the player gave it one; auto is the
--            picture's name, used until then
--   alpha    its opacity, 0 to 1 (nil: 1)
--   eachBox  the piece on every pip, when it was moved or stretched:
--            { w, h, x, y } as shares of the pip's size, from its middle;
--            eachBoxes[i] pip i's own (they win over eachSize, eachSizes)
--   empty    true: there are no layers (the table is kept for its place)
--   split    true: every layer is one piece, for the whole group or for
--            each pip (AP.SplitLayers, December 24, 2026)
-- Asymmetric materials (asym = true: Moon, Frost) are never mirrored or
-- turned: their slab is drawn only behind a group wider than it is tall,
-- and never behind pips in a slanted line. Other materials' slabs turn to
-- lie along pips in a slanted line (AP.SlantedLine).

local ADDON_NAME, NS = ...
local AP = NS:Module("pips")

AP.PIPBACK_PATH = "Interface\\AddOns\\NyxStudio\\Media\\PipBacks\\"

-- key: the file name part; capW: the width of the slab's end cap files
-- in pixels (all pieces are 64 high); capL: where the art starts in the
-- left cap and capR: where it ends in the right cap (the rest is see-
-- through, so it is cut off); second: the file number of a second circle
-- and dome (Storm has two).
AP.NYX_BACKINGS = {
    { key = "Stone", label = "Stone", capW = 64, capL = 9, capR = 57 },
    { key = "MossyStone", label = "Mossy Stone", capW = 128, capL = 66, capR = 75 },
    { key = "Obsidian", label = "Obsidian", capW = 64, capL = 19, capR = 47 },
    { key = "ShadowIron", label = "Shadow Iron", capW = 128, capL = 64, capR = 66 },
    { key = "Gold", label = "Gold", capW = 64, capL = 7, capR = 57 },
    { key = "Vines", label = "Vines", capW = 64, capL = 3, capR = 57 },
    { key = "Branches", label = "Branches", capW = 128, capL = 15, capR = 111 },
    { key = "Feathers", label = "Feathers", capW = 64, capL = 5, capR = 63 },
    { key = "Ember", label = "Ember", capW = 64, capL = 7, capR = 64 },
    { key = "Storm", label = "Storm", capW = 128, capL = 43, capR = 84 },
    { key = "Storm2", label = "Storm 2", capW = 128, capL = 43, capR = 84, file = "Storm", second = 2 },
    { key = "Frost", label = "Frost", capW = 128, capL = 69, capR = 68, asym = true },
    { key = "Moon", label = "Moon", capW = 128, capL = 52, capR = 75, asym = true },
    { key = "StarryNight", label = "Starry Night", capW = 64, capL = 1, capR = 61 },
}
AP.NYX_BACKING_DEFAULT = "Stone"
AP.BACKING_EACH_MIN, AP.BACKING_EACH_MAX, AP.BACKING_EACH_DEFAULT = 0.25, 6, 1.5

local BY_KEY = {}
for _, b in ipairs(AP.NYX_BACKINGS) do BY_KEY[b.key] = b end

-- Returns the material entry for key, or nil.
function AP.NyxBacking(key)
    return BY_KEY[key]
end

-- Returns the texture path of one piece of material key: piece is
-- "Circle", "Half", "SlabLeft", "SlabMiddle" or "SlabRight".
function AP.NyxBackingPath(key, piece)
    local b = BY_KEY[key] or BY_KEY[AP.NYX_BACKING_DEFAULT]
    local name = b.file or b.key
    if piece == "Circle" or piece == "Half" then piece = piece .. (b.second or 1) end
    return AP.PIPBACK_PATH .. "NyxPipBack_" .. name .. "_" .. piece
end

local GROUP_OK = { SLAB = true, CIRCLE = true, DOME = true, NONE = true }
local EACH_OK = { NONE = true, CIRCLE = true, DOME = true, PICTURE = true }

local BOX_KEYS = { "w", "h", "x", "y" }

-- Returns a box on a pip ({ w, h, x, y } in shares of the pip) in range,
-- or nil.
local function FixBox(o)
    if type(o) ~= "table" then return nil end
    local out = {}
    for _, k in ipairs(BOX_KEYS) do
        local v = tonumber(o[k])
        if not v or v ~= v then
            if k == "w" or k == "h" then return nil end
            v = 0
        end
        if k == "w" or k == "h" then v = math.max(0.1, math.min(12, v)) else v = math.max(-12, math.min(12, v)) end
        out[k] = v
    end
    return out
end

-- Puts the Nyx backing settings of backing table b in order: a group
-- that already has a picture keeps it (source "ART"); a new one starts
-- on the default Nyx slab.
function AP.FixBackingSettings(b)
    if b.source ~= "NYX" and b.source ~= "ART" then
        b.source = type(b.art) == "table" and "ART" or "NYX"
    end
    if not BY_KEY[b.nyx] then b.nyx = AP.NYX_BACKING_DEFAULT end
    if not GROUP_OK[b.group] then b.group = "SLAB" end
    if not EACH_OK[b.each] then b.each = "NONE" end
    -- Before December 23, 2026 the pieces behind each pip only showed with
    -- a Nyx backing: one left over under a picture stays off.
    if not b.eachFree then
        if b.source == "ART" then b.each = "NONE" end
        b.eachFree = true
    end
    if not BY_KEY[b.eachNyx] then b.eachNyx = nil end
    if type(b.eachArt) ~= "table" then b.eachArt = nil end
    if type(b.eachArts) ~= "table" then b.eachArts = nil end
    if type(b.eachSizes) == "table" then
        for i, v in pairs(b.eachSizes) do
            v = tonumber(v)
            b.eachSizes[i] = v and v == v and math.max(AP.BACKING_EACH_MIN, math.min(AP.BACKING_EACH_MAX, v)) or nil
        end
        if next(b.eachSizes) == nil then b.eachSizes = nil end
    else
        b.eachSizes = nil
    end
    local s = tonumber(b.eachSize)
    if not s or s ~= s then s = AP.BACKING_EACH_DEFAULT end
    b.eachSize = math.max(AP.BACKING_EACH_MIN, math.min(AP.BACKING_EACH_MAX, s))
    if b.tint ~= nil and type(b.tint) ~= "table" then b.tint = nil end
    b.eachBox = FixBox(b.eachBox)
    if type(b.eachBoxes) == "table" then
        for i, o in pairs(b.eachBoxes) do b.eachBoxes[i] = FixBox(o) end
        if next(b.eachBoxes) == nil then b.eachBoxes = nil end
    else
        b.eachBoxes = nil
    end
    AP.FixLayerExtras(b)
    AP.FixBackingSize(b)
end

-- Puts a layer's name and opacity in order. A layer that is on isn't
-- empty.
function AP.FixLayerExtras(b)
    if b.show then b.empty = nil end
    if type(b.name) ~= "string" or not b.name:match("%S") then b.name = nil end
    if type(b.auto) ~= "string" then b.auto = nil end
    local a = tonumber(b.alpha)
    b.alpha = a and a == a and a < 1 and math.max(0, a) or nil
end

-- Puts a backing's own size in order: both sides or neither.
function AP.FixBackingSize(b)
    local w, h = tonumber(b.w), tonumber(b.h)
    if w and h and w == w and h == h then
        local lo, hi = AP.BACKING_SIZE_MIN, AP.BACKING_SIZE_MAX
        b.w = math.max(lo, math.min(hi, math.floor(w + 0.5)))
        b.h = math.max(lo, math.min(hi, math.floor(h + 0.5)))
    else
        b.w, b.h = nil, nil
    end
    b.ratioOff = b.ratioOff and true or nil
    b.stretched = b.w and b.stretched and true or nil
end

-- Returns true when backing b is a picture still in its own shape.
function AP.BackingKeepsRatio(b)
    return b.source == "ART" and not b.ratioOff and not b.stretched
end

-- Gives a picture with its own size the picture's shape again, at the
-- width it has (after another picture, a crop or a turn).
function AP.MatchPictureRatio(b)
    if not (b and b.w and AP.BackingKeepsRatio(b) and type(b.art) == "table") then return end
    local pw, ph = NS.AV.ArtShownSize(b.art)
    if not pw or pw <= 0 then return end
    b.h = b.w * ph / pw
    AP.FixBackingSize(b)
end

-- Returns the size a resize of backing b starts from: w by h, or for a
-- picture that keeps its shape and still follows the pips, the picture's
-- shape at that width.
function AP.ResizeFrom(b, w, h)
    if not b.w and AP.BackingKeepsRatio(b) and type(b.art) == "table" then
        local pw, ph = NS.AV.ArtShownSize(b.art)
        if pw and pw > 0 then return w, w * ph / pw end
    end
    return w, h
end

-- Draws a picture backing on texture t, centered cx, cy from frame's
-- middle at w by h. At its own size the picture fills that box: the box
-- already has the shape wanted, so nothing is cut off or left empty.
function AP.DrawPictureBacking(t, frame, b, cx, cy, w, h)
    -- A picture fitted inside its box last time must not go back there.
    t.nyxArtInset = nil
    t:ClearAllPoints()
    t:SetSize(math.max(1, w), math.max(1, h))
    t:SetPoint("CENTER", frame, "CENTER", cx, cy)
    local art = b.art
    if b.w and (art.fitMode == "FILL" or art.fitMode == "FIT") then
        art = {}
        for k, v in pairs(b.art) do art[k] = v end
        art.fitMode = "SPAN"
    end
    NS.AV.ApplyArtLayer(t, art)
end

-- Returns a texture on bar's frame for slot name, made once, drawn
-- under the pips. bar is any table with a frame field (a pip group, or
-- a holder for a Cast Bar or Resource Bars bar); the textures are kept
-- in its nyxBack field.
local function Piece(bar, name)
    bar.nyxBack = bar.nyxBack or {}
    local t = bar.nyxBack[name]
    if not t then
        t = bar.frame:CreateTexture(nil, "BACKGROUND", nil, -7)
        bar.nyxBack[name] = t
    end
    AP.PlaceInLayer(bar, t)
    return t
end

-- Puts texture t where holder's layer draws: under the pips or bar on
-- its own frame, or over them on a frame in front. Later layers draw over
-- earlier ones. holder: see AP.DrawBackingLayers.
function AP.PlaceInLayer(holder, t)
    local n = math.max(1, math.min(AP.BACKING_LAYERS_MAX or 12, holder.layerN or 1))
    local host = holder.frontHost or holder.frame
    if t.nyxHost ~= host then
        t.nyxHost = host
        t:SetParent(host)
    end
    if holder.frontHost then
        t:SetDrawLayer(holder.isBar and "OVERLAY" or "ARTWORK", n - 5)
    else
        t:SetDrawLayer("BACKGROUND", n - 8)
    end
end

-- Returns the frame front layers draw on, made once: over the pips, or
-- over a bar and its border but under its text. owner.frontAnchor is the
-- frame its text is on, for a bar.
function AP.FrontHost(owner)
    local f = owner.backingFront
    if not f then
        f = CreateFrame("Frame", nil, owner.frame)
        f:SetAllPoints(owner.frame)
        owner.backingFront = f
    end
    local base = owner.frame:GetFrameLevel() or 0
    local text = owner.frontAnchor
    f:SetFrameLevel(math.min(9000, text and math.max(base + 1, (text:GetFrameLevel() or 1) - 1) or base + 30))
    return f
end

-- Returns a backing's layers in order: the backing itself, then more.
-- None while it is empty.
function AP.Layers(b)
    if type(b) ~= "table" or b.empty then return {} end
    local out = { b }
    for _, l in ipairs(b and b.more or {}) do out[#out + 1] = l end
    return out
end

-- Puts layers (a list) back in backing b: the first becomes b's own
-- settings, the rest its more. b stays the same table.
function AP.SetLayers(b, layers)
    local copies = {}
    for i, l in ipairs(layers) do
        local c = {}
        for k, v in pairs(l) do if k ~= "more" then c[k] = v end end
        copies[i] = c
    end
    local split = b.split
    for k in pairs(b) do b[k] = nil end
    b.split = split
    if #copies == 0 then b.empty, b.show = true, false return end
    for k, v in pairs(copies[1]) do b[k] = v end
    table.remove(copies, 1)
    b.more = #copies > 0 and copies or nil
end

-- Makes every layer of a pip group's backing one piece: a layer that had
-- one for the whole group and one on each pip becomes two, the pip pieces
-- drawn over the group pieces as before. Layers with nothing on them go,
-- and a backing that was never turned on or changed holds none. Runs once for each backing.
function AP.SplitLayers(b)
    if b.split then return end
    local layers = AP.Layers(b)
    local only = #layers == 1 and b or nil
    if only and not b.show and b.source == "NYX" and b.nyx == AP.NYX_BACKING_DEFAULT and b.group == "SLAB" and b.each == "NONE"
        and not b.w and not b.art and not b.tint and (b.x or 0) == 0 and (b.y or 0) == 0 then
        b.empty = true
    end
    local wholes, eaches = {}, {}
    local blank = 0
    for _, l in ipairs(AP.Layers(b)) do
        local whole, each = AP.HasGroupBacking(l), l.each ~= "NONE"
        if whole and each then
            local e = {}
            for k, v in pairs(l) do if k ~= "more" then e[k] = v end end
            e.source, e.group, e.art, e.x, e.y, e.w, e.h = "NYX", "NONE", nil, 0, 0, nil, nil
            e.eachNyx = l.eachNyx or l.nyx
            l.each, l.eachNyx, l.eachArt, l.eachArts, l.eachSizes, l.eachBox, l.eachBoxes = "NONE", nil, nil, nil, nil, nil, nil
            wholes[#wholes + 1], eaches[#eaches + 1] = l, e
        elseif each and not AP.LayerIsBlank(l) then
            eaches[#eaches + 1] = l
        elseif whole then
            wholes[#wholes + 1] = l
        else
            blank = blank + 1
        end
    end
    if blank > 0 or (#eaches > 0 and #wholes > 0) then
        for _, e in ipairs(eaches) do wholes[#wholes + 1] = e end
        AP.SetLayers(b, wholes)
    end
    b.split = true
end

-- Returns true for a layer with a piece on each pip.
function AP.IsEachLayer(l)
    return l.each ~= nil and l.each ~= "NONE"
end

local SHAPE_WORDS = { SLAB = "slab", CIRCLE = "circle", DOME = "dome" }

-- Returns a layer's name: the player's, its picture's, or its painted
-- material and shape.
function AP.LayerName(l)
    if l.name then return l.name end
    local each = AP.IsEachLayer(l)
    if each and l.each == "PICTURE" or not each and l.source == "ART" then
        local art = each and l.eachArt or not each and l.art
        return type(art) == "table" and (l.auto or "Picture") or "No picture yet"
    end
    local m = BY_KEY[each and l.eachNyx or l.nyx] or BY_KEY[AP.NYX_BACKING_DEFAULT]
    local shape = SHAPE_WORDS[each and l.each or l.group or "SLAB"]
    return shape and m.label .. " " .. shape or "Empty layer"
end

-- Returns true when a layer draws nothing whatever its settings.
function AP.LayerIsBlank(l)
    if AP.IsEachLayer(l) then return l.each == "PICTURE" and l.eachArt == nil and l.eachArts == nil end
    return not AP.HasGroupBacking(l)
end

-- Returns how far a backing's layers reach past the pips or bar, for a
-- preview's room: only layers sized to them count.
function AP.BackingReach(b)
    local reach = 0
    for _, l in ipairs(type(b) == "table" and AP.Layers(b) or {}) do
        if l.show and not l.w then reach = math.max(reach, tonumber(l.pad) or 0) end
    end
    return reach
end

-- Paints texture t with path, in the backing's tint, the right way up.
local function Paint(t, path, tint, coords)
    t:SetTexture(NS.AV.NyxFile(path))
    if coords then t:SetTexCoord(unpack(coords)) else t:SetTexCoord(0, 1, 0, 1) end
    local c = tint or { 1, 1, 1 }
    -- A tinted backing is drawn in grey first, so the tint shows true
    -- instead of mixing with the painted colors (requested December 15,
    -- 2026). The game does the grey; no second picture is needed.
    if t.SetDesaturated then t:SetDesaturated(tint ~= nil) end
    t:SetVertexColor(c[1] or 1, c[2] or 1, c[3] or 1, 1)
    t:Show()
end

-- Hides every Nyx backing piece on bar from index first of the per-pip
-- pieces on (all of them when first is 1), and the group pieces when
-- group is true.
local function HideFrom(bar, first, group)
    if not bar.nyxBack then return end
    for name, t in pairs(bar.nyxBack) do
        local i = type(name) == "string" and tonumber(name:match("^pip(%d+)$") or name:match("^pic(%d+)$"))
        if (i and i >= first) or (group and not i) then t:Hide() end
    end
end

-- Hides all of bar's Nyx backing.
function AP.HideNyxBacking(bar)
    HideFrom(bar, 1, true)
end

-- Texture coordinates for the part u0 to u1 of a horizontal piece: as it
-- is, or turned a quarter to stand on end (its left edge at the bottom).
local function Coords(u0, u1, turned)
    if turned then return { u1, 0, u0, 0, u1, 1, u0, 1 } end
    return { u0, u1, 0, 1 }
end

-- Draws the slab: caps at their own shape at the slab's thickness (their
-- see-through outer part cut off), the middle stretched between them. A
-- column turns it (never called for one with a material that must not be
-- turned).
local function DrawSlab(bar, m, w, h, tint, ox, oy)
    ox, oy = ox or 0, oy or 0
    local vertical = h > w and not m.asym
    local thick = vertical and w or h
    local long = vertical and h or w
    local lpx = m.capW - (m.capL or 0)
    local rpx = m.capR or m.capW
    local capL = math.min(thick * lpx / 64, long / 2)
    local capR = math.min(thick * rpx / 64, long / 2)
    local L, M, R = Piece(bar, "slabL"), Piece(bar, "slabM"), Piece(bar, "slabR")
    for _, t in ipairs({ L, M, R }) do
        t:ClearAllPoints()
        if bar.nyxSlabTurned then pcall(t.SetRotation, t, 0) end
    end
    bar.nyxSlabTurned = nil
    Paint(L, AP.NyxBackingPath(m.key, "SlabLeft"), tint, Coords((m.capL or 0) / m.capW, 1, vertical))
    Paint(M, AP.NyxBackingPath(m.key, "SlabMiddle"), tint, Coords(0, 1, vertical))
    Paint(R, AP.NyxBackingPath(m.key, "SlabRight"), tint, Coords(0, rpx / m.capW, vertical))
    local f = bar.frame
    if vertical then
        L:SetSize(thick, capL); L:SetPoint("BOTTOM", f, "CENTER", ox, oy - long / 2)
        R:SetSize(thick, capR); R:SetPoint("TOP", f, "CENTER", ox, oy + long / 2)
        M:SetPoint("BOTTOM", L, "TOP"); M:SetPoint("TOP", R, "BOTTOM"); M:SetWidth(thick)
    else
        L:SetSize(capL, thick); L:SetPoint("LEFT", f, "CENTER", ox - long / 2, oy)
        R:SetSize(capR, thick); R:SetPoint("RIGHT", f, "CENTER", ox + long / 2, oy)
        M:SetPoint("LEFT", L, "RIGHT"); M:SetPoint("RIGHT", R, "LEFT"); M:SetHeight(thick)
    end
    M:SetShown(long - capL - capR > 0.5)
end

-- Returns the line the pips sit on when they sit in a slanted straight
-- line (for example a diagonal shape): its angle in radians, the
-- distance from the first pip's middle to the last's, the line's middle
-- (x, y from the group's middle) and the largest pip size. Returns nil
-- for fewer than two pips, a row, a column, or pips off one line.
function AP.SlantedLine(spots)
    if type(spots) ~= "table" or #spots < 2 then return nil end
    local a, b = spots[1], spots[#spots]
    local dx, dy = b.x - a.x, b.y - a.y
    local dist = math.sqrt(dx * dx + dy * dy)
    if dist < 1 then return nil end
    local size = 0
    for _, sp in ipairs(spots) do size = math.max(size, sp.size or 0) end
    -- Every pip within a quarter of a pip of the line.
    for _, sp in ipairs(spots) do
        local off = math.abs((sp.x - a.x) * dy - (sp.y - a.y) * dx) / dist
        if off > math.max(1, size / 4) then return nil end
    end
    local angle = math.atan2(dy, dx)
    -- Rows and columns are drawn level or on end, not turned.
    local deg = math.abs(math.deg(angle)) % 90
    if deg < AP.SLANT_MIN_DEG or deg > 90 - AP.SLANT_MIN_DEG then return nil end
    -- The slab reads left to right: a line drawn right to left is the
    -- same line turned half a circle.
    if dx < 0 then angle = angle + math.pi end
    if angle > math.pi then angle = angle - 2 * math.pi end
    return angle, dist, (a.x + b.x) / 2, (a.y + b.y) / 2, size
end
-- Lines closer than this to level or upright are drawn level or upright.
AP.SLANT_MIN_DEG = 10

-- Returns true when spots (AP.Spots) curve down like a bowl: three or
-- more pips whose two ends sit higher than the pips between them, on
-- average, by more than a quarter of a pip. A bowl shape does; so do
-- pips placed that way by hand.
function AP.IsBowl(spots)
    if type(spots) ~= "table" or #spots < 3 then return false end
    local a, b = spots[1], spots[#spots]
    local sum, size = 0, 0
    for i = 2, #spots - 1 do sum = sum + spots[i].y end
    for _, sp in ipairs(spots) do size = math.max(size, sp.size or 0) end
    local middle = sum / (#spots - 2)
    return (a.y + b.y) / 2 - middle > math.max(1, size / 4)
end

-- Draws the slab turned to angle (radians) along a line: long pixels end
-- to end and thick across, centered at cx, cy from bar's frame's middle.
-- Each piece is placed along the line and turned with it.
local function DrawSlantedSlab(bar, m, long, thick, angle, cx, cy, tint)
    local lpx = m.capW - (m.capL or 0)
    local rpx = m.capR or m.capW
    local capL = math.min(thick * lpx / 64, long / 2)
    local capR = math.min(thick * rpx / 64, long / 2)
    local mid = long - capL - capR
    local L, M, R = Piece(bar, "slabL"), Piece(bar, "slabM"), Piece(bar, "slabR")
    Paint(L, AP.NyxBackingPath(m.key, "SlabLeft"), tint, Coords((m.capL or 0) / m.capW, 1, false))
    Paint(M, AP.NyxBackingPath(m.key, "SlabMiddle"), tint, Coords(0, 1, false))
    Paint(R, AP.NyxBackingPath(m.key, "SlabRight"), tint, Coords(0, rpx / m.capW, false))
    local ux, uy = math.cos(angle), math.sin(angle)
    -- Each piece's middle, as a distance along the line from its middle.
    local places = {
        { L, capL, -long / 2 + capL / 2 },
        { M, mid, -long / 2 + capL + mid / 2 },
        { R, capR, long / 2 - capR / 2 },
    }
    for _, pc in ipairs(places) do
        local t, len, along = pc[1], pc[2], pc[3]
        t:ClearAllPoints()
        t:SetSize(math.max(1, len), thick)
        t:SetPoint("CENTER", bar.frame, "CENTER", cx + ux * along, cy + uy * along)
        pcall(t.SetRotation, t, angle)
    end
    M:SetShown(mid > 0.5)
    bar.nyxSlabTurned = true
end

-- Draws the slab of material key behind bar's frame, w by h pixels,
-- centered on it, in tint (nil for the painted colors). Hides it instead
-- for a material that must not be turned when h is more than w.
function AP.DrawNyxSlab(bar, key, w, h, tint, ox, oy)
    local m = BY_KEY[key] or BY_KEY[AP.NYX_BACKING_DEFAULT]
    HideFrom(bar, 1, true)
    if m.asym and h > w then return false end
    DrawSlab(bar, m, w, h, tint, ox, oy)
    return true
end

-- Returns true when there is a piece behind the whole group.
function AP.HasGroupBacking(b)
    if b.source == "ART" then return type(b.art) == "table" end
    return b.group ~= "NONE"
end

-- Returns what is on pip i: a picture's settings, or nil, a material's key
-- and its shape. A pip's own (eachArts[i]: a picture, or { nyx, shape })
-- wins over every pip's.
function AP.EachPiece(b, i)
    local own = b.eachArts and b.eachArts[i]
    if type(own) == "table" then
        if own.nyx then return nil, own.nyx, own.shape end
        return own
    end
    if b.each == "PICTURE" then return b.eachArt end
    return nil, b.eachNyx or b.nyx, b.each
end

-- Returns how big the piece on pip i is, as a share of the pip: its own
-- size, or every pip's.
function AP.EachSize(b, i)
    return b.eachSizes and b.eachSizes[i] or b.eachSize
end

-- Returns the box of the piece on pip i (0: every pip's), in shares of the
-- pip's size: width, height, and its middle from the pip's middle.
function AP.EachBox(b, i)
    local own = b.eachBoxes and b.eachBoxes[i]
    if not own and not (b.eachSizes and b.eachSizes[i]) then own = b.eachBox end
    if own then return own.w, own.h, own.x, own.y end
    local s = AP.EachSize(b, i)
    local _, _, shape = AP.EachPiece(b, i)
    -- The pip sits in a dome, a little above its flat edge.
    if shape == "DOME" then return s, s / 2, 0, s / 4 - 0.35 end
    return s, s, 0, 0
end

-- Gives the piece on pip i (0: every pip) a box of its own; nil w puts it
-- back to fitting its pip.
function AP.SetEachBox(b, i, w, h, x, y)
    local box = w and FixBox({ w = w, h = h, x = x, y = y }) or nil
    if i == 0 then
        b.eachBox = box
        if not w then b.eachSize = AP.BACKING_EACH_DEFAULT end
        return
    end
    b.eachBoxes = b.eachBoxes or {}
    b.eachBoxes[i] = box
    if next(b.eachBoxes) == nil then b.eachBoxes = nil end
    if b.eachSizes then
        b.eachSizes[i] = nil
        if next(b.eachSizes) == nil then b.eachSizes = nil end
    end
end

-- Returns true when the piece on pip i (0: every pip) was pulled by hand.
function AP.HasEachBox(b, i)
    if i == 0 then return b.eachBox ~= nil or b.eachSize ~= AP.BACKING_EACH_DEFAULT end
    return (b.eachBoxes and b.eachBoxes[i] ~= nil) or (b.eachSizes and b.eachSizes[i] ~= nil) or false
end

-- Returns where the piece on pip i is: its middle from the group's middle,
-- width and height. nil with no such pip.
function AP.EachRect(bar, b, i)
    local pip = bar.pips and bar.pips[i]
    local spots = AP.Spots(bar.config, bar.pipMax or #(bar.pips or {}))
    local sp = spots and spots[i]
    if not (pip and sp) then return nil end
    local w, h, x, y = AP.EachBox(b, i)
    local ox, oy = b.x or 0, b.y or 0
    if AP.HasGroupBacking(b) then ox, oy = 0, 0 end
    return sp.x + ox + x * sp.size, sp.y + oy + y * sp.size, w * sp.size, h * sp.size, sp.size
end

-- Draws the pieces behind each shown pip: a circle, a dome or a picture.
-- They stay on their pips when there is a piece behind the group to move;
-- on their own, the backing's x and y move them.
function AP.DrawEachBacking(bar, total)
    local b = bar.layerB or AP.Settings(bar.config).backing
    HideFrom(bar, 1, false)
    if b.each == "NONE" then return end
    local ox, oy = b.x or 0, b.y or 0
    if AP.HasGroupBacking(b) then ox, oy = 0, 0 end
    for i = 1, total or 0 do
        local pip = bar.pips and bar.pips[i]
        if pip then
            local size = pip:GetWidth() or 0
            local w, h, x, y = AP.EachBox(b, i)
            local art, key, shape = AP.EachPiece(b, i)
            local t = (art or key) and Piece(bar, (art and "pic" or "pip") .. i)
            if t then
                -- A picture fitted inside its box last time must not go
                -- back there.
                t.nyxArtInset = nil
                t:ClearAllPoints()
                t:SetSize(math.max(1, w * size), math.max(1, h * size))
                t:SetPoint("CENTER", pip, "CENTER", ox + x * size, oy + y * size)
                if art then
                    NS.AV.ApplyArtLayer(t, art)
                else
                    Paint(t, AP.NyxBackingPath(key, shape == "DOME" and "Half" or "Circle"), b.tint)
                end
            end
        end
    end
end

-- Returns where the backing behind a whole pip group is: its middle (x,
-- y from the group's middle), width and height, and the angle a slab is
-- turned to behind a slanted line. nil with no piece behind the group.
-- layer is the layer asked about (the first when left out).
function AP.GroupBackingRect(bar, total, layer)
    local b = layer or bar.layerB or AP.Settings(bar.config).backing
    if b.source == "NYX" and b.group == "NONE" then return nil end
    if b.source == "ART" and type(b.art) ~= "table" then return nil end
    local pad, ox, oy = b.pad or 0, b.x or 0, b.y or 0
    local gw, gh = bar.frame:GetWidth(), bar.frame:GetHeight()
    local spots = AP.Spots and AP.Spots(bar.config, total or 0) or nil
    local m = BY_KEY[b.nyx] or BY_KEY[AP.NYX_BACKING_DEFAULT]
    local angle, dist, lx, ly, psize
    if b.source == "NYX" and b.group == "SLAB" then
        angle, dist, lx, ly, psize = AP.SlantedLine(spots)
        if angle and m.asym then return nil end
    end
    if b.w then return ox, oy, b.w, b.h, angle end
    if angle then return lx + ox, ly + oy, dist + psize + 2 * pad, psize + 2 * pad, angle end
    if b.source == "NYX" and b.group == "CIRCLE" then
        local d = math.max(gw, gh) + 2 * pad
        return ox, oy, d, d
    elseif b.source == "NYX" and b.group == "DOME" then
        local w = math.max(gw, 2 * gh) + 2 * pad
        local off = gh / 2 + pad - w / 4
        if m.asym or not AP.IsBowl(spots) then off = -off end
        return ox, oy + off, w, w / 2
    end
    return ox, oy, gw + 2 * pad, gh + 2 * pad
end

-- Draws bar's Nyx backing from its settings: the piece behind the whole
-- group (reaching past the pips by pad, or at its own size) moved by the
-- backing's x and y. The pieces behind each pip are drawn on their own
-- (AP.DrawEachBacking). total is the number of pips placed.
function AP.ApplyNyxBacking(bar, total)
    local b = bar.layerB or AP.Settings(bar.config).backing
    local m = BY_KEY[b.nyx] or BY_KEY[AP.NYX_BACKING_DEFAULT]
    local tint = b.tint
    local pad = b.pad or 0
    local ox, oy = b.x or 0, b.y or 0
    local gw, gh = bar.frame:GetWidth(), bar.frame:GetHeight()
    HideFrom(bar, 1, true)
    -- Pips in a slanted line (a diagonal) get the slab turned along them.
    local angle, dist, lx, ly, psize
    if b.group == "SLAB" and AP.Spots then angle, dist, lx, ly, psize = AP.SlantedLine((AP.Spots(bar.config, total or 0))) end
    if b.group == "SLAB" and angle and not m.asym then
        if b.w then
            DrawSlantedSlab(bar, m, b.w, b.h, angle, ox, oy, tint)
        else
            DrawSlantedSlab(bar, m, dist + psize + 2 * pad, psize + 2 * pad, angle, lx + ox, ly + oy, tint)
        end
    elseif b.group == "SLAB" and angle and m.asym then
        -- An uneven material is never turned: no slab behind a diagonal.
    elseif b.group == "SLAB" and not (m.asym and (b.h or gh) > (b.w or gw)) then
        DrawSlab(bar, m, b.w or gw + 2 * pad, b.h or gh + 2 * pad, tint, ox, oy)
    elseif b.group == "CIRCLE" then
        local d = math.max(gw, gh) + 2 * pad
        local t = Piece(bar, "circle")
        t:ClearAllPoints(); t:SetSize(b.w or d, b.h or d); t:SetPoint("CENTER", bar.frame, "CENTER", ox, oy)
        Paint(t, AP.NyxBackingPath(m.key, "Circle"), tint)
    elseif b.group == "DOME" then
        local w = math.max(gw, 2 * gh) + 2 * pad
        local t = Piece(bar, "dome")
        t:ClearAllPoints(); t:SetSize(b.w or w, b.h or w / 2)
        -- Pips in a bowl get the dome upside down, flat edge on top. An
        -- uneven material is never flipped.
        local bowl = not m.asym and AP.Spots and AP.IsBowl((AP.Spots(bar.config, total or 0)))
        if b.w then
            t:SetPoint("CENTER", bar.frame, "CENTER", ox, oy)
            Paint(t, AP.NyxBackingPath(m.key, "Half"), tint, bowl and { 0, 1, 1, 0 } or nil)
        elseif bowl then
            t:SetPoint("TOP", bar.frame, "TOP", ox, oy + pad)
            Paint(t, AP.NyxBackingPath(m.key, "Half"), tint, { 0, 1, 1, 0 })
        else
            t:SetPoint("BOTTOM", bar.frame, "BOTTOM", ox, oy - pad)
            Paint(t, AP.NyxBackingPath(m.key, "Half"), tint)
        end
        bar.nyxDomeFlipped = bowl and true or false
    end
end

-- Hides everything one layer drew.
local function HideLayer(holder)
    AP.HideNyxBacking(holder)
    if holder.backingTex then holder.backingTex:Hide() end
end

-- Gives everything a layer drew the layer's opacity.
function AP.FadeLayer(holder, b, tex)
    local a = b.alpha or 1
    for _, t in pairs(holder.nyxBack or {}) do t:SetAlpha(a) end
    if tex then tex:SetAlpha(a) end
end

-- Draws every backing layer of a pip group. Each layer keeps its own
-- pieces in a holder: the group's Bar object for the first, a table in
-- bar.backLayers for each of the others. A holder has frame (what the
-- pieces are placed on), pips, config, layerN (its place in the order),
-- layerB (the layer's settings, while it draws) and frontHost (the frame
-- it draws on when it is in front). total is the number of pips placed.
function AP.DrawBackingLayers(bar, total)
    local layers = AP.Layers(AP.Settings(bar.config).backing)
    bar.backLayers = bar.backLayers or {}
    for n = 1, math.max(#layers, #bar.backLayers + 1) do
        local b, holder = layers[n], bar
        if n > 1 then
            holder = bar.backLayers[n - 1] or {}
            bar.backLayers[n - 1] = holder
            holder.frame, holder.pips, holder.config = bar.frame, bar.pips, bar.config
        end
        holder.layerN = n
        if not (b and b.show) then
            HideLayer(holder)
        else
            holder.layerB = b
            holder.frontHost = b.front and AP.FrontHost(bar) or nil
            if b.source == "ART" then
                AP.HideNyxBacking(holder)
                if type(b.art) == "table" then
                    holder.backingTex = holder.backingTex or bar.frame:CreateTexture(nil, "BACKGROUND", nil, -7)
                    AP.PlaceInLayer(holder, holder.backingTex)
                    AP.DrawPictureBacking(holder.backingTex, bar.frame, b, AP.GroupBackingRect(holder, total))
                elseif holder.backingTex then
                    holder.backingTex:Hide()
                end
            else
                if holder.backingTex then holder.backingTex:Hide() end
                AP.ApplyNyxBacking(holder, total)
            end
            AP.DrawEachBacking(holder, total)
            AP.FadeLayer(holder, b, holder.backingTex)
            holder.layerB = nil
        end
    end
end

--------------------------------------------------------------------------
-- Bar backings: a Nyx slab or any picture drawn behind a Cast Bar or
-- Resource Bars bar, reaching past it on every side or at its own size. A
-- bar's settings are cfg.backing:
--   show   true to draw it
--   nyx    the material key (AP.NYX_BACKINGS)
--   pad    how far it reaches past the bar, in pixels
--   tint   nil, or { r, g, b } multiplied into the art
--   source "NYX" (a Nyx slab) or "ART" (any picture, in art)
--   x, y, w, h, ratioOff, front, more   as for a pip group (top of this
--          file); a front layer is drawn over the bar but under its text
-- cfg.backing is nil on a bar that never had one.
--   AV.FixBarBacking(b)        puts a backing table in order
--   AV.ApplyBarBacking(owner)  draws owner's backing behind owner.frame
--   AV.UI.BarBackingPanel      the settings panel on Frame & Fill
--------------------------------------------------------------------------

local AV = NS.AV

AV.BAR_BACKING_PAD_MIN, AV.BAR_BACKING_PAD_MAX, AV.BAR_BACKING_PAD_DEFAULT = 0, 40, 8
-- How far a bar's backing can be moved off the bar, each way, in pixels.
AV.BAR_BACKING_MOVE_MAX = 3000

local function Pips() return NS:Module("pips") end

-- Puts backing table b in order and returns it; nil stays nil.
function AV.FixBarBacking(b, inner)
    if type(b) ~= "table" then return nil end
    local AP = Pips()
    b.show = b.show and true or false
    if b.source ~= "ART" then b.source = "NYX" end
    b.front = b.front and true or nil
    if inner then
        b.more = nil
    elseif b.more ~= nil then
        local kept = {}
        for _, l in ipairs(type(b.more) == "table" and b.more or {}) do
            if type(l) == "table" and #kept < (AP.BACKING_LAYERS_MAX or 10) - 1 then kept[#kept + 1] = AV.FixBarBacking(l, true) end
        end
        b.more = #kept > 0 and kept or nil
    end
    -- Once for each backing: layers left with no picture go. (After that
    -- a layer just added stays while its picture is being chosen.)
    if not inner and AP.SetLayers and not b.split then
        local kept, blank = {}, false
        for _, l in ipairs(AP.Layers(b)) do
            if l.source == "ART" and type(l.art) ~= "table" then blank = true else kept[#kept + 1] = l end
        end
        if blank then AP.SetLayers(b, kept) end
        b.split = true
    end
    if b.art ~= nil and type(b.art) ~= "table" then b.art = nil end
    if AP.FixBackingSize then AP.FixBackingSize(b) end
    if AP.FixLayerExtras then AP.FixLayerExtras(b) end
    if not (AP.NyxBacking and AP.NyxBacking(b.nyx)) then b.nyx = AP.NYX_BACKING_DEFAULT or "Stone" end
    local pad = tonumber(b.pad)
    if not pad or pad ~= pad then pad = AV.BAR_BACKING_PAD_DEFAULT end
    b.pad = math.max(AV.BAR_BACKING_PAD_MIN, math.min(AV.BAR_BACKING_PAD_MAX, math.floor(pad + 0.5)))
    if b.tint ~= nil and type(b.tint) ~= "table" then b.tint = nil end
    for _, k in ipairs({ "x", "y" }) do
        local v = tonumber(b[k])
        if not v or v ~= v then v = 0 end
        b[k] = math.max(-AV.BAR_BACKING_MOVE_MAX, math.min(AV.BAR_BACKING_MOVE_MAX, math.floor(v + 0.5)))
    end
    return b
end

-- Returns where a bar's backing b is: its middle (x, y from the bar's
-- middle), width and height, for a bar w by h.
function AV.BarBackingRect(b, w, h)
    local pad = b.pad or 0
    return b.x or 0, b.y or 0, b.w or w + 2 * pad, b.h or h + 2 * pad
end

-- Draws owner's backing (owner.config.backing, or the table given while
-- it is being dragged) behind owner.frame, or hides it. The pieces are
-- kept in owner.barBacking, apart from a pip group's own backing pieces.
-- Returns false when the material can't go behind a bar this shape (Moon
-- or Frost on a vertical bar).
function AV.ApplyBarBacking(owner, dragged)
    local AP = Pips()
    if not (owner and owner.frame and AP.DrawNyxSlab) then return true end
    local first = owner.barBacking
    if not first then
        first = { frame = owner.frame, isBar = true, others = {} }
        owner.barBacking = first
    end
    local main = AV.FixBarBacking(dragged or (type(owner.config) == "table" and owner.config.backing) or nil)
    local layers = main and AP.Layers(main) or {}
    local w, h = owner.frame:GetWidth() or 0, owner.frame:GetHeight() or 0
    local fits = true
    for n = 1, math.max(#layers, #first.others + 1) do
        local b, holder = layers[n], first
        if n > 1 then
            holder = first.others[n - 1] or { frame = owner.frame, isBar = true }
            first.others[n - 1] = holder
        end
        holder.layerN = n
        local on = b and b.show
        holder.frontHost = on and b.front and AP.FrontHost(owner) or nil
        local picture = on and b.source == "ART" and b.art
        if not picture and holder.artTex then holder.artTex:Hide() end
        if not on or b.source == "ART" then AP.HideNyxBacking(holder) end
        if on then
            local cx, cy, bw, bh = AV.BarBackingRect(b, w, h)
            if picture then
                holder.artTex = holder.artTex or owner.frame:CreateTexture(nil, "BACKGROUND", nil, -7)
                AP.PlaceInLayer(holder, holder.artTex)
                AP.DrawPictureBacking(holder.artTex, owner.frame, b, cx, cy, bw, bh)
            elseif b.source ~= "ART" then
                local drawn = AP.DrawNyxSlab(holder, b.nyx, bw, bh, b.tint, cx, cy)
                if n == 1 then fits = drawn end
            end
            AP.FadeLayer(holder, b, holder.artTex)
        end
    end
    return fits
end

-- Returns a copy of a bar's backing with every distance times scale, for
-- a preview drawn smaller than the bar. nil stays nil.
function AV.ScaledBarBacking(b, scale)
    if type(b) ~= "table" then return nil end
    local out = {}
    for k, v in pairs(b) do out[k] = v end
    out.pad = (tonumber(b.pad) or AV.BAR_BACKING_PAD_DEFAULT) * scale
    for _, k in ipairs({ "x", "y", "w", "h" }) do out[k] = tonumber(b[k]) and b[k] * scale or nil end
    if type(b.more) == "table" then
        out.more = {}
        for i, l in ipairs(b.more) do out.more[i] = AV.ScaledBarBacking(l, scale) end
    end
    return out
end

--------------------------------------------------------------------------
-- Moving and resizing a layer on screen (December 23, 2026)
-- A box with handles (Shared/PullBox.lua) over the real thing. Drag inside
-- it to move the layer; pull a side to stretch it, a corner to resize it in
-- its shape (or freely, with Keep shape off). One layer at a time. The box
-- sits under NyxStudio's window, so a huge layer never blocks it.
--------------------------------------------------------------------------

AV.BackingEditor = AV.BackingEditor or {}
local Editor = AV.BackingEditor

-- Returns true when layer b's corners keep its shape.
function AP.LayerKeepsShape(b)
    return not b.ratioOff
end

-- Returns the size a pull of layer b by handle sx, sy starts from.
function AP.LayerPullStart(b, w, h, sx, sy)
    if sx ~= 0 and sy ~= 0 then return AP.ResizeFrom(b, w, h) end
    return w, h
end

-- Gives layer b (one for the whole group or bar) the place x, y and size
-- w, h a drag reached. Moving it keeps a size that follows the pips
-- following them.
function AP.PutLayer(b, x, y, w, h, drag)
    local function Round(v, lim) return math.max(-lim, math.min(lim, math.floor(v + 0.5))) end
    local lim = AP.BACKING_MOVE_MAX or 3000
    if drag.sx == 0 and drag.sy == 0 then
        -- x and y are the middle; b.x and b.y may count from elsewhere (a
        -- dome sits off the group's middle).
        drag.bx, drag.by = drag.bx or b.x or 0, drag.by or b.y or 0
        b.x, b.y = Round(drag.bx + x - drag.cx, lim), Round(drag.by + y - drag.cy, lim)
        return
    end
    if b.source == "ART" and (drag.sx == 0 or drag.sy == 0) then b.stretched = true end
    b.x, b.y, b.w, b.h = Round(x, lim), Round(y, lim), w, h
    -- An uneven slab (Moon, Frost) is only drawn lying down.
    local m = b.source ~= "ART" and AP.NyxBacking(b.nyx)
    if m and m.asym and (b.group or "SLAB") == "SLAB" and b.h > b.w then b.h = b.w end
    AP.FixBackingSize(b)
end

local box

-- Returns true while the box is up for these opts.
function Editor.IsOn(opts)
    return Editor.opts ~= nil and (opts == nil or Editor.opts == opts)
end

-- Puts the box over a layer. opts:
--   get()          the layer being edited
--   owner()        the bar on screen ({ frame = ... }), or nil
--   rect(owner)    where the layer is: x, y, width, height, angle
--   put(...)       takes a drag's place (default: AP.PutLayer)
--   redraw(owner)  draws just the layers, while one is dragged
--   changed()      saves, when a drag ends
--   state()        runs when the box goes up or away
-- Returns false when the bar isn't on screen.
function Editor.Start(opts)
    Editor.Stop()
    local owner = opts.owner()
    if not (owner and owner.frame and owner.frame:IsVisible()) then return false end
    if not box then
        box = AV.NewPullBox({
            strata = "HIGH", level = 500, min = AP.BACKING_SIZE_MIN or 8, max = AP.BACKING_SIZE_MAX or 4000,
            color = AV.UI.MOVER_TEAL,
            host = function() local o = Editor.owner; return o and o.frame end,
            rect = function() return Editor.opts.rect(Editor.owner) end,
            keep = function() return AP.LayerKeepsShape(Editor.opts.get()) end,
            start = function(w, h, sx, sy)
                local o = Editor.opts
                if o.start then return o.start(w, h, sx, sy) end
                return AP.LayerPullStart(o.get(), w, h, sx, sy)
            end,
            put = function(x, y, w, h, drag)
                local o = Editor.opts
                if o.put then o.put(x, y, w, h, drag) else AP.PutLayer(o.get(), x, y, w, h, drag) end
                o.redraw(Editor.owner)
            end,
            done = function(moved) if moved and Editor.opts then Editor.opts.changed() end end,
            -- Follows changes made in the window, and ends when the layer or
            -- its bar goes away or another one is chosen.
            idle = function()
                local o = Editor.opts
                local b = o and o.get()
                if not (b and b.show and o.owner() == Editor.owner and box:Fit()) then Editor.Stop() end
            end,
        })
        box.frame:HookScript("OnHide", function() Editor.Stop() end)
        Editor.box, Editor.frame = box, box.frame
    end
    Editor.owner, Editor.opts = owner, opts
    if not box:Fit() then
        Editor.Stop()
        return false
    end
    if opts.state then opts.state() end
    return true
end

-- Takes the box away. A drag still going is kept.
function Editor.Stop()
    local opts = Editor.opts
    if not opts then return end
    if box.drag then box:Stop() end
    Editor.opts = nil
    box:Hide()
    Editor.owner = nil
    box.hostNow = nil
    box.frame:SetParent(UIParent)
    if opts.state then opts.state() end
end
