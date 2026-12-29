-- NyxStudio/Modules/Themes/Piece.lua
-- Last updated: December 24, 2026 9:58pm Pacific
--
-- One piece of the Themes tool: a frame on screen that shows a flat
-- texture or atlas image (sized, rotated, tinted, flipped) or a 3D model
-- (a spell visual or an effect from the built-in model list). Only
-- one of the two is shown at a time. Also holds the default settings of
-- a new piece and the option lists the Themes tab offers.

local ADDON_NAME, NS = ...
local AV = NS.AV
local T = NS:Module("themes")

--------------------------------------------------------------------------
-- Option lists
--------------------------------------------------------------------------

-- Frame strata a piece can use, from back to front, with plain names.
-- WORLD is left out because a normal frame cannot use it.
T.FrameStrataOrder = {
    "BACKGROUND", "LOW", "MEDIUM", "HIGH", "DIALOG", "FULLSCREEN", "FULLSCREEN_DIALOG", "TOOLTIP",
}
T.FrameStrataNames = {
    BACKGROUND = "Background", LOW = "Low", MEDIUM = "Medium", HIGH = "High", DIALOG = "Dialog",
    FULLSCREEN = "Fullscreen", FULLSCREEN_DIALOG = "Fullscreen dialog", TOOLTIP = "Tooltip",
}

-- Blend modes a texture or atlas piece can use, with plain names.
T.BlendModeOrder = { "BLEND", "ADD", "MOD" }
T.BlendModeNames = { BLEND = "Normal", ADD = "Add", MOD = "Multiply" }

-- Prefix of every piece's frame name; the piece ID follows it.
T.FRAME_PREFIX = "NyxStudioThemesPiece"

--------------------------------------------------------------------------
-- Default settings
--------------------------------------------------------------------------

-- Returns the settings of a new 3D model, used when a piece has none.
-- ID 0 means no model is chosen yet, and the piece shows nothing.
function T.CreateDefaultModelConfig()
    return {
        kind = "SPELLVISUAL",  -- "SPELLVISUAL" | "FILEID"
        id = 0,
        scale = 1,
        yaw = 0, pitch = 0, roll = 0,
        cameraDistance = 3,
        panX = 0, panY = 0,  -- camera slide, a share of the distance
        fov = 60,
        alpha = 1,
        desaturate = false,
        loop = true,
    }
end

-- Returns the settings table for a brand new piece with the given ID.
-- anchorFrameName nil anchors the piece to the screen. xFrac and yFrac
-- hold the offset as a fraction of the anchor target's size; they start
-- nil and are worked out the first time the piece is placed.
function T.CreateDefaultPieceConfig(id)
    return {
        id = id,
        name = "New Piece " .. id,
        enabled = true,
        locked = false,

        point = "CENTER",
        relativePoint = "CENTER",
        x = 0,
        y = 0,
        anchorFrameName = nil,
        xFrac = nil,
        yFrac = nil,

        width = 256,
        height = 128,
        -- matchWidth and matchHeight, when set, size the piece as a share
        -- of what it is attached to (1.2 is 120% of its width), so a ring
        -- on the minimap fits a bigger minimap too. nil keeps width and
        -- height as they are. The screen is never matched.
        matchWidth = nil,
        matchHeight = nil,
        -- true hides the piece while the frame it is attached to is not
        -- showing (a piece on the target frame then shows only while
        -- there is a target). The screen is always showing.
        hideWithTarget = false,

        rotation = 0,          -- degrees; texture and atlas only
        alpha = 1,             -- texture and atlas only; a model uses source.model.alpha
        color = { 1, 1, 1, 1 },
        blendMode = "BLEND",
        flipH = false,
        flipV = false,

        strata = "BACKGROUND",
        frameLevel = 0,

        -- The group this piece belongs to (see Core.lua), or nil.
        groupID = nil,

        source = {
            kind = "TEXTURE",  -- "TEXTURE" | "ATLAS" | "MODEL"
            value = "",
            texCoords = { 0, 1, 0, 1 }, -- left, right, top, bottom; texture only
            -- Kept for every piece, so switching the kind to 3D Model and
            -- back keeps the model settings.
            model = T.CreateDefaultModelConfig(),
        },
    }
end

