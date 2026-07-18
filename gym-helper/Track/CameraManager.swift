import AVFoundation
import SwiftUI

/// 摄像头采集管理：AVCaptureSession + 前置摄像头 + 实时帧回调。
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
    private var isConfigured = false

    override init() {
        super.init()
        previewLayer.videoGravity = .resizeAspectFill
    }

    func requestAccessIfNeeded() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            break
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { _ in }
        default:
            DispatchQueue.main.async { self.authorizationDenied = true }
        }
    }

    func configure() {
        guard !isConfigured else { return }
        session.beginConfiguration()
        session.sessionPreset = .vga640x480
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else {
            session.commitConfiguration()
            return
        }
        session.addInput(input)
        videoOutput.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        videoOutput.setSampleBufferDelegate(self, queue: outputQueue)
        if session.canAddOutput(videoOutput) {
            session.addOutput(videoOutput)
        }
        session.commitConfiguration()
        previewLayer.session = session
        isConfigured = true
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

    /// 将归一化关键点坐标转换为图层坐标（自动处理 aspectFill 与镜像）。
    func layerPoint(for normalized: CGPoint) -> CGPoint {
        let rect = CGRect(x: normalized.x, y: normalized.y, width: 0, height: 0)
        return previewLayer.layerRectConverted(fromMetadataOutputRect: rect).origin
    }
}

extension CameraManager: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureVideoDataOutput,
                       didOutput sampleBuffer: CMSampleBuffer,
                       from connection: AVCaptureConnection) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        onFrame?(pixelBuffer)
    }
}
