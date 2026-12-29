# Changelog

## Glitter Suite 1.0.25 | December 28, 2026

The first major release of Glitter Suite! The formerly separate Glitter addons have been brought together into one modular, customizable addon.

### New Architecture

- Combined six Glitter modules into one installation.
- Added independent module enable and disable controls.
- Disabled modules retain their settings and saved data.
- Unified minimap button, versioning and configuration through `/glitter`.
- Added a migration utility for existing standalone addon data.

### Control Panel

- Introduced a completely redesigned modern control panel with sidebar navigation and consistent settings layouts.
- Added global font selection, font size and appearance settings.
- Added 30 themes, including class-inspired and LGBTQ+ pride themes.
- Introduced Pink Glitter as the default theme with three distinct shades of pink.
- Applied shared theme colors and fonts across all six modules.
- Added per-character profiles and an account-wide Default profile template.
- Added custom Glitter Suite artwork, creator credits and website information.
- Redesigned first-launch onboarding with a welcome screen and module selection.

### Glitter Bar

- Added customizable left, center and right widget placement and ordering.
- Added friends and guild members online, bag space, mail, experience and zone widgets.
- Added individual Move, Exercise, Explore and Hugs statistics.
- Added a Notepad shortcut.
- Changed the default bar position to the bottom of the screen, with an option to move it to the top.
- Updated the settings gear to open General settings.

### Glitter Notifications

- Overhauled class notifications for all nine classes.
- Added individual notification controls and alert previews.
- Improved learned-spell and poison detection.
- Added interactive buff reminders for Hunter Aspects, Paladin Auras, armor spells, blessings, shields and other supported abilities.
- Added clickable expiring-buff reminders.
- Rogue poison reminders open the player's bags.
- No abilities are cast automatically.

### Glitter Notepad

- Redesigned the notebook with a three-pane interface.
- Replaced folders with a Bear-inspired nested tag system.
- Added support for multiple tags, inline hashtags and multiword tags.
- Added All Notes, Untagged, Archive and Trash views.
- Added note deletion, restoration and permanent deletion with confirmation.
- Improved search, Markdown preview, note snippets and scrolling.
- Existing folders are converted to tags without removing note contents.

### Glitter Health and Glitter Hugs

- Integrated both modules into the unified settings and theme system.
- Added optional, independently configurable statistics to Glitter Bar.
- Preserved existing activity history, achievements and hug statistics.

### Controller Support (Beta)

- Added experimental native controller navigation for Glitter Bar, interactive notifications, the control panel, onboarding, Health, Hugs and Notepad.
- Controller navigation is opt-in through General settings.
- Existing gameplay controller bindings remain unchanged.

### Bug Fixes

- Corrected nested settings panels and inconsistent spacing.
- Resolved missing class-specific notification settings.
- Improved spellbook compatibility with WoW Forever.
- Fixed overlapping Notepad and Control Panel windows.
- Addressed first-launch onboarding not appearing for new installations.
- Added `/glitter welcome` to manually replay the welcome screen.

### Compatibility and Testing

- Designed for World of Warcraft: Forever (Interface 16001).
- Automated regression tests, Lua syntax checks and release ZIP validation passed.
- Controller support and some class-specific interactions remain subject to live beta testing.

Thank you to everyone who has helped test Glitter Suite!
