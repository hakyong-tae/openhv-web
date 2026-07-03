#!/bin/bash
# Crawl the OpenHV WASM static build from the rosebud gateway into public/
set -u
GW="https://playground-gateway-v2-snduoq54tq-uc.a.run.app/api/server/4fd73692-811f-4e98-9d63-dfd5717ab4f4"
PUB="/Users/hytae/Downloads/openhv-web/public"
SP="/private/tmp/claude-501/-Users-hytae-Downloads/61db4c1d-4c9e-494d-b2f0-54d8d9f0400c/scratchpad"
FAIL=0

get() { # get <relpath>
  local rel="$1" out="$PUB/$1"
  mkdir -p "$(dirname "$out")"
  local code
  code=$(curl -s -w '%{http_code}' -o "$out" "$GW/$rel")
  if [ "$code" != "200" ]; then
    echo "FAIL $code $rel"; rm -f "$out"; FAIL=$((FAIL+1))
  fi
}

mkdir -p "$PUB"

# root files
for f in index.html boot-config.json asset-bundles.json VERSION; do get "$f"; done

# js interop
for f in webgl-interop.js input-interop.js font-interop.js audio-interop.js game-loop.js persistent-fs.js; do
  get "js/$f"
done

# shaders
for f in combined.vert combined.frag model.vert model.frag postprocess.vert \
         postprocess_flash.frag postprocess_tint.frag postprocess_chronoshift.frag \
         postprocess_menufade.frag postprocess_textured.vert \
         postprocess_textured_sonic.frag postprocess_textured_vortex.frag; do
  get "glsl/$f"
done

# blazor runtime
get "_framework/blazor.webassembly.js"
get "_framework/blazor.boot.json"

# .NET assemblies (parallel, 8 at a time)
export GW PUB
xargs -P 8 -I {} sh -c '
  out="$PUB/assets/_framework/{}"
  mkdir -p "$(dirname "$out")"
  code=$(curl -s -w "%{http_code}" -o "$out" "$GW/assets/_framework/{}")
  [ "$code" = "200" ] || { echo "FAIL $code assets/_framework/{}"; rm -f "$out"; }
' < "$SP/framework-files.txt"

# the big mods bundle
echo "downloading mods-bundle.bin (117MB)..."
get "assets/mods-bundle.bin"

echo "root-file failures: $FAIL"
echo "total size:"; du -sh "$PUB"
echo "file count:"; find "$PUB" -type f | wc -l
