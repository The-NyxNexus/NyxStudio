-- NyxStudio/Shared/AnchorSupport.lua
-- Last updated: December 24, 2026 9:58pm Pacific
--
-- Shared logic for anchoring a piece or bar to a frame that is already on
-- screen. It turns a saved frame name back into a live frame, falling back
-- to the screen when that frame is missing, and it stores positions as a
-- fraction of the anchor target's size so a layout keeps its place on
-- another screen size or UI scale. Used by the Themes, Cast Bar, Resource
-- Bars and Cooldowns tools. It also gives frames their friendly names
-- (Snap's labels). The old "hover and click to pick a frame" tool
-- (AnchorPicker.lua) was removed December 20, 2026: snapping in Move mode
-- replaced it, and nothing opened it any more.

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
    -- A buff bar's spot goes by its buff's name.
    local cid = type(name) == "string" and name:match("^NyxStudioBuffSpot(%d+)$")
    if cid then return AV.BuffSpotLabel and AV.BuffSpotLabel(tonumber(cid)) or "a buff bar" end
    -- A NyxStudio piece shows the name on its Move mode box; a group, on
    -- its name tab.
    local gid = type(name) == "string" and name:match("^NyxStudioCDGroup(%d+)$")
    if gid then
        local G = NS:Module("cooldowns").Groups
        local g = G and G.Get(tonumber(gid))
        if g and g.name then return g.name end
    end
    local f = type(name) == "string" and _G[name]
    local plate = type(f) == "table" and rawget(f, "nyxMoverPlate")
    local text = plate and plate.label and plate.label:GetText()
    if text and text ~= "" then return text end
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
    -- A buff bar's spot (Modules/Cooldowns/BuffBars.lua) is made when a
    -- piece snapped to it is placed.
    local cid = name:match("^NyxStudioBuffSpot(%d+)$")
    if cid and AV.BuffSpotFrame then return AV.BuffSpotFrame(tonumber(cid)) end
    return LiveFrame(name)
end

--------------------------------------------------------------------------
-- Fractional offsets
-- An offset is stored as a fraction of the anchor target's width and
-- height, so a piece on another frame keeps its place when that frame is
-- resized.
-- For the screen the fraction is of a fixed size kept per character
-- (NyxStudioDB.screens, "Name-Realm" = { w, h }: the screen its pieces
-- were last placed on, read from the saves by AV.ReadSavedScreen, else the
-- screen the first time NyxStudio ran), not of the screen's size now. A window has another shape
-- than the full screen, and a share of its width would move each piece by
-- a different amount, away from the pieces and game frames placed by plain
-- distance (buff bars, Edit Mode). This way every piece keeps its distance
-- from the nearest edge, or from the middle (SideOf, below).
--------------------------------------------------------------------------

-- Returns the settings key of this character's screen size.
local function ScreenKey()
    local name = type(UnitName) == "function" and UnitName("player") or "Unknown"
    local realm = type(GetRealmName) == "function" and GetRealmName() or ""
    return tostring(name) .. "-" .. tostring(realm)
end

-- Returns the size offsets are shares of: the kept screen size when w and
-- h are the screen's now, else w and h.
local function BasisSize(w, h)
    if not (UIParent and w and h and w > 0 and h > 0) then return w, h end
    if math.abs(w - UIParent:GetWidth()) > 0.5 or math.abs(h - UIParent:GetHeight()) > 0.5 then return w, h end
    local db = type(NyxStudioDB) == "table" and NyxStudioDB.screens
    local kept = type(db) == "table" and db[ScreenKey()]
    if type(kept) == "table" and (tonumber(kept.w) or 0) > 0 and (tonumber(kept.h) or 0) > 0 then return kept.w, kept.h end
    return w, h
end

-- Finds the screen size this character's pieces were last placed on and
-- keeps it, when none is kept yet. Every piece saves its distance both as
-- a number (x) and as a share (xFrac), so x / xFrac is the screen's width
-- then; the size most pieces agree on wins. Runs once per login, before
-- the tools read their settings, because placing a piece rewrites x for
-- the screen in use (Core.lua, ADDON_LOADED).
function AV.ReadSavedScreen()
    local db = NS:GetDB()
    if type(db.screens) ~= "table" then db.screens = {} end
    local key = ScreenKey()
    if db.screens[key] ~= nil then return end
    local widths, heights = {}, {}
    local function Vote(votes, at, share, low, high)
        if type(at) ~= "number" or type(share) ~= "number" or math.abs(at) < 1 or share == 0 then return end
        local size = math.floor(at / share + 0.5)
        if size >= low and size <= high then votes[size] = (votes[size] or 0) + 1 end
    end
    local function Walk(t, depth, seen)
        if type(t) ~= "table" or seen[t] or depth > 8 then return end
        seen[t] = true
        local target = t.anchorFrameName
        if t.xFrac ~= nil and (target == nil or target == "" or target == "UIParent") then
            Vote(widths, t.x, t.xFrac, 700, 6000)
            Vote(heights, t.y, t.yFrac, 500, 4000)
        end
        for _, v in pairs(t) do if type(v) == "table" then Walk(v, depth + 1, seen) end end
    end
    local seen = {}
    Walk(NyxStudioResourcesDB, 0, seen)
    Walk(NyxStudioThemesDB, 0, seen)
    Walk(NyxStudioCastBarDB, 0, seen)
    local chars = type(NyxStudioCooldownsDB) == "table" and NyxStudioCooldownsDB.chars
    local plain = key:gsub("[%s%-']", "")
    for k, entry in pairs(type(chars) == "table" and chars or {}) do
        if tostring(k):gsub("[%s%-']", "") == plain then Walk(entry, 0, seen) end
    end
    local function Most(votes)
        local best, n
        for size, count in pairs(votes) do
            if not n or count > n or (count == n and size > best) then best, n = size, count end
        end
        return best
    end
    local w, h = Most(widths), Most(heights)
    if w and h then db.screens[key] = { w = w, h = h } end
end

-- Keeps the screen's size now for this character when none is kept yet.
-- Run some seconds after entering the world, once UI addons have set
-- their scale.
function AV.KeepScreenSize()
    local db = NS:GetDB()
    if type(db.screens) ~= "table" then db.screens = {} end
    local key = ScreenKey()
    local w, h = UIParent:GetWidth(), UIParent:GetHeight()
    if db.screens[key] == nil and w and h and w > 0 and h > 0 then db.screens[key] = { w = w, h = h } end
end

-- One direction (across or up) of a piece on the screen. The game and UI
-- addons hold a piece near an edge to that edge and one in the middle to
-- the middle, so a NyxStudio piece does the same when the screen's size
-- changes: its anchor point's place decides (the first third, the middle
-- third or the last), and it keeps its distance from that side. side is
-- 0 (left or bottom), 0.5 (middle) or 1 (right or top).
local function SideOf(at, size)
    local share = at / size
    return share < 1 / 3 and 0 or share > 2 / 3 and 1 or 0.5
