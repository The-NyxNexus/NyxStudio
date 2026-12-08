-- NyxStudio/Modules/Cooldowns/Tab.lua
-- Last updated: December 7, 2026 7:34pm Pacific
--
-- The Cooldowns tab, with three sub-tabs. Profiles: the account-wide list
-- of Cooldown Manager layouts, which one this spec uses, switching on
-- spec change, and the effect packs. Tracker Bars: this character's bars,
-- their layout and look, when they show and their place on screen.
-- Tracked Abilities: the spells, buffs, items and trinkets on one bar,
-- each with an Edit drawer for what it tracks, its look and a preview.
-- Also the "Add to this bar" buttons, the picker pop-ups and the small
-- info icons. Tracker Bars and Tracked Abilities share one selected bar.

local ADDON_NAME, NS = ...
local AV = NS.AV
local UI = NS.UI
local CD = NS:Module("cooldowns")

local Tab = {}
CD.Tab = Tab

--------------------------------------------------------------------------
-- Layout
-- Sizes in pixels inside the 788 x 588 page.
--------------------------------------------------------------------------

local PAGE_W = NS.PAGE_WIDTH or 788
local PAGE_H = NS.PAGE_HEIGHT or 588
local BODY_Y = -64                    -- where the sub-tab bodies start
local BODY_H = PAGE_H + BODY_Y        -- 524
local LEFT_W = 260
local RIGHT_X = 272
local RIGHT_W = PAGE_W - RIGHT_X      -- 516
local ROW_W, ROW_H, ROW_STEP = 244, 26, 28
local PROFILE_ROWS_MIN, PROFILE_ROWS_MAX = 5, 9
local LABEL_W = 110

local ABILITY_PANEL_Y = -34           -- inside the abilities body
local ABILITY_PANEL_H = BODY_H + ABILITY_PANEL_Y
local ABILITY_ROW_W, ABILITY_ROW_H, ABILITY_ROW_STEP = 760, 34, 38
local ROW_NOTE_H = 14                 -- extra height of a row that shows a note under it
local DRAWER_H = 298
local DRAWER_TOP_TRIM = 26           -- how far the drawer's contents sit above their laid-out places
-- Where the four checkbox columns sit on a row; worked out from the
-- column headings' widths when the tab is built (LayoutHeadings).
local CHECK_X = { 400, 474, 548, 622 }
local ROW_X = 10                      -- a row's left edge in the abilities panel
local HEAD_START = 394                -- where the first checkbox heading starts in the panel
local HEAD_GAP = 5                    -- space between one heading's info icon and the next heading
local INFO_GAP = 4                    -- space between a heading's text and its info icon
local TEXT_SLACK = 1.12               -- the game's fonts run about this much wider than measured

local SUB_TABS = { "Profiles", "Tracker Bars", "Tracked Abilities", "Buff Bars" }
local SUB_TAB_WIDTHS = { 90, 110, 140, 100 }

local DIALOG_DELETE_PROFILE = "NYXSTUDIO_CDM_DELETE_PROFILE"
local DIALOG_DELETE_BAR = "NYXSTUDIO_CDM_DELETE_BAR"
local DIALOG_REMOVE_ABILITY = "NYXSTUDIO_CDM_REMOVE_ABILITY"

-- The Edit button's own colors, so it stands out from the plain buttons.
local EDIT_BG = { 0.16, 0.12, 0.02, 1 }
local EDIT_BORDER = { 0.9, 0.7, 0.1, 1 }
local GEAR_ICON = "Interface\\Buttons\\UI-OptionsButton"

--------------------------------------------------------------------------
-- Choice lists
--------------------------------------------------------------------------

-- The words for each "Effects start when" choice. A buff entry says "It
-- is up" for BUFF_ACTIVE, since the entry is the buff itself.
local TRIGGER_TEXT = {
    COOLDOWN_READY = "Ready",
    BUFF_ACTIVE = "Buff or proc is up",
    OVERLAY_GLOW = "Game's proc glow",
    ALWAYS_KNOWN = "Always",
}

-- What an entry can track, in the words the tab uses.
local KIND_CHOICES = {
    { value = "SPELL", text = "Spell" },
    { value = "BUFF", text = "Buff or debuff" },
    { value = "ITEM", text = "Item" },
    { value = "TRINKET", text = "Trinket slot" },
}

local DIRECTIONS = {
    { value = "HORIZONTAL", text = "Horizontal" },
    { value = "VERTICAL", text = "Vertical" },
    { value = "DIAGONAL_UP", text = "Diagonal up-right" },
    { value = "DIAGONAL_DOWN", text = "Diagonal down-right" },
}

-- The two orders icons can go in, worded for each direction.
local ORDER_WORDS = {
    HORIZONTAL = { "Left to right", "Right to left" },
    VERTICAL = { "Top to bottom", "Bottom to top" },
    DIAGONAL_UP = { "Bottom-left first", "Top-right first" },
    DIAGONAL_DOWN = { "Top-left first", "Bottom-right first" },
}

-- The "Grows from" words for each direction: the bar's start, middle and
-- end.
local GROW_WORDS = {
    HORIZONTAL = { "Left", "Center", "Right" },
    VERTICAL = { "Top", "Center", "Bottom" },
    DIAGONAL_UP = { "Bottom-left", "Center", "Top-right" },
    DIAGONAL_DOWN = { "Top-left", "Center", "Bottom-right" },
}

local BOUNCE_WHEN = {
    { value = "ONCE", text = "Once, when it becomes active" },
    { value = "LOOP", text = "Keeps animation while active" },
}

-- The pages of a bar's settings on Tracker Bars.
-- They follow the order every tool uses.
local BAR_PAGES = { "Basics", "Size & Position", "Icon & Ring", "Frame & Fill", "Visibility" }
-- The bar settings pages, by number (PAGE_LAYOUT is Basics).
local PAGE_LAYOUT, PAGE_POSITION, PAGE_ICONS, PAGE_FRAME, PAGE_SHOW = 1, 2, 3, 4, 5
Tab.PAGE_LAYOUT, Tab.PAGE_ICONS, Tab.PAGE_FRAME, Tab.PAGE_SHOW, Tab.PAGE_POSITION =
    PAGE_LAYOUT, PAGE_ICONS, PAGE_FRAME, PAGE_SHOW, PAGE_POSITION
Tab.PAGE_BASICS = PAGE_LAYOUT
-- The Frame & Fill page's two parts, and the
-- spell a sample icon shows when the bar has nothing on it.
local FRAME_PARTS = {
    { value = "FRAME", text = "Frame" },
    { value = "FILL", text = "Fill" },
}
local SAMPLE_SPELL = 188196

local NONE = "__none"

--------------------------------------------------------------------------
-- State
--------------------------------------------------------------------------

local state = {
    sub = 1,
    profile = nil,       -- selected profile name
    assignChoice = nil,  -- profile chosen in "Uses profile" before Assign
    profileOffset = 0,   -- first profile shown in the list
    barId = nil,         -- the selected bar, shared by Tracker Bars and Tracked Abilities
    abilityBarId = nil,  -- always the same bar as barId (see SetSharedBar)
    drawer = nil,        -- index of the ability whose drawer is open
}
Tab.state = state

local w = {}              -- named widgets
Tab.widgets = w
local built = false

-- Returns the live bar shown on Tracked Abilities, or nil.
local function AbilityBar()
    return state.abilityBarId and CD.Tracker.GetBar(state.abilityBarId) or nil
end

-- Returns the ability at index on the Tracked Abilities bar, or nil.
local function AbilityItem(index)
    local bar = AbilityBar()
    return bar and index and bar.config.items[index] or nil
end

--------------------------------------------------------------------------
-- Helpers
--------------------------------------------------------------------------

-- Creates a button with a click handler.
local function Btn(parent, width, height, text, onClick)
    local b = UI.Button(parent, width, height, text)
    if onClick then b:SetScript("OnClick", function() onClick(b) end) end
    return b
end

-- Splits text into its characters, keeping multi-byte letters whole.
local function Chars(text)
    local out = {}
    for ch in text:gmatch("[%z\1-\127\194-\244][\128-\191]*") do out[#out + 1] = ch end
    return out
end

-- Sets text on a font string, shortened with "..." until it fits maxW.
local function FitText(fs, text, maxW)
    fs:SetText(text)
    local width = fs:GetStringWidth()
    if type(width) ~= "number" or width <= maxW then return end
    local chars = Chars(text)
    while #chars > 1 do
        table.remove(chars)
        fs:SetText(table.concat(chars) .. "...")
        if fs:GetStringWidth() <= maxW then return end
    end
end

-- Sets a button's text, shortened to fit inside it.
local function FitButton(b, text)
    FitText(b:GetFontString(), text, b:GetWidth() - 24)
end

-- Adds a gray hint inside a text box, shown while the box is empty.
local function Placeholder(edit, text)
    local hint = edit:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    hint:SetPoint("LEFT", edit, "LEFT", 6, 0)
    hint:SetTextColor(unpack(UI.MUTED))
    hint:SetText(text)
    local function update()
        local t = edit:GetText()
        hint:SetShown((t == nil or t == "") and not (edit.HasFocus and edit:HasFocus()))
    end
    edit:HookScript("OnTextChanged", update)
    edit:HookScript("OnEditFocusGained", function() hint:Hide() end)
    edit:HookScript("OnEditFocusLost", update)
    edit.placeholder = hint
    update()
    return hint
end

-- Saves the bar, rebuilds its icons and redraws the tab.
local function SaveBar(barId, rebuild)
    if rebuild then CD.Tracker.ApplyBarConfig(barId) end
    CD.Tracker.SaveBarsToCharDB()
end

-- Shows a confirmation. fn runs when the player accepts. Without the
-- game's pop-up functions it runs at once.
local pendingConfirm
local function Confirm(which, text, acceptText, fn)
    if type(StaticPopupDialogs) ~= "table" or type(StaticPopup_Show) ~= "function" then
        fn()
        return
    end
    StaticPopupDialogs[which] = StaticPopupDialogs[which] or {
        text = "%s",
        button1 = acceptText,
        button2 = CANCEL or "Cancel",
        OnAccept = function(_, data)
            local run = (type(data) == "table" and data.fn) or pendingConfirm
            pendingConfirm = nil
            if run then run() end
        end,
        OnCancel = function() pendingConfirm = nil end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
    }
    pendingConfirm = fn
    StaticPopup_Show(which, text, nil, { fn = fn })
end

-- Runs the confirmation that is waiting, as its accept button would.
function Tab._AcceptConfirm()
    local run = pendingConfirm
    pendingConfirm = nil
    if run then run() end
end

-- Creates a pop-up window in the NyxStudio style: a title, a Close button
-- and a gradient line, at DIALOG strata, closing on Escape.
local function PopupWindow(name, width, height, title)
    local f = CreateFrame("Frame", name, UIParent, "BackdropTemplate")
    f:SetSize(width, height)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    UI.StyleWindow(f)
    UI.Toplevel(f)
    UI.CloseOnEscape(name)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:SetClampedToScreen(true)
    f:Hide()
    f.title = UI.At(UI.Text(f, UI.Grad(title), "GameFontNormal"), f, 12, -9)
    local close = Btn(f, 60, 20, "Close", function() f:Hide() end)
    close:SetPoint("TOPRIGHT", f, "TOPRIGHT", -6, -5)
    f.close = close
    local line = f:CreateTexture(nil, "ARTWORK")
    UI.GradTex(line, 0.8, 0.8)
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -30)
    line:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -30)
    return f
end

-- Creates a thin vertical scrollbar for a scroll frame, at the right edge
-- of parent. Returns the bar; bar:Update() matches it to the content.
local function ScrollBar(parent, scroll, x, y, height)
    local s = CreateFrame("Slider", nil, parent, "BackdropTemplate")
    s:SetOrientation("VERTICAL")
    s:SetSize(6, height)
    s:SetPoint("TOPRIGHT", parent, "TOPRIGHT", x, y)
    UI.Flat(s, { 0.12, 0.12, 0.14, 1 }, UI.FIELD_BORDER)
    local thumb = s:CreateTexture(nil, "OVERLAY")
    thumb:SetColorTexture(0.6, 0.6, 0.66, 1)
    thumb:SetSize(6, 40)
    s:SetThumbTexture(thumb)
    s:SetMinMaxValues(0, 0)
    s:SetValueStep(1)
    s:SetScript("OnValueChanged", function(_, v) scroll:SetVerticalScroll(v) end)
    function s:Update()
        local range = scroll:GetVerticalScrollRange() or 0
        self:SetMinMaxValues(0, range)
        if scroll:GetVerticalScroll() > range then scroll:SetVerticalScroll(range) end
        self:SetValue(scroll:GetVerticalScroll())
        self:SetShown(range > 0)
    end
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(_, delta)
        local range = scroll:GetVerticalScrollRange() or 0
        local v = math.max(0, math.min(range, scroll:GetVerticalScroll() - delta * 40))
        scroll:SetVerticalScroll(v)
        s:SetValue(v)
    end)
    return s
end

--------------------------------------------------------------------------
-- Info icons
-- A small "i" in a soft gold circle next to a heading or label. Hovering
-- it brightens it and shows a tooltip with a short explanation.
--   CD.InfoIcon(parent, title, text) -> icon (a 16 x 16 button; place it
--       yourself). icon:SetInfo(title, text) changes the tooltip.
--   CD.InfoIconAfter(fontString, title, text, parent) -> icon, placed just
--       after the text of fontString (with room for wider game fonts).
--   CD.PlaceInfoIcon(icon) places such an icon again after its text
--       changed.
--------------------------------------------------------------------------

local INFO_CIRCLE = "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask"
local INFO_SIZE = 16

function CD.InfoIcon(parent, title, text)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(INFO_SIZE, INFO_SIZE)
    local disc = b:CreateTexture(nil, "ARTWORK")
    disc:SetPoint("CENTER", b, "CENTER", 0, 0)
    disc:SetSize(INFO_SIZE - 3, INFO_SIZE - 3)
    pcall(disc.SetTexture, disc, INFO_CIRCLE)
    local fs = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    fs:SetPoint("CENTER", b, "CENTER", 0, 0)
    fs:SetText("i")
    b.disc, b.mark = disc, fs
    local function look(bright)
        disc:SetVertexColor(1, 0.82, 0.25, bright and 0.55 or 0.28)
        fs:SetTextColor(1, 0.9, 0.55, bright and 1 or 0.8)
    end
    look(false)
    function b:SetInfo(t, x) self.infoTitle, self.infoText = t, x end
    b:SetInfo(title, text)
    b:SetScript("OnEnter", function(self)
        look(true)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.infoTitle or "")
        if self.infoText then GameTooltip:AddLine(self.infoText, 1, 1, 1, true) end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function()
        look(false)
        if GameTooltip then GameTooltip:Hide() end
    end)
    return b
end

function CD.PlaceInfoIcon(icon)
    local fs = icon.after
    if not fs then return end
    icon:ClearAllPoints()
    icon:SetPoint("LEFT", fs, "LEFT", CD.InfoIconOffset(fs), 0)
end

-- Returns how far right of a text's left edge its info icon goes: the
-- text's measured width with room for the game's wider fonts, and a small
-- fixed gap. The icon is centered on the text's line.
function CD.InfoIconOffset(fs)
    local width = fs:GetStringWidth()
    if type(width) ~= "number" then width = 40 end
    return math.ceil(width * TEXT_SLACK) + INFO_GAP
end

function CD.InfoIconAfter(fontString, title, text, parent)
    local icon = CD.InfoIcon(parent, title, text)
    icon.after = fontString
    CD.PlaceInfoIcon(icon)
    return icon
end

--------------------------------------------------------------------------
-- Spell and buff pickers
-- A pop-up with a search box and a page of choices sorted under group
-- headings, with Prev and Next. "Pick a Spell" lists the spellbook, the
-- talent tree (taken or not), hero and PvP talents, and general spells
-- and racials (CD.GetPickerSpellList). "Pick a Buff" lists only buffs that
-- keep working in combat: the spec's Cooldown Manager buffs and the auras
-- the game never hides (CD.GetBuffPickerList). Clicking a choice sets it
-- on the entry the picker was opened for.
--------------------------------------------------------------------------

local PICKER_ROWS = 14
local picker, buffPicker
local pickerTarget -- { barId, index }

