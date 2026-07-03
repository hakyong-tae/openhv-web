# OpenHV Web

[OpenHV](https://github.com/OpenHV/OpenHV) — a free/open-content sci-fi real-time
strategy game built on the [OpenRA](https://github.com/OpenRA/OpenRA) engine —
running entirely in the browser via a .NET WebAssembly build. No installer, no
launcher: the engine boots from static files, stages its assets into an in-browser
virtual filesystem, and runs the shellmap, skirmish, and menu flow client-side.

**Play:** https://hakyong-tae.github.io/openhv-web/

## Source & license (GPLv3)

This is a redistribution of GPL-licensed software. Complete corresponding source
is available at the upstream projects below.

| Component | Upstream | License |
|---|---|---|
| RTS engine | [OpenRA/OpenRA](https://github.com/OpenRA/OpenRA) | GPLv3 |
| WebAssembly port of the engine | [gitlab.com/openra-wasm-port/root](https://gitlab.com/openra-wasm-port/root) | GPLv3 |
| Game mod & content (`hv.oramod`) | [OpenHV/OpenHV](https://github.com/OpenHV/OpenHV) | GPLv3 (code); CC-licensed art & audio |

Full license text: [`COPYING`](COPYING).

**No proprietary assets.** This build ships only the OpenHV mod (`modId: hv`,
`content: null` in `boot-config.json`); it does **not** include or stage any
Command & Conquer / Red Alert game data. "Command & Conquer" and "Red Alert" are
trademarks of Electronic Arts and are not used here.

## Run locally

```bash
export PATH="$HOME/.nvm/versions/node/v23.11.0/bin:$PATH"
npm install
npm run dev      # → http://localhost:3023
npm run build    # → dist/ (static, self-contained)
```

## How it boots

`index.html` orchestrates: `Blazor.start()` loads the .NET runtime + assemblies
(`_framework/`), then the boot script stages files into the Emscripten MEMFS —
engine files, GLSL shaders, and the mod bundle — before calling into the engine
(`Step_InitEngineAsync('hv')` → shellmap → game loop). Saves/settings persist to
IndexedDB via `js/persistent-fs.js`.

### Split asset bundle

The OpenHV mod content ships as `mods-bundle.bin` (~112 MB). To stay under host
per-file size limits (GitHub's 100 MB), it is split into
`assets/mods-bundle.bin.part00..02`. `asset-bundles.json` lists the parts in
`dataParts`, and the loader (`fetchBundleBytes`) fetches and concatenates them
back into the original contiguous layout before the offset table is applied. The
reassembled bytes are identical to the original single file.

See [`NOTES.md`](NOTES.md) for the full architecture and provenance notes.
