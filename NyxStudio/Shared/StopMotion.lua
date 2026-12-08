-- NyxStudio/Shared/StopMotion.lua
-- Last updated: November 15, 2026 2:53pm Pacific
--
-- The game's own stop motions: animations drawn as a grid of frames
-- inside one atlas (the list and their settings are in
-- StopMotionData.lua). This file finds a stop motion by atlas name, works
-- out the true shape of one frame, cuts one frame out of the atlas, plays
-- a stop motion with the game's FlipBook animation, keeps the list the
-- views show and handles the player's saved stop motion favorites.
-- StopMotionView.lua holds the view.

local ADDON_NAME, NS = ...
NS.AV = NS.AV or {}
local AV = NS.AV

-- The tag color used for a stop motion row in the WA Decoder and the
-- favorites list.
if AV.UI and AV.UI.KIND_COLORS then
    AV.UI.KIND_COLORS["STOP MOTION"] = AV.UI.KIND_COLORS["STOP MOTION"] or { 0.3, 1, 0.75 }
end

--------------------------------------------------------------------------
-- Finding a stop motion
-- Each game entry also gets kind = "ATLAS" and value = its atlas, so the
-- shared search list (AV.BuildCatalogueList) can show it.
--------------------------------------------------------------------------

local byAtlas = {}
for _, e in ipairs(AV.StopMotionData or {}) do
    e.kind = "ATLAS"
    e.value = e.atlas
    byAtlas[e.atlas:lower()] = e
end

-- Returns the game's stop motion that uses atlas (any letter case), or
-- nil when atlas is not one of them.
function AV.FindStopMotion(atlas)
    if type(atlas) ~= "string" then return nil end
    return byAtlas[atlas:lower()]
end

--------------------------------------------------------------------------
-- Shape of one frame
--------------------------------------------------------------------------

-- Returns the width and height in pixels of one frame: the atlas size
-- divided by the grid.
function AV.StopMotionFrameSize(entry)
    local columns, rows = math.max(1, entry.columns or 1), math.max(1, entry.rows or 1)
    return (entry.width or 64) / columns, (entry.height or 64) / rows
end

-- Returns the largest whole-pixel size with the frame's true shape that
-- fits in boxW by boxH.
function AV.FitStopMotion(entry, boxW, boxH)
    local fw, fh = AV.StopMotionFrameSize(entry)
    local scale = math.min(boxW / fw, boxH / fh)
    return math.max(1, math.floor(fw * scale + 0.5)), math.max(1, math.floor(fh * scale + 0.5))
end

--------------------------------------------------------------------------
-- Cutting out one frame
-- An atlas is a rectangle inside a bigger sheet file that also holds
-- other art. Where SetTexCoord counts in the whole file, a frame's
-- corners are worked out inside the atlas rectangle that
-- C_Texture.GetAtlasInfo gives, the way the game's own profession dial
-- does; where it counts inside the atlas (AV.AtlasCoordsRelative), the
-- rectangle is 0 to 1.
--------------------------------------------------------------------------

-- Returns the atlas rectangle in its sheet file: left, right, top,
-- bottom (0 to 1). The whole file when the game does not know the atlas.
function AV.StopMotionAtlasRect(atlas)
    local info
    if C_Texture and C_Texture.GetAtlasInfo then
        local ok, result = pcall(C_Texture.GetAtlasInfo, atlas)
        if ok then info = result end
    end
    if type(info) ~= "table" or info.leftTexCoord == nil then return 0, 1, 0, 1 end
    -- Where coordinates count inside the atlas, the atlas is 0 to 1.
    if AV.AtlasCoordsRelative and AV.AtlasCoordsRelative() then return 0, 1, 0, 1 end
    return info.leftTexCoord, info.rightTexCoord, info.topTexCoord, info.bottomTexCoord
end

