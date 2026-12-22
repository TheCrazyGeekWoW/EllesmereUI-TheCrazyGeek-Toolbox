local _, ns = ...

local module = {
    title = ns.locale.MODULE_COLLECTION_TRACKER,
    defaults = {
        enabled = true,
        position = { point = "CENTER", relativePoint = "CENTER", x = 0, y = 190 },
        showWindow = true,
        showDataBar = true,
        showTitle = true,
        showMaximum = true,
        showMounts = true,
        showPets = true,
        showToys = true,
        showAchievements = true,
        showTitles = true,
        showExaltedReputations = true,
        showMythicPlusRating = true,
        lockPosition = false,
        fontSize = 14,
        fontChoice = "__global",
        boldText = false,
        titleColorMode = "default",
        titleColor = { r = 0.8, g = 0.85, b = 0.9 },
        labelColorMode = "default",
        labelColor = { r = 0.92, g = 0.94, b = 0.98 },
        numberColorMode = "default",
        numberColor = { r = 0.25, g = 0.82, b = 1 },
        showBorder = true,
        borderColorMode = "custom",
        borderColor = { r = 0.02, g = 0.72, b = 0.94 },
    },
}

local WINDOW_WIDTH = 230
local frame
local titleText
local rows = {}
local events
local currentCounts = {}
local dataRefreshers = {}
local COLLECTION_CATEGORIES = {
    { key = "Mounts", setting = "showMounts", label = ns.locale.COLLECTION_TRACKER_MOUNTS, usesMaximum = true },
    { key = "Pets", setting = "showPets", label = ns.locale.COLLECTION_TRACKER_PETS, usesMaximum = true },
    { key = "Toys", setting = "showToys", label = ns.locale.COLLECTION_TRACKER_TOYS, usesMaximum = true },
    { key = "Achievements", setting = "showAchievements", label = ns.locale.COLLECTION_TRACKER_ACHIEVEMENTS },
    { key = "Titles", setting = "showTitles", label = ns.locale.COLLECTION_TRACKER_TITLES, usesMaximum = true },
    { key = "ExaltedReputations", setting = "showExaltedReputations", label = ns.locale.COLLECTION_TRACKER_EXALTED_REPUTATIONS, usesMaximum = true },
    { key = "MythicPlusRating", setting = "showMythicPlusRating", label = ns.locale.COLLECTION_TRACKER_MYTHIC_PLUS_RATING },
}
local CATEGORY_BY_KEY = {}
for _, category in ipairs(COLLECTION_CATEGORIES) do
    CATEGORY_BY_KEY[category.key] = category
end

local function RefreshDataBars()
    local settings = ns:GetModuleSettings("CollectionTracker")
    for _, callback in ipairs(dataRefreshers) do
        pcall(callback, currentCounts, settings)
    end
end

local function GetMountCounts()
    if not (C_MountJournal and C_MountJournal.GetMountIDs and C_MountJournal.GetMountInfoByID) then
        return nil
    end

    local success, mountIDs = pcall(C_MountJournal.GetMountIDs)
    if not success or type(mountIDs) ~= "table" then
        return nil
    end

    local accountData = ns.db.global.collectionTracker
    if type(accountData) ~= "table" then
        accountData = {}
        ns.db.global.collectionTracker = accountData
    end
    if type(accountData.mountsByCharacter) ~= "table" then
        accountData.mountsByCharacter = {}
    end

    local playerKey = UnitGUID and UnitGUID("player")
    if playerKey then
        local thisCharacter = {}
        for _, mountID in ipairs(mountIDs) do
            local info = { pcall(C_MountJournal.GetMountInfoByID, mountID) }
            if info[1] and info[2] and info[12] == true then
                thisCharacter[mountID] = true
            end
        end
        if #mountIDs > 0 then
            accountData.mountsByCharacter[playerKey] = thisCharacter
        end
    end

    local accountMounts = {}
    for _, characterMounts in pairs(accountData.mountsByCharacter) do
        if type(characterMounts) == "table" then
            for mountID in pairs(characterMounts) do
                accountMounts[mountID] = true
            end
        end
    end

    local collected = 0
    for _ in pairs(accountMounts) do
        collected = collected + 1
    end

    local total = #mountIDs
    if type(C_MountJournal.GetNumMounts) == "function" then
        local totalOK, totalCount = pcall(C_MountJournal.GetNumMounts)
        if totalOK and type(totalCount) == "number" then
            total = totalCount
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

