// ScheduleWidget — WidgetKit home-screen widget for the University app.
//
// Create a Widget Extension target in Xcode named "ScheduleWidget" and
// replace its generated .swift file with this one. Add the App Group
// "group.ua.edu.ztu.ztuschedule" capability to BOTH the Runner and the
// ScheduleWidget targets. The Flutter side already writes the data via
// home_widget + HomeWidget.setAppGroupId.

import WidgetKit
import SwiftUI
import Security

// SideStore (free Apple ID) rewrites the App Group id (appends the team
// id), so resolve the real one from this extension's own entitlements at
// runtime. Falls back to the original id for normal signing.
private func resolveAppGroup() -> String {
    let fallback = "group.ua.edu.ztu.ztuschedule"
    guard let task = SecTaskCreateFromSelf(nil),
          let value = SecTaskCopyValueForEntitlement(
            task, "com.apple.security.application-groups" as CFString, nil),
          let groups = value as? [String],
          let first = groups.first
    else { return fallback }
    return first
}

private let appGroup = resolveAppGroup()

private func defaults() -> UserDefaults? {
    UserDefaults(suiteName: appGroup)
}

struct LessonSlot: Identifiable {
    let id: Int
    let show: Bool
    let state: String
    let title: String
    let sub: String
    let start: String
    let end: String
    let pair: String
    let icon: String
    let accent: Bool
}

private func sfSymbol(_ key: String) -> String {
    switch key {
    case "lecture": return "book.fill"
    case "practice": return "laptopcomputer"
    case "lab": return "flask.fill"
    case "seminar": return "person.3.fill"
    case "consult": return "bubble.left.and.bubble.right.fill"
    case "exam": return "checkmark.seal.fill"
    default: return "calendar"
    }
}

private func readSlots() -> (slots: [LessonSlot], progress: Int) {
    let d = defaults()
    var out: [LessonSlot] = []
    for i in 0..<5 {
        let show = (d?.string(forKey: "w\(i)_show") ?? "0") == "1"
        out.append(LessonSlot(
            id: i,
            show: show,
            state: d?.string(forKey: "w\(i)_state") ?? "",
            title: d?.string(forKey: "w\(i)_title") ?? "—",
            sub: d?.string(forKey: "w\(i)_sub") ?? "",
            start: d?.string(forKey: "w\(i)_start") ?? "",
            end: d?.string(forKey: "w\(i)_end") ?? "",
            pair: d?.string(forKey: "w\(i)_pair") ?? "",
            icon: d?.string(forKey: "w\(i)_icon") ?? "event",
            accent: (d?.string(forKey: "w\(i)_accent") ?? "0") == "1"
        ))
    }
    let p = d?.integer(forKey: "w0_progress") ?? 0
    return (out, p)
}

struct ScheduleEntry: TimelineEntry {
    let date: Date
    let slots: [LessonSlot]
    let progress: Int
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> ScheduleEntry {
        ScheduleEntry(date: Date(), slots: [], progress: 0)
    }
    func getSnapshot(in context: Context,
                     completion: @escaping (ScheduleEntry) -> Void) {
        let r = readSlots()
        completion(ScheduleEntry(date: Date(), slots: r.slots,
                                 progress: r.progress))
    }
    func getTimeline(in context: Context,
                     completion: @escaping (Timeline<ScheduleEntry>) -> Void) {
        let r = readSlots()
        let entry = ScheduleEntry(date: Date(), slots: r.slots,
                                  progress: r.progress)
        let next = Calendar.current.date(byAdding: .minute, value: 15,
                                         to: Date()) ?? Date()
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

private let cardGradient = LinearGradient(
    colors: [Color(red: 0.12, green: 0.15, blue: 0.27),
             Color(red: 0.05, green: 0.07, blue: 0.14)],
    startPoint: .topLeading, endPoint: .bottomTrailing)

private let accentGradient = LinearGradient(
    colors: [Color(red: 0.36, green: 0.55, blue: 1.0),
             Color(red: 0.61, green: 0.42, blue: 1.0)],
    startPoint: .leading, endPoint: .trailing)

private let cMuted = Color(red: 0.60, green: 0.64, blue: 0.78)

struct RowView: View {
    let slot: LessonSlot
    let compact: Bool
    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 1) {
                Text(slot.pair).font(.system(size: 8, weight: .bold))
                    .foregroundColor(cMuted)
                Text(slot.start)
                    .font(.system(size: compact ? 16 : 18, weight: .heavy))
                    .foregroundColor(.white)
                Text(slot.end).font(.system(size: 9))
                    .foregroundColor(cMuted)
            }.frame(width: 52, alignment: .leading)
            Image(systemName: sfSymbol(slot.icon))
                .font(.system(size: 15))
                .foregroundColor(.white)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 2) {
                if !slot.state.isEmpty {
                    Text(slot.state)
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(Color(red: 0.5, green: 0.63,
                                               blue: 1.0))
                }
                Text(slot.title).font(.system(size: 13, weight: .bold))
                    .foregroundColor(.white).lineLimit(1)
                if !slot.sub.isEmpty {
                    Text(slot.sub).font(.system(size: 10))
                        .foregroundColor(cMuted).lineLimit(1)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(8)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(slot.accent
                      ? Color(red: 0.36, green: 0.55, blue: 1.0)
                          .opacity(0.16)
                      : Color.clear))
    }
}

