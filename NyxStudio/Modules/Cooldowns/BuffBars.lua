-- NyxStudio/Modules/Cooldowns/BuffBars.lua
-- Last updated: December 24, 2026 2:19am Pacific
--
-- NyxStudio's own buff bars, one for each buff on the game's Cooldown
-- Manager Tracked Bars (BuffBarCooldownViewer). Each bar can have its own
-- appearance (a fill with its colors or a picture, a background, a frame,
-- a spark, the name and time, and the icon's shape, border, ring and
-- glow), its own length and thickness, and its own place on screen, or
-- share one appearance with the other bars.
--
-- How a bar follows its buff, in combat too (12.2): the game hides a
-- buff's time from addons in combat, and its bars' values and texts can't
-- be read or copied. What still works (tested on the 12.2 PTR, December
-- 12, 2026): a texture of ours anchored to the game bar's own fill moves
-- with it. So each of our bars has a fill clip whose right edge is pinned
-- to the right edge of the game bar's fill, moved over to where our bar
-- sits (BB.Pin, worked out out of combat), and the game's bar is made the
-- same length on screen as ours (its item frame is widened or narrowed
-- out of combat). The game's bar is invisible (opacity 0) but still
-- moves, so our fill drains exactly like it. Limits that come from this:
-- bars lie flat and fill from the left; the time and stack texts are
-- shown only where the game lets them be copied (out of combat on 12.2);
-- and a bar shows while the game marks its buff active.
--
-- The only changes to the game's frames: each bar's opacity is set to 0
-- while the bars are on (BB.ShowGameBars puts it back), and each bar's
-- item frame is given our bar's length (BB.RestoreGameWidths puts it
-- back).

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
-- The room the time takes at the bar's right end, kept clear of a
-- centered name.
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
-- Bar length and thickness limits.
BB.LENGTH_MIN, BB.LENGTH_MAX = 40, 600
BB.THICK_MIN, BB.THICK_MAX = 8, 60
-- How far a bar's own spot may be from the middle of the screen.
BB.SPOT_MAX = 2000
-- The gap between a bar and its icon.
BB.ICON_GAP = 2
-- How far (screen pixels) the game's bar may be from our bar's length
-- before its item frame is resized again.
BB.WIDTH_SLACK = 0.5

-- Settings every bar shares, whatever its own appearance: on or off, the
-- tooltips, the Visibility rules and the list of bars.
BB.SHARED_KEYS = { enabled = true, tooltips = true, loadOn = true, bars = true, hideGameBars = true }
-- Settings the older look had that are gone: upright bars, NyxStudio's
-- lined-up stack and a fill from the right or the middle can't follow the
-- game's bar in combat (see the top of the file).
BB.DROPPED_KEYS = { "orientation", "arrange", "stack", "spacing", "shift", "growth", "nameTurn", "nameStart" }

--------------------------------------------------------------------------
-- Settings
-- One setup's settings (see Setups below): the shared appearance, the
-- settings every bar shares, and bars = { [cooldownID] = entry }, one
-- entry per buff that has its own appearance or its own spot:
--   own = an appearance of its own (no shared settings in it), or nil to
--         use the shared one
--   x, y = its own spot (its middle, from the middle of the screen), or
--          nil for where the game puts its bar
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
-- texture's tint following the class, as a lying bar. It starts on, so a
-- new user sees it at once. The fill texture is a Nyx fill made lying
-- down.
function BB.CreateDefaultConfig()
    return {
        enabled = true,
        barLength = 314,                -- the bar's long side, without the icon
        barThickness = 24,              -- the bar's short side (and the icon's size)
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
        nameAlign = "CENTER",           -- where the name sits across the bar: LEFT, CENTER or RIGHT
        showTime = true,
        textColor = { 1, 1, 1, 1 },
        iconShape = "ROUND",            -- SQUARE | ROUND
        iconPosition = "START",         -- START (left) | END (right) | MIDDLE (over the bar's middle)
        hideIcon = false,
        showBorder = true,
        borderSize = 3,
        borderColor = { 0.118, 0.118, 0.118, 1 },
        showRing = true,
        ringArt = "DEFAULT",
        ringColor = ClassDefault(1, 0.486, 0.039),
        -- Match the bar: these take the bar's color (BB.MatchRGB).
        ringMatch = false,
        borderMatch = false,
        ringGlowMatch = false,
        ringGlow = "PULSE",
        ringGlowColor = ClassDefault(1, 0.486, 0.039),
        tooltips = "OUT_OF_COMBAT",     -- mouse over a bar shows the buff's tooltip: NONE | OUT_OF_COMBAT | ALWAYS
        loadOn = nil,                   -- the shared Visibility rules (Shared/ShowWhen.lua), nil for always
        hideGameBars = nil,             -- true: the game's bars for buffs with no Nyx bar are kept invisible too (still updated)
        bars = {},                      -- { [cooldownID] = { own, x, y } } (see above)
    }
end

-- Returns a new look made to look like the game's own Tracked Bars
-- ("Blizzard style", requested December 15, 2026), so a bar keeps the
-- familiar look but can be placed anywhere. Read from the game's bars on
-- retail 12.1 with ElvUI off (NyxCDMProbe, December 15): the fill is the
-- atlas UI-HUD-CoolDownManager-Bar tinted orange (1, 0.502, 0.251), the
-- background UI-HUD-CoolDownManager-Bar-BG, a square icon, white names in
-- Arial Narrow with an outline, no frame or ring.
function BB.BlizzardStyleConfig()
    local cfg = BB.CreateDefaultConfig()
    local orange = { 1, 0.502, 0.251, 1 }
    local function Atlas(name, tint)
        local a = AV.CreateDefaultArtLayerConfig()
        a.kind, a.value, a.fitMode = "ATLAS", name, "SPAN"
        a.tint = tint or { 1, 1, 1, 1 }
        return a
    end
    cfg.barLength, cfg.barThickness = 226, 30
    cfg.classColor, cfg.blend = false, false
    cfg.fillColor, cfg.fillTo = { orange[1], orange[2], orange[3], 1 }, { 1, 1, 1, 1 }
    cfg.fillArt = Atlas("UI-HUD-CoolDownManager-Bar", { orange[1], orange[2], orange[3], 1 })
    cfg.fillArtMode = "REVEAL"
    cfg.bgColor = { 0, 0, 0, 0 }
    cfg.edgeStyle = nil
    cfg.edgeMatch = false
    cfg.spark, cfg.sparkSize, cfg.sparkColor = true, "NORMAL", { 1, 1, 1, 1 }
    cfg.nameAlign = "LEFT"
    cfg.textColor = { 1, 1, 1, 1 }
    cfg.iconShape, cfg.iconPosition = "SQUARE", "START"
    cfg.showBorder = false
    cfg.showRing, cfg.ringGlow = false, "NONE"
    -- The game's frame around the bar, icon mask and frame, and font, in
    -- place of a background picture.
    cfg.blizzardFrame = true
    cfg.bgArt = nil
    return cfg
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

-- Fills in missing appearance settings and puts back any value a setting
-- cannot have, so older or damaged saves keep working. Used for the
-- shared appearance and for each bar's own.
local function NormalizeLook(cfg)
    if CD.Tracker and CD.Tracker.MoveOldShowRules then CD.Tracker.MoveOldShowRules(cfg) end
    if type(cfg.loadOn) ~= "table" then cfg.loadOn = nil end
    if cfg.hideGameBars ~= true then cfg.hideGameBars = nil end
    if cfg.blizzardFrame ~= true then cfg.blizzardFrame = nil end
    for _, k in ipairs(BB.DROPPED_KEYS) do cfg[k] = nil end
    -- In or out of combat is the game's Edit Mode setting for its bars; a
    -- combat rule saved before is dropped.
    if type(cfg.loadOn) == "table" then
        cfg.loadOn.combat = nil
        if next(cfg.loadOn) == nil then cfg.loadOn = nil end
    end
    local d = BB.CreateDefaultConfig()
    local choices = {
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

-- Makes a bar's own appearance clean: a whole appearance with none of
-- the shared settings in it.
local function NormalizeOwn(own)
    if type(own) ~= "table" then return nil end
    NormalizeLook(own)
    for k in pairs(BB.SHARED_KEYS) do own[k] = nil end
    return own
end
BB._NormalizeOwn = NormalizeOwn

-- Fills in missing settings and puts back any value a setting cannot
-- have, so older or damaged saves keep working: the shared appearance and
-- every bar's entry. An entry with nothing in it is dropped.
function BB.NormalizeConfig(cfg)
    if type(cfg) ~= "table" then cfg = {} end
    NormalizeLook(cfg)
    if type(cfg.bars) ~= "table" then cfg.bars = {} end
    -- Since December 15, 2026 only buffs given a Nyx bar get one, each with
    -- its own appearance; the others stay as the game draws them. An entry
    -- saved before that without its own appearance was a skin on the
    -- game's bar: it is dropped (below), as asked.
    for id, e in pairs(cfg.bars) do
        if type(id) ~= "number" or type(e) ~= "table" then
            cfg.bars[id] = nil
        else
            e.own = NormalizeOwn(e.own)
            if type(e.x) ~= "number" or type(e.y) ~= "number" or e.x ~= e.x or e.y ~= e.y then
                e.x, e.y = nil, nil
            else
                e.x = math.floor(Clamp(e.x, -BB.SPOT_MAX, BB.SPOT_MAX, 0) + 0.5)
                e.y = math.floor(Clamp(e.y, -BB.SPOT_MAX, BB.SPOT_MAX, 0) + 0.5)
            end
            -- The screen size the spot was saved on: both or neither.
            if type(e.x) ~= "number" or type(e.sw) ~= "number" or type(e.sh) ~= "number" or e.sw <= 0 or e.sh <= 0 then
                e.sw, e.sh = nil, nil
            end
            for k in pairs(e) do
                -- snap: what the bar is snapped to (Shared/Snap.lua); kept.
                if k ~= "own" and k ~= "x" and k ~= "y" and k ~= "sw" and k ~= "sh" and not (k == "snap" and type(e.snap) == "table") then e[k] = nil end
            end
            if e.own == nil then cfg.bars[id] = nil end
        end
    end
    return cfg
end

--------------------------------------------------------------------------
-- Setups
-- Named buff bar looks, kept in NyxStudioCooldownsDB: buffBarSetups =
-- { { id, name, class, cfg }, ... } in the order shown, and
-- buffBarNextId. Setups are shared by class (December 20, 2026):
-- a character sees and uses only its own class's setups (st.class, the
-- class file name such as "SHAMAN"), and picks one
-- (chars[key].buffBarSetup = id); one that has not picked uses its
-- class's first. A class with no setup gets "Default": the default look,
-- or the look of the set-aside setup its characters used.
--
-- Before setups were shared by class they were shared by the account. On
-- the first load (BB.SortSetupsByClass) a setup used only by characters
-- of one class becomes that class's; any other (used by several classes,
-- or the account's first, which every character without a pick used) is
-- kept unchanged but set aside (st.class nil, st.setAside), so nothing is
-- lost. Each class that used it starts its own "Default" from its look
-- (appearance only: the bars stay behind, per class and spec from then
-- on), so a player updating from 1.0.0 keeps their look. Its appearance
-- can still be copied (Copy from).
--
-- An account saved before setups had one look for everyone (buffBars):
-- it becomes the account's first setup, as before, and is then sorted
-- like the others. A first setup still called "Main" is renamed Default.
-- Copy from copies only the appearance (the bars and buffs stay
-- with their class).
--------------------------------------------------------------------------

