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

    @Parameter(title: "Đổi từ sau", default: .m5)
    var interval: ChangeInterval
}
