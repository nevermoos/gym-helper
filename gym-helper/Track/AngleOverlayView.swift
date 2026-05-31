import SwiftUI
import AVFoundation

/// 在预览上叠加当前动作关节角度，并用高亮三点突出显示。
struct AngleOverlayView: View {
    let joints: [PoseJoint?]
    let config: ExerciseConfig
    let angle: Double?
    let previewLayer: AVCaptureVideoPreviewLayer

    var body: some View {
        Canvas { context, _ in
            drawSide(config.keypoints.left, color: .cyan, context: &context)
            drawSide(config.keypoints.right, color: Theme.primary, context: &context)
        }
    }

    private func drawSide(_ indices: [Int], color: Color, context: inout GraphicsContext) {
        guard indices.count == 3,
              let p0 = point(indices[0]),
              let p1 = point(indices[1]),
              let p2 = point(indices[2]) else { return }

        // 角度连线
        var path = Path()
        path.move(to: p0)
        path.addLine(to: p1)
        path.addLine(to: p2)
        context.stroke(path, with: .color(color), lineWidth: 4)

        // 三个端点高亮圆
        for p in [p0, p1, p2] {
            let dot = Path(ellipseIn: CGRect(x: p.x - 6, y: p.y - 6, width: 12, height: 12))
            context.fill(dot, with: .color(color))
            context.stroke(dot, with: .color(.white), lineWidth: 2)
        }

        // 顶点处的角度胶囊标签，清晰可读
        let text = "\(Int(angle ?? 0))°"
        let label = Text(text)
            .font(.system(size: 16, weight: .heavy))
            .foregroundStyle(.white)
        let resolved = context.resolve(label)
        let w = resolved.measure(in: CGSize(width: 240, height: 60)).width
        let box = CGRect(x: p1.x - w / 2 - 9, y: p1.y - 42, width: w + 18, height: 28)
        context.fill(Path(roundedRect: box, cornerRadius: 14), with: .color(color))
        context.draw(label, at: CGPoint(x: p1.x, y: p1.y - 28), anchor: .center)
    }

    private func point(_ index: Int) -> CGPoint? {
        guard let maybe = joints[safe: index], let j = maybe, j.confidence > 0.2 else { return nil }
        let rect = CGRect(x: j.location.x, y: 1 - j.location.y, width: 0, height: 0)
        let converted = previewLayer.layerRectConverted(fromMetadataOutputRect: rect)
        guard !converted.origin.x.isNaN, !converted.origin.y.isNaN else { return nil }
        return converted.origin
    }
}
