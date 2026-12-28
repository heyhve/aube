# Aube

A quiet, native macOS menu bar companion for your date, calendar and world clocks.

**Early development.** This initial scaffold includes the native menu bar, real calendar navigation, Today and basic menu bar settings. Agenda, world clocks and the Compact layout remain planned milestones. No release binary is available yet.

## Run locally

Requires macOS 14 or later and Xcode.

1. Open `Aube.xcodeproj`.
2. Select the Aube scheme and My Mac.
3. Build and run (⌘R). Look for Aube in the menu bar; it does not keep a Dock icon.
4. Use the gear icon to open settings or quit Aube.

The pure calendar logic can be tested with `swift test` from the repository root. Native app builds and UI should be tested on a Mac; this initial source was prepared on a non-macOS executor and has not been compiled with Xcode.

## Roadmap

- [x] Initial menu bar and monthly calendar source scaffold (native build pending)
- [ ] Apple Calendar integration and event markers
- [ ] World clocks
- [ ] Persisted module settings and launch at login
- [ ] Compact layout, accessibility and native testing

## License

This repository is public; distribution and source-license terms are not yet selected. Public visibility alone is not a grant of a license to redistribute the code.
