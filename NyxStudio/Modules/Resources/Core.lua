-- NyxStudio/Modules/Resources/Core.lua
-- Last updated: December 6, 2026 11:49pm Pacific
--
-- Starts the Resource Bars tool: sets up the per-character saved settings
-- (NyxStudioResourcesDB), builds the saved bars at login, and joins Move
-- mode, test values, the ElvUI look and the Viewer's "Use for" menu. Also
-- holds the add, delete and apply steps the tab uses. When the tool is
-- turned off on the Home tab, nothing is set up.

local ADDON_NAME, NS = ...
local AV = NS.AV
local AR = NS:Module("resources")

--------------------------------------------------------------------------
-- Saved settings
-- NyxStudioResourcesDB is per character, because which bars make sense
-- depends on the class. Shape: { bars = { [id] = settings }, nextId = n,
-- groups = { [gid] = { id, name, sizeTogether, scale } }, nextGroupId }.
-- A bar in a group has groupId set to the group's id.
--------------------------------------------------------------------------

-- Creates the saved table and any missing parts, and stores it as AR.db.
function AR.InitDB()
    if type(NyxStudioResourcesDB) ~= "table" then NyxStudioResourcesDB = {} end
    local db = NyxStudioResourcesDB
    if type(db.bars) ~= "table" then db.bars = {} end
    db.nextId = tonumber(db.nextId) or 0
    if type(db.groups) ~= "table" then db.groups = {} end
    db.nextGroupId = tonumber(db.nextGroupId) or 0
    for gid, g in pairs(db.groups) do
        if type(g) ~= "table" then
            db.groups[gid] = nil
        else
            g.id = g.id or gid
            g.name = (type(g.name) == "string" and g.name ~= "") and g.name or ("Group " .. tostring(gid))
            g.sizeTogether = g.sizeTogether ~= false
            g.scale = math.max(AR.GROUP_SCALE_MIN, math.min(AR.GROUP_SCALE_MAX, tonumber(g.scale) or 1))
            if tonumber(g.id) and tonumber(g.id) > db.nextGroupId then db.nextGroupId = tonumber(g.id) end
        end
    end
    -- The ElvUI look is one Home tab setting now; a copied value turns it on
    -- there and is dropped here.
    if db.matchElvUI ~= nil then NS:CarryElvUI(db.matchElvUI) end
    db.matchElvUI = nil
    for id, cfg in pairs(db.bars) do
        if type(cfg) == "table" then
            cfg.id = cfg.id or id
            AR.FillConfigDefaults(cfg)
            -- Targets saved under an older frame name point at the new one.
            cfg.anchorFrameName = NS.CurrentFrameName(cfg.anchorFrameName)
            local n = tonumber(cfg.id)
            if n and n > db.nextId then db.nextId = n end
            if cfg.groupId ~= nil and not db.groups[cfg.groupId] then cfg.groupId = nil end
        end
    end
    AR.db = db
    return db
end

-- Returns the next unused bar id and records it.
function AR.NextBarID()
    AR.db.nextId = (AR.db.nextId or 0) + 1
    return AR.db.nextId
end

--------------------------------------------------------------------------
-- Adding, deleting and applying bars
--------------------------------------------------------------------------

-- Creates a bar with default settings, saves it, shows it and returns
-- its id.
-- The first main resource of the spec being played, or nil.
function AR.PlayerMainResource()
    if type(GetSpecialization) ~= "function" or type(GetSpecializationInfo) ~= "function" then return nil end
    local okIndex, index = pcall(GetSpecialization)
    if not okIndex or not index then return nil end
    local okID, specID = pcall(GetSpecializationInfo, index)
    local entry = okID and specID and AR.SPEC_RESOURCES and AR.SPEC_RESOURCES[specID]
    return entry and entry.main and entry.main[1] or nil
end

function AR.NewBar()
    local id = AR.NextBarID()
    local cfg = AR.CreateDefaultBarConfig(id)
    cfg.name = "Bar " .. id
    cfg.resource = AR.PlayerMainResource() or cfg.resource
    AR.db.bars[id] = cfg
    AR.BarManager:CreateBar(cfg)
    AR.RegisterAssetTargets()
    return id
