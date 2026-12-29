-- NyxStudio/Shared/Art.lua
-- Last updated: December 23, 2026 8:13pm Pacific
--
-- Flat 2D art for every tool: the "art cfg" table that describes one
-- texture or atlas layer, AV.ApplyArtLayer which paints such a layer onto a
-- Texture region (crop, quarter turns and the fit modes), the picture's
-- size and shape helpers, the plain-words problem notes, and the curated
-- list of texture presets. Art layers are the cast bar and resource bar
-- backgrounds, the per-pip glows and icons, and the source image of every
-- Themes piece.

local ADDON_NAME, NS = ...
NS.AV = NS.AV or {}
local AV = NS.AV

--------------------------------------------------------------------------
-- Art layer settings
-- The shape of an "art cfg" table and the option lists the editors offer
-- for it.
--------------------------------------------------------------------------

-- An art cfg is a plain table:
--
--   {
--     kind = "TEXTURE" | "ATLAS",     default "TEXTURE"
--     value = "<file ID or atlas name>",  always a string; "" or nil = empty
--     crop = { left, right, top, bottom },  0 to 1 of the picture before
--                                     it is turned, nil = full image
--     blend = "BLEND" | "ADD" | "MOD",  default "BLEND"
--     tint = { r, g, b, a },          default { 1, 1, 1, 1 }
--     tintClass = true | nil,         tint with the character's class color
--                                     (tint's alpha kept), read when drawn
--     rotation = <degrees>,           default 0
--     turn = 0 | 90 | 180 | 270,      quarter turns clockwise, default 0
--     fitMode = "FILL" | "FIT" | "SPAN" | "WRAP" | "REPEAT",  default "SPAN"
--     tileCountX, tileCountY = <number>,  REPEAT only, default 1
--     nativeWidth, nativeHeight = <number>,  a texture's pixel size, when
--                                     known (an atlas's size comes from
--                                     the game)
--     atlasCropFit = true,            an atlas uses its crop and fit mode
--   }
--
-- A nil cfg means the layer is not in use: the texture region is hidden.
-- A cfg whose value is "" is a layer that is in use with nothing picked
-- yet: it shows a translucent white placeholder square.
--
-- "TEXTURE" is the kind name for a 2D image given by file ID or path. The
-- name "FILEID" is reserved for 3D model files in ModelAssets.lua.
--
-- Fit modes:
--   FILL    Keep shape, fill the bar: covers the whole region while
--           keeping the picture's shape, trimming what sticks out equally
--           from both sides.
--   FIT     Keep shape, show it all: the region is made smaller inside
--           its parent (centered) so the whole picture shows at its shape.
--   SPAN    Stretch to the bar: the picture is stretched across the
--           region. Also used when fitMode is not set.
--   WRAP    Repeat: the picture keeps its shape at the region's height
--           and repeats end to end along its width (textures with a
--           known size only; the crop is not used). Made for the Nyx
--           fills, which repeat seamlessly.
--   REPEAT  Tiles the image tileCountX by tileCountY times (textures
--           only). Tile counts are rounded down to whole numbers, with a
--           minimum of 1. The crop is not used.
-- FILL and FIT need the picture's size: an atlas's comes from the game
-- (C_Texture.GetAtlasInfo); a texture's is nativeWidth and nativeHeight,
-- stored when the pick supplies them, because the game gives addons no
-- way to read a texture file's size. Without a size they draw like SPAN.
-- An atlas uses its crop, turn and fit mode only when atlasCropFit is set
-- (the art picker sets it); without it the atlas is stretched whole,
-- whatever crop or fit mode the setting holds.

AV.ArtKindOptions = { "TEXTURE", "ATLAS" }
AV.ArtBlendModeOrder = { "BLEND", "ADD", "MOD" }
AV.ArtFitModes = { "FILL", "FIT", "SPAN", "WRAP", "REPEAT" }
-- Text shown in the editors for each fit mode.
AV.ArtFitModeLabels = {
    FILL = "Keep shape, fill the bar",
    FIT = "Keep shape, show it all",
    SPAN = "Stretch to the bar",
    WRAP = "Repeat along the bar",
    REPEAT = "Tile",
}
-- The fit modes as menu choices ({ value, text }), in menu order.
AV.ArtFitChoices = {}
for _, mode in ipairs(AV.ArtFitModes) do
    AV.ArtFitChoices[#AV.ArtFitChoices + 1] = { value = mode, text = AV.ArtFitModeLabels[mode] }
end
-- The fit mode a new pick starts with when its size is known.
AV.NEW_PICK_FIT_MODE = "FILL"

-- Returns a new art cfg with every field at its default and no image
-- picked.
function AV.CreateDefaultArtLayerConfig()
    return {
        kind = "TEXTURE",
        value = "",
        crop = { 0, 1, 0, 1 },
        blend = "BLEND",
        tint = { 1, 1, 1, 1 },
        rotation = 0,
        fitMode = "SPAN",
        tileCountX = 1,
        tileCountY = 1,
    }
end

--------------------------------------------------------------------------
-- Crops, atlases and rotation
--------------------------------------------------------------------------

-- The smallest width or height a crop keeps, as a share of the image.
AV.MIN_CROP_SIZE = 0.01

-- Returns a valid copy of crop ({ left, right, top, bottom }): every side
-- a number from 0 to 1, left before right and top before bottom (swapped
-- when given the wrong way round), each side at least AV.MIN_CROP_SIZE
-- apart; a side that is missing or not a number takes the whole image's
-- edge. A value above 1 (such as a pixel count typed by mistake) becomes
-- 1. Returns the copy and true when anything had to change.
function AV.SanitizeCrop(crop)
    local defaults = { 0, 1, 0, 1 }
    local out, changed = {}, type(crop) ~= "table"
    for i = 1, 4 do
        local v = type(crop) == "table" and tonumber(crop[i]) or nil
        if not v or v ~= v or v == math.huge or v == -math.huge then
            if type(crop) == "table" then changed = true end
            v = defaults[i]
        end
        local clamped = math.max(0, math.min(1, v))
        if clamped ~= v then changed = true end
        out[i] = clamped
    end
    for _, pair in ipairs({ { 1, 2 }, { 3, 4 } }) do
        local a, b = pair[1], pair[2]
        if out[a] > out[b] then
            out[a], out[b] = out[b], out[a]
            changed = true
        end
        if out[b] - out[a] < AV.MIN_CROP_SIZE then
            out[a], out[b] = defaults[a], defaults[b]
            changed = true
        end
    end
    return out, changed
end

-- Returns the game's information about the atlas named name
-- (C_Texture.GetAtlasInfo), or nil.
function AV.GetAtlasInfo(name)
    if type(name) ~= "string" or name == "" then return nil end
    if C_Texture and type(C_Texture.GetAtlasInfo) == "function" then
        local ok, info = pcall(C_Texture.GetAtlasInfo, name)
        if ok and type(info) == "table" then return info end
    end
    return nil
end

-- Returns false when the game says it has no atlas named name
-- (C_Texture.GetAtlasInfo returns nothing), and true otherwise, including
-- when the game offers no way to check.
function AV.IsKnownAtlas(name)
    if type(name) ~= "string" or name == "" then return false end
    if C_Texture and type(C_Texture.GetAtlasInfo) == "function" then
        local ok, info = pcall(C_Texture.GetAtlasInfo, name)
        return ok and info ~= nil
    end
    return true
end

-- Whether texture coordinates set after SetAtlas count inside the
-- atlas's own rectangle rather than in the whole sheet file. Newer game
-- clients do this: right after SetAtlas, GetTexCoord reads 0 to 1 even
-- for an atlas that is a small part of its sheet. Worked out once, from
-- the first such atlas set (AV.NoteAtlasCoords); until then (and in
-- clients that count in the whole sheet) it is false.
local atlasRelative

-- Looks at texture, which has just had SetAtlas called (coordinates
-- reset) for an atlas with info, and records whether coordinates are
-- counted inside the atlas. Needs an atlas smaller than its sheet.
function AV.NoteAtlasCoords(texture, info)
    if atlasRelative ~= nil or type(info) ~= "table" or not (texture and texture.GetTexCoord) then return end
    local l, r = info.leftTexCoord, info.rightTexCoord
    if type(l) ~= "number" or type(r) ~= "number" or (l < 0.001 and r > 0.999) then return end
    local c = { texture:GetTexCoord() }
    if #c >= 8 and type(c[1]) == "number" and type(c[7]) == "number" then
        atlasRelative = math.abs(c[1]) < 0.0001 and math.abs(c[7] - 1) < 0.0001
    elseif #c >= 2 and type(c[1]) == "number" and type(c[2]) == "number" then
        atlasRelative = math.abs(c[1]) < 0.0001 and math.abs(c[2] - 1) < 0.0001
    end
end

-- Returns true when coordinates after SetAtlas count inside the atlas.
function AV.AtlasCoordsRelative()
    return atlasRelative == true
end

-- Forgets what AV.NoteAtlasCoords found (tests), or sets it.
function AV.SetAtlasCoordsRelative(value)
    atlasRelative = value
end

-- Returns the atlas's own rectangle on its sheet as { left, right, top,
-- bottom }, or the whole sheet when the game does not say. Where
-- coordinates count inside the atlas (AV.AtlasCoordsRelative), the atlas
-- is the whole space: { 0, 1, 0, 1 }.
local function AtlasRect(name)
    if atlasRelative then return { 0, 1, 0, 1 } end
    local info = AV.GetAtlasInfo(name)
    if info and type(info.leftTexCoord) == "number" and type(info.rightTexCoord) == "number"
        and type(info.topTexCoord) == "number" and type(info.bottomTexCoord) == "number" then
        return { info.leftTexCoord, info.rightTexCoord, info.topTexCoord, info.bottomTexCoord }
    end
    return { 0, 1, 0, 1 }
end

-- Returns the atlas's own rectangle on its sheet ({ left, right, top,
-- bottom }), or the whole sheet when the game does not say.
AV.AtlasRect = AtlasRect

