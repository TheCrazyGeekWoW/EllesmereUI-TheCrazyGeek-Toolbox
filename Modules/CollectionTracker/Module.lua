local _, ns = ...

local module = {
    title = ns.locale.MODULE_COLLECTION_TRACKER,
    defaults = {
        enabled = true,
        position = { point = "CENTER", relativePoint = "CENTER", x = 0, y = 190 },
        showWindow = true,
        showMounts = true,
        showPets = true,
        showToys = true,
        lockPosition = false,
        fontSize = 14,
        fontChoice = "__global",
        boldText = false,
    },
}

local WINDOW_WIDTH = 230
local frame
local titleText
local rows = {}
local events

local function GetMountCounts()
    if not (C_MountJournal and C_MountJournal.GetMountIDs and C_MountJournal.GetMountInfoByID) then
        return nil
    end

    local success, mountIDs = pcall(C_MountJournal.GetMountIDs)
    if not success or type(mountIDs) ~= "table" then
        return nil
    end

    local collected, total = 0, 0
    for _, mountID in ipairs(mountIDs) do
        local info = { pcall(C_MountJournal.GetMountInfoByID, mountID) }
        local isCollected = info[12] == true
        local hiddenOnCharacter = info[11] == true
        if info[1] and info[2] and (not hiddenOnCharacter or isCollected) then
            total = total + 1
            if isCollected then collected = collected + 1 end
        end
    end
    return collected, total
end

local function GetPetCounts()
    if not (C_PetJournal and C_PetJournal.GetNumPets) then
        return nil
    end
    local success, total, collected = pcall(C_PetJournal.GetNumPets)
    if not success or type(total) ~= "number" or type(collected) ~= "number" then
        return nil
    end
    return collected, total
end

local function GetToyCounts()
    if not (C_ToyBox and C_ToyBox.GetNumLearnedDisplayedToys and C_ToyBox.GetNumTotalDisplayedToys) then
        return nil
    end
    local learnedOK, collected = pcall(C_ToyBox.GetNumLearnedDisplayedToys)
    local totalOK, total = pcall(C_ToyBox.GetNumTotalDisplayedToys)
    if not learnedOK or not totalOK or type(collected) ~= "number" or type(total) ~= "number" then
        return nil
    end
    return collected, total
end

local function ApplyTextStyle()
    if not titleText then return end
    local settings = ns:GetModuleSettings("CollectionTracker")
    local selectedFont = settings.fontChoice == "__global"
        and EllesmereUI and EllesmereUI.GetFontPath and EllesmereUI.GetFontPath()
        or settings.customFontPath or titleText:GetFont()
    local size = settings.fontSize or module.defaults.fontSize
    local flags = settings.boldText and "THICKOUTLINE" or ""
    titleText:SetFont(selectedFont, math.max(9, math.floor(size * 0.78 + 0.5)), flags)
    for _, row in pairs(rows) do
        row.label:SetFont(selectedFont, size, flags)
        row.count:SetFont(selectedFont, size, flags)
    end
end

