import WidgetKit
import SwiftUI

struct VocabEntry: TimelineEntry {
    let date: Date
    let word: VocabWord
    let filled: Int

    init(date: Date, words: [VocabWord]) {
        self.date = date
        self.word = Vocab.word(for: date, in: words)
        self.filled = Vocab.filled(for: date)
    }
}

struct VocabProvider: TimelineProvider {
    func placeholder(in context: Context) -> VocabEntry { VocabEntry(date: Date(), words: Vocab.load()) }

    func getSnapshot(in context: Context, completion: @escaping (VocabEntry) -> Void) {
        completion(VocabEntry(date: Date(), words: Vocab.load()))
    }

    // Mỗi lần làm mới (khoảng 1 giờ/lần, hoặc khi bấm "Làm mới" trong app):
    // tải danh sách từ mới nhất rồi lên lịch 60 từ, mỗi từ hiện `intervalMinutes` phút.
    // Cả hai widget dùng cùng lịch nên luôn đổi cùng một lúc.
    func getTimeline(in context: Context, completion: @escaping (Timeline<VocabEntry>) -> Void) {
        Task {
            let words = await Vocab.refresh()
            let step = Double(Vocab.intervalMinutes * 60)
            let start = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970 / step) * step)
            let entries = (0..<60).map {
                VocabEntry(date: start.addingTimeInterval(Double($0) * step), words: words)
            }
            completion(Timeline(entries: entries, policy: .atEnd))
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
                    VStack(alignment: .leading, spacing: 1) {
                        HStack(alignment: .center) {
                            Text(entry.word.w)
                                .font(.system(size: 17, weight: .bold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                            Spacer(minLength: 4)
                            Text(entry.word.lv)
                                .font(.system(size: 10, weight: .bold))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
                                .background(
                                    RoundedRectangle(cornerRadius: 4)
                                        .fill(Color.white.opacity(0.25))
                                )
                        }
                        Text("/\(entry.word.ipa)/ · \(entry.word.pos)")
                            .font(.system(size: 11))
                            .opacity(0.75)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        Text(entry.word.vi)
                            .font(.system(size: 15, weight: .semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        HStack(spacing: 3) {
                            ForEach(0..<5, id: \.self) { i in
                                Capsule()
                                    .frame(height: 3)
                                    .opacity(i < entry.filled ? 1 : 0.3)
                            }
                        }
                        .padding(.top, 3)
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
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(entry.word.w)
                    .font(.system(size: 16, weight: .bold))
                    .lineLimit(1)
                Text(entry.word.vi)
                    .font(.system(size: 12))
                    .opacity(0.75)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            Text(Vocab.exampleText(entry.word.ex))
                .font(.system(size: 14))
                .lineLimit(2)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .containerBackground(for: .widget) { Color.clear }
    }
}

// MARK: - Khai báo widget

struct CardWidget: Widget {
    let kind = "TuVungCard"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: VocabProvider()) { entry in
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
        StaticConfiguration(kind: kind, provider: VocabProvider()) { entry in
            ExampleView(entry: entry)
        }
        .configurationDisplayName("Câu ví dụ")
        .description("Câu ví dụ cho từ đang học.")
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
