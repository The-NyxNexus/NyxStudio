-- NyxStudio/Modules/Cooldowns/Groups.lua
-- Last updated: December 24, 2026 2:02am Pacific
--
-- Groups of Cooldowns bars: ability tracker bars and buff bars together,
-- as shapes are grouped in Excel. A group is one unit: it moves as one
-- (drag its name tab in Move mode), snaps to other pieces and they to it,
-- and has its own Layer and Visibility rules, which its bars follow in
-- place of their own while they are in it. Its bars keep their places
-- inside it and can still be dragged within it. Duplicate copies its
-- tracker bars (each buff has only one buff bar). Ungroup leaves every bar
-- where it is, on its own settings again; Delete group removes the group
-- and its bars. Distribute vertically puts the group's buff bars in one
-- column, in Tracked Buffs' order, from the top or the bottom as Stack
-- from says (Close gaps fills its spots from that end too). Only Cooldowns bars go in
-- one; a mixed group (Shared/MoveMode.lua) can hold it with other pieces.
--
-- Saved for this character (CD.GetCharEntry().cdGroups[gid]):
--   { id, name, point, relativePoint, anchorFrameName, x, y, xFrac, yFrac,
--     snapped, strata, loadOn, buffs = { [cooldownID] = { dx, dy, w, h } },
--     w, h, closeGaps, stackFrom ("TOP" or "BOTTOM", nil = TOP) }
-- A tracker bar in a group has cfg.cdGroup = gid and cfg.groupDX,
-- cfg.groupDY (so a profile keeps it). dx and dy are the bar's top-left
-- corner from the group's, right and down, in the screen's units.
-- Groups can be made under the list on Abilities and Buffs, or in Move
-- Mode: select two or more, then Group.

local ADDON_NAME, NS = ...
local AV = NS.AV
local UI = NS.UI
local CD = NS:Module("cooldowns")

local Groups = {}
CD.Groups = Groups

Groups.frames = {}
Groups.FRAME_PREFIX = "NyxStudioCDGroup"
Groups.DUPLICATE_SHIFT = 30

--------------------------------------------------------------------------
-- Saved groups
--------------------------------------------------------------------------

-- Returns this character's groups (gid -> group), made when missing.
function Groups.All()
    -- Nothing while the Cooldowns tool is off (no saved settings).
    if not (CD.db and CD.GetCharEntry) then return {} end
    local ok, entry = pcall(CD.GetCharEntry)
    if not ok then return {} end
    if not entry then return {} end
    if type(entry.cdGroups) ~= "table" then entry.cdGroups = {} end
    return entry.cdGroups
end

-- Returns a group, or nil.
function Groups.Get(gid)
    return gid ~= nil and Groups.All()[gid] or nil
end

