# Prayer Times plugin: design

## Why
The same feature as a built-in module needs changes in both the shell and `serpantinum-core`.
As a plugin it installs from the marketplace and needs no change to either.

## Scope
- Bar module with the next prayer and a countdown.
- Panel: opens on hover, a click pins it, a second click closes it.
- Reminder notifications while the plugin is enabled.
- Settings: calculation method, madhab, reminder minutes, open on hover, 24-hour clock.
- English and Bangla.

Not included: an on/off switch (enable or disable the plugin instead), the sun arc (the SDK
has none, so the panel uses a progress bar), and terminal commands that open the panel. There is
one IPC method, `status`, which prints the next prayer.

## Calculation
| Option | Trade-off |
| --- | --- |
| **JavaScript in the plugin (chosen)** | Offline, nothing to install, testable |
| Web API | Needs internet and sends the location away |
| Bundled binary | Hard to review |

`prayer.js` is a port of the `salah` 0.7.6 crate (MIT). Tests compare it with that crate.
One intended difference: for the Moonsighting method in the southern hemisphere the days
since the solstice are kept within one year, which `salah` does not do.

## Files
| File | Job |
| --- | --- |
| `prayer.js` | Pure calculation and reminder rules, no QML |
| `Main.qml` | State shared by every screen, one timer per minute, notifications |
| `BarPrayer.qml` | Bar module, hover and pin |
| `PrayerPanel.qml` | Panel content |

## Performance
One timer that fires at each minute boundary. No animation. The panel exists only while open.

## Permissions
`location` only.
