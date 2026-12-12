import WidgetKit
import SwiftUI

struct VocabEntry: TimelineEntry {
    let date: Date
    let word: VocabWord

    init(date: Date, words: [VocabWord], interval: Int) {
        self.date = date
        self.word = Vocab.word(for: date, in: words, interval: interval)
    }
}

/// Lịch từ dùng chung cho cả 2 widget: cùng bộ từ, cùng nhịp => luôn cùng một từ
func buildTimeline(minutes: Int) async -> Timeline<VocabEntry> {
    let words = await Vocab.refresh()
    let step = Double(minutes * 60)
    let start = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970 / step) * step)
    let count = max(12, 120 / minutes)   // lịch đủ ít nhất ~2 giờ
    let entries = (0..<count).map {
        VocabEntry(date: start.addingTimeInterval(Double($0) * step), words: words, interval: minutes)
    }
    return Timeline(entries: entries, policy: .atEnd)
}

/// Nhịp đổi từ đang cài trên thẻ từ (thẻ ví dụ đi theo nhịp này)
func cardInterval() async -> Int {
    if let v = SharedSettings.interval { return v }
    let infos: [WidgetInfo] = await withCheckedContinuation { cont in
        WidgetCenter.shared.getCurrentConfigurations { result in
            cont.resume(returning: (try? result.get()) ?? [])
        }
    }
    let card = infos.first { $0.kind == "TuVungCard" }
    return card?.widgetConfigurationIntent(of: VocabSettingsIntent.self)?.interval.rawValue
        ?? Vocab.defaultInterval
}

/// Thẻ từ: có cài đặt "Đổi từ sau"
struct VocabProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> VocabEntry {
        VocabEntry(date: Date(), words: Vocab.load(), interval: Vocab.defaultInterval)
    }

    func snapshot(for configuration: VocabSettingsIntent, in context: Context) async -> VocabEntry {
        VocabEntry(date: Date(), words: Vocab.load(), interval: SharedSettings.interval ?? configuration.interval.rawValue)
    }

    func timeline(for configuration: VocabSettingsIntent, in context: Context) async -> Timeline<VocabEntry> {
        let minutes = SharedSettings.interval ?? configuration.interval.rawValue
        // Báo thẻ ví dụ làm mới theo nhịp mới của thẻ từ
        WidgetCenter.shared.reloadTimelines(ofKind: "TuVungExample")
        return await buildTimeline(minutes: minutes)
    }
}

/// Thẻ ví dụ: không có cài đặt riêng, luôn theo nhịp của thẻ từ
struct ExampleProvider: TimelineProvider {
    func placeholder(in context: Context) -> VocabEntry {
        VocabEntry(date: Date(), words: Vocab.load(), interval: Vocab.defaultInterval)
    }

    func getSnapshot(in context: Context, completion: @escaping (VocabEntry) -> Void) {
        completion(VocabEntry(date: Date(), words: Vocab.load(), interval: Vocab.defaultInterval))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<VocabEntry>) -> Void) {
        Task {
            let minutes = await cardInterval()
            completion(await buildTimeline(minutes: minutes))
        }
    }
}

// MARK: - Thẻ từ (bên trái)

struct CardView: View {
    let entry: VocabEntry
    @Environment(\.widgetFamily) var family

    var body: some View {
        Group {
            if family == .accessoryInline {
                Text("\(entry.word.w) · \(entry.word.vi)")
            } else {
                HStack(alignment: .top, spacing: 7) {
                    RoundedRectangle(cornerRadius: 1.5)
                        .frame(width: 3)
                        .padding(.vertical, 2)
                    VStack(alignment: .leading, spacing: 1) {
                        HStack(alignment: .center) {
                            Text(entry.word.w)
                                .font(.system(size: 16, weight: .bold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                            Spacer(minLength: 4)
                            if !entry.word.lv.isEmpty {
                                Text(entry.word.lv)
                                    .font(.system(size: 10, weight: .bold))
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 1)
                                    .background(
                                        RoundedRectangle(cornerRadius: 4)
                                            .fill(Color.white.opacity(0.25))
                                    )
                            }
                        }
                        Text("/\(entry.word.ipa)/ · \(Vocab.shortPOS(entry.word.pos))")
                            .font(.system(size: 11))
                            .opacity(0.75)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        Text(entry.word.vi)
                            .font(.system(size: 14, weight: .semibold))
                            .lineLimit(2)
                            .minimumScaleFactor(0.75)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .containerBackground(for: .widget) { Color.clear }
    }
}

// MARK: - Thẻ ví dụ (bên phải)

struct ExampleView: View {
    let entry: VocabEntry

    var body: some View {
        Text(Vocab.exampleText(entry.word.ex.isEmpty ? entry.word.w : entry.word.ex))
            .font(.system(size: 16))
            .lineLimit(3)
            .minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .containerBackground(for: .widget) { Color.clear }
    }
}

// MARK: - Khai báo widget

struct CardWidget: Widget {
    let kind = "TuVungCard"
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: VocabSettingsIntent.self, provider: VocabProvider()) { entry in
            CardView(entry: entry)
        }
        .configurationDisplayName("Thẻ từ")
        .description("Từ, phiên âm, nghĩa và cấp độ.")
        .supportedFamilies([.accessoryRectangular, .accessoryInline])
    }
}

struct ExampleWidget: Widget {
    let kind = "TuVungExample"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: ExampleProvider()) { entry in
            ExampleView(entry: entry)
        }
        .configurationDisplayName("Câu ví dụ")
        .description("Câu ví dụ cho từ đang hiện trên Thẻ từ. Thời gian đổi từ chỉnh ở Thẻ từ.")
        .supportedFamilies([.accessoryRectangular])
    }
}

@main
struct TuVungWidgetBundle: WidgetBundle {
    var body: some Widget {
        CardWidget()
        ExampleWidget()
    }
}
