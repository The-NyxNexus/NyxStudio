-- NyxStudio/Shared/LookPresets.lua
-- Last updated: December 28, 2026 8:12pm Pacific
--
-- Look presets for the Cast Bar, Resource Bars and Themes tabs: which
-- settings make up a tool's look (AV.LOOK_FIELDS, the one place they are
-- listed), taking a snapshot of a look, putting a look into a tab's
-- draft, the list of presets a tab offers (the built-in ones from
-- BuiltInPresets.lua, plus, in developer mode, the ones saved with
-- "Save as built-in preset (dev)...") and the "Load a preset..." menu
-- with the developer save button beside it.

local ADDON_NAME, NS = ...
NS.AV = NS.AV or {}
local AV = NS.AV

--------------------------------------------------------------------------
-- Look fields
-- A look preset carries only how a bar or piece looks: colors, art,
-- models and their framing, sizes, icon, spark, lag and border settings,
-- textures and fill modes. Where it sits, what it is attached to,
-- whether it is locked or turned on, and (for a resource bar) which
-- resource it shows are left out. A Themes preset is a whole set of
-- pieces; because a piece without its place means nothing, each piece
-- also carries its placement (AV.THEMES_PLACEMENT_FIELDS).
--------------------------------------------------------------------------

AV.LOOK_FIELDS = {
    castbar = {
        "width", "height", "orientation", "growth",
        "showIcon", "iconShape", "showRing", "ringArt", "ringGlow", "glowMatch", "glowColor", "iconPosition", "castIconSize", "ringColor", "ringMatch",
        "showBorder", "borderSize", "borderColor", "borderMatch",
        "showSpellName", "showTime", "showEmpowerStages", "channelCenterMode", "channelFill", "stageColorsOn", "stageColor1", "stageColor2", "stageColor3", "stageColor4", "showStageNumber", "stageColorMode", "stageArt1", "stageArt2", "stageArt3", "stageArt4",
        "sparkEnabled", "sparkShowMode", "sparkSize", "sparkColor", "spark2Size", "spark2Color",
        "showLag", "lagColor", "lagPlacement", "lagSide",
        "fillColor", "fillColor2", "fillBlend", "notInterruptibleColor", "failColor", "bgColor",
        "shakeOnInterrupt", "shakeStrength",
        "model", "artLayer", "fillGradientDir", "fillArt", "fillArtFill", "fillOpacity", "edgeStyle", "edgeSize", "edgeColor", "edgeMatch", "edgeMatchBar", "backing", "animShapeFree",
    },
    resources = {
        "width", "height", "orientation", "growth", "forceSmooth", "showText",
        "fillColor", "fillColor2", "fillBlend", "fillOpacity", "bgColor", "motion", "liquid",
        "sparkEnabled", "sparkShowMode", "sparkSize",
        "model", "artLayer", "fillGradientDir", "artLayerFill", "artBackdrop", "pipArt", "badge",
        "edgeStyle", "edgeSize", "edgeColor", "edgeMatch", "edgeMatchBar", "backing", "animShapeFree", "boost",
    },
    themes = {
        "name", "width", "height", "rotation", "alpha", "color", "blendMode",
        "flipH", "flipV", "strata", "frameLevel", "source",
    },
}

-- The settings a preset never carries, by tool. Kept here so a test can
-- check that every setting of a tool is either part of the look or
-- listed as left out.
AV.LOOK_LEFT_OUT = {
    castbar = { "enabled", "deleted", "loadOn", "point", "relativePoint", "x", "y", "anchorFrameName", "xFrac", "yFrac", "locked", "showInstant", "instantIconOnly", "instantNamePos", "instantNameSize", "instantNameColor", "instantNameLayer", "instantHidden", "instantHideMounts", "instantHideGeneral", "instantHideOffGCD", "instantHideGlide", "instantShowConsumables" },
    resources = { "id", "name", "enabled", "resource", "point", "relativePoint", "x", "y",
        "anchorFrameName", "xFrac", "yFrac", "locked" },
    themes = { "id", "enabled", "locked" },
}

-- Where each piece of a Themes set sits: kept with the set.
AV.THEMES_PLACEMENT_FIELDS = { "point", "relativePoint", "anchorFrameName", "xFrac", "yFrac", "x", "y", "matchWidth", "matchHeight", "hideWithTarget", "groupID" }

