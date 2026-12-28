# System Menu

A small macOS-style system menu for the KDE Plasma 6 panel: a plain text menu
with About This System, System Settings, your package manager, Recent Apps,
Force Quit, Sleep, Restart, Shut Down, Lock Screen and Log Out.

![System Menu with the Recent Apps submenu open](screenshot.png)

- The package manager is detected automatically, or pick any installed app and
  menu text in the widget settings
- Automatic or fixed panel icon size
- Opens right under its icon, even over a dock, where KWin pushes normal menus aside
- Force Quit lists open apps, or lets you click the window to kill
- Power options your system doesn't support are hidden

## Install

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
Then upload the new file to the KDE Store by hand; it has no upload API.

To build locally: `./build.sh` writes `dist/system-menu-<version>.plasmoid`.

## Requirements

Plasma 6.0 or newer. It uses Plasma's internal `kicker` and `sessions` modules,
which aren't stable public APIs, so a future release could require an update.

## License

GPL-2.0-or-later. See [LICENSE](LICENSE).
