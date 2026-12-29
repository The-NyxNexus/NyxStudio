-- NyxStudio/Shared/Snap.lua
-- Last updated: December 24, 2026 2:19am Pacific
--
-- Snapping in Move mode. While a piece is dragged, teal guide lines show
-- what it will line up with; when it is dropped it moves onto them. A
-- piece dropped against another piece, or against a frame of the game or
-- a UI addon (action bars, unit frames, the minimap), is attached to it,
-- so it follows when that one moves. Grid lines only line a piece up.
-- In Move mode a link icon sits on each snapped seam: click it to unsnap
-- the piece where it is (the Move Mode panel and Size & Position have an
-- Unsnap button too). Hold Shift while dragging to place a
-- piece freely. The Move Mode panel has two buttons, Snap to pieces and
-- Snap to grid (both on by default; asked for December 16, 2026, so one
-- kind can be turned off while lining things up). A piece dropped onto
-- the grid (and not attached to anything) shows a small grid marker in
-- Move mode while an edge of it still sits on a grid line.
--
-- A tool takes part with three calls:
--   AV.Snap.Register(frame, getCfg)  once, for the frame it drags; getCfg
--                                    returns the saved position settings
--                                    (point, relativePoint, anchorFrameName,
--                                    x, y, xFrac, yFrac)
--   AV.Snap.Begin(frame)             in OnDragStart, after StartMoving
--   AV.Snap.Before(frame, cfg)       in OnDragStop, after StopMovingOrSizing
--                                    and before the tool saves the place
-- A snap that attaches sets cfg.anchorFrameName, cfg.point and
-- cfg.relativePoint and marks cfg.snapped; the tool's usual save
-- (AV.SaveDraggedOffset) then measures the offset from that frame.

local ADDON_NAME, NS = ...
NS.AV = NS.AV or {}
local AV = NS.AV

local Snap = {}
AV.Snap = Snap

