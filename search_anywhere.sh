#!/bin/bash
# =====================================================
# SearchAnywhere – Fuzzy-Suche für macOS & Linux
# Version: 1.0.0
# Datum: 2025-08-10
# Autor: Roland / Anpassung für All-Fuzzy_search App
# =====================================================

# ========================
# Versionierungs-Handling
# ========================
SCRIPT_VERSION="1.0.0"
VERSION_FILE="$HOME/.search_anywhere_version"

# Prüfen ob Version gespeichert ist
if [[ -f "$VERSION_FILE" ]]; then
    INSTALLED_VERSION=$(cat "$VERSION_FILE")
    if [[ "$INSTALLED_VERSION" != "$SCRIPT_VERSION" ]]; then
        echo "🔄 Hinweis: Neue Version erkannt ($SCRIPT_VERSION, installiert war $INSTALLED_VERSION)"
        echo "$SCRIPT_VERSION" > "$VERSION_FILE"
    else
        echo "✅ SearchAnywhere Version $SCRIPT_VERSION ist aktuell."
    fi
else
    echo "ℹ️  Erstinstallation – Version $SCRIPT_VERSION wird gespeichert."
    echo "$SCRIPT_VERSION" > "$VERSION_FILE"
fi

# ========================
# Standard-Konfiguration
# ========================
FORCE_DOTGLOB=false
USE_RGA=false
USE_OCR=false
DO_PREOCR=false
PREOCR_MAX=40
ALLOW_INSTALL=false

# Parameter
while [[ "$#" -gt 0 ]]; do
    case "$1" in
        --dotglob) FORCE_DOTGLOB=true ;;
        --rga) USE_RGA=true ;;
        --ocr) USE_OCR=true ;;
        --preocr) DO_PREOCR=true ;;
        *) QUERY="$1" ;;
    esac
    shift
done

# Suchbereich & Modus
SCOPE_PATH="${SCOPE_PATH:-$HOME}"
MODE_FILE="${MODE_FILE:-0}"

# Header
echo "=== SearchAnywhere Script gestartet ==="
echo "Version: $SCRIPT_VERSION"
echo "Suchbereich (SCOPE_PATH): $SCOPE_PATH"
echo "Suchmodus (MODE_FILE): $MODE_FILE"
echo "USE_RGA: $USE_RGA"
echo "USE_OCR: $USE_OCR"
echo "DO_PREOCR: $DO_PREOCR (PREOCR_MAX=$PREOCR_MAX)"
echo "FORCE_DOTGLOB: $FORCE_DOTGLOB"
echo "ALLOW_INSTALL: $ALLOW_INSTALL"
echo "========================================"

# Tools prüfen
for tool in fzf rg fd; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "❌ Fehler: $tool ist nicht installiert."
        exit 1
    fi
done

# Falls DOTGLOB aktiv
if $FORCE_DOTGLOB; then
    shopt -s dotglob
fi

# Hauptsuche
if [[ "$MODE_FILE" -eq 0 ]]; then
    # Dateiinhalt durchsuchen
    fd --type f --hidden --follow . "$SCOPE_PATH" \
        | rg --color=always --line-number --no-heading "${QUERY:-.}" \
        | fzf --ansi --preview 'bat --style=numbers --color=always {} | head -200'
else
    # Dateinamen durchsuchen
    fd --type f --hidden --follow "${QUERY:-.}" "$SCOPE_PATH" \
        | fzf --ansi --preview 'bat --style=numbers --color=always {} | head -200'
fi
