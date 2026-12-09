local _, ns = ...

local module = {
    title = ns.locale.MODULE_WAR_MODE_STATUS,
    defaults = {
        enabled = true,
        position = { point = "CENTER", relativePoint = "CENTER", x = 0, y = -100 },
    },
}

local frame
local statusText
local events

local function IsWarModeFeatureAvailable()
    return C_PvP and C_PvP.IsWarModeFeatureEnabled and C_PvP.IsWarModeFeatureEnabled()
end

local function UpdateDisplay()
    if not frame then
        return
    end

    if not IsWarModeFeatureAvailable() then
        statusText:SetText(ns.locale.WAR_MODE_UNAVAILABLE)
        statusText:SetTextColor(0.65, 0.65, 0.65)
        frame:SetAlpha(0.7)
        return
    end

    frame:SetAlpha(1)
    local desired = C_PvP.IsWarModeDesired()
    local active = C_PvP.IsWarModeActive()

    if active then
        statusText:SetText(ns.locale.WAR_MODE_ACTIVE)
        statusText:SetTextColor(1, 0.25, 0.2)
    elseif desired then
        statusText:SetText(ns.locale.WAR_MODE_DESIRED_SAFE)
        statusText:SetTextColor(1, 0.72, 0.15)
    else
        statusText:SetText(ns.locale.WAR_MODE_OFF)
        statusText:SetTextColor(0.2, 0.9, 0.4)
    end
end

local function ShowTooltip(self)
    if not IsWarModeFeatureAvailable() then
        return
    end

    local desired = C_PvP.IsWarModeDesired()
    local active = C_PvP.IsWarModeActive()
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(ns.locale.WAR_MODE_TOOLTIP_TITLE)
    GameTooltip:AddLine(string.format(ns.locale.WAR_MODE_DESIRED_LINE, desired and ns.locale.YES or ns.locale.NO), 1, 1, 1)
    GameTooltip:AddLine(string.format(ns.locale.WAR_MODE_ACTIVE_LINE, active and ns.locale.YES or ns.locale.NO), 1, 1, 1)

    local canToggle = C_PvP.CanToggleWarMode(not desired)
    if canToggle then
        GameTooltip:AddLine(ns.locale.WAR_MODE_CLICK_HINT, 0.55, 0.85, 1, true)
    elseif not C_PvP.CanToggleWarModeInArea() then
        GameTooltip:AddLine(ns.locale.WAR_MODE_CANT_TOGGLE_AREA, 1, 0.35, 0.3, true)
    else
        GameTooltip:AddLine(ns.locale.WAR_MODE_CANT_TOGGLE_NOW, 1, 0.35, 0.3, true)
    end

    local bonus = C_PvP.GetWarModeRewardBonus and C_PvP.GetWarModeRewardBonus()
    if type(bonus) == "number" and bonus > 0 then
        GameTooltip:AddLine(string.format(ns.locale.WAR_MODE_BONUS, bonus), 0.8, 0.8, 0.8)
    end
    GameTooltip:AddLine(ns.locale.WAR_MODE_MOVE_HINT, 0.65, 0.65, 0.65)
    GameTooltip:Show()
end

local function ToggleWarMode()
    local desired = C_PvP.IsWarModeDesired()
    local newDesired = not desired
    if not C_PvP.CanToggleWarMode(newDesired) then
        local message = C_PvP.CanToggleWarModeInArea()
            and ns.locale.WAR_MODE_CANT_TOGGLE_NOW
            or ns.locale.WAR_MODE_CANT_TOGGLE_AREA
        ns:Print(message)
        return
    end

    local success = pcall(C_PvP.SetWarModeDesired, newDesired)
    if not success then
        ns:Print(ns.locale.WAR_MODE_TOGGLE_FAILED)
    end
end

local function SavePosition()
    local point, _, relativePoint, x, y = frame:GetPoint(1)
    local position = ns:GetModuleSettings("WarModeStatus").position
    position.point = point or "CENTER"
    position.relativePoint = relativePoint or "CENTER"
    position.x = x or 0
    position.y = y or -100
end

function module:Enable()
    local settings = ns:GetModuleSettings("WarModeStatus")
    if type(settings.position) ~= "table" then
        settings.position = {}
    end
    for key, value in pairs(module.defaults.position) do
        if settings.position[key] == nil then
            settings.position[key] = value
        end
    end

    if not frame then
        frame = CreateFrame("Button", "EUTGTWarModeStatusFrame", UIParent, "BackdropTemplate")
        frame:SetSize(210, 58)
        frame:SetFrameStrata("MEDIUM")
        frame:SetClampedToScreen(true)
        frame:SetMovable(true)
        frame:EnableMouse(true)
        frame:RegisterForClicks("LeftButtonUp")
        frame:RegisterForDrag("LeftButton")
        frame:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
        frame:SetBackdropColor(0.035, 0.04, 0.045, 0.92)
        frame:SetBackdropBorderColor(0.02, 0.72, 0.94, 0.85)
        frame:SetScript("OnDragStart", function(self)
            if IsShiftKeyDown() then self:StartMoving() end
        end)
        frame:SetScript("OnDragStop", function(self)
            self:StopMovingOrSizing()
            SavePosition()
        end)
        frame:SetScript("OnClick", function(_, button)
            if button == "LeftButton" and not IsShiftKeyDown() then
                ToggleWarMode()
            end
        end)
        frame:SetScript("OnEnter", ShowTooltip)
        frame:SetScript("OnLeave", function() GameTooltip:Hide() end)

        local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        title:SetPoint("TOP", frame, "TOP", 0, -9)
        title:SetText(ns.locale.MODULE_WAR_MODE_STATUS:upper())
        title:SetTextColor(0.8, 0.85, 0.9)

        statusText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        statusText:SetPoint("BOTTOM", frame, "BOTTOM", 0, 9)
        statusText:SetTextColor(1, 1, 1)

        local position = settings.position
        frame:SetPoint(position.point, UIParent, position.relativePoint, position.x, position.y)
    end

    if not events then
        events = CreateFrame("Frame")
        events:SetScript("OnEvent", UpdateDisplay)
    end
    events:UnregisterAllEvents()
    events:RegisterEvent("PLAYER_ENTERING_WORLD")
    events:RegisterEvent("PLAYER_UPDATE_RESTING")
    events:RegisterEvent("PLAYER_FLAGS_CHANGED")
    events:RegisterEvent("ZONE_CHANGED")
    events:RegisterEvent("ZONE_CHANGED_NEW_AREA")
    events:RegisterEvent("WAR_MODE_STATUS_UPDATE")
    UpdateDisplay()
end

function module:Disable()
    if events then
        events:UnregisterAllEvents()
    end
    if frame then
        frame:Hide()
    end
end

ns:RegisterModule("WarModeStatus", module)