end

-- Returns where on the screen (0, 0.5 or 1) relativePoint is, across and
-- up.
local function PointShare(relativePoint)
    local p = tostring(relativePoint or "CENTER")
    return p:find("LEFT", 1, true) and 0 or p:find("RIGHT", 1, true) and 1 or 0.5,
        p:find("BOTTOM", 1, true) and 0 or p:find("TOP", 1, true) and 1 or 0.5
end

-- Converts a pixel offset (x, y) into fractions of the target's width and
-- height (see above for the screen). Returns xFrac, yFrac. A missing
-- or zero target size gives 0, because dividing by zero would produce a
-- value that breaks the next SetPoint call. cfg (the settings the offset
-- belongs to) gives its relativePoint; on the screen the sides it is held
-- to are kept in cfg.held with the fractions they go with.
function AV.DeriveFracOffset(x, y, targetW, targetH, cfg)
    x, y = x or 0, y or 0
    local w, h = BasisSize(targetW, targetH)
    if type(cfg) == "table" then cfg.held = nil end
    if (w ~= targetW or h ~= targetH) and type(cfg) == "table" then
        local bx, by = PointShare(cfg.relativePoint)
        local sx, sy = SideOf(bx * targetW + x, targetW), SideOf(by * targetH + y, targetH)
        x = x + (bx - sx) * (targetW - w)
        y = y + (by - sy) * (targetH - h)
        cfg.held = { x / w, sx, y / h, sy }
        return x / w, y / h
    end
    local xFrac = (w and w > 0) and (x / w) or 0
    local yFrac = (h and h > 0) and (y / h) or 0
    return xFrac, yFrac
end

