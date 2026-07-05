<script lang="ts">
  import { onMount } from "svelte";
  import { loadEngine, type Engine } from "./lib/bridge";
  import type { ViewModel, Intent, Cmyk } from "./lib/types.gen";
  import { softProof } from "./lib/mockEngine";
  import Canvas from "./lib/Canvas.svelte";

  let engine = $state<Engine | null>(null);
  let vm = $state<ViewModel | null>(null);

  // The whole app is unidirectional: send an intent, replace the view-model.
  function send(intent: Intent) {
    if (!engine) return;
    vm = engine.dispatch(intent);
  }

  onMount(async () => {
    engine = await loadEngine();
    vm = engine.init();
  });

  const selected = $derived(vm?.props[0]);
  const selectedFill = $derived<Cmyk | undefined>(selected?.cmyk);

  function setChannel(ch: keyof Cmyk, value: number) {
    if (!selected || !selectedFill) return;
    send({ type: "setFill", target: selected.id, cmyk: { ...selectedFill, [ch]: value } });
  }
</script>

<div class="app">
  <header>
    <div class="brand">
      <span class="dot"></span>
      nim-scribus-essential
    </div>
    <div class="title">{vm?.title ?? "…"}</div>
    <div class="status">
      engine: <b class:mock={engine?.backend === "mock"}>{engine?.backend ?? "loading"}</b>
    </div>
  </header>

  <div class="body">
    <!-- Left: layers panel = the AST/DAG editor (DESIGN.md §3) -->
    <aside class="panel left">
      <div class="panel-h">Layers</div>
      <ul role="tree" aria-label="Document layers">
        {#each vm?.layers ?? [] as l (l.id)}
          <li role="treeitem" aria-selected={vm?.selection.includes(l.id)}>
            <button
              class="row"
              class:sel={vm?.selection.includes(l.id)}
              style="padding-left:{8 + l.depth * 14}px"
              onclick={() => send({ type: "select", ids: [l.id] })}
            >
              <span class="kind">{l.kind}</span>
              <span class="id">{l.name}</span>
            </button>
          </li>
        {/each}
      </ul>
      <button class="add" onclick={() => send({ type: "createText", x: 80, y: 420, w: 300, h: 80, text: "New text" })}>
        + Text frame
      </button>
    </aside>

    <!-- Center: the document canvas (Nim/WASM/WebGL in the real build) -->
    <main class="canvas-wrap">
      {#if vm}
        <Canvas {vm} onSelect={(id) => send({ type: "select", ids: [id] })} />
      {/if}
    </main>

    <!-- Right: properties — live CMYK with soft-proof swatch (the moat) -->
    <aside class="panel right">
      <div class="panel-h">Properties</div>
      {#if selected && selectedFill}
        <div class="swatch" style="background:{softProof(selectedFill)}"></div>
        <div class="props">
          {#each ["c", "m", "y", "k"] as ch (ch)}
            <label>
              <span>{ch.toUpperCase()}</span>
              <input
                type="range" min="0" max="1" step="0.01"
                value={selectedFill[ch as keyof Cmyk]}
                oninput={(e) => setChannel(ch as keyof Cmyk, +e.currentTarget.value)}
              />
              <em>{Math.round(selectedFill[ch as keyof Cmyk] * 100)}</em>
            </label>
          {/each}
        </div>
        <p class="note">CMYK authored · soft-proofed to screen. Exports as PDF/X.</p>
      {:else}
        <p class="empty">Select an object to edit its color.</p>
      {/if}
    </aside>
  </div>
</div>

<style>
  :global(body) { margin: 0; }
  .app {
    --bg: #0e0f12;
    --panel: #16171b;
    --line: rgba(255, 255, 255, 0.07);
    --text: #e7e8ea;
    --muted: #8a8d96;
    --accent: #5b8cff;
    font-family: Inter, ui-sans-serif, system-ui, sans-serif;
    color: var(--text);
    background: var(--bg);
    height: 100vh;
    display: flex;
    flex-direction: column;
    overflow: hidden;
  }
  header {
    height: 44px;
    display: grid;
    grid-template-columns: 1fr auto 1fr;
    align-items: center;
    padding: 0 14px;
    border-bottom: 1px solid var(--line);
    background: var(--panel);
    font-size: 13px;
  }
  .brand { display: flex; align-items: center; gap: 8px; font-weight: 600; letter-spacing: -0.01em; }
  .dot { width: 9px; height: 9px; border-radius: 50%;
    background: conic-gradient(#00aeef, #ec008c, #fff200, #5b8cff); }
  .title { color: var(--muted); justify-self: center; }
  .status { justify-self: end; color: var(--muted); }
  .status b { color: #7ee787; font-weight: 600; }
  .status b.mock { color: #e3b341; }

  .body { flex: 1; display: grid; grid-template-columns: 220px 1fr 240px; min-height: 0; }
  .panel { background: var(--panel); display: flex; flex-direction: column; min-height: 0; }
  .left { border-right: 1px solid var(--line); }
  .right { border-left: 1px solid var(--line); padding-bottom: 14px; }
  .panel-h {
    font-size: 11px; text-transform: uppercase; letter-spacing: 0.08em;
    color: var(--muted); padding: 14px 14px 8px;
  }

  ul { list-style: none; margin: 0; padding: 0; overflow: auto; flex: 1; }
  li { margin: 1px 6px; }
  .row {
    display: flex; gap: 8px; align-items: baseline; width: 100%;
    padding: 6px 10px; font-size: 12.5px; cursor: pointer; border-radius: 6px;
    background: none; border: none; color: inherit; text-align: left;
    font-family: inherit;
  }
  .row:hover { background: rgba(255, 255, 255, 0.04); }
  .row:focus-visible { outline: 2px solid var(--accent); outline-offset: -2px; }
  .row.sel { background: rgba(91, 140, 255, 0.16); box-shadow: inset 0 0 0 1px rgba(91,140,255,0.35); }
  .kind { color: var(--muted); font-size: 10px; text-transform: uppercase; letter-spacing: 0.04em; }
  .id { color: var(--text); }

  .add {
    margin: 8px 12px; padding: 8px; font-size: 12.5px;
    background: rgba(255, 255, 255, 0.05); color: var(--text);
    border: 1px solid var(--line); border-radius: 8px; cursor: pointer;
  }
  .add:hover { background: rgba(255, 255, 255, 0.09); }

  .canvas-wrap { min-width: 0; min-height: 0; }

  .swatch {
    height: 72px; margin: 4px 14px 14px; border-radius: 10px;
    box-shadow: inset 0 0 0 1px rgba(255, 255, 255, 0.08);
  }
  .props { display: flex; flex-direction: column; gap: 10px; padding: 0 14px; }
  .props label { display: grid; grid-template-columns: 18px 1fr 28px; align-items: center; gap: 8px; font-size: 12px; }
  .props span { color: var(--muted); }
  .props em { color: var(--text); font-style: normal; text-align: right; font-variant-numeric: tabular-nums; }
  input[type="range"] { width: 100%; accent-color: var(--accent); }
  .note { color: var(--muted); font-size: 11px; padding: 14px; line-height: 1.5; }
  .empty { color: var(--muted); font-size: 12.5px; padding: 0 14px; }
</style>
