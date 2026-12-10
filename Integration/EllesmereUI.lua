local _, ns = ...

local EUI, W

local function GetWidgets()
    W = W or (EllesmereUI and EllesmereUI.Widgets)
    return W
end

local function AddModuleToggle(parent, moduleName, y)
    local module = ns.modules[moduleName]
    local _, height = W:Toggle(parent, module.title or moduleName, y,
        function()
            return ns:GetModuleSettings(moduleName).enabled
        end,
        function(value)
            ns:SetModuleEnabled(moduleName, value)
        end)
    return y - height
end

local function BuildGeneral(_, parent, yOffset)
    local W = GetWidgets()
    local y = yOffset
    local _, height = W:SectionHeader(parent, ns.locale.TOOLBOX_MODULES, y)
    y = y - height
    for _, moduleName in ipairs({ "HealthPourcent", "AdvancedWorldMap", "WarModeStatus", "CollectionTracker" }) do
        y = AddModuleToggle(parent, moduleName, y)
    end
    return math.abs(y)
end

local function BuildHealthPourcent(_, parent, yOffset)
    local W = GetWidgets()
    local y = yOffset
    local health = ns.modules.HealthPourcent
    local settings = function() return ns:GetModuleSettings("HealthPourcent") end

    local _, height = W:SectionHeader(parent, ns.locale.TOOLBOX_DISPLAY, y)
    y = y - height

    _, height = W:Toggle(parent, health.title, y,
        function() return settings().enabled end,
        function(value) ns:SetModuleEnabled("HealthPourcent", value) end)
    y = y - height

    _, height = W:Toggle(parent, ns.locale.HEALTH_SHOW_FRAME, y,
        function() return settings().showFrame ~= false end,
        function(value) health:SetFrameVisible(value) end,
        ns.locale.HEALTH_SHOW_FRAME_TOOLTIP)
    y = y - height

    _, height = W:Slider(parent, ns.locale.HEALTH_TEXT_SIZE, y, 8, 48, 1,
        function() return settings().fontSize or health.defaults.fontSize end,
        function(value) health:SetTextSize(value) end,
        ns.locale.HEALTH_TEXT_SIZE_TOOLTIP)
    y = y - height

    _, height = W:Toggle(parent, ns.locale.HEALTH_LOCK_SIZE, y,
        function() return settings().lockSize == true end,
        function(value) health:SetSizeLocked(value) end,
        ns.locale.HEALTH_LOCK_SIZE_TOOLTIP)
    y = y - height

    _, height = W:Toggle(parent, ns.locale.HEALTH_LOCK_POSITION, y,
        function() return settings().lockPosition == true end,
        function(value) health:SetPositionLocked(value) end,
        ns.locale.HEALTH_LOCK_POSITION_TOOLTIP)
    y = y - height

    local fontValues, fontOrder = EUI.BuildFontDropdownData()
    _, height = W:Dropdown(parent, ns.locale.HEALTH_FONT, y, fontValues,
        function() return settings().fontChoice or "__global" end,
        function(value)
            local selectedFont = fontValues[value]
            health:SetFontChoice(value, selectedFont and selectedFont.font)
        end,
        fontOrder, ns.locale.HEALTH_FONT_TOOLTIP)
    y = y - height

    local styleValues = { normal = ns.locale.HEALTH_STYLE_NORMAL, bold = ns.locale.HEALTH_STYLE_BOLD }
    local styleOrder = { "normal", "bold" }
    _, height = W:Dropdown(parent, ns.locale.HEALTH_TEXT_STYLE, y, styleValues,
        function() return settings().boldText and "bold" or "normal" end,
        function(value) health:SetBoldText(value == "bold") end,
        styleOrder, ns.locale.HEALTH_TEXT_STYLE_TOOLTIP)
    y = y - height

    return math.abs(y)
end

