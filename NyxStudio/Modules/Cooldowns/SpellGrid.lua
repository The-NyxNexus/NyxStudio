-- NyxStudio/Modules/Cooldowns/SpellGrid.lua
-- Last updated: December 16, 2026 9:21pm Pacific
--
-- "+ Add from spellbook" on Tracked Abilities: a pop-up that lays out the
-- class's spells as tiles, the way Tracked Buffs lays out buffs. First
-- the spells every spec of the class shares, then this spec's (talents
-- not taken too, marked "not talented"), its hero talents, PvP talents,
-- general spells and racials, then the other specs', greyed and only to
-- look at. Clicking a tile puts the spell on the tracker; the pop-up
-- stays open so several can be added. A spell already on the tracker is
-- marked "On this tracker". A search box filters by name or spell ID.
--
-- The game only lists the spec in use, so the other specs' spells come
-- from Nyx's record of each spec when it was last in use:
-- NyxStudioCooldownsDB.specSpells[classFile][specID] = { name, at, list =
-- { { spellID, name, icon } } }. The shared spells are the ones found in
-- this spec and in every other spec recorded (as BuffGrid.lua does for
-- buffs). Built December 16, 2026 (Open Items N11).

local ADDON_NAME, NS = ...
local UI = NS.UI
local CD = NS:Module("cooldowns")

local S = {}
CD.SpellGrid = S

S.NAME = "NyxStudioCooldownsSpellbook"
S.WIDTH, S.HEIGHT = 660, 520
S.TILE_W, S.TILE_H, S.GAP = 96, 84, 6
S.HEAD_H, S.NOTE_H = 22, 18
S.OTHER_ALPHA = 0.4
S.COLORS = {
    ON = { 0.2, 0.75, 0.8 },
    UNTALENTED = { 0.85, 0.64, 0.25 },
    NONE = { 0.23, 0.23, 0.25 },
}

--------------------------------------------------------------------------
-- The data
--------------------------------------------------------------------------

-- Returns the saved records for the class: { [specID] = record }.
function S.ClassRecords()
    if not CD.db then return {} end
    CD.db.specSpells = CD.db.specSpells or {}
    local file = CD.BuffGrid and CD.BuffGrid.PlayerClass() or "UNKNOWN"
    CD.db.specSpells[file] = CD.db.specSpells[file] or {}
    return CD.db.specSpells[file]
end

