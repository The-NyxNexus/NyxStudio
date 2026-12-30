-- NyxStudio/ReleaseNotes.lua
-- Last updated: December 29, 2026 11:49pm Pacific
--
-- What changed in each version, for players. NyxNexus's what's new
-- window (NyxGuide.lua) shows the entries newer than the version a player
-- saw last. To add a version: put a new entry at the top with its
-- version (the same as ## Version in the .toc), the date, and short
-- plain lines under new and fixed (either list can be left out).

local ADDON_NAME, NS = ...

NS.ReleaseNotes = {
    {
        version = "1.1.1",
        date = "December 30, 2026",
        fixed = {
            "Ready for patch 12.2: the game no longer calls NyxStudio out of date there.",
            "On 12.2, a bar's spark follows its Spark shows setting again, and no message about it appears in chat.",
            "The Nyx HUD page now lists the designed HUDs on your other specs.",
        },
    },
    {
        version = "1.1.0",
        date = "December 29, 2026",
        new = {
            "40 premade HUDs, one designed for each spec, from The Blood Well to Moonlight and Roses: your resource, attacks, procs, defensives and a cast bar in one compact block, in three sizes. Pick Nyx HUD, Set it up, then Designed.",
            "A redesigned window: your tools on the left, a live preview on top, and changes that save as you go.",
            "Move Mode: drag any piece on your screen, pull a handle to size it, snap pieces together, and move several as a group.",
            "More of your resources: Blood's Bone Shield and Vengeance's Soul Fragments as pips, a Souls bar for Devourer, and liquid and animated painted fills for any bar.",
            "Buffs and abilities, rebuilt: each buff can stay with the game, be an icon, or be a NyxStudio bar, and ability icons show when you can press them. New Blaze glow: flames behind the spell you never want to miss, in your color, size and brightness.",
            "Pip Studio: drag a pip in the preview to reposition it, and pull its corner to resize it.",
        },
        fixed = {
            "Many small fixes to trackers, proc glows, cooldown numbers and Soul Fragments, and a much smaller download.",
            "If you used 1.0: the still painted bar fills are gone and the painted pips were narrowed to the best 36. A bar that used a removed fill shows its plain fill, and chat tells you which.",
        },
    },
    {
        version = "1.0.0",
        date = "December 7, 2026",
        new = {
            "First public release: Cast Bar, Resource Bars, Pip Studio, Buffs & Cooldowns, Themes, Texture Viewer and Model Viewer.",
            "Includes NyxStudio Index (search lists) and NyxStudio Resource Art (74 painted pip designs).",
        },
    },
}
