-- NyxStudio/Shared/FullIndex.lua
-- Last updated: November 19, 2026 6:17pm Pacific
--
-- Turns the raw data strings of the NyxStudio_Index companion addon
-- (NyxStudioIndex_Models from ModelIndexData.lua,
-- NyxStudioIndex_SpellTextures from TextureIndexData.lua,
-- NyxStudioIndex_Atlases from AtlasIndexData.lua and NyxStudioIndex_Art
-- from ArtIndexData.lua) into lists with the
-- entry shape Catalogue.lua browses, so the full-game index is one more
-- list the catalogue can search. The catalogue offers every model of the
-- index except creatures, characters and armor shaped to a character
-- (AV.GetFullGameModelList, which searches the raw string itself); every
-- model of the index stays safe to load (AV.IsIndexModelFileID looks an
-- ID up in the raw model string, with no list built). Each list is built
-- the first time it is asked for, not at login, and reused after that. Entries are
-- kept small: the fields every entry of a list shares (kind, and the
-- category where it is the same for all) come from one shared metatable,
-- and a path that is already lower case is its own nameLower (Lua keeps
-- one copy of equal strings). The art list (AV.GetArtList) is searched
-- in its string, best tier first, with its tiers and themes, and
-- AV.ArtBrowseSource joins it with the player's favorites and the
-- built-in presets for the Texture Viewer and the art picker.

local ADDON_NAME, NS = ...
NS.AV = NS.AV or {}
local AV = NS.AV

--------------------------------------------------------------------------
-- Parsing
-- Plain functions that take the data as an argument, so they work on a
-- small sample string as well as on the full data.
--------------------------------------------------------------------------

-- One shared metatable per kind: an entry reads its kind from it.
local kindMeta = {}
local function KindMeta(kind)
    local mt = kindMeta[kind]
    if not mt then
        mt = { __index = { kind = kind } }
        kindMeta[kind] = mt
    end
    return mt
end

-- Makes an index entry { name, nameLower, category, id or value } whose
-- kind comes from the kind's shared metatable. valueField "id" stores
-- rawID as a number in entry.id; any other valueField stores it as a
-- string in entry.value.
local function MakeEntry(path, rawID, kind, valueField, category)
    local entry = { name = path, nameLower = path:lower(), category = category }
    if valueField == "id" then
        entry.id = tonumber(rawID)
    else
        entry.value = rawID
    end
    return setmetatable(entry, KindMeta(kind))
end

-- Turns one "id;path" line into a catalogue entry { name, nameLower,
-- category, kind, id or value }, or returns nil when the line does not
-- have that shape. valueField "id" stores the ID as a number in entry.id;
-- any other valueField stores it as a string in entry.value.
-- categoryFn(path) supplies the category; without it the category is
-- "Other".
function AV.ParseFullIndexLine(line, kind, valueField, categoryFn)
    local id, path = line:match("^(%d+);(.+)$")
    if not id or not path then return nil end
    return MakeEntry(path, id, kind, valueField, categoryFn and categoryFn(path) or "Other")
end

-- Splits a block of "id;path" lines into a list of entries. A line that
-- does not match the expected shape is skipped, so one bad line cannot
-- break the whole index.
function AV.ParseFullIndexBlob(blob, kind, valueField, categoryFn)
    local list = {}
    for line in blob:gmatch("[^\r\n]+") do
        local entry = AV.ParseFullIndexLine(line, kind, valueField, categoryFn)
        if entry then table.insert(list, entry) end
    end
    return list
end

--------------------------------------------------------------------------
-- Cached lists
-- The functions Catalogue.lua and ModelAssets.lua call to read the full
-- index. Each list is built on first use and reused afterwards.
--------------------------------------------------------------------------

-- The index data lives in the companion addon NyxStudio_Index, which the
-- game loads only when asked. AV.FullIndexAvailable() asks for it the
-- first time it is called and returns true when both data strings are
-- loaded. In combat it does not ask and returns false. An attempt before
-- the player is logged in that fails is not final, since the game may not
-- load an addon that early; the next call asks again. When it returns false, Catalogue.lua goes back to the
-- built-in list.
-- A failed attempt is tried again, at most once every AV.INDEX_RETRY
-- seconds: after a /reload the game sometimes refuses the first load
-- (seen in game November 18, 2026), and giving up then left every model
-- from the game list refused for the whole session.
AV.INDEX_RETRY = 5
local loadTried = false
local lastLoadTry
function AV.FullIndexAvailable()
    if type(NyxStudioIndex_Models) ~= "string" then
        -- Loading the index takes a moment, so it waits for the end of
        -- combat (Catalogue.lua asks again then).
        if type(InCombatLockdown) == "function" and InCombatLockdown() then return false end
        local now = type(GetTime) == "function" and GetTime() or 0
        if not lastLoadTry or now - lastLoadTry >= AV.INDEX_RETRY then
            lastLoadTry = now
            if C_AddOns and C_AddOns.LoadAddOn then
                pcall(C_AddOns.LoadAddOn, "NyxStudio_Index")
            end
            local early = type(IsLoggedIn) == "function" and not IsLoggedIn()
            loadTried = type(NyxStudioIndex_Models) == "string" or not early
        end
    end
    return type(NyxStudioIndex_Models) == "string" and type(NyxStudioIndex_SpellTextures) == "string"
