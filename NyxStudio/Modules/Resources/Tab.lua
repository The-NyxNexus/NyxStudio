-- NyxStudio/Modules/Resources/Tab.lua
-- Last updated: December 24, 2026 9:51pm Pacific
--
-- The Resource Bars tab: the list of bars on the left and an editor for
-- the chosen bar on the right, with one row of tabs in the order every
-- tool uses (UI revamp, December 24, 2026): Basics (what it shows, size,
-- place, group), Fill (picture, colors, what is behind it, the big
-- cooldown), Frame (frame and backing), Icon, Text, Effects (3D model)
-- and Visibility. Pictures are art rows, picked in the gallery window
-- (Shared/ArtDesigner.lua). Edits go to a draft copy of the bar's
-- settings, which is written to the bar a moment after each change
-- (Tab:QueueLive): there is no Save and no Undo. Presets... at the foot
-- keeps, loads, imports and exports appearances.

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
local STRIP_Y, PANEL_Y = -110, -138
local PANEL_H = PAGE_H + PANEL_Y - 32
local INNER_W = EDIT_W - 28
local ROW_STEP = 28
-- How far a group's bars are indented under its row in the list.
local GROUP_INDENT = 14
local LIST_TOP = 32

-- The live preview box, right of the Name, Shown and Locked row.
local LIVE_X, LIVE_Y, LIVE_W, LIVE_H = EDIT_X + 330, -30, EDIT_W - 330, 48

-- The sub-tabs, in the order every tool uses.
local SUB_TABS = { "Basics", "Fill", "Liquid", "Frame", "Layers", "Icon", "Text", "Effects", "Visibility" }
local SUB_WIDTHS = { 72, 52, 68, 68, 70, 56, 56, 74, 84 }
-- Which tab each part is on.
Tab.SUB = { basics = 1, place = 1, group = 1, colors = 2, boost = 2, fill = 2, liquid = 3, frame = 4, layers = 5, icon = 6, text = 7, model = 8, showWhen = 9 }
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

local LIQUID_SHAPES = {
    { value = "BAR", text = "Bar" },
    { value = "ROUND", text = "Round" },
}
-- The liquid's settings; normal is the choice a bar starts with.
local LIQUID_STYLES = { normal = "NORMAL", { value = "NORMAL", text = "Normal" }, { value = "FLAT", text = "Flat" } }
local LIQUID_TEXTURES = { normal = "SWIRLS", { value = "SWIRLS", text = "Swirls" }, { value = "SMOOTH", text = "Smooth" } }
local LIQUID_THICK = { normal = "NORMAL", { value = "WATERY", text = "Watery" }, { value = "NORMAL", text = "Normal" }, { value = "THICK", text = "Thick" } }
local LIQUID_GLOWS = { normal = "SOFT", { value = "OFF", text = "Off" }, { value = "SOFT", text = "Soft" }, { value = "STRONG", text = "Strong" } }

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
local MOTION_CHOICES = { { value = "GLIDE", text = "Smooth" }, { value = "JUMP", text = "Instant" }, { value = "DRAIN", text = "Drain" } }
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
-- kept; it is written to the bar at once.
function Tab:LoadLook(look)
    local d = self.draft
    if not d then return end
    AV.ApplyLook("resources", d, look)
    AR.FillConfigDefaults(d)
    for _, e in ipairs(self.artEditors or {}) do e:Load() end
    self:RefreshAll()
end

-- Remembers which of the player's presets the editor came from (name, or
-- nil), so Presets..., Update can save over it.
function Tab:SetLoadedPreset(name)
    self.loadedPreset = name
end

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
    self:RefreshDynamic()
end

-- Redraws the parts that depend on several settings at once: notes,
-- labels, the previews, the presets and the art rows.
function Tab:RefreshDynamic()
    local d = self.draft
    if not d or not self.built then return end
    local width = d.width
    AV.FixBorderSettings(d)
    if d.width ~= width then UI.Refresh(self.controls) end
    self:SyncAnimShape()
    self:RefreshBasics()
    self:RefreshPlace()
    self:RefreshColors()
    self:RefreshModel()
    for _, e in ipairs(self.artEditors) do e:RefreshState() end
    self:RefreshArtTab()
    self:RefreshBadge()
    self:RefreshBoost()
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
    d.xFrac, d.yFrac = AV.DeriveFracOffset(d.x or 0, d.y or 0, target:GetWidth(), target:GetHeight(), d)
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
    -- What Tab:Revert goes back to.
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

-- What Tab:Revert goes back to, by bar id (no button uses it since the UI
-- revamp; the tests do): each bar's settings when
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

