-- NyxStudio/Shared/StopMotionView.lua
-- Last updated: October 11, 2026 11:56pm Pacific
--
-- The stop motion view, AV.NewStopMotionView(parent): the game's own stop
-- motions in a searchable list with categories (the player's favorites
-- show under their own categories), a live preview that plays the chosen
-- one with the game's settings at the true shape of one frame, and
-- controls: Loop or Play once, the pause between loops, the speed in
-- plain words, Replay, and saving to favorites. The Texture Viewer hosts
-- it in its Stop Motion sub-tab. StopMotion.lua holds the data, cutting
-- and playing.

local ADDON_NAME, NS = ...
NS.AV = NS.AV or {}
local AV = NS.AV
local UI = NS.UI

local LIST_W = 250
local GAP = 12
local CONTROLS_H = 128
local TEXT_TOP, TEXT_BOTTOM = 26, 44
local DEFAULT_W, DEFAULT_H = 788, 518

AV.StopMotionPlayChoices = {
    { value = true, text = "Loop" },
    { value = false, text = "Play once" },
}

-- Returns "2 seconds" style text for a duration.
local function Seconds(s)
    local text = string.format("%.2f", s):gsub("0+$", ""):gsub("%.$", "")
    return text .. (text == "1" and " second" or " seconds")
end

-- Returns "856 x 34" for the size of one frame of entry.
local function FrameSizeText(entry)
    local w, h = AV.StopMotionFrameSize(entry)
    return string.format("%d x %d", math.floor(w + 0.5), math.floor(h + 0.5))
end

local View = {}
View.__index = View
AV.StopMotionView = View

