# Aube

A quiet, native macOS menu bar companion for your date, calendar and world clocks.

**Early development.** Aube includes a native menu bar, monthly calendar, Standard and Compact layouts, staged Settings and an initial EventKit agenda integration. Native validation of the latest changes is pending. World clocks and release binaries are not yet available.

## Run locally

Requires macOS 14 or later and Xcode.

1. Open `Aube.xcodeproj`.
2. Select the Aube scheme and My Mac.
3. Build and run (⌘R). Look for Aube in the menu bar; it does not keep a Dock icon.
4. Use the gear icon to open Settings. Turn on Compact layout for the smaller view. Click Save to apply changes.
5. To connect events, enable Show Calendar events and click Save. macOS requests Calendar full access; Aube only reads event data and does not add, edit or delete events. It uses calendars already configured on the Mac. If access was previously denied, enable it in System Settings → Privacy & Security → Calendars.

The pure calendar logic can be tested with `swift test` from the repository root. Native app builds and UI should be tested on a Mac; this initial source was prepared on a non-macOS executor and has not been compiled with Xcode.

## Roadmap

- [x] Initial menu bar and monthly calendar source scaffold (native build pending)
- [ ] Validate initial Apple Calendar integration and event markers on macOS; add calendar selection
- [ ] World clocks
- [ ] Persisted module settings and launch at login
- [ ] Validate Standard/Compact layouts, accessibility and native rendering

## License

This repository is public; distribution and source-license terms are not yet selected. Public visibility alone is not a grant of a license to redistribute the code.
