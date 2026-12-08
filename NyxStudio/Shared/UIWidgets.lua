-- NyxStudio/Shared/UIWidgets.lua
-- Last updated: December 5, 2026 5:51pm Pacific
--
-- Widget helpers of the shared library, published under AV.UI. The first
-- part holds the plain game-style widgets (labels, edit boxes with a
-- read-only switch, checkboxes, buttons, tooltips, a left/right cycler, a
-- dropdown and gradient text) that existing callers still use. The last
-- part holds the flat NyxStudio pieces the pop-up browsers, the catalogue
-- and the Viewer and WA Decoder tabs are built from: a pop-up window, a
-- scrolling list that draws only the rows in view, joined choice buttons
-- that keep their value, and the favorites pieces (the star, the save
-- row with its category menu, the new category window and the question
-- asked when a model is already a favorite). This is the first file of
-- the shared library (NS.AV) to load.

local ADDON_NAME, NS = ...
NS.AV = NS.AV or {}
local AV = NS.AV

AV.UI = {}

--------------------------------------------------------------------------
-- Move pointer
-- Shows the game's move pointer while the mouse is over something that
-- can be dragged into place (a bar or piece in Move mode or unlocked).
--------------------------------------------------------------------------

AV.UI.MOVE_CURSOR = "Interface\\CURSOR\\UI-Cursor-Move"

-- The frame the move pointer is showing for, or nil.
local moveCursorFrame

-- Puts the normal pointer back, when the move pointer is showing.
function AV.UI.ResetMoveCursor()
    if not moveCursorFrame then return end
    moveCursorFrame = nil
    if type(ResetCursor) == "function" then pcall(ResetCursor) end
end

-- Gives frame the move pointer: when the mouse enters it while
-- isMovableFn() returns true, the pointer becomes the move pointer; it
-- goes back to normal when the mouse leaves, when a drag ends, and when
-- Move mode turns off. Uses HookScript, so the frame's own scripts keep
-- working; call it after the frame's OnEnter, OnLeave and OnDragStop
-- scripts are set (setting a script again replaces the hooks).
function AV.UI.AttachMoveCursor(frame, isMovableFn)
    if type(frame) ~= "table" or type(frame.HookScript) ~= "function" then return end
    frame:HookScript("OnEnter", function(f)
        if type(isMovableFn) == "function" and isMovableFn() and type(SetCursor) == "function" then
            pcall(SetCursor, AV.UI.MOVE_CURSOR)
            moveCursorFrame = f
        end
    end)
    frame:HookScript("OnLeave", function() AV.UI.ResetMoveCursor() end)
    frame:HookScript("OnDragStop", function() AV.UI.ResetMoveCursor() end)
end

if type(NS.OnMoveModeChanged) == "function" then
    NS:OnMoveModeChanged(function(on) if not on then AV.UI.ResetMoveCursor() end end)
end

--------------------------------------------------------------------------
-- Mover plates
-- In Move mode each thing that can be dragged wears a plate, as ElvUI's
-- movers do: a dark see-through cover, a thin teal outline with a soft
-- glow round it, and the thing's name in the middle. The mouse passes
-- through the plate to the frame under it, which does the dragging; the
-- plate brightens while the mouse is over that frame.
--------------------------------------------------------------------------

AV.UI.MOVER_TEAL = { 0.2, 1, 0.8 }
AV.UI.MOVER_FILL_ALPHA, AV.UI.MOVER_FILL_HOT_ALPHA = 0.55, 0.35
-- How far the plate's glow reaches past the frame, in pixels.
AV.UI.MOVER_GLOW = 3

local WHITE = "Interface\\Buttons\\WHITE8X8"

-- Draws a plate bright (hot) or plain.
local function PaintPlate(p, hot)
    local t = AV.UI.MOVER_TEAL
    p:SetBackdropColor(0, 0, 0, hot and AV.UI.MOVER_FILL_HOT_ALPHA or AV.UI.MOVER_FILL_ALPHA)
    p:SetBackdropBorderColor(t[1], t[2], t[3], hot and 1 or 0.8)
    p.glow:SetBackdropBorderColor(t[1], t[2], t[3], hot and 0.55 or 0.25)
    if hot then p.label:SetTextColor(1, 1, 1) else p.label:SetTextColor(t[1], t[2], t[3]) end
end

-- Builds frame's plate. Returns it, hidden.
local function BuildPlate(frame)
    local p = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    p:SetAllPoints(frame)
    p:EnableMouse(false)
    p:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    local g = AV.UI.MOVER_GLOW
    p.glow = CreateFrame("Frame", nil, p, "BackdropTemplate")
    p.glow:SetPoint("TOPLEFT", p, "TOPLEFT", -g, g)
    p.glow:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", g, -g)
    p.glow:EnableMouse(false)
    p.glow:SetBackdrop({ edgeFile = WHITE, edgeSize = g })
    p.label = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    p.label:SetPoint("CENTER", p, "CENTER", 0, 0)
    p.label:SetWordWrap(false)
    frame:HookScript("OnEnter", function() if p:IsShown() then PaintPlate(p, true) end end)
    frame:HookScript("OnLeave", function() if p:IsShown() then PaintPlate(p, false) end end)
    PaintPlate(p, false)
    p:Hide()
    frame.nyxMoverPlate = p
    return p
end

--------------------------------------------------------------------------
-- Mover actions, as ElvUI's movers have them. A plate shown with opts
-- (opts.open: a function that opens the thing's settings) takes clicks:
--   Left-click (without dragging): the Nudge window, to move it a pixel
--     at a time and to reset it.
--   Right-click: opens its settings in the NyxStudio window.
--   Shift + Right-click: hides its plate until Move mode ends, so what
--     is under it can be grabbed.
--   Ctrl + Right-click: resets its position (the middle of the screen).
-- Moving and resetting shift the frame, then run the frame's own
-- OnDragStop script, so each tool saves the new place as after a drag.
--------------------------------------------------------------------------

AV.UI.MOVER_HELP = "Drag: move.  Left-click: nudge.  Right-click: open its settings.  Shift + Right-click: hide this box until Move mode ends.  Ctrl + Right-click: reset its position."

-- Frames whose plates were hidden with Shift + Right-click.
local hiddenPlates = {}

-- Moves frame by dx, dy pixels (its own units) and saves the place the
-- way the frame's tool saves a drag.
function AV.UI.MoveFrameBy(frame, dx, dy)
    local l, b = frame:GetLeft(), frame:GetBottom()
    if not l or not b then return end
    frame:ClearAllPoints()
    frame:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l + (dx or 0), b + (dy or 0))
    local stop = frame:GetScript("OnDragStop")
    if type(stop) == "function" then pcall(stop, frame) end
end

-- Returns how far frame's middle is from the middle of the screen, in
-- the frame's own units, rounded.
function AV.UI.FrameOffsetFromCenter(frame)
    local cx, cy = frame:GetCenter()
    local ux, uy = UIParent:GetCenter()
    if not cx or not ux then return 0, 0 end
    local s = (UIParent:GetEffectiveScale() or 1) / math.max(0.01, frame:GetEffectiveScale() or 1)
    return math.floor(cx - ux * s + 0.5), math.floor(cy - uy * s + 0.5)
end

-- Puts frame's middle on the middle of the screen and saves it.
function AV.UI.ResetFramePosition(frame)
    local x, y = AV.UI.FrameOffsetFromCenter(frame)
    AV.UI.MoveFrameBy(frame, -x, -y)
end

-- The Nudge window: the thing's name, its offset from the middle of the
-- screen, four arrow buttons (1 pixel, 10 with Shift), Reset position
-- and Close. One window serves every plate.
local nudge

local function NudgeRefresh()
    if not nudge or not nudge.target then return end
    local x, y = AV.UI.FrameOffsetFromCenter(nudge.target)
    nudge.pos:SetText(("X %d   Y %d"):format(x, y))
end

