-- NyxStudio/Shared/ShowWhen.lua
-- Last updated: December 28, 2026 8:17pm Pacific
--
-- Visibility (the "Visibility" sub-tab): one set of rules, and one panel,
-- for when anything a tool puts on screen shows. Every tool saves it the same way, as
-- cfg.loadOn:
--   specs    = { [specID] = true }      only on these specs (nil: every spec)
--   hero     = { [subTreeID] = true }   only with these hero talents (nil: all)
--   combat   = "IN" | "OUT"             only in, or only out of, combat
--   mounted  = "YES" | "NO"             only mounted, or only not mounted
--   group    = true                     only in a group
--   instance = true                     only in a dungeon, raid or delve
--   housing  = true                     only in a house or on a plot
-- A part left out means no rule. Specs and hero talents decide whether
-- the thing loads at all: when it does not, it is hidden like a thing
-- turned off (Move mode still shows it, shaded). The other rules hide it
-- for the moment only, and never while the NyxStudio window is open, so
-- changes can be seen. Hero talents are the game's hero talent trees
-- (their sub tree IDs).

local ADDON_NAME, NS = ...
NS.AV = NS.AV or {}
local AV = NS.AV

--------------------------------------------------------------------------
-- What the character has
--------------------------------------------------------------------------

-- Returns the current spec's ID, or nil.
function AV.CurrentSpecID()
    if type(GetSpecialization) ~= "function" or type(GetSpecializationInfo) ~= "function" then return nil end
    local ok, index = pcall(GetSpecialization)
    if not ok or not index then return nil end
    local okI, id = pcall(GetSpecializationInfo, index)
    return okI and id or nil
end

-- Returns the hero talent tree in use (its sub tree ID), or nil.
function AV.CurrentHeroTreeID()
    if not (C_ClassTalents and type(C_ClassTalents.GetActiveHeroTalentSpec) == "function") then return nil end
    local ok, id = pcall(C_ClassTalents.GetActiveHeroTalentSpec)
    return ok and id or nil
end

-- Returns a spec's name, or nil.
local function SpecName(id)
    if type(GetSpecializationInfoByID) ~= "function" then return nil end
    local ok, _, name = pcall(GetSpecializationInfoByID, id)
    return ok and name or nil
end

