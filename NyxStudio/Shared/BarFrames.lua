-- NyxStudio/Shared/BarFrames.lua
-- Last updated: December 6, 2026 10:04pm Pacific
--
-- Borders and Nyx fills for the Cast Bar and Resource Bars.
--   AV.BORDER_STYLES     the nine borders (Media/Borders), each one
--                        texture in the game's backdrop edge layout, so
--                        it fits any width, height or direction
--   AV.NewBarBorder      draws one border around a bar, in a colour
--   AV.FixBorderSettings puts a bar's border settings in order (and
--                        takes off art a bar may not use)
--   AV.UI.BorderPicker   the Border part of the bars' Art sub-tab
-- The Nyx fills (Media/Frames/NyxFill_*) are added to the art picker's
-- list (category "Nyx Fills"): AV.NYX_FILLS, 75 of them; art saved with a
-- fill that is gone is taken off (AV.DropRemovedNyxFills).
--
-- The painted frames of 1.5.50 and 1.5.51 were retired in 1.5.52 (they
-- did not blend well). A bar saved with one keeps that frame's dark
-- background colour as its own Background colour.

local ADDON_NAME, NS = ...
NS.AV = NS.AV or {}
local AV = NS.AV
AV.UI = AV.UI or {}

-- The Nyx fills' folder (it held the painted frames too).
AV.FRAME_PATH = "Interface\\AddOns\\NyxStudio\\Media\\Frames\\"
AV.BORDER_PATH = "Interface\\AddOns\\NyxStudio\\Media\\Borders\\"

--------------------------------------------------------------------------
-- Borders
-- seat: how far in from the texture's outer edge the bar sits, in 28ths
-- of the edge size (tools: borders/make_borders.py). tint = false: the
-- border keeps its own colours (Shadow is always black).
--------------------------------------------------------------------------

AV.BORDER_STYLES = {
    { key = "Line", seat = 24, tip = "A crisp single line." },
    { key = "Double", seat = 24, tip = "Two thin lines." },
    { key = "Bevel", seat = 24, tip = "A raised frame, lit from the top left." },
    { key = "Glow", seat = 24, tip = "A line with a soft glow outside it." },
    { key = "Round", seat = 21, tip = "Rounded corners." },
    { key = "Bracket", seat = 24, tip = "A thin line with heavy corner brackets." },
    { key = "Gem", seat = 24, tip = "A line with a small gem on each corner." },
    { key = "Cut", seat = 17, tip = "Angled, cut-off corners." },
    { key = "Shadow", seat = 23.5, tint = false, tip = "A soft black shadow. Always black, so it takes no color." },
}

-- Edge sizes offered (the border's thickness in the texture's terms).
AV.BORDER_SIZE_MIN, AV.BORDER_SIZE_MAX, AV.BORDER_SIZE_DEFAULT = 6, 24, 12

-- Returns the style entry for key, or nil.
function AV.BorderStyle(key)
    for _, s in ipairs(AV.BORDER_STYLES) do
        if s.key == key then return s end
    end
    return nil
end

-- Returns an edge size as a whole number in the offered range.
function AV.ClampBorderSize(v)
    v = math.floor((tonumber(v) or AV.BORDER_SIZE_DEFAULT) + 0.5)
    return math.max(AV.BORDER_SIZE_MIN, math.min(AV.BORDER_SIZE_MAX, v))
end

-- Returns how far a border reaches past the bar on every side.
function AV.BorderOutset(key, size)
    local s = AV.BorderStyle(key)
    if not s then return 0 end
    return math.floor(AV.ClampBorderSize(size) * s.seat / 28 + 0.5)
end

-- Returns the border a bar's settings show (a style key), or nil (the
-- plain thin edge).
function AV.ShownBorder(cfg)
    if type(cfg) ~= "table" then return nil end
    return AV.BorderStyle(cfg.edgeStyle) and cfg.edgeStyle or nil
end

-- Returns how far cfg's border reaches past the bar (0 with none).
function AV.BarBorderOutset(cfg)
    local key = AV.ShownBorder(cfg)
    return key and AV.BorderOutset(key, cfg.edgeSize) or 0
end

-- Returns the border's colour (r, g, b, a): white for a border that takes
-- no colour, the given match colour (mr, mg, mb) with Match on, else
-- cfg.edgeColor.
function AV.BorderColor(cfg, mr, mg, mb)
    local s = AV.BorderStyle(cfg and cfg.edgeStyle)
    if s and s.tint == false then return 1, 1, 1, 1 end
    if cfg and cfg.edgeMatch ~= false and mr then return mr, mg, mb, 1 end
    local c = type(cfg) == "table" and type(cfg.edgeColor) == "table" and cfg.edgeColor or { 1, 1, 1, 1 }
    return c[1] or 1, c[2] or 1, c[3] or 1, c[4] or 1
end

-- The background every bar starts with (Cast Bar, Resource Bars, buff
-- bars, tracker bars): plain black, 60% solid, no picture. Color and
-- opacity can be changed, and a background picture added, per bar.
AV.DEFAULT_BAR_BG = { 0, 0, 0, 0.6 }

-- Returns true when a bar's settings make it vertical.
function AV.IsVerticalBar(cfg)
    return type(cfg) == "table" and cfg.orientation == "VERTICAL"
end

