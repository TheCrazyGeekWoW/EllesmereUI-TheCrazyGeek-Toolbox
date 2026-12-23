local _, ns = ...

-- Group inspection is enabled for supported raid equipment; announcements stay opt-in.
local GROUP_INSPECTION_ENABLED = true

local CATEGORY_ORDER = {
    "TELEPORT", "PERSONAL_EQUIPMENT",
}

local module = {
    title = ns.locale.MODULE_EQUIPMENT_REMINDER,
    defaults = {
        enabled = false,
        position = { point = "CENTER", relativePoint = "CENTER", x = 0, y = 0 },
        iconSize = 40,
        iconSpacing = 6,
        orientation = "horizontal",
        alpha = 1,
        showTooltips = true,
        showRestoreSetButton = true,
        groupCheck = true,
        automaticAnnouncements = false,
        announceInstance = true,
        announceRaid = true,
        announceRaidWarning = false,
        announcementMessage = "[Equipment Reminder] The following {count} players must equip {item}: {players}.",
        enabledCategories = {
            RAID = false, TELEPORT = true, PERSONAL_EQUIPMENT = true, TELEPORT_TABARD = false, FISHING_POLE = false,
            FISHING_ACCESSORY = false, MOVEMENT = false, FARMING = false, QUEST = false,
            ACHIEVEMENT = false, ENGINEERING = false, DISGUISE = false, SEASONAL = false, CUSTOM = false,
        },
        itemEnabled = {},
        customItems = {},
        equipmentSetByCharacter = {},
    },
}

local frame
local iconButtons = {}
local groupActionButtons = {}
local restoreSetButton
local eventFrame
local pendingInspects = {}
local inspectStates = {}
local activeInspectionItems = {}
local inspectListener
local inspectRequestToken = 0
local currentEncounterID
local scanGeneration = 0
local scanInProgress = false
local autoGroupScanTicker
local autoRangeCheckTicker
local AUTO_GROUP_SCAN_INTERVAL = 30
local AUTO_RANGE_CHECK_INTERVAL = 5
local lastGroupInspectionAtByItem = {}
local lastAnnouncedMissing
local lastInspectionInstance
local pendingCustomItems = {}
local requestedItemData = {}
local pendingManualAnnouncement = false
local pendingManualGroupScan = false
local lastCombatEncounter
local CATEGORY_LABEL_KEYS = {
    RAID = "ER_CATEGORY_RAID", TELEPORT = "ER_CATEGORY_TELEPORT",
    PERSONAL_EQUIPMENT = "ER_CATEGORY_PERSONAL_EQUIPMENT",
    TELEPORT_TABARD = "ER_CATEGORY_TELEPORT_TABARD", FISHING_POLE = "ER_CATEGORY_FISHING_POLE",
    FISHING_ACCESSORY = "ER_CATEGORY_FISHING_ACCESSORY", MOVEMENT = "ER_CATEGORY_MOVEMENT",
    FARMING = "ER_CATEGORY_FARMING", QUEST = "ER_CATEGORY_QUEST",
    ACHIEVEMENT = "ER_CATEGORY_ACHIEVEMENT", ENGINEERING = "ER_CATEGORY_ENGINEERING",
    DISGUISE = "ER_CATEGORY_DISGUISE", SEASONAL = "ER_CATEGORY_SEASONAL", CUSTOM = "ER_CATEGORY_CUSTOM",
}

-- Instance IDs are used instead of localized names. The legacy raid associations remain beta data.
local RAID_REQUIREMENTS = {
    [235499] = { instanceIDs = { 1302 }, slot = 15 }, -- Reshii Wraps: Manaforge Omega
    [169223] = { instanceIDs = { 2217 }, encounterIDs = { 2337, 2344 }, slot = 15 }, -- Ashjra'kamas: Ny'alotha encounters
    [15138] = { instanceIDs = { 469 }, encounterIDs = { 617 }, slot = 15 }, -- Onyxia Scale Cloak: Nefarian
}

local function Settings()
    return ns:GetModuleSettings("EquipmentReminder")
end

local function IsCategoryEnabled(category)
    local settings = Settings()
    if category == "CUSTOM" then return settings.enabledCategories.CUSTOM ~= false end
    return settings.enabledCategories[category] ~= false
end

local function IsItemEnabled(itemID, category)
    local settings = Settings()
    local override = settings.itemEnabled[tostring(itemID)]
    if override ~= nil then return override end
    return IsCategoryEnabled(category)
end

local function IsTeleportItem(itemID)
    local entry = ns.EquipmentReminderCatalog[itemID]
    for _, category in ipairs(entry and entry.categories or {}) do
        if (category == "TELEPORT" or category == "TELEPORT_TABARD") and IsItemEnabled(itemID, category) then
            return true
        end
    end
    return false
end

local function CategoryForItem(itemID)
    local entry = ns.EquipmentReminderCatalog[itemID]
    if entry then
        for _, category in ipairs(entry.categories) do
            if IsItemEnabled(itemID, category) then return category end
        end
    end
    if Settings().customItems[tostring(itemID)] and IsCategoryEnabled("CUSTOM")
        and IsItemEnabled(itemID, "CUSTOM") then
        return "CUSTOM"
    end
end

local function HasItemEquipped(itemID, unit)
    for slot = 1, 19 do
        if GetInventoryItemID(unit or "player", slot) == itemID then return true, slot end
    end
    return false
end

local function GetInstanceID()
    if type(GetInstanceInfo) ~= "function" then return nil end
    local _, _, _, _, _, _, _, instanceID = GetInstanceInfo()
    return instanceID
end

local function InRequiredContext(itemID, instanceID, encounterID)
    local rule = RAID_REQUIREMENTS[itemID]
    if not rule or not instanceID then return false end
    local instanceMatches = false
    for _, allowedID in ipairs(rule.instanceIDs or {}) do
        if instanceID == allowedID then instanceMatches = true; break end
    end
    if not instanceMatches then return false end
    if rule.encounterIDs then
        for _, allowedID in ipairs(rule.encounterIDs) do
            if encounterID == allowedID then return true end
        end
        return false
    end
    return true
end

local function GetItemIcon(itemID)
    if C_Item and C_Item.GetItemInfoInstant then
        local _, _, _, _, icon = C_Item.GetItemInfoInstant(itemID)
        if icon then return icon end
    end
    if C_Item and C_Item.RequestLoadItemDataByID and not requestedItemData[itemID] then
        requestedItemData[itemID] = true
        C_Item.RequestLoadItemDataByID(itemID)
    end
    return "Interface\\Icons\\INV_Misc_QuestionMark"
end

local function GetItemName(itemID)
    local name
    if C_Item and C_Item.GetItemInfo then name = C_Item.GetItemInfo(itemID) end
    if not name and GetItemInfo then name = GetItemInfo(itemID) end
    if not name and C_Item and C_Item.RequestLoadItemDataByID and not requestedItemData[itemID] then
        requestedItemData[itemID] = true
        C_Item.RequestLoadItemDataByID(itemID)
    end
    return name or ("Item " .. tostring(itemID))
