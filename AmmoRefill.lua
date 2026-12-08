--------------------------------------------------------------------------------
-- Mentor - AmmoRefill.lua
-- Hunters: at a vendor that sells your ammo, a "Fill quiver" button above
-- the vendor window buys exactly what fits in your quiver or ammo pouch.
--
-- Which ammo:
--   * your ranged weapon decides the kind: bows and crossbows use arrows,
--     guns use bullets (thrown weapons and wands use none)
--   * the ammo you have equipped, when the vendor sells it; otherwise the best
--     ammo of that kind the vendor sells that you can use (highest level)
-- How much:
--   * the free room in your quiver / ammo pouch (empty slots and the rest of
--     stacks of that ammo already in it)
--   * no quiver or pouch: enough to carry ONE_BAG_FALLBACK_AMOUNT in your bags
--   * never more than you can pay
-- Buying happens in steps of one stack (a vendor sells at most one stack per
-- purchase), a moment apart so the server keeps up.
-- Setting: Settings > Gold > Fill quiver at vendors (MentorDB.isAmmoRefillEnabled).
--------------------------------------------------------------------------------

local _, Mentor = ...

local ammoRefill = {}
Mentor.AmmoRefill = ammoRefill

local ITEM_CLASS_WEAPON, ITEM_CLASS_PROJECTILE = 2, 6
local PROJECTILE_ARROW, PROJECTILE_BULLET = 2, 3
-- Ranged weapon subclass -> the projectile it shoots.
local AMMO_KIND_BY_WEAPON_SUBCLASS = { [2] = PROJECTILE_ARROW, [18] = PROJECTILE_ARROW, [3] = PROJECTILE_BULLET }
-- Bag family bits: quivers hold arrows, ammo pouches hold bullets.
local BAG_FAMILY_BY_AMMO_KIND = { [PROJECTILE_ARROW] = 1, [PROJECTILE_BULLET] = 2 }
local RANGED_SLOT = 18
local FIRST_BAG, LAST_BAG = 1, NUM_BAG_SLOTS or 4
local ONE_BAG_FALLBACK_AMOUNT = 1000      -- without a quiver: carry this much in normal bags
local SECONDS_BETWEEN_PURCHASES = 0.3

local refillButton
local isBuying = false

local function IsEnabled()
    if not MentorDB or MentorDB.isAmmoRefillEnabled == false then
        return false
    end
    return select(2, UnitClass("player")) == "HUNTER"
end

local function GetItemClassInfo(itemLinkOrId)
    local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    if not (getInfo and itemLinkOrId) then
        return nil
    end
    local itemName, _, _, _, requiredLevel, _, _, stackSize, _, _, _, classId, subclassId = getInfo(itemLinkOrId)
    return itemName, requiredLevel, stackSize, classId, subclassId
end

-- Arrows or bullets for your ranged weapon, or nil.
local function GetAmmoKind()
    local _, _, _, classId, subclassId = GetItemClassInfo(GetInventoryItemLink("player", RANGED_SLOT))
    if classId ~= ITEM_CLASS_WEAPON then
        return nil
    end
    return AMMO_KIND_BY_WEAPON_SUBCLASS[subclassId]
end

local function GetEquippedAmmoId()
    local slotFound, ammoSlot = pcall(GetInventorySlotInfo, "AmmoSlot")
    if slotFound and ammoSlot then
        return GetInventoryItemID("player", ammoSlot)
    end
    return nil
end

local function GetItemIdFromLink(itemLink)
    return itemLink and tonumber(itemLink:match("item:(%d+)"))
end

