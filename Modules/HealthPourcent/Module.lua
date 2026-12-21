local _, ns = ...

local module = {
    title = ns.locale.MODULE_HEALTH_PERCENT,
    defaults = {
        enabled = true,
        position = { point = "CENTER", relativePoint = "CENTER", x = 0, y = 0 },
        size = { width = 72, height = 36 },
        showFrame = true,
        boldText = true,
        lockSize = false,
        lockPosition = false,
        fontSize = 18,
        decimalPlaces = 0,
        fontChoice = "__global",
        textColorMode = "thresholds",
        textColor = { r = 1, g = 1, b = 1 },
        showBorder = true,
        borderColorMode = "custom",
        borderColor = { r = 0.15, g = 0.65, b = 0.95 },
    },
}

local frame
local valueText
local fullText
local precisionCurves = {}
local formats = { "%.1f%%", "%.2f%%" }
local resizeGrip
local events
local healthColorCurve
local fontPath
local fontHeight
local fontFlags
local colorErrorReported

local function GetHealthColorCurve()
    if healthColorCurve then
        return healthColorCurve
    end
    if not (C_CurveUtil and C_CurveUtil.CreateColorCurve and Enum and Enum.LuaCurveType) then
        return nil
    end

    local curve = C_CurveUtil.CreateColorCurve()
    curve:SetType(Enum.LuaCurveType.Step)
    curve:AddPoint(0.0, CreateColor(1, 0.2, 0.2, 1))
    curve:AddPoint(0.2, CreateColor(1, 0.55, 0, 1))
    curve:AddPoint(0.4, CreateColor(1, 1, 1, 1))
    curve:AddPoint(1.0, CreateColor(1, 1, 1, 1))
    healthColorCurve = curve
    return curve
end

-- Health may be secret in combat. Use the red and green channels as
-- complementary opacities when the displayed percentage rounds to 100.
local function UpdatePercentage(places)
    local percent = UnitHealthPercent("target", true, CurveConstants.ScaleTo100)
    if not formats[places] then
        fullText:Hide()
        valueText:SetAlpha(1)
        valueText:SetFormattedText("%.0f%%", percent)
        return
    end

    local curve = precisionCurves[places]
    if not curve then
        curve = C_CurveUtil.CreateColorCurve()
        curve:SetType(Enum.LuaCurveType.Step)
        curve:AddPoint(0, CreateColor(1, 0, 0, 1))
        curve:AddPoint(1 - 0.005 / 10 ^ places, CreateColor(0, 1, 0, 1))
        curve:AddPoint(1, CreateColor(0, 1, 0, 1))
        precisionCurves[places] = curve
    end
    local decimalAlpha, fullAlpha = UnitHealthPercent("target", true, curve):GetRGB()
    valueText:SetFormattedText(formats[places], percent)
    valueText:SetAlpha(decimalAlpha)
    fullText:SetAlpha(fullAlpha)
    fullText:Show()
end

local function UpdateDisplay()
    if not frame then
        return
    end

    if not UnitExists("target") then
        frame:Hide()
        return
    end

    frame:Show()
    local settings = ns:GetModuleSettings("HealthPourcent")
    UpdatePercentage(settings.decimalPlaces)

    local colorCurve = GetHealthColorCurve()
    if colorCurve then
        local success, errorMessage = pcall(function()
            local color = UnitHealthPercent("target", true, colorCurve)
            valueText:SetTextColor(color:GetRGB())
            fullText:SetTextColor(color:GetRGB())
        end)
        if success then
            colorErrorReported = nil
        else
            valueText:SetTextColor(1, 1, 1)
            fullText:SetTextColor(1, 1, 1)
            if not colorErrorReported then
                colorErrorReported = true
                ns:Print(string.format(ns.locale.HEALTH_COLOR_FAILED, tostring(errorMessage)))
            end
        end
    else
        valueText:SetTextColor(1, 1, 1)
        fullText:SetTextColor(1, 1, 1)
    end
    ns.WindowAppearance:ApplyTextColor(settings, { valueText, fullText }, "text")
