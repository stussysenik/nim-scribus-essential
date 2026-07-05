## The bridge — the headline UI-engineering artifact (DESIGN.md §8).
##
## Contract: **intents in / view-model out, cold JSON.**
##   * Svelte sends Intents (discrete commands) -> dispatch()
##   * The engine mutates the document (Automerge later) and returns a ViewModel
##     (selection, properties, layer tree) for the chrome to render as DOM.
##   * The hot 60fps render path does NOT go through here — it stays in WASM/WebGL.
##
## The matching TypeScript types are generated from this file's shapes
## (web/src/lib/types.gen.ts). Keep them in sync — that's the point.

import std/[json, options]
import primitives, document

# ---------------------------------------------------------------------------
# Intents (Svelte -> engine)
# ---------------------------------------------------------------------------
type
  IntentKind* = enum
    ikSelect        ## {ids: string[]}
    ikSetFill       ## {target: string, cmyk: {c,m,y,k}}
    ikCreateText    ## {x, y, w, h, text}
    ikMoveNode      ## {target: string, dx, dy}
    ikDeleteNode    ## {target: string}

# ---------------------------------------------------------------------------
# ViewModel (engine -> Svelte). Cold: emitted only on discrete change.
# ---------------------------------------------------------------------------
type
  LayerVM* = object
    id*: string
    kind*: string
    name*: string
    depth*: int
    visible*: bool
  PropsVM* = object
    id*: string
    kind*: string
    cmyk*: Option[Cmyk]      ## present when the node has a fill
  ViewModel* = object
    title*: string
    layers*: seq[LayerVM]
    selection*: seq[string]
    props*: seq[PropsVM]     ## properties for the current selection

proc kindName(k: NodeKind): string =
  case k
  of nkFrame: "frame"
  of nkPath:  "path"
  of nkStory: "story"
  of nkImage: "image"
  of nkGroup: "group"

proc buildViewModel*(doc: Document): ViewModel =
  result.title = doc.title
  result.selection = doc.selection

  proc walk(n: Node, depth: int) =
    result.layers.add LayerVM(id: n.id, kind: kindName(n.kind),
                              name: n.id, depth: depth, visible: n.visible)
    for c in n.children: walk(c, depth + 1)
  for p in doc.pages: walk(p, 0)

  for id in doc.selection:
    let n = doc.findNode(id)
    if n == nil: continue
    var pv = PropsVM(id: id, kind: kindName(n.kind))
    if n.kind == nkPath:
      pv.cmyk = some(n.fill.color)
    result.props.add pv

# ---------------------------------------------------------------------------
# Dispatch — apply one intent (parsed from JSON) and return the new ViewModel.
# ---------------------------------------------------------------------------
proc dispatch*(doc: Document, intent: JsonNode): ViewModel =
  let t = intent{"type"}.getStr("")
  case t
  of "select":
    doc.selection = @[]
    for x in intent{"ids"}: doc.selection.add x.getStr
  of "setFill":
    let n = doc.findNode(intent{"target"}.getStr)
    if n != nil and n.kind == nkPath:
      let c = intent{"cmyk"}
      n.fill.color = Cmyk(c: c{"c"}.getFloat.float32, m: c{"m"}.getFloat.float32,
                          y: c{"y"}.getFloat.float32, k: c{"k"}.getFloat.float32)
  of "moveNode":
    let n = doc.findNode(intent{"target"}.getStr)
    if n != nil:
      n.transform.e += intent{"dx"}.getFloat
      n.transform.f += intent{"dy"}.getFloat
  of "createText":
    let page = if doc.pages.len > 0: doc.pages[0] else: doc.addPage(595, 842)
    var story = newNode(nkStory, doc.freshId("story"))
    story.runs = @[TextRun(text: intent{"text"}.getStr("Text"), styleId: "body")]
    doc.stories[story.id] = story
    var frame = newNode(nkFrame, doc.freshId("frame"))
    frame.width = intent{"w"}.getFloat(300)
    frame.height = intent{"h"}.getFloat(80)
    frame.transform = Transform(a: 1, b: 0, c: 0, d: 1,
                                e: intent{"x"}.getFloat(40),
                                f: intent{"y"}.getFloat(40))
    frame.storyId = story.id
    story.frameIds = @[frame.id]
    page.children.add frame
    doc.selection = @[frame.id]
  of "deleteNode":
    let id = intent{"target"}.getStr
    for p in doc.pages:
      p.children.keepItIf(it.id != id)
  else: discard

  buildViewModel(doc)

proc dispatchJson*(doc: Document, intentJson: string): string =
  ## String-in / string-out edge used across the WASM boundary.
  $(%* dispatch(doc, parseJson(intentJson)))
