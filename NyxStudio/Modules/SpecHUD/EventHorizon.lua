-- NyxStudio/Modules/SpecHUD/EventHorizon.lua
-- Last updated: December 29, 2026 12:39am Pacific
--
-- "Event Horizon": a Devourer Demon Hunter HUD made only from pieces
-- a player can make in NyxStudio.
--
-- The idea: the two meters stand on either side of the character, where
-- they are seen without looking away, and what to press sits at the feet.
--   Souls (left)     toward Void Metamorphosis, then toward Collapsing
--                    Star; a number, because 4, 30, 35 and 50 matter
--   Fury (right)     100 is a Void Ray; in Void Metamorphosis it drains and
--                    is the time left, so it turns hot and pulses
--   Procs (top)      Soulburst and Voidfall: seen only while up
--   Craving (top)    Moment of Craving is spent before it runs out, so it
--                    is a bar (time that matters is a bar)
--   Main (feet)      the attacks, Void Metamorphosis and Voidblade included
--                    (Voidblade is an attack)
--   Wings            left: staying alive and moving; right: stopping the
--                    enemy. In combat only
--   Cast bar         over the main row: fills from the middle out, the
--                    spell in a round ring; channels empty toward the
--                    middle; instant casts and items used show too
--
-- /eventhorizon builds it (again), /eventhorizon off takes it away and
-- brings back what it hid. Its other pieces for this spec are only turned
-- off, never deleted. State: NyxStudioDB.eventHorizon[character].
--
-- Ability choices: Method (12.1.7) and Icy Veins (12.1.7), read December
-- 24, 2026.

local ADDON_NAME, NS = ...
local AV = NS.AV
local EH = {}
NS.EventHorizon = EH

EH.SPEC = 1480
EH.NAME = "Event Horizon"

-- The colors, each with one meaning: violet is Souls, magenta is Fury,
-- amber means press it now (or it runs out). Icons' edges stay quiet so a
-- glow stands out.
local VIOLET = { 0.55, 0.36, 0.98, 1 }
local MAGENTA = { 0.86, 0.3, 0.86, 1 }
local HOT, AMBER = { 1, 0.25, 0.6, 1 }, { 1, 0.72, 0.25, 1 }
local QUIET = { 0.42, 0.34, 0.6, 1 }
-- Numbers wear their meter's color, light enough to read; time left is gold.
local PALE_VIOLET, PALE_PINK, GOLD = { 0.87, 0.8, 1, 1 }, { 1, 0.82, 0.95, 1 }, { 1, 0.86, 0.5, 1 }
local INK = { 0.03, 0.02, 0.06, 0.8 }

-- Places, from the middle of the screen.
-- One block (December 28, 2026): the meters stand at each side, and between
-- them, from the top, are the procs, Moment of Craving, the attacks and the
-- cast bar.
local METER_X, METER_Y, METER_W, METER_H = 142, -106, 18, 124
local MAIN_Y, PROC_Y, CRAVE_Y, CAST_Y = -114, -42, -78, -157
local WING_X = 172

local MAIN = { 1241937, 1226019, 1217605, 473728, 1245412, 1246167 }
local ALIVE = { "Blur", "Darkness", "Shift", "Vengeful Retreat" }
local STOP = { "Disrupt", "Void Nova", "Sigil of Misery", "Consume Magic" }

-- The size and place chosen in the guided setup (Kit.lua): F times every
-- length, DX and DY from the middle of the screen, SHOW when it shows.
local F, DX, DY, SHOW = 1, 0, 0, nil

local function Copy(t)
    if type(t) ~= "table" then return t end
    local o = {}
    for k, v in pairs(t) do o[k] = Copy(v) end
    return o
end

local function Print(msg) NS.Print(msg) end

local function CharKey()
    return (UnitName("player") or "?") .. "-" .. ((GetNormalizedRealmName and GetNormalizedRealmName()) or GetRealmName() or "?")
end

local function State(new)
    local db = NS:GetDB()
    db.eventHorizon = db.eventHorizon or {}
    if new ~= nil then db.eventHorizon[CharKey()] = new or nil end
    return db.eventHorizon[CharKey()]
end

