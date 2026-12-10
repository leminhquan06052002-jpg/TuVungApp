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
    private var current: VocabWord { Vocab.word(for: Date()) }

    var body: some View {
        NavigationStack {
            List {
                Section("Đang hiện trên màn hình khóa") {
                    WordRow(word: current)
                }
                Section("Tất cả \(Vocab.all.count) từ") {
                    ForEach(Vocab.all, id: \.self) { w in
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
            .toolbar {
                Button("Làm mới widget") {
                    WidgetCenter.shared.reloadAllTimelines()
                }
            }
        }
    }
}

struct WordRow: View {
    let word: VocabWord

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(word.w).font(.headline)
                Spacer()
                Text(word.lv)
                    .font(.caption.bold())
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(Color.green.opacity(0.2)))
            }
            Text("/\(word.ipa)/ · \(word.pos) — \(word.vi)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(Vocab.exampleText(word.ex))
                .font(.footnote)
        }
        .padding(.vertical, 2)
    }
}
