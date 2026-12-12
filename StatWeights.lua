--------------------------------------------------------------------------------
-- Mentor - StatWeights.lua
-- Your own stat weights: change how much each stat is worth for a spec. Mentor
-- scores all gear with these weights (upgrades, loot rolls, quest rewards,
-- vendor and auction upgrades, best enchant), so your own priorities count.
--
-- Open: Settings > "Stat weights", or /mentor weights.
-- Saved per character, per class and spec:
--   MentorDB.statWeightOverrides[classFileName][specNumber][statName] = weight
-- Only changed stats are saved; a stat set back to its default is removed.
--
-- Talents.lua asks ApplyOverrides for the spec's data: without changes it is
-- the spec from Data.lua; with changes a copy with the merged weights. The
-- copy stays the same table until you change a weight again, because gear
-- scores are cached by weights table (Gear.lua).
--------------------------------------------------------------------------------

local _, Mentor = ...

local statWeights = {}
Mentor.StatWeights = statWeights

-- Stats the editor lists, in the order of Mentor's stat lines (Gear.lua).
local EDITABLE_STATS = {
    { "DPS", "Weapon DPS" }, { "RANGED_DPS", "Ranged DPS" }, { "STR", "Strength" }, { "AGI", "Agility" },
    { "AP", "Attack Power" }, { "RAP", "Ranged AP" }, { "SPELLPOWER", "Spell Damage" }, { "HEALING", "Healing" },
    { "INT", "Intellect" }, { "SPI", "Spirit" }, { "STA", "Stamina" }, { "CRIT", "% Crit" },
    { "HIT", "% Hit" }, { "SPELLCRIT", "% Spell Crit" }, { "SPELLHIT", "% Spell Hit" }, { "MP5", "Mana/5s" },
    { "DEFENSE", "Defense" }, { "DODGE", "% Dodge" }, { "PARRY", "% Parry" }, { "BLOCK", "% Block" },
    { "BLOCKVALUE", "Block Value" }, { "ARMOR", "Armor" },
}

local overrideVersion = 0          -- goes up with every change (new copies)
local mergedSpecCache = {}         -- ["CLASS:spec"] = { version, specData }

local function GetOverrides(classFileName, specNumber, isCreating)
    if not (MentorDB and classFileName and specNumber) then
        return nil
    end
    if isCreating then
        MentorDB.statWeightOverrides = MentorDB.statWeightOverrides or {}
        MentorDB.statWeightOverrides[classFileName] = MentorDB.statWeightOverrides[classFileName] or {}
        MentorDB.statWeightOverrides[classFileName][specNumber] = MentorDB.statWeightOverrides[classFileName][specNumber] or {}
    end
    local byClass = MentorDB.statWeightOverrides and MentorDB.statWeightOverrides[classFileName]
    return byClass and byClass[specNumber]
end

function statWeights.HasOverrides(classFileName, specNumber)
    local overrides = GetOverrides(classFileName, specNumber)
    return overrides ~= nil and next(overrides) ~= nil
end

-- The spec's data with your weights merged in (or the spec itself when you
-- changed nothing).
function statWeights.ApplyOverrides(classFileName, specNumber, specData)
    if not (specData and specData.weights) or not statWeights.HasOverrides(classFileName, specNumber) then
        return specData
    end
    local cacheKey = classFileName .. ":" .. specNumber
    local cached = mergedSpecCache[cacheKey]
    if cached and cached.version == overrideVersion and cached.original == specData then
        return cached.specData
    end
    local mergedWeights = {}
    for statName, weight in pairs(specData.weights) do
        mergedWeights[statName] = weight
    end
    for statName, weight in pairs(GetOverrides(classFileName, specNumber)) do
        mergedWeights[statName] = weight
    end
    local mergedSpec = {}
    for fieldName, fieldValue in pairs(specData) do
        mergedSpec[fieldName] = fieldValue
    end
    mergedSpec.weights = mergedWeights
    mergedSpec.hasCustomWeights = true
    mergedSpecCache[cacheKey] = { version = overrideVersion, original = specData, specData = mergedSpec }
    return mergedSpec
end

