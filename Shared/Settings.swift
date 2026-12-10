import AppIntents
import WidgetKit

/// Các lựa chọn thời gian đổi từ
enum ChangeInterval: Int, AppEnum {
    case m1 = 1, m5 = 5, m10 = 10, m15 = 15, m30 = 30, m60 = 60

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Thời gian đổi từ"
    static var caseDisplayRepresentations: [ChangeInterval: DisplayRepresentation] = [
        .m1: "1 phút",
        .m5: "5 phút",
        .m10: "10 phút",
        .m15: "15 phút",
        .m30: "30 phút",
        .m60: "1 giờ"
    ]
}

/// Cài đặt hiện ra khi chạm vào widget ở chế độ chỉnh sửa màn hình khóa
struct VocabSettingsIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Cài đặt Từ Vựng"
    static var description = IntentDescription("Chọn bao lâu thì đổi sang từ mới. Đặt giống nhau cho cả 2 widget để chúng luôn cùng một từ.")

    @Parameter(title: "Đổi từ sau", default: .m1)
    var interval: ChangeInterval
}

/// Cài đặt chọn trong app, chia sẻ sang widget qua App Group.
/// Nếu App Group không hoạt động (một số cách ký app miễn phí), widget dùng cài đặt riêng của nó.
enum SharedSettings {
    static let groupID = "group.com.minhquan.tuvung"
    private static let key = "intervalMinutes"

    /// App Group có thực sự dùng được không
    static var isAvailable: Bool {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupID) != nil
    }

    private static var store: UserDefaults? {
        isAvailable ? UserDefaults(suiteName: groupID) : nil
    }

    /// Nhịp đổi từ chọn trong app (nil nếu chưa chọn hoặc không chia sẻ được)
    static var interval: Int? {
        get {
            guard let v = store?.integer(forKey: key), v > 0 else { return nil }
            return v
        }
        set {
            if let v = newValue { store?.set(v, forKey: key) } else { store?.removeObject(forKey: key) }
        }
    }
}
