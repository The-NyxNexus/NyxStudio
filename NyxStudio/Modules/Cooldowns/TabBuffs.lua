-- NyxStudio/Modules/Cooldowns/TabBuffs.lua
-- Last updated: December 24, 2026 3:26am Pacific
--
-- Buffs: NyxStudio's buff bars (CD.BuffBars) and where each buff shows.
-- At the top the chosen bar, live; under it one row of tabs (UI revamp,
-- December 24, 2026): All buffs (every buff of the class: Game, Icon or
-- Bar; BuffGrid.lua), Basics, Fill, Frame, Icon, Text and Visibility.
-- Buff icon rows open on the Abilities page (TabAbilities.lua). The
-- settings sit in a draft, written a moment after each change
-- (WriteBBLive): there is no Undo. Each bar has its own appearance and
-- spot; the setup (which bars there are) is shared by the class. Split
-- from Tab.lua December 24, 2026.

local ADDON_NAME, NS = ...
local AV = NS.AV
local UI = NS.UI
local CD = NS:Module("cooldowns")
local Tab = CD.Tab
local S = Tab.Share
local RIGHT_X, RIGHT_W, LABEL_W, state, w, Btn, SaveBar
    = S.RIGHT_X, S.RIGHT_W, S.LABEL_W, S.state, S.w, S.Btn, S.SaveBar
local SameValue, SetSharedBar, TOOLTIP_CHOICES
    = S.SameValue, S.SetSharedBar, S.TOOLTIP_CHOICES
local TABS_Y, PANEL_Y, PANEL_H = Tab.TABS_Y, Tab.PANEL_Y, Tab.PANEL_H
-- The two columns of a tab.
local LX, LW = 14, 358
local RX = LX + LW + 24
local RW = RIGHT_W - RX - 14

-- The tabs.
Tab.BB_GRID, Tab.BB_BASICS, Tab.BB_FILL, Tab.BB_FRAME, Tab.BB_ICON, Tab.BB_TEXT, Tab.BB_SHOW = 1, 2, 3, 4, 5, 6, 7
local BB_PAGES = { "All buffs", "Basics", "Fill", "Frame", "Icon", "Text", "Visibility" }

--------------------------------------------------------------------------
-- The draft
--------------------------------------------------------------------------

local bbDraft = {}
Tab.bbDraft = bbDraft

-- Returns the appearance the draft edits: the picked bar's (its own, or
-- the shared one it uses) or the shared one.
local function BBTarget()
    return CD.BuffBars.LookFor(state.bbBar)
end

-- Copies the appearance being edited into the draft (never the list of
-- bars, which is changed through CD.BuffBars).
local function LoadBBDraft()
    for k in pairs(bbDraft) do bbDraft[k] = nil end
    local cfg = CD.BuffBars.GetConfig()
    for k, v in pairs(cfg) do
        if k ~= "bars" then bbDraft[k] = CD.Tracker.DeepCopy(v) end
    end
    local e = CD.BuffBars.BarEntry(state.bbBar)
    if e and e.own then
        for k in pairs(bbDraft) do
            if not CD.BuffBars.SHARED_KEYS[k] then bbDraft[k] = nil end
        end
        for k, v in pairs(e.own) do bbDraft[k] = CD.Tracker.DeepCopy(v) end
    end
    if w.bbFillDesigner then w.bbFillDesigner:Load() end
    if w.bbBgDesigner then w.bbBgDesigner:Load() end
end
Tab._LoadBBDraft = LoadBBDraft

-- Returns two lists of what differs between the draft and an appearance:
-- shared settings, and the bar's appearance settings.
local function BBDiffers(look)
    local shared, own = false, false
    local seen = {}
    local function One(k)
        if seen[k] or k == "bars" then return end
        seen[k] = true
        if not SameValue(bbDraft[k], look[k]) then
            if CD.BuffBars.SHARED_KEYS[k] then shared = true else own = true end
        end
    end
    for k in pairs(bbDraft) do One(k) end
    for k in pairs(CD.BuffBars.GetConfig()) do One(k) end
    local e = CD.BuffBars.BarEntry(state.bbBar)
    if e and e.own then for k in pairs(e.own) do One(k) end end
    return shared, own
end

-- Writes the draft at once when it holds a change: to the shared
-- appearance, or to the picked bar's own (made from the shared one on its
-- first change), and the shared settings to the setup. Takes back any
-- value that had to be held inside its limits. Returns true when
-- something changed.
local function WriteBBLive()
    if bbDraft.barLength == nil then return false end
    local BB = CD.BuffBars
    local shared, own = BBDiffers(BBTarget())
    if not (shared or own) then return false end
    local saved = BB.GetConfig()
    if state.bbBar == nil or not BB.IsMade(state.bbBar) then
        if shared then
            local cfg = CD.Tracker.DeepCopy(saved)
            for k in pairs(BB.SHARED_KEYS) do
                if k ~= "bars" then cfg[k] = CD.Tracker.DeepCopy(bbDraft[k]) end
            end
            BB.SetConfig(cfg)
        end
    else
        if shared then
            local cfg = CD.Tracker.DeepCopy(saved)
            for k in pairs(BB.SHARED_KEYS) do
                if k ~= "bars" then cfg[k] = CD.Tracker.DeepCopy(bbDraft[k]) end
            end
            BB.SetConfig(cfg)
        end
        if own then BB.SetBarLook(state.bbBar, bbDraft) end
    end
    LoadBBDraft()
    return true
end
Tab._WriteBBLive = WriteBBLive

-- Saves the draft and draws it on the bars.
local function ApplyBBDraft()
    WriteBBLive()
    LoadBBDraft()
    Tab:RefreshBuffBars()
end
Tab._ApplyBBDraft = ApplyBBDraft

--------------------------------------------------------------------------
-- Where a buff shows: the game's own display, an icon in one of your rows,
-- or a Nyx bar
--------------------------------------------------------------------------

-- Puts buffs on the game's Tracked Bars (its Cooldown Settings), then
-- redraws once the game has made their bars. Says why when it can't.
local function AddToTrackedBars(ids)
    local n, why = CD.Tracker.AddToCDM(ids, CD.Tracker.CDM_TRACKED_BAR)
    if not n then
        NS.Print(CD.Tracker.CDMWhyText(why))
        return false
    end
    if C_Timer and C_Timer.After then
        C_Timer.After(0.5, function() CD.Tracker.ResetCDMCache(); Tab:RefreshBuffBars() end)
    end
    Tab:RefreshBuffBars()
    return n > 0
end
Tab._AddToTrackedBars = AddToTrackedBars

-- Picks which bar the pages edit (a cooldown ID). A negative ID adds a
-- Nyx bar for that buff first (starting from the default appearance) and
-- takes the buff off any tracker it was shown in.
local function PickBBBar(id)
    local left = false
    WriteBBLive()
    if type(id) == "number" and id < 0 then
        id = -id
        for _, b in ipairs(CD.BuffBars.GetBuffStatus(true)) do
            if b.cooldownID == id and b.place ~= "BAR" then
                if not AddToTrackedBars({ id }) then return end
                break
            end
        end
        CD.BuffBars.MakeBar(id)
        -- A buff shows in one place: a new Nyx bar takes it off any tracker.
        left = Tab._BBLeaveTrackers(id)
    end
    if id == 0 then id = nil end
    state.bbBar = id
    LoadBBDraft()
    if left then Tab:Refresh() else Tab:RefreshBuffBars() end
