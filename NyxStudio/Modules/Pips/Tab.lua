-- NyxStudio/Modules/Pips/Tab.lua
-- Last updated: December 6, 2026 10:04pm Pacific
--
-- The Pip Studio tab: the list of pip groups on the left and the chosen
-- group's settings on the right, with a preview and sub-tabs: Basics (the
-- resource and the style), Size & Position (pip size, the shape and its
-- spacing, hand-made layouts, the extra point, and where the group sits),
-- Pip Art (the art and its animations), Backing (one picture behind the
-- whole group), Visibility and Each Pip. Every change is saved and shown
-- on screen at once; Undo changes puts the group back as it was at its
-- last Save, or when it was first chosen this session.

local ADDON_NAME, NS = ...
local AV = NS.AV
local UI = NS.UI
local AR = NS:Module("resources")
local AP = NS:Module("pips")

local Tab = {}
AP.Tab = Tab

-- What a pip group's look is: everything but its resource, name, place
-- and on or off (for Import... and Export...).
AP.LOOK_FIELDS = AP.LOOK_FIELDS or { "pip", "pipArt", "overchargeColor", "strata" }

local PAGE_W = NS.PAGE_WIDTH or 788
local PAGE_H = NS.PAGE_HEIGHT or 588
local LIST_W = 260
local EDIT_X = 272
local EDIT_W = PAGE_W - EDIT_X
local ROW_STEP = 28
local LIST_TOP = 32
local PREVIEW_H = 150
local PANEL_Y = -(70 + PREVIEW_H + 8 + 28)
local PANEL_H = PAGE_H + PANEL_Y - 4
local INNER_W = EDIT_W - 28
-- The sub-tabs, in the order every tool uses, with the pips' own tabs:
-- the art in the place other tools show their pictures, Each Pip last.
local SUB_TABS = { "Basics", "Size & Position", "Pip Art", "Backing", "Visibility", "Each Pip" }
local SUB_WIDTHS = { 60, 108, 72, 72, 82, 74 }
Tab.SUB = { basics = 1, place = 2, art = 3, backing = 4, showWhen = 5, each = 6 }
local EACH_TAB, BACKING_TAB = Tab.SUB.each, Tab.SUB.backing
-- The two columns of Size & Position.
local COL_LX, COL_LW = 14, 340
local COL_RX = COL_LX + COL_LW + 20
local COL_RW = INNER_W - COL_LW - 20

Tab.controls = {}
Tab.subTab = 1
Tab.listOffset = 0

local function Track(c) table.insert(Tab.controls, c); return c end

-- Returns the chosen group's saved settings, or nil.
local function C()
    local cfg = AR.db and Tab.selectedId and AR.db.bars[Tab.selectedId]
    return AP.IsGroup(cfg) and cfg or nil
end

-- Returns the chosen group's pip settings (an empty table with none
-- chosen, so a control can be built before a group exists).
local function P()
    local cfg = C()
    return cfg and AP.Settings(cfg) or {}
end

local function Row(c, y, label, control, lw)
    Track(control)
    return control, UI.Row(c, y, label, control, 14, lw or 150)
end

