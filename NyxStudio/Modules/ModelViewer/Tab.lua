-- NyxStudio/Modules/ModelViewer/Tab.lua
-- Last updated: December 4, 2026 1:51am Pacific
--
-- The Model Viewer tab: sub-tabs Models and Favorites. Models has the
-- search list on the left (the shared search block, AV.BuildCatalogueList:
-- one search box that shows Nyx's Picks when empty and searches every
-- game model by name; a pick has a star in the addon's colors and a
-- favorite model a gold star), the live preview in the middle (the shared AV.ModelView)
-- with its controls under it (Fit, Replay, Invert controls), and the details panel on the right, laid out like the
-- Texture Viewer's: the model's name and type and number, the favorite
-- name, category and Save to favorites, and "Use for", which sends the
-- model to another tool. Favorites lists the saved models by category,
-- with Show and Remove. Pop out moves the preview and its controls into a
-- separate, resizable "NyxStudio Model Viewer" window; Dock puts them
-- back.

local ADDON_NAME, NS = ...
local AV = NS.AV
local UI = NS.UI
local M = NS:Module("modelviewer")
local V = NS:Module("viewer")
local T = {}
M.Tab = T

--------------------------------------------------------------------------
-- Layout
--------------------------------------------------------------------------

local PAGE_W = NS.PAGE_WIDTH or 788
local BODY_Y = -70
local BODY_H = (NS.PAGE_HEIGHT or 588) - 70
local LIST_W = 230
local DETAILS_W = 232
local STAGE_X = LIST_W + 8
local STAGE_W = PAGE_W - STAGE_X - DETAILS_W - 8
local DETAILS_X = PAGE_W - DETAILS_W
local CONTROLS_H = 42
local DEV_ROW_H = 74
local POP_W, POP_H = 480, 560
local POP_NAME = "NyxStudioModelViewerWindow"

local SUB_TABS = { "Models", "Favorites" }
local SUB_KEYS = { "models", "favorites" }

--------------------------------------------------------------------------
-- Stage: the preview and the controls under it
--------------------------------------------------------------------------

-- Shows text over the preview in place of its hint for a few seconds, in
-- color (default gold).
local function FlashHint(st, text, color)
    st.hint.normalText = st.hintText
    st.hint.normalColor = UI.LABEL
    AV.UI.FlashText(st.hint, text, color, 6)
end

-- Adds the text layer above the preview (above its model scene): the
-- hint at the top, the notes under it and the caption at the bottom.
local function PreviewTexts(st, preview)
    local level = preview:GetFrameLevel() + 10
    local top = CreateFrame("Frame", nil, preview)
    top:SetPoint("TOPLEFT", preview, "TOPLEFT", 0, 0)
    top:SetPoint("TOPRIGHT", preview, "TOPRIGHT", 0, 0)
    top:SetHeight(110)
    top:SetFrameLevel(level)
    st.hintText = AV.ModelPreviewHint
    st.hint = UI.At(UI.Text(top, st.hintText, nil, UI.LABEL, STAGE_W - 20), top, 10, -8)
    st.notes = {}
    local bottom = CreateFrame("Frame", nil, preview)
    bottom:SetPoint("BOTTOMLEFT", preview, "BOTTOMLEFT", 0, 0)
    bottom:SetPoint("BOTTOMRIGHT", preview, "BOTTOMRIGHT", 0, 0)
    bottom:SetHeight(26)
    bottom:SetFrameLevel(level)
    local cap = bottom:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    cap:SetPoint("BOTTOMLEFT", bottom, "BOTTOMLEFT", 10, 8)
    cap:SetJustifyH("LEFT")
    cap:SetWordWrap(false)
    st.caption = cap
end

