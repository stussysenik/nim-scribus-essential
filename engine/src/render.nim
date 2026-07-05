## Render loop — the hot 60fps path. Lives 100% inside WASM/WebGL (DESIGN.md §2).
##
## Pipeline: HarfBuzz (shape) -> FreeType (glyphs) -> pixie (rasterize vector
## objects to images) -> boxy (composite/transform on the GPU via WebGL).
## lcms2 soft-proofs CMYK -> display-RGB before anything reaches the screen.
##
## This is a STUB: it walks the document and reports what it *would* draw, with
## a pure-Nim CMYK->RGB approximation standing in for the lcms2 soft-proof until
## the C libs are bound. No GL calls yet, so it compiles native and to WASM.

import primitives, document

type RgbF* = object
  r*, g*, b*: float32

func softProof*(c: Cmyk): RgbF =
  ## Placeholder for the lcms2 ICC transform (CMYK -> display RGB).
  ## Naive conversion — replace with lcms2 + the document's output intent.
  RgbF(r: (1 - c.c) * (1 - c.k),
       g: (1 - c.m) * (1 - c.k),
       b: (1 - c.y) * (1 - c.k))

type DrawOp* = object
  nodeId*: string
  kind*: string
  rgb*: RgbF        ## soft-proofed color (what the screen shows)

proc collectDrawList*(doc: Document): seq[DrawOp] =
  ## What the GPU compositor (boxy) would submit this frame.
  proc walk(n: Node) =
    if not n.visible: return
    case n.kind
    of nkPath:
      result.add DrawOp(nodeId: n.id, kind: "path",
                        rgb: softProof(n.fill.color))
    of nkFrame:
      result.add DrawOp(nodeId: n.id, kind: "frame", rgb: RgbF(r: 1, g: 1, b: 1))
    else:
      result.add DrawOp(nodeId: n.id, kind: $n.kind, rgb: RgbF(r: 0, g: 0, b: 0))
    for c in n.children: walk(c)
  for p in doc.pages: walk(p)

proc renderFrame*(doc: Document): int =
  ## Returns op count; real version submits the draw list to boxy/WebGL.
  collectDrawList(doc).len