end

local function ApplyAppearance()
    if not frame then
        return
    end

    local settings = ns:GetModuleSettings("HealthPourcent")
    local frameAlpha = settings.showFrame == false and 0 or 0.9
    frame:SetBackdropColor(0.04, 0.04, 0.04, frameAlpha)
    ns.WindowAppearance:ApplyBorder(frame, settings, 0.15, 0.65, 0.95, settings.showFrame ~= false, 0.95)

    if valueText and fontPath and fontHeight then
        local selectedFont = settings.fontChoice == "__global"
            and EllesmereUI and EllesmereUI.GetFontPath and EllesmereUI.GetFontPath()
            or settings.customFontPath or fontPath
        for _, label in ipairs({ valueText, fullText }) do
            label:SetFont(selectedFont, settings.fontSize or fontHeight,
                settings.boldText and "THICKOUTLINE" or (fontFlags or ""))
        end
    end

    if resizeGrip then
        resizeGrip:SetShown(settings.lockSize ~= true)
    end
    if frame then
        frame:SetResizable(settings.lockSize ~= true)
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
    if type(settings.size) ~= "table" then
        settings.size = {}
    end
    for key, value in pairs(module.defaults.size) do
        if settings.size[key] == nil then
            settings.size[key] = value
        end
    end
    if settings.showFrame == nil then
        settings.showFrame = module.defaults.showFrame
    end
    if settings.boldText == nil then
        settings.boldText = module.defaults.boldText
    end
    if settings.lockSize == nil then
        settings.lockSize = module.defaults.lockSize
    end
    if settings.lockPosition == nil then
        settings.lockPosition = module.defaults.lockPosition
    end
    if settings.fontSize == nil then
        settings.fontSize = module.defaults.fontSize
    end
    if settings.fontChoice == nil then
        settings.fontChoice = module.defaults.fontChoice
    end
    if not frame then
        frame = CreateFrame("Frame", "EUTGTHealthPourcentFrame", UIParent, "BackdropTemplate")
        frame:SetSize(settings.size.width, settings.size.height)
        frame:SetResizable(true)
        frame:SetResizeBounds(72, 36, 320, 160)
        frame:SetFrameStrata("MEDIUM")
        frame:SetClampedToScreen(true)
        frame:SetMovable(true)
        frame:EnableMouse(true)
        frame:RegisterForDrag("LeftButton")
        frame:SetScript("OnDragStart", function(self)
            if settings.lockPosition or not IsShiftKeyDown() then return end
            self:StartMoving()
        end)
        frame:SetScript("OnDragStop", function(self)
            self:StopMovingOrSizing()
            SavePosition()
        end)
        frame:SetScript("OnSizeChanged", function(_, width, height)
            settings.size.width = width
            settings.size.height = height
        end)
        frame:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
        frame:SetBackdropColor(0.04, 0.04, 0.04, 0.9)
        frame:SetBackdropBorderColor(0.15, 0.65, 0.95, 0.95)

        valueText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        fullText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        for _, label in ipairs({ valueText, fullText }) do
            label:SetAllPoints(frame)
            label:SetJustifyH("CENTER")
            label:SetJustifyV("MIDDLE")
            label:SetWordWrap(false)
        end
        fullText:SetText("100%")
        fullText:Hide()
        valueText:SetTextColor(1, 1, 1)
        fontPath, fontHeight, fontFlags = valueText:GetFont()
        frame:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(ns.locale.HEALTH_TOOLTIP_TITLE)
            GameTooltip:AddLine(ns.locale.HEALTH_MOVE_HINT, 0.8, 0.8, 0.8)
            GameTooltip:AddLine(ns.locale.HEALTH_RESIZE_HINT, 0.8, 0.8, 0.8)
            GameTooltip:Show()
        end)
        frame:SetScript("OnLeave", function() GameTooltip:Hide() end)

        resizeGrip = CreateFrame("Button", nil, frame)
        resizeGrip:SetSize(14, 14)
        resizeGrip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2)
        resizeGrip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
        resizeGrip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
        resizeGrip:RegisterForDrag("LeftButton")
        resizeGrip:SetScript("OnDragStart", function()
            if not ns:GetModuleSettings("HealthPourcent").lockSize then
                frame:StartSizing("BOTTOMRIGHT")
            end
        end)
        resizeGrip:SetScript("OnDragStop", function()
            frame:StopMovingOrSizing()
        end)

        local position = settings.position
        frame:SetPoint(position.point, UIParent, position.relativePoint, position.x, position.y)
    end

    ApplyAppearance()

    if not events then
        events = CreateFrame("Frame")
        events:SetScript("OnEvent", UpdateDisplay)
    end
    events:UnregisterAllEvents()
    events:RegisterEvent("PLAYER_TARGET_CHANGED")
    events:RegisterUnitEvent("UNIT_HEALTH", "target")
    events:RegisterUnitEvent("UNIT_MAXHEALTH", "target")
    UpdateDisplay()
    if ns.RefreshToolboxUnlockElement then ns.RefreshToolboxUnlockElement("HealthPourcent") end