end

-- How far below a bar its copy sits, so both show.
AR.COPY_SHIFT = 24

-- Creates a copy of the bar with this ID as it was last saved: every
-- setting the same, placed AR.COPY_SHIFT pixels lower on the same anchor
-- target and named "<name> copy". Returns the new bar's ID, or nil.
function AR.DuplicateBar(id)
    local from = AR.db.bars[id]
    if type(from) ~= "table" then return nil end
    local newID = AR.NextBarID()
    local cfg = NS.UI.Copy(from)
    cfg.id = newID
    cfg.name = (from.name or ("Bar " .. id)) .. " copy"
    AR.FillConfigDefaults(cfg)
    local target = AV.ResolveAnchorTarget(cfg)
    local x, y = AV.ApplyFracOffset(cfg.xFrac, cfg.yFrac, target:GetWidth(), target:GetHeight())
    cfg.x, cfg.y = x, y - AR.COPY_SHIFT
    cfg.xFrac, cfg.yFrac = AV.DeriveFracOffset(cfg.x, cfg.y, target:GetWidth(), target:GetHeight())
    AR.db.bars[newID] = cfg
    AR.BarManager:CreateBar(cfg)
    AR.RegisterAssetTargets()
    return newID
end

--------------------------------------------------------------------------
-- Bar sets
-- Ready-made groups of bars made to sit together, added with "Add a bar
-- set..." on the Resource Bars tab. Each bar's settings are a full bar
-- (no id); x and y are its place on the middle of the screen.
--------------------------------------------------------------------------

AR.BAR_SETS = {
    {
        name = "Nyx's Special Delivery",
        note = "Combined Stagger & Energy bar for Brewmaster monks: Energy fills toward the middle from the left, Stagger from the right.",
        bars = {
            {
                name = "Special Delivery: Energy", resource = "ENERGY", enabled = true,
                point = "CENTER", relativePoint = "CENTER", x = -90, y = -194,
                width = 173, height = 12, orientation = "HORIZONTAL", growth = "FORWARD", forceSmooth = false,
                fillColor = { 1, 0.996, 0.275, 1 }, fillColor2 = { 0.949, 0.725, 0.231, 1 }, fillBlend = true, fillOpacity = 0.75,
                bgColor = { 0.173, 0.133, 0, 0.35 },
                sparkEnabled = true, sparkShowMode = "HIDE_EMPTY", sparkSize = "REGULAR", showText = false,
                edgeStyle = "Glow", edgeSize = 12, edgeMatch = true, edgeColor = { 1, 1, 1, 1 },
                model = { kind = "FILEID", id = 165831, scale = 1.21, offsetX = -0.036, offsetY = -4.587, fillMode = "REVEAL",
                    loop = true, alpha = 1, desaturate = false, yaw = 0, pitch = 0, roll = 0, fov = 60, cameraDistance = 3 },
                badge = { show = true, shape = "ROUND", inside = "PLAIN", showRing = true, position = "START", size = 30,
                    matchBar = true, color = { 1, 0.824, 0.063, 1 }, text = "PERCENT", textSize = "MEDIUM", font = "",
                    textColor = { 1, 0.894, 0, 1 }, visibility = "ALWAYS", threshold = 73 },
            },
            {
                name = "Special Delivery: Stagger", resource = "STAGGER", enabled = true,
                point = "CENTER", relativePoint = "CENTER", x = 90, y = -194,
                width = 173, height = 12, orientation = "HORIZONTAL", growth = "REVERSE", forceSmooth = false,
                fillColor = { 1, 1, 1, 1 }, fillColor2 = { 1, 1, 1, 1 }, fillBlend = false, fillOpacity = 1,
                bgColor = { 0, 0, 0, 0.8 },
                sparkEnabled = true, sparkShowMode = "HIDE_EMPTY", sparkSize = "REGULAR", showText = false,
                edgeStyle = "Glow", edgeSize = 12, edgeMatch = true, edgeColor = { 1, 1, 1, 1 },
                model = { kind = "FILEID", id = 915803, scale = 3.76, offsetX = 0.012, offsetY = -7.938, fillMode = "NONE",
                    loop = true, alpha = 1, desaturate = false, yaw = 0, pitch = 0, roll = 0, fov = 60, cameraDistance = 3 },
                badge = { show = true, shape = "ROUND", inside = "ICON", showRing = true, position = "END", size = 30,
                    matchBar = false, color = { 0, 1, 0.596, 1 }, text = "PERCENT", textSize = "MEDIUM", font = "",
                    textColor = { 0, 1, 0.596, 1 }, visibility = "BELOW", threshold = 73 },
            },
        },
    },
}

