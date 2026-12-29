-- NyxStudio/Modules/Cooldowns/Core.lua
-- Last updated: December 23, 2026 9:21pm Pacific
--
-- Saved settings, profiles and startup for the Cooldowns tool. Stores
-- named profiles of the game's Cooldown Manager layout, assigns them per
-- spec or hero talent loadout, applies them on request or when the spec
-- changes, keeps an undo list for profile actions, and handles /nyxcdm.
-- The tracker bars a profile can carry are drawn by Tracker.lua.

local ADDON_NAME, NS = ...
local CD = NS:Module("cooldowns")

local Print = NS.Print

--------------------------------------------------------------------------
-- Small helpers
--------------------------------------------------------------------------

-- Returns this character's key in the saved settings, "Name-Realm".
local function CharKey()
    local name = UnitName("player") or "Unknown"
    local realm = (GetNormalizedRealmName and GetNormalizedRealmName())
        or (GetRealmName and GetRealmName())
        or "UnknownRealm"
    return name .. "-" .. realm
end

-- Returns the player's class token (for example "SHAMAN").
local function ClassToken()
    local _, classToken = UnitClass("player")
    return classToken or "UNKNOWN"
end

-- Formats a saved time for chat messages.
local function FormatTimestamp(t)
    if not t then return "an unknown time" end
    return date("%Y-%m-%d %H:%M", t)
end

-- True when the game's Cooldown Manager exists on this client and is
-- available on this character.
local function CooldownManagerReady()
    return C_CooldownViewer ~= nil
        and type(C_CooldownViewer.IsCooldownViewerAvailable) == "function"
        and C_CooldownViewer.IsCooldownViewerAvailable() == true
end

CD.CharKey = CharKey
CD.ClassToken = ClassToken
CD.CooldownManagerReady = CooldownManagerReady

--------------------------------------------------------------------------
-- Spec and hero talent loadout
--------------------------------------------------------------------------

-- Returns the game's spec functions: C_SpecializationInfo's (12.x), or
-- the older global ones when those are all there is.
local function SpecFunctions()
    local SI = type(C_SpecializationInfo) == "table" and C_SpecializationInfo or nil
    local getSpec = SI and SI.GetSpecialization or GetSpecialization
    local getInfo = SI and SI.GetSpecializationInfo or GetSpecializationInfo
    return getSpec, getInfo
end
CD.SpecFunctions = SpecFunctions

-- Returns specIndex (1 to 4), specID and specName, or nil when spec
-- information is not available yet (very early in login).
function CD.GetCurrentSpec()
    local getSpec, getInfo = SpecFunctions()
    if type(getSpec) ~= "function" then return nil end
    local ok, specIndex = pcall(getSpec)
    if not ok or not specIndex then return nil end
    if type(getInfo) ~= "function" then return specIndex, nil, nil end
    local ok2, specID, specName = pcall(getInfo, specIndex)
    if not ok2 then return specIndex, nil, nil end
    return specIndex, specID, specName
end

-- Returns the active hero talent tree id, or nil when none is chosen or
-- the API is missing.
function CD.GetCurrentHeroSpecID()
    if not C_ClassTalents or type(C_ClassTalents.GetActiveHeroTalentSpec) ~= "function" then
        return nil
    end
    local ok, id = pcall(C_ClassTalents.GetActiveHeroTalentSpec)
    if not ok or not id or id == 0 then return nil end
    return id
end

-- Returns a display name for a hero talent tree id: the game's name when
-- it gives one, otherwise "Hero Loadout #<id>".
function CD.ResolveHeroSpecLabel(heroSpecID)
    if not heroSpecID then return nil end
    if C_Traits and type(C_Traits.GetSubTreeInfo) == "function" then
        local ok, info = pcall(C_Traits.GetSubTreeInfo, heroSpecID)
        if ok and type(info) == "table" and type(info.name) == "string" and info.name ~= "" then
            return info.name
        end
    end
    return "Hero Loadout #" .. tostring(heroSpecID)
end

-- Returns the name of the talent loadout last chosen for the current
-- spec, or nil when the game does not report one.
function CD.GetCurrentLoadoutName()
    local _, specID = CD.GetCurrentSpec()
    if not specID or not C_ClassTalents or type(C_ClassTalents.GetLastSelectedSavedConfigID) ~= "function" then
        return nil
    end
    local ok, configID = pcall(C_ClassTalents.GetLastSelectedSavedConfigID, specID)
    if not ok or type(configID) ~= "number" then return nil end
    if not C_Traits or type(C_Traits.GetConfigInfo) ~= "function" then return nil end
    local ok2, info = pcall(C_Traits.GetConfigInfo, configID)
    if ok2 and type(info) == "table" and type(info.name) == "string" and info.name ~= "" then
        return info.name
    end
    return nil
end

-- Returns the key an assignment is saved under: "<specIndex>" for a whole
-- spec, or "<specIndex>:<heroSpecID>" for one hero loadout. The hero
-- loadout key is the more specific one and is checked first.
function CD.AssignmentKey(specIndex, heroSpecID)
    if not specIndex then return nil end
    if heroSpecID then
        return tostring(specIndex) .. ":" .. tostring(heroSpecID)
    end
    return tostring(specIndex)
end

-- Returns the assignment key for the current spec and hero loadout.
function CD.CurrentAssignmentKey()
    local specIndex = CD.GetCurrentSpec()
    return CD.AssignmentKey(specIndex, CD.GetCurrentHeroSpecID())
end

--------------------------------------------------------------------------
-- Saved settings
-- NyxStudioCooldownsDB is account-wide, so every character on the account
-- shares the profiles. Each character's assignments and tracker bars live
-- in db.chars["Name-Realm"].
--------------------------------------------------------------------------

-- Converts settings that hold a single layout (db.master) to profiles:
-- the layout becomes the "Default" profile, and the data is marked as
-- version 2.
local function MigrateV1ToV2(db)
    db.profiles = db.profiles or {}
    db.profileOrder = db.profileOrder or {}

    if db.master then
        local name = "Default"
        db.profiles[name] = {
            data = db.master.data,
            savedBy = db.master.savedBy,
            savedAt = db.master.savedAt,
            rev = db.master.rev or 1,
            note = "Moved here from the older single shared layout.",
        }
        table.insert(db.profileOrder, name)
        db.master = nil

        -- Each character that had applied the single layout counts as
        -- being on the Default profile.
        for _, entry in pairs(db.chars or {}) do
            if entry.appliedRev then
                entry.appliedProfile = name
            end
        end
    end

    db.version = 2
end

-- Points tracker bars that were attached to a frame of one of the older
-- separate addons at that frame's current name, both on characters and
-- inside profiles.
local function RenameOldAnchors(db)
    if type(NS.CurrentFrameName) ~= "function" then return end
    local function fix(bars)
        if type(bars) ~= "table" then return end
        for _, cfg in pairs(bars) do
            if type(cfg) == "table" and cfg.anchorFrameName then
                cfg.anchorFrameName = NS.CurrentFrameName(cfg.anchorFrameName)
            end
        end
    end
    for _, entry in pairs(db.chars or {}) do
        if type(entry) == "table" then fix(entry.trackerBars) end
    end
    for _, profile in pairs(db.profiles or {}) do
        if type(profile) == "table" and type(profile.tracker) == "table" then fix(profile.tracker.bars) end
    end
