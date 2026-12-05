#!/usr/bin/env bash
# HekiliTauri – Entwicklungsumgebung einrichten (Linux/macOS/WSL).
# Aufruf aus dem Repo-Wurzelordner:
#   bash tools/setup.sh                      # nur Python-Abhängigkeit (lupa) – reicht für alle Tests
#   bash tools/setup.sh --orig Hekili.zip    # zusätzlich Original-Hekili 7.3.5.24 als Referenz entpacken
#   bash tools/setup.sh --simc               # zusätzlich SimulationCraft (Branch legion-dev) bauen, ~4 Min.
# Ordner neben dem Repo:  ../Hekili-7.3.5.24/Hekili  (Original)   ../simc  (SimulationCraft)
set -e
cd "$(dirname "$0")/.."
REPO=$(pwd); PARENT=$(dirname "$REPO")

python3 -c "import lupa" 2>/dev/null || pip install lupa 2>/dev/null || pip install --break-system-packages lupa

while [ $# -gt 0 ]; do
  case "$1" in
    --orig)
      mkdir -p "$PARENT/Hekili-7.3.5.24"; unzip -q -o "$2" -d "$PARENT/Hekili-7.3.5.24"; shift ;;
    --simc)
      cd "$PARENT"; [ -d simc ] || git clone -q --depth 1 -b legion-dev https://github.com/simulationcraft/simc.git simc
      # Moderne Compiler (gcc 13) brauchen die zusätzlichen Includes
      cd simc/engine && make -j2 SC_NO_NETWORKING=1 OPTS="-w -include ctime -include cstdint -include limits -include functional -include stdexcept -include cstring -include array" > "$PARENT/simc_build.log" 2>&1
      echo "SimC gebaut: $PARENT/simc/engine/simc"; cd "$REPO" ;;
  esac
  shift
done
echo "Setup fertig. Test: bash tools/regress.sh"
