local _, ns = ...

local function CopyDefault(value)
    if type(value) ~= "table" then
        return value
    end
    local copy = {}
    for key, child in pairs(value) do
        copy[key] = CopyDefault(child)
    end
    return copy
end

function ns:RegisterModule(moduleName, definition)
    assert(type(moduleName) == "string" and moduleName ~= "", "module name is required")
    assert(type(definition) == "table", "module definition must be a table")
    assert(type(definition.defaults) == "table", "module defaults are required")
    assert(type(definition.Enable) == "function", "module Enable function is required")
    self.modules[moduleName] = definition
end

function ns:SetModuleEnabled(moduleName, enabled)
    local module = self.modules[moduleName]
    if not module then
        return false
    end

    local settings = self:GetModuleSettings(moduleName)
    settings.enabled = not not enabled
    if settings.enabled and not module.active then
        local success, errorMessage = pcall(module.Enable, module)
        if not success then
            module.failed = true
            self:Print(string.format(self.locale.MODULE_ENABLE_FAILED, module.title or moduleName, tostring(errorMessage)))
            return false
        end
        module.failed = nil
        module.active = true
    elseif not settings.enabled and module.active then
        if module.Disable then
            local success, errorMessage = pcall(module.Disable, module)
            if not success then
                module.failed = true
                self:Print(string.format(self.locale.MODULE_DISABLE_FAILED, module.title or moduleName, tostring(errorMessage)))
                return false
            end
        end
        module.failed = nil
        module.active = false
    end
    return true
end

function ns:InitializeModules()
    for moduleName, module in pairs(self.modules) do
        local settings = self:GetModuleSettings(moduleName)
        for key, value in pairs(module.defaults) do
            if settings[key] == nil then
                settings[key] = CopyDefault(value)
            end
        end
        self:SetModuleEnabled(moduleName, settings.enabled)
    end
end

function ns:OpenToolboxOptions()
    if ns.RegisterEllesmereUIPlugin then
        ns.RegisterEllesmereUIPlugin()
    end

    if type(EllesmereUI) == "table" and type(EllesmereUI.OpenPlugin) == "function" then
        local opened = EllesmereUI.OpenPlugin("EllesmereUITheCrazyGeekToolbox")
        if not opened then
            self:Print("EllesmereUI did not register the Toolbox settings plugin. Check the EllesmereUI error log and addon load order.")
        end
    else
        self:Print("EllesmereUI plugin options are unavailable. Confirm EllesmereUI is installed and enabled.")
    end
end

function ns:HandleSlashCommand(input)
    local command, moduleName = (input or ""):match("^%s*(%S*)%s*(.-)%s*$")
    command = command:lower()

    if command == "list" then
        for name, module in pairs(self.modules) do
            local settings = self:GetModuleSettings(name)
            local status = module.failed and "error" or (settings.enabled and "on" or "off")
            self:Print((module.title or name) .. ": " .. status)
        end
    elseif command == "options" then
        ns:OpenToolboxOptions()
    elseif command == "photo" then
        local photoStudio = self.modules.MountPetPhotoStudio
        if photoStudio and photoStudio.Toggle then
            photoStudio:Toggle()
        else
            self:Print(string.format(self.locale.MODULE_UNKNOWN, "MountPetPhotoStudio"))
        end
    elseif command == "naughtyfeet" or command == "kinkfeet" then
        local kinkFeet = self.modules.KinkFeet
        if kinkFeet and kinkFeet.Toggle then
            kinkFeet:Toggle()
        else
            self:Print(string.format(self.locale.MODULE_UNKNOWN, "KinkFeet"))
        end
    elseif command == "equipment" and moduleName == "announce" then
        local equipmentReminder = self.modules.EquipmentReminder
        if equipmentReminder and equipmentReminder.AnnounceNow then
            equipmentReminder:AnnounceNow()
        else
            self:Print(string.format(self.locale.MODULE_UNKNOWN, "EquipmentReminder"))
        end
    elseif (command == "on" or command == "off") and moduleName ~= "" then
        local module = self.modules[moduleName]
        if module then
            local changed = self:SetModuleEnabled(moduleName, command == "on")
            if not changed then
                return
            end
            local message = command == "on" and self.locale.MODULE_ENABLED or self.locale.MODULE_DISABLED
            self:Print(string.format(message, module.title or moduleName))
        else
            self:Print(string.format(self.locale.MODULE_UNKNOWN, moduleName))
        end
    elseif command == "locksize" and (moduleName == "on" or moduleName == "off") then
        local module = self.modules.WarModeStatus
        if module and module.SetSizeLocked then
            module:SetSizeLocked(moduleName == "on")
            local message = moduleName == "on" and self.locale.WAR_MODE_SIZE_LOCKED or self.locale.WAR_MODE_SIZE_UNLOCKED
            self:Print(message)
        else
            self:Print(string.format(self.locale.MODULE_UNKNOWN, "WarModeStatus"))
        end
    elseif (command == "healthframe" or command == "healthbold") and (moduleName == "on" or moduleName == "off") then
        local module = self.modules.HealthPourcent
        if not module then
            self:Print(string.format(self.locale.MODULE_UNKNOWN, "HealthPourcent"))
            return
        end

        local enabled = moduleName == "on"
        if command == "healthframe" and module.SetFrameVisible then
            module:SetFrameVisible(enabled)
            self:Print(enabled and self.locale.HEALTH_FRAME_SHOWN or self.locale.HEALTH_FRAME_HIDDEN)
        elseif command == "healthbold" and module.SetBoldText then
            module:SetBoldText(enabled)
            self:Print(enabled and self.locale.HEALTH_BOLD_ENABLED or self.locale.HEALTH_BOLD_DISABLED)
        end
    else
        self:Print(self.locale.SLASH_HELP)
    end
end

SLASH_EUTGT1 = "/eutgt"
SlashCmdList.EUTGT = function(input)
    ns:HandleSlashCommand(input)
end
SLASH_EUTGTOPTIONS1 = "/eutgtui"
SlashCmdList.EUTGTOPTIONS = function()
    ns:OpenToolboxOptions()
end

ns.eventFrame:RegisterEvent("ADDON_LOADED")
ns.eventFrame:SetScript("OnEvent", function(self, event, loadedAddon)
    if event ~= "ADDON_LOADED" or loadedAddon ~= ns.name then
        return
    end

    ns:InitializeDatabase()
    ns:InitializeModules()
    ns:Print(ns.locale.ADDON_LOADED)
    self:UnregisterEvent("ADDON_LOADED")
end)
