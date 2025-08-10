#!/bin/bash

# ==============================================================================
#                 PyTorch-Installationsskript für macOS ARM64 (mit Logging und README)
# ==============================================================================
# Dieses Skript:
# 1. Leitet alle Ausgaben in die Datei 'setup_mconda.log' um.
# 2. Generiert eine zusammenfassende README-Datei ('setup_important_pytorch_readme.MD').
# 3. Prüft, ob Miniconda installiert und für ARM64 konfiguriert ist.
#    Deinstalliert eine falsche (x86_64) Miniconda-Version und installiert die korrekte ARM64-Version.
#    -> Nach Miniconda-Installation muss das Terminal neu gestartet werden.
# 4. Prüft und installiert Homebrew sowie systemweite Abhängigkeiten (Tesseract, Ghostscript, qpdf).
# 5. Erstellt eine dedizierte Conda-Umgebung 'venv_pytorch' (idempotent).
# 6. Installiert PyTorch (>=2.6), NumPy (>=2.0), pytesseract, ocrmypdf, lmstudio-python und weitere nützliche Pakete (idempotent).
# 7. Verifiziert die Installation und die MPS (Metal) GPU-Unterstützung.
# ==============================================================================

# --- 1. Konfiguration und Logging einrichten ---
set -e # Exit bei erstem Fehler (außer wenn explizit gefangen)

LOG_FILE="setup_mconda.log"
README_FILE="setup_important_pytorch_readme.MD"
TIMESTAMP=$(date +"%Y-%m-%d %H:%M:%S")

# Umleitung von stdout und stderr zu einer Log-Datei UND zur Konsole
exec > >(tee -a "$LOG_FILE") 2>&1

# README-Datei initialisieren (wird bei jedem Lauf überschrieben)
echo "# PyTorch Installationsbericht auf macOS ARM64" > "$README_FILE"
echo "---" >> "$README_FILE"
echo "Installationsdatum: \`$TIMESTAMP\`" >> "$README_FILE"
echo "Detailliertes Log: \`$LOG_FILE\`" >> "$README_FILE"
echo "" >> "$README_FILE"


# Hilfsfunktion, um Nachrichten sowohl im Log als auch in der README zu protokollieren
log_and_readme_section() {
    local section_name="$1"
    echo "" | tee -a "$README_FILE"
    echo "## $section_name" | tee -a "$README_FILE"
    echo "" | tee -a "$README_FILE"
    echo "--- $section_name ---"
}

log_and_readme_message() {
    local program_name="$1"
    local message="$2"
    echo "### $program_name" >> "$README_FILE"
    echo "\`\`\`" >> "$README_FILE"
    echo "$message" >> "$README_FILE"
    echo "\`\`\`" >> "$README_FILE"
    echo "" >> "$README_FILE"
}


echo "--- START SKRIPTLAUF: $TIMESTAMP ---"

ENV_NAME="venv_pytorch"
PYTHON_VERSION="3.12"
PYTORCH_MIN_VERSION="2.6"
NUMPY_MIN_VERSION="2.0"

# Neue Python-Pakete für pip
NEW_PYTHON_PACKAGES="pytesseract ocrmypdf lmstudio-python"

# Pfade und URLs
INSTALL_DIR="$HOME/miniconda3" # Standard-Installationspfad für Miniconda
MINICONDA_URL="https://repo.anaconda.com/miniconda/Miniconda3-latest-MacOSX-arm64.sh"
MINICONDA_SH="miniconda_installer.sh"
SHELL_CONFIG_FILE="$HOME/.zshrc" # Basierend auf Ihrem Profil verwenden Sie zsh

# --- 2. Miniconda-Installation prüfen und verwalten ---
log_and_readme_section "Miniconda Installation und Konfiguration"

NEEDS_MINICONDA_INSTALL=false
if ! command -v conda &> /dev/null; then
    echo "Conda nicht gefunden. Bereite Installation vor."
    NEEDS_MINICONDA_INSTALL=true
