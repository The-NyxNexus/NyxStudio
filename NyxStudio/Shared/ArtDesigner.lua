-- NyxStudio/Shared/ArtDesigner.lua
-- Last updated: December 6, 2026 10:04pm Pacific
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
    self.views = self:C(UI.At(UI.Segment(f, ART_VIEWS, function() return md.viewName end,
        function(v) md:ShowView(v) end, 110), f, 0, VIEWS_Y))
    local vh = o.h + VIEW_TOP
    self.viewH = vh
    self.viewFrames = {}
    for _, view in ipairs(ART_VIEWS) do
        local frame = CreateFrame("Frame", nil, f)
        frame:SetPoint("TOPLEFT", f, "TOPLEFT", 0, VIEW_TOP)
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
end
