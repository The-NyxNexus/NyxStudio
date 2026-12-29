-- NyxStudio/Modules/Resources/Gallery.lua
-- Last updated: December 24, 2026 2:42am Pacific
--
-- The gallery (December 20, 2026): every resource bar, or every Pip
-- Studio group, in the account's bar library (Library.lua), from every
-- character and class, as small live previews drawn by the bar's own
-- code. G:Open("bars") is Resource Bars' "Bar gallery...",
-- G:Open("pips") Pip Studio's "Group gallery...". Each one can:
--   Copy appearance  put it on the bar or group chosen on the tab (any
--              resource: only the look is copied), after asking
--   Add...     add it to this character, as it is (linked) or as a copy
--              of its own; only for a resource this class has
--   Delete     take it out of the library, after asking; only when no
--              character uses it
-- Eight show at a time, with Back and Next. "Only my class's resources"
-- narrows the list.

local ADDON_NAME, NS = ...
local AV = NS.AV
local UI = NS.UI
local AR = NS:Module("resources")

local G = {}
AR.Gallery = G

G.COLS, G.ROWS = 2, 4
G.PER_PAGE = G.COLS * G.ROWS
local W, H = 780, 600
local PAD = 14
local CELL_W, CELL_H, GAP = (W - PAD * 2 - 10) / 2, 118, 10
local PREV_W, PREV_H = CELL_W - 16, 52

G.offset = 0
G.onlyMine = false
G.kind = "bars"

-- Returns true when a library entry is a Pip Studio group.
local function IsPips(e)
    return type(e) == "table" and type(e.look) == "table" and e.look.pipStudio == true
end

-- The sample values a preview shows: most of the way full.
local function SampleValues(d)
    if AR.IsSegmented and AR.IsSegmented(d) then return 3, (d.resource == "RUNES") and 6 or 5 end
    if d.resource == "HEALTH" or d.resource == "STAGGER" then return 182400, 250000 end
    return 72, 100
end

-- Returns the entries to show: { { id, name, resource, by, usable } },
-- sorted by name.
function G.Entries()
    local lib = AR.Library.DB()
    local out = {}
    for lid, e in pairs(lib and lib.entries or {}) do
        if type(e) == "table" and type(e.look) == "table" and IsPips(e) == (G.kind == "pips") then
            local usable = AR.Library.ClassCanUse(e.resource)
            if usable or not G.onlyMine then
                out[#out + 1] = { id = lid, name = e.name or ("Bar " .. lid), resource = e.resource, usable = usable,
                    by = type(e.by) == "string" and AV.CharLabel(e.by) or nil }
            end
        end
    end
    table.sort(out, function(a, b) return a.name:lower() < b.name:lower() end)
    return out
end

-- Draws one preview: the entry's look at a sample value, shrunk to fit.
local function DrawPreview(cell, e)
    local look = AR.FillConfigDefaults(NS.UI.Copy(e.look))
    look.enabled = true
    look.anchorFrameName = nil
    -- A bar and a pip group draw differently, so each cell keeps one of
    -- each.
    local pips = look.pipStudio == true
    local key = pips and "pipBar" or "bar"
    if cell.bar and cell.bar ~= cell[key] then cell.bar.frame:Hide() end
    local bar = cell[key]
    if not bar then
        bar = AR.CreateBar("gallery", look, { parent = cell.host, noBadge = pips })
        cell[key] = bar
    end
    cell.bar = bar
    if pips then
        AR.Try("draw a gallery preview", function()
            local AP = NS:Module("pips")
            bar.config = look
            local n = (look.resource == "RUNES") and 6 or 5
            local _, w, h = AP.Spots(look, n)
            local set = AP.Settings(look)
            local pad = AP.BackingReach(set.backing)
            w, h = math.max(8, w + 2 * math.max(0, pad)), math.max(8, h + 2 * math.max(0, pad))
            if AP.BlizzardStyleFor(look) then w, h = w + set.size * 0.5, h * 1.6 end
            bar.frame:SetScale(math.max(0.05, math.min(1.5, (PREV_W - 8) / w, (PREV_H - 8) / h)))
            bar.currentValue, bar.maxValue = 3, n
            bar:ApplyAll()
            bar:UpdateValue(3, n)
        end)
        bar.frame:Show()
        return
    end
    AR.Try("draw a gallery preview", function()
        bar.config = look
        local w, h = math.max(1, look.width or 200), math.max(1, look.height or 22)
        local o = AV.BarBorderOutset and AV.BarBorderOutset(look) or 0
        o = math.max(o, NS:Module("pips").BackingReach(look.backing))
        local l, r, t, b = o, o, o, o
        if AR.BadgeReach then
            l, r, t, b = AR.BadgeReach(look)
            l, r, t, b = math.max(o, l), math.max(o, r), math.max(o, t), math.max(o, b)
        end
        bar.previewShift = { (l - r) / 2, (b - t) / 2 }
        local scale = math.min(2, (PREV_W - 4) / (w + l + r), (PREV_H - 4) / (h + t + b))
        bar.frame:SetScale(math.max(0.05, scale))
        bar.currentValue, bar.maxValue = SampleValues(look)
        bar:ApplyAll()
        bar:UpdateValue(SampleValues(look))
    end)
    bar.frame:Show()
