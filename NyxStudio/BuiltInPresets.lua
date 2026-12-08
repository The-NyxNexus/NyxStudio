-- NyxStudio/BuiltInPresets.lua
-- Last updated: November 29, 2026 11:19pm Pacific
--
-- The ready-made looks the Cast Bar, Resource Bars and Themes tabs offer
-- under "Load a preset...". A tab shows that menu only when its list
-- here has an entry.
--
-- Changing a preset: in developer mode, load it, move, edit, add or
-- remove pieces, Save Changes, then "Save as built-in preset (dev)..."
-- under the same name. Until it is written into this file, the saved
-- copy takes the built-in one's place in the menu (developer mode only).
-- To write it in, run tools/bake_presets.py with this file and the
-- account's SavedVariables/NyxStudio.lua: it rewrites the table below
-- (this comment block stays), then use "Clear all dev edits..." in game.
-- The first time a set is replaced, the tool keeps the set it replaced
-- as the entry's "original" (category and pieces or look), which "Reset
-- a set to the original..." brings back.
--
-- Shape of an entry:
--   castbar, resources: { name = "...", category = "..." or nil,
--                         look = { <AV.LOOK_FIELDS of the tool> } }
--   themes:             { name = "...", category = "..." or nil, note = "..." or nil,
--                         original = { category, pieces } or nil,
--                         pieces = { { <look and placement of a piece> }, ... } }
-- (AV.LOOK_FIELDS and AV.THEMES_PLACEMENT_FIELDS are in
-- Shared/LookPresets.lua.)

local ADDON_NAME, NS = ...
NS.BuiltInPresets = {
    castbar = {},
    resources = {},
    themes = {},
}
