--------------------------------------------------------------------------------
-- Mentor - Fishing.lua
-- "One-key fishing" (OFF by default; turn it on under Settings or with
-- /mentor fishing on). That shows a small Mentor window with a Start / Stop
-- fishing button. While fishing mode is on, one key does everything:
--   * no bobber out -> the key casts Fishing
--   * bobber is out -> the key interacts with the bobber (reels in the catch)
-- Built from Are's standalone OneKeyFishing addon, in the Mentor look.
--
-- How it works: the key is temporarily bound (override binding) to a secure
-- "cast Fishing" button. When the Fishing channel starts, the same key is
-- bound to "Interact With Target", and soft targeting makes the bobber the
-- interact target. Every press is still your own key press.
-- While fishing mode is on, auto loot is turned on and the sound effects are
-- turned up so the splash is easy to hear; your settings come back when
-- fishing mode is turned off.
--
-- Also while fishing mode is on:
--   * your fishing pole is equipped, and your weapons come back when you stop
--     (and when a fight starts, so you never fight with the pole)
--   * no lure on the pole and one in your bags -> the key puts the best lure on
--   * the window shows your fishing skill (with the lure bonus), the lure's
--     time left and your catches per hour
-- While fishing mode is off the window is smaller: only your skill and rank.
--   * "Here" says whether your skill (with the lure) is high enough for the
--     zone you are in, "Fish in" names zones that fit your skill
--   * a chat warning when the lure has a minute left
--   * hover the window: what you caught this session and what it is worth
--   * the Life log counts fish caught, and which (LifeLog.lua asks
--     fishing.HasJustReeledIn, so this also works without fishing mode)
--
--   /mentor fish            start / stop fishing mode
--   /mentor fish key <KEY>  choose the key, e.g. /mentor fish key F or BUTTON3
--   /mentor fish lure [on|off]  whether the key puts a lure on (also in Settings)
--   /mentor fish quiet [on|off] mute music, ambience and NPC talk while fishing
--   /mentor fish reset      reset the catch counter
--------------------------------------------------------------------------------

local _, Mentor = ...

local DEFAULT_FISHING_KEY = "F"
local FISHING_SPELL_ID = 7620            -- "Fishing"; casting by name uses your highest rank
local FISHING_SFX_VOLUME = 1.0
local FISHING_MASTER_VOLUME = 1.0
local SOFT_INTERACT_ALWAYS = "3"         -- SoftTargetInteract 3 = always soft-target interactables
local REFRESH_INTERVAL_SECONDS = 1.0
local STANDALONE_ADDON_NAME = "OneKeyFishing"
local ON_TEXT = "|cff40ff40"
local OFF_TEXT = "|cffa6a6a6"

local fishing = {}
Mentor.Fishing = fishing

local isFishingModeOn = false
local isBobberOut = false               -- true while the Fishing channel is active
local sessionCatchCount = 0
local lastCatchText = "--"
local savedCVarValues = {}              -- original values, restored when fishing mode ends
local isBindingUpdatePending = false    -- a binding change asked for during combat

