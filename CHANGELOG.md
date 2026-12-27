# Changelog

All notable changes to this plugin are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.4.1] - 2026-12-27

### Fixed

- Clocking out works again. Calamari removed the tool the plugin used to check for a running shift, so every clock-out, the automatic one included, failed with `Unknown tool`. The start and end times of shifts stamped elsewhere and the morning hint about a shift left open were broken the same way.

### Removed

- `bin/calamari check-overlap`: the undocumented behaviour it checked is no longer used.

## [0.4.0] - 2026-12-22

### Fixed

- The plugin works again after Calamari renamed its tools: since mid-November every request failed with `Unknown tool`, so the panel stayed empty and no reminder came.

## [0.3.3] - 2026-12-22

### Fixed

- Minutes set with `omarchy bar set` work again. Before, the break reminder and the hint after core time never came, and the auto-close and “+1 h” waited until the latest close time.
- The settings refuse a core time the reminders cannot read, such as `09:00-12:00-17:00`, instead of saving it and falling back to the work plan without a word.

## [0.3.2] - 2026-10-27

### Fixed

- The panel, its buttons and the settings follow the Omarchy theme again. Since Qt 6.12 they lost the theme's colours and drew near-black text, unreadable on a dark theme.

## [0.3.1] - 2026-10-23

### Fixed

- `bin/calamari status`, `bin/calamari lookup` and the other commands that use the REST API now work from a terminal: they take the API address from the settings instead of failing with `API_URL_REQUIRED`.

## [0.3.0] - 2026-09-27

### Added

- Pick the language in the settings: English, German, Polish or Russian. English is the default, and the panel switches as soon as you save.
- See the shape of the day in the panel: one line over the core time with today's shifts filled in, a mark for now, and the exact times on hover.
- The settings show a thin bar at their right edge while fields stand below the window, so it is no longer a guess whether there is more to scroll to.

### Changed

- The panel's buttons show their rank: what the page is for keeps its frame, everything beside it steps back into spaced capitals, and a button that cannot be pressed right now looks the part.
- The settings stand in labelled cards instead of one flat list, and the seven core times share a single explanation instead of carrying one each.
- The panel widens into the settings instead of jumping there, so the step from the menu is one short movement rather than a snap to a new size.

### Fixed

- On a light theme the version line under the settings was practically invisible. It now keeps its contrast whichever theme you run.

## [0.2.0] - 2026-09-25

### Added

- See how far the day's core time has run, as a thin bar in the panel with the time left (“noch 2:15 bis Ende der Kernzeit”). Days without a core time and days off leave it out.

### Changed

- The panel leads with the running shift's duration as its largest number and places it in a smaller line below, instead of a list of equally loud lines.

## [0.1.0] - 2026-09-25

### Added

- Clock in and out from the bar: the bar shows whether a shift runs and for how long, the panel stamps with one click.
- Reminders when core time runs and you have not clocked in, and a hint when a shift still runs after core time.
- Start and end breaks from the panel, with a reminder when a break runs longer than you set.
- Mark today as off with “Heute frei” in the panel; public holidays and absences from Calamari need no marking.
- A last warning in the evening, then an automatic clock-out; “+1 h weiterarbeiten” postpones both.
- See how long you worked today (“Heute gearbeitet”) in the panel.
- Log in with your company's Calamari login, e.g. Microsoft SSO; login and API key stay in the system keyring.
- Change the settings in the panel under “Einstellungen”, which also shows the plugin's version.

[Unreleased]: https://github.com/kosh30/calamari-track/compare/v0.4.1...HEAD
[0.4.1]: https://github.com/kosh30/calamari-track/compare/v0.4.0...v0.4.1
[0.4.0]: https://github.com/kosh30/calamari-track/compare/v0.3.3...v0.4.0
[0.3.3]: https://github.com/kosh30/calamari-track/compare/v0.3.2...v0.3.3
[0.3.2]: https://github.com/kosh30/calamari-track/compare/v0.3.1...v0.3.2
[0.3.1]: https://github.com/kosh30/calamari-track/compare/v0.3.0...v0.3.1
[0.3.0]: https://github.com/kosh30/calamari-track/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/kosh30/calamari-track/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/kosh30/calamari-track/releases/tag/v0.1.0
