-- NyxStudio/Modules/Pips/Guide.lua
-- Last updated: December 29, 2026 10:55am Pacific
--
-- Pip Studio's guided setup: a small window that walks through making
-- pips for a resource that counts in points. It opens from + New on the
-- Pip Studio tab, unless "Don't show this again" was ticked; the Guided
-- setup button always opens it.
--   start   "Guide me" or "Nah, I got this"
--   style   icon style or Blizzard style, each with a sample for the
--           character's own resource
--   art     where the pip art comes from, then which art
--   shape   how the pips are laid out; Finish makes the pip group

local ADDON_NAME, NS = ...
local AV = NS.AV
local UI = NS.UI
local AR = NS:Module("resources")
local AP = NS:Module("pips")

local Guide = {}
AP.Guide = Guide

local W, H = 720, 540
local PAD = 16

--------------------------------------------------------------------------
-- Settings
--------------------------------------------------------------------------

-- Returns true when the guide should not open by itself (every character).
function AP.GuideOff()
    return NS:GetDB().pipGuideOff == true
end

function AP.SetGuideOff(off)
    NS:GetDB().pipGuideOff = off and true or nil
end

-- Returns true once this character has been through or past the guide.
function AP.GuideSeen()
    return AR.db ~= nil and AR.db.pipGuideSeen == true
end

--------------------------------------------------------------------------
-- Choices
--------------------------------------------------------------------------

AP.STYLES = {
    { key = "ICON", title = "Icon style", text = "Each point is its own picture, full or empty, in any shape you like: a row, an arch, a circle, or placed by hand." },
    { key = "BLIZZARD", title = "Blizzard style", text = "The game's own pips, rebuilt so they take every Pip Studio setting: any size, any shape, layers." },
}

-- Where pip art comes from. filter(set) picks the sets listed.
local function Crafted(set) return not set.still end
AP.ART_SOURCES = {
    { key = "CRAFTED", title = "Nyx's pip art, by theme", text = "Painted and animated pips made for NyxStudio, listed by theme: they fill, drain and rest with their own animation. Any class can use any of them.",
        filter = Crafted },
    { key = "TWIN", title = "Game art with its own empty picture", text = "Pictures from the game that come as a pair: one for full, one for empty.",
        filter = function(set) return set.still and set.unlitArt ~= nil end },
    { key = "DIM", title = "Game art, dimmed when empty", text = "Pictures from the game with no empty twin: an empty pip shows the same picture, grey and dim.",
        filter = function(set) return set.still and set.unlitArt == nil end },
    { key = "EACH", title = "Different art on each pip", text = "Click a pip below, then click art in the list for it. All pips sets the art for every pip you have not picked art for. Click a pip's art again to put it back.",
        filter = Crafted },
}

