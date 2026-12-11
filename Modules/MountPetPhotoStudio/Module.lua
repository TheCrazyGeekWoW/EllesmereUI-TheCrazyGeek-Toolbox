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
    },
}

local frame
local stage
local backgroundTexture
local mountScene
local playerModel
local companionModel
local controls
local picker
local pickerSearch
local pickerRows = {}
local companionIcon
local companionTitle
local companionInfo
local achievementIcon
local achievementTitle
local mountEntries = {}
local petEntries = {}
local achievementEntries = {}
local pickerType = "mount"
local pickerMatches = {}
local BACKGROUND_PATHS = {
    silvermoon = "Interface\\AddOns\\EllesmereUITheCrazyGeekToolbox\\Media\\PhotoStudio\\Backgrounds\\Silvermoon.png",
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

local function BuildMountEntries()
    local entries = {}
    if not (C_MountJournal and C_MountJournal.GetMountIDs and C_MountJournal.GetMountInfoByID) then
        return entries
    end

    local mountIDs = SafeCall(C_MountJournal.GetMountIDs)
    if type(mountIDs) ~= "table" then return entries end
    for _, mountID in ipairs(mountIDs) do
        local info = Pack(pcall(C_MountJournal.GetMountInfoByID, mountID))
        if info[1] and info[2] and info[12] == true then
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
            if type(displayID) == "number" then
                entries[#entries + 1] = {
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
        end
    end
    table.sort(entries, function(a, b) return (a.name or "") < (b.name or "") end)
    return entries
end

local function BuildPetEntries()
    local entries = {}
    if not (C_PetJournal and C_PetJournal.GetOwnedPetIDs and C_PetJournal.GetPetInfoTableByPetID) then
        return entries
    end
    local petIDs = SafeCall(C_PetJournal.GetOwnedPetIDs)
    if type(petIDs) ~= "table" then return entries end

    for _, petID in ipairs(petIDs) do
        local info = SafeCall(C_PetJournal.GetPetInfoTableByPetID, petID)
        if type(info) == "table" and type(info.speciesID) == "number" and type(info.displayID) == "number" then
            entries[#entries + 1] = {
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
            local id, name, points, completed, _, _, _, description, _, icon, _, isGuild, _, _, isStatistic =
                SafeCall(GetAchievementInfo, categoryID, index)
            if type(id) == "number" and completed and not isGuild and not isStatistic and not seen[id] then
                seen[id] = true
                entries[#entries + 1] = {
                    id = id,
                    name = name,
                    points = points,
                    description = description,
                    icon = icon,
                }
            end
        end
    end
    table.sort(entries, function(a, b) return (a.name or "") < (b.name or "") end)
    return entries
end

local function RefreshCollections()
    mountEntries = BuildMountEntries()
    petEntries = BuildPetEntries()
    achievementEntries = BuildAchievementEntries()
end

local function FindByID(entries, id)
    if id == nil then return nil end
    for _, entry in ipairs(entries) do
        if entry.id == id then return entry end
    end
end

local function ApplyBackground()
    if not backgroundTexture then return end
    local settings = ns:GetModuleSettings("MountPetPhotoStudio")
    local path
    if settings.backgroundChoice == "silvermoon" then
        path = BACKGROUND_PATHS.silvermoon
    elseif settings.backgroundChoice == "custom" then
        path = settings.backgroundPath
    end
    if type(path) == "string" and path:match("%S") then
        backgroundTexture:SetColorTexture(0, 0, 0, 1)
        backgroundTexture:SetTexture(path)
    else
        backgroundTexture:SetTexture(nil)
        backgroundTexture:SetColorTexture(0.055, 0.035, 0.10, 1)
    end
end

local function RefreshScene()
    if not frame then return end
    local settings = ns:GetModuleSettings("MountPetPhotoStudio")
    if not mountEntries or not petEntries or not achievementEntries then RefreshCollections() end

    ApplyBackground()
    companionIcon:SetTexture(nil)
    companionTitle:SetText("")
    companionInfo:SetText("")
    achievementIcon:SetTexture(nil)
    achievementTitle:SetText("")

    local mount = FindByID(mountEntries, settings.selectedMountID)
    local pet = FindByID(petEntries, settings.selectedPetID)
    local achievement = FindByID(achievementEntries, settings.selectedAchievementID)

    local function PositionStandaloneModels()
        playerModel:ClearAllPoints()
        companionModel:ClearAllPoints()
        if settings.companionType == "none" then
            playerModel:SetPoint("TOPLEFT", stage, "TOPLEFT", 0, 0)
            playerModel:SetPoint("BOTTOMRIGHT", stage, "BOTTOMRIGHT", 0, 0)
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
            else
                mountScene:Hide()
                PositionStandaloneModels()
                playerModel:Show()
                companionModel:Show()
                playerModel:ClearModel()
                companionModel:ClearModel()
                SafeCall(playerModel.SetUnit, playerModel, "player")
                companionModel:SetDisplayInfo(mount.displayID)
            end
        else
            mountScene:Hide()
            PositionStandaloneModels()
            playerModel:Show()
            companionModel:Show()
            playerModel:ClearModel()
            companionModel:ClearModel()
            SafeCall(playerModel.SetUnit, playerModel, "player")
            companionModel:SetDisplayInfo(mount.displayID)
        end
        companionIcon:SetTexture(mount.icon)
        companionTitle:SetText(mount.name or "")
        companionInfo:SetText(settings.showCompanionInfo and (mount.description or mount.source or "") or "")
    elseif settings.companionType == "pet" and pet then
        PositionStandaloneModels()
        playerModel:Show()
        playerModel:ClearModel()
        SafeCall(playerModel.SetUnit, playerModel, "player")
        playerModel:SetCamDistanceScale(playerModel.zoomScale or 1)
        companionModel:Show()
        companionModel:ClearModel()
        companionModel:SetCreature(pet.creatureID or 0, pet.displayID)
        companionModel:SetCamDistanceScale(companionModel.zoomScale or 1)
        companionIcon:SetTexture(pet.icon)
        companionTitle:SetText(pet.name or "")
        local petInfo = pet.level and string.format(ns.locale.PHOTO_STUDIO_PET_LEVEL, pet.level) or pet.description or ""
        companionInfo:SetText(settings.showCompanionInfo and petInfo or "")
    else
        PositionStandaloneModels()
        playerModel:Show()
        playerModel:ClearModel()
        SafeCall(playerModel.SetUnit, playerModel, "player")
        playerModel:SetCamDistanceScale(playerModel.zoomScale or 1)
        if settings.companionType == "mount" and mount then
            companionTitle:SetText(mount.name or "")
            companionIcon:SetTexture(mount.icon)
        elseif settings.companionType == "pet" and pet then
            companionTitle:SetText(pet.name or "")
            companionIcon:SetTexture(pet.icon)
        else
            companionTitle:SetText(ns.locale.PHOTO_STUDIO_NO_COMPANION)
        end
    end

    if settings.showAchievement and achievement then
        achievementIcon:SetTexture(achievement.icon)
        achievementTitle:SetText(achievement.name or "")
        achievementIcon:Show()
        achievementTitle:Show()
    else
        achievementIcon:Hide()
        achievementTitle:Hide()
    end
    companionInfo:SetShown(settings.showCompanionInfo and settings.companionType ~= "none")
end

local function GetPickerEntries()
    if pickerType == "mount" then return mountEntries end
    if pickerType == "pet" then return petEntries end
    return achievementEntries
end

local function UpdatePickerRows(offset)
    if not picker then return end
    local rowHeight = 38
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

    local rowHeight = 38
    picker.scrollChild:SetHeight(math.max(1, #pickerMatches * rowHeight))
    picker.scrollFrame:SetVerticalScroll(0)
    picker.resultText:SetText(string.format(ns.locale.PHOTO_STUDIO_RESULT_COUNT, #pickerMatches))
    UpdatePickerRows(0)
end

local function OpenPicker(kind)
    pickerType = kind
    pickerSearch:SetText("")
    picker.tabs.mount:SetText(ns.locale.PHOTO_STUDIO_MODE_MOUNT)
    picker.tabs.pet:SetText(ns.locale.PHOTO_STUDIO_MODE_PET)
    picker.tabs.achievement:SetText(ns.locale.PHOTO_STUDIO_ACHIEVEMENT_TAB)
    picker:SetFrameStrata("FULLSCREEN_DIALOG")
    picker:Show()
    RenderPicker()
end

local function ApplyCameraInput(modelScene)
    modelScene:EnableMouse(true)
    modelScene:EnableMouseWheel(true)
    modelScene:SetScript("OnMouseDown", function(self, button)
        if button ~= "LeftButton" then return end
        self.dragCamera = self:GetActiveCamera()
        self.dragLastX = select(1, GetCursorPosition())
    end)
    modelScene:SetScript("OnMouseUp", function(self)
        self.dragCamera = nil
    end)
    modelScene:SetScript("OnUpdate", function(self)
        if not self.dragCamera or not IsMouseButtonDown("LeftButton") then
            self.dragCamera = nil
            return
        end
        local x = select(1, GetCursorPosition())
        local scale = UIParent:GetEffectiveScale()
        if self.dragCamera.GetYaw and self.dragCamera.SetYaw then
            self.dragCamera:SetYaw(self.dragCamera:GetYaw() + ((x - (self.dragLastX or x)) / scale) * 0.01)
        end
        self.dragLastX = x
    end)
    modelScene:SetScript("OnMouseWheel", function(self, delta)
        local camera = self:GetActiveCamera()
        if camera and camera.ZoomByPercent then camera:ZoomByPercent(-delta * 0.04) end
    end)
end

local function ApplyPlayerModelInput(model)
    model.zoomScale = 1
    model:EnableMouse(true)
    model:EnableMouseWheel(true)
    model:SetScript("OnMouseDown", function(self, button)
        if button == "LeftButton" then
            self.rotating = true
            self.lastCursorX = select(1, GetCursorPosition())
        end
    end)
    model:SetScript("OnMouseUp", function(self) self.rotating = false end)
    model:SetScript("OnUpdate", function(self)
        if self.rotating and IsMouseButtonDown("LeftButton") then
            local x = select(1, GetCursorPosition())
            local scale = UIParent:GetEffectiveScale()
            self:SetFacing((self:GetFacing() or 0) + ((x - (self.lastCursorX or x)) / scale) * 0.01)
            self.lastCursorX = x
        else
            self.rotating = false
        end
    end)
    model:SetScript("OnMouseWheel", function(self, delta)
        self.zoomScale = math.max(0.35, math.min(3, self.zoomScale - delta * 0.1))
        self:SetCamDistanceScale(self.zoomScale)
    end)
end

local function MakeButton(parent, text, width, onClick)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width, 26)
    button:SetText(text)
    button:SetScript("OnClick", onClick)
    return button
end

local function CreatePicker()
    picker = CreateFrame("Frame", "EUTGTPhotoStudioPicker", frame, "BackdropTemplate")
    picker:SetSize(410, 500)
    picker:SetPoint("CENTER")
    picker:SetFrameStrata("FULLSCREEN_DIALOG")
    picker:SetFrameLevel(frame:GetFrameLevel() + 50)
    picker:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    picker:SetBackdropColor(0.035, 0.035, 0.045, 0.98)
    picker:SetBackdropBorderColor(0.2, 0.65, 0.95, 1)

    local close = CreateFrame("Button", nil, picker, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", picker, "TOPRIGHT", -2, -2)
    close:SetScript("OnClick", function() picker:Hide() end)

    picker.tabs = {}
    local tabSpecs = {
        { key = "mount", label = ns.locale.PHOTO_STUDIO_MODE_MOUNT },
        { key = "pet", label = ns.locale.PHOTO_STUDIO_MODE_PET },
        { key = "achievement", label = ns.locale.PHOTO_STUDIO_ACHIEVEMENT_TAB },
    }
    local previous
    for _, spec in ipairs(tabSpecs) do
        local tab = MakeButton(picker, spec.label, 120, function()
            pickerType = spec.key
            pickerSearch:SetText("")
            RenderPicker()
        end)
        if previous then tab:SetPoint("LEFT", previous, "RIGHT", 2, 0)
        else tab:SetPoint("TOPLEFT", picker, "TOPLEFT", 8, -8) end
        picker.tabs[spec.key] = tab
        previous = tab
    end

    pickerSearch = CreateFrame("EditBox", nil, picker, "InputBoxTemplate")
    pickerSearch:SetSize(280, 24)
    pickerSearch:SetPoint("TOPLEFT", picker, "TOPLEFT", 14, -43)
    pickerSearch:SetAutoFocus(false)
    pickerSearch:SetTextInsets(6, 6, 0, 0)
    pickerSearch:SetScript("OnTextChanged", RenderPicker)
    pickerSearch:SetScript("OnEscapePressed", function(self)
        picker:Hide()
        self:ClearFocus()
    end)

    picker.resultText = picker:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    picker.resultText:SetPoint("TOPRIGHT", picker, "TOPRIGHT", -14, -48)

    picker.scrollFrame = CreateFrame("ScrollFrame", nil, picker, "UIPanelScrollFrameTemplate")
    picker.scrollFrame:SetPoint("TOPLEFT", picker, "TOPLEFT", 10, -74)
    picker.scrollFrame:SetPoint("BOTTOMRIGHT", picker, "BOTTOMRIGHT", -30, 12)
    picker.scrollFrame:SetScript("OnVerticalScroll", function(_, offset) UpdatePickerRows(offset) end)
    picker.scrollChild = CreateFrame("Frame", nil, picker.scrollFrame)
    picker.scrollChild:SetSize(365, 1)
    picker.scrollFrame:SetScrollChild(picker.scrollChild)

    for index = 1, 11 do
        local row = CreateFrame("Button", nil, picker.scrollChild)
        row:SetSize(360, 36)
        row:SetPoint("TOPLEFT", picker.scrollChild, "TOPLEFT", 0, -(index - 1) * 38)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(28, 28)
        row.icon:SetPoint("LEFT", row, "LEFT", 3, 0)
        row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        row.label:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
        row.label:SetPoint("RIGHT", row, "RIGHT", -6, 0)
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
    frame:SetAllPoints(UIParent)
    frame:SetFrameStrata("FULLSCREEN_DIALOG")
    frame:SetFrameLevel(50)
    frame:EnableMouse(true)
    frame:Hide()
    frame:SetScript("OnKeyDown", function(self, key)
        if key == "ESCAPE" then
            if picker:IsShown() then picker:Hide() else self:Hide() end
            self:SetPropagateKeyboardInput(false)
        else
            self:SetPropagateKeyboardInput(true)
        end
    end)
    frame:EnableKeyboard(true)
    frame:SetPropagateKeyboardInput(true)

    backgroundTexture = frame:CreateTexture(nil, "BACKGROUND")
    backgroundTexture:SetAllPoints(frame)

    stage = CreateFrame("Frame", nil, frame)
    stage:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -55)
    stage:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 40)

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

    companionIcon = frame:CreateTexture(nil, "OVERLAY")
    companionIcon:SetSize(34, 34)
    companionTitle = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    companionTitle:SetPoint("TOP", frame, "TOP", 14, -17)
    companionIcon:SetPoint("RIGHT", companionTitle, "LEFT", -7, 0)
    companionTitle:SetJustifyH("CENTER")

    companionInfo = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    companionInfo:SetPoint("BOTTOM", frame, "BOTTOM", 0, 48)
    companionInfo:SetWidth(900)
    companionInfo:SetJustifyH("CENTER")
    companionInfo:SetWordWrap(true)

    achievementIcon = frame:CreateTexture(nil, "OVERLAY")
    achievementIcon:SetSize(28, 28)
    achievementIcon:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 24, 48)
    achievementTitle = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    achievementTitle:SetPoint("LEFT", achievementIcon, "RIGHT", 8, 0)

    controls = CreateFrame("Frame", nil, frame)
    controls:SetSize(790, 42)
    controls:SetPoint("BOTTOM", frame, "BOTTOM", 0, 6)
    local characterOnly = MakeButton(controls, ns.locale.PHOTO_STUDIO_MODE_NONE, 120, function()
        ns:GetModuleSettings("MountPetPhotoStudio").companionType = "none"
        RefreshScene()
    end)
    characterOnly:SetPoint("LEFT", controls, "LEFT", 0, 0)
    local mounts = MakeButton(controls, ns.locale.PHOTO_STUDIO_SELECT_MOUNT, 142, function() OpenPicker("mount") end)
    mounts:SetPoint("LEFT", characterOnly, "RIGHT", 5, 0)
    local pets = MakeButton(controls, ns.locale.PHOTO_STUDIO_SELECT_PET, 142, function() OpenPicker("pet") end)
    pets:SetPoint("LEFT", mounts, "RIGHT", 5, 0)
    local achievements = MakeButton(controls, ns.locale.PHOTO_STUDIO_SELECT_ACHIEVEMENT, 150, function() OpenPicker("achievement") end)
    achievements:SetPoint("LEFT", pets, "RIGHT", 5, 0)
    local screenshot = MakeButton(controls, ns.locale.PHOTO_STUDIO_SCREENSHOT, 115, function()
        controls:Hide()
        picker:Hide()
        C_Timer.After(0.15, function()
            if Screenshot then Screenshot() end
            C_Timer.After(0.7, function() if frame and frame:IsShown() then controls:Show() end end)
        end)
    end)
    screenshot:SetPoint("LEFT", achievements, "RIGHT", 5, 0)
    local close = MakeButton(controls, CLOSE, 90, function() frame:Hide() end)
    close:SetPoint("LEFT", screenshot, "RIGHT", 5, 0)

    CreatePicker()
end

function module:GetFrame()
    return frame
end

function module:Toggle()
    local settings = ns:GetModuleSettings("MountPetPhotoStudio")
    if not settings.enabled or not frame then
        ns:SetModuleEnabled("MountPetPhotoStudio", true)
    elseif frame:IsShown() then
        frame:Hide()
    else
        RefreshCollections()
        RefreshScene()
        frame:SetPropagateKeyboardInput(true)
        frame:Show()
    end
end

function module:Open()
    local settings = ns:GetModuleSettings("MountPetPhotoStudio")
    if not settings.enabled or not frame then
        ns:SetModuleEnabled("MountPetPhotoStudio", true)
    elseif frame then
        RefreshCollections()
        RefreshScene()
        frame:SetPropagateKeyboardInput(true)
        frame:Show()
    end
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
end

function module:SetBackgroundChoice(choice)
    if choice ~= "default" and choice ~= "silvermoon" and choice ~= "custom" then return end
    ns:GetModuleSettings("MountPetPhotoStudio").backgroundChoice = choice
    ApplyBackground()
end

function module:Enable()
    local settings = ns:GetModuleSettings("MountPetPhotoStudio")
    if settings.backgroundChoice == nil then
        settings.backgroundChoice = type(settings.backgroundPath) == "string" and settings.backgroundPath:match("%S") and "custom" or "default"
    end
    for key, value in pairs(module.defaults) do
        if settings[key] == nil then settings[key] = value end
    end
    RefreshCollections()
    if not frame then CreateWindow() end
    frame:Show()
    RefreshScene()
    if not module.events then module.events = CreateFrame("Frame") end
    module.events:UnregisterAllEvents()
    for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "NEW_MOUNT_ADDED", "PET_JOURNAL_LIST_UPDATE", "ACHIEVEMENT_EARNED" }) do
        pcall(module.events.RegisterEvent, module.events, event)
    end
    module.events:SetScript("OnEvent", function(_, event)
        RefreshCollections()
        RefreshScene()
    end)
end

function module:Disable()
    if module.events then module.events:UnregisterAllEvents() end
    if frame then frame:Hide() end
end

ns:RegisterModule("MountPetPhotoStudio", module)
