-- Button zum Öffnen aller Kisten im Taschenfenster
local function CreateChestOpenerButton()
    local parent = BackpackFrame
    if _G.ContainerFrameCombinedBags and _G.ContainerFrameCombinedBags:IsShown() then
        parent = _G.ContainerFrameCombinedBags
    elseif _G.ContainerFrameCombinedBags then
        parent = _G.ContainerFrameCombinedBags
    end
    local btn = CreateFrame("Button", "ChestOpenerButton", parent, "UIPanelButtonTemplate")
    btn:SetSize(120, 22)
    btn:SetText("Kisten öffnen")
    btn:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -35, -30)
    btn:SetScript("OnClick", OpenAllChests)
    btn:SetFrameStrata("HIGH")
end

local CHESTOPENER_CHESTS = {
    [224556] = true, -- Glorious Contender's Strongbox
    [224557] = true, -- Field Medic's Hazard Payout (korrigierte ID)
    -- Hier können weitere ItemIDs von Kisten eingetragen werden
}

local function IsChest(itemID)
    if next(CHESTOPENER_CHESTS) == nil then
        local itemClass, itemSubClass = select(6, GetItemInfoInstant(itemID))
        return itemClass == 1
    end
    return CHESTOPENER_CHESTS[itemID]
end

local function OpenNextChest()
    if InCombatLockdown() then return end
    for bag = 0, NUM_BAG_SLOTS do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local itemID = C_Container.GetContainerItemID(bag, slot)
            if itemID and IsChest(itemID) then
                print("[ChestOpener] Öffne Kiste in Tasche "..bag..", Slot "..slot)
                C_Container.UseContainerItem(bag, slot)
                C_Timer.After(0.1, OpenNextChest)
                return
            end
        end
    end
end

local f = CreateFrame("Frame")
f:RegisterEvent("BAG_UPDATE_DELAYED")
f:RegisterEvent("PLAYER_LOGIN")

f:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_LOGIN" then
        -- Initialisierung, falls nötig
    elseif event == "BAG_UPDATE_DELAYED" then
        OpenNextChest()
    end
end) 