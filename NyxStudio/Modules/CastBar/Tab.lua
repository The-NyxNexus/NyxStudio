-- NyxStudio/Modules/CastBar/Tab.lua
-- Last updated: December 6, 2026 10:04pm Pacific
--
-- The Cast Bar tab: the Appearance row (which appearance the tab edits,
-- Copy from, Import, Export), a live preview of the bar, then the
-- standard sub-tabs (Size & Position, Colors, Icon & Ring, Text & Spark,
-- Frame & Fill, 3D Model, Visibility) and the Cast Bar's own (Casting,
-- Instant Casts), and the save bar (Undo changes, Save, Save as New
-- Preset). Every control edits a draft copy of the saved settings with
-- the edited appearance's look, and each change shows on the bar at once
-- (Tab:QueueLive). Undo changes goes back to where editing started, or
-- the last Save. Save as New Preset keeps the draft's look under a name.

local ADDON_NAME, NS = ...
local AV = NS.AV
local UI = NS.UI
local AC = NS:Module("castbar")

local Tab = {}
AC.Tab = Tab

local PAGE_W = NS.PAGE_WIDTH or 788
local PAGE_H = NS.PAGE_HEIGHT or 588
-- The Appearance row sits under the heading; the preview, the sub-tabs
-- and their content follow it.
local APPEARANCE_Y = -32
local PREVIEW_Y = -62
local SUBTABS_Y = -138
local CONTENT_Y = -166
local CONTENT_H = PAGE_H - 166 - 32
-- The preview panel's height.
local PREVIEW_PANEL_H = 70

-- Where the left and right columns of a sub-tab start.
local LX, RX = 14, 410
local LEFT_W, RIGHT_W = 366, PAGE_W - RX - 14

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

local SUB_TABS = { "Size & Position", "Colors", "Icon & Ring", "Text & Spark", "Frame & Fill", "3D Model", "Visibility", "Casting", "Instant Casts" }
local SUB_TAB_WIDTHS = { 108, 58, 88, 94, 94, 74, 88, 64, 94 }
-- Each sub-tab's place in SUB_TABS.
Tab.SUB = { place = 1, colors = 2, icon = 3, text = 4, frame = 5, model = 6, showWhen = 7, casting = 8, instant = 9 }

-- The parts of the Frame & Fill sub-tab, chosen at its top.
local ART_PARTS = {
    { value = "frame", text = "Frame" },
    { value = "fill", text = "Fill texture" },
    { value = "background", text = "Background" },
    { value = "stages", text = "Stage textures" },
    { value = "backing", text = "Backing" },
}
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
    -- What Undo changes goes back to: the saved settings and the edited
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
        -- Saved: Undo changes now goes back to here.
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
-- attach target, lock and On are kept; Save Changes saves it, Revert
-- undoes it.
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

-- Undo changes: puts the bar and the edited appearance back as they were
-- when editing started (or at the last Save), keeping where the bar sits.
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

-- Where the bar sits; Undo changes leaves these as they are.
Tab.PLACE_FIELDS = { "point", "relativePoint", "x", "y", "anchorFrameName", "xFrac", "yFrac", "locked" }

--------------------------------------------------------------------------
-- Changes show at once
-- Each change writes the draft to the bar a moment later (several changes
-- in a row are written once): its look to the appearance being edited
-- and, for the appearance the bar shows, to the bar. Save does the same
-- and also loads a 3D model again a few times and makes it the point
-- Undo changes goes back to.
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
    local pv = UI.At(UI.Panel(page, PAGE_W, PREVIEW_PANEL_H), page, 0, PREVIEW_Y)
    UI.At(UI.Text(pv, "Live preview", nil, UI.MUTED), pv, 10, -8)

    -- group holds the icon and the bar so both can be centered together.
    local group = CreateFrame("Frame", nil, pv)
    group:SetPoint("CENTER", pv, "CENTER", 0, -6)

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
    p.barFrame:Apply(AV.ShownBorder(d), p.frame, (d.edgeSize or AV.BORDER_SIZE_DEFAULT) * scale, AV.BorderColor(d, AC.RingRGB(d)))
    -- The painted slab behind the bar, scaled with the preview.
    if AV.ApplyBarBacking then
        p.backingOwner = p.backingOwner or { frame = p.frame }
        local bk = type(d.backing) == "table" and d.backing or nil
        p.backingOwner.config = { backing = bk and { show = bk.show, nyx = bk.nyx, pad = (tonumber(bk.pad) or AV.BAR_BACKING_PAD_DEFAULT) * scale, tint = bk.tint } or nil }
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
    d.xFrac, d.yFrac = AV.DeriveFracOffset(x, y, target:GetWidth(), target:GetHeight())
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
        local center = d.growth == "CENTER"
        for _, b in ipairs(self.channelMode.buttons) do b:SetEnabled(center) end
        self.channelModeLabel:SetAlpha(center and 1 or UI.DISABLED_ALPHA)
        self.channelModeNote:SetShown(not center)
    end
