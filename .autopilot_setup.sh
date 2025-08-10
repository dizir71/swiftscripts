# Stelle sicher, du stehst im Projekt-Root (dort wo .git liegt oder liegen soll)
pwd

# Git initialisieren, falls noch nicht geschehen
git init

# Setup-Skript erstellen und sofort ausführen
cat > .autopilot_setup.sh <<'SH'
#!/usr/bin/env bash
set -euo pipefail

REPO="$(pwd)"
AP_DIR="$REPO/.autopilot"
PATCH_DIR="$REPO/.autopilot_patches"
BACKUP_DIR="$REPO/.autopilot_backups"
WATCH="$AP_DIR/autopilot_watch.sh"
APPLY="$AP_DIR/apply_patch.sh"
PLIST="$HOME/Library/LaunchAgents/com.roland.autopilot.$(basename "$REPO").plist"

mkdir -p "$AP_DIR" "$PATCH_DIR" "$BACKUP_DIR"

# fswatch installieren (falls fehlt)
if ! command -v fswatch >/dev/null 2>&1; then
  if command -v brew >/dev/null 2>&1; then
    brew install fswatch
  else
    echo "Bitte Homebrew installieren: https://brew.sh" >&2
    exit 1
  fi
fi

# apply_patch.sh – wendet EINEN Patch an, mit Backup + Push + Xcode-Fokus
cat > "$APPLY" <<'EOS'
#!/usr/bin/env bash
set -euo pipefail
PATCH="$1"

# Repo-Root und Sicherungsordner
ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
cd "$ROOT"
BACKUP_DIR="$ROOT/.autopilot_backups"

# Datum/Tag
TS="$(date +"%Y-%m-%dT%H%M%S")"
BRANCH="$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo main)"

# Backup: pre-patch Commit + Tag
git add -A || true
if ! git diff --quiet --cached || ! git diff --quiet; then
  git commit -m "autopilot: checkpoint before patch $TS" || true
fi
git tag -f "backup-$TS" || true

# Patch sichern
mkdir -p "$BACKUP_DIR"
cp -f "$PATCH" "$BACKUP_DIR/$(basename "$PATCH" .patch)-$TS.patch"

# Patch anwenden
git apply --whitespace=fix "$PATCH"

# Committen
git add -A
git commit -m "autopilot: apply $(basename "$PATCH") @ $TS" || true

# Push zu origin (falls vorhanden)
if git remote get-url origin >/dev/null 2>&1; then
  git push origin "$BRANCH" || true
  git push origin --tags || true
fi

# Xcode automatisch reload/fokussieren
openTarget=""
if compgen -G "*.xcworkspace" > /dev/null; then
  openTarget="$(ls -1 *.xcworkspace | head -n1)"
elif compgen -G "*.xcodeproj" > /dev/null; then
  openTarget="$(ls -1 *.xcodeproj | head -n1)"
else
  openTarget="."
fi
# Öffnen (bringt Xcode nach vorn und triggert Rescan)
open -a "Xcode" "$openTarget" >/dev/null 2>&1 || true
# In den Vordergrund
/usr/bin/osascript -e 'tell application "Xcode" to activate' >/dev/null 2>&1 || true

echo "✅ Patch angewendet: $PATCH"
EOS
chmod +x "$APPLY"

# watcher – überwacht .autopilot_patches und ruft apply_patch.sh auf
cat > "$WATCH" <<EOS
#!/usr/bin/env bash
set -euo pipefail
ROOT="$REPO"
PATCH_DIR="$ROOT/.autopilot_patches"
APPLY="$ROOT/.autopilot/apply_patch.sh"

mkdir -p "\$PATCH_DIR"

echo "🔭 Autopilot Watch läuft für: \$ROOT"
exec fswatch -0 "\$PATCH_DIR" | while IFS= read -r -d '' _; do
  for p in "\$PATCH_DIR"/*.patch; do
    [ -f "\$p" ] || continue
    echo "↪︎ Finde Patch: \$p"
    if "\$APPLY" "\$p"; then
      rm -f "\$p"
    else
      echo "❌ Fehler beim Anwenden: \$p (Datei bleibt erhalten)"
    fi
  done
done
EOS
chmod +x "$WATCH"

# LaunchAgent (startet den Watcher beim Login)
cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>com.roland.autopilot.$(basename "$REPO")</string>
  <key>ProgramArguments</key>
  <array>
    <string>/bin/zsh</string>
    <string>-lc</string>
    <string>cd $(/usr/bin/python3 -c 'import os,sys;print(os.path.realpath(sys.argv[1]))' "$REPO") && ./.autopilot/autopilot_watch.sh</string>
  </array>
  <key>RunAtLoad</key>
  <true/>
  <key>KeepAlive</key>
  <true/>
  <key>StandardOutPath</key>
  <string>$HOME/Library/Logs/autopilot.$(basename "$REPO").out.log</string>
  <key>StandardErrorPath</key>
  <string>$HOME/Library/Logs/autopilot.$(basename "$REPO").err.log</string>
</dict>
</plist>
EOF

# Agent laden (neu)
launchctl unload "$PLIST" >/dev/null 2>&1 || true
launchctl load "$PLIST"

echo "✅ Autopilot eingerichtet."
echo "   Patch-Ordner: $PATCH_DIR"
echo "   Backups:      $BACKUP_DIR"
echo "   Watcher:      $WATCH"
echo "   LaunchAgent:  $PLIST"
SH

chmod +x .autopilot_setup.sh
./.autopilot_setup.sh
