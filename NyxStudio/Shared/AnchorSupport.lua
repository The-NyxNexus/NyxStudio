-- NyxStudio/Shared/AnchorSupport.lua
-- Last updated: November 15, 2026 8:23pm Pacific
--
-- Shared logic for anchoring a piece or bar to a frame that is already on
-- screen. It turns a saved frame name back into a live frame, falling back
-- to the screen when that frame is missing, and it stores positions as a
-- fraction of the anchor target's size so a layout keeps its place on
-- another screen size or UI scale. Used by the Themes, Cast Bar, Resource
-- Bars and Cooldowns tools. AnchorPicker.lua is the picking tool.

local ADDON_NAME, NS = ...
NS.AV = NS.AV or {}
local AV = NS.AV

--------------------------------------------------------------------------
-- Frame resolution
--------------------------------------------------------------------------

-- Returns the live frame with this global name, or nil when there is no
-- usable frame by that name.
local function LiveFrame(name)
    local frame = _G[name]
    if type(frame) ~= "table" then return nil end
    -- Checks that the global is a usable frame and not an unrelated table
    -- that shares the name. The pcall covers a table whose GetWidth
    -- raises an error.
    local ok, w = pcall(function() return frame.GetWidth and frame:GetWidth() end)
    if not ok or not w or not frame.GetPoint then return nil end
    return frame
end

--------------------------------------------------------------------------
-- Common spots
-- A common spot is a place every UI has, such as the minimap or the main
-- action bar, saved as a key that starts with "@" instead of one frame
-- name. The key is looked up each time from a list of the frames the
-- default UI and the common UI addons use for that place (ElvUI,
-- Bartender4, Dominos, Shadowed Unit Frames), so a piece or bar lands in
-- the same place on any setup. The first listed frame that is on screen
-- wins; when none is on screen, the first one that exists is used.
--------------------------------------------------------------------------

AV.SMART_ANCHORS = {
    { key = "@Minimap", label = "Minimap",
      frames = { "Minimap" },
      also = { "MinimapCluster", "MMHolder", "ElvUI_MinimapHolder", "MinimapBackdrop" } },
    { key = "@ActionBar1", label = "Main action bar",
      frames = { "ElvUI_Bar1", "BT4Bar1", "DominosFrame1", "MainActionBar", "MainMenuBar" } },
    { key = "@PlayerFrame", label = "Player frame",
      frames = { "ElvUF_Player", "SUFUnitplayer", "PlayerFrame" } },
    { key = "@TargetFrame", label = "Target frame",
      frames = { "ElvUF_Target", "SUFUnittarget", "TargetFrame" } },
}

-- Returns the common spot entry for a key, or nil.
function AV.SmartAnchorEntry(key)
    if type(key) ~= "string" or key:sub(1, 1) ~= "@" then return nil end
    for _, e in ipairs(AV.SMART_ANCHORS) do
        if e.key == key then return e end
    end
    return nil
end

-- Returns true when a saved anchor name is a common spot key.
function AV.IsSmartAnchor(name)
    return AV.SmartAnchorEntry(name) ~= nil
end

-- Returns the common spot key for a picked frame name, or nil when the
-- frame is not one of the listed frames. Picking ElvUI's main bar (or
-- the default one) saves "@ActionBar1", so the choice carries over to a
-- setup with another bar addon.
function AV.SmartAnchorFor(frameName)
    if type(frameName) ~= "string" or frameName == "" then return nil end
    for _, e in ipairs(AV.SMART_ANCHORS) do
        for _, n in ipairs(e.frames) do
            if n == frameName then return e.key end
        end
        for _, n in ipairs(e.also or {}) do
            if n == frameName then return e.key end
        end
    end
    return nil
end

-- Returns the live frame for a common spot key and its global name, or
-- nil when none of its frames exists.
function AV.ResolveSmartAnchor(key)
    local e = AV.SmartAnchorEntry(key)
    if not e then return nil end
    local first, firstName
    for _, n in ipairs(e.frames) do
        local f = LiveFrame(n)
        if f then
            local ok, visible = pcall(function() return f.IsVisible and f:IsVisible() end)
            if ok and visible then return f, n end
            if not first then first, firstName = f, n end
        end
    end
    return first, firstName
end

-- Returns the label shown for a saved anchor name: a common spot's
-- label, the friendly name of a known frame, or the name itself.
function AV.AnchorLabel(name)
    local e = AV.SmartAnchorEntry(name)
    if e then return e.label end
    if AV.AnchorPickerPrettyName then return AV.AnchorPickerPrettyName(name) end
    return name
end

-- Returns the live frame for a saved anchor frame name, or nil when it
-- cannot be resolved (the owning addon is not loaded, the frame does not
-- exist yet, or the name is wrong). A common spot key ("@Minimap") is
-- looked up from its list (AV.SMART_ANCHORS). A nil or empty name means
-- "anchor to the screen" and also returns nil, so callers check for that
-- case before calling. Most callers use AV.ResolveAnchorTarget below
-- instead.
function AV.ResolveNamedFrame(name)
    if type(name) ~= "string" or name == "" then return nil end
    if name:sub(1, 1) == "@" then return (AV.ResolveSmartAnchor(name)) end
    return LiveFrame(name)
end

--------------------------------------------------------------------------
-- Fractional offsets
-- An offset is stored as a fraction of the anchor target's width and
-- height and multiplied by the target's current size when applied, so it
-- keeps its place on another resolution, UI scale or resized target.
--------------------------------------------------------------------------

