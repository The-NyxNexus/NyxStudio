-- NyxStudio/Shared/Catalogue.lua
-- Last updated: December 24, 2026 2:47am Pacific
--
-- Searchable, filterable picking over a preset list (AV.ModelPresets,
-- AV.ArtPresets or AV.StopMotionPresets). Textures and stop motions have
-- an optional switch between the built-in list and the whole game
-- ("Built-in list" / "All spell textures"), a search box and a category
-- menu. A model list is one search box: empty, it shows Nyx's Picks (the
-- built-in models); typed in, it searches every model in the game by
-- name, picks first. In the result list one of Nyx's Picks has a star in
-- the addon's colors and a favorite model a gold star, and a list from
-- the NyxStudio_Index addon has a line naming where it comes from.
-- AV.BuildCatalogueList builds that block into any frame; the Viewer tab
-- uses it for its left column. This file also provides the Catalogue
-- pop-up window, which, when opened without a caller, previews a clicked
-- entry in the model or texture browser, and AV.BuildCataloguePanel, the
-- slide-out side panel docked to the model and texture browsers.

local ADDON_NAME, NS = ...
NS.AV = NS.AV or {}
local AV = NS.AV
local UI = NS.UI

local Catalogue = {}
AV.Catalogue = Catalogue

-- The Category dropdown entry that means "do not filter by category".
local ALL_CATEGORIES = "All Categories"

--------------------------------------------------------------------------
-- Filtering
-- Plain functions rather than methods, so the matching logic can be
-- called without building any window. They work on either preset list,
-- since both use entries shaped { name, category, kind, ... }.
--------------------------------------------------------------------------

-- Returns the sorted list of distinct categories in `list`, with
-- "All Categories" first (the menu shows it as "All categories").
function AV.GetPresetCategories(list)
    local seen, cats = {}, {}
    for _, entry in ipairs(list or {}) do
        if entry.category and not seen[entry.category] then
            seen[entry.category] = true
            table.insert(cats, entry.category)
        end
    end
    table.sort(cats)
    table.insert(cats, 1, ALL_CATEGORIES)
    return cats
end

-- Returns true when `query` is empty, or is a case-insensitive substring
-- of the entry's name or category.
local function MatchesQuery(entry, query)
    if not query or query == "" then return true end
    local q = query:lower()
    -- Full-index entries carry a pre-lowered nameLower field (set in
    -- FullIndex.lua), so a search over the whole index does not lower
    -- every name again on each keystroke. Curated presets have no such
    -- field, so their name is lowered here.
    local nameLower = entry.nameLower or (entry.name and entry.name:lower())
    if nameLower and nameLower:find(q, 1, true) then return true end
    if entry.category and entry.category:lower():find(q, 1, true) then return true end
    return false
end

-- Returns the entries of `list` that match `query` and `category`, plus
-- the total number of matches. opts (optional):
--   maxResults      stop storing entries after this many (the returned
--                   count still covers every match)
--   minQueryLength  return nothing while the query is shorter than this
--                   and no category is chosen
-- A list with its own Search method (the game model list, which has no
-- categories) searches itself, and returns true as a third value when it
-- stopped early with more matches left.
function AV.FilterPresets(list, query, category, opts)
    opts = opts or {}
    query = query or ""
    local anyCategory = category == nil or category == ALL_CATEGORIES
    if opts.minQueryLength and #query < opts.minQueryLength and (anyCategory or query ~= "") then
        return {}, 0
    end
    if type(list) == "table" and type(list.Search) == "function" then
        return list:Search(query, opts)
    end
    -- (A plain list counts every match, so it never returns a third
    -- "more" value.)
    local results, matchCount = {}, 0
    for _, entry in ipairs(list or {}) do
        local categoryOk = (category == nil or category == ALL_CATEGORIES or entry.category == category)
        if categoryOk and MatchesQuery(entry, query) then
            matchCount = matchCount + 1
            -- Scanning continues past maxResults so matchCount stays the
            -- true total; only the stored entries are capped.
            if not opts.maxResults or #results < opts.maxResults then
                table.insert(results, entry)
            end
        end
    end
    return results, matchCount
end


--------------------------------------------------------------------------
-- Full-game index
-- The index (FullIndex.lua) holds every model and spell texture file of
-- the game. For models the catalogue searches every model but creatures,
-- characters and armor shaped to a character (AV.GetFullGameModelList).
-- The entry counts are written out here so the count line can show them
-- without loading the index; they need updating whenever the index data
-- is regenerated.
--------------------------------------------------------------------------

-- Fewest typed characters before the full-game index is searched, unless
-- a category is chosen. The index holds tens of thousands of entries, so
-- a shorter query would match most of them. Curated lists are not held to
-- this limit.
local FULL_INDEX_MIN_QUERY_LENGTH = 3
-- Most rows kept for one full-index search. The count line still reports
-- the total number of matches.
local FULL_INDEX_MAX_RESULTS = 300
-- Seconds after the last keystroke before a big list is searched, and the
-- size from which a list counts as big.
local SEARCH_DELAY = 0.25
local BIG_LIST = 2000

