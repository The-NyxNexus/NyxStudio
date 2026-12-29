-- NyxStudio/Modules/Pips/Tab.lua
-- Last updated: December 29, 2026 10:55am Pacific
--
-- The Pip Studio tab: the list of pip groups on the left and the chosen
-- group on the right, with a big preview and four tabs (December 24, 2026):
-- Basics (the resource, the style, where it sits), Pips (art, shape, size
-- and movement), Layers (art over and under the pips,
-- Shared/LayersPanel.lua) and Visibility.
-- The preview is an editor. On Pips, click a pip to change that one: drag
-- it, pull its corner, or give it art of its own; Ctrl + click picks
-- several; a click on an empty part lets go. On Layers the box is round the
-- layer. Every change is saved and shown on screen at once: there is no
-- Save and no Undo. Presets... at the foot keeps, loads, imports and
-- exports appearances.

local ADDON_NAME, NS = ...
local AV = NS.AV
local UI = NS.UI
local AR = NS:Module("resources")
local AP = NS:Module("pips")

local Tab = {}
AP.Tab = Tab

-- What a pip group's look is: everything but its resource, name, place
-- and on or off (for the Group gallery, presets, Import and Export).
AP.LOOK_FIELDS = AP.LOOK_FIELDS or { "pip", "pipArt", "overchargeColor", "strata" }
AV.LOOK_FIELDS.pips = AV.LOOK_FIELDS.pips or { "pip", "pipArt", "overchargeColor" }

local PAGE_W = NS.PAGE_WIDTH or 788
local PAGE_H = NS.PAGE_HEIGHT or 588
local LIST_W = 260
local EDIT_X = 272
local EDIT_W = PAGE_W - EDIT_X
local ROW_STEP = 28
local LIST_TOP = 32
local PREVIEW_Y, PREVIEW_H = -84, 196
local STRIP_Y = PREVIEW_Y - PREVIEW_H - 8
local PANEL_Y = STRIP_Y - 28
local PANEL_H = PAGE_H + PANEL_Y - 32
local INNER_W = EDIT_W - 28
local SUB_TABS = { "Basics", "Pips", "Layers", "Visibility" }
local SUB_WIDTHS = { 66, 56, 66, 84 }
Tab.SUB = { basics = 1, place = 1, pips = 2, layers = 3, showWhen = 4 }
local PIPS_TAB, LAYERS_TAB = Tab.SUB.pips, Tab.SUB.layers
-- The two columns of Basics.
local COL_LX, COL_LW = 14, 340
local COL_RX = COL_LX + COL_LW + 20
local COL_RW = INNER_W - COL_LW - 20

Tab.controls = {}
Tab.subTab = 1
Tab.listOffset = 0
-- The pips picked in the preview, by number. None: every pip.
Tab.picked = {}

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
    return control, UI.Row(c, y, label, control, 14, lw or 90)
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

-- Returns the picked pips' numbers for n pips, in order.
local function Picked(n)
    local out = {}
    for i = 1, n do if Tab.picked[i] then out[#out + 1] = i end end
    return out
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
    return math.max(1, math.floor((PAGE_H - 34 - LIST_TOP - 74) / ROW_STEP))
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
    if self.selectedId ~= id then
        AP.EndPreviews()
        self.picked = {}
        if self.layers then self.layers.index = nil end
    end
    self.selectedId = id
    UI.CloseMenu()
    if not self.built then return end
    self:RefreshList()
    self:RefreshEditor()
end

-- + New: the guided setup until it's told not to show, then the New window (one you've
-- made, a copy, or a fresh one).
function Tab:NewGroup()
    if AP.Guide and AP.Guide:Offer() then return end
    AR.NewWindow:Open("pips")
end

-- Makes a plain group for a resource and chooses it.
function Tab:MakeGroup(resource)
    local id = AP.NewGroup(resource)
    if NS.testMode then local bar = AP.Live(id); if bar then bar:SetTestMode(true) end end
    self:Select(id)
end

function Tab:DuplicateGroup()
    local id = self.selectedId and AP.DuplicateGroup(self.selectedId)
    if id then self:Select(id) end
end

-- "Make a copy for (spec)": a group of its own that takes the shared one's
-- place on this spec (AR.CopyForSpec).
function Tab:CopyForSpec()
    local from = C()
    local was = from and from.name
    local id = from and AR.CopyForSpec(from.id)
    if not id then return end
    self:Select(id)
    NS.Print(("made %s, your own to change. It takes the place of %s on this spec."):format(AR.db.bars[id].name, was or "the shared group"))
end

function Tab:ConfirmDelete()
    local cfg = C()
    if not cfg then return end
    local id = cfg.id
    AV.UI.Confirm("NYXSTUDIO_DELETE_PIP_GROUP", ("Delete the pip group \"%s\"?"):format(tostring(cfg.name or id)), "Delete", function()
        AP.DeleteGroup(id)
        Tab:Select(AP.GroupIDs()[1])
    end)
end

-- Puts a look (a preset or an import) on the chosen group, after asking:
-- it replaces the one it has, on every character sharing it.
function Tab:LoadLook(look)
    local cfg = C()
    if not cfg then return end
    for k, v in pairs(look) do cfg[k] = UI.Copy(v) end
    AP.Settings(cfg)
    self.picked = {}
    self.layers.index = nil
    self:Changed()
end

