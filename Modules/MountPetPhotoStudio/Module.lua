local _, ns = ...

local module = {
    title = ns.locale.MODULE_MOUNT_PET_PHOTO_STUDIO,
    defaults = {
        enabled = false,
        position = { point = "CENTER", relativePoint = "CENTER", x = 0, y = 0 },
        width = 820,
        height = 520,
        companionType = "none",
        mountIndex = 1,
        petIndex = 1,
        showCompanionInfo = true,
        showAchievementPoints = true,
    },
}

local frame
local playerModel
local companionModel
local companionTitle
local companionInfo
local achievementText
local modeText
local selectionText
local searchBox
local mountEntries
local petEntries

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
        local info = { pcall(C_MountJournal.GetMountInfoByID, mountID) }
        if info[1] and info[2] and info[12] == true then
            local displayID, description, source = SafeCall(C_MountJournal.GetMountInfoExtraByID, mountID)
            if not displayID and C_MountJournal.GetMountAllCreatureDisplayInfoByID then
                local allDisplays = SafeCall(C_MountJournal.GetMountAllCreatureDisplayInfoByID, mountID)
                if type(allDisplays) == "table" then
                    local first = allDisplays[1]
                    displayID = type(first) == "table" and (first.creatureDisplayID or first.creatureDisplayInfoID or first.displayID) or first
                end
            end
            if type(displayID) == "number" then
                entries[#entries + 1] = {
                    id = mountID,
                    name = info[2],
                    displayID = displayID,
                    source = source,
                    description = description,
                }
            end
        end
    end
    table.sort(entries, function(a, b) return (a.name or "") < (b.name or "") end)
    return entries
end

local function BuildPetEntries()
    local entries = {}
    if not (C_PetJournal and C_PetJournal.GetOwnedPetIDs) then return entries end
    local petIDs = SafeCall(C_PetJournal.GetOwnedPetIDs)
    if type(petIDs) ~= "table" then return entries end

    for _, petID in ipairs(petIDs) do
        local info = SafeCall(C_PetJournal.GetPetInfoTableByPetID, petID)
        if type(info) == "table" and type(info.speciesID) == "number" then
            local displayID = info.displayID
            local creatureID = info.creatureID
            if type(displayID) == "number" then
                entries[#entries + 1] = {
                    id = petID,
                    name = info.customName or info.name or tostring(info.speciesID),
                    speciesName = info.name,
                    displayID = displayID,
                    creatureID = creatureID,
                    level = info.petLevel,
                    description = info.description,
                }
            end
        end
    end
    table.sort(entries, function(a, b) return (a.name or "") < (b.name or "") end)
    return entries
end

local function GetSelectedEntry(settings)
    if module.searchNoMatch then return nil end
    if settings.companionType == "mount" then
        if #mountEntries == 0 then return nil end
        settings.mountIndex = ((settings.mountIndex or 1) - 1) % #mountEntries + 1
        return mountEntries[settings.mountIndex]
    elseif settings.companionType == "pet" then
        if #petEntries == 0 then return nil end
        settings.petIndex = ((settings.petIndex or 1) - 1) % #petEntries + 1
        return petEntries[settings.petIndex]
    end
end

