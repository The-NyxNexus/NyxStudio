-- NyxStudio/Modules/Resources/SoulCount.lua
-- Last updated: December 11, 2026 11:19pm Pacific
--
-- Vengeance Soul Fragments counted by hand while the game hides the count.
-- This is the backup: on 12.2 the pips normally draw the hidden count
-- exactly with the pip step fonts (Bar.lua, AR.PIP_FONT_PATH); the hand
-- count is used only when those fonts don't load.
--
-- Why: the count comes from Soul Cleave's cast count, which is secret in
-- combat. Up to 12.1 the pips drew the secret count with status bars
-- (Bar:ShowSecretPips). From 12.2 the game refuses that: only secrets the
-- game tags as quantities (health, power) may fill a bar, a curve or a
-- rotation from addon code. Tested on the 12.2 PTR, December 11, 2026.
--
-- How:
--   * Out of combat the real count is readable. Every read copies it here,
--     so the hand count starts each fight from the truth.
--   * In combat the player's own casts still come through with readable
--     spell IDs (also tested on the PTR). Builders add fragments, spenders
--     take them away, capped at the most a Demon Hunter can hold.
--   * Fragments made by chance (Shattered Souls, Fallout, Entropy and the
--     like) and fragments that expire or get walked over can't be seen, so
--     the count can drift by one or two in a long fight. It snaps back to
--     the real count the moment the game shows it again.
--
-- The hand count is used only when the count is secret, the game refuses
-- to draw a secret count with a status bar (AR.SecretCountRefused), and the
-- pip step fonts don't work (AR.PipFontsWork). On clients that still allow
-- status bars, the secret pips work as before.
--
-- Each fight's guessed count is compared with the real one when combat
-- ends; the last 20 results are kept in NyxStudioDB.soulCountLog so the
-- numbers below can be tuned.

local ADDON_NAME, NS = ...
local AR = NS:Module("resources")

local SC = {}
AR.SoulCount = SC

SC.MAX = 6

-- Spells that make fragments: spell ID -> fragments made (normal, in
-- Metamorphosis). Fragments from chance effects are not listed.
SC.BUILDERS = {
    [263642] = { 2, 3 }, -- Fracture
    [203782] = { 1, 2 }, -- Shear
    [390163] = { 3, 3 }, -- Sigil of Spite
    [207407] = { 3, 3 }, -- Soul Carver
}

-- Spells that spend fragments: spell ID -> the most one cast takes.
SC.SPENDERS = {
    [228477] = 2, -- Soul Cleave
    [247454] = 5, -- Spirit Bomb
}

SC.META_SPELL = 187827   -- Metamorphosis (Vengeance)
SC.META_SECONDS = 15

SC.count = 0
SC.metaUntil = 0
SC.inCombat = false
SC.casts = 0

-- Copies the real count when the game shows it.
function SC.Sync(n)
    if type(n) ~= "number" then return end
    SC.count = math.max(0, math.min(SC.MAX, n))
end

-- The hand count, for the pips to draw.
function SC.Get()
    return SC.count
end

-- Whether this game refuses to let addon code hand a secret count to a
-- status bar (12.2 does), tested once with a hidden status bar the first
-- time a secret count is seen.
local refusalKnown, refuses = false, false
function AR.SecretCountRefused(secretValue)
    if refusalKnown then return refuses end
    local bar = SC.testBar
    if not bar then
        bar = CreateFrame("StatusBar")
        bar:Hide()
        SC.testBar = bar
    end
    local ok = pcall(function()
        bar:SetMinMaxValues(0, SC.MAX)
        bar:SetValue(secretValue)
    end)
    refuses = not ok
    refusalKnown = true
    return refuses
end

-- Forgets the result of the refusal test (for the tests).
function SC.ResetRefusalCheck()
    refusalKnown, refuses = false, false
end

local function InMeta()
    return GetTime() < SC.metaUntil
end

local function OnCast(spellID)
    if spellID == SC.META_SPELL then
        SC.metaUntil = GetTime() + SC.META_SECONDS
        return
    end
    local made = SC.BUILDERS[spellID]
    if made then
        SC.count = math.min(SC.MAX, SC.count + (InMeta() and made[2] or made[1]))
        SC.casts = SC.casts + 1
        return
    end
    local takes = SC.SPENDERS[spellID]
    if takes then
        SC.count = math.max(0, SC.count - takes)
        SC.casts = SC.casts + 1
    end
end

-- Reads the real count when it is readable; nil while it is secret.
local function ReadReal()
    if not (C_Spell and C_Spell.GetSpellCastCount) then return nil end
    local ok, n = pcall(C_Spell.GetSpellCastCount, AR.SOUL_FRAGMENTS_SPELL or 228477)
    if not ok or n == nil or AR.IsSecret(n) then return nil end
    return tonumber(n)
end

-- Saves how far the hand count was from the real count at the end of a
-- fight, for tuning.
local function LogFight(real)
    local db = NyxStudioDB
    if type(db) ~= "table" then return end
    db.soulCountLog = db.soulCountLog or {}
    local log = db.soulCountLog
    log[#log + 1] = {
        guess = SC.guessAtEnd or SC.count,
        real = real,
        casts = SC.casts,
        seconds = math.floor(GetTime() - (SC.fightStart or GetTime())),
        when = date("%Y-%m-%d %H:%M"),
    }
    while #log > 20 do table.remove(log, 1) end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_REGEN_DISABLED")
frame:RegisterEvent("PLAYER_REGEN_ENABLED")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
-- A plain RegisterEvent, filtered below: on the 12.2 PTR the probe saw no
-- casts through RegisterUnitEvent("player") and all of them through this.
frame:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
frame:SetScript("OnEvent", function(_, event, ...)
    if event == "UNIT_SPELLCAST_SUCCEEDED" then
        local unit, _, spellID = ...
        if unit == nil or AR.IsSecret(unit) or unit ~= "player" then return end
        if spellID ~= nil and not AR.IsSecret(spellID) then OnCast(spellID) end
    elseif event == "PLAYER_REGEN_DISABLED" then
        SC.inCombat = true
        SC.casts = 0
        SC.fightStart = GetTime()
        local n = ReadReal()
        if n then SC.Sync(n) end
    elseif event == "PLAYER_REGEN_ENABLED" then
        SC.inCombat = false
        -- Kept now: the pips copy the real count in as soon as it shows.
        SC.guessAtEnd = SC.count
        -- The count is readable again a moment after combat ends.
        C_Timer.After(0.3, function()
            local n = ReadReal()
            if n then
                if SC.casts > 0 then LogFight(n) end
                SC.Sync(n)
            end
        end)
    elseif event == "PLAYER_ENTERING_WORLD" then
        local n = ReadReal()
        if n then SC.Sync(n) end
    end
end)
