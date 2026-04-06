#!/usr/bin/env bash

set -euo pipefail

APPLET_NAME="RealPowerApplet"
APPLET_FACTORY_ID="RealPowerAppletFactory"
DISPLAY_NAME="RealPower"
PREFIX=""
DESTDIR="${DESTDIR:-}"

usage() {
    cat <<'EOF'
Usage: uninstall.sh [--prefix PATH]

Options:
  --prefix PATH   Remove files from a custom prefix

Notes:
  - the default uninstall matches ./install.sh
  - DESTDIR is supported for packaging/staging paths
EOF
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --prefix)
            PREFIX="${2:-}"
            shift 2
            ;;
        --help|-h)
            usage
            exit 0
            ;;
        *)
            printf 'Unknown option: %s\n' "$1" >&2
            exit 1
            ;;
    esac
done

if [ -n "$PREFIX" ]; then
    APPLET_EXEC_DIR="${PREFIX}/libexec/mate-panel"
    APPLET_DIR="${PREFIX}/share/mate-panel/applets"
    SERVICE_DIR="${PREFIX}/share/dbus-1/services"
else
    APPLET_EXEC_DIR="/usr/local/libexec/mate-panel"
    APPLET_DIR="/usr/share/mate-panel/applets"
    SERVICE_DIR="/usr/share/dbus-1/services"
fi

APPLET_EXEC="${APPLET_EXEC_DIR}/realpower.py"
APPLET_FILE="${APPLET_DIR}/org.mate.applets.${APPLET_NAME}.mate-panel-applet"
SERVICE_FILE="${SERVICE_DIR}/org.mate.panel.applet.${APPLET_FACTORY_ID}.service"

CONFLICT_FILES=(
    "/usr/local/libexec/mate-panel/battery-applet.py"
    "/usr/share/dbus-1/services/org.mate.panel.applet.BatteryAppletFactory.service"
    "/usr/share/mate-panel/applets/org.mate.applets.BatteryApplet.mate-panel-applet"
)

rm -f \
    "${DESTDIR}${APPLET_EXEC}" \
    "${DESTDIR}${APPLET_FILE}" \
    "${DESTDIR}${SERVICE_FILE}"

for file in "${CONFLICT_FILES[@]}"; do
    rm -f "${DESTDIR}${file}"
done

printf 'Removed %s applet files:\n- %s\n- %s\n- %s\n' \
    "${DISPLAY_NAME}" \
    "${DESTDIR}${APPLET_EXEC}" \
    "${DESTDIR}${APPLET_FILE}" \
    "${DESTDIR}${SERVICE_FILE}"
