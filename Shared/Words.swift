import Foundation
import CryptoKit

struct VocabWord: Codable, Hashable {
    let w: String    // từ tiếng Anh
    let ipa: String  // phiên âm IPA giọng Mỹ (không cần dấu / /)
    let pos: String  // loại từ
    let vi: String   // nghĩa tiếng Việt
    let lv: String   // cấp độ A1–C2
    let ex: String   // câu ví dụ, bọc từ cần in đậm bằng *...*

    init(w: String, ipa: String, pos: String, vi: String, lv: String, ex: String) {
        self.w = w; self.ipa = ipa; self.pos = pos; self.vi = vi; self.lv = lv; self.ex = ex
    }

    // Cho phép file words.json thiếu vài trường (chỉ bắt buộc w và vi)
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        w = try c.decode(String.self, forKey: .w)
        vi = try c.decode(String.self, forKey: .vi)
        ipa = (try? c.decodeIfPresent(String.self, forKey: .ipa)) ?? ""
        pos = (try? c.decodeIfPresent(String.self, forKey: .pos)) ?? ""
        lv = (try? c.decodeIfPresent(String.self, forKey: .lv)) ?? ""
        ex = (try? c.decodeIfPresent(String.self, forKey: .ex)) ?? ""
    }
}

enum Vocab {
    /// Nhịp đổi từ mặc định (phút); người dùng chỉnh trong cài đặt widget
    static let defaultInterval = 1

    /// Bộ từ đã mã hóa trên GitHub (bản gốc nằm trong repo riêng tư tuvungapp-words).
    static let remoteURL = URL(string: "https://raw.githubusercontent.com/leminhquan06052002-jpg/tuvungapp/main/words.enc")!

    /// Danh sách dự phòng khi chưa tải được file
    static let builtIn: [VocabWord] = [
        VocabWord(w: "bakery", ipa: "ˈbeɪkɚi", pos: "danh từ", vi: "tiệm bánh", lv: "A1", ex: "I buy bread from the *bakery*."),
        VocabWord(w: "umbrella", ipa: "ʌmˈbrɛlə", pos: "danh từ", vi: "cái ô, cái dù", lv: "A1", ex: "Take an *umbrella*, it might rain."),
        VocabWord(w: "neighbor", ipa: "ˈneɪbɚ", pos: "danh từ", vi: "hàng xóm", lv: "A1", ex: "My *neighbor* has a small dog."),
        VocabWord(w: "borrow", ipa: "ˈbɑːroʊ", pos: "động từ", vi: "mượn", lv: "A2", ex: "Can I *borrow* your pen?"),
        VocabWord(w: "crowded", ipa: "ˈkraʊdɪd", pos: "tính từ", vi: "đông đúc", lv: "A2", ex: "The market is *crowded* on Sundays."),
        VocabWord(w: "recipe", ipa: "ˈrɛsəpi", pos: "danh từ", vi: "công thức nấu ăn", lv: "A2", ex: "This *recipe* needs two eggs."),
        VocabWord(w: "delay", ipa: "dɪˈleɪ", pos: "danh từ", vi: "sự chậm trễ", lv: "B1", ex: "There was a long *delay* at the airport."),
        VocabWord(w: "afford", ipa: "əˈfɔːrd", pos: "động từ", vi: "đủ khả năng (chi trả)", lv: "B1", ex: "I can't *afford* a new phone yet."),
        VocabWord(w: "habit", ipa: "ˈhæbɪt", pos: "danh từ", vi: "thói quen", lv: "B1", ex: "Reading before bed is a good *habit*."),
        VocabWord(w: "convenient", ipa: "kənˈviːniənt", pos: "tính từ", vi: "tiện lợi", lv: "B1", ex: "The shop is very *convenient* for me."),
        VocabWord(w: "reluctant", ipa: "rɪˈlʌktənt", pos: "tính từ", vi: "miễn cưỡng", lv: "B2", ex: "He was *reluctant* to leave the party."),
        VocabWord(w: "cozy", ipa: "ˈkoʊzi", pos: "tính từ", vi: "ấm cúng", lv: "B2", ex: "We found a *cozy* café near the lake.")
    ]

    private static var cacheURL: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("words.json")
    }

    private static func decode(_ data: Data) -> [VocabWord]? {
        guard let words = try? JSONDecoder().decode([VocabWord].self, from: data), !words.isEmpty else { return nil }
        return words
    }

    /// Giải mã AES-256-GCM (khóa được chèn lúc build từ secret WORDS_KEY)
    private static func decrypt(_ data: Data) -> Data? {
        guard let keyData = Data(base64Encoded: Secret.wordsKey),
              let box = try? AES.GCM.SealedBox(combined: data) else { return nil }
        return try? AES.GCM.open(box, using: SymmetricKey(data: keyData))
    }

    /// Danh sách đã lưu trên máy (hoặc danh sách dự phòng)
    static func load() -> [VocabWord] {
        if let data = try? Data(contentsOf: cacheURL), let words = decode(data) { return words }
        return builtIn
    }

    /// Tải danh sách mới nhất từ GitHub, lưu lại; lỗi mạng thì dùng bản đã lưu
    static func refresh() async -> [VocabWord] {
        let req = URLRequest(url: remoteURL, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 10)
        if case let (data, resp)? = try? await URLSession.shared.data(for: req),
           (resp as? HTTPURLResponse)?.statusCode == 200,
           let plain = decrypt(data),
           let words = decode(plain) {
            try? plain.write(to: cacheURL, options: .atomic)
            return words
        }
        return load()
    }

    static func slot(for date: Date, interval: Int) -> Int {
        Int(date.timeIntervalSince1970) / (max(interval, 1) * 60)
    }

    private static func gcd(_ a: Int, _ b: Int) -> Int { b == 0 ? a : gcd(b, a % b) }

    /// Xáo trộn cố định theo thời gian: hai widget cùng một phút luôn ra cùng một từ
    static func word(for date: Date, in words: [VocabWord], interval: Int) -> VocabWord {
        if words.isEmpty { return builtIn[0] }
        let n = words.count
        var a = 7919
        while gcd(a, n) != 1 { a += 2 }
        let idx = (slot(for: date, interval: interval) * a + 17) % n
        return words[idx]
    }

    /// Loại từ viết tắt cho widget: "tính từ, danh từ" -> "adj, n"
    static func shortPOS(_ pos: String) -> String {
        let map = ["danh từ": "n", "động từ": "v", "tính từ": "adj", "trạng từ": "adv",
                   "giới từ": "prep", "liên từ": "conj", "đại từ": "pron", "thán từ": "excl",
                   "hạn định từ": "det", "số từ": "num", "động từ khuyết thiếu": "modal v"]
        return pos.components(separatedBy: ", ").map { map[$0] ?? $0 }.joined(separator: ", ")
    }

    /// Câu ví dụ, phần trong *...* in đậm
    static func exampleText(_ ex: String) -> AttributedString {
        let md = ex.replacingOccurrences(of: "*", with: "**")
        if let s = try? AttributedString(markdown: md) { return s }
        return AttributedString(ex.replacingOccurrences(of: "*", with: ""))
    }
}
