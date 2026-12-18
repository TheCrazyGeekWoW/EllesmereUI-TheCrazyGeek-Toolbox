-- Shared addon namespace and lifecycle. Keep this file first in the TOC.
local addonName, ns = ...

ns.name = addonName
ns.version = "1.1.0-beta.18"
ns.prefix = "EUTGT"
ns.modules = {}
ns.eventFrame = CreateFrame("Frame")

function ns:Print(message)
    print("|cff00bfff[" .. self.prefix .. "]|r " .. tostring(message))
end
