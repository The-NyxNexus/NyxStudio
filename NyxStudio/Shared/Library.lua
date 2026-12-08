-- NyxStudio/Shared/Library.lua
-- Last updated: October 11, 2026 11:56pm Pacific
--
-- Sets up the shared library's saved settings (NyxStudioViewerDB, per
-- character) and, at login, adds the model, texture and stop motion
-- favorites the player saved to the lists every browser and catalogue
-- offers. Also lists the favorites' categories. Loads after the
-- other shared files and before the tools.

local ADDON_NAME, NS = ...
NS.AV = NS.AV or {}
local AV = NS.AV

-- Creates the saved table and any missing parts, then exposes it as
-- AV.db.
--   customModelPresets, customArtPresets, customFlipbookPresets: the
--     favorites saved from the browsers (customFlipbookPresets holds the
--     stop motion favorites, see StopMotion.lua), kept here so every
--     tool's Browse button offers them. Each has a category; one saved without it is
--     put in AV.FAVORITES_CATEGORY. A model favorite also keeps its view
--     (see ModelAssets.lua).
--   windowSize: size the user dragged each resizable window to, by name.
--   textureViewer, modelViewer, viewer: what each viewer showed last and
--     where the popped-out Model Viewer window was, and which viewer was
--     used last (viewer.lastTool); see Shared/Viewers.lua.
function AV.InitDB()
    if type(NyxStudioViewerDB) ~= "table" then NyxStudioViewerDB = {} end
    local db = NyxStudioViewerDB
    db.customModelPresets = db.customModelPresets or {}
    db.customArtPresets = db.customArtPresets or {}
    db.customFlipbookPresets = db.customFlipbookPresets or {}
    db.windowSize = db.windowSize or {}
    if type(db.viewer) ~= "table" then db.viewer = {} end
    for _, key in ipairs(AV.FAVORITE_LISTS) do
        for _, p in ipairs(db[key]) do
            if type(p) == "table" and (type(p.category) ~= "string" or p.category == "") then
                p.category = AV.FAVORITES_CATEGORY
            end
        end
    end
    AV.db = db
end

--------------------------------------------------------------------------
-- Favorite categories
--------------------------------------------------------------------------

-- The saved lists that hold the player's favorites.
AV.FAVORITE_LISTS = { "customModelPresets", "customArtPresets", "customFlipbookPresets" }

-- Categories made with "New category..." that no favorite uses yet, so
-- the category menus offer them until the end of the session.
local newCategories = {}

-- Adds a category made with "New category..." to the categories offered.
function AV.AddFavoriteCategory(category)
    category = AV.TidyFavoriteCategory(category)
    for _, c in ipairs(newCategories) do
        if c == category then return category end
    end
    newCategories[#newCategories + 1] = category
    return category
end

-- Returns every favorite category: AV.FAVORITES_CATEGORY first, then the
-- others (of all three kinds of favorites, and the new ones) in
-- alphabetical order.
function AV.FavoriteCategories()
    local seen, out = { [AV.FAVORITES_CATEGORY] = true }, {}
    local function add(c)
        if type(c) == "string" and c ~= "" and not seen[c] then
            seen[c] = true
            out[#out + 1] = c
        end
    end
    for _, key in ipairs(AV.FAVORITE_LISTS) do
        for _, p in ipairs(AV.db and AV.db[key] or {}) do add(p.category) end
    end
    for _, c in ipairs(newCategories) do add(c) end
    table.sort(out, function(a, b) return a:lower() < b:lower() end)
    table.insert(out, 1, AV.FAVORITES_CATEGORY)
    return out
end

local bootstrap = CreateFrame("Frame")
bootstrap:RegisterEvent("ADDON_LOADED")
bootstrap:RegisterEvent("PLAYER_LOGIN")
bootstrap:SetScript("OnEvent", function(_, event, loadedAddonName)
    if event == "ADDON_LOADED" then
        if loadedAddonName ~= ADDON_NAME then return end
        AV.InitDB()
    elseif event == "PLAYER_LOGIN" then
        if not AV.db then AV.InitDB() end
        -- An uncaught Lua error at login may not be shown at all, so a
        -- failure here is printed to chat.
        local ok, err = pcall(function()
            -- A saved model of a kind that cannot be shown stays in the
            -- saved favorites (the Viewer's Favorites list can remove it)
            -- but is left out of the lists the browsers offer.
            AV.SyncModelFavorites()
            for _, p in ipairs(AV.db.customArtPresets) do
                AV.RegisterArtPreset(p.name, p.kind, p.value, p.crop, p.category)
            end
            -- Stop motion favorites that are one of the game's take the
            -- game's settings; any other stays saved but hidden.
            AV.SyncStopMotionFavorites()
        end)
        if not ok then NS.Print("could not load your saved presets: " .. tostring(err)) end
    end
end)

-- The game can block a protected action without raising a Lua error.
-- ADDON_ACTION_FORBIDDEN is the only sign, so it is printed to chat.
local forbiddenWatcher = CreateFrame("Frame")
forbiddenWatcher:RegisterEvent("ADDON_ACTION_FORBIDDEN")
forbiddenWatcher:SetScript("OnEvent", function(_, _, culprit, funcName)
    if culprit ~= ADDON_NAME then return end
    NS.Print("the game blocked a protected action (" .. tostring(funcName) ..
        "). This is a Blizzard restriction, not a normal bug; it is worth noting what you were doing.")
end)
