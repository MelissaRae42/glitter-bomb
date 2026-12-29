# Glitter Suite 1.0.6

A single modular addon for World of Warcraft: Forever (Interface 16001).

## Install
1. Quit WoW. Back up your old addons and SavedVariables.
2. Extract the **GlitterSuite** folder into `World of Warcraft/_forever_/Interface/AddOns/`.
3. Disable or remove the six old standalone Glitter addon folders (keep backups).
   The Suite intentionally will not start if any of those addons are loaded.
4. Start WoW, enable **Glitter Suite**, and enter the world.
5. Choose your modules on the first-launch screen and click **Complete setup & reload**.

All six modules are selected by default unless you saved a Default profile.
New characters start with a copy of that profile, including module selections,
and can still choose modules during setup.

## Controls
- `/glitter` or the shared minimap heart opens the control panel.
- `/glitter manager` opens Overview; `/glitter general` opens General.
- `/glitter profiles` opens Profiles.
- `/glitter bar`, `/glitter bomb`, `/glitter health`, `/glitter hugs`,
  `/glitter notepad`, and `/glitter notifications` open the respective active
  settings page. Disabled modules direct to the manager.
- The old commands remain available while their associated module is active:
  `/gbar`, `/gbarsetup`, `/gbshards` (Warlock), `/gb`, `/gbsetup`,
  `/glitterhealth`, `/glitterhealth settings`, `/gh`, `/gh history`,
  `/gh resetpos`, `/gh hug`, `/gnote`, `/gnoteoptions`, `/gbnotes`, `/gn`.
- Enable or disable modules anytime in Module Manager, then **Apply & reload**.
  Reloading ensures hooks, timers, secure frames and layout effects stop cleanly.
  Apply is blocked during combat. Modules that are disabled do not initialize.
- Replay the original optional Bar and Bomb setup tours from their settings.
  They no longer automatically interrupt the unified first-launch setup.

## Shared appearance
General is the single home for 30 Suite-wide themes, font selection and font
size (9–20 pt). The theme dropdown has Signature, Class Colors (all nine
supported classes) and Pride categories with a color preview for every theme.
Pink Glitter is the built-in default (formerly Pink Soul); existing saved theme
IDs and custom Default profiles are retained. Pride palettes use their
inspired colors in the UI and a multicolor header strip.
The font chooser includes live sample previews, built-in fonts, optional
LibSharedMedia fonts and custom .ttf filenames. Add custom font files to
`Interface/AddOns/GlitterBombFonts/` and restart the game before choosing them.
Existing font paths are included in the chooser. Select a valid font or the
client falls back to a readable built-in font where necessary.

Use **Apply & reload** to commit appearance and pending module choices.
The selected Suite theme is authoritative across all six modules, including
Health rings, history charts and badges; Hugs hearts, history and the minimap
icon; Bomb cursor trails, floating hearts, level-up effects, edge glitter and
AFK artwork/lights; and Bar, Notepad and Notifications. Pride effects cycle
through the theme's colors, and single-color themes derive distinct ring
shades. Original artwork is tinted at runtime, not replaced. Native spell/item
icons and meaningful gameplay status colors (such as low durability warnings)
remain recognizable. Old local color settings are ignored and no longer
offered in module settings; existing historical data is preserved.

New installs use shared fonts automatically. Existing installations retain
legacy module fonts until a shared setting is applied or **Use shared fonts**
is selected. Fixed-height controls limit font-size adjustment to avoid
clipping; Bar, Notepad and AFK chat text use the selected base size. The
Suite theme and font settings are character-specific and included in Default
profile snapshots.

## Profiles
Every character automatically saves its own settings. On the Profiles page:
- **Save as Default** captures the current character's saved module selections,
  module preferences, minimap preference, and layout. **Update Default**
  replaces the account-wide template after confirmation.
- New characters get an independent copy during first launch. Existing
  characters (including imported standalone data) are not changed automatically.
- **Load Default** copies the template onto the current character after
  confirmation and reloads. **Restore previous settings** swaps back to the
  character's preceding settings. These actions require leaving combat and
  applying or resetting pending changes.
- Updating Default never changes any other character's live settings.
- Health activity history, badges and session data, account-wide notebook
  contents and hug history are not transferred. Health goals are preferences.
  Hugs appearance, badge visibility and layout are now character-specific;
  previous shared preferences are copied on each character's first upgrade.
  Existing hug history and legacy account preference fields remain intact.

## Data
The Suite uses its own account-wide and per-character SavedVariables, rather
than sharing global data with the standalone addons. Disabling a module never
deletes its data. Existing standalone files are not automatically loaded by WoW
when the standalone addon is disabled. Use the optional migration utility in
the development project before the first Suite launch to import existing data.
Do not overwrite an existing Suite SavedVariables file as part of migration.

## Modules
- Bar: class utilities, information bar, fonts, layouts and pet moments.
- Bomb: sparkle, mouse trails, AFK, Love and DING visual effects.
- Health: activity rings, history, goals, wellbeing, badges and CSV export.
- Hugs: daily counter, history and nearby-player hug button.
- Notepad: account-wide notes, folders, archive, search and Markdown.
- Notifications: class-specific spell, pet and resource reminders.

Module-specific licenses and artwork notices are preserved with their source.
