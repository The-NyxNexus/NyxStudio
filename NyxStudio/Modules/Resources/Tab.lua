-- NyxStudio/Modules/Resources/Tab.lua
-- Last updated: December 6, 2026 10:04pm Pacific
--
-- The Resource Bars tab: the list of bars on the left and an editor for
-- the chosen bar on the right, with sub-tabs in the order every tool
-- uses: Basics, Size & Position, Colors, Icon & Ring, Text & Spark, Frame
-- & Fill, 3D Model and Visibility. Edits go to a draft copy of the bar's
-- settings, which is written to the bar a moment after each change
-- (Tab:QueueLive); Undo changes puts the bar back as it was when it was
-- chosen.

local ADDON_NAME, NS = ...
local AV = NS.AV
local UI = NS.UI
local AR = NS:Module("resources")

local Tab = {}
AR.Tab = Tab

-- Returns a table as text with its keys in order (UI.Serialize).
AR.Serialize = UI.Serialize

--------------------------------------------------------------------------
-- Layout
--------------------------------------------------------------------------

local PAGE_W = NS.PAGE_WIDTH or 788
local PAGE_H = NS.PAGE_HEIGHT or 588
local LIST_W = 260
local EDIT_X = 272
local EDIT_W = PAGE_W - EDIT_X
local PANEL_H = PAGE_H - 124 - 32
local INNER_W = EDIT_W - 28
local ROW_STEP = 28
-- How far a group's bars are indented under its row in the list.
local GROUP_INDENT = 14
local LIST_TOP = 32

-- The live preview box, right of the Name, Shown and Locked row.
local LIVE_X, LIVE_Y, LIVE_W, LIVE_H = EDIT_X + 356, -30, EDIT_W - 356, 60

-- The sub-tabs, in the order every tool uses.
local SUB_TABS = { "Basics", "Size & Position", "Colors", "Icon & Ring", "Text & Spark", "Frame & Fill", "3D Model", "Visibility", "Group" }
local SUB_WIDTHS = { 60, 108, 60, 90, 94, 96, 80, 80, 60 }
Tab.SUB = { basics = 1, place = 2, colors = 3, icon = 4, text = 5, frame = 6, model = 7, showWhen = 8, group = 9 }
-- The two columns the shared panels sit in.
local COL_LX, COL_LW = 14, 360
local COL_RX = COL_LX + COL_LW + 20
local COL_RW = INNER_W - COL_LW - 20
-- The Icon & Ring sub-tab's sample: the box, the sample bar's length, and
-- the room the badge and its ring have at an end of the bar.
local BADGE_BOX_W, BADGE_BOX_H = 142, 124
local BADGE_SAMPLE_LENGTH = 76
local BADGE_SAMPLE_ROOM = 30

--------------------------------------------------------------------------
-- Choices
--------------------------------------------------------------------------

local SPARK_CHOICES = {
    { value = "ALWAYS", text = "Always" },
    { value = "NEVER", text = "Never" },
    { value = "FULL_ONLY", text = "Only when full" },
    { value = "EMPTY_ONLY", text = "Only when empty" },
    { value = "HIDE_EMPTY", text = "Hide when empty" },
}

local SPARK_SIZE_CHOICES = {
    { value = "REGULAR", text = "Regular" },
    { value = "LARGE", text = "Large" },
}

local ORIENTATION_CHOICES = {
    { value = "HORIZONTAL", text = "Horizontal" },
    { value = "VERTICAL", text = "Vertical" },
}

-- Growth choices; their wording follows the orientation.
local GROWTH_CHOICES = {
    { value = "FORWARD", text = "Left to right" },
    { value = "REVERSE", text = "Right to left" },
    { value = "CENTER", text = "Center out" },
}
local GROWTH_TEXT = {
    HORIZONTAL = { FORWARD = "Left to right", REVERSE = "Right to left", CENTER = "Center out" },
    VERTICAL = { FORWARD = "Bottom to top", REVERSE = "Top to bottom", CENTER = "Center out" },
}

local GRADIENT_DIRS = { { value = "HORIZONTAL", text = "Horizontal" }, { value = "VERTICAL", text = "Vertical" } }
local FILL_MODE_CHOICES = {
    { value = "NONE", text = "Static" },
    { value = "REVEAL", text = "Reveal" },
}

local BADGE_SHAPE_CHOICES = {
    { value = "ROUND", text = "Round" },
    { value = "SQUARE", text = "Square" },
    { value = "TEXT", text = "Text only" },
}
-- The least and most a bar's width and height can be set to.
local SIZE_LIMITS = { minW = 10, maxW = 1000, minH = 4, maxH = 400 }
local BADGE_VISIBLE_CHOICES = {
    { value = "ALWAYS", text = "Always" },
    { value = "BELOW", text = "Below a percent" },
    { value = "ABOVE", text = "Above a percent" },
}
local BADGE_INSIDE_CHOICES = {
    { value = "PLAIN", text = "Plain" },
    { value = "ICON", text = "Resource icon" },
    { value = "CLASS", text = "Class icon" },
    { value = "HERO", text = "Hero talent" },
}
local BADGE_PLACE_CHOICES = {
    { value = "START", text = "Start" },
    { value = "MIDDLE", text = "Middle" },
    { value = "END", text = "End" },
}
local BADGE_TEXT_CHOICES = {
    { value = "PERCENT", text = "Percent" },
    { value = "VALUE", text = "Amount" },
    { value = "NONE", text = "Nothing" },
}
local BADGE_SIZE_CHOICES = {
    { value = "SMALL", text = "Small" },
    { value = "MEDIUM", text = "Medium" },
    { value = "LARGE", text = "Large" },
}

--------------------------------------------------------------------------
-- State
-- Tab.selectedId is the chosen bar; Tab.draft is the copy being edited.
--------------------------------------------------------------------------

Tab.controls = {}  -- every control that reads the draft
Tab.subTab = 1
Tab.listOffset = 0

-- Returns the first live bar that is the Resource Bars tab's own (not a
-- Pip Studio group), or nil.
local function FirstOwnBar()
    for _, bar in ipairs(AR.BarManager and AR.BarManager:GetOrderedBars() or {}) do
        if not AR.IsPipGroup(bar.config) then return bar end
    end
    return nil
end

-- Returns the chosen bar's saved settings, or nil.
local function SavedConfig()
    return Tab.selectedId and AR.db and AR.db.bars[Tab.selectedId] or nil
end

-- Stands in for the draft while no bar is chosen, so controls built
-- before a choice have something to read.
local placeholder

-- Returns the draft, or the stand-in when no bar is chosen.
local function D()
    if Tab.draft then return Tab.draft end
    if not placeholder then
        placeholder = AR.FillConfigDefaults({
            id = 0, name = "", resource = "MANA", width = 200, height = 22,
            point = "CENTER", relativePoint = "CENTER", x = 0, y = 0,
        })
    end
    return placeholder
end

-- Adds a control to the list refreshed when the draft is loaded.
local function Track(c)
    table.insert(Tab.controls, c)
    return c
end

-- Tracks a control and places it on a row with a gray label. Returns the
-- control and the label.
local function RowC(c, y, label, control, x, lw)
    Track(control)
    return control, UI.Row(c, y, label, control, x, lw)
end

-- Returns a copy of a color with an alpha.
local function Color4(c, a)
    c = c or {}
    return { c[1] or 1, c[2] or 1, c[3] or 1, a or c[4] or 1 }
end

--------------------------------------------------------------------------
-- Draft
--------------------------------------------------------------------------

-- Puts a preset's look (AV.LOOK_FIELDS.resources) into the chosen bar's
-- draft. Its name, resource, place, attach target, lock and Shown are
-- kept; it is written to the bar at once, Undo changes undoes it.
function Tab:LoadLook(look)
    local d = self.draft
    if not d then return end
    AV.ApplyLook("resources", d, look)
    AR.FillConfigDefaults(d)
    for _, e in ipairs(self.artEditors or {}) do e:Load() end
    self:RefreshAll()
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
    self.applyBar:SetUpdateShown(name ~= nil and AV.UserPresets("resources")[name] ~= nil, name)
end
-- A preset deleted (or saved) from the preset windows updates the button.
if AV.OnUserPresetsChanged then AV.OnUserPresetsChanged(function() Tab:SyncUpdatePreset() end) end

-- Saves the draft over the loaded preset of the player's.
function Tab:UpdateLoadedPreset()
    local name = self.loadedPreset
    if not name or not self.draft or not AV.UserPresets("resources")[name] then return end
    local saved = AV.SaveUserPreset("resources", name, AV.SnapshotLook("resources", self.draft))
    if saved then NS.Print("updated the preset \"" .. saved .. "\".") end
end

-- Loads the chosen bar's saved settings into a fresh draft and redraws
-- every control.
function Tab:LoadDraft()
    local cfg = SavedConfig()
    if not cfg then
        self.draft = nil
        return
    end
    self.draft = AR.FillConfigDefaults(UI.Copy(cfg))
    for _, e in ipairs(self.artEditors or {}) do e:Load() end
    if self.md then self.md.newPick = nil end
    self:RefreshAll()
end

-- Redraws every control from the draft.
function Tab:RefreshAll()
    if not self.draft then return end
    UI.Refresh(self.controls)
    for _, e in ipairs(self.artEditors or {}) do UI.Refresh(e.controls) end
    self:SyncUpdatePreset()
    self:RefreshDynamic()
end

-- Redraws the parts that depend on several settings at once: notes,
-- labels, the previews, the presets and the Frame & Fill sub-tab.
function Tab:RefreshDynamic()
    local d = self.draft
    if not d or not self.built then return end
    local width = d.width
    AV.FixBorderSettings(d)
    if d.width ~= width then UI.Refresh(self.controls) end
    self:RefreshBasics()
    self:RefreshPlace()
    self:RefreshColors()
    self:RefreshModel()
    for _, e in ipairs(self.artEditors) do e:RefreshState() end
    self:RefreshArtTab()
    self:RefreshPipTab()
    self:RefreshBadge()
    self:RefreshLivePreview()
end

-- Commits a value still being typed: the text box that has the keyboard
-- loses it, and its text goes into the draft as if Enter was pressed.
function Tab:CommitTyping()
    if type(GetCurrentKeyBoardFocus) ~= "function" then return end
    local box = GetCurrentKeyBoardFocus()
    if not box or not box.ClearFocus then return end
    local onLost = box.GetScript and box:GetScript("OnEditFocusLost")
    box:ClearFocus()
    -- The box's own commit ignores a second call, so this is safe where
    -- ClearFocus already ran it.
    if onLost then onLost(box) end
end

