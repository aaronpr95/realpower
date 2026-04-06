#!/usr/bin/env bash

set -euo pipefail

APPLET_NAME="RealPowerApplet"
APPLET_FACTORY_ID="RealPowerAppletFactory"
APPLET_IID="OAFIID:MATE_RealPowerApplet"
DISPLAY_NAME="RealPower"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
MODE="system"
PREFIX=""
DESTDIR="${DESTDIR:-}"

usage() {
    cat <<'EOF'
Usage: install.sh [--mode system|user] [--prefix PATH]

Options:
  --mode system   Install into system MATE locations (default)
  --mode user     Install into ~/.local locations
  --prefix PATH   Install under a custom prefix

Notes:
  - system mode is the most reliable option for MATE panel discovery
  - user mode depends on how MATE is configured on the target machine
  - DESTDIR is supported for packaging/staging installs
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
            printf 'Unknown option: %s\n\n' "$1" >&2
            usage >&2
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

TARGET_APPLET_EXEC="${DESTDIR}${APPLET_EXEC}"
TARGET_APPLET_FILE="${DESTDIR}${APPLET_FILE}"
TARGET_SERVICE_FILE="${DESTDIR}${SERVICE_FILE}"
TARGET_APPLET_DIR="$(dirname "${TARGET_APPLET_FILE}")"
TARGET_SERVICE_DIR="$(dirname "${TARGET_SERVICE_FILE}")"

CONFLICT_FILES=(
    "/usr/local/libexec/mate-panel/battery-practice-applet.py"
    "/usr/share/dbus-1/services/org.mate.panel.applet.BatteryPracticeAppletFactory.service"
    "/usr/share/mate-panel/applets/org.mate.applets.BatteryPracticeApplet.mate-panel-applet"
    "${HOME}/.local/libexec/mate-panel/battery-practice-applet.py"
    "${HOME}/.local/share/dbus-1/services/org.mate.panel.applet.BatteryPracticeAppletFactory.service"
    "${HOME}/.local/share/mate-panel/applets/org.mate.applets.BatteryPracticeApplet.mate-panel-applet"
    "${HOME}/.local/share/mate-panel/applets/org.mate.panel.BatteryPracticeApplet.mate-panel-applet"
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

install -d "${DESTDIR}${APPLET_EXEC_DIR}" "${DESTDIR}${APPLET_DIR}" "${DESTDIR}${SERVICE_DIR}"
install -m 755 "${SCRIPT_DIR}/realpower.py" "${TARGET_APPLET_EXEC}"

if [ -f "${TARGET_APPLET_FILE}" ]; then
    chmod 644 "${TARGET_APPLET_FILE}"
fi

if [ -f "${TARGET_SERVICE_FILE}" ]; then
    chmod 644 "${TARGET_SERVICE_FILE}"
fi

for file in "${CONFLICT_FILES[@]}"; do
    rm -f "${DESTDIR}${file}"
done

APPLET_TMP="$(mktemp "${TARGET_APPLET_DIR}/.realpower-applet.XXXXXX")"
SERVICE_TMP="$(mktemp "${TARGET_SERVICE_DIR}/.realpower-service.XXXXXX")"

cat > "${APPLET_TMP}" <<EOF
[Applet Factory]
Id=${APPLET_FACTORY_ID}
InProcess=false
Location=${APPLET_EXEC}
Name=${DISPLAY_NAME} Applet Factory
Description=Simple battery applet for MATE

[${APPLET_NAME}]
Name=${DISPLAY_NAME}
Description=Show battery percentage and status
Icon=battery
MateComponentId=${APPLET_IID}
EOF

cat > "${SERVICE_TMP}" <<EOF
[D-BUS Service]
Name=org.mate.panel.applet.${APPLET_FACTORY_ID}
Exec=${APPLET_EXEC}
EOF

chmod 644 "${APPLET_TMP}" "${SERVICE_TMP}"

mv "${APPLET_TMP}" "${TARGET_APPLET_FILE}"
mv "${SERVICE_TMP}" "${TARGET_SERVICE_FILE}"

printf 'Installed to:\n- %s\n- %s\n- %s\n' \
    "${TARGET_APPLET_EXEC}" \
    "${TARGET_APPLET_FILE}" \
    "${TARGET_SERVICE_FILE}"

if [ "$MODE" = "user" ]; then
    printf '\nNote: user installs depend on MATE discovering ~/.local applet entries on this machine.\n'
fi
