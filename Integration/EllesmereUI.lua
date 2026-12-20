local _, ns = ...

local EUI, W

local function GetWidgets()
    W = W or (EllesmereUI and EllesmereUI.Widgets)
    return W
end

local function AddColorPicker(parent, labelText, y, getColor, setColor)
    local label = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    label:SetPoint("TOPLEFT", parent, "TOPLEFT", 8, y - 5)
    label:SetText(labelText)

    local button = CreateFrame("Button", nil, parent, "BackdropTemplate")
    button:SetSize(48, 22)
    button:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -32, y - 1)
    button:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    button:SetBackdropBorderColor(0.65, 0.65, 0.72, 1)
    local function RefreshSwatch()
        local color = getColor()
        button:SetBackdropColor(color.r or 1, color.g or 1, color.b or 1, 1)
    end
    button:SetScript("OnClick", function()
        local current = getColor()
        local previous = { r = current.r, g = current.g, b = current.b }
        local function Apply()
            local r, g, b = ColorPickerFrame:GetColorRGB()
            setColor({ r = r, g = g, b = b })
            RefreshSwatch()
        end
        local function Cancel()
            setColor(previous)
            RefreshSwatch()
        end
        if ColorPickerFrame.SetupColorPickerAndShow then
            ColorPickerFrame:SetupColorPickerAndShow({
                r = current.r, g = current.g, b = current.b, hasOpacity = false,
                swatchFunc = Apply, cancelFunc = Cancel,
            })
        else
            ColorPickerFrame:SetColorRGB(current.r, current.g, current.b)
            ColorPickerFrame.func = Apply
            ColorPickerFrame.cancelFunc = Cancel
            ColorPickerFrame:Hide()
            ColorPickerFrame:Show()
        end
    end)
    RefreshSwatch()
    return 32, function(shown)
        label:SetShown(shown)
        button:SetShown(shown)
    end
end

local AddWindowBorderOptions

local function AddWindowAppearanceOptions(parent, y, window, settings, defaultMode, includeThresholds)
    local W = GetWidgets()
    local _, height = W:SectionHeader(parent, ns.locale.WINDOW_APPEARANCE, y)
    y = y - height

    local modes = {
        class = ns.locale.WINDOW_COLOR_CLASS,
        custom = ns.locale.WINDOW_COLOR_CUSTOM,
    }
    local order
    if includeThresholds then
        modes.thresholds = ns.locale.HEALTH_COLOR_THRESHOLDS
        order = { "thresholds", "class", "custom" }
    elseif defaultMode == "status" then
        modes.status = ns.locale.WAR_MODE_STATUS_COLORS
        order = { "status", "class", "custom" }
    else
        modes.default = ns.locale.WINDOW_COLOR_DEFAULT
        order = { "default", "class", "custom" }
    end

    local setTextPickerShown
    _, height = W:Dropdown(parent, ns.locale.WINDOW_TEXT_COLOR, y, modes,
        function() return settings().textColorMode or defaultMode end,
        function(value)
            window:SetTextColorMode(value)
            setTextPickerShown(value == "custom")
        end, order)
    y = y - height
    local pickerHeight
    pickerHeight, setTextPickerShown = AddColorPicker(parent, ns.locale.WINDOW_CUSTOM_TEXT_COLOR, y,
        function() return settings().textColor end,
        function(color) window:SetTextColor(color) end)
    setTextPickerShown(settings().textColorMode == "custom")
    y = y - pickerHeight

    y = AddWindowBorderOptions(parent, y, window, settings)
    return y
end

AddWindowBorderOptions = function(parent, y, window, settings)
    local W = GetWidgets()
    local _, height = W:SectionHeader(parent, ns.locale.WINDOW_BORDER_OPTIONS, y)
    y = y - height

    _, height = W:Toggle(parent, ns.locale.WINDOW_SHOW_BORDER, y,
        function() return settings().showBorder ~= false end,
        function(value) window:SetBorderVisible(value) end)
    y = y - height

    local setBorderPickerShown
    local borderModes = {
        default = ns.locale.WINDOW_COLOR_DEFAULT,
        class = ns.locale.WINDOW_COLOR_CLASS,
        custom = ns.locale.WINDOW_COLOR_CUSTOM,
    }
    local borderOrder = { "default", "class", "custom" }
    _, height = W:Dropdown(parent, ns.locale.WINDOW_BORDER_COLOR, y, borderModes,
        function() return settings().borderColorMode or "default" end,
        function(value)
            window:SetBorderColorMode(value)
            setBorderPickerShown(value == "custom")
        end, borderOrder)
    y = y - height
    local borderHeight
    borderHeight, setBorderPickerShown = AddColorPicker(parent, ns.locale.WINDOW_CUSTOM_BORDER_COLOR, y,
        function() return settings().borderColor end,
        function(color) window:SetBorderColor(color) end)
    setBorderPickerShown(settings().borderColorMode == "custom")
    y = y - borderHeight
    return y
