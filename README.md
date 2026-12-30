# Prayer Times for Serpantinum

The next prayer and its countdown in your bar, today's times in a panel, and a reminder before each
prayer. Times are calculated on your machine; nothing is sent anywhere.

![Prayer Times panel](preview.png)

## Install

From the marketplace, once listed, or directly:

```sh
serpantinum plugin install Miskat362/serpantinum-prayer-times
```

Then add **Prayer Times** to your bar in **Settings → Bar → General**, and set your location in
**Settings → General** if it is not set yet.

## Use

- Hover the module to see today's times. Click to keep the panel open, click again to close it.
- `serpantinum plugin ipc miskat362.prayer-times status` prints the next prayer.

## Settings

In **Settings → Plugins → Prayer Times**:

| Setting | Default |
| --- | --- |
| Calculation method | Muslim World League. Karachi is usual in Bangladesh, India and Pakistan |
| Asr calculation | Shafi (also Maliki and Hanbali). Choose Hanafi for the later time |
| Reminders | On |
| Reminder, minutes before | 10 (0 to 180) |
| Open on hover | On |
| 24-hour clock | On |

Please compare the times with your local mosque and pick the method that matches.

## Permissions

`location`, to calculate the times for where you are. No programs and no internet access.

## Good to know

- Reminders are sent while the shell is running and the plugin is on.
- Times are shown in your computer's timezone.
- Near the poles, on days when the sun does not rise or set, no times are shown.
- The bar module uses the shell's `HoverMenuController` and a Quickshell popup window, as in the
  [bar module guide](https://serpantinum.dev/plugins/bar-modules).

## Development

```sh
serpantinum plugin link .        # load this folder, reloads on save
serpantinum plugin validate .
node --test test/prayer.test.mjs
QML_XHR_ALLOW_FILE_READ=1 QT_QPA_PLATFORM=offscreen qml test/engine.qml
```

Both test commands compare `prayer.js` with 1284 results of the salah 0.7.6 crate. The second one
runs inside the QML JavaScript engine, which behaves differently from Node in places.
See [docs/design.md](docs/design.md) for how it is put together.

Bug reports and suggestions are welcome.
