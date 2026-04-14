import SwiftUI
import AVFAudio
import AudioToolbox

#if canImport(UIKit)
import UIKit
#endif

public struct ContentView: View {
    @StateObject private var model = AudioProbeModel()

    public var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    Button(model.isRunning ? "Running..." : "Run Probe") {
                        Task {
                            await model.runProbe()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(model.isRunning)

                    Button("Copy Log") {
                        #if canImport(UIKit)
                        UIPasteboard.general.string = model.log
                        #endif
                    }
                    .buttonStyle(.bordered)
                }

                TextEditor(text: $model.log)
                    .font(.system(.footnote, design: .monospaced))
                    .padding(8)
                    .border(Color.secondary.opacity(0.3))
            }
            .padding()
            .navigationTitle("iPhone Audio Probe")
        }
    }
    
    public init() {}
}

@MainActor
final class AudioProbeModel: ObservableObject {
    @Published var log: String = """
    Tap "Run Probe".

    This will:
    1) try several preferred microphone/session sample rates
    2) print the actual rate iOS chose after activation
    3) query AAC-LC for applicable output sample rates and bit rates
    """
    @Published var isRunning = false

    // Rates to ask the session for.
    private let requestedMicRates: [Double] = [
        8_000, 11_025, 12_000, 16_000,
        22_050, 24_000, 32_000, 44_100, 48_000
    ]

    // Standard AAC-family rates worth brute-force testing as output rates.
    private let candidateAACOutputRates: [Double] = [
        8_000, 11_025, 12_000, 16_000,
        22_050, 24_000, 32_000, 44_100, 48_000
    ]

    func runProbe() async {
        guard !isRunning else { return }
        isRunning = true
        defer { isRunning = false }

        log = ""
        append("=== Device ===")
        #if canImport(UIKit)
        append("\(UIDevice.current.model) | iOS \(UIDevice.current.systemVersion)")
        #else
        append("(Device info not available)")
        #endif
        append("")

        let session = AVAudioSession.sharedInstance()

        let granted = await requestRecordPermission(session: session)
        guard granted else {
            append("Microphone permission denied.")
            return
        }

        append("=== Microphone / session sample-rate probe ===")
        append("Trying preferred rates: \(requestedMicRates.map { String(Int($0)) }.joined(separator: ", ")) Hz")
        append("")

        var observedActualRates = Set<Int>()

        for requested in requestedMicRates {
            do {
                try? session.setActive(false)

                try session.setCategory(.playAndRecord, mode: .measurement, options: [])
                try session.setPreferredSampleRate(requested)
                try session.setPreferredIOBufferDuration(0.02)
                try session.setActive(true)

                // Prefer the built-in mic if available.
                if let builtInMic = session.availableInputs?.first(where: { $0.portType == .builtInMic }) {
                    try? session.setPreferredInput(builtInMic)
                    try? await Task.sleep(nanoseconds: 150_000_000)
                }

                let engine = AVAudioEngine()
                let inputNodeFormat = engine.inputNode.outputFormat(forBus: 0)

                let sessionRate = Int(session.sampleRate.rounded())
                let inputNodeRate = Int(inputNodeFormat.sampleRate.rounded())
                observedActualRates.insert(sessionRate)
                observedActualRates.insert(inputNodeRate)

                let routeInputs = session.currentRoute.inputs
                    .map { "\($0.portName) [\($0.portType.rawValue)]" }
                    .joined(separator: ", ")

                append("Requested \(Int(requested)) Hz")
                append("  session.sampleRate      = \(sessionRate) Hz")
                append("  inputNode.outputFormat  = \(inputNodeRate) Hz")
                append("  route input             = \(routeInputs.isEmpty ? "(none)" : routeInputs)")
                append("")

                engine.stop()
                try? session.setActive(false)
            } catch {
                append("Requested \(Int(requested)) Hz")
                append("  ERROR: \(error.localizedDescription)")
                append("")
            }
        }

        let actualRates = observedActualRates.sorted()
        append("Observed actual rates: \(actualRates.map(String.init).joined(separator: ", ")) Hz")
        append("")

        append("=== AAC-LC encoder probe (mono PCM input) ===")
        append("For each observed actual input rate, this asks AAC-LC:")
        append("- what output sample rates appear applicable")
        append("- what bit rates appear applicable for each output sample rate")
        append("")

        for inputRateInt in actualRates {
            probeAACLCForInputRate(Double(inputRateInt))
        }

        try? session.setActive(false)
        append("=== Done ===")
    }

