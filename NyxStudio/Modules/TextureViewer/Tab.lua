-- NyxStudio/Modules/TextureViewer/Tab.lua
-- Last updated: December 5, 2026 8:55am Pacific
--
-- The Texture Viewer tab: sub-tabs Browse, Crop and fit, Stop Motion and
-- Favorites.
-- - Browse: filters on the left (search, Textures / Atlases / All, the
--   categories with their counts, expansion, shape and a line naming
--   where the lists come from), a paged thumbnail grid in the middle
--   (AV.NewTextureGrid) and the details panel on the right, laid out like
--   the Model Viewer's: the picture at its true shape, name, kind and ID
--   or atlas name, size and shape, expansion, category and path, "Crop
--   and fit", the favorite name, category and Save to favorites, and
--   "Use for", which sends the texture to another tool.
-- - Crop and fit: the shared texture view's crop and fit panel for the
--   picked texture, with "Use for".
-- - Stop Motion: the game's own stop motions (animated sheets of frames).
-- - Favorites: the saved textures and stop motions by category, with
--   Show and Remove.

local ADDON_NAME, NS = ...
local AV = NS.AV
local UI = NS.UI
local X = NS:Module("textureviewer")
local V = NS:Module("viewer")
local T = {}
X.Tab = T

--------------------------------------------------------------------------
-- Layout
--------------------------------------------------------------------------

local PAGE_W = NS.PAGE_WIDTH or 788
local BODY_Y = -70
local BODY_H = (NS.PAGE_HEIGHT or 588) - 70
local FILTER_W = 184
local DETAILS_W = 232
local GRID_X = FILTER_W + 8
local GRID_W = PAGE_W - GRID_X - DETAILS_W - 8
local DETAILS_X = PAGE_W - DETAILS_W
local INNER_W = DETAILS_W - 20
local PICTURE_H = 130
local USE_BAR_H = 34
local SEARCH_DELAY = 0.25
-- Height of the category list: shorter when the art list adds the
-- Treasures chip and the theme menu.
local CATEGORY_LIST_H = 198
local CATEGORY_LIST_ART_H = 160
-- Most rows the theme menu shows at once; the wheel scrolls the rest.
local THEME_MENU_ROWS = 16

local SUB_TABS = { "Browse", "Crop and fit", "Stop Motion", "Favorites" }
local SUB_KEYS = { "browse", "crop", "stopmotion", "favorites" }
local BROWSE, CROP, STOPMOTION, FAVORITES = 1, 2, 3, 4

-- Shows text in place of a hint for a few seconds, in color (default
-- gold). fs.normalText is the hint it goes back to.
local function Flash(fs, normal, text, color)
    fs.normalText = normal
    fs.normalColor = UI.LABEL
    AV.UI.FlashText(fs, text, color, 6)
end

--------------------------------------------------------------------------
-- Browse: filters
--------------------------------------------------------------------------

-- Builds a row of joined chips, each its own width (widths[i]), one of
-- them chosen. get() returns the chosen value; set(v) runs on a click.
-- Returns the row, with buttons and Refresh().
local function ChipRow(parent, choices, widths, get, set)
    local row = CreateFrame("Frame", nil, parent)
    row.buttons = {}
    local x = 0
    for i, c in ipairs(choices) do
        local b = UI.Button(row, widths[i], 20, c.text)
        b:SetPoint("TOPLEFT", row, "TOPLEFT", x, 0)
        b.value = c.value
        b:SetScript("OnClick", function()
            set(c.value)
            row:Refresh()
        end)
        row.buttons[i] = b
        x = x + widths[i] - 1
    end
    row:SetSize(x + 1, 20)
    function row:Refresh()
        local v = get()
        for _, b in ipairs(self.buttons) do
            b:SetSelected(b.value == v)
            -- The chosen chip sits above its neighbours so its whole
            -- border shows.
            b:SetFrameLevel(self:GetFrameLevel() + (b.value == v and 2 or 1))
        end
    end
    row:Refresh()
    return row
end

