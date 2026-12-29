-- NyxStudio/Shared/MoveMode.lua
-- Last updated: December 29, 2026 12:39am Pacific
--
-- Move Mode: choosing, moving and resizing what NyxStudio shows. The panel is in ObjectsPane.lua, the boxes in
-- UIWidgets.lua (AV.UI.ShowMoverPlate).
--   * Point at a piece: its name and eight handles show. Click it: it is
--     selected, and its handles stay. Drag it to move it, pull a handle to
--     resize it (the far side stays put), press an arrow key to nudge it.
--     Click the same spot again for the piece underneath.
--   * Drag from an empty part of the screen to draw a dashed box:
--     everything it touches is selected together. Ctrl + click adds or
--     takes away one piece. What is selected moves, nudges and hides as
--     one, and can be made a group. Escape, a click on an empty part of
--     the screen, or Clear lets go.
--   * Every kind of piece has its own color, on its outline and in the
--     panel's list. Selected is always gold.
--   * An eye hides a piece while arranging; it always shows in play.
--     Hidden pieces stay hidden after Done and /reload, for 30 minutes
--     after Move Mode was last open (M.HIDE_MINUTES).
--   * A mixed group (AV.MoveMode.MakeGroup) holds pieces of any kind, and
--     whole groups, by key. It only moves and resizes them together: each
--     keeps its own settings and place.
--
-- What a tool gives AV.UI.ShowMoverPlate in opts, for this file:
--   key          a name for the piece that stays the same ("res:3")
--   kind         its kind (M.COLORS)
--   open()       opens its settings
--   size         { get() -> w, h; set(w, h); done(); begin(); keep();
--                corners } in the frame's own units. set clamps to what
--                the piece allows; keep() true always keeps the shape;
--                corners true gives corner handles only
--   nudgeTarget  the frame that moves, when it isn't the box's own frame
--   members()    a group's pieces (their boxes' frames)
--   frames()     the frames that move with a group that has no frame of
--                its own (GroupBox.lua)
--   remove()     deletes it
--   removeText   the question to ask first, for one piece on its own

local ADDON_NAME, NS = ...
NS.AV = NS.AV or {}
local AV = NS.AV

local M = { selected = {}, folded = {} }
AV.MoveMode = M

M.GOLD = { 1, 0.82, 0.2 }
M.COLORS = {
    ["Resource bars"] = { 0.2, 1, 0.8 },
    ["Pip groups"] = { 0.38, 0.68, 1 },
    ["Cast bar"] = { 0.7, 0.48, 1 },
    ["Tracker bars"] = { 1, 0.48, 0.8 },
    ["Buff bars"] = { 0.6, 0.95, 0.4 },
    ["Theme pieces"] = { 1, 0.58, 0.45 },
    ["Groups"] = { 0.9, 0.9, 1 },
}
M.KIND_NAMES = { ["Tracker bars"] = "Abilities", ["Theme pieces"] = "Themes", ["Pip groups"] = "Pips" }

-- Returns the color of a piece's kind.
function M.KindColor(kind)
    return M.COLORS[kind] or M.COLORS["Resource bars"]
end

--------------------------------------------------------------------------
-- What there is
--------------------------------------------------------------------------

local function Opts(f) return f and f.nyxMoverOpts or {} end

