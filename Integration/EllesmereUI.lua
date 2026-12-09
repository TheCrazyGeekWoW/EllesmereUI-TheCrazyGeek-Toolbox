local _, ns = ...

if not ns:HasEllesmereUIPluginAPI() then
    return
end

local EUI = EllesmereUI
local W = EUI.Widgets

EUI.RegisterPlugin("EllesmereUITheCrazyGeekToolbox", {
    label = "TheCrazyGeek Toolbox",
    modules = {
        {
            key = "Modules",
            title = "Modules",
            description = "Configure toolbox modules. Disable any other World Map skin before enabling Advanced World Map.",
            pages = { "General" },
            buildPage = function(pageName, parent, yOffset)
                local y = yOffset
                local _, height = W:SectionHeader(parent, "MODULES", y)
                y = y - height

                for moduleName, module in pairs(ns.modules) do
                    _, height = W:Toggle(parent, module.title or moduleName, y,
                        function()
                            return ns:GetModuleSettings(moduleName).enabled
                        end,
                        function(value)
                            ns:SetModuleEnabled(moduleName, value)
                        end)
                    y = y - height

                    if moduleName == "WarModeStatus" then
                        _, height = W:Toggle(parent, ns.locale.WAR_MODE_LOCK_SIZE, y,
                            function()
                                return ns:GetModuleSettings(moduleName).lockSize == true
                            end,
                            function(value)
                                module:SetSizeLocked(value)
                            end,
                            ns.locale.WAR_MODE_LOCK_SIZE_TOOLTIP)
                        y = y - height
                    end
                end

                return math.abs(y)
            end,
        },
    },
})

if type(EUI.RegisterSkin) == "function" then
    EUI.RegisterSkin("EllesmereUITheCrazyGeekToolbox", function(S)
        local frame = _G.EUTGTHealthPourcentFrame
        if frame then
            S.Shell(frame)
        end
    end)
end
