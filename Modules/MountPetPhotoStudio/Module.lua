local _, ns = ...

local module = {
    title = ns.locale.MODULE_MOUNT_PET_PHOTO_STUDIO,
    defaults = {
        enabled = false,
        companionType = "none",
        selectedMountID = nil,
        selectedPetID = nil,
        selectedAchievementID = nil,
        showCompanionInfo = true,
        showAchievement = true,
        backgroundPath = "",
        frozen = false,
        transforms = {
            player = { x = 0, y = 0, z = 0, facing = 0 },
            companion = { x = 0, y = 0, z = 0, facing = 0 },
            mount = { x = 0, y = 0, z = 0, facing = 0 },
        },
        window = { width = 1280, height = 720, point = "CENTER", x = 0, y = 0 },
    },
}

local CANVAS_WIDTH = 1920
local CANVAS_HEIGHT = 1080
local WINDOW_ASPECT_RATIO = CANVAS_WIDTH / CANVAS_HEIGHT
local WINDOW_MIN_WIDTH = 960
local WINDOW_MAX_WIDTH = 1920
local DEFAULT_PLAYER_ZOOM_SCALE = 2
local CONTROL_BAR_HEIGHT = 82
local CONTROL_BAR_GAP = 8

local function GetMaxWindowWidth()
    local screenWidth = UIParent and UIParent:GetWidth() or WINDOW_MAX_WIDTH
    local screenHeight = UIParent and UIParent:GetHeight() or 1080
    local availableHeight = math.max(540, screenHeight - 2 * (CONTROL_BAR_HEIGHT + CONTROL_BAR_GAP))
    return math.max(WINDOW_MIN_WIDTH, math.min(WINDOW_MAX_WIDTH, screenWidth, availableHeight * WINDOW_ASPECT_RATIO))
end

local frame
local canvas
local stage
local backgroundTexture
local dragOverlay
local mountScene
local playerModel
local companionModel
local controls
local backgroundButton
local backgroundPicker
local freezeButton
local clearAchievementButton
local picker
local pickerSearch
local pickerRows = {}
local companionIcon
local companionTitle
local companionCard
local companionInfo
local achievementCard
local achievementIcon
local achievementTitle
local achievementDescription
local achievementReward
local achievementPoints
local achievementDate
local mountEntries
local petEntries
local achievementEntries
local pickerType = "mount"
local pickerMatches = {}
local backgroundDir = "Interface\\AddOns\\EllesmereUITheCrazyGeekToolbox\\Media\\PhotoStudio\\Backgrounds\\"
local BACKGROUNDS = {
    silvermoon = { path = backgroundDir .. "Silvermoon.png", aspect = 2048 / 1024 },
    orgrimmar = { path = backgroundDir .. "Orgrimmar.png", aspect = 1920 / 1080 },
}

local function Pack(...)
    return { n = select("#", ...), ... }
end

local function SafeCall(func, ...)
    if type(func) ~= "function" then return nil end
    local result = Pack(pcall(func, ...))
    if not result[1] then return nil end
    return unpack(result, 2, result.n)
end

local function ScaleFontString(fontString, factor)
    if not fontString or type(fontString.GetFont) ~= "function" or type(fontString.SetFont) ~= "function" then return end
    local font, size, flags = fontString:GetFont()
    if font and size then fontString:SetFont(font, size * factor, flags) end
end

local function GetMountEntryByID(mountID)
    if not (C_MountJournal and C_MountJournal.GetMountInfoByID) then return nil end
    local info = Pack(pcall(C_MountJournal.GetMountInfoByID, mountID))
    if not info[1] or not info[2] or info[12] ~= true then return nil end

    local displayID, description, source, isSelfMount, _, modelSceneID, animID, spellVisualKitID, disablePlayerMountPreview =
        SafeCall(C_MountJournal.GetMountInfoExtraByID, mountID)
    if not displayID and C_MountJournal.GetMountAllCreatureDisplayInfoByID then
        local allDisplays = SafeCall(C_MountJournal.GetMountAllCreatureDisplayInfoByID, mountID)
        if type(allDisplays) == "table" then
            for _, display in ipairs(allDisplays) do
                if type(display) == "table" and display.creatureDisplayID and (display.isVisible ~= false) then
                    displayID = display.creatureDisplayID
                    break
                end
            end
            if not displayID and type(allDisplays[1]) == "table" then
                displayID = allDisplays[1].creatureDisplayID
            end
        end
    end
    if type(displayID) ~= "number" then return nil end
    return {
        id = mountID,
        name = info[2],
        icon = info[4],
        displayID = displayID,
        description = description,
        source = source,
        isSelfMount = isSelfMount,
        modelSceneID = modelSceneID,
        animID = animID,
        spellVisualKitID = spellVisualKitID,
        disablePlayerMountPreview = disablePlayerMountPreview,
    }
end