-- Builds the stage: the preview filling the top and the controls panel
-- under it (Fit, Replay and Invert controls; the developer row in
-- developer mode).
local function BuildStage(st, body)
    local view = st.view
    local frame = CreateFrame("Frame", nil, body)
    local c = UI.Panel(frame, STAGE_W, CONTROLS_H)
    c:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
    c:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
    local preview = view:BuildPreview(frame)
    preview:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    preview:SetPoint("BOTTOMRIGHT", c, "TOPRIGHT", 0, 8)
    st.frame, st.controls = frame, c
    PreviewTexts(st, preview)

    -- Fit, Replay and Invert controls. Models are picked from the list
    -- (no typed numbers).
    st.fitButton = UI.At(UI.Button(c, 70, 20, "Fit"), c, 10, -10)
    st.fitButton:SetScript("OnClick", function() view:FitView() end)
    local replay = UI.At(UI.Button(c, 70, 20, "Replay"), c, 86, -10)
    replay:SetScript("OnClick", function() view:RebuildActor() end)
    st.invertCheck = AV.UI.InvertControlsCheck(c)
    st.invertCheck:SetPoint("LEFT", replay, "RIGHT", 14, 0)

    -- Developer row (developer mode only) for a built-in model, with the
    -- rename button under the name box so it fits the column; the
    -- controls panel grows to hold it.
    view.devRow = UI.At(AV.UI.DevModelRow(c, function()
        return AV.FindBuiltInModel(view:GetCurrentKind(), view:GetCurrentID())
    end), c, 10, -38)
    view.devRow:SetSize(STAGE_W - 20, DEV_ROW_H - 4)
    view.devRow.renameButton:ClearAllPoints()
    view.devRow.renameButton:SetPoint("TOPLEFT", view.devRow.nameBox, "BOTTOMLEFT", 0, -4)
    view.devRow.onShownChanged = function(shown)
        c:SetHeight(CONTROLS_H + (shown and DEV_ROW_H or 0))
    end
end

--------------------------------------------------------------------------
-- Details panel
--------------------------------------------------------------------------

-- Builds the details panel on the right: name, type and number, a line
-- about favorites, the save row and Use for.
local function BuildDetails(st, body)
    local view = st.view
    local w = DETAILS_W - 20
    local panel = UI.At(UI.Panel(body, DETAILS_W, BODY_H), body, DETAILS_X, 0)
    st.details = panel
    UI.Section(panel, "Details", 10, -10, w)
    st.nameText = UI.At(UI.Text(panel, "", "GameFontHighlight", nil, w), panel, 10, -34)
    st.nameText:SetHeight(30)
    st.nameText:SetJustifyV("TOP")
    st.infoText = UI.At(UI.Text(panel, "", nil, UI.LABEL, w), panel, 10, -68)
    st.favText = UI.At(UI.Text(panel, "", nil, UI.MUTED, w), panel, 10, -86)

    UI.Section(panel, "Save to favorites", 10, -116, w)
    st.saveRow = V.StackedSaveRow(panel, 10, -140, w, {
        onSave = function(name, category)
            view:SaveFavorite(name, category, function()
                V.RefreshAllFavorites()
                st:UpdateDetails()
            end)
        end,
        onNeedName = function(text) FlashHint(st, text) end,
    })
    view.nameBox = st.saveRow.nameBox
    st.saveButton = st.saveRow.saveButton

    UI.Section(panel, "Use it", 10, -206, w)
    st.useFor = V.UseForBlock(panel, 10, -230, w, "model", function() return V.ModelAsset(view) end,
        function(label) FlashHint(st, "Applied to " .. label, { 0.4, 0.9, 0.5 }) end)
    st.useMenu, st.useButton = st.useFor.menu, st.useFor.button
    UI.At(UI.Text(panel, "Use for sends the model on screen to a tool, such as a resource bar's background.", nil, UI.MUTED, w), panel, 10, -280)
end

--------------------------------------------------------------------------
-- Models
--------------------------------------------------------------------------

