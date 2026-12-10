local _, ns = ...

local warModeModule = ns.modules.WarModeStatus
local collectionModule = ns.modules.CollectionTracker
if not warModeModule then
    return
end

local initialized

local function InitializeDataBarsIntegration()
    if initialized or not LibStub then return initialized end
    local LDB = LibStub:GetLibrary("LibDataBroker-1.1", true)
    if not LDB then return false end

    local sourceName = "TheCrazyGeek Toolbox: Warmode"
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
        local collectionSourceName = "TheCrazyGeek Toolbox: Collection Tracker"
        local collectionDataObject = LDB:GetDataObjectByName(collectionSourceName)
        if not collectionDataObject then
            collectionDataObject = LDB:NewDataObject(collectionSourceName, {
                type = "data source",
                label = ns.locale.MODULE_COLLECTION_TRACKER,
                text = "...",
                icon = "Interface\\Icons\\Achievement_Quests_Completed_08",
            })
        end

        local function RefreshCollectionDataObject()
            local settings = ns.db and ns:GetModuleSettings("CollectionTracker") or collectionModule.defaults
            if settings.enabled == false or settings.showDataBar == false then
                collectionDataObject.text = nil
                collectionDataObject.label = nil
                collectionDataObject.icon = nil
                return
            end

            collectionDataObject.label = ns.locale.MODULE_COLLECTION_TRACKER
            collectionDataObject.icon = "Interface\\Icons\\Achievement_Quests_Completed_08"
            collectionDataObject.text = collectionModule:GetSummaryText()
        end

        collectionModule:RegisterDataRefresher(RefreshCollectionDataObject)
        collectionDataObject.OnTooltipShow = function(tooltip)
            tooltip:SetText(ns.locale.MODULE_COLLECTION_TRACKER)
            tooltip:AddLine(collectionModule:GetSummaryText(), 0.8, 0.85, 0.9, true)
        end
        RefreshCollectionDataObject()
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
