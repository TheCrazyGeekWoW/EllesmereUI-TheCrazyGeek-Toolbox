local _, ns = ...

local MODEL_FILE_ID = 5159886
local ANIMATION_ID = 1138

local module = {
    title = ns.locale.MODULE_KINK_FEET,
    defaults = {
        enabled = true,
        scale = 1,
        position = { x = 2, y = 0, z = 0 },
    },
}

local scene
local actor

local function ApplyActorSettings()
    if not actor then return end
    local settings = ns:GetModuleSettings("KinkFeet")
    local position = settings.position or {}
    actor:SetScale(settings.scale or 1)
    actor:SetPosition(position.x or 2, position.y or 0, position.z or 0)
end

local function CreateScene()
    scene = CreateFrame("ModelScene", "EUTGTKinkFeetScene", UIParent)
    scene:SetPoint("TOP")
    scene:SetSize(512, 512)

    actor = scene:CreateActor()
    actor:SetModelByFileID(MODEL_FILE_ID)
    actor:SetAnimation(ANIMATION_ID)
    ApplyActorSettings()
    scene:Hide()
end

function module:Enable()
    if not scene then
        CreateScene()
    end
    scene:Hide()
end

function module:Disable()
    if scene then
        scene:Hide()
    end
end

function module:Toggle()
    if not self.active then
        if not ns:SetModuleEnabled("KinkFeet", true) then
            return
        end
    end
    if not scene then
        CreateScene()
    end

    if scene:IsShown() then
        scene:Hide()
    else
        actor:SetAnimation(ANIMATION_ID)
        scene:Show()
    end
end

function module:SetModelScale(scale)
    scale = math.max(0.25, math.min(5, tonumber(scale) or 1))
    scale = math.floor(scale * 100 + 0.5) / 100
    ns:GetModuleSettings("KinkFeet").scale = scale
    ApplyActorSettings()
end

function module:SetModelPosition(axis, value)
    if axis ~= "x" and axis ~= "y" and axis ~= "z" then return end
    local settings = ns:GetModuleSettings("KinkFeet")
    settings.position = settings.position or { x = 2, y = 0, z = 0 }
    settings.position[axis] = math.floor(math.max(-10, math.min(10, tonumber(value) or 0)) * 10 + 0.5) / 10
    ApplyActorSettings()
end

ns:RegisterModule("KinkFeet", module)
