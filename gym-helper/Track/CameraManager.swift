import AVFoundation
import SwiftUI

/// 相机采集管理：负责权限请求、会话配置、预览绑定与运行时自恢复。
///
/// 关键约定：
/// 1. 权限状态由本类统一对外暴露（`isAuthorized` / `authorizationDenied`），
///    未授权时绝不直接 `startRunning()`。
/// 2. `previewLayer.session` 必须在 **主线程** 绑定，且在 `startRunning()` 之前完成，
///    否则预览黑屏。
/// 3. 监听会话运行时错误与打断结束通知并自动重启，避免预览永久黑屏。
/// 4. 无可用摄像头（如模拟器）时设置 `cameraUnavailable`，由 UI 明确提示，
///    而不是静默黑屏。
final class CameraManager: NSObject, ObservableObject {
    let session = AVCaptureSession()
    let previewLayer = AVCaptureVideoPreviewLayer()

    private let videoOutput = AVCaptureVideoDataOutput()
    private let sessionQueue = DispatchQueue(label: "com.gymhelper.camera.session")
    private let outputQueue = DispatchQueue(label: "com.gymhelper.camera.output")

    /// 每帧回调（在 outputQueue 后台线程执行），参数为采样缓冲区中的像素缓冲。
    private let frameLock = NSLock()
    private var frameHandler: ((CVPixelBuffer) -> Void)?
    var onFrame: ((CVPixelBuffer) -> Void)? {
        get { frameLock.withLock { frameHandler } }
        set { frameLock.withLock { frameHandler = newValue } }
    }

    /// 相机权限是否已授予。
    @Published var isAuthorized = false
    /// 权限被明确拒绝或限制（需要引导用户去系统设置开启）。
    @Published var authorizationDenied = false
    /// 采集会话是否正在运行（决定是否显示预览画面）。
    @Published var isRunning = false
    /// 找不到可用摄像头（例如模拟器）。此时无法显示画面。
    @Published var cameraUnavailable = false

    private(set) var cameraPosition: AVCaptureDevice.Position = .front
    private var currentInput: AVCaptureDeviceInput?
    /// 「应当处于运行状态」标记：用于运行时错误/打断后的自动恢复判断。
    private var shouldRun = false // sessionQueue
    private var wantsCapture = false // main queue