end

local function GetCharacterEquipmentSetMap()
    local settings = Settings()
    if type(settings.equipmentSetByCharacter) ~= "table" then
        settings.equipmentSetByCharacter = {}
    end
    local characterKey = UnitGUID("player") or UnitName("player") or "player"
    return settings.equipmentSetByCharacter, characterKey
end

local function ReadEquipmentSet(setID)
    if not (C_EquipmentSet and C_EquipmentSet.GetEquipmentSetInfo and setID) then return nil end
    local ok, name, icon, _, isEquipped = pcall(C_EquipmentSet.GetEquipmentSetInfo, setID)
    if not ok or not name then return nil end
    return { id = setID, name = name, icon = icon, isEquipped = isEquipped == true }
end

local function GetRememberedEquipmentSet(preferSpecialization)
    if not (C_EquipmentSet and C_EquipmentSet.CanUseEquipmentSets
        and C_EquipmentSet.GetEquipmentSetIDs and C_EquipmentSet.GetEquipmentSetInfo) then
        return nil
    end
    local canUseOK, canUse = pcall(C_EquipmentSet.CanUseEquipmentSets)
    if not canUseOK or not canUse then return nil end

    local map, characterKey = GetCharacterEquipmentSetMap()
    local function AssignedSet()
        if not (GetSpecialization and C_EquipmentSet.GetEquipmentSetForSpec) then return nil end
        local specIndex = GetSpecialization()
        if not specIndex then return nil end
        local ok, setID = pcall(C_EquipmentSet.GetEquipmentSetForSpec, specIndex)
        if ok and setID and setID > 0 then return ReadEquipmentSet(setID) end
    end

    if preferSpecialization then
        local assigned = AssignedSet()
        if assigned then
            map[characterKey] = assigned.id
            return assigned
        end
    end

    local idsOK, setIDs = pcall(C_EquipmentSet.GetEquipmentSetIDs)
    if idsOK and type(setIDs) == "table" then
        for _, setID in ipairs(setIDs) do
            local setInfo = ReadEquipmentSet(setID)
            if setInfo and setInfo.isEquipped then
                map[characterKey] = setID
                return setInfo
            end
        end
    end

    local rememberedID = map[characterKey]
    local remembered = rememberedID and ReadEquipmentSet(rememberedID)
    if remembered then return remembered end
    map[characterKey] = nil

    local assigned = AssignedSet()
    if assigned then
        map[characterKey] = assigned.id
        return assigned
    end
end

local function SavePosition()
    if not frame then return end
    local point, _, relativePoint, x, y = frame:GetPoint(1)
    Settings().position = {
        point = point or "CENTER", relativePoint = relativePoint or "CENTER", x = x or 0, y = y or 0,
    }
end

local function AddAlert(alerts, itemID, kind, slot)
    if not alerts[itemID] then
        alerts[itemID] = { itemID = itemID, kind = kind, slot = slot, statuses = {} }
    end
    return alerts[itemID]
end

local function ScanEquippedItems()
    local alerts = {}
    local instanceID = GetInstanceID()
    local equipped = {}

    -- Character equipment only: profession equipment and bags are intentionally excluded.
    for slot = 1, 19 do
        local itemID = GetInventoryItemID("player", slot)
        if itemID then equipped[itemID] = slot end
    end

    for itemID, categoryData in pairs(ns.EquipmentReminderCatalog) do
        local category = CategoryForItem(itemID)
        if category and equipped[itemID] then
            if categoryData.alertMode ~= "CONTEXT_PENDING" then
                AddAlert(alerts, itemID, "equipped", equipped[itemID])
            elseif RAID_REQUIREMENTS[itemID] and not InRequiredContext(itemID, instanceID, currentEncounterID) then
                AddAlert(alerts, itemID, "equipped", equipped[itemID])
            end
        end
    end

    for rawID in pairs(Settings().customItems) do
        local itemID = tonumber(rawID)
        if itemID and not ns.EquipmentReminderCatalog[itemID] and CategoryForItem(itemID) and equipped[itemID] then
            AddAlert(alerts, itemID, "custom", equipped[itemID])
        end
    end

    local poleCategoryEnabled = IsCategoryEnabled("FISHING_POLE")
    if poleCategoryEnabled and C_Item and C_Item.GetItemInfoInstant and Enum and Enum.ItemClass and Enum.ItemWeaponSubclass then
        for _, slot in ipairs({ 16, 17 }) do
            local itemID = GetInventoryItemID("player", slot)
            if itemID then
                local ok, _, _, _, _, _, classID, subclassID = pcall(C_Item.GetItemInfoInstant, itemID)
                if ok and classID == Enum.ItemClass.Weapon and subclassID == Enum.ItemWeaponSubclass.Fishingpole then
                    AddAlert(alerts, itemID, "fishingPole", slot)
                end
            end
        end
    end

    for itemID, rule in pairs(RAID_REQUIREMENTS) do
        local catalogEntry = ns.EquipmentReminderCatalog[itemID]
        if catalogEntry and CategoryForItem(itemID) and InRequiredContext(itemID, instanceID, currentEncounterID)
            and (not equipped[itemID] or IsInGroup()) then
            local alert = AddAlert(alerts, itemID, "required", rule.slot)
            alert.selfMissing = not equipped[itemID]
        end
    end

    return alerts, instanceID, equipped
end