struct HeroView: View {
    let slot: LessonSlot
    let progress: Int
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(slot.state.isEmpty ? "Розклад" : slot.state)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(Color(red: 0.62, green: 0.72,
                                           blue: 1.0))
                    .padding(.horizontal, 9).padding(.vertical, 3)
                    .background(Capsule().fill(
                        Color(red: 0.36, green: 0.55, blue: 1.0)
                            .opacity(0.18)))
                Spacer()
                Image(systemName: sfSymbol(slot.icon))
                    .font(.system(size: 16)).foregroundColor(.white)
            }
            Text(slot.title).font(.system(size: 17, weight: .heavy))
                .foregroundColor(.white).lineLimit(3)
            if !slot.sub.isEmpty {
                Text(slot.sub).font(.system(size: 11))
                    .foregroundColor(cMuted).lineLimit(1)
            }
            Spacer(minLength: 0)
            HStack(alignment: .bottom, spacing: 8) {
                Text(slot.start)
                    .font(.system(size: 24, weight: .heavy))
                    .foregroundColor(.white)
                Text(slot.end).font(.system(size: 12))
                    .foregroundColor(cMuted).padding(.bottom, 3)
                Spacer()
                Text(slot.pair).font(.system(size: 9, weight: .bold))
                    .foregroundColor(cMuted).padding(.bottom, 3)
            }
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.14))
                        .frame(height: 6)
                    Capsule().fill(accentGradient)
                        .frame(width: g.size.width *
                               CGFloat(progress) / 100.0, height: 6)
                }
            }.frame(height: 6)
        }
    }
}

struct ScheduleWidgetEntryView: View {
    @Environment(\.widgetFamily) var family
    var entry: Provider.Entry

    var body: some View {
        let shown = entry.slots.filter { $0.show }
        Group {
            switch family {
            case .systemSmall:
                if let s = shown.first {
                    HeroView(slot: s, progress: entry.progress)
                } else { EmptyStateView() }
            case .systemMedium:
                if let s = shown.first {
                    HStack(spacing: 12) {
                        HeroView(slot: s, progress: entry.progress)
                        if shown.count > 1 {
                            VStack(spacing: 6) {
                                ForEach(Array(shown.dropFirst().prefix(2))) {
                                    RowView(slot: $0, compact: true)
                                }
                                Spacer(minLength: 0)
                            }
                        }
                    }
                } else { EmptyStateView() }
            default:
                if shown.isEmpty {
                    EmptyStateView()
                } else {
                    VStack(spacing: 6) {
                        HeroView(slot: shown[0], progress: entry.progress)
                            .frame(maxHeight: 150)
                        Divider().background(Color.white.opacity(0.12))
                        ForEach(Array(shown.dropFirst().prefix(4))) {
                            RowView(slot: $0, compact: false)
                        }
                        Spacer(minLength: 0)
                    }
                }
            }
        }
        .containerBackgroundCompat()
    }
}

struct EmptyStateView: View {
    var body: some View {
        VStack {
            Image(systemName: "calendar").font(.system(size: 26))
                .foregroundColor(cMuted)
            Text("Немає пар").font(.system(size: 13))
                .foregroundColor(cMuted)
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

extension View {
    @ViewBuilder
    func containerBackgroundCompat() -> some View {
        if #available(iOS 17.0, *) {
            self.padding(14)
                .containerBackground(for: .widget) { cardGradient }
        } else {
            ZStack { cardGradient; self.padding(14) }
        }
    }
}

@main
struct ScheduleWidget: Widget {
    let kind: String = "ScheduleWidget"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            ScheduleWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Розклад")
        .description("Поточна та наступні пари")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