-- Returns the menu choices { value, text, tip } for an art source, theme
-- by theme (no class comes first: since November 30, 2026 nothing is
-- picked or sorted by class).
function AP.SetsFor(sourceKey)
    local src
    for _, s in ipairs(AP.ART_SOURCES) do if s.key == sourceKey then src = s end end
    local out = {}
    if not (src and src.filter) then return out end
    -- The player's class sets come first (requested December 14, 2026).
    local mine = AR.PlayerClassFile and AR.PlayerClassFile()
    for pass = 1, 2 do
        for _, key in ipairs(AR.PipSetOrder) do
            local set = AR.PipSets[key]
            local first = mine ~= nil and AR.PipSetSuitsClass(set, mine)
            if set and src.filter(set) and (pass == 1) == first then
                out[#out + 1] = { value = key, text = AR.PipSetText(set), tip = AR.PipSetTip(set) }
            end
        end
    end
    return out
end

-- The art the guide starts on for a resource (the first in the list for
-- any other).
AP.GUIDE_DEFAULT_SET = { MAELSTROM_WEAPON = "PAINT_LOOK_RUNESTONECIRCLE", SOUL_FRAGMENTS = "PAINT_WARLOCK_SOUL", BONE_SHIELD = "PAINT_LOOK_FROSTSKULLRING" }

-- Returns the set the guide starts on for a resource and an art source.
function AP.GuideStartSet(resource, sourceKey)
    local want = AP.GUIDE_DEFAULT_SET[resource or ""]
    local sets = AP.SetsFor(sourceKey or "CRAFTED")
    for _, e in ipairs(sets) do if e.value == want then return want end end
    return (sets[1] or {}).value
end

-- The game's own art for a full point, by class, for the Blizzard style
-- sample: { background, icon } atlases, or { holder = atlas } for one
-- picture of the whole row.
AP.BLIZZARD_SAMPLE = {
    ROGUE = { "uf-roguecp-bg", "uf-roguecp-icon-red" },
    DRUID = { "UF-DruidCP-BG-Active", "UF-DruidCP-Icon" },
    MONK = { "uf-chi-bg-active", "uf-chi-icon" },
    WARLOCK = { "UF-SoulShard-Holder", "UF-SoulShard-Icon" },
    MAGE = { "UF-Arcane-BG", "UF-Arcane-Icon" },
    EVOKER = { "UF-Essence-BG-Active", "UF-Essence-Icon" },
    DEATHKNIGHT = { "UF-DKRunes-BGActive", "UF-DKRunes-Default-SkullActive" },
    PALADIN = { holder = "uf-holypower-runeholder-active" },
}

--------------------------------------------------------------------------
-- Making things
--------------------------------------------------------------------------

-- Makes the pip group the guide's choices describe and shows it in Pip
-- Studio. Returns its id.
function Guide:MakeGroup()
    local s = self.state
    local id = AP.NewGroup(s.resource)
    local cfg = AR.db.bars[id]
    cfg.pipArt.set = AR.ValidPipSetKey(s.set) and s.set or nil
    -- Different art on each pip: the art picked pip by pip in the guide.
    local slots = (s.source == "EACH" and cfg.pipArt.set) and Guide:Slots() or nil
    if slots and next(slots) then cfg.pipArt.slots, cfg.pipArt.mix = slots, true end
    cfg.pip.shape = s.shape or "ROW"
    if s.style == "BLIZZARD" and AP.BlizzardStyleDef(s.resource) then
        cfg.pip.style = "BLIZZARD"
        cfg.pip.gap = math.floor(AP.BlizzardStyleDef(s.resource).gap * cfg.pip.size + 0.5)
    end
    AP.Apply(id)
    if NS.testMode then local bar = AP.Live(id); if bar then bar:SetTestMode(true) end end
    NS:OpenTab("pips")
    if AP.Tab then AP.Tab:Select(id) end
    return id
end

--------------------------------------------------------------------------
-- Samples
-- Small live copies of a bar or a pip group, drawn by the same Bar object
-- that draws the real ones, so the samples show the character's own
-- resource and art.
--------------------------------------------------------------------------

local function Host(parent, w, h)
    local p = UI.Panel(parent, w, h)
    local host = CreateFrame("Frame", nil, p)
    host:SetPoint("TOPLEFT", p, "TOPLEFT", 3, -3)
    host:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -3, 3)
    pcall(host.SetClipsChildren, host, true)
    p.host, p.w, p.h = host, w - 6, h - 6
    return p
end

-- Draws settings d in a sample panel, with `filled` of `n` points full.
local function DrawSample(panel, name, d, n, filled)
    AR.Try("draw a guide sample", function()
        d.enabled, d.anchorFrameName = true, nil
        if not panel.bar then
            panel.bar = AR.CreateBar(name, d, { parent = panel.host, noBadge = true })
        end
        local bar = panel.bar
        bar.config = d
        local w, h = tonumber(d.width) or 100, tonumber(d.height) or 20
        if AP.IsGroup(d) then local _, gw, gh = AP.Spots(d, n); w, h = gw, gh end
        -- The game's own art reaches past its pip (shadows, glows).
        if AP.BlizzardStyleFor(d) then w, h = w + AP.Settings(d).size * 0.5, h * 1.6 end
        bar.frame:SetScale(math.max(0.05, math.min(1.4, (panel.w - 12) / math.max(8, w), (panel.h - 12) / math.max(8, h))))
        bar.currentValue, bar.maxValue = filled, n
        bar:ApplyAll()
        bar:UpdateValue(filled, n)
    end)
end

local function SampleCount(resource)
    return (resource == "RUNES") and 6 or 5
