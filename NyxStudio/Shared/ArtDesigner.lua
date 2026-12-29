-- NyxStudio/Shared/ArtDesigner.lua
-- Last updated: December 24, 2026 3:03am Pacific
--
-- The built-in art designer the Cast Bar, Resource Bars and Themes tabs
-- share (AV.UI.ArtDesigner): a flat texture or atlas, picked and cropped
-- inside the tab instead of in a pop-up window.
--
-- Along the top: the picture drawn on a box the target's shape (a bar, a
-- pip, a Themes piece), its name, size and fit, a note when it can't be
-- drawn as set, and Remove. Under it, three views:
--   Browse        the art browser (AV.NewArtBrowser, TextureBrowser.lua):
--                 search, category, theme, the chips and a thumbnail
--                 grid. Clicking a picture puts it in the draft at once.
--   Crop and fit  the crop view's panel (TextureView:BuildCropAndFit):
--                 the picture with its crop box, shape buttons, trims,
--                 Turn 90, the Fit choice and Save to favorites. Every
--                 change goes into the draft at once.
--   Adjust        Kind and Path or ID (to paste a picture), and, where the
--                 owner has them, Blend, Rotation, Tint and its own extra
--                 controls (such as Layer order).
-- Nothing is saved until the owner's Save Changes, so the tab's live
-- preview shows every pick and crop as it is made.
--
-- AV.UI.ArtRow (at the end; December 24, 2026, UI revamp) is how a page
-- shows a picture setting: one row with the picture small, its name,
-- Change... and x. Change... opens the gallery window (AV.ArtWindow), the
-- same one for every picture on every tool, holding that row's designer
-- with its views as tabs: Nyx paintings first, then the rest.

local _, NS = ...
local AV = NS.AV
local UI = NS.UI

local ART_VIEWS = {
    { value = "BROWSE", text = "Browse" },
    { value = "CROP", text = "Crop and fit" },
    { value = "ADJUST", text = "Adjust" },
}

local DEFAULT_BLENDS = {
    { value = "BLEND", text = "Normal" },
    { value = "ADD", text = "Add" },
    { value = "MOD", text = "Multiply" },
}

-- Height of the picture strip along the top, and of the view buttons.
local STRIP_H = 64
local VIEWS_Y = -(STRIP_H + 10)
local VIEW_TOP = VIEWS_Y - 28

-- Returns a text key for an art cfg's picture, crop, turn and fit, to
-- tell when the draft's art changed outside the designer.
local function ArtKey(a)
    if type(a) ~= "table" then return "" end
    local c = a.crop or {}
    return table.concat({ tostring(a.kind), tostring(a.value), tostring(c[1]), tostring(c[2]), tostring(c[3]), tostring(c[4]),
        tostring(a.turn), tostring(a.fitMode), tostring(a.atlasCropFit) }, "|")
end

local Designer = {}
Designer.__index = Designer

