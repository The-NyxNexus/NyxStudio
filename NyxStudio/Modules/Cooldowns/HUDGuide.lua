-- NyxStudio/Modules/Cooldowns/HUDGuide.lua
-- Last updated: December 29, 2026 10:30pm Pacific
--
-- The Nyx HUD's guided setup (HUD.lua; December 20, 2026). Three
-- pages in one small window:
--   1. What the HUD is, for the spec in use.
--   2. When each part shows (always, in combat, out of combat, never),
--      separately for main cooldowns, utility, defensives and buffs, and
--      the buff bars' style (Nyx style, the default, or the Blizzard skin),
--      with how many icons each part gets.
--   3. Done: what was built, and the further customizations there are.
-- When the spec has a designed HUD (Modules/SpecHUD), page 1 also asks which one: the designed HUD or the rows. For the
-- designed one page 2 asks only what applies: when it shows, its size and
-- its placement; page 3 is the same, with Place my HUD.
-- It starts with the spec's last choices, so it can be run again at any
-- time (/nyxhud, or the Nyx HUD sub-tab on Trackers) to change them.

local ADDON_NAME, NS = ...
local UI = NS.UI
local AV = NS.AV
local CD = NS:Module("cooldowns")
local HUD = CD.HUD

HUD.GUIDE_NAME = "NyxStudioHUDGuide"
HUD.GUIDE_W, HUD.GUIDE_H = 470, 582

local SHOW_TEXT = { ALWAYS = "Always", IN = "In combat", OUT = "Out of combat", NEVER = "Never" }
local STYLE_TEXT = { NYX = "Nyx style", BLIZZARD = "Blizzard skin" }
local SIZE_TEXT = { SMALL = "Small", REGULAR = "Regular", LARGE = "Large" }
local PLACE_TEXT = { MIDDLE = "Middle", BOTTOM = "Bottom", TOP = "Top", LEFT = "Left", RIGHT = "Right" }
local BUFF_AS_TEXT = { LAYOUT = "As the layout", ICONS = "All icons", BARS = "All bars" }

local g = {}          -- the guide's widgets
HUD.guide = g
local choices         -- what the guide will build with
local preview         -- the spec's defaults, read when the guide opens

local function Btn(parent, w, h, text, onClick)
    local b = UI.Button(parent, w, h, text)
    if onClick then b:SetScript("OnClick", function() onClick(b) end) end
    return b
end

-- The designed HUD for this spec, or nil (without Modules/SpecHUD there are none).
local function Design()
    local K = NS.HUDKit
    local id = HUD.CurrentSpec()
    return K and K.designs and id and K.designs[id], K, id
end
local function Designed() return choices ~= nil and choices.designed == true and Design() ~= nil end

-- Shows one page.
local function ShowPage(n)
    g.page = n
    for i, p in ipairs(g.pages) do p:SetShown(i == n) end
    g.back:SetShown(n == 2)
    g.next:SetShown(n < 3)
    g.next:SetText(n == 2 and "Build HUD" or "Next")
    g.done:SetShown(n == 3)
    g.place:SetShown(n == 3 and g.built == true)
end
HUD._ShowGuidePage = ShowPage

-- How many icons a part gets, for page 2.
local function CountText(seg)
    if not preview then return "" end
    local n
    if seg == "BUFFS" then
        n = #preview.BUFF_ICONS
        local b = #preview.BUFF_BARS
        return ("%d icons, %d bars"):format(n, b)
    end
    n = #(preview[seg] or {})
    local known = 0
    for _, e in ipairs(preview[seg] or {}) do if e.known then known = known + 1 end end
    return ("%d icons (%d learned)"):format(n, known)
end

