# nim-scribus-essential

A **print-first, color-true design tool** for the independent-creative community —
Cargo/Are.na taste, Capture One color rigor. Browser-based page layout whose
differentiator is **genuinely press-correct output**: true CMYK / ICC color and
**PDF/X export**, something no Canva/Figma clone does.

See **[DESIGN.md](./DESIGN.md)** for the full architecture and the decisions behind it.

## Stack at a glance

| Layer        | Tech |
|--------------|------|
| Engine       | **Nim** → WASM (browser) + native (server) |
| Rendering    | HarfBuzz · FreeType · pixie · **boxy/WebGL** · lcms2 |
| State        | **Automerge CRDT** (multiplayer + history, free) |
| Chrome       | **Svelte** + TypeScript (DOM panels/menus) |
| Bridge       | intents in / view-model out, cold JSON, generated TS types |
| Backend      | Nim native (CRDT sync relay + export workers) |
| Storage/auth | PocketBase (auth + blobs + snapshots) |

## Status

This is a **step-1 scaffold** (toolchain spike). What's real today vs. pending:

- ✅ **Web chrome** runs now against a **JS mock of the engine bridge** (`pnpm --filter web dev`).
- ✅ **Nim engine skeleton** — the 8 primitives, document tree, and the typed bridge
  contract are written.
- ⏳ **Nim→WASM build** requires `nim` + `emscripten` (not yet installed). Run
  `./scripts/bootstrap.sh`, then `make engine-wasm`.
- ⏳ Backend sync relay + PocketBase are stubs/notes.

## Quick start

```bash
# 1. Web chrome (works today, no Nim needed — uses the mock bridge)
pnpm install
pnpm --filter web dev        # http://localhost:5173

# 2. Full toolchain (Nim + emscripten + pocketbase)
./scripts/bootstrap.sh
make engine-wasm             # builds the engine to web/src/lib/engine.wasm
make dev                     # web chrome against the REAL wasm engine
```

## Layout

```
engine/    Nim engine (native + WASM) — the 8 primitives, bridge, render
web/       Svelte + TS chrome — runnable today vs. a mock bridge
backend/   Nim native server — CRDT sync relay + export workers [stub]
pocketbase/ auth + blobs + snapshots [notes]
scripts/   bootstrap the toolchain
```

## License

Open-core: the engine and primitives are open source; the hosted SaaS tiers are not.
(License file TBD — see DESIGN.md §1.)
