local _, ns = ...

-- Stable personal reminders are limited to items confirmed in game.

ns.EquipmentReminderCatalog = {
    [65274] = { categories = { "TELEPORT" }, alertMode = "WHEN_EQUIPPED" }, -- Cape of Coordination
    [40585] = { categories = { "TELEPORT" }, alertMode = "WHEN_EQUIPPED" }, -- Signet of the Kirin Tor
    [144392] = { categories = { "TELEPORT" }, alertMode = "WHEN_EQUIPPED" }, -- Pugilist's Powerful Punching Ring (Horde)
    [103678] = { categories = { "TELEPORT" }, alertMode = "WHEN_EQUIPPED" }, -- Artifact Lost in Time
    [235499] = { categories = { "PERSONAL_EQUIPMENT" }, alertMode = "WHEN_EQUIPPED" }, -- Reshii Wraps
}