local function BuildNudge()
    local UI = NS.UI
    local f = CreateFrame("Frame", "NyxStudioNudge", UIParent, "BackdropTemplate")
    f:SetSize(260, 172)
    UI.Toplevel(f)
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    UI.StyleWindow(f)
    f.title = UI.At(UI.Text(f, "", "GameFontNormal"), f, 12, -10)
    f.pos = UI.At(UI.Text(f, "", nil, UI.LABEL, 236), f, 12, -30)
    UI.At(UI.Text(f, "from the middle of the screen", nil, UI.MUTED, 236), f, 12, -44)
    local function Arrow(text, dx, dy, x, y)
        local b = UI.Button(f, 56, 20, text)
        b:SetPoint("TOPLEFT", f, "TOPLEFT", x, y)
        b:SetScript("OnClick", function()
            if not nudge.target then return end
            local step = (type(IsShiftKeyDown) == "function" and IsShiftKeyDown()) and 10 or 1
            AV.UI.MoveFrameBy(nudge.target, dx * step, dy * step)
            NudgeRefresh()
        end)
        return b
    end
    f.up = Arrow("Up", 0, 1, 72, -64)
    f.left = Arrow("Left", -1, 0, 12, -88)
    f.right = Arrow("Right", 1, 0, 132, -88)
    f.down = Arrow("Down", 0, -1, 72, -112)
    UI.At(UI.Text(f, "Shift: 10 pixels", nil, UI.MUTED), f, 140, -116)
    f.reset = UI.Button(f, 116, 20, "Reset position")
    f.reset:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 12, 10)
    f.reset:SetScript("OnClick", function()
        if nudge.target then AV.UI.ResetFramePosition(nudge.target); NudgeRefresh() end
    end)
    UI.Tooltip(f.reset, "Reset position", "Puts it back in the middle of the screen.")
    f.close = UI.Button(f, 80, 20, "Close")
    f.close:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -12, 10)
    f.close:SetScript("OnClick", function() f:Hide() end)
    f:SetScript("OnHide", function() f.target = nil end)
    f:Hide()
    return f
end

-- Opens the Nudge window for frame, beside it.
function AV.UI.OpenNudge(frame, label)
    nudge = nudge or BuildNudge()
    nudge.target = frame
    nudge.title:SetText(NS.UI.Grad("Nudge: " .. (label ~= "" and label or "this")))
    nudge:ClearAllPoints()
    nudge:SetPoint("BOTTOM", frame, "TOP", 0, 12)
    NudgeRefresh()
    -- The box's hover tooltip would cover the arrow buttons.
    if GameTooltip and GameTooltip:IsOwned(frame) then GameTooltip:Hide() end
    nudge:Show()
    return nudge
end