local function BuildMountEntries()
    local entries = {}
    if not (C_MountJournal and C_MountJournal.GetMountIDs) then return entries end
    local mountIDs = SafeCall(C_MountJournal.GetMountIDs)
    if type(mountIDs) ~= "table" then return entries end
    for _, mountID in ipairs(mountIDs) do
        local entry = GetMountEntryByID(mountID)
        if entry then entries[#entries + 1] = entry end
    end
    table.sort(entries, function(a, b) return (a.name or "") < (b.name or "") end)
    return entries
end

local function GetCurrentlyRiddenMountEntry()
    if type(IsMounted) ~= "function" or not IsMounted()
        or not (C_MountJournal and C_MountJournal.GetMountIDs and C_MountJournal.GetMountInfoByID) then
        return nil
    end

    local mountIDs = SafeCall(C_MountJournal.GetMountIDs)
    if type(mountIDs) ~= "table" then return nil end
    for _, mountID in ipairs(mountIDs) do
        local info = Pack(pcall(C_MountJournal.GetMountInfoByID, mountID))
        -- pcall adds one leading return value: info[5] is isActive and
        -- info[12] is isCollected from GetMountInfoByID.
        if info[1] and info[5] == true and info[12] == true then
            return GetMountEntryByID(mountID)
        end
    end
end

local function UpdateCurrentMountButton()
    local button = picker and picker.currentMountButton
    if not button then return end
    local currentMount = pickerType == "mount" and GetCurrentlyRiddenMountEntry() or nil
    button:SetShown(currentMount ~= nil)
    button.currentMountEntry = currentMount
end

local function GetPetEntryByID(petID)
    if not (C_PetJournal and C_PetJournal.GetPetInfoTableByPetID) then return nil end
    local info = SafeCall(C_PetJournal.GetPetInfoTableByPetID, petID)
    if type(info) ~= "table" or type(info.speciesID) ~= "number" or type(info.displayID) ~= "number" then return nil end
    return {
        id = petID,
        speciesID = info.speciesID,
        name = info.customName or info.name or tostring(info.speciesID),
        icon = info.icon,
        displayID = info.displayID,
        creatureID = info.creatureID,
        level = info.petLevel,
        description = info.description,
    }
end

local function BuildPetEntries()
    local entries = {}
    if not (C_PetJournal and C_PetJournal.GetOwnedPetIDs) then return entries end
    local petIDs = SafeCall(C_PetJournal.GetOwnedPetIDs)
    if type(petIDs) ~= "table" then return entries end
    for _, petID in ipairs(petIDs) do
        local entry = GetPetEntryByID(petID)
        if entry then entries[#entries + 1] = entry end
    end
    table.sort(entries, function(a, b) return (a.name or "") < (b.name or "") end)
    return entries
end

local function BuildAchievementEntries()
    local entries, seen = {}, {}
    if not (GetCategoryList and GetCategoryNumAchievements and GetAchievementInfo) then return entries end

    local categories = SafeCall(GetCategoryList)
    if type(categories) ~= "table" then return entries end
    for _, categoryID in ipairs(categories) do
        local total = SafeCall(GetCategoryNumAchievements, categoryID, true) or 0
        for index = 1, total do
            local id, name, points, completed, month, day, year, description, _, icon, rewardText, isGuild, _, _, isStatistic =
                SafeCall(GetAchievementInfo, categoryID, index)
            if type(id) == "number" and completed and not isGuild and not isStatistic and not seen[id] then
                seen[id] = true
                entries[#entries + 1] = {
                    id = id,
                    name = name,
                    points = points,
                    description = description,
                    rewardText = rewardText,
                    month = month,
                    day = day,
                    year = year,
                    icon = icon,
                }
            end
        end
    end
    table.sort(entries, function(a, b)
        local aDate = (a.year or 0) * 10000 + (a.month or 0) * 100 + (a.day or 0)
        local bDate = (b.year or 0) * 10000 + (b.month or 0) * 100 + (b.day or 0)
        if aDate ~= bDate then return aDate > bDate end
        return (a.name or "") < (b.name or "")
    end)
    return entries
end

local function GetAchievementEntryByID(achievementID)
    if type(achievementID) ~= "number" or not GetAchievementInfo then return nil end
    local id, name, points, completed, month, day, year, description, _, icon, rewardText, isGuild, _, _, isStatistic =
        SafeCall(GetAchievementInfo, achievementID)
    if id ~= achievementID or not completed or isGuild or isStatistic then return nil end
    return {
        id = id,
        name = name,
        points = points,
        description = description,
        rewardText = rewardText,
        month = month,
        day = day,
        year = year,
        icon = icon,
    }
end

local function RefreshCollections(kind)
    if kind == "mount" then
        mountEntries = BuildMountEntries()
    elseif kind == "pet" then
        petEntries = BuildPetEntries()
    elseif kind == "achievement" then
        achievementEntries = BuildAchievementEntries()
    end
end

local function EnsureCollections(kind)
    if kind == "mount" and not mountEntries then
        RefreshCollections("mount")
    elseif kind == "pet" and not petEntries then
        RefreshCollections("pet")
    elseif kind == "achievement" and not achievementEntries then
        RefreshCollections("achievement")
    end
end

local function FindByID(entries, id)
    if id == nil or type(entries) ~= "table" then return nil end
    for _, entry in ipairs(entries) do
        if entry.id == id then return entry end
    end
end

local function GetModelTransform(key)
    local settings = ns:GetModuleSettings("MountPetPhotoStudio")
    if type(settings.transforms) ~= "table" then settings.transforms = {} end
    if type(settings.transforms[key]) ~= "table" then
        settings.transforms[key] = { x = 0, y = 0, z = 0, facing = 0 }
    end
    local transform = settings.transforms[key]
    for _, field in ipairs({ "x", "y", "z", "facing" }) do
        if type(transform[field]) ~= "number" then transform[field] = 0 end
    end
    local maxOffset = key == "mount" and CANVAS_WIDTH or 16
    transform.x = math.max(-maxOffset, math.min(maxOffset, transform.x))
    transform.y = math.max(-maxOffset, math.min(maxOffset, transform.y))
    return transform
end

local function ApplyModelTransform(model, key)
    if not model then return end
    local transform = GetModelTransform(key)
    local base = model.photoStudioBasePosition or { x = 0, y = 0, z = 0 }
    if key == "mount" and type(model.SetYaw) == "function" and mountScene then
        local view = mountScene.photoStudioBaseView or { x = 0, y = 0 }
        SafeCall(mountScene.SetViewTranslation, mountScene, view.x + transform.x, view.y + transform.y)
    else
        SafeCall(model.SetPosition, model, base.x, base.y + transform.x, base.z + transform.y + transform.z)
    end
    local setOrientation = type(model.SetYaw) == "function" and model.SetYaw or model.SetFacing
    SafeCall(setOrientation, model, (model.photoStudioBaseFacing or 0) + transform.facing)
end

local function CaptureModelBaseTransform(model)
    if not model then return end
    local x, y, z = SafeCall(model.GetPosition, model)
    model.photoStudioBasePosition = {
        x = type(x) == "number" and x or 0,
        y = type(y) == "number" and y or 0,
        z = type(z) == "number" and z or 0,
    }
    local getOrientation = type(model.GetYaw) == "function" and model.GetYaw or model.GetFacing
    local facing = SafeCall(getOrientation, model)
    model.photoStudioBaseFacing = type(facing) == "number" and facing or 0
end

local function RestoreModelBaseTransform(model)
    if not model or not model.photoStudioBasePosition then return end
    local base = model.photoStudioBasePosition
    SafeCall(model.SetPosition, model, base.x, base.y, base.z)
    local setOrientation = type(model.SetYaw) == "function" and model.SetYaw or model.SetFacing
    SafeCall(setOrientation, model, model.photoStudioBaseFacing or 0)
end

local function ApplyFreezeState()
    local frozen = ns:GetModuleSettings("MountPetPhotoStudio").frozen == true
    if mountScene then SafeCall(mountScene.SetPaused, mountScene, frozen, false) end
    if playerModel then SafeCall(playerModel.SetPaused, playerModel, frozen) end
    if companionModel then SafeCall(companionModel.SetPaused, companionModel, frozen) end
end

local function UpdateFreezeButton()
    if not freezeButton then return end
    local frozen = ns:GetModuleSettings("MountPetPhotoStudio").frozen == true
    freezeButton:SetText(frozen and ns.locale.PHOTO_STUDIO_UNFREEZE or ns.locale.PHOTO_STUDIO_FREEZE)
end

local function RotatePhotoSubject(direction)
    local settings = ns:GetModuleSettings("MountPetPhotoStudio")
    local model, key
    if settings.companionType == "mount" and mountScene and mountScene:IsShown() then
        model = mountScene:GetActorByTag("unwrapped")
        key = "mount"
    else
        model = playerModel
        key = "player"
    end
    if not model then return end

    local transform = GetModelTransform(key)
    transform.facing = transform.facing + direction * math.rad(30)
    ApplyModelTransform(model, key)
end

local function GetPositionDragScale()
    local scale = canvas and canvas:GetEffectiveScale() or UIParent:GetEffectiveScale()
    return 64 * math.max(0.25, scale)
end

local function GetTransformKeyForModel(model)
    local settings = ns:GetModuleSettings("MountPetPhotoStudio")
    if model == companionModel and settings.companionType == "mount" then return "mount" end
    if model == companionModel then return "companion" end
    return "player"
end

local function InitializeMountSceneCamera()
    if not mountScene or not mountScene:IsShown() then return end
    local x, y, z = mountScene:GetCameraPosition()
    if type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number" then return end

    local distance = math.sqrt(x * x + y * y + z * z)
    if distance <= 0 then return end
    local fieldOfView = SafeCall(mountScene.GetCameraFieldOfView, mountScene)
    mountScene.cameraHome = {
        x = x,
        y = y,
        z = z,
        distance = distance,
        fieldOfView = type(fieldOfView) == "number" and fieldOfView > 0 and fieldOfView or nil,
    }
    mountScene.cameraZoom = 1
end

local function ZoomMountScene(delta)
    if not mountScene or not mountScene:IsShown() then return end
    local home = mountScene.cameraHome
    if not home then
        InitializeMountSceneCamera()
        home = mountScene.cameraHome
    end
    if not home then return end

    -- Changing camera position did not reliably affect ModelScene mount previews.
    -- Field of view gives consistent wheel zoom for the rider and mount together.
    mountScene.cameraZoom = math.max(0.25, math.min(4, (mountScene.cameraZoom or 1) + delta * 0.12))
    if home.fieldOfView and type(mountScene.SetCameraFieldOfView) == "function" then
        mountScene:SetCameraFieldOfView(math.max(0.10, math.min(2.2, home.fieldOfView / mountScene.cameraZoom)))
    else
        local positionScale = 1 / mountScene.cameraZoom
        mountScene:SetCameraPosition(home.x * positionScale, home.y * positionScale, home.z * positionScale)
    end
end

local function ApplyBackground()
    if not backgroundTexture then return end
    local settings = ns:GetModuleSettings("MountPetPhotoStudio")
    local background = BACKGROUNDS[settings.backgroundChoice]
    local path = background and background.path
    if settings.backgroundChoice == "custom" then
        path = settings.backgroundPath
    end
    backgroundTexture:SetTexCoord(0, 1, 0, 1)
    if type(path) == "string" and path:match("%S") then
        backgroundTexture:SetColorTexture(1, 1, 1, 1)
        backgroundTexture:SetTexture(path)
        if backgroundTexture:GetTexture() then
            if background then
                local sourceAspect = background.aspect
                local targetAspect = backgroundTexture:GetWidth() / math.max(1, backgroundTexture:GetHeight())
                if targetAspect < sourceAspect then
                    local visible = targetAspect / sourceAspect
                    backgroundTexture:SetTexCoord((1 - visible) / 2, 1 - (1 - visible) / 2, 0, 1)
                elseif targetAspect > sourceAspect then
                    local visible = sourceAspect / targetAspect
                    backgroundTexture:SetTexCoord(0, 1, (1 - visible) / 2, 1 - (1 - visible) / 2)
                end
            end
            return
        end
    end
    backgroundTexture:SetTexture(nil)
    backgroundTexture:SetColorTexture(0.055, 0.035, 0.10, 1)
end

local function UpdateBackgroundButton()
    if not backgroundButton then return end
    backgroundButton:SetText(ns.locale.PHOTO_STUDIO_BACKGROUND_BUTTON)
end

local function RefreshScene()
    if not frame then return end
    local settings = ns:GetModuleSettings("MountPetPhotoStudio")

    ApplyBackground()
    companionIcon:SetTexture(nil)
    companionTitle:SetText("")
    companionInfo:SetText("")
    achievementIcon:SetTexture(nil)
    achievementTitle:SetText("")
    achievementDescription:SetText("")
    achievementReward:SetText("")
    achievementPoints:SetText("")
    achievementDate:SetText("")
    companionCard:Hide()

    local mount
    if settings.companionType == "mount" then
        mount = FindByID(mountEntries, settings.selectedMountID) or GetMountEntryByID(settings.selectedMountID)
    end
    local pet
    if settings.companionType == "pet" then
        pet = FindByID(petEntries, settings.selectedPetID) or GetPetEntryByID(settings.selectedPetID)
    end
    local achievement
    if settings.showAchievement then
        achievement = FindByID(achievementEntries, settings.selectedAchievementID)
            or GetAchievementEntryByID(settings.selectedAchievementID)
    end

    local function PositionStandaloneModels()
        playerModel:ClearAllPoints()
        companionModel:ClearAllPoints()
        if settings.companionType == "none" then
            playerModel:SetPoint("TOPLEFT", stage, "TOPLEFT", 0, 0)
            playerModel:SetPoint("BOTTOMRIGHT", stage, "BOTTOMRIGHT", 0, 0)
        elseif settings.companionType == "pet" then
            playerModel:SetPoint("TOPLEFT", stage, "TOPLEFT", 0, 0)
            playerModel:SetPoint("BOTTOMRIGHT", stage, "BOTTOMRIGHT", 0, 0)
            companionModel:SetPoint("TOPLEFT", stage, "TOPLEFT", 0, 0)
            companionModel:SetPoint("BOTTOMRIGHT", stage, "BOTTOMRIGHT", 0, 0)
        else
            playerModel:SetPoint("TOPLEFT", stage, "TOPLEFT", 0, 0)
            playerModel:SetPoint("BOTTOMRIGHT", stage, "BOTTOM", -4, 0)
            companionModel:SetPoint("TOPLEFT", stage, "TOP", 4, 0)
            companionModel:SetPoint("BOTTOMRIGHT", stage, "BOTTOMRIGHT", 0, 0)
        end
    end

    mountScene:Hide()
    playerModel:Hide()
    companionModel:Hide()

    if settings.companionType == "mount" and mount then
        mountScene:Show()
        mountScene:ClearScene()
        if mount.modelSceneID then
            mountScene:TransitionToModelSceneID(mount.modelSceneID,
                CAMERA_TRANSITION_TYPE_IMMEDIATE, CAMERA_MODIFICATION_TYPE_DISCARD, true)
            local mountActor = mountScene:GetActorByTag("unwrapped")
            if mountActor then
                mountActor:SetModelByCreatureDisplayID(mount.displayID, true)
                if Enum and Enum.ModelBlendOperation then
                    mountActor:SetAnimationBlendOperation(Enum.ModelBlendOperation.Anim)
                end
                mountActor:SetAnimation(mount.animID or 0)
                local useNativeForm = SafeCall(function()
                    return PlayerUtil and PlayerUtil.ShouldUseNativeFormInModelScene()
                end)
                mountScene:AttachPlayerToMount(mountActor, mount.animID, mount.isSelfMount,
                    mount.disablePlayerMountPreview, mount.spellVisualKitID, useNativeForm)
                local viewX, viewY = mountScene:GetViewTranslation()
                mountScene.photoStudioBaseView = {
                    x = type(viewX) == "number" and viewX or 0,
                    y = type(viewY) == "number" and viewY or 0,
                }
                CaptureModelBaseTransform(mountActor)
                InitializeMountSceneCamera()
                ApplyModelTransform(mountActor, "mount")
                C_Timer.After(0.15, function()
                    InitializeMountSceneCamera()
                    if mountScene:IsShown() then
                        local activeActor = mountScene:GetActorByTag("unwrapped")
                        if activeActor then ApplyModelTransform(activeActor, "mount") end
                    end
                end)
            else
                mountScene:Hide()
                PositionStandaloneModels()
                playerModel:Show()
                companionModel:Show()
                RestoreModelBaseTransform(playerModel)
                RestoreModelBaseTransform(companionModel)
                playerModel:ClearModel()
                companionModel:ClearModel()
                SafeCall(playerModel.SetUnit, playerModel, "player")
                companionModel:SetDisplayInfo(mount.displayID)
                CaptureModelBaseTransform(playerModel)
                CaptureModelBaseTransform(companionModel)
                ApplyModelTransform(playerModel, "player")
                ApplyModelTransform(companionModel, "mount")
            end
        else
            mountScene:Hide()
            PositionStandaloneModels()
            playerModel:Show()
            companionModel:Show()
            RestoreModelBaseTransform(playerModel)
            RestoreModelBaseTransform(companionModel)
            playerModel:ClearModel()
            companionModel:ClearModel()
            SafeCall(playerModel.SetUnit, playerModel, "player")
            companionModel:SetDisplayInfo(mount.displayID)
            CaptureModelBaseTransform(playerModel)
            CaptureModelBaseTransform(companionModel)
            ApplyModelTransform(playerModel, "player")
            ApplyModelTransform(companionModel, "mount")
        end
        companionIcon:SetTexture(mount.icon)
        companionTitle:SetText(mount.name or "")
        companionInfo:SetText(settings.showCompanionInfo and (mount.description or mount.source or "") or "")
    elseif settings.companionType == "pet" and pet then
        PositionStandaloneModels()
        playerModel:Show()
        RestoreModelBaseTransform(playerModel)
        playerModel:ClearModel()
        SafeCall(playerModel.SetUnit, playerModel, "player")
        playerModel:SetCamDistanceScale(playerModel.zoomScale or 1)
        companionModel:Show()
        RestoreModelBaseTransform(companionModel)
        companionModel:ClearModel()
        companionModel.zoomScale = 0.65
        companionModel:SetDisplayInfo(pet.displayID)
        CaptureModelBaseTransform(playerModel)
        CaptureModelBaseTransform(companionModel)
        ApplyModelTransform(playerModel, "player")
        ApplyModelTransform(companionModel, "companion")
        companionModel:SetCamDistanceScale(companionModel.zoomScale or 1)
        local selectedPetID = pet.id
        C_Timer.After(0.1, function()
            local currentSettings = ns:GetModuleSettings("MountPetPhotoStudio")
            if not frame or not frame:IsShown() or not companionModel or not companionModel:IsShown()
                or currentSettings.companionType ~= "pet" or currentSettings.selectedPetID ~= selectedPetID then
                return
            end
            companionModel:SetDisplayInfo(pet.displayID)
            SafeCall(companionModel.RefreshCamera, companionModel)
            companionModel:SetCamDistanceScale(companionModel.zoomScale or 0.65)
            CaptureModelBaseTransform(companionModel)
            ApplyModelTransform(companionModel, "companion")
        end)
        companionIcon:SetTexture(pet.icon)
        companionTitle:SetText(pet.name or "")
        local petInfo = pet.level and string.format(ns.locale.PHOTO_STUDIO_PET_LEVEL, pet.level) or pet.description or ""
        companionInfo:SetText(settings.showCompanionInfo and petInfo or "")
    else
        PositionStandaloneModels()
        playerModel:Show()
        RestoreModelBaseTransform(playerModel)
        playerModel:ClearModel()
        SafeCall(playerModel.SetUnit, playerModel, "player")
        playerModel:SetCamDistanceScale(playerModel.zoomScale or 1)
        CaptureModelBaseTransform(playerModel)
        if settings.companionType == "mount" and mount then
            companionTitle:SetText(mount.name or "")
            companionIcon:SetTexture(mount.icon)
        elseif settings.companionType == "pet" and pet then
            companionTitle:SetText(pet.name or "")
            companionIcon:SetTexture(pet.icon)
        end
        ApplyModelTransform(playerModel, "player")
    end

    if settings.showAchievement and achievement then
        achievementIcon:SetTexture(achievement.icon)
        achievementTitle:SetText(achievement.name or "")
        achievementDescription:SetText(achievement.description or "")
        achievementReward:SetText(achievement.rewardText or "")
        achievementPoints:SetText(achievement.points and string.format(ns.locale.PHOTO_STUDIO_ACHIEVEMENT_POINTS, achievement.points) or "")
        if achievement.month and achievement.day and achievement.year then
            local first, second = achievement.month, achievement.day
            if ns.locale.PHOTO_STUDIO_DATE_ORDER ~= "MDY" then first, second = second, first end
            achievementDate:SetText(string.format("%02d/%02d/%02d", first, second, achievement.year % 100))
        end
        achievementCard:Show()
    else
        achievementCard:Hide()
    end
    if clearAchievementButton then
        clearAchievementButton:SetShown(settings.showAchievement == true and settings.selectedAchievementID ~= nil)
    end
    companionInfo:SetShown(settings.showCompanionInfo and settings.companionType ~= "none")
    local hasCompanion = (settings.companionType == "mount" and mount ~= nil)
        or (settings.companionType == "pet" and pet ~= nil)
    if hasCompanion then
        local maxTextWidth = math.max(120, stage:GetWidth() - companionIcon:GetWidth() - 72)
        local textWidth = math.min(math.max(1, companionTitle:GetStringWidth()), maxTextWidth)
        companionTitle:SetWidth(textWidth)
        companionCard:SetSize(textWidth + companionIcon:GetWidth() + 48, 81)
    end
    companionCard:SetShown(not not hasCompanion)
    ApplyFreezeState()
    UpdateFreezeButton()
end

local function GetPickerEntries()
    if pickerType == "mount" then return mountEntries end
    if pickerType == "pet" then return petEntries end
    return achievementEntries
end

local function UpdatePickerRows(offset)
    if not picker then return end
    local rowHeight = 57
    local first = math.floor((offset or 0) / rowHeight) + 1
    for rowIndex, row in ipairs(pickerRows) do
        local entry = pickerMatches[first + rowIndex - 1]
        if entry then
            row.entry = entry
            row.icon:SetTexture(entry.icon)
            row.label:SetText(entry.name or "")
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", picker.scrollChild, "TOPLEFT", 0, -(first + rowIndex - 2) * rowHeight)
            row:Show()
        else
            row.entry = nil
            row:Hide()
        end
    end
end

local function SelectEntry(entry)
    local settings = ns:GetModuleSettings("MountPetPhotoStudio")
    if pickerType == "mount" then
        settings.selectedMountID = entry.id
        settings.companionType = "mount"
    elseif pickerType == "pet" then
        settings.selectedPetID = entry.id
        settings.companionType = "pet"
        local companionTransform = GetModelTransform("companion")
        companionTransform.x, companionTransform.y, companionTransform.z = 0, 0, 0
    else
        settings.selectedAchievementID = entry.id
        settings.showAchievement = true
    end
    picker:Hide()
    RefreshScene()
end

local function RenderPicker()
    if not picker then return end
    local source = GetPickerEntries()
    local query = (pickerSearch:GetText() or ""):lower()
    pickerMatches = {}
    for _, entry in ipairs(source) do
        if query == "" or (entry.name or ""):lower():find(query, 1, true) then
            pickerMatches[#pickerMatches + 1] = entry
        end
    end

    local rowHeight = 57
    picker.scrollChild:SetHeight(math.max(1, #pickerMatches * rowHeight))
    picker.scrollFrame:SetVerticalScroll(0)
    picker.resultText:SetText(string.format(ns.locale.PHOTO_STUDIO_RESULT_COUNT, #pickerMatches))
    UpdatePickerRows(0)
end

local function OpenPicker(kind)
    pickerType = kind
    EnsureCollections(kind)
    pickerSearch:SetText("")
    picker.tabs.mount:SetText(ns.locale.PHOTO_STUDIO_MODE_MOUNT)
    picker.tabs.pet:SetText(ns.locale.PHOTO_STUDIO_MODE_PET)
    picker.tabs.achievement:SetText(ns.locale.PHOTO_STUDIO_ACHIEVEMENT_TAB)
    UpdateCurrentMountButton()
    picker:SetFrameStrata("FULLSCREEN_DIALOG")
    picker:Show()
    RenderPicker()
end

local function ApplyCameraInput(modelScene)
    modelScene:EnableMouseWheel(true)
    modelScene:SetScript("OnMouseWheel", function(_, delta) ZoomMountScene(delta) end)
end

local function ApplyPlayerModelInput(model)
    local transformKey
    model.zoomScale = 1
    model:EnableMouse(true)
    model:EnableMouseWheel(true)
    model:SetScript("OnMouseDown", function(self, button)
        if button == "LeftButton" then
            transformKey = GetTransformKeyForModel(self)
            self.dragging = true
            self.dragStartX, self.dragStartY = GetCursorPosition()
            local transform = GetModelTransform(transformKey)
            self.dragStartPosition = { transform.x, transform.y, transform.z }
        end
    end)
    model:SetScript("OnMouseUp", function(self) self.dragging = false end)
    model:SetScript("OnUpdate", function(self)
        if self.dragging and IsMouseButtonDown("LeftButton") then
            local x, y = GetCursorPosition()
            local divisor = GetPositionDragScale()
            if divisor <= 0 then return end
            local transform = GetModelTransform(transformKey)
            transform.x = self.dragStartPosition[1] + (x - self.dragStartX) / divisor
            transform.y = self.dragStartPosition[2] + (y - self.dragStartY) / divisor
            transform.z = self.dragStartPosition[3]
            ApplyModelTransform(self, transformKey)
        else
            self.dragging = false
        end
    end)
    model:SetScript("OnMouseWheel", function(self, delta)
        self.zoomScale = math.max(0.15, math.min(5, self.zoomScale - delta * 0.12))
        self:SetCamDistanceScale(self.zoomScale)
    end)
end

local function GetModelAtCursor(cursorX)
    local settings = ns:GetModuleSettings("MountPetPhotoStudio")
    if settings.companionType == "mount" and mountScene and mountScene:IsShown() then
        return mountScene:GetActorByTag("unwrapped"), "mount"
    end

    local hasSeparateCompanion = (settings.companionType == "pet")
        or (settings.companionType == "mount" and companionModel and companionModel:IsShown())
    if hasSeparateCompanion and playerModel and companionModel and cursorX then
        local scale = UIParent:GetEffectiveScale()
        local midpoint = stage:GetLeft() + stage:GetWidth() / 2
        if cursorX / scale >= midpoint then
            return companionModel, GetTransformKeyForModel(companionModel)
        end
    end
    return playerModel, "player"
end

local function ApplySceneDragInput()
    dragOverlay = CreateFrame("Frame", nil, stage)
    dragOverlay:SetAllPoints(stage)
    dragOverlay:SetFrameLevel(stage:GetFrameLevel() + 5)
    dragOverlay:EnableMouse(true)
    dragOverlay:EnableMouseWheel(true)
    dragOverlay:SetScript("OnMouseDown", function(self, button)
        if button ~= "RightButton" then return end
        local cursorX, cursorY = GetCursorPosition()
        local model, key = GetModelAtCursor(cursorX)
        if not model then return end
        local transform = GetModelTransform(key)
        self.dragButton = button
        self.dragModel = model
        self.dragKey = key
        self.dragStartX, self.dragStartY = cursorX, cursorY
        self.dragStartPosition = { transform.x, transform.y, transform.z }
    end)
    dragOverlay:SetScript("OnMouseUp", function(self, button)
        if button == self.dragButton then
            self.dragModel = nil
            self.dragButton = nil
        end
    end)
    dragOverlay:SetScript("OnUpdate", function(self)
        if not self.dragModel or not IsMouseButtonDown(self.dragButton) then
            self.dragModel = nil
            self.dragButton = nil
            return
        end
        local x, y = GetCursorPosition()
        local isSceneActor = self.dragKey == "mount" and type(self.dragModel.SetYaw) == "function"
        local divisor = isSceneActor and math.max(0.25, canvas:GetEffectiveScale()) or GetPositionDragScale()
        if divisor <= 0 then return end
        local transform = GetModelTransform(self.dragKey)
        transform.x = self.dragStartPosition[1] + (x - self.dragStartX) / divisor
        transform.y = self.dragStartPosition[2] + (y - self.dragStartY) / divisor
        transform.z = self.dragStartPosition[3]
        ApplyModelTransform(self.dragModel, self.dragKey)
    end)
    dragOverlay:SetScript("OnMouseWheel", function(_, delta)
        if mountScene and mountScene:IsShown() then
            ZoomMountScene(delta)
            return
        end
        local cursorX = GetCursorPosition()
        local model = GetModelAtCursor(cursorX)
        if not model or not model.SetCamDistanceScale then return end
        model.zoomScale = math.max(0.15, math.min(5, (model.zoomScale or 1) - delta * 0.12))
        model:SetCamDistanceScale(model.zoomScale)
    end)
end

local function MakeButton(parent, text, width, onClick)
    local button = CreateFrame("Button", nil, parent, "BackdropTemplate")
    button:SetSize(width, 26)

    local ellesmere = _G.EllesmereUI
    if ellesmere and type(ellesmere.MakeStyledButton) == "function" and type(ellesmere.WB_COLOURS) == "table" then
        local buttonColours = {}
        for index = 1, 24 do
            buttonColours[index] = ellesmere.WB_COLOURS[index]
        end
        buttonColours[4], buttonColours[8] = 0.92, 0.97
        buttonColours[12], buttonColours[16] = 0.55, 0.75
        buttonColours[20], buttonColours[24] = 0.9, 1

        local styled = Pack(pcall(ellesmere.MakeStyledButton, button, text, 11, buttonColours, onClick))
        local label = styled[4]
        if styled[1] and label then
            button.euiLabel = label
            button.SetText = function(_, value)
                label:SetText(type(ellesmere.L) == "function" and ellesmere.L(value) or value)
            end
            return button
        end
    end

    local label = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    label:SetPoint("CENTER", button, "CENTER", 0, 0)
    button.euiLabel = label
    button:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    button:SetBackdropColor(0.089, 0.080, 0.072, 0.92)
    button:SetBackdropBorderColor(1, 1, 1, 0.55)
    label:SetTextColor(1, 1, 1, 0.9)
    button.SetText = function(_, value) label:SetText(value) end
    button:SetScript("OnEnter", function(self)
        self:SetBackdropColor(0.089, 0.080, 0.072, 0.97)
        self:SetBackdropBorderColor(1, 1, 1, 0.75)
        label:SetTextColor(1, 1, 1, 1)
    end)
    button:SetScript("OnLeave", function(self)
        self:SetBackdropColor(0.089, 0.080, 0.072, 0.92)
        self:SetBackdropBorderColor(1, 1, 1, 0.55)
        label:SetTextColor(1, 1, 1, 0.9)
    end)
    button:SetScript("OnClick", onClick)
    button:SetText(text)
    return button
end

local function SaveWindowState()
    if not frame then return end
    local settings = ns:GetModuleSettings("MountPetPhotoStudio")
    local window = settings.window
    if type(window) ~= "table" then
        window = {}
        settings.window = window
    end
    window.width, window.height = frame:GetSize()
    local point, relativeTo, relativePoint, x, y = frame:GetPoint(1)
    if point and (not relativeTo or relativeTo == UIParent) then
        window.point = point
        window.relativePoint = relativePoint or point
        window.x, window.y = x or 0, y or 0
    end
end

local function CreateBackgroundPicker()
    backgroundPicker = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    backgroundPicker:SetSize(168, 92)
    backgroundPicker:SetFrameStrata("FULLSCREEN_DIALOG")
    backgroundPicker:SetFrameLevel(frame:GetFrameLevel() + 80)
    backgroundPicker:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    backgroundPicker:SetBackdropColor(0.025, 0.025, 0.035, 0.98)
    backgroundPicker:SetBackdropBorderColor(0.8, 0.65, 0.3, 1)

    local default = MakeButton(backgroundPicker, ns.locale.PHOTO_STUDIO_BACKGROUND_DEFAULT, 148, function()
        module:SetBackgroundChoice("default")
        backgroundPicker:Hide()
    end)
    default:SetPoint("TOP", backgroundPicker, "TOP", 0, -4)

    local silvermoon = MakeButton(backgroundPicker, ns.locale.PHOTO_STUDIO_BACKGROUND_SILVERMOON, 148, function()
        module:SetBackgroundChoice("silvermoon")
        backgroundPicker:Hide()
    end)
    silvermoon:SetPoint("TOP", default, "BOTTOM", 0, 0)
    local orgrimmar = MakeButton(backgroundPicker, ns.locale.PHOTO_STUDIO_BACKGROUND_ORGRIMMAR, 148, function()
        module:SetBackgroundChoice("orgrimmar")
        backgroundPicker:Hide()
    end)
    orgrimmar:SetPoint("TOP", silvermoon, "BOTTOM", 0, 0)
    backgroundPicker.orgrimmarButton = orgrimmar
    backgroundPicker.defaultButton = default
    backgroundPicker.silvermoonButton = silvermoon
    backgroundPicker:Hide()
end

local function ToggleBackgroundPicker()
    if not backgroundPicker then return end
    if backgroundPicker:IsShown() then
        backgroundPicker:Hide()
        return
    end
    local selected = ns:GetModuleSettings("MountPetPhotoStudio").backgroundChoice
    backgroundPicker.defaultButton:SetText((selected == "default" and "[x] " or "") .. ns.locale.PHOTO_STUDIO_BACKGROUND_DEFAULT)
    backgroundPicker.silvermoonButton:SetText((selected == "silvermoon" and "[x] " or "") .. ns.locale.PHOTO_STUDIO_BACKGROUND_SILVERMOON)
    backgroundPicker.orgrimmarButton:SetText((selected == "orgrimmar" and "[x] " or "") .. ns.locale.PHOTO_STUDIO_BACKGROUND_ORGRIMMAR)
    backgroundPicker:ClearAllPoints()
    backgroundPicker:SetPoint("BOTTOM", backgroundButton, "TOP", 0, 4)
    backgroundPicker:Show()
end

local function CreatePicker()
    picker = CreateFrame("Frame", "EUTGTPhotoStudioPicker", canvas, "BackdropTemplate")
    picker:SetSize(615, 750)
    picker:SetPoint("CENTER")
    picker:SetFrameStrata("FULLSCREEN_DIALOG")
    picker:SetFrameLevel(frame:GetFrameLevel() + 50)
    picker:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    picker:SetBackdropColor(0.035, 0.035, 0.045, 0.98)
    picker:SetBackdropBorderColor(0.2, 0.65, 0.95, 1)

    local close = CreateFrame("Button", nil, picker, "UIPanelCloseButton")
    close:SetSize(48, 48)
    close:SetPoint("TOPRIGHT", picker, "TOPRIGHT", -3, -3)
    close:SetScript("OnClick", function() picker:Hide() end)

    picker.tabs = {}
    local tabSpecs = {
        { key = "mount", label = ns.locale.PHOTO_STUDIO_MODE_MOUNT },
        { key = "pet", label = ns.locale.PHOTO_STUDIO_MODE_PET },
        { key = "achievement", label = ns.locale.PHOTO_STUDIO_ACHIEVEMENT_TAB },
    }
    local previous
    for _, spec in ipairs(tabSpecs) do
        local tab = MakeButton(picker, spec.label, 180, function()
            pickerType = spec.key
            EnsureCollections(pickerType)
            UpdateCurrentMountButton()
            pickerSearch:SetText("")
            RenderPicker()
        end)
        tab:SetSize(180, 39)
        ScaleFontString(tab.euiLabel or tab:GetFontString(), 1.5)
        if previous then tab:SetPoint("LEFT", previous, "RIGHT", 3, 0)
        else tab:SetPoint("TOPLEFT", picker, "TOPLEFT", 12, -12) end
        picker.tabs[spec.key] = tab
        previous = tab
    end

    pickerSearch = CreateFrame("EditBox", nil, picker, "InputBoxTemplate")
    pickerSearch:SetSize(360, 36)
    ScaleFontString(pickerSearch, 1.5)
    pickerSearch:SetPoint("TOPLEFT", picker, "TOPLEFT", 21, -64)
    pickerSearch:SetAutoFocus(false)
    pickerSearch:SetTextInsets(9, 9, 0, 0)
    pickerSearch:SetScript("OnTextChanged", RenderPicker)
    pickerSearch:SetScript("OnEscapePressed", function(self)
        picker:Hide()
        self:ClearFocus()
    end)

    picker.currentMountButton = MakeButton(picker, ns.locale.PHOTO_STUDIO_CURRENT_MOUNT, 180, function()
        local currentMount = GetCurrentlyRiddenMountEntry()
        if currentMount then
            pickerType = "mount"
            SelectEntry(currentMount)
        end
    end)
    picker.currentMountButton:SetSize(180, 36)
    picker.currentMountButton:SetPoint("TOPRIGHT", picker, "TOPRIGHT", -21, -64)
    picker.currentMountButton:Hide()

    picker.resultText = picker:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    ScaleFontString(picker.resultText, 1.5)
    picker.resultText:SetPoint("TOPRIGHT", picker, "TOPRIGHT", -21, -108)

    picker.scrollFrame = CreateFrame("ScrollFrame", nil, picker, "UIPanelScrollFrameTemplate")
    picker.scrollFrame:SetPoint("TOPLEFT", picker, "TOPLEFT", 15, -137)
    picker.scrollFrame:SetPoint("BOTTOMRIGHT", picker, "BOTTOMRIGHT", -45, 18)
    picker.scrollFrame:SetScript("OnVerticalScroll", function(_, offset) UpdatePickerRows(offset) end)
    picker.scrollChild = CreateFrame("Frame", nil, picker.scrollFrame)
    picker.scrollChild:SetSize(548, 1)
    picker.scrollFrame:SetScrollChild(picker.scrollChild)

    for index = 1, 11 do
        local row = CreateFrame("Button", nil, picker.scrollChild)
        row:SetSize(540, 54)
        row:SetPoint("TOPLEFT", picker.scrollChild, "TOPLEFT", 0, -(index - 1) * 57)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(42, 42)
        row.icon:SetPoint("LEFT", row, "LEFT", 5, 0)
        row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        ScaleFontString(row.label, 1.5)
        row.label:SetPoint("LEFT", row.icon, "RIGHT", 12, 0)
        row.label:SetPoint("RIGHT", row, "RIGHT", -9, 0)
        row.label:SetJustifyH("LEFT")
        row:SetScript("OnClick", function(self)
            if self.entry then SelectEntry(self.entry) end
        end)
        row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
        pickerRows[index] = row
        row:Hide()
    end
    picker:Hide()
end

local function CreateWindow()
    frame = CreateFrame("Frame", "EUTGTMountPetPhotoStudioFrame", UIParent)
    frame:SetFrameStrata("DIALOG")
    frame:SetFrameLevel(50)
    frame:SetResizable(true)
    local maxWindowWidth = GetMaxWindowWidth()
    frame:SetResizeBounds(WINDOW_MIN_WIDTH, 540, maxWindowWidth, maxWindowWidth / WINDOW_ASPECT_RATIO)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:Hide()
    frame:SetScript("OnKeyDown", function(self, key)
        if key == "ESCAPE" then
            if picker:IsShown() then picker:Hide()
            elseif backgroundPicker:IsShown() then backgroundPicker:Hide()
            else self:Hide() end
            self:SetPropagateKeyboardInput(false)
        else
            self:SetPropagateKeyboardInput(true)
        end
    end)
    frame:EnableKeyboard(true)
    frame:SetPropagateKeyboardInput(true)

    local window = ns:GetModuleSettings("MountPetPhotoStudio").window
    frame:SetSize(window.width, window.height)
    frame:SetPoint(window.point or "CENTER", UIParent, window.relativePoint or window.point or "CENTER", window.x or 0, window.y or 0)
    canvas = CreateFrame("Frame", nil, frame)
    canvas:SetSize(CANVAS_WIDTH, CANVAS_HEIGHT)
    canvas:SetPoint("CENTER", frame, "CENTER")
    canvas:SetScale(window.width / CANVAS_WIDTH)

    -- Keep the border above the models and independent of the canvas scale.
    local border = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    border:SetAllPoints(frame)
    border:SetFrameLevel(frame:GetFrameLevel() + 15)
    border:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    local r, g, b = ns.WindowAppearance:GetClassColorRGB()
    border:SetBackdropBorderColor(r, g, b, 0.9)

    local header = CreateFrame("Frame", nil, canvas)
    header:SetHeight(42)
    header:SetPoint("TOPLEFT", canvas, "TOPLEFT", 18, -12)
    header:SetPoint("TOPRIGHT", canvas, "TOPRIGHT", -18, -12)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function() frame:StartMoving() end)
    header:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        SaveWindowState()
    end)
    header.texture = header:CreateTexture(nil, "BACKGROUND")
    header.texture:SetAllPoints(header)
    header.texture:SetColorTexture(0.015, 0.015, 0.025, 0)
    local windowTitle = header:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    ScaleFontString(windowTitle, 1.5)
    windowTitle:SetPoint("LEFT", header, "LEFT", 18, 0)
    windowTitle:SetText(module.title)
    local closeHeader = CreateFrame("Button", nil, header, "UIPanelCloseButton")
    closeHeader:SetSize(48, 48)
    closeHeader:SetPoint("RIGHT", header, "RIGHT", 3, 0)
    closeHeader:SetScript("OnClick", function() frame:Hide() end)

    stage = CreateFrame("Frame", nil, canvas)
    stage:SetAllPoints(canvas)

    backgroundTexture = stage:CreateTexture(nil, "BACKGROUND")
    backgroundTexture:SetAllPoints(stage)

    mountScene = CreateFrame("ModelScene", nil, stage, "NoCameraControlModelSceneMixinTemplate")
    mountScene:SetAllPoints(stage)
    ApplyCameraInput(mountScene)

    playerModel = CreateFrame("DressUpModel", nil, stage)
    playerModel:SetPoint("TOPLEFT", stage, "TOPLEFT", 0, 0)
    playerModel:SetPoint("BOTTOMRIGHT", stage, "BOTTOM", -4, 0)
    playerModel:SetKeepModelOnHide(true)
    ApplyPlayerModelInput(playerModel)

    companionModel = CreateFrame("PlayerModel", nil, stage)
    companionModel:SetPoint("TOPLEFT", stage, "TOP", 4, 0)
    companionModel:SetPoint("BOTTOMRIGHT", stage, "BOTTOMRIGHT", 0, 0)
    companionModel:SetKeepModelOnHide(true)
    ApplyPlayerModelInput(companionModel)
    ApplySceneDragInput()

    companionCard = CreateFrame("Frame", nil, stage, "BackdropTemplate")
    companionCard:SetSize(930, 81)
    companionCard:SetPoint("TOP", stage, "TOP", 0, -12)
    companionCard:SetFrameLevel(stage:GetFrameLevel() + 10)
    companionCard:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 2 })
    companionCard:SetBackdropColor(0.015, 0.015, 0.02, 0.88)
    companionCard:SetBackdropBorderColor(0.68, 0.47, 0.16, 1)
    companionIcon = companionCard:CreateTexture(nil, "OVERLAY")
    companionIcon:SetSize(57, 57)
    companionIcon:SetPoint("LEFT", companionCard, "LEFT", 12, 0)
    companionTitle = companionCard:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    local titleFont, titleSize, titleFlags = companionTitle:GetFont()
    if titleFont and titleSize then companionTitle:SetFont(titleFont, titleSize * 1.65, titleFlags) end
    companionTitle:SetPoint("LEFT", companionIcon, "RIGHT", 12, 0)
    companionTitle:SetJustifyH("CENTER")
    companionCard:Hide()

    companionInfo = canvas:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    ScaleFontString(companionInfo, 1.5)
    companionInfo:SetPoint("BOTTOM", canvas, "BOTTOM", 0, 307.5)
    companionInfo:SetWidth(1200)
    companionInfo:SetJustifyH("CENTER")
    companionInfo:SetWordWrap(true)

    achievementCard = CreateFrame("Frame", nil, canvas, "BackdropTemplate")
    achievementCard:SetSize(641.25, 121.5)
    achievementCard:SetPoint("BOTTOM", canvas, "BOTTOM", 0, 75)
    achievementCard:SetFrameLevel(canvas:GetFrameLevel() + 5)
    achievementCard:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 2.25 })
    achievementCard:SetBackdropColor(0.015, 0.015, 0.02, 0.94)
    achievementCard:SetBackdropBorderColor(0.68, 0.47, 0.16, 1)
    achievementIcon = achievementCard:CreateTexture(nil, "ARTWORK")
    achievementIcon:SetSize(60.75, 60.75)
    achievementIcon:SetPoint("LEFT", achievementCard, "LEFT", 13.5, 0)
    achievementTitle = achievementCard:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    ScaleFontString(achievementTitle, 1.125)
    achievementTitle:SetPoint("TOPLEFT", achievementCard, "TOPLEFT", 87.75, -13.5)
    achievementTitle:SetPoint("TOPRIGHT", achievementCard, "TOPRIGHT", -103.5, -13.5)
    achievementTitle:SetJustifyH("CENTER")
    achievementTitle:SetTextColor(0.45, 0.84, 1)
    achievementDescription = achievementCard:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    ScaleFontString(achievementDescription, 1.125)
    achievementDescription:SetPoint("TOPLEFT", achievementTitle, "BOTTOMLEFT", 0, -4.5)
    achievementDescription:SetPoint("TOPRIGHT", achievementTitle, "BOTTOMRIGHT", 0, -4.5)
    achievementDescription:SetJustifyH("CENTER")
    achievementDescription:SetWordWrap(true)
    achievementReward = achievementCard:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    ScaleFontString(achievementReward, 1.125)
    achievementReward:SetPoint("BOTTOM", achievementCard, "BOTTOM", 0, 9)
    achievementReward:SetTextColor(1, 0.82, 0.12)
    achievementPoints = achievementCard:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    ScaleFontString(achievementPoints, 1.125)
    achievementPoints:SetPoint("TOPRIGHT", achievementCard, "TOPRIGHT", -13.5, -16.875)
    achievementPoints:SetJustifyH("RIGHT")
    achievementPoints:SetTextColor(1, 0.82, 0.12)
    achievementDate = achievementCard:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    ScaleFontString(achievementDate, 1.125)
    achievementDate:SetPoint("BOTTOMRIGHT", achievementCard, "BOTTOMRIGHT", -13.5, 10.125)
    achievementDate:SetJustifyH("RIGHT")
    achievementDate:SetTextColor(0.92, 0.78, 0.36)
    achievementCard:Hide()

    controls = CreateFrame("Frame", nil, UIParent)
    controls:SetFrameStrata("DIALOG")
    controls:SetFrameLevel(frame:GetFrameLevel() + 20)
    controls:SetClampedToScreen(true)
    controls:SetSize(1240, CONTROL_BAR_HEIGHT)
    controls:SetPoint("TOP", frame, "BOTTOM", 0, -CONTROL_BAR_GAP)
    local characterOnly = MakeButton(controls, ns.locale.PHOTO_STUDIO_MODE_NONE, 145, function()
        ns:GetModuleSettings("MountPetPhotoStudio").companionType = "none"
        RefreshScene()
    end)
    local mounts = MakeButton(controls, ns.locale.PHOTO_STUDIO_SELECT_MOUNT, 165, function() OpenPicker("mount") end)
    local pets = MakeButton(controls, ns.locale.PHOTO_STUDIO_SELECT_PET, 160, function() OpenPicker("pet") end)
    local achievements = MakeButton(controls, ns.locale.PHOTO_STUDIO_SELECT_ACHIEVEMENT, 175, function() OpenPicker("achievement") end)
    clearAchievementButton = MakeButton(controls, ns.locale.PHOTO_STUDIO_CLEAR_ACHIEVEMENT, 145, function()
        ns:GetModuleSettings("MountPetPhotoStudio").showAchievement = false
        RefreshScene()
    end)
    clearAchievementButton:Hide()
    backgroundButton = MakeButton(controls, ns.locale.PHOTO_STUDIO_BACKGROUND_BUTTON, 140, ToggleBackgroundPicker)
    local screenshot = MakeButton(controls, ns.locale.PHOTO_STUDIO_SCREENSHOT, 155, function()
        controls:Hide()
        picker:Hide()
        backgroundPicker:Hide()
        header:Hide()
        border:Hide()
        frame.screenshotMode = true
        frame:ClearAllPoints()
        frame:SetAllPoints(UIParent)
        C_Timer.After(0.15, function()
            ApplyBackground()
            if Screenshot then Screenshot() end
            C_Timer.After(0.15, function()
                if not frame then return end
                frame:ClearAllPoints()
                frame:SetSize(window.width, window.height)
                frame:SetPoint(window.point or "CENTER", UIParent, window.relativePoint or window.point or "CENTER", window.x or 0, window.y or 0)
                frame.screenshotMode = false
                ApplyBackground()
                header:Show()
                border:Show()
                controls:Show()
            end)
        end)
    end)
    local close = MakeButton(controls, CLOSE, 70, function() frame:Hide() end)
    local turnLeft = MakeButton(controls, ns.locale.PHOTO_STUDIO_TURN_LEFT, 155, function() RotatePhotoSubject(-1) end)
    freezeButton = MakeButton(controls, ns.locale.PHOTO_STUDIO_FREEZE, 150, function()
        local settings = ns:GetModuleSettings("MountPetPhotoStudio")
        settings.frozen = not settings.frozen
        ApplyFreezeState()
        UpdateFreezeButton()
    end)
    local turnRight = MakeButton(controls, ns.locale.PHOTO_STUDIO_TURN_RIGHT, 155, function() RotatePhotoSubject(1) end)
    local function PositionButtonRow(buttons, y, gap)
        local totalWidth = 0
        for index, button in ipairs(buttons) do
            local width = button:GetWidth()
            totalWidth = totalWidth + width + (index > 1 and gap or 0)
        end
        local cursor = -totalWidth / 2
        for _, button in ipairs(buttons) do
            button:ClearAllPoints()
            button:SetPoint("CENTER", controls, "CENTER", cursor + button:GetWidth() / 2, y)
            cursor = cursor + button:GetWidth() + gap
        end
    end
    PositionButtonRow({ characterOnly, mounts, pets, achievements, clearAchievementButton, backgroundButton, screenshot, close }, 20, 6)
    PositionButtonRow({ turnLeft, freezeButton, turnRight }, -20, 6)

    local resize = CreateFrame("Button", nil, frame)
    resize:SetSize(18, 18)
    resize:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -3, 3)
    resize:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    resize:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    resize:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    resize:RegisterForDrag("LeftButton")
    resize:SetScript("OnDragStart", function() frame:StartSizing("BOTTOMRIGHT") end)
    resize:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        SaveWindowState()
    end)
    frame:SetScript("OnSizeChanged", function(self, width, height)
        if canvas and width > 0 then
            canvas:SetScale(width / CANVAS_WIDTH)
        end
        if self.screenshotMode then return end
        if not self.adjustingAspectRatio then
            local targetHeight = width / WINDOW_ASPECT_RATIO
            if math.abs(height - targetHeight) > 0.5 then
                self.adjustingAspectRatio = true
                self:SetHeight(targetHeight)
                self.adjustingAspectRatio = false
                height = targetHeight
            end
        end
        window.width, window.height = width, height
        ApplyBackground()
    end)

    CreateBackgroundPicker()
    CreatePicker()
    UpdateBackgroundButton()
    controls:Hide()
    frame:SetScript("OnHide", function()
        controls:Hide()
        picker:Hide()
        backgroundPicker:Hide()
    end)
