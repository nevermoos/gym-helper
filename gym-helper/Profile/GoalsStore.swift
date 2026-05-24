import Foundation

/// 目标读写（复用 PersistenceStore，供设置页编辑）。
@MainActor
final class GoalsStore: ObservableObject {
    static let shared = GoalsStore()
    private let store = PersistenceStore.shared

    var exercises: [ExerciseConfig] { ExerciseLibrary.shared.exercises }

    func dailyGoal(for exerciseId: String) -> Int { store.goal(for: exerciseId) }

    func setDailyGoal(_ value: Int, for exerciseId: String) {
        store.setGoal(value, for: exerciseId)
    }

    var weeklyGoal: Int {
        get { store.weeklyGoal }
        set { store.weeklyGoal = newValue }
    }
}
