-- NyxStudio/Shared/TextureBrowser.lua
-- Last updated: December 23, 2026 7:00pm Pacific
--
-- Texture viewing and picking.
--   AV.NewTextureView   a live preview of a texture (by number or path) or
--                       an atlas (by name) at its true shape, with a gold
--                       crop box (4 corner and 4 side handles), quarter
--                       turns, pixel trims and wheel zoom. Its
--                       BuildCropAndFit builds the whole "Crop and fit"
--                       panel: shape buttons, trims, the readout, a live
--                       preview on the target, the Fit choice, the
--                       problem note, saving to favorites and Use.
--   AV.TextureBrowser   the "Select Texture" pop-up built on a view, with
--                       typed crop values, a fit mode and a slide-out
--                       Search / Browse panel.
--   AV.NewArtBrowser    the search, category, theme (with the art list),
--                       chips (Bars / Fills, Any shape, Favorites,
--                       Recent, Treasures) and thumbnail grid
--                       (AV.NewTextureGrid) of the built-in art designer
--                       the Cast Bar, Resource Bars and Themes tabs share
--                       (AV.UI.ArtDesigner, Shared/ArtDesigner.lua).

local ADDON_NAME, NS = ...
NS.AV = NS.AV or {}
local AV = NS.AV
local UI = NS.UI

-- Smallest and largest preview zoom.
local MIN_ZOOM, MAX_ZOOM = 0.5, 4
-- Size in pixels of the gold square at each handle of the crop box. Its
-- drag area is a little larger, 16 pixels.
local HANDLE_SIZE = 9
-- Smallest crop box, as a fraction of the image, so it never collapses.
local MIN_CROP = 0.02

-- The art picker's Treasures chip: true shows every treasure whatever
-- its shape, false keeps "Bars / Fills" narrowing them like any other
-- art (most treasures are square, so few would fit a long bar).
AV.TREASURES_IGNORE_FITS = true

AV.TextureKindChoices = {
    { value = "TEXTURE", text = "Texture" },
    { value = "ATLAS", text = "Atlas" },
}

-- Returns a number rounded to 3 decimals, for showing crop values.
local function Round3(n)
    return math.floor(n * 1000 + 0.5) / 1000
end

-- Returns n rounded to a whole number.
local function RoundInt(n)
    return math.floor((tonumber(n) or 0) + 0.5)
end

-- Returns the shape of a w by h box as a ratio only: "6:1", "1:3" or
-- "1:1".
function AV.RatioText(w, h)
    w, h = tonumber(w), tonumber(h)
    if not w or not h or w <= 0 or h <= 0 then return nil end
    local r = w / h
    local n = (r >= 1) and r or (1 / r)
    local text = (n >= 10) and tostring(math.floor(n + 0.5)) or string.format("%.1f", n):gsub("%.0$", "")
    if math.abs(r - 1) < 0.03 then return "1:1" end
    if r > 1 then return text .. ":1" end
    return "1:" .. text
end

--------------------------------------------------------------------------
-- Texture view
-- The state and behavior of one texture preview. The owner builds the
-- controls and stores them on the view under these names, each optional:
-- kindCycler (AV.UI.Choice), valueBox, nameBox, statusText,
-- fitModeCycler, aspectLockCheckbox, cropRow, cropToolRow and the crop
-- boxes cropLBox, cropRBox, cropTBox, cropBBox; or calls BuildCropAndFit,
-- which builds them all. view.onChange, when set, runs after the preview
-- changes.
--
-- The crop (view.crop) is four fractions of the picture before it is
-- turned: left, right, top, bottom; that is the stored format. The box on
-- screen, the trims and the shape lock work on the picture as shown
-- (turned), converted with AV.TurnRect and AV.UnturnRect. The shape lock
-- (lockedAspectRatio) is a width / height ratio in pixels of the picture
-- as shown; a picture of unknown size counts as square.
--------------------------------------------------------------------------

local TextureView = {}
TextureView.__index = TextureView
AV.TextureView = TextureView

-- Returns a new view: zoom 1, the whole image, no turn, aspect lock off,
-- fit "Keep shape, fill the bar". valueByKind keeps the value last shown
-- for each kind, so switching between Texture and Atlas and back puts it
-- in the value box again.
function AV.NewTextureView()
    return setmetatable({
        zoom = 1, crop = { 0, 1, 0, 1 }, kind = "TEXTURE", value = "1", turn = 0,
        aspectLocked = false, lockedAspectRatio = 1, valueByKind = {},
        cropShape = "FREE", fitMode = AV.NEW_PICK_FIT_MODE,
    }, TextureView)
end

-- Returns the source kind: "TEXTURE" or "ATLAS".
function TextureView:GetCurrentKind()
    if self.kindCycler then return self.kindCycler:GetValue() or "TEXTURE" end
    return self.kind or "TEXTURE"
end

-- Returns the current value as a string: in TEXTURE mode a whole number
-- of at least 1, or the typed path when it is not a number; in ATLAS mode
-- the typed atlas name.
function TextureView:GetCurrentValue()
    local text = self.valueBox and self.valueBox:GetText() or self.value or ""
    text = tostring(text):gsub("^%s+", ""):gsub("%s+$", "")
    if self:GetCurrentKind() == "TEXTURE" then
        if text ~= "" and not tonumber(text) then return text end
        local id = math.floor(tonumber(text) or 1)
        if id < 1 then id = 1 end
        return tostring(id)
    end
    return text
end

-- Returns the fit mode: the fit menu's choice when the owner built one,
-- otherwise the view's own (see SetFitMode). A keep-shape mode on a
-- picture of unknown size is "SPAN", since that is how it draws.
function TextureView:GetCurrentFitMode()
    if self.fitModeCycler then return self.fitModeCycler:GetValue() or "SPAN" end
    local mode = self.fitMode or "SPAN"
    if (mode == "FILL" or mode == "FIT" or mode == "WRAP") and not self:GetNativeSize() then return "SPAN" end
    return mode
end

-- Sets the view's fit mode ("FILL", "FIT", "SPAN" or "REPEAT").
function TextureView:SetFitMode(mode)
    self.fitMode = mode or "SPAN"
    self:RefreshPreview()
end

-- Sets the kind and the value box.
function TextureView:SetKindAndValue(kind, value)
    self.kind = kind or "TEXTURE"
    if self.kindCycler then self.kindCycler:SetValue(self.kind) end
    self.value = tostring(value or "")
    if self.valueBox then self.valueBox:SetText(self.value) end
end

-- Returns the list the Search / Browse list shows for kind: the game's
-- atlases (AV.GetAtlasBrowseList) for "ATLAS", the texture presets
-- (AV.ArtPresets) otherwise.
function AV.TextureListForKind(kind)
    if kind == "ATLAS" then return AV.GetAtlasBrowseList() end
    return AV.ArtPresets
end

-- Runs when the user clicks Texture or Atlas (the kind buttons have
-- already changed): keeps the value of the kind left behind, puts back
-- the one last shown for the new kind (empty for an atlas, 1 for a
-- texture the first time) and refreshes the preview.
function TextureView:SwitchKind(kind)
    local old = self.kind or "TEXTURE"
    if kind ~= old then
        local text = self.valueBox and self.valueBox:GetText() or self.value
        self.valueByKind[old] = tostring(text or "")
        local back = self.valueByKind[kind]
        if back == nil then back = (kind == "ATLAS") and "" or "1" end
        self:SetKindAndValue(kind, back)
        self.nativeW, self.nativeH = nil, nil
    end
    self.empty = false
    self:RefreshPreview()
end

-- Returns the text that names the shown texture, such as "Texture 136243"
-- or "Atlas UF-Chi-WindFX".
function TextureView:DescribeCurrent()
    local kind = self:GetCurrentKind()
    return (kind == "TEXTURE" and "Texture " or "Atlas ") .. self:GetCurrentValue()
end

--------------------------------------------------------------------------
-- Size, shape and turn
--------------------------------------------------------------------------

-- Sets the pixel size of a texture (nil when unknown). An atlas's size
-- always comes from the game.
function TextureView:SetNativeSize(w, h)
    w, h = tonumber(w), tonumber(h)
    if w and h and w > 0 and h > 0 then
        self.nativeW, self.nativeH = w, h
    else
        self.nativeW, self.nativeH = nil, nil
    end
end

-- Returns the picture's pixel size (width, height), or nil when unknown.
function TextureView:GetNativeSize()
    if self:GetCurrentKind() == "ATLAS" then
        return AV.ArtNativeSize({ kind = "ATLAS", value = self:GetCurrentValue() })
    end
    if self.nativeW and self.nativeH then return self.nativeW, self.nativeH end
    return nil
end

-- Returns the picture's pixel size as shown (after the turn), or nil.
function TextureView:GetShownSize()
    local w, h = self:GetNativeSize()
    if not w then return nil end
    if self.turn == 90 or self.turn == 270 then return h, w end
    return w, h
end

-- Returns the width / height ratio of the picture as shown (1 when its
-- size is unknown, since it is drawn square).
function TextureView:ShownAspect()
    local w, h = self:GetShownSize()
    if not w then return 1 end
    return w / h
end

-- Returns the quarter turn (0, 90, 180 or 270).
function TextureView:GetTurn() return self.turn or 0 end

-- Sets the quarter turn. A crop shaped Square or like the target is
-- shaped again for the turned picture; a free shape lock follows the box.
function TextureView:SetTurn(turn)
    self.turn = AV.NormalizeTurn(turn)
    self:ReshapeAfterChange()
    self:ApplyZoom()
    self:RefreshPreview()
end

-- Turns the picture a quarter turn clockwise.
function TextureView:Turn90()
    self:SetTurn((self.turn or 0) + 90)
end

-- Returns the crop box as shown: { left, right, top, bottom } of the
-- turned picture.
function TextureView:GetDisplayCrop()
    return AV.TurnRect(self.crop, self.turn)
end

