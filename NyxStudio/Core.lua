-- NyxStudio/Core.lua
-- Last updated: December 7, 2026 7:28pm Pacific
--
-- Shared core for NyxStudio: the tool list, the account-wide settings
-- (which tools are on, the window, the ElvUI look), the tab registry the
-- main window is built from, Move mode and test values (which every tool
-- joins), and the /studio command. This file loads first; every other
-- file uses what it defines.

local ADDON_NAME, NS = ...
-- Most recent edit time of this addon's files, shown on the Home tab.
NyxNexus_LastUpdated = NyxNexus_LastUpdated or {}
NyxNexus_LastUpdated[ADDON_NAME] = "2026-12-07 19:28"

-- Version shown on the Home tab. It matches the "## Version:" line in
-- NyxStudio.toc.
NS.Version = "1.0.0"

--------------------------------------------------------------------------
-- Chat output
--------------------------------------------------------------------------

local PREFIX = "|cff33ffccNyx|r|cff9966ffStudio|r: "

-- Prints a chat message with the NyxStudio prefix.
function NS.Print(msg)
    print(PREFIX .. tostring(msg))
end

--------------------------------------------------------------------------
-- Tools
-- Each tool keeps its own table, returned by NS:Module(key), so tools
-- cannot overwrite each other's functions or values. NS.ModuleOrder is the
-- order of the tabs and of the Home tab rows.
--------------------------------------------------------------------------

NS.modules = NS.modules or {}

NS.ModuleOrder = {
    { key = "themes",    label = "Themes",        desc = "Place art or a 3D model anywhere on screen: crests, banners, glows." },
    { key = "castbar",   label = "Cast Bar",      desc = "Your cast bar with a round spell icon, growth options and art behind it." },
    { key = "resources", label = "Resource Bars", desc = "Health, power and class resource bars with 3D model backgrounds." },
    { key = "pips",      label = "Pip Studio",    desc = "Your class's points (Combo Points, Holy Power, Runes) as icon pips, in any shape." },
    { key = "cooldowns", label = "Buffs & Cooldowns", desc = "Styled buff bars, tracker bars with effects, and Cooldown Manager layouts per spec." },
    { key = "textureviewer", label = "Texture Viewer", desc = "Browse the game's textures, atlases and stop motions, crop them and save favorites." },
    { key = "modelviewer",   label = "Model Viewer",   desc = "Browse the game's 3D effects, see them up close and save favorites." },
}
-- Developer-only tools (left out of a release build) add their own rows
-- from their files, after these (the WA Decoder: Modules/WADecoder/Core.lua).

--------------------------------------------------------------------------
-- Game type
-- NyxStudio also runs in World of Warcraft: Forever, where NS.IsForever is
-- true. Tools read it where Forever's game differs from the live game.
--------------------------------------------------------------------------

-- Returns true when the game is World of Warcraft: Forever. Forever is
-- project WOW_PROJECT_CAMELOT; WOW_PROJECT_FOREVER is checked too in case
-- the constant is renamed. Interface numbers 16000 to 19999 also mean
-- Forever.
function NS.DetectForever()
    local id = WOW_PROJECT_ID
    if id ~= nil then
        if WOW_PROJECT_CAMELOT ~= nil and id == WOW_PROJECT_CAMELOT then return true end
        if WOW_PROJECT_FOREVER ~= nil and id == WOW_PROJECT_FOREVER then return true end
    end
    if type(GetBuildInfo) == "function" then
        local ok, _, _, _, interface = pcall(GetBuildInfo)
        if ok and type(interface) == "number" and interface >= 16000 and interface < 20000 then
            return true
        end
    end
    return false
end

NS.IsForever = NS.DetectForever()

-- Returns the label for a tool key, or the key itself.
function NS.LabelFor(key)
    for _, m in ipairs(NS.ModuleOrder) do
        if m.key == key then return m.label end
    end
    return key
end