-- Fills in any field a saved piece is missing, so settings saved by an
-- older version load without errors. Returns cfg.
function T.FillPieceDefaults(cfg)
    local d = T.CreateDefaultPieceConfig(cfg.id or 0)
    for k, v in pairs(d) do
        if cfg[k] == nil then cfg[k] = v end
    end
    if type(cfg.source) ~= "table" then cfg.source = d.source end
    local src = cfg.source
    if src.kind == nil then src.kind = "TEXTURE" end
    if src.value == nil then src.value = "" end
    if type(src.texCoords) ~= "table" then src.texCoords = { 0, 1, 0, 1 } end
    if type(src.model) ~= "table" then src.model = T.CreateDefaultModelConfig() end
    for k, v in pairs(T.CreateDefaultModelConfig()) do
        if src.model[k] == nil then src.model[k] = v end
    end
    -- A model of a kind that cannot be shown becomes an empty Spell Visual
    -- (ID 0), so the piece shows nothing until another model is chosen.
    if not AV.IsModelKindShown(src.model.kind) then
        src.model.kind, src.model.id = "SPELLVISUAL", 0
    end
    if type(cfg.color) ~= "table" then cfg.color = { 1, 1, 1, 1 } end
    return cfg
end

--------------------------------------------------------------------------
-- Creating and removing a piece
--------------------------------------------------------------------------

local Piece = {}
Piece.__index = Piece
T.Piece = Piece

-- Builds the on-screen frame for one piece from its settings table,
-- applies every setting and returns the Piece object. config is the very
-- table kept in the saved settings, so changing it saves it.
function T.CreatePiece(id, config)
    local self = setmetatable({}, Piece)
    self.id = id
    self.config = config

    local frame = CreateFrame("Frame", T.FRAME_PREFIX .. id, UIParent)
    frame:SetSize(config.width or 256, config.height or 128)
    frame:SetClampedToScreen(false)
    self.frame = frame

    -- The flat image (texture and atlas kinds) and the model scene (3D
    -- model kind). Both exist from the start; ApplySource shows one.
    local texture = frame:CreateTexture(nil, "ARTWORK")
    texture:SetAllPoints(frame)
    self.texture = texture

    local modelScene = CreateFrame("ModelScene", nil, frame)
    modelScene:SetAllPoints(frame)
    modelScene:Hide()
    self.modelScene = modelScene
    self.actor = nil

    -- Faint backdrop and name label, shown only while the piece can be
    -- dragged, so an empty or see-through piece is still easy to grab.
    local editBG = frame:CreateTexture(nil, "BACKGROUND")
    editBG:SetAllPoints(frame)
    editBG:SetColorTexture(1, 1, 1, 0.08)
    self.editBG = editBG

    local nameLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    nameLabel:SetPoint("BOTTOM", frame, "TOP", 0, 2)
    self.nameLabel = nameLabel

    frame:SetMovable(true)
    frame:EnableMouse(false)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(f)
        if AV.MoveMode and AV.MoveMode.TakeDrag(f) then return end
        if not self:IsUnlocked() then return end
        -- Where the drag starts, so the rest of the piece's group can be
        -- moved by the same distance when it ends.
        local cx, cy = f:GetCenter()
        self.dragFrom = cx and { cx, cy } or nil
        f:StartMoving()
        AV.Snap.Begin(f)
    end)
    frame:SetScript("OnDragStop", function(f)
        if AV.MoveMode and AV.MoveMode.DropDrag(f) then return end
        f:StopMovingOrSizing()
        -- Snapping (Shared/Snap.lua) may move it and attach it first.
        AV.Snap.Before(f, self.config)
        self:SaveDraggedPosition()
    end)
    AV.Snap.Register(frame, function() return self.config end)
    -- The move pointer shows over a piece that can be dragged.
    AV.UI.AttachMoveCursor(frame, function() return self:IsUnlocked() end)

    self:ApplyAll()
    return self
end

-- Hides the piece and releases its frame. Its model scene is emptied
-- first; the scene's actor is never released on its own.
function Piece:Destroy()
    if self.modelScene then self:ClearModel() end
    if self.frame then
        self.frame:Hide()
        self.frame:SetParent(nil)
        self.frame = nil
    end
end

--------------------------------------------------------------------------
-- Dragging
--------------------------------------------------------------------------

