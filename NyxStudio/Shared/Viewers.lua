-- NyxStudio/Shared/Viewers.lua
-- Last updated: December 5, 2026 8:55am Pacific
--
-- The part the Texture Viewer and the Model Viewer share (the "viewer"
-- module table): the list of favorites (models, textures and stop
-- motions the player saved), grouped by the player's own categories,
-- removing one after a confirmation, sending the model or texture on
-- screen to a tool through the "Use for" targets other tools register
-- (NS:RegisterAssetTarget), the two viewers' saved settings, and the
-- pieces of their pages that look the same in both (the Favorites list,
-- the Use for row and the stacked save row). Neither viewer shows
-- anything on screen outside its windows, so they have no Move mode,
-- test values or ElvUI restyle.

local ADDON_NAME, NS = ...
NS.AV = NS.AV or {}
local AV = NS.AV
local V = NS:Module("viewer")

-- The two viewer tools, by tool key.
V.TOOLS = { "textureviewer", "modelviewer" }

-- The kinds of favorites, in the order the Favorites lists show them.
-- type is the viewers' word for it, label the text of its tag, savedKey
-- the table in NyxStudioViewerDB that keeps them ("flipbook" is the word
-- players' saved stop motions use).
V.FAVORITE_TYPES = {
    { type = "model", label = "MODEL", savedKey = "customModelPresets" },
    { type = "texture", label = "TEXTURE", savedKey = "customArtPresets" },
    { type = "flipbook", label = "STOP MOTION", savedKey = "customFlipbookPresets" },
}

--------------------------------------------------------------------------
-- Saved settings
-- NyxStudioViewerDB (AV.db) keeps the Texture Viewer's settings in
-- textureViewer = { tab } and the Model Viewer's in modelViewer = { tab,
-- lastModel, popout }; viewer.lastTool names the viewer used last, which
-- "/studio viewer" opens. Settings saved under viewer.tab,
-- viewer.lastModel, viewer.popout and the pop-out window size
-- windowSize.NyxStudioViewerWindow move to these keys the first time they
-- are read.
--------------------------------------------------------------------------

-- The tool and sub-tab each saved viewer.tab value opens.
local OLD_TABS = {
    models = { "modelviewer", "models" },
    textures = { "textureviewer", "crop" },
    flipbooks = { "textureviewer", "stopmotion" },
    favorites = { "textureviewer", "favorites" },
}

-- Moves the viewer.* settings in db (a NyxStudioViewerDB table)
-- to the two viewers' keys and makes sure those exist. Settings already
-- in the new keys are kept. Safe to run again.
function V.MigrateSettings(db)
    if type(db) ~= "table" then return end
    if type(db.viewer) ~= "table" then db.viewer = {} end
    if type(db.textureViewer) ~= "table" then db.textureViewer = {} end
    if type(db.modelViewer) ~= "table" then db.modelViewer = {} end
    local old, tv, mv = db.viewer, db.textureViewer, db.modelViewer
    local moved = OLD_TABS[old.tab]
    if moved then
        local target = moved[1] == "modelviewer" and mv or tv
        if target.tab == nil then target.tab = moved[2] end
        if old.lastTool == nil then old.lastTool = moved[1] end
    end
    old.tab = nil
    if old.lastModel ~= nil then
        if mv.lastModel == nil then mv.lastModel = old.lastModel end
        old.lastModel = nil
    end
    if old.popout ~= nil then
        if mv.popout == nil then mv.popout = old.popout end
        old.popout = nil
    end
    local sizes = db.windowSize
    if type(sizes) == "table" and sizes.NyxStudioViewerWindow ~= nil then
        if sizes.NyxStudioModelViewerWindow == nil then sizes.NyxStudioModelViewerWindow = sizes.NyxStudioViewerWindow end
        sizes.NyxStudioViewerWindow = nil
    end
end

-- Returns the saved settings table of one viewer ("textureviewer" or
-- "modelviewer"), moving older settings first. A table that is not saved
-- is returned before the settings are loaded.
function V.Settings(tool)
    if not AV.db then return {} end
    V.MigrateSettings(AV.db)
    return tool == "modelviewer" and AV.db.modelViewer or AV.db.textureViewer
end

