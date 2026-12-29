-- NyxStudio/Shared/LayersPanel.lua
-- Last updated: December 24, 2026 3:03am Pacific
--
-- The Layers tab of Pip Studio, the Cast Bar and Resource Bars (December
-- 24, 2026; it was Backing): art in front of and behind the thing being
-- made. On the left the stack, top to bottom as it is drawn: the layers in
-- front, the thing itself, the layers behind. Drag a layer to another
-- place, over or under. On the right, the chosen layer: its name, picture
-- (the gallery window), size and, under More, the rest.
-- What a layer holds is at the top of Modules/Pips/Backings.lua.

local _, NS = ...
local AV = NS.AV

local LIST_W = 268
local ROW_H, MID_H, HEAD_H = 34, 26, 26
local THUMB_W, THUMB_H = 34, 24

local function AP() return NS:Module("pips") end

-- A small picture of a layer: DrawLayer(layer) paints it.
local function Thumb(parent)
    local UI = NS.UI
    local t = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    t:SetSize(THUMB_W, THUMB_H)
    UI.Flat(t, { 0, 0, 0, 1 }, UI.PANEL_BORDER)
    t.pic = t:CreateTexture(nil, "ARTWORK")
    t.tex = t:CreateTexture(nil, "ARTWORK")
    local strip = CreateFrame("Frame", nil, t)
    strip:SetSize(THUMB_W - 6, 9)
    strip:SetPoint("CENTER", t, "CENTER", 0, 0)
    t.strip = { frame = strip }
    function t:DrawLayer(l, key, shape)
        AV.UI.DrawMaterial(self, key, shape, THUMB_W - 4, THUMB_H - 4)
        local art = not key and (AP().IsEachLayer(l) and (l.eachArt or select(2, next(l.eachArts or {}))) or l.art) or nil
        AV.UI.DrawArtSmall(self.pic, t, type(art) == "table" and not art.nyx and art or nil, THUMB_W - 4, THUMB_H - 4)
    end
    return t
end

-- Paints a Nyx material on holder (with tex and strip, see Thumb), fitted
-- in w by h: a slab, a circle or a dome. nil key hides it.
function AV.UI.DrawMaterial(holder, key, shape, w, h)
    local ap = AP()
    holder.tex:Hide()
    if not key or shape ~= "SLAB" then ap.HideNyxBacking(holder.strip) end
    if not key then return end
    if shape == "SLAB" then
        ap.DrawNyxSlab(holder.strip, key, holder.strip.frame:GetWidth(), holder.strip.frame:GetHeight())
        return
    end
    local dome = shape == "DOME"
    local s = math.min(w, dome and h * 2 or h)
    holder.tex:ClearAllPoints()
    holder.tex:SetSize(s, dome and s / 2 or s)
    holder.tex:SetPoint("CENTER", holder.tex:GetParent(), "CENTER", 0, holder.texY or 0)
    holder.tex:SetTexture(AV.NyxFile(ap.NyxBackingPath(key, dome and "Half" or "Circle")))
    holder.tex:Show()
end

--------------------------------------------------------------------------
-- AV.UI.LayersPanel(parent, opts). opts:
--   x, y, w, h
--   noun, title      "pips" and "Your pips"; "bar" and "Your bar"
--   get(), set(b)    the backing table (nil: none), and storing one
--   changed()        after every change
--   forWhat()        what it is for, in the gallery's title
--   owner()          the thing on screen ({ frame = ... }), or nil
--   rect(owner, l)   where a whole-group layer is
--   redraw(owner)    draws just the layers
--   padMin, padMax, padDefault
--   pips             nil, or for a pip group: { count(), picked() (a list
--                    of numbers; none: every pip), pick(list) }
--   vertical()       true for an upright bar
-- Returns the panel: panel:Sync() redraws it, panel:Layer() is the chosen
-- layer, panel:Rect and panel:Put are for a box round it on a preview.
--------------------------------------------------------------------------