-- How close (in screen units) an edge must be to snap.
Snap.DISTANCE = 10
-- How far apart two pieces can be and still line up.
Snap.ALIGN_REACH = 250
-- A piece that only lines up with another (not touching) attaches to it
-- when they are at most this far apart (enough to clear a group's name
-- tab).
Snap.ATTACH_GAP = 44
-- Frames of the game and UI addons a piece can snap to, besides
-- AV.SMART_ANCHORS (whose frames are added below).
Snap.GAME_FRAMES = {
    "Minimap", "MinimapCluster", "PlayerFrame", "TargetFrame", "FocusFrame", "PetFrame",
    "MainActionBar", "MainMenuBar", "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarRight", "MultiBarLeft",
    "MultiBar5", "MultiBar6", "MultiBar7", "StanceBar", "PetActionBar", "ChatFrame1",
    "BuffFrame", "DebuffFrame", "ObjectiveTrackerFrame", "EssentialCooldownViewer", "UtilityCooldownViewer",
    "BuffIconCooldownViewer", "BuffBarCooldownViewer", "PlayerCastingBarFrame",
    "ElvUF_Player", "ElvUF_Target", "ElvUF_Focus", "ElvUF_Pet", "ElvUF_TargetTarget",
    "SUFUnitplayer", "SUFUnittarget", "SUFUnitfocus",
}
for i = 1, 15 do Snap.GAME_FRAMES[#Snap.GAME_FRAMES + 1] = "ElvUI_Bar" .. i end
for i = 1, 10 do Snap.GAME_FRAMES[#Snap.GAME_FRAMES + 1] = "BT4Bar" .. i end
for i = 1, 14 do Snap.GAME_FRAMES[#Snap.GAME_FRAMES + 1] = "DominosFrame" .. i end

-- The frames tools registered: frame -> getCfg.
Snap.frames = setmetatable({}, { __mode = "k" })

--------------------------------------------------------------------------
-- Settings
--------------------------------------------------------------------------

-- The settings: NyxStudioDB.snapPieces and NyxStudioDB.snapGrid, on
-- unless set false. The older single box (NyxStudioDB.snap = false) counts
-- as both off until either is set.
local function Setting(key)
    local db = NS.GetDB and NS:GetDB()
    if not db then return true end
    if db[key] == nil then return db.snap ~= false end
    return db[key] ~= false
end

-- Returns true when pieces snap to other pieces and the game's frames.
function Snap.PiecesOn() return Setting("snapPieces") end

-- Returns true when pieces snap to the grid (while it shows).
function Snap.GridOn() return Setting("snapGrid") end

function Snap.SetPiecesOn(on)
    local db = NS.GetDB and NS:GetDB()
    if db then db.snapPieces = on and true or false end
end

function Snap.SetGridOn(on)
    local db = NS.GetDB and NS:GetDB()
    if db then db.snapGrid = on and true or false end
end

-- Returns true when any snapping is on.
function Snap.IsOn()
    return Snap.PiecesOn() or Snap.GridOn()
end

-- Turns both kinds of snapping on or off.
function Snap.SetOn(on)
    Snap.SetPiecesOn(on)
    Snap.SetGridOn(on)
end

--------------------------------------------------------------------------
-- Geometry (in the screen's units, UIParent's)
--------------------------------------------------------------------------

-- Returns frame's left, right, bottom, top in UIParent units, or nil.
function Snap.Rect(frame)
    if not (frame and frame.GetLeft) then return nil end
    local l, r, b, t = frame:GetLeft(), frame:GetRight(), frame:GetBottom(), frame:GetTop()
    if not (l and r and b and t) then return nil end
    local s = (frame:GetEffectiveScale() or 1) / math.max(0.01, UIParent:GetEffectiveScale() or 1)
    return l * s, r * s, b * s, t * s
end

-- Returns true when frame is drawn now.
local function Visible(frame)
    local ok, v = pcall(function() return frame:IsVisible() end)
    return ok and v
end

-- Returns true when frame is anchored to other, directly or through the
-- frames it is anchored to (so attaching other to frame would loop).
function Snap.DependsOn(frame, other)
    local f, guard = frame, 0
    while f and guard < 32 do
        if f == other then return true end
        local ok, _, rel = pcall(f.GetPoint, f, 1)
        if not ok then return false end
        if rel == nil or rel == UIParent then return false end
        -- A frame anchored to a child of other depends on other too.
        local p, g2 = rel, 0
        while p and g2 < 32 do
            if p == other then return true end
            p = p.GetParent and p:GetParent() or nil
            g2 = g2 + 1
        end
        f = rel
        guard = guard + 1
    end
    return false
end

-- Returns the name a target is saved under: its common spot key
-- ("@ActionBar1") when it is one, otherwise its global name.
local function SavedName(name)
    return (AV.SmartAnchorFor and AV.SmartAnchorFor(name)) or name
end

-- Returns the frames frame can snap to: { frame, name, attach }.
function Snap.Targets(frame)
    local out, seen = {}, {}
    local function Add(f, name)
        if not f or f == frame or seen[f] or not Visible(f) then return end
        -- A turned-off piece (a ghost in Move mode) is never a target.
        if f.nyxMoverOff then return end
        if Snap.DependsOn(f, frame) then return end
        -- A group box and its own pieces never snap to each other
        -- (frame.nyxSnapSkip lists a box's pieces).
        if (frame.nyxSnapSkip and frame.nyxSnapSkip[f]) or (f.nyxSnapSkip and f.nyxSnapSkip[frame]) then return end
        if not Snap.Rect(f) then return end
        seen[f] = true
        -- A piece in a group gives way to the group where their edges meet:
        -- the group is always there, whatever its pieces do.
        local ok, _, rel = pcall(f.GetPoint, f, 1)
        out[#out + 1] = { frame = f, name = name, inGroup = ok and type(rel) == "table" and rel.groupId ~= nil or nil }
    end
    for f in pairs(Snap.frames) do
        -- A buff bar has no name of its own (the game reuses its frames):
        -- it gives the name of the spot kept for it (nyxSnapName).
        Add(f, type(f.nyxSnapName) == "function" and f:nyxSnapName() or f.GetName and f:GetName() or nil)
    end
    local names = {}
    for _, n in ipairs(Snap.GAME_FRAMES) do names[#names + 1] = n end
    for _, e in ipairs(AV.SMART_ANCHORS or {}) do
        for _, n in ipairs(e.frames) do names[#names + 1] = n end
    end
    for _, n in ipairs(names) do
        local f = _G[n]
        if type(f) == "table" and f.GetLeft then Add(f, n) end
    end
    return out
end

-- The grid's lines near v on one axis: the nearest line, or nil.
local function GridLine(v, center, step)
    local k = math.floor((v - center) / step + 0.5)
    return center + k * step
end

-- Works out the snap for a rect (l, r, b, t) against targets and the
-- grid. Returns { dx, dy, x = { pos, kind, target, mine, theirs },
-- y = { ... } } where kind is "EDGE" (touching, side by side), "ALIGN"
-- (lined up) or "GRID". mine and theirs are the edges ("LEFT", "RIGHT",
-- "BOTTOM", "TOP") that met.
function Snap.Find(rect, targets, opts)
    opts = opts or {}
    local l, r, b, t = rect[1], rect[2], rect[3], rect[4]
    local dist = opts.distance or Snap.DISTANCE
    local best = { x = nil, y = nil }
    local function Try(axis, d, info)
        if math.abs(d) > dist then return end
        local cur = best[axis]
        -- An edge against a frame wins over the grid at the same distance.
        local score = math.abs(d) + (info.kind == "GRID" and 0.5 or 0) + (info.kind == "ALIGN" and 0.25 or 0) + (info.target and info.target.inGroup and 0.1 or 0)
        if not cur or score < cur.score then
            info.d, info.score = d, score
            best[axis] = info
        end
    end
    for _, tg in ipairs(targets) do
        local tl, tr, tb, tt = Snap.Rect(tg.frame)
        if tl then
            -- Only frames near on the other axis count, so a piece doesn't
            -- line up with something on the other side of the screen.
            local nearY = b <= tt + 60 and t >= tb - 60
            local nearX = l <= tr + 60 and r >= tl - 60
            -- How far apart they are across and up and down (0 when they
            -- overlap). Lining up reaches Snap.ALIGN_REACH; attaching on a
            -- line-up alone needs them within Snap.ATTACH_GAP.
            local gapY = math.max(0, tb - t, b - tt)
            local gapX = math.max(0, tl - r, l - tr)
            local alignX = gapY <= Snap.ALIGN_REACH and (l <= tr + Snap.ALIGN_REACH and r >= tl - Snap.ALIGN_REACH)
            local alignY = gapX <= Snap.ALIGN_REACH and (b <= tt + Snap.ALIGN_REACH and t >= tb - Snap.ALIGN_REACH)
            if nearY then
                Try("x", tr - l, { kind = "EDGE", target = tg, mine = "LEFT", theirs = "RIGHT" })
                Try("x", tl - r, { kind = "EDGE", target = tg, mine = "RIGHT", theirs = "LEFT" })
            end
            if alignX then
                Try("x", tl - l, { kind = "ALIGN", target = tg, mine = "LEFT", theirs = "LEFT", gap = gapY })
                Try("x", tr - r, { kind = "ALIGN", target = tg, mine = "RIGHT", theirs = "RIGHT", gap = gapY })
            end
            if nearX then
                Try("y", tt - b, { kind = "EDGE", target = tg, mine = "BOTTOM", theirs = "TOP" })
                Try("y", tb - t, { kind = "EDGE", target = tg, mine = "TOP", theirs = "BOTTOM" })
            end
            if alignY then
                Try("y", tb - b, { kind = "ALIGN", target = tg, mine = "BOTTOM", theirs = "BOTTOM", gap = gapX })
                Try("y", tt - t, { kind = "ALIGN", target = tg, mine = "TOP", theirs = "TOP", gap = gapX })
            end
        end
    end
    if opts.grid then
        local step, cx, cy = opts.grid.step, opts.grid.cx, opts.grid.cy
        for _, e in ipairs({ { l, "LEFT" }, { r, "RIGHT" } }) do
            Try("x", GridLine(e[1], cx, step) - e[1], { kind = "GRID", mine = e[2] })
        end
        for _, e in ipairs({ { b, "BOTTOM" }, { t, "TOP" } }) do
            Try("y", GridLine(e[1], cy, step) - e[1], { kind = "GRID", mine = e[2] })
        end
    end
    local res = { dx = best.x and best.x.d or 0, dy = best.y and best.y.d or 0, x = best.x, y = best.y }
    if best.x then best.x.pos = (best.x.mine == "LEFT" and l or r) + best.x.d end
    if best.y then best.y.pos = (best.y.mine == "BOTTOM" and b or t) + best.y.d end
    return res
end

-- Returns the target a snap attaches to and the points: the target met
-- edge to edge (touching) first, else one lined up on both axes, else
-- the one lined up across. Returns nil when no frame was met.
function Snap.Attachment(res)
    local x, y = res.x, res.y
    local function Close(i) return i and i.target and (i.kind == "EDGE" or (i.gap or 0) <= Snap.ATTACH_GAP) and i or nil end
    local fx, fy = Close(x), Close(y)
    local tg
    if fy and fy.kind == "EDGE" then tg = fy.target
    elseif fx and fx.kind == "EDGE" then tg = fx.target
    elseif fx and fy and fx.target == fy.target then tg = fx.target
    elseif fy then tg = fy.target
    elseif fx then tg = fx.target end
    if not tg then return nil end
    -- The point pair: the edges that met on each axis, or the left and
    -- bottom edges where nothing met on that axis with this target.
    local hm, ht, vm, vt = "LEFT", "LEFT", "BOTTOM", "BOTTOM"
    if fx and fx.target == tg then hm, ht = fx.mine, fx.theirs end
    if fy and fy.target == tg then vm, vt = fy.mine, fy.theirs end
    return tg, vm .. hm, vt .. ht
end

-- The grid, when it shows: { step, cx, cy } in UIParent units.
local function GridNow()
    local g = NS.gridFrame
    if not (g and g:IsShown()) then return nil end
    local settings = NS.GridSettings and NS:GridSettings()
    local step = settings and NS.GRID_SIZES[settings.size]
    if not step then return nil end
    local cx, cy = UIParent:GetCenter()
    return { step = step, cx = cx, cy = cy }
end

-- Returns true when snapping is skipped for this drag (off, or Shift).
local function Skipped()
    if not Snap.IsOn() then return true end
    return type(IsShiftKeyDown) == "function" and IsShiftKeyDown() and true or false
end

-- Works out the snap for frame where it is now.
function Snap.ForFrame(frame)
    local l, r, b, t = Snap.Rect(frame)
    if not l then return nil end
    local targets = Snap.PiecesOn() and Snap.Targets(frame) or {}
    return Snap.Find({ l, r, b, t }, targets, { grid = Snap.GridOn() and GridNow() or nil })
end
Snap._GridNow = GridNow

--------------------------------------------------------------------------
-- Guides
--------------------------------------------------------------------------

local guides

-- Builds the screen-wide layer the guide lines are drawn on.
local function Guides()
    if guides then return guides end
    guides = CreateFrame("Frame", "NyxStudioSnapGuides", UIParent)
    guides:SetAllPoints(UIParent)
    guides:SetFrameStrata("TOOLTIP")
    guides:EnableMouse(false)
    guides.lines = {}
    guides.boxes = {}
    for i = 1, 2 do
        local tex = guides:CreateTexture(nil, "OVERLAY")
        tex:Hide()
        guides.lines[i] = tex
        local box = CreateFrame("Frame", nil, guides, "BackdropTemplate")
        if box.SetBackdrop then
            box:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 2 })
            box:SetBackdropBorderColor(0.2, 1, 0.8, 0.9)
        end
        box:Hide()
        guides.boxes[i] = box
    end
    guides:Hide()
    return guides
end

-- Draws a line for one axis's snap, across the dragged rect and its
-- target.
local function DrawLine(tex, axis, info, rect)
    local l, r, b, t = rect[1], rect[2], rect[3], rect[4]
    local lo, hi
    if info.target then
        local tl, tr, tb, tt = Snap.Rect(info.target.frame)
        if axis == "x" then lo, hi = math.min(b, tb or b), math.max(t, tt or t)
        else lo, hi = math.min(l, tl or l), math.max(r, tr or r) end
    else
        if axis == "x" then lo, hi = b, t else lo, hi = l, r end
    end
    lo, hi = lo - 12, hi + 12
    tex:ClearAllPoints()
    if info.kind == "GRID" then tex:SetColorTexture(0.75, 0.6, 1, 0.95) else tex:SetColorTexture(0.2, 1, 0.8, 0.95) end
    if axis == "x" then
        tex:SetSize(2, hi - lo)
        tex:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", info.pos, lo)
    else
        tex:SetSize(hi - lo, 2)
        tex:SetPoint("LEFT", UIParent, "BOTTOMLEFT", lo, info.pos)
    end
    tex:Show()
end

-- Returns the name of what the piece being dragged would attach to if it
-- were dropped now, or nil.
function Snap.WouldAttach()
    if not (Snap.dragging and guides and guides:IsShown() and guides.attach) then return nil end
    return (tostring(AV.AnchorLabel(SavedName(guides.attach.name))):gsub("^Group: ", ""))
end

-- Shows the guides for frame's snap now (or hides them).
function Snap.ShowGuides(frame)
    local g = Guides()
    for _, tex in ipairs(g.lines) do tex:Hide() end
    for _, box in ipairs(g.boxes) do box:Hide() end
    g.attach = nil
    if not frame or Skipped() then g:Hide() return end
    local res = Snap.ForFrame(frame)
    if not res then g:Hide() return end
    local l, r, b, t = Snap.Rect(frame)
    local rect = { l + res.dx, r + res.dx, b + res.dy, t + res.dy }
    for i, axis in ipairs({ "x", "y" }) do
        if res[axis] then DrawLine(g.lines[i], axis, res[axis], rect) end
    end
    -- A box goes round what it will attach to, and only then: a line alone
    -- means it only lines up (December 24, 2026: the two looked the same).
    local tg = Snap.Attachment(res)
    g.attach = tg and tg.name and tg or nil
    if g.attach then
        g.boxes[1]:ClearAllPoints()
        g.boxes[1]:SetPoint("TOPLEFT", tg.frame, "TOPLEFT", -4, 4)
        g.boxes[1]:SetPoint("BOTTOMRIGHT", tg.frame, "BOTTOMRIGHT", 4, -4)
        g.boxes[1]:Show()
    end
    g.result = res
    g:Show()
end

--------------------------------------------------------------------------
-- Dragging
--------------------------------------------------------------------------

-- Registers a frame a tool drags. getCfg returns its saved settings.
function Snap.Register(frame, getCfg)
    if not frame then return end
    Snap.frames[frame] = getCfg or true
end

-- Starts a drag: the guides follow the frame until it is dropped.
function Snap.Begin(frame)
    if not frame then return end
    frame.nyxSnapDragging = true
    Snap.dragging = frame
    local g = Guides()
    g:SetScript("OnUpdate", function(selfG, elapsed)
        selfG.wait = (selfG.wait or 0) - (elapsed or 0)
        if selfG.wait > 0 then return end
        selfG.wait = 0.03
        if Snap.dragging then Snap.ShowGuides(Snap.dragging) end
    end)
    g:Show()
    Snap.ShowGuides(frame)
end

-- Ends the guides.
local function EndGuides()
    Snap.dragging = nil
    if guides then
        guides:SetScript("OnUpdate", nil)
        guides:Hide()
    end
end

-- Takes a piece off what it was snapped to: cfg forgets the frame, so the
-- tool's save keeps it where it is on the screen. (Since December 15,
-- 2026 snapping is the only way to attach a piece: anything attached,
-- older attachments made with the old Attach to menu included, counts as
-- snapped.)
local function Loosen(cfg)
    if cfg then
        cfg.anchorFrameName = nil
        cfg.snapped = nil
        cfg.gridSnap = nil
    end
end

-- Returns true when cfg is snapped to something.
function Snap.IsSnapped(cfg)
    return type(cfg) == "table" and type(cfg.anchorFrameName) == "string" and cfg.anchorFrameName ~= "" and cfg.anchorFrameName ~= "UIParent"
end

-- For a snapped piece: "hidden" while what it is snapped to is hidden (the
-- Target frame with no target, say), "missing" when that frame can't be
-- found right now (its addon is off), otherwise nil. The piece stays
-- snapped either way.
function Snap.TargetState(cfg)
    if not Snap.IsSnapped(cfg) then return nil end
    local t = AV.ResolveNamedFrame and AV.ResolveNamedFrame(cfg.anchorFrameName)
    if not t then return "missing" end
    local ok, shown = pcall(t.IsVisible, t)
    if ok and not shown then return "hidden" end
    return nil
end

-- A note for the end of "Snapped to: <name>": " (hidden right now)" and
-- the like, or "".
function Snap.TargetNote(cfg)
    local st = Snap.TargetState(cfg)
    if st == "hidden" then return " (hidden right now)" end
    if st == "missing" then return " (not on screen right now)" end
    return ""
end

-- At the end of a drag (after StopMovingOrSizing, before the tool saves):
-- moves frame onto what it snaps to, and attaches it to the frame it met
-- (cfg changes as described at the top). A piece that was snapped and is
-- dropped away from everything comes loose. Returns the snap, or nil.
-- Calls without a drag (a nudge, a reset) change nothing.
function Snap.Before(frame, cfg)
    if not (frame and frame.nyxSnapDragging) then return nil end
    frame.nyxSnapDragging = nil
    EndGuides()
    if Skipped() then
        Loosen(cfg)
        return nil
    end
    local res = Snap.ForFrame(frame)
    if not res or (not res.x and not res.y) then
        Loosen(cfg)
        return nil
    end
    -- Move it onto the lines, in its own units.
    local s = math.max(0.01, (frame:GetEffectiveScale() or 1) / math.max(0.01, UIParent:GetEffectiveScale() or 1))
    local fl, fb = frame:GetLeft(), frame:GetBottom()
    if fl and fb then
        frame:ClearAllPoints()
        frame:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", fl + res.dx / s, fb + res.dy / s)
    end
    if cfg then
        local tg, point, relativePoint = Snap.Attachment(res)
        if tg and tg.name then
            cfg.anchorFrameName = SavedName(tg.name)
            cfg.point, cfg.relativePoint = point, relativePoint
            cfg.snapped = true
            cfg.gridSnap = nil
        else
            Loosen(cfg)
            -- Lined up to the grid (not attached): marked in Move mode.
            if (res.x and res.x.kind == "GRID") or (res.y and res.y.kind == "GRID") then cfg.gridSnap = true end
        end
    end
    return res
end

--------------------------------------------------------------------------
-- Link icons: one on each snapped seam while Move mode is on
--------------------------------------------------------------------------

Snap.LINK_ICON = "Interface\\AddOns\\NyxStudio\\Media\\Icons\\NyxSnapLink"
Snap.icons = {}

-- Returns where the seam between rect a and rect b is: x, y (the middle
-- of the edges that touch or line up).
function Snap.SeamPoint(a, b)
    local l, r, bo, t = a[1], a[2], a[3], a[4]
    local tl, tr, tb, tt = b[1], b[2], b[3], b[4]
    local function Mid(lo1, hi1, lo2, hi2)
        local lo, hi = math.max(lo1, lo2), math.min(hi1, hi2)
        if lo <= hi then return (lo + hi) / 2 end
        return (lo1 + hi1) / 2
    end
    local near = 3
    if math.abs(bo - tt) <= near then return Mid(l, r, tl, tr), bo end
    if math.abs(t - tb) <= near then return Mid(l, r, tl, tr), t end
    if math.abs(l - tr) <= near then return l, Mid(bo, t, tb, tt) end
    if math.abs(r - tl) <= near then return r, Mid(bo, t, tb, tt) end
    -- Lined up but apart: on the piece's edge nearest the target.
    local cx, cy = (l + r) / 2, (bo + t) / 2
    local tcx, tcy = (tl + tr) / 2, (tb + tt) / 2
    if math.abs(tcy - cy) >= math.abs(tcx - cx) then
        return cx, (tcy < cy) and bo or t
    end
    return (tcx < cx) and l or r, cy
end

-- The link icons' strata: one below the NyxStudio window's (which can
-- change while it stays behind another window), so they never draw over
-- it. Above the pieces in most cases ("HIGH" while the window is in its
-- usual "DIALOG").
local STRATA = { "BACKGROUND", "LOW", "MEDIUM", "HIGH", "DIALOG", "FULLSCREEN", "FULLSCREEN_DIALOG", "TOOLTIP" }
function Snap.IconStrata()
    local w = NS.Window and NS.Window.frame
    local ok, ws = false, nil
    if w and w.GetFrameStrata then ok, ws = pcall(w.GetFrameStrata, w) end
    local at = 5
    if ok then for i, n in ipairs(STRATA) do if n == ws then at = i end end end
    return STRATA[math.max(1, at - 1)]
end

-- Makes (or reuses) icon i.
local function Icon(i)
    local b = Snap.icons[i]
    if b then return b end
    b = CreateFrame("Button", nil, UIParent)
    b:SetSize(18, 18)
    -- Drawn under the NyxStudio window (Snap.IconStrata keeps it there).
    b:SetFrameStrata(Snap.IconStrata())
    b.tex = b:CreateTexture(nil, "OVERLAY")
    b.tex:SetAllPoints()
    pcall(b.tex.SetTexture, b.tex, Snap.LINK_ICON)
    b:SetAlpha(0.7)
    b:SetScript("OnEnter", function(self)
        self:SetAlpha(1)
        self:SetSize(24, 24)
        if GameTooltip then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText("Snapped")
            -- Say when what it is snapped to is hidden right now, so the
            -- icon on an empty spot makes sense.
            local getCfg = self.piece and Snap.frames[self.piece]
            local cfg = type(getCfg) == "function" and getCfg() or nil
            local st = Snap.TargetState(cfg)
            if st then
                local label = AV.AnchorLabel and AV.AnchorLabel(cfg.anchorFrameName) or cfg.anchorFrameName
                GameTooltip:AddLine(("It's snapped to %s, which is %s. It stays in place and follows it when it shows."):format(tostring(label), st == "hidden" and "hidden right now" or "not on screen right now"), 1, 0.82, 0, true)
            end
            GameTooltip:AddLine("Click to unsnap. It stays where it is.", 1, 1, 1, true)
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function(self)
        self:SetAlpha(0.7)
        self:SetSize(18, 18)
        if GameTooltip then GameTooltip:Hide() end
    end)
    b:SetScript("OnClick", function(self)
        if self.piece then Snap.Unsnap(self.piece) end
        if GameTooltip then GameTooltip:Hide() end
    end)
    b:Hide()
    Snap.icons[i] = b
    return b
end

-- Lets go of a snapped piece: it stays where it is, on the screen.
function Snap.Unsnap(frame)
    local getCfg = Snap.frames[frame]
    local cfg = type(getCfg) == "function" and getCfg() or nil
    if not Snap.IsSnapped(cfg) then return false end
    cfg.anchorFrameName = nil
    cfg.snapped = nil
    -- Placed on the screen where it is and saved the tool's way (its
    -- drag-stop script), which is not a drag, so nothing snaps.
    if AV.UI and AV.UI.MoveFrameBy then AV.UI.MoveFrameBy(frame, 0, 0) end
    Snap.RefreshIcons()
    return true
end

-- The grid markers: a small grid drawn in code on the top-right corner of
-- a piece lined up to the grid.
Snap.gridIcons = {}
Snap.GRID_TOLERANCE = 0.6

local function GridIcon(i)
    local b = Snap.gridIcons[i]
    if b then return b end
    b = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    b:SetSize(14, 14)
    b:SetFrameStrata(Snap.IconStrata())
    if b.SetBackdrop then
        b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
        b:SetBackdropColor(0, 0, 0, 0.75)
        b:SetBackdropBorderColor(0.8, 0.8, 0.85, 0.9)
    end
    -- Two lines each way, as on a grid.
    b.lines = {}
    for k = 1, 2 do
        local v = b:CreateTexture(nil, "OVERLAY")
        v:SetColorTexture(0.8, 0.8, 0.85, 0.9)
        v:SetSize(1, 12)
        v:SetPoint("TOPLEFT", b, "TOPLEFT", 1 + k * 4, -1)
        local h = b:CreateTexture(nil, "OVERLAY")
        h:SetColorTexture(0.8, 0.8, 0.85, 0.9)
        h:SetSize(12, 1)
        h:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -(1 + k * 4))
        b.lines[#b.lines + 1] = v
        b.lines[#b.lines + 1] = h
    end
    b:EnableMouse(true)
    b:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Lined up to the grid")
        GameTooltip:AddLine("It sits on the grid's lines but isn't attached to anything. A piece snapped to another piece shows the link icon instead.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    b:Hide()
    Snap.gridIcons[i] = b
    return b
end

-- Returns true when an edge of rect (l, r, b, t) sits on a line of grid.
function Snap.OnGrid(rect, grid)
    if not (rect and rect[1] and grid) then return false end
    local tol = Snap.GRID_TOLERANCE
    for _, e in ipairs({ { rect[1], grid.cx }, { rect[2], grid.cx }, { rect[3], grid.cy }, { rect[4], grid.cy } }) do
        if math.abs(GridLine(e[1], e[2], grid.step) - e[1]) <= tol then return true end
    end
    return false
end

-- Puts a link icon on the seam of every snapped piece while Move mode is
-- on, and hides them otherwise. Pieces lined up to the grid get a grid
-- marker.
function Snap.RefreshIcons()
    local n, ng = 0, 0
    local grid = NS.moveMode and GridNow() or nil
    if NS.moveMode then
        for frame, getCfg in pairs(Snap.frames) do
            local cfg = type(getCfg) == "function" and getCfg() or nil
            if Snap.IsSnapped(cfg) and Visible(frame) then
                local target = AV.ResolveNamedFrame and AV.ResolveNamedFrame(cfg.anchorFrameName)
                local a = { Snap.Rect(frame) }
                local tb = target and { Snap.Rect(target) } or nil
                if a[1] and tb and tb[1] then
                    n = n + 1
                    local b = Icon(n)
                    local x, y = Snap.SeamPoint(a, tb)
                    b:ClearAllPoints()
                    b:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
                    b.piece = frame
                    local strata = Snap.IconStrata()
                    if b:GetFrameStrata() ~= strata then b:SetFrameStrata(strata) end
                    b:SetFrameLevel(100)
                    -- Grey while what it is snapped to is hidden.
                    if Snap.TargetState(cfg) then b.tex:SetVertexColor(0.6, 0.6, 0.65) else b.tex:SetVertexColor(1, 1, 1) end
                    b:Show()
                end
            elseif grid and type(cfg) == "table" and cfg.gridSnap and Visible(frame) then
                local a = { Snap.Rect(frame) }
                if Snap.OnGrid(a, grid) then
                    ng = ng + 1
                    local gi = GridIcon(ng)
                    gi:ClearAllPoints()
                    gi:SetPoint("CENTER", UIParent, "BOTTOMLEFT", a[2] - 2, a[4] - 2)
                    gi.piece = frame
                    local strata = Snap.IconStrata()
                    if gi:GetFrameStrata() ~= strata then gi:SetFrameStrata(strata) end
                    gi:SetFrameLevel(100)
                    gi:Show()
                end
            end
        end
    end
    for i = n + 1, #Snap.icons do
        Snap.icons[i]:Hide()
        Snap.icons[i].piece = nil
    end
    for i = ng + 1, #Snap.gridIcons do
        Snap.gridIcons[i]:Hide()
        Snap.gridIcons[i].piece = nil
    end
    return n, ng
end

-- While Move mode is on the icons follow their pieces.
local iconClock = CreateFrame("Frame")
iconClock:Hide()
iconClock:SetScript("OnUpdate", function(self, elapsed)
    self.wait = (self.wait or 0) - (elapsed or 0)
    if self.wait > 0 then return end
    self.wait = 0.2
    if not Snap.dragging then Snap.RefreshIcons() end
end)
if type(NS.OnMoveModeChanged) == "function" then
    NS:OnMoveModeChanged(function(on)
        if on then iconClock:Show() else iconClock:Hide() end
        Snap.RefreshIcons()
        if not on then EndGuides() end
    end)
end
