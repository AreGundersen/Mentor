--------------------------------------------------------------------------------
-- Mentor - LevelPace.lua
-- "Level pace" window (OFF by default; turn it on under Settings or with
-- /mentor pace on): how far you are from the next level, how fast you gain
-- XP and roughly how long / how many kills are left, and how much XP the
-- finished quests in your quest log will give when you hand them in.
-- Built from Are's standalone LevelPace addon, in the Mentor look.
--
--   /mentor pace on|off   show or hide the window
--   /mentor pace reset    start the session statistics again
--
-- XP is tracked all the time (it is cheap), so the numbers are right as soon
-- as the window is turned on.
--------------------------------------------------------------------------------

local _, Mentor = ...

local REFRESH_INTERVAL_SECONDS = 1
local KILL_HISTORY_SIZE = 10          -- recent kills used for "kills to level"
local FALLBACK_MAX_LEVEL = 60
local STANDALONE_ADDON_NAME = "LevelPace"

local ROW_DEFINITIONS = {
    { key = "level",        label = "Level" },
    { key = "currentXP",    label = "XP" },
    { key = "remainingXP",  label = "To level" },
    { key = "restedXP",     label = "Rested" },
    { key = "questXP",      label = "Quests done" },
    { key = "xpPerHour",    label = "XP / hour" },
    { key = "timeToLevel",  label = "Time to level" },
    { key = "killsToLevel", label = "Kills to level" },
    { key = "sessionTime",  label = "Session" },
}

local levelPace = {}
Mentor.LevelPace = levelPace

--------------------------------------------------------------------------------
-- Session state (reset on login / reload or with /mentor pace reset)
--------------------------------------------------------------------------------
local sessionStartTime = 0
local sessionGainedXP = 0
local lastKnownXP = 0
local lastKnownMaxXP = 0
local recentKillXPValues = {}
local recentBaseKillXPValues = {}      -- the same kills without rested bonus

--------------------------------------------------------------------------------
-- Formatting
--------------------------------------------------------------------------------
-- 12345 -> "12,345"
local function FormatNumber(number)
    local formatted = tostring(math.floor(number + 0.5))
    local replacementsMade
    repeat
        formatted, replacementsMade = formatted:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
    until replacementsMade == 0
    return formatted
end

-- Seconds as "1h 23m", "12m 05s" or "45s".
local function FormatDuration(totalSeconds)
    if not totalSeconds or totalSeconds ~= totalSeconds or totalSeconds == math.huge then
        return "--"
    end
    totalSeconds = math.floor(totalSeconds)
    local hours = math.floor(totalSeconds / 3600)
    local minutes = math.floor((totalSeconds % 3600) / 60)
    local seconds = totalSeconds % 60
    if hours > 0 then
        return string.format("%dh %02dm", hours, minutes)
    elseif minutes > 0 then
        return string.format("%dm %02ds", minutes, seconds)
    end
    return string.format("%ds", seconds)
end

local function GetMaxLevel()
    if GetMaxPlayerLevel then
        local maxLevel = GetMaxPlayerLevel()
        if maxLevel and maxLevel > 0 then
            return maxLevel
        end
    end
    return MAX_PLAYER_LEVEL or FALLBACK_MAX_LEVEL
end

-- "%s dies, you gain %d experience." -> a pattern that captures the XP.
-- Only the start is matched, so rested / group bonus text is ignored.
local function BuildKillXPPattern(formatString)
    if not formatString then
        return nil
    end
    local pattern = formatString:gsub("([%%%(%)%.%+%-%*%?%[%]%^%$])", "%%%1")
    pattern = pattern:gsub("%%%%s", ".+")
    pattern = pattern:gsub("%%%%d", "(%%d+)")
    return "^" .. pattern
end
local KILL_XP_PATTERN = BuildKillXPPattern(COMBATLOG_XPGAIN_FIRSTPERSON)

--------------------------------------------------------------------------------
-- Statistics
--------------------------------------------------------------------------------
function levelPace.ResetSession()
    sessionStartTime = GetTime()
    sessionGainedXP = 0
    lastKnownXP = UnitXP("player") or 0
    lastKnownMaxXP = UnitXPMax("player") or 0
    wipe(recentKillXPValues)
    wipe(recentBaseKillXPValues)
end

-- Adds the XP gained since the last update, also across a level-up.
local function TrackXPGain()
    local currentXP = UnitXP("player") or 0
    local currentMaxXP = UnitXPMax("player") or 0
    local gainedXP
    if currentXP >= lastKnownXP then
        gainedXP = currentXP - lastKnownXP
    else
        gainedXP = (lastKnownMaxXP - lastKnownXP) + currentXP   -- levelled: rest of the old bar + the new
    end
    if gainedXP > 0 then
        sessionGainedXP = sessionGainedXP + gainedXP
    end
    lastKnownXP, lastKnownMaxXP = currentXP, currentMaxXP
end

