local _, ns = ...

local module = {
    title = ns.locale.MODULE_WAR_MODE_STATUS,
    defaults = {
        enabled = true,
        position = { point = "CENTER", relativePoint = "CENTER", x = 0, y = -100 },
        size = { width = 100, height = 38 },
        lockSize = false,
        lockPosition = false,
        showWindow = true,
        showDataBar = true,
        showChatButton = true,
        fontSize = 14,
        fontChoice = "__global",
        boldText = false,
        textColorMode = "status",
        textColor = { r = 1, g = 1, b = 1 },
        showBorder = true,
        borderColorMode = "custom",
        borderColor = { r = 0.02, g = 0.72, b = 0.94 },
    },
}

local frame
local titleText
local statusText
local resizeGrip
local events
local UpdateDisplay
local displayRefreshers = {}

local function ApplyTextStyle()
    if not (titleText and statusText) then return end
    local settings = ns:GetModuleSettings("WarModeStatus")
    local selectedFont = settings.fontChoice == "__global"
        and EllesmereUI and EllesmereUI.GetFontPath and EllesmereUI.GetFontPath()
        or settings.customFontPath or statusText:GetFont()
    local size = settings.fontSize or module.defaults.fontSize
    local flags = settings.boldText and "THICKOUTLINE" or ""
    titleText:SetTextColor(0.8, 0.85, 0.9)
    titleText:SetFont(selectedFont, math.max(9, math.floor(size * 0.75 + 0.5)), flags)
    statusText:SetFont(selectedFont, size, flags)
    ns.WindowAppearance:ApplyTextColor(settings, { titleText, statusText }, "text")
end

local function RefreshDisplayLocations()
    local settings = ns:GetModuleSettings("WarModeStatus")
    if frame then
        frame:SetShown(settings.enabled ~= false and settings.showWindow ~= false)
    end
    for _, refresh in ipairs(displayRefreshers) do
        refresh(settings)
    end
end

