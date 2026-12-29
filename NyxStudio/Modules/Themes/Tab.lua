-- NyxStudio/Modules/Themes/Tab.lua
-- Last updated: December 24, 2026 2:44am Pacific
--
-- The Themes tab: the list of pieces on the left and an editor for the
-- chosen piece on the right, with three tabs (December 24, 2026): Art (the
-- picture or 3D model, and its colors), Basics (size, turn, place and
-- group) and Visibility. Edits go to a draft copy of the piece's settings,
-- written to the piece at once (Tab:WriteLive): there is no Save and no
-- Undo. Drag a piece onto a group in the list, or onto another piece, to
-- group them. Presets... at the foot keeps, loads, imports and exports
-- every piece as a set. A group is several pieces moved, layered, copied
-- and deleted as one; its row opens its own settings.

local ADDON_NAME, NS = ...
local AV = NS.AV
local UI = NS.UI
local T = NS:Module("themes")

local Tab = {}
T.Tab = Tab

--------------------------------------------------------------------------
-- Layout
-- Sizes in pixels inside the 788 x 588 page.
--------------------------------------------------------------------------

local PAGE_W = NS.PAGE_WIDTH or 788
local PAGE_H = NS.PAGE_HEIGHT or 588
local LIST_W = 210
local LIST_ROW_W, LIST_ROW_H, LIST_STEP = 194, 26, 28
local EDIT_X = 222
local EDIT_W = PAGE_W - EDIT_X
local PANEL_Y = -92
local PANEL_H = PAGE_H - 92 - 32
local CTRL_X = 134            -- where controls start after a row label
local INNER_W = EDIT_W - 28   -- width of section rules inside a panel
local NUDGE_RANGE = 1500

local SUB_TABS = { "Art", "Basics", "Visibility" }
local SUB_TAB_WIDTHS = { 52, 66, 84 }
Tab.SUB = { source = 1, colors = 1, place = 2, group = 2, showWhen = 3 }
-- The most pieces an imported set may bring.
Tab.IMPORT_MAX_PIECES = 50

local DELETE_DIALOG = "NYXSTUDIO_THEMES_DELETE_PIECE"
local DELETE_ALL_DIALOG = "NYXSTUDIO_THEMES_DELETE_ALL_PIECES"
local DELETE_GROUP_DIALOG = "NYXSTUDIO_THEMES_DELETE_GROUP"
local LOAD_SET_DIALOG = "NYXSTUDIO_THEMES_LOAD_SET"

--------------------------------------------------------------------------
-- State
--------------------------------------------------------------------------

local selectedID       -- ID of the piece in the editor, or nil
local selectedGroupID  -- ID of the group whose settings show, or nil
local draft            -- the editor's copy of that piece's settings
local ratio            -- width / height while "Lock the ratio" is on
local positionEdited   -- true once the draft's position was changed in the editor
local listOffset = 0   -- first piece shown in the list
local currentSubTab = 1

-- Every control that redraws from the draft, refreshed together.
local controls = {}
local w = {}           -- named widgets
Tab.widgets = w

-- Settings shown by the controls while nothing is selected.
local EMPTY = T.CreateDefaultPieceConfig(0)

-- Returns the draft, or the empty settings when nothing is selected.
local function D()
    return draft or EMPTY
end

-- Returns the draft's source table.
local function Src()
    return D().source
end

-- Returns the draft's model settings, creating them when missing.
local function Model()
    local src = Src()
    if type(src.model) ~= "table" then src.model = T.CreateDefaultModelConfig() end
    return src.model
end

-- Returns the selected piece, or nil.
local function SelectedPiece()
    return selectedID and T.PieceManager:GetPiece(selectedID) or nil
end

-- Returns the group whose settings show, or else the group the selected
-- piece is in, or nil.
local function SelectedGroup()
    if selectedGroupID then return T.GroupByID(selectedGroupID) end
    local piece = SelectedPiece()
    return piece and T.GroupByID(piece.config.groupID) or nil
end

-- The group settings' controls, redrawn by Tab:RefreshGroupEditor.
local groupControls = {}

