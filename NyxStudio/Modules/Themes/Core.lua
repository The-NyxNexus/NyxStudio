-- NyxStudio/Modules/Themes/Core.lua
-- Last updated: December 24, 2026 2:44am Pacific
--
-- Starts the Themes tool: sets up its saved settings (NyxStudioThemesDB,
-- per character), builds the saved pieces at login, joins Move mode,
-- offers every piece as a "Use for" target in the Viewer, copies pieces
-- and keeps the groups of pieces that are moved and layered as one. When the tool
-- is turned off on the Home tab it builds nothing and listens for nothing.

local ADDON_NAME, NS = ...
local AV = NS.AV
local T = NS:Module("themes")

--------------------------------------------------------------------------
-- Saved settings
-- NyxStudioThemesDB = { pieces = { <piece settings>, ... }, nextID = n,
-- groups = { { id = n, name = "...", moveTogether = true }, ... },
-- nextGroupID = n }, one table per character. Each piece's settings are
-- described in Piece.lua (T.CreateDefaultPieceConfig); a piece in a group
-- carries that group's id as groupID.
--------------------------------------------------------------------------

-- Creates the saved table and any missing fields, then exposes it as
-- T.db.
function T.InitDB()
    if type(NyxStudioThemesDB) ~= "table" then NyxStudioThemesDB = {} end
    local db = NyxStudioThemesDB
    if type(db.pieces) ~= "table" then db.pieces = {} end
    db.nextID = tonumber(db.nextID) or 1
    if type(db.groups) ~= "table" then db.groups = {} end
    db.nextGroupID = tonumber(db.nextGroupID) or 1
    -- Anchor names saved by the older addons point at the frames' current
    -- names (cast bar, resource bars, tracker bars and other pieces).
    for _, cfg in ipairs(db.pieces) do
        if type(cfg) == "table" and NS.CurrentFrameName then
            cfg.anchorFrameName = NS.CurrentFrameName(cfg.anchorFrameName)
        end
    end
    T.db = db
    return db
end

--------------------------------------------------------------------------
-- "Use for" targets
-- Every piece can take a texture or a model sent from the Viewer tab.
--------------------------------------------------------------------------

-- Returns a piece's flat art source as an art cfg (kind, value, crop,
-- turn, size, atlasCropFit), for the art picker and AV.ArtProblem.
function T.SourceArt(src)
    src = src or {}
    return {
        kind = (src.kind == "ATLAS") and "ATLAS" or "TEXTURE", value = src.value or "",
        crop = src.texCoords, turn = src.turn, atlasCropFit = src.atlasCropFit,
        nativeWidth = src.nativeWidth, nativeHeight = src.nativeHeight, fitMode = "SPAN",
    }
end

-- Returns "ATLAS" when value is the name of an atlas the game knows, and
-- "TEXTURE" for anything else: a file number, a file path, or a name
-- the game does not know.
function T.DetectArtKind(value)
    if type(value) ~= "string" or value == "" or tonumber(value) then return "TEXTURE" end
    if value:find("[/\\]") then return "TEXTURE" end
    if AV.GetAtlasInfo and AV.GetAtlasInfo(value) then return "ATLAS" end
    return "TEXTURE"
end

-- Returns the shown width and height of an art cfg's picture: its crop
-- of the file's size, turned when it is turned a quarter, or nil when
-- the game does not report the size.
function T.PictureShape(a)
    local sw, sh = AV.ArtNativeSize(a)
    if not sw or not sh or sw <= 0 or sh <= 0 then return nil end
    local c = AV.ArtUsesCrop(a) and a.crop or nil
    local cw, ch = sw, sh
    if type(c) == "table" and c[1] and c[2] and c[3] and c[4] then
        cw, ch = sw * math.abs(c[2] - c[1]), sh * math.abs(c[4] - c[3])
    end
    local turn = AV.NormalizeTurn and AV.NormalizeTurn(a.turn) or 0
    if turn == 90 or turn == 270 then cw, ch = ch, cw end
    if cw <= 0 or ch <= 0 then return nil end
    return cw, ch
