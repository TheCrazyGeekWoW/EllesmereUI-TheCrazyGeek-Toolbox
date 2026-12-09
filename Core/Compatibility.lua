local _, ns = ...

local _, _, _, interface = GetBuildInfo()

ns.compat = {
    interface = interface,
    isRetail = type(interface) == "number" and interface >= 100000 and interface < 200000,
}

function ns:HasEllesmereUIPluginAPI()
    return type(EllesmereUI) == "table"
        and type(EllesmereUI.RegisterPlugin) == "function"
        and type(EllesmereUI.Widgets) == "table"
end