-- Puts the atlas named name on texture, cut out of its sheet: SetAtlas
-- with its texture coordinates reset, then the atlas's own rectangle
-- (C_Texture.GetAtlasInfo) set as the texture coordinates, so earlier
-- coordinates on the same texture (a crop, a flip, the whole sheet) can
-- never show the whole sheet. Where coordinates count inside the atlas
-- (AV.AtlasCoordsRelative), the reset already shows exactly the atlas and
-- nothing more is set. Returns false, changing nothing, for a name the
-- game does not know.
function AV.SetTextureAtlas(texture, name)
    if not texture or not AV.IsKnownAtlas(name) then return false end
    local ok, set = pcall(texture.SetAtlas, texture, name, false, nil, true)
    if not ok then ok, set = pcall(texture.SetAtlas, texture, name, false) end
    if not ok or set == false then return false end
    local info = AV.GetAtlasInfo(name)
    AV.NoteAtlasCoords(texture, info)
    if atlasRelative then return true end
    if info and type(info.leftTexCoord) == "number" and type(info.rightTexCoord) == "number"
        and type(info.topTexCoord) == "number" and type(info.bottomTexCoord) == "number" then
        texture:SetTexCoord(info.leftTexCoord, info.rightTexCoord, info.topTexCoord, info.bottomTexCoord)
    end
    return true
end

-- Turns the picture on texture by degrees (counterclockwise) by turning
-- its texture coordinates about their center, so a crop or an atlas's
-- own rectangle is kept. The turned picture is scaled so it stays inside
-- that rectangle (nothing from beside it on the sheet shows). Does
-- nothing for 0 degrees.
function AV.RotateTexCoords(texture, degrees)
    local a = math.rad(tonumber(degrees) or 0) % (2 * math.pi)
    if math.abs(a) < 1e-6 or math.abs(a - 2 * math.pi) < 1e-6 then return end
    local c = { texture:GetTexCoord() }
    if #c == 4 then
        local l, r, t, b = c[1], c[2], c[3], c[4]
        c = { l, t, l, b, r, t, r, b }
    end
    if #c < 8 then return end
    local cx = (c[1] + c[3] + c[5] + c[7]) / 4
    local cy = (c[2] + c[4] + c[6] + c[8]) / 4
    local hx = math.max(math.abs(c[1] - cx), math.abs(c[5] - cx))
    local hy = math.max(math.abs(c[2] - cy), math.abs(c[4] - cy))
    if hx <= 0 or hy <= 0 then return end
    local cos, sin = math.cos(a), math.sin(a)
    local ac, as = math.abs(cos), math.abs(sin)
    local k = math.min(hx / (hx * ac + hy * as), hy / (hy * ac + hx * as))
    for i = 1, 7, 2 do
        local dx, dy = c[i] - cx, c[i + 1] - cy
        c[i] = cx + (dx * cos + dy * sin) * k
        c[i + 1] = cy + (dy * cos - dx * sin) * k
    end
    texture:SetTexCoord(c[1], c[2], c[3], c[4], c[5], c[6], c[7], c[8])
end

--------------------------------------------------------------------------
-- Quarter turns
-- A point on the picture is (u, v), from 0 to 1, left to right and top to
-- bottom, before the turn; the same point as shown is (x, y). A turn of 90
-- is a quarter turn clockwise.
--------------------------------------------------------------------------

-- Returns turn as 0, 90, 180 or 270 (the nearest quarter turn).
function AV.NormalizeTurn(turn)
    return (math.floor((tonumber(turn) or 0) / 90 + 0.5) % 4) * 90
end

-- Returns where the picture point (u, v) shows after the turn.
function AV.TurnPoint(u, v, turn)
    turn = AV.NormalizeTurn(turn)
    if turn == 90 then return 1 - v, u end
    if turn == 180 then return 1 - u, 1 - v end
    if turn == 270 then return v, 1 - u end
    return u, v
end

-- Returns the picture point that shows at (x, y) after the turn.
function AV.UnturnPoint(x, y, turn)
    turn = AV.NormalizeTurn(turn)
    if turn == 90 then return y, 1 - x end
    if turn == 180 then return 1 - x, 1 - y end
    if turn == 270 then return 1 - y, x end
    return x, y
end

-- Returns a rectangle { left, right, top, bottom } of the picture as it
-- shows after the turn.
function AV.TurnRect(rect, turn)
    local x1, y1 = AV.TurnPoint(rect[1], rect[3], turn)
    local x2, y2 = AV.TurnPoint(rect[2], rect[4], turn)
    return { math.min(x1, x2), math.max(x1, x2), math.min(y1, y2), math.max(y1, y2) }
end

-- Returns the picture rectangle that shows as rect after the turn (the
-- reverse of AV.TurnRect).
function AV.UnturnRect(rect, turn)
    local u1, v1 = AV.UnturnPoint(rect[1], rect[3], turn)
    local u2, v2 = AV.UnturnPoint(rect[2], rect[4], turn)
    return { math.min(u1, u2), math.max(u1, u2), math.min(v1, v2), math.max(v1, v2) }
end