end

-- Creates NyxStudioCooldownsDB when it is missing, converts single-layout
-- settings and fills in missing defaults. The per-tool ElvUI setting is
-- dropped; the Home tab's ElvUI setting is used instead.
local function InitDB()
    if type(NyxStudioCooldownsDB) ~= "table" then
        NyxStudioCooldownsDB = {}
    end
    local db = NyxStudioCooldownsDB
    if db.version == nil or db.version < 2 then
        MigrateV1ToV2(db)
    end
    if db.autoApply == nil then db.autoApply = true end
    if NS.CarryElvUI then NS:CarryElvUI(db.matchElvUI) end
    db.matchElvUI = nil
    if type(db.profiles) ~= "table" then db.profiles = {} end
    if type(db.profileOrder) ~= "table" then db.profileOrder = {} end
    if type(db.chars) ~= "table" then db.chars = {} end
    RenameOldAnchors(db)
    CD.db = db
end

-- Returns this character's saved entry and its key, creating the entry
-- and its tables when missing.
local function GetCharEntry()
    if not CD.db then InitDB() end
    local key = CharKey()
    local entry = CD.db.chars[key]
    if not entry then
        entry = {}
        CD.db.chars[key] = entry
    end
    entry.classToken = ClassToken()
    if type(entry.assignments) ~= "table" then entry.assignments = {} end
    if type(entry.trackerBars) ~= "table" then entry.trackerBars = {} end
    if entry.trackerNextId == nil then entry.trackerNextId = 1 end
    return entry, key
end
CD.GetCharEntry = GetCharEntry

-- Returns a deep copy of a plain table.
local function DeepCopy(t)
    if type(t) ~= "table" then return t end
    local out = {}
    for k, v in pairs(t) do out[k] = DeepCopy(v) end
    return out
end

--------------------------------------------------------------------------
-- Undo list
-- Holds restore functions for the bulk actions: applying a profile or an
-- effect pack, deleting a profile and renaming one. Small edits are not
-- recorded. The list lives in memory only, so it is empty after a reload.
--------------------------------------------------------------------------

local UNDO_STACK_LIMIT = 10
CD.undoStack = {}

-- Adds an undo entry and drops the oldest once the list is over its limit.
function CD.PushUndo(label, restoreFn)
    table.insert(CD.undoStack, { label = label, restore = restoreFn, time = time() })
    while #CD.undoStack > UNDO_STACK_LIMIT do
        table.remove(CD.undoStack, 1)
    end
end

-- Returns whether there is something to undo and the newest entry's label.
function CD.CanUndo()
    local top = CD.undoStack[#CD.undoStack]
    return top ~= nil, top and top.label
end

-- Removes and runs the newest undo entry. Returns true and its label, or
-- false and a message.
function CD.Undo()
    local top = table.remove(CD.undoStack)
    if not top then return false, "there is nothing to undo." end
    local ok, err = pcall(top.restore)
    if not ok then
        return false, "the undo failed: " .. tostring(err)
    end
    return true, top.label
end

-- Captures everything an apply changes (the Cooldown Manager layout, the
-- tracker bars, and which profile and revision this character counts as
-- applied) and returns a function that puts it back.
function CD.SnapshotApplyState()
    local entry = GetCharEntry()
    local prevLayoutData
    if CooldownManagerReady() then
        local ok, data = pcall(C_CooldownViewer.GetLayoutData)
        if ok and type(data) == "string" and data ~= "" then prevLayoutData = data end
    end
    local prevTrackerBars = DeepCopy(entry.trackerBars)
    local prevAppliedProfile = entry.appliedProfile
    local prevAppliedRev = entry.appliedRev

    return function()
        if prevLayoutData and CooldownManagerReady() then
            pcall(C_CooldownViewer.SetLayoutData, prevLayoutData)
        end
        if CD.Tracker and CD.Tracker.ReplaceAllBars then
            CD.Tracker.ReplaceAllBars(prevTrackerBars or {})
        end
        entry.appliedProfile = prevAppliedProfile
        entry.appliedRev = prevAppliedRev
    end
end

--------------------------------------------------------------------------
-- Spell picker list
-- The spellbook, the active spec's talent tree (taken or not, with its
-- hero talents) and the PvP talents.
--------------------------------------------------------------------------

-- Returns { spellID, name, icon, general } for each known spell of the
-- active spec, sorted by name. general is true for the spellbook's first
-- line (when it has more than one), which holds the general spells and
-- racials. Passive, off-spec and guild spells, flyouts and other entries
-- are left out. Returns an empty table when the spellbook API is missing.
function CD.GetKnownSpellList()
    local out = {}
    if not (C_SpellBook and type(C_SpellBook.GetNumSpellBookSkillLines) == "function"
        and type(C_SpellBook.GetSpellBookSkillLineInfo) == "function"
        and type(C_SpellBook.GetSpellBookItemInfo) == "function") then
        return out
    end

    local spellBank = (Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player) or 0
    local wantType = (Enum and Enum.SpellBookItemType and Enum.SpellBookItemType.Spell) or 1

    local ok, numLines = pcall(C_SpellBook.GetNumSpellBookSkillLines)
    if not ok or type(numLines) ~= "number" then return out end

    local seen = {}
    for lineIndex = 1, numLines do
        local okLine, lineInfo = pcall(C_SpellBook.GetSpellBookSkillLineInfo, lineIndex)
        if okLine and type(lineInfo) == "table" and not lineInfo.isGuild then
            local offset = lineInfo.itemIndexOffset or 0
            local count = lineInfo.numSpellBookItems or 0
            for i = 1, count do
                local slot = offset + i
                local okItem, info = pcall(C_SpellBook.GetSpellBookItemInfo, slot, spellBank)
                if okItem and type(info) == "table"
                    and info.itemType == wantType
                    and not info.isPassive
                    and not info.isOffSpec
                    and info.spellID
                    and not seen[info.spellID] then
                    seen[info.spellID] = true
                    table.insert(out, { spellID = info.spellID, name = info.name, icon = info.iconID, general = lineIndex == 1 and numLines > 1 })
                end
            end
        end
    end

    table.sort(out, function(a, b) return (a.name or "") < (b.name or "") end)
    return out
end

-- Calls fn(...) inside pcall and returns its first result, or nil when
-- fn is missing, fails or gives a hidden value.
local function Call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, ...)
    if not ok then return nil end
    if type(issecretvalue) == "function" then
        local okS, secret = pcall(issecretvalue, v)
        if okS and secret then return nil end
    end
    return v
end

