-- NyxStudio/Modules/Pips/Backings.lua
-- Last updated: December 6, 2026 10:04pm Pacific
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
--   each     behind each pip: "NONE", "CIRCLE" or "DOME"
--   eachSize the piece behind each pip, as a share of the pip's size
--   tint     nil, or { r, g, b } multiplied into the art
--   x, y     how far the backing is moved from the pips (Layout.lua),
--            for a Nyx backing and any picture alike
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
AP.BACKING_EACH_MIN, AP.BACKING_EACH_MAX, AP.BACKING_EACH_DEFAULT = 1, 2.5, 1.5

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
local EACH_OK = { NONE = true, CIRCLE = true, DOME = true }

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
    local s = tonumber(b.eachSize)
    if not s or s ~= s then s = AP.BACKING_EACH_DEFAULT end
    b.eachSize = math.max(AP.BACKING_EACH_MIN, math.min(AP.BACKING_EACH_MAX, s))
    if b.tint ~= nil and type(b.tint) ~= "table" then b.tint = nil end
end

-- Returns a texture on bar's frame for slot name, made once, drawn
-- under the pips. bar is any table with a frame field (a pip group, or
-- a holder for a Cast Bar or Resource Bars bar); the textures are kept
-- in its nyxBack field.
local function Piece(bar, name, sub)
    bar.nyxBack = bar.nyxBack or {}
    local t = bar.nyxBack[name]
    if not t then
        t = bar.frame:CreateTexture(nil, "BACKGROUND", nil, sub or -7)
        bar.nyxBack[name] = t
    end
    return t
end

-- Paints texture t with path, in the backing's tint, the right way up.
local function Paint(t, path, tint, coords)
    t:SetTexture(path)
    if coords then t:SetTexCoord(unpack(coords)) else t:SetTexCoord(0, 1, 0, 1) end
    local c = tint or { 1, 1, 1 }
    t:SetVertexColor(c[1] or 1, c[2] or 1, c[3] or 1, 1)
    t:Show()
end

-- Hides every Nyx backing piece on bar from index first of the per-pip
-- pieces on (all of them when first is 1), and the group pieces when
-- group is true.
local function HideFrom(bar, first, group)
    if not bar.nyxBack then return end
    for name, t in pairs(bar.nyxBack) do
        local i = type(name) == "string" and tonumber(name:match("^pip(%d+)$"))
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

-- Draws bar's Nyx backing from its settings: the piece behind the whole
-- group (reaching past the pips by pad) and the pieces behind each
-- shown pip, all moved by the backing's x and y. total is the number of
-- pips placed.
function AP.ApplyNyxBacking(bar, total)
    local p = AP.Settings(bar.config)
    local b = p.backing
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
        DrawSlantedSlab(bar, m, dist + psize + 2 * pad, psize + 2 * pad, angle, lx + ox, ly + oy, tint)
    elseif b.group == "SLAB" and angle and m.asym then
        -- An uneven material is never turned: no slab behind a diagonal.
    elseif b.group == "SLAB" and not (m.asym and gh > gw) then
        DrawSlab(bar, m, gw + 2 * pad, gh + 2 * pad, tint, ox, oy)
    elseif b.group == "CIRCLE" then
        local d = math.max(gw, gh) + 2 * pad
        local t = Piece(bar, "circle")
        t:ClearAllPoints(); t:SetSize(d, d); t:SetPoint("CENTER", bar.frame, "CENTER", ox, oy)
        Paint(t, AP.NyxBackingPath(m.key, "Circle"), tint)
    elseif b.group == "DOME" then
        local w = math.max(gw, 2 * gh) + 2 * pad
        local t = Piece(bar, "dome")
        t:ClearAllPoints(); t:SetSize(w, w / 2)
        -- Pips in a bowl get the dome upside down, flat edge on top. An
        -- uneven material is never flipped.
        local bowl = not m.asym and AP.Spots and AP.IsBowl((AP.Spots(bar.config, total or 0)))
        if bowl then
            t:SetPoint("TOP", bar.frame, "TOP", ox, oy + pad)
            Paint(t, AP.NyxBackingPath(m.key, "Half"), tint, { 0, 1, 1, 0 })
        else
            t:SetPoint("BOTTOM", bar.frame, "BOTTOM", ox, oy - pad)
            Paint(t, AP.NyxBackingPath(m.key, "Half"), tint)
        end
        bar.nyxDomeFlipped = bowl and true or false
    end
    if b.each ~= "NONE" then
        for i = 1, total or 0 do
            local pip = bar.pips and bar.pips[i]
            if pip then
                local s = (pip:GetWidth() or 0) * b.eachSize
                local t = Piece(bar, "pip" .. i, -6)
                t:ClearAllPoints()
                if b.each == "CIRCLE" then
                    t:SetSize(s, s)
                    t:SetPoint("CENTER", pip, "CENTER", ox, oy)
                    Paint(t, AP.NyxBackingPath(m.key, "Circle"), tint)
                else
                    -- The pip sits in the dome, a little above its flat edge.
                    t:SetSize(s, s / 2)
                    t:SetPoint("BOTTOM", pip, "CENTER", ox, oy - (pip:GetHeight() or 0) * 0.35)
                    Paint(t, AP.NyxBackingPath(m.key, "Half"), tint)
                end
            end
        end
    end
