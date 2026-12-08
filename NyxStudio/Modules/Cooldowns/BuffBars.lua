-- NyxStudio/Modules/Cooldowns/BuffBars.lua
-- Last updated: December 7, 2026 12:34am Pacific
--
-- A look for the game's own Cooldown Manager buff bars (Tracked Bars,
-- BuffBarCooldownViewer): a fill with its colors or a picture, a
-- background, a frame, a spark, the bar's text and the icon's shape,
-- border, ring and glow. Everything is drawn on NyxStudio's own frames,
-- laid over each of the game's bars and anchored to it. The only change
-- to the game's frames: each bar's opacity is set to 0 while the look is
-- on (BB.ShowGameBars puts it back). In combat the game hides a bar's value, so
-- each overlay has an invisible status bar of its own that is handed the
-- game bar's value and range every frame, without any math, and the fill
-- is clipped to that status bar's fill, so the game moves the edge.

local ADDON_NAME, NS = ...
local AV = NS.AV
local CD = NS:Module("cooldowns")

local BB = {}
CD.BuffBars = BB

BB.VIEWER = "BuffBarCooldownViewer"
-- How often new or reused bars of the viewer are looked for, in seconds.
BB.SCAN_SECONDS = 0.5
-- How often the bars' text is copied, in seconds.
BB.TEXT_SECONDS = 0.1
BB.SPARK = "Interface\\CastingBar\\UI-CastingBar-Spark"
-- A Normal spark's thickness, how much thicker a Thick one is, and the
-- part of the spark picture, along its length, that holds the line (the
-- same as the cast bar's).
BB.SPARK_WIDTH, BB.SPARK_THICK = 8, 2
-- On an upright bar, the room the time takes at the top, above the name.
BB.NAME_TIME_ROOM = 16
BB.SPARK_LINE_START, BB.SPARK_LINE_END = 0.25, 0.75
BB.WHITE = "Interface\\Buttons\\WHITE8x8"
BB.ROUND_MASK = "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask"
BB.BORDER_MAX = 6
-- How far a round icon's picture is zoomed in, past the 8% border trim
-- the tracker icons use (1.2 is 20% more).
BB.ROUND_ZOOM = 1.2
-- The solid rim, in the background color, round a round icon's picture.
BB.ROUND_RIM = 2
-- Ranges for the bars NyxStudio lines up itself (Layout page).
BB.LENGTH_MIN, BB.LENGTH_MAX = 40, 600
BB.THICK_MIN, BB.THICK_MAX = 8, 60
BB.SPACING_MIN, BB.SPACING_MAX = 0, 40
BB.SHIFT_MAX = 80
-- The gap between a bar and its icon when NyxStudio lines them up.
BB.ICON_GAP = 2

--------------------------------------------------------------------------
-- Settings
-- The buff bars' look: one setup's settings (see Setups below), drawn on
-- every buff bar of the character using it.
--------------------------------------------------------------------------

-- Returns a class color for a default: { r, g, b, a, class = true } with
-- the class color of the character logged in (fallback when it can't be
-- read yet); it follows the class from then on (NS.RefreshClassColors).
local function ClassDefault(fr, fg, fb, a)
    local r, g, b = fr, fg, fb
    if NS.PlayerClassRGB then
        local cr, cg, cb = NS.PlayerClassRGB()
        if cr then r, g, b = cr, cg, cb end
    end
    return { r, g, b, a or 1, class = true }
end

-- Returns a new look with every setting at its default: the author's
-- Default setup (December 6, 2026), with the ring, ring glow and fill
-- texture's tint following the class. It starts on, so a
-- new user sees it at once. The fill texture is a Nyx fill made lying
-- down; on vertical bars it is turned when drawn (AV.ArtForBar).
function BB.CreateDefaultConfig()
    return {
        enabled = true,
        growth = "FORWARD",             -- FORWARD (from the left, or the bottom) | REVERSE (the right, or the top) | CENTER (from the middle out)
        orientation = "VERTICAL",       -- HORIZONTAL | VERTICAL (upright bars; these are always arranged by NyxStudio)
        arrange = "CUSTOM",             -- GAME (where the game puts each bar) | CUSTOM (NyxStudio lines them up)
        stack = "RIGHT",                -- CUSTOM: DOWN | UP (lying bars), RIGHT | LEFT (upright bars)
        barLength = 314,                -- CUSTOM: the bar's long side, without the icon
        barThickness = 24,              -- CUSTOM: the bar's short side (and the icon's size)
        spacing = 8,                    -- CUSTOM: pixels between bars
        shift = 19,                     -- CUSTOM: pixels each bar moves sideways from the one before (a diagonal)
        classColor = true,              -- true: the fill is the character's class color, not fillColor
        fillColor = { 0.561, 0.941, 1, 1 },
        fillTo = { 1, 1, 1, 1 },
        blend = false,                  -- true: fillColor to fillTo across the bar
        gradientDir = "VERTICAL",       -- HORIZONTAL | VERTICAL
        fillOpacity = 1,
        bgColor = { 0, 0, 0, 0.75 },    -- plain black, 75% solid
        fillArt = {                     -- an art cfg, or nil
            kind = "TEXTURE", value = "Interface\\AddOns\\NyxStudio\\Media\\Frames\\NyxFill_Neutral3",
            nativeWidth = 512, nativeHeight = 64, crop = { 0, 1, 0, 1 }, turn = 0, fitMode = "FILL",
            blend = "BLEND", rotation = 0, tileCountX = 1, tileCountY = 1,
            tint = { 1, 1, 1, 1 }, tintClass = true,
        },
        fillArtMode = "REVEAL",         -- REVEAL (uncovered as the bar fills) | STATIC (squeezed into the fill)
        bgArt = nil,                    -- an art cfg behind the fill, or nil
        edgeStyle = "Glow",             -- a key of AV.BORDER_STYLES, or nil
        edgeSize = 6,
        edgeColor = { 1, 1, 1, 1 },
        edgeMatch = true,               -- the frame takes the fill color
        spark = true,
        sparkSize = "THICK",            -- NORMAL | THICK (twice as thick)
        sparkColor = { 1, 1, 1, 1 },
        showName = true,
        nameAlign = "CENTER",           -- lying bars: where the name sits across the bar: LEFT, CENTER or RIGHT (upright bars: always the middle)
        showTime = true,
        textColor = { 1, 1, 1, 1 },
        iconShape = "ROUND",            -- SQUARE | ROUND
        iconPosition = "START",         -- START (left, or under an upright bar) | END (right, or on top) | MIDDLE (over the bar's middle)
        hideIcon = false,
        showBorder = true,
        borderSize = 3,
        borderColor = { 0.118, 0.118, 0.118, 1 },
        showRing = true,
        ringArt = "DEFAULT",
        ringColor = ClassDefault(1, 0.486, 0.039),
        ringGlow = "PULSE",
        ringGlowColor = ClassDefault(1, 0.486, 0.039),
        tooltips = "OUT_OF_COMBAT",     -- mouse over a bar shows the buff's tooltip: NONE | OUT_OF_COMBAT | ALWAYS
        loadOn = nil,                   -- the shared Visibility rules (Shared/ShowWhen.lua), nil for always
    }
end

-- The look's art settings that hold a picture (checked like the Cast Bar's).
BB.ART_FIELDS = { "fillArt", "bgArt" }

-- Returns true when c is a color table { r, g, b[, a] }.
local function IsColor(c)
    return type(c) == "table" and type(c[1]) == "number" and type(c[2]) == "number" and type(c[3]) == "number"
end

-- Returns n held between lo and hi, or the fallback when n is not a number.
local function Clamp(n, lo, hi, fallback)
    if type(n) ~= "number" or n ~= n then return fallback end
    if n < lo then return lo end
    if n > hi then return hi end
    return n
end

-- Fills in missing settings and puts back any value a setting cannot
-- have, so older or damaged saves keep working.
function BB.NormalizeConfig(cfg)
    if type(cfg) ~= "table" then cfg = {} end
    if CD.Tracker and CD.Tracker.MoveOldShowRules then CD.Tracker.MoveOldShowRules(cfg) end
    if type(cfg.loadOn) ~= "table" then cfg.loadOn = nil end
    -- Upright names always read bottom to top, in the middle of the bar;
    -- the old choices are dropped.
    cfg.nameTurn = nil
    cfg.nameStart = nil
    -- In or out of combat is the game's Edit Mode setting for its bars; a
    -- combat rule saved before is dropped.
    if type(cfg.loadOn) == "table" then
        cfg.loadOn.combat = nil
        if next(cfg.loadOn) == nil then cfg.loadOn = nil end
    end
    local d = BB.CreateDefaultConfig()
    local choices = {
        growth = { FORWARD = true, REVERSE = true, CENTER = true },
        orientation = { HORIZONTAL = true, VERTICAL = true },
        arrange = { GAME = true, CUSTOM = true },
        stack = { DOWN = true, UP = true, RIGHT = true, LEFT = true },
        gradientDir = { HORIZONTAL = true, VERTICAL = true },
        fillArtMode = { REVEAL = true, STATIC = true },
        iconShape = { SQUARE = true, ROUND = true },
        iconPosition = { START = true, END = true, MIDDLE = true },
        sparkSize = { NORMAL = true, THICK = true },
        nameAlign = { LEFT = true, CENTER = true, RIGHT = true },
        tooltips = { NONE = true, OUT_OF_COMBAT = true, ALWAYS = true },
    }
    for k, v in pairs(d) do
        if IsColor(v) then
            if not IsColor(cfg[k]) then cfg[k] = { v[1], v[2], v[3], v[4], class = v.class } end
        elseif type(v) == "boolean" then
            if type(cfg[k]) ~= "boolean" then cfg[k] = v end
        elseif choices[k] then
            if not choices[k][cfg[k]] then cfg[k] = v end
        end
    end
    cfg.fillOpacity = Clamp(cfg.fillOpacity, 0.1, 1, 1)
    cfg.barLength = math.floor(Clamp(cfg.barLength, BB.LENGTH_MIN, BB.LENGTH_MAX, d.barLength) + 0.5)
    cfg.barThickness = math.floor(Clamp(cfg.barThickness, BB.THICK_MIN, BB.THICK_MAX, d.barThickness) + 0.5)
    cfg.spacing = math.floor(Clamp(cfg.spacing, BB.SPACING_MIN, BB.SPACING_MAX, d.spacing) + 0.5)
    cfg.shift = math.floor(Clamp(cfg.shift, -BB.SHIFT_MAX, BB.SHIFT_MAX, d.shift) + 0.5)
    -- The stack direction matches the bars' shape.
    if cfg.orientation == "VERTICAL" then
        if cfg.stack ~= "RIGHT" and cfg.stack ~= "LEFT" then cfg.stack = "RIGHT" end
    elseif cfg.stack ~= "DOWN" and cfg.stack ~= "UP" then
        cfg.stack = "DOWN"
    end
    cfg.borderSize = math.floor(Clamp(cfg.borderSize, 1, BB.BORDER_MAX, 2) + 0.5)
    if AV.CleanRingArt then
        cfg.ringArt = AV.CleanRingArt(cfg.ringArt)
        cfg.ringGlow = AV.CleanRingGlow(cfg.ringGlow)
    end
    for _, f in ipairs(BB.ART_FIELDS) do
        if type(cfg[f]) ~= "table" then cfg[f] = nil end
    end
    if AV.FixBorderSettings then
        -- A typical buff bar's shape, for the bar-shaped picture check.
        cfg.width, cfg.height = 200, 20
        AV.FixBorderSettings(cfg, BB.ART_FIELDS, "the buff bars")
        cfg.width, cfg.height = nil, nil
    end
    return cfg