-- Returns the spells of the active spec's talent tree, taken or not:
-- { spellID, taken, hero, overriddenSpellID }. hero is true for nodes of
-- the spec's hero talent trees; nodes of other specs are left out. Read
-- with C_ClassTalents.GetActiveConfigID, C_Traits.GetConfigInfo,
-- GetTreeNodes, GetNodeInfo, GetEntryInfo and GetDefinitionInfo.
function CD.GetTalentTreeSpells()
    local out = {}
    if not (C_ClassTalents and C_Traits) then return out end
    local configID = Call(C_ClassTalents.GetActiveConfigID)
    if type(configID) ~= "number" then return out end
    local config = Call(C_Traits.GetConfigInfo, configID)
    local treeID = type(config) == "table" and type(config.treeIDs) == "table" and config.treeIDs[1]
    if type(treeID) ~= "number" then return out end
    local heroTrees = {}
    for _, id in ipairs(Call(C_ClassTalents.GetHeroTalentSpecsForClassSpec, configID) or {}) do heroTrees[id] = true end
    for _, nodeID in ipairs(Call(C_Traits.GetTreeNodes, treeID) or {}) do
        local node = Call(C_Traits.GetNodeInfo, configID, nodeID)
        local hero = type(node) == "table" and node.subTreeID ~= nil
        local wanted = type(node) == "table" and ((hero and heroTrees[node.subTreeID]) or (not hero and node.isVisible ~= false))
        if wanted then
            local taken = {}
            for _, e in ipairs(node.entryIDsWithCommittedRanks or {}) do taken[e] = true end
            if type(node.activeEntry) == "table" and (node.activeRank or 0) > 0 then taken[node.activeEntry.entryID] = true end
            for _, entryID in ipairs(node.entryIDs or {}) do
                local entry = Call(C_Traits.GetEntryInfo, configID, entryID)
                local defID = type(entry) == "table" and entry.definitionID
                local def = defID and Call(C_Traits.GetDefinitionInfo, defID)
                if type(def) == "table" and type(def.spellID) == "number" then
                    table.insert(out, { spellID = def.spellID, taken = taken[entryID] == true, hero = hero,
                        overriddenSpellID = type(def.overriddenSpellID) == "number" and def.overriddenSpellID or nil })
                end
            end
        end
    end
    return out
end

-- Returns the spell IDs of every PvP talent the active spec can choose,
-- from C_SpecializationInfo.GetPvpTalentSlotInfo and GetPvpTalentInfo.
function CD.GetPvpTalentSpells()
    local out, seen = {}, {}
    local SI = C_SpecializationInfo
    if type(SI) ~= "table" then return out end
    for slot = 1, 4 do
        local info = Call(SI.GetPvpTalentSlotInfo, slot)
        for _, talentID in ipairs(type(info) == "table" and info.availableTalentIDs or {}) do
            local t = Call(SI.GetPvpTalentInfo, talentID)
            if type(t) == "table" and type(t.spellID) == "number" and not seen[t.spellID] then
                seen[t.spellID] = true
                table.insert(out, t.spellID)
            end
        end
    end
    return out
end

-- Returns true when spellID is a passive spell (one you can't cast or
-- put on an action bar, such as most talents that change another spell
-- or give a proc). Read with C_Spell.IsSpellPassive, then the older
-- IsPassiveSpell. Returns false when neither can tell, so a spell is
-- only left out when the game says it is passive.
function CD.IsPassiveSpell(spellID)
    if type(spellID) ~= "number" then return false end
    local CS = type(C_Spell) == "table" and C_Spell or nil
    if CS and Call(CS.IsSpellPassive, spellID) == true then return true end
    if Call(_G.IsPassiveSpell, spellID) == true then return true end
    return false
end

-- The first action button of each bar addon, in the order they are
-- tried, with the name shown in chat.
local ACTION_BUTTONS = {
    { "ElvUI_Bar1Button1", "ElvUI" },
    { "BT4Button1", "Bartender" },
    { "DominosActionButton1", "Dominos" },
    { "ActionButton1", "the game's action bar" },
}

-- Returns the width and height (whole numbers, kept within the icon size
-- range) of the first action bar button that is showing, as it looks on
-- screen, and where it came from. Returns nil when none is found.
function CD.ActionButtonSize()
    local uiScale = UIParent and UIParent.GetEffectiveScale and UIParent:GetEffectiveScale() or 1
    local T = CD.Tracker
    local function clamp(v) return math.max(T.ICON_SIZE_MIN, math.min(T.ICON_SIZE_MAX, math.floor(v + 0.5))) end
    for _, b in ipairs(ACTION_BUTTONS) do
        local f = _G[b[1]]
        if type(f) == "table" and type(f.GetWidth) == "function" and (not f.IsVisible or f:IsVisible()) then
            local okW, bw = pcall(f.GetWidth, f)
            local okH, bh = pcall(f.GetHeight, f)
            local okS, s = pcall(f.GetEffectiveScale, f)
            if okW and okH and type(bw) == "number" and type(bh) == "number" and bw > 0 and bh > 0 then
                local k = (okS and type(s) == "number" and s > 0) and (s / uiScale) or 1
                return clamp(bw * k), clamp(bh * k), b[2]
            end
        end
    end
    return nil
end

-- The groups the spell picker shows, in order.
CD.SPELL_GROUPS = { "Known", "Talents (not taken)", "Hero talents", "PvP talents", "General and racial" }

-- Returns every spell the spell picker offers: { spellID, name, icon,
-- group }, each spell once (in the first group that has it), sorted by
-- group and then name. Known spells are the spellbook's (but its first
-- line, which goes under "General and racial") and the talents you have
-- taken; then the talents not taken, the hero talents, the PvP talents,
-- and the general spells and racials. Only spells you can cast are
-- offered: passive spells and talents are left out, while a castable
-- talent you have not taken is still listed so it can be set up ahead.
function CD.GetPickerSpellList()
    local T = CD.Tracker
    local out, seen = {}, {}
    local function add(id, group, name, icon)
        if type(id) ~= "number" or id <= 0 or seen[id] then return end
        if CD.IsPassiveSpell(id) then return end
        name = name or (T and T.GetSpellName(id))
        if not name then return end
        seen[id] = true
        table.insert(out, { spellID = id, name = name, icon = icon or (T and T.GetSpellIcon(id)) or 134400, group = group })
    end
    local book = CD.GetKnownSpellList()
    local tree = CD.GetTalentTreeSpells()
    for _, s in ipairs(book) do if not s.general then add(s.spellID, 1, s.name, s.icon) end end
    for _, t in ipairs(tree) do if t.taken and not t.hero then add(t.spellID, 1) end end
    for _, t in ipairs(tree) do if not t.taken and not t.hero then add(t.spellID, 2) end end
    for _, t in ipairs(tree) do if t.hero then add(t.spellID, 3) end end
    for _, id in ipairs(CD.GetPvpTalentSpells()) do add(id, 4) end
    for _, s in ipairs(book) do if s.general then add(s.spellID, 5, s.name, s.icon) end end
    table.sort(out, function(a, b)
        if a.group ~= b.group then return a.group < b.group end
        return a.name < b.name
    end)
    return out
end

--------------------------------------------------------------------------
-- Buff picker list
-- The buff picker offers only buffs that keep working in combat, Mythic+,
-- raids and PvP, where the game hides most auras from addons: the current
-- spec's buffs in the game's Cooldown Manager (its tracked buffs and
-- tracked bars), and auras the game says it never hides. The auras on you
-- and your target now, the ones seen recently (kept in db.seenAuras,
-- newest first) and your talents' and spells' own IDs are checked for the
-- second kind.
--------------------------------------------------------------------------

