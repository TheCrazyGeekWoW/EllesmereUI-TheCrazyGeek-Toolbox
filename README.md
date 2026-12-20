# EllesmereUI TheCrazyGeek Toolbox

An independent World of Warcraft Retail addon by TheCrazyGeek. EllesmereUI integration is optional: the core and modules do not depend on EllesmereUI, and no original EllesmereUI files are modified.

[View the Toolbox on CurseForge](https://www.curseforge.com/wow/addons/ellesmereui-thecrazygeek-toolbox/preview)

## Follow TheCrazyGeek

- **[Twitch](https://www.twitch.tv/thecrazygeektv)** — Join me live and ask questions about the Toolbox.
- **[YouTube](https://www.youtube.com/@TheCrazyGeek)** — Watch my World of Warcraft videos.

[X (Twitter)](https://x.com/TheCrazyGeekWoW) · [Instagram](https://www.instagram.com/thecrazygeektv/) · [TikTok](https://www.tiktok.com/@thecrazygeektv) · [Snapchat](https://www.snapchat.com/@thecrazygeektv)

## Beta branch 1.1.0-beta.23

This branch includes the five established Toolbox modules and the **Equipment Reminder** beta feature. Equipment Reminder is loaded from `Modules/EquipmentReminder/ItemCatalog.lua` and `Modules/EquipmentReminder/Module.lua`, is listed in the addon `.toc`, and can be enabled in the Toolbox settings or with `/eutgt on EquipmentReminder`. The `main` branch remains the separate stable release and does not include this beta feature.

## Official roadmap

The approved roadmap now contains these six modules:

1. **Health Pourcent** — initial priority.
2. **Advanced World Map** — adaptation of ElvUI's corresponding feature for EllesmereUI.
3. **War Mode Status** — display and interaction with War Mode state.
4. **Collection Tracker** — counters for collected mounts, pets, and toys.
5. **Photo Studio** — a character photo studio with a mount or pet, or without a companion, with optional information and achievement displays.
6. **Equipment Reminder** — beta alerts for temporarily equipped utility equipment, contextual raid requirements, group equipment checks, and user-added equipment.

## Module status

| Module | Status | Enabled by default |
| --- | --- | --- |
| Health Pourcent | Implemented and validated in game | Yes |
| Advanced World Map | Implemented and validated in game | No |
| War Mode Status | Implemented, pending in-game validation | Yes |
| Collection Tracker | Implemented, pending in-game validation | Yes |
| Photo Studio | Implemented, pending in-game validation | No |
| Equipment Reminder | Beta implementation; pending in-game validation | No |

Equipment Reminder is a beta feature. Any CurseForge release containing it must use the **Beta** release type. No CurseForge release has been published for this beta branch.

### Equipment Reminder (Beta)

Enable it from the Toolbox settings or with `/eutgt on EquipmentReminder`. Its alert window is hidden when there is nothing to report. It scans character equipment slots only; items in bags and profession equipment slots do not create alerts. Fishing poles are detected from the equipped weapon's item class and subclass rather than localized item names. The supplied preliminary catalog is bundled as Lua data; its entries remain beta candidates and have not all been confirmed in game.

![Equipment Reminder displaying tracked equipment icons in its on-screen alert.](Docs/Screenshots/equipment-reminder.png)

The settings page gives announcement text, custom items, and individual ItemID overrides their own sections. It independently enables the 13 equipment categories, adds or removes custom equippable ItemIDs, and adjusts icon size, spacing, layout, transparency, alert summaries, and visibility of the equipment-set button. Item icons have no colored glow. Left-clicking an equipped item in the Teleportation Equipment or Teleportation Tabards category uses it through WoW's secure item action outside combat. For contextual raid equipment alerts, two small action icons appear beside the item: refresh to inspect group equipment, or announce players confirmed missing that item after the inspection finishes. The equipment-set button is shown by default whenever alerts are visible. It uses the character's remembered Blizzard equipment set when available and re-equips it out of combat. If no set is configured, the button shows a warning icon; hover or click it to see a message explaining how to create and assign a default set to the current specialization. The button can be hidden in settings. The remembered set is stored per character and refreshed when a set becomes fully equipped or the specialization changes. Hover summaries show the item name and relevant alert status without Blizzard's detailed item tooltip. The window can be moved with **Shift and drag** or EllesmereUI Unlock Mode. Its position and preferences are saved in `EUTGTDB.modules.EquipmentReminder`.

Contextual missing-item alerts currently cover Reshii Wraps in Manaforge Omega, Ashjra'kamas during the configured Carapace of N'Zoth and N'Zoth encounters, and Onyxia Scale Cloak during Nefarian. Hover these item icons to see confirmed group members missing that item; unverified members are listed separately. The refresh and announce buttons appear beside each tracked item icon while grouped. Manual refresh checks all tracked raid items outside combat, even before an encounter begins or when automatic group inspection is disabled, and reports when the inspection completes. The announce button reports confirmed missing players for the clicked item after inspection completes. These legacy associations and the item effects in the bundled candidate catalog need in-game confirmation; catalog raid entries without a verified context rule are not treated as mandatory requirements. Automatic group equipment inspection runs in a throttled out-of-combat queue when the group enters a relevant raid. The inspection request follows the unit-token flow used by Blizzard/EllesmereUI inspect code, with a GUID fallback for API variations; each request has a timeout so a missing response cannot stall the scan, and equipment IDs are read from inspected item links; unreadable equipment remains unknown rather than being reported as missing. Cached results are used when a boss encounter begins, since inspection is restricted during combat. An unknown inspection is never counted as a confirmed missing player. Use **Refresh group inspection** after another player's equipment may have changed, since the game does not provide this addon a reliable equipment-change event for other players. Manual group announcements are unavailable during combat. Click a required-item icon to equip it from the bags while out of combat. Use `/eutgt equipment announce` to manually announce confirmed missing players. Automatic announcements and Instance Chat, Raid Chat, and Raid Warning destinations have independent options; raid-warning messages require leader or assistant permission. Blizzard chat lockdown suppresses addon announcements. Announcements use the current namespaced chat API with the legacy global function as a compatibility fallback.

WoW only exposes inspected equipment for group members the client can currently inspect, generally players nearby. The manual scan reports how many members remain unverified; they are never treated as confirmed missing players. Move closer to them and refresh the scan.

The per-item announce button reuses the latest completed group inspection for 60 seconds. After that, it only inspects members who are still unverified and have become inspectable; it reuses prior results for everyone else. **Refresh group** always forces a full scan when equipment may have changed.

Custom items are validated against the Retail item API and added after their item data finishes loading. Names, links, and icons come from the game client. The module uses Blizzard APIs directly and remains functional without EllesmereUI; the optional EllesmereUI settings and Unlock Mode integrations do not change EllesmereUI files.

This beta has not been validated in game. In particular, test item metadata/cache behavior, inventory alerts, click-to-equip out of combat, the exact raid contexts, inspect reachability and refresh behavior, channel permissions, and chat lockdown before considering a release.

### Health Pourcent

![Health Pourcent showing the target's health at 100%.](Docs/Screenshots/health-pourcent.png)

Window appearance settings include the text color, class-color selection, and the original thin window border with configurable color. The original health-percentage threshold colors remain available as the default text mode; choose a custom color or the character's class color to replace them.

Custom color swatches are inset within the settings panel so they remain inside its visible frame.

Displays the target's health percentage in a compact 72 × 36 pixel window, sized to fit values such as **100%**. The text is bold by default. A native WoW color curve keeps the text white at 40% and above, orange from 20% to below 40%, and red below 20%, including when target health is restricted during combat. The EllesmereUI Toolbox settings control text size (8–48), font, normal/bold style, window resizing lock, position lock, and the background/border. Drag the lower-right corner to resize it up to 320 × 160 pixels; its chosen size is saved. Hold **Shift and drag** to move the window; its position is saved. **Lock Health window position** prevents moving it. It does not change text on Blizzard or EllesmereUI unit frames.

### Advanced World Map

![Advanced World Map resized with its lower-right resize handle visible.](Docs/Screenshots/advanced-world-map.png)

The map window and its Toolbox border accents use the current character's class color.

Provides a standalone skin for the Blizzard map, with a dark panel, cyan accents, and visual styling for navigation and quest panels. Native map interactions are preserved. Resize the map by dragging the larger cyan-outlined lower-right corner handle or with the width and height sliders on the Advanced World Map settings page; the grip is rechecked whenever the map opens, and the Blizzard map layout callback is refreshed so the inner map canvas resizes with the window. Chosen dimensions are saved and reapplied after the map and its UI layout finish loading, including after a reload or login. Resizing a maximized map switches its frame directly to windowed layout without invoking the minimize button's display-state toggle. Skinning skips Blizzard elements that do not expose frame regions. The module is disabled by default to avoid overlapping with the World Map skin in EllesmereUI Blizzard Skins+.

Before enabling it, disable the EllesmereUI Blizzard Skins+ World Map skin if it is in use. Then enable the module with `/eutgt on AdvancedWorldMap` and disable it with `/eutgt off AdvancedWorldMap`.

### Warmode

![The standalone Warmode window and its DataBars source showing Off.](Docs/Screenshots/warmode.png)

The standalone Warmode window can use default status colors, a custom text color, or the character's class color. Its thin border can be shown or hidden and use a default, custom, or class color.

Displays **On** in green or **Off** in red in a separate window. It opens on the minimum size of 100 × 38 pixels; sizes and position are saved, and the previous default size is migrated to the new minimum. Hover for details about its state, area restrictions, and any reward bonus. A click opens Blizzard's player spells window on the Talents tab containing its War Mode control, loading that interface when needed. Addons cannot reliably switch this restricted Blizzard state directly; this follows the same supported interaction used by ElvUI's War Mode data text. Change the state with Blizzard's **War Mode** control there. Hold **Shift and drag** to move the window; drag the lower-right corner to resize it. Resizing is unlocked by default. The EllesmereUI Toolbox options can show or hide the standalone window, DataBars entry, and Chat sidebar button independently, and adjust window text size, font, normal/bold style, and movement lock. **Lock Warmode window position** prevents moving it. The **Lock Warmode window size** option prevents resizing while leaving movement enabled. Without EllesmereUI, use `/eutgt locksize on` or `/eutgt locksize off`.

When EllesmereUI DataBars is installed, add a **Broker Plugin** block and select **TCG Toolbox: Warmode** to show the current On/Off state in a data bar; click it to open Blizzard's War Mode control. When EllesmereUI Chat is installed, **Warmode** is included in Chat's **Sidebar Icons** visibility and ordering menu. Its On/Off button appears in the chat sidebar and opens the same control. The standalone window, DataBars entry, and Chat sidebar button all use this route. Both integrations are optional and do not modify EllesmereUI files. Chat sidebar integration uses available EllesmereUI Chat internal hooks and gracefully retains the Toolbox visibility option if those hooks change. The module is enabled by default; resizing, position locks, and the three display locations are pending in-game validation.

### Collection Tracker

![Collection Tracker showing mounts, pets, toys, and achievement points.](Docs/Screenshots/collection-tracker.png)

In the French interface, the account achievement score row is labeled **Hauts faits**; the new character counters are **Titres** and **Réputations exaltées**.

To display collection counts in EllesmereUI DataBars, enable **Show Collection Tracker in DataBars** and add a **Broker Plugin** block. Select **TCG Toolbox: Collection Tracker** for all enabled categories, or an individual source: **TCG Toolbox: Mounts**, **TCG Toolbox: Pets**, **TCG Toolbox: Titles**, or **TCG Toolbox: Exalted Reputations**. Each category can be shown or hidden independently in the Collection Tracker options. The maximum-count option applies to mounts, pets, toys, titles, and exalted reputations. Title totals count valid title IDs returned by WoW; reputation totals count the faction entries currently exposed by WoW's reputation API, so collapsed categories can affect that total. The integration retries registration when LibDataBroker becomes available. Existing DataBars blocks using the former `TheCrazyGeek Toolbox: ...` source names must be changed to the corresponding `TCG Toolbox: ...` source.

![A mount count shown in an EllesmereUI DataBars Broker Plugin block.](Docs/Screenshots/collection-databars.png)

The standalone Collection Tracker window has separate color settings for its title, collection labels, and numbers. Each can use the default, a custom color, or the character's class color. Its thin border can be shown or hidden and use a default, custom, or class color. Its collection rows are vertically centered in the window.

Shows the collected and total counts for mounts, pets, toys, titles, and exalted reputations, plus the account achievement score, in a standalone window and an optional EllesmereUI DataBars Broker Plugin. The window title can be hidden independently. The **Show maximum collection counts** option controls whether supported categories show `collected / maximum` or only the collected count; achievement score remains a single number. Title totals count valid title IDs returned by WoW. Reputation totals count the faction entries currently exposed by WoW's reputation API, so collapsed categories can affect that total. The options page can independently hide each category and display, lock the window position, choose a font and text size, and switch between normal and bold text. Hold **Shift and drag** to move the window, or move it through EllesmereUI Unlock Mode. The score uses Blizzard's `GetTotalAchievementPoints()` API and refreshes when an achievement is earned. Known titles are counted with Blizzard's title APIs; exalted reputations use `C_Reputation.GetNumFactions()` and `C_Reputation.GetFactionDataByIndex()`, excluding faction headers without reputation. These two counts are character-specific. Pet counts use Blizzard's pet journal totals. Toy counts use Blizzard's displayed toy totals and therefore follow the active Toy Box filters. Mount ownership is accumulated in account SavedVariables by merging the mount IDs reported for each character when it enters the world; log in to each character once to include its mounts. The maximum uses the full mount journal count. Collection data refreshes when the corresponding Blizzard journal, title, or reputation events report an update. The module is enabled by default and awaits in-game validation.

### Photo Studio

**Choose mount** always opens the mount picker. While mounted, a **Current mount** button appears beside the search field; selecting it previews the mount you are riding. The button is hidden when you are not mounted.

![Photo Studio showing a character posed with the Grimoire volant and an achievement card over a Silvermoon background.](Docs/Screenshots/photo-studio.png)

The studio also includes the Orgrimmar background at 1920 × 1080; select it with the **Background** button.

Open the resizable studio window with `/eutgt photo` or from its EllesmereUI settings page. It opens with the character alone at about half the previous display size, centered in a full-body view, and the achievement card hidden. The character model is loaded after the studio is shown; its solo position and zoom reset on each opening to prevent stale camera offsets from hiding it. The studio uses a fixed 1920 × 1080 internal canvas; resizing scales its displayed size while keeping that layout and aspect ratio unchanged. The displayed size and window position are saved. Drag the title bar to move it and the lower-right corner to resize it. The scene background fills the canvas without a black frame, and the two rows of controls stay aligned below the window. Studio buttons use EllesmereUI's public styled-button API when available, with a more opaque dark fill for better contrast; a matching standalone style is used when EllesmereUI is not loaded. Choose a collected mount, pet, or earned achievement from the searchable picker. Collection lists are loaded only when their picker is opened, so opening the studio does not scan every mount, pet, and achievement. Mount previews use Blizzard's model-scene attachment so the character can ride the selected mount when Blizzard allows a rider preview for it. Pet scenes display the character and pet as overlapping models in the same full-size scene, with the pet loaded by its creature display ID. When a pet is selected, right-click-drag on the left half to move the character and on the right half to move the pet. A companion's icon and name appear in a bordered plaque sized to fit both. Repositioning is done directly in the scene: right-click and drag to pan the character, mount, or pet across the screen horizontally and vertically, following the Dressing Room interaction; there are no movement buttons. The current scene position is reset to center when reopening the studio. The **Hide achievement** control removes the currently displayed achievement card; choose another achievement to show it again. Use the left/right turn buttons to orient the character or mounted pair, scroll up to zoom in, scroll down to zoom out (including when mounted; mounted previews zoom by adjusting the scene camera's field of view), and **Freeze image** to pause or resume animation.

An earned achievement is shown in a card at the bottom center with its icon, name, description, points, and earned date when available; the card is 25% smaller than before and sits above the separate row of studio controls. The achievement picker sorts earned achievements by date, newest first. The **Background** button in the studio switches between **Default**, **Silvermoon**, and **Orgrimmar**. Choose **Custom image path** in the Photo Studio settings to use another image installed under the addon's `Media` folder. Bundled Silvermoon background artwork is 2048 × 1024 so the game can load it as an addon texture. The **Take screenshot** button temporarily expands the studio to fill the screen, hides its controls, and calls WoW's screenshot API, then restores the normal window. The image is saved alongside normal game screenshots under `World of Warcraft/_retail_/Screenshots` by default (for this installation: `H:\Program Files (x86)\World of Warcraft\_retail_\Screenshots`). WoW supports addon texture files such as PNG, TGA, and BLP; the addon cannot browse arbitrary folders or import files at runtime. Enabling Photo Studio initializes it without opening its window on login or reload; open it with `/eutgt photo` or add **TCG Toolbox: Studio Photo** as a **Broker Plugin** block in EllesmereUI DataBars. The module is disabled by default and needs in-game validation, including window resizing, model movement and orientation, animation pause, background selection, achievement layout, and screenshot output.

### Naughty feet

Naughty feet is intended for WoW players with a foot fetish who want to keep a view of Xal’atath’s feet on screen while they play. The model appears when enabled and remains visible until hidden.

![Naughty feet showing Xal’atath’s feet model in a persistent on-screen scene.](Docs/Screenshots/naughty-feet.png)

Displays the Retail `ModelScene` from the supplied macro in a 512 × 512 scene anchored at the top of the screen. It creates and shows the scene only when opened, then loads model file ID `5159886` and animation `1138` in the same order as the working macro. The EllesmereUI settings page has persistent controls for model scale (0.25–5) and camera-relative horizontal, vertical, and depth offsets (−10 to 10); **Reset model** restores the macro's default scale and position and refreshes the sliders immediately. Toggle it with `/eutgt naughtyfeet` or the button on its EllesmereUI settings page; the command confirms whether the model was shown or hidden. The module can also be disabled from the Toolbox's General page. Model scale uses `Model:SetModelScale` when exposed by the actor, with camera-depth zoom as a fallback. Screen-relative offsets are translated through the ModelScene camera's right, up, and forward vectors before applying `ModelSceneActorBase:SetPosition`.

## Architecture

- `Core/`: initialization, saved settings, Retail compatibility, and the module manager.
- `Modules/<ModuleName>/`: isolated code and defaults for each module.
- `Integration/`: optional EllesmereUI integrations.
- `Locales/`: default enUS text and frFR translations.
- `Media/`: visual assets, including the addon icon.
- `Tools/Deploy-ToRetail.ps1`: controlled local copy to the Retail test folder.

Each module stores its own settings under `EUTGTDB.modules`. Module startup and shutdown errors are caught and reported independently so one broken optional module cannot prevent the others from loading. The addon works without EllesmereUI. When EllesmereUI is installed, the Toolbox registers its settings section at login using the Plugin API; widget access is deferred until the options page is built. EllesmereUI's original files are never modified.

In EllesmereUI's options panel, **TheCrazyGeek Toolbox** appears near the top of the sidebar, like TustUI. It registers at login when the plugin API is available, or when EllesmereUI's on-demand options addon loads, and retries when the player enters the world. Its pages separate the general module switches from Health Pourcent, Advanced World Map, Warmode, Collection Tracker, Photo Studio, Equipment Reminder, and Naughty feet settings. Each feature page includes a localized, line-by-line table of its chat commands and actions. Use `/eutgt options` or the direct `/eutgtui` command to retry registration and open the Toolbox settings; the addon reports in chat if EllesmereUI rejects or does not provide the plugin API. Health Pourcent, Warmode, and Collection Tracker also register as movable elements in EllesmereUI Unlock Mode when their windows are enabled and their position is unlocked; moving them there saves their positions in the Toolbox settings.

![The Toolbox settings section in EllesmereUI's options sidebar.](Docs/Screenshots/toolbox-options.png)

## In-game commands

- `/eutgt list` — lists module states.
- `/eutgt options` — opens the Toolbox settings in EllesmereUI when its plugin API is available.
- `/eutgt photo` — opens or hides the Photo Studio.
- `/eutgtui` — directly opens the Toolbox settings in EllesmereUI.
- `/eutgt on <ModuleName>` — enables a module.
- `/eutgt off <ModuleName>` — disables a module.
- `/eutgt locksize on|off` — locks or unlocks the Warmode window size.
- `/eutgt healthframe on|off` — shows or hides the Health Pourcent background and border.
- `/eutgt healthbold on|off` — enables or disables the thicker Health Pourcent text outline.

Module names are case-sensitive. Example: `/eutgt on HealthPourcent`.

## Local deployment

From the repository root in PowerShell:

```powershell
.\Tools\Deploy-ToRetail.ps1 -WhatIf
.\Tools\Deploy-ToRetail.ps1
```

The script copies the `.toc` file and runtime folders (`Core`, `Integration`, `Locales`, `Media`, `Modules`) to the test folder configured in the script. It does not delete destination files. Restart WoW to load a new manifest or new files.

## Development

- Keep the local CurseForge API key in `.curseforge-api-key`; this root-level file is ignored by Git and is not included in the Retail deployment.
- Target: WoW Retail; the `.toc` used interface version `120107` at the last update.
- Language: Lua 5.1.
- WoW annotations: Ketho's WoW API extension for VS Code, configured in `.vscode/settings.json`.
- Update this README after every change, fix, or new feature to document its behavior and validation status.