-- Returns the frame that moves for a piece (a group's tab moves the
-- group's frame).
local function Target(f) return Opts(f).nudgeTarget or f end
M.Target = Target

-- Returns true while a piece is in Move Mode (hidden ones too).
function M.Listed(f)
    if type(f) ~= "table" or not f.nyxMoverOpts then return false end
    local p = f.nyxMoverPlate
    return f.nyxMoverHidden or f.nyxMoverOff or (p ~= nil and p:IsShown()) or false
end

-- Returns true when a piece can be seen and grabbed.
function M.Usable(f)
    return M.Listed(f) and not f.nyxMoverHidden and not f.nyxMoverOff
end

-- Returns the pieces by key.
function M.ByKey()
    local out = {}
    for f in pairs(AV.UI.movers or {}) do
        local k = M.Listed(f) and Opts(f).key
        if k then out[k] = f end
    end
    return out
end

-- Returns a group's pieces, or nil for a piece that isn't a group.
function M.Members(f)
    local get = Opts(f).members
    if type(get) ~= "function" then return nil end
    local ok, list = pcall(get)
    return ok and type(list) == "table" and list or {}
end

-- Returns piece -> the group it is listed under. A group inside a mixed
-- group has that one as its own.
function M.Parents()
    local up = {}
    for f in pairs(AV.UI.movers or {}) do
        if M.Listed(f) then
            for _, m in ipairs(M.Members(f) or {}) do
                if up[m] == nil or not Opts(f).mixed then up[m] = f end
            end
        end
    end
    return up
end

-- Returns the outermost group a piece is in, or the piece.
function M.TopOf(f, up)
    up = up or M.Parents()
    local n = 0
    while up[f] and n < 8 do f = up[f]; n = n + 1 end
    return f
end

-- Returns the single pieces in f (itself when it isn't a group).
function M.Leaves(f, out)
    out = out or {}
    local list = M.Members(f)
    if not list then out[#out + 1] = f; return out end
    for _, m in ipairs(list) do M.Leaves(m, out) end
    return out
end

-- Returns the frames that move for f.
function M.MovingFrames(f, out)
    out = out or {}
    local get = Opts(f).frames
    if type(get) == "function" then
        for _, x in ipairs(get() or {}) do out[#out + 1] = x end
    else
        out[#out + 1] = Target(f)
    end
    return out
end

-- Takes out the frames that ride on another frame of the list (snapped to
-- it or in its group): they follow by themselves.
function M.Roots(frames)
    local set, out = {}, {}
    for _, f in ipairs(frames) do set[f] = true end
    for f in pairs(set) do
        local rides = false
        local _, rel = f:GetPoint(1)
        if rel and rel ~= UIParent then
            for other in pairs(set) do
                if other ~= f and AV.Snap.DependsOn(rel, other) then rides = true; break end
            end
        end
        if not rides then out[#out + 1] = f end
    end
    return out
end

-- Returns the rect round frames, in the screen's units.
function M.Bounds(frames)
    local l, r, b, t
    for _, f in ipairs(frames) do
        local fl, fr, fb, ft = AV.Snap.Rect(f)
        if fl then
            l = math.min(l or fl, fl); r = math.max(r or fr, fr)
            b = math.min(b or fb, fb); t = math.max(t or ft, ft)
        end
    end
    return l, r, b, t
end

-- Returns the pointer's place in the screen's units.
function M.Cursor()
    local x, y = GetCursorPosition()
    local s = UIParent:GetEffectiveScale() or 1
    return (x or 0) / s, (y or 0) / s
end

local function Inside(f, x, y)
    local l, r, b, t = AV.Snap.Rect(f)
    return l ~= nil and x >= l and x <= r and y >= b and y <= t
end

local function InCombat() return InCombatLockdown ~= nil and InCombatLockdown() and true or false end

--------------------------------------------------------------------------
-- The selection
--------------------------------------------------------------------------

local function Repaint(f) if AV.UI.RepaintMoverPlate then AV.UI.RepaintMoverPlate(f) end end

-- Tells the panel and the handles that something changed.
function M.Changed()
    if AV.ObjectsPane and AV.ObjectsPane.Refresh then AV.ObjectsPane.Refresh() end
    M.PlaceHandles()
end

-- Selects exactly these pieces.
function M.SetSelection(list)
    local old = M.selected
    for _, f in ipairs(old) do f.nyxPicked = nil end
    M.selected = {}
    for _, f in ipairs(list or {}) do
        if not f.nyxPicked then
            f.nyxPicked = true
            M.selected[#M.selected + 1] = f
        end
    end
    for _, f in ipairs(old) do Repaint(f) end
    for _, f in ipairs(M.selected) do Repaint(f) end
    M.Changed()
end

function M.Select(f) M.SetSelection(f and { f } or {}) end
function M.Clear() M.SetSelection({}) end

-- Returns the selected piece when just one is, else nil.
function M.Single() return #M.selected == 1 and M.selected[1] or nil end

-- Adds a piece to the selection, or takes it out. A group and a piece in
-- it are not selected together: the one clicked last wins.
function M.Toggle(f)
    local list, found, up = {}, false, M.Parents()
    local function Within(a, b)
        while a do if a == b then return true end; a = up[a] end
        return false
    end
    for _, s in ipairs(M.selected) do
        if s == f then found = true
        elseif not Within(s, f) and not Within(f, s) then list[#list + 1] = s end
    end
    if not found then list[#list + 1] = f end
    M.SetSelection(list)
end

local STRATA = { WORLD = 0, BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6, FULLSCREEN_DIALOG = 7, TOOLTIP = 8 }

-- Returns the pieces under the pointer, front to back.
function M.UnderCursor()
    local x, y = M.Cursor()
    local out = {}
    for f in pairs(AV.UI.movers or {}) do
        if M.Usable(f) and Inside(f, x, y) then out[#out + 1] = f end
    end
    table.sort(out, function(a, b)
        local sa, sb = STRATA[a:GetFrameStrata()] or 3, STRATA[b:GetFrameStrata()] or 3
        if sa ~= sb then return sa > sb end
        local la, lb = a:GetFrameLevel() or 0, b:GetFrameLevel() or 0
        if la ~= lb then return la > lb end
        return tostring(Opts(a).key) < tostring(Opts(b).key)
    end)
    return out
end

-- Opens a piece's settings. A group with none of its own is selected, so
-- the panel shows what can be done with it.
function M.OpenSettings(f)
    if not f then return end
    M.Select(f)
    if type(Opts(f).open) == "function" then pcall(Opts(f).open) end
end

-- Notes where the button went down: a drag starts a few pixels later, and
-- the piece should stay under the pointer.
function M.NotePress() M.press = { M.Cursor() } end

-- A click on a piece's box, without a drag.
function M.Click(f, button)
    M.press = nil
    local shift = IsShiftKeyDown and IsShiftKeyDown()
    local ctrl = IsControlKeyDown and IsControlKeyDown()
    -- The selected piece keeps the click while the pointer is over it,
    -- though another one may lie on top.
    local one = M.Single()
    local x, y = M.Cursor()
    local mine = one and one ~= f and M.Usable(one) and Inside(one, x, y) and one or f
    if button == "RightButton" then
        if shift then M.SetHidden(mine, true)
        elseif ctrl then M.Reset(mine)
        else M.OpenSettings(mine) end
        return
    end
    if button ~= "LeftButton" then return end
    if ctrl then M.Toggle(f); return end
    if one and mine == one then
        local under = M.UnderCursor()
        for i, u in ipairs(under) do
            if u == one and #under > 1 then M.Select(under[i % #under + 1]); return end
        end
    end
    M.Select(f)
end

--------------------------------------------------------------------------
-- Moving several frames as one
--------------------------------------------------------------------------

local driver = CreateFrame("Frame")
driver:Hide()

local function SnapCfg(f)
    local get = AV.Snap.frames[f]
    return type(get) == "function" and get() or nil
end

-- Puts a frame's bottom-left corner at l, b (the screen's units).
local function PutAt(f, l, b)
    local s = (f:GetEffectiveScale() or 1) / math.max(0.01, UIParent:GetEffectiveScale() or 1)
    f:ClearAllPoints()
    f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l / s, b / s)
end

-- Saves a frame where it is, as its tool saves the end of a drag.
local function Commit(f)
    f.nyxHeld = nil
    local stop = f:GetScript("OnDragStop")
    if type(stop) == "function" then pcall(stop, f) end
end

-- Puts every frame at its place and saves it. Twice, so a piece snapped
-- to one that is saved later is measured from its final place. A group's
-- frame lays its pieces out when it is saved.
local function CommitAll(places)
    for _ = 1, 2 do
        for _, p in ipairs(places) do
            PutAt(p.frame, p.l, p.b)
            Commit(p.frame)
        end
    end
end

-- The frame that stands for everything being dragged: Snap.lua lines it
-- up as it does a piece.
local function DragBox()
    if not M.dragBox then
        M.dragBox = CreateFrame("Frame", nil, UIParent)
        M.dragBox:EnableMouse(false)
    end
    return M.dragBox
end

-- Starts dragging frames as one. lead is the frame whose drag this is.
function M.StartDrag(frames, lead)
    if InCombat() or M.drag then return false end
    local roots = M.Roots(frames)
    local l, r, b, t = M.Bounds(frames)
    if not l or #roots == 0 then return false end
    local places, inSet = {}, {}
    for _, f in ipairs(frames) do inSet[f] = true end
    for _, f in ipairs(roots) do
        local fl, _, fb = AV.Snap.Rect(f)
        if fl then
            places[#places + 1] = { frame = f, l0 = fl, b0 = fb, l = fl, b = fb }
            f.nyxHeld = true
        end
    end
    local box = DragBox()
    box:ClearAllPoints()
    box:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l, b)
    box:SetSize(math.max(1, r - l), math.max(1, t - b))
    -- It never snaps to what moves with it.
    box.nyxSnapSkip = {}
    for f in pairs(AV.Snap.frames) do
        for x in pairs(inSet) do
            if f == x or AV.Snap.DependsOn(f, x) then box.nyxSnapSkip[f] = true; break end
        end
    end
    local cx, cy = M.Cursor()
    if M.press then cx, cy = M.press[1], M.press[2]; M.press = nil end
    M.drag = { places = places, inSet = inSet, lead = lead, box = box, l = l, b = b, cx = cx, cy = cy }
    AV.Snap.Begin(box)
    driver:Show()
    M.PlaceHandles()
    return true
end

local function MoveTo(d, dx, dy)
    for _, p in ipairs(d.places) do
        p.l, p.b = p.l0 + dx, p.b0 + dy
        PutAt(p.frame, p.l, p.b)
    end
    if AV.GroupBox then AV.GroupBox.RefitAll() end
end

-- Follows the pointer, every frame.
function M.StepDrag()
    local d = M.drag
    if not d then return end
    local cx, cy = M.Cursor()
    local dx, dy = math.floor(cx - d.cx + 0.5), math.floor(cy - d.cy + 0.5)
    if dx == d.dx and dy == d.dy then return end
    d.dx, d.dy = dx, dy
    d.box:ClearAllPoints()
    d.box:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", d.l + dx, d.b + dy)
    MoveTo(d, dx, dy)
end

-- Ends the drag. When the whole lot is dropped against another piece or a
-- frame of the game, every piece is attached to that frame, so all of
-- them follow it and keep their places among themselves. Dropped away
-- from everything, they come loose from what they were on.
function M.EndDrag()
    local d = M.drag
    if not d then return false end
    M.StepDrag()
    M.drag = nil
    if not M.resize then driver:Hide() end
    local on = {}
    AV.Snap.Before(d.box, on)
    local l, b = d.box:GetLeft(), d.box:GetBottom()
    if l then MoveTo(d, l - d.l, b - d.b) end
    for _, p in ipairs(d.places) do
        local cfg = SnapCfg(p.frame)
        if not cfg and on.anchorFrameName and type(p.frame.nyxSnapCfg) == "function" then cfg = p.frame.nyxSnapCfg() end
        if cfg then
            cfg.anchorFrameName, cfg.snapped, cfg.gridSnap = on.anchorFrameName, on.snapped, on.gridSnap
            if on.anchorFrameName then cfg.point, cfg.relativePoint = on.point, on.relativePoint end
        end
    end
    CommitAll(d.places)
    if AV.GroupBox then AV.GroupBox.RefitAll() end
    M.Changed()
    return true
end

-- A tool calls this first when one of its frames starts a drag. Returns
-- true when Move Mode moves it (as part of the selection, or because the
-- selected piece lies under it); the tool then does nothing.
function M.TakeDrag(f)
    if not NS.moveMode then return false end
    local piece = f
    -- A piece of a selected group drags the group.
    local whole = piece
    if not piece.nyxPicked then
        local up = M.Parents()
        while whole and not whole.nyxPicked do whole = up[whole] end
    end
    if whole and (#M.selected > 1 or whole ~= piece) then
        local frames = {}
        for _, s in ipairs(M.selected) do M.MovingFrames(s, frames) end
        return M.StartDrag(frames, f)
    end
    local one = M.Single()
    local x, y = M.Cursor()
    if one and one ~= piece and M.Usable(one) and Inside(one, x, y) then
        return M.StartDrag(M.MovingFrames(one), f)
    end
    if one ~= piece then M.Select(piece) end
    if type(Opts(piece).frames) == "function" or Opts(piece).together then
        local frames = Opts(piece).together and Opts(piece).together() or M.MovingFrames(piece)
        if #frames > 0 and (#frames > 1 or not Opts(piece).together) then return M.StartDrag(frames, f) end
    end
    return false
end

-- A tool calls this first when a drag of its frame ends. Returns true
-- when it was Move Mode's.
function M.DropDrag(f)
    if M.drag and M.drag.lead == f then return M.EndDrag() end
    return false
end

-- Moves pieces by dx, dy (the screen's units) and saves them. Snapped
-- pieces stay attached.
function M.MoveBy(list, dx, dy)
    if InCombat() then return end
    local frames, places = {}, {}
    for _, f in ipairs(list) do M.MovingFrames(f, frames) end
    for _, f in ipairs(M.Roots(frames)) do
        local l, _, b = AV.Snap.Rect(f)
        if l then places[#places + 1] = { frame = f, l = l + dx, b = b + dy } end
    end
    CommitAll(places)
    if AV.GroupBox then AV.GroupBox.RefitAll() end
    M.Changed()
end

-- Returns how far the middle of pieces is from the middle of the screen.
function M.FromCenter(list)
    local frames = {}
    for _, f in ipairs(list) do M.MovingFrames(f, frames) end
    local l, r, b, t = M.Bounds(frames)
    local ux, uy = UIParent:GetCenter()
    if not l then return 0, 0 end
    return math.floor((l + r) / 2 - ux + 0.5), math.floor((b + t) / 2 - uy + 0.5)
end

function M.CenterAcross(list) local x = M.FromCenter(list); M.MoveBy(list, -x, 0) end
function M.CenterUpDown(list) local _, y = M.FromCenter(list); M.MoveBy(list, 0, -y) end

-- Lets go of what a piece is snapped to.
function M.Unsnap(f)
    for _, x in ipairs(M.MovingFrames(f)) do AV.Snap.Unsnap(x) end
    M.Changed()
end

-- Returns what a piece is snapped to (its settings), or nil.
function M.SnappedCfg(f)
    local cfg = SnapCfg(Target(f))
    return AV.Snap.IsSnapped(cfg) and cfg or nil
end

-- Puts a piece in the middle of the screen, unsnapped. Asks first for a
-- group.
function M.Reset(f)
    local function Go()
        M.Unsnap(f)
        local x, y = M.FromCenter({ f })
        M.MoveBy({ f }, -x, -y)
    end
    local g = Opts(f).group
    if g and AV.UI.Confirm then
        AV.UI.Confirm("NYXSTUDIO_RESET_GROUP", ("Move %s to the center? Anything snapped to it moves too."):format(g.name or "this group"), "Move", Go)
    else
        Go()
    end
end

--------------------------------------------------------------------------
-- Resizing by the handles
--------------------------------------------------------------------------

-- Returns true while corners keep a piece's shape (Keep shape).
function M.KeepShape()
    local db = NS.GetDB and NS:GetDB()
    return not (db and db.moveKeepShape == false)
end

function M.SetKeepShape(on)
    local db = NS.GetDB and NS:GetDB()
    if db then db.moveKeepShape = on and true or false end
end

-- Returns a size after a handle was pulled dx, dy. sx and sy say which
-- handle: -1 left or bottom, 1 right or top, 0 the middle of a side.
function M.PulledSize(w, h, sx, sy, dx, dy, keep)
    local nw, nh = math.max(1, w + sx * dx), math.max(1, h + sy * dy)
    if not keep then return nw, nh end
    local s
    if sx ~= 0 and sy ~= 0 then s = math.max(nw / w, nh / h)
    elseif sx ~= 0 then s = nw / w
    else s = nh / h end
    return w * s, h * s
end

-- Returns true when f, or everything in it, can be resized.
function M.CanResize(f)
    for _, m in ipairs(M.Leaves(f)) do if Opts(m).size then return true end end
    return false
end

-- Starts pulling handle sx, sy of piece f.
function M.StartResize(f, sx, sy)
    if InCombat() or M.drag or M.resize or not M.CanResize(f) then return false end
    local group = M.Members(f) ~= nil
    local parts = {}
    for _, m in ipairs(M.Leaves(f)) do
        local l, r, b, t = AV.Snap.Rect(m)
        local size = Opts(m).size
        if l then
            if size and size.begin then pcall(size.begin) end
            local w, h = m:GetWidth(), m:GetHeight()
            if size then w, h = size.get() end
            parts[#parts + 1] = { frame = m, size = size, l = l, r = r, b = b, t = t, w = w, h = h }
            m.nyxHeld = true
        end
    end
    local frames = {}
    for _, p in ipairs(parts) do frames[#frames + 1] = p.frame end
    local l, r, b, t = M.Bounds(frames)
    if not l then return false end
    local cx, cy = M.Cursor()
    M.resize = { piece = f, group = group, parts = parts, sx = sx, sy = sy, l = l, r = r, b = b, t = t, cx = cx, cy = cy }
    driver:Show()
    M.PlaceHandles()
    return true
end

-- Sizes everything to where the handle is now. The side opposite the
-- handle stays put, whatever size each piece settles on.
function M.StepResize(force)
    local z = M.resize
    if not z then return end
    local cx, cy = M.Cursor()
    local dx, dy = cx - z.cx, cy - z.cy
    if not force and z.dx and math.abs(dx - z.dx) < 0.5 and math.abs(dy - z.dy) < 0.5 then return end
    z.dx, z.dy = dx, dy
    if math.abs(dx) < 1 and math.abs(dy) < 1 and not z.moved then return end
    z.moved = true
    if z.group then
        local w0, h0 = z.r - z.l, z.t - z.b
        local nw = M.PulledSize(w0, h0, z.sx, z.sy, dx, dy, true)
        local s = math.max(0.2, math.min(5, nw / math.max(1, w0)))
        local ax, ay = z.sx > 0 and z.l or z.r, z.sy > 0 and z.b or z.t
        for _, p in ipairs(z.parts) do
            if p.size then pcall(p.size.set, p.w * s, p.h * s) end
            -- Its edges nearest the far corner go where the shape puts
            -- them, so a piece that reached its limit doesn't drift.
            local l, r, b, t = AV.Snap.Rect(p.frame)
            p.toL = z.sx > 0 and ax + (p.l - ax) * s or ax + (p.r - ax) * s - (r - l)
            p.toB = z.sy > 0 and ay + (p.b - ay) * s or ay + (p.t - ay) * s - (t - b)
            PutAt(p.frame, p.toL, p.toB)
        end
        if AV.GroupBox then AV.GroupBox.RefitAll() end
        return
    end
    local p = z.parts[1]
    local s = (p.frame:GetEffectiveScale() or 1) / math.max(0.01, UIParent:GetEffectiveScale() or 1)
    local keep = (z.sx ~= 0 and z.sy ~= 0 and M.KeepShape()) or (p.size.keep and p.size.keep()) or false
    local nw, nh = M.PulledSize(p.w, p.h, z.sx, z.sy, dx / s, dy / s, keep)
    pcall(p.size.set, nw, nh, z.sx, z.sy)
    local l, r, b, t = AV.Snap.Rect(p.frame)
    if not l then return end
    local w, h = r - l, t - b
    p.toL = z.sx > 0 and p.l or z.sx < 0 and p.r - w or (p.l + p.r - w) / 2
    p.toB = z.sy > 0 and p.b or z.sy < 0 and p.t - h or (p.b + p.t - h) / 2
    PutAt(p.frame, p.toL, p.toB)
end

-- Ends a resize and saves it.
function M.EndResize()
    local z = M.resize
    if not z then return end
    M.StepResize(true)
    M.resize = nil
    if not M.drag then driver:Hide() end
    local places = {}
    for _, p in ipairs(z.parts) do
        p.frame.nyxHeld = nil
        if z.moved and p.toL then
            if p.size and p.size.done then pcall(p.size.done) end
            places[#places + 1] = { frame = p.frame, l = p.toL, b = p.toB }
        end
    end
    CommitAll(places)
    if AV.GroupBox then AV.GroupBox.RefitAll() end
    M.Changed()
end

-- Sets one piece's size to numbers (Exact numbers), keeping its middle.
function M.SetSize(f, w, h)
    local size = Opts(f).size
    if not size or InCombat() then return end
    local l, r, b, t = AV.Snap.Rect(f)
    if size.begin then pcall(size.begin) end
    pcall(size.set, w, h)
    if size.done then pcall(size.done) end
    local nl, nr, nb, nt = AV.Snap.Rect(f)
    if l and nl then CommitAll({ { frame = f, l = (l + r - (nr - nl)) / 2, b = (b + t - (nt - nb)) / 2 } }) end
    M.Changed()
end

driver:SetScript("OnUpdate", function()
    -- Letting go anywhere ends it.
    local down = type(IsMouseButtonDown) ~= "function" or IsMouseButtonDown("LeftButton")
    if M.drag then
        if down then M.StepDrag() else M.EndDrag() end
    end
    if M.resize then
        if down then M.StepResize() else M.EndResize() end
    end
end)

--------------------------------------------------------------------------
-- The handles, and the name over a piece
--------------------------------------------------------------------------

M.HANDLE = 11
local SPOTS = { { -1, 1, "TOPLEFT" }, { 0, 1, "TOP" }, { 1, 1, "TOPRIGHT" }, { -1, 0, "LEFT" }, { 1, 0, "RIGHT" }, { -1, -1, "BOTTOMLEFT" }, { 0, -1, "BOTTOM" }, { 1, -1, "BOTTOMRIGHT" } }
M.SIZE_CURSOR = "Interface\\CURSOR\\UI-Cursor-SizeRight"

-- Builds a set of handles: one for the selected piece, one for the piece
-- under the pointer.
local function HandleSet()
    local o = CreateFrame("Frame", nil, UIParent)
    o:SetFrameStrata("HIGH")
    o:SetFrameLevel(600)
    o:EnableMouse(false)
    o.handles = {}
    for _, s in ipairs(SPOTS) do
        local k = CreateFrame("Button", nil, o)
        k.sx, k.sy = s[1], s[2]
        k:SetSize(M.HANDLE, M.HANDLE)
        k.spot = s[3]
        k:SetPoint("CENTER", o, s[3], 0, 0)
        k:SetFrameLevel(610)
        k.edge = k:CreateTexture(nil, "ARTWORK")
        k.edge:SetAllPoints(k)
        k.edge:SetColorTexture(0, 0, 0, 1)
        k.tex = k:CreateTexture(nil, "OVERLAY")
        k.tex:SetPoint("TOPLEFT", k, "TOPLEFT", 1, -1)
        k.tex:SetPoint("BOTTOMRIGHT", k, "BOTTOMRIGHT", -1, 1)
        k:EnableMouse(true)
        k:SetScript("OnMouseDown", function(self, button)
            if button ~= "LeftButton" or not o.piece then return end
            if M.Single() ~= o.piece then M.Select(o.piece) end
            M.StartResize(o.piece, self.sx, self.sy)
        end)
        k:SetScript("OnMouseUp", function() M.EndResize() end)
        k:SetScript("OnEnter", function(self)
            self.tex:SetColorTexture(1, 1, 1, 1)
            if type(SetCursor) == "function" then pcall(SetCursor, M.SIZE_CURSOR) end
        end)
        k:SetScript("OnLeave", function(self)
            local c = o.color or M.GOLD
            self.tex:SetColorTexture(c[1], c[2], c[3], 1)
            if type(ResetCursor) == "function" then pcall(ResetCursor) end
        end)
        o.handles[#o.handles + 1] = k
    end
    o.tag = CreateFrame("Frame", nil, o, "BackdropTemplate")
    o.tag:SetHeight(18)
    o.tag:EnableMouse(false)
    o.tag:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    o.tag:SetBackdropColor(0.04, 0.04, 0.05, 0.95)
    o.tag.text = o.tag:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    o.tag.text:SetPoint("CENTER")
    o.tag.text:SetWordWrap(false)
    o:Hide()
    return o
end

-- The words on a piece's tag: its name, or its size while it is pulled.
local function TagText(f)
    local name = AV.ObjectsPane and AV.ObjectsPane.ShortName(f) or f.nyxMoverLabel or ""
    -- While it is dragged: what it attaches to when it is dropped.
    local on = AV.Snap.WouldAttach()
    if on then return name .. "  attaches to " .. on end
    local z = M.resize
    if z and z.piece == f and not z.group then
        local size = Opts(f).size
        if size.text then return name .. "  " .. size.text() end
        local w, h = size.get()
        return ("%s  %d x %d"):format(name, math.floor(w + 0.5), math.floor(h + 0.5))
    end
    return name
end

-- Lays a handle set over piece f in color c.
local function Lay(o, f, c)
    if not f or not M.Usable(f) then o.piece = nil; o:Hide(); return end
    local over = Target(f)
    if o.piece ~= f or o.over ~= over then
        o:ClearAllPoints()
        o:SetAllPoints(over)
    end
    o.piece, o.over, o.color = f, over, c
    local l, r, b, t = AV.Snap.Rect(over)
    local w, h = l and r - l or 0, l and t - b or 0
    local size, group = Opts(f).size, M.Members(f) ~= nil
    local can = M.CanResize(f) and not M.drag
    local corners = group or (size and size.corners)
    -- On a piece thinner than a handle, opposite handles step outward, so
    -- they sit beside each other and not on top of each other.
    local ox = math.max(0, (M.HANDLE + 2 - w) / 2)
    local oy = math.max(0, (M.HANDLE + 2 - h) / 2)
    for _, k in ipairs(o.handles) do
        k:SetPoint("CENTER", o, k.spot, k.sx * ox, k.sy * oy)
        local corner = k.sx ~= 0 and k.sy ~= 0
        local show = can
        if corners then show = can and corner
        elseif corner then
            -- Thin pieces have room for the sides' handles only.
            show = can and h >= 26 and w >= 26
        end
        k:SetShown(show and true or false)
        if not (k.IsMouseOver and k:IsMouseOver()) then k.tex:SetColorTexture(c[1], c[2], c[3], 1) end
    end
    -- A group's name is on its tab already.
    local tab = Opts(f).nudgeTarget ~= nil
    o.tag:SetShown(not tab)
    if not tab then
        o.tag.text:SetText(TagText(f))
        o.tag.text:SetTextColor(c[1], c[2], c[3])
        o.tag:SetBackdropBorderColor(c[1], c[2], c[3], 1)
        o.tag:SetWidth(math.max(24, (o.tag.text:GetStringWidth() or 20) + 14))
        o.tag:ClearAllPoints()
        -- In a group the left end is under the group's name tab.
        if M.Parents()[f] then o.tag:SetPoint("BOTTOMRIGHT", o, "TOPRIGHT", 0, 8)
        elseif t and t > UIParent:GetHeight() - 30 then o.tag:SetPoint("TOPLEFT", o, "BOTTOMLEFT", 0, -8)
        else o.tag:SetPoint("BOTTOMLEFT", o, "TOPLEFT", 0, 8) end
    end
    o:Show()
end

-- Puts the handles on the selected piece and on the one under the
-- pointer.
function M.PlaceHandles()
    if not NS.moveMode then
        if M.selHandles then M.selHandles.piece = nil; M.selHandles:Hide() end
        if M.hotHandles then M.hotHandles.piece = nil; M.hotHandles:Hide() end
        return
    end
    M.selHandles = M.selHandles or HandleSet()
    M.hotHandles = M.hotHandles or HandleSet()
    local one = M.Single()
    Lay(M.selHandles, one, M.GOLD)
    local hot = M.hot
    if hot == one or M.drag or M.resize or M.marquee then hot = nil end
    -- Not on a piece whose group is selected: dragging it drags the group.
    if hot then
        local up, a = M.Parents(), hot
        while a do if a.nyxPicked then hot = nil; break end; a = up[a] end
    end
    Lay(M.hotHandles, hot, hot and M.KindColor(Opts(hot).kind))
end

-- The pointer is over a piece's box (or left it).
function M.Hover(f)
    M.hot = f
    M.PlaceHandles()
end

--------------------------------------------------------------------------
-- The selection box
-- A frame over the whole screen, behind every piece, takes the left
-- button on empty parts of the screen; the right button still turns the
-- camera. Select in the panel puts it in front of the pieces, to draw a
-- box that starts on top of one.
--------------------------------------------------------------------------

M.DASH = "Interface\\AddOns\\NyxStudio\\Media\\Icons\\NyxDash"

local function Catcher()
    if M.catcher then return M.catcher end
    local c = CreateFrame("Button", "NyxStudioMoveCatcher", UIParent)
    c:SetAllPoints(UIParent)
    c:EnableMouse(true)
    pcall(c.SetPassThroughButtons, c, "RightButton", "MiddleButton", "Button4", "Button5")
    c:SetScript("OnMouseDown", function(_, button) if button == "LeftButton" then M.StartBox() end end)
    c:SetScript("OnMouseUp", function(_, button) if button == "LeftButton" then M.EndBox() end end)
    c:SetScript("OnUpdate", function() if M.marquee then M.StepBox() end end)
    c:Hide()
    -- The dashed box.
    local m = CreateFrame("Frame", nil, UIParent)
    m:SetFrameStrata("HIGH")
    m:SetFrameLevel(950)
    m:EnableMouse(false)
    m.fill = m:CreateTexture(nil, "BACKGROUND")
    m.fill:SetAllPoints(m)
    local g = M.GOLD
    m.fill:SetColorTexture(g[1], g[2], g[3], 0.08)
    for i, e in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
        local t = m:CreateTexture(nil, "OVERLAY")
        local across = i <= 2
        pcall(t.SetTexture, t, M.DASH .. (across and "H" or "V"), "REPEAT", "REPEAT")
        if across then pcall(t.SetHorizTile, t, true); t:SetHeight(2) else pcall(t.SetVertTile, t, true); t:SetWidth(2) end
        t:SetVertexColor(g[1], g[2], g[3], 1)
        t:SetPoint(e[1]); t:SetPoint(e[2])
    end
    m:Hide()
    c.box = m
    M.catcher = c
    return c
end

-- Puts the catcher behind the pieces, or in front while Select is on.
function M.PlaceCatcher()
    local c = Catcher()
    if NS.moveMode and not InCombat() then
        if M.selectMode then
            c:SetFrameStrata("HIGH"); c:SetFrameLevel(900)
        else
            c:SetFrameStrata("BACKGROUND")
            c:SetFrameLevel(0)
        end
        c:Show()
    else
        c:Hide()
    end
end

function M.SetSelectMode(on)
    M.selectMode = on and true or nil
    M.PlaceCatcher()
    M.Changed()
end

function M.StartBox()
    local x, y = M.Cursor()
    local add = IsControlKeyDown and IsControlKeyDown()
    M.marquee = { x = x, y = y, before = add and M.selected or {} }
    M.PlaceHandles()
end

-- Returns the whole pieces and groups a box touches.
function M.Touched(l, r, b, t)
    local up, out, seen = M.Parents(), {}, {}
    for f in pairs(AV.UI.movers or {}) do
        if M.Usable(f) and not M.Members(f) then
            local fl, fr, fb, ft = AV.Snap.Rect(f)
            if fl and fl <= r and fr >= l and fb <= t and ft >= b then
                local top = M.TopOf(f, up)
                if not seen[top] then seen[top] = true; out[#out + 1] = top end
            end
        end
    end
    table.sort(out, function(a, c) return tostring(Opts(a).key) < tostring(Opts(c).key) end)
    return out
end

function M.StepBox()
    local q = M.marquee
    if not q then return end
    if type(IsMouseButtonDown) == "function" and not IsMouseButtonDown("LeftButton") then M.EndBox(); return end
    local x, y = M.Cursor()
    if x == q.lx and y == q.ly then return end
    q.lx, q.ly = x, y
    local l, r, b, t = math.min(x, q.x), math.max(x, q.x), math.min(y, q.y), math.max(y, q.y)
    if not q.moved and r - l < 4 and t - b < 4 then return end
    q.moved = true
    local box = Catcher().box
    box:ClearAllPoints()
    box:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l, b)
    box:SetSize(math.max(2, r - l), math.max(2, t - b))
    box:Show()
    -- Pieces turn gold as the box reaches them.
    local list = M.Touched(l, r, b, t)
    for _, f in ipairs(q.before) do list[#list + 1] = f end
    local same = #list == #M.selected
    if same then for _, f in ipairs(list) do if not f.nyxPicked then same = false end end end
    if not same then M.SetSelection(list) end
end

function M.EndBox()
    local q = M.marquee
    if not q then return end
    M.marquee = nil
    Catcher().box:Hide()
    -- A plain click on an empty part of the screen lets go.
    if not q.moved and #q.before == 0 then M.Clear() end
    if M.selectMode then M.SetSelectMode(false) end
    M.Changed()
end

--------------------------------------------------------------------------
-- The keyboard: arrows nudge (10 with Shift), Escape lets go
--------------------------------------------------------------------------

local ARROWS = { LEFT = { -1, 0 }, RIGHT = { 1, 0 }, UP = { 0, 1 }, DOWN = { 0, -1 } }
local keys

local function Nudge(k)
    local step = IsShiftKeyDown and IsShiftKeyDown() and 10 or 1
    M.MoveBy(M.selected, k[1] * step, k[2] * step)
end

local function Keys()
    if keys then return keys end
    keys = CreateFrame("Frame", "NyxStudioMoveKeys", UIParent)
    keys:SetScript("OnKeyDown", function(self, key)
        if InCombat() then return end
        local k = ARROWS[key]
        local take = #M.selected > 0 and (k ~= nil or key == "ESCAPE")
        pcall(self.SetPropagateKeyboardInput, self, not take)
        if not take then return end
        if k then
            Nudge(k)
            self.held, self.wait = k, 0.35
        else
            M.Clear()
        end
    end)
    keys:SetScript("OnKeyUp", function(self) self.held = nil end)
    -- An arrow held down keeps going.
    keys:SetScript("OnUpdate", function(self, elapsed)
        if not self.held then return end
        self.wait = self.wait - (elapsed or 0)
        if self.wait <= 0 then self.wait = 0.05; Nudge(self.held) end
    end)
    keys:Hide()
    return keys
end

local function PlaceKeys()
    local k = Keys()
    local on = NS.moveMode and not InCombat()
    k.held = nil
    k:SetShown(on and true or false)
    pcall(k.EnableKeyboard, k, on and true or false)
end

--------------------------------------------------------------------------
-- Hidden while arranging (the eyes)
-- Kept for the character (NyxStudioDB.moveHidden), so closing Move Mode,
-- or a /reload, doesn't bring them back. They come back by themselves
-- once Move Mode has been closed for M.HIDE_MINUTES, so a piece hidden
-- and forgotten isn't still missing the next time.
--------------------------------------------------------------------------

local function CharKey()
    local name = type(UnitName) == "function" and UnitName("player") or "Unknown"
    local realm = type(GetRealmName) == "function" and GetRealmName() or ""
    return tostring(name) .. "-" .. tostring(realm)
end

-- Returns one of this character's Move Mode tables (made when missing).
local function CharTable(which)
    local db = NS.GetDB and NS:GetDB()
    if type(db) ~= "table" then return {} end
    if type(db[which]) ~= "table" then db[which] = {} end
    local key = CharKey()
    if type(db[which][key]) ~= "table" then db[which][key] = {} end
    return db[which][key]
end

M.HIDE_MINUTES = 30

local function Now() return type(time) == "function" and time() or 0 end

-- Opens every eye when Move Mode has been closed too long.
local function ForgetHidden()
    local hidden, at = CharTable("moveHidden"), CharTable("moveHiddenAt")
    if at.t and Now() - at.t > M.HIDE_MINUTES * 60 then
        for k in pairs(hidden) do hidden[k] = nil end
    end
    at.t = Now()
end

-- Returns true when a piece's eye is shut.
function M.IsHidden(f)
    local k = Opts(f).key
    if not k or CharTable("moveHidden")[k] ~= true then return false end
    -- The tools show their boxes before Move Mode's listeners run, so the
    -- time is checked here too.
    local at = CharTable("moveHiddenAt").t
    return NS.moveMode == true or not at or Now() - at <= M.HIDE_MINUTES * 60
end

-- Hides a piece while arranging, or shows it. A group takes its pieces
-- with it.
function M.SetHidden(f, on)
    local hidden = CharTable("moveHidden")
    local function Set(x)
        local k = Opts(x).key
        if k then hidden[k] = on and true or nil end
        for _, m in ipairs(M.Members(x) or {}) do Set(m) end
        AV.UI.ShowMoverPlate(x, true, x.nyxMoverLabel, x.nyxMoverOpts)
        if x.nyxMoverEdge then x.nyxMoverEdge:SetShown(not on) end
    end
    Set(f)
    M.Changed()
end

-- Opens every eye.
function M.ShowAll()
    local by = M.ByKey()
    for k in pairs(CharTable("moveHidden")) do
        if by[k] then M.SetHidden(by[k], false) end
    end
    local hidden = CharTable("moveHidden")
    for k in pairs(hidden) do hidden[k] = nil end
    M.Changed()
end

function M.AnyHidden() return next(CharTable("moveHidden")) ~= nil end

--------------------------------------------------------------------------
-- Mixed groups
-- NyxStudioDB.moveGroups[character][id] = { id, name, keys = { ... } }
--------------------------------------------------------------------------

local function MixedKey(id) return "mix:" .. tostring(id) end

function M.Groups() return CharTable("moveGroups") end

-- Draws (or takes away) the box round each mixed group.
function M.RefreshGroups()
    local seen = {}
    if NS.moveMode and AV.GroupBox then
        local by = M.ByKey()
        for id, g in pairs(M.Groups()) do
            local members, frames = {}, {}
            for _, k in ipairs(g.keys or {}) do
                local f = by[k]
                if f and not f.nyxMoverOff or f and f.nyxMoverHidden then
                    members[#members + 1] = f
                    if not f.nyxMoverHidden then M.MovingFrames(f, frames) end
                end
            end
            if #members > 0 then
                local boxKey = "mixed:" .. tostring(id)
                seen[boxKey] = true
                AV.GroupBox.Show(boxKey, {
                    label = g.name, frames = frames, kind = "Groups", key = MixedKey(id), mixed = true,
                    members = members,
                    rename = function(name) g.name = name; M.RefreshGroups() end,
                    ungroup = function() M.Ungroup(id) end,
                })
            end
        end
    end
    if AV.GroupBox then
        for key in pairs(AV.GroupBox.boxes) do
            if key:sub(1, 6) == "mixed:" and not seen[key] then AV.GroupBox.Show(key, nil) end
        end
    end
end

function M.Ungroup(id)
    M.Groups()[id] = nil
    M.Clear()
    M.RefreshGroups()
    M.Changed()
end

-- Makes one group of the selected pieces. Pieces of one tool get that
-- tool's own group (with its Layer and Visibility); anything else, a
-- mixed one. With one mixed group selected, the rest join it.
function M.MakeGroup()
    local list = M.selected
    if #list < 2 then return end
    local ids, tools, ntools, joined = {}, {}, 0, nil
    local keys = {}
    for _, f in ipairs(list) do
        local key = tostring(Opts(f).key or "")
        local tool, id = key:match("^(%a+):(%-?%d+)$")
        if tool == "mix" then joined = joined or tonumber(id) end
        if tool == "trk" or tool == "buff" then ids[#ids + 1] = { kind = tool == "trk" and "T" or "B", id = tonumber(id) }; tool = "cd"
        elseif tool == "res" or tool == "thm" then ids[#ids + 1] = tonumber(id)
        else tool = "other" end
        if not tools[tool] then tools[tool] = true; ntools = ntools + 1 end
        keys[#keys + 1] = Opts(f).key
    end
    M.Clear()
    if ntools == 1 and not tools.other then
        if tools.cd then NS:Module("cooldowns").Groups.New("Group", ids)
        else
            local h = AV.GroupPick.kinds[tools.res and "resources" or "themes"]
            if h then pcall(h.create, ids) end
        end
        M.RefreshGroups()
        M.Changed()
        return
    end
    local all = M.Groups()
    local g = joined and all[joined]
    if not g then
        local id, names = 1, {}
        while all[id] do id = id + 1 end
        for _, o in pairs(all) do names[o.name] = true end
        local n = 1
        while names["Group " .. n] do n = n + 1 end
        g = { id = id, name = "Group " .. n, keys = {} }
        all[id] = g
    end
    local has = {}
    for _, k in ipairs(g.keys) do has[k] = true end
    -- A piece is in one mixed group at a time; one mixed group put into
    -- another hands its pieces over.
    local function Take(k)
        if k == MixedKey(g.id) then return end
        local other = tonumber(k:match("^mix:(%d+)$"))
        if other and all[other] then
            local from = all[other].keys
            all[other] = nil
            for _, x in ipairs(from) do Take(x) end
            return
        end
        for id, o in pairs(all) do
            if o ~= g then
                for i = #o.keys, 1, -1 do if o.keys[i] == k then table.remove(o.keys, i) end end
                if #o.keys == 0 then all[id] = nil end
            end
        end
        if not has[k] then has[k] = true; g.keys[#g.keys + 1] = k end
    end
    for _, k in ipairs(keys) do Take(k) end
    M.RefreshGroups()
    M.Select(M.ByKey()[MixedKey(g.id)])
end

-- Returns how many of the selected pieces can be deleted here (0 when any
-- can't be).
function M.Deletable()
    for _, f in ipairs(M.selected) do if type(Opts(f).remove) ~= "function" then return 0 end end
    return #M.selected
end

-- Deletes what is selected, after asking.
function M.DeleteSelected()
    local n = M.Deletable()
    if n == 0 then return end
    local list = M.selected
    AV.UI.Confirm("NYXSTUDIO_DELETE_PICKED", n == 1 and Opts(list[1]).removeText or ("Delete %s? This can't be undone."):format(n == 1 and "it" or ("these %d things"):format(n)), "Delete", function()
        M.Clear()
        for _, f in ipairs(list) do pcall(Opts(f).remove) end
        M.RefreshGroups()
        M.Changed()
    end)
end

--------------------------------------------------------------------------
-- On, off and combat
--------------------------------------------------------------------------

local clock = CreateFrame("Frame")
clock:Hide()
clock:SetScript("OnUpdate", function(self, elapsed)
    -- The pointer left the piece and its handles.
    if M.hot and not (M.drag or M.resize) then
        local over = M.hot.IsMouseOver and M.hot:IsMouseOver()
        if not over and M.hotHandles and M.hotHandles:IsShown() then
            for _, k in ipairs(M.hotHandles.handles) do
                if k:IsShown() and k:IsMouseOver() then over = true end
            end
        end
        if not over then M.Hover(nil) end
    end
    if M.resize or AV.Snap.dragging then M.PlaceHandles() end
    self.wait = (self.wait or 0) - (elapsed or 0)
    if self.wait > 0 then return end
    self.wait = 0.5
    CharTable("moveHiddenAt").t = Now()
    if not (M.drag or M.resize or M.marquee) then
        -- Buff bars and pieces that came or went.
        for i = #M.selected, 1, -1 do
            if not M.Listed(M.selected[i]) then
                M.selected[i].nyxPicked = nil
                table.remove(M.selected, i)
            end
        end
        M.RefreshGroups()
        M.PlaceHandles()
    end
end)

if type(NS.OnMoveModeChanged) == "function" then
    NS:OnMoveModeChanged(function(on)
        if M.drag then M.EndDrag() end
        if M.resize then M.EndResize() end
        ForgetHidden()
        M.marquee, M.selectMode, M.hot = nil, nil, nil
        if M.catcher then M.catcher.box:Hide() end
        if not on then M.SetSelection({}) end
        clock:SetShown(on and true or false)
        M.PlaceCatcher()
        PlaceKeys()
        M.RefreshGroups()
        M.PlaceHandles()
    end)
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent", function(_, event)
    if not NS.moveMode then return end
    if event == "PLAYER_REGEN_DISABLED" then
        -- Before the game locks frames: end what is going on, and give the
        -- keyboard and the screen back.
        if M.drag then M.EndDrag() end
        if M.resize then M.EndResize() end
        M.marquee = nil
        if M.catcher then M.catcher.box:Hide(); M.catcher:Hide() end
        if keys then keys.held = nil; pcall(keys.EnableKeyboard, keys, false); keys:Hide() end
    else
        M.PlaceCatcher()
        PlaceKeys()
    end
end)
