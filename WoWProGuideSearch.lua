local _, addon = ...
local wp = WoWPro
local frame = wp and wp.CurrentGuideFrame
-- Is this version of WoW-Pro unsupported?
if not (frame and frame.box and frame.scrollbar and wp.UpdateCurrentGuidePanel) then
    print("WoW-Pro Guide Search: this WoW-Pro version has no supported Current Guide panel.")
    return
end

local originalUpdate = wp.UpdateCurrentGuidePanel

-- What the player is searching for, and the guide it was typed for
local query = ""
local guideID

-- "Filter" shows only the matches; "Find" shows every step and jumps between matches
local mode = "Filter"
local navigationMatches = {}
local selected = 0

-- Should the next draw scroll to the selected match?
local jump = false

-- Are we drawing now? Moving the scrollbar would otherwise start another draw.
local rendering = false

local search = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
search:SetSize(260, 22)
search:SetPoint("TOPLEFT", frame.subtitle, "BOTTOMLEFT", 8, -8)
search:SetAutoFocus(false)
search:SetMaxLetters(160)
search:SetTextInsets(5, 5, 0, 0)

local placeholder = search:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
placeholder:SetPoint("LEFT", search, "LEFT", 5, 0)
placeholder:SetText("Search quests, instructions, or quest IDs")

local clear = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
clear:SetSize(24, 22)
clear:SetPoint("LEFT", search, "RIGHT", 5, 0)
clear:SetText("X")

local modeButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
modeButton:SetSize(65, 22)
modeButton:SetPoint("LEFT", clear, "RIGHT", 5, 0)
modeButton:SetText(mode)

local previous = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
previous:SetSize(55, 22)
previous:SetPoint("LEFT", modeButton, "RIGHT", 5, 0)
previous:SetText("Previous")

local nextMatch = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
nextMatch:SetSize(45, 22)
nextMatch:SetPoint("LEFT", previous, "RIGHT", 5, 0)
nextMatch:SetText("Next")

local count = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
count:SetPoint("TOPLEFT", search, "BOTTOMLEFT", 0, -5)

frame.box:ClearAllPoints()
frame.box:SetPoint("TOP", frame.subtitle, "BOTTOM", 0, -57)
frame.box:SetPoint("LEFT", frame, "LEFT", 16, 0)
frame.box:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -16, 16)

-- Return the saved progress for the open guide: its completed and skipped steps.
local function GuideProgress()
    local openGuide = WoWProDB and WoWProDB.char.currentguide
    local state = openGuide and WoWProCharDB and WoWProCharDB.Guide[openGuide] or {}
    return state.completion or {}, state.skipped or {}
end

-- Say whether the player skipped a step, or a quest it belongs to.
local function IsSkipped(index, skipped)
    return skipped[index] or wp:QIDsInTable(wp.QID[index], WoWProCharDB.skippedQIDs or {})
end

-- Select the first match from the current step on, when nothing valid is selected.
local function KeepSelectionValid(matches, currentStep)
    -- Is there nothing to select?
    if #matches == 0 then
        return
    end
    local isValid = selected >= 1 and selected <= #matches
    -- Is one of the matches already selected?
    if isValid then
        return
    end

    selected = 1
    for position, index in ipairs(matches) do
        -- Is this the first match from the current step on?
        if index >= (currentStep or 1) then
            selected = position
            return
        end
    end
end

-- Return where a step stands: skipped, completed, or its place in the guide.
local function StepStatus(index, currentStep, completion, skipped)
    -- Was the step skipped?
    if IsSkipped(index, skipped) then
        return "Skipped"
    end
    -- Is the step completed?
    if completion[index] then
        return "Completed"
    end
    -- Do we not know which step the player is on?
    if not currentStep then
        return "Current"
    end
    -- Is the step still ahead?
    if index > currentStep then
        return "Upcoming"
    end
    -- Is the step behind us?
    if index < currentStep then
        return "Earlier in guide"
    end
    return "Current"
