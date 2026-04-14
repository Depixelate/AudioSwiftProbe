# AudioSwiftProbe

AudioSwiftProbe is a small native iOS utility for probing how a device audio session and Apple's AAC-LC encoder behave at runtime. It exists to answer practical questions like "what microphone sample rate does iOS actually pick on this device?" and "which AAC output sample rates and bit rates are exposed for that input rate?"

This is useful for anyone debugging recording pipelines, validating assumptions before building audio features, or comparing simulator and device behavior across iPhone and iPad hardware.

## What It Does

- Requests microphone permission
- Tries a set of preferred input/session sample rates
- Logs the actual active `AVAudioSession` sample rate and input node format
- Probes AAC-LC converter support for output sample rates and bit rates
- Lets you copy the full log from the app UI

## Prerequisites

- macOS with Xcode 16.3 or later
- iOS 17.0 SDK or later
- An iOS simulator or physical iPhone/iPad
- A microphone-enabled device if you want real hardware results

## Project Structure

```text
AudioSwiftProbe/
├── AudioSwiftProbe.xcworkspace/
├── AudioSwiftProbe.xcodeproj/
├── AudioSwiftProbe/
├── AudioSwiftProbePackage/
│   ├── Sources/AudioSwiftProbeFeature/
│   └── Tests/AudioSwiftProbeFeatureTests/
├── AudioSwiftProbeUITests/
└── Config/
```

- `AudioSwiftProbe/` is the thin app shell.
- `AudioSwiftProbePackage/` contains the feature code and tests.
- `Config/` contains shared Xcode configuration and entitlements.

## Build / Install

1. Open `AudioSwiftProbe.xcworkspace` in Xcode.
2. Select the `AudioSwiftProbe` scheme.
3. Choose an iOS simulator or connected device.
4. Build and run with `Product > Run`.

If you prefer command-line style tooling, the project is also set up for XcodeBuildMCP-driven simulator builds and tests.

## Usage

1. Launch the app on a simulator or device.
2. Tap `Run Probe`.
3. Grant microphone permission when prompted.
4. Wait for the log to finish printing device info, observed session rates, and AAC-LC probe results.
5. Tap `Copy Log` to copy the output for analysis or bug reports.

For the most meaningful results, run on real hardware. Simulator behavior can differ from physical audio hardware routing and codec availability.

## Testing

- Package tests live in `AudioSwiftProbePackage/Tests/AudioSwiftProbeFeatureTests/`
- UI tests live in `AudioSwiftProbeUITests/`
- The workspace test plan is `AudioSwiftProbe/AudioSwiftProbe.xctestplan`

## Configuration Notes

- `Config/Shared.xcconfig` defines shared bundle metadata and deployment settings.
- `Config/AudioSwiftProbe.entitlements` is the app entitlements file used for code signing and future capability additions.
- `.cursor/` is intentionally ignored in git because it contains editor-local AI rule files.

## Maintainer

Maintained by Depixelate.

For questions, issues, or suggested improvements, use the repository issue tracker:
[https://github.com/Depixelate/AudioSwiftProbe](https://github.com/Depixelate/AudioSwiftProbe)

## Acknowledgments

- Apple `AVFAudio` and `AudioToolbox` frameworks
- SwiftUI and Swift Package Manager
- [XcodeBuildMCP](https://github.com/cameroncooke/XcodeBuildMCP) for the initial project scaffolding workflow
