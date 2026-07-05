<script lang="ts">
  // Placeholder for the Nim/WASM WebGL canvas. In the real build, boxy draws
  // here from inside WASM and this component never re-renders per frame — the
  // hot path stays off the JS boundary (DESIGN.md §2). For the scaffold we draw
  // the soft-proofed document with Canvas2D so there's something true on screen.
  import type { ViewModel } from "./types.gen";
  import { softProof } from "./mockEngine";

  let { vm, onSelect }: { vm: ViewModel; onSelect: (id: string) => void } = $props();
  let el: HTMLCanvasElement;

  // A4 @ ~0.9 px/pt for the demo page.
  const SCALE = 0.9;
  const PAGE_W = 595.276 * SCALE;
  const PAGE_H = 841.89 * SCALE;

  $effect(() => {
    const ctx = el?.getContext("2d");
    if (!ctx) return;
    const dpr = window.devicePixelRatio || 1;
    el.width = PAGE_W * dpr;
    el.height = PAGE_H * dpr;
    el.style.width = `${PAGE_W}px`;
    el.style.height = `${PAGE_H}px`;
    ctx.scale(dpr, dpr);

    // page
    ctx.fillStyle = "#fff";
    ctx.fillRect(0, 0, PAGE_W, PAGE_H);

    // the one CMYK rect from the demo doc, soft-proofed
    const rect = vm.props.find((p) => p.cmyk) ?? vm.layers.find((l) => l.kind === "path");
    const fill = vm.props.find((p) => p.cmyk)?.cmyk ?? { c: 0, m: 0.8, y: 0.9, k: 0 };
    ctx.fillStyle = softProof(fill);
    ctx.fillRect(80 * SCALE, 240 * SCALE, 300 * SCALE, 200 * SCALE);

    // a text frame outline
    ctx.strokeStyle = vm.selection.includes("frame2") ? "#5b8cff" : "#d0d0d0";
    ctx.lineWidth = 1;
    ctx.strokeRect(80 * SCALE, 80 * SCALE, 400 * SCALE, 120 * SCALE);
    ctx.fillStyle = "#111";
    ctx.font = `${18 * SCALE}px Inter, system-ui, sans-serif`;
    ctx.fillText("Dinner", 90 * SCALE, 110 * SCALE);
  });

  function pick(e: MouseEvent) {
    const x = e.offsetX / SCALE;
    const y = e.offsetY / SCALE;
    if (x >= 80 && x <= 380 && y >= 240 && y <= 440) onSelect("rect3");
    else if (x >= 80 && x <= 480 && y >= 80 && y <= 200) onSelect("frame2");
  }
</script>

<div class="stage">
  <canvas bind:this={el} onclick={pick} aria-label="Document canvas"></canvas>
  <div class="badge">soft-proof preview · A4 · CMYK</div>
</div>

<style>
  .stage {
    position: relative;
    display: grid;
    place-items: center;
    height: 100%;
    overflow: auto;
    background:
      radial-gradient(circle at 50% 0%, #1c1d22 0%, #131418 60%, #0e0f12 100%);
    padding: 32px;
  }
  canvas {
    box-shadow: 0 24px 60px rgba(0, 0, 0, 0.55), 0 0 0 1px rgba(255, 255, 255, 0.04);
    border-radius: 2px;
    cursor: crosshair;
  }
  .badge {
    position: absolute;
    bottom: 14px;
    left: 14px;
    font-size: 11px;
    letter-spacing: 0.02em;
    color: #8a8d96;
    background: rgba(255, 255, 255, 0.04);
    border: 1px solid rgba(255, 255, 255, 0.06);
    padding: 4px 8px;
    border-radius: 6px;
  }
</style>
