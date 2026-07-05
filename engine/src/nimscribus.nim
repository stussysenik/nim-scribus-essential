## Engine entry point.
##
## Exports the cold bridge surface across the WASM boundary. The web chrome
## calls `engineInit`, then sends intents via `engineDispatch` and reads back a
## ViewModel JSON string. The hot render path (renderFrame) drives the WebGL
## canvas directly and is not part of the chrome's JSON contract.

import std/json
import primitives, document, bridge, render

# Single in-process document for now. (Multiplayer: one Automerge doc per room.)
var gDoc: Document

proc engineInit*(): cstring {.exportc.} =
  ## Boot the engine with a demo document; return the initial ViewModel JSON.
  gDoc = demoDocument()
  result = ($(%* buildViewModel(gDoc))).cstring

proc engineDispatch*(intentJson: cstring): cstring {.exportc.} =
  ## Apply one intent (JSON), return the new ViewModel (JSON). The cold path.
  if gDoc == nil: gDoc = demoDocument()
  result = dispatchJson(gDoc, $intentJson).cstring

proc engineRenderFrame*(): cint {.exportc.} =
  ## Hot path tick. Returns the number of draw ops submitted this frame.
  if gDoc == nil: return 0
  result = renderFrame(gDoc).cint

when defined(emscripten):
  # Emscripten keeps the module alive; exported procs are called from JS.
  {.emit: "/* engine: exported via -s EXPORTED_FUNCTIONS */".}

when isMainModule and not defined(emscripten):
  # Native smoke test — also serves as the server/export entry later.
  discard engineInit()
  echo "engine: ", engineRenderFrame(), " draw ops"
  echo "select rect -> ", $engineDispatch(
    cstring """{"type":"select","ids":["rect3"]}""")
  echo "set fill   -> ", $engineDispatch(
    cstring """{"type":"setFill","target":"rect3","cmyk":{"c":1,"m":0,"y":0,"k":0}}""")
