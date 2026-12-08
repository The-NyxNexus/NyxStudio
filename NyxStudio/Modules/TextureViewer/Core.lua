-- NyxStudio/Modules/TextureViewer/Core.lua
-- Last updated: November 1, 2026 1:19am Pacific
--
-- The Texture Viewer's logic, kept apart from its tab: what the Browse
-- page lists for a set of filters (kind, category, expansion, shape,
-- Treasures, theme and search text) with a count per category, the
-- theme choices, the details lines of a picked texture, and the tool's
-- saved settings (NyxStudioViewerDB.textureViewer, see
-- Shared/Viewers.lua). The favorites list and "Use for" are the
-- viewers' shared part (NS:Module("viewer")).
--
-- What Browse lists: when the NyxStudio_Index addon has the art list
-- (NyxStudioIndex_Art: interface art, spell textures and atlases with
-- sizes, categories, expansions, tiers and themes), the player's
-- favorites, then the art list best tier first, then the built-in
-- texture presets. Otherwise the texture presets and favorites, then the
-- older spell texture and atlas lists, where an atlas's size comes from
-- the game and a texture's size is not known.

local ADDON_NAME, NS = ...
local AV = NS.AV
local X = NS:Module("textureviewer")
local V = NS:Module("viewer")

-- The favorites the Texture Viewer's Favorites sub-tab lists.
X.FAVORITE_TYPES = { texture = true, flipbook = true }

-- The kind chips of the Browse page.
X.KIND_CHOICES = {
    { value = "TEXTURE", text = "Textures" },
    { value = "ATLAS", text = "Atlases" },
    { value = "ALL", text = "All" },
}

-- The shape filter.
X.SHAPE_CHOICES = {
    { value = "ANY", text = "Any" },
    { value = "wide", text = "Wide" },
    { value = "tall", text = "Tall" },
    { value = "square", text = "Square" },
}

-- Returns the Texture Viewer's saved settings.
function X.Settings()
    return V.Settings("textureviewer")
end

--------------------------------------------------------------------------
-- Browse lists
--------------------------------------------------------------------------

-- Returns true when item passes every filter but the category. filters:
-- kind ("TEXTURE", "ATLAS" or nil for both), expansion (a code), shape
-- ("wide", "tall", "square") and query (lower case).
local function Passes(item, filters)
    if filters.kind and item.kind ~= filters.kind then return false end
    if filters.expansion and item.expansion ~= filters.expansion then return false end
    if filters.shape and AV.ArtShape(AV.ArtItemSize(item)) ~= filters.shape then return false end
    local q = filters.query
    if q and q ~= "" then
        local name = item.nameLower or tostring(item.name or ""):lower()
        if not name:find(q, 1, true) and not tostring(item.value):lower():find(q, 1, true) then return false end
    end
    return true
end

