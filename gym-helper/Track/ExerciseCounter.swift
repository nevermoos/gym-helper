import Foundation
import CoreGraphics

/// 计数引擎（移植自 Good-GYM `exercise_counters.ExerciseCounter`）。
/// 状态机 + 中位数平滑（2σ 离群剔除）+ 最小重复时长节流；腿部动作左右腿独立计数。
struct ExerciseCounter {
    enum Direction: String { case increasing, decreasing }
    enum Stage: String { case prepare, up, down }

    let config: ExerciseConfig

    private(set) var counter: Int = 0
    private(set) var stage: Stage = .prepare

    private var angleHistory: [Double] = []
    private var legStages: [BodySide: Stage] = [.left: .prepare, .right: .prepare]
    private var lastCountTime: CFTimeInterval = 0
    private let minRepTime: CFTimeInterval = 0.5

    private var direction: Direction { config.direction }

    init(config: ExerciseConfig) {
        self.config = config
    }

    mutating func reset() {
        counter = 0
        stage = .prepare
        angleHistory.removeAll()
        legStages = [.left: .prepare, .right: .prepare]
        lastCountTime = 0
    }

    // MARK: - 主入口

    /// 输入 17 个关键点（按顺序），返回用于展示的平滑角度，无法计算时返回 nil。
    mutating func count(joints: [PoseJoint?]) -> Double? {
        let kp = config.keypoints
        guard let leftAngle = angle(from: joints, indices: kp.left),
              let rightAngle = angle(from: joints, indices: kp.right) else {
            return nil
        }

        if config.isLegExercise {
            return countLeg(leftAngle: leftAngle, rightAngle: rightAngle)
        }

        let avg = (leftAngle + rightAngle) / 2
        guard let smoothed = smooth(avg) else { return nil }

        let up = config.upAngle
        let down = config.downAngle

        if direction == .decreasing {
            if smoothed > down {
                stage = .down
            } else if smoothed < up, stage == .down, checkTiming() {
                stage = .up
                counter += 1
                lastCountTime = ProcessInfo.processInfo.systemUptime
            }
        } else {
            if smoothed > up {
                stage = .up
            } else if smoothed < down, stage == .up, checkTiming() {
                stage = .down
                counter += 1
                lastCountTime = ProcessInfo.processInfo.systemUptime
            }
        }
        return smoothed
    }

    // MARK: - 腿部动作（左右腿独立状态机）

    private mutating func countLeg(leftAngle: Double, rightAngle: Double) -> Double {
        let up = config.upAngle
        let down = config.downAngle

        guard checkTiming() else { return (leftAngle + rightAngle) / 2 }

        if direction == .decreasing {
            if leftAngle > down {
                legStages[.left] = .down
            } else if leftAngle < up, legStages[.left] == .down {
                counter += 1
                lastCountTime = ProcessInfo.processInfo.systemUptime
                legStages[.left] = .up
            }
            if rightAngle > down {
                legStages[.right] = .down
            } else if rightAngle < up, legStages[.right] == .down {
                counter += 1
                lastCountTime = ProcessInfo.processInfo.systemUptime
                legStages[.right] = .up
            }
        } else {
            if leftAngle > up {
                legStages[.left] = .up
            } else if leftAngle < down, legStages[.left] == .up {
                counter += 1
                lastCountTime = ProcessInfo.processInfo.systemUptime
                legStages[.left] = .down
            }
            if rightAngle > up {
                legStages[.right] = .up
            } else if rightAngle < down, legStages[.right] == .up {
                counter += 1
                lastCountTime = ProcessInfo.processInfo.systemUptime
                legStages[.right] = .down
            }
        }
        return (leftAngle + rightAngle) / 2
    }

    // MARK: - 辅助

    private func angle(from joints: [PoseJoint?], indices: [Int]) -> Double? {
        guard indices.count == 3,
              let j0 = joints[safe: indices[0]], let a = j0?.location,
              let j1 = joints[safe: indices[1]], let b = j1?.location,
              let j2 = joints[safe: indices[2]], let c = j2?.location else {
            return nil
        }
        return AngleMath.calculateAngle(a, b, c)
    }

    /// 中位数滤波：去掉距中位数超过 2σ 的离群点后取均值。
    private mutating func smooth(_ angle: Double) -> Double? {
        angleHistory.append(angle)
        if angleHistory.count > 120 { angleHistory.removeFirst() }
        if angleHistory.count < 3 { return angle }

        let arr = angleHistory
        let median = arr.median
        let mean = arr.reduce(0, +) / Double(arr.count)
        let variance = arr.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(arr.count)
        let std = sqrt(variance)
        let filtered = arr.filter { abs($0 - median) <= 2 * std }
        return filtered.isEmpty ? angle : filtered.reduce(0, +) / Double(filtered.count)
    }

    private func checkTiming() -> Bool {
        ProcessInfo.processInfo.systemUptime - lastCountTime >= minRepTime
    }
}

enum BodySide: Hashable {
    case left
    case right
}
