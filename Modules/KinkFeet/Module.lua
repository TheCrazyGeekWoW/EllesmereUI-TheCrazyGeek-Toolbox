local _, ns = ...

local MODEL_FILE_ID = 5159886
local ANIMATION_ID = 1138

local module = {
    title = ns.locale.MODULE_KINK_FEET,
    defaults = {
        enabled = true,
        scale = 1,
        position = { horizontal = 0, vertical = 0, depth = 0 },
    },
}

local scene
local actor

local function GetCameraAxes()
    local rightX, rightY, rightZ = 1, 0, 0
    local upX, upY, upZ = 0, 1, 0
    local forwardX, forwardY, forwardZ = 0, 0, -1
    if scene then
        if type(scene.GetCameraRight) == "function" then
            local x, y, z = scene:GetCameraRight()
            if x and y and z and (x ~= 0 or y ~= 0 or z ~= 0) then rightX, rightY, rightZ = x, y, z end
        end
        if type(scene.GetCameraUp) == "function" then
            local x, y, z = scene:GetCameraUp()
            if x and y and z and (x ~= 0 or y ~= 0 or z ~= 0) then upX, upY, upZ = x, y, z end
        end
        if type(scene.GetCameraForward) == "function" then
            local x, y, z = scene:GetCameraForward()
            if x and y and z and (x ~= 0 or y ~= 0 or z ~= 0) then forwardX, forwardY, forwardZ = x, y, z end
        end
    end
    return rightX, rightY, rightZ, upX, upY, upZ, forwardX, forwardY, forwardZ
end

local function ApplyActorSettings(applyScale)
    if not actor then return end
    local settings = ns:GetModuleSettings("KinkFeet")
    local position = settings.position or {}
    local scale = settings.scale or 1
    local modelScaleApplied = false
    if applyScale or scale ~= 1 then
        if type(actor.SetModelScale) == "function" then
            actor:SetModelScale(scale)
            modelScaleApplied = true
        else
            -- SetScale changes the actor region. Use camera depth for visible model zoom
            -- when this client does not expose Model:SetModelScale on ModelSceneActor.
            actor:SetScale(1)
        end
    end

    local horizontal = (position.horizontal or 0) * 0.05
    local vertical = (position.vertical or 0) * 0.05
    local depth = (position.depth or 0) * 0.05
    if scale ~= 1 and not modelScaleApplied then
        depth = depth + (scale - 1) * 0.25
    end
    if horizontal == 0 and vertical == 0 and depth == 0 then
        actor:SetPosition(2, 0, 0)
        return
    end
    local rightX, rightY, rightZ, upX, upY, upZ, forwardX, forwardY, forwardZ = GetCameraAxes()
    actor:SetPosition(
        2 + horizontal * rightX + vertical * upX - depth * forwardX,
        horizontal * rightY + vertical * upY - depth * forwardY,
        horizontal * rightZ + vertical * upZ - depth * forwardZ
    )
end

local function CreateScene()
    scene = CreateFrame("ModelScene", "EUTGTKinkFeetScene", UIParent)
    scene:SetPoint("TOP")
    scene:SetSize(512, 512)
    scene:Show()

    actor = scene:CreateActor()
    actor:SetModelByFileID(MODEL_FILE_ID)
    actor:SetAnimation(ANIMATION_ID)
    actor:SetPosition(2, 0, 0)

    local settings = ns:GetModuleSettings("KinkFeet")
    local position = settings.position or {}
    if settings.scale ~= 1 or (position.horizontal or 0) ~= 0
        or (position.vertical or 0) ~= 0 or (position.depth or 0) ~= 0 then
        C_Timer.After(0.2, function()
            if scene and actor and scene:IsShown() then
                ApplyActorSettings(true)
            end
        end)
    end
end

function module:Enable()
    -- Create the ModelScene only when requested, already visible, so the model
    -- begins loading in the same conditions as the tested macro.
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
        ns:Print(ns.locale.NAUGHTY_FEET_SHOWN)
        return
    end

    if scene:IsShown() then
        scene:Hide()
        ns:Print(ns.locale.NAUGHTY_FEET_HIDDEN)
    else
        actor:SetAnimation(ANIMATION_ID)
        actor:Show()
        scene:Show()
        ApplyActorSettings(false)
        ns:Print(ns.locale.NAUGHTY_FEET_SHOWN)
    end
end

function module:SetModelScale(scale)
    scale = math.max(0.25, math.min(5, tonumber(scale) or 1))
    scale = math.floor(scale * 100 + 0.5) / 100
    ns:GetModuleSettings("KinkFeet").scale = scale
    ApplyActorSettings(true)
end

function module:SetModelPosition(axis, value)
    if axis ~= "horizontal" and axis ~= "vertical" and axis ~= "depth" then return end
    local settings = ns:GetModuleSettings("KinkFeet")
    settings.position = settings.position or { horizontal = 0, vertical = 0, depth = 0 }
    settings.position[axis] = math.floor(math.max(-10, math.min(10, tonumber(value) or 0)) * 10 + 0.5) / 10
    ApplyActorSettings(false)
end

function module:ResetModelTransform()
    local settings = ns:GetModuleSettings("KinkFeet")
    settings.scale = 1
    settings.position = { horizontal = 0, vertical = 0, depth = 0 }
    ApplyActorSettings(true)
end

ns:RegisterModule("KinkFeet", module)
