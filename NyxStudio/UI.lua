-- NyxStudio/UI.lua
-- Last updated: December 24, 2026 12:29am Pacific
--
-- The widget kit every NyxStudio page is built from: the flat dark look
-- with the aurora gradient, buttons, checkboxes, text boxes, menus, joined
-- choice buttons, sliders, color swatches, anchor point grids, sub-tabs,
-- list rows, preset chips and the save bar. Everything is published
-- under NS.UI.
--
-- Most controls take a getter and a setter. The getter returns the value
-- to show; the setter is called with the new value when the user changes
-- it. Every such control has :Refresh(), which redraws it from the
-- getter. UI.Refresh(list) refreshes a list of controls.

local ADDON_NAME, NS = ...

NS.UI = NS.UI or {}
local UI = NS.UI

--------------------------------------------------------------------------
-- Colors
--------------------------------------------------------------------------

UI.FLAT = "Interface\\Buttons\\WHITE8x8"
UI.WINDOW_BG = { 0.06, 0.06, 0.06, 1 }
UI.PANEL_BG = { 0.09, 0.09, 0.10, 1 }
UI.PANEL_BORDER = { 0.16, 0.16, 0.18, 1 }
UI.BORDER = { 0, 0, 0, 1 }
UI.BUTTON_BG = { 0.02, 0.02, 0.02, 1 }
UI.BUTTON_BORDER = { 0.2, 0.2, 0.2, 1 }
UI.SELECTED_BG = { 0.06, 0.16, 0.18, 1 }
UI.SELECTED_BORDER = { 0.2, 0.75, 0.8, 1 }
UI.ROW_BG = { 0.07, 0.07, 0.08, 1 }
UI.ROW_BORDER = { 0.13, 0.13, 0.15, 1 }
UI.DRAWER_BG = { 0.05, 0.08, 0.09, 1 }
UI.FIELD_BG = { 0.03, 0.03, 0.035, 1 }
UI.FIELD_BORDER = { 0.22, 0.22, 0.25, 1 }
UI.LABEL = { 0.62, 0.62, 0.66 }
UI.MUTED = { 0.5, 0.5, 0.54 }
UI.GREEN = { 0.35, 0.9, 0.5 }
UI.GOLD = { 1, 0.82, 0 }
UI.RED = { 1, 0.4, 0.4 }
UI.DISABLED_ALPHA = 0.4
local HOVER_FALLBACK = { 0.09, 0.52, 0.82, 1 }

-- The two ends of every gradient line, underline and checkmark.
UI.A = { r = 0.2, g = 1, b = 0.8 }
UI.B = { r = 0.6, g = 0.4, b = 1 }

-- Gradient text runs teal, blue, purple, lavender (NyxKnacks runs the
-- other way).
UI.Stops = {
    { r = 0x33, g = 0xff, b = 0xcc }, { r = 0x33, g = 0x99, b = 0xff },
    { r = 0x99, g = 0x66, b = 0xff }, { r = 0xcc, g = 0x99, b = 0xff },
}

local function lerp(a, b, t) return math.floor(a + (b - a) * t + 0.5) end

-- Returns text colored letter by letter along the gradient. Empty or
-- non-string text is returned unchanged.
function UI.Grad(text, stops)
    stops = stops or UI.Stops
    if type(text) ~= "string" or text == "" then return text end
    local n, segs, out = #text, #stops - 1, {}
    for i = 1, n do
        local t = n > 1 and (i - 1) / (n - 1) or 0
        local s = math.min(math.floor(t * segs) + 1, segs)
        local f = t * segs - (s - 1)
        local c1, c2 = stops[s], stops[s + 1]
        out[i] = ("|cff%02x%02x%02x%s|r"):format(lerp(c1.r, c2.r, f), lerp(c1.g, c2.g, f), lerp(c1.b, c2.b, f), text:sub(i, i))
    end
    return table.concat(out)
end

-- Fills texture t with a left-to-right gradient. With no colors given it
-- runs from UI.A to UI.B.
function UI.GradTex(t, alphaA, alphaB, c1, c2)
    c1, c2 = c1 or UI.A, c2 or UI.B
    t:SetColorTexture(1, 1, 1, 1)
    pcall(t.SetGradient, t, "HORIZONTAL",
        CreateColor and CreateColor(c1.r, c1.g, c1.b, alphaA or 1) or { r = c1.r, g = c1.g, b = c1.b, a = alphaA or 1 },
        CreateColor and CreateColor(c2.r, c2.g, c2.b, alphaB or 1) or { r = c2.r, g = c2.g, b = c2.b, a = alphaB or 1 })
end

-- Returns "#RRGGBB" for r, g and b from 0 to 1.
function UI.Hex(r, g, b)
    local function c(v) return math.max(0, math.min(255, math.floor((tonumber(v) or 0) * 255 + 0.5))) end
    return ("#%02X%02X%02X"):format(c(r), c(g), c(b))
end

-- Reads "#RRGGBB" or "RRGGBB" and returns r, g and b from 0 to 1, or nil.
function UI.ParseHex(text)
    if type(text) ~= "string" then return nil end
    local h = text:gsub("%s", ""):gsub("^#", "")
    if not h:match("^%x%x%x%x%x%x$") then return nil end
    return tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255
end

--------------------------------------------------------------------------
-- ElvUI and backdrops
--------------------------------------------------------------------------

-- Returns ElvUI's engine table when ElvUI is loaded, or nil.
function UI.GetElvUI()
    if not NS.IsElvUILoaded() then return nil end
    return ElvUI[1]
end

-- Returns the border color for a hovered control: ElvUI's value color
-- when ElvUI is loaded, otherwise a blue.
function UI.HoverColor()
    local E = UI.GetElvUI()
    local c = E and E.media and E.media.rgbvaluecolor
    if type(c) == "table" and type(c.r) == "number" then
        return c.r, c.g, c.b, 1
    end
    return unpack(HOVER_FALLBACK)
end

-- Gives a frame a flat background and a one-pixel border.
function UI.Flat(frame, bg, border)
    pcall(frame.SetBackdrop, frame, { bgFile = UI.FLAT, edgeFile = UI.FLAT, edgeSize = 1 })
    pcall(frame.SetBackdropColor, frame, unpack(bg or UI.WINDOW_BG))
    pcall(frame.SetBackdropBorderColor, frame, unpack(border or UI.BORDER))
end

-- Gives a window ElvUI's default template when ElvUI is loaded, otherwise
-- the flat window style.
function UI.StyleWindow(frame)
    local E = UI.GetElvUI()
    if E and frame.SetTemplate and pcall(frame.SetTemplate, frame, "Default") then
        return
    end
    UI.Flat(frame)
end

-- Makes a window come to the front when shown or clicked, and makes its
-- whole area take the mouse: clicks and the mouse wheel over any empty
-- part of the window stop at the window instead of reaching the game
-- world behind it.
function UI.Toplevel(frame)
    frame:SetFrameStrata("DIALOG")
    frame:SetToplevel(true)
    frame:EnableMouse(true)
    pcall(frame.EnableMouseWheel, frame, true)
    frame:HookScript("OnShow", frame.Raise)
end

--------------------------------------------------------------------------
-- Escape
-- Escape closes NyxStudio's windows one at a time, the one shown last
-- first. The windows are not put in the game's UISpecialFrames list,
-- because the game hides every window in that list whenever a center
-- panel opens (the spellbook, the talents), and nothing is added to the
-- game's own Escape handling: addon code that changes the game's lists
-- can taint the game's Escape code, which the game then blocks (for
-- example when Escape stops a cast).
-- Instead a small invisible frame takes the keyboard while one of the
-- windows is shown. Out of combat it keeps Escape and hides the newest
-- window, and passes every other key on to the game. In combat the game
-- does not let addon code keep keys (SetPropagateKeyboardInput is
-- restricted), so every key, Escape too, passes on and the windows stay
-- open.
--------------------------------------------------------------------------

