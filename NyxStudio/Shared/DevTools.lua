-- NyxStudio/Shared/DevTools.lua
-- Last updated: December 24, 2026 2:45am Pacific
--
-- Developer mode: tools for the addon's author only, switched with
-- /studio dev (NyxStudioDB.devMode, account-wide, off by default). While
-- it is on, a built-in model (one of Nyx's Picks) can be tagged for
-- removal or renamed, any game model can be flagged to join Nyx's Picks,
-- and a tab's look can be saved as a built-in preset; tools/bake_presets.py
-- later writes the presets into BuiltInPresets.lua and tools/bake_dev.py
-- the model changes into Shared/ModelAssets.lua. Everything is kept
-- in NyxStudioDB.dev = { removeModels, renameModels, addModels, presets }.
-- The developer Checklist (Shared/Checklist.lua) keeps its marks in
-- NyxStudioDB.dev.checklist. Art list pictures can be renamed
-- (NyxStudioDB.dev.renameArt), tagged for removal (.removeArt, kept with
-- the picture's name) or flagged as needing revision (.reviseArt, a name
-- and a note); tools/textures/bake_art_names.py writes the names and
-- removals into the art list. The Nyx fills use the same three tables
-- under their own keys (AV.ArtRenameKey);
-- tools/bake_frame_names.py writes those into Shared/FrameNames.lua. A tagged picture stays in the lists while
-- developer mode is on (marked "(remove)") and is left out while it is
-- off; a picture flagged for revision stays, marked "(revise)". Any
-- texture or atlas can also be flagged for pips (.pipFlags, see "Pip
-- flags" below): a still one joins the Pip set menu at once (developer
-- mode only) and tools/bake_pips.py later makes it a built-in set; a
-- flipbook one is kept for review.
--
-- Tagged models stay in the lists while developer mode is on (marked
-- "(remove)") and are left out of them while it is off, so the result can
-- be seen before baking. Renames show everywhere a built-in model's name
-- shows. Settings that already use a tagged model keep loading. A
-- flagged model joins the list at its end, on this account only, until
-- it is baked in.

local ADDON_NAME, NS = ...
NS.AV = NS.AV or {}
local AV = NS.AV

--------------------------------------------------------------------------
-- The switch and the saved tables
--------------------------------------------------------------------------

-- Returns true while developer mode is on. A release build (NS.RELEASE,
-- set by the Release.lua that tools/build_release.py adds) has no
-- developer mode.
function AV.DevMode()
    if NS.RELEASE then return false end
    local db = NS.GetDB and NS:GetDB()
    return type(db) == "table" and db.devMode == true
end

-- Returns NyxStudioDB.dev with all its parts, creating what is missing.
function AV.DevData()
    local db = NS:GetDB()
    if type(db.dev) ~= "table" then db.dev = {} end
    local dev = db.dev
    if type(dev.removeModels) ~= "table" then dev.removeModels = {} end
    if type(dev.renameModels) ~= "table" then dev.renameModels = {} end
    if type(dev.addModels) ~= "table" then dev.addModels = {} end
    if type(dev.renameArt) ~= "table" then dev.renameArt = {} end
    if type(dev.removeArt) ~= "table" then dev.removeArt = {} end
    if type(dev.reviseArt) ~= "table" then dev.reviseArt = {} end
    if type(dev.presets) ~= "table" then dev.presets = {} end
    if type(dev.pipFlags) ~= "table" then dev.pipFlags = {} end
    for _, tool in ipairs({ "castbar", "resources", "themes" }) do
        if type(dev.presets[tool]) ~= "table" then dev.presets[tool] = {} end
    end
    return dev
end

local listeners = {}

-- Adds fn to the functions run when developer mode or the developer
-- tables change.
function AV.OnDevModeChanged(fn)
    if type(fn) == "function" then listeners[#listeners + 1] = fn end
end

-- Counts every change to developer mode or the developer tables, so
-- lists that keep results can tell theirs are out of date.
AV.devVersion = 0

-- Updates the model lists and runs every listener.
function AV.NotifyDevChanged()
    AV.devVersion = (AV.devVersion or 0) + 1
    AV.RefreshModelPresetList()
    for _, fn in ipairs(listeners) do pcall(fn) end
end

-- Turns developer mode on or off and says so in chat.
function AV.SetDevMode(on)
    if NS.RELEASE then return end
    NS:GetDB().devMode = on and true or false
    NS.Print(on and "Developer tools on." or "Developer tools off.")
    AV.NotifyDevChanged()
end

--------------------------------------------------------------------------
-- Built-in models: keys, tags and names
--------------------------------------------------------------------------

-- Returns the key a model is kept under in the developer tables: the
-- file ID for a model file, "KIND:id" for anything else.
function AV.ModelKey(kind, id)
    if kind == "FILEID" then return tonumber(id) end
    return tostring(kind) .. ":" .. tostring(id)
end

-- Built-in entries that are out of AV.ModelPresets because they are
-- tagged and developer mode is off, and the place every built-in entry
-- had in the list, so it goes back to the same place.
local hiddenModels = {}
local listOrder = setmetatable({}, { __mode = "k" })
local lastOrder = 0
for _, entry in ipairs(AV.ModelPresets or {}) do
    lastOrder = lastOrder + 1
    listOrder[entry] = lastOrder
end

-- Returns true for an entry of the built-in model list (marked builtIn in
-- ModelAssets.lua; favorites and other registered presets are not).
function AV.IsBuiltInModelEntry(entry)
    return type(entry) == "table" and entry.builtIn == true and (entry.kind == "FILEID" or entry.kind == "SPELLVISUAL")
end

-- Returns the built-in entry for kind and id, whether it is listed or
-- hidden, or nil.
function AV.FindBuiltInModel(kind, id)
    id = tonumber(id)
    for _, list in ipairs({ AV.ModelPresets, hiddenModels }) do
        for _, e in ipairs(list) do
            if AV.IsBuiltInModelEntry(e) and e.kind == kind and tonumber(e.id) == id then return e end
        end
    end
    return nil
end

-- Returns true when the model is tagged for removal.
function AV.IsModelTaggedForRemoval(kind, id)
    local db = NS.GetDB and NS:GetDB()
    local dev = type(db) == "table" and db.dev
    return type(dev) == "table" and type(dev.removeModels) == "table" and dev.removeModels[AV.ModelKey(kind, id)] == true
end

-- Tags the model for removal (on) or untags it, and updates the lists.
function AV.SetModelTaggedForRemoval(kind, id, on)
    AV.DevData().removeModels[AV.ModelKey(kind, id)] = on and true or nil
    AV.NotifyDevChanged()
end

-- Returns the developer's new name for the model, or nil.
function AV.ModelRename(kind, id)
    local db = NS.GetDB and NS:GetDB()
    local dev = type(db) == "table" and db.dev
    local name = type(dev) == "table" and type(dev.renameModels) == "table" and dev.renameModels[AV.ModelKey(kind, id)]
    if type(name) == "string" and name ~= "" then return name end
    return nil
end

-- Gives the model a new name, or takes the new name away when name is
-- empty, and updates the lists.
function AV.SetModelRename(kind, id, name)
    name = name and (name:gsub("^%s+", ""):gsub("%s+$", "")) or ""
    AV.DevData().renameModels[AV.ModelKey(kind, id)] = name ~= "" and name or nil
    AV.NotifyDevChanged()
end

-- Returns the key an art list item's new name is saved under: "T:<file>"
-- for a whole texture, "T:<file>:<left>,<right>,<top>,<bottom>" (4
-- decimals) for a piece of a sheet, "A:<atlas name>" for an atlas. A Nyx
-- fill (its texture path) has a key of its own, "FILL:<fill>", written
-- by tools/bake_frame_names.py.
function AV.ArtRenameKey(kind, value, crop)
    local fill = kind ~= "ATLAS" and AV.NyxFillNameFromPath and AV.NyxFillNameFromPath(value)
    if fill then return "FILL:" .. fill end
    local k = (kind == "ATLAS" and "A:" or "T:") .. tostring(value)
    if kind ~= "ATLAS" and type(crop) == "table" and #crop == 4
        and not (crop[1] <= 0 and crop[2] >= 1 and crop[3] <= 0 and crop[4] >= 1) then
        k = k .. (":%.4f,%.4f,%.4f,%.4f"):format(crop[1], crop[2], crop[3], crop[4])
    end
    return k
end

-- Returns the new name given to an art list item in developer mode, or
-- nil when it has none.
function AV.ArtRename(kind, value, crop)
    local db = NS.GetDB and NS:GetDB()
    local dev = type(db) == "table" and db.dev
    local names = type(dev) == "table" and dev.renameArt
    local name = type(names) == "table" and names[AV.ArtRenameKey(kind, value, crop)]
    if type(name) == "string" and name ~= "" then return name end
    return nil
end

-- Gives an art list item a new name (developer mode), or takes it away
-- when name is empty. tools/textures/bake_art_names.py writes the names
-- into the art list.
function AV.SetArtRename(kind, value, crop, name)
    name = name and (name:gsub("^%s+", ""):gsub("%s+$", "")) or ""
    name = name:gsub(";", ",")
    AV.DevData().renameArt[AV.ArtRenameKey(kind, value, crop)] = name ~= "" and name or nil
    AV.NotifyDevChanged()
end

-- Returns the developer table name (renameArt, removeArt or reviseArt)
-- when it exists and holds anything, or nil. Never creates it.
local function ArtTable(name)
    local db = NS.GetDB and NS:GetDB()
    local dev = type(db) == "table" and db.dev
    local t = type(dev) == "table" and dev[name]
    if type(t) == "table" and next(t) ~= nil then return t end
    return nil
end

-- Returns true when the art list item is tagged for removal.
function AV.ArtTaggedForRemoval(kind, value, crop)
    local t = ArtTable("removeArt")
    return t ~= nil and t[AV.ArtRenameKey(kind, value, crop)] ~= nil
end

-- Tags the art list item for removal (on) or takes the tag away.
-- name is kept with the tag so the Flagged art list can show it.
function AV.SetArtRemoval(kind, value, crop, on, name)
    AV.DevData().removeArt[AV.ArtRenameKey(kind, value, crop)] = on and tostring(name or value) or nil
    AV.NotifyDevChanged()
end

-- Returns the revision note of an art list item flagged as needing
-- revision ("" when flagged with no note), or nil when it is not.
function AV.ArtRevision(kind, value, crop)
    local t = ArtTable("reviseArt")
    local e = t and t[AV.ArtRenameKey(kind, value, crop)]
    if type(e) == "table" then return tostring(e.note or "") end
    return nil
end

-- Flags the art list item as needing revision with note (on), or takes
-- the flag away. name is kept with the flag for the Flagged art list.
function AV.SetArtRevision(kind, value, crop, on, note, name)
    note = note and (tostring(note):gsub("^%s+", ""):gsub("%s+$", "")) or ""
    AV.DevData().reviseArt[AV.ArtRenameKey(kind, value, crop)] = on and { name = tostring(name or value), note = note } or nil
    AV.NotifyDevChanged()
end

-- Returns true when any art list item is tagged for removal.
function AV.AnyArtTaggedForRemoval()
    return ArtTable("removeArt") ~= nil
end

-- Returns every flagged or renamed art list item, for the Flagged art
-- list: { key, flag = "remove", "revise" or "rename", name, note }, by
-- flag (removals, revisions, then names) and then by name.
function AV.ArtFlagList()
    local out = {}
    local order = { remove = 1, revise = 2, rename = 3 }
    for key, name in pairs(ArtTable("removeArt") or {}) do
        out[#out + 1] = { key = key, flag = "remove", name = tostring(name) }
    end
    for key, e in pairs(ArtTable("reviseArt") or {}) do
        if type(e) == "table" then
            out[#out + 1] = { key = key, flag = "revise", name = tostring(e.name or key), note = tostring(e.note or "") }
        end
    end
    for key, name in pairs(ArtTable("renameArt") or {}) do
        out[#out + 1] = { key = key, flag = "rename", name = tostring(name) }
    end
    table.sort(out, function(a, b)
        if a.flag ~= b.flag then return order[a.flag] < order[b.flag] end
        if a.name:lower() ~= b.name:lower() then return a.name:lower() < b.name:lower() end
        return a.key < b.key
    end)
    return out
end

-- Takes one flag (or a name) away from the art list item kept under key.
function AV.ClearArtFlag(key, flag)
    local dev = AV.DevData()
    local t = flag == "remove" and dev.removeArt or flag == "revise" and dev.reviseArt or flag == "rename" and dev.renameArt
    if t then t[key] = nil end
    AV.NotifyDevChanged()
end

-- Returns the name a model file was flagged for Nyx's Picks with, or nil
-- when it is not flagged.
function AV.ModelFlaggedPick(id)
    local db = NS.GetDB and NS:GetDB()
    local dev = type(db) == "table" and db.dev
    local name = type(dev) == "table" and type(dev.addModels) == "table" and dev.addModels[tonumber(id) or false]
    if type(name) == "string" and name ~= "" then return name end
    return nil
end

-- Flags the model file id to join Nyx's Picks under name (on), or takes
-- the flag away, and updates the lists. Only a vetted model file can be
-- flagged. Returns true when the flag changed.
function AV.SetModelFlaggedPick(id, name, on)
    id = tonumber(id)
    if not id then return false end
    if on then
        if not (AV.IsVettedModelFileID and AV.IsVettedModelFileID(id)) then return false end
        name = tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")
        if name == "" then name = "model " .. id end
        AV.DevData().addModels[id] = name
    else
        AV.DevData().addModels[id] = nil
    end
    AV.NotifyDevChanged()
    return true
end

-- Returns true when the model is one of Nyx's Picks: a model of the
-- built-in list as it stands (with any flagged to join it), not counting
-- the favorites' own entries.
function AV.IsPickModel(kind, id)
    id = tonumber(id)
    for _, e in ipairs(AV.ModelPresets or {}) do
        if not e.favorite and e.kind == kind and tonumber(e.id) == id then return true end
    end
    return false
end

-- Returns the name a list shows for entry: its name, plus " (remove)"
-- for a tagged entry and " (revise)" for art flagged as needing revision,
-- in developer mode.
function AV.PresetLabel(entry)
    local name = tostring(entry and entry.name or "")
    name = AV.PlainModelName(name) or name
    if entry and AV.DevMode() then
        if entry.devRemove then name = name .. " (remove)" end
        if entry.devRevise then name = name .. " (revise)" end
    end
    return name
end

-- Brings AV.ModelPresets up to date with the developer tables, changing
-- the list in place (tools hold it): every built-in entry takes its new
-- name (or its own name back), and a tagged entry is marked devRemove and
-- left out of the list while developer mode is off. Order is kept. A
-- flagged model has one entry after the others (devAdded), which goes
-- when its flag does.
function AV.RefreshModelPresetList()
    local list = AV.ModelPresets
    if type(list) ~= "table" then return end
    local all, flagged = {}, {}
    for _, e in ipairs(list) do
        if not e.devAdded then
            all[#all + 1] = e
        elseif AV.ModelFlaggedPick(e.id) then
            e.name = AV.ModelFlaggedPick(e.id)
            all[#all + 1] = e
            flagged[tonumber(e.id)] = true
        end
    end
    for _, e in ipairs(hiddenModels) do all[#all + 1] = e end
    local db = NS.GetDB and NS:GetDB()
    local add = type(db) == "table" and type(db.dev) == "table" and type(db.dev.addModels) == "table" and db.dev.addModels or {}
    local ids = {}
    for id in pairs(add) do
        if type(id) == "number" and not flagged[id] and not AV.FindBuiltInModel("FILEID", id) then ids[#ids + 1] = id end
    end
    table.sort(ids)
    for _, id in ipairs(ids) do
        all[#all + 1] = { name = add[id], kind = "FILEID", id = id, builtIn = true, devAdded = true }
    end
    for _, e in ipairs(all) do
        if not listOrder[e] then
            lastOrder = lastOrder + 1
            listOrder[e] = lastOrder
        end
    end
    table.sort(all, function(a, b) return listOrder[a] < listOrder[b] end)
    for i = #list, 1, -1 do list[i] = nil end
    hiddenModels = {}
    local devOn = AV.DevMode()
    for _, e in ipairs(all) do
        if AV.IsBuiltInModelEntry(e) then
            local newName = AV.ModelRename(e.kind, e.id)
            if newName then
                e.devOriginalName = e.devOriginalName or e.name
                e.name = newName
            elseif e.devOriginalName then
                e.name = e.devOriginalName
                e.devOriginalName = nil
            end
            e.devRemove = AV.IsModelTaggedForRemoval(e.kind, e.id) or nil
        end
        if e.devRemove and not devOn then
            hiddenModels[#hiddenModels + 1] = e
        else
            list[#list + 1] = e
        end
    end
end

--------------------------------------------------------------------------
-- Developer presets
--------------------------------------------------------------------------

-- Saves data (a look, or a Themes set) as the developer preset name of
-- tool, replacing one with the same name, and updates the menus.
function AV.SaveDevPreset(tool, name, category, data)
    name = tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" then return false end
    local p = { category = (category and category ~= "") and category or nil }
    if tool == "themes" then p.pieces = data else p.look = data end
    AV.DevData().presets[tool][name] = p
    NS.Print("saved the developer preset \"" .. name .. "\".")
    AV.NotifyDevChanged()
    return true
end

-- Empties every developer table (tags, names and presets), after the
-- changes have been baked into the addon's files.
function AV.ClearDevChanges()
    local dev = AV.DevData()
    dev.removeModels, dev.renameModels, dev.addModels, dev.renameArt = {}, {}, {}, {}
    dev.removeArt, dev.reviseArt = {}, {}
    dev.presets = {}
    AV.DevData()
    NS.Print("cleared the developer changes.")
    AV.NotifyDevChanged()
end

local CLEAR_DIALOG = "NYXSTUDIO_DEV_CLEAR"

-- Asks before AV.ClearDevChanges. Without the game's dialogs it clears at
-- once.
function AV.ConfirmClearDevChanges()
    if type(StaticPopupDialogs) ~= "table" or type(StaticPopup_Show) ~= "function" then
        AV.ClearDevChanges()
        return
    end
    StaticPopupDialogs[CLEAR_DIALOG] = StaticPopupDialogs[CLEAR_DIALOG] or {
        text = "Clear all your developer edits (tagged, renamed and flagged models, picture names, picture removals and revision flags, and saved presets)? Do this only after they have been written into the addon's files, or they are lost. This can't be undone.",
        button1 = "Clear",
        button2 = "Cancel",
        OnAccept = function() AV.ClearDevChanges() end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
    }
    StaticPopup_Show(CLEAR_DIALOG)
end

--------------------------------------------------------------------------
-- Developer row for a built-in model
-- "Remove from the list (dev)" and a rename box with "Rename (dev)",
-- shown only in developer mode while the model shown is a built-in one.
--------------------------------------------------------------------------

-- Creates the row on parent: the tag box on one line, the rename box and
-- its button on the next (AV.UI.DEV_ROW_HEIGHT tall in all). getEntry()
-- returns the built-in entry shown (or nil). Returns the row;
-- row:Refresh() shows or hides it and fills it, and row.onShownChanged,
-- when set, runs when it shows or hides.
AV.UI.DEV_ROW_HEIGHT = 48
function AV.UI.DevModelRow(parent, getEntry)
    local UI = NS.UI
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(400, AV.UI.DEV_ROW_HEIGHT)
    row:Hide()
    row.remove = UI.At(UI.Check(row, "Remove from the list (dev)",
        function() local e = row.entry; return e and AV.IsModelTaggedForRemoval(e.kind, e.id) or false end,
        function(on) local e = row.entry; if e then AV.SetModelTaggedForRemoval(e.kind, e.id, on) end end), row, 0, -3)
    row.nameBox = UI.At(AV.UI.Field(row, 220), row, 0, -26)
    row.renameButton = UI.Button(row, 130, 20, "Rename (dev)")
    row.renameButton:SetPoint("LEFT", row.nameBox, "RIGHT", 6, 0)
    row.renameButton:SetScript("OnClick", function()
        local e = row.entry
        if e then AV.SetModelRename(e.kind, e.id, row.nameBox:GetText()) end
    end)
    UI.Tooltip(row.renameButton, "Rename (dev)", "Gives this built-in model a new name. An empty box puts its own name back.")

    function row:Refresh()
        local e = AV.DevMode() and getEntry and getEntry() or nil
        if e and not AV.IsBuiltInModelEntry(e) then e = nil end
        self.entry = e
        local was = self:IsShown()
        self:SetShown(e ~= nil)
        if e then
            self.remove:Refresh()
            self.nameBox:SetText(AV.ModelRename(e.kind, e.id) or e.devOriginalName or e.name or "")
        end
        if was ~= (e ~= nil) and self.onShownChanged then self.onShownChanged(e ~= nil) end
    end
    AV.OnDevModeChanged(function() row:Refresh() end)
    return row
end

--------------------------------------------------------------------------
-- Developer preset name prompt
--------------------------------------------------------------------------

local Prompt = {}
AV.UI.DevPresetPrompt = Prompt

-- Builds the prompt window: a name box, a category box (Themes only),
-- Save and Cancel.
function Prompt:Build()
    local UI = NS.UI
    local frame = AV.UI.FlatWindow("NyxStudioDevPresetPrompt", 380, 178, "Save as built-in preset (dev)", {
        onClose = function() Prompt:Hide() end,
    })
    self.frame = frame
    self.noteText = UI.At(UI.Text(frame, "Kept with your developer edits until it is written into the addon's files.", nil, UI.MUTED, 356), frame, 12, -42)
    self.nameLabel = UI.At(UI.Text(frame, "Name", nil, UI.LABEL), frame, 12, -76)
    self.nameBox = UI.At(AV.UI.Field(frame, 260), frame, 108, -72)
    self.categoryLabel = UI.At(UI.Text(frame, "Category", nil, UI.LABEL), frame, 12, -106)
    self.categoryBox = UI.At(AV.UI.Field(frame, 260), frame, 108, -102)
    self.saveButton = UI.Button(frame, 90, 22, "Save")
    self.saveButton:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -12, 12)
    self.saveButton:SetScript("OnClick", function() Prompt:Save() end)
    self.cancelButton = UI.Button(frame, 90, 22, "Cancel")
    self.cancelButton:SetPoint("RIGHT", self.saveButton, "LEFT", -8, 0)
    self.cancelButton:SetScript("OnClick", function() Prompt:Hide() end)
end

-- Opens the prompt. opts: askCategory (show the category box),
-- onSave(name, category), and title, note, name and category (the
-- window's title, the gray line and the boxes' text; a preset's when
-- left out).
function Prompt:Show(opts)
    if not self.frame then self:Build() end
    self.opts = opts or {}
    self.frame:SetTitle(self.opts.title or "Save as built-in preset (dev)")
    self.noteText:SetText(self.opts.note or "Kept with your developer edits until it is written into the addon's files.")
    self.nameBox:SetText(self.opts.name or "")
    self.categoryBox:SetText(self.opts.category or "")
    local ask = self.opts.askCategory and true or false
    self.categoryLabel:SetShown(ask)
    self.categoryBox:SetShown(ask)
    self.frame:Show()
end

-- Saves with the typed name (nothing happens without one) and closes.
function Prompt:Save()
    local name = (self.nameBox:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" then
        NS.Print("type a name first.")
        return
    end
    local category = self.categoryBox:IsShown() and self.categoryBox:GetText() or nil
    if self.opts.onSave then self.opts.onSave(name, category) end
    self:Hide()
end

-- Closes the prompt.
function Prompt:Hide()
    if self.frame then self.frame:Hide() end
end

--------------------------------------------------------------------------
-- Developer window for an art list picture
-- One window for every developer edit of a picture: its new name, the
-- removal tag, the revision flag with its note, and its pip flag (or the
-- flagged picture it is the empty pip of). Save keeps them all.
--------------------------------------------------------------------------

local ArtPrompt = { state = {} }
AV.UI.DevArtPrompt = ArtPrompt

-- Builds the window: the picture's list name, a name box, Tag for
-- removal, Needs revision with a note box, Save and Cancel.
function ArtPrompt:Build()
    local UI = NS.UI
    local st = self.state
    local frame = AV.UI.FlatWindow("NyxStudioDevArtPrompt", 380, 372, "Edit picture (dev)", {
        onClose = function() ArtPrompt:Hide() end,
    })
    self.frame = frame
    self.pictureText = UI.At(UI.Text(frame, "", nil, UI.LABEL, 356), frame, 12, -42)
    self.pictureText:SetWordWrap(false)
    self.nameLabel = UI.At(UI.Text(frame, "New name", nil, UI.LABEL), frame, 12, -72)
    self.nameBox = UI.At(AV.UI.Field(frame, 250), frame, 118, -68)
    self.removeCheck = UI.At(UI.Check(frame, "Tag for removal",
        function() return st.remove end,
        function(on) st.remove = on and true or false end), frame, 12, -102)
    self.reviseCheck = UI.At(UI.Check(frame, "Needs revision",
        function() return st.revise end,
        function(on) st.revise = on and true or false; ArtPrompt:LayoutNote() end), frame, 12, -128)
    self.noteLabel = UI.At(UI.Text(frame, "What to change", nil, UI.LABEL), frame, 12, -156)
    self.noteBox = UI.At(AV.UI.Field(frame, 250), frame, 118, -152)
    self.hintText = UI.At(UI.Text(frame, "An empty name keeps the list's name. Kept with your developer edits until they are written into the art list.", nil, UI.MUTED, 356), frame, 12, -182)
    -- Pips: flag this picture as a pip (still, or kept for review to make
    -- a flipbook), or make it the empty picture of a flagged one.
    UI.Section(frame, "Pips", 12, -220, 356)
    self.pipCheck = UI.At(UI.Check(frame, "Flag for pips",
        function() return st.pipMode ~= nil end,
        function(on) st.pipMode = on and (st.pipLastMode or "STILL") or nil; ArtPrompt:LayoutPips() end), frame, 12, -244)
    UI.Tooltip(self.pipCheck, "Flag for pips", "Either way the picture becomes a pip set option at once (developer mode only) and plays the Transition picked on the bar. Its empty picture is found by name when the game has a dark or empty twin (such as -w- and -b-); otherwise pick one with Empty picture for, or empty pips show it greyed. Flipbook also puts it on the review list, to make a hand-drawn sheet for later. tools/bake_pips.py writes the flags into the addon.")
    self.pipMode = UI.Segment(frame, { { value = "STILL", text = "Still" }, { value = "FLIPBOOK", text = "Flipbook" } },
        function() return st.pipMode or st.pipLastMode or "STILL" end,
        function(v) st.pipMode, st.pipLastMode = v, v end, 90)
    UI.At(self.pipMode, frame, 134, -242)
    self.unlitLabel = UI.At(UI.Text(frame, "Empty picture for", nil, UI.LABEL), frame, 12, -276)
    self.unlitMenu = UI.Dropdown(frame, 230, function() return ArtPrompt:UnlitChoices() end,
        function() return st.unlitFor or "NONE" end,
        function(v) st.unlitFor = (v ~= "NONE") and v or nil end, { maxRows = 14, menuWidth = 300 })
    UI.At(self.unlitMenu, frame, 138, -272)
    UI.Tooltip(self.unlitMenu, "Empty picture for", "Makes this picture what an empty pip shows for a flagged still picture, such as an empty socket for a filled gem. None: this picture is no flag's empty picture.")
    self.pipHint = UI.At(UI.Text(frame, "", nil, UI.MUTED, 356), frame, 12, -302)
    self.saveButton = UI.Button(frame, 90, 22, "Save")
    self.saveButton:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -12, 12)
    self.saveButton:SetScript("OnClick", function() ArtPrompt:Save() end)
    self.cancelButton = UI.Button(frame, 90, 22, "Cancel")
    self.cancelButton:SetPoint("RIGHT", self.saveButton, "LEFT", -8, 0)
    self.cancelButton:SetScript("OnClick", function() ArtPrompt:Hide() end)
end

-- Returns the Empty picture for menu: None, then every picture flagged
-- Still except this one.
function ArtPrompt:UnlitChoices()
    local list = { { value = "NONE", text = "None" } }
    local item = self.item
    local own = item and AV.ArtRenameKey(item.kind, item.value, item.crop)
    for _, e in ipairs(AV.PipFlagList("STILL")) do
        if e.key ~= own then list[#list + 1] = { value = e.key, text = tostring(e.flag.name or e.flag.value) } end
    end
    return list
end

-- Shows the pip controls for the flag being edited.
function ArtPrompt:LayoutPips()
    local st = self.state
    local flagged = st.pipMode ~= nil
    self.pipMode:SetShown(flagged)
    self.pipCheck:Refresh()
    self.pipMode:Refresh()
    self.unlitMenu:Refresh()
    local hint
    if st.pipMode == "STILL" then
        hint = "Shows under Flagged (dev) in the Pip set menu once saved, with a transition."
    elseif st.pipMode == "FLIPBOOK" then
        hint = "A Pip set option too; also on the review list (/studio pipflags) for a hand-drawn sheet later."
    else
        hint = "Or tick nothing and pick which flagged picture this is the empty pip of."
    end
    self.pipHint:SetText(hint)
end

-- Shows the note box only while Needs revision is ticked.
function ArtPrompt:LayoutNote()
    local on = self.state.revise and true or false
    self.noteLabel:SetShown(on)
    self.noteBox:SetShown(on)
end

-- Opens the window for item (an art list entry: kind, value, crop, name
-- and devOriginalName). onSave() runs after the edits are kept.
function ArtPrompt:Show(item, onSave)
    if not item then return end
    if not self.frame then self:Build() end
    self.item, self.onSave = item, onSave
    local listName = item.devOriginalName or item.name or tostring(item.value)
    self.listName = listName
    local note = AV.ArtRevision(item.kind, item.value, item.crop)
    self.state.remove = AV.ArtTaggedForRemoval(item.kind, item.value, item.crop)
    self.state.revise = note ~= nil
    self.pictureText:SetText("Picture: " .. tostring(listName))
    self.nameBox:SetText(AV.ArtRename(item.kind, item.value, item.crop) or "")
    self.noteBox:SetText(note or "")
    self.removeCheck:Refresh()
    self.reviseCheck:Refresh()
    self:LayoutNote()
    local flag = AV.PipFlag(item.kind, item.value, item.crop)
    self.state.pipMode = flag and flag.mode or nil
    self.state.pipLastMode = flag and flag.mode or "STILL"
    self.state.unlitFor = AV.PipUnlitOwner(item.kind, item.value, item.crop)
    self:LayoutPips()
    self.frame:Show()
end

-- Keeps the name, the removal tag and the revision flag, then closes.
-- Only what changed is written, so an unchanged edit leaves no trace.
function ArtPrompt:Save()
    local item = self.item
    if not item then return self:Hide() end
    local k, v, c = item.kind, item.value, item.crop
    local name = (self.nameBox:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local shownName = name ~= "" and name or self.listName
    if name ~= (AV.ArtRename(k, v, c) or "") then AV.SetArtRename(k, v, c, name) end
    if self.state.remove ~= AV.ArtTaggedForRemoval(k, v, c) then
        AV.SetArtRemoval(k, v, c, self.state.remove, shownName)
    end
    local oldNote = AV.ArtRevision(k, v, c)
    local note = (self.noteBox:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if self.state.revise then
        if oldNote ~= note then AV.SetArtRevision(k, v, c, true, note, shownName) end
    elseif oldNote ~= nil then
        AV.SetArtRevision(k, v, c, false)
    end
    -- The pip flag and the empty picture, when they changed.
    local flag = AV.PipFlag(k, v, c)
    local w, h
    if AV.ArtItemSize then w, h = AV.ArtItemSize(item) end
    if (flag and flag.mode) ~= self.state.pipMode or (flag and flag.name ~= shownName) then
        AV.SetPipFlag(k, v, c, self.state.pipMode, shownName, w, h)
    end
    if AV.PipUnlitOwner(k, v, c) ~= self.state.unlitFor then
        AV.SetPipUnlit(k, v, c, self.state.unlitFor, shownName, w, h)
    end
    item.name = shownName
    item.devOriginalName = name ~= "" and self.listName or nil
    item.devRemove = self.state.remove or nil
    item.devRevise = self.state.revise or nil
    self:Hide()
    if self.onSave then pcall(self.onSave) end
end

-- Closes the window.
function ArtPrompt:Hide()
    if self.frame then self.frame:Hide() end
end

--------------------------------------------------------------------------
-- Pip flags
-- NyxStudioDB.dev.pipFlags[key] = { kind, value, crop, w, h, name, mode,
-- unlit, added }, key from AV.ArtRenameKey (w and h: the picture's size):
--   mode   "STILL" (a picture used as it is: a pip set option at once, in
--          developer mode) or "FLIPBOOK" (kept for review, to be made
--          into an animated sheet later; not a set option)
--   unlit  nil (empty pips show the same picture greyed and dimmed) or
--          { kind, value, crop, name }: the picture for an empty pip,
--          picked by flagging that picture as "Empty picture for" this one
--   added  time() when flagged, so the list can show the newest first
--------------------------------------------------------------------------

AV.PIP_FLAG_MODES = { STILL = true, FLIPBOOK = true }

-- Returns a copy of a crop { left, right, top, bottom }, or nil.
local function CopyCrop(crop)
    if type(crop) ~= "table" then return nil end
    return { crop[1], crop[2], crop[3], crop[4] }
end

-- Returns the pip flag of a picture, or nil.
function AV.PipFlag(kind, value, crop)
    return AV.DevData().pipFlags[AV.ArtRenameKey(kind, value, crop)]
end

-- Flags a picture for pips with mode ("STILL" or "FLIPBOOK"), or takes
-- the flag off with mode nil. name is the name it is listed under. A flag
-- that is taken off also stops being any flag's empty picture.
function AV.SetPipFlag(kind, value, crop, mode, name, w, h)
    local flags = AV.DevData().pipFlags
    local key = AV.ArtRenameKey(kind, value, crop)
    if not AV.PIP_FLAG_MODES[mode] then
        flags[key] = nil
    else
        local f = flags[key] or { added = (type(time) == "function" and time()) or 0 }
        f.kind, f.value, f.crop = kind, value, CopyCrop(crop)
        f.mode = mode
        f.w, f.h = tonumber(w) or f.w, tonumber(h) or f.h
        f.name = (type(name) == "string" and name ~= "") and name or tostring(value)
        flags[key] = f
    end
    AV.NotifyDevChanged()
end

-- Returns the key of the flag whose empty picture this picture is, or nil.
function AV.PipUnlitOwner(kind, value, crop)
    local key = AV.ArtRenameKey(kind, value, crop)
    for k, f in pairs(AV.DevData().pipFlags) do
        local u = type(f) == "table" and f.unlit
        if type(u) == "table" and AV.ArtRenameKey(u.kind, u.value, u.crop) == key then return k end
    end
    return nil
end

-- Makes this picture the empty picture of the flag with key ownerKey
-- (nil: of no flag). A picture is the empty picture of one flag at most.
function AV.SetPipUnlit(kind, value, crop, ownerKey, name, w, h)
    local flags = AV.DevData().pipFlags
    local old = AV.PipUnlitOwner(kind, value, crop)
    if old and flags[old] then flags[old].unlit = nil end
    local owner = ownerKey and flags[ownerKey]
    if owner then
        owner.unlit = { kind = kind, value = value, crop = CopyCrop(crop), name = name, w = tonumber(w), h = tonumber(h) }
    end
    AV.NotifyDevChanged()
end

-- Returns the pip flags as a list of { key, flag }, newest first.
function AV.PipFlagList(mode)
    local list = {}
    for k, f in pairs(AV.DevData().pipFlags) do
        if type(f) == "table" and (not mode or f.mode == mode) then list[#list + 1] = { key = k, flag = f } end
    end
    table.sort(list, function(a, b)
        local x, y = tonumber(a.flag.added) or 0, tonumber(b.flag.added) or 0
        if x ~= y then return x > y end
        return a.key < b.key
    end)
    return list
end

-- Prints every pip flag in chat, still ones first, each with its kind,
-- name and path (and its empty picture), so the list can be reviewed.
function AV.PrintPipFlags()
    local any = false
    for _, mode in ipairs({ "STILL", "FLIPBOOK" }) do
        local list = AV.PipFlagList(mode)
        if #list > 0 then
            any = true
            NS.Print(("%s pips (%d):"):format(mode == "STILL" and "Still" or "Flipbook review", #list))
            for _, e in ipairs(list) do
                local f = e.flag
                local line = ("  %s  |cff888888%s %s|r"):format(tostring(f.name), f.kind == "ATLAS" and "atlas" or "texture", tostring(f.value))
                if type(f.unlit) == "table" then line = line .. "  |cff888888empty: " .. tostring(f.unlit.name or f.unlit.value) .. "|r" end
                NS.Print(line)
            end
        end
    end
    if not any then NS.Print("no pictures are flagged for pips. In developer mode, open a picture in the Texture Viewer and click Edit (dev)....") end
end

--------------------------------------------------------------------------
-- Startup
-- The saved settings are read once NyxStudio has loaded.
--------------------------------------------------------------------------

-- The Nyx fills follow every developer change (Shared/BarFrames.lua,
-- loaded before this file).
if AV.RefreshNyxFillPresets then AV.OnDevModeChanged(AV.RefreshNyxFillPresets) end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(self, event, name)
    if event == "ADDON_LOADED" and name ~= ADDON_NAME then return end
    -- Favorites join the list at login, so the list is brought up to date
    -- then too. The Nyx fills take their developer names and flags once
    -- the saved settings are read.
    AV.RefreshModelPresetList()
    if AV.RefreshNyxFillPresets then AV.RefreshNyxFillPresets() end
    if event == "PLAYER_LOGIN" then self:UnregisterAllEvents() end
end)
