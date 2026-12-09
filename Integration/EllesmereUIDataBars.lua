local _, ns = ...

local module = ns.modules.WarModeStatus
if not module or not LibStub then
    return
end

local LDB = LibStub:GetLibrary("LibDataBroker-1.1", true)
if not LDB then
    return
end

local sourceName = "TheCrazyGeek Toolbox: War Mode"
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
    local available = C_PvP and C_PvP.IsWarModeFeatureEnabled and C_PvP.IsWarModeFeatureEnabled()
    local status
    if not available then
        status = ns.locale.WAR_MODE_UNAVAILABLE_SHORT
    else
        status = C_PvP.IsWarModeDesired() and ns.locale.WAR_MODE_ON_SHORT or ns.locale.WAR_MODE_OFF_SHORT
    end
    dataObject.text = string.format(ns.locale.WAR_MODE_BAR_TEXT, status)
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