end

--------------------------------------------------------------------------
-- Icon & Ring sub-tab
-- The shared Icon & Ring panel (Shared/Panels.lua): the icon and its ring
-- on the left, the border and the ring glow on the right, each with its
-- own color.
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
        keys = { show = "showIcon", shape = "iconShape", place = "iconPosition", ring = "showRing", ringArt = "ringArt", ringColor = "ringColor" },
        defaults = { shape = "ROUND", place = "MIDDLE", ringArt = "DEFAULT" },
        shapes = ICON_SHAPES, shapeW = 80, places = positions, placeW = 80,
        notes = { icon = "The icon and its ring keep one size and fit the bar's height." },
    }))
    self.glowPanel = AV.BuildIconRing(f, RX, -12, Opts({
        width = RIGHT_W,
        keys = { border = "showBorder", borderSize = "borderSize", borderColor = "borderColor",
            glow = "ringGlow", glowColor = "glowColor", glowMatch = "glowMatch" },
        defaults = { borderSize = 2, glow = "NONE" },
        borderMax = AC.BORDER_MAX,
    }))
    self.iconShape, self.iconPosition, self.ringArt = self.iconPanel.shape, self.iconPanel.place, self.iconPanel.ringArt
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
    }, function() return D().channelCenterMode or "OUT" end, function(v) D().channelCenterMode = v; Changed() end, 88))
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
    self.channelModeNote = UI.At(UI.Text(f, "Only when the bar fills Center out (Size & Position).", nil, UI.MUTED, LEFT_W - 230), f, LX + 222, -62)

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
    UI.Tooltip(shakeTest, "Test", "Shakes your bar once at this strength. Turn on Move mode or preview a cast to see it.")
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
    local textures = UI.At(UI.Button(f, 150, 22, "Stage textures..."), f, RX + 118, -176)
    textures:SetScript("OnClick", function()
        Tab.artPart = "stages"
        Tab.subTabs:Select(Tab.SUB.frame)
        Tab:SyncArt()
    end)
    UI.Tooltip(textures, "Stage textures", "A picture for each stage's part of the fill, on Frame & Fill.")
    self.stageTexturesButton = textures
    UI.At(UI.Text(f, "The stage colors come from a color scheme too (Colors).", nil, UI.MUTED, RIGHT_W), f, RX, -208)
end

--------------------------------------------------------------------------
-- Instant Casts sub-tab
-- Whether instant casts show and how, the kinds of spell never shown, and
-- your own list of hidden spells, with the instant casts shown lately to
-- hide in one click.
--------------------------------------------------------------------------

-- How many hidden spells the list shows at once.
local HIDDEN_ROWS = 9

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

    self.consumablesCheck = C(UI.At(UI.Check(f, "Show items you use (potions, trinkets)", Access("instantShowConsumables")), f, LX, -148))
    UI.Tooltip(self.consumablesCheck, "Show items you use", "Using a potion, healthstone, food, an on-use trinket or any other item with a use (in your bags or worn) shows it like an instant cast, with the item's name and icon, so you can see it went off.")

    UI.Section(f, "Never show", LX, -184, LEFT_W)
    self.hideMounts = C(UI.At(UI.Check(f, "Mounts", Access("instantHideMounts")), f, LX, -210))
    self.hideGeneral = C(UI.At(UI.Check(f, "General and racial spells", Access("instantHideGeneral")), f, LX, -236))
    UI.Tooltip(self.hideGeneral, "General and racial spells", "The spells on the first line of your spellbook: racials and the spells every class has.")
    self.hideOffGCD = C(UI.At(UI.Check(f, "Spells off the global cooldown", Access("instantHideOffGCD")), f, LX, -262))
    UI.Tooltip(self.hideOffGCD, "Spells off the global cooldown", "Spells that don't start the global cooldown, such as many defensives and movement spells. When the game hides the cooldown in combat a spell can't be told apart, so it shows.")
    self.hideGlide = C(UI.At(UI.Check(f, "Glide and Soar from jumping in the air", Access("instantHideGlide")), f, LX, -288))
    UI.Tooltip(self.hideGlide, "Glide and Soar", "Evokers and Demon Hunters glide when they jump again in the air, and Dracthyr can Soar; each counts as an instant cast.")
    UI.At(UI.Text(f, "Each instant cast is checked against these and your hidden spells. /studio castdebug says why one was skipped.", nil, UI.MUTED, LEFT_W), f, LX, -316)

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

    UI.Section(f, "Shown lately", RX + 380, -12, RIGHT_W - 380)
    UI.At(UI.Text(f, "Instant casts the bar showed. Hide one in a click.", nil, UI.MUTED, RIGHT_W - 380), f, RX + 380, -38)
    self.recentRows = {}
    for i = 1, AC.RECENT_INSTANTS do
        self.recentRows[i] = UI.At(SpellRow(f, RIGHT_W - 380, "Hide", function(id) Tab:SetSpellHidden(id, true) end), f, RX + 380, -86 - (i - 1) * 24)
    end
    self.recentEmpty = UI.At(UI.Text(f, "None yet this session.", nil, UI.MUTED), f, RX + 380, -90)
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

