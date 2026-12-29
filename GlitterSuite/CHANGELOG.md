# 1.0.26
- Fix repeated protected aura API errors from Shaman shields in Glitter Bar.
- Share one restriction-aware helpful-aura reader across all seven aura-reading Bar classes and Glitter Notifications (including Hunter aspects).
- Check Forever's C_Secrets.ShouldAurasBeSecret before indexed reads; guard native calls and secret values, suppress incomplete scans and missing-buff reminders when data is unavailable, and resume on the next readable refresh. Legacy aura APIs remain supported.
- Preserve unrelated bar features, secure notification actions, profiles and saved settings. Add restricted/secret aura and recovery regression tests.

# 1.0.25
- Defer onboarding until the game world is ready, one second after world entry; retry when loading or a hidden UI prevents presentation, and defer in combat.
- Record actual welcome acknowledgement separately from old settings-open flags. Offer existing beta characters a one-time recovery splash even when module setup is already complete, without resetting their settings.
- Add /glitter welcome and /glitter setup for manual replay. Next opens Overview without forcing already-configured characters to reconfigure.
- Add regression tests for loading, hidden UI, combat, repeated world events, manual settings access, legacy recovery and subsequent logins.

# 1.0.24
- Add opt-in native Forever gamepad navigation for the locked Bar, interactive class reminders, control panel, welcome, Warlock demon picker, Health dashboard, Hugs history and Notepad.
- Background HUD registration does not automatically take focus; secure actions remain on their existing buttons and no bindings are changed.
- Add General beta toggle and /glitter controller on/off, profile persistence, guarded API detection, mode transitions and combat deferral.
- Add controller registration and secure-action mock regression coverage; physical controller testing pending.

# 1.0.23
- Match Melissa’s factory-default screenshots for General appearance, Bomb effects, Bar visibility/order, Health goals and HUD, Hugs badge, Rogue notifications, and Notepad preferences.
- Preserve explicit saved settings and old implicit Bar arrangements, retain Default profile inheritance, and make Reset layout restore the new factory order without altering visibility.
- New/reset notifications start lower-center, estimated from the provided preview. Existing anchors remain intact.
- Add full fresh onboarding/reload and upgrade-preservation regression tests.

# 1.0.6
- Made the selected Suite theme authoritative at startup even for characters retaining legacy module fonts.
- Replaced Health's separate ring palette with three theme-derived metric colors across rings, HUD, dashboard, history, wellbeing charts, badges and celebrations.
- Removed Bomb's separate trail and DING color selectors. Cursor particles, floating hearts, screen edge lights, DING and AFK lighting/artwork all follow the Suite theme.
- Themed Hugs badge and heart artwork, sparkle, history charts, buttons, tooltip and milestone messages, plus the shared minimap heart.
- Themed Notepad Markdown emphasis, Notification glints, and module welcome artwork. Retained meaningful gameplay status colors and game-provided spell/item icons.
- Preserve non-color options and history; ignore obsolete color overrides and omit them from new profile snapshots.
- Added real mocked effect, history, AFK preview and Markdown palette tests as well as all 30 theme startup tests.

# 1.0.5
- Renamed the built-in default Pink Soul to Pink Glitter, retaining its palette and saved numeric ID.
- Replaced theme cycling with a categorized dropdown, scrollable rows, previous/next navigation, selected-theme indicators and palette swatches.
- Expanded the catalog to 30 themes: six Signature, nine supported class-color themes, and fifteen Pride-inspired themes with cute names.
- Added matching toggle textures for every new theme, tinted chrome and multicolor Pride header accents.
- Preserved all original theme IDs, individual feature colors, existing character settings, and profile inheritance.
- Added automated dropdown, migration, and all-theme module startup coverage.

# 1.0.4
- Added shared theme, font chooser, and font size controls in General, with a sample and safe Apply & reload.
- Retained all six existing named themes; the shared theme changes the control panel, gameplay Bar, AFK display, notifications, Health dashboard chrome, Hugs badge/history and Notepad.
- Added built-in, optional LibSharedMedia and existing/custom font paths to the central font chooser. Font sizes are bounded on compact UI controls; Bar, Notepad and AFK chat use the selected size.
- Removed separate module appearance controls and replaced them with General shortcuts; existing module settings are preserved until shared appearance is applied.
- Keep Health metric palettes, effect-specific colors and class-specific artwork independent.
- Profiles save and restore shared appearance. New characters inherit the template without live-linking.
- Added theme-specific toggle art, mock appearance tests and migration guards.

# 1.0.3
- Moved General directly below Overview and added Profiles just above About, with a matching original profile icon.
- Character settings autosave independently; save or update an account-wide Default template.
- New characters start from a copy of Default while retaining the first-run module chooser.
- Confirmed Load Default and Restore previous settings use a safe reload boundary, with combat and pending-module guards.
- Profile transfers exclude Health history, badges, adventure data, shared notes, hug counts, and character-specific spell caches.
- Migrate previous account-wide Hugs appearance preferences to character settings without changing the shared hug history.
- Added /glitter profiles and profile lifecycle regression tests.

# 1.0.2
- Removed the remaining standalone window outlines and secondary sidebars from Bar, Bomb, Notifications and Notepad settings.
- Flat section tabs for Bar, Bomb and Notifications, with only the current character's relevant class tab.
- Notepad now uses the same direct heading and page positioning as Health and Hugs.
- Converted the Bar and Bomb setup guide to a horizontal header; retained manual setup, feature subpages, and original settings.
- Added scrolling for the longer Warlock Bar settings, so all macro controls remain accessible.
- Left Health and Hugs unchanged.

# 1.0.1
- Redesigned the Suite control panel using Melissa’s charcoal-and-hot-pink visual reference.
- Modern sidebar, original line icons, rounded module switches, grouped overview, shared header and footer.
- Kept the first-run picker, bulk module selection, pending changes, and safe apply/reload workflow.
- Applied the shared control-panel palette to legacy module settings widgets without changing in-game theme data.
- Added About; General remains the home of existing minimap preferences. No profile system added yet.
- Existing internal module sub-navigation and gameplay windows remain for future layout cleanup.

# 1.0.0
- First consolidated Glitter Suite release, combining all six standalone modules.
- One addon manifest, one version, one dynamic control panel and one minimap button.
- First-launch module selection, permanent Module Manager and per-character preferences.
- Disabled module code does not run; applying selections reloads the UI to stop active work safely.
- Existing module functionality, settings and commands retained for active modules.
- Separate Suite saved-data stores and optional offline standalone-data migration.
- Restored the missing Notifications sparkle texture from the existing Glitter Bar artwork.
- Automatic standalone Bar/Bomb tours replaced by unified module selection; manual replay retained.