end

local function AddChatCommandHelp(parent, y, moduleName, featureCommands)
    local W = GetWidgets()
    local _, height = W:SectionHeader(parent, ns.locale.CHAT_COMMANDS_HEADER, y)
    y = y - height

    local contentWidth = math.max(420, parent:GetWidth() - 24)
    local commandWidth = math.min(250, math.max(190, math.floor(contentWidth * 0.38)))
    local actionWidth = math.max(180, contentWidth - commandWidth - 16)
    local commandX = 12
    local actionX = commandX + commandWidth + 16

    local commandHeader = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    commandHeader:SetPoint("TOPLEFT", parent, "TOPLEFT", commandX, y - 4)
    commandHeader:SetText(ns.locale.CHAT_COMMANDS_COMMAND_COLUMN)
    local actionHeader = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    actionHeader:SetPoint("TOPLEFT", parent, "TOPLEFT", actionX, y - 4)
    actionHeader:SetText(ns.locale.CHAT_COMMANDS_ACTION_COLUMN)
    y = y - 23

    local rows = {
        { "/eutgt on " .. moduleName, ns.locale.CHAT_COMMANDS_ENABLE },
        { "/eutgt off " .. moduleName, ns.locale.CHAT_COMMANDS_DISABLE },
        { "/eutgt list", ns.locale.CHAT_COMMANDS_LIST },
        { "/eutgt options", ns.locale.CHAT_COMMANDS_OPEN_SETTINGS },
        { "/eutgtui", ns.locale.CHAT_COMMANDS_OPEN_SETTINGS_DIRECT },
    }
    for _, row in ipairs(featureCommands or {}) do
        rows[#rows + 1] = row
    end

    for index, row in ipairs(rows) do
        local command = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        command:SetPoint("TOPLEFT", parent, "TOPLEFT", commandX, y - 3)
        command:SetWidth(commandWidth)
        command:SetJustifyH("LEFT")
        command:SetWordWrap(true)
        command:SetText(row[1])

        local action = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        action:SetPoint("TOPLEFT", parent, "TOPLEFT", actionX, y - 3)
        action:SetWidth(actionWidth)
        action:SetJustifyH("LEFT")
        action:SetWordWrap(true)
        action:SetText(row[2])

        local rowHeight = math.max(18, command:GetStringHeight(), action:GetStringHeight())
        if index % 2 == 0 then
            local background = parent:CreateTexture(nil, "BACKGROUND")
            background:SetColorTexture(1, 1, 1, 0.025)
            background:SetPoint("TOPLEFT", parent, "TOPLEFT", 8, y)
            background:SetSize(contentWidth, rowHeight + 4)
        end
        y = y - rowHeight - 8
    end
    return y - 10
end

local function AddCollectionTextColor(parent, y, tracker, settings, key, label)
    local W = GetWidgets()
    local modes = {
        default = ns.locale.WINDOW_COLOR_DEFAULT,
        class = ns.locale.WINDOW_COLOR_CLASS,
        custom = ns.locale.WINDOW_COLOR_CUSTOM,
    }
    local order = { "default", "class", "custom" }
    local modeKey, colorKey = key .. "ColorMode", key .. "Color"
    local setPickerShown
    local _, height = W:Dropdown(parent, label, y, modes,
        function() return settings()[modeKey] or "default" end,
        function(value)
            tracker["Set" .. key:sub(1, 1):upper() .. key:sub(2) .. "ColorMode"](tracker, value)
            setPickerShown(value == "custom")
        end, order)
    y = y - height
    local pickerHeight
    pickerHeight, setPickerShown = AddColorPicker(parent, ns.locale.WINDOW_CUSTOM_TEXT_COLOR, y,
        function() return settings()[colorKey] end,
        function(color)
            tracker["Set" .. key:sub(1, 1):upper() .. key:sub(2) .. "Color"](tracker, color)
        end)
    setPickerShown(settings()[modeKey] == "custom")
    return y - pickerHeight
end

local function BuildCollectionAppearance(parent, y, tracker, settings)
    local W = GetWidgets()
    local _, height = W:SectionHeader(parent, ns.locale.COLLECTION_TRACKER_TEXT_COLORS, y)
    y = y - height
    y = AddCollectionTextColor(parent, y, tracker, settings, "title", ns.locale.COLLECTION_TRACKER_TITLE_COLOR)
    y = AddCollectionTextColor(parent, y, tracker, settings, "label", ns.locale.COLLECTION_TRACKER_LABEL_COLOR)
    y = AddCollectionTextColor(parent, y, tracker, settings, "number", ns.locale.COLLECTION_TRACKER_NUMBER_COLOR)
    return AddWindowBorderOptions(parent, y, tracker, settings)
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

local socialLinks = {
    { "Twitch", "https://www.twitch.tv/thecrazygeektv" },
    { "YouTube", "https://www.youtube.com/@TheCrazyGeek" },
    { "X (Twitter)", "https://x.com/TheCrazyGeekWoW" },
    { "Instagram", "https://www.instagram.com/thecrazygeektv/" },
    { "TikTok", "https://www.tiktok.com/@thecrazygeektv" },
    { "Snapchat", "https://www.snapchat.com/@thecrazygeektv" },
}

local function AddSocialLink(parent, y, name, url)
    local label = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    label:SetPoint("TOPLEFT", parent, "TOPLEFT", 12, y - 7)
    label:SetText(name)

    local field = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    field:SetAutoFocus(false)
    field:SetHeight(26)
    field:SetPoint("TOPLEFT", parent, "TOPLEFT", 120, y)
    field:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -32, y)
    field:SetText(url)
    field:SetCursorPosition(0)
    field:SetScript("OnMouseUp", function(self)
        self:SetFocus()
        self:HighlightText()
    end)
    field:SetScript("OnTextChanged", function(self, userInput)
        if userInput then
            self:SetText(url)
            self:HighlightText()
        end
    end)
    field:SetScript("OnEscapePressed", field.ClearFocus)
    field:SetScript("OnEnterPressed", field.ClearFocus)
    field:SetScript("OnEditFocusLost", function(self)
        self:HighlightText(0, 0)
        self:SetCursorPosition(0)
    end)
    return y - 34