-- Returns the file coordinates (left, right, top, bottom) of frame index
-- (0 is the first; counts across each row from the top left). An index
-- past the last real frame gives the last real frame.
function AV.StopMotionCellCoords(entry, index)
    local columns, rows = math.max(1, entry.columns or 1), math.max(1, entry.rows or 1)
    local frames = math.max(1, math.min(entry.frames or columns * rows, columns * rows))
    local i = math.max(0, math.min(math.floor(index or 0), frames - 1))
    local col, row = i % columns, math.floor(i / columns)
    local l, r, t, b = AV.StopMotionAtlasRect(entry.atlas)
    local cw, ch = (r - l) / columns, (b - t) / rows
    return l + col * cw, l + (col + 1) * cw, t + row * ch, t + (row + 1) * ch
end

-- Shows frame index of the stop motion on texture as a still picture.
-- Returns false when the atlas could not be set.
function AV.SetStopMotionFrame(texture, entry, index)
    if not texture or not entry then return false end
    if not pcall(texture.SetAtlas, texture, entry.atlas, false, nil, true) then return false end
    if AV.NoteAtlasCoords and AV.GetAtlasInfo then AV.NoteAtlasCoords(texture, AV.GetAtlasInfo(entry.atlas)) end
    pcall(texture.SetTexCoord, texture, AV.StopMotionCellCoords(entry, index))
    return true
end

-- Shows one still frame (the middle one: the first frame of many effects
-- is empty) on texture and sizes it to the frame's true shape fitted in
-- boxW by boxH. The caller anchors the texture. Returns the size used.
function AV.SetStopMotionThumbnail(texture, entry, boxW, boxH)
    local w, h = AV.FitStopMotion(entry, boxW, boxH)
    texture:SetSize(w, h)
    AV.SetStopMotionFrame(texture, entry, math.floor(((entry.frames or 1) - 1) / 2))
    return w, h
end

--------------------------------------------------------------------------
-- Playing
-- The game's FlipBook animation plays the frames inside the atlas: it is
-- given the grid, the number of real frames (it stops on the last one),
-- a frame size of 0 (the atlas divided by the grid), the time for one
-- play, looping and the pause on the last frame before the next loop.
-- When a client offers no FlipBook animation, an OnUpdate script steps
-- through the same frames.
--------------------------------------------------------------------------

-- Speed choices, in plain words. The value divides the game's time.
AV.StopMotionSpeeds = {
    { value = 0.5, text = "Half speed" },
    { value = 0.75, text = "Slower" },
    { value = 1, text = "Game speed" },
    { value = 1.5, text = "Faster" },
    { value = 2, text = "Double speed" },
}

-- Pause choices for a loop, in seconds.
AV.StopMotionPauses = { 0, 0.25, 0.5, 1, 1.5, 2, 3 }

-- Returns the words for a pause of seconds.
function AV.StopMotionPauseText(seconds)
    seconds = tonumber(seconds) or 0
    if seconds <= 0 then return "No pause" end
    if seconds == 1 then return "1 second" end
    return (string.format("%.2f", seconds):gsub("0+$", ""):gsub("%.$", "")) .. " seconds"
end

-- Returns the play settings to use: loop (true or false), pause (seconds
-- on the last frame between loops, 0 when it plays once) and speed. Each
-- missing setting is the game's own (speed 1).
function AV.StopMotionSettings(entry, settings)
    settings = settings or {}
    local loop = settings.loop
    if loop == nil then loop = entry.loop and true or false end
    local pause = tonumber(settings.pause)
    if pause == nil then pause = entry.pause or 0 end
    if not loop then pause = 0 end
    local speed = tonumber(settings.speed) or 1
    if speed <= 0 then speed = 1 end
    return { loop = loop, pause = math.max(0, pause), speed = speed }
end

-- Returns the seconds one play through every frame takes at speed.
function AV.StopMotionDuration(entry, speed)
    return (entry.duration or 1) / ((speed and speed > 0) and speed or 1)
end

