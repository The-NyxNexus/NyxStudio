-- NyxStudio/Modules/Cooldowns/TabList.lua
-- Last updated: December 24, 2026 1:17am Pacific
--
-- The list at the left of Abilities and of Buffs (UI revamp, December 24,
-- 2026). Abilities lists rows of icons (trackers); Buffs lists buff bars
-- and buff icon rows. A group is a heading with its members under it:
-- clicking the heading opens the group's settings, and dragging a row onto
-- a heading puts it in that group. + New at the top; New group, Duplicate
-- and Delete at the foot act on what is chosen. Buffs also has the class's
-- setup menu here.

local ADDON_NAME, NS = ...
local AV = NS.AV
local UI = NS.UI
local CD = NS:Module("cooldowns")
local Tab = CD.Tab
local S = Tab.Share
local LEFT_W, ROW_W, ROW_H, ROW_STEP, LABEL_W, state, w, Btn, Confirm
    = S.LEFT_W, S.ROW_W, S.ROW_H, S.ROW_STEP, S.LABEL_W, S.state, S.w, S.Btn, S.Confirm
local VIEW_Y, VIEW_H = Tab.VIEW_Y, Tab.VIEW_H

-- How far a group's members are indented under its heading.
local INDENT = 12
-- Where the rows start in the panel: Buffs has the setup menu above them.
local TOP_ABILITIES, TOP_BUFFS = -36, -66

--------------------------------------------------------------------------
-- What the list holds
-- Entries: { kind = "HEAD", gid, text }, { kind = "T", id } (a tracker)
-- and { kind = "B", id, name, icon } (a buff bar, by cooldown ID).
--------------------------------------------------------------------------

