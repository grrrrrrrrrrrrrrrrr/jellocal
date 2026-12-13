#!/bin/bash
# Renders the app icon (assets/icons/icon.svg) into the macOS .icns, the Linux hicolor PNGs and
# the Windows .ico.
# Needs resvg (from mise) and macOS's iconutil; rerun after editing the SVG and commit the output.
set -euo pipefail
cd "$(dirname "$0")/.."
[[ "$(uname -s)" == Darwin ]] || { echo 'Making the .icns needs macOS (iconutil).' >&2; exit 1; }

svg=assets/icons/icon.svg
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
iconset="$work/AppIcon.iconset"
mkdir -p "$iconset" assets/linux/icons
for size in 16 32 128 256 512; do
  resvg -w "$size" -h "$size" "$svg" "$iconset/icon_${size}x${size}.png"
  resvg -w $((size * 2)) -h $((size * 2)) "$svg" "$iconset/icon_${size}x${size}@2x.png"
done
iconutil -c icns "$iconset" -o assets/macos/AppIcon.icns
for size in 32 48 64 128 256 512; do
  resvg -w "$size" -h "$size" "$svg" "assets/linux/icons/$size.png"
done
# The Windows .ico (the installer's, and its shortcuts'): PNG images, as Windows Vista and later
# read them, at the sizes Explorer and the Start menu ask for.
ico_sizes=(16 24 32 48 64 256)
for size in "${ico_sizes[@]}"; do
  resvg -w "$size" -h "$size" "$svg" "$work/ico-$size.png"
done
mkdir -p assets/windows
python3 - "$work" "${ico_sizes[@]}" <<'EOF'
import struct, sys
from pathlib import Path

work, sizes = Path(sys.argv[1]), [int(s) for s in sys.argv[2:]]
images = [(work / f"ico-{s}.png").read_bytes() for s in sizes]
header = struct.pack("<HHH", 0, 1, len(images))
offset = len(header) + 16 * len(images)
entries = b""
for size, data in zip(sizes, images):
    # Width and height 0 mean 256.
    entries += struct.pack("<BBBBHHII", size % 256, size % 256, 0, 0, 1, 32, len(data), offset)
    offset += len(data)
Path("assets/windows/jellocal.ico").write_bytes(header + entries + b"".join(images))
EOF
echo "Wrote assets/macos/AppIcon.icns, assets/linux/icons/*.png and assets/windows/jellocal.ico"
