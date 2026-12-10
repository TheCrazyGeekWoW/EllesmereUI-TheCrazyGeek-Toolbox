local _, ns = ...

local module = {
    title = ns.locale.MODULE_ADVANCED_WORLD_MAP,
    defaults = {
        -- The user's EllesmereUI install already includes a World Map skin.
        enabled = false,
        size = {},
    },
}

local requested = false
local skinState
local resizeGrip
local resizeDrag
local applyingMapSize
local visualCache = setmetatable({}, { __mode = "k" })
local eventFrame = CreateFrame("Frame")

local function IsInCombat()
    return InCombatLockdown and InCombatLockdown()
end

local function SaveMapSize(map)
    local settings = ns:GetModuleSettings("AdvancedWorldMap")
    if type(settings.size) ~= "table" then settings.size = {} end
    settings.size.width, settings.size.height = map:GetSize()
end

local function NormalizeMapForSizing(map)
    if map.IsMaximized and map:IsMaximized() and type(map.Minimize) == "function" then
        -- The button's Minimize method also runs the user display-state
        -- callback, which can close the map. Only switch the frame layout.
        pcall(map.Minimize, map)
    end

    local uiScale = UIParent:GetEffectiveScale()
    local ratio = map:GetEffectiveScale() / uiScale
    local left = map:GetLeft()
    local top = map:GetTop()
    if left and top then
        left, top = left * ratio, top * ratio
    else
        left = (UIParent:GetWidth() - map:GetWidth()) * 0.5
        top = (UIParent:GetHeight() + map:GetHeight()) * 0.5
    end
    map:ClearAllPoints()
    map:SetPoint("TOPLEFT", UIParent, "TOPLEFT", left, -top)
    return left, top
end

local function ApplyMapSize(map, width, height, left, top)
    if IsInCombat() or not (map and map.SetSize) then return false end
    width = math.max(480, math.min(1800, math.floor((tonumber(width) or map:GetWidth()) + 0.5)))
    height = math.max(320, math.min(1200, math.floor((tonumber(height) or map:GetHeight()) + 0.5)))
    if left == nil or top == nil then
        left, top = NormalizeMapForSizing(map)
    else
        map:ClearAllPoints()
        map:SetPoint("TOPLEFT", UIParent, "TOPLEFT", left, -top)
    end
    applyingMapSize = true
    local success = pcall(map.SetSize, map, width, height)
    if success and type(map.OnFrameSizeChanged) == "function" then
        -- Blizzard's map frame updates its scroll container and canvas from
        -- this callback; SetSize alone only resizes the outer window.
        success = pcall(map.OnFrameSizeChanged, map)
    end
    applyingMapSize = nil
    return success, left, top
end

local function ApplySavedMapSize(map)
    if IsInCombat() then return end
    local size = ns:GetModuleSettings("AdvancedWorldMap").size
    if type(size) ~= "table" or not size.width or not size.height then return end
    ApplyMapSize(map, size.width, size.height)
end

local function ScheduleSavedMapSize(map)
    if not map or not C_Timer or not C_Timer.After then return end
    map._eutgtSizeApplyGeneration = (map._eutgtSizeApplyGeneration or 0) + 1
    local generation = map._eutgtSizeApplyGeneration
    for _, delay in ipairs({ 0.1, 0.5, 1.25 }) do
        C_Timer.After(delay, function()
            if requested and map._eutgtSizeApplyGeneration == generation and map:IsShown() then
                ApplySavedMapSize(map)
            end
        end)
    end
end

