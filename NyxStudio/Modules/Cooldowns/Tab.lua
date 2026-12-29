-- NyxStudio/Modules/Cooldowns/Tab.lua
-- Last updated: December 24, 2026 1:09am Pacific
--
-- The Cooldowns tool's tab, shown as three pages of the left menu:
-- Abilities and Buffs (the list, TabList.lua, with TabAbilities.lua or
-- TabBuffs.lua at its right, or a group's settings, Groups.lua) and Nyx
-- HUD (its guided setup, HUD.lua, and Profiles: the class's list of
-- Cooldown Manager layouts, which one this spec uses, switching on spec
-- change, and the effect packs). This file holds what they share (state,
-- helpers, the picker pop-ups, the small info icons), Profiles and the
-- page itself. Split into files and rebuilt for the UI revamp December 24,
-- 2026.

local ADDON_NAME, NS = ...
local AV = NS.AV
local UI = NS.UI
local CD = NS:Module("cooldowns")

local Tab = {}
CD.Tab = Tab

--------------------------------------------------------------------------
-- Layout
-- Sizes in pixels inside the page (NS.PAGE_WIDTH, 1038 wide).
--------------------------------------------------------------------------

local PAGE_W = NS.PAGE_WIDTH or 788
local PAGE_H = NS.PAGE_HEIGHT or 588
local BODY_Y = -64                    -- where the sub-tab bodies start
local BODY_H = PAGE_H + BODY_Y        -- 524
local LEFT_W = 260
local RIGHT_X = 272
local RIGHT_W = PAGE_W - RIGHT_X      -- 766 with the 1038 page
local ROW_W, ROW_H, ROW_STEP = 244, 26, 28
local PROFILE_ROWS_MIN, PROFILE_ROWS_MAX = 5, 9
local LABEL_W = 110
-- Abilities and Buffs start under the heading, with no row of tabs above
-- them: where they start and their height, and in them where the tabs and
-- the tabs' panel are, over the foot.
Tab.VIEW_Y, Tab.VIEW_H = -34, PAGE_H - 34
Tab.TABS_Y, Tab.PANEL_Y = -76, -104
Tab.PANEL_H = Tab.VIEW_H + Tab.PANEL_Y - 32
local INFO_GAP = 4                    -- space between a heading's text and its info icon
local TEXT_SLACK = 1.12               -- the game's fonts run about this much wider than measured

local SUB_TABS = { "Profiles", "Abilities", "Buffs", "Groups", "Nyx HUD" }
local SUB_TAB_WIDTHS = { 80, 90, 70, 76, 86 }
local SUB_GROUPS = 4
-- The sub-tabs by number (kept on Tab: this file is at Lua's 200 locals).
-- Nyx HUD is its own sub-tab since December 22, 2026 (its button on the
-- trackers list overlapped the list's title).
Tab.SUB_PROFILES, Tab.SUB_ABILITIES, Tab.SUB_BUFFS, Tab.SUB_GROUPS, Tab.SUB_HUD = 1, 2, 3, 4, 5

-- The left menu shows this tool as three pages (Window.lua, NS.NAV): each
-- view has its own heading and its own sub-tabs, in this order.
Tab.VIEWS = {
    abilities = { subs = { 2, 4 }, title = "Abilities", desc = "Rows of icons that glow when an ability is ready." },
    buffs = { subs = { 3, 4 }, title = "Buffs", desc = "Your buffs as NyxStudio bars or as icons." },
    nyxhud = { subs = { 5, 1 }, title = "Nyx HUD", desc = "A ready-made HUD for each spec, and Cooldown Manager layouts." },
}
Tab.view = "abilities"
Tab.viewSub = {}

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

local SAMPLE_SPELL = 188196

local NONE = "__none"

--------------------------------------------------------------------------
-- State
--------------------------------------------------------------------------

local state = {
    sub = 2,
    profile = nil,       -- selected profile name
    assignChoice = nil,  -- profile chosen in "Uses profile" before Assign
    profileOffset = 0,   -- first profile shown in the list
    barId = nil,         -- the selected tracker
    abilityBarId = nil,  -- always the same bar as barId (see SetSharedBar)
    drawer = nil,        -- index of the icon chosen in the strip
    picked = nil,        -- the icons picked with Ctrl + click (entry -> true)
    barScroll = 0,       -- the first row the list shows (minus one)
    listView = "abilities", -- what the list holds: "abilities" or "buffs"
}
Tab.state = state
-- How many rows the list shows at a time (it scrolls).
Tab.LIST_ROWS = 19

local w = {}              -- named widgets
Tab.widgets = w
local built = false

-- Returns the live tracker shown, or nil.
local function AbilityBar()
    return state.abilityBarId and CD.Tracker.GetBar(state.abilityBarId) or nil
end

-- Returns the ability at index on the tracker shown, or nil.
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
Tab._PopupWindow = PopupWindow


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
        -- The game's tooltip for the spell, so its description shows.
        row:HookScript("OnEnter", function(self)
            local c = self.choice
            if c and c.spellID then CD.Tracker.ShowEntryTooltip(self, { spellID = c.spellID }) end
        end)
        row:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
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
        row:HookScript("OnEnter", function(self)
            if self.itemID then CD.Tracker.ShowEntryTooltip(self, { kind = "ITEM", itemID = self.itemID }) end
        end)
        row:HookScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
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
    UI.At(UI.Text(left, "Profiles (your class)", "GameFontNormal", nil, LEFT_W - 20), left, 10, -10)
    w.profileRows = {}
    for i = 1, PROFILE_ROWS_MAX do
        local row = UI.At(UI.ListRow(left, ROW_W, ROW_H), left, 8, -34 - (i - 1) * ROW_STEP)
        row:SetScript("OnClick", function(self) if self.profileName then SelectProfile(self.profileName) end end)
        w.profileRows[i] = row
    end
    w.moreProfiles = UI.Text(left, "", nil, UI.MUTED, ROW_W - 8)
    w.noProfiles = UI.At(UI.Text(left, "No profiles yet. A profile saves the game's Cooldown Manager layout and your trackers under a name, for every character of your class, and can switch with your spec or hero talents. Type a name below and click + New.", nil, UI.MUTED, ROW_W - 8), left, 14, -40)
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
            elseif name == applied then note = "in use"
            elseif CD.IsBuiltInProfile(name) then note = "built in" end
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
    -- A built-in profile can be copied, assigned and applied only.
    local own = hasProfile and not CD.IsBuiltInProfile(state.profile)
    w.copyProfile:SetEnabled(hasProfile)
    w.renameProfile:SetEnabled(own)
    w.saveLayout:SetEnabled(own)
    w.deleteProfile:SetEnabled(own)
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
                state.profile, profile.savedBy and AV.CharLabel(profile.savedBy) or "someone", profile.savedAt and date("%Y-%m-%d", profile.savedAt) or "an unknown day", profile.rev or 1))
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
-- For the tab's other files (TabList.lua, TabAbilities.lua, TabBuffs.lua)
--------------------------------------------------------------------------

Tab.Share = {
    AbilityBar = AbilityBar,
    AbilityItem = AbilityItem,
    BOUNCE_WHEN = BOUNCE_WHEN,
    Btn = Btn,
    Confirm = Confirm,
    DIALOG_DELETE_BAR = DIALOG_DELETE_BAR,
    DIALOG_REMOVE_ABILITY = DIALOG_REMOVE_ABILITY,
    DIRECTIONS = DIRECTIONS,
    FitText = FitText,
    GROW_WORDS = GROW_WORDS,
    KIND_CHOICES = KIND_CHOICES,
    LABEL_W = LABEL_W,
    LEFT_W = LEFT_W,
    ORDER_WORDS = ORDER_WORDS,
    OpenBuffPicker = OpenBuffPicker,
    OpenItemPicker = OpenItemPicker,
    OpenSpellPicker = OpenSpellPicker,
    RIGHT_W = RIGHT_W,
    RIGHT_X = RIGHT_X,
    ROW_H = ROW_H,
    ROW_STEP = ROW_STEP,
    ROW_W = ROW_W,
    SaveBar = SaveBar,
    TRIGGER_TEXT = TRIGGER_TEXT,
    TakeDroppedSpell = TakeDroppedSpell,
    state = state,
    w = w,
}

--------------------------------------------------------------------------
-- Page
--------------------------------------------------------------------------

-- What the Basics page says when the game's Tracked Bars can't feed Nyx
-- bars (CD.BuffBars.GameBarsState).
Tab.BB_GAME_WARNINGS = {
    OFF = "Nyx buff bars won't work: the game's Cooldown Manager is off (Esc > Options > Gameplay Enhancements).",
    HIDDEN = "Nyx buff bars won't work: the Tracked Bars are Hidden in Edit Mode. Set them to show; Visibility can hide the game's bars instead.",
    IN_COMBAT = "The Tracked Bars show in combat only (Edit Mode), so Nyx bars do too.",
}

-- Shows one sub-tab body.
-- Each sub-tab's body is built the first time it is shown, so opening the
-- tab builds one page, not all four (all at once ran past the game's time
-- limit for one script on the 12.2 PTR: "script ran too long"). Kept on Tab,
-- not as file locals: this file is at Lua's limit of 200 of those.
Tab._bodyBuilt = {}
function Tab._EnsureBody(i)
    if Tab._bodyBuilt[i] or not (w.bodies and w.bodies[i]) then return end
    Tab._bodyBuilt[i] = true
    local body = w.bodies[i]
    if i == Tab.SUB_PROFILES then BuildProfiles(body)
    elseif i == Tab.SUB_ABILITIES then Tab.Share.BuildBars(body)
    elseif i == Tab.SUB_BUFFS then Tab.Share.BuildBuffBars(body)
    elseif i == SUB_GROUPS and CD.Groups then
        CD.Groups.BuildPage(body, { height = Tab.VIEW_H, rightX = RIGHT_X, rightW = RIGHT_W, labelW = LABEL_W })
    elseif i == Tab.SUB_HUD and CD.HUD and CD.HUD.BuildPage then
        CD.HUD.BuildPage(body, { width = PAGE_W, height = BODY_H })
    end
end

-- Builds every sub-tab's body (tests).
function Tab._BuildAllBodies()
    for i = 1, #(w.bodies or {}) do Tab._EnsureBody(i) end
end

-- The body a sub-tab shows: Buffs with an icon row chosen shows the
-- Abilities body.
local function BodyFor(i)
    if i == Tab.SUB_BUFFS and state.buffRows then return Tab.SUB_ABILITIES end
    return i
end

-- Returns true when view v has sub-tab i.
local function ViewHas(v, i)
    for _, s in ipairs(Tab.VIEWS[v].subs) do if s == i then return true end end
    return false
end

-- Draws the heading and sub-tabs of view v and marks it in the left menu.
function Tab._ApplyView(v)
    Tab.view = v
    local def = Tab.VIEWS[v]
    -- Only Nyx HUD has a row of tabs under its heading; Abilities and Buffs
    -- have the list.
    local hud = v == "nyxhud"
    if w.subTabs then
        w.subTabs:ShowOnly(def.subs)
        w.subTabs:SetShown(hud)
        w.subTabs.base:SetShown(hud)
    end
    if not hud then state.listView = v end
    if w.left then w.left:SetShown(not hud) end
    if w.heading then
        w.heading:SetText(UI.Grad(def.title))
        if w.heading.desc then w.heading.desc:SetText(def.desc) end
    end
    if NS.Window and NS.Window.MarkNav then NS.Window:MarkNav(v, "cooldowns") end
end

-- Opens view v on the sub-tab it showed last (or its first).
function Tab.ShowView(v)
    if not Tab.VIEWS[v] then return end
    local i = ViewHas(v, state.sub) and v == Tab.view and state.sub or Tab.viewSub[v] or Tab.VIEWS[v].subs[1]
    if v ~= Tab.view then state.barScroll = 0 end
    Tab.view = v
    if w.subTabs then
        if state.sub ~= i or not w.subTabs.current then w.subTabs:Select(i) else Tab._ApplyView(v) end
    else
        state.sub = i
    end
end

local function ShowSub(i)
    state.sub = i
    -- A sub-tab opened from elsewhere brings its view with it.
    if not ViewHas(Tab.view, i) then
        for _, v in ipairs({ "abilities", "buffs", "nyxhud" }) do
            if ViewHas(v, i) then Tab.view = v; break end
        end
    end
    Tab.viewSub[Tab.view] = i
    Tab._ApplyView(Tab.view)
    -- Buffs remembers whether a bar or an icon row was chosen
    -- (state.buffRowsWanted).
    state.buffRows = i == Tab.SUB_BUFFS and state.buffRowsWanted == true or false
    UI.CloseMenu()
    -- On the tab's first open the page is built on the next frame, in a
    -- script of its own, not inside the click that opened the window.
    if Tab._deferFirst then
        Tab._deferFirst = nil
        local b = BodyFor(i)
        for j, body in ipairs(w.bodies) do body:SetShown(j == b) end
        if w.appliesTo then w.appliesTo:Refresh() end
        C_Timer.After(0, function()
            if state.sub ~= i or Tab._bodyBuilt[b] then return end
            Tab._EnsureBody(b)
            if w.page and w.page:IsVisible() then Tab:Refresh() end
        end)
        return
    end
    local b = BodyFor(i)
    Tab._EnsureBody(b)
    for j, body in ipairs(w.bodies) do body:SetShown(j == b) end
    if w.appliesTo then w.appliesTo:Refresh() end
    if b == Tab.SUB_ABILITIES then Tab.Share.EnsureSharedBar(true) end
    Tab:Refresh()
end
Tab._ShowSub = ShowSub

-- Redraws everything on the tab.
function Tab:Refresh()
    if not built then return end
    Tab:RefreshProfiles()
    Tab:RefreshList()
    Tab:RefreshBars()
    Tab:RefreshAbilities()
    Tab:RefreshBuffBars()
    if CD.Groups and CD.Groups.RefreshPage then CD.Groups.RefreshPage() end
    if CD.HUD and CD.HUD.RefreshPage then CD.HUD.RefreshPage() end
    if picker and picker:IsShown() then picker:Refresh() end
    if buffPicker and buffPicker:IsShown() then buffPicker:Refresh() end
    if itemPicker and itemPicker:IsShown() then RefreshItemPicker() end
end

-- Builds the page.
function Tab.Build(page)
    w.page = page
    local heading = UI.Heading(page, Tab.VIEWS[Tab.view].title, Tab.VIEWS[Tab.view].desc)
    w.heading = heading
    -- Profiles are shared by class; tracker bars per character; the buff
    -- bars use the setup this character picked, from its class's.
    w.appliesTo = AV.UI.AppliesTo(page, heading, function()
        local i = state.sub
        if i == Tab.SUB_ABILITIES or i == SUB_GROUPS or i == Tab.SUB_HUD then return AV.MyLabel() end
        if i == Tab.SUB_BUFFS then return state.buffRows and AV.MyLabel() or "every character of your class using this setup" end
        return "your class's characters"
    end)
    w.bodies = {}
    for i = 1, #SUB_TABS do
        local body = CreateFrame("Frame", nil, page)
        local hud = i == Tab.SUB_HUD or i == Tab.SUB_PROFILES
        body:SetSize(PAGE_W, hud and BODY_H or Tab.VIEW_H)
        body:SetPoint("TOPLEFT", page, "TOPLEFT", 0, hud and BODY_Y or Tab.VIEW_Y)
        body:Hide()
        w.bodies[i] = body
    end
    Tab._BuildList(page)
    -- The bodies are built when first shown (Tab._EnsureBody).
    w.subTabs = UI.At(UI.SubTabs(page, SUB_TABS, ShowSub, SUB_TAB_WIDTHS), page, 0, -34)
    built = true
    Tab._deferFirst = true
    w.subTabs:Select(state.sub)
end

-- Leaves a group's settings for what the view shows without one (after
-- Ungroup and Delete).
function Tab.LeaveGroup()
    if state.sub == SUB_GROUPS then w.subTabs:Select(Tab.VIEWS[Tab.view].subs[1]) else Tab:Refresh() end