-- Returns the group ids in order.
function Groups.Ids()
    local ids = {}
    for id in pairs(Groups.All()) do ids[#ids + 1] = id end
    table.sort(ids)
    return ids
end

-- Returns a name no other group has, from base ("Group").
function Groups.UniqueName(base)
    base = (type(base) == "string" and base ~= "") and base or "Group"
    local used = {}
    for _, g in pairs(Groups.All()) do used[g.name or ""] = true end
    if not used[base] then return base end
    local n = 2
    while used[base .. " " .. n] do n = n + 1 end
    return base .. " " .. n
end

-- Returns the tracker bar's live config, or nil.
local function TrackerCfg(id)
    local bar = CD.Tracker and CD.Tracker.GetBar(id)
    return bar and bar.config or nil
end

-- Returns the live overlay of a buff bar, or nil.
local function BuffOverlay(cid)
    local BB = CD.BuffBars
    if not BB then return nil end
    for _, o in pairs(BB.overlays or {}) do
        if o.cooldownID == cid then return o end
    end
    return nil
end
Groups.BuffOverlay = BuffOverlay

-- Returns the group a tracker bar (kind "T", its id) or buff bar (kind
-- "B", its cooldown ID) is in, or nil.
function Groups.GroupOf(kind, id)
    if kind == "T" then
        local cfg = TrackerCfg(id)
        local gid = cfg and cfg.cdGroup
        if gid and Groups.Get(gid) then return gid end
        return nil
    end
    for gid, g in pairs(Groups.All()) do
        if type(g.buffs) == "table" and g.buffs[id] then return gid end
    end
    return nil
end

-- Returns a group's members: a list of { kind, id }.
function Groups.Members(gid)
    local out = {}
    for _, id in ipairs(CD.Tracker and CD.Tracker.GetBarIds() or {}) do
        local cfg = TrackerCfg(id)
        if cfg and cfg.cdGroup == gid then out[#out + 1] = { kind = "T", id = id } end
    end
    local g = Groups.Get(gid)
    local cids = {}
    for cid in pairs(g and g.buffs or {}) do cids[#cids + 1] = cid end
    table.sort(cids)
    for _, cid in ipairs(cids) do out[#out + 1] = { kind = "B", id = cid } end
    return out
end

--------------------------------------------------------------------------
-- Geometry (screen units)
--------------------------------------------------------------------------

-- Returns a member's live frame, or nil (a buff bar has one only while
-- the game shows that buff's bar).
function Groups.MemberFrame(kind, id)
    if kind == "T" then
        local bar = CD.Tracker and CD.Tracker.GetBar(id)
        return bar and bar.frame or nil
    end
    return BuffOverlay(id)
end

-- Returns a member's saved offset and size: dx, dy, w, h.
local function MemberBox(gid, kind, id)
    local g = Groups.Get(gid)
    local dx, dy, w, h
    if kind == "T" then
        local cfg = TrackerCfg(id)
        dx, dy = cfg and cfg.groupDX, cfg and cfg.groupDY
    else
        local b = g and g.buffs and g.buffs[id]
        dx, dy, w, h = b and b.dx, b and b.dy, b and b.w, b and b.h
    end
    local f = Groups.MemberFrame(kind, id)
    if f and f.GetWidth then
        local s = (f:GetEffectiveScale() or 1) / math.max(0.01, UIParent:GetEffectiveScale() or 1)
        w, h = (f:GetWidth() or 0) * s, (f:GetHeight() or 0) * s
    end
    return dx or 0, dy or 0, w or 100, h or 20
end

-- Saves a member's offset (and, for a buff bar, its size).
local function SetMemberBox(gid, kind, id, dx, dy, w, h)
    dx, dy = math.floor(dx + 0.5), math.floor(dy + 0.5)
    if kind == "T" then
        local cfg = TrackerCfg(id)
        if cfg then cfg.cdGroup, cfg.groupDX, cfg.groupDY = gid, dx, dy end
    else
        local g = Groups.Get(gid)
        if not g then return end
        g.buffs = g.buffs or {}
        local b = g.buffs[id] or {}
        b.dx, b.dy = dx, dy
        if w and w > 0 then b.w, b.h = math.floor(w + 0.5), math.floor(h + 0.5) end
        g.buffs[id] = b
    end
end

-- Returns the screen rect of a frame: left, top.
local function TopLeft(f)
    local l, r, b, t = AV.Snap.Rect(f)
    return l, t
end

--------------------------------------------------------------------------
-- The group's frame and its name tab
--------------------------------------------------------------------------

-- Applies a group's saved place to its frame.
local function PlaceFrame(gid)
    local g, f = Groups.Get(gid), Groups.frames[gid]
    if not (g and f) then return end
    local target = AV.ResolveAnchorTarget(g)
    local x, y = AV.ApplyFracOffset(g.xFrac, g.yFrac, target:GetWidth(), target:GetHeight(), g)
    f:ClearAllPoints()
    f:SetPoint(g.point or "TOPLEFT", target, g.relativePoint or "BOTTOMLEFT", x, y)
    AV.ApplyLayer(f, g.strata)
end
Groups.PlaceFrame = PlaceFrame

-- Saves where the group's frame is now.
local function SaveFrame(gid)
    local g, f = Groups.Get(gid), Groups.frames[gid]
    if not (g and f) then return end
    -- A frame that has lost its place (no points) would save 0, 0 from
    -- the screen's bottom-left corner: keep the old place instead.
    if f:GetNumPoints() == 0 or not f:GetLeft() then return end
    AV.SaveDraggedOffset(f, g)
end

-- The group is dragged by hand (put under the pointer each frame), not
-- with StartMoving: a group of buff bars holds bars whose fills are pinned
-- to the game's bars, and StartMoving can leave such a frame with no place
-- at all (seen on buff bars on 12.2, December 14, 2026), so the drop
-- saved the screen's bottom-left corner (seen December 16, 2026).
local dragger

-- Returns the pointer's place in UIParent's units.
local function Cursor()
    local x, y = GetCursorPosition()
    local s = UIParent:GetEffectiveScale() or 1
    return (x or 0) / s, (y or 0) / s
end

local function DragUpdate(self)
    local f = self.group
    if not (f and f.nyxMoving) then self:Hide(); return end
    local cx, cy = Cursor()
    local l = math.floor(self.l0 + cx - self.cx0 + 0.5)
    local t = math.floor(self.t0 + cy - self.cy0 + 0.5)
    if l ~= f.dragL or t ~= f.dragT then
        f.dragL, f.dragT = l, t
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l, t)
    end
end

-- Starts dragging group frame f.
local function GroupDragStart(f)
    if InCombatLockdown and InCombatLockdown() then return end
    local l, t = TopLeft(f)
    if not l then return end
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l, t)
    f.nyxMoving = true
    dragger = dragger or CreateFrame("Frame")
    dragger:SetScript("OnUpdate", DragUpdate)
    dragger.group = f
    dragger.l0, dragger.t0 = l, t
    dragger.cx0, dragger.cy0 = Cursor()
    f.dragL, f.dragT = nil, nil
    dragger:Show()
    AV.Snap.Begin(f)
end
Groups._DragStart = GroupDragStart
Groups._Dragger = function() return dragger end

-- Ends a drag of the group (the name tab drags the group's frame). The
-- Nudge window and Reset position call it too, after moving the frame.
local function GroupDragStop(f)
    if f.nyxMoving then
        f.nyxMoving = nil
        if dragger then dragger:Hide(); dragger.group = nil end
    end
    pcall(f.StopMovingOrSizing, f)
    local gid = f.groupId
    local g = Groups.Get(gid)
    if not g then return end
    AV.Snap.Before(f, g)
    SaveFrame(gid)
    PlaceFrame(gid)
    Groups.Layout(gid)
end

-- Returns (making it once) a group's frame: invisible, the size of its
-- bars, with a name tab above it shown in Move mode.
function Groups.Frame(gid)
    local f = Groups.frames[gid]
    if f then return f end
    f = CreateFrame("Frame", Groups.FRAME_PREFIX .. tostring(gid), UIParent)
    f.groupId = gid
    f:SetSize(100, 20)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:SetScript("OnDragStop", GroupDragStop)
    AV.Snap.Register(f, function() return Groups.Get(gid) end)
    -- A thin outline round the group in Move mode.
    local edge = CreateFrame("Frame", nil, f, "BackdropTemplate")
    edge:SetPoint("TOPLEFT", f, "TOPLEFT", -3, 3)
    edge:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 3, -3)
    -- Above the bars' boxes, so the outline shows.
    edge:SetFrameStrata("HIGH")
    if edge.SetBackdrop then
        edge:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 2 })
        edge:SetBackdropBorderColor(0.75, 0.6, 1, 0.9)
    end
    edge:Hide()
    f.edge = edge
    -- The name tab: drag it to move the group, click it to select it,
    -- right-click it for its settings.
    local tab = CreateFrame("Button", nil, UIParent, "BackdropTemplate")
    tab:SetHeight(18)
    tab:SetFrameStrata("HIGH")
    tab:SetPoint("BOTTOMLEFT", f, "TOPLEFT", -3, 4)
    tab:EnableMouse(true)
    tab:RegisterForDrag("LeftButton")
    tab.text = tab:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    tab.text:SetPoint("CENTER", tab, "CENTER", 0, 0)
    tab:SetScript("OnDragStart", function() if not AV.MoveMode.TakeDrag(tab) then GroupDragStart(f) end end)
    tab:SetScript("OnDragStop", function() if not AV.MoveMode.DropDrag(tab) then GroupDragStop(f) end end)
    tab.nyxMoverEdge = edge
    tab:Hide()
    f.tab = tab
    Groups.frames[gid] = f
    PlaceFrame(gid)
    return f
