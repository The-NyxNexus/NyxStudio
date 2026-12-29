-- NyxStudio/Modules/Resources/Library.lua
-- Last updated: December 24, 2026 12:28am Pacific
--
-- The resource bar library (December 20, 2026): every resource bar
-- made on any character is kept for the whole account, so another
-- character with that resource can use the same bar or start from a copy.
--
-- NyxStudioDB.resourceLibrary = { nextId, entries = { [lid] = { id, name,
-- resource, look, by, users = { ["Name-Realm"] = true } } } }.
-- look is the bar's appearance and resource (everything but AR.LOCAL_KEYS).
-- A character's bar (NyxStudioResourcesDB, per character) names its entry
-- with cfg.libraryId and keeps its own place, group, Shown and Visibility
-- rules (AR.LOCAL_KEYS). The entry's look is the one that counts:
--   * at login each bar takes its entry's look (Pull), so a change made on
--     another character shows here;
--   * a change to a bar here is written to its entry at once (Push, from
--     AR.ApplyConfig), so it changes for every character using it.
-- A bar with no entry (made before the library, or whose entry is gone)
-- gets one at login. Duplicate makes a new entry (a separate bar), named
-- after the spec, class and resource by default ("Restoration Shaman Mana
-- Bar"). Deleting a bar takes it off this character only; the entry stays
-- in the library for other characters.

local ADDON_NAME, NS = ...
local AV = NS.AV
local AR = NS:Module("resources")

local L = {}
AR.Library = L

-- A bar's settings that stay with the character: where it sits, its
-- group, Shown, its Visibility rules and its link to the library.
AR.LOCAL_KEYS = {
    id = true, groupId = true, xFrac = true, yFrac = true, locked = true, anchorFrameName = true,
    point = true, relativePoint = true, held = true, x = true, y = true, snapped = true, strata = true,
    loadOn = true, enabled = true, libraryId = true,
}

-- Returns the library table (made when missing), or nil before the
-- account's settings exist.
function L.DB()
    local db = NS.GetDB and NS:GetDB()
    if type(db) ~= "table" then return nil end
    if type(db.resourceLibrary) ~= "table" then db.resourceLibrary = {} end
    local lib = db.resourceLibrary
    if type(lib.entries) ~= "table" then lib.entries = {} end
    lib.nextId = tonumber(lib.nextId) or 0
    for lid in pairs(lib.entries) do
        if tonumber(lid) and tonumber(lid) > lib.nextId then lib.nextId = tonumber(lid) end
    end
    return lib
end

-- Returns this character's key, "Name-Realm".
function L.MyKey()
    local name = type(UnitName) == "function" and UnitName("player") or "Unknown"
    local realm = type(GetRealmName) == "function" and GetRealmName() or ""
    return (name or "Unknown") .. "-" .. (realm or ""):gsub("%s", "")
end

-- Returns a copy of a bar's look: every setting but the local ones.
function L.LookOf(cfg)
    local out = {}
    for k, v in pairs(cfg or {}) do
        if not AR.LOCAL_KEYS[k] then out[k] = NS.UI.Copy(v) end
    end
    return out
end

-- Returns the entry with this id, or nil.
function L.Get(lid)
    local lib = L.DB()
    return lib and lid and lib.entries[lid] or nil
end

-- Returns name, or name with the character's name or a number after it,
-- so no two entries share it.
function L.UniqueName(name, except)
    local lib = L.DB()
    name = tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" then name = "Resource bar" end
    local used = {}
    for lid, e in pairs(lib and lib.entries or {}) do
        if lid ~= except and type(e.name) == "string" then used[e.name:lower()] = true end
    end
    if not used[name:lower()] then return name end
    -- Another character's bar has the name: this one gets the
    -- character's name after it ("Bar 1 (Louhi)").
    local who = type(UnitName) == "function" and UnitName("player") or nil
    if who and not name:find("(" .. who .. ")", 1, true) then
        local try = ("%s (%s)"):format(name, who)
        if not used[try:lower()] then return try end
        name = try
    end
    for n = 2, 99 do
        local try = name .. " " .. n
        if not used[try:lower()] then return try end
    end
    return name
end

-- Adds a bar to the library as a new entry and links it. Its name is made
-- unique in the library (and the bar takes that name). Returns the entry.
function L.Publish(cfg)
    local lib = L.DB()
    if not (lib and type(cfg) == "table") then return nil end
    lib.nextId = lib.nextId + 1
    local lid = lib.nextId
    cfg.name = L.UniqueName(cfg.name, nil)
    local e = { id = lid, name = cfg.name, resource = cfg.resource, look = L.LookOf(cfg), by = L.MyKey(), users = { [L.MyKey()] = true } }
    lib.entries[lid] = e
    cfg.libraryId = lid
    return e
end

-- Writes a bar's look into its entry (after a change here).
function L.Push(cfg)
    local e = type(cfg) == "table" and L.Get(cfg.libraryId)
    if not e then return end
    if cfg.name and cfg.name ~= e.name then cfg.name = L.UniqueName(cfg.name, e.id) end
    e.look = L.LookOf(cfg)
    e.name = cfg.name
    e.resource = cfg.resource
    e.users = type(e.users) == "table" and e.users or {}
    e.users[L.MyKey()] = true
end

-- Gives a bar its entry's look, keeping its own place and rules.
function L.Pull(cfg)
    local e = type(cfg) == "table" and L.Get(cfg.libraryId)
    if not (e and type(e.look) == "table") then return false end
    for k in pairs(cfg) do
        if not AR.LOCAL_KEYS[k] then cfg[k] = nil end
    end
    for k, v in pairs(e.look) do
        if not AR.LOCAL_KEYS[k] then cfg[k] = NS.UI.Copy(v) end
    end
    cfg.name = e.name
    if AR.FillConfigDefaults then AR.FillConfigDefaults(cfg) end
    return true
end

-- At login: every bar takes its entry's look; a bar with no entry gets
-- one. This character is marked as a user of exactly the entries its
-- bars use.
function L.Sync()
    local lib = L.DB()
    if not (lib and AR.db and type(AR.db.bars) == "table") then return end
    local me = L.MyKey()
    -- Each character's class, for telling characters of one name apart.
    lib.classes = type(lib.classes) == "table" and lib.classes or {}
    lib.classes[me] = type(UnitClass) == "function" and select(2, UnitClass("player")) or nil
    local mine = {}
    local ids = {}
    for id in pairs(AR.db.bars) do ids[#ids + 1] = id end
    table.sort(ids, function(a, b) return tostring(a) < tostring(b) end)
    for _, id in ipairs(ids) do
        local cfg = AR.db.bars[id]
        if type(cfg) == "table" then
            if not L.Pull(cfg) then L.Publish(cfg) end
            mine[cfg.libraryId] = true
        end
    end
    for lid, e in pairs(lib.entries) do
        e.users = type(e.users) == "table" and e.users or {}
        e.users[me] = mine[lid] or nil
    end
end

-- Returns a character's key with nothing but the name and the letters and
-- numbers of the realm, so keys saved by different tools match (some keep
-- a realm's hyphen or apostrophe, some don't).
local function PlainKey(key)
    local name, realm = tostring(key):match("^([^%-]+)%-(.*)$")
    if not name then return tostring(key) end
    return name .. "-" .. realm:gsub("[%s%-']", "")
end

-- Returns every character known (by PlainKey) and its class: those that
-- logged in with the library, those Trackers has saved, and this one.
local function KnownCharacters()
    local out = {}
    local saved = type(NyxStudioCooldownsDB) == "table" and NyxStudioCooldownsDB.chars
    for key, entry in pairs(type(saved) == "table" and saved or {}) do
        if type(entry) == "table" and type(entry.classToken) == "string" then out[PlainKey(key)] = entry.classToken end
    end
    local lib = L.DB()
    for key, class in pairs(lib and type(lib.classes) == "table" and lib.classes or {}) do out[PlainKey(key)] = class end
    local mine = type(UnitClass) == "function" and select(2, UnitClass("player")) or nil
    if mine then out[PlainKey(L.MyKey())] = mine end
    return out
end

-- Returns a character's name to show: the name in its class color, then
-- its class icon, with the realm in gray between them when another known character has the
-- same name and class (or while the class isn't known). key is
-- "Name-Realm". noClass true (a list of one class) leaves the icon out.
-- class is its class file name, when the caller has it saved.
function AV.CharLabel(key, noClass, class)
    local name, realm = tostring(key):match("^([^%-]+)%-(.*)$")
    if not name then return tostring(key) end
    local known = KnownCharacters()
    local plain = PlainKey(key)
    class = class or known[plain]
    local twin = not class
    for other, c in pairs(known) do
        if other ~= plain and other:match("^([^%-]+)") == name and c == class then twin = true end
    end
    local tail = twin and realm ~= "" and (" |cff8b8b96(%s)|r"):format(realm) or ""
    if not class then return name .. tail end
    local color = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if color and color.r then
        name = ("|cff%02x%02x%02x%s|r"):format(math.floor(color.r * 255 + 0.5), math.floor(color.g * 255 + 0.5), math.floor(color.b * 255 + 0.5), name)
    end
    return name .. tail .. (noClass and "" or (" |A:classicon-%s:14:14|a"):format(class:lower()))
end

-- Returns the label of the character logged in, for page headings and
-- lines that name it.
function AV.MyLabel()
    return AV.CharLabel(L.MyKey())
end

-- Returns a list of names as one phrase: "A, B and C", or the first three
-- "and 2 more" when there are more than four.
function AV.JoinNames(names)
    local n = #names
    if n <= 1 then return names[1] or "" end
    if n > 4 then return ("%s, %s, %s and %d more"):format(names[1], names[2], names[3], n - 3) end
    return table.concat(names, ", ", 1, n - 1) .. " and " .. names[n]
end

-- Returns the labels of a list's characters (a table with "Name-Realm"
-- keys), sorted by name; except (a key) is left out.
function AV.CharLabels(users, except, noClass)
    local keys, out = {}, {}
    for key in pairs(type(users) == "table" and users or {}) do
        if key ~= except then keys[#keys + 1] = key end
    end
    table.sort(keys)
    for i, key in ipairs(keys) do out[i] = AV.CharLabel(key, noClass) end
    return out
end

-- Returns the other characters using an entry, named by AV.CharLabel,
-- sorted.
function L.OtherUsers(lid)
    local e = L.Get(lid)
    return AV.CharLabels(e and e.users, L.MyKey())
end

-- Returns true when this character's class can have a resource on some
-- spec (Health and Primary Power always).
function L.ClassCanUse(resource)
    local class = type(UnitClass) == "function" and select(2, UnitClass("player")) or nil
    if NS.IsForever or not class then return true end
    for _, c in ipairs(AR.CLASS_SPECS or {}) do
        if c[1] == class then
            for _, s in ipairs(c[3]) do
                if AR.SpecCanUse(resource, s[1]) then return true end
            end
            return false
        end
    end
    return true
end

-- Returns the entries this character could use, sorted by name:
-- { { id, name, resource, inUse, by } }. Entries for resources its class
-- never has are left out.
function L.Choices()
    local lib = L.DB()
    local out = {}
    local used = {}
    for _, cfg in pairs(AR.db and AR.db.bars or {}) do
        if type(cfg) == "table" and cfg.libraryId then used[cfg.libraryId] = true end
    end
    for lid, e in pairs(lib and lib.entries or {}) do
        if type(e) == "table" and L.ClassCanUse(e.resource) then
            out[#out + 1] = { id = lid, name = e.name or ("Bar " .. lid), resource = e.resource, inUse = used[lid] or false,
                by = type(e.by) == "string" and AV.CharLabel(e.by) or nil }
        end
    end
    table.sort(out, function(a, b) return a.name:lower() < b.name:lower() end)
    return out
end

-- The default name of a copy: the spec in use, its class and the
-- resource ("Restoration Shaman Mana Bar"; a pip group without "Bar"), or
-- "<name> copy" when there is no spec.
function L.CopyName(cfg)
    local res = cfg and cfg.resource and AR.ResourceLabel and AR.ResourceLabel(cfg.resource) or "Resource"
    local specName, className
    if type(GetSpecialization) == "function" and type(GetSpecializationInfo) == "function" then
        local okI, index = pcall(GetSpecialization)
        if okI and index then
            local okS, specID = pcall(GetSpecializationInfo, index)
            if okS and specID and AR.SpecInfo then
                local n, _, _, cn = AR.SpecInfo(specID)
                specName, className = n, cn
            end
        end
    end
    -- A Pip Studio group is named without "Bar" ("Feral Druid Combo Points").
    if specName and className then return ("%s %s %s%s"):format(specName, className, res, cfg.pipStudio and "" or " Bar") end
    return ((cfg and cfg.name) or "Bar") .. " copy"
end

-- Adds a bar to this character from an entry. copy true makes a new entry
-- from it (a separate bar named name, or the default copy name); otherwise
-- the bar uses the entry itself. It starts near the middle of the screen,
-- unlocked. Returns the new bar's id.
function L.AddFrom(lid, copy, name)
    local e = L.Get(lid)
    if not (e and AR.db) then return nil end
    local id = AR.NextBarID()
    local cfg = AR.CreateDefaultBarConfig and AR.CreateDefaultBarConfig(id) or { id = id }
    for k, v in pairs(e.look or {}) do
        if not AR.LOCAL_KEYS[k] then cfg[k] = NS.UI.Copy(v) end
    end
    cfg.id = id
    cfg.name = e.name
    cfg.locked = false
    cfg.anchorFrameName = nil
    cfg.point, cfg.relativePoint, cfg.x, cfg.y = "CENTER", "CENTER", 0, -120
    local w, h = UIParent:GetWidth(), UIParent:GetHeight()
    cfg.xFrac, cfg.yFrac = AV.DeriveFracOffset(cfg.x, cfg.y, w, h, cfg)
    AR.FillConfigDefaults(cfg)
    if copy then
        cfg.name = name or L.CopyName(cfg)
        L.Publish(cfg)
    else
        cfg.libraryId = lid
        e.users = type(e.users) == "table" and e.users or {}
        e.users[L.MyKey()] = true
    end
    AR.db.bars[id] = cfg
    AR.BarManager:CreateBar(cfg)
    AR.RegisterAssetTargets()
    return id
end

-- Called when a bar is deleted here: this character no longer uses its
-- entry (the entry stays in the library).
function L.Dropped(cfg)
    local e = type(cfg) == "table" and L.Get(cfg.libraryId)
    if not e then return end
    for _, other in pairs(AR.db and AR.db.bars or {}) do
        if other ~= cfg and type(other) == "table" and other.libraryId == e.id then return end
    end
    if type(e.users) == "table" then e.users[L.MyKey()] = nil end
end

-- Deletes an entry no character uses. Returns true when it was deleted.
function L.Delete(lid)
    local lib = L.DB()
    local e = L.Get(lid)
    if not e then return false end
    if type(e.users) == "table" and next(e.users) then return false end
    lib.entries[lid] = nil
    return true
end

-- The line shown on a bar's editor about where it is shared, and whether
-- it is shared now.
function L.SharedNote(cfg)
    local lid = cfg and cfg.libraryId
    if not lid or not L.Get(lid) then return "", false end
    local others = L.OtherUsers(lid)
    if #others > 0 then
        return ("|cffffd100Shared with|r %s|cffffd100. Changes show on them too.|r"):format(AV.JoinNames(others)), true
    end
    return "Only on this character. Your others can use it too, from + New.", false
end
