## Nim native server [STUB] — DESIGN.md §4.
##
## Responsibilities (not yet implemented):
##   * CRDT sync relay (WebSocket): broadcast Automerge change-sets between
##     clients in a room; persist snapshots.
##   * Asset pipeline: accept image uploads, hand blobs to PocketBase.
##   * PDF export workers: run the SAME Nim engine natively (headless) to render
##     a document to PDF/X for download.
##
## The engine itself compiles native too (engine/ nimble native), so this server
## links the same primitives/render/PDF code that runs in the browser as WASM.

when isMainModule:
  echo "nim-scribus-essential sync relay [stub]"
  echo "TODO: ws relay (automerge change-sets) + asset pipeline + pdf/x export"