-- Writes the draft into the saved settings and redraws the bar. A value
-- still being typed is committed first. A model loaded by file ID that
-- is new to this bar is confirmed first.
function Tab:Apply()
    self:CommitTyping()
    local cfg, d = SavedConfig(), self.draft
    if not cfg or not d then return end
    if d.model.kind == "FILEID" then
        local savedId = (cfg.model and cfg.model.kind == "FILEID") and tonumber(cfg.model.id) or nil
        if tonumber(d.model.id) ~= savedId then
            local id = self.selectedId
            AV.ConfirmFileIDModel(tonumber(d.model.id), function()
                if Tab.selectedId == id and Tab.draft == d then Tab:WriteDraft() end
            end, function()
                if Tab.selectedId == id and Tab.draft == d then
                    d.model.kind = cfg.model and cfg.model.kind or "NONE"
                    d.model.id = cfg.model and cfg.model.id or 0
                    Tab:RefreshAll()
                end
            end)
            return
        end
    end
    self:WriteDraft()
end

-- Tidies an art setting before it is saved: an atlas not set up in Crop
-- and fit (atlasCropFit) has no crop or fit.
local function TidyArt(art)
    if type(art) ~= "table" then return nil end
    if art.kind == "ATLAS" and not art.atlasCropFit then
        art.crop, art.fitMode = nil, nil
    end
    return art
end

-- Copies the draft into the saved settings and shows the result. A new
-- model brings up the model save note (AV.ShowModelSaveNote).
function Tab:WriteDraft(live)
    local cfg, draft = SavedConfig(), self.draft
    if not cfg or not draft then return end
    -- Live: a tidied copy is written and the draft is left as it is, so
    -- the editor is not redrawn under the mouse.
    local d = live and UI.Copy(draft) or draft
    local name = tostring(d.name or ""):gsub("^%s+", ""):gsub("%s+$", "")
    d.name = (name ~= "") and name or ("Bar " .. tostring(self.selectedId))
    d.artLayer = TidyArt(d.artLayer)
    d.artBackdrop = TidyArt(d.artBackdrop)
    d.overchargeArt = TidyArt(d.overchargeArt)
    if type(d.pipArt) == "table" then
        d.pipArt.glow, d.pipArt.icon = TidyArt(d.pipArt.glow), TidyArt(d.pipArt.icon)
        if not AR.ValidPipSetKey(d.pipArt.set) then
            d.pipArt.set, d.pipArt.setScale = nil, nil
            d.pipArt.mix, d.pipArt.slots = nil, nil
            d.pipArt.colorMode, d.pipArt.litColor, d.pipArt.unlitColor = nil, nil, nil
        elseif type(d.pipArt.slots) == "table" then
            -- Drop picks for designs that no longer exist.
            for i, key in pairs(d.pipArt.slots) do
                if not AR.ValidPipSetKey(key) then d.pipArt.slots[i] = nil end
            end
            if next(d.pipArt.slots) == nil then d.pipArt.slots = nil end
        end
        -- A layout with nothing changed is dropped.
        local l = d.pipArt.layout
        if type(l) == "table" then
            if type(l.pips) == "table" then
                for i, pp in pairs(l.pips) do
                    if type(pp) ~= "table" or ((tonumber(pp.x) or 0) == 0 and (tonumber(pp.y) or 0) == 0 and (tonumber(pp.size) or 1) == 1) then l.pips[i] = nil end
                end
                if next(l.pips) == nil then l.pips = nil end
            end
            if l.gap == nil and l.pips == nil then d.pipArt.layout = nil end
        end
        if not d.pipArt.glow and not d.pipArt.icon and not d.pipArt.set and not d.pipArt.layout then d.pipArt = nil end
    end
    -- The nudge values are pixels against the target's current size; they
    -- are stored as a share of that size, the same way a drag stores them.
    local target = AV.ResolveNamedFrame(d.anchorFrameName) or UIParent
    d.xFrac, d.yFrac = AV.DeriveFracOffset(d.x or 0, d.y or 0, target:GetWidth(), target:GetHeight())
    local modelChanged = AV.ModelChanged(d.model, cfg.model) and d.model and d.model.kind ~= "NONE"
    UI.CopyInto(cfg, d)
    AR.Try("apply the bar's settings", AR.ApplyConfig, self.selectedId)
    if modelChanged then AV.ShowModelSaveNote() end
    if live then
        self.liveKey = AR.Serialize(draft)
        AR.Try("redraw the list", self.RefreshList, self)
        return
    end
    -- Saved with Tab:Apply (the Save button): the bar's model is loaded
    -- again a few times, so a model that did not show takes.
    local barId = self.selectedId
    if cfg.model and cfg.model.kind and cfg.model.kind ~= "NONE" then
        AV.ReloadModelAfterSave(function()
            local bar = AR.BarManager and AR.BarManager.bars and AR.BarManager.bars[barId]
            if bar and bar.ReloadModel then bar:ReloadModel() end
        end)
    end
    -- Undo changes now goes back to here.
    self.snapshot = UI.Copy(cfg)
    if cfg.id then self.undoPoints[cfg.id] = self.snapshot end
    -- The draft starts again from what was saved, keeping the art editors'
    -- remembered pictures.
    self.draft = AR.FillConfigDefaults(UI.Copy(cfg))
    AR.Try("redraw the editor", function()
        self:RefreshList()
        for _, e in ipairs(self.artEditors) do e:Rebind() end
        self:RefreshAll()
    end)
end

-- Points Undo changes goes back to, by bar id: each bar's settings when
-- it was first chosen this session, or at its last Save. Choosing
-- another bar, or closing the window, does not move them.
Tab.undoPoints = Tab.undoPoints or {}

-- Drops the Undo points of bars that no longer exist, so a new bar that
-- gets the same id starts fresh. Run right after a bar is deleted.
function Tab:DropUndoPoints()
    for id in pairs(self.undoPoints) do
        if not (AR.db and AR.db.bars and AR.db.bars[id]) then self.undoPoints[id] = nil end
    end
end

-- Makes the chosen bar's Undo point the current snapshot, taking one
-- from its saved settings when it has none yet.
function Tab:UseUndoPoint()
    local cfg = SavedConfig()
    if not cfg then
        self.snapshot = nil
        return
    end
    if not self.undoPoints[cfg.id] then self.undoPoints[cfg.id] = UI.Copy(cfg) end
    self.snapshot = self.undoPoints[cfg.id]
end

-- Undo changes: puts the bar back as it was at its last Save (or when it
-- was first chosen this session) and loads that into the editor.
function Tab:Revert()
    self.liveToken = (self.liveToken or 0) + 1
    local cfg = SavedConfig()
    -- Only a snapshot of this very bar is put back (one left from a
    -- deleted bar would overwrite this one).
    if cfg and self.snapshot and self.snapshot.id == cfg.id then
        UI.CopyInto(cfg, UI.Copy(self.snapshot))
        AR.Try("apply the bar's settings", AR.ApplyConfig, self.selectedId)
    end
    self:LoadDraft()
    self.liveKey = self.draft and AR.Serialize(self.draft) or nil
    self:RefreshList()
end

-- Writes the draft to the bar a moment after a change (several changes
-- in a row are written once). A model loaded by file ID that is new to
-- the bar is confirmed first, as Tab:Apply does.
function Tab:QueueLive()
    if not self.draft or self.livePending then return end
    self.livePending = true
    local token = self.liveToken
    C_Timer.After(AR.LIVE_DELAY, function()
        Tab.livePending = false
        if Tab.liveToken ~= token then return end
        AR.Try("apply the change", Tab.ApplyLive, Tab)
    end)
end
AR.LIVE_DELAY = 0.15

function Tab:ApplyLive()
    local cfg, d = SavedConfig(), self.draft
    if not cfg or not d then return end
    local key = AR.Serialize(d)
    if key == self.liveKey then return end
    if d.model and d.model.kind == "FILEID" then
        local savedId = (cfg.model and cfg.model.kind == "FILEID") and tonumber(cfg.model.id) or nil
        if tonumber(d.model.id) ~= savedId then
            if self.askedFileId == tonumber(d.model.id) then return end
            self.askedFileId = tonumber(d.model.id)
            local id = self.selectedId
            AV.ConfirmFileIDModel(tonumber(d.model.id), function()
                if Tab.selectedId == id and Tab.draft == d then Tab.askedFileId = nil; Tab:WriteDraft(true) end
            end, function()
                if Tab.selectedId == id and Tab.draft == d then
                    Tab.askedFileId = nil
                    d.model.kind = cfg.model and cfg.model.kind or "NONE"
                    d.model.id = cfg.model and cfg.model.id or 0
                    Tab:RefreshAll()
                end
            end)
            return
        end
    end
    self:WriteDraft(true)
end

-- Keeps the draft's place in step when the chosen bar is dragged.
function AR.OnBarMoved(bar, what)
    local d = Tab.draft
    if not d or bar.config.id ~= Tab.selectedId then return end
    for _, k in ipairs({ "point", "relativePoint", "x", "y", "xFrac", "yFrac" }) do d[k] = bar.config[k] end
    -- Resizing a pip art bar or moving one of its pips in Move mode
    -- changes its size and pip layout too ("resize").
    local pa = bar.config.pipArt
    if what == "resize" then d.width, d.height = bar.config.width, bar.config.height end
    if what == "resize" and type(pa) == "table" and type(pa.layout) == "table" then
        if type(d.pipArt) ~= "table" then d.pipArt = {} end
        d.pipArt.layout = UI.Copy(pa.layout)
    end
    UI.Refresh(Tab.placeControls)
    UI.Refresh(Tab.controls)
    Tab:RefreshPlace()
end

-- Copies a change made from the Viewer's "Use for" menu into the draft.
function AR.OnExternalChange(id, what)
    local d, cfg = Tab.draft, SavedConfig()
    if not d or id ~= Tab.selectedId or not cfg then return end
    if what == "model" then
        d.model.kind, d.model.id = cfg.model.kind, cfg.model.id
    elseif what == "art" then
        d.artLayer = UI.Copy(cfg.artLayer)
        Tab.artEditors[1]:Load()
    end
    Tab:RefreshAll()
end

-- Redraws the ElvUI note when the Home tab setting changes.
function AR.OnElvUIChanged()
    if Tab.built then Tab:RefreshBasics() end
end

--------------------------------------------------------------------------
-- Bar list
--------------------------------------------------------------------------

-- Returns how many list rows fit in the list panel.
local function VisibleRows()
    return math.floor((PAGE_H - 34 - LIST_TOP - 94) / ROW_STEP)
end