--------------------------------------------------------------------------
-- Class colors
-- A color square's right click makes its color follow the class: the
-- saved color table gets class = true and the class color of the
-- character logged in. At each login (ADDON_LOADED, before the tools
-- read their settings) every such color in NyxStudio's saved settings is
-- rewritten to the class color of the character logging in, so a color
-- saved for every character follows whoever is on.
--------------------------------------------------------------------------

-- Returns the class color of the character logged in as r, g, b (the
-- game's own class colors), or nil when it can't be read yet.
function NS.PlayerClassRGB()
    if type(UnitClass) ~= "function" then return nil end
    local ok, _, class = pcall(UnitClass, "player")
    if not ok or type(class) ~= "string" then return nil end
    local c = C_ClassColor and C_ClassColor.GetClassColor and C_ClassColor.GetClassColor(class)
    if not c and RAID_CLASS_COLORS then c = RAID_CLASS_COLORS[class] end
    if type(c) ~= "table" or type(c.r) ~= "number" then return nil end
    return c.r, c.g, c.b
end

-- Returns a saved color table { r, g, b, a } with class = true when cls.
function NS.ClassColorTable(r, g, b, a, cls)
    return { r, g, b, a or 1, class = cls and true or nil }
end

-- The saved settings walked for class colors.
NS.CLASS_COLOR_DBS = { "NyxStudioDB", "NyxStudioCooldownsDB", "NyxStudioCastBarDB", "NyxStudioResourcesDB",
    "NyxStudioThemesDB", "NyxStudioViewerDB" }

-- Rewrites every class color (a color table with class = true) found in
-- t, to depth 20, to r, g, b. Returns how many were rewritten.
local function RewriteClassColors(t, r, g, b, seen, depth)
    if type(t) ~= "table" or seen[t] or depth > 20 then return 0 end
    seen[t] = true
    local n = 0
    if t.class == true and type(t[1]) == "number" and type(t[2]) == "number" and type(t[3]) == "number" then
        t[1], t[2], t[3] = r, g, b
        n = n + 1
    end
    for _, v in pairs(t) do
        if type(v) == "table" then n = n + RewriteClassColors(v, r, g, b, seen, depth + 1) end
    end
    return n
end

-- Rewrites the class colors in every NyxStudio saved setting to the class
-- color of the character logged in. Returns how many were rewritten.
function NS.RefreshClassColors()
    local r, g, b = NS.PlayerClassRGB()
    if not r then return 0 end
    local seen, n = {}, 0
    for _, name in ipairs(NS.CLASS_COLOR_DBS) do
        n = n + RewriteClassColors(_G[name], r, g, b, seen, 1)
    end
    return n
end

do
    local f = CreateFrame("Frame")
    f:RegisterEvent("ADDON_LOADED")
    f:SetScript("OnEvent", function(self, _, name)
        if name ~= ADDON_NAME then return end
        self:UnregisterEvent("ADDON_LOADED")
        pcall(NS.RefreshClassColors)
    end)
end

-- Returns the table for tool key, creating it on first use.
function NS:Module(key)
    if not self.modules[key] then
        self.modules[key] = { key = key }
    end
    return self.modules[key]
end

--------------------------------------------------------------------------
-- Saved settings
-- NyxStudioDB (per account) holds which tools are on, the window position,
-- the tab shown last, the NyxNexus position and the ElvUI look. Each tool
-- keeps its own settings in its own saved table (see NyxStudio.toc).
--------------------------------------------------------------------------

-- An on or off setting saved under "viewer" applies to both viewers, and
-- the "viewer" tab opens the viewer used last.
local VIEWER_TOOLS = { "textureviewer", "modelviewer" }

-- Returns NyxStudioDB, creating it and its fields if they are missing.
function NS:GetDB()
    if type(NyxStudioDB) ~= "table" then NyxStudioDB = {} end
    if type(NyxStudioDB.enabled) ~= "table" then NyxStudioDB.enabled = {} end
    local enabled = NyxStudioDB.enabled
    if enabled.viewer ~= nil then
        for _, key in ipairs(VIEWER_TOOLS) do
            if enabled[key] == nil then enabled[key] = enabled.viewer end
        end
        enabled.viewer = nil
    end
    return NyxStudioDB
end

-- Returns the tab key to open for key: "viewer" opens the viewer used
-- last (the Texture Viewer or the Model Viewer); any other key is
-- returned unchanged.
function NS:ResolveTab(key)
    if key ~= "viewer" then return key end
    local V = self.modules.viewer
    return V and V.LastTool and V.LastTool() or "textureviewer"
end

-- Returns true when the tool is turned on. Every tool is on until the
-- user turns it off.
function NS:IsEnabled(key)
    return self:GetDB().enabled[key] ~= false
end

-- Turns a tool on or off. The change takes effect after /reload, because
-- a tool sets itself up only when the game loads the addon.
function NS:SetEnabled(key, on)
    self:GetDB().enabled[key] = on and true or false
end

--------------------------------------------------------------------------
-- Tabs
-- A tool registers its page with NS:RegisterTab. The main window
-- (Window.lua) builds a page the first time its tab is shown, by calling
-- def.build(page). def.onShow(page), when given, runs every time the tab
-- is shown, and def.onHide(page) every time it is left.
--------------------------------------------------------------------------

NS.tabs = NS.tabs or {}

-- Stores the page definition for tool key.
function NS:RegisterTab(key, def)
    def.key = key
    self.tabs[key] = def
end

-- Opens the main window on the given tab ("hub" or a tool key).
function NS:OpenTab(key)
    if self.Window and self.Window.Open then
        self.Window:Open(key or "hub")
    end
end

-- Shows or hides the main window.
function NS:ToggleWindow()
    if self.Window and self.Window.Toggle then
        self.Window:Toggle()
    end
end

--------------------------------------------------------------------------
-- Move mode and test values
-- A tool with something on screen registers a mover: fn(unlocked) unlocks
-- (true) or locks (false) everything it shows. Each mover belongs to a
-- tool key, so Move mode can be turned on for one tool alone. A tool that
-- can show sample values registers a tester: fn(on). Move mode and test
-- values are never saved; both end when the NyxStudio window closes.
--------------------------------------------------------------------------

NS.movers = NS.movers or {}
NS.testers = NS.testers or {}
NS.moveListeners = NS.moveListeners or {}
NS.windowListeners = NS.windowListeners or {}

-- Adds fn(shown), run when the NyxStudio window opens or closes.
function NS:OnWindowShown(fn)
    if type(fn) == "function" then table.insert(self.windowListeners, fn) end
end

-- Runs the window listeners.
function NS:WindowShownChanged(shown)
    self.windowOpen = shown and true or false
    for _, fn in ipairs(self.windowListeners) do pcall(fn, shown and true or false) end
end

-- Returns true while the NyxStudio window is open.
function NS:IsWindowOpen()
    return self.windowOpen == true
end
NS.moveMode = false
NS.testMode = false

-- Folder names under Modules/ and the tool key of each.
local MODULE_FOLDERS = { CastBar = "castbar", Resources = "resources", Cooldowns = "cooldowns", Themes = "themes" }

-- Returns the tool key of the file that called NS:RegisterMover, from the
-- Modules/<folder>/ part of its path in the call stack, or nil.
local function CallerToolKey()
    local stack = type(debugstack) == "function" and debugstack(3) or ""
    for folder in tostring(stack):gmatch("Modules[/\\](%a+)[/\\]") do
        if MODULE_FOLDERS[folder] then return MODULE_FOLDERS[folder] end
    end
    return nil
end

-- Adds a function that unlocks or locks a tool's on-screen pieces. key is
-- the tool key ("castbar", "resources", "cooldowns", "themes"); without
-- it, the key comes from the calling file's folder.
function NS:RegisterMover(fn, key)
    if type(fn) ~= "function" then return end
    table.insert(self.movers, { fn = fn, key = key or CallerToolKey(), on = false })
end

-- Returns true when Move mode is on for tool key, or, with no key, for
-- any tool.
function NS:IsMoveModeOn(key)
    for _, m in ipairs(self.movers) do
        if m.on and (key == nil or m.key == key) then return true end
    end
    return false
end

-- Returns true when a mover of tool key is registered (the tool is on).
function NS:HasMover(key)
    for _, m in ipairs(self.movers) do
        if m.key == key then return true end
    end
    return false
end

-- Adds a function that shows or hides a tool's sample values.
function NS:RegisterTester(fn)
    if type(fn) == "function" then table.insert(self.testers, fn) end
end

-- Adds a function called with the new state whenever Move mode changes,
-- so checkboxes that show it can redraw.
function NS:OnMoveModeChanged(fn)
    if type(fn) == "function" then table.insert(self.moveListeners, fn) end
end

-- Options a tool adds to the Move mode panel: { label, get, set, tip }
-- (Window.lua draws them as check boxes).
NS.moveOptions = NS.moveOptions or {}

-- Adds a check box to the Move mode panel.
function NS:AddMoveOption(opt)
    if type(opt) == "table" and type(opt.get) == "function" and type(opt.set) == "function" then
        table.insert(self.moveOptions, opt)
    end
end

-- Turns Move mode on or off for every tool, or with key for that tool
-- alone. NS.moveMode is true while any tool is in Move mode. An error in
-- one tool does not stop the rest.
function NS:SetMoveMode(on, key)
    on = on and true or false
    for _, m in ipairs(self.movers) do
        if key == nil or m.key == key then
            m.on = on
            pcall(m.fn, on)
        end
    end
    self.moveMode = key == nil and on or self:IsMoveModeOn()
    for _, fn in ipairs(self.moveListeners) do pcall(fn, self.moveMode) end
end

-- Turns Move mode on or off for tool key (or every tool, with no key) and
-- returns the new state, or nil when that tool is off and shows nothing.
-- With every tool, Move mode turns off when any tool is in it. NyxNexus
-- calls this for /nyx move.
function NyxStudio_ToggleMoveMode(key)
    if key ~= nil and not NS:HasMover(key) then return nil end
    local on = not NS:IsMoveModeOn(key)
    NS:SetMoveMode(on, key)
    return on
end

-- Shows or hides sample values in every tool.
function NS:SetTestMode(on)
    on = on and true or false
    self.testMode = on
    for _, fn in ipairs(self.testers) do pcall(fn, on) end
end

-- Ends Move mode and test values. Runs when the window closes.
function NS:EndEditMode()
    if self.moveMode then self:SetMoveMode(false) end
    if self.testMode then self:SetTestMode(false) end
end

--------------------------------------------------------------------------
-- Grid
-- Thin lines over the whole screen, for lining things up. The grid shows
-- while it is turned on and the NyxStudio window is open. Its lines are
-- counted out from the middle of the screen, so the two middle lines
-- cross at the screen's center. Whether it is on and its size are saved
-- for the account in NyxStudioDB.grid.
--------------------------------------------------------------------------

-- Pixels between lines for each size, and the order the sizes are offered.
NS.GRID_SIZES = { SMALL = 16, MEDIUM = 32, LARGE = 64 }
NS.GRID_ORDER = { "SMALL", "MEDIUM", "LARGE" }
NS.GRID_NAMES = { SMALL = "Small", MEDIUM = "Medium", LARGE = "Large" }

-- The grid's colors: teal, violet and lavender, the three colors of the
-- first color scheme in Presets.lua.
local GRID_TEAL = { 0x33 / 255, 0xFF / 255, 0xCC / 255 }
local GRID_VIOLET = { 0x99 / 255, 0x66 / 255, 0xFF / 255 }
local GRID_LAVENDER = { 0xBF / 255, 0x99 / 255, 0xFF / 255 }
local GRID_ALPHA, GRID_CENTER_ALPHA = 0.3, 0.75

-- Returns the saved grid settings: { on = true or false, size = a key of
-- NS.GRID_SIZES }.
function NS:GridSettings()
    local db = self:GetDB()
    if type(db.grid) ~= "table" then db.grid = {} end
    db.grid.on = db.grid.on == true
    if not NS.GRID_SIZES[db.grid.size] then db.grid.size = "MEDIUM" end
    return db.grid
end

-- Returns true when the grid is turned on.
function NS:IsGridOn()
    return self:GridSettings().on
end

-- Returns the grid's size: "SMALL", "MEDIUM" or "LARGE".
function NS:GridSize()
    return self:GridSettings().size
end

-- Colors a line from teal to violet, across (a horizontal
-- line) or down (a vertical line). Without gradients the line is the
-- first color.
local function PaintGridLine(tex, vertical, alpha)
    tex:SetColorTexture(1, 1, 1, 1)
    local from, to = GRID_TEAL, GRID_VIOLET
    local ok = false
    if type(CreateColor) == "function" and tex.SetGradient then
        -- A vertical gradient runs from the bottom color to the top color.
        if vertical then
            ok = pcall(tex.SetGradient, tex, "VERTICAL",
                CreateColor(to[1], to[2], to[3], alpha), CreateColor(from[1], from[2], from[3], alpha))
        else
            ok = pcall(tex.SetGradient, tex, "HORIZONTAL",
                CreateColor(from[1], from[2], from[3], alpha), CreateColor(to[1], to[2], to[3], alpha))
        end
    end
    if not ok then tex:SetColorTexture(from[1], from[2], from[3], alpha) end
end

-- Draws the grid's lines for the current size and screen size. Lines
-- made earlier are reused.
local function DrawGrid(frame, step)
    frame.lines = frame.lines or {}
    local used = 0
    local function line(vertical, offset, center)
        used = used + 1
        local tex = frame.lines[used]
        if not tex then
            tex = frame:CreateTexture(nil, "BACKGROUND")
            frame.lines[used] = tex
        end
        tex:ClearAllPoints()
        local thick = center and 2 or 1
        if vertical then
            tex:SetWidth(thick)
            tex:SetPoint("TOP", frame, "TOP", offset, 0)
            tex:SetPoint("BOTTOM", frame, "BOTTOM", offset, 0)
        else
            tex:SetHeight(thick)
            tex:SetPoint("LEFT", frame, "LEFT", 0, offset)
            tex:SetPoint("RIGHT", frame, "RIGHT", 0, offset)
        end
        if center then
            tex:SetColorTexture(GRID_LAVENDER[1], GRID_LAVENDER[2], GRID_LAVENDER[3], GRID_CENTER_ALPHA)
        else
            PaintGridLine(tex, vertical, GRID_ALPHA)
        end
        tex:Show()
    end
    local w, h = frame:GetWidth() or 0, frame:GetHeight() or 0
    line(true, 0, true)
    line(false, 0, true)
    for i = 1, math.floor(w / 2 / step) do
        line(true, i * step)
        line(true, -i * step)
    end
    for i = 1, math.floor(h / 2 / step) do
        line(false, i * step)
        line(false, -i * step)
    end
    for i = used + 1, #frame.lines do frame.lines[i]:Hide() end
    frame.lineCount = used
end

-- Shows the grid when it is on and the window is open, and hides it
-- otherwise. The grid sits behind everything and never takes the mouse.
function NS:ApplyGrid()
    local settings = self:GridSettings()
    -- In Move mode the grid shows too, unless it is turned off for Move
    -- mode (settings.moveGrid false, the Move mode panel's Grid box).
    local show = (settings.on and self.gridWindowOpen == true) or (self.moveMode == true and settings.moveGrid ~= false)
    local frame = self.gridFrame
    if not show then
        if frame then frame:Hide() end
        return
    end
    if not frame then
        frame = CreateFrame("Frame", "NyxStudioGrid", UIParent)
        frame:SetAllPoints(UIParent)
        frame:SetFrameStrata("BACKGROUND")
        frame:SetFrameLevel(0)
        frame:EnableMouse(false)
        self.gridFrame = frame
    end
    DrawGrid(frame, NS.GRID_SIZES[settings.size])
    frame:Show()
end

-- Turns the grid on or off.
function NS:SetGridOn(on)
    self:GridSettings().on = on and true or false
    self:ApplyGrid()
end

-- Sets the grid's size. An unknown size is ignored.
function NS:SetGridSize(size)
    if not NS.GRID_SIZES[size] then return end
    self:GridSettings().size = size
    self:ApplyGrid()
end

-- Shows the grid in Move mode (on) or not (off).
function NS:SetMoveGridOn(on)
    self:GridSettings().moveGrid = on and true or false
    self:ApplyGrid()
end

-- Returns true when the grid shows in Move mode.
function NS:IsMoveGridOn()
    return self:GridSettings().moveGrid ~= false
end

NS:OnMoveModeChanged(function() NS:ApplyGrid() end)

-- Tells the grid that the NyxStudio window opened or closed.
function NS:SetGridWindowOpen(open)
    self.gridWindowOpen = open and true or false
    self:ApplyGrid()
end

--------------------------------------------------------------------------
-- ElvUI look
-- One setting for every tool: when on and ElvUI is loaded, the cast bar,
-- resource bars and tracker bars use ElvUI's look. Tools register a
-- function to restyle themselves when it changes.
--------------------------------------------------------------------------

NS.elvListeners = NS.elvListeners or {}

-- Returns true when the ElvUI look is turned on.
function NS:MatchElvUI()
    return self:GetDB().matchElvUI == true
end

-- Turns the ElvUI look on or off and tells every tool.
function NS:SetMatchElvUI(on)
    self:GetDB().matchElvUI = on and true or false
    for _, fn in ipairs(self.elvListeners) do pcall(fn, self:MatchElvUI()) end
end

-- Adds a function called with the new setting when the ElvUI look changes.
function NS:OnElvUIChanged(fn)
    if type(fn) == "function" then table.insert(self.elvListeners, fn) end
end

-- Returns true when ElvUI is loaded.
function NS.IsElvUILoaded()
    if C_AddOns and C_AddOns.IsAddOnLoaded then
        local ok, loaded = pcall(C_AddOns.IsAddOnLoaded, "ElvUI")
        return ok and loaded and type(ElvUI) == "table" or false
    end
    return false
end

--------------------------------------------------------------------------
-- Anchors between tools
-- Pieces and bars can be attached to each other, and each tool builds its
-- frames at login in its own order. A tool registers a function that
-- re-attaches everything it shows; NyxStudio runs every one of them once
-- all tools have built their frames (the first PLAYER_ENTERING_WORLD,
-- one frame later), so an anchor to another tool's frame always resolves.
--------------------------------------------------------------------------

NS.reanchors = NS.reanchors or {}

-- Adds a function that re-attaches a tool's frames to their anchors.
function NS:RegisterReanchor(fn)
    if type(fn) == "function" then table.insert(self.reanchors, fn) end
end

-- Runs every registered re-attach function. An error in one does not stop
-- the rest.
function NS:Reanchor()
    for _, fn in ipairs(self.reanchors) do pcall(fn) end
end

local reanchorFrame = CreateFrame("Frame")
reanchorFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
reanchorFrame:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_ENTERING_WORLD")
    if C_Timer and C_Timer.After then
        C_Timer.After(0, function() NS:Reanchor() end)
    else
        NS:Reanchor()
    end
end)

-- Frame names from the separate addons NyxStudio replaces, and the names
-- the same frames have now. Settings copied over from those addons can
-- name an old frame as an anchor.
local OLD_FRAME_NAMES = {
    { "^AuroraCastbarsFrame$", "NyxStudioCastBar" },
    { "^AuroraResourcesBar(%d+)$", "NyxStudioResourcesBar%1" },
    { "^AuroraCDMTrackerBar(%d+)$", "NyxStudioTrackerBar%1" },
    { "^AuroraThemesPiece(%d+)$", "NyxStudioThemesPiece%1" },
}

-- Returns the current name for an anchor frame name, changing the old
-- names above to the new ones and returning any other value unchanged.
function NS.CurrentFrameName(name)
    if type(name) ~= "string" then return name end
    for _, pair in ipairs(OLD_FRAME_NAMES) do
        local renamed, n = name:gsub(pair[1], pair[2])
        if n > 0 then return renamed end
    end
    return name
end

-- Keeps the ElvUI look on when settings copied from an older addon had it
-- on and NyxStudio has no setting of its own yet. Tools call this with
-- their old matchElvUI value before dropping it.
function NS:CarryElvUI(oldValue)
    local db = self:GetDB()
    if oldValue == true and db.matchElvUI == nil then db.matchElvUI = true end
end

--------------------------------------------------------------------------
-- "Use for" targets
-- The viewers' "Use for" menus send the model or texture on screen to a
-- tool. A tool registers each place that can take one:
--   NS:RegisterAssetTarget({
--       id = "resources:3",          -- unique
--       label = "Maelstrom (Resource Bars)",
--       accepts = { model = true, texture = true },
--       apply = function(asset) ... end,
--   })
-- asset is { type = "model", kind = "SPELLVISUAL" | "FILEID",
-- id = number } or { type = "texture", kind = "TEXTURE" | "ATLAS",
-- value = file ID, path or atlas name, crop = { l, r, t, b } or nil }.
-- A tool whose list changes (a bar added or renamed) registers again with
-- the same id, and removes one with NS:UnregisterAssetTarget(id).
--------------------------------------------------------------------------

NS.assetTargets = NS.assetTargets or {}

-- Adds or replaces a "Use for" target.
function NS:RegisterAssetTarget(target)
    if type(target) ~= "table" or type(target.id) ~= "string" or type(target.apply) ~= "function" then return end
    for i, t in ipairs(self.assetTargets) do
        if t.id == target.id then
            self.assetTargets[i] = target
            return
        end
    end
    table.insert(self.assetTargets, target)
end

-- Removes a "Use for" target.
function NS:UnregisterAssetTarget(id)
    for i = #self.assetTargets, 1, -1 do
        if self.assetTargets[i].id == id then table.remove(self.assetTargets, i) end
    end
end

-- Returns the targets that accept an asset type ("model" or "texture").
function NS:AssetTargetsFor(assetType)
    local out = {}
    for _, t in ipairs(self.assetTargets) do
        if type(t.accepts) == "table" and t.accepts[assetType] then table.insert(out, t) end
    end
    return out
end

--------------------------------------------------------------------------
-- Dev Tools
-- NyxBuilds, the window layout builder, is a separate addon. The Home tab's
-- Dev Tools button opens it when it is loaded.
--------------------------------------------------------------------------

-- Returns true when NyxBuilds is loaded.
function NS.IsBuildsLoaded()
    if C_AddOns and C_AddOns.IsAddOnLoaded then
        local ok, loaded = pcall(C_AddOns.IsAddOnLoaded, "NyxBuilds")
        return ok and loaded and true or false
    end
    return false
end

-- Opens NyxBuilds through its slash command handler.
function NS.OpenBuilds()
    local handler = SlashCmdList and SlashCmdList["NYXBUILDS"]
    if NS.IsBuildsLoaded() and type(handler) == "function" then
        handler("")
    else
        NS.Print("NyxBuilds isn't loaded on this character.")
    end
end

--------------------------------------------------------------------------
-- Slash command
-- /studio or /nyxstudio with nothing after it opens or closes the window.
-- A tool word after it opens that tab; lock and unlock end or start Move
-- mode.
--------------------------------------------------------------------------

local TAB_WORDS = {
    home = "hub", hub = "hub", themes = "themes", theme = "themes", art = "themes",
    cast = "castbar", castbar = "castbar", bar = "castbar",
    resources = "resources", resource = "resources", power = "resources",
    cooldowns = "cooldowns", cooldown = "cooldowns", cdm = "cooldowns", tracker = "cooldowns",
    viewer = "viewer", viewers = "viewer",
    textures = "textureviewer", texture = "textureviewer", atlases = "textureviewer", stopmotion = "textureviewer",
    models = "modelviewer", model = "modelviewer",
}
NS.TAB_WORDS = TAB_WORDS

SLASH_NYXSTUDIO1 = "/studio"
SLASH_NYXSTUDIO2 = "/nyxstudio"
SlashCmdList["NYXSTUDIO"] = function(msg)
    local word = strtrim and strtrim(msg or ""):lower() or (msg or ""):lower()
    if word == "" then
        NS:ToggleWindow()
    elseif word == "unlock" or word == "move" then
        NS:SetMoveMode(true)
        NS.Print("Move mode is on. Drag anything NyxStudio shows, then type /studio lock.")
    elseif word == "lock" then
        NS:SetMoveMode(false)
        NS.Print("Move mode is off.")
    elseif word == "dev" then
        -- Developer tools (Shared/DevTools.lua), for the addon's author.
        if NS.AV and NS.AV.SetDevMode then NS.AV.SetDevMode(not NS.AV.DevMode()) end
    elseif word == "checklist" then
        -- Developer Checklist (Shared/Checklist.lua).
        if NS.AV and NS.AV.Checklist then NS.AV.Checklist:Toggle() end
    elseif word == "pipflags" then
        -- Pictures flagged for pips (developer mode), newest first.
        if NS.AV and NS.AV.PrintPipFlags then NS.AV.PrintPipFlags() end
    elseif word == "dev clear" then
        if NS.AV and NS.AV.ConfirmClearDevChanges then NS.AV.ConfirmClearDevChanges() end
    elseif word:match("^bbnudge") and not NS.RELEASE then
        -- Developer copy only: moves upright buff bar names across their
        -- bars for this session, to find the value that centers them.
        local CD = NS:Module("cooldowns")
        local BB = CD and CD.BuffBars
        if BB and BB.SetUprightNudge then
            local n = BB.SetUprightNudge(word:match("^bbnudge%s+(%-?[%d%.]+)"))
            NS.Print(("upright buff bar names moved %s pixels across the bar (/studio bbnudge <number>; negative is left)."):format(tostring(n)))
        end
    elseif (word == "probe" or word:match("^probe ")) and NS.Probe then
        -- The probe (Probe.lua) is left out of a release build.
        NS.Probe.Command(strtrim and strtrim(word:sub(6)) or word:sub(7))
    elseif word == "stopmotion orphans" then
        -- Lists saved stop motion favorites that are not one of the game's.
        if NS.AV and NS.AV.PrintStopMotionOrphans then NS.AV.PrintStopMotionOrphans() end
    elseif TAB_WORDS[word] then
        NS:OpenTab(TAB_WORDS[word])
    else
        NS.Print("/studio opens or closes the window. /studio home opens the Home tab. /studio themes, cast, resources, cooldowns, textures or models opens that tool (/studio viewer opens the viewer used last). /studio unlock and /studio lock turn Move mode on and off."
            .. (NS.Probe and " /studio probe reports which game numbers are hidden right now." or ""))
    end
end

-- Addon menu (the button by the minimap): clicking the NyxStudio entry
-- opens or closes the window. The .toc names this function.
function NyxStudio_OnAddonCompartmentClick()
    NS:ToggleWindow()
end

-- Opens the window on the Home tab. NyxNexus calls this when no opener has
-- been registered with it yet.
function NyxStudio_OpenHub()
    NS:OpenTab("hub")
end