end

-- Builds one cell of the grid.
local function BuildCell(f, i)
    local col, row = (i - 1) % G.COLS, math.floor((i - 1) / G.COLS)
    local cell = UI.At(UI.Panel(f, CELL_W, CELL_H), f, PAD + col * (CELL_W + GAP), -72 - row * (CELL_H + 8))
    cell.title = UI.At(UI.Text(cell, "", "GameFontNormal", nil, CELL_W - 16), cell, 8, -6)
    cell.title:SetWordWrap(false)
    cell.sub = UI.At(UI.Text(cell, "", nil, UI.MUTED, CELL_W - 16), cell, 8, -22)
    cell.sub:SetWordWrap(false)
    local host = CreateFrame("Frame", nil, cell)
    host:SetSize(PREV_W, PREV_H)
    host:SetPoint("TOPLEFT", cell, "TOPLEFT", 8, -36)
    pcall(host.SetClipsChildren, host, true)
    cell.host = host
    cell.copy = UI.Button(cell, 130, 20, "Copy appearance")
    cell.copy:SetPoint("BOTTOMLEFT", cell, "BOTTOMLEFT", 8, 6)
    cell.copy:SetScript("OnClick", function() G.AskCopy(cell.entryId) end)
    UI.Tooltip(cell.copy, "Copy appearance", "Puts this appearance on the bar or pip group you chose on the tab. Its resource and where it sits stay as they are. Asks first.")
    cell.add = UI.Button(cell, 90, 20, "Add...")
    cell.add:SetPoint("LEFT", cell.copy, "RIGHT", 6, 0)
    cell.add:SetScript("OnClick", function() G.Ask(cell.entryId) end)
    UI.Tooltip(cell.add, "Add", "Adds it to this character: as it is (a change to it then shows on every character using it), or as a copy of your own.")
    -- Delete: only for an entry no character uses (December 20, 2026).
    cell.del = UI.Button(cell, 70, 20, "Delete")
    cell.del:SetPoint("BOTTOMRIGHT", cell, "BOTTOMRIGHT", -8, 6)
    cell.del:SetScript("OnClick", function() G.AskDelete(cell.entryId) end)
    cell.del:SetScript("OnEnter", function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Delete from your library")
        GameTooltip:AddLine(G.DeleteNote(cell.entryId), 1, 1, 1, true)
        GameTooltip:Show()
    end)
    cell.del:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    return cell
end