-- Saves where the frame was dragged to (AV.SaveDraggedOffset): the offset
-- from the piece's anchor target, kept as a fraction of the target's
-- size. The piece is then placed again so it ends up anchored to that
-- target, and the rest of its group, if it has one, is moved by the same
-- distance. The Themes tab is told, so an open editor picks up the new
-- position.
function Piece:SaveDraggedPosition()
    local from = self.dragFrom
    self.dragFrom = nil
    local cx, cy = self.frame:GetCenter()
    AV.SaveDraggedOffset(self.frame, self.config)
    self:ApplyTransform()
    -- The other pieces of a group follow by the distance dragged.
    local group = T.GroupByID and T.GroupByID(self.config.groupID)
    if group and group.moveTogether ~= false and from and cx then
        T.MoveGroup(group.id, cx - from[1], cy - from[2], self)
    end
    if type(T.OnPieceMoved) == "function" then pcall(T.OnPieceMoved, self) end
    if T.RefreshGroupBoxes then T.RefreshGroupBoxes() end
end

--------------------------------------------------------------------------
-- Art source
--------------------------------------------------------------------------

-- Shows the piece's art. A model hands over to ApplyModelActor. For a
-- texture or atlas an empty value shows a faint white square, and a name
-- the game rejects with an error shows a see-through red square. The
-- game raises no error for an unknown texture file ID, so that case shows
-- whatever the game draws for a missing texture.
function Piece:ApplySource()
    local src = self.config.source or {}

    if src.kind == "MODEL" then
        self.texture:Hide()
        self.usingPlaceholder = false
        self:ApplyModelActor(src.model)
        return
    end

    self:ClearModel()

    local tex = self.texture
    tex:Show()

    if not src.value or src.value == "" then
        tex:SetColorTexture(1, 1, 1, 0.15)
        self.usingPlaceholder = true
        return
    end

    local ok
    if src.kind == "ATLAS" then
        -- AV.SetTextureAtlas cuts the atlas out of its sheet. A file
        -- number is a whole sheet, not an atlas, so it shows the red square.
        -- An atlas set up in Crop and fit (atlasCropFit) is cropped and
        -- turned inside its own rectangle.
        ok = not tonumber(src.value) and AV.SetTextureAtlas(tex, tostring(src.value))
        if ok and src.atlasCropFit then
            local c = AV.ArtCornerCoords(AV.AtlasRect(tostring(src.value)), AV.SanitizeCrop(src.texCoords), src.turn)
            tex:SetTexCoord(c[1], c[2], c[3], c[4], c[5], c[6], c[7], c[8])
        end
    else
        ok = pcall(tex.SetTexture, tex, AV.NyxFile(src.value))
        if ok then
            -- A crop that is not valid is fixed in the saved settings.
            local tc, changed = AV.SanitizeCrop(src.texCoords)
            if changed then src.texCoords = tc end
            -- Corner form (upper left, lower left, upper right, lower
            -- right), the same form ApplyFlip reads back, with the
            -- quarter turn (src.turn).
            local c = AV.ArtCornerCoords({ 0, 1, 0, 1 }, tc, src.turn)
            tex:SetTexCoord(c[1], c[2], c[3], c[4], c[5], c[6], c[7], c[8])
        end
    end

    if not ok then
        tex:SetColorTexture(1, 0, 0, 0.35)
        self.usingPlaceholder = true
    else
        self.usingPlaceholder = false
    end
end

-- Empties the piece's model scene (its one actor is kept for the next
-- model) and hides it.
function Piece:ClearModel()
    AV.ClearSceneModel(self.modelScene)
    self.actor, self.loadedKey = nil, nil
    self.modelScene:Hide()
end

-- Shows the model on the scene's one actor (AV.LoadSceneModel) and
-- applies its turn and camera. The same model already shown is not
-- loaded again; only its pose and camera are applied. A model the game
-- cannot load, or no model (ID 0), leaves the piece empty without asking
-- the game for anything. While the piece is hidden the load waits until
-- it is shown. Models loaded by game file ID go through
-- AV.SetActorModelByKind, which loads only vetted file IDs.
function Piece:ApplyModelActor(modelCfg)
    modelCfg = modelCfg or {}
    if (tonumber(modelCfg.id) or 0) <= 0 or not AV.IsModelKindShown(modelCfg.kind) then
        self:ClearModel()
        return
    end
    self.modelScene:Show()
    local key = tostring(modelCfg.kind) .. ":" .. tostring(modelCfg.id) .. ":" .. tostring(modelCfg.loop)
    if self.actor and self.loadedKey == key then
        AV.ApplyActorTransform(self.actor, modelCfg)
        AV.ApplySceneCamera(self.modelScene, modelCfg)
        return
    end
    self.loadedKey = key
    local piece = self
    AV.LoadSceneModel(self.modelScene, modelCfg.kind, modelCfg.id, modelCfg.loop, function(actor, ok)
        if not ok then
            piece.actor, piece.loadedKey = nil, nil
            piece.modelScene:Hide()
            return
        end
        piece.actor = actor
        AV.ApplyActorTransform(actor, modelCfg)
        AV.ApplySceneCamera(piece.modelScene, modelCfg)
    end)