local function GetAchievementScore()
    if type(GetTotalAchievementPoints) ~= "function" then
        return nil
    end
    local success, score = pcall(GetTotalAchievementPoints)
    if not success or type(score) ~= "number" then
        return nil
    end
    return score
end

local function GetMythicPlusRating()
    if not (C_ChallengeMode and type(C_ChallengeMode.GetOverallDungeonScore) == "function") then
        return nil
    end
    local success, rating = pcall(C_ChallengeMode.GetOverallDungeonScore)
    if not success or type(rating) ~= "number" then
        return nil
    end
    return rating
end

local function GetTitleCount()
    if type(GetNumTitles) ~= "function" or type(GetTitleName) ~= "function" or type(IsTitleKnown) ~= "function" then
        return nil
    end
    local success, titleCount = pcall(GetNumTitles)
    if not success or type(titleCount) ~= "number" then
        return nil
    end
    local knownCount, availableCount = 0, 0
    for titleIndex = 1, titleCount do
        local titleOK, titleName = pcall(GetTitleName, titleIndex)
        if titleOK and type(titleName) == "string" and titleName ~= "" then
            availableCount = availableCount + 1
            local knownOK, isKnown = pcall(IsTitleKnown, titleIndex)
            if knownOK and isKnown then knownCount = knownCount + 1 end
        end
    end
    return knownCount, availableCount
end

local function GetExaltedReputationCount()
    if not (C_Reputation and C_Reputation.GetNumFactions and C_Reputation.GetFactionDataByIndex) then
        return nil
    end
    local countOK, factionCount = pcall(C_Reputation.GetNumFactions)
    if not countOK or type(factionCount) ~= "number" then
        return nil
    end

    local exaltedStanding = Enum and Enum.FactionStanding and Enum.FactionStanding.Exalted or 8
    local exaltedCount, availableCount = 0, 0
    for factionIndex = 1, factionCount do
        local factionOK, factionData = pcall(C_Reputation.GetFactionDataByIndex, factionIndex)
        if factionOK and factionData and type(factionData.factionID) == "number" and factionData.factionID > 0
            and (not factionData.isHeader or factionData.isHeaderWithRep) then
            availableCount = availableCount + 1
            if factionData.reaction == exaltedStanding then
                exaltedCount = exaltedCount + 1
            end
        end
    end
    return exaltedCount, availableCount
end

local function FormatCount(counts, showMaximum)
    if not counts or type(counts.collected) ~= "number" then
        return ns.locale.COLLECTION_TRACKER_LOADING
    end
    if showMaximum and type(counts.total) == "number" then
        return string.format("%d / %d", counts.collected, counts.total)
    end
    return tostring(counts.collected)
end

local function ApplyTextStyle()
    if not titleText then return end
    local settings = ns:GetModuleSettings("CollectionTracker")
    local selectedFont = settings.fontChoice == "__global"
        and EllesmereUI and EllesmereUI.GetFontPath and EllesmereUI.GetFontPath()
        or settings.customFontPath or titleText:GetFont()
    local size = settings.fontSize or module.defaults.fontSize
    local flags = settings.boldText and "THICKOUTLINE" or ""
    titleText:SetTextColor(0.8, 0.85, 0.9)
    titleText:SetFont(selectedFont, math.max(9, math.floor(size * 0.78 + 0.5)), flags)
    for _, row in pairs(rows) do
        row.label:SetTextColor(0.92, 0.94, 0.98)
        row.count:SetTextColor(0.25, 0.82, 1)
        row.label:SetFont(selectedFont, size, flags)
        row.count:SetFont(selectedFont, size, flags)
    end
    ns.WindowAppearance:ApplyTextColor(settings, { titleText }, "title")
    for _, row in pairs(rows) do
        ns.WindowAppearance:ApplyTextColor(settings, { row.label }, "label")
        ns.WindowAppearance:ApplyTextColor(settings, { row.count }, "number")
    end
