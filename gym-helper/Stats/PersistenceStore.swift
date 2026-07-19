import Foundation

/// 本地 JSON 持久化（复用 Good-GYM 的「当日累加」语义，零额外依赖）。
final class PersistenceStore {
    static let shared = PersistenceStore()

    private(set) var history: WorkoutHistory
    private(set) var goals: WorkoutGoals

    private init() {
        self.history = Self.load(WorkoutHistory.self, file: "workout_history.json")
            ?? WorkoutHistory(dailyRecords: [:], lastUpdated: nil)
        self.goals = Self.load(WorkoutGoals.self, file: "workout_goals.json")
            ?? WorkoutGoals(daily: [:], weekly: ["total_workouts": 4])
    }

    private static func documentsURL(_ name: String) -> URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(name)
    }

    private static func load<T: Codable>(_ type: T.Type, file: String) -> T? {
        let url = documentsURL(file)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    private func save<T: Codable>(_ value: T, file: String) {
        let url = Self.documentsURL(file)
        guard let data = try? JSONEncoder().encode(value) else { return }
        try? data.write(to: url)
    }

    // MARK: - 历史

    func addCount(_ exerciseId: String, count: Int, date: Date = Date()) {
        let key = date.dayKey
        var day = history.dailyRecords[key] ?? DailyWorkoutRecord(exercises: [:])
        day.exercises[exerciseId] = (day.exercises[exerciseId] ?? 0) + count
        history.dailyRecords[key] = day
        history.lastUpdated = key
        save(history, file: "workout_history.json")
    }

    func records(for date: Date) -> [String: Int] {
        history.dailyRecords[date.dayKey]?.exercises ?? [:]
    }

    func weeklyCounts(ending date: Date = Date()) -> [String: Int] {
        let range = Date.weekRange(for: date)
        return aggregate(from: range.start, to: range.end)
    }

    func monthlyCounts(ending date: Date = Date()) -> [String: Int] {
        let range = Date.monthRange(for: date)
        return aggregate(from: range.start, to: range.end)
    }

    private func aggregate(from start: Date, to end: Date) -> [String: Int] {
        var result: [String: Int] = [:]
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        for (key, record) in history.dailyRecords {
            guard let d = formatter.date(from: key), d >= start, d < end else { continue }
            for (exercise, count) in record.exercises {
                result[exercise, default: 0] += count
            }
        }
        return result
    }

    // MARK: - 目标

    func goal(for exerciseId: String) -> Int {
        goals.daily[exerciseId] ?? 0
    }

    func setGoal(_ value: Int, for exerciseId: String) {
        goals.daily[exerciseId] = max(0, value)
        save(goals, file: "workout_goals.json")
    }

    var weeklyGoal: Int {
        get { goals.weekly["total_workouts"] ?? 0 }
        set {
            goals.weekly["total_workouts"] = max(0, newValue)
            save(goals, file: "workout_goals.json")
        }
    }
}
