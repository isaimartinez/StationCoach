# TestFlight

TestFlight needs an Apple Developer Program membership. This repository is set up so the first build is an archive of the `StationCoach` scheme. The coaching engine is already tested without a phone. TestFlight is how you run the SwiftUI app on a real device.

Bundle identifier: `dev.isaimartinez.StationCoach`  
Version: `1.0.0` (`1`)  
Minimum system: iOS 17, iPhone, portrait.

Change the bundle identifier in `ios/StationCoach.xcodeproj/project.pbxproj` (`PRODUCT_BUNDLE_IDENTIFIER`) before you create the App Store Connect record, if you want a different id. The id and the App Store Connect app must match.

## 1. App Store Connect

1. Sign in to [App Store Connect](https://appstoreconnect.apple.com).
2. Create an iOS app named StationCoach.
3. Set the bundle id to `dev.isaimartinez.StationCoach`.
4. Open TestFlight and create an internal group. Add yourself.

## 2. First build from Xcode

This is the shortest path to a build you can install.

1. Open `ios/StationCoach.xcodeproj` on a Mac with Xcode 16 or newer.
2. Select the StationCoach target, Signing & Capabilities, and choose your team. Signing in the project is Automatic. The team is not committed, because a team id is an account detail.
3. Set the run destination to Any iOS Device (arm64).
4. Product → Archive.
5. In the Organizer, Distribute App → App Store Connect → Upload.
6. When the build finishes processing, add it to the internal TestFlight group.

Internal testers can install from the TestFlight app. The first processing pass often takes a few minutes.

## 3. What to try on the phone

- Start Morning Reset. The clock should open on Hip openers at 0:40.
- Pause. The clock should hold.
- Skip. You should land on Rest, still paused if you skipped while paused.
- End the session. The logbook should show it with the server offline.
- In Settings, set `http://<your-mac-lan-ip>:8787`, start the API with `HOST=0.0.0.0 npm start --prefix server`, and finish another session. The summary should say it was sent to the server. `GET /v1/sessions` should list it.

Allow the local-network prompt. The app explains that prompt in `NSLocalNetworkUsageDescription`. Plain HTTP is allowed only for local networking, so a public server has to be HTTPS.

## 4. GitHub Actions upload

CI already compiles the iOS scheme with signing turned off, on a Mac runner. Uploading to TestFlight from Actions is separate, because the distribution certificate and the App Store Connect key must not be committed.

Run the **TestFlight** workflow by hand after these repository secrets exist:

| Secret | Contents |
| --- | --- |
| `APPLE_TEAM_ID` | Ten-character team id |
| `APP_STORE_CONNECT_API_KEY_ID` | Key id from App Store Connect → Users and Access → Integrations |
| `APP_STORE_CONNECT_ISSUER_ID` | Issuer id on that same page |
| `APP_STORE_CONNECT_API_KEY_P8_BASE64` | `base64` of the `AuthKey_XXXX.p8` file, one line |
| `IOS_DISTRIBUTION_CERTIFICATE_P12_BASE64` | `base64` of the Apple Distribution `.p12` |
| `IOS_DISTRIBUTION_CERTIFICATE_PASSWORD` | Password for that `.p12` |
| `IOS_PROVISIONING_PROFILE_BASE64` | `base64` of the App Store provisioning profile for this bundle id |

The workflow calls `scripts/upload-testflight.sh`. It imports the certificate into a temporary keychain, writes an export options plist with your team id, archives, and uploads with `xcrun altool`.

Xcode Cloud is the other reasonable path: connect this repository in App Store Connect, select the `StationCoach` scheme, and start an internal TestFlight workflow. You do not need the secrets above for that path.

## Version numbers

`MARKETING_VERSION` is the version testers see. `CURRENT_PROJECT_VERSION` is the build number. App Store Connect rejects a second upload with the same build number, so bump `CURRENT_PROJECT_VERSION` before every upload.
