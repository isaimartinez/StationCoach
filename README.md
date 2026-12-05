# StationCoach

StationCoach is an iPhone coach for circuit training. You pick a routine, and the phone walks you through one station at a time: work, rest, next station, next round. Pause holds the clock. Skip moves you on. When you finish, the session is saved on the phone and, if you configured one, sent to a small API.

The app is meant to be installed through TestFlight. The coaching rules are a Swift package with tests, so they can be checked without a phone.

## One repository

This is the public catalog entry for the project. The iOS app, the coaching engine, and the API live here together.

A second repository would split the only client from the contract it calls, and it would make the catalog list one product twice. The pieces still build on their own: Linux runs the engine and the API, a Mac runner compiles the iOS scheme, and TestFlight archives only the app. The reasoning is written out in [docs/architecture.md](docs/architecture.md).

## Layout

```
core/          Swift package. The clock and the catalog rules.
ios/           SwiftUI app and the Xcode project.
server/        HTTP API.
shared/        routines.json, the only copy of the routines.
docs/          Architecture, API, and TestFlight.
```

## Language

Documentation, code comments, commit messages, and the words in the app are English. See [CONTRIBUTING.md](CONTRIBUTING.md).

## Run the tests

You need Swift 6.2 and Node.js 22.

```bash
make test
```

`make test-core` is `swift test` for the engine. `make test-server` is the API suite. CI runs both, and it also compiles the iOS app on a Mac with signing turned off.

## Run the API

```bash
cd server
npm install
npm start
```

The API listens on `http://127.0.0.1:8787`. It serves `shared/routines.json` and appends finished sessions to `server/data/sessions.json`. There is no login. Keep it on a machine you control. Routes, errors, and environment variables are in [docs/api.md](docs/api.md).

To reach the API from a phone on the same Wi-Fi:

```bash
HOST=0.0.0.0 npm start --prefix server
```

Then put `http://<that-computer-lan-ip>:8787` in the app's Settings screen.

## Run the iOS app

1. Open `ios/StationCoach.xcodeproj` in Xcode 16 or newer.
2. Select the StationCoach target and your development team under Signing & Capabilities.
3. Run on an iPhone simulator, or on a phone.

The app coaches from the routines bundled inside it, so it runs with the API stopped. Three routines ship in the catalog: Morning Reset, Strength Circuit, and Desk Break.

The logbook is on the phone. A banner appears when a configured server cannot be reached, and the built-in routines stay on screen.

## TestFlight

The upload steps, the App Store Connect record, and the optional GitHub Actions secrets are in [docs/testflight.md](docs/testflight.md). TestFlight requires an Apple Developer Program membership. The bundle id in the project is `dev.isaimartinez.StationCoach`.

## License

[MIT](LICENSE)