function Tab:AskReplace(what, fn)
    local cfg = C()
    if not cfg then return end
    local others = AR.Library and cfg.libraryId and AR.Library.OtherUsers(cfg.libraryId) or {}
    AV.UI.Confirm("NYXSTUDIO_PIPS_REPLACE", what .. " The appearance it has now is replaced"
        .. (#others > 0 and (", on " .. AV.JoinNames(others) .. " too") or "") .. ". Save it as a preset first to keep it.", "Replace it", fn)
end

--------------------------------------------------------------------------
-- Preview
-- A copy of the group drawn in the tab, three of its pips full, redrawn
-- when its settings change, with the boxes that edit it.
--------------------------------------------------------------------------

local function SameValue(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then return a == b end
    for k, v in pairs(a) do if not SameValue(v, b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end

-- Returns the pips a click in the preview changes, after it: Ctrl adds or
-- takes one away, a plain click picks it alone.
function Tab:PickPip(i, add)
    if add == nil then add = IsControlKeyDown and IsControlKeyDown() end
    if add then
        self.picked[i] = not self.picked[i] or nil
    else
        self.picked = { [i] = true }
    end
    self:RefreshEditor()
end

function Tab:PickNone()
    if next(self.picked) == nil then return end
    self.picked = {}
    self:RefreshEditor()
end

-- Gives the picked pips a drag's places. i is the pip pulled.
function Tab:PutPip(i, x, y, w, _, drag)
    local cfg = C()
    if not cfg then return end
    local n, base = PipCount(), P().size
    if not drag.from then
        drag.from = {}
        for _, k in ipairs(Picked(n)) do
            local px, py, s = AP.PipPlace(cfg, n, k)
            drag.from[k] = { x = px, y = py, s = s }
        end
    end
    local lead = drag.from[i]
    if not lead then return end
    local f = w / (base * lead.s)
    for k, was in pairs(drag.from) do
        if drag.sx == 0 and drag.sy == 0 then
            AP.SetPipPlace(cfg, n, k, was.x + x - drag.cx, was.y + y - drag.cy, nil)
        elseif #Picked(n) == 1 then
            AP.SetPipPlace(cfg, n, k, x, y, was.s * f)
        else
            -- Several at once each grow from their own middle.
            AP.SetPipPlace(cfg, n, k, nil, nil, was.s * f)
        end
    end
end

-- Draws a change on screen and in the preview while it is dragged; the
-- preview keeps its scale until the drag ends.
function Tab:DrawDrag()
    local cfg = C()
    local bar = cfg and AP.Live(cfg.id)
    if bar and bar.frame:IsShown() then
        AR.Try("draw the pip group", function() bar:LayoutPipGroup(bar.pipMax or PipCount()) end)
    end
    self:RefreshPreview(true)
end

function Tab:BuildPreview(editor)
    local pv = UI.At(UI.Panel(editor, EDIT_W, PREVIEW_H), editor, EDIT_X, PREVIEW_Y)
    local host = CreateFrame("Frame", nil, pv)
    host:SetPoint("TOPLEFT", pv, "TOPLEFT", 4, -4)
    host:SetPoint("BOTTOMRIGHT", pv, "BOTTOMRIGHT", -4, 4)
    pcall(host.SetClipsChildren, host, true)
    host:EnableMouse(true)
    host:SetScript("OnMouseDown", function() Tab:PickNone() end)
    self.previewPanel, self.previewHost = pv, host
    self.previewHint = UI.Text(pv, "", nil, UI.MUTED)
    self.previewHint:SetPoint("BOTTOMLEFT", pv, "BOTTOMLEFT", 10, 7)
    self.previewNote = UI.Text(pv, "", nil, UI.MUTED)
    self.previewNote:SetPoint("BOTTOMRIGHT", pv, "BOTTOMRIGHT", -10, 7)
    self.pipHits, self.pipBoxes, self.eachBoxes = {}, {}, {}
    local wait = 0
    pv:SetScript("OnUpdate", function(_, elapsed)
        wait = wait + (elapsed or 0)
        if wait < 0.2 then return end
        wait = 0
        Tab:RefreshPreview()
    end)
end

-- Returns the preview's bar frame, once it is drawn.
local function PreviewFrame() return Tab.previewBar and Tab.previewBar.frame end

-- A clickable spot over pip i.
function Tab:PipHit(i)
    local b = self.pipHits[i]
    if not b then
        b = CreateFrame("Button", nil, PreviewFrame())
        b:RegisterForClicks("LeftButtonUp")
        b.ring = {}
        for k = 1, 4 do
            b.ring[k] = b:CreateTexture(nil, "OVERLAY")
            b.ring[k]:SetColorTexture(1, 1, 1, 0.8)
            b.ring[k]:Hide()
        end
        b.ring[1]:SetPoint("TOPLEFT"); b.ring[1]:SetPoint("TOPRIGHT")
        b.ring[2]:SetPoint("BOTTOMLEFT"); b.ring[2]:SetPoint("BOTTOMRIGHT")
        b.ring[3]:SetPoint("TOPLEFT"); b.ring[3]:SetPoint("BOTTOMLEFT")
        b.ring[4]:SetPoint("TOPRIGHT"); b.ring[4]:SetPoint("BOTTOMRIGHT")
        b:SetScript("OnEnter", function(hit) for _, t in ipairs(hit.ring) do t:Show() end end)
        b:SetScript("OnLeave", function(hit) for _, t in ipairs(hit.ring) do t:Hide() end end)
        b:SetScript("OnClick", function() Tab:PickPip(i) end)
        self.pipHits[i] = b
    end
    return b
end

-- The box round picked pip i (Pips), or round the chosen layer's piece on
-- pip i (Layers; 0 is the layer for the whole group).
local function NewBox(list, i, rect, put, start, extra)
    if list[i] then return list[i] end
    local o = {
        host = PreviewFrame, rect = rect, put = function(...) put(...); Tab:DrawDrag() end, start = start,
        begin = function() Tab.dragging = true end,
        done = function(moved)
            Tab.dragging = nil
            if moved then Tab:Changed() end
        end,
        click = function() if i > 0 then Tab:PickPip(i) end end,
    }
    for k, v in pairs(extra) do o[k] = v end
    list[i] = AV.NewPullBox(o)
    return list[i]
end

function Tab:PipBox(i)
    return NewBox(self.pipBoxes, i, function()
        local sp = C() and AP.Spots(C(), PipCount())[i]
        if sp then return sp.x, sp.y, sp.size, sp.size end
    end, function(...) Tab:PutPip(i, ...) end, nil, { corners = true, min = 3, max = 512 })
end

function Tab:LayerBox(i)
    local n = i > 0 and i or nil
    return NewBox(self.eachBoxes, i, function() return Tab.layers:Rect(Tab.previewBar, n) end,
        function(...) Tab.layers:Put(Tab.previewBar, n, ...) end,
        function(...) return Tab.layers:PullStart(...) end,
        { min = 4, max = AP.BACKING_SIZE_MAX, keep = function() local l = Tab.layers:Layer(); return l ~= nil and AP.LayerKeepsShape(l) end })
end

-- Puts the clickable spots and the boxes where they belong.
function Tab:RefreshBoxes()
    local frame = PreviewFrame()
    local cfg = C()
    if not (frame and cfg) then return end
    local n = PipCount()
    local spots = AP.Spots(cfg, n)
    local pipsOn, layersOn = self.subTab == PIPS_TAB, self.subTab == LAYERS_TAB
    local layer = layersOn and self.layers:Layer() or nil
    local each = layer and AP.IsEachLayer(layer)
    local k = 1 / math.max(0.05, frame:GetScale() or 1)
    for i = 1, math.max(n, #self.pipHits) do
        local on = i <= n and (pipsOn or each)
        local b = (on or self.pipHits[i]) and self:PipHit(i)
        if b then
            b:SetShown(on and true or false)
            if on then
                local sp = spots[i]
                b:SetFrameLevel(math.min(9000, (frame:GetFrameLevel() or 1) + 50))
                b:ClearAllPoints()
                b:SetSize(sp.size, sp.size)
                b:SetPoint("CENTER", frame, "CENTER", sp.x, sp.y)
                for t = 1, 2 do b.ring[t]:SetHeight(1.5 * k) end
                for t = 3, 4 do b.ring[t]:SetWidth(1.5 * k) end
            end
        end
    end
    for i = 1, math.max(n, #self.pipBoxes) do
        if i <= n and pipsOn and self.picked[i] then self:PipBox(i):Fit() elseif self.pipBoxes[i] then self.pipBoxes[i]:Hide() end
    end
    local any = next(self.picked) ~= nil
    -- For every pip there is one box, on the middle one: a box on each
    -- would bury pips that sit close together.
    local mid = math.ceil(n / 2)
    for i = 0, math.max(n, #self.eachBoxes) do
        local on
        if i == 0 then on = layer and not each else on = i <= n and each and (self.picked[i] or not any and i == mid) end
        if on then self:LayerBox(i):Fit() elseif self.eachBoxes[i] then self.eachBoxes[i]:Hide() end
    end
    local hint = ""
    if pipsOn then
        hint = any and "Drag it, or pull a corner. Ctrl + click picks several." or "Click a pip to change just that one."
    elseif layer then
        hint = not layer.show and "This layer is hidden. Click its eye to show it."
            or each and (any and "Drag it, or pull it to any shape. Click an empty part for every pip." or "Pull it to change every pip's. Click a pip to change just that one's.")
            or "Drag it, or pull it to any shape."
    end
    self.previewHint:SetText(hint)
end

-- Redraws the preview when the group's settings (or its number of pips)
-- differ from what it last drew, or force is true.
function Tab:RefreshPreview(force)
    local cfg = C()
    if not cfg or not self.previewHost then return end
    local n = PipCount()
    local key = { cfg = cfg, n = n, tab = self.subTab }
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
        local filled = math.min(n, math.max(1, math.floor(n * 0.6 + 0.5)))
        -- Half the pips with overcharge: the bar takes the stacks, two for
        -- each pip, and shows two pips overcharged.
        local most = n
        if AR.UsesOverflow(d) and AR.GetResourceDef(d.resource).overflowHalf then filled, most = n + math.min(2, n), n * 2 end
        bar.currentValue, bar.maxValue = filled, most
        if not self.dragging then
            local _, w, h = AP.Spots(d, n)
            local pad = AP.BackingReach(AP.Settings(d).backing)
            w, h = math.max(8, w + 2 * math.max(0, pad)), math.max(8, h + 2 * math.max(0, pad))
            -- The game's own art reaches past its pip (shadows, glows).
            if AP.BlizzardStyleFor(d) then w, h = w + AP.Settings(d).size * 0.5, h * 1.6 end
            -- On Layers the chosen layer's box has to fit too. Elsewhere a
            -- huge one is trimmed, and the pips keep their size.
            local cx, cy = 0, 0
            if self.subTab == LAYERS_TAB and self.layers:Layer() then
                bar.frame:SetSize(math.max(8, select(2, AP.Spots(d, n))), math.max(8, select(3, AP.Spots(d, n))))
                local l, r, t, b = -w / 2, w / 2, h / 2, -h / 2
                local each = AP.IsEachLayer(self.layers:Layer())
                bar.pipMax = n
                for i = each and 1 or 0, each and n or 0 do
                    local x, y, bw, bh, angle = self.layers:Rect(bar, i > 0 and i or nil)
                    if x then
                        if i == 0 then bw, bh = AV.TurnedBox(bw, bh, angle) end
                        l, r, t, b = math.min(l, x - bw / 2), math.max(r, x + bw / 2), math.max(t, y + bh / 2), math.min(b, y - bh / 2)
                    end
                end
                w, h, cx, cy = r - l, t - b, (l + r) / 2, (t + b) / 2
            end
            local scale = math.max(0.05, math.min(1.6, (EDIT_W - 48) / w, (PREVIEW_H - 48) / h))
            bar.frame:SetScale(scale)
            bar.previewShift = { -cx, -cy }
        end
        bar:ApplyAll()
        bar:UpdateValue(filled, most)
    end)
    self.previewNote:SetText(("%d pips%s"):format(n, AP.HasHandLayout(cfg, n) and ", placed by hand" or ""))
    self:RefreshBoxes()
end

-- Returns the name of a set key's design.
local function ArtName(key, none)
    local set = key and AR.GetPipSet(key)
    return set and (set.label or AR.PipSetText(set)) or none
end

--------------------------------------------------------------------------
-- Tab: Basics
--------------------------------------------------------------------------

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
    self.style, self.styleLabel = Row(c, -44, "Style", UI.Segment(c, {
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
    UI.Tooltip(self.style, "Style", "Pip art: each pip shows the art picked on Pips. Blizzard style: the game's own pips, rebuilt from the game's art so they take any size, shape and backing.")
    -- Maelstrom Weapon: stacks 6 to 10 light the same five pips again.
    self.overflow = Track(UI.At(UI.Check(c, "Stacks 6 to 10 on the same pips", function() return P().overflow ~= false end, function(v)
        P().overflow = v and true or false
        Tab:Changed()
    end), c, 104, -42))
    UI.Tooltip(self.overflow, "Stacks 6 to 10 on the same pips", "On: five pips; stacks 6 to 10 light them again in a second appearance (the art's overflow sheet, or gold). Off: ten pips, one per stack.")
    -- Bone Shield: half the pips, lit a second time by the other half.
    self.overHalf = Track(UI.At(UI.Check(c, "Overcharge the second half", function() return P().overflow == true end, function(v)
        P().overflow = v and true or nil
        Tab:Changed()
    end), c, 104, -42))
    UI.Tooltip(self.overHalf, "Overcharge the second half", "Off: one pip for each stack. On: half as many pips, and the second half of the stacks lights them again, overcharged: with 10 stacks, five pips, overcharged by stacks 6 to 10. The overcharge color is on Pips, under More.")
    -- Death Knight runes in Blizzard style: follow the spec as the game
    -- does, one color, two of each, or a color per rune.
    self.runeColor, self.runeColorLabel = Row(c, -76, "Rune color", UI.Dropdown(c, 190, AP.RuneColorChoices, function()
        return AP.RuneColorMode(C())
    end, function(v)
        local cfg = C()
        if not cfg then return end
        local p = AP.Settings(cfg)
        p.runeColor = (v ~= "SPEC") and v or nil
        if v == "EACH" and type(p.runeColors) ~= "table" then
            -- Start from what the runes show now.
            local now = AP.SpecRuneColor()
            if now == "Default" then now = "Blood" end
            p.runeColors = { now, now, now, now, now, now }
        end
        Tab:Changed()
    end))
    UI.Tooltip(self.runeColor, "Rune color", "Follow my spec: red for Blood, blue for Frost, green for Unholy, as the game does, and it changes when you change spec. Two of each: two red, two blue and two green, in that order. A single color keeps every rune that color in any spec. Pick each rune: choose the color of each of the six runes below.")
    self.runeEach = {}
    local eachChoices = { { value = "Blood", text = "Red" }, { value = "Frost", text = "Blue" }, { value = "Unholy", text = "Green" } }
    for i = 1, 6 do
        local dd = Track(UI.Dropdown(c, 74, eachChoices, function()
            local list = P().runeColors
            return type(list) == "table" and list[i] or "Blood"
        end, function(v)
            local cfg = C()
            if not cfg then return end
            local p = AP.Settings(cfg)
            p.runeColors = type(p.runeColors) == "table" and p.runeColors or {}
            p.runeColors[i] = v
            Tab:Changed()
        end))
        UI.At(dd, c, 104 + ((i - 1) % 3) * 80, -104 - math.floor((i - 1) / 3) * 26)
        UI.Tooltip(dd, "Rune " .. i, "The color of rune " .. i .. ", counted from the first pip.")
        self.runeEach[i] = dd
    end
    self.styleNote = UI.At(UI.Text(c, "", nil, UI.GOLD, COL_LW), c, COL_LX, -112)
end

-- Builds the Visibility sub-tab: the shared Visibility panel.
function Tab:BuildShowWhen(c)
    self.showWhen = Track(AV.BuildShowWhen(c, 14, -14, { getCfg = C, changed = function() Tab:Changed() end, width = INNER_W, noun = "group" }))
    self.loadOn = self.showWhen
end

--------------------------------------------------------------------------
-- Tab: Pips
-- With no pip picked the settings are every pip's; with one or more picked
-- they are theirs.
--------------------------------------------------------------------------

-- A pip art row: the design small, its name and Change..., which opens the
-- pip art gallery (Modules/Pips/Gallery.lua) for pips() or the group.
local function PipArtRow(parent, pipsFn)
    local row = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    row:SetSize(360, 40)
    UI.Flat(row, { 0.03, 0.03, 0.04, 1 }, UI.PANEL_BORDER)
    row.art = AP.Gallery.MakeArt(row, 34, -3)
    row.art.main:ClearAllPoints()
    row.art.main:SetPoint("LEFT", row, "LEFT", 5, 0)
    row.change = UI.Button(row, 80, 22, "Change...")
    row.change:SetPoint("RIGHT", row, "RIGHT", -6, 0)
    row.change:SetScript("OnClick", function()
        local cfg = C()
        if cfg then AP.Gallery:Open(cfg, pipsFn and pipsFn() or nil) end
    end)
    row.name = UI.Text(row, "", "GameFontHighlight")
    row.name:SetPoint("LEFT", row, "LEFT", 48, 0)
    row.name:SetPoint("RIGHT", row.change, "LEFT", -8, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    function row:Set(key, text)
        local set = key and AR.GetPipSet(key)
        AP.Gallery.Paint(self.art, set, 0)
        self.name:SetText(text)
    end
    return row
end

-- The ways pips move, with standing still among them: what used to be Play
-- animations and Pip timing.
local MOVES = {
    { value = "STILL", text = "Still" }, { value = "TOGETHER", text = "Together" },
    { value = "RIPPLE", text = "Ripple" }, { value = "LOOSE", text = "Loose" },
}
local SHAPE_TEXT = { ROW = "Row", COLUMN = "Column", DIAG_UP = "Rising", DIAG_DOWN = "Falling", ARCH = "Arch", BOWL = "Bowl", CIRCLE = "Circle" }

function Tab:BuildPips(c)
    local function Px(v) return string.format("%d px", math.floor(v + 0.5)) end
    local function Shape() return P().shape or "ROW" end
    local function Set() local cfg = C(); return cfg and AR.GetPipSet(cfg.pipArt and cfg.pipArt.set, cfg.pipArt) or nil end
    self.pipsTitle = UI.At(UI.Text(c, "", "GameFontNormal"), c, 14, -14)
    self.backToAll = UI.At(UI.Button(c, 130, 22, "Back to all pips"), c, INNER_W + 14 - 130, -9)
    self.backToAll:SetScript("OnClick", function() Tab:PickNone() end)

    -- Every pip.
    local st = AV.PanelStack(c, 14, -42, INNER_W, 120)
    self.allStack = st
    self.artRow = PipArtRow(st)
    st:Row("Art", self.artRow, { h = 48, showIf = function() return not Tab.gameStyle end })
    self.setHint = st:Note("", { lines = 1, showIf = function() return (Tab.setHint:GetText() or "") ~= "" and not Tab.gameStyle end }).fs
    local shapes = {}
    for _, s in ipairs(AP.SHAPES) do shapes[#shapes + 1] = { value = s.value, text = SHAPE_TEXT[s.value] or s.text } end
    self.shape = UI.Segment(st, shapes, Shape, function(v) P().shape = v; Tab:Changed() end, 76)
    st:Row("Shape", self.shape, { tip = "How the pips are laid out. A shape places any number of pips, so when a talent gives you one more they re-space themselves." })
    self.size = UI.Slider(st, 200, AP.SIZE_MIN, AP.SIZE_MAX, 1,
        function() return P().size or AP.SIZE_DEFAULT end, function(v) P().size = v; Tab:Changed() end, Px)
    st:Row("Size", self.size)
    self.gap = UI.Slider(st, 200, AP.GAP_MIN, AP.GAP_MAX, 1,
        function() return P().gap or AP.GAP_DEFAULT end, function(v) P().gap = v; Tab:Changed() end, Px)
    st:Row("Space between", self.gap, { showIf = function() return not AP.IsRound(Shape()) end, tip = "Below 0 the pips overlap." })
    self.radius = UI.Slider(st, 200, AP.RADIUS_MIN, AP.RADIUS_MAX, 1,
        function() return P().radius or AP.RADIUS_DEFAULT end, function(v) P().radius = v; Tab:Changed() end, Px)
    st:Row("Curve", self.radius, { showIf = function() return AP.IsRound(Shape()) end, tip = "How big the arch, bowl or circle is, from its middle to each pip's." })
    self.span = UI.Slider(st, 200, AP.SPAN_MIN, AP.SPAN_MAX, 5,
        function() return P().span or AP.SPAN_DEFAULT end, function(v) P().span = v; Tab:Changed() end,
        function(v) return string.format("%d°", math.floor(v + 0.5)) end)
    st:Row("How far round", self.span, { showIf = function() return Shape() == "ARCH" or Shape() == "BOWL" end, tip = "180 is half a circle; less is a gentler curve." })
    self.move = UI.Segment(st, MOVES, function()
        return P().animate == false and "STILL" or AR.PipTiming(P())
    end, function(v)
        local p = P()
        p.animate = v ~= "STILL"
        if v ~= "STILL" then p.timing = v ~= "TOGETHER" and v or nil end
        Tab:Changed()
    end, 90)
    st:Row("Movement", self.move, { showIf = function() return not Tab.gameStyle end,
        tip = "Together: every pip moves at once. Ripple: a wave runs along them. Loose: each a little off from the others. Still: no movement; a pip is only full or empty." })
    self.packNote = st:Note("", { color = UI.RED, lines = 3, showIf = function() return (Tab.packNote:GetText() or "") ~= "" end }).fs
    st:Fold("More", "pips")
    self.overColor = UI.Swatch(st, function()
        local col = AR.OverchargeColor(C())
        return col[1], col[2], col[3], 1, col.class
    end, function(r, g, b, _, cls)
        local cfg = C()
        if not cfg then return end
        cfg.overchargeColor = NS.ClassColorTable(r, g, b, 1, cls)
        Tab:Changed()
    end)
    st:Row("Overcharge", self.overColor, { showIf = function() return AR.UsesOverflow(C()) end,
        tip = "Maelstrom Weapon: the color of a pip lit again by stacks 6 to 10. Art made with overcharge art takes it in its glow only; any other art is tinted whole." })
    self.emptyBack = UI.Check(st, "Fill in the middle of empty pips", function() return P().emptyBack ~= false end, function(v)
        P().emptyBack = v and true or false
        Tab:Changed()
    end)
    UI.Tooltip(self.emptyBack, "Fill in the middle of empty pips", "On: a dim gray copy of the full pip shows in an empty one. Off: you can see through it.")
    st:Line(self.emptyBack, { showIf = function() local s = Set(); return s ~= nil and s.flip ~= nil and not Tab.gameStyle end })
    self.transition = UI.Dropdown(st, 220, AR.TransitionChoices, function()
        local cfg = C()
        return AR.PipTransition(cfg and cfg.pipArt)
    end, function(v)
        local cfg = C()
        if cfg then cfg.pipArt.transition = v; Tab:Changed() end
    end)
    st:Row("Fills with", self.transition, { showIf = function() local s = Set(); return s ~= nil and s.still ~= nil and not Tab.gameStyle end,
        tip = "What plays when one of the game's still pictures fills or empties." })
    self.extra = UI.Check(st, "Show one more pip than you have", function()
        local cfg = C()
        return cfg and AP.previewExtra[cfg.id] == true
    end, function(v)
        local cfg = C()
        if not cfg then return end
        AP.SetPreviewExtra(cfg.id, v)
        Tab:RefreshEditor()
    end)
    UI.Tooltip(self.extra, "Show one more pip than you have", "To see and place the one a talent adds, without taking the talent. It ends when you leave this page.")
    st:Line(self.extra, { showIf = function() local cfg = C(); return cfg ~= nil and AP.CanHaveExtraPoint(cfg.resource) end })
    self.scaleAll = CreateFrame("Frame", nil, st)
    self.scaleAll:SetSize(200, 22)
    local function Scale(text, x, factor)
        local b = UI.At(UI.Button(self.scaleAll, 90, 22, text), self.scaleAll, x, 0)
        b:SetScript("OnClick", function()
            local cfg = C()
            if cfg and AP.ScaleAll(cfg, factor) ~= 1 then Tab:Changed() end
        end)
        return b
    end
    self.scaleDown, self.scaleUp = Scale("Smaller", 0, 1 / 1.05), Scale("Bigger", 96, 1.05)
    st:Row("With its layers", self.scaleAll, { h = 28, tip = "Resizes the pips and all their layers as one picture." })
    st:EndFold()
    -- What was changed by hand, with a way back.
    self.handReset = UI.Button(st, 230, 22, "Put every pip back in the shape")
    self.handReset:SetScript("OnClick", function()
        local cfg = C()
        if cfg then AP.ClearHandLayout(cfg, PipCount()); Tab:Changed() end
    end)
    st:Row(nil, self.handReset, { h = 28, showIf = function() local cfg = C(); return cfg ~= nil and AP.HasHandLayout(cfg, PipCount()) end })
    self.sameArt = UI.Button(st, 230, 22, "Give every pip the same art")
    self.sameArt:SetScript("OnClick", function()
        local cfg = C()
        if cfg then cfg.pipArt.slots, cfg.pipArt.mix = nil, nil; Tab:Changed() end
    end)
    st:Row(nil, self.sameArt, { h = 28, showIf = function() local cfg = C(); return cfg ~= nil and cfg.pipArt.mix == true and type(cfg.pipArt.slots) == "table" and next(cfg.pipArt.slots) ~= nil end })
    self.handNote = st:Note("", { lines = 2, showIf = function() return (Tab.handNote:GetText() or "") ~= "" end }).fs

    -- The picked ones.
    local one = AV.PanelStack(c, 14, -42, INNER_W, 120)
    self.oneStack = one
    self.eachArt = PipArtRow(one, function() return Picked(PipCount()) end)
    one:Row("Art", self.eachArt, { h = 48, showIf = function() return not Tab.gameStyle and Set() ~= nil end })
    one:Note("Give the group some art first, then any pip can have its own.", { lines = 1, showIf = function() return not Tab.gameStyle and Set() == nil end })
    local function First() return Picked(PipCount())[1] end
    self.eachSize = UI.Slider(one, 200, AP.SCALE_MIN * 100, AP.SCALE_MAX * 100, 5, function()
        local cfg, i = C(), First()
        return cfg and i and math.floor(select(3, AP.PipPlace(cfg, PipCount(), i)) * 100 + 0.5) or 100
    end, function(v)
        local cfg, n = C(), PipCount()
        if not cfg then return end
        for _, i in ipairs(Picked(n)) do AP.SetPipPlace(cfg, n, i, nil, nil, v / 100) end
        Tab:Changed()
    end, function(v) return string.format("%d%%", math.floor(v + 0.5)) end)
    one:Row("Size", self.eachSize, { tip = "Compared with the group's pips. Everything on a pip grows with it." })
    self.eachPlace = CreateFrame("Frame", nil, one)
    self.eachPlace:SetSize(360, 22)
    self.eachPlace.text = UI.Text(self.eachPlace, "", "GameFontHighlightSmall")
    self.eachPlace.text:SetPoint("LEFT", self.eachPlace, "LEFT", 0, 0)
    self.eachReset = UI.Button(self.eachPlace, 100, 20, "Put it back")
    self.eachReset:SetPoint("LEFT", self.eachPlace.text, "RIGHT", 12, 0)
    self.eachReset:SetScript("OnClick", function()
        local cfg, n = C(), PipCount()
        if not cfg then return end
        for _, i in ipairs(Picked(n)) do AP.ClearPipPlace(cfg, n, i) end
        Tab:Changed()
    end)
    one:Row("Place", self.eachPlace)
    one:Fold("Exact numbers", "pip")
    local nums = CreateFrame("Frame", nil, one)
    nums:SetSize(200, 22)
    self.eachNums = {}
    for k, label in ipairs({ "X", "Y" }) do
        UI.At(UI.Text(nums, label, nil, UI.LABEL), nums, (k - 1) * 80, -4)
        local e = UI.Edit(nums, 52, function()
            local cfg, i = C(), First()
            return cfg and i and math.floor(select(k, AP.PipPlace(cfg, PipCount(), i)) + 0.5) or ""
        end, function(v)
            local cfg, n, i = C(), PipCount(), First()
            if not (cfg and i) then return end
            local x, y = AP.PipPlace(cfg, n, i)
            local dx, dy = k == 1 and v - x or 0, k == 2 and v - y or 0
            for _, j in ipairs(Picked(n)) do
                local jx, jy = AP.PipPlace(cfg, n, j)
                AP.SetPipPlace(cfg, n, j, jx + dx, jy + dy, nil)
            end
            Tab:Changed()
        end, { numeric = true })
        UI.At(e, nums, (k - 1) * 80 + 16, 0)
        self.eachNums[k] = e
        one.controls[#one.controls + 1] = e
    end
    UI.Tooltip(self.eachNums[1], "Across", "Pixels from the middle of the group. Below 0 is left.")
    UI.Tooltip(self.eachNums[2], "Up", "Pixels above the middle of the group. Below 0 is down.")
    one:Row("Pixels", nums)
    one:EndFold()
end

-- Redraws the Pips tab.
function Tab:RefreshPips(cfg, n)
    local picked = Picked(n)
    local any = #picked > 0
    self.pipsTitle:SetText(not any and ("All %d pips"):format(n) or #picked == 1 and ("Pip %d"):format(picked[1]) or "Pips " .. table.concat(picked, ", "))
    self.backToAll:SetShown(any)
    self.allStack:SetShown(not any)
    self.oneStack:SetShown(any)
    local groupArt = cfg.pipArt and cfg.pipArt.set
    if any then
        local slots = cfg.pipArt.mix and cfg.pipArt.slots or {}
        local key, mixed = slots[picked[1]], false
        for _, i in ipairs(picked) do if slots[i] ~= key then mixed = true end end
        self.eachArt:Set(not mixed and (key or groupArt) or nil, mixed and "Different ones" or ArtName(key, "Same as the others"))
        local moved = false
        for _, i in ipairs(picked) do moved = moved or AP.HasPipPlace(cfg, n, i) end
        self.eachPlace.text:SetText(moved and "Set by hand" or "Where the shape puts it")
        self.eachReset:SetShown(moved)
        self.oneStack:Refresh()
        return
    end
    self.artRow:Set(groupArt, ArtName(groupArt, "Plain squares"))
    local set = cfg and AR.GetPipSet(groupArt)
    local tip = set and AR.PipSetTip(set)
    self.setHint:SetText(tip and tip:gsub("\n", " ") or "")
    -- The art pack note, as on the Resource Bars tab.
    local pack = ""
    if AR.PipArtNeedsPack(cfg.pipArt) and not (AR.EnsurePipPack() or AR.PipPackLoaded()) then
        pack = AR.pipPackWhy == "DISABLED"
            and "The NyxStudio Resource Art addon is turned off, so this art shows blank pips. Turn it on in the AddOns list, then restart the game."
            or "This art needs the NyxStudio Resource Art addon (a separate download), so it shows blank pips for now. Install it, then restart the game."
    end
    self.packNote:SetText(pack)
    -- Pips placed by hand fit one number of pips.
    local counts, parts = AP.HandLayoutCounts(cfg), {}
    for _, k in ipairs(counts) do parts[#parts + 1] = tostring(k) end
    self.handNote:SetText(#parts > 0 and AP.CanHaveExtraPoint(cfg.resource)
        and ("Placed by hand for %s pips. With any other number they follow the shape, until you place those too."):format(table.concat(parts, " and ")) or "")
    self.allStack:Refresh()
end

--------------------------------------------------------------------------
-- Tab: Layers (Shared/LayersPanel.lua)
--------------------------------------------------------------------------

function Tab:BuildLayers(c)
    self.layers = AV.UI.LayersPanel(c, {
        x = 14, y = -12, w = INNER_W, h = PANEL_H - 24,
        noun = "pips", title = "Your pips",
        get = function() return P().backing end,
        set = function(b) local cfg = C(); if cfg then AP.Settings(cfg).backing = b or { split = true, empty = true }; AP.Settings(cfg) end end,
        changed = function() Tab:Changed() end,
        chosen = function() Tab.picked = {}; Tab:RefreshPreview(true) end,
        id = function() return Tab.selectedId end,
        forWhat = function() local cfg = C(); return cfg and cfg.name or "" end,
        owner = function() local cfg = C(); return cfg and AP.Live(cfg.id) end,
        rect = function(bar, l) return AP.GroupBackingRect(bar, bar.pipMax or PipCount(), l) end,
        redraw = function(bar) bar:ApplyPipBacking() end,
        padMin = AP.BACKING_PAD_MIN, padMax = AP.BACKING_PAD_MAX, padDefault = AP.BACKING_PAD_DEFAULT,
        -- A slab that is never turned shows behind a level row only.
        upright = function()
            local cfg = C()
            local spots, w, h = AP.Spots(cfg, PipCount())
            return h > w or AP.SlantedLine(spots) ~= nil
        end,
        pips = {
            count = PipCount,
            picked = function() return Picked(PipCount()) end,
            pick = function(list)
                Tab.picked = {}
                for _, i in ipairs(list) do Tab.picked[i] = true end
                Tab:RefreshBoxes()
            end,
        },
    })
end

--------------------------------------------------------------------------
-- Editor
--------------------------------------------------------------------------

function Tab:ShowSubTab(i)
    self.subTab = i
    self.picked = {}
    for k, c in ipairs(self.subPanels) do c:SetShown(k == i) end
    self:RefreshEditor()
end

-- Redraws the editor from the chosen group's saved settings.
function Tab:RefreshEditor()
    if not self.built then return end
    local cfg = C()
    self.editor:SetShown(cfg ~= nil)
    self.noGroup:SetShown(cfg == nil)
    self.hideBlizzard:Refresh()
    if not cfg then return end
    AP.Settings(cfg)
    local n = PipCount()
    for i in pairs(self.picked) do if i > n then self.picked[i] = nil end end
    UI.Refresh(self.controls)
    -- A group shared with other characters says so (Resources/Library.lua).
    local text, shared = "", false
    if AR.Library then text, shared = AR.Library.SharedNote(cfg) end
    self.sharedNote:SetText(text)
    local specID = AR.CurrentSpecID and AR.CurrentSpecID()
    self.copyForSpec:SetShown(shared and specID ~= nil)
    if specID then self.copyForSpec:SetText("Make a copy for " .. (AR.SpecInfo(specID))) end
    -- Blizzard style: rebuilt for some resources so far.
    local wants, rebuilt = AP.WantsBlizzardStyle(cfg), AP.BlizzardStyleFor(cfg) ~= nil
    self.gameStyle = wants and rebuilt
    -- A resource the game draws no pips for has no Blizzard style; one
    -- with a second round shows its check.
    self.style:SetShown(AP.GameHasPips(cfg.resource))
    self.styleLabel:SetShown(AP.GameHasPips(cfg.resource))
    local def = AR.GetResourceDef(cfg.resource)
    self.overflow:SetShown(def ~= nil and def.overflowAt ~= nil)
    self.overHalf:SetShown(def ~= nil and def.overflowHalf == true)
    -- Rune color: Death Knight runes in Blizzard style only.
    local runes = wants and rebuilt and cfg.resource == "RUNES"
    self.runeColor:SetShown(runes); self.runeColorLabel:SetShown(runes)
    if runes then self.runeColor:Refresh() end
    local each = runes and AP.RuneColorMode(cfg) == "EACH"
    for i = 1, 6 do
        self.runeEach[i]:SetShown(each)
        if each then self.runeEach[i]:Refresh() end
    end
    self.styleNote:ClearAllPoints()
    UI.At(self.styleNote, self.styleNote:GetParent(), COL_LX, each and -170 or -112)
    if wants and not rebuilt then
        local names = {}
        for _, key in ipairs(AP.BlizzardStyleResources()) do names[#names + 1] = AR.ResourceLabel(key) end
        self.styleNote:SetText(("The game has pips of its own for %s. %s have none to rebuild, so this group shows its pip art."):format(table.concat(names, ", "), AR.ResourceLabel(cfg.resource)))
    elseif wants then
        self.styleNote:SetText("The game's own " .. AR.ResourceLabel(cfg.resource) .. ", rebuilt to take any size, shape and layers." .. (AP.BLIZZARD_NOTES[cfg.resource] and (" " .. AP.BLIZZARD_NOTES[cfg.resource]) or ""))
    else
        self.styleNote:SetText(AR.UsesOverflow(cfg) and AP.OverchargeNote(cfg) or (def and def.secretPips and AP.SECRET_PIPS_NOTE) or "")
    end
    if self.subTab == PIPS_TAB then self:RefreshPips(cfg, n) end
    if self.subTab == LAYERS_TAB then self.layers:Sync() end
    self:RefreshPreview(true)
end

function Tab:Build(page)
    self.page = page
    local heading = UI.Heading(page, "Pip Studio", "Your class points as icon pips.")
    self.appliesTo = AV.UI.AppliesTo(page, heading, function() return AV.MyLabel() end)

    local list = UI.At(UI.Panel(page, LIST_W, PAGE_H - 34), page, 0, -34)
    UI.At(UI.Text(list, "Pip groups", "GameFontNormal"), list, 10, -10)
    self.list, self.rows = list, {}
    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(_, delta)
        Tab.listOffset = Tab.listOffset - (delta or 0)
        Tab:RefreshList()
    end)
    self.emptyNote = UI.At(UI.Text(list, "No pip groups yet.", nil, UI.MUTED, LIST_W - 20), list, 10, -LIST_TOP - 4)
    local new = UI.Button(list, 80, 20, "+ New", true)
    new:SetPoint("TOPRIGHT", list, "TOPRIGHT", -8, -7)
    new:SetScript("OnClick", function() Tab:NewGroup() end)
    UI.Tooltip(new, "New pip group", "Use a group you've made on another character, start from a copy of one, or start fresh.")
    local dup = UI.Button(list, 120, 22, "Duplicate")
    dup:SetPoint("BOTTOMLEFT", list, "BOTTOMLEFT", 8, 8)
    dup:SetScript("OnClick", function() Tab:DuplicateGroup() end)
    local del = UI.Button(list, 120, 22, "Delete")
    del:SetPoint("BOTTOMRIGHT", list, "BOTTOMRIGHT", -8, 8)
    del:SetScript("OnClick", function() Tab:ConfirmDelete() end)
    self.newBtn, self.duplicateBtn, self.deleteBtn = new, dup, del
    -- The group gallery (Resources/Gallery.lua): every pip group in the
    -- account's library, from any character or class (December 20, 2026).
    local gal = UI.Button(list, LIST_W - 16, 22, "Gallery...")
    gal:SetPoint("BOTTOMLEFT", list, "BOTTOMLEFT", 8, 36)
    gal:SetScript("OnClick", function() AR.Gallery:Open("pips") end)
    UI.Tooltip(gal, "Group gallery", "Every pip group you've made on any character, as previews. Copy one's appearance onto the group you chose (any points), or add it to this character.")
    self.galleryButton = gal

    self.noGroup = UI.At(UI.Text(page, "Click + New to make a pip group for your class's points. Bars (health, mana, energy and the like) are made on Resource Bars.", nil, UI.MUTED, EDIT_W), page, EDIT_X, -40)

    local editor = CreateFrame("Frame", nil, page)
    editor:SetAllPoints(page)
    self.editor = editor
    local nameLabel = UI.At(UI.Text(editor, "Name", nil, UI.LABEL), editor, EDIT_X, -38)
    self.nameBox = Track(UI.Edit(editor, 240,
        function() local cfg = C(); return cfg and cfg.name or "" end,
        function(text) local cfg = C(); if cfg then cfg.name = text; Tab:RefreshList() end end))
    self.nameBox:SetPoint("LEFT", nameLabel, "RIGHT", 10, 0)
    -- Shown: the same as the tick in the list (and Resource Bars' Shown).
    self.shownCheck = Track(UI.Check(editor, "Shown",
        function() local cfg = C(); return cfg ~= nil and cfg.enabled ~= false end,
        function(v)
            local cfg = C()
            if not cfg then return end
            cfg.enabled = v and true or false
            AP.Apply(cfg.id)
            Tab:RefreshList()
        end))
    self.shownCheck:SetPoint("LEFT", self.nameBox, "RIGHT", 14, 0)
    UI.Tooltip(self.shownCheck, "Shown", "Turns this pip group on or off at once. A group turned off stays hidden, except in Move Mode, where it shows dimmed so you can still place it.")
    -- Who else uses this group, with a copy for this spec.
    self.sharedNote = UI.At(UI.Text(editor, "", nil, UI.MUTED, EDIT_W - 230), editor, EDIT_X, -63)
    self.sharedNote:SetWordWrap(false)
    self.copyForSpec = UI.Button(editor, 210, 22, "Make a copy for this spec", true)
    self.copyForSpec:SetPoint("TOPRIGHT", editor, "TOPRIGHT", 0, -58)
    self.copyForSpec:SetScript("OnClick", function() Tab:CopyForSpec() end)
    UI.Tooltip(self.copyForSpec, "Make a copy for this spec", "Makes a group of your own from this one, in the same spot, that shows only on this spec. The shared group stops showing on this spec here and stays as it is everywhere else.")

    -- Hide Blizzard's: for the whole character, so it sits on the page,
    -- not in a group's editor.
    self.hideBlizzard = UI.Check(page, "Hide the game's own", function() return AP.HidesBlizzard() end, function(v)
        AP.SetHideBlizzard(v)
    end)
    self.hideBlizzard:SetPoint("TOPRIGHT", page, "TOPRIGHT", -130, -6)
    UI.Tooltip(self.hideBlizzard, "Hide the game's own", "Hides the game's own points display for this character: under your player frame, on the Personal Resource Display and on your own nameplate.")

    self:BuildPreview(editor)
    self.strip = UI.At(UI.SubTabs(editor, SUB_TABS, function(i) Tab:ShowSubTab(i) end, SUB_WIDTHS), editor, EDIT_X, STRIP_Y)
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
    -- Where the group sits: the shared Position panel, saved at once.
    self.placePanel = Track(AV.BuildSizePosition(self.subPanels[SUB.basics], COL_RX, -12, {
        getCfg = C, changed = function() Tab:Changed() end, width = COL_RW, labelW = 110, sliderW = 150, noun = "group",
        size = false, layer = true,
        position = {
            excludeFrame = function() local cfg = C(); local bar = cfg and AP.Live(cfg.id); return bar and bar.frame end,
        },
    }))
    self.layerMenu = self.placePanel.layer
    self:BuildPips(self.subPanels[SUB.pips])
    self:BuildLayers(self.subPanels[SUB.layers])
    self:BuildShowWhen(self.subPanels[SUB.showWhen])

    -- Presets... at the foot, as on every tool.
    local function Snapshot() local cfg = C(); return cfg and UI.Copy(AV.KeepFields(cfg, AV.LOOK_FIELDS.pips)) or nil end
    self.presetButtons = AV.UI.PresetButtons(editor, {
        tool = "pips",
        onLoad = function(p)
            Tab:AskReplace("Put the preset \"" .. tostring(p.name) .. "\" on this group?", function()
                Tab:LoadLook(p.look)
                Tab.loadedPreset = p.user and p.name or nil
            end)
        end,
        snapshot = Snapshot,
    })
    self.io = AV.UI.ImportExportButtons(editor, {
        tool = "pips", what = "pip group",
        export = function() local cfg = C(); return cfg and AV.KeepFields(cfg, AP.LOOK_FIELDS) or nil end,
        import = function(data)
            local cfg = C()
            if not cfg then return false, "choose a pip group first." end
            local look = AV.MatchKindsDeep(AV.KeepFields(data, AP.LOOK_FIELDS), cfg)
            if not look or not next(look) then return false, "it holds no pip group settings." end
            Tab:LoadLook(look)
            return true
        end,
        exportNote = "The string holds the group's pips (size, shape, art, layers), not its resource or where it sits.",
        importNote = "Paste a NyxStudio pip group string, then click Import. It replaces the appearance of the group you chose, on every character sharing it. Save it as a preset first to keep what it has now.",
        importTip = "Paste a pip group string someone shared. It replaces the appearance of the group you chose.",
    })
    self.presetsMenu = AV.UI.PresetsMenu(editor, {
        buttons = self.presetButtons, io = self.io,
        saveAs = function()
            AV.AskSaveUserPreset("pips", Snapshot, "pip group", function(saved) if saved then Tab.loadedPreset = saved end end)
        end,
        update = function()
            local name, look = Tab.loadedPreset, Snapshot()
            if name and look then AV.SaveUserPreset("pips", name, look); NS.Print("updated your preset \"" .. name .. "\".") end
        end,
        loaded = function() local p = Tab.loadedPreset; return p and AV.UserPresets("pips")[p] ~= nil and p or nil end,
    })
    self.presetsMenu:SetPoint("BOTTOMRIGHT", editor, "BOTTOMRIGHT", 0, 2)
    self.saveNote = UI.Text(editor, "Changes save as you go.", nil, UI.MUTED)
    self.saveNote:SetPoint("BOTTOMLEFT", editor, "BOTTOMLEFT", EDIT_X, 6)

    self.built = true
    self.strip:Select(self.subTab)
end

function Tab:OnShow()
    if not AR.db then return end
    if not C() then self.selectedId = AP.GroupIDs()[1] end
    self:RefreshList()
    self:RefreshEditor()
end

NS:RegisterTab("pips", {
    build = function(page) Tab:Build(page) end,
    onShow = function() Tab:OnShow() end,
    onHide = function() UI.CloseMenu(); AP.EndPreviews(); AV.ArtWindow:Close(true) end,
})