end

-- Mirrors the image left to right and/or top to bottom by swapping the
-- corner coordinates ApplySource set, which keeps an atlas image's own
-- crop, then keeps the result as the coordinates ApplyTransform turns.
-- Does nothing for a model or a placeholder square.
function Piece:ApplyFlip()
    local cfg = self.config
    self.unturnedCoords = nil
    if cfg.source and cfg.source.kind == "MODEL" then return end
    if self.usingPlaceholder then return end
    local tex = self.texture
    if not (cfg.flipH or cfg.flipV) then
        self.unturnedCoords = { tex:GetTexCoord() }
        return
    end
    local ULx, ULy, LLx, LLy, URx, URy, LRx, LRy = tex:GetTexCoord()
    if cfg.flipH then
        ULx, URx = URx, ULx
        LLx, LRx = LRx, LLx
    end
    if cfg.flipV then
        ULy, LLy = LLy, ULy
        URy, LRy = LRy, URy
    end
    tex:SetTexCoord(ULx, ULy, LLx, LLy, URx, URy, LRx, LRy)
    self.unturnedCoords = { ULx, ULy, LLx, LLy, URx, URy, LRx, LRy }
end

--------------------------------------------------------------------------
-- Position, layering and visibility
--------------------------------------------------------------------------

-- Sets cfg.width and cfg.height from what the piece is attached to when
-- cfg.matchWidth or cfg.matchHeight is set (see T.CreateDefaultPieceConfig).
-- Nothing changes for a piece on the screen or a target with no size.
function T.ApplyMatchedSize(cfg, target)
    if not target or target == UIParent then return end
    local ok, tw, th = pcall(function() return target:GetWidth(), target:GetHeight() end)
    if not ok then return end
    local mw, mh = tonumber(cfg.matchWidth), tonumber(cfg.matchHeight)
    if mw and mw > 0 and tw and tw > 0 then cfg.width = math.max(1, math.floor(tw * mw + 0.5)) end
    if mh and mh > 0 and th and th > 0 then cfg.height = math.max(1, math.floor(th * mh + 0.5)) end
end

-- The frames watched for showing and hiding, so each is hooked once.
local watched = setmetatable({}, { __mode = "k" })

-- Shows or hides every piece attached to target that follows it.
-- showing is the target's new state, known from the script that ran; a
-- frame can still report its old state while that script runs.
function T.TargetShownChanged(target, showing)
    for _, piece in ipairs(T.PieceManager:GetOrderedPieces()) do
        if piece.target == target and piece.config.hideWithTarget then piece:ApplyVisibility(not showing) end
    end
end

-- Starts watching a frame a piece is attached to: when it shows or
-- hides, the pieces that follow it do the same. The hooks only run this
-- addon's code after the frame's own, and change nothing on the frame.
function T.WatchTarget(target)
    if not target or watched[target] or type(target.HookScript) ~= "function" then return end
    local ok = pcall(function()
        target:HookScript("OnShow", function() pcall(T.TargetShownChanged, target, true) end)
        target:HookScript("OnHide", function() pcall(T.TargetShownChanged, target, false) end)
    end)
    if ok then watched[target] = true end
end

