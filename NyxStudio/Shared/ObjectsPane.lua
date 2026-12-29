-- NyxStudio/Shared/ObjectsPane.lua
-- Last updated: December 24, 2026 2:24am Pacific
--
-- The Move Mode panel (one panel since December 24, 2026; it was a panel,
-- an Objects pane, a Nudge window and tips). From the top:
--   * Move Mode, ? (the mouse and keys) and Done.
--   * Snap to pieces, Snap to grid, Grid and its size, Keep shape (corner
--     handles keep a piece's shape) and Select (draw a box that starts on
--     top of a piece).
--   * What is selected. One piece: its name, Hide, Center, Reset,
--     Settings, and Exact numbers when opened. Several: "Currently
--     selected" and their names in gold, with Group, Hide, Delete, Clear.
--   * The list of everything that can be moved, under its tool and in its
--     tool's color, a group with its pieces under it. Click selects,
--     Ctrl + click adds, right-click opens the settings, double-click
--     renames, the eye hides a piece while arranging. A piece that is
--     turned off, or not for this spec, is dimmed.
-- Drag the panel by any empty part. The selecting and moving itself is in
-- Shared/MoveMode.lua.

local ADDON_NAME, NS = ...
NS.AV = NS.AV or {}
local AV = NS.AV
local M = AV.MoveMode

local Pane = { folded = {}, search = "" }
AV.ObjectsPane = Pane

Pane.WIDTH = 300
Pane.ROW_H = 18
Pane.ROWS = 14
-- How many selected pieces are named before "and N more".
Pane.PICKED_ROWS = 8
Pane.EYE = "groupfinder-eye-single"
-- The order tools are listed in; others follow by name.
Pane.KIND_ORDER = { "Groups", "Resource bars", "Pip groups", "Cast bar", "Tracker bars", "Buff bars", "Theme pieces" }

--------------------------------------------------------------------------
-- What is listed
--------------------------------------------------------------------------

local Listed = M.Listed

-- Returns a row's name: what its box says.
local function NameOf(f)
    local p = f.nyxMoverPlate
    local name = (p and p.label and p.label:GetText()) or f.nyxMoverLabel or ""
    if name == "" then name = f.nyxMoverLabel or "Piece" end
    return name
end
Pane.NameOf = NameOf

-- Returns whether a piece is on (true), off (false) or has no eye (nil).
local function ShownState(f)
    local s = f.nyxMoverOpts and f.nyxMoverOpts.shown
    if not (s and type(s.get) == "function") then return nil end
    local ok, v = pcall(s.get)
    return ok and v ~= false
end
Pane.ShownState = ShownState

