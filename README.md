# Aube

A quiet, native macOS menu bar companion for your date, calendar and world clocks.

**Early development.** Aube includes a native menu bar, monthly calendar, Standard and Compact layouts, staged Settings calendar filtering via EventKit, optional world clocks, and native Open at Login registration. Native installation and OS integration validation are ongoing. Aube is distributed only through GitHub Releases.

The app uses the Horizon icon (warm cream `#F5E9DA` and charcoal `#202124`). The vector source is in [branding/horizon-app-icon.svg](branding/horizon-app-icon.svg).

## Download

**[Download Aube for macOS (beta)](https://github.com/heyhve/aube/releases)**

- Requires macOS 14 (Sonoma) or later.
- Universal disk image for Apple Silicon and Intel. Download the `.dmg` asset, open it and drag Aube to Applications.
- The beta is ad hoc signed, not Developer ID signed or notarized by Apple. macOS may warn or block installation. If it blocks launch, wait for a notarized release or build from source in Xcode. Do not disable macOS security protections.
- Release assets include a SHA-256 checksum for integrity verification.

## Run locally

Requires macOS 14 or later and Xcode.

1. Open `Aube.xcodeproj`.
2. Select the Aube scheme and My Mac.
3. Build and run (⌘R). Look for Aube in the menu bar; it does not keep a Dock icon.
4. Use the gear icon to open Settings. Turn on Compact layout for the smaller view. Click Save to apply changes.
5. To connect events, enable Show Calendar events and click Save. macOS requests Calendar full access; Aube only reads event data and does not add, edit or delete events. It uses calendars already configured on the Mac. If access was previously denied, enable it in System Settings → Privacy & Security → Calendars.

6. In Calendar Settings, choose All calendars or individual calendars once access is granted. Save to apply filtering to both event markers and the agenda. An explicit empty selection shows no events.
7. In World Clocks Settings, search for a city or IANA time zone, add it, optionally rename it, reorder using arrows, choose a time format, and Save. Use Show world clocks to hide the module without deleting your cities. Choose Layout → List (default) for compact event-style rows (time, city, difference) or Cards for three cards per row. Previous Auto preferences resolve to List. The selection applies to both popover sizes and is saved with the other settings. Date rollover is indicated by +1d/−1d (or the applicable difference), and clock offsets are relative to the Mac's time zone.

## Testing and regression checks

The [macOS CI workflow](https://github.com/heyhve/aube/actions/workflows/macos-ci.yml) runs on pushes, pull requests and manual dispatch. It executes the Swift package unit tests and compiles the native Aube app in Debug and Release without distribution signing. Any failed test or build fails the workflow. The **Tests and native builds** check is required to merge into protected `main` via pull request. CI also builds and verifies the universal beta disk image, including the compiled Horizon application icon.

Run the same checks locally:

```sh
swift test
xcodebuild -project Aube.xcodeproj -scheme Aube -configuration Debug -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO build
xcodebuild -project Aube.xcodeproj -scheme Aube -configuration Release -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO build
```

Tests exercise month grids, leap years, navigation, DST, agenda day boundaries, menu formatting and seconds scheduling decisions, calendar selection, clock time zones/search/ordering, settings migration and persistence, and login registration transitions with a fake service. Tests use isolated preferences and synthetic dates; they do not access personal events or modify OS login items.

Before release, run the [native smoke checklist](TESTING.md). CI compilation and unit tests cannot verify real Calendar permissions, login-session behavior, or the interactive appearance of the menu bar popover.

## Release process

GitHub Releases is the only distribution channel. To publish a new early beta, update `RELEASE_VERSION` and `RELEASE_NOTES.md` together in a PR targeting `main`. CI tests the code, builds the native app and verifies the universal disk image. A merge changing `RELEASE_VERSION` triggers the [beta release workflow](https://github.com/heyhve/aube/actions/workflows/release.yml), which repeats tests and packaging, then publishes a versioned prerelease and checksum. The workflow can also be manually run on `main`. It never overwrites existing releases or tags. Developer ID signing/notarization is a future public-release requirement.

To create the same beta disk image locally:

```sh
bash scripts/package-release.sh
```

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