-- The vendor's ammo for you: { index, itemId, name, stackSize, pricePerItem },
-- or nil when this vendor sells none you can use.
local function FindAmmoOnVendor(ammoKind)
    local equippedAmmoId = GetEquippedAmmoId()
    local playerLevel = UnitLevel("player") or 1
    local bestOffer
    for merchantIndex = 1, (GetMerchantNumItems and GetMerchantNumItems() or 0) do
        local itemLink = GetMerchantItemLink(merchantIndex)
        local itemName, requiredLevel, stackSize, classId, subclassId = GetItemClassInfo(itemLink)
        if classId == ITEM_CLASS_PROJECTILE and subclassId == ammoKind and (requiredLevel or 0) <= playerLevel then
            local _, _, bundlePrice, bundleQuantity = GetMerchantItemInfo(merchantIndex)
            local offer = {
                index = merchantIndex, itemId = GetItemIdFromLink(itemLink), name = itemName,
                stackSize = stackSize or 200, requiredLevel = requiredLevel or 0,
                pricePerItem = (bundlePrice or 0) / math.max(1, bundleQuantity or 1),
            }
            if offer.itemId == equippedAmmoId then
                return offer                    -- the ammo you use: always that
            end
            if not bestOffer or offer.requiredLevel > bestOffer.requiredLevel then
                bestOffer = offer
            end
        end
    end
    return bestOffer
end

-- How many of this ammo fit: free room in your quiver / pouch, or (without
-- one) up to ONE_BAG_FALLBACK_AMOUNT carried in your bags. Second value: true
-- when there is an ammo bag.
local function GetFreeAmmoRoom(offer, ammoKind)
    local container = C_Container
    if not container then
        return 0, false
    end
    local familyBit = BAG_FAMILY_BY_AMMO_KIND[ammoKind]
    local room, hasAmmoBag = 0, false
    local carriedCount, freeNormalSlots = 0, 0
    for bagIndex = 0, LAST_BAG do
        local _, bagFamily = container.GetContainerNumFreeSlots(bagIndex)
        local isAmmoBag = bagIndex >= FIRST_BAG and bagFamily and bagFamily ~= 0
            and bit and bit.band and bit.band(bagFamily, familyBit) ~= 0
        hasAmmoBag = hasAmmoBag or isAmmoBag
        for slotIndex = 1, container.GetContainerNumSlots(bagIndex) do
            local slotInfo = container.GetContainerItemInfo(bagIndex, slotIndex)
            if not slotInfo then
                if isAmmoBag then
                    room = room + offer.stackSize
                elseif (bagFamily or 0) == 0 then
                    freeNormalSlots = freeNormalSlots + 1
                end
            elseif slotInfo.itemID == offer.itemId then
                carriedCount = carriedCount + (slotInfo.stackCount or 0)
                if isAmmoBag then
                    room = room + math.max(0, offer.stackSize - (slotInfo.stackCount or 0))
                end
            end
        end
    end
    if hasAmmoBag then
        return room, true
    end
    local wanted = math.max(0, ONE_BAG_FALLBACK_AMOUNT - carriedCount)
    return math.min(wanted, freeNormalSlots * offer.stackSize), false
end

-- What the button would buy: offer, amount, cost, hasAmmoBag (or nil).
local function PlanRefill()
    local ammoKind = GetAmmoKind()
    if not ammoKind then
        return nil
    end
    local offer = FindAmmoOnVendor(ammoKind)
    if not offer or not offer.itemId then
        return nil
    end
    local room, hasAmmoBag = GetFreeAmmoRoom(offer, ammoKind)
    local money = GetMoney() or 0
    if offer.pricePerItem > 0 then
        room = math.min(room, math.floor(money / offer.pricePerItem))
    end
    return offer, room, math.ceil(room * offer.pricePerItem), hasAmmoBag
end

local function FormatNumber(number)
    return tostring(math.floor(number)):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
end

local function UpdateButton()
    if not refillButton then
        return
    end
    if isBuying then
        return
    end
    local offer, amount, cost, hasAmmoBag
    if IsEnabled() and MerchantFrame and MerchantFrame:IsShown() then
        offer, amount, cost, hasAmmoBag = PlanRefill()
    end
    if not offer then
        refillButton:Hide()
        return
    end
    refillButton.offer, refillButton.amount, refillButton.cost, refillButton.hasAmmoBag = offer, amount, cost, hasAmmoBag
    local buttonLabel = hasAmmoBag and "Fill quiver" or "Buy ammo"
    if amount > 0 then
        refillButton:SetText(string.format("%s: %s %s", buttonLabel, FormatNumber(amount), offer.name or "ammo"))
        refillButton:Enable()
    else
        refillButton:SetText(buttonLabel .. ": full")
        refillButton:Disable()
    end
    refillButton:SetWidth(math.max(160, (refillButton:GetFontString() and refillButton:GetFontString():GetStringWidth() or 140) + 30))
    refillButton:Show()