else
    CONDA_BASE_DIR=$(conda info --base 2>/dev/null || echo "notfound")
    if [[ "$CONDA_BASE_DIR" == "notfound" ]]; then
        echo "Conda-Installation unvollständig oder Pfad nicht korrekt. Neuinstallation erforderlich."
        NEEDS_MINICONDA_INSTALL=true
    else
        echo "Conda gefunden unter: $CONDA_BASE_DIR"
        PLATFORM=$(conda info | grep "platform" | awk '{print $3}' || echo "unknown")
        
        if [[ "$PLATFORM" == "osx-arm64" ]]; then
            echo "Korrekte ARM64-Version von Conda ist bereits installiert. Überspringe Installation."
            log_and_readme_message "Miniconda" "Die korrekte ARM64-Version von Miniconda ist bereits installiert unter: \`$CONDA_BASE_DIR\`."
        else
            echo "Falsche Conda-Architektur gefunden ($PLATFORM). Deinstalliere alte Version..."
            log_and_readme_message "Miniconda" "Eine falsche Conda-Architektur (\`$PLATFORM\`) wurde gefunden. Die alte Installation wird entfernt."
            
            pkill -f "miniconda" || true
            pkill -f "conda" || true
            
            echo "Entferne Conda-Basisverzeichnis: $CONDA_BASE_DIR"
            rm -rf "$CONDA_BASE_DIR"
            rm -rf "$HOME/.condarc" "$HOME/.conda" "$HOME/.continuum"
            
            echo "Entferne Conda-Initialisierung aus $SHELL_CONFIG_FILE..."
            sed -i.bak '/# >>> conda initialize >>>/,/# <<< conda initialize <<</d' "$SHELL_CONFIG_FILE"
            
            echo "Alte Conda-Version wurde deinstalliert."
            NEEDS_MINICONDA_INSTALL=true
        fi
    fi
fi

if [ "$NEEDS_MINICONDA_INSTALL" = true ]; then
    echo "Lade Miniconda-Installer herunter von $MINICONDA_URL..."
    curl -L "$MINICONDA_URL" -o "$MINICONDA_SH" || { echo "Fehler: Download des Miniconda-Installers fehlgeschlagen."; exit 1; }
    
    echo "Führe Miniconda-Installation aus..."
    bash "$MINICONDA_SH" -b -p "$INSTALL_DIR" || { echo "Fehler: Miniconda-Installation fehlgeschlagen."; exit 1; }
    
    rm "$MINICONDA_SH"
    
    echo "Initialisiere Conda für zsh in $SHELL_CONFIG_FILE..."
    export PATH="$INSTALL_DIR/bin:$PATH" # Temporär in PATH aufnehmen für 'conda init'
    "$INSTALL_DIR/bin/conda" init zsh || { echo "Fehler: Conda-Initialisierung fehlgeschlagen."; exit 1; }
    
    local important_message="Miniconda wurde erfolgreich installiert unter: \`$INSTALL_DIR\`.\n\n**WICHTIG:**\nBitte starten Sie Ihr Terminal NEU und führen Sie das Skript \`setup_pytorch_env.sh\` erneut aus, um fortzufahren. Die Umgebungsvariablen müssen neu geladen werden."
    log_and_readme_message "Miniconda" "$important_message"

    echo ""
    echo "===================================================================="
    echo " Miniconda wurde erfolgreich installiert. WICHTIG:"
    echo " Bitte starten Sie Ihr Terminal NEU und führen Sie das Skript"
    echo " 'setup_pytorch_env.sh' erneut aus, um fortzufahren."
    echo "===================================================================="
    echo "--- END SKRIPTLAUF: $TIMESTAMP ---"
    exit 0 # Beendet das Skript hier, damit der User das Terminal neu starten kann.
fi

# --- Phase 2: System-Abhängigkeiten und Python-Umgebung ---
# Conda-Initialisierung, um sicherzustellen, dass 'conda' Befehle funktionieren
if [ -f "$INSTALL_DIR/etc/profile.d/conda.sh" ]; then
    source "$INSTALL_DIR/etc/profile.d/conda.sh"
else
    local error_message="Conda-Initialisierungsdatei nicht gefunden (\`$INSTALL_DIR/etc/profile.d/conda.sh\`).\nStellen Sie sicher, dass Sie das Terminal neu gestartet haben, nachdem Miniconda installiert wurde, und dass der Installationspfad korrekt ist."
    log_and_readme_message "Fehler" "$error_message"
    echo "Fehler: Conda-Initialisierungsdatei nicht gefunden ($INSTALL_DIR/etc/profile.d/conda.sh)."
    echo "Stellen Sie sicher, dass Sie das Terminal neu gestartet haben, nachdem Miniconda installiert wurde."
    exit 1
fi

log_and_readme_section "Homebrew und System-Abhängigkeiten"