-- Builds the filter column. Every change calls B:Update().
local function BuildFilters(B, body)
    local w = FILTER_W - 20
    local panel = UI.At(UI.Panel(body, FILTER_W, BODY_H), body, 0, 0)
    B.filterPanel = panel
    local c = B.choices

    B.searchBox = UI.At(AV.UI.Field(panel, w), panel, 10, -10)
    AV.UI.Placeholder(B.searchBox, "Search")
    B.searchBox:HookScript("OnTextChanged", function(box, userInput)
        if not userInput then return end
        B.searchSerial = (B.searchSerial or 0) + 1
        local serial = B.searchSerial
        local function run()
            if serial ~= B.searchSerial then return end
            c.query = box:GetText() or ""
            B:Update()
        end
        if C_Timer and C_Timer.After then C_Timer.After(SEARCH_DELAY, run) else run() end
    end)

    B.kindChips = UI.At(ChipRow(panel, X.KIND_CHOICES, { 68, 62, 36 },
        function() return c.kindChip end,
        function(v)
            c.kindChip = v
            c.category = nil
            B:Update()
        end), panel, 10, -38)

    -- Treasures: only the standout art (tier 1 of the art list).
    B.treasuresChip = UI.At(UI.Button(panel, w, 20, "Treasures"), panel, 10, -62)
    B.treasuresChip:SetScript("OnClick", function()
        c.treasures = not c.treasures or nil
        B:Update()
    end)
    local label = B.treasuresChip:GetFontString()
    label:ClearAllPoints()
    label:SetPoint("CENTER", B.treasuresChip, "CENTER", 8, 0)
    local gem = AV.UI.TreasureGem(B.treasuresChip, 12)
    gem:SetPoint("RIGHT", label, "LEFT", -5, 0)
    gem:Show()
    UI.Tooltip(B.treasuresChip, "Treasures", "Shows only the standout pictures, the ones marked with a gold gem.")

    B.categoryLabel = UI.At(UI.Text(panel, "Category", nil, UI.LABEL), panel, 10, -66)
    B.categoryList = AV.UI.ScrollList(panel, w, CATEGORY_LIST_H, {
        rowHeight = 20, rowStep = 22,
        createRow = function(listFrame, rowW)
            local row = UI.ListRow(listFrame, rowW, 20)
            row:SetScript("OnClick", function(self)
                if not self.item then return end
                c.category = self.item.category
                B:Update()
            end)
            return row
        end,
        fillRow = function(row, item)
            row.item = item
            row:SetData(item.text, tostring(item.count))
            row:SetSelected(item.category == c.category)
            local noteW = row.note:GetStringWidth() or 0
            AV.UI.FitText(row.name, item.text, row:GetWidth() - 22 - noteW)
        end,
    })
    UI.At(B.categoryList, panel, 10, -82)

    B.themeLabel = UI.At(UI.Text(panel, "Theme", nil, UI.LABEL), panel, 10, -290)
    B.themeMenu = UI.At(UI.Dropdown(panel, w, X.ThemeChoices,
        function() return c.theme or "ALL" end,
        function(v)
            c.theme = v
            B:Update()
        end, { maxRows = THEME_MENU_ROWS }), panel, 10, -306)

    B.expansionLabel = UI.At(UI.Text(panel, "Expansion", nil, UI.LABEL), panel, 10, -290)
    B.expansionMenu = UI.At(UI.Dropdown(panel, w, X.ExpansionChoices(),
        function() return c.expansion or "ALL" end,
        function(v)
            c.expansion = v
            B:Update()
        end), panel, 10, -306)

    B.shapeLabel = UI.At(UI.Text(panel, "Shape", nil, UI.LABEL), panel, 10, -336)
    B.shapeChips = UI.At(ChipRow(panel, X.SHAPE_CHOICES, { 34, 40, 34, 58 },
        function() return c.shape or "ANY" end,
        function(v)
            c.shape = v
            B:Update()
        end), panel, 10, -352)

    B.sourceText = UI.At(UI.Text(panel, "", nil, UI.MUTED, w), panel, 10, -384)
end

--------------------------------------------------------------------------
-- Browse: details
--------------------------------------------------------------------------

-- Shows an item in the details panel (defined below; Rename uses it).
local ShowDetails