local function BuildAdvancedWorldMap(_, parent, yOffset)
    local W = GetWidgets()
    local y = yOffset
    local map = ns.modules.AdvancedWorldMap
    local _, height = W:SectionHeader(parent, ns.locale.TOOLBOX_DISPLAY, y)
    y = y - height
    _, height = W:Toggle(parent, map.title, y,
        function() return ns:GetModuleSettings("AdvancedWorldMap").enabled end,
        function(value) ns:SetModuleEnabled("AdvancedWorldMap", value) end,
        ns.locale.WORLD_MAP_SKIN_WARNING)
    y = y - height
    _, height = W:SectionHeader(parent, ns.locale.WORLD_MAP_RESIZE_HINT, y)
    y = y - height

    local settings = function() return ns:GetModuleSettings("AdvancedWorldMap").size end
    _, height = W:Slider(parent, ns.locale.WORLD_MAP_WIDTH, y, 480, 1800, 10,
        function()
            local size = settings()
            return size.width or (_G.WorldMapFrame and _G.WorldMapFrame:GetWidth()) or 1000
        end,
        function(value)
            local size = settings()
            map:SetMapSize(value, size.height or (_G.WorldMapFrame and _G.WorldMapFrame:GetHeight()) or 700)
        end)
    y = y - height

    _, height = W:Slider(parent, ns.locale.WORLD_MAP_HEIGHT, y, 320, 1200, 10,
        function()
            local size = settings()
            return size.height or (_G.WorldMapFrame and _G.WorldMapFrame:GetHeight()) or 700
        end,
        function(value)
            local size = settings()
            map:SetMapSize(size.width or (_G.WorldMapFrame and _G.WorldMapFrame:GetWidth()) or 1000, value)
        end)
    y = y - height
    return math.abs(y)
end

local function BuildWarmode(_, parent, yOffset)
    local W = GetWidgets()
    local y = yOffset
    local warmode = ns.modules.WarModeStatus
    local settings = function() return ns:GetModuleSettings("WarModeStatus") end

    local _, height = W:SectionHeader(parent, ns.locale.TOOLBOX_DISPLAY, y)
    y = y - height

    _, height = W:Toggle(parent, warmode.title, y,
        function() return settings().enabled end,
        function(value) ns:SetModuleEnabled("WarModeStatus", value) end)
    y = y - height

    _, height = W:SectionHeader(parent, ns.locale.WAR_MODE_LOCATIONS, y)
    y = y - height

    for _, option in ipairs({
        { "showWindow", ns.locale.WAR_MODE_SHOW_WINDOW },
        { "showDataBar", ns.locale.WAR_MODE_SHOW_DATABAR },
        { "showChatButton", ns.locale.WAR_MODE_SHOW_CHAT },
    }) do
        local settingName, label = option[1], option[2]
        _, height = W:Toggle(parent, label, y,
            function() return settings()[settingName] ~= false end,
            function(value) warmode:SetDisplayLocation(settingName, value) end)
        y = y - height
    end

    _, height = W:SectionHeader(parent, ns.locale.WAR_MODE_WINDOW_OPTIONS, y)
    y = y - height

    _, height = W:Toggle(parent, ns.locale.WAR_MODE_LOCK_SIZE, y,
        function() return settings().lockSize == true end,
        function(value) warmode:SetSizeLocked(value) end,
        ns.locale.WAR_MODE_LOCK_SIZE_TOOLTIP)
    y = y - height

    _, height = W:Toggle(parent, ns.locale.WAR_MODE_LOCK_POSITION, y,
        function() return settings().lockPosition == true end,
        function(value) warmode:SetPositionLocked(value) end,
        ns.locale.WAR_MODE_LOCK_POSITION_TOOLTIP)
    y = y - height

    _, height = W:Slider(parent, ns.locale.WAR_MODE_TEXT_SIZE, y, 8, 48, 1,
        function() return settings().fontSize or warmode.defaults.fontSize end,
        function(value) warmode:SetTextSize(value) end,
        ns.locale.WAR_MODE_TEXT_SIZE_TOOLTIP)
    y = y - height

    local fontValues, fontOrder = EUI.BuildFontDropdownData()
    _, height = W:Dropdown(parent, ns.locale.WAR_MODE_FONT, y, fontValues,
        function() return settings().fontChoice or "__global" end,
        function(value)
            local selectedFont = fontValues[value]
            warmode:SetFontChoice(value, selectedFont and selectedFont.font)
        end,
        fontOrder, ns.locale.WAR_MODE_FONT_TOOLTIP)
    y = y - height

    local styleValues = { normal = ns.locale.HEALTH_STYLE_NORMAL, bold = ns.locale.HEALTH_STYLE_BOLD }
    local styleOrder = { "normal", "bold" }
    _, height = W:Dropdown(parent, ns.locale.WAR_MODE_TEXT_STYLE, y, styleValues,
        function() return settings().boldText and "bold" or "normal" end,
        function(value) warmode:SetBoldText(value == "bold") end,
        styleOrder, ns.locale.HEALTH_TEXT_STYLE_TOOLTIP)
    y = y - height

    return math.abs(y)
