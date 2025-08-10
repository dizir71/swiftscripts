#!/usr/bin/env bash

# 🌐 Shell-unabhängig: Aktuelles Verzeichnis
CURRENT_DIR="$(pwd)"
FOLDER_NAME="$(basename "$CURRENT_DIR")"

# 📅 Datum im Format YYYY-MM-DD
DATE="$(date +%F)"

# 📦 ZIP-Dateiname
ZIP_NAME="${FOLDER_NAME}_backup_${DATE}.zip"

# 📁 Backup-Ziel
BACKUP_DIR="$HOME/Backups"
mkdir -p "$BACKUP_DIR"

# 🗜️ Zippen des Ordners (ohne relativen Pfad)
(cd "$CURRENT_DIR" && zip -r "$BACKUP_DIR/$ZIP_NAME" .)

# ✅ Rückmeldung
echo "✔️ Backup erstellt unter: $BACKUP_DIR/$ZIP_NAME"