-- Returns the label of a bar set for menus: its name and a short line on
-- what it is.
function AR.BarSetLabel(set)
    if set.name == "Nyx's Special Delivery" and not set.user and not set.devEdit then return set.name .. " (combined Stagger & Energy bar)" end
    if set.user then return set.name .. " (yours)" end
    if set.devEdit then return set.name .. " (dev edit)" end
    return set.name
end

-- Adds every bar of a bar set (an entry of AR.BAR_SETS or a saved one)
-- as new bars in a new group named after the set, each unlocked at its
-- set place on the screen. Returns the new bars' IDs and the group's id.
function AR.AddBarSet(set)
    local ids = {}
    for _, def in ipairs(type(set) == "table" and set.bars or {}) do
        local id = AR.NextBarID()
        local cfg = NS.UI.Copy(def)
        cfg.id = id
        cfg.locked = false
        cfg.anchorFrameName = nil
        AR.FillConfigDefaults(cfg)
        local w, h = UIParent:GetWidth(), UIParent:GetHeight()
        cfg.xFrac, cfg.yFrac = AV.DeriveFracOffset(cfg.x or 0, cfg.y or 0, w, h)
        cfg.groupId = nil
        AR.db.bars[id] = cfg
        AR.BarManager:CreateBar(cfg)
        ids[#ids + 1] = id
    end
    local gid
    if #ids > 0 then gid = AR.NewGroup(set.name, ids, set.sizeTogether ~= false) end
    AR.RegisterAssetTargets()
    return ids, gid
end

--------------------------------------------------------------------------
-- Groups
-- Bars that belong together (such as a bar set): they show as one entry
-- in the list, move together in Move mode, are shown, copied, deleted and
-- saved as a bar set together, and with Size together on are sized
-- together by the group's Size.
--------------------------------------------------------------------------

AR.GROUP_SCALE_MIN, AR.GROUP_SCALE_MAX = 0.5, 2

-- Returns the group with this id, or nil.
function AR.GetGroup(gid)
    return gid ~= nil and AR.db and AR.db.groups[gid] or nil
end

-- Returns the ids of a group's bars, in list order.
function AR.GroupBarIDs(gid)
    local out = {}
    if not AR.BarManager then return out end
    for _, bar in ipairs(AR.BarManager:GetOrderedBars()) do
        if bar.config.groupId == gid then out[#out + 1] = bar.config.id end
    end
    return out
end

-- Makes a group of the bars with these ids (taking them out of any other
-- group) and returns its id.
function AR.NewGroup(name, ids, sizeTogether)
    AR.db.nextGroupId = (AR.db.nextGroupId or 0) + 1
    local gid = AR.db.nextGroupId
    AR.db.groups[gid] = { id = gid, name = name or ("Group " .. gid), sizeTogether = sizeTogether ~= false, scale = 1 }
    for _, id in ipairs(ids or {}) do
        local old = AR.db.bars[id] and AR.db.bars[id].groupId
        if AR.db.bars[id] then AR.db.bars[id].groupId = gid end
        if old then AR.DropEmptyGroup(old) end
    end
    return gid
end

-- Removes a group that has no bars left.
function AR.DropEmptyGroup(gid)
    if gid ~= nil and #AR.GroupBarIDs(gid) == 0 then AR.db.groups[gid] = nil end
end

-- Puts a bar in a group (gid), or takes it out of its group (gid nil).
function AR.SetBarGroup(id, gid)
    local cfg = AR.db.bars[id]
    if not cfg then return end
    local old = cfg.groupId
    cfg.groupId = AR.GetGroup(gid) and gid or nil
    if old and old ~= cfg.groupId then AR.DropEmptyGroup(old) end
end

-- Takes every bar out of a group and removes the group.
function AR.Ungroup(gid)
    for _, id in ipairs(AR.GroupBarIDs(gid)) do AR.db.bars[id].groupId = nil end
    AR.db.groups[gid] = nil
end

-- Deletes a group and every bar in it.
function AR.DeleteGroup(gid)
    for _, id in ipairs(AR.GroupBarIDs(gid)) do AR.DeleteBar(id) end
    AR.db.groups[gid] = nil
end

-- Copies a group and its bars as they were last saved, a little lower on
-- the screen. Returns the new group's id.
function AR.DuplicateGroup(gid)
    local g = AR.GetGroup(gid)
    if not g then return nil end
    local ids = {}
    for _, id in ipairs(AR.GroupBarIDs(gid)) do
        local newID = AR.DuplicateBar(id)
        if newID then
            AR.db.bars[newID].name = AR.db.bars[id].name
            ids[#ids + 1] = newID
        end
    end
    local newG = AR.NewGroup(g.name .. " copy", ids, g.sizeTogether)
    AR.db.groups[newG].scale = g.scale
    for _, id in ipairs(ids) do AR.ApplyConfig(id) end
    return newG
end

-- Shows or hides every bar in a group.
function AR.SetGroupShown(gid, on)
    for _, id in ipairs(AR.GroupBarIDs(gid)) do
        AR.db.bars[id].enabled = on and true or false
        AR.ApplyConfig(id)
    end
end

-- Returns true when every bar in a group is shown.
function AR.GroupShown(gid)
    local ids = AR.GroupBarIDs(gid)
    for _, id in ipairs(ids) do
        if AR.db.bars[id].enabled == false then return false end
    end
    return #ids > 0
end

-- Moves every bar in a group except skipId by dx, dy pixels (the moved
-- bar is already in place) and places them again.
function AR.MoveGroup(gid, dx, dy, skipId)
    for _, id in ipairs(AR.GroupBarIDs(gid)) do
        if id ~= skipId then
            local cfg = AR.db.bars[id]
            cfg.x, cfg.y = (cfg.x or 0) + dx, (cfg.y or 0) + dy
            local target = AV.ResolveAnchorTarget(cfg)
            cfg.xFrac, cfg.yFrac = AV.DeriveFracOffset(cfg.x, cfg.y, target:GetWidth(), target:GetHeight())
            local bar = AR.BarManager:GetBar(id)
            if bar and bar.ApplyPosition then AR.Try("move the group", bar.ApplyPosition, bar) end
        end
    end
end

-- Returns the middle of bar id on screen (x, y), or nil when it is not
-- drawn.
local function BarMiddle(id)
    local bar = AR.BarManager and AR.BarManager:GetBar(id)
    local frame = bar and bar.frame
    if not frame or type(frame.GetCenter) ~= "function" then return nil end
    local x, y = frame:GetCenter()
    if type(x) ~= "number" or type(y) ~= "number" then return nil end
    return x, y
end

-- Sets a group's Size (with Size together on): every bar's width, height,
-- icon and ring and its distance from the group's middle grow or shrink
-- by the change, so the bars keep their places against each other. The
-- middles are measured on screen, so bars placed from different points
-- (the center of the screen, its right edge, a frame) scale together.
function AR.SetGroupScale(gid, scale)
    local g = AR.GetGroup(gid)
    if not g then return end
    scale = math.max(AR.GROUP_SCALE_MIN, math.min(AR.GROUP_SCALE_MAX, tonumber(scale) or 1))
    local f = scale / (g.scale or 1)
    g.scale = scale
    if math.abs(f - 1) < 1e-6 then return end
    local ids = AR.GroupBarIDs(gid)
    -- Where each bar's middle is now, on screen when it can be measured.
    local mids, onScreen = {}, true
    for _, id in ipairs(ids) do
        local x, y = BarMiddle(id)
        if not x then onScreen = false; break end
        mids[id] = { x, y }
    end
    if not onScreen then
        for _, id in ipairs(ids) do
            local cfg = AR.db.bars[id]
            mids[id] = { cfg.x or 0, cfg.y or 0 }
        end
    end
    local cx, cy = 0, 0
    for _, id in ipairs(ids) do cx, cy = cx + mids[id][1], cy + mids[id][2] end
    cx, cy = cx / math.max(1, #ids), cy / math.max(1, #ids)
    for _, id in ipairs(ids) do
        local cfg = AR.db.bars[id]
        cfg.width = math.max(1, math.floor((cfg.width or 200) * f + 0.5))
        cfg.height = math.max(1, math.floor((cfg.height or 22) * f + 0.5))
        if type(cfg.badge) == "table" and cfg.badge.size then
            cfg.badge.size = math.max(AR.BADGE_MIN_SIZE, math.min(AR.BADGE_MAX_SIZE, math.floor(cfg.badge.size * f + 0.5)))
        end
        local wantX = cx + (mids[id][1] - cx) * f
        local wantY = cy + (mids[id][2] - cy) * f
        if onScreen then
            -- Resize first (a bar placed by an edge moves its middle when
            -- it grows), then shift it by what is left.
            AR.ApplyConfig(id)
            local nx, ny = BarMiddle(id)
            nx, ny = nx or mids[id][1], ny or mids[id][2]
            cfg.x, cfg.y = (cfg.x or 0) + (wantX - nx), (cfg.y or 0) + (wantY - ny)
        else
            cfg.x, cfg.y = wantX, wantY
        end
        local target = AV.ResolveAnchorTarget(cfg)
        cfg.xFrac, cfg.yFrac = AV.DeriveFracOffset(cfg.x, cfg.y, target:GetWidth(), target:GetHeight())
        AR.ApplyConfig(id)
    end
end

--------------------------------------------------------------------------
-- Saved bar sets
-- A player's own bar sets, saved from a group with "Save as bar set..."
-- and kept for the whole account in NyxStudioDB.barSets (any class can
-- add any set).
--------------------------------------------------------------------------

-- Returns the list of saved bar sets (made when missing).
function AR.UserBarSets()
    local db = NS.GetDB and NS:GetDB()
    if type(db) ~= "table" then return {} end
    if type(db.barSets) ~= "table" then db.barSets = {} end
    return db.barSets
end

-- Returns the developer's saved edits of the built-in bar sets (name ->
-- set), made when missing.
function AR.DevBarSets()
    local db = NS.GetDB and NS:GetDB()
    if type(db) ~= "table" then return {} end
    if type(db.dev) ~= "table" then db.dev = {} end
    if type(db.dev.barSets) ~= "table" then db.dev.barSets = {} end
    return db.dev.barSets
end

-- Returns every bar set to offer: the built-in ones (a developer's edit
-- of one in its place, marked devEdit = true, until it is written into
-- the addon), then the saved ones (each marked user = true).
function AR.AllBarSets()
    local out = {}
    local dev = AR.DevBarSets()
    for _, set in ipairs(AR.BAR_SETS) do
        local edit = dev[set.name]
        if type(edit) == "table" and type(edit.bars) == "table" then
            edit.devEdit, edit.note = true, edit.note or set.note
            out[#out + 1] = edit
        else
            out[#out + 1] = set
        end
    end
    for _, set in ipairs(AR.UserBarSets()) do
        if type(set) == "table" and type(set.bars) == "table" then
            set.user = true
            out[#out + 1] = set
        end
    end
    return out
end

-- Fields of a bar that a bar set does not keep: what ties it to this
-- character's list.
local SET_SKIP = { id = true, groupId = true, xFrac = true, yFrac = true, locked = true, anchorFrameName = true }

-- Returns true when name is one of the built-in bar sets.
function AR.IsBuiltInBarSet(name)
    for _, set in ipairs(AR.BAR_SETS) do
        if set.name == name then return true end
    end
    return false
end

-- Saves a group as a bar set called name (replacing a saved set of that
-- name). In developer mode, a built-in set's name saves a developer edit
-- of that set instead (AR.DevBarSets), shown in its place and written
-- into the addon at the next build. Returns the set and true for a
-- developer edit.
function AR.SaveBarSet(gid, name)
    local g = AR.GetGroup(gid)
    if not g or type(name) ~= "string" or name == "" then return nil end
    local set = { name = name, sizeTogether = g.sizeTogether, bars = {} }
    for _, id in ipairs(AR.GroupBarIDs(gid)) do
        local copy = {}
        for k, v in pairs(AR.db.bars[id]) do
            if not SET_SKIP[k] then copy[k] = NS.UI.Copy(v) end
        end
        -- Its place on the screen's middle, as the set's bars are added.
        local target = AV.ResolveAnchorTarget(AR.db.bars[id])
        if target ~= UIParent then
            local bar = AR.BarManager:GetBar(id)
            local bx, by = bar and bar.frame:GetCenter()
            local ux, uy = UIParent:GetCenter()
            if bx then copy.point, copy.relativePoint, copy.x, copy.y = "CENTER", "CENTER", bx - ux, by - uy end
        end
        set.bars[#set.bars + 1] = copy
    end
    if AV.DevMode and AV.DevMode() and AR.IsBuiltInBarSet(name) then
        AR.DevBarSets()[name] = set
        return set, true
    end
    local sets = AR.UserBarSets()
    for i, old in ipairs(sets) do
        if old.name == name then
            sets[i] = set
            return set
        end
    end
    sets[#sets + 1] = set
    return set
end

-- Deletes the saved bar set called name.
function AR.DeleteBarSet(name)
    local sets = AR.UserBarSets()
    for i, set in ipairs(sets) do
        if set.name == name then
            table.remove(sets, i)
            return true
        end
    end
    return false
end

-- Removes a bar from the screen and from the saved settings (and its
-- group, once empty).
function AR.DeleteBar(id)
    local gid = AR.db.bars[id] and AR.db.bars[id].groupId
    AR.BarManager:DeleteBar(id)
    AR.db.bars[id] = nil
    if gid then AR.DropEmptyGroup(gid) end
    AR.RegisterAssetTargets()
end

-- Shows a bar's saved settings on screen after they changed, and updates
-- its "Use for" entries (its name may have changed).
function AR.ApplyConfig(id)
    AR.BarManager:ApplyBarConfig(id)
    AR.RegisterAssetTargets()
end

--------------------------------------------------------------------------
-- Move mode, test values and the ElvUI look
--------------------------------------------------------------------------

-- Unlocks every bar for dragging (on) or returns each bar to its own
-- Locked setting (off).
function AR.SetMoveMode(on)
    AR.moveMode = on and true or false
    AR.BarManager:RefreshLocks()
end

-- The Move mode panel's options for Pip Studio groups.
NS:AddMoveOption({ label = "Lock the ratio",
    get = function() return AR.MoveOptions().keepAspect end,
    set = function(on) AR.MoveOptions().keepAspect = on and true or false end,
    tip = "Resizing a pip group by a corner or edge handle keeps its width-to-height ratio." })
NS:AddMoveOption({ label = "Move individual pips",
    get = function() return AR.MoveOptions().eachPip end,
    set = function(on)
        AR.MoveOptions().eachPip = on and true or false
        if AR.BarManager then AR.BarManager:RefreshLocks() end
    end,
    tip = "On pip groups, puts a teal box on each pip: drag a pip to move it, or its corner to size it. Off, the box goes round the whole group, with handles to resize it." })

-- Shows sample values on every bar (on) or the real values (off).
function AR.SetTestMode(on)
    AR.testMode = on and true or false
    AR.BarManager:SetAllTestMode(AR.testMode)
end

--------------------------------------------------------------------------
-- "Use for" targets
-- Each bar offers two places in the Viewer's "Use for" menu: its 3D
-- background (models) and its art layer (textures).
--------------------------------------------------------------------------

local registeredTargets = {}

-- Writes a model into a bar's saved settings and shows it. A model loaded
-- by file ID is checked against the game's model list; a kind the bar cannot show is ignored.
function AR.UseModel(id, asset)
    local cfg = AR.db and AR.db.bars[id]
    if not cfg or type(asset) ~= "table" or not AR.IsUsableModelKind(asset.kind) then return end
    local function write()
        cfg.model = cfg.model or {}
        cfg.model.kind = asset.kind
        cfg.model.id = tonumber(asset.id) or 0
        AR.ApplyConfig(id)
        if AR.OnExternalChange then pcall(AR.OnExternalChange, id, "model") end
    end
    if asset.kind == "FILEID" then
        AV.ConfirmFileIDModel(tonumber(asset.id), write)
    else
        write()
    end
end

-- Registers each bar's "Use for" entry (its 3D model layer) and removes
-- the entries of bars that are gone. Bar art is not offered there; it is
-- picked on the Art sub-tab, where only bar-shaped pictures and the Nyx
-- fills are listed.
function AR.RegisterAssetTargets()
    if not AR.db then return end
    local now = {}
    for _, bar in ipairs(AR.BarManager:GetOrderedBars()) do
        local id = bar.config.id
        -- A Pip Studio group has no 3D model layer.
        if not AR.IsPipGroup(bar.config) then
        local name = bar.config.name or ("Bar " .. tostring(id))
        local modelKey = "resources:" .. tostring(id) .. ":model"
        NS:RegisterAssetTarget({
            id = modelKey,
            label = name .. " 3D model fill layer (Resource Bars)",
            accepts = { model = true },
            apply = function(asset) AR.UseModel(id, asset) end,
        })
        now[modelKey] = true
        end
    end
    for key in pairs(registeredTargets) do
        if not now[key] then NS:UnregisterAssetTarget(key) end
    end
    registeredTargets = now
end

--------------------------------------------------------------------------
-- Startup
-- OnAddonLoaded runs when the game loads NyxStudio and sets up only when
-- the tool is on. OnLogin builds the bars once the game is ready.
--------------------------------------------------------------------------

-- Sets up the saved settings and joins Move mode, test values and the
-- ElvUI look. Does nothing when the tool is off.
function AR.OnAddonLoaded()
    if AR.active then return true end
    if not NS:IsEnabled("resources") then return false end
    AR.active = true
    AR.InitDB()
    NS:RegisterMover(function(unlocked) AR.SetMoveMode(unlocked) end, "resources")
    NS:RegisterTester(function(on) AR.SetTestMode(on) end)
    -- Places every bar again once all tools have made their frames, so
    -- a bar attached to another tool's frame finds it.
    NS:RegisterReanchor(function()
        for _, bar in pairs(AR.BarManager.bars) do bar:ApplyPosition() end
    end)
    NS:OnElvUIChanged(function()
        AR.RefreshElvUISkins()
        if AR.OnElvUIChanged then pcall(AR.OnElvUIChanged) end
    end)
    return true
end

-- Builds the saved bars and their "Use for" entries.
function AR.OnLogin()
    AR.HookSlash()
    if not AR.active or AR.loggedIn then return end
    AR.loggedIn = true
    -- A failure at login is printed, because an error there may not show
    -- anywhere else.
    local ok, err = pcall(function()
        -- Pip art bars made before Pip Studio become pip groups, once.
        local AP = NS:Module("pips")
        if AP.ConvertAll then
            local moved = AP.ConvertAll()
            if #moved > 0 then
                NS.Print(("Pip Studio: %d pip art bar(s) moved from Resource Bars to the Pip Studio tab: %s."):format(#moved, table.concat(moved, ", ")))
            end
        end
        AR.BarManager:LoadFromDB(AR.db)
        if AP.ApplyHideBlizzard then AP.ApplyHideBlizzard() end
        AR.RefreshElvUISkins()
        AR.RegisterAssetTargets()
        if NS:IsMoveModeOn("resources") then AR.SetMoveMode(true) end
        if NS.testMode then AR.SetTestMode(true) end
    end)
    if not ok then NS.Print("Resource Bars could not start: " .. tostring(err)) end
end

--------------------------------------------------------------------------
-- /studio rbdebug
-- Prints two chat lines per bar (Bar:DebugLines; a third for a bar using
-- Reveal), so a problem can be reported. /studio rbtest covers|bars hides
-- one Reveal piece until the next apply, to narrow a drawing problem down;
-- /studio rbtest reload loads every bar's model again; /studio rbreveal
-- clip|covers switches how a Reveal model is cut off (a trial). Every other /studio word goes on to NyxStudio's own handler.
--------------------------------------------------------------------------

-- Prints every bar's state in chat.
function AR.PrintDebug()
    if not AR.active or not AR.BarManager then
        NS.Print("Resource Bars: the tool is off.")
        return
    end
    local bars = AR.BarManager:GetOrderedBars()
    if #bars == 0 then
        NS.Print("Resource Bars: no bars.")
        return
    end
    for _, bar in ipairs(bars) do
        local ok, lines = pcall(bar.DebugLines, bar)
        if not ok then lines = { "Resource Bars: the report failed: " .. tostring(lines) } end
        for _, line in ipairs(lines) do NS.Print(line) end
    end
end

-- Hooks "rbdebug" into the /studio command once the command exists.
function AR.HookSlash()
    if AR.slashHooked or type(SlashCmdList) ~= "table" or type(SlashCmdList["NYXSTUDIO"]) ~= "function" then return end
    AR.slashHooked = true
    local studioSlash = SlashCmdList["NYXSTUDIO"]
    SlashCmdList["NYXSTUDIO"] = function(msg)
        local word = tostring(msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
        if word == "rbdebug" then
            AR.PrintDebug()
        elseif word == "rbreveal clip" or word == "rbreveal covers" then
            local style = AR.SetRevealStyle(word == "rbreveal clip" and "CLIP" or "COVERS")
            NS.Print("Resource Bars: Reveal style is now " .. (style == "CLIP" and "clip (the model is cut off at the fill's edge; the empty bar shows your real background)" or "covers (the model shows whole; the empty bar is covered in the background color)") .. ".")
        elseif word == "rbreveal" then
            NS.Print("Resource Bars: Reveal style is " .. AR.RevealStyle():lower() .. ". Type /studio rbreveal clip or /studio rbreveal covers to switch.")
        elseif word == "rbtest reload" then
            NS.Print(("Resource Bars: loading the model again on %d bar(s)."):format(AR.ReloadAllModels()))
        elseif word == "rbtest covers" or word == "rbtest bars" then
            local what = word:match("rbtest (%a+)")
            NS.Print(("Resource Bars: hid the Reveal %s on %d bar(s) until the next change or /reload."):format(what, AR.HideRevealPieces(what)))
        else
            studioSlash(msg)
        end
    end
end
AR.HookSlash()

local bootstrap = CreateFrame("Frame")
bootstrap:RegisterEvent("ADDON_LOADED")
bootstrap:SetScript("OnEvent", function(self, event, name)
    if event == "ADDON_LOADED" then
        if name ~= ADDON_NAME then return end
        self:UnregisterEvent("ADDON_LOADED")
        if not AR.OnAddonLoaded() then return end
        if type(IsLoggedIn) == "function" and IsLoggedIn() == true then
            AR.OnLogin()
        else
            self:RegisterEvent("PLAYER_LOGIN")
        end
    elseif event == "PLAYER_LOGIN" then
        self:UnregisterEvent("PLAYER_LOGIN")
        AR.OnLogin()
    end
end)