-- Sets the crop from a box as shown (see GetDisplayCrop).
function TextureView:SetDisplayCrop(rect)
    self:SetCropCoords(AV.UnturnRect(AV.SanitizeCrop(rect), self.turn))
end

-- Returns the pixel size of the crop as shown, or nil when the picture's
-- size is unknown.
function TextureView:GetCroppedPixelSize()
    local w, h = self:GetShownSize()
    if not w then return nil end
    local d = self:GetDisplayCrop()
    return w * (d[2] - d[1]), h * (d[4] - d[3])
end

--------------------------------------------------------------------------
-- Preview
--------------------------------------------------------------------------

-- Places one handle of the crop box.
local HANDLE_SPOTS = {
    TL = "TOPLEFT", TR = "TOPRIGHT", BL = "BOTTOMLEFT", BR = "BOTTOMRIGHT",
    L = "LEFT", R = "RIGHT", T = "TOP", B = "BOTTOM",
}
local HANDLE_ORDER = { "TL", "TR", "BL", "BR", "L", "R", "T", "B" }

-- Builds the preview into parent: a mid-gray framed box (light and dark
-- art both stay visible on it) with the picture, the gold crop box with
-- its 4 corner and 4 side handles, and wheel zoom. The caller places and
-- sizes view.previewFrame. Returns it.
function TextureView:BuildPreview(parent)
    local view = self
    local previewFrame = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    UI.Flat(previewFrame, { 0.3, 0.3, 0.32, 1 }, UI.PANEL_BORDER)
    pcall(previewFrame.SetClipsChildren, previewFrame, true)
    self.previewFrame = previewFrame

    local tex = previewFrame:CreateTexture(nil, "ARTWORK")
    tex:SetPoint("CENTER", previewFrame, "CENTER", 0, 0)
    tex:SetSize(200, 200)
    self.previewTexture = tex

    -- The gold outline marks the crop. It sits above the texture and can
    -- be dragged to move the box.
    local overlay = CreateFrame("Button", nil, previewFrame, "BackdropTemplate")
    pcall(overlay.SetBackdrop, overlay, { edgeFile = UI.FLAT, edgeSize = 2 })
    pcall(overlay.SetBackdropBorderColor, overlay, 1, 0.82, 0, 0.9)
    overlay:SetFrameLevel(previewFrame:GetFrameLevel() + 5)
    overlay:Hide()
    overlay:EnableMouse(true)
    overlay:RegisterForDrag("LeftButton")
    self.cropOverlay = overlay

    -- On every frame of a drag, the cursor movement since the previous
    -- frame becomes a crop move. Screen Y grows upward but the crop's top
    -- grows downward, so the Y movement is negated.
    local function StartDrag(f, onDelta)
        view.lastCursorX, view.lastCursorY = GetCursorPosition()
        f:SetScript("OnUpdate", function()
            local x, y = GetCursorPosition()
            local dx, dy = x - view.lastCursorX, y - view.lastCursorY
            view.lastCursorX, view.lastCursorY = x, y
            local fx, fy = view:PixelDeltaToFrac(dx, dy)
            onDelta(fx, -fy)
        end)
    end
    overlay:SetScript("OnDragStart", function(f)
        StartDrag(f, function(fx, fy) view:MoveCropBy(fx, fy) end)
    end)
    overlay:SetScript("OnDragStop", function(f) f:SetScript("OnUpdate", nil) end)

    -- Eight handles: small gold squares on the corners and the middle of
    -- each side that resize the box when dragged.
    self.cropHandles = {}
    for _, edge in ipairs(HANDLE_ORDER) do
        local h = CreateFrame("Button", nil, overlay)
        h:SetSize(16, 16)
        local square = h:CreateTexture(nil, "OVERLAY")
        square:SetColorTexture(1, 0.82, 0, 1)
        square:SetSize(HANDLE_SIZE, HANDLE_SIZE)
        square:SetPoint("CENTER", h, "CENTER", 0, 0)
        h:SetPoint("CENTER", overlay, HANDLE_SPOTS[edge], 0, 0)
        h:SetFrameLevel(overlay:GetFrameLevel() + 1)
        h:EnableMouse(true)
        h:RegisterForDrag("LeftButton")
        h:SetScript("OnDragStart", function(f)
            StartDrag(f, function(fx, fy) view:ResizeCropEdge(edge, fx, fy) end)
        end)
        h:SetScript("OnDragStop", function(f) f:SetScript("OnUpdate", nil) end)
        self.cropHandles[edge] = h
    end

    -- The mouse wheel zooms in steps of 0.15; a size change refits the
    -- picture.
    previewFrame:EnableMouseWheel(true)
    previewFrame:SetScript("OnMouseWheel", function(_, delta)
        view.zoom = math.max(MIN_ZOOM, math.min(MAX_ZOOM, view.zoom + delta * 0.15))
        view:ApplyZoom()
    end)
    previewFrame:SetScript("OnSizeChanged", function() view:ApplyZoom() end)
    return previewFrame
end

-- Sizes the picture at its true shape (square when the size is unknown)
-- for the preview's size and the zoom, and moves the crop box to match.
-- At zoom 1 the picture fits the preview, less a margin and less
-- view.textTop and view.textBottom, the room an owner keeps for text
-- along the top and bottom.
function TextureView:ApplyZoom()
    if not self.previewTexture then return end
    local w, h = self.previewFrame:GetWidth() or 0, self.previewFrame:GetHeight() or 0
    local top, bottom = self.textTop or 0, self.textBottom or 0
    local boxW = math.max(40, w - 20)
    local boxH = math.max(40, h - top - bottom - 20)
    local sw, sh = self:GetShownSize()
    local fw, fh = AV.ArtFitInside(sw, sh, boxW, boxH)
    self.previewTexture:SetSize(math.max(20, fw * self.zoom), math.max(20, fh * self.zoom))
    self.previewTexture:ClearAllPoints()
    self.previewTexture:SetPoint("CENTER", self.previewFrame, "CENTER", 0, (bottom - top) / 2)
    self:RefreshCropOverlay()
end

-- Returns the view to zoom 1.
function TextureView:ResetView()
    self.zoom = 1
    self:ApplyZoom()
end

-- Shows the current kind and value in the preview (the whole picture,
-- turned), then updates the status line, the suggested name, the crop
-- box and the Crop and fit panel. Returns false only for an empty or
-- rejected atlas name. TEXTURE mode always returns true: the game reports
-- success even for a texture number that does not exist, which simply
-- shows as a flat color.
function TextureView:RefreshPreview()
    local kind = self:GetCurrentKind()
    local tex = self.previewTexture
    local ok = true
    if self.empty then
        -- Nothing picked yet: a faint square and no crop box.
        if tex then tex:SetColorTexture(1, 1, 1, 0.06) end
        self.lastStatus, self.lastOk = "Nothing picked yet.", true
        if self.statusText then self.statusText:SetText(self.lastStatus) end
        if self.cropOverlay then self.cropOverlay:Hide() end
        if self.panel then self:RefreshPanel() end
        if self.onChange then self.onChange(self) end
        return true
    end
    if kind == "ATLAS" then
        local name = self:GetCurrentValue()
        ok = name ~= "" and AV.IsKnownAtlas(name)
        if tex and ok then ok = AV.SetTextureAtlas(tex, name) end
    end
    if tex then
        local base
        if kind == "TEXTURE" then
            local value = self:GetCurrentValue()
            tex:SetTexture(tonumber(value) or AV.NyxFile(value))
            base = { 0, 1, 0, 1 }
        elseif ok then
            base = AV.AtlasRect(self:GetCurrentValue())
        end
        if base then
            local c = AV.ArtCornerCoords(base, { 0, 1, 0, 1 }, self.turn)
            if (self.turn or 0) == 0 then
                tex:SetTexCoord(c[1], c[5], c[2], c[4])
            else
                tex:SetTexCoord(c[1], c[2], c[3], c[4], c[5], c[6], c[7], c[8])
            end
        end
        if not ok then tex:SetColorTexture(0.5, 0.15, 0.15, 1) end
    end

    local status
    if not ok and kind == "ATLAS" and self:GetCurrentValue() == "" then
        status = "Pick an atlas from Search / Browse, or type its name."
    elseif not ok then
        status = "Nothing found for that name. Try another."
    elseif kind == "TEXTURE" then
        status = "Texture " .. self:GetCurrentValue() .. ". A flat, plain color means this number is not a picture; try another number or Search / Browse."
    else
        status = "Atlas \"" .. self:GetCurrentValue() .. "\""
    end
    self.lastStatus = status
    self.lastOk = ok
    if self.statusText then self.statusText:SetText(status) end
    if self.nameBox and not self.panel then self.nameBox:SetText(self:DescribeCurrent()) end
    self:RefreshCropOverlay()
    if self.panel then self:RefreshPanel() end
    if self.onChange then self.onChange(self) end
    return ok
end

--------------------------------------------------------------------------
-- Crop
-- A crop is four fractions from 0 to 1: left, right, top, bottom. It is
-- applied with texture coordinates; the image file itself is never
-- changed. Callers receive it as the third onUse argument. A view built
-- with BuildCropAndFit crops atlases too (inside the atlas's own
-- rectangle); other views crop textures only.
--------------------------------------------------------------------------

-- Returns true when the crop box and crop tools apply to what is shown.
function TextureView:CanCrop()
    return self.cropAtlases or self:GetCurrentKind() == "TEXTURE"
end

-- Returns a copy of the crop as { left, right, top, bottom }.
function TextureView:GetCropCoords()
    local c = self.crop
    return { c[1], c[2], c[3], c[4] }
end

-- Sets the crop (the whole image when nil), made valid by
-- AV.SanitizeCrop (each side 0 to 1, left before right, top before
-- bottom), and shows it in the crop boxes.
function TextureView:SetCropCoords(crop)
    self.crop = AV.SanitizeCrop(crop)
    if self.cropLBox then
        self.cropLBox:SetText(tostring(Round3(self.crop[1])))
        self.cropRBox:SetText(tostring(Round3(self.crop[2])))
        self.cropTBox:SetText(tostring(Round3(self.crop[3])))
        self.cropBBox:SetText(tostring(Round3(self.crop[4])))
    end