end
Tab._PickBBBar = PickBBBar

-- Shows a buff as a game buff icon (Tracked Buffs) in place of a bar: its
-- Nyx bar, if any, is removed.
function Tab._BBToIcon(id)
    local BB = CD.BuffBars
    WriteBBLive()
    local n, why = CD.Tracker.AddToCDM({ id }, CD.Tracker.CDM_TRACKED_BUFF)
    if not n then NS.Print(CD.Tracker.CDMWhyText(why)); return end
    if BB.IsMade(id) then BB.RemoveBar(id) end
    if state.bbBar == id then state.bbBar = nil end
    LoadBBDraft()
    Tab:RefreshBuffBars()
end

-- An icon is an entry of kind BUFF following the Cooldown Manager (cdmID)
-- in a tracker, and takes the tracker's icon size and edge. A buff shows
-- in one place. In a tracker it shows only while it is up
-- (hideOnCooldown).

-- Returns the tracker a buff shows in (name, id), or nil.
function Tab._BBTrackerOf(cid)
    for _, bid in ipairs(CD.Tracker.GetBarIds()) do
        local bar = CD.Tracker.GetBar(bid)
        for _, it in ipairs(bar and bar.config.items or {}) do
            if it.kind == "BUFF" and it.cdmID == cid then return bar.config.name or "Tracker", bid end
        end
    end
    return nil
end