end

local function BuildGeneral(_, parent, yOffset)
    local W = GetWidgets()
    local y = yOffset
    local _, height = W:SectionHeader(parent, ns.locale.TOOLBOX_MODULES, y)
    y = y - height
    for _, moduleName in ipairs({ "HealthPourcent", "AdvancedWorldMap", "WarModeStatus", "CollectionTracker", "MountPetPhotoStudio", "EquipmentReminder", "KinkFeet" }) do
        y = AddModuleToggle(parent, moduleName, y)
    end

    _, height = W:SectionHeader(parent, ns.locale.TOOLBOX_CREDITS, y)
    y = y - height
    local hint = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    hint:SetPoint("TOPLEFT", parent, "TOPLEFT", 12, y - 4)
    hint:SetText(ns.locale.TOOLBOX_COPY_LINK:format(IsMacClient() and "Cmd+C" or "Ctrl+C"))
    y = y - 26
    for _, link in ipairs(socialLinks) do
        y = AddSocialLink(parent, y, link[1], link[2])
    end
    return math.abs(y)
end

local function BuildEquipmentReminder(_, parent, yOffset)
    local W = GetWidgets()
    local reminder = ns.modules.EquipmentReminder
    local settings = function() return ns:GetModuleSettings("EquipmentReminder") end
    local y = yOffset
    local betaNotice = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    betaNotice:SetPoint("TOPLEFT", parent, "TOPLEFT", 8, y - 4)
    betaNotice:SetText("|cffffcc55" .. ns.locale.ER_BETA_NOTICE .. "|r")
    y = y - 26
    local _, height = W:SectionHeader(parent, ns.locale.TOOLBOX_DISPLAY, y)
    y = y - height
    _, height = W:Toggle(parent, reminder.title, y,
        function() return settings().enabled end,
        function(value) ns:SetModuleEnabled("EquipmentReminder", value) end)
    y = y - height

    _, height = W:SectionHeader(parent, ns.locale.ER_SETTINGS_CATEGORIES, y)
    y = y - height
    for _, category in ipairs(reminder:GetCategoryOrder()) do
        local key = category
        _, height = W:Toggle(parent, reminder:GetCategoryLabel(key), y,
            function() return settings().enabledCategories[key] ~= false end,
            function(value) reminder:SetCategoryEnabled(key, value) end)
        y = y - height
    end

    _, height = W:SectionHeader(parent, ns.locale.ER_DISPLAY_SETTINGS, y)
    y = y - height
    _, height = W:Slider(parent, ns.locale.ER_ICON_SIZE, y, 24, 96, 1,
        function() return settings().iconSize or reminder.defaults.iconSize end,
        function(value) settings().iconSize = value; reminder.Refresh() end)
    y = y - height
    _, height = W:Slider(parent, ns.locale.ER_ICON_SPACING, y, 0, 24, 1,
        function() return settings().iconSpacing or reminder.defaults.iconSpacing end,
        function(value) settings().iconSpacing = value; reminder.Refresh() end)
    y = y - height
    local orientationValues = {
        horizontal = ns.locale.ER_ORIENTATION_HORIZONTAL,
        vertical = ns.locale.ER_ORIENTATION_VERTICAL,
    }
    _, height = W:Dropdown(parent, ns.locale.ER_ORIENTATION, y, orientationValues,
        function() return settings().orientation or "horizontal" end,
        function(value) settings().orientation = value; reminder.Refresh() end)
    y = y - height
    _, height = W:Slider(parent, ns.locale.ER_TRANSPARENCY, y, 0.1, 1, 0.05,
        function() return settings().alpha or 1 end,
        function(value) settings().alpha = value; reminder.Refresh() end)
    y = y - height
    _, height = W:Toggle(parent, ns.locale.ER_SHOW_TOOLTIPS, y,
        function() return settings().showTooltips ~= false end,
        function(value) settings().showTooltips = value end)
    y = y - height
    _, height = W:Toggle(parent, ns.locale.ER_SHOW_RESTORE_SET_BUTTON, y,
        function() return settings().showRestoreSetButton ~= false end,
        function(value) settings().showRestoreSetButton = value; reminder.Refresh() end,
        ns.locale.ER_SHOW_RESTORE_SET_BUTTON_TOOLTIP)
    y = y - height
    _, height = W:SectionHeader(parent, ns.locale.ER_GROUP_SETTINGS, y)
    y = y - height
    for _, option in ipairs({
        { "groupCheck", ns.locale.ER_GROUP_CHECK },
        { "automaticAnnouncements", ns.locale.ER_AUTO_ANNOUNCE },
        { "announceInstance", ns.locale.ER_ANNOUNCE_INSTANCE },
        { "announceRaid", ns.locale.ER_ANNOUNCE_RAID },
        { "announceRaidWarning", ns.locale.ER_ANNOUNCE_WARNING },
    }) do
        local settingKey, label = option[1], option[2]
        _, height = W:Toggle(parent, label, y,
            function() return settings()[settingKey] == true end,
            function(value)
                settings()[settingKey] = value
                if settingKey == "groupCheck" and value then reminder:RefreshGroupCheck() else reminder.Refresh() end
            end)
        y = y - height
    end

    _, height = W:SectionHeader(parent, ns.locale.ER_ANNOUNCEMENT_MESSAGE, y)
    y = y - height
    local messageInput = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    messageInput:SetSize(math.max(350, parent:GetWidth() - 112), 28)
    messageInput:SetPoint("TOPLEFT", parent, "TOPLEFT", 40, y - 4)
    messageInput:SetAutoFocus(false)
    messageInput:SetTextInsets(6, 6, 0, 0)
    messageInput:SetText(settings().announcementMessage or reminder.defaults.announcementMessage)
    messageInput:SetScript("OnEnterPressed", function(self) settings().announcementMessage = self:GetText(); self:ClearFocus() end)
    messageInput:SetScript("OnEditFocusLost", function(self) settings().announcementMessage = self:GetText() end)
    local messageHint = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    messageHint:SetPoint("TOPLEFT", messageInput, "BOTTOMLEFT", 0, -5)
    messageHint:SetText(ns.locale.ER_ANNOUNCEMENT_HINT)
    local announceButton = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    announceButton:SetSize(185, 26)
    announceButton:SetPoint("TOPLEFT", messageHint, "BOTTOMLEFT", 0, -8)
    announceButton:SetText(ns.locale.ER_ANNOUNCE_NOW)
    announceButton:SetScript("OnClick", function() reminder:AnnounceNow() end)
    local refreshButton = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    refreshButton:SetSize(185, 26)
    refreshButton:SetPoint("LEFT", announceButton, "RIGHT", 12, 0)
    refreshButton:SetText(ns.locale.ER_REFRESH_GROUP)
    refreshButton:SetScript("OnClick", function() reminder:RefreshGroupCheck() end)
    y = y - 112

    _, height = W:SectionHeader(parent, ns.locale.ER_CUSTOM_ITEMS, y)
    y = y - height
    local customInput = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    customInput:SetSize(110, 28)
    customInput:SetPoint("TOPLEFT", parent, "TOPLEFT", 40, y - 4)
    customInput:SetNumeric(true)
    customInput:SetMaxLetters(7)
    customInput:SetAutoFocus(false)
    customInput:SetTextInsets(6, 6, 0, 0)
    local customButton = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    customButton:SetSize(110, 26)
    customButton:SetPoint("LEFT", customInput, "RIGHT", 12, 0)
    customButton:SetText(ns.locale.ER_ADD_CUSTOM_ITEM)
    customButton:SetScript("OnClick", function()
        local ok, err = reminder:AddCustomItem(customInput:GetText())
        ns:Print(ok and string.format(ns.locale.ER_CUSTOM_ITEM_ADDED, tonumber(customInput:GetText()) or 0) or err)
    end)
    local customHint = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    customHint:SetPoint("TOPLEFT", customInput, "BOTTOMLEFT", 0, -6)
    customHint:SetText(ns.locale.ER_CUSTOM_ITEM_HINT)
    y = y - 62

    local customIDs = {}
    for rawID in pairs(settings().customItems) do customIDs[#customIDs + 1] = tonumber(rawID) end
    table.sort(customIDs)
    for _, itemID in ipairs(customIDs) do
        local row = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        row:SetPoint("TOPLEFT", parent, "TOPLEFT", 40, y - 5)
        local itemName = C_Item.GetItemInfo(itemID) or ("Item " .. itemID)
        row:SetText(itemName .. " (" .. itemID .. ")")
        local removeButton = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
        removeButton:SetSize(95, 24)
        removeButton:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -40, y - 1)
        removeButton:SetText(ns.locale.ER_REMOVE_CUSTOM_ITEM)
        removeButton:SetScript("OnClick", function()
            reminder:RemoveCustomItem(itemID)
            row:Hide()
            removeButton:Hide()
            ns:Print(string.format(ns.locale.ER_CUSTOM_ITEM_REMOVED, itemID))
        end)
        y = y - 30
    end

    _, height = W:SectionHeader(parent, ns.locale.ER_ITEM_OVERRIDES, y)
    y = y - height
    local overrideValues = { default = ns.locale.ER_ITEM_DEFAULT, enabled = ns.locale.ER_ITEM_ENABLED, disabled = ns.locale.ER_ITEM_DISABLED }
    local overrideChoice = "default"
    local _, overrideHeight = W:Dropdown(parent, ns.locale.ER_ITEM_OVERRIDE, y, overrideValues,
        function() return overrideChoice end,
        function(value) overrideChoice = value end)
    y = y - overrideHeight
    local overrideInput = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    overrideInput:SetSize(110, 28)
    overrideInput:SetPoint("TOPLEFT", parent, "TOPLEFT", 40, y - 4)
    overrideInput:SetNumeric(true)
    overrideInput:SetMaxLetters(7)
    overrideInput:SetAutoFocus(false)
    overrideInput:SetTextInsets(6, 6, 0, 0)
    local overrideLabel = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    overrideLabel:SetPoint("LEFT", overrideInput, "RIGHT", 16, 0)
    overrideLabel:SetText(ns.locale.ER_OVERRIDE_HELP)
    local applyOverride = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    applyOverride:SetSize(100, 24)
    applyOverride:SetPoint("TOPLEFT", overrideInput, "BOTTOMLEFT", 0, -8)
    applyOverride:SetText(ns.locale.ER_APPLY_OVERRIDE)
    applyOverride:SetScript("OnClick", function()
        local itemID = tonumber(overrideInput:GetText())
        if not itemID or not (ns.EquipmentReminderCatalog[itemID] or settings().customItems[tostring(itemID)]) then
            ns:Print(ns.locale.ER_INVALID_OVERRIDE)
            return
        end
        local enabled
        if overrideChoice ~= "default" then enabled = overrideChoice == "enabled" end
        reminder:SetItemEnabled(itemID, enabled)
    end)
    y = y - 72
    y = AddChatCommandHelp(parent, y, "EquipmentReminder", {
        { "/eutgt equipment announce", ns.locale.CHAT_COMMANDS_EQUIPMENT_REMINDER },
    })
    return math.abs(y - 30)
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

    y = AddWindowAppearanceOptions(parent, y, health, settings, "thresholds", true)

    y = AddChatCommandHelp(parent, y, "HealthPourcent", {
        { "/eutgt healthframe on|off", ns.locale.CHAT_COMMANDS_HEALTH_FRAME },
        { "/eutgt healthbold on|off", ns.locale.CHAT_COMMANDS_HEALTH_BOLD },
    })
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
    y = AddChatCommandHelp(parent, y, "AdvancedWorldMap")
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

    y = AddWindowAppearanceOptions(parent, y, warmode, settings, "status", false)

    y = AddChatCommandHelp(parent, y, "WarModeStatus", {
        { "/eutgt locksize on|off", ns.locale.CHAT_COMMANDS_WARMODE_LOCK_SIZE },
    })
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
        { "showTitles", ns.locale.COLLECTION_TRACKER_TITLES },
        { "showExaltedReputations", ns.locale.COLLECTION_TRACKER_EXALTED_REPUTATIONS },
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

    y = BuildCollectionAppearance(parent, y, tracker, settings)

    y = AddChatCommandHelp(parent, y, "CollectionTracker")
    return math.abs(y)
