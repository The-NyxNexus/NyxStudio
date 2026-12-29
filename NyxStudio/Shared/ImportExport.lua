-- NyxStudio/Shared/ImportExport.lua
-- Last updated: December 20, 2026 1:45am Pacific
--
-- Import... and Export... for every tool: one way to turn what a tool
-- shows into a text string to share, and to read such a string back.
-- A string is "!NYX:<tool>:1!" followed by { v, tool, data } serialized
-- with LibSerialize, deflate-compressed and made printable with
-- LibDeflate (the Cast Bar keeps its own "!NYXCB:1!" strings, in
-- Modules/CastBar/Appearances.lua). A string only reads back into the
-- tool that made it.
--   AV.ExportString(tool, data)          -> text, or nil and a message
--   AV.ImportString(tool, text)          -> data, or nil and a message
--   AV.CleanImportData(data)             -> data kept within the import
--       limits (AV.IMPORT_LIMITS), or nil and a message
--   AV.MatchKindsDeep(t, sample)         -> t, with every value whose
--       kind differs from sample's at the same place left out
--   AV.UI.ImportExportButtons(parent, opts)
--       opts.tool, opts.what ("resource bar"), opts.title ("Resource bar"),
--       opts.export() -> data (nil when there is nothing),
--       opts.import(data) -> true, or false and a message,
--       opts.exportNote, opts.importNote (the gray lines in the window)
--     Returns { import, export } buttons; the caller places them.

local ADDON_NAME, NS = ...
NS.AV = NS.AV or {}
local AV = NS.AV

-- What an imported string may hold: its length before it is unpacked,
-- its size after, how deep its tables go, how many values it holds in
-- all, and how long a text may be.
AV.IMPORT_LIMITS = { textLength = 100000, rawLength = 500000, depth = 8, values = 6000, stringLength = 1000 }

