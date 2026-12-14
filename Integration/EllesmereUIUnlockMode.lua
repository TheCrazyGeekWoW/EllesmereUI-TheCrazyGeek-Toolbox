local _, ns = ...

local ELEMENTS = {
    HealthPourcent = {
        key = "EUTGT_HealthPourcent",
        label = "Health Pourcent",
    },
    WarModeStatus = {
        key = "EUTGT_Warmode",
        label = "Warmode",
    },
    CollectionTracker = {
        key = "EUTGT_CollectionTracker",
        label = ns.locale.MODULE_COLLECTION_TRACKER,
    },
    EquipmentReminder = {
        key = "EUTGT_EquipmentReminder",
        label = ns.locale.MODULE_EQUIPMENT_REMINDER,
    },
}

local function ApplyModulePosition(moduleName)
    local module = ns.modules[moduleName]
    local frame = module and module:GetFrame()
    if not frame then return end

    local settings = ns:GetModuleSettings(moduleName)
    local position = settings.position or module.defaults.position
    frame:ClearAllPoints()
    frame:SetPoint(position.point or "CENTER", UIParent,
        position.relativePoint or position.relPoint or "CENTER", position.x or 0, position.y or 0)
end

function ns.RefreshToolboxUnlockElement(moduleName)
    local EUI = _G.EllesmereUI
    local definition = ELEMENTS[moduleName]
    local module = ns.modules[moduleName]
    if not (EUI and definition and module and type(EUI.RegisterUnlockElements) == "function"
        and type(EUI.MakeUnlockElement) == "function" and module:GetFrame()) then
        return false
    end

    local function Settings()
        return ns:GetModuleSettings(moduleName)
    end

    local element = EUI.MakeUnlockElement({
        key = definition.key,
        label = definition.label,
        group = "TheCrazyGeek Toolbox",
        order = moduleName == "HealthPourcent" and 1
            or (moduleName == "WarModeStatus" and 2 or (moduleName == "CollectionTracker" and 3 or 4)),
        getFrame = function() return module:GetFrame() end,
        getSize = function()
            local frame = module:GetFrame()
            if not frame then return 0, 0 end
            return frame:GetSize()
        end,
        savePos = function(_, point, relativePoint, x, y)
            local position = Settings().position
            if type(position) ~= "table" then
                position = {}
                Settings().position = position
            end
            position.point = point or "CENTER"
            position.relativePoint = relativePoint or "CENTER"
            position.x, position.y = x or 0, y or 0
        end,
        loadPos = function()
            local position = Settings().position or module.defaults.position
            return {
                point = position.point or "CENTER",
                relPoint = position.relativePoint or position.relPoint or "CENTER",
                x = position.x or 0,
                y = position.y or 0,
            }
        end,
        clearPos = function()
            local position = module.defaults.position
            Settings().position = {
                point = position.point,
                relativePoint = position.relativePoint,
                x = position.x,
                y = position.y,
            }
            ApplyModulePosition(moduleName)
        end,
        applyPos = function() ApplyModulePosition(moduleName) end,
        isHidden = function()
            local settings = Settings()
            if settings.enabled == false or settings.lockPosition == true then return true end
            if settings.showWindow == false then return true end
            return module:GetFrame() == nil
        end,
        noResize = true,
        noAnchorTo = true,
        noSizeMatchTarget = true,
    })

    EUI:RegisterUnlockElements({ element }, "EllesmereUITheCrazyGeekToolbox")
    return true
end

local function RegisterAllElements()
    ns.RefreshToolboxUnlockElement("HealthPourcent")
    ns.RefreshToolboxUnlockElement("WarModeStatus")
    ns.RefreshToolboxUnlockElement("CollectionTracker")
    ns.RefreshToolboxUnlockElement("EquipmentReminder")
end

local registrationFrame = CreateFrame("Frame")
registrationFrame:RegisterEvent("PLAYER_LOGIN")
registrationFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
registrationFrame:RegisterEvent("ADDON_LOADED")
registrationFrame:SetScript("OnEvent", function(_, event, addonName)
    if event ~= "ADDON_LOADED" or addonName == "EllesmereUI" then
        C_Timer.After(0, RegisterAllElements)
    end
end)