-- Returns a Nyx painting as an art setting: field is "nyxAnim" or
-- "nyxBack".
local function Painting(field, name)
    for _, p in ipairs(AV.ArtPresets or {}) do
        if p[field] == name then
            local a = AV.CreateDefaultArtLayerConfig()
            a.kind, a.value = p.kind, p.value
            a.nativeWidth, a.nativeHeight = p.width, p.height
            a.fitMode = "FILL"
            return a
        end
    end
    return nil
end

local function Rules(combat)
    return { specs = { [EH.SPEC] = true }, combat = combat and "IN" or SHOW }
end

--------------------------------------------------------------------------
-- The pieces
--------------------------------------------------------------------------

-- A meter beside the character.
local function Meter(rec, resource, name, x, fill, back, color, boost)
    local AR = NS:Module("resources")
    local id = AR.NewBar(resource)
    local cfg = AR.db.bars[id]
    cfg.name = name
    cfg.loadOn = Rules()
    cfg.orientation, cfg.growth = "VERTICAL", "FORWARD"
    cfg.width, cfg.height = METER_W * F, METER_H * F
    cfg.point, cfg.relativePoint, cfg.anchorFrameName = "CENTER", "CENTER", nil
    cfg.x, cfg.y, cfg.xFrac, cfg.yFrac = x * F + DX, METER_Y * F + DY, nil, nil
    cfg.animShapeFree = true
    cfg.showText = false
    cfg.fillColor, cfg.fillColor2, cfg.fillBlend = Copy(color), Copy(color), false
    cfg.bgColor = Copy(INK)
    cfg.artLayer, cfg.artLayerFill = Painting("nyxAnim", fill), "REVEAL"
    cfg.artBackdrop = Painting("nyxBack", back)
    cfg.edgeStyle, cfg.edgeSize, cfg.edgeMatch, cfg.edgeColor = "Round", 8, false, Copy(QUIET)
    cfg.sparkEnabled, cfg.sparkShowMode = true, "HIDE_EMPTY"
    local b = AR.FillBadgeDefaults(cfg)
    b.show, b.shape, b.inside, b.position = true, "ROUND", "ICON", "START"
    b.size, b.text, b.textSize = 34 * F, "VALUE", "LARGE"
    b.textColor = Copy(resource == "FURY" and PALE_PINK or PALE_VIOLET)
    b.showRing, b.ringArt, b.matchBar, b.color = true, "PaintObsidian", false, { 1, 1, 1, 1 }
    b.glow = "NONE"
    cfg.boost = boost
    AR.FillConfigDefaults(cfg)
    if AR.Library and AR.Library.Push then pcall(AR.Library.Push, cfg) end
    AR.ApplyConfig(id)
    rec.bars[#rec.bars + 1] = id
    return id
end

-- A row or column of icons.
local function Icons(rec, name, x, y, size, o)
    local T = NS:Module("cooldowns").Tracker
    local id = T.NewBar()
    if not id then return nil end
    local cfg = T.GetBar(id).config
    cfg.name = EH.NAME .. ": " .. name
    cfg.eventHorizon = true
    cfg.loadOn = Rules(o.combat)
    cfg.orientation, cfg.growth, cfg.growFrom, cfg.closeGaps = o.column and "VERTICAL" or "HORIZONTAL", "FORWARD", "CENTER", true
    cfg.iconSize, cfg.iconHeight, cfg.spacing = size * F, 0, (o.gap or 6) * F
    cfg.iconShape = o.round and "ROUND" or "SQUARE"
    cfg.showBorder, cfg.showRing, cfg.ringArt = false, true, o.edge
    cfg.ringColor, cfg.ringGlow = Copy(o.edgeColor or QUIET), "NONE"
    cfg.edgeStyle, cfg.showBackdrop, cfg.fillArt = nil, false, nil
    cfg.background = "NONE"
    cfg.point, cfg.relativePoint, cfg.anchorFrameName = "CENTER", "CENTER", nil
    cfg.x, cfg.y, cfg.xFrac, cfg.yFrac, cfg.editModePositions = x * F + DX, y * F + DY, nil, nil, {}
    rec.trackers[#rec.trackers + 1] = id
    return id, cfg
end

-- The two buttons a fight turns on: they glow amber while they can be
-- pressed (Void Metamorphosis turns into Collapsing Star, Void Ray waits
-- for 100 Fury). Everything else only turns gray and counts down, so a
-- glow always means something.
local LOUD = { [1217605] = true, [473728] = true }

local function Dress(it, size, loud)
    it.needUsable, it.greyOnCooldown, it.castAnim = true, true, true
    it.unusableAlpha = 0.65
    NS.HUDKit.DressText(it, size * F, EH.SPEC)
    it.glow, it.glowLook, it.glowTint, it.glowColor = loud and true or false, "PULSE", true, Copy(AMBER)
    it.procGlow, it.procLook = true, "PROC"
    it.bounce, it.bounceStyle, it.bounceWhen = loud and true or false, "REGULAR", "ONCE"
end

local function AddSpells(id, cfg, list, size)
    local T, missing = NS:Module("cooldowns").Tracker, {}
    for _, s in ipairs(list) do
        local spellID = type(s) == "number" and s or NS.SpecHUD.SpellIDByName(s)
        local i = spellID and T.AddItem(id, spellID, "SPELL")
        if i then Dress(cfg.items[i], size, LOUD[spellID]) else missing[#missing + 1] = tostring(s) end
    end
    T.ApplyBarConfig(id)
    T.ApplyBarPosition(id)
    return missing
end

--------------------------------------------------------------------------
-- Off
--------------------------------------------------------------------------

function EH.Off(quiet)
    local rec = State()
    if not rec then if not quiet then Print("Event Horizon isn't on this character.") end return end
    local cd, AR, AC = NS:Module("cooldowns"), NS:Module("resources"), NS:Module("castbar")
    local T, BB = cd.Tracker, cd.BuffBars
    for _, id in ipairs(rec.trackers or {}) do
        local b = T.GetBar(id)
        if b and b.config.eventHorizon then T.RemoveBar(id) end
    end
    for _, id in ipairs(rec.bars or {}) do
        local c = AR.db.bars[id]
        if c then
            local lid = c.libraryId
            AR.DeleteBar(id)
            if lid and AR.Library and #AR.Library.OtherUsers(lid) == 0 then pcall(AR.Library.Delete, lid) end
        end
    end
    for _, cid in ipairs(rec.buffs or {}) do BB.RemoveBar(cid) end
    for bid, lo in pairs(rec.fragments or {}) do
        if AR.db.bars[bid] then AR.db.bars[bid].loadOn = lo or nil; AR.ApplyConfig(bid) end
    end
    for _, id in ipairs(rec.hidTrackers or {}) do
        local b = T.GetBar(id)
        if b then b.config.enabled = true; T.ApplyBarConfig(id) end
    end
    T.SaveBarsToCharDB()
    T.UpdateAllBarVisibility()
    if rec.cast then
        for k, v in pairs(rec.cast.place) do AC.db[k] = v end
        if rec.cast.was ~= nil then
            AC.Appearances.ReturnSpec(EH.SPEC, rec.cast.was)
        else
            AC.Appearances.CharEntry().own[EH.SPEC] = rec.cast.look or nil
        end
        AC.Appearances.ApplyActive()
    end
    local M = AV.MoveMode
    if M and M.Groups and rec.group then M.Groups()[rec.group] = nil end
    State(false)
    if not quiet then Print("Event Horizon is off, and what it hid is back.") end
end

--------------------------------------------------------------------------
-- On
--------------------------------------------------------------------------

function EH.On(size, dx, dy, show)
    F, DX, DY = size or F, dx or DX, dy or DY
    if show then SHOW = (show == "IN" or show == "OUT") and show or nil end
    if InCombatLockdown() then Print("Not in combat. Try again after the fight.") return end
    if AV.CurrentSpecID() ~= EH.SPEC then Print("Event Horizon is for Devourer Demon Hunters.") return end
    EH.Off(true)
    local cd, AC = NS:Module("cooldowns"), NS:Module("castbar")
    local T, BB = cd.Tracker, cd.BuffBars
    local rec = { trackers = {}, bars = {}, buffs = {}, hidTrackers = {} }
    local missing = {}

    -- Other trackers of this spec rest while this one is on.
    for _, id in ipairs(T.GetBarIds()) do
        local c = T.GetBar(id).config
        local specs = c.loadOn and c.loadOn.specs
        if c.enabled ~= false and specs and specs[EH.SPEC] then
            c.enabled = false
            rec.hidTrackers[#rec.hidTrackers + 1] = id
            T.ApplyBarConfig(id)
        end
    end

    -- Vengeance's Soul Fragments show on every spec unless told not to (and
    -- sit empty over the action bars in combat): Vengeance only, meanwhile.
    -- A Fury bar for every spec would repeat the Fury meter: Havoc and
    -- Vengeance only, meanwhile.
    local ELSEWHERE = { SOUL_FRAGMENTS = { [581] = true }, FURY = { [577] = true, [581] = true } }
    local AR = NS:Module("resources")
    rec.fragments = {}
    for bid, c in pairs(AR.db.bars) do
        if ELSEWHERE[c.resource] and not (c.loadOn and c.loadOn.specs and next(c.loadOn.specs)) then
            rec.fragments[bid] = Copy(c.loadOn) or false
            c.loadOn = Copy(c.loadOn) or {}
            c.loadOn.specs = Copy(ELSEWHERE[c.resource])
            AR.ApplyConfig(bid)
        end
    end

    -- In the form Souls keeps its own picture and only brightens, so it never
    -- reads as Fury.
    Meter(rec, "DEVOURER_SOULS", EH.NAME .. ": Souls", -METER_X, "VoidGrasp", "VoidGrasp", VIOLET,
        { enabled = true, blend = true, fillColor = Copy(VIOLET), fillColor2 = { 0.85, 0.75, 1, 1 }, glow = true, glowColor = Copy(VIOLET) })
    Meter(rec, "FURY", EH.NAME .. ": Fury", METER_X, "Nebula", "Nebula", MAGENTA,
        { enabled = true, blend = true, fillColor = Copy(HOT), fillColor2 = Copy(AMBER), glow = true, glowColor = Copy(HOT), glowPulse = true })

    local id, cfg = Icons(rec, "Main", 0, MAIN_Y, 36, { edge = "EdgeLine", gap = 7 })
    for _, m in ipairs(AddSpells(id, cfg, MAIN, 36)) do missing[#missing + 1] = m end
    id, cfg = Icons(rec, "Stay alive", -WING_X, METER_Y, 22, { edge = "EdgeLine", column = true, combat = true, gap = 6 })
    for _, m in ipairs(AddSpells(id, cfg, ALIVE, 22)) do missing[#missing + 1] = m end
    id, cfg = Icons(rec, "Stops / Crowd Control", WING_X, METER_Y, 22, { edge = "EdgeLine", column = true, combat = true, gap = 6 })
    for _, m in ipairs(AddSpells(id, cfg, STOP, 22)) do missing[#missing + 1] = m end

    -- Procs: big, round and apart, so shape and place say which is which.
    id, cfg = Icons(rec, "Procs", 0, PROC_Y, 42, { edge = "PaintObsidian", edgeColor = { 1, 1, 1, 1 }, round = true, gap = 12 })
    local reload = false
    for _, p in ipairs({ { "Voidfall", true }, { "Soulburst", false } }) do
        local b = NS.SpecHUD.BuffByName(p[1])
        local i = b and T.AddItem(id, b.spellID, "BUFF")
        local it = i and cfg.items[i]
        if it then
            it.cdmID, it.auraUnit, it.auraName, it.hideOnCooldown = b.cooldownID, "player", nil, true
            it.glow, it.glowLook, it.glowTint, it.glowColor = true, "PULSE", true, Copy(AMBER)
            it.bounce, it.bounceStyle, it.bounceWhen = true, "EXTRA", "ONCE"
            NS.HUDKit.DressText(it, 42 * F, EH.SPEC)
            local place = BB.LayoutPlaceOf(b.cooldownID)
            if place and place ~= "ICON" and T.AddToCDM({ b.cooldownID }, T.CDM_TRACKED_BUFF) then reload = true end
        else
            missing[#missing + 1] = p[1]
        end
    end
    T.ApplyBarConfig(id)
    T.ApplyBarPosition(id)

    local crave = NS.SpecHUD.BuffByName("Moment of Craving")
    if crave then
        local look = BB.CreateDefaultConfig()
        look.barLength, look.barThickness = 170 * F, 12 * F
        look.classColor, look.blend = false, true
        look.fillColor, look.fillTo, look.fillArt = Copy(HOT), Copy(AMBER), nil
        look.edgeStyle, look.edgeSize, look.edgeMatch, look.edgeColor = "Line", 6, false, Copy(QUIET)
        look.hideIcon, look.showName, look.showTime = true, false, true
        look.ringGlow = "NONE"
        BB.SetBarLook(crave.cooldownID, look)
        BB.SetBarSpot(crave.cooldownID, DX, CRAVE_Y * F + DY)
        rec.buffs[1] = crave.cooldownID
        local place = BB.LayoutPlaceOf(crave.cooldownID)
        if place and place ~= "BAR" and T.AddToCDM({ crave.cooldownID }, T.CDM_TRACKED_BAR) then reload = true end
    else
        missing[#missing + 1] = "Moment of Craving"
    end

    -- The cast bar: this spec's own appearance.
    local Ap, db = AC.Appearances, AC.db
    rec.cast = { place = {}, was = false }
    for _, k in ipairs({ "x", "y", "point", "relativePoint", "xFrac", "yFrac", "enabled", "showInstant", "instantIconOnly", "instantShowConsumables", "instantNamePos", "instantNameSize", "instantNameColor" }) do
        rec.cast.place[k] = Copy(db[k])
    end
    local look = NS.HUDKit.CastLook(EH.SPEC, 220 * F, 14 * F)
    -- Instant casts are kept with the bar's place, not in its look.
    db.showInstant, db.instantIconOnly, db.instantShowConsumables = true, true, true
    db.instantNamePos, db.instantNameSize, db.instantNameColor = "BELOW", math.max(11, math.floor(12 * F + 0.5)), Copy(PALE_VIOLET)
    rec.cast.was = Ap.BorrowSpec(EH.SPEC, look, EH.NAME)
    db.enabled = true
    db.point, db.relativePoint, db.x, db.y, db.xFrac, db.yFrac = "CENTER", "CENTER", DX, CAST_Y * F + DY, nil, nil
    Ap.ApplyActive()

    T.SaveBarsToCharDB()
    T.UpdateAllBarVisibility()

    -- One group in Move Mode, so it all moves together.
    local M = AV.MoveMode
    if M and M.Groups then
        local all, gid = M.Groups(), 1
        while all[gid] do gid = gid + 1 end
        local keys = {}
        for _, t in ipairs(rec.trackers) do keys[#keys + 1] = "trk:" .. t end
        for _, b in ipairs(rec.bars) do keys[#keys + 1] = "res:" .. b end
        for _, b in ipairs(rec.buffs) do keys[#keys + 1] = "buff:" .. b end
        keys[#keys + 1] = "cast:1"
        all[gid] = { id = gid, name = EH.NAME, keys = keys }
        rec.group = gid
    end
    rec.ref = { rank = 1, kind = "BAR", id = rec.bars[1], x = -METER_X * F + DX, y = METER_Y * F + DY }
    State(rec)
    Print("Event Horizon is on. /eventhorizon off takes it away." .. (#missing > 0 and (" Not found: " .. table.concat(missing, ", ") .. ".") or ""))
    if reload then Print("The game's Cooldown Manager changed: /reload to finish.") end
    return { reload = reload }
end

-- The guided setup and /nyxdesign treat it like the other designed HUDs.
if NS.HUDKit then
    NS.HUDKit.designs[EH.SPEC] = { key = "EVENTHORIZON", name = EH.NAME, resources = {}, custom = { On = EH.On, Off = EH.Off, Rec = function() return State() end } }
end

SLASH_NYXEVENTHORIZON1 = "/eventhorizon"
SlashCmdList.NYXEVENTHORIZON = function(msg)
    if (msg or ""):lower():find("off") then EH.Off() elseif NS.HUDKit then NS.HUDKit.On() else EH.On() end
end