local function BuildModels(body)
    local st = { key = "models" }
    local view = AV.NewModelView()
    st.view = view
    local panel = UI.At(UI.Panel(body, LIST_W, BODY_H), body, 0, 0)
    st.listPanel = panel
    st.block = AV.BuildCatalogueList(panel, {
        width = LIST_W - 20, height = BODY_H - 20,
        list = AV.ModelPresets, valueField = "id",
        onPick = function(entry)
            st.picked = entry
            view:ApplyCatalogueEntry(entry.kind, tonumber(entry.id) or entry.id)
        end,
    })
    UI.At(st.block.frame, panel, 10, -10)
    BuildStage(st, body)
    BuildDetails(st, body)

    -- True when the picked list entry is the model on screen.
    function st:PickShown()
        local p = self.picked
        return p and p.kind == view:GetCurrentKind() and tonumber(p.id) == view:GetCurrentID() or false
    end

    -- Redraws the caption, the details and the suggested name. The name is
    -- the picked list entry's, else the built-in model's, else the type
    -- and number.
    function st:UpdateDetails()
        local named = self:PickShown()
        local desc = view:DescribeCurrent()
        local builtIn = not named and AV.FindBuiltInModel and AV.FindBuiltInModel(view:GetCurrentKind(), view:GetCurrentID())
        local name = named and AV.EntryDisplayName(self.picked) or (builtIn and AV.EntryDisplayName(builtIn)) or desc
        AV.UI.FitText(self.caption, name ~= desc and (name .. "   " .. desc) or desc, (view.previewFrame:GetWidth() or STAGE_W) - 20)
        self.nameText:SetText(name)
        self.infoText:SetText(desc)
        local favs = AV.FindModelFavorites(view:GetCurrentKind(), view:GetCurrentID())
        if #favs == 0 then
            self.favText:SetText("Not in your favorites yet.")
        else
            self.favText:SetText(#favs == 1 and "In your favorites." or ("In your favorites, " .. #favs .. " versions."))
        end
        if named then self.saveRow:SetSuggestion(name) end
    end

    -- Every model shown is remembered, with its list name when it has one,
    -- so the tab opens on it next time.
    view.onChange = function()
        st:UpdateDetails()
        M.RememberModel(view:GetCurrentKind(), view:GetCurrentID(), st:PickShown() and st.picked.name or nil)
    end
    AV.OnDevModeChanged(function() st:UpdateDetails() end)

    -- First show: the model viewed last, or M.FIRST_MODEL the very first
    -- time (and when the last one is of a kind that cannot be shown).
    function st:Start()
        local last = M.LastModel()
        if last then
            if last.name then self.picked = { name = last.name, kind = last.kind, id = last.id } end
            if view:ApplyCatalogueEntry(last.kind, last.id) then return end
        end
        self.picked = M.FirstModelEntry()
        if self.picked then self.block:SetSelected(self.picked) end
        view:ApplyCatalogueEntry("FILEID", M.FIRST_MODEL)
    end

    -- Fits the parts that follow the preview's width.
    function st:Layout()
        local w = (view.previewFrame:GetWidth() or STAGE_W) - 20
        self.hint:SetWidth(w)
        for _, note in ipairs(self.notes) do note:SetWidth(w) end
        self:UpdateDetails()
    end
    return st
end

--------------------------------------------------------------------------
-- Favorites
--------------------------------------------------------------------------

-- Redraws the Favorites list, when it is built, and the category menu of
-- the save row (a save may have added a category).
function T:RefreshFavorites()
    if self.models then
        self.models.saveRow:RefreshCategories()
        self.models:UpdateDetails()
    end
    if self.favorites then self.favorites:Refresh() end
end

-- Opens a favorite model in Models, with the view it was saved with.
-- The save row's category menu shows the favorite's category.
function T:ShowFavorite(fav)
    self:Select(1)
    local st = self.models
    local p = fav.preset
    st.picked = { name = p.name, kind = p.kind, id = p.id }
    st.block:SetSelected(nil)
    st.saveRow.categoryMenu:SetValue(AV.TidyFavoriteCategory(p.category))
    if not AV.IsModelKindShown(p.kind) then
        NS.Print("\"" .. tostring(p.name) .. "\" can't be shown. Models can be Spell Visuals or effects from the model list.")
    end
    st.view:ApplyCatalogueEntry(p.kind, p.id, p.view)
    st:UpdateDetails()
end

--------------------------------------------------------------------------
-- Pop out and dock
--------------------------------------------------------------------------

-- Saves where the pop-out window is.
local function SavePopoutPosition(win)
    local ok, point, _, relPoint, x, y = pcall(win.GetPoint, win, 1)
    if ok and type(point) == "string" and AV.db then
        M.Settings().popout = { point = point, relPoint = relPoint or point, x = x or 0, y = y or 0 }
    end
end

-- Returns the pop-out window, building it on first use.
function T:GetPopout()
    if self.popout then return self.popout end
    local win = AV.UI.FlatWindow(POP_NAME, POP_W, POP_H, "NyxStudio Model Viewer", {
        rightInset = 150, resizable = true, minW = POP_W, minH = POP_H,
        onClose = function() T:Dock() end,
        onResized = function(w, h)
            if AV.db then AV.db.windowSize[POP_NAME] = { width = w, height = h } end
            T.models:Layout()
        end,
    })
    local dock = UI.Button(win, 70, 20, "Dock")
    dock:SetPoint("RIGHT", win.closeButton, "LEFT", -6, 0)
    dock:SetFrameLevel(win.titleBar:GetFrameLevel() + 1)
    dock:SetScript("OnClick", function() T:Dock() end)
    win.dockButton = dock
    win.titleBar:HookScript("OnDragStop", function() SavePopoutPosition(win) end)
    -- Escape hides the window without Dock; the stage still goes back.
    win:HookScript("OnHide", function() if T.popped then T:Dock() end end)
    win:SetScript("OnSizeChanged", function() T.models:Layout() end)

    local size = AV.db and AV.db.windowSize[POP_NAME]
    if size and size.width and size.height then
        win:SetSize(math.max(POP_W, size.width), math.max(POP_H, size.height))
    end
    local pos = AV.db and M.Settings().popout
    if type(pos) == "table" and type(pos.point) == "string" then
        win:ClearAllPoints()
        win:SetPoint(pos.point, UIParent, pos.relPoint or pos.point, pos.x or 0, pos.y or 0)
    end
    self.popout = win
    return win
end

-- Places the stage in the tab or in the pop-out window.
function T:PlaceStage()
    local f = self.models.frame
    f:ClearAllPoints()
    if self.popped then
        local win = self.popout
        f:SetParent(win)
        f:SetFrameLevel(win:GetFrameLevel() + 2)
        f:SetPoint("TOPLEFT", win, "TOPLEFT", 12, -40)
        f:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -12, 10)
    else
        f:SetParent(self.body)
        f:SetFrameLevel(self.body:GetFrameLevel() + 2)
        f:SetPoint("TOPLEFT", self.body, "TOPLEFT", STAGE_X, 0)
        f:SetSize(STAGE_W, BODY_H)
    end