end

-- Reads the crop boxes, when there are any, and applies the crop to the
-- preview (the Apply crop button, and every step of a crop drag).
function TextureView:ApplyCropFields()
    if self.cropLBox then
        self:SetCropCoords({
            tonumber(self.cropLBox:GetText()) or self.crop[1],
            tonumber(self.cropRBox:GetText()) or self.crop[2],
            tonumber(self.cropTBox:GetText()) or self.crop[3],
            tonumber(self.cropBBox:GetText()) or self.crop[4],
        })
    end
    self:RefreshPreview()
end

-- Sets the crop back to the whole image and the shape back to Free.
function TextureView:ResetCrop()
    self:SetCropCoords({ 0, 1, 0, 1 })
    self.cropShape = "FREE"
    self:SetAspectLocked(false)
    self:RefreshPreview()
end

-- Places the gold crop box over the picture. When the crop does not apply
-- (an atlas outside the Crop and fit panel) the box and the crop rows are
-- hidden.
function TextureView:RefreshCropOverlay()
    if not self.cropOverlay then return end
    local shown = self:CanCrop()
    if self.cropRow then self.cropRow:SetShown(shown) end
    if self.cropToolRow then self.cropToolRow:SetShown(shown) end
    if not shown then
        self.cropOverlay:Hide()
        return
    end
    local d = self:GetDisplayCrop()
    local w, h = self.previewTexture:GetWidth(), self.previewTexture:GetHeight()
    self.cropOverlay:ClearAllPoints()
    self.cropOverlay:SetPoint("TOPLEFT", self.previewTexture, "TOPLEFT", d[1] * w, -d[3] * h)
    self.cropOverlay:SetPoint("BOTTOMRIGHT", self.previewTexture, "TOPLEFT", d[2] * w, -d[4] * h)
    self.cropOverlay:Show()
    -- The side handles show only while the box is long enough on that
    -- side to keep them clear of the corners.
    local handles = self.cropHandles
    if handles then
        local bw, bh = (d[2] - d[1]) * w, (d[4] - d[3]) * h
        handles.L:SetShown(bh >= 40)
        handles.R:SetShown(bh >= 40)
        handles.T:SetShown(bw >= 40)
        handles.B:SetShown(bw >= 40)
    end
end

-- Returns the shape lock as a ratio of fractions of the picture as shown.
function TextureView:LockedFracRatio()
    return (self.lockedAspectRatio or 1) / self:ShownAspect()
end

-- Sets the crop to the largest centered box with the given width / height
-- ratio (in pixels of the picture as shown), and turns on the aspect lock
-- at that ratio.
function TextureView:SetCropToAspectRatio(ratio)
    ratio = ratio or 1
    if ratio <= 0 then ratio = 1 end
    local frac = ratio / self:ShownAspect()
    local boxW, boxH
    if frac >= 1 then
        boxW, boxH = 1, 1 / frac
    else
        boxW, boxH = frac, 1
    end
    local l, t = (1 - boxW) / 2, (1 - boxH) / 2
    self:SetDisplayCrop({ l, l + boxW, t, t + boxH })
    self.aspectLocked = true
    self.lockedAspectRatio = ratio
    if self.aspectLockCheckbox then self.aspectLockCheckbox:Refresh() end
    self:RefreshPreview()
end

-- Shapes the crop box like the calling bar (barWidth / barHeight, passed
-- to Show()). Does nothing without a bar size.
function TextureView:CropToBar()
    if not self.barWidth or not self.barHeight or self.barHeight <= 0 then return end
    self:SetCropToAspectRatio(self.barWidth / self.barHeight)
end

-- Returns the target's width / height ratio, or nil without a target
-- size.
function TextureView:TargetRatio()
    local t = self.target
    local w, h = t and tonumber(t.width), t and tonumber(t.height)
    if w and h and w > 0 and h > 0 then return w / h end
    return nil
end

