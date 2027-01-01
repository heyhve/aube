# Native smoke test

Run this on an installed development build on a Mac, using a local test calendar if possible. Do not rely on CI alone for OS integrations or visual behavior.

## Every feature/UI change

- [ ] `swift test` and both Xcode builds pass; GitHub Actions successful for the matching commit.
- [ ] Launch and quit Aube; menu bar icon/date appear, no Dock icon, popover and Settings open and dismiss.
- [ ] Open/close repeatedly, navigate both directions across a year boundary, select a day and return to Today.
- [ ] Set Standard and Compact; confirm the selected layout and menu format persist after quitting/reopening.
- [ ] Check menu format date-only, 12/24 hours, seconds, custom pattern, icon visibility; confirm minute/second ticks without reopening.
- [ ] Edit settings across tabs, Cancel and reopen (no changes); repeat with Save (changes applied).

## Calendar (on a test calendar)

- [ ] Enable events and accept permission (Calendar off must not ask for access). Confirm agenda and markers display events.
- [ ] Check denied/revoked access, no events, all-day, zero-duration events if available, overlapping/multi-day events, midnight boundaries, long titles, and busy-day overflow.
- [ ] Select All calendars, individual calendars, and no calendars; confirm both markers and events reflect the selection. Change a test event in Calendar and verify refresh.
- [ ] Confirm no calendar events are created or changed by Aube.

## World Clocks

- [ ] Add Paris, Toronto, Tokyo and a fractional-offset zone; search both city names and IANA identifiers, rename, reorder, remove and restart.
- [ ] Change Cards/List in both popover sizes. Verify 0/1/3/7+ cities, single-line rows, card overflow, long labels, and rollover indicators.
- [ ] Hide/show module without losing cities or order; verify 12/24-hour time and offsets against the system clock.
- [ ] Check wake and time-zone changes, light/dark mode, tooltips, VoiceOver and keyboard accessibility, and popover fit near screen edges.

## Open at Login (installed app)

- [ ] Install Aube.app at a stable path; quit any Xcode-run instance.
- [ ] Enable Open at Login and Save; inspect System Settings → General → Login Items & Extensions, approve if necessary.
- [ ] Sign out/in; confirm Aube launches. Disable and Save, repeat sign-out/in; confirm it no longer launches automatically.
- [ ] Confirm Cancel never registers/unregisters the app. Check a denied/failed registration is reported rather than silently saved.

Record macOS version, Xcode version, commit SHA, layout, and any reproducible issue. AppIntents/linkd runtime warnings should be tracked separately from actual functional failures.