local function EnsureResizeGrip(map)
    if not (map and map.SetSize and map.ClearAllPoints and map.SetPoint) then
        return
    end
    if not resizeGrip then
        resizeGrip = CreateFrame("Button", nil, map, "BackdropTemplate")
        resizeGrip:SetSize(28, 28)
        resizeGrip:SetPoint("BOTTOMRIGHT", map, "BOTTOMRIGHT", -3, 3)
        resizeGrip:SetFrameLevel(map:GetFrameLevel() + 20)
        resizeGrip:EnableMouse(true)
        resizeGrip:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
        resizeGrip:SetBackdropColor(0.015, 0.035, 0.05, 0.95)
        local classR, classG, classB = ns.WindowAppearance:GetClassColorRGB()
        resizeGrip:SetBackdropBorderColor(classR, classG, classB, 1)
        resizeGrip:SetAlpha(1)
        local gripIcon = resizeGrip:CreateTexture(nil, "OVERLAY")
        gripIcon:SetSize(20, 20)
        gripIcon:SetPoint("CENTER", resizeGrip, "CENTER", 0, 0)
        gripIcon:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
        gripIcon:SetVertexColor(0.25, 0.85, 1)
        resizeGrip:RegisterForDrag("LeftButton")
        resizeGrip:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
            GameTooltip:SetText(ns.locale.WORLD_MAP_RESIZE_HINT)
            GameTooltip:Show()
        end)
        resizeGrip:SetScript("OnLeave", function() GameTooltip:Hide() end)
        resizeGrip:SetScript("OnDragStart", function()
            if requested and not IsInCombat() then
                local uiScale = UIParent:GetEffectiveScale()
                local left, top = NormalizeMapForSizing(map)
                resizeDrag = {
                    cursorX = select(1, GetCursorPosition()) / uiScale,
                    cursorY = select(2, GetCursorPosition()) / uiScale,
                    width = map:GetWidth(),
                    height = map:GetHeight(),
                    left = left,
                    top = top,
                }
                resizeGrip:SetScript("OnUpdate", function()
                    if not resizeDrag or IsInCombat() then return end
                    local cursorX, cursorY = GetCursorPosition()
                    local drag = resizeDrag
                    local width = drag.width + cursorX / uiScale - drag.cursorX
                    local height = drag.height + drag.cursorY - cursorY / uiScale
                    ApplyMapSize(map, width, height, drag.left, drag.top)
                end)
            end
        end)
        resizeGrip:SetScript("OnDragStop", function()
            resizeDrag = nil
            resizeGrip:SetScript("OnUpdate", nil)
            SaveMapSize(map)
        end)
        map:HookScript("OnShow", function()
            if not requested then return end
            ScheduleSavedMapSize(map)
        end)
        map:HookScript("OnSizeChanged", function()
            if requested and not applyingMapSize and not resizeDrag then
                ScheduleSavedMapSize(map)
            end
        end)
    end

    if requested and not IsInCombat() then
        if map.SetMovable then pcall(map.SetMovable, map, true) end
        if map.SetClampedToScreen then pcall(map.SetClampedToScreen, map, true) end
        ApplySavedMapSize(map)
        resizeGrip:Show()
    else
        resizeGrip:Hide()
    end
end

function module:SetMapSize(width, height)
    local map = _G.WorldMapFrame
    if IsInCombat() then return false end
    local settings = ns:GetModuleSettings("AdvancedWorldMap")
    if type(settings.size) ~= "table" then settings.size = {} end
    width = math.max(480, math.min(1800, math.floor((tonumber(width) or settings.size.width or (map and map:GetWidth()) or 1000) + 0.5)))
    height = math.max(320, math.min(1200, math.floor((tonumber(height) or settings.size.height or (map and map:GetHeight()) or 700) + 0.5)))
    settings.size.width, settings.size.height = width, height
    if not map or not map.SetSize then return true end
    local success = ApplyMapSize(map, width, height)
    if not success then return false end
    return true
end

local function SaveAndFadeTextures(frame, state)
    if not frame or type(frame.GetRegions) ~= "function" or (frame.IsForbidden and frame:IsForbidden()) then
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
        panel = frame:CreateTexture(nil, "BACKGROUND")
        panel:SetDrawLayer("BACKGROUND", -8)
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
            frame:CreateTexture(nil, "OVERLAY"),
            frame:CreateTexture(nil, "OVERLAY"),
            frame:CreateTexture(nil, "OVERLAY"),
            frame:CreateTexture(nil, "OVERLAY"),
        }
        for _, edge in ipairs(parts.edges) do
            edge:SetDrawLayer("OVERLAY", 7)
        end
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
        local classR, classG, classB = ns.WindowAppearance:GetClassColorRGB()
        texture:SetColorTexture(classR, classG, classB, alpha or 0.78)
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
        EnsureResizeGrip(map)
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
    EnsureResizeGrip(map)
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
    elseif requested and (event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" or event == "WORLD_MAP_OPEN") then
        local map = _G.WorldMapFrame
        if map and map:IsShown() then
            if event == "WORLD_MAP_OPEN" then
                EnsureResizeGrip(map)
            end
            ScheduleSavedMapSize(map)
        end
    end
end)
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("WORLD_MAP_OPEN")

function module:Enable()
    requested = true
    local settings = ns:GetModuleSettings("AdvancedWorldMap")
    if type(settings.size) ~= "table" then settings.size = {} end
    if IsAddOnLoaded and IsAddOnLoaded("EllesmereUIBlizzardSkin") then
        ns:Print(ns.locale.WORLD_MAP_SKIN_WARNING)
    end
    ApplySkin()
    local map = _G.WorldMapFrame
    if map and map:IsShown() then ScheduleSavedMapSize(map) end
end

function module:Disable()
    requested = false
    if resizeGrip then resizeGrip:Hide() end
    eventFrame:UnregisterEvent("ADDON_LOADED")
    if IsInCombat() then
        eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
    else
        eventFrame:UnregisterEvent("PLAYER_REGEN_ENABLED")
        RestoreSkin()
    end
end

ns:RegisterModule("AdvancedWorldMap", module)
