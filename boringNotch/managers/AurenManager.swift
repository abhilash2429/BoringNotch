//
//  AurenManager.swift
//  boringNotch (Auren fork)
//
//  Single source of truth for the voice-assistant state machine.
//  Your voice pipeline calls the public methods; UI observes @Published vars.
//

import Foundation
import Combine
import SwiftUI

@MainActor
final class AurenManager: ObservableObject {
    static let shared = AurenManager()

    // MARK: - Published

    @Published private(set) var state: AssistantState = .idle
    @Published var history: [ActivityItem] = []

    // MARK: - Private

    private let mic = MicrophoneMonitor.shared
    private var stateCancellable: AnyCancellable?

    private init() {
        setupMicLifecycle()
        seedPlaceholderHistory()   // remove once your pipeline is wired
    }

    // MARK: - Mic lifecycle

    private func setupMicLifecycle() {
        stateCancellable = $state
            .receive(on: RunLoop.main)
            .sink { [weak self] newState in
                guard let self else { return }
                if newState.isMicDriven {
                    self.mic.start()
                } else {
                    self.mic.stop()
                }
            }
    }

    // MARK: - Public API  (call these from your STT / agent pipeline)

    func startListening() {
        state = .listening
    }

    func startThinking() {
        state = .thinking
    }

    func startSpeaking() {
        state = .speaking
    }

    /// Pass a user-facing string like "Opening Slack" or "Searching the web".
    func setWorking(action: String) {
        state = .working(action: action)
        appendHistory(title: action)
    }

    func goIdle() {
        state = .idle
    }

    // MARK: - History

    func appendHistory(title: String, detail: String? = nil) {
        let item = ActivityItem(
            id: UUID(),
            timestamp: Date(),
            title: title,
            detail: detail
        )
        history.insert(item, at: 0)
        if history.count > 60 { history.removeLast() }
    }

    func toggleExpand(item: ActivityItem) {
        guard let idx = history.firstIndex(where: { $0.id == item.id }) else { return }
        history[idx].isExpanded.toggle()
    }

    func clearHistory() {
        history.removeAll()
    }

    // MARK: - Dev seed  (delete when your real pipeline provides history)

    private func seedPlaceholderHistory() {
        let samples: [(String, String?)] = [
            ("Searched the web",   "\"WWDC 2025 sessions\""),
            ("Drafted email",      "To: team@company.com"),
            ("Opened Slack",       "#general channel"),
            ("Read calendar",      "3 events found today"),
            ("Summarised PDF",     "research_notes.pdf"),
        ]
        history = samples.enumerated().map { idx, pair in
            ActivityItem(
                id: UUID(),
                timestamp: Date().addingTimeInterval(TimeInterval(-idx * 240)),
                title: pair.0,
                detail: pair.1
            )
        }
    }
}