end

-- Opens group gid's settings.
function Tab.ShowGroups(gid)
    if not built then return end
    Tab._EnsureBody(SUB_GROUPS)
    if CD.Groups and CD.Groups.page then CD.Groups.page.gid = gid end
    w.subTabs:Select(SUB_GROUPS)
end

-- Closes the pop-ups and menus when the tab is left or the window closes.
function Tab.OnHide()
    UI.CloseMenu()
    if picker then picker:Hide() end
    if buffPicker then buffPicker:Hide() end
    if itemPicker then itemPicker:Hide() end
    if AV.ArtWindow then AV.ArtWindow:Close(true) end
    if CD.SpellGrid and CD.SpellGrid.popup then CD.SpellGrid.popup:Hide() end
end

-- Redraws the tab when bars change outside it (Edit Mode, a drag, an
-- apply) or the spec changes.
function CD.OnTrackerChanged()
    if built and w.page and w.page:IsVisible() then Tab:Refresh() end
end
CD.OnSpecChanged = CD.OnTrackerChanged

NS:RegisterTab("cooldowns", {
    build = Tab.Build,
    view = Tab.ShowView,
    onShow = function()
        state.assignChoice = nil
        Tab.Share.LoadBarDraft()
        Tab.Share.LoadBBDraft()
        Tab:Refresh()
    end,
    onHide = Tab.OnHide,
})
