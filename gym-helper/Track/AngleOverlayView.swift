import AVFoundation
import SwiftUI

/// 当前动作的角度两段线 + 数值叠加。
struct AngleOverlayView: View {
    let joints: [PoseJoint?]
    let config: ExerciseConfig
    let angle: Double?
    let previewLayer: AVCaptureVideoPreviewLayer

    var body: some View {
        Canvas { context, _ in
            drawSide(config.keypoints.left, color: .cyan, context: &context)
            drawSide(config.keypoints.right, color: Theme.accentLight, context: &context)
        }
    }

    private func drawSide(_ indices: [Int], color: Color, context: inout GraphicsContext) {
        guard indices.count == 3,
              let p0 = point(indices[0]),
              let p1 = point(indices[1]),
              let p2 = point(indices[2]) else { return }
        var path = Path()
        path.move(to: p0)
        path.addLine(to: p1)
        path.addLine(to: p2)
        context.stroke(path, with: .color(color), lineWidth: 3)
        let label = Text("\(Int(angle ?? 0))°")
            .font(.system(size: 14, weight: .bold))
            .foregroundStyle(color)
        context.draw(label, at: p1, anchor: .center)
    }

    private func point(_ index: Int) -> CGPoint? {
        guard index < joints.count else { return nil }
        guard let joint = joints[index] else { return nil }
        // Vision 坐标为 y 轴向上，元数据坐标系为 y 轴向下，需翻转 y。
        return previewLayer.layerRectConverted(fromMetadataOutputRect:
            CGRect(x: joint.location.x, y: 1 - joint.location.y, width: 0, height: 0)).origin
    }
}
