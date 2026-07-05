// JS mock of the Nim engine — identical contract to engine/src/bridge.nim.
// Lets the chrome run with zero Nim/WASM installed. Swapped out automatically
// once engine.wasm exists. Keep behaviour in lockstep with the Nim dispatch().

import type { Intent, ViewModel, LayerVM, Cmyk } from "./types.gen";

interface MockNode {
  id: string;
  kind: LayerVM["kind"];
  visible: boolean;
  fill?: Cmyk;
  x: number;
  y: number;
  children: MockNode[];
}

function demoDoc(): MockNode {
  return {
    id: "page1", kind: "frame", visible: true, x: 0, y: 0,
    children: [
      { id: "frame2", kind: "frame", visible: true, x: 80, y: 80, children: [] },
      { id: "rect3", kind: "path", visible: true, x: 80, y: 240,
        fill: { c: 0, m: 0.8, y: 0.9, k: 0 }, children: [] },
    ],
  };
}

export class MockEngine {
  private root = demoDoc();
  private selection: string[] = [];

  private find(id: string, n = this.root): MockNode | undefined {
    if (n.id === id) return n;
    for (const c of n.children) {
      const r = this.find(id, c);
      if (r) return r;
    }
    return undefined;
  }

  private viewModel(): ViewModel {
    const layers: LayerVM[] = [];
    const walk = (n: MockNode, depth: number) => {
      layers.push({ id: n.id, kind: n.kind, name: n.id, depth, visible: n.visible });
      n.children.forEach((c) => walk(c, depth + 1));
    };
    walk(this.root, 0);
    const props = this.selection
      .map((id) => this.find(id))
      .filter((n): n is MockNode => !!n)
      .map((n) => ({ id: n.id, kind: n.kind, cmyk: n.fill }));
    return { title: "Demo Menu (mock)", layers, selection: this.selection, props };
  }

  init(): ViewModel {
    this.root = demoDoc();
    this.selection = [];
    return this.viewModel();
  }

  dispatch(intent: Intent): ViewModel {
    switch (intent.type) {
      case "select":
        this.selection = intent.ids;
        break;
      case "setFill": {
        const n = this.find(intent.target);
        if (n) n.fill = intent.cmyk;
        break;
      }
      case "moveNode": {
        const n = this.find(intent.target);
        if (n) { n.x += intent.dx; n.y += intent.dy; }
        break;
      }
      case "createText": {
        const id = "frame" + (this.root.children.length + 2);
        this.root.children.push({
          id, kind: "frame", visible: true, x: intent.x, y: intent.y, children: [],
        });
        this.selection = [id];
        break;
      }
      case "deleteNode":
        this.root.children = this.root.children.filter((c) => c.id !== intent.target);
        break;
    }
    return this.viewModel();
  }

  renderFrame(): number {
    let n = 0;
    const walk = (x: MockNode) => { n++; x.children.forEach(walk); };
    walk(this.root);
    return n;
  }
}

/** Soft-proof preview (CMYK -> RGB). Mirrors render.nim softProof; lcms2 later. */
export function softProof(c: Cmyk): string {
  const r = Math.round(255 * (1 - c.c) * (1 - c.k));
  const g = Math.round(255 * (1 - c.m) * (1 - c.k));
  const b = Math.round(255 * (1 - c.y) * (1 - c.k));
  return `rgb(${r}, ${g}, ${b})`;
}