    override init() {
        super.init()
        previewLayer.videoGravity = .resizeAspectFill
        let nc = NotificationCenter.default
        nc.addObserver(self,
                       selector: #selector(handleRuntimeError(_:)),
                       name: .AVCaptureSessionRuntimeError,
                       object: session)
        nc.addObserver(self,
                       selector: #selector(handleInterruptionEnded(_:)),
                       name: .AVCaptureSessionInterruptionEnded,
                       object: session)
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - 运行时自恢复

    /// 会话运行出错（被电话/其他 App 抢占等）：在 sessionQueue 上自动重启，防止预览永久黑屏。
    @objc private func handleRuntimeError(_ notification: Notification) {
        sessionQueue.async { [weak self] in
            guard let self, self.shouldRun, !self.session.isRunning else { return }
            self.session.startRunning()
        }
    }

    /// 打断结束（如通话结束、切回前台）：自动恢复采集。
    @objc private func handleInterruptionEnded(_ notification: Notification) {
        sessionQueue.async { [weak self] in
            guard let self, self.shouldRun, !self.session.isRunning else { return }
            self.session.startRunning()
        }
    }

    // MARK: - 权限

    /// 当前相机权限状态。
    private static var permissionStatus: AVAuthorizationStatus {
        AVCaptureDevice.authorizationStatus(for: .video)
    }

    /// 尝试开启相机：未授权时先弹系统权限框，授权后再配置并运行会话。
    /// 任何权限状态下都应安全返回，并同步刷新对外暴露的状态。
    func start() {
        wantsCapture = true
        authorizationDenied = false
        switch Self.permissionStatus {
        case .authorized:
            isAuthorized = true
            bindPreviewAndRun()
        case .notDetermined:
            // 首次进入：弹系统授权框。
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    guard let self, self.wantsCapture else { return }
                    self.isAuthorized = granted
                    if granted {
                        self.bindPreviewAndRun()
                    } else {
                        self.authorizationDenied = true
                    }
                }
            }
        case .denied, .restricted:
            isAuthorized = false
            authorizationDenied = true
        @unknown default:
            isAuthorized = false
            authorizationDenied = true
        }
    }

    func stop() {
        wantsCapture = false
        sessionQueue.async { [weak self] in
            guard let self else { return }
            self.shouldRun = false
            if self.session.isRunning {
                self.session.stopRunning()
            }
            let running = self.session.isRunning
            DispatchQueue.main.async {
                self.isRunning = running
            }
        }
    }

    /// 切换前后摄像头：重建输入并重启会话，保留预览层。
    func switchCamera() {
        sessionQueue.async { [weak self] in
            guard let self, self.shouldRun else { return }
            let previous = self.cameraPosition
            self.cameraPosition = previous == .front ? .back : .front
            if !self.configureSession() {
                self.cameraPosition = previous
                _ = self.configureSession()
            }
            self.startConfiguredSession()
        }
    }

    private func bindPreviewAndRun() {
        if previewLayer.session !== session { previewLayer.session = session }
        sessionQueue.async { [weak self] in
            guard let self else { return }
            self.shouldRun = true
            if self.currentInput == nil { _ = self.configureSession() }
            self.startConfiguredSession()
        }
    }

    private func startConfiguredSession() {
        if shouldRun, currentInput != nil, !session.isRunning { session.startRunning() }
        let running = session.isRunning
        let isFrontCamera = cameraPosition == .front
        DispatchQueue.main.async { [weak self] in
            guard let self, self.wantsCapture else { return }
            if let connection = self.previewLayer.connection {
                if connection.isVideoRotationAngleSupported(90) { connection.videoRotationAngle = 90 }
                if connection.isVideoMirroringSupported {
                    connection.automaticallyAdjustsVideoMirroring = false
                    connection.isVideoMirrored = isFrontCamera
                }
            }
            self.isRunning = running
            self.cameraUnavailable = !running
        }
    }

    /// 配置采集会话：设置分辨率、输入、输出与画面方向。仅在 sessionQueue 上调用。
    private func configureSession() -> Bool {
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: cameraPosition),
              let input = try? AVCaptureDeviceInput(device: device) else { return false }

        session.beginConfiguration()
        defer { session.commitConfiguration() }
        session.sessionPreset = .vga640x480
        let previousInput = currentInput
        if let previousInput { session.removeInput(previousInput) }
        guard session.canAddInput(input) else {
            if let previousInput { session.addInput(previousInput) }
            return false
        }
        session.addInput(input)
        currentInput = input

        videoOutput.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        videoOutput.alwaysDiscardsLateVideoFrames = true
        videoOutput.setSampleBufferDelegate(self, queue: outputQueue)
        if !session.outputs.contains(videoOutput), session.canAddOutput(videoOutput) {
            session.addOutput(videoOutput)
        }

        if let connection = videoOutput.connection(with: .video) {
            // 竖屏画面：iOS 17+ 优先用 videoRotationAngle，旧 API 兜底。
            if connection.isVideoRotationAngleSupported(90) {
                connection.videoRotationAngle = 90
            } else if connection.isVideoOrientationSupported {
                connection.videoOrientation = .portrait
            }
            if connection.isVideoMirroringSupported {
                connection.automaticallyAdjustsVideoMirroring = false
                connection.isVideoMirrored = (cameraPosition == .front)
            }
        }

        return true
    }
}

extension CameraManager: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput,
                       didOutput sampleBuffer: CMSampleBuffer,
                       from connection: AVCaptureConnection) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        onFrame?(pixelBuffer)
    }
}
