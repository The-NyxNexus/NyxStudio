-- NyxStudio/Modules/Cooldowns/TabAbilities.lua
-- Last updated: December 29, 2026 12:10pm Pacific
--
-- Abilities: a row of icons (a tracker). At the top its name, Shown and a
-- strip of its icons: click one to edit it, drag one to move it, Ctrl +
-- click to pick several. Under it one row of tabs (UI revamp, December 24,
-- 2026): Icons (the chosen icon's glow, shape, what it tracks, animation
-- and numbers, when it shows), Basics (size, arrangement, place, group),
-- Frame and Visibility. Buffs uses the same page for its buff icon rows.
-- Changes save as they are made (WriteBarLive): there is no Undo. Split
-- from Tab.lua December 24, 2026.

local ADDON_NAME, NS = ...
local AV = NS.AV
local UI = NS.UI
local CD = NS:Module("cooldowns")
local Tab = CD.Tab
local S = Tab.Share
local RIGHT_X, RIGHT_W, LABEL_W, DIALOG_REMOVE_ABILITY, TRIGGER_TEXT, KIND_CHOICES
    = S.RIGHT_X, S.RIGHT_W, S.LABEL_W, S.DIALOG_REMOVE_ABILITY, S.TRIGGER_TEXT, S.KIND_CHOICES
local DIRECTIONS, ORDER_WORDS, GROW_WORDS, BOUNCE_WHEN, state, w
    = S.DIRECTIONS, S.ORDER_WORDS, S.GROW_WORDS, S.BOUNCE_WHEN, S.state, S.w
local AbilityBar, AbilityItem, Btn, FitText, SaveBar, Confirm
    = S.AbilityBar, S.AbilityItem, S.Btn, S.FitText, S.SaveBar, S.Confirm
local TakeDroppedSpell, OpenSpellPicker, OpenBuffPicker, OpenItemPicker
    = S.TakeDroppedSpell, S.OpenSpellPicker, S.OpenBuffPicker, S.OpenItemPicker
-- The page's sizes: the tabs' panel under the name row and the strip.
local TABS_Y, PANEL_Y = Tab.TABS_Y, Tab.PANEL_Y
local PANEL_H = Tab.PANEL_H
-- The two columns of a tab.
local LX, LW = 14, 358
local RX = LX + LW + 24
local RW = RIGHT_W - RX - 14

--------------------------------------------------------------------------
-- The chosen tracker
-- Edits go to a draft of its settings, written to it a moment after each
-- change (WriteBarLive).
--------------------------------------------------------------------------

local barDraft = {}
local BAR_FIELDS = {
    "name", "orientation", "growth", "growFrom", "iconSize", "iconHeight", "lockRatio", "spacing",
    "iconShape", "background", "closeGaps", "tooltips", "loadOn",
    "showBorder", "borderSize", "borderColor", "borderMatch", "showRing", "ringArt", "ringColor", "ringGlow", "ringGlowColor", "ringGlowMatch",
    "edgeStyle", "edgeSize", "edgeColor", "edgeMatch", "showBackdrop", "bgColor", "fillArt", "framePadding",
    "ownIconStyle",
}

