-- NyxStudio/Modules/Cooldowns/Tracker.lua
-- Last updated: December 29, 2026 12:05pm Pacific
--
-- The tracker bars: rows, columns or diagonal steps of icons, one per
-- tracked entry (a spell, a buff or debuff, an item or a trinket slot),
-- each with an optional glow, bounce, stack or time text. Icons always
-- show the spell's, buff's or item's own icon. Bars can be square or
-- round, show only in chosen situations, and are placed by dragging in Move mode or
-- through the game's Edit Mode. Cooldown and aura fields can be
-- restricted values during combat, so every read of them is type-checked
-- inside pcall. Nothing here creates a frame until Tracker.Init runs,
-- which happens only when the Cooldowns tool is on.

local ADDON_NAME, NS = ...
local AV = NS.AV
local CD = NS:Module("cooldowns")

-- LibEditMode, looked up silently. LEM is nil when LibStub or LibEditMode
-- is missing; every use below checks it, and without it a bar is placed
-- by dragging only.
local LEM
if LibStub and LibStub.GetLibrary then
    local ok, lib = pcall(LibStub.GetLibrary, LibStub, "LibEditMode", true)
    if ok and type(lib) == "table" then LEM = lib end
end

-- Calls a LibEditMode method inside pcall. Returns false when the library
-- or the method is missing or the call fails, so a changed library never
-- stops the bars from loading.
local function LEMCall(method, ...)
    if not LEM or type(LEM[method]) ~= "function" then return false end
    return pcall(LEM[method], LEM, ...)
end

-- Returns true when v is one of the game's restricted ("secret") values,
-- which type() reports as numbers but which raise an error when compared
-- or used in arithmetic.
local function IsSecret(v)
    if type(v) == "nil" or type(issecretvalue) ~= "function" then return false end
    local ok, secret = pcall(issecretvalue, v)
    return ok and secret == true
end

-- Calls obj:method(...) inside pcall when obj has that method. Returns
-- true when the call worked.
local function CallIf(obj, method, ...)
    if not obj or type(obj[method]) ~= "function" then return false end
    return (pcall(obj[method], obj, ...))
end

local Tracker = {}
CD.Tracker = Tracker

-- Icon size limits (pixels), bounce durations (seconds) and the default
-- screen position of a new bar.
local ICON_SIZE_MIN, ICON_SIZE_MAX = 20, 80
local SPACING_MIN, SPACING_MAX = 0, 20
local BOUNCE_DURATION = 0.6
local EXTRA_BOUNCE_DURATION = 0.75
local LOOP_BOUNCE_PAUSE = 0.35
local DEFAULT_POINT, DEFAULT_X, DEFAULT_Y = "CENTER", 0, -40
local GOLD = { 1, 0.82, 0.1, 1 }

-- The game's own spell alert art (ActionButtonSpellAlertTemplate in
-- Blizzard_ActionBar): a burst flipbook 150 pixels wide on a 45 pixel
-- action button, then a looping ring flipbook covering 1.4 times the
-- button. Both sheets are 6 rows by 5 columns, 30 frames; the burst plays
-- in 0.7 seconds and the loop in 1 second.
local PROC_START_ATLAS = "UI-HUD-ActionBar-Proc-Start-Flipbook"
local PROC_LOOP_ATLAS = "UI-HUD-ActionBar-Proc-Loop-Flipbook"
local PROC_START_RATIO = 150 / 45
-- The loop reaches a bit further out than the game's 1.4 (December 22,
-- 2026: asked to extend beyond the icon a tad).
local PROC_LOOP_RATIO = 1.55
local FLIPBOOK_ROWS, FLIPBOOK_COLUMNS, FLIPBOOK_FRAMES = 6, 5, 30
local PROC_START_SECONDS, PROC_LOOP_SECONDS = 0.7, 1

-- A filled white circle. It masks round icons, gives round icons a round
-- cooldown swipe, and draws the ring glow behind a round icon.
local ROUND_MASK = "Interface\\CHARACTERFRAME\\TempPortraitAlphaMask"
local SQUARE_SWIPE = "Interface\\Buttons\\WHITE8X8"
local RING_RATIO = 1.34  -- 1.24 until December 22, 2026 (a bit further out)

Tracker.ICON_SIZE_MIN, Tracker.ICON_SIZE_MAX = ICON_SIZE_MIN, ICON_SIZE_MAX

-- Returns the new width and height when one side of an icon (side, at
-- old size) moves to new and the other side (other) follows at the same
-- ratio. Both stay within the icon size limits; when the other side
-- would go past one, the moved side stops where the ratio still holds.
function Tracker.KeepIconRatio(new, old, other)
    local function clamp(v) return math.max(ICON_SIZE_MIN, math.min(ICON_SIZE_MAX, v)) end
    new, old, other = tonumber(new) or 0, tonumber(old) or 0, tonumber(other) or 0
    if old <= 0 or other <= 0 then return clamp(new), clamp(other > 0 and other or new) end
    local follow = math.floor(other * new / old + 0.5)
    local held = clamp(follow)
    if held ~= follow then new = math.floor(held * old / other + 0.5) end
    return clamp(new), held
end
-- No fixed tracker limit (December 20, 2026: "why a limit at
-- all?"). The trackers list scrolls, and a tracker that doesn't load on
-- the spec in use skips its per-tick work (PollTick), so each spec can
-- keep its own HUD. MAX_BARS is only a guard against runaway saved
-- settings.
Tracker.MAX_BARS = 200
Tracker.MAX_ITEMS = 10
Tracker.STACK_POSITIONS = { "BOTTOMRIGHT", "BOTTOMLEFT", "TOPRIGHT", "TOPLEFT", "CENTER" }
-- How much bigger the old "Big" stack text was than the regular size (an
-- entry saved with stackSize BIG loads with this size and a thick outline).
Tracker.BIG_STACK_SCALE = 1.8
-- The stack and time texts' outlines and the range of their size (times
-- the regular number font).
Tracker.TEXT_OUTLINES = { "NONE", "OUTLINE", "THICKOUTLINE" }
Tracker.TEXT_SCALE_MIN, Tracker.TEXT_SCALE_MAX = 0.5, 2.5
Tracker.ROUND_MASK = ROUND_MASK
Tracker.PROC_START_ATLAS, Tracker.PROC_LOOP_ATLAS = PROC_START_ATLAS, PROC_LOOP_ATLAS

Tracker.bars = {}      -- [id] = { config = {...}, frame = Frame, itemFrames = {...} }
Tracker.testMode = false
Tracker.unlocked = false
Tracker.inCombat = false

--------------------------------------------------------------------------
-- Settings tables
-- Default settings for abilities and bars, and small value helpers.
--------------------------------------------------------------------------

-- What an entry can track. SPELL is a spell from the spellbook; BUFF is
-- any aura by spell ID or name, on the player or (as a debuff the player
-- cast) on the target; ITEM is an item by item ID; TRINKET follows
-- whatever trinket is equipped in slot 13 or 14.
Tracker.KINDS = { "SPELL", "BUFF", "ITEM", "TRINKET" }
-- How see-through an icon is while its spell cannot be cast yet ("Wait
-- until usable").
Tracker.UNUSABLE_ALPHA = 0.35

Tracker.TRIGGERS = { "COOLDOWN_READY", "BUFF_ACTIVE", "OVERLAY_GLOW", "ALWAYS_KNOWN" }

-- The triggers each kind offers, in menu order.
Tracker.KIND_TRIGGERS = {
    SPELL = { "COOLDOWN_READY", "BUFF_ACTIVE", "OVERLAY_GLOW", "ALWAYS_KNOWN" },
    BUFF = { "BUFF_ACTIVE", "ALWAYS_KNOWN" },
    ITEM = { "COOLDOWN_READY", "ALWAYS_KNOWN" },
    TRINKET = { "COOLDOWN_READY", "ALWAYS_KNOWN" },
}

-- Returns true when list holds value.
local function Contains(list, value)
    for _, v in ipairs(list) do
        if v == value then return true end
    end
    return false
end
Tracker.Contains = Contains

-- Returns the trigger a kind starts with.
function Tracker.DefaultTriggerFor(kind)
    if kind == "BUFF" then return "BUFF_ACTIVE" end
    return "COOLDOWN_READY"
end

-- Returns the default settings for one tracked entry. kind is one of
-- Tracker.KINDS (SPELL when nil). Fields that are nil or false leave their
-- feature off, so a saved entry or a pack that lacks them behaves as if
-- the feature were off.
function Tracker.CreateDefaultItemConfig(spellID, kind)
    kind = Contains(Tracker.KINDS, kind) and kind or "SPELL"
    return {
        kind = kind,
        spellID = spellID,          -- SPELL and BUFF
        cdmID = nil,                -- BUFF: the game's Cooldown Manager entry it follows (a cooldown ID)
        auraName = nil,             -- BUFF: a name to look the aura up by when there is no spell ID
        auraUnit = "player",        -- BUFF: "player" (a buff on you) or "target" (your debuff on the target)
        itemID = nil,               -- ITEM
        slot = 13,                  -- TRINKET: 13 (top) or 14 (bottom)
        trigger = Tracker.DefaultTriggerFor(kind), -- one of Tracker.TRIGGERS
        -- The Ready glow: while the icon is active (see trigger). Its look:
        -- PROC (the game's proc glow), NYX (a soft, still glow), PULSE
        -- (the same, breathing) or BLAZE (the game's glow with flames
        -- turning behind the icon). Its color: the look's own (gold for
        -- PROC, white for BLAZE, the class color for the others), glowColor with glowTint
        -- on, or the icon's edge color with glowMatch on.
        glow = true,
        glowTint = false,
        glowMatch = false,
        glowLook = "PROC",
        glowColor = { 1, 0.82, 0.1, 1 },
        glowSize = 1,               -- BLAZE: how far the flames reach
        glowPower = "REGULAR",      -- BLAZE: how bright they are (Tracker.BLAZE_POWER)
        -- The Proc glow (spells): while the game lights the spell (a free,
        -- empowered or extra cast). It takes the Ready glow's place, and
        -- has the same settings; its own color is gold, or white for BLAZE.
        procGlow = false,
        procTint = false,
        procMatch = false,
        procLook = "PROC",
        procColor = { 1, 0.82, 0.1, 1 },
        procSize = 1,
        procPower = "REGULAR",
        -- The icon's own shape and edge (Tracker.LOOK_FIELDS), or nil for
        -- the tracker's.
        look = nil,
        bounce = true,
        bounceStyle = "REGULAR",    -- REGULAR | EXTRA
        bounceWhen = "ONCE",        -- ONCE (when it becomes active) | LOOP (keeps the animation while active)
        hideOnCooldown = false,     -- show only while ready (for a buff: only while it is up)
        needUsable = false,         -- spells: ready also needs the spell usable now (enough resources)
        greyOnCooldown = false,     -- spells: the icon is drawn in gray while not ready (December 22, 2026)
        castAnim = false,           -- spells: the game's action button effects while you cast it (December 23, 2026)

        -- The stack count's and the time left's appearance: Pos is
        -- BOTTOMRIGHT, BOTTOMLEFT, TOPRIGHT, TOPLEFT or CENTER, Scale the
        -- size (1 is the regular number font), Outline NONE, OUTLINE or
        -- THICKOUTLINE, and Color { r, g, b, a }.
        stackPos = "BOTTOMRIGHT",
        stackScale = 1,
        stackOutline = "OUTLINE",
        stackColor = { 1, 1, 1, 1 },
        timePos = "BOTTOMRIGHT",
        timeScale = 1,
        timeOutline = "OUTLINE",
        timeColor = { 1, 1, 1, 1 },

        -- Text in the icon's corner. showStacks shows the aura's stack
        -- count (or an item's count); showDuration shows the seconds left
        -- (aura time for BUFF_ACTIVE, otherwise the cooldown left).
        showStacks = false,
        showDuration = false,
        -- With showDuration: the seconds only show once this few are left
        -- (0: always); the swipe shows before that (December 22, 2026).
        timeUnder = 0,

        -- Rules saved by earlier versions (time left and stack rules).
        -- The rules were taken out in 1.5.11 and are no longer used; a
        -- saved list is kept so it is not lost if they come back.
        conditions = nil,
    }
end

-- Empties a table and returns it.
local function Wipe(t)
    for k in pairs(t) do t[k] = nil end
    return t
end

--------------------------------------------------------------------------
-- Hidden values
-- In restricted content (combat, Mythic+, raids, PvP) some values are
-- "secret": addon code may hand them to the game (text through
-- SetFormattedText, the *FromBoolean setters, SetAlpha, SetVertexColor)
-- and test them for presence, but may not compare them, do arithmetic on
-- them or branch on them. The game has no function an addon can call to
-- compare a hidden number. Every read of such a value is type-checked
-- before it is used.
--------------------------------------------------------------------------

-- Returns the default settings for a new bar: a locked horizontal row of
-- 64 pixel icons, centered and 40 pixels below the middle of the screen.
function Tracker.CreateDefaultBarConfig()
    return {
        name = "New Tracker",
        -- false turns the bar off: it is hidden everywhere (even with test
        -- values, Move mode and Edit Mode) and its icons are not updated.
        -- Its settings are kept, so turning it back on brings it back.
        enabled = true,
        orientation = "HORIZONTAL", -- HORIZONTAL | VERTICAL | DIAGONAL_UP | DIAGONAL_DOWN
        growth = "FORWARD",         -- FORWARD | REVERSE: the order of the icons
        -- Where the shown icons gather when some are hidden (with Close the
        -- gaps on): START is the left (a row) or the top (a column), END
        -- the right or the bottom, CENTER the middle, so the bar grows
        -- outward both ways. Older bars get START, or END when reversed.
        growFrom = "START",         -- START | CENTER | END
        iconSize = 64,
        iconHeight = 0, -- 0 keeps the icons square
        spacing = 4,
        iconShape = "SQUARE",       -- SQUARE | ROUND
        background = "BAR",         -- BAR (behind the whole bar) | ICONS (one per icon) | NONE; used only with the ElvUI look on
        -- Every icon's border, ring and ring glow (see Tracker.ApplyItemStyle):
        -- a solid border in the icon's shape, borderSize pixels wide; the
        -- ring (ringArt "DEFAULT" is NyxStudio's ring, or a relic ring's
        -- name for a round icon) tinted ringColor (white keeps its own
        -- colors); and ringGlow "NONE", "GLOW" or "PULSE" in ringGlowColor.
        showBorder = false,
        borderSize = 2,
        borderColor = { 0, 0, 0, 1 },
        showRing = false,
        ringArt = "DEFAULT",
        ringColor = { 1, 1, 1, 1 },
        ringGlow = "NONE",
        ringGlowColor = { 1, 0.82, 0.1, 1 },
        -- The frame round the whole bar (see Tracker.ApplyBarArt): one of
        -- the bars' borders (edgeStyle, a key of AV.BORDER_STYLES, or nil
        -- for none) at edgeSize, in edgeColor or, with edgeMatch, the
        -- ring color; a background color (showBackdrop, bgColor); and a
        -- fill picture (fillArt, an art cfg, or nil). framePadding is how
        -- far the frame, background and fill reach past the icons.
        edgeStyle = nil,
        edgeSize = 12,
        edgeColor = { 1, 1, 1, 1 },
        edgeMatch = true,
        showBackdrop = false,
        bgColor = { 0, 0, 0, 0.6 },     -- plain black, 60% solid (AV.DEFAULT_BAR_BG)
        fillArt = nil,
        framePadding = 4,
        closeGaps = true,           -- icons move together when one is hidden
        tooltips = "OUT_OF_COMBAT", -- mouse over an icon shows its tooltip: NONE | OUT_OF_COMBAT | ALWAYS
        -- When the bar shows: the shared Visibility rules (cfg.loadOn,
        -- Shared/ShowWhen.lua), nil for always. Test values and Move mode
        -- always show the bar.
        loadOn = nil,
        x = DEFAULT_X,
        y = DEFAULT_Y,
        locked = true,
        items = {},
        -- Positions saved per Edit Mode layout, keyed by layout name (see
        -- ResolveBarPosition). A layout with no entry here uses the
        -- classic position held in the fields below.
        editModePositions = {},

        -- Classic position: the anchor target and the offset from it.
        -- anchorFrameName = nil anchors the bar to the screen (UIParent).
        -- xFrac and yFrac hold the offset as a fraction of the target's
        -- size; they start nil and are filled in the first time the
        -- position is worked out (AV.ResolveAnchorTarget in
        -- Shared/AnchorSupport.lua). They never apply to
        -- editModePositions entries.
        point = DEFAULT_POINT,
        relativePoint = DEFAULT_POINT,
        anchorFrameName = nil,
        xFrac = nil,
        yFrac = nil,
    }
end

-- Returns a deep copy of a plain table.
local function DeepCopy(t)
    if type(t) ~= "table" then return t end
    local out = {}
    for k, v in pairs(t) do out[k] = DeepCopy(v) end
    return out
end
Tracker.DeepCopy = DeepCopy

--------------------------------------------------------------------------
-- Filling in saved settings
-- Every bar goes through NormalizeBarConfig when it is made live, so
-- settings saved before a field existed get its default, and a field
-- holding a value it cannot have is set back to its default. Unknown
-- fields are left alone.
--------------------------------------------------------------------------

local BAR_CHOICES = {
    orientation = { "HORIZONTAL", "VERTICAL", "DIAGONAL_UP", "DIAGONAL_DOWN" },
    growth = { "FORWARD", "REVERSE" },
    iconShape = { "SQUARE", "ROUND" },
}
local BACKGROUNDS = { "BAR", "ICONS", "NONE" }
Tracker.BACKGROUNDS = BACKGROUNDS
local GROW_FROM = { "START", "CENTER", "END" }
Tracker.GROW_FROM = GROW_FROM
local TOOLTIP_MODES = { "NONE", "OUT_OF_COMBAT", "ALWAYS" }
Tracker.TOOLTIP_MODES = TOOLTIP_MODES
local BAR_FLAGS = {
    enabled = true, closeGaps = true,
    showBorder = false, showRing = false, showBackdrop = false,
    -- The icons' border and ring glow take the ring's color.
    borderMatch = false, ringGlowMatch = false,
    -- Moving the icon width or height moves the other with it, so the
    -- icons keep their width-to-height ratio.
    lockRatio = false,
}
-- The icon style's and the bar frame's colors and their defaults.
local BAR_COLORS = {
    borderColor = { 0, 0, 0, 1 },
    ringColor = { 1, 1, 1, 1 },
    ringGlowColor = { 1, 0.82, 0.1, 1 },
    edgeColor = { 1, 1, 1, 1 },
    bgColor = { 0, 0, 0, 0.6 },
}
-- The thickest icon border and the widest frame padding offered.
Tracker.BORDER_MAX = 6
Tracker.PADDING_MAX = 20
-- The bar's art settings that hold a picture (checked like the Cast Bar's).
Tracker.ART_FIELDS = { "fillArt" }
Tracker.BAR_CHOICES = BAR_CHOICES

-- Returns n clamped to lo..hi, or fallback when n is not a number.
local function ClampNumber(n, lo, hi, fallback)
    if type(n) ~= "number" or n ~= n then return fallback end
    return math.max(lo, math.min(hi, n))
end

-- Returns true when the color has three or four numbers.
local function IsColor(c)
    return type(c) == "table" and type(c[1]) == "number" and type(c[2]) == "number" and type(c[3]) == "number"
end

-- Returns true when two colors are close to each other.
local function SameColor(a, b)
    return math.abs(a[1] - b[1]) < 0.01 and math.abs(a[2] - b[2]) < 0.01 and math.abs(a[3] - b[3]) < 0.01
end

-- Fields an entry may hold from older settings that are dropped when it
-- loads: a custom Lua condition, a chosen icon picture, the effect played
-- when the icon became active, and the resource settings.
local DROPPED_ITEM_FIELDS = {
    "customCode", "customCodeEnabled", "iconOverride", "procModel", "procTexture",
    "effectOnIcon", "effectX", "effectY", "effectSize", "effectWhen",
    "resourcePowerType", "resourceComparison", "resourceThreshold",
}

-- The metrics a saved rule can have (rules are kept, not used).
local RULE_METRICS = { "STACKS", "DURATION" }

Tracker.GLOW_LOOKS = { PROC = true, NYX = true, PULSE = true, BLAZE = true }
-- How far a Blaze glow can reach (1 is its regular size).
Tracker.BLAZE_MIN, Tracker.BLAZE_MAX = 0.4, 1.6
-- How bright its flames are.
Tracker.BLAZE_POWER = { LOW = 0.35, REGULAR = 0.65, HIGH = 1 }

-- An icon's own look (item.look, December 23, 2026): its shape and edge.
-- A field it lacks, or an icon without one, follows the tracker.
Tracker.LOOK_FIELDS = { "iconShape", "showBorder", "borderSize", "borderColor", "borderMatch", "showRing", "ringArt", "ringColor" }

-- Drops what an icon's own look can't have.
function Tracker.NormalizeItemLook(item)
    local look = item.look
    if type(look) ~= "table" then item.look = nil return end
    if look.iconShape ~= "ROUND" and look.iconShape ~= "SQUARE" then look.iconShape = nil end
    for _, k in ipairs({ "showBorder", "borderMatch", "showRing" }) do
        if type(look[k]) ~= "boolean" then look[k] = nil end
    end
    for _, k in ipairs({ "borderColor", "ringColor" }) do
        if not IsColor(look[k]) then look[k] = nil end
    end
    if look.borderSize ~= nil then look.borderSize = math.floor(ClampNumber(look.borderSize, 1, Tracker.BORDER_MAX, 2) + 0.5) end
    if look.ringArt ~= nil and AV and AV.CleanRingArt then look.ringArt = AV.CleanRingArt(look.ringArt) end
    if next(look) == nil then item.look = nil end
end

-- Returns the settings an icon is drawn with: its tracker's, with its own
-- look over them.
function Tracker.ItemLook(item, barCfg)
    if not (item and type(item.look) == "table") then return barCfg end
    return setmetatable({}, { __index = function(_, k)
        local own = item.look and item.look[k]
        if own ~= nil then return own end
        return barCfg[k]
    end })
end

-- Sets one field of an icon's own look (made from the tracker's when it
-- has none).
function Tracker.SetItemLook(item, barCfg, key, value)
    if type(item.look) ~= "table" then
        item.look = {}
        for _, k in ipairs(Tracker.LOOK_FIELDS) do item.look[k] = DeepCopy(barCfg[k]) end
    end
    item.look[key] = value
end

-- Returns the color of an icon's edge (its ring, or its plain edge), or
-- nil with none.
function Tracker.EdgeColor(look)
    if not look then return nil end
    if look.showRing then
        if not IsColor(look.ringColor) then return nil end
        local c = look.ringColor
        local r, g, b = AV.EdgeMatchRGB(look.iconShape == "ROUND" and look.ringArt or nil, c[1], c[2], c[3])
        if r ~= c[1] or g ~= c[2] or b ~= c[3] then return { r, g, b, 1 } end
        return c
    end
    if look.showBorder then return IsColor(look.borderColor) and look.borderColor or nil end
    return nil
end

-- Returns the color a tracker's frame matches: its first icon's edge.
function Tracker.BarEdgeColor(cfg)
    local item = type(cfg.items) == "table" and cfg.items[1]
    return Tracker.EdgeColor(Tracker.ItemLook(item, cfg)) or { 1, 1, 1, 1 }
end

-- What "Apply to every icon on this tracker" copies: how an icon looks
-- (not what it tracks, or when it is ready, hidden or dimmed).
Tracker.APPEARANCE_FIELDS = {
    "glow", "glowTint", "glowMatch", "glowLook", "glowColor", "glowSize", "glowPower",
    "procGlow", "procTint", "procMatch", "procLook", "procColor", "procSize", "procPower",
    "bounce", "bounceStyle", "bounceWhen", "showStacks", "showDuration", "timeUnder",
    "stackPos", "stackScale", "stackOutline", "stackColor", "timePos", "timeScale", "timeOutline", "timeColor",
    "greyOnCooldown", "castAnim",
}

