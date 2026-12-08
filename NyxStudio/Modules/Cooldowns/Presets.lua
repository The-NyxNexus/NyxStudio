-- NyxStudio/Modules/Cooldowns/Presets.lua
-- Last updated: November 29, 2026 11:19pm Pacific
--
-- Ready-made effect packs for the tracker bar, applied with one click. A
-- pack holds tracker bars only. It has no Cooldown Manager layout, which
-- can only be captured from a character's own setup ("Save current layout
-- here" or /nyxcdm save).

local ADDON_NAME, NS = ...
local CD = NS:Module("cooldowns")

--------------------------------------------------------------------------
-- Packs
-- Each pack has a key, a display name, a description, the spell whose
-- icon stands for it in the tab, and tracker bars in the shape
-- Tracker.LoadBarsFromProfile reads. The name is also the default name of
-- the profile the pack is saved into.
--------------------------------------------------------------------------

CD.PresetPacks = {}

--------------------------------------------------------------------------
-- Applying a pack
--------------------------------------------------------------------------

-- Puts a copy of a pack's tracker bars into a profile (created when
-- missing, named after the pack unless profileName is given), assigns that
-- profile to the current spec and applies it. The profile's saved
-- Cooldown Manager layout, if it has one, is left as it is.
--
-- One undo entry covers the whole action, so CD.ApplyProfile runs silent
-- (no undo entry or message of its own). Returns true, or false and a
-- message.
function CD.ApplyPresetPack(key, profileName)
    local pack
    for _, p in ipairs(CD.PresetPacks) do
        if p.key == key then pack = p; break end
    end
    if not pack then return false, "no such effect pack." end
    if InCombatLockdown and InCombatLockdown() then
        return false, "packs can't be applied in combat. Try again after combat."
    end

    profileName = profileName and strtrim(profileName) ~= "" and profileName or pack.name
    local specIndex = CD.GetCurrentSpec()
    local assignKey = CD.AssignmentKey(specIndex, CD.GetCurrentHeroSpecID())

    local restoreApplyState = CD.SnapshotApplyState()
    local profileExisted = CD.db.profiles[profileName] ~= nil
    local prevTracker = profileExisted and CD.db.profiles[profileName].tracker or nil
    local prevAssignment = assignKey and CD.GetAssignedProfile(assignKey) or nil

    if not profileExisted then
        CD.CreateProfile(profileName, pack.description)
    end
    CD.db.profiles[profileName].tracker = CD.Tracker.DeepCopy(pack.tracker)

    if assignKey then
        CD.AssignProfile(assignKey, profileName)
    end

    CD.ApplyProfile(profileName, true)

    CD.PushUndo("apply " .. pack.name, function()
        restoreApplyState()
        if CD.db.profiles[profileName] then
            CD.db.profiles[profileName].tracker = prevTracker
        end
        if assignKey then
            CD.AssignProfile(assignKey, prevAssignment)
        end
        if not profileExisted then
            CD.db.profiles[profileName] = nil
            for i, n in ipairs(CD.db.profileOrder) do
                if n == profileName then table.remove(CD.db.profileOrder, i) break end
            end
        end
    end)

    NS.Print(("Applied the effect pack \"%s\" as the profile \"%s\"."):format(pack.name, profileName))
    return true
end
