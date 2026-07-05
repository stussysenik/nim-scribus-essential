# Package
version       = "0.0.1"
author        = "nim-scribus-essential"
description   = "Print-first design engine: 8 primitives, CRDT state, PDF/X export"
license       = "open-core"
srcDir        = "src"

# Dependencies
requires "nim >= 2.0.0"
requires "pixie >= 5.0.0"   # pure-Nim 2D vector rasterizer (native + wasm)
requires "boxy >= 0.4.0"    # WebGL/GL atlas compositing
# C libs bound via FFI (installed by scripts/bootstrap.sh / system):
#   harfbuzz, freetype, lcms2, automerge-c, pdfium|mupdf

import std/os

# Build engine -> WASM via emscripten. Outputs into the web app's lib dir.
task wasm, "Compile engine to WebAssembly (emscripten)":
  let outDir = "../web/src/lib"
  mkDir outDir
  exec "nim c " &
    "-d:emscripten -d:release --os:linux --cpu:wasm32 " &
    "--cc:clang --clang.exe:emcc --clang.linkerexe:emcc " &
    "--threads:off --mm:orc -d:useMalloc " &
    "--passL:\"-s WASM=1 -s MODULARIZE=1 -s EXPORT_ES6=1 " &
    "-s EXPORTED_RUNTIME_METHODS=ccall,cwrap -s ALLOW_MEMORY_GROWTH=1 " &
    "-s EXPORT_NAME=createEngine\" " &
    "-o:" & outDir & "/engine.js " &
    "src/nimscribus.nim"
  echo "built ", outDir, "/engine.{js,wasm}"

task native, "Compile engine native (server/export)":
  exec "nim c -d:release -o:nimscribus src/nimscribus.nim"