local escapeNames = {}
local shownOrder = setmetatable({}, { __mode = "k" })
local orderHooked = setmetatable({}, { __mode = "k" })
local showCount = 0
local catcher, catcherWaiting

-- Returns true while the player is in combat.
local function InCombat()
    return type(InCombatLockdown) == "function" and InCombatLockdown() and true or false
end

-- Lets the catcher pass keys on to the game (on) or keep them, outside
-- combat only.
local function PassKeys(on)
    if catcher and not InCombat() then pcall(catcher.SetPropagateKeyboardInput, catcher, on and true or false) end
end

-- Returns true while any window Escape closes is shown.
local function AnyEscapeWindowShown()
    for _, name in ipairs(escapeNames) do
        local f = _G[name]
        if type(f) == "table" and f.IsShown and f:IsShown() then return true end
    end
    return false
end

local UpdateCatcher

-- Creates the catcher the first time it is needed, outside combat (in
-- combat it is made once combat ends). It sits in the lowest strata, so
-- the game's own dialogs get Escape before it.
local function GetCatcher()
    if catcher then return catcher end
    if InCombat() then
        if not catcherWaiting then
            catcherWaiting = CreateFrame("Frame")
            catcherWaiting:RegisterEvent("PLAYER_REGEN_ENABLED")
            catcherWaiting:SetScript("OnEvent", function(self)
                self:UnregisterAllEvents()
                catcherWaiting = nil
                UpdateCatcher()
            end)
        end
        return nil
    end
    local f = CreateFrame("Frame", nil, UIParent)
    f:SetFrameStrata("BACKGROUND")
    f:SetSize(1, 1)
    f:Hide()
    catcher = f
    PassKeys(true)
    pcall(f.EnableKeyboard, f, true)
    f:SetScript("OnKeyDown", function(_, key)
        if InCombat() then return end
        if key == "ESCAPE" and UI.CloseTopWindow() then
            PassKeys(false)
            -- Keys pass on again from the next frame, so the catcher never
            -- keeps keys when combat starts.
            if C_Timer and C_Timer.After then C_Timer.After(0, function() PassKeys(true) end) end
        else
            PassKeys(true)
        end
        UpdateCatcher()
    end)
    -- Combat is about to start: keys pass on, whatever happened last.
    f:RegisterEvent("PLAYER_REGEN_DISABLED")
    f:SetScript("OnEvent", function() PassKeys(true) end)
    return f
end

-- Shows the catcher while a window Escape closes is shown, and hides it
-- otherwise. Each window's OnShow and OnHide run it, and so does every key
-- the catcher gets, in case a window's own scripts were replaced.
function UpdateCatcher()
    local shown = AnyEscapeWindowShown()
    local f = shown and GetCatcher() or catcher
    if f then f:SetShown(shown) end
end

-- Notes the order frame is shown in, from now on, and keeps the catcher
-- in step with it.
local function TrackShowOrder(frame)
    if type(frame) ~= "table" or orderHooked[frame] or type(frame.HookScript) ~= "function" then return end
    orderHooked[frame] = true
    frame:HookScript("OnShow", function(f)
        showCount = showCount + 1
        shownOrder[f] = showCount
        UpdateCatcher()
    end)
    frame:HookScript("OnHide", function() UpdateCatcher() end)
    if frame:IsShown() then
        showCount = showCount + 1
        shownOrder[frame] = showCount
    end
end

-- Cancels a NyxStudio question box (a StaticPopup whose name starts with
-- "NYXSTUDIO") that is on screen, as its Cancel button would, so Escape
-- answers the question before it closes the window behind it. Returns
-- true when one was cancelled.
function UI.CancelOpenPopup()
    if type(StaticPopupDialogs) ~= "table" or type(StaticPopup_Visible) ~= "function" then return false end
    for which, info in pairs(StaticPopupDialogs) do
        if type(which) == "string" and which:find("^NYXSTUDIO") then
            local ok, frame = pcall(StaticPopup_Visible, which)
            if ok and frame then
                local data = type(frame) == "table" and frame.data or nil
                if type(info) == "table" and type(info.OnCancel) == "function" then
                    pcall(info.OnCancel, frame, data, "clicked")
                end
                if type(StaticPopup_Hide) == "function" then pcall(StaticPopup_Hide, which, data)
                elseif type(frame) == "table" and frame.Hide then frame:Hide() end
                return true
            end
        end
    end
    return false
end

-- Hides the NyxStudio window (of those UI.CloseOnEscape lists) that was
-- shown last. Returns true when one was hidden. A NyxStudio question box
-- on screen is cancelled first instead (UI.CancelOpenPopup).
function UI.CloseTopWindow()
    if UI.CancelOpenPopup() then return true end
    local best, bestOrder
    for _, name in ipairs(escapeNames) do
        local f = _G[name]
        if type(f) == "table" and f.IsShown and f:IsShown() then
            TrackShowOrder(f)
            local o = shownOrder[f] or 0
            if not best or o > bestOrder then best, bestOrder = f, o end
        end
    end
    if best then
        best:Hide()
        return true
    end
    return false
end

-- Returns true when Escape closes the window named name.
function UI.ClosesOnEscape(name)
    for _, n in ipairs(escapeNames) do
        if n == name then return true end
    end
    return false
end

-- Returns the keyboard frame that catches Escape (nil before a window
-- needed it). Used by tests.
function UI.EscapeCatcher()
    return catcher
end

-- Makes Escape close the window named name (see the notes above).
function UI.CloseOnEscape(name)
    if UI.ClosesOnEscape(name) then return end
    table.insert(escapeNames, name)
    TrackShowOrder(_G[name])
    UpdateCatcher()
end

--------------------------------------------------------------------------
-- Basics
--------------------------------------------------------------------------

-- Places f at x, y from the top left of parent and returns f.
function UI.At(f, parent, x, y)
    f:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    return f
end

-- Creates a text line. width makes it wrap; color is { r, g, b }.
function UI.Text(parent, text, font, color, width, justify)
    local fs = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    if width then fs:SetWidth(width) end
    fs:SetJustifyH(justify or "LEFT")
    if color then fs:SetTextColor(unpack(color)) end
    fs:SetText(text)
    return fs
end

-- Creates a page heading in gradient text at the top left of page, with an
-- optional gray description to its right. Returns the heading.
function UI.Heading(page, title, desc)
    local h = UI.At(UI.Text(page, UI.Grad(title), "GameFontNormalLarge"), page, 0, 0)
    if desc then
        local d = UI.Text(page, desc, nil, UI.LABEL)
        d:SetPoint("LEFT", h, "RIGHT", 12, -1)
        h.desc = d
    end
    return h
end

-- Creates a flat panel.
function UI.Panel(parent, w, h)
    local p = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    p:SetSize(w, h)
    UI.Flat(p, UI.PANEL_BG, UI.PANEL_BORDER)
    return p
end

-- A small heading inside a panel: gold text with a thin gradient rule
-- under it, w wide. Returns the text.
function UI.Section(parent, text, x, y, w)
    local fs = UI.At(UI.Text(parent, text, "GameFontNormal"), parent, x, y)
    local rule = parent:CreateTexture(nil, "ARTWORK")
    UI.GradTex(rule, 0.55, 0)
    rule:SetHeight(1)
    rule:SetWidth(w)
    rule:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y - 16)
    fs.rule = rule
    return fs
end

-- A gray label at x and the control at x + labelW on the same line.
-- Returns the label.
function UI.Row(panel, y, label, control, x, labelW)
    x, labelW = x or 14, labelW or 120
    local fs = UI.At(UI.Text(panel, label, nil, UI.LABEL), panel, x, y - 4)
    control:SetPoint("TOPLEFT", panel, "TOPLEFT", x + labelW, y)
    return fs
end

