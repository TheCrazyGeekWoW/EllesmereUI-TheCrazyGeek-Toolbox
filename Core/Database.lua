local _, ns = ...

local defaults = {
    global = { version = 2 },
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
