-- NyxStudio/Shared/TextureGrid.lua
-- Last updated: December 14, 2026 10:00pm Pacific
--
-- A paged thumbnail grid of textures and atlases (AV.NewTextureGrid),
-- used by the Texture Viewer's Browse page and the tools' art picker.
-- Only one page of tile frames is ever made (columns x rows); turning the
-- page fills the same tiles with the next items. Each tile shows the
-- picture at its true shape on a checkerboard (so see-through parts
-- show), a gold gem at the top left for a treasure of the art list, a
-- gold star at the top right for a favorite, the name and a line with
-- the size and expansion. Also here: the size and shape words every texture list
-- uses ("512 x 256 · wide 2:1") and the favorite check for art.

local ADDON_NAME, NS = ...
NS.AV = NS.AV or {}
local AV = NS.AV

--------------------------------------------------------------------------
-- Size and shape
--------------------------------------------------------------------------

-- A picture is square while its width is within this share of its height
-- (either way); wider is "wide", taller is "tall".
local SQUARE_SLACK = 1.15

-- Returns "wide", "tall" or "square" for a w x h picture, or nil when the
-- size is not known.
function AV.ArtShape(w, h)
    w, h = tonumber(w), tonumber(h)
    if not w or not h or w <= 0 or h <= 0 then return nil end
    local r = w / h
    if r > SQUARE_SLACK then return "wide" end
    if r < 1 / SQUARE_SLACK then return "tall" end
    return "square"
end

-- Returns a ratio number as text: a whole number when it is within a
-- twentieth of one, otherwise one decimal ("2", "1.5").
local function RatioNumber(r)
    local whole = math.floor(r + 0.5)
    if math.abs(r - whole) < 0.05 then return tostring(whole) end
    return string.format("%.1f", r)
end

-- Returns the shape words for a w x h picture: "wide 2:1", "tall 1:3",
-- "square", or nil when the size is not known.
function AV.ArtShapeText(w, h)
    local shape = AV.ArtShape(w, h)
    if shape == "wide" then return "wide " .. RatioNumber(w / h) .. ":1" end
    if shape == "tall" then return "tall 1:" .. RatioNumber(h / w) end
    return shape
end

-- Returns the size line for a w x h picture: "512 x 256 · wide 2:1",
-- "64 x 64 · square", or "size unknown".
function AV.ArtSizeText(w, h)
    local shape = AV.ArtShapeText(w, h)
    if not shape then return "size unknown" end
    return string.format("%d x %d \194\183 %s", w, h, shape)
end

-- Returns the width and height to draw a w x h picture inside a boxW x
-- boxH box at its true shape, as large as fits. An unknown size is drawn
-- square.
function AV.FitInside(w, h, boxW, boxH)
    w, h = tonumber(w), tonumber(h)
    if not w or not h or w <= 0 or h <= 0 then w, h = 1, 1 end
    local scale = math.min(boxW / w, boxH / h)
    return math.max(1, math.floor(w * scale + 0.5)), math.max(1, math.floor(h * scale + 0.5))
end

-- Atlas sizes the game reported, by name (width * 65536 + height, or
-- false when the game does not know the atlas).
local atlasSizes = {}

-- Returns the width and height of an atlas from C_Texture.GetAtlasInfo,
-- or nil. Each name is asked once.
function AV.AtlasSize(name)
    if type(name) ~= "string" or name == "" then return nil end
    local known = atlasSizes[name]
    if known == nil then
        known = false
        if C_Texture and type(C_Texture.GetAtlasInfo) == "function" then
            local ok, info = pcall(C_Texture.GetAtlasInfo, name)
            if ok and type(info) == "table" and tonumber(info.width) and tonumber(info.height) then
                known = math.floor(info.width) * 65536 + math.floor(info.height)
            end
        end
        atlasSizes[name] = known
    end
    if not known then return nil end
    return math.floor(known / 65536), known % 65536
end

-- Returns the width and height of a texture list item: its own width and
-- height, for a favorite the size the art list gives the same picture
-- (when the art list is loaded), or for an atlas the size the game
-- reports. nil when unknown.
function AV.ArtItemSize(item)
    if type(item) ~= "table" then return nil end
    local w, h = tonumber(item.width), tonumber(item.height)
    if w and h and w > 0 and h > 0 then return w, h end
    if item.favorite and type(NyxStudioIndex_Art) == "string" and AV.GetArtList then
        local list = AV.GetArtList()
        local found = list and list:Find(item.kind, item.value)
        if found and found.width and found.height then return found.width, found.height end
    end
    if item.kind == "ATLAS" then return AV.AtlasSize(item.value) end
    return nil