-- Gives every other icon of tracker barId the appearance of its icon
-- index, and the tracker the same shape and edge, so new icons start with
-- them. Returns how many icons changed, and what was there before (for
-- Tracker.RestoreAppearance).
function Tracker.ApplyAppearance(barId, index)
    local bar = Tracker.bars[barId]
    local from = bar and bar.config.items[index]
    if not from then return 0 end
    local cfg = bar.config
    local before = { items = {}, bar = { ownIconStyle = cfg.ownIconStyle } }
    local look = {}
    local shown = Tracker.ItemLook(from, cfg)
    for _, k in ipairs(Tracker.LOOK_FIELDS) do
        look[k] = DeepCopy(shown[k])
        before.bar[k] = DeepCopy(cfg[k])
    end
    local n = 0
    for i, item in ipairs(cfg.items) do
        if i ~= index then
            local was = { item = item, look = DeepCopy(item.look), fields = {} }
            for _, k in ipairs(Tracker.APPEARANCE_FIELDS) do
                was.fields[k] = DeepCopy(item[k])
                item[k] = DeepCopy(from[k])
            end
            before.items[#before.items + 1] = was
            n = n + 1
        end
        item.look = DeepCopy(look)
    end
    for k, v in pairs(look) do cfg[k] = DeepCopy(v) end
    cfg.ownIconStyle = true
    Tracker.ApplyBarConfig(barId)
    return n, before
end

-- Puts back what Tracker.ApplyAppearance changed.
function Tracker.RestoreAppearance(barId, before)
    local bar = Tracker.bars[barId]
    if not (bar and before) then return false end
    for _, was in ipairs(before.items) do
        for _, k in ipairs(Tracker.APPEARANCE_FIELDS) do was.item[k] = DeepCopy(was.fields[k]) end
        was.item.look = DeepCopy(was.look)
    end
    for _, k in ipairs(Tracker.LOOK_FIELDS) do bar.config[k] = DeepCopy(before.bar[k]) end
    bar.config.ownIconStyle = before.bar.ownIconStyle
    Tracker.ApplyBarConfig(barId)
    return true
end

-- Fills in one entry's missing or bad fields. A saved entry with no
-- glowTint keeps a color it was given: a glow color other than the
-- default gold counts as tinted. A trigger the entry's kind does not
-- offer (such as a saved CUSTOM or RESOURCE trigger) becomes the kind's
-- default: Ready, or It is up for a buff. The fields in
-- DROPPED_ITEM_FIELDS are removed, and so are saved rules on any metric
-- other than RULE_METRICS (such as a Resource rule). Rules are no longer
-- used (see the conditions field); valid ones are kept.
function Tracker.NormalizeItemConfig(item)
    if not Contains(Tracker.KINDS, item.kind) then item.kind = "SPELL" end
    for _, field in ipairs(DROPPED_ITEM_FIELDS) do item[field] = nil end
    if type(item.conditions) == "table" then
        for i = #item.conditions, 1, -1 do
            local rule = item.conditions[i]
            if type(rule) ~= "table" or not Contains(RULE_METRICS, rule.metric) then table.remove(item.conditions, i) end
        end
        if #item.conditions == 0 then item.conditions = nil end
    elseif item.conditions ~= nil then
        item.conditions = nil
    end
    if not Contains(Tracker.KIND_TRIGGERS[item.kind], item.trigger) then item.trigger = Tracker.DefaultTriggerFor(item.kind) end
    if type(item.cdmID) ~= "number" then item.cdmID = nil end
    if type(item.spellID) == "string" then item.spellID = tonumber(item.spellID) end
    if type(item.spellID) ~= "number" or item.spellID ~= item.spellID then item.spellID = nil end
    if item.auraUnit ~= "player" and item.auraUnit ~= "target" then item.auraUnit = "player" end
    if type(item.auraName) ~= "string" or item.auraName == "" then item.auraName = nil end
    if item.slot ~= 13 and item.slot ~= 14 then item.slot = 13 end
    if type(item.itemID) ~= "number" then item.itemID = nil end
    if item.bounceStyle ~= "REGULAR" and item.bounceStyle ~= "EXTRA" then item.bounceStyle = "REGULAR" end
    if item.bounceWhen ~= "ONCE" and item.bounceWhen ~= "LOOP" then item.bounceWhen = "ONCE" end
    if type(item.hideOnCooldown) ~= "boolean" then item.hideOnCooldown = false end
    if type(item.needUsable) ~= "boolean" then item.needUsable = false end
    if type(item.greyOnCooldown) ~= "boolean" then item.greyOnCooldown = false end
    if type(item.castAnim) ~= "boolean" then item.castAnim = false end
    for _, key in ipairs({ "glowPower", "procPower" }) do
        if not Tracker.BLAZE_POWER[item[key]] then item[key] = "REGULAR" end
    end
    for _, key in ipairs({ "glowSize", "procSize" }) do
        local v = tonumber(item[key])
        if not v or v ~= v then v = 1 end
        item[key] = math.max(Tracker.BLAZE_MIN, math.min(Tracker.BLAZE_MAX, v))
    end
    for _, key in ipairs({ "glowLook", "procLook" }) do
        if not Tracker.GLOW_LOOKS[item[key]] then item[key] = "PROC" end
    end
    if not IsColor(item.procColor) then item.procColor = { GOLD[1], GOLD[2], GOLD[3], 1 } end
    if type(item.procTint) ~= "boolean" then item.procTint = false end
    if type(item.procMatch) ~= "boolean" then item.procMatch = false end
    Tracker.NormalizeItemLook(item)
    if type(item.glowMatch) ~= "boolean" then item.glowMatch = false end
    item.timeUnder = math.max(0, math.min(600, tonumber(item.timeUnder) or 0))
    if type(item.procGlow) ~= "boolean" then item.procGlow = false end
    -- An entry saved with the old stack size (REGULAR or BIG) gets the
    -- matching size and outline.
    local big = item.stackSize == "BIG"
    item.stackSize = nil
    for _, which in ipairs({ "stack", "time" }) do
        local pos, scale, outline, color = which .. "Pos", which .. "Scale", which .. "Outline", which .. "Color"
        if not Contains(Tracker.STACK_POSITIONS, item[pos]) then item[pos] = "BOTTOMRIGHT" end
        if type(item[scale]) ~= "number" or item[scale] ~= item[scale] then
            item[scale] = (which == "stack" and big) and Tracker.BIG_STACK_SCALE or 1
        end
        item[scale] = math.max(Tracker.TEXT_SCALE_MIN, math.min(Tracker.TEXT_SCALE_MAX, item[scale]))
        if not Contains(Tracker.TEXT_OUTLINES, item[outline]) then
            item[outline] = (which == "stack" and big) and "THICKOUTLINE" or "OUTLINE"
        end
        if not IsColor(item[color]) then item[color] = { 1, 1, 1, 1 } end
    end
    if not IsColor(item.glowColor) then item.glowColor = { GOLD[1], GOLD[2], GOLD[3], 1 } end
    if type(item.glowTint) ~= "boolean" then item.glowTint = not SameColor(item.glowColor, GOLD) end
    return item
end

-- Fills in one bar's missing or bad fields and its entries'. Entries that
-- are not tables are dropped.
function Tracker.NormalizeBarConfig(cfg)
    Tracker.MoveOldShowRules(cfg)
    for field, choices in pairs(BAR_CHOICES) do
        if not Contains(choices, cfg[field]) then cfg[field] = choices[1] end
    end
    if not Contains(BACKGROUNDS, cfg.background) then cfg.background = "BAR" end
    if not Contains(TOOLTIP_MODES, cfg.tooltips) then cfg.tooltips = "OUT_OF_COMBAT" end
    -- A bar saved before growFrom existed keeps its old look: its icons
    -- gathered where the order starts.
    if not Contains(GROW_FROM, cfg.growFrom) then cfg.growFrom = cfg.growth == "REVERSE" and "END" or "START" end
    for field, default in pairs(BAR_FLAGS) do
        if type(cfg[field]) ~= "boolean" then cfg[field] = default end
    end
    cfg.iconSize = ClampNumber(cfg.iconSize, ICON_SIZE_MIN, ICON_SIZE_MAX, 64)
    -- 0 (or nothing saved) keeps the icons square at iconSize.
    if tonumber(cfg.iconHeight) and tonumber(cfg.iconHeight) > 0 then
        cfg.iconHeight = ClampNumber(cfg.iconHeight, ICON_SIZE_MIN, ICON_SIZE_MAX, cfg.iconSize)
    else
        cfg.iconHeight = 0
    end
    cfg.spacing = ClampNumber(cfg.spacing, SPACING_MIN, SPACING_MAX, 4)
    for field, default in pairs(BAR_COLORS) do
        if not IsColor(cfg[field]) then cfg[field] = { default[1], default[2], default[3], default[4] } end
    end
    cfg.borderSize = math.floor(ClampNumber(cfg.borderSize, 1, Tracker.BORDER_MAX, 2) + 0.5)
    cfg.framePadding = math.floor(ClampNumber(cfg.framePadding, 0, Tracker.PADDING_MAX, 4) + 0.5)
    if AV and AV.CleanRingArt then
        cfg.ringArt = AV.CleanRingArt(cfg.ringArt)
        cfg.ringGlow = AV.CleanRingGlow(cfg.ringGlow)
    end
    if type(cfg.fillArt) ~= "table" then cfg.fillArt = nil end
    if AV and AV.FixBorderSettings then
        -- The bar's size, for the art check: its icons' box.
        local w, h = Tracker.FrameSizeFor(cfg)
        cfg.width, cfg.height = w, h
        AV.FixBorderSettings(cfg, Tracker.ART_FIELDS, ('the tracker bar "%s"'):format(tostring(cfg.name or "Tracker")))
        cfg.width, cfg.height = nil, nil
    end
    if type(cfg.items) ~= "table" then cfg.items = {} end
    for i = #cfg.items, 1, -1 do
        if type(cfg.items[i]) ~= "table" then table.remove(cfg.items, i) end
    end
    for _, item in ipairs(cfg.items) do Tracker.NormalizeItemConfig(item) end
    -- The always-on ring glow a tracker had (until December 23, 2026) is
    -- each icon's Ready glow now: an icon with a glow of its own keeps
    -- that one, the others take the ring glow's look and color.
    if cfg.ringGlow ~= "NONE" then
        local c = (cfg.ringGlowMatch and cfg.ringColor) or cfg.ringGlowColor
        for _, item in ipairs(cfg.items) do
            if not item.glow then
                item.glow, item.glowLook = true, cfg.ringGlow == "PULSE" and "PULSE" or "NYX"
                item.glowTint, item.glowMatch, item.glowColor = true, false, DeepCopy(c)
            end
        end
        cfg.ringGlow = "NONE"
    end
    return cfg
end

--------------------------------------------------------------------------
-- Position and frame size
--------------------------------------------------------------------------

-- Returns point, target, relativePoint, x, y, lost for a bar's SetPoint
-- call. layoutName is the active Edit Mode layout, or nil.
--
-- A position saved for that layout comes first and is always relative to
-- the screen: Edit Mode places its elements itself and cannot attach one
-- to another addon's frame, so the anchor target is ignored here and lost
-- is false. Otherwise the classic position is used: the anchor target
-- with its fractional offset. lost is true when a named anchor target
-- cannot be found.
local function ResolveBarPosition(cfg, layoutName)
    -- A bar in a group (Groups.lua) sits on its group.
    if CD.Groups then
        local point, target, relativePoint, x, y = CD.Groups.TrackerPosition(cfg)
        if point then return point, target, relativePoint, x, y, false end
    end
    if layoutName and cfg.editModePositions and cfg.editModePositions[layoutName] then
        local pos = cfg.editModePositions[layoutName]
        local point = pos.point or DEFAULT_POINT
        return point, UIParent, point, pos.x or 0, pos.y or 0, false
    end

    local point = cfg.point or DEFAULT_POINT
    local relativePoint = cfg.relativePoint or DEFAULT_POINT

    if AV and AV.ResolveAnchorTarget then
        local target, lost = AV.ResolveAnchorTarget(cfg)
        local tw, th = target:GetWidth(), target:GetHeight()
        local x, y = AV.ApplyFracOffset(cfg.xFrac, cfg.yFrac, tw, th, cfg)
        return point, target, relativePoint, x, y, lost
    end

    return point, UIParent, relativePoint, cfg.x or DEFAULT_X, cfg.y or DEFAULT_Y, false
end

-- Returns the width and height of one icon on a bar: iconSize wide and
-- iconHeight tall, or square when iconHeight is 0. Round icons are always
-- square.
function Tracker.IconDims(cfg)
    local w = (cfg and cfg.iconSize) or 64
    local h = cfg and tonumber(cfg.iconHeight) or 0
    if not h or h <= 0 or cfg.iconShape == "ROUND" then h = w end
    return w, h
end
local IconDims = Tracker.IconDims

-- Returns the width and height of a bar's frame so that it encloses its
-- icons. The Edit Mode outline covers this frame, so it has to line up
-- with the icons for the bar to be selected where it is drawn.
local function ComputeBarFrameSize(cfg, itemCount)
    local w, h = IconDims(cfg)
    local spacing = cfg.spacing or 4
    local n = math.max(itemCount or 0, 1) -- at least one icon, so the frame always has an area
    local gaps = math.max(n - 1, 0) * spacing
    local alongX, alongY = n * w + gaps, n * h + gaps
    if cfg.orientation == "VERTICAL" then
        return w, alongY
    end
    -- A diagonal bar steps one icon across and one icon up or down.
    if cfg.orientation == "DIAGONAL_UP" or cfg.orientation == "DIAGONAL_DOWN" then
        return alongX, alongY
    end
    return alongX, h
end

-- Returns the size of a bar's icon box from its settings alone.
function Tracker.FrameSizeFor(cfg)
    return ComputeBarFrameSize(cfg, type(cfg.items) == "table" and #cfg.items or 0)
end

-- Returns the name of the active Edit Mode layout, or nil.
function Tracker.GetActiveLayoutName()
    local ok, name = LEMCall("GetActiveLayoutName")
    if ok and type(name) == "string" and name ~= "" then return name end
    return nil
end

--------------------------------------------------------------------------
-- Game data reads
-- Every read runs inside pcall, is type-checked, and returns a safe
-- default when it fails, so one bad read cannot stop the poll loop.
--------------------------------------------------------------------------

-- Returns the spell's icon, or the question mark icon when it cannot be
-- read.
local function GetSpellIcon(spellID)
    if C_Spell and type(C_Spell.GetSpellTexture) == "function" then
        local ok, tex = pcall(C_Spell.GetSpellTexture, spellID)
        if ok and tex then return tex end
    end
    if type(GetSpellTexture) == "function" then
        local ok, tex = pcall(GetSpellTexture, spellID)
        if ok and tex then return tex end
    end
    return 134400 -- the question mark icon
end
Tracker.GetSpellIcon = GetSpellIcon

-- Returns the spell's name, or nil.
function Tracker.GetSpellName(spellID)
    if not spellID or spellID == 0 then return nil end
    if C_Spell and type(C_Spell.GetSpellName) == "function" then
        local ok, name = pcall(C_Spell.GetSpellName, spellID)
        if ok and type(name) == "string" and name ~= "" then return name end
    end
    if C_Spell and type(C_Spell.GetSpellInfo) == "function" then
        local ok, info = pcall(C_Spell.GetSpellInfo, spellID)
        if ok and type(info) == "table" and type(info.name) == "string" then return info.name end
    end
    return nil
end

-- The game's global cooldown spell. Its own cooldown runs exactly while
-- the global cooldown does.
local GCD_SPELL = 61304
Tracker.GCD_SPELL = GCD_SPELL

-- Returns C_Spell.GetSpellCooldown's isActive for a spell: a plain true
-- or false (the game never hides it), or nil when it cannot be read.
-- Returns t[k]; called through pcall, so reading a field never stops the
-- caller.
local function Field(t, k) return t[k] end

local function CooldownActive(spellID)
    if not (C_Spell and type(C_Spell.GetSpellCooldown) == "function") then return nil end
    local ok, res = pcall(C_Spell.GetSpellCooldown, spellID)
    if not ok or type(res) ~= "table" then return nil end
    local okA, active = pcall(Field, res, "isActive")
    if okA and type(active) == "boolean" and not IsSecret(active) then return active end
    return nil
end

-- Returns a spell cooldown table's start, duration, isActive and isOnGCD.
local function CooldownFields(info)
    return info.startTime, info.duration, info.isActive, info.isOnGCD
end

-- Reads a spell's cooldown. Returns a table:
--   ready        true or false when it is known, else nil
--   readyHidden  a secret true or false when only that is known
--   start, duration  plain numbers, or nil when they are restricted
--   durationObject   the game's duration object, when start and duration are hidden
--   remain       plain seconds left on a real cooldown, or nil
--   remainHidden secret seconds left, when only that is known
-- The global cooldown never counts as "on cooldown". isActive is never
-- hidden: a spell whose cooldown is not active is ready, and a spell whose
-- cooldown is active while the global cooldown is not is on a real
-- cooldown. While both run, a plain duration of 1.5 seconds or less is the
-- global cooldown; with hidden numbers, isOnGCD decides. isOnGCD is used
-- only then, because the game documents it as reliable only inside
-- SPELL_UPDATE_COOLDOWN and this is read on a timer. Without isActive,
-- ready comes from plain start and duration, and when those are hidden,
-- from the game's duration object (which leaves the global cooldown out).
-- out, when given, is emptied and filled instead of a new table.
local function ReadCooldown(spellID, out)
    local cd = out and Wipe(out) or {}
    local info
    if C_Spell and type(C_Spell.GetSpellCooldown) == "function" then
        local ok, res = pcall(C_Spell.GetSpellCooldown, spellID)
        if ok and type(res) == "table" and not IsSecret(res) then info = res end
    end
    local s, d, active, onGCD
    if info then
        local ok
        ok, s, d, active, onGCD = pcall(CooldownFields, info)
        if not ok then s, d, active, onGCD = nil, nil, nil, nil end
    elseif type(GetSpellCooldown) == "function" then
        local ok, s2, d2 = pcall(GetSpellCooldown, spellID)
        if ok then s, d = s2, d2 end
    end
    local plain = not IsSecret(s) and not IsSecret(d)
    if plain then
        s, d = s or 0, d or 0
        if type(s) ~= "number" or type(d) ~= "number" then plain = false end
    end
    if type(active) == "boolean" and not IsSecret(active) then
        if active == false then
            cd.ready = true
        elseif spellID ~= GCD_SPELL and CooldownActive(GCD_SPELL) == false then
            cd.ready = false
        elseif plain then
            cd.ready = d <= 1.5
        elseif type(onGCD) == "boolean" and not IsSecret(onGCD) then
            cd.ready = onGCD
        end
    end
    if plain then
        cd.start, cd.duration = s, d
        if cd.ready == nil then
            cd.ready = (s == 0) or (d <= 1.5) or ((s + d) - GetTime() <= 0)
        end
        if d > 1.5 and cd.ready == false then cd.remain = (s + d) - GetTime() end
        return cd
    end
    -- Restricted start and duration: the duration object can still say
    -- whether the cooldown is over (as a secret) and how long is left.
    if C_Spell and type(C_Spell.GetSpellCooldownDuration) == "function" then
        local ok, obj = pcall(C_Spell.GetSpellCooldownDuration, spellID, true)
        if ok and type(obj) ~= "nil" then
            cd.durationObject = obj
            if cd.ready == nil and type(obj.IsZero) == "function" then
                local ok2, zero = pcall(obj.IsZero, obj)
                if ok2 and type(zero) ~= "nil" then
                    if IsSecret(zero) then cd.readyHidden = zero else cd.ready = zero and true or false end
                end
            end
            if type(obj.GetRemainingDuration) == "function" then
                local ok3, left = pcall(obj.GetRemainingDuration, obj)
                if ok3 and type(left) ~= "nil" then
                    -- A ready spell has no time left to show (its duration
                    -- object still answers 0).
                    if IsSecret(left) then
                        if cd.ready ~= true then cd.remainHidden = left end
                    elseif type(left) == "number" and left > 0 and cd.ready == false then cd.remain = left end
                end
            end
        end
    end
    return cd
end
Tracker._ReadCooldown = ReadCooldown

-- Returns true when the spell is off cooldown, false when it is on
-- cooldown, or nil when that is hidden right now.
local function IsSpellReady(spellID)
    local ok, cd = pcall(ReadCooldown, spellID)
    if ok then return cd.ready end
    return nil
end

-- Returns a spell's count as the game's action buttons show it: its
-- charges, or how many times it can be cast. countText is
-- C_Spell.GetSpellDisplayCount (a string, which may be hidden; nil when it
-- is plain and empty), charges the plain current charge count from
-- C_Spell.GetSpellCharges for a spell with more than one charge (nil
-- otherwise; maxCharges is never hidden).
local function ReadSpellCount(spellID)
    if not (spellID and C_Spell) then return nil end
    local countText, charges
    if type(C_Spell.GetSpellDisplayCount) == "function" then
        local ok, text = pcall(C_Spell.GetSpellDisplayCount, spellID)
        if ok and (IsSecret(text) or (type(text) == "string" and text ~= "" and text ~= "0")) then countText = text end
    end
    if type(C_Spell.GetSpellCharges) == "function" then
        local ok, info = pcall(C_Spell.GetSpellCharges, spellID)
        if ok and type(info) == "table" then
            local okM, max = pcall(Field, info, "maxCharges")
            if okM and type(max) == "number" and not IsSecret(max) and max > 1 then
                local okC, cur = pcall(Field, info, "currentCharges")
                if okC and type(cur) == "number" and not IsSecret(cur) then charges = cur
                elseif okC and IsSecret(cur) and countText == nil then countText = cur end
            end
        end
    end
    if countText == nil and charges ~= nil then countText = charges end
    return countText, charges
end
Tracker._ReadSpellCount = ReadSpellCount

-- Returns whether the player knows the spell, or true when no API can
-- answer, so the icon is shown. Asks the strict checks (IsPlayerSpell,
-- C_SpellBook.IsSpellKnown, IsSpellKnownOrInSpellBook without overrides,
-- IsSpellKnown): any yes is known; a plain no from all is not known.
-- The override-counting checks are not used since December 22, 2026: an
-- untalented Slicing Winds (1217413) read known through them (seen in
-- game: IsPlayerSpell false, C_SpellBook.IsSpellKnown false,
-- IsSpellKnownOrInSpellBook with overrides true and without false,
-- IsSpellKnownOrOverridesKnown true). Only when none of the strict ones
-- exists are the override-counting ones asked.
local function IsSpellKnownSafe(spellID)
    local answered = false
    local function Ask(fn, ...)
        if type(fn) ~= "function" then return false end
        local ok, known = pcall(fn, ...)
        if ok and type(known) == "boolean" and not IsSecret(known) then
            answered = true
            return known
        end
        return false
    end
    local book = type(C_SpellBook) == "table" and C_SpellBook or nil
    local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
    if Ask(IsPlayerSpell, spellID) then return true end
    if book and Ask(book.IsSpellKnown, spellID, bank) then return true end
    if book and Ask(book.IsSpellKnownOrInSpellBook, spellID, bank, false) then return true end
    if Ask(IsSpellKnown, spellID) then return true end
    if answered then return false end
    -- None of the strict checks exists: the override-counting ones.
    if book and Ask(book.IsSpellKnownOrInSpellBook, spellID, bank, true) then return true end
    if Ask(IsSpellKnownOrOverridesKnown, spellID) then return true end
    if answered then return false end
    return true
end
Tracker._IsSpellKnownSafe = IsSpellKnownSafe

-- Returns the C_UnitAuras function with the given name, or nil.
local function AuraFn(name)
    if type(C_UnitAuras) ~= "table" then return nil end
    local fn = C_UnitAuras[name]
    return type(fn) == "function" and fn or nil
end

-- Looks an aura up. unit is "player" (any buff on the player) or
-- "target" (a debuff the player cast on the target). spellID is used when
-- given, otherwise name. Returns ok, aura: ok is false when the lookup
-- failed, and aura is nil when the aura is not there.
-- A buff on the player is looked for by its spell ID first and then by
-- that spell's name, because a talent and the buff it gives often share
-- a name but not an ID (the Lava Surge talent is 77756, its buff 77762).
local function LookUpAura(spellID, unit, name)
    unit = unit == "target" and "target" or "player"
    if unit == "player" and spellID then
        local fn = AuraFn("GetPlayerAuraBySpellID")
        if fn then
            local ok, aura = pcall(fn, spellID)
            if not ok or type(aura) ~= "nil" then return ok, aura end
        end
        local byName = AuraFn("GetAuraDataBySpellName")
        local spellName = Tracker.GetSpellName(spellID)
        if byName and spellName then return pcall(byName, "player", spellName, "HELPFUL") end
        return true, nil
    end
    -- A debuff on the target is looked up by name with the PLAYER filter,
    -- so only the player's own debuff counts. The name comes from the
    -- spell ID when one is set.
    local lookupName = name
    if spellID then lookupName = Tracker.GetSpellName(spellID) or lookupName end
    local filter = unit == "target" and "HARMFUL|PLAYER" or "HELPFUL"
    local byName = AuraFn("GetAuraDataBySpellName")
    if lookupName and byName then
        return pcall(byName, unit, lookupName, filter)
    end
    local byID = AuraFn("GetUnitAuraBySpellID")
    if spellID and byID then
        return pcall(byID, unit, spellID)
    end
    return true, nil
end

-- Returns an aura table's applications, expirationTime, auraInstanceID
-- and icon.
local function AuraFields(aura)
    return aura.applications, aura.expirationTime, aura.auraInstanceID, aura.icon
end

-- Fills a.durationObject (the game's duration object for an aura
-- instance) and the time left from it: a.remain when plain, a.remainHidden
-- when hidden. instance must be a plain number, since the game refuses
-- hidden arguments from addons.
local function ReadAuraDuration(a, unit, instance)
    if type(instance) ~= "number" or IsSecret(instance) then return end
    a.unit, a.instance = unit, instance
    if not (C_UnitAuras and type(C_UnitAuras.GetAuraDuration) == "function") then return end
    local ok, obj = pcall(C_UnitAuras.GetAuraDuration, unit, instance)
    if not ok or type(obj) == "nil" then return end
    a.durationObject = obj
    if a.remain == nil and type(obj.GetRemainingDuration) == "function" then
        local ok2, left = pcall(obj.GetRemainingDuration, obj)
        if ok2 and type(left) ~= "nil" then
            if IsSecret(left) then a.remainHidden = left elseif type(left) == "number" and left > 0 then a.remain = left end
        end
    end
end

-- Reads an aura (see LookUpAura for the arguments; with only a spell ID
-- it reads the player's own aura). Returns a table:
--   present      true or false when known, else nil (the lookup failed)
--   stacks, remain   plain stack count and seconds left, or nil
--   stacksHidden, remainHidden   the same as secret values, when hidden
--   durationObject   the aura's duration object, when the game gives one
--   unit, instance   where the aura is, when its instance ID is plain
--   icon         the aura's icon when it is a plain value
-- A restricted aura still counts as present: the game returned something,
-- so the buff is up even though its numbers are hidden. out, when given,
-- is emptied and filled instead of a new table.
local function ReadAura(spellID, unit, name, out)
    local a = out and Wipe(out) or {}
    unit = unit == "target" and "target" or "player"
    if not (spellID or name) then
        a.present = false
        return a
    end
    local ok, aura = LookUpAura(spellID, unit, name)
    if not ok then return a end
    if type(aura) == "nil" then
        a.present = false
        return a
    end
    a.present = true
    if IsSecret(aura) or type(aura) ~= "table" then return a end
    local okF, apps, exp, instance, icon = pcall(AuraFields, aura)
    if not okF then return a end
    if not IsSecret(icon) and (type(icon) == "number" or type(icon) == "string") then a.icon = icon end
    if IsSecret(apps) then a.stacksHidden = apps elseif type(apps) == "number" then a.stacks = apps end
    if IsSecret(exp) or IsSecret(apps) then
        -- Hidden numbers: the time left comes from the aura's duration
        -- object, and the stack text from the aura's place.
        ReadAuraDuration(a, unit, instance)
    elseif type(exp) == "number" and exp > 0 then
        a.remain = exp - GetTime()
    end
    return a
end
Tracker._ReadAura = ReadAura

--------------------------------------------------------------------------
-- The game's Cooldown Manager buffs
-- In combat, Mythic+, raids and PvP the game hides most auras from
-- addons. The buffs the game's Cooldown Manager tracks for a spec (its
-- "Tracked buffs" and "Tracked bars") are the ones that keep working: a
-- buff entry with a cdmID follows the Cooldown Manager's own icon for that
-- buff, whose state the game keeps up to date. Out of combat (and for any
-- aura the game says is not hidden) the aura is read directly, by every
-- spell ID the Cooldown Manager links to the buff.
-- C_CooldownViewer.GetCooldownViewerCategorySet lists a category's
-- cooldown IDs and GetCooldownViewerCooldownInfo describes one (spellID,
-- overrideSpellID, overrideTooltipSpellID, linkedSpellIDs). The icons are
-- the item frames of BuffIconCooldownViewer and BuffBarCooldownViewer:
-- GetItemFrames (one list of frames), and on each GetCooldownID, IsActive (or isActive),
-- GetApplicationsFontString, GetAuraSpellInstanceID and GetAuraDataUnit.
-- C_Secrets.GetSpellAuraSecrecy says whether an aura is ever hidden, and
-- C_Secrets.ShouldSpellAuraBeSecret whether it is hidden right now.
--------------------------------------------------------------------------

local CDM_CATEGORIES = { { "TrackedBuff", 2 }, { "TrackedBar", 3 } }
local CDM_VIEWERS = { "BuffIconCooldownViewer", "BuffBarCooldownViewer" }
local CDM_CACHE_SECONDS = 2
local NEVER_SECRET = 0

-- Returns the C_CooldownViewer function with the given name, or nil.
local function ViewerFn(name)
    if type(C_CooldownViewer) ~= "table" then return nil end
    local fn = C_CooldownViewer[name]
    return type(fn) == "function" and fn or nil
end

-- Returns a plain number, or nil for anything else (a hidden value too).
local function PlainNumber(v)
    if type(v) == "number" and not IsSecret(v) then return v end
    return nil
end

local cdmInfoCache = {}   -- [cooldownID] = { info = table or false, at = time }
local cdmFrames, cdmFrameViewers, cdmFramesAt = {}, {}, nil -- see Tracker.FindCDMFrame
local cdmListCache        -- { ids = {...}, at = time }

-- Forgets the cached Cooldown Manager data, so it is read again.
function Tracker.ResetCDMCache()
    cdmInfoCache, cdmListCache, cdmFramesAt = {}, nil, nil
    Tracker.adoptPending = true
end

-- Returns a plain copy of the Cooldown Manager's description of one
-- cooldown ID: { cooldownID, spellID, overrideSpellID,
-- overrideTooltipSpellID, linkedSpellIDs, isKnown }, or nil.
function Tracker.GetCDMInfo(cooldownID)
    if type(cooldownID) ~= "number" then return nil end
    local now = GetTime()
    local hit = cdmInfoCache[cooldownID]
    if hit and now - hit.at < CDM_CACHE_SECONDS then return hit.info or nil end
    local fn = ViewerFn("GetCooldownViewerCooldownInfo")
    local info
    if fn then
        local ok, raw = pcall(fn, cooldownID)
        if ok and type(raw) == "table" and not IsSecret(raw) then
            pcall(function()
                local linked = {}
                for _, id in ipairs(type(raw.linkedSpellIDs) == "table" and raw.linkedSpellIDs or {}) do
                    if PlainNumber(id) then table.insert(linked, id) end
                end
                info = {
                    cooldownID = cooldownID,
                    spellID = PlainNumber(raw.spellID),
                    overrideSpellID = PlainNumber(raw.overrideSpellID),
                    overrideTooltipSpellID = PlainNumber(raw.overrideTooltipSpellID),
                    linkedSpellIDs = linked,
                    isKnown = raw.isKnown ~= false,
                }
            end)
        end
    end
    cdmInfoCache[cooldownID] = { info = info or false, at = now }
    return info
end

-- Returns the cooldown IDs of the current spec's tracked buffs and
-- tracked bars, each once, in the Cooldown Manager's order.
function Tracker.GetCDMBuffIDs(all)
    all = all and true or false
    local now = GetTime()
    if cdmListCache and cdmListCache.all == all and now - cdmListCache.at < CDM_CACHE_SECONDS then return cdmListCache.ids end
    local ids, seen = {}, {}
    local fn = ViewerFn("GetCooldownViewerCategorySet")
    local enum = Enum and Enum.CooldownViewerCategory
    for _, cat in ipairs(CDM_CATEGORIES) do
        local category = (type(enum) == "table" and enum[cat[1]]) or cat[2]
        local ok, list = false, nil
        if fn then ok, list = pcall(fn, category, all) end
        if ok and type(list) == "table" then
            for _, id in ipairs(list) do
                if PlainNumber(id) and not seen[id] then
                    seen[id] = true
                    table.insert(ids, id)
                end
            end
        end
    end
    cdmListCache = { ids = ids, at = now, all = all }
    return ids
end

-- Returns the spell IDs an aura of a Cooldown Manager entry can have, in
-- the order the game's own Cooldown Manager prefers them: the linked
-- spells, then the tooltip, override and base spell. The list is kept on
-- the description, so asking again makes no new table.
local NO_IDS = {}
function Tracker.CDMAuraSpellIDs(info)
    if not info then return NO_IDS end
    if info.auraIDs then return info.auraIDs end
    local out, seen = {}, {}
    local function add(id)
        if id and not seen[id] then
            seen[id] = true
            table.insert(out, id)
        end
    end
    for _, id in ipairs(info.linkedSpellIDs or {}) do add(id) end
    add(info.overrideTooltipSpellID)
    add(info.overrideSpellID)
    add(info.spellID)
    info.auraIDs = out
    return out
end

-- Returns the spell that names a Cooldown Manager entry and gives its
-- icon.
function Tracker.CDMDisplaySpell(info)
    if not info then return nil end
    return info.overrideTooltipSpellID or info.overrideSpellID or info.spellID or (info.linkedSpellIDs or {})[1]
end

-- The Cooldown Manager's icon frames by cooldown ID: { [id] = frame },
-- with the viewer each sits in. Built at most once a second (and again
-- when the Cooldown Manager's data or the spec changes), so the poll loop
-- does not walk every viewer for every icon.
local CDM_FRAME_SECONDS = 1

-- Returns frame:GetCooldownID() as a plain number, or nil.
local function FrameCooldownID(frame)
    if type(frame) ~= "table" or type(frame.GetCooldownID) ~= "function" then return nil end
    local ok, v = pcall(frame.GetCooldownID, frame)
    if ok then return PlainNumber(v) end
    return nil
end

-- Adds the frames a viewer returned (varargs) to the map.
local function AddCDMFrames(viewer, ...)
    for i = 1, select("#", ...) do
        local frame = select(i, ...)
        local id = FrameCooldownID(frame)
        if id and not cdmFrames[id] then
            cdmFrames[id], cdmFrameViewers[id] = frame, viewer
        end
    end
end

-- Builds the cooldown ID to frame map again.
local function RebuildCDMFrames()
    Wipe(cdmFrames)
    Wipe(cdmFrameViewers)
    for _, name in ipairs(CDM_VIEWERS) do
        local viewer = _G[name]
        if type(viewer) == "table" and type(viewer.GetItemFrames) == "function" then
            pcall(function()
                -- The viewer's frame pool holds every icon, shown or not.
                -- GetItemFrames lists only the shown ones, so a buff that
                -- is down (hidden while inactive) would be missed.
                local pool = viewer.itemFramePool
                if type(pool) == "table" and type(pool.EnumerateActive) == "function" then
                    for frame in pool:EnumerateActive() do AddCDMFrames(viewer, frame) end
                end
                -- The game returns the frames as one list (a table); a
                -- list of frames given one by one is read too.
                local got = { viewer:GetItemFrames() }
                local first = got[1]
                if #got == 1 and type(first) == "table" and not first.GetObjectType then got = first end
                AddCDMFrames(viewer, unpack(got))
            end)
        end
    end
    cdmFramesAt = GetTime()
end
Tracker._RebuildCDMFrames = RebuildCDMFrames

-- Returns the Cooldown Manager's own icon frame for a cooldown ID and its
-- viewer, or nil when the player's Cooldown Manager layout does not show
-- that buff.
function Tracker.FindCDMFrame(cooldownID)
    if type(cooldownID) ~= "number" then return nil end
    if not cdmFramesAt or GetTime() - cdmFramesAt >= CDM_FRAME_SECONDS then RebuildCDMFrames() end
    local frame = cdmFrames[cooldownID]
    -- A pooled frame may have been given another buff since the map was
    -- built.
    if frame and FrameCooldownID(frame) ~= cooldownID then
        RebuildCDMFrames()
        frame = cdmFrames[cooldownID]
    end
    if frame then return frame, cdmFrameViewers[cooldownID] end
    return nil
end

-- Returns true when the Cooldown Manager's own list has the cooldown ID,
-- learned, as a tracked buff or bar. The list is only read. The viewers'
-- GetCooldownIDs is never called: when the list is out of date it builds
-- it again, and a list built by an addon makes the game's own buff code
-- fail in combat, where it may only use what the game itself made.
function Tracker.ListedInCDM(cooldownID)
    local found = false
    pcall(function()
        local s = _G.CooldownViewerSettings
        local data = s and s.dataProvider and s.dataProvider.displayData
        local info = data and data.cooldownInfoByID and data.cooldownInfoByID[cooldownID]
        if not info then return end
        for _, c in ipairs(CDM_CATEGORIES) do
            local cat = Enum and Enum.CooldownViewerCategory and Enum.CooldownViewerCategory[c[1]] or c[2]
            if info.category == cat and info.isKnown then found = true end
        end
    end)
    return found
end

-- Returns true when the player's Cooldown Manager layout shows the
-- cooldown ID as a buff icon or bar: its list has it
-- (Tracker.ListedInCDM), one of its icon frames holds it, or the saved
-- layout places it (CD.BuffBars.LayoutPlaceOf). The
-- viewers make icon frames only for buffs that are up, so a buff that is
-- down has no frame but is still in the list.
function Tracker.InCDMLayout(cooldownID)
    if type(cooldownID) ~= "number" then return false end
    -- Moved there by Nyx, waiting for a reload.
    if Tracker.PendingCDM(cooldownID) then return true end
    if Tracker.ListedInCDM(cooldownID) then return true end
    if Tracker.FindCDMFrame(cooldownID) ~= nil then return true end
    -- The saved layout (the viewers do not list every buff they show).
    local BB = CD.BuffBars
    local place = BB and BB.LayoutPlaceOf and BB.LayoutPlaceOf(cooldownID)
    return place == "ICON" or place == "BAR"
end

-- The game's own buff icons for buffs shown in a tracker (Show in): kept
-- invisible, so a buff does not show twice. Only their opacity changes;
-- they stay shown, so the game keeps updating them and the tracker can
-- still read them in combat (ReadCDMAura). An invisible icon still keeps
-- its place in the game's row. Icon frames are pooled and handed to other
-- buffs, so each pass gives back any frame no longer holding such a buff.
-- Tracker.hiddenGameIcons holds the frames made invisible.
Tracker.hiddenGameIcons = setmetatable({}, { __mode = "k" })
Tracker.GAME_ICON_SECONDS = 0.1

function Tracker.HideTrackedGameIcons()
    local hidden = Tracker.hiddenGameIcons
    local want = {}
    for _, bar in pairs(Tracker.bars) do
        if bar.config and bar.config.enabled ~= false then
            for _, item in ipairs(bar.config.items or {}) do
                if type(item) == "table" and item.kind == "BUFF" and type(item.cdmID) == "number" then
                    want[item.cdmID] = true
                end
            end
        end
    end
    for frame in pairs(hidden) do
        local id = FrameCooldownID(frame)
        if not (id and want[id]) then
            pcall(frame.SetAlpha, frame, 1)
            hidden[frame] = nil
        end
    end
    -- The icon viewer's own frames, read fresh each pass: a buff's icon
    -- frame is handed out only when the buff comes up, so a cached map
    -- (Tracker.FindCDMFrame) showed it for up to 1.5 seconds (seen in
    -- game, December 16).
    local icons = _G.BuffIconCooldownViewer
    local pool = type(icons) == "table" and icons.itemFramePool
    if not next(want) or type(pool) ~= "table" or type(pool.EnumerateActive) ~= "function" then return end
    pcall(function()
        for frame in pool:EnumerateActive() do
            local id = FrameCooldownID(frame)
            if id and want[id] and type(frame.SetAlpha) == "function" then
                local ok, a = pcall(frame.GetAlpha, frame)
                if not ok or IsSecret(a) or a ~= 0 then pcall(frame.SetAlpha, frame, 0) end
                hidden[frame] = true
            end
        end
    end)
end

-- The game's Cooldown Settings categories (Enum.CooldownViewerCategory).
Tracker.CDM_TRACKED_BUFF, Tracker.CDM_TRACKED_BAR = 2, 3

-- Puts cooldown IDs into a category of the game's Cooldown Settings
-- (Tracked Buffs or Tracked Bars) by editing the player's saved layout
-- (C_CooldownViewer.GetLayoutData / SetLayoutData), applied at the next
-- /reload; a pop-up offers the reload. The Cooldown Settings data
-- provider's SetCooldownToCategory, used until December 16, 2026, errors
-- on the 12.2 PTR (CooldownViewer.lua:1753 and 1762, "cannot be accessed
-- while tainted", tainted by NyxStudio) when it makes a layout for a spec
-- that has none; writing the string was tested on the PTR the same day:
-- accepted, no error, and the buff was on Tracked Bars after /reload.
-- The string holds no record of which layout a spec uses, so a spec with
-- no saved layout yet gets none from here: the player makes one change in
-- the game's Cooldown Settings first. Not in combat. Returns how many
-- were moved, or nil and "COMBAT", "UNAVAILABLE" or "NO_LAYOUT".
function Tracker.AddToCDM(ids, category)
    if InCombatLockdown and InCombatLockdown() then return nil, "COMBAT" end
    local cat = (category == Tracker.CDM_TRACKED_BUFF) and Tracker.CDM_TRACKED_BUFF or Tracker.CDM_TRACKED_BAR
    local L = Tracker.pendingLayout
    if not L then
        local t, prefix, data = Tracker.ReadCDMLayout()
        if not t then return nil, data end
        L = { t = t, prefix = prefix, original = data }
    end
    local entry = Tracker.CDMSpecEntry(L.t)
    if not entry then return nil, "NO_LAYOUT" end
    entry[2] = entry[2] or {}
    local n = 0
    for _, id in ipairs(type(ids) == "table" and ids or { ids }) do
        if type(id) == "number" then
            local already = false
            for key, list in pairs(entry[2]) do
                if type(list) == "table" then
                    for i = #list, 1, -1 do
                        if list[i] == id then
                            if key == cat then already = true else table.remove(list, i) end
                        end
                    end
                end
            end
            if not already then
                entry[2][cat] = entry[2][cat] or {}
                table.insert(entry[2][cat], id)
            end
            Tracker.pendingCDM = Tracker.pendingCDM or {}
            Tracker.pendingCDM[id] = cat
            n = n + 1
        end
    end
    if n == 0 then return 0 end
    local text = Tracker.EncodeCDMLayout(L.t, L.prefix)
    if not text then return nil, "UNAVAILABLE" end
    local ok = pcall(C_CooldownViewer.SetLayoutData, text)
    if not ok then return nil, "UNAVAILABLE" end
    -- The string as it was before the first change, kept until the reload.
    if not Tracker.pendingLayout and NyxStudioDB then NyxStudioDB.cdmLayoutBackup = L.original end
    Tracker.pendingLayout = L
    Tracker.ResetCDMCache()
    Tracker.AskReload()
    return n
end

-- Reads the player's saved Cooldown Manager layout string: the decoded
-- table, its 2-character prefix and the string. Or nil, nil and
-- "UNAVAILABLE" or "NO_LAYOUT".
function Tracker.ReadCDMLayout()
    local cv, eu = C_CooldownViewer, C_EncodingUtil
    if type(cv) ~= "table" or type(eu) ~= "table" or type(cv.GetLayoutData) ~= "function" or type(cv.SetLayoutData) ~= "function" then return nil, nil, "UNAVAILABLE" end
    for _, n in ipairs({ "DecodeBase64", "DecompressString", "DeserializeCBOR", "SerializeCBOR", "CompressString", "EncodeBase64" }) do
        if type(eu[n]) ~= "function" then return nil, nil, "UNAVAILABLE" end
    end
    local ok, data = pcall(cv.GetLayoutData)
    if not ok or type(data) ~= "string" or (issecretvalue and issecretvalue(data)) then return nil, nil, "UNAVAILABLE" end
    -- No string at all: no layout saved for any spec.
    if #data < 3 then return nil, nil, "NO_LAYOUT" end
    local method = Enum and Enum.CompressionMethod and Enum.CompressionMethod.Deflate
    local ok2, raw = pcall(eu.DecodeBase64, data:sub(3))
    if not ok2 or type(raw) ~= "string" then return nil, nil, "UNAVAILABLE" end
    local ok3, plain = pcall(eu.DecompressString, raw, method)
    if not ok3 or type(plain) ~= "string" then return nil, nil, "UNAVAILABLE" end
    local ok4, t = pcall(eu.DeserializeCBOR, plain)
    if not ok4 or type(t) ~= "table" or type(t[3]) ~= "table" then return nil, nil, "UNAVAILABLE" end
    return t, data:sub(1, 2), data
end

-- Turns a layout table back into the saved string, or nil.
function Tracker.EncodeCDMLayout(t, prefix)
    local eu = C_EncodingUtil
    local method = Enum and Enum.CompressionMethod and Enum.CompressionMethod.Deflate
    local ok, cbor = pcall(eu.SerializeCBOR, t)
    if not ok or type(cbor) ~= "string" then return nil end
    local ok2, z = pcall(eu.CompressString, cbor, method)
    if not ok2 or type(z) ~= "string" then return nil end
    local ok3, b = pcall(eu.EncodeBase64, z)
    if not ok3 or type(b) ~= "string" then return nil end
    return (prefix or "") .. b
end

-- Returns this spec's entry in a layout table: { [1] = its cooldown IDs
-- in order, [2] = the category lists }, or nil. Part 3 holds each layout
-- by layout ID; the entry for this spec is the one with the most of this
-- spec's cooldown IDs (as BB.LayoutLists picks it). Seen on the PTR
-- December 16, 2026: a layout made for Havoc in the game's Cooldown
-- Settings added layout 121, a name "Demon Hunter - Havoc" in part 4 and
-- 121 in part 2; which layout a spec uses is not in the string.
function Tracker.CDMSpecEntry(t)
    local BB = CD.BuffBars
    local mine = BB and BB.SpecCooldownIDs and BB.SpecCooldownIDs() or {}
    local best, bestScore = nil, 0
    for _, layout in pairs(type(t) == "table" and type(t[3]) == "table" and t[3] or {}) do
        if type(layout) == "table" then
            for _, entry in pairs(layout) do
                if type(entry) == "table" and (type(entry[1]) == "table" or type(entry[2]) == "table") then
                    local score = 0
                    for _, id in pairs(type(entry[1]) == "table" and entry[1] or {}) do if mine[id] then score = score + 1 end end
                    for _, list in pairs(type(entry[2]) == "table" and entry[2] or {}) do
                        if type(list) == "table" then
                            for _, id in ipairs(list) do if mine[id] then score = score + 1 end end
                        end
                    end
                    if score > bestScore then best, bestScore = entry, score end
                end
            end
        end
    end
    return best
end

-- What to tell the player when AddToCDM can't move a buff.
function Tracker.CDMWhyText(why)
    if why == "COMBAT" then return "Buffs can't be added to the Cooldown Manager in combat." end
    if why == "NO_LAYOUT" then
        return "This spec has no saved Cooldown Manager layout yet. Open the game's Cooldown Settings and make any one change (the game asks you to name a layout), then try again."
    end
    return "The game's Cooldown Settings aren't available right now."
end

-- The category a cooldown ID was moved to since the last reload, or nil.
function Tracker.PendingCDM(id)
    return Tracker.pendingCDM and Tracker.pendingCDM[id] or nil
end

-- Offers a reload after Cooldown Manager changes ("One or more changes
-- requires a reload", as ElvUI asks).
Tracker.RELOAD_DIALOG = "NYXSTUDIO_CDM_RELOAD"
function Tracker.AskReload()
    if type(StaticPopupDialogs) ~= "table" or type(StaticPopup_Show) ~= "function" then return end
    StaticPopupDialogs[Tracker.RELOAD_DIALOG] = StaticPopupDialogs[Tracker.RELOAD_DIALOG] or {
        text = "NyxStudio: One or more changes requires a reload. Reload now?",
        button1 = "Reload now",
        button2 = "Not now",
        OnAccept = function() ReloadUI() end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
    }
    StaticPopup_Show(Tracker.RELOAD_DIALOG)
end

-- Returns the set of cooldown IDs the player's Cooldown Manager layout
-- shows as buff icons or bars: { [cooldownID] = true }.
function Tracker.GetCDMLayoutIDs()
    local out = {}
    for _, id in ipairs(Tracker.GetCDMBuffIDs()) do
        if Tracker.InCDMLayout(id) then out[id] = true end
    end
    return out
end

-- Returns the game's secrecy level for an aura (a spell ID or name):
-- 0 never hidden, 1 always hidden, 2 hidden in some situations. Returns
-- nil when the game cannot say.
function Tracker.AuraSecrecy(spell)
    if spell == nil or type(C_Secrets) ~= "table" or type(C_Secrets.GetSpellAuraSecrecy) ~= "function" then return nil end
    local ok, level = pcall(C_Secrets.GetSpellAuraSecrecy, spell)
    if ok then return PlainNumber(level) end
    return nil
end

-- Returns true when the game says an aura is never hidden from addons.
function Tracker.IsAlwaysReadable(spell)
    local never = (Enum and Enum.SecrecyLevel and PlainNumber(Enum.SecrecyLevel.NeverSecret)) or NEVER_SECRET
    return Tracker.AuraSecrecy(spell) == never
end

-- Returns true when the game says an aura is hidden from addons right
-- now (C_Secrets.ShouldSpellAuraBeSecret), false when it is not or the
-- game cannot say.
local function AuraHiddenNow(spellID)
    if type(C_Secrets) ~= "table" or type(C_Secrets.ShouldSpellAuraBeSecret) ~= "function" then return false end
    local ok, hidden = pcall(C_Secrets.ShouldSpellAuraBeSecret, spellID)
    return ok and hidden == true
end

-- Returns the cooldown ID of the current spec's Cooldown Manager buff
-- that spellID (or, without one, the aura name) belongs to, or nil.
function Tracker.MatchCDMBuff(spellID, name)
    local wanted = name
    if spellID then wanted = Tracker.GetSpellName(spellID) or name end
    for _, id in ipairs(Tracker.GetCDMBuffIDs()) do
        local info = Tracker.GetCDMInfo(id)
        for _, auraID in ipairs(Tracker.CDMAuraSpellIDs(info)) do
            if spellID and auraID == spellID then return id end
            if wanted and Tracker.GetSpellName(auraID) == wanted then return id end
        end
    end
    return nil
end

local buffStatus = setmetatable({}, { __mode = "k" }) -- [entry] = { status, at, cdm, spell, name }

-- Returns how a buff entry is read, and turns an entry that belongs to the
-- spec's Cooldown Manager buffs into one that follows it:
--   "CDM"       it follows the game's Cooldown Manager (works in combat)
--   "READABLE"  the game never hides this aura (works in combat)
--   "HIDDEN"    the game hides it in combat; it works out of combat only
--   nil         not known yet (the Cooldown Manager has not loaded)
-- The answer is kept for a moment (until the entry's buff changes), so
-- the poll loop can ask every tick.
function Tracker.BuffStatus(item)
    if not item or item.kind ~= "BUFF" then return nil end
    local now = GetTime()
    local hit = buffStatus[item]
    if hit and hit.cdm == item.cdmID and hit.spell == item.spellID and hit.name == item.auraName
        and now - hit.at < CDM_CACHE_SECONDS then return hit.status end
    local status
    local id = (item.spellID and item.spellID ~= 0) and item.spellID or nil
    if item.cdmID then
        status = "CDM"
    elseif not (id or item.auraName) then
        status = nil
    else
        local match = Tracker.MatchCDMBuff(id, item.auraName)
        if match then
            item.cdmID = match
            local display = Tracker.CDMDisplaySpell(Tracker.GetCDMInfo(match))
            if display then item.spellID, item.auraName = display, nil end
            status = "CDM"
        elseif Tracker.IsAlwaysReadable(id or item.auraName) then
            status = "READABLE"
        elseif #Tracker.GetCDMBuffIDs() > 0 or Tracker.AuraSecrecy(id or item.auraName) then
            status = "HIDDEN"
        end
    end
    hit = hit or {}
    hit.status, hit.at, hit.cdm, hit.spell, hit.name = status, now, item.cdmID, item.spellID, item.auraName
    buffStatus[item] = hit
    return status
end

-- Reads a Cooldown Manager buff entry. Returns a table like ReadAura's,
-- plus stacksText (the Cooldown Manager's own stack text, which may be
-- hidden) when the buff is read from its icon. The aura is read directly
-- by its linked spell IDs while none of them is hidden right now, on the
-- player and then (the player's own) on the target; otherwise from the
-- Cooldown Manager's icon, whose active state may be a hidden true or
-- false. Without that icon (the buff is not in the player's layout, or the
-- Cooldown Manager is hidden) the state is unknown and present is nil.
local function ReadCDMAura(item, out)
    local a = out and Wipe(out) or {}
    local ids = Tracker.CDMAuraSpellIDs(Tracker.GetCDMInfo(item.cdmID))
    local single = (#ids == 0 and item.spellID) or nil
    local hiddenNow = single and AuraHiddenNow(single) or false
    for _, id in ipairs(ids) do
        if AuraHiddenNow(id) then hiddenNow = true break end
    end
    if not hiddenNow and (#ids > 0 or single) then
        local allOk = true
        local n = single and 1 or #ids
        for i = 1, n do
            local id = single or ids[i]
            ReadAura(id, "player", nil, a)
            if a.present then return a end
            if a.present == nil then allOk = false end
        end
        local byID = AuraFn("GetUnitAuraBySpellID")
        if byID then
            for i = 1, n do
                local id = single or ids[i]
                local ok, aura = pcall(byID, "target", id)
                if not ok then
                    allOk = false
                elseif type(aura) == "table" and not IsSecret(aura) then
                    local okS, source = pcall(Field, aura, "sourceUnit")
                    if okS and source == "player" then return ReadAura(id, "target", Tracker.GetSpellName(id), a) end
                end
            end
        end
        Wipe(a)
        if allOk then a.present = false end
        return a
    end

    Wipe(a)
    local frame, viewer = Tracker.FindCDMFrame(item.cdmID)
    if not frame then return a end
    if viewer and type(viewer.IsVisible) == "function" then
        local ok, visible = pcall(viewer.IsVisible, viewer)
        if ok and visible == false then return a end
    end
    local active
    if type(frame.IsActive) == "function" then
        local ok, v = pcall(frame.IsActive, frame)
        if ok then active = v end
    end
    if type(active) == "nil" then
        local ok, v = pcall(Field, frame, "isActive")
        if ok then active = v end
    end
    if IsSecret(active) or type(active) == "boolean" then
        a.present = active
    else
        return a
    end
    if type(frame.GetApplicationsFontString) == "function" then
        local ok, fs = pcall(frame.GetApplicationsFontString, frame)
        if ok and type(fs) == "table" and type(fs.GetText) == "function" then
            local okT, text = pcall(fs.GetText, fs)
            if okT and (IsSecret(text) or (type(text) == "string" and text ~= "")) then a.stacksText = text end
        end
    end
    local okI, instance = false, nil
    if type(frame.GetAuraSpellInstanceID) == "function" then okI, instance = pcall(frame.GetAuraSpellInstanceID, frame) end
    local okU, unit = false, nil
    if type(frame.GetAuraDataUnit) == "function" then okU, unit = pcall(frame.GetAuraDataUnit, frame) end
    if okI and okU and (unit == "player" or unit == "target") then ReadAuraDuration(a, unit, instance) end
    return a
end
Tracker._ReadCDMAura = ReadCDMAura

-- Returns the C_Item function with the given name, or nil.
local function ItemFn(name)
    if type(C_Item) ~= "table" then return nil end
    local fn = C_Item[name]
    return type(fn) == "function" and fn or nil
end

-- Builds a cooldown table (the shape ReadCooldown returns) from an item
-- or slot cooldown's start, duration and enable values, into out when
-- given. enable is 0 or false while the cooldown is on hold (a potion used
-- in combat starts its cooldown when combat ends), which counts as not
-- ready. Hidden values cannot be compared and the game has no evaluator
-- for item cooldowns, so then ready is unknown (the icon keeps its last
-- state) and the swipe is left empty.
local function CooldownFromValues(s, d, enable, out)
    local cd = out and Wipe(out) or {}
    if not IsSecret(enable) and (enable == 0 or enable == false) and not IsSecret(d) and type(d) == "number" and d > 0 then
        cd.ready, cd.onHold, cd.start, cd.duration = false, true, 0, 0
        return cd
    end
    if IsSecret(s) or IsSecret(d) then return cd end
    s, d = tonumber(s) or 0, tonumber(d) or 0
    cd.start, cd.duration = s, d
    cd.ready = (s == 0) or (d <= 1.5) or ((s + d) - GetTime() <= 0)
    if d > 1.5 and not cd.ready then cd.remain = (s + d) - GetTime() end
    return cd
end
Tracker._CooldownFromValues = CooldownFromValues

-- Reads an item's cooldown by item ID: C_Item.GetItemCooldown, else
-- C_Container.GetItemCooldown, else the older GetItemCooldown. Returns a
-- cooldown table (out when given); ready is nil when no API answers.
local function ReadItemCooldown(itemID, out)
    if out then Wipe(out) end
    if not itemID then return out or {} end
    local fn = ItemFn("GetItemCooldown")
    if not fn and type(C_Container) == "table" and type(C_Container.GetItemCooldown) == "function" then
        fn = C_Container.GetItemCooldown
    end
    if not fn and type(GetItemCooldown) == "function" then fn = GetItemCooldown end
    if not fn then return out or {} end
    local ok, s, d, enable = pcall(fn, itemID)
    if not ok or type(s) == "nil" then return out or {} end
    return CooldownFromValues(s, d, enable, out)
end
Tracker._ReadItemCooldown = ReadItemCooldown

-- Returns the item ID equipped in an inventory slot, or nil.
local function SlotItemID(slot)
    if type(GetInventoryItemID) ~= "function" then return nil end
    local ok, id = pcall(GetInventoryItemID, "player", slot)
    if ok and type(id) == "number" and not IsSecret(id) then return id end
    return nil
end
Tracker.SlotItemID = SlotItemID

-- Reads the cooldown of the item in an inventory slot (13 and 14 are the
-- trinkets) with GetInventoryItemCooldown. A trinket with no use effect
-- has no cooldown and counts as ready.
local function ReadSlotCooldown(slot, out)
    if out then Wipe(out) end
    if type(GetInventoryItemCooldown) ~= "function" then return out or {} end
    local ok, s, d, enable = pcall(GetInventoryItemCooldown, "player", slot)
    if not ok or type(s) == "nil" then return out or {} end
    return CooldownFromValues(s, d, enable, out)
end
Tracker._ReadSlotCooldown = ReadSlotCooldown

-- Returns how many of an item the player carries (charges for items that
-- have them), or nil when it cannot be read or is hidden.
local function ItemCount(itemID)
    local fn = ItemFn("GetItemCount") or (type(GetItemCount) == "function" and GetItemCount) or nil
    if not (fn and itemID) then return nil end
    local ok, n = pcall(fn, itemID, false, true)
    if ok and type(n) == "number" and not IsSecret(n) then return n end
    return nil
end
Tracker.ItemCount = ItemCount

-- Returns whether a spell can be cast now (off cooldown or not, with
-- enough of its resource): true or false, a hidden true or false (in
-- combat the game may hide it), or nil when the game cannot tell.
local function SpellUsable(spellID)
    if not spellID or spellID == 0 then return nil end
    local fn = (C_Spell and type(C_Spell.IsSpellUsable) == "function" and C_Spell.IsSpellUsable)
        or (type(IsUsableSpell) == "function" and IsUsableSpell) or nil
    if not fn then return nil end
    local ok, usable = pcall(fn, spellID)
    if not ok then return nil end
    if IsSecret(usable) then return usable end
    if type(usable) == "boolean" then return usable end
    return nil
end
Tracker.SpellUsable = SpellUsable

-- Returns true or false when the game says whether an item can be used
-- now, or nil when it cannot tell.
local function ItemUsable(itemID)
    local fn = ItemFn("IsUsableItem") or (type(IsUsableItem) == "function" and IsUsableItem) or nil
    if not (fn and itemID) then return nil end
    local ok, usable = pcall(fn, itemID)
    if ok and type(usable) == "boolean" and not IsSecret(usable) then return usable end
    return nil
end

-- Returns an item's icon, or the question mark icon.
local function ItemIcon(itemID)
    if itemID then
        local fn = ItemFn("GetItemIconByID")
        if fn then
            local ok, icon = pcall(fn, itemID)
            if ok and icon then return icon end
        end
        if type(GetItemIcon) == "function" then
            local ok, icon = pcall(GetItemIcon, itemID)
            if ok and icon then return icon end
        end
    end
    return 134400
end
Tracker.GetItemIcon = ItemIcon

-- Returns an item's name, or nil while the game has not loaded it.
function Tracker.GetItemName(itemID)
    if not itemID then return nil end
    local fn = ItemFn("GetItemNameByID")
    if fn then
        local ok, name = pcall(fn, itemID)
        if ok and type(name) == "string" and name ~= "" then return name end
    end
    if type(GetItemInfo) == "function" then
        local ok, name = pcall(GetItemInfo, itemID)
        if ok and type(name) == "string" and name ~= "" then return name end
    end
    return nil
end

-- Icons read from a live aura, kept for buffs that were only named.
local seenIcons = setmetatable({}, { __mode = "k" })
Tracker._seenIcons = seenIcons

-- Returns the icon an entry shows by itself (before any chosen icon): the
-- spell's, the aura's (from the live aura when it was only named), the
-- item's, or the equipped trinket's.
function Tracker.GetEntryIcon(item)
    local kind = item.kind or "SPELL"
    if kind == "ITEM" then return ItemIcon(item.itemID) end
    if kind == "TRINKET" then
        if type(GetInventoryItemTexture) == "function" then
            local ok, tex = pcall(GetInventoryItemTexture, "player", item.slot or 13)
            if ok and tex and not IsSecret(tex) then return tex end
        end
        return ItemIcon(SlotItemID(item.slot or 13))
    end
    if kind == "BUFF" and not (item.spellID and item.spellID ~= 0) and item.auraName then
        if C_Spell and type(C_Spell.GetSpellTexture) == "function" then
            local ok, tex = pcall(C_Spell.GetSpellTexture, item.auraName)
            if ok and tex then return tex end
        end
        return seenIcons[item] or 134400
    end
    return GetSpellIcon(item.spellID)
end

-- Returns a display name for an entry: the spell's or buff's name, the
-- item's name, or which trinket slot it follows.
function Tracker.GetEntryName(item)
    local kind = item.kind or "SPELL"
    if kind == "ITEM" then
        if not item.itemID then return "No item yet" end
        return Tracker.GetItemName(item.itemID) or ("Item " .. tostring(item.itemID))
    end
    if kind == "TRINKET" then
        local slotName = item.slot == 14 and "Bottom trinket" or "Top trinket"
        local name = Tracker.GetItemName(SlotItemID(item.slot or 13))
        return name and (slotName .. ": " .. name) or slotName
    end
    if item.spellID and item.spellID ~= 0 then
        return Tracker.GetSpellName(item.spellID) or ("Spell " .. tostring(item.spellID))
    end
    if kind == "BUFF" and item.auraName then return item.auraName end
    return kind == "BUFF" and "No buff yet" or "No spell yet"
end

--------------------------------------------------------------------------
-- Glow
-- Square icons get the look of the game's proc glow on action buttons,
-- built from the game's own art: a burst that plays once when the glow
-- starts, then a gold ring that loops around the edge. Round icons get a
-- round ring behind the icon that breathes in and out, with a widening
-- ring as the burst. Each look lives in one frame per icon
-- (itemFrame.glow), so a hidden trigger can show or hide all of it with
-- SetAlphaFromBoolean. No glow library and no secure template are used,
-- and the game's own alert manager is never called for these icons.
--------------------------------------------------------------------------

-- Creates an animation of the given type in group, aimed at target (the
-- group's owner when target is nil).
local function Anim(group, animType, target, order, duration)
    local a = group:CreateAnimation(animType)
    if target then CallIf(a, "SetTarget", target) end
    CallIf(a, "SetOrder", order or 1)
    CallIf(a, "SetDuration", duration or 0.001)
    return a
end

-- Creates a FlipBook animation that steps through one of the alert's
-- 6 by 5 art sheets.
local function FlipBookAnim(group, target, order, duration)
    local a = Anim(group, "FlipBook", target, order, duration)
    CallIf(a, "SetFlipBookRows", FLIPBOOK_ROWS)
    CallIf(a, "SetFlipBookColumns", FLIPBOOK_COLUMNS)
    CallIf(a, "SetFlipBookFrames", FLIPBOOK_FRAMES)
    CallIf(a, "SetFlipBookFrameWidth", 0)
    CallIf(a, "SetFlipBookFrameHeight", 0)
    return a
end

-- Creates an Alpha animation from one opacity to another.
local function AlphaAnim(group, target, order, duration, from, to)
    local a = Anim(group, "Alpha", target, order, duration)
    CallIf(a, "SetFromAlpha", from)
    CallIf(a, "SetToAlpha", to)
    return a
end

-- Builds the square glow: a frame on top of the icon's body with the
-- burst and loop sheets, and the two animation groups the game's alert
-- template uses. The loop starts when the burst finishes.
local function BuildSquareGlow(itemFrame)
    local host = itemFrame.body or itemFrame
    local g = CreateFrame("Frame", nil, host)
    g:SetPoint("CENTER", host, "CENTER", 0, 0)
    g:Hide()
    local start = g:CreateTexture(nil, "ARTWORK")
    start:SetPoint("CENTER", g, "CENTER", 0, 0)
    pcall(start.SetAtlas, start, PROC_START_ATLAS)
    start:SetAlpha(0)
    local loop = g:CreateTexture(nil, "ARTWORK")
    loop:SetAllPoints(g)
    pcall(loop.SetAtlas, loop, PROC_LOOP_ATLAS)
    loop:SetAlpha(0)

    local burst = g:CreateAnimationGroup()
    CallIf(burst, "SetToFinalAlpha", true)
    AlphaAnim(burst, start, 1, 0.001, 1, 1)
    FlipBookAnim(burst, start, 2, PROC_START_SECONDS)
    AlphaAnim(burst, start, 3, 0.001, 1, 0)

    local ring = g:CreateAnimationGroup()
    CallIf(ring, "SetLooping", "REPEAT")
    AlphaAnim(ring, start, 1, 0.001, 0.01, 0)
    AlphaAnim(ring, loop, 2, 0.001, 1, 1)
    FlipBookAnim(ring, loop, 3, PROC_LOOP_SECONDS)
    CallIf(burst, "SetScript", "OnFinished", function()
        if not g:IsShown() then return end
        g.startAlpha, g.loopAlpha = 0, 1
        start:SetAlpha(0)
        loop:SetAlpha(1)
        pcall(ring.Play, ring)
    end)

    g.shape = "SQUARE"
    g.startAlpha, g.loopAlpha = 0, 0
    g.start, g.loop = start, loop
    g.textures = { start, loop }
    g.burst, g.ring = burst, ring
    return g
end

-- Builds the round glow ("Dynamic border"): a frame on the icon's body,
-- drawn just under it, with a gold disc a little larger than the icon (so
-- only a ring shows around the round icon) that breathes, and a second
-- disc that widens and fades as the burst. Being on the body, it moves
-- and grows with the icon when it bounces.
local function BuildRoundGlow(itemFrame)
    local host = itemFrame.body or itemFrame
    local g = CreateFrame("Frame", nil, host)
    g:SetPoint("CENTER", host, "CENTER", 0, 0)
    g:Hide()
    local disc = g:CreateTexture(nil, "ARTWORK")
    disc:SetAllPoints(g)
    pcall(disc.SetTexture, disc, ROUND_MASK)
    pcall(disc.SetBlendMode, disc, "ADD")
    local wave = g:CreateTexture(nil, "BACKGROUND")
    wave:SetAllPoints(g)
    pcall(wave.SetTexture, wave, ROUND_MASK)
    pcall(wave.SetBlendMode, wave, "ADD")
    wave:SetAlpha(0)

    local burst = g:CreateAnimationGroup()
    CallIf(burst, "SetToFinalAlpha", true)
    local grow = Anim(burst, "Scale", wave, 1, 0.5)
    CallIf(grow, "SetScaleFrom", 1, 1)
    CallIf(grow, "SetScaleTo", 1.5, 1.5)
    AlphaAnim(burst, wave, 1, 0.5, 0.9, 0)

    local ring = g:CreateAnimationGroup()
    CallIf(ring, "SetLooping", "BOUNCE")
    AlphaAnim(ring, disc, 1, 0.6, 1, 0.45)

    g.shape = "ROUND"
    g.disc, g.wave = disc, wave
    g.textures = { disc, wave }
    g.burst, g.ring = burst, ring
    return g
end

-- Sizes an icon's glow for an icon of the given size.
local function SizeGlow(g, size, h)
    h = h or size
    if g.shape == "ROUND" then
        g:SetSize(size * RING_RATIO, size * RING_RATIO)
    else
        g:SetSize(size * PROC_LOOP_RATIO, h * PROC_LOOP_RATIO)
        g.start:SetSize(size * PROC_START_RATIO, h * PROC_START_RATIO)
    end
end

-- Stops a glow's animations and hides it.
local function HideGlowFrame(g)
    pcall(g.burst.Stop, g.burst)
    pcall(g.ring.Stop, g.ring)
    g:SetAlpha(1)
    g:Hide()
end

-- The colors of a Blaze glow drawn in c: the outer flames, the inner ones
-- and the core with its ring. Each is hotter (closer to white) than the
-- one before it; white stays white.
function Tracker.BlazeColors(c)
    local function heat(p)
        return { math.max(c[1], 0.04) ^ p, math.max(c[2], 0.04) ^ p, math.max(c[3], 0.04) ^ p }
    end
    return c, heat(0.7), heat(0.3)
end

-- The flames of a Blaze glow: the game's star bursts turning against each
-- other behind the icon. size is the icon's, scale how far they reach
-- (nil hides them), power how bright they are. They belong to the icon's glow frame g, so they show,
-- hide and follow a hidden answer with it.
local function ShowBlaze(g, scale, size, color, level, power)
    local fl = g.blaze
    if not scale then
        if fl then fl:Hide() end
        return
    end
    if not fl then
        fl = CreateFrame("Frame", nil, g)
        fl:SetPoint("CENTER", g, "CENTER", 0, 0)
        for n, look in ipairs({ { 1, 5, 360 }, { 0.95, 4, -360 }, { 0.72, 2.6, 360 } }) do
            local t = fl:CreateTexture(nil, "BACKGROUND")
            t:SetPoint("CENTER")
            t:SetTexture("Interface\\Cooldown\\star4")
            t:SetBlendMode("ADD")
            local turn = t:CreateAnimationGroup()
            CallIf(turn, "SetLooping", "REPEAT")
            CallIf(Anim(turn, "Rotation", nil, 1, look[2]), "SetDegrees", look[3])
            fl[n] = { tex = t, turn = turn, part = look[1] }
        end
        local beat = fl:CreateAnimationGroup()
        CallIf(beat, "SetLooping", "BOUNCE")
        AlphaAnim(beat, nil, 1, 0.35, 1, 0.7)
        fl.beat = beat
        g.blaze = fl
    end
    pcall(fl.SetFrameLevel, fl, math.max(0, level))
    fl:SetSize(size, size)
    local colors = { Tracker.BlazeColors(color) }
    for n, p in ipairs(fl) do
        local w = size * 4.6 * scale * p.part
        p.tex:SetSize(w, w)
        p.tex:SetVertexColor(colors[n][1] * power, colors[n][2] * power, colors[n][3] * power, 1)
    end
    if not fl.on or not fl:IsShown() then
        fl.on = true
        fl:Show()
        for _, p in ipairs(fl) do pcall(p.turn.Play, p.turn) end
        pcall(fl.beat.Play, fl.beat)
    end
end

-- Returns the icon's glow for its bar's icon shape, creating it on first
-- use. Switching shape hides the other look. Both looks live on the
-- icon's body, so a bounce moves and sizes them with the icon.
local function EnsureGlow(itemFrame)
    local look = itemFrame.look or (itemFrame.bar and itemFrame.bar.config)
    local round = look and look.iconShape == "ROUND"
    local g
    if round then
        itemFrame.glowRound = itemFrame.glowRound or BuildRoundGlow(itemFrame)
        g = itemFrame.glowRound
        -- The ring sits one level under the body so the round icon covers
        -- its middle.
        local host = itemFrame.body or itemFrame
        pcall(g.SetFrameLevel, g, math.max(0, host:GetFrameLevel() - 1))
    else
        itemFrame.glowSquare = itemFrame.glowSquare or BuildSquareGlow(itemFrame)
        g = itemFrame.glowSquare
    end
    if itemFrame.glow and itemFrame.glow ~= g then HideGlowFrame(itemFrame.glow) end
    itemFrame.glow = g
    SizeGlow(g, itemFrame.baseSize or 40, itemFrame.baseHeight)
    return g
end
Tracker._EnsureGlow = EnsureGlow

-- Returns the color a Ready glow is tinted with, or nil for its look's
-- own. f is its icon, for a glow that matches the icon's edge.
function Tracker.GlowColorFor(cfg, f)
    if not cfg then return nil end
    local edge = cfg.glowMatch and f and Tracker.EdgeColor(f.look or (f.bar and f.bar.config))
    if edge then return edge end
    if cfg.glowTint and IsColor(cfg.glowColor) then return cfg.glowColor end
    return nil
end

-- The same for a Proc glow.
function Tracker.ProcColorFor(cfg, f)
    if not cfg then return nil end
    local edge = cfg.procMatch and f and Tracker.EdgeColor(f.look or (f.bar and f.bar.config))
    if edge then return edge end
    if cfg.procTint and IsColor(cfg.procColor) then return cfg.procColor end
    return nil
end

-- Colors the glow's art. With a color the art is drawn without its own
-- colors (desaturated) and tinted; with nil the square art keeps the
-- game's gold and the round ring is drawn gold.
local function ColorGlow(g, color)
    -- Setting a color also sets the opacity. The square look has two sheets
    -- and only one may show at a time, or the resting one is drawn whole, as
    -- a grid of little squares (seen in game, December 28, 2026).
    for n, tex in ipairs(g.textures) do
        local a = n == 1 and g.startAlpha or g.loopAlpha or 1
        if g.shape == "ROUND" then
            local c = color or GOLD
            tex:SetVertexColor(c[1], c[2], c[3], 1)
        elseif color then
            CallIf(tex, "SetDesaturated", true)
            tex:SetVertexColor(color[1], color[2], color[3], a)
        else
            CallIf(tex, "SetDesaturated", false)
            tex:SetVertexColor(1, 1, 1, a)
        end
    end
    g.color = color
end
Tracker._ColorGlow = ColorGlow

-- Shows the icon's glow, tinted with color (nil for the game's gold). A
-- glow that is already on is only recolored; a new one plays its burst
-- and then loops.
function Tracker.StartGlow(itemFrame, color)
    local g = EnsureGlow(itemFrame)
    local new = not (itemFrame.glowing and g:IsShown())
    if new and g.shape == "SQUARE" then g.startAlpha, g.loopAlpha = 1, 0 end
    ColorGlow(g, color)
    g:SetAlpha(1)
    if new then
        g:Show()
        pcall(g.burst.Play, g.burst)
        if g.shape == "ROUND" then pcall(g.ring.Play, g.ring) end
    end
    itemFrame.glowing = true
end

-- Hides the icon's glow.
function Tracker.StopGlow(itemFrame)
    if itemFrame.glow then HideGlowFrame(itemFrame.glow) end
    itemFrame.glowing = false
end

--------------------------------------------------------------------------
-- Nyx glow (December 22, 2026): a soft glow round the icon's outline (the
-- ring glow's art), still (look NYX) or breathing (PULSE), in the player's
-- class color unless the entry has its own.
--------------------------------------------------------------------------

-- A Proc glow in the Nyx looks is gold unless it has a color; the game's
-- is gold by itself.
local GOLD_FOR = { NYX = GOLD, PULSE = GOLD }

-- Returns the player's class color { r, g, b, 1 } (gold when unknown).
function Tracker.ClassColor()
    local class = type(UnitClass) == "function" and select(2, UnitClass("player")) or nil
    local c = class and C_ClassColor and C_ClassColor.GetClassColor and C_ClassColor.GetClassColor(class)
    if not c and class and RAID_CLASS_COLORS then c = RAID_CLASS_COLORS[class] end
    if c and c.r then return { c.r, c.g, c.b, 1 } end
    return { GOLD[1], GOLD[2], GOLD[3], 1 }
end

-- Returns the color an entry's Nyx glow is drawn in.
function Tracker.NyxGlowColorFor(cfg, f)
    return Tracker.GlowColorFor(cfg, f) or Tracker.ClassColor()
end

-- Shows the icon's Nyx glow in color; style PULSE breathes. It sits on a
-- frame of its own, just under the icon's body, so a hidden (secret)
-- answer can show or hide it without touching the breathing.
function Tracker.StartNyxGlow(itemFrame, color, style)
    local body = itemFrame.body or itemFrame
    local g = itemFrame.nyxGlow
    if not g then
        local holder = CreateFrame("Frame", nil, body)
        holder:SetAllPoints(body)
        g = AV.NewRingGlow(holder)
        g.holder = holder
        itemFrame.nyxGlow = g
    end
    pcall(g.holder.SetFrameLevel, g.holder, math.max(0, body:GetFrameLevel() - 1))
    local look = itemFrame.look or (itemFrame.bar and itemFrame.bar.config) or {}
    local round = look.iconShape == "ROUND"
    local c = color or Tracker.ClassColor()
    local size = itemFrame.baseSize or 40
    local ring = look.showRing and true or false
    local border = look.showBorder and (look.borderSize or 0) or 0
    if AV.RelicIsBorder(round, look.ringArt, ring) then
        -- Round a relic ring the glow starts at the ring's outer edge.
        border = (AV.RingGlowEdge(round, look.ringArt, size, true, 0) - size) / 2
        ring = false
    end
    g:Apply(style == "PULSE" and "PULSE" or "GLOW", round, look.ringArt, body, size, c[1], c[2], c[3], ring, border, itemFrame.baseHeight)
    g.holder:SetAlpha(1)
    itemFrame.nyxGlowing = true
end

-- Hides the icon's Nyx glow.
function Tracker.StopNyxGlow(itemFrame)
    if itemFrame.nyxGlow then itemFrame.nyxGlow:Hide() end
    itemFrame.nyxGlowing = false
end

-- Hides whichever glow the icon shows.
function Tracker.HideGlow(f)
    Tracker.StopGlow(f)
    Tracker.StopNyxGlow(f)
end

-- Shows or hides the flames on the icon's glow, for a look and its color.
local WHITE_GLOW = { 1, 1, 1, 1 }
local function SetBlaze(f, look, color, scale, power)
    local g = f.glow
    if not g then return end
    local body = f.body or f
    ShowBlaze(g, look == "BLAZE" and (scale or 1) or nil, ((f.baseSize or 40) + (f.baseHeight or f.baseSize or 40)) / 2,
        color or WHITE_GLOW, body:GetFrameLevel() - 2, Tracker.BLAZE_POWER[power] or 1)
end

-- Shows the icon's glow in a look (PROC, NYX, PULSE or BLAZE), in color
-- (nil for the look's own); scale is how far a Blaze reaches,
-- power how bright it is.
function Tracker.ShowGlow(f, look, color, scale, power)
    if look == "NYX" or look == "PULSE" then
        if f.glowing then Tracker.StopGlow(f) end
        Tracker.StartNyxGlow(f, color, look)
    else
        if f.nyxGlowing then Tracker.StopNyxGlow(f) end
        Tracker.StartGlow(f, look == "BLAZE" and select(3, Tracker.BlazeColors(color or WHITE_GLOW)) or color)
    end
    SetBlaze(f, look, color, scale, power)
end

-- Shows an entry's Ready glow or its Proc glow on its icon.
function Tracker.ShowReadyGlow(f, cfg)
    Tracker.ShowGlow(f, cfg.glowLook, Tracker.GlowColorFor(cfg, f), cfg.glowSize, cfg.glowPower)
end
function Tracker.ShowProcGlow(f, cfg)
    Tracker.ShowGlow(f, cfg.procLook, Tracker.ProcColorFor(cfg, f) or GOLD_FOR[cfg.procLook], cfg.procSize, cfg.procPower)
end

--------------------------------------------------------------------------
-- Bounce
-- Regular grows and shrinks the icon (UpdateItem animates it until
-- bounceUntil). Extra plays a jump on the icon's body: a crouch, a
-- stretched jump of half the icon's height, a squash on landing and a
-- small second hop.
--------------------------------------------------------------------------

-- Returns the icon's Extra bounce animation, creating it on first use and
-- matching its jump heights to the icon's size.
local function EnsureExtraBounce(itemFrame)
    local body = itemFrame.body or itemFrame
    local size = itemFrame.baseSize or 40
    local g = itemFrame.extraBounce
    if not g then
        g = body:CreateAnimationGroup()
        local function squash(order, duration, sx, sy)
            local a = Anim(g, "Scale", nil, order, duration)
            CallIf(a, "SetScale", sx, sy)
            CallIf(a, "SetOrigin", "BOTTOM", 0, 0)
            return a
        end
        local function move(order, duration, smoothing)
            local a = Anim(g, "Translation", nil, order, duration)
            CallIf(a, "SetSmoothing", smoothing)
            return a
        end
        squash(1, 0.07, 1.18, 0.82)
        squash(2, 0.16, 0.88 / 1.18, 1.15 / 0.82)
        g.up = move(2, 0.16, "OUT")
        squash(3, 0.16, 1 / 0.88, 1 / 1.15)
        g.down = move(3, 0.16, "IN")
        squash(4, 0.06, 1.15, 0.85)
        squash(5, 0.08, 1 / 1.15, 1 / 0.85)
        g.hop = move(6, 0.1, "OUT")
        g.land = move(7, 0.1, "IN")
        itemFrame.extraBounce = g
    end
    if g.size ~= size then
        CallIf(g.up, "SetOffset", 0, size * 0.5)
        CallIf(g.down, "SetOffset", 0, -size * 0.5)
        CallIf(g.hop, "SetOffset", 0, size * 0.18)
        CallIf(g.land, "SetOffset", 0, -size * 0.18)
        g.size = size
    end
    return g
end
Tracker._EnsureExtraBounce = EnsureExtraBounce

-- Starts one bounce in the entry's style. nextLoopBounce is when a
-- "keeps animation" entry may bounce again: a short pause after this one.
function Tracker.StartBounce(itemFrame)
    local cfg = itemFrame.itemCfg
    local now = GetTime()
    if cfg and cfg.bounceStyle == "EXTRA" then
        local g = EnsureExtraBounce(itemFrame)
        pcall(g.Stop, g)
        pcall(g.Play, g)
        itemFrame.extraBounceUntil = now + EXTRA_BOUNCE_DURATION
        itemFrame.nextLoopBounce = itemFrame.extraBounceUntil + LOOP_BOUNCE_PAUSE
        return
    end
    itemFrame.bounceUntil = now + BOUNCE_DURATION
    itemFrame.nextLoopBounce = itemFrame.bounceUntil + LOOP_BOUNCE_PAUSE
end

-- Returns true while a bounce of either style is playing.
local function IsBouncing(itemFrame, now)
    return (itemFrame.bounceUntil ~= nil and itemFrame.bounceUntil > now)
        or (itemFrame.extraBounceUntil ~= nil and itemFrame.extraBounceUntil > now)
end

-- Stops any bounce and puts the icon back at its size.
local function StopBounce(itemFrame)
    if itemFrame.extraBounce then pcall(itemFrame.extraBounce.Stop, itemFrame.extraBounce) end
    itemFrame.bounceUntil, itemFrame.extraBounceUntil, itemFrame.nextLoopBounce = nil, nil, nil
end

-- Returns the icon's pulse layer, creating it on first use: a soft flash
-- over the icon whose animation runs all the time. Whether it shows is
-- set with SetAlphaFromBoolean when the trigger is a hidden true or false,
-- so it stands in for a bounce the addon cannot time.
local function EnsurePulse(itemFrame)
    if itemFrame.pulse then return itemFrame.pulse end
    local host = itemFrame.body or itemFrame
    local p = CreateFrame("Frame", nil, host)
    p:SetAllPoints(host)
    local t = p:CreateTexture(nil, "OVERLAY")
    t:SetPoint("TOPLEFT", p, "TOPLEFT", -4, 4)
    t:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", 4, -4)
    t:SetBlendMode("ADD")
    t:SetColorTexture(1, 1, 1, 1)
    local anim = t:CreateAnimationGroup()
    pcall(anim.SetLooping, anim, "BOUNCE")
    local a = anim:CreateAnimation("Alpha")
    pcall(a.SetFromAlpha, a, 0.1)
    pcall(a.SetToAlpha, a, 0.6)
    pcall(a.SetDuration, a, 0.45)
    p.tex, p.anim = t, anim
    p:Hide()
    itemFrame.pulse = p
    return p
end
Tracker._EnsurePulse = EnsurePulse

-- Makes an icon active from a hidden (secret) true or false: the glow
-- frame shows with SetAlphaFromBoolean(cond, 1, 0) and loops its ring, and
-- the pulse layer shows the same way. When the game lacks
-- SetAlphaFromBoolean it changes nothing and returns false, so the icon
-- keeps its last state.
function Tracker.ShowHiddenLit(itemFrame, cfg, cond)
    if not (cfg.glow or cfg.bounce) then return true end
    -- A Proc glow that shows has the Ready glow's place.
    if cfg.glow and itemFrame.procLit then
        cfg = setmetatable({ glow = false }, { __index = cfg })
        if not cfg.bounce then return true end
    end
    -- The Nyx glow follows the hidden answer on its own frame.
    if cfg.glow and (cfg.glowLook == "NYX" or cfg.glowLook == "PULSE") then
        Tracker.StartNyxGlow(itemFrame, Tracker.NyxGlowColorFor(cfg, itemFrame), cfg.glowLook)
        if not CallIf(itemFrame.nyxGlow.holder, "SetAlphaFromBoolean", cond, 1, 0) then Tracker.StopNyxGlow(itemFrame) end
        itemFrame.nyxGlowHidden = true
        cfg = setmetatable({ glow = false }, { __index = cfg })
        if not cfg.bounce then return true end
    end
    local g = cfg.glow and EnsureGlow(itemFrame) or nil
    local pulse = cfg.bounce and EnsurePulse(itemFrame) or nil
    if (g and type(g.SetAlphaFromBoolean) ~= "function")
        or (pulse and type(pulse.SetAlphaFromBoolean) ~= "function") then
        return false
    end
    local color = Tracker.GlowColorFor(cfg, itemFrame)
    if g then
        if g.shape == "SQUARE" then g.startAlpha, g.loopAlpha = 0, 1 end -- no burst here
        ColorGlow(g, cfg.glowLook == "BLAZE" and select(3, Tracker.BlazeColors(color or WHITE_GLOW)) or color)
        SetBlaze(itemFrame, cfg.glowLook, color, cfg.glowSize, cfg.glowPower)
        if not CallIf(g, "SetAlphaFromBoolean", cond, 1, 0) then return false end
        if not (itemFrame.glowHidden and g:IsShown()) then
            g:Show()
            pcall(g.ring.Play, g.ring)
        end
        itemFrame.glowing = false
        itemFrame.glowHidden = true
    end
    if pulse then
        local c = color or GOLD
        pulse.tex:SetVertexColor(c[1] or 1, c[2] or 1, c[3] or 1, 1)
        if CallIf(pulse, "SetAlphaFromBoolean", cond, 1, 0) then
            pulse:Show()
            pcall(pulse.anim.Play, pulse.anim)
        else
            pulse:Hide()
        end
    end
    return true
end

-- Puts the glow and pulse layers back under plain control.
function Tracker.ClearHiddenLit(itemFrame)
    if itemFrame.nyxGlowHidden then
        itemFrame.nyxGlowHidden = false
        Tracker.StopNyxGlow(itemFrame)
    end
    if itemFrame.glowHidden then
        itemFrame.glowHidden = false
        if itemFrame.glow then HideGlowFrame(itemFrame.glow) end
    end
    if itemFrame.pulse and itemFrame.pulse:IsShown() then
        pcall(itemFrame.pulse.anim.Stop, itemFrame.pulse.anim)
        itemFrame.pulse:Hide()
    end
end

--------------------------------------------------------------------------
-- Corner text
-- Up to two FontStrings per icon, created on first use. The corner text
-- shows the seconds left, and the stack count before it (for example
-- "5 12") when the two have the same corner, size, outline and color. A
-- stack count that differs gets its own text (beside the time when they
-- share a corner). Each entry sets both texts' corner, size, outline and
-- color.
--------------------------------------------------------------------------

local WHITE = { 1, 1, 1, 1 }

-- The offsets of each corner from the matching point of the icon.
local STACK_INSET = {
    BOTTOMRIGHT = { -2, 2 }, BOTTOMLEFT = { 2, 2 }, TOPRIGHT = { -2, -2 }, TOPLEFT = { 2, -2 }, CENTER = { 0, 0 },
}

-- Returns one text's settings from an entry (which is "stack" or "time"):
-- its corner, size, outline and color.
local function TextStyle(cfg, which)
    cfg = cfg or {}
    if which == "time" then
        return cfg.timePos or "BOTTOMRIGHT", cfg.timeScale or 1, cfg.timeOutline or "OUTLINE", cfg.timeColor or WHITE
    end
    return cfg.stackPos or "BOTTOMRIGHT", cfg.stackScale or 1, cfg.stackOutline or "OUTLINE", cfg.stackColor or WHITE
end
Tracker.TextStyle = TextStyle

-- Returns a new number font string on the icon, with the font it started
-- with kept for resizing. The numbers have their own layer over the
-- cooldown's dark sweep, which would dim the part of them it covers.
local function NewNumberText(itemFrame)
    local host = itemFrame.body or itemFrame
    if not itemFrame.numbers then
        itemFrame.numbers = CreateFrame("Frame", nil, host)
        itemFrame.numbers:SetAllPoints(host)
        if itemFrame.cooldown then pcall(itemFrame.numbers.SetFrameLevel, itemFrame.numbers, itemFrame.cooldown:GetFrameLevel() + 2) end
    end
    host = itemFrame.numbers
    local fs = host:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    local ok, font, size = pcall(fs.GetFont, fs)
    fs.baseFont, fs.baseSize = ok and font or nil, ok and tonumber(size) or 12
    return fs
end

-- Places and styles a text on the icon: in the corner pos, or beside the
-- font string beside (the time left in the same corner), at scale times
-- the regular size, with the outline and color given. Only what changed
-- is set again.
local function StyleText(fs, host, pos, scale, outline, color, beside)
    pos = STACK_INSET[pos] and pos or "BOTTOMRIGHT"
    if fs.pos ~= pos or fs.beside ~= beside then
        fs:ClearAllPoints()
        if beside then
            if pos == "CENTER" then
                fs:SetPoint("BOTTOM", beside, "TOP", 0, 1)
            elseif pos:find("RIGHT$") then
                fs:SetPoint("RIGHT", beside, "LEFT", -2, 0)
            else
                fs:SetPoint("LEFT", beside, "RIGHT", 2, 0)
            end
        else
            fs:SetPoint(pos, host, pos, STACK_INSET[pos][1], STACK_INSET[pos][2])
        end
        fs.pos, fs.beside = pos, beside
    end
    local flags = outline == "NONE" and "" or outline
    if fs.scale ~= scale or fs.flags ~= flags then
        if fs.baseFont then pcall(fs.SetFont, fs, fs.baseFont, (fs.baseSize or 12) * scale, flags) end
        fs.scale, fs.flags = scale, flags
    end
    local r, g, b, a = color[1], color[2], color[3], color[4] or 1
    if fs.r ~= r or fs.g ~= g or fs.b ~= b or fs.a ~= a then
        pcall(fs.SetTextColor, fs, r, g, b, a)
        fs.r, fs.g, fs.b, fs.a = r, g, b, a
    end
end

-- Returns the icon's corner text, creating it on first use. With an
-- entry it is styled as the time left (or as the stack count when the
-- time is off).
local function EnsureOverlayText(itemFrame, cfg)
    local fs = itemFrame.overlayText
    if not fs then
        fs = NewNumberText(itemFrame)
        fs:SetPoint("BOTTOMRIGHT", itemFrame.body or itemFrame, "BOTTOMRIGHT", -2, 2)
        fs.pos = "BOTTOMRIGHT"
        itemFrame.overlayText = fs
    end
    if cfg then
        local pos, scale, outline, color = TextStyle(cfg, cfg.showDuration and "time" or "stack")
        StyleText(fs, itemFrame.body or itemFrame, pos, scale, outline, color, nil)
    end
    return fs
end

-- Returns the icon's own stack text, placed and styled for the entry,
-- creating it on first use. beside is the corner text when both share
-- a corner (the stack count then sits next to the time).
local function EnsureStackText(itemFrame, cfg, beside)
    local fs = itemFrame.stackText
    if not fs then
        fs = NewNumberText(itemFrame)
        itemFrame.stackText = fs
    end
    local pos, scale, outline, color = TextStyle(cfg, "stack")
    StyleText(fs, itemFrame.body or itemFrame, pos, scale, outline, color, beside)
    return fs
end
Tracker._EnsureStackText = EnsureStackText

-- Returns true when two colors match.
local function SameTextColor(a, b)
    return a[1] == b[1] and a[2] == b[2] and a[3] == b[3] and (a[4] or 1) == (b[4] or 1)
end

-- Returns true when an entry's stack count needs its own text: the time
-- left is shown too, and the two differ in corner, size, outline or
-- color. Otherwise they share one text ("3 12").
local function StackHasOwnText(cfg)
    if not cfg.showDuration then return false end
    local p1, s1, o1, c1 = TextStyle(cfg, "stack")
    local p2, s2, o2, c2 = TextStyle(cfg, "time")
    return p1 ~= p2 or s1 ~= s2 or o1 ~= o2 or not SameTextColor(c1, c2)
end
Tracker.StackHasOwnText = StackHasOwnText

-- Formats seconds left: whole seconds from 10 up, one decimal place below
-- 10. Returns nil when no time is left.
local function FormatDuration(remain)
    if not remain or remain <= 0 then return nil end
    if remain >= 10 then return tostring(math.floor(remain + 0.5)) end
    return string.format("%.1f", remain)
end
Tracker._FormatDuration = FormatDuration

--------------------------------------------------------------------------
-- Bar and icon frames
--------------------------------------------------------------------------

-- Sets the icon's picture: the entry's own icon (see
-- Tracker.GetEntryIcon).
-- Returns the icon's texture coordinates: its border trimmed, and for an
-- icon that is not square, the picture cropped to the icon's shape so it
-- is never stretched (as action bar addons do).
function Tracker.IconTexCoords(w, h)
    local l, r, t, b = 0.08, 0.92, 0.08, 0.92
    if w and h and w > 0 and h > 0 and w ~= h then
        local span = r - l
        if w > h then
            local cut = span * (1 - h / w) / 2
            t, b = t + cut, b - cut
        else
            local cut = span * (1 - w / h) / 2
            l, r = l + cut, r - cut
        end
    end
    return l, r, t, b
end

local function ApplyItemIcon(itemFrame, itemCfg)
    itemFrame.icon:SetTexCoord(Tracker.IconTexCoords(itemFrame.baseSize, itemFrame.baseHeight))
    pcall(itemFrame.icon.SetTexture, itemFrame.icon, Tracker.GetEntryIcon(itemCfg))
end

-- Sets an icon button's size and its body's size together, and sizes the
-- glow to match, so a Regular bounce grows the glow with the icon.
function Tracker.SetItemSize(f, size, h)
    h = h or size
    f:SetSize(size, h)
    if f.body then f.body:SetSize(size, h) end
    if f.glow then SizeGlow(f.glow, size, h) end
    if f.style and Tracker._SizeItemStyle then Tracker._SizeItemStyle(f, size) end
end
local SetItemSize = Tracker.SetItemSize

-- Sets an icon to its base size grown by the share grow (0 = base), so
-- a bounce keeps the icon's shape.
local function SetGrownSize(f, grow)
    local w = f.baseSize or 40
    local h = f.baseHeight or w
    Tracker.SetItemSize(f, w * (1 + grow), h * (1 + grow))
end

-- Returns true when a tooltip mode (Tracker.TOOLTIP_MODES) shows a
-- tooltip now.
function Tracker.TooltipAllowed(mode)
    if mode == "ALWAYS" then return true end
    if mode == "OUT_OF_COMBAT" then
        return not (InCombatLockdown and InCombatLockdown())
    end
    return false
end

-- Shows the tooltip of a tracked entry (a spell, a buff, an item or the
-- item in a trinket slot) on GameTooltip, beside owner. Returns true when
-- one was shown.
function Tracker.ShowEntryTooltip(owner, item)
    if not (GameTooltip and type(item) == "table") then return false end
    local ok = pcall(function()
        GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
        if item.kind == "ITEM" and item.itemID then
            GameTooltip:SetItemByID(item.itemID)
        elseif item.kind == "TRINKET" then
            GameTooltip:SetInventoryItem("player", item.slot or 13)
        elseif item.spellID then
            GameTooltip:SetSpellByID(item.spellID)
        else
            error("nothing to show")
        end
        GameTooltip:Show()
    end)
    if not ok then GameTooltip:Hide() end
    return ok
end

-- Lets an icon take the mouse for its tooltip, or not. It takes only the
-- pointer's movement, never clicks, so clicks still reach what is behind
-- it; in Move mode it takes nothing, so a drag reaches the bar.
local function SetItemMouse(f, on)
    f:EnableMouse(false)
    pcall(f.SetMouseMotionEnabled, f, on and true or false)
    pcall(f.SetMouseClickEnabled, f, false)
end
Tracker._SetItemMouse = SetItemMouse

-- Creates one entry's button with its icon and cooldown swipe. Buttons
-- are kept in the bar frame's pool and reused, never thrown away.
local function NewItemFrame(barFrame)
    local f = CreateFrame("Button", nil, barFrame)
    -- Icons take no clicks, so a drag in Move mode always reaches the bar
    -- behind them. With tooltips on they take the pointer's movement only.
    f:EnableMouse(false)
    f:SetScript("OnEnter", function(self)
        local bar = self.bar
        if not (bar and self.itemCfg) then return end
        if bar.config.locked == false then return end
        if Tracker.TooltipAllowed(bar.config.tooltips) then Tracker.ShowEntryTooltip(self, self.itemCfg) end
    end)
    f:SetScript("OnLeave", function(self)
        if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    -- The body holds everything drawn for the icon. It sits on the
    -- button's center, so scaling it grows the icon in place. It sits one level up so the round glow can sit
    -- between the button and the body.
    f.body = CreateFrame("Frame", nil, f)
    f.body:SetPoint("CENTER", f, "CENTER", 0, 0)
    pcall(f.body.SetFrameLevel, f.body, f:GetFrameLevel() + 2)
    f.icon = f.body:CreateTexture(nil, "ARTWORK")
    f.icon:SetAllPoints()
    f.cooldown = CreateFrame("Cooldown", nil, f.body, "CooldownFrameTemplate")
    f.cooldown:SetAllPoints()
    f.cooldown:SetDrawEdge(false)
    return f
end

-- Shows a gray copy of the icon over it while the hidden (secret)
-- answer ready is false: its opacity follows ready through
-- SetAlphaFromBoolean (ready: 0, not ready: 1). Returns false when the
-- game can't do that.
function Tracker.ShowGreyCopy(f, ready)
    local g = f.greyIcon
    if not g then
        g = f.body:CreateTexture(nil, "ARTWORK", nil, 1)
        g:SetAllPoints(f.icon)
        CallIf(g, "SetDesaturated", true)
        f.greyIcon = g
    end
    if type(g.SetAlphaFromBoolean) ~= "function" then return false end
    local tex = f.icon:GetTexture()
    if g.texSrc ~= tex then
        pcall(g.SetTexture, g, tex)
        CallIf(g, "SetDesaturated", true)
        g.texSrc = tex
    end
    pcall(g.SetTexCoord, g, f.icon:GetTexCoord())
    if f.mask and f.masked and not g.masked then
        if CallIf(g, "AddMaskTexture", f.mask) then g.masked = true end
    elseif g.masked and not f.masked then
        CallIf(g, "RemoveMaskTexture", f.mask)
        g.masked = false
    end
    if not CallIf(g, "SetAlphaFromBoolean", ready, 0, 1) then return false end
    g:Show()
    return true
end

-- Gives an icon its bar's shape. Round puts a circle mask on the picture
-- and gives the cooldown swipe a circle texture with a round edge. Square
-- takes the mask off again and puts the plain swipe back; an icon that was
-- never round is left exactly as the template made it.
local function ApplyItemShape(f, round)
    if round then
        if not f.mask and type(f.body.CreateMaskTexture) == "function" then
            local ok, m = pcall(f.body.CreateMaskTexture, f.body)
            if ok and m then
                pcall(m.SetTexture, m, ROUND_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
                m:SetAllPoints(f.icon)
                f.mask = m
            end
        end
        if f.mask and not f.masked and CallIf(f.icon, "AddMaskTexture", f.mask) then f.masked = true end
        CallIf(f.cooldown, "SetSwipeTexture", ROUND_MASK, 0, 0, 0, 0.8)
        CallIf(f.cooldown, "SetSwipeColor", 0, 0, 0, 0.8)
        CallIf(f.cooldown, "SetUseCircularEdge", true)
        f.shape = "ROUND"
    elseif f.shape == "ROUND" then
        if f.mask and f.masked then CallIf(f.icon, "RemoveMaskTexture", f.mask) end
        f.masked = false
        CallIf(f.cooldown, "SetSwipeTexture", SQUARE_SWIPE, 0, 0, 0, 0.8)
        CallIf(f.cooldown, "SetSwipeColor", 0, 0, 0, 0.8)
        CallIf(f.cooldown, "SetUseCircularEdge", false)
        f.shape = "SQUARE"
    end
    if f.pulse then
        if round then
            pcall(f.pulse.tex.SetTexture, f.pulse.tex, ROUND_MASK)
        else
            f.pulse.tex:SetColorTexture(1, 1, 1, 1)
        end
    end
end
Tracker._ApplyItemShape = ApplyItemShape

--------------------------------------------------------------------------
-- Icon style
-- The bar's border, ring and ring glow on every icon: the same pieces the
-- Cast Bar's spell icon and a resource bar's icon and ring use. A solid
-- border in the icon's shape sits behind the picture; the ring is
-- NyxStudio's round ring or a relic ring on a round icon and the square
-- ring on a square one; the glow (AV.NewRingGlow) fades outward from the
-- icon's outline, still or pulsing. A relic ring is the border itself, so
-- it shows no other border and no glow (AV.RelicIsBorder). Every piece
-- lives on the icon's body, so it moves and grows with a bounce.
--------------------------------------------------------------------------

-- Returns the icon's style pieces, creating them on first use.
local function EnsureStyleParts(f)
    if f.style then return f.style end
    local body = f.body
    local st = {}
    st.borderSquare = body:CreateTexture(nil, "BACKGROUND")
    st.borderRound = body:CreateTexture(nil, "BACKGROUND")
    if type(body.CreateMaskTexture) == "function" then
        local ok, m = pcall(body.CreateMaskTexture, body)
        if ok and m then
            pcall(m.SetTexture, m, ROUND_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
            m:SetAllPoints(st.borderRound)
            CallIf(st.borderRound, "AddMaskTexture", m)
        end
    end
    st.ringSquare = body:CreateTexture(nil, "OVERLAY", nil, -1)
    pcall(st.ringSquare.SetTexture, st.ringSquare, AV.ICON_RINGS.SQUARE.texture)
    st.ringRound = body:CreateTexture(nil, "OVERLAY", nil, -1)
    st.glow = AV.NewRingGlow(body)
    for _, t in ipairs({ st.borderSquare, st.borderRound, st.ringSquare, st.ringRound }) do t:Hide() end
    f.style = st
    return st
end

-- Returns true when a bar's settings draw any icon style piece.
local function HasItemStyle(cfg)
    return cfg.showBorder or cfg.showRing or (cfg.ringGlow and cfg.ringGlow ~= "NONE") or false
end

-- Places and shows the icon's style pieces for an icon size across (the
-- icon's own size, or bigger while a Regular bounce grows it). The border
-- grows in step with the icon.
local function SizeItemStyle(f, size)
    local st, cfg = f.style, f.styleCfg
    if not (st and cfg) then return end
    local round = cfg.iconShape == "ROUND"
    local scale = size / math.max(1, f.baseSize or size)
    -- A square-style icon can be a rectangle (width size, height h); a
    -- round icon is drawn as a circle size across.
    local h = round and size or size * ((f.baseHeight or f.baseSize or size) / math.max(1, f.baseSize or size))
    local relic = AV.RelicIsBorder(round, cfg.ringArt, cfg.showRing)
    local border = cfg.showBorder and not relic and (cfg.borderSize or 2) * scale or 0
    local bc = (cfg.borderMatch and cfg.ringColor) or cfg.borderColor or { 0, 0, 0, 1 }
    local bs = size + 2 * border
    for _, b in ipairs({ st.borderSquare, st.borderRound }) do
        b:ClearAllPoints()
        b:SetSize(bs, (b == st.borderSquare) and (h + 2 * border) or bs)
        b:SetPoint("CENTER", f.body, "CENTER", 0, 0)
        b:SetColorTexture(bc[1] or 0, bc[2] or 0, bc[3] or 0, bc[4] or 1)
    end
    st.borderRound:SetShown(border > 0 and round)
    st.borderSquare:SetShown(border > 0 and not round)

    local ring = round and st.ringRound or st.ringSquare
    local other = round and st.ringSquare or st.ringRound
    other:Hide()
    if cfg.showRing then
        AV.PlaceIconRing(ring, f.body, size, h, round, cfg.ringArt)
        AV.TintRing(ring, cfg.ringColor)
        ring:Show()
    else
        ring:Hide()
    end

    local gc = (cfg.ringGlowMatch and cfg.ringColor) or cfg.ringGlowColor or GOLD
    st.glow:Apply(cfg.ringGlow, round, cfg.ringArt, f.body, size, gc[1], gc[2], gc[3], cfg.showRing and true or false, border, h)
end
Tracker._SizeItemStyle = SizeItemStyle

-- Gives an icon its bar's border, ring and ring glow, or takes them off.
-- An icon that never had a style gets no pieces until its bar asks for one.
function Tracker.ApplyItemStyle(f, cfg)
    if not (f.style or HasItemStyle(cfg)) then return end
    EnsureStyleParts(f)
    f.styleCfg = cfg
    SizeItemStyle(f, f.baseSize or cfg.iconSize or 64)
end

--------------------------------------------------------------------------
-- Bar frame and fill
-- The frame round the whole bar (one of the Cast Bar's and Resource Bars'
-- borders, AV.NewBarBorder), a background color and a fill picture
-- (AV.ApplyArtLayer) behind the icons. All three sit in one box, the
-- bar's icon box made framePadding bigger on every side. The box covers
-- every icon's place, so it keeps its size when icons hide.
--------------------------------------------------------------------------

-- Returns true when a bar's settings draw a frame, a background or a fill.
local function HasBarArt(cfg)
    return (AV.BorderStyle and AV.BorderStyle(cfg.edgeStyle) ~= nil) or cfg.showBackdrop or cfg.fillArt ~= nil or false
end
Tracker.HasBarArt = HasBarArt

-- Returns the bar frame's art pieces, creating them on first use. The box
-- sits under the icons.
local function EnsureBarArt(frame)
    if frame.nyxArt then return frame.nyxArt end
    local box = CreateFrame("Frame", nil, frame)
    pcall(box.SetFrameLevel, box, frame:GetFrameLevel())
    local art = { box = box }
    art.bg = box:CreateTexture(nil, "BACKGROUND", nil, 0)
    art.bg:SetAllPoints(box)
    art.fill = box:CreateTexture(nil, "BACKGROUND", nil, 1)
    art.fill:SetAllPoints(box)
    art.fill:Hide()
    art.border = AV.NewBarBorder(box)
    pcall(art.border.holder.SetFrameLevel, art.border.holder, box:GetFrameLevel() + 1)
    frame.nyxArt = art
    return art
end

-- Draws a bar's frame, background and fill from its settings, or hides
-- them. An art cfg is drawn on the box at its current size.
function Tracker.ApplyBarArt(bar)
    local frame, cfg = bar.frame, bar.config
    if not (frame.nyxArt or HasBarArt(cfg)) then return end
    local art = EnsureBarArt(frame)
    local pad = cfg.framePadding or 0
    art.box:ClearAllPoints()
    art.box:SetPoint("TOPLEFT", frame, "TOPLEFT", -pad, pad)
    art.box:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", pad, -pad)
    if cfg.showBackdrop then
        local c = cfg.bgColor or { 0, 0, 0, 0.8 }
        art.bg:SetColorTexture(c[1] or 0, c[2] or 0, c[3] or 0, c[4] or 1)
        art.bg:Show()
    else
        art.bg:Hide()
    end
    AV.ApplyArtLayer(art.fill, AV.ArtForBar(cfg.fillArt, cfg.orientation == "VERTICAL"))
    local rc = Tracker.BarEdgeColor(cfg)
    local r, g, b, a = AV.BorderColor(cfg, rc[1], rc[2], rc[3])
    art.border:Apply(cfg.edgeStyle, art.box, cfg.edgeSize, r, g, b, a)
    art.box:SetShown(HasBarArt(cfg))
end

-- Gets a button from the pool (making one when the pool is short) and
-- sets it up for an entry, clearing what the button showed before.
local function SetUpItemFrame(bar, itemCfg, index)
    local pool = bar.frame.itemPool
    local f = pool[index]
    if not f then
        f = NewItemFrame(bar.frame)
        pool[index] = f
    end
    local size, height = IconDims(bar.config)
    f.look = Tracker.ItemLook(itemCfg, bar.config)
    -- A round icon on a tracker of rectangles is as wide as it is tall.
    if f.look.iconShape == "ROUND" then size = math.min(size, height); height = size end
    Tracker.SetItemSize(f, size, height)
    f.itemCfg = itemCfg
    f.bar = bar
    -- Set before the swipe first runs, so other addons' cooldown text
    -- never starts on an icon that shows its own time.
    f.cooldown.noCooldownCount = itemCfg.showDuration and true or nil
    SetItemMouse(f, bar.config.tooltips ~= "NONE" and bar.config.locked ~= false)
    f.baseSize, f.baseHeight = size, height
    f.wasReady = true
    f.wasBuffed = false
    f.lit = false
    f.layoutHidden = false
    f.knownReady, f.knownAt, f.falseOnce = nil, nil, nil
    f.slotItemID = nil
    StopBounce(f)
    Tracker.StopGlow(f)
    Tracker.StopNyxGlow(f)
    f.procLit = false
    Tracker.ClearHiddenLit(f)
    Tracker.ClearCastAnims(f)
    if f.overlayText then f.overlayText:Hide() end
    if f.stackText then f.stackText:Hide() end
    f.icon:SetAlpha(1)
    f:SetAlpha(1)
    f.alphaHidden = false
    CallIf(f.icon, "SetDesaturated", false)
    f.desaturated = false
    pcall(f.cooldown.SetCooldown, f.cooldown, 0, 0)
    ApplyItemShape(f, f.look.iconShape == "ROUND")
    if f.glow then SizeGlow(f.glow, size, height) end
    Tracker.ApplyItemStyle(f, f.look)
    ApplyItemIcon(f, itemCfg)
    f:Show()
    return f
end

-- Returns the x and y offset from the bar's center for a step along the
-- bar: a row, a column, or a diagonal going up or down to the right.
local function StepOffset(orientation, offset)
    if orientation == "VERTICAL" then return 0, -offset end
    if orientation == "DIAGONAL_UP" then return offset, offset end
    if orientation == "DIAGONAL_DOWN" then return offset, -offset end
    return offset, 0
end
Tracker._StepOffset = StepOffset

-- How long, in seconds, an icon takes to slide to its new place when the
-- shown icons change.
Tracker.SLIDE_TIME = 0.18

-- How long, in seconds, a spell last known to be on cooldown still counts
-- as on cooldown while the game hides the answer (see UpdateItem). Longer
-- than a global cooldown; past it the hidden answer is used as before.
Tracker.KNOWN_HOLD = 2

-- Moves each sliding icon of a bar one frame along, easing out, and stops
-- the bar's slide driver once every icon is in place.
local function StepSlides(bar, elapsed)
    local busy = false
    for _, f in ipairs(bar.itemFrames or {}) do
        local sl = f.slide
        if sl then
            sl.t = sl.t + (elapsed or 0)
            local p = math.min(1, sl.t / Tracker.SLIDE_TIME)
            local e = 1 - (1 - p) * (1 - p)
            f.placeX = sl.fromX + (sl.toX - sl.fromX) * e
            f.placeY = sl.fromY + (sl.toY - sl.fromY) * e
            f:ClearAllPoints()
            f:SetPoint("CENTER", bar.frame, "CENTER", f.placeX, f.placeY)
            if p >= 1 then f.slide = nil else busy = true end
        end
    end
    if not busy and bar.slideDriver then bar.slideDriver:SetScript("OnUpdate", nil) end
end
Tracker._StepSlides = StepSlides

-- Lays the icons out around the bar frame's center, so the frame size
-- from ComputeBarFrameSize encloses them in every direction. With "Close
-- the gaps" on, icons hidden by plain state (f.layoutHidden) take no
-- place; the shown ones gather at the bar's start (left or top), middle
-- or end (right or bottom), as growFrom says. Icons hidden through a
-- hidden value keep their place (UpdateItem first uses a plain answer
-- from just before, so this is rare during the global cooldown).
-- growth REVERSE puts the first icon last.
-- With slide set, icons that were already in place glide to their new
-- place over Tracker.SLIDE_TIME; icons that just appeared, and every icon
-- without slide, are set in place at once.
local function LayoutItems(bar, slide)
    local cfg = bar.config
    local w, h = IconDims(cfg)
    local spacing = cfg.spacing or 4
    -- Positions are counted in icon steps; each step is one icon plus
    -- the spacing, across (stepX) and up or down (stepY).
    local stepX, stepY = w + spacing, h + spacing
    local step = 1
    local reverse = cfg.growth == "REVERSE"
    local closeGaps = cfg.closeGaps ~= false
    local n = #bar.itemFrames
    local totalSpan = n > 1 and ((n - 1) * step) or 0
    local key, bit = 0, 1

    local shown = 0
    for _, f in ipairs(bar.itemFrames) do
        if not (closeGaps and f.layoutHidden) then shown = shown + 1 end
    end
    -- How far the first shown place sits from the bar's start.
    local shift = 0
    if cfg.growFrom == "CENTER" then shift = (n - shown) * step / 2
    elseif cfg.growFrom == "END" then shift = (n - shown) * step end

    local place, sliding = 0, false
    for _, f in ipairs(bar.itemFrames) do
        local skip = closeGaps and f.layoutHidden
        if not skip then key = key + bit end
        bit = bit * 2
        if skip then
            f.placed, f.slide = false, nil
        else
            local slot = reverse and (shown - 1 - place) or place
            local offset = shift + slot * step - totalSpan / 2
            local dx, dy = StepOffset(cfg.orientation, 1)
            local x, y = dx * offset * stepX, dy * offset * stepY
            if slide and f.placed and f.placeX and (f.placeX ~= x or f.placeY ~= y) then
                f.slide = { fromX = f.placeX, fromY = f.placeY, toX = x, toY = y, t = 0 }
                sliding = true
            else
                f.slide = nil
                f.placeX, f.placeY = x, y
                f:ClearAllPoints()
                f:SetPoint("CENTER", bar.frame, "CENTER", x, y)
            end
            f.placed = true
            place = place + 1
        end
    end
    bar.layoutKey = key
    if sliding then
        if not bar.slideDriver then bar.slideDriver = CreateFrame("Frame", nil, bar.frame) end
        bar.slideDriver:SetScript("OnUpdate", function(_, elapsed) StepSlides(bar, elapsed) end)
    elseif bar.slideDriver then
        bar.slideDriver:SetScript("OnUpdate", nil)
    end
end
Tracker._LayoutItems = LayoutItems

-- Sets the bar's icons up again from its settings, reusing pooled
-- buttons and hiding the spare ones, and resizes the bar.
local function RebuildBarFrames(bar)
    bar.itemFrames = {}
    for i, itemCfg in ipairs(bar.config.items) do
        bar.itemFrames[i] = SetUpItemFrame(bar, itemCfg, i)
    end
    local pool = bar.frame.itemPool
    for i = #bar.config.items + 1, #pool do
        pool[i]:Hide()
        pool[i].itemCfg = nil
    end
    LayoutItems(bar)
    local w, h = ComputeBarFrameSize(bar.config, #bar.config.items)
    bar.frame:SetSize(w, h)
    if CD.SkinBar then CD.SkinBar(bar, NS:MatchElvUI()) end
    Tracker.ApplyBarArt(bar)
end

-- Shows or hides the Move mode marker on a bar: a tinted box with the
-- bar's name, so an empty bar can still be found and dragged.
local function UpdateMoveMarker(bar)
    local unlocked = bar.config.locked == false
    local frame = bar.frame
    if unlocked and not frame.marker then
        local t = frame:CreateTexture(nil, "BACKGROUND")
        t:SetAllPoints()
        t:SetColorTexture(1, 0.48, 0.8, 0.08)
        local fs = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        fs:SetPoint("BOTTOM", frame, "TOP", 0, 2)
        frame.marker, frame.markerText = t, fs
    end
    if frame.marker then
        frame.marker:SetShown(unlocked)
        frame.markerText:SetText(bar.config.name or "")
        -- The Move mode plate shows the name in the middle instead.
        frame.markerText:Hide()
    end
    AV.UI.ShowMoverPlate(frame, unlocked, bar.config.name or "Tracker", {
        -- What Move Mode can do with it (Shared/MoveMode.lua).
        key = "trk:" .. tostring(bar.id or bar.config.id),
        kind = "Tracker bars",
        open = function()
            local id = bar.id or bar.config.id
            local buffs = Tracker.IsBuffRow(bar.config)
            NS:OpenTab(buffs and "buffs" or "abilities")
            if CD.Tab and CD.Tab._OpenEntry then CD.Tab._OpenEntry({ kind = "T", id = id }) end
        end,
        -- Pulling a row makes its icons bigger or smaller: the width and
        -- height whose row comes closest.
        size = {
            get = function() return frame:GetWidth(), frame:GetHeight() end,
            text = function() return ("%d x %d icons"):format(IconDims(bar.config)) end,
            set = function(wide, tall)
                local cfg, n = bar.config, #bar.config.items
                local iw, ih = IconDims(cfg)
                local function Best(now, want, across)
                    local best, off = now, nil
                    for v = ICON_SIZE_MIN, ICON_SIZE_MAX do
                        local w, h = ComputeBarFrameSize({ iconSize = across and v or iw, iconHeight = across and ih or v,
                            spacing = cfg.spacing, orientation = cfg.orientation }, n)
                        local d = math.abs((across and w or h) - want)
                        if not off or d < off then best, off = v, d end
                    end
                    return best
                end
                local nw, nh = Best(iw, wide, true), Best(ih, tall, false)
                -- Square icons stay square while the pull is even.
                if (tonumber(cfg.iconHeight) or 0) <= 0 and iw == ih and math.abs(nw - nh) <= 1 then nh = nw end
                if nw == iw and nh == ih then return end
                cfg.iconSize, cfg.iconHeight = nw, nh ~= nw and nh or 0
                RebuildBarFrames(bar)
            end,
            done = function()
                Tracker.ApplyBarConfig(bar.id or bar.config.id)
                Tracker.SaveBarsToCharDB()
                if CD.Tab and CD.Tab.Share and CD.Tab.Share.LoadBarDraft then pcall(CD.Tab.Share.LoadBarDraft) end
            end,
        },
        remove = function()
            local id = bar.id or bar.config.id
            if CD.Groups then pcall(CD.Groups.Remove, "T", id) end
            Tracker.RemoveBar(id)
            if CD.Tab and CD.Tab.Refresh then pcall(CD.Tab.Refresh, CD.Tab) end
        end,
        shown = {
            get = function() return bar.config.enabled ~= false end,
            set = function(on)
                bar.config.enabled = on and true or false
                Tracker.UpdateBarVisibility(bar)
                Tracker.SaveBarsToCharDB()
                if CD.Tab and CD.Tab.RefreshBars then pcall(CD.Tab.RefreshBars, CD.Tab) end
            end,
        },
        rename = function(name)
            bar.config.name = name
            Tracker.SaveBarsToCharDB()
            if frame.markerText then frame.markerText:SetText(name) end
            if CD.Tab and CD.Tab.RefreshBars then pcall(CD.Tab.RefreshBars, CD.Tab) end
            return name
        end })
    bar.marker = frame.marker
end

--------------------------------------------------------------------------
-- When a bar shows
-- A bar's Visibility rules (cfg.loadOn) must all hold for it to show. Test values, Move mode, an unlocked bar and the game's Edit Mode
-- always show it, unless the bar is turned off (enabled = false), which
-- hides it everywhere. The situation is read on every poll tick and when the
-- events in Tracker.Init fire.
--------------------------------------------------------------------------

-- Calls fn inside pcall and returns its first two results, with a hidden
-- value read as nil. Returns nil when fn is missing or fails.
local function Ask(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b = pcall(fn, ...)
    if not ok then return nil end
    if IsSecret(a) then a = nil end
    if IsSecret(b) then b = nil end
    return a, b
end

local situation = {}

-- Returns the player's situation for the bar conditions: combat,
-- mounted, group, instance (a dungeon, raid or delve) and housing (inside
-- a house or on a plot). The table is reused by every call.
function Tracker.ReadSituation()
    local s = situation
    s.combat = Tracker.inCombat or Ask(InCombatLockdown) == true or Ask(UnitAffectingCombat, "player") == true
    s.mounted = Ask(IsMounted) == true
    s.group = Ask(IsInGroup) == true
    local inInstance, instanceType = Ask(IsInInstance)
    s.instance = inInstance == true and (instanceType == "party" or instanceType == "raid" or instanceType == "scenario")
    s.housing = false
    if type(C_Housing) == "table" then
        if type(C_Housing.IsInsideHouseOrPlot) == "function" then
            s.housing = Ask(C_Housing.IsInsideHouseOrPlot) == true
        else
            s.housing = Ask(C_Housing.IsInsideHouse) == true or Ask(C_Housing.IsInsidePlot) == true
        end
    end
    return s
end

-- Returns true when a bar's Visibility rules (cfg.loadOn) all hold in
-- situation s, or the NyxStudio window is open (it always shows then, so
-- changes can be seen).
function Tracker.BarConditionsMet(cfg, s)
    return not AV.HiddenBySituation(Tracker.RulesFor(cfg), s)
end

-- Returns the settings a bar's Layer and Visibility come from: its
-- group's while it is in one (Groups.lua), else its own.
function Tracker.RulesFor(cfg)
    return CD.Groups and CD.Groups.RulesFor(cfg) or cfg
end

-- Moves the When it shows settings saved before the shared Visibility
-- rules (showWhen, mounted, onlyHousing, onlyGroup, onlyInstance) into
-- cfg.loadOn, and clears them. cfg can be a tracker bar or the buff bars'
-- look.
function Tracker.MoveOldShowRules(cfg)
    if type(cfg) ~= "table" then return cfg end
    if type(cfg.loadOn) ~= "table" then cfg.loadOn = nil end
    local lo = cfg.loadOn or {}
    if cfg.showWhen == "COMBAT" then lo.combat = "IN" elseif cfg.showWhen == "NO_COMBAT" then lo.combat = "OUT" end
    if cfg.mounted == "MOUNTED" then lo.mounted = "YES" elseif cfg.mounted == "NOT_MOUNTED" then lo.mounted = "NO" end
    if cfg.onlyHousing == true then lo.housing = true end
    if cfg.onlyGroup == true then lo.group = true end
    if cfg.onlyInstance == true then lo.instance = true end
    cfg.showWhen, cfg.mounted, cfg.onlyHousing, cfg.onlyGroup, cfg.onlyInstance = nil, nil, nil, nil, nil
    cfg.loadOn = next(lo) and lo or nil
    return cfg
end

-- Returns true while the game's Edit Mode is open (through LibEditMode).
local function InEditMode()
    local ok, on = LEMCall("IsInEditMode")
    return ok and on == true
end

-- Shows or hides one bar for situation s (read now when not given).
function Tracker.UpdateBarVisibility(bar, s)
    if not bar then return end
    local show = false
    local off = bar.config.enabled == false
    if not off then
        -- A spec with no profile (while other specs have one) hides the
        -- bars; test values, Move mode and Edit Mode still show them.
        local noProfile = CD.SpecHasNoProfile and CD.SpecHasNoProfile()
        show = Tracker.testMode or Tracker.unlocked or bar.config.locked == false or InEditMode()
            or (not noProfile and Tracker.BarConditionsMet(bar.config, s or Tracker.ReadSituation()))
    else
        -- A turned-off bar shows only in Move mode, under the "Off" cover,
        -- so it can still be placed.
        show = Tracker.unlocked == true
    end
    -- A bar set to other specs (Visibility's spec rows) stays hidden
    -- everywhere, Move mode included (there it shows as a faint ghost).
    bar.notLoaded = not AV.ShowWhenLoads(Tracker.RulesFor(bar.config))
    if show and bar.notLoaded then show = false end
    bar.frame:SetShown(show and true or false)
    local shade = NS.UI and NS.UI.OffShade
    if shade then shade(bar.frame, off and show) end
    bar.hiddenBySituation = not show
end

-- Shows or hides every live bar for the current situation.
function Tracker.UpdateAllBarVisibility()
    local s = Tracker.ReadSituation()
    for _, bar in pairs(Tracker.bars) do Tracker.UpdateBarVisibility(bar, s) end
end

--------------------------------------------------------------------------
-- Bars: create, change and delete
--------------------------------------------------------------------------

-- Returns the live bar for an id, or nil.
function Tracker.GetBar(id)
    return Tracker.bars[id]
end

-- Returns the live bar ids in order.
function Tracker.GetBarIds()
    local ids = {}
    for id in pairs(Tracker.bars) do table.insert(ids, id) end
    table.sort(ids)
    return ids
end

-- Tells the tab that bar settings changed outside it (Edit Mode or a
-- drag), so it can redraw.
local function NotifyChanged()
    if CD.OnTrackerChanged then pcall(CD.OnTrackerChanged) end
end

-- Registers a bar's frame with LibEditMode once, which makes it a movable
-- element in the game's Edit Mode with a settings panel for icon size,
-- spacing, orientation and growth (the same settings the tab edits).
-- Moving the bar there saves its position under the active layout. The
-- callbacks look the bar up by id each time, so a frame reused for a new
-- bar with the same id edits that bar. Every call is guarded.
local function RegisterWithEditMode(id, config, frame)
    if not LEM or frame.lemRegistered then return end
    local function cfg()
        local bar = Tracker.bars[id]
        return bar and bar.config
    end
    local function changed(key, value)
        local c = cfg()
        if not c then return end
        c[key] = value
        Tracker.ApplyBarConfig(id)
        Tracker.SaveBarsToCharDB()
        NotifyChanged()
    end

    local ok = LEMCall("AddFrame", frame, function(_, layoutName, point, x, y)
        local c = cfg()
        if not c or type(layoutName) ~= "string" then return end
        c.editModePositions = c.editModePositions or {}
        c.editModePositions[layoutName] = { point = point, x = x, y = y }
        Tracker.SaveBarsToCharDB()
        NotifyChanged()
    end, { point = DEFAULT_POINT, x = config.x or DEFAULT_X, y = config.y or DEFAULT_Y }, config.name or ("Tracker Bar " .. tostring(id)))
    if not ok then return end
    frame.lemRegistered = true

    local types = LEM.SettingType
    if type(types) ~= "table" or types.Slider == nil or types.Dropdown == nil then return end
    LEMCall("AddFrameSettings", frame, {
        {
            kind = types.Slider,
            name = "Icon Size",
            default = 64,
            minValue = ICON_SIZE_MIN,
            maxValue = ICON_SIZE_MAX,
            valueStep = 2,
            get = function() local c = cfg(); return c and c.iconSize or 64 end,
            set = function(_, value) changed("iconSize", value) end,
        },
        {
            kind = types.Slider,
            name = "Spacing",
            default = 4,
            minValue = 0,
            maxValue = 20,
            valueStep = 1,
            get = function() local c = cfg(); return c and c.spacing or 4 end,
            set = function(_, value) changed("spacing", value) end,
        },
        {
            kind = types.Dropdown,
            name = "Orientation",
            default = "HORIZONTAL",
            values = {
                { text = "Horizontal", value = "HORIZONTAL" },
                { text = "Vertical", value = "VERTICAL" },
                { text = "Diagonal up-right", value = "DIAGONAL_UP" },
                { text = "Diagonal down-right", value = "DIAGONAL_DOWN" },            },
            get = function() local c = cfg(); return c and c.orientation or "HORIZONTAL" end,
            set = function(_, value) changed("orientation", value) end,
        },
        {
            kind = types.Dropdown,
            name = "Icon order",
            default = "FORWARD",
            values = { { text = "Forward", value = "FORWARD" }, { text = "Reverse", value = "REVERSE" } },
            get = function() local c = cfg(); return c and c.growth or "FORWARD" end,
            set = function(_, value) changed("growth", value) end,
        },
        {
            kind = types.Dropdown,
            name = "Grows from",
            default = "START",
            values = {
                { text = "Start (left or top)", value = "START" },
                { text = "Center (both ways)", value = "CENTER" },
                { text = "End (right or bottom)", value = "END" },
            },
            get = function() local c = cfg(); return c and c.growFrom or "START" end,
            set = function(_, value) changed("growFrom", value) end,
        },
    })
end

-- Works out a bar's position from its settings and the active Edit Mode
-- layout and applies it. Also sets bar.anchorLost (not saved), so the tab
-- can warn when a named anchor target cannot be found.
function Tracker.ApplyBarPosition(id)
    local bar = Tracker.bars[id]
    if not bar or bar.frame.nyxHeld then return end
    local point, target, relativePoint, x, y, lost = ResolveBarPosition(bar.config, Tracker.GetActiveLayoutName())
    bar.anchorLost = lost
    -- The Layer setting: what the bar draws in front of (its group's,
    -- while it is in one).
    NS.AV.ApplyLayer(bar.frame, Tracker.RulesFor(bar.config).strata)
    -- Two pieces snapped to each other (the target already hangs off this
    -- bar) can't both be placed: the game refuses the anchor. The bar then
    -- stays where it is on screen and chat says so once (December 20,
    -- 2026). The saved snap is left alone for the player to undo.
    local cx, cy = bar.frame:GetCenter()
    local loops = target ~= UIParent and NS.AV.Snap and NS.AV.Snap.DependsOn(target, bar.frame)
    bar.frame:ClearAllPoints()
    local ok = not loops and pcall(bar.frame.SetPoint, bar.frame, point, target, relativePoint, x, y)
    bar.anchorLoop = not ok or nil
    if ok then return end
    bar.frame:ClearAllPoints()
    if cx and cy then
        local s = (bar.frame:GetEffectiveScale() or 1) / (UIParent:GetEffectiveScale() or 1)
        bar.frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx * s, cy * s)
    else
        bar.frame:SetPoint(DEFAULT_POINT, UIParent, DEFAULT_POINT, DEFAULT_X, DEFAULT_Y)
    end
    Tracker._loopWarned = Tracker._loopWarned or {}
    if not Tracker._loopWarned[id] then
        Tracker._loopWarned[id] = true
        local other = (target.GetName and target:GetName()) or "another piece"
        local label = NS.AV.AnchorLabel and NS.AV.AnchorLabel(other) or other
        NS.Print(('The tracker "%s" and %s are snapped to each other, so the tracker stays where it is. Unsnap one of them (Size & Position, Unsnap).'):format(bar.config.name or ("Tracker " .. id), label))
    end
end

--------------------------------------------------------------------------
-- Move cursor
-- While a bar can be dragged (Move mode, or an unlocked bar), hovering it
-- shows the game's move cursor; leaving it, ending a drag or turning Move
-- mode off puts the normal cursor back. The shared helper
-- AV.UI.AttachMoveCursor is used when it exists.
--------------------------------------------------------------------------

local MOVE_CURSOR = "Interface\\CURSOR\\UI-Cursor-Move"
Tracker.MOVE_CURSOR = MOVE_CURSOR
local cursorOwner -- the bar frame that set the move cursor, or nil

-- Puts the normal cursor back.
local function ResetMoveCursor()
    cursorOwner = nil
    if type(ResetCursor) == "function" then
        pcall(ResetCursor)
    elseif type(SetCursor) == "function" then
        pcall(SetCursor, nil)
    end
end
Tracker._ResetMoveCursor = ResetMoveCursor

-- Shows the move cursor over frame while isMovable() is true.
local function AttachMoveCursor(frame, isMovable)
    local shared = AV and AV.UI and AV.UI.AttachMoveCursor
    if type(shared) == "function" and pcall(shared, frame, isMovable) then
        frame.sharedMoveCursor = true
        return
    end
    frame:HookScript("OnEnter", function(self)
        if isMovable() and type(SetCursor) == "function" then
            cursorOwner = self
            pcall(SetCursor, MOVE_CURSOR)
        end
    end)
    frame:HookScript("OnLeave", function(self)
        if cursorOwner == self then ResetMoveCursor() end
    end)
end

-- Bar frames by id. A frame is made the first time its id is used and
-- reused after that, so applying a profile or deleting and remaking a bar
-- never makes a second frame with the same name.
Tracker.frames = {}

-- Returns the frame for a bar id, making it (with its drag handling) the
-- first time. The drag handlers look the bar up by id.
local function GetBarFrame(id)
    local frame = Tracker.frames[id]
    if frame then return frame end
    frame = CreateFrame("Frame", "NyxStudioTrackerBar" .. tostring(id), UIParent)
    frame:SetSize(200, 60)
    frame.itemPool = {}
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self)
        if AV.MoveMode and AV.MoveMode.TakeDrag(self) then return end
        local bar = Tracker.bars[id]
        if bar and not bar.config.locked then
            -- LibEditMode makes a frame it selected unmovable when Edit
            -- Mode closes, so the frame is made movable again first.
            self:SetMovable(true)
            self:StartMoving()
            AV.Snap.Begin(self)
        end
    end)
    frame:SetScript("OnDragStop", function(self)
        if AV.MoveMode and AV.MoveMode.DropDrag(self) then return end
        self:StopMovingOrSizing()
        if not self.sharedMoveCursor then ResetMoveCursor() end
        local bar = Tracker.bars[id]
        if not bar then return end
        local config = bar.config
        -- A bar in a group gets a new place inside the group (Groups.lua).
        if CD.Groups and CD.Groups.OnMemberDragStop("T", id, self) then
            NotifyChanged()
            return
        end
        -- Snapping (Shared/Snap.lua) may move it and attach it first.
        AV.Snap.Before(self, config)

        -- GetPoint(1) reports the frame's current point, relative point
        -- and offset, which is right for any anchor point and target.
        local point, _, relativePoint, x, y = self:GetPoint(1)
        config.point, config.relativePoint, config.x, config.y = point, relativePoint, x, y

        -- A spot saved for the active Edit Mode layout wins over the
        -- classic position, so a drag moves that spot when there is one
        -- (Edit Mode positions are relative to the screen, so no fraction
        -- is worked out on that branch). Without one the drag saves the
        -- classic position only: a drag outside Edit Mode no longer makes
        -- a layout spot (bug b-cd-editmode-drag, fixed November 30, 2026).
        -- Moves inside Edit Mode are saved by LibEditMode's callback.
        local activeLayout = Tracker.GetActiveLayoutName()
        if activeLayout and type(config.editModePositions) == "table" and config.editModePositions[activeLayout] then
            config.editModePositions = config.editModePositions or {}
            config.editModePositions[activeLayout] = { point = point, x = x, y = y }
        elseif AV and AV.SaveDraggedOffset then
            -- Classic position: the offset from the bar's anchor target,
            -- stored as a fraction of the target's size.
            AV.SaveDraggedOffset(self, config)
        end
        Tracker.SaveBarsToCharDB()
        NotifyChanged()
    end)
    frame:SetClampedToScreen(true)
    AttachMoveCursor(frame, function()
        local bar = Tracker.bars[id]
        return bar ~= nil and bar.config.locked == false
    end)
    AV.Snap.Register(frame, function() local b = Tracker.bars[id]; return b and b.config end)
    Tracker.frames[id] = frame
    return frame
end

-- Makes a bar live from a config (the defaults when none is given, with
-- missing or bad fields filled in): its frame (reused when the id had
-- one), icons, look and Edit Mode registration. Returns the bar.
function Tracker.CreateBar(id, config)
    config = Tracker.NormalizeBarConfig(config or Tracker.CreateDefaultBarConfig())

    local frame = GetBarFrame(id)
    local bar = { id = id, config = config, frame = frame, itemFrames = {} }
    Tracker.bars[id] = bar
    Tracker.ApplyBarPosition(id)
    -- A tracker bar moves only in Move mode; a saved unlocked state is
    -- not kept.
    config.locked = not Tracker.unlocked
    frame:EnableMouse(not config.locked)
    frame:Show()

    RebuildBarFrames(bar)
    UpdateMoveMarker(bar)
    RegisterWithEditMode(id, config, frame)
    Tracker.UpdateBarVisibility(bar)
    return bar
end

-- Hides a bar and its icons and removes it from the live list. Its frame
-- stays for reuse.
function Tracker.DeleteBar(id)
    local bar = Tracker.bars[id]
    if not bar then return end
    for _, f in ipairs(bar.frame.itemPool) do
        f:Hide()
        f.itemCfg = nil
    end
    bar.frame:EnableMouse(false)
    bar.frame:Hide()
    Tracker.bars[id] = nil
end

-- Rebuilds a bar after its settings change and updates whether it takes
-- the mouse (only an unlocked bar does).
function Tracker.ApplyBarConfig(id)
    local bar = Tracker.bars[id]
    if not bar then return end
    Tracker.NormalizeBarConfig(bar.config)
    bar.config.locked = not Tracker.unlocked
    bar.frame:EnableMouse(not bar.config.locked)
    NS.AV.ApplyLayer(bar.frame, Tracker.RulesFor(bar.config).strata)
    RebuildBarFrames(bar)
    UpdateMoveMarker(bar)
    Tracker.UpdateBarVisibility(bar)
end

-- Adds a tracked entry of the given kind (SPELL when nil) with default
-- settings to a bar. Returns the new entry's index, or nil when the bar
-- does not exist.
function Tracker.AddItem(barId, spellID, kind)
    local bar = Tracker.bars[barId]
    if not bar then return nil end
    local itemCfg = Tracker.CreateDefaultItemConfig(spellID, kind)
    table.insert(bar.config.items, itemCfg)
    RebuildBarFrames(bar)
    return #bar.config.items
end

-- Removes the ability at the given index from a bar.
function Tracker.RemoveItem(barId, index)
    local bar = Tracker.bars[barId]
    if not bar or not bar.config.items[index] then return end
    table.remove(bar.config.items, index)
    RebuildBarFrames(bar)
end

-- Moves the icon at index from to index to on a bar (the icons between
-- shift over by one), so it takes that place on the bar. Returns true
-- when it moved.
function Tracker.MoveItem(barId, from, to)
    local bar = Tracker.bars[barId]
    local items = bar and bar.config.items
    if not items or not items[from] or not items[to] or from == to then return false end
    table.insert(items, to, table.remove(items, from))
    RebuildBarFrames(bar)
    return true
end

-- Locks or unlocks every bar. An unlocked bar can be dragged and shows its
-- Move mode marker.
function Tracker.SetAllLocked(locked)
    Tracker.unlocked = not locked
    if locked and cursorOwner then ResetMoveCursor() end
    for _, bar in pairs(Tracker.bars) do
        bar.config.locked = locked and true or false
        bar.frame:EnableMouse(not bar.config.locked)
        for _, f in ipairs(bar.itemFrames or {}) do SetItemMouse(f, bar.config.tooltips ~= "NONE" and locked) end
        UpdateMoveMarker(bar)
    end
    Tracker.UpdateAllBarVisibility()
end

-- Turns test mode on or off. In test mode every entry counts as known,
-- ready and buffed, and every bar shows.
function Tracker.SetTestMode(on)
    Tracker.testMode = on and true or false
    Tracker.UpdateAllBarVisibility()
end

--------------------------------------------------------------------------
-- Loading and saving bars
--------------------------------------------------------------------------

-- Deletes every live bar.
local function ClearAllBars()
    for id in pairs(Tracker.bars) do
        Tracker.DeleteBar(id)
    end
end

--------------------------------------------------------------------------
-- Shared icon style
-- The icons' look (shape, border, ring, ring glow) is shared by every bar
-- of the character, except a bar set to "This bar only"
-- (cfg.ownIconStyle = true), which keeps its own. A change to a sharing
-- bar's look is copied to the other sharing bars (Tracker.ShareIconStyle).
-- Bars saved before the shared look decide once, when loaded: those that
-- look like the lowest numbered bar share, the others keep their own.
--------------------------------------------------------------------------

Tracker.ICON_STYLE_FIELDS = { "iconShape", "showBorder", "borderSize", "borderColor", "borderMatch", "showRing", "ringArt", "ringColor", "ringGlow", "ringGlowColor", "ringGlowMatch" }

-- Returns true when two bars' icons look the same.
local function SameIconStyle(a, b)
    for _, k in ipairs(Tracker.ICON_STYLE_FIELDS) do
        local x, y = a[k], b[k]
        if type(x) == "table" and type(y) == "table" then
            for i = 1, 4 do if (x[i] or 1) ~= (y[i] or 1) then return false end end
        elseif x ~= y then
            return false
        end
    end
    return true
end
Tracker.SameIconStyle = SameIconStyle

-- Returns the lowest numbered bar that shares the look, leaving out
-- exceptId, or nil.
function Tracker.SharedIconStyleBar(exceptId)
    for _, id in ipairs(Tracker.GetBarIds()) do
        local bar = Tracker.bars[id]
        if id ~= exceptId and bar and bar.config.ownIconStyle ~= true then return bar end
    end
    return nil
end

-- Copies the icon look from one config to another.
function Tracker.CopyIconStyle(from, to)
    for _, k in ipairs(Tracker.ICON_STYLE_FIELDS) do to[k] = DeepCopy(from[k]) end
end

-- Copies bar fromId's icon look to every other bar that shares the look,
-- and redraws them. Returns how many bars changed.
function Tracker.ShareIconStyle(fromId)
    local src = Tracker.bars[fromId]
    if not src or src.config.ownIconStyle == true then return 0 end
    local n = 0
    for id, bar in pairs(Tracker.bars) do
        if id ~= fromId and bar.config.ownIconStyle ~= true and not SameIconStyle(bar.config, src.config) then
            Tracker.CopyIconStyle(src.config, bar.config)
            Tracker.ApplyBarConfig(id)
            n = n + 1
        end
    end
    return n
end

-- Decides, for bars that have not yet, whether each shares the look:
-- a bar that looks like the lowest numbered bar shares, another keeps
-- its own.
function Tracker.SettleIconStyles()
    local first
    for _, id in ipairs(Tracker.GetBarIds()) do
        local cfg = Tracker.bars[id].config
        if cfg.ownIconStyle ~= true and not first then first = cfg end
    end
    for _, id in ipairs(Tracker.GetBarIds()) do
        local cfg = Tracker.bars[id].config
        if cfg.ownIconStyle == nil then
            cfg.ownIconStyle = (first ~= nil and not SameIconStyle(cfg, first)) or false
        end
    end
end

-- Rebuilds the live bars from this character's saved bars. Bars start
-- locked unless Move mode is on.
function Tracker.LoadBarsFromDB()
    ClearAllBars()
    local entry = CD.GetCharEntry()
    for id, cfg in pairs(entry.trackerBars or {}) do
        cfg.locked = not Tracker.unlocked
        Tracker.CreateBar(id, cfg)
    end
    Tracker.SettleIconStyles()
    if CD.Groups then CD.Groups.LayoutAll() end
end

-- Replaces this character's live and saved bars with copies of the bars in
-- a profile, numbered from 1. CD.ApplyProfile calls this.
function Tracker.LoadBarsFromProfile(bundle)
    ClearAllBars()
    local entry = CD.GetCharEntry()
    entry.trackerBars = {}
    local nextId = 1
    for _, src in ipairs((bundle and bundle.bars) or {}) do
        local cfg = DeepCopy(src)
        cfg.locked = not Tracker.unlocked
        local id = nextId
        nextId = nextId + 1
        entry.trackerBars[id] = cfg
        Tracker.CreateBar(id, cfg)
    end
    entry.trackerNextId = nextId
    Tracker.SettleIconStyles()
    if CD.Groups then CD.Groups.LayoutAll() end
end

-- Replaces this character's live and saved bars with a map of id to
-- config, keeping the ids. Undo uses it to put bars back exactly as they
-- were.
function Tracker.ReplaceAllBars(idToConfig)
    ClearAllBars()
    local entry = CD.GetCharEntry()
    entry.trackerBars = {}
    for id, cfg in pairs(idToConfig or {}) do
        entry.trackerBars[id] = cfg
        Tracker.CreateBar(id, cfg)
    end
    Tracker.SettleIconStyles()
end

-- Returns the next unused bar id for this character and advances the
-- counter.
function Tracker.NextBarID()
    local entry = CD.GetCharEntry()
    local id = entry.trackerNextId or 1
    while entry.trackerBars[id] or Tracker.bars[id] do id = id + 1 end
    entry.trackerNextId = id + 1
    return id
end

-- Creates a new bar with default settings, saves it and returns its id,
-- or nil when the character already has Tracker.MAX_BARS bars.
function Tracker.NewBar()
    if #Tracker.GetBarIds() >= Tracker.MAX_BARS then return nil end
    local id = Tracker.NextBarID()
    local cfg = Tracker.CreateDefaultBarConfig()
    cfg.locked = not Tracker.unlocked
    -- A new bar takes the shared icon look.
    local shared = Tracker.SharedIconStyleBar()
    if shared then Tracker.CopyIconStyle(shared.config, cfg) end
    cfg.ownIconStyle = false
    CD.GetCharEntry().trackerBars[id] = cfg
    Tracker.CreateBar(id, cfg)
    Tracker.SaveBarsToCharDB()
    return id
end

-- Returns true when a tracker is a buff icon row: made as one
-- (cfg.buffRow), or holding only buffs (December 20, 2026). Buff icon
-- rows are listed on Tracked Buffs, the rest on Tracked Abilities.
function Tracker.IsBuffRow(cfg)
    if type(cfg) ~= "table" then return false end
    local items = type(cfg.items) == "table" and cfg.items or {}
    if #items == 0 then return cfg.buffRow == true end
    for _, item in ipairs(items) do
        if type(item) ~= "table" or item.kind ~= "BUFF" then return false end
    end
    return true
end

-- Deletes a bar and removes it from this character's saved bars.
function Tracker.RemoveBar(id)
    CD.GetCharEntry().trackerBars[id] = nil
    Tracker.DeleteBar(id)
    Tracker.SaveBarsToCharDB()
end

-- Writes the live bar configs into this character's saved data.
function Tracker.SaveBarsToCharDB()
    local entry = CD.GetCharEntry()
    entry.trackerBars = {}
    for id, bar in pairs(Tracker.bars) do
        entry.trackerBars[id] = bar.config
    end
end

--------------------------------------------------------------------------
-- Poll loop
-- One shared OnUpdate (every POLL_INTERVAL seconds) drives the cooldown
-- swipes, triggers, corner text and bounce for every icon on every
-- bar.
--------------------------------------------------------------------------

local POLL_INTERVAL = 0.1

-- Feeds the icon's cooldown swipe. Known numbers go to SetCooldown. When
-- the cooldown is restricted, a spell's duration object goes to
-- SetCooldownFromDurationObject (spellID is nil for items and trinkets).
-- Without one the swipe is emptied: the game refuses hidden numbers in
-- SetCooldown from addons.
local function UpdateSwipe(f, spellID, cd)
    local sw = f.cooldown
    if not cd.start then
        local obj = cd.durationObject
        if type(obj) == "nil" and spellID and C_Spell and type(C_Spell.GetSpellCooldownDuration) == "function" then
            local ok, o = pcall(C_Spell.GetSpellCooldownDuration, spellID, true)
            if ok then obj = o end
        end
        if type(obj) ~= "nil" and CallIf(sw, "SetCooldownFromDurationObject", obj) then return end
        pcall(sw.SetCooldown, sw, 0, 0)
        return
    end
    if cd.duration > 1.5 and cd.ready == false then
        pcall(sw.SetCooldown, sw, cd.start, cd.duration)
    else
        pcall(sw.SetCooldown, sw, 0, 0)
    end
end

-- Turns the glow on or off for a plain trigger state, and returns true
-- when the state just turned on (so the icon bounces).
local function ApplyTrigger(f, cfg, active, wasActive)
    -- A Proc glow has the Ready glow's place until the game turns it off.
    if cfg.glow and not f.procLit then
        if active then Tracker.ShowReadyGlow(f, cfg) else Tracker.HideGlow(f) end
    end
    return active and not wasActive
end

-- Applies a trigger state to an icon. cond is a plain true or false, a
-- hidden (secret) true or false, or nil when it cannot be known. A plain
-- state glows and bounces as usual; a hidden one shows the glow and pulse
-- layers through SetAlphaFromBoolean; nil (or a game without those
-- setters) leaves the icon as it was. wasField names the field holding
-- the last plain state, and f.lit follows it (false while the state is
-- hidden). Returns true when a plain state just turned on.
local function ApplyCondition(f, cfg, cond, wasField)
    if type(cond) == "nil" then return false end
    if IsSecret(cond) then
        Tracker.ShowHiddenLit(f, cfg, cond)
        f.lit = false
        return false
    end
    Tracker.ClearHiddenLit(f)
    local now = ApplyTrigger(f, cfg, cond and true or false, f[wasField])
    f[wasField] = cond and true or false
    f.lit = f[wasField]
    return now
end

-- Corner text pieces, kept in one table per text and reused every tick:
-- t.n pieces, t.fmt[i] the format a piece is shown with and t.val[i] its
-- value (plain or hidden). There are at most two pieces (stacks, time).
local function NewParts() return { n = 0, fmt = {}, val = {} } end

-- Adds a piece of corner text.
local function AddText(t, fmt, value)
    local n = t.n + 1
    t.n, t.fmt[n], t.val[n] = n, fmt, value
end

-- Shows the pieces of t on the font string fs (hidden when there are
-- none). All-plain text is joined and set directly; text with hidden
-- values goes through SetFormattedText, which accepts them.
local function SetPartsText(fs, t)
    local n = t.n
    if n == 0 then
        if fs then fs:Hide() end
        return
    end
    local v1, v2 = t.val[1], t.val[2]
    if not IsSecret(v1) and (n < 2 or not IsSecret(v2)) then
        fs:SetText(n < 2 and tostring(v1) or (tostring(v1) .. " " .. tostring(v2)))
        fs:Show()
        return
    end
    local fmt = n < 2 and t.fmt[1] or (t.fmt[1] .. " " .. t.fmt[2])
    local ok
    if n < 2 then ok = pcall(fs.SetFormattedText, fs, fmt, v1) else ok = pcall(fs.SetFormattedText, fs, fmt, v1, v2) end
    if ok then fs:Show() else fs:Hide() end
end

-- Shows an icon's corner text (parts) and its own stack text
-- (stackParts), or hides them.
-- Step curves for hidden seconds, one per "numbers under" value: 0 at no
-- time left, 1 from a twentieth of a second, and 0 again from under
-- seconds on (under 0: no upper limit). Made once each.
local hiddenTimeCurves = {}
local function HiddenTimeCurve(under)
    local c = hiddenTimeCurves[under]
    if c == nil then
        c = false
        local util = C_CurveUtil
        if util and type(util.CreateCurve) == "function" and Enum and Enum.LuaCurveType then
            local ok, made = pcall(function()
                local curve = util.CreateCurve()
                curve:SetType(Enum.LuaCurveType.Step)
                curve:AddPoint(0, 0)
                curve:AddPoint(0.05, 1)
                if under > 0 then curve:AddPoint(under, 0) end
                return curve
            end)
            if ok and made then c = made end
        end
        hiddenTimeCurves[under] = c
    end
    return c or nil
end

-- Returns the alpha for a hidden-seconds number from the game's duration
-- object (a hidden value the text's SetAlpha accepts), or nil when the
-- game gives no way.
function Tracker.HiddenTimeAlpha(obj, under)
    if obj == nil or type(obj.EvaluateRemainingDuration) ~= "function" then return nil end
    local curve = HiddenTimeCurve(under)
    if not curve then return nil end
    local ok, v = pcall(obj.EvaluateRemainingDuration, obj, curve)
    if ok and type(v) ~= "nil" then return v end
    return nil
end

local function ShowCornerText(f, cfg, parts, stackParts)
    if parts.n > 0 then
        SetPartsText(EnsureOverlayText(f, cfg), parts)
    elseif f.overlayText then
        f.overlayText:Hide()
    end
    if stackParts.n > 0 then
        local beside = parts.n > 0 and TextStyle(cfg, "stack") == TextStyle(cfg, "time") and f.overlayText or nil
        SetPartsText(EnsureStackText(f, cfg, beside), stackParts)
    elseif f.stackText then
        f.stackText:Hide()
    end
end

-- Returns the text the game shows for a hidden stack count: empty below 2
-- (C_UnitAuras.GetAuraApplicationDisplayCount), or the count itself when
-- the game cannot say.
local function HiddenStackText(aura)
    local fn = C_UnitAuras and C_UnitAuras.GetAuraApplicationDisplayCount
    if type(fn) == "function" and aura.unit and aura.instance then
        local ok, text = pcall(fn, aura.unit, aura.instance, 2)
        if ok and type(text) ~= "nil" then return text end
    end
    return aura.stacksHidden
end

-- Returns the icon's scratch tables for this tick, made once per icon.
local function Scratch(f)
    local sc = f.scratch
    if not sc then
        sc = { st = {}, cd = {}, aura = {}, parts = NewParts(), stackParts = NewParts(), hiddenAlpha = {} }
        f.scratch = sc
    end
    return sc
end

-- Reads what an entry tracks for this tick, into the icon's scratch
-- table. Returns a table:
--   known       whether the icon shows at all (a known spell, an equipped
--               trinket; buffs and items always count as known)
--   cd          cooldown table (see ReadCooldown), empty for buffs
--   swipeSpell  the spell whose duration object may feed the swipe
--   aura        aura table (see ReadAura)
--   count       plain item count, or nil
--   usable      plain true or false for items and trinkets, else nil
-- An item with none left counts as not ready.
local function ReadEntry(f, cfg)
    local kind = cfg.kind or "SPELL"
    local sc = Scratch(f)
    local st = Wipe(sc.st)
    st.known = true
    st.cd = Wipe(sc.cd)
    st.aura = Wipe(sc.aura)
    st.aura.present = false
    if kind == "BUFF" then
        local id = (cfg.spellID and cfg.spellID ~= 0) and cfg.spellID or nil
        if Tracker.BuffStatus(cfg) == "CDM" then
            ReadCDMAura(cfg, st.aura)
        else
            ReadAura(id, cfg.auraUnit, cfg.auraName, st.aura)
        end
        if st.aura.icon and not id and seenIcons[cfg] ~= st.aura.icon then
            seenIcons[cfg] = st.aura.icon
            ApplyItemIcon(f, cfg)
        end
    elseif kind == "ITEM" then
        ReadItemCooldown(cfg.itemID, st.cd)
        st.count = ItemCount(cfg.itemID)
        st.usable = ItemUsable(cfg.itemID)
        if st.count == 0 then st.cd.ready, st.cd.readyHidden = false, nil end
    elseif kind == "TRINKET" then
        local id = SlotItemID(cfg.slot)
        st.known = id ~= nil
        if id ~= f.slotItemID then
            f.slotItemID = id
            ApplyItemIcon(f, cfg)
        end
        ReadSlotCooldown(cfg.slot, st.cd)
        st.usable = id and ItemUsable(id) or nil
    else
        st.known = IsSpellKnownSafe(cfg.spellID)
        st.countText, st.charges = ReadSpellCount(cfg.spellID)
        ReadCooldown(cfg.spellID, st.cd)
        if cfg.needUsable then st.usable = SpellUsable(cfg.spellID) end
        st.swipeSpell = cfg.spellID
        ReadAura(cfg.spellID, nil, nil, st.aura)
    end
    return st
end
Tracker._ReadEntry = ReadEntry

-- Updates one icon for the current tick: visibility, cooldown swipe,
-- trigger (with glow and bounce), corner text and the bounce
-- animation. Values hidden by the game are shown and compared only
-- through the game's own functions (see "Hidden values"). The icon's
-- scratch tables are reused, so a tick makes no new tables.
local function UpdateItem(f)
    local cfg = f.itemCfg
    if not cfg then return end
    local kind = cfg.kind or "SPELL"

    local st = ReadEntry(f, cfg)
    local cd, aura = st.cd, st.aura
    local known = Tracker.testMode or st.known
    local ready = cd.ready
    if type(ready) == "nil" then ready = cd.readyHidden end
    local buffed = aura.present
    -- "Wait until usable" (spells): a spell the game says cannot be cast
    -- now (not enough Fury, say) does not count as ready. A hidden answer
    -- cannot be combined with the cooldown here, so it fades the icon's
    -- body instead (out with "Hide while on cooldown", dim without).
    local usableBy, unusable
    if kind == "SPELL" and cfg.needUsable then
        if IsSecret(st.usable) then usableBy = st.usable
        elseif st.usable == false then ready, unusable = false, true end
    end
    if Tracker.testMode then ready, buffed, usableBy, unusable = true, true, nil, nil end
    -- In combat, while the global cooldown runs, the game often answers
    -- only with a hidden true or false. Left alone, every icon on its real
    -- cooldown would then keep its place, faded out, and the row would
    -- spread out and close up again with each button press (seen with
    -- NyxlePerfect, December 16). So a spell known to be on cooldown a
    -- moment ago (Tracker.KNOWN_HOLD seconds) counts as still on cooldown
    -- while the answer is hidden. Only that one way: a spell known ready
    -- keeps the hidden answer, so a spell just cast fades out at once. A
    -- spell coming off cooldown during the global cooldown shows when the
    -- global cooldown ends, up to about a second late.
    -- At the start of a global cooldown the game can, for one read, say a
    -- ready spell is on cooldown (every icon blinked out for 0.1 seconds,
    -- NyxlePerfect, December 16). So a ready spell said to be on cooldown
    -- without plain numbers (cd.start unset: isActive, isOnGCD or the
    -- duration object decided) must read so twice in a row; the first
    -- read keeps it ready.
    if kind ~= "BUFF" and not Tracker.testMode then
        local now0 = GetTime()
        if IsSecret(ready) then
            f.falseOnce = nil
            if f.knownReady == false and f.knownAt and now0 - f.knownAt <= Tracker.KNOWN_HOLD then ready = false end
        elseif type(ready) == "boolean" then
            if ready == false and cd.start == nil and f.knownReady == true and not f.falseOnce then
                f.falseOnce = true
                ready = true
            else
                f.falseOnce = nil
                f.knownReady, f.knownAt = ready, now0
            end
        end
    end

    -- Showing. An icon that is not known is hidden. With "Hide while on
    -- cooldown" it shows only while ready (a buff: only while it is up);
    -- when that is a hidden true or false, the icon's opacity follows it
    -- through SetAlphaFromBoolean and keeps its place on the bar. Every
    -- icon shows while its bar is unlocked, so the bar can be dragged.
    local show = known and true or false
    local hideBy
    if show and cfg.hideOnCooldown then
        local wanted
        if kind == "BUFF" then wanted = buffed else wanted = ready end
        if IsSecret(wanted) then hideBy = wanted
        elseif wanted == false then show = false end
    end
    local unlockedForEditing = f.bar and f.bar.config and f.bar.config.locked == false
    if unlockedForEditing then show, hideBy = true, nil end
    f:SetShown(show)
    f.layoutHidden = not show
    if type(hideBy) ~= "nil" and CallIf(f, "SetAlphaFromBoolean", hideBy, 1, 0) then
        f.alphaHidden = true
    elseif f.alphaHidden then
        f:SetAlpha(1)
        f.alphaHidden = false
    end
    -- The body's opacity for "Wait until usable".
    if unlockedForEditing then usableBy, unusable = nil, nil end
    local unusableTo = tonumber(cfg.unusableAlpha) or Tracker.UNUSABLE_ALPHA -- the designed HUDs stay easier to see
    local dimTo = cfg.hideOnCooldown and 0 or unusableTo
    if type(usableBy) ~= "nil" and CallIf(f.body, "SetAlphaFromBoolean", usableBy, 1, dimTo) then
        f.bodyFaded = true
    elseif unusable then
        f.body:SetAlpha(unusableTo)
        f.bodyFaded = true
    elseif f.bodyFaded then
        f.body:SetAlpha(1)
        f.bodyFaded = false
    end
    if not known or not show then
        -- A hidden icon forgets that it was active, so it bounces when it
        -- shows again active.
        f.wasReady, f.wasBuffed, f.lit = false, false, false
        return
    end

    -- Items and trinkets that cannot be used now (none left, or the game
    -- says no) are drawn without color.
    if kind == "ITEM" or kind == "TRINKET" then
        local dim = st.usable == false or st.count == 0
        if dim ~= f.desaturated then
            CallIf(f.icon, "SetDesaturated", dim)
            f.desaturated = dim
        end
    end

    -- "Gray while on cooldown" (spells): drawn in gray while not ready
    -- (on cooldown, or not usable with Wait until usable). When the game
    -- hides the answer, the last plain one is used (f.knownReady).
    -- The game often hides whether a spell is ready, also out of combat
    -- (seen in game, December 22, 2026: no gray at all). Then a gray copy
    -- of the icon over it follows the hidden answer (SetAlphaFromBoolean).
    if kind == "SPELL" then
        local grey, greyBy = false, nil
        -- In color while its own cast or channel plays on it.
        if cfg.greyOnCooldown and not f.castLive and not Tracker.testMode and not unlockedForEditing then
            if unusable == true then
                grey = true
            elseif IsSecret(ready) then
                greyBy = ready
            else
                grey = ready == false
            end
        end
        if grey ~= (f.desaturated or false) then
            CallIf(f.icon, "SetDesaturated", grey)
            f.desaturated = grey
        end
        if greyBy ~= nil and Tracker.ShowGreyCopy(f, greyBy) then
            f.greyCopyOn = true
        elseif f.greyCopyOn then
            f.greyCopyOn = false
            if f.greyIcon then f.greyIcon:Hide() end
        end
    end

    local now = GetTime()
    if kind ~= "BUFF" then UpdateSwipe(f, st.swipeSpell, cd) end

    local triggeredNow = false
    if cfg.trigger == "COOLDOWN_READY" then
        triggeredNow = ApplyCondition(f, cfg, ready, "wasReady")
    elseif cfg.trigger == "BUFF_ACTIVE" then
        triggeredNow = ApplyCondition(f, cfg, buffed, "wasBuffed")
    elseif cfg.trigger == "ALWAYS_KNOWN" then
        -- Always shown while known; never glows or bounces.
        f.lit = false
    end
    -- OVERLAY_GLOW follows the game's proc glow events (see Tracker.Init)
    -- and is not polled.

    if triggeredNow and cfg.bounce then Tracker.StartBounce(f) end
    -- "Keeps animation while active": another bounce starts a short pause
    -- after the last one ends, for as long as the plain state is active.
    if cfg.bounce and cfg.bounceWhen == "LOOP" and f.lit and not IsBouncing(f, now)
        and (f.nextLoopBounce == nil or now >= f.nextLoopBounce) then
        Tracker.StartBounce(f)
    end

    -- Corner text: stack count (or item count) and
    -- seconds left. A stack count styled unlike the time goes on its own
    -- text.
    local sc = f.scratch
    local ownStack = cfg.showStacks and StackHasOwnText(cfg)
    local parts, stackParts = sc.parts, sc.stackParts
    parts.n, stackParts.n = 0, 0
    local stackTo = ownStack and stackParts or parts
    if cfg.showStacks then
        if kind == "ITEM" then
            if type(st.count) ~= "nil" then AddText(stackTo, "%s", st.count) end
        elseif type(st.countText) ~= "nil" then
            -- A spell's charges or cast count, as its action button shows it.
            AddText(stackTo, "%s", st.countText)
        elseif aura.stacks and aura.stacks > 1 then
            AddText(stackTo, "%s", aura.stacks)
        elseif type(aura.stacksText) ~= "nil" then
            -- The Cooldown Manager's own stack text, which is empty for one
            -- stack and may be hidden.
            AddText(stackTo, "%s", aura.stacksText)
        elseif type(aura.stacksHidden) ~= "nil" then
            AddText(stackTo, "%s", HiddenStackText(aura))
        end
        -- Test values show a sample count when there is none.
        if Tracker.testMode and stackTo.n == 0 then AddText(stackTo, "%s", 3) end
    end
    -- With Time on, the icon's own seconds replace the game's cooldown
    -- numbers (which ignore the icon's size: too big on small icons).
    -- Other addons' cooldown text (ElvUI, OmniCC) skips a cooldown with
    -- noCooldownCount set, the shared opt-out.
    local wantGameNumbers = not cfg.showDuration
    if f.gameNumbersOn ~= wantGameNumbers then
        if f.gameNumbersOn ~= nil or not wantGameNumbers then CallIf(f.cooldown, "SetHideCountdownNumbers", not wantGameNumbers) end
        f.cooldown.noCooldownCount = (not wantGameNumbers) or nil
        if f.cooldown.timer and f.cooldown.timer.Hide and not wantGameNumbers then pcall(f.cooldown.timer.Hide, f.cooldown.timer) end
        f.gameNumbersOn = wantGameNumbers
    end
    if cfg.showDuration then
        local remain, remainHidden
        if cfg.trigger == "BUFF_ACTIVE" or kind == "BUFF" then remain, remainHidden = aura.remain, aura.remainHidden
        else remain, remainHidden = cd.remain, cd.remainHidden end
        -- "Numbers under": only the swipe until this few seconds are left.
        -- When the game hides the time, the last plain answer decides.
        local under = cfg.timeUnder or 0
        if under > 0 and not Tracker.testMode then
            if type(remain) == "number" then f.timeOver = remain > under
            elseif type(remainHidden) == "nil" then f.timeOver = nil end
        else
            f.timeOver = nil
        end
        local text = FormatDuration(remain)
        -- Hidden seconds (in combat): the game's own curve shows the number
        -- only under timeUnder seconds, and never at 0, so the last plain
        -- answer no longer decides.
        local hiddenFade
        if not text and type(remainHidden) ~= "nil" and parts.n == 0 then
            local obj = (cfg.trigger == "BUFF_ACTIVE" or kind == "BUFF") and aura.durationObject or cd.durationObject
            hiddenFade = Tracker.HiddenTimeAlpha(obj, under)
            if type(hiddenFade) ~= "nil" then f.timeOver = nil end
        end
        if f.timeOver then
            -- more than timeUnder seconds left: no number yet
        elseif text then AddText(parts, "%s", text)
        elseif type(remainHidden) ~= "nil" then AddText(parts, "%.0f", remainHidden)
        elseif Tracker.testMode then AddText(parts, "%s", "12") end
        f.hiddenTimeFade = hiddenFade
    else
        f.hiddenTimeFade = nil
    end
    ShowCornerText(f, cfg, parts, stackParts)
    if f.overlayText then
        if type(f.hiddenTimeFade) ~= "nil" then
            pcall(f.overlayText.SetAlpha, f.overlayText, f.hiddenTimeFade)
            f.overlayFaded = true
        elseif f.overlayFaded then
            f.overlayText:SetAlpha(1)
            f.overlayFaded = nil
        end
    end

    -- Regular bounce: pulses the icon's size until bounceUntil, then puts
    -- the base size back.
    if f.bounceUntil and f.bounceUntil > now then
        local left = f.bounceUntil - now
        local pulse = math.abs(math.sin(left * math.pi / (BOUNCE_DURATION / 2)))
        SetGrownSize(f, 0.18 * pulse)
    elseif f.bounceUntil then
        SetGrownSize(f, 0)
        f.bounceUntil = nil
    end
end

--------------------------------------------------------------------------
-- Live preview
-- One icon drawn like a bar's icon from an entry's settings and its bar's
-- shape and size, with sample numbers, for the drawer in the tab. It is
-- not part of any bar and the poll loop never touches it; TickPreview
-- runs the bounce from the preview's own OnUpdate.
--------------------------------------------------------------------------

local PREVIEW_MAX_SIZE = 56
local PREVIEW_STACKS, PREVIEW_TIME_READY, PREVIEW_TIME_COOLDOWN = 3, "12", "25"
Tracker.PREVIEW_MAX_SIZE = PREVIEW_MAX_SIZE

-- Creates the preview icon on parent.
function Tracker.CreatePreviewIcon(parent)
    local f = NewItemFrame(parent)
    f.isPreview = true
    f.bar = { config = {} }
    return f
end

-- Shows an entry on the preview icon. barCfg gives the shape and size
-- (at most PREVIEW_MAX_SIZE); state is "READY" (active: glow, stacks and
-- time as when it is up) or "COOLDOWN" (on cooldown: swipe, no glow, and
-- faded when "Hide while on cooldown" would hide it on the bar), or
-- "PROC" (ready, with its Proc glow).
function Tracker.ShowPreview(f, itemCfg, barCfg, state)
    f.itemCfg = itemCfg
    f.bar.config = barCfg
    local pw, ph = IconDims(barCfg)
    local fit = math.min(1, PREVIEW_MAX_SIZE / math.max(pw, ph))
    local size, height = pw * fit, ph * fit
    f.look = Tracker.ItemLook(itemCfg, barCfg)
    if f.look.iconShape == "ROUND" then size = math.min(size, height); height = size end
    if f.baseSize ~= size or f.baseHeight ~= height then
        f.baseSize, f.baseHeight = size, height
        SetItemSize(f, size, height)
        if f.extraBounce then f.extraBounce.size = nil end
    end
    ApplyItemShape(f, f.look.iconShape == "ROUND")
    Tracker.ApplyItemStyle(f, f.look)
    ApplyItemIcon(f, itemCfg)
    local ready = state ~= "COOLDOWN"
    if state == "PROC" and itemCfg.procGlow then
        Tracker.ShowProcGlow(f, itemCfg)
    elseif ready and itemCfg.glow then
        Tracker.ShowReadyGlow(f, itemCfg)
    else
        Tracker.HideGlow(f)
    end
    if f.glowing then SizeGlow(f.glow, size, height) end
    f.lit = ready
    if ready then
        pcall(f.cooldown.SetCooldown, f.cooldown, 0, 0)
    else
        pcall(f.cooldown.SetCooldown, f.cooldown, GetTime() - 5, 30)
    end
    f.hiddenOnBar = not ready and itemCfg.hideOnCooldown == true
    f:SetAlpha(f.hiddenOnBar and 0.25 or 1)
    local grey = not ready and itemCfg.greyOnCooldown == true
    CallIf(f.icon, "SetDesaturated", grey)
    f.desaturated = grey
    if not itemCfg.castAnim or (itemCfg.kind or "SPELL") ~= "SPELL" then Tracker.ClearCastAnims(f) end
    f:Show()

    local sc = Scratch(f)
    local parts, stackParts = sc.parts, sc.stackParts
    parts.n, stackParts.n = 0, 0
    local ownStack = itemCfg.showStacks and StackHasOwnText(itemCfg)
    if itemCfg.showStacks then AddText(ownStack and stackParts or parts, "%s", PREVIEW_STACKS) end
    if itemCfg.showDuration then AddText(parts, "%s", ready and PREVIEW_TIME_READY or PREVIEW_TIME_COOLDOWN) end
    ShowCornerText(f, itemCfg, parts, stackParts)
end

-- Plays one bounce on the preview icon, in the entry's style.
function Tracker.PlayPreviewBounce(f)
    if f.itemCfg and f.itemCfg.bounce then Tracker.StartBounce(f) end
end

-- Plays a sample cast on the preview icon: the fill, then the burst
-- (TickPreview ends it).
function Tracker.PlayPreviewCast(f)
    local cfg = f.itemCfg
    if not (cfg and cfg.castAnim) then return end
    if Tracker.StartCastAnim(f, "CAST", cfg.spellID, Tracker.PREVIEW_CAST_SECONDS, 0) then
        f.previewCastEnd = GetTime() + Tracker.PREVIEW_CAST_SECONDS
    end
end

-- Runs the preview's bounce: the Regular size pulse, and another bounce
-- after a short pause while "Keeps animation while active" is on and the
-- preview shows the icon active.
function Tracker.TickPreview(f, now)
    local cfg = f.itemCfg
    if not cfg then return end
    if f.previewCastEnd and now >= f.previewCastEnd then
        f.previewCastEnd = nil
        Tracker.EndCastAnim(f, "CAST", false)
    end
    if cfg.bounce and cfg.bounceWhen == "LOOP" and f.lit and not IsBouncing(f, now)
        and (f.nextLoopBounce == nil or now >= f.nextLoopBounce) then
        Tracker.StartBounce(f)
    end
    if f.bounceUntil and f.bounceUntil > now then
        local left = f.bounceUntil - now
        SetGrownSize(f, 0.18 * math.abs(math.sin(left * math.pi / (BOUNCE_DURATION / 2))))
    elseif f.bounceUntil then
        SetGrownSize(f, 0)
        f.bounceUntil = nil
    end
end

-- Returns a number naming which of a bar's icons take a place (one bit
-- per icon), so a change can be spotted without building a string.
local function LayoutKey(bar)
    local closeGaps = bar.config.closeGaps ~= false
    local key, bit = 0, 1
    for _, f in ipairs(bar.itemFrames) do
        if not (closeGaps and f.layoutHidden) then key = key + bit end
        bit = bit * 2
    end
    return key
end

-- Lays a bar's icons out again when the set of icons that take a place
-- changed since the last layout.
local function RelayoutIfChanged(bar)
    if LayoutKey(bar) ~= bar.layoutKey then LayoutItems(bar, true) end
end

-- Buff entries saved before Show in (December 16, 2026) name a spell or an
-- aura name, not the Cooldown Manager entry. Tracker.BuffStatus links such
-- an entry to its Cooldown Manager buff, but only when the entry's icon is
-- updated, which a turned-off tracker's never are. AdoptBuffEntries links
-- every buff entry of every tracker once the Cooldown Manager has loaded,
-- so Tracked Buffs shows each buff in its tracker at once. It runs again
-- after the spec changes (ResetCDMCache) and saves when it linked one.
Tracker.adoptPending = true
Tracker.ADOPT_SECONDS = 1

-- Returns how many entries it linked, or nil while the Cooldown Manager
-- has no buffs listed yet.
function Tracker.AdoptBuffEntries()
    if #Tracker.GetCDMBuffIDs() == 0 then return nil end
    Tracker.adoptPending = false
    local n = 0
    for _, bar in pairs(Tracker.bars) do
        for _, item in ipairs(bar.config.items or {}) do
            if item.kind == "BUFF" and not item.cdmID and ((item.spellID and item.spellID ~= 0) or item.auraName) then
                Tracker.BuffStatus(item)
                if item.cdmID then n = n + 1 end
            end
        end
    end
    if n > 0 then
        Tracker.SaveBarsToCharDB()
        if CD.OnTrackerChanged then pcall(CD.OnTrackerChanged) end
    end
    return n
end

-- Updates every bar's visibility and every icon, and lays bars out again
-- when icons were hidden or shown. Each icon updates inside pcall, so one
-- failing icon never stops the others. A bar that is turned off is only
-- kept hidden; its icons are not updated until it is turned back on.
local gameIconClock = 0
local adoptClock = 0
local function PollTick()
    local situation = Tracker.ReadSituation()
    local now = GetTime()
    if now - gameIconClock >= Tracker.GAME_ICON_SECONDS then
        gameIconClock = now
        pcall(Tracker.HideTrackedGameIcons)
    end
    if Tracker.adoptPending and now - adoptClock >= Tracker.ADOPT_SECONDS then
        adoptClock = now
        pcall(Tracker.AdoptBuffEntries)
    end
    for _, bar in pairs(Tracker.bars) do
        pcall(Tracker.UpdateBarVisibility, bar, situation)
        -- A tracker that doesn't load on this spec (or hero talents) is
        -- hidden everywhere and skips its icons' work.
        if bar.config.enabled ~= false and not bar.notLoaded then
            for _, f in ipairs(bar.itemFrames) do
                pcall(UpdateItem, f)
            end
            pcall(RelayoutIfChanged, bar)
        end
    end
end

-- Returns true when the game's lit spell is the entry's spell or what
-- it turns into right now (a talent or a proc can swap a spell for another).
function Tracker.IsSameSpell(entrySpell, litSpell)
    if not entrySpell then return false end
    if entrySpell == litSpell then return true end
    local fn = C_Spell and C_Spell.GetOverrideSpell
    if type(fn) == "function" then
        local ok, over = pcall(fn, entrySpell)
        if ok and not IsSecret(over) and over == litSpell then return true end
    end
    return false
end

--------------------------------------------------------------------------
-- Cast animations (December 23, 2026)
-- The effects the game's action buttons play while you cast: the fill
-- that sweeps across the icon, the burst when the cast lands, the red
-- flash when it is interrupted and the reticle while a ground-targeted
-- spell waits for a spot. They are the game's own templates
-- (ActionButtonCastingAnimFrameTemplate and its neighbors), drawn on the
-- icon's body and scaled from the 45-pixel action button to the icon.
-- The templates' scripts that call back into an action button are
-- replaced. The game hides casts of other units only, so the player's
-- own cast times and spell IDs are readable in combat; a spell the game
-- still hides plays nothing.
--------------------------------------------------------------------------

Tracker.CAST_BUTTON_SIZE = 45
Tracker.PREVIEW_CAST_SECONDS = 1.5
Tracker.CAST_EVENTS = {
    "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_SUCCEEDED",
    "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_DELAYED",
    "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_CHANNEL_UPDATE",
    "UNIT_SPELLCAST_EMPOWER_START", "UNIT_SPELLCAST_EMPOWER_STOP", "UNIT_SPELLCAST_EMPOWER_UPDATE",
    "UNIT_SPELLCAST_RETICLE_TARGET", "UNIT_SPELLCAST_RETICLE_CLEAR", "UNIT_SPELLCAST_SENT",
}

do
    -- Which kind of cast each start and change event is about.
    local START = {
        UNIT_SPELLCAST_START = "CAST", UNIT_SPELLCAST_CHANNEL_START = "CHANNEL", UNIT_SPELLCAST_EMPOWER_START = "EMPOWER",
    }
    local CHANGE = {
        UNIT_SPELLCAST_DELAYED = "CAST", UNIT_SPELLCAST_CHANNEL_UPDATE = "CHANNEL", UNIT_SPELLCAST_EMPOWER_UPDATE = "EMPOWER",
    }

    -- Makes a frame from one of the game's templates, or returns nil when
    -- this version of the game doesn't have it.
    local function FromTemplate(parent, template)
        if C_XMLUtil and type(C_XMLUtil.GetTemplateInfo) == "function" then
            local ok, info = pcall(C_XMLUtil.GetTemplateInfo, template)
            if ok and not info then return nil end
        end
        local ok, frame = pcall(CreateFrame, "Frame", nil, parent, template)
        return ok and frame or nil
    end

    -- Returns the icon's cast effect parts, creating them on first use, or
    -- nil when the game has no such templates.
    local function EnsureCastParts(f)
        if f.castParts ~= nil then return f.castParts or nil end
        f.castParts = false
        local body = f.body
        local level = f.cooldown:GetFrameLevel() + 1
        -- Two holders: one trims the fill and the flash to an icon that is
        -- not square, the other lets the reticle reach past the edge.
        local clip = CreateFrame("Frame", nil, body)
        clip:SetAllPoints(body)
        pcall(clip.SetFrameLevel, clip, level)
        local open = CreateFrame("Frame", nil, body)
        open:SetAllPoints(body)
        pcall(open.SetFrameLevel, open, level)

        local cast = FromTemplate(clip, "ActionButtonCastingAnimFrameTemplate")
        if not (cast and cast.Fill and cast.EndBurst and cast.Fill.CastingAnim) then
            if cast then pcall(cast.SetScript, cast, "OnHide", nil); cast:Hide() end
            return nil
        end
        -- The whole tracker hiding in the middle of a cast ends it too.
        cast:SetScript("OnHide", function() Tracker.DropCast(f) end)
        cast.EndBurst.FinishCastAnim:SetScript("OnFinished", function() Tracker.DropCast(f) end)
        cast:Hide()

        local flash = FromTemplate(clip, "ActionButtonInterruptTemplate")
        if flash then flash:SetAllPoints(clip); flash:Hide() end
        local reticle = FromTemplate(open, "ActionButtonTargetReticleFrameTemplate")
        if reticle then reticle:Hide() end
        f.castParts = { clip = clip, open = open, cast = cast, flash = flash, reticle = reticle, masks = {} }
        return f.castParts
    end
    Tracker._EnsureCastParts = EnsureCastParts

    -- Ends the fill and the burst on an icon at once and gives it its
    -- cooldown swipe back. The game runs OnHide only for a frame that was
    -- visible, so nothing here waits for it.
    function Tracker.DropCast(f)
        local p = f.castParts
        if not p or f.droppingCast then return end
        f.droppingCast = true
        local cast = p.cast
        pcall(cast.Fill.CastingAnim.Stop, cast.Fill.CastingAnim)
        pcall(cast.EndBurst.FinishCastAnim.Stop, cast.EndBurst.FinishCastAnim)
        cast.EndBurst:Hide()
        cast:Hide()
        f.castKind, f.castSpell, f.castLive = nil, nil, false
        CallIf(f.cooldown, "SetDrawSwipe", true)
        f.droppingCast = nil
    end

    -- Fits the effects to the icon's size and shape. On a round icon a
    -- circle trims them, and the square inner glow is left out.
    local function FitCastParts(f, p)
        local w = f.baseSize or 40
        local h = f.baseHeight or w
        local round = f.shape == "ROUND"
        if p.w == w and p.h == h and p.round == round then return end
        p.w, p.h, p.round = w, h, round
        CallIf(p.clip, "SetClipsChildren", w ~= h)
        p.cast:SetScale(math.max(w, h) / Tracker.CAST_BUTTON_SIZE)
        if p.flash then p.flash:SetScale(math.max(w, h) / Tracker.CAST_BUTTON_SIZE) end
        if p.reticle then p.reticle:SetScale(math.min(w, h) / Tracker.CAST_BUTTON_SIZE) end
        p.cast.Fill.InnerGlowTexture:SetShown(not round)
        local flash = p.flash
        local trimmed = {
            { p.cast.Fill, p.cast.Fill.CastFill },
            { p.cast.EndBurst, p.cast.EndBurst.GlowRing },
            { flash and flash.Base, flash and flash.Base and flash.Base.Base },
            { flash and flash.Highlight, flash and flash.Highlight and flash.Highlight.HighlightTexture },
        }
        for i = 1, 4 do
            local host, tex = trimmed[i][1], trimmed[i][2]
            local m = p.masks[i]
            if round and host and tex and not m and type(host.CreateMaskTexture) == "function" then
                local ok, made = pcall(host.CreateMaskTexture, host)
                if ok and made then
                    pcall(made.SetTexture, made, ROUND_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
                    made:SetAllPoints(p.clip)
                    m = made
                    p.masks[i] = m
                end
            end
            if m and round and not m.nyxOn then
                m.nyxOn = CallIf(tex, "AddMaskTexture", m) and true or false
            elseif m and m.nyxOn and not round then
                CallIf(tex, "RemoveMaskTexture", m)
                m.nyxOn = false
            end
        end
    end

    -- Hides the reticle on an icon.
    local function StopReticle(f)
        local p = f.castParts
        f.reticleSpell = nil
        if p and p.reticle then
            CallIf(p.reticle.HighlightAnim, "Stop")
            p.reticle:Hide()
        end
    end

    -- Starts the fill on an icon: kind is CAST, CHANNEL or EMPOWER, length
    -- the cast's seconds and elapsed how many of them are already gone.
    function Tracker.StartCastAnim(f, kind, spellID, length, elapsed)
        if type(length) ~= "number" or length <= 0 then return false end
        -- Animations don't run on a hidden icon, so it plays none.
        if not f:IsVisible() then return false end
        local p = EnsureCastParts(f)
        if not p then return false end
        FitCastParts(f, p)
        StopReticle(f)
        if p.flash then p.flash:Hide() end
        local cast = p.cast
        local fill, burst = cast.Fill, cast.EndBurst
        fill.CastingAnim:Stop()
        burst.FinishCastAnim:Stop()
        burst:Hide()
        fill.CastFill:ClearAllPoints()
        cast:SetupAnimAtlases(kind == "CHANNEL")
        fill.CastingAnim.CastFillTranslation:SetDuration(length)
        cast:Show()
        fill.CastingAnim:Play(false, math.max(0, math.min(length, elapsed or 0)))
        f.castKind, f.castSpell, f.castLive = kind, spellID, true
        -- The cooldown swipe steps aside for the fill, as on action bars.
        CallIf(f.cooldown, "SetDrawSwipe", false)
        return true
    end

    -- Ends the fill of a cast of this kind: with the burst when the cast
    -- landed, at once when cut is true.
    function Tracker.EndCastAnim(f, kind, cut)
        StopReticle(f)
        local p = f.castParts
        if not p or f.castKind ~= kind then return end
        f.castKind = nil
        local cast = p.cast
        if cut then
            Tracker.DropCast(f)
        elseif cast.Fill.CastingAnim:IsPlaying() then
            cast.Fill.CastingAnim:Stop()
            cast.EndBurst:Show()
            cast.EndBurst.FinishCastAnim:Play()
        end
    end

    -- Plays the red interrupt flash on an icon.
    function Tracker.FlashInterrupt(f)
        local p = EnsureCastParts(f)
        if not p then return end
        FitCastParts(f, p)
        StopReticle(f)
        Tracker.DropCast(f)
        if p.flash then
            p.flash:Hide()
            if f:IsVisible() then p.flash:Show() end
        end
    end

    -- Shows the reticle on an icon while its spell waits for a spot.
    function Tracker.ShowReticle(f, spellID)
        local p = EnsureCastParts(f)
        if not (p and p.reticle) then return end
        FitCastParts(f, p)
        if p.flash then p.flash:Hide() end
        p.reticle:Show()
        CallIf(p.reticle.HighlightAnim, "Play")
        f.reticleSpell = spellID
    end

    -- Takes every cast effect off an icon.
    function Tracker.ClearCastAnims(f)
        f.previewCastEnd = nil
        local p = f.castParts
        if not p then return end
        StopReticle(f)
        Tracker.DropCast(f)
        if p.flash then p.flash:Hide() end
    end

    -- Returns true when a cast of spellID belongs to an entry's spell: the
    -- same spell, what it turns into, or what it was before a talent or
    -- a proc changed it.
    function Tracker.IsCastOf(entrySpell, spellID)
        if Tracker.IsSameSpell(entrySpell, spellID) then return true end
        if not entrySpell then return false end
        local fn = C_Spell and C_Spell.GetBaseSpell or FindBaseSpellByID
        if type(fn) ~= "function" then return false end
        local ok, base = pcall(fn, spellID)
        return ok and not IsSecret(base) and base == entrySpell
    end

    -- Returns the current cast's length and how much of it is gone, in
    -- seconds. When the game hides the times: the spell's own cast time.
    local function CastTimes(kind, spellID)
        local read = kind == "CAST" and UnitCastingInfo or UnitChannelInfo
        if type(read) == "function" then
            local ok, _, _, _, s, e = pcall(read, "player")
            if ok and not IsSecret(s) and not IsSecret(e) and type(s) == "number" and type(e) == "number" and e > s then
                return (e - s) / 1000, math.max(0, GetTime() - s / 1000)
            end
        end
        if kind == "CAST" and C_Spell and type(C_Spell.GetSpellInfo) == "function" then
            local ok, info = pcall(C_Spell.GetSpellInfo, spellID)
            local ms = ok and type(info) == "table" and info.castTime
            if ms and not IsSecret(ms) and type(ms) == "number" and ms > 0 then return ms / 1000, 0 end
        end
        return nil
    end

    -- Plays one cast event on one icon.
    local function CastEventOn(f, event, spellID, complete, length, elapsed)
        local kind = START[event]
        if kind then
            Tracker.StartCastAnim(f, kind, spellID, length, elapsed)
        elseif CHANGE[event] then
            if f.castKind == CHANGE[event] then Tracker.StartCastAnim(f, f.castKind, spellID, length, elapsed) end
        elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
            Tracker.EndCastAnim(f, "CAST", false)
        elseif event == "UNIT_SPELLCAST_STOP" then
            Tracker.EndCastAnim(f, "CAST", true)
        elseif event == "UNIT_SPELLCAST_CHANNEL_STOP" then
            Tracker.EndCastAnim(f, "CHANNEL", false)
        elseif event == "UNIT_SPELLCAST_EMPOWER_STOP" then
            -- Let go before the first stage: the game's buttons flash too.
            if IsSecret(complete) or complete then
                Tracker.EndCastAnim(f, "EMPOWER", false)
            else
                Tracker.FlashInterrupt(f)
            end
        elseif event == "UNIT_SPELLCAST_INTERRUPTED" then
            Tracker.FlashInterrupt(f)
        elseif event == "UNIT_SPELLCAST_RETICLE_TARGET" then
            Tracker.ShowReticle(f, spellID)
        else
            StopReticle(f)
        end
    end

    -- Sends a player cast event to every icon with cast animations on that
    -- tracks the spell. An icon already playing a cast follows that cast's
    -- spell ID, since what a spell turns into can change in the middle.
    function Tracker.OnCastEvent(_, event, unit, _guid, spellID, complete)
        if IsSecret(unit) or unit ~= "player" then return end
        -- UNIT_SPELLCAST_SENT has the target's name before the cast's ID.
        if event == "UNIT_SPELLCAST_SENT" then spellID = complete end
        if IsSecret(spellID) or type(spellID) ~= "number" then return end
        local kind = START[event] or CHANGE[event]
        local length, elapsed
        if kind then
            length, elapsed = CastTimes(kind, spellID)
            if not length then return end
        end
        for _, bar in pairs(Tracker.bars) do
            if bar.config.enabled ~= false and not bar.notLoaded then
                for _, f in ipairs(bar.itemFrames) do
                    local cfg = f.itemCfg
                    if cfg and cfg.castAnim and (cfg.kind or "SPELL") == "SPELL"
                        and (f.castSpell == spellID or f.reticleSpell == spellID or Tracker.IsCastOf(cfg.spellID, spellID)) then
                        pcall(CastEventOn, f, event, spellID, complete, length, elapsed)
                    end
                end
            end
        end
    end
end

-- Runs the game's proc glow events for the OVERLAY_GLOW trigger: SHOW
-- makes the matching icons active (glow and bounce); HIDE stops the glow.
local function OnOverlayEvent(_, event, spellID)
    if spellID == nil or IsSecret(spellID) then return end
    for _, bar in pairs(Tracker.bars) do
        for _, f in ipairs(bar.itemFrames) do
            local cfg = f.itemCfg
            if cfg and cfg.trigger == "OVERLAY_GLOW" and (cfg.kind or "SPELL") == "SPELL" and cfg.spellID == spellID then
                if event == "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW" then
                    if cfg.procGlow then Tracker.ShowProcGlow(f, cfg)
                    elseif cfg.glow then Tracker.ShowReadyGlow(f, cfg) end
                    if cfg.bounce then Tracker.StartBounce(f) end
                    f.lit = true
                else
                    Tracker.HideGlow(f)
                    f.lit = false
                end
            elseif cfg and cfg.procGlow and (cfg.kind or "SPELL") == "SPELL" and Tracker.IsSameSpell(cfg.spellID, spellID) then
                -- The Proc glow, in the Ready glow's place.
                if event == "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW" then
                    if not f.procLit then
                        -- Lets go of a glow that followed a hidden answer,
                        -- so nothing hides the Proc glow with it.
                        Tracker.HideGlow(f)
                        f.glowHidden, f.nyxGlowHidden = false, false
                        if cfg.bounce then Tracker.StartBounce(f) end
                    end
                    f.procLit = true
                    Tracker.ShowProcGlow(f, cfg)
                elseif f.procLit then
                    f.procLit = false
                    Tracker.HideGlow(f)
                    -- The next check brings back a Ready glow the game hides.
                    if cfg.glow and f.lit then Tracker.ShowReadyGlow(f, cfg) end
                end
            end
        end
    end
end

-- Follows combat, mounting, zone, group and housing changes, and shows or
-- hides the bars at once. The poll loop checks again every tick, so a
-- missed event is caught a moment later.
local STATE_EVENTS = {
    "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_MOUNT_DISPLAY_CHANGED",
    "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "GROUP_ROSTER_UPDATE",
    "HOUSE_PLOT_ENTERED", "HOUSE_PLOT_EXITED",
}
Tracker.STATE_EVENTS = STATE_EVENTS

local function OnStateEvent(_, event)
    if event == "PLAYER_REGEN_DISABLED" then
        Tracker.inCombat = true
    elseif event == "PLAYER_REGEN_ENABLED" then
        Tracker.inCombat = false
    end
    Tracker.UpdateAllBarVisibility()
end

-- Starts the poll loop, listens for proc glow events and situation
-- changes, and follows Edit Mode layout changes. Runs once, when the tool
-- is on.
function Tracker.Init()
    if Tracker.pollFrame then return end
    local accum = 0
    local pollFrame = CreateFrame("Frame")
    pollFrame:SetScript("OnUpdate", function(_, elapsed)
        accum = accum + elapsed
        if accum < POLL_INTERVAL then return end
        accum = 0
        PollTick()
    end)
    Tracker.pollFrame = pollFrame

    local overlayFrame = CreateFrame("Frame")
    pcall(overlayFrame.RegisterEvent, overlayFrame, "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW")
    pcall(overlayFrame.RegisterEvent, overlayFrame, "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE")
    overlayFrame:SetScript("OnEvent", OnOverlayEvent)
    Tracker.overlayFrame = overlayFrame

    -- The player's casts, for icons with cast animations on.
    local castFrame = CreateFrame("Frame")
    for _, event in ipairs(Tracker.CAST_EVENTS) do
        if not CallIf(castFrame, "RegisterUnitEvent", event, "player") then
            pcall(castFrame.RegisterEvent, castFrame, event)
        end
    end
    castFrame:SetScript("OnEvent", Tracker.OnCastEvent)
    Tracker.castFrame = castFrame

    Tracker.inCombat = Ask(InCombatLockdown) == true
    local stateFrame = CreateFrame("Frame")
    for _, event in ipairs(STATE_EVENTS) do
        pcall(stateFrame.RegisterEvent, stateFrame, event)
    end
    stateFrame:SetScript("OnEvent", OnStateEvent)
    Tracker.stateFrame = stateFrame

    -- Out of combat, auras that appear on the player or the target are
    -- remembered for the buff picker (CD.OnUnitAura).
    local auraFrame = CreateFrame("Frame")
    if not CallIf(auraFrame, "RegisterUnitEvent", "UNIT_AURA", "player", "target") then
        pcall(auraFrame.RegisterEvent, auraFrame, "UNIT_AURA")
    end
    pcall(auraFrame.RegisterEvent, auraFrame, "PLAYER_TARGET_CHANGED")
    auraFrame:SetScript("OnEvent", function(_, event, unit, info)
        if not CD.OnUnitAura then return end
        if event == "PLAYER_TARGET_CHANGED" then
            pcall(CD.OnUnitAura, "target", nil)
        else
            pcall(CD.OnUnitAura, unit, info)
        end
    end)
    Tracker.auraFrame = auraFrame

    -- When the player switches Edit Mode layout (including at login),
    -- every bar moves to that layout's saved position, or its classic
    -- position when the layout has none.
    LEMCall("RegisterCallback", "layout", function()
        for id in pairs(Tracker.bars) do
            Tracker.ApplyBarPosition(id)
        end
        NotifyChanged()
    end)
    -- Bars show while Edit Mode is open, whatever their conditions.
    LEMCall("RegisterCallback", "enter", function() Tracker.UpdateAllBarVisibility() end)
    LEMCall("RegisterCallback", "exit", function() Tracker.UpdateAllBarVisibility() end)
end

-- Internal functions exposed for tests.
Tracker._UpdateItem = UpdateItem
Tracker._PollTick = PollTick
Tracker._OnStateEvent = OnStateEvent
Tracker._IsBouncing = IsBouncing
Tracker._OnOverlayEvent = OnOverlayEvent
Tracker._IsSpellReady = IsSpellReady
Tracker._ResolveBarPosition = ResolveBarPosition
Tracker._ComputeBarFrameSize = ComputeBarFrameSize
Tracker._GetLEM = function() return LEM end
Tracker._SetLEM = function(lib) LEM = lib end
Tracker._EnsureOverlayText = EnsureOverlayText
Tracker._IsSecret = IsSecret