-- Sets the crop's shape: "FREE" (no lock), "SQUARE" (the largest
-- centered square, locked) or "TARGET" (the target's shape, locked).
-- "TARGET" without a target size does nothing.
function TextureView:SetCropShape(shape)
    if shape == "SQUARE" then
        self.cropShape = "SQUARE"
        self:SetCropToAspectRatio(1)
    elseif shape == "TARGET" then
        local r = self:TargetRatio()
        if not r then return end
        self.cropShape = "TARGET"
        self:SetCropToAspectRatio(r)
    else
        self.cropShape = "FREE"
        self:SetAspectLocked(false)
        self:RefreshPreview()
    end
end

-- Returns the crop's shape: "FREE", "SQUARE" or "TARGET".
function TextureView:GetCropShape() return self.cropShape or "FREE" end

-- After a turn or a new picture: a Square or target shape is shaped
-- again; a free lock takes the box's shape as shown.
function TextureView:ReshapeAfterChange()
    local shape = self.cropShape
    if shape == "SQUARE" or (shape == "TARGET" and self:TargetRatio()) then
        local r = (shape == "SQUARE") and 1 or self:TargetRatio()
        local frac = r / self:ShownAspect()
        local boxW, boxH = 1, 1 / frac
        if frac < 1 then boxW, boxH = frac, 1 end
        local l, t = (1 - boxW) / 2, (1 - boxH) / 2
        self:SetDisplayCrop({ l, l + boxW, t, t + boxH })
        self.aspectLocked, self.lockedAspectRatio = true, r
    elseif self.aspectLocked then
        self:SetAspectLocked(true)
    end
end

-- Converts a cursor movement in pixels into fractions of the picture's
-- on-screen width and height.
function TextureView:PixelDeltaToFrac(dx, dy)
    local w = (self.previewTexture and self.previewTexture:GetWidth()) or 1
    local h = (self.previewTexture and self.previewTexture:GetHeight()) or 1
    if w <= 0 then w = 1 end
    if h <= 0 then h = 1 end
    return dx / w, dy / h
end

-- Moves the whole crop box by a fraction of the picture as shown. The box
-- keeps its size and stays inside the image.
function TextureView:MoveCropBy(dxFrac, dyFrac)
    local d = self:GetDisplayCrop()
    local w, h = d[2] - d[1], d[4] - d[3]
    local l = math.max(0, math.min(1 - w, d[1] + dxFrac))
    local t = math.max(0, math.min(1 - h, d[3] + dyFrac))
    self:SetDisplayCrop({ l, l + w, t, t + h })
    self:RefreshPreview()
end

-- Resizes the crop box by moving one handle: a corner ("TL", "TR", "BL",
-- "BR") or a side ("L", "R", "T", "B"), by a fraction of the picture as
-- shown. The opposite side stays put. With the shape lock on, the other
-- direction follows the locked shape, staying inside the picture.
function TextureView:ResizeCropEdge(edge, dxFrac, dyFrac)
    local d = self:GetDisplayCrop()
    local l, r, t, b = d[1], d[2], d[3], d[4]
    local hx = (edge:find("L") and "L") or (edge:find("R") and "R") or nil
    local vy = (edge:find("T") and "T") or (edge:find("B") and "B") or nil
    if hx == "L" then l = math.min(r - MIN_CROP, math.max(0, l + dxFrac))
    elseif hx == "R" then r = math.max(l + MIN_CROP, math.min(1, r + dxFrac)) end
    if vy == "T" then t = math.min(b - MIN_CROP, math.max(0, t + dyFrac))
    elseif vy == "B" then b = math.max(t + MIN_CROP, math.min(1, b + dyFrac)) end
    if self.aspectLocked then
        local fr = self:LockedFracRatio()
        if hx then
            -- The width leads; the height follows from the side that stays.
            local w = r - l
            local room = (vy == "T") and b or (1 - t)
            local h = w / fr
            if h > room then h, w = room, room * fr end
            if hx == "L" then l = r - w else r = l + w end
            if vy == "T" then t = b - h else b = t + h end
        else
            -- A top or bottom handle: the height leads, the width follows
            -- from the left side.
            local h = b - t
            local w = h * fr
            if w > 1 - l then w, h = 1 - l, (1 - l) / fr end
            r = l + w
            if vy == "T" then t = b - h else b = t + h end
        end
    end
    self:SetDisplayCrop({ l, r, t, b })
    self:RefreshPreview()
end

-- Resizes the crop box by one corner (see ResizeCropEdge).
function TextureView:ResizeCropCorner(corner, dxFrac, dyFrac)
    self:ResizeCropEdge(corner, dxFrac, dyFrac)
end

-- Turns the aspect lock on or off. Turning it on locks to the crop box's
-- current width / height ratio in pixels as shown.
function TextureView:SetAspectLocked(on)
    self.aspectLocked = on and true or false
    if self.aspectLocked then
        local d = self:GetDisplayCrop()
        local w, h = d[2] - d[1], d[4] - d[3]
        self.lockedAspectRatio = (h > 0) and (w / h) * self:ShownAspect() or 1
    else
        self.cropShape = "FREE"
    end
    if self.aspectLockCheckbox then self.aspectLockCheckbox:Refresh() end
end

--------------------------------------------------------------------------
-- Trims
-- What the crop cuts off each side of the picture as shown, in pixels
-- when the size is known and in percent of the picture otherwise.
--------------------------------------------------------------------------

-- Returns the width and height the trims count in, and their unit:
-- the picture's pixel size as shown and "px", or 100, 100 and "%".
function TextureView:TrimUnits()
    local w, h = self:GetShownSize()
    if w then return w, h, "px" end
    return 100, 100, "%"
end

-- Returns the trims (left, right, top, bottom) as whole numbers, and the
-- unit ("px" or "%").
function TextureView:GetTrimPixels()
    local w, h, unit = self:TrimUnits()
    local d = self:GetDisplayCrop()
    return RoundInt(d[1] * w), RoundInt((1 - d[2]) * w), RoundInt(d[3] * h), RoundInt((1 - d[4]) * h), unit
end

-- Sets the crop from trims (left, right, top, bottom) in the trim unit.
-- A missing value keeps that side.
function TextureView:SetTrimPixels(left, right, top, bottom)
    local w, h = self:TrimUnits()
    local d = self:GetDisplayCrop()
    local l = tonumber(left) and tonumber(left) / w or d[1]
    local r = tonumber(right) and 1 - tonumber(right) / w or d[2]
    local t = tonumber(top) and tonumber(top) / h or d[3]
    local b = tonumber(bottom) and 1 - tonumber(bottom) / h or d[4]
    self:SetDisplayCrop({ l, r, t, b })
    if self.aspectLocked then self:SetAspectLocked(true) end
    self:RefreshPreview()
end

-- Returns the readout under the picture, such as "Cropped: 768 x 128 px
-- · wide 6:1 · matches the Cast Bar".
function TextureView:CropReadout()
    local cw, ch = self:GetCroppedPixelSize()
    local dot = " \194\183 "
    if not cw then
        local d = self:GetDisplayCrop()
        return "Cropped: " .. RoundInt((d[2] - d[1]) * 100) .. "% x " .. RoundInt((d[4] - d[3]) * 100) .. "% of the picture" .. dot .. "size unknown"
    end
    local text = "Cropped: " .. RoundInt(cw) .. " x " .. RoundInt(ch) .. " px" .. dot .. (AV.ArtShapeWords(cw, ch) or "")
    local tr = self:TargetRatio()
    if tr then
        local name = self.target.name or "target"
        if AV.SameShape(cw / ch, tr) then
            text = text .. dot .. "matches the " .. name
        else
            text = text .. dot .. "the " .. name .. " is " .. AV.RatioText(self.target.width, self.target.height)
        end
    end
    return text
end

--------------------------------------------------------------------------
-- Art settings in and out
--------------------------------------------------------------------------

-- Returns the view's pick as an art cfg: kind, value, crop, fitMode,
-- turn, and for a texture its size when known; an atlas carries
-- atlasCropFit (its crop, turn and fit are used).
function TextureView:GetArtConfig()
    local kind = self:GetCurrentKind()
    local cfg = {
        kind = kind, value = self.empty and "" or self:GetCurrentValue(), crop = self:GetCropCoords(),
        fitMode = self:GetCurrentFitMode(), turn = self.turn or 0,
    }
    if kind == "TEXTURE" then
        cfg.nativeWidth, cfg.nativeHeight = self.nativeW, self.nativeH
    else
        cfg.atlasCropFit = true
    end
    return cfg
end

-- Shows an art cfg: its kind, value, size, turn and fit, and its crop
-- when it uses one (AV.ArtUsesCrop). A cfg without a fit mode, or one
-- that stretches only because its size was unknown, starts on "Keep
-- shape, fill the bar".
function TextureView:LoadArtConfig(cfg)
    cfg = cfg or {}
    local kind = (cfg.kind == "ATLAS") and "ATLAS" or "TEXTURE"
    self.empty = cfg.value == nil or cfg.value == ""
    self.pickName = nil
    self:SetKindAndValue(kind, cfg.value or "")
    self:SetNativeSize(cfg.nativeWidth, cfg.nativeHeight)
    local uses = AV.ArtUsesCrop(cfg)
    self.turn = uses and AV.NormalizeTurn(cfg.turn) or 0
    self:SetCropCoords(uses and cfg.crop or nil)
    local mode = cfg.fitMode
    if mode == nil or (kind == "ATLAS" and not cfg.atlasCropFit) or (mode == "SPAN" and not AV.ArtNativeSize(cfg)) then
        mode = AV.NEW_PICK_FIT_MODE
    end
    self.fitMode = mode
    self.cropShape = "FREE"
    self.aspectLocked = false
    if self.aspectLockCheckbox then self.aspectLockCheckbox:Refresh() end
    self:ApplyZoom()
    self:RefreshPreview()
end

-- Shows a list or grid item (kind, value, and optional crop, width,
-- height, turn, name, nyxFill): a new pick with no turn and the whole picture
-- unless it carries a crop. The fit choice and a Square or target shape
-- stay.
function TextureView:LoadEntry(item)
    if type(item) ~= "table" or item.kind == nil then return end
    self.empty = false
    self:SetKindAndValue(item.kind, item.value)
    -- A piece of a sheet gives its file's size as fileWidth and
    -- fileHeight; width and height are then the piece's.
    self:SetNativeSize(item.fileWidth or item.width, item.fileHeight or item.height)
    self.turn = AV.NormalizeTurn(item.turn)
    self:SetCropCoords(item.crop)
    self.pickName = item.name
    -- A Nyx fill starts on "Keep shape, fill the bar"; its fit can still be
    -- changed after.
    if item.nyxFill then self.fitMode = AV.NEW_PICK_FIT_MODE end
    self:ReshapeAfterChange()
    self:ApplyZoom()
    self:RefreshPreview()
end

--------------------------------------------------------------------------
-- Typing and saving
--------------------------------------------------------------------------

-- Tidies the typed value and refreshes the preview (Go, or Enter in the
-- value box).
function TextureView:GoToValue()
    self.empty = false
    if self.valueBox then self.valueBox:SetText(self:GetCurrentValue()) end
    self:RefreshPreview()
end

-- Saves the current kind, value and crop as a texture favorite (a custom
-- art preset) named name in category, replacing a favorite of the same
-- name, with the picture's size and turn. An atlas favorite has a crop
-- only from the Crop and fit panel.
function TextureView:SaveFavorite(name, category)
    local kind = self:GetCurrentKind()
    local crop = self:CanCrop() and self:GetCropCoords() or { 0, 1, 0, 1 }
    local extra
    if self.panel or self.nativeW or (self.turn or 0) ~= 0 then
        extra = { width = (kind == "TEXTURE") and self.nativeW or nil, height = (kind == "TEXTURE") and self.nativeH or nil, turn = self.turn }
    end
    AV.SaveCustomArtPreset(name, kind, self:GetCurrentValue(), crop, category, extra)
    NS.Print("saved \"" .. tostring(name) .. "\" to your favorites.")
end

-- Shows a list entry: its kind and value, with its crop when it has one,
-- and its size when the entry gives one, and refreshes the preview.
function TextureView:ApplyCatalogueEntry(kind, value, entry)
    if kind == nil then return end
    self.empty = false
    if kind ~= self.kind then
        self.valueByKind[self.kind or "TEXTURE"] = self:GetCurrentValue()
    end
    self:SetKindAndValue(kind, value)
    self:SetNativeSize(entry and entry.width, entry and entry.height)
    self.turn = AV.NormalizeTurn(entry and entry.turn)
    self:SetCropCoords(entry and entry.crop or nil)
    self:ApplyZoom()
    self:RefreshPreview()
end

--------------------------------------------------------------------------
-- Target preview
-- A box shaped like the target (a bar, a pip, a Themes piece) with the
-- art drawn on it the way the target draws it.
--------------------------------------------------------------------------

-- Creates a target preview w by h on parent. Returns it; :Draw(cfg,
-- target) draws cfg on a box of the target's shape (a 4:1 box without a
-- target size).
local function NewTargetPreview(parent, w, h)
    local box = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    box:SetSize(w, h)
    UI.Flat(box, { 0.05, 0.05, 0.06, 1 }, UI.PANEL_BORDER)
    local bar = CreateFrame("Frame", nil, box)
    bar:SetPoint("CENTER", box, "CENTER", 0, 0)
    bar:SetSize(w - 16, h - 16)
    local bg = bar:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(bar)
    bg:SetColorTexture(0.12, 0.12, 0.14, 1)
    local art = bar:CreateTexture(nil, "ARTWORK")
    art:SetAllPoints(bar)
    box.bar, box.art = bar, art
    function box:Draw(cfg, target)
        local tw, th = target and tonumber(target.width), target and tonumber(target.height)
        if not tw or not th or tw <= 0 or th <= 0 then tw, th = 4, 1 end
        local bw, bh = AV.ArtFitInside(tw, th, w - 16, h - 16)
        self.bar:SetSize(math.max(2, bw), math.max(2, bh))
        AV.ApplyArtLayer(self.art, cfg)
    end
    return box
end
AV.NewArtTargetPreview = NewTargetPreview

--------------------------------------------------------------------------
-- Crop and fit panel
--------------------------------------------------------------------------

-- The fit choices the panel offers, in order.
local PANEL_FITS = { "FILL", "FIT", "SPAN", "WRAP" }

-- Sets the target the crop is for: { name, width, height, noFit,
-- preview(cfg), restore() } or nil. name, width and height give the Match
-- button, the readout's "matches the ..." and the shape of the live
-- preview; noFit hides the Fit choice.
function TextureView:SetTarget(target)
    self.target = target
    if self.cropShape == "TARGET" and not self:TargetRatio() then self.cropShape = "FREE" end
    if self.panel then
        self:ReshapeAfterChange()
        self:RefreshPreview()
    end
end

