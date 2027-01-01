# Aube

A quiet, native macOS menu bar companion for your date, calendar and world clocks.

**Early development.** Aube includes a native menu bar, monthly calendar, Standard and Compact layouts, staged Settings calendar filtering via EventKit, optional world clocks, and native Open at Login registration. Native validation of the latest changes is pending. Release binaries are not yet available.

## Run locally

Requires macOS 14 or later and Xcode.

1. Open `Aube.xcodeproj`.
2. Select the Aube scheme and My Mac.
3. Build and run (⌘R). Look for Aube in the menu bar; it does not keep a Dock icon.
4. Use the gear icon to open Settings. Turn on Compact layout for the smaller view. Click Save to apply changes.
5. To connect events, enable Show Calendar events and click Save. macOS requests Calendar full access; Aube only reads event data and does not add, edit or delete events. It uses calendars already configured on the Mac. If access was previously denied, enable it in System Settings → Privacy & Security → Calendars.

6. In Calendar Settings, choose All calendars or individual calendars once access is granted. Save to apply filtering to both event markers and the agenda. An explicit empty selection shows no events.
7. In World Clocks Settings, search for a city or IANA time zone, add it, optionally rename it, reorder using arrows, choose a time format, and Save. Use Show world clocks to hide the module without deleting your cities. Choose Layout → List for compact event-style rows (time, city, difference), Cards for three cards per row, or Auto for the original Compact/Standard layout behavior. The selection applies to both popover sizes and is saved with the other settings. Date rollover is indicated by +1d/−1d (or the applicable difference), and clock offsets are relative to the Mac's time zone.

The pure calendar and world-clock logic can be tested with `swift test` from the repository root. Native app builds and UI should be tested on a Mac; this initial source was prepared on a non-macOS executor and has not been compiled with Xcode.

## Open at Login

Open Aube Settings → General, turn on **Open at Login**, and click Save. Aube registers its current application bundle with macOS Service Management; the status comes from macOS rather than a separate preference. If approval is required, use **Open Login Items**. Turning the switch off and saving unregisters the item.

For reliable testing, use one installed `Aube.app` at a stable location (e.g. Applications), rather than moving or repeatedly rebuilding the app bundle in Xcode's DerivedData directory. Validate the entry in System Settings → General → Login Items & Extensions, then log out and back in to verify launch; disable it, save, and repeat to verify removal.

## Developer diagnostics

Some macOS versions may emit `NSCocoaErrorDomain Code=4097` / `com.apple.linkd.autoShortcut`, AppIntents registration, or XPC invalidation messages after launch in Xcode. Aube does not currently implement App Intents or App Shortcuts. These are runtime service diagnostics, not Swift compiler errors; their root cause has not been verified. If Aube launches and the calendar/settings work, do not disable logging, grant unrelated permissions, or modify system services to hide them. Compare running the same app directly from Finder with an Xcode launch; record macOS/Xcode versions and any actual functional failure if they persist.

## Roadmap

- [x] Initial menu bar and monthly calendar source scaffold (native build pending)
- [x] Calendar filtering and World Clocks source implementation
- [ ] Validate Apple Calendar filtering, event markers, world clocks, DST and rollover on macOS
- [ ] Validate native Open at Login registration/removal and remaining persisted module settings
- [ ] Validate Standard/Compact layouts, accessibility and native rendering

## License

This repository is public; distribution and source-license terms are not yet selected. Public visibility alone is not a grant of a license to redistribute the code.
