#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
target="$PWD/public"
mkdir -p "$target"
test -z "$(ls -A "$target")" || { echo "Use an empty public directory"; exit 1; }
export HOME="$work/home" XDG_DATA_HOME="$work/home/.local/share" XDG_CONFIG_HOME="$work/home/.config" XDG_CACHE_HOME="$work/home/.cache"
templates="$XDG_DATA_HOME/godot/export_templates/4.5.1.stable"
mkdir -p "$templates"
(
 cd "$work"
 base=https://github.com/godotengine/godot/releases/download/4.5.1-stable
 for file in SHA512-SUMS.txt Godot_v4.5.1-stable_linux.x86_64.zip Godot_v4.5.1-stable_export_templates.tpz; do
   curl -fsSL --retry 3 "$base/$file" -o "$file"
 done
 for file in Godot*; do
   awk -v f="$file" '$2==f || $2=="*"f {print}' SHA512-SUMS.txt | sha512sum -c -
 done
 unzip -q '*linux.x86_64.zip'
 unzip -q -j *.tpz 'templates/web*release.zip' -d "$templates"
)
python3 web/prepare.py DECOMPILED "$work/game"
godot="$work/Godot_v4.5.1-stable_linux.x86_64"
"$godot" --headless --path "$work/game" --import > "$work/import.log" 2>&1 || { tail -100 "$work/import.log"; exit 1; }
"$godot" --headless --path "$work/game" --export-release Web "$target/game.html" > "$work/export.log" 2>&1 || { tail -100 "$work/export.log"; exit 1; }
if grep -E 'SCRIPT ERROR:|ERROR: (Cannot export|Failed to export)' "$work/export.log"; then exit 1; fi
for ext in html js wasm pck; do test -s "$target/game.$ext"; done
cp web/index.html "$target/"
sed -i "s/__SIZE__/$(du -sm "$target"|cut -f1)/g" "$target/index.html"
du -ah "$target" | tail -18

# Keep browser Find Next from taking F3 while the game canvas is focused.
python3 - "$target/game.html" <<'PY'
from pathlib import Path
import sys
p=Path(sys.argv[1])
html=p.read_text()
assert '</body>' in html
p.write_text(html.replace('</body>', '''<script>
window.addEventListener('keydown', function(event) {
  if (event.key === 'F3' && document.activeElement === document.getElementById('canvas') &&
      !event.ctrlKey && !event.altKey && !event.metaKey) event.preventDefault();
}, true);
</script></body>'''))
PY
