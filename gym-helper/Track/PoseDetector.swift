import Vision

/// 单个关节：归一化坐标（0..1，y 轴向上，Vision 原生坐标系）与置信度。
struct PoseJoint {
    let location: CGPoint
    let confidence: Float
}

/// COCO 17 关键点 → Vision 关节名（与 Good-GYM 关键点索引顺序完全一致）。
let cocoJointNames: [VNHumanBodyPoseObservation.JointName] = [
    .nose, .leftEye, .rightEye, .leftEar, .rightEar,
    .leftShoulder, .rightShoulder, .leftElbow, .rightElbow, .leftWrist, .rightWrist,
    .leftHip, .rightHip, .leftKnee, .rightKnee, .leftAnkle, .rightAnkle
]

/// 设备端姿态检测器（Vision，Neural Engine 加速，无需打包模型）。
/// 是参考工程 RTMPose（onnxruntime）在 iOS 上的原生等价方案。
struct PoseDetector {
    static let shared = PoseDetector()
    private let request = VNDetectHumanBodyPoseRequest()

    /// 返回 17 个关键点（按 COCO 索引），不可靠关节为 nil（置信度 < 0.5）。
    /// 摄像头连接固定为竖屏、且不镜像采样缓冲，因此方向统一用 .up。
    func detect(_ pixelBuffer: CVPixelBuffer) -> [PoseJoint?]? {
        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .up)
        do {
            try handler.perform([request])
        } catch {
            return nil
        }
        guard let observation = request.results?.first else { return nil }

        var joints: [PoseJoint?] = Array(repeating: nil, count: 17)
        for (index, name) in cocoJointNames.enumerated() {
            guard let point = try? observation.recognizedPoint(name), point.confidence >= 0.5 else { continue }
            joints[index] = PoseJoint(location: point.location, confidence: point.confidence)
        }
        return joints
    }
}
