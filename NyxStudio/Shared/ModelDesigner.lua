-- NyxStudio/Shared/ModelDesigner.lua
-- Last updated: December 5, 2026 10:42pm Pacific
--
-- The built-in 3D model designer the Cast Bar, Resource Bars and Themes
-- tabs share (AV.UI.ModelDesigner), the window that asks for a name
-- (AV.UI.NamePrompt) and a confirmation popup (AV.UI.Confirm).
--
-- The designer has a preview box on the left and, on the right, the
-- model's name ("No model" without one) with Remove and three views:
-- Browse (the shared model search: Nyx's Picks, or every game model by
-- name), Favorites (the saved models, each with its own view) and Adjust
-- (size, place, spin and the other settings). A model is always picked
-- from a list, never typed.
--
-- It works in one of two ways:
--   bar    (Cast Bar, Resource Bars) the preview shows the bar's whole
--          model scene (the bar plus room on every side, AV.BarSceneSize)
--          scaled to fit, with the bar's outline on it and the area
--          outside the bar dimmed. Dragging the outline chooses where on
--          the effect the bar sits (model.offsetX and offsetY, a share of
--          the bar's width and height, as far as the scene's edge,
--          AV.BarOffsetLimit). Dragging elsewhere spins the effect.
--   piece  (Themes) the model scene is the piece itself, so the preview
--          shows it at the piece's shape. A drag spins the effect; a
--          right-drag (or a drag with Shift held) slides the view
--          (model.panX and panY, a share of the camera distance).
-- In both, the mouse wheel makes the effect bigger or smaller, and every
-- change goes straight into the owner's draft. The preview's scene keeps
-- one actor and loads a new model only once the choice has been still
-- for a moment (AV.LoadModelDebounced).
--
-- Picking another model starts its view over (centered, no spin, tilt or
-- roll, the default zoom and lens) and, once the game reports the
-- model's box, sizes it to fill the bar's length or the piece.

local _, NS = ...
local AV = NS.AV
local UI = NS.UI

--------------------------------------------------------------------------
-- Confirmation popup
--------------------------------------------------------------------------

local pendingConfirm

-- Asks text with acceptText and Cancel buttons (a game popup registered
-- as which) and runs fn on accept. Without the game's popups, fn runs at
-- once.
function AV.UI.Confirm(which, text, acceptText, fn)
    if type(StaticPopupDialogs) ~= "table" or type(StaticPopup_Show) ~= "function" then
        fn()
        return
    end
    StaticPopupDialogs[which] = StaticPopupDialogs[which] or {
        text = "%s",
        button1 = acceptText,
        button2 = CANCEL or "Cancel",
        OnAccept = function()
            local run = pendingConfirm
            pendingConfirm = nil
            if run then run() end
        end,
        OnCancel = function() pendingConfirm = nil end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
    }
    pendingConfirm = fn
    local dialog = StaticPopup_Show(which, text)
    -- In front of every window in the same strata, NyxKnacks' too.
    if type(dialog) == "table" and type(dialog.Raise) == "function" then pcall(dialog.Raise, dialog) end
end

-- Runs the question AV.UI.Confirm asked last, as its accept button does.
function AV.UI.AcceptConfirm()
    local run = pendingConfirm
    pendingConfirm = nil
    if run then run() end
end

--------------------------------------------------------------------------
-- The name window
-- One small window for every name NyxStudio asks for (a favorite, a
-- saved preset): a title, a name box, a gray note, Save and Cancel.
--------------------------------------------------------------------------

local NamePrompt = {}
AV.UI.NamePrompt = NamePrompt

-- Builds the window on first use.
function NamePrompt:Build()
    local f = AV.UI.FlatWindow("NyxStudioNamePrompt", 380, 190, "Name", {
        onClose = function() NamePrompt:Close() end,
    })
    UI.At(UI.Text(f, "Name", nil, UI.LABEL), f, 14, -52)
    f.nameBox = UI.At(AV.UI.Field(f, 296, function() NamePrompt:Commit() end), f, 70, -48)
    f.note = UI.At(UI.Text(f, "", nil, UI.MUTED, 352), f, 14, -80)
    local cancel = UI.Button(f, 100, 22, "Cancel")
    cancel:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, 12)
    cancel:SetScript("OnClick", function() NamePrompt:Close() end)
    local save = UI.Button(f, 100, 22, "Save")
    save:SetPoint("RIGHT", cancel, "LEFT", -8, 0)
    save:SetScript("OnClick", function() NamePrompt:Commit() end)
    f.save, f.cancel = save, cancel
    self.frame = f
    return f
end

-- Opens the window. opts: title, text (what the box starts with,
-- selected so typing replaces it), note (the gray help under the box)
-- and onSave(name), which runs with the trimmed name on Save or Enter.
function NamePrompt:Open(opts)
    local f = self.frame or self:Build()
    f.opts = opts or {}
    f:SetTitle(f.opts.title or "Name")
    f.nameBox:SetText(f.opts.text or "")
    f.note:SetText(f.opts.note or "")
    f.note:SetTextColor(unpack(UI.MUTED))
    f:Show()
    pcall(f.nameBox.SetFocus, f.nameBox)
    pcall(f.nameBox.HighlightText, f.nameBox)
end

-- Saves the typed name (an empty box asks for one) and closes.
function NamePrompt:Commit()
    local f = self.frame
    if not f or not f:IsShown() then return end
    local name = (f.nameBox:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" then
        f.note:SetText("Type a name first.")
        f.note:SetTextColor(unpack(UI.RED))
        return
    end
    local onSave = f.opts and f.opts.onSave
    f.opts = nil
    f:Hide()
    if onSave then onSave(name) end
end

-- Closes the window without saving.
function NamePrompt:Close()
    local f = self.frame
    if not f then return end
    f.opts = nil
    f:Hide()
end

--------------------------------------------------------------------------
-- Sizing a model to a bar
--------------------------------------------------------------------------

-- Returns the Size that makes a model with the box minX..maxZ (at size
-- 1) fill the bar's length, for a w by h bar seen through a camera dist
-- away with a field of view of fov degrees. Only the model's extent along
-- the bar counts (sideways for a horizontal bar, up and down for a
-- vertical one), or its larger extent when that one is flat.
-- AV.FitFromBounds fits that extent to the bar's height (the field of
-- view spans the height); the bar's length is length / height times
-- that. Returns nil when the box is unusable.
function AV.FitBarSize(minX, minY, minZ, maxX, maxY, maxZ, w, h, dist, fov)
    if not minX or not h or h <= 0 then return nil end
    local vertical = h > w
    if vertical and maxZ - minZ > 0.001 then
        minY, maxY = 0, 0
    elseif not vertical and maxY - minY > 0.001 then
        minZ, maxZ = 0, 0
    end
    local scale = AV.FitFromBounds(minX, minY, minZ, maxX, maxY, maxZ, dist, fov)
    if not scale or scale ~= scale then return nil end
    return scale * math.max(w, h) / h
