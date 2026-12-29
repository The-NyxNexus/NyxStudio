-- NyxStudio/Shared/GroupBox.lua
-- Last updated: December 24, 2026 2:12am Pacific
--
-- The box round a group in Move Mode, for groups whose pieces keep their
-- own places (Resource Bars, Themes and mixed groups): an outline round
-- the pieces and a name tab above it. Drag the tab to move the whole
-- group; click it to select the group (the panel then has Ungroup, and
-- its corners resize everything in it); right-click opens its settings.
-- Moving and selecting are Shared/MoveMode.lua's. Cooldowns groups
-- (Modules/Cooldowns/Groups.lua) have a frame and a tab of their own.
--
--   AV.GroupPick.Register(kind, { create = function(ids) end })
--                                       how a tool makes a group
--   AV.GroupBox.Show(key, opts)         shows or updates a group box; opts:
--     label, kind, key (Move Mode's), frames (the pieces' frames),
--     members (their boxes' frames, when they aren't the same), mixed,
--     ungroup = function() end, open = function() end,
--     rename = function(name) end
--   AV.GroupBox.HideAll(prefix)         hides the boxes whose key starts
--                                       with prefix (a tool's)

local ADDON_NAME, NS = ...
NS.AV = NS.AV or {}
local AV = NS.AV

-- The kinds of piece whose tool makes groups of its own.
local Pick = { kinds = {} }
AV.GroupPick = Pick

-- Registers a kind of piece that can be grouped.
function Pick.Register(kind, handlers)
    Pick.kinds[kind] = handlers
end

--------------------------------------------------------------------------
-- Group boxes
--------------------------------------------------------------------------

local Box = { boxes = {} }
AV.GroupBox = Box
local counter = 0

-- Returns the rect round frames (left, right, bottom, top), or nil.
local function Bounds(frames)
    local l, r, b, t
    for _, f in ipairs(frames or {}) do
        local ok, shown = pcall(f.IsVisible, f)
        local fl, fr, fb, ft = AV.Snap.Rect(f)
        if ok and shown and fl then
            l = math.min(l or fl, fl); r = math.max(r or fr, fr)
            b = math.min(b or fb, fb); t = math.max(t or ft, ft)
        end
    end
    return l, r, b, t
end

-- Fits a box round its pieces.
local function Fit(box)
    local l, r, b, t = Bounds(box.opts.frames)
    if not l then box:Hide(); box.tab:Hide(); return false end
    box:ClearAllPoints()
    box:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l, b)
    box:SetSize(math.max(4, r - l), math.max(4, t - b))
    return true
end

-- Makes a box.
local function NewBox(key)
    counter = counter + 1
    local box = CreateFrame("Frame", "NyxStudioGroupBox" .. counter, UIParent)
    box.key = key
    -- Above the pieces' boxes, so its outline shows; it takes no clicks.
    box:SetFrameStrata("HIGH")
    box:EnableMouse(false)
    local edge = CreateFrame("Frame", nil, box, "BackdropTemplate")
    edge:SetPoint("TOPLEFT", box, "TOPLEFT", -3, 3)
    edge:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", 3, -3)
    if edge.SetBackdrop then
        edge:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 2 })
        edge:SetBackdropBorderColor(0.75, 0.6, 1, 0.9)
    end
    box.edge = edge
    local tab = CreateFrame("Button", nil, UIParent, "BackdropTemplate")
    tab:SetHeight(18)
    tab:SetFrameStrata("HIGH")
    tab:SetPoint("BOTTOMLEFT", box, "TOPLEFT", -3, 4)
    tab:EnableMouse(true)
    tab:RegisterForDrag("LeftButton")
    tab.text = tab:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    tab.text:SetPoint("CENTER")
    tab:SetScript("OnDragStart", function() AV.MoveMode.TakeDrag(tab) end)
    tab:SetScript("OnDragStop", function() AV.MoveMode.DropDrag(tab) end)
    tab.nyxMoverEdge = edge
    box.tab = tab
    box:Hide()
    tab:Hide()
    return box
end

-- Shows or updates the box for a group (key: unique, such as
-- "resources:3"), or hides it with opts nil.
function Box.Show(key, opts)
    local box = Box.boxes[key]
    -- While its tab is dragged the box stays: hiding the tab would stop
    -- the drag.
    if box and AV.MoveMode.drag then
        if opts then box.opts = opts end
        return box
    end
    if not opts then
        if box then
            box:Hide(); box.tab:Hide()
            AV.UI.ShowMoverPlate(box.tab, false)
        end
        return nil
    end
    box = box or NewBox(key)
    Box.boxes[key] = box
    box.opts = opts
    if not Fit(box) and not opts.mixed then return box end
    box:SetShown(#(opts.frames or {}) > 0)
    local c = AV.UI.MoverColor(opts.kind)
    pcall(box.edge.SetBackdropBorderColor, box.edge, c[1], c[2], c[3], 0.7)
    local label = (opts.mixed and "" or "Group: ") .. (opts.label or "Group")
    box.tab.text:SetText(label)
    box.tab:SetWidth(math.max(60, (box.tab.text:GetStringWidth() or 60) + 18))
    box.tab.text:SetText("")
    box.tab:Show()
    AV.UI.ShowMoverPlate(box.tab, true, label, {
        key = opts.key or ("box:" .. key),
        open = opts.open,
        nudgeTarget = box,
        kind = opts.kind,
        mixed = opts.mixed,
        frames = function() return box.opts and box.opts.frames or {} end,
        members = function() return box.opts and (box.opts.members or box.opts.frames) or {} end,
        rename = opts.rename and function(name)
            pcall(opts.rename, name)
            return (opts.mixed and "" or "Group: ") .. name
        end or nil,
        group = { name = opts.label or "Group", ungroup = opts.ungroup },
    })
    if box.tab.nyxMoverHidden then box:Hide() end
    return box
end

-- Hides every box whose key starts with prefix.
function Box.HideAll(prefix)
    for key in pairs(Box.boxes) do
        if prefix == nil or key:sub(1, #prefix) == prefix then Box.Show(key, nil) end
    end
end

-- Fits every shown box round its pieces again (after a piece moved).
function Box.RefitAll()
    for _, box in pairs(Box.boxes) do
        if box:IsShown() then Fit(box) end
    end
end

if type(NS.OnMoveModeChanged) == "function" then
    NS:OnMoveModeChanged(function(on)
        if not on then Box.HideAll(nil) end
    end)
end