end

--------------------------------------------------------------------------
-- Setups
-- Named buff bar looks, kept for the account in NyxStudioCooldownsDB:
-- buffBarSetups = { { id, name, cfg }, ... } in the order shown, and
-- buffBarNextId. Each character picks one (chars[key].buffBarSetup = id);
-- a character that has not picked one uses the first. An account saved
-- before setups had one look for everyone (buffBars): it becomes the
-- first setup, "Default", so every character keeps it. A first setup
-- still called "Main" (its name for a short while) is renamed Default. A new setup starts
-- from the defaults (BB.CreateDefaultConfig), never from another look.
--------------------------------------------------------------------------

BB.FIRST_SETUP_NAME = "Default"
BB.SETUP_NAME_MAX = 32

-- Returns the saved settings table, or nil before it exists.
local function SavedDB()
    local db = CD.db or NyxStudioCooldownsDB
    if type(db) ~= "table" then return nil end
    return db
end

-- Returns the account's setups list, making the first one when there is
-- none (from the one look saved before setups, or the defaults).
local function SetupList(db)
    if type(db.buffBarSetups) ~= "table" then db.buffBarSetups = {} end
    local list = db.buffBarSetups
    for i = #list, 1, -1 do
        local st = list[i]
        if type(st) ~= "table" or type(st.id) ~= "number" then table.remove(list, i)
        elseif type(st.name) ~= "string" or st.name == "" then st.name = BB.FIRST_SETUP_NAME .. " " .. st.id end
    end
    if type(db.buffBarNextId) ~= "number" then db.buffBarNextId = 1 end
    for _, st in ipairs(list) do if st.id >= db.buffBarNextId then db.buffBarNextId = st.id + 1 end end
    if #list == 0 then
        local id = db.buffBarNextId
        -- A new account starts from the whole default look (fill texture
        -- and frame included), not only what NormalizeConfig fills in.
        list[1] = { id = id, name = BB.FIRST_SETUP_NAME, cfg = db.buffBars or BB.CreateDefaultConfig() }
        db.buffBarNextId = id + 1
    end
    if list[1].name == "Main" then list[1].name = BB.UniqueSetupName(BB.FIRST_SETUP_NAME, list[1].id, list) end
    db.buffBars = nil
    return list
end

-- Returns this character's saved entry, or nil.
local function MyEntry()
    -- Only once the tool has set up its settings (never while it is off).
    if CD.db and CD.GetCharEntry then
        local ok, entry = pcall(CD.GetCharEntry)
        if ok and type(entry) == "table" then return entry end
    end
    return nil
end

-- Returns the setups in order: { { id, name, cfg }, ... }.
function BB.ListSetups()
    local db = SavedDB()
    if not db then return {} end
    return SetupList(db)
end

-- Returns the setup with this id and its place in the list, or nil.
function BB.FindSetup(id)
    for i, st in ipairs(BB.ListSetups()) do
        if st.id == id then return st, i end
    end
    return nil
end

-- Returns the setup this character uses: the one it picked, or the first.
function BB.CurrentSetup()
    local list = BB.ListSetups()
    local entry = MyEntry()
    local picked = entry and entry.buffBarSetup
    for _, st in ipairs(list) do
        if st.id == picked then return st end
    end
    return list[1]
end

-- Returns a name not used by another setup: name itself, or name with a
-- number after it. except (an id) is left out of the check.
function BB.UniqueSetupName(name, except, list)
    name = tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" then name = "Setup" end
    name = name:sub(1, BB.SETUP_NAME_MAX)
    local used = {}
    for _, st in ipairs(list or BB.ListSetups()) do
        if st.id ~= except then used[st.name:lower()] = true end
    end
    if not used[name:lower()] then return name end
    for n = 2, 99 do
        local try = name:sub(1, BB.SETUP_NAME_MAX - 3) .. " " .. n
        if not used[try:lower()] then return try end
    end
    return name
end

-- Makes this character use a setup and draws it.
function BB.UseSetup(id)
    local st = BB.FindSetup(id)
    local entry = MyEntry()
    if not (st and entry) then return false end
    entry.buffBarSetup = id
    BB.current = nil
    if BB.ApplyAll then BB.ApplyAll() end
    return true
end