-- Returns this spec's spells by part:
-- { spec = { s }, hero = { s }, pvp = { s }, general = { s } }; s is
-- { spellID, name, icon, untalented }. Passive spells are left out.
function S.CurrentSpells()
    local T = CD.Tracker
    local out = { spec = {}, hero = {}, pvp = {}, general = {} }
    local seen = {}
    local function add(part, id, untalented, name, icon)
        if type(id) ~= "number" or id <= 0 or seen[id] then return end
        if CD.IsPassiveSpell and CD.IsPassiveSpell(id) then return end
        name = name or (T and T.GetSpellName(id))
        if not name then return end
        seen[id] = true
        local list = out[part]
        list[#list + 1] = { spellID = id, name = name, icon = icon or (T and T.GetSpellIcon(id)) or 134400, untalented = untalented or nil }
    end
    local book = CD.GetKnownSpellList and CD.GetKnownSpellList() or {}
    local tree = CD.GetTalentTreeSpells and CD.GetTalentTreeSpells() or {}
    for _, s in ipairs(book) do if not s.general then add("spec", s.spellID, false, s.name, s.icon) end end
    for _, t in ipairs(tree) do if t.taken and not t.hero then add("spec", t.spellID, false) end end
    for _, t in ipairs(tree) do if not t.taken and not t.hero then add("spec", t.spellID, true) end end
    for _, t in ipairs(tree) do if t.hero then add("hero", t.spellID, not t.taken) end end
    for _, id in ipairs(CD.GetPvpTalentSpells and CD.GetPvpTalentSpells() or {}) do add("pvp", id, false) end
    for _, s in ipairs(book) do if s.general then add("general", s.spellID, false, s.name, s.icon) end end
    for _, list in pairs(out) do
        table.sort(list, function(a, b)
            if (a.untalented and 1 or 0) ~= (b.untalented and 1 or 0) then return not a.untalented end
            return a.name < b.name
        end)
    end
    return out
end

-- Saves this spec's spells (its spec part) as its record.
function S.Remember(spec, list)
    if not (spec and type(list) == "table" and #list > 0) then return end
    local rec = { name = spec.name, at = type(time) == "function" and time() or 0, list = {} }
    for _, s in ipairs(list) do rec.list[#rec.list + 1] = { spellID = s.spellID, name = s.name, icon = s.icon } end
    S.ClassRecords()[spec.id] = rec
end

-- Returns the sections: { { kind, title, sub, tiles, note } }. kind is
-- CLASS, SPEC, HERO, PVP, GENERAL or OTHER (greyed, view only).
function S.Sections()
    local G = CD.BuffGrid
    local specs, cur = G.Specs()
    local curSpec
    for _, s in ipairs(specs) do if s.index == cur then curSpec = s end end
    local parts = S.CurrentSpells()
    if curSpec then S.Remember(curSpec, parts.spec) end
    local records = S.ClassRecords()
    local others, counts = 0, {}
    for _, s in ipairs(specs) do
        local rec = records[s.id]
        if s ~= curSpec and rec then
            others = others + 1
            local seen = {}
            for _, e in ipairs(rec.list or {}) do
                if e.spellID and not seen[e.spellID] then seen[e.spellID] = true; counts[e.spellID] = (counts[e.spellID] or 0) + 1 end
            end
        end
    end
    local shared = {}
    if others > 0 then
        for _, s in ipairs(parts.spec) do
            if counts[s.spellID] == others then shared[s.spellID] = true end
        end
    end
    local classTiles, specTiles = {}, {}
    for _, s in ipairs(parts.spec) do
        if shared[s.spellID] then classTiles[#classTiles + 1] = s else specTiles[#specTiles + 1] = s end
    end
    local _, className = G.PlayerClass()
    local out = {}
    out[#out + 1] = { kind = "CLASS", title = className, sub = "shared by every spec", tiles = classTiles,
        note = (others == 0 and #specs > 1) and "Switch to your other specs once to sort out which spells they all share." or nil }
    out[#out + 1] = { kind = "SPEC", title = curSpec and curSpec.name or "This spec", sub = "your spec, talented or not", tiles = specTiles,
        note = #parts.spec == 0 and "No spells found. Try opening your spellbook once this session." or nil }
    out[#out + 1] = { kind = "HERO", title = "Hero talents", sub = "", tiles = parts.hero }
    out[#out + 1] = { kind = "PVP", title = "PvP talents", sub = "", tiles = parts.pvp }
    out[#out + 1] = { kind = "GENERAL", title = "General and racial", sub = "", tiles = parts.general }
    for _, s in ipairs(specs) do
        if s ~= curSpec then
            local rec = records[s.id]
            local tiles = {}
            for _, e in ipairs(rec and rec.list or {}) do
                if not shared[e.spellID] then
                    tiles[#tiles + 1] = { spellID = e.spellID, name = e.name, icon = e.icon, other = s.name }
                end
            end
            out[#out + 1] = { kind = "OTHER", title = s.name, sub = "another spec: switch to it to add these", tiles = tiles,
                note = not rec and ("Switch to " .. s.name .. " once to fill this in.") or nil }
        end
    end
    return out
end

-- Keeps the tiles whose name or spell ID matches query (lower case).
function S.Filter(sections, query)
    if not query or query == "" then return sections end
    local out = {}
    for _, sec in ipairs(sections) do
        local tiles = {}
        for _, t in ipairs(sec.tiles) do
            if (t.name or ""):lower():find(query, 1, true) or tostring(t.spellID) == query then tiles[#tiles + 1] = t end
        end
        if #tiles > 0 then
            local copy = {}
            for k, v in pairs(sec) do copy[k] = v end
            copy.tiles, copy.note = tiles, nil
            out[#out + 1] = copy
        end
    end
    return out
end

-- Turns sections into lines: headings, notes and rows of cols tiles.
function S.Lines(sections, cols)
    local lines = {}
    for _, sec in ipairs(sections) do
        if #sec.tiles > 0 or sec.note then
            lines[#lines + 1] = { kind = "HEAD", sec = sec }
            if sec.note then lines[#lines + 1] = { kind = "NOTE", text = sec.note } end
            for i = 1, #sec.tiles, cols do
                local row = {}
                for j = i, math.min(#sec.tiles, i + cols - 1) do row[#row + 1] = sec.tiles[j] end
                lines[#lines + 1] = { kind = "TILES", tiles = row, sec = sec }
            end
        end
    end
    return lines
end

function S.LineHeight(line)
    if line.kind == "HEAD" then return S.HEAD_H end
    if line.kind == "NOTE" then return S.NOTE_H end
    return S.TILE_H + S.GAP
end

--------------------------------------------------------------------------
-- The pop-up
--------------------------------------------------------------------------

-- Builds one tile: a button with the name, the icon and a state line.
local function MakeTile(p)
    local t = CreateFrame("Button", nil, p.area, "BackdropTemplate")
    t:SetSize(S.TILE_W, S.TILE_H)
    UI.Flat(t, UI.BUTTON_BG, UI.BUTTON_BORDER)
    t.name = t:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    t.name:SetPoint("TOP", t, "TOP", 0, -6)
    t.name:SetWidth(S.TILE_W - 8)
    t.name:SetWordWrap(false)
    t.icon = t:CreateTexture(nil, "ARTWORK")
    t.icon:SetSize(36, 36)
    t.icon:SetPoint("TOP", t, "TOP", 0, -22)
    t.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    t.state = t:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    t.state:SetPoint("TOP", t.icon, "BOTTOM", 0, -4)
    t.state:SetWidth(S.TILE_W - 4)
    t.state:SetWordWrap(false)
    t:SetScript("OnClick", function(self)
        local s = self.spell
        if not s or s.other or p.ctx.has(s.spellID) or not p.ctx.canAdd() then return end
        p.ctx.add(s.spellID)
        p:Refresh()
    end)
    t:SetScript("OnEnter", function(self)
        if self.spell and CD.Tracker.ShowEntryTooltip(self, { spellID = self.spell.spellID }) and GameTooltip then
            local s = self.spell
            local line = s.other and ("A " .. s.other .. " spell: switch to it to add this.")
                or p.ctx.has(s.spellID) and "Already on this tracker."
                or not p.ctx.canAdd() and "This tracker is full."
                or "Click to add it to the tracker."
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(line, 0.6, 0.85, 1, true)
            GameTooltip:Show()
        end
    end)
    t:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    return t
end

-- Draws spell s on tile t.
local function ShowTile(p, t, s)
    t.spell = s
    t.name:SetText(s.name or "")
    pcall(t.icon.SetTexture, t.icon, s.icon or 134400)
    pcall(t.icon.SetDesaturated, t.icon, s.other ~= nil)
    local on = not s.other and p.ctx.has(s.spellID)
    local edge, text, color = S.COLORS.NONE, "Add", UI.GOLD
    if s.other then
        text, color = s.other .. " only", UI.MUTED
    elseif on then
        edge, text, color = S.COLORS.ON, "On this tracker", S.COLORS.ON
    elseif s.untalented then
        text, color = "not talented", S.COLORS.UNTALENTED
    elseif not p.ctx.canAdd() then
        text, color = "Tracker full", UI.MUTED
    end
    t.state:SetText(text)
    t.state:SetTextColor(color[1], color[2], color[3])
    t:SetBackdropBorderColor(edge[1], edge[2], edge[3], 1)
    t:SetAlpha(s.other and S.OTHER_ALPHA or 1)
    t:Show()
end

-- Builds the pop-up on first use. ctx: add(spellID), has(spellID),
-- canAdd(), title() -> the tracker's name.
function S.Build(ctx)
    if S.popup then S.popup.ctx = ctx; return S.popup end
    local p = CreateFrame("Frame", S.NAME, UIParent, "BackdropTemplate")
    p:SetSize(S.WIDTH, S.HEIGHT)
    p:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    UI.StyleWindow(p)
    UI.Toplevel(p)
    UI.CloseOnEscape(S.NAME)
    p:SetMovable(true)
    p:EnableMouse(true)
    p:RegisterForDrag("LeftButton")
    p:SetScript("OnDragStart", p.StartMoving)
    p:SetScript("OnDragStop", p.StopMovingOrSizing)
    p:SetClampedToScreen(true)
    p:Hide()
    p.ctx = ctx
    p.offset = 0
    p.title = UI.At(UI.Text(p, "", "GameFontNormal"), p, 12, -9)
    p.close = UI.Button(p, 60, 20, "Close")
    p.close:SetPoint("TOPRIGHT", p, "TOPRIGHT", -6, -5)
    p.close:SetScript("OnClick", function() p:Hide() end)
    local line = p:CreateTexture(nil, "ARTWORK")
    UI.GradTex(line, 0.8, 0.8)
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", p, "TOPLEFT", 1, -30)
    line:SetPoint("TOPRIGHT", p, "TOPRIGHT", -1, -30)

    local lbl = UI.At(UI.Text(p, "Search", nil, UI.LABEL), p, 12, -44)
    p.search = UI.Edit(p, 220, function() return "" end, nil)
    p.search:SetPoint("LEFT", lbl, "RIGHT", 10, 0)
    p.search:HookScript("OnTextChanged", function() p.offset = 0; p:Refresh() end)
    p.count = UI.Text(p, "", nil, UI.MUTED)
    p.count:SetPoint("LEFT", p.search, "RIGHT", 12, 0)

    local areaW = S.WIDTH - 24 - 18
    p.cols = math.max(1, math.floor((areaW + S.GAP) / (S.TILE_W + S.GAP)))
    p.area = CreateFrame("Frame", nil, p)
    p.area:SetPoint("TOPLEFT", p, "TOPLEFT", 12, -70)
    p.area:SetSize(areaW, S.HEIGHT - 70 - 36)
    p.area:EnableMouseWheel(true)
    p.area:SetScript("OnMouseWheel", function(_, delta) p:Scroll(-(delta or 0)) end)
    p.up = UI.Button(p, 16, 16, "^")
    p.up:SetPoint("TOPRIGHT", p, "TOPRIGHT", -12, -70)
    p.up:SetScript("OnClick", function() p:Scroll(-1) end)
    UI.Tooltip(p.up, "Up", "Shows the lines above. The mouse wheel scrolls too.")
    p.down = UI.Button(p, 16, 16, "v")
    p.down:SetPoint("TOPRIGHT", p, "TOPRIGHT", -12, -(S.HEIGHT - 36 - 16))
    p.down:SetScript("OnClick", function() p:Scroll(1) end)
    UI.Tooltip(p.down, "Down", "Shows the lines below. The mouse wheel scrolls too.")
    p.foot = UI.At(UI.Text(p, "Click a spell to add it. Greyed spells belong to your other specs.", nil, UI.MUTED, S.WIDTH - 24), p, 12, -(S.HEIGHT - 24))
    p.tiles, p.heads, p.notes = {}, {}, {}

    function p:Scroll(step)
        self.offset = math.max(0, math.min(self.maxOffset or 0, self.offset + step))
        self:Draw()
    end

    function p:Refresh()
        self.title:SetText(UI.Grad("Add from spellbook: " .. (self.ctx.title() or "tracker")))
        local query = strtrim(self.search:GetText() or ""):lower()
        local sections = S.Filter(S.Sections(), query)
        self.lines = S.Lines(sections, self.cols)
        local found = 0
        for _, sec in ipairs(sections) do found = found + #sec.tiles end
        self.count:SetText(query ~= "" and (found == 1 and "1 found" or (found .. " found")) or "")
        local h, last, areaH = 0, #self.lines, self.area:GetHeight()
        for k = #self.lines, 1, -1 do
            h = h + S.LineHeight(self.lines[k])
            if h > areaH then break end
            last = k
        end
        self.maxOffset = math.max(0, last - 1)
        self.offset = math.min(self.offset, self.maxOffset)
        self:Draw()
    end

    function p:Draw()
        for _, f in ipairs(self.tiles) do f:Hide() end
        for _, f in ipairs(self.heads) do f:Hide() end
        for _, f in ipairs(self.notes) do f:Hide() end
        local nt, nh, nn, yy = 0, 0, 0, 0
        local areaH = self.area:GetHeight()
        self.shownTiles = {}
        for i = self.offset + 1, #(self.lines or {}) do
            local line = self.lines[i]
            local lh = S.LineHeight(line)
            if yy + lh > areaH + 0.5 then break end
            if line.kind == "HEAD" then
                nh = nh + 1
                local hd = self.heads[nh]
                if not hd then
                    hd = CreateFrame("Frame", nil, self.area)
                    hd:SetSize(self.area:GetWidth(), S.HEAD_H)
                    hd.title = hd:CreateFontString(nil, "OVERLAY", "GameFontNormal")
                    hd.title:SetPoint("BOTTOMLEFT", hd, "BOTTOMLEFT", 0, 5)
                    hd.sub = hd:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
                    hd.sub:SetPoint("LEFT", hd.title, "RIGHT", 8, 0)
                    hd.sub:SetTextColor(UI.MUTED[1], UI.MUTED[2], UI.MUTED[3])
                    hd.line = hd:CreateTexture(nil, "ARTWORK")
                    hd.line:SetColorTexture(UI.PANEL_BORDER[1], UI.PANEL_BORDER[2], UI.PANEL_BORDER[3], 1)
                    hd.line:SetPoint("BOTTOMLEFT", hd, "BOTTOMLEFT", 0, 2)
                    hd.line:SetPoint("BOTTOMRIGHT", hd, "BOTTOMRIGHT", 0, 2)
                    hd.line:SetHeight(1)
                    self.heads[nh] = hd
                end
                hd:SetPoint("TOPLEFT", self.area, "TOPLEFT", 0, -yy)
                hd.title:SetText(line.sec.title)
                local c = line.sec.kind == "SPEC" and { 0.5, 0.9, 0.93 } or line.sec.kind == "OTHER" and UI.MUTED or { 0.91, 0.91, 0.93 }
                hd.title:SetTextColor(c[1], c[2], c[3])
                hd.sub:SetText(line.sec.sub or "")
                hd:Show()
            elseif line.kind == "NOTE" then
                nn = nn + 1
                local note = self.notes[nn]
                if not note then
                    note = UI.Text(self.area, "", nil, UI.MUTED, self.area:GetWidth())
                    note:SetWordWrap(false)
                    self.notes[nn] = note
                end
                note:ClearAllPoints()
                note:SetPoint("TOPLEFT", self.area, "TOPLEFT", 0, -yy - 2)
                note:SetText(line.text)
                note:Show()
            else
                for j, s in ipairs(line.tiles) do
                    nt = nt + 1
                    local t = self.tiles[nt]
                    if not t then t = MakeTile(self); self.tiles[nt] = t end
                    t:ClearAllPoints()
                    t:SetPoint("TOPLEFT", self.area, "TOPLEFT", (j - 1) * (S.TILE_W + S.GAP), -yy)
                    ShowTile(self, t, s)
                    self.shownTiles[#self.shownTiles + 1] = t
                end
            end
            yy = yy + lh
        end
        self.up:SetEnabled(self.offset > 0)
        self.down:SetEnabled(self.offset < (self.maxOffset or 0))
        self.foot:SetText(self.ctx.canAdd() and "Click a spell to add it. Greyed spells belong to your other specs."
            or ("This tracker is full (%d icons). Remove one to add another."):format(CD.Tracker.MAX_ITEMS))
    end

    -- Returns the shown tile for a spell ID (tests).
    function p:TileFor(id, other)
        for _, t in ipairs(self.shownTiles or {}) do
            if t.spell and t.spell.spellID == id and ((t.spell.other ~= nil) == (other == true)) then return t end
        end
    end

    -- Opens with an empty search at the top.
    function p:Open()
        self.offset = 0
        self.search:SetText("")
        self:Refresh()
        self:Show()
    end

    S.popup = p
    return p
end
