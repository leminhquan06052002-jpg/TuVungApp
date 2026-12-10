import Foundation

struct VocabWord: Codable, Hashable {
    let w: String    // từ tiếng Anh
    let ipa: String  // phiên âm
    let pos: String  // loại từ
    let vi: String   // nghĩa tiếng Việt
    let lv: String   // cấp độ A1–C2
    let ex: String   // câu ví dụ, bọc từ cần in đậm bằng *...*
}

enum Vocab {
    /// Bao nhiêu phút đổi một từ
    static let intervalMinutes = 1

    static let all: [VocabWord] = [
        VocabWord(w: "bakery", ipa: "bấy-cơ-ri", pos: "danh từ", vi: "tiệm bánh", lv: "A1", ex: "I buy bread from the *bakery*."),
        VocabWord(w: "umbrella", ipa: "âm-bre-lơ", pos: "danh từ", vi: "cái ô, cái dù", lv: "A1", ex: "Take an *umbrella*, it might rain."),
        VocabWord(w: "neighbour", ipa: "nây-bơ", pos: "danh từ", vi: "hàng xóm", lv: "A1", ex: "My *neighbour* has a small dog."),
        VocabWord(w: "borrow", ipa: "bo-râu", pos: "động từ", vi: "mượn", lv: "A2", ex: "Can I *borrow* your pen?"),
        VocabWord(w: "crowded", ipa: "krao-địt", pos: "tính từ", vi: "đông đúc", lv: "A2", ex: "The market is *crowded* on Sundays."),
        VocabWord(w: "recipe", ipa: "re-xơ-pi", pos: "danh từ", vi: "công thức nấu ăn", lv: "A2", ex: "This *recipe* needs two eggs."),
        VocabWord(w: "delay", ipa: "đi-lây", pos: "danh từ", vi: "sự chậm trễ", lv: "B1", ex: "There was a long *delay* at the airport."),
        VocabWord(w: "afford", ipa: "ơ-pho", pos: "động từ", vi: "đủ khả năng (chi trả)", lv: "B1", ex: "I can't *afford* a new phone yet."),
        VocabWord(w: "habit", ipa: "ha-bít", pos: "danh từ", vi: "thói quen", lv: "B1", ex: "Reading before bed is a good *habit*."),
        VocabWord(w: "convenient", ipa: "cơn-vi-ni-ần", pos: "tính từ", vi: "tiện lợi", lv: "B1", ex: "The shop is very *convenient* for me."),
        VocabWord(w: "reluctant", ipa: "ri-lắc-tần", pos: "tính từ", vi: "miễn cưỡng", lv: "B2", ex: "He was *reluctant* to leave the party."),
        VocabWord(w: "cozy", ipa: "câu-zi", pos: "tính từ", vi: "ấm cúng", lv: "B2", ex: "We found a *cozy* café near the lake.")
    ]

    static func slot(for date: Date) -> Int {
        Int(date.timeIntervalSince1970) / (intervalMinutes * 60)
    }

    private static func gcd(_ a: Int, _ b: Int) -> Int { b == 0 ? a : gcd(b, a % b) }

    /// Xáo trộn cố định theo thời gian: hai widget cùng một phút luôn ra cùng một từ
    static func word(for date: Date) -> VocabWord {
        let n = all.count
        var a = 7919
        while gcd(a, n) != 1 { a += 2 }
        let idx = (slot(for: date) * a + 17) % n
        return all[idx]
    }

    /// Số vạch tiến độ sáng (1–5)
    static func filled(for date: Date) -> Int { slot(for: date) % 5 + 1 }

    /// Câu ví dụ, phần trong *...* in đậm
    static func exampleText(_ ex: String) -> AttributedString {
        let md = ex.replacingOccurrences(of: "*", with: "**")
        if let s = try? AttributedString(markdown: md) { return s }
        return AttributedString(ex.replacingOccurrences(of: "*", with: ""))
    }
}
