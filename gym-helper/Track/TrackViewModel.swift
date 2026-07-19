import Combine
import Foundation

/// 训练页视图模型：协调摄像头采集、姿态识别、计数与本地保存。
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
    }

    func adjustCount(_ delta: Int) {
        count = max(0, count + delta)
        lastCount = count
    }

    func start() {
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

    private func receive(joints: [PoseJoint?]?) {
        guard let joints else { return }
        self.joints = joints
        if let angle = counter.count(joints: joints) {
            displayAngle = angle
            count = counter.counter
            stage = counter.stage
            if counter.counter > lastCount {
                SoundManager.shared.playCount()
                if counter.counter % 10 == 0 { SoundManager.shared.playMilestone() }
                lastCount = counter.counter
            }
        }
    }

    func confirmAndSave() {
        guard count > 0 else {
            saveMessage = "还没有计数，请先开始训练。"
            showSaveAlert = true
            return
        }
        PersistenceStore.shared.addCount(selectedExercise.id, count: count)
        saveMessage = "已保存 \(selectedExercise.localizedName) ×\(count)"
        showSaveAlert = true
    }
}
