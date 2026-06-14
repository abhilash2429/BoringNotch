//
//  AssistantState.swift
//  boringNotch (Auren fork)
//

import Foundation

// MARK: - Assistant State

public enum AssistantState: Equatable {
    case idle
    case listening
    case thinking
    case speaking
    case working(action: String)

    /// The text displayed in the closed notch bar.
    var displayText: String {
        switch self {
        case .idle:                 return ""
        case .listening:            return "Listening…"
        case .thinking:             return "Thinking…"
        case .speaking:             return "Speaking…"
        case .working(let action):  return action
        }
    }

    /// Whether real mic amplitude should drive the waveform bars.
    var isMicDriven: Bool {
        switch self {
        case .listening, .speaking: return true
        default: return false
        }
    }

    /// Pulse timer interval used for non-mic states (.thinking / .working).
    var pulseInterval: TimeInterval {
        switch self {
        case .thinking: return 0.18
        case .working:  return 0.28
        default:        return 0.3
        }
    }

    public static func == (lhs: AssistantState, rhs: AssistantState) -> Bool {
        switch (lhs, rhs) {
        case (.idle, .idle),
             (.listening, .listening),
             (.thinking, .thinking),
             (.speaking, .speaking):
            return true
        case (.working(let a), .working(let b)):
            return a == b
        default:
            return false
        }
    }
}

// MARK: - Activity Item

/// A single history item shown in the AurenPanel.
struct ActivityItem: Identifiable {
    let id: UUID
    let timestamp: Date
    let title: String
    let detail: String?
    var isExpanded: Bool = false
}
