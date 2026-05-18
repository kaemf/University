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
    colors: [Color(red: 0.373, green: 0.878, blue: 0.651),
             Color(red: 0.475, green: 0.910, blue: 1.0)],
    startPoint: .leading, endPoint: .trailing)

private let cMuted = Color(red: 0.60, green: 0.64, blue: 0.78)

enum SState { case now, next, tom, more }

private func stateKind(_ s: String) -> SState {
    if s.contains("ЗАВТРА") { return .tom }
    if s.contains("ЗАРАЗ") { return .now }
    if s.contains("НАСТУПНА") { return .next }
    if s.contains("ДАЛІ") { return .more }
    return .more
}

private func shortState(_ s: String) -> String {
    if s.contains("ЗАВТРА") { return "ЗАВТРА" }
    if s.contains("ЗАРАЗ") { return "ЗАРАЗ" }
    if s.contains("НАСТУПНА") { return "НАСТУПНА" }
    if s.contains("ДАЛІ") { return "ДАЛІ" }
    return s.isEmpty ? "РОЗКЛАД" : s
}

// (text, tag background, row tint) per state — HEX из превью.
private func stateColors(_ k: SState) -> (Color, Color, Color) {
    switch k {
    case .now:
        return (Color(red: 0.373, green: 0.878, blue: 0.651),
                Color(red: 0.275, green: 0.843, blue: 0.588).opacity(0.22),
                Color(red: 0.275, green: 0.843, blue: 0.588).opacity(0.16))
    case .next:
        return (Color(red: 0.498, green: 0.635, blue: 1.0),
                Color(red: 0.361, green: 0.549, blue: 1.0).opacity(0.24),
                Color(red: 0.361, green: 0.549, blue: 1.0).opacity(0.16))
    case .tom:
        return (Color(red: 0.949, green: 0.765, blue: 0.420),
                Color(red: 0.941, green: 0.725, blue: 0.353).opacity(0.20),
                Color(red: 0.941, green: 0.725, blue: 0.353).opacity(0.13))
    case .more:
        return (Color(red: 0.604, green: 0.651, blue: 0.776),
                Color.white.opacity(0.10),
                Color.white.opacity(0.045))
    }
}

struct StateTag: View {
    let state: String
    var body: some View {
        let k = stateKind(state)
        let (fg, bg, _) = stateColors(k)
        Text(shortState(state))
            .font(.system(size: 8.5, weight: .heavy))
            .lineLimit(1).fixedSize()
            .foregroundColor(fg)
            .padding(.horizontal, 6).padding(.vertical, 2)
            .background(Capsule().fill(bg))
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
        let k = stateKind(slot.state)
        let (fg, _, tint) = stateColors(k)
        HStack(spacing: 8) {
            TimeColumn(start: slot.start, end: slot.end,
                       big: compact ? 14 : 16)
            Image(systemName: sfSymbol(slot.icon))
                .font(.system(size: compact ? 13 : 15))
                .foregroundColor(k == .more ? .white : fg)
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 1) {
                Text(slot.title)
                    .font(.system(size: compact ? 12 : 13.5,
                                  weight: .semibold))
                    .foregroundColor(.white)
                    .lineLimit(1).truncationMode(.tail)
                if !slot.sub.isEmpty {
                    Text(slot.sub)
                        .font(.system(size: compact ? 9.5 : 10.5))
                        .foregroundColor(cMuted)
                        .lineLimit(1).truncationMode(.tail)
                }
            }
            Spacer(minLength: 4)
            if !slot.state.isEmpty {
                StateTag(state: slot.state)
            }
        }
        .padding(.vertical, compact ? 6 : 7)
        .padding(.horizontal, 7)
        .background(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(tint))
    }
}

enum HeroSize { case small, medium, large }

struct HeroView: View {
    let slot: LessonSlot
    let progress: Int
    let size: HeroSize