-- Builds a grouped pick-from-a-list pop-up. o holds: name, title, note,
-- empty (the text when nothing matches), groups (heading names by group
-- number), list() (choices with name, icon, spellID and group) and
-- onPick(choice).
local function ListPicker(o)
    local p = PopupWindow(o.name, 300, 452, o.title)
    p.offset = 0
    local lbl = UI.At(UI.Text(p, "Search", nil, UI.LABEL), p, 12, -44)
    p.search = UI.Edit(p, 220, function() return "" end, nil)
    p.search:SetPoint("LEFT", lbl, "RIGHT", 10, 0)
    p.search:HookScript("OnTextChanged", function()
        p.offset = 0
        p:Refresh()
    end)
    p.rows = {}
    for i = 1, PICKER_ROWS do
        local row = UI.At(UI.ListRow(p, 276, 22), p, 12, -70 - (i - 1) * 22)
        row:SetScript("OnClick", function(self)
            if self.choice and pickerTarget then
                o.onPick(self.choice)
                p:Hide()
            end
        end)
        p.rows[i] = row
    end
    p.empty = UI.At(UI.Text(p, o.empty, nil, UI.MUTED, 276), p, 12, -76)
    p.note = UI.At(UI.Text(p, o.note, nil, UI.MUTED, 276), p, 12, -384)
    p.prev = UI.At(Btn(p, 60, 20, "Prev", function()
        p.offset = math.max(0, p.offset - PICKER_ROWS)
        p:Refresh()
    end), p, 12, -418)
    p.next = UI.At(Btn(p, 60, 20, "Next", function()
        p.offset = p.offset + PICKER_ROWS
        p:Refresh()
    end), p, 78, -418)
    p.count = UI.Text(p, "", nil, UI.MUTED)
    p.count:SetPoint("RIGHT", p, "TOPRIGHT", -12, -428)

    -- Returns the lines to show: the choices whose names (or spell IDs)
    -- match the search, with a heading line before each group. Also
    -- returns how many choices matched.
    function p:Lines()
        local query = strtrim(self.search:GetText() or ""):lower()
        local lines, shown, lastGroup = {}, 0, nil
        for _, c in ipairs(o.list()) do
            if query == "" or (c.name or ""):lower():find(query, 1, true) or tostring(c.spellID) == query then
                if c.group ~= lastGroup then
                    table.insert(lines, { heading = o.groups[c.group] or "" })
                    lastGroup = c.group
                end
                table.insert(lines, c)
                shown = shown + 1
            end
        end
        return lines, shown
    end

    -- Fills the rows with the current page.
    function p:Refresh()
        local lines, shown = self:Lines()
        if self.offset >= #lines then self.offset = math.max(0, #lines - PICKER_ROWS) end
        for i, row in ipairs(self.rows) do
            local line = lines[i + self.offset]
            row.choice = nil
            if line and line.heading then
                row:SetData(line.heading)
                row.name:SetTextColor(unpack(UI.GOLD))
                row:EnableMouse(false)
                row:Show()
            elseif line then
                row:SetData(line.name or "?", tostring(line.spellID), nil, line.icon or 134400)
                row.name:SetTextColor(1, 1, 1)
                row:EnableMouse(true)
                row.choice = line
                row:Show()
            else
                row:Hide()
            end
        end
        self.empty:SetShown(shown == 0)
        if shown == 0 then
            self.count:SetText("0 found")
        else
            self.count:SetText(("%d-%d of %d lines"):format(self.offset + 1, math.min(self.offset + PICKER_ROWS, #lines), #lines))
        end
        self.prev:SetEnabled(self.offset > 0)
        self.next:SetEnabled(self.offset + PICKER_ROWS < #lines)
    end

    -- Opens the picker with an empty search on its first page.
    function p:Open()
        self.offset = 0
        self.search:SetText("")
        self:Refresh()
        self:Show()
    end
    return p
end

-- Sets a spell on an entry, rebuilds its bar, saves and redraws. A buff
-- keeps being a buff (the spell names the aura); an item or trinket entry
-- becomes a spell.
local function ApplySpell(barId, index, spellID)
    local bar = CD.Tracker.GetBar(barId)
    local item = bar and bar.config.items[index]
    if not (item and spellID) then return end
    if item.kind ~= "BUFF" and item.kind ~= "SPELL" then
        item.kind = "SPELL"
        if not CD.Tracker.Contains(CD.Tracker.KIND_TRIGGERS.SPELL, item.trigger) then item.trigger = "COOLDOWN_READY" end
    end
    item.spellID = spellID
    if item.kind == "BUFF" then item.auraName = nil end
    SaveBar(barId, true)
    Tab:Refresh()
end

-- Sets an item on an entry (which becomes an item entry), rebuilds its
-- bar, saves and redraws.
local function ApplyItem(barId, index, itemID)
    local bar = CD.Tracker.GetBar(barId)
    local item = bar and bar.config.items[index]
    if not (item and itemID) then return end
    if item.kind ~= "ITEM" then
        item.kind = "ITEM"
        if not CD.Tracker.Contains(CD.Tracker.KIND_TRIGGERS.ITEM, item.trigger) then item.trigger = "COOLDOWN_READY" end
    end
    item.itemID = itemID
    SaveBar(barId, true)
    Tab:Refresh()
end

-- When the cursor holds a spell or an item, sets it on the entry and
-- clears the cursor. Returns true when something was taken.
local function TakeDroppedSpell(index)
    if type(GetCursorInfo) ~= "function" then return false end
    local infoType, a, _, spellID = GetCursorInfo()
    if infoType == "spell" and spellID then
        if ClearCursor then ClearCursor() end
        ApplySpell(state.abilityBarId, index, spellID)
        return true
    elseif infoType == "item" and type(a) == "number" then
        if ClearCursor then ClearCursor() end
        ApplyItem(state.abilityBarId, index, a)
        return true
    end
    return false
end

-- Sets a buff or debuff on an entry (which becomes a buff entry): a
-- Cooldown Manager buff it follows, or an aura looked for on the unit the
-- picker found it on. Then rebuilds, saves and redraws.
local function ApplyBuff(barId, index, choice)
    local bar = CD.Tracker.GetBar(barId)
    local item = bar and bar.config.items[index]
    if not (item and choice and choice.spellID) then return end
    if item.kind ~= "BUFF" then
        item.kind = "BUFF"
        if not CD.Tracker.Contains(CD.Tracker.KIND_TRIGGERS.BUFF, item.trigger) then item.trigger = "BUFF_ACTIVE" end
    end
    item.spellID, item.auraName, item.cdmID = choice.spellID, nil, choice.cdmID
    item.auraUnit = choice.unit == "target" and "target" or "player"
    SaveBar(barId, true)
    Tab:Refresh()
end

-- Builds the spell picker on first use.
local function BuildPicker()
    if picker then return picker end
    picker = ListPicker({
        name = "NyxStudioCooldownsSpellPicker",
        title = "Pick a Spell",
        note = "Spellbook, all talents of your spec, hero and PvP talents, racials.",
        empty = "No spells found. Try opening your spellbook once this session.",
        groups = CD.SPELL_GROUPS,
        list = CD.GetPickerSpellList,
        onPick = function(c)
            if pickerTarget.profile then
                CD.SetProfileIcon(pickerTarget.profile, CD.Tracker.GetSpellIcon(c.spellID))
                Tab:Refresh()
            else
                ApplySpell(pickerTarget.barId, pickerTarget.index, c.spellID)
            end
        end,
    })
    return picker
end

-- Builds the buff picker on first use.
local function BuildBuffPicker()
    if buffPicker then return buffPicker end
    buffPicker = ListPicker({
        name = "NyxStudioCooldownsBuffPicker",
        title = "Pick a Buff",
        note = "Only buffs that keep working in combat are listed.",
        empty = "No buffs found. Turn on the game's Cooldown Manager (Esc > Options > Advanced Options) and track your buffs there.",
        groups = CD.BUFF_GROUPS,
        list = CD.GetBuffPickerList,
        onPick = function(c) ApplyBuff(pickerTarget.barId, pickerTarget.index, c) end,
    })
    return buffPicker
end

-- Opens the spell picker for the entry at index on the shown bar.
local function OpenSpellPicker(index)
    if not state.abilityBarId then return end
    pickerTarget = { barId = state.abilityBarId, index = index }
    BuildPicker():Open()
end
Tab.OpenSpellPicker = OpenSpellPicker

-- Opens the spell picker to choose a spell's icon for a profile.
local function OpenProfileIconPicker(name)
    if not name then return end
    pickerTarget = { profile = name }
    BuildPicker():Open()
end
Tab.OpenProfileIconPicker = OpenProfileIconPicker

-- Opens the buff picker for the entry at index on the shown bar.
local function OpenBuffPicker(index)
    if not state.abilityBarId then return end
    pickerTarget = { barId = state.abilityBarId, index = index }
    BuildBuffPicker():Open()
end
Tab.OpenBuffPicker = OpenBuffPicker

--------------------------------------------------------------------------
-- Item picker pop-up
-- "Pick an Item": the items in the character's bags that can be used
-- (potions, healthstones, food, anything with a use effect), with a
-- search box, Prev and Next. Clicking one sets it on the entry the picker
-- was opened for.
--------------------------------------------------------------------------

local ITEM_ROWS = 14
local BAG_LAST = 5 -- the backpack (0), four bags and the reagent bag
local itemPicker
local itemOffset = 0
local itemTarget -- { barId, index }

-- Returns the usable items in the bags, one per item ID, sorted by name:
-- { itemID, name, icon, count }. An item counts as usable when the game
-- names a spell for its use effect.
function Tab.BagItems()
    local out, byID = {}, {}
    if not (C_Container and type(C_Container.GetContainerNumSlots) == "function"
        and type(C_Container.GetContainerItemInfo) == "function") then
        return out
    end
    local getSpell = C_Item and C_Item.GetItemSpell
    for bag = 0, BAG_LAST do
        local okN, slots = pcall(C_Container.GetContainerNumSlots, bag)
        for slot = 1, (okN and type(slots) == "number") and slots or 0 do
            local ok, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
            local id = ok and type(info) == "table" and info.itemID
            if type(id) == "number" then
                local usable = true
                if type(getSpell) == "function" then
                    local okS, spellName = pcall(getSpell, id)
                    usable = okS and spellName ~= nil
                end
                if usable then
                    local entry = byID[id]
                    if not entry then
                        entry = { itemID = id, name = info.itemName or CD.Tracker.GetItemName(id) or ("Item " .. id), icon = info.iconFileID, count = 0 }
                        byID[id] = entry
                        table.insert(out, entry)
                    end
                    entry.count = entry.count + (tonumber(info.stackCount) or 1)
                end
            end
        end
    end
    table.sort(out, function(a, b) return a.name < b.name end)
    return out
end

-- Returns the bag items whose names contain the search text.
local function FilteredItems()
    local list = Tab.BagItems()
    local query = itemPicker and strtrim(itemPicker.search:GetText() or ""):lower() or ""
    if query == "" then return list end
    local out = {}
    for _, it in ipairs(list) do
        if it.name:lower():find(query, 1, true) then table.insert(out, it) end
    end
    return out
end

-- Fills the item picker's rows with the current page.
local function RefreshItemPicker()
    if not itemPicker then return end
    local list = FilteredItems()
    if itemOffset >= #list then itemOffset = math.max(0, #list - ITEM_ROWS) end
    for i, row in ipairs(itemPicker.rows) do
        local entry = list[i + itemOffset]
        if entry then
            row:SetData(entry.name, "x" .. entry.count, nil, entry.icon or 134400)
            row.itemID = entry.itemID
            row:Show()
        else
            row.itemID = nil
            row:Hide()
        end
    end
    itemPicker.empty:SetShown(#list == 0)
    if #list == 0 then
        itemPicker.count:SetText("0 items")
    else
        itemPicker.count:SetText(("%d-%d of %d"):format(itemOffset + 1, math.min(itemOffset + ITEM_ROWS, #list), #list))
    end
    itemPicker.prev:SetEnabled(itemOffset > 0)
    itemPicker.next:SetEnabled(itemOffset + ITEM_ROWS < #list)
end

-- Builds the item picker on first use.
local function BuildItemPicker()
    if itemPicker then return itemPicker end
    local p = PopupWindow("NyxStudioCooldownsItemPicker", 300, 452, "Pick an Item")
    local lbl = UI.At(UI.Text(p, "Search", nil, UI.LABEL), p, 12, -44)
    p.search = UI.Edit(p, 220, function() return "" end, nil)
    p.search:SetPoint("LEFT", lbl, "RIGHT", 10, 0)
    p.search:HookScript("OnTextChanged", function()
        itemOffset = 0
        RefreshItemPicker()
    end)
    p.rows = {}
    for i = 1, ITEM_ROWS do
        local row = UI.At(UI.ListRow(p, 276, 22), p, 12, -70 - (i - 1) * 22)
        row:SetScript("OnClick", function(self)
            if self.itemID and itemTarget then
                ApplyItem(itemTarget.barId, itemTarget.index, self.itemID)
                p:Hide()
            end
        end)
        p.rows[i] = row
    end
    p.empty = UI.At(UI.Text(p, "No usable items in your bags. You can also type an item's ID in the drawer.", nil, UI.MUTED, 276), p, 12, -76)
    p.note = UI.At(UI.Text(p, "Items in your bags that you can use.", nil, UI.MUTED, 276), p, 12, -384)
    p.prev = UI.At(Btn(p, 60, 20, "Prev", function()
        itemOffset = math.max(0, itemOffset - ITEM_ROWS)
        RefreshItemPicker()
    end), p, 12, -418)
    p.next = UI.At(Btn(p, 60, 20, "Next", function()
        itemOffset = itemOffset + ITEM_ROWS
        RefreshItemPicker()
    end), p, 78, -418)
    p.count = UI.Text(p, "", nil, UI.MUTED)
    p.count:SetPoint("RIGHT", p, "TOPRIGHT", -12, -428)
    itemPicker = p
    return p
end

-- Opens the item picker for the entry at index on the shown bar.
local function OpenItemPicker(index)
    if not state.abilityBarId then return end
    itemTarget = { barId = state.abilityBarId, index = index }
    local p = BuildItemPicker()
    itemOffset = 0
    p.search:SetText("")
    RefreshItemPicker()
    p:Show()
end
Tab.OpenItemPicker = OpenItemPicker

--------------------------------------------------------------------------
-- Profiles sub-tab
--------------------------------------------------------------------------

-- Returns the number of profile rows to show.
local function VisibleProfileRows(count)
    return math.max(PROFILE_ROWS_MIN, math.min(count, PROFILE_ROWS_MAX))
end

-- Returns the text for the spec line: the spec in the gradient, the hero
-- loadout and the talent loadout name.
local function SpecLine()
    local _, _, specName = CD.GetCurrentSpec()
    if not specName then return "No spec found yet" end
    local hero = CD.ResolveHeroSpecLabel(CD.GetCurrentHeroSpecID())
    local loadout = CD.GetCurrentLoadoutName()
    local rest = hero or ""
    if loadout then
        rest = rest ~= "" and (rest .. ", loadout \"" .. loadout .. "\"") or ("loadout \"" .. loadout .. "\"")
    end
    if rest == "" then return UI.Grad(specName) end
    return UI.Grad(specName) .. "   " .. rest
end

-- Returns the profile choices for "Uses profile".
local function AssignChoices()
    local out = { { value = NONE, text = "(none)" } }
    for _, n in ipairs(CD.GetProfileNames()) do table.insert(out, { value = n, text = CD.ProfileLabel(n) }) end
    return out
end

-- Reads the name box, or prints a hint when it is empty.
local function TypedName()
    local name = strtrim(w.nameBox:GetText() or "")
    return name ~= "" and name or nil
end

-- Selects a profile and redraws the list.
local function SelectProfile(name)
    state.profile = name
    Tab:RefreshProfiles()
end

-- Builds the Profiles body.
local function BuildProfiles(body)
    local left = UI.At(UI.Panel(body, LEFT_W, BODY_H), body, 0, 0)
    w.profileList = left
    UI.At(UI.Text(left, "Profiles (account-wide)", "GameFontNormal", nil, LEFT_W - 20), left, 10, -10)
    w.profileRows = {}
    for i = 1, PROFILE_ROWS_MAX do
        local row = UI.At(UI.ListRow(left, ROW_W, ROW_H), left, 8, -34 - (i - 1) * ROW_STEP)
        row:SetScript("OnClick", function(self) if self.profileName then SelectProfile(self.profileName) end end)
        w.profileRows[i] = row
    end
    w.moreProfiles = UI.Text(left, "", nil, UI.MUTED, ROW_W - 8)
    w.noProfiles = UI.At(UI.Text(left, "No profiles yet. Type a name below and click + New.", nil, UI.MUTED, ROW_W - 8), left, 14, -40)
    left:EnableMouseWheel(true)
    left:SetScript("OnMouseWheel", function(_, delta)
        local count = #CD.GetProfileNames()
        local maxOffset = math.max(0, count - PROFILE_ROWS_MAX)
        state.profileOffset = math.max(0, math.min(maxOffset, state.profileOffset - delta))
        Tab:RefreshProfiles()
    end)

    -- The name box and the buttons under the rows; Tab:RefreshProfiles
    -- moves them to sit right under the visible rows.
    local actions = CreateFrame("Frame", nil, left)
    actions:SetSize(ROW_W, 110)
    w.profileActions = actions
    w.nameBox = UI.At(UI.Edit(actions, ROW_W, function() return "" end, nil), actions, 0, 0)
    Placeholder(w.nameBox, "New profile name")
    local bw = 78
    w.newProfile = UI.At(Btn(actions, bw, 22, "+ New", function()
        local name = TypedName()
        if not name then NS.Print("Type a name for the new profile first.") return end
        local ok, err = CD.CreateProfile(name)
        if ok then
            w.nameBox:SetText("")
            SelectProfile(name)
        else
            NS.Print("Couldn't create the profile: " .. (err or "unknown error"))
        end
    end), actions, 0, -26)
    w.copyProfile = UI.At(Btn(actions, bw, 22, "Copy", function()
        if not state.profile then return end
        local name = TypedName() or (state.profile .. " (copy)")
        local ok, err = CD.DuplicateProfile(state.profile, name)
        if ok then
            w.nameBox:SetText("")
            SelectProfile(name)
        else
            NS.Print("Couldn't copy the profile: " .. (err or "unknown error"))
        end
    end), actions, bw + 5, -26)
    UI.Tooltip(w.copyProfile, "Copy", "Copies the selected profile. The copy takes the name in the box, or the profile's name with \"(copy)\".")
    w.renameProfile = UI.At(Btn(actions, bw, 22, "Rename", function()
        if not state.profile then return end
        local name = TypedName()
        if not name then NS.Print("Type the new name in the box first.") return end
        local ok, err = CD.RenameProfile(state.profile, name)
        if ok then
            w.nameBox:SetText("")
            SelectProfile(name)
        else
            NS.Print("Couldn't rename the profile: " .. (err or "unknown error"))
        end
    end), actions, 2 * (bw + 5), -26)
    w.saveLayout = UI.At(Btn(actions, ROW_W, 22, "Save current layout here", function()
        if not state.profile then NS.Print("Select or create a profile first.") return end
        CD.SaveLayoutIntoProfile(state.profile)
        Tab:Refresh()
    end), actions, 0, -58)
    UI.Tooltip(w.saveLayout, "Save current layout here", "Saves the way your Cooldown Manager is set up right now into the selected profile.")
    w.undo = UI.At(Btn(actions, ROW_W, 22, "Nothing to undo", function()
        local ok, labelOrErr = CD.Undo()
        if ok then
            NS.Print("Undone: " .. labelOrErr .. ".")
        else
            NS.Print("Couldn't undo: " .. labelOrErr)
        end
        Tab:Refresh()
    end), actions, 0, -86)
    UI.Tooltip(w.undo, "Undo", "Undoes the last profile delete, rename, apply or effect pack. Undo lasts until you reload.")

    w.deleteProfile = Btn(left, ROW_W, 22, "Delete profile", function()
        local name = state.profile
        if not name then return end
        Confirm(DIALOG_DELETE_PROFILE, ("Delete the profile \"%s\"? Undo can bring it back until you reload."):format(name), "Delete", function()
            if CD.DeleteProfile(name) then
                state.profile = nil
                Tab:Refresh()
            end
        end)
    end)
    w.deleteProfile:SetPoint("BOTTOMLEFT", left, "BOTTOMLEFT", 8, 8)

    -- Right panel.
    local p = UI.At(UI.Panel(body, RIGHT_W, BODY_H), body, RIGHT_X, 0)
    local inner = RIGHT_W - 28
    UI.Section(p, "This spec", 14, -12, inner)
    w.specText = UI.Text(p, "", "GameFontHighlight")
    w.specText:SetWidth(inner - LABEL_W)
    w.specText:SetWordWrap(false)
    UI.Row(p, -38, "You are", w.specText, 14, LABEL_W)
    w.assignDropdown = UI.Dropdown(p, 200, AssignChoices,
        function()
            return state.assignChoice or CD.ResolveDesiredProfile() or NONE
        end,
        function(v) state.assignChoice = v end)
    UI.Row(p, -64, "Uses profile", w.assignDropdown, 14, LABEL_W)
    w.assign = Btn(p, 80, 20, "Assign", function()
        local v = state.assignChoice or CD.ResolveDesiredProfile() or NONE
        local ok, err = CD.AssignProfile(CD.CurrentAssignmentKey(), v ~= NONE and v or nil)
        if ok then
            NS.Print(v ~= NONE and ("This spec now uses \"" .. v .. "\".") or "This spec no longer has a profile.")
        else
            NS.Print("Couldn't assign: " .. (err or "unknown error"))
        end
        state.assignChoice = nil
        Tab:Refresh()
    end)
    w.assign:SetPoint("LEFT", w.assignDropdown, "RIGHT", 8, 0)
    UI.Tooltip(w.assign, "Assign", "Uses the chosen profile for this spec and hero loadout on this character. With switching on, a spec with no profile hides the tracker bars, as long as another spec on this character has one.")
    w.applyNow = Btn(p, 90, 20, "Apply now", function()
        local desired = CD.ResolveDesiredProfile()
        if desired then
            CD.ApplyProfile(desired, false)
        else
            NS.Print("No profile is assigned to this spec yet.")
        end
        Tab:Refresh()
    end)
    w.applyNow:SetPoint("LEFT", w.assign, "RIGHT", 8, 0)

    UI.Section(p, "Switching", 14, -104, inner)
    w.autoAccount = UI.At(UI.Check(p, "Switch layouts automatically when I change spec or loadout",
        function() return CD.db.autoApply end,
        function(v) CD.SetAccountAuto(v, true) end), p, 14, -130)
    w.autoHere = UI.Segment(p, {
        { value = "default", text = "Same as above" },
        { value = "on", text = "Always" },
        { value = "off", text = "Never" },
    }, function()
        local a = CD.GetCharEntry().autoApply
        if a == nil then return "default" end
        return a and "on" or "off"
    end, function(v)
        if v == "default" then CD.SetCharAuto("default", true) else CD.SetCharAuto(v == "on", true) end
    end, 118)
    UI.Row(p, -156, "This character", w.autoHere, 14, LABEL_W)

    -- Effect packs: the section shows only when the addon comes with
    -- packs (CD.PresetPacks); with none, the next section moves up.
    local hasPacks = #CD.PresetPacks > 0
    if hasPacks then UI.Section(p, "Effect packs for the tracker bar", 14, -198, inner) end
    local y = hasPacks and -224 or -148
    w.packButtons = {}
    for i, pack in ipairs(CD.PresetPacks) do
        local icon = UI.At(UI.Picture(p, 24, 24, CD.Tracker.GetSpellIcon(pack.iconSpell)), p, 14, y)
        icon.texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        local name = UI.Text(p, pack.name, "GameFontHighlight")
        name:SetPoint("LEFT", icon, "RIGHT", 10, 0)
        local apply = Btn(p, 80, 22, "Apply", function()
            local ok, err = CD.ApplyPresetPack(pack.key)
            if not ok then NS.Print("Couldn't apply the pack: " .. (err or "unknown error")) end
            Tab:Refresh()
        end)
        apply:SetPoint("TOPRIGHT", p, "TOPRIGHT", -14, y)
        UI.Tooltip(apply, pack.name, pack.description)
        w.packButtons[i] = apply
        y = y - 30
    end
    if hasPacks then
    UI.At(UI.Text(p, "Packs set the tracker bar's icons, glows and animations. Undo puts back what you had.", nil, UI.MUTED, inner - 12), p, 14, y - 8)
    end

    UI.Section(p, "Selected profile", 14, y - 50, inner)
    -- The profile's icon: a spec icon, a spell's icon, or none.
    w.profileIcon = UI.At(UI.Picture(p, 20, 20), p, 14 + LABEL_W, y - 76)
    w.profileIcon.texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local iconLabel = UI.At(UI.Text(p, "Icon", nil, UI.LABEL), p, 14, y - 80)
    CD.InfoIconAfter(iconLabel, "Profile icon", "Shown next to the profile's name in the list and the Uses profile menu. With no icon chosen, a profile shows the icon of the spec it is assigned to.", p)
    -- The menu reads "Spec icon..." unless the profile's own icon is one
    -- of the spec icons.
    w.profileSpecIcon = UI.Dropdown(p, 150, function()
        local out = { { value = "PICK", text = "Spec icon..." } }
        for _, sp in ipairs(CD.GetClassSpecs()) do
            table.insert(out, { value = sp.icon, text = sp.icon and ("|T%s:14:14|t %s"):format(tostring(sp.icon), sp.name) or sp.name })
        end
        return out
    end, function()
        local profile = CD.GetProfile(state.profile)
        local icon = profile and profile.icon
        for _, sp in ipairs(CD.GetClassSpecs()) do
            if icon and sp.icon == icon then return icon end
        end
        return "PICK"
    end, function(v)
        if state.profile and type(v) == "number" then CD.SetProfileIcon(state.profile, v) end
        Tab:Refresh()
    end)
    w.profileSpecIcon:SetPoint("LEFT", w.profileIcon, "RIGHT", 8, 0)
    UI.Tooltip(w.profileSpecIcon, "Spec icon", "Uses one of your class's spec icons for this profile.")
    w.profileSpellIcon = Btn(p, 90, 20, "Spell icon...", function() OpenProfileIconPicker(state.profile) end)
    w.profileSpellIcon:SetPoint("LEFT", w.profileSpecIcon, "RIGHT", 6, 0)
    UI.Tooltip(w.profileSpellIcon, "Spell icon", "Opens the spell picker. The spell you pick gives this profile its icon.")
    w.profileNoIcon = Btn(p, 50, 20, "None", function()
        if state.profile then CD.SetProfileIcon(state.profile, nil) end
        Tab:Refresh()
    end)
    w.profileNoIcon:SetPoint("LEFT", w.profileSpellIcon, "RIGHT", 6, 0)
    w.profileInfo = UI.At(UI.Text(p, "", nil, UI.LABEL, inner), p, 14, y - 108)
end

-- Redraws the Profiles body from the saved settings.
function Tab:RefreshProfiles()
    if not w.profileRows then return end
    local names = CD.GetProfileNames()
    if state.profile and not CD.GetProfile(state.profile) then state.profile = nil end
    if not state.profile then state.profile = CD.ResolveDesiredProfile() or names[1] end

    local maxOffset = math.max(0, #names - PROFILE_ROWS_MAX)
    if state.profileOffset > maxOffset then state.profileOffset = maxOffset end
    local desired = CD.ResolveDesiredProfile()
    local applied = CD.GetCharEntry().appliedProfile
    for i, row in ipairs(w.profileRows) do
        local name = names[i + state.profileOffset]
        if name and i <= PROFILE_ROWS_MAX then
            local note, color
            if name == desired then note, color = "this spec", UI.GREEN
            elseif name == applied then note = "in use" end
            row:SetData(name, note, color, CD.GetProfileIcon(name))
            row:SetSelected(name == state.profile)
            row.profileName = name
            row:Show()
        else
            row.profileName = nil
            row:Hide()
        end
    end
    w.noProfiles:SetShown(#names == 0)

    local visible = VisibleProfileRows(#names)
    local actionsY = -34 - visible * ROW_STEP - 16
    w.moreProfiles:ClearAllPoints()
    if #names > PROFILE_ROWS_MAX then
        w.moreProfiles:SetText(("Scroll the list to see all %d profiles."):format(#names))
        w.moreProfiles:SetPoint("TOPLEFT", w.profileList, "TOPLEFT", 14, -34 - visible * ROW_STEP - 4)
        w.moreProfiles:Show()
        actionsY = actionsY - 10
    else
        w.moreProfiles:Hide()
    end
    w.profileActions:ClearAllPoints()
    w.profileActions:SetPoint("TOPLEFT", w.profileList, "TOPLEFT", 8, actionsY)

    local hasProfile = state.profile ~= nil
    w.copyProfile:SetEnabled(hasProfile)
    w.renameProfile:SetEnabled(hasProfile)
    w.saveLayout:SetEnabled(hasProfile)
    w.deleteProfile:SetEnabled(hasProfile)
    for _, b in ipairs({ w.profileSpecIcon, w.profileSpellIcon, w.profileNoIcon }) do b:SetEnabled(hasProfile) end
    local canUndo, label = CD.CanUndo()
    w.undo:SetEnabled(canUndo)
    FitButton(w.undo, canUndo and ("Undo: " .. label) or "Nothing to undo")

    w.specText:SetText(SpecLine())
    w.assign:SetEnabled(CD.CurrentAssignmentKey() ~= nil)
    UI.Refresh({ w.assignDropdown, w.autoAccount, w.autoHere, w.profileSpecIcon })

    local profile = CD.GetProfile(state.profile)
    if not profile then
        w.profileInfo:SetText("Select a profile on the left to see what it holds.")
        w.profileIcon:Hide()
    else
        local lines = {}
        if profile.data then
            table.insert(lines, ("%s holds a Cooldown Manager layout saved by %s on %s (version %d)."):format(
                state.profile, profile.savedBy or "someone", profile.savedAt and date("%Y-%m-%d", profile.savedAt) or "an unknown day", profile.rev or 1))
        else
            table.insert(lines, state.profile .. " has no Cooldown Manager layout yet. Set the Cooldown Manager up, then click Save current layout here.")
        end
        local nBars = profile.tracker and profile.tracker.bars and #profile.tracker.bars or 0
        if nBars > 0 then
            table.insert(lines, ("It also brings %d tracker bar%s when applied."):format(nBars, nBars == 1 and "" or "s"))
        end
        w.profileInfo:SetText(table.concat(lines, " "))
        local icon = CD.GetProfileIcon(state.profile)
        pcall(w.profileIcon.texture.SetTexture, w.profileIcon.texture, icon)
        w.profileIcon:SetShown(icon ~= nil)
    end
end

--------------------------------------------------------------------------
-- Tracker Bars sub-tab
-- Edits go to a draft of the selected bar's settings, which is written to
-- the bar a moment after each change (WriteBarLive); Undo changes puts the
-- bar back as it was when it was selected. The icon look is shared by the
-- bars that do not have This bar only ticked.
--------------------------------------------------------------------------

local barDraft = {}
local BAR_FIELDS = {
    "name", "orientation", "growth", "growFrom", "iconSize", "iconHeight", "lockRatio", "spacing",
    "iconShape", "background", "closeGaps", "tooltips", "loadOn",
    "showBorder", "borderSize", "borderColor", "showRing", "ringArt", "ringColor", "ringGlow", "ringGlowColor",
    "edgeStyle", "edgeSize", "edgeColor", "edgeMatch", "showBackdrop", "bgColor", "fillArt", "framePadding",
    "ownIconStyle",
}
-- Where the bar sits: changed at once by the Position panel, and put back
-- by Undo changes with the rest.
local POSITION_FIELDS = { "anchorFrameName", "point", "relativePoint", "x", "y", "xFrac", "yFrac", "strata", "editModePositions" }

-- Returns true when two saved values are the same (tables compared by
-- their contents).
local function SameValue(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then return a == b end
    for k, v in pairs(a) do if not SameValue(v, b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end

-- The selected bar's settings as they were when it was selected (or last
-- put back): what Undo changes returns to.
local barSnapshot

-- The bar's settings as the draft last took them: a draft value that
-- differs from it is an edit made here; a bar value that differs from it
-- was changed elsewhere (Edit Mode, a drag) and is taken into the draft.
local barBase = {}

-- Loads the selected bar's settings into the draft.
local function LoadBarDraft()
    local bar = state.barId and CD.Tracker.GetBar(state.barId)
    for k in pairs(barDraft) do barDraft[k] = nil end
    if not bar then return end
    CD.Tracker.NormalizeBarConfig(bar.config)
    for _, k in ipairs(BAR_FIELDS) do barDraft[k] = CD.Tracker.DeepCopy(bar.config[k]) end
    for k in pairs(barBase) do barBase[k] = nil end
    for _, k in ipairs(BAR_FIELDS) do barBase[k] = CD.Tracker.DeepCopy(bar.config[k]) end
    barBase.id = state.barId
    -- The draft's icon list, so the Fill designer knows the bar's shape.
    barDraft.items = bar.config.items
    if w.fillDesigner then w.fillDesigner:Load() end
end
Tab._LoadBarDraft = LoadBarDraft
Tab.barDraft = barDraft

-- Makes id the selected bar on both Tracker Bars and Tracked Abilities,
-- loading its settings into the draft and closing an open drawer when the
-- bar changes.
local function SetSharedBar(id)
    if state.barId == id and state.abilityBarId == id then return end
    state.barId, state.abilityBarId, state.drawer = id, id, nil
    LoadBarDraft()
    Tab.TakeBarSnapshot()
end

-- Remembers the selected bar's settings for Undo changes.
function Tab.TakeBarSnapshot()
    local bar = state.barId and CD.Tracker.GetBar(state.barId)
    if not bar then barSnapshot = nil; return end
    barSnapshot = { id = state.barId, fields = {} }
    for _, k in ipairs(BAR_FIELDS) do barSnapshot.fields[k] = CD.Tracker.DeepCopy(bar.config[k]) end
    for _, k in ipairs(POSITION_FIELDS) do barSnapshot.fields[k] = CD.Tracker.DeepCopy(bar.config[k]) end
end

-- Writes the draft's edits into the selected bar at once and redraws it,
-- and takes changes made elsewhere into the draft. The draft takes back
-- any value the bar had to hold inside its limits. A bar that shares the
-- icon look passes its look on to the other sharing bars. Returns true
-- when the bar changed.
local function WriteBarLive()
    local bar = state.barId and CD.Tracker.GetBar(state.barId)
    if not bar or barDraft.name == nil or barBase.id ~= state.barId then return false end
    local cfg, changed = bar.config, false
    for _, k in ipairs(BAR_FIELDS) do
        local d, b = barDraft[k], barBase[k]
        if not SameValue(d, b) then
            if k == "name" then
                local name = strtrim(d or "")
                if name ~= "" and name ~= cfg.name then cfg.name = name; changed = true end
            elseif not SameValue(d, cfg[k]) then
                cfg[k] = CD.Tracker.DeepCopy(d)
                changed = true
            end
            barBase[k] = CD.Tracker.DeepCopy(d)
        elseif not SameValue(cfg[k], b) then
            barDraft[k] = CD.Tracker.DeepCopy(cfg[k])
            barBase[k] = CD.Tracker.DeepCopy(cfg[k])
        end
    end
    if not changed then return false end
    CD.Tracker.NormalizeBarConfig(cfg)
    for _, k in ipairs(BAR_FIELDS) do
        if k ~= "name" and not SameValue(barDraft[k], cfg[k]) then
            barDraft[k] = CD.Tracker.DeepCopy(cfg[k])
            barBase[k] = CD.Tracker.DeepCopy(cfg[k])
        end
    end
    CD.Tracker.ApplyBarConfig(state.barId)
    CD.Tracker.ApplyBarPosition(state.barId)
    CD.Tracker.ShareIconStyle(state.barId)
    CD.Tracker.SaveBarsToCharDB()
    return true
end
Tab._WriteBarLive = WriteBarLive

-- Undo changes: puts the selected bar (and, through the shared look, the
-- bars sharing it) back as it was when it was selected.
local function UndoBarChanges()
    local bar = state.barId and CD.Tracker.GetBar(state.barId)
    if not bar or not barSnapshot or barSnapshot.id ~= state.barId then return end
    for k, v in pairs(barSnapshot.fields) do bar.config[k] = CD.Tracker.DeepCopy(v) end
    for _, k in ipairs(POSITION_FIELDS) do
        if barSnapshot.fields[k] == nil then bar.config[k] = nil end
    end
    if barSnapshot.fields.ownIconStyle == nil then bar.config.ownIconStyle = nil end
    CD.Tracker.NormalizeBarConfig(bar.config)
    CD.Tracker.ApplyBarConfig(state.barId)
    CD.Tracker.ApplyBarPosition(state.barId)
    CD.Tracker.ShareIconStyle(state.barId)
    CD.Tracker.SaveBarsToCharDB()
    LoadBarDraft()
    Tab:Refresh()
end
Tab._UndoBarChanges = UndoBarChanges

-- Keeps the shared selection on a live bar: the selected one while it
-- exists, otherwise the first bar (or none).
local function EnsureSharedBar()
    local id = state.barId
    if id and not CD.Tracker.GetBar(id) then id = nil end
    if not id then id = CD.Tracker.GetBarIds()[1] end
    SetSharedBar(id)
end

-- Saves the draft into the selected bar and redraws it (what changes do
-- at once now; kept for the tests and for a value still being typed).
local function ApplyBarDraft()
    local bar = state.barId and CD.Tracker.GetBar(state.barId)
    if not bar then return end
    local cfg = bar.config
    local name = strtrim(barDraft.name or "")
    local oldName = cfg.name
    for _, k in ipairs(BAR_FIELDS) do cfg[k] = CD.Tracker.DeepCopy(barDraft[k]) end
    cfg.name = name ~= "" and name or oldName
    cfg.iconSize = math.max(CD.Tracker.ICON_SIZE_MIN, math.min(CD.Tracker.ICON_SIZE_MAX, tonumber(barDraft.iconSize) or 64))
    local h = tonumber(barDraft.iconHeight) or 0
    cfg.iconHeight = h > 0 and math.max(CD.Tracker.ICON_SIZE_MIN, math.min(CD.Tracker.ICON_SIZE_MAX, h)) or 0
    cfg.spacing = math.max(0, math.min(20, tonumber(barDraft.spacing) or 4))
    CD.Tracker.ApplyBarConfig(state.barId)
    CD.Tracker.ApplyBarPosition(state.barId)
    CD.Tracker.SaveBarsToCharDB()
    LoadBarDraft()
    Tab.TakeBarSnapshot()
    Tab:Refresh()
end
Tab._ApplyBarDraft = ApplyBarDraft

-- Runs an anchor action on the selected bar: fn changes its config, then
-- the bar moves, is saved and the tab redraws. The spot saved for the
-- active Edit Mode layout is cleared first, since it would win over the
-- new place (bug b-cd-editmode-drag).
local function AnchorAction(fn)
    local bar = state.barId and CD.Tracker.GetBar(state.barId)
    if not bar then return end
    local layout = CD.Tracker.GetActiveLayoutName()
    if layout and type(bar.config.editModePositions) == "table" then bar.config.editModePositions[layout] = nil end
    fn(bar.config, bar)
    CD.Tracker.ApplyBarPosition(state.barId)
    CD.Tracker.SaveBarsToCharDB()
    Tab:Refresh()
end

-- Selects a bar on Tracker Bars (and so on Tracked Abilities too).
local function SelectBar(id)
    SetSharedBar(id)
    LoadBarDraft()
    Tab:RefreshBars()
end
Tab.SelectBar = SelectBar

-- Shows one page of the bar settings.
local function ShowBarPage(i)
    state.barPage = i
    Tab:RefreshBars()
end
Tab.ShowBarPage = ShowBarPage


-- Builds the "Basics" page: the bar's name, Shown, and how its icons line
-- up.
-- The tooltip choices of tracker bars and buff bars.
local TOOLTIP_CHOICES = {
    { value = "NONE", text = "Never" },
    { value = "OUT_OF_COMBAT", text = "Out of combat" },
    { value = "ALWAYS", text = "Always" },
}

local function BuildLayoutPage(pg, controls)
    local nameBox = UI.Edit(pg, 200, function() return barDraft.name end, function(t) barDraft.name = t end)
    UI.Row(pg, -46, "Name", nameBox, 14, LABEL_W)
    -- Shown turns the bar on or off at once, without Save Changes. A bar that is
    -- off keeps its settings and icons.
    local shown = UI.At(UI.Check(pg, "Shown",
        function()
            local bar = state.barId and CD.Tracker.GetBar(state.barId)
            return bar ~= nil and bar.config.enabled ~= false
        end,
        function(v)
            local bar = state.barId and CD.Tracker.GetBar(state.barId)
            if not bar then return end
            bar.config.enabled = v and true or false
            CD.Tracker.UpdateBarVisibility(bar)
            CD.Tracker.SaveBarsToCharDB()
            Tab:RefreshBars()
        end), pg, 14 + LABEL_W + 216, -48)
    UI.Tooltip(shown, "Shown", "Untick to turn this bar off. It stays hidden, even with test values, and keeps all its settings and icons; in Move mode it shows dimmed so you can still place it. The tick beside the bar in the list does the same.")
    w.barShown = shown
    local orient = UI.Dropdown(pg, 200, DIRECTIONS, function() return barDraft.orientation end, function(v)
        barDraft.orientation = v
        Tab:RefreshBars()
    end)
    w.orientLabel = UI.Row(pg, -72, "Orientation", orient, 14, LABEL_W)
    local growth = UI.Segment(pg, {
        { value = "FORWARD", text = "Left to right" },
        { value = "REVERSE", text = "Right to left" },
    }, function() return barDraft.growth end, function(v) barDraft.growth = v end, 130)
    UI.Row(pg, -98, "Icons go", growth, 14, LABEL_W)
    local growFrom = UI.Segment(pg, {
        { value = "START", text = "Left" },
        { value = "CENTER", text = "Center" },
        { value = "END", text = "Right" },
    }, function() return barDraft.growFrom end, function(v) barDraft.growFrom = v end, 96)
    w.growFromLabel = UI.Row(pg, -124, "Grows from", growFrom, 14, LABEL_W)
    w.growFromInfo = CD.InfoIconAfter(w.growFromLabel, "Grows from",
        "Where the shown icons gather when some are hidden. Center keeps them in the middle, so the bar grows outward both ways as icons appear. Needs \"Close the gaps when an icon hides\" on.", pg)
    local spacing = UI.Slider(pg, 200, 0, 20, 1,
        function() return barDraft.spacing end, function(v) barDraft.spacing = v end)
    UI.Row(pg, -150, "Spacing", spacing, 14, LABEL_W)
    local closeGaps = UI.At(UI.Check(pg, "Close the gaps when an icon hides",
        function() return barDraft.closeGaps and true or false end,
        function(v) barDraft.closeGaps = v and true or false; Tab:RefreshBars() end), pg, 14, -182)
    UI.At(UI.Text(pg, "Icons hidden by \"Hide while on cooldown\" move together. When the game hides cooldowns (in combat, Mythic+, raids or PvP) a hidden icon keeps its place.", nil, UI.MUTED, RIGHT_W - 50), pg, 36, -204)
    local tooltips = UI.Segment(pg, TOOLTIP_CHOICES, function() return barDraft.tooltips or "OUT_OF_COMBAT" end,
        function(v) barDraft.tooltips = v end, 116)
    UI.Row(pg, -246, "Tooltips", tooltips, 14, LABEL_W)
    UI.Tooltip(tooltips, "Tooltips", "Mouse over an icon to see the spell's, buff's or item's tooltip: never, only out of combat, or always. Clicks still go through the icons to what is behind them.")
    w.barTooltips = tooltips
    local background = UI.Segment(pg, {
        { value = "BAR", text = "Whole bar" },
        { value = "ICONS", text = "Each icon only" },
        { value = "NONE", text = "None" },
    }, function() return barDraft.background end, function(v) barDraft.background = v end, 116)
    w.backgroundLabel = UI.Row(pg, -276, "ElvUI background", background, 14, LABEL_W)
    UI.Tooltip(background, "ElvUI background", "Which background the ElvUI appearance gives this bar. Shown only while Match ElvUI appearance is on (Home tab).")
    -- The row and its hint show only while the Home tab's Match ElvUI
    -- appearance is on; it has no effect otherwise.
    w.backgroundHint = UI.At(UI.Text(pg, "", nil, UI.MUTED, RIGHT_W - 28 - LABEL_W), pg, 14 + LABEL_W, -302)
    w.barName, w.orientation, w.growth, w.spacing = nameBox, orient, growth, spacing
    w.background, w.closeGaps, w.growFrom = background, closeGaps, growFrom
    for _, c in ipairs({ nameBox, shown, orient, growth, growFrom, spacing, tooltips, background, closeGaps }) do
        table.insert(controls, c)
    end
end

-- Returns a getter and setter for a color field { r, g, b, a } of the
-- draft. A change redraws the tab, so the samples follow it.
local function DraftColor(field, fallback)
    return function()
        local c = type(barDraft[field]) == "table" and barDraft[field] or fallback
        return c[1] or 1, c[2] or 1, c[3] or 1, c[4] or 1
    end, function(r, g, b, a)
        barDraft[field] = { r, g, b, a or 1 }
        Tab:RefreshBars()
    end
end

-- The two columns of a bar settings page.
local PAGE_LX, PAGE_LW = 14, 340
local PAGE_RX = PAGE_LX + PAGE_LW + 24
local PAGE_RW = RIGHT_W - PAGE_RX - 14

-- Returns true when the draft's ring is a relic ring standing in for the
-- border (a round icon with a relic ring art).
local function DraftRelic()
    return AV.RelicIsBorder(barDraft.iconShape == "ROUND", barDraft.ringArt, barDraft.showRing)
end

-- Builds the "Icon & Ring" page: the shared Icon & Ring panels. The icons'
-- shape and ring on the left; the border, the ring glow and a sample icon
-- in the bar's look on the right.
local function BuildIconsPage(pg, controls)
    local function changed() Tab:RefreshBars() end
    local function getCfg() return barDraft end
    -- This bar only: the bar keeps a look of its own. Unticked, it takes
    -- the look the other bars share.
    w.ownIconStyle = UI.At(UI.Check(pg, "This bar only", function() return barDraft.ownIconStyle == true end, function(v)
        barDraft.ownIconStyle = v and true or false
        if not v then
            local shared = CD.Tracker.SharedIconStyleBar(state.barId)
            if shared then CD.Tracker.CopyIconStyle(shared.config, barDraft) end
        end
        Tab:RefreshBars()
    end), pg, PAGE_LX, -46)
    UI.Tooltip(w.ownIconStyle, "This bar only", "Unticked, every bar shares one icon look: a change here changes all of them. Ticked, this bar keeps a look of its own, and changes here change only this bar.")
    w.iconShareNote = UI.Text(pg, "", nil, UI.MUTED, RIGHT_W - 200)
    w.iconShareNote:SetPoint("LEFT", w.ownIconStyle, "RIGHT", 120, 0)
    table.insert(controls, w.ownIconStyle)
    local left = AV.BuildIconRing(pg, PAGE_LX, -76, {
        getCfg = getCfg, changed = changed, width = PAGE_LW, labelW = LABEL_W,
        keys = { shape = "iconShape", ring = "showRing", ringArt = "ringArt", ringColor = "ringColor" },
        defaults = { shape = "SQUARE", ringArt = "DEFAULT" },
        shapes = { { value = "SQUARE", text = "Square" }, { value = "ROUND", text = "Round" } }, shapeW = 100,
    })
    local right = AV.BuildIconRing(pg, PAGE_RX, -76, {
        getCfg = getCfg, changed = changed, width = PAGE_RW, labelW = LABEL_W,
        keys = { border = "showBorder", borderSize = "borderSize", borderColor = "borderColor",
            glow = "ringGlow", glowColor = "ringGlowColor" },
        defaults = { borderSize = 2, glow = "NONE" },
        borderMax = CD.Tracker.BORDER_MAX,
        tips = { glow = "A soft glow round every icon's outline, always on as part of the bar's look: still, or breathing slowly in and out. To give one ability's icon a glow only while it is ready or its buff is up, use Glow on its row in Tracked Abilities. Both can show at once." },
        after = {
            glow = function(st)
                w.iconStyleNote = st:Note("", { lines = 3 }).fs
                st:Section("Sample")
                local holder = CreateFrame("Frame", nil, st)
                holder:SetSize(120, 120)
                st:Line(holder, { h = 126 })
                w.styleSample = CD.Tracker.CreatePreviewIcon(holder)
                w.styleSample:SetPoint("CENTER", holder, "CENTER", 0, 0)
            end,
        },
    })
    -- Rows that need their switch, or a round icon, dim without it.
    local function round() return barDraft.iconShape == "ROUND" end
    local function ringOn() return barDraft.showRing and true or false end
    left.rows.ringArt.enableIf = function() return ringOn() and round() end
    left.rows.ringColor.enableIf = ringOn
    local function borderOn() return barDraft.showBorder and not DraftRelic() end
    right.rows.borderSize.enableIf = borderOn
    right.rows.borderColor.enableIf = borderOn
    right.rows.glowColor.enableIf = function() return not DraftRelic() end
    UI.Tooltip(left.ringColor, "Ring color", "White keeps the ring's own colors. Any other color tints it.")
    UI.Tooltip(right.border, "Border", "A solid edge in the icon's shape, right round the picture. A relic ring takes the border's place.")
    UI.Tooltip(left.ring, "Ring", "A ring round each icon, the same as the Cast Bar's: NyxStudio's ring or a relic ring on round icons, the square ring on square ones.")
    w.iconPanel, w.glowPanel = left, right
    w.iconShape, w.showRing, w.ringArt, w.ringColor = left.shape, left.ring, left.ringArt, left.ringColor
    w.showBorder, w.borderSize, w.borderColor = right.border, right.borderSize, right.borderColor
    w.ringGlow, w.ringGlowColor = right.glow, right.glowColor
    table.insert(controls, left)
    table.insert(controls, right)
end

-- Shows the draft's look on the Icons page's sample icon.
local function RefreshStyleSample()
    local bar = state.barId and CD.Tracker.GetBar(state.barId)
    if not (bar and w.styleSample) then return end
    local item = bar.config.items[1] or CD.Tracker.NormalizeItemConfig(CD.Tracker.CreateDefaultItemConfig(SAMPLE_SPELL, "SPELL"))
    local look = setmetatable({ iconSize = math.min(barDraft.iconSize or 64, CD.Tracker.PREVIEW_MAX_SIZE) }, { __index = barDraft })
    local shown = setmetatable({ glow = false, bounce = false, showStacks = false, showDuration = false }, { __index = item })
    CD.Tracker.ShowPreview(w.styleSample, shown, look, "READY")
end
Tab._RefreshStyleSample = RefreshStyleSample

-- Creates a draft checkbox that redraws the tab when it changes.
local function LiveCheck(parent, label, field)
    return UI.Check(parent, label, function() return barDraft[field] and true or false end,
        function(v) barDraft[field] = v and true or false; Tab:RefreshBars() end)
end

-- Builds the "Frame & Fill" page: the frame round the whole bar with its
-- background color (Frame), or a picture behind the icons in the shared
-- art designer (Fill).
local function BuildFramePage(pg, controls)
    state.framePart = state.framePart or "FRAME"
    local part = UI.Segment(pg, FRAME_PARTS, function() return state.framePart end,
        function(v) state.framePart = v; Tab:RefreshBars() end, 90)
    UI.Row(pg, -46, "Editing", part, 14, LABEL_W)
    UI.Tooltip(part, "Editing", "Frame: a border round the whole bar, its background color and how far both reach past the icons. Fill: a picture behind the icons" .. (AV.HasNyxFills() and ", such as one of the Nyx fills." or "."))
    local inner = RIGHT_W - 28

    local frameView = CreateFrame("Frame", nil, pg)
    frameView:SetAllPoints()
    -- The picker's height: its color and size rows, then the grid of None
    -- and the borders, as many rows as the page's width needs.
    local cols = math.max(1, math.floor((inner + 6) / (AV.BORDER_PICK_CELL_W + 6)))
    local rows = math.ceil((#AV.BORDER_STYLES + 1) / cols)
    local pickH = 76 + rows * (AV.BORDER_PICK_CELL_H + 6)
    w.framePicker = AV.UI.BorderPicker(frameView, {
        x = 14, y = -76, w = inner, h = pickH,
        get = function() return barDraft.edgeStyle end,
        set = function(key) barDraft.edgeStyle = key end,
        getColor = function()
            local c = barDraft.edgeColor or { 1, 1, 1, 1 }
            return c[1] or 1, c[2] or 1, c[3] or 1, c[4] or 1, c.class
        end,
        setColor = function(r, g, b, a, cls) barDraft.edgeColor = NS.ClassColorTable(r, g, b, a, cls) end,
        getMatch = function() return barDraft.edgeMatch ~= false end,
        setMatch = function(on) barDraft.edgeMatch = on end,
        getSize = function() return barDraft.edgeSize end,
        setSize = function(n) barDraft.edgeSize = n end,
        matchColor = function()
            local c = barDraft.ringColor or { 1, 1, 1, 1 }
            return c[1] or 1, c[2] or 1, c[3] or 1
        end,
        matchLabel = "Match the ring color", matchWhat = "the ring color (on the Icons page)",
        noneNote = "No border round the bar.",
        changed = function() end,
    })
    local y = -76 - pickH - 10
    local backdrop = UI.At(LiveCheck(frameView, "Background color", "showBackdrop"), frameView, 14, y - 2)
    UI.Tooltip(backdrop, "Background color", "A flat color behind the icons, filling the frame. A fill picture is drawn over it.")
    local bgColor = UI.Swatch(frameView, function()
        local c = barDraft.bgColor or { 0, 0, 0, 0.6 }
        return c[1] or 0, c[2] or 0, c[3] or 0, c[4] or 1, c.class
    end, function(r, g, b, a, cls)
        barDraft.bgColor = NS.ClassColorTable(r, g, b, a, cls)
        Tab:RefreshBars()
    end, true)
    UI.At(bgColor, frameView, 14 + LABEL_W + 30, y)
    local padding = UI.Slider(frameView, 160, 0, CD.Tracker.PADDING_MAX, 1,
        function() return barDraft.framePadding or 4 end, function(v) barDraft.framePadding = v end)
    UI.Row(frameView, y - 30, "Padding", padding, 14, LABEL_W)
    UI.Tooltip(padding, "Padding", "How far the frame, background and fill reach past the icons, in pixels.")
    UI.At(UI.Text(frameView, "The frame and fill cover every icon's place, so they keep their size when icons hide. On a diagonal bar they fill the square the steps make.", nil, UI.MUTED, inner), frameView, 14, y - 60)

    local fillView = CreateFrame("Frame", nil, pg)
    fillView:SetAllPoints()
    w.fillDesigner = AV.UI.ArtDesigner(fillView, {
        get = function() return barDraft.fillArt end,
        set = function(a) barDraft.fillArt = a end,
        changed = function() if w.fillDesigner then w.fillDesigner:Sync() end end,
        defaults = function() return AV.CreateDefaultArtLayerConfig() end,
        target = function()
            local fw, fh = CD.Tracker.FrameSizeFor(barDraft)
            local pad = 2 * (barDraft.framePadding or 0)
            return { name = barDraft.name or "Tracker bar", width = fw + pad, height = fh + pad, bar = true }
        end,
        x = 14, y = -76, w = inner, h = 400,
        columns = 5, rows = 2,
        look = true, defaultBlend = "BLEND",
        forgetOnRemove = true,
        note = "Drawn behind the icons, over the background color." .. (AV.HasNyxFills() and " The Nyx Fills category has fills painted for bars." or ""),
    })
    w.frameView, w.fillView, w.framePart = frameView, fillView, part
    w.showBackdrop, w.bgColor, w.framePadding = backdrop, bgColor, padding
    for _, c in ipairs({ part, backdrop, bgColor, padding }) do table.insert(controls, c) end
end

-- Builds the "Visibility" page: the shared Visibility panel. Tracker bars
-- are kept per profile, so it has no spec rows.
local function BuildShowPage(pg, controls)
    w.showWhenPanel = AV.BuildShowWhen(pg, 14, -46, { getCfg = function() return barDraft end,
        changed = function() Tab:RefreshBars() end, width = RIGHT_W - 28, specs = false, noun = "bar" })
    UI.At(UI.Text(pg, "Test values, Move mode and the game's Edit Mode always show the bar, so you can set it up anywhere. A bar with Shown unticked (on Basics) stays hidden.", nil, UI.MUTED, RIGHT_W - 28), pg, 14, -204)
    table.insert(controls, w.showWhenPanel)
end

-- Returns the selected bar's saved settings, or nil.
local function LiveBarConfig()
    local bar = state.barId and CD.Tracker.GetBar(state.barId)
    return bar and bar.config or nil
end

-- Builds the "Size & Position" page: the icons' size on the left; where
-- the bar sits on the right, on the shared Size & Position panel. Both
-- change the bar at once.
local function BuildPositionPage(pg, controls)
    UI.Section(pg, "Icon size", PAGE_LX, -46, PAGE_LW)
    -- The icon height as shown: iconHeight, or iconSize while square.
    local function DraftHeight()
        local hv = tonumber(barDraft.iconHeight) or 0
        return hv > 0 and hv or (barDraft.iconSize or 64)
    end
    -- Sets the width and height; a height equal to the width is saved as
    -- 0 (square).
    local function SetIconSize(wv, hv)
        barDraft.iconSize, barDraft.iconHeight = wv, (hv ~= wv) and hv or 0
        UI.Refresh(controls)
    end
    local size = UI.Slider(pg, 160, CD.Tracker.ICON_SIZE_MIN, CD.Tracker.ICON_SIZE_MAX, 1,
        function() return barDraft.iconSize end,
        function(v)
            if barDraft.lockRatio and (tonumber(barDraft.iconHeight) or 0) > 0 then
                local nw, nh = CD.Tracker.KeepIconRatio(v, barDraft.iconSize or 64, DraftHeight())
                SetIconSize(nw, nh)
            else
                barDraft.iconSize = v
                if w.iconHeight then w.iconHeight:Refresh() end
            end
        end)
    UI.Row(pg, -74, "Icon width", size, PAGE_LX, LABEL_W)
    local height = UI.Slider(pg, 160, CD.Tracker.ICON_SIZE_MIN, CD.Tracker.ICON_SIZE_MAX, 1,
        DraftHeight,
        function(v)
            if barDraft.lockRatio then
                local nh, nw = CD.Tracker.KeepIconRatio(v, DraftHeight(), barDraft.iconSize or 64)
                SetIconSize(nw, nh)
            else
                barDraft.iconHeight = (v ~= barDraft.iconSize) and v or 0
                if w.squareIcons then w.squareIcons:Refresh() end
            end
        end)
    UI.Row(pg, -100, "Icon height", height, PAGE_LX, LABEL_W)
    local square = UI.At(UI.Check(pg, "Square icons",
        function() return (tonumber(barDraft.iconHeight) or 0) <= 0 end,
        function(v)
            barDraft.iconHeight = v and 0 or (barDraft.iconSize or 64)
            height:Refresh()
        end), pg, PAGE_LX + LABEL_W, -128)
    UI.Tooltip(square, "Square icons", "Keeps the icons square. Untick it, or move the height, for wider or taller icons; the picture is cropped to fit, never stretched. Round icons are always square.")
    local lock = UI.At(UI.Check(pg, "Lock the ratio",
        function() return barDraft.lockRatio == true end,
        function(v) barDraft.lockRatio = v and true or false end), pg, PAGE_LX + LABEL_W, -152)
    UI.Tooltip(lock, "Lock the ratio", "Moving the width moves the height with it (and the other way round), so wider or taller icons keep their shape as they grow or shrink. Match action bars turns this on.")
    -- Copies the width and height of your action bar buttons.
    local match = UI.At(UI.Button(pg, 140, 22, "Match action bars"), pg, PAGE_LX + LABEL_W, -180)
    match:SetScript("OnClick", function()
        local bw, bh, from = CD.ActionButtonSize()
        if not bw then
            NS.Print("Couldn't find an action bar button to measure.")
            return
        end
        barDraft.lockRatio = true
        SetIconSize(bw, bh)
        NS.Print(("Icons set to %d x %d from %s."):format(bw, bh, from))
    end)
    UI.Tooltip(match, "Match action bars", "Sets the icon width and height to the size of your first action bar button as it shows on screen (ElvUI, Bartender, Dominos or the game's own bars), and locks the ratio so resizing keeps that shape.")
    w.matchActionBars, w.iconSize, w.iconHeight, w.squareIcons, w.lockRatio = match, size, height, square, lock
    for _, c in ipairs({ size, height, square, lock }) do table.insert(controls, c) end

    w.placePanel = AV.BuildSizePosition(pg, PAGE_RX, -46, {
        getCfg = LiveBarConfig, width = PAGE_RW, labelW = LABEL_W, sliderW = 150, noun = "bar",
        size = false, layer = true,
        changed = function()
            -- A spot saved for the active Edit Mode layout would win over
            -- the new place, so it is cleared (bug b-cd-editmode-drag).
            local cfg = LiveBarConfig()
            if not cfg then return end
            local layout = CD.Tracker.GetActiveLayoutName()
            if layout and type(cfg.editModePositions) == "table" then cfg.editModePositions[layout] = nil end
            CD.Tracker.ApplyBarPosition(state.barId)
            CD.Tracker.SaveBarsToCharDB()
            Tab:RefreshBars()
        end,
        position = {
            excludeFrame = function() local bar = state.barId and CD.Tracker.GetBar(state.barId); return bar and bar.frame end,
            after = function(st)
                w.editModeNote = st:Note("", { color = UI.GOLD, lines = 4, showIf = function()
                    local cfg = LiveBarConfig()
                    local layout = CD.Tracker.GetActiveLayoutName()
                    return cfg ~= nil and layout ~= nil and type(cfg.editModePositions) == "table" and cfg.editModePositions[layout] ~= nil
                end }).fs
            end,
        },
    })
    local pp = w.placePanel
    w.pickTarget, w.attachTo, w.resetPosition = pp.pick, pp.attachTo, pp.reset
    w.barPoint, w.targetPoint, w.layerMenu, w.attachedTo, w.lostWarning = pp.point, pp.targetPoint, pp.layer, pp.target, pp.lostWarning
    UI.Tooltip(w.resetPosition, "Reset position", "Puts the bar back in the middle of the screen. A spot saved for it in Edit Mode for your current layout is cleared too.")
    for _, c in ipairs({ size, height, square, pp }) do table.insert(controls, c) end
end

-- Builds the Tracker Bars body.
local function BuildBars(body)
    local left = UI.At(UI.Panel(body, LEFT_W, BODY_H), body, 0, 0)
    UI.At(UI.Text(left, "Tracker bars (this character)", "GameFontNormal", nil, LEFT_W - 20), left, 10, -10)
    w.barRows = {}
    for i = 1, CD.Tracker.MAX_BARS do
        local row = UI.At(UI.ListRow(left, ROW_W, ROW_H), left, 8, -34 - (i - 1) * ROW_STEP)
        row:SetScript("OnClick", function(self) if self.barId then SelectBar(self.barId) end end)
        w.barRows[i] = row
    end
    w.noBars = UI.At(UI.Text(left, "No tracker bars yet. Click + New bar to make one.", nil, UI.MUTED, ROW_W - 8), left, 14, -40)
    UI.At(UI.Text(left, ("Up to %d bars. Each bar holds up to %d spells, buffs, items or trinkets."):format(CD.Tracker.MAX_BARS, CD.Tracker.MAX_ITEMS), nil, UI.MUTED, ROW_W - 8), left, 14, -34 - CD.Tracker.MAX_BARS * ROW_STEP - 8)
    w.newBar = Btn(left, 120, 22, "+ New bar", function()
        local id = CD.Tracker.NewBar()
        if not id then
            NS.Print(("You can have up to %d tracker bars."):format(CD.Tracker.MAX_BARS))
            return
        end
        SelectBar(id)
        Tab:Refresh()
    end)
    w.newBar:SetPoint("BOTTOMLEFT", left, "BOTTOMLEFT", 8, 8)
    w.deleteBar = Btn(left, 120, 22, "Delete bar", function()
        local id = state.barId
        local bar = id and CD.Tracker.GetBar(id)
        if not bar then return end
        Confirm(DIALOG_DELETE_BAR, ("Delete the tracker bar \"%s\" and everything on it?"):format(bar.config.name or "Tracker"), "Delete", function()
            CD.Tracker.RemoveBar(id)
            EnsureSharedBar()
            Tab:Refresh()
        end)
    end)
    w.deleteBar:SetPoint("BOTTOMRIGHT", left, "BOTTOMRIGHT", -8, 8)
    -- Import... and Export... (Shared/ImportExport.lua): one tracker bar,
    -- with its look and what it tracks, as a text string. An imported bar
    -- is added as a new bar.
    -- Only while Shared/ImportExport.lua is loaded.
    if AV.UI.ImportExportButtons then
        w.barIO = AV.UI.ImportExportButtons(left, {
            tool = "trackerbar", what = "tracker bar",
            export = function()
                local bar = state.barId and CD.Tracker.GetBar(state.barId)
                if not bar then return nil end
                local cfg = CD.Tracker.DeepCopy(bar.config)
                for _, k in ipairs({ "enabled", "locked", "editModePositions", "anchorFrameName", "point", "relativePoint", "x", "y", "xFrac", "yFrac" }) do cfg[k] = nil end
                return cfg
            end,
            import = function(data)
                if type(data) ~= "table" or type(data.items) ~= "table" then return false, "it holds no tracker bar." end
                local id = CD.Tracker.NewBar()
                if not id then return false, ("you already have %d tracker bars."):format(CD.Tracker.MAX_BARS) end
                local bar = CD.Tracker.GetBar(id)
                local keep = { locked = bar.config.locked, editModePositions = {} }
                local cfg = AV.MatchKindsDeep(CD.Tracker.DeepCopy(data), bar.config)
                -- At most a bar's worth of entries, each held to an
                -- entry's settings.
                local items = {}
                for _, item in ipairs(type(cfg.items) == "table" and cfg.items or {}) do
                    if type(item) == "table" and #items < CD.Tracker.MAX_ITEMS then
                        items[#items + 1] = AV.MatchKindsDeep(item, CD.Tracker.CreateDefaultItemConfig(nil, item.kind))
                    end
                end
                cfg.items = items
                for k, v in pairs(cfg) do bar.config[k] = v end
                bar.config.locked, bar.config.editModePositions = keep.locked, keep.editModePositions
                bar.config.enabled = true
                CD.Tracker.NormalizeBarConfig(bar.config)
                CD.Tracker.ApplyBarConfig(id)
                CD.Tracker.ApplyBarPosition(id)
                CD.Tracker.SaveBarsToCharDB()
                SelectBar(id)
                Tab:Refresh()
                return true
            end,
            exportNote = "The string holds the chosen bar's look and everything on it, not where it sits.",
            importNote = "Paste a NyxStudio tracker bar string, then click Import. It is added as a new bar in the middle of the screen.",
            importTip = "Paste a tracker bar string someone shared. It is added as a new bar.",
            exportTip = "Makes a text string of the chosen bar, with everything on it, to share or keep.",
        })
        w.barIO.import:SetWidth(120); w.barIO.export:SetWidth(120)
        w.barIO.import:SetPoint("BOTTOMLEFT", left, "BOTTOMLEFT", 8, 36)
        w.barIO.export:SetPoint("BOTTOMRIGHT", left, "BOTTOMRIGHT", -8, 36)
    end

    local p = UI.At(UI.Panel(body, RIGHT_W, BODY_H - 32), body, RIGHT_X, 0)
    w.barPanel = p
    w.barEmpty = UI.At(UI.Text(p, "Select a bar on the left, or click + New bar.", nil, UI.MUTED, RIGHT_W - 28), p, 14, -14)
    local form = CreateFrame("Frame", nil, p)
    form:SetAllPoints()
    w.barForm = form
    local controls = {}
    w.barControls = controls

    local pageChoices = {}
    for i, label in ipairs(BAR_PAGES) do pageChoices[i] = { value = i, text = label } end
    w.barPageTabs = UI.At(UI.Segment(form, pageChoices, function() return state.barPage or 1 end, ShowBarPage, 120), form, 14, -12)
    w.barPages = {}
    local builders = { BuildLayoutPage, BuildPositionPage, BuildIconsPage, BuildFramePage, BuildShowPage }
    for i, build in ipairs(builders) do
        local pg = CreateFrame("Frame", nil, form)
        pg:SetAllPoints()
        build(pg, controls)
        w.barPages[i] = pg
    end

    w.barApplyBar = UI.ApplyBar(body, RIGHT_W, "Changes show at once.", ApplyBarDraft, UndoBarChanges)
    w.barApplyBar:SetInstant()
    UI.Tooltip(w.barApplyBar.revert, "Undo changes", "Puts the bar back as it was when you chose it in the list, where it sits too.")
    -- Changes show at once: a draft change reaches the bar within a moment.
    local wait = 0
    body:SetScript("OnUpdate", function(_, elapsed)
        wait = wait + (elapsed or 0)
        if wait < 0.15 then return end
        wait = 0
        if WriteBarLive() then Tab:RefreshBars() end
    end)
    w.barApplyBar:SetPoint("BOTTOMLEFT", body, "BOTTOMLEFT", RIGHT_X, 0)
end

-- Redraws the Tracker Bars body.
function Tab:RefreshBars()
    if not w.barRows then return end
    local ids = CD.Tracker.GetBarIds()
    EnsureSharedBar()
    if state.barId and barDraft.name == nil then LoadBarDraft() end
    if state.barId and not (barSnapshot and barSnapshot.id == state.barId) then Tab.TakeBarSnapshot() end
    WriteBarLive()

    for i, row in ipairs(w.barRows) do
        local id = ids[i]
        local bar = id and CD.Tracker.GetBar(id)
        if bar then
            local n = #bar.config.items
            local on = bar.config.enabled ~= false
            local count = n == 1 and "1 icon" or (n .. " icons")
            row:SetData(bar.config.name or ("Bar " .. id), on and count or (count .. ", off"))
            row:SetSelected(id == state.barId)
            -- A bar that is turned off is listed in muted text.
            if on then row.name:SetTextColor(1, 1, 1) else row.name:SetTextColor(unpack(UI.MUTED)) end
            -- The tick turns the bar on or off at once.
            row:SetToggle(on, function(v)
                local b = CD.Tracker.GetBar(id)
                if not b then return end
                b.config.enabled = v and true or false
                CD.Tracker.UpdateBarVisibility(b)
                CD.Tracker.SaveBarsToCharDB()
                Tab:RefreshBars()
            end)
            row.barId = id
            row:Show()
        else
            row.barId = nil
            row:Hide()
        end
    end
    w.noBars:SetShown(#ids == 0)
    w.newBar:SetEnabled(#ids < CD.Tracker.MAX_BARS)
    w.deleteBar:SetEnabled(state.barId ~= nil)

    local bar = state.barId and CD.Tracker.GetBar(state.barId)
    w.barForm:SetShown(bar ~= nil)
    w.barEmpty:SetShown(bar == nil)
    w.barApplyBar.apply:SetEnabled(bar ~= nil)
    w.barApplyBar.revert:SetEnabled(bar ~= nil)
    if not bar then return end

    local page = state.barPage or 1
    for i, pg in ipairs(w.barPages) do pg:SetShown(i == page) end
    w.barPageTabs:Refresh()
    local elvLook = (NS:MatchElvUI() and NS.IsElvUILoaded()) and true or false
    w.background:SetShown(elvLook)
    w.backgroundLabel:SetShown(elvLook)
    w.backgroundHint:SetShown(elvLook)
    w.backgroundHint:SetTextColor(unpack(UI.MUTED))
    w.backgroundHint:SetText("Whole bar fills the space between the icons. Each icon only gives every icon its own edge and leaves the space between them see-through. None draws no background.")
    local words = ORDER_WORDS[barDraft.orientation] or ORDER_WORDS.HORIZONTAL
    for i, b in ipairs(w.growth.buttons) do b:SetText(words[i]) end
    local growWords = GROW_WORDS[barDraft.orientation] or GROW_WORDS.HORIZONTAL
    for i, b in ipairs(w.growFrom.buttons) do
        b:SetText(growWords[i])
        b:SetEnabled(barDraft.closeGaps ~= false)
    end
    w.growFromLabel:SetAlpha(barDraft.closeGaps ~= false and 1 or UI.DISABLED_ALPHA)
    UI.Refresh(w.barControls)

    -- Icon & Ring: whether the look is shared, what the icon style can
    -- show, and the sample in the draft's look.
    local sharing = 0
    for _, id in ipairs(ids) do
        local b = CD.Tracker.GetBar(id)
        if id ~= state.barId and b and b.config.ownIconStyle ~= true then sharing = sharing + 1 end
    end
    if barDraft.ownIconStyle == true then
        w.iconShareNote:SetText("This bar has a look of its own.")
    elseif sharing == 0 then
        w.iconShareNote:SetText("Shared with new bars you make.")
    else
        w.iconShareNote:SetText(("Shared with %d other %s: changes here change %s too."):format(sharing, sharing == 1 and "bar" or "bars", sharing == 1 and "it" or "them"))
    end
    local round = barDraft.iconShape == "ROUND"
    if DraftRelic() then
        w.iconStyleNote:SetText("A relic ring is the icon's border: it shows no other border and no glow.")
    elseif not round then
        w.iconStyleNote:SetText("Relic rings are for round icons. Square icons use the square ring.")
    else
        w.iconStyleNote:SetText("Rings reach past the icon's edge. Raise Spacing on Basics if they touch.")
    end
    RefreshStyleSample()

    -- Frame & Fill: one part at a time.
    w.framePart:Refresh()
    w.frameView:SetShown(state.framePart ~= "FILL")
    w.fillView:SetShown(state.framePart == "FILL")
    w.fillDesigner:SetShown(state.framePart == "FILL")
    w.framePicker:Sync()
    w.bgColor:SetAlpha(barDraft.showBackdrop and 1 or UI.DISABLED_ALPHA)
    if state.framePart == "FILL" then w.fillDesigner:Sync() end

    local layoutName = CD.Tracker.GetActiveLayoutName()
    if w.editModeNote and layoutName then
        w.editModeNote:SetText(("This bar has a spot saved in Edit Mode for your layout \"%s\", so that spot is used. Attached to and the points apply when a layout has no saved spot. Drag the bar or move it in Edit Mode to move that spot; Reset position, Attach to or Pick on screen clears it."):format(layoutName))
    end
    w.placePanel:Refresh()
end

--------------------------------------------------------------------------
-- Tracked Abilities sub-tab
-- One row per entry on the chosen bar: a spell, a buff or debuff, an item
-- or a trinket slot. Row controls save at once. "Edit..." opens a drawer
-- under the row with what the entry tracks, its look and a preview.
--------------------------------------------------------------------------

-- Returns the bar choices for the "Tracker bar" menu.
local function BarChoices()
    local out = {}
    for _, id in ipairs(CD.Tracker.GetBarIds()) do
        local bar = CD.Tracker.GetBar(id)
        local n = #bar.config.items
        table.insert(out, { value = id, text = ("%s (%d %s)"):format(bar.config.name or ("Bar " .. id), n, n == 1 and "icon" or "icons") })
    end
    return out
end

-- Returns the words for a trigger on an entry of the given kind.
local function TriggerText(kind, trigger)
    if kind == "BUFF" and trigger == "BUFF_ACTIVE" then return "It is up" end
    return TRIGGER_TEXT[trigger] or tostring(trigger)
end

-- Returns the trigger choices for one row: the ones its kind offers.
local function TriggerChoicesFor(row)
    return function()
        local item = AbilityItem(row.index)
        local kind = item and item.kind or "SPELL"
        local out = {}
        for _, t in ipairs(CD.Tracker.KIND_TRIGGERS[kind] or CD.Tracker.KIND_TRIGGERS.SPELL) do
            table.insert(out, { value = t, text = TriggerText(kind, t) })
        end
        return out
    end
end

-- Returns, for a buff entry, the line under its name, the line in its
-- drawer, their color and a note shown under its row (or nil), from how
-- the buff is read (CD.Tracker.BuffStatus).
local function BuffWords(item)
    if not ((item.spellID and item.spellID ~= 0) or item.auraName) then
        return "Click the icon to pick one", "Pick a buff to track.", UI.MUTED
    end
    local status = CD.Tracker.BuffStatus(item)
    if status == "HIDDEN" then
        local where = item.auraUnit == "target" and "Your debuff on target" or "Buff on you"
        return where, "The game hides this buff from addons in combat. Pick another with Pick a buff...",
            UI.RED, "The game hides this buff from addons. It works out of combat only."
    elseif status == "CDM" and not CD.Tracker.InCDMLayout(item.cdmID) then
        return "Not in Cooldown Manager",
            "Add it to the game's Cooldown Manager to use it in combat.", UI.GOLD
    elseif status == "CDM" then
        return "Cooldown Manager buff", "Follows the game's Cooldown Manager, so it works in combat.", UI.MUTED
    elseif status == "READABLE" then
        local where = item.auraUnit == "target" and "Your debuff on target" or "Buff on you"
        return where .. ", always readable", "The game never hides it from addons, so it works in combat.", UI.MUTED
    end
    local where = item.auraUnit == "target" and "Your debuff on target" or "Buff on you"
    return where, "", UI.MUTED
end
Tab._BuffWords = BuffWords

-- Returns the line under an entry's name (what it tracks), its color and
-- a note for under the row (or nil).
local function EntryDetail(item)
    local kind = item.kind or "SPELL"
    if kind == "BUFF" then
        local text, _, color, note = BuffWords(item)
        if note then color = UI.MUTED end
        return text, color, note
    elseif kind == "ITEM" then
        if not item.itemID then return "Click the icon to pick one" end
        local n = CD.Tracker.ItemCount(item.itemID)
        if n then return ("Item %d, you have %d"):format(item.itemID, n) end
        return "Item " .. item.itemID
    elseif kind == "TRINKET" then
        return item.slot == 14 and "Trinket slot 14 (bottom)" or "Trinket slot 13 (top)"
    end
    if item.spellID and item.spellID ~= 0 then return "Spell " .. item.spellID end
    return "Click the icon to pick one"
end

-- Opens or closes the drawer for the entry at index.
local function ToggleDrawer(index)
    if state.drawer == index then
        state.drawer = nil
    else
        state.drawer = index
    end
    Tab:RefreshAbilities()
end
Tab.ToggleDrawer = ToggleDrawer

-- Adds an entry of the given kind to the shown bar and opens what is
-- needed to fill it in: the spell picker for a spell, the item picker
-- for an item, the drawer and the buff picker for a buff, the drawer for
-- a trinket slot.
local function AddEntry(kind)
    local bar = AbilityBar()
    if not bar then NS.Print("Make a tracker bar first, on the Tracker Bars tab.") return end
    if #bar.config.items >= CD.Tracker.MAX_ITEMS then
        NS.Print(("A bar holds up to %d icons. Add another bar for more."):format(CD.Tracker.MAX_ITEMS))
        return
    end
    local index = CD.Tracker.AddItem(state.abilityBarId, kind == "SPELL" and 0 or nil, kind)
    CD.Tracker.SaveBarsToCharDB()
    if not index then return end
    if kind == "SPELL" then
        Tab:Refresh()
        OpenSpellPicker(index)
    elseif kind == "ITEM" then
        Tab:Refresh()
        OpenItemPicker(index)
    else
        state.drawer = index
        Tab:Refresh()
        if kind == "BUFF" then OpenBuffPicker(index) end
    end
end
Tab.AddEntry = AddEntry

-- Opens what fits an entry when its icon is clicked: the spell picker for
-- a spell, the item picker for an item, the buff picker for a buff, the
-- drawer for a trinket slot.
local function OnIconClick(index)
    local item = AbilityItem(index)
    if not item then return end
    if item.kind == "ITEM" then
        OpenItemPicker(index)
    elseif item.kind == "BUFF" then
        OpenBuffPicker(index)
    elseif item.kind == "TRINKET" then
        if state.drawer ~= index then ToggleDrawer(index) end
    else
        OpenSpellPicker(index)
    end
end

-- Creates the row's Edit button: gold text and edge with a gear, so it
-- stands out from the plain buttons. It reads "Close" while its drawer is
-- open.
local function EditButton(parent, onClick)
    local b = Btn(parent, 66, 22, "Edit...", onClick)
    local fs = b:GetFontString()
    fs:ClearAllPoints()
    fs:SetPoint("CENTER", b, "CENTER", 8, 0)
    fs:SetTextColor(unpack(UI.GOLD))
    local gear = b:CreateTexture(nil, "OVERLAY")
    gear:SetSize(14, 14)
    gear:SetPoint("LEFT", b, "LEFT", 8, 0)
    pcall(gear.SetTexture, gear, GEAR_ICON)
    b.gear = gear
    function b:SetSelected(on)
        self.selected = on and true or false
        UI.Flat(self, self.selected and UI.SELECTED_BG or EDIT_BG, self.selected and UI.SELECTED_BORDER or EDIT_BORDER)
    end
    function b:HoverOff()
        pcall(self.SetBackdropBorderColor, self, unpack(self.selected and UI.SELECTED_BORDER or EDIT_BORDER))
    end
    b:SetScript("OnLeave", b.HoverOff)
    b:SetSelected(false)
    return b
end

-- The game's gold, the glow color when an entry has no color of its own.
local GLOW_GOLD = { 1, 0.82, 0.1, 1 }

-- Creates the small glow color square on a row. getItem returns the
-- row's entry; saved runs after a change. A left click picks a color
-- (and colors the glow); a right click goes back to the game's gold.
local function GlowSwatch(parent, getItem, saved)
    local sw = CreateFrame("Button", nil, parent, "BackdropTemplate")
    sw:SetSize(16, 16)
    sw:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    local function color()
        local it = getItem()
        local c = it and it.glowTint and it.glowColor or GLOW_GOLD
        return c[1], c[2], c[3], c[4] or 1
    end
    function sw:Refresh()
        local r, g, b = color()
        UI.Flat(self, { r, g, b, 1 }, { 0.8, 0.8, 0.85, 1 })
    end
    sw:SetScript("OnClick", function(self, button)
        local it = getItem()
        if not it then return end
        if button == "RightButton" then
            it.glowTint = false
            saved()
            return
        end
        local r, g, b, a = color()
        UI.PickColor(r, g, b, a, false, function(nr, ng, nb)
            local cur = getItem()
            if not cur then return end
            cur.glowColor = { nr, ng, nb, 1 }
            cur.glowTint = true
            saved()
        end)
    end)
    UI.Tooltip(sw, "Glow color", "Click to pick the glow's color. Right-click to go back to the game's gold. The color shows in combat too.")
    sw:Refresh()
    return sw
end
Tab._GlowSwatch = GlowSwatch

-- Builds one entry row.
-- The arrow pictures for Move up and Move down.
local MOVE_ARROWS = {
    UP = "Interface\\Buttons\\Arrow-Up-Up",
    DOWN = "Interface\\Buttons\\Arrow-Down-Up",
}

-- Makes a small Move up or Move down button with an arrow picture.
local function MoveButton(parent, which, onClick)
    local b = Btn(parent, 18, 14, "", onClick)
    local arrow = b:CreateTexture(nil, "OVERLAY")
    arrow:SetSize(12, 12)
    arrow:SetPoint("CENTER", b, "CENTER", 0, which == "UP" and -2 or 2)
    pcall(arrow.SetTexture, arrow, MOVE_ARROWS[which])
    b.arrow = arrow
    b:SetScript("OnEnable", function(self) self.arrow:SetAlpha(1) end)
    b:SetScript("OnDisable", function(self) self.arrow:SetAlpha(UI.DISABLED_ALPHA) end)
    return b
end

-- Moves the icon in list row index by step (-1 up, 1 down) on the shown
-- bar, saves it and keeps an open drawer with its icon.
local function MoveAbility(index, step)
    local barId, to = state.abilityBarId, index + step
    if not CD.Tracker.MoveItem(barId, index, to) then return end
    CD.Tracker.SaveBarsToCharDB()
    if state.drawer == index then state.drawer = to
    elseif state.drawer == to then state.drawer = index end
    Tab:RefreshAbilities()
end
Tab.MoveAbility = MoveAbility

local function BuildAbilityRow(parent, i)
    local row = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    row:SetSize(ABILITY_ROW_W, ABILITY_ROW_H)
    row.index = i

    local iconBtn = CreateFrame("Button", nil, row, "BackdropTemplate")
    iconBtn:SetSize(26, 26)
    UI.At(iconBtn, row, 4, -4)
    UI.Flat(iconBtn, { 0.02, 0.02, 0.03, 1 }, { 0.25, 0.25, 0.3, 1 })
    local tex = iconBtn:CreateTexture(nil, "ARTWORK")
    tex:SetPoint("TOPLEFT", iconBtn, "TOPLEFT", 1, -1)
    tex:SetPoint("BOTTOMRIGHT", iconBtn, "BOTTOMRIGHT", -1, 1)
    tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    iconBtn.texture = tex
    iconBtn:RegisterForDrag("LeftButton")
    iconBtn:SetScript("OnReceiveDrag", function() TakeDroppedSpell(row.index) end)
    iconBtn:SetScript("OnClick", function()
        if not TakeDroppedSpell(row.index) then OnIconClick(row.index) end
    end)
    UI.Tooltip(iconBtn, "What it tracks", "Drag a spell from your spellbook or an item from your bags onto this icon, or click it to pick one.")
    row.icon = iconBtn

    row.name = UI.At(UI.Text(row, "", "GameFontHighlight"), row, 38, -5)
    row.name:SetWidth(180)
    row.name:SetWordWrap(false)
    -- The gray line under the name sits on a small frame of its own, so
    -- hovering it explains how a buff is read.
    local subHost = CreateFrame("Frame", nil, row)
    subHost:SetSize(184, 12)
    UI.At(subHost, row, 38, -20)
    row.sub = UI.At(UI.Text(subHost, "", nil, UI.MUTED), subHost, 0, 0)
    row.sub:SetWidth(184)
    row.sub:SetWordWrap(false)
    subHost:EnableMouse(true)
    subHost:SetScript("OnEnter", function(self)
        local it = AbilityItem(row.index)
        if not (it and it.kind == "BUFF" and GameTooltip) then return end
        local _, long = BuffWords(it)
        if long == "" then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(CD.Tracker.GetEntryName(it))
        GameTooltip:AddLine(long, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    subHost:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    row.subHost = subHost
    -- A small note under the row, shown only when the entry needs one
    -- (a buff the game hides from addons).
    row.note = UI.At(UI.Text(row, "", nil, UI.RED, ABILITY_ROW_W - 50), row, 38, -ABILITY_ROW_H + 2)
    row.note:SetWordWrap(false)
    row.note:Hide()

    row.trigger = UI.At(UI.Dropdown(row, 150, TriggerChoicesFor(row),
        function() local it = AbilityItem(row.index); return it and it.trigger or "COOLDOWN_READY" end,
        function(v)
            local it = AbilityItem(row.index)
            if not it then return end
            it.trigger = v
            SaveBar(state.abilityBarId, true)
            Tab:RefreshAbilities()
        end), row, 226, -7)

    row.checks = {}
    local fields = { "glow", "bounce", "showStacks", "showDuration" }
    for j, field in ipairs(fields) do
        row.checks[j] = UI.At(UI.Check(row, "",
            function() local it = AbilityItem(row.index); return it and it[field] and true or false end,
            function(v)
                local it = AbilityItem(row.index)
                if not it then return end
                it[field] = v and true or false
                SaveBar(state.abilityBarId, true)
                if state.drawer == row.index then Tab:RefreshAbilities() end
            end), row, CHECK_X[j] - ROW_X, -9)
    end
    row.glowColor = GlowSwatch(row, function() return AbilityItem(row.index) end, function()
        SaveBar(state.abilityBarId, true)
        Tab:RefreshAbilities()
    end)
    UI.At(row.glowColor, row, CHECK_X[1] - ROW_X + 22, -9)

    row.remove = Btn(row, 22, 22, "X", function()
        local it = AbilityItem(row.index)
        if not it then return end
        local barId, index = state.abilityBarId, row.index
        Confirm(DIALOG_REMOVE_ABILITY, ("Remove %s from this tracker bar?"):format(CD.Tracker.GetEntryName(it)), "Remove", function()
            CD.Tracker.RemoveItem(barId, index)
            CD.Tracker.SaveBarsToCharDB()
            if state.drawer == index then state.drawer = nil
            elseif state.drawer and state.drawer > index then state.drawer = state.drawer - 1 end
            Tab:Refresh()
        end)
    end)
    row.remove:SetPoint("RIGHT", row, "RIGHT", -6, 0)
    UI.Tooltip(row.remove, "Remove", "Removes this icon from the bar.")
    row.edit = EditButton(row, function() ToggleDrawer(row.index) end)
    row.edit:SetPoint("RIGHT", row.remove, "LEFT", -6, 0)
    UI.Tooltip(row.edit, "Edit", "Opens this icon's settings: what it tracks, how it animates and how its stack count looks, with a preview.")
    -- Move up and Move down, stacked left of Edit: the icon's place on the
    -- bar follows its place in this list.
    row.up = MoveButton(row, "UP", function() MoveAbility(row.index, -1) end)
    row.up:SetPoint("BOTTOMRIGHT", row.edit, "LEFT", -6, 1)
    UI.Tooltip(row.up, "Move up", "Moves this icon one place up the list, and one place earlier on the bar.")
    row.down = MoveButton(row, "DOWN", function() MoveAbility(row.index, 1) end)
    row.down:SetPoint("TOPRIGHT", row.edit, "LEFT", -6, -1)
    UI.Tooltip(row.down, "Move down", "Moves this icon one place down the list, and one place later on the bar.")
    return row
end

-- The stack and time texts' outlines.
local TEXT_OUTLINES = {
    { value = "NONE", text = "No outline" },
    { value = "OUTLINE", text = "Thin outline" },
    { value = "THICKOUTLINE", text = "Thick outline" },
}

-- Returns a small color swatch for the field key of the open entry (a
-- color { r, g, b, a }). A click picks the color; a right click turns
-- class color on or off (the color follows the character logged in; a
-- small C shows on the square).
local function TextSwatch(parent, item, key, title, save)
    local sw = CreateFrame("Button", nil, parent, "BackdropTemplate")
    sw:SetSize(18, 18)
    sw:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    local function color()
        local it = item()
        local c = it and it[key] or { 1, 1, 1, 1 }
        return c[1], c[2], c[3], c[4] or 1
    end
    sw.classMark = sw:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    sw.classMark:SetPoint("CENTER", sw, "CENTER", 0, 0)
    sw.classMark:SetText("C")
    function sw:Refresh()
        local r, g, b = color()
        UI.Flat(self, { r, g, b, 1 }, { 0.8, 0.8, 0.85, 1 })
        local it = item()
        self.classMark:SetShown(it and type(it[key]) == "table" and it[key].class == true or false)
        local light = (r * 0.3 + g * 0.59 + b * 0.11) > 0.6
        self.classMark:SetTextColor(light and 0 or 1, light and 0 or 1, light and 0 or 1, 1)
    end
    sw:SetScript("OnClick", function(self, button)
        local it = item()
        if not it then return end
        if button == "RightButton" then
            local r, g, b, a = color()
            if type(it[key]) == "table" and it[key].class then
                it[key] = NS.ClassColorTable(r, g, b, a, nil)
            else
                local cr, cg, cb = UI.ClassRGB()
                if not cr then return end
                it[key] = NS.ClassColorTable(cr, cg, cb, a, true)
            end
            save(true)
            return
        end
        local r, g, b, a = color()
        UI.PickColor(r, g, b, a, false, function(nr, ng, nb)
            local cur = item()
            if not cur then return end
            cur[key] = { nr, ng, nb, 1 }
            save(true)
        end)
    end)
    UI.Tooltip(sw, title, "Click to pick the color. " .. UI.CLASS_COLOR_TIP)
    sw:Refresh()
    return sw
end
Tab._TextSwatch = TextSwatch

-- The stack count's places.
local STACK_POSITIONS = {
    { value = "CENTER", text = "Center" },
    { value = "TOPLEFT", text = "Top left" },
    { value = "TOPRIGHT", text = "Top right" },
    { value = "BOTTOMLEFT", text = "Bottom left" },
    { value = "BOTTOMRIGHT", text = "Bottom right" },
}

-- Builds the drawer's "What it tracks" part on page pg: the kind menu,
-- the fields each kind needs (shown only for that kind) and "Hide while
-- on cooldown".
local function BuildTrackedPart(d, pg, item, save, controls, RX, RL)
    UI.Section(pg, "What it tracks", RX, -36, 368)
    d.kind = UI.Dropdown(pg, 160, KIND_CHOICES,
        function() local it = item(); return it and it.kind or "SPELL" end,
        function(v)
            local it = item()
            if not it or it.kind == v then return end
            it.kind = v
            if not CD.Tracker.Contains(CD.Tracker.KIND_TRIGGERS[v], it.trigger) then it.trigger = CD.Tracker.DefaultTriggerFor(v) end
            save(true)
            if v == "ITEM" and not it.itemID then OpenItemPicker(state.drawer) end
        end)
    UI.Row(pg, -62, "Type", d.kind, RX, RL)
    table.insert(controls, d.kind)
    d.kindParts = { SPELL = {}, BUFF = {}, ITEM = {}, TRINKET = {} }
    local function part(kind, ...)
        for _, x in ipairs({ ... }) do table.insert(d.kindParts[kind], x) end
    end

    -- Spell
    d.spellBox = UI.Edit(pg, 90, function() local it = item(); return it and it.spellID or "" end, function(text)
        local n = tonumber(text)
        local it = item()
        if it and n and n > 0 then
            it.spellID = math.floor(n)
            save(true)
        else
            d.spellBox:Refresh()
        end
    end)
    d.spellBox:SetScript("OnReceiveDrag", function() TakeDroppedSpell(state.drawer) end)
    local spellLabel = UI.Row(pg, -88, "Spell ID", d.spellBox, RX, RL)
    local spellHint = UI.Text(pg, "or drag one onto the icon", nil, UI.MUTED)
    spellHint:SetPoint("LEFT", d.spellBox, "RIGHT", 8, 0)
    d.pickSpell = UI.At(Btn(pg, 130, 20, "Pick a spell...", function() OpenSpellPicker(state.drawer) end), pg, RX + RL, -114)
    part("SPELL", d.spellBox, spellLabel, spellHint, d.pickSpell)

    -- Buff or debuff: chosen in the buff picker, which offers only buffs
    -- that keep working in combat. The line under it says how it is read.
    d.buffName = UI.Text(pg, "", "GameFontHighlight")
    d.buffName:SetWidth(140)
    d.buffName:SetWordWrap(false)
    local buffLabel = UI.Row(pg, -88, "Buff", d.buffName, RX, RL)
    d.buffName:ClearAllPoints()
    d.buffName:SetPoint("TOPLEFT", pg, "TOPLEFT", RX + RL, -92)
    d.pickBuff = UI.At(Btn(pg, 110, 20, "Pick a buff...", function() OpenBuffPicker(state.drawer) end), pg, RX + RL + 146, -86)
    UI.Tooltip(d.pickBuff, "Pick a buff", "Choose from the buffs that keep working in combat: your spec's buffs in the game's Cooldown Manager, and the ones the game never hides from addons.")
    d.buffStatus = UI.At(UI.Text(pg, "", nil, UI.MUTED, 368 - RL), pg, RX + RL, -112)
    part("BUFF", d.buffName, buffLabel, d.pickBuff, d.buffStatus)

    -- Item
    d.itemBox = UI.Edit(pg, 90, function() local it = item(); return it and it.itemID or "" end, function(text)
        local n = tonumber(text)
        local it = item()
        if it and n and n > 0 then
            it.itemID = math.floor(n)
            save(true)
        else
            d.itemBox:Refresh()
        end
    end)
    local itemLabel = UI.Row(pg, -88, "Item ID", d.itemBox, RX, RL)
    local itemHint = UI.Text(pg, "or drag one onto the icon", nil, UI.MUTED)
    itemHint:SetPoint("LEFT", d.itemBox, "RIGHT", 8, 0)
    d.pickItem = UI.At(Btn(pg, 130, 20, "Pick from bags...", function() OpenItemPicker(state.drawer) end), pg, RX + RL, -114)
    part("ITEM", d.itemBox, itemLabel, itemHint, d.pickItem)

    -- Trinket slot
    d.slot = UI.Segment(pg, {
        { value = 13, text = "Top (slot 13)" },
        { value = 14, text = "Bottom (slot 14)" },
    }, function() local it = item(); return it and it.slot or 13 end,
    function(v) local it = item(); if it then it.slot = v; save(true) end end, 120)
    local slotLabel = UI.Row(pg, -88, "Slot", d.slot, RX, RL)
    d.slotNow = UI.At(UI.Text(pg, "", nil, UI.MUTED, 368 - RL), pg, RX + RL, -118)
    d.slotNow:SetWordWrap(false)
    part("TRINKET", d.slot, slotLabel, d.slotNow)

    for _, c in ipairs({ d.spellBox, d.itemBox, d.slot }) do table.insert(controls, c) end

    d.hideOnCooldown = UI.At(UI.Check(pg, "Hide while on cooldown",
        function() local it = item(); return it and it.hideOnCooldown and true or false end,
        function(v) local it = item(); if it then it.hideOnCooldown = v and true or false; save(true) end end), pg, RX, -144)
    d.hideInfo = CD.InfoIconAfter(d.hideOnCooldown.label, "Hide while on cooldown",
        "Shows the icon only while it is ready (a buff: only while it is up). In combat the game can hide this, and then the icon fades but keeps its place.", pg)
    table.insert(controls, d.hideOnCooldown)
    d.needUsable = UI.At(UI.Check(pg, "Wait until usable",
        function() local it = item(); return it and it.needUsable and true or false end,
        function(v) local it = item(); if it then it.needUsable = v and true or false; save(true) end end), pg, RX + 196, -144)
    -- Beside Hide while on cooldown's info icon, so it never covers it.
    d.needUsable:ClearAllPoints()
    d.needUsable:SetPoint("TOP", d.hideOnCooldown, "TOP", 0, 0)
    d.needUsable:SetPoint("LEFT", d.hideInfo, "RIGHT", 8, 0)
    d.usableInfo = CD.InfoIconAfter(d.needUsable.label, "Wait until usable",
        "Counts the spell as ready only when you can cast it, the way your action bar shows it: off cooldown and with enough of its resource (Fel Devastation needs 50 Fury). Until then the icon is dimmed, or hidden with Hide while on cooldown, and it does not glow or animate.", pg)
    -- Its info icon sits right after the text itself (no room kept for
    -- wider fonts), so it stays inside the drawer.
    d.usableInfo.after = nil
    d.usableInfo:ClearAllPoints()
    d.usableInfo:SetPoint("LEFT", d.needUsable.label, "RIGHT", 4, 0)
    part("SPELL", d.needUsable, d.usableInfo)
    table.insert(controls, d.needUsable)
end

-- Builds the drawer's "Appearance" part on page pg: how the icon animates and
-- how its stack count and time left look (size, color, corner, outline).
-- The glow's color is on the row. Animation, stack and time settings are
-- dimmed while their check mark on the row is off.
local function BuildLookPart(d, pg, item, save, controls, LX, LL)
    UI.Section(pg, "Appearance", LX, -36, 340)
    d.bounceStyle = UI.Segment(pg, {
        { value = "REGULAR", text = "Pulse" },
        { value = "EXTRA", text = "Bounce" },
    }, function() local it = item(); return it and it.bounceStyle or "REGULAR" end,
    function(v) local it = item(); if it then it.bounceStyle = v; save(true) end end, 90)
    d.bounceLabel = UI.Row(pg, -62, "Animation", d.bounceStyle, LX, LL)
    CD.InfoIconAfter(d.bounceLabel, "Animation", "Pulse grows and shrinks the icon in place. Bounce makes it jump with a squash and stretch and a quick second hop. Press Play under Preview to see it.", pg)
    d.bounceWhen = UI.Dropdown(pg, 226, BOUNCE_WHEN,
        function() local it = item(); return it and it.bounceWhen or "ONCE" end,
        function(v) local it = item(); if it then it.bounceWhen = v; save(true) end end)
    d.whenLabel = UI.Row(pg, -88, "Repeat", d.bounceWhen, LX, LL)
    CD.InfoIconAfter(d.whenLabel, "Repeat", "Once plays when the icon becomes active. Keeps animation repeats the pulse or bounce, with a short pause, for as long as it is active.", pg)

    -- Stack count and time left: a size slider and color swatch, then a
    -- corner and outline menu, for each.
    local function TextRows(which, y, name, sizeInfo, cornerInfo)
        local scaleKey, colorKey, posKey, outlineKey = which .. "Scale", which .. "Color", which .. "Pos", which .. "Outline"
        local size = UI.Slider(pg, 80, CD.Tracker.TEXT_SCALE_MIN, CD.Tracker.TEXT_SCALE_MAX, 0.1,
            function() local it = item(); return it and it[scaleKey] or 1 end,
            function(v) local it = item(); if it then it[scaleKey] = v; save(true) end end,
            function(v) return math.floor(v * 100 + 0.5) .. "%" end)
        local sizeLabel = UI.Row(pg, y, name .. " size", size, LX, LL)
        CD.InfoIconAfter(sizeLabel, name .. " size", sizeInfo, pg)
        local swatch = TextSwatch(pg, item, colorKey, name .. " color", save)
        swatch:SetPoint("LEFT", size, "RIGHT", 6, 0)
        local corner = UI.Dropdown(pg, 110, STACK_POSITIONS,
            function() local it = item(); return it and it[posKey] or "BOTTOMRIGHT" end,
            function(v) local it = item(); if it then it[posKey] = v; save(true) end end)
        local cornerLabel = UI.Row(pg, y - 26, name .. " corner", corner, LX, LL)
        CD.InfoIconAfter(cornerLabel, name .. " corner", cornerInfo, pg)
        local outline = UI.Dropdown(pg, 110, TEXT_OUTLINES,
            function() local it = item(); return it and it[outlineKey] or "OUTLINE" end,
            function(v) local it = item(); if it then it[outlineKey] = v; save(true) end end)
        outline:SetPoint("LEFT", corner, "RIGHT", 6, 0)
        UI.Tooltip(outline, name .. " outline", "The outline around the numbers.")
        for _, c in ipairs({ size, corner, outline }) do table.insert(controls, c) end
        return { size = size, swatch = swatch, corner = corner, outline = outline, labels = { sizeLabel, cornerLabel } }
    end
    d.stackText = TextRows("stack", -114, "Stack",
        "How big the stack count is (100% is the regular size). The square beside it sets its color.",
        "Where on the icon the stack count sits, and its outline. In the same corner as the time left, set the same way, the two share one text; set differently, the stack count sits beside it.")
    d.timeText = TextRows("time", -166, "Time",
        "How big the time left is (100% is the regular size). The square beside it sets its color.",
        "Where on the icon the time left sits, and its outline.")
    -- The stack settings' controls under their older names.
    d.stackSize, d.stackPos = d.stackText.size, d.stackText.corner
    d.sizeLabel, d.posLabel = d.stackText.labels[1], d.stackText.labels[2]
    d.lookNote = UI.At(UI.Text(pg, "Animation, stack and time settings are dimmed while Animate, Stacks or Time is off on the row.", nil, UI.MUTED, 340), pg, LX, -222)
    UI.At(UI.Text(pg, "When the game hides this icon's state (in combat, Mythic+, raids or PvP), it can't tell the moment the icon becomes active, so instead of bouncing the icon shows a soft flash of light while it is active.", nil, UI.MUTED, 340), pg, LX, -250)
    for _, c in ipairs({ d.bounceStyle, d.bounceWhen }) do table.insert(controls, c) end
end

-- Builds the drawer's live preview on page pg: the open entry's icon with
-- its bar's shape and size, its glow and stack and time text with sample
-- numbers, and its bounce (Play bounces once; "Keeps animation" repeats
-- by itself). "Ready" and "On cooldown" show both states; on cooldown an
-- icon that "Hide while on cooldown" hides on the bar is drawn faded.
-- Every change in the drawer shows on it at once.
local function BuildPreviewPart(d, pg, RX)
    UI.Section(pg, "Preview", RX, -178, 368)
    local box = UI.At(UI.Picture(pg, 112, 76), pg, RX, -202)
    box.texture:SetColorTexture(0.05, 0.05, 0.06, 1)
    pcall(box.SetClipsChildren, box, true)
    local icon = CD.Tracker.CreatePreviewIcon(box)
    icon:SetPoint("CENTER", box, "CENTER", 0, 0)
    d.previewBox, d.previewIcon = box, icon
    d.previewState = UI.Segment(pg, {
        { value = "READY", text = "Ready" },
        { value = "COOLDOWN", text = "On cooldown" },
    }, function() return state.previewState or "READY" end, function(v)
        state.previewState = v
        Tab:UpdateEntryPreview()
    end, 96)
    UI.At(d.previewState, pg, RX + 124, -202)
    d.previewPlay = UI.At(Btn(pg, 70, 20, "Play", function()
        CD.Tracker.PlayPreviewBounce(icon)
    end), pg, RX + 124, -228)
    UI.Tooltip(d.previewPlay, "Play", "Plays the animation once, the way it plays when the icon becomes active.")
    d.previewNote = UI.At(UI.Text(pg, "Sample numbers. Faded: hidden on the bar.", nil, UI.MUTED, 240), pg, RX + 124, -256)
    box:SetScript("OnUpdate", function() CD.Tracker.TickPreview(icon, GetTime()) end)
end

-- Shows the open entry on the drawer's preview.
function Tab:UpdateEntryPreview()
    local d = w.drawer
    local item = AbilityItem(state.drawer)
    local bar = AbilityBar()
    if not (d and d.previewIcon and item and bar) then return end
    d.previewState.buttons[2]:SetText(item.kind == "BUFF" and "Not up" or "On cooldown")
    CD.Tracker.ShowPreview(d.previewIcon, item, bar.config, state.previewState or "READY")
    d.previewPlay:SetEnabled(item.bounce and true or false)
end

-- Moves every child and region of frame that is placed against frame up
-- by dy. Pieces placed against one of those pieces follow them.
local function MoveUp(frame, dy)
    local pieces = { frame:GetChildren() }
    for _, r in ipairs({ frame:GetRegions() }) do pieces[#pieces + 1] = r end
    for _, p in ipairs(pieces) do
        local points = {}
        for i = 1, p:GetNumPoints() do points[i] = { p:GetPoint(i) } end
        local moved = false
        for _, pt in ipairs(points) do
            if pt[2] == frame then pt[5] = (pt[5] or 0) + dy; moved = true end
        end
        if moved then
            p:ClearAllPoints()
            for _, pt in ipairs(points) do p:SetPoint(pt[1], pt[2], pt[3], pt[4], pt[5]) end
        end
    end
end

-- Builds the drawer (one, moved under whichever row is open): what it
-- tracks, its look and a preview, all on one page.
local function BuildDrawer(parent)
    local d = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    d:SetSize(ABILITY_ROW_W, DRAWER_H)
    UI.Flat(d, UI.DRAWER_BG, UI.SELECTED_BORDER)
    d:Hide()
    local controls = {}
    d.controls = controls
    local function item() return AbilityItem(state.drawer) end
    local function save(rebuild)
        SaveBar(state.abilityBarId, rebuild)
        Tab:RefreshAbilities()
    end

    local pg = CreateFrame("Frame", nil, d)
    pg:SetAllPoints()
    d.page = pg
    local LX, LL = 12, 124
    local RX, RL = 380, 110
    BuildLookPart(d, pg, item, save, controls, LX, LL)
    BuildTrackedPart(d, pg, item, save, controls, RX, RL)
    BuildPreviewPart(d, pg, RX)
    -- The parts are laid out from y = -36 (room once kept for page tabs);
    -- move everything placed on the page up so the headings start near
    -- the drawer's top edge.
    MoveUp(pg, DRAWER_TOP_TRIM)
    return d
end

-- Builds the Tracked Abilities body.
local function BuildAbilities(body)
    local lbl = UI.At(UI.Text(body, "Tracker bar", nil, UI.LABEL), body, 0, -8)
    w.abilityBar = UI.Dropdown(body, 220, BarChoices, function() return state.abilityBarId end, function(v)
        SetSharedBar(v)
        Tab:RefreshAbilities()
    end)
    w.abilityBar:SetPoint("LEFT", lbl, "RIGHT", 10, 0)

    -- One add button per kind, right-aligned along the top.
    local adds = {
        { "TRINKET", "+ Trinket", "addTrinket", "Adds an icon that follows the trinket in your top or bottom trinket slot." },
        { "ITEM", "+ Item", "addItem", "Adds an item, such as a potion or healthstone. Pick it from your bags or type its ID." },
        { "BUFF", "+ Buff", "addBuff", "Adds a buff from the buff picker: your spec's buffs in the game's Cooldown Manager and the ones the game never hides, so it keeps working in combat." },
        { "SPELL", "+ Spell", "addSpell", "Adds a spell from your spellbook, racials and general spells too." },
    }
    w.addButtons = {}
    local x = 0
    for _, a in ipairs(adds) do
        local b = Btn(body, 76, 22, a[2], function() AddEntry(a[1]) end)
        b:SetPoint("TOPRIGHT", body, "TOPRIGHT", -x, -4)
        UI.Tooltip(b, a[2]:sub(3), a[4])
        w[a[3]] = b
        table.insert(w.addButtons, b)
        x = x + 80
    end
    local addLabel = UI.Text(body, "Add to this bar", nil, UI.LABEL)
    addLabel:SetPoint("RIGHT", w.addSpell, "LEFT", -8, 0)

    local p = UI.At(UI.Panel(body, PAGE_W, ABILITY_PANEL_H), body, 0, ABILITY_PANEL_Y)
    w.abilityPanel = p
    -- Column headings. "Tracks" and "Effects start when" sit over the
    -- name and the menu. The four checkbox headings are laid out from
    -- their measured widths: each heading, a small gap, its info icon,
    -- then a gap before the next heading, so no pair ever touches the
    -- next; each row's checkbox sits under its heading.
    local cols = {
        { "Tracks", 14 },
        { "Effects start when", 236, "When the icon's glow and animation start: when it is ready, when a buff is up, or on the game's proc glow. While that holds, the icon is active." },
        { "Glow", nil, "Shows a glow on this ability's icon only while it is active (see Effects start when): the gold ring the game puts on action buttons, or a round ring that breathes on round icons. This is separate from Ring glow on the bar's Icon & Ring page, which is always on as part of the look; both can show at once. The square next to the check mark is the glow's color: click it to pick one, right-click to go back to gold." },
        { "Animate", nil, "Makes the icon animate when it becomes active. Choose Pulse or Bounce, and once or again and again, with Edit..." },
        { "Stacks", nil, "Shows the stack count (for an item, how many you have) on the icon." },
        { "Time", nil, "Shows the seconds left on the cooldown, or on the buff, in the icon's corner." },
    }
    w.abilityHeads, w.abilityInfo, w.headingFonts = {}, {}, {}
    local x, check = HEAD_START, 0
    for _, c in ipairs(cols) do
        local fs = UI.Text(p, c[1], nil, UI.MUTED)
        local hx = c[2] or x
        UI.At(fs, p, hx, -10)
        table.insert(w.abilityHeads, fs)
        w.headingFonts[c[1]] = fs
        if c[3] then
            local icon = CD.InfoIconAfter(fs, c[1], c[3], p)
            table.insert(w.abilityHeads, icon)
            w.abilityInfo[c[1]] = icon
        end
        if not c[2] then
            check = check + 1
            CHECK_X[check] = hx + 2
            x = hx + CD.InfoIconOffset(fs) + INFO_SIZE + HEAD_GAP
        end
    end

    local scroll = CreateFrame("ScrollFrame", nil, p)
    scroll:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -28)
    scroll:SetSize(PAGE_W - 12, ABILITY_PANEL_H - 34)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(PAGE_W - 12, 10)
    scroll:SetScrollChild(child)
    w.abilityScroll, w.abilityChild = scroll, child
    w.abilityScrollBar = ScrollBar(p, scroll, -4, -30, ABILITY_PANEL_H - 38)

    w.abilityRows = {}
    for i = 1, CD.Tracker.MAX_ITEMS do
        w.abilityRows[i] = BuildAbilityRow(child, i)
    end
    w.drawer = BuildDrawer(child)
    w.abilityEmpty = UI.Text(child, "", nil, UI.MUTED, PAGE_W - 40)
    w.abilityFooter = UI.Text(child, "Drag a spell from your spellbook or an item from your bags onto an icon to swap it.", nil, UI.MUTED, 600)
end

-- Sets a row's icon picture: the entry's own icon.
local function SetRowIcon(row, item)
    pcall(row.icon.texture.SetTexture, row.icon.texture, CD.Tracker.GetEntryIcon(item))
end

-- Fills the open drawer from its entry.
local function RefreshDrawer(d, openItem)
    local kind = openItem.kind or "SPELL"
    for k, parts in pairs(d.kindParts) do
        for _, x in ipairs(parts) do x:SetShown(k == kind) end
    end
    UI.Refresh(d.controls)
    d.hideOnCooldown.label:SetText(kind == "BUFF" and "Hide while it is not up" or "Hide while on cooldown")
    CD.PlaceInfoIcon(d.hideInfo)
    if kind == "TRINKET" then
        local name = CD.Tracker.GetItemName(CD.Tracker.SlotItemID(openItem.slot or 13))
        d.slotNow:SetText(name and ("Now: " .. name) or "Nothing equipped there")
    end
    if kind == "BUFF" then
        FitText(d.buffName, CD.Tracker.GetEntryName(openItem), 140)
        local _, long, color = BuffWords(openItem)
        d.buffStatus:SetText(long)
        d.buffStatus:SetTextColor(unpack(color))
    end
    -- Animation and stack settings follow their check marks on the row.
    local bounceOn, stacksOn = openItem.bounce and true or false, openItem.showStacks and true or false
    for _, b in ipairs(d.bounceStyle.buttons) do b:SetEnabled(bounceOn) end
    d.bounceWhen:SetEnabled(bounceOn)
    for _, l in ipairs({ d.bounceLabel, d.whenLabel }) do l:SetAlpha(bounceOn and 1 or UI.DISABLED_ALPHA) end
    -- Stack and time text settings follow Stacks and Time on the row.
    for which, on in pairs({ stackText = stacksOn, timeText = openItem.showDuration and true or false }) do
        local t = d[which]
        t.size:SetEnabled(on)
        t.swatch:SetEnabled(on)
        t.swatch:SetAlpha(on and 1 or UI.DISABLED_ALPHA)
        t.swatch:Refresh()
        t.corner:SetEnabled(on)
        t.outline:SetEnabled(on)
        for _, l in ipairs(t.labels) do l:SetAlpha(on and 1 or UI.DISABLED_ALPHA) end
    end
    Tab:UpdateEntryPreview()
end

-- Redraws the Tracked Abilities body.
function Tab:RefreshAbilities()
    if not w.abilityRows then return end
    local ids = CD.Tracker.GetBarIds()
    EnsureSharedBar()
    local bar = AbilityBar()
    local items = bar and bar.config.items or {}
    if state.drawer and not items[state.drawer] then state.drawer = nil end

    w.abilityBar:Refresh()
    w.abilityBar:SetEnabled(#ids > 0)
    for _, b in ipairs(w.addButtons) do b:SetEnabled(bar ~= nil and #items < CD.Tracker.MAX_ITEMS) end
    for _, h in ipairs(w.abilityHeads) do h:SetShown(#items > 0) end

    local y = -2
    for i, row in ipairs(w.abilityRows) do
        local item = items[i]
        if item then
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", w.abilityChild, "TOPLEFT", 10, y)
            local open = state.drawer == i
            UI.Flat(row, open and UI.SELECTED_BG or UI.ROW_BG, open and UI.SELECTED_BORDER or UI.ROW_BORDER)
            SetRowIcon(row, item)
            FitText(row.name, CD.Tracker.GetEntryName(item), 180)
            local detail, color, note = EntryDetail(item)
            row.sub:SetTextColor(unpack(color or UI.MUTED))
            FitText(row.sub, detail, 184)
            row.note:SetText(note or "")
            row.note:SetShown(note ~= nil)
            row:SetHeight(ABILITY_ROW_H + (note and ROW_NOTE_H or 0))
            row.trigger:Refresh()
            UI.Refresh(row.checks)
            row.glowColor:Refresh()
            row.edit:SetText(open and "Close" or "Edit...")
            row.edit:SetSelected(open)
            row.up:SetEnabled(i > 1)
            row.down:SetEnabled(i < #items)
            row:Show()
            y = y - ABILITY_ROW_STEP - (note and ROW_NOTE_H or 0)
            if open then
                w.drawer:ClearAllPoints()
                w.drawer:SetPoint("TOPLEFT", w.abilityChild, "TOPLEFT", 10, y + 2)
                y = y - DRAWER_H - 2
            end
        else
            row:Hide()
        end
    end

    local d = w.drawer
    local openItem = items[state.drawer or 0]
    d:SetShown(openItem ~= nil)
    if openItem then RefreshDrawer(d, openItem) end

    w.abilityEmpty:ClearAllPoints()
    if #ids == 0 then
        w.abilityEmpty:SetText("No tracker bars yet. Make one on the Tracker Bars tab, then add icons here.")
    elseif #items == 0 then
        w.abilityEmpty:SetText("Nothing on this bar yet. Use the + buttons above to add a spell, a buff, an item or a trinket.")
    end
    w.abilityEmpty:SetShown(#items == 0)
    if #items == 0 then
        w.abilityEmpty:SetPoint("TOPLEFT", w.abilityChild, "TOPLEFT", 14, -8)
        y = -30
    end
    w.abilityFooter:ClearAllPoints()
    w.abilityFooter:SetPoint("TOPLEFT", w.abilityChild, "TOPLEFT", 14, y - 6)
    w.abilityFooter:SetShown(#items > 0)
    w.abilityChild:SetHeight(-y + 30)
    w.abilityScrollBar:Update()
end

--------------------------------------------------------------------------
-- Buff Bars
-- A look for the game's own Cooldown Manager buff bars (CD.BuffBars).
-- The settings sit in a draft, written to the look a moment after each
-- change (WriteBBLive); Undo changes returns to the look as it was when
-- the tab was shown.
--------------------------------------------------------------------------

-- They follow the order every tool uses; Basics also lists this spec's
-- buffs.
local BB_PAGES = { "Basics", "Size & Position", "Colors", "Icon & Ring", "Text & Spark", "Frame & Fill", "Visibility" }
local BB_PARTS = {
    { value = "FRAME", text = "Frame" },
    { value = "FILL", text = "Fill texture" },
    { value = "BG", text = "Background" },
}
local bbDraft = {}
Tab.bbDraft = bbDraft

-- Copies the saved look into the draft.
local function LoadBBDraft()
    for k in pairs(bbDraft) do bbDraft[k] = nil end
    for k, v in pairs(CD.BuffBars.GetConfig()) do bbDraft[k] = CD.Tracker.DeepCopy(v) end
    if w.bbFillDesigner then w.bbFillDesigner:Load() end
    if w.bbBgDesigner then w.bbBgDesigner:Load() end
end
Tab._LoadBBDraft = LoadBBDraft

-- The look as it was when the tab was shown: what Undo changes returns
-- to.
local bbSnapshot

-- Remembers the saved look for Undo changes.
function Tab.TakeBBSnapshot()
    bbSnapshot = CD.Tracker.DeepCopy(CD.BuffBars.GetConfig())
end

-- Writes the draft to the look at once when it holds a change, and takes
-- back any value the look had to hold inside its limits. Returns true
-- when something changed.
local function WriteBBLive()
    if bbDraft.growth == nil then return false end
    local saved = CD.BuffBars.GetConfig()
    local differs = false
    for k, v in pairs(bbDraft) do
        if not SameValue(v, saved[k]) then differs = true break end
    end
    if not differs then
        for k in pairs(saved) do if bbDraft[k] == nil and saved[k] ~= nil then differs = true break end end
    end
    if not differs then return false end
    local cfg = {}
    for k, v in pairs(bbDraft) do cfg[k] = CD.Tracker.DeepCopy(v) end
    CD.BuffBars.SetConfig(cfg)
    saved = CD.BuffBars.GetConfig()
    for k, v in pairs(saved) do
        if not SameValue(bbDraft[k], v) then bbDraft[k] = CD.Tracker.DeepCopy(v) end
    end
    for k in pairs(bbDraft) do if saved[k] == nil then bbDraft[k] = nil end end
    return true
end
Tab._WriteBBLive = WriteBBLive

-- Undo changes: puts the look back as it was when the tab was shown.
local function UndoBBChanges()
    if not bbSnapshot then return end
    CD.BuffBars.SetConfig(CD.Tracker.DeepCopy(bbSnapshot))
    LoadBBDraft()
    Tab:RefreshBuffBars()
end
Tab._UndoBBChanges = UndoBBChanges

-- Saves the draft and draws it on the game's bars.
local function ApplyBBDraft()
    local cfg = {}
    for k, v in pairs(bbDraft) do cfg[k] = CD.Tracker.DeepCopy(v) end
    CD.BuffBars.SetConfig(cfg)
    LoadBBDraft()
    Tab:RefreshBuffBars()
end
Tab._ApplyBBDraft = ApplyBBDraft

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

-- What each place in the game's Cooldown Manager means for a buff bar.
local BB_PLACES = {
    BAR = { text = "On your Tracked Bars: gets this appearance.", color = { 0.45, 0.95, 0.55 } },
    ICON = { text = "Shown as an icon (Tracked Buffs). Move it to Tracked Bars to get a bar.", color = { 1, 0.82, 0.25 } },
    NONE = { text = "Not tracked. Add it to Tracked Bars in the game's Cooldown Settings first.", color = { 1, 0.4, 0.4 } },
}
local BB_LIST_ROWS = 12

-- Builds the buff list on the Basics page, from y down: what the bars
-- need, and every buff of this spec's Cooldown Manager with where the
-- game shows it.
local function BuildBBBuffs(pg, controls, y0)
    local dy = (y0 or -46) + 46
    UI.At(UI.Text(pg, "What the bars need", "GameFontNormal"), pg, 14, -46 + dy)
    UI.At(UI.Text(pg, "This appearance goes on the game's own buff bars, so a buff gets a bar only once it is on Tracked Bars in the game's Cooldown Settings (Buffs tab). The game's Cooldown Manager has to be on, and the Tracked Bars not set to Hidden in Edit Mode: the game stops updating hidden bars. Spells on your tracker bars need none of this, and neither do the buffs the game never hides.", nil, UI.LABEL, RIGHT_W - 28), pg, 14, -66 + dy)
    UI.At(UI.Text(pg, "This spec's buffs", "GameFontNormal"), pg, 14, -150 + dy)
    w.bbRows = {}
    for i = 1, BB_LIST_ROWS do
        local y = -172 - (i - 1) * 22 + dy
        local icon = pg:CreateTexture(nil, "ARTWORK")
        icon:SetSize(18, 18)
        icon:SetPoint("TOPLEFT", pg, "TOPLEFT", 14, y)
        local name = UI.At(UI.Text(pg, "", nil, nil, 150), pg, 38, y - 2)
        local place = UI.At(UI.Text(pg, "", nil, nil, RIGHT_W - 220), pg, 194, y - 2)
        w.bbRows[i] = { icon = icon, name = name, place = place }
    end
    w.bbListNote = UI.At(UI.Text(pg, "", nil, UI.MUTED, RIGHT_W - 28), pg, 14, -172 - BB_LIST_ROWS * 22 - 4 + dy)
end

-- Builds the Basics page: on or off, and where the fill starts.
local function BuildBBBasics(pg, controls)
    local on = UI.At(BBCheck(pg, "Use this appearance on the game's buff bars", "enabled"), pg, 14, -46)
    UI.Tooltip(on, "Buff bars", "Draws NyxStudio's appearance over every bar of the game's Tracked Bars. Untick it to see the game's own bars again.")
    local growth = UI.Segment(pg, {
        { value = "FORWARD", text = "From the left" },
        { value = "REVERSE", text = "From the right" },
        { value = "CENTER", text = "From the middle" },
    }, function() return bbDraft.growth end, function(v) bbDraft.growth = v; Tab:RefreshBuffBars() end, 120)
    UI.Row(pg, -80, "Fill starts", growth, 14, LABEL_W)
    UI.Tooltip(growth, "Fill starts", "Where each bar's fill starts. From the middle fills out toward both ends. Vertical bars (Size & Position) fill from the bottom, the top or the middle.")
    local tips = UI.Segment(pg, TOOLTIP_CHOICES, function() return bbDraft.tooltips or "OUT_OF_COMBAT" end,
        function(v) bbDraft.tooltips = v; Tab:RefreshBuffBars() end, 116)
    UI.Row(pg, -106, "Tooltips", tips, 14, LABEL_W)
    UI.Tooltip(tips, "Tooltips", "Mouse over a bar to see the buff's tooltip: never, only out of combat, or always. Clicks still go through the bars to what is behind them.")
    UI.At(UI.Text(pg, "The bars' place comes from the game's Edit Mode (move them there); Size & Position can line them up your own way from that place. The name, time and stack count are copied from the game's bar, so they keep working in combat.", nil, UI.MUTED, RIGHT_W - 28), pg, 14, -140)
    for _, c in ipairs({ on, growth, tips }) do table.insert(controls, c) end
    w.bbEnabled, w.bbGrowth = on, growth
    BuildBBBuffs(pg, controls, -196)
end

-- Builds the Text & Spark page: the shared Text & Spark panel.
local function BuildBBText(pg, controls)
    w.bbTextPanel = AV.BuildTextSpark(pg, 14, -46, {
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
                UI.Tooltip(st.nameAlign, "Name position", "Where the name sits across a horizontal bar: left, centered, or right (up to the time). On vertical bars the name is always in the middle.")
            end,
        },
        defaults = { spark = true, sparkSize = "NORMAL" },
        sparkSizes = { { value = "NORMAL", text = "Normal" }, { value = "THICK", text = "Thick" } },
        notes = { spark = "The spark rides the moving edge of each bar's fill, across the bar on horizontal and vertical bars." },
    })
    UI.Tooltip(w.bbTextPanel.sparkSize, "Spark size", "Normal is the cast bar's spark; Thick is twice as thick.")
    table.insert(controls, w.bbTextPanel)
end

-- Builds the Size & Position page: the game's arrangement or NyxStudio's own
-- (stack direction, a diagonal shift, size and spacing), and lying or
-- upright bars.
local function BuildBBLayout(pg, controls)
    local arrange = UI.Segment(pg, {
        { value = "GAME", text = "Where the game puts them" },
        { value = "CUSTOM", text = "Lined up by NyxStudio" },
    }, function() return CD.BuffBars.IsCustom(bbDraft) and "CUSTOM" or "GAME" end, function(v)
        bbDraft.arrange = v
        if v == "GAME" then bbDraft.orientation = "HORIZONTAL" end
        Tab:RefreshBuffBars()
    end, 180)
    UI.Row(pg, -46, "Arrange", arrange, 14, LABEL_W)
    UI.Tooltip(arrange, "Arrange", "Where the game puts them: each bar stays where the game's Edit Mode lays it out. Lined up by NyxStudio: the bars start at the game's buff bar spot (move it in Edit Mode) and are lined up with the settings below.")
    local shape = UI.Segment(pg, {
        { value = "HORIZONTAL", text = "Horizontal" },
        { value = "VERTICAL", text = "Vertical" },
    }, function() return bbDraft.orientation end, function(v)
        bbDraft.orientation = v
        if v == "VERTICAL" then
            bbDraft.arrange = "CUSTOM"
            if bbDraft.stack ~= "RIGHT" and bbDraft.stack ~= "LEFT" then bbDraft.stack = "RIGHT" end
        elseif bbDraft.stack ~= "DOWN" and bbDraft.stack ~= "UP" then
            bbDraft.stack = "DOWN"
        end
        Tab:RefreshBuffBars()
    end, 100)
    w.bbShapeLabel = UI.Row(pg, -76, "Orientation", shape, 14, LABEL_W)
    UI.Tooltip(shape, "Orientation", "Horizontal bars fill sideways, with the icon on the left. Vertical bars stand up and fill up or down, with the time at the top and the name on its side, reading bottom to top, in the middle of the bar.")
    local stackLying = UI.Segment(pg, {
        { value = "DOWN", text = "Downward" },
        { value = "UP", text = "Upward" },
    }, function() return bbDraft.stack end, function(v) bbDraft.stack = v; Tab:RefreshBuffBars() end, 100)
    w.bbStackLabel = UI.Row(pg, -106, "Grow direction", stackLying, 14, LABEL_W)
    UI.Tooltip(stackLying, "Grow direction", "Which way each next bar goes from the one before.")
    local stackUpright = UI.Segment(pg, {
        { value = "RIGHT", text = "To the right" },
        { value = "LEFT", text = "To the left" },
    }, function() return bbDraft.stack end, function(v) bbDraft.stack = v; Tab:RefreshBuffBars() end, 100)
    stackUpright:SetPoint("TOPLEFT", stackLying, "TOPLEFT", 0, 0)
    local function Px(v) return string.format("%d px", math.floor(v + 0.5)) end
    local length = UI.Slider(pg, 200, CD.BuffBars.LENGTH_MIN, CD.BuffBars.LENGTH_MAX, 1,
        function() return bbDraft.barLength or 200 end, function(v) bbDraft.barLength = v; Tab:RefreshBuffBars() end, Px)
    w.bbLengthLabel = UI.Row(pg, -136, "Bar length", length, 14, LABEL_W)
    local thick = UI.Slider(pg, 200, CD.BuffBars.THICK_MIN, CD.BuffBars.THICK_MAX, 1,
        function() return bbDraft.barThickness or 22 end, function(v) bbDraft.barThickness = v; Tab:RefreshBuffBars() end, Px)
    w.bbThickLabel = UI.Row(pg, -164, "Bar thickness", thick, 14, LABEL_W)
    local spacing = UI.Slider(pg, 200, CD.BuffBars.SPACING_MIN, CD.BuffBars.SPACING_MAX, 1,
        function() return bbDraft.spacing or 4 end, function(v) bbDraft.spacing = v; Tab:RefreshBuffBars() end, Px)
    w.bbSpacingLabel = UI.Row(pg, -192, "Space between", spacing, 14, LABEL_W)
    local shift = UI.Slider(pg, 200, -CD.BuffBars.SHIFT_MAX, CD.BuffBars.SHIFT_MAX, 1,
        function() return bbDraft.shift or 0 end, function(v) bbDraft.shift = v; Tab:RefreshBuffBars() end, Px)
    w.bbShiftLabel = UI.Row(pg, -220, "Diagonal shift", shift, 14, LABEL_W)
    UI.Tooltip(shift, "Diagonal shift", "How far each bar moves sideways from the one before it, so the bars step down (or along) in a diagonal. 0 keeps them in a straight line; below 0 steps the other way.")
    w.bbLayoutNote = UI.At(UI.Text(pg, "", nil, UI.MUTED, RIGHT_W - 28), pg, 14, -254)
    w.bbArrange, w.bbShape, w.bbStackLying, w.bbStackUpright = arrange, shape, stackLying, stackUpright
    w.bbLength, w.bbThick, w.bbSpacing, w.bbShift = length, thick, spacing, shift
    -- Wider value boxes, so "600 px" shows whole.
    for _, s in ipairs({ length, thick, spacing, shift }) do s.box:SetWidth(62) end
    for _, c in ipairs({ arrange, shape, stackLying, stackUpright, length, thick, spacing, shift }) do table.insert(controls, c) end
end

-- Builds the Colors page: fill, blend, opacity and background.
local function BuildBBColors(pg, controls)
    local _, fillSet = BBColor("fillColor")
    local fill = UI.Swatch(pg, function()
        local c = CD.BuffBars.FillColor(bbDraft)
        return c[1] or 1, c[2] or 1, c[3] or 1, c[4] or 1
    end, function(r, g, b, a)
        bbDraft.classColor = false
        fillSet(r, g, b, a)
    end, nil, { noClass = true })
    UI.Row(pg, -46, "Fill color", fill, 14, LABEL_W)
    local classColor = BBCheck(pg, "Class color", "classColor")
    classColor:SetPoint("LEFT", fill, "RIGHT", 12, 0)
    UI.Tooltip(classColor, "Class color", "The fill takes each character's class color. Pick a fill color or a color scheme to use your own color instead.")
    local blend = UI.At(BBCheck(pg, "Blend into a second color", "blend"), pg, 14, -76)
    local fillTo = UI.Swatch(pg, BBColor("fillTo"))
    w.bbFillToLabel = UI.Row(pg, -102, "Blend into", fillTo, 14, LABEL_W)
    local dir = UI.Segment(pg, {
        { value = "HORIZONTAL", text = "Horizontal" },
        { value = "VERTICAL", text = "Vertical" },
    }, function() return bbDraft.gradientDir end, function(v) bbDraft.gradientDir = v; Tab:RefreshBuffBars() end, 100)
    w.bbDirLabel = UI.Row(pg, -128, "Direction", dir, 14, LABEL_W)
    local opacity = UI.Slider(pg, 200, 10, 100, 5,
        function() return math.floor((bbDraft.fillOpacity or 1) * 100 + 0.5) end,
        function(v) bbDraft.fillOpacity = v / 100 end)
    UI.Row(pg, -158, "Fill opacity", opacity, 14, LABEL_W)
    -- The background color is on Frame & Fill, Background (one place).
    UI.At(UI.Text(pg, "The game's own bars are hidden under this appearance.", nil, UI.MUTED, RIGHT_W - 28), pg, 14, -218)
    UI.Section(pg, "Color schemes", 14, -246, RIGHT_W - 28)
    w.bbSchemeState = UI.Text(pg, "", nil, UI.MUTED)
    w.bbSchemeState:SetPoint("TOPRIGHT", pg, "TOPRIGHT", -14, -246)
    UI.At(UI.Text(pg, "The same color schemes as the cast bar and resource bars. Sets the fill and fill to colors.", nil, UI.MUTED, RIGHT_W - 28), pg, 14, -268)
    w.bbChips = UI.PresetGrid(pg, 14, -290, 4, function(preset)
        bbDraft.classColor = false
        bbDraft.fillColor = { preset.fill.r, preset.fill.g, preset.fill.b, (bbDraft.fillColor and bbDraft.fillColor[4]) or 1 }
        bbDraft.fillTo = { preset.fillTo.r, preset.fillTo.g, preset.fillTo.b, (bbDraft.fillTo and bbDraft.fillTo[4]) or 1 }
        bbDraft.blend = true
        Tab:RefreshBuffBars()
    end)
    w.bbFillTo, w.bbDir = fillTo, dir
    for _, c in ipairs({ fill, classColor, blend, fillTo, dir, opacity }) do table.insert(controls, c) end
end

-- Builds the Frame & Fill page: the frame, the fill texture (Reveal or
-- Static) and the background picture.
local function BuildBBFrame(pg, controls)
    state.bbPart = state.bbPart or "FRAME"
    local part = UI.Segment(pg, BB_PARTS, function() return state.bbPart end,
        function(v) state.bbPart = v; Tab:RefreshBuffBars() end, 100)
    UI.Row(pg, -46, "Editing", part, 14, LABEL_W)
    local inner = RIGHT_W - 28

    local frameView = CreateFrame("Frame", nil, pg)
    frameView:SetAllPoints()
    local cols = math.max(1, math.floor((inner + 6) / (AV.BORDER_PICK_CELL_W + 6)))
    local rows = math.ceil((#AV.BORDER_STYLES + 1) / cols)
    w.bbPicker = AV.UI.BorderPicker(frameView, {
        x = 14, y = -76, w = inner, h = 76 + rows * (AV.BORDER_PICK_CELL_H + 6),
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
        matchColor = function()
            local c = CD.BuffBars.FillColor(bbDraft)
            return c[1] or 1, c[2] or 1, c[3] or 1
        end,
        matchLabel = "Match the fill color", matchWhat = "the fill color (on Colors)",
        noneNote = "No border round the bars.",
        -- Redraws the tab, the preview included; the live bars follow the
        -- draft on their own.
        changed = function() Tab:RefreshBuffBars() end,
    })

    -- Builds one art designer view (the fill texture or the background).
    local function ArtView(field, note, withMode, withColor)
        local view = CreateFrame("Frame", nil, pg)
        view:SetAllPoints()
        local top = -76
        if withColor then
            -- The background color (the same setting as on Colors), above
            -- the picture, so the plain color can be set here too.
            local sw = UI.Swatch(view, BBColor("bgColor", true))
            UI.Row(view, top, "Background color", sw, 14, 130)
            UI.Tooltip(sw.swatch, "Background color", "The plain color behind each bar, with its opacity. A picture chosen below is drawn over it.")
            table.insert(controls, sw)
            view.bgSwatch = sw
            top = top - 30
        end
        if withMode then
            local mode = UI.Segment(view, {
                { value = "REVEAL", text = "Reveal" },
                { value = "STATIC", text = "Static" },
            }, function() return bbDraft.fillArtMode end, function(v) bbDraft.fillArtMode = v; Tab:RefreshBuffBars() end, 90)
            UI.Row(view, top, "Fill", mode, 14, LABEL_W)
            UI.Tooltip(mode, "Fill", "Reveal: the picture stays put and is uncovered as the bar fills. Static: the whole picture squeezes into the filled part.")
            table.insert(controls, mode)
            top = top - 30
        end
        local designer
        designer = AV.UI.ArtDesigner(view, {
            get = function() return bbDraft[field] end,
            set = function(a) bbDraft[field] = a end,
            changed = function() if designer then designer:Sync() end end,
            defaults = function() return AV.CreateDefaultArtLayerConfig() end,
            -- The bar as a picture for it is made: lying down (a vertical
            -- bar's picture is turned to run along it when drawn).
            target = function() return { name = "Buff bar", width = bbDraft.barLength or 200, height = bbDraft.barThickness or 20, bar = true } end,
            x = 14, y = top, w = inner, h = BODY_H - 32 - (-top) - 10,
            columns = 5, rows = 2,
            look = true, defaultBlend = "BLEND",
            forgetOnRemove = true,
            note = note,
        })
        return view, designer
    end
    w.bbFillView, w.bbFillDesigner = ArtView("fillArt", "Drawn in the filled part of each bar, over the fill color." .. (AV.HasNyxFills() and " The Nyx Fills category has fills painted for bars." or ""), true)
    w.bbBgView, w.bbBgDesigner = ArtView("bgArt", "Drawn behind the fill, over the background color. No picture: the background color alone.", false, true)
    w.bbFrameView, w.bbPart = frameView, part
    table.insert(controls, part)
end

-- Builds the Icon & Ring page: the shared Icon & Ring panels, the same as
-- the tracker bars' icons, with Hide the icon.
local function BuildBBIcons(pg, controls)
    local function getCfg() return bbDraft end
    local function changed() Tab:RefreshBuffBars() end
    local lw, rx = 340, 14 + 340 + 24
    local left = AV.BuildIconRing(pg, 14, -46, {
        getCfg = getCfg, changed = changed, width = lw, labelW = LABEL_W,
        keys = { shape = "iconShape", place = "iconPosition", ring = "showRing", ringArt = "ringArt", ringColor = "ringColor" },
        defaults = { shape = "SQUARE", place = "START", ringArt = "DEFAULT" },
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
    local right = AV.BuildIconRing(pg, rx, -46, {
        getCfg = getCfg, changed = changed, width = RIGHT_W - rx - 14, labelW = LABEL_W,
        keys = { border = "showBorder", borderSize = "borderSize", borderColor = "borderColor",
            glow = "ringGlow", glowColor = "ringGlowColor" },
        defaults = { borderSize = 2, glow = "NONE" },
        borderMax = CD.BuffBars.BORDER_MAX,
        after = {
            glow = function(st)
                st:Note("A round or hidden icon is drawn over the game's square one, on the bar's background color. Relic rings are for round icons.", { lines = 4 })
            end,
        },
    })
    w.bbIconPanel, w.bbGlowPanel = left, right
    w.bbIconShape, w.bbShowBorder, w.bbShowRing, w.bbGlow = left.shape, right.border, left.ring, right.glow
    w.bbIconPlace = left.place
    UI.Tooltip(left.place, "Place", "Where the icon sits: at the bar's start, at its end, or over its middle. With the game's arrangement the bar takes the room the icon leaves.")
    table.insert(controls, left)
    table.insert(controls, right)
end

-- Builds the Visibility page: the shared Visibility panel. The look is
-- kept for the whole account, so it has no spec rows.
local function BuildBBShow(pg, controls)
    w.bbShowWhen = AV.BuildShowWhen(pg, 14, -46, { getCfg = function() return bbDraft end,
        changed = function() Tab:RefreshBuffBars() end, width = RIGHT_W - 28, specs = false, noun = "buff bars", plural = true,
        combatNote = "Use Edit Mode to adjust this (the game's Tracked Bars: Visibility)." })
    UI.At(UI.Text(pg, "These are the game's bars: whether they show at all, and in or out of combat, is set in Edit Mode. The rules here only hide them more (mounted, or outside a group, instance or player housing), and never change Edit Mode's settings. Move mode and test values do not change this.", nil, UI.MUTED, RIGHT_W - 28), pg, 14, -204)
    table.insert(controls, w.bbShowWhen)
end

-- Fills the buff list on the Basics page.
local function RefreshBBList()
    if not w.bbRows then return end
    local list = CD.BuffBars.GetBuffStatus()
    for i, row in ipairs(w.bbRows) do
        local b = list[i]
        row.icon:SetShown(b ~= nil)
        if b then
            local p = BB_PLACES[b.place]
            row.icon:SetTexture(b.icon)
            row.name:SetText(b.name)
            row.place:SetText(p.text)
            row.place:SetTextColor(p.color[1], p.color[2], p.color[3], 1)
        else
            row.name:SetText("")
            row.place:SetText("")
        end
    end
    if #list == 0 then
        w.bbListNote:SetText("No Cooldown Manager buffs found for this spec. Is the game's Cooldown Manager on (Esc > Options > Gameplay Enhancements)?")
    elseif #list > BB_LIST_ROWS then
        w.bbListNote:SetText(("And %d more."):format(#list - BB_LIST_ROWS))
    else
        w.bbListNote:SetText("")
    end
    return list
end

-- Shows one page of the buff bar settings.
local function ShowBBPage(i)
    state.bbPage = i
    Tab:RefreshBuffBars()
end
Tab.ShowBBPage = ShowBBPage

-- Builds the Buff Bars body.
-- The setup menu's choices: every setup by name.
local function SetupChoices()
    local out = {}
    for _, st in ipairs(CD.BuffBars.ListSetups()) do out[#out + 1] = { value = st.id, text = st.name } end
    return out
end

-- Switches this character to another setup and shows it in the editor.
local function UseSetup(id)
    if CD.BuffBars.UseSetup(id) then
        LoadBBDraft()
        Tab.TakeBBSnapshot()
        Tab:RefreshBuffBars()
    end
end
Tab._UseSetup = UseSetup

-- Makes a new setup (a copy of fromId, or the defaults) under a name
-- asked for, and switches this character to it.
local function NewSetup(fromId)
    local from = fromId and CD.BuffBars.FindSetup(fromId)
    AV.UI.NamePrompt:Open({
        title = from and "Copy a setup" or "New setup",
        text = from and (from.name .. " copy") or "",
        note = from and ("A new setup with everything from \"" .. from.name .. "\". This character switches to it.")
            or "A new setup with the default settings. This character switches to it.",
        onSave = function(name)
            local st = CD.BuffBars.NewSetup(name, fromId)
            if st then UseSetup(st.id) end
        end,
    })
end
Tab._NewSetup = NewSetup

-- Builds the Setup rows at the top of the Buff Bars body's left panel:
-- the menu (which setup this character uses), New, Copy from...,
-- Rename and Delete, and who uses it.
local function BuildSetupRows(left)
    local lbl = UI.At(UI.Text(left, "Setup", nil, UI.LABEL), left, 12, -38)
    w.bbSetup = UI.Dropdown(left, 156, SetupChoices, function() local st = CD.BuffBars.CurrentSetup(); return st and st.id end,
        function(id) UseSetup(id) end)
    w.bbSetup:SetPoint("TOPLEFT", left, "TOPLEFT", 68, -34)
    UI.Tooltip(w.bbSetup, "Setup", "Which buff bar setup this character uses. Setups are kept for your whole account; several characters can use the same one, and a change to it shows on all of them.")
    w.bbSetupNew = Btn(left, 50, 20, "New", function() NewSetup(nil) end)
    w.bbSetupNew:SetPoint("TOPLEFT", left, "TOPLEFT", 12, -62)
    UI.Tooltip(w.bbSetupNew, "New setup", "Makes a setup with the default settings and switches this character to it.")
    w.bbSetupCopy = UI.Dropdown(left, 118, SetupChoices, function() return nil end, function(id) NewSetup(id) end, { menuWidth = 180 })
    w.bbSetupCopy:SetPoint("LEFT", w.bbSetupNew, "RIGHT", 4, 0)
    function w.bbSetupCopy:Refresh() self.text:SetText("Copy from...") end
    w.bbSetupCopy:Refresh()
    UI.Tooltip(w.bbSetupCopy, "Copy from", "Makes a new setup with everything from the one you pick, and switches this character to it.")
    w.bbSetupRename = Btn(left, 60, 20, "Rename", function()
        local st = CD.BuffBars.CurrentSetup()
        if not st then return end
        AV.UI.NamePrompt:Open({
            title = "Rename setup", text = st.name, note = "The new name shows for every character using this setup.",
            onSave = function(name) CD.BuffBars.RenameSetup(st.id, name); Tab:RefreshBuffBars() end,
        })
    end)
    w.bbSetupRename:SetPoint("LEFT", w.bbSetupCopy, "RIGHT", 4, 0)
    UI.Tooltip(w.bbSetupRename, "Rename", "Gives this setup a new name.")
    w.bbSetupDelete = Btn(left, 20, 20, "X", function()
        local st = CD.BuffBars.CurrentSetup()
        local list = CD.BuffBars.ListSetups()
        if not st or #list <= 1 then return end
        local fallback = (list[1].id == st.id) and list[2] or list[1]
        AV.UI.Confirm("NYXSTUDIO_DELETE_BB_SETUP", "Delete the buff bar setup \"" .. st.name .. "\"? Characters using it go back to \""
            .. fallback.name .. "\".", "Delete", function()
            CD.BuffBars.DeleteSetup(st.id)
            LoadBBDraft()
            Tab.TakeBBSnapshot()
            Tab:RefreshBuffBars()
        end)
    end)
    w.bbSetupDelete:SetPoint("LEFT", w.bbSetup, "RIGHT", 4, 0)
    UI.Tooltip(w.bbSetupDelete, "Delete setup", "Deletes this setup, after asking. Characters using it go back to the first setup. The last setup can't be deleted.")
    w.bbSetupUsers = UI.At(UI.Text(left, "", nil, UI.MUTED, LEFT_W - 24), left, 12, -88)
    w.bbSetupUsers:SetWordWrap(false)
end

-- Shows who uses the open setup, and dims Delete on the last one.
local function RefreshSetupRows()
    if not w.bbSetup then return end
    w.bbSetup:Refresh()
    w.bbSetupCopy:Refresh()
    local st = CD.BuffBars.CurrentSetup()
    w.bbSetupDelete:SetEnabled(#CD.BuffBars.ListSetups() > 1)
    if not st then w.bbSetupUsers:SetText("") return end
    local users, first = CD.BuffBars.SetupUsers(st.id)
    local names = {}
    for _, key in ipairs(users) do names[#names + 1] = (key:match("^([^%-]+)") or key) end
    local text
    if first then text = #names > 0 and ("Used by: " .. table.concat(names, ", ") .. " + everyone else") or "Used by: everyone else"
    else text = #names > 0 and ("Used by: " .. table.concat(names, ", ")) or "Used by no character yet" end
    w.bbSetupUsers:SetText(text)
end
Tab._RefreshSetupRows = RefreshSetupRows

local function BuildBuffBars(body)
    local left = UI.At(UI.Panel(body, LEFT_W, BODY_H), body, 0, 0)
    UI.At(UI.Text(left, "The game's buff bars", "GameFontNormal", nil, LEFT_W - 20), left, 10, -10)
    BuildSetupRows(left)
    UI.At(UI.Text(left, "Drawn over the game's Tracked Bars. Which buffs get a bar is set in the game's Cooldown Settings (Buffs tab).", nil, UI.LABEL, LEFT_W - 24), left, 12, -112)
    w.bbOpen = Btn(left, LEFT_W - 24, 22, "Open the game's Cooldown Settings", function()
        if not CD.BuffBars.OpenGameSettings() then
            NS.Print("Open it from Esc > Options > Gameplay Enhancements > Advanced Cooldown Settings (not in combat).")
        end
    end)
    w.bbOpen:SetPoint("TOPLEFT", left, "TOPLEFT", 12, -164)
    w.bbStatus = UI.At(UI.Text(left, "", nil, UI.MUTED, LEFT_W - 24), left, 12, -192)

    -- The preview: three sample bars in the draft's look, counting down.
    UI.Section(left, "Preview", 12, -236, LEFT_W - 24)
    w.bbPreview = {}
    for i = 1, 3 do
        local item = CD.BuffBars.NewPreviewBar(left, LEFT_W - 40, 22)
        item:SetPoint("TOPLEFT", left, "TOPLEFT", 20, -262 - (i - 1) * 34)
        item.previewIndex = i
        w.bbPreview[i] = item
    end
    w.bbPreviewNote = UI.At(UI.Text(left, "", nil, UI.MUTED, LEFT_W - 24), left, 12, -262 - CD.BuffBars.PREVIEW_H - 8)
    -- Import... and Export... (Shared/ImportExport.lua): the buff bars'
    -- look as a text string.
    -- Only while Shared/ImportExport.lua is loaded.
    if AV.UI.ImportExportButtons then
        w.bbIO = AV.UI.ImportExportButtons(left, {
            tool = "buffbars", what = "buff bar look",
            export = function() return CD.Tracker.DeepCopy(bbDraft) end,
            import = function(data)
                if type(data) ~= "table" or data.fillColor == nil then return false, "it holds no buff bar look." end
                local look = AV.MatchKindsDeep(CD.Tracker.DeepCopy(data), CD.BuffBars.CreateDefaultConfig())
                -- The fill and background pictures have no default to
                -- compare with; each is held to an art layer's settings.
                for _, k in ipairs(CD.BuffBars.ART_FIELDS) do
                    if type(look[k]) == "table" then AV.MatchKindsDeep(look[k], AV.CreateDefaultArtLayerConfig()) else look[k] = nil end
                end
                look.enabled = bbDraft.enabled
                for k in pairs(bbDraft) do bbDraft[k] = nil end
                for k, v in pairs(CD.BuffBars.NormalizeConfig(look)) do bbDraft[k] = v end
                if w.bbFillDesigner then w.bbFillDesigner:Load() end
                if w.bbBgDesigner then w.bbBgDesigner:Load() end
                Tab:RefreshBuffBars()
                return true
            end,
            exportNote = "The string holds the buff bars' look: colors, size, frame and fill, icons, text and Visibility.",
            importNote = "Paste a NyxStudio buff bar string, then click Import. It shows on the bars at once; Undo changes takes it back off.",
            importTip = "Paste a buff bar string someone shared. It shows at once; Undo changes takes it back off.",
        })
        w.bbIO.import:SetWidth(116); w.bbIO.export:SetWidth(116)
        w.bbIO.import:SetPoint("BOTTOMLEFT", left, "BOTTOMLEFT", 12, 10)
        w.bbIO.export:SetPoint("BOTTOMRIGHT", left, "BOTTOMRIGHT", -12, 10)
    end
    left:SetScript("OnUpdate", function()
        local now = GetTime()
        for _, item in ipairs(w.bbPreview) do CD.BuffBars.TickPreview(item, now) end
    end)

    local p = UI.At(UI.Panel(body, RIGHT_W, BODY_H - 32), body, RIGHT_X, 0)
    local controls = {}
    w.bbControls = controls
    local choices = {}
    for i, label in ipairs(BB_PAGES) do choices[i] = { value = i, text = label } end
    w.bbPageTabs = UI.At(UI.Segment(p, choices, function() return state.bbPage or 1 end, ShowBBPage, 104), p, 14, -12)
    w.bbPages = {}
    for i, build in ipairs({ BuildBBBasics, BuildBBLayout, BuildBBColors, BuildBBIcons, BuildBBText, BuildBBFrame, BuildBBShow }) do
        local pg = CreateFrame("Frame", nil, p)
        pg:SetAllPoints()
        build(pg, controls)
        w.bbPages[i] = pg
    end
    w.bbApplyBar = UI.ApplyBar(body, RIGHT_W, "Changes show on the bars at once.", ApplyBBDraft, UndoBBChanges)
    w.bbApplyBar:SetInstant()
    UI.Tooltip(w.bbApplyBar.revert, "Undo changes", "Puts the buff bars' look back as it was when you opened this tab.")
    w.bbApplyBar:SetPoint("BOTTOMLEFT", body, "BOTTOMLEFT", RIGHT_X, 0)
    LoadBBDraft()
    Tab.TakeBBSnapshot()
    -- Changes show at once: a draft change reaches the bars within a moment.
    local wait = 0
    p:SetScript("OnUpdate", function(_, elapsed)
        wait = wait + (elapsed or 0)
        if wait < 0.15 then return end
        wait = 0
        if WriteBBLive() then Tab:RefreshBuffBars() end
    end)
end

-- Redraws the Buff Bars body.
function Tab:RefreshBuffBars()
    if not w.bbPages then return end
    if bbDraft.growth == nil then LoadBBDraft() end
    local page = state.bbPage or 1
    for i, pg in ipairs(w.bbPages) do pg:SetShown(i == page) end
    w.bbPageTabs:Refresh()
    RefreshSetupRows()
    UI.Refresh(w.bbControls)
    -- Rows that need their switch dim without it.
    local dim = UI.DISABLED_ALPHA
    w.bbFillTo:SetAlpha(bbDraft.blend and 1 or dim)
    w.bbFillToLabel:SetAlpha(bbDraft.blend and 1 or dim)
    w.bbDir:SetAlpha(bbDraft.blend and 1 or dim)
    w.bbDirLabel:SetAlpha(bbDraft.blend and 1 or dim)
    -- Fill direction words follow the bars' shape.
    local upright = bbDraft.orientation == "VERTICAL"
    w.bbGrowth.buttons[1]:SetText(upright and "From the bottom" or "From the left")
    w.bbGrowth.buttons[2]:SetText(upright and "From the top" or "From the right")
    -- Name position is for lying bars; upright names are always centered.
    for _, b in ipairs(w.bbTextPanel.nameAlign.buttons) do b:SetEnabled(not upright) end
    w.bbTextPanel.nameAlign:SetAlpha(upright and UI.DISABLED_ALPHA or 1)
    w.bbIconPlace.buttons[1]:SetText(upright and "Bottom end" or "Left end")
    w.bbIconPlace.buttons[2]:SetText(upright and "Top end" or "Right end")
    -- Layout: NyxStudio's own settings are dimmed while the game arranges
    -- the bars; the stack choice matches the bars' shape.
    local custom = CD.BuffBars.IsCustom(bbDraft)
    w.bbStackLying:SetShown(not upright)
    w.bbStackUpright:SetShown(upright)
    for _, x in ipairs({ w.bbShape, w.bbShapeLabel, w.bbStackLying, w.bbStackUpright, w.bbStackLabel, w.bbLength, w.bbLengthLabel,
            w.bbThick, w.bbThickLabel, w.bbSpacing, w.bbSpacingLabel, w.bbShift, w.bbShiftLabel }) do
        x:SetAlpha(custom and 1 or dim)
    end
    w.bbShape:SetAlpha(1)
    w.bbShapeLabel:SetAlpha(1)
    w.bbLayoutNote:SetText(custom
        and "The first bar sits at the game's buff bar spot (move that in Edit Mode; Move mode shows it). Bars come and go as buffs do, and the rest close up."
        or "Each bar sits where the game's Edit Mode puts it. Choose Lined up by NyxStudio (or Vertical bars) to set your own arrangement.")
    -- Color schemes: the chosen one is marked.
    local scheme = NS.MatchPreset and (bbDraft.blend and not bbDraft.classColor and NS.MatchPreset(bbDraft.fillColor, bbDraft.fillTo)) or nil
    w.bbChips:Refresh(scheme)
    w.bbSchemeState:SetText(scheme and scheme ~= "Custom" and ("Using: " .. scheme) or "Custom colors")
    -- Frame & Fill: one part at a time.
    local part = state.bbPart or "FRAME"
    w.bbFrameView:SetShown(part == "FRAME")
    w.bbFillView:SetShown(part == "FILL")
    w.bbBgView:SetShown(part == "BG")
    w.bbFillDesigner:SetShown(part == "FILL")
    w.bbBgDesigner:SetShown(part == "BG")
    w.bbPicker:Sync()
    if part == "FILL" then w.bbFillDesigner:Sync() end
    if part == "BG" then w.bbBgDesigner:Sync() end
    -- The preview: the buffs on the Tracked Bars first, then others, in
    -- the draft's look (shown even while the look is off).
    local list = RefreshBBList() or {}
    local look = setmetatable({ enabled = true }, { __index = bbDraft })
    local missing = 0
    for i, item in ipairs(w.bbPreview) do
        local b = list[i]
        if b then
            CD.BuffBars.SetPreviewBuff(item, b.name, b.icon, (i - 1) * 4)
            if b.place ~= "BAR" then missing = missing + 1 end
        else
            CD.BuffBars.SetPreviewBuff(item, "Sample buff " .. i, 134400, (i - 1) * 4)
        end
        CD.BuffBars.LayoutPreview(item, look)
    end
    if #list == 0 then
        w.bbPreviewNote:SetText("Sample bars: no Cooldown Manager buffs found for this spec.")
    elseif missing > 0 then
        w.bbPreviewNote:SetText("Buffs not on your Tracked Bars yet are previewed too; the Buffs page says what each one needs.")
    else
        w.bbPreviewNote:SetText("")
    end
    -- How many of the game's bars there are.
    local viewer = CD.BuffBars.Viewer()
    if not viewer then
        w.bbStatus:SetText("The game's buff bars aren't loaded. Turn on the Cooldown Manager in Esc > Options > Gameplay Enhancements.")
    else
        local n, shown = 0, 0
        for _, item in ipairs(CD.BuffBars.Items(viewer)) do
            if type(item) == "table" and item.GetObjectType then
                n = n + 1
                local ok, v = pcall(item.IsVisible, item)
                if ok and v == true then shown = shown + 1 end
            end
        end
        w.bbStatus:SetText(("Bars set up: %d (showing now: %d). Bars show while their buff is up, and in Edit Mode."):format(n, shown))
    end
end

--------------------------------------------------------------------------
-- Page
--------------------------------------------------------------------------

-- Shows one sub-tab body.
local function ShowSub(i)
    state.sub = i
    UI.CloseMenu()
    for j, body in ipairs(w.bodies) do body:SetShown(j == i) end
    if w.appliesTo then w.appliesTo:Refresh() end
    Tab:Refresh()
end

-- Redraws everything on the tab.
function Tab:Refresh()
    if not built then return end
    Tab:RefreshProfiles()
    Tab:RefreshBars()
    Tab:RefreshAbilities()
    Tab:RefreshBuffBars()
    if picker and picker:IsShown() then picker:Refresh() end
    if buffPicker and buffPicker:IsShown() then buffPicker:Refresh() end
    if itemPicker and itemPicker:IsShown() then RefreshItemPicker() end
end

-- Builds the page.
function Tab.Build(page)
    w.page = page
    local heading = UI.Heading(page, "Buffs & Cooldowns", "Buff bars, tracker bars and Cooldown Manager layouts.")
    -- Profiles are kept for the account; tracker bars per character; the
    -- buff bars use the setup this character picked.
    w.appliesTo = AV.UI.AppliesTo(page, heading, function()
        local i = state.sub
        if i == 2 or i == 3 then return "this character" end
        if i == 4 then return "characters using this setup" end
        return "all your characters"
    end)
    w.bodies = {}
    for i = 1, #SUB_TABS do
        local body = CreateFrame("Frame", nil, page)
        body:SetSize(PAGE_W, BODY_H)
        body:SetPoint("TOPLEFT", page, "TOPLEFT", 0, BODY_Y)
        body:Hide()
        w.bodies[i] = body
    end
    BuildProfiles(w.bodies[1])
    BuildBars(w.bodies[2])
    BuildAbilities(w.bodies[3])
    BuildBuffBars(w.bodies[4])
    w.subTabs = UI.At(UI.SubTabs(page, SUB_TABS, ShowSub, SUB_TAB_WIDTHS), page, 0, -34)
    built = true
    w.subTabs:Select(state.sub)
end

-- Closes the pop-ups and menus when the tab is left or the window closes.
function Tab.OnHide()
    UI.CloseMenu()
    if picker then picker:Hide() end
    if buffPicker then buffPicker:Hide() end
    if itemPicker then itemPicker:Hide() end
    if AV.AnchorPicker and AV.AnchorPicker.IsPicking and AV.AnchorPicker:IsPicking() then AV.AnchorPicker:Cancel() end
end

-- Redraws the tab when bars change outside it (Edit Mode, a drag, an
-- apply) or the spec changes.
function CD.OnTrackerChanged()
    if built and w.page and w.page:IsVisible() then Tab:Refresh() end
end
CD.OnSpecChanged = CD.OnTrackerChanged

NS:RegisterTab("cooldowns", {
    build = Tab.Build,
    onShow = function()
        state.assignChoice = nil
        LoadBarDraft()
        Tab.TakeBarSnapshot()
        LoadBBDraft()
        Tab.TakeBBSnapshot()
        Tab:Refresh()
    end,
    onHide = Tab.OnHide,
})
