local _, ns = ...

local module = ns.modules.WarModeStatus
local integration = CreateFrame("Frame")
local button
local label
local icon
local elapsed = 0
local ECHAT

local function GetECHAT()
    local EUI = _G.EllesmereUI
    local chatNS = EUI and EUI._ModuleNS and EUI._ModuleNS.EllesmereUIChat
    return chatNS and chatNS.ECHAT
end

local function InstallSidebarChain()
    ECHAT = GetECHAT()
    if not ECHAT or type(ECHAT.ResolveSidebarIconOrder) ~= "function"
        or type(ECHAT.SIDEBAR_CHAIN_REFS) ~= "table" then
        return false
    end

    ECHAT.SIDEBAR_CHAIN_REFS.showWarmode = { btn = "warmodeBtn" }
    if not ECHAT._eutgtWarmodeResolver then
        local originalResolver = ECHAT.ResolveSidebarIconOrder
        ECHAT.ResolveSidebarIconOrder = function(...)
            local keys = originalResolver(...)
            local found
            for _, key in ipairs(keys) do
                if key == "showWarmode" then found = true; break end
            end
            if not found then
                local config = ECHAT.DB and ECHAT.DB()
                local desiredOrder = config and config.sidebarIconOrder
                    and config.sidebarIconOrder.showWarmode
                local insertAt = #keys + 1
                if type(desiredOrder) == "number" then
                    for index, key in ipairs(keys) do
                        local otherOrder = config.sidebarIconOrder[key]
                        if type(otherOrder) == "number" and otherOrder > desiredOrder then
                            insertAt = index
                            break
                        end
                    end
                end
                table.insert(keys, insertAt, "showWarmode")
            end
            return keys
        end
        ECHAT._eutgtWarmodeResolver = true
    end
    return true
end

local function InstallSidebarOptions()
    InstallSidebarChain()
    local EUI = _G.EllesmereUI
    if not ECHAT or not EUI or type(EUI.BuildReorderCBDropdown) ~= "function"
        or EUI._eutgtWarmodeDropdownHook then
        return
    end

    local originalBuilder = EUI.BuildReorderCBDropdown
    EUI.BuildReorderCBDropdown = function(parentFrame, width, frameLevel, items, getValue, setValue, options)
        local containsWarmode = false
        for _, item in ipairs(items or {}) do
            if item.key == "showWarmode" then
                item.label = ns.locale.WAR_MODE_CHAT_BUTTON
                containsWarmode = true
                break
            end
        end
        if not containsWarmode then
            return originalBuilder(parentFrame, width, frameLevel, items, getValue, setValue, options)
        end

        local wrappedGet = function(key, ...)
            if key == "showWarmode" then
                local settings = ns.db and ns:GetModuleSettings("WarModeStatus") or module.defaults
                return settings.showChatButton ~= false
            end
            return getValue(key, ...)
        end
        local wrappedSet = function(key, value, ...)
            if key == "showWarmode" then
                module:SetDisplayLocation("showChatButton", value)
            end
            return setValue(key, value, ...)
        end
        return originalBuilder(parentFrame, width, frameLevel, items, wrappedGet, wrappedSet, options)
    end
    EUI._eutgtWarmodeDropdownHook = true
end

function ns.SetWarmodeChatButtonVisible(visible)
    InstallSidebarChain()
    if not (ECHAT and ECHAT.DB) then return end
    ECHAT.DB().showWarmode = not not visible
    if ECHAT.ApplySidebarIcons then ECHAT.ApplySidebarIcons() end
end

local function PaintButton()
    if not button then
        return
    end

    if not C_PvP or not C_PvP.IsWarModeFeatureEnabled or not C_PvP.IsWarModeFeatureEnabled() then
        label:SetText(ns.locale.WAR_MODE_UNAVAILABLE_SHORT)
        label:SetTextColor(0.65, 0.65, 0.65)
        icon:SetVertexColor(0.65, 0.65, 0.65)
        return
    end

    local desired = C_PvP.IsWarModeDesired()
    label:SetText(desired and ns.locale.WAR_MODE_ON_SHORT or ns.locale.WAR_MODE_OFF_SHORT)
    if desired then
        label:SetTextColor(0.25, 0.95, 0.4)
        icon:SetVertexColor(0.25, 0.95, 0.4)
    else
        label:SetTextColor(1, 0.25, 0.2)
        icon:SetVertexColor(1, 0.25, 0.2)
    end