function Tab:BuildColors(f)
    local CX = 560
    UI.Section(f, "Bar", LX, -12, 430)
    UI.Row(f, -38, "Fill color", C(UI.Swatch(f, ColorAccess("fillColor"))))
    UI.Row(f, -66, "Blend into", C(UI.Swatch(f, ColorAccess("fillColor2"))))
    C(UI.At(UI.Check(f, "Blend into a second color", Access("fillBlend")), f, LX + 120, -94))
    UI.At(UI.Text(f, "Direction", nil, UI.LABEL), f, LX + 248, -70)
    local dir = C(UI.At(UI.Segment(f, GRADIENT_DIRS, function() return AC.GradientDir(D()) end, function(val)
        local d = D()
        d.fillGradientDir = (val ~= AC.GradientDir({ orientation = d.orientation })) and val or nil
        Changed()
    end, 72), f, LX + 304, -66))
    UI.Tooltip(dir, "Direction", "Which way the blend runs: Horizontal goes from the first color on the left to the second on the right; Vertical goes from the bottom to the top.")
    -- The background color is on Frame & Fill, Background (one place).
    local opacity = C(UI.Slider(f, 160, AC.FILL_OPACITY_MIN, 1, 0.05, function() return D().fillOpacity or 1 end,
        function(v) D().fillOpacity = v; Changed() end, function(v) return math.floor(v * 100 + 0.5) .. "%" end))
    UI.Row(f, -120, "Fill opacity", opacity, LX, 100)
    UI.Tooltip(opacity, "Fill opacity", "How solid the fill color is. Lower it to let the background, its art and the 3D model show through the fill.")
    UI.At(UI.Text(f, "Click a swatch to open the color picker; right-click for class color. Hex codes can be pasted too. The background color is on Frame & Fill, Background.", nil, UI.MUTED, 440), f, LX, -152)

    -- Cast states in the right column. The ring, border and glow colors
    -- are on Icon & Ring, the stage colors on Casting.
    UI.Section(f, "Cast states", CX, -12, PAGE_W - CX - 14)
    UI.Row(f, -38, "Can't interrupt", C(UI.Swatch(f, ColorAccess("notInterruptibleColor"))), CX, 100)
    UI.Row(f, -66, "Interrupted", C(UI.Swatch(f, ColorAccess("failColor"))), CX, 100)
    self.statesNote = UI.At(UI.Text(f, "Also shows when a cast fails.", nil, UI.MUTED, PAGE_W - CX - 14), f, CX, -90)

    UI.Section(f, "Color schemes", LX, -240, PAGE_W - 28)
    UI.At(UI.Text(f, "Sets the fill colors, the ring color and the empowered stage colors.", nil, UI.MUTED, 610), f, LX, -264)
    self.customNote = UI.Text(f, "Custom colors", nil, UI.GOLD)
    self.customNote:SetPoint("TOPRIGHT", f, "TOPRIGHT", -14, -264)
    self.chips = UI.PresetGrid(f, LX, -284, 8, function(preset) Tab:UsePreset(preset) end)
    NS.OnColorSchemesChanged(function() if Tab.draft then Tab:SyncColors() end end)
    self.schemeButtons = UI.SchemeButtons(f, 640, -260,
        function()
            local d = D()
            return d.fillColor, d.fillBlend and d.fillColor2 or d.fillColor, d.ringColor,
                { d.stageColor1, d.stageColor2, d.stageColor3, d.stageColor4 }
        end,
        function() return Tab:PresetName() end)
end

