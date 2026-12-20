local _, ns = ...

-- Stable personal reminders are limited to items confirmed in game.

ns.EquipmentReminderCatalog = {
    [65274] = { categories = { "TELEPORT" }, alertMode = "WHEN_EQUIPPED" }, -- Cape of Coordination
    [103678] = { categories = { "TELEPORT" }, alertMode = "WHEN_EQUIPPED" }, -- Artifact Lost in Time
}