-- Returns the tool key of the viewer used last (the Texture Viewer when
-- none was).
function V.LastTool()
    if AV.db then V.MigrateSettings(AV.db) end
    local last = AV.db and AV.db.viewer.lastTool
    if last == "modelviewer" then return "modelviewer" end
    return "textureviewer"
end

-- Remembers the viewer used last.
function V.SetLastTool(tool)
    if not AV.db then return end
    V.MigrateSettings(AV.db)
    AV.db.viewer.lastTool = tool
end

--------------------------------------------------------------------------
-- Favorites
--------------------------------------------------------------------------

-- Returns one line of detail for a saved favorite, such as "Spell Visual
-- 171384", "Atlas UF-Chi-WindFX" or, for a stop motion, where the game
-- shows it and how it plays ("Profession window skill bar, Fishing,
-- loops"). A saved
-- model of a kind that cannot be shown reads "Model 123 (can't be
-- shown)".
function V.DescribeFavorite(favType, p)
    if favType == "model" then
        if not AV.IsModelKindShown(p.kind) then return "Model " .. tostring(p.id) .. " (can't be shown)" end
        return (AV.ModelAssetKindLabels[p.kind] or tostring(p.kind)) .. " " .. tostring(p.id)
    elseif favType == "texture" then
        return (p.kind == "ATLAS" and "Atlas " or "Texture ") .. tostring(p.value)
    end
    local play = p.loop == false and "plays once" or "loops"
    local speed = tonumber(p.speed) or 1
    if speed ~= 1 then play = play .. string.format(", speed x%s", (string.format("%.2f", speed):gsub("0+$", ""):gsub("%.$", ""))) end
    return tostring(p.where or p.atlas or p.value) .. ", " .. play
end

