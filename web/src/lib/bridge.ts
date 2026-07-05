// The single boundary the chrome talks to. Intents in / ViewModel out.
//
// Loads the real Nim/WASM engine if engine.js exists (built via `make engine-wasm`);
// otherwise transparently falls back to the JS MockEngine. Same contract either way.

import type { Intent, ViewModel } from "./types.gen";
import { MockEngine } from "./mockEngine";

export interface Engine {
  readonly backend: "wasm" | "mock";
  init(): ViewModel;
  dispatch(intent: Intent): ViewModel;
  renderFrame(): number;
}

class WasmEngine implements Engine {
  readonly backend = "wasm" as const;
  constructor(
    private mod: {
      _engineInit?: () => number;
      ccall: (name: string, ret: string, argT: string[], args: unknown[]) => string;
    },
  ) {}
  init(): ViewModel {
    return JSON.parse(this.mod.ccall("engineInit", "string", [], []));
  }
  dispatch(intent: Intent): ViewModel {
    return JSON.parse(
      this.mod.ccall("engineDispatch", "string", ["string"], [JSON.stringify(intent)]),
    );
  }
  renderFrame(): number {
    return this.mod.ccall("engineRenderFrame", "number", [], []) as unknown as number;
  }
}

class MockBridge implements Engine {
  readonly backend = "mock" as const;
  private e = new MockEngine();
  init() { return this.e.init(); }
  dispatch(i: Intent) { return this.e.dispatch(i); }
  renderFrame() { return this.e.renderFrame(); }
}

export async function loadEngine(): Promise<Engine> {
  try {
    // engine.js is emitted by emscripten only after `make engine-wasm`.
    // The specifier is built at runtime so the bundler/type-checker don't
    // require the (optional) module at build time; missing -> mock fallback.
    const spec = new URL("./engine.js", import.meta.url).href;
    const factory = (await import(/* @vite-ignore */ spec)).default as () => Promise<unknown>;
    const mod = (await factory()) as ConstructorParameters<typeof WasmEngine>[0];
    return new WasmEngine(mod);
  } catch {
    return new MockBridge();
  }
}