-- The painted frames' own background colours (retired in 1.5.52), so a
-- bar saved with one keeps its background.
local OLD_FRAME_BG = {
    Fire1 = { 0.150, 0.102, 0.099 }, Fire2 = { 0.150, 0.083, 0.067 }, Ice1 = { 0.068, 0.088, 0.110 }, Ice2 = { 0.067, 0.135, 0.150 },
    Arcane1 = { 0.142, 0.067, 0.150 }, Arcane2 = { 0.095, 0.067, 0.150 }, Nature1 = { 0.122, 0.141, 0.078 }, Nature2 = { 0.098, 0.141, 0.102 },
    Shadow1 = { 0.123, 0.089, 0.150 }, Shadow2 = { 0.117, 0.117, 0.150 }, Light1 = { 0.150, 0.112, 0.067 }, Light2 = { 0.076, 0.100, 0.150 },
    Steam1 = { 0.150, 0.102, 0.067 }, Steam2 = { 0.110, 0.071, 0.061 }, Venom1 = { 0.134, 0.150, 0.079 }, Venom2 = { 0.108, 0.104, 0.110 },
    Human = { 0.067, 0.085, 0.150 }, Dwarf = { 0.075, 0.085, 0.150 }, Gnome = { 0.110, 0.087, 0.079 }, Draenei = { 0.091, 0.093, 0.150 },
    Worgen = { 0.150, 0.078, 0.087 }, VoidElf = { 0.084, 0.067, 0.150 }, Lightforged = { 0.150, 0.145, 0.112 }, DarkIron = { 0.118, 0.082, 0.082 },
    KulTiran = { 0.067, 0.123, 0.150 }, BloodElf = { 0.150, 0.114, 0.067 }, Undead = { 0.132, 0.117, 0.150 }, Tauren = { 0.067, 0.110, 0.150 },
    Goblin = { 0.142, 0.150, 0.112 }, Zandalari = { 0.150, 0.110, 0.067 }, Pandaren = { 0.150, 0.135, 0.088 }, Earthen = { 0.150, 0.104, 0.068 },
    Haranir = { 0.092, 0.067, 0.150 }, Warrior = { 0.110, 0.106, 0.106 }, Paladin = { 0.110, 0.093, 0.061 }, Hunter = { 0.110, 0.095, 0.061 },
    Hunter2 = { 0.088, 0.110, 0.075 }, Rogue = { 0.110, 0.092, 0.092 }, Priest = { 0.092, 0.083, 0.110 }, Shaman = { 0.110, 0.091, 0.061 },
    Mage = { 0.110, 0.061, 0.080 }, Warlock = { 0.095, 0.110, 0.072 }, Monk = { 0.083, 0.110, 0.088 }, Druid = { 0.110, 0.098, 0.065 },
    DemonHunter = { 0.099, 0.096, 0.110 },
}

-- Puts a bar's border settings in order: edgeStyle a style key or nil,
-- edgeSize in range, edgeColor a colour, edgeMatch true unless false. A
-- retired painted frame (frameArt, bgShade) becomes the bar's Background
-- colour. artFields (optional) names the bar's art settings, which
-- AV.SweepBarArt checks; who (optional) names the bar in a chat line
-- when art is taken off. Returns cfg.
function AV.FixBorderSettings(cfg, artFields, who)
    if type(cfg) ~= "table" then return cfg end
    if artFields and AV.SweepBarArt then
        local cleared = AV.SweepBarArt(cfg, artFields)
        if #cleared > 0 and who and NS.Print then
            NS.Print(("took a Nyx fill that no longer ships off %s."):format(who))
        end
    end
    if cfg.frameArt ~= nil then
        local c = OLD_FRAME_BG[cfg.frameArt]
        if c then
            local steps = math.max(-3, math.min(3, math.floor((tonumber(cfg.bgShade) or 0) + 0.5)))
            local k = 1.3 ^ steps
            cfg.bgColor = { math.min(1, c[1] * k), math.min(1, c[2] * k), math.min(1, c[3] * k), 1 }
        end
        cfg.frameArt = nil
    end
    cfg.bgShade = nil
    if not AV.BorderStyle(cfg.edgeStyle) then cfg.edgeStyle = nil end
    cfg.edgeSize = AV.ClampBorderSize(cfg.edgeSize)
    if type(cfg.edgeColor) ~= "table" then cfg.edgeColor = { 1, 1, 1, 1 } end
    cfg.edgeMatch = cfg.edgeMatch ~= false
    return cfg
end

--------------------------------------------------------------------------
-- Drawing a border
--------------------------------------------------------------------------

local BarBorder = {}
BarBorder.__index = BarBorder

-- Creates a border holder (a backdrop frame) inside parent, whose level
-- the caller sets. Returns the object; obj.holder is that frame.
function AV.NewBarBorder(parent)
    local holder = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    holder:Hide()
    return setmetatable({ holder = holder }, BarBorder)
end