AV.FULL_INDEX_COUNTS = { id = 72999, value = 12299 }

-- Returns the FullIndex.lua accessor that matches valueField: "id" means
-- the game model list, anything else the spell texture list.
local function GetFullIndexFn(valueField)
    if valueField == "id" then return AV.GetFullGameModelList end
    return AV.GetFullSpellTextureList
end

-- Returns n written with thousands separators, such as "134,251".
local function Commas(n)
    local s = tostring(math.floor(n or 0))
    local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    return (out:gsub("^,", ""))
end
AV.FormatCount = Commas

-- Returns the label of the whole-game half of the switch, and the word
-- the count line uses for its entries. Only texture lists have the
-- switch.
local function FullIndexLabel()
    return "All spell textures", "textures"
end

-- Returns the number of entries in a list: its count field (the game
-- model list), otherwise its length.
local function ListCount(list)
    if type(list) ~= "table" then return 0 end
    return list.count or #list
end

-- Returns true when a and b are the same list entry, also when a search
-- made a new entry for the same model or texture.
local function SameEntry(a, b)
    if a == nil or b == nil then return false end
    if a == b then return true end
    if a.kind ~= b.kind then return false end
    if a.id ~= nil then return a.id == b.id end
    return a.value ~= nil and a.value == b.value
end

--------------------------------------------------------------------------
-- Model search
-- One search over Nyx's Picks and every model in the game.
--------------------------------------------------------------------------

-- The name of the built-in model list, as the lists show it.
AV.PICKS_NAME = "Nyx's Picks"