end

-- Gives a piece's settings (cfg, saved or a draft) the shape of its
-- picture when a new picture is picked or its crop or turn changes, so
-- the picture is not stretched: the width stays and the height follows.
-- before and after are art cfgs (T.SourceArt). Returns true when the
-- size changed. Width and height can still be set by hand afterwards.
function T.ShapeToPicture(cfg, before, after)
    if not cfg or not after or not after.value or after.value == "" then return false end
    local function key(a)
        local c = type(a.crop) == "table" and table.concat(a.crop, ",") or ""
        return tostring(a.kind) .. ":" .. tostring(a.value) .. ":" .. c .. ":" .. tostring(a.turn)
    end
    if before and key(before) == key(after) then return false end
    local cw, ch = T.PictureShape(after)
    if not cw then return false end
    local width = cfg.width or 256
    local height = math.floor(width * ch / cw + 0.5)
    if height > 2048 then
        height = 2048
        width = math.max(4, math.floor(2048 * cw / ch + 0.5))
    end
    cfg.width, cfg.height = width, math.max(4, height)
    return true
end

-- Writes a pick (an art cfg, or a texture asset from the Viewer) into a
-- piece's flat art source: kind, value, crop (texCoords), turn, the
-- texture's size and atlasCropFit (see AV.CopyArtPick).
function T.SetSourceArt(src, pick)
    local art = AV.CopyArtPick({}, pick)
    src.kind, src.value = art.kind, art.value
    src.texCoords = AV.SanitizeCrop(art.crop)
    src.turn, src.atlasCropFit = art.turn, art.atlasCropFit
    src.nativeWidth, src.nativeHeight = art.nativeWidth, art.nativeHeight
end

-- Writes an asset from the Viewer into a piece's source table (a saved
-- one or the editor's draft). asset is { type = "texture", kind, value,
-- crop, and optionally turn, width, height, atlasCropFit } or { type =
-- "model", kind, id }.
function T.SetSourceFromAsset(src, asset)
    if asset.type == "model" then
        src.kind = "MODEL"
        if type(src.model) ~= "table" then src.model = T.CreateDefaultModelConfig() end
        src.model.kind = asset.kind
        src.model.id = tonumber(asset.id) or 0
    else
        T.SetSourceArt(src, asset)
    end
end

-- Sends an asset to the piece with this ID and saves it. A model loaded
-- by its game file ID is checked first (AV.ConfirmFileIDModel), unless
-- the piece already shows that same model.
function T.UseAssetFor(pieceID, asset)
    local piece = T.PieceManager:GetPiece(pieceID)
    if not piece or type(asset) ~= "table" then return end
    local function write()
        if T.PieceManager:GetPiece(pieceID) ~= piece then return end
        local before = T.SourceArt(piece.config.source)
        T.SetSourceFromAsset(piece.config.source, asset)
        if asset.type ~= "model" then T.ShapeToPicture(piece.config, before, T.SourceArt(piece.config.source)) end
        piece:ApplyAll()
        if type(T.OnPieceChanged) == "function" then pcall(T.OnPieceChanged, piece, "source") end
    end
    if asset.type == "model" and asset.kind == "FILEID" then
        local m = piece.config.source.model or {}
        if not (piece.config.source.kind == "MODEL" and m.kind == "FILEID" and m.id == tonumber(asset.id)) then
            AV.ConfirmFileIDModel(tonumber(asset.id), write)
            return
        end
    end
    write()
end

-- Returns the "Use for" target id of a piece.
function T.TargetID(pieceID)
    return "themes:" .. tostring(pieceID)
end