-- Makes a new setup named name (made unique): a copy of the setup fromId,
-- or the defaults (switched on, so the bars show it at once). This
-- character then uses it. Returns the new setup.
function BB.NewSetup(name, fromId)
    local db = SavedDB()
    if not db then return nil end
    local list = SetupList(db)
    local cfg
    local from = fromId and BB.FindSetup(fromId)
    if from then
        cfg = CD.Tracker.DeepCopy(BB.NormalizeConfig(from.cfg))
    else
        cfg = BB.CreateDefaultConfig()
        cfg.enabled = true
    end
    local st = { id = db.buffBarNextId, name = BB.UniqueSetupName(name), cfg = BB.NormalizeConfig(cfg) }
    db.buffBarNextId = st.id + 1
    list[#list + 1] = st
    BB.UseSetup(st.id)
    return st
end

-- Renames a setup (made unique). Returns the name it got, or nil.
function BB.RenameSetup(id, name)
    local st = BB.FindSetup(id)
    if not st then return nil end
    st.name = BB.UniqueSetupName(name, id)
    return st.name
end

-- Deletes a setup; the last one can't be deleted. Characters that used it
-- go back to the first setup. Returns true when it was deleted.
function BB.DeleteSetup(id)
    local db = SavedDB()
    if not db then return false end
    local list = SetupList(db)
    local _, at = BB.FindSetup(id)
    if not at or #list <= 1 then return false end
    table.remove(list, at)
    for _, entry in pairs(type(db.chars) == "table" and db.chars or {}) do
        if type(entry) == "table" and entry.buffBarSetup == id then entry.buffBarSetup = nil end
    end
    BB.current = nil
    if BB.ApplyAll then BB.ApplyAll() end
    return true
end

-- Returns the names of the characters that use a setup ("Name-Realm"),
-- sorted, and true when characters that never picked one use it too
-- (the first setup).
function BB.SetupUsers(id)
    local db = SavedDB()
    local out = {}
    if not db then return out, false end
    local list = SetupList(db)
    for key, entry in pairs(type(db.chars) == "table" and db.chars or {}) do
        if type(entry) == "table" and entry.buffBarSetup == id then out[#out + 1] = tostring(key) end
    end
    table.sort(out)
    return out, list[1] ~= nil and list[1].id == id
end

-- Returns the saved look of this character's setup, creating it when
-- missing. It is checked once and then kept, since the driver reads it
-- every frame.
function BB.GetConfig()
    local db = SavedDB()
    if not db then
        BB.current = BB.current or BB.NormalizeConfig(BB.CreateDefaultConfig())
        return BB.current
    end
    local st = BB.CurrentSetup()
    if BB.current and st.cfg == BB.current then return BB.current end
    st.cfg = BB.NormalizeConfig(st.cfg)
    BB.current = st.cfg
    return BB.current
end

-- Saves a look into this character's setup and draws it on every buff bar
-- at once.
function BB.SetConfig(cfg)
    local db = SavedDB()
    if not db then return end
    local st = BB.CurrentSetup()
    st.cfg = BB.NormalizeConfig(cfg)
    BB.ApplyAll()
end

--------------------------------------------------------------------------
-- Reading the game's bars
--------------------------------------------------------------------------

-- Returns the Tracked Bars viewer, or nil.
function BB.Viewer()
    local v = _G[BB.VIEWER]
    return type(v) == "table" and v or nil
end

-- Returns the viewer's item frames as a list (none when it has none).
function BB.Items(viewer)
    viewer = viewer or BB.Viewer()
    if not (viewer and type(viewer.GetItemFrames) == "function") then return {} end
    local ok, a = pcall(viewer.GetItemFrames, viewer)
    if not ok or type(a) ~= "table" then return {} end
    if a.GetObjectType then return { a } end
    return a
end

-- Returns an item frame's status bar, its icon frame and icon texture,
-- and its name, time and stack texts, found by the names the game uses.
local function Parts(item)
    local bar = type(item.Bar) == "table" and item.Bar or nil
    local iconFrame = type(item.Icon) == "table" and item.Icon or nil
    local iconTex = iconFrame
    if iconFrame and type(iconFrame.Icon) == "table" then iconTex = iconFrame.Icon end
    local name = bar and type(bar.Name) == "table" and bar.Name or nil
    local time = bar and type(bar.Duration) == "table" and bar.Duration or nil
    local stacks = iconFrame and type(iconFrame.Applications) == "table" and iconFrame.Applications or nil
    if not stacks and type(item.GetApplicationsFontString) == "function" then
        local ok, fs = pcall(item.GetApplicationsFontString, item)
        if ok and type(fs) == "table" then stacks = fs end
    end
    return bar, iconFrame, iconTex, name, time, stacks
end
BB._Parts = Parts

-- Returns true when the frame is drawn on screen.
local function Visible(f)
    local ok, v = pcall(f.IsVisible, f)
    return ok and v == true
end

--------------------------------------------------------------------------
-- Overlays
-- One per item frame of the viewer, kept for the item frame's life (the
-- game reuses them), each built the first time the look is on.
--------------------------------------------------------------------------

BB.overlays = {}

-- Builds the overlay pieces for an item frame, on the screen frame (or
-- on parent, for a sample bar).
-- Returns the spell ID of the buff a game buff bar shows, from its
-- Cooldown Manager entry, or nil (also when the game hides it).
function BB.ItemSpellID(item)
    local T = CD.Tracker
    if not (T and T.GetCDMInfo and T.CDMDisplaySpell) or type(item) ~= "table" or type(item.GetCooldownID) ~= "function" then return nil end
    local ok, cid = pcall(item.GetCooldownID, item)
    if not ok or type(cid) ~= "number" or (issecretvalue and issecretvalue(cid)) then return nil end
    local info = T.GetCDMInfo(cid)
    local spellID = info and T.CDMDisplaySpell(info)
    if type(spellID) ~= "number" then return nil end
    return spellID
end

-- Shows the buff's tooltip beside a live overlay, when the look's
-- tooltip setting allows it now.
local function OverlayEnter(o)
    local cfg = BB.GetConfig()
    if not (CD.Tracker and CD.Tracker.TooltipAllowed and CD.Tracker.TooltipAllowed(cfg.tooltips)) then return end
    local spellID = BB.ItemSpellID(o.item)
    if spellID then CD.Tracker.ShowEntryTooltip(o, { kind = "BUFF", spellID = spellID }) end
end

-- Lets a live overlay take the pointer's movement (never clicks) for its
-- tooltip, or not.
function BB.SetOverlayMouse(o, on)
    o:EnableMouse(false)
    pcall(o.SetMouseMotionEnabled, o, on and true or false)
    pcall(o.SetMouseClickEnabled, o, false)
end

local function NewOverlay(item, parent)
    local o = CreateFrame("Frame", nil, parent or UIParent)
    o.isNyxOverlay = true
    o.item = item
    if not parent then
        o:SetScript("OnEnter", OverlayEnter)
        o:SetScript("OnLeave", function(self) if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
    end
    -- The bar area: background, background art and the frame.
    o.box = CreateFrame("Frame", nil, o)
    o.bg = o.box:CreateTexture(nil, "BACKGROUND", nil, 0)
    o.bg:SetAllPoints(o.box)
    o.bgArt = o.box:CreateTexture(nil, "BACKGROUND", nil, 1)
    o.bgArt:SetAllPoints(o.box)
    o.border = AV.NewBarBorder(o.box)
    -- The invisible status bar that the game's value moves.
    o.sb = CreateFrame("StatusBar", nil, o.box)
    o.sb:SetAllPoints(o.box)
    o.sb:SetStatusBarTexture(BB.WHITE)
    o.sb:SetMinMaxValues(0, 1)
    o.sb:SetValue(1)
    o.sb:SetAlpha(0)
    -- The fill: a clipping frame that covers the filled part of the
    -- status bar, holding the colored fill and the fill picture.
    o.clip = CreateFrame("Frame", nil, o.box)
    pcall(o.clip.SetClipsChildren, o.clip, true)
    o.fill = o.clip:CreateTexture(nil, "ARTWORK", nil, 0)
    o.fill:SetTexture(BB.WHITE)
    o.fill:SetAllPoints(o.box)
    o.fillArt = o.clip:CreateTexture(nil, "ARTWORK", nil, 1)
    o.fillArt:Hide()
    -- The other half of a bar that fills from the middle out: a second
    -- invisible status bar, filling the other way, with its own clip,
    -- fill and fill picture.
    o.sb2 = CreateFrame("StatusBar", nil, o.box)
    o.sb2:SetStatusBarTexture(BB.WHITE)
    o.sb2:SetMinMaxValues(0, 1)
    o.sb2:SetValue(1)
    o.sb2:SetAlpha(0)
    o.sb2:Hide()
    o.clip2 = CreateFrame("Frame", nil, o.box)
    pcall(o.clip2.SetClipsChildren, o.clip2, true)
    o.fill2 = o.clip2:CreateTexture(nil, "ARTWORK", nil, 0)
    o.fill2:SetTexture(BB.WHITE)
    o.fill2:SetAllPoints(o.box)
    o.fillArt2 = o.clip2:CreateTexture(nil, "ARTWORK", nil, 1)
    o.fillArt2:Hide()
    o.clip2:Hide()
    -- The top: spark and text.
    o.top = CreateFrame("Frame", nil, o.box)
    o.top:SetAllPoints(o.box)
    o.spark = o.top:CreateTexture(nil, "OVERLAY")
    o.spark:SetTexture(BB.SPARK)
    o.spark:SetBlendMode("ADD")
    o.spark2 = o.top:CreateTexture(nil, "OVERLAY")
    o.spark2:SetTexture(BB.SPARK)
    o.spark2:SetBlendMode("ADD")
    o.spark2:Hide()
    o.name = o.top:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    o.name:SetPoint("LEFT", o.box, "LEFT", 4, 0)
    o.name:SetJustifyH("LEFT")
    o.time = o.top:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    o.time:SetPoint("RIGHT", o.box, "RIGHT", -4, 0)
    o.time:SetJustifyH("RIGHT")
    o.name:SetPoint("RIGHT", o.time, "LEFT", -4, 0)
    -- Two name texts: o.nameFlat for lying bars, never turned, and
    -- o.nameUp for upright bars, turned a quarter once, here. o.name is the
    -- one in use. A text is never turned back and forth, because a text
    -- the game has drawn and is then turned can stop showing until a
    -- reload.
    o.nameFlat = o.name
    o.nameUp = o.top:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    o.nameUp.turned = pcall(o.nameUp.SetRotation, o.nameUp, math.pi / 2)
    o.nameUp:SetWordWrap(false)
    o.nameUp:SetJustifyH("CENTER")
    o.nameUp:Hide()
    -- A hidden text of the same font, never shown, that measures a buff's
    -- name when the copy on the bar is hidden from addons (BB.NameWidth).
    o.nameMeasure = o.top:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    -- Placed and shown, but fully see-through: the game measures a text
    -- that is drawn, and never shows this one.
    o.nameMeasure:SetPoint("CENTER", o.top, "CENTER", 0, 0)
    o.nameMeasure:SetAlpha(0)
    -- The icon: a backing and a copy of the picture (for a round icon),
    -- and the border, ring and glow on an icon body like a tracker icon's.
    o.icon = CreateFrame("Frame", nil, o)
    o.iconBack = o.icon:CreateTexture(nil, "BACKGROUND")
    o.iconBack:SetAllPoints(o.icon)
    o.iconCopy = o.icon:CreateTexture(nil, "ARTWORK")
    -- Inset from the round backing, so a solid rim in the background
    -- color rings the picture and covers anything at the circle's edge.
    o.iconCopy:SetPoint("TOPLEFT", o.icon, "TOPLEFT", BB.ROUND_RIM, -BB.ROUND_RIM)
    o.iconCopy:SetPoint("BOTTOMRIGHT", o.icon, "BOTTOMRIGHT", -BB.ROUND_RIM, BB.ROUND_RIM)
    -- The picture is zoomed in (BB.ROUND_ZOOM) past its own border, so the
    -- edge many icons have built in does not show inside the circle.
    local cut = (1 - 1 / BB.ROUND_ZOOM) / 2 + 0.08 / BB.ROUND_ZOOM
    pcall(o.iconCopy.SetTexCoord, o.iconCopy, cut, 1 - cut, cut, 1 - cut)
    if type(o.icon.CreateMaskTexture) == "function" then
        local ok, m = pcall(o.icon.CreateMaskTexture, o.icon)
        if ok and m then
            pcall(m.SetTexture, m, BB.ROUND_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
            m:SetAllPoints(o.icon)
            pcall(o.iconBack.AddMaskTexture, o.iconBack, m)
            local ok2, m2 = pcall(o.icon.CreateMaskTexture, o.icon)
            if ok2 and m2 then
                pcall(m2.SetTexture, m2, BB.ROUND_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
                m2:SetAllPoints(o.iconCopy)
                pcall(o.iconCopy.AddMaskTexture, o.iconCopy, m2)
            end
        end
    end
    -- A square copy of the picture, for bars NyxStudio lines up itself
    -- (the game's own icon stays where the game put it, invisible).
    o.iconSquare = o.icon:CreateTexture(nil, "ARTWORK")
    o.iconSquare:SetAllPoints(o.icon)
    pcall(o.iconSquare.SetTexCoord, o.iconSquare, 0.08, 0.92, 0.08, 0.92)
    o.iconSquare:Hide()
    o.stacks = o.icon:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    o.stacks:SetPoint("BOTTOMRIGHT", o.icon, "BOTTOMRIGHT", -1, 1)
    o.iconBody = { body = o.icon }
    o:Hide()
    return o
end

-- Returns the overlay for an item frame, creating it on first use.
local function OverlayFor(item)
    local o = BB.overlays[item]
    if not o then
        o = NewOverlay(item)
        BB.overlays[item] = o
    end
    return o
end
BB._OverlayFor = OverlayFor

-- Returns the player's class color as r, g, b, or nil.
function BB.ClassRGB()
    if not UnitClass then return nil end
    local _, class = UnitClass("player")
    if not class then return nil end
    local c = C_ClassColor and C_ClassColor.GetClassColor and C_ClassColor.GetClassColor(class)
    if not c and RAID_CLASS_COLORS then c = RAID_CLASS_COLORS[class] end
    if not c or type(c.r) ~= "number" then return nil end
    return c.r, c.g, c.b
end

-- Returns the look's fill color as { r, g, b, a }: the class color (with
-- fillColor's alpha) while classColor is on, else fillColor.
function BB.FillColor(cfg)
    local c = cfg.fillColor or { 1, 1, 1, 1 }
    if cfg.classColor then
        local r, g, b = BB.ClassRGB()
        if r then return { r, g, b, c[4] or 1 } end
    end
    return c
end

-- Returns r, g, b, a of a color with the fill opacity.
local function FillRGBA(c, cfg)
    return c[1] or 1, c[2] or 1, c[3] or 1, (c[4] or 1) * (cfg.fillOpacity or 1)
end

-- Returns the highest frame level of a frame and the frames inside it
-- (three levels down). The game's bar and icon sit on their own frames
-- inside the item frame, above the item frame's own level.
local function TopLevel(frame, depth)
    local okL, top = pcall(frame.GetFrameLevel, frame)
    top = okL and type(top) == "number" and top or 0
    if (depth or 0) >= 3 or type(frame.GetChildren) ~= "function" then return top end
    local okC, kids = pcall(function() return { frame:GetChildren() } end)
    for _, kid in ipairs(okC and kids or {}) do
        local lv = TopLevel(kid, (depth or 0) + 1)
        if lv > top then top = lv end
    end
    return top
end
BB._TopLevel = TopLevel

-- The game's own bar (fill, background, name and time) under each
-- overlay is made invisible while the look is on, so it does not show
-- through; only its opacity changes, so its value and text are still
-- read. BB.hiddenBars holds the bars made invisible.
BB.hiddenBars = setmetatable({}, { __mode = "k" })

local function HideGameBar(bar)
    if type(bar) ~= "table" or type(bar.SetAlpha) ~= "function" then return end
    local ok, a = pcall(bar.GetAlpha, bar)
    if ok and a ~= 0 then pcall(bar.SetAlpha, bar, 0) end
    BB.hiddenBars[bar] = true
end

-- Makes everything else the game draws on a bar's item frame invisible
-- (its own textures and its child frames other than the bar and the
-- icon, such as a debuff's border), for a round or hidden icon. Overlays
-- that are children of the item (sample bars) are left alone.
local function HideGameExtras(item)
    local okR, regions = pcall(function() return { item:GetRegions() } end)
    for _, r in ipairs(okR and regions or {}) do HideGameBar(r) end
    local okC, kids = pcall(function() return { item:GetChildren() } end)
    for _, k in ipairs(okC and kids or {}) do
        if k ~= item.Bar and k ~= item.Icon and not k.isNyxOverlay then HideGameBar(k) end
    end
end

-- Gives one game frame made invisible its opacity back.
local function ShowGameFrame(frame)
    if type(frame) ~= "table" or not BB.hiddenBars[frame] then return end
    pcall(frame.SetAlpha, frame, 1)
    BB.hiddenBars[frame] = nil
end

-- Gives every game bar made invisible its opacity back.
function BB.ShowGameBars()
    for bar in pairs(BB.hiddenBars) do pcall(bar.SetAlpha, bar, 1) end
    BB.hiddenBars = setmetatable({}, { __mode = "k" })
end

-- Returns true when NyxStudio lines the bars up itself (Layout page:
-- "Lined up by NyxStudio", or upright bars, which the game has not got).
function BB.IsCustom(cfg)
    return cfg.arrange == "CUSTOM" or cfg.orientation == "VERTICAL"
end

-- Makes the game's whole bar invisible (bar, icon and anything else on
-- its item frame), or gives the icon and the rest back.
local function CoverGame(item, bar, iconFrame, all, cfg)
    if not cfg.enabled then return end
    HideGameBar(bar)
    if all then
        HideGameBar(iconFrame)
        HideGameExtras(item)
    else
        ShowGameFrame(iconFrame)
        local okR, regions = pcall(function() return { item:GetRegions() } end)
        for _, r in ipairs(okR and regions or {}) do ShowGameFrame(r) end
        local okC, kids = pcall(function() return { item:GetChildren() } end)
        for _, k in ipairs(okC and kids or {}) do ShowGameFrame(k) end
    end
end

-- Returns the room the icon takes beside a bar NyxStudio lines up: its
-- size and the gap, or 0 when it is hidden or sits over the bar's middle.
function BB.IconGap(cfg)
    if cfg.hideIcon or cfg.iconPosition == "MIDDLE" then return 0 end
    return cfg.barThickness + BB.ICON_GAP
end

-- Lays out the overlay's own parts for a bar NyxStudio lines up: the
-- icon at the bar's start (left of a lying bar, under an upright one),
-- its end (right, or on top) or over its middle, and the bar beside it.
-- The overlay's place is set by BB.Arrange.
local function LayoutCustomShape(o, cfg)
    local len, thick = cfg.barLength, cfg.barThickness
    local icon = not cfg.hideIcon
    local gap = BB.IconGap(cfg)
    local place = cfg.iconPosition
    o.icon:ClearAllPoints()
    o.box:ClearAllPoints()
    o.icon:SetSize(thick, thick)
    if cfg.orientation == "VERTICAL" then
        o:SetSize(thick, len + gap)
        if place == "END" then
            o.icon:SetPoint("TOPLEFT", o, "TOPLEFT", 0, 0)
            o.box:SetPoint("TOPLEFT", o, "TOPLEFT", 0, -gap)
            o.box:SetPoint("BOTTOMRIGHT", o, "BOTTOMRIGHT", 0, 0)
        else
            o.icon:SetPoint(place == "MIDDLE" and "CENTER" or "BOTTOMLEFT", o, place == "MIDDLE" and "CENTER" or "BOTTOMLEFT", 0, 0)
            o.box:SetPoint("TOPLEFT", o, "TOPLEFT", 0, 0)
            o.box:SetPoint("BOTTOMRIGHT", o, "BOTTOMRIGHT", 0, gap)
        end
    else
        o:SetSize(len + gap, thick)
        if place == "END" then
            o.icon:SetPoint("TOPRIGHT", o, "TOPRIGHT", 0, 0)
            o.box:SetPoint("TOPLEFT", o, "TOPLEFT", 0, 0)
            o.box:SetPoint("BOTTOMRIGHT", o, "BOTTOMRIGHT", -gap, 0)
        else
            o.icon:SetPoint(place == "MIDDLE" and "CENTER" or "TOPLEFT", o, place == "MIDDLE" and "CENTER" or "TOPLEFT", 0, 0)
            o.box:SetPoint("TOPLEFT", o, "TOPLEFT", gap, 0)
            o.box:SetPoint("BOTTOMRIGHT", o, "BOTTOMRIGHT", 0, 0)
        end
    end
    return icon
end

-- Lays out the overlay's parts over the game's bar with the icon moved
-- to the bar's right end or over its middle: the bar starts where the
-- game's icon was, and the icon keeps the game icon's size.
local function LayoutGameMoved(o, bar, iconFrame, place)
    local size = 0
    pcall(function() local v = iconFrame:GetWidth(); if type(v) == "number" then size = v end end)
    if size <= 0 then pcall(function() local v = bar:GetHeight(); if type(v) == "number" then size = v end end) end
    o.box:SetPoint("LEFT", iconFrame, "LEFT", 0, 0)
    o.box:SetPoint("TOP", bar, "TOP", 0, 0)
    o.box:SetPoint("BOTTOM", bar, "BOTTOM", 0, 0)
    o.icon:SetSize(size, size)
    if place == "END" then
        o.box:SetPoint("RIGHT", bar, "RIGHT", -(size + BB.ICON_GAP), 0)
        o.icon:SetPoint("RIGHT", bar, "RIGHT", 0, 0)
    else
        o.box:SetPoint("RIGHT", bar, "RIGHT", 0, 0)
        o.icon:SetPoint("CENTER", o.box, "CENTER", 0, 0)
    end
end

-- Points a status bar's clip at its filled part.
local function ClipTo(clip, sb)
    local tex = sb:GetStatusBarTexture()
    clip:ClearAllPoints()
    if tex then
        clip:SetPoint("TOPLEFT", tex, "TOPLEFT", 0, 0)
        clip:SetPoint("BOTTOMRIGHT", tex, "BOTTOMRIGHT", 0, 0)
    else
        clip:SetAllPoints(sb)
    end
    return tex
end

-- Sets the invisible status bars up for the fill direction: one bar
-- over the whole box, or for "from the middle out" two half bars that
-- fill away from the middle. Lying bars fill from the left (Forward) or
-- the right; upright bars from the bottom or the top.
local function LayoutFill(o, cfg)
    local vertical = cfg.orientation == "VERTICAL"
    local center = cfg.growth == "CENTER"
    for _, sb in ipairs({ o.sb, o.sb2 }) do
        pcall(sb.SetOrientation, sb, vertical and "VERTICAL" or "HORIZONTAL")
        sb:ClearAllPoints()
    end
    if center then
        if vertical then
            o.sb:SetPoint("TOPLEFT", o.box, "TOPLEFT", 0, 0)
            o.sb:SetPoint("BOTTOMRIGHT", o.box, "RIGHT", 0, 0)
            o.sb2:SetPoint("TOPLEFT", o.box, "LEFT", 0, 0)
            o.sb2:SetPoint("BOTTOMRIGHT", o.box, "BOTTOMRIGHT", 0, 0)
        else
            o.sb:SetPoint("TOPLEFT", o.box, "TOP", 0, 0)
            o.sb:SetPoint("BOTTOMRIGHT", o.box, "BOTTOMRIGHT", 0, 0)
            o.sb2:SetPoint("TOPLEFT", o.box, "TOPLEFT", 0, 0)
            o.sb2:SetPoint("BOTTOMRIGHT", o.box, "BOTTOM", 0, 0)
        end
        -- The first half grows toward the right (or up), the second
        -- toward the left (or down).
        pcall(o.sb.SetReverseFill, o.sb, false)
        pcall(o.sb2.SetReverseFill, o.sb2, true)
        o.sb2:Show()
    else
        o.sb:SetAllPoints(o.box)
        pcall(o.sb.SetReverseFill, o.sb, cfg.growth == "REVERSE")
        o.sb2:Hide()
    end
    local tex = ClipTo(o.clip, o.sb)
    local tex2 = center and ClipTo(o.clip2, o.sb2) or nil
    o.clip2:SetShown(center)
    return tex, tex2
end

-- Draws the fill color (or blend) and the fill picture on one clip's
-- textures.
local function PaintFill(fill, art, clip, o, cfg, swap)
    fill:SetTexture(BB.WHITE)
    local r, g, b, a = FillRGBA(BB.FillColor(cfg), cfg)
    if cfg.blend and type(fill.SetGradient) == "function" and type(CreateColor) == "function" then
        local r2, g2, b2, a2 = FillRGBA(cfg.fillTo, cfg)
        local from, to = CreateColor(r, g, b, a), CreateColor(r2, g2, b2, a2)
        if swap then from, to = to, from end
        fill:SetVertexColor(1, 1, 1, 1)
        pcall(fill.SetGradient, fill, cfg.gradientDir, from, to)
    else
        pcall(fill.SetGradient, fill, "HORIZONTAL", CreateColor and CreateColor(1, 1, 1, 1) or nil, CreateColor and CreateColor(1, 1, 1, 1) or nil)
        fill:SetVertexColor(r, g, b, a)
    end
    art:ClearAllPoints()
    if cfg.fillArtMode == "STATIC" then
        art:SetAllPoints(clip)
    else
        art:SetAllPoints(o.box)
    end
    AV.ApplyArtLayer(art, AV.ArtForBar(cfg.fillArt, cfg.orientation == "VERTICAL"))
    if cfg.fillArt then art:SetAlpha((cfg.fillArt.alpha or 1) * (cfg.fillOpacity or 1)) end
end

-- Puts a spark on the moving edge of a status bar's fill.
local function PlaceSpark(spark, tex, vertical, reverse, o, cfg)
    spark:ClearAllPoints()
    if not tex then spark:Hide() return end
    local edge
    if vertical then edge = reverse and "BOTTOM" or "TOP" else edge = reverse and "LEFT" or "RIGHT" end
    spark:SetPoint("CENTER", tex, edge, 0, 0)
    local across = 20
    pcall(function()
        local v = vertical and o.box:GetWidth() or o.box:GetHeight()
        if type(v) == "number" and v > 0 then across = v end
    end)
    local thick = BB.SPARK_WIDTH * (cfg.sparkSize == "THICK" and BB.SPARK_THICK or 1)
    local a, b = BB.SPARK_LINE_START, BB.SPARK_LINE_END
    pcall(spark.SetRotation, spark, 0)
    if vertical then
        -- A quarter turn by texture coordinates (corners upper left, lower
        -- left, upper right, lower right): the line runs across the bar.
        spark:SetSize(across, thick)
        spark:SetTexCoord(0, a, 1, a, 0, b, 1, b)
    else
        spark:SetSize(thick, across)
        spark:SetTexCoord(0, 1, a, b)
    end
    local c = cfg.sparkColor or { 1, 1, 1, 1 }
    spark:SetVertexColor(c[1] or 1, c[2] or 1, c[3] or 1, 1)
    spark:SetShown(cfg.spark and true or false)
end

-- Places the overlay and draws the look on it. It sits above everything
-- the game draws for that bar, so the game's own bar does not show
-- through. With the game's arrangement it covers the game's bar; when
-- NyxStudio lines the bars up (BB.IsCustom) it has its own shape and
-- BB.Arrange places it.
local function Layout(o, cfg)
    local item = o.item
    local bar, iconFrame = Parts(item)
    local preview = o:GetParent() == item
    local custom = BB.IsCustom(cfg)
    if not preview then BB.SetOverlayMouse(o, cfg.tooltips ~= "NONE") end
    pcall(function()
        if preview then return end
        o:SetFrameStrata(item:GetFrameStrata())
        o:SetFrameLevel(math.min(9000, TopLevel(item) + 2))
    end)
    local round = cfg.iconShape == "ROUND"
    local showIcon, moved
    if custom then
        CoverGame(item, bar, iconFrame, true, cfg)
        showIcon = LayoutCustomShape(o, cfg)
        o.placed = nil
        if preview then BB.PlacePreview(o, cfg) end
    else
        if preview then o:SetScale(1) end
        o:ClearAllPoints()
        o:SetAllPoints(item)
        moved = cfg.iconPosition ~= "START" and bar ~= nil and iconFrame ~= nil
        CoverGame(item, bar, iconFrame, round or cfg.hideIcon or moved, cfg)
        o.box:ClearAllPoints()
        o.icon:ClearAllPoints()
        if moved then
            LayoutGameMoved(o, bar, iconFrame, cfg.iconPosition)
        else
            o.box:SetAllPoints(bar or item)
            if iconFrame then o.icon:SetAllPoints(iconFrame) end
        end
        showIcon = iconFrame ~= nil
    end
    pcall(o.box.SetFrameLevel, o.box, o:GetFrameLevel() + 1)
    pcall(o.clip.SetFrameLevel, o.clip, o.box:GetFrameLevel() + 1)
    pcall(o.clip2.SetFrameLevel, o.clip2, o.box:GetFrameLevel() + 1)
    pcall(o.top.SetFrameLevel, o.top, o.box:GetFrameLevel() + 3)
    -- The icon sits above the bar and its text, for an icon over the middle.
    pcall(o.icon.SetFrameLevel, o.icon, o.box:GetFrameLevel() + 4)

    -- Fill direction.
    local vertical = cfg.orientation == "VERTICAL"
    local tex, tex2 = LayoutFill(o, cfg)

    -- Background.
    local c = cfg.bgColor
    o.bg:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
    AV.ApplyArtLayer(o.bgArt, AV.ArtForBar(cfg.bgArt, cfg.orientation == "VERTICAL"))

    -- Fill color (or blend) and picture. A blend runs from the fill's
    -- start: swapped for a reversed lying bar; for the middle-out halves
    -- the colors are the same on both, so the blend spans the whole bar.
    local swap = cfg.growth == "REVERSE" and cfg.gradientDir == (vertical and "VERTICAL" or "HORIZONTAL")
    if vertical and cfg.growth ~= "REVERSE" and cfg.gradientDir == "VERTICAL" then swap = true end
    PaintFill(o.fill, o.fillArt, o.clip, o, cfg, swap)
    if tex2 then PaintFill(o.fill2, o.fillArt2, o.clip2, o, cfg, swap) else o.fillArt2:Hide() end

    -- Frame.
    local fc = BB.FillColor(cfg)
    local fr, fg, fb = fc[1], fc[2], fc[3]
    local er, eg, eb, ea = AV.BorderColor(cfg, fr, fg, fb)
    o.border:Apply(cfg.edgeStyle, o.box, cfg.edgeSize, er, eg, eb, ea)

    -- Sparks on the moving edges.
    if cfg.growth == "CENTER" then
        PlaceSpark(o.spark, tex, vertical, false, o, cfg)
        PlaceSpark(o.spark2, tex2, vertical, true, o, cfg)
    else
        PlaceSpark(o.spark, tex, vertical, cfg.growth == "REVERSE", o, cfg)
        o.spark2:Hide()
    end

    -- Text. An upright bar has the time at its top and the name on its
    -- side below it, reading bottom to top or top to bottom.
    local tc = cfg.textColor
    local was = o.name
    o.name = vertical and o.nameUp or o.nameFlat
    if was ~= o.name then
        was:Hide()
        pcall(function() o.name:SetText(was:GetText()) end)
    end
    o.name:SetTextColor(tc[1], tc[2], tc[3], tc[4] or 1)
    o.time:SetTextColor(tc[1], tc[2], tc[3], tc[4] or 1)
    o.name:ClearAllPoints()
    o.time:ClearAllPoints()
    if vertical then
        o.time:SetPoint("TOP", o.box, "TOP", 0, -3)
        o.time:SetJustifyH("CENTER")
        -- Upright bars are always lined up by NyxStudio, so the bar's
        -- length is the setting (the box may not be measured yet).
        local long = cfg.barLength or 0
        local room = cfg.showTime and BB.NAME_TIME_ROOM or 0
        local turned = o.nameUp.turned
        -- The stretch of the bar the name may use: from 4 pixels above the
        -- bottom to 4 below the time.
        o.nameSpan = { low = -long / 2 + 4, high = long / 2 - room - 4, start = "MIDDLE" }
        o.nameKey = nil
        BB.PlaceUprightName(o)
        o.name:SetShown(cfg.showName and turned)
    else
        o.nameSpan = nil
        -- One line: a name longer than its room is cut off with "...",
        -- as on upright bars, never wrapped onto a second line.
        o.name:SetWidth(0)
        o.name:SetWordWrap(false)
        pcall(o.name.SetMaxLines, o.name, 1)
        o.time:SetPoint("RIGHT", o.box, "RIGHT", -4, 0)
        o.time:SetJustifyH("RIGHT")
        -- Name across the bar: Left from the left end, Right up to the
        -- time, Center in the bar's middle (with the time's room kept on
        -- both sides, so it is centered and never runs under the time).
        local align = cfg.nameAlign or "CENTER"
        if align == "CENTER" then
            local room = cfg.showTime and BB.NAME_TIME_ROOM + 4 or 4
            o.name:SetPoint("LEFT", o.box, "LEFT", room, 0)
            o.name:SetPoint("RIGHT", o.box, "RIGHT", -room, 0)
        else
            o.name:SetPoint("LEFT", o.box, "LEFT", 4, 0)
            if cfg.showTime then o.name:SetPoint("RIGHT", o.time, "LEFT", -4, 0) else o.name:SetPoint("RIGHT", o.box, "RIGHT", -4, 0) end
        end
        o.name:SetJustifyH(align)
        o.name:SetShown(cfg.showName)
    end
    o.time:SetShown(cfg.showTime)

    -- Icon. With the game's arrangement a square icon is the game's own
    -- picture; a round one (or a hidden one) is drawn by NyxStudio on a
    -- round backing in the bar's background color. Bars NyxStudio lines
    -- up always draw their own copy.
    if showIcon then
        local size = 30
        pcall(function() local v = o.icon:GetWidth(); if type(v) == "number" and v > 0 then size = v end end)
        local own = not cfg.hideIcon
        o.iconBack:SetShown(own and round)
        o.iconBack:SetColorTexture(c[1], c[2], c[3], 1)
        o.iconCopy:SetShown(own and round)
        o.iconSquare:SetShown(own and (custom or moved) and not round)
        o.iconBody.baseSize = size
        if not cfg.hideIcon then
            CD.Tracker.ApplyItemStyle(o.iconBody, cfg)
        elseif o.iconBody.style then
            CD.Tracker.ApplyItemStyle(o.iconBody, setmetatable({ showBorder = false, showRing = false, ringGlow = "NONE" }, { __index = cfg }))
        end
        o.icon:Show()
    else
        o.icon:Hide()
    end
end
BB._Layout = Layout

-- Hands the game bar's value and range to the overlay's status bar,
-- untouched, so a hidden value still moves the edge.
local function CopyValue(o)
    local bar = o.item.Bar
    if type(bar) ~= "table" then return end
    pcall(function() o.sb:SetMinMaxValues(bar:GetMinMaxValues()) end)
    pcall(function() o.sb:SetValue(bar:GetValue()) end)
    if o.sb2:IsShown() then
        pcall(function() o.sb2:SetMinMaxValues(bar:GetMinMaxValues()) end)
        pcall(function() o.sb2:SetValue(bar:GetValue()) end)
    end
end
BB._CopyValue = CopyValue

-- Copies a font string's text (a hidden one too) into another.
local function CopyText(to, from)
    if not from then return end
    pcall(function() to:SetText(from:GetText()) end)
end

-- Returns true when v is a value the game hides from addons (a secret).
local function Secret(v)
    if type(issecretvalue) ~= "function" then return false end
    local ok, s = pcall(issecretvalue, v)
    return ok and s == true
end
BB._Secret = Secret

-- Returns the spell name of overlay o's buff when addons can read it,
-- else nil.
function BB.ReadableName(o)
    if not (C_Spell and C_Spell.GetSpellName) then return nil end
    local function Name(id)
        if type(id) ~= "number" or Secret(id) then return nil end
        local ok, n = pcall(C_Spell.GetSpellName, id)
        if ok and type(n) == "string" and n ~= "" and not Secret(n) then return n end
        return nil
    end
    -- The game's own entry for the bar's cooldown ID (seen readable in
    -- game, out of combat and in, December 6, 2026).
    local item = o.item
    if type(item) == "table" and type(item.GetCooldownID) == "function"
        and C_CooldownViewer and C_CooldownViewer.GetCooldownViewerCooldownInfo then
        local ok, cid = pcall(item.GetCooldownID, item)
        if ok and type(cid) == "number" and not Secret(cid) then
            local okI, info = pcall(C_CooldownViewer.GetCooldownViewerCooldownInfo, cid)
            if okI and type(info) == "table" then
                local n = Name(info.overrideSpellID) or Name(info.spellID)
                if n then return n end
            end
        end
    end
    return Name(BB.ItemSpellID and BB.ItemSpellID(item))
end

-- Returns the width of the name on overlay o's upright text, or nil when
-- it cannot be known. A readable name is measured on a hidden text that
-- is never turned (o.nameMeasure, same font). A name the
-- game hides (buff names in combat) is never measured or compared;
-- instead the buff's spell name, which addons can read, is measured with
-- a hidden text of the same font. Also returns the key the width belongs
-- to (the text, or the spell ID), so a change can be spotted.
function BB.NameWidth(o)
    local function Width(fs)
        local w
        pcall(function() w = (fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth()) or fs:GetStringWidth() end)
        if Secret(w) or type(w) ~= "number" or w <= 0 then return nil end
        return w
    end
    local text = o.name:GetText()
    if not Secret(text) then
        -- Measured on the hidden text, which is never turned: a turned
        -- text can report no width in game (seen December 6, 2026: every
        -- upright name then sat at the bar's bottom end).
        if o.nameMeasure and type(text) == "string" and text ~= "" then
            o.nameMeasure:SetText(text)
            local mw = Width(o.nameMeasure)
            if mw then return mw, text end
        end
        return Width(o.name), text
    end
    local name = BB.ReadableName(o)
    if not (name and o.nameMeasure) then return nil, false end
    o.nameMeasure:SetText(name)
    return Width(o.nameMeasure), name
end

-- Places the name of an upright bar (turned to read bottom to top) along
-- the bar as o.nameSpan says: at the span's bottom end, middle or top end.
-- The game turns a text around its own middle where it stands, so the
-- name's box is as long as the text (no longer than the span) and is
-- centered at the chosen spot. When the width cannot be known at all, the
-- name sits in the middle (a box the whole span, the text centered).
-- How far an upright name moves across its bar (pixels, + to the right),
-- to sit in the middle of the bar's thickness: -4, found in game with
-- /studio bbnudge and right at every bar thickness tried. BB.uprightNudge,
-- set for the session by /studio bbnudge (developer copy only), is used
-- instead while it is set.
BB.UPRIGHT_NAME_X = -4

-- Sets the session's upright-name nudge (a number, or nil for the
-- default) and draws every buff bar again, the preview included.
function BB.SetUprightNudge(n)
    BB.uprightNudge = tonumber(n)
    for _, o in pairs(BB.overlays or {}) do if o.nameSpan then BB.PlaceUprightName(o) end end
    if CD.Tab and CD.Tab.RefreshBuffBars then pcall(CD.Tab.RefreshBuffBars, CD.Tab) end
    if BB.ApplyAll then BB.ApplyAll() end
    return BB.uprightNudge or BB.UPRIGHT_NAME_X
end

function BB.PlaceUprightName(o)
    local span = o.nameSpan
    if not span then return end
    local avail = math.max(1, span.high - span.low)
    local tw, key = BB.NameWidth(o)
    o.nameKey = key
    o.name:ClearAllPoints()
    o.name:SetJustifyH("CENTER")
    local y = (span.low + span.high) / 2
    if tw then
        tw = math.min(avail, tw + 2)
        if span.start == "BOTTOM" then y = span.low + tw / 2
        elseif span.start == "TOP" then y = span.high - tw / 2 end
        o.name:SetWidth(tw)
    else
        o.name:SetWidth(avail)
    end
    o.name:SetPoint("CENTER", o.box, "CENTER", BB.uprightNudge or BB.UPRIGHT_NAME_X, y)
end

-- Copies the bar's name, time and stack count, and the icon's picture.
local function CopyTexts(o)
    local _, _, iconTex, name, time, stacks = Parts(o.item)
    if o.name:IsShown() then
        -- An upright bar shows the buff's spell name, which addons can
        -- read, when the game hides its own copy (in combat): the game
        -- draws a hidden text turned sideways in the wrong place. Lying
        -- bars always copy the game's text.
        local readable
        if o.nameSpan and name then
            local okT, t = pcall(name.GetText, name)
            if okT and Secret(t) then readable = BB.ReadableName(o) end
        end
        if readable then o.name:SetText(readable) else CopyText(o.name, name) end
        -- Placed again when the name (or, for a hidden name, the buff)
        -- changes. A hidden name is never compared itself.
        if o.nameSpan then
            local t = o.name:GetText()
            local key
            if Secret(t) then key = BB.ReadableName(o) or false else key = t end
            if key ~= o.nameKey then BB.PlaceUprightName(o) end
        end
    end
    if o.time:IsShown() then CopyText(o.time, time) end
    CopyText(o.stacks, stacks)
    if iconTex then
        if o.iconCopy:IsShown() then pcall(function() o.iconCopy:SetTexture(iconTex:GetTexture()) end) end
        if o.iconSquare:IsShown() then pcall(function() o.iconSquare:SetTexture(iconTex:GetTexture()) end) end
    end
end
BB._CopyTexts = CopyTexts

-- Returns where bar number k (from 0) goes when NyxStudio lines the bars
-- up: the overlay's point, the viewer's point and the offset. The first
-- bar sits at the game frame's corner the stack grows from (so moving
-- the game's buff bars in Edit Mode moves the whole stack); each next
-- one sits a bar's thickness and the spacing further on, and moves
-- sideways by Shift (a diagonal).
-- edge: "TOP" or "BOTTOM", the game frame's edge that stays put as its
-- bars come and go (the side it is anchored by; it grows from there).
-- The stack starts on that edge, so it does not jump when the game's
-- frame grows.
function BB.Slot(cfg, k, edge)
    local step = cfg.barThickness + cfg.spacing
    local side = k * cfg.shift
    local e = (edge == "BOTTOM") and "BOTTOM" or "TOP"
    if cfg.stack == "UP" then return e .. "LEFT", e .. "LEFT", side, k * step end
    if cfg.stack == "RIGHT" then return e .. "LEFT", e .. "LEFT", k * step, -side end
    if cfg.stack == "LEFT" then return e .. "RIGHT", e .. "RIGHT", -k * step, -side end
    return e .. "LEFT", e .. "LEFT", side, -k * step
end

-- Returns "BOTTOM" when the game's buff bar frame is anchored by a
-- bottom point (it grows upward, its bottom stays put), else "TOP".
function BB.FixedEdge(viewer)
    local ok, point = pcall(viewer.GetPoint, viewer, 1)
    if ok and type(point) == "string" and point:find("BOTTOM", 1, true) then return "BOTTOM" end
    return "TOP"
end

-- Returns the shown overlays in the game's order: top to bottom, then
-- left to right, as the game lays its bars out.
local function ShownInOrder()
    local list = {}
    for item, o in pairs(BB.overlays) do
        if o:IsShown() then list[#list + 1] = o end
    end
    local function Pos(o)
        local okT, t = pcall(o.item.GetTop, o.item)
        local okL, l = pcall(o.item.GetLeft, o.item)
        return (okT and type(t) == "number") and t or 0, (okL and type(l) == "number") and l or 0
    end
    table.sort(list, function(a, b)
        local ta, la = Pos(a)
        local tb, lb = Pos(b)
        if ta ~= tb then return ta > tb end
        if la ~= lb then return la < lb end
        return tostring(a) < tostring(b)
    end)
    return list
end
BB._ShownInOrder = ShownInOrder

-- Places every shown overlay when NyxStudio lines the bars up. A bar is
-- moved only when its place changes.
function BB.Arrange(cfg)
    if not BB.IsCustom(cfg) then return end
    local viewer = BB.Viewer()
    if not viewer then return end
    local edge = BB.FixedEdge(viewer)
    for k, o in ipairs(ShownInOrder()) do
        local slot = k - 1
        local key = edge .. slot
        if o.placed ~= key then
            local point, rel, x, y = BB.Slot(cfg, slot, edge)
            o:ClearAllPoints()
            o:SetPoint(point, viewer, rel, x, y)
            o.placed = key
            -- A turned name stays where it was drawn when its bar moves,
            -- so it is anchored again now and once more on the next frame.
            if o.nameSpan then
                BB.PlaceUprightName(o)
                if C_Timer and C_Timer.After then C_Timer.After(0, function() if o.nameSpan then BB.PlaceUprightName(o) end end) end
            end
        end
    end
end

-- Places a sample bar's overlay in the preview when NyxStudio lines the
-- bars up: the three sample bars sit where BB.Slot puts the first three
-- bars, drawn smaller (one scale for all three) when they do not fit the
-- preview area.
-- Returns the share the preview draws a look at so its three sample bars
-- fit the preview area (1 when they fit at full size), for an item.
function BB.PreviewScale(item, cfg)
    local gap = BB.IconGap(cfg)
    local bw, bh = cfg.barLength + gap, cfg.barThickness
    if cfg.orientation == "VERTICAL" then bw, bh = bh, bw end
    local minX, maxX, minY, maxY
    for n = 0, BB.PREVIEW_COUNT - 1 do
        local point, _, x, y = BB.Slot(cfg, n, "TOP")
        if point:find("RIGHT", 1, true) then x = x - bw end
        minX = math.min(minX or x, x)
        maxX = math.max(maxX or x + bw, x + bw)
        maxY = math.max(maxY or y, y)
        minY = math.min(minY or y - bh, y - bh)
    end
    local availW = BB.PREVIEW_W
    pcall(function() availW = item:GetWidth() end)
    return math.min(1, availW / math.max(1, maxX - minX), BB.PREVIEW_H / math.max(1, maxY - minY))
end

function BB.PlacePreview(o, cfg)
    local item = o.item
    local k = (item.previewIndex or 1) - 1
    local parent = item:GetParent()
    local gap = BB.IconGap(cfg)
    local bw, bh = cfg.barLength + gap, cfg.barThickness
    if cfg.orientation == "VERTICAL" then bw, bh = bh, bw end
    -- Each bar's top-left corner, y up, with the first bar's at 0, 0.
    local function Corner(n)
        local point, _, x, y = BB.Slot(cfg, n, "TOP")
        if point:find("RIGHT", 1, true) then x = x - bw end
        return x, y
    end
    local minX, maxX, minY, maxY
    for n = 0, BB.PREVIEW_COUNT - 1 do
        local x, y = Corner(n)
        minX = math.min(minX or x, x)
        maxX = math.max(maxX or x + bw, x + bw)
        maxY = math.max(maxY or y, y)
        minY = math.min(minY or y - bh, y - bh)
    end
    -- The look comes here already drawn smaller (BB.LayoutPreview), so
    -- the overlay is never scaled and its text keeps its size and place.
    local x, y = Corner(k)
    o:SetScale(1)
    o:ClearAllPoints()
    o:SetPoint("TOPLEFT", parent, "TOPLEFT", BB.PREVIEW_X + (x - minX), BB.PREVIEW_Y + (y - maxY))
end

-- Hides the game's buff bars (and so the look on them) while the look's
-- Visibility rules are not met and the NyxStudio window is closed, by
-- making the game's Tracked Bars frame see-through; puts its own
-- see-through back when they are met again, or the look is turned off.
-- Watches the game's Tracked Bars frame for its own see-through changes
-- (Edit Mode's Opacity) while a rule hides it: the new value is kept to
-- put back later, and the frame stays hidden. Hooked once, after the
-- game's own SetAlpha (hooksecurefunc), so nothing of the game's is
-- replaced.
local function GuardViewerAlpha(viewer)
    if BB.alphaGuarded == viewer or type(hooksecurefunc) ~= "function" then return end
    if not pcall(hooksecurefunc, viewer, "SetAlpha", function(self, a)
        if BB.settingAlpha or not BB.hiddenByRule then return end
        if type(a) == "number" and not (issecretvalue and issecretvalue(a)) and a > 0 then BB.viewerAlpha = a end
        BB.settingAlpha = true
        pcall(self.SetAlpha, self, 0)
        BB.settingAlpha = false
    end) then return end
    BB.alphaGuarded = viewer
end
BB._GuardViewerAlpha = GuardViewerAlpha

function BB.UpdateVisibility()
    local cfg = BB.GetConfig()
    local hide = cfg.enabled == true and AV.HiddenBySituation and AV.HiddenBySituation(cfg) or false
    hide = hide and true or false
    local viewer = BB.Viewer()
    if hide and not BB.hiddenByRule then
        BB.hiddenByRule = true
        if viewer then
            GuardViewerAlpha(viewer)
            local ok, a = pcall(viewer.GetAlpha, viewer)
            BB.viewerAlpha = (ok and type(a) == "number" and a > 0) and a or 1
            BB.settingAlpha = true
            pcall(viewer.SetAlpha, viewer, 0)
            BB.settingAlpha = false
        end
    elseif not hide and BB.hiddenByRule then
        BB.hiddenByRule = false
        if viewer then
            BB.settingAlpha = true
            pcall(viewer.SetAlpha, viewer, BB.viewerAlpha or 1)
            BB.settingAlpha = false
        end
        BB.viewerAlpha = nil
    end
    return hide
end
if AV.OnShowWhenChanged then AV.OnShowWhenChanged(function() BB.UpdateVisibility() end) end

-- Shows or hides an overlay with its item frame.
local function Track(o, cfg)
    local shown = cfg.enabled and not BB.hiddenByRule and Visible(o.item)
    o:SetShown(shown)
    if shown then
        pcall(function() o:SetAlpha(o.item:GetAlpha()) end)
    end
    return shown
end

--------------------------------------------------------------------------
-- Driver
--------------------------------------------------------------------------

local driver, scanTicker
local textClock = 0

-- Looks for item frames the overlays have not seen, and draws the look
-- on every overlay.
function BB.ApplyAll()
    local cfg = BB.GetConfig()
    BB.UpdateVisibility()
    if cfg.enabled then
        for _, item in ipairs(BB.Items()) do
            if type(item) == "table" and item.GetObjectType then OverlayFor(item) end
        end
    end
    for _, o in pairs(BB.overlays) do
        Layout(o, cfg)
        if Track(o, cfg) then
            CopyValue(o)
            CopyTexts(o)
        end
    end
    BB.StartDriver()
end

-- Runs every frame while the look is on: values every frame, text a few
-- times a second.
local function OnUpdate(_, elapsed)
    local cfg = BB.GetConfig()
    textClock = textClock + (elapsed or 0)
    local doText = textClock >= BB.TEXT_SECONDS
    if doText then textClock = 0 end
    for _, o in pairs(BB.overlays) do
        if Track(o, cfg) then
            CopyValue(o)
            if doText then CopyTexts(o) end
        end
    end
    if doText then BB.Arrange(cfg) end
end
BB._OnUpdate = OnUpdate

-- Finds item frames the overlays have not seen yet, and keeps every
-- shown overlay above its game bar (the game may raise a bar's frames).
local function Scan()
    local cfg = BB.GetConfig()
    BB.UpdateVisibility()
    if not cfg.enabled then return end
    for _, item in ipairs(BB.Items()) do
        if type(item) == "table" and item.GetObjectType and not BB.overlays[item] then
            Layout(OverlayFor(item), cfg)
        end
    end
    for item, o in pairs(BB.overlays) do
        if o:IsShown() then
            HideGameBar(item.Bar)
            if (cfg.iconShape == "ROUND" or cfg.hideIcon) and type(item.Icon) == "table" then HideGameBar(item.Icon) end
            local want = math.min(9000, TopLevel(item) + 2)
            if o:GetFrameLevel() ~= want then pcall(o.SetFrameLevel, o, want); Layout(o, cfg) end
        end
    end
end
BB._Scan = Scan

-- Starts the every-frame driver and the scan while the look is on, and
-- stops them (hiding every overlay) while it is off.
function BB.StartDriver()
    local on = BB.GetConfig().enabled
    if on then
        if not driver then
            driver = CreateFrame("Frame")
            driver:SetScript("OnUpdate", OnUpdate)
        end
        driver:Show()
        if not scanTicker and C_Timer and C_Timer.NewTicker then
            scanTicker = C_Timer.NewTicker(BB.SCAN_SECONDS, Scan)
        end
        BB.HookViewer()
    else
        if driver then driver:Hide() end
        if scanTicker then
            pcall(scanTicker.Cancel, scanTicker)
            scanTicker = nil
        end
        for _, o in pairs(BB.overlays) do o:Hide() end
        BB.ShowGameBars()
    end
end

--------------------------------------------------------------------------
-- The buff bar area in Move mode
-- The game's buff bars are an Edit Mode frame: NyxStudio does not move
-- them (that is Edit Mode's place, and moving them from addon code would
-- fight its saved layout). In Move mode a box (NyxStudioBuffBarArea)
-- shows where they are now, so other pieces can be placed against them;
-- it follows the game's frame, and other pieces can be attached to it.
-- It cannot be dragged.
--------------------------------------------------------------------------

BB.AREA_NAME = "NyxStudioBuffBarArea"
BB.AREA_LABEL = "Game's Buff Bars (move them in Edit Mode)"
-- The box's height when the game's frame has no bars to give it one.
BB.AREA_MIN_HEIGHT = 24

-- Returns the area box, creating it on first use, laid over the game's
-- buff bar frame as it is now. nil when the game has no such frame.
function BB.Area()
    local viewer = BB.Viewer()
    if not viewer then return nil end
    local a = BB.area
    if not a then
        a = CreateFrame("Frame", BB.AREA_NAME, UIParent)
        a:SetFrameStrata("BACKGROUND")
        a:EnableMouse(false)
        a:Hide()
        BB.area = a
    end
    a:ClearAllPoints()
    a:SetPoint("TOPLEFT", viewer, "TOPLEFT", 0, 0)
    a:SetPoint("TOPRIGHT", viewer, "TOPRIGHT", 0, 0)
    local h = 0
    pcall(function() local v = viewer:GetHeight(); if type(v) == "number" then h = v end end)
    a:SetHeight(math.max(h, BB.AREA_MIN_HEIGHT))
    return a
end

-- Shows the area box with its plate in Move mode, and hides it after.
function BB.ShowArea(on)
    local a = on and BB.Area() or BB.area
    if not a then return end
    if on then
        -- It takes the mouse in Move mode (so Attach to... can pick it); it
        -- sits in the lowest strata, so NyxStudio's own pieces over it
        -- are still dragged first.
        a:EnableMouse(true)
        a:Show()
        AV.UI.ShowMoverPlate(a, true, BB.AREA_LABEL)
    else
        AV.UI.ShowMoverPlate(a, false)
        a:EnableMouse(false)
        a:Hide()
    end
end

-- Lays the look on a bar as soon as the game hands it out, after the
-- game's own function has finished.
local hooked = false
function BB.HookViewer()
    if hooked then return end
    local viewer = BB.Viewer()
    if not (viewer and type(viewer.OnAcquireItemFrame) == "function" and type(hooksecurefunc) == "function") then return end
    hooked = pcall(hooksecurefunc, viewer, "OnAcquireItemFrame", function(_, item)
        pcall(function()
            local cfg = BB.GetConfig()
            if cfg.enabled and type(item) == "table" and item.GetObjectType then
                Layout(OverlayFor(item), cfg)
            end
        end)
    end) and true or false
end

-- Starts the buff bar look once the Cooldowns tool is on.
function BB.Init()
    BB.ApplyAll()
    -- The area box exists from login, so a piece attached to it finds it.
    pcall(BB.Area)
    if C_Timer and C_Timer.After then C_Timer.After(2, function() pcall(BB.Area) end) end
end

--------------------------------------------------------------------------
-- Preview
-- Sample bars made by NyxStudio, so the look can be seen before any buff
-- is up or on the Tracked Bars. A sample has the same parts the game's
-- bars have (Bar with Name and Duration, Icon with Icon), and its overlay
-- is built and drawn the same way, but kept apart from the live ones.
--------------------------------------------------------------------------

BB.PREVIEW_SECONDS = 12
-- Where the sample bars start in the preview (from the left panel's
-- top-left corner), how many there are, and the area they fit in when
-- NyxStudio lines them up.
BB.PREVIEW_X, BB.PREVIEW_Y = 20, -262
BB.PREVIEW_COUNT = 3
BB.PREVIEW_W, BB.PREVIEW_H = 220, 170

-- Makes a sample bar of width w and height h on a parent.
function BB.NewPreviewBar(parent, w, h)
    local item = CreateFrame("Frame", nil, parent)
    item:SetSize(w, h)
    item.Icon = CreateFrame("Frame", nil, item)
    item.Icon:SetSize(h, h)
    item.Icon:SetPoint("LEFT", item, "LEFT", 0, 0)
    item.Icon.Icon = item.Icon:CreateTexture(nil, "ARTWORK")
    item.Icon.Icon:SetAllPoints(item.Icon)
    item.Bar = CreateFrame("StatusBar", nil, item)
    item.Bar:SetPoint("TOPLEFT", item.Icon, "TOPRIGHT", 2, 0)
    item.Bar:SetPoint("BOTTOMRIGHT", item, "BOTTOMRIGHT", 0, 0)
    item.Bar:SetStatusBarTexture(BB.WHITE)
    item.Bar:SetStatusBarColor(1, 0.5, 0.1, 1)
    item.Bar:SetMinMaxValues(0, BB.PREVIEW_SECONDS)
    item.Bar.Name = item.Bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    item.Bar.Name:SetPoint("LEFT", item.Bar, "LEFT", 4, 0)
    item.Bar.Duration = item.Bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    item.Bar.Duration:SetPoint("RIGHT", item.Bar, "RIGHT", -4, 0)
    item.preview = NewOverlay(item, item)
    return item
end

-- Shows a buff on a sample bar: its name and icon, and a value that
-- counts down from the preview length, offset by start seconds.
function BB.SetPreviewBuff(item, name, icon, start)
    item.Bar.Name:SetText(name or "Buff")
    item.Icon.Icon:SetTexture(icon or 134400)
    item.offset = start or 0
end

-- Draws a look on a sample bar. When NyxStudio lines the bars up and the
-- three samples do not fit the preview, the look is drawn with its bar
-- length, thickness, spacing and shift made smaller (the text keeps its
-- size), rather than scaling the whole bar, which leaves turned text out
-- of place.
function BB.LayoutPreview(item, cfg)
    if BB.IsCustom(cfg) then
        local s = BB.PreviewScale(item, cfg)
        if s < 1 then
            cfg = setmetatable({
                barLength = math.max(8, cfg.barLength * s), barThickness = math.max(4, cfg.barThickness * s),
                spacing = (cfg.spacing or 0) * s, shift = (cfg.shift or 0) * s,
            }, { __index = cfg })
        end
    end
    Layout(item.preview, cfg)
end

-- Moves a sample bar to the given time and copies it into its overlay.
function BB.TickPreview(item, now)
    local left = BB.PREVIEW_SECONDS - ((now + (item.offset or 0)) % BB.PREVIEW_SECONDS)
    item.Bar:SetValue(left)
    item.Bar.Duration:SetText(("%d"):format(math.ceil(left)))
    local o = item.preview
    o:SetShown(item:IsVisible())
    CopyValue(o)
    CopyTexts(o)
end

--------------------------------------------------------------------------
-- Which buffs are on the Tracked Bars
--------------------------------------------------------------------------

-- The game's Cooldown Manager layout, read from its saved string
-- (C_CooldownViewer.GetLayoutData): a 2-character prefix, then base64 of
-- Deflate of CBOR. Inside, part 3 holds each layout by ID, and in it each
-- spec's table, whose [2] lists cooldown IDs by category: 0 Essential,
-- 1 Utility, 2 Tracked Buffs, 3 Tracked Bars, -1 and -2 not shown. A
-- cooldown ID in none of the lists sits in its default category. (Read in
-- game November 22, 2026; Blizzard does not document it.)
BB.CATEGORY_PLACES = { [3] = "BAR", [2] = "ICON", [1] = "NONE", [0] = "NONE", [-1] = "NONE", [-2] = "NONE" }

-- Returns this spec's category lists from the layout, or nil.
function BB.LayoutLists()
    local cv, eu = C_CooldownViewer, C_EncodingUtil
    if type(cv) ~= "table" or type(eu) ~= "table" or type(cv.GetLayoutData) ~= "function" then return nil end
    for _, n in ipairs({ "DecodeBase64", "DecompressString", "DeserializeCBOR" }) do
        if type(eu[n]) ~= "function" then return nil end
    end
    local ok, data = pcall(cv.GetLayoutData)
    if not ok or type(data) ~= "string" or (issecretvalue and issecretvalue(data)) or #data < 3 then return nil end
    local method = Enum and Enum.CompressionMethod and Enum.CompressionMethod.Deflate
    local ok2, raw = pcall(eu.DecodeBase64, data:sub(3))
    if not ok2 or type(raw) ~= "string" then return nil end
    local ok3, plain = pcall(eu.DecompressString, raw, method)
    if not ok3 or type(plain) ~= "string" then return nil end
    local ok4, t = pcall(eu.DeserializeCBOR, plain)
    if not ok4 or type(t) ~= "table" or type(t[3]) ~= "table" then return nil end
    -- Each layout (by layout ID) holds one entry, under a key that is the
    -- layout's own number, not the spec's (seen in game December 3, 2026:
    -- on a Vengeance Demon Hunter the entry under the spec's number was
    -- the Devourer layout). Each entry is { [1] = the spec's cooldown IDs
    -- in order, [2] = the category lists }. The entry for this spec is
    -- the one whose cooldown IDs are this spec's (most in common with the
    -- game's category sets for the spec).
    local mine = BB.SpecCooldownIDs()
    local best, bestScore = nil, 0
    for _, layout in pairs(t[3]) do
        if type(layout) == "table" then
            for _, entry in pairs(layout) do
                if type(entry) == "table" and type(entry[2]) == "table" then
                    local score = 0
                    if type(entry[1]) == "table" then
                        for _, id in pairs(entry[1]) do if mine[id] then score = score + 1 end end
                    end
                    for _, list in pairs(entry[2]) do
                        if type(list) == "table" then
                            for _, id in ipairs(list) do if mine[id] then score = score + 1 end end
                        end
                    end
                    if score > bestScore then best, bestScore = entry[2], score end
                end
            end
        end
    end
    return best
end

-- Returns this spec's cooldown IDs as a set, from the game's category
-- sets (learned and not).
function BB.SpecCooldownIDs()
    local out = {}
    local cv = C_CooldownViewer
    if type(cv) ~= "table" or type(cv.GetCooldownViewerCategorySet) ~= "function" then return out end
    for cat = 0, 3 do
        for _, all in ipairs({ false, true }) do
            local ok, ids = pcall(cv.GetCooldownViewerCategorySet, cat, all)
            if ok and type(ids) == "table" then
                for _, id in ipairs(ids) do out[id] = true end
            end
        end
    end
    return out
end

-- Returns { [cooldownID] = place } from the layout, or nil when it cannot
-- be read.
function BB.LayoutPlaces()
    local lists = BB.LayoutLists()
    if not lists then return nil end
    local places = {}
    for cat, list in pairs(lists) do
        if type(list) == "table" then
            for _, id in ipairs(list) do places[id] = BB.CATEGORY_PLACES[cat] or "NONE" end
        end
    end
    return places
end

-- Returns { [cooldownID] = place } for the spec's buffs in their default
-- categories (Tracked Buffs as ICON, Tracked Bars as BAR).
local function DefaultPlaces()
    local out = {}
    local cv = C_CooldownViewer
    if type(cv) ~= "table" or type(cv.GetCooldownViewerCategorySet) ~= "function" then return out end
    for cat, place in pairs({ [2] = "ICON", [3] = "BAR" }) do
        local ok, ids = pcall(cv.GetCooldownViewerCategorySet, cat, false)
        if ok and type(ids) == "table" then
            for _, id in ipairs(ids) do out[id] = place end
        end
    end
    return out
end

-- Returns the current spec's Cooldown Manager buffs, each with where the
-- game shows it: { cooldownID, spellID, name, icon, place }, where place
-- is "BAR" (on Tracked Bars), "ICON" (on Tracked Buffs, as an icon) or
-- "NONE" (not shown, so not readable in combat), by place and then name.
-- The place comes from the layout; when it cannot be read, from which
-- viewer the buff's frame is in (frames exist only for some buffs).
function BB.GetBuffStatus()
    local T = CD.Tracker
    local out = {}
    if not (T and T.GetCDMBuffIDs) then return out end
    local places = BB.LayoutPlaces()
    local defaults = places and DefaultPlaces() or nil
    -- The cooldown IDs the Tracked Bars viewer has frames for.
    local onBars = {}
    for _, item in ipairs(BB.Items()) do
        if type(item) == "table" and type(item.GetCooldownID) == "function" then
            local ok, cid = pcall(item.GetCooldownID, item)
            if ok and type(cid) == "number" and not (issecretvalue and issecretvalue(cid)) then onBars[cid] = true end
        end
    end
    for _, id in ipairs(T.GetCDMBuffIDs()) do
        local info = T.GetCDMInfo(id)
        local spellID = T.CDMDisplaySpell(info)
        local name = spellID and T.GetSpellName(spellID)
        if name and info.isKnown ~= false then
            -- A frame of the game's own viewers decides first: it is
            -- where the game really shows the buff. (The layout data can
            -- hold more than one layout for a spec, and the one read may
            -- not be the one in use: seen December 3, 2026, Immolation
            -- Aura and Frailty on Tracked Bars listed as icons.)
            local place
            local frame, viewer = T.FindCDMFrame(id)
            if onBars[id] then
                place = "BAR"
            elseif frame then
                place = (viewer == BB.Viewer()) and "BAR" or "ICON"
            elseif places then
                place = places[id] or defaults[id] or "NONE"
            else
                place = "NONE"
            end
            table.insert(out, { cooldownID = id, spellID = spellID, name = name, icon = T.GetSpellIcon(spellID), place = place })
        end
    end
    local order = { BAR = 1, ICON = 2, NONE = 3 }
    table.sort(out, function(a, b)
        if order[a.place] ~= order[b.place] then return order[a.place] < order[b.place] end
        return a.name < b.name
    end)
    return out
end

--------------------------------------------------------------------------
-- The game's Cooldown Settings window
--------------------------------------------------------------------------

-- Opens the game's Cooldown Settings, where buffs are put on the Tracked
-- Bars. Returns false when the window can't be opened from here (it is
-- opened only out of combat).
function BB.OpenGameSettings()
    if InCombatLockdown and InCombatLockdown() then return false end
    local f = _G.CooldownViewerSettings
    if type(f) ~= "table" then return false end
    local ok = pcall(function()
        if not f:IsShown() then f:Show() end
    end)
    -- The NyxStudio window would cover it; it steps behind until the
    -- Cooldown Settings close.
    if ok and NS.Window and NS.Window.SendBehind then NS.Window:SendBehind(f) end
    return ok
end