function module:RegisterDisplayRefresher(callback)
    if type(callback) == "function" then
        displayRefreshers[#displayRefreshers + 1] = callback
    end
end

function module:SetDisplayLocation(settingName, enabled)
    local allowed = { showWindow = true, showDataBar = true, showChatButton = true }
    if not allowed[settingName] then return false end
    ns:GetModuleSettings("WarModeStatus")[settingName] = not not enabled
    if settingName == "showChatButton" and ns.SetWarmodeChatButtonVisible then
        ns.SetWarmodeChatButtonVisible(enabled)
    end
    RefreshDisplayLocations()
    if ns.RefreshToolboxUnlockElement then ns.RefreshToolboxUnlockElement("WarModeStatus") end
    return true
end

function module:SetTextSize(size)
    ns:GetModuleSettings("WarModeStatus").fontSize = math.max(8, math.min(48, math.floor(size + 0.5)))
    ApplyTextStyle()
end

function module:SetFontChoice(choice, fontPath)
    local settings = ns:GetModuleSettings("WarModeStatus")
    settings.fontChoice = choice or "__global"
    settings.customFontPath = settings.fontChoice == "__global" and nil or fontPath
    ApplyTextStyle()
end

function module:SetBoldText(enabled)
    ns:GetModuleSettings("WarModeStatus").boldText = not not enabled
    ApplyTextStyle()
end

local function ApplyColorSetting(key, value)
    local settings = ns:GetModuleSettings("WarModeStatus")
    settings[key] = value
    ns.WindowAppearance:ApplyBorder(frame, settings, 0.02, 0.72, 0.94, true, 0.85)
    ApplyTextStyle()
    UpdateDisplay()
end

function module:SetTextColorMode(mode) ApplyColorSetting("textColorMode", mode) end
function module:SetTextColor(color) ApplyColorSetting("textColor", color) end
function module:SetBorderVisible(visible) ApplyColorSetting("showBorder", not not visible) end
function module:SetBorderColorMode(mode) ApplyColorSetting("borderColorMode", mode) end
function module:SetBorderColor(color) ApplyColorSetting("borderColor", color) end

local function IsWarModeFeatureAvailable()
    return C_PvP and C_PvP.IsWarModeFeatureEnabled and C_PvP.IsWarModeFeatureEnabled()
end

UpdateDisplay = function()
    if not frame then
        return
    end

    if not IsWarModeFeatureAvailable() then
        statusText:SetText(ns.locale.WAR_MODE_UNAVAILABLE)
        statusText:SetTextColor(0.65, 0.65, 0.65)
        ns.WindowAppearance:ApplyTextColor(ns:GetModuleSettings("WarModeStatus"), { titleText, statusText }, "text")
        frame:SetAlpha(0.7)
        return
    end

    frame:SetAlpha(1)
    local desired = C_PvP.IsWarModeDesired()
    if desired then
        statusText:SetText(ns.locale.WAR_MODE_ACTIVE)
        statusText:SetTextColor(0.25, 0.95, 0.4)
    else
        statusText:SetText(ns.locale.WAR_MODE_OFF)
        statusText:SetTextColor(1, 0.25, 0.2)
    end
    ns.WindowAppearance:ApplyTextColor(ns:GetModuleSettings("WarModeStatus"), { titleText, statusText }, "text")
end

local function PopulateTooltip(tooltip)
    if not IsWarModeFeatureAvailable() then
        tooltip:SetText(ns.locale.WAR_MODE_TOOLTIP_TITLE)
        tooltip:AddLine(ns.locale.WAR_MODE_UNAVAILABLE, 0.65, 0.65, 0.65, true)
        return
    end

    local desired = C_PvP.IsWarModeDesired()
    local active = C_PvP.IsWarModeActive()
    tooltip:SetText(ns.locale.WAR_MODE_TOOLTIP_TITLE)
    tooltip:AddLine(string.format(ns.locale.WAR_MODE_DESIRED_LINE, desired and ns.locale.YES or ns.locale.NO), 1, 1, 1)
    tooltip:AddLine(string.format(ns.locale.WAR_MODE_ACTIVE_LINE, active and ns.locale.YES or ns.locale.NO), 1, 1, 1)

    local canToggle = C_PvP.CanToggleWarMode(not desired)
    if canToggle then
        tooltip:AddLine(ns.locale.WAR_MODE_CLICK_HINT, 0.55, 0.85, 1, true)
    elseif not C_PvP.CanToggleWarModeInArea() then
        tooltip:AddLine(ns.locale.WAR_MODE_CANT_TOGGLE_AREA, 1, 0.35, 0.3, true)
    else
        tooltip:AddLine(ns.locale.WAR_MODE_CANT_TOGGLE_NOW, 1, 0.35, 0.3, true)
    end

    local bonus = C_PvP.GetWarModeRewardBonus and C_PvP.GetWarModeRewardBonus()
    if type(bonus) == "number" and bonus > 0 then
        tooltip:AddLine(string.format(ns.locale.WAR_MODE_BONUS, bonus), 0.8, 0.8, 0.8)
    end
    tooltip:AddLine(ns.locale.WAR_MODE_MOVE_HINT, 0.65, 0.65, 0.65)
end

local function ShowTooltip(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    PopulateTooltip(GameTooltip)
    GameTooltip:Show()
end

local function ToggleWarMode()
    if not IsWarModeFeatureAvailable() then
        ns:Print(ns.locale.WAR_MODE_UNAVAILABLE)
        return false
    end

    -- Blizzard's PvP toggle API is restricted for addons. Follow the same
    -- supported route used by ElvUI: open the player spells frame on the tab
    -- containing the Blizzard War Mode control.
    if not _G.PlayerSpellsFrame and type(_G.PlayerSpellsFrame_LoadUI) == "function" then
        pcall(_G.PlayerSpellsFrame_LoadUI)
    end

    local spellsUtil = _G.PlayerSpellsUtil
    if spellsUtil and type(spellsUtil.OpenToClassTalentsTab) == "function" then
        local success = pcall(spellsUtil.OpenToClassTalentsTab)
        if success then
            return true
        end
    end

    if spellsUtil and type(spellsUtil.TogglePlayerSpellsFrame) == "function" then
        local talentTab = spellsUtil.FrameTabs and spellsUtil.FrameTabs.ClassTalents or 2
        local success = pcall(spellsUtil.TogglePlayerSpellsFrame, talentTab)
        if success then
            return true
        end
    end

    if type(_G.TogglePlayerSpellsFrame) == "function" then
        local microButton = _G.PlayerSpellsMicroButton
        local talentTab = microButton and microButton.suggestedTab or 2
        local success = pcall(_G.TogglePlayerSpellsFrame, talentTab)
        if success then
            return true
        end
    end

    ns:Print(ns.locale.WAR_MODE_OPEN_TALENTS_FAILED)
    return false
end

function module:Toggle()
    return ToggleWarMode()
end

function module:ShowTooltip(owner)
    ShowTooltip(owner)
end

function module:PopulateTooltip(tooltip)
    PopulateTooltip(tooltip)
end

function module:GetDesiredState()
    return IsWarModeFeatureAvailable() and C_PvP.IsWarModeDesired() or false
end

function module:SetSizeLocked(locked)
    local settings = ns:GetModuleSettings("WarModeStatus")
    settings.lockSize = not not locked
    if frame then
        frame:SetResizable(not settings.lockSize)
    end
    if resizeGrip then
        resizeGrip:SetShown(not settings.lockSize)
    end
end

function module:SetPositionLocked(locked)
    ns:GetModuleSettings("WarModeStatus").lockPosition = not not locked
    if ns.RefreshToolboxUnlockElement then ns.RefreshToolboxUnlockElement("WarModeStatus") end
end

function module:GetFrame()
    return frame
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
    if type(settings.size) ~= "table" then
        settings.size = {}
    end
    -- Replace the former shipped default while preserving sizes the player
    -- explicitly chose.
    if settings.size.width == 210 and settings.size.height == 58 then
        settings.size.width = module.defaults.size.width
        settings.size.height = module.defaults.size.height
    end
    for key, value in pairs(module.defaults.size) do
        if settings.size[key] == nil then
            settings.size[key] = value
        end
    end
    if settings.lockSize == nil then
        settings.lockSize = module.defaults.lockSize
    end
    if settings.lockPosition == nil then
        settings.lockPosition = module.defaults.lockPosition
    end
    for _, key in ipairs({ "showWindow", "showDataBar", "showChatButton", "fontSize", "fontChoice", "boldText" }) do
        if settings[key] == nil then settings[key] = module.defaults[key] end
    end

    if not frame then
        frame = CreateFrame("Button", "EUTGTWarModeStatusFrame", UIParent, "BackdropTemplate")
        frame:SetSize(settings.size.width, settings.size.height)
        frame:SetResizable(not settings.lockSize)
        frame:SetResizeBounds(100, 38, 500, 180)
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
            if not settings.lockPosition and IsShiftKeyDown() then self:StartMoving() end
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
        frame:SetScript("OnSizeChanged", function(_, width, height)
            settings.size.width = width
            settings.size.height = height
            if statusText then statusText:SetWidth(math.max(60, width - 24)) end
        end)

        titleText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        titleText:SetPoint("TOP", frame, "TOP", 0, -6)
        titleText:SetText(ns.locale.MODULE_WAR_MODE_STATUS:upper())
        titleText:SetTextColor(0.8, 0.85, 0.9)

        statusText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        statusText:SetPoint("BOTTOM", frame, "BOTTOM", 0, 6)
        statusText:SetWidth(math.max(60, settings.size.width - 24))
        statusText:SetTextColor(1, 1, 1)

        resizeGrip = CreateFrame("Button", nil, frame)
        resizeGrip:SetSize(14, 14)
        resizeGrip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2)
        resizeGrip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
        resizeGrip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
        resizeGrip:RegisterForDrag("LeftButton")
        resizeGrip:SetScript("OnDragStart", function()
            if not IsShiftKeyDown() then frame:StartSizing("BOTTOMRIGHT") end
        end)
        resizeGrip:SetScript("OnDragStop", function()
            frame:StopMovingOrSizing()
        end)
        resizeGrip:SetShown(not settings.lockSize)

        local position = settings.position
        frame:SetPoint(position.point, UIParent, position.relativePoint, position.x, position.y)
    end

    ApplyTextStyle()
    ns.WindowAppearance:ApplyBorder(frame, settings, 0.02, 0.72, 0.94, true, 0.85)
    RefreshDisplayLocations()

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
    if ns.RefreshToolboxUnlockElement then ns.RefreshToolboxUnlockElement("WarModeStatus") end
end

function module:Disable()
    if events then
        events:UnregisterAllEvents()
    end
    if frame then
        frame:Hide()
    end
    RefreshDisplayLocations()
    if ns.RefreshToolboxUnlockElement then ns.RefreshToolboxUnlockElement("WarModeStatus") end
end

ns:RegisterModule("WarModeStatus", module)