    private func probeAACLCForInputRate(_ inputRate: Double) {
        guard let pcmInput = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: inputRate,
            channels: 1,
            interleaved: false
        ) else {
            append("PCM \(Int(inputRate)) Hz -> could not create PCM input format")
            append("")
            return
        }

        // Seed converter to ask Apple for applicable AAC output sample rates.
        let seedRate = candidateAACOutputRates.contains(inputRate) ? inputRate : 48_000

        guard
            let seedAAC = makeAACFormat(sampleRate: seedRate, channels: 1),
            let seedConverter = AVAudioConverter(from: pcmInput, to: seedAAC)
        else {
            append("PCM \(Int(inputRate)) Hz -> could not create baseline AAC-LC converter")
            append("")
            return
        }

        let apiReportedRates = (seedConverter.applicableEncodeSampleRates ?? [])
            .map { Int($0.doubleValue.rounded()) }

        // Also brute-force the common AAC output rates by trying to create converters.
        let bruteForceRates = candidateAACOutputRates.compactMap { outputRate -> Int? in
            guard
                let aac = makeAACFormat(sampleRate: outputRate, channels: 1),
                AVAudioConverter(from: pcmInput, to: aac) != nil
            else {
                return nil
            }
            return Int(outputRate.rounded())
        }

        let outputRates = Array(Set(apiReportedRates + bruteForceRates)).sorted()

        append("PCM input \(Int(inputRate)) Hz")
        if outputRates.isEmpty {
            append("  No AAC-LC output sample rates reported/found.")
            append("")
            return
        }

        append("  AAC-LC output sample rates: \(outputRates.map { "\($0)" }.joined(separator: ", ")) Hz")

        for outputRateInt in outputRates {
            let outputRate = Double(outputRateInt)

            guard
                let aacOutput = makeAACFormat(sampleRate: outputRate, channels: 1),
                let converter = AVAudioConverter(from: pcmInput, to: aacOutput)
            else {
                append("    \(outputRateInt) Hz -> converter init FAILED")
                continue
            }

            let applicableBitRates = (converter.applicableEncodeBitRates ?? [])
                .map { Int($0.doubleValue.rounded()) }
            let availableBitRates = (converter.availableEncodeBitRates ?? [])
                .map { Int($0.doubleValue.rounded()) }

            let uniqueApplicable = Array(Set(applicableBitRates)).sorted()
            let uniqueAvailable = Array(Set(availableBitRates)).sorted()

            append("    \(outputRateInt) Hz -> applicable bitrates:")
            append("      \(formatBitRates(uniqueApplicable))")

            if uniqueAvailable != uniqueApplicable && !uniqueAvailable.isEmpty {
                append("      all codec bitrates:")
                append("      \(formatBitRates(uniqueAvailable))")
            }
        }

        append("")
    }

    private func makeAACFormat(sampleRate: Double, channels: AVAudioChannelCount) -> AVAudioFormat? {
        let settings: [String: Any] = [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
            AVSampleRateKey: sampleRate,
            AVNumberOfChannelsKey: Int(channels),
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]
        return AVAudioFormat(settings: settings)
    }

    private func requestRecordPermission(session: AVAudioSession) async -> Bool {
        await withCheckedContinuation { continuation in
            session.requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
    }

    private func formatBitRates(_ values: [Int]) -> String {
        if values.isEmpty { return "(none reported)" }
        return values.map { "\($0) bps" }.joined(separator: ", ")
    }

    private func append(_ line: String) {
        log += line + "\n"
        print(line)
    }
}