-- Gives frame the mover actions once. They act only while its plate
-- shows with opts.
local function AttachMoverActions(frame)
    if frame.nyxMoverActions then return end
    frame.nyxMoverActions = true
    frame:HookScript("OnMouseDown", function(f) f.nyxDragged = false end)
    frame:HookScript("OnDragStart", function(f) f.nyxDragged = true end)
    frame:HookScript("OnMouseUp", function(f, button)
        local p, opts = f.nyxMoverPlate, f.nyxMoverOpts
        if not (p and p:IsShown() and opts) then return end
        local label = p.label:GetText() or ""
        if button == "RightButton" then
            if type(IsShiftKeyDown) == "function" and IsShiftKeyDown() then
                AV.UI.HideMoverPlate(f)
            elseif type(IsControlKeyDown) == "function" and IsControlKeyDown() then
                AV.UI.ResetFramePosition(f)
                if nudge and nudge.target == f then NudgeRefresh() end
            elseif type(opts.open) == "function" then
                pcall(opts.open)
            end
        elseif button == "LeftButton" and not f.nyxDragged then
            AV.UI.OpenNudge(f, label)
        elseif button == "LeftButton" and nudge and nudge.target == f then
            NudgeRefresh()
        end
    end)
    frame:HookScript("OnEnter", function(f)
        local p = f.nyxMoverPlate
        if not (p and p:IsShown() and f.nyxMoverOpts and GameTooltip) then return end
        -- No tooltip while this box's Nudge window is open over it.
        if nudge and nudge:IsShown() and nudge.target == f then return end
        GameTooltip:SetOwner(f, "ANCHOR_TOP")
        GameTooltip:SetText(p.label:GetText() ~= "" and p.label:GetText() or "Move mode")
        GameTooltip:AddLine(AV.UI.MOVER_HELP, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    frame:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
end

-- Hides frame's plate until Move mode ends, and lets clicks through it.
function AV.UI.HideMoverPlate(frame)
    frame.nyxMoverHidden = true
    hiddenPlates[frame] = true
    if frame.nyxMoverPlate then frame.nyxMoverPlate:Hide() end
    frame:EnableMouse(false)
    if nudge and nudge.target == frame then nudge:Hide() end
end

-- When Move mode ends, hidden plates come back next time and the Nudge
-- window closes.
if type(NS.OnMoveModeChanged) == "function" then
    NS:OnMoveModeChanged(function(on)
        if on then return end
        for f in pairs(hiddenPlates) do f.nyxMoverHidden = nil end
        hiddenPlates = {}
        if nudge then nudge:Hide() end
    end)
end

-- Shows frame's plate with label (show true) or hides it. The plate sits
-- above everything the frame draws. With opts (opts.open) the plate takes
-- the mover actions above.
function AV.UI.ShowMoverPlate(frame, show, label, opts)
    if type(frame) ~= "table" or type(frame.CreateTexture) ~= "function" then return end
    local p = frame.nyxMoverPlate
    if not show then
        if p then p:Hide() end
        return
    end
    if opts then
        frame.nyxMoverOpts = opts
        AttachMoverActions(frame)
    end
    if frame.nyxMoverHidden then
        if p then p:Hide() end
        frame:EnableMouse(false)
        return
    end
    p = p or BuildPlate(frame)
    p:SetFrameStrata(frame:GetFrameStrata())
    p:SetFrameLevel(math.min(9000, (frame:GetFrameLevel() or 1) + 60))
    p.label:SetText(label or "")
    PaintPlate(p, frame.IsMouseOver and frame:IsMouseOver() or false)
    p:Show()
    return p
end

--------------------------------------------------------------------------
-- Basic widgets
-- Each builder places its widget at the offset (x, y) from the top-left
-- corner of parent and returns it.
--------------------------------------------------------------------------

-- Creates a left-aligned text label. small picks the smaller font. width
-- is optional: the text wraps onto further lines only when a width is
-- given. Returns the FontString.
function AV.UI.Label(parent, x, y, text, small, width)
    local fs = parent:CreateFontString(nil, "OVERLAY", small and "GameFontNormalSmall" or "GameFontNormal")
    fs:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    fs:SetJustifyH("LEFT")
    if width then
        fs:SetWidth(width)
    end
    fs:SetText(text)
    return fs
end

-- Creates a single-line text input of the given width, set 4 pixels to
-- the right of x. Escape and Enter both remove keyboard focus. Returns the
-- EditBox.
function AV.UI.EditBox(parent, x, y, width)
    local eb = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    eb:SetSize(width, 18)
    eb:SetPoint("TOPLEFT", parent, "TOPLEFT", x + 4, y)
    eb:SetAutoFocus(false)
    eb:SetScript("OnEscapePressed", eb.ClearFocus)
    eb:SetScript("OnEnterPressed", eb.ClearFocus)
    return eb
end

-- Makes an edit box read-only (readOnly true) or editable again (false).
-- A read-only box keeps showing its text in grey but cannot be clicked,
-- focused or typed into. SetEnabled, Disable, Enable and HookScript are
-- each called only when the box has that method.
function AV.UI.SetEditBoxReadOnly(box, readOnly)
    if not box then return end
    readOnly = readOnly and true or false
    box.readOnlyOn = readOnly
    -- Gives up keyboard focus straight away if the box gains it while
    -- read-only (for example through Tab). Hooked once per box.
    if not box.readOnlyHooked and box.HookScript then
        box:HookScript("OnEditFocusGained", function(self)
            if self.readOnlyOn then self:ClearFocus() end
        end)
        box.readOnlyHooked = true
    end
    if readOnly then
        box:ClearFocus()
        box:EnableMouse(false)
        if box.SetEnabled then
            box:SetEnabled(false)
        elseif box.Disable then
            box:Disable()
        end
        if box.SetTextColor then box:SetTextColor(0.5, 0.5, 0.5) end
    else
        box:EnableMouse(true)
        if box.SetEnabled then
            box:SetEnabled(true)
        elseif box.Enable then
            box:Enable()
        end
        if box.SetTextColor then box:SetTextColor(1, 1, 1) end
    end
end

-- Creates a scrolling multi-line text box of the given size in the flat
-- field style (dark background, 1 px border), with a thin bar on the
-- right that shows only when the text is taller than the box. The mouse
-- wheel scrolls it and the cursor is kept in view. Escape removes
-- keyboard focus. Returns the EditBox; its scrollFrame field is the outer
-- scroll frame, for a caller that needs to move or resize the whole box.
function AV.UI.MultiLineEditBox(parent, x, y, width, height)
    local UI = NS.UI
    local scrollFrame = CreateFrame("ScrollFrame", nil, parent)
    scrollFrame:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    scrollFrame:SetSize(width, height)

    local bg = CreateFrame("Frame", nil, scrollFrame, "BackdropTemplate")
    bg:SetPoint("TOPLEFT", scrollFrame, "TOPLEFT", -4, 4)
    bg:SetPoint("BOTTOMRIGHT", scrollFrame, "BOTTOMRIGHT", 4, -4)
    bg:SetFrameLevel(math.max(0, scrollFrame:GetFrameLevel() - 1))
    UI.Flat(bg, UI.FIELD_BG, UI.FIELD_BORDER)

    local eb = CreateFrame("EditBox", nil, scrollFrame)
    eb:SetMultiLine(true)
    eb:SetAutoFocus(false)
    eb:SetFontObject("ChatFontNormal")
    eb:SetWidth(width - 10) -- leaves room for the bar
    eb:SetHeight(height)
    eb:SetScript("OnEscapePressed", eb.ClearFocus)
    -- Ctrl+A selects all the text.
    eb:SetScript("OnKeyDown", function(self, key)
        if key == "A" and type(IsControlKeyDown) == "function" and IsControlKeyDown() then self:HighlightText() end
    end)
    scrollFrame:SetScrollChild(eb)
    eb.scrollFrame = scrollFrame

    -- How far the text can scroll, in pixels.
    local function Range()
        local ok, r = pcall(scrollFrame.GetVerticalScrollRange, scrollFrame)
        return ok and tonumber(r) or 0
    end
    local function ScrollTo(v)
        scrollFrame:SetVerticalScroll(math.max(0, math.min(Range(), v)))
    end

    -- The bar: a dark track with a light thumb, as in AV.UI.ScrollList.
    local bar = CreateFrame("Slider", nil, scrollFrame, "BackdropTemplate")
    bar:SetOrientation("VERTICAL")
    bar:SetPoint("TOPRIGHT", scrollFrame, "TOPRIGHT", 0, 0)
    bar:SetPoint("BOTTOMRIGHT", scrollFrame, "BOTTOMRIGHT", 0, 0)
    bar:SetWidth(6)
    UI.Flat(bar, { 0.12, 0.12, 0.14, 1 }, { 0.12, 0.12, 0.14, 1 })
    local thumb = bar:CreateTexture(nil, "OVERLAY")
    thumb:SetColorTexture(0.55, 0.55, 0.6, 1)
    thumb:SetSize(6, 30)
    bar:SetThumbTexture(thumb)
    bar:SetMinMaxValues(0, 0)
    bar:Hide()
    eb.scrollBar = bar
    local syncing = false
    local function Sync()
        local range = Range()
        syncing = true
        bar:SetMinMaxValues(0, range)
        bar:SetValue(scrollFrame:GetVerticalScroll())
        syncing = false
        bar:SetShown(range > 0)
    end
    bar:SetScript("OnValueChanged", function(_, v)
        if not syncing then ScrollTo(v or 0) end
    end)
    scrollFrame:SetScript("OnScrollRangeChanged", Sync)
    scrollFrame:SetScript("OnVerticalScroll", Sync)
    scrollFrame:EnableMouseWheel(true)
    scrollFrame:SetScript("OnMouseWheel", function(_, delta)
        ScrollTo(scrollFrame:GetVerticalScroll() - (delta or 0) * 20)
    end)
    -- Keeps the line with the cursor in view.
    eb:SetScript("OnCursorChanged", function(_, _, cy, _, ch)
        local top, h = scrollFrame:GetVerticalScroll(), scrollFrame:GetHeight()
        local lineTop = -(tonumber(cy) or 0)
        local lineBottom = lineTop + (tonumber(ch) or 0)
        if lineTop < top then
            ScrollTo(lineTop)
        elseif lineBottom > top + h then
            ScrollTo(lineBottom - h)
        end
    end)

    -- A click anywhere in the box puts the cursor in the text, even below the last line.
    scrollFrame:EnableMouse(true)
    scrollFrame:SetScript("OnMouseDown", function() eb:SetFocus() end)

    return eb
end

-- Number of checkboxes created so far. Each checkbox's frame name is built
-- from it.
local checkboxCounter = 0

-- Creates a checkbox with a text label beside it. Returns the CheckButton;
-- its text field is the label FontString.
function AV.UI.Checkbox(parent, x, y, text)
    -- The template's label can only be found through the global name
    -- "<frame name>Text", so every checkbox gets a unique frame name.
    checkboxCounter = checkboxCounter + 1
    local cb = CreateFrame("CheckButton", "AVUICheckbox" .. checkboxCounter, parent, "UICheckButtonTemplate")
    cb:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    cb.text = _G[cb:GetName() .. "Text"]
    if cb.text then cb.text:SetText(text) end
    return cb
end

-- Creates a push button of the given width, 20 pixels tall, that runs
-- onClick when clicked. Returns the Button.
function AV.UI.Button(parent, x, y, width, text, onClick)
    local btn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    btn:SetSize(width, 20)
    btn:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    btn:SetText(text)
    btn:SetScript("OnClick", onClick)
    return btn
end

--------------------------------------------------------------------------
-- Tooltips
--------------------------------------------------------------------------

-- Gives a region a hover tooltip that shows text, word-wrapped. For a
-- widget that is a table and not a frame (a Cycler or a Dropdown), pass
-- widget.frame. Turns mouse input on for the region, because a plain frame
-- receives no hover events without it. Does nothing when the region cannot
-- take scripts. Returns nothing.
function AV.UI.AttachTooltip(region, text)
    if not region or not region.SetScript then return end
    if region.EnableMouse then region:EnableMouse(true) end
    region:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(text, nil, nil, nil, nil, true)
        GameTooltip:Show()
    end)
    region:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
end

--------------------------------------------------------------------------
-- Cycler
-- A left arrow, the current value and a right arrow, for stepping through
-- a list of options.
--------------------------------------------------------------------------

-- Creates a cycler over the list options. labelFn(option), when given,
-- returns the text to show for an option; otherwise tostring is used.
-- Returns a widget table (not a frame) with these fields:
--   frame                  the container frame, for anchoring and tooltips
--   GetIndex, SetIndex(i)  position in the list; SetIndex clamps to the list
--   GetValue, SetValue(v)  the selected option; SetValue selects the first
--                          option when v is not in the list
--   onChange               optional function set by the caller, called with
--                          no arguments after an arrow click
--   stepSkip               optional table set by the caller, keyed by option;
--                          the arrows step past every option whose entry is
--                          true. SetValue and SetIndex can still select it.
--   leftArrow, rightArrow  the two arrow buttons
function AV.UI.Cycler(parent, x, y, width, options, labelFn)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetSize(width, 20)
    frame:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)

    local left = CreateFrame("Button", nil, frame, "UIPanelScrollUpButtonTemplate")
    left:SetSize(20, 20)
    left:SetPoint("LEFT", frame, "LEFT", 0, 0)
    left:SetNormalTexture("Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Up")
    left:SetPushedTexture("Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Down")
    left:SetDisabledTexture("Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Disabled")
    left:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight")

    local right = CreateFrame("Button", nil, frame, "UIPanelScrollUpButtonTemplate")
    right:SetSize(20, 20)
    right:SetPoint("RIGHT", frame, "RIGHT", 0, 0)
    right:SetNormalTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up")
    right:SetPushedTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Down")
    right:SetDisabledTexture("Interface\\Buttons\\UI-SpellbookIcon-NextPage-Disabled")
    right:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight")

    local valueText = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    valueText:SetPoint("LEFT", left, "RIGHT", 2, 0)
    valueText:SetPoint("RIGHT", right, "LEFT", -2, 0)
    valueText:SetJustifyH("CENTER")

    local index = 1
    local widget = {}

    -- Shows the text of the current option between the arrows.
    local function Refresh()
        local opt = options[index]
        valueText:SetText(labelFn and labelFn(opt) or tostring(opt))
    end

    function widget:GetIndex() return index end
    function widget:GetValue() return options[index] end
    function widget:SetIndex(i)
        index = math.max(1, math.min(#options, i))
        Refresh()
    end
    function widget:SetValue(v)
        for i, opt in ipairs(options) do
            if opt == v then
                widget:SetIndex(i)
                return
            end
        end
        widget:SetIndex(1)
    end

    -- True when the arrows should step past option number i.
    local function IsSkipped(i)
        return widget.stepSkip and widget.stepSkip[options[i]]
    end

    -- Each arrow moves one option at a time, wraps around at the ends and
    -- passes over skipped options. The step count ends the loop when
    -- every option is skipped.
    left:SetScript("OnClick", function()
        local steps = 0
        repeat
            index = index - 1
            if index < 1 then index = #options end
            steps = steps + 1
        until not IsSkipped(index) or steps >= #options
        Refresh()
        if widget.onChange then widget.onChange() end
    end)
    right:SetScript("OnClick", function()
        local steps = 0
        repeat
            index = index + 1
            if index > #options then index = 1 end
            steps = steps + 1
        until not IsSkipped(index) or steps >= #options
        Refresh()
        if widget.onChange then widget.onChange() end
    end)

    Refresh()
    widget.frame = frame
    widget.leftArrow, widget.rightArrow = left, right
    return widget
end

--------------------------------------------------------------------------
-- Dropdown
-- A button showing the current selection. Clicking it opens a list of all
-- the options underneath the button. Built from plain frames, not the
-- game's own dropdown menu template.
--------------------------------------------------------------------------

-- Creates a dropdown over the list options, with the first option
-- selected. labelFn works as it does for the Cycler. Returns a widget
-- table (not a frame) with these fields:
--   frame                  the button, for anchoring and tooltips
--   options, selected      the current list and the current selection
--   popout, rows           the list frame and its row buttons
--   GetValue, SetValue(v)  read or set the selection
--   SetOptions(list)       replaces the options; the selection is kept if
--                          it is still in the list, otherwise the first
--                          option is selected
--   Close()                hides the list
--   onChange               optional function set by the caller, called with
--                          the chosen option after a row is clicked
function AV.UI.Dropdown(parent, x, y, width, options, labelFn)
    local widget = { options = options or {} }
    widget.selected = widget.options[1]

    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width, 20)
    button:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)

    local popout = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    popout:SetFrameStrata("TOOLTIP") -- drawn above everything, so the list is never clipped or covered
    popout:SetBackdrop({
        bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
        edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    popout:SetWidth(width)
    popout:Hide()
    widget.popout = popout

    local rowHeight = 18
    local rows = {}
    widget.rows = rows

    -- Shows the text of the current selection on the button.
    local function Refresh()
        button:SetText((labelFn and labelFn(widget.selected)) or tostring(widget.selected) or "")
    end

    -- Sizes the list to the number of options and sets up one row button
    -- per option, reusing the row buttons that already exist.
    local function RebuildRows()
        for _, r in ipairs(rows) do r:Hide() end
        local n = math.max(1, #widget.options)
        popout:SetHeight(n * rowHeight + 8)
        for i, opt in ipairs(widget.options) do
            local row = rows[i]
            if not row then
                row = CreateFrame("Button", nil, popout)
                row:SetSize(width - 8, rowHeight)
                local fs = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                fs:SetPoint("LEFT", row, "LEFT", 2, 0)
                fs:SetPoint("RIGHT", row, "RIGHT", -2, 0)
                fs:SetJustifyH("LEFT")
                row.text = fs
                local hl = row:CreateTexture(nil, "HIGHLIGHT")
                hl:SetAllPoints()
                hl:SetColorTexture(1, 1, 1, 0.15)
                rows[i] = row
            end
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", popout, "TOPLEFT", 4, -4 - (i - 1) * rowHeight)
            row.text:SetText((labelFn and labelFn(opt)) or tostring(opt))
            row:SetScript("OnClick", function()
                widget.selected = opt
                Refresh()
                popout:Hide()
                if widget.onChange then widget.onChange(opt) end
            end)
            row:Show()
        end
    end

    -- Clicking the button opens the list, or closes it when it is open.
    button:SetScript("OnClick", function()
        if popout:IsShown() then
            popout:Hide()
            return
        end
        RebuildRows()
        popout:ClearAllPoints()
        popout:SetPoint("TOPLEFT", button, "BOTTOMLEFT", 0, -2)
        popout:Show()
    end)

    function widget:GetValue() return widget.selected end
    function widget:SetValue(v)
        widget.selected = v
        Refresh()
    end
    function widget:SetOptions(opts)
        widget.options = opts or {}
        local stillValid = false
        for _, o in ipairs(widget.options) do
            if o == widget.selected then stillValid = true; break end
        end
        if not stillValid then widget.selected = widget.options[1] end
        Refresh()
    end
    function widget:Close()
        popout:Hide()
    end

    Refresh()
    widget.frame = button
    return widget
end

--------------------------------------------------------------------------
-- Gradient text
-- Colors a string one character at a time along the NyxStudio color
-- ramp. Used for window titles and headings.
--------------------------------------------------------------------------

-- The default color ramp, as 0 to 255 values.
AV.UI.GradientStops = {
    { r = 0x33, g = 0xff, b = 0xcc }, -- teal
    { r = 0x33, g = 0x99, b = 0xff }, -- blue
    { r = 0x99, g = 0x66, b = 0xff }, -- purple
    { r = 0xcc, g = 0x99, b = 0xff }, -- lavender
}

-- Returns the color that lies the fraction t (0 to 1) of the way from c1
-- to c2.
local function AVLerpColor(c1, c2, t)
    return {
        r = math.floor(c1.r + (c2.r - c1.r) * t + 0.5),
        g = math.floor(c1.g + (c2.g - c1.g) * t + 0.5),
        b = math.floor(c1.b + (c2.b - c1.b) * t + 0.5),
    }
end

-- Returns text with a color code around each character, so the string
-- fades through stops (a list of at least two { r, g, b } colors; the
-- default is AV.UI.GradientStops). A single character gets the first color.
-- Anything that is not a non-empty string, or a list of fewer than two
-- colors, returns text unchanged. The text is handled one byte at a time,
-- so it must be plain ASCII with no color codes of its own.
function AV.UI.GradientText(text, stops)
    stops = stops or AV.UI.GradientStops
    if type(text) ~= "string" or text == "" then return text end
    if type(stops) ~= "table" or #stops < 2 then return text end

    local n = #text
    if n <= 1 then
        local c = stops[1]
        return string.format("|cff%02x%02x%02x%s|r", c.r, c.g, c.b, text)
    end

    local segCount = #stops - 1
    local out = {}
    for i = 1, n do
        local ch = text:sub(i, i)
        local t = (i - 1) / (n - 1)
        local segT = t * segCount
        local segIdx = math.min(math.floor(segT) + 1, segCount)
        local localT = segT - (segIdx - 1)
        local c = AVLerpColor(stops[segIdx], stops[segIdx + 1], localT)
        out[i] = string.format("|cff%02x%02x%02x%s|r", c.r, c.g, c.b, ch)
    end
    return table.concat(out)
end

--------------------------------------------------------------------------
-- ElvUI
--------------------------------------------------------------------------

-- Returns true when the ElvUI addon is loaded (NS.IsElvUILoaded in
-- Core.lua).
function AV.IsElvUILoaded()
    return NS.IsElvUILoaded()
end

--------------------------------------------------------------------------
-- Flat pop-up window
-- The window every pop-up browser of the shared library uses: the
-- NyxStudio look, a gradient title on a title strip that drags the
-- window, a gradient line under it, Close at the top right, Escape to
-- close, and an optional resize grip.
--------------------------------------------------------------------------

-- Creates a hidden pop-up window named name (a global frame name, so
-- Escape can close it), w by h pixels, centered on the screen. opts:
--   rightInset   pixels the title strip stops short of the right edge, so
--                it never covers buttons placed there (default 80)
--   onClose      function run by the Close button (default: hide)
--   resizable    true adds a grip in the bottom-right corner
--   minW, minH   smallest size while resizing (default w and h)
--   onResized    function(width, height) run when a resize ends
-- Returns the frame. frame.titleText is the title, frame.titleBar the
-- drag strip, frame.closeButton the Close button and frame.resizeGrip the
-- grip; frame:SetTitle(text) changes the title.
function AV.UI.FlatWindow(name, w, h, title, opts)
    opts = opts or {}
    local UI = NS.UI
    local f = CreateFrame("Frame", name, UIParent, "BackdropTemplate")
    f:SetSize(w, h)
    f:SetPoint("CENTER")
    UI.Toplevel(f)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    UI.StyleWindow(f)
    f:Hide()

    local titleBar = CreateFrame("Frame", nil, f)
    titleBar:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
    titleBar:SetPoint("TOPRIGHT", f, "TOPRIGHT", -(opts.rightInset or 80), -1)
    titleBar:SetHeight(28)
    titleBar:EnableMouse(true)
    titleBar:RegisterForDrag("LeftButton")
    titleBar:SetScript("OnDragStart", function() f:StartMoving() end)
    titleBar:SetScript("OnDragStop", function() f:StopMovingOrSizing() end)
    f.titleBar = titleBar

    f.titleText = UI.At(UI.Text(f, UI.Grad(title or ""), "GameFontNormal"), f, 12, -9)
    function f:SetTitle(text) self.titleText:SetText(UI.Grad(text or "")) end

    local close = UI.Button(f, 60, 20, "Close")
    close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -6, -5)
    close:SetFrameLevel(titleBar:GetFrameLevel() + 1)
    close:SetScript("OnClick", function()
        if opts.onClose then opts.onClose() else f:Hide() end
    end)
    f.closeButton = close

    local line = f:CreateTexture(nil, "ARTWORK")
    UI.GradTex(line, 0.8, 0.8)
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -30)
    line:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -30)

    if name then UI.CloseOnEscape(name) end

    if opts.resizable then
        pcall(f.SetResizable, f, true)
        if f.SetResizeBounds then
            local screenW = (GetScreenWidth and GetScreenWidth()) or 1600
            local screenH = (GetScreenHeight and GetScreenHeight()) or 900
            local minW, minH = opts.minW or w, opts.minH or h
            pcall(f.SetResizeBounds, f, minW, minH, math.max(minW, screenW * 0.98), math.max(minH, screenH * 0.98))
        end
        local grip = CreateFrame("Button", nil, f)
        grip:SetSize(16, 16)
        grip:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
        local gt = grip:CreateTexture(nil, "OVERLAY")
        gt:SetColorTexture(0.5, 0.5, 0.55, 1)
        gt:SetSize(10, 10)
        gt:SetPoint("BOTTOMRIGHT", grip, "BOTTOMRIGHT", -1, 1)
        grip:SetScript("OnMouseDown", function()
            pcall(f.StartSizing, f, "BOTTOMRIGHT")
        end)
        grip:SetScript("OnMouseUp", function()
            pcall(f.StopMovingOrSizing, f)
            if opts.onResized then opts.onResized(f:GetWidth(), f:GetHeight()) end
        end)
        f.resizeGrip = grip
    end
    return f