end

--------------------------------------------------------------------------
-- Bar backings: a Nyx slab drawn behind a Cast Bar or Resource Bars bar,
-- reaching past it on every side. A bar's settings are cfg.backing:
--   show   true to draw it
--   nyx    the material key (AP.NYX_BACKINGS)
--   pad    how far it reaches past the bar, in pixels
--   tint   nil, or { r, g, b } multiplied into the art
-- cfg.backing is nil on a bar that never had one.
--   AV.FixBarBacking(b)        puts a backing table in order
--   AV.ApplyBarBacking(owner)  draws owner's backing behind owner.frame
--   AV.UI.BarBackingPanel      the settings panel on Frame & Fill
--------------------------------------------------------------------------

local AV = NS.AV

AV.BAR_BACKING_PAD_MIN, AV.BAR_BACKING_PAD_MAX, AV.BAR_BACKING_PAD_DEFAULT = 0, 40, 8
-- How far a bar's backing can be moved off the bar, each way, in pixels.
AV.BAR_BACKING_MOVE_MAX = 60

local function Pips() return NS:Module("pips") end

-- Puts backing table b in order and returns it; nil stays nil.
function AV.FixBarBacking(b)
    if type(b) ~= "table" then return nil end
    local AP = Pips()
    b.show = b.show and true or false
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

-- Draws owner's backing (owner.config.backing) behind owner.frame, or
-- hides it. The pieces are kept in owner.barBacking, apart from a pip
-- group's own backing pieces. Returns false when the material can't go
-- behind a bar this shape (Moon or Frost on a vertical bar).
function AV.ApplyBarBacking(owner)
    local AP = Pips()
    if not (owner and owner.frame and AP.DrawNyxSlab) then return true end
    local holder = owner.barBacking
    if not holder then
        holder = { frame = owner.frame }
        owner.barBacking = holder
    end
    local b = AV.FixBarBacking(type(owner.config) == "table" and owner.config.backing or nil)
    if not (b and b.show) then
        AP.HideNyxBacking(holder)
        return true
    end
    local w, h = owner.frame:GetWidth() or 0, owner.frame:GetHeight() or 0
    return AP.DrawNyxSlab(holder, b.nyx, w + 2 * b.pad, h + 2 * b.pad, b.tint, b.x, b.y)
end

--------------------------------------------------------------------------
-- The settings panel
--------------------------------------------------------------------------