-- Returns a copy of imported data with only plain settings in it: tables
-- with text or number keys, numbers that are real numbers, texts no
-- longer than the limit, true and false. Tables deeper than the limit are
-- left out. Returns nil and a message when it holds more values than the
-- limit.
function AV.CleanImportData(data)
    local L = AV.IMPORT_LIMITS
    local count = 0
    local function Clean(v, depth)
        local kind = type(v)
        if kind == "number" then
            if v ~= v or v == math.huge or v == -math.huge then return nil end
            return v
        elseif kind == "string" then
            if #v > L.stringLength then return nil end
            return v
        elseif kind == "boolean" then
            return v
        elseif kind == "table" then
            if depth > L.depth then return nil end
            local out = {}
            for k, x in pairs(v) do
                local kk = type(k)
                local keyOK = (kk == "string" and #k <= 100) or (kk == "number" and k == k and k ~= math.huge and k ~= -math.huge)
                if keyOK then
                    count = count + 1
                    if count > L.values then error("too many values", 0) end
                    local c = Clean(x, depth + 1)
                    if c ~= nil then out[k] = c end
                end
            end
            return out
        end
        return nil
    end
    local ok, out = pcall(Clean, data, 1)
    if not ok then return nil, "the string holds far more than any setting does." end
    return out
end

-- Leaves out of t every value whose kind (table, number, text, true or
-- false) differs from the value at the same place in sample, looking into
-- tables both have. A value sample does not have is kept. Returns t.
function AV.MatchKindsDeep(t, sample, depth)
    depth = depth or 1
    if type(t) ~= "table" or type(sample) ~= "table" or depth > AV.IMPORT_LIMITS.depth then return t end
    for k, v in pairs(t) do
        local s = sample[k]
        if s ~= nil then
            if type(s) ~= type(v) then
                t[k] = nil
            elseif type(v) == "table" then
                AV.MatchKindsDeep(v, s, depth + 1)
            end
        end
    end
    return t
end

-- Returns the string start for a tool.
function AV.ExportPrefix(tool)
    return "!NYX:" .. tostring(tool) .. ":1!"
end

-- Returns LibDeflate and LibSerialize, when both are loaded.
local function Libs()
    local LD = LibStub and LibStub:GetLibrary("LibDeflate", true)
    local LS = LibStub and LibStub:GetLibrary("LibSerialize", true)
    return LD, LS
end

-- Returns the export string for data, or nil and a message.
function AV.ExportString(tool, data)
    if data == nil then return nil, "there is nothing to export." end
    local LD, LS = Libs()
    if not (LD and LS) then return nil, "the export libraries are missing." end
    local ok, out = pcall(function()
        local raw = LS:Serialize({ v = 1, tool = tool, data = data })
        return LD:EncodeForPrint(LD:CompressDeflate(raw))
    end)
    if not ok or type(out) ~= "string" then return nil, "it could not be exported." end
    return AV.ExportPrefix(tool) .. out
end

-- Reads an export string made by tool. Returns its data, or nil and a
-- message.
function AV.ImportString(tool, text)
    if type(text) ~= "string" then return nil, "there is nothing to import." end
    text = text:gsub("^%s+", ""):gsub("%s+$", "")
    if text == "" then return nil, "there is nothing to import." end
    if #text > AV.IMPORT_LIMITS.textLength then return nil, "the string is far longer than any setting needs." end
    local prefix = AV.ExportPrefix(tool)
    if text:sub(1, #prefix) ~= prefix then
        local other = text:match("^!NYX:([%w_]+):%d+!")
        if other then return nil, ("this string is for another tool (%s)."):format(other) end
        return nil, "this is not a NyxStudio string for this tool."
    end
    local LD, LS = Libs()
    if not (LD and LS) then return nil, "the import libraries are missing." end
    local ok, ok2, data = pcall(function()
        local raw = LD:DecompressDeflate(LD:DecodeForPrint(text:sub(#prefix + 1)))
        if type(raw) ~= "string" or #raw > AV.IMPORT_LIMITS.rawLength then return false end
        return LS:Deserialize(raw)
    end)
    if not ok or not ok2 or type(data) ~= "table" or data.tool ~= tool or data.data == nil then
        return nil, "the string is damaged or incomplete. Copy it again."
    end
    return AV.CleanImportData(data.data)
end

--------------------------------------------------------------------------
-- The string window
-- One window for every tool's strings: a box, a gray note under it and,
-- when importing, an Import button.
--------------------------------------------------------------------------

local window

-- Returns the string window, building it on first use.
local function Window()
    if window then return window end
    local UI = NS.UI
    local f = AV.UI.FlatWindow("NyxStudioImportExport", 460, 250, "String")
    f:SetFrameStrata("DIALOG")
    f.box = AV.UI.MultiLineEditBox(f, 14, -42, 432, 120)
    f.note = UI.At(UI.Text(f, "", nil, UI.MUTED, 432), f, 14, -172)
    f.go = UI.Button(f, 100, 22, "Import")
    f.go:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, 12)
    f.go:SetScript("OnClick", function() if f.onImport then f.onImport(f.box:GetText()) end end)
    window = f
    return f
end
AV.ImportExportWindow = Window

-- Shows the export string for opts (see the file header), selected for
-- copying.
function AV.UI.OpenExport(opts)
    local UI = NS.UI
    local f = Window()
    local text, err = AV.ExportString(opts.tool, opts.export and opts.export())
    f:SetTitle("Export " .. (opts.what or "settings"))
    f.box:SetText(text or "")
    f.note:SetText(text and ("Press Ctrl+C to copy. " .. (opts.exportNote or "")) or ("Could not export: " .. tostring(err)))
    f.note:SetTextColor(unpack(text and UI.MUTED or UI.RED))
    f.go:Hide()
    f.onImport = nil
    f:Show()
    pcall(f.box.SetFocus, f.box)
    pcall(f.box.HighlightText, f.box)
    return text
end

-- Shows text (a web address) selected for copying, under title, with
-- note under it (December 20, 2026: the Home tab's CurseForge button;
-- the game opens no links). Returns the window.
function AV.UI.OpenCopy(title, text, note)
    local UI = NS.UI
    local f = Window()
    f:SetTitle(title)
    f.box:SetText(text or "")
    f.note:SetText(note or "Press Ctrl+C to copy.")
    f.note:SetTextColor(unpack(UI.MUTED))
    f.go:Hide()
    f.onImport = nil
    f:Show()
    pcall(f.box.SetFocus, f.box)
    pcall(f.box.HighlightText, f.box)
    return f
end

-- Shows an empty box to paste a string for opts into; Import reads it.
function AV.UI.OpenImport(opts)
    local UI = NS.UI
    local f = Window()
    f:SetTitle("Import " .. (opts.what or "settings"))
    f.box:SetText("")
    f.note:SetText(opts.importNote or "Paste a NyxStudio string, then click Import.")
    f.note:SetTextColor(unpack(UI.MUTED))
    f.onImport = function(text)
        local data, err = AV.ImportString(opts.tool, text)
        local ok, why = false, err
        if data ~= nil then ok, why = opts.import(data) end
        if not ok then
            f.note:SetText("Could not import: " .. tostring(why or "it could not be read."))
            f.note:SetTextColor(unpack(UI.RED))
            return
        end
        f:Hide()
    end
    f.go:Show()
    f:Show()
    pcall(f.box.SetFocus, f.box)
end

-- Makes the Import... and Export... buttons for opts (see the file
-- header). The caller places them.
function AV.UI.ImportExportButtons(parent, opts)
    local UI = NS.UI
    local imp = UI.Button(parent, 64, 20, "Import...")
    imp:SetScript("OnClick", function() AV.UI.OpenImport(opts) end)
    UI.Tooltip(imp, "Import", opts.importTip or ("Paste a " .. (opts.what or "settings") .. " string someone shared."))
    local exp = UI.Button(parent, 64, 20, "Export...")
    exp:SetScript("OnClick", function() AV.UI.OpenExport(opts) end)
    UI.Tooltip(exp, "Export", opts.exportTip or ("Makes a text string of the " .. (opts.what or "settings") .. ", to share or keep."))
    return { import = imp, export = exp, opts = opts }
end

-- Returns a copy of t with only the keys listed in fields (a deep copy;
-- nil when t is not a table). Used to clean imported data.
function AV.KeepFields(t, fields)
    if type(t) ~= "table" then return nil end
    local function Copy(v)
        if type(v) ~= "table" then return v end
        local out = {}
        for k, x in pairs(v) do out[k] = Copy(x) end
        return out
    end
    local out = {}
    for _, k in ipairs(fields) do
        if t[k] ~= nil then out[k] = Copy(t[k]) end
    end
    return out
end

-- Leaves out of t every value whose kind (table, number, text, true or
-- false) differs from the same key's value in sample, so an imported
-- string cannot put a text where a color belongs. Returns t.
function AV.MatchKinds(t, sample)
    if type(t) ~= "table" or type(sample) ~= "table" then return t end
    for k, v in pairs(t) do
        local s = sample[k]
        if s ~= nil and type(s) ~= type(v) then t[k] = nil end
    end
    return t
end

-- Places Import... and Export... at the top right of parent, left of the
-- "Load a preset..." menu of presetButtons while it shows, and keeps them
-- there when the presets change.
function AV.UI.PlaceImportExport(io, presetButtons, parent)
    local function Place()
        local load = presetButtons and presetButtons.load
        io.export:ClearAllPoints()
        if load and load:IsShown() then
            io.export:SetPoint("RIGHT", load, "LEFT", -6, 0)
        else
            io.export:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, -2)
        end
        io.import:ClearAllPoints()
        io.import:SetPoint("RIGHT", io.export, "LEFT", -6, 0)
    end
    Place()
    if AV.OnUserPresetsChanged then AV.OnUserPresetsChanged(Place) end
    if AV.OnDevModeChanged then AV.OnDevModeChanged(Place) end
    io.Place = Place
    return Place
end
