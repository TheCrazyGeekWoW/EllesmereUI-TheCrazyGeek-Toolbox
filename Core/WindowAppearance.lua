local _, ns = ...

local Appearance = {}
ns.WindowAppearance = Appearance

local function GetClassColor()
    local _, classFile = UnitClass("player")
    if not classFile then return 1, 1, 1 end
    if C_ClassColor and C_ClassColor.GetClassColor then
        local color = C_ClassColor.GetClassColor(classFile)
        if color then return color:GetRGB() end
    end
    local color = RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile]
    if color then return color.r, color.g, color.b end
    return 1, 1, 1
end

function Appearance:GetTextColor(settings, key)
    key = key or "text"
    local mode = settings[key .. "ColorMode"]
    if mode == "class" then
        return GetClassColor()
    elseif mode == "custom" then
        local color = settings[key .. "Color"]
        if type(color) == "table" then
            return color.r or 1, color.g or 1, color.b or 1
        end
    end
    return nil
end

function Appearance:ApplyTextColor(settings, fontStrings, key)
    local r, g, b = self:GetTextColor(settings, key)
    if r == nil then return false end
    for _, fontString in ipairs(fontStrings) do
        if fontString then fontString:SetTextColor(r, g, b) end
    end
    return true
end

function Appearance:ApplyBorder(frame, settings, defaultR, defaultG, defaultB, enabled, alpha)
    if not frame then return end
    local r, g, b = defaultR, defaultG, defaultB
    local mode = settings.borderColorMode
    local color = settings.borderColor
    if mode == "class" then
        r, g, b = GetClassColor()
    elseif mode == "custom" and type(color) == "table" then
        r, g, b = color.r or r, color.g or g, color.b or b
    end
    local shown = settings.showBorder ~= false and enabled ~= false
    frame:SetBackdropBorderColor(r, g, b, shown and (alpha or 0.85) or 0)
end

function Appearance:GetClassColorRGB()
    return GetClassColor()
end