local function UnitTokens()
    local units = {}
    if IsInRaid() then
        units[#units + 1] = "player"
        local playerGUID = UnitGUID("player")
        for index = 1, GetNumGroupMembers() do
            local unit = "raid" .. index
            if UnitGUID(unit) ~= playerGUID then units[#units + 1] = unit end
        end
    elseif IsInGroup() then
        units[#units + 1] = "player"
        for index = 1, GetNumGroupMembers() - 1 do units[#units + 1] = "party" .. index end
    else
        units[1] = "player"
    end
    return units
end

local function IsWithinInspectRange(unit, guid)
    if type(CheckInteractDistance) ~= "function" then return true end
    local guidOK, guidResult = pcall(CheckInteractDistance, guid, 1)
    if guidOK and guidResult then return true end
    local unitOK, unitResult = pcall(CheckInteractDistance, unit, 1)
    if unitOK then return not not unitResult end
    return guidOK and not not guidResult
end

local function CanInspectGroupUnit(unit, guid)
    if not guid or not UnitExists(unit) or type(CanInspect) ~= "function" then return false end
    if not IsWithinInspectRange(unit, guid) then return false end
    local unitOK, unitResult = pcall(CanInspect, unit)
    if unitOK and unitResult then return true, unit end
    local guidOK, guidResult = pcall(CanInspect, guid)
    if guidOK and guidResult then return true, guid end
    return false
end

local function RequiredItemsInContext(instanceID, encounterID)
    local required = {}
    encounterID = encounterID or currentEncounterID
    for itemID, rule in pairs(RAID_REQUIREMENTS) do
        if InRequiredContext(itemID, instanceID, encounterID) and CategoryForItem(itemID) then
            required[itemID] = rule
        end
    end
    return required
end

local function RequiredItemsInInstance(instanceID)
    local required = {}
    for itemID, rule in pairs(RAID_REQUIREMENTS) do
        local matchesInstance = false
        for _, allowedID in ipairs(rule.instanceIDs or {}) do
            if instanceID == allowedID then matchesInstance = true; break end
        end
        if matchesInstance and CategoryForItem(itemID) then required[itemID] = rule end
    end
    return required
end

local function AllRequiredItems()
    local required = {}
    for itemID, rule in pairs(RAID_REQUIREMENTS) do
        if CategoryForItem(itemID) then required[itemID] = rule end
    end
    return required
end

local function HasConfirmedAllItemsEquipped(guid, requiredItems)
    if not guid then return false end
    for itemID in pairs(requiredItems) do
        local state = inspectStates[itemID] and inspectStates[itemID][guid]
        if state ~= "equipped" then return false end
    end
    return true
end

local function GetNewInspectableGroupUnits(requiredItems)
    local units = {}
    for _, unit in ipairs(UnitTokens()) do
        if unit ~= "player" then
            local guid = UnitGUID(unit)
            if not HasConfirmedAllItemsEquipped(guid, requiredItems) and CanInspectGroupUnit(unit, guid) then
                units[#units + 1] = { unit = unit }
            end
        end
    end
    return units
end

local function SetGroupStatuses(alerts)
    for itemID, alert in pairs(alerts) do
        if RAID_REQUIREMENTS[itemID] then
            local states = inspectStates[itemID] or {}
            alert.statuses = states
            alert.groupPending = false
            local groupNeedsAlert = false
            for _, unit in ipairs(UnitTokens()) do
                local guid = UnitGUID(unit)
                local status = unit == "player" and (alert.selfMissing and "missing" or "equipped")
                    or (guid and states[guid]) or "unknown"
                if unit ~= "player" and status ~= "equipped" then groupNeedsAlert = true end
                if unit ~= "player" and status == "unknown" then alert.groupPending = true end
            end
            if alert.kind == "required" and not alert.selfMissing and not groupNeedsAlert then
                alerts[itemID] = nil
            end
        end
    end
end

local function CreateIcon(index)
    local button = CreateFrame("Button", nil, frame, "BackdropTemplate,InsecureActionButtonTemplate")
    button:SetSize(40, 40)
    button:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    button:SetBackdropColor(0.02, 0.025, 0.04, 0.95)
    button:SetBackdropBorderColor(0.15, 0.18, 0.25, 1)
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetPoint("TOPLEFT", 2, -2)
    button.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    button:RegisterForClicks("LeftButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetScript("OnDragStart", function()
        if IsShiftKeyDown() and frame then frame:StartMoving() end
    end)
    button:SetScript("OnDragStop", function()
        if frame then frame:StopMovingOrSizing(); SavePosition() end
    end)
    button:SetScript("OnEnter", function(self)
        if Settings().showTooltips == false or not self.itemID then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(GetItemName(self.itemID))
        GameTooltip:AddLine(ns.locale.ER_MOVE_HINT, 0.7, 0.75, 0.85, true)
        if self.alert and self.alert.kind == "fishingPole" then
            GameTooltip:AddLine(ns.locale.ER_FISHING_POLE_REMINDER, 1, 0.82, 0, true)
        elseif self.alert and self.itemID and RAID_REQUIREMENTS[self.itemID]
            and GROUP_INSPECTION_ENABLED
            and IsInGroup()
            and CategoryForItem(self.itemID) then
            local equipped, missing, unknown = {}, {}, {}
            for _, unit in ipairs(UnitTokens()) do
                local guid = UnitGUID(unit)
                local status = unit == "player" and (self.alert.selfMissing and "missing" or "equipped")
                    or (guid and (self.alert.statuses or {})[guid]) or "unknown"
                local name, realm = UnitName(unit)
                name = realm and realm ~= "" and (name .. "-" .. realm) or (name or unit)
                if status == "missing" then
                    missing[#missing + 1] = name
                elseif status == "equipped" then
                    equipped[#equipped + 1] = name
                elseif status == "unknown" then
                    unknown[#unknown + 1] = name
                end
            end
            if #equipped > 0 then
                GameTooltip:AddLine(ns.locale.ER_GROUP_EQUIPPED_LIST, 0.3, 1, 0.35, true)
                for _, name in ipairs(equipped) do GameTooltip:AddLine(name, 0.3, 1, 0.35, true) end
            end
            if #missing > 0 then
                GameTooltip:AddLine(ns.locale.ER_GROUP_MISSING_LIST, 1, 0.3, 0.25, true)
                for _, name in ipairs(missing) do GameTooltip:AddLine(name, 1, 0.45, 0.4, true) end
            else
                GameTooltip:AddLine(ns.locale.ER_NO_CONFIRMED_MISSING_MEMBERS, 0.3, 1, 0.35, true)
            end
            if #unknown > 0 then
                GameTooltip:AddLine(ns.locale.ER_GROUP_UNVERIFIED_LIST, 1, 0.75, 0.2, true)
                for _, name in ipairs(unknown) do GameTooltip:AddLine(name, 0.8, 0.8, 0.8, true) end
                GameTooltip:AddLine(ns.locale.ER_GROUP_INSPECT_RANGE_HINT, 1, 0.75, 0.2, true)
            end
        elseif self.teleportAction then
            GameTooltip:AddLine(ns.locale.ER_CLICK_TELEPORT_HINT, 0.8, 0.85, 0.9, true)
        elseif self.alert and self.alert.selfMissing then
            GameTooltip:AddLine(ns.locale.ER_CLICK_EQUIP_HINT, 0.8, 0.85, 0.9, true)
        end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", GameTooltip_Hide)
    button:SetScript("PostClick", function(self)
        if IsShiftKeyDown() then return end
        local alert = self.alert
        if not alert or alert.kind == "fishingPole" or self.teleportAction then return end
        if alert.selfMissing then
            if InCombatLockdown() then
                ns:Print(ns.locale.ER_CANNOT_EQUIP_COMBAT)
                return
            end
            local bag, slot = nil, nil
            for bagIndex = 0, NUM_BAG_SLOTS do
                for bagSlot = 1, C_Container.GetContainerNumSlots(bagIndex) do
                    local info = C_Container.GetContainerItemInfo(bagIndex, bagSlot)
                    if info and info.itemID == self.itemID then bag, slot = bagIndex, bagSlot; break end
                end
                if bag then break end
            end
            if not bag then
                ns:Print(ns.locale.ER_ITEM_NOT_IN_BAGS)
                return
            end
            local itemID = self.itemID
            local success = pcall(C_Item.EquipItemByName, itemID)
            if not success then
                ns:Print(ns.locale.ER_EQUIP_FAILED)
                return
            end
            C_Timer.After(0.4, function()
                if not HasItemEquipped(itemID) then ns:Print(ns.locale.ER_EQUIP_FAILED) end
                module.Refresh()
            end)
        end
    end)
    iconButtons[index] = button
    return button
end

local function CreateGroupActionButton(itemID, action)
    local button = CreateFrame("Button", nil, frame, "BackdropTemplate")
    button:SetSize(24, 24)
    button:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    button:SetBackdropColor(0.02, 0.025, 0.04, 0.95)
    button:SetBackdropBorderColor(0.38, 0.42, 0.55, 1)
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetPoint("TOPLEFT", 2, -2)
    button.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    button.icon:SetTexture(action == "refresh"
        and "Interface\\Buttons\\UI-RefreshButton"
        or "Interface\\FriendsFrame\\UI-Toast-ChatInviteIcon")
    button:RegisterForClicks("LeftButtonUp")
    button:SetScript("OnEnter", function(self)
        if Settings().showTooltips == false then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(action == "refresh" and ns.locale.ER_REFRESH_ITEM_GROUP or ns.locale.ER_ANNOUNCE_ITEM_GROUP)
        GameTooltip:AddLine(GetItemName(self.itemID), 0.8, 0.85, 0.9, true)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", GameTooltip_Hide)
    button:SetScript("OnClick", function(self, mouseButton)
        if mouseButton ~= "LeftButton" or IsShiftKeyDown() then return end
        if action == "refresh" then
            module:RefreshGroupCheck(self.itemID)
        else
            module:AnnounceItem(self.itemID)
        end
    end)
    button.itemID = itemID
    return button
end

local function CreateRestoreSetButton()
    local button = CreateFrame("Button", nil, frame, "BackdropTemplate")
    button:SetSize(40, 40)
    button:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    button:SetBackdropColor(0.02, 0.025, 0.04, 0.95)
    button:SetBackdropBorderColor(0.25, 0.75, 0.35, 1)
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetPoint("TOPLEFT", 2, -2)
    button.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    button:RegisterForClicks("LeftButtonUp")
    button:SetScript("OnEnter", function(self)
        if Settings().showTooltips == false then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        if self.setID and self.setName then
            GameTooltip:SetText(string.format(ns.locale.ER_RESTORE_SET_TITLE, self.setName))
            GameTooltip:AddLine(ns.locale.ER_RESTORE_SET_CLICK_HINT, 0.8, 0.85, 0.9, true)
        else
            GameTooltip:SetText(ns.locale.ER_RESTORE_SET_UNCONFIGURED)
            GameTooltip:AddLine(ns.locale.ER_RESTORE_SET_CONFIGURE_HINT, 1, 0.65, 0.2, true)
        end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", GameTooltip_Hide)
    button:SetScript("OnClick", function(self, mouseButton)
        if mouseButton ~= "LeftButton" or IsShiftKeyDown() then return end
        if not self.setID then
            ns:Print(ns.locale.ER_RESTORE_SET_UNCONFIGURED)
            ns:Print(ns.locale.ER_RESTORE_SET_CONFIGURE_HINT)
            return
        end
        if InCombatLockdown() then
            ns:Print(ns.locale.ER_RESTORE_SET_COMBAT)
            return
        end
        local canUseOK, canUse = false, false
        if C_EquipmentSet and C_EquipmentSet.UseEquipmentSet and C_EquipmentSet.CanUseEquipmentSets then
            canUseOK, canUse = pcall(C_EquipmentSet.CanUseEquipmentSets)
        end
        if not canUseOK or not canUse then
            ns:Print(ns.locale.ER_RESTORE_SET_FAILED)
            return
        end
        local ok, equipped = pcall(C_EquipmentSet.UseEquipmentSet, self.setID)
        if not ok or not equipped then
            ns:Print(ns.locale.ER_RESTORE_SET_FAILED)
            return
        end
        C_Timer.After(0.5, module.Refresh)
    end)
    restoreSetButton = button
    return button
end

local function ApplyLayout(alerts)
    if not frame then return end
    local settings = Settings()
    local ordered = {}
    for itemID, alert in pairs(alerts) do ordered[#ordered + 1] = { itemID = itemID, alert = alert } end
    table.sort(ordered, function(a, b) return a.itemID < b.itemID end)
    local equipmentSet = GetRememberedEquipmentSet(false)
    local hasRestoreButton = settings.showRestoreSetButton ~= false
        and (not equipmentSet or not equipmentSet.isEquipped)
    frame:Hide()
    if settings.enabled == false or (#ordered == 0 and not hasRestoreButton) then
        if restoreSetButton then restoreSetButton:Hide() end
        return
    end

    local size = math.max(24, math.min(96, tonumber(settings.iconSize) or 40))
    local spacing = math.max(0, math.min(24, tonumber(settings.iconSpacing) or 6))
    frame:SetAlpha(math.max(0.1, math.min(1, tonumber(settings.alpha) or 1)))
    local showGroupActions = GROUP_INSPECTION_ENABLED and IsInGroup()
    local applicableGroupItems = showGroupActions and AllRequiredItems() or {}
    local actionSize = math.max(18, math.min(28, math.floor(size * 0.62)))
    local actionGap = math.max(2, math.floor(spacing * 0.5))
    local cellWidths = {}
    local totalLength = 0
    local maxCellWidth = size
    for index, entry in ipairs(ordered) do
        local hasActions = applicableGroupItems[entry.itemID] ~= nil
        entry.hasGroupActions = hasActions
        cellWidths[index] = hasActions and (size + actionGap + actionSize * 2 + actionGap) or size
        totalLength = totalLength + cellWidths[index] + (index > 1 and spacing or 0)
        maxCellWidth = math.max(maxCellWidth, cellWidths[index])
    end
    if hasRestoreButton then
        totalLength = totalLength + size + (#ordered > 0 and spacing or 0)
    end
    frame:SetSize(settings.orientation == "vertical" and maxCellWidth or totalLength,
        settings.orientation == "vertical" and (#ordered + (hasRestoreButton and 1 or 0)) * size
            + math.max(0, #ordered + (hasRestoreButton and 1 or 0) - 1) * spacing or size)

    for index, entry in ipairs(ordered) do
        local button = iconButtons[index] or CreateIcon(index)
        button:ClearAllPoints()
        if settings.orientation == "vertical" then
            button:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -((index - 1) * (size + spacing)))
        else
            local x = 0
            for prior = 1, index - 1 do x = x + cellWidths[prior] + spacing end
            button:SetPoint("LEFT", frame, "LEFT", x, 0)
        end
        button:SetSize(size, size)
        button.icon:SetTexture(GetItemIcon(entry.itemID))
        button.itemID, button.alert = entry.itemID, entry.alert
        button.teleportAction = IsTeleportItem(entry.itemID)
        if not InCombatLockdown() then
            button:SetAttribute("useOnKeyDown", false)
            button:SetAttribute("type", button.teleportAction and "item" or nil)
            button:SetAttribute("item", button.teleportAction and ("item:" .. entry.itemID) or nil)
        end
        button:Show()

        if entry.hasGroupActions then
            local actions = groupActionButtons[entry.itemID]
            if not actions then
                actions = {
                    refresh = CreateGroupActionButton(entry.itemID, "refresh"),
                    announce = CreateGroupActionButton(entry.itemID, "announce"),
                }
                groupActionButtons[entry.itemID] = actions
            end
            local rowY = settings.orientation == "vertical" and -((index - 1) * (size + spacing)) or 0
            local actionX = settings.orientation == "vertical" and size + actionGap
                or (function()
                    local x = 0
                    for prior = 1, index - 1 do x = x + cellWidths[prior] + spacing end
                    return x + size + actionGap
                end)()
            actions.refresh:ClearAllPoints()
            actions.refresh:SetPoint("LEFT", frame, "LEFT", actionX, rowY)
            actions.refresh:SetSize(actionSize, actionSize)
            actions.refresh.itemID = entry.itemID
            actions.refresh:Show()
            actions.announce:ClearAllPoints()
            actions.announce:SetPoint("LEFT", frame, "LEFT", actionX + actionSize + actionGap, rowY)
            actions.announce:SetSize(actionSize, actionSize)
            actions.announce.itemID = entry.itemID
            actions.announce:Show()
        end
    end
    for index = #ordered + 1, #iconButtons do iconButtons[index]:Hide() end
    for itemID, actions in pairs(groupActionButtons) do
        if not alerts[itemID] or not applicableGroupItems[itemID] then
            actions.refresh:Hide()
            actions.announce:Hide()
        end
    end
    if hasRestoreButton then
        local button = restoreSetButton or CreateRestoreSetButton()
        local index = #ordered + 1
        button:ClearAllPoints()
        if settings.orientation == "vertical" then
            button:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -((index - 1) * (size + spacing)))
        else
            button:SetPoint("LEFT", frame, "LEFT", totalLength - size, 0)
        end
        button:SetSize(size, size)
        button.icon:SetTexture(equipmentSet and equipmentSet.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
        button.setID, button.setName = equipmentSet and equipmentSet.id, equipmentSet and equipmentSet.name
        if equipmentSet then
            button:SetBackdropBorderColor(0.25, 0.75, 0.35, 1)
        else
            button:SetBackdropBorderColor(1, 0.55, 0.1, 1)
        end
        button:Show()
    elseif restoreSetButton then
        restoreSetButton:Hide()
    end
    frame:Show()
end

local function BuildAnnouncement(itemID, players)
    local message = Settings().announcementMessage or module.defaults.announcementMessage
    local itemName = GetItemName(itemID)
    local list = table.concat(players, ", ")
    message = message:gsub("{count}", tostring(#players)):gsub("{item}", itemName)
        :gsub("{players}", list):gsub("{raid}", GetInstanceInfo() or "")
    if #message > 255 then
        local shortened = string.sub(message, 1, 252):match("^(.*)[%s,;:]")
        message = (shortened or string.sub(message, 1, 240)) .. "..."
    end
    return message
end

local function SendAnnouncement(itemID, players, manual)
    local sendChatMessage = C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage
    if type(sendChatMessage) ~= "function" then
        if manual then ns:Print(ns.locale.ER_CHAT_API_UNAVAILABLE) end
        return false
    end
    local lockdown = false
    if C_ChatInfo and C_ChatInfo.InChatMessagingLockdown then
        local lockdownOK, isLocked = pcall(C_ChatInfo.InChatMessagingLockdown)
        lockdown = not lockdownOK or isLocked
    end
    if lockdown then
        if manual then ns:Print(ns.locale.ER_CHAT_LOCKED) end
        return false
    end
    if #players == 0 then
        if manual then ns:Print(ns.locale.ER_NO_CONFIRMED_MISSING) end
        return false
    end
    local message = BuildAnnouncement(itemID, players)
    local settings = Settings()
    local sent = false
    if settings.announceInstance and LE_PARTY_CATEGORY_INSTANCE and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then
        sent = pcall(sendChatMessage, message, "INSTANCE_CHAT") or sent
    end
    if settings.announceRaid and IsInRaid() then sent = pcall(sendChatMessage, message, "RAID") or sent end
    if settings.announceRaidWarning and IsInRaid() and (UnitIsGroupLeader("player") or UnitIsGroupAssistant("player")) then
        sent = pcall(sendChatMessage, message, "RAID_WARNING") or sent
    end
    if manual and not sent then ns:Print(ns.locale.ER_NO_CHANNEL_ENABLED) end
    return sent
end

local function ConfirmedMissing(itemID, states)
    local missing = {}
    for _, unit in ipairs(UnitTokens()) do
        local guid = UnitGUID(unit)
        local status = unit == "player" and (HasItemEquipped(itemID) and "equipped" or "missing")
            or (guid and states[guid])
        if status == "missing" then
            local name, realm = UnitName(unit)
            missing[#missing + 1] = realm and realm ~= "" and (name .. "-" .. realm) or (name or unit)
        end
    end
    table.sort(missing)
    return missing
end

local function AnnounceContext(instanceID, encounterID)
    if not Settings().automaticAnnouncements then return end
    lastAnnouncedMissing = lastAnnouncedMissing or {}
    for itemID in pairs(RequiredItemsInContext(instanceID, encounterID)) do
        local missing = ConfirmedMissing(itemID, inspectStates[itemID] or {})
        local key = tostring(itemID) .. ":" .. table.concat(missing, ",")
        if key ~= lastAnnouncedMissing[itemID] then
            if SendAnnouncement(itemID, missing, false) then lastAnnouncedMissing[itemID] = key end
        end
    end
end

local function FinishInspection(instanceID)
    scanInProgress = false
    local inspectionTime = GetTime()
    for itemID in pairs(activeInspectionItems) do
        lastGroupInspectionAtByItem[itemID] = inspectionTime
    end
    local manualTarget = pendingManualAnnouncement
    local required = manualTarget and activeInspectionItems or RequiredItemsInContext(instanceID)
    for itemID in pairs(required) do
        local states = inspectStates[itemID] or {}
        local missing = ConfirmedMissing(itemID, states)
        local key = tostring(itemID) .. ":" .. table.concat(missing, ",")
        if manualTarget and (manualTarget == true or manualTarget == itemID) then
            if SendAnnouncement(itemID, missing, true) then lastAnnouncedMissing[itemID] = key end
        elseif Settings().automaticAnnouncements and key ~= lastAnnouncedMissing[itemID] then
            if SendAnnouncement(itemID, missing, false) then lastAnnouncedMissing[itemID] = key end
        end
    end
    pendingManualAnnouncement = false
    if pendingManualGroupScan then
        ns:Print(ns.locale.ER_GROUP_SCAN_COMPLETED)
        local unverifiedCount = 0
        for _, unit in ipairs(UnitTokens()) do
            if unit ~= "player" then
                local guid = UnitGUID(unit)
                local verified = guid ~= nil
                for itemID in pairs(activeInspectionItems) do
                    local state = guid and inspectStates[itemID] and inspectStates[itemID][guid]
                    if state ~= "equipped" and state ~= "missing" then
                        verified = false
                        break
                    end
                end
                if not verified then unverifiedCount = unverifiedCount + 1 end
            end
        end
        if unverifiedCount > 0 then
            ns:Print(string.format(ns.locale.ER_GROUP_SCAN_UNVERIFIED, unverifiedCount))
        end
    end
    pendingManualGroupScan = false
    module.Refresh()
end

local function RunInspectQueue(generation, instanceID)
    if generation ~= scanGeneration then return end
    local entry = table.remove(pendingInspects, 1)
    if not entry then
        FinishInspection(instanceID)
        return
    end
    local unit = entry.unit
    local guid = UnitGUID(unit)
    local canInspect, inspectTarget = false, unit
    if not InCombatLockdown() then canInspect, inspectTarget = CanInspectGroupUnit(unit, guid) end
    if InCombatLockdown() or not guid or not UnitExists(unit) or not canInspect then
        for itemID in pairs(activeInspectionItems) do inspectStates[itemID][guid or unit] = "unknown" end
        C_Timer.After(1, function() RunInspectQueue(generation, instanceID) end)
        return
    end

    local expected = guid
    inspectRequestToken = inspectRequestToken + 1
    local requestToken = inspectRequestToken
    if not inspectListener then inspectListener = CreateFrame("Frame") end
    local listener = inspectListener
    listener:UnregisterAllEvents()
    listener:RegisterEvent("INSPECT_READY")
    listener:SetScript("OnEvent", function(self, _, inspectGUID)
        if generation ~= scanGeneration or requestToken ~= inspectRequestToken or inspectGUID ~= expected then return end
        self:UnregisterAllEvents()
        for itemID in pairs(activeInspectionItems) do
            local rule = RAID_REQUIREMENTS[itemID]
            local stateOK, equipped = pcall(function()
                if not rule then return nil end
                -- Inspected item links can be unavailable even when Blizzard has
                -- already supplied the item ID for the equipped slot.
                local inspectedItemID = GetInventoryItemID(unit, rule.slot)
                if inspectedItemID then return inspectedItemID == itemID end
                local itemLink = GetInventoryItemLink(unit, rule.slot)
                local linkedItemID = itemLink and tonumber(itemLink:match("item:(%d+)"))
                if linkedItemID then return linkedItemID == itemID end
                -- INSPECT_READY confirms the inspected equipment has arrived;
                -- an empty slot is a verified missing item.
                return false
            end)
            if inspectStates[itemID] then
                inspectStates[itemID][guid] = stateOK and equipped ~= nil
                    and (equipped and "equipped" or "missing") or "unknown"
            end
        end
        if ClearInspectPlayer then pcall(ClearInspectPlayer) end
        C_Timer.After(2, function() RunInspectQueue(generation, instanceID) end)
    end)
    local inspectOK = pcall(NotifyInspect, inspectTarget)
    if not inspectOK then
        listener:UnregisterAllEvents()
        for itemID in pairs(activeInspectionItems) do inspectStates[itemID][guid] = "unknown" end
        C_Timer.After(1, function() RunInspectQueue(generation, instanceID) end)
        return
    end
    C_Timer.After(8, function()
        if generation ~= scanGeneration or requestToken ~= inspectRequestToken then return end
        listener:UnregisterAllEvents()
        for itemID in pairs(activeInspectionItems) do
            if inspectStates[itemID] then inspectStates[itemID][guid] = "unknown" end
        end
        inspectRequestToken = inspectRequestToken + 1
        C_Timer.After(1, function() RunInspectQueue(generation, instanceID) end)
    end)
end

local function BeginGroupScan(instanceID, forceManual, targetUnits, preserveStates, requiredItemsOverride)
    if not GROUP_INSPECTION_ENABLED then return end
    if Settings().enabled == false or InCombatLockdown() then return end
    local required = requiredItemsOverride or (forceManual and AllRequiredItems() or RequiredItemsInInstance(instanceID))
    if (not forceManual and not Settings().groupCheck) or not IsInGroup() or not next(required) then return end

    scanGeneration = scanGeneration + 1
    scanInProgress = true
    inspectRequestToken = inspectRequestToken + 1
    local generation = scanGeneration
    pendingManualGroupScan = forceManual == true
    if inspectListener then inspectListener:UnregisterAllEvents() end
    pendingInspects = {}
    if not preserveStates then
        if forceManual then
            inspectStates = {}
            lastGroupInspectionAtByItem = {}
        else
            for itemID in pairs(required) do
                inspectStates[itemID] = {}
                lastGroupInspectionAtByItem[itemID] = nil
            end
        end
    end
    if lastInspectionInstance ~= instanceID then lastAnnouncedMissing = {}; lastInspectionInstance = instanceID end
    activeInspectionItems = required
    for itemID in pairs(required) do
        if not inspectStates[itemID] then inspectStates[itemID] = {} end
    end
    if targetUnits then
        pendingInspects = targetUnits
    else
        for _, unit in ipairs(UnitTokens()) do
            if unit ~= "player" then pendingInspects[#pendingInspects + 1] = { unit = unit } end
        end
    end
    RunInspectQueue(generation, instanceID)
end

local function RequiredItemsEquippedByPlayer(instanceID)
    local equipped = {}
    for itemID, rule in pairs(RequiredItemsInInstance(instanceID)) do
        if GetInventoryItemID("player", rule.slot) == itemID then equipped[itemID] = rule end
    end
    return equipped
end

local function BeginFullGroupScanForEquippedItems(instanceID)
    if scanInProgress or not Settings().groupCheck or not IsInGroup() or InCombatLockdown() then return end
    local required = RequiredItemsEquippedByPlayer(instanceID)
    if next(required) then BeginGroupScan(instanceID, false, nil, nil, required) end
end

local function BeginUncheckedInRangeGroupScan(instanceID)
    if scanInProgress or not Settings().groupCheck or not IsInGroup() or InCombatLockdown() then return end
    local required = RequiredItemsEquippedByPlayer(instanceID)
    if not next(required) then return end
    local units = {}
    for _, unit in ipairs(UnitTokens()) do
        if unit ~= "player" then
            local guid = UnitGUID(unit)
            local needsInspection = false
            if guid then
                for itemID in pairs(required) do
                    local state = inspectStates[itemID] and inspectStates[itemID][guid]
                    if state ~= "equipped" and state ~= "missing" then
                        needsInspection = true
                        break
                    end
                end
            end
            if needsInspection and CanInspectGroupUnit(unit, guid) then
                units[#units + 1] = { unit = unit }
            end
        end
    end
    if #units > 0 then BeginGroupScan(instanceID, false, units, true, required) end
end

local function BeginIncompleteGroupScan(instanceID)
    BeginUncheckedInRangeGroupScan(instanceID)
end

local function EnsureFrame()
    if frame then return end
    frame = CreateFrame("Frame", "EUTGTEquipmentReminderFrame", UIParent, "BackdropTemplate")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self) if IsShiftKeyDown() then self:StartMoving() end end)
    frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); SavePosition() end)
    frame:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(ns.locale.MODULE_EQUIPMENT_REMINDER)
        GameTooltip:AddLine(ns.locale.ER_MOVE_HINT, 0.75, 0.8, 0.9, true)
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", GameTooltip_Hide)
    local position = Settings().position or module.defaults.position
    frame:SetPoint(position.point or "CENTER", UIParent, position.relativePoint or "CENTER", position.x or 0, position.y or 0)
    frame:Hide()
end

function module.Refresh()
    if not frame then return end
    local alerts, instanceID = ScanEquippedItems()
    if GROUP_INSPECTION_ENABLED then SetGroupStatuses(alerts) end
    ApplyLayout(alerts)
end

function module:AnnounceNow()
    if not GROUP_INSPECTION_ENABLED then return false end
    local instanceID = GetInstanceID()
    local required = RequiredItemsInContext(instanceID)
    if next(required) and IsInGroup() and Settings().groupCheck then
        if InCombatLockdown() then
            ns:Print(ns.locale.ER_GROUP_SCAN_COMBAT)
            return false
        end
        pendingManualAnnouncement = true
        BeginGroupScan(instanceID)
        ns:Print(ns.locale.ER_MANUAL_SCAN_STARTED)
        return true
    end
    local sent = false
    for itemID in pairs(required) do
        sent = SendAnnouncement(itemID, ConfirmedMissing(itemID, inspectStates[itemID] or {}), true) or sent
    end
    if not next(required) then ns:Print(ns.locale.ER_NO_RAID_REQUIREMENT) end
    return sent
end

function module:AnnounceItem(itemID)
    if not GROUP_INSPECTION_ENABLED then return false end
    local instanceID = GetInstanceID()
    if not RAID_REQUIREMENTS[itemID] or not CategoryForItem(itemID) then
        ns:Print(ns.locale.ER_NO_RAID_REQUIREMENT)
        return false
    end
    if not IsInGroup() then
        ns:Print(ns.locale.ER_GROUP_NOT_AVAILABLE)
        return false
    end
    if InCombatLockdown() then
        ns:Print(ns.locale.ER_GROUP_SCAN_COMBAT)
        return false
    end

    local requiredForItem = { [itemID] = RAID_REQUIREMENTS[itemID] }
    local lastInspectionAt = lastGroupInspectionAtByItem[itemID]
    local recentInspection = lastInspectionAt and (GetTime() - lastInspectionAt) < 60
    local newInspectableUnits
    if not recentInspection and lastInspectionAt then
        newInspectableUnits = GetNewInspectableGroupUnits(requiredForItem)
    end
    if recentInspection or (lastInspectionAt and #newInspectableUnits == 0) then
        ns:Print(ns.locale.ER_GROUP_CACHED_RESULTS)
        return SendAnnouncement(itemID, ConfirmedMissing(itemID, inspectStates[itemID] or {}), true)
    end

    pendingManualAnnouncement = itemID
    BeginGroupScan(instanceID, true, newInspectableUnits, lastInspectionAt ~= nil, requiredForItem)
    ns:Print(ns.locale.ER_MANUAL_SCAN_STARTED)
    return true
end

function module:RefreshGroupCheck(itemID)
    if not GROUP_INSPECTION_ENABLED then return false end
    if InCombatLockdown() then
        ns:Print(ns.locale.ER_GROUP_SCAN_COMBAT)
        return false
    end
    if not IsInGroup() then
        ns:Print(ns.locale.ER_GROUP_NOT_AVAILABLE)
        return false
    end
    if scanInProgress then
        ns:Print(ns.locale.ER_GROUP_SCAN_IN_PROGRESS)
        return false
    end
    local instanceID = GetInstanceID()
    local required
    if itemID then
        local itemRule = RAID_REQUIREMENTS[itemID]
        if itemRule and CategoryForItem(itemID) then
            required = { [itemID] = itemRule }
        else
            ns:Print(ns.locale.ER_NO_RAID_REQUIREMENT)
            return false
        end
    else
        required = RequiredItemsInInstance(instanceID)
    end
    if not next(required) then
        ns:Print(ns.locale.ER_NO_RAID_REQUIREMENT)
        return false
    end
    local playersToCheck = GetNewInspectableGroupUnits(required)
    if #playersToCheck == 0 then
        ns:Print(ns.locale.ER_GROUP_CACHED_RESULTS)
        module.Refresh()
        return true
    end
    BeginGroupScan(instanceID, true, playersToCheck, true, required)
    ns:Print(ns.locale.ER_GROUP_SCAN_STARTED)
    return true
end

function module:SetGroupCheck(enabled)
    local settings = Settings()
    settings.groupCheck = not not enabled
    settings.groupCheckInitialized = true
    if settings.groupCheck then
        BeginGroupScan(GetInstanceID())
    else
        scanGeneration = scanGeneration + 1
        scanInProgress = false
        pendingInspects = {}
        pendingManualGroupScan = false
        pendingManualAnnouncement = false
        if inspectListener then inspectListener:UnregisterAllEvents() end
    end
    module.Refresh()
end

function module:SetAnnouncementSetting(settingName, enabled)
    if settingName ~= "automaticAnnouncements" and settingName ~= "announceInstance"
        and settingName ~= "announceRaid" and settingName ~= "announceRaidWarning" then
        return false
    end
    local settings = Settings()
    settings[settingName] = not not enabled
    settings.groupSettingsInitialized = true
    return true
end

function module:AddCustomItem(rawID)
    local itemID = tonumber(rawID)
    if not itemID or itemID < 1 or itemID % 1 ~= 0 then return false, ns.locale.ER_INVALID_ITEM_ID end
    if ns.EquipmentReminderCatalog[itemID] or Settings().customItems[tostring(itemID)] then
        return false, ns.locale.ER_DUPLICATE_ITEM
    end
    if not C_Item or not C_Item.IsEquippableItem or not C_Item.IsEquippableItem(itemID) then
        if C_Item and C_Item.RequestLoadItemDataByID then
            pendingCustomItems[itemID] = true
            C_Item.RequestLoadItemDataByID(itemID)
            return false, ns.locale.ER_ITEM_DATA_PENDING
        end
        return false, ns.locale.ER_ITEM_NOT_EQUIPPABLE
    end
    Settings().customItems[tostring(itemID)] = true
    module.Refresh()
    return true
end

function module:RemoveCustomItem(itemID)
    Settings().customItems[tostring(itemID)] = nil
    module.Refresh()
end

function module:SetCategoryEnabled(category, enabled)
    Settings().enabledCategories[category] = not not enabled
    BeginIncompleteGroupScan(GetInstanceID())
    module.Refresh()
end

function module:SetItemEnabled(itemID, enabled)
    Settings().itemEnabled[tostring(itemID)] = enabled
    BeginIncompleteGroupScan(GetInstanceID())
    module.Refresh()
end

local function RefreshManuallyInspectedUnit(inspectedGUID)
    if not inspectedGUID or not IsInGroup() then return end
    local inspectedUnit
    for _, unit in ipairs(UnitTokens()) do
        if unit ~= "player" and UnitGUID(unit) == inspectedGUID then
            inspectedUnit = unit
            break
        end
    end
    if not inspectedUnit then return end

    local required = RequiredItemsInInstance(GetInstanceID())
    local updated = false
    for itemID, rule in pairs(required) do
        local stateOK, equipped = pcall(function()
            local inspectedItemID = GetInventoryItemID(inspectedUnit, rule.slot)
            if inspectedItemID then return inspectedItemID == itemID end
            local itemLink = GetInventoryItemLink(inspectedUnit, rule.slot)
            local linkedItemID = itemLink and tonumber(itemLink:match("item:(%d+)"))
            if linkedItemID then return linkedItemID == itemID end
            -- This event is only handled after INSPECT_READY, so an empty slot
            -- can be reported as a confirmed missing item.
            return false
        end)
        inspectStates[itemID] = inspectStates[itemID] or {}
        inspectStates[itemID][inspectedGUID] = stateOK and equipped ~= nil
            and (equipped and "equipped" or "missing") or "unknown"
        updated = true
    end
    if updated then module.Refresh() end
end

function module:Enable()
    local settings = Settings()
    if settings.groupSettingsInitialized ~= true then
        -- Group checks were forced off in the stable build. Migrate those saved
        -- false values once so the newly enabled feature works immediately.
        settings.groupCheck = true
        settings.automaticAnnouncements = false
        settings.announceInstance = true
        settings.announceRaid = true
        settings.announceRaidWarning = false
        settings.groupSettingsInitialized = true
    end
    if type(settings.enabledCategories) ~= "table" then settings.enabledCategories = {} end
    for category, enabled in pairs(module.defaults.enabledCategories) do
        if settings.enabledCategories[category] == nil then settings.enabledCategories[category] = enabled end
    end
    if type(settings.itemEnabled) ~= "table" then settings.itemEnabled = {} end
    if type(settings.customItems) ~= "table" then settings.customItems = {} end
    EnsureFrame()
    if not eventFrame then eventFrame = CreateFrame("Frame") end
    eventFrame:UnregisterAllEvents()
    for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_SPECIALIZATION_CHANGED", "PLAYER_REGEN_ENABLED",
        "ZONE_CHANGED_NEW_AREA", "GROUP_ROSTER_UPDATE", "ENCOUNTER_START", "ENCOUNTER_END", "GET_ITEM_INFO_RECEIVED",
        "EQUIPMENT_SETS_CHANGED", "EQUIPMENT_SWAP_FINISHED", "INSPECT_READY" }) do
        eventFrame:RegisterEvent(event)
    end
    eventFrame:SetScript("OnEvent", function(_, event, ...)
        local changedSlot = event == "PLAYER_EQUIPMENT_CHANGED" and select(1, ...)
        if event == "INSPECT_READY" then
            RefreshManuallyInspectedUnit(...)
        elseif event == "GET_ITEM_INFO_RECEIVED" then
            local itemID, success = ...
            requestedItemData[itemID] = nil
            if pendingCustomItems[itemID] then
                pendingCustomItems[itemID] = nil
                if success and C_Item.IsEquippableItem(itemID) and not ns.EquipmentReminderCatalog[itemID] then
                    Settings().customItems[tostring(itemID)] = true
                    ns:Print(string.format(ns.locale.ER_CUSTOM_ITEM_ADDED, itemID))
                    module.Refresh()
                else
                    ns:Print(ns.locale.ER_ITEM_NOT_EQUIPPABLE)
                end
            end
        elseif event == "ENCOUNTER_START" then
            currentEncounterID = select(1, ...)
            lastCombatEncounter = { instanceID = GetInstanceID(), encounterID = currentEncounterID }
        elseif event == "ENCOUNTER_END" then
            local endedEncounter = select(1, ...)
            if endedEncounter == currentEncounterID then currentEncounterID = nil end
        end
        C_Timer.After(event == "PLAYER_EQUIPMENT_CHANGED" and 0.1 or 1, function()
            GetRememberedEquipmentSet(event == "PLAYER_SPECIALIZATION_CHANGED")
            module.Refresh()
            if event == "PLAYER_EQUIPMENT_CHANGED" then
                for itemID, rule in pairs(RequiredItemsInInstance(GetInstanceID())) do
                    if rule.slot == changedSlot and GetInventoryItemID("player", rule.slot) == itemID then
                        BeginFullGroupScanForEquippedItems(GetInstanceID())
                        break
                    end
                end
            end
                if event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_REGEN_ENABLED" or event == "ZONE_CHANGED_NEW_AREA"
                or event == "GROUP_ROSTER_UPDATE" or event == "ENCOUNTER_START" or event == "ENCOUNTER_END" then
                BeginIncompleteGroupScan(GetInstanceID())
            end
            if (event == "ENCOUNTER_START" or event == "ENCOUNTER_END" or event == "PLAYER_REGEN_ENABLED") and lastCombatEncounter then
                AnnounceContext(lastCombatEncounter.instanceID, lastCombatEncounter.encounterID)
            end
        end)
    end)
    if C_Timer and C_Timer.NewTicker then
        if autoGroupScanTicker then autoGroupScanTicker:Cancel() end
        autoGroupScanTicker = C_Timer.NewTicker(AUTO_GROUP_SCAN_INTERVAL, function()
            if Settings().enabled ~= false then BeginFullGroupScanForEquippedItems(GetInstanceID()) end
        end)
        if autoRangeCheckTicker then autoRangeCheckTicker:Cancel() end
        autoRangeCheckTicker = C_Timer.NewTicker(AUTO_RANGE_CHECK_INTERVAL, function()
            if Settings().enabled ~= false then BeginUncheckedInRangeGroupScan(GetInstanceID()) end
        end)
    end
    module.Refresh()
    BeginFullGroupScanForEquippedItems(GetInstanceID())
    if ns.RefreshToolboxUnlockElement then ns.RefreshToolboxUnlockElement("EquipmentReminder") end
end

function module:Disable()
    if eventFrame then eventFrame:UnregisterAllEvents() end
    if autoGroupScanTicker then autoGroupScanTicker:Cancel(); autoGroupScanTicker = nil end
    if autoRangeCheckTicker then autoRangeCheckTicker:Cancel(); autoRangeCheckTicker = nil end
    if frame then frame:Hide() end
    scanGeneration = scanGeneration + 1
    scanInProgress = false
    if ns.RefreshToolboxUnlockElement then ns.RefreshToolboxUnlockElement("EquipmentReminder") end
end

function module:GetFrame() return frame end
function module:GetCategoryOrder() return CATEGORY_ORDER end
function module:GetCategoryLabel(category) return ns.locale[CATEGORY_LABEL_KEYS[category]] or category end

ns:RegisterModule("EquipmentReminder", module)
