local _, ns = ...

local defaults = {
    global = { version = 3 },
    modules = {},
}

local function CopyDefaults(source, target)
    for key, value in pairs(source) do
        if type(value) == "table" then
            if type(target[key]) ~= "table" then
                target[key] = {}
            end
            CopyDefaults(value, target[key])
        elseif target[key] == nil then
            target[key] = value
        end
    end
end

function ns:InitializeDatabase()
    if type(EUTGTDB) ~= "table" then
        EUTGTDB = {}
    end
    local previousVersion = type(EUTGTDB.global) == "table" and EUTGTDB.global.version or 0
    CopyDefaults(defaults, EUTGTDB)

    if previousVersion < 2 then
        EUTGTDB.modules.HealthPourcent = EUTGTDB.modules.HealthPourcent or {}
        EUTGTDB.modules.HealthPourcent.boldText = true
        EUTGTDB.global.version = 2
    end

    if previousVersion < 3 then
        for _, moduleName in ipairs({ "HealthPourcent", "WarModeStatus", "CollectionTracker" }) do
            local settings = EUTGTDB.modules[moduleName]
            if type(settings) == "table" then
                if settings.showBorder == nil and settings.showGlow ~= nil then
                    settings.showBorder = settings.showGlow
                end
                if settings.borderColorMode == nil and settings.glowColorMode ~= nil then
                    settings.borderColorMode = settings.glowColorMode
                end
                if settings.borderColor == nil and type(settings.glowColor) == "table" then
                    settings.borderColor = settings.glowColor
                end
            end
        end

        local collection = EUTGTDB.modules.CollectionTracker
        if type(collection) == "table" and collection.textColorMode then
            for _, key in ipairs({ "title", "label", "number" }) do
                collection[key .. "ColorMode"] = collection.textColorMode
                if type(collection.textColor) == "table" then
                    collection[key .. "Color"] = {
                        r = collection.textColor.r,
                        g = collection.textColor.g,
                        b = collection.textColor.b,
                    }
                end
            end
        end
        EUTGTDB.global.version = 3
    end

    self.db = EUTGTDB
end

function ns:GetModuleSettings(moduleName)
    local settings = self.db.modules[moduleName]
    if type(settings) ~= "table" then
        settings = {}
        self.db.modules[moduleName] = settings
    end
    return settings
end