-- restedBonusXP: the "(+N exp Rested bonus)" part of the kill, or 0. A kill
-- uses up its XP without the bonus from your rested XP.
local function RecordKillXP(experienceFromKill, restedBonusXP)
    table.insert(recentKillXPValues, experienceFromKill)
    table.insert(recentBaseKillXPValues, experienceFromKill - (restedBonusXP or 0))
    if #recentKillXPValues > KILL_HISTORY_SIZE then
        table.remove(recentKillXPValues, 1)
        table.remove(recentBaseKillXPValues, 1)
    end
end

-- Average XP of a kill without rested bonus: what one kill takes from your
-- rested XP.
local function GetAverageBaseKillXP()
    if #recentBaseKillXPValues == 0 then
        return nil
    end
    local totalBaseXP = 0
    for _, baseXP in ipairs(recentBaseKillXPValues) do
        totalBaseXP = totalBaseXP + baseXP
    end
    return totalBaseXP / #recentBaseKillXPValues
end

local function GetAverageKillXP()
    if #recentKillXPValues == 0 then
        return nil
    end
    local totalKillXP = 0
    for _, killXP in ipairs(recentKillXPValues) do
        totalKillXP = totalKillXP + killXP
    end
    return totalKillXP / #recentKillXPValues
end

--------------------------------------------------------------------------------
-- Window
--------------------------------------------------------------------------------
local panel = Mentor.CreateInfoPanel("MentorLevelPaceFrame", "Level pace", ROW_DEFINITIONS,
    "levelPacePosition", { point = "CENTER", relativePoint = "CENTER", offsetX = 0, offsetY = 200 })
levelPace.panel = panel

--------------------------------------------------------------------------------
-- XP waiting in finished quests (complete, not handed in yet)
--------------------------------------------------------------------------------
local finishedQuestXP, finishedQuestCount = 0, 0

local function SafeCall(apiFunction, ...)
    if type(apiFunction) ~= "function" then
        return nil
    end
    local isSuccess, result = pcall(apiFunction, ...)
    return isSuccess and result or nil
end

local function IsQuestFinished(questId)
    if not C_QuestLog then
        return false
    end
    return SafeCall(C_QuestLog.ReadyForTurnIn, questId) == true or SafeCall(C_QuestLog.IsComplete, questId) == true
end

-- Adds up the XP of every finished quest in the quest log. Runs when the
-- quest log changes, not every second.
local function CountFinishedQuestXP()
    finishedQuestXP, finishedQuestCount = 0, 0
    if not (C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo) then
        return
    end
    local entryCount = SafeCall(C_QuestLog.GetNumQuestLogEntries) or 0
    for entryIndex = 1, entryCount do
        local questInfo = SafeCall(C_QuestLog.GetInfo, entryIndex)
        local questId = questInfo and not questInfo.isHeader and questInfo.questID
        if questId and questId > 0 and IsQuestFinished(questId) then
            local rewardXP = SafeCall(GetQuestLogRewardXP, questId) or 0
            if type(rewardXP) == "number" and rewardXP > 0 then
                finishedQuestXP = finishedQuestXP + rewardXP
            end
            finishedQuestCount = finishedQuestCount + 1
        end
    end
end

-- "1,250 (3 quests)", in green with "= level!" when handing them in is
-- enough to reach the next level. Short: the value column is narrow.
local function FormatFinishedQuestXP(remainingXP)
    if finishedQuestCount == 0 then
        return "None"
    end
    if finishedQuestXP <= 0 then
        return string.format("%d done", finishedQuestCount)
    end
    if finishedQuestXP >= remainingXP then
        return string.format("|cff33ff33%s (%d) = level!|r", FormatNumber(finishedQuestXP), finishedQuestCount)
    end
    -- The count of quests in brackets (the row label says "Quests done").
    return string.format("|cffffd100%s|r |cffa6a6a6(%d)|r", FormatNumber(finishedQuestXP), finishedQuestCount)
end