-- Creates the backing panel at x, y in parent, w wide. opts:
--   get()        the draft's backing table, or nil
--   set(b)       stores b as the draft's backing table
--   changed()    runs after every change
--   vertical()   true when the bar is taller than it is wide
--   noun         what the backing sits behind ("cast bar", "bar")
-- Returns the panel frame; panel:Sync() redraws it from the draft.
function AV.UI.BarBackingPanel(parent, opts)
    local UI = NS.UI
    local AP = Pips()
    local x, y, w = opts.x or 14, opts.y or -44, opts.w or 600
    local noun = opts.noun or "bar"
    local panel = CreateFrame("Frame", nil, parent)
    panel:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    panel:SetSize(w, 280)

    -- The draft's backing, made when asked for.
    local function B(create)
        local b = opts.get()
        if not b and create then
            b = { show = true, nyx = AP.NYX_BACKING_DEFAULT, pad = AV.BAR_BACKING_PAD_DEFAULT }
            opts.set(b)
        end
        return b
    end
    local function Changed()
        AV.FixBarBacking(opts.get())
        if opts.changed then opts.changed() end
        panel:Sync()
    end

    panel.show = UI.At(UI.Check(panel, "Show a backing", function() local b = B(); return b ~= nil and b.show end, function(v)
        local b = B(true)
        b.show = v and true or false
        Changed()
    end), panel, 0, 0)
    UI.Tooltip(panel.show, "Show a backing", "A painted slab behind the " .. noun .. ", reaching past it on every side. It stretches to the " .. noun .. "'s length and stands on end for a vertical " .. noun .. ". The same paintings as Pip Studio's backings.")
    panel.padLabel = UI.At(UI.Text(panel, "Reaches past the " .. noun .. " by", nil, UI.LABEL), panel, 166, -2)
    panel.pad = UI.Slider(panel, 200, AV.BAR_BACKING_PAD_MIN, AV.BAR_BACKING_PAD_MAX, 1,
        function() local b = B(); return b and b.pad or AV.BAR_BACKING_PAD_DEFAULT end,
        function(v) local b = B(true); b.pad = v; Changed() end,
        function(v) return string.format("%d px", math.floor(v + 0.5)) end)
    panel.pad:SetPoint("LEFT", panel.padLabel, "RIGHT", 12, 0)
    UI.Tooltip(panel.pad, "Reaches past the " .. noun .. " by", "How far the slab reaches beyond the " .. noun .. " on every side. The slab is as thick as the " .. noun .. " plus this on both sides.")

    -- The materials, each shown as a small slab.
    panel.thumbs = {}
    local perRow = 7
    local cellW = math.floor(w / perRow)
    for i, m in ipairs(AP.NYX_BACKINGS or {}) do
        local col, row = (i - 1) % perRow, math.floor((i - 1) / perRow)
        local b = CreateFrame("Button", nil, panel, "BackdropTemplate")
        b:SetSize(cellW - 4, 52)
        b:SetPoint("TOPLEFT", panel, "TOPLEFT", col * cellW, -28 - row * 56)
        UI.Flat(b, { 0.05, 0.05, 0.07, 1 }, UI.BORDER)
        local strip = CreateFrame("Frame", nil, b)
        strip:SetSize(cellW - 14, 18)
        strip:SetPoint("TOP", b, "TOP", 0, -9)
        b.strip = { frame = strip }
        AP.DrawNyxSlab(b.strip, m.key, cellW - 14, 18)
        b.label = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        b.label:SetPoint("BOTTOM", b, "BOTTOM", 0, 3)
        b.label:SetWidth(cellW - 6)
        b.label:SetWordWrap(false)
        b.label:SetText(m.label)
        b.key = m.key
        b:SetScript("OnClick", function()
            local bk = B(true)
            bk.nyx, bk.show = m.key, true
            Changed()
        end)
        UI.Tooltip(b, m.label, m.asym and ("Uneven on purpose: never turned or flipped, so it goes only behind a " .. noun .. " that runs left to right.") or "Click to use it.")
        panel.thumbs[i] = b
    end

    local ty = -28 - 2 * 56 - 6
    panel.tintOn = UI.At(UI.Check(panel, "Tint", function() local b = B(); return b ~= nil and b.tint ~= nil end, function(v)
        local b = B(true)
        b.tint = v and { 1, 1, 1 } or nil
        Changed()
    end), panel, 0, ty)
    UI.Tooltip(panel.tintOn, "Tint", "Off: the slab shows its painted colors. On: the color beside it is mixed into it.")
    panel.tint = UI.Swatch(panel, function()
        local b = B()
        local t = b and b.tint or { 1, 1, 1 }
        return t[1], t[2], t[3], 1, t.class
    end, function(r, g, bl, _, cls)
        local b = B(true)
        b.tint = { r, g, bl, class = cls and true or nil }
        Changed()
    end)
    panel.tint:SetPoint("TOPLEFT", panel, "TOPLEFT", 150, ty + 2)
    -- Moves the backing off the bar: sideways and up or down, with Reset.
    local my = ty - 30
    local function Px(v) return string.format("%d px", math.floor(v + 0.5)) end
    local function MoveSlider(field)
        local sl = UI.Slider(panel, 84, -AV.BAR_BACKING_MOVE_MAX, AV.BAR_BACKING_MOVE_MAX, 1,
            function() local b = B(); return b and b[field] or 0 end,
            function(v) local b = B(true); b[field] = v; Changed() end, Px)
        if sl.box then sl.box:SetWidth(56) end
        return sl
    end
    panel.moveLabel = UI.At(UI.Text(panel, "Move it: across", nil, UI.LABEL), panel, 0, my - 6)
    panel.moveX = MoveSlider("x")
    panel.moveX:SetPoint("TOPLEFT", panel, "TOPLEFT", 100, my)
    panel.moveYLabel = UI.At(UI.Text(panel, "up", nil, UI.LABEL), panel, 254, my - 6)
    panel.moveY = MoveSlider("y")
    panel.moveY:SetPoint("TOPLEFT", panel, "TOPLEFT", 276, my)
    panel.moveReset = UI.At(UI.Button(panel, 50, 20, "Reset"), panel, 430, my)
    panel.moveReset:SetScript("OnClick", function()
        local b = B()
        if not b then return end
        b.x, b.y = 0, 0
        Changed()
    end)
    local moveTip = "Moves the backing, not the " .. noun .. ", up to " .. AV.BAR_BACKING_MOVE_MAX .. " px each way. Across: below 0 moves it left. Up: below 0 moves it down."
    UI.Tooltip(panel.moveX, "Move the backing across", moveTip)
    UI.Tooltip(panel.moveY, "Move the backing up", moveTip)
    UI.Tooltip(panel.moveReset, "Reset", "Puts the backing back on the " .. noun .. " (across 0, up 0). Its size and art stay.")
    panel.note = UI.At(UI.Text(panel, "", nil, UI.MUTED, w - 14), panel, 0, my - 32)

    function panel:Sync()
        local b = B()
        local on = b ~= nil and b.show
        if self.show.Refresh then self.show:Refresh() end
        if self.pad.Refresh then self.pad:Refresh() end
        if self.tintOn.Refresh then self.tintOn:Refresh() end
        if self.tint.Refresh then self.tint:Refresh() end
        self.pad:SetAlpha(on and 1 or 0.4)
        self.padLabel:SetAlpha(on and 1 or 0.4)
        self.tint:SetAlpha(b and b.tint and 1 or 0.4)
        for _, ctl in ipairs({ self.moveX, self.moveY }) do
            if ctl.Refresh then ctl:Refresh() end
            ctl:SetAlpha(on and 1 or 0.4)
        end
        self.moveLabel:SetAlpha(on and 1 or 0.4)
        self.moveYLabel:SetAlpha(on and 1 or 0.4)
        self.moveReset:SetEnabled(on and ((b.x or 0) ~= 0 or (b.y or 0) ~= 0) or false)
        local chosen = b and b.nyx or nil
        for _, t in ipairs(self.thumbs) do
            local sel = on and t.key == chosen
            UI.Flat(t, sel and UI.SELECTED_BG or { 0.05, 0.05, 0.07, 1 }, sel and UI.SELECTED_BORDER or UI.BORDER)
            t.label:SetTextColor(sel and 1 or 0.8, sel and 1 or 0.8, sel and 1 or 0.8)
        end
        local m = chosen and AP.NyxBacking(chosen)
        local note = "Drawn behind everything on the " .. noun .. ", its frame included. Click a material to turn the backing on with it."
        if on and m and m.asym and opts.vertical and opts.vertical() then
            note = m.label .. " is uneven on purpose and never turned, so it is not drawn behind a vertical " .. noun .. ". Pick another material, or make the " .. noun .. " run left to right."
        elseif m and m.asym then
            note = m.label .. " is uneven on purpose and never turned, so it shows only while the " .. noun .. " runs left to right."
        end
        self.note:SetText(note)
    end
    return panel
end