end

-- Sets text on a one-line font string shortened to maxW pixels
-- (AV.UI.FitText), never leaving half of a two-byte character such as
-- "·" before the "...".
function AV.FitArtText(fs, text, maxW)
    local cut = AV.UI.FitText(fs, text, maxW)
    if cut then
        local shown = fs:GetText() or ""
        local fixed = shown:gsub("[\192-\244][\128-\191]*%.%.%.$", "...")
        if fixed ~= shown then fs:SetText(fixed) end
    end
    return cut
end

--------------------------------------------------------------------------
-- Favorites
--------------------------------------------------------------------------

-- Returns true when two crops ({ left, right, top, bottom }, or nil for
-- the whole picture) are the same.
function AV.SameArtCrop(a, b)
    local function whole(c) return type(c) ~= "table" or #c ~= 4 or (c[1] <= 0 and c[2] >= 1 and c[3] <= 0 and c[4] >= 1) end
    if whole(a) or whole(b) then return whole(a) and whole(b) end
    for i = 1, 4 do
        if math.abs(a[i] - b[i]) > 0.0005 then return false end
    end
    return true
end

-- Returns true when the player saved this texture or atlas as a favorite
-- (any of their saved art presets has the same kind and value). With
-- crop (a piece of a sheet), only a favorite with the same crop counts.
function AV.IsFavoriteArt(kind, value, crop)
    local saved = AV.db and AV.db.customArtPresets
    if type(saved) ~= "table" then return false end
    value = tostring(value)
    for _, p in ipairs(saved) do
        if p.kind == kind and tostring(p.value) == value
            and (crop == nil or AV.SameArtCrop(p.crop, crop)) then
            return true
        end
    end
    return false
end

-- Puts a texture list item's picture on a texture: an atlas by name, an
-- animated fill as one playing frame, a texture by file ID or path (with
-- its crop when it has one), in the
-- Add blend when the item is made for it. Returns
-- false when the game does not know the atlas.
function AV.ShowArtItem(texture, item)
    -- Art made for the Add blend shows that way, so its glow reads on
    -- the dark cell.
    if texture.SetBlendMode then texture:SetBlendMode(item.blend == "ADD" and "ADD" or "BLEND") end
    -- An animated fill shows one frame of its sheet and plays (or holds
    -- still, as the player chose), never the whole sheet of stacked frames.
    -- A tile reused for another picture stops stepping.
    if AV.fillAnimTextures then AV.fillAnimTextures[texture] = nil end
    local animName = item.kind ~= "ATLAS" and AV.FillAnimOf and AV.FillAnimOf(item.value)
    if animName and AV.ShowFillAnim then return AV.ShowFillAnim(texture, animName) end
    if item.kind == "ATLAS" then
        texture:SetTexCoord(0, 1, 0, 1)
        return AV.SetTextureAtlas(texture, item.value)
    end
    local value = item.value
    texture:SetTexture(tonumber(value) or AV.NyxFile(value))
    local c = item.crop
    if type(c) == "table" and #c == 4 then
        texture:SetTexCoord(c[1], c[2], c[3], c[4])
    else
        texture:SetTexCoord(0, 1, 0, 1)
    end
    return true
end

--------------------------------------------------------------------------
-- Treasure gem
-- The small gold gem that marks a treasure (tier 1 of the art list). It
-- sits at the top left of a tile; the favorite star sits at the top
-- right.
--------------------------------------------------------------------------

local GEM_ATLAS = "Adventurers-Followers-Legendary-Gem"
local GEM_GOLD = { 1, 0.84, 0.25, 1 }

-- Returns a hidden gold gem texture size pixels square on parent's
-- OVERLAY layer; the caller places and shows it. When the game does not
-- know the gem picture, a gold square stands in.
function AV.UI.TreasureGem(parent, size)
    local gem = parent:CreateTexture(nil, "OVERLAY")
    gem:SetSize(size or 12, size or 12)
    local ok, set = pcall(gem.SetAtlas, gem, GEM_ATLAS)
    if ok and set ~= false then
        pcall(gem.SetDesaturated, gem, true)
        gem:SetVertexColor(unpack(GEM_GOLD))
    else
        gem:SetColorTexture(unpack(GEM_GOLD))
    end
    gem:Hide()
    return gem
