# Mosslet

[ภาษาไทย](README.md) · [CLI and HTTP API](docs/interfaces.md) · [Development](docs/development.md)

Mosslet is a pixel pet that lives in the corner of your Mac. Its egg hatches in one minute. Over the next three days, where it lives and what you feed it determine its adult form. Raise another generation and you might recognize a parent's eyes on a creature you've never seen before.

![The Thai-language corner window, with a berry rabbit in a meadow and buttons for food, play and cleaning](docs/images/corner-home.png)

The desktop app and the human-readable CLI speak Thai. Shell commands use English names, and both the CLI and the local HTTP API return JSON for scripts. All three interfaces share the same pet.

## Build and play

On **macOS 14 or later**, with Xcode and a **Swift 5.9 or newer** toolchain, run

```sh
git clone https://github.com/KitCJX/Mosslet.git
cd Mosslet
./Tools/build-app.sh
open build/Mosslet.app
```

Drag the **Mosslet** title to move the house. Once the egg hatches, **อาหาร** offers two foods, **เล่น** plays with the pet and **เช็ดบ้าน** cleans its home. The book button opens the larger window with habitat selection, the species journal and the family tree. The **−** button tucks the house into the leaf menu-bar item.

To keep the app, move `build/Mosslet.app` into Applications and open that copy. The game stores your pet separately in `~/Library/Application Support/Mosslet/garden.json`.

## Discover the next generation

- An egg hatches after 1 minute, becomes a juvenile at 24 hours and reaches adulthood at 72 hours. Growth continues while the Mac is asleep. A long absence can leave your pet hungry, and you can feed it when you return.
- The habitat where the pet spent the most time and the food it ate most often before adulthood determine one of six forms. The journal records both, so you can compare generations.
- Adults can stay with you indefinitely. Choose one of two visitors when you want another egg. The child inherits color and eyes independently, and the parents keep their place in the family tree.

## Play from the shell

From the checkout, try a read, a move and another read. The desktop app can be closed for all three commands.

```sh
./build/Mosslet.app/Contents/Helpers/mosslet status --json
./build/Mosslet.app/Contents/Helpers/mosslet move water
./build/Mosslet.app/Contents/Helpers/mosslet journal
```

For a shorter command, installation instructions and curl examples, see the [CLI and HTTP API reference](docs/interfaces.md). The optional HTTP server uses Python 3.9+ and listens on a per-user Unix socket. See the [development guide](docs/development.md) for the save model and tests, or the [v1.0 benchmark](Benchmarks/README.md) for measurements with the house visible and hidden.
