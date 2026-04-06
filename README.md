# RealPower Applet for MATE

Small battery applet for the MATE panel.

RealPower reads its battery data directly from Linux `sysfs`, specifically from the first `BAT*` device found under `/sys/class/power_supply/`. In practice, it reads values like `/sys/class/power_supply/BAT0/capacity` and `/sys/class/power_supply/BAT0/status`.

This is different from the desktop battery indicator shown by MATE or the system tray. The system indicator usually gets its information from `UPower`, which aggregates battery information and may calculate a different percentage from the raw `sysfs` values.

## Screenshot

![RealPower screenshot](assets/screenshot.png)

It shows:

- the current battery percentage
- the current battery status
- a simple battery icon when the icon theme provides one
- a text fallback when no matching icon is available

The applet uses `sysfs` on purpose because it keeps the code simple and easy to study.

## Project Files

- `battery-applet.py`: main applet code
- `install.sh`: main installer for system-wide MATE installs
- `install-local.sh`: wrapper for user-local installs
- `uninstall.sh`: removes an installed copy
- `uninstall-local.sh`: removes a user-local install
- `LICENSE`: MIT license for sharing the project
- `README.md`: quick usage notes for the project

## Requirements

- MATE panel
- Python 3
- `python3-gi`
- `gir1.2-matepanelapplet-4.0`
- a battery exposed by Linux under `/sys/class/power_supply/BAT*`

On Debian, Ubuntu, Linux Mint, or MATE-based systems, the important runtime packages are usually already present when the panel supports applets.

## Install

Recommended for MATE:

```bash
cd /path/to/realpower
sudo ./install.sh
mate-panel --replace &
```

Then add it from the panel:

- right click the MATE panel
- choose `Add to Panel...`
- search for `RealPower`

Other install options:

```bash
# user install
./install-local.sh

# custom prefix install
sudo ./install.sh --prefix /usr/local
```

`./install.sh` is the recommended option because system installs are the most reliable for MATE panel discovery.

## Update After Changes

When you edit `battery-applet.py`, reinstall it and reload the panel:

```bash
cd /path/to/realpower
sudo ./install.sh
mate-panel --replace &
```

If the panel still shows an old version, remove the applet and add it again.

## Uninstall

```bash
cd /path/to/realpower
sudo ./uninstall.sh --mode system
mate-panel --replace &
```

For a local uninstall:

```bash
cd /path/to/realpower
./uninstall-local.sh
mate-panel --replace &
```

You can also use `--mode user` or `--prefix /some/path` with `uninstall.sh`.

## Current Behavior

- reads the first `BAT*` device found in `/sys/class/power_supply`
- updates every 10 seconds
- shows `N/A` if battery data cannot be read
- tooltip shows percentage and status

## How It Gets Battery Data

RealPower reads small text files from Linux `sysfs`:

- `/sys/class/power_supply/BAT0/capacity`
- `/sys/class/power_supply/BAT0/status`

The applet looks for the first battery device whose name starts with `BAT`, such as `BAT0`, and then reads:

- `capacity` for the battery percentage
- `status` for values like `Charging`, `Discharging`, or `Full`

This keeps the code easy to follow because it avoids extra layers such as D-Bus calls.

By contrast, the desktop battery indicator usually gets its information from `UPower`. `UPower` aggregates battery data and can report a different percentage from the raw `sysfs` value, so seeing different numbers is expected.

## Troubleshooting

- `RealPower` does not appear in `Add to Panel...`
  - reinstall with `sudo ./install.sh --mode system`
  - reload the panel with `mate-panel --replace &`
  - if needed, log out and log back in

- The panel shows an old version
  - reinstall with `sudo ./install.sh --mode system`
  - remove the applet from the panel and add it again

- The applet shows `N/A`
  - check `ls /sys/class/power_supply`
  - confirm a battery device exists, such as `BAT0`
  - confirm the files `capacity` and `status` exist inside that battery directory

- The percentage does not match the system indicator
  - this is normal for this project
  - RealPower reads `sysfs`
  - the system indicator usually reads `UPower`

- The icon is missing
  - the applet falls back to text like `[-] 29%` when the current icon theme does not provide the expected symbolic battery icon

## Notes

- RealPower reads directly from `/sys/class/power_supply`, while the system indicator usually reads through `UPower`.
- Because of that, the percentage shown by RealPower can differ from the percentage shown by the system battery indicator.
- This project is intentionally simple.
- The installer writes generated `.mate-panel-applet` and `.service` files at install time, so the repo stays portable and does not depend on your local workspace path.
- Absolute paths inside `install.sh` are install destinations used by MATE on the target system, not paths to your source checkout.

## License

This project is released under the MIT License. See `LICENSE`.
