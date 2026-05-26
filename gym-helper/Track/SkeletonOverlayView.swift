import AVFoundation
import SwiftUI

/// 骨架连线叠加（移植自 Good-GYM 的骨架绘制）。
struct SkeletonOverlayView: View {
    let joints: [PoseJoint?]
    let previewLayer: AVCaptureVideoPreviewLayer

    private let edges: [[Int]] = [
        [0, 1], [0, 2], [1, 3], [2, 4],
        [5, 6], [5, 7], [7, 9], [6, 8], [8, 10],
        [11, 12], [5, 11], [6, 12], [11, 13], [13, 15], [12, 14], [14, 16],
        [0, 5], [0, 6]
    ]

    var body: some View {
        Canvas { context, _ in
            for edge in edges {
                guard let a = point(edge[0]), let b = point(edge[1]) else { continue }
                var path = Path()
                path.move(to: a)
                path.addLine(to: b)
                context.stroke(path, with: .color(Theme.primary), lineWidth: 4)
            }
            for index in 0..<joints.count {
                guard let p = point(index) else { continue }
                context.fill(Path(ellipseIn: CGRect(x: p.x - 4, y: p.y - 4, width: 8, height: 8)),
                             with: .color(.cyan))
            }
        }
    }

    private func point(_ index: Int) -> CGPoint? {
        guard index < joints.count else { return nil }
        guard let joint = joints[index] else { return nil }
        // Vision 坐标为 y 轴向上，元数据坐标系为 y 轴向下，需翻转 y。
        return previewLayer.layerRectConverted(fromMetadataOutputRect:
            CGRect(x: joint.location.x, y: 1 - joint.location.y, width: 0, height: 0)).origin
    }
}
