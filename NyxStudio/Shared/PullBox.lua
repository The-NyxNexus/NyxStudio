-- NyxStudio/Shared/PullBox.lua
-- Last updated: December 24, 2026 2:45am Pacific
--
-- A box with handles round something being edited: drag inside it to move
-- the thing, pull a side to stretch it, pull a corner to resize it (keeping
-- its shape when asked to). The other side stays put. Used on a preview in
-- the window (Pip Studio's pips and layers) and on screen (Resize on
-- screen, for a layer). Move Mode has its own (Shared/MoveMode.lua).
--
--   local box = AV.NewPullBox(opts)      opts:
--     host()        the frame it is measured from and drawn on
--     rect()        x, y (its middle from host's middle), width, height,
--                   and the angle it is turned to, or nil for no box
--     put(x, y, w, h, drag)   takes the new place; drag.sx and drag.sy say
--                   which handle (both 0 while moving)
--     begin(drag), done(moved)
--     keep()        true when corners keep the shape
--     start(w, h, sx, sy)     the size a resize starts from, when it isn't
--                   the one drawn
--     click(button) a click without a drag
--     min, max      the smallest and largest side (default 8 and 4000)
--     color         { r, g, b } (default gold)
--   box:Fit()       lays it over the thing; false (and hidden) without one
--   box:Hide(), box.frame, box.handles, box.drag

local _, NS = ...
local AV = NS.AV

local HANDLE, SMALL_HANDLE = 10, 7
-- Things thinner than this on screen get smaller handles, set outside.
local SMALL = 44
local EDGE = 1.5
local SIDES = { { -1, 1 }, { 0, 1 }, { 1, 1 }, { -1, 0 }, { 1, 0 }, { -1, -1 }, { 0, -1 }, { 1, -1 } }

-- Returns a box's new middle, width and height after a handle was dragged
-- dx, dy. sx and sy say which handle: -1 left or bottom, 1 right or top,
-- 0 the middle of that side. keep true keeps the shape.
function AV.PullRect(cx, cy, w, h, sx, sy, dx, dy, keep, lo, hi)
    lo, hi = lo or 8, hi or 4000
    local nw, nh = w + sx * dx, h + sy * dy
    if keep then
        local s
        if sx ~= 0 and sy ~= 0 then s = math.max(nw / w, nh / h)
        elseif sx ~= 0 then s = nw / w
        else s = nh / h end
        s = math.max(lo / math.min(w, h), math.min(hi / math.max(w, h), s))
        nw, nh = w * s, h * s
    else
        nw, nh = math.max(lo, math.min(hi, nw)), math.max(lo, math.min(hi, nh))
    end
    return cx + sx * (nw - w) / 2, cy + sy * (nh - h) / 2, nw, nh
end

-- The size of the upright box round a w by h slab turned to angle.
function AV.TurnedBox(w, h, angle)
    if not angle then return w, h end
    local c, s = math.abs(math.cos(angle)), math.abs(math.sin(angle))
    return w * c + h * s, w * s + h * c
end

local function CursorIn(frame)
    local x, y = GetCursorPosition()
    local s = frame:GetEffectiveScale()
    if not s or s <= 0 then s = 1 end
    return x / s, y / s
end

local Box = {}
Box.__index = Box

function AV.NewPullBox(opts)
    local box = setmetatable({ opts = opts, handles = {} }, Box)
    local c = opts.color or (AV.MoveMode and AV.MoveMode.GOLD) or { 1, 0.82, 0.2 }
    local f = CreateFrame("Frame", nil, UIParent)
    box.frame = f
    f:EnableMouse(true)
    f.edges = {}
    for i = 1, 4 do
        f.edges[i] = f:CreateTexture(nil, "OVERLAY")
        f.edges[i]:SetColorTexture(c[1], c[2], c[3], 1)
    end
    f:SetScript("OnMouseDown", function(_, button) if button == "LeftButton" then box:Start(0, 0) end end)
    f:SetScript("OnMouseUp", function(_, button)
        local moved = box:Stop()
        if not moved and opts.click then opts.click(button) end
    end)
    for _, s in ipairs(SIDES) do
        local k = CreateFrame("Frame", nil, f)
        k.sx, k.sy = s[1], s[2]
        k.edge = k:CreateTexture(nil, "ARTWORK")
        k.edge:SetAllPoints(k)
        k.edge:SetColorTexture(0, 0, 0, 1)
        k.tex = k:CreateTexture(nil, "OVERLAY")
        k.tex:SetColorTexture(c[1], c[2], c[3], 1)
        k:EnableMouse(true)
        k:SetScript("OnMouseDown", function(_, button) if button == "LeftButton" then box:Start(k.sx, k.sy) end end)
        k:SetScript("OnMouseUp", function() box:Stop() end)
        k:SetScript("OnEnter", function(self) self.tex:SetColorTexture(1, 1, 1, 1) end)
        k:SetScript("OnLeave", function(self) self.tex:SetColorTexture(c[1], c[2], c[3], 1) end)
        box.handles[#box.handles + 1] = k
    end
    f.handles = box.handles
    f:SetScript("OnUpdate", function()
        if box.drag then
            -- Letting go outside the box still ends the drag.
            if type(IsMouseButtonDown) == "function" and not IsMouseButtonDown("LeftButton") then box:Stop() else box:Step() end
        elseif opts.idle then
            opts.idle()
        end
    end)
    f:Hide()
    return box
end

-- Lays the box over the thing. Returns false when there is none.
function Box:Fit()
    local host = self.opts.host()
    local cx, cy, w, h, angle
    if host then cx, cy, w, h, angle = self.opts.rect() end
    if not cx then
        self:Hide()
        return false
    end
    local f = self.frame
    if self.hostNow ~= host then
        self.hostNow = host
        f:SetParent(host)
    end
    if self.opts.strata then f:SetFrameStrata(self.opts.strata) end
    f:SetFrameLevel(math.min(9000, self.opts.level or (host:GetFrameLevel() or 1) + 60))
    local bw, bh = AV.TurnedBox(w, h, angle)
    f:ClearAllPoints()
    f:SetSize(math.max(1, bw), math.max(1, bh))
    f:SetPoint("CENTER", host, "CENTER", cx, cy)
    -- Handles and edges keep their size on screen whatever host's scale is.
    local k = (UIParent:GetEffectiveScale() or 1) / math.max(0.01, host:GetEffectiveScale() or 1)
    local small = math.min(bw, bh) < SMALL * k
    local size, out = (small and SMALL_HANDLE or HANDLE) * k, small and 3 * k or 0
    local e = EDGE * k
    local E = f.edges
    for i, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
        E[i]:ClearAllPoints()
        if i <= 2 then
            E[i]:SetPoint(side .. "LEFT", f, side .. "LEFT")
            E[i]:SetPoint(side .. "RIGHT", f, side .. "RIGHT")
            E[i]:SetHeight(e)
        else
            E[i]:SetPoint("TOP" .. side, f, "TOP" .. side)
            E[i]:SetPoint("BOTTOM" .. side, f, "BOTTOM" .. side)
            E[i]:SetWidth(e)
        end
    end
    for _, n in ipairs(self.handles) do
        n:SetSize(size, size)
        n:ClearAllPoints()
        n:SetPoint("CENTER", f, "CENTER", n.sx * (bw / 2 + out), n.sy * (bh / 2 + out))
        n.tex:ClearAllPoints()
        n.tex:SetPoint("TOPLEFT", n, "TOPLEFT", k, -k)
        n.tex:SetPoint("BOTTOMRIGHT", n, "BOTTOMRIGHT", -k, k)
        n:SetFrameLevel(f:GetFrameLevel() + 3)
        -- Something turned is resized from the corners only.
        n:SetShown((not angle or (n.sx ~= 0 and n.sy ~= 0)) and not (self.opts.corners and (n.sx == 0 or n.sy == 0)))
    end
    f:Show()
    return true
end

function Box:Hide()
    if self.drag then self:Stop() end
    self.frame:Hide()
end

function Box:Start(sx, sy)
    local cx, cy, w, h, angle = self.opts.rect()
    if not cx then return end
    if (sx ~= 0 or sy ~= 0) and self.opts.start then w, h = self.opts.start(w, h, sx, sy) end
    local mx, my = CursorIn(self.hostNow)
    self.drag = { sx = sx, sy = sy, mx = mx, my = my, cx = cx, cy = cy, w = w, h = h, angle = angle }
    if self.opts.begin then self.opts.begin(self.drag) end
end

function Box:Step()
    local d = self.drag
    if not d then return end
    local mx, my = CursorIn(self.hostNow)
    local dx, dy = mx - d.mx, my - d.my
    if not d.moved and dx == 0 and dy == 0 then return end
    d.moved = true
    d.dx, d.dy = dx, dy
    local lo, hi = self.opts.min, self.opts.max
    if d.sx == 0 and d.sy == 0 then
        self.opts.put(d.cx + dx, d.cy + dy, d.w, d.h, d)
    elseif d.angle then
        local bw, bh = AV.TurnedBox(d.w, d.h, d.angle)
        local nx, ny, nw = AV.PullRect(d.cx, d.cy, bw, bh, d.sx, d.sy, dx, dy, true, lo, hi)
        self.opts.put(nx, ny, d.w * nw / bw, d.h * nw / bw, d)
    else
        local keep = d.sx ~= 0 and d.sy ~= 0 and (not self.opts.keep or self.opts.keep())
        local x, y, w, h = AV.PullRect(d.cx, d.cy, d.w, d.h, d.sx, d.sy, dx, dy, keep, lo, hi)
        self.opts.put(x, y, w, h, d)
    end
    self:Fit()
end

-- Ends a drag. Returns true when it moved anything.
function Box:Stop()
    local d = self.drag
    self.drag = nil
    if d and self.opts.done then self.opts.done(d.moved and true or false) end
    return d ~= nil and d.moved == true
end
