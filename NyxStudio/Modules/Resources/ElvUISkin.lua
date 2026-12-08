-- NyxStudio/Modules/Resources/ElvUISkin.lua
-- Last updated: November 28, 2026 12:39am Pacific
--
-- The ElvUI look for the bars. When ElvUI is loaded and the Home tab's "Match
-- ElvUI look" is on, every bar gets ElvUI's flat frame template so it
-- blends in with an ElvUI layout; otherwise each bar keeps a thin border.
-- Nothing here touches ElvUI's own unit frames or bars.

local ADDON_NAME, NS = ...
local AR = NS:Module("resources")
local AV = NS.AV

-- Gives one bar frame ElvUI's template when enable is true and ElvUI is
-- loaded, otherwise the thin border.
-- framed (a border is shown) and clear (a fully clear background, see
-- AR.ThinEdgeAlpha) keep only an invisible thin edge, which turns green
-- in Move mode; a clear bar gets no ElvUI template either.
function AR.SkinFrameForElvUI(frame, enable, framed, clear)
    if not frame then return end
    if (framed or clear) and frame.SetBackdrop then
        pcall(frame.SetBackdrop, frame, { edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
        pcall(frame.SetBackdropBorderColor, frame, 0, 0, 0, 0)
        return
    end
    if enable and NS.IsElvUILoaded() and frame.SetTemplate then
        if pcall(frame.SetTemplate, frame, "Default") then return end
    end
    if frame.SetBackdrop then
        pcall(frame.SetBackdrop, frame, { edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
        pcall(frame.SetBackdropBorderColor, frame, 0, 0, 0, 0.8)
    end
end

-- Restyles every bar from the Home tab setting. Runs at login and whenever
-- the setting changes.
function AR.RefreshElvUISkins()
    if not AR.BarManager then return end
    for _, bar in pairs(AR.BarManager.bars) do
        local framed = AV.ShownBorder(bar.config) ~= nil
        local clear = AR.ThinEdgeAlpha(bar.config) == 0
        AR.SkinFrameForElvUI(bar.frame, NS:MatchElvUI(), framed, clear)
        bar:RefreshLock()
        if not bar:IsUnlocked() then AR.SkinFrameForElvUI(bar.frame, NS:MatchElvUI(), framed, clear) end
    end
end

-- Returns true when the note about ElvUI's own class and power bars
-- applies: ElvUI is loaded and the ElvUI look is on.
function AR.ShowElvUINote()
    return NS.IsElvUILoaded() and NS:MatchElvUI()
end