-- Applies size, position, strata and frame level. A texture or atlas also
-- gets its rotation, opacity, tint and blend mode; a model gets its turn
-- and camera again. self.anchorLost is set when a named anchor target
-- cannot be found, and the piece then sits against the screen.
function Piece:ApplyTransform()
    local cfg = self.config
    local frame = self.frame

    local target, lost = AV.ResolveAnchorTarget(cfg)
    self.anchorLost = lost
    self.target = (target ~= UIParent) and target or nil
    if cfg.hideWithTarget then T.WatchTarget(self.target) end
    T.ApplyMatchedSize(cfg, target)

    frame:SetSize(cfg.width or 256, cfg.height or 128)
    cfg.x, cfg.y = AV.ApplyFracOffset(cfg.xFrac, cfg.yFrac, target:GetWidth(), target:GetHeight(), cfg)

    AV.PlaceOnTarget(frame, cfg, target, ('The theme piece "%s"'):format(cfg.name or ""))
    frame:SetFrameStrata(cfg.strata or "BACKGROUND")
    -- In Move Mode above the layer that starts a selection box, which has
    -- the lowest place (Shared/MoveMode.lua).
    frame:SetFrameLevel((cfg.frameLevel or 0) + (self:IsUnlocked() and 2 or 0))

    local src = cfg.source or {}
    if src.kind == "MODEL" then
        if self.actor then
            AV.ApplyActorTransform(self.actor, src.model)
            AV.ApplySceneCamera(self.modelScene, src.model)
        end
        return
    end
    self:PaintTexture()
end

-- Turns and colors a flat piece's texture.
function Piece:PaintTexture()
    local cfg = self.config
    -- Rotation turns the coordinates ApplyFlip kept (AV.RotateTexCoords),
    -- so a crop or an atlas's own rectangle stays; it starts from them
    -- each time, so applying it again never adds up.
    local tex = self.texture
    local base = self.unturnedCoords
    if base and #base >= 8 then
        tex:SetTexCoord(base[1], base[2], base[3], base[4], base[5], base[6], base[7], base[8])
        AV.RotateTexCoords(tex, cfg.rotation)
    end
    -- Opacity and the tint's own opacity are one number to the game: a
    -- vertex color given with an alpha replaces the texture's alpha. The
    -- tint is set without one and the two are multiplied.
    local c = cfg.color or { 1, 1, 1, 1 }
    tex:SetVertexColor(c[1] or 1, c[2] or 1, c[3] or 1)
    tex:SetAlpha((cfg.alpha or 1) * (c[4] or 1))
    tex:SetBlendMode(cfg.blendMode or "BLEND")
    -- Greyscale (cfg.greyscale) drains the art's own colors, so the tint
    -- colors it evenly.
    pcall(tex.SetDesaturated, tex, cfg.greyscale == true)
end

-- Draws a flat piece's picture on texture tex the way the piece shows it
-- (the big picture on the Art tab).
function T.PaintPiece(tex, cfg)
    local p = setmetatable({ config = cfg, texture = tex, ClearModel = function() end }, { __index = Piece })
    p:ApplySource()
    p:ApplyFlip()
    p:PaintTexture()
end

-- Returns true while the piece can be dragged: only while Move mode is
-- on (there is no per-piece lock).
function Piece:IsUnlocked()
    return T.moveMode == true
end

-- Returns true when the piece follows its target's visibility and the
-- frame it is attached to is not showing.
function Piece:TargetHidden()
    if not self.config.hideWithTarget or not self.target then return false end
    local ok, visible = pcall(self.target.IsVisible, self.target)
    return ok and visible == false
end

-- Returns true when the piece's Load on rules (cfg.loadOn: specs, hero
-- talents and combat, the same rules as Resource Bars; see
-- Modules/Resources/LoadOn.lua) let it show now.
function Piece:LoadsNow()
    local AR = NS:Module("resources")
    if type(AR.LoadsNow) ~= "function" then return true end
    return AR.LoadsNow(self.config) and not AR.HiddenByCombat(self.config)
end

-- Shows or hides every piece by its Load on rules (combat, spec and
-- talent changes, and the NyxStudio window opening or closing).
function T.RefreshLoadOn()
    if not T.PieceManager then return end
    for _, piece in ipairs(T.PieceManager:GetOrderedPieces()) do
        pcall(piece.ApplyVisibility, piece)
    end
end

local loadOnWatch = CreateFrame("Frame")
for _, ev in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_SPECIALIZATION_CHANGED",
        "ACTIVE_PLAYER_SPECIALIZATION_CHANGED", "TRAIT_CONFIG_UPDATED", "PLAYER_TALENT_UPDATE" }) do
    pcall(loadOnWatch.RegisterEvent, loadOnWatch, ev)
end
loadOnWatch:SetScript("OnEvent", function(_, event)
    local AR = NS:Module("resources")
    if event == "PLAYER_REGEN_DISABLED" then AR.inCombat = true
    elseif event == "PLAYER_REGEN_ENABLED" then AR.inCombat = false end
    T.RefreshLoadOn()
end)
NS:OnWindowShown(function() T.RefreshLoadOn() end)
-- Mounting, joining a group and the other Visibility situations show or
-- hide pieces too.
if NS.AV and NS.AV.OnShowWhenChanged then NS.AV.OnShowWhenChanged(function() T.RefreshLoadOn() end) end