end

--------------------------------------------------------------------------
-- Checkerboard
--------------------------------------------------------------------------

local CHECK_SIZE = 12
local CHECK_DARK = { 0.16, 0.16, 0.18, 1 }
local CHECK_LIGHT = { 0.26, 0.26, 0.29, 1 }

-- Fills box (w x h) with a gray checkerboard: one dark texture under
-- light squares CHECK_SIZE pixels wide (the last row and column cut to
-- fit).
function AV.Checkerboard(box, w, h)
    local base = box:CreateTexture(nil, "BACKGROUND")
    base:SetColorTexture(unpack(CHECK_DARK))
    base:SetAllPoints(box)
    local cols, rows = math.ceil(w / CHECK_SIZE), math.ceil(h / CHECK_SIZE)
    for r = 0, rows - 1 do
        for c = 0, cols - 1 do
            if (r + c) % 2 == 0 then
                local sq = box:CreateTexture(nil, "BACKGROUND", nil, 1)
                sq:SetColorTexture(unpack(CHECK_LIGHT))
                sq:SetSize(math.min(CHECK_SIZE, w - c * CHECK_SIZE), math.min(CHECK_SIZE, h - r * CHECK_SIZE))
                sq:SetPoint("TOPLEFT", box, "TOPLEFT", c * CHECK_SIZE, -r * CHECK_SIZE)
            end
        end
    end
end

--------------------------------------------------------------------------
-- Grid
--------------------------------------------------------------------------

local Grid = {}
Grid.__index = Grid
AV.TextureGrid = Grid

local GAP = 6
local PAGE_BAR_H = 22
local TEXT_H = 28

-- Returns the expansion words for an item ("Midnight"), or nil.
local function ExpansionText(item)
    local e = item.expansion
    if type(e) ~= "string" or e == "" then return nil end
    return AV.ArtExpansionName and AV.ArtExpansionName(e) or e
end

-- Returns the second line under a tile: "512x256 · Midnight", "512x256",
-- "size unknown" or "size unknown · Midnight".
function AV.ArtTileInfo(item)
    local w, h = AV.ArtItemSize(item)
    local size = w and (w .. "x" .. h) or "size unknown"
    local exp = ExpansionText(item)
    if exp then return size .. " \194\183 " .. exp end
    return size
end

-- Builds one tile frame of the pool.
local function BuildTile(grid, index, w, h)
    local UI = NS.UI
    local tile = CreateFrame("Button", nil, grid.frame, "BackdropTemplate")
    tile:SetSize(w, h)
    tile.slot = index
    local boxW, boxH = w - 8, h - TEXT_H - 8
    local box = CreateFrame("Frame", nil, tile)
    box:SetSize(boxW, boxH)
    box:SetPoint("TOPLEFT", tile, "TOPLEFT", 4, -4)
    AV.Checkerboard(box, boxW, boxH)
    -- Black backing for art made for Add blend, so its glow shows.
    local dark = box:CreateTexture(nil, "BACKGROUND", nil, 2)
    dark:SetColorTexture(0, 0, 0, 1)
    dark:SetAllPoints(box)
    dark:Hide()
    tile.addBacking = dark
    tile.box, tile.boxW, tile.boxH = box, boxW, boxH
    local pic = box:CreateTexture(nil, "ARTWORK")
    pic:SetPoint("CENTER", box, "CENTER", 0, 0)
    tile.picture = pic
    -- The star sits on the picture box, so it draws above the picture.
    local star = AV.UI.FavoriteStar(box, 14)
    star:SetPoint("TOPRIGHT", box, "TOPRIGHT", -2, -2)
    tile.star = star
    -- The gold gem of a treasure sits at the other corner.
    local gem = AV.UI.TreasureGem(box, 12)
    gem:SetPoint("TOPLEFT", box, "TOPLEFT", 3, -3)
    tile.gem = gem
    tile.name = UI.Text(tile, "", "GameFontHighlightSmall")
    tile.name:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -3)
    tile.name:SetWordWrap(false)
    tile.info = UI.Text(tile, "", "GameFontHighlightSmall", UI.MUTED)
    tile.info:SetPoint("TOPLEFT", tile.name, "BOTTOMLEFT", 0, -2)
    tile.info:SetWordWrap(false)
    tile:SetScript("OnClick", function(self)
        if self.item then grid:Choose(self.item, self.itemIndex) end
    end)
    tile:SetScript("OnDoubleClick", function(self)
        if self.item and grid.onDoubleClick then grid.onDoubleClick(self.item, self.itemIndex) end
    end)
    tile:SetScript("OnEnter", function(self)
        if self.item and not self.selected then pcall(self.SetBackdropBorderColor, self, UI.HoverColor()) end
    end)
    tile:SetScript("OnLeave", function(self) grid:PaintTile(self) end)
    tile:Hide()
    return tile
