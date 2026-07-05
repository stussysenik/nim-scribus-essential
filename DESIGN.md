# nim-scribus-essential — Design

> A print-first, color-true design tool for the independent-creative community.
> Cargo/Are.na taste, Capture One color rigor. Universal primitive engine, focused launch.

This document is the output of a deliberate design grilling. Every decision below was
chosen against alternatives; the rejected options are recorded so we don't relitigate them.

---

## 1. Identity & strategy

- **What it is:** A browser-based page-layout / design tool whose differentiator is
  **genuinely press-correct output** — true CMYK / ICC color and **PDF/X export**. Canva
  and Figma are RGB, screen-first; this is the opposite.
- **Who it's for (brand):** Independent designers, artists, and design-forward small
  businesses. Taste north stars: **Linear** (polish/restraint), **Cargo** (designer-grade
  creation), **Are.na** (curation/community), **Capture One** (color fidelity).
- **Launch beachhead (focused front door):** ONE audience first. Leading candidate:
  **restaurants — menus & print collateral** (recurring, design-sensitive, viral, bounded
  print specs). *Open decision — see §9.*
- **Universal engine, focused launch:** The engine is universal (any design composes from
  8 primitives). The *launch surface* — onboarding, templates, marketing — is narrow.
  Figma's engine is universal; Figma *launched* at UI teams. Same move here.
- **Money model:** **Open-core SaaS.** Engine/primitives open-source (community +
  recruiting + trust); hosted SaaS with Free / Pro / Team tiers; **Enterprise**
  (SSO/SCIM/audit) as a later top tier — NOT a launch feature.

---

## 2. Architecture spine

```
┌─────────────────────────────────────────────────────────────┐
│  Browser                                                      │
│                                                              │
│   Svelte DOM chrome ──intents (JSON)──▶  Nim engine (WASM)   │
│   (panels, menus,    ◀─view-model──────  • Automerge CRDT    │
│    dialogs, a11y)        (JSON, cold)    • 8 primitives      │
│                                          • HarfBuzz/FreeType │
│        ┌──────────────────────────────┐  • pixie raster     │
│        │  WebGL canvas (boxy)          │◀─• boxy composite   │
│        │  hot 60fps path, 100% in WASM │  • lcms2 color      │
│        └──────────────────────────────┘  • PDF/X writer     │
└───────────────────────────┬─────────────────────────────────┘
                            │ Automerge sync + REST
              ┌─────────────▼─────────────┐   ┌──────────────────┐
              │  Nim native server         │   │  PocketBase      │
              │  • CRDT sync relay (WS)     │   │  • auth          │
              │  • asset pipeline           │   │  • blob/images   │
              │  • PDF export workers        │   │  • snapshots     │
              └─────────────────────────────┘   └──────────────────┘
```

### Key property: the hot path never crosses the JS↔WASM boundary
All 60fps work — pan, zoom, drag, render — happens **entirely inside Nim/WASM drawing to
its own WebGL canvas (boxy)**. Svelte never touches a frame. The boundary is therefore
**cold**: it fires only on discrete events (selection changed, property edited). Because
it's cold, the contract can be simple JSON with **generated TypeScript types** — no perf
cost, full type safety, impossible to desync.

---

## 3. The engine (Nim, native + WASM)

One Nim codebase compiles two ways:
- **WASM** (via Emscripten) → runs in the browser for interactive editing.
- **Native** → runs on the server for headless PDF export / batch.

### Bound C libraries (buy, don't build)
| Concern            | Library    | Why |
|--------------------|------------|-----|
| Text shaping       | HarfBuzz   | OpenType, kerning, ligatures, BiDi. No alternative exists. |
| Glyph rasterizing  | FreeType   | Outlines + hinting. |
| Color management   | lcms2      | ICC transforms, soft-proof, rendering intents — the moat. |
| Vector raster      | pixie      | Pure-Nim 2D (paths/fills/strokes/images); native + WASM. |
| GPU composite      | boxy       | WebGL atlas compositing for smooth pan/zoom. |
| PDF read/place     | pdfium or mupdf | Render existing PDFs as placed art (v1). |

Built in Nim (our IP): document model, the 8 primitives, layout + text-flow engine,
**PDF/X writer**, the intent/view-model bridge.

### The 8 primitives (the whole model)
1. **Node** — base: transform, opacity, blend, visibility, constraints. Universal parent.
2. **Frame** — clipping/layout container. *Pages and artboards are root frames.*
3. **Path** — vector geometry. *Rect/ellipse are path presets.*
4. **TextRun → Story** — text content flowing through ≥1 frames (linked text flow).
5. **Image** — raster placement (future GIMP-ish editing operates here).
6. **Group** — non-clipping aggregation.
7. **Paint (Color)** — solid/gradient/pattern, each carrying a CMYK/ICC value. *Color moat.*
8. **Style** — named reusable paragraph/character/object styles (by reference, not copy).

Master pages, templates, tables, lists, placed PDFs, and the node-graph editor are all
**compositions / alternate views of these 8** — not new types. The document is an AST/DAG;
the **layers panel is the AST editor**; a future **node-graph editor is a second view of
the same DAG** (home for parametric / data-driven design).

---

## 4. State, history & collaboration

- **Canonical state = an Automerge CRDT**, owned by the Nim engine via the `automerge-c`
  FFI (Rust core, compiles native + WASM).
- **Free consequences of this choice:** real-time multiplayer, Google-Docs-style change
  history, time-travel, branching, offline-first sync — all native to Automerge.
- **Sync:** the **Nim native server is the WebSocket relay** + snapshot store. PocketBase
  cannot relay CRDT updates — it's demoted to auth + asset blobs + snapshot persistence.
