import Foundation

/// 单日训练记录：运动 id → 次数（沿用 Good-GYM 的「当日累加」语义）。
struct DailyWorkoutRecord: Codable, Equatable {
    var exercises: [String: Int]
}

/// 训练历史：日期(yyyy-MM-dd) → 当日记录。
struct WorkoutHistory: Codable {
    var dailyRecords: [String: DailyWorkoutRecord]
    var lastUpdated: String?
}
