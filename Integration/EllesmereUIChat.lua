local _, ns = ...

local module = ns.modules.WarModeStatus
local integration = CreateFrame("Frame")
local button
local label
local icon
local elapsed = 0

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

    -- Add a separate, addon-owned sidebar button after the last visible EUI
    -- icon. The EUI Chat addon has no public API for third-party sidebar icons.
    local refs = {
        showFriends = "friendsBtn",
        showGuild = "guildBtn",
        showCommunities = "communitiesBtn",
        showDurability = "durabilityBtn",
        showCopy = "copyBtn",
        showPortals = "portalBtn",
        showVoice = "voiceBtn",
        showChatMenu = "chatMenuBtn",
        showSettings = "settingsBtn",
    }
    local anchor
    for _, key in ipairs(chatData._iconChainOrder or {}) do
        local ref = refs[key]
        local candidate = ref and chatData[ref]
        if candidate and candidate:IsShown() then
            anchor = candidate
        end
    end
    if anchor then
        button:SetPoint("TOP", anchor, "BOTTOM", 0, -4)
    else
        button:SetPoint("TOP", sidebar, "TOP", 0, -5)
    end

    integration:SetScript("OnUpdate", function(_, delta)
        elapsed = elapsed + delta
        if elapsed < 0.1 then return end
        elapsed = 0
        local settings = ns.db and ns:GetModuleSettings("WarModeStatus") or module.defaults
        local shown = settings.enabled ~= false and settings.showChatButton ~= false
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
integration:SetScript("OnEvent", function(_, event)
    if button then
        PaintButton()
    else
        C_Timer.After(0.5, TryCreateButton)
    end
end)
C_Timer.After(0.5, TryCreateButton)