BB.FIRST_SETUP_NAME = "Default"
BB.SETUP_NAME_MAX = 32

-- Returns the saved settings table, or nil before it exists.
local function SavedDB()
    local db = CD.db or NyxStudioCooldownsDB
    if type(db) ~= "table" then return nil end
    return db
end

-- Returns the character's class file name ("SHAMAN"), or "UNKNOWN".
function BB.MyClass()
    if type(UnitClass) ~= "function" then return "UNKNOWN" end
    local _, file = UnitClass("player")
    return file or "UNKNOWN"
end

-- Returns every saved setup, of every class and the set-aside ones,
-- checked and in order. Makes the account's first setup from the one look
-- saved before setups when there is one.
local function AllSetups(db)
    if type(db.buffBarSetups) ~= "table" then db.buffBarSetups = {} end
    local list = db.buffBarSetups
    for i = #list, 1, -1 do
        local st = list[i]
        if type(st) ~= "table" or type(st.id) ~= "number" then table.remove(list, i)
        elseif type(st.name) ~= "string" or st.name == "" then st.name = BB.FIRST_SETUP_NAME .. " " .. st.id end
    end
    if type(db.buffBarNextId) ~= "number" then db.buffBarNextId = 1 end
    for _, st in ipairs(list) do if st.id >= db.buffBarNextId then db.buffBarNextId = st.id + 1 end end
    if type(db.buffBars) == "table" and #list == 0 then
        list[1] = { id = db.buffBarNextId, name = BB.FIRST_SETUP_NAME, cfg = db.buffBars }
        db.buffBarNextId = db.buffBarNextId + 1
    end
    db.buffBars = nil
    if list[1] and list[1].name == "Main" and not list[1].class then list[1].name = BB.FIRST_SETUP_NAME end
    return list
end

-- Sorts the setups saved while they were shared by the account into
-- classes, once (see the notes above).
function BB.SortSetupsByClass(db)
    if db.buffBarSetupsByClass then return end
    local list = AllSetups(db)
    local chars = type(db.chars) == "table" and db.chars or {}
    for i, st in ipairs(list) do
        if st.class == nil then
            local classes, n = {}, 0
            for _, entry in pairs(chars) do
                if type(entry) == "table" and entry.buffBarSetup == st.id and type(entry.classToken) == "string" then
                    if not classes[entry.classToken] then classes[entry.classToken] = true; n = n + 1 end
                end
            end
            if n == 1 and i ~= 1 then st.class = next(classes) else st.setAside = true end
        end
    end
    -- A class whose characters used a set-aside setup (the first one
    -- counts for characters that never picked) starts from its look.
    db.buffBarStartFrom = type(db.buffBarStartFrom) == "table" and db.buffBarStartFrom or {}
    for _, entry in pairs(chars) do
        if type(entry) == "table" and type(entry.classToken) == "string" then
            local used = entry.buffBarSetup or (list[1] and list[1].id)
            for _, st in ipairs(list) do
                if st.id == used and st.setAside and not db.buffBarStartFrom[entry.classToken] then
                    db.buffBarStartFrom[entry.classToken] = st.id
                end
            end
        end
    end
    -- Characters on a set-aside setup use their class's first one.
    for _, entry in pairs(chars) do
        if type(entry) == "table" and entry.buffBarSetup then
            for _, st in ipairs(list) do
                if st.id == entry.buffBarSetup and st.setAside then entry.buffBarSetup = nil end
            end
        end
    end
    db.buffBarSetupsByClass = true
end

