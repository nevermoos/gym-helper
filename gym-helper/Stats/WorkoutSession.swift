import Foundation

/// 一次训练会话的完整记录（对应“记录动作”数据模型）。
/// 除总次数外，还保存每次动作完成的时间戳（相对会话开始的秒数），
/// 可用于绘制训练节奏曲线、统计等。
struct WorkoutSession: Codable, Identifiable, Equatable {
    let id: String
    let exerciseId: String
    let exerciseName: String
    let start: Date
    let end: Date
    let reps: Int
    /// 每次动作完成时刻（相对 start 的秒数）。
    let repTimestamps: [TimeInterval]
    /// New sessions are counted directly. Legacy sessions already exist in the daily totals.
    var recordedDay: String? = nil

    var duration: TimeInterval { end.timeIntervalSince(start) }

    var durationText: String {
        let total = Int(duration)
        let m = total / 60
        let s = total % 60
        return m > 0 ? "\(m)分\(s)秒" : "\(s)秒"
    }
}

/// 本地会话存储：把训练会话追加写入 `workout_sessions.json`，供“统计/记录”页面与趋势图使用。
@MainActor
final class SessionStore {
    static let shared = SessionStore()

    @Published private(set) var sessions: [WorkoutSession] = []

    private let fileURL: URL

    init() {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        fileURL = dir.appendingPathComponent("workout_sessions.json")
        load()
    }

    func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([WorkoutSession].self, from: data) else {
            sessions = []
            return
        }
        sessions = decoded
    }

    func append(_ session: WorkoutSession) throws {
        try persist([session] + sessions)
    }

    func session(for exerciseId: String) -> [WorkoutSession] {
        sessions.filter { $0.exerciseId == exerciseId }
    }

    /// 清除全部本地训练会话记录。
    func clearAll() {
        try? persist([])
    }

    /// 最近 N 条会话。
    var recent: [WorkoutSession] {
        Array(sessions.prefix(20))
    }

    private func persist(_ updated: [WorkoutSession]) throws {
        let data = try JSONEncoder().encode(updated)
        try data.write(to: fileURL, options: .atomic)
        sessions = updated
    }
}