end

-- Settings for a sample pip group with the guide's choices so far.
function Guide:GroupSample()
    local s = self.state
    local d = AR.CreateDefaultBarConfig("guide")
    d.pipStudio, d.resource = true, s.resource
    d.pipArt = {}
    if AR.ValidPipSetKey(s.set) then d.pipArt.set = s.set end
    local slots = (s.source == "EACH" and d.pipArt.set) and self:Slots() or nil
    if slots and next(slots) then d.pipArt.slots, d.pipArt.mix = slots, true end
    d.pip = { shape = s.shape or "ROW", radius = 70 }
    local bst = (s.style == "BLIZZARD") and AP.BlizzardStyleDef(s.resource) or nil
    if bst then d.pip.style, d.pip.gap = "BLIZZARD", math.floor(bst.gap * AP.SIZE_DEFAULT + 0.5) end
    return AR.FillConfigDefaults(d)
end

-- The art picked pip by pip (source "Different art on each pip"), only
-- the valid ones: { [pip] = set key }.
function Guide:Slots()
    local out = {}
    for i, key in pairs(self.state.slots or {}) do
        if AR.ValidPipSetKey(key) and key ~= self.state.set then out[i] = key end
    end
    return out
end

-- Draws the Blizzard style sample: the game's own art for a full point.
local function DrawBlizzardSample(panel)
    panel.tex = panel.tex or {}
    for _, t in ipairs(panel.tex) do t:Hide() end
    local class = select(2, UnitClass("player"))
    local art = AP.BLIZZARD_SAMPLE[class or ""]
    if not art then return false end
    local function Tex(i)
        local t = panel.tex[i] or panel.host:CreateTexture(nil, "ARTWORK", nil, (i % 2 == 0) and 2 or 1)
        panel.tex[i] = t
        t:ClearAllPoints()
        t:Show()
        return t
    end
    if art.holder then
        local t = Tex(1)
        t:SetSize(150, 43)
        t:SetPoint("CENTER", panel.host, "CENTER", 0, 0)
        pcall(t.SetAtlas, t, art.holder)
        return true
    end
    local n = (class == "DEATHKNIGHT") and 6 or 5
    for i = 1, n do
        local x = (i - 1 - (n - 1) / 2) * 28
        local bg, icon = Tex(i * 2 - 1), Tex(i * 2)
        bg:SetSize(26, 26); bg:SetPoint("CENTER", panel.host, "CENTER", x, 0)
        icon:SetSize(18, 18); icon:SetPoint("CENTER", panel.host, "CENTER", x, 0)
        pcall(bg.SetAtlas, bg, art[1])
        pcall(icon.SetAtlas, icon, art[2])
    end
    return true
end

--------------------------------------------------------------------------
-- The window
--------------------------------------------------------------------------

local function Step(f)
    local s = CreateFrame("Frame", nil, f)
    s:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, -64)
    s:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -PAD, 48)
    s:Hide()
    return s
end

-- A big choice: a panel with a title, an optional sample and a line of
-- text, that can be picked. Returns the button.
local function Card(parent, w, h, choice, sampleH)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(w, h)
    UI.Flat(b, UI.BUTTON_BG, UI.BUTTON_BORDER)
    b.title = UI.At(UI.Text(b, choice.title, "GameFontNormal"), b, 10, -10)
    local y = -32
    if sampleH then
        b.sample = UI.At(Host(b, w - 20, sampleH), b, 10, y)
        y = y - sampleH - 8
    end
    b.text = UI.At(UI.Text(b, choice.text, nil, UI.LABEL, w - 20), b, 10, y)
    b.mark = UI.Text(b, "Selected", nil, UI.GOLD)
    b.mark:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -10, 8)
    b.mark:Hide()
    b.choice = choice
    function b:SetPicked(on)
        self.mark:SetShown(on)
        pcall(self.SetBackdropBorderColor, self, unpack(on and UI.SELECTED_BORDER or UI.BUTTON_BORDER))
    end
    if choice.off then b:SetAlpha(0.55) end
    return b
end

