import Combine
import Foundation

/// 训练页视图模型：协调摄像头采集、姿态识别、计数与“记录动作”（本地 + 健康 App + 会话历史）。
@MainActor
final class TrackViewModel: ObservableObject {
    let cameraManager = CameraManager()
    private var counter: ExerciseCounter = ExerciseCounter(config: .placeholder)
    private var cancellable: AnyCancellable?

    @Published var exercises: [ExerciseConfig] = []
    @Published var selectedExercise: ExerciseConfig = .placeholder
    @Published var count: Int = 0
    @Published var stage: ExerciseCounter.Stage = .prepare
    @Published var displayAngle: Double?
    @Published var joints: [PoseJoint?]?
    @Published var isRunning = false
    @Published var saveMessage: String?
    @Published var showSaveAlert = false
    @Published var soundEnabled = true

    /// 当前会话的开始时间与每次动作完成的时间戳（相对开始秒数）。
    private(set) var sessionStartDate: Date?
    private(set) var repTimestamps: [TimeInterval] = []

    private var lastCount = 0

    init() {
        let library = ExerciseLibrary.shared
        let initial = library.exercises.first ?? ExerciseConfig.placeholder
        exercises = library.exercises
        selectedExercise = initial
        counter = ExerciseCounter(config: initial)
        // 转发 CameraManager 的 @Published 变化，使本视图能响应摄像头权限状态。
        cancellable = cameraManager.objectWillChange.sink { [weak self] in
            self?.objectWillChange.send()
        }
    }

    func select(_ exercise: ExerciseConfig) {
        selectedExercise = exercise
        resetCounter()
    }

    func resetCounter() {
        counter = ExerciseCounter(config: selectedExercise)
        count = 0
        lastCount = 0
        stage = .prepare
        displayAngle = nil
        joints = nil
        repTimestamps = []
        sessionStartDate = Date()
    }

    func adjustCount(_ delta: Int) {
        count = max(0, count + delta)
        lastCount = count
    }

    func start() {
        sessionStartDate = Date()
        repTimestamps = []
        cameraManager.onFrame = { [weak self] pixelBuffer in
            let detected = PoseDetector.shared.detect(pixelBuffer)
            DispatchQueue.main.async {
                self?.receive(joints: detected)
            }
        }
        cameraManager.start()
        isRunning = true
    }

    func stop() {
        cameraManager.stop()
        isRunning = false
        cameraManager.onFrame = nil
    }

    func switchCamera() {
        cameraManager.switchCamera()
    }

    private func receive(joints: [PoseJoint?]?) {
        guard let joints else { return }
        self.joints = joints
        if let angle = counter.count(joints: joints) {
            displayAngle = angle
            let newCount = counter.counter
            count = newCount
            stage = counter.stage
            if newCount > lastCount {
                for _ in lastCount..<newCount {
                    if let start = sessionStartDate {
                        repTimestamps.append(Date().timeIntervalSince(start))
                    }
                }
                if soundEnabled {
                    SoundManager.shared.playCount()
                    if newCount % 10 == 0 { SoundManager.shared.playMilestone() }
                }
                lastCount = newCount
            }
        }
    }

    /// 结束训练并把本次记录写入：本地每日累计 + 健康 App（如已授权）+ 本地会话历史。
    func confirmAndSave() {
        guard count > 0 else {
            saveMessage = "还没有计数，请先开始训练。"
            showSaveAlert = true
            return
        }

        PersistenceStore.shared.addCount(selectedExercise.id, count: count)

        let exercise = selectedExercise
        let reps = count
        let start = sessionStartDate ?? Date()
        let end = Date()
        let duration = max(0, end.timeIntervalSince(start))
        let calories = exercise.estimatedCalories(duration: duration)

        Task {
            if HealthManager.shared.isAuthorized {
                await HealthManager.shared.saveWorkout(
                    exerciseId: exercise.id,
                    title: exercise.localizedName,
                    start: start,
                    end: end,
                    duration: duration,
                    reps: reps,
                    calories: calories
                )
            }
            let session = WorkoutSession(
                id: UUID().uuidString,
                exerciseId: exercise.id,
                exerciseName: exercise.localizedName,
                start: start,
                end: end,
                reps: reps,
                repTimestamps: repTimestamps
            )
            SessionStore.shared.append(session)
        }

        saveMessage = "已保存 \(exercise.localizedName) ×\(reps)"
        showSaveAlert = true
        stop()
    }
}