end

-- Shows the group's outline and name tab in Move mode.
local function ShowTab(gid)
    local f, g = Groups.frames[gid], Groups.Get(gid)
    if not (f and g) then return end
    -- A group locked to another spec (a Nyx HUD's) has no tab or outline,
    -- and nothing snaps to it (Snap.Targets skips nyxMoverOff).
    local loads = not (AV.ShowWhenLoads and not AV.ShowWhenLoads(g))
    f.nyxMoverOff = (not loads) or nil
    local on = NS.moveMode == true and loads
    f.edge:SetShown(on)
    local tab = f.tab
    -- The tab is sized to its words; its Move mode box shows them.
    tab.text:SetText("Group: " .. (g.name or "Group"))
    tab:SetWidth(math.max(60, (tab.text:GetStringWidth() or 60) + 18))
    tab.text:SetText("")
    tab:SetShown(on)
    if on then
        local members = Groups.Members(gid)
        AV.UI.ShowMoverPlate(tab, true, "Group: " .. (g.name or "Group"), {
            key = "cdg:" .. tostring(gid),
            open = function()
                NS:OpenTab((members[1] and members[1].kind == "B") and "buffs" or "abilities")
                if CD.Tab and CD.Tab.ShowGroups then CD.Tab.ShowGroups(gid) end
            end,
            -- Listed with the bars of its kind, its bars under it.
            kind = (members[1] and members[1].kind == "B") and "Buff bars" or "Tracker bars",
            members = function()
                local out = {}
                for _, m in ipairs(Groups.Members(gid)) do
                    local fr
                    if m.kind == "T" then
                        local bar = CD.Tracker.GetBar(m.id)
                        fr = bar and bar.frame
                    else
                        fr = BuffOverlay(m.id)
                    end
                    if fr then out[#out + 1] = fr end
                end
                return out
            end,
            rename = function(name)
                Groups.Rename(gid, name)
                local gg = Groups.Get(gid)
                ShowTab(gid)
                return "Group: " .. ((gg and gg.name) or name)
            end,
            nudgeTarget = f,
            group = {
                name = g.name or "Group",
                ungroup = function() Groups.Ungroup(gid) end,
            },
        })
        local c = AV.UI.MoverColor(tab.nyxMoverOpts.kind)
        pcall(f.edge.SetBackdropBorderColor, f.edge, c[1], c[2], c[3], 0.7)
        if tab.nyxMoverHidden then f.edge:Hide() end
    else
        AV.UI.ShowMoverPlate(tab, false)
    end
end

--------------------------------------------------------------------------
-- Laying a group out
--------------------------------------------------------------------------

-- Fits the group's frame round its bars (keeping them where they are on
-- the screen) and places every bar.
function Groups.Layout(gid)
    local g = Groups.Get(gid)
    if not g then return end
    local f = Groups.Frame(gid)
    PlaceFrame(gid)
    local members = Groups.Members(gid)
    local minX, minY, maxX, maxY
    for _, m in ipairs(members) do
        local dx, dy, w, h = MemberBox(gid, m.kind, m.id)
        minX = math.min(minX or dx, dx); minY = math.min(minY or dy, dy)
        maxX = math.max(maxX or (dx + w), dx + w); maxY = math.max(maxY or (dy + h), dy + h)
    end
    if minX and (minX ~= 0 or minY ~= 0) then
        -- A bar moved past the top or left: the group's corner moves to it
        -- and every offset with it, so nothing moves on the screen.
        local l, t = TopLeft(f)
        if l then
            f:ClearAllPoints()
            f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l + minX, t - minY)
            SaveFrame(gid)
            PlaceFrame(gid)
        end
        for _, m in ipairs(members) do
            local dx, dy, w, h = MemberBox(gid, m.kind, m.id)
            SetMemberBox(gid, m.kind, m.id, dx - minX, dy - minY, m.kind == "B" and w or nil, h)
        end
        maxX, maxY = maxX - minX, maxY - minY
    end
    g.w, g.h = math.max(20, maxX or 100), math.max(10, maxY or 20)
    f:SetSize(g.w, g.h)
    for _, m in ipairs(members) do
        if m.kind == "T" then
            if CD.Tracker.ApplyBarPosition then CD.Tracker.ApplyBarPosition(m.id) end
        else
            local o = BuffOverlay(m.id)
            if o and CD.BuffBars and CD.BuffBars.PlaceOverlay then
                o.placedAt = nil
                CD.BuffBars.PlaceOverlay(o)
            end
        end
    end
    Groups.Restack(gid)
    f:Show()
    ShowTab(gid)
    if AV.Snap.RefreshIcons then AV.Snap.RefreshIcons() end
end

-- Lays every group out, and hides the frames of groups that are gone.
function Groups.LayoutAll()
    for gid, f in pairs(Groups.frames) do
        if not Groups.Get(gid) then
            f:Hide(); f.tab:Hide()
            AV.UI.ShowMoverPlate(f.tab, false)
        end
    end
    for _, gid in ipairs(Groups.Ids()) do Groups.Layout(gid) end
end

