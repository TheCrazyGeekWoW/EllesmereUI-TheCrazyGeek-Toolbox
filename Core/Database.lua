local _, ns = ...

local defaults = {
    global = { version = 1 },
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
    CopyDefaults(defaults, EUTGTDB)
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