-- Shows or hides the piece. A piece that is turned off, or that follows
-- a target that is not showing, is hidden, except while it can be
-- dragged, so it can still be put in place. targetHidden, when given,
-- is used in place of asking the target (see T.TargetShownChanged).
function Piece:ApplyVisibility(targetHidden)
    if targetHidden == nil then targetHidden = self:TargetHidden() end
    if (not self.config.enabled or targetHidden or not self:LoadsNow()) and not self:IsUnlocked() then
        self.frame:Hide()
    else
        self.frame:Show()
    end
    -- A turned-off piece shown in Move mode wears the dark "Off" cover.
    if NS.UI and NS.UI.OffShade then
        NS.UI.OffShade(self.frame, not self.config.enabled and self:IsUnlocked())
    end
end

-- Applies the locked state: an unlocked piece takes the mouse, can be
-- dragged and shows its backdrop and name. Move mode unlocks a piece
-- without changing its saved setting.
function Piece:ApplyLock()
    local unlocked = self:IsUnlocked()
    local frame = self.frame
    frame:EnableMouse(unlocked)
    frame:SetMovable(unlocked)
    frame:SetFrameLevel((self.config.frameLevel or 0) + (unlocked and 2 or 0))
    -- The Move mode plate shows the name in the middle, so the label
    -- above the piece stays hidden.
    self.editBG:SetShown(unlocked)
    self.nameLabel:Hide()
    local id = self.id
    local piece = self
    AV.UI.ShowMoverPlate(frame, unlocked, self.config.name or ("Piece " .. tostring(id)), {
        -- What Move Mode can do with it (Shared/MoveMode.lua).
        key = "thm:" .. tostring(id),
        kind = "Theme pieces",
        -- The other pieces of its group come along when it is dragged.
        together = function()
            local g = T.GroupByID and T.GroupByID(piece.config.groupID)
            if not g or g.moveTogether == false then return { frame } end
            local out = {}
            for _, p in ipairs(T.GroupPieces(g.id)) do out[#out + 1] = p.frame end
            return out
        end,
        size = {
            get = function() return frame:GetWidth(), frame:GetHeight() end,
            set = function(w, h)
                local cfg = piece.config
                -- Pulling a handle ends "Size with what it's snapped to".
                cfg.matchWidth, cfg.matchHeight = nil, nil
                cfg.width = math.floor(math.max(4, math.min(2048, w)) + 0.5)
                cfg.height = math.floor(math.max(4, math.min(2048, h)) + 0.5)
                piece:ApplyTransform()
            end,
            done = function()
                piece:ApplyAll()
                if type(T.OnPieceMoved) == "function" then pcall(T.OnPieceMoved, piece) end
            end,
        },
        remove = function()
            local tab = T.Tab
            if tab and tab.DeletePiece and tab.built then tab:DeletePiece(id) else T.DeletePiece(id) end
            T.RefreshGroupBoxes()
            if type(T.OnPieceChanged) == "function" then pcall(T.OnPieceChanged, nil, "delete") end
        end,
        shown = {
            get = function() return piece.config.enabled ~= false end,
            set = function(on)
                if T.Tab and T.Tab.SetPieceShown then T.Tab:SetPieceShown(id, on)
                else piece.config.enabled = on and true or false; piece:ApplyAll() end
            end,
        },
        rename = function(name)
            piece.config.name = name
            if type(T.OnPieceChanged) == "function" then pcall(T.OnPieceChanged, piece, "name") end
            if T.Tab and T.Tab.RefreshAll then pcall(T.Tab.RefreshAll, T.Tab) end
            return name
        end,
        open = function()
            NS:OpenTab("themes")
            if T.Tab and T.Tab.Select then pcall(T.Tab.Select, T.Tab, id) end
        end })
    self:ApplyVisibility()
end

-- Saves the locked setting and applies it.

-- Applies every setting, in the order the steps depend on each other.
function Piece:ApplyAll()
    self:ApplySource()
    self:ApplyFlip()
    self:ApplyTransform()
    self.nameLabel:SetText(self.config.name or ("Piece " .. self.id))
    self:ApplyLock()
end