end

-- Returns true when the index data is loaded or the companion addon is
-- installed and can be loaded, without loading it. When the game cannot
-- say, it returns true, and AV.FullIndexAvailable gives the final answer
-- when a search asks for the data.
function AV.FullIndexInstalled()
    if type(NyxStudioIndex_Models) == "string" then return true end
    if loadTried then return false end
    if C_AddOns and type(C_AddOns.GetAddOnInfo) == "function" then
        local ok, name, _, _, loadable, reason = pcall(C_AddOns.GetAddOnInfo, "NyxStudio_Index")
        if ok then
            if not name then return false end
            if reason == "MISSING" or reason == "DISABLED" then return false end
            return loadable ~= false or reason == "DEMAND_LOADED"
        end
    end
    return true
end

local cachedGameModelList, cachedTextureList, cachedAtlasList

-- Folders NyxStudio never offers models from, matched at any depth: the
-- creature and character models, and armor shaped to a character's body
-- (helmets made for each race and body type, and body armor sets), which
-- only look right worn by a character.
local CHARACTER_FOLDERS = {
    "/creature/", "/character/",
    "/item/objectcomponents/head/",
    "/item/objectcomponents/collections/", "/item/objectcomponents/collection/",
}

-- Returns true for a creature or character model, or armor shaped to a
-- character's body (see CHARACTER_FOLDERS), which NyxStudio never offers.
function AV.IsCharacterModelPath(path)
    if type(path) ~= "string" then return false end
    local lower = "/" .. path:lower()
    for _, folder in ipairs(CHARACTER_FOLDERS) do
        if lower:find(folder, 1, true) then return true end
    end
    return false
end

-- Results of AV.IsIndexModelFileID, by ID, so each ID is looked up once.
local indexModelChecked = {}

