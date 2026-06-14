//
//  VoiceActivityView.swift
//  boringNotch (Auren fork)
//
//  VoiceActivitySpectrum is intentionally parallel to the original AudioSpectrum
//  so the original music visualiser is left untouched.
//
//  Three modes:
//    .idle        — bars sit at minimum height, no animation
//    .micDriven   — setAmplitude(_:) drives bar heights from real RMS input
//    .pulse(interval:) — random-ish timer animation for thinking / working
//

import AppKit
import SwiftUI

// MARK: - NSView

final class VoiceActivitySpectrum: NSView {

    // MARK: Types

    enum BarMode {
        case idle
        case micDriven
        case pulse(interval: TimeInterval)
    }

    // MARK: Private state

    private var barLayers: [CAShapeLayer] = []
    private var currentScales: [CGFloat] = []
    private var pulseTimer: Timer?
    private var currentMode: BarMode = .idle

    private let barCount   = 4
    private let barWidth: CGFloat = 2
    private let spacing:  CGFloat = 2
    private let totalHeight: CGFloat = 14

    // MARK: Init

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        setupBars()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        wantsLayer = true
        setupBars()
    }

    // MARK: Setup

    private func setupBars() {
        let totalWidth = CGFloat(barCount) * (barWidth + spacing)
        frame.size = CGSize(width: totalWidth, height: totalHeight)

        for i in 0 ..< barCount {
            let xPos = CGFloat(i) * (barWidth + spacing)
            let bar = CAShapeLayer()
            bar.frame = CGRect(x: xPos, y: 0, width: barWidth, height: totalHeight)
            bar.anchorPoint = CGPoint(x: 0.5, y: 0.5)
            bar.position   = CGPoint(x: xPos + barWidth / 2, y: totalHeight / 2)
            bar.fillColor  = NSColor.white.cgColor
            bar.backgroundColor = NSColor.white.cgColor
            bar.masksToBounds   = true
            bar.allowsGroupOpacity = false

            let path = NSBezierPath(
                roundedRect: CGRect(x: 0, y: 0, width: barWidth, height: totalHeight),
                xRadius: barWidth / 2,
                yRadius: barWidth / 2
            )
            bar.path = path.cgPath
            bar.transform = CATransform3DMakeScale(1, 0.2, 1)

            barLayers.append(bar)
            currentScales.append(0.2)
            layer?.addSublayer(bar)
        }
    }

    // MARK: Public API

    func setMode(_ mode: BarMode) {
        stopTimer()
        currentMode = mode

        switch mode {
        case .idle:
            animateBars(to: Array(repeating: 0.2, count: barCount), duration: 0.4)

        case .micDriven:
            break   // driven by setAmplitude(_:) from SwiftUI updater

        case .pulse(let interval):
            startPulse(interval: interval)
        }
    }

    /// Feed normalized RMS amplitude (0.0–1.0) when mode == .micDriven.
    func setAmplitude(_ amplitude: Float) {
        guard case .micDriven = currentMode else { return }

        // Each bar gets a slight per-bar offset so they don't all move identically
        let offsets: [Float] = [-0.12, 0.18, -0.06, 0.14]
        let scales = offsets.map { offset -> CGFloat in
            CGFloat(min(max(amplitude + offset, 0.15), 1.0))
        }
        animateBars(to: scales, duration: 0.07)
    }

    // MARK: Pulse

    private func startPulse(interval: TimeInterval) {
        randomPulse()
        pulseTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            self?.randomPulse()
        }
    }

    private func randomPulse() {
        let scales = (0 ..< barCount).map { _ in CGFloat.random(in: 0.30 ... 0.85) }
        animateBars(to: scales, duration: 0.2)
    }

    private func stopTimer() {
        pulseTimer?.invalidate()
        pulseTimer = nil
    }

    // MARK: Core animation helper

    private func animateBars(to scales: [CGFloat], duration: CFTimeInterval) {
        for (i, bar) in barLayers.enumerated() {
            guard i < scales.count else { continue }
            let target = scales[i]
            let anim = CABasicAnimation(keyPath: "transform.scale.y")
            anim.fromValue = currentScales[i]
            anim.toValue   = target
            anim.duration  = duration
            anim.fillMode  = .forwards
            anim.isRemovedOnCompletion = false
            bar.add(anim, forKey: "scaleY_\(i)")
            currentScales[i] = target
        }
    }

    deinit { stopTimer() }
}

// MARK: - SwiftUI Wrapper

struct VoiceActivityView: NSViewRepresentable {
    @ObservedObject var aurenManager = AurenManager.shared
    @ObservedObject var mic          = MicrophoneMonitor.shared

    func makeNSView(context: Context) -> VoiceActivitySpectrum {
        VoiceActivitySpectrum()
    }

    func updateNSView(_ nsView: VoiceActivitySpectrum, context: Context) {
        let state = aurenManager.state

        switch state {
        case .idle:
            nsView.setMode(.idle)

        case .listening, .speaking:
            nsView.setMode(.micDriven)
            nsView.setAmplitude(mic.amplitude)

        case .thinking:
            nsView.setMode(.pulse(interval: state.pulseInterval))

        case .working:
            nsView.setMode(.pulse(interval: state.pulseInterval))
        }
    }
}

#Preview {
    VoiceActivityView()
        .frame(width: 20, height: 16)
        .padding()
        .background(Color.black)
}