-- Creates the FlipBook animation for texture, once. Returns false when
-- the client cannot make one.
local function EnsureAnimation(texture, st)
    if st.group ~= nil then return st.group ~= false end
    st.group = false
    local ok, group = pcall(texture.CreateAnimationGroup, texture)
    if not ok or not group then return false end
    local ok2, anim = pcall(group.CreateAnimation, group, "FlipBook")
    if not ok2 or not anim or type(anim.SetFlipBookRows) ~= "function" then return false end
    st.group, st.anim = group, anim
    -- A stop motion that plays once is paused as soon as the animation
    -- reaches its last real frame, so the animation itself keeps showing
    -- that frame. Cutting the frame again by hand after the animation ends
    -- showed an offset piece of the sheet in game.
    group:SetScript("OnUpdate", function()
        if not st.holdAt or st.held then return end
        local ok, progress = pcall(anim.GetProgress, anim)
        if ok and type(progress) == "number" and progress >= st.holdAt then
            st.held = true
            st.playing = false
            pcall(group.Pause, group)
        end
    end)
    -- When the animation ends without having been paused (a client with
    -- no progress reading), the last real frame is set by hand.
    group:SetScript("OnFinished", function()
        if st.entry and not st.held then AV.SetStopMotionFrame(texture, st.entry, st.entry.frames - 1) end
        st.playing = false
    end)
    return true
end

-- Steps the OnUpdate player by dt seconds: shows each frame for its share
-- of the time, holds the last frame for the pause, and starts again or
-- (playing once) stops there.
local function Step(texture, st, dt)
    local entry = st.entry
    local perFrame = st.duration / math.max(1, entry.frames)
    st.elapsed = st.elapsed + (dt or 0)
    while true do
        local last = st.index >= entry.frames - 1
        local hold = perFrame + (last and st.pause or 0)
        if st.elapsed < hold then break end
        st.elapsed = st.elapsed - hold
        if last then
            if not st.loop then
                st.driver:SetScript("OnUpdate", nil)
                st.playing = false
                break
            end
            st.index = 0
        else
            st.index = st.index + 1
        end
    end
    AV.SetStopMotionFrame(texture, entry, st.index)
end

-- Plays the stop motion entry on texture with settings (see
-- AV.StopMotionSettings). Starts over when it is already playing. Returns
-- the settings used.
function AV.PlayStopMotion(texture, entry, settings)
    if not texture or not entry then return end
    local s = AV.StopMotionSettings(entry, settings)
    AV.StopStopMotion(texture)
    local st = texture.nyxStopMotion or {}
    texture.nyxStopMotion = st
    st.entry, st.loop, st.pause, st.speed = entry, s.loop, s.pause, s.speed
    st.duration = AV.StopMotionDuration(entry, s.speed)
    st.playing = true
    if EnsureAnimation(texture, st) then
        -- The whole atlas, with its coordinates reset (a frame shown
        -- earlier left its own), so the animation cuts its frames from it.
        pcall(texture.SetAtlas, texture, entry.atlas, false, nil, true)
        if AV.NoteAtlasCoords and AV.GetAtlasInfo then AV.NoteAtlasCoords(texture, AV.GetAtlasInfo(entry.atlas)) end
        local a = st.anim
        a:SetFlipBookRows(entry.rows)
        a:SetFlipBookColumns(entry.columns)
        a:SetFlipBookFrames(entry.frames)
        a:SetFlipBookFrameWidth(0)
        a:SetFlipBookFrameHeight(0)
        a:SetDuration(st.duration)
        a:SetOrder(1)
        if a.SetEndDelay then a:SetEndDelay(s.pause) end
        st.group:SetLooping(s.loop and "REPEAT" or "NONE")
        -- Playing once: hold from the start of the last real frame.
        st.held = false
        st.holdAt = (not s.loop) and ((entry.frames - 1) / math.max(1, entry.frames)) or nil
        if st.holdAt and type(a.GetProgress) ~= "function" then st.holdAt = nil end
        st.group:Play()
    else
        st.driver = st.driver or CreateFrame("Frame", nil, texture:GetParent())
        st.index, st.elapsed = 0, 0
        AV.SetStopMotionFrame(texture, entry, 0)
        st.driver:SetScript("OnUpdate", function(_, dt) Step(texture, st, dt) end)
    end
    return s
