-- NyxStudio/Modules/CastBar/Core.lua
-- Last updated: December 28, 2026 8:17pm Pacific
--
-- Starts the Cast Bar tool: sets up its per-character saved settings
-- (NyxStudioCastBarDB, which is the bar's settings table), builds the bar
-- at login, joins it to Move mode, test values, the ElvUI look and the
-- Viewer's "Use for" menu, hides the game's own player cast bar (Hide
-- Blizzard's), and adds /studio castdebug. The bar's look
-- comes from its active appearance (Appearances.lua). When the tool is
-- off it sets up nothing but that command.

local ADDON_NAME, NS = ...
local AV = NS.AV
local AC = NS:Module("castbar")

--------------------------------------------------------------------------
-- Saved settings
-- NyxStudioCastBarDB is saved per character. The tool shows exactly one
-- cast bar, so this table is that bar's settings: AC.db and
-- AC.CastBar.config are the same table.
--------------------------------------------------------------------------

-- Creates the saved table if needed, fills in missing settings and
-- stores it as AC.db. The bar starts locked; Move mode unlocks it.
function AC.InitDB()
    if type(NyxStudioCastBarDB) ~= "table" then NyxStudioCastBarDB = {} end
    local db = NyxStudioCastBarDB
    -- Settings copied from the older cast bar keep their ElvUI look and
    -- their attach target under its current frame name.
    if NS.CarryElvUI then NS:CarryElvUI(db.matchElvUI) end
    if NS.CurrentFrameName then db.anchorFrameName = NS.CurrentFrameName(db.anchorFrameName) end
    AC.FillDefaults(db)
    NyxStudioCastBarDB.locked = true
    AC.db = NyxStudioCastBarDB
    return AC.db
end

-- Re-applies the saved settings to the bar, when it exists.
function AC.Refresh()
    if AC.CastBar.frame then AC.CastBar:ApplyAll() end
end

--------------------------------------------------------------------------
-- "Use for" targets
-- The Viewer can send a model to the bar's 3D model layer and a texture to
-- its backdrop art. Both change the saved settings and redraw the bar;
-- AC.onSavedChanged, when set, tells the tab.
--------------------------------------------------------------------------

-- Tells the tab that the saved settings changed outside it.
local function SavedChanged(part)
    if AC.Appearances then AC.Appearances.SaveActiveFromBar() end
    AC.Refresh()
    if AC.onSavedChanged then pcall(AC.onSavedChanged, part) end
end

-- Puts a model from the Viewer on the bar: a spell visual, or a model
-- loaded by its game file, checked against the game's model list. Other kinds are ignored.
function AC.UseModel(asset)
    if type(asset) ~= "table" or (asset.kind ~= "SPELLVISUAL" and asset.kind ~= "FILEID") then return end
    local function set()
        AC.db.model = AC.db.model or {}
        AC.db.model.kind = asset.kind
        AC.db.model.id = tonumber(asset.id) or 0
        SavedChanged("model")
    end
    if asset.kind == "FILEID" then
        AV.ConfirmFileIDModel(tonumber(asset.id), set)
    else
        set()
    end
end

-- Registers the bar's "Use for" target: the 3D model layer. Bar art is
-- not offered there; it is picked on the Art sub-tab, where only
-- bar-shaped pictures and the Nyx fills are listed.
local function RegisterTargets()
    NS:RegisterAssetTarget({
        id = "castbar:model",
        label = "Cast Bar 3D model fill layer",
        accepts = { model = true },
        apply = AC.UseModel,
    })
    -- An older session may have left the art target registered.
    if NS.UnregisterAssetTarget then NS:UnregisterAssetTarget("castbar:art") end
end

--------------------------------------------------------------------------
-- Startup
-- ADDON_LOADED sets up the saved settings and joins Move mode, test
-- values, the ElvUI look and "Use for"; PLAYER_LOGIN builds the bar.
-- Nothing is set up when the tool is off.
--------------------------------------------------------------------------

-- Joins the bar to NyxStudio's shared switches.
local function JoinShared()
    NS:RegisterMover(function(unlocked)
        if AC.CastBar.frame then AC.CastBar:SetLocked(not unlocked) end
    end, "castbar")
    NS:RegisterTester(function(on)
        if AC.CastBar.frame then AC.CastBar:SetTesting(on) end
    end)
    NS:OnElvUIChanged(function()
        if AC.CastBar.frame then AC.CastBar:ApplySkin() end
        if AC.onElvUIChanged then pcall(AC.onElvUIChanged) end
    end)
    RegisterTargets()
    -- Once every tool has built its frames at login, the bar is placed
    -- again, so a target made after it is found.
    if NS.RegisterReanchor then
        NS:RegisterReanchor(function()
            if AC.CastBar.frame then AC.CastBar:ApplyAll() end
        end)
    end
end

-- Builds the bar. Errors are printed to chat, because an error at login
-- may otherwise show no sign at all.
function AC.Start()
    if AC.CastBar.frame then return end
    if not AC.db then AC.InitDB() end
    -- The active appearance's look goes into the settings before the bar
    -- is built (Appearances.lua).
    if AC.Appearances then
        local okA, errA = pcall(AC.Appearances.OnLogin)
        if not okA then NS.Print("the cast bar appearances could not be loaded: " .. tostring(errA)) end
    end
    local ok, err = pcall(function() AC.CastBar:Init(AC.db) end)
    if not ok then NS.Print("the cast bar could not be set up: " .. tostring(err)) end
end

--------------------------------------------------------------------------
-- Hide Blizzard's
-- While on (the default) and this bar is shown, the game's own player
-- cast bar (PlayerCastingBarFrame) is hidden each time the game shows it.
-- Saved per character as AC.db.hideBlizzard; false keeps the game's bar.
-- No game function is replaced and no field the game reads is written:
-- an OnShow hook hides the frame again. Turning it off, or hiding this
-- bar, lets the game's bar show from its next cast.
--------------------------------------------------------------------------

local blizzardHooked = false

-- Returns true when Hide Blizzard's is on for this character.
function AC.HidesBlizzard()
    return AC.db ~= nil and AC.db.hideBlizzard ~= false
end

-- Returns true when the game's cast bar is to be hidden now: the setting
-- is on and this bar is built and shown.
function AC.ShouldHideBlizzard()
    local cfg = AC.CastBar and AC.CastBar.config
    return AC.HidesBlizzard() and AC.CastBar.frame ~= nil and type(cfg) == "table" and cfg.enabled ~= false
        and not (AC.Appearances and AC.Appearances.NoBar())
end

-- Hides or lets through the game's player cast bar to match the setting.
-- Safe to run again.
function AC.ApplyHideBlizzard()
    local bar = PlayerCastingBarFrame
    if type(bar) ~= "table" or type(bar.Hide) ~= "function" then return end
    AC.hidingBlizzard = AC.ShouldHideBlizzard()
    if AC.hidingBlizzard then
        if not blizzardHooked and type(bar.HookScript) == "function" then
            blizzardHooked = true
            bar:HookScript("OnShow", function(f)
                if AC.hidingBlizzard then f:Hide() end
            end)
        end
        pcall(bar.Hide, bar)
    end
end

-- Turns Hide Blizzard's on or off for this character.
function AC.SetHideBlizzard(on)
    if not AC.db then return end
    AC.db.hideBlizzard = (on and true or false)
    AC.ApplyHideBlizzard()
end

--------------------------------------------------------------------------
-- /studio castdebug
-- Prints the bar's state in chat (CastBar:DebugLines), so a problem can be
-- reported. Every other /studio word goes on to NyxStudio's own handler.
--------------------------------------------------------------------------

-- Prints the cast bar's state in chat.
function AC.PrintDebug()
    if not AC.active or not AC.CastBar.frame then
        NS.Print("Cast bar: the tool is off or the bar isn't built.")
        return
    end
    local ok, lines = pcall(AC.CastBar.DebugLines, AC.CastBar)
    if not ok then lines = { "Cast bar: the report failed: " .. tostring(lines) } end
    for _, line in ipairs(lines) do NS.Print(line) end
end

if type(SlashCmdList) == "table" and type(SlashCmdList["NYXSTUDIO"]) == "function" then
    local studioSlash = SlashCmdList["NYXSTUDIO"]
    SlashCmdList["NYXSTUDIO"] = function(msg)
        local word = tostring(msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
        if word == "castdebug" then
            AC.PrintDebug()
        else
            studioSlash(msg)
        end
    end
end

local bootstrap = CreateFrame("Frame")

-- Sets the tool up once the addon has loaded: saved settings, the shared
-- switches, then the bar (now, or at login when that is still to come).
-- Does nothing when the tool is off.
function AC.Boot()
    if AC.booted then return end
    AC.booted = true
    if not NS:IsEnabled("castbar") then return end
    AC.active = true
    AC.InitDB()
    JoinShared()
    if IsLoggedIn and IsLoggedIn() then
        AC.Start()
    else
        bootstrap:RegisterEvent("PLAYER_LOGIN")
    end
end

bootstrap:RegisterEvent("ADDON_LOADED")
bootstrap:SetScript("OnEvent", function(self, event, name)
    if event == "ADDON_LOADED" then
        if name ~= ADDON_NAME then return end
        self:UnregisterEvent("ADDON_LOADED")
        AC.Boot()
    elseif event == "PLAYER_LOGIN" then
        self:UnregisterEvent("PLAYER_LOGIN")
        AC.Start()
    end
end)
