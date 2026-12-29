-- NyxStudio/Modules/CastBar/Appearances.lua
-- Last updated: December 28, 2026 8:17pm Pacific
--
-- Cast bar appearances: the look of the bar (AV.LOOK_FIELDS.castbar)
-- kept apart from where it sits. Default is one appearance shared by
-- every character on the account; a character can also have bars of its
-- own, and each of its specs uses one bar: one of those, Default, or none.
-- The Specs ticks under Visibility decide which (Ap.Assign).
-- All of them are saved account-wide, so any character can copy any
-- other character's appearance. Also the player's saved presets (looks
-- kept under a name, to load into any appearance) and the export and
-- import strings.
--
-- The bar itself still draws from AC.db (per character): the active
-- appearance's look is copied into AC.db at login, on a spec change and
-- when an appearance is saved.

local ADDON_NAME, NS = ...
local AV = NS.AV
local AC = NS:Module("castbar")

local Ap = {}
AC.Appearances = Ap

-- The start of an exported string, with the format's version.
Ap.EXPORT_PREFIX = "!NYXCB:1!"

-- Returns a deep copy of v.
local function Copy(v)
    if type(v) ~= "table" then return v end
    local out = {}
    for k, x in pairs(v) do out[k] = Copy(x) end
    return out
end
Ap.Copy = Copy

-- Returns true when a and b hold the same values, tables compared deeply.
local function Same(a, b)
    if type(a) ~= type(b) then return false end
    if type(a) ~= "table" then return a == b end
    for k, v in pairs(a) do
        if not Same(v, b[k]) then return false end
    end
    for k in pairs(b) do
        if a[k] == nil then return false end
    end
    return true
end
Ap.Same = Same

--------------------------------------------------------------------------
-- This character
--------------------------------------------------------------------------

-- Returns "Name-Realm" for this character.
function Ap.CharKey()
    local name = (UnitName and UnitName("player")) or "Unknown"
    local realm = (GetNormalizedRealmName and GetNormalizedRealmName())
        or (GetRealmName and GetRealmName()) or "UnknownRealm"
    return name .. "-" .. realm
end

-- Returns the game's spec functions: C_SpecializationInfo's, or the older
-- global ones. Either can be missing (World of Warcraft: Forever may have
-- no specs), and then every spec question answers nil.
local function SpecFunctions()
    local SI = type(C_SpecializationInfo) == "table" and C_SpecializationInfo or nil
    return SI and SI.GetSpecialization or GetSpecialization,
        SI and SI.GetSpecializationInfo or GetSpecializationInfo
end