-- Returns Nyx's Picks: the entries of list (AV.ModelPresets by default)
-- that are not a favorite's own entry, by name. A favorite shows
-- as a gold star on its model's row instead.
function AV.PickModels(list)
    local out = {}
    for _, entry in ipairs(list or AV.ModelPresets or {}) do
        if not entry.favorite then out[#out + 1] = entry end
    end
    -- By the name shown, so like sits with like.
    table.sort(out, function(a, b)
        local x, y = AV.EntryDisplayName(a):lower(), AV.EntryDisplayName(b):lower()
        if x ~= y then return x < y end
        return (tonumber(a.id) or 0) < (tonumber(b.id) or 0)
    end)
    return out
end

-- Searches models by name. An empty query returns Nyx's Picks. Any other
-- query returns the picks whose name holds it, then, from 3 letters on
-- and while the game list can be read, every other game model whose
-- path holds it (at most FULL_INDEX_MAX_RESULTS). Returns the entries,
-- the number found, true when the game list has more matches than were
-- kept, the number of picks among the entries, and what was searched:
-- "picks" (the query is empty or shorter than 3 letters) or "all".
function AV.SearchModels(list, query)
    query = (query or ""):lower()
    local results = {}
    local seen = {}
    for _, entry in ipairs(AV.PickModels(list)) do
        local plain = AV.PlainModelName(entry.name)
        if query == "" or (entry.name and entry.name:lower():find(query, 1, true)) or (plain and plain:lower():find(query, 1, true)) then
            results[#results + 1] = entry
            if entry.kind == "FILEID" then seen[tonumber(entry.id) or false] = true end
        end
    end
    local picks = #results
    if #query < FULL_INDEX_MIN_QUERY_LENGTH or not AV.FullIndexAvailable() then
        return results, picks, false, picks, "picks"
    end
    local found, _, more = AV.GetFullGameModelList():Search(query, { maxResults = FULL_INDEX_MAX_RESULTS })
    for _, entry in ipairs(found or {}) do
        if not seen[entry.id] then results[#results + 1] = entry end
    end
    return results, #results, more and true or false, picks, "all"
end

--------------------------------------------------------------------------
-- Search block
-- AV.BuildCatalogueList builds the optional built-in / whole game switch,
-- the search box, category menu, result count, scrolling rows and source
-- line into a frame. The
-- Catalogue window, the browsers' side panel and the Viewer tab all use
-- it.
--------------------------------------------------------------------------

-- Each row has two lines: the name, and a detail under it in small gray
-- text (a texture's or stop motion's category; for a model, its type and
-- number). A model row has its stars at the right end of the name line.
local ROW_HEIGHT, ROW_STEP = 38, 40

-- Returns the gray detail line of a list row. isModel is true for a
-- model list.
local function EntryDetail(entry, isModel)
    if not isModel then return tostring(entry.category or "") end
    if entry.favorite then return "Saved in " .. tostring(entry.category or AV.FAVORITES_CATEGORY) end
    -- A model with a plain name shows its file name here.
    if AV.PlainModelName(entry.name) then return entry.name end
    return (AV.ModelAssetKindLabels[entry.kind] or tostring(entry.kind)) .. " " .. tostring(entry.id)
end

-- Returns the name to show for a list entry. A whole-game entry's name is
-- a file path such as "spells/lightning_bolt_impact.m2"; it shows as the
-- file name without its folder and ending ("lightning_bolt_impact"), the
-- same name the built-in list gives a model.
-- In developer mode a built-in model or a picture tagged for removal
-- reads "<name> (remove)", and a picture flagged as needing revision
-- "<name> (revise)" (AV.PresetLabel).
function AV.EntryDisplayName(entry)
    local name = tostring(entry and entry.name or "")
    if entry and entry.nameLower and name:find("/", 1, true) then
        local file = name:match("([^/]+)$") or name
        file = file:gsub("%.%w+$", "")
        if AV.PresetLabel then
            return AV.PresetLabel({ name = file, devRemove = entry.devRemove, devRevise = entry.devRevise })
        end
        return file
    end
    if AV.PresetLabel then return AV.PresetLabel(entry) end
    return name
end

-- Builds the switch between the built-in list and the whole game: two
-- joined buttons, w wide in all, the second one wider for its longer
-- name. get() returns true while the whole game is chosen; set(on) runs
-- on a click. Returns the row, with buttons[1] ("Built-in list"),
-- buttons[2] (wholeLabel) and Refresh().
local function ListSwitch(parent, w, wholeLabel, get, set)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(w, 20)
    local firstW = math.floor(w * 0.42)
    local widths = { firstW, w - firstW + 1 }
    local values = { false, true }
    row.buttons = {}
    for i, text in ipairs({ "Built-in list", wholeLabel }) do
        local b = UI.Button(row, widths[i], 20, text)
        b:SetPoint("TOPLEFT", row, "TOPLEFT", i == 1 and 0 or (firstW - 1), 0)
        b:SetScript("OnClick", function()
            set(values[i])
            row:Refresh()
        end)
        row.buttons[i] = b
    end
    function row:Refresh()
        local on = get() and true or false
        for i, b in ipairs(self.buttons) do
            local chosen = values[i] == on
            b:SetSelected(chosen)
            -- The chosen button sits above its neighbour so its whole
            -- border shows.
            b:SetFrameLevel(self:GetFrameLevel() + (chosen and 2 or 1))
        end
    end
    row:Refresh()
    return row
end

-- Builds the search block. opts:
--   width, height  size of the block
--   list           the curated list to show (default AV.ModelPresets)
--   valueField     "id" (models) or "value" (textures, stop motions)
--   fullIndex      true adds the switch at the top between the built-in
--                  list and the whole game ("All spell textures"). A
--                  model list never shows it (see Model search above).
--   fullIndexDefault  true starts on the whole game (when the index can
--                  be loaded), here and after SetList; a model list
--                  ignores it
--   onPick         function(entry) run when a row is clicked
--   onRefresh      function() run after the results change
-- Returns a table with frame, fullIndexSwitch (when offered; its buttons
-- are fullIndexSwitch.buttons[1] "Built-in list" and [2] the whole
-- game), searchBox, categoryDropdown (hidden for a model list),
-- resultCountText, sourceText, rows (the rows in view), lastResults,
-- list, curatedList, valueField, usingFullIndex and the methods
-- RefreshResults(), GetFilteredResults(), SetList(list, valueField,
-- listOpts), SetUsingFullIndex(on), UpdateFullIndexLabel(),
-- SetSelected(entry) and IsModelList().
function AV.BuildCatalogueList(parent, opts)
    opts = opts or {}
    local w, h = opts.width or 240, opts.height or 400
    local C = {
        curatedList = opts.list or AV.ModelPresets,
        valueField = opts.valueField or "id",
        usingFullIndex = false,
        fullIndexDefault = opts.fullIndexDefault and true or false,
        onPick = opts.onPick,
        onRefresh = opts.onRefresh,
    }
    C.list = C.curatedList
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetSize(w, h)
    C.frame = frame

    -- The switch between the built-in list and the whole game, at the top
    -- so the whole game is never missed.
    local y = 0
    if opts.fullIndex then
        local switch = ListSwitch(frame, w, FullIndexLabel(C.valueField),
            function() return C.usingFullIndex end, function(on) C:SetUsingFullIndex(on) end)
        UI.At(switch, frame, 0, y)
        C.fullIndexSwitch = switch
        -- Shown in the switch's place for a list that already holds the
        -- whole game.
        C.wholeGameNote = UI.At(UI.Text(frame, "Every atlas in the game", nil, UI.LABEL, w), frame, 0, y - 4)
        C.wholeGameNote:Hide()
        y = y - 28
    end

    local search = UI.At(UI.Edit(frame, w, nil, nil), frame, 0, y)
    AV.UI.Placeholder(search, "Search")
    search:HookScript("OnTextChanged", function() C:QueueRefresh() end)
    C.searchBox = search

    local menu = AV.UI.ChoiceMenu(frame, w, { ALL_CATEGORIES }, function(v)
        return v == ALL_CATEGORIES and "All categories" or v
    end)
    UI.At(menu.frame, frame, 0, y - 26)
    menu.onChange = function() C:RefreshResults() end
    C.categoryDropdown = menu

    -- The count line and the rows sit under the category menu, or under
    -- the search box for a model list (see C:Layout).
    local topY = y
    C.resultCountText = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    C.resultCountText:SetWidth(w)
    C.resultCountText:SetJustifyH("LEFT")
    C.resultCountText:SetTextColor(unpack(UI.MUTED))
    C.resultCountText:SetWordWrap(false)

    -- Where a list from the NyxStudio_Index addon comes from, under the
    -- rows, on up to two lines.
    local SOURCE_H = 28
    local source = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    source:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
    source:SetWidth(w)
    source:SetJustifyH("LEFT")
    source:SetJustifyV("BOTTOM")
    source:SetWordWrap(true)
    source:SetTextColor(unpack(UI.MUTED))
    C.sourceText = source

    local list = AV.UI.ScrollList(frame, w, h + topY - 72 - SOURCE_H, {
        rowHeight = ROW_HEIGHT, rowStep = ROW_STEP,
        createRow = function(listFrame, rowW)
            local row = UI.ListRow(listFrame, rowW, ROW_HEIGHT)
            row.rowWidth = rowW
            local detail = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            detail:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 8, 4)
            detail:SetJustifyH("LEFT")
            detail:SetWordWrap(false)
            detail:SetTextColor(unpack(UI.MUTED))
            row.detail = detail
            row.star = AV.UI.FavoriteStar(row, 12)
            row.pickStar = AV.UI.PickStar(row, 12)
            row.nameColor = { row.name:GetTextColor() }
            row:HookScript("OnEnter", function(self)
                if self.fullName and GameTooltip then
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    GameTooltip:SetText(self.fullName)
                    GameTooltip:Show()
                end
            end)
            row:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
            return row
        end,
        fillRow = function(row, entry)
            -- The name on top, the detail under it; the full name and
            -- detail show in a tooltip when either is shortened. At the
            -- right end of the name line, one of Nyx's Picks has a star
            -- in the addon's colors and a favorite model a gold star.
            local name = AV.EntryDisplayName(entry)
            local isModel = C:IsModelList()
            local starred = isModel and AV.IsFavoriteModel(entry.kind, entry.id) or false
            local pick = isModel and AV.IsPickModel(entry.kind, entry.id) or false
            row.star:SetShown(starred)
            row.pickStar:SetShown(pick)
            row.star:ClearAllPoints()
            row.star:SetPoint("TOPRIGHT", row, "TOPRIGHT", -6, -5)
            row.pickStar:ClearAllPoints()
            row.pickStar:SetPoint("TOPRIGHT", row, "TOPRIGHT", starred and -22 or -6, -5)
            local starsW = (starred and 16 or 0) + (pick and 16 or 0)
            local nameX = 8
            row:SetData(name, "")
            row:SetSelected(SameEntry(entry, C.selected))
            row.name:ClearAllPoints()
            row.name:SetPoint("TOPLEFT", row, "TOPLEFT", nameX, -5)
            local cut = AV.UI.FitText(row.name, name, row.rowWidth - nameX - 8 - starsW)
            -- A built-in model tagged for removal shows in red while
            -- developer mode is on.
            if entry.devRemove and AV.DevMode and AV.DevMode() then
                row.name:SetTextColor(unpack(UI.RED))
            else
                row.name:SetTextColor(unpack(row.nameColor))
            end
            local detail = EntryDetail(entry, isModel)
            local detailCut = AV.UI.FitText(row.detail, detail, row.rowWidth - 16)
            if cut or detailCut or name ~= entry.name then
                row.fullName = tostring(entry.name) .. "\n" .. detail
            else
                row.fullName = nil
            end
            row:SetScript("OnClick", function()
                C.selected = entry
                C.listFrame:Refresh()
                if C.onPick then C.onPick(entry) end
            end)
        end,
    })
    C.listFrame = list
    C.rows = list.rows

    -- Returns true while the block shows a model list.
    function C:IsModelList()
        return self.valueField == "id"
    end

    -- Places the search box, the count line and the rows. A model list
    -- has no switch and no category menu, so its search box is at the top
    -- and the count line right under it.
    function C:Layout()
        local model = self:IsModelList()
        self.categoryDropdown.frame:SetShown(not model)
        local top = model and 0 or topY
        search:ClearAllPoints()
        search:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, top)
        if search.placeholder then search.placeholder:SetText(model and "Search every model by name" or "Search") end
        local y = top - (model and 26 or 54)
        self.resultCountText:ClearAllPoints()
        self.resultCountText:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, y)
        y = y - 18
        list:ClearAllPoints()
        list:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, y)
        list:SetListHeight(h + y - SOURCE_H)
    end

    -- Returns the entries that match the search text and category, and the
    -- total number of matches. The whole-game list needs 3 letters (or a
    -- chosen category) and keeps at most 300 entries.
    -- Redraws the results after a change of search text. A big list (the
    -- whole game, or the atlases) is searched SEARCH_DELAY seconds after
    -- the last keystroke, so only the finished text is searched; a small
    -- list at once.
    function C:QueueRefresh()
        local wholeGame = self.usingFullIndex
            or (self:IsModelList() and #(self.searchBox:GetText() or "") >= FULL_INDEX_MIN_QUERY_LENGTH)
        if not (wholeGame or ListCount(self.list) > BIG_LIST) or not (C_Timer and C_Timer.After) then
            self:RefreshResults()
            return
        end
        self.refreshSerial = (self.refreshSerial or 0) + 1
        local serial = self.refreshSerial
        C_Timer.After(SEARCH_DELAY, function()
            if self.refreshSerial == serial then self:RefreshResults() end
        end)
    end

    function C:GetFilteredResults()
        local query = self.searchBox:GetText() or ""
        if self:IsModelList() then return AV.SearchModels(self.curatedList, query) end
        local category = not self:IsModelList() and self.categoryDropdown:GetValue() or nil
        local fopts
        if self.usingFullIndex then
            fopts = { maxResults = FULL_INDEX_MAX_RESULTS, minQueryLength = FULL_INDEX_MIN_QUERY_LENGTH }
        end
        return AV.FilterPresets(self.list or {}, query, category, fopts)
    end

    -- Redraws the count line, the rows and the source line from the
    -- current search.
    function C:RefreshResults()
        -- A search waiting for the end of typing is no longer needed.
        self.refreshSerial = (self.refreshSerial or 0) + 1
        local results, matchCount, more, picks, searched = self:GetFilteredResults()
        matchCount = matchCount or #results
        self.lastResults = results
        local query = self.searchBox:GetText() or ""
        local category = not self:IsModelList() and self.categoryDropdown:GetValue() or nil
        local anyCategory = category == nil or category == ALL_CATEGORIES
        if self:IsModelList() then
            self:SetModelCountLine(query, #results, more, picks or 0, searched)
        elseif self.waitingForCombat then
            AV.UI.FitText(self.resultCountText, "The game list opens after combat", w)
        elseif self.usingFullIndex and #query < FULL_INDEX_MIN_QUERY_LENGTH and (anyCategory or query ~= "") then
            -- The number searched shows when the line has room for it.
            local _, noun = FullIndexLabel(self.valueField)
            local prompt = self:IsModelList() and "Type 3 letters" or "Type 3 letters or pick a category"
            if AV.UI.FitText(self.resultCountText, prompt .. " to search " .. Commas(ListCount(self.list)) .. " " .. noun, w) then
                AV.UI.FitText(self.resultCountText, prompt, w)
            end
        elseif more and #results == 0 then
            AV.UI.FitText(self.resultCountText, "Too many to read; type more letters", w)
        elseif more then
            AV.UI.FitText(self.resultCountText, "Over " .. Commas(#results) .. " found, showing the first " .. #results, w)
        elseif matchCount > #results then
            AV.UI.FitText(self.resultCountText, Commas(matchCount) .. " found, showing the first " .. #results, w)
        else
            AV.UI.FitText(self.resultCountText, Commas(matchCount) .. " found", w)
        end
        local sourceKind = type(self.list) == "table" and self.list.sourceKind
        if self:IsModelList() then sourceKind = searched == "all" and "models" or nil end
        self.sourceText:SetText(sourceKind and AV.IndexSourceLine and AV.IndexSourceLine(sourceKind) or "")
        -- The rows stay scrolled where they are while the search is the
        -- same (an entry added, removed or starred); a new search starts
        -- at the top.
        local sameSearch = self.shownQuery == query and self.shownCategory == category and self.shownList == self.list
        self.shownQuery, self.shownCategory, self.shownList = query, category, self.list
        self.listFrame:SetItems(results, sameSearch)
        if self.onRefresh then self.onRefresh() end
    end

    -- Writes a model list's count line: the first of the texts given
    -- that fits, or the last one shortened.
    local function FirstFit(line, ...)
        local n = select("#", ...)
        for i = 1, n do
            local text = select(i, ...)
            line:SetText(text)
            if i < n and (line:GetStringWidth() or 0) <= w * 0.9 then return end
        end
        AV.UI.FitText(line, (select(n, ...)), w)
    end

    -- Writes a model list's count line. With an empty box it names Nyx's
    -- Picks; with fewer than 3 letters, or while the game list cannot be
    -- read, it says the search covers the picks only and why. A search
    -- held back by combat runs again when combat ends.
    function C:SetModelCountLine(query, shown, more, picks, searched)
        local line = self.resultCountText
        local name = AV.PICKS_NAME
        self.waitingForCombat = false
        if query == "" then
            local title = "|cffffd100" .. name .. " (" .. Commas(shown) .. ")|r"
            FirstFit(line, title .. "  hand-picked effects", title)
            return
        end
        if searched == "all" then
            local text
            if more and shown == 0 then
                text = "Too many to read; type more letters"
            elseif more then
                text = "Over " .. Commas(shown) .. " found, showing the first " .. shown
            else
                text = Commas(shown) .. " found"
            end
            if picks > 0 and shown > picks then
                FirstFit(line, text .. ", " .. name .. " first", text)
            else
                FirstFit(line, text)
            end
            return
        end
        local found = Commas(shown) .. " of " .. name
        if #query < FULL_INDEX_MIN_QUERY_LENGTH then
            FirstFit(line, found .. ". Type 3 letters to search every model", "Type 3 letters to search every model", "Type 3 letters")
        elseif InCombatLockdown and InCombatLockdown() and AV.FullIndexInstalled() then
            FirstFit(line, found .. ". The game list opens after combat", "The game list opens after combat")
            self.waitingForCombat = true
            if AV.AfterCombat and not self.combatQueued then
                self.combatQueued = true
                AV.AfterCombat(function()
                    self.combatQueued = false
                    if self.waitingForCombat and self:IsModelList() then self:RefreshResults() end
                end)
            end
        else
            FirstFit(line, found .. ". The game model list is not installed", found .. ", game list not installed", "Game model list not installed", "Game list not installed", found)
        end
    end

    -- Marks entry as the chosen row (or none) and redraws the rows.
    function C:SetSelected(entry)
        self.selected = entry
        self.listFrame:Refresh()
    end

    -- Sets the switch from the index state: the whole-game half reads
    -- "Whole game not installed" and is off while the index is missing.
    function C:UpdateFullIndexLabel()
        local switch = self.fullIndexSwitch
        if not switch then return end
        local whole = switch.buttons[2]
        if AV.FullIndexInstalled() then
            whole:Enable()
            whole:SetText(FullIndexLabel(self.valueField))
        else
            whole:Disable()
            whole:SetText("Not installed")
        end
        switch:Refresh()
    end

    -- Switches between the curated list and the whole-game list, then
    -- clears the category and the search. The whole-game list stays off
    -- when the index cannot be loaded.
    function C:SetUsingFullIndex(on)
        self.waitingForCombat = false
        -- A model list searches the picks and the whole game together.
        if self:IsModelList() then on = false end
        if on and not AV.FullIndexAvailable() then
            -- In combat the index is not loaded; the switch is made once
            -- combat ends.
            if InCombatLockdown and InCombatLockdown() and AV.FullIndexInstalled() and AV.AfterCombat then
                self.waitingForCombat = true
                AV.AfterCombat(function()
                    if self.waitingForCombat then self:SetUsingFullIndex(true) end
                end)
            end
            on = false
        end
        self.usingFullIndex = on and true or false
        self.fullIndexFn = GetFullIndexFn(self.valueField)
        self.list = self.usingFullIndex and self.fullIndexFn() or self.curatedList
        self:UpdateFullIndexLabel()
        self.categoryDropdown:SetOptions(AV.GetPresetCategories(self.list))
        self.categoryDropdown:SetValue(ALL_CATEGORIES)
        self.selected = nil
        self.searchBox:SetText("")
        self:RefreshResults()
    end

    -- Points the block at another curated list and starts over.
    -- listOpts.noFullIndex hides the switch, for a list that already holds
    -- the whole game (the atlases).
    function C:SetList(newList, valueField, listOpts)
        self.curatedList = newList or self.curatedList
        self.valueField = valueField or self.valueField
        self.fullIndexHidden = listOpts and listOpts.noFullIndex and true or false
        if self.fullIndexSwitch then
            local model = self:IsModelList()
            self.fullIndexSwitch:SetShown(not self.fullIndexHidden and not model)
            self.wholeGameNote:SetShown(self.fullIndexHidden and not model)
        end
        self:Layout()
        self:SetUsingFullIndex(self.fullIndexDefault and self.fullIndexSwitch ~= nil and not self.fullIndexHidden)
    end

    C:SetList(C.curatedList, C.valueField)
    -- Developer changes (tags, names) redraw the rows, keeping the search;
    -- a saved or removed favorite redraws them too, for its star.
    if AV.OnDevModeChanged then
        AV.OnDevModeChanged(function() if C.frame:IsVisible() then C:RefreshResults() end end)
    end
    if AV.OnFavoritesChanged then
        AV.OnFavoritesChanged(function() if C.frame:IsVisible() then C.listFrame:Refresh() end end)
    end
    return C
end

--------------------------------------------------------------------------
-- Catalogue window
-- A pop-up over one preset list. Built once, on the first Show().
--------------------------------------------------------------------------

-- Builds the window and its search block.
function Catalogue:Build()
    local frame = AV.UI.FlatWindow("NyxStudioCatalogue", 480, 564, "Presets", {
        onClose = function() Catalogue:Hide() end,
    })
    self.frame = frame
    self.title = frame.titleText
    local block = AV.BuildCatalogueList(frame, {
        width = 456, height = 510, fullIndex = true,
        onPick = function(entry) Catalogue:OnRowClicked(entry) end,
        onRefresh = function() Catalogue:SyncFromBlock() end,
    })
    UI.At(block.frame, frame, 12, -42)
    self.block = block
    -- Developer row for the chosen built-in model, under the list. The
    -- window grows to make room for it while developer mode is on.
    self.devRow = UI.At(AV.UI.DevModelRow(frame, function()
        return Catalogue.valueField == "id" and block.selected and AV.FindBuiltInModel(block.selected.kind, block.selected.id) or nil
    end), frame, 12, -566)
    if AV.OnDevModeChanged then AV.OnDevModeChanged(function() Catalogue:LayoutDev() end) end
    self.searchBox = block.searchBox
    self.categoryDropdown = block.categoryDropdown
    self.fullIndexSwitch = block.fullIndexSwitch
    self.resultCountText = block.resultCountText
    self.rows = block.rows
end

-- Sizes the window for developer mode (taller, with the developer row
-- under the list) or normal use, and refreshes the developer row.
function Catalogue:LayoutDev()
    if not self.frame then return end
    local dev = AV.DevMode and AV.DevMode() and self.valueField == "id"
    self.frame:SetHeight(dev and (564 + AV.UI.DEV_ROW_HEIGHT + 10) or 564)
    self.devRow:Refresh()
end

-- Copies the search block's current list and results onto the window
-- table, where callers read them.
function Catalogue:SyncFromBlock()
    local b = self.block
    if not b then return end
    self.list, self.curatedList = b.list, b.curatedList
    self.usingFullIndex, self.fullIndexFn = b.usingFullIndex, b.fullIndexFn
    self.lastResults = b.lastResults
end

-- Returns the entries matching the current search and category, and the
-- total match count.
function Catalogue:GetFilteredResults()
    return self.block:GetFilteredResults()
end

-- Redraws the count line and the rows.
function Catalogue:RefreshResults()
    self.block:RefreshResults()
    self:SyncFromBlock()
end

-- Handles a row click. With an onUse, the entry goes to onUse and the
-- window closes. Without one, the entry opens in a preview (see
-- PreviewEntry) and the window stays open for the next click.
function Catalogue:OnRowClicked(entry)
    if self.devRow then self.devRow:Refresh() end
    if self.currentCallback then
        -- valueField names the field that holds the asset reference: "id"
        -- for AV.ModelPresets, "value" for AV.ArtPresets.
        self.currentCallback(entry.kind, entry[self.valueField], entry)
        self:Hide()
    else
        self:PreviewEntry(entry)
    end
end

-- Opens a preview of entry, for a window opened with no onUse. A model
-- entry opens the model browser and any other entry opens the texture
-- browser, each with a Done button that only closes it. The first preview
-- places the browser beside this window; later previews reuse the browser
-- where it is. A FILEID entry whose file ID is not vetted (see
-- AV.IsVettedModelFileID) is not opened, and a chat message says so.
function Catalogue:PreviewEntry(entry)
    local closeOnly = function() end
    local browser
    if self.valueField == "id" then
        browser = AV.ModelBrowser
        if not browser then return end
        if not AV.IsModelKindShown(entry.kind) then return end
        if entry.kind == "FILEID" and not AV.IsVettedModelFileID(tonumber(entry.id)) then
            NS.Print("model " .. tostring(entry.id) .. " is not in the game's model list, so it cannot be shown.")
            return
        end
    else
        browser = AV.TextureBrowser
        if not browser then return end
    end
    local wasShown = browser.frame and browser.frame:IsShown()
    if self.valueField == "id" then
        browser:Show({ kind = entry.kind, id = tonumber(entry.id) or entry.id, onUse = closeOnly })
    else
        browser:Show({ kind = entry.kind, value = entry.value, crop = entry.crop, onUse = closeOnly })
    end
    if browser.frame and not wasShown and self.frame then
        browser.frame:ClearAllPoints()
        browser.frame:SetPoint("TOPLEFT", self.frame, "TOPRIGHT", 8, 0)
    end
    if browser.frame and browser.frame.Raise then browser.frame:Raise() end
end

-- Switches between the curated list and the whole-game index, then
-- resets the category, the search text and the results.
function Catalogue:SetUsingFullIndex(on)
    self.block:SetUsingFullIndex(on)
    self:SyncFromBlock()
end

-- Opens the Catalogue window. opts:
--   list        AV.ModelPresets or AV.ArtPresets (default AV.ModelPresets)
--   valueField  "id" or "value" (default "id")
--   title       window title text (optional)
--   onUse       function(kind, value, entry), called when a row is clicked
--               (optional; without it a click opens a preview instead)
-- The window always opens on the curated list.
function Catalogue:Show(opts)
    opts = opts or {}
    if not self.frame then self:Build() end
    self.valueField = opts.valueField or "id"
    self.currentCallback = opts.onUse
    self.frame:SetTitle(opts.title or "Presets")
    self.block:SetList(opts.list or AV.ModelPresets, self.valueField)
    self:SyncFromBlock()
    self:LayoutDev()
    self.frame:Show()
end

-- Closes the Catalogue window and its category menu.
function Catalogue:Hide()
    if self.frame then self.frame:Hide() end
    UI.CloseMenu()
end

--------------------------------------------------------------------------
-- Side panel
-- AV.BuildCataloguePanel builds the search block as a panel docked to the
-- right edge of a host window (the model or texture browser). The panel
-- slides open and shut.
--------------------------------------------------------------------------

-- Seconds the panel takes to slide fully open or fully shut.
local SLIDE_DURATION = 0.18

-- Builds a side panel on hostFrame and returns it. opts:
--   list        the curated preset list to show (default AV.ModelPresets)
--   valueField  "id" or "value" (default "id")
--   title       heading text (optional)
--   width       panel width in pixels (default 260)
--   height      panel height in pixels (default 420)
--   fullIndex, fullIndexDefault  as for AV.BuildCatalogueList
--   onUse       function(kind, value, entry), called when a row is clicked
-- The returned table has frame, Open(), Close(), Toggle(), IsOpen(),
-- SetOpts(opts) and RefreshResults(). Clicking a row leaves the panel
-- open.
function AV.BuildCataloguePanel(hostFrame, opts)
    opts = opts or {}
    local width = opts.width or 260
    local height = opts.height or 420

    local panel = {}
    panel.valueField = opts.valueField or "id"
    panel.onUse = opts.onUse
    panel.targetWidth = width
    panel.isOpen = false

    -- The panel is its own frame beside the host window (not a part of
    -- it, since it sits outside the window's edge). It follows the host:
    -- it hides with it, shows again with it when it was open, and is
    -- drawn just above it.
    local frame = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    UI.Flat(frame, UI.WINDOW_BG, UI.PANEL_BORDER)
    frame:SetPoint("TOPLEFT", hostFrame, "TOPRIGHT", 6, 0)
    frame:SetSize(1, height) -- collapsed (closed) by default
    frame:SetFrameStrata(hostFrame.GetFrameStrata and hostFrame:GetFrameStrata() or "DIALOG")
    -- The panel's whole area takes the mouse, so a click or the wheel over
    -- an empty part of it never reaches the game world behind it.
    frame:EnableMouse(true)
    frame:EnableMouseWheel(true)
    pcall(frame.SetClipsChildren, frame, true)
    frame:Hide()
    panel.frame = frame
    hostFrame:HookScript("OnHide", function() frame:Hide() end)
    hostFrame:HookScript("OnShow", function()
        if panel.isOpen then
            frame:SetFrameLevel(hostFrame:GetFrameLevel() + 1)
            frame:Show()
        end
    end)

    -- Inner content frame, built once at the full panel width. Only the
    -- outer frame changes width during a slide, so nothing inside moves.
    local content = CreateFrame("Frame", nil, frame)
    content:SetSize(width - 20, height - 20)
    content:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -10)
    panel.content = content

    panel.title = UI.Section(content, opts.title or "Search / Browse", 0, 0, width - 20)

    local block = AV.BuildCatalogueList(content, {
        width = width - 20, height = height - 50,
        list = opts.list or AV.ModelPresets, valueField = panel.valueField,
        fullIndex = opts.fullIndex, fullIndexDefault = opts.fullIndexDefault,
        onPick = function(entry)
            if panel.onUse then panel.onUse(entry.kind, entry[panel.valueField], entry) end
        end,
    })
    UI.At(block.frame, content, 0, -28)
    panel.block = block
    panel.searchBox = block.searchBox
    panel.categoryDropdown = block.categoryDropdown
    panel.resultCountText = block.resultCountText
    panel.rows = block.rows
    panel.list = block.list

    -- Returns the entries matching the panel's search text and category.
    function panel:GetFilteredResults()
        return self.block:GetFilteredResults()
    end

    -- Redraws the panel's count line and rows.
    function panel:RefreshResults()
        self.block:RefreshResults()
        self.lastResults = self.block.lastResults
    end

    -- Points the panel at different content without rebuilding it, then
    -- resets the search text and category. list, valueField and title
    -- keep their current value when left out; onUse is always replaced.
    function panel:SetOpts(newOpts)
        newOpts = newOpts or {}
        self.valueField = newOpts.valueField or self.valueField
        self.onUse = newOpts.onUse
        if newOpts.title and self.title then self.title:SetText(newOpts.title) end
        self.block:SetList(newOpts.list or self.block.curatedList, self.valueField)
        self.list = self.block.list
        self.lastResults = self.block.lastResults
    end

    -- Returns true while the panel is open or sliding open.
    function panel:IsOpen()
        return self.isOpen
    end

    -- Slides the panel by changing its width a little each frame until it
    -- reaches targetW, then sets that exact width, stops updating and
    -- calls onDone. The left edge stays on the host's right edge.
    local function AnimateWidth(targetW, onDone)
        frame:SetScript("OnUpdate", function(f, elapsed)
            local curW = f:GetWidth() or 0
            local dir = targetW > curW and 1 or -1
            local step = (panel.targetWidth / SLIDE_DURATION) * (elapsed or 0)
            local newW = curW + dir * step
            if (dir > 0 and newW >= targetW) or (dir < 0 and newW <= targetW) then
                newW = targetW
                f:SetScript("OnUpdate", nil)
                if onDone then onDone() end
            end
            f:SetWidth(math.max(1, newW))
        end)
    end

    -- Shows the panel and slides it out to its full width.
    function panel:Open()
        if self.isOpen then return end
        self.isOpen = true
        frame:SetFrameLevel(hostFrame:GetFrameLevel() + 1)
        frame:Show()
        AnimateWidth(self.targetWidth, nil)
    end

    -- Slides the panel shut, then hides it.
    function panel:Close()
        if not self.isOpen then return end
        self.isOpen = false
        AnimateWidth(1, function() frame:Hide() end)
    end

    -- Opens the panel when it is shut, and shuts it when it is open.
    function panel:Toggle()
        if self.isOpen then self:Close() else self:Open() end
    end

    panel:RefreshResults()
    return panel
end