-- Lures, best first: { item id, skill bonus }. The key uses the best one you carry.
local LURES = {
    { 6533, 100 },   -- Aquadynamic Fish Attractor
    { 7307, 75 },    -- Flesh Eating Worm
    { 6532, 75 },    -- Bright Baubles
    { 6811, 50 },    -- Aquadynamic Fish Lens
    { 6530, 50 },    -- Nightcrawlers
    { 6529, 25 },    -- Shiny Bauble
}
local MAIN_HAND_SLOT, OFF_HAND_SLOT = 16, 17
local ITEM_CLASS_WEAPON, WEAPON_SUBCLASS_FISHING_POLE = 2, 20
local SECONDS_PER_HOUR = 3600
-- Fishing skill (with lure) needed to never lose a fish ("got away") in a
-- zone, as in the original game: { skill, zones }, lowest first. Zones not
-- listed are not judged. Classic data, which WoW Forever uses (Felwood
-- 205-300 per wowforeverdb.net and timesaver.gg's Forever fishing guides).
--
-- Below that skill you still catch fish: the zone's lowest skill is 95 less
-- (Felwood: 205), and the share of bites you land is
--   your skill - lowest skill + 5   (in %; 100 % at the no-get-away skill).
local ZONE_FISHING_TIERS = {
    { 25,  { "Elwynn Forest", "Dun Morogh", "Tirisfal Glades", "Durotar", "Mulgore", "Teldrassil" } },
    { 75,  { "Westfall", "Loch Modan", "Darkshore", "Silverpine Forest", "The Barrens", "Stormwind City",
             "Ironforge", "Darnassus", "Orgrimmar", "Thunder Bluff", "Undercity" } },
    { 150, { "Wetlands", "Redridge Mountains", "Duskwood", "Ashenvale", "Hillsbrad Foothills", "Stonetalon Mountains" } },
    { 225, { "Arathi Highlands", "Stranglethorn Vale", "Desolace", "Dustwallow Marsh", "Alterac Mountains", "Swamp of Sorrows" } },
    { 300, { "Feralas", "The Hinterlands", "Tanaris", "Western Plaguelands", "Azshara", "Felwood", "Un'Goro Crater" } },
    { 425, { "Winterspring", "Eastern Plaguelands", "Deadwind Pass", "Silithus", "Burning Steppes", "Blasted Lands" } },
}
local SKILL_NEEDED_BY_ZONE = {}
for _, tier in ipairs(ZONE_FISHING_TIERS) do
    for _, zoneName in ipairs(tier[2]) do
        SKILL_NEEDED_BY_ZONE[zoneName] = tier[1]
    end
end
local LURE_WARNING_SECONDS = 60
local GETAWAY_SKILL_RANGE = 95        -- lowest skill = no-get-away skill - 95
local LANDED_PERCENT_AT_LOWEST = 5

-- Fishing rank by the skill cap it gives.
local RANK_BY_MAXIMUM_SKILL = { [75] = "Apprentice", [150] = "Journeyman", [225] = "Expert", [300] = "Artisan" }

local fishingModeStartTime = nil        -- GetTime() when fishing mode was turned on
local weaponsBeforeFishing = nil        -- { [slot] = itemLink } to put back when you stop
local isLureKeyBound = false            -- the key currently puts a lure on
local isPoleWantedAfterCombat = false   -- weapons were taken out for a fight while fishing
local caughtThisSession = {}            -- [itemId] = { name, count } (window tooltip)
local caughtItemOrder = {}              -- item ids in the order first caught
local hasWarnedAboutLure = false        -- the one-minute lure warning, once per lure

local function IsActive()
    return MentorDB and MentorDB.isFishingEnabled and not Mentor.IsStandaloneAddonLoaded(STANDALONE_ADDON_NAME)
end

local function GetFishingKey()
    return (MentorDB and MentorDB.fishingKey) or DEFAULT_FISHING_KEY
end

--------------------------------------------------------------------------------
-- Game settings (cvars) changed while fishing, and restored afterwards
--------------------------------------------------------------------------------
local function GetSpellNameById(spellId)
    if C_Spell and C_Spell.GetSpellName then
        return C_Spell.GetSpellName(spellId)
    end
    return GetSpellInfo and (GetSpellInfo(spellId))
end
local FISHING_SPELL_NAME = GetSpellNameById(FISHING_SPELL_ID) or "Fishing"

local function ReadCVar(cvarName)
    if C_CVar and C_CVar.GetCVar then
        return C_CVar.GetCVar(cvarName)
    end
    return GetCVar and GetCVar(cvarName)
end

local function WriteCVar(cvarName, value)
    pcall(function()                     -- a cvar this client does not have must never throw
        if C_CVar and C_CVar.SetCVar then
            C_CVar.SetCVar(cvarName, value)
        else
            SetCVar(cvarName, value)
        end
    end)
end

local function OverrideCVar(cvarName, newValue)
    local originalValue = ReadCVar(cvarName)
    if originalValue == nil then
        return
    end
    if savedCVarValues[cvarName] == nil then
        savedCVarValues[cvarName] = originalValue
    end
    WriteCVar(cvarName, tostring(newValue))
end

local function RestoreCVar(cvarName)
    if savedCVarValues[cvarName] ~= nil then
        WriteCVar(cvarName, savedCVarValues[cvarName])
        savedCVarValues[cvarName] = nil
    end
end

-- Quiet world (on by default): music, ambience (wind, birds), NPC talk, pet
-- and emote sounds and the weather (rain, snow and their hiss) off while
-- fishing, so the splash is what you hear. Water you stand next to (rivers,
-- waterfalls, the sea) is a sound effect like the splash, so it stays.
-- Switch in the window or /mentor fish quiet.
local QUIET_WORLD_CVARS = { "Sound_EnableMusic", "Sound_EnableAmbience", "Sound_EnableDialog",
    "Sound_EnablePetSounds", "Sound_EnableEmoteSounds", "weatherDensity" }
local function IsQuietWorldOn()
    return not (MentorDB and MentorDB.isFishingQuietWorld == false)
end
local function ApplyQuietWorld()
    for _, cvarName in ipairs(QUIET_WORLD_CVARS) do
        if isFishingModeOn and IsQuietWorldOn() then
            OverrideCVar(cvarName, "0")
        else
            RestoreCVar(cvarName)
        end
    end
end

local function RestoreAllCVars()
    for cvarName, originalValue in pairs(savedCVarValues) do
        WriteCVar(cvarName, originalValue)
    end
    wipe(savedCVarValues)
end

--------------------------------------------------------------------------------
-- Fishing pole and lures
--------------------------------------------------------------------------------
local function GetItemClassIds(itemLink)
    local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    if not (getInfo and itemLink) then
        return nil
    end
    local classId, subclassId = select(12, getInfo(itemLink))
    return classId, subclassId
end

local function IsFishingPoleLink(itemLink)
    local classId, subclassId = GetItemClassIds(itemLink)
    return classId == ITEM_CLASS_WEAPON and subclassId == WEAPON_SUBCLASS_FISHING_POLE
end

local function IsPoleEquipped()
    return IsFishingPoleLink(GetInventoryItemLink("player", MAIN_HAND_SLOT))
end

-- Calls handleBagItem(itemId, itemLink) for every item in your bags; stops
-- when it returns true.
local function ForEachBagItem(handleBagItem)
    local container = C_Container
    for bagIndex = 0, NUM_BAG_SLOTS or 4 do
        local slotCount = container and container.GetContainerNumSlots and container.GetContainerNumSlots(bagIndex) or 0
        for slotIndex = 1, slotCount do
            local slotInfo = container.GetContainerItemInfo(bagIndex, slotIndex)
            if slotInfo and slotInfo.hyperlink and handleBagItem(slotInfo.itemID, slotInfo.hyperlink) then
                return
            end
        end
    end
end

local function FindPoleInBags()
    local poleLink
    ForEachBagItem(function(_, itemLink)
        if IsFishingPoleLink(itemLink) then
            poleLink = itemLink
            return true
        end
    end)
    return poleLink
end

local function EquipItemLink(itemLink, slotId)
    local equipItem = (C_Item and C_Item.EquipItemByName) or EquipItemByName
    if equipItem and itemLink then
        pcall(equipItem, itemLink, slotId)
    end
end

-- Puts the pole in your hands and remembers your weapons.
local function EquipPole()
    if IsPoleEquipped() then
        return true
    end
    local poleLink = FindPoleInBags()
    if not poleLink then
        return false
    end
    weaponsBeforeFishing = {
        [MAIN_HAND_SLOT] = GetInventoryItemLink("player", MAIN_HAND_SLOT),
        [OFF_HAND_SLOT] = GetInventoryItemLink("player", OFF_HAND_SLOT),
    }
    EquipItemLink(poleLink, MAIN_HAND_SLOT)
    return true
end

-- Puts back the weapons you had before fishing (only if the pole is still in your hands).
local function RestoreWeapons()
    if not weaponsBeforeFishing then
        return
    end
    if IsPoleEquipped() then
        EquipItemLink(weaponsBeforeFishing[MAIN_HAND_SLOT], MAIN_HAND_SLOT)
        EquipItemLink(weaponsBeforeFishing[OFF_HAND_SLOT], OFF_HAND_SLOT)
    end
    weaponsBeforeFishing = nil
end

-- Seconds left of the lure on the pole, or nil when there is none.
local function GetLureSecondsLeft()
    if not (GetWeaponEnchantInfo and IsPoleEquipped()) then
        return nil
    end
    local hasMainHandEnchant, mainHandMilliseconds = GetWeaponEnchantInfo()
    if hasMainHandEnchant and mainHandMilliseconds then
        return mainHandMilliseconds / 1000
    end
    return nil
end

-- Lures can be switched off (Settings or /mentor fish lure): not worth one
-- for a small pool with a few fish.
local function IsAutoLureOn()
    return not (MentorDB and MentorDB.isFishingLureEnabled == false)
end

-- The best lure in your bags: item id, name, skill bonus (or nil).
local function FindBestLure()
    local carriedItemIds = {}
    ForEachBagItem(function(itemId)
        carriedItemIds[itemId] = true
    end)
    for _, lure in ipairs(LURES) do
        local lureItemId, skillBonus = lure[1], lure[2]
        if carriedItemIds[lureItemId] then
            local lureName = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(lureItemId)
            if lureName then
                return lureItemId, lureName, skillBonus
            end
        end
    end
    return nil
end

-- Your fishing skill and its maximum, or nil without Fishing.
local function GetFishingSkill()
    if not (GetProfessions and GetProfessionInfo) then
        return nil
    end
    local fishingIndex = select(4, GetProfessions())
    if not fishingIndex then
        return nil
    end
    local _, _, skillLevel, maximumSkill, _, _, _, skillModifier = GetProfessionInfo(fishingIndex)
    return skillLevel, maximumSkill, skillModifier
end

--------------------------------------------------------------------------------
-- The key: a secure "cast Fishing" button (casting is a protected action)
--------------------------------------------------------------------------------
local castFishingButton = CreateFrame("Button", "MentorFishingCastButton", UIParent, "SecureActionButtonTemplate")
castFishingButton:SetAttribute("type", "spell")
castFishingButton:SetAttribute("spell", FISHING_SPELL_NAME)
castFishingButton:RegisterForClicks("AnyUp", "AnyDown")
castFishingButton:Hide()                 -- only "clicked" through the key binding

-- A second secure button that puts a lure on the pole (a macro: use the
-- lure, then click the main hand). Its macro text is set out of combat.
local applyLureButton = CreateFrame("Button", "MentorFishingLureButton", UIParent, "SecureActionButtonTemplate")
applyLureButton:SetAttribute("type", "macro")
applyLureButton:RegisterForClicks("AnyUp", "AnyDown")
applyLureButton:Hide()

-- Owner of the override bindings, so only our own bindings are cleared.
local bindingOwnerFrame = CreateFrame("Frame", "MentorFishingBindingOwner", UIParent)

local function ApplyKeyBinding()
    if InCombatLockdown() then           -- bindings cannot change in combat; try again after
        isBindingUpdatePending = true
        return
    end
    isBindingUpdatePending = false
    ClearOverrideBindings(bindingOwnerFrame)
    if not isFishingModeOn then
        return
    end
    isLureKeyBound = false
    if isBobberOut then
        SetOverrideBinding(bindingOwnerFrame, true, GetFishingKey(), "INTERACTTARGET")
        return
    end
    -- No lure on the pole and one in your bags: this press puts it on.
    local _, lureName = FindBestLure()
    if IsAutoLureOn() and lureName and IsPoleEquipped() and not GetLureSecondsLeft() then
        applyLureButton:SetAttribute("macrotext", "/use " .. lureName .. "\n/use " .. MAIN_HAND_SLOT)
        SetOverrideBindingClick(bindingOwnerFrame, true, GetFishingKey(), applyLureButton:GetName(), "LeftButton")
        isLureKeyBound = true
        return
    end
    SetOverrideBindingClick(bindingOwnerFrame, true, GetFishingKey(), castFishingButton:GetName(), "LeftButton")
end

-- The key should change when a lure runs out or was just put on.
local function IsLureBindingOutdated()
    if not isFishingModeOn or isBobberOut then
        return false
    end
    local wantsLureKey = IsAutoLureOn() and FindBestLure() ~= nil and IsPoleEquipped() and not GetLureSecondsLeft()
    return wantsLureKey ~= isLureKeyBound
end

--------------------------------------------------------------------------------
-- Window
--------------------------------------------------------------------------------
local ROW_DEFINITIONS = {
    { key = "status",    label = "Status" },
    { key = "fishKey",   label = "Key" },
    { key = "skill",     label = "Skill" },
    { key = "rank",      label = "Rank" },
    { key = "lure",      label = "Lure" },
    -- Switch right in the window: small pools aren't worth a lure. The same
    -- setting as Settings > Put on a lure and /mentor fish lure.
    { key = "useLure",   label = "Use lures", toggle = {
        isOn = IsAutoLureOn,
        setOn = function(newValue)
            MentorDB.isFishingLureEnabled = newValue and true or false
            if not InCombatLockdown() then
                ApplyKeyBinding()
            end
        end,
        tooltip = "On: with no lure on the pole, the key puts your best lure on first. Off: the key only casts and reels in." } },
    { key = "quietWorld", label = "Only splash", toggle = {
        isOn = IsQuietWorldOn,
        setOn = function(newValue)
            MentorDB.isFishingQuietWorld = newValue and true or false
            ApplyQuietWorld()
        end,
        tooltip = "On: music, wind / ambience and NPC talk are muted while fishing, so you hear the splash. They come back when you stop." } },
    { key = "zoneSkill", label = "Here" },
    { key = "fishIn",    label = "Fish in" },
    { key = "catches",   label = "Catches" },
    { key = "lastCatch", label = "Last catch" },
}
local panel = Mentor.CreateInfoPanel("MentorFishingFrame", "One-key fishing", ROW_DEFINITIONS,
    "fishingPosition", { point = "CENTER", relativePoint = "CENTER", offsetX = 0, offsetY = -150 }, "Start fishing")
fishing.panel = panel

-- Rows shown while fishing mode is off: a smaller window.
local COMPACT_ROW_KEYS = { skill = true, rank = true, fishIn = true }

-- Skill with the lure (what counts for catching).
local function GetEffectiveFishingSkill()
    local skillLevel, _, skillModifier = GetFishingSkill()
    if not skillLevel then
        return nil
    end
    return skillLevel + ((skillModifier and skillModifier > 0) and skillModifier or 0)
end

-- Zones whose "no get-away" skill is the highest one you reach: where you
-- catch everything and still get the best fish for your skill. The other
-- faction's cities and starting zones are left out.
local OTHER_FACTION_CITIES = {
    Alliance = { Orgrimmar = true, ["Thunder Bluff"] = true, Undercity = true, Durotar = true, Mulgore = true, ["Tirisfal Glades"] = true },
    Horde = { ["Stormwind City"] = true, Ironforge = true, Darnassus = true, ["Elwynn Forest"] = true, ["Dun Morogh"] = true, Teldrassil = true },
}
local function GetSuggestedZones(effectiveSkill)
    local bestTier
    for _, tier in ipairs(ZONE_FISHING_TIERS) do
        if tier[1] <= effectiveSkill then
            bestTier = tier
        end
    end
    bestTier = bestTier or ZONE_FISHING_TIERS[1]
    local skipZones = OTHER_FACTION_CITIES[UnitFactionGroup and UnitFactionGroup("player") or ""] or {}
    local zoneNames = {}
    for _, zoneName in ipairs(bestTier[2]) do
        if not skipZones[zoneName] then
            table.insert(zoneNames, zoneName)
        end
    end
    return zoneNames, bestTier[1]
end

local function UpdateDisplay()
    if not panel:IsShown() then
        return
    end
    if panel.SetShownRows and panel.isCompact ~= not isFishingModeOn then
        panel.isCompact = not isFishingModeOn
        panel:SetShownRows(panel.isCompact and COMPACT_ROW_KEYS or nil)
    end
    local values = panel.values
    for _, switch in pairs(panel.switches) do
        switch:Refresh()       -- also after Settings or /mentor fish lure
    end
    if not isFishingModeOn then
        values.status:SetText(OFF_TEXT .. "Off|r")
    elseif isBobberOut then
        values.status:SetText(ON_TEXT .. "Bite? Press to reel in|r")
    elseif isLureKeyBound then
        values.status:SetText(ON_TEXT .. "Press for a lure|r")
    else
        values.status:SetText(ON_TEXT .. "Press to cast|r")
    end
    values.fishKey:SetText(GetFishingKey())

    -- Skill, with what the lure adds.
    local skillLevel, maximumSkill, skillModifier = GetFishingSkill()
    if skillLevel then
        local bonusText = (skillModifier and skillModifier > 0) and string.format(" |cff40ff40+%d|r", skillModifier) or ""
        values.skill:SetText(string.format("%d/%d%s", skillLevel, maximumSkill, bonusText))
        values.rank:SetText(RANK_BY_MAXIMUM_SKILL[maximumSkill] or "--")
    else
        values.skill:SetText(OFF_TEXT .. "Learn Fishing|r")
        values.rank:SetText("--")
    end

    local lureSecondsLeft = GetLureSecondsLeft()
    local _, bestLureName = FindBestLure()
    if lureSecondsLeft then
        values.lure:SetText(string.format("%d min left", math.ceil(lureSecondsLeft / 60)))
    elseif not IsAutoLureOn() then
        values.lure:SetText(OFF_TEXT .. "Off|r")
    elseif bestLureName then
        values.lure:SetText("|cffffd100Key: " .. bestLureName .. "|r")
    else
        values.lure:SetText(OFF_TEXT .. "None|r")
    end

    -- Is your skill enough for this zone, and where your skill fits.
    local effectiveSkill = GetEffectiveFishingSkill()
    local zoneName = GetRealZoneText and GetRealZoneText()
    local skillNeededHere = zoneName and SKILL_NEEDED_BY_ZONE[zoneName]
    if not (effectiveSkill and skillNeededHere) then
        values.zoneSkill:SetText("--")
    elseif effectiveSkill >= skillNeededHere then
        values.zoneSkill:SetText(string.format("%sOK|r |cffa6a6a6(needs %d)|r", ON_TEXT, skillNeededHere))
    else
        -- Some fish get away: how many you land, in %. Below the zone's
        -- lowest skill nothing bites.
        local lowestSkillHere = skillNeededHere - GETAWAY_SKILL_RANGE
        local landedPercent = effectiveSkill - lowestSkillHere + LANDED_PERCENT_AT_LOWEST
        if landedPercent > 0 then
            values.zoneSkill:SetText(string.format("|cffffd100%d%% landed|r |cffa6a6a6(%d)|r", landedPercent, skillNeededHere))
        else
            values.zoneSkill:SetText(string.format("|cffff6060Needs %d|r", lowestSkillHere))
        end
    end
    -- The first fitting zone, "+N" more in the window's tooltip.
    local suggestedZones = effectiveSkill and GetSuggestedZones(effectiveSkill) or {}
    if #suggestedZones > 0 then
        values.fishIn:SetText(suggestedZones[1] .. (#suggestedZones > 1 and string.format(" |cffa6a6a6+%d|r", #suggestedZones - 1) or ""))
    else
        values.fishIn:SetText("--")
    end

    -- Catches, and per hour once you have fished a few minutes.
    local catchesText = tostring(sessionCatchCount)
    local fishedSeconds = fishingModeStartTime and (GetTime() - fishingModeStartTime) or 0
    if fishedSeconds >= 300 and sessionCatchCount > 0 then
        catchesText = catchesText .. string.format(" |cffa6a6a6(%d an hour)|r", math.floor(sessionCatchCount / fishedSeconds * SECONDS_PER_HOUR + 0.5))
    end
    values.catches:SetText(catchesText)
    values.lastCatch:SetText(lastCatchText)
    panel.footerButton:SetText(isFishingModeOn and "Stop fishing" or "Start fishing")
end

function fishing.SetFishingMode(shouldBeOn)
    if InCombatLockdown() then
        Mentor.Print("Fishing mode can't be changed in combat.")
        return
    end
    if shouldBeOn and not IsActive() then
        Mentor.Print("Turn on One-key fishing under Settings first (or /mentor fishing on).")
        return
    end
    isFishingModeOn = shouldBeOn and true or false
    isBobberOut = false
    if isFishingModeOn then
        fishingModeStartTime = GetTime()
        if not EquipPole() then
            Mentor.Print("No fishing pole in your bags - get one from a fishing trainer or supplier.")
        end
        OverrideCVar("SoftTargetInteract", SOFT_INTERACT_ALWAYS)
        OverrideCVar("autoLootDefault", "1")
        OverrideCVar("Sound_EnableSFX", "1")
        OverrideCVar("Sound_SFXVolume", FISHING_SFX_VOLUME)
        OverrideCVar("Sound_MasterVolume", FISHING_MASTER_VOLUME)
        ApplyQuietWorld()
        Mentor.Print("Fishing mode on. Press " .. GetFishingKey() .. " to cast, and again to reel in.")
    else
        RestoreAllCVars()
        RestoreWeapons()
        fishingModeStartTime = nil
        Mentor.Print("Fishing mode off. Your weapons, sound and loot settings are back.")
    end
    ApplyKeyBinding()
    UpdateDisplay()
end

panel.footerButton:SetScript("OnClick", function()
    fishing.SetFishingMode(not isFishingModeOn)
end)

function fishing.IsFishingModeOn()
    return isFishingModeOn
end

function fishing.UpdateVisibility()
    local isWanted = IsActive()
    if isWanted and not panel:IsShown() then
        panel:RestorePosition()
        panel:Show()
        UpdateDisplay()
    elseif not isWanted and panel:IsShown() then
        if isFishingModeOn then
            fishing.SetFishingMode(false)    -- turning the feature off also ends fishing mode
        end
        panel:Hide()
    end
end

-- /mentor fish [key <KEY> | reset]
function fishing.HandleCommand(argument)
    local subCommand, value = (argument or ""):match("^%s*(%S*)%s*(.-)%s*$")
    subCommand = (subCommand or ""):lower()
    if subCommand == "" then
        fishing.SetFishingMode(not isFishingModeOn)
    elseif subCommand == "key" then
        if value == "" then
            Mentor.Print("Usage: /mentor fish key <KEY>, for example /mentor fish key F or /mentor fish key BUTTON3")
            return
        end
        if InCombatLockdown() then
            Mentor.Print("The fishing key can't be changed in combat.")
            return
        end
        MentorDB.fishingKey = value:upper()
        ApplyKeyBinding()
        UpdateDisplay()
        Mentor.Print("Fishing key: " .. MentorDB.fishingKey)
    elseif subCommand == "quiet" then
        -- /mentor fish quiet [on|off]: without on/off it switches.
        MentorDB.isFishingQuietWorld = value:lower() == "on" or (value == "" and not IsQuietWorldOn())
        ApplyQuietWorld()
        UpdateDisplay()
        Mentor.Print(IsQuietWorldOn() and "While fishing: music, ambience and NPC talk muted." or "While fishing: all sounds on.")
    elseif subCommand == "lure" then
        -- /mentor fish lure [on|off]: without on/off it switches.
        local wantsLure = value:lower() == "on" or (value == "" and not IsAutoLureOn())
        MentorDB.isFishingLureEnabled = wantsLure
        if not InCombatLockdown() then
            ApplyKeyBinding()
        end
        UpdateDisplay()
        Mentor.Print(wantsLure and "Lures on: the key puts your best lure on when the pole has none."
            or "Lures off: the key only casts and reels in.")
    elseif subCommand == "reset" then
        sessionCatchCount, lastCatchText = 0, "--"
        wipe(caughtThisSession)
        wipe(caughtItemOrder)
        UpdateDisplay()
        Mentor.Print("Catch counter reset.")
    else
        Mentor.Print("Usage: /mentor fish | fish key <KEY> | fish lure [on|off] | fish quiet [on|off] | fish reset")
    end
end

--------------------------------------------------------------------------------
-- Catches and events
--------------------------------------------------------------------------------
-- Counting catches: with auto loot the loot window often never opens, so
-- LOOT_OPENED alone missed fish. The loot is read at LOOT_READY (always
-- fires) or LOOT_OPENED, once per loot (until LOOT_CLOSED). It counts as a
-- catch when the game says it is fishing loot, or when the Fishing channel
-- ended just before (you clicked the bobber).
local FISHING_LOOT_SECONDS = 5
local lastFishingChannelEndTime = 0
local isCurrentLootCounted = false

-- True for a few seconds after a Fishing channel ended (you reeled in), in
-- or out of fishing mode: the loot that comes now is a catch.
function fishing.HasJustReeledIn()
    return GetTime() - lastFishingChannelEndTime <= FISHING_LOOT_SECONDS
end

local function IsCurrentLootFromFishing()
    if IsFishingLoot then
        local callOk, isFishingLoot = pcall(IsFishingLoot)
        if callOk and isFishingLoot == true then
            return true
        end
    end
    return GetTime() - lastFishingChannelEndTime <= FISHING_LOOT_SECONDS
end

local function RecordCatchFromLootWindow()
    local caughtItemNames = {}
    for lootSlotIndex = 1, GetNumLootItems() do
        local _, itemName, itemQuantity = GetLootSlotInfo(lootSlotIndex)
        if itemName then
            itemQuantity = (type(itemQuantity) == "number" and itemQuantity > 0) and itemQuantity or 1
            table.insert(caughtItemNames, itemQuantity > 1 and (itemName .. " x" .. itemQuantity) or itemName)
            local itemLink = GetLootSlotLink and GetLootSlotLink(lootSlotIndex)
            local itemId = itemLink and tonumber(itemLink:match("item:(%d+)"))
            if itemId then
                if not caughtThisSession[itemId] then
                    caughtThisSession[itemId] = { name = itemName, count = 0 }
                    table.insert(caughtItemOrder, itemId)
                end
                caughtThisSession[itemId].count = caughtThisSession[itemId].count + itemQuantity
            end
        end
    end
    if #caughtItemNames > 0 then
        isCurrentLootCounted = true
        sessionCatchCount = sessionCatchCount + 1
        lastCatchText = table.concat(caughtItemNames, ", ")
    end
end

-- What one caught item is worth: market price, a price you saw on the
-- auction house, or the vendor price.
local function GetCatchValue(itemId)
    local marketPrice = Mentor.MarketPrices and Mentor.MarketPrices.GetPrice(itemId)
    if marketPrice then
        return marketPrice
    end
    local rememberedPrice = Mentor.AuctionUpgrades and Mentor.AuctionUpgrades.GetRememberedPrice(itemId)
    if rememberedPrice then
        return rememberedPrice
    end
    local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    return getInfo and select(11, getInfo(itemId)) or 0
end

-- Hovering the window: what you caught this session and what it is worth.
panel:EnableMouse(true)
panel:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    local effectiveSkill = GetEffectiveFishingSkill()
    if effectiveSkill then
        local suggestedZones, tierSkill = GetSuggestedZones(effectiveSkill)
        GameTooltip:AddLine(string.format("Fish in (no fish get away from skill %d)", tierSkill), 1, 0.82, 0)
        GameTooltip:AddLine(table.concat(suggestedZones, ", "), 1, 1, 1, true)
        GameTooltip:AddLine(" ")
    end
    GameTooltip:AddLine("Caught this session", 1, 0.82, 0)
    if #caughtItemOrder == 0 then
        GameTooltip:AddLine("Nothing yet.", 0.65, 0.65, 0.65)
    end
    local FormatMoney = Mentor.FormatMoneyWithIcons or function(copper) return tostring(copper) end
    local totalValue = 0
    for _, itemId in ipairs(caughtItemOrder) do
        local caughtItem = caughtThisSession[itemId]
        local itemValue = (GetCatchValue(itemId) or 0) * caughtItem.count
        totalValue = totalValue + itemValue
        GameTooltip:AddDoubleLine(caughtItem.name .. " x" .. caughtItem.count, itemValue > 0 and FormatMoney(itemValue) or "--",
            1, 1, 1, 1, 1, 1)
    end
    if totalValue > 0 then
        GameTooltip:AddDoubleLine("Worth in all", FormatMoney(totalValue), 1, 0.82, 0, 1, 1, 1)
        GameTooltip:AddLine("Auction house prices you have seen, else the vendor price.", 0.65, 0.65, 0.65, true)
    end
    GameTooltip:Show()
end)
panel:SetScript("OnLeave", function() GameTooltip:Hide() end)

-- A chat warning when the lure has a minute left (once per lure).
local function CheckLureWarning()
    local lureSecondsLeft = GetLureSecondsLeft()
    if not (isFishingModeOn and lureSecondsLeft and IsAutoLureOn()) then
        hasWarnedAboutLure = false
        return
    end
    if lureSecondsLeft > LURE_WARNING_SECONDS then
        hasWarnedAboutLure = false
    elseif not hasWarnedAboutLure then
        hasWarnedAboutLure = true
        Mentor.Print("Your lure runs out in under a minute - the key puts a new one on when it is gone.")
        if PlaySound and SOUNDKIT and SOUNDKIT.RAID_WARNING then
            PlaySound(SOUNDKIT.RAID_WARNING)
        end
    end
end

local function IsFishingSpell(spellId)
    return spellId and GetSpellNameById(spellId) == FISHING_SPELL_NAME
end

local eventFrame = CreateFrame("Frame")
for _, eventName in ipairs({ "PLAYER_LOGIN", "LOOT_READY", "LOOT_OPENED", "LOOT_CLOSED",
    "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_LOGOUT" }) do
    pcall(eventFrame.RegisterEvent, eventFrame, eventName)
end
if eventFrame.RegisterUnitEvent then
    eventFrame:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_START", "player")
    eventFrame:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player")
end
eventFrame:SetScript("OnEvent", function(_, eventName, ...)
    if eventName == "PLAYER_LOGIN" then
        fishing.UpdateVisibility()
    elseif eventName == "UNIT_SPELLCAST_CHANNEL_START" or eventName == "UNIT_SPELLCAST_CHANNEL_STOP" then
        local _, _, spellId = ...
        if eventName == "UNIT_SPELLCAST_CHANNEL_STOP" and IsFishingSpell(spellId) then
            lastFishingChannelEndTime = GetTime()
        end
        if isFishingModeOn and IsFishingSpell(spellId) then
            isBobberOut = eventName == "UNIT_SPELLCAST_CHANNEL_START"
            ApplyKeyBinding()
            UpdateDisplay()
        end
    elseif eventName == "LOOT_READY" or eventName == "LOOT_OPENED" then
        if isFishingModeOn and not isCurrentLootCounted and IsCurrentLootFromFishing() then
            RecordCatchFromLootWindow()
            UpdateDisplay()
        end
    elseif eventName == "LOOT_CLOSED" then
        isCurrentLootCounted = false
    elseif eventName == "PLAYER_REGEN_DISABLED" then
        -- Combat: give the key back so it works normally while fighting
        -- (this fires just before the lockdown, so clearing is still allowed),
        -- and take your weapons back out (weapons can be swapped in combat).
        if isFishingModeOn then
            ClearOverrideBindings(bindingOwnerFrame)
            isBindingUpdatePending = true
            if weaponsBeforeFishing then
                RestoreWeapons()
                isPoleWantedAfterCombat = true
            end
        end
    elseif eventName == "PLAYER_REGEN_ENABLED" then
        if isBindingUpdatePending then
            isBobberOut = false
            -- Back to fishing after the fight: the pole goes back in your hands.
            if isFishingModeOn and isPoleWantedAfterCombat then
                isPoleWantedAfterCombat = false
                EquipPole()
            end
            ApplyKeyBinding()
            UpdateDisplay()
        end
    elseif eventName == "PLAYER_LOGOUT" then
        if isFishingModeOn then
            RestoreAllCVars()             -- never leave the boosted sound / auto loot behind
            RestoreWeapons()
        end
    end
end)

local secondsSinceRefresh = 0
eventFrame:SetScript("OnUpdate", function(_, elapsedSeconds)
    secondsSinceRefresh = secondsSinceRefresh + elapsedSeconds
    if secondsSinceRefresh >= REFRESH_INTERVAL_SECONDS then
        secondsSinceRefresh = 0
        if not InCombatLockdown() then
            fishing.UpdateVisibility()
            -- A lure ran out or was put on: the key changes between "lure" and "cast".
            if IsLureBindingOutdated() then
                ApplyKeyBinding()
            end
            CheckLureWarning()
            UpdateDisplay()
        end
    end
end)