-- The choices of a buff's Icon button: "Edit icon..." when it is in a row,
-- each row (buff icon rows first), and a new one.
function Tab._BBShowInChoices(b)
    local out = {}
    if b and b.cooldownID and Tab._BBTrackerOf(b.cooldownID) then
        out[1] = { value = "EDIT", text = "Edit icon..." }
    end
    for pass = 1, 2 do
        for _, bid in ipairs(CD.Tracker.GetBarIds()) do
            local cfg = CD.Tracker.GetBar(bid).config
            if CD.Tracker.IsBuffRow(cfg) == (pass == 1) then
                out[#out + 1] = { value = bid, text = ("%s%s (%d)"):format(pass == 2 and "Abilities: " or "", cfg.name or "Tracker", #cfg.items) }
            end
        end
    end
    if #CD.Tracker.GetBarIds() < CD.Tracker.MAX_BARS then out[#out + 1] = { value = "NEW", text = "+ New icon row" } end
    return out
end

-- Takes a buff off every tracker it is on. Returns true when it was on one.
function Tab._BBLeaveTrackers(cid)
    local was = false
    for _, bid in ipairs(CD.Tracker.GetBarIds()) do
        local bar = CD.Tracker.GetBar(bid)
        local items = bar and bar.config.items or {}
        for i = #items, 1, -1 do
            if items[i].kind == "BUFF" and items[i].cdmID == cid then
                CD.Tracker.RemoveItem(bid, i)
                was = true
            end
        end
    end
    if was then CD.Tracker.SaveBarsToCharDB() end
    return was
end

-- Opens the icon of the buff with cooldown ID cid for editing: its row's
-- Icons tab, on Buffs for a row of buffs, on Abilities for a mixed one.
-- Returns true when the buff is in a row.
function Tab._BBEditIcon(cid)
    local _, bid = Tab._BBTrackerOf(cid)
    local bar = bid and CD.Tracker.GetBar(bid)
    if not bar then return false end
    for i, it in ipairs(bar.config.items) do
        if it.kind == "BUFF" and it.cdmID == cid then
            local buffs = CD.Tracker.IsBuffRow(bar.config)
            if buffs then state.buffRowsWanted = true end
            SetSharedBar(bid)
            state.barPage = Tab.PAGE_LIST
            w.subTabs:Select(buffs and Tab.SUB_BUFFS or Tab.SUB_ABILITIES)
            Tab.SelectBar(bid)
            state.drawer, state.picked = i, nil
            Tab:RefreshAbilities()
            return true
        end
    end
    return false
end

-- Returns a tracker name no other tracker has, from base.
function Tab._UniqueTrackerName(base)
    local used = {}
    for _, bid in ipairs(CD.Tracker.GetBarIds()) do used[CD.Tracker.GetBar(bid).config.name or ""] = true end
    if not used[base] then return base end
    local n = 2
    while used[base .. " " .. n] do n = n + 1 end
    return base .. " " .. n
end

-- Shows buff b (a grid tile's buff) as an icon in where: "GAME", a
-- tracker id, or "NEW" (a new row named "Buff icons").
function Tab._BBShowIn(b, where)
    local BB = CD.BuffBars
    local T = CD.Tracker
    local cid = b and b.cooldownID
    if not cid then return end
    if where == "EDIT" then Tab._BBEditIcon(cid); return end
    local bid = where
    if where == "NEW" then
        bid = T.NewBar()
        if not bid then NS.Print(("You can have up to %d trackers."):format(T.MAX_BARS)); return end
        T.GetBar(bid).config.name = Tab._UniqueTrackerName("Buff icons")
        T.GetBar(bid).config.buffRow = true
    end
    local bar = type(bid) == "number" and T.GetBar(bid) or nil
    if bar and Tab._BBTrackerOf(cid) ~= (bar.config.name) and #bar.config.items >= T.MAX_ITEMS then
        NS.Print(("%s is full (%d icons). Remove one, or pick another row."):format(bar.config.name or "That tracker", T.MAX_ITEMS))
        return
    end
    -- In the game's buff icons first (the tracker follows the game's
    -- Cooldown Manager, so the buff has to be there), its Nyx bar removed.
    if b.place ~= "ICON" or BB.IsMade(cid) then Tab._BBToIcon(cid) end
    Tab._BBLeaveTrackers(cid)
    if bar then
        local index = T.AddItem(bid, b.spellID, "BUFF")
        local it = index and bar.config.items[index]
        if it then
            it.cdmID, it.auraUnit, it.auraName = cid, "player", nil
            it.hideOnCooldown = true
        end
        SaveBar(bid, true)
    end
    T.SaveBarsToCharDB()
    Tab:Refresh()
end

-- Removes the Nyx bars of the given buffs (Game on the grid,
-- Delete in the list); the game shows its own bars for them again.
function Tab._BBRemoveBars(ids)
    local BB = CD.BuffBars
    WriteBBLive()
    for _, id in ipairs(ids) do
        if BB.IsMade(id) then BB.RemoveBar(id) end
        if state.bbBar == id then state.bbBar = nil end
    end
    LoadBBDraft()
    Tab:RefreshBuffBars()
end

-- Game: the buff goes back to the game's own display. Its Nyx bar, or its
-- icon in a row, is removed.
function Tab._BBToGame(b)
    local cid = b and b.cooldownID
    if not cid then return end
    if CD.BuffBars.IsMade(cid) then Tab._BBRemoveBars({ cid }) end
    if Tab._BBLeaveTrackers(cid) then
        CD.Tracker.SaveBarsToCharDB()
    end
    Tab:Refresh()
end

-- The Nyx bars made, then (value: minus its ID) each buff that has none.
local function BBBarChoices()
    local BB = CD.BuffBars
    local out, seen = {}, {}
    for _, m in ipairs(Tab._MadeBars()) do out[#out + 1] = { value = m.id, text = m.name, icon = m.icon } end
    for _, b in ipairs(BB.GetBuffStatus()) do
        if not seen[b.cooldownID] and not BB.IsMade(b.cooldownID) then
            seen[b.cooldownID] = true
            out[#out + 1] = { value = -b.cooldownID, text = b.name, icon = b.icon }
        end
    end
    return out
end
Tab._BBBarChoices = BBBarChoices

-- Returns a getter and setter for a draft color.
local function BBColor(field, alpha)
    return function()
        local c = bbDraft[field] or { 1, 1, 1, 1 }
        return c[1] or 1, c[2] or 1, c[3] or 1, c[4] or 1, c.class
    end, function(r, g, b, a, cls)
        bbDraft[field] = NS.ClassColorTable(r, g, b, a, cls)
        Tab:RefreshBuffBars()
    end, alpha
end

-- Creates a draft checkbox that redraws the sub-tab when it changes.
local function BBCheck(parent, label, field)
    return UI.Check(parent, label, function() return bbDraft[field] and true or false end,
        function(v) bbDraft[field] = v and true or false; Tab:RefreshBuffBars() end)
end

--------------------------------------------------------------------------
-- Tab: All buffs
--------------------------------------------------------------------------

local function BuildBBGrid(pg)
    UI.At(UI.Text(pg, "Where should each buff show?", "GameFontNormal", UI.GOLD), pg, LX, -12)
    w.bbStatus = UI.At(UI.Text(pg, "", nil, UI.MUTED, RIGHT_W - 28), pg, LX, -34)
    w.bbGrid = CD.BuffGrid.Build(pg, LX, -66, RIGHT_W - 28, PANEL_H - 66 - 8, {
        selected = function() return state.bbBar end,
        toGame = function(b) Tab._BBToGame(b) end,
        toBar = function(id) PickBBBar(CD.BuffBars.IsMade(id) and id or -id) end,
        openBar = function(id) Tab._OpenEntry({ kind = "B", id = id }) end,
        openIcon = function(id) Tab._BBEditIcon(id) end,
        showIn = function(b, v) Tab._BBShowIn(b, v) end,
        showInChoices = function(b) return Tab._BBShowInChoices(b) end,
        trackerOf = function(cid) return (Tab._BBTrackerOf(cid)) end,
    })
end

--------------------------------------------------------------------------
-- Buff bars with a Nyx animated fill (requested December 14, 2026, as on
-- Resource Bars and the Cast Bar): the bars keep the fills' 16:1 shape
-- unless the player chose to size freely (saved as animShapeFree), with
-- sizes to pick from, and a fill brings its companion background.
--------------------------------------------------------------------------

-- Returns true when the buff bars' fill or background is an animated fill.
function Tab.BBUsesAnimatedFill()
    return AV.UsesAnimatedArt(bbDraft, { "fillArt", "bgArt" })
end

-- Returns true while the length and thickness move together.
function Tab.BBShapeLocked()
    return Tab.BBUsesAnimatedFill() and not bbDraft.animShapeFree
end

-- The draft's length and thickness as the shared shape helpers read them.
local function BBShape()
    return { width = bbDraft.barLength or 200, height = bbDraft.barThickness or 22 }
end

-- Writes a shape back, kept within the buff bars' limits (a 16:1 bar runs
-- from 128 x 8 up to 592 x 37).
local function BBSetShape(p, fit)
    local BB, r = CD.BuffBars, AV.ANIM_RATIO
    local long, short = p.width, p.height
    if fit then
        short = math.max(BB.THICK_MIN, math.min(math.floor(BB.LENGTH_MAX / r), short))
        long = short * r
    end
    bbDraft.barLength = math.max(BB.LENGTH_MIN, math.min(BB.LENGTH_MAX, long))
    bbDraft.barThickness = math.max(BB.THICK_MIN, math.min(BB.THICK_MAX, short))
end

-- Gives the bars the 16:1 shape, keeping their length.
function Tab.BBFitAnimShape()
    local p = BBShape()
    AV.FitAnimShape(p)
    BBSetShape(p, true)
end

-- Returns true when the bars are 16 times as long as thick.
function Tab.BBHasAnimShape()
    return AV.HasAnimShape(BBShape())
end

-- After the fill or background picture changed: an animated fill brings
-- its companion background, and a first one gives the bars the shape.
function Tab.BBAfterArt(was, field)
    if field == "fillArt" then
        local new = AV.CompanionBack(bbDraft.fillArt, bbDraft.bgArt)
        if new then
            bbDraft.bgArt = new
            if w.bbBgDesigner then w.bbBgDesigner:Load() end
        end
    end
    if not was and Tab.BBShapeLocked() and not Tab.BBHasAnimShape() then Tab.BBFitAnimShape() end
end

--------------------------------------------------------------------------
-- Tab: Basics
-- Left: the bar's size and starting over. Right: its place and group.
-- Below: what counts for every buff bar.
--------------------------------------------------------------------------

local function BuildBBBasics(pg, controls)
    UI.Section(pg, "Size", LX, -12, LW)
    local BB = CD.BuffBars
    local function Px(v) return string.format("%d px", math.floor(v + 0.5)) end
    local length = UI.Slider(pg, 150, BB.LENGTH_MIN, BB.LENGTH_MAX, 1,
        function() return bbDraft.barLength or 200 end, function(v)
            bbDraft.barLength = v
            if Tab.BBShapeLocked() then BBSetShape({ width = v, height = math.floor(v / AV.ANIM_RATIO + 0.5) }, true) end
            Tab:RefreshBuffBars()
        end, Px)
    UI.Row(pg, -38, "Bar length", length, LX, LABEL_W)
    UI.Tooltip(length, "Bar length", "The bar's length, without the icon. The game's own bar for the buff is given the same length, so the fill keeps exact time.")
    local thick = UI.Slider(pg, 150, BB.THICK_MIN, BB.THICK_MAX, 1,
        function() return bbDraft.barThickness or 22 end, function(v)
            bbDraft.barThickness = v
            if Tab.BBShapeLocked() then BBSetShape({ width = v * AV.ANIM_RATIO, height = v }, true) end
            Tab:RefreshBuffBars()
        end, Px)
    UI.Row(pg, -66, "Bar thickness", thick, LX, LABEL_W)
    UI.Tooltip(thick, "Bar thickness", "The bar's height, and the icon's size.")
    -- Sizes for a Nyx animated fill, and whether the bars keep its shape.
    local animSize = UI.Dropdown(pg, 160, AV.AnimSizeChoices(), function() return AV.AnimSizeOf(BBShape()) end, function(v)
        local p = BBShape()
        if AV.SetAnimSize(p, v) then
            bbDraft.animShapeFree = nil
            BBSetShape(p, true)
            Tab:RefreshBuffBars()
        end
    end, { placeholder = "Your own size" })
    w.bbAnimSizeLabel = UI.Row(pg, -94, "Fill sizes", animSize, LX, LABEL_W)
    UI.Tooltip(animSize, "Fill sizes", "Sizes in the shape Nyx animated fills are painted for: 16 times as long as they are thick.")
    local keepShape = UI.Check(pg, "Keep the fill's shape", function() return Tab.BBShapeLocked() end, function(on)
        if not Tab.BBUsesAnimatedFill() then return end
        if on then
            bbDraft.animShapeFree = nil
            if not Tab.BBHasAnimShape() then Tab.BBFitAnimShape() end
            Tab:RefreshBuffBars()
            return
        end
        AV.UI.Confirm("NYXSTUDIO_ANIM_SHAPE", AV.ANIM_SHAPE_QUESTION, "Size freely", function()
            bbDraft.animShapeFree = true
            Tab:RefreshBuffBars()
        end)
        Tab:RefreshBuffBars()
    end)
    UI.At(keepShape, pg, LX + LABEL_W, -122)
    UI.Tooltip(keepShape, "Keep the fill's shape", "With a Nyx animated fill, the length and thickness move together so the painting isn't stretched or squashed. Untick to size the bars freely.")
    w.bbAnimSize, w.bbKeepShape = animSize, keepShape
    UI.Section(pg, "Position", RX, -12, RW)
    local function Spot(i)
        return function()
            local x, y = BB.BarSpot(state.bbBar)
            return (i == 1 and x or y) or 0
        end, function(v)
            local x, y = BB.BarSpot(state.bbBar)
            if not x or not state.bbBar then return end
            if i == 1 then x = v else y = v end
            BB.SetBarSpot(state.bbBar, x, y)
        end
    end
    local gx, sx = Spot(1)
    local spotX = UI.Slider(pg, 150, -1000, 1000, 1, gx, sx, Px)
    w.bbSpotXLabel = UI.Row(pg, -38, "Left/right", spotX, RX, LABEL_W)
    UI.Tooltip(spotX, "Left/right", "How far the bar's middle is from the middle of the screen: right is more, left is less.")
    local gy, sy = Spot(2)
    local spotY = UI.Slider(pg, 150, -1000, 1000, 1, gy, sy, Px)
    w.bbSpotYLabel = UI.Row(pg, -66, "Up/down", spotY, RX, LABEL_W)
    UI.Tooltip(spotY, "Up/down", "How far the bar's middle is from the middle of the screen: up is more, down is less.")
    w.bbLayoutNote = UI.At(UI.Text(pg, "Tip: click Move Mode (bottom left) and drag the bar. It can snap to other pieces.", nil, UI.MUTED, RW - LABEL_W), pg, RX + LABEL_W, -96)
    w.bbLength, w.bbThick, w.bbSpotX, w.bbSpotY = length, thick, spotX, spotY
    -- Wider value boxes, so "600 px" shows whole.
    for _, s in ipairs({ length, thick, spotX, spotY }) do s.box:SetWidth(62) end
    for _, c in ipairs({ length, thick, animSize, keepShape, spotX, spotY }) do table.insert(controls, c) end
    w.bbGroup = Tab._BuildGroupPart(pg, RX, -150, RW, function() return "B", state.bbBar end)

    UI.Section(pg, "Appearance", LX, -160, LW)
    -- Starts the bar's appearance over: Nyx's default, or made to look like
    -- the game's own bars.
    local function ResetBBLook(style)
        local id = state.bbBar
        if not id then return end
        local what = style == "BLIZZARD" and "the Blizzard style" or "Nyx's default"
        AV.UI.Confirm("NYXSTUDIO_BB_RESET", "Start this bar's appearance over as " .. what .. "? Its spot stays.", "Start over", function()
            CD.BuffBars.ResetBarLook(id, style)
            LoadBBDraft()
            Tab:RefreshBuffBars()
        end)
    end
    Tab._ResetBBLook = ResetBBLook
    w.bbBarReset = UI.Dropdown(pg, 170, {
        { value = "NYX", text = "Nyx default" },
        { value = "BLIZZARD", text = "Blizzard style" },
    }, function() return nil end, ResetBBLook, { placeholder = "Choose..." })
    UI.Row(pg, -186, "Start over as", w.bbBarReset, LX, LABEL_W)
    UI.Tooltip(w.bbBarReset, "Start over as", "Starts this bar's appearance over, after asking. Nyx default: Nyx's own appearance in your class color. Blizzard style: like the game's own buff bars, but it can sit anywhere. Its spot, snap and group stay.")
    -- Gives every bar the chosen bar's appearance.
    w.bbApplyAll = UI.Button(pg, 250, 22, "Give all buff bars this appearance", true)
    UI.At(w.bbApplyAll, pg, LX, -218)
    w.bbApplyAll:SetScript("OnClick", function()
        local id = state.bbBar
        if not id then return end
        AV.UI.Confirm("NYXSTUDIO_BB_APPLY_ALL", "Give every Nyx buff bar in this setup this bar's appearance, your other specs' bars too? "
            .. "Their size, colors, icon, text and frame change. Where each bar sits stays.", "Apply to all", function()
            WriteBBLive()
            local n = CD.BuffBars.ApplyLookToAll(id)
            NS.Print(n == 0 and "there are no other Nyx buff bars in this setup yet."
                or ("gave %d other buff bar%s this appearance."):format(n, n == 1 and "" or "s"))
            LoadBBDraft()
            Tab:RefreshBuffBars()
        end)
    end)
    UI.Tooltip(w.bbApplyAll, "Give all buff bars this appearance", "Copies this bar's whole appearance (size, colors, icon and ring, text, frame and fill) to every other Nyx buff bar in this setup, after asking. Each bar keeps its spot, snap and group.")

    UI.Section(pg, "Every buff bar", LX, -270, RIGHT_W - 28)
    local on = UI.At(BBCheck(pg, "Use NyxStudio's buff bars", "enabled"), pg, LX, -298)
    UI.Tooltip(on, "Buff bars", "Untick it to see the game's own bars again. Your Nyx bars are kept.")
    local tips = UI.Segment(pg, TOOLTIP_CHOICES, function() return bbDraft.tooltips or "OUT_OF_COMBAT" end,
        function(v) bbDraft.tooltips = v; Tab:RefreshBuffBars() end, 100)
    UI.Row(pg, -326, "Tooltips", tips, LX, LABEL_W)
    UI.Tooltip(tips, "Tooltips", "Mouse over a bar to see the buff's tooltip: never, only out of combat, or always. Clicks still go through the bars to what is behind them.")
    for _, c in ipairs({ on, tips }) do table.insert(controls, c) end
    w.bbEnabled = on
    w.bbOpen = Btn(pg, 250, 22, "Open the game's Cooldown Settings", function()
        if not CD.BuffBars.OpenGameSettings() then
            NS.Print("Open it from Esc > Options > Gameplay Enhancements > Advanced Cooldown Settings (not in combat).")
        end
    end)
    UI.At(w.bbOpen, pg, LX, -360)
end

-- Returns where a bar's middle is now, from the middle of the screen
-- (x, y), for giving it its own spot where it already is. A bar not
-- drawn yet starts in the middle.
function Tab.BBCurrentSpot(id)
    for _, o in pairs(CD.BuffBars.overlays) do
        if o.cooldownID == id and o:GetCenter() then return CD.BuffBars.CenterOffset(o) end
    end
    return 0, 0
end

--------------------------------------------------------------------------
-- Tab: Fill
-- Left: the fill's picture and colors. Right: what is behind it.
--------------------------------------------------------------------------

-- Returns a function that puts a bar's appearance back as it is now (the
-- gallery window's Cancel).
local function HoldDraft()
    local id, was = state.bbBar, CD.Tracker.DeepCopy(bbDraft)
    return function()
        if state.bbBar ~= id then return end
        for k in pairs(bbDraft) do if was[k] == nil then bbDraft[k] = nil end end
        for k, v in pairs(was) do bbDraft[k] = v end
        WriteBBLive()
        LoadBBDraft()
        Tab:RefreshBuffBars()
    end
end

-- Builds an art row for field on pg.
local function BuildArtRow(pg, field, opts)
    local md
    opts.get = function() return bbDraft[field] end
    opts.set = function(a)
        local was = Tab.BBUsesAnimatedFill()
        bbDraft[field] = a
        Tab.BBAfterArt(was, field)
    end
    opts.changed = function() WriteBBLive(); Tab:RefreshBuffBars() end
    opts.hold = HoldDraft
    opts.forWhat = function() return Tab._BBName() end
    opts.defaults = function() return AV.CreateDefaultArtLayerConfig() end
    -- The bar as a picture for it is made: lying down.
    opts.target = function() return { name = "Buff bar", width = bbDraft.barLength or 200, height = bbDraft.barThickness or 20, bar = true } end
    opts.look, opts.nyx, opts.defaultBlend, opts.forgetOnRemove = true, true, "BLEND", true
    md = AV.UI.ArtRow(pg, opts)
    return md
end

-- "Hold it still" for a Nyx animated picture (December 15, 2026: on 12.2 a
-- buff bar's pictures can't be changed in combat, so an animation stops
-- there).
local function StillCheck(pg, field, x, y)
    local still = UI.Check(pg, "Hold the animation still", function()
        return bbDraft[field] and bbDraft[field].still and true or false
    end, function(v)
        if not bbDraft[field] then return end
        bbDraft[field].still = v and true or nil
        Tab:RefreshBuffBars()
    end)
    UI.At(still, pg, x, y)
    UI.Tooltip(still, "Hold the animation still", "For a Nyx animated picture: shows it as a still picture. On the 12.2 game version buff bars can't be changed by addons in combat, so an animated picture stops moving in combat anyway; this keeps it still all the time.")
    return still
end

-- Builds the Color schemes tab of the gallery window.
local function BuildSchemes(c)
    UI.At(UI.Text(c, "Sets the fill's two colors. The cast bar and resource bars have the same schemes.", nil, UI.MUTED, 600), c, 0, -8)
    w.bbChips = UI.PresetGrid(c, 0, -36, 6, function(preset)
        bbDraft.classColor = false
        bbDraft.fillColor = { preset.fill.r, preset.fill.g, preset.fill.b, (bbDraft.fillColor and bbDraft.fillColor[4]) or 1 }
        bbDraft.fillTo = { preset.fillTo.r, preset.fillTo.g, preset.fillTo.b, (bbDraft.fillTo and bbDraft.fillTo[4]) or 1 }
        bbDraft.blend = true
        Tab:RefreshBuffBars()
    end)
end

local function BuildBBFill(pg, controls)
    UI.Section(pg, "Fill", LX, -12, LW)
    UI.At(UI.Text(pg, "Picture", nil, UI.LABEL), pg, LX, -44)
    w.bbFillDesigner = BuildArtRow(pg, "fillArt", { rowX = LX + LABEL_W, rowY = -36, rowW = LW - LABEL_W, title = "Fill",
        schemes = function(v) BuildSchemes(v) end, note = "Drawn in the filled part of the bar, over its color." })
    w.bbMode = UI.Segment(pg, {
        { value = "STATIC", text = "Static" },
        { value = "REVEAL", text = "Reveal" },
    }, function() return bbDraft.fillArtMode end, function(v) bbDraft.fillArtMode = v; Tab:RefreshBuffBars() end, 80)
    UI.Row(pg, -74, "It shows", w.bbMode, LX, LABEL_W)
    UI.Tooltip(w.bbMode, "It shows", "Reveal: the picture stays put and is uncovered as the bar fills. Static: the whole picture squeezes into the filled part.")
    local _, fillSet = BBColor("fillColor")
    local fill = UI.Swatch(pg, function()
        local c = CD.BuffBars.FillColor(bbDraft)
        return c[1] or 1, c[2] or 1, c[3] or 1, c[4] or 1
    end, function(r, g, b, a)
        bbDraft.classColor = false
        fillSet(r, g, b, a)
    end, nil, { noClass = true })
    UI.Row(pg, -104, "Color", fill, LX, LABEL_W)
    local classColor = BBCheck(pg, "Class color", "classColor")
    classColor:SetPoint("LEFT", fill, "RIGHT", 12, 0)
    UI.Tooltip(classColor, "Class color", "The fill takes each character's class color. Pick a fill color or a color scheme to use your own color instead.")
    local blend = UI.At(BBCheck(pg, "Blend into a second color", "blend"), pg, LX + LABEL_W, -132)
    local fillTo = UI.Swatch(pg, BBColor("fillTo"))
    w.bbFillToLabel = UI.Row(pg, -156, "Second color", fillTo, LX, LABEL_W)
    local dir = UI.Segment(pg, {
        { value = "HORIZONTAL", text = "Horizontal" },
        { value = "VERTICAL", text = "Vertical" },
    }, function() return bbDraft.gradientDir end, function(v) bbDraft.gradientDir = v; Tab:RefreshBuffBars() end, 100)
    w.bbDirLabel = UI.Row(pg, -184, "Direction", dir, LX, LABEL_W)
    local opacity = UI.Slider(pg, 150, 10, 100, 5,
        function() return math.floor((bbDraft.fillOpacity or 1) * 100 + 0.5) end,
        function(v) bbDraft.fillOpacity = v / 100 end)
    UI.Row(pg, -212, "Opacity", opacity, LX, LABEL_W)
    local scheme = UI.Button(pg, 90, 20, "Choose...")
    UI.Row(pg, -240, "Scheme", scheme, LX, LABEL_W)
    scheme:SetScript("OnClick", function() w.bbFillDesigner:Open("SCHEMES") end)
    UI.Tooltip(scheme, "Color schemes", "Ready-made pairs of colors, the same ones as the cast bar and resource bars, and your own.")
    w.bbSchemeState = UI.Text(pg, "", nil, UI.MUTED)
    w.bbSchemeState:SetPoint("LEFT", scheme, "RIGHT", 10, 0)
    w.bbFillStill = StillCheck(pg, "fillArt", LX + LABEL_W, -268)

    UI.Section(pg, "Behind the fill", RX, -12, RW)
    local get, set = BBColor("bgColor")
    local bg = UI.Swatch(pg, get, set, true, { tight = true })
    UI.Row(pg, -38, "Color", bg, RX, 84)
    UI.Tooltip(bg.swatch, "Color", "The plain color behind the bar, with its opacity. A picture is drawn over it.")
    w.bbBgSwatch = bg
    UI.At(UI.Text(pg, "Picture", nil, UI.LABEL), pg, RX, -74)
    w.bbBgDesigner = BuildArtRow(pg, "bgArt", { rowX = RX + 84, rowY = -66, rowW = RW - 84, title = "Behind the fill", nyxBacks = true,
        note = "Drawn behind the fill, over the plain color: it shows where the bar is empty." })
    w.bbBgStill = StillCheck(pg, "bgArt", RX + 84, -104)
    w.bbFillTo, w.bbDir = fillTo, dir
    for _, c in ipairs({ fill, classColor, blend, fillTo, dir, opacity, w.bbMode, w.bbFillStill, w.bbBgStill, bg }) do table.insert(controls, c) end
end

--------------------------------------------------------------------------
-- Tabs: Frame, Icon, Text and Visibility
--------------------------------------------------------------------------

local function BuildBBFrame(pg)
    UI.Section(pg, "Frame", LX, -12, RIGHT_W - 28)
    w.bbPicker = AV.UI.BorderPicker(pg, {
        x = LX, y = -38, w = RIGHT_W - 28, h = 170,
        get = function() return bbDraft.edgeStyle end,
        set = function(key) bbDraft.edgeStyle = key end,
        getColor = function()
            local c = bbDraft.edgeColor or { 1, 1, 1, 1 }
            return c[1] or 1, c[2] or 1, c[3] or 1, c[4] or 1, c.class
        end,
        setColor = function(r, g, b, a, cls) bbDraft.edgeColor = NS.ClassColorTable(r, g, b, a, cls) end,
        getMatch = function() return bbDraft.edgeMatch ~= false end,
        setMatch = function(v) bbDraft.edgeMatch = v end,
        getSize = function() return bbDraft.edgeSize end,
        setSize = function(n) bbDraft.edgeSize = n end,
        matchColor = function() return CD.BuffBars.MatchRGB(bbDraft) end,
        matchLabel = "Match the bar", matchWhat = "the bar", matchTip = AV.MATCH_BAR_TIP,
        noneNote = "No border round the bars.",
        -- Redraws the tab, the preview included; the live bars follow the
        -- draft on their own.
        changed = function() Tab:RefreshBuffBars() end,
    })
end

-- Builds the Icon & Ring page: the shared Icon & Ring panels, the same as
-- the tracker bars' icons, with Hide the icon.
local function BuildBBIcons(pg, controls)
    local function getCfg() return bbDraft end
    local function changed() Tab:RefreshBuffBars() end
    local lw, rx = 340, 14 + 340 + 24
    local left = AV.BuildIconRing(pg, 14, -14, {
        getCfg = getCfg, changed = changed, width = lw, labelW = LABEL_W,
        keys = { shape = "iconShape", place = "iconPosition", ring = "showRing", ringArt = "ringArt", ringColor = "ringColor", ringMatch = "ringMatch",
            border = "showBorder", borderSize = "borderSize", borderColor = "borderColor", borderMatch = "borderMatch" },
        defaults = { shape = "SQUARE", place = "START", ringArt = "DEFAULT", ringMatch = false, borderSize = 2, borderMatch = false },
        borderMax = CD.BuffBars.BORDER_MAX,
        shapes = { { value = "SQUARE", text = "Square" }, { value = "ROUND", text = "Round" } }, shapeW = 100,
        places = { { value = "START", text = "Left end" }, { value = "END", text = "Right end" }, { value = "MIDDLE", text = "Middle" } }, placeW = 70,
        after = {
            shape = function(st)
                st.hide = UI.Check(st, "Hide the icon", function() return bbDraft.hideIcon and true or false end,
                    function(v) bbDraft.hideIcon = v and true or false; st.opts.changed("hideIcon") end)
                st:Line(st.hide)
            end,
        },
    })
    local right = AV.BuildIconRing(pg, rx, -14, {
        getCfg = getCfg, changed = changed, width = RIGHT_W - rx - 14, labelW = LABEL_W,
        keys = { glow = "ringGlow", glowColor = "ringGlowColor", glowMatch = "ringGlowMatch" },
        defaults = { glow = "NONE", glowMatch = false },
        after = {
            glow = function(st)
                st:Note("The icon is NyxStudio's own copy of the buff's picture; a round one sits on the bar's background color.", { lines = 4 })
            end,
        },
    })
    w.bbIconPanel, w.bbGlowPanel = left, right
    w.bbIconShape, w.bbEdge, w.bbGlow = left.shape, left.edge, right.glow
    w.bbIconPlace = left.place
    UI.Tooltip(left.place, "Place", "Where the icon sits: at the bar's left end, its right end, or over its middle.")
    table.insert(controls, left)
    table.insert(controls, right)
end

-- Builds the Text & Spark page: the shared Text & Spark panel.
local function BuildBBText(pg, controls)
    w.bbTextPanel = AV.BuildTextSpark(pg, 14, -14, {
        getCfg = function() return bbDraft end, changed = function() Tab:RefreshBuffBars() end,
        width = 420, labelW = LABEL_W,
        texts = {
            { key = "showName", label = "Show the buff's name", default = true },
            { key = "showTime", label = "Show the time left", default = true },
        },
        keys = { textColor = "textColor", spark = "spark", sparkSize = "sparkSize", sparkColor = "sparkColor" },
        after = {
            text = function(st)
                st.nameAlign = UI.Segment(st, {
                    { value = "LEFT", text = "Left" },
                    { value = "CENTER", text = "Center" },
                    { value = "RIGHT", text = "Right" },
                }, function() return bbDraft.nameAlign or "CENTER" end, function(v) bbDraft.nameAlign = v; Tab:RefreshBuffBars() end, 70)
                st:Row("Name position", st.nameAlign)
                UI.Tooltip(st.nameAlign, "Name position", "Where the name sits across the bar: left, centered, or right (up to the time).")
            end,
        },
        defaults = { spark = true, sparkSize = "NORMAL" },
        sparkSizes = { { value = "NORMAL", text = "Normal" }, { value = "THICK", text = "Thick" } },
        notes = { spark = "The spark rides the moving edge of each bar's fill." },
    })
    UI.Tooltip(w.bbTextPanel.sparkSize, "Spark size", "Normal is the cast bar's spark; Thick is twice as thick.")
    table.insert(controls, w.bbTextPanel)
end

-- Builds the Visibility page: the shared Visibility panel. The look is
-- kept for the class's setup, so it has no spec rows.
local function BuildBBShow(pg, controls)
    w.bbShowWhen = AV.BuildShowWhen(pg, 14, -14, { getCfg = function() return bbDraft end,
        changed = function() Tab:RefreshBuffBars() end, width = RIGHT_W - 28, specs = false, noun = "buff bars", plural = true,
        combatNote = "Use Edit Mode to adjust this (the game's Tracked Bars: Visibility)." })
    UI.At(UI.Text(pg, "Nyx bars follow the game's Tracked Bars, so whether they show in or out of combat is set in Edit Mode. Keep the Tracked Bars set to show there: hidden in Edit Mode, the game stops updating them and Nyx bars can't count down. The rules here only hide Nyx bars more (mounted, or outside a group, instance or player housing). Move Mode and test values do not change this.", nil, UI.MUTED, RIGHT_W - 28), pg, 14, -172)
    w.bbHideGame = BBCheck(pg, "Hide the game's bars for buffs without a Nyx bar", "hideGameBars")
    UI.At(w.bbHideGame, pg, 14, -248)
    UI.Tooltip(w.bbHideGame, "Hide the game's bars for buffs without a Nyx bar", "Keeps the game's own Tracked Bars invisible for every buff you haven't added a Nyx bar for, so only Nyx bars show. Use this instead of hiding the Tracked Bars in Edit Mode, which would stop Nyx bars counting down.")
    table.insert(controls, w.bbShowWhen)
    table.insert(controls, w.bbHideGame)
end

-- Fills the buff list on All buffs.
local function RefreshBBList()
    if not w.bbGrid then return end
    w.bbGrid:Refresh()
    return CD.BuffBars.GetBuffStatus()
end

-- Shows one tab.
local function ShowBBPage(i)
    state.bbPage = i
    Tab:RefreshBuffBars()
end
Tab.ShowBBPage = ShowBBPage

--------------------------------------------------------------------------
-- Setups (the menu is in the list: TabList.lua)
--------------------------------------------------------------------------

-- Copy from's choices: every class's setups, each with its class's name
-- in front, then the ones set aside when setups became per class.
local function CopyChoices()
    local out, aside = {}, {}
    local mine = CD.BuffBars.MyClass()
    local function ClassName(file)
        local loc = LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[file]
        return loc or (file:sub(1, 1) .. file:sub(2):lower())
    end
    for _, st in ipairs(CD.BuffBars.ListAllSetups()) do
        if st.class then
            local text = st.class == mine and st.name or (ClassName(st.class) .. ": " .. st.name)
            out[#out + 1] = { value = st.id, text = text, mine = st.class == mine }
        else
            aside[#aside + 1] = { value = st.id, text = "Older shared: " .. st.name }
        end
    end
    table.sort(out, function(a, b) if a.mine ~= b.mine then return a.mine end return a.text < b.text end)
    for _, c in ipairs(aside) do out[#out + 1] = c end
    return out
end
Tab._CopyChoices = CopyChoices

-- Switches this character to another setup and shows it in the editor.
local function UseSetup(id)
    if CD.BuffBars.UseSetup(id) then
        LoadBBDraft()
        Tab:RefreshBuffBars()
    end
end
Tab._UseSetup = UseSetup

-- Makes a new setup (a copy of fromId, or the defaults) under a name
-- asked for, and switches this character to it.
local function NewSetup(fromId)
    local from = fromId and CD.BuffBars.FindSetup(fromId)
    AV.UI.NamePrompt:Open({
        title = from and "Copy a setup's appearance" or "New setup",
        text = from and (from.name .. " copy") or "",
        note = from and ("A new setup for your class with the appearance of \"" .. from.name .. "\" (its bars and buffs aren't copied). This character switches to it.")
            or "A new setup for your class with the default settings. This character switches to it.",
        onSave = function(name)
            local st = CD.BuffBars.NewSetup(name, fromId)
            if st then UseSetup(st.id) end
        end,
    })
end
Tab._NewSetup = NewSetup

-- Asks for a new name for the setup in use.
function Tab._RenameSetup()
    local st = CD.BuffBars.CurrentSetup()
    if not st then return end
    AV.UI.NamePrompt:Open({
        title = "Rename setup", text = st.name, note = "The new name shows for every character using this setup.",
        onSave = function(name) CD.BuffBars.RenameSetup(st.id, name); Tab:RefreshBuffBars() end,
    })
end

-- Deletes the setup in use, after asking. A class's last one stays.
function Tab._DeleteSetup()
    local st = CD.BuffBars.CurrentSetup()
    local list = CD.BuffBars.ListSetups()
    if not st or #list <= 1 then return end
    local fallback = (list[1].id == st.id) and list[2] or list[1]
    AV.UI.Confirm("NYXSTUDIO_DELETE_BB_SETUP", "Delete the buff bar setup \"" .. st.name .. "\"? Characters using it go back to \""
        .. fallback.name .. "\".", "Delete", function()
        CD.BuffBars.DeleteSetup(st.id)
        LoadBBDraft()
        Tab:RefreshBuffBars()
    end)
end

-- The setup menu's tooltip: what a setup is, and who uses this one.
function Tab._SetupTip()
    local text = "Which buff bar setup this character uses. Setups are shared by class: every character of this class can use them, and a change to one shows on all of them. Buffs every spec has are shared by the class; each spec adds its own."
    local users = Tab._SetupUsers()
    return users ~= "" and (text .. "\n\n" .. users) or text
end

-- Returns who uses the setup in use, as a line.
function Tab._SetupUsers()
    local st = CD.BuffBars.CurrentSetup()
    if not st then return "" end
    local users, first = CD.BuffBars.SetupUsers(st.id)
    local names = {}
    for _, key in ipairs(users) do names[#names + 1] = AV.CharLabel and AV.CharLabel(key, true) or key:match("^([^%-]+)") or key end
    if first then return #names > 0 and ("Used by: " .. table.concat(names, ", ") .. " and the rest of your class") or "Used by: every character of your class" end
    return #names > 0 and ("Used by: " .. table.concat(names, ", ")) or "Used by no character yet"
end

--------------------------------------------------------------------------
-- The page
--------------------------------------------------------------------------

-- Returns the chosen bar's name, and its buff (GetBuffStatus' entry) when
-- this spec is offered it.
function Tab._BBName()
    for _, m in ipairs(state.bbBar and Tab._MadeBars() or {}) do
        if m.id == state.bbBar then return m.name, m end
    end
    return "Buffs"
end

local function BuildBuffBars(body)
    w.bbName = UI.At(UI.Text(body, "", "GameFontNormalLarge", { 1, 1, 1 }, 300), body, RIGHT_X, -4)
    w.bbName:SetWordWrap(false)
    w.bbPreviewNote = UI.At(UI.Text(body, "", nil, UI.MUTED, 310), body, RIGHT_X, -30)
    -- The chosen bar in the draft's appearance, counting down.
    local box = UI.At(UI.Panel(body, RIGHT_W - 330, 66), body, RIGHT_X + 330, 0)
    pcall(box.SetClipsChildren, box, true)
    local holder = CreateFrame("Frame", nil, box)
    holder:SetSize(10, 10)
    holder:SetPoint("TOPLEFT", box, "TOPLEFT", 0, 0)
    w.bbPreviewBox, w.bbPreviewHolder = box, holder
    local item = CD.BuffBars.NewPreviewBar(holder, RIGHT_W - 330 - 24, 22)
    item:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
    item.previewIndex = 1
    w.bbPreview = { item }
    holder:SetScript("OnUpdate", function() CD.BuffBars.TickPreview(item, GetTime()) end)

    local p = UI.At(UI.Panel(body, RIGHT_W, PANEL_H), body, RIGHT_X, PANEL_Y)
    local controls = {}
    w.bbControls = controls
    local choices = {}
    for i, label in ipairs(BB_PAGES) do choices[i] = { value = i, text = label } end
    w.bbPageTabs = UI.At(UI.PageTabs(body, choices, function() return state.bbPage or 1 end, ShowBBPage), body, RIGHT_X, TABS_Y)
    w.bbPages = {}
    for i, build in ipairs({ BuildBBGrid, BuildBBBasics, BuildBBFill, BuildBBFrame, BuildBBIcons, BuildBBText, BuildBBShow }) do
        local pg = CreateFrame("Frame", nil, p)
        pg:SetAllPoints()
        build(pg, controls)
        w.bbPages[i] = pg
    end
    w.bbNone = UI.At(UI.Text(p, "No buff bar chosen. Pick Bar on a buff under All buffs, or a bar in the list.", nil, UI.MUTED, RIGHT_W - 28), p, LX, -16)
    Tab._BuildFoot(body, "buffs")
    LoadBBDraft()
    -- Changes show at once: a draft change reaches the bars within a moment.
    local wait = 0
    p:SetScript("OnUpdate", function(_, elapsed)
        wait = wait + (elapsed or 0)
        if wait < 0.15 then return end
        wait = 0
        if WriteBBLive() then Tab:RefreshBuffBars() end
    end)
end

-- Redraws the page.
function Tab:RefreshBuffBars()
    if not w.bbPages then return end
    if state.sub ~= Tab.SUB_BUFFS or state.buffRows then return end
    -- A bar chosen that was removed (or is not in this setup) is let go;
    -- with none chosen, the first Nyx bar is.
    if state.bbBar and not CD.BuffBars.IsMade(state.bbBar) then state.bbBar = nil; LoadBBDraft() end
    if not state.bbBar then
        local first = Tab._MadeBars()[1]
        if first then state.bbBar = first.id; LoadBBDraft() end
    end
    if bbDraft.barLength == nil then LoadBBDraft() end
    Tab:RefreshList()
    local BB = CD.BuffBars
    local id = state.bbBar
    local page = state.bbPage or 1
    -- With no bar, only All buffs and Visibility (shared) have a use.
    local empty = id == nil and page ~= Tab.BB_GRID and page ~= Tab.BB_SHOW
    for i, pg in ipairs(w.bbPages) do pg:SetShown(i == page and not empty) end
    w.bbNone:SetShown(empty)
    w.bbPageTabs:Refresh()
    UI.Refresh(w.bbControls)
    -- Rows that need their switch dim without it.
    local dim = UI.DISABLED_ALPHA
    for _, x in ipairs({ w.bbFillTo, w.bbFillToLabel, w.bbDir, w.bbDirLabel }) do x:SetAlpha(bbDraft.blend and 1 or dim) end
    local anim = Tab.BBUsesAnimatedFill()
    for _, x in ipairs({ w.bbAnimSize, w.bbAnimSizeLabel, w.bbKeepShape }) do x:SetShown(anim) end
    w.bbMode:SetAlpha(bbDraft.fillArt and 1 or dim)
    local hasSpot = id ~= nil and BB.BarSpot(id) ~= nil
    for _, x in ipairs({ w.bbSpotX, w.bbSpotXLabel, w.bbSpotY, w.bbSpotYLabel }) do x:SetAlpha(hasSpot and 1 or dim) end
    w.bbBarReset:Refresh()
    w.bbGroup:Sync()
    -- Color schemes: the chosen one is marked.
    local scheme = NS.MatchPreset and (bbDraft.blend and not bbDraft.classColor and NS.MatchPreset(bbDraft.fillColor, bbDraft.fillTo)) or nil
    if w.bbChips then w.bbChips:Refresh(scheme) end
    w.bbSchemeState:SetText(scheme and scheme ~= "Custom" and scheme or "Custom colors")
    -- Hold still is for a Nyx animated picture only.
    for field, c in pairs({ fillArt = w.bbFillStill, bgArt = w.bbBgStill }) do
        local a = bbDraft[field]
        c:SetShown(a and AV.FillAnimOf(a.value) ~= nil and true or false)
    end
    w.bbPicker:Sync()
    w.bbFillDesigner:Sync()
    w.bbBgDesigner:Sync()
    if page == Tab.BB_GRID then RefreshBBList() end

    -- The bar being edited, named, in the draft's appearance (shown even
    -- while buff bars are off).
    local name, made = Tab._BBName()
    w.bbName:SetText(id and name or "Buffs")
    w.bbPreviewBox:SetShown(id ~= nil)
    if id then
        local item = w.bbPreview[1]
        local look = setmetatable({ enabled = true }, { __index = bbDraft })
        BB.SetPreviewBuff(item, name, made and made.icon or 134400, 0)
        BB.LayoutPreview(item, look)
        -- Centered in its box.
        local len = math.min(w.bbPreviewBox:GetWidth() - 24, (bbDraft.barLength or 200) + BB.IconGap(look))
        w.bbPreviewHolder:ClearAllPoints()
        w.bbPreviewHolder:SetPoint("TOPLEFT", w.bbPreviewBox, "TOPLEFT", math.floor((w.bbPreviewBox:GetWidth() - len) / 2),
            -math.max(2, math.floor((66 - (bbDraft.barThickness or 22)) / 2)))
    end
    local note = "Every buff of your class: leave it to the game, or show it your way."
    if id then
        note = "On every " .. (select(2, CD.BuffGrid.PlayerClass())) .. " using this setup."
        if made and not made.here then note = "This buff isn't offered on this spec."
        elseif made and made.status and made.status.place ~= "BAR" then note = "Not on the game's Tracked Bars yet: All buffs says what it needs." end
    end
    w.bbPreviewNote:SetText(note)
    -- Warns when the game's Tracked Bars can't feed Nyx bars.
    local warn = Tab.BB_GAME_WARNINGS[BB.GameBarsState()]
    if not warn and not BB.Viewer() then
        warn = "The game's buff bars aren't loaded. Turn on the Cooldown Manager in Esc > Options > Gameplay Enhancements."
    end
    w.bbStatus:SetText(warn or "Game leaves it to the game. Icon puts it in a row of your own. Bar gives it a NyxStudio bar. The game applies some changes at the next reload.")
    if warn then w.bbStatus:SetTextColor(1, 0.4, 0.4) else w.bbStatus:SetTextColor(unpack(UI.MUTED)) end
end

S.LoadBBDraft, S.WriteBBLive, S.BuildBuffBars, S.bbDraft = LoadBBDraft, WriteBBLive, BuildBuffBars, bbDraft