end

-- Describe the selected match below the search box.
local function ShowMatchStatus(matchCount, target, currentStep, completion, skipped)
    local status = StepStatus(target, currentStep, completion, skipped)
    local currentText = ""
    -- Do we know which step the player is on?
    if currentStep then
        currentText = " (current step " .. currentStep .. ")"
    end
    count:SetText(string.format(
        "Match %d of %d - Step %d - %s%s",
        selected,
        matchCount,
        target,
        status,
        currentText
    ))
end

-- Show how many steps there are, or how many of them match.
local function ShowStepCount(matchCount, total)
    -- Is there no search?
    if query == "" then
        count:SetText(total .. " steps")
        return
    end
    count:SetText(matchCount .. " / " .. total .. " steps")
end

-- Scroll until a step is at the top of the panel.
local function ScrollToStep(display, target)
    for position, index in ipairs(display) do
        -- Is this the step to jump to?
        if index == target then
            -- Expand the range before scrolling to a previously distant step.
            frame.scrollbar:SetMinMaxValues(0, math.max(0, #display - 1))
            frame.scrollbar:SetValue(position - 1)
            return
        end
    end
end

-- Return a step's title with its number, and a note when it is optional or ranked.
local function StepTitle(index)
    local title = wp.step[index]
    -- Is the step optional?
    if wp.optional[index] then
        title = title .. " (optional)"
    end
    -- Does the step have a rank?
    if wp.rank[index] then
        title = title .. " (rank " .. wp.rank[index] .. ")"
    end
    return index .. ". " .. title
end

-- Fill a row with a step, and return the row's height.
local function FillRow(row, index, highlighted, completion, skipped)
    row.step:SetText(StepTitle(index))
    -- Is it the match we jumped to?
    if highlighted then
        row.step:SetTextColor(1, 0.82, 0.15, 1)
    else
        row.step:SetTextColor(1, 1, 1, 1)
    end

    row.note:SetText(wp.note[index])
    row.note:SetWidth(row:GetWidth() - 30)
    local rowHeight = row.note:GetHeight() + 25
    row:SetHeight(rowHeight)
    row:SetBackdropColor(0, 0, 0, 0)

    row.check:Show()
    -- Was the step skipped?
    if IsSkipped(index, skipped) then
        row.check:SetSilver()
    -- Is the step completed?
    elseif completion[index] then
        row.check:SetGold()
    else
        row.check:SetBlank()
    end
    row.check:SetScript("OnClick", function(_, button, down)
        wp:CheckFunction(row, button, down)
    end)

    wp.SetActionTexture(row)
    row.iconTexture.tooltip.devIndex = index
    return rowHeight
end

-- Fill the panel's rows from the scroll position, and return how many fit.
local function DrawRows(display, target, completion, skipped)
    local position = math.floor(frame.scrollbar:GetValue()) + 1
    local height = 0
    local shown = 0
    for _, row in ipairs(frame.rows or {}) do
        local index = display[position]
        row.index = index
        -- Is this row empty?
        if not index then
            row.iconTexture.tooltip.devIndex = nil
            row:Hide()
        else
            local highlighted = mode == "Find" and index == target
            height = height + FillRow(row, index, highlighted, completion, skipped)
            local fits = height <= frame.box:GetHeight() - 12
            row:SetShown(fits)
            -- Does the row fit in the panel?
            if fits then
                shown = shown + 1
            end
        end
        position = position + 1
    end
    return shown
end

-- Draw the panel for the current search. Without one, WoW-Pro draws its own.
local function Draw()
    local _, class = UnitClass("player")
    local _, race = UnitRace("player")
    local matches, total = addon.FindSteps(wp, query, class, race)
    local searching = query ~= ""
    local finding = mode == "Find"
    local currentStep = wp.rows and wp.rows[1] and wp.rows[1].index

    navigationMatches = {}
    local target
    -- Is there a search?
    if searching then
        navigationMatches = matches
        KeepSelectionValid(matches, currentStep)
        target = matches[selected]
    end

    local canNavigate = finding and #navigationMatches > 0
    previous:SetEnabled(canNavigate)
    nextMatch:SetEnabled(canNavigate)

    local completion, skipped = GuideProgress()
    -- Is there a found step to describe?
    if finding and target then
        ShowMatchStatus(#matches, target, currentStep, completion, skipped)
    else
        ShowStepCount(#matches, total)
    end
    placeholder:SetShown(not searching)
    clear:SetEnabled(searching)

    -- Is there no search?
    if not searching then
        return originalUpdate()
    end

    local display = matches
    -- Should the steps around the matches be shown too?
    if finding then
        display = addon.FindSteps(wp, "", class, race)
    end
    -- Should we jump to a found step?
    if finding and jump and target then
        ScrollToStep(display, target)
    end
    jump = false

    local shown = DrawRows(display, target, completion, skipped)
    frame.scrollbar:SetMinMaxValues(0, math.max(0, #display - 1))
    frame:SetScript("OnMouseWheel", function(_, delta)
        frame.scrollbar:SetValue(frame.scrollbar:GetValue() - delta * math.max(1, shown) / 3)
    end)
end

-- Draw our version of the panel in place of WoW-Pro's.
wp.UpdateCurrentGuidePanel = function(...)
    -- Are we already drawing?
    if rendering then
        return
    end
    -- Is the panel hidden?
    if not frame:IsVisible() then
        return originalUpdate(...)
    end

    rendering = true
    local current = WoWProDB and WoWProDB.char.currentguide
    -- Did the guide change?
    if current ~= guideID then
        guideID = current
        query = ""
        selected = 0
        search:SetText("")
        frame.scrollbar:SetValue(0)
    end
    local ok, err = pcall(Draw)
    rendering = false
    -- Did drawing fail?
    if not ok then
        geterrorhandler()(err)
    end
end

search:SetScript("OnTextChanged", function(self)
    query = self:GetText():match("^%s*(.-)%s*$")
    selected = 0
    jump = true

    local wasRendering = rendering
    rendering = true
    frame.scrollbar:SetValue(0)
    rendering = wasRendering
    -- Is it safe to redraw now?
    if not rendering then
        wp.UpdateCurrentGuidePanel()
    end
end)

-- Select the next match (1) or the previous one (-1), going round at the ends.
local function Navigate(direction)
    -- Are we only filtering?
    if mode ~= "Find" then
        return
    end
    -- Is there nothing to move through?
    if #navigationMatches == 0 then
        return
    end

    selected = ((selected - 1 + direction) % #navigationMatches) + 1
    jump = true
    wp.UpdateCurrentGuidePanel()
end

modeButton:SetScript("OnClick", function()
    -- Are we filtering now?
    if mode == "Filter" then
        mode = "Find"
    else
        mode = "Filter"
    end
    modeButton:SetText(mode)
    selected = 0
    jump = true

    rendering = true
    frame.scrollbar:SetValue(0)
    rendering = false
    wp.UpdateCurrentGuidePanel()
end)

previous:SetScript("OnClick", function()
    Navigate(-1)
end)

nextMatch:SetScript("OnClick", function()
    Navigate(1)
end)

search:SetScript("OnEnterPressed", function(self)
    -- Are we only filtering?
    if mode ~= "Find" then
        self:ClearFocus()
        return
    end
    -- Is Shift held, to go back?
    if IsShiftKeyDown() then
        Navigate(-1)
    else
        Navigate(1)
    end
end)

search:SetScript("OnEscapePressed", function(self)
    self:SetText("")
    self:ClearFocus()
end)

clear:SetScript("OnClick", function()
    search:SetText("")
    search:ClearFocus()
end)

frame:HookScript("OnShow", function()
    wp.UpdateCurrentGuidePanel()
end)

-- Is the panel on show?
if frame:IsVisible() then
    wp.UpdateCurrentGuidePanel()
end
