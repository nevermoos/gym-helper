import CoreGraphics

/// 三点夹角计算（移植自 Good-GYM `calculate_angle`）。
/// 坐标使用归一化图像坐标（y 轴向下），夹角大小与坐标系手性无关。
enum AngleMath {
    static func calculateAngle(_ a: CGPoint, _ b: CGPoint, _ c: CGPoint) -> Double? {
        let ba = CGPoint(x: a.x - b.x, y: a.y - b.y)
        let bc = CGPoint(x: c.x - b.x, y: c.y - b.y)
        let baNorm = hypot(ba.x, ba.y)
        let bcNorm = hypot(bc.x, bc.y)
        guard baNorm > 0, bcNorm > 0 else { return nil }
        var cos = (ba.x * bc.x + ba.y * bc.y) / (baNorm * bcNorm)
        cos = max(-1, min(1, cos))
        return Double(acos(cos)) * 180.0 / .pi
    }
}

extension Array where Element == Double {
    var median: Double {
        let s = sorted()
        let n = s.count
        guard n > 0 else { return 0 }
        if n % 2 == 1 { return s[n / 2] }
        return (s[n / 2 - 1] + s[n / 2]) / 2
    }
}

extension Collection {
    subscript(safe index: Index) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
