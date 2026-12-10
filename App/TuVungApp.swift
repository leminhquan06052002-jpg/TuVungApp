import SwiftUI
import WidgetKit

@main
struct TuVungApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
        }
    }
}

// MARK: - Màn hình chính

struct ContentView: View {
    @State private var words: [VocabWord] = Vocab.load()
    @State private var interval = Vocab.defaultInterval
    @State private var status = ""
    @State private var loading = false

    private var current: VocabWord { Vocab.word(for: Date(), in: words, interval: interval) }

    var body: some View {
        ZStack {
            VocabBackground(words: words)
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    CurrentWordCard(word: current, interval: interval)
                    updateRow
                    Text("TẤT CẢ \(words.count) TỪ")
                        .font(.caption.weight(.semibold))
                        .tracking(1.5)
                        .foregroundStyle(.white.opacity(0.6))
                        .padding(.top, 6)
                    LazyVStack(spacing: 10) {
                        ForEach(words, id: \.self) { w in
                            WordRow(word: w)
                        }
                    }
                    helpText
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 40)
            }
            .refreshable { await update() }
        }
        .task {
            await readInterval()
            await update()
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Từ Vựng")
                .font(.system(size: 34, weight: .bold, design: .serif))
            Text("Mỗi lần nhìn màn hình khóa, một từ mới")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.65))
        }
        .padding(.top, 12)
    }

    private var intervalPicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Đổi từ sau", systemImage: "timer")
                .font(.subheadline.weight(.semibold))
            Picker("Đổi từ sau", selection: Binding(
                get: { interval },
                set: { newValue in
                    interval = newValue
                    SharedSettings.interval = newValue
                    WidgetCenter.shared.reloadAllTimelines()
                }
            )) {
                ForEach([1, 5, 10, 15, 30, 60], id: \.self) { m in
                    Text(m == 60 ? "1 giờ" : "\(m)p").tag(m)
                }
            }
            .pickerStyle(.segmented)
            if !SharedSettings.isAvailable {
                Text("Bản cài này chưa chia sẻ được cài đặt sang widget. Hãy chỉnh ở widget: Tùy chỉnh màn hình khóa → chạm widget → Đổi từ sau.")
                    .font(.caption)
                    .foregroundStyle(Color(red: 1.0, green: 0.85, blue: 0.55))
            }
        }
        .padding(14)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private var updateRow: some View {
        Button {
            Task { await update() }
        } label: {
            HStack {
                Image(systemName: "arrow.clockwise")
                VStack(alignment: .leading, spacing: 2) {
                    Text("Cập nhật bộ từ").font(.subheadline.weight(.semibold))
                    if !status.isEmpty {
                        Text(status).font(.caption).foregroundStyle(.white.opacity(0.6))
                    }
                }
                Spacer()
                if loading { ProgressView() }
            }
            .padding(14)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .disabled(loading)
    }

    private var helpText: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Thêm widget: nhấn giữ màn hình khóa → Tùy chỉnh → Màn hình khóa → chạm ô dưới đồng hồ → chọn Từ Vựng.")
            Text("Đổi thời gian: nhấn giữ màn hình khóa → Tùy chỉnh → chạm vào từng widget → Đổi từ sau. Đặt giống nhau cho cả 2 widget.")
        }
        .font(.footnote)
        .foregroundStyle(.white.opacity(0.55))
        .padding(.top, 8)
    }

    /// Đọc nhịp đổi từ người dùng đã chọn ở widget (nếu có)
    private func readInterval() async {
        if let saved = SharedSettings.interval {
            interval = saved
            return
        }
        let infos: [WidgetInfo] = await withCheckedContinuation { cont in
            WidgetCenter.shared.getCurrentConfigurations { result in
                cont.resume(returning: (try? result.get()) ?? [])
            }
        }
        if let cfg = infos.compactMap({ $0.widgetConfigurationIntent(of: VocabSettingsIntent.self) }).first {
            interval = cfg.interval.rawValue
        }
    }

    private func update() async {
        loading = true
        words = await Vocab.refresh()
        WidgetCenter.shared.reloadAllTimelines()
        loading = false
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        status = "Đã cập nhật lúc \(f.string(from: Date())) · \(words.count) từ"
    }
}

// MARK: - Thẻ từ đang hiện

