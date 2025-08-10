#!/bin/bash

echo "🔍 Überprüfe fish-Installation für ARM64..."

# Aktuelle Shell
current_shell=$(dscl . -read ~/ UserShell | awk '{print $2}')
echo "👤 Aktuelle Login-Shell: $current_shell"

# Architecture
arch_name=$(uname -m)
echo "🧠 Architektur: $arch_name"

# Prüfung: fish vorhanden?
fish_bin=$(which fish 2>/dev/null)
if [ -z "$fish_bin" ]; then
    echo "❌ fish ist nicht im PATH!"
    exit 1
else
    echo "✅ fish im PATH: $fish_bin"
fi

# Prüfung: Architektur von fish
fish_arch=$(file "$fish_bin")
echo "🔍 fish binary Info: $fish_arch"
if echo "$fish_arch" | grep -q "arm64"; then
    echo "✅ fish ist ARM64-kompatibel"
else
    echo "❌ fish ist NICHT ARM64-kompatibel"
fi

# Prüfung: Symlink korrekt?
if [ -L /usr/local/bin/fish ]; then
    echo "✅ Symlink /usr/local/bin/fish existiert → $(readlink /usr/local/bin/fish)"
else
    echo "⚠️ Kein Symlink bei /usr/local/bin/fish"
fi

# Prüfung: /etc/shells Eintrag
if grep -q "/opt/homebrew/bin/fish" /etc/shells; then
    echo "✅ /etc/shells enthält /opt/homebrew/bin/fish"
else
    echo "⚠️ /etc/shells enthält NICHT den Eintrag für fish (ARM64)"
fi

# Prüfung: Login-Shell
if [ "$current_shell" == "/opt/homebrew/bin/fish" ]; then
    echo "✅ fish ist als Login-Shell gesetzt"
else
    echo "⚠️ fish ist NICHT als Login-Shell gesetzt!"
fi

echo "📦 fish-Version: $(fish --version)"
echo "🎉 Kontrolle abgeschlossen."
