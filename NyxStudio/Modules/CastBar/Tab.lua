-- NyxStudio/Modules/CastBar/Tab.lua
-- Last updated: December 28, 2026 8:17pm Pacific
--
-- The Cast Bar tab (one page shape for every tool: UI revamp, December
-- 24, 2026): on the left the list of appearances (Default, then this
-- character's specs), on the right a live preview, one row of tabs
-- (Basics, Fill, Frame, Icon, Text, Effects, Casting, Instant, Visibility)
-- and Presets... at the foot. Pictures are art rows, picked in the gallery
-- window (Shared/ArtDesigner.lua). Every control edits a draft copy of the
-- saved settings with the edited appearance's look, and each change is
-- saved and shows on the bar a moment later (Tab:QueueLive): there is no
-- Save and no Undo.

local ADDON_NAME, NS = ...
local AV = NS.AV
local UI = NS.UI
local AC = NS:Module("castbar")

local Tab = {}
AC.Tab = Tab

local PAGE_W = NS.PAGE_WIDTH or 788
local PAGE_H = NS.PAGE_HEIGHT or 588
-- The list of appearances, and the editor beside it.
local LIST_W = 220
local EDIT_X = LIST_W + 12
local EDIT_W = PAGE_W - EDIT_X
local TOP_Y = -34
local PREVIEW_Y = -62
local SUBTABS_Y = -134
local CONTENT_Y = -162
local CONTENT_H = PAGE_H + CONTENT_Y - 32
-- The preview panel's height.
local PREVIEW_PANEL_H = 64

-- Where the left and right columns of a sub-tab start.
local LX, RX = 14, 400
local LEFT_W, RIGHT_W = 366, EDIT_W - RX - 14

-- How far along the preview bar's fill is drawn.
local PREVIEW_PCT = 0.62
-- The largest the preview bar is drawn; a bigger bar is scaled down.
local PREVIEW_MAX_W, PREVIEW_MAX_H = 380, 56
-- The height of one line of the preview's spell name or time.
local PREVIEW_TEXT_H = 11

--------------------------------------------------------------------------
-- Choice lists
--------------------------------------------------------------------------

local ORIENTATIONS = { { value = "HORIZONTAL", text = "Horizontal" }, { value = "VERTICAL", text = "Vertical" } }
local GROWTHS = { "FORWARD", "REVERSE", "CENTER" }

-- Returns the text for a growth direction, which depends on orientation.
function Tab.GrowthLabel(orientation, growth)
    if growth == "CENTER" then return "Center out" end
    if orientation == "VERTICAL" then
        return growth == "REVERSE" and "Top to bottom" or "Bottom to top"
    end
    return growth == "REVERSE" and "Right to left" or "Left to right"
end

-- Where the icon sits on the bar; the end labels depend on orientation.
local ICON_POSITIONS = { "MIDDLE", "START", "END" }
local ICON_SHAPES = { { value = "ROUND", text = "Round" }, { value = "SQUARE", text = "Square" } }
local SPARK_SIZES = { { value = "NORMAL", text = "Normal" }, { value = "THICK", text = "Thick" } }

-- Returns the text for an icon position.
function Tab.IconPositionLabel(orientation, position)
    if position == "START" then return orientation == "VERTICAL" and "Bottom end" or "Left end" end
    if position == "END" then return orientation == "VERTICAL" and "Top end" or "Right end" end
    return "Middle"
end

-- Where the lag zone sits and at which ends it shows; the end labels
-- depend on orientation.
local LAG_PLACEMENTS = { { value = "INSIDE", text = "Inside bar" }, { value = "OUTSIDE", text = "Outside bar" } }
local LAG_SIDES = { "AUTO", "LOW", "HIGH", "BOTH" }

-- Returns the text for a lag zone side.
function Tab.LagSideLabel(orientation, side)
    if side == "LOW" then return orientation == "VERTICAL" and "Bottom end" or "Left end" end
    if side == "HIGH" then return orientation == "VERTICAL" and "Top end" or "Right end" end
    if side == "BOTH" then return "Both ends" end
    return "Auto"
end

local INSTANT_NAME_LAYERS = {
    { value = "BAR", text = "Same as the cast bar" },
    { value = "HIGH", text = "Above the game's interface" },
    { value = "TOOLTIP", text = "Above everything" },
}

local INSTANT_NAME_SPOTS = {
    { value = "ABOVE", text = "Name above" },
    { value = "BELOW", text = "Name below" },
    { value = "LEFT", text = "Name left" },
    { value = "RIGHT", text = "Name right" },
    { value = "NONE", text = "No name" },
}

local SPARK_MODES = {
    { value = "ALWAYS", text = "Always" },
    { value = "NEVER", text = "Never" },
    { value = "FULL_ONLY", text = "Only when full" },
    { value = "EMPTY_ONLY", text = "Only when empty" },
    { value = "HIDE_EMPTY", text = "Hide when empty" },
}

local FILL_MODES = {
    { value = "NONE", text = "Static" },
    { value = "REVEAL", text = "Reveal" },
}
local FILL_MODE_TEXT = {
    NONE = "Static: the model stays as set up; it doesn't follow the cast.",
    REVEAL = "Reveal: more of the model shows as the cast fills.",
}

local ART_BLENDS = { { value = "BLEND", text = "Normal" }, { value = "ADD", text = "Add" }, { value = "MOD", text = "Multiply" } }

local SUB_TABS = { "Basics", "Fill", "Frame", "Layers", "Icon", "Text", "Effects", "Casting", "Instant", "Visibility" }
local SUB_TAB_WIDTHS = { 72, 52, 66, 70, 56, 56, 74, 76, 74, 84 }
-- Which tab each part is on.
Tab.SUB = { place = 1, fill = 2, colors = 2, frame = 3, layers = 4, icon = 5, text = 6, model = 7, casting = 8, instant = 9, showWhen = 10 }

local STAGE_CHOICES = { { value = 1, text = "Stage 1" }, { value = 2, text = "Stage 2" }, { value = 3, text = "Stage 3" }, { value = 4, text = "Stage 4" } }
local FILL_ART_MODES = { { value = "NONE", text = "Static" }, { value = "REVEAL", text = "Reveal" } }

--------------------------------------------------------------------------
-- Draft
-- Tab.draft is a copy of the saved settings. Controls read and write it;
-- Changed() marks it edited and redraws the tab. The art designer keeps
-- the backdrop art's settings while the art is turned off, so a new pick
-- or Adjust brings them back.
--------------------------------------------------------------------------

Tab.controls = {}

-- Returns the draft.
local function D() return Tab.draft end

-- Marks the draft edited and redraws everything that shows it.
local function Changed()
    Tab.dirty = true
    if Tab.draft then AV.FixBorderSettings(Tab.draft) end
    Tab:RefreshAll()
    -- Changes show on the bar at once (Tab:QueueLive).
    if Tab.QueueLive then Tab:QueueLive() end
end
Tab.Changed = Changed

-- Adds a control to the list refreshed from the draft. Returns it.
local function C(ctrl)
    table.insert(Tab.controls, ctrl)
    return ctrl
end

-- Returns the saved appearances (Appearances.lua).
local function Ap() return AC.Appearances end

-- Returns the look saved for the appearance being edited, or nil (a spec
-- that uses Default shows Default's look).
local function EditedLook()
    local key = Tab.editKey or "default"
    return Ap().GetLook(key) or Ap().GetLook("default")
end

-- Starts a new draft from the saved settings, with the look of the
-- appearance being edited (Tab.editKey).
function Tab:ResetDraft(keepUndo)
    if not AC.db then AC.InitDB() end
    self.editKey = self.editKey or Ap().ActiveKey()
    self.draft = UI.Copy(AC.db)
    -- The bar's settings already hold the active appearance's look.
    local look = self.editKey ~= Ap().ActiveKey() and EditedLook() or nil
    if look then
        AV.ApplyLook("castbar", self.draft, look)
        AC.FillDefaults(self.draft)
    end
    self.draft.model = self.draft.model or {}
    if self.artDesigner then self.artDesigner:Load() end
    if self.fillArtDesigner then self.fillArtDesigner:Load() end
    if self.stageArtDesigner then self.stageArtDesigner:Load() end
    self.dirty = false
        self.liveToken = (self.liveToken or 0) + 1
    self.liveKey = UI.Serialize and UI.Serialize(self.draft) or nil
    -- What Tab:Revert goes back to: the saved settings and the edited
    -- appearance's look as they are now. With keepUndo, an Undo point
    -- for the same appearance that has changes written since is kept,
    -- so closing and opening the window does not move it.
    local key = self.editKey or "default"
    if keepUndo and self.snapshot and self.snapshot.key == key and self.liveWritten then return end
    self.snapshot = { db = UI.Copy(AC.db), look = UI.Copy(Ap().GetLook(key)), key = key }
    self.liveWritten = false
end

-- Returns a getter and setter for a color setting { r, g, b, a } of t()
-- (the draft by default).
local function ColorAccess(key, t)
    t = t or D
    local function get()
        local c = t()[key] or { 1, 1, 1, 1 }
        return c[1] or 1, c[2] or 1, c[3] or 1, c[4] or 1, c.class
    end
    local function set(r, g, b, a, cls)
        t()[key] = NS.ClassColorTable(r, g, b, a, cls)
        Changed()
    end
    return get, set
end

-- Returns a getter and setter for a plain setting of t() (the draft by
-- default).
local function Access(key, t)
    t = t or D
    return function() return t()[key] end, function(v) t()[key] = v; Changed() end
end

-- Shortens text to at most n characters, ending in "...".
local function Shorten(text, n)
    text = tostring(text or "")
    if #text <= n then return text end
    return text:sub(1, n - 3) .. "..."
end

--------------------------------------------------------------------------
-- Save Changes and Revert
--------------------------------------------------------------------------

-- Writes the draft: its look to the appearance being edited (a spec that
-- used Default gets its own appearance), everything else (place, On) to
-- the saved settings; then the bar shows its active appearance. A model
-- loaded by its game file is checked against the game's model list;
-- Cancel puts the saved model back in the draft. A new model brings up
-- the model save note (AV.ShowModelSaveNote).
function Tab:Apply()
    local d, db = self.draft, AC.db
    if not d or not db then return end
    local savedLook
    local function commit()
        local modelChanged = AV.ModelChanged(d.model, savedLook.model)
        Ap().SetLook(self.editKey or "default", AV.SnapshotLook("castbar", d))
        local locked = db.locked
        UI.CopyInto(db, d)
        db.locked = locked
        self.dirty = false
        if (self.editKey or "default") == Ap().ActiveKey() then
            AC.Refresh()
        else
            -- The bar keeps showing its active appearance.
            Ap().ApplyActive()
        end
        -- Saved: Tab:Revert now goes back to here.
        self.liveToken = (self.liveToken or 0) + 1
        self.liveKey = UI.Serialize and UI.Serialize(d) or nil
        self.snapshot = { db = UI.Copy(db), look = UI.Copy(Ap().GetLook(self.editKey or "default")), key = self.editKey or "default" }
        self.liveWritten = false
        self:RefreshAll()
        -- The model is loaded again a few times, so one that did not show
        -- takes, the way clicking Save Changes a few times used to.
        if d.model and d.model.kind and d.model.kind ~= "NONE" and AV.ReloadModelAfterSave then
            AV.ReloadModelAfterSave(function()
                local cb = AC.CastBar
                if cb and cb.frame and cb.ApplyModel then cb.modelKey = nil; cb:ApplyModel() end
            end)
        end
        if modelChanged and d.model and d.model.kind ~= "NONE" then AV.ShowModelSaveNote() end
    end
    -- The bar's own settings hold the active appearance; another
    -- appearance's model is in its saved look.
    savedLook = ((self.editKey or "default") == Ap().ActiveKey()) and db or (EditedLook() or db)
    local m, saved = d.model or {}, savedLook.model or {}
    if m.kind == "FILEID" and not (saved.kind == "FILEID" and saved.id == m.id) then
        AV.ConfirmFileIDModel(tonumber(m.id), commit, function()
            m.kind, m.id = saved.kind or "NONE", saved.id or 0
            self:RefreshAll()
        end)
        return
    end
    commit()
end

-- Puts a preset's look (AV.LOOK_FIELDS.castbar) into the draft. Place,
-- attach target, lock and On are kept.
function Tab:LoadLook(look)
    if not self.draft then return end
    AV.ApplyLook("castbar", self.draft, look)
    AC.FillDefaults(self.draft)
    self.draft.model = self.draft.model or {}
    if self.artDesigner then self.artDesigner:Load() end
    if self.fillArtDesigner then self.fillArtDesigner:Load() end
    if self.stageArtDesigner then self.stageArtDesigner:Load() end
    Changed()
end

-- Puts the bar and the edited appearance back as they were when editing
-- started (or at the last Tab:Apply), keeping where the bar sits. No button
-- uses it since the UI revamp; the tests do.
function Tab:Revert()
    self.liveToken = (self.liveToken or 0) + 1
    local snap, db = self.snapshot, AC.db
    -- Only changes this editor wrote are undone.
    if snap and db and self.liveWritten then
        local keep = {}
        for _, k in ipairs(Tab.PLACE_FIELDS) do keep[k] = UI.Copy(db[k]) end
        UI.CopyInto(db, UI.Copy(snap.db))
        for _, k in ipairs(Tab.PLACE_FIELDS) do db[k] = keep[k] end
        if snap.look then Ap().SetLook(snap.key, UI.Copy(snap.look)) end
        if snap.key == Ap().ActiveKey() then AC.Refresh() else Ap().ApplyActive() end
    end
    self:ResetDraft()
    self:RefreshAll()
end

-- Where the bar sits; Tab:Revert leaves these as they are.
Tab.PLACE_FIELDS = { "point", "relativePoint", "x", "y", "anchorFrameName", "xFrac", "yFrac", "locked" }

--------------------------------------------------------------------------
-- Changes show at once
-- Each change writes the draft to the bar a moment later (several changes
-- in a row are written once): its look to the appearance being edited
-- and, for the appearance the bar shows, to the bar. Save does the same
-- and also loads a 3D model again a few times and makes it the point
-- Tab:Revert goes back to.
--------------------------------------------------------------------------

Tab.LIVE_DELAY = 0.15

-- Writes the draft to the bar after Tab.LIVE_DELAY.
function Tab:QueueLive()
    if not self.draft or self.livePending then return end
    self.livePending = true
    local token = self.liveToken
    local function run()
        Tab.livePending = false
        if Tab.liveToken ~= token then return end
        local ok, err = pcall(Tab.ApplyLive, Tab)
        if not ok and NS.Print then NS.Print("the cast bar change could not be shown: " .. tostring(err)) end
    end
    if C_Timer and C_Timer.After then C_Timer.After(Tab.LIVE_DELAY, run) else run() end
end

-- Writes the draft now when it changed. A model loaded by its game file
-- that is new to the appearance is checked first, as Save does.
function Tab:ApplyLive()
    local d, db = self.draft, AC.db
    if not d or not db then return end
    local key = UI.Serialize and UI.Serialize(d) or nil
    if key and key == self.liveKey then return end
    local editKey = self.editKey or "default"
    local savedLook = (editKey == Ap().ActiveKey()) and db or (EditedLook() or db)
    local m, saved = d.model or {}, savedLook.model or {}
    if m.kind == "FILEID" and not (saved.kind == "FILEID" and saved.id == m.id) then
        if self.askedFileId == tonumber(m.id) then return end
        self.askedFileId = tonumber(m.id)
        AV.ConfirmFileIDModel(tonumber(m.id), function()
            Tab.askedFileId = nil
            if Tab.draft == d then Tab:WriteLive() end
        end, function()
            Tab.askedFileId = nil
            if Tab.draft == d then
                m.kind, m.id = saved.kind or "NONE", saved.id or 0
                Tab:RefreshAll()
                Tab:WriteLive()
            end
        end)
        return
    end
    self:WriteLive()
end

-- Writes a copy of the draft: its look to the edited appearance, the rest
-- to the saved settings; the bar shows its active appearance.
function Tab:WriteLive()
    local d, db = self.draft, AC.db
    if not d or not db then return end
    local copy = UI.Copy(d)
    Ap().SetLook(self.editKey or "default", AV.SnapshotLook("castbar", copy))
    local locked = db.locked
    UI.CopyInto(db, copy)
    db.locked = locked
    if (self.editKey or "default") == Ap().ActiveKey() then AC.Refresh() else Ap().ApplyActive() end
    self.liveKey = UI.Serialize and UI.Serialize(d) or nil
    self.liveWritten = true
    -- Nothing is left unsaved: switching appearances needs no warning.
    self.dirty = false
end

--------------------------------------------------------------------------
-- Live preview
-- A small copy of the whole bar drawn from the draft, laid out by the
-- same math as the bar itself (AC.IconLayout) and stacked in the bar's
-- order: background, backdrop art (behind), fill (with the gradient), 3D
-- model, backdrop art (in front), then lag zones, spark, spell name and
-- time, and the spell icon with its ring in the middle or at one end.
-- Bar and icon are drawn to scale together, shrunk only when they would
-- not fit the panel, and centered in it. The model has its own scene and
-- actor here, loaded like the 3D Model Layer preview's.
--------------------------------------------------------------------------

-- Creates the preview panel at the top of the page.
function Tab:BuildPreview(page)
    local pv = UI.At(UI.Panel(page, EDIT_W, PREVIEW_PANEL_H), page, EDIT_X, PREVIEW_Y)
    UI.At(UI.Text(pv, "Live preview", nil, UI.MUTED), pv, 10, -8)

    -- group holds the icon and the bar so both can be centered together.
    local group = CreateFrame("Frame", nil, pv)
    group:SetPoint("CENTER", pv, "CENTER", 0, 0)

    local bar = CreateFrame("Frame", nil, group)
    local base = bar:GetFrameLevel() or 0

    local bg = bar:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(bar)

    -- The backdrop art; its frame goes behind the fill or in front of the
    -- model (Tab:DrawPreview).
    local artFrame = CreateFrame("Frame", nil, bar)
    artFrame:SetAllPoints(bar)
    artFrame:SetFrameLevel(base + 1)
    local artTex = artFrame:CreateTexture(nil, "ARTWORK")
    artTex:SetAllPoints(artFrame)
    artTex:Hide()

    local fillFrame = CreateFrame("Frame", nil, bar)
    fillFrame:SetAllPoints(bar)
    fillFrame:SetFrameLevel(base + 2)
    local fill = fillFrame:CreateTexture(nil, "ARTWORK")

    -- The fill texture over the model, in a container Reveal shrinks.
    local fillArtClip = CreateFrame("Frame", nil, bar)
    fillArtClip:SetAllPoints(bar)
    fillArtClip:SetFrameLevel(base + 5)
    pcall(fillArtClip.SetClipsChildren, fillArtClip, true)
    local fillArtFrame = CreateFrame("Frame", nil, fillArtClip)
    fillArtFrame:SetAllPoints(bar)
    fillArtFrame:SetFrameLevel(base + 5)
    local fillArtTex = fillArtFrame:CreateTexture(nil, "ARTWORK")
    fillArtTex:SetAllPoints(fillArtFrame)
    fillArtTex:Hide()

    -- The 3D model: a scene inside modelClip, which shows only the part
    -- over the bar's solid area (modelArea).
    local modelArea = CreateFrame("Frame", nil, bar)
    modelArea:SetPoint("CENTER", bar, "CENTER", 0, 0)
    modelArea:SetFrameLevel(base + 3)
    local modelClip = CreateFrame("Frame", nil, bar)
    modelClip:SetPoint("CENTER", modelArea, "CENTER", 0, 0)
    modelClip:SetFrameLevel(base + 3)
    pcall(modelClip.SetClipsChildren, modelClip, true)
    local scene = CreateFrame("ModelScene", nil, modelClip)
    scene:SetFrameLevel(base + 4)
    pcall(scene.EnableMouse, scene, false)
    pcall(scene.EnableMouseWheel, scene, false)
    scene:Hide()

    -- Lag zones and sparks, then the border, then the texts; the
    -- icon is above them all.
    local sparkHolder = CreateFrame("Frame", nil, bar)
    sparkHolder:SetAllPoints(bar)
    sparkHolder:SetFrameLevel(base + 6)
    local barFrame = AV.NewBarBorder(bar)
    barFrame.holder:SetFrameLevel(base + 7)
    local top = CreateFrame("Frame", nil, bar)
    top:SetAllPoints(bar)
    top:SetFrameLevel(base + 8)
    local lag1 = sparkHolder:CreateTexture(nil, "ARTWORK", nil, 1)
    local lag2 = sparkHolder:CreateTexture(nil, "ARTWORK", nil, 1)
    local spark = sparkHolder:CreateTexture(nil, "OVERLAY")
    pcall(spark.SetTexture, spark, AC.SPARK_TEXTURE)
    pcall(spark.SetBlendMode, spark, "ADD")
    local spark2 = sparkHolder:CreateTexture(nil, "OVERLAY")
    pcall(spark2.SetTexture, spark2, AC.SPARK_TEXTURE)
    pcall(spark2.SetBlendMode, spark2, "ADD")

    local name = top:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    name:SetText(AC.SampleName())
    AC.OutlineText(name)
    local time = top:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    time:SetText("0.7")
    AC.OutlineText(time)

    -- The note about ElvUI's own cast bar, shown while the ElvUI look is on.
    local elv = UI.At(UI.Text(pv, "The ElvUI appearance is on. Turn off ElvUI's own player cast bar in ElvUI's options so you don't see two.", nil, UI.GOLD, 150), pv, 10, -26)

    self.preview = {
        panel = pv, group = group, frame = bar, bg = bg, fill = fill, spark = spark, spark2 = spark2,
        name = name, time = time, elvNote = elv, lag1 = lag1, lag2 = lag2,
        artFrame = artFrame, artTex = artTex, fillFrame = fillFrame, top = top,
        modelArea = modelArea, modelClip = modelClip, modelScene = scene,
        fillArtClip = fillArtClip, fillArtTex = fillArtTex, barFrame = barFrame,
    }
    AC.BuildIconPieces(self.preview, group)
    self.preview.iconFrame:SetFrameLevel(base + 9)
end

-- Shows the draft's 3D model on the live preview's bar (w by h, drawn at
-- scale): the model is loaded on the preview's own scene, placed as on
-- the bar (AV.PlaceBarScene) and cut to the bar's solid area, or, with
-- the Reveal fill, to the filled part of it.
function Tab:DrawPreviewModel(w, h, scale)
    local p, d = self.preview, D()
    local m = d.model or {}
    local scene = p.modelScene
    if not AV.IsModelKindShown(m.kind) then
        if p.modelKey then AV.ClearSceneModel(scene) end
        p.modelKey, p.modelShown = nil, false
        scene:Hide()
        return
    end
    scene:Show()
    local key = tostring(m.kind) .. ":" .. tostring(m.id) .. ":" .. tostring(m.loop)
    if key ~= p.modelKey then
        p.modelKey, p.modelShown = key, false
        AV.LoadModelDebounced(scene, m.kind, m.id, {
            loop = m.loop,
            onLoaded = function(actor, ok)
                p.modelActor = actor or p.modelActor
                p.modelShown = ok and true or false
                if ok and Tab.draft then AV.ApplyActorTransform(actor, Tab.draft.model) end
            end,
        })
    elseif p.modelShown and p.modelActor then
        AV.ApplyActorTransform(p.modelActor, m)
    end
    AV.PlaceBarScene(scene, p.frame, w, h, m, scale)

    local inset = AC.BorderInset(d)
    local aw, ah = math.max(1, w - 2 * inset) * scale, math.max(1, h - 2 * inset) * scale
    p.modelArea:SetSize(aw, ah)
    if m.fillMode == "REVEAL" then
        AC.ApplyFillGeometry(p.modelClip, p.modelArea, d.orientation, d.growth, PREVIEW_PCT, aw, ah)
    else
        p.modelClip:ClearAllPoints()
        p.modelClip:SetPoint("CENTER", p.modelArea, "CENTER", 0, 0)
        p.modelClip:SetSize(aw, ah)
    end
end

-- Returns the box (left, right, bottom, top, from the bar's center) that
-- the bar, its icon and ring, and lag zones outside the bar cover on a w
-- by h bar.
local function PreviewExtent(d, w, h)
    local l, r, b, t = -w / 2, w / 2, -h / 2, h / 2
    local o = AV.BarBorderOutset(d)
    l, r, b, t = l - o, r + o, b - o, t + o
    local bk = type(d.backing) == "table" and d.backing.show and tonumber(d.backing.pad) or 0
    l, r, b, t = math.min(l, -w / 2 - bk), math.max(r, w / 2 + bk), math.min(b, -h / 2 - bk), math.max(t, h / 2 + bk)
    if d.showLag and d.lagPlacement == "OUTSIDE" then
        local len = AC.LagLength(d.orientation, d.growth, w, h, AC.SAMPLE_LAG)
        for _, e in ipairs(AC.LagEnds(d.orientation, d.growth, d.lagSide)) do
            if e == "LEFT" then l = l - len elseif e == "RIGHT" then r = r + len
            elseif e == "BOTTOM" then b = b - len else t = t + len end
        end
    end
    if d.showIcon then
        local L = AC.IconLayout(d, w, h)
        local x = (L.point == "LEFT" and -w / 2) or (L.point == "RIGHT" and w / 2) or 0
        local y = (L.point == "BOTTOM" and -h / 2) or (L.point == "TOP" and h / 2) or 0
        local half = L.iconSize / 2 + L.border
        l, r = math.min(l, x - half), math.max(r, x + half)
        b, t = math.min(b, y - half), math.max(t, y + half)
        if d.showRing then
            local rh = L.ringSize / 2
            l, r = math.min(l, x + L.ringX - rh), math.max(r, x + L.ringX + rh)
            b, t = math.min(b, y + L.ringY - rh), math.max(t, y + L.ringY + rh)
        end
    end
    return l, r, b, t
end

-- Redraws the preview from the draft.
function Tab:DrawPreview()
    local p, d = self.preview, D()
    if not p or not d then return end
    local w, h = math.max(1, d.width or 240), math.max(1, d.height or 26)
    local l, r, b, t = PreviewExtent(d, w, h)
    -- A vertical bar's texts sit above and below it at their own size, so
    -- room is kept for them.
    local textRoom = d.orientation == "VERTICAL" and 2 * (PREVIEW_TEXT_H + AC.TEXT_GAP) or 0
    local scale = math.min(1, PREVIEW_MAX_W / (r - l), (PREVIEW_MAX_H - textRoom) / (t - b))
    local bw, bh = w * scale, h * scale

    -- The group covers bar, icon and ring; the bar sits in it so the whole
    -- is centered in the panel.
    p.group:SetSize((r - l) * scale, (t - b) * scale)
    p.frame:ClearAllPoints()
    p.frame:SetSize(bw, bh)
    p.frame:SetPoint("CENTER", p.group, "CENTER", -(l + r) / 2 * scale, -(b + t) / 2 * scale)

    p.bg:SetColorTexture(AC.BackgroundColor(d))
    AC.PaintGradient(p.fill, AC.GradientDir(d), AC.FillColors(d, "NORMAL"))
    AC.ApplyFillGeometry(p.fill, p.frame, d.orientation, d.growth, PREVIEW_PCT, bw, bh)
    -- Fill texture (Static, or Reveal up to the sample progress) and the
    -- border.
    AV.ApplyArtLayer(p.fillArtTex, AV.ArtForBar(d.fillArt, AV.IsVerticalBar(d)))
    if d.fillArt and d.fillArtFill == "REVEAL" then
        AC.ApplyFillGeometry(p.fillArtClip, p.frame, d.orientation, d.growth, PREVIEW_PCT, bw, bh)
    else
        p.fillArtClip:ClearAllPoints()
        p.fillArtClip:SetAllPoints(p.frame)
    end
    p.barFrame:Apply(AV.ShownBorder(d), p.frame, (d.edgeSize or AV.BORDER_SIZE_DEFAULT) * scale, AV.BorderColor(d, AC.FrameRGB(d)))
    -- The painted slab behind the bar, scaled with the preview.
    if AV.ApplyBarBacking then
        -- It is trimmed to the preview: a backing with its own size can be
        -- far bigger than the bar.
        if not p.backingOwner then
            local clip = CreateFrame("Frame", nil, p.panel)
            clip:SetPoint("TOPLEFT", p.panel, "TOPLEFT", 1, -1)
            clip:SetPoint("BOTTOMRIGHT", p.panel, "BOTTOMRIGHT", -1, 1)
            pcall(clip.SetClipsChildren, clip, true)
            local host = CreateFrame("Frame", nil, clip)
            host:SetAllPoints(p.frame)
            local under = math.max(0, (p.frame:GetFrameLevel() or 1) - 1)
            clip:SetFrameLevel(under)
            host:SetFrameLevel(under)
            p.backingOwner = { frame = host }
        end
        p.backingOwner.frontAnchor = p.top
        p.backingOwner.config = { backing = AV.ScaledBarBacking(d.backing, scale) }
        AV.ApplyBarBacking(p.backingOwner)
    end
    -- Backdrop art and 3D model, stacked as on the bar.
    local base = p.frame:GetFrameLevel() or 0
    p.artFrame:SetFrameLevel(base + 1)
    AV.ApplyArtLayer(p.artTex, AV.ArtForBar(d.artLayer, AV.IsVerticalBar(d)))
    self:DrawPreviewModel(w, h, scale)
    -- The engine's spark placement, run on the preview's own pieces.
    AC.CastBar.PositionSpark({ config = d, frame = p.frame, spark = p.spark, spark2 = p.spark2 }, PREVIEW_PCT)
    -- The engine's lag zone, run on the preview's own pieces.
    AC.CastBar.ShowLag({ config = d, frame = p.frame, lag1 = p.lag1, lag2 = p.lag2 }, AC.SAMPLE_LAG)

    local L = AC.IconLayout(d, bw, bh, scale)
    AC.ApplyIconPieces(p, d, L, p.frame)
    AC.SetIconTexture(p, AC.SampleIcon())

    -- Spell name and time, placed as on the bar.
    AC.PlaceText(p.name, p.frame, L.name)
    AC.PlaceText(p.time, p.frame, L.time)
    p.name:SetShown(d.showSpellName and true or false)
    p.time:SetShown(d.showTime and true or false)

    p.elvNote:SetShown(NS.IsElvUILoaded() and NS:MatchElvUI())
end

--------------------------------------------------------------------------
-- Layout sub-tab
-- Size on the left: orientation, growth, width and height. Place on the
-- right: what the bar is attached to, the two points, nudges and the
-- missing-target warning.
--------------------------------------------------------------------------

-- Returns the frame the draft is attached to (or nil for the screen) and
-- whether a named frame is missing.
local function DraftTarget()
    local name = D().anchorFrameName
    if not name or name == "" then return nil, false end
    local f = AV.ResolveNamedFrame(name)
    return f, f == nil
end

-- Returns the friendly name of the draft's attach target.
local function TargetName()
    local name = D().anchorFrameName
    if not name or name == "" then return "Screen" end
    return AV.AnchorPickerPrettyName and AV.AnchorPickerPrettyName(name) or name
end

-- Sets the draft's offset in pixels and the matching fractions of the
-- attach target's size.
local function SetOffset(x, y)
    local d = D()
    d.x, d.y = x, y
    local target = AV.ResolveAnchorTarget(d)
    d.xFrac, d.yFrac = AV.DeriveFracOffset(x, y, target:GetWidth(), target:GetHeight(), d)
    Changed()
end

-- Clears the attach target and the offset; with center, also the points.
local function ResetPlace(name, center)
    local d = D()
    d.anchorFrameName = name
    if center then d.point, d.relativePoint = "CENTER", "CENTER" end
    d.x, d.y, d.xFrac, d.yFrac = 0, 0, 0, 0
    Changed()
end

--------------------------------------------------------------------------
-- Size & Position sub-tab
-- The shared Size & Position panels (Shared/Panels.lua): the size, with
-- the orientation and the way the bar fills, on the left; where it sits
-- on the right.
--------------------------------------------------------------------------

function Tab:BuildPlace(f)
    local function changed() Changed() end
    self.sizePanel = AV.BuildSizePosition(f, LX, -12, {
        getCfg = D, changed = changed, width = LEFT_W, labelW = 90, sliderW = 160, noun = "bar",
        size = {
            minW = 20, maxW = 1000, minH = 4, maxH = 300,
            before = function(st)
                st.orientation = UI.Segment(st, ORIENTATIONS, Access("orientation"), function(v) D().orientation = v; Changed() end, 100)
                st:Row("Orientation", st.orientation)
                local growthChoices = {}
                for i, g in ipairs(GROWTHS) do growthChoices[i] = { value = g, text = Tab.GrowthLabel("HORIZONTAL", g) } end
                st.growth = UI.Segment(st, growthChoices, Access("growth"), function(v) D().growth = v; Changed() end, 88)
                st:Row("Fills", st.growth, { tip = "Which way the bar fills during a cast. Center out fills from the middle toward both ends." })
            end,
            -- A bar with a Nyx animated fill keeps the fill's 16:1 shape
            -- (Shared/Art.lua, AV.ANIM_RATIO).
            shapeLock = function(on, st) return Tab:AnimShapeLock(on, st) end,
            after = function(st)
                st.animSize = UI.Dropdown(st, 160, AV.AnimSizeChoices(), function() return D() and AV.AnimSizeOf(D()) end, function(v)
                    local d = D()
                    if d and AV.SetAnimSize(d, v) then
                        d.animShapeFree = nil
                        Changed()
                    end
                end, { placeholder = "Your own size" })
                st:Row("Fill sizes", st.animSize, { showIf = function() return Tab:UsesAnimatedFill() end,
                    tip = "Sizes in the 16:1 shape Nyx animated fills are painted in." })
                st:Note("This bar has a Nyx animated fill, so it keeps the 16:1 shape the fill is painted in. Untick Lock the ratio to size it freely.",
                    { showIf = function() return Tab:UsesAnimatedFill() and not D().animShapeFree end, lines = 3 })
                st:Note("This size stretches the animated fill. Tick Lock the ratio to give the bar its 16:1 shape back.",
                    { color = UI.GOLD, showIf = function() local d = D(); return Tab:UsesAnimatedFill() and d.animShapeFree and not AV.HasAnimShape(d) end })
            end,
        },
        position = false,
    })
    self.growth = self.sizePanel.growth
    self.placePanel = AV.BuildSizePosition(f, RX, -12, {
        getCfg = D, changed = changed, width = RIGHT_W, labelW = 110, sliderW = 150, noun = "bar",
        size = false,
        layer = true,
        position = {
            excludeFrame = function() return AC.CastBar.frame end,
            nudge = 1200,
        },
    })
    self.pickButton = self.placePanel.pick
    C(self.sizePanel)
    C(self.placePanel)
end

-- Redraws the words that depend on the bar's orientation and growth.
function Tab:SyncLayout()
    local d = D()
    for i, b in ipairs(self.growth.buttons) do b:SetText(Tab.GrowthLabel(d.orientation, GROWTHS[i])) end
    if self.iconPosition then
        for i, b in ipairs(self.iconPosition.buttons) do b:SetText(Tab.IconPositionLabel(d.orientation, ICON_POSITIONS[i])) end
    end
    if self.lagSide then
        for i, b in ipairs(self.lagSide.buttons) do b:SetText(Tab.LagSideLabel(d.orientation, LAG_SIDES[i])) end
    end
    if self.channelMode then
        -- A bar growing from the center has three ways to fill a channel;
        -- a bar growing forward or in reverse has two.
        local center = d.growth == "CENTER"
        self.channelMode:SetShown(center)
        self.channelModeLabel:SetShown(center)
        self.channelFill:SetShown(not center)
        self.channelFillLabel:SetShown(not center)
    end
end

-- The bar as a picture for it is made: lying down. A vertical bar's
-- picture is turned to run along it when drawn (AV.ArtForBar).
local function ArtTarget()
    local d = D()
    local w, h = d.width, d.height
    if AV.IsVerticalBar(d) then w, h = h, w end
    return { name = "Cast Bar", width = w, height = h, bar = true }
end

-- What the gallery window puts back on Cancel: the whole draft as it is
-- now (a picked fill can bring a background and a size with it).
local function HoldDraft()
    local key, was = Tab.editKey, UI.Copy(Tab.draft)
    return function()
        local d = Tab.draft
        if not d or Tab.editKey ~= key then return end
        for k in pairs(d) do if was[k] == nil then d[k] = nil end end
        for k, v in pairs(was) do d[k] = v end
        for _, e in ipairs({ Tab.artDesigner, Tab.fillArtDesigner, Tab.stageArtDesigner }) do e:Load() end
        Changed()
    end
end

-- Builds an art row on f (AV.UI.ArtRow's opts).
local function ArtRow(f, opts)
    opts.changed = Changed
    opts.defaults = function() return AV.CreateDefaultArtLayerConfig() end
    opts.target = ArtTarget
    opts.hold = HoldDraft
    opts.forWhat = opts.forWhat or function() return "the cast bar" end
    opts.look, opts.nyx, opts.forgetOnRemove = true, true, true
    opts.blends, opts.defaultBlend = ART_BLENDS, "BLEND"
    return AV.UI.ArtRow(f, opts)
end

--------------------------------------------------------------------------
-- Icon & Ring sub-tab
-- The shared Icon & Ring panel (Shared/Panels.lua): the icon and its ring
-- and its edge on the left, the glow on the right.
--------------------------------------------------------------------------

function Tab:BuildIcon(f)
    local positions = {}
    for i, v in ipairs(ICON_POSITIONS) do positions[i] = { value = v, text = Tab.IconPositionLabel("HORIZONTAL", v) } end
    local common = { getCfg = D, changed = function() Changed() end, labelW = 110 }
    local function Opts(extra)
        local o = {}
        for k, v in pairs(common) do o[k] = v end
        for k, v in pairs(extra) do o[k] = v end
        return o
    end
    self.iconPanel = AV.BuildIconRing(f, LX, -12, Opts({
        width = LEFT_W,
        keys = { show = "showIcon", shape = "iconShape", place = "iconPosition", size = "castIconSize", ring = "showRing", ringArt = "ringArt", ringColor = "ringColor", ringMatch = "ringMatch",
            border = "showBorder", borderSize = "borderSize", borderColor = "borderColor", borderMatch = "borderMatch" },
        defaults = { shape = "ROUND", place = "MIDDLE", size = AC.ICON_SIZE, ringArt = "DEFAULT", ringMatch = false, borderSize = 2, borderMatch = false },
        borderMax = AC.BORDER_MAX, barColor = function() return { AC.BarRGB(D()) } end,
        shapes = ICON_SHAPES, shapeW = 80, places = positions, placeW = 80,
        sizeMin = AC.ICON_SIZE_MIN, sizeMax = AC.ICON_SIZE_MAX,
        notes = { icon = "The ring sizes itself to the icon." },
    }))
    self.glowPanel = AV.BuildIconRing(f, RX, -12, Opts({
        width = RIGHT_W,
        keys = { glow = "ringGlow", glowColor = "glowColor", glowMatch = "glowMatch" },
        defaults = { glow = "NONE" },
    }))
    self.iconShape, self.iconPosition, self.iconEdge = self.iconPanel.shape, self.iconPanel.place, self.iconPanel.edge
    self.ringGlow, self.glowColor, self.glowMatch = self.glowPanel.glow, self.glowPanel.glowColor, self.glowPanel.glowMatch
    C(self.iconPanel)
    C(self.glowPanel)
end

--------------------------------------------------------------------------
-- Text & Spark sub-tab
-- The shared Text & Spark panel: the spell name and time left, then the
-- spark (with a second spark's rows when the bar fills from the center).
--------------------------------------------------------------------------

function Tab:BuildText(f)
    self.textPanel = AV.BuildTextSpark(f, LX, -12, {
        getCfg = D, changed = function() Changed() end, width = LEFT_W + 200, labelW = 144,
        texts = {
            { key = "showSpellName", label = "Show the spell name" },
            { key = "showTime", label = "Show the time left" },
        },
        keys = { spark = "sparkEnabled", sparkMode = "sparkShowMode" },
        sparkModes = SPARK_MODES,
        after = {
            spark = function(st)
                -- The first spark's rows; with Center out they are the
                -- right (or top) spark's, and the second spark's follow.
                self.sparkRows = {}
                for i, keys in ipairs({ { "sparkSize", "sparkColor" }, { "spark2Size", "spark2Color" } }) do
                    local size = UI.Segment(st, SPARK_SIZES, function() return D()[keys[1]] or "NORMAL" end,
                        function(v) D()[keys[1]] = v; Changed() end, 88)
                    local swatch = UI.Swatch(st, ColorAccess(keys[2]))
                    local function shown() return i == 1 or D().growth == "CENTER" end
                    local sizeRow = st:Row("Spark size", size, { showIf = shown })
                    local colorRow = st:Row("Spark color", swatch, { showIf = shown })
                    self.sparkRows[i] = { sizeLabel = sizeRow.label, size = size, colorLabel = colorRow.label, swatch = swatch }
                end
            end,
        },
        notes = { spark = "Sparks always match the bar's height; Thick doubles their width." },
    })
    C(self.textPanel)
end

--------------------------------------------------------------------------
-- Casting sub-tab
-- How casts play: channels, the lag zone and a cast cut short on the
-- left; the empowered stages on the right (their pictures are on Frame &
-- Fill, Stage textures).
--------------------------------------------------------------------------

function Tab:BuildCasting(f)
    UI.Section(f, "Channels", LX, -12, LEFT_W)
    self.channelMode = C(UI.Segment(f, {
        { value = "OUT", text = "Center out" },
        { value = "SHRINK", text = "Shrink in" },
        { value = "EDGES", text = "Edges in" },
    }, function() return D().channelCenterMode or "SHRINK" end, function(v) D().channelCenterMode = v; Changed() end, 88))
    self.channelModeLabel = UI.Row(f, -38, "Channels", self.channelMode, LX, 94)
    UI.Tooltip(self.channelMode.buttons[1], "Center out", "A channeled spell fills from the middle out, like a cast.")
    UI.Tooltip(self.channelMode.buttons[2], "Shrink in", "A channeled spell starts full and empties toward the middle as it runs out.")
    UI.Tooltip(self.channelMode.buttons[3], "Edges in", "A channeled spell fills from both ends until they meet in the middle. The 3D model and fill texture show whole.")
    local chanPreview = UI.At(UI.Button(f, 120, 20, "Preview a channel"), f, LX + 94, -64)
    chanPreview:SetScript("OnClick", function()
        if AC.CastBar.frame then AC.CastBar:PreviewCast(3, false, false, true) end
    end)
    UI.Tooltip(chanPreview, "Preview a channel", "Plays a 3 second sample channel on your bar, with its saved settings.")
    self.channelPreview = chanPreview
    -- In the same place, for a bar growing forward or in reverse (Tab:SyncLayout
    -- shows one or the other).
    self.channelFill = C(UI.Segment(f, {
        { value = "DRAIN", text = "Full to empty" },
        { value = "FILL", text = "Empty to full" },
    }, function() return D().channelFill or "DRAIN" end, function(v) D().channelFill = v; Changed() end, 110))
    self.channelFillLabel = UI.Row(f, -38, "Channels", self.channelFill, LX, 94)
    UI.Tooltip(self.channelFill.buttons[1], "Full to empty", "A channeled spell starts full and empties back toward where the bar starts as it runs out, like the game's own cast bar.")
    UI.Tooltip(self.channelFill.buttons[2], "Empty to full", "A channeled spell fills like a cast.")

    UI.Section(f, "Lag zone", LX, -96, LEFT_W)
    C(UI.At(UI.Check(f, "Show the lag zone", Access("showLag")), f, LX, -122))
    -- The lag color keeps its see-through alpha when a new color is picked.
    local lagGet = ColorAccess("lagColor")
    local function lagSet(r, g, b, _, cls)
        local old = D().lagColor or {}
        D().lagColor = NS.ClassColorTable(r, g, b, old[4] or 0.5, cls)
        Changed()
    end
    UI.Row(f, -120, "Lag color", C(UI.Swatch(f, lagGet, lagSet)), LX + 170, 70)
    UI.Row(f, -148, "Lag sits", C(UI.Segment(f, LAG_PLACEMENTS, function() return D().lagPlacement or "INSIDE" end,
        function(v) D().lagPlacement = v; Changed() end, 100)), LX, 94)
    local sides = {}
    for i, v in ipairs(LAG_SIDES) do sides[i] = { value = v, text = Tab.LagSideLabel("HORIZONTAL", v) } end
    self.lagSide = C(UI.Segment(f, sides, function() return D().lagSide or "AUTO" end,
        function(v) D().lagSide = v; Changed() end, 76))
    UI.Row(f, -174, "Lag shows at", self.lagSide, LX, 84)
    UI.Tooltip(self.lagSide.buttons[1], "Auto", "Where the cast finishes: the end the fill grows toward, or both ends when the bar fills from the center.")
    UI.At(UI.Text(f, "The lag zone shows how much of the cast your latency takes up: the part where your next spell can already be queued.", nil, UI.MUTED, LEFT_W - 10), f, LX, -200)

    UI.Section(f, "Cut short", LX, -256, LEFT_W)
    self.shakeCheck = C(UI.At(UI.Check(f, "Shake when a cast is cut short", Access("shakeOnInterrupt")), f, LX, -282))
    UI.Tooltip(self.shakeCheck, "Shake when a cast is cut short", "A quick shake, the game's own cast bar shake, whenever a cast ends early: interrupted, stunned, moved, cancelled, failed, or a channel stopped early. It is skipped when the game's Shake UI motion setting is off.")
    local strengths = { { value = 1, text = "Gentle" }, { value = 2, text = "Medium" }, { value = 4, text = "Strong" } }
    self.shakeStrength = C(UI.Segment(f, strengths, function() return D().shakeStrength or 1 end,
        function(v) D().shakeStrength = v; Changed() end, 70))
    UI.Row(f, -308, "Strength", self.shakeStrength, LX, 94)
    local shakeTest = UI.Button(f, 50, 20, "Test")
    UI.At(shakeTest, f, LX + 94 + 3 * 70 + 8, -308)
    shakeTest:SetScript("OnClick", function()
        if AC.CastBar.frame then AC.CastBar:Shake(true, D().shakeStrength) end
    end)
    UI.Tooltip(shakeTest, "Test", "Shakes your bar once at this strength. Click Move Mode or preview a cast to see it.")
    self.shakeTest = shakeTest
    UI.Tooltip(self.shakeStrength.buttons[1], "Gentle", "The game's own shake: four jolts of 1 to 2 pixels.")
    UI.Tooltip(self.shakeStrength.buttons[2], "Medium", "Twice the game's shake.")
    UI.Tooltip(self.shakeStrength.buttons[3], "Strong", "Four times the game's shake.")

    -- Empowered stages.
    UI.Section(f, "Empowered stages", RX, -12, RIGHT_W)
    self.stagesCheck = C(UI.At(UI.Check(f, "Show where each stage starts", Access("showEmpowerStages")), f, RX, -38))
    UI.Tooltip(self.stagesCheck, "Show where each stage starts", "On an empowered cast (an Evoker's Fire Breath or Eternity Surge), a line marks where each stage starts, so you can see when to let go.")
    self.stageNumberCheck = C(UI.At(UI.Check(f, "Stage number on the icon", Access("showStageNumber")), f, RX, -64))
    UI.Tooltip(self.stageNumberCheck, "Stage number on the icon", "Shows the stage you have reached as a big number on the spell icon, in that stage's color. Needs the icon on.")
    self.stageColorsCheck = C(UI.At(UI.Check(f, "Color each stage", Access("stageColorsOn")), f, RX, -90))
    UI.Tooltip(self.stageColorsCheck, "Color each stage", "The fill takes the color of the stage you have reached. Before stage 1 it keeps your normal fill colors.")
    self.stageMode = C(UI.Segment(f, {
        { value = "SECTIONS", text = "Each part" },
        { value = "WHOLE", text = "Whole fill" },
    }, function() return D().stageColorMode or "SECTIONS" end, function(v) D().stageColorMode = v; Changed() end, 80))
    UI.At(self.stageMode, f, RX + 150, -88)
    UI.Tooltip(self.stageMode.buttons[1], "Each part", "Each stage's part of the fill keeps its own color, like sections.")
    UI.Tooltip(self.stageMode.buttons[2], "Whole fill", "The whole fill takes the color of the stage you have reached.")
    local half = math.floor(RIGHT_W / 2)
    for i = 1, 4 do
        local x = (i % 2 == 1) and RX or (RX + half)
        local y = (i <= 2) and -116 or -142
        UI.Row(f, y, "Stage " .. i, C(UI.Swatch(f, ColorAccess("stageColor" .. i))), x, 60)
    end
    local stagePreview = UI.At(UI.Button(f, 110, 22, "Preview"), f, RX, -176)
    stagePreview:SetScript("OnClick", function()
        if AC.CastBar.frame then AC.CastBar:PreviewCast(3, false, true) end
    end)
    UI.Tooltip(stagePreview, "Preview", "Plays a 3 second sample empowered cast on your bar, with its saved settings.")
    self.stagePreview = stagePreview
    UI.At(UI.Text(f, "A color scheme sets the stage colors too (Fill, Scheme).", nil, UI.MUTED, RIGHT_W), f, RX, -206)
    self:BuildStageArt(f)
end

--------------------------------------------------------------------------
-- Instant Casts sub-tab
-- Whether instant casts show and how, the kinds of spell never shown, and
-- your own list of hidden spells, with the instant casts shown lately to
-- hide in one click.
--------------------------------------------------------------------------

-- How many hidden spells the list shows at once.
local HIDDEN_ROWS = 7

-- Returns the draft's hidden spell IDs, sorted by name.
function Tab:HiddenSpellIDs()
    local ids = {}
    for id, on in pairs(D().instantHidden or {}) do
        if on then ids[#ids + 1] = id end
    end
    local function name(id) return AC.SpellName and AC.SpellName(id) or tostring(id) end
    table.sort(ids, function(a, b) return name(a) < name(b) end)
    return ids
end

-- Adds (on) or removes a spell from the draft's hidden list.
function Tab:SetSpellHidden(id, on)
    id = tonumber(id)
    if not id then return end
    local d = D()
    d.instantHidden = d.instantHidden or {}
    d.instantHidden[id] = on and true or nil
    Changed()
end

-- Returns the ID of the spell typed (a number, or the name of a spell
-- you know), or nil.
function AC.SpellIDFromText(text)
    text = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if text == "" then return nil end
    local id = tonumber(text)
    if id then return math.floor(id) end
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, si = pcall(C_Spell.GetSpellInfo, text)
        if ok and type(si) == "table" and type(si.spellID) == "number" then return si.spellID end
    end
    return nil
end

-- Returns a spell's name, or "Spell <id>" when it can't be read.
function AC.SpellName(id)
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, si = pcall(C_Spell.GetSpellInfo, id)
        if ok and type(si) == "table" and type(si.name) == "string" then return si.name, si.iconID end
    end
    return "Spell " .. tostring(id)
end

-- One row of a spell list: an icon, the name and ID, and a button.
local function SpellRow(parent, w, buttonText, onButton)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(w, 22)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(18, 18)
    row.icon:SetPoint("LEFT", row, "LEFT", 0, 0)
    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.name:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
    row.name:SetWidth(w - 18 - 6 - 84)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row.button = UI.Button(row, 76, 20, buttonText)
    row.button:SetPoint("RIGHT", row, "RIGHT", 0, 0)
    row.button:SetScript("OnClick", function() if row.spellID then onButton(row.spellID) end end)
    return row
end

function Tab:BuildInstant(f)
    UI.Section(f, "Instant casts", LX, -12, LEFT_W)
    self.instantCheck = C(UI.At(UI.Check(f, "Show instant casts", Access("showInstant")), f, LX, -38))
    UI.Tooltip(self.instantCheck, "Show instant casts", "Spells with no cast time show for the global cooldown.")
    self.instantIconCheck = C(UI.At(UI.Check(f, "Icon only", Access("instantIconOnly")), f, LX + 180, -38))
    UI.Tooltip(self.instantIconCheck, "Icon only", "An instant cast shows just its spell icon, not the bar. Needs the icon on; without it the whole bar shows.")
    self.instantNamePos = C(UI.Dropdown(f, 140, INSTANT_NAME_SPOTS, Access("instantNamePos")))
    UI.Row(f, -66, "Name", self.instantNamePos, LX, 90)
    UI.Tooltip(self.instantNamePos, "Instant cast name", "Where the spell's name shows beside the icon when an instant cast shows only its icon.")
    self.instantNameSize = C(UI.Slider(f, 140, 6, 32, 1, function() return D().instantNameSize or 12 end,
        function(v) D().instantNameSize = v; Changed() end))
    UI.Row(f, -94, "Name size", self.instantNameSize, LX, 90)
    self.instantNameColor = C(UI.Swatch(f, ColorAccess("instantNameColor")))
    UI.Row(f, -122, "Name color", self.instantNameColor, LX, 90)

    self.instantNameLayer = C(UI.Dropdown(f, 210, INSTANT_NAME_LAYERS, Access("instantNameLayer")))
    UI.Row(f, -150, "Name layer", self.instantNameLayer, LX, 90)
    UI.Tooltip(self.instantNameLayer, "Name layer", "What the instant cast name draws in front of, apart from the cast bar's own Layer. Above everything: over every bar, window, menu and tooltip.")

    self.consumablesCheck = C(UI.At(UI.Check(f, "Show items you use (potions, trinkets)", Access("instantShowConsumables")), f, LX, -176))
    UI.Tooltip(self.consumablesCheck, "Show items you use", "Using a potion, healthstone, food, an on-use trinket or any other item with a use (in your bags or worn) shows it like an instant cast, with the item's name and icon, so you can see it went off.")

    UI.Section(f, "Never show", LX, -212, LEFT_W)
    self.hideMounts = C(UI.At(UI.Check(f, "Mounts", Access("instantHideMounts")), f, LX, -238))
    self.hideGeneral = C(UI.At(UI.Check(f, "General and racial spells", Access("instantHideGeneral")), f, LX, -264))
    UI.Tooltip(self.hideGeneral, "General and racial spells", "The spells on the first line of your spellbook: racials and the spells every class has.")
    self.hideOffGCD = C(UI.At(UI.Check(f, "Spells off the global cooldown", Access("instantHideOffGCD")), f, LX, -290))
    UI.Tooltip(self.hideOffGCD, "Spells off the global cooldown", "Spells that don't start the global cooldown, such as many defensives and movement spells. When the game hides the cooldown in combat a spell can't be told apart, so it shows.")
    self.hideGlide = C(UI.At(UI.Check(f, "Glide and Soar from jumping in the air", Access("instantHideGlide")), f, LX, -316))
    UI.Tooltip(self.hideGlide, "Glide and Soar", "Evokers and Demon Hunters glide when they jump again in the air, and Dracthyr can Soar; each counts as an instant cast.")
    UI.At(UI.Text(f, "Each instant cast is checked against these and your hidden spells. /studio castdebug says why one was skipped.", nil, UI.MUTED, LEFT_W), f, LX, -344)

    UI.Section(f, "Hidden spells", RX, -12, 366)
    local addBox = UI.Edit(f, 240, function() return "" end, function() end)
    UI.At(addBox, f, RX, -38)
    self.hideAddBox = addBox
    local add = UI.At(UI.Button(f, 70, 20, "Hide"), f, RX + 248, -38)
    self.hideAddButton = add
    local function addTyped()
        local id = AC.SpellIDFromText(addBox:GetText())
        if not id then
            Tab.hideNote:SetText("Couldn't find that spell. Type its ID, or the name of a spell you know.")
            Tab.hideNote:SetTextColor(unpack(UI.GOLD))
            return
        end
        addBox:SetText("")
        Tab.hideNote:SetText("Type a spell's ID or name, then Hide.")
        Tab.hideNote:SetTextColor(unpack(UI.MUTED))
        Tab:SetSpellHidden(id, true)
    end
    add:SetScript("OnClick", addTyped)
    addBox:HookScript("OnEnterPressed", addTyped)
    self.hideNote = UI.At(UI.Text(f, "Type a spell's ID or name, then Hide.", nil, UI.MUTED, 366), f, RX, -64)
    self.hiddenRows = {}
    self.hiddenOffset = 0
    for i = 1, HIDDEN_ROWS do
        self.hiddenRows[i] = UI.At(SpellRow(f, 360, "Show", function(id) Tab:SetSpellHidden(id, false) end), f, RX, -86 - (i - 1) * 24)
    end
    self.hiddenEmpty = UI.At(UI.Text(f, "No spells hidden.", nil, UI.MUTED), f, RX, -90)
    self.hiddenMore = UI.At(UI.Text(f, "", nil, UI.MUTED), f, RX, -86 - HIDDEN_ROWS * 24)
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel", function(_, delta)
        Tab.hiddenOffset = Tab.hiddenOffset - delta
        Tab:SyncInstant()
    end)

    local ly = -86 - (HIDDEN_ROWS + 1) * 24
    UI.Section(f, "Shown lately", RX, ly, 366)
    UI.At(UI.Text(f, "Instant casts the bar showed. Hide one in a click.", nil, UI.MUTED, 366), f, RX, ly - 24)
    self.recentRows = {}
    for i = 1, AC.RECENT_INSTANTS do
        self.recentRows[i] = UI.At(SpellRow(f, 360, "Hide", function(id) Tab:SetSpellHidden(id, true) end), f, RX, ly - 44 - (i - 1) * 24)
    end
    self.recentEmpty = UI.At(UI.Text(f, "None yet this session.", nil, UI.MUTED), f, RX, ly - 48)
    AC.OnRecentInstant = function() if Tab.page and Tab.draft then Tab:SyncInstant() end end
end

-- Redraws the hidden spells and the recent instant casts.
function Tab:SyncInstant()
    if not self.hiddenRows then return end
    local ids = self:HiddenSpellIDs()
    local maxOffset = math.max(0, #ids - HIDDEN_ROWS)
    self.hiddenOffset = math.max(0, math.min(self.hiddenOffset or 0, maxOffset))
    for i, row in ipairs(self.hiddenRows) do
        local id = ids[i + self.hiddenOffset]
        if id then
            local name, icon = AC.SpellName(id)
            row.spellID = id
            row.icon:SetTexture(icon or 134400)
            row.name:SetText(name .. "  |cff888888" .. id .. "|r")
            row:Show()
        else
            row.spellID = nil
            row:Hide()
        end
    end
    self.hiddenEmpty:SetShown(#ids == 0)
    self.hiddenMore:SetText(maxOffset > 0 and ("Scroll for more: " .. #ids .. " hidden in all.") or "")
    local recent = AC.CastBar.recentInstants or {}
    local hidden = D().instantHidden or {}
    for i, row in ipairs(self.recentRows) do
        local r = recent[i]
        if r then
            row.spellID = r.spellID
            row.icon:SetTexture(r.icon or 134400)
            row.name:SetText(r.name or ("Spell " .. tostring(r.spellID)))
            row.button:SetEnabled(not hidden[r.spellID])
            row:Show()
        else
            row.spellID = nil
            row:Hide()
        end
    end
    self.recentEmpty:SetShown(#recent == 0)
end

-- Labels the spark rows for the draft's growth and orientation, and shows
-- the second spark's rows only with center growth.
function Tab:SyncSpark()
    local d = D()
    local center = d.growth == "CENTER"
    local names = { "Spark", "" }
    if center then
        names = d.orientation == "VERTICAL" and { "Top spark", "Bottom spark" } or { "Right spark", "Left spark" }
    end
    for i, row in ipairs(self.sparkRows) do
        row.sizeLabel:SetText(names[i] .. " size")
        row.colorLabel:SetText(names[i] .. " color")
        local shown = i == 1 or center
        for _, w in ipairs({ row.sizeLabel, row.size, row.colorLabel, row.swatch }) do w:SetShown(shown) end
    end
end

--------------------------------------------------------------------------
-- Colors sub-tab
-- The fill and its gradient, the background, the color for casts that
-- cannot be interrupted, the spark and ring, and the color presets.
--------------------------------------------------------------------------

-- Returns the name of the preset the draft's colors match, or "Custom".
-- A preset is a gradient, so a one-color fill is always Custom.
function Tab:PresetName()
    local d = D()
    if not d.fillBlend then return "Custom" end
    return NS.MatchPreset(d.fillColor, d.fillColor2, d.ringColor)
end

-- Sets the draft's fill, fill to and ring colors from a preset and turns
-- the gradient on. The fill keeps its opacity.
function Tab:UsePreset(preset)
    local d = D()
    local a = d.fillColor and d.fillColor[4] or 1
    d.fillColor = { preset.fill.r, preset.fill.g, preset.fill.b, a }
    d.fillColor2 = { preset.fillTo.r, preset.fillTo.g, preset.fillTo.b, a }
    d.fillBlend = true
    d.ringColor = { preset.ring.r, preset.ring.g, preset.ring.b, 1 }
    -- A scheme with empowered stage colors sets those too.
    for i, c in ipairs(preset.stages or {}) do
        if i <= 4 then d["stageColor" .. i] = { c.r, c.g, c.b, 1 } end
    end
    Changed()
end

local GRADIENT_DIRS = { { value = "HORIZONTAL", text = "Horizontal" }, { value = "VERTICAL", text = "Vertical" } }

function Tab:BuildFill(f)
    local LW = 100
    UI.Section(f, "Fill", LX, -12, LEFT_W)
    UI.At(UI.Text(f, "Picture", nil, UI.LABEL), f, LX, -44)
    self.fillArtDesigner = ArtRow(f, {
        rowX = LX + LW, rowY = -36, rowW = LEFT_W - LW, title = "Fill",
        get = function() return D().fillArt end,
        set = function(a) local was = Tab:UsesAnimatedFill(); D().fillArt = a; Tab:CompanionBackground(); Tab:AnimShapeAfterArt(was) end,
        schemes = function(v, w) Tab:BuildSchemes(v, w) end,
        note = "Drawn over the fill color and the 3D model.",
    })
    self.fillArtSeg = C(UI.Segment(f, FILL_ART_MODES, function() return D().fillArtFill or "NONE" end,
        function(val) D().fillArtFill = (val == "REVEAL") and "REVEAL" or nil; Changed() end, 90))
    UI.Row(f, -72, "It shows", self.fillArtSeg, LX, LW)
    UI.Tooltip(self.fillArtSeg, "It shows", "Static: the picture always shows whole. Reveal: more of it shows as the cast fills.")
    self.fillSwatch = C(UI.Swatch(f, ColorAccess("fillColor")))
    UI.Row(f, -104, "Color", self.fillSwatch, LX, LW)
    self.fillBlend = C(UI.At(UI.Check(f, "Blend into a second color", Access("fillBlend")), f, LX + LW, -132))
    self.fillToSwatch = C(UI.Swatch(f, ColorAccess("fillColor2")))
    UI.Row(f, -156, "Second color", self.fillToSwatch, LX, LW)
    local dir = C(UI.Segment(f, GRADIENT_DIRS, function() return AC.GradientDir(D()) end, function(val)
        local d = D()
        d.fillGradientDir = (val ~= AC.GradientDir({ orientation = d.orientation })) and val or nil
        Changed()
    end, 80))
    UI.Row(f, -184, "Direction", dir, LX, LW)
    UI.Tooltip(dir, "Direction", "Which way the blend runs: Horizontal goes from the first color on the left to the second on the right; Vertical goes from the bottom to the top.")
    self.gradientDir = dir
    local opacity = C(UI.Slider(f, 150, AC.FILL_OPACITY_MIN, 1, 0.05, function() return D().fillOpacity or 1 end,
        function(v) D().fillOpacity = v; Changed() end, function(v) return math.floor(v * 100 + 0.5) .. "%" end))
    UI.Row(f, -212, "Opacity", opacity, LX, LW)
    UI.Tooltip(opacity, "Fill opacity", "How solid the fill color is. Lower it to let what is behind and the 3D model show through the fill.")
    self.schemeOpen = UI.Button(f, 90, 20, "Choose...")
    UI.Row(f, -240, "Scheme", self.schemeOpen, LX, LW)
    self.schemeOpen:SetScript("OnClick", function() Tab.fillArtDesigner:Open("SCHEMES") end)
    UI.Tooltip(self.schemeOpen, "Color schemes", "Ready-made colors for the fill, the ring and the empowered stages, the same ones as the resource bars, and your own.")
    self.customNote = UI.Text(f, "", nil, UI.MUTED)
    self.customNote:SetPoint("LEFT", self.schemeOpen, "RIGHT", 10, 0)
    self.colorNote = UI.At(UI.Text(f, "", nil, UI.MUTED, LEFT_W), f, LX, -274)

    UI.Section(f, "Behind the fill", RX, -12, RIGHT_W)
    local bgGet, bgSet = ColorAccess("bgColor")
    self.bgSwatch = C(UI.Swatch(f, bgGet, bgSet, true, { tight = true }))
    UI.Row(f, -38, "Color", self.bgSwatch, RX, LW)
    UI.Tooltip(self.bgSwatch.swatch, "Color", "The plain color behind the bar, with its opacity: it shows where the bar is empty.")
    UI.At(UI.Text(f, "Picture", nil, UI.LABEL), f, RX, -74)
    self.artDesigner = ArtRow(f, {
        rowX = RX + LW, rowY = -66, rowW = RIGHT_W - LW, title = "Behind the fill", nyxBacks = true,
        get = function() return D().artLayer end,
        set = function(a) local was = Tab:UsesAnimatedFill(); D().artLayer = a; Tab:AnimShapeAfterArt(was) end,
        note = "Drawn under the fill and the 3D model, over the background color.",
    })

    UI.Section(f, "Cast states", RX, -112, RIGHT_W)
    UI.Row(f, -138, "Can't interrupt", C(UI.Swatch(f, ColorAccess("notInterruptibleColor"))), RX, LW)
    UI.Row(f, -166, "Interrupted", C(UI.Swatch(f, ColorAccess("failColor"))), RX, LW)
    self.statesNote = UI.At(UI.Text(f, "Interrupted also shows when a cast fails.", nil, UI.MUTED, RIGHT_W), f, RX, -194)
end

-- Builds the Color schemes tab of the gallery window.
function Tab:BuildSchemes(c, w)
    UI.At(UI.Text(c, "Sets the fill's two colors, the ring color and the empowered stage colors.", nil, UI.MUTED, w - 270), c, 0, -8)
    self.chips = UI.PresetGrid(c, 0, -36, 6, function(preset) Tab:UsePreset(preset) end)
    NS.OnColorSchemesChanged(function() if Tab.draft then Tab:SyncColors() end end)
    self.schemeButtons = UI.SchemeButtons(c, w - 248, -4,
        function()
            local d = D()
            return d.fillColor, d.fillBlend and d.fillColor2 or d.fillColor, d.ringColor,
                { d.stageColor1, d.stageColor2, d.stageColor3, d.stageColor4 }
        end,
        function() return Tab:PresetName() end)
end

-- Highlights the chosen preset chip, or shows the Custom note.
function Tab:SyncColors()
    self.fillArtSeg:SetAlpha(D().fillArt and 1 or UI.DISABLED_ALPHA)
    local name = self:PresetName()
    self.chips:Refresh(name)
    self.customNote:SetText(name == "Custom" and "Custom" or UI.Grad(name))
    self.colorNote:SetText(D().fillArt and "The picture covers the color. The color still shows through where the picture is see-through."
        or "Right-click a color for your class color.")
    if self.schemeButtons then self.schemeButtons:Refresh() end
end

--------------------------------------------------------------------------
-- 3D Model sub-tab
-- The shared model designer (AV.UI.ModelDesigner, Shared/ModelDesigner.lua)
-- in bar mode: on the left a preview of the whole model scene around the
-- bar with the bar's outline on it, on the right the model's name with
-- Remove and the Browse, Favorites and Adjust views. Save Changes asks
-- before using a new model file.
--------------------------------------------------------------------------

-- The model preview box, and the column to its right. The box has the
-- shape of a wide bar's scene, so the outline can reach all of it.
local MODEL_BOX_W, MODEL_BOX_H = 300, 210
local MODEL_RX = LX + MODEL_BOX_W + 12
local MODEL_RW = EDIT_W - MODEL_RX - 14
local MODEL_VIEW_H = CONTENT_H - 70 - 8

function Tab:BuildModel(f)
    self.md = AV.UI.ModelDesigner(f, {
        model = function() return D().model end,
        changed = Changed,
        defaults = function() return AC.CreateDefaultCastBarConfig().model end,
        bar = {
            size = function()
                local d = D()
                return d.width or 240, d.height or 26
            end,
            inset = function() return AC.BorderInset(D()) end,
        },
        x = LX, y = -12, boxW = MODEL_BOX_W, boxH = MODEL_BOX_H,
        rightX = MODEL_RX, rightW = MODEL_RW, viewH = MODEL_VIEW_H,
        fillModes = { choices = FILL_MODES, texts = FILL_MODE_TEXT },
        thing = "bar", dialogPrefix = "NYXSTUDIO_CASTBAR",
    })
end

-- Redraws the 3D Model sub-tab.
function Tab:SyncModel()
    self.md:Sync()
end

--------------------------------------------------------------------------
-- Frame & Fill sub-tab
-- One part at a time, chosen at its top: the frame round the bar, a
-- texture over the fill, a background picture, and a picture for each
-- empowered stage. The frame uses the shared border picker; the
-- pictures, the shared art designer
-- (AV.UI.ArtDesigner, Shared/ArtDesigner.lua): the picture on the bar's
-- shape along the top, then Browse, Crop and fit, and Adjust. It is
-- always drawn behind the fill and the 3D model. Every pick and crop goes
-- into the draft.
--------------------------------------------------------------------------

-- Builds the Frame part: the frame round the bar (AV.UI.BorderPicker).
function Tab:BuildFrames(f)
    UI.Section(f, "Frame", LX, -12, EDIT_W - 2 * LX)
    self.framePicker = AV.UI.BorderPicker(f, {
        x = LX, y = -38, w = EDIT_W - 2 * LX, h = 170,
        get = function() return D().edgeStyle end,
        set = function(key) D().edgeStyle = key end,
        getColor = function()
            local c = D().edgeColor or { 1, 1, 1, 1 }
            return c[1] or 1, c[2] or 1, c[3] or 1, c[4] or 1, c.class
        end,
        setColor = function(r, g, b, a, cls) D().edgeColor = NS.ClassColorTable(r, g, b, a, cls) end,
        getMatch = function() return D().edgeMatch ~= false end,
        setMatch = function(on) D().edgeMatch = on end,
        getSize = function() return D().edgeSize end,
        setSize = function(n) D().edgeSize = n end,
        matchColor = function() return AC.RingRGB(D()) end,
        getMatchBar = function() return D().edgeMatchBar == true end,
        setMatchBar = function(on) D().edgeMatchBar = on or nil end,
        barColor = function() return AC.BarRGB(D()) end,
        matchLabel = "Match the ring color", matchWhat = "the ring color",
        changed = Changed,
    })
end

-- Builds the Layers tab: art over and under the cast bar
-- (Shared/LayersPanel.lua).
function Tab:BuildLayers(f)
    self.layers = AV.UI.LayersPanel(f, {
        x = LX, y = -12, w = EDIT_W - 2 * LX, h = CONTENT_H - 24, noun = "cast bar", title = "Your cast bar",
        owner = function() return AC.CastBar and AC.CastBar.frame and AC.CastBar or nil end,
        rect = function(bar, l) return AV.BarBackingRect(l, bar.frame:GetWidth() or 0, bar.frame:GetHeight() or 0) end,
        redraw = function(bar) AV.ApplyBarBacking(bar, D().backing) end,
        get = function() return D().backing end,
        set = function(b) D().backing = b end,
        changed = function() AV.FixBarBacking(D().backing); Changed() end,
        vertical = function() return D().orientation == "VERTICAL" end,
        padMin = AV.BAR_BACKING_PAD_MIN, padMax = AV.BAR_BACKING_PAD_MAX, padDefault = AV.BAR_BACKING_PAD_DEFAULT,
    })
end

-- A picture for each empowered stage (on the Casting tab), drawn over that
-- stage's part of the fill. One row edits the stage chosen above it.
function Tab:BuildStageArt(f)
    self.stageSel = 1
    UI.Section(f, "Stage pictures", RX, -240, RIGHT_W)
    self.stageSeg = C(UI.Segment(f, STAGE_CHOICES, function() return Tab.stageSel end, function(v)
        Tab.stageSel = v
        Tab.stageArtDesigner:Load()
        self.stageSeg:Refresh()
    end, 70))
    UI.At(self.stageSeg, f, RX, -266)
    UI.Tooltip(self.stageSeg, "Stage", "Each stage's part of the bar can show its own picture over its stage color. Pick the stage, then its picture. A picture lines up from one part to the next.")
    local function Key() return "stageArt" .. (Tab.stageSel or 1) end
    self.stageArtDesigner = ArtRow(f, {
        rowX = RX, rowY = -294, rowW = math.min(RIGHT_W, 340), title = "Stage picture",
        forWhat = function() return "stage " .. (Tab.stageSel or 1) end,
        get = function() return D()[Key()] end,
        set = function(a) D()[Key()] = a end,
        note = "Drawn over this stage's part of the fill, on its stage color. The picture is spread over the whole bar, so each stage shows its own stretch of it.",
    })
end

-- Redraws the frame, the backing and the art rows.
function Tab:SyncArt()
    self.framePicker:Sync()
    if self.sub == Tab.SUB.layers then self.layers:Sync() end
    self.fillArtDesigner:Sync()
    self.artDesigner:Sync()
    self.stageArtDesigner:Sync()
end

--------------------------------------------------------------------------
-- Visibility sub-tab
-- The shared Visibility panel (Shared/ShowWhen.lua). Its rules belong to
-- the bar, not to an appearance, so they are the same on every spec's
-- appearance.
--------------------------------------------------------------------------

function Tab:BuildShowWhen(f)
    self.showWhen = AV.BuildShowWhen(f, LX, -14, { getCfg = D, changed = function() Changed() end, width = EDIT_W - 2 * LX, noun = "bar",
        -- A spec tick decides which bar the spec uses.
        specPick = {
            note = "Each spec uses one cast bar. Tick a spec to use this bar there, in place of the one it has. Unticked, it has no cast bar until you tick it on another.",
            get = function(id) return Ap().UseOf(id) == Tab.EditedBar() end,
            set = function(id, on)
                if Tab.dirty then Tab:ApplyLive() end
                Ap().Assign(id, on and Tab.EditedBar() or "none")
                AC.BarsChanged()
            end,
        } })
    C(self.showWhen)
end

--------------------------------------------------------------------------
-- The list of appearances
-- Default (shared by every character on the account), then this
-- character's own bars. Which spec uses which is ticked under Visibility.
--------------------------------------------------------------------------

-- Shows a confirmation; fn runs when the player accepts. Without the
-- game's pop-up functions it runs at once.
local pendingConfirm
local function Confirm(which, text, acceptText, fn)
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
        preferredIndex = 3,
    }
    pendingConfirm = fn
    StaticPopup_Show(which, text)
end


-- Runs the confirmation that is waiting, as its accept button would.
function Tab._AcceptConfirm()
    local run = pendingConfirm
    pendingConfirm = nil
    if run then run() end
end

-- Returns the list's bars: Default, then this character's own.
local function AppearanceChoices()
    local list = { { value = "default", text = "Default" } }
    for _, id in ipairs(Ap().BarIDs()) do
        list[#list + 1] = { value = "spec:" .. id, text = Ap().BarName(id) }
    end
    return list
end

-- Returns the bar id of an appearance key, or nil for Default.
local function KeySpec(key)
    return type(key) == "string" and tonumber(key:match("^spec:(%d+)$")) or nil
end

-- Returns the bar being edited, as Ap.Assign takes it: an id or "default".
function Tab.EditedBar()
    return KeySpec(Tab.editKey) or "default"
end

-- Returns the icons (or, with none, the names) of the specs using a bar.
local function UserIcons(what)
    local out = {}
    for _, spec in ipairs(Ap().UsersOf(what)) do
        out[#out + 1] = spec.icon and ("|T%s:14:14:0:0|t"):format(tostring(spec.icon)) or spec.name
    end
    return table.concat(out, " ")
end

-- Edits another appearance. A change not written yet is written first.
function Tab:SelectAppearance(key)
    if key == self.editKey then return end
    local function switch()
        self.editKey = key
        self.loadedPreset = nil
        if self.presetButtons then self.presetButtons:SetLastLoaded(nil) end
        self:ResetDraft()
        self:RefreshAll()
    end
    AV.ArtWindow:Close(true)
    if self.dirty then self:ApplyLive() end
    switch()
end

-- The Presets... choice that opens the window for deleting saved
-- presets.
local DELETE_PRESETS = "DELETE_PRESETS"

-- Returns the presets for Presets...: the player's saved presets, every
-- appearance on the account and the built-in presets, each labeled with
-- where it comes from; then, when there are saved presets, the choice
-- that opens the window for deleting them.
local function CopyChoices()
    local list = {}
    local saved = false
    for _, item in ipairs(Ap().ListAll()) do
        local where = item.group == "Shared" and "" or (item.group:find("|c", 1, true) and (item.group .. ": ") or ("|cff888888" .. item.group .. ":|r "))
        local text = where .. (item.icon and ("|T" .. tostring(item.icon) .. ":14:14:0:0|t ") or "") .. item.text
        list[#list + 1] = { value = item, text = text }
        if item.group == Ap().NAMED_GROUP then saved = true end
    end
    if #list == 0 then list[1] = { value = false, text = "Nothing saved yet" } end
    if saved then list[#list + 1] = { value = DELETE_PRESETS, text = "|cff888888Delete a saved preset...|r" } end
    return list
end

-- Puts a preset into the draft, or opens the window for
-- deleting saved presets.
function Tab:CopyFrom(item)
    if item == DELETE_PRESETS then
        self:OpenDeletePresets()
        return
    end
    if type(item) ~= "table" then return end
    local look = item.look or Ap().GetLook(item.key)
    if not look then return end
    self:LoadLook(look)
    -- Remembers where the look came from: one of the player's presets
    -- (Update Preset saves over it) or a built-in one (Update preset (dev)).
    local named = item.group == Ap().NAMED_GROUP and item.text or nil
    if item.group == "Presets" and item.user then named = item.text end
    self:SetLoadedPreset(named)
    if self.presetButtons then
        local builtIn = item.group == "Presets" and not item.user
        self.presetButtons:SetLastLoaded(builtIn and { name = item.text, category = item.category } or nil)
    end
end

-- Asks, then puts a preset on the appearance being edited: it replaces the
-- one there and there is no Undo (December 24, 2026).
function Tab:AskCopyFrom(item)
    if type(item) ~= "table" then return self:CopyFrom(item) end
    local specID = KeySpec(self.editKey)
    local onto = specID and ("the cast bar \"" .. Ap().BarName(specID) .. "\"") or "the Default cast bar, on every character and spec using it"
    AV.UI.Confirm("NYXSTUDIO_CASTBAR_REPLACE", ("Put \"%s\" on %s? The appearance there now is replaced. Save it as a preset first to keep it."):format(
        item.text or "this preset", onto), "Replace it", function() Tab:CopyFrom(item) end)
end

-- Remembers which of the player's presets the editor came from (name, or
-- nil), so Presets..., Update can save over it.
function Tab:SetLoadedPreset(name)
    self.loadedPreset = name
    -- A bar takes the name of the player's preset put on it.
    local id = KeySpec(self.editKey)
    if name and id then Ap().SetBarName(id, name) end
end

-- Saves the draft over the loaded preset of the player's.
function Tab:UpdateLoadedPreset()
    local name = self.loadedPreset
    if not name or not self.draft or not Ap().GetNamed(name) then return end
    local saved = Ap().SaveNamed(name, AV.SnapshotLook("castbar", self.draft))
    if saved then NS.Print("updated the cast bar preset \"" .. saved .. "\".") end
    self:RefreshAll()
end

--------------------------------------------------------------------------
-- Names and saved presets
-- The shared name window (AV.UI.NamePrompt) asks for the name. Save as
-- New Preset keeps the draft's look under
-- the typed name (Appearances.lua), where Presets... offers it to
-- every character; a name already in use asks before it is replaced.
-- Delete a saved preset... lists them with a Delete button that asks
-- first.
--------------------------------------------------------------------------

local DIALOG_REPLACE_PRESET = "NYXSTUDIO_CASTBAR_REPLACE_PRESET"
local DIALOG_DELETE_PRESET = "NYXSTUDIO_CASTBAR_DELETE_PRESET"

-- Saves the draft's look as the preset called name, asking first when a
-- preset already has that name.
function Tab:SaveAsPreset(name)
    if not self.draft then return end
    local function save()
        local saved = Ap().SaveNamed(name, AV.SnapshotLook("castbar", Tab.draft))
        if saved then NS.Print("saved the cast bar preset \"" .. saved .. "\". Find it under Presets...") end
        if saved then Tab.loadedPreset = saved end
        Tab:RefreshAll()
    end
    if Ap().GetNamed(name) then
        Confirm(DIALOG_REPLACE_PRESET, "A preset called \"" .. name .. "\" already exists. Replace it?", "Replace", save)
    else
        save()
    end
end

-- Asks for the new preset's name.
function Tab:AskSaveAsPreset()
    AV.UI.NamePrompt:Open({
        title = "Save as new preset", text = "",
        note = "Keeps the cast bar in the editor under this name, for any character to use from Presets... Where the bar sits is not part of it.",
        onSave = function(name) Tab:SaveAsPreset(name) end,
    })
end

-- Opens the window that lists the saved presets, with Delete for the
-- chosen one.
function Tab:OpenDeletePresets()
    local f = self.deletePresets
    if not f then
        f = AV.UI.FlatWindow("NyxStudioCastBarPresets", 320, 300, "Delete a saved preset")
        f.list = AV.UI.ScrollList(f, 292, 196, {
            createRow = function(listFrame, rowW) return UI.ListRow(listFrame, rowW, 26) end,
            fillRow = function(row, name)
                row:SetData(name, "")
                row:SetSelected(name == f.chosen)
                row:SetScript("OnClick", function()
                    f.chosen = name
                    Tab:SyncDeletePresets()
                end)
            end,
        })
        UI.At(f.list, f, 14, -44)
        f.empty = UI.At(UI.Text(f, "No saved presets.", nil, UI.LABEL, 292), f, 14, -50)
        local delete = UI.Button(f, 100, 22, "Delete")
        delete:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, 12)
        delete:SetScript("OnClick", function()
            local name = f.chosen
            if not name then return end
            Confirm(DIALOG_DELETE_PRESET, "Delete the preset \"" .. name .. "\"? This can't be undone. A bar that already uses its appearance keeps it.", "Delete", function()
                Ap().DeleteNamed(name)
                f.chosen = nil
                Tab:SyncDeletePresets()
            end)
        end)
        f.delete = delete
        self.deletePresets = f
    end
    f.chosen = nil
    f:Show()
    self:SyncDeletePresets()
end

-- Redraws the window of saved presets.
function Tab:SyncDeletePresets()
    local f = self.deletePresets
    if not f then return end
    local names = Ap().NamedNames()
    f.list:SetItems(names, true)
    f.empty:SetShown(#names == 0)
    f.delete:SetEnabled(f.chosen ~= nil)
end

-- Creates the export and import window (one window, two uses).
function Tab:StringWindow()
    if self.stringWindow then return self.stringWindow end
    local f = AV.UI.FlatWindow("NyxStudioCastBarStrings", 460, 250, "Cast bar string")
    f:SetFrameStrata("DIALOG")
    local box = AV.UI.MultiLineEditBox(f, 14, -42, 432, 120)
    f.box = box
    f.note = UI.At(UI.Text(f, "", nil, UI.MUTED, 432), f, 14, -172)
    local go = UI.Button(f, 100, 22, "Import")
    go:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, 12)
    go:SetScript("OnClick", function() Tab:ImportFromBox() end)
    f.go = go
    self.stringWindow = f
    return f
end

-- Shows the export string of the draft's look, selected for copying.
function Tab:OpenExport()
    local f = self:StringWindow()
    local text, err = Ap().Export(AV.SnapshotLook("castbar", self.draft or AC.db))
    f:SetTitle("Export cast bar appearance")
    f.box:SetText(text or "")
    f.note:SetText(text and "Press Ctrl+C to copy. The string holds the appearance only (colors, fill, spark, icon and text, 3D model layer and art), not where the bar sits."
        or ("Could not export: " .. tostring(err)))
    f.note:SetTextColor(unpack(text and UI.MUTED or UI.RED))
    f.go:Hide()
    f:Show()
    pcall(f.box.SetFocus, f.box)
    pcall(f.box.HighlightText, f.box)
end

-- Shows an empty box to paste a string into.
function Tab:OpenImport()
    local f = self:StringWindow()
    f:SetTitle("Import cast bar appearance")
    f.box:SetText("")
    f.note:SetText("Paste a NyxStudio cast bar string, then click Import. It replaces the appearance you are editing. Save that as a preset first to keep it.")
    f.note:SetTextColor(unpack(UI.MUTED))
    f.go:Show()
    f:Show()
    pcall(f.box.SetFocus, f.box)
end

-- Reads the pasted string into the draft, or says what is wrong with it.
function Tab:ImportFromBox()
    local f = self:StringWindow()
    local look, err = Ap().Import(f.box:GetText())
    if not look then
        f.note:SetText("Could not import: " .. tostring(err))
        f.note:SetTextColor(unpack(UI.RED))
        return
    end
    self:LoadLook(look)
    f:Hide()
    local m = look.model
    if type(m) == "table" and m.kind == "FILEID" and not AV.IsVettedModelFileID(tonumber(m.id)) then
        NS.Print("the imported cast bar uses a 3D model that isn't in the game's model list, so you are asked before it is used.")
    end
end

-- Builds the list on the left.
function Tab:BuildList(page)
    local list = UI.At(UI.Panel(page, LIST_W, PAGE_H - 34), page, 0, -34)
    UI.At(UI.Text(list, "Cast bars", "GameFontNormal"), list, 10, -10)
    self.list, self.listRows = list, {}
    self.appearanceNote = UI.Text(list, "", nil, UI.MUTED, LIST_W - 20)
    self.appearanceNote:SetPoint("BOTTOMLEFT", list, "BOTTOMLEFT", 10, 92)
    -- + New: a bar for the spec being played. The one it had stays listed.
    local new = UI.Button(list, 64, 20, "+ New", true)
    new:SetPoint("TOPRIGHT", list, "TOPRIGHT", -8, -6)
    new:SetScript("OnClick", function()
        if Tab.dirty then Tab:ApplyLive() end
        local n, taken = 1, {}
        for _, id in ipairs(Ap().BarIDs()) do taken[Ap().BarName(id)] = true end
        while taken["Cast bar " .. n] do n = n + 1 end
        local id = Ap().AddBar(AV.SnapshotLook("castbar", AC.CreateDefaultCastBarConfig()), "Cast bar " .. n)
        local spec = Ap().CurrentSpecID()
        if spec then Ap().Assign(spec, id) end
        Tab.editKey, Tab.loadedPreset = "spec:" .. id, nil
        AC.BarsChanged()
    end)
    UI.Tooltip(new, "New cast bar", "Makes a cast bar and uses it on the spec you're playing. The one it had stays in the list.")
    self.newButton = new
    local here = UI.Button(list, LIST_W - 16, 22, "Use on my spec")
    here:SetPoint("BOTTOMLEFT", list, "BOTTOMLEFT", 8, 60)
    here:SetScript("OnClick", function()
        local spec = Ap().CurrentSpecID()
        if not spec then return end
        if Tab.dirty then Tab:ApplyLive() end
        Ap().Assign(spec, Tab.EditedBar())
        AC.BarsChanged()
    end)
    UI.Tooltip(here, "Use on my spec", "Uses this bar on the spec you're playing, in place of the one it has. The same as ticking the spec under Visibility.")
    self.useHereButton = here
    local rename = UI.Button(list, LIST_W - 16, 22, "Rename...")
    rename:SetPoint("BOTTOMLEFT", list, "BOTTOMLEFT", 8, 34)
    rename:SetScript("OnClick", function()
        local id = KeySpec(Tab.editKey)
        if not id then return end
        AV.UI.NamePrompt:Open({
            title = "Rename cast bar", text = Ap().BarName(id), note = "The name in this list.",
            onSave = function(name) Ap().SetBarName(id, name); Tab:RefreshAll() end,
        })
    end)
    self.renameButton = rename
    local del = UI.Button(list, LIST_W - 16, 22, "Delete cast bar...")
    del:SetPoint("BOTTOMLEFT", list, "BOTTOMLEFT", 8, 8)
    del:SetScript("OnClick", function()
        local key = Tab.editKey or "default"
        Confirm("NYXSTUDIO_CASTBAR_DELETE", AC.DeleteQuestion(key), "Delete", function() AC.DeleteBar(key) end)
    end)
    UI.Tooltip(del, "Delete cast bar", "Deletes the bar picked in the list. Default is only taken off this character. Asks first.")
    self.deleteButton = del
end

-- Returns a spec's name.
function Tab.SpecNameOf(specID)
    local name = GetSpecializationInfoByID and select(2, GetSpecializationInfoByID(specID))
    return name or "this spec"
end

-- Redraws the list for the appearance being edited.
function Tab:SyncAppearance()
    if not self.list then return end
    local choices = AppearanceChoices()
    for i, c in ipairs(choices) do
        local row = self.listRows[i]
        if not row then
            row = UI.ListRow(self.list, LIST_W - 16, 26)
            row:SetPoint("TOPLEFT", self.list, "TOPLEFT", 8, -32 - (i - 1) * 28)
            self.listRows[i] = row
        end
        local users = UserIcons(KeySpec(c.value) or "default")
        row.value = c.value
        row:SetData(c.text, users ~= "" and users or KeySpec(c.value) and "not used" or "shared")
        row:SetSelected(c.value == self.editKey)
        row:SetScript("OnClick", function() Tab:SelectAppearance(c.value) end)
        row:Show()
    end
    for i = #choices + 1, #self.listRows do self.listRows[i]:Hide() end
    local id, now = KeySpec(self.editKey), Ap().CurrentSpecID()
    local onScreen = now == nil or Ap().UseOf(now) == Tab.EditedBar()
    local note = id and "This bar is only on this character." or "Shared: a change here shows on every character using Default."
    if not onScreen then
        local use = Ap().UseOf(now)
        note = ("|cffffd133Not on screen now.|r You're playing %s, which uses %s."):format(Tab.SpecNameOf(now),
            use == "none" and "no cast bar" or use == "default" and "Default" or ("\"" .. Ap().BarName(use) .. "\""))
    end
    self.useHereButton:SetShown(not onScreen)
    self.renameButton:SetShown(id ~= nil)
    self.deleteButton:SetShown(id ~= nil or #Ap().UsersOf("default") > 0)
    self.appearanceNote:SetText(note)
end

--------------------------------------------------------------------------
-- Page
--------------------------------------------------------------------------

-- Redraws every control and display from the draft.
--------------------------------------------------------------------------
-- Animated fill shape and companion background (December 14, 2026, as
-- on Resource Bars): a Nyx animated fill as the fill texture brings its
-- Nyx background, and the bar keeps the fill's 16:1 shape unless the
-- player chose to size it freely.
--------------------------------------------------------------------------

-- Returns true when the fill texture or background is an animated fill.
function Tab:UsesAnimatedFill()
    return AV.UsesAnimatedArt(self.draft, { "fillArt", "artLayer" })
end

-- Puts the fill texture's companion background in, unless the bar has a
-- background picture of its own.
function Tab:CompanionBackground()
    local d = self.draft
    local new = d and AV.CompanionBack(d.fillArt, d.artLayer)
    if not new then return false end
    d.artLayer = new
    if self.artDesigner and self.artDesigner.controls then UI.Refresh(self.artDesigner.controls) end
    return true
end

-- After the fill texture or background changed: a first animated fill
-- gives the bar the 16:1 shape (keeping its length).
function Tab:AnimShapeAfterArt(was)
    local d = self.draft
    if not d or was or not self:UsesAnimatedFill() then return end
    if not d.animShapeFree and not AV.HasAnimShape(d) then AV.FitAnimShape(d) end
    self:SyncAnimShape()
end

-- Keeps the size panel's ratio lock in step with the draft.
function Tab:SyncAnimShape()
    local st, d = self.sizePanel, self.draft
    if not (st and d) then return end
    if self:UsesAnimatedFill() and not d.animShapeFree then
        st.ratio = AV.AnimLockRatio(d)
        self.animRatioOn = true
    elseif self.animRatioOn then
        st.ratio = nil
        self.animRatioOn = nil
    end
    if st.keepShape then st.keepShape:Refresh() end
end

-- "Lock the ratio" with an animated fill: ticking brings back the 16:1
-- shape; unticking asks first. Returns true when it took over.
function Tab:AnimShapeLock(on, st)
    local d = self.draft
    if not (d and self:UsesAnimatedFill()) then return false end
    if on then
        d.animShapeFree = nil
        if not AV.HasAnimShape(d) then AV.FitAnimShape(d) end
        Changed()
        return true
    end
    AV.UI.Confirm("NYXSTUDIO_ANIM_SHAPE", AV.ANIM_SHAPE_QUESTION, "Size freely", function()
        local dd = Tab.draft
        if not dd then return end
        dd.animShapeFree = true
        Changed()
    end)
    return true
end

function Tab:RefreshAll()
    if not self.page or not self.draft then return end
    self:SyncAnimShape()
    UI.Refresh(self.controls)
    if self.hideBlizzard then self.hideBlizzard:Refresh() end
    if self.appliesTo then self.appliesTo:Refresh() end
    self:SyncLayout()
    self:SyncSpark()
    self:SyncColors()
    self:SyncModel()
    self:SyncArt()
    self:SyncAppearance()
    self:SyncInstant()
    self:DrawPreview()
    if self.previewButton then self.previewButton:SetEnabled(AC.CastBar.frame ~= nil and not AC.IsDeleted()) end
end

-- Shows sub-tab i.
function Tab:ShowSub(i)
    self.sub = i
    for j, frame in ipairs(self.subFrames) do frame:SetShown(j == i) end
    UI.CloseMenu()
    if i == Tab.SUB.layers and D() then self.layers:Sync() end
end

-- Creates the page.
function Tab:Build(page)
    self.page = page
    self.controls = {}
    self:ResetDraft()

    local heading = UI.Heading(page, "Cast Bar", "Your own casts.")
    -- The look being edited: Default is every character's; a spec's own
    -- look is that spec's on this character.
    self.appliesTo = AV.UI.AppliesTo(page, heading, function()
        local id = KeySpec(Tab.editKey)
        if not id then return "all your characters" end
        local names = {}
        for _, spec in ipairs(Ap().UsersOf(id)) do names[#names + 1] = spec.name end
        return (#names > 0 and table.concat(names, ", ") or "no spec yet") .. " on " .. AV.MyLabel()
    end)
    local on = C(UI.At(UI.Check(page, "Shown", Access("enabled")), page, EDIT_X, TOP_Y))
    UI.Tooltip(on, "Shown", "Shows your casts on this bar. Acts at once.")
    -- Hide Blizzard's: for the whole character, so it is saved in AC.db,
    -- not in the appearance being edited.
    local hide = UI.At(UI.Check(page, "Hide Blizzard's", function() return AC.HidesBlizzard() end,
        function(v) AC.SetHideBlizzard(v) end), page, EDIT_X + 90, TOP_Y)
    UI.Tooltip(hide, "Hide Blizzard's", "Hides the game's own player cast bar for this character while this bar is shown, so only one shows. Untick to bring it back from your next cast. Acts at once.")
    self.hideBlizzard = hide
    local test = UI.Button(page, 150, 22, "Preview a cast")
    test:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, TOP_Y + 2)
    test:SetScript("OnClick", function()
        if AC.CastBar.frame then AC.CastBar:PreviewCast(3) end
    end)
    UI.Tooltip(test, "Preview a cast", "Plays a 3 second sample cast on your bar, with its saved settings.")
    self.previewButton = test

    -- Its developer save buttons are in Presets... below.
    self.presetButtons = AV.UI.PresetButtons(page, {
        tool = "castbar",
        onLoad = function(p) Tab:LoadLook(p.look) end,
        snapshot = function() return Tab.draft and AV.SnapshotLook("castbar", Tab.draft) end,
    })
    self:BuildList(page)
    self:BuildPreview(page)

    local panel = UI.At(UI.Panel(page, EDIT_W, CONTENT_H), page, EDIT_X, CONTENT_Y)
    self.panel = panel
    self.subFrames = {}
    local builders = { "BuildPlace", "BuildFill", "BuildFrames", "BuildLayers", "BuildIcon", "BuildText", "BuildModel", "BuildCasting", "BuildInstant", "BuildShowWhen" }
    for i, fn in ipairs(builders) do
        local f = CreateFrame("Frame", nil, panel)
        f:SetAllPoints(panel)
        f:Hide()
        self.subFrames[i] = f
        self[fn](self, f)
    end
    self.subTabs = UI.At(UI.SubTabs(page, SUB_TABS, function(i) Tab:ShowSub(i) end, SUB_TAB_WIDTHS), page, EDIT_X, SUBTABS_Y)

    self.presetsMenu = AV.UI.PresetsMenu(page, {
        buttons = self.presetButtons,
        saveAs = function() Tab:AskSaveAsPreset() end,
        update = function() Tab:UpdateLoadedPreset() end,
        loaded = function() local n = Tab.loadedPreset; return n and Ap().GetNamed(n) ~= nil and n or nil end,
        import = function() Tab:OpenImport() end,
        export = function() Tab:OpenExport() end,
        choices = CopyChoices,
        pick = function(item) Tab:AskCopyFrom(item) end,
    })
    self.presetsMenu:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", 0, 2)
    self.saveNote = UI.Text(page, "Changes save as you go.", nil, UI.MUTED)
    self.saveNote:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", EDIT_X, 6)

    self.subTabs:Select(1)
    self:RefreshAll()
end

-- Runs each time the tab is shown: picks up saved changes unless the
-- draft has edits, editing the appearance the bar shows now. Undo
-- changes still goes back to the last Save.
function Tab:OnShow()
    if not self.dirty then
        self.editKey = Ap().ActiveKey()
        self.shownSpec = Ap().CurrentSpecID()
        self:ResetDraft(true)
    end
    self:RefreshAll()
end

--------------------------------------------------------------------------
-- Changes made outside the tab
-- Dragging the bar in Move mode, the Viewer's "Use for" and the ElvUI
-- look change the saved settings; the draft picks up the same change.
--------------------------------------------------------------------------

AC.onMoved = function(cfg)
    local d = Tab.draft
    if not d then return end
    d.point, d.relativePoint, d.x, d.y, d.xFrac, d.yFrac = cfg.point, cfg.relativePoint, cfg.x, cfg.y, cfg.xFrac, cfg.yFrac
    -- The draft's size only while it shows the appearance on screen.
    if (Tab.editKey or "default") == Ap().ActiveKey() then d.width, d.height = cfg.width, cfg.height end
    Tab:RefreshAll()
end

AC.onSavedChanged = function(part)
    local d, db = Tab.draft, AC.db
    if not d then return end
    if part == "model" then
        d.model = d.model or {}
        d.model.kind, d.model.id = db.model.kind, db.model.id
    elseif part == "art" then
        d.artLayer = UI.Copy(db.artLayer)
    end
    Tab:RefreshAll()
end

-- A bar was made or deleted, or a spec was put on another one, here or in
-- Move Mode. A deleted bar's page goes to the bar on screen.
AC.onBarsChanged = function()
    if not Tab.page then return end
    local id = KeySpec(Tab.editKey)
    if id and not Ap().HasBar(id) then Tab.editKey = Ap().ActiveKey() end
    Tab.dirty = false
    Tab:ResetDraft()
    Tab:RefreshAll()
end

AC.onElvUIChanged = function() Tab:RefreshAll() end

-- The active appearance changed (a spec change, or a save): the tab shows
-- it again unless the draft has edits.
AC.onAppearanceChanged = function()
    if not Tab.page then return end
    -- After a spec change the page follows to the new spec's bar, so nobody
    -- edits the spec they just left without knowing.
    local spec = Ap().CurrentSpecID()
    if spec ~= Tab.shownSpec then
        Tab.shownSpec = spec
        if Tab.dirty then Tab:ApplyLive() end
        if not Tab.dirty then Tab.editKey = Ap().ActiveKey() end
    end
    if not Tab.dirty then Tab:ResetDraft(true) end
    Tab:RefreshAll()
end

NS:RegisterTab("castbar", {
    build = function(page) Tab:Build(page) end,
    onShow = function() Tab:OnShow() end,
    onHide = function() UI.CloseMenu(); AV.ArtWindow:Close(true) end,
})
