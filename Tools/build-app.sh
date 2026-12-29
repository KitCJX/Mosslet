#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
stage=""
case "$#:${1:-}" in
    1:--dmg)
        # Keep local builds and any extra files in build/ out of the public disk image.
        stage="$(mktemp -d "$PWD/build/dmg.XXXXXX")"
        trap 'rm -rf "$stage"' EXIT
        chmod 755 "$stage"
        app="$stage/Mosslet.app"
        set -- --arch arm64 --arch x86_64 -Xswiftc -gnone
        ;;
    0:) app="$PWD/build/Mosslet.app" ;;
    *) echo "Usage: $0 [--dmg]" >&2; exit 2 ;;
esac

swift build -c release "$@"
bin="$(swift build -c release "$@" --show-bin-path)"
mkdir -p "$app/Contents/Helpers" "$app/Contents/MacOS" "$app/Contents/Resources" .build/icon.iconset
cp "$bin/Mosslet" "$app/Contents/MacOS/"
cp "$bin/mossletctl" "$app/Contents/Helpers/mosslet"
if [[ -n "$stage" ]]; then
    for binary in "$app/Contents/MacOS/Mosslet" "$app/Contents/Helpers/mosslet"; do
        lipo "$binary" -verify_arch arm64
        lipo "$binary" -verify_arch x86_64
        xcrun strip -S -x "$binary"
        # Use macOS's Swift libraries even when the build host has a custom Xcode.
        otool -arch arm64 -l "$binary" | sed -n 's/^ *path \(.*\.xctoolchain\/.*\) (offset .*/\1/p' |
            while IFS= read -r path; do
                xcrun install_name_tool -delete_rpath "$path" "$binary"
            done
    done
fi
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
codesign --verify --deep --strict "$app"

if [[ -n "$stage" ]]; then
    ln -s /Applications "$stage/Applications"
    hdiutil create -ov -fs HFS+ -format UDZO -volname Mosslet -srcfolder "$stage" build/Mosslet.dmg
    hdiutil verify build/Mosslet.dmg
    (cd build && shasum -a 256 Mosslet.dmg > Mosslet.dmg.sha256)
    echo "$PWD/build/Mosslet.dmg"
else
    echo "$app"
fi
