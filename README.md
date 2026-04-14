# AudioSwiftProbe

AudioSwiftProbe is a small native iOS utility for probing what a device microphone path and AAC-LC encoder actually support on real hardware.

I made it because I wanted to see which microphone settings, sample rates, and AAC bit rates the actual hardware supported in practice, and that is exactly what this app lets you inspect for your own device too.

## What And Who It's Useful For

- It requests microphone permission and probes a set of preferred input/session sample rates.
- It logs the actual active `AVAudioSession` sample rate and input node format chosen by iOS.
- It probes AAC-LC converter support for output sample rates and bit rates.
- It lets you copy the full log from the app UI.
- It is useful for debugging recording pipelines, validating assumptions before building audio features, and checking what an iPhone or iPad actually supports instead of relying on guesses.

## Prerequisites

- macOS with Xcode 16.3 or later
- iOS 17.0 SDK or later
- A physical iPhone or iPad with a working microphone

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
3. Choose a connected physical device.
4. Build and run with `Product > Run`.

## Usage

1. Launch the app on a physical iPhone or iPad.
2. Tap `Run Probe`.
3. Grant microphone permission when prompted.
4. Wait for the log to finish printing device info, observed session rates, and AAC-LC probe results.
5. Tap `Copy Log` to copy the output for analysis or bug reports.

This app should be run on real hardware, not the Simulator. The Simulator does not provide the real microphone and device audio behavior this probe is meant to inspect.

## Testing

- Package tests live in `AudioSwiftProbePackage/Tests/AudioSwiftProbeFeatureTests/`
- UI tests live in `AudioSwiftProbeUITests/`
- The workspace test plan is `AudioSwiftProbe/AudioSwiftProbe.xctestplan`

## Contact

- To get in touch, email me at `sukesshvelusamy@gmail.com`

## Acknowledgments

- Thanks to Cameron Cooke for building [XcodeBuildMCP](https://github.com/cameroncooke/XcodeBuildMCP), which makes it much easier to scaffold and develop apps like this.
