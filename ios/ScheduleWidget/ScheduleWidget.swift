// ScheduleWidget — WidgetKit home-screen widget for the University app.
//
// Create a Widget Extension target in Xcode named "ScheduleWidget" and
// replace its generated .swift file with this one. Add the App Group
// "group.ua.edu.ztu.ztuschedule" capability to BOTH the Runner and the
// ScheduleWidget targets. The Flutter side already writes the data via
// home_widget + HomeWidget.setAppGroupId.

import WidgetKit
import SwiftUI

// Resolved at runtime from this extension's own embedded.mobileprovision
// (see AppGroupResolver) because SideStore rewrites the App Group id.
private let appGroup = AppGroupResolver.current()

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

private let cAccent = Color(red: 0.55, green: 0.66, blue: 1.0)

private func shortState(_ s: String) -> String {
    if s.contains("ЗАВТРА") { return "ЗАВТРА" }
    if s.contains("ЗАРАЗ") { return "ЗАРАЗ" }
    if s.contains("НАСТУПНА") || s.contains("ДАЛІ") { return "ДАЛІ" }
    return s
}

struct StateTag: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 9, weight: .heavy))
            .lineLimit(1).fixedSize()
            .foregroundColor(Color(red: 0.70, green: 0.78, blue: 1.0))
            .padding(.horizontal, 7).padding(.vertical, 2)
            .background(Capsule().fill(
                Color(red: 0.36, green: 0.55, blue: 1.0).opacity(0.22)))
    }
}

// Start time + end time, never wraps (scales down instead).
struct TimeColumn: View {
    let start: String
    let end: String
    let big: CGFloat
    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(start)
                .font(.system(size: big, weight: .heavy))
                .foregroundColor(.white)
            Text(end)
                .font(.system(size: big * 0.6))
                .foregroundColor(cMuted)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .fixedSize(horizontal: true, vertical: false)
        .frame(width: big * 3.1, alignment: .leading)
    }
}

struct RowView: View {
    let slot: LessonSlot
    let compact: Bool
    var body: some View {
        HStack(spacing: 9) {
            TimeColumn(start: slot.start, end: slot.end,
                       big: compact ? 15 : 17)
            Image(systemName: sfSymbol(slot.icon))
                .font(.system(size: compact ? 13 : 15))
                .foregroundColor(slot.accent ? cAccent : .white)
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 1) {
                Text(slot.title)
                    .font(.system(size: compact ? 12.5 : 14,
                                  weight: .semibold))
                    .foregroundColor(.white)
                    .lineLimit(1).truncationMode(.tail)
                if !slot.sub.isEmpty {
                    Text(slot.sub)
                        .font(.system(size: compact ? 10 : 11))
                        .foregroundColor(cMuted)
                        .lineLimit(1).truncationMode(.tail)
                }
            }
            Spacer(minLength: 4)
            if !slot.state.isEmpty {
                StateTag(text: shortState(slot.state))
            }
        }
        .padding(.vertical, compact ? 6 : 7)
        .padding(.horizontal, 8)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(slot.accent
                      ? Color(red: 0.36, green: 0.55, blue: 1.0)
                          .opacity(0.16)
                      : Color.white.opacity(0.045)))
    }
}

struct HeroView: View {
    let slot: LessonSlot
    let progress: Int
    var compact: Bool = false
    var body: some View {
        VStack(alignment: .leading, spacing: compact ? 5 : 7) {
            HStack(spacing: 6) {
                StateTag(text: slot.state.isEmpty
                         ? "РОЗКЛАД" : shortState(slot.state))
                Spacer(minLength: 4)
                Image(systemName: sfSymbol(slot.icon))
                    .font(.system(size: compact ? 14 : 16))
                    .foregroundColor(.white)
            }
            Text(slot.title)
                .font(.system(size: compact ? 15 : 18, weight: .heavy))
                .foregroundColor(.white)
                .lineLimit(compact ? 3 : 2)
                .minimumScaleFactor(0.7)
                .fixedSize(horizontal: false, vertical: true)
            if !slot.sub.isEmpty {
                Text(slot.sub)
                    .font(.system(size: compact ? 10 : 12))
                    .foregroundColor(cMuted)
                    .lineLimit(1).truncationMode(.tail)
            }
            Spacer(minLength: 2)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(slot.start)
                    .font(.system(size: compact ? 22 : 26, weight: .heavy))
                    .foregroundColor(.white)
                    .minimumScaleFactor(0.5)
                Text(slot.end)
                    .font(.system(size: compact ? 11 : 13))
                    .foregroundColor(cMuted)
                Spacer(minLength: 4)
                Text(slot.pair)
                    .font(.system(size: compact ? 8.5 : 10, weight: .bold))
                    .foregroundColor(cMuted)
            }
            .lineLimit(1)
            .fixedSize(horizontal: false, vertical: true)
            if progress > 0 {
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.14))
                            .frame(height: 5)
                        Capsule().fill(accentGradient)
                            .frame(width: g.size.width *
                                   CGFloat(progress) / 100.0, height: 5)
                    }
                }.frame(height: 5)
            }
        }
    }
}

struct ScheduleWidgetEntryView: View {
    @Environment(\.widgetFamily) var family
    var entry: Provider.Entry

    var body: some View {
        let shown = entry.slots.filter { $0.show }
        Group {
            if shown.isEmpty {
                EmptyStateView()
            } else {
                switch family {
                case .systemSmall:
                    HeroView(slot: shown[0], progress: entry.progress,
                             compact: true)
                case .systemMedium:
                    VStack(spacing: 5) {
                        ForEach(Array(shown.prefix(3))) {
                            RowView(slot: $0, compact: true)
                        }
                        Spacer(minLength: 0)
                    }
                default:
                    VStack(spacing: 6) {
                        HeroView(slot: shown[0], progress: entry.progress)
                            .frame(maxHeight: 130)
                        if shown.count > 1 {
                            Divider()
                                .background(Color.white.opacity(0.10))
                            VStack(spacing: 5) {
                                ForEach(Array(shown.dropFirst().prefix(4))) {
                                    RowView(slot: $0, compact: false)
                                }
                            }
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
        VStack(spacing: 6) {
            Image(systemName: "calendar").font(.system(size: 24))
                .foregroundColor(cMuted)
            Text("Немає пар")
                .font(.system(size: 13, weight: .medium))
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