-- Returns the character's specs: { { id, name }, ... } in the game's order.
function AV.ClassSpecs()
    local out = {}
    if type(GetNumSpecializations) ~= "function" or type(GetSpecializationInfo) ~= "function" then
        -- Only the spec in use can be read.
        if type(GetSpecialization) == "function" and type(GetSpecializationInfo) == "function" then
            local okI, index = pcall(GetSpecialization)
            local ok, id, name = pcall(GetSpecializationInfo, okI and index or 1)
            if ok and id then out[1] = { id = id, name = name or SpecName(id) or ("Spec " .. tostring(id)) } end
        end
        return out
    end
    local okN, n = pcall(GetNumSpecializations)
    for i = 1, (okN and n) or 0 do
        local ok, id, name = pcall(GetSpecializationInfo, i)
        if ok and id then out[#out + 1] = { id = id, name = name or SpecName(id) or ("Spec " .. tostring(id)) } end
    end
    return out
end

-- Returns the class's hero talent trees: { { id, name, specs = { [specID] = true } }, ... }
-- (each tree once, in the order the specs list them).
function AV.ClassHeroTrees()
    local out, seen = {}, {}
    if not (C_ClassTalents and type(C_ClassTalents.GetHeroTalentSpecsForClassSpec) == "function") then return out end
    local okC, configID = pcall(C_ClassTalents.GetActiveConfigID)
    configID = okC and configID or nil
    for _, spec in ipairs(AV.ClassSpecs()) do
        local ok, ids = pcall(C_ClassTalents.GetHeroTalentSpecsForClassSpec, configID, spec.id)
        for _, id in ipairs((ok and type(ids) == "table") and ids or {}) do
            if not seen[id] then
                local name
                if C_Traits and type(C_Traits.GetSubTreeInfo) == "function" then
                    local okI, info = pcall(C_Traits.GetSubTreeInfo, configID, id)
                    name = okI and type(info) == "table" and info.name or nil
                end
                seen[id] = { id = id, name = name or ("Hero talents " .. tostring(id)), specs = {} }
                out[#out + 1] = seen[id]
            end
            seen[id].specs[spec.id] = true
        end
    end
    return out
end

--------------------------------------------------------------------------
-- The situation
-- Combat, mounted, group, instance and housing, read from the game. A
-- value the game hides (a secret value) or can't give reads as false.
--------------------------------------------------------------------------

-- Returns true when v is a value the game hides from addons.
function AV.IsSecretValue(v)
    if v == nil or type(issecretvalue) ~= "function" then return false end
    local ok, secret = pcall(issecretvalue, v)
    return ok and secret == true
end

-- Calls fn inside pcall and returns its first two results; nil when fn
-- is missing, fails or returns a hidden value.
local function Ask(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b = pcall(fn, ...)
    if not ok then return nil end
    if AV.IsSecretValue(a) then a = nil end
    if AV.IsSecretValue(b) then b = nil end
    return a, b
end

-- Combat as the events last said (nil until one has fired).
AV.inCombat = nil

-- Returns true while the player is in combat.
function AV.InCombat()
    if AV.inCombat ~= nil then return AV.inCombat end
    return Ask(InCombatLockdown) == true
end

local situation = {}

-- Returns the druid form in use: "BEAR", "CAT", "OTHER" (travel, moonkin
-- and the like) or "NONE" (no form). The game's form IDs: cat 1, bear 5.
function AV.CurrentForm()
    local id = Ask(GetShapeshiftFormID)
    if id == 1 then return "CAT" end
    if id == 5 then return "BEAR" end
    if id == nil or id == 0 then return "NONE" end
    return "OTHER"
end

-- Returns true when the character's class has forms the Form rule names
-- (a druid).
function AV.HasForms()
    local _, file = Ask(UnitClass, "player")
    return file == "DRUID"
end

-- Returns the player's situation: combat, mounted, group, instance (a
-- dungeon, raid or delve) and housing (inside a house or on a plot).
-- The table is reused by every call.
function AV.ReadSituation()
    local s = situation
    s.combat = AV.InCombat() or Ask(UnitAffectingCombat, "player") == true
    s.mounted = Ask(IsMounted) == true
    s.group = Ask(IsInGroup) == true
    local inInstance, instanceType = Ask(IsInInstance)
    s.instance = inInstance == true and (instanceType == "party" or instanceType == "raid" or instanceType == "scenario")
    s.form = AV.CurrentForm()
    s.housing = false
    if type(C_Housing) == "table" then
        if type(C_Housing.IsInsideHouseOrPlot) == "function" then
            s.housing = Ask(C_Housing.IsInsideHouseOrPlot) == true
        else
            s.housing = Ask(C_Housing.IsInsideHouse) == true or Ask(C_Housing.IsInsidePlot) == true
        end
    end
    return s
end

--------------------------------------------------------------------------
-- The rules
--------------------------------------------------------------------------

-- Returns cfg.loadOn when it is a table, else nil.
local function Rules(cfg)
    local lo = type(cfg) == "table" and cfg.loadOn
    return type(lo) == "table" and lo or nil
end

-- Returns true when it loads now: its specs (if any are picked) hold the
-- current spec, and its hero talents (if any) hold the tree in use. When
-- the game can't say which spec or tree is in use, it loads.
function AV.ShowWhenLoads(cfg)
    local lo = Rules(cfg)
    if not lo then return true end
    if type(lo.specs) == "table" and next(lo.specs) then
        local spec = AV.CurrentSpecID()
        if spec and not lo.specs[spec] then return false end
    end
    if type(lo.hero) == "table" and next(lo.hero) then
        local tree = AV.CurrentHeroTreeID()
        if tree and not lo.hero[tree] then return false end
    end
    return true
end

-- Returns true when its situation rules all hold in situation s (read
-- now when not given).
function AV.ShowWhenMet(cfg, s)
    local lo = Rules(cfg)
    if not lo then return true end
    if not (lo.combat or lo.mounted or lo.group or lo.instance or lo.housing or lo.form) then return true end
    s = s or AV.ReadSituation()
    -- Form (druids; December 20, 2026). A situation read elsewhere (the
    -- Trackers' own) may not hold the form: it is read here then.
    if lo.form then
        local form = s.form or AV.CurrentForm()
        if lo.form == "NONE" then
            if form ~= "NONE" then return false end
        elseif form ~= lo.form then return false end
    end
    if lo.combat == "IN" and not s.combat then return false end
    if lo.combat == "OUT" and s.combat then return false end
    if lo.mounted == "YES" and not s.mounted then return false end
    if lo.mounted == "NO" and s.mounted then return false end
    if lo.group and not s.group then return false end
    if lo.instance and not s.instance then return false end
    if lo.housing and not s.housing then return false end
    return true
end

-- Returns true when its situation rules hide it now: a rule is not met
-- and the NyxStudio window is closed.
function AV.HiddenBySituation(cfg, s)
    if NS.IsWindowOpen and NS:IsWindowOpen() then return false end
    return not AV.ShowWhenMet(cfg, s)
end

-- Returns true when it shows now by its Visibility rules (window rule
-- included).
function AV.ShowsNow(cfg, s)
    return AV.ShowWhenLoads(cfg) and not AV.HiddenBySituation(cfg, s)
end

-- Returns a rule's value: "combat" and "mounted" give a string or nil,
-- the others true or nil.
function AV.GetShowWhen(cfg, k)
    local lo = Rules(cfg)
    local v = lo and lo[k]
    if k == "combat" then return (v == "IN" or v == "OUT") and v or nil end
    if k == "mounted" then return (v == "YES" or v == "NO") and v or nil end
    if k == "form" then return (v == "BEAR" or v == "CAT" or v == "NONE") and v or nil end
    return v == true or nil
end

-- Sets one situation rule (combat, mounted, group, instance, housing);
-- nil, false or "ALWAYS" clears it. An empty cfg.loadOn is removed.
function AV.SetShowWhen(cfg, k, v)
    if type(cfg) ~= "table" then return end
    if k == "combat" then
        v = (v == "IN" or v == "OUT") and v or nil
    elseif k == "mounted" then
        v = (v == "YES" or v == "NO") and v or nil
    elseif k == "form" then
        v = (v == "BEAR" or v == "CAT" or v == "NONE") and v or nil
    else
        v = v and true or nil
    end
    if v == nil and not Rules(cfg) then return end
    cfg.loadOn = Rules(cfg) or {}
    cfg.loadOn[k] = v
    if not next(cfg.loadOn) then cfg.loadOn = nil end
end

-- Returns true when one spec or hero talent is picked (k is "specs" or
-- "hero"); everything counts as picked while none is.
function AV.ShowWhenPicked(cfg, k, id)
    local lo = Rules(cfg)
    local part = lo and lo[k]
    if type(part) ~= "table" or not next(part) then return true end
    return part[id] == true
end

-- Picks or unpicks one spec or hero talent. all lists every choice of
-- that kind; when every one ends up picked, or none, the part is
-- cleared (it shows on all of them).
function AV.SetShowWhenPicked(cfg, k, id, on, all)
    if type(cfg) ~= "table" then return end
    cfg.loadOn = Rules(cfg) or {}
    local part = cfg.loadOn[k]
    if type(part) ~= "table" or not next(part) then
        part = {}
        for _, c in ipairs(all) do part[c.id] = true end
    end
    part[id] = on and true or nil
    local every = true
    for _, c in ipairs(all) do if not part[c.id] then every = false end end
    cfg.loadOn[k] = (not every and next(part)) and part or nil
    if not next(cfg.loadOn) then cfg.loadOn = nil end
end

-- Returns true when a hero talent tree can be used by one of the specs
-- it loads on (every spec while none is picked). trees and specs are
-- AV.ClassHeroTrees() and AV.ClassSpecs().
function AV.HeroTreeUsable(cfg, tree, specs)
    if type(tree) ~= "table" or type(tree.specs) ~= "table" then return true end
    for _, sp in ipairs(specs or {}) do
        if tree.specs[sp.id] and AV.ShowWhenPicked(cfg, "specs", sp.id) then return true end
    end
    return false
end

-- Returns the hero talent trees usable by the specs it loads on.
function AV.UsableHeroTrees(cfg, trees, specs)
    local out = {}
    for _, t in ipairs(trees or {}) do
        if AV.HeroTreeUsable(cfg, t, specs) then out[#out + 1] = t end
    end
    return out
end

-- Drops picked hero talents no picked spec can use. When the usable ones
-- are then all picked, or none, the hero part is cleared.
function AV.PruneHeroPicks(cfg, trees, specs)
    local lo = Rules(cfg)
    local part = lo and lo.hero
    if type(part) ~= "table" then return end
    local usable = AV.UsableHeroTrees(cfg, trees, specs)
    local keep, every = {}, true
    for _, t in ipairs(usable) do
        if part[t.id] then keep[t.id] = true else every = false end
    end
    lo.hero = (not every and next(keep)) and keep or nil
    if not next(lo) then cfg.loadOn = nil end
end

-- Returns a short line saying what its rules are, for lists and notes:
-- "Always" when it has none.
function AV.ShowWhenSummary(cfg)
    local lo = Rules(cfg)
    if not lo then return "Always" end
    local bits = {}
    if type(lo.specs) == "table" and next(lo.specs) then bits[#bits + 1] = "some specs" end
    if type(lo.hero) == "table" and next(lo.hero) then bits[#bits + 1] = "some hero talents" end
    if lo.combat == "IN" then bits[#bits + 1] = "in combat" elseif lo.combat == "OUT" then bits[#bits + 1] = "out of combat" end
    if lo.mounted == "YES" then bits[#bits + 1] = "mounted" elseif lo.mounted == "NO" then bits[#bits + 1] = "not mounted" end
    if lo.form == "BEAR" then bits[#bits + 1] = "in Bear Form" elseif lo.form == "CAT" then bits[#bits + 1] = "in Cat Form"
    elseif lo.form == "NONE" then bits[#bits + 1] = "out of forms" end
    if lo.group then bits[#bits + 1] = "in a group" end
    if lo.instance then bits[#bits + 1] = "in an instance" end
    if lo.housing then bits[#bits + 1] = "in housing" end
    if #bits == 0 then return "Always" end
    return "Only " .. table.concat(bits, ", ")
end

--------------------------------------------------------------------------
-- Watching the situation
-- AV.OnShowWhenChanged(fn) runs fn whenever something a rule reads may
-- have changed: combat starting or ending, mounting, the group, the zone,
-- the spec or hero talents, and the NyxStudio window opening or closing
-- (the window rule).
--------------------------------------------------------------------------

AV.showWhenWatchers = AV.showWhenWatchers or {}

-- Adds a function to run when the situation may have changed.
function AV.OnShowWhenChanged(fn)
    if type(fn) == "function" then table.insert(AV.showWhenWatchers, fn) end
end

-- Runs every watcher (each in pcall, so one failing does not stop the rest).
function AV.ShowWhenChanged()
    for _, fn in ipairs(AV.showWhenWatchers) do pcall(fn) end
end

AV.SHOW_WHEN_EVENTS = {
    "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_MOUNT_DISPLAY_CHANGED",
    "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA",
    "PLAYER_SPECIALIZATION_CHANGED", "TRAIT_CONFIG_UPDATED", "ACTIVE_COMBAT_CONFIG_CHANGED",
    "HOUSE_PLOT_ENTERED", "HOUSE_PLOT_EXITED", "UPDATE_SHAPESHIFT_FORM",
}

local watcher = CreateFrame("Frame")
for _, ev in ipairs(AV.SHOW_WHEN_EVENTS) do pcall(watcher.RegisterEvent, watcher, ev) end
watcher:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then AV.inCombat = true
    elseif event == "PLAYER_REGEN_ENABLED" then AV.inCombat = false end
    AV.ShowWhenChanged()
end)
AV.showWhenEventFrame = watcher
-- The window rule: opening or closing the NyxStudio window can show or
-- hide things.
NS:OnWindowShown(function() AV.ShowWhenChanged() end)

--------------------------------------------------------------------------
-- The Visibility panel
-- AV.BuildShowWhen(parent, x, y, opts) builds the panel every tool's
-- Visibility sub-tab uses. opts:
--   getCfg()   returns the settings being edited (the draft)
--   changed()  runs after each click
--   width      the panel's width (default 640)
--   specs      false leaves out specs and hero talents (for things saved
--              for every character, where another class's specs mean
--              nothing)
--   noun       what it is, for the notes ("bar", "piece", "group")
--   plural     true when noun is plural ("buff bars"): the notes then read "show" and "them"
--   combatNote text shown on the Combat row instead of its choices (for
--              something whose combat visibility is set elsewhere, such
--              as the game's Edit Mode)
-- Returns the panel, with :Refresh().
--------------------------------------------------------------------------

local MAX_SPECS, MAX_HERO = 4, 6
local LABEL_W = 120

AV.SHOW_WHEN_COMBAT = {
    { value = "ALWAYS", text = "Always" },
    { value = "IN", text = "In combat" },
    { value = "OUT", text = "Out of combat" },
}
AV.SHOW_WHEN_FORM = {
    { value = "ALWAYS", text = "Always" },
    { value = "BEAR", text = "Bear Form" },
    { value = "CAT", text = "Cat Form" },
    { value = "NONE", text = "No form" },
}
AV.SHOW_WHEN_MOUNTED = {
    { value = "ALWAYS", text = "Always" },
    { value = "YES", text = "Mounted" },
    { value = "NO", text = "Not mounted" },
}

function AV.BuildShowWhen(parent, x, y, opts)
    local UI = NS.UI
    opts = opts or {}
    local width = opts.width or 640
    local noun = opts.noun or "bar"
    local shows, it = opts.plural and "show" or "shows", opts.plural and "them" or "it"
    local withSpecs = opts.specs ~= false
    local colW = math.floor((width - LABEL_W) / 4)
    local box = CreateFrame("Frame", nil, parent)
    box:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    box:SetSize(width, 200)
    box.controls = {}
    -- The panel redraws before the owner's update runs, so its ticks
    -- show the change even if that update fails.
    local function changed()
        box:Refresh()
        if opts.changed then opts.changed() end
    end
    local function cfg() return opts.getCfg and opts.getCfg() end

    box.intro = UI.Text(box, ("The %s %s only when every rule below holds."):format(noun, shows), nil, UI.LABEL, width)

    -- Specs and hero talents: one check each, four to a line.
    box.specChecks, box.heroChecks, box.specs, box.trees = {}, {}, {}, {}
    if withSpecs then
        box.specLabel = UI.Text(box, "Specs", nil, UI.LABEL)
        box.heroLabel = UI.Text(box, "Hero talents", nil, UI.LABEL)
        local function Make(list, k, i)
            local listOf = function() return k == "specs" and box.specs or box.trees end
            -- A hero talent tree none of the picked specs can use is
            -- greyed out and unticked (December 20, 2026).
            local cb = UI.Check(box, "", function()
                local e = listOf()[i]
                if e == nil then return false end
                if k == "hero" and not AV.HeroTreeUsable(cfg(), e, box.specs) then return false end
                if k == "specs" and opts.specPick then return opts.specPick.get(e.id) end
                return AV.ShowWhenPicked(cfg(), k, e.id)
            end, function(v)
                local c, e = cfg(), listOf()[i]
                if not (c and e) then return end
                if k == "hero" then
                    if not AV.HeroTreeUsable(c, e, box.specs) then return end
                    AV.SetShowWhenPicked(c, k, e.id, v, AV.UsableHeroTrees(c, box.trees, box.specs))
                elseif opts.specPick then
                    -- The owner decides what a spec tick does (the Cast Bar).
                    opts.specPick.set(e.id, v)
                    box:Refresh()
                    return
                else
                    AV.SetShowWhenPicked(c, k, e.id, v, listOf())
                    AV.PruneHeroPicks(c, box.trees, box.specs)
                end
                changed()
            end)
            list[i] = cb
            return cb
        end
        for i = 1, MAX_SPECS do Make(box.specChecks, "specs", i) end
        for i = 1, MAX_HERO do Make(box.heroChecks, "hero", i) end
        box.specNote = UI.Text(box, opts.specPick and opts.specPick.note or "All ticked: it shows on every spec and hero talent. When it doesn't load, it's hidden; Move Mode still shows it, shaded.", nil, UI.MUTED, width - LABEL_W)
    end

    -- Combat and mounted.
    box.combatLabel = UI.Text(box, "Combat", nil, UI.LABEL)
    box.combat = UI.Segment(box, AV.SHOW_WHEN_COMBAT, function()
        return AV.GetShowWhen(cfg(), "combat") or "ALWAYS"
    end, function(v)
        local c = cfg()
        if not c then return end
        AV.SetShowWhen(c, "combat", v)
        changed()
    end, 120)
    UI.Tooltip(box.combat, "Combat", "Always: shows in and out of combat. In combat: hidden until combat starts. Out of combat: hidden while you fight.")
    if opts.combatNote then
        box.combat:Hide()
        box.combatNote = UI.Text(box, opts.combatNote, nil, UI.MUTED, width - LABEL_W)
    end
    box.mountedLabel = UI.Text(box, "Mounted", nil, UI.LABEL)
    box.mounted = UI.Segment(box, AV.SHOW_WHEN_MOUNTED, function()
        return AV.GetShowWhen(cfg(), "mounted") or "ALWAYS"
    end, function(v)
        local c = cfg()
        if not c then return end
        AV.SetShowWhen(c, "mounted", v)
        changed()
    end, 120)

    -- Form: for druids only (Bear Form, Cat Form, no form).
    box.formLabel = UI.Text(box, "Form", nil, UI.LABEL)
    box.form = UI.Segment(box, AV.SHOW_WHEN_FORM, function()
        return AV.GetShowWhen(cfg(), "form") or "ALWAYS"
    end, function(v)
        local c = cfg()
        if not c then return end
        AV.SetShowWhen(c, "form", v)
        changed()
    end, 96)
    UI.Tooltip(box.form, "Form", "Druids: show only in Bear Form (Rage), only in Cat Form (Energy, Combo Points), or only out of forms. Always shows it in any form.")

    -- Only in: a group, an instance, player housing.
    box.onlyLabel = UI.Text(box, "Only in", nil, UI.LABEL)
    local function OnlyCheck(k, label)
        return UI.Check(box, label, function() return AV.GetShowWhen(cfg(), k) == true end, function(v)
            local c = cfg()
            if not c then return end
            AV.SetShowWhen(c, k, v)
            changed()
        end)
    end
    box.group = OnlyCheck("group", "A group")
    box.instance = OnlyCheck("instance", "An instance")
    UI.Tooltip(box.instance, "An instance", "A dungeon, raid or delve.")
    box.housing = OnlyCheck("housing", "Player housing")
    UI.Tooltip(box.housing, "Player housing", "Inside your house or on your plot.")

    box.note = UI.Text(box, ("While this window is open the %s always %s, so you can see your changes; Move Mode shows %s too."):format(noun, shows, it), nil, UI.MUTED, width - LABEL_W)

    for _, c in ipairs(opts.combatNote and { box.mounted, box.group, box.instance, box.housing }
        or { box.combat, box.mounted, box.group, box.instance, box.housing }) do
        box.controls[#box.controls + 1] = c
    end

    -- Places one row: its label at the left, the control at LABEL_W.
    local function Place(label, control, rowY)
        if label then
            label:ClearAllPoints()
            label:SetPoint("TOPLEFT", box, "TOPLEFT", 0, rowY - 4)
        end
        control:ClearAllPoints()
        control:SetPoint("TOPLEFT", box, "TOPLEFT", LABEL_W, rowY)
    end

    function box:Refresh()
        self.intro:ClearAllPoints()
        self.intro:SetPoint("TOPLEFT", self, "TOPLEFT", 0, 0)
        local rowY = -26
        if withSpecs then
            self.specs, self.trees = AV.ClassSpecs(), AV.ClassHeroTrees()
            local function Lay(label, checks, list)
                label:ClearAllPoints()
                label:SetPoint("TOPLEFT", self, "TOPLEFT", 0, rowY - 2)
                local lines = 0
                for i, cb in ipairs(checks) do
                    local e = list[i]
                    cb:SetShown(e ~= nil)
                    if e then
                        cb.label:SetText(e.name)
                        local usable = checks ~= self.heroChecks or AV.HeroTreeUsable(cfg(), e, self.specs)
                        cb:SetEnabled(usable)
                        cb:SetAlpha(usable and 1 or UI.DISABLED_ALPHA)
                        cb:Refresh()
                        local col, line = (i - 1) % 4, math.floor((i - 1) / 4)
                        cb:ClearAllPoints()
                        cb:SetPoint("TOPLEFT", self, "TOPLEFT", LABEL_W + col * colW, rowY - line * 22)
                        lines = line + 1
                    end
                end
                label:SetShown(#list > 0)
                if #list > 0 then rowY = rowY - lines * 22 - 6 end
            end
            Lay(self.specLabel, self.specChecks, self.specs)
            Lay(self.heroLabel, self.heroChecks, self.trees)
            self.specNote:ClearAllPoints()
            self.specNote:SetPoint("TOPLEFT", self, "TOPLEFT", LABEL_W, rowY)
            rowY = rowY - 40
        end
        Place(self.combatLabel, self.combatNote or self.combat, rowY)
        if self.combatNote then
            self.combatNote:ClearAllPoints()
            self.combatNote:SetPoint("TOPLEFT", self, "TOPLEFT", LABEL_W, rowY - 4)
        end
        rowY = rowY - 28
        Place(self.mountedLabel, self.mounted, rowY)
        rowY = rowY - 28
        local forms = AV.HasForms() or AV.GetShowWhen(cfg(), "form") ~= nil
        self.formLabel:SetShown(forms)
        self.form:SetShown(forms)
        if forms then
            Place(self.formLabel, self.form, rowY)
            rowY = rowY - 28
        end
        Place(self.onlyLabel, self.group, rowY)
        self.instance:ClearAllPoints()
        self.instance:SetPoint("TOPLEFT", self, "TOPLEFT", LABEL_W + colW, rowY)
        self.housing:ClearAllPoints()
        self.housing:SetPoint("TOPLEFT", self, "TOPLEFT", LABEL_W + 2 * colW, rowY)
        rowY = rowY - 30
        self.note:ClearAllPoints()
        self.note:SetPoint("TOPLEFT", self, "TOPLEFT", LABEL_W, rowY)
        self:SetHeight(-rowY + 30)
        UI.Refresh(self.controls)
    end
    box:Refresh()
    return box
end
