import Foundation
import CoreGraphics

/// Rep detection with hysteresis, a short median filter and a separate lane for each leg.
struct ExerciseCounter {
    enum Direction: String { case increasing, decreasing }
    enum Stage: String { case prepare, up, down }

    private struct Lane {
        private(set) var stage: Stage = .prepare
        private var samples: [Double] = []
        private var lastRep: TimeInterval?

        mutating func update(
            angle: Double?, config: ExerciseConfig, timestamp: TimeInterval, counting: Bool
        ) -> (angle: Double?, completed: Bool) {
            guard let angle else {
                samples.removeAll()
                stage = .prepare
                return (nil, false)
            }
            samples.append(angle)
            if samples.count > 5 { samples.removeFirst() }
            let filtered = samples.median
            let decreasing = config.direction == .decreasing
            let ready: Stage = decreasing ? .down : .up
            if filtered >= (decreasing ? config.downAngle : config.upAngle) {
                stage = ready
            } else if filtered <= (decreasing ? config.upAngle : config.downAngle), stage == ready {
                stage = decreasing ? .up : .down
                if counting, lastRep.map({ timestamp - $0 >= 0.5 }) ?? true {
                    lastRep = timestamp
                    return (filtered, true)
                }
            }
            return (filtered, false)
        }
    }

    let config: ExerciseConfig
    private(set) var counter = 0
    private(set) var stage: Stage = .prepare
    private var sharedLane = Lane()
    private var leftLane = Lane()
    private var rightLane = Lane()

    mutating func setCount(_ value: Int) {
        counter = max(0, value)
    }

    mutating func clearPose() {
        sharedLane = Lane()
        leftLane = Lane()
        rightLane = Lane()
        stage = .prepare
    }

    mutating func count(
        joints: [PoseJoint?], imageAspectRatio: CGFloat, counting: Bool = true,
        timestamp: TimeInterval = ProcessInfo.processInfo.systemUptime
    ) -> Double? {
        let keypoints = config.keypoints
        let left = angle(from: joints, indices: keypoints.left, aspectRatio: imageAspectRatio)
        let right = angle(from: joints, indices: keypoints.right, aspectRatio: imageAspectRatio)
        if config.isLegExercise {
            let leftResult = leftLane.update(angle: left, config: config, timestamp: timestamp, counting: counting)
            let rightResult = rightLane.update(angle: right, config: config, timestamp: timestamp, counting: counting)
            counter += (leftResult.completed ? 1 : 0) + (rightResult.completed ? 1 : 0)
            if leftResult.completed || rightResult.completed {
                stage = leftResult.completed ? leftLane.stage : rightLane.stage
            } else {
                stage = leftLane.stage == .prepare ? rightLane.stage : leftLane.stage
            }
            return average(leftResult.angle, rightResult.angle)
        }

        let result = sharedLane.update(angle: average(left, right), config: config, timestamp: timestamp, counting: counting)
        if result.completed { counter += 1 }
        stage = sharedLane.stage
        return result.angle
    }

    private func average(_ left: Double?, _ right: Double?) -> Double? {
        if let left, let right { return (left + right) / 2 }
        return left ?? right
    }

    private func angle(from joints: [PoseJoint?], indices: [Int], aspectRatio: CGFloat) -> Double? {
        guard indices.count == 3,
              let j0 = joints[safe: indices[0]], let a = j0?.location,
              let j1 = joints[safe: indices[1]], let b = j1?.location,
              let j2 = joints[safe: indices[2]], let c = j2?.location else { return nil }
        return AngleMath.calculateAngle(
            CGPoint(x: a.x * aspectRatio, y: a.y),
            CGPoint(x: b.x * aspectRatio, y: b.y),
            CGPoint(x: c.x * aspectRatio, y: c.y)
        )
    }
}
