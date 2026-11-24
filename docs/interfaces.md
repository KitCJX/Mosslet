# CLI and HTTP API

[หน้าหลักภาษาไทย](../README.md) · [English overview](../README.en.md) · [Development guide](development.md)

The desktop window, shell commands and HTTP requests all act on the same local pet. Use the CLI for individual actions and scripts. Start the HTTP server when another program needs a request/response interface.

## Install the shell command

After building the app, the executable is available at `./build/Mosslet.app/Contents/Helpers/mosslet`. For a first installation, the following commands keep the app and CLI outside your checkout and add the command to the current shell.

```sh
mkdir -p "$HOME/Applications" "$HOME/.local/bin"
ditto build/Mosslet.app "$HOME/Applications/Mosslet.app"
ln -s "$HOME/Applications/Mosslet.app/Contents/Helpers/mosslet" "$HOME/.local/bin/mosslet"
export PATH="$HOME/.local/bin:$PATH"
mosslet status
```

If your shell does not already include `~/.local/bin`, put the `export PATH` line in `~/.zshrc` for future Terminal windows. If you moved the app to `/Applications`, use that location as the symlink target. A checkout can also run the CLI directly with `swift run mossletctl status`.

## Commands

| Command | Effect |
|---|---|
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

Add `--json` to a game command for structured output. Successful actions return the updated status on stdout. Failures return an error on stderr. Exit codes are 0 for success, 2 for a usage error, 3 for a rejected game action, 4 for a busy save and 1 for other errors.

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

This example represents a one-hour-old pet after it has eaten a leaf and played once. Dates use ISO 8601. Needs are percentages from 0 to 100. `habitatSeconds` and `meals` record the growth period up to adulthood.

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

Stages are `egg`, `baby`, `young` and `adult`. The optional `pet.form` appears once the adult form is known. Adults omit `nextStageAt`. In the journal, entries for undiscovered forms omit `name`. Form names and some messages are Thai. Use the structured keys and error codes in integrations.

### Errors

Feeding an egg, for example, returns HTTP 409 with this body.

```json
{"error":{"code":"stillAnEgg","message":"ไข่ยังไม่ฟัก ให้อาหารได้เมื่อเข้าสู่วัยเด็ก"}}
```

| HTTP status | Meaning |
|---|---|
| 400 | Invalid JSON, fields, argument value, or request framing |
| 404 / 405 | Unknown route / GET or POST used on the wrong route |
| 409 | A game rule rejected the action, such as `stillAnEgg`, `notAdult` or `unknownMate` |
| 413 / 415 | Body exceeds 4,096 bytes / nonempty body has the wrong content type |
| 500 / 503 | Save or backend failure / save busy or backend unavailable |

If curl cannot connect, check that `mosslet serve` is running and that `mosslet socket` prints the same path in both shells. If a partner ID is stale, read `/v1/mates` again before pairing. Each successful POST applies one action, so a repeated play or meal counts again.