end

local toolboxLabel = "TheCrazyGeek Toolbox"
local gameMenuButton

local function InstallGameMenuButton()
    if gameMenuButton then return true end

    local menu = GameMenuFrame
    if not (menu and menu.Layout and menu.buttonPool) then return false end

    local button = CreateFrame("Button", "EllesmereUITheCrazyGeekToolbox_GameMenuButton",
        menu, "MainMenuFrameButtonTemplate")
    gameMenuButton = button
    button:Hide()
    button:SetScript("OnClick", function()
        if InCombatLockdown() then return end
        HideUIPanel(menu)
        ns:OpenToolboxOptions()
    end)

    hooksecurefunc(menu, "Layout", function()
        button:Hide()
        if InCombatLockdown() then return end

        local anchor, options
        for entry in menu.buttonPool:EnumerateActive() do
            local label = entry:GetText()
            if label == BLIZZARD_STORE then
                anchor = entry
                break
            elseif label == GAMEMENU_OPTIONS then
                options = entry
            end
        end
        anchor = anchor or options
        if not (anchor and anchor.layoutIndex) then return end

        local nextEntry
        local rowHeight = anchor:GetHeight() + 4
        for entry in menu.buttonPool:EnumerateActive() do
            local index = entry.layoutIndex
            if index and index > anchor.layoutIndex then
                local point, relativeTo, relativePoint, x, y = entry:GetPoint(1)
                if point then
                    entry:ClearAllPoints()
                    entry:SetPoint(point, relativeTo, relativePoint, x, (y or 0) - rowHeight)
                    if not nextEntry or index < nextEntry.layoutIndex then
                        nextEntry = entry
                    end
                end
            end
        end
        if not nextEntry then return end

        -- Follow the next Blizzard row when another addon inserts a shortcut above it.
        button:SetSize(anchor:GetWidth(), anchor:GetHeight())
        button:ClearAllPoints()
        button:SetPoint("BOTTOM", nextEntry, "TOP", 0, 4)
        if EUI._StyleGameMenuButton then
            EUI._StyleGameMenuButton(button)
        end
        local ellesmereButton = _G.EllesmereUI_GameMenuButton
        local referenceFont = ellesmereButton and ellesmereButton:IsShown() and ellesmereButton:GetFontString()
        local font = button:GetFontString()
        if font and referenceFont then
            font:SetFont(referenceFont:GetFont())
        elseif font and EUI._StyleGameMenuButton and EUI.GetFontPath then
            font:SetFont(EUI.GetFontPath() or "Fonts\\FRIZQT__.TTF", 13, "")
        end

        local r, g, b = ns.WindowAppearance:GetClassColorRGB()
        local classColor = CreateColor(r, g, b)
        button:SetText("TCG " .. classColor:WrapTextInColorCode("Toolbox"))
        button:Show()
        menu:SetHeight(menu:GetHeight() + rowHeight)
    end)
    return true
