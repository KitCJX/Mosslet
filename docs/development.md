# Developing Mosslet

[Project overview](../README.en.md) · [CLI and HTTP contracts](interfaces.md)

## Build and test

The package targets macOS 14 or later and declares Swift tools 5.9. Use Xcode with the macOS SDK. Python 3.9+ runs the optional HTTP transport and the interface tests. The game’s images are already in the checkout.

```sh
./Tools/build-app.sh
swift test -c release
python3 Tools/test-interfaces.py build/Mosslet.app/Contents/Helpers/mosslet
```

The build script compiles both executables, bundles the art and HTTP adapter, and signs the local app bundle ad hoc. Open `build/Mosslet.app` to play. You can also open `Package.swift` in Xcode. To work on terminal behavior alone, try `swift run mossletctl help`.

The Swift tests inject dates to cover all six adult forms, growth boundaries, time away, independent trait inheritance and save/reload across generations. They also cover an outdated window acting on a previous pet. The interface test creates a disposable save, runs the packaged CLI and socket server, and checks cross-interface consistency through breeding and 32 concurrent play actions.

## Where a command goes

```mermaid
flowchart LR
    UI["SwiftUI window"] --> S["PetLife · GameService"]
    CLI["Native CLI"] --> S
    HTTP["HTTP over Unix socket"] -->|"CLI in JSON mode"| CLI
    S --> W["World · growth and care rules"]
    S --> F["SaveFile · garden.json"]
```

| Responsibility | Entry point |
|---|---|
| Growth, food, habitats, inheritance and lineage | [Life.swift](../Sources/PetLife/Life.swift) |
| Read and action transactions shared by the GUI and CLI | [GameService.swift](../Sources/PetLife/GameService.swift) |
| Save format, file locking and atomic replacement | [SaveFile.swift](../Sources/PetLife/SaveFile.swift) |
| Visibility, short animations and external save updates | [Garden.swift](../Sources/Mosslet/Garden.swift) |
| CLI parsing, output and HTTP routing | [MossletCLI](../Sources/MossletCLI/) |

`GameService.read(at:)` loads or creates a world. `perform(_:for:at:)` locks the save, loads the latest world, applies the action and writes it atomically. A GUI call supplies the displayed pet’s UUID so a stale window cannot accidentally care for a newly hatched generation. The GUI observes the save directory because each atomic write replaces the file. When the house becomes visible it rereads the latest state.

Growth and needs are derived from timestamps. The simulation catches up when observed or changed. Nighttime uses the local calendar, and the desktop schedules short animation and clock callbacks while a window is visible.

## Try an isolated save

From the repository root, this starts a separate copy of the CLI and desktop game on the same temporary save. The shell variable also selects the socket if you start `serve` from that shell.

```sh
export MOSSLET_SAVE_DIRECTORY="$(mktemp -d /tmp/mosslet-dev.XXXXXX)"
./build/Mosslet.app/Contents/Helpers/mosslet status --json
open -n --env "MOSSLET_SAVE_DIRECTORY=$MOSSLET_SAVE_DIRECTORY" build/Mosslet.app
```

The normal save is `~/Library/Application Support/Mosslet/garden.json`. A directory can also contain `garden.lock`, `api.lock` and `api.sock`. The JSON file holds the pet and its history. Stop the test server and close the test app when finished. Use `unset MOSSLET_SAVE_DIRECTORY` to return that shell to the normal save.

## Edit the pixel art

[Artwork/draw.py](../Artwork/draw.py) draws the habitat backgrounds, sprite atlas and app icon. To regenerate them, run `python3 Artwork/draw.py` in a Python environment with Pillow installed. Then run the normal build script to package the new PNGs. The art generator is a development tool and the shipped app loads the PNGs directly.
