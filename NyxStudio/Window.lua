-- NyxStudio/Window.lua
-- Last updated: December 29, 2026 12:39am Pacific
--
-- The NyxStudio main window: a menu on the left (Home, what you can make,
-- the Library, and Move Mode with the grid at its foot) and the chosen
-- page on the right. The Home page asks what you would like to make, lists
-- what is on screen, and holds the everything-at-once settings. The
-- window is built the first time it is opened and remembers its position
-- and the tab shown last. This file also connects NyxStudio to NyxNexus,
-- the window opened with /nyx (NyxHub.lua).

local ADDON_NAME, NS = ...
local UI = NS.UI

local Window = {}
NS.Window = Window

--------------------------------------------------------------------------
-- Layout
-- Sizes in pixels. The page area is the part of the window to the right
-- of the tab column.
--------------------------------------------------------------------------

local WINDOW_WIDTH, WINDOW_HEIGHT = 1250, 780
local TITLE_HEIGHT = 30
-- Minimized, the window folds down to its title strip, this wide.
local MINI_WIDTH = 236
local NAV_WIDTH, NAV_BUTTON_HEIGHT, NAV_GAP = 176, 28, 2
-- The box at the foot of the menu: Move Mode, and the grid under it.
local MOVE_PANEL_H = 76
local GRID_SIZE_MENU_W = 92
local PAGE_X, PAGE_WIDTH = 200, 1038
local PAGE_HEIGHT = WINDOW_HEIGHT - 42 - 10
-- The Home page banner, in the page's top right corner. The art is 3336 by
-- 536 and fills the top 165 rows of a 1024 by 256 texture.
local BANNER_WIDTH = 300
local BANNER_HEIGHT = math.floor(BANNER_WIDTH * 536 / 3336 + 0.5)
local BANNER_TEX_BOTTOM = 165 / 256
NS.PAGE_WIDTH, NS.PAGE_HEIGHT = PAGE_WIDTH, PAGE_HEIGHT

-- Returns the path of a texture in the Art folder; in World of Warcraft:
-- Forever it is the version of the art whose name ends in _Forever.
local function ArtPath(name)
    return "Interface\\AddOns\\NyxStudio\\Art\\" .. name .. (NS.IsForever and "_Forever" or "")
end

--------------------------------------------------------------------------
-- Last-updated text
-- The footer shows NyxStudio's entry in NyxNexus_LastUpdated, which
-- Core.lua sets as "YYYY-MM-DD HH:MM" in 24-hour Pacific time.
--------------------------------------------------------------------------

local MONTH_NAMES = {
    "January", "February", "March", "April", "May", "June",
    "July", "August", "September", "October", "November", "December",
}
local DAYS_IN_MONTH = { 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 }

-- Returns the number of days in the given month, counting leap years.
local function DaysInMonth(year, month)
    if month == 2 and year % 4 == 0 and (year % 100 ~= 0 or year % 400 == 0) then
        return 29
    end
    return DAYS_IN_MONTH[month]
end

-- Turns a "YYYY-MM-DD HH:MM" stamp into display text such as
-- "October 10, 2026 12:40am Pacific". Returns nil for anything that is
-- not a string in exactly that shape, or whose date or time is out of
-- range.
function Window.FormatStamp(stamp)
    if type(stamp) ~= "string" then return nil end
    local year, month, day, hour, minute = stamp:match("^(%d%d%d%d)%-(%d%d)%-(%d%d) (%d%d):(%d%d)$")
    if not year then return nil end
    month, day, hour, minute = tonumber(month), tonumber(day), tonumber(hour), tonumber(minute)
    if month < 1 or month > 12 then return nil end
    if day < 1 or day > DaysInMonth(tonumber(year), month) then return nil end
    if hour > 23 or minute > 59 then return nil end
    local hour12 = hour % 12
    if hour12 == 0 then hour12 = 12 end
    return ("%s %d, %s %d:%02d%s Pacific"):format(MONTH_NAMES[month], day, year, hour12, minute, hour < 12 and "am" or "pm")
end

-- Returns the footer's "Last updated: ..." line.
local function LastUpdatedLine()
    local stamp = type(NyxNexus_LastUpdated) == "table" and NyxNexus_LastUpdated[ADDON_NAME] or nil
    return "Last updated: " .. (Window.FormatStamp(stamp) or "unknown")
end

--------------------------------------------------------------------------
-- Tool state at load
-- A tool sets itself up only when the game loads the addon, so turning it
-- on or off on the Home tab takes effect after /reload. Window.loadedOn records
-- which tools were on at load, and a tool's tab is built only when the
-- tool was on at load.
--------------------------------------------------------------------------

Window.loadedOn = {}

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, event, name)
    if name ~= ADDON_NAME then return end
    for _, m in ipairs(NS.ModuleOrder) do
        Window.loadedOn[m.key] = NS:IsEnabled(m.key)
    end
    Window.ConnectNyxHub()
    Window.ConnectNyxGuide()
    self:UnregisterEvent("ADDON_LOADED")
end)

--------------------------------------------------------------------------
-- The tab shown last, across logins
-- A login or a character swap forgets the tab shown last, so the window
-- opens on the Home tab; a /reload keeps it. PLAYER_ENTERING_WORLD says
-- which one it is (isInitialLogin is true only after a login).
--------------------------------------------------------------------------

-- Forgets the tab shown last.
function Window.ForgetLastTab()
    NS:GetDB().lastTab = nil
end

Window.loginWatcher = CreateFrame("Frame")
Window.loginWatcher:RegisterEvent("PLAYER_ENTERING_WORLD")
Window.loginWatcher:SetScript("OnEvent", function(_, _, isInitialLogin)
    if isInitialLogin then Window.ForgetLastTab() end
end)

-- Returns true when the tool was on when the addon loaded. Before the
-- addon has loaded, the current setting is used.
local function WasLoadedOn(key)
    local on = Window.loadedOn[key]
    if on == nil then return NS:IsEnabled(key) end
    return on
end
Window.WasLoadedOn = WasLoadedOn

--------------------------------------------------------------------------
-- NyxNexus
-- NyxNexus (NyxHub.lua, the global table NyxHub) is the /nyx window shared
-- with NyxKnacks. NyxStudio registers itself as its "studio" destination,
-- which opens this window on the Home tab, and gives it a resume function
-- that opens the window on the tab shown last (for /nyx).
--------------------------------------------------------------------------

-- Returns the NyxHub table when a loaded addon provides it, or nil.
function Window.GetNyxHub()
    if type(NyxHub) == "table" and type(NyxHub.Register) == "function" then return NyxHub end
    return nil
end

-- Registers NyxStudio with NyxNexus. When NyxKnacks is not loaded,
-- NyxStudio also gives NyxNexus its banner and a saved table for its
-- position.
function Window.ConnectNyxHub()
    local hub = Window.GetNyxHub()
    if not hub then return end
    -- The Studio button opens the Home tab; /nyx reopens the tab shown last.
    hub:Register("studio", function() NS:OpenTab("hub") end, function() Window:Open(NS:GetDB().lastTab) end)
    -- /nyx cdm opens Abilities.
    if type(hub.commands) == "table" then
        hub.commands.cdm = { help = "/nyx cdm opens Abilities in NyxStudio.", run = function() NS:OpenTab("abilities") end }
    end
    local knacks = C_AddOns and C_AddOns.IsAddOnLoaded and select(2, pcall(C_AddOns.IsAddOnLoaded, "NyxKnacks"))
    if not knacks then
        if type(hub.SetBanner) == "function" then
            hub:SetBanner(ArtPath("NyxHub_banner"))
        end
        if type(hub.SetButtonArt) == "function" then
            hub:SetButtonArt("studio", ArtPath("NyxHub_button_studio"))
            hub:SetButtonArt("knacks", ArtPath("NyxHub_button_knacks"))
        end
        if type(hub.SetSavedTable) == "function" then
            local db = NS:GetDB()
            if type(db.nyxHub) ~= "table" then db.nyxHub = {} end
            hub:SetSavedTable(db.nyxHub)
        end
    end