-- Returns this class's setups, making "Default" when it has none: the
-- default look, or the look of the set-aside setup its characters used
-- (appearance and on/off only; no bars or buffs).
local function SetupList(db)
    local all = AllSetups(db)
    BB.SortSetupsByClass(db)
    local class = BB.MyClass()
    local out = {}
    for _, st in ipairs(all) do if st.class == class then out[#out + 1] = st end end
    if #out == 0 then
        local cfg = BB.CreateDefaultConfig()
        local fromId = type(db.buffBarStartFrom) == "table" and db.buffBarStartFrom[class]
        for _, old in ipairs(all) do
            if fromId and old.id == fromId and type(old.cfg) == "table" then
                local look = CD.Tracker.DeepCopy(BB.NormalizeConfig(old.cfg))
                for k, v in pairs(look) do
                    if not BB.SHARED_KEYS[k] or k == "enabled" or k == "tooltips" or k == "hideGameBars" then cfg[k] = v end
                end
            end
        end
        local st = { id = db.buffBarNextId, name = BB.FIRST_SETUP_NAME, class = class, cfg = BB.NormalizeConfig(cfg) }
        db.buffBarNextId = st.id + 1
        all[#all + 1] = st
        out[1] = st
    end
    return out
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

-- Returns this class's setups in order: { { id, name, class, cfg }, ... }.
function BB.ListSetups()
    local db = SavedDB()
    if not db then return {} end
    return SetupList(db)
end

-- Returns every setup of every class (and the set-aside ones), for Copy
-- from.
function BB.ListAllSetups()
    local db = SavedDB()
    if not db then return {} end
    SetupList(db)
    return AllSetups(db)
end

-- Returns the setup with this id and its place in this class's list
-- (nil for another class's), or nil.
function BB.FindSetup(id)
    for i, st in ipairs(BB.ListSetups()) do
        if st.id == id then return st, i end
    end
    for _, st in ipairs(BB.ListAllSetups()) do
        if st.id == id then return st, nil end
    end
    return nil
end

-- Returns the setup this character uses: the one it picked, or its
-- class's first.
function BB.CurrentSetup()
    local list = BB.ListSetups()
    local entry = MyEntry()
    local picked = entry and entry.buffBarSetup
    for _, st in ipairs(list) do
        if st.id == picked then return st end
    end
    return list[1]
end

-- Returns a name not used by another setup of this class: name itself, or
-- name with a number after it. except (an id) is left out of the check.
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

-- Makes this character use one of its class's setups and draws it.
function BB.UseSetup(id)
    local st, at = BB.FindSetup(id)
    local entry = MyEntry()
    if not (st and at and entry) then return false end
    entry.buffBarSetup = id
    BB.current = nil
    if BB.ApplyAll then BB.ApplyAll() end
    return true
end

-- Makes a new setup for this class named name (made unique), and this
-- character uses it. With fromId it starts from that setup's appearance
-- (any class's); its bars, buffs and rules are not copied. Otherwise it
-- starts from the defaults. Returns the new setup.
function BB.NewSetup(name, fromId)
    local db = SavedDB()
    if not db then return nil end
    local list = SetupList(db)
    local cfg = BB.CreateDefaultConfig()
    cfg.enabled = true
    local from = fromId and BB.FindSetup(fromId)
    if from then
        local look = CD.Tracker.DeepCopy(BB.NormalizeConfig(from.cfg))
        for k, v in pairs(look) do
            if not BB.SHARED_KEYS[k] then cfg[k] = v end
        end
    end
    local st = { id = db.buffBarNextId, name = BB.UniqueSetupName(name, nil, list), class = BB.MyClass(), cfg = BB.NormalizeConfig(cfg) }
    db.buffBarNextId = st.id + 1
    local all = AllSetups(db)
    all[#all + 1] = st
    BB.UseSetup(st.id)
    return st
end

-- Renames one of this class's setups (made unique). Returns the name it
-- got, or nil.
function BB.RenameSetup(id, name)
    local st, at = BB.FindSetup(id)
    if not (st and at) then return nil end
    st.name = BB.UniqueSetupName(name, id)
    return st.name
end

-- Deletes one of this class's setups; its last one can't be deleted.
-- Characters that used it go back to the class's first setup. Returns
-- true when it was deleted.
function BB.DeleteSetup(id)
    local db = SavedDB()
    if not db then return false end
    local list = SetupList(db)
    local _, at = BB.FindSetup(id)
    if not at or #list <= 1 then return false end
    local all = AllSetups(db)
    for i, st in ipairs(all) do
        if st.id == id then table.remove(all, i); break end
    end
    for _, entry in pairs(type(db.chars) == "table" and db.chars or {}) do
        if type(entry) == "table" and entry.buffBarSetup == id then entry.buffBarSetup = nil end
    end
    BB.current = nil
    if BB.ApplyAll then BB.ApplyAll() end
    return true
end

-- Returns the names of the characters that use a setup ("Name-Realm"),
-- sorted, and true when characters of this class that never picked one
-- use it too (the class's first setup).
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
    BB.current = nil
    BB.ApplyAll()
end

--------------------------------------------------------------------------
-- Each bar's appearance and spot
-- A bar is known by the cooldown ID of its buff in the game's Cooldown
-- Manager (the game's item frame gives it, out of combat).
--------------------------------------------------------------------------

-- Returns the saved entry of a bar ({ own, x, y }), making an empty one
-- when make is true; nil otherwise when it has none.
function BB.BarEntry(cooldownID, make)
    if type(cooldownID) ~= "number" then return nil end
    local cfg = BB.GetConfig()
    local e = cfg.bars[cooldownID]
    if not e and make then
        e = {}
        cfg.bars[cooldownID] = e
    end
    return e
end

-- Returns the appearance a bar is drawn with: its own (with the shared
-- settings read from the setup), or the shared one. The same table comes
-- back each time until the settings change.
BB.lookViews = {}
function BB.LookFor(cooldownID)
    local cfg = BB.GetConfig()
    local e = type(cooldownID) == "number" and cfg.bars[cooldownID] or nil
    local own = e and e.own
    if not own then return cfg end
    local v = BB.lookViews[cooldownID]
    if v and v.own == own and v.cfg == cfg then return v.view end
    local view = setmetatable({}, { __index = function(_, k)
        if BB.SHARED_KEYS[k] then return cfg[k] end
        return own[k]
    end })
    BB.lookViews[cooldownID] = { own = own, cfg = cfg, view = view }
    return view
end

-- Returns true when a bar has its own appearance.
function BB.HasOwnLook(cooldownID)
    local e = BB.BarEntry(cooldownID)
    return e ~= nil and e.own ~= nil
end

-- Returns true when a buff has a Nyx bar (it was given one; only those
-- are drawn, the others stay as the game draws them).
function BB.IsMade(cooldownID)
    return BB.HasOwnLook(cooldownID)
end

-- Gives a buff a Nyx bar, starting from the default appearance (requested
-- December 15, 2026: no shared look; each bar its own). Draws the bars.
function BB.MakeBar(cooldownID)
    if type(cooldownID) ~= "number" or BB.IsMade(cooldownID) then return false end
    BB.SetBarLook(cooldownID, BB.CreateDefaultConfig())
    return true
end

-- Says whether the game's Tracked Bars can feed Nyx bars: "OFF" when the
-- Cooldown Manager is turned off, "HIDDEN" when Edit Mode has the Tracked
-- Bars set to Hidden (the game then stops updating them), "IN_COMBAT"
-- when they only show in combat, or nil. Read from the Edit Mode setting
-- (Enum.EditModeCooldownViewerSetting.VisibleSetting; values in
-- Enum.CooldownViewerVisibleSetting: 0 Always, 1 InCombat, 2 Hidden).
function BB.GameBarsState()
    if C_CVar and type(C_CVar.GetCVar) == "function" then
        local ok, v = pcall(C_CVar.GetCVar, "cooldownViewerEnabled")
        if ok and v == "0" then return "OFF" end
    end
    local viewer = BB.Viewer()
    if not viewer then return "OFF" end
    local setting = Enum and Enum.EditModeCooldownViewerSetting and Enum.EditModeCooldownViewerSetting.VisibleSetting
    local values = Enum and Enum.CooldownViewerVisibleSetting
    if setting and values and type(viewer.GetSettingValue) == "function" then
        local ok, v = pcall(viewer.GetSettingValue, viewer, setting)
        if ok and v == values.Hidden then return "HIDDEN" end
        if ok and v == values.InCombat then return "IN_COMBAT" end
    end
    return nil
end

-- Puts a Nyx bar's appearance back to the defaults; its spot, snap and
-- group stay. Draws the bars.
function BB.ResetBarLook(cooldownID, style)
    if not BB.IsMade(cooldownID) then return false end
    BB.SetBarLook(cooldownID, style == "BLIZZARD" and BB.BlizzardStyleConfig() or BB.CreateDefaultConfig())
    return true
end

-- Takes a buff's Nyx bar away (its look and spot); the game's own bar
-- shows again. Draws the bars.
function BB.RemoveBar(cooldownID)
    if type(cooldownID) ~= "number" then return false end
    local cfg = BB.GetConfig()
    if not cfg.bars[cooldownID] then return false end
    cfg.bars[cooldownID] = nil
    BB.lookViews[cooldownID] = nil
    if CD.Groups and CD.Groups.Remove then pcall(CD.Groups.Remove, "B", cooldownID) end
    BB.ApplyAll()
    return true
end

-- Removes an entry that holds nothing.
local function DropEmpty(cooldownID)
    local cfg = BB.GetConfig()
    local e = cfg.bars[cooldownID]
    if e and e.own == nil then cfg.bars[cooldownID] = nil end
end

-- Gives a bar its own appearance (look: a whole appearance; the shared
-- settings in it are left out), or, with look nil, puts it back on the
-- shared one. Draws the bars again.
function BB.SetBarLook(cooldownID, look)
    if type(cooldownID) ~= "number" then return end
    if look == nil then
        local e = BB.BarEntry(cooldownID)
        if e then e.own = nil end
        DropEmpty(cooldownID)
    else
        local own = {}
        for k, v in pairs(look) do
            if not BB.SHARED_KEYS[k] then own[k] = CD.Tracker.DeepCopy(v) end
        end
        BB.BarEntry(cooldownID, true).own = NormalizeOwn(own)
    end
    BB.lookViews[cooldownID] = nil
    BB.ApplyAll()
end

-- Gives every other Nyx bar of the setup this bar's appearance (asked
-- December 23, 2026). Spots, snaps and groups stay. Returns how many
-- bars changed.
function BB.ApplyLookToAll(cooldownID)
    local from = BB.BarEntry(cooldownID)
    if not (from and from.own) then return 0 end
    local n = 0
    for id, e in pairs(BB.GetConfig().bars) do
        if id ~= cooldownID and type(e) == "table" and e.own then
            e.own = NormalizeOwn(CD.Tracker.DeepCopy(from.own))
            BB.lookViews[id] = nil
            n = n + 1
        end
    end
    if n > 0 then BB.ApplyAll() end
    return n
end

-- Gives a bar its own spot (its middle, x and y from the middle of the
-- screen), or, with x nil, puts it back where the game puts its bar.
function BB.SetBarSpot(cooldownID, x, y)
    if type(cooldownID) ~= "number" then return end
    if type(x) == "number" and type(y) == "number" then
        local e = BB.BarEntry(cooldownID, true)
        e.sw, e.sh = UIParent:GetWidth(), UIParent:GetHeight()
        e.x = math.floor(Clamp(x, -BB.SPOT_MAX, BB.SPOT_MAX, 0) + 0.5)
        e.y = math.floor(Clamp(y, -BB.SPOT_MAX, BB.SPOT_MAX, 0) + 0.5)
    else
        local e = BB.BarEntry(cooldownID)
        if e then e.x, e.y, e.sw, e.sh = nil, nil, nil, nil end
        DropEmpty(cooldownID)
    end
    BB.ApplyAll()
end

-- Returns what a bar is snapped to (Shared/Snap.lua's fields: point,
-- relativePoint, anchorFrameName, x, y, xFrac, yFrac), kept in its entry
-- as snap; made when make is true. nil otherwise when it has none.
function BB.SnapCfg(cooldownID, make)
    local e = BB.BarEntry(cooldownID, make)
    if not e then return nil end
    if not e.snap and make then e.snap = {} end
    return e.snap
end

-- Returns a bar's own spot (x, y) on the screen in use, or nil when the
-- game places it. sw and sh are the screen size it was saved on
-- (AV.SpotNow, Shared/AnchorSupport.lua).
function BB.BarSpot(cooldownID)
    local e = BB.BarEntry(cooldownID)
    if e and e.x then return AV.SpotNow(e.x, e.y, e.sw, e.sh) end
    return nil
end

--------------------------------------------------------------------------
-- Reading the game's bars
--------------------------------------------------------------------------

-- Returns the Tracked Bars viewer, or nil.
function BB.Viewer()
    local v = _G[BB.VIEWER]
    return type(v) == "table" and v or nil
end

-- Returns the viewer's item frames as a list (none when it has none):
-- from its frame pool, as the ability tracker reads them, which works in
-- combat; GetItemFrames raises an error in combat on 12.2 (the game's
-- own layout code touches a locked bar), so it is only the fallback.
function BB.Items(viewer)
    viewer = viewer or BB.Viewer()
    if not viewer then return {} end
    local pool = viewer.itemFramePool
    if type(pool) == "table" and type(pool.EnumerateActive) == "function" then
        local out = {}
        local ok = pcall(function() for f in pool:EnumerateActive() do out[#out + 1] = f end end)
        if ok then return out end
    end
    if type(viewer.GetItemFrames) ~= "function" then return {} end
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

-- Returns true when v is a value the game hides from addons (a secret).
local function Secret(v)
    if type(issecretvalue) ~= "function" then return false end
    local ok, s = pcall(issecretvalue, v)
    return ok and s == true
end
BB._Secret = Secret

-- Returns true while the game marks an item frame's buff as up, false
-- while it doesn't, nil when it can't be read. The game's own flag (or
-- IsActive) stayed readable in combat on the 12.2 PTR (December 12, 2026),
-- where asking the bar whether it is shown raises an error.
function BB.ItemActive(item)
    if type(item) ~= "table" then return nil end
    if type(item.IsActive) == "function" then
        local ok, a = pcall(item.IsActive, item)
        if ok and type(a) == "boolean" then return a end
    end
    local ok, a = pcall(function() return item.isActive end)
    if ok and type(a) == "boolean" then return a end
    return nil
end

-- Returns the cooldown ID of the buff an item frame shows, or nil (also
-- when the game hides it).
function BB.ItemCooldownID(item)
    if type(item) ~= "table" or type(item.GetCooldownID) ~= "function" then return nil end
    local ok, cid = pcall(item.GetCooldownID, item)
    if not ok or type(cid) ~= "number" or Secret(cid) then return nil end
    return cid
end

--------------------------------------------------------------------------
-- Overlays
-- One per item frame of the viewer, kept for the item frame's life (the
-- game reuses them), each built the first time the look is on. An
-- overlay is our bar for that item's buff.
--------------------------------------------------------------------------

BB.overlays = {}

-- Returns the spell ID of the buff a game buff bar shows, from its
-- Cooldown Manager entry, or nil (also when the game hides it).
function BB.ItemSpellID(item)
    local T = CD.Tracker
    if not (T and T.GetCDMInfo and T.CDMDisplaySpell) then return nil end
    local cid = BB.ItemCooldownID(item)
    if not cid then return nil end
    local info = T.GetCDMInfo(cid)
    local spellID = info and T.CDMDisplaySpell(info)
    if type(spellID) ~= "number" then return nil end
    return spellID
end

-- Remembers an overlay's buff while the game lets it be read (out of
-- combat): its cooldown ID, spell ID, name and icon, so the bar keeps
-- them in combat.
local function LearnBuff(o)
    local cid = BB.ItemCooldownID(o.item)
    if not cid then return end
    if cid ~= o.cooldownID then
        o.cooldownID = cid
        o.spellName, o.iconFile = nil, nil
    end
    local sid = BB.ItemSpellID(o.item)
    if sid then o.spellID = sid end
    if not o.spellName and sid and C_Spell and C_Spell.GetSpellName then
        local ok, n = pcall(C_Spell.GetSpellName, sid)
        if ok and type(n) == "string" and n ~= "" and not Secret(n) then o.spellName = n end
    end
    if not o.iconFile and sid and C_Spell and C_Spell.GetSpellTexture then
        local ok, t = pcall(C_Spell.GetSpellTexture, sid)
        if ok and t ~= nil and not Secret(t) then o.iconFile = t end
    end
end
BB._LearnBuff = LearnBuff

-- Shows the buff's tooltip beside a live overlay, when the look's
-- tooltip setting allows it now.
local function OverlayEnter(o)
    local cfg = BB.GetConfig()
    if o.moving or BB.moveMode then return end
    if not (CD.Tracker and CD.Tracker.TooltipAllowed and CD.Tracker.TooltipAllowed(cfg.tooltips)) then return end
    local spellID = BB.ItemSpellID(o.item) or o.spellID
    if spellID then CD.Tracker.ShowEntryTooltip(o, { kind = "BUFF", spellID = spellID }) end
end

-- Lets a live overlay take the pointer's movement (never clicks) for its
-- tooltip, or not.
function BB.SetOverlayMouse(o, on)
    if o.moving then return end
    o:EnableMouse(false)
    pcall(o.SetMouseMotionEnabled, o, on and true or false)
    pcall(o.SetMouseClickEnabled, o, false)
end

-- Builds the overlay pieces for an item frame, on the screen frame (or
-- on parent, for a sample bar).
local function NewOverlay(item, parent)
    local o = CreateFrame("Frame", nil, parent or UIParent)
    o.isNyxOverlay = true
    o.item = item
    if not parent and AV.Snap then
        -- It snaps and others line up with it (Shared/Snap.lua).
        AV.Snap.Register(o, function() return o.cooldownID and BB.SnapCfg(o.cooldownID) or nil end)
    end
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
    -- The fill: a clipping frame over the filled part of the bar, from
    -- the bar's left end to the edge pinned to the game bar's fill
    -- (BB.Pin), holding the colored fill and the fill picture.
    o.clip = CreateFrame("Frame", nil, o.box)
    pcall(o.clip.SetClipsChildren, o.clip, true)
    o.fill = o.clip:CreateTexture(nil, "ARTWORK", nil, 0)
    o.fill:SetTexture(BB.WHITE)
    o.fill:SetAllPoints(o.box)
    o.fillArt = o.clip:CreateTexture(nil, "ARTWORK", nil, 1)
    o.fillArt:Hide()
    -- The top: spark and text.
    o.top = CreateFrame("Frame", nil, o.box)
    o.top:SetAllPoints(o.box)
    o.spark = o.top:CreateTexture(nil, "OVERLAY")
    o.spark:SetTexture(BB.SPARK)
    o.spark:SetBlendMode("ADD")
    o.name = o.top:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    o.name:SetPoint("LEFT", o.box, "LEFT", 4, 0)
    o.name:SetJustifyH("LEFT")
    o.time = o.top:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    o.time:SetPoint("RIGHT", o.box, "RIGHT", -4, 0)
    o.time:SetJustifyH("RIGHT")
    o.name:SetPoint("RIGHT", o.time, "LEFT", -4, 0)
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
    -- A square copy of the picture.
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

-- Returns the appearance an overlay is drawn with: its bar's own, or the
-- shared one.
function BB.LookForOverlay(o)
    return BB.LookFor(o.cooldownID)
end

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

-- Returns the color (r, g, b) "Match the bar" uses for a look.
function BB.MatchRGB(cfg)
    return AV.BarMatchRGB(cfg.fillArt, BB.FillColor(cfg))
end

-- Returns the look its icon is drawn with: cfg, with the bar's color for
-- each of the ring, border and ring glow that matches it.
function BB.IconLook(cfg)
    if not (cfg.ringMatch or cfg.borderMatch or cfg.ringGlowMatch) then return cfg end
    local r, g, b = BB.MatchRGB(cfg)
    local c, over = { r, g, b, 1 }, {}
    if cfg.ringMatch then over.ringColor = c end
    if cfg.borderMatch then over.borderColor = c end
    if cfg.ringGlowMatch then over.ringGlowColor = c end
    -- The icon's own Match fields follow a tracker's ring, not this bar.
    over.borderMatch, over.ringGlowMatch = false, false
    return setmetatable(over, { __index = cfg })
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

-- Gives one item frame back to the game: its bar, icon and the rest show
-- again and (out of combat) it gets its own width back. For a buff with
-- no Nyx bar.
local function ReleaseItem(item)
    if type(item) ~= "table" then return end
    ShowGameFrame(item.Bar)
    ShowGameFrame(item.Icon)
    local okR, regions = pcall(function() return { item:GetRegions() } end)
    for _, r in ipairs(okR and regions or {}) do ShowGameFrame(r) end
    local okC, kids = pcall(function() return { item:GetChildren() } end)
    for _, k in ipairs(okC and kids or {}) do ShowGameFrame(k) end
    local w = BB.gameWidths[item]
    if w and not (InCombatLockdown and InCombatLockdown()) then
        pcall(item.SetWidth, item, w)
        BB.gameWidths[item] = nil
    end
end
BB._ReleaseItem = ReleaseItem

-- Gives every game bar made invisible its opacity back.
function BB.ShowGameBars()
    for bar in pairs(BB.hiddenBars) do pcall(bar.SetAlpha, bar, 1) end
    BB.hiddenBars = setmetatable({}, { __mode = "k" })
end

-- Item frames resized to our bars' length, with their own width before
-- (BB.RestoreGameWidths puts it back).
BB.gameWidths = setmetatable({}, { __mode = "k" })

-- Puts every game bar resized for our bars back to its own width (out of
-- combat only; the next time out of combat otherwise).
function BB.RestoreGameWidths()
    if InCombatLockdown and InCombatLockdown() then return false end
    for item, w in pairs(BB.gameWidths) do pcall(item.SetWidth, item, w) end
    BB.gameWidths = setmetatable({}, { __mode = "k" })
    return true
end

-- Makes the game's whole bar invisible: bar, icon and anything else on
-- its item frame (such as a debuff's border). Its bar still moves, and our
-- fill follows it.
local function CoverGame(item, bar, iconFrame, cfg)
    if not cfg.enabled then return end
    HideGameBar(bar)
    HideGameBar(iconFrame)
    HideGameExtras(item)
end

-- Returns the room the icon takes beside a bar: its size and the gap, or
-- 0 when it is hidden or sits over the bar's middle.
function BB.IconGap(cfg)
    if cfg.hideIcon or cfg.iconPosition == "MIDDLE" then return 0 end
    return cfg.barThickness + BB.ICON_GAP
end

-- Lays out the overlay's own parts: the icon at the bar's left end, its
-- right end or over its middle, and the bar beside it.
local function LayoutShape(o, cfg)
    local len, thick = cfg.barLength, cfg.barThickness
    local gap = BB.IconGap(cfg)
    local place = cfg.iconPosition
    o.icon:ClearAllPoints()
    o.box:ClearAllPoints()
    o.icon:SetSize(thick, thick)
    o:SetSize(len + gap, thick)
    -- Blizzard style: the bar is thinner than the icon, as on the game's
    -- bars (19 to the icon's 30), with its frame around it.
    local iy = cfg.blizzardFrame and math.floor(thick * BB.BLIZZ_BAR_INSET + 0.5) or 0
    if place == "END" then
        o.icon:SetPoint("TOPRIGHT", o, "TOPRIGHT", 0, 0)
        o.box:SetPoint("TOPLEFT", o, "TOPLEFT", 0, -iy)
        o.box:SetPoint("BOTTOMRIGHT", o, "BOTTOMRIGHT", -gap, iy)
    else
        o.icon:SetPoint(place == "MIDDLE" and "CENTER" or "TOPLEFT", o, place == "MIDDLE" and "CENTER" or "TOPLEFT", 0, 0)
        o.box:SetPoint("TOPLEFT", o, "TOPLEFT", gap, -iy)
        o.box:SetPoint("BOTTOMRIGHT", o, "BOTTOMRIGHT", 0, iy)
    end
end

-- The game's Tracked Bars' shape (read December 15, 2026): a 30 tall icon,
-- a 19 tall bar, and its background frame 3 wider and 4.5 taller on each
-- side than the bar. Text: Arial Narrow 14 with an outline.
BB.BLIZZ_BAR_INSET = (1 - 19 / 30) / 2
BB.BLIZZ_FRAME_PAD_X, BB.BLIZZ_FRAME_PAD_Y = 3 / 19, 4.5 / 19
BB.BLIZZ_FONT, BB.BLIZZ_FONT_SIZE = "Fonts\\ARIALN.TTF", 14 / 19
BB.BLIZZ_ICON_OVERLAY_W, BB.BLIZZ_ICON_OVERLAY_H = 42 / 30, 40 / 30
-- Room between the time and the bar's right end, per 19 of bar.
BB.BLIZZ_TIME_INSET = 6 / 19

-- Draws (or takes off) what makes a Blizzard style bar look like the
-- game's: its frame around the bar, the icon's mask and frame, and the
-- game's font.
local function BlizzardDress(o, cfg)
    local on = cfg.blizzardFrame == true
    if on and not o.bzFrame then
        o.bzFrame = o.box:CreateTexture(nil, "BACKGROUND", nil, -2)
        pcall(o.bzFrame.SetAtlas, o.bzFrame, "UI-HUD-CoolDownManager-Bar-BG")
        o.bzIconFrame = o.icon:CreateTexture(nil, "OVERLAY", nil, 2)
        pcall(o.bzIconFrame.SetAtlas, o.bzIconFrame, "UI-HUD-CoolDownManager-IconOverlay")
        o.bzIconFrame:SetPoint("CENTER", o.icon, "CENTER", 0, 0)
        if type(o.icon.CreateMaskTexture) == "function" then
            local ok, m = pcall(o.icon.CreateMaskTexture, o.icon)
            if ok and m then
                pcall(m.SetAtlas, m, "UI-HUD-CoolDownManager-Mask")
                m:SetAllPoints(o.icon)
                o.bzMask = m
            end
        end
    end
    if o.bzFrame then
        o.bzFrame:SetShown(on)
        o.bzIconFrame:SetShown(on and not cfg.hideIcon)
    end
    if o.bzMask then
        if on and not o.bzMasked then
            pcall(o.iconSquare.AddMaskTexture, o.iconSquare, o.bzMask)
            o.bzMasked = true
        elseif not on and o.bzMasked then
            pcall(o.iconSquare.RemoveMaskTexture, o.iconSquare, o.bzMask)
            o.bzMasked = nil
        end
    end
    if on then
        local h = cfg.barThickness - 2 * math.floor(cfg.barThickness * BB.BLIZZ_BAR_INSET + 0.5)
        local px, py = h * BB.BLIZZ_FRAME_PAD_X, h * BB.BLIZZ_FRAME_PAD_Y
        o.bzFrame:ClearAllPoints()
        o.bzFrame:SetPoint("TOPLEFT", o.box, "TOPLEFT", -px, py)
        o.bzFrame:SetPoint("BOTTOMRIGHT", o.box, "BOTTOMRIGHT", px, -py)
        local t = cfg.barThickness
        o.bzIconFrame:SetSize(t * BB.BLIZZ_ICON_OVERLAY_W, t * BB.BLIZZ_ICON_OVERLAY_H)
        local size = math.max(8, math.floor(h * BB.BLIZZ_FONT_SIZE + 0.5))
        pcall(o.name.SetFont, o.name, BB.BLIZZ_FONT, size, "OUTLINE")
        pcall(o.time.SetFont, o.time, BB.BLIZZ_FONT, size, "OUTLINE")
        -- The game's bar text has an outline and no drop shadow.
        o.name:SetShadowOffset(0, 0)
        o.time:SetShadowOffset(0, 0)
        -- The time spans the bar's height, centered in it, and keeps clear
        -- of the frame's right end.
        local inset = math.max(4, math.floor(h * BB.BLIZZ_TIME_INSET + 0.5))
        o.time:ClearAllPoints()
        o.time:SetPoint("TOPRIGHT", o.box, "TOPRIGHT", -inset, 0)
        o.time:SetPoint("BOTTOMRIGHT", o.box, "BOTTOMRIGHT", -inset, 0)
        o.time:SetJustifyV("MIDDLE")
        o.time:SetWordWrap(false)
        o.bzFont = true
    elseif o.bzFont then
        pcall(o.name.SetFontObject, o.name, "GameFontHighlightSmall")
        pcall(o.time.SetFontObject, o.time, "GameFontHighlightSmall")
        o.name:SetShadowOffset(1, -1)
        o.time:SetShadowOffset(1, -1)
        o.bzFont = nil
    end
end
BB._BlizzardDress = BlizzardDress

-- Returns a number a frame's method gives, or nil (an error, a hidden
-- value or no number).
local function Num(f, method)
    if type(f) ~= "table" or type(f[method]) ~= "function" then return nil end
    local ok, v = pcall(f[method], f)
    if ok and type(v) == "number" and not Secret(v) and v == v then return v end
    return nil
end

-- Places a live bar: at its own spot (its middle, from the middle of the
-- screen), or over the game's bar for its buff. Our bar is never anchored
-- to the game's frames: in combat on 12.2 a frame anchored to one of them
-- is locked to addons as well (tested December 12, 2026), and our bar has
-- to show and hide in combat. So where the game puts its bar is read out
-- of combat and copied as a place on the screen (BB.Scan keeps it up to
-- date). Only the fill clip is anchored to the game's fill (BB.Pin);
-- nothing touches it in combat.
local PlaceNow

-- A buff bar's spot: a frame that is always there, the size and place of
-- the buff's bar, for other pieces to snap to. The bar's own frame can't
-- be used: the game hands it to another buff when it likes, and there is
-- none while the buff is down. Made the first time something needs it.
BB.spots = {}

-- Puts a buff's spot where its bar goes.
function BB.UpdateSpot(cid)
    local s = BB.spots[cid]
    if not s then return end
    local look = BB.LookFor(cid)
    s:SetSize(math.max(1, (look.barLength or 200) + BB.IconGap(look)), math.max(1, look.barThickness or 20))
    s:ClearAllPoints()
    local G = CD.Groups
    local gid = G and G.GroupOf("B", cid)
    local b = gid and G.Get(gid).buffs[cid]
    if b then
        s:SetPoint("TOPLEFT", G.Frame(gid), "TOPLEFT", b.dx or 0, -(b.dy or 0))
        return
    end
    local sc = BB.SnapCfg(cid)
    if AV.Snap and AV.Snap.IsSnapped(sc) and sc.anchorFrameName ~= s:GetName() then
        local target, lost = AV.ResolveAnchorTarget(sc)
        if not lost then
            local x, y = AV.ApplyFracOffset(sc.xFrac, sc.yFrac, target:GetWidth(), target:GetHeight(), sc)
            if pcall(s.SetPoint, s, sc.point or "CENTER", target, sc.relativePoint or "CENTER", x, y) then return end
        end
    end
    local x, y = BB.BarSpot(cid)
    s:SetPoint("CENTER", UIParent, "CENTER", x or 0, y or 0)
end

-- Returns a buff's spot, or nil when the buff has no Nyx bar.
function AV.BuffSpotFrame(cid)
    if BB.spots[cid] then return BB.spots[cid] end
    if not (cid and CD.db and BB.IsMade(cid)) then return nil end
    local s = CreateFrame("Frame", "NyxStudioBuffSpot" .. cid, UIParent)
    s:EnableMouse(false)
    BB.spots[cid] = s
    BB.UpdateSpot(cid)
    return s
end

-- Returns the name of the buff a spot is for, or nil.
function AV.BuffSpotLabel(cid)
    local o = CD.Groups and CD.Groups.BuffOverlay(cid)
    if o then return BB.ReadableName(o) end
    local info = CD.Tracker and CD.Tracker.GetCDMInfo and CD.Tracker.GetCDMInfo(cid)
    local id = type(info) == "table" and info.spellID
    return id and CD.Tracker.GetSpellName(id) or nil
end

function BB.PlaceOverlay(o)
    if o.moving or o.nyxHeld then return end
    PlaceNow(o)
    if o.cooldownID and BB.spots[o.cooldownID] then BB.UpdateSpot(o.cooldownID) end
end

function PlaceNow(o)
    -- A bar that lost its place (see the note at DragStart) is placed again.
    if o:GetNumPoints() == 0 then o.placedAt = nil end
    -- A bar in a group sits on its group (Groups.lua).
    if CD.Groups and CD.Groups.PlaceBuff(o) then return end
    -- A bar snapped to something (Shared/Snap.lua) sits on it.
    local sc = BB.SnapCfg(o.cooldownID)
    if AV.Snap and AV.Snap.IsSnapped(sc) then
        local target, lost = AV.ResolveAnchorTarget(sc)
        if not lost then
            local tx, ty = AV.ApplyFracOffset(sc.xFrac, sc.yFrac, target:GetWidth(), target:GetHeight(), sc)
            local key = ("snap%s:%s,%s,%.1f,%.1f"):format(tostring(sc.anchorFrameName), tostring(sc.point), tostring(sc.relativePoint), tx, ty)
            if o.placedAt == key then return end
            o:ClearAllPoints()
            o:SetPoint(sc.point or "CENTER", target, sc.relativePoint or "CENTER", tx, ty)
            o.placedAt = key
            return
        end
    end
    local x, y = BB.BarSpot(o.cooldownID)
    if x then
        local key = "own" .. x .. "," .. y
        if o.placedAt == key then return end
        o:ClearAllPoints()
        o:SetPoint("CENTER", UIParent, "CENTER", x, y)
        o.placedAt = key
        return
    end
    local l, t, s = Num(o.item, "GetLeft"), Num(o.item, "GetTop"), Num(o.item, "GetEffectiveScale")
    local us = Num(UIParent, "GetEffectiveScale") or 1
    if l and t and s then
        local gx, gy = l * s / us, t * s / us
        local key = ("game%.1f,%.1f"):format(gx, gy)
        if o.placedAt == key then return end
        o:ClearAllPoints()
        o:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", gx, gy)
        o.placedAt = key
        -- A Nyx bar always has its own spot (requested December 15, 2026):
        -- one without a spot yet keeps the one it was first shown at.
        local e = BB.BarEntry(o.cooldownID)
        if e and not (InCombatLockdown and InCombatLockdown()) then
            local cx, cy = BB.CenterOffset(o)
            if type(cx) == "number" and type(cy) == "number" then
                e.sw, e.sh = UIParent:GetWidth(), UIParent:GetHeight()
                e.x = math.floor(Clamp(cx, -BB.SPOT_MAX, BB.SPOT_MAX, 0) + 0.5)
                e.y = math.floor(Clamp(cy, -BB.SPOT_MAX, BB.SPOT_MAX, 0) + 0.5)
            end
        end
    else
        -- The game's bar for this buff has no place on screen (its buff is
        -- down and the game hides it): a Nyx bar still needs a spot, so it
        -- shows in Move mode. It gets one below the middle of the screen,
        -- under any others placed this way, and keeps it.
        local e = BB.BarEntry(o.cooldownID)
        if e and not (InCombatLockdown and InCombatLockdown()) then
            BB.newSpots = (BB.newSpots or 0) + 1
            e.x, e.y = 0, -120 - (BB.newSpots - 1) * 34
            e.sw, e.sh = UIParent:GetWidth(), UIParent:GetHeight()
            o.placedAt = nil
            return PlaceNow(o)
        end
        if not o.placedAt then
            o:ClearAllPoints()
            o:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
            o.placedAt = "middle"
        end
    end
end

-- Returns the fill texture of the game bar under an overlay, read while
-- the game allows it (out of combat) and kept.
local function GameFill(o)
    local bar = o.item and o.item.Bar
    if type(bar) ~= "table" or type(bar.GetStatusBarTexture) ~= "function" then return o.gameFill end
    local ok, tex = pcall(bar.GetStatusBarTexture, bar)
    if ok and type(tex) == "table" then o.gameFill = tex end
    return o.gameFill
end

-- Pins an overlay's fill to the game bar's fill: the clip runs from our
-- bar's left end to the game fill's right edge, moved over by the
-- distance between the two bars' left ends. Out of combat the game's
-- bar is also given our bar's length on screen (its item frame is
-- widened or narrowed), so the two edges move the same distance. In
-- combat nothing is read or changed: the pin set before keeps working.
-- A sample bar's game bar sits right under our bar, so its pin has no
-- distance. Returns true while the fill is pinned.
function BB.Pin(o)
    local item = o.item
    local bar = item and item.Bar
    local fill = GameFill(o)
    if not fill then
        o.clip:ClearAllPoints()
        o.clip:SetAllPoints(o.box)
        o.pinned, o.pinnedFill = nil, nil
        return false
    end
    local dx
    if o.isPreview then
        dx = 0
    else
        if InCombatLockdown and InCombatLockdown() then return o.pinned ~= nil end
        local bs, gs = Num(o.box, "GetEffectiveScale"), Num(bar, "GetEffectiveScale")
        local bl, gl = Num(o.box, "GetLeft"), Num(bar, "GetLeft")
        local bw, gw = Num(o.box, "GetWidth"), Num(bar, "GetWidth")
        if not (bs and gs and bl and gl and bw and gw) or bs <= 0 then return o.pinned ~= nil end
        local want, have = bw * bs, gw * gs
        if math.abs(want - have) > BB.WIDTH_SLACK then
            local iw, is = Num(item, "GetWidth"), Num(item, "GetEffectiveScale")
            if iw and is and is > 0 then
                if BB.gameWidths[item] == nil then BB.gameWidths[item] = iw end
                pcall(item.SetWidth, item, math.max(1, iw + (want - have) / is))
                gl = Num(bar, "GetLeft") or gl
            end
        end
        dx = (bl * bs - gl * gs) / bs
    end
    if o.pinned ~= dx or o.pinnedFill ~= fill then
        o.clip:ClearAllPoints()
        o.clip:SetPoint("TOPLEFT", o.box, "TOPLEFT", 0, 0)
        o.clip:SetPoint("BOTTOMLEFT", o.box, "BOTTOMLEFT", 0, 0)
        if not pcall(o.clip.SetPoint, o.clip, "RIGHT", fill, "RIGHT", dx, 0) then
            o.clip:ClearAllPoints()
            o.clip:SetAllPoints(o.box)
            o.pinned, o.pinnedFill = nil, nil
            return false
        end
        o.pinned, o.pinnedFill = dx, fill
    end
    return true
end

-- Draws the fill color (or blend) and the fill picture on the clip's
-- textures.
local function PaintFill(fill, art, clip, o, cfg)
    fill:SetTexture(BB.WHITE)
    local r, g, b, a = FillRGBA(BB.FillColor(cfg), cfg)
    if cfg.blend and type(fill.SetGradient) == "function" and type(CreateColor) == "function" then
        local r2, g2, b2, a2 = FillRGBA(cfg.fillTo, cfg)
        fill:SetVertexColor(1, 1, 1, 1)
        pcall(fill.SetGradient, fill, cfg.gradientDir, CreateColor(r, g, b, a), CreateColor(r2, g2, b2, a2))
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
    AV.ApplyArtLayer(art, AV.ArtForBar(cfg.fillArt, false))
    if cfg.fillArt then art:SetAlpha((cfg.fillArt.alpha or 1) * (cfg.fillOpacity or 1)) end
end

-- Puts the spark on the fill's moving edge (the clip's right edge),
-- standing across the bar.
local function PlaceSpark(o, cfg)
    local spark = o.spark
    spark:ClearAllPoints()
    spark:SetPoint("CENTER", o.clip, "RIGHT", 0, 0)
    local across = cfg.barThickness or 20
    local thick = BB.SPARK_WIDTH * (cfg.sparkSize == "THICK" and BB.SPARK_THICK or 1)
    pcall(spark.SetRotation, spark, 0)
    spark:SetSize(thick, across)
    spark:SetTexCoord(0, 1, BB.SPARK_LINE_START, BB.SPARK_LINE_END)
    local c = cfg.sparkColor or { 1, 1, 1, 1 }
    spark:SetVertexColor(c[1] or 1, c[2] or 1, c[3] or 1, 1)
    spark:SetShown(cfg.spark and true or false)
end

-- Places the overlay and draws an appearance on it. cfg is the bar's
-- appearance (BB.LookForOverlay), or the look being edited for a sample
-- bar.
local function Layout(o, cfg)
    local item = o.item
    local bar, iconFrame = Parts(item)
    local preview = o.isPreview
    -- In combat a live bar's pinned parts are locked (see BB.PlaceOverlay):
    -- it is drawn again once combat ends.
    if not preview and InCombatLockdown and InCombatLockdown() then
        BB.redrawAfterCombat = true
        return
    end
    o.placedAt = nil
    if not preview then
        if not BB.moveMode then BB.SetOverlayMouse(o, cfg.tooltips ~= "NONE") end
        pcall(function()
            o:SetFrameStrata(item:GetFrameStrata())
            o:SetFrameLevel(math.min(9000, TopLevel(item) + 2))
        end)
        -- A bar in a group takes its group's Layer.
        local g = CD.Groups and o.cooldownID and CD.Groups.BuffGroup(o.cooldownID)
        if g and g.strata then AV.ApplyLayer(o, g.strata) end
    end
    CoverGame(item, bar, iconFrame, cfg)
    LayoutShape(o, cfg)
    if preview then BB.PlacePreview(o, cfg) else BB.PlaceOverlay(o) end
    pcall(o.box.SetFrameLevel, o.box, o:GetFrameLevel() + 1)
    pcall(o.clip.SetFrameLevel, o.clip, o.box:GetFrameLevel() + 1)
    pcall(o.top.SetFrameLevel, o.top, o.box:GetFrameLevel() + 3)
    -- The icon sits above the bar and its text, for an icon over the middle.
    pcall(o.icon.SetFrameLevel, o.icon, o.box:GetFrameLevel() + 4)

    -- The fill's edge follows the game's bar.
    if preview and bar then
        bar:ClearAllPoints()
        bar:SetAllPoints(o.box)
    end
    BB.Pin(o)

    -- Background.
    local c = cfg.bgColor
    o.bg:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
    AV.ApplyArtLayer(o.bgArt, AV.ArtForBar(cfg.bgArt, false))

    -- Fill color (or blend) and picture.
    PaintFill(o.fill, o.fillArt, o.clip, o, cfg)

    -- Frame.
    local er, eg, eb, ea = AV.BorderColor(cfg, BB.MatchRGB(cfg))
    o.border:Apply(cfg.edgeStyle, o.box, cfg.edgeSize, er, eg, eb, ea)

    PlaceSpark(o, cfg)

    -- Text: one line each. The name is cut off with "..." when long,
    -- never wrapped onto a second line.
    local tc = cfg.textColor
    o.name:SetTextColor(tc[1], tc[2], tc[3], tc[4] or 1)
    o.time:SetTextColor(tc[1], tc[2], tc[3], tc[4] or 1)
    o.name:ClearAllPoints()
    o.time:ClearAllPoints()
    o.name:SetWidth(0)
    o.name:SetWordWrap(false)
    pcall(o.name.SetMaxLines, o.name, 1)
    o.time:SetPoint("RIGHT", o.box, "RIGHT", -4, 0)
    o.time:SetJustifyH("RIGHT")
    -- Name across the bar: Left from the left end, Right up to the time,
    -- Center in the bar's middle (with the time's room kept on both
    -- sides, so it is centered and never runs under the time).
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
    o.time:SetShown(cfg.showTime)

    -- Icon: NyxStudio's own copy of the buff's picture, round on a
    -- backing in the bar's background color, or square.
    if not cfg.hideIcon then
        local round = cfg.iconShape == "ROUND"
        o.iconBack:SetShown(round)
        o.iconBack:SetColorTexture(c[1], c[2], c[3], 1)
        o.iconCopy:SetShown(round)
        o.iconSquare:SetShown(not round)
        o.iconBody.baseSize = cfg.barThickness
        CD.Tracker.ApplyItemStyle(o.iconBody, BB.IconLook(cfg))
        o.icon:Show()
    else
        if o.iconBody.style then
            CD.Tracker.ApplyItemStyle(o.iconBody, setmetatable({ showBorder = false, showRing = false, ringGlow = "NONE" }, { __index = cfg }))
        end
        o.icon:Hide()
    end
    BlizzardDress(o, cfg)
end
BB._Layout = Layout

-- Copies a font string's text (a hidden one too) into another. Returns
-- false when the game won't let it be read (in combat on 12.2).
local function CopyText(to, from)
    if not from then return false end
    return (pcall(function() to:SetText(from:GetText()) end))
end

-- Returns the spell name of overlay o's buff when addons can read it,
-- else nil.
function BB.ReadableName(o)
    if o.spellName then return o.spellName end
    if not (C_Spell and C_Spell.GetSpellName) then return nil end
    local function Name(id)
        if type(id) ~= "number" or Secret(id) then return nil end
        local ok, n = pcall(C_Spell.GetSpellName, id)
        if ok and type(n) == "string" and n ~= "" and not Secret(n) then return n end
        return nil
    end
    -- The game's own entry for the bar's cooldown ID.
    local cid = BB.ItemCooldownID(o.item)
    if cid and C_CooldownViewer and C_CooldownViewer.GetCooldownViewerCooldownInfo then
        local okI, info = pcall(C_CooldownViewer.GetCooldownViewerCooldownInfo, cid)
        if okI and type(info) == "table" then
            local n = Name(info.overrideSpellID) or Name(info.spellID)
            if n then return n end
        end
    end
    return Name(BB.ItemSpellID and BB.ItemSpellID(o.item))
end

-- Copies the bar's name, time and stack count, and the icon's picture,
-- where the game lets them be read. In combat on 12.2 it doesn't: the
-- name is the buff's spell name learned before, and the time and stack
-- count are left empty rather than showing a stale number.
local function CopyTexts(o)
    local _, _, iconTex, name, time, stacks = Parts(o.item)
    if o.name:IsShown() and not CopyText(o.name, name) then o.name:SetText(BB.ReadableName(o) or "") end
    if o.time:IsShown() and not CopyText(o.time, time) then o.time:SetText("") end
    if not CopyText(o.stacks, stacks) then o.stacks:SetText("") end
    local pic
    if iconTex then
        local ok, t = pcall(iconTex.GetTexture, iconTex)
        if ok and t ~= nil then pic = t end
    end
    if pic == nil then pic = o.iconFile end
    if pic ~= nil then
        if o.iconCopy:IsShown() then pcall(o.iconCopy.SetTexture, o.iconCopy, pic) end
        if o.iconSquare:IsShown() then pcall(o.iconSquare.SetTexture, o.iconSquare, pic) end
    end
end
BB._CopyTexts = CopyTexts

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

-- Shows or hides an overlay with its buff: while the game marks the buff
-- active (readable in combat), or, where it gives no such mark, while its
-- bar is shown. In Move mode every bar shows, so it can be dragged.
local function Track(o, cfg)
    if not o.isPreview and not BB.IsMade(o.cooldownID) then
        o:Hide()
        return false
    end
    local shown
    if BB.moveMode and o.cooldownID then
        shown = cfg.enabled
    else
        local active = BB.ItemActive(o.item)
        if active == nil then active = Visible(o.item) end
        -- A bar in a group follows its group's Visibility rules.
        local hiddenByGroup = CD.Groups and o.cooldownID and CD.Groups.HidesBuff(o.cooldownID)
        shown = cfg.enabled and not BB.hiddenByRule and not hiddenByGroup and active
    end
    shown = shown and true or false
    o:SetShown(shown)
    return shown
end
BB._Track = Track

--------------------------------------------------------------------------
-- Moving the bars (Move mode)
-- In Move mode every bar shows with a plate naming its buff and can be
-- dragged (out of combat); where it is dropped becomes its own spot.
--------------------------------------------------------------------------

-- Returns a frame's middle as x, y from the middle of the screen.
function BB.CenterOffset(f)
    local fx, fy = f:GetCenter()
    local ux, uy = UIParent:GetCenter()
    if not (fx and ux) then return 0, 0 end
    local fs, us = f:GetEffectiveScale() or 1, UIParent:GetEffectiveScale() or 1
    return (fx * fs - ux * us) / us, (fy * fs - uy * us) / us
end

-- Dragging is done by hand (the bar is put under the pointer each frame)
-- rather than with StartMoving: in game on 12.2 (December 14, 2026),
-- StartMoving on a bar whose fill is pinned to the game's bar left it
-- with no place at all (no points, GetCenter nil), so every drop saved
-- the middle of the screen and the bar could not be moved again.
local dragger

-- Returns the pointer's place in UIParent's units.
local function Cursor()
    local x, y = GetCursorPosition()
    local s = UIParent:GetEffectiveScale() or 1
    return (x or 0) / s, (y or 0) / s
end

-- Puts the bar being dragged under the pointer, each frame.
local function DragUpdate(self)
    local o = self.bar
    if not (o and o.moving) then self:Hide(); return end
    local cx, cy = Cursor()
    local x = math.floor(self.x0 + cx - self.cx0 + 0.5)
    local y = math.floor(self.y0 + cy - self.cy0 + 0.5)
    if x ~= o.dragX or y ~= o.dragY then
        o.dragX, o.dragY = x, y
        o:ClearAllPoints()
        o:SetPoint("CENTER", UIParent, "CENTER", x, y)
    end
end

-- Returns the frame that runs a drag, made on first use.
local function Dragger()
    if not dragger then
        dragger = CreateFrame("Frame")
        dragger:Hide()
        dragger:SetScript("OnUpdate", DragUpdate)
    end
    return dragger
end

local function DragStart(o)
    if AV.MoveMode and AV.MoveMode.TakeDrag(o) then return end
    if InCombatLockdown and InCombatLockdown() then return end
    local fx = o:GetCenter()
    if not fx then return end
    -- What is snapped to it follows while it is dragged.
    local spot = BB.spots[o.cooldownID]
    if spot then
        o.placedAt = nil
        spot:ClearAllPoints()
        spot:SetAllPoints(o)
    end
    -- From where it is on the screen (a snapped or grouped bar is placed
    -- on another frame).
    local cx, cy = BB.CenterOffset(o)
    o:ClearAllPoints()
    o:SetPoint("CENTER", UIParent, "CENTER", cx, cy)
    o.moving = true
    local dragger = Dragger()
    dragger.bar = o
    dragger.x0, dragger.y0 = BB.CenterOffset(o)
    dragger.cx0, dragger.cy0 = Cursor()
    o.dragX, o.dragY = nil, nil
    dragger:Show()
    if AV.Snap then AV.Snap.Begin(o) end
end

-- Ends a drag and saves where the bar is now as its own spot. The Nudge
-- window and Reset position (Shared/UIWidgets.lua) also call this after
-- shifting the bar, without a drag.
local function DragStop(o)
    if AV.MoveMode and AV.MoveMode.DropDrag(o) then return end
    if o.moving then
        o.moving = nil
        if dragger then dragger:Hide(); dragger.bar = nil end
    end
    o.dragX, o.dragY = nil, nil
    if not o:GetCenter() then return end
    o.placedAt = nil
    -- A bar in a group gets a new place inside it (Groups.lua).
    if CD.Groups and CD.Groups.OnMemberDragStop("B", o.cooldownID, o) then return end
    -- Snapping (Shared/Snap.lua) may move it and attach it first. A bar
    -- snapped to something keeps that (BB.SnapCfg); its own spot is kept
    -- too, for when the frame it is snapped to is missing.
    local sc = BB.SnapCfg(o.cooldownID, true)
    if AV.Snap then AV.Snap.Before(o, sc) end
    if AV.Snap and AV.Snap.IsSnapped(sc) then
        AV.SaveDraggedOffset(o, sc)
    else
        local e = BB.BarEntry(o.cooldownID)
        if e then e.snap = nil end
    end
    local x, y = BB.CenterOffset(o)
    BB.SetBarSpot(o.cooldownID, math.floor(x + 0.5), math.floor(y + 0.5))
    BB.PlaceOverlay(o)
end
BB._DragStart, BB._DragStop, BB._Dragger = DragStart, DragStop, Dragger

-- Makes a live bar draggable with its plate (on true) or not.
local function SetMovable(o, on)
    if on and o.cooldownID then
        o:EnableMouse(true)
        pcall(o.RegisterForDrag, o, "LeftButton")
        o:SetScript("OnDragStart", DragStart)
        o:SetScript("OnDragStop", DragStop)
        local cid = o.cooldownID
        o.nyxSnapName = function() return AV.BuffSpotFrame(cid) and "NyxStudioBuffSpot" .. cid or nil end
        o.nyxSnapCfg = function() return BB.SnapCfg(cid, true) end
        AV.UI.ShowMoverPlate(o, true, BB.ReadableName(o) or "Buff bar", {
            key = "buff:" .. cid,
            kind = "Buff bars",
            open = function()
                NS:OpenTab("buffs")
                if CD.Tab and CD.Tab._OpenEntry then CD.Tab._OpenEntry({ kind = "B", id = cid }) end
            end,
            -- Its length and thickness (Shared/MoveMode.lua). An animated
            -- fill keeps its 16:1 shape.
            size = {
                get = function() return o:GetWidth(), o:GetHeight() end,
                keep = function()
                    local look = BB.LookFor(cid)
                    return AV.UsesAnimatedArt(look, { "fillArt", "bgArt" }) and not look.animShapeFree
                end,
                set = function(wide, tall)
                    local own = BB.BarEntry(cid).own
                    own.barThickness = math.floor(Clamp(tall, BB.THICK_MIN, BB.THICK_MAX, 20) + 0.5)
                    own.barLength = math.floor(Clamp(wide - BB.IconGap(BB.LookFor(cid)), BB.LENGTH_MIN, BB.LENGTH_MAX, 200) + 0.5)
                    Layout(o, BB.LookFor(cid))
                end,
                done = function()
                    BB.ApplyAll()
                    if CD.Tab and CD.Tab.Share and CD.Tab.Share.LoadBBDraft then pcall(CD.Tab.Share.LoadBBDraft) end
                end,
            },
        })
    else
        if o.moving then DragStop(o) end
        o:SetScript("OnDragStart", nil)
        o:SetScript("OnDragStop", nil)
        AV.UI.ShowMoverPlate(o, false)
        BB.SetOverlayMouse(o, BB.LookForOverlay(o).tooltips ~= "NONE")
    end
end
BB._SetMovable = SetMovable

-- Turns Move mode on or off for the bars.
function BB.SetMoveMode(on)
    BB.moveMode = on and true or false
    BB.ApplyAll()
    -- The "Game's Buff Bars" box is no longer shown in Move mode
    -- (December 20, 2026): NyxStudio draws its own buff bars now. The
    -- frame is still laid over the game's, hidden, so a piece snapped to
    -- it before keeps its place.
    if BB.Viewer() then BB.Area() end
    BB.ShowArea(false)
end

--------------------------------------------------------------------------
-- Driver
--------------------------------------------------------------------------

local driver, scanTicker
local textClock = 0

-- Learns, places, pins and draws one overlay.
local function Draw(o, cfg)
    LearnBuff(o)
    if not BB.IsMade(o.cooldownID) then
        -- No Nyx bar for this buff: the game's bar shows as it is, or is
        -- kept invisible (never Hidden, so the game keeps updating it) when
        -- the setup says so.
        o:Hide()
        SetMovable(o, false)
        local item = o.item
        if BB.GetConfig().hideGameBars and type(item) == "table" then
            HideGameBar(item.Bar)
            HideGameBar(item.Icon)
            HideGameExtras(item)
        else
            ReleaseItem(item)
        end
        return
    end
    Layout(o, BB.LookForOverlay(o))
    SetMovable(o, BB.moveMode)
    if Track(o, cfg) then CopyTexts(o) end
end

-- Looks for item frames the overlays have not seen, and draws every
-- overlay.
function BB.ApplyAll()
    local cfg = BB.GetConfig()
    BB.UpdateVisibility()
    if cfg.enabled then
        for _, item in ipairs(BB.Items()) do
            if type(item) == "table" and item.GetObjectType then OverlayFor(item) end
        end
    end
    BB.UpdateStandIns(cfg)
    for _, o in pairs(BB.overlays) do Draw(o, cfg) end
    BB.StartDriver()
end

-- Stand-ins (December 15, 2026): the game makes a Tracked Bar for a buff
-- only some of the time (seen in game: Combat Wisdom on Tracked Bars, its
-- buff down, had no bar), and a Nyx bar is drawn over the game's bar. In
-- Move mode a Nyx bar with no game bar gets a stand-in (a hidden frame
-- that answers its cooldown ID), so it shows and can be placed. A
-- stand-in is dropped once the game makes the real bar.
BB.standIns = {}

function BB.UpdateStandIns(cfg)
    local real = {}
    for item, o in pairs(BB.overlays) do
        if not item.nyxStandIn and o.cooldownID then real[o.cooldownID] = true end
    end
    for id, item in pairs(BB.standIns) do
        if real[id] or not BB.IsMade(id) then
            local o = BB.overlays[item]
            if o then o:Hide(); SetMovable(o, false) end
            BB.overlays[item] = nil
            BB.standIns[id] = nil
        end
    end
    if not (cfg.enabled and BB.moveMode) or type(CreateFrame) ~= "function" then return end
    for id, e in pairs(cfg.bars) do
        if type(e) == "table" and e.own and not real[id] and not BB.standIns[id] then
            local item = CreateFrame("Frame", nil, UIParent)
            item:Hide()
            item.nyxStandIn = true
            item.GetCooldownID = function() return id end
            item.Bar = CreateFrame("StatusBar", nil, item)
            item.Icon = CreateFrame("Frame", nil, item)
            BB.standIns[id] = item
            OverlayFor(item)
        end
    end
end

-- Runs every frame while the bars are on: which bars show every frame,
-- text a few times a second. The fills move by themselves.
local function OnUpdate(_, elapsed)
    local cfg = BB.GetConfig()
    textClock = textClock + (elapsed or 0)
    local doText = textClock >= BB.TEXT_SECONDS
    if doText then textClock = 0 end
    local changed
    for _, o in pairs(BB.overlays) do
        local shown = Track(o, cfg)
        if shown and doText then CopyTexts(o) end
        -- A bar that just showed or hid restacks its group when that group
        -- closes gaps (Groups.lua; requested December 15, 2026).
        if shown ~= o.wasShown then
            o.wasShown = shown
            if o.cooldownID then
                changed = changed or {}
                changed[#changed + 1] = o.cooldownID
            end
        end
    end
    if changed and CD.Groups and CD.Groups.BuffShownChanged then
        for _, cid in ipairs(changed) do CD.Groups.BuffShownChanged(cid) end
    end
end
BB._OnUpdate = OnUpdate

-- Finds item frames the overlays have not seen yet; out of combat, learns
-- each bar's buff again (the game reuses its frames), pins its fill again
-- (the game's bar or ours may have moved) and keeps the game's bar
-- invisible.
local function Scan()
    local cfg = BB.GetConfig()
    BB.UpdateVisibility()
    if not cfg.enabled then return end
    for _, item in ipairs(BB.Items()) do
        if type(item) == "table" and item.GetObjectType and not BB.overlays[item] then
            Draw(OverlayFor(item), cfg)
        end
    end
    if InCombatLockdown and InCombatLockdown() then return end
    if BB.redrawAfterCombat then
        BB.redrawAfterCombat = nil
        BB.ApplyAll()
        return
    end
    for item, o in pairs(BB.overlays) do
        local was = o.cooldownID
        LearnBuff(o)
        if o.cooldownID ~= was or not BB.IsMade(o.cooldownID) then
            Draw(o, cfg)
        else
            HideGameBar(item.Bar)
            if type(item.Icon) == "table" then HideGameBar(item.Icon) end
            BB.PlaceOverlay(o)
            BB.Pin(o)
            if o:IsShown() then
                local want = math.min(9000, TopLevel(item) + 2)
                if o:GetFrameLevel() ~= want then pcall(o.SetFrameLevel, o, want); Layout(o, BB.LookForOverlay(o)) end
            end
        end
    end
end
BB._Scan = Scan

-- Starts the every-frame driver and the scan while the bars are on, and
-- stops them (hiding every overlay, giving the game's bars back their
-- opacity and width) while they are off.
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
        BB.RestoreGameWidths()
    end
end

--------------------------------------------------------------------------
-- The buff bar area in Move mode
-- The game's buff bars are an Edit Mode frame: NyxStudio does not move
-- them (that is Edit Mode's place, and moving them from addon code would
-- fight its saved layout). A box (NyxStudioBuffBarArea) lies over them;
-- since December 20, 2026 it is no longer shown in Move mode (NyxStudio
-- draws its own buff bars), but pieces snapped to it before keep their
-- place. BB.ShowArea still shows it when asked. It cannot be dragged.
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

-- Draws a bar as soon as the game hands it out, after the game's own
-- function has finished.
local hooked = false
function BB.HookViewer()
    if hooked then return end
    local viewer = BB.Viewer()
    if not (viewer and type(viewer.OnAcquireItemFrame) == "function" and type(hooksecurefunc) == "function") then return end
    hooked = pcall(hooksecurefunc, viewer, "OnAcquireItemFrame", function(_, item)
        pcall(function()
            local cfg = BB.GetConfig()
            if cfg.enabled and type(item) == "table" and item.GetObjectType then
                local o = OverlayFor(item)
                LearnBuff(o)
                Layout(o, BB.LookForOverlay(o))
            end
        end)
    end) and true or false
end

-- Starts the buff bars once the Cooldowns tool is on.
function BB.Init()
    BB.ApplyAll()
    -- The area box exists from login, so a piece attached to it finds it.
    pcall(BB.Area)
    if C_Timer and C_Timer.After then C_Timer.After(2, function() pcall(BB.Area) end) end
end

--------------------------------------------------------------------------
-- Preview
-- Sample bars made by NyxStudio, so an appearance can be seen before any
-- buff is up or on the Tracked Bars. A sample has the same parts the
-- game's bars have (Bar with Name and Duration, Icon with Icon), and its
-- overlay is built and drawn the same way, but kept apart from the live
-- ones; its own bar sits right under the overlay, so the pin needs no
-- distance.
--------------------------------------------------------------------------

BB.PREVIEW_SECONDS = 12
-- Where the sample bars start in the preview (from the left panel's
-- top-left corner), how many there are, the gap between them, and the
-- width they fit in.
BB.PREVIEW_X, BB.PREVIEW_Y = 0, 0
BB.PREVIEW_COUNT = 3
BB.PREVIEW_GAP = 8
BB.PREVIEW_W = 220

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
    item.preview.isPreview = true
    return item
end

-- Shows a buff on a sample bar: its name and icon, and a value that
-- counts down from the preview length, offset by start seconds.
function BB.SetPreviewBuff(item, name, icon, start)
    item.Bar.Name:SetText(name or "Buff")
    item.Icon.Icon:SetTexture(icon or 134400)
    item.offset = start or 0
end

-- Returns the share of its length a look's sample bars are drawn at so
-- they fit the preview's width (1 when they fit).
function BB.PreviewScale(item, cfg)
    local availW = BB.PREVIEW_W
    pcall(function() availW = item:GetWidth() end)
    local full = cfg.barLength + BB.IconGap(cfg)
    return math.min(1, availW / math.max(1, full))
end

-- Places a sample bar's overlay in the preview: the samples one under
-- another, from the preview's corner.
function BB.PlacePreview(o, cfg)
    local item = o.item
    local k = (item.previewIndex or 1) - 1
    o:SetScale(1)
    o:ClearAllPoints()
    o:SetPoint("TOPLEFT", item:GetParent(), "TOPLEFT", BB.PREVIEW_X, BB.PREVIEW_Y - k * (cfg.barThickness + BB.PREVIEW_GAP))
end

-- Draws a look on a sample bar. A bar longer than the preview is drawn
-- with its length made shorter (the text and thickness keep their size).
function BB.LayoutPreview(item, cfg)
    local s = BB.PreviewScale(item, cfg)
    if s < 1 then
        local gap = BB.IconGap(cfg)
        local len = math.max(8, (cfg.barLength + gap) * s - gap)
        cfg = setmetatable({ barLength = len }, { __index = cfg })
    end
    Layout(item.preview, cfg)
end

-- Moves a sample bar to the given time; its overlay's fill follows it,
-- and its text is copied.
function BB.TickPreview(item, now)
    local left = BB.PREVIEW_SECONDS - ((now + (item.offset or 0)) % BB.PREVIEW_SECONDS)
    item.Bar:SetValue(left)
    item.Bar.Duration:SetText(("%d"):format(math.ceil(left)))
    local o = item.preview
    o:SetShown(item:IsVisible())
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

-- Returns where the layout puts a cooldown ID: "ICON", "BAR" or "NONE",
-- from the saved layout and then the game's default categories; nil when
-- the layout cannot be read. (The viewers' GetCooldownIDs listed only one
-- of a Windwalker's buff icons on retail, December 16, 2026, so a buff
-- shown as a game icon read as "not in the Cooldown Manager".)
function BB.LayoutPlaceOf(cooldownID)
    local places = BB.LayoutPlaces()
    if not places then return nil end
    return places[cooldownID] or DefaultPlaces()[cooldownID] or "NONE"
end

-- Returns the current spec's Cooldown Manager buffs, each with where the
-- game shows it: { cooldownID, spellID, name, icon, place }, where place
-- is "BAR" (on Tracked Bars), "ICON" (on Tracked Buffs, as an icon) or
-- "NONE" (not shown, so not readable in combat), by place and then name.
-- The place comes from the layout; when it cannot be read, from which
-- viewer the buff's frame is in (frames exist only for some buffs).
-- With all, the spec's buffs not talented now are listed too, with
-- untalented = true (the game's category sets with their second argument
-- true; counted on the PTR December 16, 2026: Vengeance 35 buffs, 19 of
-- them learned).
function BB.GetBuffStatus(all)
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
    for _, id in ipairs(T.GetCDMBuffIDs(all)) do
        local info = T.GetCDMInfo(id)
        local spellID = T.CDMDisplaySpell(info)
        local name = spellID and T.GetSpellName(spellID)
        if name and (all or info.isKnown ~= false) then
            -- A frame of the game's own viewers decides first: it is
            -- where the game really shows the buff. (The layout data can
            -- hold more than one layout for a spec, and the one read may
            -- not be the one in use: seen December 3, 2026, Immolation
            -- Aura and Frailty on Tracked Bars listed as icons.)
            local place
            local frame, viewer = T.FindCDMFrame(id)
            local pending = T.PendingCDM and T.PendingCDM(id)
            if pending then
                place = (pending == T.CDM_TRACKED_BAR) and "BAR" or "ICON"
            elseif onBars[id] then
                place = "BAR"
            elseif frame then
                place = (viewer == BB.Viewer()) and "BAR" or "ICON"
            elseif places then
                place = places[id] or defaults[id] or "NONE"
            else
                place = "NONE"
            end
            table.insert(out, { cooldownID = id, spellID = spellID, name = name, icon = T.GetSpellIcon(spellID), place = place,
                untalented = info.isKnown == false or nil })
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