-- Registers (or renames) the "Use for" target of one piece.
function T.RegisterTarget(piece)
    local id = piece.id
    NS:RegisterAssetTarget({
        id = T.TargetID(id),
        label = (piece.config.name or ("Piece " .. id)) .. " (Themes)",
        accepts = { model = true, texture = true },
        apply = function(asset) T.UseAssetFor(id, asset) end,
    })
end

-- Registers the "Use for" target of every piece.
function T.RegisterAllTargets()
    for _, piece in ipairs(T.PieceManager:GetOrderedPieces()) do
        T.RegisterTarget(piece)
    end
end

--------------------------------------------------------------------------
-- Adding and removing pieces
-- Used by the Themes tab; they keep the "Use for" list in step.
--------------------------------------------------------------------------

-- Creates a new piece, offers it as a "Use for" target and returns it.
-- Like every piece it moves only in Move mode.
function T.NewPiece()
    local piece = T.PieceManager:AddPiece(T.db)
    piece:ApplyLock()
    T.RegisterTarget(piece)
    return piece
end

-- Deletes the piece with this ID and its "Use for" target.
function T.DeletePiece(id)
    T.PieceManager:RemovePiece(T.db, id)
    NS:UnregisterAssetTarget(T.TargetID(id))
    T.PruneGroups()
end

-- Replaces a piece's settings with a copy of cfg, keeping the piece's
-- own ID.
local function CopyConfigInto(piece, cfg)
    local id = piece.id
    local copy = NS.UI.Copy(cfg)
    for k in pairs(piece.config) do piece.config[k] = nil end
    for k, v in pairs(copy) do piece.config[k] = v end
    piece.config.id = id
    T.FillPieceDefaults(piece.config)
end

-- Moves a piece's settings by dx and dy pixels, keeping its anchor
-- target and points. The offset is stored again as a fraction of the
-- target's size.
function T.ShiftConfig(cfg, dx, dy)
    local target = AV.ResolveAnchorTarget(cfg)
    local x, y = AV.ApplyFracOffset(cfg.xFrac, cfg.yFrac, target:GetWidth(), target:GetHeight(), cfg)
    cfg.x, cfg.y = x + (dx or 0), y + (dy or 0)
    cfg.xFrac, cfg.yFrac = AV.DeriveFracOffset(cfg.x, cfg.y, target:GetWidth(), target:GetHeight(), cfg)
end

-- How far a copy sits from the piece it was copied from, so both show.
local COPY_SHIFT = 20

-- Creates a copy of the piece with this ID: the same art, size, look,
-- layer, anchor target and group, a little down and to the right, named
-- "<name> copy". Returns the new piece, or nil.
function T.DuplicatePiece(id)
    local from = T.PieceManager:GetPiece(id)
    if not from then return nil end
    local piece = T.NewPiece()
    CopyConfigInto(piece, from.config)
    piece.config.name = (from.config.name or ("Piece " .. id)) .. " copy"
    T.ShiftConfig(piece.config, COPY_SHIFT, -COPY_SHIFT)
    piece:ApplyAll()
    T.RegisterTarget(piece)
    return piece
end

--------------------------------------------------------------------------
-- Groups
-- A group is a named set of pieces that are moved, layered, copied and
-- deleted as one. Every group action changes the saved pieces at once.
--------------------------------------------------------------------------

-- Returns the saved list of groups.
function T.Groups()
    if not T.db then T.InitDB() end
    return T.db.groups
end

-- Returns the group with this ID, or nil.
function T.GroupByID(id)
    if id == nil then return nil end
    for _, g in ipairs(T.Groups()) do
        if g.id == id then return g end
    end
    return nil
end

-- Returns a group's name, or nil when there is no such group.
function T.GroupName(id)
    local g = T.GroupByID(id)
    return g and g.name or nil
end

