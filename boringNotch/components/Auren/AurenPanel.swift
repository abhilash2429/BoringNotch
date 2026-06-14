//
//  AurenPanel.swift
//  boringNotch (Auren fork)
//
//  Replaces NotchHomeView in the open-notch state.
//  Single scrollable view: recent activity → today's events → reminders.
//
//  TODO: wire CalendarSection to CalendarManager.shared
//  TODO: wire RemindersSection to EventKit
//

import SwiftUI

// MARK: - Root Panel

struct AurenPanel: View {
    @EnvironmentObject var vm: BoringViewModel
    @ObservedObject var aurenManager = AurenManager.shared

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            LazyVStack(alignment: .leading, spacing: 16) {

                if !aurenManager.history.isEmpty {
                    PanelSection("Recent Activity") {
                        ForEach(aurenManager.history) { item in
                            ActivityRow(item: item)
                        }
                    }
                }

                PanelSection("Today") {
                    CalendarSection()
                }

                PanelSection("Reminders") {
                    RemindersSection()
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 6)
            .padding(.bottom, 12)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Section Header Helper

private struct PanelSection<Content: View>: View {
    let title: String
    @ViewBuilder var content: () -> Content

    init(_ title: String, @ViewBuilder content: @escaping () -> Content) {
        self.title   = title
        self.content = content
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 9, weight: .semibold, design: .rounded))
                .foregroundStyle(.gray)
                .textCase(.uppercase)
                .tracking(0.9)
            content()
        }
    }
}

// MARK: - Activity Row

struct ActivityRow: View {
    @ObservedObject var aurenManager = AurenManager.shared
    let item: ActivityItem

    private var timeString: String {
        let f = DateFormatter()
        f.timeStyle = .short
        return f.string(from: item.timestamp)
    }

    var body: some View {
        Button {
            withAnimation(.smooth(duration: 0.18)) {
                aurenManager.toggleExpand(item: item)
            }
        } label: {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Text(item.title)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white)
                    Spacer(minLength: 0)
                    Text(timeString)
                        .font(.system(size: 10))
                        .foregroundStyle(.gray)
                    Image(systemName: item.isExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(.gray)
                }

                if item.isExpanded, let detail = item.detail {
                    Text(detail)
                        .font(.system(size: 11))
                        .foregroundStyle(.gray)
                        .transition(
                            .opacity.combined(with: .offset(y: -4))
                        )
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.white.opacity(0.06))
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Calendar Section
// TODO: replace placeholder data with CalendarManager.shared.upcomingEvents

struct CalendarSection: View {
    // Stub data — swap for your CalendarManager output
    private struct CalEvent: Identifiable {
        let id = UUID()
        let title: String
        let time: String
        let color: Color
    }
    private let events: [CalEvent] = [
        .init(title: "Design review",  time: "10:00 AM", color: .blue),
        .init(title: "1:1 with mentor", time: "2:00 PM",  color: .purple),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(events) { event in
                HStack(spacing: 10) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(event.color)
                        .frame(width: 3, height: 32)

                    VStack(alignment: .leading, spacing: 1) {
                        Text(event.title)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(.white.opacity(0.9))
                        Text(event.time)
                            .font(.system(size: 10))
                            .foregroundStyle(.gray)
                    }
                }
            }
        }
    }
}

// MARK: - Reminders Section
// TODO: wire to EventKit's EKReminder

struct RemindersSection: View {
    // Stub data — swap for real EKReminder fetch
    @State private var checked: Set<String> = []
    private let items = [
        "Review PR #42",
        "Reply to Alex",
        "Update Notion docs",
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            ForEach(items, id: \.self) { reminder in
                Button {
                    withAnimation(.smooth(duration: 0.15)) {
                        if checked.contains(reminder) {
                            checked.remove(reminder)
                        } else {
                            checked.insert(reminder)
                        }
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(
                            systemName: checked.contains(reminder)
                                ? "checkmark.circle.fill"
                                : "circle"
                        )
                        .font(.system(size: 13))
                        .foregroundStyle(
                            checked.contains(reminder) ? Color.green : Color.gray
                        )

                        Text(reminder)
                            .font(.system(size: 11))
                            .foregroundStyle(
                                checked.contains(reminder)
                                    ? Color.gray
                                    : Color.white.opacity(0.85)
                            )
                            .strikethrough(checked.contains(reminder))
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }
}

#Preview {
    AurenPanel()
        .environmentObject(BoringViewModel())
        .frame(width: 640, height: 190)
        .background(Color.black)
}