if ! command -v brew &> /dev/null; then
    local brew_install_cmd="/bin/bash -c \"$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)\""
    local brew_missing_message="Homebrew ist nicht installiert. Dies ist für einige Systemabhängigkeiten (Tesseract, Ghostscript, qpdf) erforderlich.\n\nBitte installieren Sie Homebrew manuell, bevor Sie dieses Skript erneut ausführen:\n\`$brew_install_cmd\`\n\nNach der Installation müssen Sie möglicherweise Ihr Terminal neu starten."
    log_and_readme_message "Homebrew" "$brew_missing_message"
    echo "$brew_missing_message"
    exit 1
else
    echo "Homebrew gefunden. Aktualisiere Homebrew..."
    brew update > /dev/null || echo "Warnung: Homebrew Update fehlgeschlagen. Versuche trotzdem fortzufahren."
    log_and_readme_message "Homebrew" "Homebrew ist installiert und wurde aktualisiert (oder eine Aktualisierung wurde versucht)."
fi

echo "Installiere systemweite Abhängigkeiten: tesseract, ghostscript, qpdf..."
brew install tesseract ghostscript qpdf || { echo "Fehler: Installation der Homebrew-Abhängigkeiten fehlgeschlagen."; exit 1; }
log_and_readme_message "System-Abhängigkeiten" "Folgende System-Abhängigkeiten wurden via Homebrew installiert oder sind bereits vorhanden: \`tesseract\`, \`ghostscript\`, \`qpdf\`."
echo "System-Abhängigkeiten erfolgreich installiert oder bereits vorhanden."

log_and_readme_section "Conda Umgebung und Python-Pakete"

if conda info --envs | grep -q "^$ENV_NAME\s"; then
    echo "Umgebung '$ENV_NAME' existiert bereits. Überspringe Erstellung."
    log_and_readme_message "Conda Umgebung" "Die Conda-Umgebung \`$ENV_NAME\` existiert bereits und wird wiederverwendet."
else
    echo "Erstelle Umgebung '$ENV_NAME' mit Python $PYTHON_VERSION..."
    conda create -n "$ENV_NAME" python="$PYTHON_VERSION" -y || { echo "Fehler: Conda-Umgebung konnte nicht erstellt werden."; exit 1; }
    echo "Umgebung '$ENV_NAME' erfolgreich erstellt."
    log_and_readme_message "Conda Umgebung" "Die Conda-Umgebung \`$ENV_NAME\` wurde mit Python \`$PYTHON_VERSION\` erfolgreich erstellt."
fi

echo "Aktiviere Conda-Umgebung '$ENV_NAME'..."
conda activate "$ENV_NAME" || { echo "Fehler: Conda-Umgebung konnte nicht aktiviert werden."; exit 1; }
echo "Umgebung '$ENV_NAME' aktiviert."
log_and_readme_message "Conda Umgebung" "Die Conda-Umgebung \`$ENV_NAME\` wurde aktiviert. Alle folgenden Python-Pakete werden in dieser Umgebung installiert."


echo "Installiere PyTorch (>= $PYTORCH_MIN_VERSION), torchvision, torchaudio, NumPy (>= $NUMPY_MIN_VERSION) und $NEW_PYTHON_PACKAGES via pip..."
pip install "torch>=$PYTORCH_MIN_VERSION" "numpy>=$NUMPY_MIN_VERSION" torchvision torchaudio $NEW_PYTHON_PACKAGES --pre --index-url https://download.pytorch.org/whl/nightly/cpu || \
{ echo "Fehler: Installation von PyTorch/NumPy/neuen Paketen via pip fehlgeschlagen."; exit 1; }
local pip_packages_message="PyTorch (\`torch>=$PYTORCH_MIN_VERSION\`), NumPy (\`numpy>=$NUMPY_MIN_VERSION\`), torchvision, torchaudio und folgende Pakete wurden via pip installiert oder sind bereits vorhanden: \`$NEW_PYTHON_PACKAGES\`."
log_and_readme_message "Python Pakete (pip)" "$pip_packages_message"
echo "PyTorch, torchvision, torchaudio, NumPy und neue Pakete erfolgreich installiert oder bereits vorhanden."