-- Draws border key around bar at edge size size (any size above 0) in
-- r, g, b, a; hides it when key is not a border.
function BarBorder:Apply(key, bar, size, r, g, b, a)
    local h = self.holder
    if not AV.BorderStyle(key) or not bar then
        h:Hide()
        self.key = nil
        return
    end
    -- Not clamped here: a scaled-down preview draws it thinner.
    size = math.max(1, tonumber(size) or AV.BORDER_SIZE_DEFAULT)
    local o = math.floor(size * AV.BorderStyle(key).seat / 28 + 0.5)
    h:ClearAllPoints()
    h:SetPoint("TOPLEFT", bar, "TOPLEFT", -o, o)
    h:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", o, -o)
    if self.key ~= key or self.size ~= size then
        pcall(h.SetBackdrop, h, { edgeFile = AV.BORDER_PATH .. "NyxBorder_" .. key, edgeSize = size })
        self.key, self.size = key, size
    end
    pcall(h.SetBackdropBorderColor, h, r or 1, g or 1, b or 1, a or 1)
    h:Show()
end

function BarBorder:Hide()
    self.holder:Hide()
end

--------------------------------------------------------------------------
-- Names and developer flags of the Nyx fills
--------------------------------------------------------------------------

-- Names shown for fills whose key isn't plain words.
local LABELS = {
    BloodElf = "Blood Elf", VoidElf = "Void Elf", DarkIron = "Dark Iron", KulTiran = "Kul Tiran",
    DemonHunter = "Demon Hunter", DeathKnight = "Death Knight", LightVoid = "Light and Void",
    Sands = "Sands of Time", Jade = "Jade Mist", Ice = "Frost",
}

-- Returns the place of fill name among the shipped fills of its family
-- (1 for the first listed), or nil when it is not shipped.
local function FamilyRank(name, base)
    local rank = 0
    for _, fill in ipairs(AV.NYX_FILLS or {}) do
        if fill:match("^(%a+)%d+$") == base then
            rank = rank + 1
            if fill == name then return rank end
        end
    end
    return nil
end

-- Returns the plain name made from a fill's key: "Fire 1", "Blood Elf".
-- Numbers count the shipped fills of the family from 1, so the file
-- NyxFill_Fire3 shows as Fire 1 when it is the family's first.
local function PlainLabel(name)
    name = tostring(name or "")
    if LABELS[name] then return LABELS[name] end
    local base, num = name:match("^(%a+)(%d+)$")
    if base then return (LABELS[base] or base) .. " " .. (FamilyRank(name, base) or num) end
    return name
end

-- Returns a developer table (renameArt, removeArt or reviseArt) entry
-- for key, or nil. Never creates anything.
local function DevEntry(tableName, key)
    local db = NS.GetDB and NS:GetDB()
    local dev = type(db) == "table" and db.dev
    local t = type(dev) == "table" and dev[tableName]
    return type(t) == "table" and t[key] or nil
end

-- Returns the name shown for a Nyx fill: a developer's new name, then
-- the name baked into Shared/FrameNames.lua, then the plain name.
function AV.NyxFillLabel(fill)
    local dev = DevEntry("renameArt", "FILL:" .. tostring(fill))
    if type(dev) == "string" and dev ~= "" then return dev end
    local baked = NS.FillNames and NS.FillNames[fill]
    if type(baked) == "string" and baked ~= "" then return baked end
    return PlainLabel(fill)
end

-- Returns how a Nyx fill is flagged: "remove" (tagged for removal in
-- developer mode, or removed by a bake), "revise", or nil.
function AV.NyxFillFlag(fill)
    if NS.FillRemoved and NS.FillRemoved[fill] then return "remove" end
    if DevEntry("removeArt", "FILL:" .. tostring(fill)) ~= nil then return "remove" end
    if DevEntry("reviseArt", "FILL:" .. tostring(fill)) ~= nil then return "revise" end
    return nil
end

-- The Nyx fills in the order the picker lists them: the grays made for
-- tinting, then themes, then classes. Each is a 512 x 64 file in
-- Media/Frames (NyxFill_<key>.tga) that repeats end to end.
AV.NYX_FILLS = {
    "Neutral1", "Neutral2", "Neutral3", "Neutral4",
    "Fire3", "Fire4", "Fire5", "Fel1", "Fel2", "Fel3", "Void1", "Void2", "Void3", "Nature3", "Nature4", "Arcane3", "Arcane4", "Ice3", "Ice4", "Ice5",
    "Unholy1", "Unholy2", "Blood1", "Blood2", "Moon1", "Moon2", "Moon3", "Sun1", "Sun2", "Stars1", "Stars2", "Holy1", "Holy2",
    "Storm1", "Storm2", "Earth1", "Earth2", "Water1", "Water2", "Sands1", "Sands2", "Jade1", "Jade2", "Venom3", "Venom4", "Titan1", "Titan2", "LightVoid1", "LightVoid2",
    "DeathKnight1", "DeathKnight2", "DemonHunter2", "DemonHunter3", "Druid1", "Druid2", "Evoker1", "Evoker2", "Hunter1", "Hunter2", "Mage1", "Mage2", "Monk1", "Monk2",
    "Paladin2", "Paladin3", "Priest2", "Priest3", "Rogue2", "Rogue3", "Shaman2", "Shaman3", "Warlock1", "Warlock2", "Warrior1", "Warrior2",
}

--------------------------------------------------------------------------
-- Nyx fills in the art picker
--------------------------------------------------------------------------

-- Each fill's width on the full-size art (all are 64 high); used as the
-- picture's shape for "Keep shape".
AV.NYX_FILL_WIDTHS = {}
for _, fill in ipairs(AV.NYX_FILLS) do AV.NYX_FILL_WIDTHS[fill] = 512 end
AV.NYX_FILL_HEIGHT = 64
AV.NYX_FILL_CATEGORY = "Nyx Fills"

