local _, addon = ...

-- Return the text in lower case, without the game's colour, icon and link codes.
local function Plain(value)
    local text = tostring(value or "")
    text = text:gsub("|c%x%x%x%x%x%x%x%x", "")
    text = text:gsub("|r", "")
    text = text:gsub("|T.-|t", "")
    text = text:gsub("|A.-|a", "")
    text = text:gsub("|H.-|h(.-)|h", "%1")
    return text:lower()
end

-- Say whether a step holds every word of the search.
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

-- Say whether a step's quests are visible now. In a list, "^" means any one of
-- the quests is enough, and "&" means all of them are needed.
local function QIDVisible(qids, visibility)
    -- Is the step not tied to a quest?
    if not qids then
        return true
    end
    -- Is it meant for every quest?
    if qids == "*" then
        return true
    end

    qids = tostring(qids)
    local anyIsEnough = qids:find("^", 1, true) ~= nil
    for token in qids:gmatch("[^%^&]+") do
        local id = tonumber(token)
        -- Is this a quest ID?
        if id then
            local isVisible = visibility[math.abs(id)] ~= false
            -- Does this quest decide it? One visible quest settles "any", one hidden quest settles "all".
            if isVisible == anyIsEnough then
                return isVisible
            end
        end
    end
    return not anyIsEnough
end

-- Say whether a step is meant for this class and race.
local function IsForCharacter(wowpro, index, class, race)
    local stepClass = wowpro.playerclass[index]
    local stepRace = wowpro.playerrace[index]
    local classFits = not stepClass or wowpro.SemiMatch(stepClass:gsub(" ", ""):upper(), class)
    -- Is it for another class?
    if not classFits then
        return false
    end
    return not stepRace or wowpro.SemiMatch(stepRace:gsub(" ", ""), race)
end

-- Return the positions of the steps that match the search, and how many steps
-- this character can see in all.
function addon.FindSteps(wowpro, query, class, race)
    local result = {}
    local total = 0
    -- Is it one of the game's internal names for Undead?
    if race == "Scourge" or race == "Forsaken" then
        race = "Undead"
    end

    local visibility = wowpro.CurrentGuideQIDVisibility or {}
    for index, title in ipairs(wowpro.step or {}) do
        -- Can this character see the step?
        if IsForCharacter(wowpro, index, class, race) and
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
