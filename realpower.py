#!/usr/bin/env python3

import pathlib

import gi

gi.require_version("Gtk", "3.0")
gi.require_version("MatePanelApplet", "4.0")

from gi.repository import GLib, Gtk, MatePanelApplet


APPLET_FACTORY_ID = "RealPowerAppletFactory"
UPDATE_INTERVAL_SECONDS = 10

STATUS_LABELS = {
    "Charging": "Charging",
    "Discharging": "Discharging",
    "Full": "Full",
    "Not charging": "Not charging",
    "Unknown": "Unknown",
}

BATTERY_ICONS = [
    (15, "battery-caution-symbolic"),
    (35, "battery-low-symbolic"),
    (65, "battery-good-symbolic"),
    (85, "battery-full-symbolic"),
    (100, "battery-full-charged-symbolic"),
]

BATTERY_TEXT_ICONS = [
    (15, "[ ]"),
    (35, "[-]"),
    (65, "[=]"),
    (85, "[#]"),
    (100, "[##]"),
]


class RealPowerApplet:
    def __init__(self, applet, iid):
        self.applet = applet
        self.iid = iid
        self.battery_path = self._find_battery_path()

        self.box = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=2)
        self.box.set_margin_start(4)
        self.icon = Gtk.Image.new_from_icon_name("battery-missing-symbolic", Gtk.IconSize.MENU)
        self.label = Gtk.Label(label="N/A")
        self.label.set_margin_start(6)
        self.label.set_margin_end(6)

        self.box.pack_start(self.icon, False, False, 0)
        self.box.pack_start(self.label, False, False, 0)

        self.applet.add(self.box)
        self.applet.set_tooltip_text("Battery information not available")
        self.applet.show_all()

        self._update_battery()
        GLib.timeout_add_seconds(UPDATE_INTERVAL_SECONDS, self._update_battery)

    # Read the first BAT* device from the kernel power_supply directory.
    def _find_battery_path(self):
        power_supply_dir = pathlib.Path("/sys/class/power_supply")

        if not power_supply_dir.exists():
            return None

        for child in sorted(power_supply_dir.iterdir()):
            if child.name.startswith("BAT"):
                return child

        return None

    # Read a small sysfs file and return its text value.
    def _read_value(self, name):
        if self.battery_path is None:
            return None

        try:
            return (self.battery_path / name).read_text(encoding="utf-8").strip()
        except OSError:
            return None

    def _get_battery_icon(self, capacity, status):
        if status == "Charging":
            return "battery-full-charging-symbolic"

        if status == "Full":
            return "battery-full-charged-symbolic"

        for limit, icon in BATTERY_ICONS:
            if capacity <= limit:
                return icon

        return "battery-full-symbolic"

    def _get_battery_text_icon(self, capacity, status):
        if status == "Charging":
            return "[+]"

        if status == "Full":
            return "[##]"

        for limit, icon in BATTERY_TEXT_ICONS:
            if capacity <= limit:
                return icon

        return "[##]"

    def _set_display(self, icon_name, text, fallback_text=None):
        icon_theme = Gtk.IconTheme.get_default()

        if icon_theme is not None and icon_theme.has_icon(icon_name):
            self.icon.set_from_icon_name(icon_name, Gtk.IconSize.MENU)
            self.icon.show()
            self.label.set_text(text)
            return

        self.icon.hide()
        self.label.set_text(fallback_text if fallback_text is not None else text)

    def _update_battery(self):
        capacity = self._read_value("capacity")
        status = self._read_value("status")

        if capacity is None or status is None:
            self._set_display("battery-missing-symbolic", "N/A")
            self.applet.set_tooltip_text("Battery: N/A")
            return True

        try:
            capacity_value = int(capacity)
        except ValueError:
            self._set_display("battery-missing-symbolic", "N/A")
            self.applet.set_tooltip_text("Battery: N/A")
            return True

        friendly_status = STATUS_LABELS.get(status, status)
        icon = self._get_battery_icon(capacity_value, status)
        text_icon = self._get_battery_text_icon(capacity_value, status)
        self._set_display(icon, f"{capacity}%", f"{text_icon} {capacity}%")
        self.applet.set_tooltip_text(f"Battery: {capacity}%\nStatus: {friendly_status}")
        return True


def applet_factory(applet, iid, data):
    RealPowerApplet(applet, iid)
    applet.show()
    return True


MatePanelApplet.Applet.factory_main(
    APPLET_FACTORY_ID,
    True,
    MatePanelApplet.Applet.__gtype__,
    applet_factory,
    None,
)
