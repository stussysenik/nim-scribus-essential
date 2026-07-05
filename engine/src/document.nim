## The document: an AST/DAG of nodes plus the shared palettes (paints, styles).
##
## Canonical state will be backed by an Automerge CRDT (automerge-c FFI) so
## multiplayer + history come for free (DESIGN.md §4). This skeleton keeps a
## plain in-memory tree behind the same API so the rest of the engine and the
## bridge can be built and tested before the CRDT is wired in.

import std/tables
import primitives

type
  Document* = ref object
    title*: string
    pages*: seq[Node]              ## each page is a root Frame
    stories*: Table[string, Node]  ## nkStory nodes by id (content lives here)
    styles*: Table[string, Style]
    selection*: seq[string]        ## selected node ids (per-user in multiplayer)
    nextId: int

proc newDocument*(title = "Untitled"): Document =
  result = Document(title: title, nextId: 1)
  result.stories = initTable[string, Node]()
  result.styles = initTable[string, Style]()

proc freshId*(doc: Document, prefix = "n"): string =
  result = prefix & $doc.nextId
  inc doc.nextId

proc addPage*(doc: Document, widthPt, heightPt: float64): Node =
  ## A page is just a root Frame — no special type (universal primitives).
  result = newNode(nkFrame, doc.freshId("page"))
  result.width = widthPt
  result.height = heightPt
  result.clip = true
  doc.pages.add result

proc findNode*(doc: Document, id: string): Node =
  proc walk(n: Node): Node =
    if n.id == id: return n
    for c in n.children:
      let r = walk(c)
      if r != nil: return r
    nil
  for p in doc.pages:
    let r = walk(p)
    if r != nil: return r
  nil

proc demoDocument*(): Document =
  ## A2/A-series page with one text frame + a CMYK-filled rectangle, so the
  ## render loop and bridge have something real to show. Units: PostScript pt.
  result = newDocument("Demo Menu")
  let page = result.addPage(595.276, 841.890) # A4 portrait

  var style = Style(id: "body", name: "Body",
                    font: "Inter", sizePt: 18, leadingPt: 24,
                    fill: Paint(kind: pkSolid,
                                color: Cmyk(c: 0, m: 0, y: 0, k: 1),
                                opacity: 1))
  result.styles[style.id] = style

  var story = newNode(nkStory, result.freshId("story"))
  story.runs = @[TextRun(text: "Dinner", styleId: "body")]
  result.stories[story.id] = story

  var frame = newNode(nkFrame, result.freshId("frame"))
  frame.width = 400; frame.height = 120
  frame.transform = Transform(a: 1, b: 0, c: 0, d: 1, e: 80, f: 80)
  frame.storyId = story.id
  story.frameIds = @[frame.id]

  var rect = newNode(nkPath, result.freshId("rect"))
  rect.d = "M0 0 H300 V200 H0 Z"
  rect.transform = Transform(a: 1, b: 0, c: 0, d: 1, e: 80, f: 240)
  rect.fill = Paint(kind: pkSolid, color: Cmyk(c: 0, m: 0.8, y: 0.9, k: 0),
                    opacity: 1)  # warm red, authored in CMYK

  page.children.add frame
  page.children.add rect