end

local function BuildCollectionTracker(_, parent, yOffset)
    local W = GetWidgets()
    local y = yOffset
    local tracker = ns.modules.CollectionTracker
    local settings = function() return ns:GetModuleSettings("CollectionTracker") end

    local _, height = W:SectionHeader(parent, ns.locale.TOOLBOX_DISPLAY, y)
    y = y - height

    _, height = W:Toggle(parent, tracker.title, y,
        function() return settings().enabled end,
        function(value) ns:SetModuleEnabled("CollectionTracker", value) end)
    y = y - height

    _, height = W:SectionHeader(parent, ns.locale.COLLECTION_TRACKER_LOCATIONS, y)
    y = y - height

    for _, option in ipairs({
        { "showWindow", ns.locale.COLLECTION_TRACKER_SHOW_WINDOW },
        { "showDataBar", ns.locale.COLLECTION_TRACKER_SHOW_DATABAR },
    }) do
        local settingName, label = option[1], option[2]
        _, height = W:Toggle(parent, label, y,
            function() return settings()[settingName] ~= false end,
            function(value) tracker:SetDisplayLocation(settingName, value) end,
            settingName == "showDataBar" and ns.locale.COLLECTION_TRACKER_DATABAR_TOOLTIP or nil)
        y = y - height
    end

    _, height = W:SectionHeader(parent, ns.locale.COLLECTION_TRACKER_CATEGORIES, y)
    y = y - height

    for _, option in ipairs({
        { "showMounts", ns.locale.COLLECTION_TRACKER_MOUNTS },
        { "showPets", ns.locale.COLLECTION_TRACKER_PETS },
        { "showToys", ns.locale.COLLECTION_TRACKER_TOYS },
        { "showAchievements", ns.locale.COLLECTION_TRACKER_ACHIEVEMENTS },
    }) do
        local settingName, label = option[1], option[2]
        _, height = W:Toggle(parent, label, y,
            function() return settings()[settingName] ~= false end,
            function(value) tracker:SetCategoryVisible(settingName, value) end)
        y = y - height
    end

    _, height = W:Toggle(parent, ns.locale.COLLECTION_TRACKER_SHOW_TITLE, y,
        function() return settings().showTitle ~= false end,
        function(value) tracker:SetTitleVisible(value) end)
    y = y - height

    _, height = W:Toggle(parent, ns.locale.COLLECTION_TRACKER_SHOW_MAXIMUM, y,
        function() return settings().showMaximum ~= false end,
        function(value) tracker:SetShowMaximum(value) end,
        ns.locale.COLLECTION_TRACKER_SHOW_MAXIMUM_TOOLTIP)
    y = y - height

    _, height = W:Toggle(parent, ns.locale.COLLECTION_TRACKER_LOCK_POSITION, y,
        function() return settings().lockPosition == true end,
        function(value) tracker:SetPositionLocked(value) end)
    y = y - height

    _, height = W:Slider(parent, ns.locale.COLLECTION_TRACKER_TEXT_SIZE, y, 8, 32, 1,
        function() return settings().fontSize or tracker.defaults.fontSize end,
        function(value) tracker:SetTextSize(value) end)
    y = y - height

    local fontValues, fontOrder = EUI.BuildFontDropdownData()
    _, height = W:Dropdown(parent, ns.locale.COLLECTION_TRACKER_FONT, y, fontValues,
        function() return settings().fontChoice or "__global" end,
        function(value)
            local selectedFont = fontValues[value]
            tracker:SetFontChoice(value, selectedFont and selectedFont.font)
        end,
        fontOrder)
    y = y - height

    local styleValues = { normal = ns.locale.HEALTH_STYLE_NORMAL, bold = ns.locale.HEALTH_STYLE_BOLD }
    local styleOrder = { "normal", "bold" }
    _, height = W:Dropdown(parent, ns.locale.COLLECTION_TRACKER_TEXT_STYLE, y, styleValues,
        function() return settings().boldText and "bold" or "normal" end,
        function(value) tracker:SetBoldText(value == "bold") end,
        styleOrder)
    y = y - height

    return math.abs(y)