end

local function TryCreateButton()
    InstallSidebarOptions()
    if button or not IsAddOnLoaded("EllesmereUIChat") then
        return
    end

    local EUI = _G.EllesmereUI
    local getChatData = EUI and EUI._chatCFD
    if type(getChatData) ~= "function" or not _G.ChatFrame1 then
        return
    end

    local chatData = getChatData(_G.ChatFrame1)
    local sidebar = chatData and chatData.sidebar
    if not sidebar then
        return
    end

    button = CreateFrame("Button", nil, sidebar)
    button:SetSize(34, 34)
    button:SetFrameLevel(sidebar:GetFrameLevel() + 10)
    button:EnableMouse(true)
    button:RegisterForClicks("LeftButtonUp")

    icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetSize(20, 20)
    icon:SetPoint("TOP", button, "TOP", 0, -1)
    icon:SetTexture("Interface\\Icons\\ui_warmode")

    label = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    label:SetPoint("BOTTOM", button, "BOTTOM", 0, 0)
    label:SetText(ns.locale.WAR_MODE_OFF_SHORT)

    button:SetScript("OnClick", function(_, mouseButton)
        if mouseButton == "LeftButton" then
            if module:Toggle() then
                C_Timer.After(0.25, PaintButton)
            end
        end
    end)
    button:SetScript("OnEnter", function(self)
        module:ShowTooltip(self)
        icon:SetAlpha(1)
    end)
    button:SetScript("OnLeave", function()
        GameTooltip:Hide()
        icon:SetAlpha(0.65)
    end)
    icon:SetAlpha(0.65)

    -- The Chat integration uses internal sidebar hooks when present, without
    -- changing any EllesmereUI files. Keep this button owned by the Toolbox.
    chatData.warmodeBtn = button
    button:SetPoint("TOP", sidebar, "TOP", 0, -5)
    local chained = InstallSidebarChain()
    if ECHAT and ECHAT.ApplySidebarIcons then ECHAT.ApplySidebarIcons() end
    if not chained then
        -- Fallback for Chat versions without the internal chain integration.
        local fallbackRefs = {
            "friendsBtn", "guildBtn", "communitiesBtn", "durabilityBtn", "copyBtn",
            "portalBtn", "voiceBtn", "chatMenuBtn", "settingsBtn",
        }
        local anchor
        for _, ref in ipairs(fallbackRefs) do
            local candidate = chatData[ref]
            if candidate and candidate:IsShown() then anchor = candidate end
        end
        if anchor then
            button:SetPoint("TOP", anchor, "BOTTOM", 0, -4)
        end
    end

    integration:SetScript("OnUpdate", function(_, delta)
        elapsed = elapsed + delta
        if elapsed < 0.1 then return end
        elapsed = 0
        local settings = ns.db and ns:GetModuleSettings("WarModeStatus") or module.defaults
        local chatConfig = ECHAT and ECHAT.DB and ECHAT.DB()
        local shown = settings.enabled ~= false and settings.showChatButton ~= false
            and (not chatConfig or chatConfig.showWarmode ~= false)
            and sidebar:IsShown() and sidebar:GetAlpha() > 0.03
        button:SetShown(shown)
        if shown then PaintButton() end
    end)

    PaintButton()
end

integration:RegisterEvent("PLAYER_LOGIN")
integration:RegisterEvent("PLAYER_ENTERING_WORLD")
integration:RegisterEvent("PLAYER_FLAGS_CHANGED")
integration:RegisterEvent("WAR_MODE_STATUS_UPDATE")
integration:RegisterEvent("ZONE_CHANGED_NEW_AREA")
integration:RegisterEvent("ADDON_LOADED")
integration:SetScript("OnEvent", function(_, event)
    if event == "ADDON_LOADED" then InstallSidebarOptions() end
    if button then
        PaintButton()
    else
        C_Timer.After(0.5, TryCreateButton)
    end
end)
InstallSidebarOptions()
C_Timer.After(0.5, TryCreateButton)