end

local function BuildPhotoStudio(_, parent, yOffset)
    local W = GetWidgets()
    local y = yOffset
    local studio = ns.modules.MountPetPhotoStudio
    local settings = function() return ns:GetModuleSettings("MountPetPhotoStudio") end

    local _, height = W:SectionHeader(parent, ns.locale.PHOTO_STUDIO_SETTINGS, y)
    y = y - height

    _, height = W:Toggle(parent, studio.title, y,
        function() return settings().enabled end,
        function(value) ns:SetModuleEnabled("MountPetPhotoStudio", value) end)
    y = y - height

    _, height = W:Toggle(parent, ns.locale.PHOTO_STUDIO_SHOW_INFO, y,
        function() return settings().showCompanionInfo ~= false end,
        function(value) studio:SetShowCompanionInfo(value) end)
    y = y - height

    _, height = W:Toggle(parent, ns.locale.PHOTO_STUDIO_SHOW_ACHIEVEMENTS, y,
        function() return settings().showAchievement ~= false end,
        function(value) studio:SetShowAchievement(value) end)
    y = y - height

    local backgroundChoices = {
        default = ns.locale.PHOTO_STUDIO_BACKGROUND_DEFAULT,
        silvermoon = ns.locale.PHOTO_STUDIO_BACKGROUND_SILVERMOON,
        orgrimmar = ns.locale.PHOTO_STUDIO_BACKGROUND_ORGRIMMAR,
        custom = ns.locale.PHOTO_STUDIO_BACKGROUND_CUSTOM,
    }
    _, height = W:Dropdown(parent, ns.locale.PHOTO_STUDIO_BACKGROUND, y, backgroundChoices,
        function() return settings().backgroundChoice or "default" end,
        function(value) studio:SetBackgroundChoice(value) end,
        { "default", "silvermoon", "orgrimmar", "custom" })
    y = y - height

    local backgroundLabel = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    backgroundLabel:SetPoint("TOPLEFT", parent, "TOPLEFT", 8, y - 5)
    backgroundLabel:SetText(ns.locale.PHOTO_STUDIO_BACKGROUND_PATH)
    local backgroundPath = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    backgroundPath:SetSize(460, 24)
    backgroundPath:SetPoint("TOPLEFT", backgroundLabel, "BOTTOMLEFT", 0, -8)
    backgroundPath:SetAutoFocus(false)
    backgroundPath:SetTextInsets(6, 6, 0, 0)
    backgroundPath:SetText(settings().backgroundPath or "")
    backgroundPath:SetScript("OnEnterPressed", function(self)
        studio:SetBackgroundPath(self:GetText())
        self:ClearFocus()
    end)
    backgroundPath:SetScript("OnEscapePressed", function(self)
        self:SetText(settings().backgroundPath or "")
        self:ClearFocus()
    end)
    backgroundPath:SetScript("OnEditFocusLost", function(self)
        studio:SetBackgroundPath(self:GetText())
    end)
    backgroundPath:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(ns.locale.PHOTO_STUDIO_BACKGROUND_PATH_TOOLTIP, nil, nil, nil, nil, true)
        GameTooltip:Show()
    end)
    backgroundPath:SetScript("OnLeave", function() GameTooltip:Hide() end)
    local backgroundHint = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    backgroundHint:SetPoint("TOPLEFT", backgroundPath, "BOTTOMLEFT", 0, -6)
    backgroundHint:SetText(ns.locale.PHOTO_STUDIO_BACKGROUND_PATH_HINT)
    y = y - 76

    local openButton = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    openButton:SetSize(220, 26)
    openButton:SetPoint("TOPLEFT", parent, "TOPLEFT", 8, y - 4)
    openButton:SetText(ns.locale.PHOTO_STUDIO_OPEN)
    openButton:SetScript("OnClick", function() studio:Open() end)
    y = AddChatCommandHelp(parent, y - 34, "MountPetPhotoStudio", {
        { "/eutgt photo", ns.locale.CHAT_COMMANDS_PHOTO_STUDIO },
    })
    return math.abs(y)
