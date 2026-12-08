-- NyxStudio/Modules/ModelViewer/Core.lua
-- Last updated: October 11, 2026 11:56pm Pacific
--
-- The Model Viewer's logic, kept apart from its tab: the model it opens
-- on the first time, remembering the model viewed last, and its saved
-- settings (NyxStudioViewerDB.modelViewer, see Shared/Viewers.lua). The
-- favorites list and "Use for" are the viewers' shared part
-- (NS:Module("viewer")).

local ADDON_NAME, NS = ...
local AV = NS.AV
local M = NS:Module("modelviewer")
local V = NS:Module("viewer")

-- The effect shown the first time the Model Viewer opens: a built-in
-- lightning shield effect.
M.FIRST_MODEL = 2491069

-- The favorites the Model Viewer's Favorites sub-tab lists.
M.FAVORITE_TYPES = { model = true }

-- Returns the Model Viewer's saved settings.
function M.Settings()
    return V.Settings("modelviewer")
end

-- Remembers the model shown (kind, id and its list name when it has one),
-- so the Model Viewer opens on it next time.
function M.RememberModel(kind, id, name)
    if not AV.db then return end
    M.Settings().lastModel = { kind = kind, id = id, name = name }
end

-- Returns the model to open on: the one viewed last as { kind, id, name },
-- or nil.
function M.LastModel()
    local last = AV.db and M.Settings().lastModel
    if type(last) == "table" and last.kind and last.id then return last end
    return nil
end

-- Returns the built-in entry of the first model.
function M.FirstModelEntry()
    for _, p in ipairs(AV.ModelPresets) do
        if p.kind == "FILEID" and p.id == M.FIRST_MODEL then return p end
    end
    return nil
end
