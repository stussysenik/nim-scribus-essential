# nim-scribus-essential — top-level dev/build commands
.PHONY: help bootstrap install dev web engine-wasm engine-native backend pocketbase clean

help:
	@echo "Targets:"
	@echo "  bootstrap     install nim + emscripten + pocketbase (scripts/bootstrap.sh)"
	@echo "  install       pnpm install (web deps)"
	@echo "  web           run Svelte chrome (mock bridge if no wasm) -> :5173"
	@echo "  engine-wasm   compile Nim engine -> web/src/lib/engine.{js,wasm}"
	@echo "  engine-native compile Nim engine native (server/export)"
	@echo "  dev           engine-wasm + web (real engine)"
	@echo "  backend       run the Nim native sync-relay server [stub]"
	@echo "  pocketbase    run local PocketBase [needs bootstrap]"
	@echo "  clean         remove build artifacts"

bootstrap:
	./scripts/bootstrap.sh

install:
	pnpm install

web:
	pnpm --filter web dev

# Nim -> WASM via emscripten. Outputs engine.js + engine.wasm into the web app.
engine-wasm:
	cd engine && nimble wasm

engine-native:
	cd engine && nimble native

dev: engine-wasm
	pnpm --filter web dev

backend:
	cd backend && nim c -r src/server.nim

pocketbase:
	cd pocketbase && ./pocketbase serve

clean:
	rm -rf engine/nimcache engine/*.wasm engine/*.js \
	       web/src/lib/engine.wasm web/src/lib/engine.js \
	       web/dist backend/server
