#!/usr/bin/env bash
# audit-storage.sh — Read-only macOS developer storage audit
# Usage:
#   audit-storage.sh
#   AUDIT_OUTPUT=/tmp/storage.txt audit-storage.sh

OUTPUT="${AUDIT_OUTPUT:-$HOME/gr/audit-storage-results.txt}"

{
echo "=========================================="
echo "  AUDIT STOCKAGE MAC — $(date)"
echo "=========================================="

echo ""
echo "=== STOCKAGE GLOBAL ==="
df -h /

echo ""
echo "=== DOCKER ==="
du -sh ~/Library/Containers/com.docker.docker/ 2>/dev/null || echo "Non trouvé"

echo ""
echo "=== OLLAMA MODELS ==="
du -sh ~/.ollama/models 2>/dev/null || echo "Non trouvé"
du -sh ~/.ollama/ 2>/dev/null || echo "Non trouvé"

echo ""
echo "=== AI CLI (CLAUDE & GEMINI / AGY) ==="
du -sh ~/.claude/ 2>/dev/null || echo "Non trouvé"
du -sh ~/.claude/projects/ 2>/dev/null || true
du -sh ~/.gemini/ 2>/dev/null || echo "Non trouvé"
du -sh ~/.gemini/antigravity-cli/ 2>/dev/null || true

echo ""
echo "=== TIME MACHINE SNAPSHOTS ==="
tmutil listlocalsnapshots / 2>/dev/null || echo "Impossible à lire"

echo ""
echo "=== SWAP ==="
du -sh /private/var/vm/ 2>/dev/null || echo "Accès refusé"

echo ""
echo "=== XCODE ==="
du -sh ~/Library/Developer/Xcode/DerivedData/ 2>/dev/null || echo "Non trouvé"
du -sh ~/Library/Developer/CoreSimulator/ 2>/dev/null || echo "Non trouvé"
du -sh ~/Library/Developer/ 2>/dev/null || echo "Non trouvé"

echo ""
echo "=== ANDROID ==="
du -sh ~/.android/avd/ 2>/dev/null || echo "Non trouvé"
du -sh ~/Library/Android/sdk/ 2>/dev/null || echo "Non trouvé"
du -sh ~/Library/Android/ 2>/dev/null || echo "Non trouvé"

echo ""
echo "=== CACHES ==="
du -sh ~/Library/Caches/ 2>/dev/null
du -sh /Library/Caches/ 2>/dev/null

echo ""
echo "=== LOGS ==="
du -sh ~/Library/Logs/ 2>/dev/null
du -sh /private/var/log/ 2>/dev/null

echo ""
echo "=== CORBEILLE ==="
du -sh ~/.Trash/ 2>/dev/null || echo "Vide"

echo ""
echo "=== CALIBRE ==="
du -sh ~/Calibre\ Library/ 2>/dev/null || echo "Non trouvé"

echo ""
echo "=== GROS CONTAINERS (top 20) ==="
du -sh ~/Library/Containers/* 2>/dev/null | sort -rh | head -20

echo ""
echo "=== GROS DOSSIERS ~/Library (top 20) ==="
du -sh ~/Library/*/ 2>/dev/null | sort -rh | head -20

echo ""
echo "=== GROS DOSSIERS RACINE ~/ (top 20) ==="
du -sh ~/*/ 2>/dev/null | sort -rh | head -20

echo ""
echo "=== NODE_MODULES dans ~/gr/ ==="
find ~/gr -maxdepth 5 -type d -name node_modules -prune -exec du -sh {} \; 2>/dev/null | sort -rh

echo ""
echo "=== VENV / PYCACHE dans ~/gr/ ==="
find ~/gr -maxdepth 5 -type d \( -name __pycache__ -o -name venv -o -name .venv -o -name ven -o -name env \) -prune -exec du -sh {} \; 2>/dev/null | sort -rh

echo ""
echo "=== DART / FLUTTER BUILD dans ~/gr/ ==="
find ~/gr -maxdepth 5 -type d \( -name build -o -name .dart_tool -o -name .fvm \) -prune -exec du -sh {} \; 2>/dev/null | sort -rh

echo ""
echo "=== HOMEBREW CACHE ==="
du -sh ~/Library/Caches/Homebrew/ 2>/dev/null || echo "Non trouvé"

echo ""
echo "=== NPM / YARN CACHE ==="
du -sh ~/.npm/ 2>/dev/null || echo "Non trouvé"
du -sh ~/Library/Caches/Yarn/ 2>/dev/null || echo "Non trouvé"

echo ""
echo "=== PUB CACHE (Dart/Flutter) ==="
du -sh ~/.pub-cache/ 2>/dev/null || echo "Non trouvé"

echo ""
echo "=== GRADLE CACHE ==="
du -sh ~/.gradle/ 2>/dev/null || echo "Non trouvé"

echo ""
echo "=========================================="
echo "  FIN DE L'AUDIT"
echo "=========================================="
} | tee "$OUTPUT"

echo ""
echo "Résultats sauvegardés dans $OUTPUT"
