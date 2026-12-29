-- NyxStudio/Shared/Edges.lua
-- Last updated: December 24, 2026 3:32am Pacific
--
-- What goes round an icon (its Edge), on every tool: nothing, a plain
-- edge, NyxStudio's ring, one of the nine bar borders, a painted ring or
-- a relic ring.
--   AV.EdgeStyles        the nine borders drawn for icons (round and
--                        square), and AV.EdgePaints, the painted rings
--                        (round), all in Media/Edges
--                        (tools/make_edges.py)
--   AV.EdgeEntry(key)    one entry of either list, by its ringArt key
--   AV.UI.EdgeRow        a row (small picture, name, Change...) with its
--                        gallery window
-- The choice is kept in the settings every tool already has: showRing,
-- showBorder and ringArt ("DEFAULT", a relic's name, or a key here).

local ADDON_NAME, NS = ...
NS.AV = NS.AV or {}
local AV = NS.AV
AV.UI = AV.UI or {}
local UI = NS.UI

local PATH = "Interface\\AddOns\\NyxStudio\\Media\\Edges\\NyxEdge_"

-- size: the texture's width in icon widths. edge: where the picture ends,
-- in icon widths (a glow starts there). tint = false: keeps its own color.
AV.EdgeStyles = {
    { key = "EdgeLine", file = "Line", label = "Line", size = 1.5, edge = 1.11 },
    { key = "EdgeDouble", file = "Double", label = "Double", size = 1.5, edge = 1.2 },
    { key = "EdgeBevel", file = "Bevel", label = "Bevel", size = 1.5, edge = 1.23 },
    { key = "EdgeGlow", file = "Glow", label = "Glow", size = 1.5, edge = 1.08 },
    { key = "EdgeRound", file = "Round", label = "Round", size = 1.5, edge = 1.21 },
    { key = "EdgeBracket", file = "Bracket", label = "Bracket", size = 1.5, edge = 1.18 },
    { key = "EdgeGem", file = "Gem", label = "Gem", size = 1.5, edge = 1.08 },
    { key = "EdgeCut", file = "Cut", label = "Cut", size = 1.5, edge = 1.13 },
    { key = "EdgeShadow", file = "Shadow", label = "Shadow", size = 1.5, edge = 1.0, tint = false },
}
for _, e in ipairs(AV.EdgeStyles) do e.square = true end

-- The painted circle backings with the middle cut out.
AV.EdgePaints = {}
for _, p in ipairs({
    { "Stone", "Stone", { 0.72, 0.7, 0.67 } }, { "MossyStone", "Mossy Stone", { 0.72, 0.66, 0.32 } }, { "Obsidian", "Obsidian", { 0.58, 0.36, 0.87 } }, { "ShadowIron", "Shadow Iron", { 0.71, 0.5, 0.8 } },
    { "Gold", "Gold", { 0.9, 0.64, 0.31 }, 1.36, 1.31 }, { "Vines", "Vines", { 0.6, 0.66, 0.3 } }, { "Branches", "Branches", { 0.72, 0.5, 0.29 } }, { "Feathers", "Feathers", { 0.76, 0.62, 0.52 } }, { "Ember", "Ember", { 0.9, 0.41, 0.2 } },
    { "Storm", "Storm", { 0.48, 0.57, 0.8 } }, { "Storm2", "Storm 2", { 0.48, 0.57, 0.8 } }, { "Frost", "Frost", { 0.47, 0.71, 0.95 } }, { "Moon", "Moon", { 0.54, 0.64, 0.85 } }, { "StarryNight", "Starry Night", { 0.5, 0.57, 0.85 } },
}) do
    AV.EdgePaints[#AV.EdgePaints + 1] = { key = "Paint" .. p[1], file = p[1], label = p[2], main = p[3], size = p[4] or 1.28, edge = p[5] or 1.23, paint = true }
end

local BY_KEY = {}
for _, list in ipairs({ AV.EdgeStyles, AV.EdgePaints }) do
    for _, e in ipairs(list) do BY_KEY[e.key] = e end
end

function AV.EdgeEntry(key) return BY_KEY[key] end

-- Returns the entry drawn for art on a round or square icon: nil for a
-- painted ring on a square one (it shows NyxStudio's square ring).
function AV.EdgeFor(round, art)
    local e = BY_KEY[art]
    if e and (round or e.square) then return e end
    return nil
end

-- Returns the color a border or glow takes to match a ring in r, g, b: a
-- painted ring in its own colors (white) gives its main color.
function AV.EdgeMatchRGB(art, r, g, b)
    local e = BY_KEY[art]
    if e and e.main and AV.IsWhite({ r, g, b }) then return e.main[1], e.main[2], e.main[3] end
    return r, g, b
end

-- Returns the picture of an entry for a round or square icon.
function AV.EdgeFile(e, round)
    return PATH .. e.file .. "_" .. (e.paint and "Paint" or round and "Round" or "Square")
end

--------------------------------------------------------------------------
-- The choice, as one value
-- "NONE", "PLAIN", "BOTH" (NyxStudio's ring over a plain edge; only kept
-- where it was already set), or a ringArt key.
--------------------------------------------------------------------------

-- get(name) reads "shape", "ring", "ringArt", "border".
function AV.EdgeValue(get)
    local ring, border = get("ring"), get("border")
    if not ring then return border and "PLAIN" or "NONE" end
    local round = get("shape") ~= "SQUARE"
    local art = AV.CleanRingArt(get("ringArt"))
    if art ~= "DEFAULT" and not round and not AV.EdgeFor(false, art) then art = "DEFAULT" end
    if art == "DEFAULT" and border then return "BOTH" end
    return art
end

-- Returns true when a choice needs a round icon.
function AV.EdgeIsRoundOnly(value)
    if value == "NONE" or value == "PLAIN" or value == "BOTH" or value == "DEFAULT" then return false end
    local e = BY_KEY[value]
    return not (e and e.square)
end

-- Returns true when a choice has colors of its own (painted and relic).
function AV.EdgeHasOwnColors(value)
    local e = BY_KEY[value]
    if e then return e.paint or false end
    return AV.EdgeIsRoundOnly(value)
end

-- Returns true when a choice takes a color (all but none and Shadow).
function AV.EdgeTakesColor(value)
    local e = BY_KEY[value]
    return value ~= "NONE" and not (e and e.tint == false)
end

-- Returns a choice's name.
function AV.EdgeLabel(value)
    if value == "NONE" then return "None" end
    if value == "PLAIN" then return "Plain edge" end
    if value == "DEFAULT" then return "Nyx ring" end
    if value == "BOTH" then return "Nyx ring + plain edge" end
    local e = BY_KEY[value]
    return e and e.label or (tostring(value) .. " relic")
end

-- Saves a choice through set(name, v). A painted or relic ring makes the
-- icon round and starts in its own colors.
function AV.SetEdge(set, value, was)
    if AV.EdgeIsRoundOnly(value) then set("shape", "ROUND") end
    set("ring", value ~= "NONE" and value ~= "PLAIN")
    set("border", value == "PLAIN" or value == "BOTH")
    if value == "NONE" or value == "PLAIN" then return end
    set("ringArt", value == "BOTH" and "DEFAULT" or value)
    if AV.EdgeHasOwnColors(value) and not (was and AV.EdgeHasOwnColors(was)) then
        set("ringMatch", false)
        set("ringColor", { 1, 1, 1, 1 })
    end
end

--------------------------------------------------------------------------
-- A sample icon with its edge
--------------------------------------------------------------------------

local SAMPLE_ICON = "Interface\\Icons\\Spell_Nature_Lightning"
local ROUND_MASK = "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask"

-- Returns a sample frame, size across. sample:Draw(value, round, color)
-- draws the choice round it.
local function NewSample(parent, size)
    local s = CreateFrame("Frame", nil, parent)
    s:SetSize(size, size)
    s.plain = s:CreateTexture(nil, "BACKGROUND")
    s.plainRound = s:CreateTexture(nil, "BACKGROUND")
    s.icon = s:CreateTexture(nil, "ARTWORK")
    s.iconRound = s:CreateTexture(nil, "ARTWORK")
    for _, t in ipairs({ s.icon, s.iconRound }) do
        t:SetAllPoints(s)
        t:SetTexture(SAMPLE_ICON)
    end
    s.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    for _, t in ipairs({ s.plain, s.plainRound }) do
        t:SetPoint("TOPLEFT", s, "TOPLEFT", -2, 2)
        t:SetPoint("BOTTOMRIGHT", s, "BOTTOMRIGHT", 2, -2)
    end
    for _, t in ipairs({ s.iconRound, s.plainRound }) do
        if type(s.CreateMaskTexture) == "function" then
            local ok, m = pcall(s.CreateMaskTexture, s)
            if ok and m then
                pcall(m.SetTexture, m, ROUND_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
                m:SetAllPoints(t)
                pcall(t.AddMaskTexture, t, m)
            end
        end
    end
    s.ring = s:CreateTexture(nil, "OVERLAY")
    function s:Draw(value, round, color)
        self.icon:SetShown(not round)
        self.iconRound:SetShown(round)
        local plain, ring = value == "PLAIN" or value == "BOTH", value ~= "NONE" and value ~= "PLAIN"
        local c = color or { 1, 1, 1 }
        for _, t in ipairs({ self.plain, self.plainRound }) do t:SetColorTexture(c[1] or 1, c[2] or 1, c[3] or 1, 1) end
        self.plain:SetShown(plain and not round)
        self.plainRound:SetShown(plain and round)
        self.ring:SetShown(ring)
        if not ring then return end
        AV.PlaceIconRing(self.ring, self, size, size, round, value == "BOTH" and "DEFAULT" or value)
        AV.TintRing(self.ring, c)
    end
    return s
end

--------------------------------------------------------------------------
-- The gallery window
-- A pick shows on screen at once; Use this keeps it, and Cancel, Close or
-- Escape puts things back.
--------------------------------------------------------------------------

local EW = {}
AV.EdgeWindow = EW
local COLS, TILE_W, TILE_H, PAD = 9, 78, 80, 14
EW.W, EW.H = PAD * 2 + COLS * (TILE_W + 6) - 6, 690
local NAMES = { "shape", "ring", "border", "ringArt", "ringColor", "ringMatch" }

local function Copy(v)
    if type(v) ~= "table" then return v end
    local c = {}
    for k, x in pairs(v) do c[k] = x end
    return c
end

-- The sections: a heading and its choices.
local function Sections(plain)
    local simple = { "NONE", "DEFAULT" }
    if plain then table.insert(simple, 2, "PLAIN") end
    local styles, paints, relics = {}, {}, {}
    for _, e in ipairs(AV.EdgeStyles) do styles[#styles + 1] = e.key end
    for _, e in ipairs(AV.EdgePaints) do paints[#paints + 1] = e.key end
    for _, k in ipairs(AV.RELIC_RINGS) do relics[#relics + 1] = k end
    return {
        { "Simple", simple }, { "Borders: they take any color", styles },
        { "Painted rings: for round icons", paints }, { "Relic rings: for round icons", relics },
    }
end

function EW:Frame()
    if self.frame then return self.frame end
    local f = AV.UI.FlatWindow("NyxStudioEdgeGallery", self.W, self.H, "Edge", { rightInset = 80, onClose = function() EW:Close(false) end })
    f:SetFrameStrata("DIALOG")
    self.frame, self.tiles, self.heads = f, {}, {}
    self.use = UI.Button(f, 100, 24, "Use this", true)
    self.use:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -PAD, 12)
    self.use:SetScript("OnClick", function() EW:Close(true) end)
    self.cancel = UI.Button(f, 90, 24, "Cancel")
    self.cancel:SetPoint("RIGHT", self.use, "LEFT", -8, 0)
    self.cancel:SetScript("OnClick", function() EW:Close(false) end)
    UI.Tooltip(self.cancel, "Cancel", "Puts it back as it was when you opened this window.")
    self.note = UI.Text(f, "", nil, UI.MUTED)
    self.note:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", PAD, 18)
    f:HookScript("OnHide", function() EW:Close(false) end)
    return f
end

local function Tile(i)
    local t = EW.tiles[i]
    if t then return t end
    t = CreateFrame("Button", nil, EW.frame, "BackdropTemplate")
    t:SetSize(TILE_W, TILE_H)
    t.sample = NewSample(t, 34)
    t.sample:SetPoint("CENTER", t, "CENTER", 0, 8)
    t.label = UI.Text(t, "", nil, nil, TILE_W - 4, "CENTER")
    t.label:SetPoint("BOTTOM", t, "BOTTOM", 0, 4)
    t.label:SetWordWrap(false)
    t:SetScript("OnClick", function(self)
        local row = EW.current
        if not row then return end
        AV.SetEdge(row.opts.set, self.value, AV.EdgeValue(row.opts.get))
        row.opts.changed()
        row:Refresh()
        EW:Draw()
    end)
    t:SetScript("OnEnter", function(self) pcall(self.SetBackdropBorderColor, self, UI.HoverColor()) end)
    t:SetScript("OnLeave", function() EW:Draw() end)
    EW.tiles[i] = t
    return t
end

function EW:Draw()
    local row = self.current
    if not row then return end
    local get = row.opts.get
    local now, square = AV.EdgeValue(get), get("shape") == "SQUARE"
    local n, y = 0, -40
    for i, sec in ipairs(Sections(row.opts.plain)) do
        local head = self.heads[i]
        if not head then
            head = UI.Text(self.frame, sec[1], "GameFontNormalSmall")
            self.heads[i] = head
        end
        head:ClearAllPoints()
        head:SetPoint("TOPLEFT", self.frame, "TOPLEFT", PAD, y)
        for j, value in ipairs(sec[2]) do
            n = n + 1
            local t = Tile(n)
            t.value = value
            t.label:SetText((AV.EdgeLabel(value):gsub(" relic$", "")))
            local color = not AV.EdgeHasOwnColors(value) and (value == "PLAIN" and get("borderShown") or get("ringShown")) or nil
            t.sample:Draw(value, not square or AV.EdgeIsRoundOnly(value), color)
            t:ClearAllPoints()
            t:SetPoint("TOPLEFT", self.frame, "TOPLEFT", PAD + ((j - 1) % COLS) * (TILE_W + 6), y - 18 - math.floor((j - 1) / COLS) * (TILE_H + 6))
            local on = value == now or (value == "DEFAULT" and now == "BOTH")
            UI.Flat(t, on and UI.SELECTED_BG or UI.PANEL_BG, on and UI.SELECTED_BORDER or UI.PANEL_BORDER)
            t:Show()
        end
        y = y - 18 - math.ceil(#sec[2] / COLS) * (TILE_H + 6) - 6
    end
    for i = n + 1, #self.tiles do self.tiles[i]:Hide() end
    self.note:SetText(square and "Picking a painted or relic ring makes the icon round." or "Shown on screen while this is open")
end

function EW:Open(row)
    self:Close(true)
    local f = self:Frame()
    self.current = row
    self.was = {}
    for _, k in ipairs(NAMES) do self.was[k] = Copy(row.opts.get(k)) end
    f:Show()
    self:Draw()
    if type(f.Raise) == "function" then pcall(f.Raise, f) end
end

function EW:Close(keep)
    local row = self.current
    if not row then return end
    self.current = nil
    if not keep then
        for _, k in ipairs(NAMES) do
            if self.was[k] ~= nil then row.opts.set(k, self.was[k]) end
        end
        row.opts.changed()
        row:Refresh()
    end
    if self.frame:IsShown() then self.frame:Hide() end
end

--------------------------------------------------------------------------
-- The row
-- opts:
--   get(name), set(name, v)   name is "shape" ("ROUND", "SQUARE"), "ring",
--                 "ringArt", "ringColor", "ringMatch" or "border". get also
--                 takes "ringShown" and "borderShown": the color drawn (nil
--                 for white). A name the tool lacks reads nil and sets
--                 nothing.
--   changed()     after a pick
--   plain         the tool has a plain edge
--------------------------------------------------------------------------

function AV.UI.EdgeRow(parent, w, opts)
    local row = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    row:SetSize(w, 28)
    row.opts = opts
    UI.Flat(row, { 0.03, 0.03, 0.04, 1 }, UI.PANEL_BORDER)
    row.sample = NewSample(row, 16)
    row.sample:SetPoint("LEFT", row, "LEFT", 7, 0)
    row.change = UI.Button(row, 66, 20, "Change...")
    row.change:SetPoint("RIGHT", row, "RIGHT", -4, 0)
    row.change:SetScript("OnClick", function() EW:Open(row) end)
    row.name = UI.Text(row, "")
    row.name:SetPoint("LEFT", row, "LEFT", 31, 0)
    row.name:SetPoint("RIGHT", row.change, "LEFT", -4, 0)
    row.name:SetWordWrap(false)
    UI.Tooltip(row.change, "Edge", "What goes round the icon: nothing, a plain edge, a ring or a border. Painted and relic rings are for round icons.")
    function row:Value() return AV.EdgeValue(self.opts.get) end
    -- Picks a choice, as a click on its tile does.
    function row:Set(value)
        AV.SetEdge(self.opts.set, value, self:Value())
        self.opts.changed()
        self:Refresh()
    end
    function row:Refresh()
        local v = self:Value()
        self.name:SetText(AV.EdgeLabel(v))
        self.sample:Draw(v, self.opts.get("shape") ~= "SQUARE", (v == "PLAIN" or v == "BOTH") and self.opts.get("borderShown") or self.opts.get("ringShown"))
    end
    return row
end
