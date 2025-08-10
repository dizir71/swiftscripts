#!/usr/bin/env bash
set -Eeuo pipefail

APP_NAME="SearchAnywhere GUI"
SCRIPT_PATH="$HOME/info/scripts/search_anywhere.sh"
APP_DIR="$HOME/Applications"
APP_PATH="$APP_DIR/${APP_NAME}.app"
DESKTOP_LINK="$HOME/Desktop/${APP_NAME}.app"
ICON_SRC="/System/Library/CoreServices/CoreTypes.bundle/Contents/Resources/ToolbarSearch.icns"

[ -f "$SCRIPT_PATH" ] || { echo "Fehlt: $SCRIPT_PATH"; exit 1; }
mkdir -p "$APP_DIR"

# AppleScript mit einfachen GUI-Schritten (Mode, Scope, Toggles)
TMP_AS="$HOME/.tmp_searchanywhere_gui.applescript"
cat > "$TMP_AS" <<'OSA'
on run
  set warmTitle to "SearchAnywhere – Schnellstart"
  -- Mode
  set modeChoices to {"🔎 Inhalte (rg/rga)", "📄 Dateinamen (fd/find)"}
  set modeSel to (choose from list modeChoices with prompt "Modus wählen:" with title warmTitle default items {"🔎 Inhalte (rg/rga)"} without multiple selections allowed)
  if modeSel is false then return
  set modeSel to item 1 of modeSel

  -- Scope (per Shell ermitteln, in Liste anzeigen)
  set scopeList to do shell script "/bin/bash -lc '_detect_scopes_core(){ local s=(); s+=(\"$HOME::Home-Verzeichnis\"); icl=\"$HOME/Library/Mobile Documents/com~apple~CloudDocs\"; [ -d \"$icl\" ] && s+=(\"$icl::iCloud Drive\"); cs=\"$HOME/Library/CloudStorage\"; if [ -d \"$cs\" ]; then for d in $cs/GoogleDrive* $cs/Google\\ Drive*; do [ -d \"$d\" ] && s+=(\"$d::Google Drive\"); done; for d in $cs/OneDrive*; do [ -d \"$d\" ] && s+=(\"$d::OneDrive\"); done; for d in $cs/Dropbox*; do [ -d \"$d\" ] && s+=(\"$d::Dropbox\"); done; fi; [ -d \"$HOME/Dropbox\" ] && s+=(\"$HOME/Dropbox::Dropbox (klassisch)\"); [ -d \"$HOME/info\" ] && s+=(\"$HOME/info::~/info\"); [ -d \"$HOME/Desktop/GitHub\" ] && s+=(\"$HOME/Desktop/GitHub::~/Desktop/GitHub\"); s+=(\"/::Ganzes System (langsam, ggf. sudo nötig)\"); printf \"%s\\n\" \"${s[@]}\"; }; _detect_scopes_core | awk -F'::' '{print $2\" (\"$1\")\"}'"
  set AppleScript's text item delimiters to linefeed
  set scopeItems to text items of scopeList
  set scopeSel to (choose from list scopeItems with prompt "Bereich wählen:" with title warmTitle default items {item 1 of scopeItems} without multiple selections allowed)
  if scopeSel is false then return
  set scopeSel to item 1 of scopeSel
  set scopePath to do shell script "echo " & quoted form of scopeSel & " | awk -F'[()]' '{print $(NF-1)}'"

  -- Toggles (ja/nein)
  display dialog "PDF/Office Volltext (rga) aktivieren?" with title warmTitle buttons {"Nein", "Ja"} default button "Ja"
  set useRGA to (button returned of result is "Ja")

  display dialog "OCR Preview für Bild-PDFs aktivieren?" with title warmTitle buttons {"Nein", "Ja"} default button "Ja"
  set useOCR to (button returned of result is "Ja")

  display dialog "Pre-OCR vor der Suche ausführen?" with title warmTitle buttons {"Nein", "Ja"} default button "Nein"
  set doPre to (button returned of result is "Ja")

  set preMax to "40"
  if doPre then
    set preMax to text returned of (display dialog "Maximale Anzahl PDFs für Pre-OCR:" default answer "40" with title warmTitle)
  end if

  display dialog "dotglob (Shell-Globs auf versteckte Dateien) aktivieren?" with title warmTitle buttons {"Nein", "Ja"} default button "Nein"
  set dotglobOn to (button returned of result is "Ja")

  display dialog "Fehlende Tools automatisch via brew installieren?" with title warmTitle buttons {"Nein", "Ja"} default button "Nein"
  set allowInstall to (button returned of result is "Ja")

  -- Flags zusammenbauen
  set flags to ""
  if useRGA then set flags to flags & " --rga"
  if useOCR then set flags to flags & " --ocr"
  if doPre then set flags to flags & " --preocr --preocr-max " & preMax
  if dotglobOn then set flags to flags & " --dotglob"
  if allowInstall then set flags to flags & " --install"

  -- Start
  set cmd to "/bin/bash -lc " & quoted form of (quoted form of POSIX path of ("$HOME" as text) & "info/scripts/search_anywhere.sh" & quoted form of (" " & flags))
  if modeSel is "📄 Dateinamen (fd/find)" then
    set env to "MODE_FILE=1"
  else
    set env to "MODE_FILE="
  end if
  set env2 to "SCOPE_PATH=" & quoted form of scopePath
  do shell script env2 & " " & env & " " & cmd with administrator privileges
end run
OSA

/usr/bin/osacompile -o "$APP_PATH" "$TMP_AS"
rm -f "$TMP_AS"

# Icon setzen
if [ -f "$ICON_SRC" ] && [ -d "$APP_PATH/Contents/Resources" ]; then
  cp "$ICON_SRC" "$APP_PATH/Contents/Resources/applet.icns"
  /usr/libexec/PlistBuddy -c "Set :CFBundleIconFile applet.icns" "$APP_PATH/Contents/Info.plist" 2>/dev/null || true
fi

# Desktop-Link
rm -f "$DESKTOP_LINK"
ln -s "$APP_PATH" "$DESKTOP_LINK"

echo "Fertig:"
echo "• App: $APP_PATH"
echo "• Desktop-Link: $DESKTOP_LINK"