-- Returns the saved favorites as a list of { type, label, name, detail,
-- category, preset }, grouped by category in the order
-- AV.FavoriteCategories gives (AV.FAVORITES_CATEGORY first, then A to
-- Z). Within a category: models, then textures, then stop motions, each
-- in the order they were saved. types, when given, is a set of the types
-- to list ({ texture = true, flipbook = true }); without it every type is
-- listed.
function V.GetFavorites(types)
    local byCategory = {}
    local db = AV.db or {}
    for _, t in ipairs(V.FAVORITE_TYPES) do
        if not types or types[t.type] then
            -- Stop motion favorites come from AV.StopMotionFavorites, which
            -- leaves out saved ones that are not one of the game's.
            local saved = db[t.savedKey] or {}
            if t.type == "flipbook" then saved = AV.StopMotionFavorites and AV.StopMotionFavorites() or {} end
            for _, p in ipairs(saved) do
                local category = AV.TidyFavoriteCategory(p.category)
                byCategory[category] = byCategory[category] or {}
                table.insert(byCategory[category], {
                    type = t.type, label = t.label, name = p.name, category = category,
                    detail = V.DescribeFavorite(t.type, p), preset = p,
                })
            end
        end
    end
    local out = {}
    for _, category in ipairs(AV.FavoriteCategories()) do
        for _, fav in ipairs(byCategory[category] or {}) do out[#out + 1] = fav end
    end
    return out
end

-- Returns the rows of a Favorites list: before each category's
-- favorites, a heading row { header = category, count = n }, then the
-- favorites themselves (see V.GetFavorites; types as there).
function V.GetFavoriteRows(types)
    local rows, current, heading = {}, nil, nil
    for _, fav in ipairs(V.GetFavorites(types)) do
        if fav.category ~= current then
            current = fav.category
            heading = { header = current, count = 0 }
            rows[#rows + 1] = heading
        end
        heading.count = heading.count + 1
        rows[#rows + 1] = fav
    end
    return rows
end

-- Removes a favorite of type favType at once: preset is its saved record
-- or listed entry (or its name). Returns true when one was removed.
function V.RemoveFavorite(favType, preset)
    local name = type(preset) == "table" and preset.name or preset
    if favType == "model" then return AV.RemoveCustomModelPreset(preset) end
    if favType == "texture" then return AV.RemoveCustomArtPreset(name) end
    if favType == "flipbook" then return AV.RemoveStopMotionFavorite(name) end
    return false
end

-- The confirmation asked before a favorite is removed. It is added to the
-- game's dialog table the first time it is needed.
local REMOVE_DIALOG = "NYXSTUDIO_REMOVE_FAVORITE"

local function RegisterRemoveDialog()
    if type(StaticPopupDialogs) ~= "table" or StaticPopupDialogs[REMOVE_DIALOG] then return end
    StaticPopupDialogs[REMOVE_DIALOG] = {
        text = "Remove \"%s\" from your favorites?",
        button1 = "Remove",
        button2 = "Cancel",
        OnAccept = function(_, data)
            if data and data.onAccept then data.onAccept() end
        end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
    }
end

-- Asks before removing a favorite (preset is its saved record). On
-- Remove, the favorite is removed and onDone runs. Without the game's
-- dialogs it is removed at once.
function V.ConfirmRemoveFavorite(favType, preset, onDone)
    local name = type(preset) == "table" and preset.name or preset
    local function remove()
        V.RemoveFavorite(favType, preset)
        if onDone then onDone() end
    end
    if type(StaticPopup_Show) ~= "function" or type(StaticPopupDialogs) ~= "table" then
        remove()
        return
    end
    RegisterRemoveDialog()
    StaticPopup_Show(REMOVE_DIALOG, name, nil, { onAccept = remove })
end

-- Redraws the Favorites lists and save rows of both viewers (where they
-- are built). Other tools call V.Tab:RefreshFavorites() after adding a
-- favorite.
function V.RefreshAllFavorites()
    for _, key in ipairs(V.TOOLS) do
        local tab = NS:Module(key).Tab
        if tab and tab.RefreshFavorites then tab:RefreshFavorites() end
    end
end

V.Tab = { RefreshFavorites = function() V.RefreshAllFavorites() end }

--------------------------------------------------------------------------
-- "Use for"
-- A target is { id, label, accepts = { model, texture }, apply(asset) }
-- (see NS:RegisterAssetTarget in Core.lua).
--------------------------------------------------------------------------

-- Returns the menu choices for the targets that take assetType ("model"
-- or "texture"): a list of { value = id, text = label }.
function V.TargetChoices(assetType)
    local out = {}
    for _, t in ipairs(NS:AssetTargetsFor(assetType)) do
        out[#out + 1] = { value = t.id, text = t.label or t.id }
    end
    return out
end

-- Returns the registered target with this id that takes assetType, or
-- nil.
function V.FindTarget(assetType, id)
    for _, t in ipairs(NS:AssetTargetsFor(assetType)) do
        if t.id == id then return t end
    end
    return nil
end

-- Returns the asset for the model shown in a model view.
function V.ModelAsset(view)
    return { type = "model", kind = view:GetCurrentKind(), id = view:GetCurrentID() }
end

-- Returns the asset for a texture: from a texture view (only a texture,
-- not an atlas, carries its crop), or from a texture list item.
function V.TextureAsset(viewOrItem)
    if type(viewOrItem.GetCurrentKind) == "function" then
        local view = viewOrItem
        local kind = view:GetCurrentKind()
        return {
            type = "texture", kind = kind, value = view:GetCurrentValue(),
            crop = kind == "TEXTURE" and view:GetCropCoords() or nil,
        }
    end
    local item = viewOrItem
    return { type = "texture", kind = item.kind, value = tostring(item.value), crop = item.kind == "TEXTURE" and item.crop or nil }
end

-- Sends asset to the target with id targetId. A model loaded from a game
-- model file is checked by AV.ConfirmFileIDModel first. onDone(label), when
-- given, runs once the target took the asset, with the target's name.
-- Returns false when there is no such target.
function V.SendAsset(targetId, asset, onDone)
    local target = V.FindTarget(asset.type, targetId)
    if not target then return false end
    local function send()
        local label = tostring(target.label or target.id)
        local ok, err = pcall(target.apply, asset)
        if ok then
            NS.Print("sent to " .. label .. ".")
            if onDone then onDone(label) end
        else
            NS.Print("could not send it to " .. label .. ": " .. tostring(err))
        end
    end
    if asset.type == "model" and asset.kind == "FILEID" then
        AV.ConfirmFileIDModel(asset.id, send)
    else
        send()
    end
    return true
end

--------------------------------------------------------------------------
-- Page pieces both viewers use
--------------------------------------------------------------------------

-- The question Use asks before it sends anything (V.ConfirmUseFor).
local USE_FOR_DIALOG = "NYXSTUDIO_USE_FOR"

-- Asks "Put this on <label>?" before a Viewer pick replaces what a tool
-- shows, because Use writes straight into that tool's saved look. onYes
-- runs on Use; Escape or Cancel does nothing. Without the game's dialogs
-- (tests) onYes runs at once.
function V.ConfirmUseFor(label, onYes)
    if type(StaticPopupDialogs) ~= "table" or type(StaticPopup_Show) ~= "function" then
        onYes()
        return
    end
    if not StaticPopupDialogs[USE_FOR_DIALOG] then
        StaticPopupDialogs[USE_FOR_DIALOG] = {
            text = "Put this on %s?\n\nIt replaces what is there now and is saved right away. There is no undo.",
            button1 = "Use",
            button2 = "Cancel",
            OnAccept = function(_, data) if data and data.onYes then data.onYes() end end,
            timeout = 0,
            whileDead = true,
            hideOnEscape = true,
            preferredIndex = 3,
        }
    end
    StaticPopup_Show(USE_FOR_DIALOG, tostring(label), nil, { onYes = onYes })
end

-- Builds the "Use for" block in a details panel at x, y, w wide: a label,
-- then a menu of the tools that take assetType and a Use button that
-- sends makeAsset() to the chosen one, after asking (V.ConfirmUseFor).
-- The menu starts on "Choose where..." so nothing is picked for the
-- player, and Use stays off until a place is chosen. onApplied(label)
-- runs when the tool took it. Returns the block: block.menu,
-- block.button, block.target (the chosen id, "" for none) and
-- block:Refresh(), which drops a chosen place that is gone and turns Use
-- off when nothing is chosen.
function V.UseForBlock(parent, x, y, w, assetType, makeAsset, onApplied)
    local UI = NS.UI
    local block = { target = "" }
    block.label = UI.At(UI.Text(parent, "Use for", nil, UI.LABEL), parent, x, y)
    local function choices()
        local list = V.TargetChoices(assetType)
        if #list == 0 then return { { value = "", text = "Nothing uses this" } } end
        table.insert(list, 1, { value = "", text = "Choose where..." })
        return list
    end
    block.menu = UI.At(UI.Dropdown(parent, w - 62, choices,
        function() return block.target end,
        function(v)
            block.target = v
            block.button:SetEnabled(v ~= nil and v ~= "")
        end, { menuWidth = 340 }), parent, x, y - 16)
    -- A long tool name is shortened with "..." so it stays on the menu.
    local refresh = block.menu.Refresh
    function block.menu:Refresh()
        refresh(self)
        AV.UI.FitText(self.text, self.text:GetText(), w - 62 - 28)
    end
    block.button = UI.Button(parent, 54, 20, "Use")
    block.button:SetPoint("LEFT", block.menu, "RIGHT", 8, 0)
    block.menu:Refresh()
    block.button:SetScript("OnClick", function()
        if not block.target or block.target == "" then return end
        local asset = makeAsset()
        if not asset then return end
        local target = V.FindTarget(assetType, block.target)
        if not target then return end
        local id = block.target
        V.ConfirmUseFor(target.label or target.id, function() V.SendAsset(id, asset, onApplied) end)
    end)
    function block:Refresh()
        local list = V.TargetChoices(assetType)
        local found = false
        for _, c in ipairs(list) do
            if c.value == self.target then found = true end
        end
        if not found then self.target = "" end
        self.menu:Refresh()
        self.button:SetEnabled(self.target ~= nil and self.target ~= "")
    end
    block:Refresh()
    return block
end

-- Builds the save row stacked for a narrow panel, at x, y, w wide: the
-- name box on the first line, the category menu and Save to favorites on
-- the second (AV.UI.FavoriteSaveRow). opts as FavoriteSaveRow's. Returns
-- the row.
function V.StackedSaveRow(parent, x, y, w, opts)
    local UI = NS.UI
    local saveW = 124
    opts = opts or {}
    opts.nameW, opts.categoryW, opts.saveW = w, w - saveW - 6, saveW
    local row = UI.At(AV.UI.FavoriteSaveRow(parent, opts), parent, x, y)
    row:SetSize(w, 46)
    row.categoryMenu.frame:ClearAllPoints()
    row.categoryMenu.frame:SetPoint("TOPLEFT", row.nameBox, "BOTTOMLEFT", 0, -6)
    row.saveButton:ClearAllPoints()
    row.saveButton:SetPoint("LEFT", row.categoryMenu.frame, "RIGHT", 6, 0)
    return row
end

local FAV_ROW_H, FAV_ROW_STEP = 28, 32

-- Builds a Favorites page on body (w x h): a heading, a line of help and
-- the list of favorites of the given types (a set, see V.GetFavorites),
-- grouped by category, each with Show and Remove. onShow(fav) runs for
-- Show. Returns the page: page.panel, page.list, page.empty and
-- page:Refresh().
function V.FavoritesPage(body, w, h, types, help, onShow)
    local UI = NS.UI
    local panel = UI.At(UI.Panel(body, w, h), body, 0, 0)
    UI.Section(panel, "Your favorites", 14, -12, w - 28)
    UI.At(UI.Text(panel, help, nil, UI.LABEL, w - 28), panel, 14, -36)
    for _, col in ipairs({ { "Kind", 24 }, { "Name", 126 }, { "Details", 400 } }) do
        UI.At(UI.Text(panel, col[1], nil, UI.MUTED), panel, col[2], -66)
    end
    local page = { panel = panel, types = types }
    -- A row shows either a category heading or one favorite.
    local list = AV.UI.ScrollList(panel, w - 20, h - 104, {
        rowHeight = FAV_ROW_H, rowStep = FAV_ROW_STEP,
        createRow = function(listFrame, rowW)
            local row = CreateFrame("Frame", nil, listFrame, "BackdropTemplate")
            row:SetSize(rowW, FAV_ROW_H)
            row.heading = UI.At(UI.Text(row, "", "GameFontNormal", UI.GOLD), row, 6, -10)
            row.heading:SetWordWrap(false)
            row.pill = UI.At(AV.UI.KindPill(row, 100), row, 6, -5)
            row.name = UI.At(UI.Text(row, "", "GameFontHighlight"), row, 116, -8)
            row.name:SetWordWrap(false)
            row.detail = UI.At(UI.Text(row, "", nil, UI.MUTED), row, 390, -9)
            row.detail:SetWordWrap(false)
            row.remove = UI.Button(row, 70, 20, "Remove")
            row.remove:SetPoint("RIGHT", row, "RIGHT", -6, 0)
            row.show = UI.Button(row, 60, 20, "Show")
            row.show:SetPoint("RIGHT", row.remove, "LEFT", -6, 0)
            row.rowWidth = rowW
            return row
        end,
        fillRow = function(row, item)
            local isHeading = item.header ~= nil
            row.heading:SetShown(isHeading)
            for _, part in ipairs({ row.pill, row.name, row.detail, row.remove, row.show }) do
                part:SetShown(not isHeading)
            end
            if isHeading then
                pcall(row.SetBackdrop, row, nil)
                AV.UI.FitText(row.heading, item.header .. "  (" .. item.count .. ")", row.rowWidth - 12)
                return
            end
            UI.Flat(row, UI.ROW_BG, UI.ROW_BORDER)
            row.pill:SetKind(item.label)
            AV.UI.FitText(row.name, item.name, 264)
            AV.UI.FitText(row.detail, item.detail, row.rowWidth - 390 - 150)
            row.show:SetScript("OnClick", function() onShow(item) end)
            row.remove:SetScript("OnClick", function()
                V.ConfirmRemoveFavorite(item.type, item.preset, function() V.RefreshAllFavorites() end)
            end)
        end,
    })
    UI.At(list, panel, 10, -84)
    page.list = list
    page.empty = UI.At(UI.Text(panel, "No favorites yet. Use \"Save to favorites\" beside a preview.", nil, UI.MUTED, w - 28), panel, 14, -92)
    function page:Refresh()
        local items = V.GetFavoriteRows(self.types)
        self.list:SetItems(items, true)
        self.empty:SetShown(#items == 0)
    end
    return page
end