local function UpdateDisplay()
    if not panel:IsShown() then
        return
    end
    local values = panel.values
    local playerLevel = UnitLevel("player")
    local elapsedSeconds = GetTime() - sessionStartTime
    values.level:SetText(tostring(playerLevel))
    values.sessionTime:SetText(FormatDuration(elapsedSeconds))

    if playerLevel >= GetMaxLevel() then
        values.currentXP:SetText("Max level")
        for _, key in ipairs({ "remainingXP", "restedXP", "questXP", "xpPerHour", "timeToLevel", "killsToLevel" }) do
            values[key]:SetText("--")
        end
        return
    end

    local currentXP = UnitXP("player") or 0
    local maxXP = UnitXPMax("player") or 1
    local remainingXP = maxXP - currentXP
    local restedXP = GetXPExhaustion() or 0
    local percentDone = maxXP > 0 and (currentXP / maxXP * 100) or 0
    -- No percentage here (it is on "To level"), so the row fits the small window.
    values.currentXP:SetText(string.format("%s / %s", FormatNumber(currentXP), FormatNumber(maxXP)))
    values.remainingXP:SetText(string.format("%s |cffa6a6a6(%.1f%%)|r", FormatNumber(remainingXP), 100 - percentDone))
    values.questXP:SetText(FormatFinishedQuestXP(remainingXP))

    -- Rested: how many kills it lasts (a kill uses its XP without the bonus).
    local averageKillXP = GetAverageKillXP()
    local averageBaseKillXP = GetAverageBaseKillXP()
    if restedXP > 0 and averageBaseKillXP and averageBaseKillXP > 0 then
        local restedKills = math.ceil(restedXP / averageBaseKillXP)
        values.restedXP:SetText(string.format("|cff66ccff%s|r |cffa6a6a6(%d kills)|r", FormatNumber(restedXP), restedKills))
    else
        values.restedXP:SetText(restedXP > 0 and ("|cff66ccff" .. FormatNumber(restedXP) .. "|r") or "None")
    end

    -- Time and kills to level count the quests you can already hand in:
    -- that XP is yours as soon as you turn them in.
    local remainingAfterQuests = math.max(0, remainingXP - finishedQuestXP)
    local xpPerHour = elapsedSeconds > 0 and (sessionGainedXP / elapsedSeconds * 3600) or 0
    values.xpPerHour:SetText(xpPerHour > 0 and FormatNumber(xpPerHour) or "--")
    if remainingAfterQuests == 0 then
        values.timeToLevel:SetText("|cff33ff33Hand in quests|r")
        values.killsToLevel:SetText("0")
        return
    end
    values.timeToLevel:SetText(xpPerHour > 0 and FormatDuration(remainingAfterQuests / xpPerHour * 3600) or "--")
    if averageKillXP and averageKillXP > 0 then
        values.killsToLevel:SetText(string.format("%d |cffa6a6a6(~%s each)|r",
            math.ceil(remainingAfterQuests / averageKillXP), FormatNumber(averageKillXP)))
    else
        values.killsToLevel:SetText("--")
    end
end

-- Shows the window when the setting is on (and the standalone LevelPace
-- addon is not loaded - then that one is used).
function levelPace.UpdateVisibility()
    local isWanted = MentorDB and MentorDB.isLevelPaceEnabled and not Mentor.IsStandaloneAddonLoaded(STANDALONE_ADDON_NAME)
    if isWanted and not panel:IsShown() then
        panel:RestorePosition()
        panel:Show()
        UpdateDisplay()
    elseif not isWanted and panel:IsShown() then
        panel:Hide()
    end
end

--------------------------------------------------------------------------------
-- Events
--------------------------------------------------------------------------------
local eventFrame = CreateFrame("Frame")
for _, eventName in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_XP_UPDATE", "PLAYER_LEVEL_UP",
    "UPDATE_EXHAUSTION", "CHAT_MSG_COMBAT_XP_GAIN", "QUEST_LOG_UPDATE" }) do
    pcall(eventFrame.RegisterEvent, eventFrame, eventName)
end
eventFrame:SetScript("OnEvent", function(_, eventName, ...)
    if eventName == "PLAYER_LOGIN" then
        levelPace.UpdateVisibility()
    elseif eventName == "PLAYER_ENTERING_WORLD" then
        local isInitialLogin, isReloadingUi = ...
        -- A new session on login / reload only, not on every loading screen.
        if isInitialLogin or isReloadingUi or sessionStartTime == 0 then
            levelPace.ResetSession()
        end
        CountFinishedQuestXP()
        UpdateDisplay()
    elseif eventName == "PLAYER_XP_UPDATE" or eventName == "PLAYER_LEVEL_UP" then
        TrackXPGain()
        UpdateDisplay()
    elseif eventName == "UPDATE_EXHAUSTION" then
        UpdateDisplay()
    elseif eventName == "QUEST_LOG_UPDATE" then
        CountFinishedQuestXP()
        UpdateDisplay()
    elseif eventName == "CHAT_MSG_COMBAT_XP_GAIN" then
        local chatMessage = ...
        local experienceFromKill = KILL_XP_PATTERN and chatMessage and tonumber(chatMessage:match(KILL_XP_PATTERN))
        if experienceFromKill then
            -- "(+120 exp Rested bonus)" in the same message (English client;
            -- elsewhere the bonus stays 0 and the estimate is a bit low).
            local restedBonusXP = tonumber(chatMessage:match("%+(%d+) exp Rested")) or 0
            RecordKillXP(experienceFromKill, restedBonusXP)
            UpdateDisplay()
        end
    end
end)

-- Time-based values (session time, XP / hour) and the on/off setting.
local secondsSinceRefresh = 0
eventFrame:SetScript("OnUpdate", function(_, elapsedSeconds)
    secondsSinceRefresh = secondsSinceRefresh + elapsedSeconds
    if secondsSinceRefresh >= REFRESH_INTERVAL_SECONDS then
        secondsSinceRefresh = 0
        levelPace.UpdateVisibility()
        UpdateDisplay()
    end
end)