- **Undo:** must be **per-user** (undo *your* edits, not a collaborator's). More code; the
  price of multiplayer.
- **Fallback if momentum stalls:** ship single-user first with a command-log + immutable
  doc tree *shaped* so Automerge drops in later. Multiplayer is the headline, not the gate.

---

## 5. Color moat (the thing nobody else on the web does)

- Colors are authored/stored as **CMYK + ICC profile** references, not RGB.
- **Soft-proof on screen:** lcms2 transforms CMYK→display-RGB with a rendering intent so
  the screen *simulates* the print. Gamut-warning overlay for out-of-gamut colors.
- **Export:** PDF/X-1a / PDF/X-4 with embedded **output intent**, spot colors, overprint.
- Browsers are RGB-only — this entire pipeline lives in the Nim engine, never in the DOM.

---

## 6. PDF strategy

- **v1: export + place.** Own Nim PDF/X writer for output; pdfium/mupdf to render/place
  existing PDFs as art.
- **Final module (eyes open): full arbitrary-PDF editing.** There is **no mature library**
  for this — PDF stores positioned glyphs, not editable text. It requires building a
  parser, content-stream interpreter, structure reconstruction (glyphs→words→lines→
  paragraphs→reading-order), font reverse-mapping, and round-trip re-export. It is a
  *second product*, and it can only be built *after* the native engine exists (you must
  reflow edits *into* our document model). Therefore it sequences **last** and changes
  nothing earlier.

---

## 7. UI / UX

- **Hybrid GUI:** Nim/WASM canvas owns the document; **Svelte DOM** owns the chrome
  (panels, menus, dialogs, inputs, color pickers). Keeps free browser widgets, native text
  input, IME, and accessibility.
- **Accessibility (by default):** chrome is DOM → accessible for free. The **document
  canvas needs an ARIA shadow-DOM mirror** (Figma-style) — a hidden DOM tree mirroring the
  node structure for screen readers. Budgeted as a real feature, not an afterthought.
- **Polish bar:** "silent luxury" — Linear-grade. Motion, latency, and restraint are
  features.

---

## 8. The bridge (your headline UI-engineering artifact)

- **Intents in:** Svelte sends serialized commands (`{type:"setFill", target, cmyk}`).
- **View-model out:** Nim mutates the CRDT, derives a view-model (selection, properties,
  layer tree) and emits it as JSON.
- **Cold + typed:** boundary fires only on discrete events; **TS types are generated from
  the Nim definitions** so the contract can't drift. Unidirectional, Redux/Elm-shaped.
- This is the single most "senior" thing in the repo. Keep it clean.

---

## 9. Open decisions (deliberately deferred)

1. **Launch beachhead** — restaurants/menus is the recommendation; not yet committed.
2. **Canvas accessibility approach** — full ARIA mirror vs. partial; timing.
3. **pdfium vs mupdf** for placing PDFs (license + WASM size trade-off).

---

## 10. Honest risk register

1. **Scope vs. solo / "fewest lines."** "Fewest lines" applies to *our* code (primitives,
   view-model, glue) — NOT the integrated system (WASM engine + 5 C-lib integrations + own
   PDF/X writer + Automerge multiplayer + sync server + accessible chrome + SaaS infra).
   Honest 0→1 estimate: **months, not weeks**, even with AI leverage.
2. **Maximalism.** Two maximal choices survived the grill: real-time multiplayer and
   eventual full-PDF-edit. Each is fine alone; carrying both into *early* milestones is the
   top launch risk. Multiplayer can sit behind a CRDT-shaped single-user core if needed.
3. **Nim is niche for a UI-role showcase.** It signals systems range but most UI
   interviewers won't read it. The *legible* surface they WILL read — Svelte/TS, the WASM
   bridge, canvas interaction, a11y — must be world-class.
4. **Canvas a11y is not automatic.** See §7.

---

## 11. Build sequence (thinnest slice that proves the moat)

Each step is independently demoable.

1. **Toolchain spike** — Nim→WASM "hello triangle" via boxy on a WebGL canvas inside a
   Svelte shell. Proves toolchain + bridge skeleton. *(scaffolded here)*
2. **Frame + Story** — one frame, HarfBuzz-shaped text, 60fps pan/zoom. Proves rendering.
3. **Color moat** — CMYK swatch + lcms2 soft-proof + export a one-page **PDF/X**. This is
   the ProductHunt screenshot.
4. **Multiplayer** — add Automerge; two tabs editing live. Proves collab.

If 1–3 land, you have what no Canva/Figma clone has: a browser tool that exports genuinely
press-correct PDF. That alone is the wedge.

---

## 12. Repo layout

```
.
├── DESIGN.md            ← this file
├── README.md
├── Makefile             ← top-level dev/build commands
├── package.json         ← pnpm workspace root
├── pnpm-workspace.yaml
├── scripts/
│   └── bootstrap.sh     ← installs nim, emscripten, pocketbase
├── engine/              ← Nim engine (native + WASM)
│   ├── nimscribus.nimble
│   ├── config.nims      ← WASM (emscripten) build config
│   └── src/
│       ├── nimscribus.nim   ← entry + exported bridge fns
│       ├── primitives.nim   ← the 8 primitives
│       ├── document.nim     ← document tree
│       ├── bridge.nim       ← intents in / view-model out (JSON)
│       └── render.nim       ← boxy/pixie render loop (stub → real)
├── web/                 ← Svelte chrome (runnable today vs. mock bridge)
│   └── src/lib/bridge.ts, types.gen.ts, App.svelte ...
├── backend/             ← Nim native server (sync relay + export) [stub]
└── pocketbase/          ← pb config / migrations [notes]
```