-- Builds the whole Crop and fit panel in parent and returns its frame
-- (the caller places it). opts: width, height (default 760 by 440),
-- onUse(cfg) (shows the Use button), useLabel, onSaved() (after Save to
-- favorites), noTargetPreview (leaves out the preview on the target, for
-- an owner that shows its own). Left: the picture with the crop box, the shape buttons
-- (Free, Square, Match <target>), "Keep this shape while resizing", the
-- trims, Reset crop, Turn 90° and the readout. Right: the live preview on
-- the target, the Fit choice, the problem note, the favorite save row and
-- Use. Atlases can be cropped in this panel.
function TextureView:BuildCropAndFit(parent, opts)
    opts = opts or {}
    local view = self
    local W, H = opts.width or 760, opts.height or 440
    local RW = math.min(300, math.floor(W * 0.42))
    local LW = W - RW - 16
    local panel = CreateFrame("Frame", nil, parent)
    panel:SetSize(W, H)
    self.panel = panel
    self.panelOpts = opts
    self.cropAtlases = true

    -- The trims take one row when the left side is wide enough for four
    -- boxes, and two rows (Left and Right, then Top and Bottom) otherwise.
    local trimRows = (LW - 58) / 4 >= 96 and 1 or 2
    -- Left: the picture.
    local PH = H - 128 - (trimRows - 1) * 26
    local preview = self:BuildPreview(panel)
    preview:SetSize(LW, PH)
    preview:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, 0)
    self.textBottom = 16
    self.sizeNote = UI.Text(preview, "", "GameFontHighlightSmall", UI.LABEL, LW - 12, "CENTER")
    self.sizeNote:SetPoint("BOTTOM", preview, "BOTTOM", 0, 4)

    -- Shape buttons and the lock.
    local y = -(PH + 8)
    self.shapeButtons = {}
    local free = UI.At(UI.Button(panel, 56, 20, "Free"), panel, 0, y)
    free:SetScript("OnClick", function() view:SetCropShape("FREE") end)
    local square = UI.At(UI.Button(panel, 64, 20, "Square"), panel, 60, y)
    square:SetScript("OnClick", function() view:SetCropShape("SQUARE") end)
    local match = UI.At(UI.Button(panel, LW - 128, 20, "Match"), panel, 128, y)
    match:SetScript("OnClick", function() view:SetCropShape("TARGET") end)
    self.shapeButtons.FREE, self.shapeButtons.SQUARE, self.shapeButtons.TARGET = free, square, match
    self.matchButton = match
    self.aspectLockCheckbox = UI.At(UI.Check(panel, "Lock the ratio",
        function() return view.aspectLocked end,
        function(on)
            view:SetAspectLocked(on)
            view:RefreshPreview()
        end), panel, 0, y - 28)
    AV.UI.CheckState(self.aspectLockCheckbox, self, "aspectLocked")

    -- Trims.
    y = y - 54
    self.trimLabel = UI.At(UI.Text(panel, "Trim px", nil, UI.LABEL, 54), panel, 0, y - 4)
    self.trimBoxes = {}
    local function commitTrims()
        local v = {}
        for i = 1, 4 do v[i] = tonumber(view.trimBoxes[i]:GetText()) end
        view:SetTrimPixels(v[1], v[2], v[3], v[4])
    end
    local perRow = 4 / trimRows
    local sideW = math.floor((LW - 58) / perRow)
    for i, side in ipairs({ "Left", "Right", "Top", "Bottom" }) do
        local col = (i - 1) % perRow
        local rowY = y - math.floor((i - 1) / perRow) * 26
        local x = 58 + col * sideW
        UI.At(UI.Text(panel, side, nil, UI.MUTED, 48), panel, x, rowY - 4)
        local box = AV.UI.Field(panel, sideW - 54, function() commitTrims() end, { numeric = true })
        box:SetPoint("TOPLEFT", panel, "TOPLEFT", x + 50, rowY)
        self.trimBoxes[i] = box
        self.trimBoxes[side] = box
    end

    -- Reset crop, Turn 90° and Reset view.
    y = y - 28 - (trimRows - 1) * 26
    local reset = UI.At(UI.Button(panel, 90, 20, "Reset crop"), panel, 0, y)
    reset:SetScript("OnClick", function() view:ResetCrop() end)
    local turn = UI.At(UI.Button(panel, 84, 20, "Turn 90\194\176"), panel, 96, y)
    turn:SetScript("OnClick", function() view:Turn90() end)
    local resetView = UI.At(UI.Button(panel, 90, 20, "Reset zoom"), panel, 186, y)
    resetView:SetScript("OnClick", function() view:ResetView() end)
    self.resetCropButton, self.turnButton = reset, turn
    self.readoutText = UI.At(UI.Text(panel, "", nil, UI.GOLD, LW), panel, 0, y - 28)
    self.readoutText:SetWordWrap(false)

    -- Right: live preview on the target.
    local rx = LW + 16
    self.panelRX = rx
    local top = 0
    if not opts.noTargetPreview then
        self.targetTitle = UI.At(UI.Text(panel, "", nil, UI.LABEL, RW), panel, rx, 0)
        self.targetTitle:SetWordWrap(false)
        self.targetPreview = UI.At(NewTargetPreview(panel, RW, 64), panel, rx, -18)
        self.noTargetText = UI.At(UI.Text(panel, "Pick what this art is for with Use for to see it on that bar.", nil, UI.MUTED, RW), panel, rx, -30)
        top = -94
    end
    self.fitTop = top

    -- Fit choice: one checkbox each, only one on.
    self.fitTitle = UI.At(UI.Text(panel, "Fit", nil, UI.LABEL), panel, rx, top)
    self.fitChecks = {}
    for i, mode in ipairs(PANEL_FITS) do
        local box = UI.At(UI.Check(panel, AV.ArtFitModeLabels[mode],
            function() return view:GetCurrentFitMode() == mode end,
            function() view:SetFitMode(mode) end), panel, rx, top - 18 - (i - 1) * 22)
        box.mode = mode
        self.fitChecks[mode] = box
    end
    self.fitReason = UI.At(UI.Text(panel, "", nil, UI.MUTED, RW), panel, rx, top - 108)

    -- Problem note.
    self.problemText = UI.At(UI.Text(panel, "", nil, UI.RED, RW), panel, rx, top - 138)

    -- Favorite name, category and Save; the hint line shows prompts.
    self.saveRow = UI.At(AV.UI.FavoriteSaveRow(panel, {
        nameW = RW - 112, categoryW = 104, saveW = 140, stacked = true,
        onSave = function(name, category)
            view:SaveFavorite(name, category)
            if opts.onSaved then opts.onSaved() end
        end,
        onNeedName = function(text) AV.UI.FlashText(view.saveHint, text) end,
    }), panel, rx, -H + (opts.onUse and 104 or 50))
    self.nameBox = self.saveRow.nameBox
    self.saveHint = UI.At(UI.Text(panel, "Name it to save it to your favorites.", nil, UI.MUTED, RW), panel, rx, -H + (opts.onUse and 122 or 68))

    -- Use.
    self.useButton = UI.At(UI.Button(panel, RW, 24, opts.useLabel or "Use"), panel, rx, -H + 24)
    self.useButton:SetScript("OnClick", function()
        if view.panelOpts.onUse then view.panelOpts.onUse(view:GetArtConfig()) end
    end)
    self.useButton:SetShown(opts.onUse ~= nil)

    self:ApplyZoom()
    self:RefreshPreview()
    return panel
end

-- Redraws the Crop and fit panel: size note, shape buttons, trims,
-- readout, the live preview on the target, the Fit choice and its
-- reason, and the problem note.
function TextureView:RefreshPanel()
    local sw, sh = self:GetNativeSize()
    if self.sizeNote then
        if self.empty then
            self.sizeNote:SetText("Nothing picked yet.")
        elseif sw then
            local tw, th = self:GetShownSize()
            self.sizeNote:SetText(RoundInt(tw) .. " x " .. RoundInt(th) .. " px \194\183 " .. (AV.ArtShapeWords(tw, th) or ""))
        else
            self.sizeNote:SetText("Size unknown: drawn square, so the real shape may differ.")
        end
    end

    local target = self.target
    local tr = self:TargetRatio()
    local match = self.matchButton
    if match then
        match:SetShown(tr ~= nil)
        if tr then
            local label = "Match " .. tostring(target.name or "target") .. " (" .. AV.RatioText(target.width, target.height) .. ")"
            AV.UI.FitText(match:GetFontString(), label, match:GetWidth() - 8)
        end
        local shape = self.aspectLocked and self.cropShape or "FREE"
        for key, b in pairs(self.shapeButtons) do b:SetSelected(key == shape) end
        self.aspectLockCheckbox:Refresh()
    end

    if self.trimBoxes then
        local l, r, t, b, unit = self:GetTrimPixels()
        self.trimLabel:SetText(unit == "px" and "Trim px" or "Trim %")
        for i, v in ipairs({ l, r, t, b }) do self.trimBoxes[i]:SetText(tostring(v)) end
    end
    if self.readoutText then AV.UI.FitText(self.readoutText, self:CropReadout(), self.readoutText:GetWidth()) end

    local cfg = self:GetArtConfig()
    if self.targetPreview then
        local named = target and target.name
        self.targetTitle:SetText(named and ("On the " .. target.name) or "Preview")
        self.targetPreview:SetShown(tr ~= nil)
        self.noTargetText:SetShown(tr == nil)
        if tr then self.targetPreview:Draw(cfg, target) end
    end

    if self.fitChecks then
        local noFit = target and target.noFit
        self.fitTitle:SetShown(not noFit)
        for _, mode in ipairs(PANEL_FITS) do
            local box = self.fitChecks[mode]
            box:SetShown(not noFit)
            box:SetEnabled(mode == "SPAN" or sw ~= nil)
            box:Refresh()
        end
        local reason = ""
        if noFit then
            reason = "This keeps its own width and height, so the crop fills it. Match keeps the picture's shape."
        elseif not sw then
            reason = "Keep shape and Repeat need the picture's size, which isn't known for this texture, so it is stretched."
        end
        self.fitReason:SetText(reason)
        self.fitReason:ClearAllPoints()
        self.fitReason:SetPoint("TOPLEFT", self.panel, "TOPLEFT", self.panelRX, noFit and self.fitTop or (self.fitTop - 108))
    end

    if self.problemText then
        local problem = AV.ArtProblem(cfg)
        self.problemText:SetText(problem or "")
        self.problemText:SetShown(problem ~= nil)
    end
    -- A new pick suggests its name for the favorite; a typed name stays
    -- while the same picture is cropped.
    local key = cfg.kind .. ":" .. cfg.value
    if self.saveRow and self.suggestedFor ~= key then
        self.suggestedFor = key
        self.saveRow:SetSuggestion(cfg.value ~= "" and (self.pickName or self:DescribeCurrent()) or "")
    end
    if self.useButton then
        local po = self.panelOpts
        local canUse = not (po and po.canUse) or po.canUse()
        self.useButton:SetEnabled(cfg.value ~= "" and self.lastOk ~= false and canUse)
    end
