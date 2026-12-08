-- NyxStudio/Shared/Layers.lua
-- Last updated: November 29, 2026 11:19pm Pacific
--
-- One wording for what a thing on screen draws in front of, used by every
-- tool: a "Layer" menu (the game's frame strata under plain names) and,
-- where a tool orders its own things, the four buttons "Bring to front",
-- "Bring forward", "Send backward" and "Send to back".

local ADDON_NAME, NS = ...
NS.AV = NS.AV or {}
local AV = NS.AV

-- The choices of the Layer menu, from back to front. value is the frame
-- strata a choice sets.
AV.LAYER_CHOICES = {
    { value = "BACKGROUND", text = "Behind the game's interface" },
    { value = "MEDIUM", text = "With the game's interface" },
    { value = "HIGH", text = "Above the game's interface" },
    { value = "TOOLTIP", text = "Above everything" },
}

AV.LAYER_LABEL = "Layer"
AV.LAYER_TIP = "What this draws in front of. Behind the game's interface: under your action bars, unit frames and windows. With it: among them, like the game's own bars. Above it: over them, but under menus and tooltips. Above everything: over menus and tooltips too."

-- Names of the four ordering buttons, in the order they are shown.
AV.LAYER_BUTTONS = { "Bring to front", "Bring forward", "Send backward", "Send to back" }

-- Which menu choice a frame strata belongs to. A strata the menu does
-- not offer reads as its nearest choice, so a setting saved before the
-- menu existed still shows; it is kept as saved until another is picked.
local CHOICE_OF = {
    BACKGROUND = "BACKGROUND", LOW = "MEDIUM", MEDIUM = "MEDIUM",
    HIGH = "HIGH", DIALOG = "HIGH",
    FULLSCREEN = "TOOLTIP", FULLSCREEN_DIALOG = "TOOLTIP", TOOLTIP = "TOOLTIP",
}

-- Returns the menu choice for a saved strata (fallback, or "MEDIUM",
-- when it is nil or unknown).
function AV.LayerChoice(strata, fallback)
    return CHOICE_OF[strata or ""] or CHOICE_OF[fallback or ""] or "MEDIUM"
end

-- Returns the text of the menu choice a strata belongs to.
function AV.LayerName(strata, fallback)
    local v = AV.LayerChoice(strata, fallback)
    for _, c in ipairs(AV.LAYER_CHOICES) do
        if c.value == v then return c.text end
    end
end

-- Puts a frame on a saved strata (fallback, or "MEDIUM", when it is nil
-- or not a strata a frame can use).
function AV.ApplyLayer(frame, strata, fallback)
    if not (frame and frame.SetFrameStrata) then return end
    if not CHOICE_OF[strata or ""] then strata = CHOICE_OF[fallback or ""] and fallback or "MEDIUM" end
    pcall(frame.SetFrameStrata, frame, strata)
end

-- Builds the Layer menu. get() returns the saved strata (or nil) and
-- set(strata) saves a picked one. Returns the dropdown.
function AV.LayerDropdown(parent, width, get, set, fallback)
    local UI = NS.UI
    local dd = UI.Dropdown(parent, width or 220, AV.LAYER_CHOICES, function()
        return AV.LayerChoice(get(), fallback)
    end, set)
    UI.Tooltip(dd, AV.LAYER_LABEL, AV.LAYER_TIP)
    return dd
end