CD.SEEN_AURAS_MAX = 300
CD.BUFF_GROUPS = { "In your Cooldown Manager", "Add to your Cooldown Manager first", "Always readable" }

-- Returns the saved list of seen auras, making it or dropping bad entries
-- as needed: { spellID, name, icon, unit ("player"/"target"), harmful }.
function CD.GetSeenAuras()
    if not CD.db then return {} end
    local list = CD.db.seenAuras
    if type(list) ~= "table" then
        list = {}
        CD.db.seenAuras = list
    end
    for i = #list, 1, -1 do
        local a = list[i]
        if type(a) ~= "table" or type(a.spellID) ~= "number" or type(a.name) ~= "string" then table.remove(list, i) end
    end
    while #list > CD.SEEN_AURAS_MAX do table.remove(list) end
    return list
end

-- Returns spellID, name, icon, harmful of an aura when all are plain
-- values, or nil.
local function PlainAura(aura)
    if type(aura) ~= "table" then return nil end
    if type(issecretvalue) == "function" then
        local okT, st = pcall(issecretvalue, aura)
        if okT and st then return nil end
    end
    local id, name, icon, harmful
    if not pcall(function() id, name, icon, harmful = aura.spellId, aura.name, aura.icon, aura.isHarmful end) then return nil end
    for _, v in ipairs({ id, name, icon }) do
        if type(issecretvalue) == "function" then
            local okS, secret = pcall(issecretvalue, v)
            if not okS or secret then return nil end
        end
    end
    if type(id) ~= "number" or type(name) ~= "string" then return nil end
    return id, name, icon, harmful == true
end
CD._PlainAura = PlainAura

-- Puts an aura at the front of the seen list (moving it when it is
-- already there) and keeps the list to SEEN_AURAS_MAX.
function CD.RememberAura(aura, unit)
    local id, name, icon, harmful = PlainAura(aura)
    if not id then return end
    local list = CD.GetSeenAuras()
    for i, a in ipairs(list) do
        if a.spellID == id then
            if i == 1 then return end
            table.remove(list, i)
            break
        end
    end
    table.insert(list, 1, { spellID = id, name = name, icon = icon, unit = unit == "target" and "target" or "player", harmful = harmful })
    while #list > CD.SEEN_AURAS_MAX do table.remove(list) end
end

-- Records the auras a UNIT_AURA event added on the player or the target,
-- or every aura there on a full update. Does nothing in combat, so the
-- list never costs time in a fight.
function CD.OnUnitAura(unit, updateInfo)
    if unit ~= "player" and unit ~= "target" then return end
    if Call(InCombatLockdown) == true then return end
    if type(updateInfo) == "table" and not updateInfo.isFullUpdate and type(updateInfo.addedAuras) == "table" then
        for _, aura in ipairs(updateInfo.addedAuras) do CD.RememberAura(aura, unit) end
        return
    end
    for _, a in ipairs(CD.ReadUnitAuras(unit)) do CD.RememberAura(a.raw, unit) end
end

-- Returns the auras on a unit now, buffs then debuffs (on the target,
-- only your own debuffs): { spellID, name, icon, harmful, raw }. Hidden
-- auras are left out.
function CD.ReadUnitAuras(unit)
    local out = {}
    local byIndex = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    if type(byIndex) ~= "function" then return out end
    local filters = unit == "target" and { "HELPFUL", "HARMFUL|PLAYER" } or { "HELPFUL", "HARMFUL" }
    for _, filter in ipairs(filters) do
        for i = 1, 80 do
            local ok, aura = pcall(byIndex, unit, i, filter)
            if not ok or aura == nil then break end
            local id, name, icon = PlainAura(aura)
            if id then table.insert(out, { spellID = id, name = name, icon = icon, harmful = filter ~= "HELPFUL", raw = aura }) end
        end
    end
    return out
end

-- Returns every buff the buff picker offers: { spellID, cdmID, name,
-- icon, group, unit }, each once, by group and then by name. Groups 1 and
-- 2 are the spec's Cooldown Manager buffs (cdmID set), in the player's
-- Cooldown Manager layout or not; group 3 the auras the game never hides
-- (C_Secrets.GetSpellAuraSecrecy), found on you, on your target (your own
-- debuffs), among the auras seen recently and among your spells and
-- talents. unit is "target" for a debuff on the target.
function CD.GetBuffPickerList()
    local T = CD.Tracker
    local out, seen = {}, {}
    if not T then return out end
    local layout = T.GetCDMLayoutIDs()
    for _, cooldownID in ipairs(T.GetCDMBuffIDs()) do
        local info = T.GetCDMInfo(cooldownID)
        local spellID = T.CDMDisplaySpell(info)
        local name = spellID and T.GetSpellName(spellID)
        if name and info.isKnown ~= false then
            for _, id in ipairs(T.CDMAuraSpellIDs(info)) do seen[id] = true end
            table.insert(out, { spellID = spellID, cdmID = cooldownID, name = name, icon = T.GetSpellIcon(spellID),
                group = layout[cooldownID] and 1 or 2, unit = "player" })
        end
    end
    local function add(id, name, icon, unit)
        if type(id) ~= "number" or seen[id] or type(name) ~= "string" then return end
        seen[id] = true
        if not T.IsAlwaysReadable(id) then return end
        table.insert(out, { spellID = id, name = name, icon = icon or 134400, group = 3, unit = unit or "player" })
    end
    for _, a in ipairs(CD.ReadUnitAuras("player")) do add(a.spellID, a.name, a.icon, "player") end
    for _, a in ipairs(CD.ReadUnitAuras("target")) do add(a.spellID, a.name, a.icon, a.harmful and "target" or "player") end
    for _, a in ipairs(CD.GetSeenAuras()) do add(a.spellID, a.name, a.icon, (a.unit == "target" and a.harmful) and "target" or "player") end
    local function addSpell(id)
        local name = T.GetSpellName(id)
        if name then add(id, name, T.GetSpellIcon(id), "player") end
    end
    for _, s in ipairs(CD.GetPickerSpellList()) do addSpell(s.spellID) end
    for _, t in ipairs(CD.GetTalentTreeSpells()) do if t.overriddenSpellID then addSpell(t.overriddenSpellID) end end
    table.sort(out, function(a, b)
        if a.group ~= b.group then return a.group < b.group end
        return a.name < b.name
    end)
    return out
end

--------------------------------------------------------------------------
-- Profiles
-- db.profiles holds the profiles by name and db.profileOrder their order.
-- Profiles are shared by class (December 20, 2026): profile.class
-- is the class file name ("SHAMAN") of the characters that see it. A
-- profile saved before then gets the class of the character that saved
-- its layout, or else of the characters it is assigned to when they are
-- all one class; one that can't be told stays without a class and is
-- listed for every class, so nothing is lost. Names stay unique for the
-- account (they are the saved keys).
--------------------------------------------------------------------------

