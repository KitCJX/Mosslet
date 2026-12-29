# CLI and HTTP API

[Mosslet](../README.md) · [How to play](playing.md) · [Development](development.md) · [ภาษาไทย](../README.th.md)

The desktop window, shell commands and HTTP requests all act on the same local pet. Use the CLI for individual actions and scripts. Start with `mosslet world today` to see your chapter, then `mosslet do parcel` to collect today’s parcel. Start the HTTP server when another program needs a request/response interface.

## Install the shell command

[Install Mosslet](../README.md#install-on-mac) in Applications and open it once. The download includes the CLI. You can run `/Applications/Mosslet.app/Contents/Helpers/mosslet status` directly without Xcode or Python. Only the optional HTTP server needs Python 3.9+.

For a shorter command, create a symlink once. If `ln` reports that the file exists, check the current link with `ls -l "$HOME/.local/bin/mosslet"`.

```sh
mkdir -p "$HOME/.local/bin"
ln -s /Applications/Mosslet.app/Contents/Helpers/mosslet "$HOME/.local/bin/mosslet"
export PATH="$HOME/.local/bin:$PATH"
mosslet status
```

If your shell does not already include `~/.local/bin`, put the `export PATH` line in `~/.zshrc` for future Terminal windows. If you installed in your personal Applications folder, use `"$HOME/Applications/Mosslet.app/Contents/Helpers/mosslet"` as the link target. After a source build, use `./build/Mosslet.app/Contents/Helpers/mosslet` from the checkout.

## Display language

The CLI and API default to English independently of the desktop language. Use `MOSSLET_LANGUAGE=th mosslet status` for a Thai report or `MOSSLET_LANGUAGE=th mosslet serve` for Thai game names and messages in HTTP responses. Commands, JSON keys, enum values such as `adult` and `water`, and error codes stay the same. HTTP protocol errors are in English.

## Commands

| Command | Effect |
|---|---|
| `mosslet world [section]` | Inspect [Explore activities](#explore-from-scripts), inventory and choices. |
| `mosslet world festivals` | See today’s clues, dates and [outfit choices](#festival-outfits). |
| `mosslet do <action>` | Take one Explore turn. |
| `mosslet status` | Show the current generation, stage, habitat and needs. The first read of a new save creates an egg. |
| `mosslet feed berry` or `mosslet feed leaf` | Feed the current pet after it hatches. |
| `mosslet play` | Restore happiness and record a play session. |
| `mosslet clean` | Restore cleanliness and record a cleaning. |
| `mosslet move meadow`, `water` or `sky` | Move the pet to the selected habitat. |
| `mosslet journal` | Read the six discovery hints and each generation’s care record. |
| `mosslet family` | Show the current pet and earlier pairings. |
| `mosslet mates` | List the adult pet’s two available partners, their traits and their UUIDs. |
| `mosslet breed <mate-id>` | Immediately start a new generation with that partner and archive the parents. Replace the placeholder with a UUID from `mates`. |
| `mosslet help` | Print the command reference. |
| `mosslet serve` / `mosslet socket` | Start the local HTTP server / print its socket path. |

Add `--json` to a game command for structured output. Successful actions return updated state on stdout. Failures return an error on stderr. Exit codes are 0 for success, 2 for a usage error, 3 for a rejected game action, 4 for a busy save and 1 for other errors.

## Make an HTTP request

Run `mosslet serve` in one terminal. It uses Python 3.9+ and creates `api.sock` with permission mode `0600` in the active save directory. In a second terminal, read the status and move the pet to the water habitat.

```sh
curl --unix-socket "$(mosslet socket)" http://localhost/v1/status
curl --unix-socket "$(mosslet socket)" --json '{"habitat":"water"}' http://localhost/v1/move
```

The socket carries the HTTP connection. The server listens only on that socket. Ctrl-C stops it, and the app and CLI can continue to play. To try this against a separate egg, set the **same absolute directory** in both terminals before starting the server or making a request, for example `export MOSSLET_SAVE_DIRECTORY="$HOME/.mosslet-demo"`.

### Routes

| Method and path | Request | Successful response |
|---|---|---|
| `GET /v1/world` | — | All eleven Explore sections, options, events and progress |
| `POST /v1/do` | `{"action":"plant"}` | Updated world snapshot |
| `GET /v1/status` | — | Current status |
| `GET /v1/journal` | — | `species` with discovery hints and `records` in generation order |
| `GET /v1/family` | — | `current` pet record and `generations` containing `parent`, `mate`, `childID` and `pairedAt` |
| `GET /v1/mates` | — | Array of partners with `id`, `name`, `habitat` and `genes`. Returns `[]` before adulthood. |
| `POST /v1/feed` | `{"food":"berry"}` or `{"food":"leaf"}` | Updated status |
| `POST /v1/play` | `{}` or empty body | Updated status |
| `POST /v1/clean` | `{}` or empty body | Updated status |
| `POST /v1/move` | `{"habitat":"meadow"}`, `water` or `sky` as the habitat value | Updated status |
| `POST /v1/breed` | `{"mate":"<UUID from /v1/mates>"}` | Status of the new egg |

Use `Content-Type: application/json` with a nonempty POST body. Send only the fields listed for that route. The maximum request body is 4,096 bytes.

### Example status

This abbreviated example omits the new `pet.story` field and represents a one-hour-old pet after it has eaten a leaf and played once. Dates use ISO 8601. Needs are percentages from 0 to 100. `habitatSeconds` and `meals` record the growth period up to adulthood.

```json
{
  "pet": {
    "id": "00000000-0000-4000-8000-000000000001",
    "generation": 1,
    "bornAt": "2026-11-24T02:00:00Z",
    "stage": "baby",
    "habitat": "meadow",
    "genes": { "color": "moss", "eyes": "round" },
    "habitatSeconds": { "meadow": 3600, "water": 0, "sky": 0 },
    "meals": { "berry": 0, "leaf": 1 },
    "plays": 1,
    "cleans": 0
  },
  "fullness": 100,
  "happiness": 100,
  "cleanliness": 97,
  "sleeping": false,
  "nextStageAt": "2026-11-25T02:00:00Z"
}
```

Stages are `egg`, `baby`, `young` and `adult`. The optional `pet.form` appears once the adult form is known. Adults omit `nextStageAt`. In the journal, entries for undiscovered forms omit `name`. Form names and game messages follow the selected language. Use the structured keys and error codes in integrations.

### Errors

Feeding an egg, for example, returns HTTP 409 with this body.

```json
{"error":{"code":"stillAnEgg","message":"Wait for the egg to hatch before feeding your pet."}}
```

| HTTP status | Meaning |
|---|---|
| 400 | Invalid JSON, fields, argument value, or request framing |
| 404 / 405 | Unknown route / GET or POST used on the wrong route |
| 409 | A game rule rejected the action, such as `stillAnEgg`, `notAdult` or `unknownMate` |
| 413 / 415 | Body exceeds 4,096 bytes / nonempty body has the wrong content type |
| 500 / 503 | Save or backend failure / save busy or backend unavailable |

If curl cannot connect, check that `mosslet serve` is running and that `mosslet socket` prints the same path in both shells. If a partner ID is stale, read `/v1/mates` again before pairing. Each successful POST applies one action, so a repeated play or meal counts again.

## Explore from scripts

Every activity uses one of two endpoints. `GET /v1/world` and `mosslet world --json` give a snapshot. `POST /v1/do` accepts exactly one string field named `action`. `mosslet do <action> --json` returns the same full snapshot after the turn. In text mode, `do` focuses on the relevant section. You can request a single section with `mosslet world games` or `mosslet world games --json`. The existing care and family routes continue to work.

After hatching, start a fresh fishing round across both interfaces with `mosslet serve` running in another terminal.

```sh
mosslet world games
mosslet do fish
mosslet do reel
curl --unix-socket "$(mosslet socket)" --json '{"action":"slack"}' http://localhost/v1/do
mosslet do reel
mosslet do slack
mosslet do reel
mosslet world today
```

After the third pull, check for `reward` in Today. On a new game, use `mosslet do reward` to collect ten coins and a seed.

The full response contains `activities[]`. Each activity has a stable `id`, display `title` and `description`, plus a current list of `options[]`. Each option has `id`, `title`, `detail`, and `cost`. An optional `locked` string explains why the action cannot be taken. A missing or locked move yields HTTP 409 with code `unavailable`. Refresh the snapshot after each turn. Two clients may compete for the same harvest. The backend checks eligibility and charges inside the save lock.

```sh
mosslet world --json | python3 -c '
import json, sys
for page in json.load(sys.stdin)["activities"]:
    for choice in page["options"]:
        if "locked" not in choice:
            print(page["id"], choice["id"], choice["title"])
'
```

| Section | Example action IDs |
|---|---|
| `today` | `parcel`, `reward`, `challenge`, `dawn`, `favor`, `comfort`, `festival` |
| `games` | `fish` → `reel` or `slack`, `dig` → `dig1`…`dig9`, `train` → `hide` → `note1`…`note3`, `jam` → `stir`, `stoke` or `cool`. `quit-round` ends a round. |
| `garden` | `forage`, `plant`, `plant-moon`, `water`, `harvest` |
| `kitchen` | `cook-pie`, `cook-soup`, `cook-tonic`, `eat-fruit`, `eat-moonfruit`, `eat-jam`, `eat-pie`, `eat-soup` |
| `market` | `buy-lamp`, `buy-wood`, `sell-fish` and other options based on stock |
| `workshop` | `craft-boat`, `craft-lens`, `craft-fuel`, `craft-bench`, `craft-mill`, `place-lamp`, `store` |
| `trips` | `go-grove`, `go-reef`, `go-peak`, `go-moon`, `detour`, `return` |
| `friends` | `greet`, `gift`, `invite-pip`, `nest`, `hatch`, `call-puff`, `rest-pal` |
| `clinic` | `scan` → `heal1`…`heal9` |
| `festivals` | `wear-songkran`, `wear-new-year` and other unlocked outfits, `wear-auto` to restore calendar changes |
| `atlas` | Read the forecast, collection, adult bonuses and recent events |

For a client that draws its own UI, use `inventory`, `coins`, `owned`, `friends`, `skills`, `mark`, `affinity`, `path`, `totals` and `chapter` (number completed). `plot`, `trip` and `nest` have ISO 8601 `ready` dates while active. `game` identifies a round. `progress` contains the moves so far. Fishing uses `tension` and the indexed pull strengths in `pattern`. Echo hides `pattern` after `hide`. Jam reports the target in `pattern[0]` and current heat in `tension`. A treasure dig adds one Manhattan distance to `clues` per move. After a scan, `cells` contains nine entries in row order with one affected cell marked `1`. Empty optional fields may be absent. The latest twelve `log` entries retain the language of the action that created them.

`hatch` refers to a companion. Only `breed <mate-id>` changes the family generation. See [the player guide](playing.md) for chapter goals and [the field guide](adventures.md) for rewards, cooldowns and progression.

## Festival outfits

Run `mosslet world festivals` for current clues, unlocks and dates. Use `mosslet world --json` or `GET /v1/world` for the complete report. The top-level `festivals` object uses stable event IDs in both languages.

| Key | Meaning |
|---|---|
| `active` | Occasions today in display order. The first supplies the scene. |
| `found` | Active clues already solved for this occurrence. |
| `unlocked` | Outfits the family has collected across generations. |
| `pinned` | Optional outfit chosen by the player. |
| `outfit` | Current visible outfit. Omitted if there’s no pin or celebration. |

For example, after solving the Songkran clue and choosing its outfit, a family with just that one discovery sees the following in `world` during Songkran.

```json
{
  "festivals": {
    "active": ["songkran"],
    "found": ["songkran"],
    "unlocked": ["songkran"],
    "pinned": "songkran",
    "outfit": "songkran"
  }
}
```

After the event, `active` and `found` become empty until the next occasion. The family keeps `unlocked`. An outfit you pin stays on until you change it or run `mosslet do wear-auto`.

Use the ordinary `move`, `feed`, `play` and `clean` actions to solve clues after hatching. Read the world again after care. The existing `festival` action enters the seasonal pie contest, which has its own rewards.

Once the family has collected the Songkran outfit, run `mosslet do wear-songkran` or send `{"action":"wear-songkran"}` to `POST /v1/do`. Inspect `activities` for the enabled choices. `wear-auto` appears when an outfit is pinned. A locked choice returns `unavailable` and leaves the save alone. The [preview](festivals.md#see-a-celebration-today) is a desktop view. No command changes the date.