-- Returns a deep copy of v.
local function Copy(v)
    if type(v) ~= "table" then return v end
    local out = {}
    for k, x in pairs(v) do out[k] = Copy(x) end
    return out
end

--------------------------------------------------------------------------
-- Snapshots and loading
--------------------------------------------------------------------------

-- Returns a copy of the look fields of cfg for tool ("castbar",
-- "resources" or "themes"; for Themes, one piece). A field cfg does not
-- have is left out.
function AV.SnapshotLook(tool, cfg)
    local look = {}
    for _, k in ipairs(AV.LOOK_FIELDS[tool] or {}) do
        if cfg[k] ~= nil then look[k] = Copy(cfg[k]) end
    end
    return look
end

-- Returns a Themes set: one entry per piece (in order) holding its look,
-- its placement and setID, the piece's number in the set, so a piece
-- attached to another piece of the set can be attached to its new copy
-- when the set is loaded.
function AV.SnapshotThemesSet(pieceConfigs)
    local set = {}
    for _, cfg in ipairs(pieceConfigs or {}) do
        local entry = AV.SnapshotLook("themes", cfg)
        for _, k in ipairs(AV.THEMES_PLACEMENT_FIELDS) do
            if cfg[k] ~= nil then entry[k] = Copy(cfg[k]) end
        end
        entry.setID = cfg.id
        set[#set + 1] = entry
    end
    return set
end

-- Puts look into target (a tab's draft): every look field of tool is set
-- to the preset's value, and a field the preset does not have is
-- cleared, so the target ends up looking exactly like the preset. Other
-- settings (place, attach target, lock, on) are not touched. The caller
-- fills in defaults afterwards.
function AV.ApplyLook(tool, target, look)
    for _, k in ipairs(AV.LOOK_FIELDS[tool] or {}) do
        target[k] = Copy(look and look[k])
    end
    return target
end

--------------------------------------------------------------------------
-- The presets a tab offers
--------------------------------------------------------------------------

-- The player's own presets, saved with "Save as New Preset": per tool,
-- name -> { look } (Resource Bars) or { pieces } (Themes), kept for the
-- whole account in NyxStudioDB.userPresets. The Cast Bar keeps its own
-- in its appearances (Modules/CastBar/Appearances.lua).
AV.USER_PRESETS_GROUP = "Your presets"

-- Returns the player's presets of tool (name -> preset), creating the
-- table when needed.
function AV.UserPresets(tool)
    local db = NS:GetDB()
    if type(db.userPresets) ~= "table" then db.userPresets = {} end
    if type(db.userPresets[tool]) ~= "table" then db.userPresets[tool] = {} end
    return db.userPresets[tool]
end

local userPresetWatchers = {}

-- Runs fn whenever a player's preset is saved or deleted.
function AV.OnUserPresetsChanged(fn)
    userPresetWatchers[#userPresetWatchers + 1] = fn
end

local function NotifyUserPresets()
    for _, fn in ipairs(userPresetWatchers) do fn() end
end

-- Returns the names of the player's presets of tool, sorted.
function AV.UserPresetNames(tool)
    local names = {}
    for name in pairs(AV.UserPresets(tool)) do names[#names + 1] = name end
    table.sort(names)
    return names
end

-- Saves data (a look, or a Themes set) as the player's preset name of
-- tool, replacing one of that name. Returns the trimmed name, or nil
-- for an empty one.
function AV.SaveUserPreset(tool, name, data)
    name = tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" then return nil end
    local p = {}
    if tool == "themes" then p.pieces = Copy(data) else p.look = Copy(data) end
    AV.UserPresets(tool)[name] = p
    NotifyUserPresets()
    return name
end

-- Deletes the player's preset name of tool.
function AV.DeleteUserPreset(tool, name)
    AV.UserPresets(tool)[name] = nil
    NotifyUserPresets()
end

-- Returns the presets of tool, as a list of { name, category, look (or
-- pieces for Themes), dev, user, editsBuiltIn }: the player's own presets
-- sorted by name with user = true, then the built-in presets in the
-- order BuiltInPresets.lua lists them, then, in developer mode, the
-- presets saved with "Save as built-in preset (dev)..." sorted by name,
-- with dev = true. In developer mode a saved preset with a built-in
-- one's name takes that one's place (editsBuiltIn = true), keeping its
-- category when the saved one has none.
function AV.GetLookPresets(tool)
    local out = {}
    if tool ~= "castbar" then
        local own = AV.UserPresets(tool)
        for _, name in ipairs(AV.UserPresetNames(tool)) do
            local p = Copy(own[name])
            p.name, p.user, p.category = name, true, AV.USER_PRESETS_GROUP
            out[#out + 1] = p
        end
    end
    local dev = AV.DevMode and AV.DevMode()
    local saved = dev and AV.DevData().presets[tool] or {}
    local builtIn = NS.BuiltInPresets and NS.BuiltInPresets[tool] or {}
    local taken = {}
    for _, p in ipairs(builtIn) do
        if type(p) == "table" and p.name then
            if type(saved[p.name]) == "table" then
                local edit = Copy(saved[p.name])
                edit.name, edit.dev, edit.editsBuiltIn = p.name, true, true
                if edit.category == nil then edit.category = p.category end
                out[#out + 1] = edit
                taken[p.name] = true
            else
                out[#out + 1] = p
            end
        end
    end
    if dev then
        local names = {}
        for name in pairs(saved) do
            if not taken[name] then names[#names + 1] = name end
        end
        table.sort(names)
        for _, name in ipairs(names) do
            local p = Copy(saved[name])
            p.name, p.dev = name, true
            out[#out + 1] = p
        end
    end
    return out
end

--------------------------------------------------------------------------
-- Developer edits: discarding one, and resetting a set to the original
--------------------------------------------------------------------------

-- Returns the names of the developer presets of tool (edits of built-in
-- ones and new ones), sorted.
function AV.DevPresetNames(tool)
    local names = {}
    if not (AV.DevMode and AV.DevMode()) then return names end
    for name in pairs(AV.DevData().presets[tool] or {}) do names[#names + 1] = name end
    table.sort(names)
    return names
end

-- Throws away the developer preset name of tool: an edit of a built-in
-- preset goes back to the one in the addon's files.
function AV.DiscardDevPreset(tool, name)
    AV.DevData().presets[tool][name] = nil
    if AV.NotifyDevChanged then AV.NotifyDevChanged() end
end

-- Returns the built-in preset of tool called name, or nil.
local function BuiltInPreset(tool, name)
    for _, p in ipairs(NS.BuiltInPresets and NS.BuiltInPresets[tool] or {}) do
        if type(p) == "table" and p.name == name then return p end
    end
    return nil
end

-- Returns the names of the built-in presets of tool that can be reset:
-- those with an original (kept when an edit was written into the
-- addon's files) and those with a developer edit, in the menu's order.
function AV.ResettablePresetNames(tool)
    local names = {}
    if not (AV.DevMode and AV.DevMode()) then return names end
    local saved = AV.DevData().presets[tool] or {}
    for _, p in ipairs(NS.BuiltInPresets and NS.BuiltInPresets[tool] or {}) do
        if type(p) == "table" and p.name and (type(p.original) == "table" or saved[p.name] ~= nil) then
            names[#names + 1] = p.name
        end
    end
    return names
end

-- Puts the built-in preset name of tool back the way it first came. With
-- an original, that becomes the developer edit (so it shows at once and
-- is written into the addon's files like any edit) and "original" is
-- returned; without one, the developer edit is thrown away and
-- "discarded" is returned. nil when there is no such built-in preset.
function AV.ResetPresetToOriginal(tool, name)
    local p = BuiltInPreset(tool, name)
    if not p then return nil end
    local result
    if type(p.original) == "table" then
        local o = Copy(p.original)
        if o.category == nil then o.category = p.category end
        AV.DevData().presets[tool][name] = o
        result = "original"
    else
        AV.DevData().presets[tool][name] = nil
        result = "discarded"
    end
    if AV.NotifyDevChanged then AV.NotifyDevChanged() end
    return result
end

--------------------------------------------------------------------------
-- "Load a preset..." and the developer save button
--------------------------------------------------------------------------

-- Creates the preset buttons of a tab on parent. opts:
--   tool          "castbar", "resources" or "themes"
--   onLoad(p)     loads preset p (an entry of AV.GetLookPresets)
--   snapshot()    returns what "Save as built-in preset (dev)..." saves:
--                 a look (Cast Bar, Resource Bars) or a set (Themes);
--                 nil when there is nothing to save
--   askCategory   true asks for a category too (Themes)
--   devNote       the gray line of the developer save prompt
-- The developer save prompt starts with the name and category of the
-- last built-in or developer preset loaded (obj.lastLoaded), so saving
-- an edited preset under its own name replaces it.
-- Returns { load, dev, Refresh }. load is the "Load a preset..." menu,
-- shown only when there is a preset to load; dev is the developer save
-- button, shown only in developer mode. The caller places both.
function AV.UI.PresetButtons(parent, opts)
    local UI = NS.UI
    local obj = {}
    local function presets() return AV.GetLookPresets(opts.tool) end
    local DELETE, DISCARD, RESET = "DELETE_SAVED", "DISCARD_DEV", "RESET_ORIGINAL"
    function obj.choices()
        local list = {}
        for i, p in ipairs(presets()) do
            local mark = p.editsBuiltIn and " (dev edit)" or (p.dev and " (dev)" or "")
            list[#list + 1] = { value = i, text = p.name .. mark }
        end
        if opts.tool ~= "castbar" and #AV.UserPresetNames(opts.tool) > 0 then
            list[#list + 1] = { value = DELETE, text = "Delete a saved preset..." }
        end
        if #AV.DevPresetNames(opts.tool) > 0 then
            list[#list + 1] = { value = DISCARD, text = "Discard a dev edit..." }
        end
        if #AV.ResettablePresetNames(opts.tool) > 0 then
            list[#list + 1] = { value = RESET, text = "Reset a set to the original..." }
        end
        return list
    end
    function obj.pick(i)
        if i == DELETE or i == DISCARD or i == RESET then
            AV.UI.DeletePresets:Open(opts.tool, (i == DISCARD and "discard") or (i == RESET and "reset") or "user")
            return
        end
        local p = presets()[i]
        if p then obj:SetLastLoaded({ name = p.name, category = p.category, user = p.user }) end
        if p and opts.onLoad then opts.onLoad(p) end
    end
    local load = UI.Dropdown(parent, 150, function() return obj.choices() end, function() return nil end,
        function(i) obj.pick(i) end, { maxRows = 20, menuWidth = 240 })
    function load:Refresh() self.text:SetText("Load a preset...") end
    load:Refresh()
    UI.Tooltip(load, "Load a preset", "Puts a saved appearance into the editor: one of your presets or a ready-made one. It shows at once; Undo changes takes it back off.")
    obj.load = load

    local dev = UI.Button(parent, 220, 22, "Save as built-in preset (dev)...")
    dev:SetScript("OnClick", function()
        local data = opts.snapshot and opts.snapshot()
        if not data then
            NS.Print("there is nothing to save as a preset here.")
            return
        end
        -- The last preset loaded (not one of the player's own) is offered,
        -- so saving under its name makes the edit that preset.
        local last = obj.lastLoaded
        if last and last.user then last = nil end
        AV.UI.DevPresetPrompt:Show({
            tool = opts.tool, askCategory = opts.askCategory,
            name = last and last.name, category = last and last.category,
            note = opts.devNote,
            onSave = function(name, category) AV.SaveDevPreset(opts.tool, name, category, data) end,
        })
    end)
    obj.dev = dev

    -- "Update preset (dev)": writes the editor over the built-in or
    -- developer preset loaded last, keeping its name and category.
    local devUpdate = UI.Button(parent, 150, 22, "Update preset (dev)")
    devUpdate:SetPoint("RIGHT", dev, "LEFT", -8, 0)
    devUpdate:SetScript("OnClick", function()
        local last = obj.lastLoaded
        if not last or last.user then return end
        local data = opts.snapshot and opts.snapshot()
        if not data then
            NS.Print("there is nothing to save as a preset here.")
            return
        end
        if AV.SaveDevPreset(opts.tool, last.name, last.category, data) ~= false then
            NS.Print("updated the preset \"" .. last.name .. "\" (dev).")
        end
    end)
    UI.Tooltip(devUpdate, "Update preset (dev)", "Saves the editor over the built-in preset you loaded last, under the same name and category. Developer mode only.")
    obj.devUpdate = devUpdate

    -- Remembers the preset loaded last ({ name, category, user }), or
    -- forgets it with nil. Owners that load presets their own way (the Cast
    -- Bar's Load a preset...) call this too.
    function obj:SetLastLoaded(last)
        self.lastLoaded = last
        self:Refresh()
    end

    function obj:Refresh()
        load:SetShown(#presets() > 0)
        local devOn = AV.DevMode and AV.DevMode() or false
        dev:SetShown(devOn)
        local last = self.lastLoaded
        devUpdate:SetShown(devOn and last ~= nil and not last.user)
        if devOn and last and not last.user then
            devUpdate:SetText("Update \"" .. tostring(last.name) .. "\" (dev)")
            if devUpdate.GetFontString and devUpdate:GetFontString() and devUpdate:GetFontString().GetStringWidth then
                local tw = devUpdate:GetFontString():GetStringWidth() or 0
                devUpdate:SetWidth(math.max(150, math.min(260, tw + 20)))
            end
        end
    end
    if AV.OnDevModeChanged then AV.OnDevModeChanged(function() obj:Refresh() end) end
    AV.OnUserPresetsChanged(function() obj:Refresh() end)
    obj:Refresh()
    return obj
end

--------------------------------------------------------------------------
-- "Save as New Preset" and "Delete a saved preset..."
--------------------------------------------------------------------------

-- Asks for a name and saves what snapshot() returns as the player's
-- preset of tool (asking first when the name is in use). what names the
-- thing in the note ("resource bar", "set of pieces"); onSaved runs after.
function AV.AskSaveUserPreset(tool, snapshot, what, onSaved)
    AV.UI.NamePrompt:Open({
        title = "Save as new preset", text = "",
        note = "Keeps the " .. what .. " in the editor under this name, for any character to use from the presets menu. It does not change what is on your screen.",
        onSave = function(name)
            local data = snapshot()
            if not data then
                NS.Print("there is nothing to save as a preset here.")
                return
            end
            local function save()
                local saved = AV.SaveUserPreset(tool, name, data)
                if saved then NS.Print("saved the preset \"" .. saved .. "\". Find it in the presets menu.") end
                if onSaved then onSaved(saved) end
            end
            if AV.UserPresets(tool)[name] then
                AV.UI.Confirm("NYXSTUDIO_REPLACE_PRESET", "A preset called \"" .. name .. "\" already exists. Replace it?", "Replace", save)
            else
                save()
            end
        end,
    })
end

--------------------------------------------------------------------------
-- The Presets... menu (December 24, 2026, UI revamp)
-- One button at the foot of a tool's page for everything about presets:
-- Save as New Preset, Update, Import, Export, each preset to put on, and
-- the rest of PresetButtons' menu. opts:
--   buttons    AV.UI.PresetButtons' return (its own buttons are hidden)
--   io         AV.UI.ImportExportButtons' return, or nil (also hidden)
--   saveAs()   asks for a name and saves the editor as a new preset
--   update()   saves the editor over the loaded preset
--   loaded()   the player's preset loaded or saved last, or nil
--   import(), export()    in place of io, for a tool with its own window
--   extra      more lines: a list of { value, text, fn }
--   choices(), pick(v)    in place of the buttons' own list
-- Returns the menu button.
--------------------------------------------------------------------------
function AV.UI.PresetsMenu(parent, opts)
    local UI = NS.UI
    local pb, io = opts.buttons, opts.io
    -- Kept for their work, not shown.
    local shelf = CreateFrame("Frame", nil, parent)
    shelf:Hide()
    for _, b in ipairs({ pb.load, pb.dev, pb.devUpdate, io and io.import, io and io.export }) do b:SetParent(shelf) end
    local function click(b)
        local fn = b and b:GetScript("OnClick")
        if fn then fn(b) end
    end
    local menu
    menu = UI.Dropdown(parent, 110, function()
        local list = { { value = "SAVE", text = "Save as New Preset..." } }
        local loaded = opts.loaded and opts.loaded()
        if loaded then list[#list + 1] = { value = "UPDATE", text = "Update \"" .. loaded .. "\"" } end
        if io or opts.import then
            list[#list + 1] = { value = "IMPORT", text = "Import..." }
            list[#list + 1] = { value = "EXPORT", text = "Export..." }
        end
        for _, c in ipairs((opts.choices or pb.choices)()) do
            list[#list + 1] = { value = c.value, text = type(c.value) == "number" and ("Use " .. c.text) or c.text }
        end
        for _, x in ipairs(opts.extra or {}) do list[#list + 1] = x end
        if AV.DevMode and AV.DevMode() then
            list[#list + 1] = { value = "DEV", text = "Save as built-in preset (dev)..." }
            if pb.lastLoaded and not pb.lastLoaded.user then list[#list + 1] = { value = "DEVUPDATE", text = "Update preset (dev)" } end
        end
        return list
    end, function() return nil end, function(v)
        for _, x in ipairs(opts.extra or {}) do if x.value == v then x.fn() return end end
        if v == "SAVE" then opts.saveAs()
        elseif v == "UPDATE" then opts.update()
        elseif v == "IMPORT" then if opts.import then opts.import() else click(io.import) end
        elseif v == "EXPORT" then if opts.export then opts.export() else click(io.export) end
        elseif v == "DEV" then click(pb.dev)
        elseif v == "DEVUPDATE" then click(pb.devUpdate)
        else (opts.pick or pb.pick)(v) end
    end, { maxRows = 20, menuWidth = 240 })
    function menu:Refresh() self.text:SetText("Presets...") end
    menu:Refresh()
    UI.Tooltip(menu, "Presets", "Keep this appearance under a name, put a saved one on, or share it as text with Import and Export.")
    return menu
end

-- The window that lists presets of one tool with one action for the
-- chosen one. Its modes: "user" (the player's presets; Delete), and, in
-- developer mode, "discard" (developer edits; Discard) and "reset"
-- (built-in presets that can go back to the original; Reset). Each asks
-- first.
local DeletePresets = {}
AV.UI.DeletePresets = DeletePresets

local MODES = {
    user = {
        title = "Delete a saved preset", button = "Delete", empty = "No saved presets.",
        names = function(tool) return AV.UserPresetNames(tool) end,
        dialog = "NYXSTUDIO_DELETE_PRESET",
        ask = function(name) return "Delete the preset \"" .. name .. "\"? This can't be undone. Anything that already uses its appearance keeps it." end,
        run = function(tool, name) AV.DeleteUserPreset(tool, name) end,
    },
    discard = {
        title = "Discard a dev edit", button = "Discard", empty = "No dev edits.",
        names = function(tool) return AV.DevPresetNames(tool) end,
        dialog = "NYXSTUDIO_DISCARD_DEV_PRESET",
        ask = function(name) return "Throw away your dev edit \"" .. name .. "\"? A built-in set goes back to how it is in the addon now. This can't be undone." end,
        run = function(tool, name)
            AV.DiscardDevPreset(tool, name)
            NS.Print("threw away the dev edit \"" .. name .. "\".")
        end,
    },
    reset = {
        title = "Reset a set to the original", button = "Reset", empty = "Nothing to reset.",
        names = function(tool) return AV.ResettablePresetNames(tool) end,
        dialog = "NYXSTUDIO_RESET_PRESET",
        ask = function(name) return "Put \"" .. name .. "\" back the way it first came? This replaces any dev edit of it. Once it is written into the addon's files, everyone gets the original again." end,
        run = function(tool, name)
            local result = AV.ResetPresetToOriginal(tool, name)
            if result == "original" then
                NS.Print("\"" .. name .. "\" is back to the original as a dev edit. Load it to see it.")
            elseif result == "discarded" then
                NS.Print("\"" .. name .. "\" is back to how it is in the addon.")
            end
        end,
    },
}

-- Opens the window for tool's presets in mode ("user" when left out).
function DeletePresets:Open(tool, mode)
    local UI = NS.UI
    local f = self.frame
    if not f then
        f = AV.UI.FlatWindow("NyxStudioDeletePresets", 320, 300, "Delete a saved preset")
        f.list = AV.UI.ScrollList(f, 292, 196, {
            createRow = function(listFrame, rowW) return UI.ListRow(listFrame, rowW, 26) end,
            fillRow = function(row, name)
                row:SetData(name, "")
                row:SetSelected(name == f.chosen)
                row:SetScript("OnClick", function()
                    f.chosen = name
                    DeletePresets:Sync()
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
            local m = MODES[f.mode]
            AV.UI.Confirm(m.dialog, m.ask(name), m.button, function()
                m.run(f.tool, name)
                f.chosen = nil
                DeletePresets:Sync()
            end)
        end)
        f.delete = delete
        self.frame = f
    end
    f.tool, f.chosen = tool, nil
    f.mode = MODES[mode] and mode or "user"
    local m = MODES[f.mode]
    if f.SetTitle then f:SetTitle(m.title) end
    f.delete:SetText(m.button)
    f.empty:SetText(m.empty)
    f:Show()
    self:Sync()
end

-- Redraws the window.
function DeletePresets:Sync()
    local f = self.frame
    if not f then return end
    local names = MODES[f.mode].names(f.tool)
    f.list:SetItems(names, true)
    f.empty:SetShown(#names == 0)
    f.delete:SetEnabled(f.chosen ~= nil)
end