-- Scores everywhere change: clear caches and redraw.
local function OnWeightsChanged()
    overrideVersion = overrideVersion + 1
    if Mentor.ClearItemCache then
        Mentor.ClearItemCache()
    end
    if Mentor.RequestRefresh then
        Mentor.RequestRefresh()
    end
end

--------------------------------------------------------------------------------
-- The editor window
--------------------------------------------------------------------------------
local ROWS_PER_COLUMN = 11
local ROW_HEIGHT = 22
local COLUMN_WIDTH = 230
local editorWindow
local editorRows = {}
local editedClass, editedSpecNumber, editedSpecData

local function FormatWeight(weight)
    if weight == nil then
        return "0"
    end
    local text = string.format("%.2f", weight):gsub("0+$", ""):gsub("%.$", "")
    return text
end

local function RefreshEditor()
    if not (editorWindow and editedSpecData) then
        return
    end
    local overrides = GetOverrides(editedClass, editedSpecNumber) or {}
    local defaults = editedSpecData.weights or {}
    for _, editorRow in ipairs(editorRows) do
        local statName = editorRow.statName
        local defaultWeight = defaults[statName] or 0
        local currentWeight = overrides[statName]
        editorRow.defaultText:SetText("|cffa6a6a6" .. FormatWeight(defaultWeight) .. "|r")
        if not editorRow.editBox:HasFocus() then
            editorRow.editBox:SetText(FormatWeight(currentWeight ~= nil and currentWeight or defaultWeight))
        end
        -- Changed stats in gold.
        local isChanged = currentWeight ~= nil
        editorRow.nameText:SetTextColor(isChanged and 1 or 0.9, isChanged and 0.82 or 0.9, isChanged and 0 or 0.9)
    end
    local specName = editedSpecData.name or "your spec"
    editorWindow.specText:SetText(string.format("%s - %s", specName,
        statWeights.HasOverrides(editedClass, editedSpecNumber) and "|cffffd100your weights|r" or "default weights"))
end

-- Saves one stat from its edit box (empty or the default: back to default).
local function SaveRow(editorRow)
    -- "1,5" works too (comma as decimal mark).
    local typedText = (editorRow.editBox:GetText() or ""):gsub(",", ".")
    local newWeight = tonumber(typedText)
    local defaultWeight = (editedSpecData.weights or {})[editorRow.statName] or 0
    local overrides = GetOverrides(editedClass, editedSpecNumber, true)
    if newWeight == nil or math.abs(newWeight - defaultWeight) < 0.001 then
        overrides[editorRow.statName] = nil
    else
        overrides[editorRow.statName] = math.max(0, newWeight)
    end
    OnWeightsChanged()
    RefreshEditor()
end