-- Highlights the chosen preset chip, or shows the Custom note.
function Tab:SyncColors()
    local name = self:PresetName()
    self.chips:Refresh(name)
    self.customNote:SetShown(name == "Custom")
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
local MODEL_BOX_W, MODEL_BOX_H = 372, 260
local MODEL_RX = LX + MODEL_BOX_W + 12
local MODEL_RW = PAGE_W - MODEL_RX - 14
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
    local holder = CreateFrame("Frame", nil, f)
    holder:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -40)
    holder:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
    self.framePanel = holder
    self.framePicker = AV.UI.BorderPicker(holder, {
        x = LX, y = -4, w = PAGE_W - 2 * LX, h = CONTENT_H - 52,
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
        matchLabel = "Match the ring color", matchWhat = "the ring color",
        changed = Changed,
    })
end

-- Builds the Frame & Fill sub-tab: one part at a time, chosen at its top.
function Tab:BuildArt(f)
    self.artPart = "frame"
    self.artChooser = UI.Segment(f, ART_PARTS, function() return Tab.artPart end,
        function(v) Tab.artPart = v; Tab:SyncArt() end, 110)
    UI.Row(f, -12, "Editing", self.artChooser, LX, 80)
    UI.Tooltip(self.artChooser, "Editing", "Frame: the frame round the bar. Fill texture: a picture over the fill (it can stay whole or be uncovered as the cast fills). Background: a picture under everything. Stage textures: a picture for each empowered stage. Backing: a painted slab behind the whole bar." .. (AV.HasNyxFills() and " The pictures can be Nyx fills." or ""))
    self:BuildFrames(f)
    -- The bar as a picture for it is made: lying down. A vertical bar's
    -- picture is turned to run along it when drawn (AV.ArtForBar).
    local function Target()
        local d = D()
        local w, h = d.width, d.height
        if AV.IsVerticalBar(d) then w, h = h, w end
        return { name = "Cast Bar", width = w, height = h, bar = true }
    end
    self.fillArtDesigner = AV.UI.ArtDesigner(f, {
        get = function() return D().fillArt end,
        set = function(a) D().fillArt = a end,
        changed = Changed,
        defaults = function() return AV.CreateDefaultArtLayerConfig() end,
        target = Target,
        x = LX, y = -44, w = PAGE_W - 2 * LX, h = CONTENT_H - 52,
        columns = 5, rows = 2,
        look = true, blends = ART_BLENDS, defaultBlend = "BLEND",
        forgetOnRemove = true,
        extra = function(v, y)
            Tab.fillArtSeg = C(UI.Segment(v, FILL_ART_MODES, function() return D().fillArtFill or "NONE" end,
                function(val) D().fillArtFill = (val == "REVEAL") and "REVEAL" or nil; Changed() end, 90))
            UI.Row(v, y, "Fill", Tab.fillArtSeg, 0, 110)
            UI.Tooltip(Tab.fillArtSeg, "Fill", "Static: the texture always shows whole. Reveal: more of it shows as the cast fills, the same as a 3D model set to Reveal.")
            return y - 30
        end,
        note = "Drawn over the fill color and the 3D model." .. (AV.HasNyxFills() and " The Nyx Fills category has fills painted for bars." or ""),
    })
    -- Background: the plain color (also on Colors) above the picture.
    self.bgColorRow = CreateFrame("Frame", nil, f)
    self.bgColorRow:SetSize(PAGE_W - 2 * LX, 24)
    self.bgColorRow:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -44)
    local bgGet, bgSet = ColorAccess("bgColor")
    self.bgColorRow.swatch = C(UI.Swatch(self.bgColorRow, bgGet, bgSet, true))
    self.bgSwatch = self.bgColorRow.swatch
    UI.Row(self.bgColorRow, 0, "Background color", self.bgColorRow.swatch, LX, 130)
    UI.Tooltip(self.bgColorRow.swatch.swatch, "Background color", "The plain color behind the bar, with its opacity. A picture chosen below is drawn over it.")
    self.artDesigner = AV.UI.ArtDesigner(f, {
        get = function() return D().artLayer end,
        set = function(a) D().artLayer = a end,
        changed = Changed,
        defaults = function() return AV.CreateDefaultArtLayerConfig() end,
        target = Target,
        x = LX, y = -74, w = PAGE_W - 2 * LX, h = CONTENT_H - 82,
        columns = 5, rows = 2,
        look = true, blends = ART_BLENDS, defaultBlend = "BLEND",
        forgetOnRemove = true,
        note = "Drawn under the fill and the 3D model, over the background color. No picture: the background color alone." .. (AV.HasNyxFills() and " The Nyx fills work here too." or ""),
    })
    self:BuildStageArt(f)
    self.backingPanel = AV.UI.BarBackingPanel(f, {
        x = LX, y = -48, w = PAGE_W - 2 * LX, noun = "cast bar",
        get = function() return D().backing end,
        set = function(b) D().backing = b end,
        changed = Changed,
        vertical = function() return D().orientation == "VERTICAL" end,
    })
