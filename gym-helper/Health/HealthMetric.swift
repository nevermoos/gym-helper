import SwiftUI

/// 活动圆环指标模型（能量 / 锻炼 / 站立）。
struct HealthMetric {
    let title: String
    let value: Double
    let goal: Double
    let unit: String
    let color: Color
    let image: String

    var ratio: Double {
        guard goal > 0 else { return 0 }
        return min(1, value / goal)
    }
}
