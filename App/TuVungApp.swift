import SwiftUI
import WidgetKit

@main
struct TuVungApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    @State private var words: [VocabWord] = Vocab.load()
    @State private var status = ""
    @State private var loading = false

    private var current: VocabWord { Vocab.word(for: Date(), in: words) }

    var body: some View {
        NavigationStack {
            List {
                Section("Đang hiện trên màn hình khóa") {
                    WordRow(word: current)
                }
                Section {
                    Button {
                        Task { await update() }
                    } label: {
                        HStack {
                            Label("Cập nhật bộ từ", systemImage: "arrow.clockwise")
                            Spacer()
                            if loading { ProgressView() }
                        }
                    }
                    .disabled(loading)
                    if !status.isEmpty {
                        Text(status).font(.footnote).foregroundStyle(.secondary)
                    }
                }
                Section("Tất cả \(words.count) từ") {
                    ForEach(words, id: \.self) { w in
                        WordRow(word: w)
                    }
                }
                Section {
                    Text("Thêm widget: nhấn giữ màn hình khóa → Tùy chỉnh → Màn hình khóa → chạm ô dưới đồng hồ → chọn Từ Vựng.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Từ Vựng")
            .refreshable { await update() }
            .task { await update() }
        }
    }

    private func update() async {
        loading = true
        let before = words.count
        words = await Vocab.refresh()
        WidgetCenter.shared.reloadAllTimelines()
        loading = false
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        status = "Đã cập nhật lúc \(f.string(from: Date())) · \(words.count) từ"
            + (words.count != before ? " (trước: \(before))" : "")
    }
}

struct WordRow: View {
    let word: VocabWord

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(word.w).font(.headline)
                Spacer()
                if !word.lv.isEmpty {
                    Text(word.lv)
                        .font(.caption.bold())
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color.green.opacity(0.2)))
                }
            }
            Text(word.ipa.isEmpty ? word.vi : "/\(word.ipa)/ · \(word.pos) — \(word.vi)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if !word.ex.isEmpty {
                Text(Vocab.exampleText(word.ex))
                    .font(.footnote)
            }
        }
        .padding(.vertical, 2)
    }
}