end

-- Stops a stop motion started by AV.PlayStopMotion.
function AV.StopStopMotion(texture)
    local st = texture and texture.nyxStopMotion
    if not st then return end
    st.playing = false
    st.holdAt, st.held = nil, false
    if st.group then pcall(st.group.Stop, st.group) end
    if st.driver then st.driver:SetScript("OnUpdate", nil) end
end

--------------------------------------------------------------------------
-- Favorites
-- Saved per character in AV.db.customFlipbookPresets (the saved key keeps
-- its name, it lives in players' settings). A favorite is { name,
-- category, kind = "ATLAS", value = <atlas>, loop, pause, speed,
-- stopMotion = true }: the game's stop motion plus the player's play
-- choices. A saved one that is not one of the game's stop motions (an
-- orphan) stays in the saved table untouched and is left out of every
-- list; /studio stopmotion orphans prints them.
--------------------------------------------------------------------------

-- Returns the saved records.
local function Saved()
    if not AV.db then return {} end
    AV.db.customFlipbookPresets = AV.db.customFlipbookPresets or {}
    return AV.db.customFlipbookPresets
end

-- Returns the game's stop motion a saved record points at, or nil.
local function GameEntryFor(p)
    if type(p) ~= "table" or p.kind == "TEXTURE" then return nil end
    return AV.FindStopMotion(p.value)
end

-- Returns true when the saved record p is not one of the game's stop
-- motions.
function AV.IsStopMotionOrphan(p)
    return GameEntryFor(p) == nil
end

-- Brings a saved record that matches a game stop motion to the stop
-- motion form: the game's atlas and settings, keeping its name, its
-- category and its play choice (loop or play once). Orphans are left as
-- they are.
local function Migrate(p)
    if p.stopMotion then return end
    local game = GameEntryFor(p)
    if not game then return end
    local loop = game.loop
    if p.animationType == "once" then loop = false elseif p.animationType == "loop" then loop = true end
    p.kind, p.value = "ATLAS", game.atlas
    p.loop = loop
    p.pause = game.pause or 0
    p.speed = 1
    p.columns, p.rows, p.frameRate, p.animationType = nil, nil, nil, nil
    p.stopMotion = true
end

-- Returns the entry shown for favorite p: the game's entry with the
-- favorite's name, category and play choices.
local function FavoriteEntry(p, game)
    local e = {}
    for k, v in pairs(game) do e[k] = v end
    e.name = p.name
    e.category = p.category or AV.FAVORITES_CATEGORY
    if p.loop ~= nil then e.loop = p.loop and true or false end
    if p.pause ~= nil then e.pause = tonumber(p.pause) or 0 end
    e.speed = tonumber(p.speed) or 1
    e.favorite = true
    e.saved = p
    return e
end