-- A picture with a one-pixel border. Returns the frame; frame.texture is
-- the picture.
function UI.Picture(parent, w, h, path)
    local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    f:SetSize(w, h)
    UI.Flat(f, { 0.02, 0.02, 0.03, 1 }, { 0.25, 0.25, 0.3, 1 })
    local t = f:CreateTexture(nil, "ARTWORK")
    t:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
    t:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1)
    if path then pcall(t.SetTexture, t, path) end
    f.texture = t
    return f
end

-- Shows a tooltip with a title and wrapped text when the mouse is over
-- widget. Keeps the widget's own hover look.
function UI.Tooltip(widget, title, text)
    -- Kept on the widget too, so a test can read every tooltip's words.
    rawset(widget, "nyxTip", { title = title, text = text })
    widget:HookScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(title)
        local body = type(text) == "function" and text() or text
        if body then GameTooltip:AddLine(body, 1, 1, 1, true) end
        if rawget(self, "nyxClassTip") then GameTooltip:AddLine(UI.CLASS_COLOR_TIP, 0.6, 0.85, 1, true) end
        GameTooltip:Show()
    end)
    widget:HookScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)
end

-- Calls :Refresh() on every control in list that has one.
function UI.Refresh(list)
    for _, c in ipairs(list or {}) do
        if type(c) == "table" and type(c.Refresh) == "function" then pcall(c.Refresh, c) end
    end
end

--------------------------------------------------------------------------
-- Buttons and checkboxes
--------------------------------------------------------------------------

-- Creates a flat black button with centered text. The border lights up
-- under the mouse; a disabled button is drawn faded. btn:SetSelected(on)
-- gives it the chosen look. Callers that set their own OnEnter or OnLeave
-- call btn:HoverOn() and btn:HoverOff() from it.
function UI.Button(parent, w, h, text, selected)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(w, h)
    local fs = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    fs:SetPoint("CENTER", b, "CENTER", 0, 0)
    fs:SetWordWrap(false)
    b:SetFontString(fs)
    b:SetText(text)
    function b:SetSelected(on)
        self.selected = on and true or false
        UI.Flat(self, self.selected and UI.SELECTED_BG or UI.BUTTON_BG, self.selected and UI.SELECTED_BORDER or UI.BUTTON_BORDER)
    end
    function b:HoverOn()
        if self:IsEnabled() then pcall(self.SetBackdropBorderColor, self, UI.HoverColor()) end
    end
    function b:HoverOff()
        pcall(self.SetBackdropBorderColor, self, unpack(self.selected and UI.SELECTED_BORDER or UI.BUTTON_BORDER))
    end
    b:SetSelected(selected)
    b:SetScript("OnEnter", b.HoverOn)
    b:SetScript("OnLeave", b.HoverOff)
    b:SetScript("OnEnable", function(self) self:SetAlpha(1) end)
    b:SetScript("OnDisable", function(self)
        self:SetAlpha(UI.DISABLED_ALPHA)
        self:HoverOff()
    end)
    return b
end

-- Creates a flat checkbox with a label to its right. Returns the box;
-- box.label is the text.
function UI.Check(parent, label, get, set)
    local box = CreateFrame("Button", nil, parent, "BackdropTemplate")
    box:SetSize(16, 16)
    UI.Flat(box, UI.BUTTON_BG, UI.BUTTON_BORDER)
    local mark = box:CreateTexture(nil, "OVERLAY")
    mark:SetPoint("TOPLEFT", box, "TOPLEFT", 3, -3)
    mark:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -3, 3)
    UI.GradTex(mark, 1, 1)
    box.mark = mark
    local fs = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("LEFT", box, "RIGHT", 6, 0)
    fs:SetText(label or "")
    box.label = fs
    function box:Refresh()
        if get() then self.mark:Show() else self.mark:Hide() end
    end
    -- The box redraws even when the setter fails; the error is raised
    -- again afterwards so it still reaches the error list.
    box:SetScript("OnClick", function(self)
        local ok, err = pcall(set, not get())
        self:Refresh()
        if not ok then error(err, 0) end
    end)
    box:SetScript("OnEnter", function(self) pcall(self.SetBackdropBorderColor, self, UI.HoverColor()) end)
    box:SetScript("OnLeave", function(self) pcall(self.SetBackdropBorderColor, self, unpack(UI.BUTTON_BORDER)) end)
    box:SetScript("OnEnable", function(self) self:SetAlpha(1) end)
    box:SetScript("OnDisable", function(self) self:SetAlpha(UI.DISABLED_ALPHA) end)
    box:Refresh()
    return box
end

--------------------------------------------------------------------------
-- Text boxes
--------------------------------------------------------------------------

-- Creates a flat text box. get returns the text to show; set(text) is
-- called when the user presses Enter or clicks away after typing.
-- opts.numeric keeps only numbers (set receives a number, or nothing when
-- the text is not a number), opts.height and opts.multiLine change its
-- shape, opts.readOnly blocks typing.
function UI.Edit(parent, w, get, set, opts)
    opts = opts or {}
    local e = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
    e:SetSize(w, opts.height or 20)
    UI.Flat(e, UI.FIELD_BG, UI.FIELD_BORDER)
    e:SetFontObject("GameFontHighlightSmall")
    e:SetTextInsets(6, 6, opts.multiLine and 4 or 0, opts.multiLine and 4 or 0)
    e:SetAutoFocus(false)
    if opts.multiLine then e:SetMultiLine(true) end
    local dirty = false
    local function commit(self)
        if not dirty or not set then return end
        dirty = false
        local text = self:GetText()
        if opts.numeric then
            -- The box then shows the value that was kept (the setter may
            -- limit it), not the typed text.
            local n = tonumber(text)
            if n then set(n) end
            self:Refresh()
        else
            set(text)
        end
    end
    function e:Refresh()
        local v = get and get()
        self:SetText(v == nil and "" or tostring(v))
        -- A long text shows from its start, not its end, until clicked.
        if self.SetCursorPosition and not (self.HasFocus and self:HasFocus()) then self:SetCursorPosition(0) end
        dirty = false
    end
    e:SetScript("OnTextChanged", function(self, userInput)
        if userInput then dirty = true end
        if opts.readOnly and userInput then self:Refresh() end
    end)
    e:SetScript("OnEnterPressed", function(self)
        if not opts.multiLine then
            commit(self)
            self:ClearFocus()
        end
    end)
    e:SetScript("OnEscapePressed", function(self)
        self:Refresh()
        self:ClearFocus()
    end)
    e:SetScript("OnEditFocusLost", function(self) commit(self) end)
    e:Refresh()
    return e
end

--------------------------------------------------------------------------
-- Menus
-- A menu button shows the current choice and a small down triangle. Click
-- it for a list of choices. choices is a list of { value = v, text = t }
-- or a function returning one.
--------------------------------------------------------------------------

local openMenu

-- Closes the menu list that is open, if any.
function UI.CloseMenu()
    if openMenu then openMenu:Hide() end
    openMenu = nil
end

local function ChoiceList(choices)
    if type(choices) == "function" then return choices() or {} end
    return choices or {}
end