end

--------------------------------------------------------------------------
-- The designer
--------------------------------------------------------------------------

local MODEL_VIEWS = {
    { value = "BROWSE", text = "Browse" },
    { value = "FAVORITES", text = "Favorites" },
    { value = "ADJUST", text = "Adjust" },
}

-- How much one notch of the mouse wheel changes Size.
local WHEEL_SIZE_STEP = 1.1
-- The smallest grab area around the bar outline, so a thin bar can be
-- picked up.
local OUTLINE_GRAB = 8
-- How much darker the area outside the bar outline is drawn.
local OUTLINE_DIM = 0.55
-- Degrees of spin per pixel dragged, and share of the view slid per pixel
-- in piece mode.
local SPIN_SPEED = 0.5
local SLIDE_SPEED = 0.005
-- How far a piece's view can slide, as a share of the camera distance.
local PAN_LIMIT = 3

local DEV_PICK_TEXT = {
    flag = "Flag for Nyx's Picks (dev)",
    unflag = "Unflag from Nyx's Picks (dev)",
    remove = "Remove from Nyx's Picks (dev)",
    keep = "Keep in Nyx's Picks (dev)",
}

-- Clamps a number between lo and hi.
local function Clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end

-- Rounds a share to three places, so saved values stay short.
local function Round3(v) return math.floor(v * 1000 + 0.5) / 1000 end

-- Rounds a size to two places.
local function Round2(v) return math.floor(v * 100 + 0.5) / 100 end

-- Turns radians into whole degrees from -180 to 180.
local function Degrees(rad)
    local deg = math.deg(tonumber(rad) or 0) % 360
    if deg > 180 then deg = deg - 360 end
    return math.floor(deg + 0.5)
end