end

--------------------------------------------------------------------------
-- Scrolling list
-- Draws only the rows in view and reuses them as the list scrolls, so a
-- list of thousands of entries costs no more than a screenful. The mouse
-- wheel and a thin bar on the right scroll it.
--------------------------------------------------------------------------

-- Creates a list w by h pixels. opts:
--   rowHeight    height of one row (default 26)
--   rowStep      distance from one row's top to the next (default 28)
--   createRow    function(list, rowWidth) returning a new row frame
--   fillRow      function(row, item, index) drawing item on row
-- list:SetItems(items, keepOffset) shows a new list of items;
-- list:Refresh() redraws the rows in view; list:ScrollBy(n) and
-- list:SetOffset(n) move by or to a row; list:SetListHeight(h) changes
-- the height. list.rows holds the row frames
-- (rows[1] is the top row in view) and list.items the items.
function AV.UI.ScrollList(parent, w, h, opts)
    opts = opts or {}
    local UI = NS.UI
    local rowH, step = opts.rowHeight or 26, opts.rowStep or 28
    local list = CreateFrame("Frame", nil, parent)
    list:SetSize(w, h)
    list.items, list.rows, list.offset = {}, {}, 0
    local rowW = w - 10

    -- The bar: a dark track with a draggable light thumb, shown only when
    -- the items do not all fit.
    local bar = CreateFrame("Slider", nil, list, "BackdropTemplate")
    bar:SetOrientation("VERTICAL")
    bar:SetPoint("TOPRIGHT", list, "TOPRIGHT", 0, 0)
    bar:SetPoint("BOTTOMRIGHT", list, "BOTTOMRIGHT", 0, 0)
    bar:SetWidth(6)
    UI.Flat(bar, { 0.12, 0.12, 0.14, 1 }, { 0.12, 0.12, 0.14, 1 })
    local thumb = bar:CreateTexture(nil, "OVERLAY")
    thumb:SetColorTexture(0.55, 0.55, 0.6, 1)
    thumb:SetSize(6, 30)
    bar:SetThumbTexture(thumb)
    bar:SetMinMaxValues(0, 0)
    bar:SetValueStep(1)
    pcall(bar.SetObeyStepOnDrag, bar, true)
    bar:Hide()
    list.bar = bar
    local updating = false
    bar:SetScript("OnValueChanged", function(_, v)
        if updating then return end
        list:SetOffset(math.floor((v or 0) + 0.5))
    end)

    -- Largest offset: the one that shows the last item in the bottom row.
    function list:MaxOffset()
        return math.max(0, #self.items - self.visible)
    end

    -- Changes the list's height: as many rows as fit are drawn.
    function list:SetListHeight(newH)
        self:SetHeight(newH)
        self.visible = math.max(1, math.floor((newH + (step - rowH)) / step))
        for i = #self.rows + 1, self.visible do
            local row = opts.createRow(self, rowW)
            row:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -(i - 1) * step)
            row:Hide()
            self.rows[i] = row
        end
        if self.items then self:SetOffset(self.offset) end
    end

    function list:Refresh()
        for i, row in ipairs(self.rows) do
            local index = self.offset + i
            local item = i <= self.visible and self.items[index] or nil
            if item ~= nil then
                opts.fillRow(row, item, index)
                row:Show()
            else
                row:Hide()
            end
        end
        local maxOff = self:MaxOffset()
        updating = true
        bar:SetMinMaxValues(0, maxOff)
        bar:SetValue(self.offset)
        updating = false
        bar:SetShown(maxOff > 0)
    end

    function list:SetOffset(n)
        self.offset = math.max(0, math.min(self:MaxOffset(), math.floor(n or 0)))
        self:Refresh()
    end

    function list:ScrollBy(n)
        self:SetOffset(self.offset + n)
    end

    function list:SetItems(items, keepOffset)
        self.items = items or {}
        if not keepOffset then self.offset = 0 end
        self:SetOffset(self.offset)
    end

    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(self, delta)
        self:ScrollBy(-delta * 3)
    end)
    list:SetListHeight(h)
    return list
