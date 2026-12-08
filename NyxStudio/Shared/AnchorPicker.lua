-- NyxStudio/Shared/AnchorPicker.lua
-- Last updated: December 3, 2026 10:02pm Pacific
--
-- The "hover to identify, click to anchor" tool behind the "Pick Anchor
-- Target..." buttons on the Themes, Cast Bar, Resource Bars and Cooldowns
-- tabs. While picking, a tooltip names the frame under the cursor.
-- Left-click picks that frame, right-click or Escape cancels.
-- AnchorSupport.lua holds the frame lookup and offset math used with it.

local ADDON_NAME, NS = ...
NS.AV = NS.AV or {}
local AV = NS.AV

--------------------------------------------------------------------------
-- Frame names
-- A frame is identified by its global name. A frame without one is
-- identified by its nearest named ancestor, because the game has no other
-- way to say what an unnamed frame is.
--------------------------------------------------------------------------

-- Friendly labels for well-known frames of the default Blizzard UI. A
-- frame name that is not listed here, including every frame created by
-- another addon, is shown as its global name.
local PRETTY_NAMES = {
    UIParent = "Screen",
    WorldFrame = "Game World (screen)",
    Minimap = "Minimap",
    MinimapCluster = "Minimap Cluster",
    PlayerFrame = "Player Frame",
    TargetFrame = "Target Frame",
    FocusFrame = "Focus Frame",
    PetFrame = "Pet Frame",
    PartyFrame = "Party Frame",
    ChatFrame1 = "Chat Frame 1",
    MainMenuBar = "Main Action Bar",
    MainActionBar = "Main Action Bar",
    MultiBarBottomLeft = "Action Bar 2 (Bottom Left)",
    MultiBarBottomRight = "Action Bar 3 (Bottom Right)",
    MultiBarRight = "Action Bar 4 (Right)",
    MultiBarLeft = "Action Bar 5 (Left)",
    BuffBarCooldownViewer = "Game's Buff Bars",
    NyxStudioBuffBarArea = "Game's Buff Bars",
    BuffIconCooldownViewer = "Game's Buff Icons",
    EssentialCooldownViewer = "Game's Essential Cooldowns",
    UtilityCooldownViewer = "Game's Utility Cooldowns",
}

-- Returns the friendly label for a frame name, or the name itself when
-- PRETTY_NAMES has no entry for it. A common spot key ("@Minimap", see
-- AV.SMART_ANCHORS) shows its label and the frame it finds right now.
local function PrettyName(name)
    local e = AV.SmartAnchorEntry and AV.SmartAnchorEntry(name)
    if e then
        local _, found = AV.ResolveSmartAnchor(name)
        return found and (e.label .. ", any UI (now " .. (PRETTY_NAMES[found] or found) .. ")") or (e.label .. ", any UI")
    end
    return PRETTY_NAMES[name] or name
end
AV.AnchorPickerPrettyName = PrettyName -- shared so every tool's anchor label shows the same name

-- Walks up from `frame` to the nearest frame that has a global name.
-- Returns that name and the frame that owns it, or nil, nil when nothing
-- in the parent chain is named. The result can be a larger container than
-- the widget under the cursor (for example a whole action bar whose
-- buttons are unnamed).
local function NearestNamedAncestor(frame)
    local f = frame
    local guard = 0 -- stops the walk if the parent chain is malformed or loops
    while f and guard < 64 do
        local name = f.GetName and f:GetName()
        if name and name ~= "" then return name, f end
        f = f.GetParent and f:GetParent()
        guard = guard + 1
    end
    return nil, nil
end
AV.AnchorPickerNearestNamedAncestor = NearestNamedAncestor -- shared so tests can call it

--------------------------------------------------------------------------
-- Picking state
-- The click is not caught with a full-screen frame: a mouse-enabled
-- overlay would be the topmost frame everywhere and hide what is under
-- it. A tracker frame that ignores the mouse polls the cursor instead.
--------------------------------------------------------------------------

local AnchorPicker = {}
AV.AnchorPicker = AnchorPicker

-- tracker: the frame whose OnUpdate does the polling, created on first Show.
-- activeOpts: the options of the pick in progress, nil when idle.
-- lastHoverName: the frame name the tooltip is showing.
-- lastLeftDown, lastRightDown: the mouse button states on the previous
-- frame, compared with the current ones to detect a new press.
local tracker
local activeOpts
local lastHoverName
local lastLeftDown, lastRightDown = false, false

-- Ends picking mode: hides the tracker and the tooltip and clears the state.
local function StopPicking()
    if tracker then tracker:Hide() end
    activeOpts = nil
    lastHoverName = nil
    if GameTooltip then GameTooltip:Hide() end
end