-- Creates a group and returns it. Without a name it is "Group <number>".
function T.NewGroup(name)
    local db = T.db or T.InitDB()
    local id = db.nextGroupID
    db.nextGroupID = id + 1
    local g = { id = id, name = (type(name) == "string" and name ~= "") and name or ("Group " .. id), moveTogether = true }
    table.insert(db.groups, g)
    return g
end

-- Returns the pieces of a group, in list order.
function T.GroupPieces(id)
    local list = {}
    if id == nil then return list end
    for _, piece in ipairs(T.PieceManager:GetOrderedPieces()) do
        if piece.config.groupID == id then list[#list + 1] = piece end
    end
    return list
end

-- Removes every group that has no pieces left, and the group of any
-- piece whose group is gone.
function T.PruneGroups()
    local used = {}
    for _, piece in ipairs(T.PieceManager:GetOrderedPieces()) do
        local id = piece.config.groupID
        if id ~= nil then
            if T.GroupByID(id) then used[id] = true else piece.config.groupID = nil end
        end
    end
    local groups = T.Groups()
    for i = #groups, 1, -1 do
        if not used[groups[i].id] then table.remove(groups, i) end
    end
end

-- Puts a piece in a group (or in none, with nil) and drops groups left
-- empty.
function T.SetPieceGroup(piece, groupID)
    if not piece then return end
    piece.config.groupID = T.GroupByID(groupID) and groupID or nil
    T.PruneGroups()
end

-- Renames a group. An empty name is ignored.
function T.RenameGroup(id, name)
    local g = T.GroupByID(id)
    if g and type(name) == "string" and name ~= "" then g.name = name end
end

-- Tells the tab that a piece's place changed outside the editor.
local function PieceMoved(piece)
    if type(T.OnPieceMoved) == "function" then pcall(T.OnPieceMoved, piece) end
end

-- Moves every piece of a group by dx and dy pixels. except, a piece
-- that was already moved (the one that was dragged), is left alone.
function T.MoveGroup(id, dx, dy, except)
    if (dx or 0) == 0 and (dy or 0) == 0 then return end
    for _, piece in ipairs(T.GroupPieces(id)) do
        if piece ~= except then
            T.ShiftConfig(piece.config, dx, dy)
            piece:ApplyTransform()
            PieceMoved(piece)
        end
    end
end

-- Returns the lowest and highest frame level in a group, or nil for an
-- empty group.
function T.GroupLevelRange(id)
    local lo, hi
    for _, piece in ipairs(T.GroupPieces(id)) do
        local level = piece.config.frameLevel or 0
        lo = (lo == nil or level < lo) and level or lo
        hi = (hi == nil or level > hi) and level or hi
    end
    return lo, hi
end

-- Moves every piece of a group forward (delta 1) or back (delta -1) by
-- the same number of frame levels, so the pieces keep their order among
-- themselves. Returns false when a piece would leave the range 0 to
-- 10000, and then nothing changes.
function T.ShiftGroupLevel(id, delta)
    local lo, hi = T.GroupLevelRange(id)
    if not lo or lo + delta < 0 or hi + delta > 10000 then return false end
    for _, piece in ipairs(T.GroupPieces(id)) do
        piece.config.frameLevel = (piece.config.frameLevel or 0) + delta
        piece:ApplyTransform()
    end
    if type(T.OnPieceChanged) == "function" then pcall(T.OnPieceChanged, nil, "group") end
    return true
end

-- Returns the strata every piece of a group is on, or nil when they
-- differ (or the group is empty).
function T.GroupStrata(id)
    local strata
    for _, piece in ipairs(T.GroupPieces(id)) do
        local s = piece.config.strata or "BACKGROUND"
        if strata == nil then strata = s elseif strata ~= s then return nil end
    end
    return strata
end

-- Puts every piece of a group on one strata.
function T.SetGroupStrata(id, strata)
    for _, piece in ipairs(T.GroupPieces(id)) do
        piece.config.strata = strata
        piece:ApplyTransform()
    end
    if type(T.OnPieceChanged) == "function" then pcall(T.OnPieceChanged, nil, "group") end
end

-- Copies a whole group: every piece is copied into a new group named
-- "<name> copy", a little down and to the right. A piece attached to
-- another piece of the group is attached to that piece's copy. Returns
-- the new group and its pieces.
function T.DuplicateGroup(id)
    local g = T.GroupByID(id)
    if not g then return nil end
    local from = T.GroupPieces(id)
    local copyGroup = T.NewGroup(g.name .. " copy")
    copyGroup.moveTogether = g.moveTogether
    local made, newID = {}, {}
    for _, src in ipairs(from) do
        local piece = T.NewPiece()
        CopyConfigInto(piece, src.config)
        piece.config.name = (src.config.name or ("Piece " .. src.id)) .. " copy"
        piece.config.groupID = copyGroup.id
        newID[src.id] = piece.id
        made[#made + 1] = piece
    end
    for _, piece in ipairs(made) do
        local cfg = piece.config
        local old = type(cfg.anchorFrameName) == "string" and tonumber(cfg.anchorFrameName:match("^" .. T.FRAME_PREFIX .. "(%d+)$"))
        if old and newID[old] then
            cfg.anchorFrameName = T.FRAME_PREFIX .. newID[old]
        else
            -- A piece attached to another copy moves with it, so only the
            -- pieces attached elsewhere are shifted.
            T.ShiftConfig(cfg, COPY_SHIFT, -COPY_SHIFT)
        end
    end
    for _, piece in ipairs(made) do
        piece:ApplyAll()
        T.RegisterTarget(piece)
    end
    for _, piece in ipairs(made) do piece:ApplyTransform() end
    return copyGroup, made
end

-- Takes every piece out of a group and removes the group. The pieces
-- stay.
function T.Ungroup(id)
    for _, piece in ipairs(T.GroupPieces(id)) do piece.config.groupID = nil end
    T.PruneGroups()
end

-- Deletes a group and every piece in it.
function T.DeleteGroup(id)
    for _, piece in ipairs(T.GroupPieces(id)) do T.DeletePiece(piece.id) end
    T.PruneGroups()
end

--------------------------------------------------------------------------
-- Startup
-- ADDON_LOADED prepares the saved settings and joins Move mode. PLAYER_LOGIN
-- builds the pieces, because the screen size is reliable only by then.
--------------------------------------------------------------------------

-- Runs when NyxStudio has loaded. Returns false when the tool is off.
function T.OnAddonLoaded()
    if T.loaded ~= nil then return T.loaded end
    if not NS:IsEnabled("themes") then
        T.loaded = false
        return false
    end
    T.loaded = true
    T.InitDB()
    -- Once every tool has built its frames at login, each piece is placed
    -- again, so a piece attached to the cast bar, a resource bar or a
    -- tracker bar finds it.
    if NS.RegisterReanchor then
        NS:RegisterReanchor(function() T.ReanchorAll() end)
    end
    NS:RegisterMover(function(unlocked)
        T.PieceManager:SetMoveMode(unlocked)
        T.moveMode = unlocked and true or false
        T.RefreshGroupBoxes()
        if type(T.OnPieceChanged) == "function" then pcall(T.OnPieceChanged, nil, "move") end
    end, "themes")
    return true
end

-- In Move mode each group gets the shared group box (Shared/GroupBox.lua):
-- an outline and a name tab that moves the whole group, with the Nudge
-- window, Reset position and Ungroup.
function T.RefreshGroupBoxes()
    if not (AV.GroupBox and T.db) then return end
    AV.GroupBox.HideAll("themes:")
    if not T.moveMode then return end
    for _, g in ipairs(T.Groups()) do
        local frames = {}
        for _, piece in ipairs(T.GroupPieces(g.id)) do frames[#frames + 1] = piece.frame end
        if #frames > 0 then
            local gid = g.id
            AV.GroupBox.Show("themes:" .. tostring(gid), {
                label = g.name, frames = frames, kind = "Theme pieces",
                rename = function(name) T.RenameGroup(gid, name); T.RefreshGroupBoxes() end,
                ungroup = function()
                    T.Ungroup(gid)
                    T.RefreshGroupBoxes()
                    if type(T.OnPieceChanged) == "function" then pcall(T.OnPieceChanged, nil, "group") end
                end,
                open = function()
                    NS:OpenTab("themes")
                    if T.Tab and T.Tab.SelectGroup then pcall(T.Tab.SelectGroup, T.Tab, gid) end
                end,
            })
        end
    end
end

-- Returns a group's box while Move Mode shows it, or nil.
function T.GroupBox(id)
    return AV.GroupBox and AV.GroupBox.boxes["themes:" .. tostring(id)]
end

-- How Move Mode makes a group of pieces.
if AV.GroupPick then
    AV.GroupPick.Register("themes", {
        create = function(ids)
            local g = T.NewGroup()
            for _, id in ipairs(ids) do
                local piece = T.PieceManager:GetPiece(id)
                if piece then piece.config.groupID = g.id end
            end
            T.PruneGroups()
            T.RefreshGroupBoxes()
            if type(T.OnPieceChanged) == "function" then pcall(T.OnPieceChanged, nil, "group") end
        end,
    })
end

-- Places every piece again against its anchor target and tells the tab.
function T.ReanchorAll()
    for _, piece in ipairs(T.PieceManager:GetOrderedPieces()) do
        piece:ApplyTransform()
    end
    if type(T.OnPieceChanged) == "function" then pcall(T.OnPieceChanged, nil, "reanchor") end
end

-- Runs at login: builds every saved piece and its "Use for" target. A
-- failure is printed to chat, because an error at login can otherwise
-- pass without any message.
function T.OnLogin()
    if T.loaded ~= true or T.started then return end
    T.started = true
    if not T.db then T.InitDB() end
    local ok, err = pcall(function()
        T.PieceManager:LoadFromDB(T.db)
        T.PieceManager:SetMoveMode(NS:IsMoveModeOn("themes"))
        T.RegisterAllTargets()
    end)
    if not ok then NS.Print("Themes could not build your pieces: " .. tostring(err)) end
end

-- Places every piece that is attached to another frame again. Other UI
-- addons (ElvUI, Bartender4, Dominos) build and size their frames during
-- and just after login, so a piece placed before that sits on the screen
-- or takes the old size; this runs a few times after entering the world.
function T.ReattachPieces()
    if not T.started or not T.PieceManager then return end
    for _, piece in ipairs(T.PieceManager:GetOrderedPieces()) do
        local name = piece.config and piece.config.anchorFrameName
        if name and name ~= "" then pcall(piece.ApplyTransform, piece) end
    end
end

local reattach = CreateFrame("Frame")
reattach:RegisterEvent("PLAYER_ENTERING_WORLD")
reattach:SetScript("OnEvent", function()
    if not (C_Timer and C_Timer.After) then return T.ReattachPieces() end
    for _, delay in ipairs({ 0.5, 2, 5 }) do C_Timer.After(delay, T.ReattachPieces) end
end)

local bootstrap = CreateFrame("Frame")
bootstrap:RegisterEvent("ADDON_LOADED")
bootstrap:RegisterEvent("PLAYER_LOGIN")
bootstrap:SetScript("OnEvent", function(self, event, name)
    if event == "ADDON_LOADED" then
        if name ~= ADDON_NAME then return end
        self:UnregisterEvent("ADDON_LOADED")
        if not T.OnAddonLoaded() then
            self:UnregisterAllEvents()
        end
    elseif event == "PLAYER_LOGIN" then
        self:UnregisterEvent("PLAYER_LOGIN")
        if T.OnAddonLoaded() then T.OnLogin() end
    end
end)
