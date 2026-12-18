local _, ns = ...

local MODEL_FILE_ID = 5159886
local ANIMATION_ID = 1138

local module = {
    title = ns.locale.MODULE_KINK_FEET,
    defaults = {
        enabled = true,
    },
}

local scene
local actor

local function CreateScene()
    scene = CreateFrame("ModelScene", "EUTGTKinkFeetScene", UIParent)
    scene:SetPoint("TOP")
    scene:SetSize(512, 512)

    actor = scene:CreateActor()
    actor:SetModelByFileID(MODEL_FILE_ID)
    actor:SetAnimation(ANIMATION_ID)
    actor:SetPosition(2, 0, 0)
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

ns:RegisterModule("KinkFeet", module)