-- Returns the list's entries in order: a group's row, then its bars
-- (indented), then bars in no group; each { kind = "group" | "bar", id,
-- indent }.
function Tab:ListEntries()
    local out, seen = {}, {}
    for _, bar in ipairs(AR.BarManager and AR.BarManager:GetOrderedBars() or {}) do
        local gid = bar.config.groupId
        if AR.IsPipGroup(bar.config) then
            -- Pip Studio's groups are listed on its own tab.
        elseif gid and AR.GetGroup(gid) then
            if not seen[gid] then
                seen[gid] = true
                out[#out + 1] = { kind = "group", id = gid }
                for _, id in ipairs(AR.GroupBarIDs(gid)) do out[#out + 1] = { kind = "bar", id = id, indent = true } end
            end
        else
            out[#out + 1] = { kind = "bar", id = bar.config.id }
        end
    end
    return out
end

-- Redraws the list rows from the saved bars and groups, the chosen one
-- highlighted.
function Tab:RefreshList()
    if not self.built then return end
    local entries = self:ListEntries()
    local rowsShown = VisibleRows()
    self.listOffset = math.max(0, math.min(self.listOffset, #entries - rowsShown))
    for i = 1, rowsShown do
        local e = entries[i + self.listOffset]
        local row = self.rows[i]
        if e then
            if not row then
                row = UI.ListRow(self.list, LIST_W - 16, 26)
                self.rows[i] = row
            end
            local indent = e.indent and GROUP_INDENT or 0
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", self.list, "TOPLEFT", 8 + indent, -LIST_TOP - (i - 1) * ROW_STEP)
            row:SetWidth(LIST_W - 16 - indent)
            if e.kind == "group" then
                local g = AR.GetGroup(e.id)
                local n = #AR.GroupBarIDs(e.id)
                local shown = AR.GroupShown(e.id)
                row:SetData(g.name, ("%d bars%s"):format(n, shown and "" or ", off"))
                row:SetSelected(self.selectedGroup == e.id)
                row.name:SetTextColor(unpack(shown and UI.GOLD or UI.MUTED))
                local gid = e.id
                row:SetToggle(shown, function(v) AR.SetGroupShown(gid, v); Tab:RefreshList(); Tab:RefreshGroupEditor(); Tab:RefreshAll() end)
                row:SetScript("OnClick", function() Tab:SelectGroup(gid) end)
            else
                local cfg = AR.db.bars[e.id]
                local shown = cfg.enabled ~= false
                -- The resource is shown beside the name unless the name
                -- already says it.
                local name = cfg.name or ("Bar " .. tostring(cfg.id))
                local label = AR.ResourceLabel(cfg.resource)
                local note = label ~= name and label or nil
                -- In a group, the name says enough.
                if e.indent then note = nil end
                -- A bar that is turned off says so beside its name.
                if not shown then note = note and (note .. ", off") or "off" end
                row:SetData(name, note)
                row:SetSelected(cfg.id == self.selectedId)
                if shown then row.name:SetTextColor(1, 1, 1) else row.name:SetTextColor(unpack(UI.MUTED)) end
                local id = cfg.id
                row:SetToggle(shown, function(v) Tab:SetBarShown(id, v) end)
                row:SetScript("OnClick", function() Tab:Select(id) end)
            end
            row:Show()
        elseif row then
            row:Hide()
        end
    end
    for i = rowsShown + 1, #self.rows do self.rows[i]:Hide() end
    if self.selectedId or self.selectedGroup then self.deleteBtn:Enable() else self.deleteBtn:Disable() end
    self.emptyNote:SetShown(#entries == 0)
end

-- Turns a bar on or off at once from its tick in the list. The saved
-- setting changes, and so does an open draft of the same bar, so Save
-- Changes does not undo it.
function Tab:SetBarShown(id, on)
    local cfg = AR.db.bars[id]
    if not cfg then return end
    cfg.enabled = on and true or false
    if self.selectedId == id and self.draft then self.draft.enabled = cfg.enabled end
    AR.ApplyConfig(id)
    self:RefreshList()
    self:RefreshAll()
end

-- Chooses a bar for editing.
-- Writes any change not yet written to the chosen bar now (before
-- another bar or group is chosen), so no change is lost.
function Tab:FlushLive()
    if not self.draft or not self.selectedId or not SavedConfig() then return end
    self.liveToken = (self.liveToken or 0) + 1
    self.livePending = false
    AR.Try("apply the change", Tab.ApplyLive, Tab)
end

function Tab:Select(id)
    self:FlushLive()
    self.selectedGroup = nil
    if id ~= self.selectedId then
        self.loadedPreset = nil
        if self.presetButtons then self.presetButtons:SetLastLoaded(nil) end
        self:SyncUpdatePreset()
    end
    self.selectedId = id
    UI.CloseMenu()
    self:LoadDraft()
    -- What Undo changes goes back to.
    self:UseUndoPoint()
    self.liveKey = self.draft and AR.Serialize(self.draft) or nil
    self:RefreshList()
    self:ShowEditor()
end

-- Shows the editor when a bar is chosen, the group editor when a group
-- is, or the empty message.
function Tab:ShowEditor()
    local group = self.selectedGroup and AR.GetGroup(self.selectedGroup) ~= nil
    local has = not group and SavedConfig() ~= nil and self.draft ~= nil
    self.editor:SetShown(has)
    if self.groupEditor then
        self.groupEditor:SetShown(group)
        if group then self:RefreshGroupEditor() end
    end
    self.noBar:SetShown(not has and not group)
end

-- Chooses a group: the group editor shows it.
function Tab:SelectGroup(gid)
    if not AR.GetGroup(gid) then return end
    self:FlushLive()
    UI.CloseMenu()
    self.selectedGroup = gid
    self.selectedId = nil
    self.draft = nil
    self:RefreshList()
    self:ShowEditor()
end

--------------------------------------------------------------------------
-- Group sub-tab
-- Which group the chosen bar is in. Changes take effect at once.
--------------------------------------------------------------------------

-- Returns the In group menu's choices: no group, each group, a new one.
local function GroupChoices()
    local out = { { value = 0, text = "No group" } }
    local ids = {}
    for gid in pairs(AR.db.groups) do ids[#ids + 1] = gid end
    table.sort(ids)
    for _, gid in ipairs(ids) do out[#out + 1] = { value = gid, text = AR.db.groups[gid].name } end
    out[#out + 1] = { value = -1, text = "New group..." }
    return out
end

-- Builds the Group sub-tab into c.
function Tab:BuildGroupTab(c)
    UI.Section(c, "Group", 14, -12, INNER_W)
    self.groupMenu = UI.Dropdown(c, 200, GroupChoices, function()
        local cfg = SavedConfig()
        return cfg and cfg.groupId or 0
    end, function(v)
        local id = Tab.selectedId
        if not id then return end
        if v == -1 then
            AV.UI.NamePrompt:Open({ title = "New group", text = "Group " .. ((AR.db.nextGroupId or 0) + 1),
                note = "The bar goes in the new group. Put other bars in it from their own Group sub-tab.",
                onSave = function(name)
                    AR.NewGroup(name, { id })
                    if Tab.draft then Tab.draft.groupId = AR.db.bars[id].groupId end
                    Tab:RefreshList(); Tab:RefreshGroupTab()
                end })
            return
        end
        AR.SetBarGroup(id, v ~= 0 and v or nil)
        if Tab.draft then Tab.draft.groupId = AR.db.bars[id].groupId end
        Tab:RefreshList()
        Tab:RefreshGroupTab()
    end)
    RowC(c, -38, "In group", self.groupMenu)
    UI.Tooltip(self.groupMenu, "In group", "Bars in the same group move as one and show together in the list. Pick New group..., then put the other bars in it from their own Group sub-tab. Changes take effect at once.")
    self.groupHint = UI.At(UI.Text(c, "This bar is in no group. A group is several bars you move, show, copy or delete as one, such as a health bar and its power bar. Choose New group... above, then choose each other bar and put it in the same group.", nil, UI.MUTED, INNER_W - 120), c, 134, -70)
    self.groupMembers = UI.At(UI.Text(c, "", nil, UI.MUTED, INNER_W - 120), c, 134, -70)
    self.groupOpen = UI.At(UI.Button(c, 150, 22, "Group settings..."), c, 134, -100)
    self.groupOpen:SetScript("OnClick", function()
        local cfg = SavedConfig()
        if cfg and cfg.groupId then Tab:SelectGroup(cfg.groupId) end
    end)
    UI.Tooltip(self.groupOpen, "Group settings", "Opens the group's own settings: its name, Shown, moving as one, its size, and the whole-group actions. Clicking the group's row in the list does the same.")
end

-- Redraws the Group sub-tab from the chosen bar.
function Tab:RefreshGroupTab()
    if not self.groupMenu then return end
    self.groupMenu:Refresh()
    local cfg = SavedConfig()
    local g = cfg and cfg.groupId and AR.GetGroup(cfg.groupId)
    self.groupHint:SetShown(not g)
    self.groupMembers:SetShown(g and true or false)
    self.groupOpen:SetShown(g and true or false)
    if g then
        local names = {}
        for _, id in ipairs(AR.GroupBarIDs(cfg.groupId)) do names[#names + 1] = AR.db.bars[id].name or ("Bar " .. id) end
        self.groupMembers:SetText("In " .. g.name .. " with: " .. table.concat(names, ", "))
    end
end

--------------------------------------------------------------------------
-- Group editor
-- Shown in place of the bar editor when a group's row is chosen. Its
-- changes take effect at once.
--------------------------------------------------------------------------

-- Builds the group editor into page.
function Tab:BuildGroupEditor(page)
    local f = CreateFrame("Frame", nil, page)
    f:SetAllPoints(page)
    f:Hide()
    self.groupEditor = f
    local function G() return AR.GetGroup(Tab.selectedGroup) end
    local function Refresh() Tab:RefreshList(); Tab:RefreshGroupEditor() end
    local panel = UI.At(UI.Panel(f, EDIT_W, PAGE_H - 34 - 32), f, EDIT_X, -34)
    UI.Section(panel, "Group", 14, -12, INNER_W)
    self.groupName = UI.Edit(panel, 220, function() local g = G(); return g and g.name or "" end, function(text)
        local g = G()
        text = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
        if g and text ~= "" then g.name = text end
        Refresh()
    end)
    UI.Row(panel, -38, "Name", self.groupName, 14, 120)
    self.groupShown = UI.At(UI.Check(panel, "Shown", function() return Tab.selectedGroup and AR.GroupShown(Tab.selectedGroup) end,
        function(v) AR.SetGroupShown(Tab.selectedGroup, v); Refresh() end), panel, 134, -64)
    UI.Tooltip(self.groupShown, "Shown", "Shows or hides every bar in the group.")
    self.groupBars = UI.At(UI.Text(panel, "", nil, UI.LABEL, INNER_W - 120), panel, 134, -92)
    UI.At(UI.Text(panel, "Bars", nil, UI.LABEL), panel, 14, -92)
    UI.At(UI.Text(panel, "Click a bar under the group in the list to change just that bar.", nil, UI.MUTED, INNER_W), panel, 14, -116)

    UI.Section(panel, "Move as one", 14, -146, INNER_W)
    self.groupDrag = UI.At(UI.Check(panel, "Dragging one bar moves the whole group",
        function() local g = G(); return g ~= nil and g.moveTogether ~= false end,
        function(v) local g = G(); if g then g.moveTogether = v and true or false end; Refresh() end), panel, 134, -172)
    UI.Tooltip(self.groupDrag, "Dragging one bar moves the whole group", "With Move mode on, drag any bar of the group and the others follow when you let go. Turn off to place one bar by itself.")

    UI.Section(panel, "Size", 14, -210, INNER_W)
    self.groupSizeTogether = UI.At(UI.Check(panel, "Size the bars together",
        function() local g = G(); return g and g.sizeTogether ~= false end,
        function(v) local g = G(); if g then g.sizeTogether = v and true or false end; Refresh() end), panel, 134, -236)
    UI.Tooltip(self.groupSizeTogether, "Size the bars together", "On: the Size slider below grows or shrinks every bar of the group, keeping their places against each other. Off: each bar keeps its own size, set on its Size & Position sub-tab.")
    self.groupSize = UI.Slider(panel, 200, AR.GROUP_SCALE_MIN, AR.GROUP_SCALE_MAX, 0.05,
        function() local g = G(); return g and g.scale or 1 end,
        function(v) AR.SetGroupScale(Tab.selectedGroup, v); Tab:RefreshGroupEditor() end,
        function(v) return math.floor(v * 100 + 0.5) .. "%" end)
    self.groupSizeLabel = UI.Row(panel, -264, "Size", self.groupSize, 14, 120)

    UI.Section(panel, "Whole group", 14, -304, INNER_W)
    local dup = UI.At(UI.Button(panel, 130, 22, "Duplicate group"), panel, 14, -330)
    dup:SetScript("OnClick", function()
        local newG = AR.DuplicateGroup(Tab.selectedGroup)
        if newG then Tab:SelectGroup(newG) end
    end)
    UI.Tooltip(dup, "Duplicate group", "Copies the group and its bars as they were last saved, a little lower on the screen.")
    local save = UI.Button(panel, 150, 22, "Save as bar set...")
    save:SetPoint("LEFT", dup, "RIGHT", 8, 0)
    save:SetScript("OnClick", function() Tab:AskSaveBarSet() end)
    UI.Tooltip(save, "Save as bar set", "Keeps this group as a bar set for your whole account, to add again with Add a bar set... on any character.")
    local ungroup = UI.Button(panel, 100, 22, "Ungroup")
    ungroup:SetPoint("LEFT", save, "RIGHT", 8, 0)
    ungroup:SetScript("OnClick", function()
        local ids = AR.GroupBarIDs(Tab.selectedGroup)
        AR.Ungroup(Tab.selectedGroup)
        if ids[1] then Tab:Select(ids[1]) else Tab:SelectGroup(nil) end
    end)
    UI.Tooltip(ungroup, "Ungroup", "Keeps the bars but makes them separate bars again.")
    local del = UI.Button(panel, 120, 22, "Delete group...")
    del:SetPoint("LEFT", ungroup, "RIGHT", 8, 0)
    del:SetScript("OnClick", function() Tab:ConfirmDelete() end)
    UI.Tooltip(del, "Delete group", "Deletes the group and every bar in it. Asks first.")
    self.groupButtons = { dup = dup, save = save, ungroup = ungroup, delete = del }
end

-- Redraws the group editor from the chosen group.
function Tab:RefreshGroupEditor()
    local g = AR.GetGroup(self.selectedGroup)
    if not g or not self.groupEditor then return end
    self.groupName:Refresh()
    self.groupShown:Refresh()
    self.groupDrag:Refresh()
    self.groupSizeTogether:Refresh()
    self.groupSize:Refresh()
    local names = {}
    for _, id in ipairs(AR.GroupBarIDs(self.selectedGroup)) do names[#names + 1] = AR.db.bars[id].name or ("Bar " .. id) end
    self.groupBars:SetText(table.concat(names, ", "))
    local on = g.sizeTogether ~= false
    if self.groupSize.slider then pcall(self.groupSize.slider.SetEnabled, self.groupSize.slider, on) end
    self.groupSize:SetAlpha(on and 1 or UI.DISABLED_ALPHA)
    self.groupSizeLabel:SetAlpha(on and 1 or UI.DISABLED_ALPHA)
end

-- Asks for a name and saves the chosen group as a bar set.
function Tab:AskSaveBarSet()
    local g = AR.GetGroup(self.selectedGroup)
    if not g then return end
    local gid = self.selectedGroup
    AV.UI.NamePrompt:Open({
        title = "Save as bar set",
        text = g.name,
        note = (AV.DevMode and AV.DevMode()) and "Kept for your whole account. A bar set of yours with the same name is replaced. Developer mode: a built-in set's name (such as Nyx's Special Delivery) saves an update of it, written into the addon at the next build."
            or "Kept for your whole account. A bar set of yours with the same name is replaced.",
        onSave = function(name)
            local set, devEdit = AR.SaveBarSet(gid, name)
            if set then
                NS.Print(devEdit and ("saved an update of the built-in bar set %s (dev); it goes into the addon at the next build."):format(name)
                    or ("saved the bar set %s."):format(name))
            end
            if Tab.barSetMenu then Tab.barSetMenu:Refresh() end
        end,
    })
end

-- Makes a new bar and chooses it.
function Tab:NewBar()
    local id = AR.NewBar()
    local bars = AR.BarManager:GetOrderedBars()
    self.listOffset = math.max(0, #bars - VisibleRows())
    self:Select(id)
end

-- Copies the selected bar as it was last saved and selects the copy.
function Tab:DuplicateBar()
    if self.selectedGroup then
        local newG = AR.DuplicateGroup(self.selectedGroup)
        if newG then self:SelectGroup(newG) end
        return
    end
    if not self.selectedId then return end
    local id = AR.DuplicateBar(self.selectedId)
    if not id then return end
    local bars = AR.BarManager:GetOrderedBars()
    self.listOffset = math.max(0, #bars - VisibleRows())
    self:Select(id)
end

-- Adds the bar set at index i of AR.BAR_SETS and selects its first bar.
function Tab:AddBarSet(i)
    local set = AR.AllBarSets()[i]
    if not set then return end
    local ids, gid = AR.AddBarSet(set)
    if #ids == 0 then return end
    self.listOffset = math.max(0, #self:ListEntries() - VisibleRows())
    if gid then self:SelectGroup(gid) else self:Select(ids[1]) end
    NS.Print(("added %s: %d bars in a group, near the middle of the screen. Turn on Move mode to place them."):format(set.name, #ids))
end

-- Swaps the draft's width and height, each held inside what its slider
-- allows, and shows the new numbers.
function Tab:SwapSize()
    local d = self.draft
    if not d then return end
    local w, h = d.width or 200, d.height or 22
    d.width = math.max(SIZE_LIMITS.minW, math.min(SIZE_LIMITS.maxW, h))
    d.height = math.max(SIZE_LIMITS.minH, math.min(SIZE_LIMITS.maxH, w))
    UI.Refresh(self.controls)
end

-- Registers the delete confirmation by adding it to the game's table.
local function RegisterDeletePopup()
    if type(StaticPopupDialogs) ~= "table" or StaticPopupDialogs.NYXSTUDIO_DELETE_RESOURCE_BAR then return end
    StaticPopupDialogs.NYXSTUDIO_DELETE_RESOURCE_BAR = {
        text = "Delete the resource bar \"%s\"?",
        button1 = "Delete",
        button2 = "Cancel",
        OnAccept = function(_, data)
            if data and data.id then Tab:DeleteBar(data.id) end
        end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
    }
end

-- Asks before deleting the chosen bar.
function Tab:ConfirmDelete()
    local g = AR.GetGroup(self.selectedGroup)
    if g then
        AV.UI.Confirm("NYXSTUDIO_DELETE_RESOURCE_GROUP", ("Delete the group \"%s\" and its %d bars?"):format(g.name, #AR.GroupBarIDs(g.id)), "Delete", function()
            Tab:DeleteGroup(g.id)
        end)
        return
    end
    local cfg = SavedConfig()
    if not cfg then return end
    RegisterDeletePopup()
    if type(StaticPopup_Show) == "function" then
        StaticPopup_Show("NYXSTUDIO_DELETE_RESOURCE_BAR", cfg.name or "", nil, { id = cfg.id })
    end
end

-- Deletes a group and its bars and chooses the first bar left.
function Tab:DeleteGroup(gid)
    AR.DeleteGroup(gid)
    self:DropUndoPoints()
    self.selectedGroup = nil
    local first = FirstOwnBar()
    self.selectedId = first and first.config.id or nil
    self:LoadDraft()
    self:UseUndoPoint()
    self:RefreshList()
    self:ShowEditor()
end

-- Deletes a bar and chooses the first one left.
function Tab:DeleteBar(id)
    AR.DeleteBar(id)
    self:DropUndoPoints()
    if self.selectedId == id then
        local first = FirstOwnBar()
        self.selectedId = first and first.config.id or nil
        self:LoadDraft()
        -- Undo changes now goes back to the bar chosen here.
        self:UseUndoPoint()
    end
    self:RefreshList()
    self:ShowEditor()
end

--------------------------------------------------------------------------
-- Sub-tab: Basics
-- What the bar shows and its group. Its value text and spark are on Text
-- & Spark, when it shows on Visibility.
--------------------------------------------------------------------------

-- Builds the Basics sub-tab.
function Tab:BuildBasics(c)
    UI.Section(c, "What it shows", 14, -12, INNER_W)
    -- Built each time the menu opens, so a bar saved with class points
    -- keeps them in its own menu.
    local function choices()
        local list = {}
        for _, key in ipairs(AR.BarMenuResources(D().resource)) do
            table.insert(list, { value = key, text = AR.ResourceLabel(key) })
        end
        return list
    end
    self.resourceMenu = RowC(c, -38, "Resource", UI.Dropdown(c, 220, choices,
        function() return D().resource end,
        function(v)
            D().resource = v
            AR.FitDefaultBackground(D())
            UI.Refresh(Tab.controls)
            Tab:RefreshDynamic()
        end, { menuWidth = 280 }))
    self.elvNote = UI.At(UI.Text(c, "The ElvUI appearance is on. To avoid showing the same resource twice, turn off ElvUI's own class and power bars in ElvUI's options (UnitFrames).", nil, UI.GOLD, INNER_W), c, 14, -170)
end

-- Shows or hides the Basics notes that depend on the draft.
function Tab:RefreshBasics()
    self.elvNote:SetShown(AR.ShowElvUINote())
    if self.groupMenu and self.selectedId then self:RefreshGroupTab() end
end

--------------------------------------------------------------------------
-- Sub-tab: Size & Position
-- The shared Size & Position panels (Shared/Panels.lua): the size, with
-- the orientation and the way the bar fills, on the left; where it sits
-- on the right.
--------------------------------------------------------------------------

-- Returns the live bar being edited, when it is built.
local function RealBar()
    local id = Tab.selectedId
    return id and AR.BarManager and AR.BarManager:GetBar(id) or nil
end

-- Builds the Size & Position sub-tab.
function Tab:BuildPlace(c)
    local function changed() Tab:RefreshDynamic() end
    self.sizePanel = Track(AV.BuildSizePosition(c, COL_LX, -12, {
        getCfg = D, changed = changed, width = COL_LW, labelW = 90, sliderW = 160, noun = "bar",
        size = {
            minW = SIZE_LIMITS.minW, maxW = SIZE_LIMITS.maxW, minH = SIZE_LIMITS.minH, maxH = SIZE_LIMITS.maxH,
            before = function(st)
                -- Turning the bar swaps its width and height, so a wide bar
                -- becomes a tall one.
                st.orientation = UI.Segment(st, ORIENTATION_CHOICES, function() return D().orientation end, function(v)
                    local d = D()
                    if d.orientation ~= v then
                        d.orientation = v
                        Tab:SwapSize()
                    end
                    st.opts.changed("orientation")
                end, 100)
                st:Row("Orientation", st.orientation)
                st.growth = UI.Segment(st, GROWTH_CHOICES, function() return D().growth end,
                    function(v) D().growth = v; st.opts.changed("growth") end, 88)
                st:Row("Fills", st.growth, { tip = "Which way the bar fills. Center out fills from the middle toward both ends." })
            end,
            after = function(st)
                st.swap = UI.Button(st, 170, 22, "Swap width and height")
                st.swap:SetScript("OnClick", function() Tab:SwapSize(); st.opts.changed("size") end)
                UI.Tooltip(st.swap, "Swap width and height", "Changing the orientation swaps the bar's width and height for you. Click this to swap them back, or to swap them at any time.")
                st:Line(st.swap, { h = 28 })
            end,
        },
        position = false,
    }))
    self.placePanel = Track(AV.BuildSizePosition(c, COL_RX, -12, {
        getCfg = D, changed = changed, width = COL_RW, labelW = 110, sliderW = 150, noun = "bar",
        size = false,
        layer = true,
        position = {
            excludeFrame = function() local bar = RealBar(); return bar and bar.frame end,
        },
    }))
    local sp, pp = self.sizePanel, self.placePanel
    self.orientSeg, self.growthSeg, self.swapSizeBtn = sp.orientation, sp.growth, sp.swap
    self.pickButton, self.attachMenu, self.resetButton = pp.pick, pp.attachTo, pp.reset
    self.nudgeX, self.nudgeY, self.layerMenu = pp.nudgeX, pp.nudgeY, pp.layer
    self.targetText, self.anchorWarning = pp.target, pp.lostWarning
end

-- Starts picking a frame on screen to attach the bar to.
function Tab:PickTarget()
    self.placePanel:PickTarget()
end

-- Redraws the growth wording, which follows the orientation.
function Tab:RefreshPlace()
    local d = self.draft
    if not d or not self.growthSeg then return end
    local words = GROWTH_TEXT[d.orientation] or GROWTH_TEXT.HORIZONTAL
    for _, b in ipairs(self.growthSeg.buttons) do b:SetText(words[b.value]) end
end

--------------------------------------------------------------------------
-- Sub-tab: Colors
--------------------------------------------------------------------------

-- Sample values the previews show for a draft: three of five pips, or
-- most of a smooth bar.
local function SampleValues(d)
    if AR.IsSegmented(d) then
        return 3, (d.resource == "RUNES") and 6 or 5
    end
    if d.resource == "HEALTH" or d.resource == "STAGGER" then return 182400, 250000 end
    return 72, 100
end

-- Builds the Colors sub-tab.
function Tab:BuildColors(c)
    -- Preview of the bar, drawn from the draft.
    local pv = UI.At(CreateFrame("Frame", nil, c), c, 14, -14)
    pv:SetSize(INNER_W, 18)
    pv.bg = pv:CreateTexture(nil, "BORDER")
    pv.bg:SetAllPoints(pv)
    pv.fill = pv:CreateTexture(nil, "ARTWORK")
    pv.fill2 = pv:CreateTexture(nil, "ARTWORK")
    pv.pips = {}
    pv.text = pv:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    pv.text:SetPoint("CENTER", pv, "CENTER", 0, 0)
    self.colorPreview = pv

    UI.Section(c, "Bar", 14, -44, INNER_W)
    local function ColorGetter(key)
        return function()
            local col = D()[key] or { 1, 1, 1, 1 }
            return col[1], col[2], col[3], col[4] or 1, col.class
        end
    end
    local function ColorSetter(key)
        return function(r, g, b, a, cls)
            D()[key] = NS.ClassColorTable(r, g, b, a, cls)
            Tab:RefreshColors()
        end
    end
    self.fillSwatch = RowC(c, -70, "Fill color", UI.Swatch(c, ColorGetter("fillColor"), ColorSetter("fillColor")))
    self.fillToSwatch = RowC(c, -98, "Blend into", UI.Swatch(c, ColorGetter("fillColor2"), ColorSetter("fillColor2")))
    Track(UI.At(UI.Check(c, "Blend into a second color",
        function() return D().fillBlend end,
        function(v) D().fillBlend = v and true or false; Tab:RefreshColors() end), c, 134, -126))
    UI.At(UI.Text(c, "Direction", nil, UI.LABEL), c, 280, -102)
    self.gradientDir = Track(UI.At(UI.Segment(c, GRADIENT_DIRS, function() return AR.GradientDir(D()) end, function(val)
        local d = D()
        d.fillGradientDir = (val ~= AR.GradientDir({ orientation = d.orientation })) and val or nil
        Tab:RefreshColors()
    end, 80), c, 340, -98))
    UI.Tooltip(self.gradientDir, "Direction", "Which way the blend runs: Horizontal goes from the first color on the left to the second on the right; Vertical goes from the bottom to the top. A blend across the bar shows whole on every part of the fill.")
    self.fillOpacity = RowC(c, -152, "Fill opacity", UI.Slider(c, 200, AR.FILL_OPACITY_MIN * 100, 100, 5,
        function() return math.floor((D().fillOpacity or 1) * 100 + 0.5) end,
        function(v) D().fillOpacity = v / 100; Tab:RefreshColors() end,
        function(v) return math.floor(v + 0.5) .. "%" end))
    UI.Tooltip(self.fillOpacity, "Fill opacity", "How solid the fill is. Lower it to let backdrop art and the background show through the filled part of the bar.")
    -- The background color is on Frame & Fill, Background (one place).
    self.colorNote = UI.At(UI.Text(c, "", nil, UI.MUTED, INNER_W), c, 14, -208)

    UI.Section(c, "Color schemes", 14, -266, INNER_W)
    self.presetState = UI.Text(c, "", nil, UI.MUTED)
    self.presetState:SetPoint("TOPRIGHT", c, "TOPRIGHT", -14, -266)
    UI.At(UI.Text(c, "The same color schemes as the cast bar. Sets the fill and fill to colors.", nil, UI.MUTED, INNER_W - 270), c, 14, -290)
    self.chips = UI.PresetGrid(c, 14, -310, 4, function(preset) Tab:UsePreset(preset) end)
    NS.OnColorSchemesChanged(function() if Tab.draft then Tab:RefreshColors() end end)
    self.schemeButtons = UI.SchemeButtons(c, INNER_W - 252, -286,
        function()
            local d = self.draft or {}
            return d.fillColor, d.fillBlend and d.fillColor2 or d.fillColor, d.fillColor
        end,
        function() return self.draft and Tab:PresetName() or nil end)
end

-- Sets the draft's colors from a preset and turns the blend on.
function Tab:UsePreset(preset)
    local d = self.draft
    if not d then return end
    d.fillColor = { preset.fill.r, preset.fill.g, preset.fill.b, (d.fillColor and d.fillColor[4]) or 1 }
    d.fillColor2 = { preset.fillTo.r, preset.fillTo.g, preset.fillTo.b, (d.fillColor2 and d.fillColor2[4]) or 1 }
    d.fillBlend = true
    UI.Refresh(self.controls)
    self:RefreshColors()
end

-- Returns the name of the preset the draft's colors match, or "Custom".
function Tab:PresetName()
    local d = self.draft
    return NS.MatchPreset(d.fillColor, d.fillColor2)
end

-- Redraws the color preview, the note and the chosen preset.
function Tab:RefreshColors()
    local d = self.draft
    if not d then return end
    self:DrawPreview()
    if d.resource == "STAGGER" then
        self.colorNote:SetText("Stagger bars turn green, yellow and red as stagger grows, so the fill colors are not used.")
    else
        self.colorNote:SetText("Click a swatch to open the color picker; right-click for class color. Hex codes can be pasted too. The background color is on Frame & Fill, Background.")
    end
    local name = self:PresetName()
    self.chips:Refresh(name)
    if self.schemeButtons then self.schemeButtons:Refresh() end
    if name == "Custom" then
        self.presetState:SetText("Custom")
    else
        self.presetState:SetText(UI.Grad(name))
    end
end

-- Draws the preview bar from the draft, always left to right in the
-- panel, with the draft's growth, colors, pips and value text.
function Tab:DrawPreview()
    self:QueueLive()
    local d, pv = self.draft, self.colorPreview
    local def = AR.GetResourceDef(d.resource)
    local cur, max = SampleValues(d)
    local pct = max > 0 and cur / max or 0
    local c1, c2 = AR.BarFillColors(d, pct, def)
    local cross = d.fillBlend and AR.CrossGradient(d)
    local r, g, b, a = AR.BackgroundColor(d)
    pv.bg:SetColorTexture(r, g, b, math.max(0.25, a))
    if AR.IsSegmented(d) then
        pv.fill:Hide()
        pv.fill2:Hide()
        local order = AR.Bar.ComputePipOrder({ config = d }, max)
        local length = pv:GetWidth()
        local pipW = math.max(1, (length - AR.PIP_GAP * (max - 1)) / max)
        for i = 1, max do
            local t = pv.pips[i]
            if not t then
                t = pv:CreateTexture(nil, "ARTWORK")
                pv.pips[i] = t
            end
            t:ClearAllPoints()
            t:SetSize(pipW, pv:GetHeight())
            t:SetPoint("LEFT", pv, "LEFT", (i - 1) * (pipW + AR.PIP_GAP), 0)
            local a, b = AR.PipStretch(i, max, length)
            local cMin, cMax
            if cross then cMin, cMax = c1, c2 else cMin, cMax = AR.StretchColors(c1, c2, d.growth, a, b) end
            if order[i] > cur then cMin, cMax = AR.UnlitColor(cMin), AR.UnlitColor(cMax) end
            AR.PaintStretch(t, cross and "VERTICAL" or "HORIZONTAL", cMin, cMax)
            t:Show()
        end
        for i = max + 1, #pv.pips do pv.pips[i]:Hide() end
    else
        for _, t in ipairs(pv.pips) do t:Hide() end
        local center = d.growth == "CENTER"
        AR.ApplyFillGeometry(pv.fill, pv, "HORIZONTAL", d.growth, pct, center and pv.fill2 or nil)
        AR.PaintSmoothFill(pv.fill, center and pv.fill2 or nil, "HORIZONTAL", d.growth, pct, c1, c2, cross)
        pv.fill:Show()
        pv.fill2:SetShown(center)
    end
    if d.showText then
        pv.text:SetText(AR.FormatNumber(cur) .. " / " .. AR.FormatNumber(max))
        pv.text:Show()
    else
        pv.text:Hide()
    end
end

--------------------------------------------------------------------------
-- Live preview
-- A small copy of the chosen bar beside its name, drawn from the draft
-- by the bar's own code (AR.CreateBar with a parent): fill at a sample
-- value with its colors, pips, spark, value text, art layer and the model
-- through the same framing. It is shrunk to fit the box. A few times a
-- second while the tab shows it checks the draft and redraws when
-- anything changed, so every edit shows at once.
--------------------------------------------------------------------------

-- Seconds between redraws of the live preview.
local LIVE_REDRAW = 0.2

-- Builds the live preview box.
function Tab:BuildLivePreview(editor)
    local pv = UI.At(UI.Panel(editor, LIVE_W, LIVE_H), editor, LIVE_X, LIVE_Y)
    pv:EnableMouse(true)
    UI.Tooltip(pv, "Live preview", "Your bar as it will look, with the changes you have made so far.")
    local host = CreateFrame("Frame", nil, pv)
    host:SetPoint("TOPLEFT", pv, "TOPLEFT", 4, -4)
    host:SetPoint("BOTTOMRIGHT", pv, "BOTTOMRIGHT", -4, 4)
    pcall(host.SetClipsChildren, host, true)
    self.livePanel, self.liveHost = pv, host
    self.liveSize = { LIVE_W - 8, LIVE_H - 8 }
    -- The icon and ring show too: the bar is shrunk so both fit.
    self.liveBar = AR.CreateBar("preview", AR.FillConfigDefaults(UI.Copy(D())), { parent = host })
    local wait = 0
    pv:SetScript("OnUpdate", function(_, elapsed)
        wait = wait + (elapsed or 0)
        if wait < LIVE_REDRAW then return end
        wait = 0
        Tab:RefreshLivePreview()
    end)
end

-- Returns true when a and b hold the same values, tables compared by
-- their contents.
local function SameValue(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then return a == b end
    for k, v in pairs(a) do
        if not SameValue(v, b[k]) then return false end
    end
    for k in pairs(b) do
        if a[k] == nil then return false end
    end
    return true
end

-- Redraws the live preview from the draft, only when the draft differs
-- from what it last drew (or force is true). Setting up the bar again
-- every few frames made its 3D model flicker.
function Tab:RefreshLivePreview(force)
    local d, bar = self.draft, self.liveBar
    if not d or not bar then return end
    if not force and self.liveDrawn and SameValue(self.liveDrawn, d) then return end
    self.liveDrawn = UI.Copy(d)
    AR.Try("draw the live preview", function()
        bar.config = d
        local w, h = math.max(1, d.width or 200), math.max(1, d.height or 22)
        -- A border reaches past the bar, so the box fits it too.
        local o = AV.BarBorderOutset(d)
        -- So does a backing (Modules/Pips/Backings.lua).
        if type(d.backing) == "table" and d.backing.show then o = math.max(o, tonumber(d.backing.pad) or 0) end
        -- So does the icon and ring; the bar moves over so both stay
        -- centered.
        local l, r, t, b = AR.BadgeReach(d)
        l, r, t, b = math.max(o, l), math.max(o, r), math.max(o, t), math.max(o, b)
        w, h = w + l + r, h + t + b
        bar.previewShift = { (l - r) / 2, (b - t) / 2 }
        local scale = math.min(2, (self.liveSize[1] - 4) / w, (self.liveSize[2] - 4) / h)
        bar.frame:SetScale(math.max(0.05, scale))
        -- Start from this bar's sample values, not the bar shown before.
        bar.currentValue, bar.maxValue = SampleValues(d)
        bar:ApplyAll()
        bar:UpdateValue(SampleValues(d))
    end)
end

--------------------------------------------------------------------------
-- Sub-tab: 3D Model
-- The shared model designer (AV.UI.ModelDesigner, Shared/ModelDesigner.lua)
-- in bar mode: on the left a preview of the bar's whole model scene with
-- the bar's outline on it, on the right the model's name with Remove and
-- the Browse, Favorites and Adjust views. Every change goes straight into
-- the draft. A new model file is checked against the game's model list before it is written.
--------------------------------------------------------------------------

local MODEL_BOX_W, MODEL_BOX_H = 250, 190
local MODEL_RX = 14 + MODEL_BOX_W + 12
local MODEL_RW = EDIT_W - MODEL_RX - 12
local MODEL_VIEW_H = PANEL_H - 12 - 58 - 12

-- The line under Fill for each fill mode.
local FILL_MODE_TEXT = {
    NONE = "Static: the model stays as set up, whatever your resource does.",
    REVEAL = "Reveal: the model is uncovered as your resource fills. The empty part shows the background color, solid.",
}

-- Builds the 3D Model sub-tab.
function Tab:BuildModel(c)
    self.md = AV.UI.ModelDesigner(c, {
        model = function() return D().model end,
        changed = function() Tab:RefreshDynamic() end,
        defaults = function() return { cameraDistance = 3, fov = 60, scale = 1 } end,
        bar = {
            size = function()
                local d = D()
                return d.width or 200, d.height or 22
            end,
            inset = function() return Tab.liveBar and Tab.liveBar:BorderSize() or 1 end,
        },
        x = 14, y = -12, boxW = MODEL_BOX_W, boxH = MODEL_BOX_H,
        rightX = MODEL_RX, rightW = MODEL_RW, viewH = MODEL_VIEW_H,
        fillModes = { choices = FILL_MODE_CHOICES, texts = FILL_MODE_TEXT,
            blocked = function(val)
                if val == "REVEAL" and not AR.CanRevealModel(D()) then
                    return "Reveal isn't available for Stagger; the model shows whole (Static)."
                end
            end },
        zoomMax = 40, sizeMin = 0.05,
        thing = "bar", dialogPrefix = "NYXSTUDIO_RESOURCES",
    })
end

-- Redraws the 3D Model sub-tab.
function Tab:RefreshModel()
    if self.md and self.draft then self.md:Sync() end
end

--------------------------------------------------------------------------
-- Art designers
-- The bar's art layer and the pip glow and icon each get the shared art
-- designer (AV.UI.ArtDesigner, Shared/ArtDesigner.lua): the picture on
-- the bar's (or one pip's) shape along the top, then Browse, Crop and fit,
-- and Adjust. Every pick and crop goes into the draft and on to the bar.
-- Each designer remembers its picture while it is off.
--------------------------------------------------------------------------

-- Returns the shape an art part is drawn on: the bar, or one pip (the
-- bar's length shared by its pips, the real bar's count when it shows
-- pips and 5 otherwise, less the gaps).
local function ArtTarget(part)
    local d = Tab.draft or {}
    local t = { name = d.name or "bar" }
    if part == "bar" then
        -- The bar as a picture for it is made: lying down. A vertical
        -- bar's picture is turned to run along it when drawn.
        t.width, t.height, t.bar = d.width, d.height, true
        if d.orientation == "VERTICAL" then t.width, t.height = d.height, d.width end
        return t
    end
    t.name = (part == "glow") and "pip glow" or "pip icon"
    t.pip = true
    local bar = RealBar()
    local n = bar and AR.IsSegmented(d) and tonumber(bar.pipMax) or nil
    if not n or n < 1 or n > 12 then n = 5 end
    local w, h = tonumber(d.width) or 200, tonumber(d.height) or 20
    local vertical = d.orientation == "VERTICAL"
    local length = vertical and h or w
    local pipLen = math.max(1, (length - (AR.PIP_GAP or 0) * (n - 1)) / n)
    if vertical then t.width, t.height = w, pipLen else t.width, t.height = pipLen, h end
    return t
end

-- Builds an art designer in c at y0, down to the panel's bottom. opts:
--   get(), set(art)  the art in the draft (nil when off)
--   defaultBlend     blend for a new picture
--   part             "bar", "glow" or "icon": the shape it is drawn on
--   extra, note      passed on to the designer
local function BuildArtDesigner(c, y0, opts)
    local md = AV.UI.ArtDesigner(c, {
        get = opts.get, set = opts.set,
        changed = function() Tab:RefreshDynamic() end,
        defaults = function()
            local a = AV.CreateDefaultArtLayerConfig()
            a.blend = opts.defaultBlend
            return a
        end,
        target = function() return ArtTarget(opts.part) end,
        x = 14, y = y0, w = INNER_W, h = PANEL_H + y0 - 12,
        columns = 4, rows = 2,
        look = true, defaultBlend = opts.defaultBlend,
        forgetOnRemove = true,
        extra = opts.extra, note = opts.note,
    })
    md.RefreshState = md.Sync
    return md
end

--------------------------------------------------------------------------
-- Sub-tab: Frame & Fill
-- One part at a time, chosen at its top: the frame round the bar, the
-- fill texture, the background and the backing.
--------------------------------------------------------------------------

-- The parts of the Frame & Fill sub-tab, in the order they show.
local ART_PARTS = {
    { value = "frame", text = "Frame" },
    { value = "layer", text = "Fill texture" },
    { value = "backdrop", text = "Background" },
    { value = "backing", text = "Backing" },
}

-- Builds the frame part: the shared border picker.
function Tab:BuildFrames(c)
    self.framePicker = AV.UI.BorderPicker(c, {
        x = 14, y = -44, w = INNER_W, h = PANEL_H - 56,
        get = function() return D().edgeStyle end,
        set = function(key) D().edgeStyle = key end,
        getColor = function()
            local col = D().edgeColor or { 1, 1, 1, 1 }
            return col[1] or 1, col[2] or 1, col[3] or 1, col[4] or 1, col.class
        end,
        setColor = function(r, g, b, a, cls) D().edgeColor = NS.ClassColorTable(r, g, b, a, cls) end,
        getMatch = function() return D().edgeMatch ~= false end,
        setMatch = function(on) D().edgeMatch = on end,
        getSize = function() return D().edgeSize end,
        setSize = function(n) D().edgeSize = n end,
        matchColor = function() return AR.BadgeColor(D()) end,
        matchLabel = "Match the bar's colors",
        changed = function() Tab:RefreshAll() end,
    })
end

-- Builds the Frame & Fill sub-tab. Returns the fill texture and
-- background designers.
function Tab:BuildArt(c)
    self.artPart = "frame"
    self.artChooser = UI.Segment(c, ART_PARTS, function() return Tab.artPart end,
        function(v) Tab.artPart = v; Tab:RefreshArtTab() end, 92)
    UI.Row(c, -12, "Editing", self.artChooser, 14, 80)
    UI.Tooltip(self.artChooser, "Editing", "Frame: the frame round the bar. Fill texture: a picture over the fill (it can stay whole or be uncovered as the bar fills). Background: a picture under the fill that shows where the bar is empty" .. (AV.HasNyxFills() and " (either can be a Nyx fill)" or "") .. ". Backing: a painted slab behind the whole bar. Pip art (a picture for each pip, full or empty) is made on the Pip Studio tab.")
    self:BuildFrames(c)
    self.artEditor = BuildArtDesigner(c, -44, {
        get = function() return D().artLayer end,
        set = function(art) D().artLayer = art end,
        defaultBlend = "BLEND",
        part = "bar",
        extra = function(v, y, w)
            self.artFillSeg = RowC(v, y, "Fill", UI.Segment(v, FILL_MODE_CHOICES,
                function() return D().artLayerFill or "NONE" end,
                function(val) D().artLayerFill = (val == "REVEAL") and "REVEAL" or nil; Tab:RefreshDynamic() end, 90), 0, 110)
            UI.Tooltip(self.artFillSeg, "Fill", "Static: the art always shows whole, like a background. Reveal: more of the art shows as your resource fills, the same as a 3D model set to Reveal.")
            return y - 30
        end,
    })
    -- Background: the plain color (also on Colors) above the picture.
    self.bgColorRow = CreateFrame("Frame", nil, c)
    self.bgColorRow:SetSize(INNER_W, 24)
    self.bgColorRow:SetPoint("TOPLEFT", c, "TOPLEFT", 0, -44)
    self.bgColorRow.swatch = RowC(self.bgColorRow, 0, "Background color", UI.Swatch(self.bgColorRow, function()
        local col = D().bgColor or {}
        return col[1] or 0, col[2] or 0, col[3] or 0, col[4] or 1, col.class
    end, function(r, g, b, a, cls)
        D().bgColor = NS.ClassColorTable(r, g, b, a, cls)
        Tab:RefreshDynamic()
    end, true), 14, 130)
    self.bgSwatch = self.bgColorRow.swatch
    UI.Tooltip(self.bgColorRow.swatch.swatch, "Background color", "The plain color behind the bar, with its opacity. A picture chosen below is drawn over it.")
    self.backdropEditor = BuildArtDesigner(c, -74, {
        get = function() return D().artBackdrop end,
        set = function(art) D().artBackdrop = art end,
        defaultBlend = "BLEND",
        part = "bar",
        note = "Drawn under the fill, over the background color: it shows where the bar is empty. No picture: the background color alone." .. (AV.HasNyxFills() and " The Nyx fills work here too." or ""),
    })
    self.backingPanel = AV.UI.BarBackingPanel(c, {
        x = 14, y = -48, w = INNER_W - 28, noun = "bar",
        get = function() return D().backing end,
        set = function(b) D().backing = b end,
        changed = function() Tab:RefreshDynamic() end,
        vertical = function() return D().orientation == "VERTICAL" end,
    })
    return self.artEditor, self.backdropEditor
end

-- Shows the part chosen at the top of the Frame & Fill sub-tab.
function Tab:RefreshArtTab()
    if not self.artEditor then return end
    self.framePicker:Sync()
    local part = self.artPart
    self.framePicker:SetShown(part == "frame")
    self.artEditor:SetShown(part == "layer")
    self.backdropEditor:SetShown(part == "backdrop")
    self.bgColorRow:SetShown(part == "backdrop")
    if part == "backdrop" then self.bgColorRow.swatch:Refresh() end
    if self.backingPanel then
        self.backingPanel:SetShown(part == "backing")
        self.backingPanel:Sync()
    end
    self.artChooser:Refresh()
end

-- Redraws the Frame & Fill sub-tab.
function Tab:RefreshPipTab()
    self:RefreshArtTab()
end

--------------------------------------------------------------------------
-- Sub-tab: Icon & Ring
-- The badge on the bar: a circle or square with a ring round it, holding
-- the resource's percent or amount over a plain dark shape or an icon.
-- The shared Icon & Ring panel (Shared/Panels.lua): the icon and its ring
-- on the left; the ring glow, when the icon shows, and a sample on the
-- right. Its text is on Text & Spark.
--------------------------------------------------------------------------

-- Returns the draft's badge settings.
local function B()
    return AR.FillBadgeDefaults(D())
end

-- Builds the Icon & Ring sub-tab.
function Tab:BuildBadge(c)
    local function changed() Tab:RefreshDynamic() end
    self.iconPanel = Track(AV.BuildIconRing(c, COL_LX, -12, {
        getCfg = B, changed = changed, width = COL_LW, labelW = 90,
        keys = { show = "show", shape = "shape", place = "position", size = "size",
            ring = "showRing", ringArt = "ringArt", ringColor = "color", ringMatch = "matchBar" },
        defaults = { shape = "ROUND", place = "START", ring = true, ringArt = "DEFAULT" },
        shapes = BADGE_SHAPE_CHOICES, shapeW = 84, places = BADGE_PLACE_CHOICES, placeW = 84,
        sizeMin = AR.BADGE_MIN_SIZE, sizeMax = AR.BADGE_MAX_SIZE,
        after = {
            shape = function(st)
                st.inside = UI.Dropdown(st, 170, BADGE_INSIDE_CHOICES, function() return B().inside or "PLAIN" end,
                    function(v) B().inside = v; st.opts.changed("inside") end)
                st:Row("Inside", st.inside, { tip = "Plain is a very dark shade of the ring's color. Resource icon shows a picture for the bar's resource: mana, rage, maelstrom and so on. Class icon shows your class's round icon, with its own thin gold ring (turn on Show the ring to lay your colored ring over it). Hero talent shows the icon of the hero talents you are using, and changes when you switch them." })
            end,
        },
        notes = { ring = "Matched, it takes the bar's color; the shape inside is a darker shade." },
    }))
    UI.Tooltip(self.iconPanel.shape, "Shape", "Text only shows just the text, inside the bar, with no shape, icon or ring.")
    self.glowPanel = Track(AV.BuildIconRing(c, COL_RX, -12, {
        getCfg = B, changed = changed, width = COL_RW, labelW = 90,
        keys = { glow = "glow", glowColor = "glowColor", glowMatch = "glowMatch" },
        defaults = { glow = "NONE" },
        after = {
            glow = function(st)
                st:Section("When it shows")
                st.visible = UI.Dropdown(st, 170, BADGE_VISIBLE_CHOICES, function() return B().visibility or "ALWAYS" end,
                    function(v) B().visibility = v; st.opts.changed("visibility") end)
                st:Row("Icon shows", st.visible, { tip = "Below a percent shows the icon, ring and text only while the resource is under that percent: at 75, they are hidden at 75% and show at 74%. Above a percent is the other way round." })
                st.threshold = UI.Slider(st, 150, 1, 100, 1, function() return B().threshold or 75 end,
                    function(v) B().threshold = v; st.opts.changed("threshold") end,
                    function(v) return math.floor(v + 0.5) .. "%" end)
                st:Row("Percent", st.threshold, { showIf = function() return (B().visibility or "ALWAYS") ~= "ALWAYS" end })
                st.visibleNote = st:Note("", { showIf = function() return (B().visibility or "ALWAYS") ~= "ALWAYS" end }).fs
                st:Section("Sample")
                local box = UI.Panel(st, BADGE_BOX_W, BADGE_BOX_H)
                pcall(box.SetClipsChildren, box, true)
                st.box = box
                st:Line(box, { h = BADGE_BOX_H + 6 })
            end,
        },
    }))
    local ip, gp = self.iconPanel, self.glowPanel
    self.badgeShow, self.badgeShape, self.badgeInside, self.badgePlace, self.badgeSize = ip.show, ip.shape, ip.inside, ip.place, ip.size
    self.badgeRing, self.badgeRingArt, self.badgeColor, self.badgeMatch = ip.ring, ip.ringArt, ip.ringColor, ip.ringMatch
    self.badgeGlow, self.badgeGlowColor, self.badgeGlowMatch = gp.glow, gp.glowColor, gp.glowMatch
    self.badgeVisible, self.badgeThreshold, self.badgeVisibleNote = gp.visible, gp.threshold, gp.visibleNote
    self.badgeBox = gp.box
    self.badgeBar = AR.CreateBar("badgepreview", AR.FillConfigDefaults(UI.Copy(D())), { parent = gp.box })
end

-- Redraws the Icon & Ring note and the sample bar from the draft. The
-- sample is a short bar in the draft's colors with no model or art,
-- drawn smaller when the badge is too big for the box.
function Tab:RefreshBadge()
    if not self.badgeVisibleNote then return end
    local b = B()
    if b.visibility == "BELOW" then
        self.badgeVisibleNote:SetText(("Shows under %d%%. The sample always shows it."):format(b.threshold or 75))
    elseif b.visibility == "ABOVE" then
        self.badgeVisibleNote:SetText(("Shows over %d%%. The sample always shows it."):format(b.threshold or 75))
    else
        self.badgeVisibleNote:SetText("")
    end
    local bar = self.badgeBar
    if not bar or not self.draft then return end
    AR.Try("draw the icon and ring sample", function()
        local d = UI.Copy(self.draft)
        local vertical = d.orientation == "VERTICAL"
        d.width = vertical and math.min(d.width or 22, 26) or BADGE_SAMPLE_LENGTH
        d.height = vertical and BADGE_SAMPLE_LENGTH or math.min(d.height or 22, 26)
        d.model, d.artLayer, d.artBackdrop, d.pipArt, d.enabled, d.showText = { kind = "NONE", id = 0 }, nil, nil, nil, true, false
        bar.config = d
        bar.frame:SetScale(math.max(0.2, math.min(1, BADGE_SAMPLE_ROOM / b.size)))
        -- The sample's values start from this bar's, not from the bar
        -- shown before (a Stagger sample's 250000 as pips froze the game).
        bar.currentValue, bar.maxValue = SampleValues(d)
        bar:ApplyAll()
        bar:UpdateValue(SampleValues(d))
    end)
end

--------------------------------------------------------------------------
-- Sub-tab: Text & Spark
-- The shared Text & Spark panels: the bar's value text and its spark on
-- the left, the icon's text on the right.
--------------------------------------------------------------------------

-- Builds the Text & Spark sub-tab.
function Tab:BuildText(c)
    local function changed() Tab:RefreshDynamic() end
    self.textPanel = Track(AV.BuildTextSpark(c, COL_LX, -12, {
        getCfg = D, changed = changed, width = COL_LW, labelW = 90,
        texts = { { key = "showText", label = "Show the value as text", tip = "The amount on the bar, such as 72 / 100." } },
        keys = { spark = "sparkEnabled", sparkMode = "sparkShowMode", sparkSize = "sparkSize" },
        defaults = { sparkMode = "HIDE_EMPTY", sparkSize = "REGULAR" },
        sparkModes = SPARK_CHOICES, sparkSizes = SPARK_SIZE_CHOICES,
        notes = { spark = "The spark rides the moving edge of a smooth fill; bars in blocks have none." },
    }))
    local tp = self.textPanel
    UI.Tooltip(tp.sparkMode, "Spark shows", "When the spark shows. When the game hides your numbers in combat, Hide when empty may keep the spark showing.")
    UI.Tooltip(tp.sparkSize, "Spark size", "Regular is as tall as the bar. Large is a quarter taller, so it reaches a little past the bar's edges.")
    self.textCheck, self.sparkCheck, self.sparkMenu, self.sparkSize = tp.textChecks[1], tp.spark, tp.sparkMode, tp.sparkSize
    self.iconTextPanel = Track(AV.BuildTextSpark(c, COL_RX, -12, {
        getCfg = B, changed = changed, width = COL_RW, labelW = 90, textTitle = "Icon text",
        keys = { textShows = "text", textSize = "textSize", textColor = "textColor", font = "font" },
        defaults = { textShows = "PERCENT", textSize = "MEDIUM", font = "" },
        textShowsChoices = BADGE_TEXT_CHOICES, textSizeChoices = BADGE_SIZE_CHOICES,
        notes = { text = "The text in the icon (Icon & Ring), or on its own with Shape Text only." },
    }))
    local it = self.iconTextPanel
    self.badgeText, self.badgeTextSize, self.badgeTextColor, self.badgeFont = it.textShows, it.textSize, it.textColor, it.font
end

--------------------------------------------------------------------------
-- Sub-tab: Visibility
-- The shared Visibility panel (Shared/ShowWhen.lua): which specs and hero
-- talents the bar loads on, and the situations it shows in.
--------------------------------------------------------------------------

-- Builds the Visibility sub-tab.
function Tab:BuildShowWhen(c)
    self.showWhen = Track(AV.BuildShowWhen(c, 14, -14, { getCfg = D, changed = function() Tab:RefreshDynamic() end,
        width = INNER_W, noun = "bar" }))
end

--------------------------------------------------------------------------
-- Building the page
--------------------------------------------------------------------------

-- Shows one sub-tab's content.
function Tab:ShowSubTab(i)
    self.subTab = i
    UI.CloseMenu()
    for j, p in ipairs(self.subPanels) do p:SetShown(j == i) end
    if self.draft then self:RefreshDynamic() end
end

-- Builds the whole page.
function Tab:Build(page)
    self.page = page
    local heading = UI.Heading(page, "Resource Bars", "Health, power and class resources.")
    self.appliesTo = AV.UI.AppliesTo(page, heading, function() return "this character" end)
    self.appliesTo.limit = function() return Tab.presetButtons and Tab.presetButtons.dev end

    -- List of bars.
    local list = UI.At(UI.Panel(page, LIST_W, PAGE_H - 34), page, 0, -34)
    UI.At(UI.Text(list, "Bars", "GameFontNormal"), list, 10, -10)
    self.list, self.rows = list, {}
    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(_, delta)
        Tab.listOffset = Tab.listOffset - (delta or 0)
        Tab:RefreshList()
    end)
    self.emptyNote = UI.At(UI.Text(list, "No bars yet.", nil, UI.MUTED, LIST_W - 20), list, 10, -LIST_TOP - 4)
    -- + New and Duplicate side by side, Delete on its own row under them.
    local new = UI.Button(list, 93, 22, "+ New")
    new:SetPoint("BOTTOMLEFT", list, "BOTTOMLEFT", 8, 34)
    new:SetScript("OnClick", function() Tab:NewBar() end)
    local dup = UI.Button(list, 93, 22, "Duplicate")
    dup:SetPoint("BOTTOMRIGHT", list, "BOTTOMRIGHT", -8, 34)
    dup:SetScript("OnClick", function()
        if Tab.selectedGroup then
            local newG = AR.DuplicateGroup(Tab.selectedGroup)
            if newG then Tab:SelectGroup(newG) end
        else
            Tab:DuplicateBar()
        end
    end)
    UI.Tooltip(dup, "Duplicate", "Copies the selected bar as it was last saved, with every setting, a little lower on the screen. With a group's row chosen, copies the whole group.")
    local del = UI.Button(list, LIST_W - 16, 22, "Delete")
    del:SetPoint("BOTTOMLEFT", list, "BOTTOMLEFT", 8, 8)
    del:SetScript("OnClick", function() Tab:ConfirmDelete() end)
    self.newBtn, self.duplicateBtn, self.deleteBtn = new, dup, del
    -- Ready-made sets of bars (AR.BAR_SETS), above + New.
    local sets = UI.Dropdown(list, LIST_W - 16, function()
        local out = {}
        for i, set in ipairs(AR.AllBarSets()) do out[#out + 1] = { value = i, text = AR.BarSetLabel(set) } end
        for _, set in ipairs(AR.UserBarSets()) do
            out[#out + 1] = { value = "DELETE:" .. set.name, text = "Delete " .. set.name .. "..." }
        end
        return out
    end, function() return nil end, function(i)
        if type(i) == "string" and i:sub(1, 7) == "DELETE:" then
            local name = i:sub(8)
            AV.UI.Confirm("NYXSTUDIO_DELETE_BAR_SET", ("Delete your bar set \"%s\"? Bars already added stay."):format(name), "Delete", function()
                AR.DeleteBarSet(name)
            end)
            return
        end
        Tab:AddBarSet(i)
    end, { menuWidth = 400, maxRows = 16 })
    function sets:Refresh() self.text:SetText("Add a bar set...") end
    sets:Refresh()
    sets:SetPoint("BOTTOMLEFT", list, "BOTTOMLEFT", 8, 62)
    UI.Tooltip(sets, "Add a bar set", "Adds a ready-made group of bars made to sit together, such as Nyx's Special Delivery: a combined Stagger & Energy bar for Brewmaster monks. They are added as new bars you can change or delete.")
    self.barSetMenu = sets

    self.noBar = UI.At(UI.Text(page, "Click + New to make your first bar.", nil, UI.MUTED, EDIT_W), page, EDIT_X, -40)

    -- Editor.
    local editor = CreateFrame("Frame", nil, page)
    editor:SetAllPoints(page)
    self.editor = editor
    local nameLabel = UI.At(UI.Text(editor, "Name", nil, UI.LABEL), editor, EDIT_X, -38)
    self.nameBox = Track(UI.Edit(editor, 140,
        function() return D().name end,
        function(text) D().name = text; Tab:QueueLive() end))
    self.nameBox:SetPoint("LEFT", nameLabel, "RIGHT", 10, 0)
    self.shownCheck = Track(UI.At(UI.Check(editor, "Shown",
        function() return D().enabled ~= false end,
        function(v) D().enabled = v and true or false; Tab:QueueLive() end), editor, EDIT_X + 192, -36))

    self:BuildLivePreview(editor)
    self:BuildGroupEditor(page)

    self.strip = UI.At(UI.SubTabs(editor, SUB_TABS, function(i) Tab:ShowSubTab(i) end, SUB_WIDTHS), editor, EDIT_X, -96)
    local panel = UI.At(UI.Panel(editor, EDIT_W, PANEL_H), editor, EDIT_X, -124)
    self.panel = panel
    self.subPanels = {}
    for i = 1, #SUB_TABS do
        local c = CreateFrame("Frame", nil, panel)
        c:SetAllPoints(panel)
        c:Hide()
        self.subPanels[i] = c
    end
    local SUB = Tab.SUB
    self:BuildBasics(self.subPanels[SUB.basics])
    self:BuildPlace(self.subPanels[SUB.place])
    self:BuildColors(self.subPanels[SUB.colors])
    self:BuildBadge(self.subPanels[SUB.icon])
    self:BuildText(self.subPanels[SUB.text])
    self.artEditors = { self:BuildArt(self.subPanels[SUB.frame]) }
    self:BuildModel(self.subPanels[SUB.model])
    self:BuildShowWhen(self.subPanels[SUB.showWhen])
    self:BuildGroupTab(self.subPanels[SUB.group])

    -- "Load a preset..." at the top right, and the developer save button
    -- (developer mode only) left of it. Both belong to the chosen bar.
    self.presetButtons = AV.UI.PresetButtons(editor, {
        tool = "resources",
        onLoad = function(p)
            Tab:LoadLook(p.look)
            Tab:SetLoadedPreset(p.user and p.name or nil)
        end,
        snapshot = function() return Tab.draft and AV.SnapshotLook("resources", Tab.draft) end,
    })
    self.presetButtons.load:SetPoint("TOPRIGHT", editor, "TOPRIGHT", 0, -2)
    -- Import... and Export... (Shared/ImportExport.lua): the chosen bar's
    -- look as a text string.
    -- Only while Shared/ImportExport.lua is loaded.
    if AV.UI.ImportExportButtons then
        self.io = AV.UI.ImportExportButtons(editor, {
            tool = "resources", what = "resource bar",
            export = function() return Tab.draft and AV.SnapshotLook("resources", Tab.draft) end,
            import = function(data)
                if not Tab.draft then return false, "choose a bar first." end
                local look = AV.MatchKindsDeep(AV.KeepFields(data, AV.LOOK_FIELDS.resources), Tab.draft)
                if not look or not next(look) then return false, "it holds no resource bar settings." end
                Tab:LoadLook(look)
                return true
            end,
            exportNote = "The string holds the bar's look (size, colors, icon and ring, text, frame and fill, 3D model), not its resource or where it sits.",
            importNote = "Paste a NyxStudio resource bar string, then click Import. It goes on the bar you chose at once; Undo changes takes it back off.",
            importTip = "Paste a resource bar string someone shared. It goes on the bar you chose at once; Undo changes takes it back off.",
        })
        AV.UI.PlaceImportExport(self.io, self.presetButtons, editor)
        self.importButton, self.exportButton = self.io.import, self.io.export
        self.presetButtons.dev:SetPoint("RIGHT", self.io.import, "LEFT", -8, 0)
    else
        self.presetButtons.dev:SetPoint("RIGHT", self.presetButtons.load, "LEFT", -8, 0)
    end

    self.applyBar = UI.ApplyBar(editor, EDIT_W, "Changes show at once; Save also reloads a model.",
        function() Tab:Apply() end, function() Tab:Revert() end, function()
            AV.AskSaveUserPreset("resources", function() return Tab.draft and AV.SnapshotLook("resources", Tab.draft) end,
                "resource bar", function(saved) if saved then Tab:SetLoadedPreset(saved) end end)
        end, function() Tab:UpdateLoadedPreset() end)
    -- Changes apply at once; Save stays, to load a 3D model again (a
    -- model can need that to show). Revert is Undo changes.
    self.applyBar:SetInstant(true)
    UI.Tooltip(self.applyBar.apply, "Save", "Changes already show at once. Save also loads the bar's 3D model again a few times, for a model that does not show, and makes this the point Undo changes goes back to.")
    UI.Tooltip(self.applyBar.revert, "Undo changes", "Puts the bar back as it was at your last Save, or when you first chose it this session. Closing the window or choosing another bar does not change that.")
    UI.Tooltip(self.applyBar.saveAs, "Save as New Preset", "Keeps the bar in the editor under a name you choose, to load later onto any bar. It does not change your bar.")
    UI.Tooltip(self.applyBar.update, "Update Preset", "Saves the bar in the editor over the preset of yours you loaded or saved last, instead of making a second copy. It does not change your bar.")
    self.applyBar:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", EDIT_X, 0)

    self.built = true
    self.strip:Select(self.subTab)
end

-- Runs every time the tab is shown: keeps the choice when it still
-- exists, otherwise chooses the first bar.
function Tab:OnShow()
    if not AR.db then return end
    if not SavedConfig() then
        local first = FirstOwnBar()
        self.selectedId = first and first.config.id or nil
        self.draft = nil
    end
    if self.selectedId and not self.draft then self:LoadDraft() end
    -- Undo changes needs a snapshot of the bar shown (the first bar chosen
    -- here after a /reload had none, so changes, which show at once, could
    -- not be undone).
    local cfg = SavedConfig()
    if cfg and not (self.snapshot and self.snapshot.id == cfg.id) then self:UseUndoPoint() end
    self:RefreshList()
    self:ShowEditor()
    if self.draft then self:RefreshDynamic() end
end

NS:RegisterTab("resources", {
    build = function(page) Tab:Build(page) end,
    onShow = function(page) Tab:OnShow() end,
    onHide = function() UI.CloseMenu() end,
})