function G:Build()
    local f = AV.UI.FlatWindow("NyxStudioBarGallery", W, H, "Gallery", { rightInset = 80 })
    f:SetFrameStrata("DIALOG")
    self.frame = f
    self.note = UI.At(UI.Text(f, "", nil, UI.MUTED, W - PAD * 2 - 190), f, PAD, -40)
    self.mine = UI.Check(f, "Only my class's resources", function() return G.onlyMine end, function(v)
        G.onlyMine = v and true or false
        G.offset = 0
        G:Refresh()
    end)
    self.mine:SetPoint("TOPRIGHT", f, "TOPRIGHT", -PAD - 170, -42)
    self.cells = {}
    for i = 1, G.PER_PAGE do self.cells[i] = BuildCell(f, i) end
    self.prev = UI.Button(f, 70, 22, "Back")
    self.prev:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", PAD, 10)
    self.prev:SetScript("OnClick", function() G.offset = math.max(0, G.offset - G.PER_PAGE); G:Refresh() end)
    self.next = UI.Button(f, 70, 22, "Next")
    self.next:SetPoint("LEFT", self.prev, "RIGHT", 6, 0)
    self.next:SetScript("OnClick", function() G.offset = G.offset + G.PER_PAGE; G:Refresh() end)
    self.page = UI.Text(f, "", nil, UI.MUTED)
    self.page:SetPoint("LEFT", self.next, "RIGHT", 10, 0)
    self.empty = UI.At(UI.Text(f, "", nil, UI.MUTED, W - PAD * 2), f, PAD, -80)
    f:HookScript("OnHide", function() for _, c in ipairs(G.cells) do if c.bar then c.bar.frame:Hide() end end end)
end