-- Returns the saved favorites that can be shown, oldest first.
local function ShownFavorites()
    local out = {}
    for _, fav in ipairs(AV.ModelFavorites()) do
        if AV.IsModelKindShown(fav.kind) then out[#out + 1] = fav end
    end
    return out
end

-- Places a dim texture over the box area from x1, y1 to x2, y2 (box
-- units from its center), or hides it when that area is empty.
local function PlaceDim(t, box, x1, y1, x2, y2)
    t:ClearAllPoints()
    if x2 - x1 < 0.5 or y2 - y1 < 0.5 then
        t:Hide()
        return
    end
    t:SetSize(x2 - x1, y2 - y1)
    t:SetPoint("BOTTOMLEFT", box, "CENTER", x1, y1)
    t:Show()
end

local Designer = {}
Designer.__index = Designer

-- Creates a designer on parent. opts:
--   model()         the model settings table being edited (the draft's)
--   changed()       runs after every change the designer makes; the
--                   owner redraws its tab, including designer:Sync()
--   defaults()      a default model table (cameraDistance, fov, scale)
--   bar             bar mode: { size() returns the bar's width and
--                   height, inset() the border thickness inside which
--                   the bar draws the model (default 0) }
--   frameSize()     piece mode (no bar): the piece's width and height
--   x, y            the preview box's top left corner on parent
--   boxW, boxH      the preview box's size
--   rightX, rightW  the column on the right
--   viewH           the height of the views under the view buttons
--   fillModes       optional: { choices, texts, blocked } for a Fill row on
--                   Adjust. blocked(value), when given, returns a reason
--                   (text) when that choice cannot be used right now: its
--                   button is grayed out and the reason shows under the
--                   row while it is the saved choice
--   roll            true adds a Roll slider
--   zoomMax         the Zoom slider's top (default 30)
--   sizeMin, sizeMax  Size's range (default 0.1 to 10)
--   thing           what the model is on ("bar" or "piece"), for texts
--   dialogPrefix    prefix for the popups' names
-- Returns the designer. Its widgets and state are fields of it (the
-- names the tests use); call designer:Sync() to redraw it.
function AV.UI.ModelDesigner(parent, opts)
    local md = setmetatable({ opts = opts, controls = {} }, Designer)
    md.thing = opts.thing or "bar"
    md.sizeMin, md.sizeMax = opts.sizeMin or 0.1, opts.sizeMax or 10
    md.modelViewName = "BROWSE"
    md.showOutline = opts.bar ~= nil
    md:BuildPreview(parent)
    md:BuildRight(parent)
    AV.OnFavoritesChanged(function() if md.page:IsVisible() then md:Sync() end end)
    AV.OnDevModeChanged(function() if md.page:IsVisible() then md:Sync() end end)
    return md
end

-- Registers a control that UI.Refresh redraws from the draft.
function Designer:C(control)
    self.controls[#self.controls + 1] = control
    return control
end

-- Returns the model being edited.
function Designer:M()
    return self.opts.model()
end

-- Returns a getter and setter for the model setting key.
function Designer:Access(key)
    local md = self
    return function() return md:M()[key] end,
        function(v) md:M()[key] = v; md.opts.changed() end
end

-- Returns how far the bar can go each way (bar mode), as a share of the
-- bar's width and height.
function Designer:Limits()
    local w, h = self.opts.bar.size()
    return AV.BarOffsetLimit(w, h)
end

-- Returns the name of the model being edited: the picked list entry's,
-- one of Nyx's Picks', the newest favorite's, or its type and number.
-- nil when there is no model.
function Designer:ModelName()
    local m = self:M()
    if not AV.IsModelKindShown(m.kind) or (tonumber(m.id) or 0) <= 0 then return nil end
    local picked = self.pickedEntry
    if picked and picked.kind == m.kind and tonumber(picked.id) == tonumber(m.id) then
        return AV.EntryDisplayName(picked)
    end
    local builtIn = AV.FindBuiltInModel(m.kind, m.id)
    if builtIn then return AV.EntryDisplayName(builtIn) end
    local favs = AV.FindModelFavorites(m.kind, m.id)
    if #favs > 0 then return tostring(favs[#favs].name) end
    return (AV.ModelAssetKindLabels[m.kind] or tostring(m.kind)) .. " " .. tostring(m.id)
end

-- Puts a model's view back to the start: centered, no spin, tilt or
-- roll, the default zoom and lens. Size is left for the fit.
function Designer:ResetModelView(m)
    local def = self.opts.defaults()
    if self.opts.bar then
        m.offsetX, m.offsetY = 0, 0
    else
        m.panX, m.panY = 0, 0
    end
    m.yaw, m.pitch = 0, 0
    if self.opts.roll then m.roll = 0 end
    m.cameraDistance, m.fov = def.cameraDistance or 3, def.fov or 60
end

-- Sets the model's kind and number and starts its view over. Kinds other
-- than None, Spell Visual and a file model are ignored.
function Designer:SetModel(kind, id)
    if kind ~= "NONE" and kind ~= "SPELLVISUAL" and kind ~= "FILEID" then return end
    local m = self:M()
    m.kind, m.id = kind, tonumber(id) or 0
    self:ResetModelView(m)
    self.newPick = true
    self.opts.changed()
end

-- Puts the view back to the start and sizes the model: to fill the bar's
-- length (bar mode, AV.FitBarSize) or to show the whole model in the
-- piece (piece mode, AV.FitFromBounds, which also slides it to the
-- middle), when the game reports the model's box. Without a box Size goes
-- back to its default. The box minX..maxZ can be passed in; otherwise the
-- shown model's box is read. With keepPlace the bar stays where it sits.
function Designer:FitModel(minX, minY, minZ, maxX, maxY, maxZ, keepPlace)
    local m, def = self:M(), self.opts.defaults()
    if not keepPlace then self:ResetModelView(m) end
    m.cameraDistance, m.fov = def.cameraDistance or 3, def.fov or 60
    m.yaw, m.pitch = 0, 0
    if self.opts.roll then m.roll = 0 end
    if not minX and self.modelShown and self.modelActor then
        minX, minY, minZ, maxX, maxY, maxZ = AV.GetActorBounds(self.modelActor)
    end
    local size
    if self.opts.bar then
        local w, h = self.opts.bar.size()
        size = AV.FitBarSize(minX, minY, minZ, maxX, maxY, maxZ, math.max(1, w), math.max(1, h), m.cameraDistance, m.fov)
    elseif minX then
        local scale, panX, panY = AV.FitFromBounds(minX, minY, minZ, maxX, maxY, maxZ, m.cameraDistance, m.fov)
        if scale and scale == scale then
            size = scale
            local kept = Clamp(scale, self.sizeMin, self.sizeMax)
            m.panX = Clamp(Round3((panX or 0) * kept / scale), -PAN_LIMIT, PAN_LIMIT)
            m.panY = Clamp(Round3((panY or 0) * kept / scale), -PAN_LIMIT, PAN_LIMIT)
        end
    end
    -- No box: a bar gets AV.FIT_NO_BOX_BAR_SIZE instead of the plain
    -- default, so a particle effect shows on the bar rather than as a dot.
    self.fitGuessed = (size == nil and self.opts.bar ~= nil and not minX)
    if self.fitGuessed then size = AV.FIT_NO_BOX_BAR_SIZE end
    m.scale = size and Clamp(Round2(size), self.sizeMin, self.sizeMax) or (def.scale or 1)
    if self.hintText and self.opts.bar then
        self.hintText:SetText(self.fitGuessed
            and "The game gives no size for this effect, so Fit used a starting size. Scroll or use Size to adjust it."
            or self.baseHint)
    end
    self.opts.changed()
end

-- Shows one of the views on the right ("BROWSE", "FAVORITES", "ADJUST").
function Designer:ShowModelView(name)
    self.modelViewName = name
    for key, frame in pairs(self.modelViewFrames or {}) do frame:SetShown(key == name) end
    if self.modelViews then self.modelViews:Refresh() end
    if name == "FAVORITES" then self:SyncFavorites() end
    UI.CloseMenu()
end

--------------------------------------------------------------------------
-- Building
--------------------------------------------------------------------------

-- Creates the preview box, the bar outline and dimmed surround (bar
-- mode), the buttons and notes under it, and its mouse handling.
function Designer:BuildPreview(f)
    local o, md = self.opts, self
    self.page = f
    local pic = UI.At(UI.Picture(f, o.boxW, o.boxH), f, o.x, o.y)
    pcall(pic.SetClipsChildren, pic, true)
    local scene = CreateFrame("ModelScene", nil, pic)
    -- The box takes the mouse, so the wheel and drags work anywhere over
    -- it; the scene inside it ignores the mouse.
    pcall(scene.EnableMouse, scene, false)
    pcall(scene.EnableMouseWheel, scene, false)
    self.modelPic, self.modelScene = pic, scene
    -- Gold border on hover and during drags, a caption naming what a drag
    -- or the wheel does, and the move pointer while dragging.
    self.modelFeedback = AV.UI.AttachPreviewFeedback(pic, { borderColor = { 0.25, 0.25, 0.3, 1 } })

    -- The outline and the dimmed surround sit above the scene.
    local over = CreateFrame("Frame", nil, pic)
    over:SetAllPoints(pic)
    over:SetFrameLevel(scene:GetFrameLevel() + 2)
    pcall(over.EnableMouse, over, false)
    self.modelDims = {}
    for i = 1, 4 do
        local t = over:CreateTexture(nil, "ARTWORK")
        t:SetColorTexture(0, 0, 0, OUTLINE_DIM)
        t:Hide()
        self.modelDims[i] = t
    end
    local outline = CreateFrame("Frame", nil, over)
    pcall(outline.EnableMouse, outline, false)
    outline.edges = {}
    local edgeSpots = {
        { "TOPLEFT", "TOPRIGHT", true }, { "BOTTOMLEFT", "BOTTOMRIGHT", true },
        { "TOPLEFT", "BOTTOMLEFT", false }, { "TOPRIGHT", "BOTTOMRIGHT", false },
    }
    for i, spot in ipairs(edgeSpots) do
        local e = outline:CreateTexture(nil, "OVERLAY")
        e:SetColorTexture(1, 1, 1, 0.95)
        e:SetPoint(spot[1], outline, spot[1], 0, 0)
        e:SetPoint(spot[2], outline, spot[2], 0, 0)
        if spot[3] then e:SetHeight(1) else e:SetWidth(1) end
        outline.edges[i] = e
    end
    outline:Hide()
    self.modelOutline = outline

    pic:EnableMouse(true)
    pcall(pic.EnableMouseWheel, pic, true)
    pic:SetScript("OnMouseDown", function(_, button) md:ModelDragStart(button) end)
    pic:SetScript("OnMouseUp", function() md:ModelDragStop() end)
    pic:SetScript("OnHide", function() md:ModelDragStop() end)
    pic:SetScript("OnMouseWheel", function(_, delta) md:ModelWheel(delta) end)

    -- The buttons under the box: Replay and Fit, and Save as favorite...
    -- beside them, or on the next line when the box is narrow.
    local x, y = o.x, o.y - o.boxH - 8
    local replay = UI.At(UI.Button(f, 70, 22, "Replay"), f, x, y)
    replay:SetScript("OnClick", function() md:DrawModel(true) end)
    UI.Tooltip(replay, "Replay", "Plays the effect again from the start.")
    self.replayButton = replay
    local fit = UI.At(UI.Button(f, 60, 22, "Fit"), f, x + 76, y)
    fit:SetScript("OnClick", function() md:FitModel() end)
    UI.Tooltip(fit, "Fit", o.bar
        and "Centers the effect on your bar, sizes it to fill the bar's length, and resets zoom, lens, spin and tilt."
        or "Shows the whole effect, centered, and resets zoom, lens, spin, tilt and roll.")
    self.fitButton = fit
    local saveW = 150
    local save
    if o.boxW >= 76 + 60 + 8 + saveW then
        save = UI.At(UI.Button(f, saveW, 22, "Save as favorite..."), f, x + o.boxW - saveW, y)
    else
        y = y - 28
        save = UI.At(UI.Button(f, saveW, 22, "Save as favorite..."), f, x, y)
    end
    save:SetScript("OnClick", function() md:AskSaveFavorite() end)
    UI.Tooltip(save, "Save as favorite", "Keeps this model with the view you have now, under a name you choose. One model can be saved several times, each with its own view.")
    self.saveFavButton = save

    y = y - 30
    -- The account-wide choice that reverses which way a drag spins.
    self.invertCheck = self:C(AV.UI.InvertControlsCheck(f))
    if o.bar then
        self.outlineCheck = self:C(UI.At(UI.Check(f, "Show " .. md.thing .. " outline", function() return md.showOutline end,
            function(v) md.showOutline = v and true or false; md:DrawModel(false) end), f, x, y))
        if o.boxW >= 300 then
            UI.At(self.invertCheck, f, x + 160, y)
        else
            y = y - 26
            UI.At(self.invertCheck, f, x, y)
        end
    else
        UI.At(self.invertCheck, f, x, y)
    end
    local hint = o.bar
        and "Drag to spin and tilt the effect. Right-drag (or drag with Shift held) to move it. Drag the outline to place your " .. md.thing .. ". Scroll to resize it."
        or "Drag to turn and tilt the effect. Right-drag (or drag with Shift held) to slide it. Scroll to resize it."
    self.baseHint = hint
    self.hintText = UI.At(UI.Text(f, hint, nil, UI.MUTED, o.boxW), f, x, y - 26)
    local noteY = y - 26 - (o.boxW >= 300 and 28 or 42)
    self.fileNote = UI.At(UI.Text(f, "Save asks once before it uses a new model file.", nil, UI.GOLD, o.boxW), f, x, noteY)
    self.visualNote = UI.At(UI.Text(f, "This " .. md.thing .. " uses a Spell Visual, set by number. Pick a model to replace it.", nil, UI.GOLD, o.boxW), f, x, noteY)
end

-- Creates the column on the right: the model's name with Remove, the
-- view buttons and the three views.
function Designer:BuildRight(f)
    local o, md = self.opts, self
    local rx, rw = o.rightX, o.rightW
    self.modelNameText = UI.At(UI.Text(f, "", nil, nil, rw - 78), f, rx, o.y - 4)
    self.modelNameText:SetWordWrap(false)
    local remove = UI.At(UI.Button(f, 70, 20, "Remove"), f, rx + rw - 70, o.y)
    remove:SetScript("OnClick", function()
        md.pickedEntry = nil
        md:SetModel("NONE", 0)
    end)
    UI.Tooltip(remove, "Remove", "Takes the 3D model off your " .. md.thing .. ". Its settings under Adjust are kept for the next model.")
    self.removeModel = remove

    local segW = math.floor(math.min(92, (rw - 4) / 3))
    self.modelViews = self:C(UI.At(UI.Segment(f, MODEL_VIEWS, function() return md.modelViewName end,
        function(v) md:ShowModelView(v) end, segW), f, rx, o.y - 28))

    self.modelViewFrames = {}
    for _, view in ipairs(MODEL_VIEWS) do
        local frame = CreateFrame("Frame", nil, f)
        frame:SetPoint("TOPLEFT", f, "TOPLEFT", rx, o.y - 58)
        frame:SetSize(rw, o.viewH)
        frame:Hide()
        self.modelViewFrames[view.value] = frame
    end
    self:BuildBrowse(self.modelViewFrames.BROWSE, rw, o.viewH)
    self:BuildFavorites(self.modelViewFrames.FAVORITES, rw, o.viewH)
    self:BuildAdjust(self.modelViewFrames.ADJUST, rw)
    self:ShowModelView(self.modelViewName)
end

-- Builds Browse: the shared model search, the key to its two stars, and
-- the developer button under it.
function Designer:BuildBrowse(v, w, h)
    local md = self
    self.modelList = AV.BuildCatalogueList(v, {
        width = w, height = h - 46, list = AV.ModelPresets, valueField = "id",
        onPick = function(entry)
            md.pickedEntry = entry
            md:SetModel(entry.kind, tonumber(entry.id) or entry.id)
        end,
    })
    UI.At(self.modelList.frame, v, 0, 0)

    -- The key: what each star means.
    local key = CreateFrame("Frame", nil, v)
    key:SetSize(w, 14)
    key:SetPoint("TOPLEFT", v, "TOPLEFT", 0, -(h - 42))
    local pickStar = AV.UI.PickStar(key, 12)
    pickStar:SetPoint("LEFT", key, "LEFT", 0, 0)
    pickStar:Show()
    local pickText = UI.Text(key, "Nyx's Pick", nil, UI.MUTED)
    pickText:SetPoint("LEFT", pickStar, "RIGHT", 4, 0)
    local favStar = AV.UI.FavoriteStar(key, 12)
    favStar:SetPoint("LEFT", pickText, "RIGHT", 14, 0)
    favStar:Show()
    local favText = UI.Text(key, "Your favorite", nil, UI.MUTED)
    favText:SetPoint("LEFT", favStar, "RIGHT", 4, 0)
    self.starKey = key

    -- Developer mode only: flags the shown model to join Nyx's Picks, or
    -- tags one of the picks for removal.
    local flag = UI.At(UI.Button(v, math.min(230, w), 20, ""), v, 0, -(h - 20))
    flag:SetScript("OnClick", function() md:ToggleDevPick() end)
    flag:Hide()
    self.flagPick = flag
end

-- Returns what the developer button does for the model: "flag" (a game
-- model that is not a pick), "unflag" (a flagged one), "remove" (one of
-- the picks), "keep" (a pick tagged for removal), or nil when the button
-- is not shown.
function Designer:DevPickAction()
    local m = self:M()
    if not AV.DevMode() or m.kind ~= "FILEID" or (tonumber(m.id) or 0) <= 0 then return nil end
    if AV.ModelFlaggedPick(m.id) then return "unflag" end
    if AV.FindBuiltInModel(m.kind, m.id) then
        return AV.IsModelTaggedForRemoval(m.kind, m.id) and "keep" or "remove"
    end
    return "flag"
end

-- Runs the developer button.
function Designer:ToggleDevPick()
    local m = self:M()
    local action = self:DevPickAction()
    if action == "flag" then
        AV.SetModelFlaggedPick(m.id, self:ModelName(), true)
    elseif action == "unflag" then
        AV.SetModelFlaggedPick(m.id, nil, false)
    elseif action == "remove" or action == "keep" then
        AV.SetModelTaggedForRemoval(m.kind, m.id, action == "remove")
    end
end

-- Builds Favorites: a line of help, the saved models, and Rename and
-- Delete for the chosen one.
function Designer:BuildFavorites(v, w, h)
    local md = self
    UI.At(UI.Text(v, "Each favorite keeps its own view: spin, tilt, size and position. Click one to use it.", nil, UI.MUTED, w), v, 0, 0)
    local list = AV.UI.ScrollList(v, w, h - 32 - 30, {
        rowHeight = 38, rowStep = 40,
        createRow = function(listFrame, rowW)
            local row = UI.ListRow(listFrame, rowW, 38)
            row.rowWidth = rowW
            row.star = AV.UI.FavoriteStar(row, 12)
            row.star:SetPoint("TOPLEFT", row, "TOPLEFT", 7, -5)
            row.star:Show()
            local detail = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            detail:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 8, 4)
            detail:SetJustifyH("LEFT")
            detail:SetWordWrap(false)
            detail:SetTextColor(unpack(UI.MUTED))
            row.detail = detail
            return row
        end,
        fillRow = function(row, fav)
            row:SetData("", "")
            row.name:ClearAllPoints()
            row.name:SetPoint("TOPLEFT", row, "TOPLEFT", 24, -5)
            AV.UI.FitText(row.name, tostring(fav.name or ""), row.rowWidth - 32)
            local builtIn = AV.FindBuiltInModel(fav.kind, fav.id)
            local what = builtIn and AV.EntryDisplayName(builtIn)
                or ((AV.ModelAssetKindLabels[fav.kind] or tostring(fav.kind)) .. " " .. tostring(fav.id))
            AV.UI.FitText(row.detail, what, row.rowWidth - 16)
            row:SetSelected(fav == md.selectedFav)
            row:SetScript("OnClick", function() md:UseFavorite(fav) end)
        end,
    })
    UI.At(list, v, 0, -32)
    self.favList = list
    self.favEmpty = UI.At(UI.Text(v, "No favorites yet. Pick a model, set it up, then click Save as favorite...", nil, UI.LABEL, w), v, 0, -40)

    local rename = UI.At(UI.Button(v, 90, 22, "Rename..."), v, 0, -(h - 22))
    rename:SetScript("OnClick", function() md:AskRenameFavorite() end)
    local delete = UI.At(UI.Button(v, 90, 22, "Delete"), v, 96, -(h - 22))
    delete:SetScript("OnClick", function() md:AskDeleteFavorite() end)
    UI.Tooltip(delete, "Delete", "Removes the chosen favorite. Asks first. Anything that uses its model keeps it.")
    self.favRename, self.favDelete = rename, delete
end

-- Redraws the Favorites view, keeping its scroll.
function Designer:SyncFavorites()
    if not self.favList then return end
    local favs = ShownFavorites()
    local chosen = false
    for _, fav in ipairs(favs) do
        if fav == self.selectedFav then chosen = true end
    end
    if not chosen then self.selectedFav = nil end
    self.favList:SetItems(favs, true)
    self.favEmpty:SetShown(#favs == 0)
    self.favRename:SetEnabled(chosen)
    self.favDelete:SetEnabled(chosen)
end

-- Puts a favorite's model and view into the draft. In bar mode a
-- favorite saved by a bar carries where the bar sits on the effect; one
-- without (saved in the Model Viewer or by a Themes piece) gets the bar
-- centered. In piece mode the favorite's slide is used. A favorite with
-- no view is fitted like a new pick.
function Designer:UseFavorite(fav)
    local m = self:M()
    self.selectedFav = fav
    self.pickedEntry = nil
    m.kind, m.id = fav.kind, tonumber(fav.id) or 0
    local v = type(fav.view) == "table" and fav.view or nil
    self.newPick = v == nil
    self:ResetModelView(m)
    if v then
        local def = self.opts.defaults()
        m.yaw = Degrees(v.yaw)
        m.pitch = Clamp(Degrees(v.pitch), -90, 90)
        if self.opts.roll and v.roll then m.roll = Degrees(v.roll) end
        m.scale = Clamp(Round2(tonumber(v.scale) or 1), self.sizeMin, self.sizeMax)
        m.cameraDistance = Clamp(tonumber(v.dist) or def.cameraDistance or 3, 0, self.opts.zoomMax or 30)
        if tonumber(v.fov) then m.fov = Clamp(tonumber(v.fov), 10, 120) end
        if self.opts.bar then
            local limitX, limitY = self:Limits()
            if tonumber(v.offsetX) then m.offsetX = Clamp(tonumber(v.offsetX), -limitX, limitX) end
            if tonumber(v.offsetY) then m.offsetY = Clamp(tonumber(v.offsetY), -limitY, limitY) end
        else
            m.panX = Clamp(tonumber(v.panX) or 0, -PAN_LIMIT, PAN_LIMIT)
            m.panY = Clamp(tonumber(v.panY) or 0, -PAN_LIMIT, PAN_LIMIT)
        end
    end
    self.opts.changed()
end

-- Returns the model's view in the shape a favorite keeps (see
-- ModelView:GetViewState), plus the lens, the roll and (bar mode) where
-- the bar sits.
function Designer:FavoriteView()
    local m = self:M()
    local view = {
        yaw = math.rad(m.yaw or 0), pitch = math.rad(m.pitch or 0), scale = m.scale or 1,
        dist = m.cameraDistance or 3, panX = 0, panY = 0, fov = m.fov,
    }
    if self.opts.roll then view.roll = math.rad(m.roll or 0) end
    if self.opts.bar then
        view.offsetX, view.offsetY = m.offsetX or 0, m.offsetY or 0
    else
        view.panX, view.panY = m.panX or 0, m.panY or 0
    end
    return view
end

-- Saves the model as a favorite called name, with its view. When the
-- model is already a favorite the player is asked first
-- (AV.UI.FavoriteOverwrite): Overwrite replaces the newest favorite of
-- it, Save new version adds another.
function Designer:SaveFavorite(name)
    local m, md = self:M(), self
    if not AV.IsModelKindShown(m.kind) then return end
    local fields = { name = name, kind = m.kind, id = m.id, view = self:FavoriteView() }
    local function done(record)
        NS.Print("saved \"" .. tostring(name) .. "\" to your favorites.")
        md.selectedFav = record
        md.opts.changed()
    end
    local existing = AV.FindModelFavorites(m.kind, m.id)
    if #existing == 0 then
        done(AV.SaveModelFavorite(fields))
        return
    end
    AV.UI.FavoriteOverwrite:Ask(existing,
        function(record)
            fields.category = record.category
            done(AV.SaveModelFavorite(fields, record))
        end,
        function() done(AV.SaveModelFavorite(fields)) end)
end

-- Asks for the favorite's name, starting from the model's own name.
function Designer:AskSaveFavorite()
    local name, md = self:ModelName(), self
    if not name then return end
    NamePrompt:Open({
        title = "Save as favorite", text = name,
        note = "Starts as the model's own name. Type over it to use your own. The view you have now (spin, tilt, size and position) is saved with it.",
        onSave = function(typed) md:SaveFavorite(typed) end,
    })
end

-- Asks for a new name for the chosen favorite.
function Designer:AskRenameFavorite()
    local fav = self.selectedFav
    if not fav then return end
    NamePrompt:Open({
        title = "Rename favorite", text = tostring(fav.name or ""),
        note = "Only the favorite's name changes. Its model and view stay as they are.",
        onSave = function(typed)
            fav.name = typed
            AV.SyncModelFavorites()
        end,
    })
end

-- Deletes the chosen favorite after asking.
function Designer:AskDeleteFavorite()
    local fav, md = self.selectedFav, self
    if not fav then return end
    AV.UI.Confirm((self.opts.dialogPrefix or "NYXSTUDIO") .. "_DELETE_FAVORITE",
        "Delete the favorite \"" .. tostring(fav.name or "") .. "\"? This can't be undone.", "Delete", function()
            md.selectedFav = nil
            AV.RemoveCustomModelPreset(fav)
        end)
end

-- Returns a getter and setter for where the model sits, shown as a
-- percent: in bar mode an offset ("offsetX" or "offsetY") of how far it
-- can go (100 puts the bar at the scene's edge); in piece mode a slide
-- ("panX" or "panY") of the camera distance.
function Designer:PlaceAccess(axis)
    local md = self
    if self.opts.bar then
        local key = axis == "X" and "offsetX" or "offsetY"
        local function limit()
            local limitX, limitY = md:Limits()
            return axis == "X" and limitX or limitY
        end
        return function() return math.floor((md:M()[key] or 0) / limit() * 100 + 0.5) end,
            function(v)
                local l = limit()
                md:M()[key] = Round3(Clamp(v / 100 * l, -l, l))
                md.opts.changed()
            end
    end
    local key = axis == "X" and "panX" or "panY"
    return function() return math.floor((md:M()[key] or 0) * 100 + 0.5) end,
        function(v)
            md:M()[key] = Round3(Clamp(v / 100, -PAN_LIMIT, PAN_LIMIT))
            md.opts.changed()
        end
end

-- Builds Adjust: the fill mode (when the owner has one) and the model's
-- settings.
function Designer:BuildAdjust(v, w)
    local o, md = self.opts, self
    local lw, sw = 124, math.max(60, math.min(90, w - 124 - 62))
    local y = 0
    if o.fillModes then
        self.fillSeg = self:C(UI.Segment(v, o.fillModes.choices, function() return md:M().fillMode or "NONE" end,
            function(val)
                if o.fillModes.blocked and o.fillModes.blocked(val) then return end
                md:M().fillMode = val; o.changed()
            end, 80))
        UI.Row(v, 0, "Fill", self.fillSeg, 0, math.min(lw, w - 2 * 80 - 4))
        self.fillText = UI.At(UI.Text(v, "", nil, UI.MUTED, w), v, 0, -26)
        y = -58
    end
    local function row(label, slider, tipTitle, tip)
        UI.Row(v, y, label, self:C(slider), 0, lw)
        if tip then UI.Tooltip(slider.slider, tipTitle or label, tip) end
        y = y - 24
        return slider
    end
    local pct = function(val) return math.floor(val + 0.5) .. "%" end
    local get, set = self:Access("scale")
    row("Size", UI.Slider(v, sw, self.sizeMin, self.sizeMax, 0.05, get, set))
    get, set = self:Access("cameraDistance")
    row("Zoom", UI.Slider(v, sw, 0, o.zoomMax or 30, 0.5, get, set), "Zoom", "Higher is farther away.")
    local getX, setX = self:PlaceAccess("X")
    local getY, setY = self:PlaceAccess("Y")
    if o.bar then
        self.offsetXSlider = row("Move left / right", UI.Slider(v, sw, -100, 100, 1, getX, setX, pct), "Move left / right",
            "Where your " .. md.thing .. " sits on the effect, side to side. 100% is the edge of the preview. Dragging the outline does the same.")
        self.offsetYSlider = row("Move up / down", UI.Slider(v, sw, -100, 100, 1, getY, setY, pct), "Move up / down",
            "Where your " .. md.thing .. " sits on the effect, up and down. 100% is the edge of the preview. Dragging the outline does the same.")
    else
        self.offsetXSlider = row("Slide left / right", UI.Slider(v, sw, -300, 300, 1, getX, setX, pct), "Slide left / right",
            "Moves the effect inside the " .. md.thing .. ". Right-dragging the preview does the same.")
        self.offsetYSlider = row("Slide up / down", UI.Slider(v, sw, -300, 300, 1, getY, setY, pct), "Slide up / down",
            "Moves the effect inside the " .. md.thing .. ". Right-dragging the preview does the same.")
    end
    get, set = self:Access("yaw")
    row("Spin", UI.Slider(v, sw, -180, 180, 1, get, set))
    get, set = self:Access("pitch")
    row("Tilt", UI.Slider(v, sw, -90, 90, 1, get, set))
    if o.roll then
        get, set = self:Access("roll")
        row("Roll", UI.Slider(v, sw, -180, 180, 1, get, set))
    end
    get, set = self:Access("fov")
    row("Lens", UI.Slider(v, sw, 10, 120, 1, get, set), "Lens", "Wider shows it smaller.")
    self.visibilitySlider = row("Opacity", UI.Slider(v, sw, 0, 100, 5,
        function() return math.floor((md:M().alpha or 1) * 100 + 0.5) end,
        function(val) md:M().alpha = Clamp(val / 100, 0, 1); o.changed() end, pct), "Opacity", "Lower makes the model more see-through.")
    self:C(UI.At(UI.Check(v, "Loop the effect", function() return md:M().loop ~= false end,
        function(val) md:M().loop = val and true or false; o.changed() end), v, 0, y - 2))
    get, set = self:Access("desaturate")
    self:C(UI.At(UI.Check(v, "Greyscale", get, function(val) set(val and true or false) end), v, 140, y - 2))
    UI.At(UI.Text(v, "3D effects use extra graphics power and some memory. If your frame rate drops, use fewer or turn some off.", nil, UI.MUTED, w), v, 0, y - 28)
end

--------------------------------------------------------------------------
-- Mouse handling
--------------------------------------------------------------------------

-- Returns the cursor's place from the preview box's center, in the box's
-- own units (x right, y up).
function Designer:CursorInBox()
    local x, y = GetCursorPosition()
    local s = self.modelPic:GetEffectiveScale() or 1
    local bx, by = self.modelPic:GetCenter()
    return x / s - (bx or 0), y / s - (by or 0)
end

-- Returns true when the box point x, y is on the bar outline (or close to
-- a thin one).
function Designer:OverOutline(x, y)
    local v = self.modelView
    if not v or not self.opts.bar or not self.showOutline then return false end
    return math.abs(x - v.ox) <= math.max(v.bw / 2, OUTLINE_GRAB)
        and math.abs(y - v.oy) <= math.max(v.bh / 2, OUTLINE_GRAB)
end

-- Starts a drag in the preview. A left drag spins and tilts the effect,
-- a right drag (or Shift) slides it. Bar mode: a left drag on the outline
-- moves the bar over the effect, and the slide moves the effect under the
-- bar (the outline's offsets, the other way).
function Designer:ModelDragStart(button)
    local m, md = self:M(), self
    local x, y = self:CursorInBox()
    local slide = button == "RightButton" or (IsShiftKeyDown and IsShiftKeyDown()) or false
    if button and button ~= "LeftButton" and not slide then return end
    if self.opts.bar and slide then
        self.modelDrag = { move = true, effect = true, x = x, y = y, offsetX = m.offsetX or 0, offsetY = m.offsetY or 0 }
    elseif self:OverOutline(x, y) then
        self.modelDrag = { move = true, x = x, y = y, offsetX = m.offsetX or 0, offsetY = m.offsetY or 0 }
    elseif slide then
        self.modelDrag = { slide = true, x = x, y = y, panX = m.panX or 0, panY = m.panY or 0 }
    else
        self.modelDrag = { x = x, y = y, yaw = m.yaw or 0, pitch = m.pitch or 0 }
    end
    local caption = self.modelDrag.effect and "Moving the effect"
        or self.modelDrag.move and ("Moving the " .. self.thing .. " outline")
        or self.modelDrag.slide and "Sliding the view" or "Spinning and tilting"
    self.modelFeedback:DragStarted(caption)
    self.modelPic:SetScript("OnUpdate", function() md:ModelDragMove() end)
end

-- Follows the cursor during a preview drag, straight into the draft.
-- Moving the outline by dx, dy box units sets the offsets to their start
-- values minus dx and dy as a share of the bar's size, so the effect
-- stays put and the bar moves over it, as far as the scene's edge.
-- Spinning and sliding go through AV.ModelDragDelta, so Invert controls
-- reverses them.
function Designer:ModelDragMove()
    local drag, v = self.modelDrag, self.modelView
    if not drag or not v then return end
    local m = self:M()
    local x, y = self:CursorInBox()
    if drag.move then
        -- Moving the effect under the bar is the outline's move turned
        -- around, so the effect follows the cursor.
        local limitX, limitY = self:Limits()
        local dir = drag.effect and -1 or 1
        m.offsetX = Round3(Clamp(drag.offsetX - dir * (x - drag.x) / (v.w * v.s), -limitX, limitX))
        m.offsetY = Round3(Clamp(drag.offsetY - dir * (y - drag.y) / (v.h * v.s), -limitY, limitY))
    elseif drag.slide then
        local dx, dy = AV.ModelDragDelta(x - drag.x, y - drag.y)
        m.panX = Round3(Clamp(drag.panX - dx * SLIDE_SPEED, -PAN_LIMIT, PAN_LIMIT))
        m.panY = Round3(Clamp(drag.panY - dy * SLIDE_SPEED, -PAN_LIMIT, PAN_LIMIT))
    else
        -- A side drag spins, an up or down drag tilts.
        local dx, dy = AV.ModelDragDelta(x - drag.x, y - drag.y)
        m.yaw = Clamp(math.floor(drag.yaw + dx * SPIN_SPEED + 0.5), -180, 180)
        m.pitch = Clamp(math.floor(drag.pitch + dy * SPIN_SPEED + 0.5), -90, 90)
    end
    self.opts.changed()
end

-- Ends a preview drag.
function Designer:ModelDragStop()
    if self.modelDrag and self.modelFeedback then self.modelFeedback:DragStopped() end
    self.modelDrag = nil
    if self.modelPic then self.modelPic:SetScript("OnUpdate", nil) end
end

-- Sizes the effect with the mouse wheel: each notch forward makes it
-- WHEEL_SIZE_STEP times bigger, each notch back that much smaller, within
-- the Size slider's range.
function Designer:ModelWheel(delta)
    local m = self:M()
    local size = (m.scale or 1) * WHEEL_SIZE_STEP ^ (delta or 0)
    m.scale = Clamp(Round2(size), self.sizeMin, self.sizeMax)
    self.opts.changed()
    self.modelFeedback:Flash(string.format("Size %.2fx", m.scale))
end

--------------------------------------------------------------------------
-- Drawing
--------------------------------------------------------------------------

-- Redraws the designer: its controls, the name, the notes, the list's
-- mark, the developer button, Favorites and the preview.
function Designer:Sync()
    local m = self:M()
    if not m then return end
    UI.Refresh(self.controls)
    local shown = AV.IsModelKindShown(m.kind) and (tonumber(m.id) or 0) > 0
    AV.UI.FitText(self.modelNameText, self:ModelName() or "No model", self.opts.rightW - 78)
    self.removeModel:SetEnabled(shown)
    self.saveFavButton:SetEnabled(shown)
    -- Model files need no question since 1.5.43, so the note stays hidden.
    self.fileNote:SetShown(false)
    self.visualNote:SetShown(shown and m.kind == "SPELLVISUAL")
    if self.fillText then
        local fm = self.opts.fillModes
        local mode = m.fillMode or "NONE"
        local reason = fm.blocked and fm.blocked(mode)
        self.fillText:SetText(reason or fm.texts[mode] or "")
        if self.fillSeg then
            for _, b in ipairs(self.fillSeg.buttons) do
                b:SetEnabled(not (fm.blocked and fm.blocked(b.value)))
            end
        end
    end

    -- The list marks the model; its rows are redrawn only when the model
    -- or a star changes, not on every drag step.
    local favs = shown and #AV.FindModelFavorites(m.kind, m.id) or 0
    local mark = tostring(m.kind) .. ":" .. tostring(m.id) .. ":" .. favs .. ":" .. tostring(AV.DevMode())
        .. ":" .. tostring(shown and AV.IsPickModel(m.kind, m.id))
    if mark ~= self.modelListMark then
        self.modelListMark = mark
        self.modelList:SetSelected(shown and { kind = m.kind, id = tonumber(m.id) } or nil)
    end

    local action = self:DevPickAction()
    self.flagPick:SetShown(action ~= nil)
    if action then self.flagPick:SetText(DEV_PICK_TEXT[action]) end

    if self.modelViewName == "FAVORITES" then self:SyncFavorites() end
    self:DrawModel(false)
end

-- Shows the model in the preview on the scene's one actor. A new pick is
-- sized once its box is known (FitModel, keeping where the bar sits). A
-- new model (or Replay, with rebuild true) is loaded with
-- AV.LoadModelDebounced, so quick clicking loads only the last one;
-- otherwise only the pose is applied. Bar mode draws the whole scene
-- around the bar scaled to fit the box, with the bar outline (the bar's
-- solid part inside its border) where the bar sits on it: minus the
-- offsets. Piece mode draws the piece's scene at the piece's shape. The
-- view's numbers are kept in modelView for dragging.
function Designer:DrawModel(rebuild)
    local m, md = self:M(), self
    local o = self.opts
    local key = tostring(m.kind) .. ":" .. tostring(m.id) .. ":" .. tostring(m.loop)
    -- A model the user just picked (not one reloaded from the saved
    -- settings) is fitted once, when the game reports its box.
    local fitNew = self.newPick and key ~= self.modelKey
    self.newPick = nil
    if rebuild or key ~= self.modelKey then
        self.modelKey = key
        self.modelShown = false
        if AV.IsModelKindShown(m.kind) and (tonumber(m.id) or 0) > 0 then
            AV.LoadModelDebounced(self.modelScene, m.kind, m.id, {
                loop = m.loop,
                onLoaded = function(actor, ok)
                    md.modelActor = actor or md.modelActor
                    md.modelShown = ok and true or false
                    if ok then AV.ApplyActorTransform(actor, md:M()) end
                    if ok and fitNew then
                        local function current() return md.modelKey == key and md.modelActor == actor and md.modelShown end
                        AV.WhenActorBoundsReady(actor, current,
                            function(x1, y1, z1, x2, y2, z2) md:FitModel(x1, y1, z1, x2, y2, z2, true) end,
                            function() md:FitModel(nil, nil, nil, nil, nil, nil, true) end)
                    end
                end,
            })
        else
            AV.ClearSceneModel(self.modelScene)
        end
    elseif self.modelShown and self.modelActor then
        AV.ApplyActorTransform(self.modelActor, m)
    end

    if not o.bar then
        -- Piece mode: the scene has the piece's shape, as large as fits.
        local w, h = o.frameSize()
        w, h = math.max(1, w or 1), math.max(1, h or 1)
        local s = math.min((o.boxW - 2) / w, (o.boxH - 2) / h)
        self.modelScene:ClearAllPoints()
        self.modelScene:SetSize(w * s, h * s)
        self.modelScene:SetPoint("CENTER", self.modelPic, "CENTER", 0, 0)
        AV.ApplySceneCamera(self.modelScene, m)
        self.modelView = { s = s, w = w, h = h }
        self.modelOutline:Hide()
        for _, dim in ipairs(self.modelDims) do dim:Hide() end
        return
    end

    local w, h = o.bar.size()
    w, h = math.max(1, w or 1), math.max(1, h or 1)
    local sw, sh = AV.BarSceneSize(w, h)
    local s = math.min((o.boxW - 2) / sw, (o.boxH - 2) / sh)
    AV.PlaceBarScene(self.modelScene, self.modelPic, w, h, { cameraDistance = m.cameraDistance, fov = m.fov }, s)

    -- The outline marks the solid part of the bar inside its border,
    -- where the bar draws the model.
    local inset = o.bar.inset and o.bar.inset() or 0
    local bw, bh = math.max(1, w - 2 * inset) * s, math.max(1, h - 2 * inset) * s
    local ox, oy = -(m.offsetX or 0) * w * s, -(m.offsetY or 0) * h * s
    self.modelView = { s = s, w = w, h = h, bw = bw, bh = bh, ox = ox, oy = oy }

    local outline = self.modelOutline
    outline:ClearAllPoints()
    outline:SetSize(bw, bh)
    outline:SetPoint("CENTER", self.modelPic, "CENTER", ox, oy)
    outline:SetShown(self.showOutline)
    local ax, ay = sw * s / 2, sh * s / 2
    local l, r, b, t = ox - bw / 2, ox + bw / 2, oy - bh / 2, oy + bh / 2
    local dims, box = self.modelDims, self.modelPic
    if self.showOutline then
        PlaceDim(dims[1], box, -ax, t, ax, ay)
        PlaceDim(dims[2], box, -ax, -ay, ax, b)
        PlaceDim(dims[3], box, -ax, b, l, t)
        PlaceDim(dims[4], box, r, b, ax, t)
    else
        for _, dim in ipairs(dims) do dim:Hide() end
    end
end