-- Returns true when the model index holds a model with file ID id. The
-- raw model string is searched for the line "<id>;" (it stays loaded
-- anyway), so no list of the index's 134,000 models is ever built.
-- Loads the index when needed; false when it cannot be loaded.
function AV.IsIndexModelFileID(id)
    if type(id) ~= "number" then return false end
    local known = indexModelChecked[id]
    if known ~= nil then return known end
    if not AV.FullIndexAvailable() then return false end
    local blob = NyxStudioIndex_Models
    local line = string.format("%d;", id)
    local found = blob:sub(1, #line) == line or blob:find("\n" .. line, 1, true) ~= nil
    indexModelChecked[id] = found
    return found
end

--------------------------------------------------------------------------
-- Game model list
-- The model search reads the raw model string itself, so the list
-- costs almost no memory: only the rows a search shows become entries.
-- It is one searchable list with no categories. AV.GetFullGameModelList
-- returns one list object with count (models offered), Search(query,
-- opts) and Each(fn).
--------------------------------------------------------------------------

-- An entry keeps only { path, id }; its name, nameLower, id and kind are
-- read through this shared metatable.
local gameModelMeta = {
    __index = function(entry, key)
        if key == "name" or key == "nameLower" then return rawget(entry, 1) end
        if key == "id" then return rawget(entry, 2) end
        if key == "kind" then return "FILEID" end
    end,
}

-- Returns true when an index path (already lower case) is in one of
-- CHARACTER_FOLDERS, without making new strings, for the searches that
-- read thousands of lines.
local function IsHiddenIndexPath(path)
    for _, folder in ipairs(CHARACTER_FOLDERS) do
        local name = folder:sub(2)
        local at = path:find(name, 1, true)
        while at do
            if at == 1 or path:byte(at - 1) == 47 then return true end
            at = path:find(name, at + 1, true)
        end
    end
    return false
end

-- Returns the entry for one index line, or nil when the model is not
-- offered.
local function GameModelEntry(id, path)
    if IsHiddenIndexPath(path) then return nil end
    return setmetatable({ path, tonumber(id) }, gameModelMeta)
end

local GameModelList = {}
GameModelList.__index = GameModelList

-- Calls fn(entry) for every offered model, in file ID order.
function GameModelList:Each(fn)
    for id, path in NyxStudioIndex_Models:gmatch("(%d+);([^\r\n]+)") do
        local entry = GameModelEntry(id, path)
        if entry then fn(entry) end
    end
end

-- Most rows a search keeps, and most index lines one search reads before
-- it stops, so a common query never holds the game up.
local SEARCH_ROWS = 300
local SEARCH_MAX_LINES = 20000

-- Returns the offered models whose path holds query, in file ID order,
-- the number found, and true when there are more than that (the search
-- stops once it has opts.maxResults rows, at most SEARCH_ROWS, and one
-- more match, or after SEARCH_MAX_LINES lines). An empty query finds
-- nothing. Only a returned row becomes an entry.
function GameModelList:Search(query, opts)
    local maxResults = math.min(opts and opts.maxResults or SEARCH_ROWS, SEARCH_ROWS)
    local q = (query or ""):lower()
    if q == "" then return {}, 0, false end
    local blob = NyxStudioIndex_Models
    -- The string is searched for the query and only the lines it turns up
    -- in are read.
    local results, more, read = {}, false, 0
    local pos, len = 1, #blob
    while true do
        local s = blob:find(q, pos, true)
        if not s then break end
        read = read + 1
        if read > SEARCH_MAX_LINES then more = true break end
        local lineStart = s
        while lineStart > 1 and blob:byte(lineStart - 1) ~= 10 do lineStart = lineStart - 1 end
        local lineEnd = (blob:find("\n", s, true) or (len + 1)) - 1
        local id, path = blob:sub(lineStart, lineEnd):match("^(%d+);([^\r]+)")
        if path and path:find(q, 1, true) and not IsHiddenIndexPath(path) then
            if #results >= maxResults then more = true break end
            results[#results + 1] = setmetatable({ path, tonumber(id) }, gameModelMeta)
        end
        pos = lineEnd + 2
    end
    return results, #results, more
end

-- Returns the game model list (see the section above; sourceKind
-- "models" names where it comes from). It is made once,
-- with one pass over the string to count the models offered. Returns an
-- empty list when the model data is not loaded.
function AV.GetFullGameModelList()
    if not cachedGameModelList then
        if not AV.FullIndexAvailable() then
            -- No data to search.
            return {}
        end
        local list = setmetatable({ count = 0, sourceKind = "models" }, GameModelList)
        for _, path in NyxStudioIndex_Models:gmatch("(%d+);([^\r\n]+)") do
            if not IsHiddenIndexPath(path) then list.count = list.count + 1 end
        end
        cachedGameModelList = list
    end
    return cachedGameModelList
end

--------------------------------------------------------------------------
-- Where each list comes from
-- NyxStudio_Index sets NyxStudioIndex_Info: modelsUpdated,
-- texturesUpdated, atlasesUpdated and artUpdated, each a plain date such as
-- "Aug 2026".
--------------------------------------------------------------------------

-- The source of each list, by list kind.
local LIST_SOURCES = {
    models = { "Model list", "community listfile", "modelsUpdated" },
    textures = { "Texture list", "community listfile", "texturesUpdated" },
    atlases = { "Atlas list", "Blizzard UI data", "atlasesUpdated" },
    art = { "Art list", "game export", "artUpdated" },
}

-- Returns the line that names where a list comes from, such as "Model
-- list: community listfile, updated Aug 2026" (listKind "models",
-- "textures", "atlases" or "art"). The date is left out while the index is not
-- loaded.
function AV.IndexSourceLine(listKind)
    local src = LIST_SOURCES[listKind]
    if not src then return "" end
    local info = type(NyxStudioIndex_Info) == "table" and NyxStudioIndex_Info or nil
    local date = info and info[src[3]]
    if type(date) == "string" and date ~= "" then
        return src[1] .. ": " .. src[2] .. ", updated " .. date
    end
    return src[1] .. ": " .. src[2]
end

-- Returns the list of every spell effect texture in the index: kind
-- "TEXTURE", ID stored as a string in value, category "Spell VFX
-- Texture". Returns an empty list when the texture data is not loaded.
function AV.GetFullSpellTextureList()
    if not cachedTextureList then
        if not AV.FullIndexAvailable() then
            -- No data to parse.
            return {}
        end
        cachedTextureList = AV.ParseFullIndexBlob(NyxStudioIndex_SpellTextures, "TEXTURE", "value",
            function() return "Spell VFX Texture" end)
        cachedTextureList.sourceKind = "textures"
    end
    return cachedTextureList
end

-- The category every game atlas is listed under.
AV.GAME_ATLAS_CATEGORY = "Game atlas"

-- The shared metatable of every game atlas entry: kind "ATLAS", category
-- "Game atlas", and the value is the entry's own name.
local atlasMeta = {
    __index = function(entry, key)
        if key == "value" then return rawget(entry, "name") end
        if key == "kind" then return "ATLAS" end
        if key == "category" then return AV.GAME_ATLAS_CATEGORY end
    end,
}

-- Turns a block of atlas names, one a line, into a list of entries
-- { name, nameLower, category, kind = "ATLAS", value = name } (the last
-- three from the shared metatable). Blank lines are skipped.
function AV.ParseAtlasIndexBlob(blob)
    local list = {}
    for line in (blob or ""):gmatch("[^\r\n]+") do
        if line:find("%S") then
            list[#list + 1] = setmetatable({ name = line, nameLower = line:lower() }, atlasMeta)
        end
    end
    return list
end

-- Returns the list of every atlas in the index. Returns an empty list
-- when the index is not loaded or holds no atlas data.
function AV.GetFullAtlasList()
    if not cachedAtlasList then
        if not AV.FullIndexAvailable() or type(NyxStudioIndex_Atlases) ~= "string" then
            -- No data to parse.
            return {}
        end
        cachedAtlasList = AV.ParseAtlasIndexBlob(NyxStudioIndex_Atlases)
        cachedAtlasList.sourceKind = "atlases"
    end
    return cachedAtlasList
end

-- Returns the list the atlas browsers show: the atlas entries of
-- AV.ArtPresets (built-in presets and the player's favorites) first,
-- then every game atlas from the index that is not already among them.
-- The list is built again only when the atlas presets or the index
-- change; otherwise the same list is returned.
local atlasBrowseList, atlasBrowseKey
function AV.GetAtlasBrowseList()
    local presets = {}
    for _, p in ipairs(AV.ArtPresets or {}) do
        if p.kind == "ATLAS" and p.value then presets[#presets + 1] = p end
    end
    local full = AV.GetFullAtlasList()
    local keyParts = { tostring(#full) }
    for _, p in ipairs(presets) do keyParts[#keyParts + 1] = tostring(p.name) .. "=" .. tostring(p.value) end
    local key = table.concat(keyParts, "\n")
    if atlasBrowseList and key == atlasBrowseKey then return atlasBrowseList end
    local list, seen = {}, {}
    for _, p in ipairs(presets) do
        if not seen[p.value] then
            seen[p.value] = true
            list[#list + 1] = p
        end
    end
    for _, e in ipairs(full) do
        if not seen[e.value] then list[#list + 1] = e end
    end
    -- The source line names the game's atlas data once the index is in.
    list.sourceKind = #full > 0 and "atlases" or nil
    atlasBrowseList, atlasBrowseKey = list, key
    return list
end

--------------------------------------------------------------------------
-- Art list
-- NyxStudioIndex_Art (ArtIndexData.lua) is one long string, one texture
-- or atlas a line:
-- "kind;value;category;expansion;name;width;height;tier;themes".
-- kind is T (value is a file ID) or A (value is an atlas name);
-- expansion is a short code (NyxStudioIndex_ArtExpansions gives its
-- name); width and height are pixels; tier is 1 (a treasure), 2 (good
-- themed art), 3 (a plain building block) or 0 (not rated); themes is a
-- comma list of tags such as "Fel,Frost", maybe empty. A texture line
-- can end with a tenth field, its crop: "left,right,top,bottom" as
-- fractions of the file, for a piece cut out of a sheet (its width and
-- height are then the piece's own). Shorter lines
-- are read too: without tier and themes (7 fields, tier 0), and without
-- the sizes as well (5 fields).
-- The list is searched in the string itself: it keeps one number per
-- line (where the line starts, in best-first order), a search keeps
-- only the positions of the matching lines, and a line becomes an entry
-- only when it is shown.
--------------------------------------------------------------------------

local ART_KINDS = { T = "TEXTURE", A = "ATLAS" }
local ART_KIND_BYTES = { TEXTURE = 84, ATLAS = 65 }

-- The words for each tier in the details panel.
AV.ART_TIER_WORDS = { [1] = "Treasure", [2] = "Good", [3] = "Building block" }

-- Where each tier sorts: treasures first, then good art, then building
-- blocks, then art that is not rated.
local TIER_RANK = { [1] = 1, [2] = 2, [3] = 3 }
local UNRATED_RANK = 4
local function TierRank(tier) return TIER_RANK[tier] or UNRATED_RANK end

-- Expansion codes in game order, from before Warlords of Draenor to
-- Midnight, as the art list writes them (the expansion filter offers
-- these), and their names when the data file does not give one.
AV.ART_EXPANSION_ORDER = { "PRE", "WOD", "LEG", "BFA", "SL", "DF", "TWW", "MID" }
local EXPANSION_NAMES = {
    PRE = "Before Warlords of Draenor", MOP = "Mists of Pandaria",
    WOD = "Warlords of Draenor", LEG = "Legion", BFA = "Battle for Azeroth",
    SL = "Shadowlands", DF = "Dragonflight", TWW = "The War Within", MID = "Midnight",
}

-- Older spellings of expansion codes and the code the art list uses.
local EXPANSION_OLD_CODES = { LEGION = "LEG", MN = "MID" }

-- Returns the art list's spelling of an expansion code ("MN" gives "MID");
-- other values come back as they are.
function AV.ArtExpansionCode(code)
    return EXPANSION_OLD_CODES[code] or code
end

-- Returns true when code is one the expansion filter offers.
function AV.IsArtExpansionCode(code)
    for _, c in ipairs(AV.ART_EXPANSION_ORDER) do
        if c == code then return true end
    end
    return false
end

-- Returns the name of an expansion code ("MID" is "Midnight"), or the code
-- itself when it is not known.
function AV.ArtExpansionName(code)
    local names = type(NyxStudioIndex_ArtExpansions) == "table" and NyxStudioIndex_ArtExpansions or nil
    code = AV.ArtExpansionCode(code)
    return (names and names[code]) or EXPANSION_NAMES[code] or code
end

-- Returns the tags of a comma list ("Fel, Frost" gives { "Fel", "Frost" }),
-- trimmed, with empty ones left out. A table is returned as it is.
function AV.ArtThemeList(themes)
    if type(themes) == "table" then return themes end
    local out = {}
    for tag in tostring(themes or ""):gmatch("[^,]+") do
        tag = tag:gsub("^%s+", ""):gsub("%s+$", "")
        if tag ~= "" then out[#out + 1] = tag end
    end
    return out
end

-- Returns true when the comma list themes holds the tag theme (any case).
function AV.ArtHasTheme(themes, theme)
    if type(theme) ~= "string" or theme == "" then return true end
    local want = theme:lower()
    for _, tag in ipairs(AV.ArtThemeList(themes)) do
        if tag:lower() == want then return true end
    end
    return false
end

-- Turns one art line into an entry { kind, value, category, expansion,
-- name, nameLower, width, height, tier, themes, crop, fileWidth,
-- fileHeight } (crop nil for a whole picture; fileWidth and fileHeight
-- are the whole file's size, the same as width and height then; width
-- and height nil
-- when empty, tier 0 and themes "" when the line has none), or returns
-- nil when the line does not have that shape. An empty name reads as
-- the value.
function AV.ParseArtLine(line)
    local k, value, category, expansion, rest = tostring(line or ""):match("^(%a);([^;]+);([^;]*);([^;]*);(.*)$")
    local kind = k and ART_KINDS[k]
    if not kind then return nil end
    rest = rest:gsub("\r$", "")
    -- An 11th field "ADD" marks art made for the Add blend (glows on a
    -- black ground); the crop before it may be empty.
    local blend
    local front, cropOrEmpty = rest:match("^(.*);([%d%.,]*);ADD$")
    if front then
        blend = "ADD"
        rest = (cropOrEmpty ~= "") and (front .. ";" .. cropOrEmpty) or front
    end
    local name, w, h, tier, themes, cropText = rest:match("^(.*);(%d*);(%d*);(%d*);([^;]*);([%d%.,]+)$")
    if not name then
        name, w, h, tier, themes = rest:match("^(.*);(%d*);(%d*);(%d*);([^;]*)$")
    end
    if not name then
        name, w, h = rest:match("^(.*);(%d*);(%d*)$")
        if not name then name = rest end
    end
    if name == "" then name = value end
    local crop
    if cropText and kind == "TEXTURE" then
        local l, r, t, b = cropText:match("^([%d%.]+),([%d%.]+),([%d%.]+),([%d%.]+)$")
        l, r, t, b = tonumber(l), tonumber(r), tonumber(t), tonumber(b)
        if l and r and t and b and l >= 0 and t >= 0 and r <= 1 and b <= 1 and l < r and t < b then
            crop = { l, r, t, b }
        end
    end
    local width, height = tonumber(w), tonumber(h)
    -- A piece's file is larger than the piece: the crop view needs the
    -- file's size.
    local fileWidth, fileHeight = width, height
    if crop and width and height then
        fileWidth = math.floor(width / (crop[2] - crop[1]) + 0.5)
        fileHeight = math.floor(height / (crop[4] - crop[3]) + 0.5)
    end
    -- A name given in developer mode shows instead of the list's, and the
    -- developer's removal tag and revision flag ride along.
    local original
    local renamed = AV.ArtRename and AV.ArtRename(kind, value, crop)
    if renamed then original, name = name, renamed end
    local devRemove = AV.ArtTaggedForRemoval and AV.ArtTaggedForRemoval(kind, value, crop) or nil
    local devRevise = AV.ArtRevision and AV.ArtRevision(kind, value, crop) and true or nil
    return {
        kind = kind, value = value, category = category, expansion = expansion,
        name = name, nameLower = name:lower(), width = width, height = height,
        tier = tonumber(tier) or 0, themes = themes or "", crop = crop,
        fileWidth = fileWidth, fileHeight = fileHeight, devOriginalName = original,
        blend = blend, devRemove = devRemove, devRevise = devRevise,
    }
end

local ArtList = {}
ArtList.__index = ArtList

-- Returns an art list over blob (the NyxStudioIndex_Art string, or a
-- sample in the tests).
function AV.NewArtList(blob)
    return setmetatable({ blob = blob or "", cache = {} }, ArtList)
end

-- Returns the end of the line that starts at s (the last character
-- before its line break).
local function LineEnd(blob, s)
    local nl = blob:find("\n", s, true)
    local e = (nl or (#blob + 1)) - 1
    if blob:byte(e) == 13 then e = e - 1 end
    return e
end

-- Returns the entry for the line that starts at s.
function ArtList:EntryAt(s)
    return AV.ParseArtLine(self.blob:sub(s, LineEnd(self.blob, s)))
end

-- Returns the name a line sorts by: the file part of a path, lower case.
local function SortName(entry)
    return entry.nameLower:match("([^/]+)$") or entry.nameLower
end

-- Reads every line once, the first time the list is used: keeps where
-- each good line starts, best tier first and then by name
-- (self.sorted), where each tier's lines end in that order
-- (self.rankEnd[rank]) and how many lines carry each theme
-- (self.themeCounts).
function ArtList:Prepare()
    if self.sorted then return end
    local blob, len = self.blob, #self.blob
    local starts, ranks, names = {}, {}, {}
    local themeCount, themeName = {}, {}
    local s = 1
    while s <= len do
        local nl = blob:find("\n", s, true)
        local e = (nl or (len + 1)) - 1
        if e > s + 2 and blob:byte(s + 1) == 59 then
            local entry = AV.ParseArtLine(blob:sub(s, e))
            if entry then
                local n = #starts + 1
                starts[n], ranks[n], names[n] = s, TierRank(entry.tier), SortName(entry)
                for _, tag in ipairs(AV.ArtThemeList(entry.themes)) do
                    local key = tag:lower()
                    if not themeName[key] then themeName[key] = tag end
                    themeCount[key] = (themeCount[key] or 0) + 1
                end
            end
        end
        s = e + 2
    end
    local order = {}
    for i = 1, #starts do order[i] = i end
    table.sort(order, function(a, b)
        if ranks[a] ~= ranks[b] then return ranks[a] < ranks[b] end
        if names[a] ~= names[b] then return names[a] < names[b] end
        return starts[a] < starts[b]
    end)
    local sorted, rankEnd = {}, {}
    for i, at in ipairs(order) do
        sorted[i] = starts[at]
        rankEnd[ranks[at]] = i
    end
    -- A tier with no lines ends where the tier before it ends.
    local last = 0
    for r = 1, UNRATED_RANK do
        rankEnd[r] = rankEnd[r] or last
        last = rankEnd[r]
    end
    local themes = {}
    for key, n in pairs(themeCount) do themes[#themes + 1] = { name = themeName[key], count = n } end
    table.sort(themes, function(a, b)
        if a.count ~= b.count then return a.count > b.count end
        return a.name:lower() < b.name:lower()
    end)
    self.sorted, self.rankEnd, self.themeCounts, self.total = sorted, rankEnd, themes, #sorted
end

-- Returns the number of lines that hold an entry.
function ArtList:Count()
    self:Prepare()
    return self.total
end

-- Returns every theme of the list with how many lines carry it, most
-- common first (then A to Z): { { name = "Fel", count = 12 }, ... }.
function ArtList:ThemeCounts()
    self:Prepare()
    return self.themeCounts
end

-- Returns the entry of the given kind and value, or nil when the list
-- does not hold it. Each answer is kept.
function ArtList:Find(kind, value)
    local k = (kind == "ATLAS") and "A" or "T"
    local key = k .. ";" .. tostring(value) .. ";"
    self.found = self.found or {}
    local known = self.found[key]
    if known ~= nil then return known or nil end
    local blob = self.blob
    local at = (blob:sub(1, #key) == key) and 1 or nil
    if not at then
        local nl = blob:find("\n" .. key, 1, true)
        at = nl and nl + 1 or nil
    end
    local entry = at and self:EntryAt(at) or nil
    self.found[key] = entry or false
    return entry
end

-- A search result: the line positions found; Get(i) makes entry i.
local ArtResult = {}
ArtResult.__index = ArtResult
function ArtResult:Get(i)
    local at = self.offsets[i]
    return at and self.list:EntryAt(at) or nil
end
function ArtResult:Count() return #self.offsets end

-- Returns true when the theme field of the line s..e (after its last
-- ";", in lower case in lower) holds the tag want (lower case). Only a
-- line with tier and themes (8 or more ";") has a theme field: the ninth
-- field, which ends at the line's end or at the crop's ";".
local function LineHasTheme(blob, lower, s, e, want)
    local semis, eighth, ninth = 0, nil, nil
    local at = blob:find(";", s, true)
    while at and at <= e do
        semis = semis + 1
        if semis == 8 then eighth = at elseif semis == 9 then ninth = at end
        at = blob:find(";", at + 1, true)
    end
    if semis < 8 then return false end
    local from = eighth + 1
    if ninth then e = ninth - 1 end
    local hit = lower:find(want, from, true)
    while hit and hit + #want - 1 <= e do
        local before = hit == from or lower:byte(hit - 1) == 44 or lower:byte(hit - 1) == 32
        local afterAt = hit + #want
        local after = afterAt > e or lower:byte(afterAt) == 44 or lower:byte(afterAt) == 32
        if before and after then return true end
        hit = lower:find(want, hit + 1, true)
    end
    return false
end

-- Returns the entries that match filters, as a result (Get(i), Count())
-- best tier first and then by name, and a table of counts:
-- counts[category] is how many match every filter but the category,
-- counts.all their sum, counts.noSize how many were left out for having
-- no size while fitRatio is set. filters (each optional): kind
-- "TEXTURE" or "ATLAS", category, expansion (a code), shape ("wide",
-- "tall", "square"; an entry with no size never matches a shape),
-- fitRatio (a width / height ratio the picture must fit, see
-- AV.ArtFitsRatio), tier (only that tier), theme (a tag the line
-- carries, any case) and query (text the name, value or one of the
-- themes holds, any case; the Add blend mark is not searched). The last few results are kept, so going back
-- to one costs nothing.
function ArtList:Query(filters)
    filters = filters or {}
    self:Prepare()
    local q = (filters.query or ""):lower()
    local theme = (type(filters.theme) == "string" and filters.theme ~= "") and filters.theme:lower() or nil
    -- Pictures tagged for removal are left out while developer mode is
    -- off; a change to developer mode or its tables starts the kept
    -- results over.
    local hideRemoved = AV.AnyArtTaggedForRemoval and AV.AnyArtTaggedForRemoval() and not (AV.DevMode and AV.DevMode())
    local key = table.concat({ filters.kind or "", filters.category or "", filters.expansion or "", filters.shape or "",
        tostring(filters.fitRatio or ""), tostring(filters.tier or ""), theme or "", q, filters.countThemes and "t" or "",
        tostring(AV.devVersion or 0), hideRemoved and "h" or "" }, "\1")
    -- The kind letter and value of every tagged picture ("T;<file>" or
    -- "A;<atlas>"), so only lines that may be tagged are read in full.
    local removedValues
    if hideRemoved then
        removedValues = {}
        for k in pairs(AV.DevData().removeArt) do
            local kindLetter, rest = k:match("^([TA]):(.*)$")
            if kindLetter then
                if kindLetter == "T" then rest = rest:match("^(.-):[%d%.]+,[%d%.]+,[%d%.]+,[%d%.]+$") or rest end
                removedValues[kindLetter .. ";" .. rest] = true
            end
        end
    end
    local hit = self.cache[key]
    if hit then return hit[1], hit[2] end

    local blob, len = self.blob, #self.blob
    local lower
    if q ~= "" or theme then
        self.lowerBlob = self.lowerBlob or blob:lower()
        lower = self.lowerBlob
    end
    -- The lines the search text turns up in, by where they start.
    local hits
    if q ~= "" then
        hits = {}
        local pos = 1
        while true do
            local at = lower:find(q, pos, true)
            if not at then break end
            local lineEnd = (blob:find("\n", at, true) or (len + 1)) - 1
            if blob:byte(lineEnd) == 13 then lineEnd = lineEnd - 1 end
            -- The Add blend mark at the end of a line is not searched: a
            -- match that reaches into it does not count. Any earlier match
            -- on the line was found first.
            local inMark = blob:sub(lineEnd - 3, lineEnd) == ";ADD" and at + #q - 1 >= lineEnd - 3
            if not inMark then
                local lineStart = at
                while lineStart > 1 and blob:byte(lineStart - 1) ~= 10 do lineStart = lineStart - 1 end
                hits[lineStart] = true
            end
            pos = lineEnd + 2
        end
    end
    -- A tier filter reads only that tier's stretch of the sorted lines.
    local first, last = 1, self.total
    if filters.tier then
        local r = TierRank(tonumber(filters.tier))
        first, last = (r > 1 and self.rankEnd[r - 1] or 0) + 1, self.rankEnd[r]
    end
    local kindByte = filters.kind and ART_KIND_BYTES[filters.kind]
    local find, sub, byte = string.find, string.sub, string.byte
    local fitRatio = tonumber(filters.fitRatio)
    local sorted = self.sorted
    local offsets, counts, all, noSize = {}, {}, 0, 0
    local themeTally = filters.countThemes and {} or nil
    for i = first, last do
        local s = sorted[i]
        local ok = not hits or hits[s]
        if ok and kindByte and byte(blob, s) ~= kindByte then ok = false end
        local e, p1, p2, p3
        if ok then
            e = LineEnd(blob, s)
            p1 = find(blob, ";", s + 2, true)
            p2 = find(blob, ";", p1 + 1, true)
            p3 = find(blob, ";", p2 + 1, true)
            if filters.expansion and sub(blob, p2 + 1, p3 - 1) ~= filters.expansion then ok = false end
        end
        if ok and theme and not LineHasTheme(blob, lower, s, e, theme) then ok = false end
        if ok and removedValues and removedValues[sub(blob, s, p1 - 1)] then
            local entry = AV.ParseArtLine(sub(blob, s, e))
            if entry and entry.devRemove then ok = false end
        end
        local entry
        if ok and (filters.shape or fitRatio or hits) then
            entry = AV.ParseArtLine(sub(blob, s, e))
            if filters.shape and AV.ArtShape(entry.width, entry.height) ~= filters.shape then ok = false end
            if ok and fitRatio then
                if not entry.width or not entry.height then
                    ok = false
                    noSize = noSize + 1
                elseif not AV.ArtFitsRatio(entry.width, entry.height, fitRatio) then
                    ok = false
                end
            end
            if ok and hits and not entry.nameLower:find(q, 1, true) and not entry.value:lower():find(q, 1, true)
                and not entry.themes:lower():find(q, 1, true) then
                ok = false
            end
        end
        if ok then
            local category = sub(blob, p1 + 1, p2 - 1)
            counts[category] = (counts[category] or 0) + 1
            all = all + 1
            -- countThemes: also how many of the lines that pass carry each
            -- theme (counts.themes, by the theme's shown name).
            if themeTally then
                entry = entry or AV.ParseArtLine(sub(blob, s, e))
                for _, tag in ipairs(entry and AV.ArtThemeList(entry.themes) or {}) do
                    themeTally[tag] = (themeTally[tag] or 0) + 1
                end
            end
            if not filters.category or filters.category == category then offsets[#offsets + 1] = s end
        end
    end
    counts.all, counts.noSize, counts.themes = all, noSize, themeTally
    local result = setmetatable({ offsets = offsets, list = self, count = #offsets }, ArtResult)
    self.cacheOrder = self.cacheOrder or {}
    table.insert(self.cacheOrder, key)
    self.cache[key] = { result, counts }
    if #self.cacheOrder > 8 then self.cache[table.remove(self.cacheOrder, 1)] = nil end
    return result, counts
end

local cachedArtList, cachedArtBlob

-- Returns the art list (see above) when NyxStudio_Index holds the art
-- data, loading the index when needed; nil otherwise.
function AV.GetArtList()
    if type(NyxStudioIndex_Art) ~= "string" then
        if not AV.FullIndexAvailable() or type(NyxStudioIndex_Art) ~= "string" then return nil end
    end
    if cachedArtBlob ~= NyxStudioIndex_Art then
        cachedArtList, cachedArtBlob = AV.NewArtList(NyxStudioIndex_Art), NyxStudioIndex_Art
    end
    return cachedArtList
end

-- Returns the art categories in the order the data file gives them, or
-- nil when it gives none.
function AV.ArtCategoryOrder()
    if type(NyxStudioIndex_ArtCategories) == "table" then return NyxStudioIndex_ArtCategories end
    return nil
end

--------------------------------------------------------------------------
-- Browsing the art list with the player's own art
-- What the Texture Viewer's Browse page and the art picker list when the
-- art list is there: the player's favorites first, then the art list
-- (best tier first), then the built-in texture presets. Favorites and
-- presets are plain records; a favorite that is also in the art list
-- takes its tier and themes from there.
--------------------------------------------------------------------------

-- Returns the tier and themes of a list item: its own, or for a
-- favorite the art list's line for the same picture (tier 0 and no
-- themes when it has none).
function AV.ArtItemInfo(item)
    if type(item) ~= "table" then return 0, "" end
    if item.tier ~= nil then return tonumber(item.tier) or 0, item.themes or "" end
    -- Only an art list already loaded is asked; this never loads the
    -- index.
    if item.favorite and type(NyxStudioIndex_Art) == "string" then
        local list = AV.GetArtList()
        local found = list and list:Find(item.kind, item.value)
        if found then return found.tier, found.themes end
    end
    return 0, ""
end

-- Returns how a plain item (a favorite or a preset) does against
-- filters (see ArtList:Query): true when it passes every filter but the
-- category, and true as a second value when it was left out only for
-- having no size while filters.fitRatio is set.
function AV.ArtPlainPasses(item, filters)
    if item.kind ~= "TEXTURE" and item.kind ~= "ATLAS" then return false end
    if filters.kind and item.kind ~= filters.kind then return false end
    if filters.expansion and item.expansion ~= filters.expansion then return false end
    local tier, themes = 0, ""
    if filters.tier or filters.theme or filters.query then tier, themes = AV.ArtItemInfo(item) end
    if filters.tier and tier ~= filters.tier then return false end
    if filters.theme and filters.theme ~= "" and not AV.ArtHasTheme(themes, filters.theme) then return false end
    local q = filters.query and filters.query:lower() or ""
    if q ~= "" then
        local name = item.nameLower or tostring(item.name or ""):lower()
        if not name:find(q, 1, true) and not tostring(item.value):lower():find(q, 1, true)
            and not themes:lower():find(q, 1, true) then
            return false
        end
    end
    if filters.shape or filters.fitRatio then
        local w, h = AV.ArtItemSize(item)
        if filters.shape and AV.ArtShape(w, h) ~= filters.shape then return false end
        if filters.fitRatio then
            if not w then return false, true end
            if not AV.ArtFitsRatio(w, h, filters.fitRatio) then return false end
        end
    end
    return true
end

-- Filters plain items: returns the matches (in filters.category when it
-- is set) and adds every match's category to counts (and items left out
-- for having no size to counts.noSize).
function AV.ArtFilterPlain(items, filters, counts)
    local out = {}
    for _, item in ipairs(items) do
        local ok, noSize = AV.ArtPlainPasses(item, filters)
        if ok then
            local category = item.category or "Other"
            counts[category] = (counts[category] or 0) + 1
            counts.all = counts.all + 1
            if not filters.category or filters.category == category then out[#out + 1] = item end
        elseif noSize then
            counts.noSize = counts.noSize + 1
        end
    end
    return out
end

-- Joins plain lists and sources with Get(i) and Count() into one source
-- { count, Get(i), Count() }, in the order given.
function AV.JoinArtSources(parts)
    local sizes, total = {}, 0
    for i, p in ipairs(parts) do
        sizes[i] = (type(p.Get) == "function") and p:Count() or #p
        total = total + sizes[i]
    end
    return {
        count = total,
        Count = function() return total end,
        Get = function(_, i)
            for n, p in ipairs(parts) do
                if i <= sizes[n] then
                    if type(p.Get) == "function" then return p:Get(i) end
                    return p[i]
                end
                i = i - sizes[n]
            end
            return nil
        end,
    }
end

-- Returns what to list for filters when the art list is there: a source
-- (count, Get(i), Count()) with the player's favorites, the art list and
-- the built-in presets, and counts as ArtList:Query gives them for all
-- three together. Returns nil when there is no art list.
function AV.ArtBrowseSource(filters)
    local art = AV.GetArtList()
    if not art then return nil end
    filters = filters or {}
    local favorites, presets = {}, {}
    for _, p in ipairs(AV.ArtPresets or {}) do
        if p.favorite then
            favorites[#favorites + 1] = p
        elseif not (filters.skipNyx and p.nyx) then
            presets[#presets + 1] = p
        end
    end
    local counts = { all = 0, noSize = 0 }
    local favs = AV.ArtFilterPlain(favorites, filters, counts)
    local result, artCounts = art:Query(filters)
    for category, n in pairs(artCounts) do
        if category ~= "all" and category ~= "noSize" and category ~= "themes" then counts[category] = (counts[category] or 0) + n end
    end
    counts.all = counts.all + artCounts.all
    counts.noSize = counts.noSize + artCounts.noSize
    counts.themes = artCounts.themes
    local rest = AV.ArtFilterPlain(presets, filters, counts)
    return AV.JoinArtSources({ favs, result, rest }), counts
end