end

local function BuildKinkFeet(_, parent, yOffset)
    local W = GetWidgets()
    local kinkFeet = ns.modules.KinkFeet
    local y = yOffset
    local _, height = W:SectionHeader(parent, ns.locale.TOOLBOX_DISPLAY, y)
    y = y - height

    _, height = W:Toggle(parent, kinkFeet.title, y,
        function() return ns:GetModuleSettings("KinkFeet").enabled end,
        function(value) ns:SetModuleEnabled("KinkFeet", value) end)
    y = y - height

    local description = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    description:SetPoint("TOPLEFT", parent, "TOPLEFT", 12, y - 4)
    description:SetWidth(600)
    description:SetJustifyH("LEFT")
    description:SetText(ns.locale.KINK_FEET_DESCRIPTION)
    y = y - 42

    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(220, 26)
    button:SetPoint("TOPLEFT", parent, "TOPLEFT", 8, y - 4)
    button:SetText(ns.locale.KINK_FEET_TOGGLE)
    button:SetScript("OnClick", function() kinkFeet:Toggle() end)
    y = y - 40

    _, height = W:SectionHeader(parent, ns.locale.KINK_FEET_MODEL_CONTROLS, y)
    y = y - height
    local settings = function() return ns:GetModuleSettings("KinkFeet") end

    _, height = W:Slider(parent, ns.locale.KINK_FEET_SCALE, y, 0.25, 5, 0.05,
        function() return settings().scale or 1 end,
        function(value) kinkFeet:SetModelScale(value) end)
    y = y - height

    local axes = {
        { key = "horizontal", label = ns.locale.KINK_FEET_POSITION_X, default = 0 },
        { key = "vertical", label = ns.locale.KINK_FEET_POSITION_Y, default = 0 },
        { key = "depth", label = ns.locale.KINK_FEET_POSITION_Z, default = 0 },
    }
    for _, axis in ipairs(axes) do
        local axisKey, axisLabel, axisDefault = axis.key, axis.label, axis.default
        _, height = W:Slider(parent, axisLabel, y, -10, 10, 0.1,
            function()
                local position = settings().position or {}
                return position[axisKey] or axisDefault
            end,
            function(value) kinkFeet:SetModelPosition(axisKey, value) end)
        y = y - height
    end

    local hint = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    hint:SetPoint("TOPLEFT", parent, "TOPLEFT", 12, y - 4)
    hint:SetWidth(600)
    hint:SetJustifyH("LEFT")
    hint:SetText(ns.locale.KINK_FEET_POSITION_HINT)
    y = y - 28

    _, height = W:Button(parent, ns.locale.KINK_FEET_RESET, y, function()
        kinkFeet:ResetModelTransform()
        local eui = EllesmereUI
        if type(eui) == "table" and type(eui.GetPluginModuleKey) == "function"
            and type(eui.GetActiveModule) == "function" and type(eui.RefreshPage) == "function" then
            local moduleKey = eui.GetPluginModuleKey("EllesmereUITheCrazyGeekToolbox", "KinkFeet")
            if moduleKey and eui:GetActiveModule() == moduleKey then
                eui:RefreshPage(true)
            end
        end
    end)
    y = y - height
    y = AddChatCommandHelp(parent, y, "KinkFeet", {
        { "/eutgt naughtyfeet", ns.locale.CHAT_COMMANDS_NAUGHTY_FEET },
    })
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

    local headerDescription = table.concat({
        ns.locale.TOOLBOX_HEADER_SUMMARY,
        "|cff9e99ff" .. ns.locale.TOOLBOX_HEADER_INDEPENDENCE .. "|r",
        "|cffff7777" .. ns.locale.TOOLBOX_HEADER_SUPPORT .. "|r",
    }, "\n")

    local registered = EUI.RegisterPlugin("EllesmereUITheCrazyGeekToolbox", {
    label = toolboxLabel,
    position = "top",
    modules = {
        {
            key = "General",
            title = ns.locale.TOOLBOX_GENERAL,
            description = headerDescription,
            pages = { ns.locale.TOOLBOX_GENERAL },
            buildPage = BuildGeneral,
        },
        {
            key = "HealthPourcent",
            title = ns.modules.HealthPourcent.title,
            description = headerDescription,
            pages = { ns.modules.HealthPourcent.title },
            buildPage = BuildHealthPourcent,
        },
        {
            key = "AdvancedWorldMap",
            title = ns.modules.AdvancedWorldMap.title,
            description = headerDescription,
            pages = { ns.modules.AdvancedWorldMap.title },
            buildPage = BuildAdvancedWorldMap,
        },
        {
            key = "WarModeStatus",
            title = ns.modules.WarModeStatus.title,
            description = headerDescription,
            pages = { ns.modules.WarModeStatus.title },
            buildPage = BuildWarmode,
        },
        {
            key = "CollectionTracker",
            title = ns.modules.CollectionTracker.title,
            description = headerDescription,
            pages = { ns.modules.CollectionTracker.title },
            buildPage = BuildCollectionTracker,
        },
        {
            key = "MountPetPhotoStudio",
            title = ns.modules.MountPetPhotoStudio.title,
            description = headerDescription,
            pages = { ns.modules.MountPetPhotoStudio.title },
            buildPage = BuildPhotoStudio,
        },
        {
            key = "EquipmentReminder",
            title = ns.modules.EquipmentReminder.title,
            description = headerDescription,
            pages = { ns.modules.EquipmentReminder.title },
            buildPage = BuildEquipmentReminder,
        },
        {
            key = "KinkFeet",
            title = ns.modules.KinkFeet.title,
            description = headerDescription,
            pages = { ns.modules.KinkFeet.title },
            buildPage = BuildKinkFeet,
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
        or (event == "ADDON_LOADED" and (addonName == "EllesmereUIOptions" or addonName == "Blizzard_GameMenu")) then
        if RegisterToolboxPlugin() then
            self:UnregisterEvent("PLAYER_LOGIN")
            self:UnregisterEvent("PLAYER_ENTERING_WORLD")
            if InstallGameMenuButton() then
                self:UnregisterEvent("ADDON_LOADED")
            end
        end
    end
end)
