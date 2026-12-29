-- NyxStudio/Shared/Panels.lua
-- Last updated: December 24, 2026 3:26am Pacific
--
-- The standard setting panels every tool's sub-tabs are built from, so a
-- setting looks, reads and sits the same in every tool:
--   AV.BuildSizePosition   Size & Position: width, height, Lock the ratio,
--                          Attached to, the two points, nudges, Layer
--   AV.BuildIconRing       Icon & Ring: the icon, its ring, border and
--                          ring glow, each with its own color
--   AV.BuildTextSpark      Text & Spark: which text shows, its font, size
--                          and color, and the spark
-- (Visibility is in ShowWhen.lua.) A tool hands a panel the settings it
-- edits (opts.getCfg), what to run after a change (opts.changed) and,
-- where its saved names differ, which saved key each row uses
-- (opts.keys). A row is built only when the tool gives it a key, so a
-- tool leaves out what it doesn't have. Moving a control into a panel
-- never changes the key it saves to.
--
-- Every panel is a stack (AV.PanelStack): sections and rows laid out top
-- to bottom, a row hidden by its showIf leaving no gap. panel:Refresh()
-- redraws every control and lays the rows out again.

local ADDON_NAME, NS = ...
NS.AV = NS.AV or {}
local AV = NS.AV

local LABEL_W = 130
local ROW_H = 26

--------------------------------------------------------------------------
-- Stack
-- AV.PanelStack(parent, x, y, width, labelW) returns a frame with:
--   :Section(text)                     a gold heading with a rule
--   :Row(label, control, opts)         a gray label and the control;
--                                      opts.h (height), opts.showIf(),
--                                      opts.beside (a second control placed
--                                      to the right of it), opts.tip,
--                                      opts.full (the control starts at the
--                                      left edge, for a wide row)
--   :Line(control, opts)               a control at the control column
--                                      with no label (a check, a button)
--   :Note(text, opts)                  a gray wrapped note; opts.color,
--                                      opts.lines (default 2)
--   :Refresh()                         redraws and lays out again
-- Every row record keeps its parts, so tests and tools can reach them.
--------------------------------------------------------------------------

