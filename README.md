# EllesmereUI TheCrazyGeek Toolbox

An independent World of Warcraft Retail addon by TheCrazyGeek. EllesmereUI integration is optional: the core and modules do not depend on EllesmereUI, and no original EllesmereUI files are modified.

Project page: [EllesmereUI TheCrazyGeek Toolbox on CurseForge](https://www.curseforge.com/wow/addons/ellesmereui-thecrazygeek-toolbox/preview).

Feel free to join me on Twitch to ask questions, watch my World of Warcraft videos on YouTube, and follow my other social channels:

- [Twitch](https://www.twitch.tv/thecrazygeektv)
- [YouTube](https://www.youtube.com/@TheCrazyGeek)
- [X (Twitter)](https://x.com/TheCrazyGeekWoW)
- [Instagram](https://www.instagram.com/thecrazygeektv/)
- [TikTok](https://www.tiktok.com/@thecrazygeektv)
- [Snapchat](https://www.snapchat.com/@thecrazygeektv)

## Stable release 1.2.0

Collection Tracker now displays your current Mythic+ rating in its window and as an individual EllesmereUI DataBars source, with an accompanying keystone icon. This stable release also includes the previous Health Pourcent updates: centered text while resizing, configurable 0, 1 or 2 decimal places, and no decimals at 100%.

This stable update includes the five established Toolbox modules, the validated **Naughty feet** feature, and **Equipment Reminder** personal reminders with optional raid group inspection and announcements. Automatic group announcements are off by default. The addon remains independent, with optional EllesmereUI integrations.

## Official roadmap

The stable release includes the five established modules below. Naughty feet and Equipment Reminder are included in stable; Equipment Reminder can inspect supported raid equipment and announce confirmed missing items:

1. **Health Pourcent** — initial priority.
2. **Advanced World Map** — adaptation of ElvUI's corresponding feature for EllesmereUI.
3. **War Mode Status** — display and interaction with War Mode state.
4. **Collection Tracker** — counters for collected mounts, pets, toys, titles, and exalted reputations, plus achievement score and current Mythic+ rating.
5. **Photo Studio** — a character photo studio with a mount or pet, or without a companion, with optional information and achievement displays.
6. **Equipment Reminder** — personal reminders for confirmed utility items, with optional group checks and raid announcements for supported equipment.
7. **Naughty feet** — a persistent on-screen 3D display of Xal’atath’s feet, with controls for model size and position.

## Module status

| Module | Status | Enabled by default |
| --- | --- | --- |
| Health Pourcent | Implemented and validated in game | Yes |
| Advanced World Map | Implemented and validated in game | No |
| War Mode Status | Implemented and validated in game | Yes |
| Collection Tracker | Implemented and validated in game | Yes |
| Photo Studio | Implemented and validated in game | No |
| Equipment Reminder | Implemented; group checks and announcements are configurable | No |
| Naughty feet | Implemented and validated in game | Yes |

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

In the French interface, the account achievement score row is labeled **Hauts faits**.

To display collection counts in EllesmereUI DataBars, enable **Show Collection Tracker in DataBars** and add a **Broker Plugin** block. Select **TCG Toolbox: Collection Tracker** for all enabled categories, or an individual source for mounts, pets, titles, exalted reputations, or Mythic+ rating. The individual Mythic+ rating source uses the Mythic Keystone icon. Each category can be shown or hidden independently. The maximum-count option controls whether mounts, pets, toys, titles, and exalted reputations show `collected / maximum`; achievement and Mythic+ scores remain single numbers. Title totals count valid title IDs returned by WoW. Reputation totals use the faction rows currently exposed by WoW's reputation API, so collapsed categories can affect the total. The integration retries registration when LibDataBroker becomes available. Existing DataBars blocks using the former `TheCrazyGeek Toolbox: ...` source names must be changed to the corresponding `TCG Toolbox: ...` source.

![A mount count shown in an EllesmereUI DataBars Broker Plugin block.](Docs/Screenshots/collection-databars.png)

The standalone Collection Tracker window has separate color settings for its title, collection labels, and numbers. Each can use the default, a custom color, or the character's class color. Its thin border can be shown or hidden and use a default, custom, or class color. Its collection rows are vertically centered in the window.

Shows the collected and total counts for mounts, pets, toys, titles, and exalted reputations, the account achievement score, and your current Mythic+ rating in a standalone window and an optional EllesmereUI DataBars Broker Plugin. The window title can be hidden independently. The **Show maximum collection counts** option controls whether supported categories show `collected / maximum` or only the collected count; it does not affect achievement or Mythic+ scores. The options page can independently hide each category and display, lock the window position, choose a font and text size, and switch between normal and bold text. Hold **Shift and drag** to move the window, or move it through EllesmereUI Unlock Mode. The achievement score uses Blizzard's `GetTotalAchievementPoints()` API and refreshes when an achievement is earned. The current Mythic+ rating is read from Blizzard's `C_ChallengeMode.GetOverallDungeonScore()` API and refreshes on login and after keystone completion events. Titles are counted using Blizzard's title APIs; exalted reputations use `C_Reputation.GetNumFactions()` and `C_Reputation.GetFactionDataByIndex()`. Both counts are character-specific. Reputation totals reflect faction rows currently exposed by the API, which can vary with collapsed categories. Pet counts use Blizzard's pet journal totals. Toy counts use Blizzard's displayed toy totals and therefore follow the active Toy Box filters. Mount ownership is accumulated in account SavedVariables by merging the mount IDs reported for each character when it enters the world; log in to each character once to include its mounts. Collection data refreshes when the corresponding Blizzard journal, title, or reputation events report an update.

### Photo Studio

**Choose mount** always opens the mount picker. While mounted, a **Current mount** button appears beside the search field; selecting it previews the mount you are riding. The button is hidden when you are not mounted.

![Photo Studio showing a character posed with the Grimoire volant and an achievement card over a Silvermoon background.](Docs/Screenshots/photo-studio.png)

Open the resizable studio window with `/eutgt photo` or from its EllesmereUI settings page. It opens with the character alone at about half the previous display size, centered in a full-body view, and the achievement card hidden. The character model is loaded after the studio is shown; its solo position and zoom reset on each opening to prevent stale camera offsets from hiding it. The studio uses a fixed 1920 × 1080 internal canvas; resizing scales its displayed size while keeping that layout and aspect ratio unchanged. The displayed size and window position are saved. Drag the title bar to move it and the lower-right corner to resize it. The scene background fills the canvas without a black frame; a thin class-colored outline sits around the studio window. The two rows of controls stay aligned below the window. Studio buttons use EllesmereUI's public styled-button API when available, with a more opaque dark fill for better contrast; a matching standalone style is used when EllesmereUI is not loaded. Choose a collected mount, pet, or earned achievement from the searchable picker. Collection lists are loaded only when their picker is opened, so opening the studio does not scan every mount, pet, and achievement. Mount previews use Blizzard's model-scene attachment so the character can ride the selected mount when Blizzard allows a rider preview for it. Pet scenes display the character and pet as overlapping models in the same full-size scene, with the pet loaded by its creature display ID. When a pet is selected, right-click-drag on the left half to move the character and on the right half to move the pet. A companion's icon and name appear in a bordered plaque sized to fit both. Repositioning is done directly in the scene: right-click and drag to pan the character, mount, or pet across the screen horizontally and vertically, following the Dressing Room interaction; there are no movement buttons. The current scene position is reset to center when reopening the studio. The **Hide achievement** control removes the currently displayed achievement card; choose another achievement to show it again. Use the left/right turn buttons to orient the character or mounted pair, scroll up to zoom in, scroll down to zoom out (including when mounted; mounted previews zoom by adjusting the scene camera's field of view), and **Freeze image** to pause or resume animation.

An earned achievement is shown in a card at the bottom center with its icon, name, description, points, and earned date when available; the card is 25% smaller than before and sits above the separate row of studio controls. The achievement picker sorts earned achievements by date, newest first. The **Background** button in the studio switches between **Default**, **Silvermoon**, and **Orgrimmar**. Choose **Custom image path** in the Photo Studio settings to use another image installed under the addon's `Media` folder. Bundled backgrounds are addon textures; Silvermoon is 2048 × 1024 and Orgrimmar is 1920 × 1080. The **Take screenshot** button temporarily expands the studio to fill the screen, hides its controls, and calls WoW's screenshot API, then restores the normal window. The image is saved alongside normal game screenshots under `World of Warcraft/_retail_/Screenshots` by default (for this installation: `H:\Program Files (x86)\World of Warcraft\_retail_\Screenshots`). WoW supports addon texture files such as PNG, TGA, and BLP; the addon cannot browse arbitrary folders or import files at runtime. Enabling Photo Studio initializes it without opening its window on login or reload; open it with `/eutgt photo` or add **TCG Toolbox: Studio Photo** as a **Broker Plugin** block in EllesmereUI DataBars.

### Naughty feet

Naughty feet is intended for WoW players with a foot fetish who want to keep a view of Xal’atath’s feet on screen while they play. The model appears when enabled and remains visible until hidden.

![Naughty feet showing Xal’atath’s feet model in a persistent on-screen scene.](Docs/Screenshots/naughty-feet.png)

Displays the Retail `ModelScene` from the supplied macro in a 512 × 512 scene anchored at the top of the screen. It creates and shows the scene only when opened, then loads model file ID `5159886` and animation `1138` in the same order as the working macro. The EllesmereUI settings page has persistent controls for model scale (0.25–5) and camera-relative horizontal, vertical, and depth offsets (−10 to 10); **Reset model** restores the macro's default scale and position and refreshes the sliders immediately. Toggle it with `/eutgt naughtyfeet` or the button on its EllesmereUI settings page. The module can also be disabled from the Toolbox's General page.

### Equipment Reminder

![Equipment Reminder displaying tracked equipment icons in game.](Docs/Screenshots/equipment%20reminder.png)

The stable version provides personal equipment reminders for confirmed teleport items: **Cape of Coordination** (item ID `65274`), **Signet of the Kirin Tor** (`40585`), **Pugilist's Powerful Punching Ring** (`144392`), and **Artifact Lost in Time** (`103678`). When equipped, their icons can appear in the reminder window; click an item icon to activate its item effect. The **Reshii Wraps** (`235499`) also appears as a personal reminder and is inspected on nearby group members in Manaforge Omega. The group check compares the equipped slot's item ID first and uses the item link as a fallback. Once Blizzard reports an inspection ready, an empty slot is shown as confirmed missing in red; players whose inspection did not complete remain unverified in yellow. Hovering the icon lists confirmed wearers in green, confirmed missing players in red, and players who could not be inspected in yellow. The icon's **Check group for this item** button rechecks only players not confirmed to have the item, including new or unverified group members. When grouped and wearing a required item, unverified group members are checked every 5 seconds and inspected as soon as they are in range; a full automatic group scan runs every 30 seconds, and overlapping scans are skipped. Recent inspections you perform manually also update the displayed results. Group inspection is enabled by default, runs outside combat, and can be disabled in the **Group Equipment Check** section of the EllesmereUI settings. A first pass through a large raid can take time because WoW inspection requests run sequentially. Players who remain unverified may be out of inspect range or unavailable to Blizzard's inspection API. Automatic announcements are disabled by default; manual and automatic announcement channels can be configured in the same section. The EllesmereUI page also controls the personal equipment categories, icon size and spacing, layout, opacity, tooltip summaries, and optional equipment-set restore icon. The restore icon is hidden automatically while the remembered equipment set is active, and stays visible when another set is equipped or no default is configured. Hovering it explains how to assign a set.

## Architecture

- `Core/`: initialization, saved settings, Retail compatibility, and the module manager.
- `Modules/<ModuleName>/`: isolated code and defaults for each module.
- `Integration/`: optional EllesmereUI integrations.
- `Locales/`: default enUS text and frFR translations.
- `Media/`: visual assets, including the addon icon.
- `Tools/Deploy-ToRetail.ps1`: controlled local copy to the Retail test folder.

Each module stores its own settings under `EUTGTDB.modules`. Module startup and shutdown errors are caught and reported independently so one broken optional module cannot prevent the others from loading. The addon works without EllesmereUI. When EllesmereUI is installed, the Toolbox registers its settings section at login using the Plugin API; widget access is deferred until the options page is built. EllesmereUI's original files are never modified.

In EllesmereUI's options panel, **TheCrazyGeek Toolbox** appears near the top of the sidebar, like TustUI. It registers at login when the plugin API is available, or when EllesmereUI's on-demand options addon loads, and retries when the player enters the world. Its pages separate the general module switches from Health Pourcent, Advanced World Map, Warmode, Collection Tracker, Photo Studio, and Naughty feet settings. Each feature page includes a localized, line-by-line table of its chat commands and actions. Use `/eutgt options` or the direct `/eutgtui` command to retry registration and open the Toolbox settings; the addon reports in chat if EllesmereUI rejects or does not provide the plugin API. Health Pourcent, Warmode, and Collection Tracker also register as movable elements in EllesmereUI Unlock Mode when their windows are enabled and their position is unlocked; moving them there saves their positions in the Toolbox settings.

![The Toolbox settings section in EllesmereUI's options sidebar.](Docs/Screenshots/toolbox-options.png)

## In-game commands

- `/eutgt list` — lists module states.
- `/eutgt options` — opens the Toolbox settings in EllesmereUI when its plugin API is available.
- `/eutgt photo` — opens or hides the Photo Studio.
- `/eutgt naughtyfeet` — shows or hides Naughty feet.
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
