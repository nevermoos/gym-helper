import SwiftUI

/// 锻炼记录模型（来自 HealthKit 锻炼样本）。
struct Workout: Identifiable, Hashable {
    let id = UUID()
    let title: String
    let image: String
    let tintColor: Color
    let duration: String
    let date: Date
    let calories: String
}