function AV.PanelStack(parent, x, y, width, labelW)
    local UI = NS.UI
    local st = CreateFrame("Frame", nil, parent)
    st:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    st:SetSize(width, 10)
    st.items, st.controls = {}, {}
    st.labelW = labelW or LABEL_W
    st.width = width

    -- Items added between st:Fold and st:EndFold show only while it is
    -- open. What is open is kept for the account, by key.
    local fold
    local function Folds()
        local db = NS:GetDB()
        db.openFolds = type(db.openFolds) == "table" and db.openFolds or {}
        return db.openFolds
    end

    local function Add(item)
        item.fold = fold
        st.items[#st.items + 1] = item
        return item
    end

    function st:Section(text, opts)
        opts = opts or {}
        local fs = UI.Section(self, text, 0, 0, self.width)
        return Add({ kind = "section", fs = fs, rule = fs.rule, h = 28, showIf = opts.showIf, gap = #self.items > 0 and 8 or 0 })
    end

    function st:Row(label, control, opts)
        opts = opts or {}
        local fs = label and UI.Text(self, label, nil, UI.LABEL, self.labelW - 6) or nil
        if fs then fs:SetWordWrap(false) end
        if opts.tip and label then UI.Tooltip(control, label, opts.tip) end
        -- Only controls with their own Refresh are redrawn (asking a plain
        -- frame for one would fail in the game).
        if rawget(control, "Refresh") then self.controls[#self.controls + 1] = control end
        if opts.beside and rawget(opts.beside, "Refresh") then self.controls[#self.controls + 1] = opts.beside end
        return Add({ kind = "row", label = fs, control = control, beside = opts.beside, besideGap = opts.besideGap or 12,
            h = opts.h or ROW_H, showIf = opts.showIf, enableIf = opts.enableIf, key = opts.key, full = opts.full })
    end

    function st:Line(control, opts)
        return self:Row(nil, control, opts)
    end

    function st:Note(text, opts)
        opts = opts or {}
        local fs = UI.Text(self, text, nil, opts.color or UI.MUTED, self.width - self.labelW)
        return Add({ kind = "note", fs = fs, h = 14 * (opts.lines or 2) + 6, showIf = opts.showIf, full = opts.full })
    end

    -- A gold line, "+ More", that opens what is added after it. key names
    -- it; opts.showIf as for a row.
    function st:Fold(text, key, opts)
        local b = CreateFrame("Button", nil, self)
        b:SetSize(self.width, 18)
        b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        b.text:SetPoint("LEFT", b, "LEFT", 0, 0)
        function b:Refresh() self.text:SetText((Folds()[key] and "- " or "+ ") .. text) end
        b:SetScript("OnClick", function()
            Folds()[key] = not Folds()[key] or nil
            if st.onFold then st.onFold() end
            st:Refresh()
        end)
        b:SetScript("OnEnter", function(self) self.text:SetTextColor(1, 1, 1) end)
        b:SetScript("OnLeave", function(self) self.text:SetTextColor(1, 0.82, 0) end)
        fold = nil
        self:Row(nil, b, { full = true, h = 26, showIf = opts and opts.showIf })
        fold = key
        self.folds = self.folds or {}
        self.folds[key] = b
        return b
    end
    function st:EndFold() fold = nil end

    -- Returns true when an item shows now.
    local function Shown(item)
        if item.fold and not Folds()[item.fold] then return false end
        if item.showIf == nil then return true end
        local ok, v = pcall(item.showIf)
        return ok and v and true or false
    end

    function st:Refresh()
        local rowY = 0
        for _, item in ipairs(self.items) do
            local on = Shown(item)
            if item.kind == "section" then
                item.fs:SetShown(on)
                item.rule:SetShown(on)
                if on then
                    rowY = rowY - item.gap
                    item.fs:ClearAllPoints()
                    item.fs:SetPoint("TOPLEFT", self, "TOPLEFT", 0, rowY)
                    item.rule:ClearAllPoints()
                    item.rule:SetPoint("TOPLEFT", self, "TOPLEFT", 0, rowY - 16)
                    rowY = rowY - item.h
                end
            elseif item.kind == "row" then
                if item.label then item.label:SetShown(on) end
                item.control:SetShown(on)
                if item.beside then item.beside:SetShown(on) end
                if on then
                    if item.label then
                        item.label:ClearAllPoints()
                        item.label:SetPoint("TOPLEFT", self, "TOPLEFT", 0, rowY - 4)
                    end
                    item.control:ClearAllPoints()
                    item.control:SetPoint("TOPLEFT", self, "TOPLEFT", item.full and 0 or self.labelW, rowY)
                    if item.beside then
                        item.beside:ClearAllPoints()
                        item.beside:SetPoint("LEFT", item.control, "RIGHT", item.besideGap, 0)
                    end
                    if item.enableIf then
                        local ok, en = pcall(item.enableIf)
                        local alpha = (ok and en) and 1 or UI.DISABLED_ALPHA
                        item.control:SetAlpha(alpha)
                        if item.beside then item.beside:SetAlpha(alpha) end
                        if item.label then item.label:SetAlpha(alpha) end
                    end
                    rowY = rowY - item.h
                end
            elseif item.kind == "note" then
                item.fs:SetShown(on)
                if on then
                    item.fs:ClearAllPoints()
                    item.fs:SetPoint("TOPLEFT", self, "TOPLEFT", item.full and 0 or self.labelW, rowY - 2)
                    rowY = rowY - item.h
                end
            end
        end
        self:SetHeight(math.max(10, -rowY))
        UI.Refresh(self.controls)
    end

    return st
end

--------------------------------------------------------------------------
-- Fonts
--------------------------------------------------------------------------

-- The game's built-in fonts, offered first in every font list. An empty
-- path keeps the game's standard font.
AV.GAME_FONTS = {
    { name = "Standard", path = "" },
    { name = "Friz Quadrata", path = "Fonts\\FRIZQT__.TTF" },
    { name = "Arial Narrow", path = "Fonts\\ARIALN.TTF" },
    { name = "Skurri", path = "Fonts\\SKURRI.TTF" },
    { name = "Morpheus", path = "Fonts\\MORPHEUS.TTF" },
}

-- Returns the fonts text can use, as { name, path }: the built-in fonts,
-- then every font LibSharedMedia knows, when it is loaded, by name.
function AV.ListFonts()
    local list, seen = {}, {}
    for _, f in ipairs(AV.GAME_FONTS) do
        list[#list + 1] = { name = f.name, path = f.path }
        seen[f.path:lower()] = true
    end
    local lsm = type(LibStub) == "table" and LibStub("LibSharedMedia-3.0", true) or nil
    if lsm then
        local ok, names = pcall(lsm.List, lsm, "font")
        if ok and type(names) == "table" then
            for _, name in ipairs(names) do
                local okPath, path = pcall(lsm.Fetch, lsm, "font", name, true)
                if okPath and type(path) == "string" and path ~= "" and not seen[path:lower()] then
                    seen[path:lower()] = true
                    list[#list + 1] = { name = name, path = path }
                end
            end
        end
    end
    return list
end

--------------------------------------------------------------------------
-- Shared helpers for the panels
--------------------------------------------------------------------------

-- Returns get and set for a saved boolean. A missing value reads as
-- default (false when not given).
local function BoolAccess(opts, key, default)
    return function()
        local c = opts.getCfg()
        local v = c and c[key]
        if v == nil then return default and true or false end
        return v and true or false
    end, function(v)
        local c = opts.getCfg()
        if not c then return end
        c[key] = v and true or false
        opts.changed(key)
    end
end

-- Returns get and set for a saved value; a missing value reads as default.
local function ValueAccess(opts, key, default)
    return function()
        local c = opts.getCfg()
        local v = c and c[key]
        if v == nil then return default end
        return v
    end, function(v)
        local c = opts.getCfg()
        if not c then return end
        c[key] = v
        opts.changed(key)
    end
end

-- Returns get and set for a saved color { r, g, b, a }. keepAlpha keeps
-- the saved alpha when a new color is picked.
local function ColorAccess(opts, key, keepAlpha)
    return function()
        local c = opts.getCfg()
        local col = (c and type(c[key]) == "table") and c[key] or {}
        return col[1] or 1, col[2] or 1, col[3] or 1, col[4] or 1, col.class
    end, function(r, g, b, a, cls)
        local c = opts.getCfg()
        if not c then return end
        local old = type(c[key]) == "table" and c[key] or {}
        c[key] = NS.ClassColorTable(r, g, b, keepAlpha and (old[4] or 1) or (a or 1), cls)
        opts.changed(key)
    end
end

-- Fills in the options every panel takes.
local function Prepare(opts)
    opts = opts or {}
    opts.keys = opts.keys or {}
    opts.changed = opts.changed or function() end
    opts.getCfg = opts.getCfg or function() return nil end
    opts.defaults = opts.defaults or {}
    return opts
end

-- Makes a panel redraw itself after each change it makes, once the
-- tool's own changed() has run.
local function SelfRefresh(st, opts)
    local toolChanged = opts.changed
    opts.changed = function(key)
        toolChanged(key)
        if st.Refresh then st:Refresh() end
    end
end

-- Returns the saved value for a row's key (nil when the tool has no such
-- row).
local function Value(opts, name)
    local key = opts.keys[name]
    local c = key and opts.getCfg()
    if not c then return nil end
    local v = c[key]
    if v == nil then v = opts.defaults[name] end
    return v
end
AV.PanelValue = Value

--------------------------------------------------------------------------
-- Size & Position
-- AV.BuildSizePosition(parent, x, y, opts). opts:
--   getCfg, changed(key), width, labelW, sliderW (default 220)
--   noun            "bar", "piece", "group" (for the notes)
--   size            false to leave the Size section out, or
--                   { minW, maxW, minH, maxH, keepShape = true,
--                     before = function(stack) end,  rows above Width
--                     sentence = function(cfg) end,  the words beside
--                                     the points (default: "The center
--                                     of the bar sits on ...")
--                     after = function(stack) end }  rows below Lock the ratio
--   position        false to leave it out, or
--                   { excludeFrame = function() end,  the frame being placed
--                     onReset = function(cfg) end,  more to clear on Reset
--                     nudge = 1500,   the nudge sliders' range
--                     setOffset = function(cfg, x, y) end,  how a nudge is
--                                     saved (default: cfg.x and cfg.y, and
--                                     xFrac and yFrac to match)
--                     after = function(stack) end }
--   layer           true for the Layer menu; { fallback = "MEDIUM" } too
-- Saved keys (the shared anchor fields, see AnchorSupport.lua): width,
-- height, anchorFrameName, point, relativePoint, x, y, xFrac, yFrac,
-- strata. Lock the ratio is not saved: it holds the shape while it is
-- ticked.
--------------------------------------------------------------------------

-- Opens Move Mode with a frame selected and puts the window aside. The
-- window comes back when Move Mode ends.
function AV.PlaceOnScreen(frame)
    if InCombatLockdown and InCombatLockdown() then
        NS.Print("Move Mode opens once you're out of combat.")
        return
    end
    if not NS.moveMode then NS:SetMoveMode(true) end
    if not NS:IsWindowMinimized() then
        AV.windowAside = true
        NS:SetWindowMinimized(true)
    end
    -- A group's box only exists in Move Mode, so it can be a function.
    if type(frame) == "function" then frame = frame() end
    if frame and AV.MoveMode and AV.MoveMode.Usable(frame) then AV.MoveMode.Select(frame) end
end
NS:OnMoveModeChanged(function(on)
    if on or not AV.windowAside then return end
    AV.windowAside = nil
    if NS:IsWindowMinimized() then NS:SetWindowMinimized(false) end
end)

function AV.BuildSizePosition(parent, x, y, opts)
    local UI = NS.UI
    opts = Prepare(opts)
    local noun = opts.noun or "bar"
    local st = AV.PanelStack(parent, x, y, opts.width or 560, opts.labelW)
    local function cfg() return opts.getCfg() end
    st.opts = opts
    SelfRefresh(st, opts)

    -- Size.
    local size = opts.size
    if size ~= false then
        size = size or {}
        st:Section("Size")
        if size.before then size.before(st) end
        st.ratio = nil
        st.widthSlider = UI.Slider(st, opts.sliderW or 220, size.minW or 4, size.maxW or 2048, 1, function()
            local c = cfg(); return c and c.width or 0
        end, function(v)
            local c = cfg()
            if not c then return end
            c.width = v
            if st.ratio then c.height = math.max(size.minH or 1, math.floor(v / st.ratio + 0.5)) end
            opts.changed("width")
        end)
        st.widthRow = st:Row("Width", st.widthSlider)
        st.heightSlider = UI.Slider(st, opts.sliderW or 220, size.minH or 4, size.maxH or 2048, 1, function()
            local c = cfg(); return c and c.height or 0
        end, function(v)
            local c = cfg()
            if not c then return end
            c.height = v
            if st.ratio then c.width = math.max(size.minW or 1, math.floor(v * st.ratio + 0.5)) end
            opts.changed("height")
        end)
        st.heightRow = st:Row("Height", st.heightSlider)
        if size.keepShape ~= false then
            st.keepShape = UI.Check(st, "Lock the ratio", function() return st.ratio ~= nil end, function(on)
                -- size.shapeLock(on, st) can take over (Resource Bars: a
                -- bar with a Nyx animated fill keeps a 16:1 shape).
                if size.shapeLock and size.shapeLock(on, st) then return end
                local c = cfg()
                if on and c and (c.height or 0) > 0 then st.ratio = (c.width or 1) / c.height else st.ratio = nil end
            end)
            UI.Tooltip(st.keepShape, "Lock the ratio", "While ticked, changing the width changes the height with it, and the other way round.")
            st:Line(st.keepShape)
        end
        if size.after then size.after(st) end
    end

    -- Position.
    local pos = opts.position
    if pos ~= false then
        pos = pos or {}
        st:Section("Position")
        local function Moved()
            opts.changed("position")
        end
        local function Attach(name)
            local c = cfg()
            if not c then return end
            -- An offset measured against another target means nothing on
            -- the new one, so it starts at the target's point.
            c.anchorFrameName = (name ~= nil and name ~= "") and name or nil
            c.x, c.y, c.xFrac, c.yFrac = 0, 0, 0, 0
            Moved()
        end
        st.Attach = Attach
        -- Since December 15, 2026 a piece attaches only by snapping (Move
        -- Mode, Shared/Snap.lua).
        -- Placing it is done on screen; the numbers are for fine work
        -- (December 24, 2026).
        st.placeButton = UI.Button(st, 170, 24, "Place it on screen", true)
        st.placeButton:SetScript("OnClick", function() AV.PlaceOnScreen(pos.excludeFrame and pos.excludeFrame() or nil) end)
        UI.Tooltip(st.placeButton, "Place it on screen", ("Puts this window aside and opens Move Mode with the %s selected: drag it, or pull its edges. Done brings the window back."):format(noun))
        st:Line(st.placeButton, { h = 34, full = true })
        st.target = UI.Text(st, "", "GameFontHighlight", nil, (opts.width or 560) - st.labelW)
        st.target:SetWordWrap(false)
        local function Snapped() return st:TargetName() ~= nil end
        st:Row("Snapped to", st.target, { h = 22, showIf = Snapped })
        st.unsnap = UI.Button(st, 110, 20, "Unsnap")
        st.unsnap:SetScript("OnClick", function()
            local c = cfg()
            if not c then return end
            -- It keeps its place on the screen: its middle's offset from
            -- the middle of the screen (when it is drawn now).
            local frame = pos.excludeFrame and pos.excludeFrame() or nil
            local ok = frame and frame.GetCenter and frame:GetCenter()
            c.anchorFrameName, c.snapped = nil, nil
            if ok and AV.UI and AV.UI.FrameOffsetFromCenter then
                local ox, oy = AV.UI.FrameOffsetFromCenter(frame)
                c.point, c.relativePoint, c.x, c.y = "CENTER", "CENTER", ox, oy
                c.xFrac, c.yFrac = AV.DeriveFracOffset(ox, oy, UIParent:GetWidth(), UIParent:GetHeight(), c)
            end
            Moved()
        end)
        UI.Tooltip(st.unsnap, "Unsnap", "Lets go of what it's snapped to. It stays where it is.")
        st:Row(nil, st.unsnap, { h = 28, showIf = Snapped })
        st.reset = UI.Button(st, 160, 22, "To the screen's middle")
        st.reset:SetScript("OnClick", function()
            local c = cfg()
            if not c then return end
            c.anchorFrameName, c.snapped = nil, nil
            c.point, c.relativePoint = "CENTER", "CENTER"
            c.x, c.y, c.xFrac, c.yFrac = 0, 0, 0, 0
            if pos.onReset then pcall(pos.onReset, c) end
            Moved()
        end)
        UI.Tooltip(st.reset, "To the screen's middle", ("Moves the %s to the center of the screen. Anything snapped to it comes along."):format(noun))
        local range = pos.nudge or 1500
        local function SetOffset(c, nx, ny)
            if pos.setOffset then return pos.setOffset(c, nx, ny) end
            c.x, c.y = nx, ny
            local target = AV.ResolveAnchorTarget and AV.ResolveAnchorTarget(c)
            if target and target.GetWidth then
                c.xFrac, c.yFrac = AV.DeriveFracOffset(nx, ny, target:GetWidth(), target:GetHeight(), c)
            end
        end
        if opts.layer then
            local fallback = type(opts.layer) == "table" and opts.layer.fallback or nil
            st.layer = AV.LayerDropdown(st, math.max(232, opts.sliderW or 220), function()
                local c = cfg(); return c and c.strata
            end, function(v)
                local c = cfg()
                if c then c.strata = v; opts.changed("strata") end
            end, fallback)
            st:Row(AV.LAYER_LABEL, st.layer)
        end
        if pos.after then pos.after(st) end
        st.lostWarning = st:Note("", { color = UI.RED, showIf = function() return st:TargetLost() end, lines = 3 }).fs
        st:Fold("Exact numbers", "place")
        st.nudgeX = UI.Slider(st, opts.sliderW or 220, -range, range, 1, function()
            local c = cfg(); return math.floor(((c and c.x) or 0) + 0.5)
        end, function(v)
            local c = cfg()
            if c then SetOffset(c, v, c.y or 0); Moved() end
        end)
        st:Row("Left/right", st.nudgeX)
        st.nudgeY = UI.Slider(st, opts.sliderW or 220, -range, range, 1, function()
            local c = cfg(); return math.floor(((c and c.y) or 0) + 0.5)
        end, function(v)
            local c = cfg()
            if c then SetOffset(c, c.x or 0, v); Moved() end
        end)
        st:Row("Up/down", st.nudgeY)

        st:Row(nil, st.reset, { h = 28 })
        st:EndFold()
    end

    -- Returns the saved target's name, or nil for the screen.
    function st:TargetName()
        local c = cfg()
        local name = c and c.anchorFrameName
        if not name or name == "" or name == "UIParent" then return nil end
        return name
    end

    -- Returns true when a target is saved but can't be found.
    function st:TargetLost()
        local name = self:TargetName()
        return name ~= nil and not AV.ResolveNamedFrame(name)
    end

    local baseRefresh = st.Refresh
    function st:Refresh()
        local c = cfg()
        if c and self.target then
            local name = self:TargetName()
            local label = name and AV.AnchorLabel(name) or nil
            local hidden = (AV.Snap and AV.Snap.TargetState(c) == "hidden") and "   |cffffd100(hidden right now)|r" or ""
            self.target:SetText(label and ((label ~= name and (UI.Grad(label) .. "   |cff9e9ea8(" .. name .. ")|r") or UI.Grad(name)) .. hidden) or "Not snapped")
            if self:TargetLost() then
                self.lostWarning:SetText(("\"%s\" wasn't found (its addon is off or hasn't made it yet). The %s shows at its screen position for now. Unsnap it or reset its position."):format(tostring(name), noun))
            end
        end
        baseRefresh(self)
    end

    st:Refresh()
    return st
end

--------------------------------------------------------------------------
-- Icon & Ring
-- AV.BuildIconRing(parent, x, y, opts). opts:
--   getCfg, changed(key), width, labelW, defaults = { [name] = value }
--   keys = {           which saved key each row uses (a row with no key
--                      is left out)
--     show, shape, place, size,              the icon
--     ring, ringArt, ringColor, ringMatch,   the edge, in one choice:
--     border, borderSize, borderColor, borderMatch,   ring or plain edge
--     glow, glowColor, glowMatch,            the ring glow
--   }
--   shapes, places     the Shape and Place choices ({ value, text })
--   sizeMin, sizeMax, borderMax
--   showIf = { [name] = function() end }    hides a row (no gap)
--   notes = { icon = "...", ring = "..." }  a note under a section
--   barColor()         the bar's color as a table, for Match (samples)
--   keepColor          the edge color stays with no edge (it colors more)
--   matchText          the Match check's words ("Match the bar")
--   matchTip           its tooltip, in place of the standard one
--                      (a Match starts on unless defaults has it false)
--   tips = { glow = "..." }  the Glow row's tooltip in place of the
--                      standard one
--   after = { shape = function(stack) end,  rows right after Shape
--             glow = function(stack) end }  rows at the end
-- The ring glow's choices are None, Glow and Breathe (saved as NONE,
-- GLOW, PULSE).
--------------------------------------------------------------------------

AV.RING_GLOW_CHOICES = {
    { value = "NONE", text = "None" },
    { value = "GLOW", text = "Glow" },
    { value = "PULSE", text = "Breathe" },
}

function AV.BuildIconRing(parent, x, y, opts)
    local UI = NS.UI
    opts = Prepare(opts)
    local k, d = opts.keys, opts.defaults
    local st = AV.PanelStack(parent, x, y, opts.width or 560, opts.labelW)
    st.opts, st.rows = opts, {}
    SelfRefresh(st, opts)
    local matchText = opts.matchText or "Match the bar"
    local function showIf(name)
        local fn = opts.showIf and opts.showIf[name]
        return fn
    end
    local function Row(name, label, control, ro)
        ro = ro or {}
        ro.showIf = ro.showIf or showIf(name)
        st[name] = control
        st.rows[name] = st:Row(label, control, ro)
        return control
    end
    local function Check(name, label, ro)
        local get, set = BoolAccess(opts, k[name], d[name])
        local cb = UI.Check(st, label, get, set)
        st[name] = cb
        st.rows[name] = st:Line(cb, { showIf = (ro and ro.showIf) or showIf(name) })
        if ro and ro.tip then UI.Tooltip(cb, label, ro.tip) end
        return cb
    end
    local function MatchCheck(name)
        if not k[name] then return nil end
        local get, set = BoolAccess(opts, k[name], d[name] ~= false)
        local cb = UI.Check(st, matchText, get, set)
        UI.Tooltip(cb, matchText, opts.matchTip or "Takes the bar's own color: its fill color, or the main color of a painted fill. Off, it takes the color beside it.")
        st[name] = cb
        return cb
    end

    -- The icon.
    if k.show or k.shape or k.place or k.size then
        st:Section("Icon", { showIf = showIf("iconSection") })
        if k.show then Check("show", "Show the icon") end
        if k.shape and opts.shapes then
            local get, set = ValueAccess(opts, k.shape, d.shape)
            Row("shape", "Shape", UI.Segment(st, opts.shapes, get, set, opts.shapeW or 84))
        end
        if opts.after and opts.after.shape then opts.after.shape(st) end
        if k.place and opts.places then
            local get, set = ValueAccess(opts, k.place, d.place)
            Row("place", "Place", UI.Segment(st, opts.places, get, set, opts.placeW or 84))
        end
        if k.size then
            local get, set = ValueAccess(opts, k.size, d.size)
            Row("size", "Size", UI.Slider(st, 200, opts.sizeMin or 8, opts.sizeMax or 128, 1, get, set))
        end
        if opts.notes and opts.notes.icon then st:Note(opts.notes.icon) end
    end

    -- The edge: a ring, a border or a plain edge, in one choice.
    if k.ring then
        st:Section("Edge", { showIf = showIf("edgeSection") })
        local function get(name)
            if name == "ringShown" then
                if k.ringMatch and Value(opts, "ringMatch") ~= false then return opts.barColor and opts.barColor() or nil end
                return Value(opts, "ringColor")
            elseif name == "borderShown" then
                if k.borderMatch and Value(opts, "borderMatch") ~= false then return opts.barColor and opts.barColor() or nil end
                return Value(opts, "borderColor")
            end
            return k[name] and Value(opts, name)
        end
        local function set(name, v)
            local c = opts.getCfg()
            if c and k[name] then c[k[name]] = v end
        end
        Row("edge", "Edge", AV.UI.EdgeRow(st, math.min(260, st.width - st.labelW), { get = get, set = set, plain = k.border ~= nil,
            changed = function() opts.changed("edge") end }), { h = 34 })
        local function value() return st.edge:Value() end
        local function plain() local v = value(); return v == "PLAIN" or v == "BOTH" end
        if k.ringColor then
            local cget, cset = ColorAccess(opts, k.ringColor)
            Row("ringColor", "Edge color", UI.Swatch(st, cget, cset), { beside = MatchCheck("ringMatch"),
                tip = "White keeps a ring's own colors.",
                showIf = function() local v = value(); return opts.keepColor or (v ~= "PLAIN" and AV.EdgeTakesColor(v)) end,
                enableIf = k.ringMatch and function() return Value(opts, "ringMatch") == false end or nil })
        end
        if k.borderColor then
            local cget, cset = ColorAccess(opts, k.borderColor)
            Row("borderColor", "Plain edge color", UI.Swatch(st, cget, cset), { beside = MatchCheck("borderMatch"), showIf = plain,
                enableIf = k.borderMatch and function() return Value(opts, "borderMatch") == false end or nil })
        end
        if k.borderSize then
            local vget, vset = ValueAccess(opts, k.borderSize, d.borderSize or 1)
            Row("borderSize", "Thickness", UI.Slider(st, 120, 1, opts.borderMax or 8, 1, vget, vset), { showIf = plain })
        end
        if opts.notes and opts.notes.ring then st:Note(opts.notes.ring) end
    end

    -- The ring glow.
    if k.glow then
        st:Section("Glow", { showIf = showIf("glowSection") })
        local get, set = ValueAccess(opts, k.glow, d.glow or "NONE")
        Row("glow", "Glow", UI.Segment(st, AV.RING_GLOW_CHOICES, get, set, 70),
            { tip = (opts.tips and opts.tips.glow) or "A soft glow round the icon's outline (its ring, or its edge), always on as part of the look: still, or breathing slowly in and out." })
        if k.glowColor then
            local cget, cset = ColorAccess(opts, k.glowColor)
            Row("glowColor", "Glow color", UI.Swatch(st, cget, cset), { beside = MatchCheck("glowMatch"),
                showIf = function()
                    local f = showIf("glowColor")
                    if f and not f() then return false end
                    return (Value(opts, "glow") or "NONE") ~= "NONE"
                end,
                enableIf = k.glowMatch and function() return Value(opts, "glowMatch") == false end or nil })
        end
    end
    if opts.after and opts.after.glow then opts.after.glow(st) end

    st:Refresh()
    return st
end

--------------------------------------------------------------------------
-- Text & Spark
-- AV.BuildTextSpark(parent, x, y, opts). opts:
--   getCfg, changed(key), width, labelW, defaults
--   texts = { { key, label, tip }, ... }   one "Show ..." check each
--   keys = {
--     textShows,                 a choice of what the text says
--     font, textSize, textColor, textPlace,
--     spark, sparkMode, sparkSize, sparkColor,
--   }
--   textShowsChoices, textSizeChoices (a segment) or textSizeMin/Max (a
--   slider), textPlaces, sparkModes, sparkSizes
--   after = { text = function(stack) end, spark = function(stack) end }
--   showIf = { [name] = function() end }
--   notes = { text = "...", spark = "..." }
--   textTitle          the Text section's heading (default "Text")
--------------------------------------------------------------------------

function AV.BuildTextSpark(parent, x, y, opts)
    local UI = NS.UI
    opts = Prepare(opts)
    local k, d = opts.keys, opts.defaults
    local st = AV.PanelStack(parent, x, y, opts.width or 560, opts.labelW)
    st.opts, st.rows, st.textChecks = opts, {}, {}
    SelfRefresh(st, opts)
    local function showIf(name) return opts.showIf and opts.showIf[name] end
    local function Row(name, label, control, ro)
        ro = ro or {}
        ro.showIf = ro.showIf or showIf(name)
        st[name] = control
        st.rows[name] = st:Row(label, control, ro)
        return control
    end

    local hasText = (opts.texts and #opts.texts > 0) or k.textShows or k.font or k.textSize or k.textColor or k.textPlace
    if hasText then
        st:Section(opts.textTitle or "Text", { showIf = showIf("textSection") })
        for _, t in ipairs(opts.texts or {}) do
            local get, set = BoolAccess(opts, t.key, t.default)
            local cb = UI.Check(st, t.label, get, set)
            if t.tip then UI.Tooltip(cb, t.label, t.tip) end
            st.textChecks[#st.textChecks + 1] = cb
            st:Line(cb, { showIf = t.showIf, h = 24 })
        end
        if k.textShows and opts.textShowsChoices then
            local get, set = ValueAccess(opts, k.textShows, d.textShows)
            Row("textShows", "Shows", UI.Segment(st, opts.textShowsChoices, get, set, opts.textShowsW or 80))
        end
        if k.font then
            local function fontChoices()
                local list = {}
                local fonts = AV.ListFonts and AV.ListFonts() or {}
                for _, f in ipairs(fonts) do list[#list + 1] = { value = f.path, text = f.name } end
                return list
            end
            local get, set = ValueAccess(opts, k.font, d.font or "")
            Row("font", "Font", UI.Dropdown(st, 200, fontChoices, get, set, { maxRows = 10 }))
        end
        if k.textSize then
            local get, set = ValueAccess(opts, k.textSize, d.textSize)
            if opts.textSizeChoices then
                Row("textSize", "Text size", UI.Segment(st, opts.textSizeChoices, get, set, 80))
            else
                Row("textSize", "Text size", UI.Slider(st, 160, opts.textSizeMin or 6, opts.textSizeMax or 40, 1, get, set))
            end
        end
        if k.textColor then
            local get, set = ColorAccess(opts, k.textColor)
            Row("textColor", "Text color", UI.Swatch(st, get, set, opts.textAlpha))
        end
        if k.textPlace and opts.textPlaces then
            local get, set = ValueAccess(opts, k.textPlace, d.textPlace)
            Row("textPlace", "Place", UI.Segment(st, opts.textPlaces, get, set, opts.textPlaceW or 80))
        end
        if opts.after and opts.after.text then opts.after.text(st) end
        if opts.notes and opts.notes.text then st:Note(opts.notes.text) end
    end

    if k.spark or k.sparkMode or k.sparkSize or k.sparkColor then
        st:Section("Spark", { showIf = showIf("sparkSection") })
        if k.spark then
            local get, set = BoolAccess(opts, k.spark, d.spark)
            st.spark = UI.Check(st, "Show the spark", get, set)
            st.rows.spark = st:Line(st.spark, { showIf = showIf("spark") })
        end
        local sparkOn = function()
            if not k.spark then return true end
            local v = Value(opts, "spark")
            return v == true
        end
        if k.sparkMode and opts.sparkModes then
            local get, set = ValueAccess(opts, k.sparkMode, d.sparkMode)
            Row("sparkMode", "Spark shows", UI.Dropdown(st, 170, opts.sparkModes, get, set), { enableIf = sparkOn })
        end
        if k.sparkSize and opts.sparkSizes then
            local get, set = ValueAccess(opts, k.sparkSize, d.sparkSize)
            Row("sparkSize", "Spark size", UI.Segment(st, opts.sparkSizes, get, set, 88), { enableIf = sparkOn })
        end
        if k.sparkColor then
            local get, set = ColorAccess(opts, k.sparkColor)
            Row("sparkColor", "Spark color", UI.Swatch(st, get, set), { enableIf = sparkOn })
        end
        if opts.after and opts.after.spark then opts.after.spark(st) end
        if opts.notes and opts.notes.spark then st:Note(opts.notes.spark) end
    end

    st:Refresh()
    return st
end