local function RefreshScene()
    if not frame then return end
    local settings = ns:GetModuleSettings("MountPetPhotoStudio")
    if mountEntries == nil then mountEntries = BuildMountEntries() end
    if petEntries == nil then petEntries = BuildPetEntries() end

    playerModel:ClearModel()
    local playerLoaded = SafeCall(playerModel.SetUnit, playerModel, "player")
    if playerLoaded == false then
        companionInfo:SetText(ns.locale.PHOTO_STUDIO_PLAYER_MODEL_FAILED)
    end
    playerModel:SetCamDistanceScale(1)
    playerModel:SetRotation(0)

    companionModel:ClearModel()
    local entry = GetSelectedEntry(settings)
    if settings.companionType == "mount" then
        modeText:SetText(ns.locale.PHOTO_STUDIO_MODE_MOUNT)
        if entry then
            companionModel:SetDisplayInfo(entry.displayID)
        end
    elseif settings.companionType == "pet" then
        modeText:SetText(ns.locale.PHOTO_STUDIO_MODE_PET)
        if entry then
            companionModel:SetCreature(entry.creatureID or 0, entry.displayID)
        end
    else
        modeText:SetText(ns.locale.PHOTO_STUDIO_MODE_NONE)
    end
    companionModel:SetCamDistanceScale(settings.companionType == "pet" and 1.8 or 1.2)
    companionModel:SetRotation(0)

    if entry then
        companionTitle:SetText(entry.name or "")
        selectionText:SetText(string.format(ns.locale.PHOTO_STUDIO_SELECTION_COUNT,
            settings.companionType == "mount" and (settings.mountIndex or 1) or (settings.petIndex or 1),
            settings.companionType == "mount" and #mountEntries or #petEntries))
        local infoLine = ""
        if settings.showCompanionInfo then
            if settings.companionType == "pet" and entry.level then
                infoLine = string.format(ns.locale.PHOTO_STUDIO_PET_LEVEL, entry.level)
            elseif settings.companionType == "mount" then
                infoLine = entry.description or entry.source or ""
            end
        end
        companionInfo:SetText(settings.showCompanionInfo and infoLine or "")
        companionModel:Show()
    else
        local entries = settings.companionType == "mount" and mountEntries or petEntries
        local emptyMessage = settings.companionType == "none" and ns.locale.PHOTO_STUDIO_NO_COMPANION
            or (module.searchNoMatch and ns.locale.PHOTO_STUDIO_NO_MATCH)
            or (#entries == 0 and ns.locale.PHOTO_STUDIO_NO_ENTRIES)
            or ns.locale.PHOTO_STUDIO_NO_ENTRIES
        companionTitle:SetText(emptyMessage)
        selectionText:SetText("0 / 0")
        companionInfo:SetText("")
        companionModel:Hide()
    end

    local score = SafeCall(GetTotalAchievementPoints)
    achievementText:SetText(settings.showAchievementPoints and score
        and string.format(ns.locale.PHOTO_STUDIO_ACHIEVEMENT_SCORE, score) or "")
    achievementText:SetShown(settings.showAchievementPoints and score ~= nil)
    companionInfo:SetShown(settings.showCompanionInfo and entry ~= nil)
end

local function SavePosition()
    local point, _, relativePoint, x, y = frame:GetPoint(1)
    local settings = ns:GetModuleSettings("MountPetPhotoStudio")
    settings.position = { point = point or "CENTER", relativePoint = relativePoint or "CENTER", x = x or 0, y = y or 0 }
    settings.width, settings.height = frame:GetSize()
end

local function SetMode(mode)
    local settings = ns:GetModuleSettings("MountPetPhotoStudio")
    settings.companionType = mode
    module.searchNoMatch = false
    local entries, key
    if mode == "mount" then entries, key = mountEntries, "mountIndex"
    elseif mode == "pet" then entries, key = petEntries, "petIndex" end
    local query = (module.searchFilter or ""):lower()
    if entries and key and query ~= "" then
        module.searchNoMatch = #entries > 0
        for index, entry in ipairs(entries) do
            if (entry.name or ""):lower():find(query, 1, true) then
                settings[key] = index
                module.searchNoMatch = false
                break
            end
        end
    end
    RefreshScene()
end

local function CycleSelection(direction)
    local settings = ns:GetModuleSettings("MountPetPhotoStudio")
    local entries, key
    if settings.companionType == "mount" then
        entries, key = mountEntries, "mountIndex"
    elseif settings.companionType == "pet" then
        entries, key = petEntries, "petIndex"
    else
        return
    end
    local query = (module.searchFilter or ""):lower()
    local filtered = {}
    for index, entry in ipairs(entries) do
        if query == "" or (entry.name or ""):lower():find(query, 1, true) then
            filtered[#filtered + 1] = index
        end
    end
    if #filtered == 0 then return end
    local current = 1
    for filteredIndex, entryIndex in ipairs(filtered) do
        if entryIndex == (settings[key] or 1) then current = filteredIndex; break end
    end
    local nextIndex = ((current - 1 + direction) % #filtered) + 1
    settings[key] = filtered[nextIndex]
    RefreshScene()
end

local function RotateModel(model, delta)
    model:SetFacing((model:GetFacing() or 0) + delta)
end

local function EnableModelControls(model)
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
            RotateModel(self, (x - (self.lastCursorX or x)) / scale * 0.012)
            self.lastCursorX = x
        else
            self.rotating = false
        end
    end)
end

local function MakeButton(parent, text, width, onClick)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width, 24)
    button:SetText(text)
    button:SetScript("OnClick", onClick)
    return button
end

local function CreateWindow(settings)
    frame = CreateFrame("Frame", "EUTGTMountPetPhotoStudioFrame", UIParent, "BackdropTemplate")
    frame:SetSize(settings.width or 820, settings.height or 520)
    frame:SetResizeBounds(620, 380, 1400, 900)
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:SetResizable(true)
    frame:EnableMouse(true)
    frame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    frame:SetBackdropColor(0.025, 0.03, 0.04, 0.96)
    frame:SetBackdropBorderColor(0.1, 0.72, 0.95, 1)
    frame:SetScript("OnMouseDown", function(self, button)
        if button == "LeftButton" and IsShiftKeyDown() then self:StartMoving() end
    end)
    frame:SetScript("OnMouseUp", function(self)
        self:StopMovingOrSizing()
        SavePosition()
    end)
    frame:SetScript("OnSizeChanged", function(self, width, height)
        local settingsNow = ns:GetModuleSettings("MountPetPhotoStudio")
        settingsNow.width, settingsNow.height = width, height
    end)

    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOP", frame, "TOP", 0, -12)
    title:SetText(ns.locale.MODULE_MOUNT_PET_PHOTO_STUDIO)

    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -3, -3)
    close:SetScript("OnClick", function() frame:Hide() end)

    local top = MakeButton(frame, ns.locale.PHOTO_STUDIO_MODE_NONE, 110, function() SetMode("none") end)
    top:SetPoint("TOPLEFT", frame, "TOPLEFT", 20, -42)
    local mount = MakeButton(frame, ns.locale.PHOTO_STUDIO_MODE_MOUNT, 110, function() SetMode("mount") end)
    mount:SetPoint("LEFT", top, "RIGHT", 8, 0)
    local pet = MakeButton(frame, ns.locale.PHOTO_STUDIO_MODE_PET, 110, function() SetMode("pet") end)
    pet:SetPoint("LEFT", mount, "RIGHT", 8, 0)
    modeText = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    modeText:SetPoint("LEFT", pet, "RIGHT", 16, 0)

    searchBox = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
    searchBox:SetSize(190, 24)
    searchBox:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -42, -42)
    searchBox:SetAutoFocus(false)
    searchBox:SetTextInsets(6, 6, 0, 0)
    searchBox:SetText(ns.locale.PHOTO_STUDIO_SEARCH)
    searchBox:SetScript("OnEditFocusGained", function(self)
        if self:GetText() == ns.locale.PHOTO_STUDIO_SEARCH then self:SetText("") end
    end)
    searchBox:SetScript("OnEditFocusLost", function(self)
        if self:GetText() == "" then
            self:SetText(ns.locale.PHOTO_STUDIO_SEARCH)
            module.searchFilter = ""
        end
    end)
    searchBox:SetScript("OnTextChanged", function(self, userInput)
        if not userInput then return end
        local query = self:GetText()
        module.searchFilter = query == ns.locale.PHOTO_STUDIO_SEARCH and "" or query
        local settings = ns:GetModuleSettings("MountPetPhotoStudio")
        local entries, key
        if settings.companionType == "mount" then entries, key = mountEntries, "mountIndex"
        elseif settings.companionType == "pet" then entries, key = petEntries, "petIndex" end
        if entries and #entries > 0 then
            local search = module.searchFilter:lower()
            local found
            for index, entry in ipairs(entries) do
                if search == "" or (entry.name or ""):lower():find(search, 1, true) then
                    settings[key] = index
                    found = true
                    break
                end
            end
            module.searchNoMatch = not found
        elseif entries then
            module.searchNoMatch = false
        end
        RefreshScene()
    end)

    local scene = CreateFrame("Frame", nil, frame)
    scene:SetPoint("TOPLEFT", frame, "TOPLEFT", 12, -76)
    scene:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -12, 42)

    playerModel = CreateFrame("DressUpModel", nil, scene)
    playerModel:SetPoint("TOPLEFT", scene, "TOPLEFT", 0, 0)
    playerModel:SetPoint("BOTTOMRIGHT", scene, "BOTTOM", -4, 0)
    playerModel:SetKeepModelOnHide(true)
    EnableModelControls(playerModel)
    playerModel.zoomScale = 1
    playerModel:SetScript("OnMouseWheel", function(self, delta)
        self.zoomScale = math.max(0.4, math.min(2.5, self.zoomScale - delta * 0.1))
        self:SetCamDistanceScale(self.zoomScale)
    end)

    companionModel = CreateFrame("PlayerModel", nil, scene)
    companionModel:SetPoint("TOPLEFT", scene, "TOP", 4, 0)
    companionModel:SetPoint("BOTTOMRIGHT", scene, "BOTTOMRIGHT", 0, 0)
    companionModel:SetKeepModelOnHide(true)
    EnableModelControls(companionModel)
    companionModel.zoomScale = 1.2
    companionModel:SetScript("OnMouseWheel", function(self, delta)
        self.zoomScale = math.max(0.4, math.min(3, self.zoomScale - delta * 0.1))
        self:SetCamDistanceScale(self.zoomScale)
    end)

    local characterLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    characterLabel:SetPoint("BOTTOM", playerModel, "BOTTOM", 0, 4)
    characterLabel:SetText(UnitName("player") or "")
    companionTitle = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    companionTitle:SetPoint("BOTTOM", companionModel, "BOTTOM", 0, 4)
    companionInfo = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    companionInfo:SetPoint("BOTTOM", companionTitle, "TOP", 0, 4)
    companionInfo:SetWidth(300)
    companionInfo:SetWordWrap(true)
    companionInfo:SetJustifyH("CENTER")
    companionInfo:SetTextColor(0.8, 0.85, 0.9)
    selectionText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    selectionText:SetPoint("BOTTOM", companionModel, "BOTTOM", 0, 23)

    achievementText = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    achievementText:SetPoint("TOPLEFT", scene, "TOPLEFT", 10, -10)

    local previous = MakeButton(frame, "<", 32, function() CycleSelection(-1) end)
    previous:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -92, 10)
    local nextButton = MakeButton(frame, ">", 32, function() CycleSelection(1) end)
    nextButton:SetPoint("LEFT", previous, "RIGHT", 6, 0)
    local hint = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    hint:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 14, 15)
    hint:SetText(ns.locale.PHOTO_STUDIO_HINT)
    hint:SetTextColor(0.75, 0.75, 0.8)

    local resize = CreateFrame("Button", nil, frame)
    resize:SetSize(18, 18)
    resize:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2)
    resize:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    resize:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    resize:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    resize:SetScript("OnMouseDown", function() frame:StartSizing("BOTTOMRIGHT") end)
    resize:SetScript("OnMouseUp", function() frame:StopMovingOrSizing(); SavePosition() end)

    local position = settings.position or module.defaults.position
    frame:SetPoint(position.point or "CENTER", UIParent,
        position.relativePoint or "CENTER", position.x or 0, position.y or 0)
    frame:Hide()