-- Adds a control to the group settings' refresh list and returns it.
local function GC(control)
    groupControls[#groupControls + 1] = control
    return control
end

-- Adds a control to the refresh list and returns it.
local function C(control)
    controls[#controls + 1] = control
    return control
end

--------------------------------------------------------------------------
-- Text helpers
--------------------------------------------------------------------------

-- Sets fs to text, shortened with "..." when it is wider than nine
-- tenths of maxW, so the text always fits its space with a little to
-- spare (fonts differ slightly between systems). Cuts only between whole
-- characters.
local function FitText(fs, text, maxW)
    text = tostring(text or "")
    fs:SetText(text)
    if not maxW or maxW <= 0 then return end
    maxW = maxW * 0.9
    local sw = fs:GetStringWidth()
    if type(sw) ~= "number" or sw <= maxW then return end
    local n = #text
    while n > 1 do
        n = n - 1
        while n > 1 and text:byte(n + 1) and text:byte(n + 1) >= 128 and text:byte(n + 1) < 192 do
            n = n - 1
        end
        fs:SetText(text:sub(1, n) .. "...")
        local now = fs:GetStringWidth()
        if type(now) ~= "number" or now <= maxW then return end
    end
end

-- Returns the friendly name of an anchor target ("the screen" for none).
local function TargetName(frameName)
    if not frameName or frameName == "" then return "the screen" end
    local e = AV.SmartAnchorEntry and AV.SmartAnchorEntry(frameName)
    if e then return "the " .. e.label:lower() end
    return AV.AnchorPickerPrettyName and AV.AnchorPickerPrettyName(frameName) or frameName
end

--------------------------------------------------------------------------
-- Draft
--------------------------------------------------------------------------

-- Loads the selected piece's saved settings into a fresh draft.
local function LoadDraft()
    local piece = SelectedPiece()
    if piece then
        draft = UI.Copy(piece.config)
        T.FillPieceDefaults(draft)
    else
        draft = nil
    end
    positionEdited = false
end

-- Selects a piece (or nothing) and loads it into the editor. The "keep in
-- step" ratio and the chosen preset belong to one piece, so they clear.
function Tab:Select(id)
    selectedID = id
    selectedGroupID = nil
    ratio = nil
    LoadDraft()
    self:TakeSnapshot()
    self:RefreshAll()
end

-- Remembers the selected piece's saved settings: what Undo changes
-- returns to.
function Tab:TakeSnapshot()
    local piece = SelectedPiece()
    self.snapshot = piece and { id = selectedID, cfg = UI.Copy(piece.config) } or nil
end

-- Returns true when the draft would load a 3D model by a game file number
-- the piece does not have yet.
local function NewFileModel(piece)
    local m = Src().kind == "MODEL" and Src().model
    local saved = piece.config.source and piece.config.source.model or {}
    return m and m.kind == "FILEID" and not (saved.kind == "FILEID" and tonumber(saved.id) == tonumber(m.id))
end

-- Writes the draft into the piece at once and redraws it. A 3D model
-- picked by file number is checked against the game's list first; one that
-- isn't on it is not used.
function Tab:WriteLive()
    local piece = SelectedPiece()
    if not piece or not draft then return end
    if positionEdited then
        local target = AV.ResolveAnchorTarget(draft)
        draft.xFrac, draft.yFrac = AV.DeriveFracOffset(draft.x or 0, draft.y or 0, target:GetWidth(), target:GetHeight(), draft)
        positionEdited = false
    end
    if NewFileModel(piece) then
        AV.ConfirmFileIDModel(tonumber(Src().model.id), nil, function()
            draft.source.model = UI.Copy(piece.config.source and piece.config.source.model or T.CreateDefaultModelConfig())
            T.FillPieceDefaults(draft)
        end)
    end
    local cfg = UI.Copy(draft)
    UI.CopyInto(piece.config, cfg)
    piece:ApplyAll()
    T.RegisterTarget(piece)
end

-- Shows a group's settings in place of the piece editor.
function Tab:SelectGroup(gid)
    if not T.GroupByID(gid) then return end
    UI.CloseMenu()
    selectedID = nil
    draft = nil
    self.snapshot = nil
    selectedGroupID = gid
    self:RefreshAll()
end

-- Returns the ID of the group whose settings show, or nil. Used by tests.
function Tab:GetSelectedGroup()
    return selectedGroupID
end

-- Returns true when any piece of the group is shown.
local function GroupShown(gid)
    for _, piece in ipairs(T.GroupPieces(gid)) do
        if piece.config.enabled ~= false then return true end
    end
    return false
end

-- Shows or hides every piece of a group.
function Tab:SetGroupShown(gid, on)
    for _, piece in ipairs(T.GroupPieces(gid)) do
        piece.config.enabled = on and true or false
        if piece.id == selectedID and draft then draft.enabled = piece.config.enabled end
        piece:ApplyAll()
    end
    self:RefreshAll()
end

-- Returns the ID of the piece in the editor, and the draft. Used by tests.
function Tab:GetSelection()
    return selectedID, draft
end

-- Runs after every edit: writes it to the piece at once and redraws the
-- editor from the draft.
function Tab:Changed()
    self:WriteLive()
    self:RefreshEditor()
    if self.list then self:RefreshList() end
end

-- Saves the draft into the piece and redraws it. The position is turned
-- into fractions of the anchor target's size only when it was edited
-- here, so a piece whose target is missing keeps its saved offset.
local function SaveDraft()
    local piece = SelectedPiece()
    if not piece or not draft then return end
    if positionEdited then
        local target = AV.ResolveAnchorTarget(draft)
        draft.xFrac, draft.yFrac = AV.DeriveFracOffset(draft.x or 0, draft.y or 0, target:GetWidth(), target:GetHeight(), draft)
    end
    UI.CopyInto(piece.config, draft)
    piece:ApplyAll()
    T.RegisterTarget(piece)
    LoadDraft()
    Tab:TakeSnapshot()
    Tab:RefreshAll()
end

-- Save: saves the draft. A 3D model loaded by a game file number
-- the piece does not already have is confirmed first
-- (AV.ConfirmFileIDModel); Cancel puts the saved model back in the draft.
function Tab:Apply()
    local piece = SelectedPiece()
    if not piece or not draft then return end
    local m = Model()
    local saved = piece.config.source and piece.config.source.model or {}
    local newFile = Src().kind == "MODEL" and m.kind == "FILEID"
        and not (saved.kind == "FILEID" and tonumber(saved.id) == tonumber(m.id))
    if not newFile then
        SaveDraft()
        return
    end
    local forID = selectedID
    AV.ConfirmFileIDModel(tonumber(m.id), function()
        if selectedID == forID then SaveDraft() end
    end, function()
        if selectedID ~= forID or not draft then return end
        draft.source.model = UI.Copy(saved)
        T.FillPieceDefaults(draft)
        Tab:RefreshAll()
    end)
end

-- Undo changes: puts the piece back as it was when it was selected (or
-- last saved).
function Tab:Revert()
    local piece = SelectedPiece()
    if piece and self.snapshot and self.snapshot.id == selectedID then
        UI.CopyInto(piece.config, self.snapshot.cfg)
        piece:ApplyAll()
        T.RegisterTarget(piece)
    end
    LoadDraft()
    self:RefreshAll()
end

--------------------------------------------------------------------------
-- Source changes
--------------------------------------------------------------------------

--------------------------------------------------------------------------
-- Position changes
--------------------------------------------------------------------------

-- Gives the draft the picture's shape when a new picture is picked, or
-- its crop or turn changes (T.ShapeToPicture), and keeps "keep in step"
-- and size matching in step with the new size.
function Tab:ShapeToPicture(before, after)
    local d = draft
    if not d or not T.ShapeToPicture(d, before, after) then return end
    if ratio then ratio = d.width / d.height end
    self:RematchSize()
end

-- Attaches the draft to a common spot (a key of AV.SMART_ANCHORS, such
-- as "@Minimap"), with no offset. Its frame is found again each time, so
-- the piece lands in the same place on ElvUI, Bartender4, Dominos or the
-- default UI.
function Tab:AttachToSpot(key)
    if not draft then return end
    if key == nil or key == "" then return self:AttachToScreen() end
    draft.anchorFrameName = key
    draft.x, draft.y, draft.xFrac, draft.yFrac = 0, 0, 0, 0
    positionEdited = true
    self:Changed()
end

-- Turns size matching on or off. On keeps the piece's current share of
-- what it is attached to (see T.ApplyMatchedSize), so nothing jumps.
function Tab:SetMatchSize(on)
    local d = draft
    if not d then return end
    if not on then
        d.matchWidth, d.matchHeight = nil, nil
    else
        local target = AV.ResolveNamedFrame(d.anchorFrameName)
        local tw = target and target:GetWidth() or 0
        local th = target and target:GetHeight() or 0
        if tw <= 0 or th <= 0 then return end
        d.matchWidth = (d.width or tw) / tw
        d.matchHeight = (d.height or th) / th
    end
    positionEdited = true
    self:Changed()
end

-- Keeps size matching in step with a width or height set by hand: the
-- new size becomes the new share of the target.
function Tab:RematchSize()
    local d = draft
    if not d or (d.matchWidth == nil and d.matchHeight == nil) then return end
    local target = AV.ResolveNamedFrame(d.anchorFrameName)
    local tw = target and target:GetWidth() or 0
    local th = target and target:GetHeight() or 0
    if tw > 0 then d.matchWidth = (d.width or tw) / tw end
    if th > 0 then d.matchHeight = (d.height or th) / th end
end

-- Attaches the draft to the screen, with no offset.
function Tab:AttachToScreen()
    if not draft then return end
    draft.anchorFrameName = nil
    draft.x, draft.y, draft.xFrac, draft.yFrac = 0, 0, 0, 0
    positionEdited = true
    self:Changed()
end

-- Puts the draft in the exact center of the screen.
function Tab:ResetPosition()
    if not draft then return end
    draft.anchorFrameName = nil
    draft.point, draft.relativePoint = "CENTER", "CENTER"
    draft.x, draft.y, draft.xFrac, draft.yFrac = 0, 0, 0, 0
    positionEdited = true
    self:Changed()
end

-- Returns the sentence that describes the two anchor points, with the
-- piece's name.
function Tab.PointSentence()
    local d = D()
    local names = UI.POINT_NAMES
    local mine = names[d.point or "CENTER"] or "center"
    local theirs = names[d.relativePoint or "CENTER"] or "center"
    local who = (d.name and d.name ~= "") and d.name or "the piece"
    return ("The %s of %s sits on the %s of %s."):format(mine, who, theirs, TargetName(d.anchorFrameName))
end

--------------------------------------------------------------------------
-- Piece list
--------------------------------------------------------------------------

-- Returns the list note for a piece and its color.
local function PieceState(piece)
    local cfg = piece.config
    if piece:IsUnlocked() then return "moving", UI.GOLD end
    if not cfg.enabled then return "hidden", UI.MUTED end
    if cfg.source and cfg.source.kind == "MODEL" then return "3D model", UI.MUTED end
    return "shown", UI.GREEN
end

-- The list indents a group's pieces under the group's row by this much.
local GROUP_INDENT = 14

-- Returns the list's entries in order: a group's row, then its pieces
-- (indented), then pieces in no group; each { kind = "group" | "piece",
-- id, indent }.
function Tab:ListEntries()
    local out, seen = {}, {}
    for _, piece in ipairs(T.PieceManager:GetOrderedPieces()) do
        local gid = piece.config.groupID
        if gid ~= nil and T.GroupByID(gid) then
            if not seen[gid] then
                seen[gid] = true
                out[#out + 1] = { kind = "group", id = gid }
                for _, p in ipairs(T.GroupPieces(gid)) do out[#out + 1] = { kind = "piece", id = p.id, indent = true } end
            end
        else
            out[#out + 1] = { kind = "piece", id = piece.id }
        end
    end
    return out
end

-- Redraws the piece list from the current offset.
function Tab:RefreshList()
    if not self.list then return end
    local entries = self:ListEntries()
    local rows = self.rows
    local maxOffset = math.max(0, #entries - #rows)
    listOffset = math.max(0, math.min(listOffset, maxOffset))
    for i, row in ipairs(rows) do
        local e = entries[listOffset + i]
        row.pieceID, row.groupID = nil, nil
        if e then
            local indent = e.indent and GROUP_INDENT or 0
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", self.list, "TOPLEFT", 8 + indent, -32 - (i - 1) * LIST_STEP)
            row:SetWidth(LIST_ROW_W - indent)
            if e.kind == "group" then
                local g = T.GroupByID(e.id)
                local n = #T.GroupPieces(e.id)
                local shown = GroupShown(e.id)
                row:SetData("", (n == 1 and "1 piece" or (n .. " pieces")) .. (shown and "" or ", hidden"), UI.MUTED)
                local noteW = row.note:GetStringWidth()
                if type(noteW) ~= "number" then noteW = 0 end
                row:SetSelected(selectedGroupID == e.id)
                local gid = e.id
                row:SetToggle(shown, function(v) Tab:SetGroupShown(gid, v) end)
                FitText(row.name, g.name, LIST_ROW_W - indent - 42 - noteW)
                row.name:SetTextColor(unpack(shown and UI.GOLD or UI.MUTED))
                row.groupID = gid
            else
                local piece = T.PieceManager:GetPiece(e.id)
                local note, color = PieceState(piece)
                row:SetData("", note, color)
                local noteW = row.note:GetStringWidth()
                if type(noteW) ~= "number" then noteW = 0 end
                row:SetSelected(piece.id == selectedID)
                local pid = piece.id
                row:SetToggle(piece.config.enabled ~= false, function(v) Tab:SetPieceShown(pid, v) end)
                FitText(row.name, piece.config.name or ("Piece " .. piece.id), LIST_ROW_W - indent - 42 - noteW)
                row.name:SetTextColor(1, 1, 1)
                row.pieceID = piece.id
            end
            row:Show()
        else
            row:Hide()
        end
    end
    self.listEmpty:SetShown(#entries == 0)
    self.dragHint:SetShown(#entries > 1)
    local any = selectedID or selectedGroupID
    if any then self.deleteButton:Enable() else self.deleteButton:Disable() end
    if any then self.duplicateButton:Enable() else self.duplicateButton:Disable() end
end

-- Scrolls the list so the selected piece is in view.
local function ScrollToSelected()
    for i, e in ipairs(Tab:ListEntries()) do
        if e.kind == "piece" and e.id == selectedID then
            local n = #Tab.rows
            if i <= listOffset then listOffset = i - 1
            elseif i > listOffset + n then listOffset = i - n end
            return
        end
    end
end

-- Asks before deleting the selected piece.
function Tab:AskDelete()
    local piece = SelectedPiece()
    if not piece then return end
    if type(StaticPopupDialogs) ~= "table" then return end
    StaticPopupDialogs[DELETE_DIALOG] = StaticPopupDialogs[DELETE_DIALOG] or {
        text = "Delete the piece \"%s\"? This can't be undone.",
        button1 = "Delete",
        button2 = "Cancel",
        OnAccept = function(_, data)
            if data and data.id then Tab:DeletePiece(data.id) end
        end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
    }
    StaticPopup_Show(DELETE_DIALOG, piece.config.name or ("Piece " .. piece.id), nil, { id = piece.id })
end

-- Turns a piece on or off at once from its tick in the list. The saved
-- setting changes, and so does the draft when the piece is selected.
function Tab:SetPieceShown(id, on)
    local piece = T.PieceManager:GetPiece(id)
    if not piece then return end
    piece.config.enabled = on and true or false
    if selectedID == id then
        local _, draft = self:GetSelection()
        if draft then draft.enabled = piece.config.enabled end
    end
    piece:ApplyAll()
    self:RefreshAll()
end

-- Deletes every piece (after the confirmation) and clears the editor.
function Tab:DeleteAllPieces()
    for _, piece in ipairs(T.PieceManager:GetOrderedPieces()) do T.DeletePiece(piece.id) end
    listOffset = 0
    self:Select(nil)
    self:RefreshAll()
end

-- Asks before deleting every piece. Without the game's dialogs it does
-- nothing, so nothing is lost by accident.
function Tab:AskDeleteAll()
    local count = #T.PieceManager:GetOrderedPieces()
    if count == 0 then return end
    if type(StaticPopupDialogs) ~= "table" or type(StaticPopup_Show) ~= "function" then return end
    StaticPopupDialogs[DELETE_ALL_DIALOG] = StaticPopupDialogs[DELETE_ALL_DIALOG] or {
        text = "Delete all %s pieces? This can't be undone.",
        button1 = "Delete all",
        button2 = "Cancel",
        OnAccept = function() Tab:DeleteAllPieces() end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
    }
    StaticPopup_Show(DELETE_ALL_DIALOG, tostring(count))
end

-- Deletes a piece (after the confirmation) and selects the next one.
function Tab:DeletePiece(id)
    local pieces = T.PieceManager:GetOrderedPieces()
    local nextID
    for i, piece in ipairs(pieces) do
        if piece.id == id then
            local after = pieces[i + 1] or pieces[i - 1]
            nextID = after and after.id or nil
        end
    end
    T.DeletePiece(id)
    if selectedID == id or not SelectedPiece() then
        self:Select(nextID)
    else
        self:RefreshAll()
    end
end

-- Asks before loading the set preset p, because loading deletes every
-- current piece. Without the game's dialogs it loads at once.
function Tab:AskLoadSet(p)
    if not p then return end
    if type(StaticPopupDialogs) ~= "table" or type(StaticPopup_Show) ~= "function" then
        self:LoadSet(p.pieces)
        self:SetLoadedSet(p.user and p.name or nil)
        return
    end
    StaticPopupDialogs[LOAD_SET_DIALOG] = StaticPopupDialogs[LOAD_SET_DIALOG] or {
        text = "Load the set \"%s\"? It replaces all of your pieces, which are deleted. This can't be undone.",
        button1 = "Load",
        button2 = "Cancel",
        OnAccept = function(_, data)
            if data and data.pieces then
                Tab:LoadSet(data.pieces)
                Tab:SetLoadedSet(data.user and data.name or nil)
            end
        end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
    }
    StaticPopup_Show(LOAD_SET_DIALOG, p.name, nil, { pieces = p.pieces, user = p.user, name = p.name })
end

-- Remembers which of the player's saved sets was loaded last (name, or
-- nil), so Update "name" can save over it.
function Tab:SetLoadedSet(name)
    self.loadedSet = name
    self:SyncUpdateSet()
end

-- Redraws the Presets... menu: Update "name" is offered while a set of the
-- player's is loaded and still saved.
function Tab:SyncUpdateSet()
    if self.presetsMenu then self.presetsMenu:Refresh() end
end

-- Saves every piece (with the editor's edits) over the loaded set.
function Tab:UpdateLoadedSet()
    local name = self.loadedSet
    if not name or not AV.UserPresets("themes")[name] then return end
    local set = self:SnapshotSet()
    if not set then return end
    local saved = AV.SaveUserPreset("themes", name, set)
    if saved then NS.Print("updated the preset \"" .. saved .. "\".") end
end
if AV.OnUserPresetsChanged then AV.OnUserPresetsChanged(function() Tab:SyncUpdateSet() end) end

-- Replaces every piece with the pieces of a set (AV.SnapshotThemesSet):
-- each new piece gets the saved look and placement. A piece attached to
-- another piece of the set is attached to that piece's new copy, and the
-- set's groups are made again. Saved at once; the first new piece is
-- selected.
function Tab:LoadSet(pieces)
    if not T.db then T.InitDB() end
    for _, piece in ipairs(T.PieceManager:GetOrderedPieces()) do T.DeletePiece(piece.id) end
    local made, newID, newGroup = {}, {}, {}
    for _, entry in ipairs(pieces or {}) do
        local piece = T.NewPiece()
        local cfg = piece.config
        for _, k in ipairs(AV.LOOK_FIELDS.themes) do cfg[k] = UI.Copy(entry[k]) end
        for _, k in ipairs(AV.THEMES_PLACEMENT_FIELDS) do cfg[k] = UI.Copy(entry[k]) end
        -- A group of the set becomes a new group here, under its name.
        cfg.groupID = nil
        if entry.groupID ~= nil then
            newGroup[entry.groupID] = newGroup[entry.groupID] or T.NewGroup(entry.groupName)
            cfg.groupID = newGroup[entry.groupID].id
        end
        if entry.setID then newID[entry.setID] = piece.id end
        made[#made + 1] = piece
    end
    for _, piece in ipairs(made) do
        local cfg = piece.config
        local old = type(cfg.anchorFrameName) == "string" and tonumber(cfg.anchorFrameName:match("^" .. T.FRAME_PREFIX .. "(%d+)$"))
        if old then cfg.anchorFrameName = newID[old] and (T.FRAME_PREFIX .. newID[old]) or nil end
        T.FillPieceDefaults(cfg)
        piece:ApplyAll()
        T.RegisterTarget(piece)
    end
    for _, piece in ipairs(made) do piece:ApplyTransform() end
    self:Select(made[1] and made[1].id or nil)
    self:RefreshList()
end

-- Creates a new piece and selects it.
function Tab:NewPiece()
    if not T.db then T.InitDB() end
    local piece = T.NewPiece()
    self:Select(piece.id)
    ScrollToSelected()
    self:RefreshList()
end

-- Copies the selected piece as it was last saved and selects the copy.
function Tab:DuplicatePiece()
    if not selectedID then return end
    local piece = T.DuplicatePiece(selectedID)
    if not piece then return end
    self:Select(piece.id)
    ScrollToSelected()
    self:RefreshList()
end

--------------------------------------------------------------------------
-- Groups
-- Every group action changes the saved pieces at once.
--------------------------------------------------------------------------

-- Puts the selected piece in a group: a group ID, 0 for no group, or
-- "NEW" for a group made now.
function Tab:SetGroup(value)
    local piece = SelectedPiece()
    if not piece then return end
    local id = value
    if value == "NEW" then id = T.NewGroup().id elseif value == 0 then id = nil end
    T.SetPieceGroup(piece, id)
    if draft then draft.groupID = piece.config.groupID end
    self:RefreshAll()
end

-- Drops piece id on a row of the list: { kind, id } from ListEntries, or
-- nil for the empty part under it. On a group or one of its pieces it joins
-- the group; on a loose piece the two make a new group; on nothing it
-- leaves its group.
function Tab:DropPiece(id, on)
    local piece = T.PieceManager:GetPiece(id)
    if not piece or (on and on.kind == "piece" and on.id == id) then return end
    local gid
    if on and on.kind == "group" then
        gid = on.id
    elseif on then
        local other = T.PieceManager:GetPiece(on.id)
        gid = other and other.config.groupID
        if other and not (gid and T.GroupByID(gid)) then
            gid = T.NewGroup().id
            T.SetPieceGroup(other, gid)
        end
    end
    T.SetPieceGroup(piece, gid)
    local now = SelectedPiece()
    if now and draft then draft.groupID = now.config.groupID end
    self:RefreshAll()
end

-- Copies the selected piece's group and selects the first copy.
function Tab:DuplicateGroup()
    local g = SelectedGroup()
    if not g then return end
    local _, made = T.DuplicateGroup(g.id)
    if made and made[1] then
        if selectedGroupID and made[1].config.groupID then
            self:SelectGroup(made[1].config.groupID)
        else
            self:Select(made[1].id)
            ScrollToSelected()
            self:RefreshList()
        end
    end
end

-- Takes the selected piece's group apart; the pieces stay.
function Tab:Ungroup()
    local g = SelectedGroup()
    if not g then return end
    local first = T.GroupPieces(g.id)[1]
    T.Ungroup(g.id)
    if draft then draft.groupID = nil end
    if selectedGroupID then
        self:Select(first and first.id or nil)
    else
        self:RefreshAll()
    end
end

-- Asks before deleting the selected piece's group and its pieces.
function Tab:AskDeleteGroup()
    local g = SelectedGroup()
    if not g then return end
    if type(StaticPopupDialogs) ~= "table" then return end
    StaticPopupDialogs[DELETE_GROUP_DIALOG] = StaticPopupDialogs[DELETE_GROUP_DIALOG] or {
        text = "Delete the group \"%s\" and its %s? This can't be undone.",
        button1 = "Delete",
        button2 = "Cancel",
        OnAccept = function(_, data)
            if data and data.id then Tab:DeleteGroup(data.id) end
        end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
    }
    local n = #T.GroupPieces(g.id)
    StaticPopup_Show(DELETE_GROUP_DIALOG, g.name, n == 1 and "1 piece" or (n .. " pieces"), { id = g.id })
end

-- Deletes a group and its pieces (after the confirmation) and selects
-- the first piece left.
function Tab:DeleteGroup(id)
    if selectedGroupID == id then selectedGroupID = nil end
    T.DeleteGroup(id)
    if not SelectedPiece() then
        local first = T.PieceManager:GetOrderedPieces()[1]
        self:Select(first and first.id or nil)
    else
        self:RefreshAll()
    end
end

--------------------------------------------------------------------------
-- Building: the list column
--------------------------------------------------------------------------

function Tab:BuildList(page)
    local listH = PAGE_H - 34
    local list = UI.At(UI.Panel(page, LIST_W, listH), page, 0, -34)
    self.list = list
    UI.At(UI.Text(list, "Pieces", "GameFontNormal"), list, 10, -10)

    self.rows = {}
    local count = math.floor((listH - 32 - 70) / LIST_STEP)
    for i = 1, count do
        local row = UI.At(UI.ListRow(list, LIST_ROW_W, LIST_ROW_H), list, 8, -32 - (i - 1) * LIST_STEP)
        row:SetScript("OnClick", function(self)
            if self.groupID then Tab:SelectGroup(self.groupID)
            elseif self.pieceID then Tab:Select(self.pieceID) end
        end)
        row:RegisterForDrag("LeftButton")
        row:SetScript("OnDragStart", function(self)
            if not self.pieceID then return end
            Tab.dragging = self.pieceID
            self:SetAlpha(0.5)
            if type(SetCursor) == "function" then pcall(SetCursor, AV.UI.MOVE_CURSOR) end
        end)
        row:SetScript("OnDragStop", function(self)
            local id = Tab.dragging
            Tab.dragging = nil
            self:SetAlpha(1)
            if type(ResetCursor) == "function" then pcall(ResetCursor) end
            if not id then return end
            local on, inside
            for _, r in ipairs(Tab.rows) do
                if r:IsShown() and r:IsMouseOver() then on = r.groupID and { kind = "group", id = r.groupID } or { kind = "piece", id = r.pieceID } end
            end
            inside = Tab.list:IsMouseOver()
            if on or inside then Tab:DropPiece(id, on) end
        end)
        self.rows[i] = row
    end
    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(_, delta)
        listOffset = listOffset - delta
        Tab:RefreshList()
    end)

    self.listEmpty = UI.At(UI.Text(list, "No pieces yet. Click + New to place one.", nil, UI.MUTED, LIST_W - 20), list, 10, -34)

    local new = UI.Button(list, 72, 20, "+ New", true)
    new:SetPoint("TOPRIGHT", list, "TOPRIGHT", -8, -7)
    new:SetScript("OnClick", function() Tab:NewPiece() end)
    self.newButton = new
    local dup = UI.Button(list, 93, 22, "Duplicate")
    dup:SetPoint("BOTTOMLEFT", list, "BOTTOMLEFT", 8, 8)
    dup:SetScript("OnClick", function()
        if selectedGroupID then Tab:DuplicateGroup() else Tab:DuplicatePiece() end
    end)
    UI.Tooltip(dup, "Duplicate", "Copies the selected piece, a little down and to the right. With a group's row chosen, copies the whole group.")
    self.duplicateButton = dup
    local del = UI.Button(list, 93, 22, "Delete")
    del:SetPoint("BOTTOMRIGHT", list, "BOTTOMRIGHT", -8, 8)
    del:SetScript("OnClick", function()
        if selectedGroupID then Tab:AskDeleteGroup() else Tab:AskDelete() end
    end)
    self.deleteButton = del
    self.dragHint = UI.Text(list, "Drag a piece onto another to group them.", nil, UI.MUTED, LIST_W - 20)
    self.dragHint:SetPoint("BOTTOMLEFT", list, "BOTTOMLEFT", 10, 38)
end

--------------------------------------------------------------------------
-- Building: the Art tab
--------------------------------------------------------------------------

-- The two types of piece. A texture file and an atlas are both
-- "Texture"; which of the two a picture is is worked out from the pick.
local KIND_CHOICES = {
    { value = "TEXTURE", text = "Texture" },
    { value = "MODEL", text = "3D Model" },
}


-- Builds the flat art part of the Art tab: the picture (an art row, picked
-- in the gallery window) and its colors on the left, and the piece itself,
-- big, on the right. The piece keeps its own width and height, so there is
-- no Fit choice. A pasted path, file number or atlas name is told apart by
-- T.DetectArtKind.
local ART_LW = 100
local ART_W = 400
function Tab:BuildSource2D(p)
    local f = CreateFrame("Frame", nil, p)
    f:SetAllPoints(p)
    w.src2D, w.look2D = f, f
    UI.At(UI.Text(f, "Picture", nil, UI.LABEL), f, 14, -56)
    self.artDesigner = AV.UI.ArtRow(f, {
        rowX = 14 + ART_LW, rowY = -48, rowW = ART_W - ART_LW, title = "Picture", noClear = true,
        nyx = true, nyxBacks = true,
        forWhat = function() return D().name end,
        hold = function()
            local id, was = selectedID, draft and UI.Copy(draft)
            return function()
                if not (was and draft and selectedID == id) then return end
                UI.CopyInto(draft, was)
                Tab:Changed()
                Tab.artDesigner:Load()
            end
        end,
        get = function() return T.SourceArt(Src()) end,
        set = function(a)
            if not a then return end
            local before = T.SourceArt(Src())
            T.SetSourceArt(Src(), a)
            Tab:ShapeToPicture(before, T.SourceArt(Src()))
        end,
        changed = function() Tab:Changed() end,
        defaults = function() return T.SourceArt({}) end,
        target = function()
            local d = D()
            return { name = d.name or "piece", width = d.width, height = d.height, noFit = true }
        end,
        kindRow = false, canRemove = false,
        detectKind = function(value) return T.DetectArtKind(value) end,
        setBlend = function(b) D().blendMode = b end,
        note = "Art made for Add blend starts in Add.",
    })
    self:BuildLook(f)
    -- The piece as it is, as big as it fits.
    local bx = 14 + ART_W + 20
    local box = UI.At(UI.Panel(f, EDIT_W - bx - 14, PANEL_H - 28), f, bx, -14)
    local host = CreateFrame("Frame", nil, box)
    host:SetAllPoints(box)
    pcall(host.SetClipsChildren, host, true)
    w.big = host:CreateTexture(nil, "ARTWORK")
    w.big:SetPoint("CENTER", host, "CENTER", 0, 0)
    w.bigBox = box
end

-- Draws the big picture of a flat piece.
function Tab:DrawBig()
    local d = D()
    local art = T.SourceArt(d.source or {})
    local has = type(art) == "table" and art.value ~= nil and art.value ~= ""
    w.big:SetShown(has)
    if not has then return end
    local pw, ph = d.width or 64, d.height or 64
    local k = math.min((w.bigBox:GetWidth() - 40) / math.max(1, pw), (w.bigBox:GetHeight() - 40) / math.max(1, ph))
    w.big:SetSize(math.max(1, pw * k), math.max(1, ph * k))
    T.PaintPiece(w.big, d)
end

-- The model designer's preview box and the column to its right.
local MODEL_BOX_W, MODEL_BOX_H = 250, 190
local MODEL_RX = 14 + MODEL_BOX_W + 12
local MODEL_RW = EDIT_W - MODEL_RX - 12
local MODEL_Y = -46
local MODEL_VIEW_H = PANEL_H + MODEL_Y - 58 - 12

-- Builds the 3D model part of the Art tab: the shared model
-- designer (AV.UI.ModelDesigner, Shared/ModelDesigner.lua) in piece mode.
-- The piece is the model's whole scene, so the preview has the piece's
-- shape: a drag turns and tilts the model, a right-drag (or a drag with
-- Shift held) slides the view, and the wheel makes it bigger or smaller.
-- Every change goes straight into the draft.
function Tab:BuildSource3D(p)
    local f = CreateFrame("Frame", nil, p)
    f:SetAllPoints(p)
    w.src3D = f
    self.md = AV.UI.ModelDesigner(f, {
        model = function() return Model() end,
        changed = function() Tab:Changed() end,
        defaults = function() return T.CreateDefaultModelConfig() end,
        frameSize = function()
            local d = D()
            return d.width or 64, d.height or 64
        end,
        x = 14, y = MODEL_Y, boxW = MODEL_BOX_W, boxH = MODEL_BOX_H,
        rightX = MODEL_RX, rightW = MODEL_RW, viewH = MODEL_VIEW_H,
        roll = true, zoomMax = 50, thing = "piece", dialogPrefix = "NYXSTUDIO_THEMES",
    })
end

function Tab:BuildSource(p)
    w.kind = C(UI.Segment(p, KIND_CHOICES, function()
        return Src().kind == "MODEL" and "MODEL" or "TEXTURE"
    end, function(kind)
        local src = Src()
        if kind == "MODEL" then
            src.kind = "MODEL"
        elseif src.kind == "MODEL" then
            -- Back to flat art: a texture file or an atlas, whichever
            -- the piece's picture is.
            src.kind = T.DetectArtKind(src.value)
        end
        Tab:Changed()
    end, 90))
    UI.Row(p, -12, "Type", w.kind, 14, 44)
    self:BuildSource2D(p)
    self:BuildSource3D(p)
end

--------------------------------------------------------------------------
-- Building: the Basics tab
-- The size, and for flat art its turn and flips, on the left; where the
-- piece sits, its Layer and its Order among the other pieces on the
-- right, on the shared Position panel (Shared/Panels.lua). Everything
-- here reaches the piece at once.
--------------------------------------------------------------------------

-- The two columns of a sub-tab.
local COL_LX, COL_LW = 14, 360
local COL_RX = COL_LX + COL_LW + 24
local COL_RW = INNER_W - COL_LW - 24

function Tab:BuildPlace(p)
    local LW = CTRL_X - 14
    UI.Section(p, "Size", COL_LX, -12, COL_LW)
    w.width = C(UI.Slider(p, 160, 4, 2048, 1, function() return D().width end, function(v)
        local d = D()
        d.width = v
        if ratio and ratio > 0 then d.height = math.max(1, math.floor(v / ratio + 0.5)) end
        Tab:RematchSize()
        Tab:Changed()
    end))
    UI.Row(p, -38, "Width", w.width, COL_LX, LW)
    w.height = C(UI.Slider(p, 160, 4, 2048, 1, function() return D().height end, function(v)
        local d = D()
        d.height = v
        if ratio and ratio > 0 then d.width = math.max(1, math.floor(v * ratio + 0.5)) end
        Tab:RematchSize()
        Tab:Changed()
    end))
    UI.Row(p, -64, "Height", w.height, COL_LX, LW)
    w.keepRatio = C(UI.At(UI.Check(p, "Lock the ratio", function() return ratio ~= nil end, function(on)
        local d = D()
        if on and (d.height or 0) > 0 then ratio = (d.width or 1) / d.height else ratio = nil end
    end), p, CTRL_X, -92))
    w.matchSize = C(UI.At(UI.Check(p, "Size with what it's snapped to", function()
        local d = D()
        return d.matchWidth ~= nil or d.matchHeight ~= nil
    end, function(on) Tab:SetMatchSize(on) end), p, CTRL_X, -116))
    UI.Tooltip(w.matchSize, "Size with what it's snapped to",
        "Keeps the piece the same share of its target's size, so a ring on the minimap fits a bigger or smaller minimap too. Width and height then follow the target.")

    -- Turn and flip (flat art only; a 3D model is turned on Art).
    local turn = CreateFrame("Frame", nil, p)
    turn:SetAllPoints(p)
    w.turn2D = turn
    UI.Section(turn, "Turn and flip", COL_LX, -150, COL_LW)
    w.rotation = C(UI.Slider(turn, 160, -180, 180, 1, function() return D().rotation or 0 end, function(v)
        D().rotation = v
        Tab:Changed()
    end))
    UI.Row(turn, -176, "Rotation", w.rotation, COL_LX, LW)
    w.flipH = C(UI.At(UI.Check(turn, "Flip horizontally", function() return D().flipH == true end, function(on)
        D().flipH = on and true or false
        Tab:Changed()
    end), turn, CTRL_X, -204))
    w.flipV = C(UI.At(UI.Check(turn, "Flip vertically", function() return D().flipV == true end, function(on)
        D().flipV = on and true or false
        Tab:Changed()
    end), turn, CTRL_X, -228))
    w.turn3D = UI.At(UI.Text(p, "A 3D model is turned and tilted on the Art tab.", nil, UI.MUTED, COL_LW - LW), p, CTRL_X, -156)

    w.place = C(AV.BuildSizePosition(p, COL_RX, -12, {
        getCfg = D, width = COL_RW, labelW = LW, sliderW = 150, noun = "piece",
        size = false, layer = { fallback = "BACKGROUND" },
        changed = function(key)
            if key == "position" then positionEdited = true end
            Tab:Changed()
        end,
        position = {
            excludeFrame = function() local piece = SelectedPiece(); return piece and piece.frame end,
            nudge = NUDGE_RANGE,
            -- The offset is turned into fractions of the target's size when
            -- it is written to the piece (Tab:WriteLive).
            setOffset = function(c, x, y) c.x, c.y = x, y end,
            sentence = function() return Tab.PointSentence() end,
            after = function(st) Tab:BuildOrder(st) end,
        },
    }))
    local pp = w.place
    w.reset, w.unsnap, w.nudgeX, w.nudgeY = pp.reset, pp.unsnap, pp.nudgeX, pp.nudgeY
    w.target, w.lostWarning, w.strata = pp.target, pp.lostWarning, pp.layer
    -- The group: the same as dragging it onto one in the list.
    UI.Section(p, "Group", COL_LX, -270, COL_LW)
    self:BuildGroup(p)
    -- Wide enough for "Behind the game's interface" in full.
    w.strata:SetWidth(240)
end

-- Builds the Order rows on the Position panel: the four shared buttons
-- that put this piece in front of or behind the others on its layer.
function Tab:BuildOrder(st)
    local function Order(set)
        return function()
            local d = D()
            local lo, hi = Tab:OtherLevels()
            d.frameLevel = math.max(0, math.min(10000, set(d.frameLevel or 0, lo, hi)))
            Tab:Changed()
            Tab:SyncOrder()
        end
    end
    local actions = {
        function(n, lo, hi) return hi and math.max(n, hi + 1) or n end,
        function(n) return n + 1 end,
        function(n) return n - 1 end,
        function(n, lo) return lo and math.min(n, lo - 1) or 0 end,
    }
    local tips = {
        "Puts this piece in front of every other piece at the same depth.",
        "Moves this piece one step forward.",
        "Moves this piece one step back.",
        "Puts this piece behind every other piece at the same depth.",
    }
    local box = CreateFrame("Frame", nil, st)
    box:SetSize(2 * 120 + 4, 48)
    w.orderButtons = {}
    for i, label in ipairs(AV.LAYER_BUTTONS) do
        local btn = C(UI.Button(box, 120, 22, label))
        btn:SetScript("OnClick", Order(actions[i]))
        UI.Tooltip(btn, label, tips[i])
        btn:SetPoint("TOPLEFT", box, "TOPLEFT", ((i - 1) % 2) * 124, -math.floor((i - 1) / 2) * 26)
        w.orderButtons[i] = btn
    end
    st:Row("Order", box, { h = 52 })
    w.orderNote = st:Note("", { lines = 1 }).fs
end

--------------------------------------------------------------------------
-- Building: colors, on the Art tab
--------------------------------------------------------------------------

local BLEND_CHOICES = {
    { value = "BLEND", text = T.BlendModeNames.BLEND },
    { value = "ADD", text = T.BlendModeNames.ADD },
    { value = "MOD", text = T.BlendModeNames.MOD },
}

function Tab:BuildLook(f)
    local x, LW, cw = 14, ART_LW, ART_W
    UI.Section(f, "Colors", x, -92, cw)
    w.tint = C(UI.Swatch(f, function()
        local c = D().color or { 1, 1, 1, 1 }
        return c[1] or 1, c[2] or 1, c[3] or 1, 1, c.class
    end, function(r, g, b, _, cls)
        local was = D().color or {}
        D().color = NS.ClassColorTable(r, g, b, was[4] or 1, cls)
        Tab:Changed()
    end))
    UI.Row(f, -118, "Tint", w.tint, x, LW)
    UI.Tooltip(w.tint.swatch or w.tint, "Tint", "Colors the art; white leaves it as it is.")
    w.greyscale = C(UI.At(UI.Check(f, "Greyscale first", function() return D().greyscale == true end, function(on)
        D().greyscale = on and true or nil
        Tab:Changed()
    end), f, x + LW, -146))
    UI.Tooltip(w.greyscale, "Greyscale first", "Turns the art gray, so the tint colors it evenly in any color you pick.")
    w.blend = C(UI.Segment(f, BLEND_CHOICES, function() return D().blendMode or "BLEND" end, function(v)
        D().blendMode = v
        if Tab.artDesigner then Tab.artDesigner:BlendChosen() end
        Tab:Changed()
    end, 90))
    UI.Row(f, -172, "Blend", w.blend, x, LW)
    for i, tip in ipairs({ "As it is.", "Brightens what is behind it: glows and light.", "Darkens what is behind it: shadows." }) do
        UI.Tooltip(w.blend.buttons[i], BLEND_CHOICES[i].text, tip)
    end
    -- One opacity: an older piece's tint could carry a second one.
    w.opacity = C(UI.Slider(f, 200, 0, 100, 1, function()
        local d = D()
        return math.floor((d.alpha or 1) * (d.color and d.color[4] or 1) * 100 + 0.5)
    end, function(v)
        local d = D()
        d.alpha = v / 100
        if d.color then d.color[4] = 1 end
        Tab:Changed()
    end, function(v) return math.floor(v + 0.5) .. "%" end))
    UI.Row(f, -200, "Opacity", w.opacity, x, LW)
end

-- Returns the lowest and highest order (frame level) among the other
-- pieces on the chosen piece's layer, or nil when it has that layer to
-- itself; then how many of them there are and how many it is in front of.
function Tab:OtherLevels()
    local id, d = self:GetSelection()
    if not d then return nil end
    local mine = AV.LayerChoice(d.strata, "BACKGROUND")
    local lo, hi, count, behind = nil, nil, 0, 0
    for _, piece in ipairs(T.PieceManager:GetOrderedPieces()) do
        if piece.id ~= id and AV.LayerChoice(piece.config.strata, "BACKGROUND") == mine then
            local level = piece.config.frameLevel or 0
            lo = lo and math.min(lo, level) or level
            hi = hi and math.max(hi, level) or level
            count = count + 1
            if level < (d.frameLevel or 0) then behind = behind + 1 end
        end
    end
    return lo, hi, count, behind
end

-- Writes where the chosen piece sits among the others on its layer.
function Tab:SyncOrder()
    if not w.orderNote then return end
    local lo, hi, count, behind = self:OtherLevels()
    if not count or count == 0 then
        w.orderNote:SetText("No other piece is at this depth.")
    else
        w.orderNote:SetText(("In front of %d of the %d other %s at this depth."):format(behind, count, count == 1 and "piece" or "pieces"))
    end
    local _, d = self:GetSelection()
    local level = d and d.frameLevel or 0
    w.orderButtons[2]:SetEnabled(level < 10000)
    w.orderButtons[3]:SetEnabled(level > 0)
end

--------------------------------------------------------------------------
-- Building: groups
--------------------------------------------------------------------------

-- Visibility sub-tab: the shared Visibility panel (specs, hero talents,
-- combat, mounted, group, instance, housing), and showing only while what
-- the piece is attached to shows.
function Tab:BuildShowWhen(p)
    w.showWhen = C(AV.BuildShowWhen(p, 14, -14, { getCfg = D, changed = function() Tab:Changed() end, width = INNER_W, noun = "piece" }))
    w.loadOn = w.showWhen
    w.hideWithTarget = C(UI.At(UI.Check(p, "Show only while what it's snapped to is showing", function()
        return D().hideWithTarget == true
    end, function(on)
        D().hideWithTarget = on and true or false
        Tab:Changed()
    end), p, 14 + 120, -240))
    -- It sits under the panel, which is taller with more specs.
    w.hideWithTarget:ClearAllPoints()
    w.hideWithTarget:SetPoint("TOPLEFT", w.showWhen, "BOTTOMLEFT", 120, -8)
    UI.Tooltip(w.hideWithTarget, "Show only while what it's snapped to is showing",
        "On: a piece snapped to the target frame shows while you have a target and hides when you don't. Off: the piece stays visible either way. A piece that isn't snapped to anything is not affected.")
    local note = UI.Text(p, "Pieces are saved per character, so each character keeps its own.", nil, UI.MUTED, EDIT_W - 28)
    note:SetPoint("TOPLEFT", w.showWhen, "BOTTOMLEFT", 0, -40)
end

function Tab:BuildGroup(p)
    local LW = CTRL_X - 14
    -- "In group" menu: no group, each group, or a new one.
    local function groupChoices()
        local list = { { value = 0, text = "No group" } }
        for _, g in ipairs(T.Groups()) do list[#list + 1] = { value = g.id, text = g.name } end
        list[#list + 1] = { value = "NEW", text = "New group..." }
        return list
    end
    w.group = C(UI.Dropdown(p, 200, groupChoices, function()
        local g = SelectedGroup()
        return g and g.id or 0
    end, function(v)
        if v ~= "NEW" then Tab:SetGroup(v); return end
        AV.UI.NamePrompt:Open({ title = "New group", text = "Group " .. tostring((T.db and T.db.nextGroupID) or 1),
            note = "The piece goes in the new group. Drag other pieces onto it in the list.",
            onSave = function(name)
                local g = T.NewGroup(name)
                Tab:SetGroup(g.id)
            end })
    end))
    UI.Row(p, -296, "In group", w.group, COL_LX, LW)
    UI.Tooltip(w.group, "In group", "Pieces in a group move, show and copy as one, such as a frame and its glow. You can also drag a piece onto a group in the list.")
    w.groupOpen = UI.At(UI.Button(p, 150, 22, "Group settings..."), p, CTRL_X, -324)
    w.groupOpen:SetScript("OnClick", function()
        local g = SelectedGroup()
        if g then Tab:SelectGroup(g.id) end
    end)
end

-- Builds the group settings, shown in place of the piece editor when a
-- group's row is chosen. Every change takes effect at once.
function Tab:BuildGroupEditor(page)
    local f = CreateFrame("Frame", nil, page)
    f:SetPoint("TOPLEFT", page, "TOPLEFT", EDIT_X, -34)
    f:SetSize(EDIT_W, PAGE_H - 34)
    f:Hide()
    self.groupEditor = f
    local b = UI.At(UI.Panel(f, EDIT_W, PAGE_H - 34 - 32), f, 0, 0)
    w.groupBody = b
    UI.Section(b, "Group", 14, -12, INNER_W)
    w.groupName = GC(UI.Edit(b, 200, function()
        local g = SelectedGroup()
        return g and g.name or ""
    end, function(text)
        local g = SelectedGroup()
        text = strtrim and strtrim(text) or text
        if g and text ~= "" then T.RenameGroup(g.id, text) end
        Tab:RefreshAll()
    end))
    UI.Row(b, -38, "Name", w.groupName)
    w.groupShown = GC(UI.At(UI.Check(b, "Shown", function()
        local g = SelectedGroup()
        return g ~= nil and GroupShown(g.id)
    end, function(on)
        local g = SelectedGroup()
        if g then Tab:SetGroupShown(g.id, on) end
    end), b, CTRL_X, -64))
    UI.Tooltip(w.groupShown, "Shown", "Shows or hides every piece in the group.")
    UI.At(UI.Text(b, "Pieces", nil, UI.LABEL), b, 14, -92)
    w.groupPieces = UI.At(UI.Text(b, "", nil, UI.LABEL, EDIT_W - 14 - CTRL_X), b, CTRL_X, -92)
    UI.At(UI.Text(b, "Click a piece under the group in the list to change just that piece.", nil, UI.MUTED, INNER_W), b, 14, -116)

    UI.Section(b, "Move as one", 14, -146, INNER_W)
    w.groupDrag = GC(UI.At(UI.Check(b, "Dragging one piece moves the whole group", function()
        local g = SelectedGroup()
        return g ~= nil and g.moveTogether ~= false
    end, function(on)
        local g = SelectedGroup()
        if g then g.moveTogether = on and true or false end
    end), b, CTRL_X, -172))
    UI.Tooltip(w.groupDrag, "Dragging one piece moves the whole group", "With Move mode on, drag any piece of the group and the others follow when you let go. Turn off to place one piece by itself.")
    w.groupPlace = UI.At(UI.Button(b, 170, 24, "Place it on screen", true), b, CTRL_X, -200)
    w.groupPlace:SetScript("OnClick", function()
        local g = SelectedGroup()
        if g then AV.PlaceOnScreen(function() return T.GroupBox and T.GroupBox(g.id) end) end
    end)
    UI.Tooltip(w.groupPlace, "Place it on screen", "Puts this window aside and opens Move Mode with the group selected: drag it, or pull its edges. Done brings the window back.")

    UI.Section(b, "Front to back", 14, -238, INNER_W)
    w.groupStrata = GC(UI.Dropdown(b, 220, AV.LAYER_CHOICES, function()
        local g = SelectedGroup()
        local strata = g and T.GroupStrata(g.id)
        return strata and AV.LayerChoice(strata, "BACKGROUND") or ""
    end, function(v)
        local g = SelectedGroup()
        if g then T.SetGroupStrata(g.id, v) end
        Tab:RefreshGroupEditor()
    end))
    UI.Tooltip(w.groupStrata, AV.LAYER_LABEL, AV.LAYER_TIP)
    UI.Row(b, -264, AV.LAYER_LABEL, w.groupStrata)
    w.groupMixed = UI.Text(b, "", nil, UI.MUTED, EDIT_W - CTRL_X - 220)
    w.groupMixed:SetPoint("LEFT", w.groupStrata, "RIGHT", 10, 0)
    w.groupForward = UI.Button(b, 110, 22, "Bring forward")
    w.groupForward:SetScript("OnClick", function()
        local g = SelectedGroup()
        if g then T.ShiftGroupLevel(g.id, 1) end
        Tab:RefreshGroupEditor()
    end)
    UI.Row(b, -292, "Order", w.groupForward)
    w.groupBack = UI.Button(b, 110, 22, "Send backward")
    w.groupBack:SetPoint("LEFT", w.groupForward, "RIGHT", 4, 0)
    w.groupBack:SetScript("OnClick", function()
        local g = SelectedGroup()
        if g then T.ShiftGroupLevel(g.id, -1) end
        Tab:RefreshGroupEditor()
    end)
    w.groupLevels = UI.Text(b, "", nil, UI.MUTED, EDIT_W - CTRL_X - 240)
    w.groupLevels:SetPoint("LEFT", w.groupBack, "RIGHT", 10, 0)
    UI.At(UI.Text(b, "Every piece moves forward or back by the same amount, so the pieces keep their order among themselves.", nil, UI.MUTED, EDIT_W - 14 - CTRL_X), b, CTRL_X, -320)

    UI.Section(b, "Whole group", 14, -360, INNER_W)
    w.groupDuplicate = UI.At(UI.Button(b, 130, 22, "Duplicate group"), b, 14, -386)
    w.groupDuplicate:SetScript("OnClick", function() Tab:DuplicateGroup() end)
    UI.Tooltip(w.groupDuplicate, "Duplicate group", "Copies the group and its pieces, a little down and to the right.")
    w.groupUngroup = UI.Button(b, 96, 22, "Ungroup")
    w.groupUngroup:SetPoint("LEFT", w.groupDuplicate, "RIGHT", 8, 0)
    w.groupUngroup:SetScript("OnClick", function() Tab:Ungroup() end)
    UI.Tooltip(w.groupUngroup, "Ungroup", "Keeps the pieces but makes them separate pieces again.")
    w.groupDelete = UI.Button(b, 130, 22, "Delete group...")
    w.groupDelete:SetPoint("LEFT", w.groupUngroup, "RIGHT", 8, 0)
    w.groupDelete:SetScript("OnClick", function() Tab:AskDeleteGroup() end)
    UI.Tooltip(w.groupDelete, "Delete group", "Deletes the group and every piece in it. Asks first.")
end

-- Redraws the group settings from the chosen group.
function Tab:RefreshGroupEditor()
    local g = SelectedGroup()
    if not g or not self.groupEditor then return end
    UI.Refresh(groupControls)
    local names = {}
    for _, piece in ipairs(T.GroupPieces(g.id)) do names[#names + 1] = piece.config.name or ("Piece " .. piece.id) end
    local text = table.concat(names, ", ")
    if #text > 150 then text = text:sub(1, 147) .. "..." end
    w.groupPieces:SetText(text)
    w.groupMixed:SetText(T.GroupStrata(g.id) and "" or "The pieces are at different depths.")
    local lo, hi = T.GroupLevelRange(g.id)
    w.groupLevels:SetText((lo and lo == 0) and "A piece is as far back as it goes." or "")
    if lo and lo > 0 then w.groupBack:Enable() else w.groupBack:Disable() end
    if hi and hi < 10000 then w.groupForward:Enable() else w.groupForward:Disable() end
end

--------------------------------------------------------------------------
-- Building: the editor column
--------------------------------------------------------------------------

function Tab:BuildEditor(page)
    local ed = CreateFrame("Frame", nil, page)
    ed:SetPoint("TOPLEFT", page, "TOPLEFT", EDIT_X, 0)
    ed:SetSize(EDIT_W, PAGE_H)
    self.editor = ed

    local nameLbl = UI.At(UI.Text(ed, "Name", nil, UI.LABEL), ed, 0, -38)
    w.name = C(UI.Edit(ed, 200, function() return D().name end, function(text)
        text = strtrim and strtrim(text) or text
        if text ~= "" then D().name = text end
        Tab:Changed()
    end))
    w.name:SetPoint("LEFT", nameLbl, "RIGHT", 10, 0)
    w.shown = C(UI.At(UI.Check(ed, "Shown", function() return D().enabled ~= false end, function(on)
        D().enabled = on and true or false
        Tab:Changed()
    end), ed, 260, -36))
    UI.Tooltip(w.shown, "Shown", "Turn off to hide the piece without deleting it. A hidden piece still shows while you move it.")

    self.panels = {}
    local builders = { self.BuildSource, self.BuildPlace, self.BuildShowWhen }
    for i, build in ipairs(builders) do
        local p = UI.At(UI.Panel(ed, EDIT_W, PANEL_H), ed, 0, PANEL_Y)
        p:Hide()
        self.panels[i] = p
        build(self, p)
    end

    self.subTabs = UI.At(UI.SubTabs(ed, SUB_TABS, function(i)
        currentSubTab = i
        UI.CloseMenu()
        for j, p in ipairs(Tab.panels) do p:SetShown(j == i) end
    end, SUB_TAB_WIDTHS), ed, 0, -64)
    self.subTabs:Select(currentSubTab)

    self.saveNote = UI.At(UI.Text(ed, "Changes save as you go.", nil, UI.MUTED), ed, 0, -(PAGE_H - 18))

    -- Shown when no piece is selected.
    local empty = UI.At(UI.Panel(page, EDIT_W, PAGE_H - 34), page, EDIT_X, -34)
    self.emptyPanel = empty
    UI.Section(empty, "No piece selected", 14, -12, INNER_W)
    UI.At(UI.Text(empty, "A piece is one picture or 3D model you place on screen: a class crest by your player frame, a glow behind your action bars, a banner over the minimap.", nil, nil, EDIT_W - 28), empty, 14, -40)
    UI.At(UI.Text(empty, "Click + New to add one.", nil, UI.MUTED, EDIT_W - 28), empty, 14, -84)
    local newBtn = UI.At(UI.Button(empty, 140, 22, "+ New piece"), empty, 14, -108)
    newBtn:SetScript("OnClick", function() Tab:NewPiece() end)
end

--------------------------------------------------------------------------
-- Redrawing
--------------------------------------------------------------------------

-- Redraws the parts of the editor that are not plain controls: which
-- parts show for the kind, labels, notes, previews and the place text.
function Tab:UpdateDetails()
    local d = D()
    local src = d.source or {}
    local isModel = src.kind == "MODEL"

    w.src2D:SetShown(not isModel)
    w.src3D:SetShown(isModel)
    w.turn2D:SetShown(not isModel)
    w.turn3D:SetShown(isModel)

    w.groupOpen:SetShown(SelectedGroup() ~= nil)

    if isModel then self.md:Sync() else self.artDesigner:Sync(); self:DrawBig() end
end

-- Redraws the editor from the draft, or shows the empty state.
function Tab:RefreshEditor()
    if not self.editor then return end
    if selectedGroupID and T.GroupByID(selectedGroupID) then
        self.editor:Hide()
        self.emptyPanel:Hide()
        self.groupEditor:Show()
        self:RefreshGroupEditor()
        return
    end
    selectedGroupID = nil
    if self.groupEditor then self.groupEditor:Hide() end
    if not draft then
        self.editor:Hide()
        self.emptyPanel:Show()
        return
    end
    self.emptyPanel:Hide()
    self.editor:Show()
    UI.Refresh(controls)
    self:UpdateDetails()
    self:SyncOrder()
end

-- Redraws the list and the editor.
function Tab:RefreshAll()
    self:RefreshList()
    self:RefreshEditor()
end

--------------------------------------------------------------------------
-- Engine callbacks
--------------------------------------------------------------------------

-- A piece was dragged: the draft takes its new position and what it is
-- attached to, keeping every other unsaved edit.
function T.OnPieceMoved(piece)
    if piece.id == selectedID and draft then
        -- A drag decides what the piece is attached to (it snaps to what it
        -- is dropped against, or lets go: Shared/Snap.lua), so the draft
        -- takes the piece's attachment and place as they are now.
        local cfg = piece.config
        draft.anchorFrameName, draft.snapped = cfg.anchorFrameName, cfg.snapped
        draft.point, draft.relativePoint = cfg.point, cfg.relativePoint
        draft.x, draft.y, draft.xFrac, draft.yFrac = cfg.x, cfg.y, cfg.xFrac, cfg.yFrac
        draft.width, draft.height = cfg.width, cfg.height
        draft.matchWidth, draft.matchHeight = cfg.matchWidth, cfg.matchHeight
        positionEdited = false
    end
    if Tab.page and Tab.page:IsShown() then Tab:RefreshAll() end
end

-- A piece changed outside the editor (Move mode, a "Use for" from the
-- Viewer, or a group action). A new source replaces the draft's source,
-- and a group's new layer replaces the draft's layer.
function T.OnPieceChanged(piece, what)
    if piece and what == "source" and piece.id == selectedID and draft then
        draft.source = UI.Copy(piece.config.source)
    end
    local selected = SelectedPiece()
    if what == "group" and selected and draft then
        draft.strata, draft.frameLevel = selected.config.strata, selected.config.frameLevel
        Tab:TakeSnapshot()
    end
    if Tab.page then Tab:RefreshAll() end
end

--------------------------------------------------------------------------
-- Tab registration
--------------------------------------------------------------------------

-- Returns every piece as a set (AV.SnapshotThemesSet, with each grouped
-- piece's group name), the selected piece with the editor's draft unless
-- savedOnly is true; nil without pieces.
function Tab:SnapshotSet(savedOnly)
    local cfgs = {}
    for _, piece in ipairs(T.PieceManager:GetOrderedPieces()) do
        cfgs[#cfgs + 1] = (not savedOnly and piece.id == selectedID and draft) or piece.config
    end
    if #cfgs == 0 then return nil end
    local set = AV.SnapshotThemesSet(cfgs)
    -- A group's name travels with the set, so the group can be made again.
    for i, entry in ipairs(set) do entry.groupName = T.GroupName(cfgs[i].groupID) end
    return set
end

-- Builds the page the first time the tab is shown.
function Tab:Build(page)
    self.page = page
    local heading = UI.Heading(page, "Themes", "Art and 3D models placed anywhere on screen.")
    self.appliesTo = AV.UI.AppliesTo(page, heading, function() return AV.MyLabel() end)
    self.presetButtons = AV.UI.PresetButtons(page, {
        tool = "themes", askCategory = true,
        devNote = "Saves the pieces as they are now. Using a built-in set's name makes this your edit of that set.",
        onLoad = function(p) Tab:AskLoadSet(p) end,
        snapshot = function() return Tab:SnapshotSet(true) end,
    })
    -- Import... and Export... (Shared/ImportExport.lua): every piece, as a
    -- set, in a text string.
    -- Only while Shared/ImportExport.lua is loaded.
    if AV.UI.ImportExportButtons then
        self.io = AV.UI.ImportExportButtons(page, {
            tool = "themes", what = "set of pieces",
            export = function() return Tab:SnapshotSet() end,
            import = function(data)
                if type(data) ~= "table" or #data == 0 then return false, "it holds no pieces." end
                local pieces = {}
                for _, entry in ipairs(data) do
                    if type(entry) == "table" and type(entry.source) == "table" and #pieces < Tab.IMPORT_MAX_PIECES then
                        -- Each setting of a piece's kind; a group name is
                        -- kept short.
                        AV.MatchKindsDeep(entry, T.CreateDefaultPieceConfig(0))
                        if type(entry.groupName) == "string" then entry.groupName = entry.groupName:sub(1, 40) else entry.groupName = nil end
                        if type(entry.source) == "table" then pieces[#pieces + 1] = entry end
                    end
                end
                if #pieces == 0 then return false, "it holds no pieces." end
                Tab:AskLoadSet({ name = "the imported set", pieces = pieces })
                return true
            end,
            exportNote = "The string holds every piece of this character, with your edits, and where each one sits.",
            importNote = "Paste a NyxStudio Themes string, then click Import. The set replaces all of your pieces (you are asked first).",
            importTip = "Paste a Themes string someone shared. Its pieces replace yours, after asking.",
            exportTip = "Makes a text string of every piece, to share or keep.",
        })
    end
    -- Presets... at the foot: every piece as one set.
    self.presetsMenu = AV.UI.PresetsMenu(page, {
        buttons = self.presetButtons, io = self.io,
        saveAs = function()
            AV.AskSaveUserPreset("themes", function() return Tab:SnapshotSet() end, "set of pieces",
                function(saved) if saved then Tab:SetLoadedSet(saved) end end)
        end,
        update = function() Tab:UpdateLoadedSet() end,
        loaded = function() local n = Tab.loadedSet; return n and AV.UserPresets("themes")[n] ~= nil and n or nil end,
        extra = { { value = "CLEAR", text = "Delete every piece...", fn = function() Tab:AskDeleteAll() end } },
    })
    self.presetsMenu:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", 0, 2)
    self:BuildList(page)
    self:BuildEditor(page)
    self:BuildGroupEditor(page)
    local first = T.PieceManager:GetOrderedPieces()[1]
    self:Select(first and first.id or nil)
end

-- Runs every time the tab is shown: keeps the selection if the piece
-- still exists.
function Tab:OnShow()
    if w.invertCheck then w.invertCheck:Refresh() end
    if not SelectedPiece() then
        local first = T.PieceManager:GetOrderedPieces()[1]
        self:Select(first and first.id or nil)
    else
        self:RefreshAll()
    end
end

-- Runs when the tab is left: closes an open menu.
function Tab:OnHide()
    UI.CloseMenu()
    AV.ArtWindow:Close(true)
end

NS:RegisterTab("themes", {
    build = function(page) Tab:Build(page) end,
    onShow = function(page) Tab:OnShow() end,
    onHide = function(page) Tab:OnHide() end,
})
