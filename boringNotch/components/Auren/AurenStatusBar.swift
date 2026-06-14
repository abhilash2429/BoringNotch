//
//  AurenStatusBar.swift
//  boringNotch (Auren fork)
//
//  Drop-in replacement for ContentView's MusicLiveActivity() in the closed notch state.
//  Mirrors the same layout: left slot | notch gap | right slot.
//

import SwiftUI

struct AurenStatusBar: View {
    @EnvironmentObject var vm: BoringViewModel
    @ObservedObject var aurenManager = AurenManager.shared

    var body: some View {
        HStack(spacing: 0) {

            // LEFT SLOT — animated status text (replaces album art)
            statusTextView
                .frame(
                    width: max(0, vm.effectiveClosedNotchHeight - 4),
                    height: vm.effectiveClosedNotchHeight,
                    alignment: .center
                )

            // CENTRE — the notch physical gap (same opaque black bridge as music bar)
            Rectangle()
                .fill(Color.black)
                .frame(width: vm.closedNotchSize.width - 20)

            // RIGHT SLOT — voice activity waveform (replaces music spectrum)
            HStack {
                VoiceActivityView()
                    .frame(width: 16, height: 12)
            }
            .frame(
                width: max(0, vm.effectiveClosedNotchHeight - 12),
                height: max(0, vm.effectiveClosedNotchHeight - 12),
                alignment: .center
            )
        }
        .frame(height: vm.effectiveClosedNotchHeight, alignment: .center)
    }

    // MARK: Status text

    @ViewBuilder
    private var statusTextView: some View {
        let text = aurenManager.state.displayText

        ZStack {
            if !text.isEmpty {
                Text(text)
                    .font(.system(size: 9, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.9))
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .fixedSize()
                    .id("status_\(text)")
                    .transition(.asymmetric(
                        insertion: .opacity.combined(with: .offset(y: 4)),
                        removal:   .opacity.combined(with: .offset(y: -4))
                    ))
            }
        }
        .animation(.smooth(duration: 0.22), value: text)
        .clipped()
    }
}

#Preview {
    AurenStatusBar()
        .environmentObject({
            let vm = BoringViewModel()
            return vm
        }())
        .background(Color.black)
        .frame(width: 400, height: 34)
}