-- Where a grouped tracker bar goes (for Tracker.ApplyBarPosition):
-- point, target, relativePoint, x, y; or nil when it isn't grouped.
function Groups.TrackerPosition(cfg)
    local gid = cfg and cfg.cdGroup
    if not (gid and Groups.Get(gid)) then return nil end
    local f = Groups.Frame(gid)
    return "TOPLEFT", f, "TOPLEFT", cfg.groupDX or 0, -(cfg.groupDY or 0)
end

--------------------------------------------------------------------------
-- Close gaps (requested December 15, 2026)
-- A group of buff bars with Close gaps on keeps its bars stacked: the
-- bars' saved places are its spots, top to bottom, and the bars that show
-- fill them in that order, so when a buff drops off, the bars below it
-- move up into its place. Bars only move up and down: each keeps its own
-- place across. (A move up or down leaves the fill pinned to the game's
-- bar; a move across would not, and the pin can't be set again in combat.
-- Moving a Nyx bar up or down in combat was tested on the 12.2 PTR,
-- December 15, 2026.) In Move mode every bar shows at its own place, so
-- the spots can be arranged.
--------------------------------------------------------------------------

-- Spots taken now: gid -> { [cooldownID] = dy }. Not saved.
Groups.stacks = {}

-- Returns a group's buff bars in spot order: top to bottom, then left to
-- right. Each entry is { cid, dx, dy }.
function Groups.BuffOrder(gid)
    local g = Groups.Get(gid)
    local list = {}
    for cid, b in pairs(g and g.buffs or {}) do
        list[#list + 1] = { cid = cid, dx = b.dx or 0, dy = b.dy or 0 }
    end
    table.sort(list, function(p, q)
        if p.dy ~= q.dy then return p.dy < q.dy end
        if p.dx ~= q.dx then return p.dx < q.dx end
        return p.cid < q.cid
    end)
    return list
end

-- Moves a group's shown buff bars into its spots (Close gaps on), or each
-- to its own place (off, or in Move mode). Touches only our own bars'
-- outer frames, which may move in combat.
function Groups.Restack(gid)
    local g = Groups.Get(gid)
    if not g then
        Groups.stacks[gid] = nil
        return
    end
    local on = g.closeGaps == true and NS.moveMode ~= true
    local order = Groups.BuffOrder(gid)
    local stack
    if on then
        -- Stack from the bottom: the bottom spot fills first, so the bars
        -- sink down into the gaps instead.
        local fill = order
        if g.stackFrom == "BOTTOM" then
            fill = {}
            for i = #order, 1, -1 do fill[#fill + 1] = order[i] end
        end
        stack = {}
        local k = 0
        for _, m in ipairs(fill) do
            local o = BuffOverlay(m.cid)
            if o and o:IsShown() then
                k = k + 1
                stack[m.cid] = fill[k].dy
            end
        end
    end
    Groups.stacks[gid] = stack
    for _, m in ipairs(order) do
        local o = BuffOverlay(m.cid)
        if o then Groups.PlaceBuff(o) end
    end
end

-- Restacks the group of a buff bar that just showed or hid, when that
-- group closes gaps.
function Groups.BuffShownChanged(cid)
    local gid = Groups.GroupOf("B", cid)
    local g = gid and Groups.Get(gid)
    if g and (g.closeGaps or Groups.stacks[gid]) then Groups.Restack(gid) end
end

-- Turns Close gaps on or off for a group.
function Groups.SetCloseGaps(gid, on)
    local g = Groups.Get(gid)
    if not g then return end
    g.closeGaps = on and true or nil
    Groups.Restack(gid)
end

-- Places a grouped buff bar on its group: at its spot while its group
-- closes gaps, else at its own place. Returns true when it did.
function Groups.PlaceBuff(o)
    local gid = o and o.cooldownID and Groups.GroupOf("B", o.cooldownID)
    if not gid then return false end
    local g = Groups.Get(gid)
    local b = g.buffs[o.cooldownID]
    local f = Groups.Frame(gid)
    local stack = Groups.stacks[gid]
    local dy = (stack and stack[o.cooldownID]) or b.dy or 0
    local key = ("group%s:%d,%d"):format(tostring(gid), b.dx or 0, dy)
    if o.placedAt == key and o:GetNumPoints() > 0 then return true end
    o:ClearAllPoints()
    o:SetPoint("TOPLEFT", f, "TOPLEFT", b.dx or 0, -dy)
    o.placedAt = key
    return true
end

-- Returns the settings a bar's Layer and Visibility come from: its
-- group's while it is in one, else cfg itself.
function Groups.RulesFor(cfg)
    -- A Nyx HUD row (HUD.lua) keeps its own Visibility inside its group:
    -- each part shows in or out of combat on its own.
    if cfg and cfg.ownRules then return cfg end
    local gid = cfg and cfg.cdGroup
    local g = gid and Groups.Get(gid)
    return g or cfg
end

-- Sets a member's offset in its group (and a buff bar's size): the Nyx
-- HUD lays its buff group out this way (HUD.lua).
Groups.SetMemberBox = function(gid, kind, id, dx, dy, w, h) SetMemberBox(gid, kind, id, dx, dy, w, h) end

-- Returns a buff bar's group, or nil.
function Groups.BuffGroup(cid)
    local gid = Groups.GroupOf("B", cid)
    return gid and Groups.Get(gid) or nil
end

-- Returns true when a buff bar's group hides it now (its Visibility
-- rules).
function Groups.HidesBuff(cid)
    local g = Groups.BuffGroup(cid)
    return g ~= nil and AV.HiddenBySituation ~= nil and AV.HiddenBySituation(g) and true or false
end

--------------------------------------------------------------------------
-- Making and changing groups
--------------------------------------------------------------------------

-- Returns the next free group id.
local function NextId()
    local entry = CD.GetCharEntry()
    local id = entry.cdGroupNextId or 1
    while Groups.All()[id] do id = id + 1 end
    entry.cdGroupNextId = id + 1
    return id
end