local function ApplyLayout()
    if not frame then return end
    local settings = ns:GetModuleSettings("CollectionTracker")
    local visibleRows = {}
    for _, category in ipairs({ "Mounts", "Pets", "Toys" }) do
        local row = rows[category]
        if settings["show" .. category] ~= false then
            visibleRows[#visibleRows + 1] = row
        else
            row.label:Hide()
            row.count:Hide()
        end
    end

    frame:SetWidth(WINDOW_WIDTH)
    frame:SetHeight(34 + #visibleRows * 21)
    for index, row in ipairs(visibleRows) do
        local y = -29 - (index - 1) * 21
        row.label:ClearAllPoints()
        row.label:SetPoint("LEFT", frame, "TOPLEFT", 10, y)
        row.count:ClearAllPoints()
        row.count:SetPoint("RIGHT", frame, "TOPRIGHT", -10, y)
        row.label:Show()
        row.count:Show()
    end
    frame:SetShown(settings.enabled ~= false and settings.showWindow ~= false)
end

local function UpdateCounts()
    if not frame then return end
    local counts = {
        Mounts = { GetMountCounts() },
        Pets = { GetPetCounts() },
        Toys = { GetToyCounts() },
    }
    for category, row in pairs(rows) do
        local value = counts[category]
        local collected, total = value[1], value[2]
        if type(collected) == "number" and type(total) == "number" then
            row.count:SetFormattedText("%d / %d", collected, total)
        else
            row.count:SetText(ns.locale.COLLECTION_TRACKER_LOADING)
        end
    end
end

local function SavePosition()
    local point, _, relativePoint, x, y = frame:GetPoint(1)
    local position = ns:GetModuleSettings("CollectionTracker").position
    position.point = point or "CENTER"
    position.relativePoint = relativePoint or "CENTER"
    position.x, position.y = x or 0, y or 190
end

local function CreateWindow(settings)
    frame = CreateFrame("Frame", "EUTGTCollectionTrackerFrame", UIParent, "BackdropTemplate")
    frame:SetSize(WINDOW_WIDTH, 97)
    frame:SetFrameStrata("MEDIUM")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    frame:SetBackdropColor(0.035, 0.04, 0.045, 0.92)
    frame:SetBackdropBorderColor(0.02, 0.72, 0.94, 0.85)
    frame:SetScript("OnDragStart", function(self)
        if not settings.lockPosition and IsShiftKeyDown() then self:StartMoving() end
    end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SavePosition()
    end)
    frame:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(ns.locale.MODULE_COLLECTION_TRACKER)
        GameTooltip:AddLine(ns.locale.COLLECTION_TRACKER_MOVE_HINT, 0.8, 0.8, 0.8)
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function() GameTooltip:Hide() end)

    titleText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    titleText:SetPoint("TOP", frame, "TOP", 0, -7)
    titleText:SetText(ns.locale.MODULE_COLLECTION_TRACKER:upper())
    titleText:SetTextColor(0.8, 0.85, 0.9)

    local categories = {
        { key = "Mounts", label = ns.locale.COLLECTION_TRACKER_MOUNTS },
        { key = "Pets", label = ns.locale.COLLECTION_TRACKER_PETS },
        { key = "Toys", label = ns.locale.COLLECTION_TRACKER_TOYS },
    }
    for _, category in ipairs(categories) do
        local label = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        label:SetText(category.label)
        label:SetTextColor(0.92, 0.94, 0.98)
        local count = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        count:SetTextColor(0.25, 0.82, 1)
        rows[category.key] = { label = label, count = count }
    end

    local position = settings.position
    frame:SetPoint(position.point, UIParent, position.relativePoint, position.x, position.y)
end

function module:GetFrame()
    return frame
end

function module:SetCategoryVisible(settingName, visible)
    local allowed = { showMounts = true, showPets = true, showToys = true }
    if not allowed[settingName] then return false end
    ns:GetModuleSettings("CollectionTracker")[settingName] = not not visible
    ApplyLayout()
    return true
end

function module:SetPositionLocked(locked)
    ns:GetModuleSettings("CollectionTracker").lockPosition = not not locked
    if ns.RefreshToolboxUnlockElement then ns.RefreshToolboxUnlockElement("CollectionTracker") end
end

function module:SetTextSize(size)
    ns:GetModuleSettings("CollectionTracker").fontSize = math.max(8, math.min(32, math.floor(size + 0.5)))
    ApplyTextStyle()
end

function module:SetFontChoice(choice, fontPath)
    local settings = ns:GetModuleSettings("CollectionTracker")
    settings.fontChoice = choice or "__global"
    settings.customFontPath = settings.fontChoice == "__global" and nil or fontPath
    ApplyTextStyle()
end

function module:SetBoldText(enabled)
    ns:GetModuleSettings("CollectionTracker").boldText = not not enabled
    ApplyTextStyle()
end

function module:Enable()
    local settings = ns:GetModuleSettings("CollectionTracker")
    if type(settings.position) ~= "table" then settings.position = {} end
    for key, value in pairs(module.defaults.position) do
        if settings.position[key] == nil then settings.position[key] = value end
    end
    for key, value in pairs(module.defaults) do
        if key ~= "position" and settings[key] == nil then settings[key] = value end
    end

    if not frame then CreateWindow(settings) end
    ApplyTextStyle()
    ApplyLayout()

    if not events then events = CreateFrame("Frame") end
    events:UnregisterAllEvents()
    events:SetScript("OnEvent", UpdateCounts)
    for _, event in ipairs({
        "PLAYER_ENTERING_WORLD",
        "NEW_MOUNT_ADDED",
        "PET_JOURNAL_LIST_UPDATE",
        "NEW_TOY_ADDED",
        "TOYS_UPDATED",
    }) do
        pcall(events.RegisterEvent, events, event)
    end
    UpdateCounts()
    if ns.RefreshToolboxUnlockElement then ns.RefreshToolboxUnlockElement("CollectionTracker") end
end

function module:Disable()
    if events then events:UnregisterAllEvents() end
    if frame then frame:Hide() end
    if ns.RefreshToolboxUnlockElement then ns.RefreshToolboxUnlockElement("CollectionTracker") end
end

ns:RegisterModule("CollectionTracker", module)