-- Builds a view into parent (anchored to all of parent's edges) and
-- returns it. See _Docs/agent_notes/stop_motion_api.md for the methods.
function AV.NewStopMotionView(parent)
    local view = setmetatable({}, View)
    view:Build(parent)
    return view
end

-- Builds the list, the preview and the controls.
function View:Build(parent)
    local view = self
    local W = (parent.GetWidth and parent:GetWidth() or 0)
    local H = (parent.GetHeight and parent:GetHeight() or 0)
    if W < 400 then W = DEFAULT_W end
    if H < 300 then H = DEFAULT_H end
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetAllPoints(parent)
    self.frame = frame
    self.settings = { loop = true, pause = 0, speed = 1 }

    -- The list.
    self.list = AV.BuildCatalogueList(frame, {
        width = LIST_W, height = H, list = AV.StopMotionPresets, valueField = "value",
        onPick = function(entry) view:Show(entry) end,
    })
    UI.At(self.list.frame, frame, 0, 0)

    -- The stage: preview over the controls.
    local stage = CreateFrame("Frame", nil, frame)
    stage:SetPoint("TOPLEFT", frame, "TOPLEFT", LIST_W + GAP, 0)
    stage:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
    self.stage = stage
    local stageW = W - LIST_W - GAP

    local controls = UI.Panel(stage, stageW, CONTROLS_H)
    controls:SetPoint("BOTTOMLEFT", stage, "BOTTOMLEFT", 0, 0)
    controls:SetPoint("BOTTOMRIGHT", stage, "BOTTOMRIGHT", 0, 0)
    self.controls = controls

    local preview = CreateFrame("Frame", nil, stage, "BackdropTemplate")
    UI.Flat(preview, { 0.3, 0.3, 0.32, 1 }, UI.PANEL_BORDER)
    preview:SetPoint("TOPLEFT", stage, "TOPLEFT", 0, 0)
    preview:SetPoint("BOTTOMRIGHT", controls, "TOPRIGHT", 0, 8)
    self.preview = preview
    self.previewW, self.previewH = stageW, H - CONTROLS_H - 8
    local tex = preview:CreateTexture(nil, "ARTWORK")
    tex:SetPoint("CENTER", preview, "CENTER", 0, (TEXT_BOTTOM - TEXT_TOP) / 2)
    tex:SetSize(64, 64)
    self.texture = tex
    preview:SetScript("OnSizeChanged", function(_, w, h)
        view.previewW, view.previewH = w, h
        view:Layout()
    end)
    preview:SetScript("OnHide", function() view:Stop() end)

    local textW = stageW - 20
    -- The name of the shown stop motion along the top; prompts flash
    -- there for a few seconds.
    self.title = UI.At(UI.Text(preview, "", "GameFontNormal", UI.GOLD, textW), preview, 10, -8)
    self.title:SetWordWrap(false)
    self.title.normalColor = UI.GOLD
    self.caption = preview:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    self.caption:SetPoint("BOTTOMLEFT", preview, "BOTTOMLEFT", 10, 24)
    self.caption:SetWidth(textW)
    self.caption:SetJustifyH("LEFT")
    self.caption:SetWordWrap(false)
    self.where = preview:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    self.where:SetPoint("BOTTOMLEFT", preview, "BOTTOMLEFT", 10, 8)
    self.where:SetWidth(textW)
    self.where:SetJustifyH("LEFT")
    self.where:SetWordWrap(false)
    self.where:SetTextColor(unpack(UI.MUTED))

    -- Row 1: Loop or Play once, and the pause between loops.
    local playsLabel = UI.At(UI.Text(controls, "Plays", nil, UI.LABEL), controls, 10, -14)
    self.playChoice = AV.UI.Choice(controls, AV.StopMotionPlayChoices, 84, true)
    self.playChoice.frame:SetPoint("LEFT", playsLabel, "LEFT", 48, 0)
    self.playChoice.onChange = function(v)
        view.settings.loop = v and true or false
        view:Play()
    end
    local pauseLabel = UI.Text(controls, "Pause", nil, UI.LABEL)
    pauseLabel:SetPoint("LEFT", self.playChoice.frame, "RIGHT", 18, 0)
    self.pauseMenu = UI.Dropdown(controls, 120, function() return view:PauseChoices() end,
        function() return view.settings.pause end,
        function(v)
            view.settings.pause = v
            view:Play()
        end)
    self.pauseMenu:SetPoint("LEFT", pauseLabel, "LEFT", 44, 0)
    UI.Tooltip(self.pauseMenu, "Pause between loops", "How long the last frame stays before the next loop starts.")

    -- Row 2: speed and Replay.
    local speedLabel = UI.At(UI.Text(controls, "Speed", nil, UI.LABEL), controls, 10, -44)
    self.speedMenu = UI.Dropdown(controls, 167, AV.StopMotionSpeeds,
        function() return view.settings.speed end,
        function(v)
            view.settings.speed = v
            view:Play()
        end)
    self.speedMenu:SetPoint("LEFT", speedLabel, "LEFT", 48, 0)
    self.replayButton = UI.Button(controls, 80, 20, "Replay")
    self.replayButton:SetPoint("LEFT", self.speedMenu, "RIGHT", 18, 0)
    self.replayButton:SetScript("OnClick", function() view:Play() end)

    -- Row 3: name, category and Save to favorites. A name must be typed.
    self.saveRow = UI.At(AV.UI.FavoriteSaveRow(controls, {
        onSave = function(name, category) view:SaveFavorite(name, category) end,
        onNeedName = function(text) AV.UI.FlashText(view.title, text, UI.LABEL) end,
    }), controls, 10, -74)
    self.nameBox = self.saveRow.nameBox

    -- Row 4: where the list comes from.
    self.note = UI.At(UI.Text(controls, "The game's own stop motions, with the settings from Blizzard's interface files.",
        nil, UI.MUTED, stageW - 20), controls, 10, -104)
end

-- Returns the pause menu's choices: the usual ones plus the game's own
-- pause for the shown stop motion.
function View:PauseChoices()
    local values, seen = {}, {}
    local function add(v)
        v = tonumber(v) or 0
        if not seen[v] then
            seen[v] = true
            values[#values + 1] = v
        end
    end
    for _, v in ipairs(AV.StopMotionPauses) do add(v) end
    if self.entry then add(self.entry.pause) end
    add(self.settings.pause)
    table.sort(values)
    local out = {}
    for _, v in ipairs(values) do out[#out + 1] = { value = v, text = AV.StopMotionPauseText(v) } end
    return out
end

-- Selects and plays a stop motion: an entry (a favorite keeps its own
-- play choices) or an atlas name. Returns false for an atlas that is not
-- one of the game's.
function View:Show(entryOrAtlas)
    local entry = entryOrAtlas
    if type(entry) ~= "table" then entry = AV.FindStopMotion(entryOrAtlas) end
    if not entry then return false end
    self.entry = entry
    self.started = true
    local s = AV.StopMotionSettings(entry, entry.favorite and entry or nil)
    -- The game's pause stays chosen while Play once is on, ready for Loop.
    self.settings = { loop = s.loop, pause = tonumber(entry.pause) or 0, speed = s.speed }
    self.playChoice:SetValue(self.settings.loop)
    if self.list.selected ~= entry then self.list:SetSelected(entry) end
    self.saveRow:RefreshCategories()
    self.saveRow:SetSuggestion(entry.name)
    self:Play()
    return true
end

-- Restarts the animation with the current settings and redraws the
-- controls and the caption.
function View:Play()
    local entry = self.entry
    if not entry then return end
    self.pauseMenu:Refresh()
    self.speedMenu:Refresh()
    self.pauseMenu:SetEnabled(self.settings.loop and true or false)
    self:Layout()
    self.used = AV.PlayStopMotion(self.texture, entry, self.settings)
    local s = self.used
    local mode = s.loop and ("loops" .. (s.pause > 0 and (", " .. AV.StopMotionPauseText(s.pause):lower() .. " pause") or "")) or "plays once"
    self.title.normalText = entry.name
    AV.UI.FitText(self.title, entry.name, self.previewW - 20)
    AV.UI.FitText(self.caption, string.format("%s frame, %d frames, %s, %s",
        FrameSizeText(entry), entry.frames, Seconds(AV.StopMotionDuration(entry, s.speed)), mode), self.previewW - 20)
    AV.UI.FitText(self.where, "Seen in the game: " .. tostring(entry.where or "the interface") .. ". Atlas " .. entry.atlas, self.previewW - 20)
    if self.onChange then self.onChange(self, entry) end
end

-- Sizes the picture to the frame's true shape, fitted in the preview
-- less a margin and the room for the text along the top and bottom.
function View:Layout()
    if not self.entry then return end
    local boxW = math.max(20, (self.previewW or 0) - 24)
    local boxH = math.max(20, (self.previewH or 0) - TEXT_TOP - TEXT_BOTTOM - 16)
    local w, h = AV.FitStopMotion(self.entry, boxW, boxH)
    self.texture:SetSize(w, h)
end

-- The first time the view is opened: plays the first stop motion in the
-- list.
function View:Start()
    if self.started then return end
    local first = self.list.lastResults and self.list.lastResults[1]
    if first then self:Show(first) end
end

-- Stops the animation.
function View:Stop()
    AV.StopStopMotion(self.texture)
end

-- Reads the favorites again: the list and its categories.
function View:Refresh()
    local block = self.list
    block.categoryDropdown:SetOptions(AV.GetPresetCategories(block.list))
    block:RefreshResults()
    self.saveRow:RefreshCategories()
end

-- Returns the shown entry.
function View:GetEntry()
    return self.entry
end

-- Returns the play settings in use: { loop, pause, speed }.
function View:GetSettings()
    return AV.StopMotionSettings(self.entry or {}, self.settings)
end

-- Saves the shown stop motion with the chosen settings as a favorite
-- named name in category.
function View:SaveFavorite(name, category)
    if not self.entry then return false end
    local ok, err = AV.SaveStopMotionFavorite(name, self.entry, self.settings, category)
    if not ok then
        AV.UI.FlashText(self.title, err, UI.RED)
        return false
    end
    NS.Print("saved \"" .. tostring(name) .. "\" to your favorites.")
    self:Refresh()
    if self.onSaved then self.onSaved(name, category) end
    return true
end