function Guide:Build()
    local f = CreateFrame("Frame", "NyxStudioPipGuide", UIParent, "BackdropTemplate")
    f:SetSize(W, H)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    UI.Toplevel(f)
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    UI.StyleWindow(f)
    self.frame = f
    self.title = UI.At(UI.Text(f, "Pip Studio: guided setup", "GameFontNormalLarge"), f, PAD, -12)
    self.sub = UI.At(UI.Text(f, "", nil, UI.LABEL, W - 2 * PAD), f, PAD, -38)
    self.back = UI.Button(f, 90, 24, "Back")
    self.back:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", PAD, 14)
    self.back:SetScript("OnClick", function() Guide:Back() end)
    self.next = UI.Button(f, 120, 24, "Next")
    self.next:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -PAD, 14)
    self.next:SetScript("OnClick", function() Guide:Next() end)
    self.cancel = UI.Button(f, 90, 24, "Cancel")
    self.cancel:SetPoint("RIGHT", self.next, "LEFT", -8, 0)
    self.cancel:SetScript("OnClick", function() f:Hide() end)
    self.steps = {}

    -- start
    local st = Step(f)
    self.steps.start = st
    self.startText = UI.At(UI.Text(st, "", nil, nil, W - 2 * PAD), st, 0, -4)
    self.nudge = UI.At(UI.Text(st, "First time making pips on this character? The guide is the quickest way to see what is possible. It takes about a minute.", nil, UI.GOLD, W - 2 * PAD), st, 0, -70)
    self.guideMe = UI.At(UI.Button(st, 200, 34, "Guide me"), st, 0, -130)
    self.guideMe:SetScript("OnClick", function() Guide:Show("style") end)
    self.gotThis = UI.Button(st, 200, 34, "Nah, I got this")
    self.gotThis:SetPoint("LEFT", self.guideMe, "RIGHT", 12, 0)
    self.gotThis:SetScript("OnClick", function() Guide:Skip() end)
    UI.Tooltip(self.gotThis, "Nah, I got this", "Skips the guide. You can start it any time with the Guided setup button on the Pip Studio tab.")
    self.dontShow = UI.At(UI.Check(st, "Don't show this again", function() return AP.GuideOff() end, function(v) AP.SetGuideOff(v) end), st, 0, -186)
    UI.Tooltip(self.dontShow, "Don't show this again", "The guide no longer opens by itself on any character. The Guided setup button on the Pip Studio tab still starts it.")

    -- style
    local sy = Step(f)
    self.steps.style = sy
    self.resourceMenu = UI.Dropdown(sy, 200, function()
        local out = {}
        for _, key in ipairs(AP.PipResources(Guide.state.resource)) do out[#out + 1] = { value = key, text = AR.ResourceLabel(key) } end
        return out
    end, function() return Guide.state.resource end, function(v)
        local st = Guide.state
        -- The start art follows the resource until art is picked.
        if not st.setPicked then st.set = AP.GuideStartSet(v, st.source) end
        st.resource, st.slots, st.slot = v, {}, nil
        Guide:Refresh()
    end)
    UI.Row(sy, 0, "Points to show", self.resourceMenu, 0, 110)
    self.hideBlizzard = UI.Check(sy, "Hide Blizzard's own display", function() return AP.HidesBlizzard() end, function(v) AP.SetHideBlizzard(v) end)
    self.hideBlizzard:SetPoint("TOPRIGHT", sy, "TOPRIGHT", -170, -2)
    UI.Tooltip(self.hideBlizzard, "Hide Blizzard's own display", "Hides the game's own points display for this character, so only yours shows. You can change it any time on the Pip Studio tab.")
    self.styleCards = {}
    local cw = math.floor((W - 2 * PAD - 10 * (#AP.STYLES - 1)) / #AP.STYLES)
    for i, choice in ipairs(AP.STYLES) do
        local c = UI.At(Card(sy, cw, 330, choice, 96), sy, (i - 1) * (cw + 10), -34)
        c:SetScript("OnClick", function()
            -- Blizzard style only where the resource has been rebuilt.
            if choice.key == "BLIZZARD" and not AP.BlizzardStyleDef(Guide.state.resource) then return end
            Guide.state.style = choice.key
            Guide:Refresh()
        end)
        self.styleCards[i] = c
    end

    -- art
    local sa = Step(f)
    self.steps.art = sa
    self.artSample = UI.At(Host(sa, W - 2 * PAD, 84), sa, 0, 0)
    self.sourceRows = {}
    for i, src in ipairs(AP.ART_SOURCES) do
        local r = UI.ListRow(sa, 300, 26)
        r:SetPoint("TOPLEFT", sa, "TOPLEFT", 0, -94 - (i - 1) * 28)
        r:SetData(src.title)
        if src.off then
            r:SetAlpha(0.5)
        else
            r:SetScript("OnClick", function()
                local st = Guide.state
                st.source, st.slot = src.key, nil
                -- Keep the art picked when the new source lists it.
                local keep = false
                for _, e in ipairs(AP.SetsFor(src.key)) do if e.value == st.set then keep = true end end
                if not keep then st.set, st.setPicked = AP.GuideStartSet(st.resource, src.key), nil end
                Guide.setOffset = 0
                Guide:Refresh()
            end)
        end
        UI.Tooltip(r, src.title, src.text)
        self.sourceRows[i] = r
    end
    self.sourceText = UI.At(UI.Text(sa, "", nil, UI.LABEL, 300), sa, 0, -94 - #AP.ART_SOURCES * 28 - 8)
    -- Different art on each pip: which pip the list picks art for.
    local py = -94 - #AP.ART_SOURCES * 28 - 96
    self.pipPickLabel = UI.At(UI.Text(sa, "Picking art for", nil, UI.LABEL), sa, 0, py)
    self.pipPickAll = UI.At(UI.Button(sa, 92, 24, "All pips"), sa, 0, py - 18)
    self.pipPickAll:SetScript("OnClick", function() Guide.state.slot = nil; Guide:Refresh() end)
    UI.Tooltip(self.pipPickAll, "All pips", "The list picks the art every pip shows unless you pick art for that pip.")
    -- Maelstrom Weapon: what overcharge does with the art picked.
    self.overNote = UI.Text(sa, "", nil, UI.MUTED, 300)
    self.pipPicks = {}
    for i = 1, 6 do
        local b = UI.At(UI.Button(sa, 32, 24, tostring(i)), sa, 96 + (i - 1) * 34, py - 18)
        b:SetScript("OnClick", function() Guide.state.slot = i; Guide:Refresh() end)
        UI.Tooltip(b, "Pip " .. i, "Click, then click art in the list: this pip shows that art. Click its art again to put it back to the art for all pips.")
        self.pipPicks[i] = b
    end
    local list = UI.At(UI.Panel(sa, W - 2 * PAD - 312, 334), sa, 312, -94)
    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(_, delta)
        Guide.setOffset = (Guide.setOffset or 0) - (delta or 0)
        Guide:Refresh()
    end)
    self.setList, self.setRows = list, {}
    self.setNote = UI.At(UI.Text(list, "", nil, UI.MUTED, W - 2 * PAD - 332), list, 10, -10)
    for i = 1, 11 do
        local r = UI.ListRow(list, W - 2 * PAD - 328, 26)
        r:SetPoint("TOPLEFT", list, "TOPLEFT", 8, -8 - (i - 1) * 29)
        -- A row's tooltip, when the set has a note.
        r:HookScript("OnEnter", function(row)
            if not (row.tip and GameTooltip) then return end
            GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
            GameTooltip:SetText(row.tipTitle or "")
            GameTooltip:AddLine(row.tip, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        r:HookScript("OnLeave", function(row) if row.tip and GameTooltip then GameTooltip:Hide() end end)
        self.setRows[i] = r
    end

    -- shape
    local ss = Step(f)
    self.steps.shape = ss
    self.shapeSample = UI.At(Host(ss, W - 2 * PAD, 190), ss, 0, 0)
    self.shapeButtons = {}
    for i, sh in ipairs(AP.SHAPES) do
        local b = UI.Button(ss, 160, 26, sh.text)
        b:SetPoint("TOPLEFT", ss, "TOPLEFT", ((i - 1) % 4) * 170, -204 - math.floor((i - 1) / 4) * 32)
        b:SetScript("OnClick", function() Guide.state.shape = sh.value; Guide:Refresh() end)
        self.shapeButtons[i] = b
    end
    self.shapeText = UI.At(UI.Text(ss, "", nil, UI.LABEL, W - 2 * PAD), ss, 0, -276)

    f:Hide()
    UI.CloseOnEscape("NyxStudioPipGuide")
end

-- Opens the guide. opts.resource starts it on that resource; opts.step
-- picks the first step (default "start").
function Guide:Open(opts)
    opts = opts or {}
    if not AR.db then return end
    self.state = {
        resource = opts.resource or AP.DefaultResource(),
        style = "ICON", source = "CRAFTED", shape = "ROW", slots = {},
    }
    self.state.set = AP.GuideStartSet(self.state.resource, "CRAFTED")
    if not self.frame then self:Build() end
    self.firstTime = not AP.GuideSeen()
    AR.db.pipGuideSeen = true
    self.setOffset = 0
    self.frame:Show()
    self:Show(opts.step or "start")
end

-- Opens the guide by itself for a new set of pips, unless it was turned
-- off. Returns true when it opened.
function Guide:Offer(opts)
    if AP.GuideOff() then
        if AR.db then AR.db.pipGuideSeen = true end
        return false
    end
    self:Open(opts)
    return true
end

function Guide:Show(step)
    self.step = step
    for name, s in pairs(self.steps) do s:SetShown(name == step) end
    self:Refresh()
end

function Guide:Close()
    if self.frame then self.frame:Hide() end
end

-- "Nah, I got this": a plain group is made to work on.
function Guide:Skip()
    self:Close()
    local id = AP.NewGroup(self.state.resource)
    if NS.testMode then local bar = AP.Live(id); if bar then bar:SetTestMode(true) end end
    NS:OpenTab("pips")
    if AP.Tab then AP.Tab:Select(id) end
end

function Guide:Back()
    local s = self.step
    if s == "style" then self:Show("start")
    elseif s == "art" then self:Show("style")
    elseif s == "shape" then self:Show(self.state.style == "BLIZZARD" and "style" or "art") end
end

function Guide:Next()
    local s, st = self.step, self.state
    if s == "style" then
        -- Blizzard style has its own art, so it goes straight to the shape.
        self:Show(st.style == "BLIZZARD" and "shape" or "art")
    elseif s == "art" then
        self:Show("shape")
    elseif s == "shape" then
        self:Close()
        self:MakeGroup()
    end
end

-- Redraws the step showing from the guide's choices.
function Guide:Refresh()
    if not (self.frame and self.state) then return end
    local s, st = self.step, self.state
    local label = AR.ResourceLabel(st.resource)
    local n = SampleCount(st.resource)
    self.back:SetShown(s ~= "start")
    self.next:SetShown(s ~= "start")
    self.next:SetText(s == "shape" and "Finish" or "Next")
    if s == "start" then
        self.sub:SetText("")
        self.startText:SetText("Let's make pips for your " .. label .. ". Want a quick walk through the options, or would you rather poke around the settings yourself?")
        self.nudge:SetShown(self.firstTime)
        self.dontShow:Refresh()
    elseif s == "style" then
        self.sub:SetText("Step 1 of 3. Pick how your " .. label .. " should look. The samples are drawn for your character.")
        self.resourceMenu:Refresh()
        self.hideBlizzard:Refresh()
        for _, c in ipairs(self.styleCards) do
            c:SetPicked(c.choice.key == st.style)
            if c.choice.key == "ICON" then
                local d = self:GroupSample()
                d.pip.shape = "ROW"
                DrawSample(c.sample, "guideicon", d, n, 3)
            else
                local rebuilt = AP.BlizzardStyleDef(st.resource) ~= nil
                -- A resource the game draws no pips for (Maelstrom
                -- Weapon) has no Blizzard style to offer.
                c:SetShown(rebuilt or AP.GameHasPips(st.resource))
                c:SetAlpha(rebuilt and 1 or 0.55)
                c.text:SetText(rebuilt and c.choice.text
                    or ("The game's own pips, rebuilt so they take every Pip Studio setting. " .. label .. " have none of their own to rebuild."))
                if st.style == "BLIZZARD" and not rebuilt then st.style = "ICON" end
                if rebuilt then
                    -- A live sample of the rebuilt pips.
                    for _, t in ipairs(c.sample.tex or {}) do t:Hide() end
                    local d = self:GroupSample()
                    d.pip.style, d.pip.shape = "BLIZZARD", "ROW"
                    d.pip.gap = math.floor(AP.BlizzardStyleDef(st.resource).gap * AP.SIZE_DEFAULT + 0.5)
                    if c.sample.bar then c.sample.bar.frame:Show() end
                    DrawSample(c.sample, "guideblizz", AR.FillConfigDefaults(d), n, 3)
                else
                    if c.sample.bar then c.sample.bar.frame:Hide() end
                    DrawBlizzardSample(c.sample)
                end
            end
        end
        for _, c in ipairs(self.styleCards) do c:SetPicked(c.choice.key == st.style) end
    elseif s == "art" then
        self.sub:SetText("Step 2 of 3. Pick where the pip art comes from, then the art. You can change it later on the Pips tab.")
        local sets = AP.SetsFor(st.source)
        local src
        for i, r in ipairs(self.sourceRows) do
            local a = AP.ART_SOURCES[i]
            r:SetSelected(a.key == st.source)
            if a.key == st.source then src = a end
        end
        local srcText = src and src.text or ""
        self.sourceText:SetText(srcText)
        local each = st.source == "EACH"
        st.slots = st.slots or {}
        local rdef = NS:Module("resources").GetResourceDef(st.resource)
        self.overNote:SetText((rdef and rdef.secretPips and AP.SECRET_PIPS_NOTE_SHORT) or AP.OverchargeNote({ resource = st.resource, pipArt = { set = st.set } }, true))
        -- Under the source's text, or under the pip buttons when they show.
        self.overNote:ClearAllPoints()
        if each then
            self.overNote:SetPoint("TOPLEFT", self.pipPickAll, "BOTTOMLEFT", 0, -10)
        else
            self.overNote:SetPoint("TOPLEFT", self.sourceText, "BOTTOMLEFT", 0, -10)
        end
        if st.slot and st.slot > n then st.slot = nil end
        self.pipPickLabel:SetShown(each)
        self.pipPickAll:SetShown(each)
        self.pipPickAll:SetSelected(each and st.slot == nil)
        for i, b in ipairs(self.pipPicks) do
            b:SetShown(each and i <= n)
            b:SetSelected(st.slot == i)
        end
        -- The set the list shows as picked: the pip's own, else the one for all.
        local shown = (each and st.slot and st.slots[st.slot]) or st.set
        local rows = #self.setRows
        self.setOffset = math.max(0, math.min(self.setOffset or 0, #sets - rows))
        for i, r in ipairs(self.setRows) do
            local e = sets[i + self.setOffset]
            r:SetShown(e ~= nil)
            if e then
                r:SetData(e.text)
                r.tip, r.tipTitle = e.tip, e.text
                r:SetSelected(e.value == shown)
                r:SetScript("OnClick", function()
                    local g = Guide.state
                    if g.source == "EACH" and g.slot then
                        -- Clicking the pip's own art again puts it back.
                        g.slots[g.slot] = (g.slots[g.slot] ~= e.value and e.value ~= g.set) and e.value or nil
                    else
                        g.set, g.setPicked = e.value, true
                    end
                    Guide:Refresh()
                end)
            end
        end
        if #sets == 0 then
            self.setNote:SetText("Nothing of this kind is installed.")
        else
            self.setNote:SetText("")
        end
        -- With art on each pip every pip shows full, so each pip's art shows.
        DrawSample(self.artSample, "guideart", self:GroupSample(), n, each and n or 3)
    elseif s == "shape" then
        self.sub:SetText((st.style == "BLIZZARD" and "Step 2 of 2" or "Step 3 of 3") .. ". Pick a shape. A shape re-spaces itself if a talent gives you another point.")
        for i, b in ipairs(self.shapeButtons) do b:SetSelected(AP.SHAPES[i].value == st.shape) end
        self.shapeText:SetText("Finish makes the pip group and opens it in Pip Studio, where you can set its size and spacing and add layers. To put it where you want it, click Place it on screen.")
        DrawSample(self.shapeSample, "guideshape", self:GroupSample(), n, 3)
    end
end