-- Returns the favorites to list (the ones that match a game stop
-- motion), as entries, in save order.
function AV.StopMotionFavorites()
    local out = {}
    for _, p in ipairs(Saved()) do
        local game = GameEntryFor(p)
        if game then out[#out + 1] = FavoriteEntry(p, game) end
    end
    return out
end

-- The list every stop motion view shows: the game's stop motions, then
-- the favorites. Rebuilt in place, because views hold it.
AV.StopMotionPresets = AV.StopMotionPresets or {}

-- Rebuilds AV.StopMotionPresets.
function AV.RebuildStopMotionPresets()
    local list = AV.StopMotionPresets
    for i = #list, 1, -1 do list[i] = nil end
    for _, e in ipairs(AV.StopMotionData or {}) do list[#list + 1] = e end
    for _, e in ipairs(AV.StopMotionFavorites()) do list[#list + 1] = e end
end
AV.RebuildStopMotionPresets()

-- Brings every saved record that matches a game stop motion to the stop
-- motion form and rebuilds the list. Runs at login.
function AV.SyncStopMotionFavorites()
    for _, p in ipairs(Saved()) do
        if type(p) == "table" then Migrate(p) end
    end
    AV.RebuildStopMotionPresets()
end

-- Saves a favorite named name for the game's stop motion entryOrAtlas
-- (an entry or an atlas name) with the play choices in settings (loop,
-- pause, speed; missing ones are the game's), in category (default
-- AV.FAVORITES_CATEGORY, or the saved one's own when it replaces one).
-- Replaces a listed favorite of the same name. Returns true, or false and
-- a message when it is not one of the game's stop motions.
function AV.SaveStopMotionFavorite(name, entryOrAtlas, settings, category)
    local atlas = type(entryOrAtlas) == "table" and (entryOrAtlas.atlas or entryOrAtlas.value) or entryOrAtlas
    local game = AV.FindStopMotion(atlas)
    if not game then return false, AV.STOP_MOTION_NOT_GAME end
    local s = AV.StopMotionSettings(game, settings)
    local saved = Saved()
    local stored
    for _, p in ipairs(saved) do
        if p.name == name and not AV.IsStopMotionOrphan(p) then stored = p end
    end
    if not stored then
        stored = { name = name, category = AV.TidyFavoriteCategory(category) }
        saved[#saved + 1] = stored
    elseif category then
        stored.category = AV.TidyFavoriteCategory(category)
    end
    stored.kind, stored.value = "ATLAS", game.atlas
    stored.loop, stored.pause, stored.speed = s.loop, s.pause, s.speed
    stored.columns, stored.rows, stored.frameRate, stored.animationType = nil, nil, nil, nil
    stored.stopMotion = true
    AV.RebuildStopMotionPresets()
    return true
end

-- Removes the listed favorite named name. Orphans are never removed
-- here. Returns true when one was removed.
function AV.RemoveStopMotionFavorite(name)
    local saved = Saved()
    local removed = false
    for i = #saved, 1, -1 do
        if saved[i].name == name and not AV.IsStopMotionOrphan(saved[i]) then
            table.remove(saved, i)
            removed = true
        end
    end
    if removed then AV.RebuildStopMotionPresets() end
    return removed
end

-- Returns true when a listed favorite uses atlas.
function AV.HasStopMotionFavorite(atlas)
    local game = AV.FindStopMotion(atlas)
    if not game then return false end
    for _, p in ipairs(Saved()) do
        if GameEntryFor(p) == game then return true end
    end
    return false
end

-- The message for a stop motion that is not one of the game's.
AV.STOP_MOTION_NOT_GAME = "This stop motion isn't one of the game's."

-- Returns the saved records that are not one of the game's stop motions.
function AV.StopMotionOrphans()
    local out = {}
    for _, p in ipairs(Saved()) do
        if type(p) == "table" and AV.IsStopMotionOrphan(p) then out[#out + 1] = p end
    end
    return out
end

-- Prints the saved stop motion favorites that are not one of the game's
-- (for /studio stopmotion orphans). Nothing is removed.
function AV.PrintStopMotionOrphans()
    local orphans = AV.StopMotionOrphans()
    if #orphans == 0 then
        NS.Print("every saved stop motion favorite is one of the game's.")
        return 0
    end
    NS.Print(#orphans .. " saved stop motion favorite" .. (#orphans == 1 and " is" or "s are")
        .. " not one of the game's and stay hidden:")
    for _, p in ipairs(orphans) do
        local what = (p.kind == "TEXTURE" and "texture " or "atlas ") .. tostring(p.value)
        local grid = (p.columns and p.rows) and string.format(", %s x %s grid", tostring(p.columns), tostring(p.rows)) or ""
        NS.Print("  \"" .. tostring(p.name) .. "\" in " .. tostring(p.category or AV.FAVORITES_CATEGORY) .. ": " .. what .. grid)
    end
    return #orphans
end