-- Returns a member's top-left corner on the screen now (l, t), from its
-- frame, or nil.
local function MemberTopLeft(kind, id)
    local f = Groups.MemberFrame(kind, id)
    if f and f:GetLeft() then return TopLeft(f) end
    return nil
end

-- Saves where everything is.
local function Save()
    if CD.Tracker and CD.Tracker.SaveBarsToCharDB then CD.Tracker.SaveBarsToCharDB() end
    if CD.OnTrackerChanged then pcall(CD.OnTrackerChanged) end
end

-- Takes a bar out of the group it is in (keeping it where it is on the
-- screen, on its own settings again).
local function Release(kind, id)
    local gid = Groups.GroupOf(kind, id)
    if not gid then return end
    local f = Groups.MemberFrame(kind, id)
    if kind == "T" then
        local cfg = TrackerCfg(id)
        if not cfg then return end
        cfg.cdGroup, cfg.groupDX, cfg.groupDY = nil, nil, nil
        cfg.anchorFrameName, cfg.snapped = nil, nil
        if f and f:GetLeft() then
            local l, b = f:GetLeft(), f:GetBottom()
            f:ClearAllPoints()
            f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l, b)
            AV.SaveDraggedOffset(f, cfg)
        end
        CD.Tracker.ApplyBarPosition(id)
        CD.Tracker.UpdateBarVisibility(CD.Tracker.GetBar(id))
    else
        local g = Groups.Get(gid)
        g.buffs[id] = nil
        local BB = CD.BuffBars
        if BB and f and f:GetCenter() then
            local x, y = BB.CenterOffset(f)
            BB.SetBarSpot(id, x, y)
        end
        if f then f.placedAt = nil end
    end
end

-- Adds a bar to a group, keeping it where it is on the screen. A bar in
-- another group leaves that one first.
function Groups.Add(gid, kind, id)
    local g = Groups.Get(gid)
    if not g then return false end
    if Groups.GroupOf(kind, id) == gid then return true end
    Release(kind, id)
    local f = Groups.Frame(gid)
    PlaceFrame(gid)
    local gl, gt = TopLeft(f)
    local l, t = MemberTopLeft(kind, id)
    local _, _, w, h = MemberBox(gid, kind, id)
    if not (gl and l) then
        -- Not on screen now: it goes under the group's bars.
        l, t = gl or 0, (gt or 0) - (g.h or 0) - 4
    end
    if kind == "T" then
        local cfg = TrackerCfg(id)
        if not cfg then return false end
        cfg.anchorFrameName, cfg.snapped = nil, nil
    end
    SetMemberBox(gid, kind, id, l - gl, gt - t, w, h)
    Groups.Layout(gid)
    if kind == "T" then
        local bar = CD.Tracker.GetBar(id)
        NS.AV.ApplyLayer(bar.frame, Groups.RulesFor(bar.config).strata)
        CD.Tracker.UpdateBarVisibility(bar)
    end
    Save()
    return true
end

-- Takes a bar out of its group. A group left with no bars is removed.
function Groups.Remove(kind, id)
    local gid = Groups.GroupOf(kind, id)
    if not gid then return false end
    Release(kind, id)
    if #Groups.Members(gid) == 0 then Groups.Delete(gid) else Groups.Layout(gid) end
    Save()
    return true
end

-- Makes a group of members (a list of { kind, id }) where they are now.
-- Returns its id.
function Groups.New(name, members)
    local gid = NextId()
    local g = { id = gid, name = Groups.UniqueName(name), point = "TOPLEFT", relativePoint = "BOTTOMLEFT", x = 0, y = 0, buffs = {} }
    Groups.All()[gid] = g
    -- The group's corner: the top-left of its bars, or the middle of the
    -- screen with none on screen.
    local minL, maxT
    for _, m in ipairs(members or {}) do
        local l, t = MemberTopLeft(m.kind, m.id)
        if l then minL = math.min(minL or l, l); maxT = math.max(maxT or t, t) end
    end
    local f = Groups.Frame(gid)
    f:ClearAllPoints()
    if minL then
        f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", minL, maxT)
    else
        f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
    SaveFrame(gid)
    for _, m in ipairs(members or {}) do Groups.Add(gid, m.kind, m.id) end
    Groups.Layout(gid)
    Save()
    return gid
end

-- Removes a group, leaving its bars where they are.
function Groups.Delete(gid)
    for _, m in ipairs(Groups.Members(gid)) do Release(m.kind, m.id) end
    Groups.All()[gid] = nil
    local f = Groups.frames[gid]
    if f then
        f:Hide()
        f.tab:Hide()
        AV.UI.ShowMoverPlate(f.tab, false)
    end
    if CD.BuffBars and CD.BuffBars.ApplyAll then CD.BuffBars.ApplyAll() end
    Save()
end

-- Ungroup: the bars stay where they are and go back to their own
-- settings (Layer, Visibility); the group is gone.
function Groups.Ungroup(gid)
    if not Groups.Get(gid) then return false end
    Groups.Delete(gid)
    return true
end

-- Delete group: the group and every bar in it go (tracker bars are
-- deleted; buff bars lose their Nyx bar, so the game shows its own again).
function Groups.DeleteWithBars(gid)
    if not Groups.Get(gid) then return false end
    local members = Groups.Members(gid)
    Groups.Delete(gid)
    for _, m in ipairs(members) do
        if m.kind == "T" then
            if CD.Tracker.GetBar(m.id) then CD.Tracker.RemoveBar(m.id) end
        elseif CD.BuffBars and CD.BuffBars.IsMade and CD.BuffBars.IsMade(m.id) then
            CD.BuffBars.RemoveBar(m.id)
        end
    end
    Save()
    return true
end

-- Sets which end Close gaps fills from and Distribute vertically starts
-- at: "TOP" or "BOTTOM".
function Groups.SetStackFrom(gid, from)
    local g = Groups.Get(gid)
    if not g then return end
    g.stackFrom = from == "BOTTOM" and "BOTTOM" or nil
    Groups.Restack(gid)