-- Builds the details panel on the right.
local function BuildDetails(B, body)
    local panel = UI.At(UI.Panel(body, DETAILS_W, BODY_H), body, DETAILS_X, 0)
    B.details = panel
    local box = CreateFrame("Frame", nil, panel)
    box:SetSize(INNER_W, PICTURE_H)
    UI.At(box, panel, 10, -10)
    AV.Checkerboard(box, INNER_W, PICTURE_H)
    B.pictureBox = box
    B.picture = box:CreateTexture(nil, "ARTWORK")
    B.picture:SetPoint("CENTER", box, "CENTER", 0, 0)

    local y = -PICTURE_H - 18
    B.nameText = UI.At(UI.Text(panel, "", "GameFontHighlight", nil, INNER_W), panel, 10, y)
    B.nameText:SetWordWrap(false)
    B.kindText = UI.At(UI.Text(panel, "", nil, UI.LABEL, INNER_W), panel, 10, y - 22)
    B.kindText:SetWordWrap(false)
    B.sizeText = UI.At(UI.Text(panel, "", nil, nil, INNER_W), panel, 10, y - 36)
    B.expansionText = UI.At(UI.Text(panel, "", nil, UI.LABEL, INNER_W), panel, 10, y - 50)
    B.categoryText = UI.At(UI.Text(panel, "", nil, UI.LABEL, INNER_W), panel, 10, y - 64)
    -- The tier ("Treasure" in gold, with the gem) and the themes.
    B.tierGem = AV.UI.TreasureGem(panel, 12)
    UI.At(B.tierGem, panel, 10, y - 78)
    B.tierText = UI.At(UI.Text(panel, "", nil, UI.GOLD, INNER_W), panel, 10, y - 78)
    B.tierY = y - 78
    for _, fs in ipairs({ B.sizeText, B.expansionText, B.categoryText, B.tierText }) do fs:SetWordWrap(false) end
    -- The themes take up to two lines.
    B.themesText = UI.At(UI.Text(panel, "", nil, UI.LABEL, INNER_W), panel, 10, y - 92)
    B.themesText:SetHeight(26)
    B.themesText:SetJustifyV("TOP")
    y = y - 42
    B.pathText = UI.At(UI.Text(panel, "", nil, UI.MUTED, INNER_W), panel, 10, y - 78)
    B.pathText:SetHeight(24)
    B.pathText:SetJustifyV("TOP")

    B.cropButton = UI.At(UI.Button(panel, INNER_W, 22, "Crop and fit"), panel, 10, y - 110)
    -- Developer mode only: rename the picture, tag it for removal or flag
    -- it as needing revision (the button then takes half the row, beside
    -- Crop and fit).
    B.renameButton = UI.At(UI.Button(panel, math.floor((INNER_W - 6) / 2), 22, "Edit (dev)..."), panel,
        10 + math.ceil((INNER_W + 6) / 2), y - 110)
    B.renameButton:SetScript("OnClick", function()
        local item = B.item
        if not item then return end
        AV.UI.DevArtPrompt:Show(item, function() ShowDetails(B, item) end)
    end)
    UI.Tooltip(B.renameButton, "Edit (dev)", "Rename this picture, tag it for removal, flag it as needing revision, or flag it for pips (a still pip set option, or a flipbook to review). The changes are written into the addon later; the Checklist's Flagged art view lists the art flags and /studio pipflags the pip flags.")
    local function LayoutCropRow()
        local dev = AV.DevMode()
        B.cropButton:SetWidth(dev and math.floor((INNER_W - 6) / 2) or INNER_W)
        B.renameButton:SetShown(dev)
    end
    LayoutCropRow()
    AV.OnDevModeChanged(LayoutCropRow)
    B.cropButton:SetScript("OnClick", function()
        if B.item then T:OpenCropAndFit(B.item) end
    end)
    UI.Tooltip(B.cropButton, "Crop and fit", "Opens this texture in Crop and fit, to cut out part of it and see it on a bar.")

    UI.Section(panel, "Save to favorites", 10, y - 148, INNER_W)
    B.saveRow = V.StackedSaveRow(panel, 10, y - 172, INNER_W, {
        onSave = function(name, category)
            local item = B.item
            if not item then return end
            AV.SaveCustomArtPreset(name, item.kind, tostring(item.value), item.kind == "TEXTURE" and item.crop or nil, category)
            NS.Print("saved \"" .. tostring(name) .. "\" to your favorites.")
            V.RefreshAllFavorites()
        end,
        onNeedName = function(text) Flash(B.flashText, "", text) end,
    })
    B.saveButton = B.saveRow.saveButton

    UI.Section(panel, "Use it", 10, y - 228, INNER_W)
    B.useFor = V.UseForBlock(panel, 10, y - 252, INNER_W, "texture",
        function() return B.item and V.TextureAsset(B.item) or nil end,
        function(label) Flash(B.flashText, "", "Applied to " .. label, { 0.4, 0.9, 0.5 }) end)
    B.flashText = UI.At(UI.Text(panel, "", nil, UI.GOLD, INNER_W), panel, 10, y - 296)
