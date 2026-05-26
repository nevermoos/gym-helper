import AVFoundation
import SwiftUI

/// 摄像头采集管理：AVCaptureSession + 实时帧回调。
///
/// 此前“检测完全不生效”的两个根因都在这里修复：
/// 1. 必须为视频连接设置 `videoOrientation = .portrait`，否则前置摄像头原始帧方向可能旋转，
///    Vision 的人体姿态检测质量会大幅下降甚至失败。
/// 2. `layerPoint(for:)` 的坐标换算必须区分坐标系：Vision 返回「原点左下、y 轴向上」，
///    而 `layerRectConverted(fromMetadataOutputRect:)` 期望「原点左上、y 轴向下」，
///    因此 y 需要取 `1 - y`（叠加层内部同样做了该修正）。
final class CameraManager: NSObject, ObservableObject {
    let session = AVCaptureSession()
    let previewLayer = AVCaptureVideoPreviewLayer()
    private let videoOutput = AVCaptureVideoDataOutput()
    private let sessionQueue = DispatchQueue(label: "com.gymhelper.camera.session")
    private let outputQueue = DispatchQueue(label: "com.gymhelper.camera.output")

    /// 每帧回调（在 outputQueue 上调用），传入 CVPixelBuffer。
    var onFrame: ((CVPixelBuffer) -> Void)?

    @Published var authorizationDenied = false
    @Published var isRunning = false
    private(set) var cameraPosition: AVCaptureDevice.Position = .front
    private var currentInput: AVCaptureDeviceInput?

    override init() {
        super.init()
        previewLayer.videoGravity = .resizeAspectFill
    }

    func requestAccessIfNeeded() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            break
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                if !granted {
                    DispatchQueue.main.async { self.authorizationDenied = true }
                }
            }
        default:
            DispatchQueue.main.async { self.authorizationDenied = true }
        }
    }

    /// 配置会话：按当前摄像头位置重建输入/输出，并设置竖屏方向与镜像。
    func configure() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            self.session.beginConfiguration()
            self.session.sessionPreset = .vga640x480

            if let input = self.currentInput {
                self.session.removeInput(input)
                self.currentInput = nil
            }
            while let output = self.session.outputs.first {
                self.session.removeOutput(output)
            }

            guard let device = AVCaptureDevice.default(.builtInWideAngleCamera,
                                                       for: .video,
                                                       position: self.cameraPosition),
                  let input = try? AVCaptureDeviceInput(device: device),
                  self.session.canAddInput(input) else {
                self.session.commitConfiguration()
                return
            }
            self.session.addInput(input)
            self.currentInput = input

            self.videoOutput.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
            self.videoOutput.setSampleBufferDelegate(self, queue: self.outputQueue)
            if self.session.canAddOutput(self.videoOutput) {
                self.session.addOutput(self.videoOutput)
            }

            if let connection = self.videoOutput.connection(with: .video) {
                if connection.isVideoOrientationSupported {
                    connection.videoOrientation = .portrait
                }
                if connection.isVideoMirroringSupported {
                    connection.isVideoMirrored = (self.cameraPosition == .front)
                }
            }

            self.session.commitConfiguration()
            self.previewLayer.session = self.session
        }
    }

    func start() {
        requestAccessIfNeeded()
        configure()
        guard !isRunning else { return }
        sessionQueue.async { [weak self] in
            self?.session.startRunning()
            DispatchQueue.main.async { self?.isRunning = true }
        }
    }

    func stop() {
        guard isRunning else { return }
        sessionQueue.async { [weak self] in
            self?.session.stopRunning()
            DispatchQueue.main.async { self?.isRunning = false }
        }
    }

    /// 切换前置/后置摄像头：停止会话、更新位置、重建并重启。
    func switchCamera() {
        cameraPosition = (cameraPosition == .front) ? .back : .front
        isRunning = false
        sessionQueue.async { [weak self] in
            self?.session.stopRunning()
        }
        configure()
        start()
    }

    /// 将 Vision 归一化坐标（原点左下、y 轴向上）转换为预览层坐标系中的点。
    func layerPoint(for normalized: CGPoint) -> CGPoint {
        let rect = CGRect(x: normalized.x, y: 1 - normalized.y, width: 0, height: 0)
        return previewLayer.layerRectConverted(fromMetadataOutputRect: rect).origin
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
