local _, addon = ...

local function Plain(value)
    return tostring(value or ""):gsub("|c%x%x%x%x%x%x%x%x", "")
        :gsub("|r", ""):gsub("|T.-|t", ""):gsub("|A.-|a", "")
        :gsub("|H.-|h(.-)|h", "%1"):lower()
end

function addon.Matches(title, note, qids, query)
    local text = Plain(title).." "..Plain(note).." "..tostring(qids or "")
    for word in query:lower():gmatch("%S+") do
        -- Is this word missing from the text?
        if not text:find(word, 1, true) then
            return false
        end
    end
    return true
end

local function QIDVisible(qids, visibility)
    -- Is the step not tied to a quest?
    if not qids or qids == "*" then
        return true
    end
    qids = tostring(qids)
    local any = qids:find("^", 1, true) ~= nil
    for token in qids:gmatch("[^%^&]+") do
        local id = tonumber(token)
        -- Is this a quest ID?
        if id then
            local matches = visibility[math.abs(id)] ~= false
            -- Is one visible quest enough?
            if any and matches then
                return true
            end
            -- Is this quest hidden when all must be visible?
            if not any and not matches then
                return false
            end
        end
    end
    return not any
end

function addon.FindSteps(wowpro, query, class, race)
    local result, total = {}, 0
    -- Is it one of the game's internal names for Undead?
    if race == "Scourge" or race == "Forsaken" then
        race = "Undead"
    end
    local visibility = wowpro.CurrentGuideQIDVisibility or {}
    for index, title in ipairs(wowpro.step or {}) do
        local c, r = wowpro.playerclass[index], wowpro.playerrace[index]
        -- Is the step meant for this class and race?
        if (not c or wowpro.SemiMatch(c:gsub(" ", ""):upper(), class)) and
           (not r or wowpro.SemiMatch(r:gsub(" ", ""), race)) and
           QIDVisible(wowpro.QID[index], visibility) and
           QIDVisible(wowpro.active[index], visibility) and
           QIDVisible(wowpro.available[index], visibility) then
            total = total + 1
            -- Does this step match the search?
            if addon.Matches(title, wowpro.note[index], wowpro.QID[index], query) then
                result[#result + 1] = index
            end
        end
    end
    return result, total
end
