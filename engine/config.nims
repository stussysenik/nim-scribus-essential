# Per-project Nim config.
# Emscripten target tweaks live behind -d:emscripten so the same source
# compiles native (server/export) and to WASM (browser).

when defined(emscripten):
  # Emscripten provides its own malloc/headers; keep the runtime minimal.
  switch("define", "useMalloc")
  switch("threads", "off")
  switch("panics", "on")
else:
  # Native build: link the bound C libraries used by the render/color pipeline.
  # (Stubbed until the libs are wired; pixie is pure-Nim and needs none.)
  discard
