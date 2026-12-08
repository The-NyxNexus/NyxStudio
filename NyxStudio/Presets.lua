-- NyxStudio/Presets.lua
-- Last updated: October 10, 2026 1:52am Pacific
--
-- The color presets offered by the Cast Bar and Resource Bars tabs. A
-- preset sets the fill and fill to colors (the bar's gradient) and the
-- ring around the cast bar's spell icon. To add a preset, add a line to
-- the list below: a name and three hex codes. Each preset also has four
-- empowered stage colors (STAGES below), which the Cast Bar sets with it.

local ADDON_NAME, NS = ...

-- name, fill, fill to, ring
local LIST = {
    { "Aurora",        "33FFCC", "9966FF", "BF99FF" },
    { "Celestial",     "F2CC85", "C2A6EB", "E8B5A1" },
    { "Arcane",        "FF7AE6", "6B5CFF", "D3A6FF" },
    { "Fel",           "C6FF3D", "1FA84A", "7DFF6A" },
    { "Frost",         "E6F8FF", "3A9BFF", "A8DCFF" },
    { "Inferno",       "FFD94A", "FF3D1F", "FF8A26" },
    { "Holy Light",    "FFF6CF", "F2B93B", "FFE38F" },
    { "Void",          "7B5CFF", "170C4E", "5B4BE0" },
    { "Emerald Dream", "D4FF9A", "2E9E62", "9BE8B0" },
    { "Stormcaller",   "E9F7FF", "1F6BFF", "66B8FF" },
    { "Berserker",     "FF7A45", "9E0F1A", "C9CCD6" },
    { "Nightblade",    "FFF468", "2A2140", "FFF468" },
    { "Wellspring",    "8FF0FF", "1442C8", "4FB6FF" },
}

-- The four empowered stage colors of each preset, stage 1 to 4.
local STAGES = {
    ["Aurora"]        = { "66FFE0", "33CCFF", "9966FF", "FF66E6" },
    ["Celestial"]     = { "F2E2B0", "F2CC85", "E8B5A1", "C2A6EB" },
    ["Arcane"]        = { "FFB3F0", "FF7AE6", "B36BFF", "6B5CFF" },
    ["Fel"]           = { "E2FF8A", "C6FF3D", "7DFF6A", "1FA84A" },
    ["Frost"]         = { "E6F8FF", "A8DCFF", "66B8FF", "3A9BFF" },
    ["Inferno"]       = { "FFE680", "FFD94A", "FF8A26", "FF3D1F" },
    ["Holy Light"]    = { "FFF6CF", "FFE38F", "F7CB5C", "F2B93B" },
    ["Void"]          = { "B3A3FF", "7B5CFF", "5B4BE0", "3A2A9E" },
    ["Emerald Dream"] = { "D4FF9A", "9BE8B0", "5CCB82", "2E9E62" },
    ["Stormcaller"]   = { "E9F7FF", "99D1FF", "66B8FF", "1F6BFF" },
    ["Berserker"]     = { "FFB08A", "FF7A45", "D9372A", "9E0F1A" },
    ["Nightblade"]    = { "FFF9A8", "FFF468", "D9C94A", "8C7BB8" },
    ["Wellspring"]    = { "C2F7FF", "8FF0FF", "4FB6FF", "1442C8" },
}

-- Returns { r, g, b } (0 to 1) for a hex code such as "33FFCC".
local function Color(hex)
    return {
        r = tonumber(hex:sub(1, 2), 16) / 255,
        g = tonumber(hex:sub(3, 4), 16) / 255,
        b = tonumber(hex:sub(5, 6), 16) / 255,
    }
end

-- NS.ColorPresets: one entry per preset, in the order above, each
-- { name, fill, fillTo, ring, stages } with colors as { r, g, b };
-- stages holds the four empowered stage colors.
NS.ColorPresets = {}
for _, p in ipairs(LIST) do
    local stages
    if STAGES[p[1]] then
        stages = {}
        for i, hex in ipairs(STAGES[p[1]]) do stages[i] = Color(hex) end
    end
    table.insert(NS.ColorPresets, { name = p[1], fill = Color(p[2]), fillTo = Color(p[3]), ring = Color(p[4]), stages = stages })
end

--------------------------------------------------------------------------
-- Your own color schemes
-- Saved account-wide in NyxStudioDB.colorSchemes, each { name, fill,
-- fillTo, ring, stages } with colors as { r, g, b } (stages, the four
-- empowered stage colors, only when saved from the Cast Bar). They follow the built-in
-- ones everywhere schemes are offered.
--------------------------------------------------------------------------

-- The most schemes of your own that can be saved.
NS.MAX_USER_SCHEMES = 11

local schemeListeners = {}

-- Runs fn whenever a scheme of your own is saved or deleted.
function NS.OnColorSchemesChanged(fn)
    table.insert(schemeListeners, fn)
end

local function SchemesChanged()
    for _, fn in ipairs(schemeListeners) do pcall(fn) end
end

-- Returns the saved list of your own schemes, creating it when missing.
function NS.UserColorSchemes()
    if type(NyxStudioDB) ~= "table" then NyxStudioDB = {} end
    if type(NyxStudioDB.colorSchemes) ~= "table" then NyxStudioDB.colorSchemes = {} end
    return NyxStudioDB.colorSchemes
end

-- Returns every scheme: the built-in ones, then your own (marked user).
function NS.AllColorPresets()
    local out = {}
    for _, p in ipairs(NS.ColorPresets) do out[#out + 1] = p end
    for _, p in ipairs(NS.UserColorSchemes()) do
        if type(p) == "table" and type(p.name) == "string" and type(p.fill) == "table"
            and type(p.fillTo) == "table" and type(p.ring) == "table" then
            p.user = true
            out[#out + 1] = p
        end
    end
    return out
end

-- Returns { r, g, b } from a color given as { r, g, b } or { [1], [2], [3] }.
local function RGB(c)
    c = type(c) == "table" and c or {}
    return { r = tonumber(c.r or c[1]) or 1, g = tonumber(c.g or c[2]) or 1, b = tonumber(c.b or c[3]) or 1 }
end

-- Returns true when name is one of the built-in schemes.
function NS.IsBuiltInScheme(name)
    for _, p in ipairs(NS.ColorPresets) do
        if p.name == name then return true end
    end
    return false
end

-- Saves (or replaces) your own scheme called name. Returns the name, or
-- nil and why it couldn't be saved.
function NS.SaveColorScheme(name, fill, fillTo, ring, stages)
    name = type(name) == "string" and name:gsub("^%s+", ""):gsub("%s+$", "") or ""
    if name == "" then return nil, "type a name first." end
    if NS.IsBuiltInScheme(name) then return nil, "\"" .. name .. "\" is a built-in scheme; pick another name." end
    local list = NS.UserColorSchemes()
    local entry = { name = name, fill = RGB(fill), fillTo = RGB(fillTo), ring = RGB(ring or fill) }
    if type(stages) == "table" and #stages > 0 then
        entry.stages = {}
        for i = 1, 4 do entry.stages[i] = RGB(stages[i] or stages[#stages]) end
    end
    for i, p in ipairs(list) do
        if type(p) == "table" and p.name == name then
            list[i] = entry
            SchemesChanged()
            return name
        end
    end
    if #list >= NS.MAX_USER_SCHEMES then
        return nil, "you have " .. NS.MAX_USER_SCHEMES .. " schemes of your own, the most there is room for. Delete one first."
    end
    list[#list + 1] = entry
    SchemesChanged()
    return name
end

-- Deletes your own scheme called name. Returns true when one was deleted.
function NS.DeleteColorScheme(name)
    local list = NS.UserColorSchemes()
    for i, p in ipairs(list) do
        if type(p) == "table" and p.name == name then
            table.remove(list, i)
            SchemesChanged()
            return true
        end
    end
    return false
end

-- Returns true when name is a scheme of your own.
function NS.IsUserScheme(name)
    for _, p in ipairs(NS.UserColorSchemes()) do
        if type(p) == "table" and p.name == name then return true end
    end
    return false
end

-- Returns the preset with this name, or nil.
function NS.PresetNamed(name)
    for _, p in ipairs(NS.AllColorPresets()) do
        if p.name == name then return p end
    end
    return nil
end

-- Returns true when two colors are the same once written as hex codes.
local function Same(c1, c2)
    if type(c1) ~= "table" or type(c2) ~= "table" then return false end
    local function v(c, i, k) return tonumber(c[k] or c[i]) or 0 end
    for i, k in ipairs({ "r", "g", "b" }) do
        if math.floor(v(c1, i, k) * 255 + 0.5) ~= math.floor(v(c2, i, k) * 255 + 0.5) then return false end
    end
    return true
end
NS.SameColor = Same

-- Returns the name of the preset whose fill and fill to (and ring, when
-- ring is given) match these colors, or "Custom". Colors may be { r, g, b }
-- or { [1], [2], [3] }.
function NS.MatchPreset(fill, fillTo, ring)
    for _, p in ipairs(NS.AllColorPresets()) do
        if Same(p.fill, fill) and Same(p.fillTo, fillTo) and (ring == nil or Same(p.ring, ring)) then
            return p.name
        end
    end
    return "Custom"
end
