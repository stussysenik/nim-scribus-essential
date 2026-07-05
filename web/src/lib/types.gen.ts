// GENERATED CONTRACT — mirrors engine/src/bridge.nim.
//
// In the real build a small Nim tool emits this from the bridge type defs so the
// boundary can't drift. Hand-mirrored here for the scaffold. (DESIGN.md §8)

/** Authored in CMYK — the print moat. 0..1 each. */
export interface Cmyk {
  c: number;
  m: number;
  y: number;
  k: number;
}

// ---- Intents: Svelte -> engine -------------------------------------------
export type Intent =
  | { type: "select"; ids: string[] }
  | { type: "setFill"; target: string; cmyk: Cmyk }
  | { type: "createText"; x: number; y: number; w: number; h: number; text: string }
  | { type: "moveNode"; target: string; dx: number; dy: number }
  | { type: "deleteNode"; target: string };

// ---- ViewModel: engine -> Svelte (cold, on discrete change) ---------------
export interface LayerVM {
  id: string;
  kind: "frame" | "path" | "story" | "image" | "group";
  name: string;
  depth: number;
  visible: boolean;
}

export interface PropsVM {
  id: string;
  kind: string;
  cmyk?: Cmyk;
}

export interface ViewModel {
  title: string;
  layers: LayerVM[];
  selection: string[];
  props: PropsVM[];
}