function AV.UI.LayersPanel(parent, opts)
    local UI = NS.UI
    local ap = AP()
    local noun, pips = opts.noun or "bar", opts.pips
    local it = pips and "them" or "it"
    local panel = CreateFrame("Frame", nil, parent)
    panel:SetPoint("TOPLEFT", parent, "TOPLEFT", opts.x or 14, opts.y or -12)
    panel:SetSize(opts.w, opts.h)
    panel.opts = opts

    local function List() return ap.Layers(opts.get()) end
    local function L()
        local list = List()
        if panel.index and not list[panel.index] then panel.index = nil end
        return panel.index and list[panel.index] or nil
    end
    function panel:Layer() return L() end
    local function Changed()
        opts.changed()
        panel:Sync()
    end

    -- The pips a change goes to: { 0 } for every pip.
    local function Targets()
        local list = pips and pips.picked() or {}
        return #list > 0 and list or { 0 }
    end
    local function IsEach() local l = L(); return l ~= nil and ap.IsEachLayer(l) end

    -- Which Nyx material the layer (or its picked pips) shows, and its
    -- shape; nil for a picture.
    local function Material(l, i)
        if not l then return nil end
        if ap.IsEachLayer(l) then
            local own = i and i > 0 and l.eachArts and l.eachArts[i]
            if own then if own.nyx then return own.nyx, own.shape end return nil end
            if l.each == "PICTURE" then return nil end
            return l.eachNyx or l.nyx, l.each
        end
        if l.source ~= "ART" and l.group ~= "NONE" then return l.nyx or ap.NYX_BACKING_DEFAULT, pips and l.group or "SLAB" end
        return nil
    end
    local function Art()
        local l = L()
        if not l then return nil end
        if not ap.IsEachLayer(l) then return l.source == "ART" and l.art or nil end
        local own = l.eachArts and l.eachArts[Targets()[1]]
        if own then return not own.nyx and own or nil end
        return l.each == "PICTURE" and l.eachArt or nil
    end
    local function OwnPiece(l, i, piece)
        l.eachArts = l.eachArts or {}
        l.eachArts[i] = piece
        if next(l.eachArts) == nil then l.eachArts = nil end
    end
    local function SetArt(art)
        local l = L()
        if not l then return end
        if ap.IsEachLayer(l) then
            local before = Art()
            -- A Nyx fill is long and thin: on a pip it starts out cropped to
            -- fit instead of squashed.
            if art and not (before and before.value == art.value) and type(art.value) == "string"
                and (art.value:find(AV.FILL_ANIM_PATH, 1, true) == 1 or art.value:find(AV.BACK_PATH, 1, true) == 1) then
                art.fitMode = "FILL"
            end
            for _, i in ipairs(Targets()) do
                if i == 0 then
                    l.eachArt = art
                    if art then l.each = "PICTURE" end
                else
                    OwnPiece(l, i, art and (i == Targets()[1] and art or UI.Copy(art)))
                end
            end
        else
            if l.source ~= "ART" then l.w, l.h, l.stretched = nil, nil, nil end
            l.source, l.art = "ART", art
        end
        if art then l.show = true end
    end
    local function SetMaterial(key, shape)
        local l = L()
        if not l then return end
        if ap.IsEachLayer(l) then
            for _, i in ipairs(Targets()) do
                if i == 0 then l.each, l.eachNyx = shape, key else OwnPiece(l, i, { nyx = key, shape = shape }) end
            end
        else
            -- Another shape starts out sized to what it is behind.
            if l.source == "ART" or (pips and l.group ~= shape) then l.w, l.h, l.stretched = nil, nil, nil end
            l.source, l.nyx, l.art = "NYX", key, nil
            if pips then l.group = shape end
        end
        l.show, l.auto = true, nil
        Changed()
    end

    ----------------------------------------------------------------------
    -- The stack
    ----------------------------------------------------------------------

    local list = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    list:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, 0)
    list:SetSize(LIST_W, opts.h)
    UI.Flat(list, UI.PANEL_BG, UI.PANEL_BORDER)
    panel.list, panel.rows = list, {}

    -- The stack as it reads, top to bottom: { layer, index } for each, and
    -- one { mid = true } for the thing itself.
    function panel:Stack()
        local all, out = List(), {}
        for i = #all, 1, -1 do if all[i].front then out[#out + 1] = { layer = all[i], index = i } end end
        out[#out + 1] = { mid = true }
        for i = #all, 1, -1 do if not all[i].front then out[#out + 1] = { layer = all[i], index = i } end end
        return out
    end

    -- Saves a stack. The entry pick stays chosen.
    local function SaveStack(stack, pick)
        local layers, front = {}, false
        panel.index = nil
        for i = #stack, 1, -1 do
            local e = stack[i]
            if e.mid then
                front = true
            else
                e.layer.front = front or nil
                layers[#layers + 1] = e.layer
                if e == pick then panel.index = #layers end
            end
        end
        local b = opts.get()
        if not b then
            b = { split = true, empty = true, show = false }
            opts.set(b)
        end
        ap.SetLayers(b, layers)
        Changed()
    end

    -- Moves the layer at place `from` of the stack to just above place `to`
    -- (one past the end: the bottom).
    function panel:MoveTo(from, to)
        local stack = self:Stack()
        local e = stack[from]
        if not e or e.mid or to == from or to == from + 1 then return end
        table.remove(stack, from)
        table.insert(stack, to > from and to - 1 or to, e)
        SaveStack(stack, e)
    end

    -- Adds a layer in front or behind, chooses it and opens the gallery.
    -- Closing that with nothing picked takes the layer away again.
    function panel:Add(front)
        local stack = self:Stack()
        if #stack > ap.BACKING_LAYERS_MAX then return end
        self.before = opts.get() and UI.Copy(opts.get()) or false
        local e = { layer = { show = true, source = "ART", nyx = ap.NYX_BACKING_DEFAULT, group = "SLAB", each = "NONE", eachFree = true,
            pad = opts.padDefault, x = 0, y = 0 } }
        local at = 1
        if not front then for i, s in ipairs(stack) do if s.mid then at = i + 1 end end end
        table.insert(stack, at, e)
        if pips then pips.pick({}) end
        SaveStack(stack, e)
        self.designer:Load()
        self.designer:Open("BACKS")
    end

    function panel:Duplicate()
        local stack = self:Stack()
        if #stack > ap.BACKING_LAYERS_MAX then return end
        for i, s in ipairs(stack) do
            if s.index == self.index and not s.mid then
                local e = { layer = UI.Copy(s.layer) }
                e.layer.more = nil
                table.insert(stack, i, e)
                SaveStack(stack, e)
                return
            end
        end
    end

    function panel:Remove()
        local stack = self:Stack()
        for i, s in ipairs(stack) do
            if not s.mid and s.index == self.index then
                table.remove(stack, i)
                local near = stack[i] and not stack[i].mid and stack[i] or stack[i - 1]
                SaveStack(stack, near and not near.mid and near or nil)
                return
            end
        end
    end

    local function Head(text, front)
        local h = CreateFrame("Frame", nil, list)
        h:SetSize(LIST_W - 16, HEAD_H)
        h.text = UI.Text(h, text, "GameFontNormalSmall")
        h.text:SetPoint("LEFT", h, "LEFT", 2, 0)
        h.add = UI.Button(h, 54, 20, "+ Add")
        h.add:SetPoint("RIGHT", h, "RIGHT", 0, 0)
        h.add:SetScript("OnClick", function() panel:Add(front) end)
        return h
    end
    panel.headFront = Head("In front of the " .. noun, true)
    panel.headBack = Head("Behind the " .. noun, false)
    UI.Tooltip(panel.headFront.add, "Add a layer in front", "Drawn over the " .. noun .. (pips and "" or " and under its text") .. ": see-through art, such as a glass orb.")
    UI.Tooltip(panel.headBack.add, "Add a layer behind", "Drawn under the " .. noun .. ": a slab, a socket, a big painting.")
    local mid = CreateFrame("Frame", nil, list, "BackdropTemplate")
    mid:SetSize(LIST_W - 16, MID_H)
    UI.Flat(mid, UI.SELECTED_BG, UI.PANEL_BORDER)
    mid.text = UI.Text(mid, opts.title, "GameFontHighlightSmall")
    mid.text:SetPoint("CENTER", mid, "CENTER", 0, 0)
    panel.mid = mid
    panel.hint = UI.Text(list, "", nil, UI.MUTED, LIST_W - 24)
    -- Where a dragged layer will land.
    local line = list:CreateTexture(nil, "OVERLAY")
    line:SetColorTexture(1, 0.82, 0.2, 1)
    line:SetHeight(2)
    line:Hide()
    panel.line = line

    -- Returns the place in the stack a layer dropped at the pointer goes to.
    function panel:DropPlace()
        local _, y = GetCursorPosition()
        y = y / math.max(0.01, list:GetEffectiveScale() or 1)
        local places = self.places or {}
        for i, p in ipairs(places) do
            if y > (p.top + p.bottom) / 2 then return i, p.top end
        end
        return #places + 1, places[#places] and places[#places].bottom
    end

    local function NewRow(i)
        local r = CreateFrame("Button", nil, list, "BackdropTemplate")
        r:SetSize(LIST_W - 16, ROW_H)
        UI.Flat(r, { 0, 0, 0, 0 }, { 0, 0, 0, 0 })
        r.thumb = Thumb(r)
        r.thumb:SetPoint("LEFT", r, "LEFT", 6, 0)
        r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        r.name:SetJustifyH("LEFT")
        r.name:SetWordWrap(false)
        r.sub = UI.Text(r, "", nil, UI.MUTED)
        r.sub:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", THUMB_W + 14, 4)
        r.eye = CreateFrame("Button", nil, r)
        r.eye:SetSize(18, 18)
        r.eye:SetPoint("RIGHT", r, "RIGHT", -6, 0)
        r.eye.tex = r.eye:CreateTexture(nil, "ARTWORK")
        r.eye.tex:SetAllPoints(r.eye)
        pcall(r.eye.tex.SetAtlas, r.eye.tex, AV.ObjectsPane and AV.ObjectsPane.EYE or "groupfinder-eye-single")
        r.eye:SetScript("OnClick", function()
            local e = panel:Stack()[r.at]
            if e and e.layer then e.layer.show = not e.layer.show; Changed() end
        end)
        UI.Tooltip(r.eye, "Shown", "Shows or hides this layer, in play too.")
        r:SetScript("OnClick", function() panel:Choose(r.index) end)
        r:SetScript("OnEnter", function(self) if self.index ~= panel.index then UI.Flat(self, { 0.1, 0.1, 0.12, 1 }, { 0, 0, 0, 0 }) end end)
        r:SetScript("OnLeave", function() panel:PaintRows() end)
        r:RegisterForDrag("LeftButton")
        r:SetScript("OnDragStart", function(self) panel.dragging = self.at; self:SetAlpha(0.5) end)
        r:SetScript("OnUpdate", function(self)
            if panel.dragging ~= self.at then return end
            local at, y = panel:DropPlace()
            if y then
                line:ClearAllPoints()
                line:SetPoint("TOPLEFT", list, "TOPLEFT", 8, y - (list:GetTop() or 0) + 1)
                line:SetWidth(LIST_W - 16)
                line:Show()
            end
            panel.dropAt = at
        end)
        r:SetScript("OnDragStop", function(self)
            self:SetAlpha(1)
            local from = panel.dragging
            local to = from and panel:DropPlace()
            panel.dragging, panel.dropAt = nil, nil
            line:Hide()
            if from and to then panel:MoveTo(from, to) end
        end)
        panel.rows[i] = r
        return r
    end

    -- Chooses a layer (its index), or none.
    function panel:Choose(i)
        self.index = i
        if opts.chosen then opts.chosen() end
        self:Sync()
    end

    function panel:PaintRows()
        for _, r in ipairs(self.rows) do
            local on = r:IsShown() and r.index == self.index
            UI.Flat(r, on and UI.SELECTED_BG or { 0, 0, 0, 0 }, on and UI.SELECTED_BORDER or { 0, 0, 0, 0 })
        end
    end

    local function DrawStack()
        local stack = panel:Stack()
        local y, n = -8, 0
        local top = list:GetTop() or 0
        panel.places = {}
        local function Put(f, h, x)
            f:ClearAllPoints()
            f:SetPoint("TOPLEFT", list, "TOPLEFT", x or 8, y)
            y = y - h
        end
        Put(panel.headFront, HEAD_H + 2)
        for at, e in ipairs(stack) do
            if e.mid then
                y = y - 4
                panel.places[at] = { top = top + y, bottom = top + y - MID_H }
                Put(mid, MID_H + 8)
                Put(panel.headBack, HEAD_H + 2)
            else
                n = n + 1
                local r, l = panel.rows[n] or NewRow(n), e.layer
                r.at, r.index = at, e.index
                panel.places[at] = { top = top + y, bottom = top + y - ROW_H }
                Put(r, ROW_H + 2)
                r.thumb:DrawLayer(l, Material(l))
                r.name:ClearAllPoints()
                r.name:SetPoint(pips and "TOPLEFT" or "LEFT", r, pips and "TOPLEFT" or "LEFT", THUMB_W + 14, pips and -5 or 0)
                r.name:SetPoint("RIGHT", r.eye, "LEFT", -6, 0)
                r.name:SetText(ap.LayerName(l))
                r.name:SetTextColor(unpack(l.show and { 1, 1, 1 } or UI.MUTED))
                r.sub:SetText(pips and (ap.IsEachLayer(l) and "On each pip" or "One for all") or "")
                r.thumb:SetAlpha(l.show and 1 or 0.4)
                r.eye.tex:SetAlpha(l.show and 1 or 0.3)
                r.eye.tex:SetDesaturated(not l.show)
                r:Show()
            end
        end
        for i = n + 1, #panel.rows do panel.rows[i]:Hide() end
        panel.hint:ClearAllPoints()
        panel.hint:SetPoint("TOPLEFT", list, "TOPLEFT", 12, y - 6)
        panel.hint:SetText(n > 1 and "Drag a layer up or down. The top one covers the rest." or n == 0 and "Nothing here yet. Add art over or under the " .. noun .. "." or "")
        local full = n >= ap.BACKING_LAYERS_MAX
        panel.headFront.add:SetEnabled(not full)
        panel.headBack.add:SetEnabled(not full)
        panel:PaintRows()
    end

    ----------------------------------------------------------------------
    -- The chosen layer
    ----------------------------------------------------------------------

    local RX = LIST_W + 20
    local rw = opts.w - RX
    local LW = 110
    panel.none = UI.At(UI.Text(panel, "Layers put art over or under the " .. noun .. ". Click + Add, or choose a layer on the left.", nil, UI.MUTED, rw), panel, RX, -10)
    local ed = CreateFrame("Frame", nil, panel)
    ed:SetPoint("TOPLEFT", panel, "TOPLEFT", RX, 0)
    ed:SetSize(rw, opts.h)
    panel.editor = ed
    panel.name = UI.Edit(ed, math.min(220, rw - LW - 170), function() local l = L(); return l and ap.LayerName(l) or "" end, function(text)
        local l = L()
        if not l then return end
        text = tostring(text or ""):match("^%s*(.-)%s*$")
        l.name = text ~= "" and text or nil
        Changed()
    end)
    UI.At(UI.Text(ed, "Name", nil, UI.LABEL), ed, 0, -8)
    UI.At(panel.name, ed, LW, -4)
    panel.delete = UI.At(UI.Button(ed, 70, 22, "Delete"), ed, rw - 70, -3)
    panel.delete:SetScript("OnClick", function()
        local l = L()
        if not l then return end
        AV.UI.Confirm("NYXSTUDIO_DELETE_LAYER", ("Delete the layer \"%s\"?"):format(ap.LayerName(l)), "Delete", function() panel:Remove() end)
    end)
    panel.duplicate = UI.At(UI.Button(ed, 80, 22, "Duplicate"), ed, rw - 156, -3)
    panel.duplicate:SetScript("OnClick", function() panel:Duplicate() end)

    local st = AV.PanelStack(ed, 0, -34, rw, LW)
    panel.stack = st

    -- The picture: the gallery window, with the painted backings first.
    panel.designer = AV.UI.ArtRow(st, {
        rowW = math.min(380, rw - LW), title = "Layer", nyx = true, nyxBacks = true, noClear = true,
        forWhat = function()
            local l = L()
            local t = Targets()
            return (l and ap.IsEachLayer(l) and t[1] ~= 0) and ("pip " .. table.concat(t, ", ")) or opts.forWhat and opts.forWhat() or noun
        end,
        backs = {
            shapes = function()
                if not pips then return { "SLAB" } end
                return IsEach() and { "CIRCLE", "DOME" } or { "SLAB", "CIRCLE", "DOME" }
            end,
            get = function() return Material(L(), Targets()[1]) end,
            pick = SetMaterial,
        },
        hold = function()
            local was = panel.before
            if was == nil then was = opts.get() and UI.Copy(opts.get()) or false end
            local index = panel.before == nil and panel.index or nil
            panel.before = nil
            return function()
                opts.set(was or nil)
                panel.index = index
                Changed()
                panel.designer:Load()
            end
        end,
        closed = function(keep)
            local l = L()
            if keep and l and ap.LayerIsBlank(l) then panel:Remove() end
        end,
        get = Art, set = SetArt,
        changed = function()
            local l = L()
            if l and not ap.IsEachLayer(l) then ap.MatchPictureRatio(l) end
            if l and Art() and Targets()[1] == 0 then l.auto = panel.designer.pickName or panel.designer:ArtName() end
            Changed()
        end,
        defaults = function() return AV.CreateDefaultArtLayerConfig() end,
        target = function()
            local t = { name = "layer", nyxFills = true, width = 100, height = 100 }
            local o, l = opts.owner(), L()
            if o and o.frame and l and not ap.IsEachLayer(l) then
                local _, _, w, h = opts.rect(o, l)
                t.width, t.height = math.max(8, w or o.frame:GetWidth() or 100), math.max(8, h or o.frame:GetHeight() or 100)
            end
            return t
        end,
        look = true, defaultBlend = "BLEND", forgetOnRemove = true, canRemove = false,
    })
    st:Row("Picture", panel.designer.row, { h = 34 })

    if pips then
        panel.goes = UI.Segment(st, { { value = "ALL", text = "All pips as one" }, { value = "EACH", text = "Each pip" } },
            function() return IsEach() and "EACH" or "ALL" end, function(v)
                local l = L()
                if not l or (v == "EACH") == ap.IsEachLayer(l) then return end
                -- The picture or painting goes along.
                local key, shape = Material(l)
                local art = ap.IsEachLayer(l) and l.eachArt or l.art
                pips.pick({})
                if v == "EACH" then
                    l.source, l.group, l.art, l.w, l.h, l.x, l.y, l.stretched = "NYX", "NONE", nil, nil, nil, 0, 0, nil
                    if key then l.each, l.eachNyx = shape == "DOME" and "DOME" or "CIRCLE", key else l.each, l.eachArt = "PICTURE", art end
                else
                    l.each, l.eachNyx, l.eachArt, l.eachArts, l.eachSizes, l.eachBox, l.eachBoxes = "NONE", nil, nil, nil, nil, nil, nil
                    if key then l.source, l.nyx, l.group = "NYX", key, shape else l.source, l.group, l.art = "ART", "SLAB", art end
                end
                Changed()
            end, 150)
        st:Row("Applies to", panel.goes)
        panel.part = UI.Segment(st, { { value = "ALL", text = "Every pip" }, { value = "ONE", text = "Pip 1 only" } },
            function() return Targets()[1] == 0 and "ALL" or "ONE" end, function(v)
                if v == "ALL" then pips.pick({}) elseif Targets()[1] == 0 then pips.pick({ 1 }) end
                panel:Sync()
            end, 150)
        st:Row("Changing", panel.part, { showIf = IsEach, tip = "Click a pip in the preview to change its layer alone. Click an empty part of the preview for all of them." })
    end

    -- Its size: words, and a way back to following what it is behind.
    local fit = CreateFrame("Frame", nil, st)
    fit:SetSize(rw - LW, 22)
    fit.text = UI.Text(fit, "", "GameFontHighlightSmall")
    fit.text:SetPoint("LEFT", fit, "LEFT", 0, 0)
    fit.button = UI.Button(fit, 120, 20, "Fit")
    fit.button:SetPoint("LEFT", fit.text, "RIGHT", 12, 0)
    local function Pulled()
        local l = L()
        if not l then return false end
        if ap.IsEachLayer(l) then return ap.HasEachBox(l, Targets()[1]) end
        return l.w ~= nil or (l.x or 0) ~= 0 or (l.y or 0) ~= 0
    end
    fit.button:SetScript("OnClick", function()
        local l = L()
        if not l then return end
        if ap.IsEachLayer(l) then
            for _, i in ipairs(Targets()) do ap.SetEachBox(l, i, nil) end
            if Targets()[1] == 0 then l.x, l.y = 0, 0 end
        else
            l.x, l.y, l.w, l.h, l.stretched = 0, 0, nil, nil, nil
        end
        Changed()
    end)
    panel.fit = fit
    st:Row("Size", fit, { h = 26 })
    panel.pad = UI.Slider(st, 180, opts.padMin, opts.padMax, 1,
        function() local l = L(); return l and l.pad or opts.padDefault end,
        function(v) local l = L(); if l then l.pad = v; Changed() end end,
        function(v) return string.format("%d px", math.floor(v + 0.5)) end)
    st:Row("Reaches past", panel.pad, { showIf = function() local l = L(); return l ~= nil and not ap.IsEachLayer(l) and l.w == nil end,
        tip = "How far it sticks out past the " .. noun .. " on every side." })
    panel.place = UI.Button(st, 150, 22, "Resize on screen")
    st:Row(nil, panel.place, { h = 28 })
    UI.Tooltip(panel.place, "Resize on screen", "Puts a box with handles round it on your screen. Drag it anywhere, pull a side to stretch it or a corner to resize it. Click Done when it's how you want it.")
    panel.keep = UI.Check(st, "Corners keep its shape", function() local l = L(); return l ~= nil and not l.ratioOff end, function(v)
        local l = L()
        if l then l.ratioOff = (not v) and true or nil; Changed() end
    end)
    st:Line(panel.keep)

    ----------------------------------------------------------------------
    -- Moving and resizing it: on screen, or in a preview
    ----------------------------------------------------------------------

    -- Returns where the chosen layer is on bar; for one on each pip, pip
    -- i's piece.
    function panel:Rect(bar, i)
        local l = L()
        if not (l and l.show) then return nil end
        if ap.IsEachLayer(l) then
            -- (EachRect's fifth value is the pip's size, not an angle.)
            local x, y, w, h = ap.EachRect(bar, l, i or math.max(1, Targets()[1]))
            return x, y, w, h
        end
        if l.source == "ART" and type(l.art) ~= "table" then return nil end
        return opts.rect(bar, l)
    end

    -- Takes a drag's place for the chosen layer.
    function panel:Put(bar, i, x, y, w, h, drag)
        local l = L()
        if not l then return end
        if not ap.IsEachLayer(l) then ap.PutLayer(l, x, y, w, h, drag) return end
        i = i or math.max(1, Targets()[1])
        local _, _, _, _, size = ap.EachRect(bar, l, i)
        local sp = ap.Spots(bar.config, bar.pipMax or #(bar.pips or {}))[i]
        if not (size and size > 0 and sp) then return end
        for _, n in ipairs(Targets()) do
            ap.SetEachBox(l, n, w / size, h / size, (x - sp.x - (l.x or 0)) / size, (y - sp.y - (l.y or 0)) / size)
        end
    end

    -- Returns the size a pull starts from.
    function panel:PullStart(w, h, sx, sy)
        local l = L()
        if not l or ap.IsEachLayer(l) then return w, h end
        return ap.LayerPullStart(l, w, h, sx, sy)
    end

    local onScreen
    onScreen = {
        get = L, owner = opts.owner,
        rect = function(owner) return panel:Rect(owner) end,
        put = function(x, y, w, h, drag) panel:Put(opts.owner(), nil, x, y, w, h, drag) end,
        start = function(w, h, sx, sy) return panel:PullStart(w, h, sx, sy) end,
        redraw = opts.redraw,
        changed = Changed,
        state = function() panel:SyncPlace() end,
    }
    panel.onScreen = onScreen
    panel.place:SetScript("OnClick", function()
        local E = AV.BackingEditor
        if E.IsOn(onScreen) then E.Stop() return end
        if not E.Start(onScreen) then
            NS.Print("The " .. noun .. " aren't on screen right now. Click Move Mode (bottom left of the window) so it shows, then try again.")
        end
    end)
    -- Leaving the page puts the box away.
    panel.place:SetScript("OnHide", function() if AV.BackingEditor.IsOn(onScreen) then AV.BackingEditor.Stop() end end)
    function panel:SyncPlace()
        local on = AV.BackingEditor.IsOn(onScreen)
        self.place:SetText(on and "Done" or "Resize on screen")
        self.place:SetSelected(on)
    end

    ----------------------------------------------------------------------
    -- More
    ----------------------------------------------------------------------

    st:Fold("More", "layer")
    panel.alpha = UI.Slider(st, 180, 0, 1, 0.01, function() local l = L(); return l and l.alpha or 1 end,
        function(v) local l = L(); if l then l.alpha = v < 1 and v or nil; Changed() end end,
        function(v) return string.format("%d%%", math.floor(v * 100 + 0.5)) end)
    st:Row("Opacity", panel.alpha)
    -- Tint: a picture's is its own, a painting's the layer's.
    local function Tint()
        local l = L()
        if not l then return nil end
        if Material(l, Targets()[1]) then return l.tint end
        local a = Art()
        return a and a.tint
    end
    local function SetTint(t)
        local l = L()
        if not l then return end
        if Material(l, Targets()[1]) then l.tint = t else
            local a = Art()
            if a then a.tint, a.tintClass = t, nil end
        end
        Changed()
    end
    panel.tintOn = UI.Check(st, "", function() return Tint() ~= nil end, function(v) SetTint(v and { 1, 1, 1, 1 } or nil) end)
    panel.tint = UI.Swatch(st, function()
        local t = Tint() or { 1, 1, 1 }
        return t[1] or 1, t[2] or 1, t[3] or 1, 1, t.class
    end, function(r, g, b, _, cls) SetTint({ r, g, b, 1, class = cls and true or nil }) end)
    st:Row("Tint", panel.tintOn, { beside = panel.tint, besideGap = 10, tip = "Mixes a color into it. Paint and bright art show it best." })
    panel.turn = UI.Slider(st, 180, -180, 180, 1, function() local a = Art(); return a and a.rotation or 0 end,
        function(v) local a = Art(); if a then a.rotation = v; Changed() end end,
        function(v) return string.format("%d°", math.floor(v + 0.5)) end)
    st:Row("Turn", panel.turn, { showIf = function() return Art() ~= nil end })
    panel.still = UI.Check(st, "Hold the animation still", function() local a = Art(); return a ~= nil and a.still == true end, function(v)
        local a = Art()
        if a then a.still = v and true or nil; Changed() end
    end)
    st:Line(panel.still, { showIf = function() local a = Art(); return a ~= nil and AV.FillAnimOf(a.value) ~= nil end })
    -- Exact numbers, in pixels.
    local nums = CreateFrame("Frame", nil, st)
    nums:SetSize(rw - LW, 22)
    panel.boxes = {}
    local function Box(k, label, bx, title, text)
        UI.At(UI.Text(nums, label, nil, UI.LABEL), nums, bx, -4)
        local e = UI.Edit(nums, 48, function()
            local o = opts.owner()
            local r = o and o.frame and { panel:Rect(o) } or {}
            return r[k] and math.floor(r[k] + 0.5) or ""
        end, function(n)
            local o = opts.owner()
            local x, y, w, h = panel:Rect(o)
            if not x then return end
            local drag = { cx = x, cy = y, w = w, h = h, sx = k == 3 and 1 or 0, sy = k == 4 and 1 or 0 }
            local l = L()
            if k == 1 then x = n elseif k == 2 then y = n else
                n = math.max(ap.BACKING_SIZE_MIN, math.min(ap.BACKING_SIZE_MAX, n))
                if ap.LayerKeepsShape(l) then
                    w, h = panel:PullStart(w, h, 1, 1)
                    local s = n / (k == 3 and w or h)
                    w, h, drag.sx, drag.sy = w * s, h * s, 1, 1
                elseif k == 3 then w = n else h = n end
            end
            panel:Put(o, nil, x, y, w, h, drag)
            Changed()
        end, { numeric = true })
        UI.At(e, nums, bx + 16, 0)
        UI.Tooltip(e, title, text)
        panel.boxes[k] = e
    end
    Box(1, "X", 0, "Across", "Pixels from the middle of the " .. noun .. ". Below 0 is left.")
    Box(2, "Y", 74, "Up", "Pixels above the middle of the " .. noun .. ". Below 0 is down.")
    Box(3, "W", 148, "Width", "In pixels.")
    Box(4, "H", 222, "Height", "In pixels.")
    panel.full = UI.At(UI.Button(nums, 86, 20, "Picture's size"), nums, 286, 0)
    panel.full:SetScript("OnClick", function()
        local l = L()
        local w, h = AV.ArtShownSize(l and l.art or {})
        if not w then return end
        l.w, l.h, l.stretched = w, h, nil
        Changed()
    end)
    UI.Tooltip(panel.full, "Picture's size", "Shows the picture at its own size in pixels, where it is sharpest.")
    st:Row("Exact numbers", nums, { h = 28 })
    st:EndFold()
    st.onFold = function() panel:Sync() end
    panel.uneven = st:Note("", { color = UI.GOLD, lines = 3, showIf = function()
        local l = L()
        local m = l and not ap.IsEachLayer(l) and l.source ~= "ART" and ap.NyxBacking(l.nyx)
        return m and m.asym and (l.group or "SLAB") == "SLAB" and (not opts.vertical or opts.vertical()) and (not pips or opts.upright()) or false
    end }).fs

    function panel:Sync()
        if self.syncing then return end
        self.syncing = true
        local all = List()
        if not self.index and #all > 0 then
            -- The top one of the stack.
            for _, e in ipairs(self:Stack()) do if e.index and not self.index then self.index = e.index end end
        end
        local l = L()
        DrawStack()
        ed:SetShown(l ~= nil)
        self.none:SetShown(l == nil)
        if l then
            -- Another layer or pip: the designer forgets the last picture.
            local key = tostring(opts.id and opts.id() or "") .. ":" .. self.index .. ":" .. table.concat(Targets(), ",") .. (ap.IsEachLayer(l) and "e" or "")
            if key ~= self.key then
                self.key = key
                self.designer:Load()
            end
            self.name:Refresh()
            self.designer:Sync()
            local t = Targets()
            if self.part then
                self.part.buttons[2]:SetText(t[1] == 0 and "One pip" or (#t == 1 and "Pip " or "Pips ") .. table.concat(t, ", ") .. " only")
            end
            local each = ap.IsEachLayer(l)
            fit.text:SetText(Pulled() and "Set by hand" or each and "Follows its pip" or "Follows the " .. noun)
            fit.button:SetText(each and (t[1] ~= 0 and "Same as the others" or "Fit to its pip") or "Fit to the " .. noun)
            fit.button:SetShown(Pulled())
            self.uneven:SetText(ap.LayerName(l) .. " is uneven on purpose and is never turned, so its slab doesn't show behind anything upright or slanted. A circle or dome does.")
            self.full:SetShown(not each and Art() ~= nil)
            self:SyncPlace()
            st:Refresh()
            for _, e in ipairs(self.boxes) do e:Refresh() end
        end
        self.syncing = nil
    end
    return panel
end
