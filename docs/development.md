# Developing Mosslet

[Mosslet](../README.md) · [How to play](playing.md) · [CLI and HTTP contracts](interfaces.md)

For a ready-to-play app, follow [Install on Mac](../README.md#install-on-mac). The steps below are for working on the source.

## Build and test

The package targets macOS 14 or later and declares Swift tools 5.9. Use Xcode with the macOS SDK. Python 3.9+ runs the optional HTTP transport and the interface tests. The game’s images are already in the checkout.

```sh
./Tools/build-app.sh
swift test -c release
python3 Tools/test-interfaces.py build/Mosslet.app/Contents/Helpers/mosslet
```

The build script compiles both executables, bundles the art and HTTP adapter, and signs the local app bundle ad hoc. Open `build/Mosslet.app` to play. You can also open `Package.swift` in Xcode. To work on terminal behavior alone, try `swift run mossletctl help`.

The Swift tests inject dates to cover all six base animals, growth boundaries, time away, independent trait inheritance and save/reload across generations. They also cover an outdated window acting on a previous pet. The interface test creates a disposable save, runs the packaged CLI and socket server, and checks cross-interface consistency through breeding and 32 concurrent play actions.

## Package a universal disk image

From a clean checkout, run the tests above, then build the download with an Xcode toolchain that supports both architectures.

```sh
./Tools/build-app.sh --dmg
(cd build && shasum -a 256 -c Mosslet.dmg.sha256)
```

The script stages the app in an empty directory, checks both executables for arm64 and x86_64, strips local debug symbols and signs the helper and app ad hoc. It verifies the disk image and writes `build/Mosslet.dmg` and `build/Mosslet.dmg.sha256`. The image contains the app and a link to Applications. No saves or documentation GIFs are bundled.

Before publishing, copy the app out of the mounted image and eject it. Test the copied app with an [isolated save](#try-an-isolated-save), then run the interface suite against its `Contents/Helpers/mosslet`. Use the same asset names on the latest GitHub release so the README download keeps working. Include the signing status and the SHA-256 digest in the release notes. The current build script does not perform Developer ID signing or [Apple notarization](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution).

## Language and documentation

English is the default for the app, terminal and HTTP game messages. Keep English first in `gameText` and supply the Thai translation second. The language switch lives in [Language.swift](../Sources/PetLife/Language.swift). Keep command names, JSON keys and action IDs stable when translating. The interface suite checks a new English world and an explicit Thai request.

Update the [English README](../README.md) and [play guide](playing.md) when controls or progression change. The Thai editions live in [README.th.md](../README.th.md) and [playing.th.md](playing.th.md).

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
| Visibility, growth and external save updates | [Garden.swift](../Sources/Mosslet/Garden.swift) |
| Festival dates, clues and wardrobe | [Festivals.swift](../Sources/PetLife/Festivals.swift) |
| Outfits and celebrations | [FestivalArt.swift](../Sources/Mosslet/FestivalArt.swift) and [FestivalScenes.swift](../Sources/Mosslet/FestivalScenes.swift) |
| Animation timing and action selection | [Motion.swift](../Sources/Mosslet/Motion.swift) |
| Pet poses, surroundings and game props | [Acting.swift](../Sources/Mosslet/Acting.swift) · [Scenery.swift](../Sources/Mosslet/Scenery.swift) · [GameScene.swift](../Sources/Mosslet/GameScene.swift) |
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

The [festival gallery](festival-gallery.md) shows the same SwiftUI `Landscape` and `GestureClip.party` frames as the app. The GIFs live under [docs/images](images/) and stay out of the app bundle. To check an outfit in the app, choose **Explore → Festivals → Preview**. Keep the corner home visible to confirm it stays on the live date. Use `swift test -c release --filter FestivalTests` to check actual unlock dates without changing your Mac’s clock.

## Animation and energy

Both houses and the live portrait observe the same `SceneMotion`. Only drawing views subscribe to its frames. Keep game decisions and field guide construction outside the frame callback. The scene uses a 240 × 106 grid and the pet uses a 40 × 40 sprite with its feet on row 34. Shared stamps use the palette in `Scenery.swift`. The GIFs in this repository are previews and stay outside the application bundle.

- One cancellable timer schedules the next frame. Daytime idle frames are 1.3 seconds apart. Sleep and Low Power Mode stretch that to 2.5 seconds. Short actions run at up to 8 frames per second, or 5 in Low Power Mode.
- macOS Reduce Motion stops the animation timer. Hiding, minimizing or fully covering both windows, sleeping the display or leaving the session also stops the separate game clock. The next visible window catches up from timestamps.
- A single preference, `lastSeenForm`, remembers the last pet ID and form seen on this Mac. Returning after growth plays one reveal. A new generation starts fresh. No animation state enters the save, CLI or HTTP contract.
- The newest reaction can interrupt an earlier one. Rapid external writes can arrive in one filesystem notification. The desktop shows the latest saved state and may skip intermediate reactions. Hidden windows do not queue a replay.

Run `swift test -c release --filter MotionTests` for viewport rendering, the shared save, Echo hints and timer controls. For a manual check, keep just the journal open and run `mosslet play` after hatching. Open the corner house as well and try `mosslet clean`. Both scenes should show the same bubbles. See the [timing and memory measurements](../Benchmarks/README.md) for the sampling method.

## Explore rules and persistence

[FieldGuide.swift](../Sources/PetLife/FieldGuide.swift) builds an action list from one world and date. The SwiftUI Explore view, CLI and HTTP client all see the same prices and lock reasons. A write reloads under the existing file lock, rebuilds the legal moves, checks the requested ID and applies its cost and effect together. No new daemon or polling loop is required. Inactive apps calculate job readiness from timestamps on the next read. Visible windows include those timestamps in the existing one-shot clock schedule.

- [WorldLife](../Sources/PetLife/WorldLife.swift) holds the household and individual histories. [Progress](../Sources/PetLife/Progress.swift) provides chapters, the calendar and adult forecast.
- [Games](../Sources/PetLife/Games.swift), [Homestead](../Sources/PetLife/Homestead.swift), [Discovery](../Sources/PetLife/Discovery.swift) and [Extras](../Sources/PetLife/Extras.swift) define individual choices. Add a move beside its prerequisites and effect. Its ID is a public API. Add a test for the success and refusal cases.
- A v1 read is side-effect free. The first successful mutation backs up the old file beside it and writes version 2 atomically. An existing backup is preserved. Keep older binaries away from the new save. To roll back, quit every client, keep a copy of the current file and restore the pre-upgrade backup as `garden.json`. Later progress remains in the v2 copy.
- [WorldTests](../Tests/PetLifeTests/WorldTests.swift) injects dates to cover the 54 base and specialty combinations, game rules, clinics, friends, all four seasonal pie contests and persistent jobs. The [interface suite](../Tools/test-interfaces.py) drives the packaged CLI and server through nine chapters and a new generation, including a race for a single harvest. It adjusts deadlines only inside a temporary save. The production API has no time override.
- [FestivalTests](../Tests/PetLifeTests/FestivalTests.swift) checks each occasion, local midnight, shared dates, annual repeats and outfit persistence. The calendar reads the family’s first egg and the local day at the game’s effective time. Existing version 2 saves default to calendar outfits. Discoveries use one year per occasion in `Estate.dates` and an optional `pinnedOutfit`. The preview stays in SwiftUI and uses the existing motion timer.
- [Desktop measurements](../Benchmarks/README.md) include the 2.1 animation traces and the earlier baselines.