-- Redraws the page.
function G:Refresh()
    if not self.frame then return end
    local list = G.Entries()
    if G.offset >= #list then G.offset = math.max(0, #list - G.PER_PAGE) end
    local pips = G.kind == "pips"
    local AP = NS:Module("pips")
    local chosen = (pips and AP.Tab and AP.Tab.selectedId and AR.db and AR.db.bars[AP.Tab.selectedId] ~= nil)
        or (not pips and AR.Tab and AR.Tab.draft ~= nil)
    self.frame:SetTitle(pips and "Pip group gallery" or "Bar gallery")
    self.note:SetText(pips and "Every pip group made on any of your characters. Copy appearance puts its appearance on the group you chose; Add puts the group itself on this character."
        or "Every resource bar made on any of your characters. Copy appearance puts a bar's appearance on the bar you chose; Add puts the bar itself on this character.")
    self.empty:SetText(pips and "No pip groups in your library yet. Every pip group you make goes in it."
        or "No bars in your library yet. Every resource bar you make goes in it.")
    for i, cell in ipairs(self.cells) do
        local e = list[G.offset + i]
        cell.entryId = e and e.id or nil
        cell:SetShown(e ~= nil)
        if e then
            local entry = AR.Library.Get(e.id)
            cell.title:SetText(e.name)
            local res = AR.ResourceLabel and AR.ResourceLabel(e.resource) or tostring(e.resource)
            cell.sub:SetText(res .. (e.by and (", made by " .. e.by) or "") .. (e.usable and "" or ", not a resource your class has"))
            cell.copy:SetEnabled(chosen)
            cell.add:SetEnabled(e.usable)
            cell.del:SetEnabled(G.CanDelete(e.id))
            DrawPreview(cell, entry)
        elseif cell.bar then
            cell.bar.frame:Hide()
        end
    end
    self.empty:SetShown(#list == 0)
    local pages = math.max(1, math.ceil(#list / G.PER_PAGE))
    self.page:SetText(("Page %d of %d (%d %s)"):format(math.floor(G.offset / G.PER_PAGE) + 1, pages, #list, pips and "groups" or "bars"))
    self.prev:SetEnabled(G.offset > 0)
    self.next:SetEnabled(G.offset + G.PER_PAGE < #list)
end

-- Puts an entry's look on the bar chosen on the Resource Bars tab, or
-- the group chosen on Pip Studio.
function G.CopyLook(lid)
    local e = AR.Library.Get(lid)
    if not e then return false end
    if IsPips(e) then
        local AP = NS:Module("pips")
        local cfg = AP.Tab and AP.Tab.selectedId and AR.db and AR.db.bars[AP.Tab.selectedId]
        if not cfg then return false end
        for _, k in ipairs(AP.LOOK_FIELDS or {}) do
            if k ~= "strata" and e.look[k] ~= nil then cfg[k] = NS.UI.Copy(e.look[k]) end
        end
        AP.Settings(cfg)
        AP.Apply(cfg.id)
        if AP.Tab.RefreshEditor then AP.Tab:RefreshEditor() end
        if AP.Tab.RefreshList then AP.Tab:RefreshList() end
        NS.Print(("copied the appearance of %s onto %s."):format(e.name or "that group", cfg.name or "your group"))
        return true
    end
    local tab = AR.Tab
    if not (tab and tab.draft) then return false end
    tab:LoadLook(e.look)
    NS.Print(("copied the appearance of %s onto %s."):format(e.name or "that bar", tab.draft.name or "your bar"))
    return true
end

-- Asks, then copies: the bar or group loses the appearance it has, and a
-- shared one changes for other characters too (December 24, 2026).
function G.AskCopy(lid)
    local e = AR.Library.Get(lid)
    if not e then return end
    local AP = NS:Module("pips")
    local id
    if IsPips(e) then id = AP.Tab and AP.Tab.selectedId else id = AR.Tab and AR.Tab.selectedId end
    local cfg = id and AR.db and AR.db.bars[id]
    if not cfg then return end
    local others = AR.Library.OtherUsers(cfg.libraryId)
    AV.UI.Confirm("NYXSTUDIO_COPY_APPEARANCE", ("Put the appearance of \"%s\" on \"%s\"? The appearance it has now is replaced%s."):format(
        e.name or "", cfg.name or "", #others > 0 and (", on " .. AV.JoinNames(others) .. " too") or ""), "Copy it", function() G.CopyLook(lid) end)
end

-- Returns the names of the characters using an entry, this one
-- included, sorted.
local function Users(lid)
    local e = AR.Library.Get(lid)
    return AV.CharLabels(e and e.users)
end

-- Returns true when no character uses an entry, so it can be deleted.
function G.CanDelete(lid)
    return AR.Library.Get(lid) ~= nil and #Users(lid) == 0
end

-- The Delete button's tooltip: what deleting does, or who still uses it.
function G.DeleteNote(lid)
    local users = Users(lid)
    if #users == 0 then return "No character uses it. Deleting takes it out of the gallery for good." end
    return ("Used by %s. Delete it on %s first (Delete on the tab takes it off a character but keeps it here); then it can be deleted here."):format(
        AV.JoinNames(users), #users == 1 and "that character" or "those characters")
end

-- Asks, then deletes an entry no character uses.
function G.AskDelete(lid)
    local e = AR.Library.Get(lid)
    if not (e and G.CanDelete(lid)) then return end
    AV.UI.Confirm("NYXSTUDIO_DELETE_LIBRARY_ENTRY", ("Delete \"%s\" from your library? No character uses it; this can't be undone."):format(e.name or ""),
        "Delete", function()
            AR.Library.Delete(lid)
            G:Refresh()
        end)
end

-- Asks whether to add an entry as it is or as a copy (Resource Bars' or
-- Pip Studio's question).
function G.Ask(lid)
    if AR.Tab and AR.Tab.AskLibraryBar then AR.Tab:AskLibraryBar(lid) end
end

-- Opens the gallery of resource bars ("bars", the default) or pip groups
-- ("pips"), built the first time.
function G:Open(kind)
    kind = kind == "pips" and "pips" or "bars"
    if kind ~= G.kind then G.offset = 0 end
    G.kind = kind
    if not self.frame then self:Build() end
    self.frame:Show()
    self:Refresh()
end


--------------------------------------------------------------------------
-- New resource bar (December 24, 2026, UI revamp)
-- + New on Resource Bars: use a bar you've made, start from a copy of one,
-- or start fresh. Only bars and resources this character's class can use.
-- The same window for + New on Pip Studio (N:Open("pips")).
--------------------------------------------------------------------------

local N = {}
AR.NewWindow = N
N.COLS, N.ROWS = 3, 2
local NW, NH = 800, 500
local N_CELL_W, N_CELL_H = math.floor((NW - PAD * 2 - 20) / 3), 104

-- Returns what is offered: every library bar, or pip group, for a
-- resource this class has, sorted by name.
function N.Entries()
    local out = {}
    for _, e in ipairs(AR.Library.Choices()) do
        if IsPips(AR.Library.Get(e.id)) == (N.kind == "pips") then out[#out + 1] = e end
    end
    -- The ones this character has already come last.
    table.sort(out, function(a, b)
        if a.inUse ~= b.inUse then return not a.inUse end
        return a.name:lower() < b.name:lower()
    end)
    return out
end

function N:Build()
    local f = AV.UI.FlatWindow("NyxStudioNewBar", NW, NH, "New resource bar", { rightInset = 80 })
    f:SetFrameStrata("DIALOG")
    self.frame = f
    self.sub = UI.Text(f, "", nil, UI.MUTED)
    self.sub:SetPoint("LEFT", f.titleText, "RIGHT", 10, 0)

    UI.Section(f, "Use one you've made", PAD, -42, NW - PAD * 2)
    self.empty = UI.At(UI.Text(f, "Nothing here yet. Everything you make, on any character, is offered here to the others that can use it.", nil, UI.MUTED, NW - PAD * 2), f, PAD, -72)
    self.cells = {}
    for i = 1, N.COLS * N.ROWS do
        local col, row = (i - 1) % N.COLS, math.floor((i - 1) / N.COLS)
        local c = UI.At(CreateFrame("Button", nil, f, "BackdropTemplate"), f, PAD + col * (N_CELL_W + 10), -68 - row * (N_CELL_H + 8))
        c:SetSize(N_CELL_W, N_CELL_H)
        c.host = CreateFrame("Frame", nil, c)
        c.host:SetSize(N_CELL_W - 16, 50)
        c.host:SetPoint("TOPLEFT", c, "TOPLEFT", 8, -8)
        pcall(c.host.SetClipsChildren, c.host, true)
        c.title = UI.At(UI.Text(c, "", "GameFontHighlight", nil, N_CELL_W - 16), c, 8, -64)
        c.title:SetWordWrap(false)
        c.sub = UI.At(UI.Text(c, "", nil, UI.MUTED, N_CELL_W - 16), c, 8, -82)
        c.sub:SetWordWrap(false)
        c:SetScript("OnClick", function() N.picked = c.entryId; N:Refresh() end)
        self.cells[i] = c
    end
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel", function(_, delta) N.offset = N.offset - (delta or 0) * N.COLS; N:Refresh() end)
    self.more = UI.Text(f, "", nil, UI.MUTED)
    self.more:SetPoint("TOPRIGHT", f, "TOPRIGHT", -PAD, -42)

    -- The two ways to use the one picked.
    local y, w = -294, math.floor((NW - PAD * 2 - 10) / 2)
    local same = UI.At(UI.Panel(f, w, 86), f, PAD, y)
    self.sameTitle = UI.At(UI.Text(same, "", "GameFontHighlight"), same, 12, -10)
    UI.At(UI.Text(same, "A change on one character shows on all of them.", nil, UI.MUTED, w - 24), same, 12, -30)
    self.use = UI.At(UI.Button(same, 220, 22, "Use it", true), same, 12, -54)
    self.use:SetScript("OnClick", function() N:Take(false) end)
    local copy = UI.At(UI.Panel(f, w, 86), f, PAD + w + 10, y)
    UI.At(UI.Text(copy, "Start from a copy", "GameFontHighlight"), copy, 12, -10)
    UI.At(UI.Text(copy, "Yours to change. The first one stays as it is.", nil, UI.MUTED, w - 24), copy, 12, -30)
    self.nameBox = UI.At(UI.Edit(copy, 220, function() return N.copyName or "" end, function(t) N.copyName = t end), copy, 12, -55)
    self.copy = UI.Button(copy, 110, 22, "Make the copy")
    self.copy:SetPoint("LEFT", self.nameBox, "RIGHT", 10, 0)
    self.copy:SetScript("OnClick", function() N:Take(true) end)
    self.same, self.copyBox = same, copy

    UI.Section(f, "Or start fresh", PAD, -396, NW - PAD * 2)
    self.fresh = {}
    self.guide = UI.Button(f, 150, 24, "Guided setup")
    self.guide:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", PAD, 12)
    self.guide:SetScript("OnClick", function() f:Hide(); NS:Module("pips").Guide:Open({ step = "style" }) end)
    UI.Tooltip(self.guide, "Guided setup", "Walks you through it: the style, the art and the shape, with samples drawn for your character.")
    self.cancel = UI.Button(f, 90, 24, "Cancel")
    self.cancel:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -PAD, 12)
    self.cancel:SetScript("OnClick", function() f:Hide() end)
    f:HookScript("OnHide", function() for _, c in ipairs(N.cells) do if c.bar then c.bar.frame:Hide() end end end)
end

-- Adds the bar picked: as it is, or as a copy under the name in the box.
function N:Take(copy)
    local lid = self.picked
    if not (lid and AR.Library.Get(lid)) then return end
    local name = copy and tostring(self.nameBox:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "") or nil
    self.frame:Hide()
    AR.Tab:AddLibraryBar(lid, copy, name ~= "" and name or nil)
end

-- Makes a new bar for a resource.
function N:Fresh(resource)
    self.frame:Hide()
    if N.kind == "pips" then NS:Module("pips").Tab:MakeGroup(resource) else AR.Tab:NewBar(resource) end
end

function N:Refresh()
    local list = N.Entries()
    local per = N.COLS * N.ROWS
    N.offset = math.max(0, math.min(N.offset, (math.ceil(#list / N.COLS) - N.ROWS) * N.COLS))
    local found, here = false, false
    for _, e in ipairs(list) do if e.id == N.picked then found = true end end
    if not found then N.picked = nil end
    if N.picked == nil and list[1] then N.picked = list[1].id; N.named = nil end
    for i, c in ipairs(self.cells) do
        local e = list[N.offset + i]
        c.entryId = e and e.id or nil
        c:SetShown(e ~= nil)
        if e then
            c.title:SetText(e.name)
            local users = AV.CharLabels(AR.Library.Get(e.id).users)
            local res = AR.ResourceLabel(e.resource)
            c.sub:SetText(res .. (#users > 0 and ("  " .. AV.JoinNames(users)) or ", not in use"))
            local on = e.id == N.picked
            UI.Flat(c, on and UI.SELECTED_BG or UI.PANEL_BG, on and UI.SELECTED_BORDER or UI.PANEL_BORDER)
            DrawPreview(c, AR.Library.Get(e.id))
        elseif c.bar then
            c.bar.frame:Hide()
        end
    end
    self.empty:SetShown(#list == 0)
    local pips = N.kind == "pips"
    self.more:SetText(#list > per and ("%d of your %s. Scroll for more."):format(#list, pips and "pip groups" or "bars") or "")
    local e = N.picked and AR.Library.Get(N.picked)
    for _, x in ipairs(list) do if x.id == N.picked then here = x.inUse end end
    self.same:SetAlpha(e and 1 or UI.DISABLED_ALPHA)
    self.copyBox:SetAlpha(e and 1 or UI.DISABLED_ALPHA)
    self.use:SetEnabled(e ~= nil and not here)
    self.use:SetText(here and "Already on this character" or "Use it")
    self.copy:SetEnabled(e ~= nil)
    if e and N.named ~= N.picked then
        N.named = N.picked
        N.copyName = AR.Library.CopyName(e.look)
        self.nameBox:Refresh()
    end
    -- One button per resource the class has.
    local x = PAD
    local keys = pips and NS:Module("pips").PipResources() or AR.BarMenuResources()
    for i, key in ipairs(keys) do
        local b = self.fresh[i]
        if not b then
            b = UI.Button(self.frame, 90, 22, "")
            b:SetScript("OnClick", function(btn) N:Fresh(btn.resource) end)
            self.fresh[i] = b
        end
        b.resource = key
        b:SetText(AR.ResourceLabel(key))
        local fs = b:GetFontString()
        local w = math.max(70, math.ceil((fs and fs:GetStringWidth() or 60) + 24))
        b:SetWidth(w)
        b:ClearAllPoints()
        UI.At(b, self.frame, x, -422)
        b:Show()
        x = x + w + 6
    end
    for i = #keys + 1, #self.fresh do self.fresh[i]:Hide() end
end

function N:Open(kind)
    if not self.frame then self:Build() end
    N.kind = kind == "pips" and "pips" or "bars"
    local pips = N.kind == "pips"
    self.frame:SetTitle(pips and "New pip group" or "New resource bar")
    self.sameTitle:SetText(pips and "Use the same group" or "Use the same bar")
    self.guide:SetShown(pips)
    N.offset, N.picked, N.named = 0, nil, nil
    self.sub:SetText("for " .. AV.MyLabel())
    self.frame:Show()
    self:Refresh()
end