end

--------------------------------------------------------------------------
-- "Select Texture" pop-up
-- Built once, on the first Show().
--------------------------------------------------------------------------

local TextureBrowser = AV.NewTextureView()
AV.TextureBrowser = TextureBrowser
TextureBrowser.currentCallback = nil

-- Returns the Search / Browse panel's heading for kind.
local function ListTitle(kind)
    return kind == "ATLAS" and "Atlases" or "Texture presets"
end

-- Returns the hint under the value box for kind.
local function ListHint(kind)
    if kind ~= "ATLAS" then
        return "Type a texture number or file path, or pick one from Search / Browse."
    end
    if #AV.GetFullAtlasList() == 0 then
        return "The atlas list comes with the NyxStudio_Index addon, which is not installed. You can still type an atlas name."
    end
    return "Search / Browse lists the game's atlases. A typed name is checked by the game."
end

-- Builds the Search / Browse panel the first time it is needed.
function TextureBrowser:EnsurePanel()
    if self.cataloguePanel then return self.cataloguePanel end
    local kind = self:GetCurrentKind()
    self.cataloguePanel = AV.BuildCataloguePanel(self.frame, {
        list = AV.TextureListForKind(kind),
        valueField = "value",
        title = ListTitle(kind),
        height = self.frame:GetHeight(),
        onUse = function(k, value, entry) TextureBrowser:ApplyCatalogueEntry(k, value, entry) end,
    })
    self.panelKind = kind
    return self.cataloguePanel
end

-- Points the Search / Browse panel (when built) and the hint at the list
-- for the current kind. The panel is reloaded only when the kind changed.
function TextureBrowser:RefreshKindList()
    local kind = self:GetCurrentKind()
    if self.listHint then self.listHint:SetText(ListHint(kind)) end
    local panel = self.cataloguePanel
    if panel and self.panelKind ~= kind then
        panel:SetOpts({
            list = AV.TextureListForKind(kind), valueField = "value", title = ListTitle(kind),
            onUse = function(k, value, entry) TextureBrowser:ApplyCatalogueEntry(k, value, entry) end,
        })
        self.panelKind = kind
    end
end

-- Runs when the user clicks Texture or Atlas: switches the value (see
-- TextureView:SwitchKind), shows that kind's list and opens Search /
-- Browse so the list is in view.
function TextureBrowser:OnKindClicked(kind)
    self:SwitchKind(kind)
    self:EnsurePanel()
    self:RefreshKindList()
    if not self.cataloguePanel:IsOpen() then self.cataloguePanel:Open() end
end

-- Builds the window: title, preview and the controls beneath it.
function TextureBrowser:Build()
    local frame = AV.UI.FlatWindow("NyxStudioTextureBrowser", 440, 676, "Select Texture", {
        onClose = function() TextureBrowser:Hide() end,
    })
    self.frame = frame
    local W = 416

    local preview = self:BuildPreview(frame)
    preview:SetSize(300, 280)
    preview:SetPoint("TOP", frame, "TOP", 0, -40)

    local c = CreateFrame("Frame", nil, frame)
    c:SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -328)
    c:SetSize(W, 336)
    self.controls = c

    self.hintText = UI.At(UI.Text(c, "Scroll to zoom. Drag inside the gold box to move it, drag a handle to resize.", nil, UI.MUTED, W), c, 0, 0)
    self.statusText = UI.At(UI.Text(c, "", nil, nil, W), c, 0, -32)

    -- Type and Search / Browse.
    local kindLabel = UI.At(UI.Text(c, "Type", nil, UI.LABEL), c, 0, -70)
    self.kindCycler = AV.UI.Choice(c, AV.TextureKindChoices, 90, "TEXTURE")
    self.kindCycler.frame:SetPoint("LEFT", kindLabel, "LEFT", 60, 0)
    self.kindCycler.onChange = function(v) TextureBrowser:OnKindClicked(v) end
    self.catalogueToggleBtn = UI.Button(c, 140, 22, "Search / Browse")
    self.catalogueToggleBtn:SetPoint("TOPRIGHT", c, "TOPRIGHT", 0, -66)
    self.catalogueToggleBtn:SetScript("OnClick", function()
        TextureBrowser:EnsurePanel()
        TextureBrowser:RefreshKindList()
        TextureBrowser.cataloguePanel:Toggle()
    end)

    -- Crop row: the four crop values, Apply crop and Reset crop.
    local cropRow = CreateFrame("Frame", nil, c)
    cropRow:SetPoint("TOPLEFT", c, "TOPLEFT", 0, -98)
    cropRow:SetSize(W, 44)
    self.cropRow = cropRow
    UI.At(UI.Text(cropRow, "Crop (0 to 1): left, right, top, bottom. Or drag the gold box.", nil, UI.LABEL, W), cropRow, 0, 0)
    local boxes = {}
    for i = 1, 4 do
        boxes[i] = UI.At(AV.UI.Field(cropRow, 48, function() TextureBrowser:ApplyCropFields() end), cropRow, (i - 1) * 54, -18)
    end
    self.cropLBox, self.cropRBox, self.cropTBox, self.cropBBox = boxes[1], boxes[2], boxes[3], boxes[4]
    local applyCrop = UI.At(UI.Button(cropRow, 96, 20, "Apply crop"), cropRow, 222, -18)
    applyCrop:SetScript("OnClick", function() TextureBrowser:ApplyCropFields() end)
    local resetCrop = UI.At(UI.Button(cropRow, 92, 20, "Reset crop"), cropRow, 324, -18)
    resetCrop:SetScript("OnClick", function() TextureBrowser:ResetCrop() end)

    -- Aspect lock and Crop to bar.
    local cropToolRow = CreateFrame("Frame", nil, c)
    cropToolRow:SetPoint("TOPLEFT", c, "TOPLEFT", 0, -148)
    cropToolRow:SetSize(W, 22)
    self.cropToolRow = cropToolRow
    self.aspectLockCheckbox = UI.At(UI.Check(cropToolRow, "Lock the ratio",
        function() return TextureBrowser.aspectLocked end,
        function(on) TextureBrowser:SetAspectLocked(on) end), cropToolRow, 0, -2)
    AV.UI.CheckState(self.aspectLockCheckbox, self, "aspectLocked")
    self.cropToBarBtn = UI.Button(cropToolRow, 110, 20, "Crop to bar")
    self.cropToBarBtn:SetPoint("TOPRIGHT", cropToolRow, "TOPRIGHT", 0, 0)
    self.cropToBarBtn:SetScript("OnClick", function() TextureBrowser:CropToBar() end)

    -- Fit mode. Art.lua defines the modes and what each one does.
    local fitLabel = UI.At(UI.Text(c, "Fit", nil, UI.LABEL), c, 0, -182)
    self.fitModeCycler = AV.UI.ChoiceMenu(c, 300, AV.ArtFitModes, function(v)
        return AV.ArtFitModeLabels[v] or v
    end, "SPAN")
    self.fitModeCycler.frame:SetPoint("LEFT", fitLabel, "LEFT", 60, 0)

    -- Value row: a texture number or path, or an atlas name, then Go.
    local valueLabel = UI.At(UI.Text(c, "Value", nil, UI.LABEL), c, 0, -212)
    self.valueBox = AV.UI.Field(c, 240, function() TextureBrowser:GoToValue() end)
    self.valueBox:SetPoint("LEFT", valueLabel, "LEFT", 60, 0)
    local go = UI.Button(c, 50, 20, "Go")
    go:SetPoint("LEFT", self.valueBox, "RIGHT", 8, 0)
    go:SetScript("OnClick", function() TextureBrowser:GoToValue() end)

    -- What the value box and Search / Browse offer for the kind.
    self.listHint = UI.At(UI.Text(c, "", nil, UI.MUTED, W), c, 0, -238)

    -- Name, category and Save to favorites. A name must be typed; the
    -- prompt shows in place of the hint for a few seconds.
    self.saveRow = UI.At(AV.UI.FavoriteSaveRow(c, {
        nameW = 150, categoryW = 120, saveW = 130,
        onSave = function(name, category) TextureBrowser:SaveFavorite(name, category) end,
        onNeedName = function(text) AV.UI.FlashText(TextureBrowser.hintText, text) end,
    }), c, 0, -272)
    self.nameBox = self.saveRow.nameBox

    -- Done passes the kind, value, crop and fit mode to the caller's onUse
    -- and closes the window. Crop and fit mode are nil in ATLAS mode.
    -- Show() hides this button when there is no onUse.
    self.useBtn = UI.At(UI.Button(c, 200, 24, "Done"), c, 0, -306)
    self.useBtn:SetScript("OnClick", function()
        if TextureBrowser.currentCallback then
            local kind = TextureBrowser:GetCurrentKind()
            local crop = (kind == "TEXTURE") and TextureBrowser:GetCropCoords() or nil
            local fitMode = (kind == "TEXTURE") and TextureBrowser:GetCurrentFitMode() or nil
            -- A caller whose onUse takes only (kind, value, crop) is still
            -- valid: Lua ignores the extra fitMode argument.
            TextureBrowser.currentCallback(kind, TextureBrowser:GetCurrentValue(), crop, fitMode)
        end
        TextureBrowser:Hide()
    end)
end

