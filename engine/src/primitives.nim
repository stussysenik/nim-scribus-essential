## The 8 primitives — the entire document model.
##
## Everything a user can draw composes from these. Master pages, templates,
## tables, lists, placed PDFs, and the future node-graph editor are all
## *compositions / alternate views* of these — never new types.
##
## See DESIGN.md §3.

type
  NodeKind* = enum
    nkFrame      ## clipping/layout container (pages & artboards are root frames)
    nkPath       ## vector geometry (rect/ellipse are presets)
    nkStory      ## text content flowing through >=1 frames (linked text flow)
    nkImage      ## raster placement
    nkGroup      ## non-clipping aggregation

  BlendMode* = enum
    bmNormal, bmMultiply, bmScreen, bmOverlay, bmDarken, bmLighten

  Transform* = object
    ## 2D affine: [a c e / b d f]. Identity by default.
    a*, b*, c*, d*, e*, f*: float64

  ## --- Paint (primitive 7): color carries CMYK/ICC, the print moat ---
  PaintKind* = enum pkSolid, pkGradient, pkPattern
  Cmyk* = object
    c*, m*, y*, k*: float32      ## 0..1
  Paint* = object
    kind*: PaintKind
    color*: Cmyk                 ## authored in CMYK, soft-proofed to RGB for screen
    iccProfile*: string          ## profile id/ref; "" = document default
    opacity*: float32

  ## --- Style (primitive 8): named, referenced not copied ---
  Style* = object
    id*: string
    name*: string
    font*: string
    sizePt*: float32
    fill*: Paint
    leadingPt*: float32

  TextRun* = object
    ## A run of text sharing one style reference, inside a Story.
    text*: string
    styleId*: string

  ## --- Node (primitive 1): the universal base every other primitive embeds ---
  Node* = ref object
    id*: string
    transform*: Transform
    opacity*: float32
    blend*: BlendMode
    visible*: bool
    children*: seq[Node]         ## Group/Frame aggregation; the AST/DAG edges
    case kind*: NodeKind
    of nkFrame:
      width*, height*: float64   ## Frame (primitive 2)
      clip*: bool
      storyId*: string           ## text flows into this frame, if any
    of nkPath:
      d*: string                 ## Path (primitive 3): SVG-ish path data
      fill*: Paint
      stroke*: Paint
      strokeWidth*: float32
    of nkStory:
      runs*: seq[TextRun]        ## Story (primitive 4): content; frames are views
      frameIds*: seq[string]     ## ordered linked frames this story flows through
    of nkImage:
      assetId*: string           ## Image (primitive 5): blob ref in PocketBase
      naturalW*, naturalH*: float64
    of nkGroup:
      discard                    ## Group (primitive 6): pure aggregation

func identity*(): Transform =
  Transform(a: 1, b: 0, c: 0, d: 1, e: 0, f: 0)

proc newNode*(kind: NodeKind, id: string): Node =
  Node(id: id, kind: kind, transform: identity(),
       opacity: 1.0, blend: bmNormal, visible: true)
