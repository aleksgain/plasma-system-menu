# System Menu

[![KDE Store](https://img.shields.io/badge/KDE%20Store-System%20Menu-1d99f3?logo=kde&logoColor=white)](https://store.kde.org/p/2385615/)

A small macOS-style system menu for the KDE Plasma 6 panel: a plain text menu
with About This System, System Settings, your package manager, Recent Apps,
Force Quit, Sleep, Restart, Shut Down, Lock Screen and Log Out.

![System Menu with the Recent Apps submenu open](screenshot.png)

- The package manager is detected automatically, or pick any installed app and
  menu text in the widget settings
- Automatic or fixed panel icon size
- Opens right under its icon, even over a dock, where KWin pushes normal menus aside
- Force Quit the app you were just using, after a confirmation. **Other Apps…**
  lists everything that's open, and from there **Pick a Window…** lets you click
  the window to kill
- Power options your system doesn't support are hidden

## Install

From the [KDE Store](https://store.kde.org/p/2385615/): right-click your panel → **Add Widgets…** → **Get New Widgets…** → **Download New Plasma Widgets…** → search for **System Menu**.

From source:

```sh
git clone https://github.com/aleksgain/plasma-system-menu.git
cd plasma-system-menu
kpackagetool6 -t Plasma/Applet -i package     # first install
kpackagetool6 -t Plasma/Applet -u package     # update an existing install
```

Then add **System Menu** to a panel like any other widget. After an update,
restart Plasma to load the new version: `systemctl --user restart plasma-plasmashell`.

## Releasing

Bump `Version` in `package/metadata.json` and push to `main`. The
[Release workflow](.github/workflows/release.yml) then tags the commit, builds
the `.plasmoid` and publishes it on the
[Releases page](https://github.com/aleksgain/plasma-system-menu/releases).
Then upload the new file on the [KDE Store page](https://store.kde.org/p/2385615/) by hand; the store has
no upload API.

To build locally: `./build.sh` writes `dist/system-menu-<version>.plasmoid`.

## Requirements

Plasma 6.0 or newer. It uses Plasma's internal `kicker` and `sessions` modules,
which aren't stable public APIs, so a future release could require an update.

## License

GPL-2.0-or-later. See [LICENSE](LICENSE).