-- Returns the eight texture coordinates (upper left, lower left, upper
-- right, lower right corners as x, y pairs) that show part of a picture:
-- base is the picture's rectangle on its sheet (the whole file, or an
-- atlas's own rectangle), crop the kept part of the picture, turn the
-- quarter turn, and sub the part of the cropped and turned picture to
-- show (all { left, right, top, bottom }, 0 to 1).
function AV.ArtCornerCoords(base, crop, turn, sub)
    sub = sub or { 0, 1, 0, 1 }
    local out = {}
    for _, corner in ipairs({ { sub[1], sub[3] }, { sub[1], sub[4] }, { sub[2], sub[3] }, { sub[2], sub[4] } }) do
        local u, v = AV.UnturnPoint(corner[1], corner[2], turn)
        local s = crop[1] + u * (crop[2] - crop[1])
        local t = crop[3] + v * (crop[4] - crop[3])
        out[#out + 1] = base[1] + s * (base[2] - base[1])
        out[#out + 1] = base[3] + t * (base[4] - base[3])
    end
    return out
end

--------------------------------------------------------------------------
-- Size and shape
--------------------------------------------------------------------------

-- Returns the pixel size of the picture an art cfg names (width, height),
-- or nil when it is not known: an atlas's comes from the game, a
-- texture's from nativeWidth and nativeHeight.
function AV.ArtNativeSize(cfg)
    if type(cfg) ~= "table" or cfg.value == nil or cfg.value == "" then return nil end
    local w, h
    if cfg.kind == "ATLAS" then
        if tonumber(cfg.value) then return nil end
        local info = AV.GetAtlasInfo(tostring(cfg.value))
        w, h = info and tonumber(info.width), info and tonumber(info.height)
    else
        w, h = tonumber(cfg.nativeWidth), tonumber(cfg.nativeHeight)
    end
    if w and h and w > 0 and h > 0 then return w, h end
    return nil
end

-- Returns true when an art cfg's crop and turn are used: always for a
-- texture, and for an atlas with atlasCropFit set.
function AV.ArtUsesCrop(cfg)
    return type(cfg) == "table" and (cfg.kind ~= "ATLAS" or cfg.atlasCropFit == true)
end

-- Returns the fit mode an art cfg is drawn with: "FILL", "FIT", "SPAN",
-- "WRAP" or "REPEAT". An unset or unknown mode is "SPAN"; an atlas is
-- "SPAN" unless atlasCropFit is set, and never tiles or repeats.
function AV.ArtFitModeOf(cfg)
    if type(cfg) ~= "table" then return "SPAN" end
    local mode = cfg.fitMode
    if mode ~= "FILL" and mode ~= "FIT" and mode ~= "REPEAT" and mode ~= "WRAP" then mode = "SPAN" end
    if cfg.kind == "ATLAS" and (not cfg.atlasCropFit or mode == "REPEAT" or mode == "WRAP") then mode = "SPAN" end
    return mode
end

-- Returns the pixel size of the picture as it shows (cropped, then
-- turned), or nil when its size is not known.
function AV.ArtShownSize(cfg)
    local w, h = AV.ArtNativeSize(cfg)
    if not w then return nil end
    if AV.ArtUsesCrop(cfg) and cfg.crop then
        local c = AV.SanitizeCrop(cfg.crop)
        w, h = w * (c[2] - c[1]), h * (c[4] - c[3])
    end
    local turn = AV.ArtUsesCrop(cfg) and AV.NormalizeTurn(cfg.turn) or 0
    if turn == 90 or turn == 270 then w, h = h, w end
    return w, h
end

-- Returns the width and height of a w by h picture fitted inside a box
-- of boxW by boxH at its shape (a square when w or h is missing).
function AV.ArtFitInside(w, h, boxW, boxH)
    if not w or not h or w <= 0 or h <= 0 then w, h = 1, 1 end
    local s = math.min(boxW / w, boxH / h)
    return w * s, h * s
end

-- Returns the part (left, right, top, bottom, 0 to 1) of a picW by picH
-- picture that covers a region of regionW by regionH at the picture's
-- shape, trimming the overflow equally from both sides. Returns the
-- whole picture (0, 1, 0, 1) when any size is missing or not positive.
function AV.ArtCoverRect(regionW, regionH, picW, picH)
    if not regionW or not regionH or not picW or not picH
        or regionW <= 0 or regionH <= 0 or picW <= 0 or picH <= 0 then
        return 0, 1, 0, 1
    end
    local picAspect = picW / picH
    local regionAspect = regionW / regionH
    if picAspect > regionAspect then
        -- The picture is wider than the region: trim its left and right.
        local keep = regionAspect / picAspect
        return (1 - keep) / 2, 1 - (1 - keep) / 2, 0, 1
    end
    -- The picture is taller than the region: trim its top and bottom.
    local keep = picAspect / regionAspect
    return 0, 1, (1 - keep) / 2, 1 - (1 - keep) / 2
end

-- Returns the shape of a w by h picture in words: "wide 6:1", "tall
-- 1:3", "square", or nil when the size is missing. The ratio keeps one
-- decimal below 10 ("wide 2.5:1").
function AV.ArtShapeWords(w, h)
    w, h = tonumber(w), tonumber(h)
    if not w or not h or w <= 0 or h <= 0 then return nil end
    local r = w / h
    if math.abs(r - 1) < 0.03 then return "square" end
    local n = (r > 1) and r or (1 / r)
    local text = (n >= 10) and tostring(math.floor(n + 0.5)) or string.format("%.1f", n):gsub("%.0$", "")
    if r > 1 then return "wide " .. text .. ":1" end
    return "tall 1:" .. text
end

-- Returns true when two shapes (width / height ratios) are within a
-- twentieth of each other.
function AV.SameShape(ratioA, ratioB)
    if not ratioA or not ratioB or ratioA <= 0 or ratioB <= 0 then return false end
    return math.abs(math.log(ratioA / ratioB)) < 0.05
end

--------------------------------------------------------------------------
-- Problem notes
--------------------------------------------------------------------------

-- Returns a plain sentence about why an art cfg cannot show, or nil when
-- it can: an atlas whose value is a file number (a sheet, not an atlas
-- name), an atlas name the game does not know, or a texture whose value
-- is an atlas name.
function AV.ArtProblem(cfg)
    if type(cfg) ~= "table" then return nil end
    local value = cfg.value
    if value == nil or value == "" then return nil end
    value = tostring(value)
    if cfg.kind == "ATLAS" then
        if tonumber(value) then
            return "This is set to an atlas, but it holds a file number (" .. value .. "), which is a whole sheet, not one picture. Pick the atlas again with Browse."
        end
        if not AV.IsKnownAtlas(value) then
            return "The game has no atlas named \"" .. value .. "\". Pick one with Browse."
        end
        return nil
    end
    if not tonumber(value) and not value:find("[/\\]") and AV.IsKnownAtlas(value) and AV.GetAtlasInfo(value) then
        return "This is set to a texture, but \"" .. value .. "\" is an atlas name. Set Kind to Atlas, or pick it again with Browse."
    end
    return nil
end

-- Returns a plain sentence when a keep-shape fit mode cannot keep the
-- shape because the picture's size is not known (it is stretched), or
-- nil.
function AV.ArtFitNote(cfg)
    if type(cfg) ~= "table" or cfg.value == nil or cfg.value == "" then return nil end
    local mode = AV.ArtFitModeOf(cfg)
    if (mode == "FILL" or mode == "FIT") and not AV.ArtNativeSize(cfg) then
        return "Keep shape needs the picture's size, which the game doesn't give for this texture, so it is stretched. Pick it again with Browse to bring its size along."
    end
    return nil
end

-- Returns the note to show under an art picker for cfg, or nil when it
-- is fine: the problem (AV.ArtProblem) and true, or the fit note
-- (AV.ArtFitNote) and false.
function AV.ArtNote(cfg)
    local problem = AV.ArtProblem(cfg)
    if problem then return problem, true end
    local fit = AV.ArtFitNote(cfg)
    if fit then return fit, false end
    return nil
end

-- Returns the character's class color as r, g, b (the game's own class
-- colors), or nil when it can't be read. Read each time, so it follows
-- whichever character is logged in.
function AV.PlayerClassRGB()
    if type(UnitClass) ~= "function" then return nil end
    local ok, _, class = pcall(UnitClass, "player")
    if not ok or type(class) ~= "string" then return nil end
    local c = C_ClassColor and C_ClassColor.GetClassColor and C_ClassColor.GetClassColor(class)
    if not c and RAID_CLASS_COLORS then c = RAID_CLASS_COLORS[class] end
    if type(c) ~= "table" or type(c.r) ~= "number" then return nil end
    return c.r, c.g, c.b
end

-- Copies a pick onto an art cfg, keeping its blend, tint, rotation and
-- tiles: kind, value, crop, fitMode, turn, the texture's size and
-- atlasCropFit. pick is an art cfg from the art picker or the Crop and
-- fit panel, or a "Use for" asset ({ kind, value, crop, fitMode, turn,
-- width, height, atlasCropFit }, all but kind and value optional). An
-- atlas keeps a crop only with atlasCropFit; a pick without a fit mode
-- keeps the cfg's own (an atlas without atlasCropFit has none).
-- Returns art.
function AV.CopyArtPick(art, pick)
    art.kind = (pick.kind == "ATLAS") and "ATLAS" or "TEXTURE"
    art.value = tostring(pick.value or "")
    local atlasFit = art.kind == "ATLAS" and pick.atlasCropFit == true
    art.atlasCropFit = atlasFit or nil
    if art.kind == "TEXTURE" or atlasFit then
        local c = pick.crop
        art.crop = type(c) == "table" and { c[1], c[2], c[3], c[4] } or { 0, 1, 0, 1 }
    else
        art.crop = nil
    end
    local turn = AV.NormalizeTurn(pick.turn)
    art.turn = (turn ~= 0) and turn or nil
    local w = tonumber(pick.nativeWidth or pick.width)
    local h = tonumber(pick.nativeHeight or pick.height)
    if art.kind == "TEXTURE" and w and h and w > 0 and h > 0 then
        art.nativeWidth, art.nativeHeight = w, h
    else
        art.nativeWidth, art.nativeHeight = nil, nil
    end
    if pick.fitMode ~= nil then
        art.fitMode = pick.fitMode
    elseif art.kind == "ATLAS" and not atlasFit then
        art.fitMode = nil
    end
    return art
end

-- Fixes a saved art cfg in place: a crop that is not valid (see
-- AV.SanitizeCrop) is replaced. Returns true when anything changed.
function AV.FixArtConfig(cfg)
    if type(cfg) ~= "table" or cfg.crop == nil then return false end
    local crop, changed = AV.SanitizeCrop(cfg.crop)
    if changed then cfg.crop = crop end
    return changed
end

--------------------------------------------------------------------------
-- Applying an art layer
--------------------------------------------------------------------------

-- Puts texture back on the anchors it had before "Keep shape, show it
-- all" made it smaller. Does nothing when it was not made smaller.
local function RestoreRegion(texture)
    local home = texture.nyxArtHome
    if not texture.nyxArtInset or not home then return end
    texture:ClearAllPoints()
    for _, p in ipairs(home.points) do texture:SetPoint(p[1], p[2], p[3], p[4], p[5]) end
    if home.w then texture:SetSize(home.w, home.h) end
    texture.nyxArtInset = nil
end

-- Makes texture smaller inside the box its anchors give it, centered, so
-- a picW by picH picture fits at its shape: each anchor point moves in
-- by the room left over (a single-point anchor gets the smaller size
-- instead). The anchors are kept so RestoreRegion can put them back.
-- Returns false when the box has no size yet.
local function InsetRegion(texture, picW, picH)
    local bw, bh = texture:GetWidth(), texture:GetHeight()
    if not (bw and bh and bw > 0 and bh > 0) then return false end
    local fw, fh = AV.ArtFitInside(picW, picH, bw, bh)
    local ix, iy = (bw - fw) / 2, (bh - fh) / 2
    if ix < 0.25 and iy < 0.25 then return true end
    local n = texture:GetNumPoints() or 0
    if n == 0 then return false end
    local points = {}
    for i = 1, n do points[i] = { texture:GetPoint(i) } end
    texture.nyxArtHome = { points = points, w = (n == 1) and bw or nil, h = (n == 1) and bh or nil }
    texture:ClearAllPoints()
    for _, p in ipairs(points) do
        local point, x, y = p[1], p[4] or 0, p[5] or 0
        if point:find("LEFT") then x = x + ix elseif point:find("RIGHT") then x = x - ix end
        if point:find("TOP") then y = y - iy elseif point:find("BOTTOM") then y = y + iy end
        texture:SetPoint(point, p[2], p[3], x, y)
    end
    if n == 1 then texture:SetSize(fw, fh) end
    texture.nyxArtInset = true
    return true
end

-- Draws texture's art again when its parent changes size, for the fit
-- modes that depend on the size. Hooked once per texture.
local function WatchSize(texture)
    if texture.nyxArtWatched then return end
    local parent = texture.GetParent and texture:GetParent()
    if not parent or not parent.HookScript then return end
    texture.nyxArtWatched = true
    -- In a protected call: a texture whose frame is anchored to one of the
    -- game's locked frames can't be asked anything in combat (12.2), and its
    -- size then changes every frame (a buff bar's fill clip).
    parent:HookScript("OnSizeChanged", function()
        local cfg = texture.nyxArtCfg
        if not cfg then return end
        pcall(function()
            if texture:IsShown() then AV.ApplyArtLayer(texture, cfg) end
        end)
    end)
end

-- Paints the art layer described by cfg onto one Texture region, or hides
-- the region when cfg is nil. Returns true when an image was applied and
-- false when the region is hidden or shows a placeholder square (white
-- for "nothing picked", red for "the image could not be set", including
-- an atlas that holds a file number or a name the game does not know,
-- see AV.ArtProblem). SetTexture reports success even for a file ID that
-- does not exist, so a true result does not prove the image is valid.
-- A crop that is not valid is made valid in cfg first (AV.FixArtConfig). The
-- picture (the whole file, or an atlas's own rectangle cut out by
-- AV.SetTextureAtlas) is cropped, turned and fitted by its texture
-- coordinates (AV.ArtCornerCoords); "Keep shape, show it all" also makes
-- the region smaller inside its anchors. rotation then turns the texture
-- coordinates (AV.RotateTexCoords).
--------------------------------------------------------------------------
-- Animated fills
-- A painted fill sheet (Media/FillAnims/NyxFillAnim_<name>.tga) holds 64
-- frames of 256 x 16 in 2 columns and 32 rows, read left then right, top
-- to bottom, looping. Art whose picture is one of them shows one frame,
-- fitted like any picture, and AV.StepFillAnims moves its texture
-- coordinates on to the next frame at the sheet's frame rate. Only the
-- texture's own coordinates change, so it plays on NyxStudio's own bars
-- in combat too; a texture the game has locked (a buff bar's fill in
-- combat, on 12.2) is skipped.
--------------------------------------------------------------------------

AV.FILL_ANIM_PATH = "Interface\\AddOns\\NyxStudio\\Media\\FillAnims\\"
AV.FILL_ANIM_COLUMNS, AV.FILL_ANIM_ROWS, AV.FILL_ANIM_FRAMES = 2, 32, 64
-- One frame's size in pixels.
AV.FILL_ANIM_W, AV.FILL_ANIM_H = 256, 16
-- The animated fills that ship, with their frames a second, in the order
-- the picker lists them. 25 kept from the review of December 14,
-- 2026; the other 22 are in the project's _Shelf folder.
AV.NYX_FILL_ANIMS = {
    { name = "Dawnbreak", fps = 10 },
    { name = "MidnightSmoke", fps = 12 },
    { name = "Nebula", fps = 9 },
    { name = "NorthernLights", fps = 11 },
    { name = "Galaxies", fps = 10 },
    { name = "FelFire", fps = 18 },
    { name = "ChaosStorm", fps = 14 },
    { name = "AboveTheClouds", fps = 10 },
    { name = "CrashingWaves", fps = 12 },
    { name = "BloomingVine", fps = 11 },
    { name = "VoidGrasp", fps = 11 },
    { name = "Stormsurge", fps = 14 },
    { name = "Earthshaker", fps = 14 },
    { name = "DemonSigils", fps = 14 },
    { name = "WildRake", fps = 13 },
    { name = "MoonPhases", fps = 8 },
    { name = "LivingFlame", fps = 16 },
    { name = "ToxicBrew", fps = 12 },
    { name = "WitheringAsh", fps = 11 },
    { name = "ThunderPeaks", fps = 14 },
    { name = "CrimsonFlurry", fps = 14 },
    { name = "ClockworkSands", fps = 12 },
    { name = "SoulStream", fps = 12 },
    { name = "ReapersArc", fps = 13 },
    { name = "TrickstersFan", fps = 14 },
}
local ANIM_FPS = {}
for _, a in ipairs(AV.NYX_FILL_ANIMS) do ANIM_FPS[a.name] = a.fps end

-- The main color of each animated fill, read from its picture. "Match the
-- bar" (rings, glows, borders and frames) uses it, so they match the
-- painting and not the plain fill color hidden under it (December 23,
-- 2026).
AV.FILL_ANIM_COLORS = {
    AboveTheClouds = { 0.40, 0.64, 0.89 },
    BloomingVine = { 0.42, 0.88, 0.54 },
    ChaosStorm = { 0.88, 0.33, 0.48 },
    ClockworkSands = { 0.88, 0.66, 0.32 },
    CrashingWaves = { 0.30, 0.73, 0.88 },
    CrimsonFlurry = { 0.88, 0.33, 0.30 },
    Dawnbreak = { 0.96, 0.70, 0.35 },
    DemonSigils = { 0.45, 0.88, 0.30 },
    Earthshaker = { 0.88, 0.71, 0.51 },
    FelFire = { 0.63, 0.90, 0.30 },
    Galaxies = { 0.32, 0.32, 0.88 },
    LivingFlame = { 0.93, 0.51, 0.20 },
    MidnightSmoke = { 0.67, 0.51, 0.88 },
    MoonPhases = { 0.49, 0.57, 0.88 },
    Nebula = { 0.88, 0.45, 0.76 },
    NorthernLights = { 0.33, 0.57, 0.88 },
    ReapersArc = { 0.88, 0.39, 0.40 },
    SoulStream = { 0.40, 0.75, 0.78 },
    Stormsurge = { 0.40, 0.62, 0.88 },
    ThunderPeaks = { 0.57, 0.68, 0.88 },
    ToxicBrew = { 0.59, 0.88, 0.29 },
    TrickstersFan = { 0.56, 0.34, 0.88 },
    VoidGrasp = { 0.61, 0.40, 0.88 },
    WildRake = { 0.88, 0.57, 0.27 },
    WitheringAsh = { 0.88, 0.57, 0.33 },
}

-- Returns the main color (r, g, b) of a fill picture (an art cfg), or nil
-- when it isn't known: an animated fill's own color, with its tint on it;
-- any other picture's tint, unless that is white.
function AV.ArtRGB(art)
    if type(art) ~= "table" or art.value == nil or art.value == "" then return nil end
    local t = type(art.tint) == "table" and art.tint or {}
    local r, g, b = t[1] or 1, t[2] or 1, t[3] or 1
    if art.tintClass then
        local cr, cg, cb = AV.PlayerClassRGB()
        if cr then r, g, b = cr, cg, cb end
    end
    local own = AV.FILL_ANIM_COLORS[tostring(art.value):match("NyxFillAnim_(%w+)") or ""]
    if own then return own[1] * r, own[2] * g, own[3] * b end
    if r >= 0.999 and g >= 0.999 and b >= 0.999 then return nil end
    return r, g, b
end

-- Returns the color (r, g, b) "Match the bar" uses: the fill picture's
-- when it is known, else the plain fill color c.
function AV.BarMatchRGB(art, c)
    local r, g, b = AV.ArtRGB(art)
    if r then return r, g, b end
    c = type(c) == "table" and c or {}
    return c[1] or 1, c[2] or 1, c[3] or 1
end

-- Returns the texture path of animated fill name.
function AV.FillAnimPath(name)
    return AV.FILL_ANIM_PATH .. "NyxFillAnim_" .. tostring(name)
end

-- Returns the path to give the game for one of NyxStudio's own art files:
-- with ".blp" on the end when it ships as a .blp (Shared/BlpFiles.lua,
-- made by tools/make_blp.py), so the game never picks an older .tga left
-- beside it (when both are there and no ending is given, the game takes
-- the .tga: seen in game December 15, 2026). Anything else (a file ID, an
-- atlas, the game's own art, a path that already has an ending) comes back
-- as it was. Saved settings keep paths without the ending.
function AV.NyxFile(path)
    if type(path) ~= "string" or path == "" then return path end
    local list = AV.BLP_FILES
    if not list then return path end
    local key = path:gsub("/", "\\"):lower()
    if list[key] then return path .. ".blp" end
    return path
end

-- Returns the name and frame rate of an animated fill's texture path, or
-- nil.
function AV.FillAnimOf(value)
    if type(value) ~= "string" then return nil end
    local name = value:gsub("/", "\\"):match("[Ff]ill[Aa]nims\\NyxFillAnim_(%w+)$")
    if name and ANIM_FPS[name] then return name, ANIM_FPS[name] end
    return nil
end

-- The textures showing an animated fill: texture = { c = its coordinates
-- on frame 0, fps, last = the frame shown }.
AV.fillAnimTextures = setmetatable({}, { __mode = "k" })
local animDriver

-- Returns true while the player has the animated fills held still (the
-- Home tab's "Animate Nyx animated fills" turned off; saved account-wide
-- in NyxStudioDB.fillAnimStill). Requested December 14, 2026.
function AV.FillAnimsStill()
    local db = _G.NyxStudioDB
    return type(db) == "table" and db.fillAnimStill == true
end

-- Sets whether the animated fills are held still, and redraws them now.
function AV.SetFillAnimsStill(still)
    if type(_G.NyxStudioDB) ~= "table" then return end
    _G.NyxStudioDB.fillAnimStill = still and true or nil
    for _, a in pairs(AV.fillAnimTextures) do a.last = -1 end
    if AV.StepFillAnims and GetTime then AV.StepFillAnims(GetTime()) end
end

-- Moves every animated fill shown to its frame at time now.
function AV.StepFillAnims(now)
    local cols, rows, frames = AV.FILL_ANIM_COLUMNS, AV.FILL_ANIM_ROWS, AV.FILL_ANIM_FRAMES
    for tex, a in pairs(AV.fillAnimTextures) do
        local okV, vis = pcall(tex.IsVisible, tex)
        if okV and vis then
            -- Held on the first frame while the player has them still.
            -- One picture can be held still too (its art cfg's still).
            local f = (AV.FillAnimsStill() or a.still) and 0 or math.floor(now * a.fps) % frames
            if f ~= a.last then
                a.last = f
                local du, dv = (f % cols) / cols, math.floor(f / cols) / rows
                local c = a.c
                pcall(tex.SetTexCoord, tex, c[1] + du, c[2] + dv, c[3] + du, c[4] + dv, c[5] + du, c[6] + dv, c[7] + du, c[8] + dv)
            end
        end
    end
end

-- Starts the driver that steps the animated fills (once).
local function StartFillAnims()
    if animDriver or type(CreateFrame) ~= "function" then return end
    animDriver = CreateFrame("Frame")
    animDriver:SetScript("OnUpdate", function()
        if next(AV.fillAnimTextures) and GetTime then AV.StepFillAnims(GetTime()) end
    end)
end

-- Shows animated fill name on texture as a plain picture (its first
-- frame, the whole texture) and steps it like any animated fill. Returns
-- true when name is an animated fill that ships.
function AV.ShowFillAnim(texture, name)
    if not texture then return false end
    AV.fillAnimTextures[texture] = nil
    local _, fps = AV.FillAnimOf(AV.FillAnimPath(name))
    if not fps then return false end
    texture:SetTexture(AV.NyxFile(AV.FillAnimPath(name)))
    texture:SetTexCoord(0, 1 / AV.FILL_ANIM_COLUMNS, 0, 1 / AV.FILL_ANIM_ROWS)
    AV.fillAnimTextures[texture] = { c = { texture:GetTexCoord() }, fps = fps, last = -1 }
    StartFillAnims()
    return true
end

-- Returns an animated fill's frames a second, or nil.
function AV.FillAnimInfo(name)
    for _, a in ipairs(AV.NYX_FILL_ANIMS) do
        if a.name == name then return a.fps end
    end
    return nil
end

--------------------------------------------------------------------------
-- Animated fill shape and companion background (December 14, 2026)
-- The animated fills are painted 16 times as long as they are thick
-- (frames 256 x 16). A bar with one keeps that shape unless the player
-- chose to size it freely (cfg.animShapeFree), and picking one as a fill
-- texture brings the same painting's Nyx background. Used by Resource
-- Bars and the Cast Bar.
--------------------------------------------------------------------------
AV.ANIM_RATIO = 16
AV.ANIM_SIZES = {
    { key = "S", text = "Small", long = 160, short = 10 },
    { key = "M", text = "Medium", long = 192, short = 12 },
    { key = "L", text = "Large", long = 256, short = 16 },
    { key = "XL", text = "Extra large", long = 320, short = 20 },
    { key = "XXL", text = "Huge", long = 384, short = 24 },
}

-- Returns true when any of cfg[keys...] is a Nyx animated fill.
function AV.UsesAnimatedArt(cfg, keys)
    if type(cfg) ~= "table" then return false end
    for _, k in ipairs(keys) do
        local art = cfg[k]
        if type(art) == "table" and AV.FillAnimOf(art.value) then return true end
    end
    return false
end

-- Returns a bar cfg's long and short side.
local function AnimSides(cfg)
    local w, h = tonumber(cfg.width) or 200, tonumber(cfg.height) or 22
    if cfg.orientation == "VERTICAL" then return h, w end
    return w, h
end

-- Sets a bar cfg's long and short side.
local function SetAnimSides(cfg, long, short)
    if cfg.orientation == "VERTICAL" then cfg.width, cfg.height = short, long else cfg.width, cfg.height = long, short end
end

-- Returns true when the bar is (within half a step) 16 times as long as
-- thick.
function AV.HasAnimShape(cfg)
    local long, short = AnimSides(cfg)
    return math.abs(long - short * AV.ANIM_RATIO) <= AV.ANIM_RATIO / 2
end

-- Gives the bar the 16:1 shape, keeping its length (thickness at least 4).
function AV.FitAnimShape(cfg)
    local long = AnimSides(cfg)
    local short = math.max(4, math.floor(long / AV.ANIM_RATIO + 0.5))
    SetAnimSides(cfg, short * AV.ANIM_RATIO, short)
end

-- Sets the bar to one of AV.ANIM_SIZES (by key). Returns true when found.
function AV.SetAnimSize(cfg, key)
    for _, s in ipairs(AV.ANIM_SIZES) do
        if s.key == key then SetAnimSides(cfg, s.long, s.short); return true end
    end
    return false
end

-- Returns the key of the AV.ANIM_SIZES size the bar has, or nil.
function AV.AnimSizeOf(cfg)
    local long, short = AnimSides(cfg)
    for _, s in ipairs(AV.ANIM_SIZES) do
        if s.long == long and s.short == short then return s.key end
    end
    return nil
end

-- The ratio (width over height) the size sliders keep while locked.
function AV.AnimLockRatio(cfg)
    return cfg.orientation == "VERTICAL" and 1 / AV.ANIM_RATIO or AV.ANIM_RATIO
end

-- The menu choices for AV.ANIM_SIZES.
function AV.AnimSizeChoices()
    local list = {}
    for _, z in ipairs(AV.ANIM_SIZES) do
        list[#list + 1] = { value = z.key, text = ("%s (%d x %d)"):format(z.text, z.long, z.short) }
    end
    return list
end

-- The question asked before sizing a bar with an animated fill freely.
AV.ANIM_SHAPE_QUESTION = "Nyx animated fills are painted to be 16 times as long as they are thick (like 256 x 16). Other shapes stretch or squash the painting.\n\nSize this bar freely anyway?"

-- Returns the background art that goes with fill art fillArt when it is
-- a Nyx animated fill: the same painting's Nyx background, made from back
-- (the bar's background art now, kept for its other settings) or a new
-- art cfg. Returns nil when nothing should change: fillArt isn't an
-- animated fill, it has no background, back is already it, or back is a
-- picture of the player's own (not a Nyx background).
function AV.CompanionBack(fillArt, back)
    local name = type(fillArt) == "table" and AV.FillAnimOf(fillArt.value)
    if not name or not AV.NyxBackPath then return nil end
    local known = false
    for _, b in ipairs(AV.NYX_BACKS or {}) do if b == name then known = true end end
    if not known then return nil end
    local value = type(back) == "table" and tostring(back.value or "") or ""
    if value ~= "" and value:find(AV.BACK_PATH, 1, true) ~= 1 then return nil end
    local path = AV.NyxBackPath(name)
    if value == path then return nil end
    local new = {}
    if type(back) == "table" then for k, v in pairs(back) do new[k] = v end else new = AV.CreateDefaultArtLayerConfig() end
    new.blend = new.blend or "BLEND"
    AV.CopyArtPick(new, { kind = "TEXTURE", value = path, width = 512, height = AV.NYX_FILL_HEIGHT, fitMode = "FILL" })
    return new
end

function AV.ApplyArtLayer(texture, cfg)
    if not texture then return false end
    RestoreRegion(texture)
    texture.nyxArtCfg = nil
    AV.fillAnimTextures[texture] = nil

    if not cfg then
        texture:Hide()
        return false
    end
    texture:Show()
    AV.FixArtConfig(cfg)
    pcall(texture.SetRotation, texture, 0)

    local value = cfg.value
    local ok, base
    local mode = AV.ArtFitModeOf(cfg)
    -- An animated fill shows one frame: it can't repeat along the bar.
    local animName, animFps = AV.FillAnimOf(value)
    if animName and (mode == "REPEAT" or mode == "WRAP") then mode = "FILL" end

    if value == nil or value == "" then
        texture:SetColorTexture(1, 1, 1, 0.15) -- nothing picked: translucent white placeholder
        ok = false
    elseif cfg.kind == "ATLAS" then
        ok = not tonumber(value) and AV.SetTextureAtlas(texture, tostring(value))
        if ok then
            base = AtlasRect(tostring(value))
        else
            texture:SetColorTexture(1, 0, 0, 0.35) -- not an atlas the game knows: translucent red
        end
    else -- "TEXTURE" (the default when kind is unset)
        -- Repeat along the bar and Tile set the texture's wrap mode with
        -- the picture, so coordinates past 1 repeat it instead of
        -- stretching its last column.
        local nw = AV.ArtNativeSize(cfg)
        local file = AV.NyxFile(value)
        if mode == "REPEAT" then
            ok = pcall(texture.SetTexture, texture, file, "REPEAT", "REPEAT")
        elseif mode == "WRAP" and nw then
            ok = pcall(texture.SetTexture, texture, file, "REPEAT", "CLAMP")
        else
            ok = pcall(texture.SetTexture, texture, file)
        end
        if ok then
            base = { 0, 1, 0, 1 }
            if animName then base = { 0, 1 / AV.FILL_ANIM_COLUMNS, 0, 1 / AV.FILL_ANIM_ROWS } end
        else
            texture:SetColorTexture(1, 0, 0, 0.35) -- the call failed: translucent red
        end
    end

    local nw, nh = AV.ArtNativeSize(cfg)
    if ok and mode == "WRAP" and not nw then mode = "SPAN" end
    if ok and mode == "REPEAT" then
        local tx = math.max(1, math.floor(cfg.tileCountX or 1))
        local ty = math.max(1, math.floor(cfg.tileCountY or 1))
        pcall(texture.SetHorizTile, texture, tx > 1)
        pcall(texture.SetVertTile, texture, ty > 1)
        texture:SetTexCoord(0, tx, 0, ty)
    elseif ok and mode == "WRAP" then
        -- How many pictures fit end to end at the region's height.
        local rw, rh = texture:GetWidth(), texture:GetHeight()
        local count = 1
        if rw and rh and rw > 0 and rh > 0 and nh > 0 then count = (rw / rh) / (nw / nh) end
        count = math.max(0.05, count)
        pcall(texture.SetHorizTile, texture, true)
        pcall(texture.SetVertTile, texture, false)
        texture:SetTexCoord(0, count, 0, 1)
        texture.nyxArtCfg = cfg
        WatchSize(texture)
    else
        pcall(texture.SetHorizTile, texture, false)
        pcall(texture.SetVertTile, texture, false)
    end

    if ok and mode ~= "REPEAT" and mode ~= "WRAP" then
        local uses = AV.ArtUsesCrop(cfg)
        local crop = (uses and cfg.crop) and AV.SanitizeCrop(cfg.crop) or { 0, 1, 0, 1 }
        local turn = uses and AV.NormalizeTurn(cfg.turn) or 0
        local sub = { 0, 1, 0, 1 }
        local sw, sh = AV.ArtShownSize(cfg)
        if sw and mode == "FILL" then
            local rw, rh = texture:GetWidth(), texture:GetHeight()
            sub = { AV.ArtCoverRect(rw, rh, sw, sh) }
            texture.nyxArtCfg = cfg
            WatchSize(texture)
        elseif sw and mode == "FIT" then
            InsetRegion(texture, sw, sh)
            texture.nyxArtCfg = cfg
            WatchSize(texture)
        end
        local c = AV.ArtCornerCoords(base, crop, turn, sub)
        if turn == 0 then
            texture:SetTexCoord(c[1], c[5], c[2], c[4])
        else
            texture:SetTexCoord(c[1], c[2], c[3], c[4], c[5], c[6], c[7], c[8])
        end
    end

    -- Rotation turns a picture; tint and blend mode are applied in every
    -- case, including to a placeholder square.
    if ok then AV.RotateTexCoords(texture, cfg.rotation) end
    local tint = cfg.tint or { 1, 1, 1, 1 }
    local tr, tg, tb = tint[1], tint[2], tint[3]
    if cfg.tintClass then
        local cr, cg, cb = AV.PlayerClassRGB()
        if cr then tr, tg, tb = cr, cg, cb end
    end
    texture:SetVertexColor(tr, tg, tb, tint[4] or 1)
    texture:SetBlendMode(cfg.blend or "BLEND")

    if ok and animName then
        AV.fillAnimTextures[texture] = { c = { texture:GetTexCoord() }, fps = animFps, last = 0, still = cfg.still == true or nil }
        StartFillAnims()
    end

    return ok
end

--------------------------------------------------------------------------
-- Curated presets
-- The built-in list of textures offered by the texture views and the
-- catalogue. Every value is a texture file ID stored as a string.
--------------------------------------------------------------------------

-- Each entry is { name, category, kind, value }; presets saved by the
-- user may also carry a crop. "Atlas Sheet" entries are the whole texture
-- sheets the game cuts its interface icons from, so loading one shows the
-- entire sheet and not a single icon.

AV.ArtPresets = {
    { name = "Class Hall - Background", category = "Class Hall Backdrop", kind = "TEXTURE", value = "1450462" },
    { name = "Class Hall - Internal Background", category = "Class Hall Backdrop", kind = "TEXTURE", value = "1450463" },
    { name = "Class Hall - Frame", category = "Class Hall Backdrop", kind = "TEXTURE", value = "1450464" },
    { name = "Class Hall - Frame (Alt)", category = "Class Hall Backdrop", kind = "TEXTURE", value = "1450465" },
    { name = "Class Hall - UI Chrome", category = "Class Hall Backdrop", kind = "TEXTURE", value = "1450466" },
    { name = "Class Hall - Mission List Icons", category = "Class Hall Backdrop", kind = "TEXTURE", value = "1451401" },
    { name = "Class Hall - UI Chrome (Vertical)", category = "Class Hall Backdrop", kind = "TEXTURE", value = "1498431" },
    { name = "Class Hall - Combat Ally", category = "Class Hall Backdrop", kind = "TEXTURE", value = "1498803" },
    { name = "Class Hall - Combat Ally 2", category = "Class Hall Backdrop", kind = "TEXTURE", value = "1498805" },
    { name = "Class Hall - Combat Ally Background", category = "Class Hall Backdrop", kind = "TEXTURE", value = "1498831" },

    { name = "Atlas Sheet - Pet Battle HUD", category = "Atlas Sheet", kind = "TEXTURE", value = "878877" },
    { name = "Atlas Sheet - Quest Map Log", category = "Atlas Sheet", kind = "TEXTURE", value = "904010" },
    { name = "Atlas Sheet - Talent Frame", category = "Atlas Sheet", kind = "TEXTURE", value = "921230" },
    { name = "Atlas Sheet - Garrison UI", category = "Atlas Sheet", kind = "TEXTURE", value = "939608" },
    { name = "Atlas Sheet - Garrison UI 2", category = "Atlas Sheet", kind = "TEXTURE", value = "939609" },
    { name = "Atlas Sheet - Monk UI", category = "Atlas Sheet", kind = "TEXTURE", value = "969834" },
    { name = "Atlas Sheet - Loot Toast", category = "Atlas Sheet", kind = "TEXTURE", value = "1005293" },
    { name = "Atlas Sheet - Cinematic Buttons", category = "Atlas Sheet", kind = "TEXTURE", value = "1030215" },
    { name = "Atlas Sheet - Object Icons", category = "Atlas Sheet", kind = "TEXTURE", value = "1121272" },
    { name = "Atlas Sheet - Store Services", category = "Atlas Sheet", kind = "TEXTURE", value = "1146909" },
    { name = "Atlas Sheet - Cinematic Buttons (Large)", category = "Atlas Sheet", kind = "TEXTURE", value = "5548240" },

    { name = "Covenant Choice - Selection UI", category = "Covenant", kind = "TEXTURE", value = "3533320" },
    { name = "Covenant Sanctum - Kyrian", category = "Covenant", kind = "TEXTURE", value = "3546365" },
    { name = "Covenant Sanctum - Venthyr", category = "Covenant", kind = "TEXTURE", value = "3586251" },
    { name = "Covenant Sanctum - Night Fae", category = "Covenant", kind = "TEXTURE", value = "3586254" },
    { name = "Covenant Sanctum - Necrolord", category = "Covenant", kind = "TEXTURE", value = "3640934" },
    { name = "Covenant Renown - Kyrian", category = "Covenant", kind = "TEXTURE", value = "3893187" },
    { name = "Covenant Renown - Venthyr", category = "Covenant", kind = "TEXTURE", value = "3893178" },
    { name = "Covenant Renown - Night Fae", category = "Covenant", kind = "TEXTURE", value = "3893181" },
    { name = "Covenant Renown - Necrolord", category = "Covenant", kind = "TEXTURE", value = "3893184" },

    { name = "Reputation Crest - Tuskarr", category = "Reputation Crest", kind = "TEXTURE", value = "236697" },

    { name = "Bar Frame - Fire", category = "Bar Skin", kind = "TEXTURE", value = "458992" },
    { name = "Bar Frame - Ice", category = "Bar Skin", kind = "TEXTURE", value = "458996" },
    { name = "Bar Frame - Air", category = "Bar Skin", kind = "TEXTURE", value = "458988" },
    { name = "Bar Frame - Water", category = "Bar Skin", kind = "TEXTURE", value = "459016" },
    { name = "Bar Frame - Rock", category = "Bar Skin", kind = "TEXTURE", value = "459008" },
    { name = "Bar Frame - Alliance", category = "Bar Skin", kind = "TEXTURE", value = "457295" },
    { name = "Bar Frame - Horde", category = "Bar Skin", kind = "TEXTURE", value = "457306" },
    { name = "Bar Frame - Metal (Bronze)", category = "Bar Skin", kind = "TEXTURE", value = "457312" },
    { name = "Bar Frame - Metal (Gold)", category = "Bar Skin", kind = "TEXTURE", value = "457314" },
    { name = "Bar Frame - Metal (Rusted)", category = "Bar Skin", kind = "TEXTURE", value = "457316" },
    { name = "Bar Frame - Metal (Plain)", category = "Bar Skin", kind = "TEXTURE", value = "457315" },
    { name = "Bar Frame - Wood (Planks)", category = "Bar Skin", kind = "TEXTURE", value = "457325" },
    { name = "Bar Frame - Wood (Boards)", category = "Bar Skin", kind = "TEXTURE", value = "457324" },
    { name = "Bar Frame - Stone (Design)", category = "Bar Skin", kind = "TEXTURE", value = "457321" },
    { name = "Bar Frame - Stone (Tan)", category = "Bar Skin", kind = "TEXTURE", value = "457323" },
    { name = "Bar Frame - Mechanical", category = "Bar Skin", kind = "TEXTURE", value = "457311" },
    { name = "Bar Frame - Default (Blizzard)", category = "Bar Skin", kind = "TEXTURE", value = "457328" },
    { name = "Bar Frame - Onyxia (Whelp Bar)", category = "Bar Skin", kind = "TEXTURE", value = "457319" },
    { name = "Bar Frame - Cho'gall", category = "Bar Skin", kind = "TEXTURE", value = "462333" },
    { name = "Bar Frame - Atramedes (Circular)", category = "Bar Skin", kind = "TEXTURE", value = "457566" },
    { name = "Bar Frame - N'Zoth", category = "Bar Skin", kind = "TEXTURE", value = "3193609" },
    { name = "Bar Fill - Deathwing Tentacle", category = "Bar Skin", kind = "TEXTURE", value = "533964" },
    { name = "Bar Fill - Garrosh Energy", category = "Bar Skin", kind = "TEXTURE", value = "898405" },
    { name = "Bar Fill - Jaina", category = "Bar Skin", kind = "TEXTURE", value = "2565843" },
    { name = "Bar Fill - Lady Ashvane", category = "Bar Skin", kind = "TEXTURE", value = "2981813" },

    { name = "Soul Shard - Warlock HUD Icon", category = "Resource Icon", kind = "TEXTURE", value = "4715166" },
    { name = "Sparkle - Blue", category = "Sparkle / Prism / Naaru", kind = "TEXTURE", value = "166928" },
    { name = "Sparkle - Green", category = "Sparkle / Prism / Naaru", kind = "TEXTURE", value = "166929" },
    { name = "Prism - Glass", category = "Sparkle / Prism / Naaru", kind = "TEXTURE", value = "850705" },
    { name = "Naaru Glow - Blue", category = "Sparkle / Prism / Naaru", kind = "TEXTURE", value = "125060" },
    { name = "Naaru Glow - White", category = "Sparkle / Prism / Naaru", kind = "TEXTURE", value = "125062" },
    { name = "Naaru Skin - White", category = "Sparkle / Prism / Naaru", kind = "TEXTURE", value = "125066" },

    -- Generic decorative interface textures: borders, glows, rings and
    -- emblems that work as an overlay on a bar or icon.
    { name = "Icon Border - Glow Ring", category = "UI Decoration", kind = "TEXTURE", value = "130728" },
    { name = "Button Glow (Check)", category = "UI Decoration", kind = "TEXTURE", value = "130723" },
    { name = "Glow Star", category = "UI Decoration", kind = "TEXTURE", value = "130725" },
    { name = "Action Button Border", category = "UI Decoration", kind = "TEXTURE", value = "130739" },
    { name = "Debuff Border", category = "UI Decoration", kind = "TEXTURE", value = "130758" },
    { name = "Totem Border", category = "UI Decoration", kind = "TEXTURE", value = "130926" },
    { name = "Death Knight Blood Rune (Glow)", category = "UI Decoration", kind = "TEXTURE", value = "130888" },
    { name = "Halo Ring (Main Menu)", category = "UI Decoration", kind = "TEXTURE", value = "7673171" },
    { name = "Draenei Platform Crystal (Glow)", category = "UI Decoration", kind = "TEXTURE", value = "131927" },
    { name = "Guild Bank Emblem Border", category = "UI Decoration", kind = "TEXTURE", value = "132069" },
    { name = "PvP Banner Emblem", category = "UI Decoration", kind = "TEXTURE", value = "136751" },
    { name = "Runecarving Sigil Mask (Kyrian)", category = "UI Decoration", kind = "TEXTURE", value = "4071453" },
    { name = "Legion Chain (Main Menu)", category = "UI Decoration", kind = "TEXTURE", value = "1447027" },
}

--------------------------------------------------------------------------
-- Custom presets
-- Adding the user's own saved textures to the preset list.
--------------------------------------------------------------------------

-- Size and turn kept with a favorite (width, height, turn), copied from
-- extra onto a preset entry or a saved favorite. Missing fields are
-- cleared.
local function CopyExtra(dst, extra)
    if type(extra) ~= "table" then return end
    dst.width, dst.height = tonumber(extra.width), tonumber(extra.height)
    local turn = AV.NormalizeTurn(extra.turn)
    dst.turn = (turn ~= 0) and turn or nil
end

-- Returns the saved favorite named name, or nil.
local function SavedArtPreset(name)
    for _, p in ipairs(AV.db and AV.db.customArtPresets or {}) do
        if p.name == name then return p end
    end
    return nil
end

-- Adds a preset to AV.ArtPresets, or updates the existing preset that has
-- the same name. category is optional: a favorite passes its own, and its
-- entry is marked favorite. The saved favorite's size and turn (see
-- AV.SaveCustomArtPreset) come along. Safe to call repeatedly:
-- Library.lua calls it at every login for each saved custom preset.
function AV.RegisterArtPreset(name, kind, value, crop, category)
    local saved = category and SavedArtPreset(name)
    for _, p in ipairs(AV.ArtPresets) do
        if p.name == name then
            p.kind, p.value, p.crop = kind, value, crop
            if category then p.category, p.favorite = category, true end
            if saved then CopyExtra(p, saved) end
            return
        end
    end
    local entry = { name = name, kind = kind, value = value, crop = crop, category = category, favorite = category and true or nil }
    if saved then CopyExtra(entry, saved) end
    table.insert(AV.ArtPresets, entry)
end

-- Stores a custom preset in the saved variables (adding it, or updating
-- the saved one that has the same name) and registers it in AV.ArtPresets
-- so every tool can offer it. category is the player's group for it
-- (default AV.FAVORITES_CATEGORY, or the saved one's own when it is
-- updated). extra, optional, is { width, height, turn }: the picture's
-- pixel size and quarter turn, kept so keep-shape fitting works when the
-- favorite is picked again. Called by "Save to favorites" in the texture
-- views and by the WA Decoder's Add buttons.
function AV.SaveCustomArtPreset(name, kind, value, crop, category, extra)
    AV.db.customArtPresets = AV.db.customArtPresets or {}
    for _, p in ipairs(AV.db.customArtPresets) do
        if p.name == name then
            p.kind, p.value, p.crop = kind, value, crop
            if category then p.category = AV.TidyFavoriteCategory(category) end
            CopyExtra(p, extra)
            AV.RegisterArtPreset(name, kind, value, crop, p.category)
            return
        end
    end
    category = AV.TidyFavoriteCategory(category)
    local saved = { name = name, kind = kind, value = value, crop = crop, category = category }
    CopyExtra(saved, extra)
    table.insert(AV.db.customArtPresets, saved)
    AV.RegisterArtPreset(name, kind, value, crop, category)
end

-- Kind, value and crop of every built-in preset, by name. Removing a
-- favorite that shares a built-in preset's name puts the built-in values
-- back.
local builtInArt = {}
for _, p in ipairs(AV.ArtPresets) do
    builtInArt[p.name] = { kind = p.kind, value = p.value, crop = p.crop, category = p.category }
end

-- Removes the saved custom preset named name and takes it out of
-- AV.ArtPresets. Returns true when a saved preset was removed.
function AV.RemoveCustomArtPreset(name)
    local removed = false
    local saved = AV.db and AV.db.customArtPresets or {}
    for i = #saved, 1, -1 do
        if saved[i].name == name then
            table.remove(saved, i)
            removed = true
        end
    end
    for i = #AV.ArtPresets, 1, -1 do
        local p = AV.ArtPresets[i]
        if p.name == name then
            local original = builtInArt[name]
            if original then
                p.kind, p.value, p.crop = original.kind, original.value, original.crop
                p.width, p.height, p.turn = nil, nil, nil
                p.category, p.favorite = original.category, nil
            else
                table.remove(AV.ArtPresets, i)
            end
        end
    end
    return removed
end
