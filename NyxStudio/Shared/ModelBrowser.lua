-- NyxStudio/Shared/ModelBrowser.lua
-- Last updated: December 4, 2026 1:31am Pacific
--
-- Model viewing: AV.ModelView, a live 3D preview of a typed Spell Visual
-- Kit ID, or of a game model file picked from a list. A model file is
-- shown read-only and only when it is a vetted model (see
-- AV.IsVettedModelFileID in ModelAssets.lua). In the preview, a drag
-- spins the model, a right-drag slides the view, and the mouse wheel
-- zooms (forward makes the model bigger). A view saves the shown model as
-- a favorite with its own name, category and view. AV.ModelBrowser is the
-- "Select Model" pop-up built on it, which the tools' Browse buttons open;
-- the Model Viewer tab builds its own controls around another AV.ModelView.

local ADDON_NAME, NS = ...
NS.AV = NS.AV or {}
local AV = NS.AV
local UI = NS.UI

-- View limits: the camera distance, the smallest and largest zoom (the
-- model's size), the size change per wheel notch, the steepest up or down
-- tilt, the turn per pixel of drag, the field of view, and the farthest
-- slide (as a share of the distance).
local DEFAULT_DIST = 3
local MIN_ZOOM, MAX_ZOOM = 0.1, 10
local ZOOM_STEP = 1.15
local MAX_PITCH = math.rad(80)
local ROTATE_SENSITIVITY = 0.012 -- radians per pixel of drag
local VIEW_FOV = 60
local MAX_PAN = 3

-- The model type that can be typed by hand. FILEID is never
-- one of the buttons: setting a model by a file ID that is not a model
-- crashes the game client, and addon code cannot catch that crash. FILEID
-- is selected only by picking a vetted model from a list, or by Show()
-- with a vetted file ID.
AV.ModelTypedKindChoices = {
    { value = "SPELLVISUAL", text = "Spell Visual" },
}

-- The hint shown with every model preview.
AV.ModelPreviewHint = "Drag left or right to spin, up or down to tilt. Right-drag slides the view. Scroll to zoom. Lost it? Click Fit."

-- The tooltip of every "Invert controls" box.
AV.InvertControlsHint = "Flips which way dragging spins, tilts and slides the view, like inverted look in games."

-- Creates the "Invert controls" box for a model preview. It reads and
-- sets the account-wide choice (AV.ModelControlsInverted), so every box
-- shows the same state; Refresh() redraws it. Returns the box.
function AV.UI.InvertControlsCheck(parent)
    local box = UI.Check(parent, "Invert controls",
        function() return AV.ModelControlsInverted() end,
        function(on) AV.SetModelControlsInverted(on) end)
    UI.Tooltip(box, "Invert controls", AV.InvertControlsHint)
    box:Refresh()
    return box
end

-- Returns a cursor movement as a preview should apply it: reversed when
-- the controls are inverted.
function AV.ModelDragDelta(dx, dy)
    if AV.ModelControlsInverted() then return -dx, -dy end
    return dx, dy
end

-- Notes shown for a Spell Visual and for a model file.
AV.SpellVisualNote = "A Spell Visual number is not the spell's own ID. A spell ID from a tooltip or a website usually shows nothing here, and the game offers no way to convert one to the other."
AV.ModelFileNote = "This model comes from the game's model list, so its number cannot be typed. Pick another model from the list, or click Spell Visual to type a number."

--------------------------------------------------------------------------
-- Model view
-- The state and behavior of one model preview. A view's controls are
-- built by its owner (the pop-up below, or the Model Viewer tab) and stored on
-- the view under these names, each optional: idBox, nameBox, statusText,
-- goBtn, spellVisualNote, fileIdNote and kindCycler (from AV.UI.Choice).
-- view.onChange, when set, runs after the shown model changes.
--------------------------------------------------------------------------

local ModelView = {}
ModelView.__index = ModelView
AV.ModelView = ModelView

-- Returns a new view with the default angle, distance and slide, and no
-- preview. viewPanX and viewPanY are how far the camera has slid right
-- and up, as a share of its distance.
function AV.NewModelView()
    return setmetatable({
        viewYaw = 0, viewPitch = 0, viewDist = DEFAULT_DIST, viewScale = 1,
        viewPanX = 0, viewPanY = 0,
        lastCursorX = 0, lastCursorY = 0,
        kind = "SPELLVISUAL",
        -- The vetted model file ID being shown while the type is FILEID,
        -- or nil for any other type. The ID box never sets it.
        lockedFileId = nil,
    }, ModelView)
end

-- Converts any input to a whole-number ID of at least 1.
function ModelView:ClampID(id)
    id = math.floor(tonumber(id) or 1)
    if id < 1 then id = 1 end
    return id
end

-- Returns the model type: "SPELLVISUAL" or "FILEID".
function ModelView:GetCurrentKind()
    if self.kindCycler then return self.kindCycler:GetValue() or "SPELLVISUAL" end
    return self.kind or "SPELLVISUAL"
end

-- Returns the current ID: the locked file ID while the type is FILEID,
-- otherwise the number in the ID box as a valid ID.
function ModelView:GetCurrentID()
    if self:GetCurrentKind() == "FILEID" and self.lockedFileId then
        return self.lockedFileId
    end
    return self:ClampID(self.idBox and self.idBox:GetText() or self.id)
end

-- Sets the type shown by the choice buttons.
function ModelView:SetKindValue(kind)
    self.kind = kind
    if self.kindCycler then self.kindCycler:SetValue(kind) end
end

-- Sets the ID box text (or the stored ID when there is no box).
function ModelView:SetIDText(id)
    self.id = id
    if self.idBox then self.idBox:SetText(tostring(id)) end
end

-- Turns a control on or off.
local function SetEnabled(ctrl, on)
    if ctrl and ctrl.SetEnabled then ctrl:SetEnabled(on) end
end

-- Shows the note that matches the type, and locks the ID box and the Go
-- button while the type is FILEID.
function ModelView:UpdateKindState()
    local kind = self:GetCurrentKind()
    local isFileId = kind == "FILEID"
    if self.spellVisualNote then self.spellVisualNote:SetShown(kind == "SPELLVISUAL") end
    if self.fileIdNote then self.fileIdNote:SetShown(isFileId) end
    if self.idBox then AV.UI.SetEditBoxReadOnly(self.idBox, isFileId) end
    SetEnabled(self.goBtn, not isFileId)
end

-- Selects FILEID with the vetted file ID fileId (a number, or a number
-- written as text). Returns false, and changes nothing, when fileId is
-- not vetted.
function ModelView:SetLockedFileId(fileId)
    fileId = tonumber(fileId)
    if not AV.IsVettedModelFileID(fileId) then return false end
    self.lockedFileId = fileId
    self:SetKindValue("FILEID")
    self:SetIDText(fileId)
    self:UpdateKindState()
    return true
end

-- Selects SPELLVISUAL with the ID id, which can then be typed by hand.
-- kind is accepted for the callers' convenience; the typed type is always
-- SPELLVISUAL.
function ModelView:SetTypedKind(kind, id)
    self.lockedFileId = nil
    self:SetKindValue("SPELLVISUAL")
    self:SetIDText(self:ClampID(id or 1))
    self:UpdateKindState()
end

-- Runs when the user clicks Spell Visual: leaves the FILEID state,
-- unlocks the ID row and shows the model for the typed ID.
function ModelView:OnKindClicked(kind)
    self.kind = kind
    if self.lockedFileId then
        self.lockedFileId = nil
        self:SetIDText(1)
    end
    self:UpdateKindState()
    self:RebuildActor()
end

--------------------------------------------------------------------------
-- Preview
-- A drag spins the model itself (the actor's yaw and pitch). A right-drag,
-- or a drag with Shift held, slides the camera sideways and up or down
-- without turning it, so an effect that sits off center can be brought
-- into view. The wheel makes the model bigger (forward) or smaller.
--------------------------------------------------------------------------

-- Builds the preview into parent: a dark framed box holding a ModelScene.
-- The box takes the mouse; the scene does not, so the drag and the wheel
-- work wherever the pointer is over the box, with no click first. The
-- caller places and sizes view.previewFrame. Returns it.
function ModelView:BuildPreview(parent)
    local previewFrame = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    UI.Flat(previewFrame, { 0.03, 0.03, 0.04, 1 }, UI.PANEL_BORDER)
    self.previewFrame = previewFrame

    local modelScene = CreateFrame("ModelScene", nil, previewFrame)
    modelScene:SetPoint("TOPLEFT", previewFrame, "TOPLEFT", 1, -1)
    modelScene:SetPoint("BOTTOMRIGHT", previewFrame, "BOTTOMRIGHT", -1, 1)
    pcall(modelScene.EnableMouse, modelScene, false)
    pcall(modelScene.EnableMouseWheel, modelScene, false)
    self.modelScene = modelScene

    -- On every frame of a drag, the cursor movement since the previous
    -- frame spins or slides the view, reversed when the controls are
    -- inverted. GetCursorPosition ignores UI scale, which suits movement
    -- deltas. The wheel zooms by 15 percent of the model's size per notch
    -- (see ZoomBy).
    -- AV.UI.AttachPreviewFeedback lights the border, names what a drag
    -- or the wheel is doing and changes the pointer during a drag.
    local view = self
    previewFrame:EnableMouse(true)
    previewFrame:EnableMouseWheel(true)
    self.feedback = AV.UI.AttachPreviewFeedback(previewFrame)
    previewFrame:RegisterForDrag("LeftButton", "RightButton")
    previewFrame:SetScript("OnDragStart", function(f, button)
        local slide = button == "RightButton" or (IsShiftKeyDown and IsShiftKeyDown()) or false
        view.feedback:DragStarted(slide and "Sliding the view" or "Spinning and tilting")
        view.lastCursorX, view.lastCursorY = GetCursorPosition()
        f:SetScript("OnUpdate", function()
            local x, y = GetCursorPosition()
            local dx, dy = AV.ModelDragDelta(x - view.lastCursorX, y - view.lastCursorY)
            view.lastCursorX, view.lastCursorY = x, y
            if slide then
                view:PanBy(dx, dy)
            else
                view:SpinBy(dx, dy)
            end
        end)
    end)
    previewFrame:SetScript("OnDragStop", function(f)
        f:SetScript("OnUpdate", nil)
        view.feedback:DragStopped()
    end)
    previewFrame:SetScript("OnMouseWheel", function(_, delta)
        view:ZoomBy(delta)
        view.feedback:Flash(string.format("Size %.2fx", view.viewScale))
    end)
    return previewFrame
end

-- Spins the model by a cursor movement of dx, dy screen pixels: sideways
-- movement turns it; up and down movement tilts it toward or away from
-- you, by moving the camera round it (a model's own pitch turns on the
-- model's axis, which after a spin no longer faces the screen).
function ModelView:SpinBy(dx, dy)
    self.viewYaw = self.viewYaw - dx * ROTATE_SENSITIVITY
    self.viewPitch = math.max(-MAX_PITCH, math.min(MAX_PITCH, self.viewPitch + dy * ROTATE_SENSITIVITY))
    self:UpdateOrientation()
    self:UpdateCamera()
end

-- Slides the view by a cursor movement of dx, dy screen pixels. The
-- picture follows the cursor: the camera moves the other way, by the
-- amount that keeps a point at the model's depth under the cursor.
function ModelView:PanBy(dx, dy)
    local h = 0
    if self.previewFrame then
        h = (self.previewFrame:GetHeight() or 0) * (self.previewFrame:GetEffectiveScale() or 1)
    end
    if h <= 0 then h = 300 end
    local perPixel = 2 * math.tan(math.rad(VIEW_FOV) / 2) / h
    local function clamp(v) return math.max(-MAX_PAN, math.min(MAX_PAN, v)) end
    self.viewPanX = clamp(self.viewPanX - dx * perPixel)
    self.viewPanY = clamp(self.viewPanY - dy * perPixel)
    self:UpdateCamera()
end

-- Zooms by the mouse wheel: delta above 0 (wheel forward, or up) makes
-- the model 15 percent bigger per notch, below 0 smaller. Zoom scales the
-- model rather than moving the camera, so forward always means bigger
-- whichever way the scene's camera faces.
function ModelView:ZoomBy(delta)
    self.viewScale = math.max(MIN_ZOOM, math.min(MAX_ZOOM, self.viewScale * ZOOM_STEP ^ (delta or 0)))
    self:UpdateOrientation()
end

-- Applies the current yaw, pitch and zoom (size) to the previewed actor.
function ModelView:UpdateOrientation()
    if self.currentActor then
        pcall(self.currentActor.SetYaw, self.currentActor, self.viewYaw)
        -- The tilt is the camera's (UpdateCamera).
        pcall(self.currentActor.SetPitch, self.currentActor, 0)
        pcall(self.currentActor.SetScale, self.currentActor, self.viewScale)
    end
end

-- Applies the current distance and slide to the scene camera.
function ModelView:UpdateCamera()
    local scene = self.modelScene
    if not scene then return end
    AV.ApplySceneCamera(scene, {
        cameraDistance = self.viewDist, fov = VIEW_FOV,
        panX = self.viewPanX, panY = self.viewPanY,
        -- Dragging up tilts the model's front up: the camera goes below.
        orbitPitch = -self.viewPitch,
    })
end

-- Returns the current view as a table: { yaw, pitch, scale, dist, panX,
-- panY } (spin and tilt in radians, size, camera distance and slide).
-- A favorite keeps it, so the model opens again as it was saved.
function ModelView:GetViewState()
    return {
        yaw = self.viewYaw, pitch = self.viewPitch, scale = self.viewScale,
        dist = self.viewDist, panX = self.viewPanX, panY = self.viewPanY,
    }
end

-- Sets the view from a table made by GetViewState. Missing or unusable
-- values take the starting view's, and every value is kept in its limits.
function ModelView:SetViewState(v)
    v = type(v) == "table" and v or {}
    local function num(x, default)
        x = tonumber(x)
        if not x or x ~= x or x == math.huge or x == -math.huge then return default end
        return x
    end
    local function clamp(x, lo, hi) return math.max(lo, math.min(hi, x)) end
    self.viewYaw = num(v.yaw, 0)
    self.viewPitch = clamp(num(v.pitch, 0), -MAX_PITCH, MAX_PITCH)
    self.viewScale = clamp(num(v.scale, 1), MIN_ZOOM, MAX_ZOOM)
    self.viewDist = math.max(0.1, num(v.dist, DEFAULT_DIST))
    self.viewPanX = clamp(num(v.panX, 0), -MAX_PAN, MAX_PAN)
    self.viewPanY = clamp(num(v.panY, 0), -MAX_PAN, MAX_PAN)
    self:UpdateOrientation()
    self:UpdateCamera()
end

-- Returns the view to its starting spin, tilt, zoom and slide.
function ModelView:ResetView()
    self.viewYaw, self.viewPitch, self.viewDist, self.viewScale = 0, 0, DEFAULT_DIST, 1
    self.viewPanX, self.viewPanY = 0, 0
    self:UpdateOrientation()
    self:UpdateCamera()
end

-- Frames the shown model (the Fit button): no spin or tilt, and the size
-- and slide that show the model's whole box centered (AV.FitFromBounds).
-- When the game reports no box for it, the plain starting view is used.
-- Returns true when the model's box was used.
function ModelView:FitView()
    self:ResetView()
    local actor = self.currentActor
    if not actor then return false end
    local x1, y1, z1, x2, y2, z2 = AV.GetActorBounds(actor)
    if not x1 then return false end
    local scale, panX, panY = AV.FitFromBounds(x1, y1, z1, x2, y2, z2, self.viewDist, VIEW_FOV)
    self.viewScale = math.max(MIN_ZOOM, math.min(MAX_ZOOM, scale))
    local function clamp(v) return math.max(-MAX_PAN, math.min(MAX_PAN, v)) end
    local used = self.viewScale / scale
    self.viewPanX, self.viewPanY = clamp(panX * used), clamp(panY * used)
    self:UpdateOrientation()
    self:UpdateCamera()
    return true
end

-- Returns the text that names the shown model, such as "Spell Visual
-- 171384".
function ModelView:DescribeCurrent()
    local kind = self:GetCurrentKind()
    return string.format("%s %d", AV.ModelAssetKindLabels[kind] or kind, self:GetCurrentID())
end

-- Shows the current ID and type in the preview, then updates the status
-- line and the suggested name (the built-in model's name, or the type
-- and number) at once. The model itself is put on the
-- scene's one actor (AV.LoadModelDebounced) once the choice has been still
-- for AV.MODEL_LOAD_DELAY seconds, so clicking quickly through models
-- loads only the last one. A new model is framed by Fit, unless a view
-- waits in self.pendingView (a favorite's own view), which is used
-- instead. Called when the ID or type changes and by Replay. Dragging and
-- zooming do not call it, because a reload restarts a spell visual's
-- animation.
function ModelView:RebuildActor()
    local kind = self:GetCurrentKind()
    local id = self:GetCurrentID()
    local view = self
    local savedView = self.pendingView
    self.pendingView = nil
    if savedView then self:SetViewState(savedView) end
    if self.modelScene then
        AV.LoadModelDebounced(self.modelScene, kind, id, {
            loop = true,
            onLoaded = function(actor, ok)
                view.currentActor = actor
                view.loadSerial = (view.loadSerial or 0) + 1
                local serial = view.loadSerial
                if ok then
                    pcall(actor.SetScale, actor, view.viewScale)
                    pcall(actor.SetYaw, actor, view.viewYaw)
                    pcall(actor.SetPitch, actor, view.viewPitch)
                    if actor.SetAnimation then pcall(actor.SetAnimation, actor, 0) end
                    -- A new model is framed as soon as the game reports its
                    -- box (see AV.WhenActorBoundsReady), unless it opens
                    -- with a favorite's own view.
                    if not savedView then
                        AV.WhenActorBoundsReady(actor,
                            function() return view.loadSerial == serial and view.currentActor == actor end,
                            function() view:FitView() end,
                            function() view:ResetView() end)
                    end
                end
                view:UpdateCamera()
            end,
        })
    end
    self:UpdateCamera()
    local text = self:DescribeCurrent()
    if self.statusText then self.statusText:SetText(text) end
    -- The suggested name is the built-in model's own name, when it is one.
    local builtIn = AV.FindBuiltInModel and AV.FindBuiltInModel(kind, id)
    if self.nameBox then self.nameBox:SetText(builtIn and builtIn.name or text) end
    if self.devRow then self.devRow:Refresh() end
    if self.onChange then self.onChange(self) end
end

-- Empties the preview and cancels any waiting load. The scene keeps its
-- actor for the next model (see AV.ClearSceneModel).
function ModelView:ClearActor()
    if self.modelScene then AV.ClearSceneModel(self.modelScene) end
    self.currentActor = nil
end

--------------------------------------------------------------------------
-- Typing and saving
--------------------------------------------------------------------------

-- Tidies the typed ID and rebuilds the preview (Go, or Enter in the ID
-- box). Does nothing while the type is FILEID.
function ModelView:GoToID()
    if self:GetCurrentKind() == "FILEID" then return end
    self:SetIDText(self:GetCurrentID())
    self:RebuildActor()
end

-- Saves the shown model as a favorite named name in category, with the
-- current view (see AV.SaveModelFavorite). When the model is already a
-- favorite, the player is asked first (AV.UI.FavoriteOverwrite):
-- Overwrite replaces the newest favorite of it, Save new version adds
-- another, Cancel saves nothing. onDone(record), when given, runs once it
-- is saved.
function ModelView:SaveFavorite(name, category, onDone)
    local fields = {
        name = name, kind = self:GetCurrentKind(), id = self:GetCurrentID(),
        category = category, view = self:GetViewState(),
    }
    local function finish(record)
        NS.Print("saved \"" .. tostring(name) .. "\" to your favorites.")
        if onDone then onDone(record) end
    end
    local existing = AV.FindModelFavorites(fields.kind, fields.id)
    if #existing == 0 then
        finish(AV.SaveModelFavorite(fields))
        return
    end
    AV.UI.FavoriteOverwrite:Ask(existing,
        function(record) finish(AV.SaveModelFavorite(fields, record)) end,
        function() finish(AV.SaveModelFavorite(fields)) end)
end

-- Shows a list entry: its type and ID, then rebuilds the preview. A
-- FILEID entry is shown as that exact model in the read-only FILEID
-- state. A FILEID entry whose file ID is not vetted (such as a favorite
-- added from a WeakAuras export) is not shown: a chat message says so
-- and the view stays as it was. An entry of any kind other than
-- SPELLVISUAL and FILEID (such as NONE) is ignored. viewState, when
-- given (a favorite's view, see GetViewState), is the view the model
-- opens with in place of Fit. Returns true when the entry is shown.
function ModelView:ApplyCatalogueEntry(kind, id, viewState)
    if not AV.IsModelKindShown(kind) then return false end
    if kind == "FILEID" then
        if not self:SetLockedFileId(id) then
            NS.Print("model " .. tostring(id) .. " is not in the game's model list, so it cannot be shown.")
            return false
        end
    else
        self:SetTypedKind(kind, id)
    end
    self.pendingView = viewState
    self:RebuildActor()
    return true
end

--------------------------------------------------------------------------
-- "Select Model" pop-up
-- Built once, on the first Show(). The controls keep a constant height at
-- the bottom of the window; the preview fills the space above them, so
-- resizing or maximizing the window resizes the preview.
--------------------------------------------------------------------------

local ModelBrowser = AV.NewModelView()
AV.ModelBrowser = ModelBrowser

local WINDOW_WIDTH = 460          -- starting and narrowest window width
local PREVIEW_TOP = 40            -- gap from the window top to the preview
local PREVIEW_HEIGHT = 260        -- starting preview height
local MIN_PREVIEW_HEIGHT = 160    -- smallest preview height when resizing
local CONTROLS_HEIGHT = 314       -- height of the controls block
local MIN_HEIGHT = PREVIEW_TOP + MIN_PREVIEW_HEIGHT + 8 + CONTROLS_HEIGHT
local SCREEN_MARGIN = 40          -- room left around a maximized window
-- Key of this window's size in AV.db.windowSize (see Library.lua).
local SIZE_KEY = "NyxStudioModelBrowser"

-- Returns the size of a maximized window: the screen less SCREEN_MARGIN
-- on every side, and less the Search / Browse panel's width while that
-- panel is open beside the window. Never smaller than the window's
-- smallest size.
function ModelBrowser:GetMaximizedSize()
    local screenW = (UIParent and UIParent.GetWidth and UIParent:GetWidth()) or (GetScreenWidth and GetScreenWidth()) or 1600
    local screenH = (UIParent and UIParent.GetHeight and UIParent:GetHeight()) or (GetScreenHeight and GetScreenHeight()) or 900
    local panelW = 0
    if self.cataloguePanel and self.cataloguePanel:IsOpen() then
        panelW = (self.cataloguePanel.targetWidth or 260) + 6
    end
    local w = math.max(WINDOW_WIDTH, screenW - 2 * SCREEN_MARGIN - panelW)
    local h = math.max(MIN_HEIGHT, screenH - 2 * SCREEN_MARGIN)
    return w, h
end

-- Sizes and places the window as maximized: its top left corner
-- SCREEN_MARGIN in from the screen's top left corner.
function ModelBrowser:ApplyMaximizedSize()
    local w, h = self:GetMaximizedSize()
    self.frame:ClearAllPoints()
    self.frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", SCREEN_MARGIN, -SCREEN_MARGIN)
    self.frame:SetSize(w, h)
end

-- Grows the window to nearly fill the screen, remembering its size and
-- place; called again, puts the window back as it was. The button reads
-- "Maximize" or "Restore" to match.
function ModelBrowser:ToggleMaximize()
    local frame = self.frame
    if not frame then return end
    if self.maximized then
        local r = self.restoreLayout
        self.maximized, self.restoreLayout = false, nil
        if r then
            frame:SetSize(r.width, r.height)
            if r.point then
                frame:ClearAllPoints()
                frame:SetPoint(r.point, r.relativeTo or UIParent, r.relativePoint or r.point, r.x or 0, r.y or 0)
            end
        end
    else
        local point, relativeTo, relativePoint, x, y = frame:GetPoint(1)
        self.restoreLayout = {
            width = frame:GetWidth(), height = frame:GetHeight(),
            point = point, relativeTo = relativeTo, relativePoint = relativePoint, x = x, y = y,
        }
        self.maximized = true
        self:ApplyMaximizedSize()
    end
    self.maximizeBtn:SetText(self.maximized and "Restore" or "Maximize")
end

-- Builds the window: title with Maximize, preview, the controls beneath
-- it and a resize grip.
function ModelBrowser:Build()
    local minHeight = MIN_HEIGHT
    local frame = AV.UI.FlatWindow("NyxStudioModelBrowser", WINDOW_WIDTH,
        PREVIEW_TOP + PREVIEW_HEIGHT + 8 + CONTROLS_HEIGHT, "Select Model", {
            rightInset = 160,
            onClose = function() ModelBrowser:Hide() end,
            resizable = true, minW = WINDOW_WIDTH, minH = minHeight,
            onResized = function(w, h)
                -- Dragging the corner ends the maximized state.
                if ModelBrowser.maximized then
                    ModelBrowser.maximized, ModelBrowser.restoreLayout = false, nil
                    ModelBrowser.maximizeBtn:SetText("Maximize")
                end
                if AV.db then
                    AV.db.windowSize = AV.db.windowSize or {}
                    AV.db.windowSize[SIZE_KEY] = { width = w, height = h }
                end
            end,
        })
    -- Restores the size the window was last dragged to, never smaller
    -- than the minimum.
    local saved = AV.db and AV.db.windowSize and AV.db.windowSize[SIZE_KEY]
    if saved and saved.width and saved.height then
        frame:SetSize(math.max(WINDOW_WIDTH, saved.width), math.max(minHeight, saved.height))
    end
    self.frame = frame
    self.resizeGrip = frame.resizeGrip

    local maximize = UI.Button(frame, 76, 20, "Maximize")
    maximize:SetPoint("RIGHT", frame.closeButton, "LEFT", -6, 0)
    maximize:SetFrameLevel(frame.titleBar:GetFrameLevel() + 1)
    maximize:SetScript("OnClick", function() ModelBrowser:ToggleMaximize() end)
    self.maximizeBtn = maximize

    -- Controls block, pinned to the bottom of the window.
    local c = CreateFrame("Frame", nil, frame)
    c:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 12, 10)
    c:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -12, 10)
    c:SetHeight(CONTROLS_HEIGHT)
    self.controls = c

    local preview = self:BuildPreview(frame)
    preview:SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -PREVIEW_TOP)
    preview:SetPoint("BOTTOMRIGHT", c, "TOPRIGHT", 0, 8)

    -- Everything below the hint sits Y lower than its row's base offset,
    -- leaving the hint room for two lines.
    local W = WINDOW_WIDTH - 24
    local Y = -14
    self.hintText = UI.At(UI.Text(c, AV.ModelPreviewHint, nil, UI.MUTED, W), c, 0, 0)
    self.statusText = UI.At(UI.Text(c, "", nil, nil, W), c, 0, -18 + Y)

    -- Type and Fit.
    local kindLabel = UI.At(UI.Text(c, "Type", nil, UI.LABEL), c, 0, -44 + Y)
    self.kindCycler = AV.UI.Choice(c, AV.ModelTypedKindChoices, 100, "SPELLVISUAL")
    self.kindCycler.frame:SetPoint("LEFT", kindLabel, "LEFT", 60, 0)
    self.kindCycler.onChange = function(v) ModelBrowser:OnKindClicked(v) end
    self.invertCheck = AV.UI.InvertControlsCheck(c)
    self.invertCheck:SetPoint("LEFT", kindLabel, "LEFT", 176, 0)
    self.fitBtn = UI.Button(c, 100, 20, "Fit")
    self.fitBtn:SetPoint("TOPRIGHT", c, "TOPRIGHT", 0, -40 + Y)
    self.fitBtn:SetScript("OnClick", function() ModelBrowser:FitView() end)

    -- Search / Browse and Replay.
    self.catalogueToggleBtn = UI.At(UI.Button(c, 150, 22, "Search / Browse"), c, 0, -70 + Y)
    self.catalogueToggleBtn:SetScript("OnClick", function()
        ModelBrowser:EnsurePanel()
        ModelBrowser.cataloguePanel:Toggle()
        if ModelBrowser.maximized then ModelBrowser:ApplyMaximizedSize() end
    end)
    local replay = UI.Button(c, 100, 22, "Replay")
    replay:SetPoint("TOPRIGHT", c, "TOPRIGHT", 0, -70 + Y)
    replay:SetScript("OnClick", function() ModelBrowser:RebuildActor() end)

    -- The Spell Visual note and the model file note share one spot.
    self.spellVisualNote = UI.At(UI.Text(c, AV.SpellVisualNote, nil, UI.GOLD, W), c, 0, -102 + Y)
    self.fileIdNote = UI.At(UI.Text(c, AV.ModelFileNote, nil, UI.GOLD, W), c, 0, -102 + Y)
    self.fileIdNote:Hide()

    -- ID row: type a Spell Visual ID and press Go or Enter. The row is
    -- locked while the type is FILEID.
    local idLabel = UI.At(UI.Text(c, "ID", nil, UI.LABEL), c, 0, -152 + Y)
    self.idBox = AV.UI.Field(c, 90, function() ModelBrowser:GoToID() end)
    self.idBox:SetPoint("LEFT", idLabel, "LEFT", 60, 0)
    self.goBtn = UI.Button(c, 44, 20, "Go")
    self.goBtn:SetPoint("LEFT", self.idBox, "RIGHT", 6, 0)
    self.goBtn:SetScript("OnClick", function() ModelBrowser:GoToID() end)

    UI.At(UI.Text(c, "Not every number is used. A blank preview is normal; try another number or Search / Browse.", nil, UI.MUTED, W), c, 0, -182 + Y)

    -- Name, category and Save to favorites. A name must be typed; the
    -- prompt shows in place of the hint for a few seconds.
    self.saveRow = UI.At(AV.UI.FavoriteSaveRow(c, {
        nameW = 160, categoryW = 120, saveW = 140,
        onSave = function(name, category) ModelBrowser:SaveFavorite(name, category) end,
        onNeedName = function(text) ModelBrowser:FlashHint(text) end,
    }), c, 0, -218 + Y)
    self.nameBox = self.saveRow.nameBox

    -- Done passes the current type and ID to the caller's onUse and
    -- closes the window. In the FILEID state the ID is the locked, vetted
    -- file ID, never the ID box text. Show() hides it when there is no
    -- onUse.
    self.useBtn = UI.At(UI.Button(c, 200, 24, "Done"), c, 0, -256 + Y)
    self.useBtn:SetScript("OnClick", function()
        if ModelBrowser.currentCallback then
            ModelBrowser.currentCallback(ModelBrowser:GetCurrentKind(), ModelBrowser:GetCurrentID())
        end
        ModelBrowser:Hide()
    end)

    -- Developer row (developer mode only) for a built-in model: tag it
    -- for removal or rename it. The controls block grows to hold it, and
    -- the preview gives up the room.
    self.devRow = UI.At(AV.UI.DevModelRow(c, function()
        return AV.FindBuiltInModel(ModelBrowser:GetCurrentKind(), ModelBrowser:GetCurrentID())
    end), c, 0, -300)
    self.devRow.onShownChanged = function(shown)
        c:SetHeight(CONTROLS_HEIGHT + (shown and (AV.UI.DEV_ROW_HEIGHT - 8) or 0))
    end
end

-- Shows text in gold in place of the hint over the controls for a few
-- seconds.
function ModelBrowser:FlashHint(text)
    AV.UI.FlashText(self.hintText, text)
end

-- Builds the Search / Browse panel the first time it is needed: the
-- shared model search, which starts on Nyx's Picks.
function ModelBrowser:EnsurePanel()
    if self.cataloguePanel then return self.cataloguePanel end
    self.cataloguePanel = AV.BuildCataloguePanel(self.frame, {
        list = AV.ModelPresets,
        valueField = "id",
        title = "Models",
        height = self.frame:GetHeight(),
        onUse = function(kind, id) ModelBrowser:ApplyCatalogueEntry(kind, id) end,
    })
    return self.cataloguePanel
end

-- Opens the window. opts:
--   kind   "SPELLVISUAL" or "FILEID" (default "SPELLVISUAL")
--   id     the ID to start on (default 1)
--   onUse  function(kind, id), optional. When given, the Done button is
--          shown and calls it. Without it the window is a viewer that can
--          still save favorites.
-- With kind "FILEID" and a vetted file ID, the window opens on that model
-- in the read-only FILEID state. A "FILEID" kind with any other ID, or any
-- other kind, opens on SPELLVISUAL with ID 1 instead.
function ModelBrowser:Show(opts)
    opts = opts or {}
    if not self.frame then self:Build() end

    self.currentCallback = opts.onUse
    self.useBtn:SetShown(self.currentCallback ~= nil)
    self.invertCheck:Refresh()
    self.saveRow:RefreshCategories()

    if opts.kind == "FILEID" then
        if not self:SetLockedFileId(opts.id) then
            self:SetTypedKind("SPELLVISUAL", 1)
        end
    elseif opts.kind == nil or opts.kind == "SPELLVISUAL" then
        self:SetTypedKind("SPELLVISUAL", opts.id)
    else
        self:SetTypedKind("SPELLVISUAL", 1)
    end
    self:ResetView()
    self:RebuildActor()

    -- The Search / Browse panel opens with the window the first time, so
    -- the full model list is in view; after that it is left open or shut
    -- exactly as it was.
    self.frame:Show()
    if not self.cataloguePanel then self:EnsurePanel():Open() end
end

-- Hides the window, empties the preview (cancelling any waiting load)
-- and stops any drag in progress.
function ModelBrowser:Hide()
    if self.frame then self.frame:Hide() end
    self:ClearActor()
    if self.previewFrame then self.previewFrame:SetScript("OnUpdate", nil) end
end
