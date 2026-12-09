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

                    if moduleName == "HealthPourcent" then
                        _, height = W:Toggle(parent, ns.locale.HEALTH_SHOW_FRAME, y,
                            function()
                                return ns:GetModuleSettings(moduleName).showFrame ~= false
                            end,
                            function(value)
                                module:SetFrameVisible(value)
                            end,
                            ns.locale.HEALTH_SHOW_FRAME_TOOLTIP)
                        y = y - height

                        _, height = W:Toggle(parent, ns.locale.HEALTH_BOLD_TEXT, y,
                            function()
                                return ns:GetModuleSettings(moduleName).boldText == true
                            end,
                            function(value)
                                module:SetBoldText(value)
                            end,
                            ns.locale.HEALTH_BOLD_TEXT_TOOLTIP)
                        y = y - height
                    elseif moduleName == "WarModeStatus" then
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