end

-- Buys `remaining` of the ammo, one stack per purchase.
local function BuyInSteps(merchantIndex, itemId, remaining, stackSize)
    if remaining <= 0 or not (MerchantFrame and MerchantFrame:IsShown()) then
        isBuying = false
        UpdateButton()
        return
    end
    -- The vendor row may have moved (another purchase, buyback): find the item again.
    if GetItemIdFromLink(GetMerchantItemLink(merchantIndex)) ~= itemId then
        isBuying = false
        UpdateButton()
        return
    end
    local maximumPerPurchase = GetMerchantItemMaxStack and GetMerchantItemMaxStack(merchantIndex) or stackSize
    local thisPurchase = math.min(remaining, stackSize, math.max(1, maximumPerPurchase or stackSize))
    BuyMerchantItem(merchantIndex, thisPurchase)
    C_Timer.After(SECONDS_BETWEEN_PURCHASES, function()
        BuyInSteps(merchantIndex, itemId, remaining - thisPurchase, stackSize)
    end)
end

local function OnRefillClick(clickedButton)
    local offer, amount, cost = clickedButton.offer, clickedButton.amount, clickedButton.cost
    if isBuying or not offer or (amount or 0) <= 0 then
        return
    end
    isBuying = true
    clickedButton:Disable()
    clickedButton:SetText("Buying ...")
    Mentor.Print(string.format("Buying %s %s for %s.", FormatNumber(amount), offer.name or "ammo",
        Mentor.FormatMoneyWithIcons and Mentor.FormatMoneyWithIcons(cost) or tostring(cost)))
    BuyInSteps(offer.index, offer.itemId, amount, offer.stackSize)
end

local function CreateRefillButton()
    if refillButton or not MerchantFrame then
        return
    end
    refillButton = CreateFrame("Button", "MentorAmmoRefillButton", MerchantFrame, "UIPanelButtonTemplate")
    refillButton:SetHeight(22)
    -- Just above the vendor window's top right corner.
    refillButton:SetPoint("BOTTOMRIGHT", MerchantFrame, "TOPRIGHT", -4, 2)
    refillButton:SetScript("OnClick", OnRefillClick)
    refillButton:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Mentor: ammo", 1, 0.82, 0)
        if self.offer then
            GameTooltip:AddLine(string.format("Buys %s %s for %s.", FormatNumber(self.amount or 0), self.offer.name or "ammo",
                Mentor.FormatMoneyWithIcons and Mentor.FormatMoneyWithIcons(self.cost or 0) or tostring(self.cost or 0)), 1, 1, 1, true)
            GameTooltip:AddLine(self.hasAmmoBag and "Exactly what fits in your quiver / ammo pouch (and what you can pay)."
                or string.format("You have no quiver or ammo pouch: enough to carry %s in your bags.", FormatNumber(ONE_BAG_FALLBACK_AMOUNT)),
                0.8, 0.8, 0.8, true)
        end
        GameTooltip:AddLine("Switch off: Settings > Gold > Fill quiver.", 0.6, 0.6, 0.6, true)
        GameTooltip:Show()
    end)
    refillButton:SetScript("OnLeave", function() GameTooltip:Hide() end)
    refillButton:Hide()
end

local eventFrame = CreateFrame("Frame")
for _, eventName in ipairs({ "MERCHANT_SHOW", "MERCHANT_UPDATE", "MERCHANT_CLOSED", "BAG_UPDATE_DELAYED",
    "PLAYER_MONEY", "GET_ITEM_INFO_RECEIVED" }) do
    eventFrame:RegisterEvent(eventName)
end
eventFrame:SetScript("OnEvent", function(_, eventName)
    if eventName == "MERCHANT_CLOSED" then
        isBuying = false
        if refillButton then
            refillButton:Hide()
        end
        return
    end
    if not (MerchantFrame and MerchantFrame:IsShown()) then
        return
    end
    CreateRefillButton()
    UpdateButton()      -- an error here is caught by the bug report (BugReport.lua)
end)

-- For Settings: hide or show the button at once.
function ammoRefill.Refresh()
    pcall(UpdateButton)
end