-- Puts the bar back as it was at its last Tab:Apply (or when it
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
    for _, k in ipairs({ "anchorFrameName", "snapped", "point", "relativePoint", "x", "y", "xFrac", "yFrac" }) do d[k] = bar.config[k] end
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
    return math.floor((PAGE_H - 34 - LIST_TOP - 96) / ROW_STEP)
end

-- Returns the list's entries in order: a group's row, then its bars
-- (indented), then bars in no group; each { kind = "group" | "bar", id,
-- indent }.
function Tab:ListEntries()
    local out, seen = {}, {}
    for _, bar in ipairs(AR.BarManager and AR.BarManager:GetOrderedBars() or {}) do
        local gid = bar.config.groupId
        if AR.IsPipGroup(bar.config) or not AR.db.bars[bar.config.id] then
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
                if AR.Library and #AR.Library.OtherUsers(cfg.libraryId) > 0 then note = "shared" end
                -- So does a bar that shows only on other specs.
                if shown and AR.LoadsNow and not AR.LoadsNow(cfg) then note = "other specs" end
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
    AV.ArtWindow:Close(true)
    self:FlushLive()
    self.selectedGroup = nil
    if id ~= self.selectedId then
        self.loadedPreset = nil
        if self.presetButtons then self.presetButtons:SetLastLoaded(nil) end
        end
    self.selectedId = id
    UI.CloseMenu()
    self:LoadDraft()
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
    self:RefreshShared()
end

-- The line under the name: who else uses this bar, and the button that
-- makes a copy for the spec in use.
function Tab:RefreshShared()
    if not self.sharedNote then return end
    local cfg = SavedConfig()
    local text, shared = "", false
    if cfg and AR.Library then text, shared = AR.Library.SharedNote(cfg) end
    self.sharedNote:SetText(text)
    local specID = AR.CurrentSpecID and AR.CurrentSpecID()
    self.copyForSpec:SetShown(shared and specID ~= nil)
    if specID then self.copyForSpec:SetText("Make a copy for " .. (AR.SpecInfo(specID))) end
end

-- Asks, then runs fn: for anything that replaces the chosen bar's whole
-- appearance (a preset, an import, another bar's appearance), since there
-- is no Undo. Names the characters a shared bar changes for. what is the
-- question.
function Tab:AskReplace(what, fn)
    local cfg = SavedConfig()
    if not cfg then return end
    local others = AR.Library and AR.Library.OtherUsers(cfg.libraryId) or {}
    local text = what .. " The appearance it has now is replaced"
        .. (#others > 0 and (", on " .. AV.JoinNames(others) .. " too") or "") .. ". Save it as a preset first to keep it."
    AV.UI.Confirm("NYXSTUDIO_RESOURCES_REPLACE", text, "Replace it", fn)
end

-- "Make a copy for (spec)": see AR.CopyForSpec.
function Tab:CopyForSpec()
    self:FlushLive()
    local from = SavedConfig()
    if not from then return end
    local was = from.name
    local id = AR.CopyForSpec(from.id)
    if not id then return end
    self:DropUndoPoints()
    self:Select(id)
    NS.Print(("made %s, your own to change. It takes the place of %s on this spec."):format(AR.db.bars[id].name, was or "the shared bar"))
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
function Tab:BuildGroupTab(c, w)
    UI.Section(c, "Group", 14, -12, w)
    self.groupMenu = UI.Dropdown(c, 200, GroupChoices, function()
        local cfg = SavedConfig()
        return cfg and cfg.groupId or 0
    end, function(v)
        local id = Tab.selectedId
        if not id then return end
        if v == -1 then
            AV.UI.NamePrompt:Open({ title = "New group", text = "Group " .. ((AR.db.nextGroupId or 0) + 1),
                note = "The bar goes in the new group. Put other bars in it from their own Basics tab.",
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
    RowC(c, -38, "In group", self.groupMenu, 14, 110)
    UI.Tooltip(self.groupMenu, "In group", "Bars in the same group move as one and show together in the list. Pick New group..., then put the other bars in it from their own Basics tab. Changes take effect at once.")
    self.groupHint = UI.At(UI.Text(c, "This bar is in no group. Bars in a group move, show and copy as one, such as a health bar and its power bar.", nil, UI.MUTED, w - 110), c, 124, -66)
    self.groupMembers = UI.At(UI.Text(c, "", nil, UI.MUTED, w - 110), c, 124, -66)
    self.groupOpen = UI.At(UI.Button(c, 150, 22, "Group settings..."), c, 124, -112)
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
    UI.Tooltip(self.groupDrag, "Dragging one bar moves the whole group", "With Move Mode on, drag any bar of the group and the others follow when you let go. Turn off to place one bar by itself.")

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

-- Adds a library bar to this character: as it is (copy false, linked) or
-- as a copy to change, and chooses it.
function Tab:AddLibraryBar(lid, copy, name)
    local id = AR.Library.AddFrom(lid, copy, name)
    if not id then return end
    local cfg = AR.db.bars[id]
    -- A pip group goes to Pip Studio's list.
    if cfg.pipStudio then
        local AP = NS:Module("pips")
        if AP.Tab and AP.Tab.Select then AP.Tab:Select(id) end
        NS.Print(copy and ("added the pip group %s, your own copy to change. Click Move Mode to place it."):format(cfg.name)
            or ("added the pip group %s from your library. Changes to it show on every character using it. Click Move Mode to place it."):format(cfg.name))
        return
    end
    local bars = AR.BarManager:GetOrderedBars()
    self.listOffset = math.max(0, #bars - VisibleRows())
    self:Select(id)
    NS.Print(copy and ("added %s, your own copy to change. Click Move Mode to place it."):format(cfg.name)
        or ("added %s from your bar library. Changes to it show on every character using it. Click Move Mode to place it."):format(cfg.name))
end

-- Asks whether to use a library bar as it is or start a copy of it.
function Tab:AskLibraryBar(lid)
    local e = AR.Library.Get(lid)
    if not e then return end
    if type(StaticPopupDialogs) == "table" and not StaticPopupDialogs.NYXSTUDIO_LIBRARY_BAR then
        StaticPopupDialogs.NYXSTUDIO_LIBRARY_BAR = {
            text = "%s",
            button1 = "Use it",
            button2 = "Cancel",
            button3 = "Duplicate",
            OnAccept = function(_, data) if data then Tab:AddLibraryBar(data.id, false) end end,
            OnAlt = function(_, data) if data then Tab:AddLibraryBar(data.id, true) end end,
            timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
        }
    end
    local text = ("Add \"%s\"?\n\nUse it: the same one as on your other characters; a change to it changes it everywhere it's used.\n\nDuplicate: your own copy to change, named \"%s\"."):format(
        e.name or "", AR.Library.CopyName(e.look))
    if type(StaticPopup_Show) == "function" then
        StaticPopup_Show("NYXSTUDIO_LIBRARY_BAR", text, nil, { id = lid })
    end
end

-- Makes a new bar and chooses it.
function Tab:NewBar(resource)
    local id = AR.NewBar(resource)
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
    NS.Print(("added %s: %d bars in a group, near the middle of the screen. Click Move Mode to place them."):format(set.name, #ids))
end

-- Animated fill shape (AR.ANIM_RATIO, Modules/Resources/Bar.lua): a bar
-- with a Nyx animated fill keeps a 16:1 shape, locked on the Basics
-- tab, unless the player chose to size it freely.

-- After the fill texture or background changed: picking a first animated
-- fill gives the bar the 16:1 shape (keeping its length).
function Tab:AnimShapeAfterArt(was)
    local d = self.draft
    if not d or was or not AR.UsesAnimatedFill(d) then return end
    if not d.animShapeFree and not AR.HasAnimShape(d) then AR.FitAnimShape(d) end
    self:SyncAnimShape()
    UI.Refresh(self.controls)
end

-- When the fill texture becomes a Nyx animated fill, the background
-- becomes its companion Nyx background (the same painting's dark
-- background), unless the bar has a background of its own that isn't a
-- Nyx background. Requested December 14, 2026.
function Tab:CompanionBackground()
    local d = self.draft
    local new = d and AV.CompanionBack(d.artLayer, d.artBackdrop)
    if not new then return false end
    d.artBackdrop = new
    for _, e in ipairs(self.artEditors or {}) do UI.Refresh(e.controls) end
    return true
end

-- Keeps the size panel's ratio lock in step with the draft: locked to
-- 16:1 while the bar has an animated fill (and isn't sized freely).
function Tab:SyncAnimShape()
    local st, d = self.sizePanel, self.draft
    if not (st and d) then return end
    if AR.UsesAnimatedFill(d) and not d.animShapeFree then
        st.ratio = AR.AnimLockRatio(d)
        self.animRatioOn = true
    elseif self.animRatioOn then
        st.ratio = nil
        self.animRatioOn = nil
    end
    if st.keepShape then st.keepShape:Refresh() end
end

-- "Lock the ratio" on a bar with an animated fill: ticking brings back
-- the 16:1 shape; unticking asks first. Returns true when it took over.
function Tab:AnimShapeLock(on, st)
    local d = self.draft
    if not (d and AR.UsesAnimatedFill(d)) then return false end
    if on then
        d.animShapeFree = nil
        if not AR.HasAnimShape(d) then AR.FitAnimShape(d) end
        self:SyncAnimShape()
        self:RefreshAll()
        return true
    end
    AV.UI.Confirm("NYXSTUDIO_ANIM_SHAPE", AV.ANIM_SHAPE_QUESTION, "Size freely", function()
        local dd = Tab.draft
        if not dd then return end
        dd.animShapeFree = true
        Tab:SyncAnimShape()
        Tab:RefreshAll()
    end)
    return true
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
        text = "Delete the resource bar \"%s\" from " .. AV.MyLabel() .. "? It stays in your bar library, for your other characters.",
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
    UI.Section(c, "What it shows", COL_LX, -12, COL_LW)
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
            local was = D().resource
            D().resource = v
            AR.FitDefaultBackground(D())
            if v ~= was then AR.SoulCountBadge(D()) end
            UI.Refresh(Tab.controls)
            Tab:RefreshDynamic()
        end, { menuWidth = 280 }), COL_LX, 90)
    self.elvNote = UI.At(UI.Text(c, "The ElvUI appearance is on. To avoid showing the same resource twice, turn off ElvUI's own class and power bars in ElvUI's options (UnitFrames).", nil, UI.GOLD, INNER_W), c, 14, -(PANEL_H - 36))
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
    self.sizePanel = Track(AV.BuildSizePosition(c, COL_LX, -74, {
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
            shapeLock = function(on, st) return Tab:AnimShapeLock(on, st) end,
            after = function(st)
                -- Sizes in the animated fills' 16:1 shape.
                st.animSize = UI.Dropdown(st, 160, AV.AnimSizeChoices(), function() return AR.AnimSizeOf(D()) end, function(v)
                    local d = D()
                    if AR.SetAnimSize(d, v) then
                        d.animShapeFree = nil
                        Tab:SyncAnimShape()
                        st.opts.changed("size")
                        Tab:RefreshAll()
                    end
                end, { placeholder = "Your own size" })
                st:Row("Fill sizes", st.animSize, { showIf = function() return AR.UsesAnimatedFill(D()) end,
                    tip = "Sizes in the 16:1 shape Nyx animated fills are painted in." })
                st:Note("This bar has a Nyx animated fill, so it keeps the 16:1 shape the fill is painted in. Untick Lock the ratio to size it freely.",
                    { showIf = function() local d = D(); return AR.UsesAnimatedFill(d) and not d.animShapeFree end, lines = 3 })
                st:Note("This size stretches the animated fill. Tick Lock the ratio to give the bar its 16:1 shape back.",
                    { color = UI.GOLD, showIf = function() local d = D(); return AR.UsesAnimatedFill(d) and d.animShapeFree and not AR.HasAnimShape(d) end })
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

-- What the gallery window puts back on Cancel: the whole draft as it is
-- now (a picked fill can bring a background and a size with it).
local function HoldDraft()
    local id, was = Tab.selectedId, Tab.draft and UI.Copy(Tab.draft)
    return function()
        local d = Tab.draft
        if not (d and was) or Tab.selectedId ~= id then return end
        for k in pairs(d) do if was[k] == nil then d[k] = nil end end
        for k, v in pairs(was) do d[k] = v end
        for _, e in ipairs(Tab.artEditors or {}) do e:Load() end
        Tab:RefreshAll()
    end
end

-- Builds the color part of the Fill tab (left column, from y down).
function Tab:BuildColors(c, y)
    local X, LW = COL_LX, 100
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
    self.fillSwatch = RowC(c, y, "Color", UI.Swatch(c, ColorGetter("fillColor"), ColorSetter("fillColor")), X, LW)
    self.fillBlend = Track(UI.At(UI.Check(c, "Blend into a second color",
        function() return D().fillBlend end,
        function(v) D().fillBlend = v and true or false; Tab:RefreshColors() end), c, X + LW, y - 28))
    self.fillToSwatch = RowC(c, y - 52, "Second color", UI.Swatch(c, ColorGetter("fillColor2"), ColorSetter("fillColor2")), X, LW)
    self.gradientDir = RowC(c, y - 80, "Direction", UI.Segment(c, GRADIENT_DIRS, function() return AR.GradientDir(D()) end, function(val)
        local d = D()
        d.fillGradientDir = (val ~= AR.GradientDir({ orientation = d.orientation })) and val or nil
        Tab:RefreshColors()
    end, 80), X, LW)
    UI.Tooltip(self.gradientDir, "Direction", "Which way the blend runs: Horizontal goes from the first color on the left to the second on the right; Vertical goes from the bottom to the top. A blend across the bar shows whole on every part of the fill.")
    self.fillOpacity = RowC(c, y - 108, "Opacity", UI.Slider(c, 150, AR.FILL_OPACITY_MIN * 100, 100, 5,
        function() return math.floor((D().fillOpacity or 1) * 100 + 0.5) end,
        function(v) D().fillOpacity = v / 100; Tab:RefreshColors() end,
        function(v) return math.floor(v + 0.5) .. "%" end), X, LW)
    UI.Tooltip(self.fillOpacity, "Fill opacity", "How solid the fill is. Lower it to let what is behind show through the filled part of the bar.")
    self.schemeOpen = UI.Button(c, 90, 20, "Choose...")
    self.motionSeg = RowC(c, y - 164, "Movement", UI.Segment(c, MOTION_CHOICES,
        function() return D().motion or "GLIDE" end,
        function(val) D().motion = val; Tab:RefreshDynamic() end, 62), X, LW)
    UI.Tooltip(self.motionSeg, "Movement", "How the bar gets to a new amount. Smooth: it slides there. Instant: it jumps. Drain: it jumps, and the part you spent drains away behind it. Points don't slide.")
    UI.Row(c, y - 136, "Scheme", self.schemeOpen, X, LW)
    self.schemeOpen:SetScript("OnClick", function() Tab.artEditor:Open("SCHEMES") end)
    UI.Tooltip(self.schemeOpen, "Color schemes", "Ready-made pairs of colors, the same ones as the cast bar, and your own.")
    self.presetState = UI.Text(c, "", nil, UI.MUTED)
    self.presetState:SetPoint("LEFT", self.schemeOpen, "RIGHT", 10, 0)
    self.colorNote = UI.At(UI.Text(c, "", nil, UI.MUTED, COL_LW), c, X, y - 192)
end

-- Builds the Color schemes tab of the gallery window: the bar in its
-- colors, every scheme, and saving your own.
function Tab:BuildSchemes(c, w)
    local pv = UI.At(CreateFrame("Frame", nil, c), c, 0, -4)
    pv:SetSize(w, 18)
    pv.bg = pv:CreateTexture(nil, "BORDER")
    pv.bg:SetAllPoints(pv)
    pv.fill = pv:CreateTexture(nil, "ARTWORK")
    pv.fill2 = pv:CreateTexture(nil, "ARTWORK")
    pv.pips = {}
    pv.text = pv:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    pv.text:SetPoint("CENTER", pv, "CENTER", 0, 0)
    self.colorPreview = pv
    UI.At(UI.Text(c, "Sets the fill's two colors. The cast bar has the same schemes.", nil, UI.MUTED, w - 270), c, 0, -36)
    self.chips = UI.PresetGrid(c, 0, -60, 6, function(preset) Tab:UsePreset(preset) end)
    NS.OnColorSchemesChanged(function() if Tab.draft then Tab:RefreshColors() end end)
    self.schemeButtons = UI.SchemeButtons(c, w - 248, -32,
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
        self.colorNote:SetText("Stagger bars turn green, yellow and red by themselves.")
    elseif AR.LiquidOf(d) then
        self.colorNote:SetText(AR.LiquidOf(d).key == "PLAIN" and "The liquid uses these colors and covers the picture." or "The liquid covers the picture and the colors.")
    else
        self.colorNote:SetText(d.artLayer and "The picture covers the color, except where it is see-through."
            or "Right-click a color for your class color.")
    end
    self:RefreshLiquid()
    self.artFillSeg:SetAlpha(d.artLayer and 1 or UI.DISABLED_ALPHA)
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
    local function Draw(bar, size)
        bar.config = d
        local w, h = math.max(1, d.width or 200), math.max(1, d.height or 22)
        -- A border reaches past the bar, so the box fits it too.
        local o = AV.BarBorderOutset(d)
        -- So does a backing (Modules/Pips/Backings.lua).
        o = math.max(o, NS:Module("pips").BackingReach(d.backing))
        -- So do a liquid's branches.
        o = math.max(o, AR.LiquidReach(d))
        -- So does the icon and ring; the bar moves over so both stay
        -- centered.
        local l, r, t, b = AR.BadgeReach(d)
        l, r, t, b = math.max(o, l), math.max(o, r), math.max(o, t), math.max(o, b)
        w, h = w + l + r, h + t + b
        bar.previewShift = { (l - r) / 2, (b - t) / 2 }
        local scale = math.min(2, (size[1] - 4) / w, (size[2] - 4) / h)
        bar.frame:SetScale(math.max(0.05, scale))
        -- Start from this bar's sample values, not the bar shown before.
        bar.currentValue, bar.maxValue = SampleValues(d)
        bar:ApplyAll()
        bar:UpdateValue(SampleValues(d))
    end
    AR.Try("draw the live preview", Draw, bar, self.liveSize)
    -- The Liquid tab's big one, made when the tab is first opened.
    if self.liquidHost and self.subTab == Tab.SUB.liquid then
        if not self.liquidBar then self.liquidBar = AR.CreateBar("liquidpreview", AR.FillConfigDefaults(UI.Copy(d)), { parent = self.liquidHost }) end
        AR.Try("draw the liquid preview", Draw, self.liquidBar, self.liquidSize)
    end
end

--------------------------------------------------------------------------
-- Sub-tab: Cooldown
-- The big cooldown look (Modules/Resources/Boost.lua): the bar's fill
-- colors and fill texture while one of the player's big cooldowns runs.
--------------------------------------------------------------------------

-- The draft's big cooldown settings.
local function BO() return D().boost end

-- Redraws after a big cooldown setting changed.
local function BoostChanged()
    if AR.Boost then AR.Boost.Check() end
    local d = Tab.draft
    if d and AR.Boost then AR.Boost.Set(d, nil, AR.boostPreview[d] and d.boost.enabled) end
    Tab:RefreshDynamic()
    Tab:RefreshLivePreview(true)
end

-- Builds the big cooldown part of the Fill tab (right column, from y
-- down).
function Tab:BuildBoost(c, y)
    local X, LW = COL_RX, 100
    UI.Section(c, "During a big cooldown", X, y, COL_RW)
    self.boostOn = Track(UI.At(UI.Check(c, "Change this bar while a big cooldown runs",
        function() return BO().enabled end,
        function(v) BO().enabled = v and true or false; BoostChanged() end), c, X, y - 26))
    local function choices()
        local list = { { value = 0, text = "Pick for my spec" } }
        for _, e in ipairs(AR.Boost and AR.Boost.Choices() or {}) do
            list[#list + 1] = { value = e.cooldownID, text = e.name }
        end
        return list
    end
    self.boostMenu = RowC(c, y - 50, "Cooldown", UI.Dropdown(c, 220, choices,
        function() return BO().cooldownID or 0 end,
        function(v) BO().cooldownID = (v ~= 0) and v or nil; BoostChanged() end, { menuWidth = 280, maxRows = 16 }), X, LW)
    UI.Tooltip(self.boostMenu, "Cooldown", "Which of your tracked buffs changes the bar. Pick for my spec uses your spec's big cooldown (Avatar, Metamorphosis, Ascendance and the like) when it is tracked. NyxStudio sees the cooldown in combat through the game's Cooldown Manager, so it has to be on Tracked Buffs or Tracked Bars in the game's Cooldown Settings. Buffs other players cast on you (Bloodlust, Heroism) can't be tracked, so they can't be used.")
    self.boostFollow = UI.At(UI.Text(c, "", nil, UI.LABEL, COL_RW), c, X, y - 74)
    local function ColorGetter(key)
        return function()
            local col = BO()[key] or { 1, 1, 1, 1 }
            return col[1], col[2], col[3], col[4] or 1, col.class
        end
    end
    local function ColorSetter(key)
        return function(r, g, b, a, cls)
            BO()[key] = NS.ClassColorTable(r, g, b, a, cls)
            BoostChanged()
        end
    end
    self.boostColor = RowC(c, y - 102, "Color", UI.Swatch(c, ColorGetter("fillColor"), ColorSetter("fillColor")), X, LW)
    self.boostColor2 = RowC(c, y - 154, "Second color", UI.Swatch(c, ColorGetter("fillColor2"), ColorSetter("fillColor2")), X, LW)
    self.boostBlend = Track(UI.At(UI.Check(c, "Blend into a second color",
        function() return BO().blend end,
        function(v) BO().blend = v and true or false; BoostChanged() end), c, X + LW, y - 130))
    UI.At(UI.Text(c, "Picture", nil, UI.LABEL), c, X, y - 190)
    self.boostArt = AV.UI.ArtRow(c, {
        rowX = X + LW, rowY = y - 182, rowW = COL_RW - LW, title = "Fill during a big cooldown", nyx = true,
        forWhat = function() return D().name end, hold = HoldDraft, empty = "The bar's own",
        get = function() return BO().fillArt end, set = function(a) BO().fillArt = a end,
        changed = function() BoostChanged() end,
        defaults = function() local a = AV.CreateDefaultArtLayerConfig(); a.blend = "BLEND"; return a end,
        target = function() return ArtTarget("bar") end,
        look = true, defaultBlend = "BLEND", forgetOnRemove = true,
    })
    self.boostArt.RefreshState = self.boostArt.Sync
    self.boostPreview = UI.At(UI.Check(c, "Show it on the preview above",
        function() local d = Tab.draft; return d and AR.boostPreview[d] == true or false end,
        function(v)
            local d = Tab.draft
            if not d then return end
            AR.boostPreview[d] = v and true or nil
            BoostChanged()
        end), c, X + LW, y - 216)
    Track(self.boostPreview)

    -- The glow behind the pips or round a smooth bar (Bar.lua).
    self.boostGlow = Track(UI.At(UI.Check(c, "Glow",
        function() return BO().glow ~= false end,
        function(v) BO().glow = v and true or false; BoostChanged() end), c, X + LW, y - 242))
    UI.Tooltip(self.boostGlow, "Glow while it runs", "A soft glow behind each pip, or round the outside of a smooth bar. It shows even when painted pips or a fill texture hide the fill colors.")
    self.boostPulse = Track(UI.At(UI.Check(c, "Pulse",
        function() return BO().glowPulse == true end,
        function(v) BO().glowPulse = v and true or false; BoostChanged() end), c, X + LW + 90, y - 242))
    UI.Tooltip(self.boostPulse, "Pulse", "The glow brightens and fades slowly while the cooldown runs.")
    self.boostGlowColor = RowC(c, y - 268, "Glow color", UI.Swatch(c, ColorGetter("glowColor"), ColorSetter("glowColor")), X, LW)
    UI.Tooltip(self.boostGlowColor, "Glow color", "White by default. Pick any color to tint the glow.")
    self.boostGlowMatch = Track(UI.At(UI.Check(c, "Match the bar",
        function() return BO().glowMatch == true end,
        function(v) BO().glowMatch = v and true or false; BoostChanged() end), c, X + LW, y - 294))
    UI.Tooltip(self.boostGlowMatch, "Match the bar", "The glow takes the color the bar has while the cooldown runs: its fill color above, or the main color of a painted fill.")
    local function shapes()
        local list = {}
        for _, e in ipairs(AR.BOOST_GLOW_SHAPES or {}) do list[#list + 1] = { value = e.key, text = e.text } end
        return list
    end
    self.boostShape = RowC(c, y - 320, "Glow shape", UI.Dropdown(c, 220, shapes,
        function() return BO().glowShape or AR.BOOST_GLOW_SHAPE_DEFAULT end,
        function(v) BO().glowShape = v; BoostChanged() end, { menuWidth = 260 }), X, LW)
    UI.Tooltip(self.boostShape, "Glow shape", "The glow's shape round a smooth bar. Pips always glow round.")
end

-- Shows which tracked buff the bar follows.
function Tab:RefreshBoost()
    local d = self.draft
    if not (d and self.boostFollow) then return end
    local b = d.boost or {}
    local text
    if not b.enabled then
        text = ""
    else
        if AR.Boost then AR.Boost.Learn() end
        local name = AR.Boost and AR.Boost.ResolvedName(d)
        if name then
            text = "Following: |cffffffff" .. name .. "|r"
        elseif b.cooldownID then
            text = "|cffffd100That buff isn't in your Cooldown Manager right now.|r"
        else
            text = "|cffffd100None of your spec's big cooldowns is tracked yet. Add it in the game's Cooldown Settings, or pick one above.|r"
        end
    end
    self.boostFollow:SetText(text)
    for _, w in ipairs({ self.boostMenu, self.boostColor, self.boostColor2, self.boostBlend, self.boostArt.row, self.boostPreview, self.boostGlow }) do
        if w then w:SetAlpha(b.enabled and 1 or UI.DISABLED_ALPHA) end
    end
    self.boostColor2:SetAlpha((b.enabled and b.blend) and 1 or UI.DISABLED_ALPHA)
    local glowOn = b.enabled and b.glow ~= false
    for _, w in ipairs({ self.boostPulse, self.boostGlowColor, self.boostGlowMatch, self.boostShape }) do
        if w then w:SetAlpha(glowOn and 1 or UI.DISABLED_ALPHA) end
    end
    if b.glowMatch then self.boostGlowColor:SetAlpha(UI.DISABLED_ALPHA) end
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

-- Builds an art row on c. opts are AV.UI.ArtRow's.
local function BuildArtRow(c, opts)
    opts.changed = function() Tab:RefreshDynamic() end
    opts.defaults = function()
        local a = AV.CreateDefaultArtLayerConfig()
        a.blend = opts.defaultBlend
        return a
    end
    opts.target = function() return ArtTarget("bar") end
    opts.forWhat = function() return D().name end
    opts.hold = HoldDraft
    opts.look, opts.nyx, opts.forgetOnRemove, opts.defaultBlend = true, true, true, "BLEND"
    local md = AV.UI.ArtRow(c, opts)
    md.RefreshState = md.Sync
    return md
end

--------------------------------------------------------------------------
-- Tab: Fill
-- Left: the fill's picture and colors. Right: what is behind the fill, and
-- how it all changes during a big cooldown.
--------------------------------------------------------------------------

-- Builds the Fill tab. Returns its art rows.
function Tab:BuildFill(c)
    local LW = 100
    UI.Section(c, "Fill", COL_LX, -12, COL_LW)
    UI.At(UI.Text(c, "Picture", nil, UI.LABEL), c, COL_LX, -44)
    self.artEditor = BuildArtRow(c, {
        rowX = COL_LX + LW, rowY = -36, rowW = COL_LW - LW, title = "Fill",
        get = function() return D().artLayer end,
        set = function(art) local was = AR.UsesAnimatedFill(D()); D().artLayer = art; Tab:CompanionBackground(); Tab:AnimShapeAfterArt(was) end,
        schemes = function(v, w) Tab:BuildSchemes(v, w) end,
    })
    self.artFillSeg = RowC(c, -72, "It shows", UI.Segment(c, FILL_MODE_CHOICES,
        function() return D().artLayerFill or "NONE" end,
        function(val) D().artLayerFill = (val == "REVEAL") and "REVEAL" or nil; Tab:RefreshDynamic() end, 90), COL_LX, LW)
    UI.Tooltip(self.artFillSeg, "It shows", "Static: the picture always shows whole. Reveal: more of it shows as your resource fills.")
    self:BuildColors(c, -104)

    UI.Section(c, "Behind the fill", COL_RX, -12, COL_RW)
    self.bgSwatch = RowC(c, -38, "Color", UI.Swatch(c, function()
        local col = D().bgColor or {}
        return col[1] or 0, col[2] or 0, col[3] or 0, col[4] or 1, col.class
    end, function(r, g, b, a, cls)
        D().bgColor = NS.ClassColorTable(r, g, b, a, cls)
        Tab:RefreshDynamic()
    end, true, { tight = true }), COL_RX, LW)
    UI.Tooltip(self.bgSwatch.swatch, "Color", "The plain color behind the fill, with its opacity: it shows where the bar is empty.")
    UI.At(UI.Text(c, "Picture", nil, UI.LABEL), c, COL_RX, -74)
    self.backdropEditor = BuildArtRow(c, {
        rowX = COL_RX + LW, rowY = -66, rowW = COL_RW - LW, title = "Behind the fill", nyxBacks = true,
        get = function() return D().artBackdrop end,
        set = function(art) local was = AR.UsesAnimatedFill(D()); D().artBackdrop = art; Tab:AnimShapeAfterArt(was) end,
        note = "Drawn under the fill, over the background color: it shows where the bar is empty.",
    })
    self:BuildBoost(c, -112)
    return self.artEditor, self.backdropEditor, self.boostArt
end

--------------------------------------------------------------------------
-- Tab: Liquid
-- Left: which liquid, its glass and, for one in any color, its colors and
-- style. Right: a big preview, ready-made liquids, mix-ins and glitter.
--------------------------------------------------------------------------

local LIQUID_VIEW_H = 220

-- Returns the draft's liquid settings (an empty table when it has none).
local function LQ() return D().liquid or {} end

function Tab:BuildLiquid(c)
    local X, R, LW = COL_LX, COL_RX, 100
    local function Put(key, v)
        if D().liquid then D().liquid[key] = v; Tab:RefreshDynamic() end
    end
    UI.Section(c, "Liquid", X, -12, COL_LW)
    self.liquidMenu = RowC(c, -38, "Fill with", UI.Dropdown(c, 150, AR.LIQUID_CHOICES,
        function() return LQ().pick or "NONE" end,
        function(v) AR.SetLiquid(D(), v); Tab:RefreshAll() end), X, LW)
    UI.Tooltip(self.liquidMenu, "Fill with", "Turns the bar into a glass of moving liquid that rises and falls with your resource, in combat too. Dreamgrove, Galaxy, Constellations and Snap Crackle Pop are ready painted. Any color is yours to mix. Rows of points can't use it.")
    self.liquidShape = RowC(c, -64, "Shape", UI.Segment(c, LIQUID_SHAPES,
        function() return LQ().shape or "BAR" end,
        function(v) if D().liquid then AR.SetLiquidShape(D(), v); Tab:RefreshAll() end end, 90), X, LW)
    UI.Tooltip(self.liquidShape, "Shape", "Round turns a long bar into a round glass that fills from the bottom. Give it a different width and height for an oval. Bar puts the old size back.")
    local function Part(key)
        return function() return D().liquid ~= nil and LQ()[key] ~= false end, function(on)
            -- Only "off" is written down ("x and false or nil" is always nil).
            if on then Put(key, nil) else Put(key, false) end
        end
    end
    local fg, fs = Part("frame")
    self.liquidFrame = Track(UI.At(UI.Check(c, "Its own frame", fg, fs), c, X + LW, -90))
    UI.Tooltip(self.liquidFrame, "Its own frame", "Dreamgrove's woven branches, or a metal rim on any other round glass. The other long bars use the Frame tab.")
    local lg, ls = Part("life")
    self.liquidLife = Track(UI.At(UI.Check(c, "", lg, ls), c, X + LW + 118, -90))
    UI.Tooltip(self.liquidLife, "Extras", "What lives in the painted ones: Dreamgrove's moths, lights and blossoms, Galaxy's twinkles and shooting stars, the constellations, and the lightning in Snap Crackle Pop.")
    self.liquidCalm = Track(UI.At(UI.Check(c, "Calm lightning, no flashes",
        function() return LQ().calm == true end, function(on) Put("calm", on or nil) end), c, X + LW, -112))
    UI.Tooltip(self.liquidCalm, "Calm lightning", "Snap Crackle Pop only: the bolts glow up and fade slowly instead of flashing.")

    UI.Section(c, "Color and style", X, -140, COL_LW)
    local function Fill(key)
        return UI.Swatch(c, function()
            local col = D()[key] or { 1, 1, 1, 1 }
            return col[1], col[2], col[3], col[4] or 1, col.class
        end, function(r, g, b, a, cls)
            D()[key] = NS.ClassColorTable(r, g, b, a, cls)
            Tab:RefreshColors()
        end)
    end
    self.liquidColor = RowC(c, -166, "Color", Fill("fillColor"), X, LW)
    self.liquidTwo = Track(UI.At(UI.Check(c, "Two colors, deep to surface",
        function() return D().fillBlend end,
        function(v) D().fillBlend = v and true or false; Tab:RefreshColors() end), c, X + LW, -192))
    self.liquidColor2 = RowC(c, -216, "Surface color", Fill("fillColor2"), X, LW)
    local function Seg(y, label, choices, key, w)
        return RowC(c, y, label, UI.Segment(c, choices,
            function() return LQ()[key] or choices.normal end,
            function(v) Put(key, v ~= choices.normal and v or nil) end, w), X, LW)
    end
    self.liquidStyle = Seg(-244, "Style", LIQUID_STYLES, "style", 90)
    UI.Tooltip(self.liquidStyle, "Style", "Flat: plain color with clean waves, no shading.")
    self.liquidTexture = Seg(-270, "Texture", LIQUID_TEXTURES, "texture", 90)
    self.liquidThick = Seg(-296, "Thickness", LIQUID_THICK, "thick", 70)
    UI.Tooltip(self.liquidThick, "Thickness", "Watery splashes quickly, Thick rolls slowly like honey.")
    self.liquidGlow = Seg(-322, "Glow", LIQUID_GLOWS, "glow", 70)
    self.liquidFoam = Track(UI.At(UI.Check(c, "Foam on top",
        function() return LQ().foam == true end, function(on) Put("foam", on or nil) end), c, X + LW, -348))
    UI.Tooltip(self.liquidFoam, "Foam on top", "A head of foam, like a beer. It's gone while the glass is full.")

    -- The big preview.
    local view = UI.At(UI.Panel(c, COL_RW, LIQUID_VIEW_H), c, R, -12)
    local host = CreateFrame("Frame", nil, view)
    host:SetPoint("TOPLEFT", view, "TOPLEFT", 2, -2)
    host:SetPoint("BOTTOMRIGHT", view, "BOTTOMRIGHT", -2, 2)
    pcall(host.SetClipsChildren, host, true)
    self.liquidHost, self.liquidSize = host, { COL_RW - 12, LIQUID_VIEW_H - 12 }

    UI.Section(c, "Ready-made", R, -240, COL_RW)
    self.liquidPicks = {}
    local each = math.floor((COL_RW - 12) / 4)
    for i, p in ipairs(AR.LIQUID_PRESETS) do
        local b = UI.At(UI.Button(c, each, 20, p.name), c, R + ((i - 1) % 4) * (each + 4), -264 - math.floor((i - 1) / 4) * 24)
        b:SetScript("OnClick", function()
            if AR.IsSegmented(D()) then return end
            AR.UseLiquidPreset(D(), p)
            Tab:RefreshAll()
        end)
        self.liquidPicks[i] = b
    end

    UI.Section(c, "Mix-ins", R, -318, COL_RW)
    self.liquidMix = RowC(c, -342, "Drop in", UI.Dropdown(c, 150, AR.LIQUID_MIX_CHOICES,
        function() return LQ().mix or "NONE" end, function(v) Put("mix", v ~= "NONE" and v or nil) end, { maxRows = 14 }), R, LW)
    local function Percent(v) return math.floor(v + 0.5) .. "%" end
    self.liquidMixSize = RowC(c, -368, "Size", UI.Slider(c, 110, 50, 200, 10,
        function() return LQ().mixSize or 100 end, function(v) Put("mixSize", v) end, Percent), R, LW)
    self.liquidMixAmount = RowC(c, -392, "Amount", UI.Slider(c, 110, 10, 100, 10,
        function() return LQ().mixAmount or 50 end, function(v) Put("mixAmount", v) end, Percent), R, LW)
    local function OwnColor(key, default)
        return UI.Swatch(c, function()
            local col = LQ()[key] or default()
            return col[1], col[2], col[3], 1, col.class
        end, function(r, g, b, a, cls) Put(key, NS.ClassColorTable(r, g, b, 1, cls)) end)
    end
    local function RainbowCheck(key, y)
        return Track(UI.At(UI.Check(c, "Rainbow", function() return LQ()[key] == true end, function(on) Put(key, on or nil) end), c, R + LW + 134, y))
    end
    self.liquidMixColor = RowC(c, -416, "Color", OwnColor("mixColor", function() local k = AR.LIQUID_MIX[LQ().mix or ""]; return k and k.color or { 1, 1, 1 } end), R, LW)
    self.liquidMixRainbow = RainbowCheck("mixRainbow", -416)

    UI.Section(c, "Glitter", R, -448, COL_RW)
    self.liquidGlitter = RowC(c, -474, "Flakes", UI.Segment(c, AR.LIQUID_GLITTER_CHOICES,
        function() return LQ().glitter or "NONE" end, function(v) Put("glitter", v ~= "NONE" and v or nil) end, 60), R, LW)
    self.liquidGlitterAmount = RowC(c, -500, "Amount", UI.Slider(c, 110, 10, 100, 10,
        function() return LQ().glitterAmount or 60 end, function(v) Put("glitterAmount", v) end, Percent), R, LW)
    self.liquidGlitterColor = RowC(c, -524, "Color", OwnColor("glitterColor", function() return { 1, 1, 1 } end), R, LW)
    self.liquidGlitterRainbow = RainbowCheck("glitterRainbow", -524)
end

-- Dims what the chosen liquid doesn't use.
function Tab:RefreshLiquid()
    local d = self.draft
    if not d or not self.liquidMenu then return end
    local def = AR.LiquidOf(d)
    local function Dim(on, ...)
        for _, ctl in ipairs({ ... }) do ctl:SetAlpha(on and 1 or UI.DISABLED_ALPHA) end
    end
    local plain = def ~= nil and def.key == "PLAIN"
    local l = d.liquid or {}
    Dim(not AR.IsSegmented(d), self.liquidMenu, unpack(self.liquidPicks))
    Dim(def ~= nil, self.liquidShape)
    Dim(def ~= nil and (not def.metal or l.shape == "ROUND"), self.liquidFrame)
    self.liquidLife.label:SetText(def and def.life or "Extras")
    self.liquidLife:SetShown(def == nil or def.life ~= nil)
    self.liquidCalm:SetShown(def ~= nil and def.bolts == true)
    Dim(def ~= nil, self.liquidLife)
    Dim(l.life ~= false, self.liquidCalm)
    Dim(plain, self.liquidColor, self.liquidTwo, self.liquidStyle, self.liquidThick, self.liquidGlow, self.liquidFoam, self.liquidMix, self.liquidGlitter)
    Dim(plain and d.fillBlend, self.liquidColor2)
    Dim(plain and l.style ~= "FLAT", self.liquidTexture)
    Dim(plain and l.mix ~= nil, self.liquidMixSize, self.liquidMixAmount, self.liquidMixRainbow)
    Dim(plain and l.mix ~= nil and not l.mixRainbow, self.liquidMixColor)
    Dim(plain and l.glitter ~= nil, self.liquidGlitterAmount, self.liquidGlitterRainbow)
    Dim(plain and l.glitter ~= nil and not l.glitterRainbow, self.liquidGlitterColor)
end

--------------------------------------------------------------------------
-- Tab: Frame
-- The frame round the bar.
--------------------------------------------------------------------------

function Tab:BuildFrames(c)
    UI.Section(c, "Frame", 14, -12, INNER_W)
    self.framePicker = AV.UI.BorderPicker(c, {
        x = 14, y = -38, w = INNER_W, h = 170,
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
        matchLabel = "Match the ring color", matchWhat = "the ring color",
        getMatchBar = function() return D().edgeMatchBar == true end,
        setMatchBar = function(on) D().edgeMatchBar = on or nil end,
        barColor = function() return AR.BarRGB(D()) end,
        changed = function() Tab:RefreshAll() end,
    })
end

-- Builds the Layers tab: art over and under the bar
-- (Shared/LayersPanel.lua).
function Tab:BuildLayers(c)
    self.layers = AV.UI.LayersPanel(c, {
        x = 14, y = -12, w = INNER_W, h = PANEL_H - 24, noun = "bar", title = "Your bar",
        owner = RealBar,
        rect = function(bar, l) return AV.BarBackingRect(l, bar.frame:GetWidth() or 0, bar.frame:GetHeight() or 0) end,
        redraw = function(bar) AV.ApplyBarBacking(bar, D().backing) end,
        get = function() return D().backing end,
        set = function(b) D().backing = b end,
        changed = function() AV.FixBarBacking(D().backing); Tab:RefreshDynamic() end,
        id = function() return Tab.selectedId end,
        forWhat = function() return D().name end,
        vertical = function() return D().orientation == "VERTICAL" end,
        padMin = AV.BAR_BACKING_PAD_MIN, padMax = AV.BAR_BACKING_PAD_MAX, padDefault = AV.BAR_BACKING_PAD_DEFAULT,
    })
end

-- Redraws the Frame tab.
function Tab:RefreshArtTab()
    if not self.framePicker then return end
    self.framePicker:Sync()
    if self.subTab == Tab.SUB.layers then self.layers:Sync() end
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
        keepColor = true,
        sizeMin = AR.BADGE_MIN_SIZE, sizeMax = AR.BADGE_MAX_SIZE,
        after = {
            shape = function(st)
                st.inside = UI.Dropdown(st, 170, BADGE_INSIDE_CHOICES, function() return B().inside or "PLAIN" end,
                    function(v) B().inside = v; st.opts.changed("inside") end)
                st:Row("Inside", st.inside, { tip = "Plain is a very dark shade of the ring's color. Resource icon shows a picture for the bar's resource: mana, rage, maelstrom and so on. Class icon shows your class's round icon, with its own thin gold ring (your Edge is laid over it). Hero talent shows the icon of the hero talents you are using, and changes when you switch them." })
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
    self.badgeEdge, self.badgeColor, self.badgeMatch = ip.edge, ip.ringColor, ip.ringMatch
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
        notes = { text = "The text in the icon (Icon tab), or on its own with Shape Text only." },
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
    if i == Tab.SUB.liquid then self.liveDrawn = nil end
    if self.draft then self:RefreshDynamic() end
end

-- Builds the whole page.
function Tab:Build(page)
    self.page = page
    local heading = UI.Heading(page, "Resource Bars", "Health, power and class resources.")
    self.appliesTo = AV.UI.AppliesTo(page, heading, function() return AV.MyLabel() end)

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
    -- + New beside the title; Gallery..., Add a bar set..., Duplicate and
    -- Delete at the foot.
    local new = UI.Button(list, 80, 20, "+ New", true)
    new:SetPoint("TOPRIGHT", list, "TOPRIGHT", -8, -7)
    new:SetScript("OnClick", function() AR.NewWindow:Open() end)
    UI.Tooltip(new, "New bar", "Use a bar you've made on another character, start from a copy of one, or start fresh.")
    local dup = UI.Button(list, 120, 22, "Duplicate")
    dup:SetPoint("BOTTOMLEFT", list, "BOTTOMLEFT", 8, 8)
    dup:SetScript("OnClick", function() Tab:DuplicateBar() end)
    UI.Tooltip(dup, "Duplicate", "Copies the selected bar as it was last saved, with every setting, a little lower on the screen. The copy is a separate bar, named after your spec, class and resource, so changes to it don't touch the bar it came from. With a group's row chosen, copies the whole group.")
    local del = UI.Button(list, 120, 22, "Delete")
    del:SetPoint("BOTTOMRIGHT", list, "BOTTOMRIGHT", -8, 8)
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
    sets:SetPoint("BOTTOMLEFT", list, "BOTTOMLEFT", 8, 36)
    UI.Tooltip(sets, "Add a bar set", "Adds a ready-made group of bars made to sit together, such as Nyx's Special Delivery: a combined Stagger & Energy bar for Brewmaster monks. They are added as new bars you can change or delete.")
    self.barSetMenu = sets
    -- The bar gallery (Gallery.lua): every bar in the account's bar
    -- library, from any character or class, as live previews, to copy a
    -- look from or add (December 20, 2026).
    local lib = UI.Button(list, LIST_W - 16, 22, "Gallery...")
    lib:SetPoint("BOTTOMLEFT", list, "BOTTOMLEFT", 8, 62)
    lib:SetScript("OnClick", function() AR.Gallery:Open() end)
    UI.Tooltip(lib, "Bar gallery", "Every resource bar you've made on any character, as previews. Copy appearance puts one's appearance on the bar you chose (any resource). Add puts the bar itself on this character, as it is (shared) or as a copy of your own, for a resource your class has.")
    self.galleryButton = lib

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

    -- Who else uses this bar (Library.lua), with a copy for this spec.
    self.sharedNote = UI.At(UI.Text(editor, "", nil, UI.MUTED, EDIT_W - 230), editor, EDIT_X, -88)
    self.sharedNote:SetWordWrap(false)
    self.copyForSpec = UI.Button(editor, 210, 22, "Make a copy for this spec", true)
    self.copyForSpec:SetPoint("TOPRIGHT", editor, "TOPRIGHT", 0, -83)
    self.copyForSpec:SetScript("OnClick", function() Tab:CopyForSpec() end)
    UI.Tooltip(self.copyForSpec, "Make a copy for this spec", "Makes a bar of your own from this one, in the same spot, that shows only on this spec. The shared bar stops showing on this spec here and stays as it is everywhere else.")
    self:BuildLivePreview(editor)
    self:BuildGroupEditor(page)

    self.strip = UI.At(UI.SubTabs(editor, SUB_TABS, function(i) Tab:ShowSubTab(i) end, SUB_WIDTHS), editor, EDIT_X, STRIP_Y)
    local panel = UI.At(UI.Panel(editor, EDIT_W, PANEL_H), editor, EDIT_X, PANEL_Y)
    self.panel = panel
    self.subPanels = {}
    for i = 1, #SUB_TABS do
        local c = CreateFrame("Frame", nil, panel)
        c:SetAllPoints(panel)
        c:Hide()
        self.subPanels[i] = c
    end
    local SUB = Tab.SUB
    local basics = self.subPanels[SUB.basics]
    self:BuildBasics(basics)
    self:BuildPlace(basics)
    local group = CreateFrame("Frame", nil, basics)
    group:SetPoint("TOPLEFT", basics, "TOPLEFT", COL_RX - 14, -230)
    group:SetSize(COL_RW + 28, 150)
    self:BuildGroupTab(group, COL_RW)
    self.artEditors = { self:BuildFill(self.subPanels[SUB.fill]) }
    self:BuildLiquid(self.subPanels[SUB.liquid])
    self:BuildFrames(self.subPanels[SUB.frame])
    self:BuildLayers(self.subPanels[SUB.layers])
    self:BuildBadge(self.subPanels[SUB.icon])
    self:BuildText(self.subPanels[SUB.text])
    self:BuildModel(self.subPanels[SUB.model])
    self:BuildShowWhen(self.subPanels[SUB.showWhen])

    -- Presets... at the foot: saving, loading, Import and Export
    -- (Shared/LookPresets.lua, Shared/ImportExport.lua).
    self.presetButtons = AV.UI.PresetButtons(editor, {
        tool = "resources",
        onLoad = function(p)
            Tab:AskReplace("Put the preset \"" .. tostring(p.name) .. "\" on this bar?", function()
                Tab:LoadLook(p.look)
                Tab:SetLoadedPreset(p.user and p.name or nil)
            end)
        end,
        snapshot = function() return Tab.draft and AV.SnapshotLook("resources", Tab.draft) end,
    })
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
            exportNote = "The string holds the bar's appearance (size, colors, icon and ring, text, frame and fill, 3D model), not its resource or where it sits.",
            importNote = "Paste a NyxStudio resource bar string, then click Import. It replaces the appearance of the bar you chose, on every character sharing it. Save it as a preset first to keep what it has now.",
            importTip = "Paste a resource bar string someone shared. It replaces the appearance of the bar you chose.",
        })
        self.importButton, self.exportButton = self.io.import, self.io.export
    end
    self.presetsMenu = AV.UI.PresetsMenu(editor, {
        buttons = self.presetButtons, io = self.io,
        saveAs = function()
            AV.AskSaveUserPreset("resources", function() return Tab.draft and AV.SnapshotLook("resources", Tab.draft) end,
                "resource bar", function(saved) if saved then Tab:SetLoadedPreset(saved) end end)
        end,
        update = function() Tab:UpdateLoadedPreset() end,
        loaded = function() local n = Tab.loadedPreset; return n and AV.UserPresets("resources")[n] ~= nil and n or nil end,
    })
    self.presetsMenu:SetPoint("BOTTOMRIGHT", editor, "BOTTOMRIGHT", 0, 2)
    self.saveNote = UI.Text(editor, "Changes save as you go.", nil, UI.MUTED)
    self.saveNote:SetPoint("BOTTOMLEFT", editor, "BOTTOMLEFT", EDIT_X, 6)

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
    -- Tab:Revert needs a snapshot of the bar shown (the first bar chosen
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
    onHide = function() UI.CloseMenu(); AV.ArtWindow:Close(true) end,
})
