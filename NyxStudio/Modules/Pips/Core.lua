-- NyxStudio/Modules/Pips/Core.lua
-- Last updated: December 29, 2026 10:55am Pacific
--
-- Pip Studio: pip groups. A pip group shows a class resource that counts
-- in points (Combo Points, Holy Power, Runes and so on) as separate
-- square pips with pip art, each one full or empty. A group is saved with
-- the resource bars (NyxStudioResourcesDB.bars) with pipStudio = true and
-- drawn by the same Bar object, which reads the resource, plays the pip
-- art and takes part in Move mode; the Resource Bars tab leaves groups
-- out of its list and Pip Studio lists nothing else.
--   cfg.pip     size, gap, shape, radius, span, animate, layouts,
--               backing = { show, art, pad }   (Layout.lua)
--   cfg.pipArt  set and its colors, as on a resource bar (PipSets.lua)

local ADDON_NAME, NS = ...
local AV = NS.AV
local AR = NS:Module("resources")
local AP = NS:Module("pips")

-- Returns true when settings are a pip group's.
function AP.IsGroup(cfg)
    return type(cfg) == "table" and cfg.pipStudio == true
end

-- The resource a new group starts on, by class.
AP.CLASS_RESOURCE = {
    ROGUE = "COMBO_POINTS", DRUID = "COMBO_POINTS", PALADIN = "HOLY_POWER", MONK = "CHI",
    WARLOCK = "SOUL_SHARDS", MAGE = "ARCANE_CHARGES", EVOKER = "ESSENCE", DEATHKNIGHT = "RUNES",
}

