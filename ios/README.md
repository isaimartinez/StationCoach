# iOS app

Open `StationCoach.xcodeproj` in Xcode 16 or newer. The app target links the local Swift package at `../core` and copies `../shared/routines.json` into the bundle.

Signing is Automatic. Pick your team in Xcode. The team id is not stored in the project.

The scheme `StationCoach` is shared. CI compiles it with `CODE_SIGNING_ALLOWED=NO`. A TestFlight upload is described in [../docs/testflight.md](../docs/testflight.md).

The phone is portrait only, iOS 17 and later. The interface is dark.
