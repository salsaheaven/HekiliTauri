#!/usr/bin/env bash
# HekiliTauri – set up the development environment (Linux/macOS/WSL).
# Run from the repository root:
#   bash tools/setup.sh                      # Python dependency only (lupa) – enough for all tests
#   bash tools/setup.sh --orig Hekili.zip    # additionally unpack the original Hekili 7.3.5.24 as reference
#   bash tools/setup.sh --simc               # additionally build SimulationCraft (branch legion-dev), ~4 min
# Folders next to the repo:  ../Hekili-7.3.5.24/Hekili  (original)   ../simc  (SimulationCraft)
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
      # Modern compilers (gcc 13) need the extra includes
      cd simc/engine && make -j2 SC_NO_NETWORKING=1 OPTS="-w -include ctime -include cstdint -include limits -include functional -include stdexcept -include cstring -include array" > "$PARENT/simc_build.log" 2>&1
      echo "SimC built: $PARENT/simc/engine/simc"; cd "$REPO" ;;
  esac
  shift
done
echo "Setup done. Test: bash tools/regress.sh"