-- Returns the short name of a piece: no "Group: ", and under a group
-- without what all its pieces' names start with ("Devastation Evoker: ").
function Pane.ShortName(f, prefix)
    local name = NameOf(f):gsub("^Group: ", "")
    if prefix and prefix ~= "" and name:sub(1, #prefix) == prefix and #name > #prefix then name = name:sub(#prefix + 1) end
    return name
end

-- Returns what every name starts with, up to a colon, or nil.
local function SharedStart(frames)
    local start
    if #frames < 2 then return nil end
    for _, f in ipairs(frames) do
        local s = NameOf(f):match("^(.-:%s)")
        if not s or s == "Group: " or (start and s ~= start) then return nil end
        start = s
    end
    return start
end

local function ByName(a, b) return Pane.ShortName(a.frame or a):lower() < Pane.ShortName(b.frame or b):lower() end

-- Builds the list: { kind = name, items = { { frame, members = {...} } } },
-- in the tools' order. A group's pieces are listed under it only; members
-- are entries too, so a group in a group has its own.
function Pane.Collect()
    local up = M.Parents()
    local function Entry(f, depth)
        local e = { frame = f }
        local list = depth < 5 and M.Members(f)
        if list then
            e.members = {}
            for _, m in ipairs(list) do
                if up[m] == f and Listed(m) then e.members[#e.members + 1] = Entry(m, depth + 1) end
            end
            table.sort(e.members, ByName)
        end
        return e
    end
    local byKind = {}
    for f in pairs(AV.UI.movers or {}) do
        if Listed(f) and not up[f] then
            local kind = f.nyxMoverOpts.kind or "Other"
            byKind[kind] = byKind[kind] or {}
            table.insert(byKind[kind], Entry(f, 0))
        end
    end
    local out, seen = {}, {}
    local function Add(kind)
        local items = byKind[kind]
        if not items or seen[kind] then return end
        seen[kind] = true
        table.sort(items, function(a, b)
            if (a.members ~= nil) ~= (b.members ~= nil) then return a.members ~= nil end
            return ByName(a, b)
        end)
        out[#out + 1] = { kind = kind, items = items }
    end
    for _, k in ipairs(Pane.KIND_ORDER) do Add(k) end
    local rest = {}
    for k in pairs(byKind) do if not seen[k] then rest[#rest + 1] = k end end
    table.sort(rest)
    for _, k in ipairs(rest) do Add(k) end
    return out
end

-- Returns true when a name matches the search text.
local function Matches(name)
    local q = Pane.search or ""
    if q == "" then return true end
    return name:lower():find(q:lower(), 1, true) ~= nil
end

-- Flattens the list into the rows shown, after folding and search: each
-- { type = "kind" | "group" | "piece", frame, kind, depth, count, prefix }.
function Pane.Rows()
    local rows = {}
    local searching = (Pane.search or "") ~= ""
    -- Adds an entry's rows to body. Returns true when it, or something in
    -- it, is found.
    local function AddEntry(e, depth, prefix, body)
        local mine = Matches(NameOf(e.frame))
        if not e.members then
            if mine then body[#body + 1] = { type = "piece", frame = e.frame, depth = depth, prefix = prefix } end
            return mine
        end
        local kids, frames = {}, {}
        for _, m in ipairs(e.members) do frames[#frames + 1] = m.frame end
        local start = SharedStart(frames)
        local found = false
        for _, m in ipairs(e.members) do if AddEntry(m, depth + 1, start, kids) then found = true end end
        if not (mine or found) then return false end
        body[#body + 1] = { type = "group", frame = e.frame, depth = depth, count = #e.members, prefix = prefix }
        if searching or not Pane.folded[e.frame] then
            for _, r in ipairs(kids) do body[#body + 1] = r end
        end
        return true
    end
    for _, k in ipairs(Pane.Collect()) do
        local body = {}
        for _, it in ipairs(k.items) do AddEntry(it, 1, nil, body) end
        if #body > 0 then
            rows[#rows + 1] = { type = "kind", kind = k.kind, depth = 0, count = #k.items }
            if searching or not Pane.folded[k.kind] then
                for _, r in ipairs(body) do rows[#rows + 1] = r end
            end
        end
    end
    return rows
end

-- Returns why a row is dimmed, or nil.
function Pane.DimReason(f)
    if f.nyxMoverHidden then return "Hidden while you arrange. It still shows in play. Click its eye to bring it back." end
    if ShownState(f) == false then return "Turned off: it doesn't show in play. Select it, then Turn on." end
    local ld = f.nyxMoverOpts and f.nyxMoverOpts.loaded
    if type(ld) == "function" then
        local ok, v = pcall(ld)
        if ok and v == false then return "Not for this spec (its Visibility). Switch to its spec to place it." end
    end
    return nil
end

-- Turns one piece on or off in play (Shown on its page).
function Pane.SetShown(f, on)
    local s = f and f.nyxMoverOpts and f.nyxMoverOpts.shown
    if not (s and type(s.set) == "function") then return end
    pcall(s.set, on and true or false)
    if NS.moveMode then AV.UI.ShowMoverPlate(f, true, f.nyxMoverLabel, f.nyxMoverOpts) end
    M.Changed()
end

-- Renames a row's piece, where its tool allows it.
function Pane.Rename(f, name)
    local r = f and f.nyxMoverOpts and f.nyxMoverOpts.rename
    name = (name or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if type(r) ~= "function" or name == "" then return false end
    local ok, label = pcall(r, name)
    -- Its box shows the new name (a group's with "Group: ").
    if ok then AV.UI.ShowMoverPlate(f, true, type(label) == "string" and label or name, f.nyxMoverOpts) end
    M.Changed()
    return ok
end

--------------------------------------------------------------------------
-- The panel
--------------------------------------------------------------------------

local panel

local function Saved()
    local db = _G.NyxStudioDB
    if type(db) ~= "table" then return {} end
    if type(db.objectsPane) ~= "table" then db.objectsPane = {} end
    return db.objectsPane
end

-- Shows a short tip beside the panel.
local function Tip(owner, title, ...)
    if not GameTooltip then return end
    GameTooltip:SetOwner(owner, "ANCHOR_NONE")
    GameTooltip:ClearAllPoints()
    GameTooltip:SetPoint("TOPRIGHT", panel, "TOPLEFT", -6, 0)
    GameTooltip:SetText(title)
    for _, line in ipairs({ ... }) do GameTooltip:AddLine(line, 1, 1, 1, true) end
    GameTooltip:Show()
end

-- Builds one row: the list's, or a selected piece's.
local function NewRow(parent, i)
    local r = CreateFrame("Button", nil, parent)
    r:SetHeight(Pane.ROW_H)
    r:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -(i - 1) * Pane.ROW_H)
    r:SetPoint("RIGHT", parent, "RIGHT", 0, 0)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r.hl = r:CreateTexture(nil, "BACKGROUND")
    r.hl:SetAllPoints(r)
    r.hl:SetColorTexture(1, 1, 1, 0.07)
    r.hl:Hide()
    r.sel = r:CreateTexture(nil, "BACKGROUND", nil, 1)
    r.sel:SetAllPoints(r)
    r.sel:SetColorTexture(M.GOLD[1], M.GOLD[2], M.GOLD[3], 0.14)
    r.sel:Hide()
    r.fold = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.fold:SetWidth(12)
    r.eye = CreateFrame("Button", nil, r)
    r.eye:SetSize(18, 18)
    r.eye:SetPoint("RIGHT", r, "RIGHT", -2, 0)
    r.eye.tex = r.eye:CreateTexture(nil, "ARTWORK")
    r.eye.tex:SetAllPoints(r.eye)
    pcall(r.eye.tex.SetAtlas, r.eye.tex, Pane.EYE)
    r.eye.slash = r.eye:CreateTexture(nil, "OVERLAY")
    r.eye.slash:SetColorTexture(0.9, 0.3, 0.3, 0.95)
    r.eye.slash:SetSize(18, 2)
    r.eye.slash:SetPoint("CENTER")
    pcall(r.eye.slash.SetRotation, r.eye.slash, math.rad(-35))
    r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.name:SetJustifyH("LEFT")
    r.name:SetWordWrap(false)
    r.edit = CreateFrame("EditBox", nil, r, "InputBoxTemplate")
    r.edit:SetHeight(16)
    r.edit:SetAutoFocus(false)
    r.edit:Hide()
    r.edit:SetScript("OnEscapePressed", function(self) self:Hide() end)
    r.edit:SetScript("OnEditFocusLost", function(self) self:Hide() end)
    r.edit:SetScript("OnEnterPressed", function(self)
        local f = r.frame
        self:Hide()
        if f then Pane.Rename(f, self:GetText()) end
    end)
    r:SetScript("OnEnter", function(self)
        self.hl:Show()
        local f = self.frame
        if not f then return end
        if M.Usable(f) then M.Hover(f) end
        -- A tip only when there is something to say: why it is dimmed, or
        -- a name that doesn't fit.
        local why = Pane.DimReason(f)
        if why then Tip(self, NameOf(f), why)
        elseif self.name.IsTruncated and self.name:IsTruncated() then Tip(self, NameOf(f)) end
    end)
    r:SetScript("OnLeave", function(self)
        self.hl:Hide()
        if GameTooltip then GameTooltip:Hide() end
        if M.hot == self.frame then M.Hover(nil) end
    end)
    r:SetScript("OnClick", function(self, button)
        local f = self.frame
        if self.rowType == "kind" then
            Pane.folded[self.kind] = not Pane.folded[self.kind] or nil
            Pane.Refresh()
        elseif button == "RightButton" then M.OpenSettings(f)
        elseif IsControlKeyDown and IsControlKeyDown() then M.Toggle(f)
        else M.Select(f) end
    end)
    r:SetScript("OnDoubleClick", function(self)
        local f = self.frame
        if not (f and self.rowType ~= "kind" and type(f.nyxMoverOpts.rename) == "function") then return end
        self.edit:ClearAllPoints()
        self.edit:SetPoint("LEFT", self.name, "LEFT", 2, 0)
        self.edit:SetPoint("RIGHT", self, "RIGHT", -24, 0)
        self.edit:SetText((NameOf(f):gsub("^Group: ", "")))
        self.edit:Show()
        self.edit:SetFocus()
        self.edit:HighlightText()
    end)
    -- The fold arrow of a group row folds; the rest of the row selects.
    r.foldHit = CreateFrame("Button", nil, r)
    r.foldHit:SetSize(16, Pane.ROW_H)
    r.foldHit:SetPoint("LEFT", r.fold, "LEFT", -2, 0)
    r.foldHit:SetScript("OnClick", function()
        local key = r.rowType == "kind" and r.kind or r.frame
        if key then Pane.folded[key] = not Pane.folded[key] or nil; Pane.Refresh() end
    end)
    r.eye:SetScript("OnClick", function() if r.frame then M.SetHidden(r.frame, not r.frame.nyxMoverHidden) end end)
    r.eye:SetScript("OnEnter", function(self)
        self.tex:SetVertexColor(1, 1, 1)
        if r.frame and not r.frame.nyxMoverHidden then return end
        Tip(self, "Hidden while you arrange", "It still shows in play. Click to bring it back. It comes back by itself 30 minutes after you close Move Mode.")
    end)
    r.eye:SetScript("OnLeave", function(self)
        self.tex:SetVertexColor(1, 1, 1)
        if GameTooltip then GameTooltip:Hide() end
    end)
    return r
end

-- Fills one row.
local function FillRow(r, row)
    r.rowType, r.kind, r.frame = row.type, row.kind, row.frame
    if r.edit:IsShown() and r.editing ~= row.frame then r.edit:Hide() end
    r.editing = row.frame
    r.fold:ClearAllPoints()
    r.fold:SetPoint("LEFT", r, "LEFT", 4 + (row.depth or 0) * 12, 0)
    r.foldHit:SetShown(row.type ~= "piece")
    r.name:ClearAllPoints()
    r.name:SetPoint("LEFT", r.fold, "RIGHT", row.type == "kind" and 2 or 0, 0)
    r.name:SetPoint("RIGHT", r, "RIGHT", row.type == "kind" and -2 or -24, 0)
    local searching = (Pane.search or "") ~= ""
    if row.type == "kind" then
        local c = M.KindColor(row.kind)
        r.fold:SetText(Pane.folded[row.kind] and not searching and "+" or "-")
        r.fold:SetTextColor(c[1], c[2], c[3])
        r.eye:Hide()
        r.name:SetFontObject("GameFontNormalSmall")
        r.name:SetText(("%s (%d)"):format(M.KIND_NAMES[row.kind] or row.kind, row.count or 0))
        r.name:SetTextColor(c[1], c[2], c[3])
        r.sel:Hide()
        r:SetAlpha(1)
        return
    end
    local f = row.frame
    r.fold:SetText(row.type == "group" and (Pane.folded[f] and not searching and "+" or "-") or "")
    local shut = f.nyxMoverHidden and true or false
    r.eye:Show()
    r.eye.tex:SetDesaturated(shut)
    r.eye.tex:SetVertexColor(1, 1, 1)
    r.eye.tex:SetAlpha(shut and 0.45 or 1)
    r.eye.slash:SetShown(shut)
    r.name:SetFontObject("GameFontHighlightSmall")
    local name = Pane.ShortName(f, row.prefix)
    if row.type == "group" then name = ("%s (%d)"):format(name, row.count or 0) end
    r.name:SetText(name)
    local c = f.nyxPicked and M.GOLD or M.KindColor(f.nyxMoverOpts.kind)
    -- Lighter than the heading, so the headings stand out.
    local lift = f.nyxPicked and 0 or 0.35
    r.name:SetTextColor(c[1] + (1 - c[1]) * lift, c[2] + (1 - c[2]) * lift, c[3] + (1 - c[3]) * lift)
    r.fold:SetTextColor(c[1], c[2], c[3])
    r.sel:SetShown(f.nyxPicked and true or false)
    r:SetAlpha(Pane.DimReason(f) and 0.5 or 1)
end

local HELP = {
    "Drag a piece to move it. Pull a handle to resize it.",
    "Click selects. Click the same spot again for the piece underneath.",
    "Drag from an empty part of the screen to select everything the box touches. Ctrl + click adds or takes away one.",
    "Arrow keys nudge 1 pixel, 10 with Shift.",
    "Right-click opens a piece's settings, here or on the screen.",
    "Double-click a name in the list to rename it.",
    "Hold Shift while dragging to place a piece without snapping.",
    "Shift + right-click hides a piece. Ctrl + right-click resets it.",
    "Escape, or a click on an empty part of the screen, lets go.",
}

-- Builds what shows for the selection.
local function BuildCard(p, UI)
    local W = Pane.WIDTH - 24
    local c = CreateFrame("Frame", nil, p, "BackdropTemplate")
    c:SetPoint("TOPLEFT", p, "TOPLEFT", 12, -90)
    c:SetWidth(W)
    UI.Flat(c, { 0.05, 0.05, 0.06, 1 }, { M.GOLD[1], M.GOLD[2], M.GOLD[3], 0.8 })
    c.hint = UI.At(UI.Text(c, "Click a piece to select it, or drag a box around several.", nil, UI.LABEL, W - 20), c, 10, -8)
    c.eyebrow = UI.At(UI.Text(c, "CURRENTLY SELECTED", nil, M.GOLD), c, 10, -8)
    c.title = UI.At(UI.Text(c, "", "GameFontNormal", M.GOLD, W - 20), c, 10, -8)
    c.title:SetWordWrap(false)
    c.sub = UI.At(UI.Text(c, "", nil, UI.LABEL, W - 20), c, 10, -25)
    c.sub:SetWordWrap(false)
    c.sharedNote = UI.Text(c, "", nil, M.GOLD, W - 20)
    -- The selected pieces' rows.
    c.list = CreateFrame("Frame", nil, c)
    c.list:SetPoint("TOPLEFT", c, "TOPLEFT", 4, -26)
    c.list:SetPoint("RIGHT", c, "RIGHT", -4, 0)
    c.rows = {}
    for i = 1, Pane.PICKED_ROWS do c.rows[i] = NewRow(c.list, i) end
    c.more = UI.Text(c.list, "", nil, UI.MUTED)
    -- Two rows of buttons share these.
    local bw = math.floor((W - 20 - 18) / 4)
    local function Button(text, tip, fn)
        local b = UI.Button(c, bw, 22, text)
        b:SetScript("OnClick", fn)
        if tip then b:HookScript("OnEnter", function() Tip(b, b:GetText(), type(tip) == "function" and tip() or tip) end) end
        b:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        return b
    end
    c.group = Button("Group", "Keeps what is selected together: drag its name to move it all. Each piece keeps its own settings.", function() M.MakeGroup() end)
    c.hide = Button("Hide", "Hides it while you arrange. It still shows in play.", function()
        local one = M.Single()
        if one and Pane.CanTurnOn(one) then Pane.SetShown(one, true); return end
        local on = not (one and one.nyxMoverHidden)
        local list = M.selected
        if on then M.Clear() end
        for _, f in ipairs(list) do M.SetHidden(f, on) end
    end)
    c.center = Button("Center", "Centers it left to right.", function() M.CenterAcross(M.selected) end)
    c.reset = Button("Reset", "Puts it in the middle of the screen, unsnapped.", function() local one = M.Single(); if one then M.Reset(one) end end)
    c.settings = Button("Settings", nil, function() M.OpenSettings(M.Single()) end)
    c.delete = Button("Delete", "Deletes everything selected, after asking.", function() M.DeleteSelected() end)
    c.clear = Button("Clear", "Lets go. Escape does too.", function() M.Clear() end)
    c.unsnap = Button("Unsnap", "Lets go of what it's snapped to. It stays where it is.", function() local one = M.Single(); if one then M.Unsnap(one) end end)
    c.ungroup = Button("Ungroup", "Everything stays where it is and moves on its own again.", function()
        local g = M.Single() and M.Single().nyxMoverOpts.group
        if not g then return end
        AV.UI.Confirm("NYXSTUDIO_UNGROUP", ("Ungroup %s? Everything in it stays where it is."):format(g.name or "this group"), "Ungroup", function()
            M.Clear()
            pcall(g.ungroup)
            M.Changed()
        end)
    end)
    c.eachPip = UI.Check(c, "Each pip on its own", function() return NS:Module("resources").MoveOptions().eachPip end,
        function(on) NS:Module("resources").SetEachPip(on) end)
    -- Exact numbers.
    c.exact = CreateFrame("Button", nil, c)
    c.exact:SetSize(W - 20, 16)
    c.exact.text = c.exact:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    c.exact.text:SetPoint("LEFT")
    c.exact:SetScript("OnClick", function() Saved().exact = not Saved().exact or nil; Pane.Refresh() end)
    c.nums = CreateFrame("Frame", nil, c)
    c.nums:SetSize(W - 20, 74)
    c.boxes = {}
    local function Box(label, x, y, get, set)
        UI.At(UI.Text(c.nums, label, nil, UI.LABEL), c.nums, x, y - 4)
        local e = UI.Edit(c.nums, 58, get, function(text)
            local n = tonumber(text)
            if n and M.Single() then set(n) end
        end)
        UI.At(e, c.nums, x + 18, y)
        c.boxes[#c.boxes + 1] = e
        return e
    end
    local function At(i) local one = M.Single(); if not one then return "" end; return (select(i, M.FromCenter({ one }))) end
    c.x = Box("X", 0, 0, function() return At(1) end, function(n) M.MoveBy(M.selected, n - At(1), 0) end)
    c.y = Box("Y", 84, 0, function() return At(2) end, function(n) M.MoveBy(M.selected, 0, n - At(2)) end)
    local function Size(i)
        local one = M.Single()
        local size = one and one.nyxMoverOpts.size
        return size and math.floor((select(i, size.get())) + 0.5) or ""
    end
    c.w = Box("W", 0, -26, function() return Size(1) end, function(n) local one = M.Single(); if one.nyxMoverOpts.size then M.SetSize(one, n, Size(2)) end end)
    c.h = Box("H", 84, -26, function() return Size(2) end, function(n) local one = M.Single(); if one.nyxMoverOpts.size then M.SetSize(one, Size(1), n) end end)
    local cw = (W - 26) / 2
    local cx = UI.At(UI.Button(c.nums, cw, 20, "Center left/right"), c.nums, 0, -52)
    cx:SetScript("OnClick", function() M.CenterAcross(M.selected) end)
    c.centerY = UI.At(UI.Button(c.nums, cw, 20, "Center up/down"), c.nums, cw + 6, -52)
    c.centerY:SetScript("OnClick", function() M.CenterUpDown(M.selected) end)
    UI.Tooltip(c.x, "X", "How far its middle is from the middle of the screen: right is more, left is less.")
    UI.Tooltip(c.y, "Y", "How far its middle is from the middle of the screen: up is more, down is less.")
    c.bw = bw
    return c
end

-- Returns true for a piece turned off in play that can be turned on here.
function Pane.CanTurnOn(f)
    return ShownState(f) == false and not f.nyxMoverHidden
end

-- Lays buttons side by side at y, and hides the rest.
local function Lay(c, y, ...)
    local x = 10
    for _, b in ipairs({ ... }) do
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", c, "TOPLEFT", x, y)
        b:Show()
        x = x + c.bw + 6
    end
end

-- Fills the selection's part. Returns its height.
local function FillCard(c)
    for _, x in ipairs({ c.hint, c.eyebrow, c.title, c.sub, c.list, c.group, c.hide, c.center, c.reset, c.settings, c.delete, c.clear, c.unsnap, c.ungroup, c.eachPip, c.exact, c.nums, c.sharedNote }) do x:Hide() end
    local list = M.selected
    local n = #list
    local edge = n > 0 and M.GOLD or { 0.25, 0.25, 0.28 }
    pcall(c.SetBackdropBorderColor, c, edge[1], edge[2], edge[3], 0.9)
    if n == 0 then
        c.hint:Show()
        return math.ceil(c.hint:GetStringHeight() or 12) + 16
    end
    if n > 1 then
        c.eyebrow:Show()
        c.eyebrow:SetText(("CURRENTLY SELECTED: %d"):format(n))
        c.list:Show()
        for i, r in ipairs(c.rows) do
            local f = list[i]
            r:SetShown(f ~= nil)
            if f then
                local kids = M.Members(f)
                FillRow(r, { type = kids and "group" or "piece", frame = f, depth = 0, count = kids and #kids })
                r.foldHit:Hide()
                r.fold:SetText("")
            end
        end
        local shown = math.min(n, Pane.PICKED_ROWS)
        local y = -26 - shown * Pane.ROW_H
        if n > shown then
            c.more:ClearAllPoints()
            c.more:SetPoint("TOPLEFT", c.list, "TOPLEFT", 16, -shown * Pane.ROW_H - 2)
            c.more:SetText(("and %d more"):format(n - shown))
            y = y - 16
        else
            c.more:SetText("")
        end
        c.list:SetHeight(-26 - y)
        c.hide:SetText("Hide")
        if M.Deletable() > 0 then c.delete:Enable() else c.delete:Disable() end
        Lay(c, y - 6, c.group, c.hide, c.delete, c.clear)
        return -y + 6 + 22 + 10
    end
    local f = list[1]
    local opts = f.nyxMoverOpts
    c.title:Show(); c.sub:Show()
    c.title:SetText(Pane.ShortName(f))
    local sub = opts.mixed and "Mixed group" or (M.KIND_NAMES[opts.kind] or opts.kind or "") .. (M.Members(f) and ", group" or "")
    local cfg = M.SnappedCfg(f)
    if cfg then sub = sub .. ", snapped to " .. tostring(AV.AnchorLabel(cfg.anchorFrameName)):gsub("^Group: ", "") .. AV.Snap.TargetNote(cfg) end
    c.sub:SetText(sub)
    local others = type(opts.shared) == "function" and opts.shared() or nil
    others = others and #others > 0 and others or nil
    c.hide:SetText(f.nyxMoverHidden and "Show" or Pane.CanTurnOn(f) and "Turn on" or "Hide")
    local y = -44
    if type(opts.open) == "function" then Lay(c, y, c.hide, c.center, c.reset, c.settings) else Lay(c, y, c.hide, c.center, c.reset) end
    y = y - 28
    if others then
        c.sharedNote:SetText(("Resizing it changes it on %s too."):format(AV.JoinNames(others)))
        c.sharedNote:ClearAllPoints()
        c.sharedNote:SetPoint("TOPLEFT", c, "TOPLEFT", 10, y)
        c.sharedNote:Show()
        y = y - math.ceil(c.sharedNote:GetStringHeight() or 12) - 6
    end
    local extra = {}
    if cfg then extra[#extra + 1] = c.unsnap end
    if opts.group then extra[#extra + 1] = c.ungroup end
    if #extra > 0 then Lay(c, y, unpack(extra)); y = y - 28 end
    if opts.kind == "Pip groups" and not M.Members(f) then
        c.eachPip:ClearAllPoints()
        c.eachPip:SetPoint("TOPLEFT", c, "TOPLEFT", 10, y - 2)
        c.eachPip:Show()
        c.eachPip:Refresh()
        y = y - 24
    end
    c.exact:ClearAllPoints()
    c.exact:SetPoint("TOPLEFT", c, "TOPLEFT", 10, y)
    c.exact:Show()
    local open = Saved().exact
    c.exact.text:SetText((open and "- " or "+ ") .. "Exact numbers")
    y = y - 20
    if open then
        c.nums:ClearAllPoints()
        c.nums:SetPoint("TOPLEFT", c, "TOPLEFT", 10, y)
        c.nums:Show()
        for _, e in ipairs(c.boxes) do if not e:HasFocus() then e:Refresh() end end
        local can = opts.size ~= nil
        c.w:SetAlpha(can and 1 or 0.4); c.h:SetAlpha(can and 1 or 0.4)
        c.w:EnableMouse(can); c.h:EnableMouse(can)
        y = y - 78
    end
    return -y + 4
end

-- Builds the panel. Returns it, hidden.
function Pane.Build()
    if panel then return panel end
    local UI = NS.UI
    local W = Pane.WIDTH
    local p = CreateFrame("Frame", "NyxStudioMovePanel", UIParent, "BackdropTemplate")
    panel = p
    p:SetWidth(W)
    UI.Toplevel(p)
    p:SetClampedToScreen(true)
    p:SetMovable(true)
    p:RegisterForDrag("LeftButton")
    p:SetScript("OnDragStart", p.StartMoving)
    p:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local s = Saved()
        s.x, s.y, s.panel = self:GetLeft(), self:GetTop(), true
        Pane.Place()
    end)
    p:EnableMouseWheel(true)
    p:SetScript("OnMouseWheel", function(_, delta)
        Pane.offset = math.max(0, (Pane.offset or 0) - delta * 3)
        Pane.Refresh()
    end)
    UI.StyleWindow(p)
    p.title = UI.At(UI.Text(p, UI.Grad("Move Mode"), "GameFontNormal"), p, 12, -12)
    p.done = UI.Button(p, 60, 22, "Done", true)
    p.done:SetPoint("TOPRIGHT", p, "TOPRIGHT", -12, -8)
    p.done:SetScript("OnClick", function() NS:SetMoveMode(false) end)
    p.help = UI.Button(p, 22, 22, "?")
    p.help:SetPoint("RIGHT", p.done, "LEFT", -6, 0)
    p.help:HookScript("OnEnter", function(self) Tip(self, "Move Mode", unpack(HELP)) end)
    p.help:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    -- Buttons that stay lit while they are on.
    p.toggles = {}
    local function Toggle(w, x, y, text, get, set, tip)
        local b = UI.At(UI.Button(p, w, 20, text), p, x, y)
        b.get = get
        b:SetScript("OnClick", function() set(not get()); Pane.Refresh() end)
        b:HookScript("OnEnter", function(self) Tip(self, text, tip) end)
        b:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        p.toggles[#p.toggles + 1] = b
        return b
    end
    local S = AV.Snap
    local half = (W - 30) / 2
    p.snapPieces = Toggle(half, 12, -38, "Snap to pieces", S.PiecesOn, S.SetPiecesOn, "A piece dropped against another one, or against an action bar, a unit frame or the minimap, attaches to it and moves with it. A link icon marks the seam.")
    p.snapGrid = Toggle(half, 18 + half, -38, "Snap to grid", S.GridOn, S.SetGridOn, "Lines a piece up with the grid while the grid shows. It doesn't attach.")
    p.grid = Toggle(44, 12, -62, "Grid", function() return NS:IsMoveGridOn() end, function(on) NS:SetMoveGridOn(on) end, "Shows the grid in Move Mode.")
    local sizes = {}
    for _, key in ipairs(NS.GRID_ORDER) do sizes[#sizes + 1] = { value = key, text = NS.GRID_NAMES[key] } end
    p.gridSize = UI.At(UI.Dropdown(p, 78, sizes, function() return NS:GridSize() end, function(size) NS:SetGridSize(size) end), p, 60, -62)
    p.keep = Toggle(86, 144, -62, "Keep shape", M.KeepShape, M.SetKeepShape, "Corner handles keep a piece's shape. Side handles always stretch one way.")
    p.select = Toggle(52, 236, -62, "Select", function() return M.selectMode == true end, M.SetSelectMode, "Draws a selection box that can start on top of a piece. From an empty part of the screen you can just drag.")
    p.card = BuildCard(p, UI)
    p.lower = CreateFrame("Frame", nil, p)
    p.lower:SetPoint("RIGHT", p, "RIGHT", 0, 0)
    p.search = CreateFrame("EditBox", nil, p.lower, "InputBoxTemplate")
    p.search:SetSize(W - 116, 18)
    p.search:SetPoint("TOPLEFT", p.lower, "TOPLEFT", 18, 0)
    p.search:SetAutoFocus(false)
    p.search:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
    p.search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    p.search:SetScript("OnTextChanged", function(self)
        Pane.search = self:GetText() or ""
        Pane.offset = 0
        Pane.Refresh()
    end)
    p.searchHint = p.search:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    p.searchHint:SetPoint("LEFT", p.search, "LEFT", 2, 0)
    p.searchHint:SetText("Search")
    p.showAll = UI.Button(p.lower, 78, 18, "Show all")
    p.showAll:SetPoint("TOPRIGHT", p.lower, "TOPRIGHT", -12, 0)
    p.showAll:SetScript("OnClick", function() M.ShowAll() end)
    p.list = CreateFrame("Frame", nil, p.lower)
    p.list:SetPoint("TOPLEFT", p.lower, "TOPLEFT", 8, -24)
    p.list:SetPoint("RIGHT", p.lower, "RIGHT", -8, 0)
    p.rows = {}
    for i = 1, Pane.ROWS do p.rows[i] = NewRow(p.list, i) end
    p.empty = UI.At(UI.Text(p.list, "Nothing to move here yet.", nil, UI.MUTED), p.list, 8, -4)
    p.more = UI.Text(p.lower, "", nil, UI.MUTED)
    p:Hide()
    Pane.frame = p
    if NS.Window then NS.Window.moveModePanel = p end
    Pane.Place()
    return p
end

-- Places the panel where it was left, by its top, so it grows downward.
-- (s.panel: the place is this panel's, not the old Objects pane's.)
function Pane.Place()
    if not panel then return end
    local s = Saved()
    panel:ClearAllPoints()
    if type(s.x) == "number" and type(s.y) == "number" and s.panel then
        panel:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", s.x, s.y)
    else
        panel:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -330, -110)
    end
end

-- Draws the panel again (and keeps the scroll inside the list).
function Pane.Refresh()
    if not (panel and panel:IsShown()) then return end
    for _, b in ipairs(panel.toggles) do b:SetSelected(b.get() and true or false) end
    local h = FillCard(panel.card)
    panel.card:SetHeight(h)
    panel.lower:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, -90 - h - 10)
    local rows = Pane.Rows()
    local maxOff = math.max(0, #rows - Pane.ROWS)
    Pane.offset = math.min(math.max(0, Pane.offset or 0), maxOff)
    for i, r in ipairs(panel.rows) do
        local row = rows[i + Pane.offset]
        if row then FillRow(r, row); r:Show() else r:Hide() end
    end
    local shown = math.max(3, math.min(Pane.ROWS, #rows))
    panel.list:SetHeight(shown * Pane.ROW_H)
    panel.lower:SetHeight(24 + shown * Pane.ROW_H)
    panel.more:ClearAllPoints()
    panel.more:SetPoint("TOPLEFT", panel.lower, "TOPLEFT", 14, -24 - shown * Pane.ROW_H - 4)
    panel.more:SetText(maxOff > 0 and ("Scroll for more (%d of %d shown)."):format(math.min(Pane.ROWS, #rows), #rows) or "")
    panel.empty:SetShown(#rows == 0)
    panel.searchHint:SetShown((Pane.search or "") == "" and not panel.search:HasFocus())
    -- Lit while something is hidden, so nobody thinks it is gone.
    local any = M.AnyHidden()
    if any then panel.showAll:Enable() else panel.showAll:Disable() end
    panel.showAll:SetSelected(any)
    panel:SetHeight(90 + h + 10 + 24 + shown * Pane.ROW_H + (maxOff > 0 and 24 or 10))
end

-- Shows the panel in Move Mode and hides it otherwise. While it shows, it
-- keeps up with what is on screen.
function Pane.Update()
    if not NS.moveMode then
        if panel then panel:Hide() end
        return
    end
    Pane.Build()
    Pane.Place()
    panel.gridSize:Refresh()
    panel:Show()
    if not Pane.ticker and C_Timer and C_Timer.NewTicker then
        Pane.ticker = C_Timer.NewTicker(0.5, function()
            if panel and panel:IsShown() and not (M.drag or M.resize or M.marquee) then Pane.Refresh() end
        end)
    end
    Pane.Refresh()
end

if type(NS.OnMoveModeChanged) == "function" then
    NS:OnMoveModeChanged(function() Pane.Update() end)
end
