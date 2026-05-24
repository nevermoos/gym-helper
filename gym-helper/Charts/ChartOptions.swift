import Foundation

/// 趋势图时间范围。
enum ChartRange: String, CaseIterable, Identifiable {
    case oneWeek = "1周"
    case oneMonth = "1月"
    case threeMonths = "3月"
    case ytd = "年初"
    case oneYear = "1年"
    var id: String { rawValue }
    var isMonthly: Bool { self == .ytd || self == .oneYear }
}

/// 趋势图指标。
enum ChartMetric: String, CaseIterable, Identifiable {
    case steps = "步数"
    case energy = "活动能量"
    var id: String { rawValue }
}