end

local function KeepControlsOnScreen()
    if not frame or not controls or not frame:IsShown() then return end
    local requiredBottom = (UIParent:GetBottom() or 0) + controls:GetHeight() + CONTROL_BAR_GAP
    local currentBottom = frame:GetBottom()
    if currentBottom and currentBottom < requiredBottom then
        local point, relativeTo, relativePoint, x, y = frame:GetPoint(1)
        frame:ClearAllPoints()
        frame:SetPoint(point or "CENTER", UIParent, relativePoint or point or "CENTER",
            x or 0, (y or 0) + requiredBottom - currentBottom)
        SaveWindowState()
    end
end

function module:GetFrame()
    return frame
end

function module:Toggle()
    if frame and frame:IsShown() then
        frame:Hide()
    else
        self:Open()
    end
end

function module:Open()
    local settings = ns:GetModuleSettings("MountPetPhotoStudio")
    if not settings.enabled or not frame then
        ns:SetModuleEnabled("MountPetPhotoStudio", true)
    end
    if not frame then return end
    settings.companionType = "none"
    settings.showAchievement = false
    -- Start each session with a reliable, visible full-body player view. Old
    -- camera-space offsets can otherwise leave the model outside the canvas.
    local playerTransform = GetModelTransform("player")
    playerTransform.x, playerTransform.y, playerTransform.z = 0, 0, 0
    if playerModel then playerModel.zoomScale = DEFAULT_PLAYER_ZOOM_SCALE end
    frame:Show()
    frame:SetPropagateKeyboardInput(true)
    -- Build the player model after the parent and stage are visible.
    C_Timer.After(0, function()
        if frame and frame:IsShown() then
            RefreshScene()
            if playerModel and playerModel:IsShown() then
                SafeCall(playerModel.SetUnit, playerModel, "player")
                SafeCall(playerModel.SetCamera, playerModel, 1)
                SafeCall(playerModel.SetCamDistanceScale, playerModel, DEFAULT_PLAYER_ZOOM_SCALE)
                SafeCall(playerModel.RefreshUnit, playerModel)
                CaptureModelBaseTransform(playerModel)
                ApplyModelTransform(playerModel, "player")
            end
        end
    end)
    controls:Show()
    KeepControlsOnScreen()