    private var isSmall: Bool { size == .small }
    private var titleSize: CGFloat {
        switch size { case .small: return 14
                       case .medium: return 16
                       case .large: return 18 }
    }
    private var startSize: CGFloat {
        switch size { case .small: return 20
                       case .medium: return 20
                       case .large: return 25 }
    }
    private var endSize: CGFloat {
        switch size { case .small: return 10.5
                       case .medium: return 11
                       case .large: return 12.5 }
    }
    private var heroGap: CGFloat {
        switch size { case .small: return 4
                       case .medium: return 3
                       case .large: return 6 }
    }
    private var headIcon: CGFloat { size == .large ? 16 : 15 }
    private var subSize: CGFloat { isSmall ? 9.5 : 11.5 }
    private var showBar: Bool { size != .medium }
    // Only large has room for the subtitle; on small it stole the space
    // the 3-line title needs (158pt minus 16pt system margins is tight).
    private var showSub: Bool { size == .large && !slot.sub.isEmpty }
    private var lessonType: String {
        slot.sub.components(separatedBy: " · ").first ?? slot.sub
    }

    var body: some View {
        VStack(alignment: .leading, spacing: heroGap) {
            HStack(spacing: 6) {
                StateTag(state: slot.state.isEmpty
                         ? "РОЗКЛАД" : slot.state)
                Spacer(minLength: 4)
                Image(systemName: sfSymbol(slot.icon))
                    .font(.system(size: headIcon))
                    .foregroundColor(.white)
            }
            title
            if showSub {
                Text(slot.sub)
                    .font(.system(size: subSize))
                    .foregroundColor(cMuted)
                    .lineLimit(1).truncationMode(.tail)
            }
            if size == .large {
                Spacer().frame(height: 8)
            } else {
                Spacer(minLength: 2)
            }
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(slot.start)
                    .font(.system(size: startSize, weight: .heavy))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                Text(slot.end)
                    .font(.system(size: endSize))
                    .foregroundColor(cMuted).lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                Spacer(minLength: 4)
                if size == .medium {
                    VStack(alignment: .trailing, spacing: 1) {
                        if !lessonType.isEmpty {
                            Text(lessonType)
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundColor(Color(red: 0.804,
                                    green: 0.835, blue: 0.937))
                                .lineLimit(1)
                        }
                        Text(slot.pair)
                            .font(.system(size: 8.5, weight: .bold))
                            .foregroundColor(cMuted).lineLimit(1)
                    }
                } else if size == .large {
                    Text(slot.pair)
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundColor(cMuted).lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                }
            }
            if showBar && progress > 0 {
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

    @ViewBuilder private var title: some View {
        if isSmall {
            // 3 lines at full size + ellipsis (NOT scaled down — that
            // shrank long titles to ~10pt; preview keeps 14pt).
            Text(slot.title)
                .font(.system(size: titleSize, weight: .heavy))
                .foregroundColor(.white)
                .lineLimit(3)
                .truncationMode(.tail)
                .fixedSize(horizontal: false, vertical: true)
        } else {
            Text(slot.title)
                .font(.system(size: titleSize, weight: .heavy))
                .foregroundColor(.white)
                .lineLimit(1).truncationMode(.tail)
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
                             size: .small)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                case .systemMedium:
                    let rows = Array(shown.dropFirst().prefix(1))
                    VStack(spacing: 0) {
                        HeroView(slot: shown[0], progress: entry.progress,
                                 size: .medium)
                        if !rows.isEmpty {
                            Divider()
                                .background(Color.white.opacity(0.10))
                                .padding(.vertical, 6)
                            RowView(slot: rows[0], compact: true)
                        }
                    }
                    .frame(maxHeight: .infinity)
                default:
                    let rows = Array(shown.dropFirst().prefix(4))
                    VStack(spacing: 0) {
                        HeroView(slot: shown[0], progress: entry.progress,
                                 size: .large)
                        if !rows.isEmpty {
                            Divider()
                                .background(Color.white.opacity(0.10))
                                .padding(.vertical, 8)
                            ForEach(rows.indices, id: \.self) { i in
                                RowView(slot: rows[i], compact: false)
                                if i != rows.count - 1 {
                                    Spacer(minLength: 5)
                                }
                            }
                        }
                    }
                    .frame(maxHeight: .infinity, alignment: .top)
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
            // iOS 17+ already applies system content margins; adding our
            // own padding here too caused a double (huge) inset. Let the
            // system margin be the only one, like the stock widgets.
            self.containerBackground(for: .widget) { cardGradient }
        } else {
            ZStack { cardGradient; self.padding(16) }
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