struct CurrentWordCard: View {
    let word: VocabWord
    let interval: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("ĐANG HIỆN TRÊN MÀN HÌNH KHÓA")
                    .font(.caption2.weight(.semibold))
                    .tracking(1.2)
                    .foregroundStyle(.white.opacity(0.6))
                Spacer()
                LevelBadge(level: word.lv)
            }
            Text(word.w)
                .font(.system(size: 40, weight: .bold, design: .serif))
                .minimumScaleFactor(0.5)
                .lineLimit(1)
            if !word.ipa.isEmpty {
                Text("/\(word.ipa)/ · \(word.pos)")
                    .font(.callout)
                    .foregroundStyle(.white.opacity(0.7))
            }
            Text(word.vi)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Color(red: 0.72, green: 0.93, blue: 0.80))
            if !word.ex.isEmpty {
                Text(Vocab.exampleText(word.ex))
                    .font(.body)
                    .foregroundStyle(.white.opacity(0.9))
                    .padding(.top, 2)
            }
            Text("Đổi từ mỗi \(interval >= 60 ? "1 giờ" : "\(interval) phút")")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.5))
                .padding(.top, 4)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24))
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .strokeBorder(Color.white.opacity(0.15), lineWidth: 1)
        )
    }
}

struct WordRow: View {
    let word: VocabWord

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(word.w).font(.headline)
                if !word.ipa.isEmpty {
                    Text("/\(word.ipa)/")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.55))
                }
                Spacer()
                LevelBadge(level: word.lv)
            }
            Text(word.pos.isEmpty ? word.vi : "\(word.pos) — \(word.vi)")
                .font(.subheadline)
                .foregroundStyle(Color(red: 0.72, green: 0.93, blue: 0.80))
            if !word.ex.isEmpty {
                Text(Vocab.exampleText(word.ex))
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.8))
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}

struct LevelBadge: View {
    let level: String
    var body: some View {
        if !level.isEmpty {
            Text(level)
                .font(.caption2.weight(.bold))
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(Capsule().fill(Color.white.opacity(0.18)))
        }
    }
}

// MARK: - Hình nền: trang từ điển xanh lá với chữ mờ rải rác

struct VocabBackground: View {
    let words: [VocabWord]

    var body: some View {
        GeometryReader { geo in
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.05, green: 0.15, blue: 0.12),
                        Color(red: 0.09, green: 0.27, blue: 0.20),
                        Color(red: 0.16, green: 0.40, blue: 0.29)
                    ],
                    startPoint: .top, endPoint: .bottom
                )
                // Vầng sáng nhẹ như ánh nắng trên đồng cỏ
                RadialGradient(
                    colors: [Color(red: 0.55, green: 0.85, blue: 0.60).opacity(0.25), .clear],
                    center: .bottomTrailing, startRadius: 10, endRadius: geo.size.width * 1.1
                )
                // Chữ cái lớn kiểu trang từ điển
                Text("Aa")
                    .font(.system(size: geo.size.width * 0.55, weight: .black, design: .serif))
                    .foregroundStyle(.white.opacity(0.05))
                    .position(x: geo.size.width * 0.78, y: geo.size.height * 0.12)
                // Các từ mờ rải rác
                ForEach(Array(scatter(in: geo.size).enumerated()), id: \.offset) { _, item in
                    Text(item.text)
                        .font(.system(size: item.size, weight: .semibold, design: .serif))
                        .italic(item.italic)
                        .foregroundStyle(.white.opacity(item.opacity))
                        .rotationEffect(.degrees(item.angle))
                        .position(item.point)
                }
            }
        }
        .allowsHitTesting(false)
    }

    private struct Item {
        let text: String
        let size: CGFloat
        let opacity: Double
        let angle: Double
        let italic: Bool
        let point: CGPoint
    }

    /// Vị trí cố định (không nhảy lung tung mỗi lần vẽ lại)
    private func scatter(in size: CGSize) -> [Item] {
        let pool = words.isEmpty ? Vocab.builtIn.map(\.w) : words.map(\.w)
        var seed: UInt64 = 20261210
        func next() -> Double {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return Double(seed >> 33) / Double(1 << 31)
        }
        let count = 28
        return (0..<count).map { i in
            let text = pool[i % pool.count]
            let row = Double(i) / Double(count)
            return Item(
                text: text,
                size: 14 + next() * 26,
                opacity: 0.04 + next() * 0.07,
                angle: (next() - 0.5) * 16,
                italic: next() > 0.6,
                point: CGPoint(x: size.width * (0.08 + next() * 0.84),
                               y: size.height * (0.05 + row * 0.9 + (next() - 0.5) * 0.03))
            )
        }
    }
}