-- Returns the name of the named frame under the cursor. Returns nil when
-- nothing is under the cursor, when nothing in its parent chain has a
-- name, or when it resolves to excludeFrame.
local function FindFrameUnderCursor(excludeFrame)
    -- GetMouseFoci returns a table of the frames under the cursor, topmost
    -- first. GetMouseFocus is the older single-frame call, used when
    -- GetMouseFoci does not exist.
    local focus
    if type(GetMouseFoci) == "function" then
        local foci = GetMouseFoci()
        focus = foci and foci[1]
    elseif type(GetMouseFocus) == "function" then
        focus = GetMouseFocus()
    end
    if not focus then return nil end

    local name, namedFrame = NearestNamedAncestor(focus)
    if not name then return nil end
    if excludeFrame and namedFrame == excludeFrame then return nil end
    return name
end

--------------------------------------------------------------------------
-- Public interface
--------------------------------------------------------------------------

-- Starts picking mode. opts:
--   excludeFrame: a frame that cannot be picked (for example the piece
--                 being anchored, so it cannot be anchored to itself).
--   onPick(frameName, displayName): called on left-click with the picked
--                 frame's global name and its friendly label (the two are
--                 the same unless PRETTY_NAMES has an entry).
function AnchorPicker:Show(opts)
    activeOpts = opts or {}
    lastHoverName = nil
    -- The button states start from what is held right now, so a button
    -- still down from the click that opened the picker does not count as
    -- a new press on the next frame.
    lastLeftDown = (type(IsMouseButtonDown) == "function") and IsMouseButtonDown("LeftButton") or false
    lastRightDown = (type(IsMouseButtonDown) == "function") and IsMouseButtonDown("RightButton") or false

    if not tracker then
        tracker = CreateFrame("Frame", "NyxStudioAnchorPickerTracker", UIParent)
        -- The tracker never enables the mouse. If it did, it would be in
        -- the frame stack GetMouseFoci scans and would hide whatever is
        -- under the cursor. It exists only to run OnUpdate and OnHide.
        tracker:Hide()
        tracker:SetScript("OnUpdate", function()
            -- Refresh the tooltip when the hovered frame changes.
            local name = FindFrameUnderCursor(activeOpts and activeOpts.excludeFrame)
            if name ~= lastHoverName then
                lastHoverName = name
                if name and GameTooltip then
                    GameTooltip:SetOwner(UIParent, "ANCHOR_CURSOR")
                    if GameTooltip.ClearLines then GameTooltip:ClearLines() end
                    local pretty = PrettyName(name)
                    GameTooltip:AddLine(pretty, 1, 1, 1)
                    if pretty ~= name then
                        GameTooltip:AddLine(name, 0.7, 0.7, 0.7)
                    end
                    GameTooltip:AddLine("Left-click: anchor here.  Right-click or Esc: cancel.", 0.2, 1, 0.2)
                    GameTooltip:Show()
                elseif GameTooltip then
                    GameTooltip:Hide()
                end
            end

            if type(IsMouseButtonDown) ~= "function" then return end

            -- A new left press picks the frame under the cursor.
            local leftDown = IsMouseButtonDown("LeftButton")
            if leftDown and not lastLeftDown then
                lastLeftDown = leftDown
                local pickedName = FindFrameUnderCursor(activeOpts and activeOpts.excludeFrame)
                if pickedName then
                    local cb = activeOpts and activeOpts.onPick
                    -- A frame that stands for a common spot (ElvUI's main
                    -- bar, the default minimap) is saved as that spot, so
                    -- the choice carries over to another UI setup.
                    pickedName = (AV.SmartAnchorFor and AV.SmartAnchorFor(pickedName)) or pickedName
                    local pretty = PrettyName(pickedName)
                    StopPicking()
                    if cb then cb(pickedName, pretty) end
                end
                return
            end
            lastLeftDown = leftDown

            -- A new right press cancels.
            local rightDown = IsMouseButtonDown("RightButton")
            if rightDown and not lastRightDown then
                StopPicking()
                return
            end
            lastRightDown = rightDown
        end)
        -- Clears the state when the game hides the tracker on Escape.
        tracker:SetScript("OnHide", function()
            activeOpts = nil
            lastHoverName = nil
            if GameTooltip then GameTooltip:Hide() end
        end)

        -- Escape hides the tracker, which cancels the pick (NS.UI.CloseOnEscape).
        NS.UI.CloseOnEscape("NyxStudioAnchorPickerTracker")
    end

    tracker:Show()
end

-- Cancels a pick in progress without calling onPick. A caller uses this
-- when the window that started the pick is closed.
function AnchorPicker:Cancel()
    StopPicking()
end

-- Returns true while picking mode is active.
function AnchorPicker:IsPicking()
    return tracker ~= nil and tracker:IsShown()
end

-- Returns the tracker frame (nil before the first Show). Used by tests.
AnchorPicker._GetTracker = function() return tracker end