-- Gives the profiles saved before they were shared by class their class,
-- once.
function CD.SortProfilesByClass()
    local db = CD.db
    if not db or db.profilesByClass then return end
    local chars = type(db.chars) == "table" and db.chars or {}
    for name, profile in pairs(db.profiles) do
        if type(profile) == "table" and profile.class == nil then
            local saver = profile.savedBy and chars[profile.savedBy]
            if type(saver) == "table" and type(saver.classToken) == "string" then
                profile.class = saver.classToken
            else
                local classes, n = {}, 0
                for _, entry in pairs(chars) do
                    if type(entry) == "table" and type(entry.classToken) == "string" then
                        for _, v in pairs(type(entry.assignments) == "table" and entry.assignments or {}) do
                            if v == name and not classes[entry.classToken] then classes[entry.classToken] = true; n = n + 1 end
                        end
                        if entry.appliedProfile == name and not classes[entry.classToken] then classes[entry.classToken] = true; n = n + 1 end
                    end
                end
                if n == 1 then profile.class = next(classes) end
            end
        end
    end
    db.profilesByClass = true
end

-- Returns true when this character's class sees the profile.
function CD.ProfileIsMine(profile)
    return type(profile) == "table" and (profile.class == nil or profile.class == ClassToken())
end

-- Returns this class's profile names in order (and those without a
-- class), skipping names with no profile. Built-in profiles come first.
function CD.GetProfileNames()
    CD.SortProfilesByClass()
    local builtIn, own = {}, {}
    for _, name in ipairs(CD.db.profileOrder) do
        local p = CD.db.profiles[name]
        if CD.ProfileIsMine(p) then
            table.insert(p.builtIn and builtIn or own, name)
        end
    end
    for _, name in ipairs(own) do builtIn[#builtIn + 1] = name end
    return builtIn
end

-- Returns the "already exists" message for a name in use: another
-- class's profile says so.
local function NameTaken(name)
    local p = CD.db.profiles[name]
    if p and not CD.ProfileIsMine(p) then
        return "another class already has a profile named \"" .. name .. "\" (names are shared by the account)."
    end

-- Built-in profiles (December 20, 2026): ready for the Blizzard-style
-- HUDs (claude/blizzard-style-hud-plan.md in the Project). A built-in
-- profile is one NyxStudio makes and keeps up to date: it is listed first,
-- marked "built in", and can be assigned, applied and copied, but not
-- renamed, saved over or deleted (Copy makes one of your own to change).
-- CD.SetBuiltInProfile(name, fields) makes or updates one for this class
-- (fields: data, tracker, icon, note, hud = { specID }); nothing calls it
-- yet.
function CD.IsBuiltInProfile(name)
    local p = name and CD.db and CD.db.profiles[name]
    return type(p) == "table" and p.builtIn == true
end

function CD.SetBuiltInProfile(name, fields)
    name = strtrim(name or "")
    if name == "" then return false, "give the profile a name." end
    local p = CD.db.profiles[name]
    if p and not p.builtIn then return false, NameTaken(name) end
    if not p then
        p = { rev = 0, note = "" }
        CD.db.profiles[name] = p
        table.insert(CD.db.profileOrder, name)
    end
    p.builtIn = true
    p.class = ClassToken()
    for k, v in pairs(type(fields) == "table" and fields or {}) do p[k] = DeepCopy(v) end
    p.rev = (p.rev or 0) + 1
    return true
end


    return "a profile named \"" .. name .. "\" already exists."
end

-- Returns the saved profile for a name, or nil.
function CD.GetProfile(name)
    return name and CD.db.profiles[name] or nil
end

--------------------------------------------------------------------------
-- Profile icons
-- A profile can carry an icon (profile.icon, a texture file ID): one of
-- the class's spec icons or a spell's icon. A profile without one shows
-- the icon of the spec it is assigned to on this character, if any.
--------------------------------------------------------------------------

-- Returns the class's specs: { index, id, name, icon }, in spec order.
function CD.GetClassSpecs()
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
        if ok and id and type(name) == "string" then
            table.insert(out, { index = i, id = id, name = name, icon = icon })
        end
    end
    return out
end

-- Sets a profile's icon (a texture file ID), or clears it with nil.
-- Returns true, or false and a message.
function CD.SetProfileIcon(name, icon)
    local profile = CD.GetProfile(name)
    if not profile then return false, "there is no such profile." end
    if icon ~= nil and type(icon) ~= "number" then return false, "that is not an icon." end
    profile.icon = icon
    return true
end

-- Returns the icon a profile shows: its own, else the icon of the spec it
-- is assigned to on this character (the lowest spec when several), else
-- nil.
function CD.GetProfileIcon(name)
    local profile = CD.GetProfile(name)
    if not profile then return nil end
    if type(profile.icon) == "number" then return profile.icon end
    local best
    for key, assigned in pairs(GetCharEntry().assignments or {}) do
        local spec = assigned == name and tonumber(tostring(key):match("^(%d+)")) or nil
        if spec and (not best or spec < best) then best = spec end
    end
    if not best then return nil end
    for _, s in ipairs(CD.GetClassSpecs()) do
        if s.index == best then return s.icon end
    end
    return nil
end

-- Returns a profile's name with its icon in front, for menus and text.
function CD.ProfileLabel(name)
    local icon = CD.GetProfileIcon(name)
    if icon then return ("|T%s:14:14|t %s"):format(tostring(icon), name) end
    return name
end

-- Creates an empty profile. Returns true, or false and a message.
function CD.CreateProfile(name, note)
    name = strtrim(name or "")
    if name == "" then return false, "give the profile a name." end
    if CD.db.profiles[name] then return false, NameTaken(name) end
    CD.db.profiles[name] = { rev = 0, note = note or "", class = ClassToken() }
    table.insert(CD.db.profileOrder, name)
    return true
end

-- Deletes a profile and adds an undo entry that puts it back in the same
-- place. Assignments that name it stay, and count as nothing assigned
-- until the delete is undone. Returns true, or false and a message.
function CD.DeleteProfile(name)
    if not CD.db.profiles[name] then return false, "there is no such profile." end
    if CD.db.profiles[name].builtIn then return false, "a built-in profile can't be deleted." end

    local removedProfile = DeepCopy(CD.db.profiles[name])
    local removedIndex

    CD.db.profiles[name] = nil
    for i, n in ipairs(CD.db.profileOrder) do
        if n == name then
            removedIndex = i
            table.remove(CD.db.profileOrder, i)
            break
        end
    end

    CD.PushUndo("delete " .. name, function()
        CD.db.profiles[name] = removedProfile
        local insertAt = removedIndex or (#CD.db.profileOrder + 1)
        if insertAt > #CD.db.profileOrder + 1 then insertAt = #CD.db.profileOrder + 1 end
        table.insert(CD.db.profileOrder, insertAt, name)
    end)

    return true
end

-- Renames a profile in place and updates every character's assignments
-- and applied profile, without an undo entry. Returns true, or false and a
-- message.
local function RenameProfileRaw(oldName, newName)
    newName = strtrim(newName or "")
    if not CD.db.profiles[oldName] then return false, "there is no such profile." end
    if CD.db.profiles[oldName].builtIn then return false, "a built-in profile can't be renamed; Copy makes one of your own." end
    if newName == "" then return false, "give the profile a new name." end
    if CD.db.profiles[newName] then return false, NameTaken(newName) end
    CD.db.profiles[newName] = CD.db.profiles[oldName]
    CD.db.profiles[oldName] = nil
    for i, n in ipairs(CD.db.profileOrder) do
        if n == oldName then
            CD.db.profileOrder[i] = newName
            break
        end
    end
    for _, entry in pairs(CD.db.chars) do
        for k, v in pairs(entry.assignments or {}) do
            if v == oldName then entry.assignments[k] = newName end
        end
        if entry.appliedProfile == oldName then entry.appliedProfile = newName end
    end
    return true
end

-- Renames a profile and adds an undo entry that renames it back. Returns
-- true, or false and a message.
function CD.RenameProfile(oldName, newName)
    local ok, err = RenameProfileRaw(oldName, newName)
    if not ok then return false, err end
    local finalName = strtrim(newName)
    CD.PushUndo("rename " .. oldName, function()
        RenameProfileRaw(finalName, oldName)
    end)
    return true
end

-- Copies a profile under a new name at the end of the list. Returns true,
-- or false and a message.
function CD.DuplicateProfile(name, newName)
    local src = CD.db.profiles[name]
    if not src then return false, "there is no such profile." end
    newName = strtrim(newName or "")
    if newName == "" then return false, "give the copy a name." end
    if CD.db.profiles[newName] then return false, NameTaken(newName) end
    CD.db.profiles[newName] = DeepCopy(src)
    CD.db.profiles[newName].class = ClassToken()
    -- A copy of a built-in profile is the player's own.
    CD.db.profiles[newName].builtIn, CD.db.profiles[newName].hud = nil, nil
    table.insert(CD.db.profileOrder, newName)
    return true
end

-- Saves this character's current Cooldown Manager layout into the named
-- profile (creating it when missing), raises its revision and marks it as
-- applied on this character. Returns true on success.
function CD.SaveLayoutIntoProfile(name)
    if not CooldownManagerReady() then
        Print("The Cooldown Manager isn't available on this character right now.")
        Print("Turn it on first (Esc > Options > Advanced Options > Cooldown Manager, or open Edit Mode and click the Cooldown Manager), set it up the way you want, then save again.")
        return false
    end

    local ok, data = pcall(C_CooldownViewer.GetLayoutData)
    if not ok or type(data) ~= "string" or data == "" then
        Print("There is no Cooldown Manager layout to save yet.")
        return false
    end

    if not CD.db.profiles[name] then
        CD.CreateProfile(name)
    end
    if CD.db.profiles[name].builtIn then
        Print("\"" .. name .. "\" is built in, so it can't be saved over. Copy it to make one of your own.")
        return false
    end
    local profile = CD.db.profiles[name]
    if profile.class == nil then profile.class = ClassToken() end
    local rev = (profile.rev or 0) + 1
    profile.data = data
    profile.savedBy = CharKey()
    profile.savedAt = time()
    profile.rev = rev

    local entry = GetCharEntry()
    entry.appliedProfile = name
    entry.appliedRev = rev

    Print(("Saved this character's Cooldown Manager layout into \"%s\" (version %d)."):format(name, rev))
    return true
end

--------------------------------------------------------------------------
-- Assignments
-- Which profile goes with which spec or hero loadout on this character.
--------------------------------------------------------------------------

-- Assigns a profile to an assignment key on this character, or clears it
-- when profileName is nil. Returns true, or false and a message.
function CD.AssignProfile(assignKey, profileName)
    if not assignKey then return false, "no spec was found to assign to." end
    if profileName and not CD.db.profiles[profileName] then
        return false, "there is no such profile."
    end
    local entry = GetCharEntry()
    entry.assignments[assignKey] = profileName
    if CD.RefreshBarsForSpec then CD.RefreshBarsForSpec() end
    return true
end

-- Returns the profile name assigned to a key on this character, or nil.
function CD.GetAssignedProfile(assignKey)
    if not assignKey then return nil end
    return GetCharEntry().assignments[assignKey]
end

-- Returns the profile that belongs to this character's current spec: the
-- hero loadout's assignment when there is one, otherwise the whole spec's,
-- otherwise nil. Assignments whose profile is gone are skipped.
function CD.ResolveDesiredProfile()
    local specIndex = CD.GetCurrentSpec()
    if not specIndex then return nil end
    local heroSpecID = CD.GetCurrentHeroSpecID()

    local entry = GetCharEntry()
    if heroSpecID then
        local specific = entry.assignments[CD.AssignmentKey(specIndex, heroSpecID)]
        if specific and CD.db.profiles[specific] then return specific end
    end
    local general = entry.assignments[CD.AssignmentKey(specIndex)]
    if general and CD.db.profiles[general] then return general end
    return nil
end

--------------------------------------------------------------------------
-- Apply, status and switching
--------------------------------------------------------------------------

-- Applies a named profile to this character: its Cooldown Manager layout
-- when it has one, and its tracker bars when it has any. When silent is
-- true, nothing is printed and no undo entry is added. Returns true when
-- anything was applied.
function CD.ApplyProfile(name, silent)
    local profile = CD.db.profiles[name]
    if not profile then
        if not silent then Print("There is no profile named \"" .. tostring(name) .. "\".") end
        return false
    end
    if not silent and InCombatLockdown and InCombatLockdown() then
        CD.pendingManualApply = name
        Print(("You're in combat, so \"%s\" will be applied when combat ends."):format(name))
        return false
    end

    local entry = GetCharEntry()
    local restoreApplyState = CD.SnapshotApplyState()
    local appliedAnything = false

    if profile.data then
        if not CooldownManagerReady() then
            if not silent then
                Print("The Cooldown Manager isn't available on this character right now, so the layout in \"" .. name .. "\" couldn't be applied.")
            end
        else
            local ok = pcall(C_CooldownViewer.SetLayoutData, profile.data)
            if ok then
                entry.appliedRev = profile.rev
                appliedAnything = true
            elseif not silent then
                Print("The game didn't accept the layout in \"" .. name .. "\". Nothing was changed.")
            end
        end
    end

    if profile.tracker and CD.Tracker then
        CD.Tracker.LoadBarsFromProfile(profile.tracker)
        appliedAnything = true
    end

    if appliedAnything then
        entry.appliedProfile = name
        if not silent then
            CD.PushUndo("apply " .. name, restoreApplyState)
            Print(("Applied the profile \"%s\"%s."):format(name,
                profile.savedBy and (" (layout saved by " .. profile.savedBy .. " on " .. FormatTimestamp(profile.savedAt) .. ")") or ""))
        end
    elseif not silent then
        Print("The profile \"" .. name .. "\" has nothing in it yet (no saved layout and no tracker bars).")
    end

    if CD.OnTrackerChanged then pcall(CD.OnTrackerChanged) end
    return appliedAnything
end

-- Prints this character's spec, its applied and assigned profiles, the
-- switching setting and the saved profile names.
function CD.PrintStatus()
    local entry = GetCharEntry()
    local _, _, specName = CD.GetCurrentSpec()
    local heroSpecID = CD.GetCurrentHeroSpecID()

    Print(("This character: %s (%s)"):format(CharKey(), ClassToken()))
    if specName then
        Print(("Spec: %s%s"):format(specName,
            heroSpecID and (", " .. CD.ResolveHeroSpecLabel(heroSpecID)) or ""))
    end

    if entry.appliedProfile then
        Print(("Profile in use: %s"):format(entry.appliedProfile))
    else
        Print("No profile has been applied on this character yet.")
    end

    local desired = CD.ResolveDesiredProfile()
    if desired then
        if desired == entry.appliedProfile then
            Print(("Profile for this spec: %s (in use)"):format(desired))
        else
            Print(("Profile for this spec: %s (not in use yet: type /nyxcdm apply, or change spec with switching on)"):format(desired))
        end
    else
        Print("No profile is assigned to this spec yet. Type /nyxcdm assign <name>.")
    end

    if entry.autoApply == nil then
        Print(("Switch layouts on spec or loadout change: %s (account setting)"):format(CD.db.autoApply and "on" or "off"))
    else
        Print(("Switch layouts on spec or loadout change: %s (this character only)"):format(entry.autoApply and "always" or "never"))
    end

    local names = CD.GetProfileNames()
    Print(("%d profile(s) saved: %s"):format(#names, #names > 0 and table.concat(names, ", ") or "none yet"))
end

-- Turns the account-wide switching setting on or off.
function CD.SetAccountAuto(on, quiet)
    CD.db.autoApply = on and true or false
    if not quiet then
        Print(("Layouts now switch automatically on spec or loadout change: %s (account setting)."):format(on and "on" or "off"))
    end
    if CD.RefreshBarsForSpec then CD.RefreshBarsForSpec() end
end

-- Sets this character's switching: true (always), false (never), or
-- "default" to follow the account setting.
function CD.SetCharAuto(mode, quiet)
    local entry = GetCharEntry()
    if mode == "default" then
        entry.autoApply = nil
        if not quiet then Print("This character now follows the account setting for switching layouts.") end
    else
        entry.autoApply = mode and true or false
        if not quiet then
            Print(("This character now %s switches layouts automatically."):format(mode and "always" or "never"))
        end
    end
    if CD.RefreshBarsForSpec then CD.RefreshBarsForSpec() end
end

-- Erases every saved profile and every character's assignments and
-- tracker bars on the account, then starts again with defaults.
function CD.ResetAll()
    NyxStudioCooldownsDB = {}
    InitDB()
    if CD.Tracker and CD.Tracker.LoadBarsFromDB then CD.Tracker.LoadBarsFromDB() end
    if CD.OnTrackerChanged then pcall(CD.OnTrackerChanged) end
    Print("Cleared every profile and every character's assignments and tracker bars on this account.")
end

--------------------------------------------------------------------------
-- Switching on spec or hero loadout change
-- Applies the assigned profile when the spec or loadout changes. An apply
-- that falls in combat waits until combat ends.
--------------------------------------------------------------------------

local pendingAutoApply = false
local debounceTimer = nil

-- Returns whether switching is on for this character: its own setting
-- when set, otherwise the account setting.
local function WantsAuto()
    local want = GetCharEntry().autoApply
    if want == nil then want = CD.db.autoApply end
    return want
end

-- Returns true when this character's tracker bars stay hidden because the
-- current spec has no profile: switching is on, at least one spec or hero
-- loadout on this character has a profile assigned, and the current one
-- has none. A character with no assignments keeps its bars on every spec.
function CD.SpecHasNoProfile()
    if not CD.db or not WantsAuto() then return false end
    if not CD.GetCurrentSpec() then return false end
    local any = false
    for _, name in pairs(GetCharEntry().assignments or {}) do
        if name and CD.db.profiles[name] then any = true break end
    end
    if not any then return false end
    return CD.ResolveDesiredProfile() == nil
end

-- Shows or hides the tracker bars again after the spec, an assignment or
-- the switching setting changed.
local function RefreshBarsForSpec()
    if CD.Tracker and CD.Tracker.UpdateAllBarVisibility then
        pcall(CD.Tracker.UpdateAllBarVisibility)
    end
    -- Groups locked to a spec (the Nyx HUD's) show their Move mode tab
    -- only on that spec.
    if CD.Groups and CD.Groups.LayoutAll then pcall(CD.Groups.LayoutAll) end
end
CD.RefreshBarsForSpec = RefreshBarsForSpec

-- Applies the profile assigned to the current spec unless it is already
-- applied. In combat it sets pendingAutoApply instead, and the
-- PLAYER_REGEN_ENABLED handler calls this again.
local function DoAutoApplyNow()
    pendingAutoApply = false
    local desired = CD.ResolveDesiredProfile()
    if not desired then return end

    local entry = GetCharEntry()
    if entry.appliedProfile == desired then return end

    if InCombatLockdown and InCombatLockdown() then
        pendingAutoApply = true
        return
    end

    CD.ApplyProfile(desired, false)
end

-- Schedules an apply 0.4 seconds ahead and restarts the wait on each call,
-- so a loadout swap that fires several events close together applies once.
local function ScheduleAutoApply()
    if not WantsAuto() then return end
    if not CooldownManagerReady() and not CD.Tracker then return end
    if debounceTimer then debounceTimer:Cancel() end
    if C_Timer and C_Timer.NewTimer then
        debounceTimer = C_Timer.NewTimer(0.4, DoAutoApplyNow)
    else
        DoAutoApplyNow()
    end
end

local firstLoginApplyDone = false

-- Acts on its first call only: schedules an apply when the Cooldown
-- Manager is available at that moment.
local function TryFirstLoginApply()
    if firstLoginApplyDone then return end
    firstLoginApplyDone = true
    if not CooldownManagerReady() then return end
    ScheduleAutoApply()
end

--------------------------------------------------------------------------
-- Slash command
-- /nyxcdm keeps every subcommand macros use. With nothing after it, it
-- opens the Cooldowns tab.
--------------------------------------------------------------------------

-- Prints the list of subcommands.
local function PrintHelp()
    Print("/nyxcdm commands (or just /nyxcdm to open Abilities):")
    print("  /nyxcdm save [profile]: save this character's Cooldown Manager layout into a profile (default: the one for your spec)")
    print("  /nyxcdm apply [profile]: apply a profile now (default: the one for your spec); sync and load do the same")
    print("  /nyxcdm assign <profile>: use a profile for your current spec and hero loadout")
    print("  /nyxcdm profiles: list the saved profiles")
    print("  /nyxcdm status: show your spec, its profile and the switching setting")
    print("  /nyxcdm auto on|off: switch layouts automatically on spec change (account setting)")
    print("  /nyxcdm here on|off|default: the same, for this character only")
    print("  /nyxcdm reset CONFIRM: erase every profile and tracker bar on the account")
end

-- Handles /nyxcdm.
local function HandleSlash(msg)
    if not CD.db then
        Print("Abilities and Buffs is turned off. Turn it on from the Home tab, then type /reload.")
        return
    end
    msg = strtrim(msg or "")
    if msg == "" then
        NS:OpenTab("abilities")
        return
    end

    local cmd, rest = msg:match("^(%S*)%s*(.-)$")
    cmd = (cmd or ""):lower()
    rest = strtrim(rest or "")

    if cmd == "help" then
        PrintHelp()
    elseif cmd == "save" then
        local name = rest ~= "" and rest or (CD.ResolveDesiredProfile() or "Default")
        CD.SaveLayoutIntoProfile(name)
    elseif cmd == "apply" or cmd == "sync" or cmd == "load" then
        local name = rest ~= "" and rest or CD.ResolveDesiredProfile()
        if not name then
            Print("No profile is assigned to your spec, and none was named. Try /nyxcdm apply <profile>.")
        else
            CD.ApplyProfile(name, false)
        end
    elseif cmd == "assign" then
        if rest == "" then
            Print("Usage: /nyxcdm assign <profile name>")
        else
            local ok, err = CD.AssignProfile(CD.CurrentAssignmentKey(), rest)
            if ok then
                Print(("\"%s\" is now the profile for your current spec and loadout."):format(rest))
            else
                Print("Couldn't assign: " .. (err or "unknown error"))
            end
        end
    elseif cmd == "profiles" then
        local names = CD.GetProfileNames()
        if #names == 0 then
            Print("No profiles saved yet.")
        else
            Print(("%d profile(s): %s"):format(#names, table.concat(names, ", ")))
        end
    elseif cmd == "status" then
        CD.PrintStatus()
    elseif cmd == "auto" then
        local arg = rest:lower()
        if arg == "on" then
            CD.SetAccountAuto(true)
        elseif arg == "off" then
            CD.SetAccountAuto(false)
        else
            Print("Usage: /nyxcdm auto on|off")
        end
    elseif cmd == "here" then
        local arg = rest:lower()
        if arg == "on" then
            CD.SetCharAuto(true)
        elseif arg == "off" then
            CD.SetCharAuto(false)
        elseif arg == "default" then
            CD.SetCharAuto("default")
        else
            Print("Usage: /nyxcdm here on|off|default")
        end
    elseif cmd == "reset" then
        if rest:lower() == "confirm" then
            CD.ResetAll()
        else
            Print("This erases every profile and every character's assignments and tracker bars on this account. Type /nyxcdm reset CONFIRM to do it.")
        end
    else
        PrintHelp()
    end
    if CD.OnTrackerChanged then pcall(CD.OnTrackerChanged) end
end

SLASH_NYXCDM1 = "/nyxcdm"
SlashCmdList["NYXCDM"] = HandleSlash

--------------------------------------------------------------------------
-- Startup
-- At ADDON_LOADED the tool checks whether it is on. When it is off it
-- stops there: no settings, bars or event listeners. When on, it loads the
-- settings, starts the tracker, and at login builds the bars and listens
-- for spec changes.
--------------------------------------------------------------------------

-- Registers one event inside pcall.
local function SafeRegister(frame, event)
    pcall(frame.RegisterEvent, frame, event)
end

-- Registers the events that signal a spec or loadout change, and the end
-- of combat. Each is registered inside pcall, so an event a client does
-- not have cannot stop the rest of the start-up.
local function RegisterSpecEvents(frame)
    SafeRegister(frame, "PLAYER_SPECIALIZATION_CHANGED")
    if C_ClassTalents then
        SafeRegister(frame, "TRAIT_CONFIG_UPDATED")
        SafeRegister(frame, "SELECTED_LOADOUT_CHANGED")
    end
    SafeRegister(frame, "PLAYER_REGEN_ENABLED")
end

-- Handles the tool's events once it is running.
local function OnEvent(self, event)
    if event == "PLAYER_LOGIN" then
        RegisterSpecEvents(self)
        if C_CooldownViewer then
            SafeRegister(self, "COOLDOWN_VIEWER_DATA_LOADED")
            -- When the Cooldown Manager's data loaded before this event
            -- was registered, the event never comes, so the first apply is
            -- also tried after a short wait.
            if C_Timer and C_Timer.After then
                C_Timer.After(3, TryFirstLoginApply)
            end
        end
        -- An error at login can fail without a visible message, so it is
        -- caught and printed.
        local ok, err = pcall(function()
            CD.Tracker.LoadBarsFromDB()
            CD.RefreshElvUISkins()
            -- HUDs built before a change to the HUD's icon settings get
            -- the new ones (HUD.UpgradeLooks, December 22, 2026).
            if CD.HUD and CD.HUD.UpgradeLooks then CD.HUD.UpgradeLooks() end
        end)
        if not ok then
            Print("Abilities and Buffs couldn't start: " .. tostring(err))
        end
    elseif event == "COOLDOWN_VIEWER_DATA_LOADED" then
        CD.Tracker.ResetCDMCache()
        TryFirstLoginApply()
    elseif event == "PLAYER_SPECIALIZATION_CHANGED" or event == "TRAIT_CONFIG_UPDATED" or event == "SELECTED_LOADOUT_CHANGED" then
        CD.Tracker.ResetCDMCache()
        ScheduleAutoApply()
        RefreshBarsForSpec()
        if CD.OnSpecChanged then pcall(CD.OnSpecChanged) end
    elseif event == "PLAYER_REGEN_ENABLED" then
        local manual = CD.pendingManualApply
        CD.pendingManualApply = nil
        if manual then
            pendingAutoApply = false
            CD.ApplyProfile(manual, false)
        elseif pendingAutoApply then
            DoAutoApplyNow()
        end
    end
end

-- Sets the tool up when it is on: settings, tracker, Move mode, test
-- values, the ElvUI look and the event listener.
local function Start()
    InitDB()
    CD.Tracker.Init()
    if CD.BuffBars then CD.BuffBars.Init() end
    NS:RegisterMover(function(unlocked)
        CD.Tracker.SetAllLocked(not unlocked)
        if CD.BuffBars and CD.BuffBars.SetMoveMode then CD.BuffBars.SetMoveMode(unlocked) end
    end, "cooldowns")
    NS:RegisterTester(function(on) CD.Tracker.SetTestMode(on) end)
    NS:OnElvUIChanged(function() CD.RefreshElvUISkins() end)
    -- After every tool has made its frames at login, bars attached to
    -- another tool's frame are placed again.
    if NS.RegisterReanchor then
        NS:RegisterReanchor(function()
            for _, id in ipairs(CD.Tracker.GetBarIds()) do CD.Tracker.ApplyBarPosition(id) end
        end)
    end
    local frame = CreateFrame("Frame")
    frame:RegisterEvent("PLAYER_LOGIN")
    frame:SetScript("OnEvent", OnEvent)
    CD.eventFrame = frame
    CD.running = true
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, event, name)
    if name ~= ADDON_NAME then return end
    self:UnregisterEvent("ADDON_LOADED")
    if NS:IsEnabled("cooldowns") then Start() end
end)

-- Internal functions exposed for tests.
CD._loader = loader
CD._TryFirstLoginApply = TryFirstLoginApply
CD._InitDB = InitDB
CD._Start = Start
CD._DoAutoApplyNow = DoAutoApplyNow
CD._ScheduleAutoApply = ScheduleAutoApply
CD._IsPendingAutoApply = function() return pendingAutoApply end
CD._ResetFirstLogin = function() firstLoginApplyDone = false end
