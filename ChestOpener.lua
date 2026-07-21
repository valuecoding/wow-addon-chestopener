local ADDON_NAME = ...

local ChestOpener = CreateFrame("Frame", ADDON_NAME .. "Frame")

local DIRECT_ITEM_IDS = {
    [258534] = true, -- Illustrious Contender's Strongbox
    [224556] = true, -- Glorious Contender's Strongbox
    [224557] = true, -- Field Medic's Hazard Payout
    [262662] = true, -- Thalassian Distinguishment
    [225739] = true, -- Algari Distinguishment
    [203724] = true, -- older field medic token compatibility
}

local ENGLISH_NAME_PARTS = {
    "contender's strongbox",
    "hazard payout",
    "distinguishment",
}

local GERMAN_NAME_PARTS = {
    "schliesskassette",
    "gefahrenzulage",
    "auszeichnung",
}

local function Print(message)
    DEFAULT_CHAT_FRAME:AddMessage("|cff33ff99ChestOpener|r " .. message)
end

local function GetMaxBagIndex()
    return NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4
end

local function GetBagItemID(bagID, slotIndex, itemInfo)
    if itemInfo and itemInfo.itemID then
        return itemInfo.itemID
    end

    local itemLink = (itemInfo and itemInfo.hyperlink) or C_Container.GetContainerItemLink(bagID, slotIndex)
    if not itemLink then
        return nil
    end

    return GetItemInfoInstant(itemLink)
end

local function GetBagItemName(itemID, itemInfo)
    if itemInfo and itemInfo.hyperlink then
        local itemName = GetItemInfo(itemInfo.hyperlink)
        if itemName then
            return itemName
        end
    end

    if itemID then
        local itemName = GetItemInfo(itemID)
        if itemName then
            return itemName
        end
    end

    return nil
end

local function NormalizeText(text)
    if not text or text == "" then
        return ""
    end

    local normalized = strlower(text)
    normalized = normalized:gsub(string.char(195, 164), "ae")
    normalized = normalized:gsub(string.char(195, 182), "oe")
    normalized = normalized:gsub(string.char(195, 188), "ue")
    normalized = normalized:gsub(string.char(195, 159), "ss")

    return normalized
end

local function NameMatches(itemName)
    if not itemName or itemName == "" then
        return false
    end

    local normalized = NormalizeText(itemName)

    for _, part in ipairs(ENGLISH_NAME_PARTS) do
        if normalized:find(part, 1, true) then
            return true
        end
    end

    for _, part in ipairs(GERMAN_NAME_PARTS) do
        if normalized:find(part, 1, true) then
            return true
        end
    end

    return false
end

local function IsRelevantItem(bagID, slotIndex, itemInfo)
    if not itemInfo or itemInfo.isLocked then
        return false
    end

    local itemID = GetBagItemID(bagID, slotIndex, itemInfo)
    if itemID and DIRECT_ITEM_IDS[itemID] then
        return true
    end

    local itemName = GetBagItemName(itemID, itemInfo)
    return NameMatches(itemName)
end

local function FindNextRelevantItem()
    for bagID = 0, GetMaxBagIndex() do
        local slotCount = C_Container.GetContainerNumSlots(bagID)
        for slotIndex = 1, slotCount do
            local itemInfo = C_Container.GetContainerItemInfo(bagID, slotIndex)
            if IsRelevantItem(bagID, slotIndex, itemInfo) then
                return bagID, slotIndex
            end
        end
    end

    return nil
end

function ChestOpener:QueueScan(delaySeconds)
    if not self.enabled or self.scanQueued then
        return
    end

    self.scanQueued = true

    C_Timer.After(delaySeconds or 0.10, function()
        self.scanQueued = false
        self:RunScan()
    end)
end

function ChestOpener:RunScan()
    if not self.enabled then
        return
    end

    if InCombatLockdown() then
        self.resumeAfterCombat = true
        return
    end

    if self.isOpening then
        self.scanPending = true
        return
    end

    local bagID, slotIndex = FindNextRelevantItem()
    if not bagID then
        return
    end

    self.isOpening = true
    C_Container.UseContainerItem(bagID, slotIndex)

    C_Timer.After(0.35, function()
        self.isOpening = false

        if self.scanPending then
            self.scanPending = false
        end

        self:QueueScan(0.08)
    end)
end

local function HandleSlashCommand(message)
    local command = strtrim(strlower(message or ""))

    if command == "off" then
        ChestOpener.enabled = false
        Print("deaktiviert.")
        return
    end

    if command == "on" then
        ChestOpener.enabled = true
        Print("aktiviert.")
        ChestOpener:QueueScan(0.05)
        return
    end

    ChestOpener:QueueScan(0.05)
end

function ChestOpener:OnEvent(eventName)
    if eventName == "PLAYER_LOGIN" then
        self.enabled = true

        SLASH_CHESTOPENER1 = "/co"
        SLASH_CHESTOPENER2 = "/chestopener"
        SlashCmdList.CHESTOPENER = HandleSlashCommand
        return
    end

    if eventName == "PLAYER_REGEN_ENABLED" then
        if self.resumeAfterCombat then
            self.resumeAfterCombat = false
            self:QueueScan(0.10)
        end
        return
    end

    if eventName == "BAG_UPDATE_DELAYED" then
        self:QueueScan(0.10)
    end
end

ChestOpener:SetScript("OnEvent", function(_, eventName, ...)
    ChestOpener:OnEvent(eventName, ...)
end)

ChestOpener:RegisterEvent("PLAYER_LOGIN")
ChestOpener:RegisterEvent("PLAYER_REGEN_ENABLED")
ChestOpener:RegisterEvent("BAG_UPDATE_DELAYED")
