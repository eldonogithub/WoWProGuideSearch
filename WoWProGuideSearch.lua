local _, addon = ...
local wp = WoWPro
local frame = wp and wp.CurrentGuideFrame
if not (frame and frame.box and frame.scrollbar and wp.UpdateCurrentGuidePanel) then
    print("WoW-Pro Guide Search: this WoW-Pro version has no supported Current Guide panel.")
    return
end

local originalUpdate = wp.UpdateCurrentGuidePanel
local query, rendering, guideID = "", false, nil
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
local count = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
count:SetPoint("LEFT", clear, "RIGHT", 8, 0)
frame.box:ClearAllPoints()
frame.box:SetPoint("TOP", frame.subtitle, "BOTTOM", 0, -40)
frame.box:SetPoint("LEFT", frame, "LEFT", 16, 0)
frame.box:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -16, 16)

local function Draw()
    local _, class = UnitClass("player")
    local _, race = UnitRace("player")
    local matches, total = addon.FindSteps(wp, query, class, race)
    count:SetText(query == "" and (total.." steps") or (#matches.." / "..total.." steps"))
    placeholder:SetShown(query == "")
    clear:SetEnabled(query ~= "")
    if query == "" then return originalUpdate() end
    local gid = WoWProDB and WoWProDB.char.currentguide
    local state = gid and WoWProCharDB and WoWProCharDB.Guide[gid] or {}
    local completion, skipped = state.completion or {}, state.skipped or {}
    local position = math.floor(frame.scrollbar:GetValue()) + 1
    local height, shown = 0, 0
    for _, row in ipairs(frame.rows or {}) do
        local index = matches[position]
        row.index = index
        if not index then
            row.iconTexture.tooltip.devIndex = nil
            row:Hide()
        else
            local title = wp.step[index]
            if wp.optional[index] then title = title.." (optional)" end
            if wp.rank[index] then title = title.." (rank "..wp.rank[index]..")" end
            row.step:SetText(index..". "..title)
            row.step:SetTextColor(1, 1, 1, 1)
            row.note:SetText(wp.note[index])
            row.note:SetWidth(row:GetWidth() - 30)
            local rowHeight = row.note:GetHeight() + 25
            row:SetHeight(rowHeight)
            height = height + rowHeight
            row:SetBackdropColor(0, 0, 0, 0)
            row.check:Show()
            if skipped[index] or wp:QIDsInTable(wp.QID[index], WoWProCharDB.skippedQIDs or {}) then
                row.check:SetSilver()
            elseif completion[index] then row.check:SetGold()
            else row.check:SetBlank() end
            row.check:SetScript("OnClick", function(_, button, down)
                wp:CheckFunction(row, button, down)
            end)
            wp.SetActionTexture(row)
            row.iconTexture.tooltip.devIndex = index
            local fits = height <= frame.box:GetHeight() - 12
            row:SetShown(fits)
            if fits then shown = shown + 1 end
        end
        position = position + 1
    end
    frame.scrollbar:SetMinMaxValues(0, math.max(0, #matches - math.max(1, shown)))
    frame:SetScript("OnMouseWheel", function(_, delta)
        frame.scrollbar:SetValue(frame.scrollbar:GetValue() - delta * math.max(1, shown) / 3)
    end)
end

wp.UpdateCurrentGuidePanel = function(...)
    if rendering then return end
    if not frame:IsVisible() then return originalUpdate(...) end
    rendering = true
    local current = WoWProDB and WoWProDB.char.currentguide
    if current ~= guideID then
        guideID, query = current, ""
        search:SetText("")
        frame.scrollbar:SetValue(0)
    end
    local ok, err = pcall(Draw)
    rendering = false
    if not ok then geterrorhandler()(err) end
end

search:SetScript("OnTextChanged", function(self)
    query = self:GetText():match("^%s*(.-)%s*$")
    local wasRendering = rendering
    rendering = true
    frame.scrollbar:SetValue(0)
    rendering = wasRendering
    if not rendering then wp.UpdateCurrentGuidePanel() end
end)
search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
search:SetScript("OnEscapePressed", function(self)
    self:SetText("")
    self:ClearFocus()
end)
clear:SetScript("OnClick", function() search:SetText(""); search:ClearFocus() end)
frame:HookScript("OnShow", function() wp.UpdateCurrentGuidePanel() end)
if frame:IsVisible() then wp.UpdateCurrentGuidePanel() end