end

-- Moves the preview and its controls into the pop-out window.
function T:PopOut()
    if self.popped then return end
    local win = self:GetPopout()
    self.popped = true
    self:PlaceStage()
    self.popButton:SetText("Dock")
    win:Show()
    self:UpdateVisibility()
    self.models:Layout()
end

-- Puts the preview and its controls back into the tab and closes the
-- pop-out window.
function T:Dock()
    if not self.popped then
        if self.popout then self.popout:Hide() end
        return
    end
    self.popped = false
    self:PlaceStage()
    if self.popout then self.popout:Hide() end
    self.popButton:SetText("Pop out")
    self:UpdateVisibility()
    self.models:Layout()
end

--------------------------------------------------------------------------
-- Sub-tabs
--------------------------------------------------------------------------

-- Shows the parts of the chosen sub-tab. While popped out, the pop-out
-- window keeps the preview, and the tab shows a note with a Dock button
-- where the preview was.
function T:UpdateVisibility()
    local isModels = (self.current or 1) == 1
    local st = self.models
    st.listPanel:SetShown(isModels)
    st.details:SetShown(isModels)
    st.frame:SetShown(self.popped or isModels)
    self.dockedNote:SetShown(self.popped and isModels)
    self.favorites.panel:SetShown(not isModels)