end

function module:GetFrame()
    return frame
end

function module:Toggle()
    if not frame or not ns:GetModuleSettings("MountPetPhotoStudio").enabled then
        self:Open()
    elseif frame:IsShown() then
        frame:Hide()
    else
        RefreshScene()
        frame:Show()
    end
end

function module:Open()
    local settings = ns:GetModuleSettings("MountPetPhotoStudio")
    if not settings.enabled or not frame then
        ns:SetModuleEnabled("MountPetPhotoStudio", true)
    elseif frame then
        RefreshScene()
        frame:Show()
    end
end

function module:SetShowCompanionInfo(enabled)
    ns:GetModuleSettings("MountPetPhotoStudio").showCompanionInfo = not not enabled
    RefreshScene()
end

function module:SetShowAchievementPoints(enabled)
    ns:GetModuleSettings("MountPetPhotoStudio").showAchievementPoints = not not enabled
    RefreshScene()
end

function module:Enable()
    local settings = ns:GetModuleSettings("MountPetPhotoStudio")
    for key, value in pairs(module.defaults) do
        if settings[key] == nil then settings[key] = value end
    end
    if not frame then CreateWindow(settings) end
    frame:Show()
    RefreshScene()
    if not module.events then module.events = CreateFrame("Frame") end
    module.events:UnregisterAllEvents()
    for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "UNIT_MODEL_CHANGED", "NEW_MOUNT_ADDED", "PET_JOURNAL_LIST_UPDATE", "ACHIEVEMENT_EARNED" }) do
        pcall(module.events.RegisterEvent, module.events, event)
    end
    module.events:SetScript("OnEvent", function(_, event, unit)
        if event == "PLAYER_ENTERING_WORLD" or event == "NEW_MOUNT_ADDED" or event == "PET_JOURNAL_LIST_UPDATE" then
            mountEntries = BuildMountEntries()
            petEntries = BuildPetEntries()
            module.searchNoMatch = false
        end
        if event ~= "UNIT_MODEL_CHANGED" or unit == "player" then RefreshScene() end
    end)
end

function module:Disable()
    if module.events then module.events:UnregisterAllEvents() end
    if frame then frame:Hide() end
end

ns:RegisterModule("MountPetPhotoStudio", module)
