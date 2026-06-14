//
//  MicrophoneMonitor.swift
//  boringNotch (Auren fork)
//
//  Requires entitlement: com.apple.security.device.audio-input
//  and Info.plist key: NSMicrophoneUsageDescription
//

import AVFoundation
import Combine

final class MicrophoneMonitor: ObservableObject {
    static let shared = MicrophoneMonitor()

    /// Normalised RMS amplitude from the microphone (0.0 – 1.0).
    @Published private(set) var amplitude: Float = 0.0

    private let audioEngine = AVAudioEngine()
    private var isRunning = false

    private init() {}

    // MARK: - Public API (called by AurenManager)

    func start() {
        guard !isRunning else { return }

        let inputNode = audioEngine.inputNode
        let format = inputNode.outputFormat(forBus: 0)

        // Guard against zero-channel format (no mic available)
        guard format.channelCount > 0 else {
            print("MicrophoneMonitor: no input channels available")
            return
        }

        inputNode.installTap(onBus: 0, bufferSize: 256, format: format) { [weak self] buffer, _ in
            guard let channelData = buffer.floatChannelData?[0] else { return }
            let frameLength = Int(buffer.frameLength)
            guard frameLength > 0 else { return }

            // Root-mean-square amplitude
            var sum: Float = 0
            for i in 0 ..< frameLength {
                sum += channelData[i] * channelData[i]
            }
            let rms = sqrt(sum / Float(frameLength))

            // Scale and clamp: raw RMS is typically very small (< 0.05 for speech)
            let scaled = min(rms * 12.0, 1.0)

            DispatchQueue.main.async {
                self?.amplitude = scaled
            }
        }

        do {
            try audioEngine.start()
            isRunning = true
        } catch {
            print("MicrophoneMonitor: failed to start audio engine — \(error)")
        }
    }

    func stop() {
        guard isRunning else { return }
        audioEngine.inputNode.removeTap(onBus: 0)
        audioEngine.stop()
        isRunning = false
        DispatchQueue.main.async { self.amplitude = 0.0 }
    }

    deinit { stop() }
}