end

--------------------------------------------------------------------------
-- Choices that keep their value
-- The browsers read and set their choices (texture or atlas, spell
-- visual, loop or once, the category) through a small table with
-- GetValue and SetValue. These build the flat controls behind such a
-- table.
--------------------------------------------------------------------------

-- Creates joined choice buttons (NS.UI.Segment). choices is a list of
-- { value = v, text = t }, eachW the width of one button. Returns a table
-- with GetValue(), SetValue(v), frame (the buttons) and an optional
-- onChange(v) the caller sets, run when the user clicks a button. A value
-- that is not one of the buttons leaves none of them chosen.
function AV.UI.Choice(parent, choices, eachW, initial)
    local state = { value = initial }
    local seg = NS.UI.Segment(parent, choices,
        function() return state.value end,
        function(v)
            state.value = v
            if state.onChange then state.onChange(v) end
        end, eachW)
    state.frame = seg
    function state:GetValue() return self.value end
    function state:SetValue(v)
        self.value = v
        seg:Refresh()
    end
    return state
end

-- Creates a menu button (NS.UI.Dropdown) over a list of plain values.
-- labelFn(v), when given, returns the text shown for a value. Returns a
-- table with GetValue(), SetValue(v), SetOptions(list) (keeps the choice
-- when it is still in the list, otherwise picks the first), Close(),
-- frame and an optional onChange(v) the caller sets.
function AV.UI.ChoiceMenu(parent, w, options, labelFn, initial)
    local state = { options = options or {}, value = initial }
    if state.value == nil then state.value = state.options[1] end
    local dd = NS.UI.Dropdown(parent, w,
        function()
            local out = {}
            for _, o in ipairs(state.options) do
                out[#out + 1] = { value = o, text = labelFn and labelFn(o) or tostring(o) }
            end
            return out
        end,
        function() return state.value end,
        function(v)
            state.value = v
            if state.onChange then state.onChange(v) end
        end)
    state.frame = dd
    -- A long choice is shortened with "..." on the button and in the open
    -- list, so it never runs past either.
    local refresh = dd.Refresh
    function dd:Refresh()
        refresh(self)
        AV.UI.FitText(self.text, self.text:GetText(), w - 28)
    end
    dd:HookScript("OnClick", function(self)
        for _, row in ipairs(self.menu and self.menu.rows or {}) do
            if row:IsShown() then AV.UI.FitText(row:GetFontString(), row:GetFontString():GetText(), w - 16) end
        end
    end)
    dd:Refresh()
    function state:GetValue() return self.value end
    function state:SetValue(v)
        self.value = v
        dd:Refresh()
    end
    function state:SetOptions(list)
        self.options = list or {}
        local still = false
        for _, o in ipairs(self.options) do
            if o == self.value then still = true break end
        end
        if not still then self.value = self.options[1] end
        dd:Refresh()
    end
    function state:Close() NS.UI.CloseMenu() end
    return state
end

-- Adds GetChecked and SetChecked to a NS.UI.Check box whose state lives
-- in holder[key], so code written for the game's checkboxes works on it.
function AV.UI.CheckState(box, holder, key)
    function box:GetChecked() return holder[key] == true end
    function box:SetChecked(on)
        holder[key] = on and true or false
        self:Refresh()
    end
    return box
end

-- Shows faint gray text inside an empty text box (NS.UI.Edit) while it has
-- no text, such as "Search".
function AV.UI.Placeholder(box, text)
    local fs = box:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    fs:SetPoint("LEFT", box, "LEFT", 6, 0)
    fs:SetTextColor(unpack(NS.UI.MUTED))
    fs:SetText(text)
    local function update()
        if (box:GetText() or "") == "" then fs:Show() else fs:Hide() end
    end
    box:HookScript("OnTextChanged", update)
    update()
    box.placeholder = fs
    return fs
end

-- Sets text on a one-line font string, shortening it with "..." so it
-- fits in maxW pixels with a tenth to spare (text widths differ a little
-- between fonts and scales). Returns true when the text was shortened.
function AV.UI.FitText(fs, text, maxW)
    text = tostring(text or "")
    fs:SetText(text)
    if not maxW or maxW <= 0 then return false end
    maxW = maxW * 0.9
    local w = fs:GetStringWidth() or 0
    if type(w) ~= "number" or w <= maxW then return false end
    local lo, hi = 0, #text
    -- The longest start of the text that still fits with "..." after it.
    while lo < hi do
        local mid = math.floor((lo + hi + 1) / 2)
        fs:SetText(text:sub(1, mid) .. "...")
        if (fs:GetStringWidth() or 0) <= maxW then lo = mid else hi = mid - 1 end
    end
    -- Never cut a character of more than one byte (such as the middle
    -- dot) in two: step back to the start of the character.
    while lo > 0 do
        local nextByte = text:byte(lo + 1)
        if not nextByte or nextByte < 0x80 or nextByte >= 0xC0 then break end
        lo = lo - 1
    end
    fs:SetText(text:sub(1, lo) .. "...")
    return true
end

-- Creates a flat text box (NS.UI.Edit) for text that code also sets.
-- Escape puts back the text code set last; onCommit(text), when given,
-- runs when the user presses Enter or clicks away after typing. opts are
-- passed to NS.UI.Edit.
function AV.UI.Field(parent, w, onCommit, opts)
    local box
    box = NS.UI.Edit(parent, w, function() return box and box.lastText end,
        onCommit and function(text) onCommit(text) end, opts)
    box:HookScript("OnTextChanged", function(self, userInput)
        if not userInput then self.lastText = self:GetText() end
    end)
    return box
end

--------------------------------------------------------------------------
-- Kind tags
-- A small colored tag with a word in it (MODEL, TEXTURE, SPELL...), used
-- by the WA Decoder results and the Viewer's favorites.
--------------------------------------------------------------------------

AV.UI.KIND_COLORS = {
    MODEL = { 0.6, 0.4, 1 },
    TEXTURE = { 0.2, 0.75, 1 },
    ATLAS = { 0.35, 0.6, 1 },
    ICON = { 1, 0.75, 0.3 },
    FLIPBOOK = { 0.3, 1, 0.75 },
    SPELL = { 0.9, 0.9, 0.9 },
    NAME = { 0.7, 0.7, 0.75 },
}

-- Creates a tag w by 18 pixels. tag:SetKind(word) colors it for word.
function AV.UI.KindPill(parent, w)
    local pill = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    pill:SetSize(w or 84, 18)
    local text = pill:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    text:SetPoint("CENTER", pill, "CENTER", 0, 0)
    pill.text = text
    function pill:SetKind(word)
        local c = AV.UI.KIND_COLORS[word] or AV.UI.KIND_COLORS.NAME
        NS.UI.Flat(self, { c[1] * 0.25, c[2] * 0.25, c[3] * 0.25, 1 }, { c[1], c[2], c[3], 1 })
        self.text:SetTextColor(c[1], c[2], c[3])
        self.text:SetText(word)
        self.kind = word
    end
    return pill
end

--------------------------------------------------------------------------
-- Preview feedback
-- Shows that a model preview is being used: its border turns gold while
-- the mouse is over it or a drag is under way, a small gold caption in
-- its bottom right corner says what a drag or the wheel is doing
-- ("Spinning", "Sliding the view", "Size 1.35x"), and the mouse pointer
-- becomes the move pointer during a drag. The pointer goes back to normal
-- (ResetCursor) when the drag ends or the mouse leaves.
--------------------------------------------------------------------------

-- The pointer shown during a drag in a preview.
AV.UI.PREVIEW_DRAG_CURSOR = "Interface\\CURSOR\\UI-Cursor-Move"

-- Puts the pointer back to normal.
local function ResetPointer()
    if type(ResetCursor) == "function" then
        pcall(ResetCursor)
    elseif type(SetCursor) == "function" then
        pcall(SetCursor, nil)
    end
end

-- Adds the feedback to box, a framed preview box (BackdropTemplate) that
-- takes the mouse. opts (optional): borderColor, the box's normal border
-- color (default UI.PANEL_BORDER). Returns a table with:
--   caption              the caption text
--   DragStarted(text)    a drag began: gold border, move pointer, caption
--   DragStopped()        it ended: pointer and caption back, border gold
--                        only while the mouse is still over the box
--   Flash(text)          shows text in the caption for a moment (the
--                        wheel)
--   IsLit()              true while the border is gold
function AV.UI.AttachPreviewFeedback(box, opts)
    opts = opts or {}
    local UI = NS.UI
    local normal = opts.borderColor or UI.PANEL_BORDER
    local fb = { lit = false, dragging = false, flashToken = 0 }

    local layer = CreateFrame("Frame", nil, box)
    layer:SetAllPoints(box)
    layer:SetFrameLevel((box:GetFrameLevel() or 0) + 20)
    local caption = layer:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    caption:SetPoint("BOTTOMRIGHT", layer, "BOTTOMRIGHT", -8, 8)
    caption:SetJustifyH("RIGHT")
    caption:SetTextColor(unpack(UI.GOLD))
    caption:Hide()
    fb.caption, fb.layer = caption, layer

    local function SetLit(on)
        fb.lit = on and true or false
        local c = fb.lit and UI.GOLD or normal
        pcall(box.SetBackdropBorderColor, box, c[1], c[2], c[3], c[4] or 1)
    end

    function fb:IsLit() return self.lit end

    function fb:DragStarted(text)
        self.dragging = true
        self.flashToken = self.flashToken + 1
        SetLit(true)
        caption:SetText(text or "")
        caption:Show()
        if type(SetCursor) == "function" then pcall(SetCursor, AV.UI.PREVIEW_DRAG_CURSOR) end
    end

    function fb:DragStopped()
        self.dragging = false
        caption:Hide()
        ResetPointer()
        local over = box.IsMouseOver and box:IsMouseOver()
        SetLit(over and true or false)
    end

    function fb:Flash(text)
        if self.dragging then
            caption:SetText(text or "")
            return
        end
        self.flashToken = self.flashToken + 1
        local token = self.flashToken
        caption:SetText(text or "")
        caption:Show()
        if C_Timer and C_Timer.After then
            C_Timer.After(1.2, function()
                if fb.flashToken == token and not fb.dragging then caption:Hide() end
            end)
        end
    end

    box:HookScript("OnEnter", function() SetLit(true) end)
    box:HookScript("OnLeave", function()
        if not fb.dragging then
            SetLit(false)
            ResetPointer()
        end
    end)
    return fb
end

--------------------------------------------------------------------------
-- Favorites
-- The pieces every "Save to favorites" uses: a star that marks a
-- favorite model in a list, the save row (a name box, a category menu
-- and the Save button), the small window that names a new category, and
-- the question asked when a model is already a favorite.
--------------------------------------------------------------------------

-- The short prompt shown when Save to favorites is clicked with no name
-- typed.
AV.FavoriteNameHint = "Type your own name first. The faded one is a suggestion."
-- The category menu's last line, which makes a new category.
AV.NEW_CATEGORY = "New category..."

-- Shows text on the font string fs in color (default gold) for seconds
-- (default 4), then puts back fs.normalText in fs.normalColor (set by the
-- caller; default the text and gray it had). A newer flash replaces an
-- older one.
function AV.UI.FlashText(fs, text, color, seconds)
    if fs.normalText == nil then fs.normalText = fs:GetText() end
    fs.normalColor = fs.normalColor or { fs:GetTextColor() }
    fs:SetText(text)
    fs:SetTextColor(unpack(color or NS.UI.GOLD))
    fs.flashSerial = (fs.flashSerial or 0) + 1
    local serial = fs.flashSerial
    if C_Timer and C_Timer.After then
        C_Timer.After(seconds or 4, function()
            if fs.flashSerial ~= serial then return end
            fs:SetText(fs.normalText)
            fs:SetTextColor(unpack(fs.normalColor))
        end)
    end
end

-- Creates a small gold star texture (size pixels, default 12) on parent,
-- hidden. Marks a favorite model in a list.
function AV.UI.FavoriteStar(parent, size)
    local star = parent:CreateTexture(nil, "OVERLAY")
    star:SetSize(size or 12, size or 12)
    local ok, set = pcall(star.SetAtlas, star, "auctionhouse-icon-favorite")
    if not ok or set == false then
        star:SetTexture("Interface\\Common\\ReputationStar")
        star:SetTexCoord(0, 0.5, 0, 0.5)
    end
    star:Hide()
    return star
end

-- Creates a small star in the addon's colors (size pixels, default 12)
-- on parent, hidden: the favorite star's shape, drawn gray and tinted
-- from UI.A at its left to UI.B at its right. Marks one of Nyx's Picks in
-- a list.
function AV.UI.PickStar(parent, size)
    local UI = NS.UI
    local star = AV.UI.FavoriteStar(parent, size)
    pcall(star.SetDesaturated, star, true)
    local a, b = UI.A, UI.B
    local ok = CreateColor and pcall(star.SetGradient, star, "HORIZONTAL",
        CreateColor(a.r, a.g, a.b, 1), CreateColor(b.r, b.g, b.b, 1))
    if not ok then pcall(star.SetVertexColor, star, a.r, a.g, a.b, 1) end
    star.isPickStar = true
    return star
end

-- Window that names a new category. Built on first use.
local CategoryPrompt = {}
AV.UI.FavoriteCategoryPrompt = CategoryPrompt

-- Builds the window: a line of help, a name box, Save and Cancel.
function CategoryPrompt:Build()
    local UI = NS.UI
    local frame = AV.UI.FlatWindow("NyxStudioNewCategory", 340, 150, "New category", {
        onClose = function() CategoryPrompt:Cancel() end,
    })
    self.frame = frame
    self.help = UI.At(UI.Text(frame, "Name the group, such as Cool Shaman Spells. Your favorites list is sorted by these groups.", nil, UI.LABEL, 316), frame, 12, -42)
    self.nameBox = UI.At(AV.UI.Field(frame, 316, function() CategoryPrompt:Save() end), frame, 12, -84)
    self.saveButton = UI.Button(frame, 90, 22, "Save")
    self.saveButton:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -12, 12)
    self.saveButton:SetScript("OnClick", function() CategoryPrompt:Save() end)
    self.cancelButton = UI.Button(frame, 90, 22, "Cancel")
    self.cancelButton:SetPoint("RIGHT", self.saveButton, "LEFT", -8, 0)
    self.cancelButton:SetScript("OnClick", function() CategoryPrompt:Cancel() end)
