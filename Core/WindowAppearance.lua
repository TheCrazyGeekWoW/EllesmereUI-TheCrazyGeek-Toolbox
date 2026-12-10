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

function Appearance:GetTextColor(settings, defaultR, defaultG, defaultB)
    local mode = settings.textColorMode
    if mode == "class" then
        return GetClassColor()
    elseif mode == "custom" then
        local color = settings.textColor
        if type(color) == "table" then
            return color.r or 1, color.g or 1, color.b or 1
        end
    end
    return nil
end

function Appearance:ApplyTextColor(settings, fontStrings, defaultR, defaultG, defaultB)
    local r, g, b = self:GetTextColor(settings, defaultR, defaultG, defaultB)
    if r == nil then return false end
    for _, fontString in ipairs(fontStrings) do
        if fontString then fontString:SetTextColor(r, g, b) end
    end
    return true
end

local function CreateGlowLayer(frame, expansion, edgeSize, alpha)
    local glow = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    glow:SetPoint("TOPLEFT", frame, "TOPLEFT", -expansion, expansion)
    glow:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", expansion, -expansion)
    glow:SetFrameLevel(frame:GetFrameLevel() + 1)
    glow:EnableMouse(false)
    glow:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = edgeSize })
    glow:SetBackdropColor(0, 0, 0, 0)
    glow._eutgtAlpha = alpha
    return glow
end

function Appearance:Attach(frame)
    if frame._eutgtGlow then return end
    frame._eutgtGlow = {
        CreateGlowLayer(frame, 2, 5, 0.14),
        CreateGlowLayer(frame, 5, 4, 0.2),
        CreateGlowLayer(frame, 8, 3, 0.26),
    }
end

function Appearance:ApplyGlow(frame, settings, defaultR, defaultG, defaultB, enabled)
    if not frame then return end
    self:Attach(frame)
    local r, g, b = defaultR, defaultG, defaultB
    if settings.glowColorMode == "class" then
        r, g, b = GetClassColor()
    elseif settings.glowColorMode == "custom" and type(settings.glowColor) == "table" then
        r, g, b = settings.glowColor.r or r, settings.glowColor.g or g, settings.glowColor.b or b
    end
    local shown = settings.showGlow ~= false and enabled ~= false
    for _, layer in ipairs(frame._eutgtGlow) do
        layer:SetBackdropBorderColor(r, g, b, layer._eutgtAlpha)
        layer:SetShown(shown)
    end
    frame:SetBackdropBorderColor(r, g, b, shown and 0.95 or 0)
end

function Appearance:GetClassColorRGB()
    return GetClassColor()
end