end

function module:SetShowCompanionInfo(enabled)
    ns:GetModuleSettings("MountPetPhotoStudio").showCompanionInfo = not not enabled
    RefreshScene()
end

function module:SetShowAchievement(enabled)
    ns:GetModuleSettings("MountPetPhotoStudio").showAchievement = not not enabled
    RefreshScene()
end

function module:SetBackgroundPath(path)
    local settings = ns:GetModuleSettings("MountPetPhotoStudio")
    settings.backgroundPath = path or ""
    settings.backgroundChoice = settings.backgroundPath:match("%S") and "custom" or "default"
    ApplyBackground()
    UpdateBackgroundButton()
end

function module:SetBackgroundChoice(choice)
    if choice ~= "default" and choice ~= "custom" and not BACKGROUNDS[choice] then return end
    ns:GetModuleSettings("MountPetPhotoStudio").backgroundChoice = choice
    ApplyBackground()
    UpdateBackgroundButton()
end

function module:Enable()
    local settings = ns:GetModuleSettings("MountPetPhotoStudio")
    if settings.backgroundChoice == nil then
        settings.backgroundChoice = type(settings.backgroundPath) == "string" and settings.backgroundPath:match("%S") and "custom" or "default"
    end
    for key, value in pairs(module.defaults) do
        if key ~= "transforms" and settings[key] == nil then settings[key] = value end
    end
    if type(settings.transforms) ~= "table" then settings.transforms = {} end
    for key, defaults in pairs(module.defaults.transforms) do
        if type(settings.transforms[key]) ~= "table" then settings.transforms[key] = {} end
        for field, value in pairs(defaults) do
            if type(settings.transforms[key][field]) ~= "number" then
                settings.transforms[key][field] = value
            end
        end
    end
    local mountTransform = settings.transforms.mount
    if math.abs(mountTransform.x) > 1 or math.abs(mountTransform.y) > 1 then
        mountTransform.x, mountTransform.y = 0, 0
    end
    if type(settings.window) ~= "table" then settings.window = {} end
    for key, value in pairs(module.defaults.window) do
        if settings.window[key] == nil then settings.window[key] = value end
    end
    settings.window.width = math.max(WINDOW_MIN_WIDTH, math.min(GetMaxWindowWidth(),
        tonumber(settings.window.width) or module.defaults.window.width))
    settings.window.height = math.floor(settings.window.width / WINDOW_ASPECT_RATIO + 0.5)
    if not frame then CreateWindow() end
    frame:Hide()
    mountEntries, petEntries, achievementEntries = nil, nil, nil
    if not module.events then module.events = CreateFrame("Frame") end
    module.events:UnregisterAllEvents()
    for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_MOUNT_DISPLAY_CHANGED", "NEW_MOUNT_ADDED", "PET_JOURNAL_LIST_UPDATE", "ACHIEVEMENT_EARNED" }) do
        pcall(module.events.RegisterEvent, module.events, event)
    end
    module.events:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_MOUNT_DISPLAY_CHANGED" then
            if picker and picker:IsShown() and pickerType == "mount" then
                UpdateCurrentMountButton()
            end
            return
        end
        if event == "PLAYER_ENTERING_WORLD" then
            mountEntries, petEntries, achievementEntries = nil, nil, nil
        elseif event == "NEW_MOUNT_ADDED" then
            mountEntries = nil
        elseif event == "PET_JOURNAL_LIST_UPDATE" then
            petEntries = nil
        elseif event == "ACHIEVEMENT_EARNED" then
            achievementEntries = nil
        end

        if frame and frame:IsShown() then
            RefreshScene()
            if picker and picker:IsShown() then
                EnsureCollections(pickerType)
                RenderPicker()
            end
        end
    end)
end

function module:Disable()
    if module.events then module.events:UnregisterAllEvents() end
    mountEntries, petEntries, achievementEntries = nil, nil, nil
    if frame then frame:Hide() end
end

ns:RegisterModule("MountPetPhotoStudio", module)