end

local function RegisterToolboxPlugin()
    if type(EllesmereUI) ~= "table" or type(EllesmereUI.RegisterPlugin) ~= "function" then
        return false
    end

    EUI = EllesmereUI
    W = EUI.Widgets
    if EUI.IsPluginRegistered and EUI.IsPluginRegistered("EllesmereUITheCrazyGeekToolbox") then
        return true
    end

    local registered = EUI.RegisterPlugin("EllesmereUITheCrazyGeekToolbox", {
    label = "TheCrazyGeek Toolbox",
    position = "top",
    modules = {
        {
            key = "General",
            title = ns.locale.TOOLBOX_GENERAL,
            pages = { ns.locale.TOOLBOX_GENERAL },
            buildPage = BuildGeneral,
        },
        {
            key = "HealthPourcent",
            title = ns.modules.HealthPourcent.title,
            pages = { ns.modules.HealthPourcent.title },
            buildPage = BuildHealthPourcent,
        },
        {
            key = "AdvancedWorldMap",
            title = ns.modules.AdvancedWorldMap.title,
            description = ns.locale.WORLD_MAP_SKIN_WARNING,
            pages = { ns.modules.AdvancedWorldMap.title },
            buildPage = BuildAdvancedWorldMap,
        },
        {
            key = "WarModeStatus",
            title = ns.modules.WarModeStatus.title,
            pages = { ns.modules.WarModeStatus.title },
            buildPage = BuildWarmode,
        },
        {
            key = "CollectionTracker",
            title = ns.modules.CollectionTracker.title,
            pages = { ns.modules.CollectionTracker.title },
            buildPage = BuildCollectionTracker,
        },
    },
    })

    if registered then
        ns:Print("EllesmereUI settings registered. Use /eutgt options to open them directly.")
    else
        ns:Print("EllesmereUI rejected the Toolbox settings plugin. Check the EllesmereUI error log.")
    end
    return registered == true
end

ns.RegisterEllesmereUIPlugin = RegisterToolboxPlugin

local registrationFrame = CreateFrame("Frame")
registrationFrame:RegisterEvent("PLAYER_LOGIN")
registrationFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
registrationFrame:RegisterEvent("ADDON_LOADED")
registrationFrame:SetScript("OnEvent", function(self, event, addonName)
    if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD"
        or (event == "ADDON_LOADED" and addonName == "EllesmereUIOptions") then
        if RegisterToolboxPlugin() then
            self:UnregisterEvent("PLAYER_LOGIN")
            self:UnregisterEvent("PLAYER_ENTERING_WORLD")
            self:UnregisterEvent("ADDON_LOADED")
        end
    end
end)
