import SwiftUI
import Combine
import CoreVideo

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
    @Published var showSaveAlert = false

    var saveMessage: String?

    private var counter: ExerciseCounter
    private var lastCount = 0
    private var sessionStartDate: Date?
    private var activeSince: TimeInterval?
    private var elapsed: TimeInterval = 0
    private var cameraActivation: UUID?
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
        let activation = UUID()
        cameraActivation = activation
        cameraManager.onFrame = { [weak self] pixelBuffer in
            let detected = PoseDetector.shared.detect(pixelBuffer)
            let aspectRatio = CGFloat(CVPixelBufferGetWidth(pixelBuffer)) / CGFloat(CVPixelBufferGetHeight(pixelBuffer))
            DispatchQueue.main.async {
                guard let self, self.cameraActivation == activation else { return }
                self.receive(joints: detected, aspectRatio: aspectRatio)
            }
        }
        DispatchQueue.main.async { [weak self] in
            guard let self, self.cameraActivation == activation else { return }
            self.cameraManager.start()
        }
    }

    /// 手动重试开启相机（例如从「无摄像头」或错误状态恢复）。
    func retryCamera() {
        cameraManager.cameraUnavailable = false
        activateCamera()
    }

    /// 离开训练页：停止检测与相机。
    func deactivateCamera() {
        cameraActivation = nil
        cameraManager.onFrame = nil
        cameraManager.stop()
        stop()
        joints = nil
        displayAngle = nil
    }

    // MARK: - 计数控制

    /// 开始 / 停止计数。相机在 activateCamera 中已常开。
    func start() {
        guard !isRunning, cameraManager.isRunning else { return }
        if sessionStartDate == nil { sessionStartDate = Date() }
        counter.clearPose()
        stage = .prepare
        activeSince = ProcessInfo.processInfo.systemUptime
        isRunning = true
    }

    func stop() {
        elapsed = sessionDuration
        activeSince = nil
        isRunning = false
        counter.clearPose()
        stage = .prepare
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
        elapsed = 0
        activeSince = isRunning ? ProcessInfo.processInfo.systemUptime : nil
        sessionStartDate = isRunning ? Date() : nil
    }

    func adjustCount(_ delta: Int) {
        count = max(0, count + delta)
        counter.setCount(count)
        if delta < 0, repTimestamps.count > count {
            repTimestamps.removeLast(repTimestamps.count - count)
        }
        lastCount = count
    }

    func select(_ exercise: ExerciseConfig) {
        guard selectedExercise != exercise else { return }
        selectedExercise = exercise
        resetCounter()
    }

    // MARK: - 帧处理

    /// 每帧调用：计数状态机逐帧推进（保证计数准确）；
    /// 骨架/角度 UI 以约 20fps 限频刷新，避免 30fps 全量重绘造成卡顿。
    private func receive(joints: [PoseJoint?]?, aspectRatio: CGFloat) {
        guard let detected = joints else {
            if self.joints != nil { self.joints = nil }
            if displayAngle != nil { displayAngle = nil }
            counter.clearPose()
            if stage != .prepare { stage = .prepare }
            return
        }

        let angle = counter.count(joints: detected, imageAspectRatio: aspectRatio, counting: isRunning)
        if isRunning {
            let newCount = counter.counter
            if count != newCount { count = newCount }
            if stage != counter.stage { stage = counter.stage }
            if newCount > lastCount {
                for _ in lastCount..<newCount {
                    repTimestamps.append(sessionDuration)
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
        stop()
        let now = Date()
        let start = sessionStartDate ?? now
        let session = WorkoutSession(
            id: UUID().uuidString,
            exerciseId: selectedExercise.id,
            exerciseName: selectedExercise.localizedName,
            start: start,
            end: start.addingTimeInterval(elapsed),
            reps: count,
            repTimestamps: repTimestamps,
            recordedDay: now.dayKey
        )
        do {
            try SessionStore.shared.append(session)
            resetCounter()
            saveMessage = "本次训练已保存"
        } catch {
            saveMessage = "未能保存训练，请重试。"
        }
        showSaveAlert = true
    }

    var sessionDuration: TimeInterval {
        elapsed + (activeSince.map { ProcessInfo.processInfo.systemUptime - $0 } ?? 0)
    }

    var formattedDuration: String {
        let t = max(0, sessionDuration)
        let m = Int(t) / 60
        let s = Int(t) % 60
        return String(format: "%d:%02d", m, s)
    }
}