end

-- Opens the window. onDone(category) runs with the typed name on Save;
-- onCancel() runs on Cancel or Close.
function CategoryPrompt:Show(onDone, onCancel)
    if not self.frame then self:Build() end
    self.onDone, self.onCancel = onDone, onCancel
    self.nameBox:SetText("")
    self.frame:Show()
    pcall(self.nameBox.SetFocus, self.nameBox)
end

-- Saves the typed name (nothing happens without one) and closes.
function CategoryPrompt:Save()
    local name = (self.nameBox:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" or name == AV.NEW_CATEGORY then
        NS.Print("type a name for the category first.")
        return
    end
    local done = self.onDone
    self.onDone, self.onCancel = nil, nil
    self.frame:Hide()
    if done then done(name) end
end

-- Closes without a new category.
function CategoryPrompt:Cancel()
    local cancel = self.onCancel
    self.onDone, self.onCancel = nil, nil
    if self.frame then self.frame:Hide() end
    if cancel then cancel() end
end

-- Creates the save row on parent: a name box nameW wide, a category menu
-- categoryW wide and a Save to favorites button saveW wide, side by side.
-- opts:
--   nameW, categoryW, saveW   widths (defaults 170, 120 and 124)
--   onSave(name, category)    runs when Save is clicked with a name
--   onNeedName(text)          shows the prompt when no name was typed
--                             (default: a chat line)
--   stacked                   true puts the Save button under the name
--                             box, for a narrow column
-- The name must be typed: Save does nothing but prompt while the box is
-- empty or still holds the name the code suggested (SetSuggestion).
-- Returns the row, with nameBox, categoryMenu, saveButton,
-- SetSuggestion(text), GetTypedName() and RefreshCategories().
function AV.UI.FavoriteSaveRow(parent, opts)
    opts = opts or {}
    local UI = NS.UI
    local nameW, catW, saveW = opts.nameW or 170, opts.categoryW or 120, opts.saveW or 124
    local row = CreateFrame("Frame", nil, parent)
    if opts.stacked then
        row:SetSize(nameW + catW + 8, 46)
    else
        row:SetSize(nameW + catW + saveW + 16, 20)
    end

    row.nameBox = UI.At(AV.UI.Field(row, nameW), row, 0, 0)
    UI.Tooltip(row.nameBox, "Name", "Give the favorite your own name before you save it.")

    -- The category menu: the categories already used, then "New
    -- category...", which asks for a name and selects it.
    local function options()
        local list = AV.FavoriteCategories and AV.FavoriteCategories() or { AV.FAVORITES_CATEGORY }
        list[#list + 1] = AV.NEW_CATEGORY
        return list
    end
    row.categoryMenu = AV.UI.ChoiceMenu(row, catW, options(), nil, AV.FAVORITES_CATEGORY)
    row.categoryMenu.frame:SetPoint("LEFT", row.nameBox, "RIGHT", 8, 0)
    UI.Tooltip(row.categoryMenu.frame, "Category", "The group the favorite is listed under. Pick New category... to make your own.")
    local lastCategory = AV.FAVORITES_CATEGORY
    row.categoryMenu.onChange = function(v)
        if v ~= AV.NEW_CATEGORY then
            lastCategory = v
            return
        end
        row.categoryMenu:SetValue(lastCategory)
        CategoryPrompt:Show(function(name)
            local category = AV.AddFavoriteCategory and AV.AddFavoriteCategory(name) or name
            row:RefreshCategories()
            row.categoryMenu:SetValue(category)
            lastCategory = category
        end)
    end

    row.saveButton = UI.Button(row, saveW, 20, "Save to favorites")
    if opts.stacked then
        row.saveButton:SetPoint("TOPLEFT", row.nameBox, "BOTTOMLEFT", 0, -6)
    else
        row.saveButton:SetPoint("LEFT", row.categoryMenu.frame, "RIGHT", 8, 0)
    end
    row.saveButton:SetScript("OnClick", function()
        local name = row:GetTypedName()
        if not name then
            if opts.onNeedName then opts.onNeedName(AV.FavoriteNameHint) else NS.Print(AV.FavoriteNameHint) end
            pcall(row.nameBox.SetFocus, row.nameBox)
            return
        end
        if opts.onSave then opts.onSave(name, row.categoryMenu:GetValue()) end
    end)

    -- Puts a suggested name in the box, faded, so it does not look like a
    -- name already given. A suggestion is not a typed name; the text turns
    -- white as soon as the player types.
    function row:SetSuggestion(text)
        self.nameBox:SetText(text or "")
        self:ShowTyped(false)
    end

    -- Colors the name box text: white for a typed name, faded for the
    -- suggestion.
    function row:ShowTyped(typed)
        local c = typed and { 1, 1, 1 } or (NS.UI.MUTED or { 0.6, 0.6, 0.65 })
        pcall(self.nameBox.SetTextColor, self.nameBox, c[1], c[2], c[3])
    end
    row.nameBox:HookScript("OnTextChanged", function(_, userInput)
        if userInput then row:ShowTyped(row:GetTypedName() ~= nil) end
    end)

    -- Returns the typed name, trimmed, or nil while the box is empty or
    -- holds the suggestion untouched.
    function row:GetTypedName()
        local text = (self.nameBox:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
        local suggested = (self.nameBox.lastText or ""):gsub("^%s+", ""):gsub("%s+$", "")
        if text == "" or text == suggested then return nil end
        return text
    end

    -- Reads the categories again (another save may have added one).
    function row:RefreshCategories()
        self.categoryMenu:SetOptions(options())
        if self.categoryMenu:GetValue() == AV.NEW_CATEGORY then self.categoryMenu:SetValue(AV.FAVORITES_CATEGORY) end
    end

    return row
end

-- The question asked when a model is saved that is already a favorite.
local Overwrite = {}
AV.UI.FavoriteOverwrite = Overwrite

AV.FavoriteOverwriteText = "This model is already in your favorites. Overwrite it or save a new version?"

-- Builds the window: the question, which favorite Overwrite replaces,
-- and the buttons Overwrite, Save new version and Cancel.
function Overwrite:Build()
    local UI = NS.UI
    local frame = AV.UI.FlatWindow("NyxStudioFavoriteOverwrite", 400, 160, "Already a favorite", {
        onClose = function() Overwrite:Hide() end,
    })
    self.frame = frame
    self.question = UI.At(UI.Text(frame, AV.FavoriteOverwriteText, nil, nil, 376), frame, 12, -42)
    self.which = UI.At(UI.Text(frame, "", nil, UI.MUTED, 376), frame, 12, -80)
    self.cancelButton = UI.Button(frame, 80, 22, "Cancel")
    self.cancelButton:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -12, 12)
    self.cancelButton:SetScript("OnClick", function() Overwrite:Hide() end)
    self.newButton = UI.Button(frame, 140, 22, "Save new version")
    self.newButton:SetPoint("RIGHT", self.cancelButton, "LEFT", -8, 0)
    self.newButton:SetScript("OnClick", function() Overwrite:Choose("new") end)
    self.overwriteButton = UI.Button(frame, 100, 22, "Overwrite")
    self.overwriteButton:SetPoint("RIGHT", self.newButton, "LEFT", -8, 0)
    self.overwriteButton:SetScript("OnClick", function() Overwrite:Choose("overwrite") end)
end

-- Asks about saving a model that existing (its saved favorites, oldest
-- first) already holds. Overwrite runs onOverwrite(record) with the
-- newest of them; Save new version runs onNewVersion(); Cancel runs
-- nothing.
function Overwrite:Ask(existing, onOverwrite, onNewVersion)
    if not self.frame then self:Build() end
    local newest = existing[#existing]
    self.target, self.onOverwrite, self.onNewVersion = newest, onOverwrite, onNewVersion
    local name = tostring(newest and newest.name or "")
    if #existing > 1 then
        self.which:SetText("You have " .. #existing .. " versions of it. Overwrite replaces the newest, \"" .. name .. "\".")
    else
        self.which:SetText("Overwrite replaces \"" .. name .. "\".")
    end
    self.frame:Show()
end

-- Runs the chosen answer ("overwrite" or "new") and closes the window.
function Overwrite:Choose(answer)
    local target, onOverwrite, onNewVersion = self.target, self.onOverwrite, self.onNewVersion
    self:Hide()
    if answer == "overwrite" and onOverwrite then onOverwrite(target) end
    if answer == "new" and onNewVersion then onNewVersion() end
end

-- Closes the window and forgets the question.
function Overwrite:Hide()
    self.target, self.onOverwrite, self.onNewVersion = nil, nil, nil
    if self.frame then self.frame:Hide() end
end

--------------------------------------------------------------------------
-- Applies to: a line on a tool's heading row that says who its settings
-- are for (this character, all your characters, or one spec).
--------------------------------------------------------------------------

-- Puts the line to the right of heading's description (or of heading).
-- textFn returns the words after "Applies to:". Returns the line; its
-- Refresh() reads textFn again, and it refreshes each time page shows.
-- Set line.limit to a function returning a frame the line must stop
-- before (see FitBeforeLimit).
function AV.UI.AppliesTo(page, heading, textFn)
    local UI = NS.UI
    local fs = page:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("LEFT", heading.desc or heading, "RIGHT", 20, 0)
    function fs:Refresh()
        local ok, text = pcall(textFn)
        if not ok or type(text) ~= "string" or text == "" then
            self:SetText("")
            return
        end
        local g = UI.GOLD or { 1, 0.82, 0 }
        self:SetText(("|cff%02x%02x%02xApplies to:|r %s"):format(
            math.floor((g[1] or 1) * 255), math.floor((g[2] or 0.82) * 255), math.floor((g[3] or 0) * 255), text))
        self:FitBeforeLimit()
    end
    -- When fs.limit (a function returning a frame) gives a shown frame on
    -- the same row, the line is cut short (ending in "...") so it stops
    -- before that frame; otherwise it is as wide as its text.
    function fs:FitBeforeLimit()
        pcall(self.SetWidth, self, 0)
        pcall(self.SetWordWrap, self, false)
        local limitFrame = type(self.limit) == "function" and self.limit() or nil
        if not (limitFrame and limitFrame.IsShown and limitFrame:IsShown()) then return end
        local left, stop = self:GetLeft(), limitFrame:GetLeft()
        local natural = self:GetStringWidth()
        if type(left) ~= "number" or type(stop) ~= "number" or type(natural) ~= "number" then return end
        local room = stop - 8 - left
        if room > 0 and natural > room then pcall(self.SetWidth, self, room) end
    end
    if page.HookScript then
        page:HookScript("OnShow", function()
            fs:Refresh()
            -- Positions are known once the page has drawn.
            if C_Timer and C_Timer.After then C_Timer.After(0, function() fs:Refresh() end) end
        end)
    end
    fs:Refresh()
    return fs
end
