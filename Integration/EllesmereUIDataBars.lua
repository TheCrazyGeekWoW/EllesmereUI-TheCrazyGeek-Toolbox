local _, ns = ...

local warModeModule = ns.modules.WarModeStatus
local collectionModule = ns.modules.CollectionTracker
local photoStudioModule = ns.modules.MountPetPhotoStudio
if not warModeModule then
    return
end

local initialized

local function InitializeDataBarsIntegration()
    if initialized or not LibStub then return initialized end
    local LDB = LibStub:GetLibrary("LibDataBroker-1.1", true)
    if not LDB then return false end

    local sourceName = "TCG Toolbox: Warmode"
    local dataObject = LDB:GetDataObjectByName(sourceName)
    if not dataObject then
        dataObject = LDB:NewDataObject(sourceName, {
            type = "data source",
            label = ns.locale.WAR_MODE_CHAT_BUTTON,
            text = string.format(ns.locale.WAR_MODE_BAR_TEXT, ns.locale.WAR_MODE_OFF_SHORT),
            icon = "Interface\\Icons\\ui_warmode",
        })
    end

    local function RefreshDataObject()
        if not dataObject then return end
        local settings = ns.db and ns:GetModuleSettings("WarModeStatus") or warModeModule.defaults
        if settings.enabled == false or settings.showDataBar == false then
            dataObject.text = nil
            dataObject.label = nil
            dataObject.icon = nil
            return
        end

        dataObject.label = ns.locale.WAR_MODE_CHAT_BUTTON
        dataObject.icon = "Interface\\Icons\\ui_warmode"
        local available = C_PvP and C_PvP.IsWarModeFeatureEnabled and C_PvP.IsWarModeFeatureEnabled()
        local status
        if not available then
            status = ns.locale.WAR_MODE_UNAVAILABLE_SHORT
            dataObject.iconR, dataObject.iconG, dataObject.iconB = 0.65, 0.65, 0.65
        elseif C_PvP.IsWarModeDesired() then
            status = ns.locale.WAR_MODE_ON_SHORT
            dataObject.iconR, dataObject.iconG, dataObject.iconB = 0.25, 0.95, 0.4
        else
            status = ns.locale.WAR_MODE_OFF_SHORT
            dataObject.iconR, dataObject.iconG, dataObject.iconB = 1, 0.25, 0.2
        end
        dataObject.text = string.format(ns.locale.WAR_MODE_BAR_TEXT, status)
    end

    warModeModule:RegisterDisplayRefresher(RefreshDataObject)

    if collectionModule then
        local collectionSourceName = "TCG Toolbox: Collection Tracker"
        local collectionDataObject = LDB:GetDataObjectByName(collectionSourceName)
        if not collectionDataObject then
            collectionDataObject = LDB:NewDataObject(collectionSourceName, {
                type = "data source",
                label = ns.locale.MODULE_COLLECTION_TRACKER,
                text = "...",
                icon = "Interface\\Icons\\Achievement_Quests_Completed_08",
            })
        end

        local categorySources = {
            { key = "Mounts", name = "TCG Toolbox: Mounts", icon = "Interface\\Icons\\Ability_Mount_RidingHorse" },
            { key = "Pets", name = "TCG Toolbox: Pets", icon = "Interface\\Icons\\INV_Pet_BattlePetTraining" },
            { key = "Titles", name = "TCG Toolbox: Titles", icon = "Interface\\Icons\\INV_Misc_Note_06" },
            { key = "ExaltedReputations", name = "TCG Toolbox: Exalted Reputations", icon = "Interface\\Icons\\Achievement_Reputation_08" },
            { key = "MythicPlusRating", name = "TCG Toolbox: Mythic+ Rating", icon = "Interface\\Icons\\Achievement_Dungeon_Keystone" },
        }
        local categoryDataObjects = {}
        for _, source in ipairs(categorySources) do
            local categoryDataObject = LDB:GetDataObjectByName(source.name)
            if not categoryDataObject then
                categoryDataObject = LDB:NewDataObject(source.name, {
                    type = "data source",
                    label = source.key == "Mounts" and ns.locale.COLLECTION_TRACKER_MOUNTS
                        or source.key == "Pets" and ns.locale.COLLECTION_TRACKER_PETS
                        or source.key == "Titles" and ns.locale.COLLECTION_TRACKER_TITLES
                        or source.key == "ExaltedReputations" and ns.locale.COLLECTION_TRACKER_EXALTED_REPUTATIONS
                        or ns.locale.COLLECTION_TRACKER_MYTHIC_PLUS_RATING,
                    text = "...",
                    icon = source.icon,
                })
            end
            categoryDataObjects[source.key] = { object = categoryDataObject, source = source }
        end

        local function RefreshCollectionDataObject()
            local settings = ns.db and ns:GetModuleSettings("CollectionTracker") or collectionModule.defaults
            if settings.enabled == false or settings.showDataBar == false then
                collectionDataObject.text, collectionDataObject.label, collectionDataObject.icon = nil, nil, nil
                for _, entry in pairs(categoryDataObjects) do
                    entry.object.text, entry.object.label, entry.object.icon = nil, nil, nil
                end
                return
            end

            collectionDataObject.label = ns.locale.MODULE_COLLECTION_TRACKER
            collectionDataObject.icon = "Interface\\Icons\\Achievement_Quests_Completed_08"
            collectionDataObject.text = collectionModule:GetSummaryText()

            for category, entry in pairs(categoryDataObjects) do
                local label, text = collectionModule:GetCategoryDataBarText(category)
                if label and text then
                    entry.object.label = label
                    entry.object.icon = entry.source.icon
                    entry.object.text = text
                else
                    entry.object.text, entry.object.label, entry.object.icon = nil, nil, nil
                end
            end
        end

        collectionModule:RegisterDataRefresher(RefreshCollectionDataObject)
        collectionDataObject.OnTooltipShow = function(tooltip)
            tooltip:SetText(ns.locale.MODULE_COLLECTION_TRACKER)
            tooltip:AddLine(collectionModule:GetSummaryText(), 0.8, 0.85, 0.9, true)
        end
        for category, entry in pairs(categoryDataObjects) do
            local categoryKey, categoryEntry = category, entry
            categoryEntry.object.OnTooltipShow = function(tooltip)
                local label, text = collectionModule:GetCategoryDataBarText(categoryKey)
                tooltip:SetText(label or categoryEntry.source.name)
                if text then tooltip:AddLine(text, 0.8, 0.85, 0.9, true) end
            end
        end
        RefreshCollectionDataObject()
    end

    if photoStudioModule then
        local photoSourceName = "TCG Toolbox: Studio Photo"
        local photoDataObject = LDB:GetDataObjectByName(photoSourceName)
        if not photoDataObject then
            photoDataObject = LDB:NewDataObject(photoSourceName, {
                type = "data source",
                label = ns.locale.MODULE_MOUNT_PET_PHOTO_STUDIO,
                text = ns.locale.MODULE_MOUNT_PET_PHOTO_STUDIO,
                icon = "Interface\\Icons\\INV_Misc_Camera_01",
            })
        end
        photoDataObject.label = ns.locale.MODULE_MOUNT_PET_PHOTO_STUDIO
        photoDataObject.text = ns.locale.MODULE_MOUNT_PET_PHOTO_STUDIO
        photoDataObject.icon = "Interface\\Icons\\INV_Misc_Camera_01"
        photoDataObject.OnClick = function(_, button)
            if button == "LeftButton" then photoStudioModule:Open() end
        end
        photoDataObject.OnTooltipShow = function(tooltip)
            tooltip:SetText(ns.locale.MODULE_MOUNT_PET_PHOTO_STUDIO)
            tooltip:AddLine(ns.locale.PHOTO_STUDIO_OPEN, 0.8, 0.85, 0.9, true)
        end
    end

    dataObject.OnClick = function(_, button)
        if button == "LeftButton" and warModeModule:Toggle() then
            C_Timer.After(0.25, RefreshDataObject)
        end
    end
    dataObject.OnTooltipShow = function(tooltip)
        warModeModule:PopulateTooltip(tooltip)
    end

    local events = CreateFrame("Frame")
    for _, event in ipairs({
        "PLAYER_ENTERING_WORLD",
        "PLAYER_FLAGS_CHANGED",
        "PLAYER_UPDATE_RESTING",
        "ZONE_CHANGED",
        "ZONE_CHANGED_NEW_AREA",
        "WAR_MODE_STATUS_UPDATE",
    }) do
        events:RegisterEvent(event)
    end
    events:SetScript("OnEvent", RefreshDataObject)
    RefreshDataObject()
    initialized = true
    return true
end

local loadFrame = CreateFrame("Frame")
loadFrame:RegisterEvent("ADDON_LOADED")
loadFrame:RegisterEvent("PLAYER_LOGIN")
loadFrame:SetScript("OnEvent", function(self)
    if InitializeDataBarsIntegration() then
        self:UnregisterAllEvents()
    end
end)
InitializeDataBarsIntegration()