end

-- Shows item in the details panel (nil empties it).
function ShowDetails(B, item)
    B.item = item
    local has = item ~= nil
    B.cropButton:SetEnabled(has)
    B.renameButton:SetEnabled(has)
    B.saveButton:SetEnabled(has)
    B.picture:SetShown(has)
    if not has then
        B.nameText:SetText("Pick a texture")
        for _, fs in ipairs({ B.kindText, B.sizeText, B.expansionText, B.categoryText, B.tierText, B.themesText, B.pathText }) do
            fs:SetText("")
        end
        B.tierGem:Hide()
        return
    end
    local d = X.Details(item)
    local w, h = AV.ArtItemSize(item)
    B.picture:SetSize(AV.FitInside(w, h, INNER_W - 8, PICTURE_H - 8))
    AV.ShowArtItem(B.picture, item)
    AV.FitArtText(B.nameText, AV.EntryDisplayName({ name = item.name or tostring(item.value), nameLower = item.nameLower }), INNER_W)
    AV.UI.FitText(B.kindText, item.blend == "ADD" and (d.kind .. " \194\183 made for Add blend") or d.kind, INNER_W)
    AV.FitArtText(B.sizeText, d.size, INNER_W)
    AV.FitArtText(B.expansionText, d.expansion, INNER_W)
    AV.FitArtText(B.categoryText, d.category, INNER_W)
    -- A treasure's word sits after the gem; the other tiers have no gem.
    local treasure = d.tier == AV.ART_TIER_WORDS[1]
    B.tierGem:SetShown(treasure)
    B.tierText:ClearAllPoints()
    UI.At(B.tierText, B.details, treasure and 26 or 10, B.tierY)
    -- In developer mode the tier line also says "remove" (red) and
    -- "revise" (gold) for a flagged picture.
    local tierLine = d.tier or ""
    if AV.DevMode() then
        local marks = {}
        if item.devRemove then marks[#marks + 1] = "|cffff6666remove|r" end
        if item.devRevise then marks[#marks + 1] = "|cffffd24drevise|r" end
        local pip = AV.PipFlag and AV.PipFlag(item.kind, item.value, item.crop)
        if pip then marks[#marks + 1] = pip.mode == "STILL" and "|cff66ccffpip|r" or "|cff66ccffpip flipbook|r" end
        if #marks > 0 then tierLine = (tierLine ~= "" and (tierLine .. "  ") or "") .. table.concat(marks, "  ") end
    end
    AV.FitArtText(B.tierText, tierLine, INNER_W - (treasure and 16 or 0))
    B.themesText:SetText(d.themes or "")
    B.pathText:SetText(d.path or "")
    B.saveRow:SetSuggestion(AV.EntryDisplayName({ name = item.name, nameLower = item.nameLower }))
end

--------------------------------------------------------------------------
-- Browse
--------------------------------------------------------------------------

local function BuildBrowse(body)
    local saved = X.Settings().browse
    if type(saved) ~= "table" then saved = {} end
    local B = { choices = {
        kindChip = saved.kindChip or "ALL", category = saved.category,
        expansion = AV.ArtExpansionCode(saved.expansion), shape = saved.shape, query = "",
        treasures = saved.treasures and true or nil, theme = saved.theme,
    } }
    BuildFilters(B, body)
    B.grid = AV.NewTextureGrid(body, {
        width = GRID_W, height = BODY_H, columns = 4,
        onSelect = function(item) ShowDetails(B, item) end,
        onDoubleClick = function(item) T:OpenCropAndFit(item) end,
    })
    UI.At(B.grid.frame, body, GRID_X, 0)
    BuildDetails(B, body)
    B.parts = { B.filterPanel, B.grid.frame, B.details }
    -- A developer edit or switching developer mode lists again, so tags,
    -- revision flags and hidden pictures show at once.
    AV.OnDevModeChanged(function()
        if B.grid.frame:IsVisible() then B:Update(true) end
    end)

    -- Lists what the filters choose, redraws the filters and keeps the
    -- choices (but not the search) for next time.
    function B:Update(keepPage)
        local c = self.choices
        local source, counts, info = X.Browse(c)
        if c.category and not counts[c.category] then
            c.category = nil
            source, counts, info = X.Browse(c)
        end
        -- A kept theme or expansion the art list no longer has goes back
        -- to All.
        if info.art and X.DropUnknownChoices(c) then
            source, counts, info = X.Browse(c)
        end
        self.counts, self.info = counts, info
        self.grid:SetItems(source, keepPage)
        if self.grid:Count() == 0 then ShowDetails(self, nil) end
        self.categoryList:SetItems(X.CategoryRows(counts), true)
        self.kindChips:Refresh()
        self.shapeChips:Refresh()
        self.treasuresChip:SetSelected(c.treasures and true or false)
        self.themeMenu:Refresh()
        self:Layout(info)
        self.sourceText:SetText(info.sourceLine or "")
        if AV.db then
            X.Settings().browse = { kindChip = c.kindChip, category = c.category, expansion = c.expansion, shape = c.shape,
                treasures = c.treasures, theme = c.theme }
        end
    end

    -- Places the filters from the category list down: Treasures and the
    -- theme menu show only with the art list, the expansion menu only
    -- when expansions can be filtered, and what is left moves up.
    function B:Layout(info)
        local panel = self.filterPanel
        local function place(frame, y)
            frame:ClearAllPoints()
            UI.At(frame, panel, 10, y)
        end
        local art = info.art and true or false
        self.treasuresChip:SetShown(art)
        self.themeLabel:SetShown(art)
        self.themeMenu:SetShown(art)
        self.expansionLabel:SetShown(info.hasExpansions)
        self.expansionMenu:SetShown(info.hasExpansions)
        local y = art and -90 or -66
        place(self.categoryLabel, y)
        place(self.categoryList, y - 16)
        local listH = art and CATEGORY_LIST_ART_H or CATEGORY_LIST_H
        if self.categoryList:GetHeight() ~= listH then self.categoryList:SetListHeight(listH) end
        y = y - 16 - listH - 10
        if art then
            place(self.themeLabel, y)
            place(self.themeMenu, y - 16)
            y = y - 46
        end
        if info.hasExpansions then
            place(self.expansionLabel, y)
            place(self.expansionMenu, y - 16)
            self.expansionMenu:Refresh()
            y = y - 46
        end
        place(self.shapeLabel, y)
        place(self.shapeChips, y - 16)
        place(self.sourceText, y - 48)
    end

    function B:Start()
        self:Update()
        if self.grid:Count() > 0 then self.grid:SelectIndex(1) else ShowDetails(self, nil) end
    end
    return B
end

--------------------------------------------------------------------------
-- Crop and fit
-- The shared texture view's crop and fit panel (TextureView:
-- BuildCropAndFit: the picture at its true shape with the crop box, shape
-- buttons, trims in pixels, the fit choice, the live preview on the
-- target, the save row and Use) with a "Use for" bar under it that picks
-- the tool Use sends to.
--------------------------------------------------------------------------

-- Returns the target for the texture view from a "Use for" target id:
-- { name, width, height } when the tool gives a size, otherwise nil.
local function CropTarget(targetId)
    local t = targetId and V.FindTarget("texture", targetId)
    if not t then return nil end
    if tonumber(t.width) and tonumber(t.height) then
        return { name = t.shortLabel or t.label or t.id, width = t.width, height = t.height }
    end
    return nil
end

local function BuildCrop(body)
    local C = {}
    local view = AV.NewTextureView()
    C.view = view
    local frame = CreateFrame("Frame", nil, body)
    frame:SetSize(PAGE_W, BODY_H)
    UI.At(frame, body, 0, 0)
    C.frame = frame

    -- "Use for" along the bottom: the tool the texture goes to.
    local bar = UI.Panel(frame, PAGE_W, USE_BAR_H - 6)
    bar:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
    local label = UI.At(UI.Text(bar, "Use for", nil, UI.LABEL), bar, 10, -8)
    -- Starts on "Choose where...", so nothing is picked for the player.
    local function choices()
        local list = V.TargetChoices("texture")
        if #list == 0 then return { { value = "", text = "Nothing uses this" } } end
        table.insert(list, 1, { value = "", text = "Choose where..." })
        return list
    end
    C.useTarget = ""
    C.useMenu = UI.Dropdown(bar, 260, choices,
        function() return C.useTarget end,
        function(v)
            C.useTarget = v
            view:SetTarget(CropTarget(v))
            if view.useButton then view.useButton:SetEnabled(v ~= nil and v ~= "") end
        end, { menuWidth = 340 })
    C.useMenu:SetPoint("LEFT", label, "RIGHT", 10, 0)
    C.status = UI.Text(bar, "", nil, UI.LABEL)
    C.status:SetPoint("LEFT", C.useMenu, "RIGHT", 12, 0)

    -- Sends the shown texture to the chosen tool with what Crop and fit
    -- set (cfg from the view: crop, fit, turn and the picture's size).
    function C:Send(cfg)
        if not self.useTarget or self.useTarget == "" then return end
        cfg = cfg or view:GetArtConfig()
        local asset = { type = "texture" }
        for k, v in pairs(cfg) do asset[k] = v end
        local id = self.useTarget
        local target = V.FindTarget("texture", id)
        if not target then return end
        V.ConfirmUseFor(target.label or target.id, function()
            V.SendAsset(id, asset, function(name)
                Flash(self.status, "", "Applied to " .. name, { 0.4, 0.9, 0.5 })
            end)
        end)
    end

    C.panel = view:BuildCropAndFit(frame, {
        width = PAGE_W, height = BODY_H - USE_BAR_H,
        onUse = function(cfg) C:Send(cfg) end,
        canUse = function() return C.useTarget ~= nil and C.useTarget ~= "" end,
        onSaved = function() V.RefreshAllFavorites() end,
    })
    UI.At(C.panel, frame, 0, 0)
    C.saveRow = view.saveRow

    -- Shows item (a list item or a favorite) for cropping.
    function C:Load(item)
        view:LoadEntry(item)
        self.loaded = true
    end

    -- Drops the chosen target when it is gone; Use is off until one is
    -- chosen.
    function C:RefreshUseFor()
        local list = V.TargetChoices("texture")
        local found = false
        for _, ch in ipairs(list) do
            if ch.value == self.useTarget then found = true end
        end
        if not found then self.useTarget = "" end
        self.useMenu:Refresh()
        if view.useButton then view.useButton:SetEnabled(self.useTarget ~= "") end
        view:SetTarget(CropTarget(self.useTarget))
    end
    return C
end

--------------------------------------------------------------------------
-- Stop Motion
-- The shared stop motion view (AV.NewStopMotionView): the game's own stop
-- motions in a list with categories, a live preview at the true shape of
-- one frame, play controls and the save row.
--------------------------------------------------------------------------

local function BuildStopMotion(body)
    local S = {}
    local frame = CreateFrame("Frame", nil, body)
    frame:SetSize(PAGE_W, BODY_H)
    UI.At(frame, body, 0, 0)
    S.frame = frame
    S.view = AV.NewStopMotionView(frame)
    S.view.onSaved = function() V.RefreshAllFavorites() end
    return S
end

--------------------------------------------------------------------------
-- Opening a texture or favorite
--------------------------------------------------------------------------

-- Opens item in Crop and fit.
function T:OpenCropAndFit(item)
    self.cropItem = item
    self:Select(CROP)
end

-- Opens a favorite: a texture in Crop and fit with its crop, a stop
-- motion in Stop Motion.
function T:ShowFavorite(fav)
    local p = fav.preset
    if fav.type == "texture" then
        self:OpenCropAndFit({ name = p.name, kind = p.kind, value = p.value, crop = p.crop, category = p.category })
        if self.crop.saveRow then self.crop.saveRow.categoryMenu:SetValue(AV.TidyFavoriteCategory(p.category)) end
    else
        self:Select(STOPMOTION)
        self.stopMotion.view:Show(p)
    end
end

-- Redraws the Favorites list, the stars in the grid and the category
-- menus of the save rows (a save may have added a category).
function T:RefreshFavorites()
    if self.browse then
        self.browse.saveRow:RefreshCategories()
        self.browse.grid:Refresh()
    end
    if self.crop and self.crop.saveRow then self.crop.saveRow:RefreshCategories() end
    if self.stopMotion then self.stopMotion.view:Refresh() end
    if self.favorites then self.favorites:Refresh() end
end

--------------------------------------------------------------------------
-- Sub-tabs
--------------------------------------------------------------------------

function T:Select(i)
    self.strip:Select(i)
end

-- Runs when a sub-tab is chosen: starts it on first use, shows it and
-- remembers the choice.
function T:OnSubTab(i)
    UI.CloseMenu()
    self.current = i
    if AV.db then X.Settings().tab = SUB_KEYS[i] end
    for _, part in ipairs(self.browse.parts) do part:SetShown(i == BROWSE) end
    self.crop.frame:SetShown(i == CROP)
    self.stopMotion.frame:SetShown(i == STOPMOTION)
    if i ~= STOPMOTION then self.stopMotion.view:Stop() end
    self.favorites.panel:SetShown(i == FAVORITES)
    if i == BROWSE and not self.browse.started then
        self.browse.started = true
        self.browse:Start()
    elseif i == CROP then
        local item = self.cropItem or (not self.crop.loaded and self.browse.item) or nil
        if not item and not self.crop.loaded then item = AV.ArtPresets[1] end
        self.cropItem = nil
        if item then self.crop:Load(item) end
        self.crop:RefreshUseFor()
    elseif i == STOPMOTION then
        self.stopMotion.view:Start()
        if self.stopMotion.view.entry then self.stopMotion.view:Play() end
    elseif i == FAVORITES then
        self.favorites:Refresh()
    end
end

--------------------------------------------------------------------------
-- Page
--------------------------------------------------------------------------

-- Builds the tab's page.
function T.Build(page)
    T.page = page
    UI.Heading(page, "Texture Viewer", "Browse the game's textures, atlases and stop motions.")
    local body = CreateFrame("Frame", nil, page)
    body:SetSize(PAGE_W, BODY_H)
    UI.At(body, page, 0, BODY_Y)
    T.body = body

    T.browse = BuildBrowse(body)
    T.crop = BuildCrop(body)
    T.stopMotion = BuildStopMotion(body)
    T.favorites = V.FavoritesPage(body, PAGE_W, BODY_H, X.FAVORITE_TYPES,
        "The textures and stop motions you saved, from here or a tool's Browse window, grouped by the category you chose. Show opens a texture in Crop and fit with its crop.",
        function(fav) T:ShowFavorite(fav) end)

    T.strip = UI.SubTabs(page, SUB_TABS, function(i) T:OnSubTab(i) end, { 80, 100, 96, 90 })
    UI.At(T.strip, page, 0, -34)
    local start = BROWSE
    local saved = AV.db and X.Settings().tab
    for i, k in ipairs(SUB_KEYS) do
        if k == saved then start = i end
    end
    T:Select(start)
end

-- Runs every time the tab is shown: remembers the Texture Viewer as the
-- viewer used last and refreshes "Use for" and the favorites, which
-- other tools and tabs can change.
function T.OnShow()
    V.SetLastTool("textureviewer")
    T.browse.useFor:Refresh()
    T.crop:RefreshUseFor()
    T:RefreshFavorites()
end

-- Runs when the tab is left or the window closes: closes open menus and
-- stops the stop motion playing.
function T.OnHide()
    UI.CloseMenu()
    if T.stopMotion then T.stopMotion.view:Stop() end
end

NS:RegisterTab("textureviewer", { build = T.Build, onShow = T.OnShow, onHide = T.OnHide })