-- Converts a pixel offset (x, y) into fractions of the target's width and
-- height (UIParent's for a screen anchor). Returns xFrac, yFrac. A missing
-- or zero target size gives 0, because dividing by zero would produce a
-- value that breaks the next SetPoint call.
function AV.DeriveFracOffset(x, y, targetW, targetH)
    local xFrac = (targetW and targetW > 0) and ((x or 0) / targetW) or 0
    local yFrac = (targetH and targetH > 0) and ((y or 0) / targetH) or 0
    return xFrac, yFrac
end

-- Converts stored fractions back into a pixel offset for the target's
-- current size. Returns x, y.
function AV.ApplyFracOffset(xFrac, yFrac, targetW, targetH)
    return (xFrac or 0) * (targetW or 0), (yFrac or 0) * (targetH or 0)
end

--------------------------------------------------------------------------
-- Resolving a configured anchor
--------------------------------------------------------------------------

-- Finds the frame a piece or bar is anchored to. cfg is any config table
-- that uses the shared anchor fields:
--   anchorFrameName: nil or "" means the screen (UIParent). Otherwise the
--                    global name of the target frame, as chosen with the
--                    anchor picker.
--   x, y:            the pixel offset last applied, kept so the edit boxes
--                    have a readable number to show.
--   xFrac, yFrac:    the offset as fractions of the target's size. This is
--                    the value positions are computed from. When it is
--                    missing it is derived here from x and y, so a config
--                    that holds only pixel offsets works as it is.
-- Returns target, lost:
--   target: the frame to anchor to. UIParent for a screen anchor, and also
--           when a named anchor cannot be resolved.
--   lost:   true only when a named anchor is set but cannot be resolved.
function AV.ResolveAnchorTarget(cfg)
    local target, lost

    if cfg.anchorFrameName and cfg.anchorFrameName ~= "" then
        target = AV.ResolveNamedFrame(cfg.anchorFrameName)
        lost = (target == nil)
        if lost then target = UIParent end
    else
        target = UIParent
        lost = false
    end

    if cfg.xFrac == nil or cfg.yFrac == nil then
        local tw, th = target:GetWidth(), target:GetHeight()
        cfg.xFrac, cfg.yFrac = AV.DeriveFracOffset(cfg.x or 0, cfg.y or 0, tw, th)
    end

    return target, lost
end

--------------------------------------------------------------------------
-- Reading a dragged position
-- While a frame is dragged the game re-anchors it to the screen, so the
-- offset it reports afterwards is from the screen, not from the frame it
-- is attached to. AV.OffsetOnTarget measures the offset from where the
-- two frames are drawn, and AV.SaveDraggedOffset writes it into the
-- settings.
--------------------------------------------------------------------------

-- Returns the x and y of a named point of the rectangle l, b, w, h.
local function PointOfRect(l, b, w, h, point)
    point = point or "CENTER"
    local x = l + w / 2
    local y = b + h / 2
    if point:find("LEFT", 1, true) then x = l elseif point:find("RIGHT", 1, true) then x = l + w end
    if point:find("BOTTOM", 1, true) then y = b elseif point:find("TOP", 1, true) then y = b + h end
    return x, y
end

-- Returns the offset that puts frame's point where it is drawn now when
-- it is anchored to target's relativePoint, or nil when either frame has
-- no readable place on screen.
function AV.OffsetOnTarget(frame, target, point, relativePoint)
    local ok, x, y = pcall(function()
        local fl, fb, fw, fh = frame:GetScaledRect()
        local tl, tb, tw, th = target:GetScaledRect()
        local scale = frame:GetEffectiveScale()
        if not (fl and fb and fw and fh and tl and tb and tw and th and scale and scale > 0) then return nil end
        local fx, fy = PointOfRect(fl, fb, fw, fh, point)
        local tx, ty = PointOfRect(tl, tb, tw, th, relativePoint)
        return (fx - tx) / scale, (fy - ty) / scale
    end)
    if ok and type(x) == "number" and type(y) == "number" then return x, y end
    return nil
end

-- Writes where a dragged frame now sits into cfg (the shared anchor
-- fields). A frame on the screen takes the point and offset the game
-- reports. A frame attached to another frame keeps its two anchor points
-- and takes the offset measured from that frame, so it stays where it was
-- dropped and follows its target. Returns the anchor target.
function AV.SaveDraggedOffset(frame, cfg)
    local point, relativeTo, relativePoint, x, y = frame:GetPoint(1)
    local target = AV.ResolveAnchorTarget(cfg)
    local onScreen = target == UIParent and (relativeTo == nil or relativeTo == UIParent)
    local ox, oy
    if not onScreen then
        ox, oy = AV.OffsetOnTarget(frame, target, cfg.point or "CENTER", cfg.relativePoint or "CENTER")
    end
    if ox then
        cfg.point, cfg.relativePoint = cfg.point or "CENTER", cfg.relativePoint or "CENTER"
        cfg.x, cfg.y = ox, oy
    else
        cfg.point = point or cfg.point
        cfg.relativePoint = relativePoint or cfg.relativePoint
        cfg.x, cfg.y = x or 0, y or 0
    end
    cfg.xFrac, cfg.yFrac = AV.DeriveFracOffset(cfg.x, cfg.y, target:GetWidth(), target:GetHeight())
    return target
end

--------------------------------------------------------------------------
-- Anchor points
-- The nine anchor point names in grid order. The "point on this piece" and
-- "point on the target" choices of every tool read this one list.
--------------------------------------------------------------------------
AV.AnchorPointOptions = {
    "TOPLEFT", "TOP", "TOPRIGHT",
    "LEFT", "CENTER", "RIGHT",
    "BOTTOMLEFT", "BOTTOM", "BOTTOMRIGHT",
}
