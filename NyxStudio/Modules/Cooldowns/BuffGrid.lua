-- NyxStudio/Modules/Cooldowns/BuffGrid.lua
-- Last updated: December 24, 2026 1:17am Pacific
--
-- All buffs, on Buffs: every buff of the class as a grid of tiles, in the
-- order of the game's spellbook. First the buffs every spec of the class
-- shares, then this spec's (untalented ones too), then the other specs',
-- greyed and only to look at. Each tile shows the buff's icon and name,
-- where it shows now, and one choice (UI revamp, December 24, 2026): Game
-- (the game's own display), Icon (a menu: which of your icon rows) or Bar
-- (a NyxStudio bar). A click on the icon opens the buff's bar or icon for
-- editing; pointing at it shows the game's tooltip for the buff.
--
-- The game only lists the buffs of the spec in use, so the other specs'
-- buffs come from Nyx's own record of each spec when it was last in use:
-- NyxStudioCooldownsDB.specBuffs[classFile][specID] = { name, at, list =
-- { { id, spellID, name, icon } } }. A spec not used since NyxStudio 1.1.0
-- has no record yet; its heading says to switch to it once. Which buffs
-- every spec shares is worked out from these records: the cooldown IDs
-- found in this spec and in every other spec recorded (cooldown IDs shared
-- by specs were seen in the saved layouts on the PTR, December 16, 2026).
--
-- The grid shows a few lines at a time: the mouse wheel and the arrows
-- move it a line (a heading or a row of tiles) at a time.

local ADDON_NAME, NS = ...
local UI = NS.UI
local CD = NS:Module("cooldowns")

local G = {}
CD.BuffGrid = G

G.TILE_W, G.TILE_H, G.GAP = 172, 96, 8
G.HEAD_H, G.NOTE_H = 22, 18
G.OTHER_ALPHA = 0.4

--------------------------------------------------------------------------
-- The data
--------------------------------------------------------------------------

-- Returns the player's class file name and display name.
function G.PlayerClass()
    if type(UnitClass) ~= "function" then return "UNKNOWN", "Your class" end
    local name, file = UnitClass("player")
    return file or "UNKNOWN", name or "Your class"
end

-- Returns { { index, id, name } } for the class's specs, and the index of
-- the spec in use.
function G.Specs()
    local out = {}
    local n = type(GetNumSpecializations) == "function" and GetNumSpecializations() or 0
    for i = 1, n do
        local id, name = nil, nil
        if type(GetSpecializationInfo) == "function" then id, name = GetSpecializationInfo(i) end
        out[#out + 1] = { index = i, id = id or i, name = name or ("Spec " .. i) }
    end
    local cur = type(GetSpecialization) == "function" and GetSpecialization() or nil
    return out, cur
end

-- Returns the saved record table for the class: { [specID] = record }.
function G.ClassRecords()
    if not CD.db then return {} end
    CD.db.specBuffs = CD.db.specBuffs or {}
    local file = G.PlayerClass()
    CD.db.specBuffs[file] = CD.db.specBuffs[file] or {}
    return CD.db.specBuffs[file]
end

-- Saves this spec's buff list (from BB.GetBuffStatus(true)) as its record.
function G.Remember(spec, list)
    if not (spec and type(list) == "table" and #list > 0) then return end
    local rec = { name = spec.name, at = type(time) == "function" and time() or 0, list = {} }
    for _, b in ipairs(list) do
        rec.list[#rec.list + 1] = { id = b.cooldownID, spellID = b.spellID, name = b.name, icon = b.icon }
    end
    G.ClassRecords()[spec.id] = rec
end

-- Returns the sections to draw:
-- { { kind = "CLASS" | "SPEC" | "OTHER", title, sub, tiles = { b }, note } }.
-- b is a BB.GetBuffStatus entry (current spec) or a record entry (other).
function G.Sections()
    local BB = CD.BuffBars
    local list = BB and BB.GetBuffStatus and BB.GetBuffStatus(true) or {}
    local specs, cur = G.Specs()
    local curSpec
    for _, s in ipairs(specs) do if s.index == cur then curSpec = s end end
    if curSpec then G.Remember(curSpec, list) end
    local records = G.ClassRecords()
    -- Shared: in this spec and in every other spec with a record.
    local others = 0
    local counts = {}
    for _, s in ipairs(specs) do
        local rec = records[s.id]
        if s ~= curSpec and rec then
            others = others + 1
            local seen = {}
            for _, e in ipairs(rec.list or {}) do
                if e.id and not seen[e.id] then seen[e.id] = true; counts[e.id] = (counts[e.id] or 0) + 1 end
            end
        end
    end
    local shared = {}
    if others > 0 then
        for _, b in ipairs(list) do
            if counts[b.cooldownID] == others then shared[b.cooldownID] = true end
        end
    end
    local _, className = G.PlayerClass()
    local out = {}
    local classTiles, specTiles = {}, {}
    for _, b in ipairs(list) do
        if shared[b.cooldownID] then classTiles[#classTiles + 1] = b else specTiles[#specTiles + 1] = b end
    end
    local missing = 0
    for _, s in ipairs(specs) do if s ~= curSpec and not records[s.id] then missing = missing + 1 end end
    out[#out + 1] = { kind = "CLASS", title = className, sub = "shared by every spec", tiles = classTiles,
        note = (others == 0 and #specs > 1) and "Switch to your other specs once to sort out which buffs they all share." or nil }
    out[#out + 1] = { kind = "SPEC", title = curSpec and curSpec.name or "This spec", sub = "your spec, talented or not", tiles = specTiles,
        note = #list == 0 and "No Cooldown Manager buffs found for this spec. Is the game's Cooldown Manager on (Esc > Options > Gameplay Enhancements)?" or nil }
    for _, s in ipairs(specs) do
        if s ~= curSpec then
            local rec = records[s.id]
            local tiles = {}
            for _, e in ipairs(rec and rec.list or {}) do
                if not shared[e.id] then
                    tiles[#tiles + 1] = { cooldownID = e.id, spellID = e.spellID, name = e.name, icon = e.icon, other = s.name }
                end
            end
            out[#out + 1] = { kind = "OTHER", title = s.name, sub = "another spec: switch to it to change these", tiles = tiles,
                note = not rec and ("Switch to " .. s.name .. " once to fill this in.") or nil }
        end
    end
    return out
end

-- Turns the sections into lines for the grid: headings, notes and rows
-- of at most cols tiles.
function G.Lines(sections, cols)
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

-- Returns the height a line takes.
function G.LineHeight(line)
    if line.kind == "HEAD" then return G.HEAD_H end
    if line.kind == "NOTE" then return G.NOTE_H end
    return G.TILE_H + G.GAP
end

--------------------------------------------------------------------------
-- The tiles
--------------------------------------------------------------------------

-- Colors of a tile's edge and its "where" line.
G.COLORS = {
    SELECTED = { 0.5, 0.9, 0.93 },
    BAR = { 0.35, 0.9, 0.5 },
    ICON = { 0.2, 0.75, 0.8 },
    NONE = { 0.23, 0.23, 0.25 },
    UNTALENTED = { 0.85, 0.64, 0.25 },
}

-- Describes a tile: { edge, where, whereColor, iconOn, barOn, made,
-- tracker, choice }. trackerName: the row the buff shows in as an icon, or
-- nil. choice: "GAME", "ICON" or "BAR".
function G.TileState(b, selectedID, trackerName)
    local BB = CD.BuffBars
    local made = not b.other and BB and BB.IsMade and BB.IsMade(b.cooldownID) or false
    local st = { made = made, iconOn = b.place == "ICON", barOn = made, choice = made and "BAR" or trackerName and "ICON" or "GAME" }
    if b.other then
        st.edge, st.where, st.whereColor = G.COLORS.NONE, b.other .. " only", UI.MUTED
    elseif made then
        st.edge, st.where, st.whereColor = G.COLORS.BAR, "your bar", G.COLORS.BAR
    elseif b.place == "BAR" then
        st.edge, st.where, st.whereColor = G.COLORS.NONE, "game bar", UI.LABEL
    elseif trackerName then
        st.edge, st.where, st.whereColor, st.tracker = G.COLORS.ICON, "in " .. trackerName, { 0.5, 0.85, 0.88 }, trackerName
        st.iconOn = true
    elseif b.place == "ICON" then
        st.edge, st.where, st.whereColor = G.COLORS.NONE, "game icon", UI.LABEL
    else
        st.edge, st.where, st.whereColor = G.COLORS.NONE, "not shown", UI.MUTED
    end
    if b.untalented and not b.other then
        st.where, st.whereColor = "not talented", G.COLORS.UNTALENTED
    end
    if selectedID and b.cooldownID == selectedID and not b.other then st.edge = G.COLORS.SELECTED end
    return st
end

-- Builds one tile frame.
local function MakeTile(grid)
    local t = CreateFrame("Frame", nil, grid.area, "BackdropTemplate")
    t:SetSize(G.TILE_W, G.TILE_H)
    UI.Flat(t, UI.BUTTON_BG, UI.BUTTON_BORDER)
    t.iconHost = CreateFrame("Button", nil, t)
    t.iconHost:SetSize(40, 40)
    t.iconHost:SetPoint("TOPLEFT", t, "TOPLEFT", 10, -10)
    t.icon = t.iconHost:CreateTexture(nil, "ARTWORK")
    t.icon:SetAllPoints()
    t.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    t.iconHost:SetScript("OnEnter", function(self)
        local b = t.buff
        if b and b.spellID and CD.Tracker.ShowEntryTooltip then CD.Tracker.ShowEntryTooltip(self, { spellID = b.spellID }) end
        if b and not b.other and t.state and t.state.choice ~= "GAME" and GameTooltip then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Click to edit its " .. (t.state.made and "bar" or "icon") .. ".", 0.6, 0.85, 1, true)
            GameTooltip:Show()
        end
    end)
    t.iconHost:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    t.iconHost:SetScript("OnClick", function()
        local b = t.buff
        if not b or b.other then return end
        if t.state.made then grid.ctx.openBar(b.cooldownID)
        elseif t.state.tracker then grid.ctx.openIcon(b.cooldownID) end
    end)
    t.name = t:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    t.name:SetPoint("TOPLEFT", t.iconHost, "TOPRIGHT", 8, -4)
    t.name:SetWidth(G.TILE_W - 66)
    t.name:SetJustifyH("LEFT")
    t.name:SetWordWrap(false)
    t.where = t:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    t.where:SetPoint("TOPLEFT", t.name, "BOTTOMLEFT", 0, -5)
    t.where:SetWidth(G.TILE_W - 66)
    t.where:SetJustifyH("LEFT")
    t.where:SetWordWrap(false)
    -- One choice of three. Icon is a menu: which row.
    local bw = math.floor((G.TILE_W - 26) / 3)
    t.gameBtn = UI.Button(t, bw, 20, "Game")
    t.gameBtn:SetPoint("BOTTOMLEFT", t, "BOTTOMLEFT", 10, 10)
    t.gameBtn:SetScript("OnClick", function() if t.buff and t.state.choice ~= "GAME" then grid.ctx.toGame(t.buff) end end)
    UI.Tooltip(t.gameBtn, "Game", "Leaves this buff to the game: its own buff icons or bars, as set in the game's Cooldown Settings. Your icon or bar for it is removed.")
    t.iconBtn = UI.Dropdown(t, bw + 6, function() return grid.ctx.showInChoices and grid.ctx.showInChoices(t.buff) or {} end,
        function() return nil end,
        function(v) if t.buff then grid.ctx.showIn(t.buff, v) end end, { menuWidth = 200, maxRows = 16 })
    t.iconBtn:SetPoint("LEFT", t.gameBtn, "RIGHT", 0, 0)
    t.iconBtn.text:ClearAllPoints()
    t.iconBtn.text:SetPoint("LEFT", t.iconBtn, "LEFT", 6, 0)
    function t.iconBtn:Refresh() self.text:SetText("Icon") end
    t.iconBtn:Refresh()
    UI.Tooltip(t.iconBtn, "Icon", "Shows this buff as an icon in one of your rows, where it takes the row's icon size and edge. Pick the row, or make a new one. The game needs the buff in its Cooldown Settings: that is applied at the next reload. Not in combat.")
    t.barBtn = UI.Button(t, bw, 20, "Bar")
    t.barBtn:SetPoint("LEFT", t.iconBtn, "RIGHT", 0, 0)
    t.barBtn:SetScript("OnClick", function() if t.buff and t.state.choice ~= "BAR" then grid.ctx.toBar(t.buff.cooldownID) end end)
    UI.Tooltip(t.barBtn, "Bar", "Gives this buff a NyxStudio bar. It goes on the game's Tracked Bars first if it isn't there (applied at the next reload). An icon for it is removed.")
    return t
end

-- Draws a buff on a tile.
local function ShowTile(grid, t, b)
    t.buff = b
    local trackerName = not b.other and grid.ctx.trackerOf and grid.ctx.trackerOf(b.cooldownID) or nil
    local st = G.TileState(b, grid.ctx.selected and grid.ctx.selected(), trackerName)
    t.state = st
    t.name:SetText(b.name or "")
    t.icon:SetTexture(b.icon or 134400)
    t.icon:SetDesaturated(b.other ~= nil)
    t.where:SetText(st.where)
    t.where:SetTextColor(st.whereColor[1], st.whereColor[2], st.whereColor[3])
    t:SetBackdropBorderColor(st.edge[1], st.edge[2], st.edge[3], 1)
    t:SetAlpha(b.other and G.OTHER_ALPHA or 1)
    local live = not b.other
    t.gameBtn:SetSelected(live and st.choice == "GAME")
    t.barBtn:SetSelected(live and st.choice == "BAR")
    local on = live and st.choice == "ICON"
    UI.Flat(t.iconBtn, on and UI.SELECTED_BG or UI.BUTTON_BG, on and UI.SELECTED_BORDER or UI.BUTTON_BORDER)
    t.iconBtn.selected = on
    for _, x in ipairs({ t.gameBtn, t.iconBtn, t.barBtn }) do x:SetEnabled(live) end
    t:Show()
end

--------------------------------------------------------------------------
-- The grid
--------------------------------------------------------------------------

-- Builds the grid in parent at x, y (top left), width by height. ctx:
--   toGame(b), toBar(id), openBar(id), openIcon(id), selected() ->
--   cooldown ID, showIn(b, v), showInChoices(b), trackerOf(id) -> the
--   row's name or nil.
-- Returns the grid; grid:Refresh() redraws it.
function G.Build(parent, x, y, width, height, ctx)
    local grid = CreateFrame("Frame", nil, parent)
    grid:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    grid:SetSize(width, height)
    grid.ctx = ctx
    grid.offset = 0
    grid.cols = math.max(1, math.floor((width - 18 + G.GAP) / (G.TILE_W + G.GAP)))
    grid.area = CreateFrame("Frame", nil, grid)
    grid.area:SetPoint("TOPLEFT", grid, "TOPLEFT", 0, 0)
    grid.area:SetSize(width - 18, height)
    grid.area:EnableMouseWheel(true)
    grid.area:SetScript("OnMouseWheel", function(_, delta) grid:Scroll(-(delta or 0)) end)
    grid.up = UI.Button(grid, 16, 16, "^")
    grid.up:SetPoint("TOPRIGHT", grid, "TOPRIGHT", 0, 0)
    grid.up:SetScript("OnClick", function() grid:Scroll(-1) end)
    UI.Tooltip(grid.up, "Up", "Shows the lines above. The mouse wheel scrolls too.")
    grid.down = UI.Button(grid, 16, 16, "v")
    grid.down:SetPoint("TOPRIGHT", grid, "TOPRIGHT", 0, -(height - 16))
    grid.down:SetScript("OnClick", function() grid:Scroll(1) end)
    UI.Tooltip(grid.down, "Down", "Shows the lines below. The mouse wheel scrolls too.")
    grid.tiles, grid.heads, grid.notes = {}, {}, {}

    function grid:Scroll(step)
        self.offset = math.max(0, math.min(self.maxOffset or 0, self.offset + step))
        self:Draw()
    end

    -- Reads the buffs again and redraws.
    function grid:Refresh()
        self.lines = G.Lines(G.Sections(), self.cols)
        -- The furthest it scrolls: the last lines just fill the area.
        local h, last = 0, #self.lines
        local areaH = self.area:GetHeight()
        local k = #self.lines
        while k >= 1 do
            h = h + G.LineHeight(self.lines[k])
            if h > areaH then break end
            last = k
            k = k - 1
        end
        self.maxOffset = math.max(0, last - 1)
        self.offset = math.min(self.offset, self.maxOffset)
        self:Draw()
    end

    -- Draws the lines from the offset down, as many as fit.
    function grid:Draw()
        for _, f in ipairs(self.tiles) do f:Hide() end
        for _, f in ipairs(self.heads) do f:Hide() end
        for _, f in ipairs(self.notes) do f:Hide() end
        local nt, nh, nn = 0, 0, 0
        local yy = 0
        local areaH = self.area:GetHeight()
        self.shownTiles = {}
        for i = self.offset + 1, #(self.lines or {}) do
            local line = self.lines[i]
            local lh = G.LineHeight(line)
            if yy + lh > areaH + 0.5 then break end
            if line.kind == "HEAD" then
                nh = nh + 1
                local hd = self.heads[nh]
                if not hd then
                    hd = CreateFrame("Frame", nil, self.area)
                    hd:SetSize(self.area:GetWidth(), G.HEAD_H)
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
                for j, b in ipairs(line.tiles) do
                    nt = nt + 1
                    local t = self.tiles[nt]
                    if not t then
                        t = MakeTile(self)
                        self.tiles[nt] = t
                    end
                    t:ClearAllPoints()
                    t:SetPoint("TOPLEFT", self.area, "TOPLEFT", (j - 1) * (G.TILE_W + G.GAP), -yy)
                    ShowTile(self, t, b)
                    self.shownTiles[#self.shownTiles + 1] = t
                end
            end
            yy = yy + lh
        end
        self.up:SetEnabled(self.offset > 0)
        self.down:SetEnabled(self.offset < (self.maxOffset or 0))
    end

    -- Returns the shown tile for a cooldown ID, or nil (tests).
    function grid:TileFor(id)
        for _, t in ipairs(self.shownTiles or {}) do
            if t.buff and t.buff.cooldownID == id and not t.buff.other then return t end
        end
    end

    return grid
end