-- Returns the resources drawn as points that the character's class has,
-- in menu order. current is kept in the list whatever it is.
function AP.PipResources(current)
    local out = {}
    for _, key in ipairs(AR.MenuResources(current)) do
        local def = AR.GetResourceDef(key)
        -- Only points the character's class has (December 20, 2026);
        -- other classes' groups can still be seen in the Group gallery.
        if def and def.segmented and (key == current or not AR.ClassCanUse or AR.ClassCanUse(key)) then out[#out + 1] = key end
    end
    return out
end

-- The note under a resource whose count the game hides in combat (Soul
-- Fragments, Bone Shield): what NyxStudio does to draw it as pip art anyway, and what
-- that means for the pips. AP.SECRET_PIPS_NOTE_SHORT is the guide's.
AP.SECRET_PIPS_NOTE = "Something special: a hidden count as pip art. In combat the game hides this one from addons, so NyxStudio gives every pip its own hidden bar that the game fills itself, and shows the pip's art through it. A pip turns full or empty at once, without its fill animation; a full pip's glow still plays."
AP.SECRET_PIPS_NOTE_SHORT = "Something special: the game hides this count from addons in combat, so each pip reads the count through its own hidden bar. Pips turn full or empty at once; a full pip's glow still plays."

-- Specs whose points are not their class's usual ones.
AP.SPEC_RESOURCE = { [263] = "MAELSTROM_WEAPON", [581] = "SOUL_FRAGMENTS" }

-- Returns the resource a new group starts on for this character: the
-- spec's own (Enhancement: Maelstrom Weapon), else the class's.
function AP.DefaultResource()
    local okS, index = pcall(GetSpecialization)
    local specID = okS and index and GetSpecializationInfo and select(1, GetSpecializationInfo(index))
    local own = specID and AP.SPEC_RESOURCE[specID]
    if own and AR.GetResourceDef(own) then return own end
    local class = select(2, UnitClass("player"))
    local key = AP.CLASS_RESOURCE[class or ""]
    if key and AR.GetResourceDef(key) then return key end
    return AP.PipResources()[1] or "COMBO_POINTS"
end

-- Returns true when the game draws its own pips for a resource (so a
-- Blizzard style could exist); false for Maelstrom Weapon and Soul
-- Fragments.
function AP.GameHasPips(resource)
    local def = AR.GetResourceDef(resource)
    return def ~= nil and def.overflowAt == nil and not def.secretPips
end

-- Classes that can talent an extra point of a resource, so a hand-made
-- layout is wanted for both numbers of points.
AP.EXTRA_POINT = {
    COMBO_POINTS = true, HOLY_POWER = false, CHI = true, SOUL_SHARDS = false,
    ARCANE_CHARGES = false, ESSENCE = true, RUNES = false,
}

-- Returns true when talents can change how many points the resource has.
function AP.CanHaveExtraPoint(resource)
    return AP.EXTRA_POINT[resource] == true
end

-- Puts a pip group's settings in order: everything a resource bar has
-- that a group never shows is turned off, and the pip settings filled in.
-- Called for every group by AR.FillConfigDefaults.
function AP.Normalize(cfg)
    cfg.pipStudio = true
    local def = AR.GetResourceDef(cfg.resource)
    if not (def and def.segmented) then cfg.resource = AP.DefaultResource() end
    cfg.forceSmooth = false
    cfg.showText = false
    cfg.sparkEnabled = false
    cfg.bgColor = { 0, 0, 0, 0 }
    cfg.edgeStyle = nil
    cfg.artLayer, cfg.artLayerFill, cfg.artBackdrop = nil, nil, nil
    cfg.orientation, cfg.growth = "HORIZONTAL", "FORWARD"
    if type(cfg.model) == "table" then cfg.model.kind, cfg.model.id = "NONE", 0 end
    if type(cfg.badge) == "table" then cfg.badge.show = false end
    if type(cfg.pipArt) ~= "table" then cfg.pipArt = {} end
    -- A group's pips are placed by cfg.pip; a resource bar's own pip
    -- layout, glow and icon do not apply.
    cfg.pipArt.layout, cfg.pipArt.glow, cfg.pipArt.icon = nil, nil, nil
    AP.Settings(cfg)
    return cfg
end

-- Returns the saved pip groups' ids, in order.
function AP.GroupIDs()
    local out = {}
    if not AR.db then return out end
    for id, cfg in pairs(AR.db.bars) do
        if AP.IsGroup(cfg) then out[#out + 1] = id end
    end
    table.sort(out, function(a, b)
        if type(a) == "number" and type(b) == "number" then return a < b end
        return tostring(a) < tostring(b)
    end)
    return out
end

-- Creates a pip group with default settings, shows it and returns its id.
function AP.NewGroup(resource)
    local id = AR.NextBarID()
    local cfg = AR.CreateDefaultBarConfig(id)
    cfg.pipStudio = true
    cfg.resource = resource or AP.DefaultResource()
    cfg.name = AR.ResourceLabel(cfg.resource)
    cfg.point, cfg.relativePoint, cfg.x, cfg.y = "CENTER", "CENTER", 0, -160
    -- No art is picked for the player (nothing follows class or hero
    -- talents unless they choose it): a new group starts as plain squares.
    cfg.pipArt = {}
    AR.FillConfigDefaults(cfg)
    -- Every group goes into the account's library (Resources/Library.lua).
    if AR.Library then AR.Library.Publish(cfg) end
    AR.db.bars[id] = cfg
    AR.BarManager:CreateBar(cfg)
    return id
end

-- Copies a group, a little lower on the screen. Returns the new id.
function AP.DuplicateGroup(id)
    if not (AR.db and AP.IsGroup(AR.db.bars[id])) then return nil end
    return AR.DuplicateBar(id)
end

-- Deletes a group.
function AP.DeleteGroup(id)
    if not (AR.db and AP.IsGroup(AR.db.bars[id])) then return end
    AP.previewExtra[id] = nil
    AR.DeleteBar(id)
end

-- Shows a group's saved settings on screen after they changed.
function AP.Apply(id)
    -- A change to a group is a change to its library entry, for every
    -- character using it.
    if AR.Library and AR.db and AR.db.bars[id] then AR.Library.Push(AR.db.bars[id]) end
    if AR.BarManager then AR.BarManager:ApplyBarConfig(id) end
end

-- Returns the group's live Bar object, or nil.
function AP.Live(id)
    return AR.BarManager and AR.BarManager:GetBar(id) or nil
end

--------------------------------------------------------------------------
-- The extra point
-- "Preview with the extra point" shows a group with one more pip than
-- the character has now, to build a layout for a point a talent adds.
-- It is never saved and ends when the Pip Studio tab is left.
--------------------------------------------------------------------------

AP.previewExtra = AP.previewExtra or {}

-- Turns the extra pip on or off for a group and redraws it.
function AP.SetPreviewExtra(id, on)
    AP.previewExtra[id] = on and true or nil
    local bar = AP.Live(id)
    if bar and AR.BarManager then
        if bar.testMode then bar:SetTestMode(true) else AR.BarManager:RefreshBarValue(bar) end
    end
end

-- Ends every extra-point preview.
function AP.EndPreviews()
    for id in pairs(AP.previewExtra) do AP.SetPreviewExtra(id, false) end
end

-- Returns how many pips a group shows for a maximum of max points.
function AP.ShownMax(cfg, max)
    if AP.previewExtra[cfg.id] and (tonumber(max) or 0) > 0 then return max + 1 end
    return max
end

--------------------------------------------------------------------------
-- Recharging
-- A pip is only full or empty. The next pip of a resource that comes
-- back by itself (Essence, Runes) pulses dimly while it recharges.
--------------------------------------------------------------------------

-- Returns true when the next empty pip of this resource is recharging.
function AP.Recharging(cfg, filled, total)
    if (filled or 0) >= (total or 0) then return false end
    if cfg.resource == "RUNES" then return true end
    if cfg.resource == "ESSENCE" then return AR.PartialPip(cfg) ~= nil end
    return false
end

-- The pulse: the pip's opacity moves between these, this many times a
-- second.
AP.PULSE_LOW, AP.PULSE_HIGH, AP.PULSE_RATE = 0.45, 0.9, 0.8

-- Returns the recharging pip's opacity at time t (seconds).
function AP.PulseAlpha(t)
    local s = 0.5 + 0.5 * math.sin((t or 0) * AP.PULSE_RATE * 2 * math.pi)
    return AP.PULSE_LOW + (AP.PULSE_HIGH - AP.PULSE_LOW) * s
end

--------------------------------------------------------------------------
-- Pip art bars made on the Resource Bars tab
-- Before Pip Studio a resource bar with a pip set was a "pip art bar".
-- Each one becomes a pip group once: a row or column of square pips as
-- big as the bar's pips were, with the same set and colors.
--------------------------------------------------------------------------

-- Turns one pip art bar's settings into a pip group's. Returns true when
-- it was one.
function AP.Convert(cfg)
    if AP.IsGroup(cfg) or not AR.IsPipArtBar(cfg) then return false end
    local vertical = cfg.orientation == "VERTICAL"
    local w, h = tonumber(cfg.width) or 200, tonumber(cfg.height) or 22
    -- The bar's pips were as big as its short side, times the art size.
    local side = (vertical and w or h) * AR.PipSetScale(cfg.pipArt)
    cfg.pip = { size = side, gap = AR.PipGap(cfg), shape = vertical and "COLUMN" or "ROW" }
    cfg.pipArt.setScale = nil
    cfg.pipStudio = true
    AP.Normalize(cfg)
    return true
end

-- Converts every saved pip art bar. Returns the names of those changed.
function AP.ConvertAll()
    local names = {}
    if not AR.db then return names end
    for _, cfg in pairs(AR.db.bars) do
        if type(cfg) == "table" and AP.Convert(cfg) then names[#names + 1] = tostring(cfg.name or cfg.id) end
    end
    table.sort(names)
    return names
end

--------------------------------------------------------------------------
-- Overcharge note
-- For an Enhancement shaman's Maelstrom Weapon group with pip art: which
-- designs have overcharge art made for them, and what happens with any
-- other art.
--------------------------------------------------------------------------

-- Returns the note, or "" when cfg is not Maelstrom Weapon with a pip set.
-- short: the guide's shorter wording.
function AP.OverchargeNote(cfg, short)
    local def = cfg and NS:Module("resources").GetResourceDef(cfg.resource)
    if not (def and (def.overflowAt or def.overflowHalf)) then return "" end
    local AR = NS:Module("resources")
    local set = AR.GetPipSet(cfg.pipArt and cfg.pipArt.set)
    if not set then return "" end
    local names = {}
    for _, st in ipairs(AR.OverchargeSets()) do names[#names + 1] = st.label end
    local list = table.concat(names, ", ")
    if short then
        -- The Storm sets are named as one.
        local storm, others = 0, {}
        for _, st in ipairs(AR.OverchargeSets()) do
            if st.theme == "Storm" then storm = storm + 1 else others[#others + 1] = st.label end
        end
        if storm > 0 then table.insert(others, 1, "the Storm sets") end
        local short = (#others > 1) and (table.concat(others, ", ", 1, #others - 1) .. " and " .. others[#others]) or (others[1] or "")
        return "Stacks 6 to 10 overcharge your pips in a color you pick on the Pips tab, under More. " .. short:gsub("^%l", string.upper)
            .. " have overcharge art made for them. Any other art is tinted whole, so try a few colors to see what suits it."
    end
    local own = set.flipOvercharge and ("This art has overcharge art of its own: only its glow takes the color.")
        or ("This art has no overcharge art of its own, so the whole pip is tinted; try a few colors.")
    local what = def.overflowHalf and "The second half of your stacks lights your pips again, overcharged, in the Overcharge color. "
        or "Maelstrom Weapon: stacks 6 to 10 light your pips again, overcharged, in the Overcharge color. "
    return what .. own
        .. " Designs with overcharge art: " .. list .. ". Want overcharge art made for another design? Ask on NyxStudio's CurseForge page."
end

