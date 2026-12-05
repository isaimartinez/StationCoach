# Architecture

StationCoach is one product with three pieces:

| Piece | Path | Job |
| --- | --- | --- |
| Coaching engine | `core/` | Decides what the clock does. No UI, no network. |
| iOS app | `ios/` | SwiftUI shell. Ships through TestFlight. |
| API | `server/` | Serves the same routine catalog and stores finished sessions. |

The routine list lives in one file, `shared/routines.json`. The app bundles that file so a phone works with no server. The API reads the same file. The engine is the source of truth for how long a routine lasts, including the rule that rest after the final station is not coached.

```mermaid
flowchart LR
  phone[iPhone app]
  engine[StationCoachCore]
  catalog[shared/routines.json]
  api[API]
  phone --> engine
  phone --> catalog
  phone -->|optional sync| api
  api --> catalog
```

The phone owns the clock. A dropped network must not stop a station. When a session finishes, the app writes it to the on-device logbook first, then posts it if a server URL is set.

## Why one repository

This repository is the catalog entry for StationCoach. A second repository would split the API contract from the only client that uses it, and it would give the catalog two pages for one product.

The app and the API still build separately:

- Linux CI runs `swift test` in `core/` and the API tests in `server/`.
- macOS CI compiles the iOS scheme.
- TestFlight archives only the iOS app.

A second repository would be the right call if the API served several apps, or if the server had to stay private while the app stayed public. Neither is true here.

## Clock rules

`SessionEngine` counts one second at a time.

- Paused seconds are not added to `elapsedSeconds`.
- Rest runs between stations, including between the last station of a round and the first station of the next round.
- Rest on the final station of the final round is skipped.
- Skip jumps to the next phase and does not add time.
- End stops where you are. Stations that were not finished stay unfinished.

Those rules are covered by `core/Tests/StationCoachCoreTests`.
