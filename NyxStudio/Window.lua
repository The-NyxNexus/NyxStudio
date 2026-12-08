-- NyxStudio/Window.lua
-- Last updated: December 6, 2026 5:51pm Pacific
--
-- The NyxStudio main window: a column of tab buttons on the left (Home
-- first, then one per tool), the grid and Move mode at the foot of that
-- column, and the selected tab's page on the right. The Home tab turns tools on or
-- off, opens their tabs, and holds the everything-at-once buttons. The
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
local NAV_WIDTH, NAV_BUTTON_HEIGHT, NAV_GAP = 176, 26, 4
-- The Move mode box is at least this tall: its check box and four lines of
-- note, the most the game's font wraps it to.
local MOVE_PANEL_MIN_H = 92
-- The grid box above it: a check box and the size menu.
local GRID_PANEL_H = 38
local GRID_SIZE_MENU_W = 92
local PAGE_X, PAGE_WIDTH = 200, 1038
local PAGE_HEIGHT = WINDOW_HEIGHT - 42 - 10
-- The Home page banner spans the page. The art is 3336 by 536 and fills the
-- top 165 rows of a 1024 by 256 texture.
local BANNER_WIDTH = PAGE_WIDTH
local BANNER_HEIGHT = math.floor(PAGE_WIDTH * 536 / 3336 + 0.5)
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
    local steps = {
        { title = "NyxStudio", open = open("hub"),
          text = "NyxStudio styles your interface. Each tool has its own tab on the left. Open this window any time with /studio, or /nyx for NyxNexus.",
          target = function() return NavButtons({ "hub", "themes", "castbar", "resources", "pips", "cooldowns", "textureviewer", "modelviewer" }) end },
        { title = "Home", open = open("hub"),
          text = "Turn any tool on or off here. A tool you turn off stops loading after /reload.",
          target = function()
              local out = {}
              for _, row in pairs(Window.hubRows or {}) do out[#out + 1] = row.button; out[#out + 1] = row.check end
              return out
          end },
        { title = "Cast Bar", tool = "castbar", open = open("castbar"),
          text = "Your cast bar, shown live here as you change it. Preview a cast (top right) shows it filling.",
          target = function() local t = tab("castbar"); return t and t.preview and t.preview.panel end },
        { title = "Choose an appearance or preset", tool = "castbar", open = open("castbar"),
          text = "Appearance chooses what you are changing: Default is shared by all your characters, or a spec can have its own. Load a preset... starts you off with a ready-made design, and Import... and Export... share appearances as text.",
          target = function() local t = tab("castbar"); return t and { t.appearancePick, t.copyFrom, t.importButton, t.exportButton } end },
        { title = "One layout for every tool", tool = "castbar", open = open("castbar"),
          text = "Every tool lists its settings in the same order: Size & Position, Colors, Icon & Ring, Text & Spark, Frame & Fill, 3D Model and Visibility, then anything of its own.",
          target = function() local t = tab("castbar"); return t and t.subTabs end },
        { title = "Changes show at once", tool = "castbar", open = open("castbar"),
          text = "Every change shows on screen right away. Undo changes goes back to your last Save, and Save as New Preset keeps your design to use again.",
          target = function() local t = tab("castbar"); return t and t.applyBar end },
        { title = "Applies to", tool = "castbar", open = open("castbar"),
          text = "This says who a tool's settings are for: all your characters, this character, or one spec.",
          target = function() local t = tab("castbar"); return t and t.appliesTo end },
        { title = "Resource Bars", tool = "resources", open = open("resources"),
          text = "Health, power and class resource bars with painted frames, fills, backings and 3D models. Click + New to make a bar, or Add a bar set... for a ready-made group.",
          target = function() local t = tab("resources"); return t and t.newBtn end },
        { title = "Pip Studio", tool = "pips", open = open("pips"),
          text = "Your class points, such as Combo Points, Holy Power and Runes, as icon pips in any shape, with painted animated art. Guided setup walks you through making them.",
          target = function() local t = tab("pips"); return t and t.guideBtn end },
        { title = "Buffs & Cooldowns", tool = "cooldowns", open = open("cooldowns"),
          text = "Save Cooldown Manager layouts per spec, make tracker bars that light up your abilities, and style the game's buff bars.",
          target = function() local t = tab("cooldowns"); return t and t.widgets and t.widgets.subTabs end },
        { title = "Themes", tool = "themes", open = open("themes"),
          text = "Place art or a 3D model anywhere on screen, such as a crest by your player frame or a glow behind your action bars. Click + New to place one; put pieces in a group to move them as one.",
          target = function() local t = tab("themes"); return t and t.newButton end },
        { title = "Texture Viewer and Model Viewer", open = open("hub"),
          text = "Browse the game's art and 3D effects, save favorites, and send one straight to a tool.",
          target = function() return NavButtons({ "textureviewer", "modelviewer" }) end },
        { title = "Move mode", open = open("hub"),
          text = "Tick Move mode to drag anything NyxStudio shows. Grid, just above it, draws lines to help you line things up.",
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

-- Returns the tab list in display order: Home, then each tool.
function Window:TabList()
    local list = { { key = "hub", label = "Home" } }
    for _, m in ipairs(NS.ModuleOrder) do
        list[#list + 1] = { key = m.key, label = m.label }
    end
    return list
end

-- Returns true when key names a tab in the tab list.
function Window:IsValidTab(key)
    if type(key) ~= "string" then return false end
    for _, tab in ipairs(self:TabList()) do
        if tab.key == key then return true end
    end
    return false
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
        return "Folds the window down to its title strip so you can see the screen behind it. Move mode, the grid and test values keep going. A double click on the title does the same."
    end)
    self.minButton = minBtn

    local line = frame:CreateTexture(nil, "ARTWORK")
    UI.GradTex(line, 0.8, 0.8)
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -TITLE_HEIGHT)
    line:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -TITLE_HEIGHT)

    -- Tab column: one flat button per tab, top to bottom.
    self.navButtons = {}
    local y = -(TITLE_HEIGHT + 10)
    for _, tab in ipairs(self:TabList()) do
        local btn = UI.Button(frame, NAV_WIDTH, NAV_BUTTON_HEIGHT, tab.label)
        btn:SetPoint("TOPLEFT", frame, "TOPLEFT", 8, y)
        btn:SetScript("OnClick", function() Window:SelectTab(tab.key) end)
        self.navButtons[tab.key] = btn
        y = y - (NAV_BUTTON_HEIGHT + NAV_GAP)
    end

    -- Move mode, at the foot of the tab column, on every tab.
    local movePanel = UI.Panel(frame, NAV_WIDTH, MOVE_PANEL_MIN_H)
    movePanel:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 8, 10)
    local move = UI.At(UI.Check(movePanel, "Move mode",
        function() return NS.moveMode end,
        function(on) NS:SetMoveMode(on) end), movePanel, 10, -10)
    local moveNote = UI.At(UI.Text(movePanel, "Everything you can move gets a green border and the move cursor. Ends when this window closes.", nil, UI.MUTED, NAV_WIDTH - 20), movePanel, 10, -32)
    -- The game's font can wrap the note onto more lines than planned, and
    -- it measures text only once the window is drawn, so the panel is
    -- sized for four lines and measured again each time the window shows.
    local function FitMovePanel()
        local noteH = moveNote.GetStringHeight and moveNote:GetStringHeight() or 0
        movePanel:SetHeight(math.max(MOVE_PANEL_MIN_H, 32 + math.ceil(noteH) + 10))
    end
    FitMovePanel()
    frame:HookScript("OnShow", FitMovePanel)
    self.movePanel, self.moveNote = movePanel, moveNote
    self.moveCheck = move
    NS:OnMoveModeChanged(function() move:Refresh() end)

    -- The grid, above Move mode, on every tab: on or off, and its size.
    local gridPanel = UI.Panel(frame, NAV_WIDTH, GRID_PANEL_H)
    gridPanel:SetPoint("BOTTOMLEFT", movePanel, "TOPLEFT", 0, 6)
    local grid = UI.At(UI.Check(gridPanel, "Grid",
        function() return NS:IsGridOn() end,
        function(on) NS:SetGridOn(on) end), gridPanel, 10, -10)
    UI.Tooltip(grid, "Grid", "Shows a grid over the whole screen, in teal, violet and lavender, to line things up. Its middle lines cross at the center of the screen. It shows only while this window is open.")
    local sizes = {}
    for _, key in ipairs(NS.GRID_ORDER) do sizes[#sizes + 1] = { value = key, text = NS.GRID_NAMES[key] } end
    local gridSize = UI.At(UI.Dropdown(gridPanel, GRID_SIZE_MENU_W, sizes,
        function() return NS:GridSize() end,
        function(size) NS:SetGridSize(size) end), gridPanel, NAV_WIDTH - 10 - GRID_SIZE_MENU_W, -8)
    UI.Tooltip(gridSize, "Grid size", "How far apart the grid's lines are: Small 16, Medium 32 or Large 64 pixels.")
    self.gridPanel, self.gridCheck, self.gridSize = gridPanel, grid, gridSize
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

-- Shows the given tab ("hub" when key is not a known tab; "viewer" opens
-- the viewer used last, see NS:ResolveTab), highlights its
-- button and saves it as NyxStudioDB.lastTab. A tool tab whose tool was off
-- at load shows a note; otherwise the tool's build function runs once and
-- its onShow function every time.
function Window:SelectTab(key)
    if not self.frame then self:Build() end
    key = NS:ResolveTab(key)
    if not self:IsValidTab(key) then key = "hub" end
    UI.CloseMenu()
    local previous = self.current
    if previous and previous ~= key then
        local def = NS.tabs[previous]
        if def and type(def.onHide) == "function" then
            local ok, err = pcall(def.onHide, self.pages[previous])
            if not ok then ReportError(err) end
        end
    end
    self.current = key
    NS:GetDB().lastTab = key

    for k, btn in pairs(self.navButtons) do btn:SetSelected(k == key) end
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

    local label = NS.LabelFor(key)
    if not WasLoadedOn(key) then
        if NS:IsEnabled(key) then
            self:ShowNotice(key, label, label .. " turns on after /reload.")
        else
            self:ShowNotice(key, label, label .. " is turned off. Turn it on from the Home tab, then type /reload.")
        end
        return
    end

    local def = NS.tabs[key]
    if type(def) ~= "table" or type(def.build) ~= "function" then
        self:ShowNotice(key, label, "Not available.")
        return
    end

    local page = self:GetPage(key)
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
-- Home tab
-- The NyxStudio banner; one row per tool (a button that opens its tab,
-- its description and an On checkbox); the everything-at-once panel; and
-- a footer with the version, the last-updated time, NyxNexus and Dev
-- Tools.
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

-- Creates the Home page's contents.
function Window:BuildHub(page)
    local banner = page:CreateTexture(nil, "ARTWORK")
    banner:SetSize(BANNER_WIDTH, BANNER_HEIGHT)
    banner:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0)
    pcall(banner.SetTexture, banner, ArtPath("NyxStudio_banner"))
    banner:SetTexCoord(0, 1, 0, BANNER_TEX_BOTTOM)
    self.hubBanner = banner

    -- One row per tool.
    local rows = #NS.ModuleOrder
    local list = UI.Panel(page, PAGE_WIDTH, 12 + rows * 36 + 2)
    UI.At(list, page, 0, -(BANNER_HEIGHT + 10))
    self.hubRows = {}
    for i, m in ipairs(NS.ModuleOrder) do
        local y = -12 - (i - 1) * 36
        local btn = UI.At(UI.Button(list, 160, 26, UI.Grad(m.label)), list, 12, y)
        btn:SetScript("OnClick", function() Window:SelectTab(m.key) end)
        local desc = UI.At(UI.Text(list, m.desc or "", nil, nil, 480), list, 186, y - 8)
        local check = UI.At(UI.Check(list, "On",
            function() return NS:IsEnabled(m.key) end,
            function(state)
                NS:SetEnabled(m.key, state)
                NS.Print(m.label .. " will turn " .. (state and "on" or "off") .. " after /reload.")
            end), list, PAGE_WIDTH - 60, y - 5)
        self.hubRows[m.key] = { button = btn, desc = desc, check = check }
    end

    -- Everything at once.
    local quick = UI.Panel(page, PAGE_WIDTH, 112)
    quick:SetPoint("TOPLEFT", list, "BOTTOMLEFT", 0, -14)
    UI.Section(quick, "Everything at once", 12, -10, PAGE_WIDTH - 24)
    local test = UI.At(UI.Button(quick, 150, 24, "Show test values"), quick, 12, -36)
    test:SetScript("OnClick", function()
        NS:SetTestMode(not NS.testMode)
        Window:RefreshHub()
    end)
    self.testButton = test
    -- Developer mode only: empties the developer tables once they are
    -- written into the addon's files (asks first).
    local clearDev = UI.At(UI.Button(quick, 190, 24, "Clear all dev edits..."), quick, 486, -36)
    clearDev:SetScript("OnClick", function() NS.AV.ConfirmClearDevChanges() end)
    clearDev:SetShown(NS.AV.DevMode())
    NS.AV.OnDevModeChanged(function() clearDev:SetShown(NS.AV.DevMode()) end)
    self.clearDevButton = clearDev
    -- Developer mode only: the Checklist of in-game tests and to do items.
    local checklist = UI.At(UI.Button(quick, 190, 24, "Checklist"), quick, 486, -70)
    checklist:SetScript("OnClick", function() if NS.AV.Checklist then NS.AV.Checklist:Toggle() end end)
    checklist:SetShown(NS.AV.DevMode())
    NS.AV.OnDevModeChanged(function() checklist:SetShown(NS.AV.DevMode()) end)
    self.checklistButton = checklist
    local elv = UI.At(UI.Check(quick, "Match ElvUI appearance (cast bar, resource bars, tracker)",
        function() return NS:MatchElvUI() end,
        function(on) NS:SetMatchElvUI(on) end), quick, 12, -74)
    -- Its tooltip also shows while it is grayed out.
    pcall(elv.SetMotionScriptsWhileDisabled, elv, true)
    UI.Tooltip(elv, "Match ElvUI appearance", "Gives the cast bar, resource bars and tracker bars ElvUI's style. Needs ElvUI turned on; without it this is grayed out and does nothing.")
    self.elvCheck = elv
    -- Shown only while ElvUI is not loaded.
    local elvNote = UI.Text(quick, "ElvUI is not turned on, so this can't be used.", nil, UI.MUTED)
    elvNote:SetPoint("TOPLEFT", elv, "BOTTOMLEFT", 22, -2)
    self.elvNote = elvNote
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

    local tour = UI.Button(page, 110, 22, "Take the tour")
    tour:SetPoint("RIGHT", nyx, "LEFT", -8, 0)
    tour:SetScript("OnClick", function() if NyxGuide and NyxGuide.StartTour then NyxGuide:StartTour() end end)
    FooterTip(tour, "Take the tour", function() return "Shows where everything is in NyxStudio (and NyxKnacks, if you have it), step by step. Also /nyx tour." end)
    self.tourButton = tour
