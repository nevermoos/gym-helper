import Foundation

/// 训练目标：每日各运动次数 + 每周训练天数。
struct WorkoutGoals: Codable {
    var daily: [String: Int]
    var weekly: [String: Int]
}