end

function module:SetFrameVisible(visible)
    local settings = ns:GetModuleSettings("HealthPourcent")
    settings.showFrame = not not visible
    ApplyAppearance()
end

function module:SetBoldText(enabled)
    local settings = ns:GetModuleSettings("HealthPourcent")
    settings.boldText = not not enabled
    ApplyAppearance()
    UpdateDisplay()
end

function module:SetTextSize(size)
    local settings = ns:GetModuleSettings("HealthPourcent")
    settings.fontSize = math.max(8, math.min(48, math.floor(size + 0.5)))
    ApplyAppearance()
end

function module:SetDecimalPlaces(value)
    local settings = ns:GetModuleSettings("HealthPourcent")
    settings.decimalPlaces = math.max(0, math.min(2, math.floor(value + 0.5)))
    if settings.enabled then UpdateDisplay() end
end

function module:SetFontChoice(choice, fontPathValue)
    local settings = ns:GetModuleSettings("HealthPourcent")
    settings.fontChoice = choice or "__global"
    settings.customFontPath = settings.fontChoice == "__global" and nil or fontPathValue
    ApplyAppearance()
end

function module:SetSizeLocked(locked)
    local settings = ns:GetModuleSettings("HealthPourcent")
    settings.lockSize = not not locked
    ApplyAppearance()
end

function module:SetPositionLocked(locked)
    ns:GetModuleSettings("HealthPourcent").lockPosition = not not locked
    if ns.RefreshToolboxUnlockElement then ns.RefreshToolboxUnlockElement("HealthPourcent") end
end

local function ApplyColorSetting(key, value)
    ns:GetModuleSettings("HealthPourcent")[key] = value
    ApplyAppearance()
    UpdateDisplay()
end

function module:SetTextColorMode(mode) ApplyColorSetting("textColorMode", mode) end
function module:SetTextColor(color) ApplyColorSetting("textColor", color) end
function module:SetBorderVisible(visible) ApplyColorSetting("showBorder", not not visible) end
function module:SetBorderColorMode(mode) ApplyColorSetting("borderColorMode", mode) end
function module:SetBorderColor(color) ApplyColorSetting("borderColor", color) end

function module:GetFrame()
    return frame
end

function module:Disable()
    if events then
        events:UnregisterAllEvents()
    end
    if frame then
        frame:Hide()
    end
    if ns.RefreshToolboxUnlockElement then ns.RefreshToolboxUnlockElement("HealthPourcent") end
end

ns:RegisterModule("HealthPourcent", module)