end

-- Redraws the Home tab checkboxes, buttons and the last-updated line. Runs
-- every time the Home tab is shown.
function Window:RefreshHub()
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
-- While Move mode is on, a small panel near the top of the screen says
-- so and holds Done (which ends Move mode), the grid for Move mode, and
-- the options tools add (NS:AddMoveOption). Turning Move mode on with the
-- window open minimizes the window, as ElvUI steps its window aside; Done
-- opens it full size again when Move mode minimized it. The panel can be
-- dragged by its title.
--------------------------------------------------------------------------

local MOVE_PANEL_W = 300

-- Builds the panel. Returns it, hidden.
function Window:BuildMovePanel()
    local p = CreateFrame("Frame", "NyxStudioMovePanel", UIParent, "BackdropTemplate")
    p:SetWidth(MOVE_PANEL_W)
    p:SetPoint("TOP", UIParent, "TOP", 0, -120)
    UI.Toplevel(p)
    p:SetClampedToScreen(true)
    p:SetMovable(true)
    p:RegisterForDrag("LeftButton")
    p:SetScript("OnDragStart", p.StartMoving)
    p:SetScript("OnDragStop", p.StopMovingOrSizing)
    UI.StyleWindow(p)
    UI.At(UI.Text(p, UI.Grad("Move mode"), "GameFontNormal"), p, 12, -10)
    UI.At(UI.Text(p, "Drag anything in a teal box to move it. Left-click a box to nudge it; right-click opens its settings; Shift + right-click hides the box; Ctrl + right-click resets its place. Drag this panel by its title.", nil, UI.LABEL, MOVE_PANEL_W - 24), p, 12, -30)
    local y = -96
    p.checks = {}
    local grid = UI.At(UI.Check(p, "Grid",
        function() return NS:IsMoveGridOn() end,
        function(on) NS:SetMoveGridOn(on) end), p, 12, y)
    UI.Tooltip(grid, "Grid", "Shows the grid while Move mode is on. Its size is the Grid size in the NyxStudio window.")
    table.insert(p.checks, grid)
    local sizes = {}
    for _, key in ipairs(NS.GRID_ORDER) do sizes[#sizes + 1] = { value = key, text = NS.GRID_NAMES[key] } end
    p.gridSize = UI.At(UI.Dropdown(p, GRID_SIZE_MENU_W, sizes,
        function() return NS:GridSize() end,
        function(size) NS:SetGridSize(size) end), p, MOVE_PANEL_W - 12 - GRID_SIZE_MENU_W, y + 2)
    for _, opt in ipairs(NS.moveOptions) do
        y = y - 24
        local c = UI.At(UI.Check(p, opt.label, opt.get, opt.set), p, 12, y)
        if opt.tip then UI.Tooltip(c, opt.label, opt.tip) end
        table.insert(p.checks, c)
    end
    y = y - 32
    local done = UI.Button(p, 100, 22, "Done")
    done:SetPoint("TOPRIGHT", p, "TOPRIGHT", -12, y)
    done:SetScript("OnClick", function() NS:SetMoveMode(false) end)
    UI.Tooltip(done, "Done", "Ends Move mode. Everything stays where you put it.")
    p.done = done
    p:SetHeight(-y + 22 + 12)
    p:Hide()
    self.moveModePanel = p
    return p
end

-- Shows the panel in Move mode, minimizes the window when Move mode
-- starts with it open, and opens it again when Move mode ends.
function Window:OnMoveMode(on)
    if on then
        local p = self.moveModePanel or self:BuildMovePanel()
        for _, c in ipairs(p.checks) do c:Refresh() end
        p.gridSize:Refresh()
        p:Show()
        if self.frame and self.frame:IsShown() and not self.minimized then
            self:SetMinimized(true)
            self.minimizedForMove = true
        end
    else
        if self.moveModePanel then self.moveModePanel:Hide() end
        if self.minimizedForMove and self.minimized and self.frame and self.frame:IsShown() then
            self:SetMinimized(false)
        end
        self.minimizedForMove = nil
    end
end

NS:OnMoveModeChanged(function(on) Window:OnMoveMode(on) end)
