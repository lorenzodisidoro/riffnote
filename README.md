# Riffnote

A shared SwiftUI app for studying music by ear on macOS, iPhone, and iPad, with waveform playback, loops, markers, speed controls, EQ, and spectrum analysis.

<p align="center">
  <a href="https://github.com/lorenzodisidoro/riffnote/raw/refs/heads/main/dist/Riffnote-Installer.pkg">
    <img src="https://img.shields.io/badge/Download-macOS%20Installer-blue?logo=apple" alt="Download the macOS installer">
  </a>
  <a href="https://github.com/lorenzodisidoro/riffnote/releases/latest/download/Riffnote-iOS.ipa">
    <img src="https://img.shields.io/badge/Download-iOS%20Build-black?logo=apple" alt="Download the iOS build">
  </a>
</p>

## Features

- Open audio files, seek on the waveform, and drag files into the app.
- Create, select, and rename loops; add and rename markers.
- Adjust playback speed and use track repeat.
- Automatically increase or decrease speed after a configurable number of loop or full-track repetitions, with adjustable step and speed limits. Auto Speed settings are saved per audio file.
- Shape bass, midrange, and treble with EQ; inspect the spectrum and piano keyboard.

On iPhone, the compact layout uses touch controls and tabs for loops and markers. Audio files are opened through the Files picker. iOS playback uses the system audio session, can continue in the background, and pauses when an audio interruption begins.

## Run and build

Requires macOS 14 or later, iOS 17 or later, and Xcode with Swift 6.

```sh
swift build
swift run
```

Use `swift build` to compile the app and `swift run` to compile and launch it.

To build the iPhone and iPad app for the simulator:

```sh
xcodebuild -project Riffnote.xcodeproj -scheme Riffnote-iOS \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO build
```

Open `Riffnote.xcodeproj` in Xcode to run on a simulator or device. A physical device build requires selecting a development team in Signing & Capabilities. The iOS app imports audio files available through Files; DRM-protected streaming tracks are not supported.

## iOS downloads

Tagged GitHub releases can include a signed `Riffnote-iOS.ipa` for installing on registered iPhones and iPads. GitHub Actions needs these repository secrets to sign it: `IOS_CERTIFICATE_BASE64` (Apple Development certificate exported as a base64-encoded `.p12`), `IOS_CERTIFICATE_PASSWORD`, `IOS_PROVISIONING_PROFILE_BASE64` (development profile for `com.riffnote.app` that includes the devices), and `IOS_TEAM_ID`. Add the device UDIDs to the profile before creating the release. A personal Apple Account can be used for development testing; its profiles are for the devices included in that profile and can expire.

After configuring the secrets, push a tag named `ios-v*` (for example `ios-v1.0.0`) to build the IPA and publish it as a GitHub Release asset. The iOS download button above always points to the latest release asset.

Run the automated unit tests with:

```sh
swift test
```

To build the installer:

```sh
bash scripts/build_installer.sh
```

The installer is saved to `dist/Riffnote-Installer.pkg`. It contains a universal build for Apple silicon and Intel. The package is not signed with an Apple Developer ID, so macOS may ask you to confirm opening it.
