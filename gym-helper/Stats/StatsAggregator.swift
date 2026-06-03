import Foundation

/// 单运动进度（当前次数 / 目标次数）。
struct ExerciseProgress: Identifiable {
    var id: String { exerciseId }
    let exerciseId: String
    let current: Int
    let goal: Int

    var ratio: Double {
        guard goal > 0 else { return 0 }
        return min(1, Double(current) / Double(goal))
    }
}

/// 本地训练统计聚合（今日 / 本周 / 本月 + 目标进度）。
@MainActor
final class StatsAggregator {
    static func todayProgress() -> [ExerciseProgress] {
        build(from: PersistenceStore.shared.records(for: Date()), scale: 1)
    }

    static func weekProgress() -> [ExerciseProgress] {
        build(from: PersistenceStore.shared.weeklyCounts(), scale: 7)
    }

    static func monthProgress() -> [ExerciseProgress] {
        build(from: PersistenceStore.shared.monthlyCounts(), scale: 30)
    }

    private static func build(from counts: [String: Int], scale: Int) -> [ExerciseProgress] {
        ExerciseLibrary.shared.exercises.map { ex in
            ExerciseProgress(exerciseId: ex.id,
                             current: counts[ex.id] ?? 0,
                             goal: PersistenceStore.shared.goal(for: ex.id) * scale)
        }
    }

    /// 本周训练天数（用于每周天数目标）。
    static func weeklyWorkoutDays() -> (done: Int, goal: Int) {
        let range = Date.weekRange(for: Date())
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        var days = 0
        for (key, record) in PersistenceStore.shared.history.dailyRecords {
            if let d = formatter.date(from: key),
               d >= range.start, d < range.end, !record.exercises.isEmpty {
                days += 1
            }
        }
        return (days, PersistenceStore.shared.weeklyGoal)
    }
}
