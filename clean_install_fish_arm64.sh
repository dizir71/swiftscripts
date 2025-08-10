#!/bin/bash

echo "🐟 Starte Komplett-Reparatur für fish auf Apple Silicon..."

# Prüfe Architektur
arch_name=$(uname -m)
if [ "$arch_name" != "arm64" ]; then
  echo "❌ Du bist NICHT im ARM64-Terminal! Bitte starte mit: arch -arm64 /bin/bash"
  exit 1
fi
echo "✅ ARM64-Terminal erkannt."

# ARM- und Intel-Homebrew Pfade
BREW_ARM="/opt/homebrew/bin/brew"
BREW_INTEL="/usr/local/bin/brew"

# Fish komplett deinstallieren
echo "🧹 Entferne alle alten fish-Versionen..."
if [ -x "$BREW_INTEL" ]; then
  $BREW_INTEL uninstall --force fish || true
fi
if [ -x "$BREW_ARM" ]; then
  $BREW_ARM uninstall --force fish || true
fi
sudo rm -f /usr/local/bin/fish
sudo rm -f /opt/homebrew/bin/fish

# Neuinstallation mit ARM64-Homebrew
echo "📥 Installiere fish ARM64 über Homebrew..."
$BREW_ARM install fish

# Prüfung ob installiert
if [ ! -f /opt/homebrew/bin/fish ]; then
  echo "❌ Fish wurde nicht korrekt installiert!"
  exit 2
fi

# Ersetze systemweiten Pfad
echo "🔗 Erstelle Symlink nach /usr/local/bin/fish ..."
sudo ln -sf /opt/homebrew/bin/fish /usr/local/bin/fish

# Fish in /etc/shells eintragen
if ! grep -q "/opt/homebrew/bin/fish" /etc/shells; then
  echo "➕ Trage fish in /etc/shells ein ..."
  echo "/opt/homebrew/bin/fish" | sudo tee -a /etc/shells
fi

# Optional als Standardshell
read -p "❓ Möchtest du fish dauerhaft als Login-Shell setzen? (j/n): " confirm
if [[ "$confirm" == "j" ]]; then
  chsh -s /opt/homebrew/bin/fish
  echo "✅ fish ist jetzt deine Login-Shell."
fi

# Prüfung
echo "📄 Fish-Details:"
file /opt/homebrew/bin/fish
which fish
echo "✅ fish wurde ARM64-bereinigt installiert!"