local function BuildEditor()
    local windowWidth = COLUMN_WIDTH * 2 + 40
    local windowHeight = ROWS_PER_COLUMN * ROW_HEIGHT + 150
    local nativeWindow = Mentor.NativeFrame and Mentor.NativeFrame.CreateWindow("MentorStatWeights", UIParent, "Stat weights")
    editorWindow = nativeWindow or CreateFrame("Frame", "MentorStatWeights", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    editorWindow:SetSize(windowWidth, windowHeight)
    editorWindow:SetPoint("CENTER")
    editorWindow:SetFrameStrata("DIALOG")
    editorWindow:EnableMouse(true)
    editorWindow:SetMovable(true)
    editorWindow:RegisterForDrag("LeftButton")
    editorWindow:SetScript("OnDragStart", editorWindow.StartMoving)
    editorWindow:SetScript("OnDragStop", editorWindow.StopMovingOrSizing)
    local contentTop = 34
    if nativeWindow then
        Mentor.NativeFrame.SetCloseAction(nativeWindow, function() editorWindow:Hide() end)
        contentTop = Mentor.NativeFrame.SUBTITLE_TOP
    elseif editorWindow.SetBackdrop then
        editorWindow:SetBackdrop({
            bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        local titleText = editorWindow:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        titleText:SetPoint("TOPLEFT", 12, -10)
        titleText:SetText("Stat weights")
    end
    local textLeft = nativeWindow and Mentor.NativeFrame.SUBTITLE_LEFT or 14
    editorWindow.specText = editorWindow:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    editorWindow.specText:SetPoint("TOPLEFT", textLeft, -contentTop - 2)
    local helpText = editorWindow:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    helpText:SetPoint("TOPLEFT", editorWindow.specText, "BOTTOMLEFT", 0, -4)
    helpText:SetPoint("RIGHT", -14, 0)
    helpText:SetJustifyH("LEFT")
    helpText:SetText("What one point of a stat is worth for your gear scores (Stamina, Strength ... per point; % stats per 1%). "
        .. "Grey: the default from the guides. 0 = worthless. Press Enter to save.")

    local rowsTop = contentTop + 56
    for statIndex, statInfo in ipairs(EDITABLE_STATS) do
        local columnIndex = math.floor((statIndex - 1) / ROWS_PER_COLUMN)
        local rowIndex = (statIndex - 1) % ROWS_PER_COLUMN
        local rowLeft = 16 + columnIndex * (COLUMN_WIDTH + 8)
        local rowTop = -rowsTop - rowIndex * ROW_HEIGHT
        local editorRow = { statName = statInfo[1] }
        editorRow.nameText = editorWindow:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        editorRow.nameText:SetPoint("TOPLEFT", rowLeft, rowTop - 4)
        editorRow.nameText:SetText(statInfo[2])
        editorRow.defaultText = editorWindow:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        editorRow.defaultText:SetPoint("TOPRIGHT", editorWindow, "TOPLEFT", rowLeft + COLUMN_WIDTH - 70, rowTop - 5)
        editorRow.editBox = CreateFrame("EditBox", nil, editorWindow, "InputBoxTemplate")
        editorRow.editBox:SetSize(52, 18)
        editorRow.editBox:SetPoint("TOPLEFT", rowLeft + COLUMN_WIDTH - 58, rowTop - 1)
        editorRow.editBox:SetAutoFocus(false)
        editorRow.editBox:SetMaxLetters(6)
        editorRow.editBox:SetScript("OnEnterPressed", function(editBox)
            editBox:ClearFocus()
            SaveRow(editorRow)
        end)
        editorRow.editBox:SetScript("OnEscapePressed", function(editBox)
            editBox:ClearFocus()
            RefreshEditor()
        end)
        editorRow.editBox:SetScript("OnEditFocusLost", function()
            SaveRow(editorRow)
        end)
        table.insert(editorRows, editorRow)
    end

    local resetButton = CreateFrame("Button", nil, editorWindow, "UIPanelButtonTemplate")
    resetButton:SetSize(150, 22)
    resetButton:SetPoint("BOTTOMLEFT", 14, 12)
    resetButton:SetText("Reset to default")
    resetButton:SetScript("OnClick", function()
        local overrides = GetOverrides(editedClass, editedSpecNumber)
        if overrides then
            wipe(overrides)
        end
        OnWeightsChanged()
        RefreshEditor()
        Mentor.Print("Stat weights for " .. (editedSpecData.name or "this spec") .. " are back to default.")
    end)
    local closeButton = CreateFrame("Button", nil, editorWindow, "UIPanelButtonTemplate")
    closeButton:SetSize(100, 22)
    closeButton:SetPoint("BOTTOMRIGHT", -14, 12)
    closeButton:SetText("Close")
    closeButton:SetScript("OnClick", function() editorWindow:Hide() end)
    if Mentor.NativeFrame and Mentor.NativeFrame.MakeToplevel then
        Mentor.NativeFrame.MakeToplevel(editorWindow)
    end
    editorWindow:Hide()
end

-- Opens the editor for the spec Mentor uses now.
function statWeights.OpenEditor()
    local advice = Mentor.GetTalentAdvice and Mentor.GetTalentAdvice()
    if not (advice and advice.classData and advice.specNumber) then
        Mentor.Print("Mentor doesn't know your spec yet - try again in a moment.")
        return
    end
    editedClass, editedSpecNumber = advice.classFileName, advice.specNumber
    editedSpecData = advice.classData.specs[advice.specNumber]       -- the defaults
    if not editorWindow then
        BuildEditor()
    end
    editorWindow:Show()
    RefreshEditor()
end
