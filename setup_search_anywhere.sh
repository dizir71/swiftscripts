#!/usr/bin/env bash
#
# Installationsskript für SearchAnywhere
# Kopiert search_anywhere.sh ins System oder User-Pfad
# Version: 2025-08-10
# Autor: Roland Simmer (angepasst & optimiert)
#

set -euo pipefail

SCRIPT_NAME="search_anywhere.sh"
SOURCE_PATH="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$SCRIPT_NAME"
USER_TARGET="$HOME/info/scripts/$SCRIPT_NAME"
SYSTEM_TARGET="/usr/local/bin/$SCRIPT_NAME"

install_user() {
    echo "[INFO] Installiere für aktuellen Benutzer..."
    mkdir -p "$(dirname "$USER_TARGET")"
    cp "$SOURCE_PATH" "$USER_TARGET"
    chmod +x "$USER_TARGET"
    echo "[OK] $SCRIPT_NAME installiert unter: $USER_TARGET"
}

install_system() {
    echo "[INFO] Installiere systemweit (Adminrechte erforderlich)..."
    if [[ $EUID -ne 0 ]]; then
        echo "[PROMPT] Admin-Passwort wird benötigt..."
        sudo cp "$SOURCE_PATH" "$SYSTEM_TARGET"
        sudo chmod +x "$SYSTEM_TARGET"
    else
        cp "$SOURCE_PATH" "$SYSTEM_TARGET"
        chmod +x "$SYSTEM_TARGET"
    fi
    echo "[OK] $SCRIPT_NAME installiert unter: $SYSTEM_TARGET"
}

echo "=== SearchAnywhere Installer ==="
echo "1) Nur für mich installieren"
echo "2) Für alle Benutzer installieren (Adminrechte nötig)"
read -rp "Auswahl (1/2): " choice

case "$choice" in
    1) install_user ;;
    2) install_system ;;
    *) echo "[FEHLER] Ungültige Auswahl" && exit 1 ;;
esac

echo "=== Fertig! ==="
