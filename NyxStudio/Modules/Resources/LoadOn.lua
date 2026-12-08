-- NyxStudio/Modules/Resources/LoadOn.lua
-- Last updated: December 4, 2026 9:50pm Pacific
--
-- "Load on": which of the character's specs and hero talents a Resource
-- Bars bar or a Pip Studio group shows on. Saved as cfg.loadOn =
-- { specs = { [specID] = true }, hero = { [subTreeID] = true } }; a part
-- left out (nil) means every spec, or every hero talent. A bar that does
-- not load now is hidden like a bar turned off (Move mode still shows it,
-- under the "Off" cover). Hero talents are the game's hero talent trees
-- (their sub tree IDs). cfg.loadOn.combat = "IN" | "OUT" | nil (always)
-- shows it only in or only out of combat; it still shows while the
-- NyxStudio window is open, so changes can be seen. Themes pieces use
-- the same rules.

local ADDON_NAME, NS = ...
local AR = NS:Module("resources")

--------------------------------------------------------------------------
-- The rules live in Shared/ShowWhen.lua (one set for every tool). These
-- names are kept for the Resource Bars, Pip Studio and Themes code that
-- calls them.
--------------------------------------------------------------------------

local AV = NS.AV
AR.CurrentSpecID = AV.CurrentSpecID
AR.CurrentHeroTreeID = AV.CurrentHeroTreeID
AR.ClassSpecs = AV.ClassSpecs
AR.ClassHeroTrees = AV.ClassHeroTrees
AR.LoadsNow = AV.ShowWhenLoads
AR.HiddenByCombat = AV.HiddenBySituation
AR.LoadOnPicked = AV.ShowWhenPicked
AR.SetLoadOn = AV.SetShowWhenPicked

-- Returns the combat rule: "IN", "OUT" or nil (always). An older
-- cfg.combatOnly reads as "IN".
function AR.CombatRule(cfg)
    if type(cfg) ~= "table" then return nil end
    local rule = AV.GetShowWhen(cfg, "combat")
    if rule then return rule end
    if cfg.combatOnly == true then return "IN" end
    return nil
end

-- Sets the combat rule ("IN", "OUT", or anything else for always).
function AR.SetCombatRule(cfg, rule)
    if type(cfg) ~= "table" then return end
    cfg.combatOnly = nil
    AV.SetShowWhen(cfg, "combat", rule)
end

-- Returns true while the player is in combat.
function AR.InCombat()
    if AR.inCombat ~= nil then return AR.inCombat end
    return AV.InCombat()
end

--------------------------------------------------------------------------
-- The "Load on" rows
-- AR.BuildLoadOn(parent, x, y, getCfg, changed): a "Load on" label, a
-- check per spec, a check per hero talent tree and a note. Returns a
-- frame with :Refresh(). getCfg returns the bar's settings (the draft on
-- Resource Bars); changed() runs after each click.
--------------------------------------------------------------------------

local MAX_SPECS, MAX_HERO = 4, 6
AR.COMBAT_CHOICES = {
    { value = "ALWAYS", text = "Always" },
    { value = "IN", text = "In combat" },
    { value = "OUT", text = "Out of combat" },
}
local COL_W = 150

function AR.BuildLoadOn(parent, x, y, getCfg, changed)
    local box = CreateFrame("Frame", nil, parent)
    box:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    box:SetSize(4 * COL_W + 120, 140)
    local UI = NS.UI
    box.specLabel = UI.At(UI.Text(box, "Load on specs", nil, UI.LABEL), box, 0, -2)
    box.heroLabel = UI.At(UI.Text(box, "Hero talents", nil, UI.LABEL), box, 0, -30)
    box.specChecks, box.heroChecks = {}, {}
    box.specs, box.trees = {}, {}
    local function Make(list, k, i, row)
        local cb = UI.Check(box, "", function()
            local e = box[k == "specs" and "specs" or "trees"][i]
            return e ~= nil and AR.LoadOnPicked(getCfg(), k, e.id)
        end, function(v)
            local cfg, e = getCfg(), box[k == "specs" and "specs" or "trees"][i]
            if not (cfg and e) then return end
            AR.SetLoadOn(cfg, k, e.id, v, box[k == "specs" and "specs" or "trees"])
            if changed then changed() end
            box:Refresh()
        end)
        local col, line = (i - 1) % 4, math.floor((i - 1) / 4)
        UI.At(cb, box, 120 + col * COL_W, -row * 28 - line * 22)
        list[i] = cb
        return cb
    end
    for i = 1, MAX_SPECS do Make(box.specChecks, "specs", i, 0) end
    for i = 1, MAX_HERO do Make(box.heroChecks, "hero", i, 1) end
    box.note = UI.At(UI.Text(box, "All ticked: it shows on every spec and hero talent. When it does not load it is hidden; Move mode still shows it, shaded.", nil, UI.MUTED, 4 * COL_W), box, 120, -78)
    -- Combat: always, only in combat, or only out of combat.
    box.combatLabel = UI.Text(box, "Combat", nil, UI.LABEL)
    box.combat = UI.Segment(box, AR.COMBAT_CHOICES, function()
        return AR.CombatRule(getCfg()) or "ALWAYS"
    end, function(v)
        local cfg = getCfg()
        if not cfg then return end
        AR.SetCombatRule(cfg, v)
        if changed then changed() end
        box:Refresh()
    end, 120)
    UI.Tooltip(box.combat, "Combat", "Always: shows in and out of combat. In combat: hidden until combat starts. Out of combat: hidden while you fight. While this window is open it always shows, so you can see your changes.")
    function box:Refresh()
        self.specs, self.trees = AR.ClassSpecs(), AR.ClassHeroTrees()
        for i, cb in ipairs(self.specChecks) do
            local e = self.specs[i]
            cb:SetShown(e ~= nil)
            if e then cb.label:SetText(e.name); cb:Refresh() end
        end
        for i, cb in ipairs(self.heroChecks) do
            local e = self.trees[i]
            cb:SetShown(e ~= nil)
            if e then cb.label:SetText(e.name); cb:Refresh() end
        end
        self.heroLabel:SetShown(#self.trees > 0)
        -- Two rows of hero talents push the note down.
        self.note:ClearAllPoints()
        local noteY = (#self.trees > 4) and -82 or -60
        self.note:SetPoint("TOPLEFT", self, "TOPLEFT", 120, noteY)
        self.combatLabel:ClearAllPoints()
        self.combatLabel:SetPoint("TOPLEFT", self, "TOPLEFT", 0, noteY - 34)
        self.combat:ClearAllPoints()
        self.combat:SetPoint("TOPLEFT", self, "TOPLEFT", 120, noteY - 30)
        self.combat:Refresh()
        self:SetHeight(-(noteY - 30) + 22)
    end
    box:Refresh()
    return box
end