local function Build()
    -- The Cooldowns tab's pop-up window style, when the tab is loaded.
    local maker = CD.Tab and CD.Tab._PopupWindow
    local f = maker and maker(HUD.GUIDE_NAME, HUD.GUIDE_W, HUD.GUIDE_H, "Nyx HUD")
    if not f then
        f = CreateFrame("Frame", HUD.GUIDE_NAME, UIParent, "BackdropTemplate")
        f:SetSize(HUD.GUIDE_W, HUD.GUIDE_H)
        f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        UI.StyleWindow(f)
        UI.Toplevel(f)
        f:Hide()
    end
    g.frame = f
    g.pages = {}
    local W = HUD.GUIDE_W - 28
    for i = 1, 3 do
        local p = CreateFrame("Frame", nil, f)
        p:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -40)
        p:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, 40)
        g.pages[i] = p
    end

    -- Page 1: what it is.
    local p1 = g.pages[1]
    g.title1 = UI.At(UI.Text(p1, "", "GameFontNormalLarge", nil, W), p1, 0, 0)
    g.intro = UI.At(UI.Text(p1,
        "Builds a HUD for this spec from a real player's Cooldown Manager layout, in NyxStudio's trackers and buff bars:\n\n"
        .. "- Main cooldowns: a row of 45 by 35 icons with a soft glow in your class color while ready.\n"
        .. "- Utility, Totems (Shaman) and Defensives: round icons with a ring, 30 by 30.\n"
        .. "- Buffs: 45 by 35 buff icons and NyxStudio buff bars, grouped as one.\n\n"
        .. "Every spell pulses once when it's ready, turns gray on cooldown or when you can't cast it yet, shows its seconds in the last 10, and shows the game's proc glow when it procs. "
        .. "Spells you haven't learned stay hidden until you do. Your other trackers are kept, and each spec keeps its own HUD.",
        nil, nil, W), p1, 0, -30)
    -- Which HUD, when this spec has a designed one.
    g.whichLabel = UI.At(UI.Text(p1, "Which HUD?", "GameFontNormal", nil, W), p1, 0, -290)
    g.which = UI.At(UI.Segment(p1, { { value = true, text = "Designed" }, { value = false, text = "Rows" } },
        function() return choices and choices.designed == true end,
        function(v) if choices then choices.designed = v; HUD.RefreshGuide() end end, 140), p1, 0, -308)
    g.whichNote = UI.At(UI.Text(p1, "", nil, UI.MUTED, W), p1, 0, -340)
    -- Credit for the starting layouts (HUDLayouts.lua).
    g.credit = UI.At(UI.Text(p1, "", nil, UI.MUTED, W), p1, 0, -240)

    -- Page 2: when each part shows, and the bars' style.
    local p2 = g.pages[2]
    UI.At(UI.Text(p2, "When should each part show?", "GameFontNormal", nil, W), p2, 0, 0)
    g.rows = {}
    local showChoices = {}
    for _, v in ipairs(HUD.SHOW_CHOICES) do showChoices[#showChoices + 1] = { value = v, text = SHOW_TEXT[v] } end
    -- The parts' rows are placed by RefreshGuide (Totems only for a class
    -- with totems); what follows them moves along (g.below).
    for _, seg in ipairs(HUD.SEGMENTS) do
        local label = UI.Text(p2, HUD.SEGMENT_NAMES[seg], nil, nil, 140)
        local count = UI.Text(p2, "", nil, UI.MUTED, 200)
        count:SetPoint("LEFT", label, "RIGHT", 6, 0)
        local seg2 = UI.Segment(p2, showChoices,
            function() return choices and choices.show[seg] end,
            function(v) if choices then choices.show[seg] = v end end, 100)
        g.rows[seg] = { label = label, count = count, choice = seg2 }
    end
    g.below = {}
    local function Below(w, x, dy) g.below[#g.below + 1] = { w = w, x = x, dy = dy }; return w end
    -- How the buffs show: as the layout has them, all icons or all bars.
    Below(UI.Text(p2, "Buffs show as", nil, nil, 140), 0, 0)
    local asChoices = {}
    for _, v in ipairs(HUD.BUFF_AS) do asChoices[#asChoices + 1] = { value = v, text = BUFF_AS_TEXT[v] } end
    g.buffAs = UI.Segment(p2, asChoices,
        function() return choices and choices.buffAs or "LAYOUT" end,
        function(v)
            if not choices then return end
            choices.buffAs = v
            HUD.RefreshPreview()
            HUD.RefreshGuide()
        end, 140)
    Below(g.buffAs, 0, -16)
    UI.Tooltip(g.buffAs, "Buffs show as", "As the layout: some buffs as icons in a row, some as Nyx buff bars, the way the starting layout sets them. All icons: every buff in the icon row. All bars: every buff as a Nyx buff bar. Changing where a buff shows asks for a reload.")
    local by = -46
    Below(UI.Text(p2, "Buff bars", nil, nil, 140), 0, by)
    local styleChoices = {}
    for _, v in ipairs(HUD.BAR_STYLES) do styleChoices[#styleChoices + 1] = { value = v, text = STYLE_TEXT[v] } end
    g.style = UI.Segment(p2, styleChoices,
        function() return choices and choices.barStyle end,
        function(v) if choices then choices.barStyle = v end end, 120)
    Below(g.style, 0, by - 16)
    g.styleNote = Below(UI.Text(p2, "Both are NyxStudio bars; the Blizzard skin looks like the game's own.", nil, UI.MUTED, W - 250), 250, by - 14)
    -- The HUD's size: every row's icons, scaled.
    local sy = by - 46
    g.sizeLabel = Below(UI.Text(p2, "Size", nil, nil, 140), 0, sy)
    local sizeChoices = {}
    for _, v in ipairs(HUD.SIZE_CHOICES) do sizeChoices[#sizeChoices + 1] = { value = v, text = SIZE_TEXT[v] } end
    g.size = UI.Segment(p2, sizeChoices,
        function() return choices and choices.size end,
        function(v) if choices then choices.size = v; HUD.RefreshGuide() end end, 90)
    Below(g.size, 0, sy - 16)
    g.sizeNote = Below(UI.Text(p2, "", nil, UI.MUTED, W - 290), 290, sy - 14)
    -- Where it starts on screen; Place my HUD fine-tunes it after.
    local py = sy - 46
    g.placeLabel = Below(UI.Text(p2, "Placement", nil, nil, 140), 0, py)
    local placeChoices = {}
    for _, v in ipairs(HUD.PLACE_CHOICES) do placeChoices[#placeChoices + 1] = { value = v, text = PLACE_TEXT[v] } end
    g.place2 = UI.Segment(p2, placeChoices,
        function() return choices and choices.place end,
        function(v) if choices then choices.place = v end end, 80)
    Below(g.place2, 0, py - 16)
    -- PvP talents are left out unless this is on.
    g.pvp = UI.Check(p2, "Include PvP spells (the spec's PvP talents)",
        function() return choices and choices.pvp == true end,
        function(v)
            if not choices then return end
            choices.pvp = v
            HUD.RefreshPreview()
            HUD.RefreshGuide()
        end)
    Below(g.pvp, 0, py - 50)
    g.p2 = p2
    -- The designed HUD's page 2: one choice for all of it, then the same
    -- Size and Placement as the rows.
    g.dWhenLabel = UI.At(UI.Text(p2, "The whole HUD", nil, nil, 200), p2, 0, -26)
    g.dWhen = UI.At(UI.Segment(p2, { { value = "ALWAYS", text = "Always" }, { value = "IN", text = "In combat" }, { value = "OUT", text = "Out of combat" } },
        function() return choices and choices.dShow or "ALWAYS" end,
        function(v) if choices then choices.dShow = v end end, 110), p2, 0, -42)

    -- Page 3: done, and what else there is.
    local p3 = g.pages[3]
    g.title3 = UI.At(UI.Text(p3, "", "GameFontNormalLarge", nil, W), p3, 0, 0)
    g.result = UI.At(UI.Text(p3, "", nil, nil, W), p3, 0, -26)
    g.more = UI.At(UI.Text(p3,
        "Make it yours:\n"
        .. "- Abilities: Edit on an icon changes its glows, shape, edge and animation, and can give every icon on the row the same appearance; Basics and Size & Position set the row itself.\n"
        .. "- Buffs: the buff bars' appearance, and where each buff shows.\n"
        .. "- Groups: the HUD and its buffs move as one in Move Mode (/nyx move); Ungroup to move a row on its own.\n"
        .. "- Visibility: each row's own page.\n"
        .. "- The game's own Essential and Utility rows show the same spells: hide them in the game's Edit Mode if you see them twice.\n\n"
        .. "Run this again any time from Nyx HUD in the left menu, or /nyxhud.",
        nil, UI.MUTED, W), p3, 0, -110)

    g.back = Btn(f, 90, 22, "Back", function() ShowPage(1) end)
    g.back:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 14, 10)
    g.next = Btn(f, 110, 22, "Next", function()
        if g.page == 1 then
            ShowPage(2)
            HUD.RefreshGuide()
        else
            HUD.GuideBuild()
        end
    end)
    g.next:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, 10)
    g.done = Btn(f, 110, 22, "Done", function() f:Hide() end)
    g.done:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, 10)
    -- After the build: put the HUD where it suits you, in Move mode.
    g.place = Btn(f, 130, 22, "Place my HUD", function() HUD.PlaceHUD() end)
    g.place:SetPoint("RIGHT", g.done, "LEFT", -8, 0)
end

-- Redraws the guide's texts and choices.
function HUD.RefreshGuide()
    if not g.frame then return end
    local _, specName, className = HUD.CurrentSpec()
    local label = HUD.SpecLabel(specName, className)
    g.title1:SetText(UI.Grad and UI.Grad("Nyx HUD: " .. label) or ("Nyx HUD: " .. label))
    g.credit:SetText(HUD.CreditText())
    -- The parts this class has, one under another, then the rest.
    local _, _, _, classFile = HUD.CurrentSpec()
    local shown = {}
    for i, seg in ipairs(HUD.SegmentsFor(classFile)) do
        shown[seg] = true
        local r, y = g.rows[seg], -26 - (i - 1) * 46
        r.label:ClearAllPoints(); UI.At(r.label, g.p2, 0, y)
        r.choice:ClearAllPoints(); UI.At(r.choice, g.p2, 0, y - 16)
        r.count:SetText(CountText(seg))
        r.choice:Refresh()
        g.lastY = y
    end
    for seg, r in pairs(g.rows) do
        r.label:SetShown(shown[seg] == true)
        r.count:SetShown(shown[seg] == true)
        r.choice:SetShown(shown[seg] == true)
    end
    local by = (g.lastY or -26) - 46
    for _, b in ipairs(g.below) do
        b.w:ClearAllPoints(); UI.At(b.w, g.p2, b.x, by + b.dy)
    end
    -- Which HUD, and page 2 for the designed one.
    local design = Design()
    local mine = Designed()
    g.whichLabel:SetShown(design ~= nil)
    g.which:SetShown(design ~= nil)
    g.whichNote:SetShown(design ~= nil)
    if design then
        g.which:Refresh()
        g.whichNote:SetText(mine and ("\"" .. design.name .. "\", with its own pictures and places for everything.")
            or "Your cooldowns, utility, defensives and buffs in plain rows.")
    end
    g.introText = g.introText or g.intro:GetText()
    g.intro:SetText(mine and ("\"" .. design.name .. "\" is a HUD drawn for this spec alone.\n\n"
        .. "- Your resource sits where you look, its points side by side, so what you have and what's missing is one glance.\n"
        .. "- Your main attacks are around it; the biggest is the one a fight turns on.\n"
        .. "- Procs light up beside them only while you have them.\n"
        .. "- Your defensives and interrupts are at the sides, in combat only.\n\n"
        .. "It comes in three sizes, starts where you say and can be dragged anywhere after. Your other trackers for this spec rest while it's on and come back when you remove it.") or g.introText)
    g.credit:SetShown(not mine)
    g.dWhenLabel:SetShown(mine)
    g.dWhen:SetShown(mine)
    g.dWhen:Refresh()
    if mine then
        for _, r in pairs(g.rows) do r.label:Hide(); r.count:Hide(); r.choice:Hide() end
    end
    local keep = { [g.sizeLabel] = true, [g.size] = true, [g.sizeNote] = true, [g.placeLabel] = true, [g.place2] = true }
    for _, b in ipairs(g.below) do b.w:SetShown(not mine or keep[b.w] == true) end
    if mine then
        for w, at in pairs({ [g.sizeLabel] = { 0, -80 }, [g.size] = { 0, -96 }, [g.sizeNote] = { 290, -94 }, [g.placeLabel] = { 0, -134 }, [g.place2] = { 0, -150 } }) do
            w:ClearAllPoints(); UI.At(w, g.p2, at[1], at[2])
        end
    end
    g.style:Refresh()
    g.buffAs:Refresh()
    g.size:Refresh()
    g.place2:Refresh()
    g.pvp:Refresh()
    local mw, mh = HUD.IconSize("MAIN", choices and choices.size)
    local uw = HUD.IconSize("UTILITY", choices and choices.size)
    g.sizeNote:SetText(mine and "Move it anywhere with Place my HUD after." or ("Main %d by %d, utility %d by %d."):format(mw, mh, uw, uw))
end

-- Closes the guide and opens Move mode, so the new HUD can be put where
-- it suits the player: its group moves as one, its buffs along with it.
function HUD.PlaceHUD()
    if g.frame then g.frame:Hide() end
    if NS.SetMoveMode then NS:SetMoveMode(true) end
    local design, K, id = Design()
    if NS.Print and design and K.IsOn(id) then
        NS.Print(("Drag the \"%s\" group's tab to place your HUD, then type /nyx move or click Done to lock it."):format(design.name))
    elseif NS.Print then
        NS.Print("Drag the \"Nyx HUD\" group's tab to place your HUD (its buffs come along), then type /nyx move or click Done to lock it.")
    end
end

-- Returns the credit line for the spec's starting layout.
function HUD.CreditText()
    local data, layout = CD.HUDLayouts, HUD.LayoutFor()
    if not (data and layout) then
        return "Starting layout: the game's own Cooldown Manager defaults for this spec."
    end
    return ("Starting layout: %s's %s Cooldown Manager layout (updated %s), from %s. Thank you, %s!"):format(
        data.source, layout.name, data.updated, data.url, data.source)
end

-- Builds the HUD with the guide's choices and shows page 3.
function HUD.GuideBuild()
    local design, K, id = Design()
    if Designed() then
        if HUD.Records()[id] then HUD.Remove(id) end
        local h = K.On({ size = choices.size, place = choices.place, show = choices.dShow })
        K.ShowAll()
        g.built = h ~= nil
        ShowPage(3)
        g.title3:SetText(h and (UI.Grad and UI.Grad("Your HUD is ready") or "Your HUD is ready") or "Not built")
        g.result:SetText(h and (("%s, %s.\nClick Place my HUD to move it where you like."):format(design.name, SIZE_TEXT[choices.size] or "Regular")
            .. (h.reload and "\nSome buffs were added to the game's Cooldown Manager: reload to finish." or "")) or "Couldn't build the HUD. It can't be built in combat.")
        if HUD.RefreshPage then HUD.RefreshPage() end
        return
    end
    -- Back to the rows: the designed HUD goes first, and what it hid is back.
    if design and K.IsOn(id) then K.Off(true); K.ShowAll() end
    local report, why = HUD.Build(choices)
    g.built = report ~= nil
    ShowPage(3)
    if not report then
        g.title3:SetText("Not built")
        g.result:SetText("Couldn't build the HUD: " .. tostring(why))
        return
    end
    g.title3:SetText(UI.Grad and UI.Grad("Your HUD is ready") or "Your HUD is ready")
    local lines = { ("%s: %d rows, %d icons and %d buff bars."):format(report.spec, report.rows, report.icons, report.bars),
        "Click Place my HUD to move it where you like." }
    if report.source == "LAYOUT" and CD.HUDLayouts then
        lines[#lines + 1] = ("Layout by %s (%s)."):format(CD.HUDLayouts.source, CD.HUDLayouts.url)
    end
    if report.reload then lines[#lines + 1] = "Some buffs were added to the game's Cooldown Manager: reload to finish." end
    if not report.fresh then lines[#lines + 1] = "The game's default list couldn't be read, so every entry it offers was used." end
    g.result:SetText(table.concat(lines, "\n"))
    HUD.Report(report)
    local Tab = CD.Tab
    if Tab and Tab.Refresh then pcall(Tab.Refresh, Tab) end
end

-- Reads what each part would hold, for page 2's counts.
function HUD.RefreshPreview()
    local specID, _, _, classFile = HUD.CurrentSpec()
    local ok, data = pcall(HUD.ReadDefaults, classFile, specID, choices and choices.pvp == true)
    if ok and data then HUD.ApplyBuffAs(data, choices and choices.buffAs) end
    preview = ok and data or nil
end

-- Opens the guide on page 1, with the spec's last choices.
function HUD.OpenGuide()
    if InCombatLockdown and InCombatLockdown() then
        if NS.Print then NS.Print("The Nyx HUD setup opens out of combat.") end
        return
    end
    if not g.frame then Build() end
    local specID = HUD.CurrentSpec()
    choices = HUD.DefaultChoices(specID)
    local design, K = Design()
    if design then
        -- The one in use, or the designed one when there's neither.
        choices.designed = K.IsOn(specID) or HUD.Records()[specID] == nil
        local c = K.Choices(specID)
        choices.dShow = c.show
        if K.IsOn(specID) then choices.size, choices.place = c.size, c.place end
    end
    g.built = false
    HUD.RefreshPreview()
    ShowPage(1)
    HUD.RefreshGuide()
    g.frame:Show()
end

-- The choices the guide holds (tests).
function HUD._GuideChoices() return choices end

--------------------------------------------------------------------------
-- The Nyx HUD sub-tab on Trackers (December 22, 2026): what the HUD is,
-- this spec's HUD if built, and its buttons. Replaces the "Nyx HUD..."
-- button that sat on the trackers list.
--------------------------------------------------------------------------

HUD.REMOVE_DIALOG = "NYXSTUDIO_HUD_REMOVE"
local p = {}          -- the page's widgets
HUD.page = p

-- Names a spec by its ID ("Windwalker"), or the ID itself.
local function SpecName(specID)
    if type(GetSpecializationInfoByID) == "function" then
        local ok, _, name = pcall(GetSpecializationInfoByID, specID)
        if ok and name then return name end
    end
    return tostring(specID)
end

-- Asks before removing this spec's HUD.
function HUD.AskRemove()
    local specID, specName = HUD.CurrentSpec()
    if not specID then return end
    if type(StaticPopupDialogs) ~= "table" or type(StaticPopup_Show) ~= "function" then
        HUD.Remove(specID); HUD.RefreshPage(); return
    end
    StaticPopupDialogs[HUD.REMOVE_DIALOG] = StaticPopupDialogs[HUD.REMOVE_DIALOG] or {
        text = "Remove the Nyx HUD for %s? Its rows, buff bars and groups are deleted; your other trackers stay.",
        button1 = "Remove", button2 = "Cancel",
        OnAccept = function(self, data)
            local design, K = Design()
            if design and K.IsOn(data) then K.Off(); K.ShowAll() else HUD.Remove(data) end
            HUD.RefreshPage()
            local Tab = CD.Tab
            if Tab and Tab.Refresh then pcall(Tab.Refresh, Tab) end
        end,
        timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
    }
    StaticPopup_Show(HUD.REMOVE_DIALOG, specName, nil, specID)
end

-- Builds the page in body. dims: { width, height }.
function HUD.BuildPage(body, dims)
    local W, H = dims.width, dims.height
    local panel = UI.At(UI.Panel(body, W, H), body, 0, 0)
    p.panel = panel
    local tw = W - 40
    p.title = UI.At(UI.Text(panel, UI.Grad and UI.Grad("Nyx HUD") or "Nyx HUD", "GameFontNormalLarge"), panel, 20, -18)
    p.spec = UI.Text(panel, "", "GameFontNormal")
    p.spec:SetPoint("LEFT", p.title, "RIGHT", 12, 0)
    p.intro = UI.At(UI.Text(panel,
        "A ready-made HUD for the spec you're in, built in NyxStudio's trackers and buff bars: your main cooldowns, "
        .. "utility, defensives (and totems, for Shamans) and buffs, each in a row of its own. A short guide asks when each part "
        .. "shows, the buff bars' style, the size and where it starts. Each spec keeps its own HUD; your other trackers stay.",
        nil, nil, tw), panel, 20, -50)
    p.credit = UI.At(UI.Text(panel, "", nil, UI.MUTED, tw), panel, 20, -110)

    UI.Section(panel, "This spec", 20, -150, tw)
    p.status = UI.At(UI.Text(panel, "", nil, nil, tw), panel, 20, -176)
    p.setup = UI.At(Btn(panel, 170, 26, "Set up my HUD...", function() HUD.OpenGuide() end), panel, 20, -226)
    p.rebuild = UI.At(Btn(panel, 120, 26, "Rebuild", function()
        local design, K, id = Design()
        if design and K.IsOn(id) then K.On(); K.ShowAll(); HUD.RefreshPage() return end
        local report, why = HUD.Build()
        if report then HUD.Report(report) elseif NS.Print then NS.Print("Couldn't build the HUD: " .. tostring(why)) end
        HUD.RefreshPage()
        local Tab = CD.Tab
        if Tab and Tab.Refresh then pcall(Tab.Refresh, Tab) end
    end), panel, 200, -226)
    UI.Tooltip(p.rebuild, "Rebuild", "Builds this spec's HUD again with its last choices, for example after learning new talents. Rows you changed by hand are replaced.")
    p.place = UI.At(Btn(panel, 130, 26, "Place my HUD", function()
        if NS.Window and NS.Window.Hide then pcall(NS.Window.Hide, NS.Window) end
        HUD.PlaceHUD()
    end), panel, 330, -226)
    UI.Tooltip(p.place, "Place my HUD", "Opens Move Mode: drag the HUD's group tab to move it, its buffs come along.")
    p.remove = UI.At(Btn(panel, 100, 26, "Remove", function() HUD.AskRemove() end), panel, 470, -226)

    UI.Section(panel, "Other specs", 20, -280, tw)
    p.others = UI.At(UI.Text(panel, "", nil, nil, tw), panel, 20, -306)
    p.tips = UI.At(UI.Text(panel,
        "Tips: /nyxhud opens the guide, /nyxhud build rebuilds, /nyxhud list prints what each part holds. "
        .. "The game's own Essential and Utility rows show the same spells; hide them in the game's Edit Mode if you see them twice.",
        nil, UI.MUTED, tw), panel, 20, -350)
    HUD.RefreshPage()
end

-- Redraws the page.
function HUD.RefreshPage()
    if not p.panel then return end
    local specID, specName, className = HUD.CurrentSpec()
    p.spec:SetText(specID and HUD.SpecLabel(specName, className) or "")
    p.credit:SetText(HUD.CreditText())
    local recs = HUD.Records()
    local rec = specID and recs[specID]
    if rec then
        local shownParts = {}
        for _, seg in ipairs(HUD.SEGMENTS) do
            if rec.show and rec.show[seg] and rec.show[seg] ~= "NEVER" then shownParts[#shownParts + 1] = HUD.SEGMENT_NAMES[seg] end
        end
        p.status:SetText(("Built: %d rows and %d buff bars. %s, %s, buff bars %s%s%s."):format(
            #(rec.trackers or {}), #(rec.bars or {}),
            SIZE_TEXT[rec.size or "REGULAR"] or "Regular", PLACE_TEXT[rec.place or "MIDDLE"] or "Middle",
            STYLE_TEXT[rec.barStyle or "NYX"] or "Nyx style",
            (rec.buffAs == "ICONS" and ", buffs as icons") or (rec.buffAs == "BARS" and ", buffs as bars") or "",
            rec.pvp and ", PvP spells included" or ""))
        p.setup:SetText("Run the setup again...")
    else
        p.status:SetText("Not built for this spec yet. Set up my HUD walks you through it in three short pages.")
        p.setup:SetText("Set up my HUD...")
    end
    local design, K = Design()
    local mine = design and K.IsOn(specID)
    if mine then
        local c = K.Choices(specID)
        p.status:SetText(("Built: \"%s\", the HUD designed for this spec. %s, %s."):format(design.name, SIZE_TEXT[c.size] or "Regular", PLACE_TEXT[c.place] or "Middle"))
        p.setup:SetText("Run the setup again...")
    end
    p.rebuild:SetEnabled(rec ~= nil or mine)
    p.place:SetEnabled(rec ~= nil or mine)
    p.remove:SetEnabled(rec ~= nil or mine)
    local names = {}
    for id in pairs(recs) do if id ~= specID then names[#names + 1] = SpecName(id) end end
    -- The designed HUDs keep their own records.
    for id in pairs(K and K.designs or {}) do
        if id ~= specID and not recs[id] and K.IsOn(id) then names[#names + 1] = SpecName(id) end
    end
    table.sort(names)
    p.others:SetText(#names > 0 and ("Built on " .. AV.MyLabel() .. ": " .. table.concat(names, ", ") .. ". Switch spec to see or change them.")
        or "No other spec has a Nyx HUD on " .. AV.MyLabel() .. ".")
end
