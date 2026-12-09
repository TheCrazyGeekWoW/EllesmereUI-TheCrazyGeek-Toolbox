local _, ns = ...

local module = {
    title = ns.locale.MODULE_HEALTH_PERCENT,
    defaults = {
        enabled = true,
        position = { point = "CENTER", relativePoint = "CENTER", x = 0, y = 0 },
    },
}

local frame
local valueText
local events

local function UpdateDisplay()
    if not frame then
        return
    end

    if not UnitExists("target") then
        frame:Hide()
        return
    end

    frame:Show()
    local curve = CurveConstants and CurveConstants.ScaleTo100
    local percent = UnitHealthPercent("target", true, curve)
    if percent then
        valueText:SetFormattedText("%.0f%%", percent)
    else
        valueText:SetText("--%")
    end
end

local function SavePosition()
    local point, _, relativePoint, x, y = frame:GetPoint(1)
    local position = ns:GetModuleSettings("HealthPourcent").position
    position.point = point or "CENTER"
    position.relativePoint = relativePoint or "CENTER"
    position.x = x or 0
    position.y = y or 0
end

function module:Enable()
    local settings = ns:GetModuleSettings("HealthPourcent")
    if type(settings.position) ~= "table" then
        settings.position = {}
    end
    for key, value in pairs(module.defaults.position) do
        if settings.position[key] == nil then
            settings.position[key] = value
        end
    end
    if not frame then
        frame = CreateFrame("Frame", "EUTGTHealthPourcentFrame", UIParent, "BackdropTemplate")
        frame:SetSize(150, 54)
        frame:SetFrameStrata("MEDIUM")
        frame:SetClampedToScreen(true)
        frame:SetMovable(true)
        frame:EnableMouse(true)
        frame:RegisterForDrag("LeftButton")
        frame:SetScript("OnDragStart", function(self)
            if not IsShiftKeyDown() then return end
            self:StartMoving()
        end)
        frame:SetScript("OnDragStop", function(self)
            self:StopMovingOrSizing()
            SavePosition()
        end)
        frame:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
        frame:SetBackdropColor(0.04, 0.04, 0.04, 0.9)
        frame:SetBackdropBorderColor(0.15, 0.65, 0.95, 0.95)

        valueText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        valueText:SetPoint("CENTER")
        valueText:SetTextColor(1, 1, 1)
        frame:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText("Health Pourcent — Target")
            GameTooltip:AddLine("Shift-drag to move", 0.8, 0.8, 0.8)
            GameTooltip:Show()
        end)
        frame:SetScript("OnLeave", function() GameTooltip:Hide() end)

        local position = settings.position
        frame:SetPoint(position.point, UIParent, position.relativePoint, position.x, position.y)
    end

    if not events then
        events = CreateFrame("Frame")
        events:SetScript("OnEvent", UpdateDisplay)
    end
    events:UnregisterAllEvents()
    events:RegisterEvent("PLAYER_TARGET_CHANGED")
    events:RegisterUnitEvent("UNIT_HEALTH", "target")
    events:RegisterUnitEvent("UNIT_MAXHEALTH", "target")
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

ns:RegisterModule("HealthPourcent", module)