-- Converts stored fractions back into a pixel offset for the target's
-- current size. Returns x, y. cfg: see AV.DeriveFracOffset.
function AV.ApplyFracOffset(xFrac, yFrac, targetW, targetH, cfg)
    xFrac, yFrac = xFrac or 0, yFrac or 0
    local w, h = BasisSize(targetW, targetH)
    local x, y = xFrac * (w or 0), yFrac * (h or 0)
    if (w ~= targetW or h ~= targetH) and type(cfg) == "table" then
        local bx, by = PointShare(cfg.relativePoint)
        local sx, sy = SideOf(bx * w + x, w), SideOf(by * h + y, h)
        local held = cfg.held
        if type(held) == "table" and held[1] == xFrac and held[3] == yFrac then sx, sy = held[2], held[4] end
        x = x - (bx - sx) * (targetW - w)
        y = y - (by - sy) * (targetH - h)
    end
    return x, y
end

-- Buff bars keep a plain spot (x, y from the middle of the screen, whole
-- numbers) and the screen size it was saved on (w, h; nil for one saved
-- before December 23, 2026: the kept size). Returns the spot for the
-- screen in use, held to the same side as every other piece.
function AV.SpotNow(x, y, w, h)
    local nowW, nowH = UIParent:GetWidth(), UIParent:GetHeight()
    if not (w and h) then w, h = BasisSize(nowW, nowH) end
    if not (nowW and nowH and w and h and w > 0 and h > 0) or (w == nowW and h == nowH) then return x, y end
    local sx, sy = SideOf(w / 2 + x, w), SideOf(h / 2 + y, h)
    return math.floor(x + (sx - 0.5) * (nowW - w) + 0.5), math.floor(y + (sy - 0.5) * (nowH - h) + 0.5)
end

-- Going between full screen and a window, or changing the UI scale, places
-- everything again (after combat when one is on).
do
    local f = CreateFrame("Frame")
    local pending = false
    local function Place()
        if InCombatLockdown and InCombatLockdown() then f:RegisterEvent("PLAYER_REGEN_ENABLED"); return end
        if NS.Reanchor then NS:Reanchor() end
    end
    f:RegisterEvent("PLAYER_ENTERING_WORLD")
    pcall(f.RegisterEvent, f, "DISPLAY_SIZE_CHANGED")
    pcall(f.RegisterEvent, f, "UI_SCALE_CHANGED")
    f:SetScript("OnEvent", function(self, event)
        if event == "PLAYER_ENTERING_WORLD" then
            if C_Timer and C_Timer.After then C_Timer.After(6, AV.KeepScreenSize) else AV.KeepScreenSize() end
        elseif event == "PLAYER_REGEN_ENABLED" then
            self:UnregisterEvent(event)
            Place()
        elseif not pending and C_Timer and C_Timer.After then
            pending = true
            C_Timer.After(0.3, function() pending = false; Place() end)
        end
    end)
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
        cfg.xFrac, cfg.yFrac = AV.DeriveFracOffset(cfg.x or 0, cfg.y or 0, tw, th, cfg)
    end

    return target, lost
end

-- Places frame by cfg's points on target. Two pieces snapped to each other
-- can't both be placed: the game refuses the second, which used to leave it
-- with no place at all, so it never showed (the cast bar on December 24,
-- 2026). Such a piece now stays where it last sat properly, or goes to the
-- spot dx, dy from the screen's center, and chat says so once. The saved
-- snap is left for the player to undo. Returns true when it was placed as
-- asked. what is how chat names the piece ("The cast bar").
local loopWarned = {}
function AV.PlaceOnTarget(frame, cfg, target, what, dx, dy)
    local loops = target ~= UIParent and AV.Snap and AV.Snap.DependsOn(target, frame)
    local cx, cy
    if frame.nyxPlaced then cx, cy = frame:GetCenter() end
    frame:ClearAllPoints()
    if not loops and pcall(frame.SetPoint, frame, cfg.point or "CENTER", target, cfg.relativePoint or "CENTER", cfg.x or 0, cfg.y or 0) then
        -- Placed on what it was meant to be on (not on the screen because
        -- the target is missing).
        frame.nyxPlaced = target ~= UIParent or (cfg.anchorFrameName or "") == ""
        return true
    end
    frame:ClearAllPoints()
    if cx and cy then
        -- GetCenter and SetPoint both count in the frame's own units.
        frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx, cy)
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", dx or 0, dy or 0)
    end
    if not loopWarned[frame] then
        loopWarned[frame] = true
        local other = target.GetName and target:GetName() or "another piece"
        NS.Print(("%s and %s are snapped to each other, so only one of them can follow the other. Unsnap one (Unsnap, where its position is set)."):format(what or "A piece", AV.AnchorLabel and AV.AnchorLabel(other) or other))
    end
    return false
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
    cfg.xFrac, cfg.yFrac = AV.DeriveFracOffset(cfg.x, cfg.y, target:GetWidth(), target:GetHeight(), cfg)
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
