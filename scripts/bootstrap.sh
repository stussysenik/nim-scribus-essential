#!/usr/bin/env bash
# Bootstrap the toolchain that isn't present by default:
#   - Nim (via choosenim)        — the engine language
#   - Emscripten (emsdk)         — Nim -> WASM
#   - PocketBase                 — auth + blobs + snapshots
#
# Node/pnpm are assumed present (the web chrome already builds).
# Re-running is safe; each step is guarded.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TOOLS="$ROOT/.tools"
mkdir -p "$TOOLS"

echo "==> nim-scribus-essential bootstrap"

# --- Nim via choosenim -------------------------------------------------------
if ! command -v nim >/dev/null 2>&1; then
  echo "==> Installing Nim (choosenim)"
  export CHOOSENIM_CHOOSE_VERSION="${NIM_VERSION:-stable}"
  curl -sSf https://nim-lang.org/choosenim/init.sh | sh -s -- -y
  # shellcheck disable=SC1090
  export PATH="$HOME/.nimble/bin:$PATH"
  echo "    add to your shell rc:  export PATH=\"\$HOME/.nimble/bin:\$PATH\""
else
  echo "==> Nim present: $(nim --version | head -1)"
fi

# --- Engine Nim deps ---------------------------------------------------------
if command -v nimble >/dev/null 2>&1; then
  echo "==> Installing engine Nim deps (pixie, boxy)"
  (cd "$ROOT/engine" && nimble install -d -y) || \
    echo "    (deferred: run 'cd engine && nimble install -d' after Nim is on PATH)"
fi

# --- Emscripten (Nim -> WASM) ------------------------------------------------
if ! command -v emcc >/dev/null 2>&1; then
  if [ ! -d "$TOOLS/emsdk" ]; then
    echo "==> Installing Emscripten (emsdk)"
    git clone https://github.com/emscripten-core/emsdk.git "$TOOLS/emsdk"
  fi
  (cd "$TOOLS/emsdk" && ./emsdk install latest && ./emsdk activate latest)
  echo "    activate per-shell:  source $TOOLS/emsdk/emsdk_env.sh"
else
  echo "==> Emscripten present: $(emcc --version | head -1)"
fi

# --- PocketBase --------------------------------------------------------------
if [ ! -x "$ROOT/pocketbase/pocketbase" ]; then
  echo "==> Downloading PocketBase"
  PB_VER="${POCKETBASE_VERSION:-0.22.21}"
  OS="$(uname -s | tr '[:upper:]' '[:lower:]')"
  ARCH="$(uname -m)"; [ "$ARCH" = "x86_64" ] && ARCH="amd64"; [ "$ARCH" = "aarch64" ] && ARCH="arm64"
  URL="https://github.com/pocketbase/pocketbase/releases/download/v${PB_VER}/pocketbase_${PB_VER}_${OS}_${ARCH}.zip"
  curl -sSL "$URL" -o /tmp/pb.zip && unzip -o /tmp/pb.zip -d "$ROOT/pocketbase" && rm /tmp/pb.zip
else
  echo "==> PocketBase present"
fi

echo "==> Done. Next:"
echo "    source $TOOLS/emsdk/emsdk_env.sh   # emscripten on PATH"
echo "    make engine-wasm                    # build the engine to WASM"
echo "    make dev                            # web chrome + real engine"