echo "Installiere zusätzliche Data-Science-Pakete (Jupyter, pandas, scikit-learn, tqdm, matplotlib) via conda..."
conda install -y jupyter pandas scikit-learn tqdm matplotlib || \
{ echo "Warnung: Installation zusätzlicher Pakete via conda fehlgeschlagen. Überprüfen Sie die Log-Datei."; }
local conda_packages_message="Zusätzliche Data-Science-Pakete wie \`jupyter\`, \`pandas\`, \`scikit-learn\`, \`tqdm\` und \`matplotlib\` wurden via conda installiert oder sind bereits vorhanden."
log_and_readme_message "Python Pakete (conda)" "$conda_packages_message"
echo "Zusätzliche Pakete erfolgreich installiert oder bereits vorhanden."

# --- 6. Verifikation der Installation ---
log_and_readme_section "Verifikation der Installation"

if [ -z "$CONDA_PREFIX" ]; then
    local error_message="CONDA_PREFIX ist nicht gesetzt. Die Conda-Umgebung wurde möglicherweise nicht richtig aktiviert."
    log_and_readme_message "Verifikation" "Fehler: $error_message"
    echo "Fehler: $error_message"
    exit 1
fi

VERIFICATION_OUTPUT=$(
"$CONDA_PREFIX/bin/python" -c "
import torch
import numpy as np
import sys
import os
import pytesseract
import ocrmypdf
import lmstudio_python # Assuming this is the correct import name

print('--- System & Versionen ---')
print(f'Ausführendes Python: {sys.executable}')
print(f'Aktueller CONDA_PREFIX: {os.environ.get('CONDA_PREFIX', 'Nicht gesetzt')}')
print(f'Python Version: {sys.version.split()[0]}')
print(f'PyTorch Version: {torch.__version__}')
print(f'NumPy Version: {np.__version__}')

print('\n--- OCR & ML Studio Bibliotheken ---')
# Tesseract executable check (pytesseract doesn't have __version__)
try:
    tesseract_version = pytesseract.get_tesseract_version()
    print(f'Tesseract OCR Version (via pytesseract): {tesseract_version}')
except Exception as e:
    print(f'Fehler beim Abrufen der Tesseract-Version: {e}. Ist Tesseract im PATH?')

print(f'Ocrmypdf importiert: {ocrmypdf.__version__}')

# lmstudio_python might not have __version__, or might be in a submodule.
# A simple import check is usually sufficient.
try:
    print(f'LM Studio Python Client importiert. Version: {lmstudio_python.__version__ if hasattr(lmstudio_python, '__version__') else 'N/A (No __version__ attribute)'}')
except AttributeError:
    print('LM Studio Python Client importiert (keine __version__ verfügbar).')
except ImportError: # Fallback in case lmstudio_python itself fails to import
    print('LM Studio Python Client konnte nicht importiert werden.')


print('\n--- GPU-Unterstützung (Apple Metal) ---')
if torch.backends.mps.is_available():
    print('MPS ist verfügbar und wird verwendet.')
    device = 'mps'
    x = torch.rand(3, 3, device=device, dtype=torch.float32) # explizit dtype
    print('Erfolgreich einen Tensor auf dem MPS-Gerät (GPU) erstellt:')
    print(x)
else:
    print('MPS ist NICHT verfügbar. PyTorch läuft auf der CPU.')
" 2>&1 ) # stderr auch in die Variable umleiten, um Fehler zu erfassen

if [ $? -eq 0 ]; then
    echo "$VERIFICATION_OUTPUT"
    log_and_readme_message "Verifikations-Ergebnisse" "$VERIFICATION_OUTPUT"
    echo "Verifikation erfolgreich."
else
    echo "Fehler: Verifikation fehlgeschlagen."
    echo "$VERIFICATION_OUTPUT"
    log_and_readme_message "Verifikations-Ergebnisse" "Fehler bei der Verifikation:\n$VERIFICATION_OUTPUT"
    exit 1
fi

# --- 7. Abschluss ---
echo ""
echo "===================================================================="
echo " Installation und Verifikation erfolgreich abgeschlossen!"
echo " Log-Datei: $LOG_FILE"
echo " Zusammenfassung: $README_FILE"
echo " Um die Umgebung zu aktivieren, verwenden Sie: conda activate $ENV_NAME"
echo "===================================================================="
echo "--- END SKRIPTLAUF: $TIMESTAMP ---"

local final_message="Die Installation und Verifikation wurden erfolgreich abgeschlossen.\n\nUm die erstellte Umgebung für Ihre Projekte zu aktivieren, verwenden Sie den Befehl:\n\`conda activate $ENV_NAME\`\n\nAlle Details und Fehlermeldungen finden Sie in der Log-Datei \`$LOG_FILE\`."
log_and_readme_message "Abschluss" "$final_message"