-- Opens the window. opts:
--   kind       "TEXTURE" or "ATLAS" (default "TEXTURE"); the window and its
--              Search / Browse list open on this kind
--   value      the texture number, path or atlas name (default 1)
--   crop       { left, right, top, bottom } to start with, TEXTURE mode
--              only (default: the whole image). A caller can pass a
--              layer's current crop to reopen the window for fine-tuning.
--   fitMode    "FILL", "FIT", "SPAN" or "REPEAT" (default "SPAN")
--   barWidth, barHeight
--              the calling bar's pixel size (optional). The Crop to bar
--              button is shown only when both are given.
--   onUse      function(kind, value, crop, fitMode), optional. When given,
--              the Done button is shown and calls it.
-- Each call starts with the aspect lock off and the zoom at 1.
function TextureBrowser:Show(opts)
    opts = opts or {}
    if not self.frame then self:Build() end

    self.currentCallback = opts.onUse
    self.useBtn:SetShown(self.currentCallback ~= nil)
    self.saveRow:RefreshCategories()

    local kind = (opts.kind == "ATLAS") and "ATLAS" or "TEXTURE"
    self.valueByKind = {}
    self:SetKindAndValue(kind, opts.value or (kind == "ATLAS" and "" or 1))
    self:SetNativeSize(nil, nil)
    self.turn = 0
    self:RefreshKindList()
    self:SetCropCoords(opts.crop)
    self.aspectLocked = false
    self.aspectLockCheckbox:Refresh()
    self.fitModeCycler:SetValue(opts.fitMode or "SPAN")

    self.barWidth = opts.barWidth
    self.barHeight = opts.barHeight
    self.cropToBarBtn:SetShown(self.barWidth ~= nil and self.barHeight ~= nil)

    self.zoom = 1
    self:ApplyZoom()
    self:RefreshPreview()
    self.frame:Show()
end

-- Hides the window.
function TextureBrowser:Hide()
    if self.frame then self.frame:Hide() end
    UI.CloseMenu()
end

--------------------------------------------------------------------------
-- Art browser
-- The search, chips and thumbnail grid of the built-in art designer
-- (AV.UI.ArtDesigner, Shared/ArtDesigner.lua): a search box, a category
-- menu, a theme menu (with the art list), the chips (Bars / Fills, Any
-- shape, Favorites, Recent, Treasures) and a grid (AV.NewTextureGrid).
-- Clicking a picture hands it to the owner (opts.onPick).
--------------------------------------------------------------------------

local ArtBrowser = {}
ArtBrowser.__index = ArtBrowser

-- How far a picture's shape may be from the target's and still "fit this
-- bar": up to this many times wider or narrower.
AV.ART_FIT_TOLERANCE = 1.6
-- How many recent picks are kept (account-wide, NyxStudioDB.artRecent).
AV.ART_RECENT_MAX = 12
-- Returns the recent picks, newest first, creating the list when missing.
function AV.GetRecentArt()
    if type(NyxStudioDB) ~= "table" then NyxStudioDB = {} end
    if type(NyxStudioDB.artRecent) ~= "table" then NyxStudioDB.artRecent = {} end
    return NyxStudioDB.artRecent
end

-- Puts a pick first in the recent list (an earlier copy of the same
-- picture is removed) and keeps the list to AV.ART_RECENT_MAX.
function AV.AddRecentArt(item)
    if type(item) ~= "table" or not item.kind or item.value == nil or item.value == "" then return end
    local list = AV.GetRecentArt()
    local value = tostring(item.value)
    for i = #list, 1, -1 do
        if list[i].kind == item.kind and tostring(list[i].value) == value and AV.SameArtCrop(list[i].crop, item.crop) then
            table.remove(list, i)
        end
    end
    table.insert(list, 1, { kind = item.kind, value = value, name = item.name, width = item.width, height = item.height,
        crop = item.crop, fileWidth = item.fileWidth, fileHeight = item.fileHeight,
        blend = (item.blend == "ADD") and "ADD" or nil })
    while #list > AV.ART_RECENT_MAX do table.remove(list) end
end

-- Returns true when a w by h picture is near enough the target ratio to
-- fit the bar (see AV.ART_FIT_TOLERANCE). A picture of unknown size never
-- fits.
function AV.ArtFitsRatio(w, h, ratio)
    w, h = tonumber(w), tonumber(h)
    if not w or not h or w <= 0 or h <= 0 or not ratio or ratio <= 0 then return false end
    return math.abs(math.log((w / h) / ratio)) <= math.log(AV.ART_FIT_TOLERANCE)
end

-- Returns the size of a list item (AV.ArtItemSize when the grid file
-- provides it).
local function ItemSize(item)
    if AV.ArtItemSize then return AV.ArtItemSize(item) end
    local w, h = tonumber(item.width), tonumber(item.height)
    if w and h then return w, h end
    if item.kind == "ATLAS" then return AV.ArtNativeSize({ kind = "ATLAS", value = item.value }) end
    return nil
end

-- Returns the player's texture and atlas favorites as list items, with
-- the size and turn saved with each.
local function FavoriteItems()
    local out = {}
    for _, p in ipairs(AV.db and AV.db.customArtPresets or {}) do
        out[#out + 1] = { kind = p.kind, value = p.value, name = p.name, crop = p.crop, category = p.category,
            width = p.width, height = p.height, turn = p.turn, favorite = true }
    end
    return out
end