-- Returns the texture path of Nyx fill name.
function AV.NyxFillPath(name)
    return AV.FRAME_PATH .. "NyxFill_" .. tostring(name)
end

-- Returns the fill name of a Nyx fill's texture path, or nil.
function AV.NyxFillNameFromPath(value)
    if type(value) ~= "string" then return nil end
    local name = value:gsub("/", "\\"):match("[Ff]rames\\NyxFill_([%w]+)$")
    if name and AV.NYX_FILL_WIDTHS[name] then return name end
    return nil
end

-- Returns the Nyx fill names in the order the picker lists them.
function AV.NyxFillNames()
    local out = {}
    for _, fill in ipairs(AV.NYX_FILLS) do
        if AV.NYX_FILL_WIDTHS[fill] then out[#out + 1] = fill end
    end
    return out
end

-- Returns true when there is at least one Nyx fill to pick.
function AV.HasNyxFills()
    return #AV.NyxFillNames() > 0
end

-- Returns true when an art value is in the Nyx fills' folder.
local function InFillFolder(value)
    value = tostring(value or ""):lower():gsub("/", "\\")
    return value:find(AV.FRAME_PATH:lower(), 1, true) == 1
end

-- Returns true when an art value is one of the Nyx fills shipped now.
function AV.IsNyxArt(value)
    return InFillFolder(value) and AV.NyxFillNameFromPath(value) ~= nil
end

-- Returns true when an art value points into the Nyx fills' folder at a
-- file that no longer ships (a removed fill or a retired painted frame).
function AV.IsRemovedNyxFill(value)
    return type(value) == "string" and InFillFolder(value) and AV.NyxFillNameFromPath(value) == nil
end

-- Takes every removed Nyx fill off the saved settings under root: a list
-- entry (favorites, recent picks) that is a removed fill is taken out of
-- its list; any other table whose value is one loses its picture (value
-- and the barOK mark set to nil); a Cast Bar stage texture naming a fill
-- that is gone is cleared. Returns how many were taken off.
function AV.DropRemovedNyxFills(root)
    local count, seen = 0, {}
    local function walk(t, depth)
        if type(t) ~= "table" or seen[t] or depth > 20 then return end
        seen[t] = true
        for i = #t, 1, -1 do
            local e = t[i]
            if type(e) == "table" and AV.IsRemovedNyxFill(e.value) then
                table.remove(t, i)
                count = count + 1
            end
        end
        if AV.IsRemovedNyxFill(t.value) then
            t.value, t.barOK = nil, nil
            count = count + 1
        end
        -- A mark left from a fill this art no longer shows goes quietly.
        if AV.IsRemovedNyxFill(t.barOK) then t.barOK = nil end
        for i = 1, 4 do
            local v = t["stageArt" .. i]
            if type(v) == "string" and not AV.NYX_FILL_WIDTHS[v] then
                t["stageArt" .. i] = nil
                count = count + 1
            end
        end
        for _, v in pairs(t) do
            if type(v) == "table" then walk(v, depth + 1) end
        end
    end
    walk(root, 0)
    return count
end

-- The saved tables that can hold bar art.
AV.ART_SAVED_TABLES = { "NyxStudioDB", "NyxStudioCooldownsDB", "NyxStudioViewerDB", "NyxStudioThemesDB",
    "NyxStudioCastBarDB", "NyxStudioResourcesDB" }

-- Runs AV.DropRemovedNyxFills over every saved table and says so in chat
-- when anything was taken off. Returns the count.
function AV.DropRemovedNyxFillsEverywhere()
    local n = 0
    for _, name in ipairs(AV.ART_SAVED_TABLES) do
        n = n + AV.DropRemovedNyxFills(_G[name])
    end
    if n > 0 and NS.Print then
        NS.Print(("took off %d Nyx fill%s that no longer ship%s; new fills are coming."):format(n, n == 1 and "" or "s", n == 1 and "s" or ""))
    end
    return n
end

-- Adds every Nyx fill to the art presets (AV.ArtPresets) once, as
-- "Nyx Fill - <name>" in AV.NYX_FILL_CATEGORY, with its shape.
function AV.RegisterNyxFills()
    if not AV.ArtPresets then return end
    local have = {}
    for _, p in ipairs(AV.ArtPresets) do have[p.name] = true end
    for _, p in ipairs(AV.ArtPresets) do if p.nyxFill then have[p.nyxFill] = true end end
    for _, fill in ipairs(AV.NyxFillNames()) do
        if not have[fill] then
            table.insert(AV.ArtPresets, {
                name = "Nyx Fill - " .. AV.NyxFillLabel(fill), category = AV.NYX_FILL_CATEGORY, kind = "TEXTURE",
                value = AV.NyxFillPath(fill), width = AV.NYX_FILL_WIDTHS[fill], height = AV.NYX_FILL_HEIGHT,
                nyx = true, nyxFill = fill,
            })
        end
    end
    AV.RefreshNyxFillPresets()
end

-- Brings the Nyx fill presets up to date with the developer's names and
-- flags: each shows its name (devOriginalName keeps the plain one while
-- renamed), and devRemove or devRevise mark it the way the art list's
-- pictures are marked. A fill removed by a bake is taken out.
function AV.RefreshNyxFillPresets()
    if not AV.ArtPresets then return end
    for i = #AV.ArtPresets, 1, -1 do
        local p = AV.ArtPresets[i]
        if p.nyxFill then
            if NS.FillRemoved and NS.FillRemoved[p.nyxFill] then
                table.remove(AV.ArtPresets, i)
            else
                local plain = "Nyx Fill - " .. PlainLabel(p.nyxFill)
                p.name = "Nyx Fill - " .. AV.NyxFillLabel(p.nyxFill)
                p.devOriginalName = (p.name ~= plain) and plain or nil
                local flag = AV.NyxFillFlag(p.nyxFill)
                p.devRemove = (flag == "remove") or nil
                p.devRevise = (flag == "revise") or nil
            end
        end
    end
end
AV.RegisterNyxFills()

-- Removed fills come off the saved settings as soon as they load, before
-- any tool draws its bars (this file loads before the tools).
local fillSweep = CreateFrame("Frame")
fillSweep:RegisterEvent("ADDON_LOADED")
fillSweep:SetScript("OnEvent", function(self, event, name)
    if name ~= ADDON_NAME then return end
    self:UnregisterEvent("ADDON_LOADED")
    AV.DropRemovedNyxFillsEverywhere()
end)

--------------------------------------------------------------------------
-- Which pictures a bar may use
-- The Cast Bar and Resource Bars take only the Nyx fills and pictures
-- shaped like the bar (the art picker's Bars / Fills). Art saved before
-- that rule, or of a shape nobody knows, is taken off the bar once;
-- art that passes is marked (barOK, the picture it passed for) so a later
-- change of the bar's size never takes it off. The mark belongs to that
-- picture: a new picture put in the same place is checked again.
--------------------------------------------------------------------------

-- Returns the width and height an art setting shows (its file's size,
-- cut by the crop, turned when turned a quarter), or nil when unknown.
function AV.BarArtShape(art)
    if type(art) ~= "table" then return nil end
    local w, h
    if art.kind == "ATLAS" then
        if AV.AtlasSize then w, h = AV.AtlasSize(art.value) end
    else
        w, h = tonumber(art.nativeWidth), tonumber(art.nativeHeight)
    end
    if not w or not h or w <= 0 or h <= 0 then return nil end
    local c = type(art.crop) == "table" and art.crop or nil
    if c and (art.kind ~= "ATLAS" or art.atlasCropFit) then
        w = w * math.max(0, (tonumber(c[2]) or 1) - (tonumber(c[1]) or 0))
        h = h * math.max(0, (tonumber(c[4]) or 1) - (tonumber(c[3]) or 0))
    end
    local turn = tonumber(art.turn) or 0
    if turn % 180 == 90 then w, h = h, w end
    if w <= 0 or h <= 0 then return nil end
    return w, h
end

-- Returns true when art's barOK mark is for the picture it now shows. An
-- older mark (true, before the mark named its picture) counts for the
-- picture it is on.
local function PassedFor(art)
    if art.barOK == true then art.barOK = tostring(art.value) end
    return art.barOK ~= nil and art.barOK == tostring(art.value)
end

-- Turned copies of art for vertical bars, by the art table they came from
-- (rebuilt when that art changes).
local turnedForBar = setmetatable({}, { __mode = "k" })

-- Returns art as it is drawn on a bar: on a vertical bar, a picture that
-- shows wider than tall (after its own crop and turn) is turned a quarter
-- more, so a picture made for bars runs along the bar by itself. Art that
-- already shows tall, or of unknown size, is drawn as it is. The saved
-- art is never changed; a turned copy is returned.
function AV.ArtForBar(art, vertical)
    if not vertical or type(art) ~= "table" then return art end
    local w, h = AV.BarArtShape(art)
    if not w or w <= h then return art end
    local key = table.concat({ tostring(art.value), tostring(art.turn), tostring(art.kind),
        tostring(art.crop and table.concat(art.crop, ",")), tostring(art.fitMode), tostring(art.blend),
        tostring(art.rotation), tostring(art.alpha), tostring(art.tint and table.concat(art.tint, ",")), tostring(art.tintClass) }, "|")
    local hit = turnedForBar[art]
    if hit and hit.key == key then return hit.copy end
    local copy = {}
    for k, v in pairs(art) do copy[k] = v end
    copy.turn = ((tonumber(art.turn) or 0) + 90) % 360
    turnedForBar[art] = { key = key, copy = copy }
    return copy
end

-- Returns true when art may be used on a w by h bar: no picture, a Nyx
-- fill, this picture already passed (barOK), or a picture whose shape
-- fits the bar the way Bars / Fills judges it.
function AV.BarArtAllowed(art, w, h)
    if type(art) ~= "table" then return true end
    if art.value == nil or art.value == "" then return true end
    if PassedFor(art) or AV.IsNyxArt(art.value) then return true end
    w, h = tonumber(w), tonumber(h)
    if not w or not h or w <= 0 or h <= 0 then return false end
    local aw, ah = AV.BarArtShape(art)
    return aw ~= nil and AV.ArtFitsRatio and AV.ArtFitsRatio(aw, ah, w / h) or false
end

-- Checks the art settings fields of cfg (a bar's settings): a Nyx fill
-- that no longer ships is taken off (the field set to nil). Any other
-- picture stays, whatever its shape (the art picker offers bars only
-- bar-shaped pictures). Returns the names of the fields cleared.
function AV.SweepBarArt(cfg, fields)
    local cleared = {}
    if type(cfg) ~= "table" then return cleared end
    for _, field in ipairs(fields) do
        local art = cfg[field]
        if type(art) == "table" and AV.IsRemovedNyxFill(art.value) then
            cfg[field] = nil
            cleared[#cleared + 1] = field
        end
    end
    return cleared
end


--------------------------------------------------------------------------
-- Icon rings: ring art and glow
-- The round ring round the Cast Bar's spell icon and a resource bar's
-- icon and ring can be NyxStudio's own ring or one of Legion's relic
-- rings; any ring (round or square) can glow, still or pulsing, in the
-- ring's colour.
--------------------------------------------------------------------------

AV.RELIC_RINGS = { "Arcane", "Blood", "Fel", "Fire", "Frost", "Holy", "Iron", "Life", "Shadow", "Water", "Wind" }
-- A relic ring's size as a multiple of the icon's, so its hole fits the
-- icon.
AV.RELIC_RING_SIZE = 1.5
-- NyxStudio's own icon glows (Media/Borders), white: a soft glow fading
-- outward from the icon's outline, like the bar border's Glow style. Made
-- by tools/make_ring_glows.py; SPREAD (the glow's width each side as a
-- fraction of the outline's width) must match it.
AV.RING_GLOW_FILES = {
    ROUND = "Interface\\AddOns\\NyxStudio\\Media\\Borders\\NyxGlow_Round",
    SQUARE = "Interface\\AddOns\\NyxStudio\\Media\\Borders\\NyxGlow_Square",
}
AV.RING_GLOW_SPREAD = 0.40
-- Where the glow starts around each ring, as a multiple of the icon's
-- width: on the ring's outer edge, so it hugs the ring with no gap. The
-- round ring (the game's tracking border), the square ring, and the relic
-- rings.
AV.RING_EDGE = { ROUND = 1.05, SQUARE = 1.22, RELIC = 1.3 }
-- How long one pulse takes (seconds, one way) and how faint it gets.
AV.RING_PULSE_SECONDS, AV.RING_PULSE_LOW = 0.8, 0.25

-- The ring for each icon shape: its texture, its size as a multiple of
-- the icon size, and how far its center sits from the icon's center as a
-- share of the ring's size (x right, y up). The round ring is
-- Interface\Minimap\MiniMap-TrackingBorder, whose circle sits up and to the
-- left in its picture; the square ring is NyxStudio's own NyxRing_Square
-- (white, so it tints cleanly).
AV.ICON_RINGS = {
    ROUND = { texture = 136430, size = 2, x = 13 / 72, y = -14 / 72 },
    SQUARE = { texture = "Interface\\AddOns\\NyxStudio\\Media\\Borders\\NyxRing_Square", size = 1.24, x = 0, y = 0 },
}

-- Returns true when a colour is white (no tint).
function AV.IsWhite(c)
    return type(c) ~= "table" or ((c[1] or 1) >= 0.999 and (c[2] or 1) >= 0.999 and (c[3] or 1) >= 0.999)
end

-- Tints a ring texture. White keeps the texture's own colours; any other
-- colour first turns it gray so the tint shows true.
function AV.TintRing(ring, c)
    if AV.IsWhite(c) then
        pcall(ring.SetDesaturated, ring, false)
        ring:SetVertexColor(1, 1, 1, 1)
    else
        pcall(ring.SetDesaturated, ring, true)
        ring:SetVertexColor(c[1] or 1, c[2] or 1, c[3] or 1, 1)
    end
end

-- Returns the menu choices for the ring art.
function AV.RingArtChoices()
    local out = { { value = "DEFAULT", text = "Nyx ring" } }
    for _, k in ipairs(AV.RELIC_RINGS) do out[#out + 1] = { value = k, text = k .. " relic" } end
    return out
end

-- Returns a ring art key in order: "DEFAULT" or a relic's name.
function AV.CleanRingArt(v)
    for _, k in ipairs(AV.RELIC_RINGS) do
        if v == k then return v end
    end
    return "DEFAULT"
end

-- Returns a ring glow setting in order: "NONE", "GLOW" or "PULSE".
function AV.CleanRingGlow(v)
    if v == "GLOW" or v == "PULSE" then return v end
    return "NONE"
end

-- Puts a relic ring on texture ring, centred on icon (iconSize across).
-- Returns true when it was set.
function AV.ApplyRelicRing(ring, art, icon, iconSize)
    if AV.CleanRingArt(art) == "DEFAULT" then return false end
    pcall(ring.SetAtlas, ring, "Relic-" .. art .. "-Slot")
    ring:ClearAllPoints()
    ring:SetSize(iconSize * AV.RELIC_RING_SIZE, iconSize * AV.RELIC_RING_SIZE)
    ring:SetPoint("CENTER", icon, "CENTER", 0, 0)
    return true
end

local RingGlow = {}
RingGlow.__index = RingGlow

-- Creates a ring glow on parent (one texture, added light, under the
-- ring) with its pulse. Returns the object; obj.tex is the texture.
function AV.NewRingGlow(parent)
    local tex = parent:CreateTexture(nil, "BORDER", nil, 7)
    tex:Hide()
    local pulse = tex:CreateAnimationGroup()
    local fade = pulse:CreateAnimation("Alpha")
    fade:SetFromAlpha(1)
    fade:SetToAlpha(AV.RING_PULSE_LOW)
    fade:SetDuration(AV.RING_PULSE_SECONDS)
    fade:SetSmoothing("IN_OUT")
    pulse:SetLooping("BOUNCE")
    return setmetatable({ tex = tex, pulse = pulse }, RingGlow)
end

-- Returns true when a relic ring is the icon's border: a round icon with
-- its ring shown and a relic ring chosen. A relic ring has no glow and no
-- other border.
function AV.RelicIsBorder(round, art, showRing)
    return (round and showRing and AV.CleanRingArt(art) ~= "DEFAULT") and true or false
end

-- Returns the width of an icon's outline (where its glow starts): the
-- ring's outer edge when the ring shows, else the border's (iconSize plus
-- border on each side), else the icon's own edge. For a rectangular icon
-- call it once with the width and once with the height.
function AV.RingGlowEdge(round, art, iconSize, showRing, border)
    local edge = iconSize + 2 * (border or 0)
    if showRing then
        local key = round and ((AV.CleanRingArt(art) ~= "DEFAULT") and "RELIC" or "ROUND") or "SQUARE"
        edge = math.max(edge, iconSize * AV.RING_EDGE[key])
    end
    return edge
end

-- Shows the glow (style "GLOW" or "PULSE"; "NONE" hides it) round icon
-- (iconSize across), round or square, in r, g, b: a soft glow fading
-- outward from the icon's outline (see AV.RingGlowEdge; showRing and
-- border say what the outline is). Hidden while a relic ring is the
-- border (AV.RelicIsBorder). iconHeight (optional) is a square-style
-- icon's height when it is not as tall as it is wide: the glow then
-- follows its rectangle.
function RingGlow:Apply(style, round, art, icon, iconSize, r, g, b, showRing, border, iconHeight)
    style = AV.CleanRingGlow(style)
    local tex = self.tex
    if style == "NONE" or not icon or AV.RelicIsBorder(round, art, showRing) then
        self.pulse:Stop()
        tex:Hide()
        return
    end
    pcall(tex.SetTexture, tex, AV.RING_GLOW_FILES[round and "ROUND" or "SQUARE"])
    tex:SetTexCoord(0, 1, 0, 1)
    pcall(tex.SetBlendMode, tex, "BLEND")
    local spread = 1 + 2 * AV.RING_GLOW_SPREAD
    local size = AV.RingGlowEdge(round, art, iconSize, showRing, border) * spread
    local height = size
    if not round and iconHeight and iconHeight ~= iconSize then
        height = AV.RingGlowEdge(round, art, iconHeight, showRing, border) * spread
    end
    tex:SetVertexColor(r or 1, g or 1, b or 1, 1)
    tex:ClearAllPoints()
    tex:SetSize(size, height)
    tex:SetPoint("CENTER", icon, "CENTER", 0, 0)
    tex:Show()
    if style == "PULSE" then
        if not self.pulse:IsPlaying() then self.pulse:Play() end
    else
        self.pulse:Stop()
        tex:SetAlpha(1)
    end
end

function RingGlow:Hide()
    self.pulse:Stop()
    self.tex:Hide()
end

--------------------------------------------------------------------------
-- Border picker
-- The Border part of the Cast Bar's and Resource Bars' Art sub-tab: the
-- border's colour (or Match), its size, a note, and a grid of None and
-- the nine borders, each drawn round a small sample bar.
--------------------------------------------------------------------------

AV.BORDER_PICK_CELL_W, AV.BORDER_PICK_CELL_H = 128, 44
AV.BORDER_PICK_SAMPLE_W, AV.BORDER_PICK_SAMPLE_H = 84, 10
-- The edge size the samples are drawn at.
AV.BORDER_PICK_SAMPLE_SIZE = 10

-- opts:
--   x, y, w, h            where the picker sits in parent
--   get(), set(key)       the border in the draft (nil: none)
--   getColor(), setColor(r, g, b, a)
--   getMatch(), setMatch(on)
--   getSize(), setSize(n)
--   matchColor()          the colour Match uses (r, g, b)
--   matchLabel            the Match check's text
--   matchWhat             what Match follows, for the note ("the ring color")
--   noneNote              the note and tooltip for None (optional)
--   changed()             runs after any change
-- Returns the picker; picker:Sync() redraws it from the draft.
function AV.UI.BorderPicker(parent, opts)
    local UI = NS.UI
    local p = CreateFrame("Frame", nil, parent)
    p:SetSize(opts.w, opts.h)
    p:SetPoint("TOPLEFT", parent, "TOPLEFT", opts.x, opts.y)
    p.opts = opts

    local function Changed()
        if opts.changed then opts.changed() end
        p:Sync()
    end

    -- Turns a control (a check, a swatch or a slider) on or off, dimmed
    -- when off.
    local function Enable(w, on)
        if w.swatch then pcall(w.swatch.SetEnabled, w.swatch, on) end
        if w.slider then pcall(w.slider.SetEnabled, w.slider, on) end
        if w == p.match then w:SetEnabled(on) end
        w:SetAlpha(on and 1 or UI.DISABLED_ALPHA)
    end

    p.swatch = UI.Swatch(p, opts.getColor, function(r, g, b, a, cls)
        opts.setColor(r, g, b, a, cls)
        Changed()
    end)
    p.colorLabel = UI.Row(p, 0, "Color", p.swatch, 0, 80)
    p.match = UI.Check(p, opts.matchLabel or "Match the ring color", function() return opts.getMatch() end, function(v)
        opts.setMatch(v and true or false)
        Changed()
    end)
    p.match:SetPoint("TOPLEFT", p, "TOPLEFT", 224, -2)
    UI.Tooltip(p.match, "Match", "The border takes the bar's ring color (on a resource bar, its color scheme's ring color, or its fill color), so a color scheme from the Colors tab colors the border too.")

    p.size = UI.Slider(p, 160, AV.BORDER_SIZE_MIN, AV.BORDER_SIZE_MAX, 1, function() return AV.ClampBorderSize(opts.getSize()) end,
        function(v)
            opts.setSize(AV.ClampBorderSize(v))
            Changed()
        end)
    p.sizeLabel = UI.Row(p, -28, "Size", p.size, 0, 80)
    UI.Tooltip(p.size, "Size", "How thick the border is. It grows outward, so the bar keeps its size.")

    p.note = UI.At(UI.Text(p, "", nil, UI.MUTED, opts.w), p, 0, -56)

    local cols = math.max(1, math.floor((opts.w + 6) / (AV.BORDER_PICK_CELL_W + 6)))
    p.cols = cols
    p.gridTop = -76
    p.cells = {}

    -- The grid's entries: None, then each border.
    local entries = { { key = nil, label = "None" } }
    for _, s in ipairs(AV.BORDER_STYLES) do entries[#entries + 1] = { key = s.key, label = s.key, tip = s.tip } end

    for i, e in ipairs(entries) do
        local b = UI.Button(p, AV.BORDER_PICK_CELL_W, AV.BORDER_PICK_CELL_H, e.label)
        local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
        b:SetPoint("TOPLEFT", p, "TOPLEFT", col * (AV.BORDER_PICK_CELL_W + 6), p.gridTop - row * (AV.BORDER_PICK_CELL_H + 6))
        local fs = b:GetFontString()
        fs:ClearAllPoints()
        fs:SetPoint("BOTTOM", b, "BOTTOM", 0, 4)
        local sample = CreateFrame("Frame", nil, b)
        sample:SetSize(AV.BORDER_PICK_SAMPLE_W, AV.BORDER_PICK_SAMPLE_H)
        sample:SetPoint("TOP", b, "TOP", 0, -12)
        b.bg = sample:CreateTexture(nil, "BACKGROUND")
        b.bg:SetAllPoints(sample)
        b.fill = sample:CreateTexture(nil, "ARTWORK")
        b.fill:SetPoint("TOPLEFT", sample, "TOPLEFT", 0, 0)
        b.fill:SetSize(AV.BORDER_PICK_SAMPLE_W * 0.6, AV.BORDER_PICK_SAMPLE_H)
        b.sample = sample
        b.border = AV.NewBarBorder(sample)
        b.border.holder:SetFrameLevel(sample:GetFrameLevel() + 1)
        b.key = e.key
        b:SetScript("OnClick", function()
            opts.set(e.key)
            Changed()
        end)
        UI.Tooltip(b, e.label, e.tip or opts.noneNote or "No border: the bar's thin dark edge.")
        p.cells[i] = b
    end

    function p:Sync()
        local key = opts.get()
        local style = AV.BorderStyle(key)
        self.swatch:Refresh()
        self.match:Refresh()
        self.size:Refresh()
        local match = opts.getMatch()
        local mr, mg, mb = opts.matchColor()
        local cfg = { edgeStyle = key, edgeMatch = match, edgeColor = { opts.getColor() } }
        local r, g, b = AV.BorderColor(cfg, mr, mg, mb)
        local takesColour = style ~= nil and style.tint ~= false
        Enable(self.swatch, takesColour and not match)
        Enable(self.match, takesColour)
        Enable(self.size, style ~= nil)
        self.colorLabel:SetAlpha(takesColour and not match and 1 or UI.DISABLED_ALPHA)
        self.sizeLabel:SetAlpha(style and 1 or UI.DISABLED_ALPHA)
        if not style then
            self.note:SetText(opts.noneNote or "No border: the bar keeps its thin dark edge.")
        elseif not takesColour then
            self.note:SetText(key .. ": always black, so it takes no color.")
        else
            self.note:SetText(key .. (match and (", matching " .. (opts.matchWhat or "the bar's colors") .. ".") or ", in its own color."))
        end
        -- Samples: every border in the colour the bar would use.
        for _, cell in ipairs(self.cells) do
            cell.bg:SetColorTexture(0.06, 0.06, 0.08, 1)
            cell.fill:SetColorTexture(mr or 0.6, mg or 0.4, mb or 1, 1)
            local cr, cg, cb = AV.BorderColor({ edgeStyle = cell.key, edgeMatch = match, edgeColor = cfg.edgeColor }, mr, mg, mb)
            cell.border:Apply(cell.key, cell.sample, AV.BORDER_PICK_SAMPLE_SIZE, cr, cg, cb, 1)
            cell:SetSelected(cell.key == key)
        end
        return r, g, b
    end

    p:Sync()
    return p
end
