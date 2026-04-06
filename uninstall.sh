#!/usr/bin/env bash

set -euo pipefail

APPLET_NAME="RealPowerApplet"
APPLET_FACTORY_ID="RealPowerAppletFactory"
DISPLAY_NAME="RealPower"
MODE="system"
PREFIX=""
DESTDIR="${DESTDIR:-}"

usage() {
    cat <<'EOF'
Usage: uninstall.sh [--mode system|user] [--prefix PATH]

Options:
  --mode system   Remove the system-wide install (default)
  --mode user     Remove the user-local install
  --prefix PATH   Remove files from a custom prefix

Notes:
  - system mode matches ./install.sh
  - user mode matches ./install-local.sh
  - DESTDIR is supported for packaging/staging paths
EOF
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --mode)
            MODE="${2:-}"
            shift 2
            ;;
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

if [ -n "$PREFIX" ] && [ "$MODE" = "user" ]; then
    printf 'Do not combine --prefix with --mode user\n' >&2
    exit 1
fi

case "$MODE" in
    system)
        if [ -n "$PREFIX" ]; then
            APPLET_EXEC_DIR="${PREFIX}/libexec/mate-panel"
            APPLET_DIR="${PREFIX}/share/mate-panel/applets"
            SERVICE_DIR="${PREFIX}/share/dbus-1/services"
        else
            APPLET_EXEC_DIR="/usr/local/libexec/mate-panel"
            APPLET_DIR="/usr/share/mate-panel/applets"
            SERVICE_DIR="/usr/share/dbus-1/services"
        fi
        ;;
    user)
        APPLET_EXEC_DIR="${HOME}/.local/libexec/mate-panel"
        APPLET_DIR="${HOME}/.local/share/mate-panel/applets"
        SERVICE_DIR="${HOME}/.local/share/dbus-1/services"
        ;;
    *)
        printf 'Invalid mode: %s\n' "$MODE" >&2
        exit 1
        ;;
esac

APPLET_EXEC="${APPLET_EXEC_DIR}/realpower.py"
APPLET_FILE="${APPLET_DIR}/org.mate.applets.${APPLET_NAME}.mate-panel-applet"
SERVICE_FILE="${SERVICE_DIR}/org.mate.panel.applet.${APPLET_FACTORY_ID}.service"

CONFLICT_FILES=(
    "/usr/local/libexec/mate-panel/battery-applet.py"
    "/usr/share/dbus-1/services/org.mate.panel.applet.BatteryAppletFactory.service"
    "/usr/share/mate-panel/applets/org.mate.applets.BatteryApplet.mate-panel-applet"
    "${HOME}/.local/libexec/mate-panel/battery-applet.py"
    "${HOME}/.local/share/dbus-1/services/org.mate.panel.applet.BatteryAppletFactory.service"
    "${HOME}/.local/share/mate-panel/applets/org.mate.applets.BatteryApplet.mate-panel-applet"
    "${HOME}/.local/share/mate-panel/applets/org.mate.panel.BatteryApplet.mate-panel-applet"
    "${HOME}/.local/libexec/mate-panel/realpower.py"
    "${HOME}/.local/share/dbus-1/services/org.mate.panel.applet.${APPLET_FACTORY_ID}.service"
    "${HOME}/.local/share/mate-panel/applets/org.mate.applets.${APPLET_NAME}.mate-panel-applet"
    "${HOME}/.local/share/mate-panel/applets/org.mate.panel.${APPLET_NAME}.mate-panel-applet"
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

if [ "$MODE" = "system" ]; then
    printf '\nAlso removed conflicting local copies under ~/.local when present.\n'
fi