end

Groups.DISTRIBUTE_GAP = 2

-- Distribute vertically: puts the group's buff bars in one column at the
-- group's left edge, one under the other with a small gap, in the order
-- Tracked Buffs lists them (the game's order), first at the top, or at
-- the bottom when the group stacks from the bottom. Tracker bars stay
-- where they are. Returns how many bars it placed.
function Groups.Distribute(gid)
    local g = Groups.Get(gid)
    if not g then return 0 end
    local rank = {}
    local BB = CD.BuffBars
    for i, b in ipairs(BB and BB.GetBuffStatus and BB.GetBuffStatus(true) or {}) do
        if b.cooldownID and not rank[b.cooldownID] then rank[b.cooldownID] = i end
    end
    local list = {}
    for cid in pairs(g.buffs or {}) do list[#list + 1] = cid end
    table.sort(list, function(a, b)
        local ra, rb = rank[a] or 9999, rank[b] or 9999
        if ra ~= rb then return ra < rb end
        return a < b
    end)
    if #list == 0 then return 0 end
    local boxes, total = {}, 0
    for i, cid in ipairs(list) do
        local _, _, w, h = MemberBox(gid, "B", cid)
        boxes[i] = { w = w, h = h }
        total = total + h + (i > 1 and Groups.DISTRIBUTE_GAP or 0)
    end
    local fromBottom = g.stackFrom == "BOTTOM"
    local y = 0
    for i, cid in ipairs(list) do
        local h = boxes[i].h
        local dy = fromBottom and (total - y - h) or y
        SetMemberBox(gid, "B", cid, 0, dy, boxes[i].w, h)
        local o = BuffOverlay(cid)
        if o then o.placedAt = nil end
        y = y + h + Groups.DISTRIBUTE_GAP
    end
    Groups.Layout(gid)
    Save()
    return #list
end

-- Renames a group (kept unique).
function Groups.Rename(gid, name)
    local g = Groups.Get(gid)
    if not g then return end
    if type(name) ~= "string" or name:match("^%s*$") then return end
    if name ~= g.name then g.name = Groups.UniqueName(name) end
    ShowTab(gid)
end

-- Sets a group's Layer (strata), for it and all its bars.
function Groups.SetStrata(gid, strata)
    local g = Groups.Get(gid)
    if not g then return end
    g.strata = strata
    Groups.ApplyRules(gid)
end

-- Applies a group's Layer and Visibility to its bars.
function Groups.ApplyRules(gid)
    local g = Groups.Get(gid)
    if not g then return end
    PlaceFrame(gid)
    for _, m in ipairs(Groups.Members(gid)) do
        if m.kind == "T" then
            local bar = CD.Tracker.GetBar(m.id)
            if bar then
                NS.AV.ApplyLayer(bar.frame, g.strata)
                CD.Tracker.UpdateBarVisibility(bar)
            end
        end
    end
    if CD.BuffBars and CD.BuffBars.ApplyAll then CD.BuffBars.ApplyAll() end
end

-- Moves the group to the middle of the screen; whatever is snapped to it
-- comes along.
function Groups.ResetPosition(gid)
    local g, f = Groups.Get(gid), Groups.frames[gid]
    if not (g and f) then return end
    g.anchorFrameName, g.snapped = nil, nil
    AV.UI.ResetFramePosition(f)
end

-- Duplicate: a new group with copies of this one's tracker bars (buff
-- bars stay with the original: each buff has only one bar), its Layer and
-- Visibility, a little down and to the right. Returns the new id, or nil
-- (no room for more tracker bars).
function Groups.Duplicate(gid)
    local g = Groups.Get(gid)
    if not g then return nil end
    local T = CD.Tracker
    local trackers = {}
    for _, m in ipairs(Groups.Members(gid)) do if m.kind == "T" then trackers[#trackers + 1] = m.id end end
    if #T.GetBarIds() + #trackers > T.MAX_BARS then return nil end
    local ngid = NextId()
    local copy = T.DeepCopy(g)
    copy.id, copy.name, copy.buffs = ngid, Groups.UniqueName((g.name or "Group") .. " copy"), {}
    copy.anchorFrameName, copy.snapped = nil, nil
    Groups.All()[ngid] = copy
    local f = Groups.Frame(ngid)
    local of = Groups.Frame(gid)
    local l, t = TopLeft(of)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", (l or 0) + Groups.DUPLICATE_SHIFT, (t or 0) - Groups.DUPLICATE_SHIFT)
    SaveFrame(ngid)
    for _, id in ipairs(trackers) do
        local nid = T.NewBar()
        local bar = nid and T.GetBar(nid)
        if bar then
            local src = T.DeepCopy(T.GetBar(id).config)
            local keep = bar.config.locked
            for k, v in pairs(src) do bar.config[k] = v end
            bar.config.locked = keep
            bar.config.editModePositions = {}
            bar.config.cdGroup = ngid
            bar.config.name = (src.name or "Tracker") .. " copy"
            T.NormalizeBarConfig(bar.config)
            T.ApplyBarConfig(nid)
        end
    end
    Groups.Layout(ngid)
    Groups.ApplyRules(ngid)
    Save()
    return ngid
end

--------------------------------------------------------------------------
-- Dragging a bar inside its group
--------------------------------------------------------------------------

-- At the end of a bar's drag: a bar in a group stays in it, at its new
-- place inside it (it lines up with what it meets, but is not attached).
-- Returns true when it handled the drag (the bar is in a group).
function Groups.OnMemberDragStop(kind, id, frame)
    local gid = Groups.GroupOf(kind, id)
    if not gid then return false end
    AV.Snap.Before(frame, nil)
    local f = Groups.Frame(gid)
    local gl, gt = TopLeft(f)
    local l, t = TopLeft(frame)
    if gl and l then
        local _, _, w, h = MemberBox(gid, kind, id)
        SetMemberBox(gid, kind, id, l - gl, gt - t, w, h)
    end
    Groups.Layout(gid)
    Save()
    return true
end

if NS.OnMoveModeChanged then
    NS:OnMoveModeChanged(function()
        for _, gid in ipairs(Groups.Ids()) do ShowTab(gid) end
    end)
end

--------------------------------------------------------------------------
-- A group's settings, at the right of Abilities and Buffs
-- Opened from the group's heading in the list (TabList.lua): its name,
-- what is in it, its Layer and Visibility, stacking, Reset position and
-- Ungroup. Duplicate and Delete are under the list.
--------------------------------------------------------------------------

local page = {}
Groups.page = page
local MEMBER_ROWS = 8

-- The chosen group (gid), or the first one.
local function Chosen()
    if page.gid and Groups.Get(page.gid) then return page.gid end
    page.gid = Groups.Ids()[1]
    return page.gid
end

-- Asks first, then runs fn (straight away where the game's popups aren't).
local function Ask(which, text, accept, fn)
    if AV.UI.Confirm then AV.UI.Confirm(which, text, accept, fn) else fn() end
end

-- Duplicate (under the list): copies the chosen group and opens the copy.
function Groups.DuplicateChosen()
    local n = Groups.Duplicate(Chosen())
    if n then page.gid = n elseif NS.Print then NS.Print(("No room: you can have up to %d rows of icons."):format(CD.Tracker.MAX_BARS)) end
    Groups.RefreshPage()
end

-- Delete (under the list): deletes the chosen group and what is in it,
-- after asking.
function Groups.AskDelete()
    local gid = Chosen()
    local g = Groups.Get(gid)
    if not g then return end
    local n = #Groups.Members(gid)
    local what = n == 0 and "" or (n == 1 and " and what is in it" or (" and the %d things in it"):format(n))
    Ask("NYXSTUDIO_DELETE_GROUP", ("Delete the group %s%s? Rows of icons in it are deleted, and buff bars go back to the game's own bars. This can't be undone. To keep them, use Ungroup."):format(g.name or "this group", what), "Delete", function()
        Groups.DeleteWithBars(gid)
        page.gid = nil
        if CD.Tab then CD.Tab.LeaveGroup() end
    end)
end

-- Builds the page in body. sizes: { height, rightX, rightW, labelW }.
function Groups.BuildPage(body, sizes)
    local RX, RW = sizes.rightX, sizes.rightW
    local LABEL = sizes.labelW or 110
    page.body = body
    local p = UI.At(UI.Panel(body, RW, sizes.height), body, RX, 0)
    page.panel = p
    page.empty = UI.At(UI.Text(p, "Click a group's heading in the list, or New group under it.", nil, UI.MUTED, RW - 28), p, 14, -14)
    local form = CreateFrame("Frame", nil, p)
    form:SetAllPoints()
    page.form = form

    page.name = UI.Edit(form, 220, function() local g = Groups.Get(Chosen()); return g and g.name or "" end,
        function(text) Groups.Rename(Chosen(), text); Groups.RefreshPage() end)
    UI.Row(form, -14, "Name", page.name, 14, LABEL)
    UI.Tooltip(page.name, "Name", "The group's name, shown on its name tab in Move mode.")

    UI.Section(form, "In this group", 14, -46, RW - 28)
    UI.At(UI.Text(form, "Rows of icons", nil, UI.LABEL), form, 14, -70)
    UI.At(UI.Text(form, "Buff bars", nil, UI.LABEL), form, 14 + math.floor((RW - 28) / 2), -70)
    page.trackerChecks, page.buffChecks = {}, {}
    local colW = math.floor((RW - 28) / 2) - 8
    for i = 1, MEMBER_ROWS do
        local tc
        tc = UI.Check(form, "", function() return tc ~= nil and tc.id ~= nil and Groups.GroupOf("T", tc.id) == Chosen() end, function() end)
        tc:SetScript("OnClick", function(self)
            if not self.id then return end
            if Groups.GroupOf("T", self.id) == Chosen() then Groups.Remove("T", self.id) else Groups.Add(Chosen(), "T", self.id) end
            Groups.RefreshPage()
        end)
        UI.At(tc, form, 14, -88 - (i - 1) * 22)
        page.trackerChecks[i] = tc
        local bc
        bc = UI.Check(form, "", function() return bc ~= nil and bc.id ~= nil and Groups.GroupOf("B", bc.id) == Chosen() end, function() end)
        bc:SetScript("OnClick", function(self)
            if not self.id then return end
            if Groups.GroupOf("B", self.id) == Chosen() then Groups.Remove("B", self.id) else Groups.Add(Chosen(), "B", self.id) end
            Groups.RefreshPage()
        end)
        UI.At(bc, form, 14 + colW + 16, -88 - (i - 1) * 22)
        page.buffChecks[i] = bc
    end
    page.noBuffs = UI.At(UI.Text(form, "None yet. Give a buff a bar on Buffs.", nil, UI.MUTED, colW), form, 14 + colW + 16, -90)
    page.noTrackers = UI.At(UI.Text(form, "None yet. Make one on Abilities, with + New.", nil, UI.MUTED, colW), form, 14, -90)
    page.memberNote = UI.At(UI.Text(form, "Tick what goes in the group, or drag its row in the list onto the group's heading. Everything keeps its place on the screen.", nil, UI.MUTED, RW - 28), form, 14, -88 - MEMBER_ROWS * 22 - 4)

    local y = -88 - MEMBER_ROWS * 22 - 40
    UI.Section(form, "Layer and Visibility", 14, y, RW - 28)
    page.layer = AV.LayerDropdown(form, 220, function() local g = Groups.Get(Chosen()); return g and g.strata end,
        function(v) Groups.SetStrata(Chosen(), v) end)
    UI.Row(form, y - 26, AV.LAYER_LABEL, page.layer, 14, LABEL)
    UI.Tooltip(page.layer, "Layer", "What the group's bars draw in front of. They use this in place of their own while they are in the group.")
    page.show = AV.BuildShowWhen(form, 14, y - 56, { getCfg = function() return Groups.Get(Chosen()) end,
        changed = function() Groups.ApplyRules(Chosen()) end, width = RW - 28, specs = false, noun = "group's bars", plural = true })

    -- Close gaps (buff bars).
    local sy = y - 216
    UI.Section(form, "Stacking", 14, sy, RW - 28)
    page.closeGaps = UI.Check(form, "Close gaps", function() local g = Groups.Get(Chosen()); return g and g.closeGaps == true end,
        function(on) Groups.SetCloseGaps(Chosen(), on) end)
    UI.At(page.closeGaps, form, 14, sy - 26)
    UI.Tooltip(page.closeGaps, "Close gaps", "The group's buff bars stay stacked: when a buff drops off, the bars move into its place (up, or down when stacking from the bottom), and back when it returns. Works in combat. Bars move up and down only, so line them up in a column: Distribute vertically does that. In Move mode every bar shows at its own place, so you can arrange the stack.")
    local fromLabel = UI.Text(form, "Stack from", nil, UI.LABEL)
    fromLabel:SetPoint("LEFT", page.closeGaps.label, "RIGHT", 28, 0)
    page.stackFrom = UI.Segment(form, {
        { value = "TOP", text = "Top" },
        { value = "BOTTOM", text = "Bottom" },
    }, function() local g = Groups.Get(Chosen()); return (g and g.stackFrom) or "TOP" end,
    function(v) Groups.SetStackFrom(Chosen(), v); Groups.RefreshPage() end, 70)
    page.stackFrom:SetPoint("LEFT", fromLabel, "RIGHT", 8, 0)
    UI.Tooltip(page.stackFrom, "Stack from", "Which end the buff bars start at. Top: the first bar is at the top and the stack grows down. Bottom: the first bar is at the bottom and the stack grows up. Used by Close gaps and Distribute vertically.")
    page.distribute = UI.Button(form, 150, 22, "Distribute vertically")
    page.distribute:SetPoint("LEFT", page.stackFrom, "RIGHT", 16, 0)
    page.distribute:SetScript("OnClick", function()
        local n = Groups.Distribute(Chosen())
        if n == 0 and NS.Print then NS.Print("This group has no buff bars to line up.") end
        Groups.RefreshPage()
    end)
    UI.Tooltip(page.distribute, "Distribute vertically", "Puts the group's buff bars in one column, one under the other, in the order Buffs lists them: the first at the top, or at the bottom with Stack from Bottom. Handy when the bars sit on top of each other. Rows of icons stay where they are.")
    page.closeGapsNote = UI.At(UI.Text(form, "For buff bars: the places they have in the group are the stack's spots.", nil, UI.MUTED, RW - 28), form, 14, sy - 52)

    local bw = 150
    page.reset = UI.Button(form, bw, 22, "Reset position")
    page.reset:SetPoint("BOTTOMLEFT", form, "BOTTOMLEFT", 14, 12)
    page.reset:SetScript("OnClick", function()
        local g = Groups.Get(Chosen())
        if not g then return end
        Ask("NYXSTUDIO_RESET_GROUP", ("Move %s to the center? Anything snapped to it moves too."):format(g.name or "this group"), "Move", function()
            Groups.ResetPosition(Chosen())
            Groups.RefreshPage()
        end)
    end)
    UI.Tooltip(page.reset, "Reset position", "Moves the group to the center of the screen. Its bars keep their places in it, and anything snapped to it comes along.")
    page.ungroup = UI.Button(form, bw, 22, "Ungroup")
    page.ungroup:SetPoint("LEFT", page.reset, "RIGHT", 8, 0)
    page.ungroup:SetScript("OnClick", function()
        local g = Groups.Get(Chosen())
        if not g then return end
        Ask("NYXSTUDIO_UNGROUP", ("Ungroup %s? Its bars stay where they are and return to their own settings."):format(g.name or "this group"), "Ungroup", function()
            Groups.Ungroup(Chosen())
            page.gid = nil
            if CD.Tab then CD.Tab.LeaveGroup() end
        end)
    end)
    UI.Tooltip(page.ungroup, "Ungroup", "Breaks up the group. Its bars stay where they are and go back to their own settings (Layer and Visibility).")
end

-- Redraws the page.
function Groups.RefreshPage()
    if not page.form then return end
    local gid = Chosen()
    page.form:SetShown(gid ~= nil)
    page.empty:SetShown(gid == nil)
    if not gid then return end
    page.name:Refresh()
    -- Tracker bars, then the buffs on the game's Tracked Bars.
    local tids = CD.Tracker.GetBarIds()
    for i, c in ipairs(page.trackerChecks) do
        local id = tids[i]
        c.id = id
        if id then
            local cfg = TrackerCfg(id)
            c.label:SetText((cfg and cfg.name) or ("Tracker " .. id))
            c:Show()
            c:Refresh()
        else
            c:Hide()
        end
    end
    local buffs = {}
    local status = CD.BuffBars and CD.BuffBars.GetBuffStatus and CD.BuffBars.GetBuffStatus() or {}
    for _, b in ipairs(status) do if CD.BuffBars.IsMade(b.cooldownID) then buffs[#buffs + 1] = b end end
    for i, c in ipairs(page.buffChecks) do
        local b = buffs[i]
        c.id = b and b.cooldownID
        if b then
            c.label:SetText(b.name or ("Buff " .. b.cooldownID))
            c:Show()
            c:Refresh()
        else
            c:Hide()
        end
    end
    page.noBuffs:SetShown(#buffs == 0)
    page.noTrackers:SetShown(#tids == 0)
    page.layer:Refresh()
    page.show:Refresh()
    page.closeGaps:Refresh()
    page.stackFrom:Refresh()
end