end

-- Builds a grid on parent. opts: width, height (the whole grid with its
-- page bar), columns (default 4), rows (default: as many as fit),
-- onSelect(item, index), onDoubleClick(item, index), isFavorite(item).
-- Returns the grid; grid.frame is placed by the caller.
function AV.NewTextureGrid(parent, opts)
    opts = opts or {}
    local UI = NS.UI
    local width, height = opts.width or 372, opts.height or 490
    local columns = math.max(1, opts.columns or 4)
    local tileW = math.floor((width - GAP * (columns - 1)) / columns)
    local tileH = opts.tileHeight or (math.floor((tileW - 8) * 0.8) + TEXT_H + 8)
    local rows = opts.rows or math.max(1, math.floor((height - PAGE_BAR_H - 4 + GAP) / (tileH + GAP)))
    local grid = setmetatable({
        columns = columns, rows = rows, perPage = columns * rows, page = 1,
        tileW = tileW, tileH = tileH, tiles = {}, source = {},
        onSelect = opts.onSelect, onDoubleClick = opts.onDoubleClick, isFavorite = opts.isFavorite,
    }, Grid)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetSize(width, height)
    frame:EnableMouseWheel(true)
    frame:SetScript("OnMouseWheel", function(_, delta)
        if delta > 0 then grid:PrevPage() else grid:NextPage() end
    end)
    grid.frame = frame
    for i = 1, grid.perPage do
        local tile = BuildTile(grid, i, tileW, tileH)
        local r, c = math.floor((i - 1) / columns), (i - 1) % columns
        tile:SetPoint("TOPLEFT", frame, "TOPLEFT", c * (tileW + GAP), -r * (tileH + GAP))
        grid.tiles[i] = tile
    end

    -- Page bar: Prev, "Page 2 of 14 · 213 found", Next.
    local prev = UI.Button(frame, 28, 20, "<")
    prev:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
    prev:SetScript("OnClick", function() grid:PrevPage() end)
    local nxt = UI.Button(frame, 28, 20, ">")
    nxt:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
    nxt:SetScript("OnClick", function() grid:NextPage() end)
    local pageText = UI.Text(frame, "", nil, UI.LABEL, width - 70, "CENTER")
    pageText:SetPoint("BOTTOM", frame, "BOTTOM", 0, 4)
    grid.prevButton, grid.nextButton, grid.pageText = prev, nxt, pageText
    local empty = UI.Text(frame, "Nothing matches. Clear the search or pick another category.", nil, UI.MUTED, width - 40, "CENTER")
    empty:SetPoint("TOP", frame, "TOP", 0, -60)
    empty:Hide()
    grid.emptyText = empty
    grid:Draw()
    return grid
end

-- Returns how many items the grid holds.
function Grid:Count()
    local s = self.source
    if type(s.Get) == "function" then
        if type(s.Count) == "function" then return s:Count() end
        return s.count or 0
    end
    return #s
end

-- Returns item i of the source.
function Grid:Item(i)
    local s = self.source
    if type(s.Get) == "function" then return s:Get(i) end
    return s[i]
end

-- Returns the number of pages (at least 1).
function Grid:PageCount()
    return math.max(1, math.ceil(self:Count() / self.perPage))
end

-- Returns the page shown.
function Grid:GetPage() return self.page end

-- Shows page n (kept inside the pages there are).
function Grid:SetPage(n)
    self.page = math.max(1, math.min(self:PageCount(), math.floor(tonumber(n) or 1)))
    self:Draw()
end

function Grid:NextPage() self:SetPage(self.page + 1) end
function Grid:PrevPage() self:SetPage(self.page - 1) end

