local _, ns = ...

local module = {
    title = ns.locale.MODULE_ADVANCED_WORLD_MAP,
    defaults = {
        -- The user's EllesmereUI install already includes a World Map skin.
        enabled = false,
    },
}

local requested = false
local skinState
local visualCache = setmetatable({}, { __mode = "k" })
local eventFrame = CreateFrame("Frame")

local function IsInCombat()
    return InCombatLockdown and InCombatLockdown()
end

local function SaveAndFadeTextures(frame, state)
    if not frame or (frame.IsForbidden and frame:IsForbidden()) then
        return
    end

    local regions = { frame:GetRegions() }
    for _, region in ipairs(regions) do
        if region and region.IsObjectType and region:IsObjectType("Texture") then
            if state.alphas[region] == nil then
                state.alphas[region] = region:GetAlpha()
            end
            region:SetAlpha(0)
        end
    end
end

local function SaveAndFadeTexture(texture, state)
    if not texture or not texture.IsObjectType or not texture:IsObjectType("Texture") then
        return
    end
    if state.alphas[texture] == nil then
        state.alphas[texture] = texture:GetAlpha()
    end
    texture:SetAlpha(0)
end

local function AddPanel(frame, state, alpha)
    if not frame or (frame.IsForbidden and frame:IsForbidden()) then
        return
    end

    local parts = visualCache[frame]
    if not parts then
        parts = {}
        visualCache[frame] = parts
    end

    local panel = parts.panel
    if not panel then
        panel = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
        panel:SetAllPoints(frame)
        parts.panel = panel
    end
    panel:SetColorTexture(0.015, 0.025, 0.035, alpha or 0.82)
    panel:Show()
    state.textures[#state.textures + 1] = panel
end

local function AddBorder(frame, state, thickness, alpha)
    if not frame or (frame.IsForbidden and frame:IsForbidden()) then
        return
    end

    local parts = visualCache[frame]
    if not parts then
        parts = {}
        visualCache[frame] = parts
    end

    if not parts.edges then
        parts.edges = {
            frame:CreateTexture(nil, "OVERLAY", nil, 7),
            frame:CreateTexture(nil, "OVERLAY", nil, 7),
            frame:CreateTexture(nil, "OVERLAY", nil, 7),
            frame:CreateTexture(nil, "OVERLAY", nil, 7),
        }
        parts.edges[1]:SetPoint("TOPLEFT")
        parts.edges[1]:SetPoint("TOPRIGHT")
        parts.edges[1]:SetHeight(thickness)
        parts.edges[2]:SetPoint("BOTTOMLEFT")
        parts.edges[2]:SetPoint("BOTTOMRIGHT")
        parts.edges[2]:SetHeight(thickness)
        parts.edges[3]:SetPoint("TOPLEFT")
        parts.edges[3]:SetPoint("BOTTOMLEFT")
        parts.edges[3]:SetWidth(thickness)
        parts.edges[4]:SetPoint("TOPRIGHT")
        parts.edges[4]:SetPoint("BOTTOMRIGHT")
        parts.edges[4]:SetWidth(thickness)
    end

    for _, texture in ipairs(parts.edges) do
        texture:SetColorTexture(0.02, 0.72, 0.94, alpha or 0.78)
        texture:Show()
        state.textures[#state.textures + 1] = texture
    end
end

local function StyleContainer(frame, state, backgroundAlpha, borderAlpha)
    if not frame then
        return
    end
    SaveAndFadeTextures(frame.NineSlice, state)
    if frame.BorderFrame then
        SaveAndFadeTextures(frame.BorderFrame.NineSlice, state)
    end
    AddPanel(frame, state, backgroundAlpha)
    AddBorder(frame, state, 1, borderAlpha)
end

local function RestoreSkin()
    if not skinState then
        return
    end

    for region, alpha in pairs(skinState.alphas) do
        if region and region.SetAlpha then
            region:SetAlpha(alpha)
        end
    end
    for _, texture in ipairs(skinState.textures) do
        texture:Hide()
    end
    skinState = nil
end

local function ApplySkin()
    if not requested then
        return
    end
    if IsInCombat() then
        eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end

    local map = _G.WorldMapFrame
    if not map or (map.IsForbidden and map:IsForbidden()) then
        eventFrame:RegisterEvent("ADDON_LOADED")
        return
    end
    if skinState then
        return
    end

    eventFrame:UnregisterEvent("ADDON_LOADED")
    skinState = { alphas = {}, textures = {} }

    -- Keep Blizzard's map canvas and all native controls intact. Replace only
    -- the window chrome and breadcrumb backing with a restrained cyan-on-charcoal style.
    AddPanel(map, skinState, 0.88)
    AddBorder(map, skinState, 1, 0.9)
    SaveAndFadeTextures(map.BorderFrame and map.BorderFrame.NineSlice, skinState)
    SaveAndFadeTextures(map.NavBar and map.NavBar.overlay, skinState)
    AddPanel(map.NavBar, skinState, 0.72)
    AddBorder(map.NavBar, skinState, 1, 0.55)

    if map.ScrollContainer then
        AddBorder(map.ScrollContainer, skinState, 1, 0.55)
    end

    if map.BorderFrame then
        local closeButton = map.BorderFrame.CloseButton
        local maximize = map.BorderFrame.MaximizeMinimizeFrame
        StyleContainer(closeButton, skinState, 0.76, 0.72)
        if maximize then
            StyleContainer(maximize.MinimizeButton, skinState, 0.76, 0.72)
            StyleContainer(maximize.MaximizeButton, skinState, 0.76, 0.72)
        end
    end

    if map.SidePanelToggle then
        StyleContainer(map.SidePanelToggle.OpenButton, skinState, 0.76, 0.72)
        StyleContainer(map.SidePanelToggle.CloseButton, skinState, 0.76, 0.72)
    end

    local overlayFrames = map.overlayFrames
    if type(overlayFrames) == "table" then
        StyleContainer(overlayFrames[1], skinState, 0.72, 0.55)
        StyleContainer(overlayFrames[2], skinState, 0.72, 0.55)
        StyleContainer(overlayFrames[3], skinState, 0.72, 0.55)
    end

    local questMap = _G.QuestMapFrame
    if questMap then
        SaveAndFadeTextures(questMap.VerticalSeparator, skinState)
        StyleContainer(questMap.QuestsFrame, skinState, 0.32, 0.45)
        StyleContainer(questMap.DetailsFrame, skinState, 0.32, 0.45)
        StyleContainer(questMap.EventsFrame, skinState, 0.32, 0.45)
        StyleContainer(questMap.MapLegend, skinState, 0.32, 0.45)

        for _, tab in ipairs({ questMap.QuestsTab, questMap.EventsTab, questMap.MapLegendTab }) do
            if tab then
                SaveAndFadeTexture(tab.Background, skinState)
                SaveAndFadeTexture(tab.TabGlow, skinState)
                StyleContainer(tab, skinState, 0.68, 0.75)
            end
        end

        local details = questMap.DetailsFrame
        if details then
            StyleContainer(details.AbandonButton, skinState, 0.72, 0.68)
            StyleContainer(details.ShareButton, skinState, 0.72, 0.68)
            StyleContainer(details.TrackButton, skinState, 0.72, 0.68)
        end
    end

    StyleContainer(_G.QuestScrollFrame, skinState, 0.24, 0.48)
    StyleContainer(_G.QuestMapDetailsScrollFrame, skinState, 0.24, 0.48)
end

eventFrame:SetScript("OnEvent", function(_, event, loadedAddon)
    if event == "ADDON_LOADED" then
        if loadedAddon == "Blizzard_WorldMap" then
            ApplySkin()
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        eventFrame:UnregisterEvent("PLAYER_REGEN_ENABLED")
        if requested then
            ApplySkin()
        else
            RestoreSkin()
        end
    end
end)

function module:Enable()
    requested = true
    if IsAddOnLoaded and IsAddOnLoaded("EllesmereUIBlizzardSkin") then
        ns:Print(ns.locale.WORLD_MAP_SKIN_WARNING)
    end
    ApplySkin()
end

function module:Disable()
    requested = false
    eventFrame:UnregisterEvent("ADDON_LOADED")
    if IsInCombat() then
        eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
    else
        eventFrame:UnregisterEvent("PLAYER_REGEN_ENABLED")
        RestoreSkin()
    end
end

ns:RegisterModule("AdvancedWorldMap", module)