-- Creates a menu button. opts (optional): maxRows, the most choices the
-- open list shows at once; the mouse wheel over the list scrolls the
-- rest, and a thin bar on its right shows where it is.
-- menuWidth makes the open list wider than the button, for long choices.
-- The open list also widens to fit its longest choice, up to
-- UI.MENU_MAX_WIDTH, so no choice is cut off.
-- A choice with a tip field shows it as a tooltip when pointed at.
-- opts.placeholder is shown (muted) while the value matches no choice.
UI.MENU_MAX_WIDTH = 480
function UI.Dropdown(parent, w, choices, get, set, opts)
    local maxRows = opts and tonumber(opts.maxRows) or nil
    local menuWidth = opts and tonumber(opts.menuWidth) or nil
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(w, 20)
    UI.Flat(b, UI.BUTTON_BG, UI.BUTTON_BORDER)
    local fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("LEFT", b, "LEFT", 8, 0)
    fs:SetPoint("RIGHT", b, "RIGHT", -20, 0)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    b.text = fs
    for i, wd in ipairs({ 7, 5, 3, 1 }) do
        local t = b:CreateTexture(nil, "OVERLAY")
        t:SetColorTexture(0.75, 0.75, 0.8, 1)
        t:SetSize(wd, 1)
        t:SetPoint("TOP", b, "TOPRIGHT", -11, -8 - i)
    end
    function b:Refresh()
        local v = get()
        local shown = ""
        for _, c in ipairs(ChoiceList(choices)) do
            if c.value == v then shown = c.text end
        end
        local placeholder = opts and opts.placeholder
        if shown == "" and placeholder then
            self.text:SetText(placeholder)
            self.text:SetTextColor(UI.MUTED[1], UI.MUTED[2], UI.MUTED[3])
            return
        end
        if shown == "" and v ~= nil and type(v) ~= "table" then shown = tostring(v) end
        self.text:SetText(shown)
        if placeholder then self.text:SetTextColor(1, 1, 1) end
    end
    b:SetScript("OnEnter", function(self) pcall(self.SetBackdropBorderColor, self, UI.HoverColor()) end)
    b:SetScript("OnLeave", function(self) pcall(self.SetBackdropBorderColor, self, unpack(UI.BUTTON_BORDER)) end)
    b:SetScript("OnEnable", function(self) self:SetAlpha(1) end)
    b:SetScript("OnDisable", function(self) self:SetAlpha(UI.DISABLED_ALPHA) end)
    b:SetScript("OnClick", function(self)
        if openMenu and openMenu.owner == self then UI.CloseMenu() return end
        UI.CloseMenu()
        local list = ChoiceList(choices)
        local menu = self.menu
        if not menu then
            menu = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
            UI.Flat(menu, UI.PANEL_BG, UI.SELECTED_BORDER)
            menu:SetFrameStrata("FULLSCREEN_DIALOG")
            menu:SetClampedToScreen(true)
            menu:EnableMouse(true)
            menu:EnableMouseWheel(true)
            -- Escape closes the open menu, not the window under it. Other
            -- keys pass on to the game. (Out of combat only: the game
            -- protects keyboard passing in combat.)
            if menu.EnableKeyboard and not (InCombatLockdown and InCombatLockdown()) then
                pcall(menu.EnableKeyboard, menu, true)
                menu:SetScript("OnKeyDown", function(m, key)
                    local esc = key == "ESCAPE"
                    if m.SetPropagateKeyboardInput and not (InCombatLockdown and InCombatLockdown()) then
                        pcall(m.SetPropagateKeyboardInput, m, not esc)
                    end
                    if esc then UI.CloseMenu() end
                end)
            end
            menu.rows = {}
            menu.owner = self
            self.menu = menu
            -- Closes with its window.
            self:HookScript("OnHide", function() if openMenu == menu then UI.CloseMenu() end end)
        end
        local current = get()
        local shown = (maxRows and #list > maxRows) and maxRows or #list
        local owner = self
        local menuW = math.max(self:GetWidth(), menuWidth or 0)
        -- Widen to the longest choice (text, its left inset, and room for
        -- the scroll bar), up to UI.MENU_MAX_WIDTH.
        if not menu.measure then
            menu.measure = menu:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            menu.measure:Hide()
        end
        local widest = 0
        for _, c in ipairs(list) do
            menu.measure:SetText(c.text or "")
            local m = menu.measure
            local cw = (m.GetUnboundedStringWidth and m:GetUnboundedStringWidth()) or m:GetStringWidth() or 0
            if cw > widest then widest = cw end
        end
        menuW = math.max(menuW, math.min(UI.MENU_MAX_WIDTH, math.ceil(widest) + 24))
        -- Fills the rows with the choices from offset + 1 on.
        local function fill(offset)
            menu.offset = offset
            for i = 1, shown do
                local c = list[offset + i]
                local row = menu.rows[i]
                if not row then
                    row = UI.Button(menu, menuW - 4, 20, "")
                    row:SetPoint("TOPLEFT", menu, "TOPLEFT", 2, -2 - (i - 1) * 20)
                    row:GetFontString():ClearAllPoints()
                    row:GetFontString():SetPoint("LEFT", row, "LEFT", 6, 0)
                    row:HookScript("OnEnter", function(r)
                        if not (r.tip and GameTooltip) then return end
                        GameTooltip:SetOwner(r, "ANCHOR_RIGHT")
                        GameTooltip:SetText(r.tipTitle or "")
                        GameTooltip:AddLine(r.tip, 1, 1, 1, true)
                        GameTooltip:Show()
                    end)
                    row:HookScript("OnLeave", function(r)
                        if r.tip and GameTooltip then GameTooltip:Hide() end
                    end)
                    menu.rows[i] = row
                end
                row:SetWidth(menuW - (shown < #list and 8 or 4))
                row:SetText(c.text)
                row.tip, row.tipTitle = c.tip, c.text
                row:SetSelected(c.value == current)
                row:SetScript("OnClick", function()
                    UI.CloseMenu()
                    set(c.value)
                    owner:Refresh()
                end)
                row:Show()
            end
            for i = shown + 1, #menu.rows do menu.rows[i]:Hide() end
            if menu.scrollThumb then
                local trackH = shown * 20
                local thumbH = math.max(12, math.floor(trackH * shown / #list))
                local maxOff = #list - shown
                local y = maxOff > 0 and math.floor((trackH - thumbH) * offset / maxOff) or 0
                menu.scrollThumb:SetHeight(thumbH)
                menu.scrollThumb:ClearAllPoints()
                menu.scrollThumb:SetPoint("TOPRIGHT", menu, "TOPRIGHT", -2, -2 - y)
                menu.scrollThumb:SetShown(shown < #list)
            end
        end
        if shown < #list then
            if not menu.scrollThumb then
                local thumb = menu:CreateTexture(nil, "OVERLAY")
                thumb:SetColorTexture(0.55, 0.55, 0.6, 1)
                thumb:SetWidth(3)
                menu.scrollThumb = thumb
            end
            local start = 0
            for i, c in ipairs(list) do
                if c.value == current then start = i - 1 end
            end
            -- The list opens at its top unless the current choice would
            -- be out of view; then that choice is the top row.
            if start < shown then start = 0 end
            fill(math.max(0, math.min(#list - shown, start)))
        else
            fill(0)
        end
        menu:SetScript("OnMouseWheel", function(_, delta)
            if shown >= #list then return end
            fill(math.max(0, math.min(#list - shown, (menu.offset or 0) - delta * 3)))
        end)
        menu:SetSize(menuW, shown * 20 + 4)
        menu:ClearAllPoints()
        menu:SetPoint("TOPLEFT", self, "BOTTOMLEFT", 0, -2)
        menu:Show()
        openMenu = menu
    end)
    b:Refresh()
    return b
end

--------------------------------------------------------------------------
-- Joined choice buttons
-- A row of buttons sharing their edges, one of them chosen. choices is a
-- list of { value = v, text = t }.
--------------------------------------------------------------------------

function UI.Segment(parent, choices, get, set, eachW)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(#choices * (eachW - 1) + 1, 20)
    row.buttons = {}
    for i, c in ipairs(choices) do
        local b = UI.Button(row, eachW, 20, c.text)
        b:SetPoint("TOPLEFT", row, "TOPLEFT", (i - 1) * (eachW - 1), 0)
        b:SetScript("OnClick", function()
            set(c.value)
            row:Refresh()
        end)
        b.value = c.value
        row.buttons[i] = b
    end
    function row:Refresh()
        local v = get()
        for _, b in ipairs(self.buttons) do
            b:SetSelected(b.value == v)
            -- The chosen button sits above its neighbours so its whole
            -- border shows.
            b:SetFrameLevel(self:GetFrameLevel() + (b.value == v and 2 or 1))
        end
    end
    row:Refresh()
    return row
end

--------------------------------------------------------------------------
-- Sliders
-- A slider with its value in a small box to the right; typing in the box
-- sets the value too. fmt(value) returns the text for the box.
--------------------------------------------------------------------------

local function Round(v, step)
    if not step or step <= 0 then return v end
    return math.floor(v / step + 0.5) * step
end

function UI.Slider(parent, w, minV, maxV, step, get, set, fmt)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(w + 58, 20)
    local s = CreateFrame("Slider", nil, holder, "BackdropTemplate")
    s:SetOrientation("HORIZONTAL")
    s:SetSize(w, 16)
    s:SetPoint("LEFT", holder, "LEFT", 0, 0)
    s:SetMinMaxValues(minV, maxV)
    if step then s:SetValueStep(step) end
    pcall(s.SetObeyStepOnDrag, s, true)
    UI.Flat(s, { 0.12, 0.12, 0.14, 1 }, UI.FIELD_BORDER)
    s:SetHeight(6)
    local thumb = s:CreateTexture(nil, "OVERLAY")
    thumb:SetColorTexture(0.85, 0.85, 0.9, 1)
    thumb:SetSize(10, 16)
    s:SetThumbTexture(thumb)
    holder.slider = s
    local function show(v)
        if fmt then return fmt(v) end
        if step and step >= 1 then return tostring(math.floor(v + 0.5)) end
        return ("%.2f"):format(v):gsub("0+$", ""):gsub("%.$", "")
    end
    local updating = false
    local box = UI.Edit(holder, 50, function() return show(get() or minV) end, function(text)
        local n = tonumber((tostring(text):gsub("[^%d%.%-]", "")))
        -- A slider shown as a percent of a small value (0.5 to 2 shown as
        -- 50% to 200%) takes a typed percent: "150" is 1.5.
        if n and maxV <= 10 and tostring(show(maxV)):find("%%$") then n = n / 100 end
        if n then
            n = math.max(minV, math.min(maxV, Round(n, step)))
            set(n)
        end
        holder:Refresh()
    end)
    box:SetPoint("LEFT", s, "RIGHT", 8, 0)
    holder.box = box
    s:SetScript("OnValueChanged", function(_, v, userInput)
        if updating then return end
        v = Round(v, step)
        set(v)
        box:SetText(show(v))
    end)
    function holder:Refresh()
        updating = true
        local v = get() or minV
        s:SetValue(v)
        box:SetText(show(v))
        updating = false
    end
    -- Turns the slider and its box on or off (off is dimmed and ignores
    -- the mouse).
    function holder:SetEnabled(on)
        on = on and true or false
        self.enabled = on
        s:EnableMouse(on)
        box:EnableMouse(on)
        if not on then pcall(box.ClearFocus, box) end
        self:SetAlpha(on and 1 or (UI.DISABLED_ALPHA or 0.4))
    end
    function holder:IsEnabled() return self.enabled ~= false end
    holder:Refresh()
    return holder
end

--------------------------------------------------------------------------
-- Color swatches
-- A colored square that opens the game's color picker, and its hex code,
-- which can be typed or pasted. get returns r, g, b and a (0 to 1);
-- set(r, g, b, a) receives the new color. withAlpha adds an opacity
-- slider.
--------------------------------------------------------------------------

-- Opens the game's color picker on r, g, b, a, in front of NyxStudio's
-- windows. onChange(r, g, b, a) runs while the color changes. Cancel runs
-- onCancel, or onChange with the old color when there is none. The picker
-- reports its starting color while it opens; that is not a pick, so it
-- is left out.
function UI.PickColor(r, g, b, a, withAlpha, onChange, onCancel)
    if not ColorPickerFrame then return end
    local function current()
        local nr, ng, nb = ColorPickerFrame:GetColorRGB()
        local na = a
        if withAlpha then
            if ColorPickerFrame.GetColorAlpha then
                na = ColorPickerFrame:GetColorAlpha()
            elseif OpacitySliderFrame then
                na = 1 - OpacitySliderFrame:GetValue()
            end
        end
        return nr, ng, nb, na
    end
    local open = false
    local info = {
        r = r, g = g, b = b, opacity = a, hasOpacity = withAlpha and true or false,
        swatchFunc = function() if open then onChange(current()) end end,
        opacityFunc = function() if open then onChange(current()) end end,
        cancelFunc = function() if onCancel then onCancel() else onChange(r, g, b, a) end end,
    }
    if ColorPickerFrame.SetupColorPickerAndShow then
        ColorPickerFrame:SetupColorPickerAndShow(info)
        if ColorPickerFrame.Raise then pcall(ColorPickerFrame.Raise, ColorPickerFrame) end
    end
    open = true
end

-- Returns true while the game's color picker is on screen.
function UI.PickingColor()
    return ColorPickerFrame and ColorPickerFrame.IsShown and ColorPickerFrame:IsShown() and true or false
end

-- Class color on a color square: a right click turns it on or off. get
-- may return a fifth value, true while the color follows the class, and
-- set takes it as a fifth argument (the owner saves it as the color
-- table's class field, NS.ClassColorTable). Picking or typing a color
-- turns it off. While on, the square shows a small C, and the saved
-- color is rewritten to the class color of the character logged in at
-- each login (NS.RefreshClassColors).
UI.CLASS_COLOR_TIP = "Right-click: class color (follows the character you are logged in on)."

-- Returns the class color of the character logged in as r, g, b, or nil.
function UI.ClassRGB()
    if not NS.PlayerClassRGB then return nil end
    return NS.PlayerClassRGB()
end

function UI.Swatch(parent, get, set, withAlpha, opts)
    local holder = CreateFrame("Frame", nil, parent)
    -- opts.tight: the opacity slider without its word, for a column.
    local tight = opts and opts.tight
    holder:SetSize(withAlpha and (tight and 256 or 330) or 124, 20)
    local sw = CreateFrame("Button", nil, holder, "BackdropTemplate")
    sw:SetSize(36, 20)
    sw:SetPoint("LEFT", holder, "LEFT", 0, 0)
    holder.swatch = sw
    local classOn = not (opts and opts.noClass)
    if classOn then
        sw:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        rawset(sw, "nyxClassTip", true)
        sw.classMark = sw:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        sw.classMark:SetPoint("BOTTOMRIGHT", sw, "BOTTOMRIGHT", -2, 2)
        sw.classMark:SetText("C")
        pcall(sw.classMark.SetShadowOffset, sw.classMark, 1, -1)
        sw.classMark:Hide()
        sw:HookScript("OnEnter", function(self)
            if rawget(self, "nyxTip") or not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText("Color")
            GameTooltip:AddLine("Click to pick a color.", 1, 1, 1, true)
            GameTooltip:AddLine(UI.CLASS_COLOR_TIP, 0.6, 0.85, 1, true)
            GameTooltip:Show()
        end)
        sw:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    end
    local box = UI.Edit(holder, 80, function()
        local r, g, b = get()
        return UI.Hex(r, g, b)
    end, function(text)
        local r, g, b = UI.ParseHex(text)
        if r then
            local _, _, _, a = get()
            set(r, g, b, a, nil)
        end
        holder:Refresh()
    end)
    box:SetPoint("LEFT", sw, "RIGHT", 8, 0)
    holder.box = box
    if withAlpha then
        local lbl = UI.Text(holder, "Opacity", nil, UI.LABEL)
        lbl:SetPoint("LEFT", box, "RIGHT", tight and 0 or 14, 0)
        if tight then lbl:SetText("") end
        holder.alpha = UI.Slider(holder, tight and 66 or 90, 0, 100, 5,
            function() local _, _, _, a = get(); return math.floor((a or 1) * 100 + 0.5) end,
            function(v) local r, g, b, _, cls = get(); set(r, g, b, v / 100, cls) end,
            function(v) return math.floor(v + 0.5) .. "%" end)
        holder.alpha:SetPoint("LEFT", lbl, "RIGHT", 8, 0)
    end
    sw:SetScript("OnClick", function(_, button)
        local r, g, b, a, cls = get()
        if button == "RightButton" then
            if not classOn then return end
            if cls then
                set(r, g, b, a, nil)
            else
                local cr, cg, cb = UI.ClassRGB()
                if cr then set(cr, cg, cb, a, true) end
            end
            holder:Refresh()
            return
        end
        UI.PickColor(r, g, b, a or 1, withAlpha, function(nr, ng, nb, na)
            set(nr, ng, nb, withAlpha and na or a)
            holder:Refresh()
        end, function()
            set(r, g, b, a, cls)
            holder:Refresh()
        end)
    end)
    sw:SetScript("OnEnter", function(self) pcall(self.SetBackdropBorderColor, self, UI.HoverColor()) end)
    sw:SetScript("OnLeave", function(self) pcall(self.SetBackdropBorderColor, self, 0.8, 0.8, 0.85, 1) end)
    function holder:Refresh()
        local r, g, b, _, cls = get()
        UI.Flat(sw, { r or 1, g or 1, b or 1, 1 }, { 0.8, 0.8, 0.85, 1 })
        if sw.classMark then
            sw.classMark:SetShown(cls and true or false)
            -- Dark letters on a light color, light on a dark one.
            local light = ((r or 1) * 0.3 + (g or 1) * 0.59 + (b or 1) * 0.11) > 0.6
            sw.classMark:SetTextColor(light and 0 or 1, light and 0 or 1, light and 0 or 1, 1)
        end
        box:Refresh()
        if self.alpha then self.alpha:Refresh() end
    end
    holder:Refresh()
    return holder
end

--------------------------------------------------------------------------
-- Anchor point grid
-- A 3 by 3 grid of dots, one per anchor point, with one chosen.
--------------------------------------------------------------------------

UI.POINTS = { "TOPLEFT", "TOP", "TOPRIGHT", "LEFT", "CENTER", "RIGHT", "BOTTOMLEFT", "BOTTOM", "BOTTOMRIGHT" }
UI.POINT_NAMES = {
    TOPLEFT = "top left", TOP = "top middle", TOPRIGHT = "top right",
    LEFT = "left middle", CENTER = "center", RIGHT = "right middle",
    BOTTOMLEFT = "bottom left", BOTTOM = "bottom middle", BOTTOMRIGHT = "bottom right",
}

function UI.PointGrid(parent, get, set)
    local g = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    g:SetSize(64, 64)
    UI.Flat(g, UI.FIELD_BG, UI.FIELD_BORDER)
    g.dots = {}
    for i, name in ipairs(UI.POINTS) do
        local col, row = (i - 1) % 3, math.floor((i - 1) / 3)
        local b = CreateFrame("Button", nil, g, "BackdropTemplate")
        b:SetSize(16, 16)
        b:SetPoint("TOPLEFT", g, "TOPLEFT", 4 + col * 20, -4 - row * 20)
        b:SetScript("OnClick", function()
            set(name)
            g:Refresh()
        end)
        UI.Tooltip(b, UI.POINT_NAMES[name])
        b.point = name
        g.dots[i] = b
    end
    function g:Refresh()
        local v = get()
        for _, b in ipairs(self.dots) do
            local on = b.point == v
            UI.Flat(b, on and { UI.A.r, UI.A.g, UI.A.b, 1 } or { 0.12, 0.12, 0.14, 1 }, on and { 1, 1, 1, 1 } or { 0.25, 0.25, 0.28, 1 })
        end
    end
    g:Refresh()
    return g
end

--------------------------------------------------------------------------
-- Sub-tabs
-- Text tabs across the top of an editor; the chosen one is underlined in
-- the gradient. onSelect(index) runs when one is clicked.
-- strip:Select(index) chooses one from code (and runs onSelect).
--------------------------------------------------------------------------

function UI.SubTabs(parent, labels, onSelect, widths)
    local strip = CreateFrame("Frame", nil, parent)
    strip.buttons = {}
    local x = 0
    for i, label in ipairs(labels) do
        local w = widths and widths[i] or 96
        local b = CreateFrame("Button", nil, strip)
        b:SetSize(w, 24)
        b:SetPoint("TOPLEFT", strip, "TOPLEFT", x, 0)
        local fs = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        fs:SetPoint("CENTER", b, "CENTER", 0, 1)
        b:SetFontString(fs)
        b:SetText(label)
        local u = b:CreateTexture(nil, "OVERLAY")
        UI.GradTex(u, 1, 1)
        u:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 6, 0)
        u:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -6, 0)
        u:SetHeight(2)
        b.underline = u
        b:SetScript("OnClick", function() strip:Select(i) end)
        strip.buttons[i] = b
        x = x + w + 2
    end
    strip:SetSize(x, 24)
    local base = parent:CreateTexture(nil, "ARTWORK")
    base:SetColorTexture(0.2, 0.2, 0.23, 1)
    base:SetHeight(1)
    base:SetPoint("TOPLEFT", strip, "BOTTOMLEFT", 0, 0)
    base:SetPoint("RIGHT", parent, "RIGHT", 0, 0)
    strip.base = base
    -- Shows only the tabs listed (indices), side by side; the others hide.
    function strip:ShowOnly(list)
        local at = 0
        for _, b in ipairs(self.buttons) do b:Hide() end
        for _, i in ipairs(list) do
            local b = self.buttons[i]
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", self, "TOPLEFT", at, 0)
            b:Show()
            at = at + b:GetWidth() + 2
        end
        self:SetWidth(math.max(1, at))
    end
    function strip:Select(i)
        self.current = i
        for j, b in ipairs(self.buttons) do
            local on = j == i
            b:SetNormalFontObject(on and "GameFontHighlight" or "GameFontNormalSmall")
            local fs = b:GetFontString()
            if fs then
                if on then fs:SetTextColor(1, 1, 1) else fs:SetTextColor(unpack(UI.MUTED)) end
            end
            if on then b.underline:Show() else b.underline:Hide() end
        end
        if onSelect then onSelect(i) end
    end
    return strip
end

-- The same tabs for a choice kept elsewhere: choices is a list of
-- { value, text }, get returns the chosen value and set(value) runs on a
-- click. row.buttons[i].value is each one's value; row:Refresh() redraws.
function UI.PageTabs(parent, choices, get, set)
    local labels, widths = {}, {}
    for i, c in ipairs(choices) do
        labels[i] = c.text
        widths[i] = math.max(52, 24 + 7 * #c.text)
    end
    local quiet = false
    local row = UI.SubTabs(parent, labels, function(i)
        if not quiet then set(choices[i].value) end
    end, widths)
    for i, b in ipairs(row.buttons) do b.value = choices[i].value end
    function row:Refresh()
        local v = get()
        quiet = true
        for i, c in ipairs(choices) do if c.value == v then self:Select(i) end end
        quiet = false
    end
    row:Refresh()
    return row
end

--------------------------------------------------------------------------
-- List rows
-- A flat clickable row with a name on the left, an optional small icon,
-- and a note on the right. row:SetSelected(on) gives it the chosen look.
--------------------------------------------------------------------------

function UI.ListRow(parent, w, h)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(w, h or 26)
    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetSize(18, 18)
    icon:SetPoint("LEFT", b, "LEFT", 6, 0)
    icon:Hide()
    b.icon = icon
    local name = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    name:SetPoint("LEFT", b, "LEFT", 8, 0)
    name:SetJustifyH("LEFT")
    name:SetWordWrap(false)
    b.name = name
    local note = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    note:SetPoint("RIGHT", b, "RIGHT", -8, 0)
    note:SetJustifyH("RIGHT")
    note:SetWordWrap(false)
    note:SetTextColor(unpack(UI.MUTED))
    b.note = note
    -- Fills the row. noteColor is { r, g, b }; iconPath shows a small icon.
    function b:SetData(text, noteText, noteColor, iconPath)
        self.name:SetText(text or "")
        self.note:SetText(noteText or "")
        self.note:SetTextColor(unpack(noteColor or UI.MUTED))
        if iconPath then
            pcall(self.icon.SetTexture, self.icon, iconPath)
            self.icon:Show()
        else
            self.icon:Hide()
        end
        self:Layout()
    end
    -- Places the icon and name after the on/off box (when the row has
    -- one) and stops the name short of the note so the two never overlap.
    function b:Layout()
        local pad = (self.toggle and self.toggle:IsShown()) and 22 or 0
        self.icon:ClearAllPoints()
        self.icon:SetPoint("LEFT", self, "LEFT", 6 + pad, 0)
        self.name:ClearAllPoints()
        self.name:SetPoint("LEFT", self, "LEFT", (self.icon:IsShown() and 30 or 8) + pad, 0)
        local noteW = self.note.GetStringWidth and self.note:GetStringWidth() or 0
        if type(noteW) ~= "number" then noteW = 0 end
        self.name:SetPoint("RIGHT", self, "RIGHT", -(12 + noteW), 0)
    end
    -- Gives the row a small on/off box at its left. on is the current
    -- state; onChange(newState) is called when it is clicked. Pass nil
    -- for on to remove the box (rows are reused for different items).
    function b:SetToggle(on, onChange)
        if on == nil then
            if self.toggle then self.toggle:Hide() end
            self.toggleOn, self.toggleChange = nil, nil
            self:Layout()
            return
        end
        if not self.toggle then
            local row = self
            local t = UI.Check(self, "", function() return row.toggleOn == true end, function(v)
                row.toggleOn = v and true or false
                if row.toggleChange then row.toggleChange(row.toggleOn) end
            end)
            t:SetPoint("LEFT", self, "LEFT", 6, 0)
            t:SetFrameLevel(self:GetFrameLevel() + 2)
            self.toggle = t
            UI.Tooltip(t, "Shown", "Turns this on or off at once. A turned-off one stays hidden, except in Move mode, where it shows dimmed so you can still place it.")
        end
        self.toggleOn, self.toggleChange = on and true or false, onChange
        self.toggle:Show()
        self.toggle:Refresh()
        self:Layout()
    end
    function b:SetSelected(on)
        self.selected = on and true or false
        UI.Flat(self, on and UI.SELECTED_BG or { 0, 0, 0, 0 }, on and UI.SELECTED_BORDER or { 0, 0, 0, 0 })
        self.name:SetFontObject(on and "GameFontHighlight" or "GameFontHighlightSmall")
    end
    b:SetScript("OnEnter", function(self)
        if not self.selected then UI.Flat(self, { 0.1, 0.1, 0.12, 1 }, { 0, 0, 0, 0 }) end
    end)
    b:SetScript("OnLeave", function(self) self:SetSelected(self.selected) end)
    b:SetSelected(false)
    return b
end

--------------------------------------------------------------------------
-- The "Off" shade
-- A turned-off bar or piece still shows in Move mode so it can be
-- placed; this dark cover with "Off" on it tells it apart. It is a
-- cover, not the frame's alpha, because some bars fade with alpha.
--------------------------------------------------------------------------

function UI.OffShade(frame, on)
    if not frame then return end
    -- A turned-off piece is a faint ghost in Move mode now (December 20,
    -- 2026; Shared/UIWidgets.lua AV.UI.HideOffPiece); the "Off" cover is
    -- kept for a piece with no Objects pane eye.
    if on and frame.nyxMoverOpts and frame.nyxMoverOpts.shown and NS.AV and NS.AV.UI and NS.AV.UI.HideOffPiece then
        NS.AV.UI.HideOffPiece(frame, true)
        on = false
    elseif not on and frame.nyxMoverOff and NS.AV and NS.AV.UI and NS.AV.UI.HideOffPiece then
        -- Turned on again, or Move mode over: its own look comes back.
        NS.AV.UI.HideOffPiece(frame, false, not NS.moveMode)
    end
    local shade = frame.nyxOffShade
    if not shade then
        if not on then return end
        shade = CreateFrame("Frame", nil, frame)
        shade:SetAllPoints(frame)
        shade:SetFrameLevel(frame:GetFrameLevel() + 20)
        local t = shade:CreateTexture(nil, "OVERLAY")
        t:SetAllPoints(shade)
        t:SetColorTexture(0, 0, 0, 0.55)
        local fs = shade:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        fs:SetPoint("CENTER", shade, "CENTER", 0, 0)
        fs:SetText("Off")
        fs:SetTextColor(0.75, 0.75, 0.75, 1)
        shade.text = fs
        frame.nyxOffShade = shade
    end
    shade:SetShown(on and true or false)
end

--------------------------------------------------------------------------
-- Color preset chips
-- A small bar in a preset's gradient with the preset's name under it.
-- preset is an entry of NS.ColorPresets (Presets.lua).
--------------------------------------------------------------------------

UI.CHIP_W, UI.CHIP_H, UI.CHIP_STEP_X, UI.CHIP_STEP_Y = 122, 36, 126, 42

function UI.PresetChip(parent, preset, onClick)
    local b = UI.Button(parent, UI.CHIP_W, UI.CHIP_H, preset.name)
    local bar = b:CreateTexture(nil, "ARTWORK")
    bar:SetPoint("TOPLEFT", b, "TOPLEFT", 8, -7)
    bar:SetSize(UI.CHIP_W - 16, 9)
    b.bar = bar
    local fs = b:GetFontString()
    fs:ClearAllPoints()
    fs:SetPoint("BOTTOM", b, "BOTTOM", 0, 5)
    -- Shows another preset on the chip (chips are reused when the list
    -- of schemes changes).
    function b:SetPreset(p)
        self.preset = p
        self:SetText(p.name)
        UI.GradTex(self.bar, 1, 1, p.fill, p.fillTo)
    end
    b:SetPreset(preset)
    b:SetScript("OnClick", function(self) onClick(self.preset) end)
    return b
end

-- Lays out a chip for every scheme (the built-in ones, then your own) in
-- columns across parent, starting at x, y. Returns the chips;
-- chips:Refresh(name) marks the chosen one. The grid redraws itself when
-- a scheme of your own is saved or deleted.
function UI.PresetGrid(parent, x, y, columns, onClick)
    local chips = {}
    function chips:Rebuild()
        local list = NS.AllColorPresets and NS.AllColorPresets() or NS.ColorPresets
        for i, preset in ipairs(list) do
            local c = self[i]
            if not c then
                local col, row = (i - 1) % columns, math.floor((i - 1) / columns)
                c = UI.At(UI.PresetChip(parent, preset, onClick), parent, x + col * UI.CHIP_STEP_X, y - row * UI.CHIP_STEP_Y)
                self[i] = c
            end
            c:SetPreset(preset)
            c:Show()
        end
        for i = #list + 1, #self do self[i]:Hide() end
        self.count = #list
        if self.chosen then self:Refresh(self.chosen) end
    end
    function chips:Refresh(chosenName)
        self.chosen = chosenName
        for _, c in ipairs(self) do c:SetSelected(c.preset.name == chosenName) end
    end
    chips:Rebuild()
    if NS.OnColorSchemesChanged then NS.OnColorSchemesChanged(function() chips:Rebuild() end) end
    return chips
end

-- Adds "Save as scheme..." and "Delete scheme" buttons to parent, at x, y
-- (the first) going right. colors() returns the fill, fill to and ring
-- colors to save, and optionally the four empowered stage colors; chosen() returns the scheme the editor's colors match
-- ("Custom" when none). Returns { save, delete, Refresh }.
function UI.SchemeButtons(parent, x, y, colors, chosen)
    local AVUI = NS.AV and NS.AV.UI
    local save = UI.At(UI.Button(parent, 130, 20, "Save as scheme..."), parent, x, y)
    local del = UI.At(UI.Button(parent, 110, 20, "Delete scheme"), parent, x + 136, y)
    local obj = { save = save, delete = del }
    function obj:Refresh()
        local name = chosen()
        del:SetEnabled(name ~= nil and NS.IsUserScheme(name))
    end
    save:SetScript("OnClick", function()
        local function doSave(name)
            local fill, fillTo, ring, stages = colors()
            local saved, why = NS.SaveColorScheme(name, fill, fillTo, ring, stages)
            if saved then
                NS.Print("saved the color scheme \"" .. saved .. "\".")
            else
                NS.Print("couldn't save the color scheme: " .. tostring(why))
            end
            obj:Refresh()
        end
        if not (AVUI and AVUI.NamePrompt) then return end
        AVUI.NamePrompt:Open({
            title = "Save as scheme", text = "",
            note = "Keeps the editor's fill, fill to and ring colors as a color scheme of your own, for every character, on the Cast Bar and Resource Bars.",
            onSave = function(name)
                if NS.IsUserScheme(name) and AVUI.Confirm then
                    AVUI.Confirm("NYXSTUDIO_REPLACE_SCHEME", "A scheme called \"" .. name .. "\" already exists. Replace it?", "Replace", function() doSave(name) end)
                else
                    doSave(name)
                end
            end,
        })
    end)
    UI.Tooltip(save, "Save as scheme", "Saves the colors in the editor as a color scheme of your own. It shows after the built-in schemes here and on the other bar tab.")
    del:SetScript("OnClick", function()
        local name = chosen()
        if not (name and NS.IsUserScheme(name)) then return end
        local function doDelete()
            NS.DeleteColorScheme(name)
            NS.Print("deleted the color scheme \"" .. name .. "\".")
            obj:Refresh()
        end
        if AVUI and AVUI.Confirm then
            AVUI.Confirm("NYXSTUDIO_DELETE_SCHEME", "Delete the color scheme \"" .. name .. "\"? Bars using its colors keep them.", "Delete", doDelete)
        else
            doDelete()
        end
    end)
    UI.Tooltip(del, "Delete scheme", "Deletes the scheme of your own that the editor's colors match. Built-in schemes can't be deleted.")
    obj:Refresh()
    return obj
end

--------------------------------------------------------------------------
-- Save bar
-- Along the bottom of an editor: a note on the left, and Revert, Save
-- Changes, (with onUpdate) Update Preset and (with onSaveAs) Save as New
-- Preset on the right. Update Preset starts hidden; the owner shows it
-- with bar:SetUpdateShown(on, name) while a preset of the player's is
-- loaded, and it then reads Update "name": the choice is Update that
-- preset or Save as New Preset.
-- Returns the bar; bar.revert, bar.apply (Save Changes), bar.update and
-- bar.saveAs are the buttons.
--------------------------------------------------------------------------

function UI.ApplyBar(parent, w, note, onApply, onRevert, onSaveAs, onUpdate)
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetSize(w, 24)
    local right, gap = bar, 0
    if onSaveAs then
        local saveAs = UI.Button(bar, 150, 22, "Save as New Preset")
        saveAs:SetPoint("RIGHT", bar, "RIGHT", 0, 0)
        saveAs:SetScript("OnClick", function() onSaveAs() end)
        bar.saveAs = saveAs
        right, gap = saveAs, -8
    end
    local apply = UI.Button(bar, 110, 22, "Save")
    local function PlaceApply()
        local r, g = right, gap
        if bar.update and bar.update:IsShown() then r, g = bar.update, -8 end
        apply:ClearAllPoints()
        apply:SetPoint("RIGHT", r, r == bar and "RIGHT" or "LEFT", g, 0)
    end
    if onUpdate then
        local update = UI.Button(bar, 120, 22, "Update Preset")
        update:SetPoint("RIGHT", right, right == bar and "RIGHT" or "LEFT", gap, 0)
        update:SetScript("OnClick", function() onUpdate() end)
        update:Hide()
        bar.update = update
    end
    -- Shows or hides Update Preset, moving the other buttons beside it.
    -- With name it reads Update "name" (a long name is shortened).
    function bar:SetUpdateShown(on, name)
        if not self.update then return end
        if on and type(name) == "string" and name ~= "" then
            local short = #name > 18 and (name:sub(1, 16) .. "...") or name
            self.update:SetText("Update \"" .. short .. "\"")
            local fs = self.update.GetFontString and self.update:GetFontString()
            local tw = fs and fs.GetStringWidth and fs:GetStringWidth() or 0
            self.update:SetWidth(math.max(120, math.min(220, (tonumber(tw) or 0) + 20)))
        else
            self.update:SetText("Update Preset")
            self.update:SetWidth(120)
        end
        self.update:SetShown(on and true or false)
        PlaceApply()
        -- On a narrow bar the note gives way to the extra button.
        if self.note then self.note:SetShown(not (on and self:GetWidth() < 700)) end
    end
    PlaceApply()
    apply:SetScript("OnClick", function() onApply() end)
    local revert = UI.Button(bar, 120, 22, "Undo changes")
    revert:SetPoint("RIGHT", apply, "LEFT", -8, 0)
    revert:SetScript("OnClick", function() onRevert() end)
    local n = UI.Text(bar, note or "", nil, UI.MUTED)
    n:SetPoint("LEFT", bar, "LEFT", 0, 0)
    n:SetPoint("RIGHT", revert, "LEFT", -10, 0)
    n:SetJustifyH("LEFT")
    n:SetWordWrap(false)
    bar.apply, bar.revert, bar.note = apply, revert, n
    -- For an editor whose changes apply at once: the save button reads Save. Without keepSave it is
    -- hidden and Undo changes takes its place; with keepSave it stays.
    function bar:SetInstant(keepSave)
        self.instant = true
        revert:ClearAllPoints()
        apply:SetText("Save")
        if keepSave then
            apply:SetWidth(80)
            apply:Show()
            revert:SetPoint("RIGHT", apply, "LEFT", -8, 0)
        else
            apply:Hide()
            revert:SetPoint("RIGHT", apply, "RIGHT", 0, 0)
        end
    end
    return bar
end

--------------------------------------------------------------------------
-- Copying settings
-- Editors work on a copy of a tool's settings and write it back on Save
-- Changes.
--------------------------------------------------------------------------

-- Returns a table as text with its keys in order, so two settings tables
-- can be compared (has a change happened since the last write?).
function UI.Serialize(v)
    local t = type(v)
    if t == "table" then
        local keys = {}
        for k in pairs(v) do keys[#keys + 1] = k end
        table.sort(keys, function(x, y) return tostring(x) < tostring(y) end)
        local parts = {}
        for _, k in ipairs(keys) do parts[#parts + 1] = tostring(k) .. "=" .. UI.Serialize(v[k]) end
        return "{" .. table.concat(parts, ",") .. "}"
    elseif t == "string" then
        return ("%q"):format(v)
    end
    return tostring(v)
end

-- Returns a deep copy of a table (other values are returned as they are).
function UI.Copy(v)
    if type(v) ~= "table" then return v end
    local out = {}
    for k, x in pairs(v) do out[k] = UI.Copy(x) end
    return out
end

-- Replaces the contents of table dst with a deep copy of src, keeping dst
-- itself (other code may hold it).
function UI.CopyInto(dst, src)
    for k in pairs(dst) do dst[k] = nil end
    for k, v in pairs(src) do dst[k] = UI.Copy(v) end
    return dst
end