-- Shows a new list of items (a plain list, or a source with Get(i) and
-- count or Count()). The grid goes to page 1 unless keepPage is set and
-- that page still exists.
function Grid:SetItems(source, keepPage)
    self.source = source or {}
    if not keepPage then self.page = 1 end
    self:SetPage(self.page)
end

-- Returns true when two items name the same texture or atlas (and, for
-- pieces of one sheet, the same piece).
local function Same(a, b)
    return a ~= nil and b ~= nil and a.kind == b.kind and tostring(a.value) == tostring(b.value)
        and AV.SameArtCrop(a.crop, b.crop)
end

-- Marks item as chosen (by kind and value, so it stays chosen across
-- pages and new lists). nil clears the choice.
function Grid:SetSelected(item)
    self.selected = item
    for _, tile in ipairs(self.tiles) do self:PaintTile(tile) end
end

function Grid:GetSelected() return self.selected end

-- Chooses item i: shows its page, marks it and runs onSelect.
function Grid:SelectIndex(i)
    local item = self:Item(i)
    if not item then return end
    self:SetPage(math.floor((i - 1) / self.perPage) + 1)
    self:Choose(item, i)
end

-- Marks a clicked item and runs onSelect.
function Grid:Choose(item, index)
    self:SetSelected(item)
    if self.onSelect then self.onSelect(item, index) end
end

-- Returns true when the item is a favorite.
function Grid:IsFavorite(item)
    if item.favorite then return true end
    if self.isFavorite then return self.isFavorite(item) and true or false end
    return AV.IsFavoriteArt(item.kind, item.value, item.crop)
end

-- Returns true when the item is a treasure (tier 1 of the art list).
function Grid:IsTreasure(item)
    local tier = AV.ArtItemInfo and AV.ArtItemInfo(item) or tonumber(item.tier)
    return tier == 1
end

-- Draws a tile's border: gold when chosen.
function Grid:PaintTile(tile)
    local UI = NS.UI
    tile.selected = tile.item ~= nil and Same(tile.item, self.selected)
    if tile.selected then
        UI.Flat(tile, UI.SELECTED_BG, { UI.GOLD[1], UI.GOLD[2], UI.GOLD[3], 1 })
    else
        UI.Flat(tile, UI.ROW_BG, UI.ROW_BORDER)
    end
end

-- Fills one tile with item (number index in the source), or hides it.
function Grid:FillTile(tile, item, index)
    tile.item, tile.itemIndex = item, index
    if not item then
        tile:Hide()
        return
    end
    local w, h = AV.ArtItemSize(item)
    tile.picture:SetSize(AV.FitInside(w, h, tile.boxW - 4, tile.boxH - 4))
    tile.shown = AV.ShowArtItem(tile.picture, item)
    if tile.addBacking then tile.addBacking:SetShown(item.blend == "ADD") end
    tile.star:SetShown(self:IsFavorite(item))
    tile.gem:SetShown(self:IsTreasure(item))
    AV.FitArtText(tile.name, AV.EntryDisplayName and AV.EntryDisplayName({ name = item.name or tostring(item.value), nameLower = item.nameLower })
        or item.name or tostring(item.value), self.tileW - 8)
    -- In developer mode a picture tagged for removal has a red name, one
    -- flagged as needing revision a gold one.
    local dev = AV.DevMode and AV.DevMode()
    if dev and item.devRemove then
        tile.name:SetTextColor(1, 0.4, 0.4)
    elseif dev and item.devRevise then
        tile.name:SetTextColor(1, 0.82, 0.3)
    else
        tile.name:SetTextColor(1, 1, 1)
    end
    AV.FitArtText(tile.info, AV.ArtTileInfo(item), self.tileW - 8)
    self:PaintTile(tile)
    tile:Show()
end

-- Redraws the page shown: tiles, stars, the chosen tile and the page bar.
function Grid:Draw()
    local count = self:Count()
    local first = (self.page - 1) * self.perPage
    for i, tile in ipairs(self.tiles) do
        local index = first + i
        self:FillTile(tile, index <= count and self:Item(index) or nil, index)
    end
    local pages = self:PageCount()
    self.pageText:SetText(string.format("Page %d of %d \194\183 %d found", self.page, pages, count))
    self.prevButton:SetEnabled(self.page > 1)
    self.nextButton:SetEnabled(self.page < pages)
    self.emptyText:SetShown(count == 0)
end

-- Redraws the page shown (after favorites change, for example).
function Grid:Refresh()
    self:Draw()
end
