-- NyxStudio/Modules/Pips/Blizzard.lua
-- Last updated: December 5, 2026 2:33pm Pacific
--
-- Pip Studio: "Hide Blizzard's". Hides the game's own class resource
-- display in the three places it can show: under the player frame, on
-- the Personal Resource Display, and on the player's own nameplate.
-- A plain Hide does not last (the game shows the bars again on a talent
-- change, leaving a vehicle and more), so each bar is moved under a
-- hidden frame, and moved back there whenever the game re-parents it
-- (hooksecurefunc on SetParent: the way oUF and ElvUI hide the player
-- frame). No game function is replaced and no field the game reads is
-- written. Turning it off puts the bars back under their old parents,
-- where they show again at once; the nameplate's bar shows again the
-- next time the game sets it up.
-- The frame names and the paths that show them again are read from the
-- game's interface source (build 12.1.5).

local ADDON_NAME, NS = ...
local AR = NS:Module("resources")
local AP = NS:Module("pips")

-- The class resource bars under the player frame, by global name.
AP.BLIZZARD_PLAYER_BARS = {
    "RogueComboPointBarFrame", "DruidComboPointBarFrame", "PaladinPowerBarFrame", "MonkHarmonyBarFrame",
    "WarlockPowerFrame", "MageArcaneChargesFrame", "EssencePlayerFrame",
}

local hiddenParent
local stashed = {}   -- frame -> the parent it had
local waiting = false
local hookedPlates = false

-- Returns true when Hide Blizzard's is on for this character.
function AP.HidesBlizzard()
    return AR.db ~= nil and AR.db.hideBlizzardPips == true
end

local function HiddenParent()
    if not hiddenParent then
        hiddenParent = CreateFrame("Frame", "NyxStudioHiddenBlizzardPips", UIParent)
        hiddenParent:Hide()
    end
    return hiddenParent
end

-- Moves one of the game's frames under the hidden frame and keeps it
-- there. Returns false when the game refused (a protected frame in
-- combat), so it can be tried again after combat.
local function Stash(frame)
    if type(frame) ~= "table" or type(frame.SetParent) ~= "function" then return true end
    local hp = HiddenParent()
    if stashed[frame] == nil then
        stashed[frame] = frame:GetParent() or UIParent
        hooksecurefunc(frame, "SetParent", function(f, parent)
            if AP.hidingBlizzard and parent ~= hp then pcall(f.SetParent, f, hp) end
        end)
    end
    if frame:GetParent() == hp then return true end
    return (pcall(frame.SetParent, frame, hp))
end

-- Returns every game frame Hide Blizzard's handles that exists now.
function AP.BlizzardPipFrames()
    local out = {}
    for _, name in ipairs(AP.BLIZZARD_PLAYER_BARS) do
        if _G[name] then out[#out + 1] = _G[name] end
    end
    -- Whichever bar the player frame chose (one of the above, listed once).
    local chosen = PlayerFrame and PlayerFrame.classPowerBar
    if chosen then
        local seen = false
        for _, f in ipairs(out) do if f == chosen then seen = true end end
        if not seen then out[#out + 1] = chosen end
    end
    -- Runes belong to Death Knights only; the frame exists for everyone.
    if RuneFrame and select(2, UnitClass("player")) == "DEATHKNIGHT" then out[#out + 1] = RuneFrame end
    -- The Personal Resource Display's class info.
    local prd = PersonalResourceDisplayFrame
    if prd and prd.ClassFrameContainer then out[#out + 1] = prd.ClassFrameContainer end
    return out
end

-- Hides the class bar on the player's own nameplate after the game sets
-- it up, each time.
local function HookPlates()
    if hookedPlates or not NamePlateDriverFrame or type(NamePlateDriverFrame.SetupClassNameplateBars) ~= "function" then return end
    hookedPlates = true
    hooksecurefunc(NamePlateDriverFrame, "SetupClassNameplateBars", function(driver)
        if not AP.hidingBlizzard then return end
        local m = driver.classNamePlateMechanicFrame
        if m then pcall(m.Hide, m) end
    end)
end

-- Hides the game's own pips when the setting is on. Safe to run again:
-- frames made since the last run are picked up.
function AP.ApplyHideBlizzard()
    if not AP.HidesBlizzard() then return end
    AP.hidingBlizzard = true
    local refused = false
    for _, frame in ipairs(AP.BlizzardPipFrames()) do
        if not Stash(frame) then refused = true end
    end
    HookPlates()
    local m = NamePlateDriverFrame and NamePlateDriverFrame.classNamePlateMechanicFrame
    if m then pcall(m.Hide, m) end
    -- Anything the game would not let go of in combat is done after it.
    waiting = refused
end

-- Turns Hide Blizzard's on or off. Returns false: no /reload is needed
-- either way.
function AP.SetHideBlizzard(on)
    if not AR.db then return false end
    on = on and true or false
    local was = AP.HidesBlizzard()
    AR.db.hideBlizzardPips = on or nil
    if on then
        AP.ApplyHideBlizzard()
        return false
    end
    if not was then return false end
    AP.hidingBlizzard = false
    for frame, parent in pairs(stashed) do pcall(frame.SetParent, frame, parent) end
    return false
end

-- Runs again when the game loads more of its own interface, when the
-- character enters the world, and after combat.
local watcher = CreateFrame("Frame")
watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
watcher:RegisterEvent("ADDON_LOADED")
watcher:RegisterEvent("PLAYER_REGEN_ENABLED")
watcher:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_ENABLED" and not waiting then return end
    if AP.HidesBlizzard() then pcall(AP.ApplyHideBlizzard) end
end)