-- Returns the whole list the picker searches: the art index when
-- NyxStudio_Index has it (AV.GetArtList), otherwise the texture presets
-- and the atlas list.
local function FallbackList()
    local list, seen = {}, {}
    for _, p in ipairs(AV.ArtPresets or {}) do
        local key = tostring(p.kind) .. ":" .. tostring(p.value)
        if not seen[key] then seen[key] = true; list[#list + 1] = p end
    end
    for _, p in ipairs(AV.GetAtlasBrowseList and AV.GetAtlasBrowseList() or {}) do
        local key = "ATLAS:" .. tostring(p.value)
        if not seen[key] then seen[key] = true; list[#list + 1] = p end
    end
    return list
end

-- Builds an art browser on parent. opts: width, height, columns, rows,
-- onPick(item). Returns it; browser.frame is placed by the caller.
function AV.NewArtBrowser(parent, opts)
    opts = opts or {}
    local b = setmetatable({ opts = opts, chipShape = "FITS", target = {} }, ArtBrowser)
    b:Build(parent, opts.width or 538, opts.height or 300)
    return b
end

-- Builds the frame: the search row, the chip row and the grid.
function ArtBrowser:Build(parent, W, H)
    local browser = self
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetSize(W, H)
    self.frame, self.width = frame, W

    -- Search row: search, category, theme, and Treasures at the right.
    local rest = W - 96 - 10
    local searchW = math.floor(rest * 0.36)
    local catW = math.floor(rest * 0.32)
    local themeW = rest - searchW - catW - 20
    self.searchBox = UI.At(AV.UI.Field(frame, searchW, function() browser:RefreshList() end), frame, 0, 0)
    AV.UI.Placeholder(self.searchBox, "Search")
    -- Typing searches after a short pause, so each key press does not
    -- start a new search.
    self.searchBox:HookScript("OnTextChanged", function(_, userInput)
        if not userInput then return end
        browser.searchSerial = (browser.searchSerial or 0) + 1
        local serial = browser.searchSerial
        local function run()
            if serial == browser.searchSerial then browser:RefreshList() end
        end
        if C_Timer and C_Timer.After then C_Timer.After(0.25, run) else run() end
    end)
    self.categoryMenu = AV.UI.ChoiceMenu(frame, catW, { "All Categories" }, function(v)
        return v == "All Categories" and "All categories" or v
    end, "All Categories")
    self.categoryMenu.frame:SetPoint("LEFT", self.searchBox, "RIGHT", 10, 0)
    self.categoryMenu.onChange = function() browser:RefreshList() end
    -- The theme menu (only with the art list): "All themes", then each
    -- theme with its count, most common first.
    self.themeMenu = UI.Dropdown(frame, themeW, function() return browser:ThemeChoices() end,
        function() return browser.theme or "ALL" end,
        function(v)
            browser.theme = (v ~= "ALL") and v or nil
            browser:RefreshList()
        end, { maxRows = 16, menuWidth = 200 })
    self.themeMenu:SetPoint("LEFT", self.categoryMenu.frame, "RIGHT", 10, 0)

    -- Chips: the shape pair, then Favorites and Recent.
    self.chips = {}
    local function Chip(key, text, x, w)
        local c = UI.At(UI.Button(frame, w, 20, text), frame, x, -28)
        c:SetScript("OnClick", function() browser:ClickChip(key) end)
        self.chips[key] = c
        return c
    end
    local fits = Chip("FITS", "Bars / Fills", 0, 110)
    UI.Tooltip(fits, "Bars / Fills", "Shows pictures shaped like what you are dressing: long, thin bar and fill art for a bar, or pictures near a piece's shape.")
    Chip("ANY", "Any shape", 114, 90)
    local fav = Chip("FAVORITES", "     Favorites", 214, 96)
    local star = AV.UI.FavoriteStar(fav, 12)
    star:SetPoint("LEFT", fav, "LEFT", 8, 0)
    star:Show()
    Chip("RECENT", "Recent", 314, 80)
    -- Treasures sits at the end of the search row, after the theme menu.
    local treasures = Chip("TREASURES", "     Treasures", W - 96, 96)
    treasures:ClearAllPoints()
    UI.At(treasures, frame, W - 96, 0)
    local gem = AV.UI.TreasureGem(treasures, 12)
    gem:SetPoint("LEFT", treasures, "LEFT", 8, 0)
    gem:Show()
    UI.Tooltip(treasures, "Treasures", "Shows only the standout pictures, the ones marked with a gold gem.")
    self.countText = UI.Text(frame, "", nil, UI.MUTED, W - 404, "RIGHT")
    self.countText:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -31)
    self.countText:SetWordWrap(false)

    -- The grid (AV.NewTextureGrid, Shared/TextureGrid.lua).
    local gridH = H - 56
    local opts = self.opts
    if AV.NewTextureGrid then
        local rows = opts.rows or 2
        self.grid = AV.NewTextureGrid(frame, {
            width = W, height = gridH, columns = opts.columns or 3, rows = rows,
            tileHeight = math.floor((gridH - 26 - (rows - 1) * 6) / rows),
            onSelect = function(item) if opts.onPick then opts.onPick(item) end end,
        })
        UI.At(self.grid.frame, frame, 0, -56)
    else
        self.gridMissing = UI.At(UI.Text(frame, "The thumbnail grid is not loaded.", nil, UI.MUTED, W), frame, 0, -60)
    end
end

-- Sets the target ({ name, width, height }): "Bars / Fills" uses its
-- shape. A new target starts on Bars / Fills when it has a size.
function ArtBrowser:SetTarget(target)
    local old = self.target
    self.target = target or {}
    -- A bar (the Cast Bar and Resource Bars) only ever shows bar-shaped
    -- pictures and the Nyx fills: Bars / Fills is always on.
    if self:BarOnly() then
        self.started = true
        self.chipShape = "FITS"
        return
    end
    local changed = not old or old.width ~= self.target.width or old.height ~= self.target.height
    if changed and not self.started then
        self.started = true
        self.chipShape = self:TargetRatio() and "FITS" or "ANY"
    elseif not self:TargetRatio() then
        self.chipShape = "ANY"
    end
end

-- Marks the picture in use in the grid (kind and value), or nothing.
function ArtBrowser:SetPicked(picked)
    self.picked = picked
    if self.grid then self.grid:SetSelected(picked) end
end

-- Returns true when the target is a bar with a size: only Bars / Fills
-- pictures (and the Nyx fills) may be used on it.
function ArtBrowser:BarOnly()
    return self.target and self.target.bar and self:TargetRatio() ~= nil or false
end

-- Returns the target's width / height ratio, or nil.
function ArtBrowser:TargetRatio()
    local w, h = tonumber(self.target and self.target.width), tonumber(self.target and self.target.height)
    if w and h and w > 0 and h > 0 then return w / h end
    return nil
end

-- Runs when a chip is clicked. Bars / Fills and Any shape are a pair;
-- Favorites, Recent and Treasures each switch their list on or off (one
-- at a time).
function ArtBrowser:ClickChip(key)
    if key == "FITS" or key == "ANY" then
        if key == "FITS" and not self:TargetRatio() then return end
        if self:BarOnly() then key = "FITS" end
        self.chipShape = key
    else
        self.chipSource = (self.chipSource ~= key) and key or nil
    end
    self:RefreshList()
end

-- Returns the theme menu's choices (see X.ThemeChoices in the Texture
-- Viewer): "All themes", then each theme of the art list with its count.
function ArtBrowser:ThemeChoices()
    local out = { { value = "ALL", text = "All themes" } }
    local art = AV.GetArtList and AV.GetArtList()
    local themes = art and art:ThemeCounts() or {}
    -- On a bar only the bar-shaped pictures count, and themes with none
    -- are left out.
    local barCounts = self:BarCounts()
    if barCounts then
        themes = {}
        for name, n in pairs(barCounts.themes or {}) do themes[#themes + 1] = { name = name, count = n } end
        table.sort(themes, function(a, b)
            if a.count ~= b.count then return a.count > b.count end
            return a.name:lower() < b.name:lower()
        end)
    end
    for _, t in ipairs(themes) do
        out[#out + 1] = { value = t.name, text = t.name .. " (" .. t.count .. ")" }
    end
    return out
end

-- Returns true when Treasures leaves "Bars / Fills" out (see
-- AV.TREASURES_IGNORE_FITS). Never on a bar.
function ArtBrowser:TreasuresIgnoreFits()
    if self:BarOnly() then return false end
    return self.chipSource == "TREASURES" and AV.TREASURES_IGNORE_FITS and true or false
end

-- On a bar, returns the art list's counts for the bar-shaped pictures
-- (by category, and by theme in .themes); nil elsewhere or without the
-- art list.
function ArtBrowser:BarCounts()
    if not self:BarOnly() then return nil end
    local art = AV.GetArtList and AV.GetArtList()
    if not art then return nil end
    local _, counts = art:Query({ fitRatio = self:TargetRatio(), countThemes = true })
    return counts
end

-- Fills the category menu from the list in use. On a bar, categories
-- with no bar-shaped pictures are left out.
function ArtBrowser:RefreshCategories()
    local cats = { "All Categories" }
    -- On a bar, the Nyx fills have their own category, listed first.
    -- So does a target that asks for them (a backing: nyxFills).
    local bar = self.target and (self.target.bar or self.target.nyxFills) and AV.NYX_FILL_CATEGORY
    if bar then cats[#cats + 1] = bar end
    local order = AV.ArtCategoryOrder and AV.ArtCategoryOrder()
    if order and AV.GetArtList and AV.GetArtList() then
        local barCounts = self:BarCounts()
        for _, c in ipairs(order) do
            if c ~= bar and (not barCounts or (barCounts[c] or 0) > 0) then cats[#cats + 1] = c end
        end
    else
        local all = AV.GetPresetCategories(FallbackList())
        for i = 2, #all do if all[i] ~= bar then cats[#cats + 1] = all[i] end end
    end
    self.categoryMenu:SetOptions(cats)
end

-- Returns the items the grid shows for the search, category, theme and
-- chips: a plain list, or a lazy source { count, Get } over the art
-- index. The second value is how many were left out for having no known
-- size. With the art list: the player's favorites, then the art list
-- best tier first, then the built-in presets; Treasures keeps tier 1
-- only.
function ArtBrowser:BuildItems()
    local query = (self.searchBox:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local category = self.categoryMenu:GetValue()
    if category == "All Categories" then category = nil end
    local ratio = (self.chipShape == "FITS") and self:TargetRatio() or nil
    if self:TreasuresIgnoreFits() then ratio = nil end

    -- On a bar the Nyx fills come first, whatever the shape chip says;
    -- the "Nyx Fills" category lists only them.
    local nyx = {}
    local nyxFirst = self.target and (self.target.bar or self.target.nyxFills) and not self.chipSource
    if nyxFirst then
        local list = {}
        -- A fill tagged for removal only shows in developer mode.
        local dev = AV.DevMode and AV.DevMode()
        for _, p in ipairs(AV.ArtPresets or {}) do
            if p.nyx and (dev or not p.devRemove) then list[#list + 1] = p end
        end
        nyx = AV.FilterPresets(list, query, (category == AV.NYX_FILL_CATEGORY) and nil or category)
        if category and category ~= AV.NYX_FILL_CATEGORY then nyx = {} end
        if category == AV.NYX_FILL_CATEGORY then return nyx, 0 end
    end
    local items, unknown = self:BuildOtherItems(query, category, ratio, nyxFirst)
    if #nyx == 0 then return items, unknown end
    if type(items.Get) == "function" then return AV.JoinArtSources({ nyx, items }), unknown end
    local out = {}
    for _, item in ipairs(nyx) do out[#out + 1] = item end
    for _, item in ipairs(items) do out[#out + 1] = item end
    return out, unknown
end

-- The rest of ArtBrowser:BuildItems: everything but the Nyx fills shown
-- first (skipNyx leaves them out here).
function ArtBrowser:BuildOtherItems(query, category, ratio, skipNyx)
    local base
    if self.chipSource == "FAVORITES" then
        base = AV.FilterPresets(FavoriteItems(), query, category)
    elseif self.chipSource == "RECENT" then
        base = AV.FilterPresets(AV.GetRecentArt(), query, category)
    else
        local source, counts = AV.ArtBrowseSource({
            query = query ~= "" and query or nil, category = category, fitRatio = ratio,
            tier = (self.chipSource == "TREASURES") and 1 or nil, theme = self.theme, skipNyx = skipNyx,
        })
        if source then return source, counts.noSize or 0 end
        base = AV.FilterPresets(FallbackList(), query, category)
    end
    if skipNyx then
        local kept = {}
        for _, item in ipairs(base) do
            if not item.nyx then kept[#kept + 1] = item end
        end
        base = kept
    end
    if not ratio then return base, 0 end
    local out, unknown = {}, 0
    for _, item in ipairs(base) do
        local w, h = ItemSize(item)
        if not w then
            unknown = unknown + 1
        elseif AV.ArtFitsRatio(w, h, ratio) then
            out[#out + 1] = item
        end
    end
    return out, unknown
end

-- Shows the grid for the search, category and chips, and the count line.
-- keepPage keeps the grid on its page (the same search shown again).
function ArtBrowser:RefreshList(keepPage)
    for key, c in pairs(self.chips) do
        c:SetSelected(key == self.chipShape or key == self.chipSource)
    end
    self.chips.FITS:SetEnabled(self:TargetRatio() ~= nil)
    -- On a bar, Any shape is not offered.
    self.chips.ANY:SetShown(not self:BarOnly())
    local art = AV.GetArtList and AV.GetArtList() ~= nil
    self.chips.TREASURES:SetShown(art)
    self.themeMenu:SetShown(art)
    if not art then
        self.theme = nil
        if self.chipSource == "TREASURES" then self.chipSource = nil end
    end
    -- On a bar, a theme with no bar-shaped pictures is let go.
    local barCounts = self.theme and self:BarCounts()
    if barCounts and not (barCounts.themes or {})[self.theme] then self.theme = nil end
    self.themeMenu:Refresh()
    local items, unknown = self:BuildItems()
    local n = (type(items.Count) == "function" and items:Count()) or items.count or #items
    -- Opening on Bars / Fills with nothing of that shape (a pip's glow or
    -- icon) shows Any shape instead, once, rather than an empty grid.
    if n == 0 and self.chipShape == "FITS" and not self:BarOnly() and not self.chipSource
        and not self.fitsFellBack and (self.searchBox:GetText() or "") == "" then
        self.fitsFellBack = true
        self.chipShape = "ANY"
        for key, c in pairs(self.chips) do c:SetSelected(key == self.chipShape or key == self.chipSource) end
        items, unknown = self:BuildItems()
        n = (type(items.Count) == "function" and items:Count()) or items.count or #items
    end
    self.items = items
    local text = n .. " found"
    if self.chipShape == "FITS" and self:TreasuresIgnoreFits() then
        text = text .. " \194\183 every shape"
    elseif unknown > 0 then
        text = text .. " \194\183 " .. unknown .. " of unknown size hidden"
    end
    AV.UI.FitText(self.countText, text, self.width - 404)
    if self.grid then
        self.grid:SetItems(items, keepPage)
        if self.picked then self.grid:SetSelected(self.picked) end
    end
end
