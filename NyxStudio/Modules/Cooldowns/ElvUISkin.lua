-- NyxStudio/Modules/Cooldowns/ElvUISkin.lua
-- Last updated: December 4, 2026 1:51am Pacific
--
-- The tracker bars' backgrounds (Tracker.lua): ElvUI's appearance when the
-- Home tab's single "Match ElvUI" setting (NS:MatchElvUI()) is on and ElvUI is
-- loaded, and no background otherwise. The game's own Cooldown
-- Manager is not restyled. Every ElvUI call is checked for existence and
-- wrapped in pcall, so a bar keeps its plain appearance when a call is missing
-- or fails.

local ADDON_NAME, NS = ...
local CD = NS:Module("cooldowns")

--------------------------------------------------------------------------
-- Skinning
--------------------------------------------------------------------------

-- Gives a frame ElvUI's "Default" template when enable is set, ElvUI is
-- loaded and the frame has SetTemplate. When enable is off and the frame
-- was skinned before, it switches the frame to ElvUI's "NoBackdrop"
-- template so the frame looks plain again.
function CD.SkinFrameForElvUI(frame, enable)
    if not frame then return end
    if enable and NS.IsElvUILoaded() and frame.SetTemplate then
        if pcall(frame.SetTemplate, frame, "Default") then
            frame.nyxSkinned = true
        end
        return
    end
    if frame.nyxSkinned and frame.SetTemplate then
        pcall(frame.SetTemplate, frame, "NoBackdrop")
        frame.nyxSkinned = nil
    end
end

-- Gives one tracker bar the background its Background setting asks for,
-- while the Home tab's Match ElvUI appearance is on and ElvUI is loaded. "Whole bar"
-- (BAR) gives the bar frame ElvUI's Default template, so the gaps between
-- spread-out icons are filled. "Each icon only" (ICONS) gives the bar
-- frame NoBackdrop and each square icon its own Default template, with
-- the picture moved in by one pixel so the edge shows; the gaps stay
-- see-through. "None" (NONE) gives the bar and its icons no background.
-- Round icons get no box of their own, since a square box behind a round
-- icon would show at its corners. With the appearance off, nothing has a
-- background, and the saved choice comes back when the appearance is turned on.
function CD.SkinBar(bar, enable)
    if not (bar and bar.frame) then return end
    local elv = enable and NS.IsElvUILoaded() and true or false
    local whole = elv and bar.config.background == "BAR"
    local perIcon = elv and bar.config.background == "ICONS"
    local round = bar.config.iconShape == "ROUND"
    CD.SkinFrameForElvUI(bar.frame, whole)
    for _, f in ipairs(bar.frame.itemPool or {}) do
        local boxed = perIcon and not round and f.itemCfg ~= nil
        CD.SkinFrameForElvUI(f, boxed)
        if f.icon and f.body then
            local inset = f.nyxSkinned and 1 or 0
            if inset ~= (f.iconInset or 0) then
                f.icon:ClearAllPoints()
                f.icon:SetPoint("TOPLEFT", f.body, "TOPLEFT", inset, -inset)
                f.icon:SetPoint("BOTTOMRIGHT", f.body, "BOTTOMRIGHT", -inset, inset)
                f.iconInset = inset
            end
        end
    end
end

-- Applies or removes the ElvUI appearance on every live tracker bar. Runs at
-- login and whenever the Home tab's ElvUI setting changes.
function CD.RefreshElvUISkins()
    if not CD.Tracker then return end
    local enable = NS:MatchElvUI()
    for _, bar in pairs(CD.Tracker.bars) do
        CD.SkinBar(bar, enable)
    end
    if CD.OnTrackerChanged then pcall(CD.OnTrackerChanged) end
end
