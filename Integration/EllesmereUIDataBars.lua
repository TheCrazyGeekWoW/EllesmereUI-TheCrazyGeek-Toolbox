local _, ns = ...

local module = ns.modules.WarModeStatus
if not module or not LibStub then
    return
end

local LDB = LibStub:GetLibrary("LibDataBroker-1.1", true)
if not LDB then
    return
end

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
    if not dataObject then
        return
    end
    local settings = ns.db and ns:GetModuleSettings("WarModeStatus") or module.defaults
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
    else
        if C_PvP.IsWarModeDesired() then
            status = ns.locale.WAR_MODE_ON_SHORT
            dataObject.iconR, dataObject.iconG, dataObject.iconB = 0.25, 0.95, 0.4
        else
            status = ns.locale.WAR_MODE_OFF_SHORT
            dataObject.iconR, dataObject.iconG, dataObject.iconB = 1, 0.25, 0.2
        end
    end
    dataObject.text = string.format(ns.locale.WAR_MODE_BAR_TEXT, status)
end

module:RegisterDisplayRefresher(RefreshDataObject)

local collectionModule = ns.modules.CollectionTracker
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
    if button == "LeftButton" then
        if module:Toggle() then
            C_Timer.After(0.25, RefreshDataObject)
        end
    end
end
dataObject.OnTooltipShow = function(tooltip)
    module:PopulateTooltip(tooltip)
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_FLAGS_CHANGED")
events:RegisterEvent("PLAYER_UPDATE_RESTING")
events:RegisterEvent("ZONE_CHANGED")
events:RegisterEvent("ZONE_CHANGED_NEW_AREA")
events:RegisterEvent("WAR_MODE_STATUS_UPDATE")
events:SetScript("OnEvent", RefreshDataObject)
RefreshDataObject()
