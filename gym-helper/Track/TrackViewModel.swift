import SwiftUI
import Combine

@MainActor
final class TrackViewModel: ObservableObject {
    @Published var exercises: [ExerciseConfig]
    @Published var selectedExercise: ExerciseConfig

    @Published var isRunning = false          // 是否处于计数中
    @Published var count = 0
    @Published var stage: ExerciseCounter.Stage = .prepare
    @Published var displayAngle: Double?       // 当前动作实时角度（未计数时也显示）
    @Published var joints: [PoseJoint?]?       // 最近一次检测到的人体关键点

    @Published var soundEnabled = true
    @Published var selectedDate = Date()
    @Published var showSaveAlert = false

    var saveMessage: String?

    private var counter: ExerciseCounter
    private var lastCount = 0
    private var sessionStartDate: Date?
    private var repTimestamps: [TimeInterval] = []
    /// 上次骨架 UI 刷新时间（限频用）。
    private var lastUIRefresh = Date.distantPast

    let cameraManager = CameraManager()

    init() {
        let library = ExerciseLibrary.shared
        let exercises = library.exercises
        let exercise = exercises.first ?? ExerciseConfig.placeholder
        self.exercises = exercises
        self.selectedExercise = exercise
        self.counter = ExerciseCounter(config: exercise)
        cameraManager.objectWillChange
            .sink { [weak self] in self?.objectWillChange.send() }
            .store(in: &cancellables)
    }

    private var cancellables: [AnyCancellable] = []

    // MARK: - 相机生命周期

    /// 进入训练页：开启相机并保持实时姿态检测，使预览与骨骼叠加随时可见。
    func activateCamera() {
        cameraManager.onFrame = { [weak self] pixelBuffer in
            let detected = PoseDetector.shared.detect(pixelBuffer)
            DispatchQueue.main.async {
                self?.receive(joints: detected)
            }
        }
        // 稍延一拍再发起权限请求，确保视图已完全呈现，
        // 避免个别场景下系统授权框无法弹出。
        DispatchQueue.main.async { [weak self] in
            self?.cameraManager.start()
        }
    }

    /// 手动重试开启相机（例如从「无摄像头」或错误状态恢复）。
    func retryCamera() {
        cameraManager.cameraUnavailable = false
        activateCamera()
    }

    /// 离开训练页：停止检测与相机。
    func deactivateCamera() {
        cameraManager.onFrame = nil
        cameraManager.stop()
    }

    // MARK: - 计数控制

    /// 开始 / 停止计数。相机在 activateCamera 中已常开。
    func start() {
        sessionStartDate = Date()
        repTimestamps = []
        counter = ExerciseCounter(config: selectedExercise)
        count = 0
        lastCount = 0
        stage = .prepare
        displayAngle = nil
        isRunning = true
    }

    func stop() {
        isRunning = false
    }

    func toggle() {
        isRunning ? stop() : start()
    }

    func switchCamera() {
        cameraManager.switchCamera()
    }

    func resetCounter() {
        counter = ExerciseCounter(config: selectedExercise)
        count = 0
        lastCount = 0
        stage = .prepare
        displayAngle = nil
        joints = nil
        repTimestamps = []
        if isRunning {
            sessionStartDate = Date()
        }
    }

    func adjustCount(_ delta: Int) {
        count = max(0, count + delta)
        counter.setCount(count)
        lastCount = count
    }

    func select(_ exercise: ExerciseConfig) {
        selectedExercise = exercise
        counter = ExerciseCounter(config: exercise)
        count = 0
        lastCount = 0
        stage = .prepare
        displayAngle = nil
        joints = nil
        repTimestamps = []
        if isRunning {
            sessionStartDate = Date()
        }
    }

    // MARK: - 帧处理

    /// 每帧调用：计数状态机逐帧推进（保证计数准确）；
    /// 骨架/角度 UI 以约 20fps 限频刷新，避免 30fps 全量重绘造成卡顿。
    private func receive(joints: [PoseJoint?]?) {
        guard let detected = joints else {
            // 立即清空骨架（从「有人」到「无人」的切换需要即时反馈）。
            if self.joints != nil { self.joints = nil }
            return
        }

        var angle: Double?
        if let a = counter.count(joints: detected, counting: isRunning) {
            angle = a
            if isRunning {
                let newCount = counter.counter
                if count != newCount { count = newCount }
                if stage != counter.stage { stage = counter.stage }
                if newCount > lastCount {
                    for _ in lastCount..<newCount {
                        if let start = sessionStartDate {
                            repTimestamps.append(Date().timeIntervalSince(start))
                        }
                    }
                    if soundEnabled {
                        SoundManager.shared.playCount()
                        if newCount % 10 == 0 {
                            SoundManager.shared.playMilestone()
                        }
                    }
                    lastCount = newCount
                }
            }
        }

        // 骨架恢复（从 nil 到有值）时立即刷新；否则限频到 ~20fps。
        let now = Date()
        if self.joints == nil || now.timeIntervalSince(lastUIRefresh) >= 0.05 {
            lastUIRefresh = now
            self.joints = detected
            self.displayAngle = angle
        }
    }

    // MARK: - 保存

    func confirmAndSave() {
        guard count > 0 else {
            saveMessage = "请先完成至少一次动作再保存"
            showSaveAlert = true
            return
        }
        let session = WorkoutSession(
            id: UUID().uuidString,
            exerciseId: selectedExercise.id,
            exerciseName: selectedExercise.localizedName,
            start: sessionStartDate ?? Date(),
            end: Date(),
            reps: count,
            repTimestamps: repTimestamps
        )
        SessionStore.shared.append(session)
        PersistenceStore.shared.addCount(selectedExercise.id, count: count, date: selectedDate)
        stop()
    }

    var sessionDuration: TimeInterval {
        guard let start = sessionStartDate else { return 0 }
        return Date().timeIntervalSince(start)
    }

    var formattedDuration: String {
        let t = max(0, sessionDuration)
        let m = Int(t) / 60
        let s = Int(t) % 60
        return String(format: "%d:%02d", m, s)
    }
}