-- Filters plain lists of items: returns the matching items (in the
-- category when filters.category is set) and adds every match's
-- category to counts.
local function FilterLists(lists, filters, counts)
    local out = {}
    for _, list in ipairs(lists) do
        for _, item in ipairs(list) do
            if (item.kind == "TEXTURE" or item.kind == "ATLAS") and Passes(item, filters) then
                local category = item.category or "Other"
                counts[category] = (counts[category] or 0) + 1
                counts.all = counts.all + 1
                if not filters.category or filters.category == category then out[#out + 1] = item end
            end
        end
    end
    return out
end

-- Joins a plain list and a source with Get(i) into one source.
local function Join(first, second)
    local n1 = #first
    return {
        count = n1 + (second and second:Count() or 0),
        Get = function(_, i)
            if i <= n1 then return first[i] end
            return second and second:Get(i - n1) or nil
        end,
    }
end

-- Turns Browse choices into filters: kindChip ("ALL" means both kinds),
-- category, expansion ("ALL" or nil means any), shape ("ANY" or nil
-- means any), treasures (true keeps tier 1 only), theme ("ALL" or nil
-- means any) and query.
function X.MakeFilters(choices)
    choices = choices or {}
    local q = tostring(choices.query or ""):gsub("^%s+", ""):gsub("%s+$", ""):lower()
    return {
        kind = (choices.kindChip == "TEXTURE" or choices.kindChip == "ATLAS") and choices.kindChip or nil,
        category = choices.category,
        expansion = (choices.expansion and choices.expansion ~= "ALL") and choices.expansion or nil,
        shape = (choices.shape and choices.shape ~= "ANY") and choices.shape or nil,
        tier = choices.treasures and 1 or nil,
        theme = (choices.theme and choices.theme ~= "ALL" and choices.theme ~= "") and choices.theme or nil,
        query = q ~= "" and q or nil,
    }
end

-- Returns what Browse lists for the given choices (see X.MakeFilters):
-- a source for AV.NewTextureGrid (count and Get(i)), the counts per
-- category of everything that passes the other filters (counts.all their
-- sum) and an info table: info.art is true when the game's art comes from
-- the art list (which also offers Treasures, themes and expansions),
-- info.hasExpansions when expansions can be filtered, info.sourceLine
-- names where the lists come from. With the art list, the player's
-- favorites come first, then the art list best tier first, then the
-- built-in presets.
function X.Browse(choices)
    local filters = X.MakeFilters(choices)
    local source, counts = AV.ArtBrowseSource(filters)
    if source then
        counts.noSize = nil
        return source, counts, { art = true, hasExpansions = true, sourceLine = AV.IndexSourceLine("art") }
    end
    local info = { art = false, hasExpansions = false }
    counts = { all = 0 }
    -- Treasures and themes come only with the art list.
    filters.tier, filters.theme = nil, nil
    local lists = { AV.ArtPresets }
    local index = AV.FullIndexAvailable and AV.FullIndexAvailable()
    if index then
        lists[#lists + 1] = AV.GetFullSpellTextureList()
        lists[#lists + 1] = AV.GetFullAtlasList()
        info.sourceLine = AV.IndexSourceLine("textures") .. ". " .. AV.IndexSourceLine("atlases") .. ". Texture sizes are not known yet."
    else
        info.sourceLine = "Built-in list only: the NyxStudio_Index addon is not loaded."
    end
    return Join(FilterLists(lists, filters, counts), nil), counts, info
end

-- Sets choices.theme and choices.expansion back to All (nil) when the art
-- list has no such theme or expansion. Returns true when one was changed.
function X.DropUnknownChoices(choices)
    local changed = false
    local theme = choices.theme
    if theme and theme ~= "ALL" then
        local known = false
        local art = AV.GetArtList and AV.GetArtList() or nil
        for _, t in ipairs(art and art:ThemeCounts() or {}) do
            if t.name == theme then known = true break end
        end
        if not known then choices.theme, changed = nil, true end
    end
    local exp = choices.expansion
    if exp and exp ~= "ALL" and not AV.IsArtExpansionCode(exp) then
        choices.expansion, changed = nil, true
    end
    return changed
end

-- Returns the theme choices: "All themes" first, then every theme of the
-- art list with how many pictures carry it ("Fel (12)"), most common
-- first. Only "All themes" without the art list.
function X.ThemeChoices()
    local out = { { value = "ALL", text = "All themes" } }
    local art = AV.GetArtList and AV.GetArtList() or nil
    for _, t in ipairs(art and art:ThemeCounts() or {}) do
        out[#out + 1] = { value = t.name, text = t.name .. " (" .. t.count .. ")" }
    end
    return out
end

-- Returns the category rows for Browse: { category = nil, text = "All",
-- count } first, then one { category, text, count } per category with
-- matches: the art list's own order first, then the rest A to Z.
function X.CategoryRows(counts)
    local rows = { { category = nil, text = "All", count = counts.all or 0 } }
    local seen = {}
    for _, c in ipairs(AV.ArtCategoryOrder and AV.ArtCategoryOrder() or {}) do
        if (counts[c] or 0) > 0 then
            rows[#rows + 1] = { category = c, text = c, count = counts[c] }
            seen[c] = true
        end
    end
    local rest = {}
    for c, n in pairs(counts) do
        if c ~= "all" and not seen[c] and n > 0 then rest[#rest + 1] = c end
    end
    table.sort(rest)
    for _, c in ipairs(rest) do rows[#rows + 1] = { category = c, text = c, count = counts[c] } end
    return rows
end

-- Returns the expansion choices: "All" then Warlords of Draenor to
-- Midnight.
function X.ExpansionChoices()
    local out = { { value = "ALL", text = "All expansions" } }
    for _, code in ipairs(AV.ART_EXPANSION_ORDER) do
        out[#out + 1] = { value = code, text = AV.ArtExpansionName(code) }
    end
    return out
end

--------------------------------------------------------------------------
-- Details
--------------------------------------------------------------------------

-- Returns the details of a picked item as plain lines: name, what it is
-- ("Texture 130926" or "Atlas UF-Chi-WindFX"), size ("512 x 256 · wide
-- 2:1", or "Size unknown, shown square"), expansion, category, path
-- (nil when not known), tier ("Treasure", "Good", "Building block", or
-- nil when not rated) and themes ("Themes: Fel, Frost", or nil when it
-- has none).
function X.Details(item)
    local w, h = AV.ArtItemSize(item)
    local size = w and AV.ArtSizeText(w, h) or "Size unknown, shown square"
    local exp = item.expansion
    local path
    local name = tostring(item.name or item.value)
    if name:find("/", 1, true) then path = name end
    local tier, themes = AV.ArtItemInfo(item)
    local tags = AV.ArtThemeList(themes)
    return {
        name = AV.EntryDisplayName(item),
        kind = (item.kind == "ATLAS" and "Atlas " or "Texture ") .. tostring(item.value),
        size = size,
        expansion = (type(exp) == "string" and exp ~= "") and ("Expansion: " .. AV.ArtExpansionName(exp)) or "Expansion: not known",
        category = "Category: " .. tostring(item.category or "Other"),
        path = path,
        tier = AV.ART_TIER_WORDS[tier],
        themes = #tags > 0 and ("Themes: " .. table.concat(tags, ", ")) or nil,
    }
end
