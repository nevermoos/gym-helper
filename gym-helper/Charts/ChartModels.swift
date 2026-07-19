import Foundation

/// 每日数据点（步数 / 活动能量趋势图使用）。
struct DailyStepModel: Identifiable {
    let id = UUID()
    let date: Date
    let count: Int
}

/// 每月数据点（年初至今 / 近一年趋势图使用）。
struct MonthlyStepModel: Identifiable {
    let id = UUID()
    let date: Date
    let count: Int
}