-- Returns this character's specs as a list of { id, name, icon }, in the
-- game's order. Empty when the game has no specs or has not loaded them.
function Ap.ClassSpecs()
    local out = {}
    local _, getInfo = SpecFunctions()
    if type(getInfo) ~= "function" then return out end
    local n = 4
    if type(GetNumSpecializations) == "function" then
        local ok, count = pcall(GetNumSpecializations)
        if ok and type(count) == "number" then n = count end
    end
    for i = 1, n do
        local ok, id, name, _, icon = pcall(getInfo, i)
        if ok and type(id) == "number" and type(name) == "string" then
            out[#out + 1] = { id = id, name = name, icon = icon }
        end
    end
    return out
end

-- Returns the spec ID this character is in now, or nil.
function Ap.CurrentSpecID()
    local getSpec, getInfo = SpecFunctions()
    if type(getSpec) ~= "function" or type(getInfo) ~= "function" then return nil end
    local ok, index = pcall(getSpec)
    if not ok or type(index) ~= "number" then return nil end
    local ok2, id = pcall(getInfo, index)
    if ok2 and type(id) == "number" then return id end
    return nil
end

--------------------------------------------------------------------------
-- Saved appearances
-- NyxStudioDB.castbarLooks (account-wide):
--   default    the shared look
--   chars["Name-Realm"] = {
--     name, class (the class token), className, migrated,
--     specs = { { id, name, icon }, ... }   every spec of the class
--     own[id] = look     this character's own bars. id is a spec ID for
--                        bars from before December 28, 2026 (that spec
--                        uses it unless use says otherwise), 900001 and up
--                        for new ones, 800000 + spec ID for a spec HUD's
--     names[id] = name   a bar's name, when it isn't a spec's
--     use[specID] = id, "default" or "none"
--   }
--   named[name] = look    the player's saved presets, by name
--------------------------------------------------------------------------

-- Returns the saved appearances, creating the table when needed.
function Ap.Data()
    local db = NS:GetDB()
    if type(db.castbarLooks) ~= "table" then db.castbarLooks = {} end
    local data = db.castbarLooks
    if type(data.chars) ~= "table" then data.chars = {} end
    if data.default ~= nil and type(data.default) ~= "table" then data.default = nil end
    if type(data.named) ~= "table" then data.named = {} end
    return data
end

-- Returns this character's entry, creating it when needed.
function Ap.CharEntry()
    local data = Ap.Data()
    local key = Ap.CharKey()
    local e = data.chars[key]
    if type(e) ~= "table" then
        e = {}
        data.chars[key] = e
    end
    if type(e.own) ~= "table" then e.own = {} end
    if type(e.specs) ~= "table" then e.specs = {} end
    return e
end

-- Records this character's name, class and specs on its entry, so other
-- characters can list them.
function Ap.RecordCharacter()
    local e = Ap.CharEntry()
    e.name = (UnitName and UnitName("player")) or e.name
    if UnitClass then
        local ok, className, classToken = pcall(UnitClass, "player")
        if ok then e.className, e.class = className or e.className, classToken or e.class end
    end
    local specs = Ap.ClassSpecs()
    if #specs > 0 then e.specs = specs end
    return e
end

-- Returns the look of a key: "default", "spec:<specID>" (this character),
-- "char:<Name-Realm>:<specID>" (any character) or "named:<name>" (a saved
-- preset). nil when there is none.
function Ap.GetLook(key)
    local data = Ap.Data()
    if key == "default" then return data.default end
    local named = type(key) == "string" and key:match("^named:(.+)$")
    if named then return data.named[named] end
    local specID = type(key) == "string" and tonumber(key:match("^spec:(%d+)$"))
    if specID then return Ap.CharEntry().own[specID] end
    local charKey, id = nil, nil
    if type(key) == "string" then charKey, id = key:match("^char:(.+):(%d+)$") end
    if charKey then
        local e = data.chars[charKey]
        return type(e) == "table" and type(e.own) == "table" and e.own[tonumber(id)] or nil
    end
    return nil
end

-- Saves look (copied) under key: "default" or "spec:<specID>".
function Ap.SetLook(key, look)
    if type(look) ~= "table" then return end
    if key == "default" then
        Ap.Data().default = Copy(look)
        return
    end
    local specID = type(key) == "string" and tonumber(key:match("^spec:(%d+)$"))
    if specID then Ap.CharEntry().own[specID] = Copy(look) end
end

--------------------------------------------------------------------------
-- Saved presets
-- Looks the player saved under a name of their own, account-wide. A
-- preset is a copy: loading one into an appearance and changing it does
-- not change the preset.
--------------------------------------------------------------------------

-- The group the saved presets are listed under.
Ap.NAMED_GROUP = "Your presets"

-- Returns the saved presets' names, in alphabetical order.
function Ap.NamedNames()
    local names = {}
    for name, look in pairs(Ap.Data().named) do
        if type(name) == "string" and type(look) == "table" then names[#names + 1] = name end
    end
    table.sort(names, function(a, b)
        local la, lb = a:lower(), b:lower()
        if la == lb then return a < b end
        return la < lb
    end)
    return names
end

-- Returns the saved preset called name, or nil.
function Ap.GetNamed(name)
    local look = type(name) == "string" and Ap.Data().named[name] or nil
    return type(look) == "table" and look or nil
end

-- Saves look (copied) as the preset called name, replacing one with the
-- same name. Returns the trimmed name, or nil when there is no name or
-- no look.
function Ap.SaveNamed(name, look)
    if type(look) ~= "table" then return nil end
    name = tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" then return nil end
    Ap.Data().named[name] = Copy(look)
    return name
end

-- Deletes the saved preset called name. Returns true when there was one.
function Ap.DeleteNamed(name)
    local named = Ap.Data().named
    if named[name] == nil then return false end
    named[name] = nil
    return true
end

--------------------------------------------------------------------------
-- Which spec uses which bar
--------------------------------------------------------------------------

Ap.FIRST_ID, Ap.HUD_ID = 900001, 800000

-- Returns what a spec of a character entry (this character's by default)
-- uses: a bar's id, "default" or "none".
function Ap.UseOf(specID, e)
    e = e or Ap.CharEntry()
    local own = type(e.own) == "table" and e.own or {}
    local u = type(e.use) == "table" and e.use[specID] or nil
    if u == "none" or u == "default" then return u end
    if u ~= nil and own[u] then return u end
    if u == nil and own[specID] then return specID end
    return "default"
end

-- Puts a spec on a bar's id, "default" or "none".
function Ap.Assign(specID, what)
    local e = Ap.CharEntry()
    if type(e.use) ~= "table" then e.use = {} end
    e.use[specID] = what
end

-- Returns this character's specs that use a bar: { id, name, icon }.
function Ap.UsersOf(what)
    local e, out = Ap.CharEntry(), {}
    for _, spec in ipairs(e.specs) do
        if Ap.UseOf(spec.id, e) == what then out[#out + 1] = spec end
    end
    return out
end

-- Returns true when the spec being played has no cast bar.
function Ap.NoBar()
    local specID = Ap.CurrentSpecID()
    return specID ~= nil and Ap.UseOf(specID) == "none"
end

-- Returns the ids of this character's own bars: its specs' in the game's
-- order, then the others.
function Ap.BarIDs()
    local e, out, seen = Ap.CharEntry(), {}, {}
    for _, spec in ipairs(e.specs) do
        if e.own[spec.id] then out[#out + 1] = spec.id; seen[spec.id] = true end
    end
    local rest = {}
    for id in pairs(e.own) do if not seen[id] then rest[#rest + 1] = id end end
    table.sort(rest)
    for _, id in ipairs(rest) do out[#out + 1] = id end
    return out
end

function Ap.HasBar(id) return id ~= nil and Ap.CharEntry().own[id] ~= nil end

-- Returns a bar's name (of character entry e).
function Ap.BarName(id, e)
    e = e or Ap.CharEntry()
    if type(e.names) == "table" and e.names[id] then return e.names[id] end
    for _, spec in ipairs(type(e.specs) == "table" and e.specs or {}) do
        if spec.id == id then return spec.name end
    end
    return "Cast bar"
end

function Ap.SetBarName(id, name)
    local e = Ap.CharEntry()
    if type(e.names) ~= "table" then e.names = {} end
    e.names[id] = name
end

-- Makes a bar with a look and returns its id.
function Ap.AddBar(look, name)
    local e, id = Ap.CharEntry(), Ap.FIRST_ID
    while e.own[id] do id = id + 1 end
    e.own[id] = Copy(look)
    Ap.SetBarName(id, name)
    return id
end

-- Deletes a bar. The specs that used it have no cast bar until another is
-- ticked for them.
function Ap.DeleteBar(id)
    local e = Ap.CharEntry()
    for _, spec in ipairs(Ap.UsersOf(id)) do Ap.Assign(spec.id, "none") end
    e.own[id] = nil
    if type(e.names) == "table" then e.names[id] = nil end
end

-- A spec HUD's cast bar: a bar of its own that the spec uses while the HUD
-- is on. BorrowSpec returns what ReturnSpec needs to put things back.
function Ap.BorrowSpec(specID, look, name)
    local e = Ap.CharEntry()
    local was = type(e.use) == "table" and e.use[specID] or false
    local id = Ap.HUD_ID + specID
    e.own[id] = Copy(look)
    Ap.SetBarName(id, name)
    Ap.Assign(specID, id)
    return was
end
function Ap.ReturnSpec(specID, was)
    local e, id = Ap.CharEntry(), Ap.HUD_ID + specID
    if type(e.use) == "table" and e.use[specID] == id then e.use[specID] = was or nil end
    e.own[id] = nil
    if type(e.names) == "table" then e.names[id] = nil end
end

-- Once per character: the spec ticks used to only hide the bar, and each
-- spec had a bar of its own whatever they said. A spec that was unticked
-- has no bar now. A bar that is the same as a saved preset takes its name.
function Ap.MoveToBars()
    local e, db = Ap.CharEntry(), AC.db
    -- The first Delete (earlier the same day) turned the whole bar off.
    if db.deleted then db.enabled = true end
    db.deleted = nil
    if e.barsMoved or #e.specs == 0 then return end
    e.barsMoved = true
    local lo = type(db.loadOn) == "table" and db.loadOn or nil
    if lo and type(lo.specs) == "table" then
        if next(lo.specs) then
            for _, spec in ipairs(e.specs) do
                if not lo.specs[spec.id] then Ap.Assign(spec.id, "none") end
            end
        end
        lo.specs = nil
        if not next(lo) then db.loadOn = nil end
    end
    for id, look in pairs(e.own) do
        for name, saved in pairs(Ap.Data().named) do
            if Same(look, saved) then Ap.SetBarName(id, name) break end
        end
    end
end

-- Returns the key of the appearance this character shows now: the bar its
-- current spec uses ("spec:<id>"), or "default".
function Ap.ActiveKey()
    local specID = Ap.CurrentSpecID()
    local u = specID and Ap.UseOf(specID)
    if type(u) == "number" then return "spec:" .. u end
    return "default"
end

-- Returns true when this character's spec specID has its own appearance.
function Ap.HasOwn(specID)
    return type(Ap.UseOf(specID)) == "number"
end

-- Gives spec specID its own appearance, starting as a copy of Default.
function Ap.GiveOwn(specID)
    local data = Ap.Data()
    Ap.CharEntry().own[specID] = Copy(data.default or AV.SnapshotLook("castbar", AC.db or AC.CreateDefaultCastBarConfig()))
    Ap.ApplyActive()
end

-- Removes spec specID's own appearance; the spec uses Default again.
function Ap.UseDefault(specID)
    Ap.CharEntry().own[specID] = nil
    Ap.ApplyActive()
end

-- Returns how many specs, on every character this account has recorded,
-- use Default.
function Ap.CountUsingDefault()
    local n = 0
    for _, e in pairs(Ap.Data().chars) do
        if type(e) == "table" and type(e.specs) == "table" then
            for _, spec in ipairs(e.specs) do
                if Ap.UseOf(spec.id, e) == "default" then n = n + 1 end
            end
        end
    end
    return n
end

-- Returns the name of a spec of a character entry, or "Spec <id>".
local function SpecName(e, id)
    for _, spec in ipairs(type(e.specs) == "table" and e.specs or {}) do
        if spec.id == id then return spec.name, spec.icon end
    end
    return "Spec " .. tostring(id), nil
end
Ap.SpecName = SpecName

-- Returns every saved cast bar on the account, for Load a preset: a
-- list of { key, group, text, icon, here } where group is Ap.NAMED_GROUP
-- (the saved presets, first), "Shared", a character's "Name (Class)" or
-- "Presets" (the built-in ones). This character comes first after Shared.
function Ap.ListAll()
    local data = Ap.Data()
    local out = {}
    for _, name in ipairs(Ap.NamedNames()) do
        out[#out + 1] = { key = "named:" .. name, group = Ap.NAMED_GROUP, text = name }
    end
    if data.default then
        out[#out + 1] = { key = "default", group = "Shared", text = "Default" }
    end
    local me = Ap.CharKey()
    local keys = {}
    for k in pairs(data.chars) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b)
        if a == me then return true elseif b == me then return false end
        return a < b
    end)
    for _, k in ipairs(keys) do
        local e = data.chars[k]
        if type(e) == "table" and type(e.own) == "table" then
            local ids = {}
            for id in pairs(e.own) do ids[#ids + 1] = id end
            table.sort(ids)
            local group = AV.CharLabel(k, false, e.class)
            for _, id in ipairs(ids) do
                local _, icon = SpecName(e, id)
                local name = Ap.BarName(id, e)
                out[#out + 1] = { key = "char:" .. k .. ":" .. id, group = group, text = name, icon = icon, here = k == me }
            end
        end
    end
    for i, p in ipairs(AV.GetLookPresets and AV.GetLookPresets("castbar") or {}) do
        out[#out + 1] = { key = "preset:" .. i, group = "Presets", text = p.name, look = p.look, category = p.category, user = p.user }
    end
    return out
end

--------------------------------------------------------------------------
-- Putting the active appearance on the bar
--------------------------------------------------------------------------

-- Copies the active appearance's look into the bar's settings (AC.db) and
-- redraws the bar. Tells the tab (AC.onAppearanceChanged).
function Ap.ApplyActive()
    if not AC.db then return end
    local look = Ap.GetLook(Ap.ActiveKey())
    if look then
        AV.ApplyLook("castbar", AC.db, look)
        AC.FillDefaults(AC.db)
    end
    if AC.Refresh then AC.Refresh() end
    if AC.onAppearanceChanged then pcall(AC.onAppearanceChanged) end
end

-- Saves the bar's current look (AC.db) into the active appearance. Used
-- when something outside the tab changes the bar's look (the Viewer's
-- "Use for").
function Ap.SaveActiveFromBar()
    if not AC.db then return end
    Ap.SetLook(Ap.ActiveKey(), AV.SnapshotLook("castbar", AC.db))
end

-- Sets up the saved appearances the first time a character logs in with
-- this version, so nothing changes on screen:
--   the first character's look becomes Default;
--   any later character whose look differs from Default keeps it, as an
--   own appearance for every spec of its class.
-- A character whose look differs from Default is set up only once its
-- specs are known; until then its look is left as it is. Returns true
-- when the character is set up.
function Ap.Migrate()
    local data = Ap.Data()
    local e = Ap.RecordCharacter()
    if e.migrated then return true end
    local look = AV.SnapshotLook("castbar", AC.db)
    if not data.default then
        data.default = look
        e.migrated = true
    elseif Same(look, data.default) then
        e.migrated = true
    elseif #e.specs > 0 then
        for _, spec in ipairs(e.specs) do
            if not e.own[spec.id] then e.own[spec.id] = Copy(look) end
        end
        e.migrated = true
    end
    return e.migrated == true
end

-- Sets the character up when needed and shows its active appearance.
-- Runs at login (before the bar is built), on entering the world and on
-- a spec change.
function Ap.Sync()
    if not AC.db then return end
    if Ap.Migrate() then
        Ap.MoveToBars()
        Ap.ApplyActive()
    end
end

-- Runs when the bar is about to be built at login.
function Ap.OnLogin()
    Ap.ready = true
    Ap.Sync()
end

--------------------------------------------------------------------------
-- Export and import
-- An exported string is EXPORT_PREFIX followed by the look, serialized
-- with LibSerialize, deflate-compressed and made printable with
-- LibDeflate. It holds only the look; where the bar sits is never in it.
--------------------------------------------------------------------------

local function Libs()
    local LD = LibStub and LibStub:GetLibrary("LibDeflate", true)
    local LS = LibStub and LibStub:GetLibrary("LibSerialize", true)
    return LD, LS
end

-- Returns the export string for look, or nil and a message.
function Ap.Export(look)
    local LD, LS = Libs()
    if not (LD and LS) then return nil, "the export libraries are missing." end
    local ok, out = pcall(function()
        local raw = LS:Serialize({ v = 1, look = AV.SnapshotLook("castbar", look) })
        return LD:EncodeForPrint(LD:CompressDeflate(raw))
    end)
    if not ok or type(out) ~= "string" then return nil, "the appearance could not be exported." end
    return Ap.EXPORT_PREFIX .. out
end

-- Returns true when every value of t is a number (a color).
local function IsColor(t)
    if type(t) ~= "table" or type(t[1]) ~= "number" or type(t[2]) ~= "number" or type(t[3]) ~= "number" then return false end
    return t[4] == nil or type(t[4]) == "number"
end

-- Returns a clean look from an imported one: only look fields, each of
-- the same kind as the default's (colors with numbers only), sizes kept
-- to what the tab allows. A field that fails is left out, so the default
-- fills it in.
function Ap.CleanLook(look)
    local defaults = AC.CreateDefaultCastBarConfig()
    local out = {}
    if type(look) ~= "table" then return out end
    for _, k in ipairs(AV.LOOK_FIELDS.castbar) do
        local v, d = look[k], defaults[k]
        if v ~= nil then
            if type(d) == "table" and type(d[1]) == "number" then
                if IsColor(v) then out[k] = { v[1], v[2], v[3], v[4] } end
            elseif d == nil then
                -- Fields with no default (the art layer) are kept when
                -- they are tables, with each setting of an art layer's
                -- kind.
                if type(v) == "table" then
                    out[k] = Copy(v)
                    if AV.MatchKindsDeep and AV.CreateDefaultArtLayerConfig then AV.MatchKindsDeep(out[k], AV.CreateDefaultArtLayerConfig()) end
                end
            elseif type(v) == type(d) then
                out[k] = Copy(v)
            end
        end
    end
    if type(out.width) == "number" then out.width = math.max(20, math.min(1000, out.width)) end
    if type(out.height) == "number" then out.height = math.max(4, math.min(300, out.height)) end
    if type(out.model) == "table" then
        local m = out.model
        if m.kind ~= "SPELLVISUAL" and m.kind ~= "FILEID" then m.kind, m.id = "NONE", 0 end
        m.id = tonumber(m.id) or 0
    end
    return out
end

-- Reads an export string. Returns a clean look, or nil and a message.
function Ap.Import(text)
    if type(text) ~= "string" then return nil, "there is nothing to import." end
    text = text:gsub("^%s+", ""):gsub("%s+$", "")
    if text == "" then return nil, "there is nothing to import." end
    if text:sub(1, #Ap.EXPORT_PREFIX) ~= Ap.EXPORT_PREFIX then
        return nil, "this is not a NyxStudio cast bar string."
    end
    local L = AV.IMPORT_LIMITS
    if L and #text > L.textLength then return nil, "the string is far longer than any setting needs." end
    local LD, LS = Libs()
    if not (LD and LS) then return nil, "the import libraries are missing." end
    local ok, ok2, data = pcall(function()
        local raw = LD:DecompressDeflate(LD:DecodeForPrint(text:sub(#Ap.EXPORT_PREFIX + 1)))
        if type(raw) ~= "string" or (L and #raw > L.rawLength) then return false end
        return LS:Deserialize(raw)
    end)
    if not ok or not ok2 or type(data) ~= "table" or type(data.look) ~= "table" then
        return nil, "the string is damaged or incomplete. Copy it again."
    end
    local look, err = data.look, nil
    if AV.CleanImportData then
        look, err = AV.CleanImportData(look)
        if not look then return nil, err end
    end
    return Ap.CleanLook(look)
end

--------------------------------------------------------------------------
-- Spec changes
--------------------------------------------------------------------------

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_SPECIALIZATION_CHANGED")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:SetScript("OnEvent", function(_, event, unit)
    if not AC.active or not AC.db or not Ap.ready then return end
    if event == "PLAYER_SPECIALIZATION_CHANGED" and unit and unit ~= "player" then return end
    Ap.Sync()
end)
