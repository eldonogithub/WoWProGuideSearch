local _, addon = ...
local wp = WoWPro
local frame = wp and wp.CurrentGuideFrame
-- Is this version of WoW-Pro unsupported?
if not (frame and frame.box and frame.scrollbar and wp.UpdateCurrentGuidePanel) then
    print("WoW-Pro Guide Search: this WoW-Pro version has no supported Current Guide panel.")
    return
end

local originalUpdate = wp.UpdateCurrentGuidePanel
local query, rendering, guideID = "", false, nil
local mode, selected, jump = "Filter", 0, false
local navigationMatches = {}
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

local function Draw()
    local _, class = UnitClass("player")
    local _, race = UnitRace("player")
    local matches, total = addon.FindSteps(wp, query, class, race)
    navigationMatches = query ~= "" and matches or {}
    previous:SetEnabled(mode == "Find" and #navigationMatches > 0)
    nextMatch:SetEnabled(mode == "Find" and #navigationMatches > 0)
    local currentStep = wp.rows and wp.rows[1] and wp.rows[1].index
    -- Is the selection outside the matches?
    if query ~= "" and #matches > 0 and (selected < 1 or selected > #matches) then
        selected = 1
        for i, index in ipairs(matches) do
            -- Is this the first match from the current step on?
            if index >= (currentStep or 1) then
                selected = i
                break
            end
        end
    end
    local gid = WoWProDB and WoWProDB.char.currentguide
    local state = gid and WoWProCharDB and WoWProCharDB.Guide[gid] or {}
    local completion, skipped = state.completion or {}, state.skipped or {}
    local target = query ~= "" and matches[selected]
    -- Is there a found step to describe?
    if mode == "Find" and target then
        local status
        -- Was the step skipped?
        if skipped[target] or wp:QIDsInTable(wp.QID[target], WoWProCharDB.skippedQIDs or {}) then
            status = "Skipped"
        -- Is the step completed?
        elseif completion[target] then
            status = "Completed"
        -- Is the step still ahead?
        elseif currentStep and target > currentStep then
            status = "Upcoming"
        -- Is the step behind us?
        elseif currentStep and target < currentStep then
            status = "Earlier in guide"
        else
            status = "Current"
        end
        count:SetText(string.format("Match %d of %d - Step %d - %s%s", selected, #matches,
            target, status, currentStep and (" (current step "..currentStep..")") or ""))
    else
        count:SetText(query == "" and (total.." steps") or (#matches.." / "..total.." steps"))
    end
    placeholder:SetShown(query == "")
    clear:SetEnabled(query ~= "")
    -- Is there no search?
    if query == "" then
        return originalUpdate()
    end
    local display = matches
    -- Is it Find mode?
    if mode == "Find" then
        display = addon.FindSteps(wp, "", class, race)
        -- Should we jump to a found step?
        if jump and target then
            for position, index in ipairs(display) do
                -- Is this the step to jump to?
                if index == target then
                    -- Expand the range before scrolling to a previously distant step.
                    frame.scrollbar:SetMinMaxValues(0, math.max(0, #display - 1))
                    frame.scrollbar:SetValue(position - 1)
                    break
                end
            end
        end
    end
    jump = false
    local position = math.floor(frame.scrollbar:GetValue()) + 1
    local height, shown = 0, 0
    for _, row in ipairs(frame.rows or {}) do
        local index = display[position]
        row.index = index
        -- Is this row empty?
        if not index then
            row.iconTexture.tooltip.devIndex = nil
            row:Hide()
        else
            local title = wp.step[index]
            -- Is the step optional?
            if wp.optional[index] then
                title = title.." (optional)"
            end
            -- Does the step have a rank?
            if wp.rank[index] then
                title = title.." (rank "..wp.rank[index]..")"
            end
            row.step:SetText(index..". "..title)
            local highlighted = mode == "Find" and index == target
            row.step:SetTextColor(1, highlighted and 0.82 or 1, highlighted and 0.15 or 1, 1)
            row.note:SetText(wp.note[index])
            row.note:SetWidth(row:GetWidth() - 30)
            local rowHeight = row.note:GetHeight() + 25
            row:SetHeight(rowHeight)
            height = height + rowHeight
            row:SetBackdropColor(0, 0, 0, 0)
            row.check:Show()
            -- Was the step skipped?
            if skipped[index] or wp:QIDsInTable(wp.QID[index], WoWProCharDB.skippedQIDs or {}) then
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
            local fits = height <= frame.box:GetHeight() - 12
            row:SetShown(fits)
            -- Does the row fit in the panel?
            if fits then
                shown = shown + 1
            end
        end
        position = position + 1
    end
    frame.scrollbar:SetMinMaxValues(0, math.max(0, #display - 1))
    frame:SetScript("OnMouseWheel", function(_, delta)
        frame.scrollbar:SetValue(frame.scrollbar:GetValue() - delta * math.max(1, shown) / 3)
    end)
end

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
        guideID, query, selected = current, "", 0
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
    selected, jump = 0, true
    local wasRendering = rendering
    rendering = true
    frame.scrollbar:SetValue(0)
    rendering = wasRendering
    -- Is it safe to redraw now?
    if not rendering then
        wp.UpdateCurrentGuidePanel()
    end
end)
local function Navigate(direction)
    -- Is there nothing to move through?
    if mode ~= "Find" or #navigationMatches == 0 then
        return
    end
    selected = ((selected - 1 + direction) % #navigationMatches) + 1
    jump = true
    wp.UpdateCurrentGuidePanel()
end
modeButton:SetScript("OnClick", function()
    mode = mode == "Filter" and "Find" or "Filter"
    modeButton:SetText(mode)
    selected, jump = 0, true
    rendering = true
    frame.scrollbar:SetValue(0)
    rendering = false
    wp.UpdateCurrentGuidePanel()
end)
previous:SetScript("OnClick", function() Navigate(-1) end)
nextMatch:SetScript("OnClick", function() Navigate(1) end)
search:SetScript("OnEnterPressed", function(self)
    -- Is it Find mode?
    if mode == "Find" then
        Navigate(IsShiftKeyDown() and -1 or 1)
    else
        self:ClearFocus()
    end
end)
search:SetScript("OnEscapePressed", function(self)
    self:SetText("")
    self:ClearFocus()
end)
clear:SetScript("OnClick", function() search:SetText(""); search:ClearFocus() end)
frame:HookScript("OnShow", function() wp.UpdateCurrentGuidePanel() end)
-- Is the panel on show?
if frame:IsVisible() then
    wp.UpdateCurrentGuidePanel()
end
