#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
swift build -c release --product Mosslet
swift build -c release --product mossletctl
bin="$(swift build -c release --show-bin-path)"
app="$PWD/build/Mosslet.app"
mkdir -p "$app/Contents/Helpers" "$app/Contents/MacOS" "$app/Contents/Resources" .build/icon.iconset
cp "$bin/Mosslet" "$app/Contents/MacOS/"
cp "$bin/mossletctl" "$app/Contents/Helpers/mosslet"
codesign --force --sign - "$app/Contents/Helpers/mosslet"
cp Sources/MossletCLI/server.py "$app/Contents/Resources/MossletHTTP.py"
ditto "$bin/Mosslet_Mosslet.bundle" "$app/Contents/Resources/Mosslet_Mosslet.bundle"
for size in 16 32 128 256 512; do
    sips -z "$size" "$size" Artwork/Icon.png --out ".build/icon.iconset/icon_${size}x${size}.png" >/dev/null
    sips -z "$((size*2))" "$((size*2))" Artwork/Icon.png --out ".build/icon.iconset/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns .build/icon.iconset -o "$app/Contents/Resources/Mosslet.icns"
cp Tools/Info.plist "$app/Contents/Info.plist"
codesign --force --sign - "$app"
echo "$app"