-- Returns the Nyx buff bars of the setup in use, by name: { id, name,
-- icon, here }. here is false for a buff this spec isn't offered; its name
-- comes from Nyx's record of the other specs.
function Tab._MadeBars()
    local BB = CD.BuffBars
    local names, out = {}, {}
    for _, b in ipairs(BB.GetBuffStatus()) do names[b.cooldownID] = names[b.cooldownID] or b end
    local records
    local function Recorded(id)
        if not records then
            records = {}
            for _, rec in pairs(CD.BuffGrid and CD.BuffGrid.ClassRecords() or {}) do
                for _, e in ipairs(rec.list or {}) do if e.id then records[e.id] = e end end
            end
        end
        return records[id]
    end
    for id, e in pairs(BB.GetConfig().bars) do
        if type(e) == "table" and e.own then
            local b = names[id]
            local r = b or Recorded(id)
            out[#out + 1] = { id = id, name = r and r.name or ("Buff " .. id), icon = r and r.icon or 134400, here = b ~= nil, status = b }
        end
    end
    table.sort(out, function(x, y)
        if x.here ~= y.here then return x.here end
        if x.name ~= y.name then return x.name < y.name end
        return x.id < y.id
    end)
    return out
end

-- Returns the entries of the view shown (state.listView: "buffs" or
-- "abilities"), in order.
function Tab._ListEntries()
    local G = CD.Groups
    local buffs = state.listView == "buffs"
    local items = {}
    if buffs then
        for _, b in ipairs(Tab._MadeBars()) do
            items[#items + 1] = { kind = "B", id = b.id, name = b.name, icon = b.icon, here = b.here, own = b.here and "Bars" or "Other specs' bars" }
        end
    end
    for _, id in ipairs(Tab._ListedBarIds()) do
        items[#items + 1] = { kind = "T", id = id, own = buffs and "Icon rows" or "On their own" }
    end
    -- Groups first, in the order their first member comes; then the rest.
    local out, order, byGroup, loose, looseOrder = {}, {}, {}, {}, {}
    for _, e in ipairs(items) do
        local gid = G and G.GroupOf(e.kind, e.id) or nil
        if gid then
            e.gid = gid
            if not byGroup[gid] then byGroup[gid] = {}; order[#order + 1] = gid end
            table.insert(byGroup[gid], e)
        else
            if not loose[e.own] then loose[e.own] = {}; looseOrder[#looseOrder + 1] = e.own end
            table.insert(loose[e.own], e)
        end
    end
    -- A group with nothing in it yet is listed in both views.
    for _, gid in ipairs(G and G.Ids() or {}) do
        if not byGroup[gid] and #G.Members(gid) == 0 then byGroup[gid] = {}; order[#order + 1] = gid end
    end
    for _, gid in ipairs(order) do
        out[#out + 1] = { kind = "HEAD", gid = gid, text = G.Get(gid).name or "Group", n = #G.Members(gid) }
        for _, e in ipairs(byGroup[gid]) do out[#out + 1] = e end
    end
    for _, own in ipairs(looseOrder) do
        -- Abilities needs the heading only under groups.
        if buffs or #order > 0 then out[#out + 1] = { kind = "HEAD", text = own } end
        for _, e in ipairs(loose[own]) do out[#out + 1] = e end
    end
    return out
end

-- Returns what is chosen: "GROUP", gid; "T", id; "B", id; or nil.
function Tab._Chosen()
    if state.sub == Tab.SUB_GROUPS then
        local gid = CD.Groups and CD.Groups.page.gid
        if gid and CD.Groups.Get(gid) then return "GROUP", gid end
        return nil
    end
    if state.sub == Tab.SUB_ABILITIES or (state.sub == Tab.SUB_BUFFS and state.buffRows) then
        if state.barId then return "T", state.barId end
        return nil
    end
    if state.sub == Tab.SUB_BUFFS and state.bbBar then return "B", state.bbBar end
    return nil
end

local function IsChosen(e)
    local kind, id = Tab._Chosen()
    if e.kind == "HEAD" then return e.gid ~= nil and kind == "GROUP" and id == e.gid end
    return kind == e.kind and id == e.id
end

--------------------------------------------------------------------------
-- Choosing, dragging and the buttons
--------------------------------------------------------------------------

-- Opens a list entry at the right.
function Tab._OpenEntry(e)
    if not e then return end
    if e.kind == "HEAD" then
        if e.gid then Tab.ShowGroups(e.gid) end
    elseif e.kind == "T" then
        if state.listView == "buffs" then
            state.buffRowsWanted = true
            S.SetSharedBar(e.id)
            if not (state.sub == Tab.SUB_BUFFS and state.buffRows) then w.subTabs:Select(Tab.SUB_BUFFS) end
        else
            S.SetSharedBar(e.id)
            if state.sub ~= Tab.SUB_ABILITIES then w.subTabs:Select(Tab.SUB_ABILITIES) end
        end
        Tab.SelectBar(e.id)
    elseif e.kind == "B" then
        state.buffRowsWanted = false
        -- From the grid, a bar opens on its own settings.
        if (state.bbPage or 1) == 1 then state.bbPage = 2 end
        Tab._PickBBBar(e.id)
        if state.sub ~= Tab.SUB_BUFFS or state.buffRows then w.subTabs:Select(Tab.SUB_BUFFS) end
    end
end

-- Puts entry e where it was dropped: on a group's heading or one of its
-- members it joins the group, anywhere else it leaves its own.
function Tab._DropEntry(e, onto)
    local G = CD.Groups
    if not (G and e and onto) or e == onto or e.kind == "HEAD" then return end
    if onto.gid then
        if e.gid ~= onto.gid then G.Add(onto.gid, e.kind, e.id) end
    elseif e.gid then
        G.Remove(e.kind, e.id)
    end
    Tab:Refresh()
end

-- Returns the entry of the shown row under the pointer, or nil.
local function EntryAtCursor()
    if type(GetCursorPosition) ~= "function" then return nil end
    local cx, cy = GetCursorPosition()
    local scale = w.left:GetEffectiveScale() or 1
    if not cy or scale == 0 then return nil end
    cx, cy = cx / scale, cy / scale
    for _, row in ipairs(w.barRows) do
        local l, r, t, b = row:GetLeft(), row:GetRight(), row:GetTop(), row:GetBottom()
        if row:IsShown() and l and cx >= l and cx <= r and cy <= t and cy >= b then return row.entry end
    end
    return nil
end

-- Makes a group. What is chosen goes in it, unless it is in one already.
function Tab._NewGroup()
    local G = CD.Groups
    if not G then return end
    local kind, id = Tab._Chosen()
    local first = (kind == "T" or kind == "B") and not G.GroupOf(kind, id) and { { kind = kind, id = id } } or {}
    Tab.ShowGroups(G.New("Group", first))
end

-- Copies a tracker with everything on it, a little lower on the screen.
-- Returns the new id, or nil.
function Tab._DuplicateTracker(id)
    local T = CD.Tracker
    local from = T.GetBar(id)
    local nid = from and T.NewBar()
    local bar = nid and T.GetBar(nid)
    if not bar then
        if from then NS.Print(("You can have up to %d trackers."):format(T.MAX_BARS)) end
        return nil
    end
    local keep = bar.config.locked
    local src = T.DeepCopy(from.config)
    for k in pairs(bar.config) do bar.config[k] = nil end
    for k, v in pairs(src) do bar.config[k] = v end
    local cfg = bar.config
    cfg.locked, cfg.editModePositions = keep, {}
    cfg.name = Tab._UniqueTrackerName((src.name or "Tracker") .. " copy")
    cfg.cdGroup, cfg.groupDX, cfg.groupDY = nil, nil, nil
    -- Where the first one is now, one icon lower.
    local f = from.frame
    local fx, fy = f:GetCenter()
    local px, py = UIParent:GetCenter()
    cfg.anchorFrameName, cfg.snapped, cfg.xFrac, cfg.yFrac = nil, nil, nil, nil
    cfg.point, cfg.relativePoint, cfg.x, cfg.y = "CENTER", "CENTER", 0, 0
    if fx and px then
        cfg.x = math.floor(fx - px + 0.5)
        cfg.y = math.floor(fy - py + 0.5) - (tonumber(cfg.iconSize) or 40) - 8
    end
    T.NormalizeBarConfig(cfg)
    T.ApplyBarConfig(nid)
    T.ApplyBarPosition(nid)
    T.SaveBarsToCharDB()
    return nid
end

-- Duplicate: the chosen tracker, or the chosen group.
function Tab._DuplicateChosen()
    local kind, id = Tab._Chosen()
    if kind == "GROUP" then
        CD.Groups.DuplicateChosen()
        Tab:RefreshList()
    elseif kind == "T" then
        local nid = Tab._DuplicateTracker(id)
        if nid then Tab.SelectBar(nid); Tab:Refresh() end
    end
end

-- Delete: asks, then removes the chosen tracker, buff bar or group.
function Tab._DeleteChosen()
    local kind, id = Tab._Chosen()
    if kind == "GROUP" then
        CD.Groups.AskDelete()
    elseif kind == "T" then
        local bar = CD.Tracker.GetBar(id)
        if not bar then return end
        Confirm(S.DIALOG_DELETE_BAR, ("Delete \"%s\" and everything on it?"):format(bar.config.name or "Tracker"), "Delete", function()
            CD.Tracker.RemoveBar(id)
            S.EnsureSharedBar()
            Tab:Refresh()
        end)
    elseif kind == "B" then
        AV.UI.Confirm("NYXSTUDIO_BB_REMOVE", "Remove this buff bar? The game shows its own bar for this buff again.", "Remove", function()
            Tab._BBRemoveBars({ id })
        end)
    end
end

-- + New: a new tracker (on Buffs, a row for buff icons), opened on its
-- Icons tab.
function Tab._NewTracker()
    local T = CD.Tracker
    local id = T.NewBar()
    if not id then
        NS.Print(("You can have up to %d trackers."):format(T.MAX_BARS))
        return
    end
    local cfg = T.GetBar(id).config
    if state.listView == "buffs" then
        cfg.buffRow = true
        cfg.name = Tab._UniqueTrackerName("Buff icons")
        T.ApplyBarConfig(id)
        T.SaveBarsToCharDB()
    end
    state.barPage = Tab.PAGE_LIST
    Tab._OpenEntry({ kind = "T", id = id })
    Tab:Refresh()
end

--------------------------------------------------------------------------
-- In group (on the Basics tabs)
--------------------------------------------------------------------------

-- Builds the Group section at x, y on pg. member() returns kind, id of
-- what the page edits. Returns the menu; menu:Sync() redraws the section.
function Tab._BuildGroupPart(pg, x, y, width, member)
    local G = CD.Groups
    UI.Section(pg, "Group", x, y, width)
    local menu = UI.Dropdown(pg, 170, function()
        local out = { { value = 0, text = "No group" } }
        for _, gid in ipairs(G.Ids()) do out[#out + 1] = { value = gid, text = G.Get(gid).name or "Group" } end
        out[#out + 1] = { value = -1, text = "+ New group" }
        return out
    end, function()
        local kind, id = member()
        return id and G.GroupOf(kind, id) or 0
    end, function(v)
        local kind, id = member()
        if not id then return end
        if v == -1 then Tab.ShowGroups(G.New("Group", { { kind = kind, id = id } })); return end
        if v == 0 then G.Remove(kind, id) else G.Add(v, kind, id) end
        Tab:Refresh()
    end)
    UI.Row(pg, y - 26, "In group", menu, x, LABEL_W)
    UI.Tooltip(menu, "In group", "Things in a group move as one and share its Layer and Visibility. You can also drag a row in the list onto a group's heading.")
    menu.open = UI.Button(pg, 130, 20, "Group settings...")
    UI.At(menu.open, pg, x + LABEL_W, y - 54)
    menu.open:SetScript("OnClick", function()
        local kind, id = member()
        local gid = id and G.GroupOf(kind, id)
        if gid then Tab.ShowGroups(gid) end
    end)
    UI.Tooltip(menu.open, "Group settings", "Opens the group's own settings. Clicking its heading in the list does the same.")
    function menu:Sync()
        self:Refresh()
        local kind, id = member()
        self.open:SetShown(id ~= nil and G.GroupOf(kind, id) ~= nil)
    end
    return menu
end

--------------------------------------------------------------------------
-- The setup menu (Buffs)
-- Buff bars belong to a setup, shared by the class's characters. One menu:
-- the class's setups, then what can be done with them.
--------------------------------------------------------------------------

local function SetupMenu()
    local BB = CD.BuffBars
    local out = {}
    for _, st in ipairs(BB.ListSetups()) do out[#out + 1] = { value = st.id, text = st.name } end
    out[#out + 1] = { value = "NEW", text = "+ New setup..." }
    out[#out + 1] = { value = "RENAME", text = "Rename this setup..." }
    if #BB.ListSetups() > 1 then out[#out + 1] = { value = "DELETE", text = "Delete this setup..." } end
    for _, c in ipairs(Tab._CopyChoices()) do
        out[#out + 1] = { value = "COPY:" .. tostring(c.value), text = "Copy " .. c.text, id = c.value }
    end
    return out
end
Tab._SetupMenu = SetupMenu

-- Runs a choice of the setup menu.
function Tab._SetupPick(v)
    if v == "NEW" then Tab._NewSetup(nil)
    elseif v == "RENAME" then Tab._RenameSetup()
    elseif v == "DELETE" then Tab._DeleteSetup()
    elseif type(v) == "string" and v:sub(1, 5) == "COPY:" then
        for _, c in ipairs(SetupMenu()) do if c.value == v then Tab._NewSetup(c.id) return end end
    else Tab._UseSetup(v) end
end

--------------------------------------------------------------------------
-- Building and drawing
--------------------------------------------------------------------------

-- Builds the list panel on the page.
function Tab._BuildList(page)
    local left = UI.At(UI.Panel(page, LEFT_W, VIEW_H), page, 0, VIEW_Y)
    w.left = left
    w.barsTitle = UI.At(UI.Text(left, "", "GameFontNormal", nil, LEFT_W - 110), left, 10, -10)
    w.newBar = UI.Button(left, 92, 20, "+ New", true)
    w.newBar:SetScript("OnClick", function() Tab._NewTracker() end)
    w.newBar:SetPoint("TOPRIGHT", left, "TOPRIGHT", -8, -7)
    UI.Tooltip(w.newBar, "New", function()
        if state.listView == "buffs" then
            return "Makes an empty row for buff icons. For a buff bar, open All buffs and press Bar on the buff."
        end
        return ("Makes an empty row of icons. A row holds up to %d abilities, items, trinkets or buffs."):format(CD.Tracker.MAX_ITEMS)
    end)

    -- Buffs: the class's setup.
    w.bbSetupLabel = UI.At(UI.Text(left, "Setup", nil, UI.LABEL), left, 10, -40)
    w.bbSetup = UI.Dropdown(left, LEFT_W - 70, SetupMenu, function()
        local st = CD.BuffBars.CurrentSetup()
        return st and st.id
    end, function(v) Tab._SetupPick(v) end, { menuWidth = 240, maxRows = 20 })
    w.bbSetup:SetPoint("TOPLEFT", left, "TOPLEFT", 62, -36)
    UI.Tooltip(w.bbSetup, "Setup", function() return Tab._SetupTip() end)

    w.barRows = {}
    for i = 1, Tab.LIST_ROWS do
        local row = UI.ListRow(left, ROW_W, ROW_H)
        row:SetScript("OnClick", function(self) Tab._OpenEntry(self.entry) end)
        row:RegisterForDrag("LeftButton")
        row:SetScript("OnDragStart", function(self)
            if self.entry and self.entry.kind ~= "HEAD" then state.dragEntry = self.entry; self:SetAlpha(0.5) end
        end)
        row:SetScript("OnDragStop", function(self)
            local e = state.dragEntry
            state.dragEntry = nil
            self:SetAlpha(1)
            if e then Tab._DropEntry(e, EntryAtCursor()) end
        end)
        w.barRows[i] = row
    end
    left:EnableMouseWheel(true)
    left:SetScript("OnMouseWheel", function(_, delta) Tab._ScrollBarList(-(delta or 0)) end)
    w.noBars = UI.Text(left, "", nil, UI.MUTED, ROW_W - 8)

    -- The foot.
    w.duplicateBar = Btn(left, 120, 22, "Duplicate", function() Tab._DuplicateChosen() end)
    w.duplicateBar:SetPoint("BOTTOMLEFT", left, "BOTTOMLEFT", 8, 8)
    UI.Tooltip(w.duplicateBar, "Duplicate", "Copies the chosen row of icons, with everything on it, a little lower on the screen. With a group's heading chosen, copies the group. A buff can have only one bar.")
    w.deleteBar = Btn(left, 120, 22, "Delete", function() Tab._DeleteChosen() end)
    w.deleteBar:SetPoint("BOTTOMRIGHT", left, "BOTTOMRIGHT", -8, 8)
    UI.Tooltip(w.deleteBar, "Delete", "Removes what is chosen, after asking. A buff whose bar is removed shows in the game's own bars again.")
    w.newGroup = Btn(left, LEFT_W - 16, 22, "New group", function() Tab._NewGroup() end)
    w.newGroup:SetPoint("BOTTOMLEFT", left, "BOTTOMLEFT", 8, 36)
    UI.Tooltip(w.newGroup, "New group", "Makes a group with what is chosen in it. Drag other rows onto its heading to add them. A group moves as one and shares its Layer and Visibility.")
    w.barUp = Btn(left, 22, 18, "^", function() Tab._ScrollBarList(-1) end)
    w.barUp:SetPoint("BOTTOMRIGHT", left, "BOTTOMRIGHT", -8, 62)
    w.barDown = Btn(left, 22, 18, "v", function() Tab._ScrollBarList(1) end)
    w.barDown:SetPoint("RIGHT", w.barUp, "LEFT", -2, 0)
    w.barCount = UI.Text(left, "", nil, UI.MUTED, ROW_W - 60)
    w.barCount:SetPoint("BOTTOMLEFT", left, "BOTTOMLEFT", 10, 66)
end

-- Scrolls the list by steps rows (negative: up).
function Tab._ScrollBarList(steps)
    state.barScroll = (state.barScroll or 0) + (steps or 0)
    -- A scroll by hand doesn't jump back to what is chosen.
    state.scrollToBar = false
    Tab:RefreshList()
end

-- Returns a row's name for the list. Under a group, the part its name
-- shares with the group's is left out ("Devastation Evoker: Main" is "Main"
-- under "Nyx HUD: Devastation Evoker"), so what differs can be read.
function Tab._ListName(name, gid)
    local g = gid and CD.Groups and CD.Groups.Get(gid)
    local lead, rest = name:match("^(.-): (.+)$")
    if g and lead and lead ~= "" and (g.name or ""):find(lead, 1, true) then return rest end
    return name
end

-- Draws one row from its entry.
local function FillRow(row, e)
    row.entry = e
    row.barId = e.kind == "T" and e.id or nil
    row.buffId = e.kind == "B" and e.id or nil
    row.gid = e.kind == "HEAD" and e.gid or nil
    row:SetAlpha(1)
    row:SetToggle(nil)
    if e.kind == "HEAD" then
        row:SetData(e.text, e.gid and (e.n == 0 and "empty group" or "group") or "")
        row:SetSelected(IsChosen(e))
        row.name:SetTextColor(unpack(e.gid and UI.GOLD or UI.MUTED))
        row:EnableMouse(e.gid ~= nil)
        return
    end
    row:EnableMouse(true)
    if e.kind == "B" then
        row:SetData(e.name, "", nil, e.icon)
        row:SetSelected(IsChosen(e))
        row.name:SetTextColor(unpack(e.here and { 1, 1, 1 } or UI.MUTED))
        return
    end
    local id = e.id
    local bar = CD.Tracker.GetBar(id)
    local n = #bar.config.items
    local on = bar.config.enabled ~= false
    local count = n == 1 and "1 icon" or (n .. " icons")
    -- A tracker locked to other specs says so, in muted text.
    local loads = AV.ShowWhenLoads(CD.Tracker.RulesFor(bar.config))
    if not loads then count = count .. ", other spec" end
    row:SetData(Tab._ListName(bar.config.name or ("Row " .. id), e.gid), on and count or (count .. ", off"))
    row:SetSelected(IsChosen(e))
    if on and loads then row.name:SetTextColor(1, 1, 1) else row.name:SetTextColor(unpack(UI.MUTED)) end
    -- The tick turns the bar on or off at once.
    row:SetToggle(on, function(v)
        local b = CD.Tracker.GetBar(id)
        if not b then return end
        b.config.enabled = v and true or false
        CD.Tracker.UpdateBarVisibility(b)
        CD.Tracker.SaveBarsToCharDB()
        Tab:RefreshBars()
    end)
end

-- Redraws the list.
function Tab:RefreshList()
    if not w.left or not w.left:IsShown() then return end
    local buffs = state.listView == "buffs"
    local entries = Tab._ListEntries()
    state.entries = entries
    local rows = Tab.LIST_ROWS
    -- Keeps the scroll in range, and what is chosen in view.
    local maxOff = math.max(0, #entries - rows)
    state.barScroll = math.max(0, math.min(maxOff, state.barScroll or 0))
    if state.scrollToBar ~= false then
        for i, e in ipairs(entries) do
            if IsChosen(e) then
                if i <= state.barScroll then state.barScroll = i - 1
                elseif i > state.barScroll + rows then state.barScroll = i - rows end
                break
            end
        end
    end
    state.scrollToBar = nil
    local off = state.barScroll
    w.barUp:SetShown(maxOff > 0)
    w.barDown:SetShown(maxOff > 0)
    w.barUp:SetEnabled(off > 0)
    w.barDown:SetEnabled(off < maxOff)
    w.barCount:SetText(maxOff > 0 and ("%d to %d of %d"):format(off + 1, math.min(#entries, off + rows), #entries) or "")

    local top = buffs and TOP_BUFFS or TOP_ABILITIES
    local y = top
    for i, row in ipairs(w.barRows) do
        local e = entries[i + off]
        if e then
            local indent = e.kind ~= "HEAD" and e.gid and INDENT or 0
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", w.left, "TOPLEFT", 8 + indent, y - (i - 1) * ROW_STEP)
            row:SetWidth(ROW_W - indent)
            FillRow(row, e)
            row:Show()
        else
            row.entry, row.barId, row.buffId, row.gid = nil, nil, nil, nil
            row:Hide()
        end
    end
    w.barsTitle:SetText(buffs and "Buffs" or "Abilities")
    w.newBar:SetText(buffs and "+ Icon row" or "+ New")
    w.newBar:SetEnabled(#CD.Tracker.GetBarIds() < CD.Tracker.MAX_BARS)
    w.noBars:ClearAllPoints()
    w.noBars:SetPoint("TOPLEFT", w.left, "TOPLEFT", 14, top - 4)
    w.noBars:SetText(buffs and "Nothing yet. Pick Icon or Bar on a buff under All buffs."
        or "Nothing yet. Click + New to make your first row of icons.")
    w.noBars:SetShown(#entries == 0)
    w.bbSetup:SetShown(buffs)
    w.bbSetupLabel:SetShown(buffs)
    if buffs then w.bbSetup:Refresh() end
    local kind = Tab._Chosen()
    w.duplicateBar:SetEnabled(kind == "T" or kind == "GROUP")
    w.deleteBar:SetEnabled(kind ~= nil)
end

--------------------------------------------------------------------------
-- The foot of the page: "Changes save as you go." and Presets...
--------------------------------------------------------------------------

-- What a preset holds: a row's appearance (not its icons or its place), and
-- a buff bar's.
AV.LOOK_FIELDS.trackerbar = {
    "orientation", "growth", "growFrom", "iconSize", "iconHeight", "lockRatio", "spacing", "iconShape", "background", "closeGaps",
    "showBorder", "borderSize", "borderColor", "borderMatch", "showRing", "ringArt", "ringColor", "ringGlow", "ringGlowColor", "ringGlowMatch",
    "edgeStyle", "edgeSize", "edgeColor", "edgeMatch", "showBackdrop", "bgColor", "fillArt", "framePadding",
}
AV.LOOK_FIELDS.buffbars = {}
for k in pairs(CD.BuffBars.CreateDefaultConfig()) do
    if not CD.BuffBars.SHARED_KEYS[k] then table.insert(AV.LOOK_FIELDS.buffbars, k) end
end
for _, k in ipairs({ "fillArt", "bgArt", "animShapeFree" }) do
    if not CD.Tracker.Contains(AV.LOOK_FIELDS.buffbars, k) then table.insert(AV.LOOK_FIELDS.buffbars, k) end
end
table.sort(AV.LOOK_FIELDS.buffbars)

local FOOT = {}

FOOT.tracker = {
    tool = "trackerbar", what = "row of icons",
    snapshot = function()
        local bar = state.barId and CD.Tracker.GetBar(state.barId)
        return bar and AV.SnapshotLook("trackerbar", bar.config) or nil
    end,
    put = function(look)
        local bar = state.barId and CD.Tracker.GetBar(state.barId)
        if not bar then return end
        AV.ApplyLook("trackerbar", bar.config, look)
        CD.Tracker.NormalizeBarConfig(bar.config)
        CD.Tracker.ApplyBarConfig(state.barId)
        CD.Tracker.ApplyBarPosition(state.barId)
        CD.Tracker.SaveBarsToCharDB()
        S.LoadBarDraft()
        Tab:Refresh()
    end,
    name = function() local bar = state.barId and CD.Tracker.GetBar(state.barId); return bar and bar.config.name end,
    -- A row's string holds everything on it, and is added as a new row.
    export = function()
        local bar = state.barId and CD.Tracker.GetBar(state.barId)
        if not bar then return nil end
        local cfg = CD.Tracker.DeepCopy(bar.config)
        for _, k in ipairs({ "enabled", "locked", "editModePositions", "anchorFrameName", "point", "relativePoint", "x", "y", "xFrac", "yFrac", "cdGroup", "groupDX", "groupDY" }) do cfg[k] = nil end
        return cfg
    end,
    import = function(data)
        if type(data) ~= "table" or type(data.items) ~= "table" then return false, "it holds no row of icons." end
        local id = CD.Tracker.NewBar()
        if not id then return false, ("you already have %d rows of icons."):format(CD.Tracker.MAX_BARS) end
        local bar = CD.Tracker.GetBar(id)
        local keep = { locked = bar.config.locked, editModePositions = {} }
        local cfg = AV.MatchKindsDeep(CD.Tracker.DeepCopy(data), bar.config)
        -- At most a row's worth of entries, each held to an entry's
        -- settings.
        local items = {}
        for _, item in ipairs(type(cfg.items) == "table" and cfg.items or {}) do
            if type(item) == "table" and #items < CD.Tracker.MAX_ITEMS then
                items[#items + 1] = AV.MatchKindsDeep(item, CD.Tracker.CreateDefaultItemConfig(nil, item.kind))
            end
        end
        cfg.items = items
        cfg.cdGroup, cfg.groupDX, cfg.groupDY = nil, nil, nil
        for k, v in pairs(cfg) do bar.config[k] = v end
        bar.config.locked, bar.config.editModePositions = keep.locked, keep.editModePositions
        bar.config.enabled = true
        CD.Tracker.NormalizeBarConfig(bar.config)
        CD.Tracker.ApplyBarConfig(id)
        CD.Tracker.ApplyBarPosition(id)
        CD.Tracker.SaveBarsToCharDB()
        Tab.SelectBar(id)
        Tab:Refresh()
        return true
    end,
    exportNote = "The string holds the row's appearance and everything on it, not where it sits.",
    importNote = "Paste a NyxStudio string for a row of icons, then click Import. It is added as a new row in the middle of the screen.",
    importTip = "Paste a string someone shared. It is added as a new row.",
}

-- Puts look on the chosen buff bar, held to a buff bar's settings.
local function PutBuffLook(data)
    local d = S.bbDraft
    if not state.bbBar then return false, "choose a buff bar first." end
    if type(data) ~= "table" or data.fillColor == nil then return false, "it holds no buff bar appearance." end
    local look = AV.MatchKindsDeep(CD.Tracker.DeepCopy(data), CD.BuffBars.CreateDefaultConfig())
    -- The fill and background pictures have no default to compare with;
    -- each is held to an art layer's settings.
    for _, k in ipairs(CD.BuffBars.ART_FIELDS) do
        if type(look[k]) == "table" then AV.MatchKindsDeep(look[k], AV.CreateDefaultArtLayerConfig()) else look[k] = nil end
    end
    look = CD.BuffBars.NormalizeConfig(look)
    for k in pairs(d) do if not CD.BuffBars.SHARED_KEYS[k] then d[k] = nil end end
    for k, v in pairs(look) do if not CD.BuffBars.SHARED_KEYS[k] then d[k] = v end end
    S.WriteBBLive()
    S.LoadBBDraft()
    Tab:RefreshBuffBars()
    return true
end

FOOT.buffs = {
    tool = "buffbars", what = "buff bar",
    snapshot = function() return state.bbBar and AV.SnapshotLook("buffbars", S.bbDraft) or nil end,
    put = function(look) PutBuffLook(look) end,
    name = function() return state.bbBar and (Tab._BBName()) end,
    export = function() return state.bbBar and AV.SnapshotLook("buffbars", S.bbDraft) or nil end,
    import = PutBuffLook,
    exportNote = "The string holds this buff bar's appearance: colors, size, frame and fill, icon and text.",
    importNote = "Paste a NyxStudio buff bar string, then click Import. It replaces the appearance of the bar you chose. Save it as a preset first to keep what it has now.",
    importTip = "Paste a buff bar string someone shared. It replaces the appearance of the bar you chose.",
}

-- Builds the foot of parent for which ("tracker" or "buffs").
function Tab._BuildFoot(parent, which)
    local f = FOOT[which]
    local note = UI.Text(parent, "Changes save as you go.", nil, UI.MUTED)
    note:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", S.RIGHT_X, 6)
    local loaded
    local buttons = AV.UI.PresetButtons(parent, {
        tool = f.tool,
        onLoad = function(p)
            local name = f.name()
            if not name then NS.Print("choose what to put it on first."); return end
            AV.UI.Confirm("NYXSTUDIO_CDM_PRESET", ("Put the preset \"%s\" on %s? The appearance there now is replaced. Save it as a preset first to keep it."):format(tostring(p.name), name), "Replace it", function()
                f.put(p.look)
                loaded = p.user and p.name or nil
            end)
        end,
        snapshot = f.snapshot,
    })
    local io = AV.UI.ImportExportButtons and AV.UI.ImportExportButtons(parent, {
        tool = f.tool, what = f.what, export = f.export, import = f.import,
        exportNote = f.exportNote, importNote = f.importNote, importTip = f.importTip,
    }) or nil
    local menu = AV.UI.PresetsMenu(parent, {
        buttons = buttons, io = io,
        saveAs = function()
            AV.AskSaveUserPreset(f.tool, f.snapshot, f.what, function(saved) if saved then loaded = saved end end)
        end,
        update = function() if loaded and f.snapshot() then AV.SaveUserPreset(f.tool, loaded, f.snapshot()) end end,
        loaded = function() return loaded and AV.UserPresets(f.tool)[loaded] ~= nil and loaded or nil end,
    })
    menu:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 2)
    if which == "tracker" then w.barIO, w.barPresets = io, menu else w.bbIO, w.bbPresets = io, menu end
end