-- Creates an art designer on parent. opts:
--   get()           the art cfg in the draft, or nil when the art is off
--   set(cfg)        stores cfg in the draft (nil turns the art off)
--   changed()       runs after every change; the owner redraws its tab,
--                   including designer:Sync()
--   defaults()      a new art cfg, used while the art is off
--   target()        { name, width, height, noFit }: the shape the art is
--                   drawn on ("Bars / Fills", Match, the strip)
--   x, y, w, h      the designer's place and size on parent
--   columns, rows   the thumbnail grid (default 3 by 2)
--   look            true adds Blend, Rotation and Tint to Adjust
--   blends          the Blend choices (default Normal, Add, Multiply)
--   defaultBlend    the blend shown for art without one, and the blend a
--                   pick gets unless the list marks it for Add blend
--   setBlend(b)     stores a pick's blend where the owner keeps it (for
--                   an owner without look); without it a look designer
--                   sets the draft's blend. An owner with setBlend calls
--                   designer:BlendChosen() when Blend is set by hand
--   detectKind      fn(value) returning "TEXTURE" or "ATLAS" for a pasted
--                   path, file number or atlas name; the kind is then
--                   set from the paste
--   canRemove       false hides Remove
--   forgetOnRemove  true makes Remove clear the picture for good (the
--                   Cast Bar and Resource Bars); otherwise it is
--                   remembered and shown as "(off)" (Themes)
--   extra(v, y, w)  builds the owner's own controls in Adjust from y down;
--                   returns the y under them
--   note            a gray line at the bottom of Adjust
-- Returns the designer. Its widgets are fields of it; designer.frame is
-- the whole designer.
function AV.UI.ArtDesigner(parent, opts)
    local md = setmetatable({ opts = opts, controls = {}, viewName = "BROWSE" }, Designer)
    md.stash = opts.defaults()
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetPoint("TOPLEFT", parent, "TOPLEFT", opts.x or 0, opts.y or 0)
    frame:SetSize(opts.w, opts.h)
    md.frame = frame
    -- The views it has: the usual three, and for the gallery window Nyx
    -- paintings (opts.nyx) and Color schemes (opts.schemes) too.
    local views = {}
    if opts.backs then
        views[1] = { value = "BACKS", text = "Nyx backings" }
        md.viewName = "BACKS"
    end
    if opts.nyx and AV.HasNyxFills and AV.HasNyxFills() then
        views[#views + 1] = { value = "NYX", text = "Nyx paintings" }
        if not opts.backs then md.viewName = "NYX" end
    end
    for _, v in ipairs(ART_VIEWS) do
        views[#views + 1] = (opts.tabs and v.value == "BROWSE") and { value = "BROWSE", text = "All art" } or v
    end
    if opts.schemes then views[#views + 1] = { value = "SCHEMES", text = "Color schemes" } end
    md.viewList = views
    md:BuildStrip()
    md:BuildViews()
    -- The Browse list fills the first time the designer shows.
    frame:SetScript("OnShow", function() if md.viewName == "BROWSE" then md:FillBrowser() end end)
    return md
end

-- Registers a control that UI.Refresh redraws from the draft.
function Designer:C(control)
    self.controls[#self.controls + 1] = control
    return control
end

-- Returns the art being edited: the draft's, or the remembered one while
-- the art is off.
function Designer:W()
    return self.opts.get() or self.stash
end

-- Returns true while the draft has art.
function Designer:IsOn()
    return self.opts.get() ~= nil
end

-- Changes the art being edited with fn(art). While the art is on the
-- change goes into the draft (set), otherwise into the remembered art.
function Designer:Edit(fn)
    local on = self:IsOn()
    local a = self:W()
    fn(a)
    if on then self.opts.set(a) else self.stash = a end
    self.opts.changed()
end

-- Starts over from the draft's art (or a new one while it is off): after
-- a bar or piece is chosen, Revert or a loaded preset.
function Designer:Load()
    local cur = self.opts.get()
    self.stash = cur and UI.Copy(cur) or self.opts.defaults()
    self.viewKey, self.pickName = nil, nil
    self:Sync()
end

-- Keeps the remembered art after Save Changes made a fresh draft.
function Designer:Rebind()
    local cur = self.opts.get()
    if cur then self.stash = UI.Copy(cur) end
    self:Sync()
end

-- Shows or hides the whole designer.
function Designer:SetShown(on)
    self.frame:SetShown(on and true or false)
    if on then self:Sync() end
end

--------------------------------------------------------------------------
-- Building
--------------------------------------------------------------------------

-- The strip along the top: the picture on the target's shape, its name,
-- size and fit, the note, and Remove.
function Designer:BuildStrip()
    local f, o, md = self.frame, self.opts, self
    local pw = math.min(300, math.floor(o.w * 0.45))
    self.preview = UI.At(AV.NewArtTargetPreview(f, pw, STRIP_H), f, 0, 0)
    local ix = pw + 12
    local iw = o.w - ix
    self.infoW = iw
    self.nameText = UI.At(UI.Text(f, "", "GameFontHighlight", nil, iw - 78), f, ix, -2)
    self.nameText:SetWordWrap(false)
    self.infoText = UI.At(UI.Text(f, "", nil, UI.MUTED, iw), f, ix, -20)
    self.infoText:SetWordWrap(false)
    self.noteText = UI.At(UI.Text(f, "", nil, UI.RED, iw), f, ix, -36)
    local remove = UI.At(UI.Button(f, 70, 20, "Remove"), f, o.w - 70, 0)
    remove:SetScript("OnClick", function() md:Remove() end)
    if o.forgetOnRemove then
        UI.Tooltip(remove, "Remove", "Takes the picture off the bar. Pick a new one from Browse to add art again.")
    else
        UI.Tooltip(remove, "Remove", "Takes the picture off. It is remembered, so Adjust or a new pick brings it back.")
    end
    remove:SetShown(o.canRemove ~= false)
    self.removeButton = remove
end

-- The view buttons and the three views.
function Designer:BuildViews()
    local f, o, md = self.frame, self.opts, self
    local get, set = function() return md.viewName end, function(v) md:ShowView(v) end
    self.views = self:C(UI.At(o.tabs and UI.PageTabs(f, self.viewList, get, set)
        or UI.Segment(f, self.viewList, get, set, 110), f, 0, VIEWS_Y))
    local vh = o.h + VIEW_TOP
    self.viewH = vh
    self.viewFrames = {}
    -- The tabs are taller than the buttons.
    local top = VIEW_TOP - (o.tabs and 6 or 0)
    if o.tabs then vh = vh - 6; self.viewH = vh end
    for _, view in ipairs(self.viewList) do
        local frame = CreateFrame("Frame", nil, f)
        frame:SetPoint("TOPLEFT", f, "TOPLEFT", 0, top)
        frame:SetSize(o.w, vh)
        frame:Hide()
        self.viewFrames[view.value] = frame
    end

    -- Browse.
    self.browser = AV.NewArtBrowser(self.viewFrames.BROWSE, {
        width = o.w, height = vh, columns = o.columns or 3, rows = o.rows or 2,
        onPick = function(item) md:Pick(item) end,
    })
    UI.At(self.browser.frame, self.viewFrames.BROWSE, 0, 0)

    -- Crop and fit.
    self.view = AV.NewTextureView()
    self.loading = true
    self.view.onChange = function() md:OnViewChanged() end
    local panel = self.view:BuildCropAndFit(self.viewFrames.CROP, { width = o.w, height = vh, noTargetPreview = true })
    UI.At(panel, self.viewFrames.CROP, 0, 0)
    self.loading = false

    self:BuildAdjust(self.viewFrames.ADJUST, o.w)
    if self.viewFrames.BACKS then self:BuildBacks(self.viewFrames.BACKS, o.w, vh) end
    if self.viewFrames.NYX then self:BuildPaintings(self.viewFrames.NYX, o.w, vh) end
    if self.viewFrames.SCHEMES then o.schemes(self.viewFrames.SCHEMES, o.w, vh) end
    self:ShowView(self.viewName)
end

-- Returns the kind of a pasted picture: a file number or a path (it has
-- a slash) is a texture; any other name is an atlas.
function AV.DetectArtKind(text)
    text = tostring(text or "")
    if text == "" or tonumber(text) or text:find("[\\/]") then return "TEXTURE" end
    return "ATLAS"
end

-- Builds Adjust: Path or ID (its kind is worked out from what is pasted),
-- then the look and the owner's own controls.
function Designer:BuildAdjust(v, w)
    local o, md = self.opts, self
    local lw = 110
    local y = 0
    self.valueBox = self:C(UI.Edit(v, math.min(320, w - lw - 30), function() return md:W().value or "" end,
        function(text)
            text = tostring(text or "")
            text = strtrim and strtrim(text) or text
            -- A pasted picture starts whole: the old picture's crop, turn
            -- and size do not carry over to it.
            md:Edit(function(a)
                if a.value ~= text then
                    a.kind = (o.detectKind and o.detectKind(text)) or AV.DetectArtKind(text)
                    a.value = text
                    a.crop = (a.kind ~= "ATLAS") and { 0, 1, 0, 1 } or nil
                    a.turn, a.nativeWidth, a.nativeHeight, a.atlasCropFit = nil, nil, nil, nil
                end
            end)
        end))
    -- "(Advanced)" is drawn muted: the game's fonts have no italics.
    UI.Row(v, y, "Path or ID |cff8c8c99(Advanced)|r", self.valueBox, 0, lw + 30)
    y = y - 22
    UI.At(UI.Text(v, "Paste a texture's path or file number, or an atlas name.", nil, UI.MUTED, w - lw - 30), v, lw + 30, y)
    y = y - 24
    if o.look then
        self.blendSeg = self:C(UI.Segment(v, o.blends or DEFAULT_BLENDS,
            function() return md:W().blend or o.defaultBlend or "BLEND" end,
            function(val) md.autoBlend = nil; md:Edit(function(a) a.blend = val end) end, 80))
        UI.Row(v, y, "Blend", self.blendSeg, 0, lw)
        y = y - 28
        self.rotationSlider = self:C(UI.Slider(v, math.min(200, w - lw - 62), -180, 180, 1,
            function() return md:W().rotation or 0 end,
            function(val) md:Edit(function(a) a.rotation = val end) end))
        UI.Row(v, y, "Rotation", self.rotationSlider, 0, lw)
        y = y - 26
        self.tintSwatch = self:C(UI.Swatch(v,
            function() local t = md:W().tint or { 1, 1, 1, 1 }; return t[1] or 1, t[2] or 1, t[3] or 1, t[4] or 1 end,
            function(r, g, b, a) md:Edit(function(art) art.tint = { r, g, b, a or 1 } end) end, true, { noClass = true }))
        UI.Row(v, y, "Tint", self.tintSwatch, 0, lw)
        -- Class color: the tint follows the character logged in.
        self.tintClassCheck = self:C(UI.Check(v, "Class color", function() return md:W().tintClass and true or false end,
            function(on) md:Edit(function(art) art.tintClass = on and true or nil end) end))
        y = y - 24
        UI.At(self.tintClassCheck, v, lw, y)
        UI.Tooltip(self.tintClassCheck, "Class color", "Tints the picture with the class color of whichever character is logged in (a Druid's orange, a Shaman's blue). The opacity still comes from the tint.")
        y = y - 22
        UI.At(UI.Text(v, "Tint colors the picture; white leaves it as it is. Class color follows the character logged in.", nil, UI.MUTED, w - lw), v, lw, y)
        y = y - 26
    end
    if o.extra then y = o.extra(v, y, w) or y end
    if o.note then UI.At(UI.Text(v, o.note, nil, UI.MUTED, w), v, 0, y - 4) end
end

--------------------------------------------------------------------------
-- Picking and changes
--------------------------------------------------------------------------

-- Shows one of the views ("BROWSE", "CROP", "ADJUST").
function Designer:ShowView(name)
    self.viewName = name
    for key, frame in pairs(self.viewFrames or {}) do frame:SetShown(key == name) end
    if self.views then self.views:Refresh() end
    UI.CloseMenu()
    if name == "BROWSE" then
        self:FillBrowser()
    elseif name == "NYX" then
        self:DrawPaintings()
    elseif name == "BACKS" then
        self:DrawBacks()
    elseif name == "CROP" then
        self.loading = true
        self.view:ApplyZoom()
        self.view:RefreshPreview()
        self.loading = false
    end
end

-- Fills the Browse list the first time it shows (the search, chips and
-- page stay after that).
function Designer:FillBrowser()
    if self.browserFilled or not self.frame:IsVisible() then return end
    self.browserFilled = true
    self.browser:SetTarget(self.opts.target())
    self.browser:RefreshCategories()
    self.browser:RefreshList()
end

-- Puts a grid picture in the draft: it is shown in the crop view, which
-- writes it (OnViewChanged), and becomes the newest recent pick.
function Designer:Pick(item)
    if type(item) ~= "table" or item.kind == nil then return end
    local w, h = tonumber(item.width), tonumber(item.height)
    -- A piece of a sheet: the crop view works on the whole file.
    local fw, fh = tonumber(item.fileWidth) or w, tonumber(item.fileHeight) or h
    self.pickName = item.name
    self.view:LoadEntry({ kind = item.kind, value = item.value, crop = item.crop, width = fw, height = fh, turn = item.turn, name = item.name,
        nyxFill = item.nyxFill or (AV.NyxFillNameFromPath and AV.NyxFillNameFromPath(item.value)) })
    self.pickKey = ArtKey(self:W())
    self.pickBlend = item.blend
    -- Art the list marks for Add blend (a glow on black) starts in Add.
    -- The next unmarked pick goes back to the owner's default, unless
    -- Blend was chosen by hand since; Blend can always be flipped.
    local blend
    if item.blend == "ADD" then
        blend, self.autoBlend = "ADD", true
    elseif self.autoBlend then
        blend, self.autoBlend = self.opts.defaultBlend or "BLEND", nil
    end
    if blend and self.opts.setBlend then
        self.opts.setBlend(blend)
        self.opts.changed()
    elseif blend and self.opts.look and self:IsOn() then
        self:W().blend = blend
        self.opts.changed()
    end
    AV.AddRecentArt({ kind = item.kind, value = tostring(item.value), name = item.name, width = w, height = h,
        crop = item.crop, fileWidth = fw, fileHeight = fh, blend = item.blend })
end

-- Notes that Blend was set by hand, so the next pick keeps it.
function Designer:BlendChosen()
    self.autoBlend = nil
end

-- Runs after every change in the crop view: the picture, crop, turn and
-- fit go into the draft (turning the art on), keeping its blend, tint
-- and rotation.
function Designer:OnViewChanged()
    if self.loading then return end
    local cfg = self.view:GetArtConfig()
    if cfg.value == "" then return end
    local a = AV.CopyArtPick(self:W(), cfg)
    self.stash = a
    self.viewKey = ArtKey(a)
    self.opts.set(a)
    self.opts.changed()
end

-- Takes the picture off: remembering it, or, with forgetOnRemove,
-- clearing it so nothing is left of it.
function Designer:Remove()
    local cur = self.opts.get()
    if self.opts.forgetOnRemove then
        self.stash = self.opts.defaults()
        self.pickName, self.pickBlend, self.pickKey = nil, nil, nil
    elseif cur then
        self.stash = cur
    end
    self.opts.set(nil)
    self.opts.changed()
end

--------------------------------------------------------------------------
-- Drawing
--------------------------------------------------------------------------

local SHAPE_WORDS = { SLAB = "slab", CIRCLE = "circle", DOME = "dome" }

-- Returns the name, key and shape of the painted backing in use, or nil.
local function BackName(md)
    local backs = md.opts.backs
    if not backs then return nil end
    local key, shape = backs.get()
    local m = key and NS:Module("pips").NyxBacking(key)
    if m then return m.label .. " " .. SHAPE_WORDS[shape or "SLAB"], key, shape or "SLAB" end
end

-- Redraws the designer from the draft: its controls, the crop view (only
-- when the art changed outside it), the strip and the grid's mark.
function Designer:Sync()
    local a = self:W()
    if not a then return end
    local on = self:IsOn()
    UI.Refresh(self.controls)
    local target = self.opts.target() or {}

    -- The crop view follows the target's shape and the draft's art.
    local tkey = tostring(target.width) .. "x" .. tostring(target.height) .. ":" .. tostring(target.noFit)
    self.loading = true
    if tkey ~= self.targetKey then
        self.targetKey = tkey
        self.view:SetTarget(target)
        if self.browserFilled then
            self.browser:SetTarget(target)
            self.browser:RefreshList(true)
        end
    end
    local key = ArtKey(a)
    if key ~= self.viewKey then
        self.viewKey = key
        if key ~= self.pickKey then self.pickName, self.pickBlend = nil, nil end
        self.view:LoadArtConfig(a)
    end
    self.loading = false

    local has = on and a.value ~= nil and a.value ~= ""
    self.preview:Draw(has and a or nil, target)
    self.preview:SetAlpha(on and 1 or 0.4)
    local name = ""
    if a.value and a.value ~= "" then
        name = self.pickName or self.view:DescribeCurrent()
        if not on then name = name .. " (off)" end
    else
        name = "No picture"
    end
    AV.UI.FitText(self.nameText, name, self.infoW - 78)
    local info = ""
    if has then
        local sw, sh = AV.ArtNativeSize(a)
        if sw then
            -- A cropped picture shows the piece's own size; the file's
            -- size follows it.
            local c = AV.ArtUsesCrop(a) and a.crop or nil
            local cw, ch = sw, sh
            if type(c) == "table" and c[1] and c[2] and c[3] and c[4] then
                cw, ch = sw * math.abs(c[2] - c[1]), sh * math.abs(c[4] - c[3])
            end
            info = math.floor(cw + 0.5) .. " x " .. math.floor(ch + 0.5) .. " px \194\183 " .. (AV.ArtShapeWords(cw, ch) or "")
            if math.abs(cw - sw) >= 1 or math.abs(ch - sh) >= 1 then
                info = info .. " \194\183 of " .. math.floor(sw + 0.5) .. " x " .. math.floor(sh + 0.5)
            end
        else
            info = "size unknown"
        end
        if not target.noFit and AV.ArtUsesCrop(a) then
            info = info .. " \194\183 " .. (AV.ArtFitModeLabels[a.fitMode or "SPAN"] or tostring(a.fitMode))
        end
    end
    AV.UI.FitText(self.infoText, info, self.infoW)
    local note, problem = AV.ArtNote(a)
    if not has then note = nil end
    if has and not note and self.pickBlend == "ADD" then
        note = "Made for Add blend, so it starts in Add. Blend can set it to Normal."
    end
    self.noteText:SetText(note or "")
    self.noteText:SetTextColor(unpack(problem and UI.RED or UI.GOLD))
    self.noteText:SetShown(note ~= nil)
    self.removeButton:SetEnabled(on)
    self.browser:SetPicked(has and { kind = a.kind, value = tostring(a.value) } or nil)
    if self.viewName == "BROWSE" then self:FillBrowser() end
    if self.viewName == "NYX" then self:DrawPaintings() end
    if self.viewName == "BACKS" then self:DrawBacks() end
    -- One of the painted backings instead of a picture.
    local mat = BackName(self)
    if mat then
        self.nameText:SetText(mat)
        self.infoText:SetText("Painted by Nyx to any size")
        self.noteText:Hide()
    end
    if self.SyncRow then self:SyncRow() end
end

--------------------------------------------------------------------------
-- Nyx paintings
-- Every Nyx fill as a wide tile, the animated ones playing. The mouse
-- wheel scrolls.
--------------------------------------------------------------------------

local PAINT_COLS, PAINT_H, PAINT_GAP = 3, 62, 8

-- Returns the paintings: animated fills, still fills, then (with
-- opts.nyxBacks) their dark backgrounds.
local function Paintings(backs)
    local out = {}
    for _, k in ipairs(backs and { "nyxAnim", "nyxFill", "nyxBack" } or { "nyxAnim", "nyxFill" }) do
        for _, p in ipairs(AV.ArtPresets or {}) do if p[k] and not p.devRemove then out[#out + 1] = p end end
    end
    return out
end

-- Returns a painting's name without "Nyx Animated - " before it.
local function PaintingName(p)
    return (tostring(p.name or ""):gsub("^Nyx Animated %- ", ""):gsub("^Nyx Fill %- ", ""):gsub("^Nyx Background %- ", "Background: "))
end

function Designer:BuildPaintings(v, w, h)
    local md = self
    local rows = math.max(1, math.floor((h - 22 + PAINT_GAP) / (PAINT_H + PAINT_GAP)))
    local tileW = math.floor((w - (PAINT_COLS - 1) * PAINT_GAP) / PAINT_COLS)
    self.paintRows, self.paintOffset, self.paintTiles = rows, 0, {}
    for i = 1, rows * PAINT_COLS do
        local col, row = (i - 1) % PAINT_COLS, math.floor((i - 1) / PAINT_COLS)
        local t = UI.At(CreateFrame("Button", nil, v, "BackdropTemplate"), v, col * (tileW + PAINT_GAP), -row * (PAINT_H + PAINT_GAP))
        t:SetSize(tileW, PAINT_H)
        UI.Flat(t, UI.PANEL_BG, UI.PANEL_BORDER)
        t.art = t:CreateTexture(nil, "ARTWORK")
        t.art:SetSize(tileW - 20, math.floor((tileW - 20) / 12))
        t.art:SetPoint("TOP", t, "TOP", 0, -10)
        t.label = UI.Text(t, "", nil, nil, tileW - 12, "CENTER")
        t.label:SetPoint("BOTTOM", t, "BOTTOM", 0, 7)
        t.label:SetWordWrap(false)
        t:SetScript("OnClick", function(tile)
            local p = tile.item
            if p then md:Pick({ kind = p.kind, value = p.value, name = PaintingName(p), width = p.width, height = p.height, nyxFill = p.nyxFill }) end
        end)
        t:SetScript("OnEnter", function(tile) pcall(tile.SetBackdropBorderColor, tile, UI.HoverColor()) end)
        t:SetScript("OnLeave", function() md:DrawPaintings() end)
        t:Hide()
        self.paintTiles[i] = t
    end
    self.paintNote = UI.At(UI.Text(v, "", nil, UI.MUTED, w), v, 0, -(h - 14))
    v:EnableMouseWheel(true)
    v:SetScript("OnMouseWheel", function(_, delta)
        md.paintOffset = md.paintOffset - (delta or 0)
        md:DrawPaintings()
    end)
end

-- Draws the tiles in view and marks the one in use.
function Designer:DrawPaintings()
    if not self.paintTiles then return end
    local list = Paintings(self.opts.nyxBacks)
    local total = math.ceil(#list / PAINT_COLS)
    self.paintOffset = math.max(0, math.min(self.paintOffset, total - self.paintRows))
    local a = self:IsOn() and self:W() or nil
    local now = a and tostring(a.value) or nil
    for i, t in ipairs(self.paintTiles) do
        local p = list[self.paintOffset * PAINT_COLS + i]
        if p ~= t.item then
            t.item = p
            t:SetShown(p ~= nil)
            if p then
                t.label:SetText(PaintingName(p))
                AV.fillAnimTextures[t.art] = nil
                if not (p.nyxAnim and AV.ShowFillAnim(t.art, p.nyxAnim)) then
                    t.art:SetTexCoord(0, 1, 0, 1)
                    t.art:SetTexture(AV.NyxFile and AV.NyxFile(p.value) or p.value)
                end
            end
        end
        if p then
            local on = now == tostring(p.value)
            UI.Flat(t, on and UI.SELECTED_BG or UI.PANEL_BG, on and UI.SELECTED_BORDER or UI.PANEL_BORDER)
        end
    end
    local first = self.paintOffset * PAINT_COLS
    local last = math.min(#list, first + #self.paintTiles)
    self.paintNote:SetText(("%d to %d of %d paintings%s"):format(math.min(first + 1, #list), last, #list, total > self.paintRows and ". Scroll for more." or "."))
end

--------------------------------------------------------------------------
-- Nyx backings (opts.backs, for a layer): every painted material as a tile,
-- under a heading for each shape it can take. opts.backs has
--   shapes()          the shapes offered: "SLAB", "CIRCLE", "DOME"
--   get()             the material key and shape in use, or nil
--   pick(key, shape)
--------------------------------------------------------------------------

local BACK_COLS, BACK_H = 7, 62
local BACK_HEADS = { SLAB = "Slabs: stretch to any length", CIRCLE = "Circles", DOME = "Domes: a half circle" }

function Designer:BuildBacks(v, w)
    self.backTiles, self.backHeads = {}, {}
    self.backTileW = math.floor((w - (BACK_COLS - 1) * 6) / BACK_COLS)
    self.backFrame = v
end

function Designer:DrawBacks()
    local md, v, tw = self, self.backFrame, self.backTileW
    local _, key, shape = BackName(self)
    local n, y = 0, 0
    for _, h in pairs(self.backHeads) do h:Hide() end
    for _, sh in ipairs(self.opts.backs.shapes()) do
        local head = self.backHeads[sh]
        if not head then
            head = UI.Text(v, BACK_HEADS[sh], "GameFontNormalSmall")
            self.backHeads[sh] = head
        end
        head:ClearAllPoints()
        head:SetPoint("TOPLEFT", v, "TOPLEFT", 0, y - 2)
        head:Show()
        y = y - 20
        for i, m in ipairs(NS:Module("pips").NYX_BACKINGS) do
            n = n + 1
            local t = self.backTiles[n]
            if not t then
                t = CreateFrame("Button", nil, v, "BackdropTemplate")
                t:SetSize(tw, BACK_H)
                t.tex = t:CreateTexture(nil, "ARTWORK")
                t.texY = 7
                local strip = CreateFrame("Frame", nil, t)
                strip:SetSize(tw - 14, 20)
                strip:SetPoint("TOP", t, "TOP", 0, -11)
                t.strip = { frame = strip }
                t.label = UI.Text(t, "", nil, nil, tw - 6, "CENTER")
                t.label:SetPoint("BOTTOM", t, "BOTTOM", 0, 4)
                t.label:SetWordWrap(false)
                t:SetScript("OnClick", function(tile) md.opts.backs.pick(tile.key, tile.shape); md:Sync() end)
                t:SetScript("OnEnter", function(tile) pcall(tile.SetBackdropBorderColor, tile, UI.HoverColor()) end)
                t:SetScript("OnLeave", function() md:DrawBacks() end)
                self.backTiles[n] = t
            end
            if t.key ~= m.key or t.shape ~= sh then
                t.key, t.shape = m.key, sh
                t.label:SetText(m.label)
                AV.UI.DrawMaterial(t, m.key, sh, tw - 10, BACK_H - 20)
            end
            t:ClearAllPoints()
            t:SetPoint("TOPLEFT", v, "TOPLEFT", ((i - 1) % BACK_COLS) * (tw + 6), y - math.floor((i - 1) / BACK_COLS) * (BACK_H + 6))
            local on = key == m.key and shape == sh
            UI.Flat(t, on and UI.SELECTED_BG or UI.PANEL_BG, on and UI.SELECTED_BORDER or UI.PANEL_BORDER)
            t:Show()
        end
        y = y - math.ceil(#NS:Module("pips").NYX_BACKINGS / BACK_COLS) * (BACK_H + 6) - 6
    end
    for i = n + 1, #self.backTiles do self.backTiles[i]:Hide() end
end

--------------------------------------------------------------------------
-- The gallery window
-- One window for every picture setting. It shows one designer at a time.
-- A pick shows on screen at once; Use this keeps it, and Cancel, Close or
-- Escape puts things back as they were when it opened.
--------------------------------------------------------------------------

local AW = {}
AV.ArtWindow = AW
AW.W, AW.H = 880, 700
local AW_PAD, AW_FOOT = 14, 46

-- Returns the window, built the first time.
function AW:Frame()
    if self.frame then return self.frame end
    local f = AV.UI.FlatWindow("NyxStudioArtGallery", AW.W, AW.H, "Gallery", { rightInset = 80, onClose = function() AW:Close(false) end })
    f:SetFrameStrata("DIALOG")
    self.frame = f
    self.sub = UI.Text(f, "", nil, UI.MUTED)
    self.sub:SetPoint("LEFT", f.titleText, "RIGHT", 10, 0)
    self.use = UI.Button(f, 100, 24, "Use this", true)
    self.use:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -AW_PAD, 12)
    self.use:SetScript("OnClick", function() AW:Close(true) end)
    self.cancel = UI.Button(f, 90, 24, "Cancel")
    self.cancel:SetPoint("RIGHT", self.use, "LEFT", -8, 0)
    self.cancel:SetScript("OnClick", function() AW:Close(false) end)
    UI.Tooltip(self.cancel, "Cancel", "Puts it back as it was when you opened this window.")
    self.note = UI.Text(f, "Shown on screen while this is open", nil, UI.MUTED)
    self.note:SetPoint("RIGHT", self.cancel, "LEFT", -12, 0)
    f:HookScript("OnHide", function() AW:Close(false) end)
    return f
end

-- Opens the window on a row's designer (view: the tab to start on).
function AW:Open(md, view)
    self:Close(true)
    local f = self:Frame()
    local r = md.rowOpts
    self.current = md
    self.restore = r.hold and r.hold() or nil
    f:SetTitle(type(r.title) == "function" and r.title() or r.title or "Gallery")
    self.sub:SetText(r.forWhat and ("for " .. tostring(r.forWhat() or "")) or "")
    f:Show()
    md.frame:Show()
    md:Sync()
    if view and md.viewFrames[view] then md:ShowView(view) end
    if type(f.Raise) == "function" then pcall(f.Raise, f) end
end

-- Closes it. keep true keeps what was picked; otherwise it is put back.
function AW:Close(keep)
    local md = self.current
    if not md then return end
    self.current = nil
    local restore = self.restore
    self.restore = nil
    if not keep and restore then restore() end
    md.frame:Hide()
    -- The paintings stop playing.
    for _, t in ipairs(md.paintTiles or {}) do
        AV.fillAnimTextures[t.art] = nil
        t.item = nil
    end
    if self.frame:IsShown() then self.frame:Hide() end
    if md.rowOpts.closed then md.rowOpts.closed(keep and true or false) end
end

--------------------------------------------------------------------------
-- The art row
-- opts are the designer's (AV.UI.ArtDesigner), and:
--   rowX, rowY, rowW  the row's place on parent and its width
--   title             the window's title ("Fill")
--   forWhat()         what it is for, after the title ("Healer Mana Bar")
--   hold()            returns a function that puts the settings back as
--                     they are now (for Cancel)
--   empty             the words with no picture (default "None")
--   nyx, nyxBacks     the Nyx paintings tab, with their backgrounds
--   schemes           see AV.UI.ArtDesigner
--   backs             the Nyx backings tab (see BuildBacks)
--   noClear           no x on the row
--   closed(keep)      runs after the window closes
-- Returns the designer; its row is designer.row, and designer:Open(view)
-- opens the window on it.
--------------------------------------------------------------------------

local ROW_H = 28

-- Draws a picture small on texture t in the middle of parent, as big as it
-- fits in w by h: in its own shape, or in the shape tw by th it is drawn
-- in. nil art hides it.
function AV.UI.DrawArtSmall(t, parent, art, w, h, tw, th)
    if not (type(art) == "table" and art.value ~= nil and art.value ~= "") then t:Hide() return end
    if not (tw and th and tw > 0 and th > 0) then tw, th = AV.ArtShownSize(art) end
    if not (tw and th and tw > 0 and th > 0) then tw, th = 1, 1 end
    local k = math.min(w / tw, h / th)
    t.nyxArtInset = nil
    t:ClearAllPoints()
    t:SetSize(math.max(2, tw * k), math.max(2, th * k))
    t:SetPoint("CENTER", parent, "CENTER", 0, 0)
    AV.ApplyArtLayer(t, art)
    t:SetAlpha(1)
end

function AV.UI.ArtRow(parent, opts)
    opts.x, opts.y = AW_PAD, -42
    opts.w, opts.h = AW.W - 2 * AW_PAD, AW.H - 42 - AW_FOOT
    opts.tabs = true
    opts.columns, opts.rows = 5, 3
    local md = AV.UI.ArtDesigner(AW:Frame(), opts)
    md.frame:Hide()
    md.rowOpts = opts

    local w = opts.rowW or 300
    local row = UI.At(CreateFrame("Frame", nil, parent, "BackdropTemplate"), parent, opts.rowX or 0, opts.rowY or 0)
    row:SetSize(w, ROW_H)
    UI.Flat(row, { 0.03, 0.03, 0.04, 1 }, UI.PANEL_BORDER)
    local thumbW = w >= 300 and 84 or 56
    row.thumb = UI.At(CreateFrame("Frame", nil, row), row, 3, -3)
    row.thumb:SetSize(thumbW, ROW_H - 6)
    row.thumb.tex = row.thumb:CreateTexture(nil, "ARTWORK")
    row.clear = UI.Button(row, 20, 20, "x")
    row.clear:SetPoint("RIGHT", row, "RIGHT", -4, 0)
    row.clear:SetScript("OnClick", function() md:Remove() end)
    UI.Tooltip(row.clear, "Remove", "Takes the picture off.")
    row.change = UI.Button(row, 74, 20, "Choose...")
    row.change:SetPoint("RIGHT", row.clear, "LEFT", -4, 0)
    row.change:SetScript("OnClick", function() md:Open() end)
    row.name = UI.Text(row, "")
    row.name:SetPoint("LEFT", row, "LEFT", thumbW + 10, 0)
    row.name:SetPoint("RIGHT", row.change, "LEFT", -6, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    md.row = row

    if opts.noClear then
        row.clear:Hide()
        row.change:ClearAllPoints()
        row.change:SetPoint("RIGHT", row, "RIGHT", -4, 0)
    end
    if opts.backs then
        local strip = CreateFrame("Frame", nil, row)
        strip:SetSize(thumbW - 6, 14)
        strip:SetPoint("LEFT", row, "LEFT", 6, 0)
        row.mat = { tex = strip:CreateTexture(nil, "ARTWORK"), strip = { frame = strip } }
    end

    function md:Open(view) AW:Open(self, view) end

    -- Returns the picture's name: the pick's, a Nyx painting's, or what the
    -- file is called.
    function md:ArtName()
        local a = self.opts.get()
        if not a then return nil end
        for _, p in ipairs(AV.ArtPresets or {}) do
            if tostring(p.value) == tostring(a.value) then return PaintingName(p) end
        end
        return self.view:DescribeCurrent()
    end

    -- Redraws the row from the draft.
    function md:SyncRow()
        local a = self.opts.get()
        local has = a ~= nil and a.value ~= nil and a.value ~= ""
        local target = self.opts.target() or {}
        AV.UI.DrawArtSmall(row.thumb.tex, row.thumb, has and a or nil, thumbW, ROW_H - 6, target.width, target.height)
        row.thumb:SetShown(has)
        local name = opts.empty or "None"
        if has then
            name = self.pickName or self:ArtName()
        end
        if row.mat then
            local mat, key, shape = BackName(self)
            AV.UI.DrawMaterial(row.mat, key, shape, thumbW - 6, ROW_H - 6)
            if mat then name, has = mat, true end
        end
        row.name:ClearAllPoints()
        row.name:SetPoint("LEFT", row, "LEFT", has and (thumbW + 10) or 8, 0)
        row.name:SetPoint("RIGHT", row.change, "LEFT", -6, 0)
        row.name:SetText((tostring(name):gsub("^Background: ", "")))
        row.name:SetTextColor(unpack(has and { 1, 1, 1 } or UI.MUTED))
        row.change:SetText(has and "Change..." or "Choose...")
        row.clear:SetEnabled(has)
    end

    -- Shows or hides the row (the designer is only ever in the window).
    function md:SetShown(on)
        row:SetShown(on and true or false)
        if on then self:Sync() end
    end
    return md
end
