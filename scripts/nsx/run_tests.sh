#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TURBOV_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"
REPO_ROOT="$(cd "$TURBOV_DIR/../.." && pwd)"
BUILD_DIR="$TURBOV_DIR/build"

CMAKE_BIN="${CMAKE:-$(command -v cmake || true)}"
CTEST_BIN="${CTEST:-$(command -v ctest || true)}"

if [[ -z "$CMAKE_BIN" ]]; then
  for p in "$REPO_ROOT"/.tools/venv/lib/python*/site-packages/cmake/data/bin/cmake; do
    if [[ -x "$p" ]]; then
      CMAKE_BIN="$p"
      break
    fi
  done
fi
if [[ -z "$CTEST_BIN" && -n "$CMAKE_BIN" ]]; then
  cand="$(dirname "$CMAKE_BIN")/ctest"
  if [[ -x "$cand" ]]; then
    CTEST_BIN="$cand"
  fi
fi

if [[ -z "$CMAKE_BIN" || -z "$CTEST_BIN" ]]; then
  echo "cmake/ctest not found on PATH or in $REPO_ROOT/.tools/venv" >&2
  exit 1
fi

export PATH="/tmp/bin:$PATH"
mkdir -p "$BUILD_DIR"
cd "$BUILD_DIR"

"$CMAKE_BIN" -DCMAKE_BUILD_TYPE=Debug -DCMAKE_INSTALL_PREFIX="$BUILD_DIR" ..
make -j"$(nproc)"
make install
"$CTEST_BIN" --output-on-failure -j8