end

-- The "Stage textures" part: a picture for each empowered stage, drawn
-- over that stage's part of the fill. One designer edits the stage chosen
-- at the top.
function Tab:BuildStageArt(f)
    local panel = CreateFrame("Frame", nil, f)
    panel:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -40)
    panel:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
    self.stageArtPanel = panel
    self.stageSel = 1
    self.stageSeg = C(UI.Segment(panel, STAGE_CHOICES, function() return Tab.stageSel end, function(v)
        Tab.stageSel = v
        Tab.stageArtDesigner:Load()
        Tab:SyncStageArt()
    end, 70))
    UI.Row(panel, -4, "Stage", self.stageSeg, LX, 80)
    UI.Tooltip(self.stageSeg, "Stage", "On an empowered cast (Fire Breath, Eternity Surge), each stage's part of the bar can show its own picture over its stage color. Pick the stage, then its picture below. A picture lines up from one part to the next.")
    local preview = UI.At(UI.Button(panel, 110, 22, "Preview"), panel, LX + 80 + 4 * 72 + 12, -4)
    preview:SetScript("OnClick", function()
        if AC.CastBar.frame then AC.CastBar:PreviewCast(3, false, true) end
    end)
    UI.Tooltip(preview, "Preview", "Plays a 3 second sample empowered cast on your bar, with its saved settings.")
    self.stageArtPreview = preview
    local function Key() return "stageArt" .. (Tab.stageSel or 1) end
    self.stageArtDesigner = AV.UI.ArtDesigner(panel, {
        get = function() return D()[Key()] end,
        set = function(a) D()[Key()] = a end,
        changed = Changed,
        defaults = function() return AV.CreateDefaultArtLayerConfig() end,
        target = function()
            local d = D()
            return { name = "Cast Bar", width = d.width, height = d.height, bar = true }
        end,
        x = LX, y = -34, w = PAGE_W - 2 * LX, h = CONTENT_H - 82,
        columns = 5, rows = 2,
        look = true, blends = ART_BLENDS, defaultBlend = "BLEND",
        forgetOnRemove = true,
        note = "Drawn over this stage's part of the fill, on its stage color. The picture is spread over the whole bar, so each stage shows its own stretch of it.",
    })
end

-- Shows the chosen stage in the Stage buttons.
function Tab:SyncStageArt()
    if self.stageSeg then self.stageSeg:Refresh() end
end

-- Redraws the Frame & Fill sub-tab, showing the part chosen at its top.
function Tab:SyncArt()
    self.artChooser:Refresh()
    self.framePanel:SetShown(self.artPart == "frame")
    self.fillArtDesigner:SetShown(self.artPart == "fill")
    self.artDesigner:SetShown(self.artPart == "background")
    self.bgColorRow:SetShown(self.artPart == "background")
    if self.stageArtPanel then self.stageArtPanel:SetShown(self.artPart == "stages") end
    if self.backingPanel then
        self.backingPanel:SetShown(self.artPart == "backing")
        self.backingPanel:Sync()
    end
    self:SyncStageArt()
    if self.stageArtDesigner then self.stageArtDesigner:Sync() end
    self.framePicker:Sync()
    self.fillArtDesigner:Sync()
    self.artDesigner:Sync()
end

--------------------------------------------------------------------------
-- Visibility sub-tab
-- The shared Visibility panel (Shared/ShowWhen.lua). Its rules belong to
-- the bar, not to an appearance, so they are the same on every spec's
-- appearance.
--------------------------------------------------------------------------

function Tab:BuildShowWhen(f)
    self.showWhen = AV.BuildShowWhen(f, LX, -14, { getCfg = D, changed = function() Changed() end, width = PAGE_W - 2 * LX, noun = "bar" })
    C(self.showWhen)
end

--------------------------------------------------------------------------
-- Appearance row
-- Picks which appearance the tabs below edit: Default (shared by every
-- character on the account) or one of this character's specs. Copy
-- from... puts any saved appearance on the account, or a built-in
-- preset, into the draft; Import... and Export... read and write a text
-- string. Use Default instead removes a spec's own appearance (it asks
-- first). Switching appearances with edits not applied asks first.
--------------------------------------------------------------------------

local DIALOG_SWITCH = "NYXSTUDIO_CASTBAR_SWITCH_APPEARANCE"
local DIALOG_USE_DEFAULT = "NYXSTUDIO_CASTBAR_USE_DEFAULT"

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

