import Foundation

/// 运动库：加载 exercises.json 并提供运动列表。
final class ExerciseLibrary {
    static let shared = ExerciseLibrary()

    let exercises: [ExerciseConfig]

    private init() {
        guard let url = Bundle.main.url(forResource: "exercises", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let raw = try? JSONDecoder().decode([String: ExerciseConfig].self, from: data) else {
            self.exercises = []
            return
        }
        self.exercises = raw
            .sorted { $0.key < $1.key }
            .map { key, value in
                var config = value
                config.id = key
                return config
            }
    }

    func exercise(withId id: String) -> ExerciseConfig? {
        exercises.first { $0.id == id }
    }
}