-- How many pips the chosen group shows now (5 or 6 when it can't be read).
local function PipCount()
    local cfg = C()
    local bar = cfg and AP.Live(cfg.id)
    local n = bar and tonumber(bar.pipMax) or 0
    if n < 1 or n > AP.MAX_PIPS then
        n = (cfg and cfg.resource == "RUNES") and 6 or 5
        if cfg and AP.previewExtra[cfg.id] then n = n + 1 end
    end
    return n
end

--------------------------------------------------------------------------
-- Changes
--------------------------------------------------------------------------

-- Shows the chosen group's settings on screen and in the tab after one
-- changed.
function Tab:Changed()
    local cfg = C()
    if not cfg then return end
    AP.Apply(cfg.id)
    self:RefreshEditor()
    self:RefreshList()
end

--------------------------------------------------------------------------
-- List
--------------------------------------------------------------------------

local function VisibleRows()
    return math.max(1, math.floor((PAGE_H - 34 - LIST_TOP - 98) / ROW_STEP))
end

function Tab:RefreshList()
    if not self.built then return end
    local ids = AP.GroupIDs()
    local rowsShown = VisibleRows()
    self.listOffset = math.max(0, math.min(self.listOffset, #ids - rowsShown))
    for i = 1, rowsShown do
        local id = ids[i + self.listOffset]
        local row = self.rows[i]
        if id then
            if not row then
                row = UI.ListRow(self.list, LIST_W - 16, 26)
                row:SetPoint("TOPLEFT", self.list, "TOPLEFT", 8, -LIST_TOP - (i - 1) * ROW_STEP)
                self.rows[i] = row
            end
            local cfg = AR.db.bars[id]
            local shown = cfg.enabled ~= false
            local name = cfg.name or ("Pips " .. tostring(id))
            local label = AR.ResourceLabel(cfg.resource)
            local note = label ~= name and label or nil
            if not shown then note = note and (note .. ", off") or "off" end
            row:SetData(name, note)
            row:SetSelected(id == self.selectedId)
            if shown then row.name:SetTextColor(1, 1, 1) else row.name:SetTextColor(unpack(UI.MUTED)) end
            row:SetToggle(shown, function(v)
                cfg.enabled = v and true or false
                AP.Apply(id)
                Tab:RefreshList()
                Tab:RefreshEditor()
            end)
            row:SetScript("OnClick", function() Tab:Select(id) end)
            row:Show()
        elseif row then
            row:Hide()
        end
    end
    for i = rowsShown + 1, #self.rows do self.rows[i]:Hide() end
    local has = C() ~= nil
    if has then self.deleteBtn:Enable(); self.duplicateBtn:Enable() else self.deleteBtn:Disable(); self.duplicateBtn:Disable() end
    self.emptyNote:SetShown(#ids == 0)
end

-- Chooses a group for editing.
function Tab:Select(id)
    if self.selectedId ~= id then AP.EndPreviews() end
    self.selectedId = id
    self:TakeSnapshot()
    UI.CloseMenu()
    if not self.built then return end
    self:RefreshList()
    self:RefreshEditor()
end

-- Points Undo changes goes back to, by group id: each group's settings
-- when it was first chosen this session, or at its last Save. Choosing
-- another group, or closing the window, does not move them.
Tab.undoPoints = Tab.undoPoints or {}

-- Makes the chosen group's Undo point the current snapshot, taking one
-- from its settings when it has none yet. Points of groups that no
-- longer exist are dropped first, so a new group with the same id starts
-- fresh.
function Tab:TakeSnapshot()
    for id, point in pairs(self.undoPoints) do
        if not (AR.db and AR.db.bars and AR.db.bars[id]) or point.created ~= AR.db.bars[id] then self.undoPoints[id] = nil end
    end
    local cfg = C()
    if not cfg then
        self.snapshot = nil
        return
    end
    if not self.undoPoints[cfg.id] then
        self.undoPoints[cfg.id] = { id = cfg.id, cfg = UI.Copy(cfg), created = cfg }
    end
    self.snapshot = self.undoPoints[cfg.id]
end

-- Save: makes the chosen group's settings now the point Undo changes
-- goes back to.
function Tab:Save()
    local cfg = C()
    if not cfg then return end
    self.undoPoints[cfg.id] = { id = cfg.id, cfg = UI.Copy(cfg), created = cfg }
    self.snapshot = self.undoPoints[cfg.id]
end

-- Undo changes: puts the chosen group back as it was at its last Save,
-- or when it was first chosen this session.
function Tab:Undo()
    local cfg = C()
    if not cfg or not self.snapshot or self.snapshot.id ~= cfg.id then return end
    UI.CopyInto(cfg, UI.Copy(self.snapshot.cfg))
    AP.Apply(cfg.id)
    self:RefreshEditor()
    self:RefreshList()
end

function Tab:NewGroup()
    -- The guided setup opens first, unless it was turned off.
    if AP.Guide and AP.Guide:Offer() then return end
    local id = AP.NewGroup()
    if NS.testMode then local bar = AP.Live(id); if bar then bar:SetTestMode(true) end end
    self:Select(id)
end

function Tab:DuplicateGroup()
    local id = self.selectedId and AP.DuplicateGroup(self.selectedId)
    if id then self:Select(id) end
end

function Tab:ConfirmDelete()
    local cfg = C()
    if not cfg then return end
    local id = cfg.id
    AV.UI.Confirm("NYXSTUDIO_DELETE_PIP_GROUP", ("Delete the pip group \"%s\"?"):format(tostring(cfg.name or id)), "Delete", function()
        AP.DeleteGroup(id)
        Tab.selectedId = AP.GroupIDs()[1]
        Tab:RefreshList()
        Tab:RefreshEditor()
    end)
end

--------------------------------------------------------------------------
-- Preview
-- A copy of the group drawn in the tab, three of its pips full, redrawn
-- when its settings change.
--------------------------------------------------------------------------

local function SameValue(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then return a == b end
    for k, v in pairs(a) do if not SameValue(v, b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end

function Tab:BuildPreview(editor)
    local pv = UI.At(UI.Panel(editor, EDIT_W, PREVIEW_H), editor, EDIT_X, -70)
    local host = CreateFrame("Frame", nil, pv)
    host:SetPoint("TOPLEFT", pv, "TOPLEFT", 4, -4)
    host:SetPoint("BOTTOMRIGHT", pv, "BOTTOMRIGHT", -4, 4)
    pcall(host.SetClipsChildren, host, true)
    self.previewPanel, self.previewHost = pv, host
    self.previewNote = UI.Text(pv, "", nil, UI.MUTED)
    self.previewNote:SetPoint("BOTTOMRIGHT", pv, "BOTTOMRIGHT", -8, 6)
    local wait = 0
    pv:SetScript("OnUpdate", function(_, elapsed)
        wait = wait + (elapsed or 0)
        if wait < 0.2 then return end
        wait = 0
        Tab:RefreshPreview()
    end)
end

-- Redraws the preview when the group's settings (or its number of pips)
-- differ from what it last drew, or force is true.
function Tab:RefreshPreview(force)
    local cfg = C()
    if not cfg or not self.previewHost then return end
    local n = PipCount()
    local key = { cfg = cfg, n = n }
    if not force and self.previewDrawn and SameValue(self.previewDrawn, key) then return end
    self.previewDrawn = UI.Copy(key)
    AR.Try("draw the Pip Studio preview", function()
        local d = UI.Copy(cfg)
        d.enabled, d.anchorFrameName = true, nil
        if not self.previewBar then
            self.previewBar = AR.CreateBar("pippreview", d, { parent = self.previewHost, noBadge = true })
        end
        local bar = self.previewBar
        bar.config = d
        local _, w, h = AP.Spots(d, n)
        local pad = AP.Settings(d).backing.show and AP.Settings(d).backing.pad or 0
        w, h = math.max(8, w + 2 * math.max(0, pad)), math.max(8, h + 2 * math.max(0, pad))
        -- The game's own art reaches past its pip (shadows, glows).
        if AP.BlizzardStyleFor(d) then w, h = w + AP.Settings(d).size * 0.5, h * 1.6 end
        local scale = math.min(1.5, (EDIT_W - 24) / w, (PREVIEW_H - 24) / h)
        bar.frame:SetScale(math.max(0.05, scale))
        local filled = math.min(n, math.max(1, math.floor(n * 0.6 + 0.5)))
        bar.currentValue, bar.maxValue = filled, n
        bar:ApplyAll()
        bar:UpdateValue(filled, n)
    end)
    self.previewNote:SetText(("%d pips%s"):format(n, AP.HasHandLayout(cfg, n) and ", placed by hand" or ""))
end

--------------------------------------------------------------------------
-- Sub-tab: Art
--------------------------------------------------------------------------

-- The Pip art menu's choices: the sets of the theme picked in the Theme
-- menu (Tab.artFilter), keeping the one chosen now.
local function ArtChoices()
    local cfg = C()
    local list = AR.PipSetChoices(Tab.artFilter, cfg and cfg.pipArt and cfg.pipArt.set)
    if list[1] and list[1].value == "NONE" then list[1].text = "Plain squares (no art)" end
    return list
end

-- Builds the Basics sub-tab: what the group shows and in which style.
function Tab:BuildBasics(c)
    self.resource = Row(c, -12, "Resource", UI.Dropdown(c, 220, function()
        local cfg, out = C(), {}
        for _, key in ipairs(AP.PipResources(cfg and cfg.resource)) do out[#out + 1] = { value = key, text = AR.ResourceLabel(key) } end
        return out
    end, function() local cfg = C(); return cfg and cfg.resource end, function(v)
        local cfg = C()
        if not cfg then return end
        -- A group still named after its resource takes the new one's name.
        if cfg.name == AR.ResourceLabel(cfg.resource) then cfg.name = AR.ResourceLabel(v) end
        cfg.resource = v
        Tab:Changed()
    end))
    UI.Tooltip(self.resource, "Resource", "The points this group shows. Only resources that count in points are listed; health, mana, energy and the like are bars, on the Resource Bars tab.")
    self.style = Row(c, -44, "Style", UI.Segment(c, {
        { value = "ICON", text = "Pip art" }, { value = "BLIZZARD", text = "Blizzard style" },
    }, function() return P().style == "BLIZZARD" and "BLIZZARD" or "ICON" end, function(v)
        local cfg = C()
        if not cfg then return end
        local p = AP.Settings(cfg)
        p.style = (v == "BLIZZARD") and "BLIZZARD" or nil
        -- The game's own spacing, the first time.
        local st = AP.BlizzardStyleFor(cfg)
        if st and p.gap == AP.GAP_DEFAULT then p.gap = math.floor(st.gap * p.size + 0.5) end
        Tab:Changed()
    end, 130))
    UI.Tooltip(self.style, "Style", "Pip art: each pip shows the art picked on Pip Art. Blizzard style: the game's own pips, rebuilt from the game's art so they take any size, shape and backing.")
    -- Maelstrom Weapon: stacks 6 to 10 light the same five pips again.
    self.overflow = Track(UI.At(UI.Check(c, "Stacks 6 to 10 on the same pips", function() return P().overflow ~= false end, function(v)
        P().overflow = v and true or false
        Tab:Changed()
    end), c, 164, -76))
    UI.Tooltip(self.overflow, "Stacks 6 to 10 on the same pips", "On: five pips; stacks 6 to 10 light them again in a second appearance (the art's overflow sheet, or gold). Off: ten pips, one per stack.")
    self.styleNote = UI.At(UI.Text(c, "", nil, UI.GOLD, INNER_W), c, 14, -110)
end

-- Builds the Pip Art sub-tab: the picture each pip shows and how it plays.
function Tab:BuildArt(c)
    -- Theme narrows the Pip art menu; it is not saved.
    Tab.artFilter = Tab.artFilter or "ALL"
    self.artTheme = Row(c, -12, "Pip art", UI.Dropdown(c, 118, AR.PipThemeChoices, function() return Tab.artFilter end, function(v)
        Tab.artFilter = v
        if Tab.art and Tab.art.Refresh then Tab.art:Refresh() end
    end, { menuWidth = 200, maxRows = 16 }))
    UI.Tooltip(self.artTheme, "Theme", "Lists only the pip art of one theme (a set shows under its main theme and its second one), the sets with a different design on each pip, or pictures from the game. It does not change your pips.")
    self.art = Track(UI.Dropdown(c, 216, ArtChoices, function()
        local cfg = C()
        local set = cfg and cfg.pipArt and cfg.pipArt.set
        return AR.ValidPipSetKey(set) and set or "NONE"
    end, function(v)
        local cfg = C()
        if not cfg then return end
        cfg.pipArt.set = (v ~= "NONE") and v or nil
        Tab:Changed()
    end, { menuWidth = 440, maxRows = 18 }))
    self.art:SetPoint("LEFT", self.artTheme, "RIGHT", 4, 0)
    UI.Tooltip(self.art, "Pip art", "The picture each pip shows, one for full and one for empty. Painted sets fill and drain with their own animation. Any class can use any set.")
    -- A short note on the chosen set.
    self.setHint = UI.At(UI.Text(c, "", nil, UI.MUTED, INNER_W - 20), c, 14, -48)
    self.animate = Track(UI.At(UI.Check(c, "Play animations", function() return P().animate ~= false end, function(v)
        P().animate = v and true or false
        Tab:Changed()
    end), c, 14, -78))
    UI.Tooltip(self.animate, "Play animations", "On: a pip fills, drains and rests with its art's animation, where the art has one. Off: a pip only swaps between its full and its empty picture.")
    -- Painted art: an empty pip is the frame with a hollow middle, so a
    -- dim grey copy of the full pip sits behind it unless this is off.
    self.emptyBack = Track(UI.At(UI.Check(c, "Dim full picture behind empty pips", function() return P().emptyBack ~= false end, function(v)
        P().emptyBack = v and true or false
        Tab:Changed()
    end), c, 14, -104))
    UI.Tooltip(self.emptyBack, "Dim full picture behind empty pips", "Painted pip art draws an empty pip as its frame with a see-through middle. On: a dim grey copy of the full pip shows behind it, so empty pips read as solid. Off: empty pips are see-through in the middle.")
    self.transition = Row(c, -134, "Game art pips fill with", UI.Dropdown(c, 220, AR.TransitionChoices, function()
        local cfg = C()
        return AR.PipTransition(cfg and cfg.pipArt)
    end, function(v)
        local cfg = C()
        if not cfg then return end
        cfg.pipArt.transition = v
        Tab:Changed()
    end))
    UI.Tooltip(self.transition, "Game art pips fill with", "For pip art made from one of the game's still pictures: what plays when a pip fills or empties. Painted and animated sets have their own.")
    -- Maelstrom Weapon: the overcharge color, and what it does to this art.
    self.overColor, self.overColorLabel = Row(c, -164, "Overcharge color", UI.Swatch(c, function()
        local col = AR.OverchargeColor(C())
        return col[1], col[2], col[3], 1, col.class
    end, function(r, g, b, _, cls)
        local cfg = C()
        if not cfg then return end
        cfg.overchargeColor = NS.ClassColorTable(r, g, b, 1, cls)
        Tab:Changed()
    end))
    UI.Tooltip(self.overColor, "Overcharge color", "Maelstrom Weapon: the color of a pip lit again by stacks 6 to 10. Art made with overcharge art takes it in its glow only; any other art is tinted whole.")
    self.artNote = UI.At(UI.Text(c, "A pip is only ever full or empty. While Essence or a Rune recharges, the next pip pulses dimly instead of filling part way.", nil, UI.MUTED, INNER_W), c, 14, -198)
    self.packNote = UI.At(UI.Text(c, "", nil, UI.RED, INNER_W), c, 14, -230)
end

-- Builds the Visibility sub-tab: the shared Visibility panel.
function Tab:BuildShowWhen(c)
    self.showWhen = Track(AV.BuildShowWhen(c, 14, -14, { getCfg = C, changed = function() Tab:Changed() end, width = INNER_W, noun = "group" }))
    self.loadOn = self.showWhen
end

--------------------------------------------------------------------------
-- Sub-tab: Size & Position
--------------------------------------------------------------------------

function Tab:BuildShape(c)
    local function Px(v) return string.format("%d px", math.floor(v + 0.5)) end
    local LW = 132
    local function Row2(y, label, control)
        Track(control)
        return control, UI.Row(c, y, label, control, COL_LX, LW)
    end
    UI.Section(c, "Size and shape", COL_LX, -12, COL_LW)
    self.size = Row2(-38, "Pip size", UI.Slider(c, 148, AP.SIZE_MIN, AP.SIZE_MAX, 1,
        function() return P().size or AP.SIZE_DEFAULT end,
        function(v) P().size = v; Tab:Changed() end, Px))
    UI.Tooltip(self.size, "Pip size", "Each pip is a square this many pixels on a side. A pip keeps its shape at any size.")
    self.shape = Row2(-66, "Shape", UI.Dropdown(c, 190, function() return AP.SHAPES end,
        function() return P().shape or "ROW" end,
        function(v) P().shape = v; Tab:Changed() end))
    UI.Tooltip(self.shape, "Shape", "How the pips are laid out. A shape places any number of pips, so when a talent gives you one more point the pips re-space themselves and the shape stays the same.")
    self.gap, self.gapLabel = Row2(-94, "Space between pips", UI.Slider(c, 148, AP.GAP_MIN, AP.GAP_MAX, 1,
        function() return P().gap or AP.GAP_DEFAULT end,
        function(v) P().gap = v; Tab:Changed() end, Px))
    UI.Tooltip(self.gap, "Space between pips", "Pixels between one pip and the next. Below 0 the pips overlap.")
    self.radius, self.radiusLabel = Row2(-94, "Curve radius", UI.Slider(c, 148, AP.RADIUS_MIN, AP.RADIUS_MAX, 1,
        function() return P().radius or AP.RADIUS_DEFAULT end,
        function(v) P().radius = v; Tab:Changed() end, Px))
    UI.Tooltip(self.radius, "Curve radius", "How big the arch, bowl or circle is: the distance from its middle to each pip's middle. It stays the same however many pips there are.")
    self.span, self.spanLabel = Row2(-122, "How far round", UI.Slider(c, 148, AP.SPAN_MIN, AP.SPAN_MAX, 5,
        function() return P().span or AP.SPAN_DEFAULT end,
        function(v) P().span = v; Tab:Changed() end,
        function(v) return string.format("%d°", math.floor(v + 0.5)) end))
    UI.Tooltip(self.span, "How far round", "How much of a circle the arch or bowl covers. 180 is a semicircle; less is a gentler curve.")
    self.extra = Track(UI.At(UI.Check(c, "Preview with the extra point", function()
        local cfg = C()
        return cfg and AP.previewExtra[cfg.id] == true
    end, function(v)
        local cfg = C()
        if not cfg then return end
        AP.SetPreviewExtra(cfg.id, v)
        Tab:RefreshEditor()
    end), c, COL_LX, -156))
    UI.Tooltip(self.extra, "Preview with the extra point", "Shows one more pip than you have now, on screen and here, so you can see and place the point a talent adds without taking the talent. It ends when you leave this tab.")
    self.handReset = UI.At(UI.Button(c, 220, 22, "Back to the shape"), c, COL_LX, -184)
    self.handReset:SetScript("OnClick", function()
        local cfg = C()
        if not cfg then return end
        AP.ClearHandLayout(cfg, PipCount())
        Tab:Changed()
    end)
    UI.Tooltip(self.handReset, "Back to the shape", "Forgets where you placed and sized the pips by hand for the number of pips showing now, and lays them out by the shape again.")
    self.handResetAll = UI.At(UI.Button(c, 220, 22, "Back to the shape, every count"), c, COL_LX, -210)
    self.handResetAll:SetScript("OnClick", function()
        local cfg = C()
        if not cfg then return end
        AP.ClearHandLayout(cfg, nil)
        Tab:Changed()
    end)
    UI.Tooltip(self.handResetAll, "Back to the shape, every count", "Forgets every hand-made layout of this group.")
    self.handNote = UI.At(UI.Text(c, "", nil, UI.MUTED, COL_LW), c, COL_LX, -242)

    -- Where the group sits: the shared Position panel, saved at once.
    self.placePanel = Track(AV.BuildSizePosition(c, COL_RX, -12, {
        getCfg = C, changed = function() Tab:Changed() end, width = COL_RW, labelW = 110, sliderW = 150, noun = "group",
        size = false, layer = true,
        position = {
            excludeFrame = function() local cfg = C(); local bar = cfg and AP.Live(cfg.id); return bar and bar.frame end,
        },
    }))
    self.layerMenu = self.placePanel.layer
end

-- The note about hand-made layouts, for the chosen group.
local function HandNoteText(cfg, n)
    local lines = { "To place pips by hand, turn on Move mode and tick Move individual pips: drag a pip to move it, or its corner to size it. The whole group drags as one with that unticked." }
    local counts = AP.HandLayoutCounts(cfg)
    if #counts > 0 then
        local parts = {}
        for _, k in ipairs(counts) do parts[#parts + 1] = tostring(k) end
        lines[#lines + 1] = ("Placed by hand for: %s pips. Other counts use the shape."):format(table.concat(parts, ", "))
    end
    if AP.CanHaveExtraPoint(cfg.resource) then
        lines[#lines + 1] = ("Talents can change how many %s you have. A hand-made layout only fits the number of pips it was made with, so it is kept one per count: make one for %d, then tick Preview with the extra point and make one for %d. A shape needs no second setup."):format(AR.ResourceLabel(cfg.resource), n, n + 1)
    end
    return table.concat(lines, "\n\n")
end

--------------------------------------------------------------------------
-- Sub-tab: Each Pip
-- Pick one pip, several or all of them, then move, size or give them
-- their own art together. Places and sizes are kept for the number of
-- pips showing now (see Layout.lua); art is kept per pip position.
--------------------------------------------------------------------------

Tab.picked = {}

-- Returns the picked pips' numbers for n pips, in order.
local function Picked(n)
    local out = {}
    for i = 1, n do if Tab.picked[i] then out[#out + 1] = i end end
    return out
end

-- Moves the picked pips by dx, dy pixels and sizes them by a factor.
function Tab:NudgePicked(dx, dy, factor)
    local cfg = C()
    if not cfg then return end
    local n = PipCount()
    for _, i in ipairs(Picked(n)) do
        local x, y, s = AP.PipPlace(cfg, n, i)
        local moved = (dx or 0) ~= 0 or (dy or 0) ~= 0
        AP.SetPipPlace(cfg, n, i, moved and x + dx or nil, moved and y + dy or nil, s * (factor or 1))
    end
    self:Changed()
end

-- Gives the picked pips their own art (a set key), or the group's (nil).
function Tab:SetPickedArt(key)
    local cfg = C()
    if not cfg then return end
    local pa = cfg.pipArt
    if type(pa.slots) ~= "table" then pa.slots = {} end
    for _, i in ipairs(Picked(PipCount())) do pa.slots[i] = key end
    pa.mix = next(pa.slots) ~= nil or nil
    if not pa.mix then pa.slots = nil end
    self:Changed()
end

function Tab:BuildEach(c)
    UI.At(UI.Text(c, "Pips", nil, UI.LABEL), c, 14, -18)
    self.eachPips = {}
    for i = 1, AP.MAX_PIPS do
        local b = UI.Button(c, 30, 30, tostring(i))
        b:SetPoint("TOPLEFT", c, "TOPLEFT", 64 + ((i - 1) % 12) * 34, -10 - math.floor((i - 1) / 12) * 34)
        b:SetScript("OnClick", function()
            Tab.picked[i] = not Tab.picked[i] or nil
            Tab:RefreshEach()
        end)
        UI.Tooltip(b, "Pip " .. i, "Click to pick or unpick this pip. Pick as many as you like; the controls below change them together.")
        self.eachPips[i] = b
    end
    self.pickAll = UI.At(UI.Button(c, 70, 22, "All"), c, 64, -50)
    self.pickAll:SetScript("OnClick", function()
        for i = 1, PipCount() do Tab.picked[i] = true end
        Tab:RefreshEach()
    end)
    self.pickNone = UI.Button(c, 70, 22, "None")
    self.pickNone:SetPoint("LEFT", self.pickAll, "RIGHT", 6, 0)
    self.pickNone:SetScript("OnClick", function() Tab.picked = {}; Tab:RefreshEach() end)
    self.pickedNote = UI.Text(c, "", nil, UI.MUTED)
    self.pickedNote:SetPoint("LEFT", self.pickNone, "RIGHT", 12, 0)

    UI.At(UI.Text(c, "Move", nil, UI.LABEL), c, 14, -98)
    local function Step() return (type(IsShiftKeyDown) == "function" and IsShiftKeyDown()) and 10 or 1 end
    local function Arrow(text, dx, dy, x, y)
        local b = UI.At(UI.Button(c, 56, 22, text), c, x, y)
        b:SetScript("OnClick", function() Tab:NudgePicked(dx * Step(), dy * Step()) end)
        UI.Tooltip(b, text, "Moves the picked pips 1 pixel (10 with Shift held).")
        return b
    end
    self.eachButtons = {
        Arrow("Up", 0, 1, 124, -84), Arrow("Left", -1, 0, 64, -108), Arrow("Right", 1, 0, 184, -108), Arrow("Down", 0, -1, 124, -132),
    }
    UI.At(UI.Text(c, "Size", nil, UI.LABEL), c, 270, -98)
    local smaller = UI.At(UI.Button(c, 70, 22, "Smaller"), c, 310, -94)
    smaller:SetScript("OnClick", function() Tab:NudgePicked(0, 0, 1 / 1.05) end)
    local bigger = UI.Button(c, 70, 22, "Bigger")
    bigger:SetPoint("LEFT", smaller, "RIGHT", 6, 0)
    bigger:SetScript("OnClick", function() Tab:NudgePicked(0, 0, 1.05) end)
    UI.Tooltip(smaller, "Smaller", "Makes the picked pips 5% smaller. They stay square.")
    UI.Tooltip(bigger, "Bigger", "Makes the picked pips 5% bigger. They stay square.")
    self.eachButtons[#self.eachButtons + 1] = smaller
    self.eachButtons[#self.eachButtons + 1] = bigger
    self.eachPlace = UI.At(UI.Text(c, "", nil, UI.MUTED, INNER_W - 300), c, 310, -124)
    self.eachReset = UI.Button(c, 90, 22, "Reset pips")
    self.eachReset:SetPoint("LEFT", bigger, "RIGHT", 12, 0)
    self.eachReset:SetScript("OnClick", function()
        local cfg = C()
        if not cfg then return end
        AP.ClearHandLayout(cfg, PipCount())
        Tab:Changed()
    end)
    UI.Tooltip(self.eachReset, "Reset pips", "Puts every pip back where the shape places it, at the group's size, for the number of pips showing now. Their own art stays (Every pip same as the group takes that off).")

    self.eachArt = UI.Dropdown(c, 360, function()
        local list = { { value = "SAME", text = "Same as the group" } }
        for _, e in ipairs(AR.PipSetChoices()) do
            if e.value ~= "NONE" then list[#list + 1] = e end
        end
        return list
    end, function()
        local cfg = C()
        local picked = Picked(PipCount())
        local slots = cfg and cfg.pipArt and cfg.pipArt.mix and cfg.pipArt.slots or {}
        local key = picked[1] and slots[picked[1]] or nil
        for _, i in ipairs(picked) do if slots[i] ~= key then return nil end end
        return AR.ValidPipSetKey(key) and key or "SAME"
    end, function(v) Tab:SetPickedArt(v ~= "SAME" and v or nil) end, { menuWidth = 440, maxRows = 16 })
    Track(self.eachArt)
    self.eachArtLabel = UI.Row(c, -170, "Art for the picked pips", self.eachArt, 14, 150)
    UI.Tooltip(self.eachArt, "Art for the picked pips", "Gives the picked pips art of their own, in place of the group's. Same as the group puts them back. The art belongs to the pip's position (pip 3 stays pip 3 whatever the number of pips).")
    self.eachNote = UI.At(UI.Text(c, "", nil, UI.MUTED, INNER_W), c, 14, -204)
    self.eachClearArt = UI.At(UI.Button(c, 220, 22, "Every pip same as the group"), c, 14, -262)
    self.eachClearArt:SetScript("OnClick", function()
        local cfg = C()
        if not cfg then return end
        cfg.pipArt.slots, cfg.pipArt.mix = nil, nil
        Tab:Changed()
    end)
end

function Tab:RefreshEach()
    if not self.eachPips then return end
    local cfg = C()
    if not cfg then return end
    local n = PipCount()
    for i = n + 1, AP.MAX_PIPS do self.picked[i] = nil end
    local picked = Picked(n)
    local slots = cfg.pipArt.mix and cfg.pipArt.slots or {}
    for i, b in ipairs(self.eachPips) do
        b:SetShown(i <= n)
        b:SetSelected(self.picked[i] == true)
    end
    self.pickedNote:SetText(#picked == 0 and "Pick one or more pips." or (#picked == n and "All picked." or (#picked .. " picked.")))
    for _, b in ipairs(self.eachButtons) do if #picked > 0 then b:Enable() else b:Disable() end end
    self.eachReset:SetEnabled(AP.HasHandLayout(cfg, n))
    if #picked == 1 then
        local x, y, s = AP.PipPlace(cfg, n, picked[1])
        self.eachPlace:SetText(("Pip %d: %d right, %d up of the middle, %d%% size."):format(picked[1], math.floor(x + 0.5), math.floor(y + 0.5), math.floor(s * 100 + 0.5)))
    else
        self.eachPlace:SetText("")
    end
    local hasSet = AR.GetPipSet(cfg.pipArt.set, cfg.pipArt) ~= nil
    self.eachArt:SetAlpha((hasSet and #picked > 0) and 1 or 0.4)
    self.eachArt:Refresh()
    local lines = { ("Moving or sizing a pip here is the same as dragging it in Move mode: it is kept for %d pips, the number showing now. Reset pips (or Back to the shape on Size & Position) undoes it. A pip that is only sized stays on the shape, so Space between pips still spaces it."):format(n) }
    if not hasSet then lines[#lines + 1] = "Pips can have their own art once the group has art (the Pip Art sub-tab); plain squares have none to swap." end
    self.eachNote:SetText(table.concat(lines, "\n\n"))
    if next(slots) then self.eachClearArt:Enable() else self.eachClearArt:Disable() end
end

--------------------------------------------------------------------------
-- Sub-tab: Backing
--------------------------------------------------------------------------

function Tab:BuildBacking(c)
    self.backingShow = Track(UI.At(UI.Check(c, "Show a backing", function() return P().backing and P().backing.show end, function(v)
        local b = P().backing
        if not b then return end
        b.show = v and true or false
        Tab:Changed()
    end), c, 14, -12))
    UI.Tooltip(self.backingShow, "Show a backing", "Art behind the pips, such as a stone slab the row sits on or a socket behind each pip. It is not part of any pip.")
    self.backingPad = Track(UI.Slider(c, 200, AP.BACKING_PAD_MIN, AP.BACKING_PAD_MAX, 1,
        function() return (P().backing and P().backing.pad) or AP.BACKING_PAD_DEFAULT end,
        function(v) local b = P().backing; if b then b.pad = v; Tab:Changed() end end,
        function(v) return string.format("%d px", math.floor(v + 0.5)) end))
    self.backingPad:SetPoint("TOPLEFT", c, "TOPLEFT", 350, -10)
    self.backingPadLabel = UI.At(UI.Text(c, "Reaches past the pips by", nil, UI.LABEL), c, 180, -14)
    UI.Tooltip(self.backingPad, "Reaches past the pips by", "How far the backing behind the whole group reaches beyond the outermost pips on every side. Below 0 it stops short of them.")
    -- Moves the backing (not the pips): sideways and up or down.
    local function Px(v) return string.format("%d px", math.floor(v + 0.5)) end
    local function MoveSlider(field)
        local sl = Track(UI.Slider(c, 84, -AP.BACKING_MOVE_MAX, AP.BACKING_MOVE_MAX, 1,
            function() return (P().backing and P().backing[field]) or 0 end,
            function(v) local b = P().backing; if b then b[field] = v; Tab:Changed() end end, Px))
        -- A wider value box, so "-60 px" shows whole.
        sl.box:SetWidth(56)
        return sl
    end
    self.backingMoveLabel = UI.At(UI.Text(c, "Move it: across", nil, UI.LABEL), c, 250, -44)
    self.backingMoveX = MoveSlider("x")
    self.backingMoveX:SetPoint("TOPLEFT", c, "TOPLEFT", 350, -38)
    self.backingMoveYLabel = UI.At(UI.Text(c, "up", nil, UI.LABEL), c, 504, -44)
    self.backingMoveY = MoveSlider("y")
    self.backingMoveY:SetPoint("TOPLEFT", c, "TOPLEFT", 526, -38)
    self.backingMoveReset = UI.At(UI.Button(c, 50, 20, "Reset"), c, 680, -38)
    self.backingMoveReset:SetScript("OnClick", function()
        local b = P().backing
        if not b then return end
        b.x, b.y = 0, 0
        Tab:Changed()
    end)
    UI.Tooltip(self.backingMoveReset, "Reset", "Puts the backing back on the pips (across 0, up 0). Its size and art stay.")
    local moveTip = "Moves the backing, not the pips, up to " .. AP.BACKING_MOVE_MAX .. " px each way: for example, move it down so the pips pop out of its top. Across: below 0 moves it left. Up: below 0 moves it down."
    UI.Tooltip(self.backingMoveX, "Move the backing across", moveTip)
    UI.Tooltip(self.backingMoveY, "Move the backing up", moveTip)
    self.backingSource = Track(UI.At(UI.Segment(c, {
        { value = "NYX", text = "Nyx backings" }, { value = "ART", text = "Any picture" },
    }, function() return P().backing and P().backing.source or "NYX" end, function(v)
        local b = P().backing
        if not b then return end
        b.source = v
        b.show = true
        Tab:Changed()
    end, 110), c, 14, -40))

    -- Nyx backings: the materials, then what goes where.
    local nyx = CreateFrame("Frame", nil, c)
    nyx:SetPoint("TOPLEFT", c, "TOPLEFT", 0, -66)
    nyx:SetSize(INNER_W, PANEL_H - 66)
    self.nyxBox = nyx
    self.nyxThumbs = {}
    local perRow, cellW = 7, math.floor(INNER_W / 7)
    for i, m in ipairs(AP.NYX_BACKINGS) do
        local col, row = (i - 1) % perRow, math.floor((i - 1) / perRow)
        local b = CreateFrame("Button", nil, nyx, "BackdropTemplate")
        b:SetSize(cellW - 4, 52)
        b:SetPoint("TOPLEFT", nyx, "TOPLEFT", 14 + col * cellW, -row * 56)
        UI.Flat(b, { 0.05, 0.05, 0.07, 1 }, UI.BORDER)
        b.pic = b:CreateTexture(nil, "ARTWORK")
        b.pic:SetSize(34, 34)
        b.pic:SetPoint("TOP", b, "TOP", 0, -3)
        b.pic:SetTexture(AP.NyxBackingPath(m.key, "Circle"))
        b.label = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        b.label:SetPoint("BOTTOM", b, "BOTTOM", 0, 3)
        b.label:SetWidth(cellW - 6)
        b.label:SetWordWrap(false)
        b.label:SetText(m.label)
        b.key = m.key
        b:SetScript("OnClick", function()
            local bk = P().backing
            if not bk then return end
            bk.nyx, bk.source, bk.show = m.key, "NYX", true
            Tab:Changed()
        end)
        UI.Tooltip(b, m.label, m.asym and "This one is uneven on purpose: it is never turned or flipped, so its slab goes only behind a row." or "Click to use it.")
        self.nyxThumbs[i] = b
    end
    local y = -116
    self.backingGroup = Row(nyx, y, "Behind the group", UI.Segment(nyx, {
        { value = "NONE", text = "None" }, { value = "SLAB", text = "Slab" },
        { value = "CIRCLE", text = "Circle" }, { value = "DOME", text = "Dome" },
    }, function() return P().backing and P().backing.group or "SLAB" end, function(v)
        local b = P().backing
        if b then b.group = v; Tab:Changed() end
    end, 70))
    UI.Tooltip(self.backingGroup, "Behind the group", "One piece behind all the pips. Slab: a plaque that stretches to any number of pips (stands on end for a column). Circle: one round piece, for pips in a circle. Dome: a half circle, flat edge down, for an arch.")
    self.backingEach = Row(nyx, y - 28, "Behind each pip", UI.Segment(nyx, {
        { value = "NONE", text = "None" }, { value = "CIRCLE", text = "Circle" }, { value = "DOME", text = "Dome" },
    }, function() return P().backing and P().backing.each or "NONE" end, function(v)
        local b = P().backing
        if b then b.each = v; Tab:Changed() end
    end, 70))
    UI.Tooltip(self.backingEach, "Behind each pip", "A socket behind every pip: a circle, or a dome the pip sits in. Can go with a piece behind the group.")
    self.backingEachSize, self.backingEachSizeLabel = Row(nyx, y - 56, "Size behind each pip", UI.Slider(nyx, 200, AP.BACKING_EACH_MIN * 100, AP.BACKING_EACH_MAX * 100, 5,
        function() return math.floor(((P().backing and P().backing.eachSize) or AP.BACKING_EACH_DEFAULT) * 100 + 0.5) end,
        function(v) local b = P().backing; if b then b.eachSize = v / 100; Tab:Changed() end end,
        function(v) return string.format("%d%%", math.floor(v + 0.5)) end))
    self.backingTintOn = Track(UI.At(UI.Check(nyx, "Tint", function() return P().backing and P().backing.tint ~= nil end, function(v)
        local b = P().backing
        if not b then return end
        b.tint = v and { 1, 1, 1 } or nil
        Tab:Changed()
    end), nyx, 14, y - 86))
    UI.Tooltip(self.backingTintOn, "Tint", "Off: the backing shows its painted colors. On: the color below is mixed into it.")
    self.backingTint = Track(UI.Swatch(nyx, function()
        local t = P().backing and P().backing.tint or { 1, 1, 1 }
        return t[1], t[2], t[3], 1, t.class
    end, function(r, g, b, _, cls)
        local bk = P().backing
        if not bk then return end
        bk.tint = { r, g, b, class = cls and true or nil }
        Tab:Changed()
    end))
    self.backingTint:SetPoint("TOPLEFT", nyx, "TOPLEFT", 164, y - 84)
    self.nyxNote = UI.At(UI.Text(nyx, "", nil, UI.MUTED, INNER_W - 28), nyx, 14, y - 114)

    self.backingDesigner = AV.UI.ArtDesigner(c, {
        get = function() return P().backing and P().backing.art end,
        set = function(art)
            local b = P().backing
            if not b then return end
            b.art = art
            -- Picking a picture turns the backing on.
            if art then b.show, b.source = true, "ART" end
        end,
        changed = function() Tab:Changed() end,
        defaults = function() return AV.CreateDefaultArtLayerConfig() end,
        target = function()
            local cfg = C()
            local t = { name = "backing" }
            if cfg then
                local _, w, h = AP.Spots(cfg, PipCount())
                local pad = AP.Settings(cfg).backing.pad
                t.width, t.height = math.max(8, w + 2 * pad), math.max(8, h + 2 * pad)
            end
            return t
        end,
        x = 14, y = -70, w = INNER_W, h = PANEL_H - 70 - 12,
        columns = 6, rows = 2,
        look = true, defaultBlend = "BLEND",
        forgetOnRemove = true,
        note = "Any picture can be a backing. Pip art itself is picked on the Pip Art sub-tab.",
    })
end

-- Shows the Nyx backings or the picture designer, by the backing's
-- source, and marks the chosen material.
function Tab:RefreshBacking(p)
    local b = p.backing
    local isNyx = b.source == "NYX"
    self.nyxBox:SetShown(isNyx)
    if self.backingDesigner and self.backingDesigner.frame then self.backingDesigner.frame:SetShown(not isNyx) end
    for _, t in ipairs(self.nyxThumbs) do
        local on = t.key == b.nyx
        UI.Flat(t, on and UI.SELECTED_BG or { 0.05, 0.05, 0.07, 1 }, on and UI.SELECTED_BORDER or UI.BORDER)
        t.label:SetTextColor(on and 1 or 0.8, on and 1 or 0.8, on and 1 or 0.8)
    end
    local each = b.each ~= "NONE"
    self.backingEachSize:SetAlpha(each and 1 or 0.4)
    self.backingEachSizeLabel:SetAlpha(each and 1 or 0.4)
    self.backingTint:SetAlpha(b.tint and 1 or 0.4)
    self.backingPad:SetAlpha((b.show and (not isNyx or b.group ~= "NONE")) and 1 or 0.4)
    for _, x in ipairs({ self.backingMoveX, self.backingMoveY, self.backingMoveLabel, self.backingMoveYLabel }) do x:SetAlpha(b.show and 1 or 0.4) end
    self.backingMoveReset:SetEnabled(b.show and ((b.x or 0) ~= 0 or (b.y or 0) ~= 0))
    local m = AP.NyxBacking(b.nyx)
    local note = "The pips sit on the plain middle of each piece. Shapes and hand-moved pips work with all of them: a circle of pips inside one Circle, an arch over a Dome, or a socket behind each pip."
    if m and m.asym then note = m.label .. " is uneven on purpose and is never turned or flipped, so its slab goes only behind a row; on a column, use a Circle or Dome behind each pip." end
    self.nyxNote:SetText(note)
end

--------------------------------------------------------------------------
-- Editor
--------------------------------------------------------------------------

function Tab:ShowSubTab(i)
    self.subTab = i
    for k, c in ipairs(self.subPanels) do c:SetShown(k == i) end
    self:RefreshEditor()
end

-- Redraws the editor from the chosen group's saved settings.
function Tab:RefreshEditor()
    if not self.built then return end
    local cfg = C()
    self.editor:SetShown(cfg ~= nil)
    self.noGroup:SetShown(cfg == nil)
    if not cfg then return end
    local p = AP.Settings(cfg)
    UI.Refresh(self.controls)
    local round = AP.IsRound(p.shape)
    local curved = p.shape == "ARCH" or p.shape == "BOWL"
    self.gap:SetShown(not round); self.gapLabel:SetShown(not round)
    self.radius:SetShown(round); self.radiusLabel:SetShown(round)
    self.span:SetShown(curved); self.spanLabel:SetShown(curved)
    local n = PipCount()
    self.handNote:SetText(HandNoteText(cfg, n))
    local hand = AP.HasHandLayout(cfg, n)
    if hand then self.handReset:Enable() else self.handReset:Disable() end
    if #AP.HandLayoutCounts(cfg) > 0 then self.handResetAll:Enable() else self.handResetAll:Disable() end
    -- The transition menu matters only for art made of a still picture.
    local set = AR.GetPipSet(cfg.pipArt and cfg.pipArt.set, cfg.pipArt)
    local still = set and set.still
    self.transition:SetAlpha(still and 1 or 0.4)
    -- The backing behind empty pips matters only for painted (flip) art.
    self.emptyBack:SetAlpha((set and set.flip) and 1 or 0.4)
    self:RefreshSetHint(cfg)
    -- Blizzard style: rebuilt for some resources so far.
    local wants, rebuilt = AP.WantsBlizzardStyle(cfg), AP.BlizzardStyleFor(cfg) ~= nil
    self.art:SetAlpha((wants and rebuilt) and 0.4 or 1)
    -- A resource the game draws no pips for has no Blizzard style; one
    -- with a second round shows its check.
    self.style:SetShown(AP.GameHasPips(cfg.resource))
    local def = AR.GetResourceDef(cfg.resource)
    self.overflow:SetShown(def ~= nil and def.overflowAt ~= nil)
    local mwRound = AR.UsesOverflow(cfg)
    self.overColor:SetShown(mwRound); self.overColorLabel:SetShown(mwRound)
    if wants and not rebuilt then
        local names = {}
        for _, key in ipairs(AP.BlizzardStyleResources()) do names[#names + 1] = AR.ResourceLabel(key) end
        self.styleNote:SetText(("The game has pips of its own for %s. %s have none to rebuild, so this group shows its pip art."):format(table.concat(names, ", "), AR.ResourceLabel(cfg.resource)))
    elseif wants then
        self.styleNote:SetText("Blizzard style: the game's own " .. AR.ResourceLabel(cfg.resource) .. ", rebuilt. The pip art below is not used." .. (AP.BLIZZARD_NOTES[cfg.resource] and (" " .. AP.BLIZZARD_NOTES[cfg.resource]) or ""))
    else
        self.styleNote:SetText(mwRound and AP.OverchargeNote(cfg) or (def and def.secretPips and AP.SECRET_PIPS_NOTE) or "")
    end
    if self.backingDesigner and self.backingDesigner.Sync and self.subTab == BACKING_TAB then self.backingDesigner:Sync() end
    self:RefreshBacking(p)
    self:RefreshEach()
    self.hideBlizzard:Refresh()
    -- The art pack note, as on the Resource Bars tab.
    local needs = AR.PipArtNeedsPack(cfg.pipArt)
    if not needs or AR.EnsurePipPack() or AR.PipPackLoaded() then
        self.packNote:SetText("")
    elseif AR.pipPackWhy == "DISABLED" then
        self.packNote:SetText("The NyxStudio Resource Art addon is turned off, so this art shows blank pips. Turn it on in the AddOns list, then restart the game.")
    else
        self.packNote:SetText("This art needs the NyxStudio Resource Art addon (a separate download), so it shows blank pips for now. Install it, then restart the game.")
    end
    self:RefreshPreview(true)
end

-- Shows a short note on the chosen set (each pip its own design, or a
-- still picture from the game).
function Tab:RefreshSetHint(cfg)
    local set = cfg and AR.GetPipSet(cfg.pipArt and cfg.pipArt.set)
    local tip = set and AR.PipSetTip(set)
    self.setHint:SetText(tip and tip:gsub("\n", " ") or "")
end

function Tab:Build(page)
    self.page = page
    local heading = UI.Heading(page, "Pip Studio", "Your class points as icon pips.")
    self.appliesTo = AV.UI.AppliesTo(page, heading, function() return "this character" end)

    local list = UI.At(UI.Panel(page, LIST_W, PAGE_H - 34), page, 0, -34)
    UI.At(UI.Text(list, "Pip groups", "GameFontNormal"), list, 10, -10)
    self.list, self.rows = list, {}
    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(_, delta)
        Tab.listOffset = Tab.listOffset - (delta or 0)
        Tab:RefreshList()
    end)
    self.emptyNote = UI.At(UI.Text(list, "No pip groups yet.", nil, UI.MUTED, LIST_W - 20), list, 10, -LIST_TOP - 4)
    local new = UI.Button(list, 93, 22, "+ New")
    new:SetPoint("BOTTOMLEFT", list, "BOTTOMLEFT", 8, 34)
    new:SetScript("OnClick", function() Tab:NewGroup() end)
    local dup = UI.Button(list, 93, 22, "Duplicate")
    dup:SetPoint("BOTTOMRIGHT", list, "BOTTOMRIGHT", -8, 34)
    dup:SetScript("OnClick", function() Tab:DuplicateGroup() end)
    local del = UI.Button(list, LIST_W - 16, 22, "Delete")
    del:SetPoint("BOTTOMLEFT", list, "BOTTOMLEFT", 8, 8)
    del:SetScript("OnClick", function() Tab:ConfirmDelete() end)
    self.newBtn, self.duplicateBtn, self.deleteBtn = new, dup, del
    local guide = UI.Button(list, LIST_W - 16, 22, "Guided setup")
    guide:SetPoint("BOTTOMLEFT", list, "BOTTOMLEFT", 8, 62)
    guide:SetScript("OnClick", function() AP.Guide:Open({ step = "style" }) end)
    UI.Tooltip(guide, "Guided setup", "Walks you through making pips: the style, the art and the shape, with samples drawn for your character.")
    self.guideBtn = guide

    self.noGroup = UI.At(UI.Text(page, "Click + New to make a pip group for your class's points. Bars (health, mana, energy and the like) are made on the Resource Bars tab.", nil, UI.MUTED, EDIT_W), page, EDIT_X, -40)

    local editor = CreateFrame("Frame", nil, page)
    editor:SetAllPoints(page)
    self.editor = editor
    local nameLabel = UI.At(UI.Text(editor, "Name", nil, UI.LABEL), editor, EDIT_X, -38)
    self.nameBox = Track(UI.Edit(editor, 160,
        function() local cfg = C(); return cfg and cfg.name or "" end,
        function(text) local cfg = C(); if cfg then cfg.name = text; Tab:RefreshList() end end))
    self.nameBox:SetPoint("LEFT", nameLabel, "RIGHT", 10, 0)
    -- Shown: the same as the tick in the list (and Resource Bars' Shown).
    self.shownCheck = Track(UI.At(UI.Check(editor, "Shown",
        function() local cfg = C(); return cfg ~= nil and cfg.enabled ~= false end,
        function(v)
            local cfg = C()
            if not cfg then return end
            cfg.enabled = v and true or false
            AP.Apply(cfg.id)
            Tab:RefreshList()
        end), editor, EDIT_X + 212, -36))
    UI.Tooltip(self.shownCheck, "Shown", "Turns this pip group on or off at once. A group turned off stays hidden, except in Move mode, where it shows dimmed so you can still place it.")
    self.undoBtn = UI.Button(editor, 120, 22, "Undo changes")
    self.undoBtn:SetPoint("TOPRIGHT", editor, "TOPRIGHT", 0, -34)
    self.undoBtn:SetScript("OnClick", function() Tab:Undo() end)
    UI.Tooltip(self.undoBtn, "Undo changes", "Puts the group back as it was at your last Save, or when you first chose it in the list this session, where it sits too. Closing the window or choosing another group does not change that.")
    self.saveBtn = UI.Button(editor, 70, 22, "Save")
    self.saveBtn:SetPoint("RIGHT", self.undoBtn, "LEFT", -6, 0)
    self.saveBtn:SetScript("OnClick", function() Tab:Save() end)
    UI.Tooltip(self.saveBtn, "Save", "Changes already show and are kept at once. Save makes this the point Undo changes goes back to.")
    self.liveNote = UI.Text(editor, "Changes show on screen at once.", nil, UI.MUTED)
    self.liveNote:SetPoint("RIGHT", self.saveBtn, "LEFT", -10, 0)

    -- Hide Blizzard's: for the whole character, so it sits on the page,
    -- not in a group's editor.
    self.hideBlizzard = UI.Check(page, "Hide Blizzard's", function() return AP.HidesBlizzard() end, function(v)
        AP.SetHideBlizzard(v)
    end)
    -- Import... and Export... (Shared/ImportExport.lua): the chosen
    -- group's look (its pips' size, shape and art, and its backing).
    -- Only while Shared/ImportExport.lua is loaded.
    if AV.UI.ImportExportButtons then
        self.io = AV.UI.ImportExportButtons(page, {
            tool = "pips", what = "pip group",
            export = function()
                local cfg = C()
                return cfg and AV.KeepFields(cfg, AP.LOOK_FIELDS) or nil
            end,
            import = function(data)
                local cfg = C()
                if not cfg then return false, "choose a pip group first." end
                local look = AV.MatchKindsDeep(AV.KeepFields(data, AP.LOOK_FIELDS), cfg)
                if not look or not next(look) then return false, "it holds no pip group settings." end
                for k, v in pairs(look) do cfg[k] = v end
                AP.Settings(cfg)
                Tab:Changed()
                return true
            end,
            exportNote = "The string holds the group's pips (size, shape, art, backing), not its resource or where it sits.",
            importNote = "Paste a NyxStudio pip group string, then click Import. It goes on the group you chose at once; Undo changes takes it back off.",
            importTip = "Paste a pip group string someone shared. It goes on the group you chose at once; Undo changes takes it back off.",
        })
        self.io.export:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, -2)
        self.io.import:SetPoint("RIGHT", self.io.export, "LEFT", -6, 0)
        self.hideBlizzard:SetPoint("RIGHT", self.io.import, "LEFT", -110, 0)
    else
        self.hideBlizzard:SetPoint("TOPRIGHT", page, "TOPRIGHT", -110, -6)
    end
    UI.Tooltip(self.hideBlizzard, "Hide Blizzard's", "Hides the game's own points display for this character: under your player frame, on the Personal Resource Display and on your own nameplate. Untick to bring it back. Acts at once.")

    self:BuildPreview(editor)
    self.strip = UI.At(UI.SubTabs(editor, SUB_TABS, function(i) Tab:ShowSubTab(i) end, SUB_WIDTHS), editor, EDIT_X, PANEL_Y + 28)
    local panel = UI.At(UI.Panel(editor, EDIT_W, PANEL_H), editor, EDIT_X, PANEL_Y)
    self.panel, self.subPanels = panel, {}
    for i = 1, #SUB_TABS do
        local c = CreateFrame("Frame", nil, panel)
        c:SetAllPoints(panel)
        c:Hide()
        self.subPanels[i] = c
    end
    local SUB = Tab.SUB
    self:BuildBasics(self.subPanels[SUB.basics])
    self:BuildShape(self.subPanels[SUB.place])
    self:BuildArt(self.subPanels[SUB.art])
    self:BuildBacking(self.subPanels[SUB.backing])
    self:BuildShowWhen(self.subPanels[SUB.showWhen])
    self:BuildEach(self.subPanels[SUB.each])
    self.built = true
    self.strip:Select(self.subTab)
end

function Tab:OnShow()
    if not AR.db then return end
    if not C() then self.selectedId = AP.GroupIDs()[1] end
    if C() and not (self.snapshot and self.snapshot.id == self.selectedId) then self:TakeSnapshot() end
    self:RefreshList()
    self:RefreshEditor()
end

NS:RegisterTab("pips", {
    build = function(page) Tab:Build(page) end,
    onShow = function() Tab:OnShow() end,
    onHide = function() UI.CloseMenu(); AP.EndPreviews() end,
})