-- Returns true when two saved values are the same (tables compared by
-- their contents).
local function SameValue(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then return a == b end
    for k, v in pairs(a) do if not SameValue(v, b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end

-- The bar's settings as the draft last took them: a draft value that
-- differs from it is an edit made here; a bar value that differs from it
-- was changed elsewhere (Edit Mode, a drag) and is taken into the draft.
local barBase = {}

-- Loads the selected bar's settings into the draft.
local function LoadBarDraft()
    local bar = state.barId and CD.Tracker.GetBar(state.barId)
    for k in pairs(barDraft) do barDraft[k] = nil end
    if not bar then return end
    CD.Tracker.NormalizeBarConfig(bar.config)
    for _, k in ipairs(BAR_FIELDS) do barDraft[k] = CD.Tracker.DeepCopy(bar.config[k]) end
    for k in pairs(barBase) do barBase[k] = nil end
    for _, k in ipairs(BAR_FIELDS) do barBase[k] = CD.Tracker.DeepCopy(bar.config[k]) end
    barBase.id = state.barId
    -- The draft's icon list, so the Fill designer knows the bar's shape.
    barDraft.items = bar.config.items
    if w.fillDesigner then w.fillDesigner:Load() end
end
Tab._LoadBarDraft = LoadBarDraft
Tab.barDraft = barDraft

-- Makes id the selected tracker (barId and abilityBarId),
-- loading its settings into the draft and closing an open drawer when the
-- bar changes.
local function SetSharedBar(id)
    if state.barId == id and state.abilityBarId == id then return end
    state.barId, state.abilityBarId, state.drawer, state.picked = id, id, nil, nil
    LoadBarDraft()
end

-- Writes the draft's edits into the selected bar at once and redraws it,
-- and takes changes made elsewhere into the draft. The draft takes back
-- any value the bar had to hold inside its limits. A bar that shares the
-- icon look passes its look on to the other sharing bars. Returns true
-- when the bar changed.
local function WriteBarLive()
    local bar = state.barId and CD.Tracker.GetBar(state.barId)
    if not bar or barDraft.name == nil or barBase.id ~= state.barId then return false end
    local cfg, changed = bar.config, false
    for _, k in ipairs(BAR_FIELDS) do
        local d, b = barDraft[k], barBase[k]
        if not SameValue(d, b) then
            if k == "name" then
                local name = strtrim(d or "")
                if name ~= "" and name ~= cfg.name then cfg.name = name; changed = true end
            elseif not SameValue(d, cfg[k]) then
                cfg[k] = CD.Tracker.DeepCopy(d)
                changed = true
            end
            barBase[k] = CD.Tracker.DeepCopy(d)
        elseif not SameValue(cfg[k], b) then
            barDraft[k] = CD.Tracker.DeepCopy(cfg[k])
            barBase[k] = CD.Tracker.DeepCopy(cfg[k])
        end
    end
    if not changed then return false end
    CD.Tracker.NormalizeBarConfig(cfg)
    for _, k in ipairs(BAR_FIELDS) do
        if k ~= "name" and not SameValue(barDraft[k], cfg[k]) then
            barDraft[k] = CD.Tracker.DeepCopy(cfg[k])
            barBase[k] = CD.Tracker.DeepCopy(cfg[k])
        end
    end
    CD.Tracker.ApplyBarConfig(state.barId)
    CD.Tracker.ApplyBarPosition(state.barId)
    CD.Tracker.ShareIconStyle(state.barId)
    CD.Tracker.SaveBarsToCharDB()
    return true
end
Tab._WriteBarLive = WriteBarLive

-- Returns the trackers the list shows: buff icon rows on Buffs, the others
-- on Abilities (December 20, 2026).
local function ListedBarIds()
    local out = {}
    local want = state.listView == "buffs"
    local open = state.sub == Tab.SUB_ABILITIES or (state.sub == Tab.SUB_BUFFS and state.buffRows)
    for _, id in ipairs(CD.Tracker.GetBarIds()) do
        local bar = CD.Tracker.GetBar(id)
        -- The tracker being edited stays listed even when an edit moves it
        -- to the other list (it moves once another sub-tab is opened).
        if bar and (CD.Tracker.IsBuffRow(bar.config) == want or (id == state.barId and open)) then out[#out + 1] = id end
    end
    -- The trackers that load on this spec come first, then those locked to
    -- other specs (December 22, 2026); each group keeps its own order.
    local rank = {}
    for i, id in ipairs(out) do
        local bar = CD.Tracker.GetBar(id)
        local loads = AV.ShowWhenLoads(CD.Tracker.RulesFor(bar.config))
        rank[id] = (loads and 0 or 1) * 100000 + i
    end
    table.sort(out, function(a, b) return rank[a] < rank[b] end)
    return out
end
Tab._ListedBarIds = ListedBarIds

-- Keeps the selection on a live tracker of the view shown: the chosen one
-- while it exists, otherwise the first (or none).
local function EnsureSharedBar(byList)
    local id = state.barId
    if id and not CD.Tracker.GetBar(id) then id = nil end
    -- On opening a sub-tab, the selection moves into the list it shows.
    if byList and id and CD.Tracker.IsBuffRow(CD.Tracker.GetBar(id).config) ~= (state.listView == "buffs") then id = nil end
    if not id then id = ListedBarIds()[1] end
    SetSharedBar(id)
end

-- Saves the draft, a value still being typed included.
local function ApplyBarDraft()
    WriteBarLive()
    LoadBarDraft()
    Tab:Refresh()
end
Tab._ApplyBarDraft = ApplyBarDraft

-- Shows one tab.
local function ShowBarPage(i)
    if i == Tab.PAGE_ALL_BUFFS then
        -- Buffs: the grid is on the buff bars' page.
        state.buffRowsWanted, state.bbPage = false, 1
        w.subTabs:Select(Tab.SUB_BUFFS)
        return
    end
    state.barPage = i
    Tab:RefreshBars()
    Tab:RefreshAbilities()
end
Tab.ShowBarPage = ShowBarPage

--------------------------------------------------------------------------
-- Tab: Basics
-- Left: the icons' size and how they line up. Right: where the row sits,
-- and its group.
--------------------------------------------------------------------------

-- Builds the "Basics" page: the bar's name, Shown, and how its icons line
-- up.
-- The tooltip choices of tracker bars and buff bars.
local TOOLTIP_CHOICES = {
    { value = "NONE", text = "Never" },
    { value = "OUT_OF_COMBAT", text = "Out of combat" },
    { value = "ALWAYS", text = "Always" },
}

-- Returns the chosen tracker's saved settings, or nil.
local function LiveBarConfig()
    local bar = state.barId and CD.Tracker.GetBar(state.barId)
    return bar and bar.config or nil
end

local function BuildBasicsPage(pg, controls)
    UI.Section(pg, "Icon size", LX, -12, LW)
    -- The icon height as shown: iconHeight, or iconSize while square.
    local function DraftHeight()
        local hv = tonumber(barDraft.iconHeight) or 0
        return hv > 0 and hv or (barDraft.iconSize or 64)
    end
    -- Sets the width and height; a height equal to the width is saved as
    -- 0 (square).
    local function SetIconSize(wv, hv)
        barDraft.iconSize, barDraft.iconHeight = wv, (hv ~= wv) and hv or 0
        UI.Refresh(controls)
    end
    local size = UI.Slider(pg, 160, CD.Tracker.ICON_SIZE_MIN, CD.Tracker.ICON_SIZE_MAX, 1,
        function() return barDraft.iconSize end,
        function(v)
            if barDraft.lockRatio and (tonumber(barDraft.iconHeight) or 0) > 0 then
                local nw, nh = CD.Tracker.KeepIconRatio(v, barDraft.iconSize or 64, DraftHeight())
                SetIconSize(nw, nh)
            else
                barDraft.iconSize = v
                if w.iconHeight then w.iconHeight:Refresh() end
            end
        end)
    UI.Row(pg, -38, "Icon width", size, LX, LABEL_W)
    local height = UI.Slider(pg, 160, CD.Tracker.ICON_SIZE_MIN, CD.Tracker.ICON_SIZE_MAX, 1,
        DraftHeight,
        function(v)
            if barDraft.lockRatio then
                local nh, nw = CD.Tracker.KeepIconRatio(v, DraftHeight(), barDraft.iconSize or 64)
                SetIconSize(nw, nh)
            else
                barDraft.iconHeight = (v ~= barDraft.iconSize) and v or 0
                if w.squareIcons then w.squareIcons:Refresh() end
            end
        end)
    UI.Row(pg, -64, "Icon height", height, LX, LABEL_W)
    local square = UI.At(UI.Check(pg, "Square icons",
        function() return (tonumber(barDraft.iconHeight) or 0) <= 0 end,
        function(v)
            barDraft.iconHeight = v and 0 or (barDraft.iconSize or 64)
            height:Refresh()
        end), pg, LX + LABEL_W, -92)
    UI.Tooltip(square, "Square icons", "Keeps the icons square. Untick it, or move the height, for wider or taller icons; the picture is cropped to fit, never stretched. Round icons are always square.")
    local lock = UI.At(UI.Check(pg, "Lock the ratio",
        function() return barDraft.lockRatio == true end,
        function(v) barDraft.lockRatio = v and true or false end), pg, LX + LABEL_W + 112, -92)
    UI.Tooltip(lock, "Lock the ratio", "Moving the width moves the height with it (and the other way round), so wider or taller icons keep their shape as they grow or shrink. Match action bars turns this on.")
    -- Copies the width and height of your action bar buttons.
    local match = UI.At(UI.Button(pg, 140, 22, "Match action bars"), pg, LX + LABEL_W, -116)
    match:SetScript("OnClick", function()
        local bw, bh, from = CD.ActionButtonSize()
        if not bw then
            NS.Print("Couldn't find an action bar button to measure.")
            return
        end
        barDraft.lockRatio = true
        SetIconSize(bw, bh)
        NS.Print(("Icons set to %d x %d from %s."):format(bw, bh, from))
    end)
    UI.Tooltip(match, "Match action bars", "Sets the icon width and height to the size of your first action bar button as it shows on screen (ElvUI, Bartender, Dominos or the game's own bars), and locks the ratio so resizing keeps that shape.")
    w.matchActionBars, w.iconSize, w.iconHeight, w.squareIcons, w.lockRatio = match, size, height, square, lock
    for _, c in ipairs({ size, height, square, lock }) do table.insert(controls, c) end

    UI.Section(pg, "Arrangement", LX, -150, LW)
    local orient = UI.Dropdown(pg, 200, DIRECTIONS, function() return barDraft.orientation end, function(v)
        barDraft.orientation = v
        Tab:RefreshBars()
    end)
    w.orientLabel = UI.Row(pg, -176, "Orientation", orient, LX, LABEL_W)
    local growth = UI.Segment(pg, {
        { value = "FORWARD", text = "Left to right" },
        { value = "REVERSE", text = "Right to left" },
    }, function() return barDraft.growth end, function(v) barDraft.growth = v end, 112)
    UI.Row(pg, -202, "Icons go", growth, LX, LABEL_W)
    local growFrom = UI.Segment(pg, {
        { value = "START", text = "Left" },
        { value = "CENTER", text = "Center" },
        { value = "END", text = "Right" },
    }, function() return barDraft.growFrom end, function(v) barDraft.growFrom = v end, 78)
    w.growFromLabel = UI.Row(pg, -228, "Grows from", growFrom, LX, LABEL_W)
    w.growFromInfo = CD.InfoIconAfter(w.growFromLabel, "Grows from",
        "Where the shown icons gather when some are hidden. Center keeps them in the middle, so the bar grows outward both ways as icons appear. Needs \"Close the gaps when an icon hides\" on.", pg)
    local spacing = UI.Slider(pg, 150, 0, 20, 1,
        function() return barDraft.spacing end, function(v) barDraft.spacing = v end)
    UI.Row(pg, -254, "Spacing", spacing, LX, LABEL_W)
    local closeGaps = UI.At(UI.Check(pg, "Close the gaps when an icon hides",
        function() return barDraft.closeGaps and true or false end,
        function(v) barDraft.closeGaps = v and true or false; Tab:RefreshBars() end), pg, LX, -282)
    UI.At(UI.Text(pg, "Icons hidden by \"Hide while on cooldown\" move together. When the game hides cooldowns (in combat, Mythic+, raids or PvP) a hidden icon keeps its place.", nil, UI.MUTED, LW - 24), pg, LX + 24, -304)
    local tooltips = UI.Dropdown(pg, 150, TOOLTIP_CHOICES, function() return barDraft.tooltips or "OUT_OF_COMBAT" end,
        function(v) barDraft.tooltips = v end)
    UI.Row(pg, -362, "Tooltips", tooltips, LX, LABEL_W)
    UI.Tooltip(tooltips, "Tooltips", "Mouse over an icon to see the spell's, buff's or item's tooltip: never, only out of combat, or always. Clicks still go through the icons to what is behind them.")
    w.barTooltips = tooltips
    local background = UI.Segment(pg, {
        { value = "BAR", text = "Whole bar" },
        { value = "ICONS", text = "Each icon" },
        { value = "NONE", text = "None" },
    }, function() return barDraft.background end, function(v) barDraft.background = v end, 82)
    w.backgroundLabel = UI.Row(pg, -390, "ElvUI background", background, LX, LABEL_W)
    UI.Tooltip(background, "ElvUI background", "Which background the ElvUI appearance gives this bar. Shown only while Match ElvUI appearance is on (Home tab).")
    -- The row and its hint show only while the Home tab's Match ElvUI
    -- appearance is on; it has no effect otherwise.
    w.backgroundHint = UI.At(UI.Text(pg, "", nil, UI.MUTED, LW), pg, LX, -414)
    w.orientation, w.growth, w.spacing = orient, growth, spacing
    w.background, w.closeGaps, w.growFrom = background, closeGaps, growFrom
    for _, c in ipairs({ orient, growth, growFrom, spacing, tooltips, background, closeGaps }) do table.insert(controls, c) end

    w.placePanel = AV.BuildSizePosition(pg, RX, -12, {
        getCfg = LiveBarConfig, width = RW, labelW = LABEL_W, sliderW = 150, noun = "bar",
        size = false, layer = true,
        changed = function()
            -- A spot saved for the active Edit Mode layout would win over
            -- the new place, so it is cleared (bug b-cd-editmode-drag).
            local cfg = LiveBarConfig()
            if not cfg then return end
            local layout = CD.Tracker.GetActiveLayoutName()
            if layout and type(cfg.editModePositions) == "table" then cfg.editModePositions[layout] = nil end
            CD.Tracker.ApplyBarPosition(state.barId)
            CD.Tracker.SaveBarsToCharDB()
            Tab:RefreshBars()
        end,
        position = {
            excludeFrame = function() local bar = state.barId and CD.Tracker.GetBar(state.barId); return bar and bar.frame end,
            after = function(st)
                w.editModeNote = st:Note("", { color = UI.GOLD, lines = 4, showIf = function()
                    local cfg = LiveBarConfig()
                    local layout = CD.Tracker.GetActiveLayoutName()
                    return cfg ~= nil and layout ~= nil and type(cfg.editModePositions) == "table" and cfg.editModePositions[layout] ~= nil
                end }).fs
            end,
        },
    })
    local pp = w.placePanel
    w.pickTarget, w.attachTo, w.resetPosition = pp.pick, pp.attachTo, pp.reset
    w.barPoint, w.targetPoint, w.layerMenu, w.attachedTo, w.lostWarning = pp.point, pp.targetPoint, pp.layer, pp.target, pp.lostWarning
    UI.Tooltip(w.resetPosition, "Reset position", "Puts the bar back in the middle of the screen. A spot saved for it in Edit Mode for your current layout is cleared too.")
    table.insert(controls, pp)
    w.barGroup = Tab._BuildGroupPart(pg, RX, -300, RW, function() return "T", state.barId end)
end

--------------------------------------------------------------------------
-- Tab: Frame
-- The frame round the whole row, and what is behind its icons.
--------------------------------------------------------------------------

-- Creates a draft checkbox that redraws the tab when it changes.
local function LiveCheck(parent, label, field)
    return UI.Check(parent, label, function() return barDraft[field] and true or false end,
        function(v) barDraft[field] = v and true or false; Tab:RefreshBars() end)
end

local function BuildFramePage(pg, controls)
    local inner = RIGHT_W - 28
    UI.Section(pg, "Frame", LX, -12, inner)
    w.framePicker = AV.UI.BorderPicker(pg, {
        x = LX, y = -38, w = inner, h = 170,
        get = function() return barDraft.edgeStyle end,
        set = function(key) barDraft.edgeStyle = key end,
        getColor = function()
            local c = barDraft.edgeColor or { 1, 1, 1, 1 }
            return c[1] or 1, c[2] or 1, c[3] or 1, c[4] or 1, c.class
        end,
        setColor = function(r, g, b, a, cls) barDraft.edgeColor = NS.ClassColorTable(r, g, b, a, cls) end,
        getMatch = function() return barDraft.edgeMatch ~= false end,
        setMatch = function(on) barDraft.edgeMatch = on end,
        getSize = function() return barDraft.edgeSize end,
        setSize = function(n) barDraft.edgeSize = n end,
        matchColor = function()
            local bar = state.barId and CD.Tracker.GetBar(state.barId)
            local c = bar and CD.Tracker.BarEdgeColor(bar.config) or { 1, 1, 1, 1 }
            return c[1] or 1, c[2] or 1, c[3] or 1
        end,
        matchLabel = "Match the icons", matchWhat = "the first icon's edge",
        matchTip = "The border takes the color of the first icon's edge (its ring or plain edge). With no edge it is white.",
        noneNote = "No border round the bar.",
        changed = function() end,
    })
    UI.Section(pg, "Behind the icons", LX, -226, inner)
    local backdrop = UI.At(LiveCheck(pg, "Plain color", "showBackdrop"), pg, LX, -254)
    UI.Tooltip(backdrop, "Plain color", "A flat color behind the icons, filling the frame. A picture is drawn over it.")
    local bgColor = UI.Swatch(pg, function()
        local c = barDraft.bgColor or { 0, 0, 0, 0.6 }
        return c[1] or 0, c[2] or 0, c[3] or 0, c[4] or 1, c.class
    end, function(r, g, b, a, cls)
        barDraft.bgColor = NS.ClassColorTable(r, g, b, a, cls)
        Tab:RefreshBars()
    end, true)
    UI.At(bgColor, pg, LX + LABEL_W + 30, -252)
    local padding = UI.Slider(pg, 160, 0, CD.Tracker.PADDING_MAX, 1,
        function() return barDraft.framePadding or 4 end, function(v) barDraft.framePadding = v end)
    UI.Row(pg, -318, "Padding", padding, LX, LABEL_W)
    UI.Tooltip(padding, "Padding", "How far the frame, background and fill reach past the icons, in pixels.")
    UI.At(UI.Text(pg, "The frame and fill cover every icon's place, so they keep their size when icons hide. On a diagonal bar they fill the square the steps make.", nil, UI.MUTED, inner), pg, LX, -350)

    UI.At(UI.Text(pg, "Picture", nil, UI.LABEL), pg, LX, -290)
    w.fillDesigner = AV.UI.ArtRow(pg, {
        rowX = LX + LABEL_W, rowY = -282, rowW = 300, title = "Behind the icons",
        forWhat = function() return barDraft.name end,
        get = function() return barDraft.fillArt end,
        set = function(a) barDraft.fillArt = a end,
        changed = function() WriteBarLive(); w.fillDesigner:Sync() end,
        hold = function()
            local id, was = state.barId, CD.Tracker.DeepCopy(barDraft.fillArt)
            return function()
                if state.barId ~= id then return end
                barDraft.fillArt = was
                WriteBarLive()
                w.fillDesigner:Load()
                Tab:RefreshBars()
            end
        end,
        defaults = function() return AV.CreateDefaultArtLayerConfig() end,
        target = function()
            local fw, fh = CD.Tracker.FrameSizeFor(barDraft)
            local pad = 2 * (barDraft.framePadding or 0)
            return { name = barDraft.name or "Icons", width = fw + pad, height = fh + pad, bar = true }
        end,
        look = true, nyx = true, defaultBlend = "BLEND", forgetOnRemove = true,
        note = "Drawn behind the icons, over the plain color.",
    })
    w.showBackdrop, w.bgColor, w.framePadding = backdrop, bgColor, padding
    for _, c in ipairs({ backdrop, bgColor, padding }) do table.insert(controls, c) end
end

--------------------------------------------------------------------------
-- Tab: Visibility
--------------------------------------------------------------------------

local function BuildShowPage(pg, controls)
    w.showWhenPanel = AV.BuildShowWhen(pg, 14, -14, { getCfg = function() return barDraft end,
        changed = function() Tab:RefreshBars() end, width = RIGHT_W - 28, specs = true, noun = "row" })
    -- The note sits under the panel, which is taller with spec rows.
    local note = UI.Text(pg, "Test values, Move Mode and the game's Edit Mode always show the row, so you can set it up anywhere. A row with Shown unticked stays hidden.", nil, UI.MUTED, RIGHT_W - 28)
    note:SetPoint("TOPLEFT", w.showWhenPanel, "BOTTOMLEFT", 0, -6)
    w.showWhenNote = note
    table.insert(controls, w.showWhenPanel)
end

--------------------------------------------------------------------------
-- Tab: Icons
-- The settings of the icon chosen in the strip (state.drawer is its place
-- on the tracker): how it glows, its shape and edge, what it tracks, its
-- animation and numbers, and when it shows. Every change saves at once
-- and shows on the preview.
--------------------------------------------------------------------------

-- Returns the words for a trigger on an entry of the given kind.
local function TriggerText(kind, trigger)
    if kind == "BUFF" and trigger == "BUFF_ACTIVE" then return "It is up" end
    return TRIGGER_TEXT[trigger] or tostring(trigger)
end

-- Returns the trigger choices for the open entry: the ones its kind offers.
local function TriggerChoices()
    local item = AbilityItem(state.drawer)
    local kind = item and item.kind or "SPELL"
    local out = {}
    for _, t in ipairs(CD.Tracker.KIND_TRIGGERS[kind] or CD.Tracker.KIND_TRIGGERS.SPELL) do
        table.insert(out, { value = t, text = TriggerText(kind, t) })
    end
    return out
end

-- Returns, for a buff entry, the line under its name, the line in its
-- drawer, their color and a note shown under its row (or nil), from how
-- the buff is read (CD.Tracker.BuffStatus).
local function BuffWords(item)
    if not ((item.spellID and item.spellID ~= 0) or item.auraName) then
        return "Click the icon to pick one", "Pick a buff to track.", UI.MUTED
    end
    local status = CD.Tracker.BuffStatus(item)
    if status == "HIDDEN" then
        local where = item.auraUnit == "target" and "Your debuff on target" or "Buff on you"
        return where, "The game hides this buff from addons in combat. Pick another with Pick a buff...",
            UI.RED, "The game hides this buff from addons. It works out of combat only."
    elseif status == "CDM" and not CD.Tracker.InCDMLayout(item.cdmID) then
        return "Not in Cooldown Manager",
            "Add it to the game's Cooldown Manager to use it in combat.", UI.GOLD
    elseif status == "CDM" then
        return "Cooldown Manager buff", "Follows the game's Cooldown Manager, so it works in combat.", UI.MUTED
    elseif status == "READABLE" then
        local where = item.auraUnit == "target" and "Your debuff on target" or "Buff on you"
        return where .. ", always readable", "The game never hides it from addons, so it works in combat.", UI.MUTED
    end
    local where = item.auraUnit == "target" and "Your debuff on target" or "Buff on you"
    return where, "", UI.MUTED
end
Tab._BuffWords = BuffWords

-- Returns the line under an entry's name (what it tracks), its color and
-- a note for under the row (or nil).
local function EntryDetail(item)
    local kind = item.kind or "SPELL"
    if kind == "BUFF" then
        local text, _, color, note = BuffWords(item)
        if note then color = UI.MUTED end
        return text, color, note
    elseif kind == "ITEM" then
        if not item.itemID then return "Click the icon to pick one" end
        local n = CD.Tracker.ItemCount(item.itemID)
        if n then return ("Item %d, you have %d"):format(item.itemID, n) end
        return "Item " .. item.itemID
    elseif kind == "TRINKET" then
        return item.slot == 14 and "Trinket slot 14 (bottom)" or "Trinket slot 13 (top)"
    end
    if item.spellID and item.spellID ~= 0 then return "Spell " .. item.spellID end
    return "Click the icon to pick one"
end

-- Adds an entry of the given kind to the shown tracker, chooses it and
-- opens what is needed to fill it in (a trinket slot needs nothing).
local function AddEntry(kind)
    local bar = AbilityBar()
    if not bar then NS.Print("Make a row of icons first: + New, on Abilities.") return end
    if #bar.config.items >= CD.Tracker.MAX_ITEMS then
        NS.Print(("A row holds up to %d icons. Make another row for more."):format(CD.Tracker.MAX_ITEMS))
        return
    end
    local index = CD.Tracker.AddItem(state.abilityBarId, kind == "SPELL" and 0 or nil, kind)
    CD.Tracker.SaveBarsToCharDB()
    if not index then return end
    state.drawer, state.picked, state.barPage = index, nil, Tab.PAGE_LIST
    Tab:Refresh()
    if kind == "SPELL" then OpenSpellPicker(index)
    elseif kind == "ITEM" then OpenItemPicker(index)
    elseif kind == "BUFF" then OpenBuffPicker(index) end
end
Tab.AddEntry = AddEntry

-- Opens what changes what an entry tracks: the spell, item or buff picker.
local function OnIconClick(index)
    local item = AbilityItem(index)
    if not item then return end
    if item.kind == "ITEM" then OpenItemPicker(index)
    elseif item.kind == "BUFF" then OpenBuffPicker(index)
    elseif item.kind ~= "TRINKET" then OpenSpellPicker(index) end
end
Tab._ChangeTracked = OnIconClick

-- The game's gold, the glow color when an entry has no color of its own.
local GLOW_GOLD = { 1, 0.82, 0.1, 1 }

-- The saved fields of an icon's two glows.
local GLOWS = {
    READY = { on = "glow", look = "glowLook", tint = "glowTint", color = "glowColor", match = "glowMatch", size = "glowSize", power = "glowPower" },
    PROC = { on = "procGlow", look = "procLook", tint = "procTint", color = "procColor", match = "procMatch", size = "procSize", power = "procPower" },
}

-- Returns the color a glow has when none is picked: white for Blaze, the
-- class color for a Ready glow in Nyx or Breathe, else gold.
local function OwnGlowColor(it, which)
    local look = it and it[GLOWS[which].look]
    if look == "BLAZE" then return { 1, 1, 1, 1 } end
    if which == "READY" and (look == "NYX" or look == "PULSE") then return CD.Tracker.ClassColor(), true end
    return GLOW_GOLD
end

-- Returns whether a glow is in the player's class color.
local function GlowIsClass(it, which)
    local k = GLOWS[which]
    if not it or it[k.match] then return false end
    if it[k.tint] then return type(it[k.color]) == "table" and it[k.color].class == true end
    return select(2, OwnGlowColor(it, which)) == true
end

-- Creates a glow's small color square. getItem returns the row's entry;
-- saved runs after a change; which is READY or PROC. A left click picks a
-- color (and colors the glow); a right click goes back to the look's own.
local function GlowSwatch(parent, getItem, saved, which)
    local k = GLOWS[which or "READY"]
    local sw = CreateFrame("Button", nil, parent, "BackdropTemplate")
    sw:SetSize(18, 18)
    sw:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    local function color()
        local it, bar = getItem(), AbilityBar()
        local edge = it and bar and it[k.match] and CD.Tracker.EdgeColor(CD.Tracker.ItemLook(it, bar.config))
        local c = edge or (it and it[k.tint] and it[k.color]) or (OwnGlowColor(it, which or "READY"))
        return c[1], c[2], c[3], c[4] or 1
    end
    function sw:Refresh()
        local r, g, b = color()
        UI.Flat(self, { r, g, b, 1 }, { 0.8, 0.8, 0.85, 1 })
    end
    sw:SetScript("OnClick", function(self, button)
        local it = getItem()
        if not it then return end
        if button == "RightButton" then
            it[k.tint], it[k.match] = false, false
            saved()
            return
        end
        local r, g, b, a = color()
        local oldColor, oldTint, oldMatch = it[k.color], it[k.tint], it[k.match]
        UI.PickColor(r, g, b, a, false, function(nr, ng, nb)
            local cur = getItem()
            if not cur then return end
            cur[k.color] = { nr, ng, nb, 1 }
            cur[k.tint], cur[k.match] = true, false
            saved()
        end, function()
            local cur = getItem()
            if not cur then return end
            cur[k.color], cur[k.tint], cur[k.match] = oldColor, oldTint, oldMatch
            saved()
        end)
    end)
    UI.Tooltip(sw, "Glow color", which == "PROC" and "Click to pick the glow's color. Right-click to go back to the default: white for Blaze, gold for the others. The color shows in combat too."
        or "Click to pick the glow's color. Right-click to go back to the default: gold for Game, your class color for Nyx and Breathe, white for Blaze. The color shows in combat too.")
    sw:Refresh()
    return sw
end
Tab._GlowSwatch = GlowSwatch

-- The stack and time texts' outlines.
local TEXT_OUTLINES = {
    { value = "NONE", text = "No outline" },
    { value = "OUTLINE", text = "Thin outline" },
    { value = "THICKOUTLINE", text = "Thick outline" },
}

-- Returns a small color swatch for the field key of the open entry (a
-- color { r, g, b, a }). A click picks the color; a right click turns
-- class color on or off (the color follows the character logged in; a
-- small C shows on the square).
local function TextSwatch(parent, item, key, title, save)
    local sw = CreateFrame("Button", nil, parent, "BackdropTemplate")
    sw:SetSize(18, 18)
    sw:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    local function color()
        local it = item()
        local c = it and it[key] or { 1, 1, 1, 1 }
        return c[1], c[2], c[3], c[4] or 1
    end
    sw.classMark = sw:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    sw.classMark:SetPoint("CENTER", sw, "CENTER", 0, 0)
    sw.classMark:SetText("C")
    function sw:Refresh()
        local r, g, b = color()
        UI.Flat(self, { r, g, b, 1 }, { 0.8, 0.8, 0.85, 1 })
        local it = item()
        self.classMark:SetShown(it and type(it[key]) == "table" and it[key].class == true or false)
        local light = (r * 0.3 + g * 0.59 + b * 0.11) > 0.6
        self.classMark:SetTextColor(light and 0 or 1, light and 0 or 1, light and 0 or 1, 1)
    end
    sw:SetScript("OnClick", function(self, button)
        local it = item()
        if not it then return end
        if button == "RightButton" then
            local r, g, b, a = color()
            if type(it[key]) == "table" and it[key].class then
                it[key] = NS.ClassColorTable(r, g, b, a, nil)
            else
                local cr, cg, cb = UI.ClassRGB()
                if not cr then return end
                it[key] = NS.ClassColorTable(cr, cg, cb, a, true)
            end
            save(true)
            return
        end
        local r, g, b, a = color()
        local old = it[key]
        UI.PickColor(r, g, b, a, false, function(nr, ng, nb)
            local cur = item()
            if not cur then return end
            cur[key] = { nr, ng, nb, 1 }
            save(true)
        end, function()
            local cur = item()
            if not cur then return end
            cur[key] = old
            save(true)
        end)
    end)
    UI.Tooltip(sw, title, "Click to pick the color. " .. UI.CLASS_COLOR_TIP)
    sw:Refresh()
    return sw
end
Tab._TextSwatch = TextSwatch

-- The stack count's places.
local STACK_POSITIONS = {
    { value = "CENTER", text = "Center" },
    { value = "TOPLEFT", text = "Top left" },
    { value = "TOPRIGHT", text = "Top right" },
    { value = "BOTTOMLEFT", text = "Bottom left" },
    { value = "BOTTOMRIGHT", text = "Bottom right" },
}

-- The kinds the editor's Type menu offers: a buff only for an entry that
-- already is one (buffs are added from Buffs).
local function KindChoices()
    local it = AbilityItem(state.drawer)
    local out = {}
    for _, c in ipairs(KIND_CHOICES) do
        if c.value ~= "BUFF" or (it and it.kind == "BUFF") then out[#out + 1] = c end
    end
    return out
end
Tab._KindChoices = KindChoices

-- Builds the glow, shape and edge parts (left column) on f. it returns the
-- open entry; saved runs after a change.
local function BuildLookPart(f, it, saved)
    local LL = 96
    UI.Section(f, "Glow", LX, -108, LW)
    -- One glow: how it looks (None turns it off), its color and Match the
    -- edge.
    local function GlowRow(which, y, label, tip)
        local k = GLOWS[which]
        local row = {}
        row.label = UI.At(UI.Text(f, label, nil, UI.LABEL), f, LX, y - 4)
        row.look = UI.At(UI.Segment(f, {
            { value = "NONE", text = "None" }, { value = "PROC", text = "Game" },
            { value = "NYX", text = "Nyx" }, { value = "PULSE", text = "Breathe" }, { value = "BLAZE", text = "Blaze" },
        }, function() local i = it(); return i and i[k.on] and i[k.look] or "NONE" end, function(v)
            local i = it()
            if not i then return end
            i[k.on] = v ~= "NONE"
            if v ~= "NONE" then i[k.look] = v end
            -- The preview shows the glow being set.
            if which == "PROC" and v ~= "NONE" then state.previewState = "PROC" elseif which == "READY" then state.previewState = "READY" end
            saved()
        end, 52), f, LX + LL, y)
        UI.Tooltip(row.look, label, tip)
        row.swatch = GlowSwatch(f, it, saved, which)
        UI.At(row.swatch, f, LX + LL, y - 28)
        row.match = UI.Check(f, "Match the edge", function() local i = it(); return i and i[k.match] and true or false end,
            function(v) local i = it(); if i then i[k.match] = v and true or false; saved() end end)
        row.match:SetPoint("LEFT", row.swatch, "RIGHT", 8, 0)
        UI.Tooltip(row.match, "Match the edge", "The glow takes the color of this icon's edge (its ring or plain edge). Picking a color with the square turns this off.")
        row.class = UI.Check(f, "Class color", function() return GlowIsClass(it(), which) end, function(v)
            local i = it()
            if not i then return end
            local r, g, b = UI.ClassRGB()
            if v and not r then return end
            i[k.match], i[k.tint] = false, true
            if v then
                i[k.color] = NS.ClassColorTable(r, g, b, 1, true)
            else
                local own, class = OwnGlowColor(i, which)
                i[k.color] = CD.Tracker.DeepCopy(class and GLOW_GOLD or own)
                i[k.tint] = class == true
            end
            saved()
        end)
        row.class:SetPoint("LEFT", row.match.label, "RIGHT", 8, 0)
        UI.Tooltip(row.class, "Class color", "The glow takes the class color of the character you are logged in on.")
        row.size = UI.Slider(f, 36, CD.Tracker.BLAZE_MIN, CD.Tracker.BLAZE_MAX, 0.05,
            function() local i = it(); return i and i[k.size] or 1 end,
            function(v) local i = it(); if i then i[k.size] = v; saved() end end,
            function(v) return math.floor(v * 100 + 0.5) .. "%" end)
        UI.At(row.size, f, LX, y - 27)
        UI.Tooltip(row.size, "Blaze size", "How far the flames reach past the icon. 100% is the regular size.")
        row.power = UI.Dropdown(f, 92, { { value = "LOW", text = "Low" }, { value = "REGULAR", text = "Regular" }, { value = "HIGH", text = "High" } },
            function() local i = it(); return i and i[k.power] or "REGULAR" end,
            function(v) local i = it(); if i then i[k.power] = v; saved() end end)
        UI.At(row.power, f, LX + LW - 92, y - 27)
        UI.Tooltip(row.power, "Blaze brightness", "How bright the flames are.")
        return row
    end
    f.readyGlow = GlowRow("READY", -134, "When ready", "Shows while the icon is ready to use (see Effects start when). Game: the animated glow the game puts on procs. Nyx: a soft, still glow round the icon. Breathe: the same, slowly brightening and fading. Blaze: the Game glow with flames turning behind the icon, for the spell you never want to miss.")
    f.procGlow = GlowRow("PROC", -188, "On a proc", "Shows while the game lights this spell up: a free cast, an empowered one, an extra charge and so on. It takes the ready glow's place until the proc ends. Same choices, with a color of its own, so a proc can stand out.")

    local function look()
        local i, bar = it(), AbilityBar()
        return i and bar and CD.Tracker.ItemLook(i, bar.config) or {}
    end
    local function set(key, value)
        local i, bar = it(), AbilityBar()
        if i and bar then CD.Tracker.SetItemLook(i, bar.config, key, value) end
    end
    UI.Section(f, "Shape and edge", LX, -246, LW)
    f.shape = UI.Segment(f, { { value = "SQUARE", text = "Square" }, { value = "ROUND", text = "Round" } },
        function() return look().iconShape or "SQUARE" end, function(v) set("iconShape", v); saved() end, 72)
    UI.Row(f, -272, "Shape", f.shape, LX, LL)
    -- One choice for the plain edge, the rings and the borders.
    local FIELD = { shape = "iconShape", ring = "showRing", border = "showBorder", ringArt = "ringArt", ringColor = "ringColor",
        ringShown = "ringColor", borderShown = "borderColor" }
    f.edge = AV.UI.EdgeRow(f, 200, {
        plain = true,
        get = function(name)
            if name == "shape" then return look().iconShape or "SQUARE" end
            return FIELD[name] and look()[FIELD[name]]
        end,
        set = function(name, v) if FIELD[name] then set(FIELD[name], v) end end,
        changed = function() saved() end,
    })
    UI.Row(f, -298, "Edge", f.edge, LX, LL)
    -- The edge's color: the ring's or the plain edge's.
    local proxy = setmetatable({}, { __index = function(_, k) return look()[k] end, __newindex = function(_, k, v) set(k, v) end })
    local function onLook() return it() and proxy or nil end
    f.ringColor = TextSwatch(f, onLook, "ringColor", "Edge color", saved)
    f.ringColor:SetPoint("LEFT", f.edge, "RIGHT", 10, 0)
    f.edgeColor = TextSwatch(f, onLook, "borderColor", "Edge color", saved)
    f.edgeColor:SetPoint("LEFT", f.edge, "RIGHT", 10, 0)
    f.edgeSize = UI.Slider(f, 80, 1, CD.Tracker.BORDER_MAX, 1, function() return look().borderSize or 2 end,
        function(v) set("borderSize", v); saved() end)
    f.edgeSizeLabel = UI.Row(f, -330, "Thickness", f.edgeSize, LX, LL)
    UI.Tooltip(f.edgeSize, "Edge thickness", "How thick the plain edge is.")
    f.edgeNote = UI.At(UI.Text(f, "White keeps the ring's own colors.", nil, UI.MUTED), f, LX + LL, -332)

    -- Gives every icon on the tracker this one's appearance, after asking.
    f.applyAll = UI.Button(f, 250, 22, "", true)
    f.applyAll:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", LX, 12)
    f.applyAll:SetScript("OnClick", function()
        local id, item = state.abilityBarId, it()
        if not item then return end
        AV.UI.Confirm("NYXSTUDIO_ICONS_APPLY_ALL", "Give every icon in this row this icon's appearance? "
            .. "Their glows, shape, edge, animation and text change. What each one tracks stays.", "Apply to all", function()
            -- Another icon or tracker may be chosen by the time of the answer.
            if state.abilityBarId ~= id or it() ~= item then return end
            CD.Tracker.ApplyAppearance(id, state.drawer)
            CD.Tracker.SaveBarsToCharDB()
            Tab:Refresh()
        end)
    end)
    UI.Tooltip(f.applyAll, "Give all icons this appearance", "Gives every icon in this row this icon's glows, shape, edge, animation, stack and time text, gray and cast animation. What each icon tracks, when its effects start and when it hides stay its own. New icons in this row start with the same shape and edge.")

    -- Redraws the parts from the open entry.
    function f:RefreshLook(item, count)
        local isSpell = (item.kind or "SPELL") == "SPELL"
        f.readyGlow.label:SetText(item.kind == "BUFF" and "While it's up" or "When ready")
        local l = look()
        local edged = CD.Tracker.EdgeColor(l) ~= nil
        for which, row in pairs({ READY = f.readyGlow, PROC = f.procGlow }) do
            local k = GLOWS[which]
            local shown = which == "READY" or isSpell
            for _, x in pairs(row) do x:SetShown(shown) end
            row.look:Refresh()
            row.swatch:Refresh()
            row.match:Refresh()
            row.class:Refresh()
            row.size:Refresh()
            row.power:Refresh()
            local on = item[k.on] and true or false
            row.swatch:SetEnabled(on)
            row.swatch:SetAlpha(on and 1 or UI.DISABLED_ALPHA)
            row.match:SetEnabled(on and edged)
            row.match:SetAlpha(on and edged and 1 or UI.DISABLED_ALPHA)
            row.class:SetEnabled(on)
            row.class:SetAlpha(on and 1 or UI.DISABLED_ALPHA)
            row.size:SetShown(shown and on and item[k.look] == "BLAZE")
            row.power:SetShown(row.size:IsShown())
            -- Shorter words beside the brightness menu.
            row.match.label:SetText(row.size:IsShown() and "Edge" or "Match the edge")
            row.class.label:SetText(row.size:IsShown() and "Class" or "Class color")
        end
        f.shape:Refresh()
        f.edge:Refresh()
        local takes = AV.EdgeTakesColor(f.edge:Value())
        f.ringColor:SetShown(l.showRing and takes and true or false)
        f.edgeNote:SetShown(l.showRing and not l.showBorder and takes and not (AV.EdgeEntry(l.ringArt) and not AV.EdgeHasOwnColors(l.ringArt)) and true or false)
        f.edgeColor:SetShown(l.showBorder and not l.showRing and true or false)
        f.edgeSize:SetShown(l.showBorder and not l.showRing and true or false)
        f.ringColor:Refresh()
        f.edgeColor:Refresh()
        f.edgeSize:Refresh()
        f.edgeSizeLabel:SetShown(l.showBorder and not l.showRing and true or false)
        f.applyAll:SetEnabled(count > 1)
        f.applyAll:SetText(("Give all %d icons this appearance"):format(count))
    end
end

-- Builds "What it tracks" (left column): the kind, and the fields each
-- kind needs (shown only for that kind).
local function BuildTrackedPart(d, pg, item, save, controls)
    local LL = 96
    UI.Section(pg, "What it tracks", LX, -356, LW)
    d.kind = UI.Dropdown(pg, 160, KindChoices,
        function() local it = item(); return it and it.kind or "SPELL" end,
        function(v)
            local it = item()
            if not it or it.kind == v then return end
            it.kind = v
            if not CD.Tracker.Contains(CD.Tracker.KIND_TRIGGERS[v], it.trigger) then it.trigger = CD.Tracker.DefaultTriggerFor(v) end
            save(true)
            if v == "ITEM" and not it.itemID then OpenItemPicker(state.drawer) end
        end)
    UI.Row(pg, -382, "Type", d.kind, LX, LL)
    table.insert(controls, d.kind)
    d.kindParts = { SPELL = {}, BUFF = {}, ITEM = {}, TRINKET = {} }
    local function part(kind, ...)
        for _, x in ipairs({ ... }) do table.insert(d.kindParts[kind], x) end
    end

    -- Spell
    d.spellBox = UI.Edit(pg, 90, function() local it = item(); return it and it.spellID or "" end, function(text)
        local n = tonumber(text)
        local it = item()
        if it and n and n > 0 then
            it.spellID = math.floor(n)
            save(true)
        else
            d.spellBox:Refresh()
        end
    end)
    d.spellBox:SetScript("OnReceiveDrag", function() TakeDroppedSpell(state.drawer) end)
    local spellLabel = UI.Row(pg, -408, "Spell ID", d.spellBox, LX, LL)
    local spellHint = UI.Text(pg, "or drop one on the icon", nil, UI.MUTED)
    spellHint:SetPoint("LEFT", d.spellBox, "RIGHT", 8, 0)
    d.pickSpell = UI.At(Btn(pg, 130, 20, "Pick a spell...", function() OpenSpellPicker(state.drawer) end), pg, LX + LL, -434)
    part("SPELL", d.spellBox, spellLabel, spellHint, d.pickSpell)

    -- Buff or debuff: chosen in the buff picker, which offers only buffs
    -- that keep working in combat. The line under it says how it is read.
    d.buffName = UI.Text(pg, "", "GameFontHighlight")
    d.buffName:SetWidth(140)
    d.buffName:SetWordWrap(false)
    local buffLabel = UI.Row(pg, -408, "Buff", d.buffName, LX, LL)
    d.buffName:ClearAllPoints()
    d.buffName:SetPoint("TOPLEFT", pg, "TOPLEFT", LX + LL, -412)
    d.pickBuff = UI.At(Btn(pg, 110, 20, "Pick a buff...", function() OpenBuffPicker(state.drawer) end), pg, LX + LL + 146, -406)
    UI.Tooltip(d.pickBuff, "Pick a buff", "Choose from the buffs that keep working in combat: your spec's buffs in the game's Cooldown Manager, and the ones the game never hides from addons.")
    d.buffStatus = UI.At(UI.Text(pg, "", nil, UI.MUTED, LW - LL), pg, LX + LL, -434)
    -- For a Cooldown Manager buff the player's layout doesn't show yet:
    -- puts it in the game's Tracked Buffs (requested December 15, 2026).
    d.addToCDM = UI.At(Btn(pg, 190, 20, "Add to the Cooldown Manager", function()
        local it = item()
        if not (it and it.cdmID) then return end
        local n, why = CD.Tracker.AddToCDM({ it.cdmID }, CD.Tracker.CDM_TRACKED_BUFF)
        if not n then
            NS.Print(CD.Tracker.CDMWhyText(why))
        elseif C_Timer and C_Timer.After then
            C_Timer.After(0.5, function() CD.Tracker.ResetCDMCache(); Tab:RefreshAbilities() end)
        end
        Tab:RefreshAbilities()
    end), pg, LX + LL, -432)
    UI.Tooltip(d.addToCDM, "Add to the Cooldown Manager", "This buff isn't in your Cooldown Manager yet, so the tracker can't follow it in combat. This puts it in the game's Cooldown Settings (Tracked Buffs). Not in combat. You can move it in the game's Cooldown Settings.")
    part("BUFF", d.buffName, buffLabel, d.pickBuff, d.buffStatus, d.addToCDM)

    -- Item
    d.itemBox = UI.Edit(pg, 90, function() local it = item(); return it and it.itemID or "" end, function(text)
        local n = tonumber(text)
        local it = item()
        if it and n and n > 0 then
            it.itemID = math.floor(n)
            save(true)
        else
            d.itemBox:Refresh()
        end
    end)
    local itemLabel = UI.Row(pg, -408, "Item ID", d.itemBox, LX, LL)
    local itemHint = UI.Text(pg, "or drop one on the icon", nil, UI.MUTED)
    itemHint:SetPoint("LEFT", d.itemBox, "RIGHT", 8, 0)
    d.pickItem = UI.At(Btn(pg, 130, 20, "Pick from bags...", function() OpenItemPicker(state.drawer) end), pg, LX + LL, -434)
    part("ITEM", d.itemBox, itemLabel, itemHint, d.pickItem)

    -- Trinket slot
    d.slot = UI.Segment(pg, {
        { value = 13, text = "Top (slot 13)" },
        { value = 14, text = "Bottom (slot 14)" },
    }, function() local it = item(); return it and it.slot or 13 end,
    function(v) local it = item(); if it then it.slot = v; save(true) end end, 120)
    local slotLabel = UI.Row(pg, -408, "Slot", d.slot, LX, LL)
    d.slotNow = UI.At(UI.Text(pg, "", nil, UI.MUTED, LW - LL), pg, LX + LL, -434)
    d.slotNow:SetWordWrap(false)
    part("TRINKET", d.slot, slotLabel, d.slotNow)

    for _, c in ipairs({ d.spellBox, d.itemBox, d.slot }) do table.insert(controls, c) end

end

-- Builds "When it shows" (right column).
local function BuildShowPart(d, pg, item, save, controls)
    UI.Section(pg, "When it shows", RX, -310, RW)
    d.trigger = UI.Dropdown(pg, 170, TriggerChoices,
        function() local i = item(); return i and i.trigger or "COOLDOWN_READY" end,
        function(v) local i = item(); if i then i.trigger = v; save(true) end end)
    UI.Row(pg, -336, "Effects start when", d.trigger, RX, 126)
    UI.Tooltip(d.trigger, "Effects start when", "When the icon's glow and animation start: when it is ready, when a buff is up, or on the game's proc glow. While that holds, the icon is active.")
    table.insert(controls, d.trigger)
    local function part(kind, ...)
        for _, x in ipairs({ ... }) do table.insert(d.kindParts[kind], x) end
    end
    d.hideOnCooldown = UI.At(UI.Check(pg, "Hide while on cooldown",
        function() local it = item(); return it and it.hideOnCooldown and true or false end,
        function(v) local it = item(); if it then it.hideOnCooldown = v and true or false; save(true) end end), pg, RX, -374)
    d.hideInfo = CD.InfoIconAfter(d.hideOnCooldown.label, "Hide while on cooldown",
        "Shows the icon only while it is ready (a buff: only while it is up). In combat the game can hide this, and then the icon fades but keeps its place.", pg)
    table.insert(controls, d.hideOnCooldown)
    d.needUsable = UI.At(UI.Check(pg, "Wait until usable",
        function() local it = item(); return it and it.needUsable and true or false end,
        function(v) local it = item(); if it then it.needUsable = v and true or false; save(true) end end), pg, RX, -426)
    d.usableInfo = CD.InfoIconAfter(d.needUsable.label, "Wait until usable",
        "Counts the spell as ready only when you can cast it, the way your action bar shows it: off cooldown and with enough of its resource (Fel Devastation needs 50 Fury). Until then the icon is dimmed, or hidden with Hide while on cooldown, and it does not glow or animate.", pg)
    part("SPELL", d.needUsable, d.usableInfo)
    table.insert(controls, d.needUsable)
    d.greyOnCooldown = UI.At(UI.Check(pg, "Gray while on cooldown",
        function() local it = item(); return it and it.greyOnCooldown and true or false end,
        function(v) local it = item(); if it then it.greyOnCooldown = v and true or false; save(true) end end), pg, RX, -400)
    d.greyInfo = CD.InfoIconAfter(d.greyOnCooldown.label, "Gray while on cooldown",
        "Draws the icon in gray while the spell is on cooldown (and, with Wait until usable, while you can't cast it yet), the way action bars show it. Back in color when it's ready.", pg)
    part("SPELL", d.greyOnCooldown, d.greyInfo)
    table.insert(controls, d.greyOnCooldown)
    -- The action button cast effects (December 23, 2026).
    d.castAnim = UI.Check(pg, "Cast animation",
        function() local it = item(); return it and it.castAnim and true or false end,
        function(v) local it = item(); if it then it.castAnim = v and true or false; save(true) end end)
    UI.At(d.castAnim, pg, RX, -452)
    d.castInfo = CD.InfoIcon(pg, "Cast animation",
        "Plays the game's action button effects on this icon while you cast its spell: the fill sweeping across, a burst when the cast lands, a red flash when it's interrupted, and a reticle while you pick a spot on the ground. Press Cast under Preview to see it.")
    d.castInfo:SetPoint("LEFT", d.castAnim.label, "RIGHT", 4, 0)
    part("SPELL", d.castAnim, d.castInfo)
    table.insert(controls, d.castAnim)
end

-- Builds "Animation and numbers" (right column).
local function BuildNumbersPart(d, pg, item, save, controls)
    local RL = 96
    UI.Section(pg, "Animation and numbers", RX, -108, RW)
    d.checks = {}
    for j, t in ipairs({
        { "bounce", "Animate", -134, "Makes the icon animate when it becomes active: Pulse or Bounce, once or again and again." },
        { "showStacks", "Stacks", -190, "Shows the stack count (for an item, how many you have) on the icon." },
        { "showDuration", "Time", -246, "Shows the seconds left on the cooldown, or on the buff, on the icon." },
    }) do
        local field = t[1]
        local c = UI.Check(pg, t[2], function() local i = item(); return i and i[field] and true or false end,
            function(v) local i = item(); if i then i[field] = v and true or false; save(true) end end)
        UI.At(c, pg, RX, t[3] - 1)
        UI.Tooltip(c, t[2], t[4])
        d.checks[j] = c
        table.insert(controls, c)
    end
    d.bounceStyle = UI.Segment(pg, {
        { value = "REGULAR", text = "Pulse" },
        { value = "EXTRA", text = "Bounce" },
    }, function() local it = item(); return it and it.bounceStyle or "REGULAR" end,
    function(v) local it = item(); if it then it.bounceStyle = v; save(true) end end, 80)
    UI.At(d.bounceStyle, pg, RX + RL, -134)
    UI.Tooltip(d.bounceStyle, "Animation", "Pulse grows and shrinks the icon in place. Bounce makes it jump with a squash and stretch and a quick second hop. Press Play to see it.")
    d.bounceWhen = UI.Dropdown(pg, RW - RL, BOUNCE_WHEN,
        function() local it = item(); return it and it.bounceWhen or "ONCE" end,
        function(v) local it = item(); if it then it.bounceWhen = v; save(true) end end)
    d.whenLabel = UI.Row(pg, -160, "Repeat", d.bounceWhen, RX, RL)
    CD.InfoIconAfter(d.whenLabel, "Repeat", "Once plays when the icon becomes active. Keeps animation repeats the pulse or bounce, with a short pause, for as long as it is active.", pg)

    -- Stack count and time left: a size slider and color swatch, then a
    -- corner and outline menu, for each.
    local function TextRows(which, y, name, sizeInfo, cornerInfo)
        local scaleKey, colorKey, posKey, outlineKey = which .. "Scale", which .. "Color", which .. "Pos", which .. "Outline"
        local size = UI.Slider(pg, 70, CD.Tracker.TEXT_SCALE_MIN, CD.Tracker.TEXT_SCALE_MAX, 0.1,
            function() local it = item(); return it and it[scaleKey] or 1 end,
            function(v) local it = item(); if it then it[scaleKey] = v; save(true) end end,
            function(v) return math.floor(v * 100 + 0.5) .. "%" end)
        UI.At(size, pg, RX + RL, y)
        UI.Tooltip(size, name .. " size", sizeInfo)
        local swatch = TextSwatch(pg, item, colorKey, name .. " color", save)
        swatch:SetPoint("LEFT", size, "RIGHT", 6, 0)
        local corner = UI.Dropdown(pg, 110, STACK_POSITIONS,
            function() local it = item(); return it and it[posKey] or "BOTTOMRIGHT" end,
            function(v) local it = item(); if it then it[posKey] = v; save(true) end end)
        local cornerLabel = UI.Row(pg, y - 26, "Corner", corner, RX, RL)
        UI.Tooltip(corner, name .. " corner", cornerInfo)
        local outline = UI.Dropdown(pg, 110, TEXT_OUTLINES,
            function() local it = item(); return it and it[outlineKey] or "OUTLINE" end,
            function(v) local it = item(); if it then it[outlineKey] = v; save(true) end end)
        outline:SetPoint("LEFT", corner, "RIGHT", 6, 0)
        UI.Tooltip(outline, name .. " outline", "The outline around the numbers.")
        for _, c in ipairs({ size, corner, outline }) do table.insert(controls, c) end
        return { size = size, swatch = swatch, corner = corner, outline = outline, labels = { cornerLabel } }
    end
    d.stackText = TextRows("stack", -190, "Stack",
        "How big the stack count is (100% is the regular size). The square beside it sets its color.",
        "Where on the icon the stack count sits, and its outline. In the same corner as the time left, set the same way, the two share one text; set differently, the stack count sits beside it.")
    d.timeText = TextRows("time", -246, "Time",
        "How big the time left is (100% is the regular size). The square beside it sets its color.",
        "Where on the icon the time left sits, and its outline.")
    -- When the seconds start showing (December 22, 2026).
    d.timeUnder = UI.Dropdown(pg, 84, {
        { value = 0, text = "Always" },
        { value = 30, text = "30s" },
        { value = 10, text = "10s" },
        { value = 5, text = "5s" },
    }, function() local it = item(); return it and it.timeUnder or 0 end,
    function(v) local it = item(); if it then it.timeUnder = v; save(true) end end)
    d.timeUnder:SetPoint("LEFT", d.timeText.swatch, "RIGHT", 8, 0)
    UI.Tooltip(d.timeUnder, "When the time shows", "Always: the seconds left show for the whole cooldown. 10s (or 30s, 5s): only the cooldown swipe until that few seconds are left, then the numbers. With Time on, the game's own cooldown numbers are hidden on this icon.")
    table.insert(controls, d.timeUnder)
    -- The stack settings' controls under their older names.
    d.stackSize, d.stackPos = d.stackText.size, d.stackText.corner
    d.posLabel = d.stackText.labels[1]
    d.lookNote = UI.At(UI.Text(pg, "When the game hides an icon's state (in combat, Mythic+, raids or PvP), it can't tell the moment it becomes active: instead of animating, the icon shows a soft flash of light while it is active.", nil, UI.MUTED, RW), pg, RX, -486)
    for _, c in ipairs({ d.bounceStyle, d.bounceWhen }) do table.insert(controls, c) end
end

-- Builds the head of the tab: the icon as it shows, with sample numbers,
-- its name, and Play and Cast. Every change shows on it at once.
local function BuildPreviewPart(d, pg)
    local box = CreateFrame("Button", nil, pg)
    box:SetSize(104, 80)
    UI.At(box, pg, LX, -14)
    box.texture = box:CreateTexture(nil, "BACKGROUND")
    box.texture:SetAllPoints()
    box.texture:SetColorTexture(0.05, 0.05, 0.06, 1)
    pcall(box.SetClipsChildren, box, true)
    box:RegisterForDrag("LeftButton")
    box:SetScript("OnReceiveDrag", function() TakeDroppedSpell(state.drawer) end)
    box:SetScript("OnClick", function() if not TakeDroppedSpell(state.drawer) then OnIconClick(state.drawer) end end)
    UI.Tooltip(box, "What it tracks", "Click to pick another, or drop a spell from your spellbook or an item from your bags here.")
    local icon = CD.Tracker.CreatePreviewIcon(box)
    icon:SetPoint("CENTER", box, "CENTER", 0, 0)
    d.previewBox, d.previewIcon = box, icon
    local X = LX + 118
    d.name = UI.At(UI.Text(pg, "", "GameFontNormal", nil, 300), pg, X, -16)
    d.name:SetWordWrap(false)
    d.detail = UI.At(UI.Text(pg, "", nil, UI.MUTED, 420), pg, X, -36)
    d.detail:SetWordWrap(false)
    d.previewState = UI.Segment(pg, {
        { value = "READY", text = "Ready" },
        { value = "COOLDOWN", text = "Not ready" },
        { value = "PROC", text = "Proc" },
    }, function() return state.previewState or "READY" end, function(v)
        state.previewState = v
        Tab:UpdateEntryPreview()
    end, 76)
    UI.At(d.previewState, pg, X, -64)
    UI.Tooltip(d.previewState, "Preview", "Shows the icon in each state, with sample numbers. Faded: hidden on your screen.")
    d.previewPlay = Btn(pg, 60, 20, "Play", function() CD.Tracker.PlayPreviewBounce(icon) end)
    d.previewPlay:SetPoint("LEFT", d.previewState, "RIGHT", 10, 0)
    UI.Tooltip(d.previewPlay, "Play", "Plays the animation once, the way it plays when the icon becomes active.")
    d.previewCast = Btn(pg, 60, 20, "Cast", function() CD.Tracker.PlayPreviewCast(icon) end)
    d.previewCast:SetPoint("LEFT", d.previewPlay, "RIGHT", 6, 0)
    UI.Tooltip(d.previewCast, "Cast", "Plays the cast animation once, as a cast of a second and a half.")
    d.remove = Btn(pg, 130, 20, "Remove", function() Tab.RemoveIcons(Tab._PickedIcons()) end)
    d.remove:SetPoint("TOPRIGHT", pg, "TOPRIGHT", -14, -14)
    UI.Tooltip(d.remove, "Remove", "Takes this icon off the row, after asking. Ctrl + click icons in the strip to pick several first.")
    box:SetScript("OnUpdate", function() CD.Tracker.TickPreview(icon, GetTime()) end)
end

-- Shows the open entry on the preview.
function Tab:UpdateEntryPreview()
    local d = w.drawer
    local item = AbilityItem(state.drawer)
    local bar = AbilityBar()
    if not (d and d.previewIcon and item and bar) then return end
    d.previewState.buttons[2]:SetText(item.kind == "BUFF" and "Not up" or "Not ready")
    -- Proc: only for a spell with a Proc glow.
    local procs = (item.kind or "SPELL") == "SPELL" and item.procGlow and true or false
    d.previewState.buttons[3]:SetEnabled(procs)
    if state.previewState == "PROC" and not procs then state.previewState = "READY" end
    d.previewState:Refresh()
    CD.Tracker.ShowPreview(d.previewIcon, item, bar.config, state.previewState or "READY")
    d.previewPlay:SetEnabled(item.bounce and true or false)
    d.previewCast:SetShown((item.kind or "SPELL") == "SPELL")
    d.previewCast:SetEnabled(item.castAnim and true or false)
end

-- Fills the open drawer from its entry.
local function RefreshDrawer(d, openItem)
    local kind = openItem.kind or "SPELL"
    for k, parts in pairs(d.kindParts) do
        for _, x in ipairs(parts) do x:SetShown(k == kind) end
    end
    UI.Refresh(d.controls)
    d.hideOnCooldown.label:SetText(kind == "BUFF" and "Hide while it is not up" or "Hide while on cooldown")
    CD.PlaceInfoIcon(d.hideInfo)
    if kind == "TRINKET" then
        local name = CD.Tracker.GetItemName(CD.Tracker.SlotItemID(openItem.slot or 13))
        d.slotNow:SetText(name and ("Now: " .. name) or "Nothing equipped there")
    end
    if kind == "BUFF" then
        FitText(d.buffName, CD.Tracker.GetEntryName(openItem), 140)
        local _, long, color = BuffWords(openItem)
        d.buffStatus:SetText(long)
        d.buffStatus:SetTextColor(unpack(color))
        -- Not in the player's layout yet: the button takes the line's place.
        local missing = openItem.cdmID ~= nil and CD.Tracker.BuffStatus(openItem) == "CDM" and not CD.Tracker.InCDMLayout(openItem.cdmID)
        d.addToCDM:SetShown(missing)
        d.buffStatus:SetShown(not missing)
    end
    -- Animation, stack and time settings follow their ticks.
    local bounceOn, stacksOn = openItem.bounce and true or false, openItem.showStacks and true or false
    for _, b in ipairs(d.bounceStyle.buttons) do b:SetEnabled(bounceOn) end
    d.bounceWhen:SetEnabled(bounceOn)
    d.whenLabel:SetAlpha(bounceOn and 1 or UI.DISABLED_ALPHA)
    for which, on in pairs({ stackText = stacksOn, timeText = openItem.showDuration and true or false }) do
        local t = d[which]
        t.size:SetEnabled(on)
        t.swatch:SetEnabled(on)
        t.swatch:SetAlpha(on and 1 or UI.DISABLED_ALPHA)
        t.swatch:Refresh()
        t.corner:SetEnabled(on)
        t.outline:SetEnabled(on)
        for _, l in ipairs(t.labels) do l:SetAlpha(on and 1 or UI.DISABLED_ALPHA) end
    end
    Tab:UpdateEntryPreview()
end

-- Returns the places of the icons picked in the strip (Ctrl + click), or
-- of the chosen one.
function Tab._PickedIcons()
    local bar, out = AbilityBar(), {}
    for i, it in ipairs(bar and bar.config.items or {}) do
        if state.picked and state.picked[it] then out[#out + 1] = i end
    end
    if #out == 0 and state.drawer then out[1] = state.drawer end
    return out
end

-- Builds the Icons tab.
function Tab._BuildListPage(pg)
    local f = CreateFrame("Frame", nil, pg)
    f:SetAllPoints()
    w.editor, w.drawer = f, f
    f.controls = {}
    local function it() return AbilityItem(state.drawer) end
    local function saved()
        SaveBar(state.abilityBarId, true)
        Tab:RefreshAbilities()
    end
    BuildPreviewPart(f, f)
    BuildLookPart(f, it, saved)
    BuildTrackedPart(f, f, it, saved, f.controls)
    BuildNumbersPart(f, f, it, saved, f.controls)
    BuildShowPart(f, f, it, saved, f.controls)
    w.noIcons = UI.At(UI.Text(pg, "", nil, UI.MUTED, RIGHT_W - 28), pg, LX, -16)
end

-- Returns the line under the chosen icon's name, its color and a longer
-- one: for a buff how it is read; for the rest when its
-- effects start and which are on.
function Tab._RowNote(item)
    local kind = item.kind or "SPELL"
    if kind == "BUFF" then
        local short, long, color, note = BuffWords(item)
        if note then return note, UI.RED, long end
        return short, color, long ~= "" and long or nil
    end
    if kind == "SPELL" and not (item.spellID and item.spellID ~= 0) then
        return "Click the icon to pick a spell", UI.GOLD
    end
    if kind == "ITEM" and not item.itemID then return "Click the icon to pick an item", UI.GOLD end
    local fx = {}
    if item.glow then fx[#fx + 1] = "glow" end
    if item.bounce then fx[#fx + 1] = "animates" end
    if item.showStacks then fx[#fx + 1] = kind == "ITEM" and "count" or "stacks" end
    if item.showDuration then fx[#fx + 1] = "time" end
    if item.hideOnCooldown then fx[#fx + 1] = "hides on cooldown" end
    if item.greyOnCooldown and kind == "SPELL" then fx[#fx + 1] = "gray on cooldown" end
    if item.castAnim and kind == "SPELL" then fx[#fx + 1] = "cast animation" end
    local text = TriggerText(kind, item.trigger or "COOLDOWN_READY")
    if #fx > 0 then text = text .. ": " .. table.concat(fx, ", ") end
    if kind == "ITEM" or kind == "TRINKET" then text = (EntryDetail(item)) .. ". " .. text end
    return text, UI.MUTED
end

-- Moves an icon on the shown tracker from one place to another (the
-- strip's drag), keeps an open editor on it, saves and redraws.
function Tab.MoveIcon(from, to)
    if not CD.Tracker.MoveItem(state.abilityBarId, from, to) then return end
    CD.Tracker.SaveBarsToCharDB()
    local d = state.drawer
    if d == from then state.drawer = to
    elseif d and from < to and d > from and d <= to then state.drawer = d - 1
    elseif d and from > to and d >= to and d < from then state.drawer = d + 1 end
    Tab:RefreshAbilities()
end

-- Removes the icons at indices from the shown tracker, after asking.
function Tab.RemoveIcons(indices)
    local bar = AbilityBar()
    if not (bar and indices and #indices > 0) then return end
    local barId = state.abilityBarId
    local q
    if #indices == 1 then
        q = ("Remove %s from %s?"):format(CD.Tracker.GetEntryName(bar.config.items[indices[1]]), bar.config.name or "this row")
    else
        q = ("Remove these %d icons from %s?"):format(#indices, bar.config.name or "this row")
    end
    Confirm(DIALOG_REMOVE_ABILITY, q, "Remove", function()
        local sorted = {}
        for _, i in ipairs(indices) do sorted[#sorted + 1] = i end
        table.sort(sorted, function(a, b) return a > b end)
        for _, i in ipairs(sorted) do
            CD.Tracker.RemoveItem(barId, i)
            if state.drawer == i then state.drawer = nil
            elseif state.drawer and state.drawer > i then state.drawer = state.drawer - 1 end
        end
        state.picked = nil
        CD.Tracker.SaveBarsToCharDB()
        Tab:Refresh()
    end)
end

-- Add, From your spellbook: the spellbook pop-up (CD.SpellGrid) for the
-- shown tracker.
function Tab.OpenSpellbook()
    local bar = AbilityBar()
    if not bar then NS.Print("Make a row of icons first: + New.") return end
    local id = state.abilityBarId
    local function items() local b = CD.Tracker.GetBar(id); return b and b.config.items or {} end
    CD.SpellGrid.Build({
        title = function() local b = CD.Tracker.GetBar(id); return b and b.config.name end,
        canAdd = function() return #items() < CD.Tracker.MAX_ITEMS end,
        has = function(spellID)
            for _, it in ipairs(items()) do
                if (it.kind or "SPELL") == "SPELL" and it.spellID == spellID then return true end
            end
            return false
        end,
        add = function(spellID)
            if #items() >= CD.Tracker.MAX_ITEMS then return end
            CD.Tracker.AddItem(id, spellID, "SPELL")
            CD.Tracker.SaveBarsToCharDB()
            Tab:Refresh()
        end,
    }):Open()
end

--------------------------------------------------------------------------
-- The strip of icons
--------------------------------------------------------------------------

local STRIP_ICON, STRIP_GAP = 40, 6

-- Returns the place in the strip under the pointer.
local function StripAtCursor()
    if type(GetCursorPosition) ~= "function" then return nil end
    local cx = GetCursorPosition()
    local scale = w.strip:GetEffectiveScale() or 1
    local left = w.strip:GetLeft()
    if not (cx and left) or scale == 0 then return nil end
    return math.floor((cx / scale - left) / (STRIP_ICON + STRIP_GAP)) + 1
end

-- Builds the strip on form.
local function BuildStrip(form)
    local strip = CreateFrame("Frame", nil, form)
    strip:SetSize(CD.Tracker.MAX_ITEMS * (STRIP_ICON + STRIP_GAP), STRIP_ICON)
    UI.At(strip, form, RIGHT_X, -28)
    w.strip = strip
    strip.icons = {}
    for i = 1, CD.Tracker.MAX_ITEMS do
        local b = CreateFrame("Button", nil, strip, "BackdropTemplate")
        b:SetSize(STRIP_ICON, STRIP_ICON)
        UI.At(b, strip, (i - 1) * (STRIP_ICON + STRIP_GAP), 0)
        b.texture = b:CreateTexture(nil, "ARTWORK")
        b.texture:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -2)
        b.texture:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
        b.texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        b:RegisterForDrag("LeftButton")
        b:SetScript("OnReceiveDrag", function() TakeDroppedSpell(i) end)
        b:SetScript("OnClick", function()
            if TakeDroppedSpell(i) then return end
            Tab._ChooseIcon(i, IsControlKeyDown and IsControlKeyDown())
        end)
        b:SetScript("OnDragStart", function(self) strip.dragFrom = i; self:SetAlpha(0.5) end)
        b:SetScript("OnDragStop", function(self)
            local from, to = strip.dragFrom, StripAtCursor()
            strip.dragFrom = nil
            self:SetAlpha(1)
            local bar = AbilityBar()
            local n = bar and #bar.config.items or 0
            if from and to and n > 0 then
                to = math.max(1, math.min(n, to))
                if to ~= from then Tab.MoveIcon(from, to) end
            end
        end)
        local hint = "Click to edit it, drag to move it. Ctrl + click picks several to remove."
        rawset(b, "nyxTip", { title = "Icon", text = hint })
        b:SetScript("OnEnter", function(self)
            if not GameTooltip then return end
            local bar = AbilityBar()
            if CD.Tracker.ShowEntryTooltip(self, bar and bar.config.items[i]) then
                GameTooltip:AddLine(" ")
            else
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetText("Icon")
            end
            GameTooltip:AddLine(hint, 0.6, 0.85, 1, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        strip.icons[i] = b
    end
    w.addMore = UI.Dropdown(form, 84, function()
        local out = { { value = "SPELLBOOK", text = "From your spellbook..." }, { value = "ITEM", text = "Item from your bags..." },
            { value = "TRINKET", text = "Trinket slot" }, { value = "BUFF", text = "Buff or debuff..." } }
        return out
    end, function() return nil end, function(v)
        if v == "SPELLBOOK" then Tab.OpenSpellbook() else AddEntry(v) end
    end, { menuWidth = 170 })
    function w.addMore:Refresh() self.text:SetText("+ Add") end
    w.addMore:Refresh()
    UI.Tooltip(w.addMore, "Add an icon", "An ability from your spellbook (several at once), an item (a potion, a healthstone), a trinket slot, or a buff or debuff. You can also give a buff an icon on Buffs.")
end

-- Chooses the icon at i. pick: adds it to (or takes it from) the picked
-- ones instead.
function Tab._ChooseIcon(i, pick)
    local item = AbilityItem(i)
    if not item then return end
    if pick then
        state.picked = state.picked or {}
        state.picked[item] = (not state.picked[item]) or nil
        -- The first Ctrl + click picks the chosen one too.
        local was = AbilityItem(state.drawer)
        if was and was ~= item and not next(state.picked, next(state.picked)) and state.picked[item] then state.picked[was] = true end
    else
        state.picked = nil
        state.drawer = i
    end
    if (state.barPage or 1) ~= Tab.PAGE_LIST then ShowBarPage(Tab.PAGE_LIST) else Tab:RefreshAbilities() end
end

-- Redraws the strip and the Icons tab.
function Tab:RefreshAbilities()
    if not w.strip then return end
    local bar = AbilityBar()
    local items = bar and bar.config.items or {}
    if state.drawer and not items[state.drawer] then state.drawer = nil end
    if not state.drawer and items[1] then state.drawer = 1 end
    local live, count = {}, 0
    for _, it in ipairs(items) do live[it] = true end
    for it in pairs(state.picked or {}) do if live[it] then count = count + 1 else state.picked[it] = nil end end
    for i, b in ipairs(w.strip.icons) do
        local it = items[i]
        b:SetShown(it ~= nil)
        if it then
            pcall(b.texture.SetTexture, b.texture, CD.Tracker.GetEntryIcon(it))
            local on = count > 0 and state.picked[it] or (count == 0 and state.drawer == i)
            UI.Flat(b, { 0.02, 0.02, 0.03, 1 }, on and UI.SELECTED_BORDER or { 0.2, 0.2, 0.23, 1 })
            b.chosen = on and true or false
        end
    end
    w.addMore:ClearAllPoints()
    w.addMore:SetPoint("LEFT", w.strip, "LEFT", #items * (STRIP_ICON + STRIP_GAP) + (#items > 0 and 4 or 0), 0)
    w.addMore:SetEnabled(bar ~= nil and #items < CD.Tracker.MAX_ITEMS)

    local item = items[state.drawer or 0]
    w.editor:SetShown(item ~= nil)
    w.noIcons:SetShown(bar ~= nil and item == nil)
    w.noIcons:SetText("Nothing in this row yet. Click + Add above, or drop a spell from your spellbook on it.")
    if not item then return end
    local f = w.editor
    FitText(f.name, CD.Tracker.GetEntryName(item), 300)
    local note, color, long = Tab._RowNote(item)
    f.detail:SetText(long or note or "")
    f.detail:SetTextColor(unpack(color or UI.MUTED))
    f.remove:SetText(count > 1 and ("Remove %d icons"):format(count) or "Remove icon")
    f:RefreshLook(item, #items)
    RefreshDrawer(f, item)
end

--------------------------------------------------------------------------
-- The page
--------------------------------------------------------------------------

-- Chooses a tracker and shows it.
local function SelectBar(id)
    SetSharedBar(id)
    LoadBarDraft()
    Tab:RefreshBars()
    Tab:RefreshAbilities()
end
Tab.SelectBar = SelectBar

-- The tabs. All buffs is the buff grid, on Buffs only.
Tab.PAGE_ALL_BUFFS = 0
Tab.PAGE_LIST, Tab.PAGE_LAYOUT, Tab.PAGE_POSITION, Tab.PAGE_FRAME, Tab.PAGE_SHOW = 1, 2, 2, 3, 4

-- Builds the page's right side: name, Shown and the strip, the tabs and
-- their panel, and the foot.
local function BuildBars(body)
    w.barEmpty = UI.At(UI.Text(body, "", nil, UI.MUTED, RIGHT_W - 28), body, RIGHT_X, -6)
    local form = CreateFrame("Frame", nil, body)
    form:SetAllPoints()
    w.barForm = form
    local controls = {}
    w.barControls = controls

    local nameBox = UI.Edit(form, 200, function() return barDraft.name end, function(t) barDraft.name = t end)
    UI.Row(form, 0, "Name", nameBox, RIGHT_X, 46)
    -- Shown turns the row on or off at once. One that is off keeps its
    -- settings and icons.
    local shown = UI.At(UI.Check(form, "Shown",
        function()
            local bar = state.barId and CD.Tracker.GetBar(state.barId)
            return bar ~= nil and bar.config.enabled ~= false
        end,
        function(v)
            local bar = state.barId and CD.Tracker.GetBar(state.barId)
            if not bar then return end
            bar.config.enabled = v and true or false
            CD.Tracker.UpdateBarVisibility(bar)
            CD.Tracker.SaveBarsToCharDB()
            Tab:RefreshBars()
        end), form, RIGHT_X + 262, -2)
    UI.Tooltip(shown, "Shown", "Untick to turn this row off. It stays hidden, even with test values, and keeps all its settings and icons; in Move Mode it shows dimmed so you can still place it. The tick in the list does the same.")
    w.barName, w.barShown = nameBox, shown
    table.insert(controls, nameBox)
    table.insert(controls, shown)
    BuildStrip(form)

    local pageChoices = { { value = Tab.PAGE_LIST, text = "Icons" }, { value = Tab.PAGE_LAYOUT, text = "Basics" },
        { value = Tab.PAGE_FRAME, text = "Frame" }, { value = Tab.PAGE_SHOW, text = "Visibility" } }
    table.insert(pageChoices, 1, { value = Tab.PAGE_ALL_BUFFS, text = "All buffs" })
    w.barPageTabs = UI.At(UI.PageTabs(form, pageChoices, function() return state.barPage or 1 end, ShowBarPage), form, RIGHT_X, TABS_Y)
    local p = UI.At(UI.Panel(form, RIGHT_W, PANEL_H), form, RIGHT_X, PANEL_Y)
    w.barPanel = p
    w.barPages = {}
    for i, build in ipairs({ Tab._BuildListPage, BuildBasicsPage, BuildFramePage, BuildShowPage }) do
        local pg = CreateFrame("Frame", nil, p)
        pg:SetAllPoints()
        build(pg, controls)
        w.barPages[i] = pg
    end
    Tab._BuildFoot(form, "tracker")

    -- Changes show at once: a draft change reaches the bar within a moment.
    local wait = 0
    form:SetScript("OnUpdate", function(_, elapsed)
        wait = wait + (elapsed or 0)
        if wait < 0.15 then return end
        wait = 0
        if WriteBarLive() then Tab:RefreshBars() end
    end)
end

-- Redraws the page (the Icons tab redraws in Tab:RefreshAbilities).
function Tab:RefreshBars()
    local open = w.barForm and (state.sub == Tab.SUB_ABILITIES or state.buffRows)
    if open then EnsureSharedBar() end
    Tab:RefreshList()
    if not open then return end
    if state.barId and barDraft.name == nil then LoadBarDraft() end
    WriteBarLive()
    local buffs = state.listView == "buffs"
    local bar = state.barId and CD.Tracker.GetBar(state.barId)
    w.barForm:SetShown(bar ~= nil)
    w.barEmpty:SetShown(bar == nil)
    w.barEmpty:SetText(buffs and "No icon rows yet. Click + Icon row at the left, or pick Icon on a buff under All buffs."
        or "Click + New at the left to make your first row of icons.")
    if not bar then return end

    local page = state.barPage or 1
    for i, pg in ipairs(w.barPages) do pg:SetShown(i == page) end
    w.barPageTabs:ShowOnly(buffs and { 1, 2, 3, 4, 5 } or { 2, 3, 4, 5 })
    w.barPageTabs:Refresh()
    local elvLook = (NS:MatchElvUI() and NS.IsElvUILoaded()) and true or false
    w.background:SetShown(elvLook)
    w.backgroundLabel:SetShown(elvLook)
    w.backgroundHint:SetShown(elvLook)
    w.backgroundHint:SetTextColor(unpack(UI.MUTED))
    w.backgroundHint:SetText("Whole bar fills the space between the icons. Each icon only gives every icon its own edge and leaves the space between them see-through. None draws no background.")
    local words = ORDER_WORDS[barDraft.orientation] or ORDER_WORDS.HORIZONTAL
    for i, b in ipairs(w.growth.buttons) do b:SetText(words[i]) end
    local growWords = GROW_WORDS[barDraft.orientation] or GROW_WORDS.HORIZONTAL
    for i, b in ipairs(w.growFrom.buttons) do
        b:SetText(growWords[i])
        b:SetEnabled(barDraft.closeGaps ~= false)
    end
    w.growFromLabel:SetAlpha(barDraft.closeGaps ~= false and 1 or UI.DISABLED_ALPHA)
    UI.Refresh(w.barControls)

    w.framePicker:Sync()
    w.bgColor:SetAlpha(barDraft.showBackdrop and 1 or UI.DISABLED_ALPHA)
    if page == Tab.PAGE_FRAME then w.fillDesigner:Sync() end
    w.barGroup:Sync()

    local layoutName = CD.Tracker.GetActiveLayoutName()
    if w.editModeNote and layoutName then
        w.editModeNote:SetText(("This row has a spot saved in Edit Mode for your layout \"%s\", so that spot is used. Dragging it, in Move Mode or Edit Mode, moves that spot; a nudge, Unsnap or Reset position here clears it."):format(layoutName))
    end
    w.placePanel:Refresh()
end

S.SameValue, S.SetSharedBar, S.TOOLTIP_CHOICES = SameValue, SetSharedBar, TOOLTIP_CHOICES
S.LoadBarDraft, S.EnsureSharedBar, S.BuildBars = LoadBarDraft, EnsureSharedBar, BuildBars
S.BAR_FIELDS, S.TextSwatch = BAR_FIELDS, TextSwatch