end

local function ApplyLayout()
    if not frame then return end
    local settings = ns:GetModuleSettings("CollectionTracker")
    local visibleRows = {}
    for _, category in ipairs(COLLECTION_CATEGORIES) do
        local row = rows[category.key]
        if settings[category.setting] ~= false then
            visibleRows[#visibleRows + 1] = row
        else
            row.label:Hide()
            row.count:Hide()
        end
    end

    frame:SetWidth(WINDOW_WIDTH)
    local showTitle = settings.showTitle ~= false
    titleText:SetShown(showTitle)
    local frameHeight = (showTitle and 34 or 17) + #visibleRows * 21
    frame:SetHeight(frameHeight)
    local rowAreaTop = showTitle and 25 or 5
    local bottomPadding = 5
    local availableHeight = frameHeight - rowAreaTop - bottomPadding
    local verticalPadding = math.max(0, (availableHeight - #visibleRows * 21) / 2)
    for index, row in ipairs(visibleRows) do
        local y = -(rowAreaTop + verticalPadding + 10.5) - (index - 1) * 21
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
    local mountCollected, mountTotal = GetMountCounts()
    local petCollected, petTotal = GetPetCounts()
    local toyCollected, toyTotal = GetToyCounts()
    local achievementScore = GetAchievementScore()
    local mythicPlusRating = GetMythicPlusRating()
    local titleCount, titleTotal = GetTitleCount()
    local exaltedReputationCount, exaltedReputationTotal = GetExaltedReputationCount()
    currentCounts = {
        Mounts = { collected = mountCollected, total = mountTotal },
        Pets = { collected = petCollected, total = petTotal },
        Toys = { collected = toyCollected, total = toyTotal },
        Achievements = { collected = achievementScore },
        MythicPlusRating = { collected = mythicPlusRating },
        Titles = { collected = titleCount, total = titleTotal },
        ExaltedReputations = { collected = exaltedReputationCount, total = exaltedReputationTotal },
    }

    local settings = ns:GetModuleSettings("CollectionTracker")
    for category, row in pairs(rows) do
        local categoryData = CATEGORY_BY_KEY[category]
        row.count:SetText(FormatCount(currentCounts[category], categoryData.usesMaximum and settings.showMaximum ~= false))
    end
    RefreshDataBars()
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
    ns.WindowAppearance:ApplyBorder(frame, settings, 0.02, 0.72, 0.94, true, 0.85)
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

    for _, category in ipairs(COLLECTION_CATEGORIES) do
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

function module:RegisterDataRefresher(callback)
    if type(callback) == "function" then
        dataRefreshers[#dataRefreshers + 1] = callback
    end
end

function module:GetSummaryText()
    local settings = ns.db and ns:GetModuleSettings("CollectionTracker") or module.defaults
    local segments = {}
    for _, category in ipairs(COLLECTION_CATEGORIES) do
        if settings[category.setting] ~= false then
            local countText = FormatCount(currentCounts[category.key], category.usesMaximum and settings.showMaximum ~= false)
            segments[#segments + 1] = category.label .. " " .. countText
        end
    end
    return table.concat(segments, "  |  ")
end

function module:GetCategoryDataBarText(category)
    local categoryData = CATEGORY_BY_KEY[category]
    if not categoryData then return nil end

    local settings = ns.db and ns:GetModuleSettings("CollectionTracker") or module.defaults
    if settings.enabled == false or settings.showDataBar == false or settings[categoryData.setting] == false then
        return nil
    end

    return categoryData.label, FormatCount(currentCounts[category], categoryData.usesMaximum and settings.showMaximum ~= false)
end

function module:SetDisplayLocation(settingName, enabled)
    if settingName ~= "showWindow" and settingName ~= "showDataBar" then return false end
    ns:GetModuleSettings("CollectionTracker")[settingName] = not not enabled
    ApplyLayout()
    RefreshDataBars()
    if ns.RefreshToolboxUnlockElement then ns.RefreshToolboxUnlockElement("CollectionTracker") end
    return true
end

function module:SetShowMaximum(enabled)
    ns:GetModuleSettings("CollectionTracker").showMaximum = not not enabled
    UpdateCounts()
end

function module:SetTitleVisible(enabled)
    ns:GetModuleSettings("CollectionTracker").showTitle = not not enabled
    ApplyLayout()
end

function module:SetCategoryVisible(settingName, visible)
    local allowed = false
    for _, category in ipairs(COLLECTION_CATEGORIES) do
        if category.setting == settingName then allowed = true; break end
    end
    if not allowed then return false end
    ns:GetModuleSettings("CollectionTracker")[settingName] = not not visible
    ApplyLayout()
    RefreshDataBars()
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

local function ApplyTextSetting(key, value)
    local settings = ns:GetModuleSettings("CollectionTracker")
    settings[key] = value
    ApplyTextStyle()
end

local function ApplyBorderSetting(key, value)
    local settings = ns:GetModuleSettings("CollectionTracker")
    settings[key] = value
    ns.WindowAppearance:ApplyBorder(frame, settings, 0.02, 0.72, 0.94, true, 0.85)
end

function module:SetTitleColorMode(mode) ApplyTextSetting("titleColorMode", mode) end
function module:SetTitleColor(color) ApplyTextSetting("titleColor", color) end
function module:SetLabelColorMode(mode) ApplyTextSetting("labelColorMode", mode) end
function module:SetLabelColor(color) ApplyTextSetting("labelColor", color) end
function module:SetNumberColorMode(mode) ApplyTextSetting("numberColorMode", mode) end
function module:SetNumberColor(color) ApplyTextSetting("numberColor", color) end
function module:SetBorderVisible(visible) ApplyBorderSetting("showBorder", not not visible) end
function module:SetBorderColorMode(mode) ApplyBorderSetting("borderColorMode", mode) end
function module:SetBorderColor(color) ApplyBorderSetting("borderColor", color) end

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
    ns.WindowAppearance:ApplyBorder(frame, settings, 0.02, 0.72, 0.94, true, 0.85)
    ApplyLayout()

    if not events then events = CreateFrame("Frame") end
    events:UnregisterAllEvents()
    events:SetScript("OnEvent", function(_, event)
        UpdateCounts()
        if event == "PLAYER_ENTERING_WORLD" and C_Timer and C_Timer.After then
            C_Timer.After(1, UpdateCounts)
        end
    end)
    for _, event in ipairs({
        "PLAYER_ENTERING_WORLD",
        "NEW_MOUNT_ADDED",
        "PET_JOURNAL_LIST_UPDATE",
        "NEW_TOY_ADDED",
        "TOYS_UPDATED",
        "ACHIEVEMENT_EARNED",
        "KNOWN_TITLES_UPDATE",
        "UPDATE_FACTION",
        "MAJOR_FACTION_RENOWN_LEVEL_CHANGED",
        "CHALLENGE_MODE_COMPLETED",
        "CHALLENGE_MODE_COMPLETED_REWARDS",
        "MYTHIC_PLUS_NEW_WEEKLY_RECORD",
    }) do
        pcall(events.RegisterEvent, events, event)
    end
    UpdateCounts()
    if ns.RefreshToolboxUnlockElement then ns.RefreshToolboxUnlockElement("CollectionTracker") end
end

function module:Disable()
    if events then events:UnregisterAllEvents() end
    if frame then frame:Hide() end
    RefreshDataBars()
    if ns.RefreshToolboxUnlockElement then ns.RefreshToolboxUnlockElement("CollectionTracker") end
end

ns:RegisterModule("CollectionTracker", module)