end

--------------------------------------------------------------------------
-- Welcome, what's new and tour (NyxGuide.lua)
--------------------------------------------------------------------------

-- Returns the frames of the tab buttons for the given tab keys.
local function NavButtons(keys)
    local out = {}
    for _, k in ipairs(keys) do
        local b = Window.navButtons and Window.navButtons[k]
        if b then out[#out + 1] = b end
    end
    return out
end

-- Returns NyxStudio's steps for the NyxNexus tour.
function Window.TourSteps()
    local function open(key) return function() NS:OpenTab(key) end end
    local function tab(key) local m = NS:Module(key); return m and m.Tab end
    local function menu(...)
        local keys = { ... }
        return function() return NavButtons(keys) end
    end
    local steps = {
        { title = "NyxStudio", open = open("hub"),
          text = "Everything you can make is in this menu, and the Library under it holds the game's art and 3D models. Open this window any time with /studio, or /nyx for NyxNexus.",
          target = menu("hub", "nyxhud", "castbar", "resources", "pips", "abilities", "buffs", "themes", "textureviewer", "modelviewer") },
        { title = "Home", open = open("hub"),
          text = "Not sure where to start? Pick what you would like to make. Home also lists what is on your screen now: click a line to change it.",
          target = function() return Window.homeCards end },
        { title = "Nyx HUD", tool = "cooldowns", open = open("nyxhud"),
          text = "The quickest start: a HUD for your spec. Pick the one designed for it, or plain rows that start from Luxthos's Cooldown Manager layouts. Three short pages set it up, and you can change anything after.",
          target = function()
              local cd = NS:Module("cooldowns")
              return cd and cd.HUD and cd.HUD.page and cd.HUD.page.setup or NavButtons({ "nyxhud" })
          end },
        { title = "Settings are always in the same place", tool = "castbar", open = open("castbar"),
          text = "The preview is live, and the tabs under it hold the settings, in the same order on every tool. Changes show on screen at once.",
          target = function() local t = tab("castbar"); return t and { t.preview and t.preview.panel or t.subTabs, t.subTabs } end },
        { title = "Applies to", tool = "castbar", open = open("castbar"),
          text = "This says who a page's settings are for: every character, one spec, or the character you're on.",
          target = function() local t = tab("castbar"); return t and t.appliesTo end },
        { title = "Pip Studio", tool = "pips", open = open("pips"),
          text = "Pip Studio turns your class points (Combo Points, Holy Power, Runes and more) into art. Click + New to make some, then pick from designs that play as you browse. In the preview, click one pip to change just that one.",
          target = function() local t = tab("pips"); return t and t.newBtn end },
        { title = "Buffs", tool = "cooldowns", open = open("buffs"),
          text = "Give any buff a NyxStudio bar, or show it as an icon. The game has to track a buff before a bar can follow it: put it on Tracked Bars in the game's Cooldown Settings, and keep the Cooldown Manager on. In combat the game may hide a buff's seconds from addons; the bar still drains on time.",
          target = menu("buffs") },
        { title = "Move Mode", open = open("hub"),
          text = "Turns on Move Mode: drag anything NyxStudio shows, and it snaps to what it meets (hold Shift to place it freely). Pull a handle to resize. Draw a box around several to move or group them.",
          target = function() return Window.movePanel end },
    }
    -- Steps for tools that are turned off are left out.
    local out = {}
    for _, st in ipairs(steps) do
        if not st.tool or (Window.loadedOn[st.tool] and NS:Module(st.tool)) then out[#out + 1] = st end
    end
    return out
end

-- NyxStudio's pages, shown in the welcome window in copy boxes.
-- The addon's CurseForge page and source repository, shown in the footer.
Window.LINKS = {
    { label = "NyxStudio on CurseForge", url = "https://www.curseforge.com/wow/addons/nyxstudio" },
    { label = "NyxStudio on GitHub", url = "https://github.com/The-NyxNexus/NyxStudio" },
}

-- Registers NyxStudio with NyxGuide: its version, release notes, saved
-- flags, tour steps and pages.
function Window.ConnectNyxGuide()
    local guide = NyxGuide
    if type(guide) ~= "table" or type(guide.RegisterAddon) ~= "function" then return end
    local db = NS:GetDB()
    if type(db.nyxGuide) ~= "table" then db.nyxGuide = {} end
    guide:RegisterAddon({
        key = "studio", name = "NyxStudio", version = NS.Version, notes = NS.ReleaseNotes,
        flags = db.nyxGuide, steps = Window.TourSteps, home = function() NS:OpenTab("hub") end,
        links = Window.LINKS,
        hide = function() Window:Hide() end,
    })
end

-- Hides this window and opens NyxNexus.
function Window.OpenNyxHub()
    local hub = Window.GetNyxHub()
    if not hub or type(hub.Open) ~= "function" then return end
    Window:Hide()
    hub:Open()
end

--------------------------------------------------------------------------
-- Tabs
--------------------------------------------------------------------------

-- The left menu. head entries are headings. tool is the tool a page
-- belongs to when its key isn't the tool's own: Nyx HUD, Abilities and
-- Buffs are three views of one tool (the tool's view function shows one).
Window.NAV = {
    { key = "hub", label = "Home" },
    { head = "Make" },
    { key = "nyxhud", label = "Nyx HUD", tool = "cooldowns" },
    { key = "castbar", label = "Cast Bar" },
    { key = "resources", label = "Resource Bars" },
    { key = "pips", label = "Pip Studio" },
    { key = "abilities", label = "Abilities", tool = "cooldowns" },
    { key = "buffs", label = "Buffs", tool = "cooldowns" },
    { key = "themes", label = "Themes" },
    { head = "Library" },
    { key = "textureviewer", label = "Textures" },
    { key = "modelviewer", label = "Models" },
}

-- Returns the menu's pages in order: the ones above, then any tool that
-- isn't among them (a developer tool). With heads true the headings too.
function Window:TabList(heads)
    local list, seen = {}, {}
    for _, n in ipairs(self.NAV) do
        if n.key or heads then list[#list + 1] = n end
        if n.key then seen[n.tool or n.key] = true end
    end
    for _, m in ipairs(NS.ModuleOrder) do
        if not seen[m.key] then list[#list + 1] = { key = m.key, label = m.label } end
    end
    return list
end

-- Returns the menu entry for key, or nil. A tool's own key ("cooldowns")
-- gives the view of it shown last.
function Window:NavFor(key)
    local first
    for _, n in ipairs(self:TabList()) do
        if n.key == key then return n end
        if n.tool == key then
            if n.key == (self.lastView and self.lastView[key]) then return n end
            if not first and n.key == "abilities" then first = n end
        end
    end
    return first
end

-- Returns true when key names a tab in the tab list.
function Window:IsValidTab(key)
    return type(key) == "string" and self:NavFor(key) ~= nil
end

--------------------------------------------------------------------------
-- Position
-- NyxStudioDB.window holds point, relPoint, x and y of the window's anchor
-- to UIParent.
--------------------------------------------------------------------------

-- Saves the window's current anchor to NyxStudioDB.window.
function Window:SavePosition()
    if not self.frame then return end
    local ok, point, _, relPoint, x, y = pcall(self.frame.GetPoint, self.frame, 1)
    if not ok or type(point) ~= "string" or type(x) ~= "number" or type(y) ~= "number" then return end
    NS:GetDB().window = { point = point, relPoint = type(relPoint) == "string" and relPoint or point, x = x, y = y }
end

-- Places the window at its saved anchor, or in the center of the screen
-- when no valid position is saved.
function Window:RestorePosition()
    local frame = self.frame
    local w = NS:GetDB().window
    frame:ClearAllPoints()
    if type(w) == "table" and type(w.point) == "string" and type(w.relPoint) == "string"
        and type(w.x) == "number" and type(w.y) == "number" then
        frame:SetPoint(w.point, UIParent, w.relPoint, w.x, w.y)
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
end

--------------------------------------------------------------------------
-- Building the window
--------------------------------------------------------------------------

-- Creates one line of the menu: its name at the left; the chosen one has a
-- teal wash and a gradient bar at its left edge.
local function NavButton(parent, label)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(NAV_WIDTH, NAV_BUTTON_HEIGHT)
    local wash = b:CreateTexture(nil, "BACKGROUND")
    UI.GradTex(wash, 0.24, 0.03)
    wash:SetAllPoints()
    local bar = b:CreateTexture(nil, "ARTWORK")
    bar:SetColorTexture(1, 1, 1, 1)
    bar:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
    bar:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", 0, 0)
    bar:SetWidth(3)
    pcall(bar.SetGradient, bar, "VERTICAL", CreateColor and CreateColor(UI.B.r, UI.B.g, UI.B.b, 1), CreateColor and CreateColor(UI.A.r, UI.A.g, UI.A.b, 1))
    local fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    fs:SetPoint("LEFT", b, "LEFT", 14, 0)
    b:SetFontString(fs)
    b:SetText(label)
    b.wash, b.bar = wash, bar
    local function Draw(self, over)
        self.wash:SetShown(self.selected or over)
        self.wash:SetAlpha(self.selected and 1 or 0.45)
        self.bar:SetShown(self.selected)
        if self.selected or over then fs:SetTextColor(1, 1, 1) else fs:SetTextColor(0.78, 0.78, 0.82) end
    end
    function b:SetSelected(on) self.selected = on and true or false; Draw(self, false) end
    b:SetScript("OnEnter", function(self) Draw(self, true) end)
    b:SetScript("OnLeave", function(self) Draw(self, false) end)
    b:SetSelected(false)
    return b
end

-- Creates the window: frame, title strip, Close button, tab column, Move
-- mode and page area. Pages are created later, the first time each tab
-- is shown.
function Window:Build()
    local frame = CreateFrame("Frame", "NyxStudioFrame", UIParent, "BackdropTemplate")
    frame:SetSize(WINDOW_WIDTH, WINDOW_HEIGHT)
    -- UI.Toplevel also makes the whole window take the mouse, so a click
    -- on an empty part of it never reaches the game world behind it.
    UI.Toplevel(frame)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    UI.StyleWindow(frame)
    frame:Hide()
    -- Closing the window ends Move mode and test values and closes any
    -- open menu, so nothing stays unlocked after the window is gone.
    frame:HookScript("OnHide", function()
        UI.CloseMenu()
        NS:EndEditMode()
        NS:SetGridWindowOpen(false)
        local def = self.current and NS.tabs[self.current]
        if def and type(def.onHide) == "function" then pcall(def.onHide, self.pages[self.current]) end
    end)
    self.frame = frame
    self:RestorePosition()
    -- Closing the window while it is minimized opens it full size next time.
    frame:HookScript("OnHide", function() Window:SetMinimized(false) end)
    -- Tools that show or hide things while the window is open.
    frame:HookScript("OnShow", function() NS:WindowShownChanged(true) end)
    frame:HookScript("OnHide", function() NS:WindowShownChanged(false) end)
    UI.CloseOnEscape("NyxStudioFrame")

    -- The title strip is the drag handle. It stops short of the Close
    -- button so it does not take its clicks.
    local titleBar = CreateFrame("Frame", nil, frame)
    titleBar:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
    titleBar:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -102, -1)
    titleBar:SetHeight(TITLE_HEIGHT - 2)
    titleBar:EnableMouse(true)
    titleBar:RegisterForDrag("LeftButton")
    titleBar:SetScript("OnDragStart", function() frame:StartMoving() end)
    titleBar:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        Window:SavePosition()
    end)
    -- A double click on the title strip minimizes or restores the window.
    titleBar:SetScript("OnMouseUp", function(_, button)
        if button ~= "LeftButton" then return end
        local now = type(GetTime) == "function" and GetTime() or 0
        if Window.lastTitleClick and now - Window.lastTitleClick < 0.4 then
            Window.lastTitleClick = nil
            Window:SetMinimized(not Window.minimized)
        else
            Window.lastTitleClick = now
        end
    end)
    self.titleBar = titleBar

    local title = UI.At(UI.Text(frame, UI.Grad("NyxStudio"), "GameFontNormal"), frame, 12, -9)
    self.title = title
    local tag = UI.Text(frame, "Style your interface", nil, UI.MUTED)
    tag:SetPoint("LEFT", title, "RIGHT", 10, 0)
    self.tag = tag

    local closeBtn = UI.Button(frame, 60, 20, "Close")
    closeBtn:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -6, -5)
    closeBtn:SetFrameLevel(titleBar:GetFrameLevel() + 1)
    closeBtn:SetScript("OnClick", function() Window:Hide() end)
    self.closeButton = closeBtn

    -- Minimize and restore, left of Close: a bar for minimize, a square
    -- for restore.
    local minBtn = UI.Button(frame, 26, 20, "")
    minBtn:SetPoint("RIGHT", closeBtn, "LEFT", -6, 0)
    minBtn:SetFrameLevel(titleBar:GetFrameLevel() + 1)
    minBtn:SetScript("OnClick", function() Window:SetMinimized(not Window.minimized) end)
    local bar = minBtn:CreateTexture(nil, "OVERLAY")
    bar:SetColorTexture(1, 0.82, 0, 1)
    bar:SetSize(10, 2)
    bar:SetPoint("CENTER", minBtn, "CENTER", 0, -3)
    local box = CreateFrame("Frame", nil, minBtn, "BackdropTemplate")
    box:SetSize(10, 9)
    box:SetPoint("CENTER", minBtn, "CENTER", 0, 0)
    box:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    box:SetBackdropBorderColor(1, 0.82, 0, 1)
    box:Hide()
    minBtn.bar, minBtn.box = bar, box
    UI.Tooltip(minBtn, "Minimize or restore", function()
        if Window.minimized then return "Opens the window to its full size again, where it is now. A double click on the title does the same." end
        return "Folds the window down to its title strip so you can see the screen behind it. Move Mode, the grid and test values keep going. A double click on the title does the same."
    end)
    self.minButton = minBtn

    local line = frame:CreateTexture(nil, "ARTWORK")
    UI.GradTex(line, 0.8, 0.8)
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -TITLE_HEIGHT)
    line:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -TITLE_HEIGHT)

    -- The menu.
    self.navButtons, self.navHeads = {}, {}
    local y = -(TITLE_HEIGHT + 10)
    for _, tab in ipairs(self:TabList(true)) do
        if tab.head then
            y = y - 10
            self.navHeads[#self.navHeads + 1] = UI.At(UI.Text(frame, tab.head:upper(), nil, UI.MUTED), frame, 20, y)
            y = y - 20
        else
            local btn = NavButton(frame, tab.label)
            btn:SetPoint("TOPLEFT", frame, "TOPLEFT", 8, y)
            btn:SetScript("OnClick", function() Window:SelectTab(tab.key) end)
            self.navButtons[tab.key] = btn
            y = y - (NAV_BUTTON_HEIGHT + NAV_GAP)
        end
    end

    -- Move Mode (Move mode) at the foot of the menu, on every page, with
    -- the grid under it.
    local movePanel = UI.Panel(frame, NAV_WIDTH, MOVE_PANEL_H)
    movePanel:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 8, 10)
    local move = UI.At(UI.Button(movePanel, NAV_WIDTH - 20, 26, "Move Mode", true), movePanel, 10, -10)
    move:SetScript("OnClick", function() NS:SetMoveMode(not NS.moveMode) end)
    function move:Refresh() self:SetText(NS.moveMode and "Done moving" or "Move Mode") end
    UI.Tooltip(move, "Move Mode", "Turns on Move Mode: drag anything NyxStudio shows, or pull its corners to resize it. Done ends it.")
    self.movePanel = movePanel
    self.moveCheck = move
    NS:OnMoveModeChanged(function() move:Refresh() end)

    local grid = UI.At(UI.Check(movePanel, "Grid",
        function() return NS:IsGridOn() end,
        function(on) NS:SetGridOn(on) end), movePanel, 10, -48)
    UI.Tooltip(grid, "Grid", "Shows a grid over the whole screen, in teal, violet and lavender, to line things up. Its middle lines cross at the center of the screen. It shows only while this window is open.")
    local sizes = {}
    for _, key in ipairs(NS.GRID_ORDER) do sizes[#sizes + 1] = { value = key, text = NS.GRID_NAMES[key] } end
    local gridSize = UI.At(UI.Dropdown(movePanel, GRID_SIZE_MENU_W, sizes,
        function() return NS:GridSize() end,
        function(size) NS:SetGridSize(size) end), movePanel, NAV_WIDTH - 10 - GRID_SIZE_MENU_W, -46)
    UI.Tooltip(gridSize, "Grid size", "How far apart the grid's lines are: Small 16, Medium 32 or Large 64 pixels.")
    self.gridCheck, self.gridSize = grid, gridSize
    frame:HookScript("OnShow", function()
        grid:Refresh()
        gridSize:Refresh()
        NS:SetGridWindowOpen(true)
    end)

    -- Page area to the right of the tab column.
    local area = CreateFrame("Frame", nil, frame)
    area:SetPoint("TOPLEFT", frame, "TOPLEFT", PAGE_X, -(TITLE_HEIGHT + 12))
    area:SetSize(PAGE_WIDTH, PAGE_HEIGHT)
    self.area = area

    self.pages = {}
    self.notices = {}
    self.built = {}
end

--------------------------------------------------------------------------
-- Minimize
-- Minimized, the window keeps only its title strip, Minimize (now
-- Restore) and Close, MINI_WIDTH wide, with its top-left corner where it
-- was. Everything else in it is hidden and shown again on restore. The
-- window stays open, so Move mode, the grid and test values go on.
--------------------------------------------------------------------------

-- Minimizes (on) or restores (off) the window.
function Window:SetMinimized(on)
    local frame = self.frame
    on = on and true or false
    if not frame or on == (self.minimized == true) then return end
    UI.CloseMenu()
    local left, top = frame:GetLeft(), frame:GetTop()
    local keep = { [self.titleBar] = true, [self.closeButton] = true, [self.minButton] = true }
    if on then
        self.hiddenByMinimize = {}
        for _, child in ipairs({ frame:GetChildren() }) do
            if not keep[child] and child:IsShown() then
                child:Hide()
                table.insert(self.hiddenByMinimize, child)
            end
        end
        self.tag:Hide()
        frame:SetSize(MINI_WIDTH, TITLE_HEIGHT)
    else
        frame:SetSize(WINDOW_WIDTH, WINDOW_HEIGHT)
        for _, child in ipairs(self.hiddenByMinimize or {}) do child:Show() end
        self.hiddenByMinimize = nil
        self.tag:Show()
    end
    self.minimized = on
    for _, head in ipairs(self.navHeads) do head:SetShown(not on) end
    self.minButton.bar:SetShown(not on)
    self.minButton.box:SetShown(on)
    -- The top-left corner stays put; the screen's edge keeps the restored
    -- window on screen.
    if left and top then
        frame:ClearAllPoints()
        frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
        if frame:IsShown() then self:SavePosition() end
    end
    for _, fn in ipairs(self.minimizeListeners or {}) do pcall(fn, on) end
end

-- Returns true while the window is minimized.
function NS:IsWindowMinimized()
    return Window.minimized == true
end

-- Minimizes (on) or restores (off) the NyxStudio window, when it is built.
function NS:SetWindowMinimized(on)
    Window:SetMinimized(on)
end

-- Returns the page frame for a tab, creating it on first use.
function Window:GetPage(key)
    if not self.pages[key] then
        local page = CreateFrame("Frame", nil, self.area)
        page:SetPoint("TOPLEFT", self.area, "TOPLEFT", 0, 0)
        page:SetSize(PAGE_WIDTH, PAGE_HEIGHT)
        page:Hide()
        self.pages[key] = page
    end
    return self.pages[key]
end

-- Shows a tool tab's notice page: the tool heading and one message.
function Window:ShowNotice(key, label, message)
    local notice = self.notices[key]
    if not notice then
        notice = CreateFrame("Frame", nil, self.area)
        notice:SetPoint("TOPLEFT", self.area, "TOPLEFT", 0, 0)
        notice:SetSize(PAGE_WIDTH, PAGE_HEIGHT)
        notice.heading = UI.Heading(notice, label)
        notice.message = UI.At(UI.Text(notice, "", nil, nil, PAGE_WIDTH - 20), notice, 0, -34)
        self.notices[key] = notice
    end
    notice.message:SetText(message)
    notice:Show()
    return notice
end

-- Reports an error from a tool's build or onShow function through the
-- game's error handler, so error display addons still see it, and keeps
-- the window working.
local function ReportError(err)
    local handler = type(geterrorhandler) == "function" and geterrorhandler() or nil
    if type(handler) == "function" then
        pcall(handler, err)
    else
        NS.Print(tostring(err))
    end
end

-- Marks a page in the menu and remembers it (NyxStudioDB.lastTab): view is
-- its menu entry, key its tool. A tool calls this when it changes view
-- itself.
function Window:MarkNav(view, key)
    if self.current ~= key then return end
    self.currentNav = view
    self.lastView = self.lastView or {}
    self.lastView[key] = view
    NS:GetDB().lastTab = view
    for k, btn in pairs(self.navButtons or {}) do btn:SetSelected(k == view) end
end

-- Shows the given tab ("hub" when key is not a known tab; "viewer" opens
-- the viewer used last, see NS:ResolveTab), highlights its
-- button and saves it as NyxStudioDB.lastTab. A tool tab whose tool was off
-- at load shows a note; otherwise the tool's build function runs once and
-- its onShow function every time.
function Window:SelectTab(key)
    if not self.frame then self:Build() end
    key = NS:ResolveTab(key)
    local nav = type(key) == "string" and self:NavFor(key) or self:NavFor("hub")
    -- view is the menu entry; key becomes the tool whose page it is.
    local view = nav.key
    key = nav.tool or nav.key
    UI.CloseMenu()
    local previous = self.current
    if previous and self.currentNav ~= view then
        local def = NS.tabs[previous]
        if def and type(def.onHide) == "function" then
            local ok, err = pcall(def.onHide, self.pages[previous])
            if not ok then ReportError(err) end
        end
    end
    self.current = key
    self:MarkNav(view, key)
    for _, page in pairs(self.pages) do page:Hide() end
    for _, notice in pairs(self.notices) do notice:Hide() end

    if key == "hub" then
        local page = self:GetPage("hub")
        if not self.built.hub then
            self.built.hub = true
            self:BuildHub(page)
        end
        page:Show()
        self:RefreshHub()
        return
    end

    local label = nav.tool and nav.label or NS.LabelFor(key)
    if not WasLoadedOn(key) then
        if NS:IsEnabled(key) then
            self:ShowNotice(key, label, label .. " turns on after /reload.")
        else
            self:ShowNotice(key, label, label .. " is turned off. Turn it on from Home (Turn tools on or off...), then type /reload.")
        end
        return
    end

    local def = NS.tabs[key]
    if type(def) ~= "table" or type(def.build) ~= "function" then
        self:ShowNotice(key, label, "Not available.")
        return
    end

    local page = self:GetPage(key)
    if nav.tool and type(def.view) == "function" then
        local ok, err = pcall(def.view, view)
        if not ok then ReportError(err) end
    end
    if not self.built[key] then
        self.built[key] = true
        local ok, err = pcall(def.build, page)
        if not ok then ReportError(err) end
    end
    page:Show()
    if type(def.onShow) == "function" then
        local ok, err = pcall(def.onShow, page)
        if not ok then ReportError(err) end
    end
end

--------------------------------------------------------------------------
-- Home
-- What would you like to make? A card per thing (the Nyx HUD's is the big
-- one), what is on screen now, the everything-at-once settings, and a
-- footer with the version, the last-updated time and links. Tools are
-- turned on or off in a small window of their own.
--------------------------------------------------------------------------

-- Shows a tooltip for a footer button.
local function FooterTip(btn, title, text, bad)
    btn:SetScript("OnEnter", function(self)
        self:HoverOn()
        if not GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(title)
        local line, isBad = text()
        if isBad then
            GameTooltip:AddLine(line, 1, 0.4, 0.4, true)
        else
            GameTooltip:AddLine(line, 1, 1, 1, true)
        end
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function(self)
        self:HoverOff()
        if GameTooltip then GameTooltip:Hide() end
    end)
end

local CARD_GAP, CARD_H, HUD_CARD_H = 12, 118, 74
local CARD_W = math.floor((PAGE_WIDTH - 2 * CARD_GAP) / 3)
local HOME_LINE_H = 26

-- Creates a card: a flat button with a title and a line of text at its
-- foot. onClick opens what it makes.
local function Card(page, x, y, w, h, title, text, onClick)
    local c = UI.At(CreateFrame("Button", nil, page, "BackdropTemplate"), page, x, y)
    c:SetSize(w, h)
    UI.Flat(c, UI.PANEL_BG, UI.PANEL_BORDER)
    c.title = UI.Text(c, title, "GameFontHighlight")
    c.title:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", 14, 30)
    c.text = UI.Text(c, text, nil, UI.MUTED, w - 28)
    c.text:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", 14, 12)
    c.text:SetWordWrap(false)
    c:SetScript("OnEnter", function(self) pcall(self.SetBackdropBorderColor, self, UI.HoverColor()) end)
    c:SetScript("OnLeave", function(self) pcall(self.SetBackdropBorderColor, self, unpack(self.border or UI.PANEL_BORDER)) end)
    c:SetScript("OnClick", onClick)
    return c
end

-- Draws a small sample bar on a card, filled with an animated painting.
local function CardBar(card, fill, r, g, b)
    local f = UI.At(CreateFrame("Frame", nil, card, "BackdropTemplate"), card, 14, -22)
    f:SetSize(212, 20)
    UI.Flat(f, { 0.02, 0.02, 0.03, 1 }, { r, g, b, 1 })
    local t = f:CreateTexture(nil, "ARTWORK")
    t:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
    t:SetSize(152, 18)
    t:SetColorTexture(r, g, b, 1)
    pcall(NS.AV.ShowFillAnim, t, fill)
    return f
end

-- Makes n spell icons in a row on a card, w by h. round masks them.
local function CardIcons(card, n, x, y, w, h, round)
    local out = {}
    for i = 1, n do
        local t = card:CreateTexture(nil, "ARTWORK")
        t:SetSize(w, h)
        t:SetPoint("TOPLEFT", card, "TOPLEFT", x + (i - 1) * (w + 6), y)
        local cut = 0.08 + (1 - h / w) * 0.42
        t:SetTexCoord(0.08, 0.92, cut, 1 - cut)
        if round and card.CreateMaskTexture then
            local m = card:CreateMaskTexture()
            m:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
            m:SetAllPoints(t)
            t:AddMaskTexture(m)
        end
        out[i] = t
    end
    return out
end

-- Returns the icons of the first spells in one of the game's Cooldown
-- Manager lists for the spec in use (0 main cooldowns, 1 utility, 2 buff
-- icons).
local function SpecIcons(list, count)
    local out, seen = {}, {}
    local cd = NS:Module("cooldowns")
    local ids = cd and cd.HUD and cd.HUD._CategorySet and cd.HUD._CategorySet(list) or {}
    for _, id in ipairs(ids) do
        local ok, info = pcall(C_CooldownViewer.GetCooldownViewerCooldownInfo, id)
        local spell = ok and type(info) == "table" and info.spellID
        local okT, tex = pcall(C_Spell.GetSpellTexture, spell or 0)
        if spell and okT and tex and not seen[tex] then
            seen[tex] = true
            out[#out + 1] = tex
            if #out >= count then break end
        end
    end
    return out
end

-- Puts icons on a card's icon textures; the game's question mark stands in
-- for any that are missing.
local function SetIcons(textures, icons)
    for i, t in ipairs(textures) do t:SetTexture(icons[i] or 134400) end
end

-- Opens the window that turns tools on or off.
function Window:OpenTools()
    if not self.toolsWindow then
        local rows = #NS.ModuleOrder
        local f = NS.AV.UI.FlatWindow("NyxStudioToolsWindow", 640, 78 + rows * 30, "Turn tools on or off")
        self.toolsWindow = f
        UI.At(UI.Text(f, "A tool you turn off stops loading after /reload. Nothing you made is deleted.", nil, UI.MUTED), f, 14, -42)
        self.hubRows = {}
        for i, m in ipairs(NS.ModuleOrder) do
            local y = -64 - (i - 1) * 30
            local check = UI.At(UI.Check(f, m.label,
                function() return NS:IsEnabled(m.key) end,
                function(state)
                    NS:SetEnabled(m.key, state)
                    NS.Print(m.label .. " will turn " .. (state and "on" or "off") .. " after /reload.")
                end), f, 14, y)
            local desc = UI.At(UI.Text(f, m.desc or "", nil, UI.MUTED, 440), f, 186, y - 2)
            desc:SetWordWrap(false)
            self.hubRows[m.key] = { desc = desc, check = check }
        end
        UI.CloseOnEscape("NyxStudioToolsWindow")
    end
    for _, row in pairs(self.hubRows) do row.check:Refresh() end
    self.toolsWindow:Show()
end

-- Returns names as one line, the first few of them.
local function Few(names)
    if #names <= 3 then return table.concat(names, ", ") end
    return ("%s, %s and %d more"):format(names[1], names[2], #names - 2)
end

-- Returns what is on this character's screen: { { key, label, text } },
-- one line per tool that shows something. What is turned off or set to
-- another spec is left out.
function Window:OnScreen()
    local out = {}
    local function Add(key, label, text) out[#out + 1] = { key = key, label = label, text = text } end
    local function Loaded(key) return WasLoadedOn(key) and NS:Module(key) or nil end
    local cb = Loaded("castbar")
    if cb and cb.db and cb.db.enabled then Add("castbar", "Cast Bar", "Shown") end
    local rs = NS:Module("resources")
    if rs and rs.db and type(rs.db.bars) == "table" then
        local bars, pips = {}, {}
        for id, cfg in pairs(rs.db.bars) do
            if type(cfg) == "table" and cfg.enabled ~= false and NS.AV.ShowWhenLoads(cfg) then
                local to = cfg.pipStudio and pips or bars
                to[#to + 1] = cfg.name or ("Bar " .. tostring(id))
            end
        end
        table.sort(bars); table.sort(pips)
        if #bars > 0 and Loaded("resources") then Add("resources", "Resource Bars", Few(bars)) end
        if #pips > 0 and Loaded("pips") then Add("pips", "Pip Studio", Few(pips)) end
    end
    local cd = Loaded("cooldowns")
    if cd and cd.Tracker and cd.db then
        local n = 0
        for _, id in ipairs(cd.Tracker.GetBarIds()) do
            local b = cd.Tracker.GetBar(id)
            if b and b.config and b.config.enabled ~= false and NS.AV.ShowWhenLoads(b.config) then n = n + 1 end
        end
        if n > 0 then Add("abilities", "Abilities", n == 1 and "1 tracker" or (n .. " trackers")) end
        local okB, cfg = pcall(cd.BuffBars.GetConfig)
        local made = 0
        if okB and type(cfg) == "table" and cfg.enabled then
            for id in pairs(cfg.bars or {}) do if cd.BuffBars.IsMade(id) then made = made + 1 end end
        end
        if made > 0 then Add("buffs", "Buffs", made == 1 and "1 buff bar" or (made .. " buff bars")) end
    end
    local th = Loaded("themes")
    local pieces = th and th.db and type(th.db.pieces) == "table" and #th.db.pieces or 0
    if pieces > 0 then Add("themes", "Themes", pieces == 1 and "1 piece" or (pieces .. " pieces")) end
    return out
end

-- Creates the Home page's contents.
function Window:BuildHub(page)
    UI.At(UI.Text(page, "What would you like to make?", "GameFontHighlightLarge"), page, 0, -4)
    UI.At(UI.Text(page, "Pick one to start. You can change everything later.", nil, UI.LABEL), page, 0, -28)
    local banner = page:CreateTexture(nil, "ARTWORK")
    banner:SetSize(BANNER_WIDTH, BANNER_HEIGHT)
    banner:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, 2)
    pcall(banner.SetTexture, banner, ArtPath("NyxStudio_banner"))
    banner:SetTexCoord(0, 1, 0, BANNER_TEX_BOTTOM)
    self.hubBanner = banner

    -- The cards.
    self.homeCards, self.homeArt = {}, {}
    local art = self.homeArt
    local function Go(key) return function() Window:SelectTab(key) end end
    local top = -56
    local hud = Card(page, 0, top, PAGE_WIDTH, HUD_CARD_H, "A whole HUD", "", Go("nyxhud"))
    hud.border = UI.SELECTED_BORDER
    UI.Flat(hud, { 0.05, 0.12, 0.13, 1 }, UI.SELECTED_BORDER)
    hud.title:ClearAllPoints(); hud.title:SetPoint("TOPLEFT", hud, "TOPLEFT", 268, -20)
    hud.text:ClearAllPoints(); hud.text:SetPoint("TOPLEFT", hud, "TOPLEFT", 268, -40)
    hud.text:SetWidth(600)
    art.hud = CardIcons(hud, 5, 14, -20, 44, 34)
    local setup = UI.Button(hud, 100, 26, "Set it up", true)
    setup:SetPoint("RIGHT", hud, "RIGHT", -16, 0)
    setup:SetScript("OnClick", function()
        Window:SelectTab("nyxhud")
        local cd = NS:Module("cooldowns")
        if WasLoadedOn("cooldowns") and cd and cd.HUD and cd.HUD.OpenGuide then cd.HUD.OpenGuide() end
    end)
    self.hudCard, self.hudSetup = hud, setup
    self.homeCards[1] = hud

    local defs = {
        { "castbar", "A cast bar", "Replaces the game's bar with your own." },
        { "resources", "A health or power bar", "Health, mana, energy, rage and more." },
        { "pips", "Class points as art", "Combo Points, Runes and more, as pips." },
        { "abilities", "A row of abilities", "Icons that glow when they are ready." },
        { "buffs", "Your buffs", "Show each buff as a bar or as an icon." },
        { "themes", "A picture or 3D model", "Crests, banners and glows, anywhere on screen." },
    }
    local cards = {}
    for i, d in ipairs(defs) do
        local col, row = (i - 1) % 3, math.floor((i - 1) / 3)
        local c = Card(page, col * (CARD_W + CARD_GAP), top - HUD_CARD_H - CARD_GAP - row * (CARD_H + CARD_GAP), CARD_W, CARD_H, d[2], d[3], Go(d[1]))
        cards[d[1]] = c
        self.homeCards[#self.homeCards + 1] = c
    end
    CardBar(cards.castbar, "Galaxies", 0.45, 0.5, 0.95)
    CardBar(cards.resources, "LivingFlame", 0.95, 0.55, 0.25)
    art.abilities = CardIcons(cards.abilities, 3, 14, -16, 44, 34)
    art.buffs = CardIcons(cards.buffs, 3, 14, -14, 38, 38, true)

    -- Pip art on two cards: a design for your class, and three others.
    local gallery = NS:Module("pips") and NS:Module("pips").Gallery
    local sets = NS:Module("resources") and NS:Module("resources").PipSets
    art.pips = {}
    if gallery and gallery.MakeArt and sets then
        local function Pip(card, i, key, off)
            local holder = CreateFrame("Frame", nil, card)
            holder:SetSize(40, 40)
            holder:SetPoint("TOPLEFT", card, "TOPLEFT", 14 + (i - 1) * 46, -14)
            local a = gallery.MakeArt(holder, 40, 0)
            pcall(gallery.Paint, a, sets[key], 0)
            if off then a.main:SetDesaturated(true); a.main:SetAlpha(0.35) else art.pips[#art.pips + 1] = a end
        end
        local class = type(UnitClass) == "function" and select(2, UnitClass("player")) or nil
        local okS, items = pcall(gallery.ItemsFor, "CLASS", nil, "", class)
        local mine = okS and items[1] and items[1].key or "OIL_JADELOTUS"
        for i = 1, 5 do Pip(cards.pips, i, mine, i > 3) end
        for i, key in ipairs({ "OIL_MOON_FULLMOON", "PAINT_DRUID_BLOOM", "PAINT_EVOKER_EGG" }) do Pip(cards.themes, i, key) end
        local clock, last = 0, -1
        page:SetScript("OnUpdate", function(_, elapsed)
            clock = clock + (elapsed or 0)
            local f = math.floor(clock * 12)
            if f == last or NS.AV.FillAnimsStill() then return end
            last = f
            for _, a in ipairs(art.pips) do pcall(gallery.Step, a, f) end
        end)
    end

    -- What is on screen now.
    local low = top - HUD_CARD_H - 2 * (CARD_H + CARD_GAP) - CARD_GAP - 6
    local half = math.floor((PAGE_WIDTH - 36) / 2)
    self.homeTitle = UI.Section(page, "On your screen now", 0, low, half)
    self.homeLines = {}
    for i = 1, 6 do
        local r = UI.At(CreateFrame("Button", nil, page), page, 0, low - 24 - (i - 1) * HOME_LINE_H)
        r:SetSize(half, HOME_LINE_H - 2)
        local wash = r:CreateTexture(nil, "BACKGROUND")
        UI.GradTex(wash, 0.16, 0.02)
        wash:SetAllPoints()
        wash:Hide()
        r.label = UI.Text(r, "", "GameFontHighlightSmall")
        r.label:SetPoint("LEFT", r, "LEFT", 8, 0)
        r.note = UI.Text(r, "", nil, UI.MUTED, half - 150, "RIGHT")
        r.note:SetPoint("RIGHT", r, "RIGHT", -8, 0)
        r.note:SetWordWrap(false)
        r:SetScript("OnEnter", function() wash:Show() end)
        r:SetScript("OnLeave", function() wash:Hide() end)
        r:SetScript("OnClick", function(self) if self.key then Window:SelectTab(self.key) end end)
        self.homeLines[i] = r
    end
    self.homeEmpty = UI.At(UI.Text(page, "Nothing yet. Pick a card above to make your first.", nil, UI.MUTED), page, 8, low - 30)

    -- Everything at once.
    local quick = UI.At(CreateFrame("Frame", nil, page), page, half + 36, low)
    quick:SetSize(half, 190)
    UI.Section(quick, "Everything at once", 0, 0, half)
    local test = UI.At(UI.Button(quick, 140, 24, "Show test values"), quick, 0, -26)
    test:SetScript("OnClick", function()
        NS:SetTestMode(not NS.testMode)
        Window:RefreshHub()
    end)
    self.testButton = test
    -- The Nyx animated fills move, or hold still on their first frame
    -- (Shared/Art.lua, AV.FillAnimsStill). Account-wide.
    UI.At(UI.Text(quick, "Paintings", nil, UI.LABEL), quick, 0, -66)
    local animate = UI.At(UI.Check(quick, "Let them move",
        function() return not NS.AV.FillAnimsStill() end,
        function(on) NS.AV.SetFillAnimsStill(not on) end), quick, 90, -63)
    UI.Tooltip(animate, "Let them move", "On: the Nyx animated paintings move. Off: each one holds still on its first frame, everywhere it is used.")
    self.animateCheck = animate
    UI.At(UI.Text(quick, "ElvUI", nil, UI.LABEL), quick, 0, -92)
    local elv = UI.At(UI.Check(quick, "Match its appearance",
        function() return NS:MatchElvUI() end,
        function(on) NS:SetMatchElvUI(on) end), quick, 90, -89)
    -- Its tooltip also shows while it is grayed out.
    pcall(elv.SetMotionScriptsWhileDisabled, elv, true)
    UI.Tooltip(elv, "Match ElvUI's appearance", "Gives the cast bar, resource bars and trackers ElvUI's style. Needs ElvUI turned on; without it this is grayed out and does nothing.")
    self.elvCheck = elv
    -- Shown only while ElvUI is not loaded.
    local elvNote = UI.Text(quick, "ElvUI is not turned on.", nil, UI.MUTED)
    elvNote:SetPoint("LEFT", elv.label, "RIGHT", 12, 0)
    self.elvNote = elvNote
    UI.At(UI.Text(quick, "Tools", nil, UI.LABEL), quick, 0, -120)
    local tools = UI.At(UI.Button(quick, 170, 24, "Turn tools on or off..."), quick, 90, -114)
    tools:SetScript("OnClick", function() Window:OpenTools() end)
    self.toolsButton = tools
    -- Developer mode only: empties the developer tables once they are
    -- written into the addon's files (asks first), and the Checklist.
    local clearDev = UI.At(UI.Button(quick, 150, 24, "Clear all dev edits..."), quick, 0, -146)
    clearDev:SetScript("OnClick", function() NS.AV.ConfirmClearDevChanges() end)
    local checklist = UI.At(UI.Button(quick, 100, 24, "Checklist"), quick, 158, -146)
    checklist:SetScript("OnClick", function() if NS.AV.Checklist then NS.AV.Checklist:Toggle() end end)
    local function DevButtons() clearDev:SetShown(NS.AV.DevMode()); checklist:SetShown(NS.AV.DevMode()) end
    DevButtons()
    NS.AV.OnDevModeChanged(DevButtons)
    self.clearDevButton, self.checklistButton = clearDev, checklist
    self.quickPanel = quick

    -- Footer, along the bottom of the page.
    local help = UI.At(UI.Text(page, "Questions, ideas or a bug? Leave a comment on the NyxStudio page on CurseForge.", nil, UI.MUTED), page, 0, -(PAGE_HEIGHT - 48))
    self.helpText = help
    local version = UI.At(UI.Text(page, UI.Grad("NyxStudio v" .. tostring(NS.Version))), page, 0, -(PAGE_HEIGHT - 30))
    self.versionText = version
    local updated = UI.At(UI.Text(page, "", nil, UI.MUTED), page, 0, -(PAGE_HEIGHT - 14))
    self.updatedText = updated

    -- Dev Tools (NyxBuilds) is the author's own tool: a release build
    -- (NS.RELEASE) has no Dev Tools button.
    local dev
    if not NS.RELEASE then
        dev = UI.Button(page, 100, 22, "Dev Tools")
        dev:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", 0, 0)
        dev:SetScript("OnClick", function() NS.OpenBuilds() end)
        FooterTip(dev, "Dev Tools", function()
            if NS.IsBuildsLoaded() then return "Opens NyxBuilds, the window layout builder." end
            return "NyxBuilds isn't loaded on this character, so there is nothing to open.", true
        end)
        self.devToolsButton = dev
    end

    local nyx = UI.Button(page, 100, 22, "NyxNexus")
    if dev then
        nyx:SetPoint("RIGHT", dev, "LEFT", -8, 0)
    else
        nyx:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", 0, 0)
    end
    nyx:SetScript("OnClick", function() Window.OpenNyxHub() end)
    FooterTip(nyx, "NyxNexus", function() return "Opens NyxNexus (/nyx), which leads to NyxStudio and NyxKnacks." end)
    self.nyxHubButton = nyx

    local tour = UI.At(UI.Button(self.quickPanel, 130, 24, "Take the tour"), self.quickPanel, 148, -26)
    tour:SetScript("OnClick", function() if NyxGuide and NyxGuide.StartTour then NyxGuide:StartTour() end end)
    FooterTip(tour, "Take the tour", function() return "Shows where everything is in NyxStudio (and NyxKnacks, if you have it), step by step. Also /nyx tour." end)
    self.tourButton = tour

    -- The CurseForge page, in a box to copy (requested December 18, 2026:
    -- the footer links to CurseForge only; no donation links).
    local cf = UI.Button(page, 100, 22, "CurseForge")
    cf:SetPoint("RIGHT", nyx, "LEFT", -8, 0)
    cf:SetScript("OnClick", function()
        local AV = NS.AV
        if AV and AV.UI and AV.UI.OpenCopy then
            AV.UI.OpenCopy("NyxStudio on CurseForge", Window.LINKS[1].url,
                "Press Ctrl+C to copy the address, then paste it in your web browser. Comments, ideas and bug reports are welcome there.")
        end
    end)
    FooterTip(cf, "CurseForge", function() return "Shows the address of NyxStudio's CurseForge page to copy: updates, comments and bug reports." end)
    self.curseForgeButton = cf
end

-- Redraws what depends on the character: the spell icons, the Nyx HUD
-- card's words and the list of what is on screen.
function Window:RefreshHome()
    local art = self.homeArt
    local main, buffs = SpecIcons(0, 8), SpecIcons(2, 3)
    SetIcons(art.hud, main)
    SetIcons(art.abilities, { main[6] or main[1], main[7] or main[2], main[8] or main[3] })
    SetIcons(art.buffs, buffs)
    local cd = NS:Module("cooldowns")
    local spec
    if cd and cd.HUD and cd.HUD.CurrentSpec then spec = select(2, cd.HUD.CurrentSpec()) end
    self.hudCard.text:SetText(("Your cooldowns, defensives and buffs, laid out for %s. Three short pages."):format(spec or "your spec"))
    local list = self:OnScreen()
    for i, r in ipairs(self.homeLines) do
        local e = list[i]
        r:SetShown(e ~= nil)
        r.key = e and e.key
        if e then r.label:SetText(e.label); r.note:SetText(e.text) end
    end
    self.homeEmpty:SetShown(#list == 0)
end

-- Redraws the Home page: its cards, lists, checkboxes and the last-updated
-- line. Runs every time Home is shown.
function Window:RefreshHub()
    if self.homeLines then self:RefreshHome() end
    if self.hubRows then
        for _, row in pairs(self.hubRows) do row.check:Refresh() end
    end
    if self.elvCheck then
        self.elvCheck:Refresh()
        if NS.IsElvUILoaded() then self.elvCheck:Enable() else self.elvCheck:Disable() end
        if self.elvNote then self.elvNote:SetShown(not NS.IsElvUILoaded()) end
    end
    if self.testButton then
        self.testButton:SetText(NS.testMode and "Hide test values" or "Show test values")
    end
    if self.devToolsButton then
        if NS.IsBuildsLoaded() then self.devToolsButton:Enable() else self.devToolsButton:Disable() end
    end
    if self.nyxHubButton then
        if Window.GetNyxHub() then self.nyxHubButton:Enable() else self.nyxHubButton:Disable() end
    end
    if self.updatedText then
        self.updatedText:SetText(LastUpdatedLine())
    end
end

--------------------------------------------------------------------------
-- Open, close, toggle
-- NS:OpenTab and NS:ToggleWindow (Core.lua) call these.
--------------------------------------------------------------------------

-- Shows the window on the given tab, or on the Home tab when key is nil or not
-- a known tab.
function Window:Open(key)
    if not self.frame then self:Build() end
    self.frame:Show()
    -- Opening a tab (a right-click on a Move mode plate, say) brings a
    -- minimized window back to full size.
    if self.minimized then
        self:SetMinimized(false)
        self.minimizedForMove = nil
    end
    self:SelectTab(key or "hub")
end

-- Frame strata from the back to the front.
Window.STRATA_ORDER = { "BACKGROUND", "LOW", "MEDIUM", "HIGH", "DIALOG", "FULLSCREEN", "FULLSCREEN_DIALOG", "TOOLTIP" }

-- Moves the window one strata behind another window (a game window the
-- window would cover, such as the Cooldown Settings), and puts it back
-- once that window closes. Only the NyxStudio window changes; the other
-- window is left as the game made it.
function Window:SendBehind(other)
    if not (self.frame and other and other.GetFrameStrata) then return false end
    local index = {}
    for i, name in ipairs(self.STRATA_ORDER) do index[name] = i end
    local ok, theirs = pcall(other.GetFrameStrata, other)
    local them = ok and index[theirs] or nil
    if not them then return false end
    if not self.normalStrata then self.normalStrata = self.frame:GetFrameStrata() end
    local mine = index[self.frame:GetFrameStrata()] or 5
    if mine >= them then
        self.frame:SetFrameStrata(self.STRATA_ORDER[math.max(1, them - 1)])
    end
    self.behind = other
    if not self.hookedBehind then self.hookedBehind = {} end
    if not self.hookedBehind[other] then
        self.hookedBehind[other] = true
        other:HookScript("OnHide", function()
            if Window.behind == other then Window:ComeForward() end
        end)
    end
    return true
end

-- Puts the window back in its own strata after Window:SendBehind.
function Window:ComeForward()
    self.behind = nil
    if self.frame and self.normalStrata then
        self.frame:SetFrameStrata(self.normalStrata)
        self.frame:Raise()
    end
    self.normalStrata = nil
end

-- Hides the window if it exists.
function Window:Hide()
    if self.frame then self.frame:Hide() end
end

-- Hides the window when it is shown; otherwise shows it on the tab shown
-- last, or on the Home tab.
function Window:Toggle()
    if self.frame and self.frame:IsShown() then
        self:Hide()
    else
        self:Open(NS:GetDB().lastTab)
    end
end

--------------------------------------------------------------------------
-- Move mode panel
-- The panel is Shared/ObjectsPane.lua's. Turning Move mode on with the
-- window open minimizes the window, as ElvUI steps its window aside; Done
-- opens it full size again when Move mode minimized it.
--------------------------------------------------------------------------

-- Shows the panel in Move mode, minimizes the window when Move mode
-- starts with it open, and opens it again when Move mode ends.
function Window:OnMoveMode(on)
    if on then
        if NS.AV and NS.AV.ObjectsPane then NS.AV.ObjectsPane.Update() end
        if self.frame and self.frame:IsShown() and not self.minimized then
            self:SetMinimized(true)
            self.minimizedForMove = true
        end
    else
        if NS.AV and NS.AV.ObjectsPane then NS.AV.ObjectsPane.Update() end
        if self.minimizedForMove and self.minimized and self.frame and self.frame:IsShown() then
            self:SetMinimized(false)
        end
        self.minimizedForMove = nil
    end
end

NS:OnMoveModeChanged(function(on) Window:OnMoveMode(on) end)
