-- NyxStudio/Modules/Themes/PieceManager.lua
-- Last updated: October 10, 2026 1:52am Pacific
--
-- Keeps track of every Themes piece on screen: builds them from the saved
-- settings at login, adds and removes them, looks them up by ID, and
-- unlocks or locks them all for Move mode.

local ADDON_NAME, NS = ...
local T = NS:Module("themes")

--------------------------------------------------------------------------
-- Piece registry
--------------------------------------------------------------------------

T.PieceManager = {
    pieces = {},  -- piece ID mapped to its Piece object
    order = {},   -- piece IDs in creation order, the order the list shows
}

local PieceManager = T.PieceManager

--------------------------------------------------------------------------
-- Loading, adding and removing pieces
--------------------------------------------------------------------------

-- Removes every piece on screen, then builds one piece for each entry in
-- the saved settings. A second pass places every piece again, so a piece
-- anchored to a piece listed after it finds its target.
function PieceManager:LoadFromDB(db)
    for _, piece in pairs(self.pieces) do
        piece:Destroy()
    end
    self.pieces = {}
    self.order = {}

    db.pieces = db.pieces or {}
    db.nextID = db.nextID or 1

    for _, cfg in ipairs(db.pieces) do
        T.FillPieceDefaults(cfg)
        local piece = T.CreatePiece(cfg.id, cfg)
        self.pieces[cfg.id] = piece
        table.insert(self.order, cfg.id)
        if cfg.id >= db.nextID then db.nextID = cfg.id + 1 end
    end
    for _, id in ipairs(self.order) do
        self.pieces[id]:ApplyTransform()
    end
end

-- Creates a piece with default settings under the next free ID, saves it
-- and returns it.
function PieceManager:AddPiece(db)
    db.nextID = db.nextID or 1
    local id = db.nextID
    db.nextID = id + 1

    local cfg = T.CreateDefaultPieceConfig(id)
    table.insert(db.pieces, cfg)

    local piece = T.CreatePiece(id, cfg)
    self.pieces[id] = piece
    table.insert(self.order, id)
    return piece
end

-- Removes the piece with this ID from the screen, the registry and the
-- saved settings.
function PieceManager:RemovePiece(db, id)
    local piece = self.pieces[id]
    if piece then
        piece:Destroy()
        self.pieces[id] = nil
    end

    for i, existingID in ipairs(self.order) do
        if existingID == id then
            table.remove(self.order, i)
            break
        end
    end

    for i, cfg in ipairs(db.pieces) do
        if cfg.id == id then
            table.remove(db.pieces, i)
            break
        end
    end
end

--------------------------------------------------------------------------
-- Lookups and bulk actions
--------------------------------------------------------------------------

-- Returns the piece with this ID, or nil.
function PieceManager:GetPiece(id)
    return self.pieces[id]
end

-- Returns a list of every piece in creation order.
function PieceManager:GetOrderedPieces()
    local list = {}
    for _, id in ipairs(self.order) do
        table.insert(list, self.pieces[id])
    end
    return list
end

-- Turns Move mode on or off for every piece: on unlocks them all for
-- dragging, off puts each back to its own saved Locked setting.
function PieceManager:SetMoveMode(on)
    T.moveMode = on and true or false
    for _, piece in pairs(self.pieces) do
        piece:ApplyLock()
    end
end