end

-- Selects sub-tab i (1 Models, 2 Favorites).
function T:Select(i)
    self.strip:Select(i)
end

-- Runs when a sub-tab is chosen: starts the model on first use, shows
-- the sub-tab and remembers it.
function T:OnSubTab(i)
    UI.CloseMenu()
    self.current = i
    if AV.db then M.Settings().tab = SUB_KEYS[i] end
    local st = self.models
    if i == 1 and not st.started then
        st.started = true
        st:Start()
    end
    if i == 2 then self.favorites:Refresh() end
    self:UpdateVisibility()
    if i == 1 then
        st.useFor:Refresh()
        st:Layout()
    end
end

--------------------------------------------------------------------------
-- Page
--------------------------------------------------------------------------

-- Builds the tab's page.
function T.Build(page)
    T.page = page
    UI.Heading(page, "Model Viewer", "Browse the game's 3D effects and save your favorites.")
    local pop = UI.Button(page, 110, 22, "Pop out")
    pop:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, -2)
    pop:SetScript("OnClick", function()
        if T.popped then T:Dock() else T:PopOut() end
    end)
    T.popButton = pop

    local body = CreateFrame("Frame", nil, page)
    body:SetSize(PAGE_W, BODY_H)
    UI.At(body, page, 0, BODY_Y)
    T.body = body

    T.models = BuildModels(body)
    T:PlaceStage()
    T.favorites = V.FavoritesPage(body, PAGE_W, BODY_H, M.FAVORITE_TYPES,
        "The models you saved, from here or a tool's Browse window, grouped by the category you chose. Show opens one with the view you saved.",
        function(fav) T:ShowFavorite(fav) end)

    -- Shown where the preview was while it is popped out.
    local note = UI.At(UI.Panel(body, STAGE_W, BODY_H), body, STAGE_X, 0)
    UI.At(UI.Text(note, "The preview is open in its own window, the NyxStudio Model Viewer. Pick from the list here to show it there.", nil, UI.LABEL, STAGE_W - 40), note, 20, -24)
    local dock = UI.At(UI.Button(note, 110, 22, "Dock"), note, 20, -84)
    dock:SetScript("OnClick", function() T:Dock() end)
    note:Hide()
    T.dockedNote = note

    T.strip = UI.SubTabs(page, SUB_TABS, function(i) T:OnSubTab(i) end, { 80, 90 })
    UI.At(T.strip, page, 0, -34)
    local start = 1
    local saved = AV.db and M.Settings().tab
    for i, k in ipairs(SUB_KEYS) do
        if k == saved then start = i end
    end
    T:Select(start)
end

-- Runs every time the tab is shown: remembers the Model Viewer as the
-- viewer used last and refreshes "Use for", the list switch and the
-- favorites, which other tools and tabs can change.
function T.OnShow()
    V.SetLastTool("modelviewer")
    local st = T.models
    if st then
        st.useFor:Refresh()
        st.invertCheck:Refresh()
        st.block:UpdateFullIndexLabel()
    end
    T:RefreshFavorites()
end

-- Runs when the tab is left or the window closes: closes open menus. A
-- popped-out Model Viewer stays open.
function T.OnHide()
    UI.CloseMenu()
end

NS:RegisterTab("modelviewer", { build = T.Build, onShow = T.OnShow, onHide = T.OnHide })