-- Returns a spec's name with its icon for menus.
local function SpecLabel(spec)
    if spec.icon then return ("|T%s:14:14:0:0|t %s"):format(tostring(spec.icon), spec.name) end
    return spec.name
end

-- Returns the Appearance menu: Default, then this character's specs.
local function AppearanceChoices()
    local list = { { value = "default", text = "Default (all characters)" } }
    for _, spec in ipairs(Ap().CharEntry().specs or {}) do
        local own = Ap().HasOwn(spec.id)
        list[#list + 1] = { value = "spec:" .. spec.id, text = SpecLabel(spec) .. (own and "" or "  |cff888888uses Default|r") }
    end
    return list
end

-- Returns the spec ID of an appearance key, or nil for Default.
local function KeySpec(key)
    return type(key) == "string" and tonumber(key:match("^spec:(%d+)$")) or nil
end

-- Edits another appearance, asking first when the draft has edits.
function Tab:SelectAppearance(key)
    if key == self.editKey then return end
    local function switch()
        self.editKey = key
        self.loadedPreset = nil
        if self.presetButtons then self.presetButtons:SetLastLoaded(nil) end
        self:ResetDraft()
        self:RefreshAll()
    end
    if self.dirty then
        Confirm(DIALOG_SWITCH, "Your changes to this appearance are not saved yet. Switch and lose them?", "Switch", switch)
    else
        switch()
    end
end

-- The Load a preset... choice that opens the window for deleting saved
-- presets.
local DELETE_PRESETS = "DELETE_PRESETS"

-- Returns the Load a preset... menu: the player's saved presets, every
-- appearance on the account and the built-in presets, each labeled with
-- where it comes from; then, when there are saved presets, the choice
-- that opens the window for deleting them.
local function CopyChoices()
    local list = {}
    local saved = false
    for _, item in ipairs(Ap().ListAll()) do
        local where = item.group == "Shared" and "" or ("|cff888888" .. item.group .. ":|r ")
        local text = where .. (item.icon and ("|T" .. tostring(item.icon) .. ":14:14:0:0|t ") or "") .. item.text
        list[#list + 1] = { value = item, text = text }
        if item.group == Ap().NAMED_GROUP then saved = true end
    end
    if #list == 0 then list[1] = { value = false, text = "Nothing saved yet" } end
    if saved then list[#list + 1] = { value = DELETE_PRESETS, text = "|cff888888Delete a saved preset...|r" } end
    return list
end

-- Puts a Load a preset... choice into the draft, or opens the window for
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

-- Remembers which of the player's presets the editor came from (name, or
-- nil), so Update Preset can save over it; shows Update Preset.
function Tab:SetLoadedPreset(name)
    self.loadedPreset = name
    self:SyncUpdatePreset()
end

-- Shows Update Preset while a preset of the player's is loaded and still
-- saved.
function Tab:SyncUpdatePreset()
    if not self.applyBar then return end
    local name = self.loadedPreset
    self.applyBar:SetUpdateShown(name ~= nil and Ap().GetNamed(name) ~= nil, name)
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
-- the typed name (Appearances.lua), where Load a preset... offers it to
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
        if saved then NS.Print("saved the cast bar preset \"" .. saved .. "\". Find it under Load a preset...") end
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
        note = "Keeps the cast bar in the editor under this name, for any character to load from Load a preset... Where the bar sits is not part of it.",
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
                -- Update Preset goes when its preset is deleted.
                Tab:SyncUpdatePreset()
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
    f.note:SetText("Paste a NyxStudio cast bar string, then click Import. It shows on your bar at once; Undo changes takes it back off.")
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

-- Builds the Appearance row under the heading.
function Tab:BuildAppearanceRow(page)
    local lbl = UI.At(UI.Text(page, "Appearance", nil, UI.GOLD), page, 0, APPEARANCE_Y - 4)
    local pick = UI.Dropdown(page, 174, AppearanceChoices, function() return Tab.editKey end,
        function(v) Tab:SelectAppearance(v) end)
    pick:SetPoint("LEFT", lbl, "RIGHT", 10, 0)
    UI.Tooltip(pick, "Appearance", "Which appearance the tabs below change. Default is shared by every character on your account. A spec can have its own appearance; the bar switches to it whenever you are in that spec. Changing a spec that uses Default gives that spec its own appearance. Where the bar sits is the same for every appearance.")
    self.appearancePick = pick

    local copy = UI.Dropdown(page, 150, CopyChoices, function() return nil end, function(item) Tab:CopyFrom(item) end, { maxRows = 14, menuWidth = 240 })
    copy:SetPoint("LEFT", pick, "RIGHT", 8, 0)
    function copy:Refresh() self.text:SetText("Load a preset...") end
    copy:Refresh()
    UI.Tooltip(copy, "Load a preset", "Puts a saved cast bar into the editor: one of your presets, Default, any spec's appearance on any of your characters, or a built-in preset. It shows on your bar at once (Undo changes takes it back), and the copy is its own from then on.")
    self.copyFrom = copy

    local imp = UI.Button(page, 64, 20, "Import...")
    imp:SetPoint("LEFT", copy, "RIGHT", 6, 0)
    imp:SetScript("OnClick", function() Tab:OpenImport() end)
    UI.Tooltip(imp, "Import", "Paste a cast bar string someone shared. It shows on your bar at once; Undo changes takes it back off.")
    local exp = UI.Button(page, 64, 20, "Export...")
    exp:SetPoint("LEFT", imp, "RIGHT", 6, 0)
    exp:SetScript("OnClick", function() Tab:OpenExport() end)
    UI.Tooltip(exp, "Export", "Makes a text string of the appearance in the editor, to share or keep.")
    self.importButton, self.exportButton = imp, exp

    local useDefault = UI.Button(page, 128, 20, "Use Default instead")
    useDefault:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, APPEARANCE_Y)
    useDefault:SetScript("OnClick", function()
        local specID = KeySpec(Tab.editKey)
        if not specID then return end
        Confirm(DIALOG_USE_DEFAULT, "Remove this spec's own appearance? It will use Default again. This can't be undone.", "Use Default", function()
            Ap().UseDefault(specID)
            Tab.dirty = false
            Tab:ResetDraft()
            Tab:RefreshAll()
        end)
    end)
    UI.Tooltip(useDefault, "Use Default instead", "Removes this spec's own appearance, so the spec uses Default again. Asks first.")
    self.useDefaultButton = useDefault

    self.appearanceNote = UI.Text(page, "", nil, UI.MUTED)
    self.appearanceNote:SetPoint("LEFT", exp, "RIGHT", 10, 0)
    self.appearanceNote:SetJustifyH("LEFT")
    self.appearanceNote:SetWordWrap(false)
end

-- Redraws the Appearance row for the appearance being edited.
function Tab:SyncAppearance()
    if not self.appearancePick then return end
    self.appearancePick:Refresh()
    local specID = KeySpec(self.editKey)
    local own = specID and Ap().HasOwn(specID)
    self.useDefaultButton:SetShown(own and true or false)
    local note
    if not specID then
        note = ("Shared: %d specs"):format(Ap().CountUsingDefault())
    elseif own then
        note = "Spec's own"
    else
        note = "Uses Default"
    end
    self.appearanceNote:SetText(note)
end

--------------------------------------------------------------------------
-- Page
--------------------------------------------------------------------------

-- Redraws every control and display from the draft.
function Tab:RefreshAll()
    if not self.page or not self.draft then return end
    UI.Refresh(self.controls)
    if self.hideBlizzard then self.hideBlizzard:Refresh() end
    if self.appliesTo then self.appliesTo:Refresh() end
    self:SyncLayout()
    self:SyncSpark()
    self:SyncColors()
    self:SyncModel()
    self:SyncArt()
    self:SyncAppearance()
    self:SyncUpdatePreset()
    self:SyncInstant()
    self:DrawPreview()
    if self.previewButton then self.previewButton:SetEnabled(AC.CastBar.frame ~= nil) end
end

-- Shows sub-tab i.
function Tab:ShowSub(i)
    self.sub = i
    for j, frame in ipairs(self.subFrames) do frame:SetShown(j == i) end
    UI.CloseMenu()
end

-- Creates the page.
function Tab:Build(page)
    self.page = page
    self.controls = {}
    self:ResetDraft()

    local heading = UI.Heading(page, "Cast Bar", "One player cast bar.")
    -- The look being edited: Default is every character's; a spec's own
    -- look is that spec's on this character.
    self.appliesTo = AV.UI.AppliesTo(page, heading, function()
        local key = Tab.editKey or "default"
        local specID = tonumber(tostring(key):match("^spec:(%d+)$"))
        if not specID then return "all your characters" end
        local name = GetSpecializationInfoByID and select(2, GetSpecializationInfoByID(specID))
        return (name or "this spec") .. " on this character"
    end)
    self.appliesTo.limit = function() return Tab.presetButtons and Tab.presetButtons.dev end
    local on = C(UI.At(UI.Check(page, "Shown", Access("enabled")), page, PAGE_W - 220, -4))
    UI.Tooltip(on, "Shown", "Shows your casts on this bar. Acts at once.")
    -- Hide Blizzard's: for the whole character, so it is saved in AC.db,
    -- not in the appearance being edited.
    local hide = UI.At(UI.Check(page, "Hide Blizzard's", function() return AC.HidesBlizzard() end,
        function(v) AC.SetHideBlizzard(v) end), page, PAGE_W - 345, -4)
    UI.Tooltip(hide, "Hide Blizzard's", "Hides the game's own player cast bar for this character while this bar is shown, so only one shows. Untick to bring it back from your next cast. Acts at once.")
    self.hideBlizzard = hide
    local test = UI.Button(page, 150, 22, "Preview a cast")
    test:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, -2)
    test:SetScript("OnClick", function()
        if AC.CastBar.frame then AC.CastBar:PreviewCast(3) end
    end)
    UI.Tooltip(test, "Preview a cast", "Plays a 3 second sample cast on your bar, with its saved settings.")
    self.previewButton = test

    -- The developer save button (developer mode only) sits left of Hide
    -- Blizzard's.
    -- Built-in presets are offered under Copy from..., so the "Load a
    -- preset..." menu is not shown.
    self.presetButtons = AV.UI.PresetButtons(page, {
        tool = "castbar",
        onLoad = function(p) Tab:LoadLook(p.look) end,
        snapshot = function() return Tab.draft and AV.SnapshotLook("castbar", Tab.draft) end,
    })
    self.presetButtons.load:Hide()
    self.presetButtons.load.Show = function() end
    self.presetButtons.load.SetShown = function() end
    self:BuildAppearanceRow(page)
    -- The developer save button sits on the Appearance row, left of Use
    -- Default instead, so the heading row keeps room for Applies to.
    self.presetButtons.dev:ClearAllPoints()
    self.presetButtons.dev:SetPoint("RIGHT", self.useDefaultButton, "LEFT", -8, 0)

    self:BuildPreview(page)

    local panel = UI.At(UI.Panel(page, PAGE_W, CONTENT_H), page, 0, CONTENT_Y)
    self.panel = panel
    self.subFrames = {}
    local builders = { "BuildPlace", "BuildColors", "BuildIcon", "BuildText", "BuildArt", "BuildModel", "BuildShowWhen", "BuildCasting", "BuildInstant" }
    for i, fn in ipairs(builders) do
        local f = CreateFrame("Frame", nil, panel)
        f:SetAllPoints(panel)
        f:Hide()
        self.subFrames[i] = f
        self[fn](self, f)
    end
    self.subTabs = UI.At(UI.SubTabs(page, SUB_TABS, function(i) Tab:ShowSub(i) end, SUB_TAB_WIDTHS), page, 0, SUBTABS_Y)

    -- The save bar: Revert, Save Changes, Save as New Preset.
    local bar = UI.ApplyBar(page, PAGE_W, "Changes show at once; Save also reloads a model.",
        function() Tab:Apply() end, function() Tab:Revert() end, function() Tab:AskSaveAsPreset() end,
        function() Tab:UpdateLoadedPreset() end)
    bar:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", 0, 0)
    UI.Tooltip(bar.saveAs, "Save as New Preset", "Keeps the cast bar in the editor under a name you choose, to load later on any character. It does not change your bar.")
    -- Changes show at once; Save stays, to load a 3D model again.
    bar:SetInstant(true)
    UI.Tooltip(bar.apply, "Save", "Changes already show at once. Save also loads the bar's 3D model again a few times, for a model that does not show, and makes this the point Undo changes goes back to.")
    UI.Tooltip(bar.revert, "Undo changes", "Puts the cast bar back as it was at your last Save, or when you first edited this appearance this session. Closing the window does not change that. Where the bar sits stays.")
    UI.Tooltip(bar.update, "Update Preset", "Saves the cast bar in the editor over the preset of yours you loaded or saved last, instead of making a second copy. It does not change your bar.")
    self.applyBar = bar

    self.subTabs:Select(1)
    self:RefreshAll()
end

-- Runs each time the tab is shown: picks up saved changes unless the
-- draft has edits, editing the appearance the bar shows now. Undo
-- changes still goes back to the last Save.
function Tab:OnShow()
    if not self.dirty then
        self.editKey = Ap().ActiveKey()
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

AC.onElvUIChanged = function() Tab:RefreshAll() end

-- The active appearance changed (a spec change, or a save): the tab shows
-- it again unless the draft has edits.
AC.onAppearanceChanged = function()
    if not Tab.page then return end
    if not Tab.dirty then Tab:ResetDraft(true) end
    Tab:RefreshAll()
end

NS:RegisterTab("castbar", {
    build = function(page) Tab:Build(page) end,
    onShow = function() Tab:OnShow() end,
    onHide = function() UI.CloseMenu() end,
})
