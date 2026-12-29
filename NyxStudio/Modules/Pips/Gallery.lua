-- NyxStudio/Modules/Pips/Gallery.lua
-- Last updated: December 23, 2026 9:21pm Pacific
--
-- The pip art gallery: a window of tiles, each playing its design, opened
-- from the Gallery buttons on the Pip Art and Each Pip sub-tabs. It is the
-- only way pip art is picked (December 23, 2026). Tabs across the top (the
-- player's class first, All, Themes, Rune sets, Game art, Favorites), a
-- row of theme buttons on Themes, a search box, and a star on each tile
-- for Favorites. Clicking a tile puts it on the group at once; Use this
-- keeps it and Cancel (or closing the window) puts back the set it had.
--
--   AP.Gallery:Open(cfg, pips)
--                             opens the gallery for a pip group, or for
--                             some of its pips (a list of their numbers)
--   AP.Gallery.ItemsFor(tab, theme, search, class)
--                             the rows the grid shows (for tests)
--   AP.PipFavorite(key), AP.SetPipFavorite(key, on)
--                             favorites, saved account-wide in
--                             NyxStudioDB.pipFavorites

local ADDON_NAME, NS = ...
local AV = NS.AV
local UI = NS.UI
local AR = NS:Module("resources")
local AP = NS:Module("pips")

local Gallery = {}
AP.Gallery = Gallery

local W, H = 860, 672
local PAD = 12
local COLS = 9
local TILE_W, TILE_H = 84, 110
local GAP = 8
local ROW_STEP = TILE_H + GAP
local DIVIDER_H = 26
local GRID_TOP = -118
local FOOTER_H = 58
local GRID_H = H + GRID_TOP - FOOTER_H - 6
local ART = 56

-- The tabs, in order. CLASS is labeled with the player's class.
Gallery.TABS = { "CLASS", "ALL", "THEMES", "SETS", "GAME", "FAVS" }
local TAB_TEXT = { ALL = "All", THEMES = "Themes", SETS = "Rune sets", GAME = "Game art", FAVS = "Favorites" }
local TAB_W = { CLASS = 108, ALL = 50, THEMES = 70, SETS = 84, GAME = 82, FAVS = 82 }

--------------------------------------------------------------------------
-- Favorites
--------------------------------------------------------------------------

-- Returns the favorites table (set keys), made when missing.
local function Favs()
    local db = NS:GetDB()
    if type(db.pipFavorites) ~= "table" then db.pipFavorites = {} end
    return db.pipFavorites
end

-- Returns true when the set is a favorite.
function AP.PipFavorite(key)
    return key ~= nil and Favs()[key] == true
end

-- Marks or unmarks a favorite.
function AP.SetPipFavorite(key, on)
    if not key then return end
    Favs()[key] = on and true or nil
end

--------------------------------------------------------------------------
-- What the grid lists
--------------------------------------------------------------------------

-- Returns the text a search looks through: the name, themes and classes.
local function SearchText(set)
    local parts = { set.label or "" }
    for _, t in ipairs(set.themes or {}) do parts[#parts + 1] = t end
    for _, c in ipairs(set.classes or {}) do parts[#parts + 1] = AR.PIP_CLASS_NAMES[c] or c end
    if set.still then parts[#parts + 1] = AR.GAME_ART_THEME end
    return table.concat(parts, " "):lower()
end

-- Returns the class's name, or nil.
local function ClassName(class)
    return class and AR.PIP_CLASS_NAMES[class] or nil
end

-- Returns the sets that pass keep, in menu order, the class's first.
local function Collect(keep, class)
    local mine, rest = {}, {}
    for _, key in ipairs(AR.PipSetOrder) do
        local set = AR.PipSets[key]
        if keep(set) then
            if class and AR.PipSetSuitsClass(set, class) then mine[#mine + 1] = key else rest[#rest + 1] = key end
        end
    end
    return mine, rest
end

-- Returns the grid's entries for a tab: a list of { key = set key } and
-- { divider = text }, and the caption over the grid. theme is the Themes
-- tab's theme; search, when not empty, searches every set instead.
function Gallery.ItemsFor(tab, theme, search, class)
    local items = {}
    local function Add(keys) for _, k in ipairs(keys) do items[#items + 1] = { key = k } end end
    local cname = ClassName(class)
    local q = type(search) == "string" and search:lower():gsub("^%s+", ""):gsub("%s+$", "") or ""
    if q ~= "" then
        local mine, rest = Collect(function(set) return SearchText(set):find(q, 1, true) ~= nil end, class)
        Add(mine); Add(rest)
        return items, (#items == 1 and "1 design found" or (#items .. " designs found")) .. " for \"" .. search .. "\""
    end
    local nyx = function(set) return set.classes ~= nil end
    if tab == "CLASS" then
        local mine, rest = Collect(nyx, class)
        Add(mine)
        if #mine > 0 then
            items[#items + 1] = { divider = "Everything else" }
            Add(rest)
            return items, "Made for " .. (cname or "your class") .. " first, then everything else. Any class can use any design."
        end
        Add(rest)
        return items, "Nothing is made for " .. (cname or "your class") .. " yet, so here is everything. Any class can use any design."
    elseif tab == "THEMES" then
        local mine, rest = Collect(function(set)
            for _, t in ipairs(set.themes or {}) do if t == theme then return true end end
            return false
        end, class)
        Add(mine); Add(rest)
        return items, (theme or "") .. ": " .. #items .. (#items == 1 and " design" or " designs") .. (cname and #mine > 0 and (", " .. cname .. " first") or "")
    elseif tab == "SETS" then
        local mine, rest = Collect(function(set) return set.isSet == true end, class)
        Add(mine); Add(rest)
        return items, "A different design on each pip."
    elseif tab == "GAME" then
        local _, rest = Collect(function(set) return set.still == true end, nil)
        Add(rest)
        return items, "Still pictures from the game. They don't animate."
    elseif tab == "FAVS" then
        local mine, rest = Collect(function(set) return AP.PipFavorite(set.key) end, class)
        Add(mine); Add(rest)
        if #items == 0 then return items, "Click the star on any design to keep it here." end
        return items, "Your favorites, saved for every character."
    end
    local mine, rest = Collect(nyx, class)
    Add(mine); Add(rest)
    return items, "Every Nyx design" .. (cname and #mine > 0 and (", " .. cname .. " first") or "") .. "."
end

-- Splits entries into grid rows: { tiles = { keys } } or { divider = text }.
local function Rows(items)
    local rows, cur = {}, nil
    for _, e in ipairs(items) do
        if e.divider then
            cur = nil
            rows[#rows + 1] = { divider = e.divider }
        else
            if not cur or #cur.tiles >= COLS then
                cur = { tiles = {} }
                rows[#rows + 1] = cur
            end
            cur.tiles[#cur.tiles + 1] = e.key
        end
    end
    return rows
end
Gallery.Rows = Rows

-- Returns a set's tags line: its themes, then its classes.
function Gallery.TagsText(set)
    if not set then return "" end
    if set.still then return AR.GAME_ART_THEME end
    local cls = {}
    for _, c in ipairs(set.classes or {}) do cls[#cls + 1] = AR.PIP_CLASS_NAMES[c] or c end
    local themes = table.concat(set.themes or {}, ", ")
    local classes = table.concat(cls, ", ")
    if themes ~= "" and classes ~= "" then return themes .. "  \194\183  " .. classes end
    return themes ~= "" and themes or classes
end

--------------------------------------------------------------------------
-- Drawing a design
--------------------------------------------------------------------------

-- Sets tex to cell (0 based) of an 8 by 4 sheet.
local function Cell(tex, cell)
    local col, row = cell % 8, math.floor(cell / 8) % 4
    tex:SetTexCoord(col / 8, (col + 1) / 8, row / 4, (row + 1) / 4)
end

-- Shows set on a tile's art (art.main; art.runes are kept unused) at loop frame f.
local function Paint(art, set, f)
    for _, t in ipairs(art.runes) do t:Hide() end
    art.main:Hide()
    if not set then return end
    if set.flip then
        art.main:SetTexture(AR.PipSheetPath(set.flip))
        Cell(art.main, AR.FlipIdleCell(f or 0))
        art.main:Show()
        art.anim = "FLIP"
    elseif set.still then
        if AR.ShowStillArt(art.main, set.litArt) then art.main:Show() end
        art.anim = nil
    else
        -- A rune set (each pip drawn on its own): its first rune alone, at
        -- the tile's full size. Three side by side were squeezed thin
        -- (requested December 15, 2026).
        local sheet = AR.PickPipSheet(set.lit, 1)
        if sheet then
            art.main:SetTexture(AR.PipSheetPath(sheet))
            local l, r, top, b = AR.PipFrameCoords(AR.PipLoopFrame((f or 0) / AR.PIP_SHEET.fps))
            art.main:SetTexCoord(l, r, top, b)
            art.main:Show()
        end
        art.anim = "RUNES"
    end
    art.set = set
end

-- Steps an art's animation to loop frame f.
local function Step(art, f)
    if art.anim == "FLIP" then
        Cell(art.main, AR.FlipIdleCell(f))
    elseif art.anim == "RUNES" then
        local l, r, top, b = AR.PipFrameCoords(AR.PipLoopFrame(f / AR.PIP_SHEET.fps))
        if art.main:IsShown() then art.main:SetTexCoord(l, r, top, b) end
    end
end

-- Makes the textures a design is drawn with, size px, centered on holder
-- (y from its top).
local function MakeArt(holder, size, y)
    local art = { runes = {} }
    art.main = holder:CreateTexture(nil, "ARTWORK")
    art.main:SetSize(size, size)
    art.main:SetPoint("TOP", holder, "TOP", 0, y)
    local rw = math.floor(size / 3)
    for i = 1, 3 do
        local t = holder:CreateTexture(nil, "ARTWORK")
        t:SetSize(rw, size)
        t:SetPoint("TOP", holder, "TOP", (i - 2) * rw, y)
        t:Hide()
        art.runes[i] = t
    end
    return art
end

-- The same drawing for other pages (the Home page's cards).
Gallery.MakeArt, Gallery.Paint, Gallery.Step = MakeArt, Paint, Step

--------------------------------------------------------------------------
-- The window
--------------------------------------------------------------------------

-- Creates one tile.
local function MakeTile(parent)
    local t = CreateFrame("Button", nil, parent, "BackdropTemplate")
    t:SetSize(TILE_W, TILE_H)
    UI.Flat(t, { 0.05, 0.05, 0.07, 1 }, { 0.17, 0.16, 0.22, 1 })
    t.art = MakeArt(t, ART, -8)
    t.name = t:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    t.name:SetWidth(TILE_W - 8)
    t.name:SetHeight(38)
    t.name:SetPoint("BOTTOM", t, "BOTTOM", 0, 6)
    t.name:SetJustifyH("CENTER")
    t.name:SetJustifyV("TOP")
    t.name:SetWordWrap(true)
    -- The favorite star.
    local fav = CreateFrame("Button", nil, t)
    fav:SetSize(18, 18)
    fav:SetPoint("TOPRIGHT", t, "TOPRIGHT", -2, -2)
    fav.star = AV.UI.FavoriteStar(fav, 13)
    fav.star:SetPoint("CENTER")
    fav.star:Show()
    fav:SetScript("OnClick", function()
        AP.SetPipFavorite(t.key, not AP.PipFavorite(t.key))
        Gallery:Refresh()
    end)
    UI.Tooltip(fav, "Favorite", "Keeps this design on the Favorites tab, for every character.")
    t.fav = fav
    t:SetScript("OnClick", function() Gallery:Pick(t.key) end)
    t:SetScript("OnEnter", function(self) pcall(self.SetBackdropBorderColor, self, UI.HoverColor()) end)
    t:SetScript("OnLeave", function(self) Gallery:StyleTile(self) end)
    t:Hide()
    return t
end

-- Gives a tile its chosen or plain look.
function Gallery:StyleTile(t)
    local on = t.key ~= nil and t.key == self.picked
    UI.Flat(t, on and { 0.05, 0.16, 0.16, 1 } or { 0.05, 0.05, 0.07, 1 }, on and UI.SELECTED_BORDER or { 0.17, 0.16, 0.22, 1 })
    local fav = AP.PipFavorite(t.key)
    t.fav.star:SetDesaturated(not fav)
    t.fav.star:SetAlpha(fav and 1 or 0.3)
end

function Gallery:Build()
    local f = AV.UI.FlatWindow("NyxStudioPipGallery", W, H, "Pip art", { rightInset = 80 })
    f:SetFrameStrata("DIALOG")
    self.frame = f
    self.subtitle = UI.Text(f, "", nil, UI.MUTED)
    self.subtitle:SetPoint("LEFT", f.titleText, "RIGHT", 10, 0)

    -- Tabs.
    local labels, widths = {}, {}
    for i, k in ipairs(Gallery.TABS) do labels[i] = TAB_TEXT[k] or "Class"; widths[i] = TAB_W[k] end
    self.tabs = UI.SubTabs(f, labels, function(i)
        Gallery.tab = Gallery.TABS[i]
        Gallery.search = ""
        if Gallery.searchBox then Gallery.searchBox:SetText(""); Gallery.searchBox:ClearFocus() end
        Gallery.offset = 0
        Gallery:Refresh()
    end, widths)
    UI.At(self.tabs, f, PAD, -38)

    -- No art: plain squares for a group, or the group's art for its pips.
    self.none = UI.Button(f, 104, 22, "Plain squares")
    self.none:SetPoint("LEFT", self.tabs, "LEFT", 494, 0)
    self.none:SetScript("OnClick", function() Gallery:Pick(nil) end)
    UI.Tooltip(self.none, "No art of its own", "For the whole group: plain squares in the resource's color. For single pips: the same art as the rest of the group.")

    -- Search: filters as it is typed.
    local box = UI.Edit(f, 180, function() return Gallery.search or "" end, nil)
    box:SetPoint("TOPRIGHT", f, "TOPRIGHT", -PAD, -40)
    box:HookScript("OnTextChanged", function(selfBox, userInput)
        if not userInput then return end
        Gallery.search = selfBox:GetText()
        Gallery.offset = 0
        Gallery:Refresh()
    end)
    UI.Tooltip(box, "Search", "Looks through every design's name, themes and classes.")
    self.searchBox = box
    self.searchHint = UI.Text(f, "Search", nil, UI.MUTED)
    self.searchHint:SetPoint("RIGHT", box, "LEFT", -6, 0)

    -- Theme buttons (Themes tab).
    self.chips = {}
    local x = PAD
    for i, t in ipairs(AR.PIP_THEMES) do
        local b = UI.Button(f, 40, 22, t)
        local fs = b:GetFontString()
        local w = math.max(36, math.ceil((fs and fs:GetStringWidth() or #t * 6.5) + 10))
        b:SetWidth(w)
        UI.At(b, f, x, -70)
        b:SetScript("OnClick", function()
            Gallery.theme = t
            Gallery.offset = 0
            Gallery:Refresh()
        end)
        b.theme = t
        self.chips[i] = b
        x = x + w + 2
    end

    self.caption = UI.At(UI.Text(f, "", nil, UI.LABEL, W - 2 * PAD), f, PAD, -100)

    -- The grid: tiles and dividers, drawn from the scroll offset.
    local grid = CreateFrame("Frame", nil, f)
    grid:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, GRID_TOP)
    grid:SetSize(W - 2 * PAD, GRID_H)
    pcall(grid.SetClipsChildren, grid, true)
    grid:EnableMouseWheel(true)
    grid:SetScript("OnMouseWheel", function(_, delta) Gallery:ScrollBy(-(delta or 0)) end)
    self.grid = grid
    self.tiles, self.dividers = {}, {}
    for i = 1, COLS * 5 do self.tiles[i] = MakeTile(grid) end
    for i = 1, 3 do
        local d = CreateFrame("Frame", nil, grid)
        d:SetSize(W - 2 * PAD, DIVIDER_H)
        d.text = UI.At(UI.Text(d, "", "GameFontNormal"), d, 0, -6)
        local rule = d:CreateTexture(nil, "ARTWORK")
        UI.GradTex(rule, 0.55, 0)
        rule:SetHeight(1)
        rule:SetPoint("LEFT", d.text, "RIGHT", 10, 0)
        rule:SetPoint("RIGHT", d, "RIGHT", 0, 0)
        d:Hide()
        self.dividers[i] = d
    end
    self.scrollNote = UI.Text(f, "", nil, UI.MUTED)
    self.scrollNote:SetPoint("BOTTOMRIGHT", grid, "TOPRIGHT", 0, 4)
    self.empty = UI.Text(grid, "", nil, UI.MUTED, W - 2 * PAD, "CENTER")
    self.empty:SetPoint("TOP", grid, "TOP", 0, -60)

    -- Footer: the design on the group now, Cancel and Use this.
    local foot = CreateFrame("Frame", nil, f, "BackdropTemplate")
    foot:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 1, 1)
    foot:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
    foot:SetHeight(FOOTER_H)
    UI.Flat(foot, { 0.06, 0.06, 0.08, 1 }, { 0.17, 0.16, 0.22, 1 })
    self.footArt = MakeArt(foot, 42, -8)
    for _, t in ipairs(self.footArt.runes) do t:ClearAllPoints() end
    self.footArt.main:ClearAllPoints()
    self.footArt.main:SetPoint("LEFT", foot, "LEFT", PAD, 0)
    for i, t in ipairs(self.footArt.runes) do t:SetPoint("LEFT", foot, "LEFT", PAD + (i - 1) * 14, 0) end
    self.footName = UI.Text(foot, "", "GameFontNormal")
    self.footName:SetPoint("TOPLEFT", foot, "TOPLEFT", PAD + 54, -13)
    self.footTags = UI.Text(foot, "", nil, UI.MUTED)
    self.footTags:SetPoint("TOPLEFT", self.footName, "BOTTOMLEFT", 0, -4)
    self.use = UI.Button(foot, 90, 26, "Use this")
    self.use:SetPoint("RIGHT", foot, "RIGHT", -PAD, 0)
    self.use:SetScript("OnClick", function() Gallery:Close(true) end)
    UI.Tooltip(self.use, "Use this", "Keeps the design you picked.")
    self.cancel = UI.Button(foot, 80, 26, "Cancel")
    self.cancel:SetPoint("RIGHT", self.use, "LEFT", -8, 0)
    self.cancel:SetScript("OnClick", function() Gallery:Close(false) end)
    UI.Tooltip(self.cancel, "Cancel", "Puts back the design the pips had.")
    self.footNote = UI.Text(foot, "Your pips show it while this is open", nil, UI.MUTED)
    self.footNote:SetPoint("RIGHT", self.cancel, "LEFT", -12, 0)

    -- Closing the window any other way (Close, Escape) is Cancel.
    f.closeButton:SetScript("OnClick", function() Gallery:Close(false) end)
    f:HookScript("OnHide", function() Gallery:Close(false) end)
    -- The tiles play while the window is open.
    self.clock = 0
    f:SetScript("OnUpdate", function(_, elapsed) Gallery:Animate(elapsed) end)
end

-- Returns the design the gallery's target has: the group's set, or its
-- pips' own (nil when they have none, or not all the same).
function Gallery:Current()
    local pa = self.cfg.pipArt
    if not self.pips then return pa.set end
    local slots = pa.mix and pa.slots or {}
    local key = slots[self.pips[1]]
    for _, i in ipairs(self.pips) do if slots[i] ~= key then return nil end end
    return key
end

-- Opens the gallery for the pip group cfg, or for some of its pips (a
-- list of their numbers). A tile goes on whichever it is at once.
function Gallery:Open(cfg, pips)
    if not (cfg and cfg.pipArt) or (pips and #pips == 0) then return end
    AR.EnsurePipPack()
    if not self.frame then self:Build() end
    -- Opened again for something else: the first is let go as it was.
    if self.cfg then self:Close(false) end
    self.cfg, self.pips = cfg, pips
    -- What Cancel puts back.
    self.original = { set = cfg.pipArt.set, mix = cfg.pipArt.mix, slots = type(cfg.pipArt.slots) == "table" and UI.Copy(cfg.pipArt.slots) or nil }
    self.changed = false
    self.picked = self:Current()
    self.none:SetText(pips and "Same as group" or "Plain squares")
    self.committed = nil
    self.closing = nil
    self.class = AR.PlayerClassFile()
    self.tab = "CLASS"
    self.theme = self.theme or AR.PIP_THEMES[1]
    self.search = ""
    self.offset = 0
    self.searchBox:SetText("")
    local cname = ClassName(self.class) or "My class"
    self.tabs.buttons[1]:SetText(cname)
    local which = pips and (#pips == 1 and ("pip " .. pips[1] .. " of ") or ("pips " .. table.concat(pips, ", ") .. " of ")) or ""
    self.subtitle:SetText("for " .. which .. (AR.ResourceLabel and AR.ResourceLabel(cfg.resource) or ""))
    self.frame:Show()
    self.tabs:Select(1)
end

-- Closes it. keep true keeps the design picked; otherwise the group gets
-- its set back.
function Gallery:Close(keep)
    if self.closing or not self.cfg then return end
    self.closing = true
    local cfg = self.cfg
    if not keep and self.changed then
        local pa, was = cfg.pipArt, self.original
        pa.set, pa.mix, pa.slots = was.set, was.mix, was.slots
        if AP.Tab and AP.Tab.Changed then AP.Tab:Changed() end
    end
    self.committed = keep and true or nil
    self.cfg, self.pips = nil, nil
    if self.frame:IsShown() then self.frame:Hide() end
    self.closing = nil
end

-- Puts set key on the group or its pips, to see it on screen. nil takes
-- the art off (see the No art button).
function Gallery:Pick(key)
    if not self.cfg then return end
    self.picked, self.changed = key, true
    local pa = self.cfg.pipArt
    if self.pips then
        if type(pa.slots) ~= "table" then pa.slots = {} end
        for _, i in ipairs(self.pips) do pa.slots[i] = key end
        pa.mix = next(pa.slots) ~= nil or nil
        if not pa.mix then pa.slots = nil end
    else
        pa.set = key
    end
    if AP.Tab and AP.Tab.Changed then AP.Tab:Changed() end
    self:Refresh()
end

-- Scrolls the grid by n rows.
function Gallery:ScrollBy(n)
    local rows = self.rows or {}
    self.offset = math.max(0, math.min(math.max(0, #rows - 1), (self.offset or 0) + n))
    self:Refresh()
end

-- Advances the tiles' animation.
function Gallery:Animate(elapsed)
    self.clock = (self.clock or 0) + (elapsed or 0)
    local f = math.floor(self.clock * AR.PIP_SHEET.fps)
    if f == self.lastFrame then return end
    self.lastFrame = f
    for _, t in ipairs(self.tiles) do if t:IsShown() then Step(t.art, f) end end
    Step(self.footArt, f)
end

-- Redraws the window.
function Gallery:Refresh()
    if not (self.frame and self.frame:IsShown()) then return end
    local searching = (self.search or ""):match("%S") ~= nil
    for i, k in ipairs(Gallery.TABS) do
        local b = self.tabs.buttons[i]
        if b.underline then b.underline:SetShown(k == self.tab and not searching) end
    end
    for _, b in ipairs(self.chips) do
        b:SetShown(self.tab == "THEMES" and not searching)
        b:SetSelected(b.theme == self.theme)
    end
    local items, caption = Gallery.ItemsFor(self.tab, self.theme, self.search, self.class)
    self.items = items
    self.rows = Rows(items)
    self.caption:SetText(caption)
    self.offset = math.max(0, math.min(self.offset or 0, math.max(0, #self.rows - 1)))
    -- Lay rows out from the offset until the grid is full.
    for _, t in ipairs(self.tiles) do t:Hide(); t.key = nil end
    for _, d in ipairs(self.dividers) do d:Hide() end
    local y, ti, di, last = 0, 0, 0, self.offset
    local f = math.floor((self.clock or 0) * AR.PIP_SHEET.fps)
    for r = self.offset + 1, #self.rows do
        local row = self.rows[r]
        local h = row.divider and DIVIDER_H or TILE_H
        if y + h > GRID_H then break end
        if row.divider then
            di = di + 1
            local d = self.dividers[di]
            if d then
                d:ClearAllPoints()
                d:SetPoint("TOPLEFT", self.grid, "TOPLEFT", 0, -y)
                d.text:SetText(row.divider)
                d:Show()
            end
            y = y + DIVIDER_H
        else
            for c, key in ipairs(row.tiles) do
                ti = ti + 1
                local t = self.tiles[ti]
                if t then
                    t.key = key
                    local set = AR.PipSets[key]
                    t:ClearAllPoints()
                    t:SetPoint("TOPLEFT", self.grid, "TOPLEFT", (c - 1) * (TILE_W + GAP), -y)
                    Paint(t.art, set, f)
                    t.name:SetText(set and set.label or key)
                    self:StyleTile(t)
                    t:Show()
                end
            end
            y = y + ROW_STEP
        end
        last = r
    end
    self.lastRow = last
    local more = #self.rows > 0 and (self.offset > 0 or last < #self.rows)
    self.scrollNote:SetText(more and "Scroll for more" or "")
    self.empty:SetText(#items == 0 and (self.tab == "FAVS" and "No favorites yet." or "Nothing found.") or "")
    -- Footer.
    local set = AR.PipSets[self.picked or ""]
    Paint(self.footArt, set, f)
    self.footName:SetText(set and set.label or (self.pips and "Same as the group" or "Plain squares (no art)"))
    self.none:SetSelected(self.picked == nil)
    self.footTags:SetText(set and Gallery.TagsText(set) or "")
end
