import SwiftUI
import AVFoundation

/// 将检测到的人体关键点绘制为醒目的骨架叠加层。
struct SkeletonOverlayView: View {
    let joints: [PoseJoint?]
    let previewLayer: AVCaptureVideoPreviewLayer
    /// 当前动作关注的关键点（角度三点），以高亮色绘制。
    let highlighted: [Int]

    /// 骨架连线（由关键点索引构成）。
    private let edges: [[Int]] = [
        [0, 1], [1, 2], [2, 3], [3, 4],          // 左臂
        [0, 5], [5, 6], [6, 7], [7, 8],          // 右臂
        [5, 9], [9, 10], [10, 11], [11, 12],     // 躯干
        [11, 13], [13, 14], [14, 15], [15, 16],  // 左腿
        [12, 17], [17, 18], [18, 19], [19, 20]   // 右腿
    ]

    var body: some View {
        Canvas { context, _ in
            let points = joints.indices.compactMap { idx -> (Int, CGPoint)? in
                guard let p = point(idx) else { return nil }
                return (idx, p)
            }
            let map = Dictionary(uniqueKeysWithValues: points)

            // 第一遍：深色描边（外发光），提升在复杂背景上的可见度。
            for edge in edges {
                guard let a = map[edge[0]], let b = map[edge[1]] else { continue }
                var path = Path()
                path.move(to: a)
                path.addLine(to: b)
                context.stroke(path, with: .color(.black.opacity(0.5)), lineWidth: 9)
            }
            for (_, p) in map {
                context.fill(Path(ellipseIn: CGRect(x: p.x - 7, y: p.y - 7, width: 14, height: 14)),
                             with: .color(.black.opacity(0.4)))
            }

            // 第二遍：亮色骨架。
            for edge in edges {
                guard let a = map[edge[0]], let b = map[edge[1]] else { continue }
                var path = Path()
                path.move(to: a)
                path.addLine(to: b)
                context.stroke(path, with: .color(Theme.primary), lineWidth: 5)
            }

            // 关键点：高亮关键点用黄色，其余用青色，并加白色细描边。
            for (idx, p) in map {
                let hot = highlighted.contains(idx)
                let fill = hot ? Color.yellow : Color.cyan
                let r: CGFloat = hot ? 7 : 5.5
                let dot = Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2))
                context.fill(dot, with: .color(fill))
                context.stroke(dot, with: .color(.white), lineWidth: 2)
            }
        }
    }

    /// 将归一化关键点转换为屏幕坐标（基于预览层的坐标映射）。
    private func point(_ index: Int) -> CGPoint? {
        guard let maybe = joints[safe: index], let j = maybe, j.confidence > 0.2 else { return nil }
        let rect = CGRect(x: j.location.x, y: 1 - j.location.y, width: 0, height: 0)
        let converted = previewLayer.layerRectConverted(fromMetadataOutputRect: rect)
        guard !converted.origin.x.isNaN, !converted.origin.y.isNaN else { return nil }
        return converted.origin
    }
}
