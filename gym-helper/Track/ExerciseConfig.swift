import Foundation

/// 运动配置（Codable，直接解析 exercises.json）。
/// 三关键点索引对应 COCO 17 关键点（与 Vision `VNHumanBodyPoseObservation` 一致）。
struct KeypointPair: Codable, Equatable {
    let left: [Int]
    let right: [Int]
}

struct ExerciseConfig: Codable, Identifiable, Equatable {
    /// 由 exercises.json 的 key 填充。
    var id: String = ""
    let nameZh: String
    let nameEn: String
    let downAngle: Double
    let upAngle: Double
    let angleDirection: String?
    let keypoints: KeypointPair
    let isLegExercise: Bool
    let anglePoint: [Int]?

    enum CodingKeys: String, CodingKey {
        case nameZh = "name_zh"
        case nameEn = "name_en"
        case downAngle = "down_angle"
        case upAngle = "up_angle"
        case angleDirection = "angle_direction"
        case keypoints
        case isLegExercise = "is_leg_exercise"
        case anglePoint = "angle_point"
    }

    var localizedName: String {
        let isZh = (Locale.preferredLanguages.first?.hasPrefix("zh")) ?? false
        return isZh ? nameZh : nameEn
    }

    var direction: ExerciseCounter.Direction {
        if let raw = angleDirection, let dir = ExerciseCounter.Direction(rawValue: raw) {
            return dir
        }
        return upAngle < downAngle ? .decreasing : .increasing
    }

    /// 该动作的 MET（代谢当量），用于按时长估算卡路里消耗。
    /// 参考 Compendium of Physical Activities 的常见力量训练取值。
    var metValue: Double {
        switch id {
        case "squat": return 5.0
        case "pushup": return 8.0
        case "situp": return 6.0
        case "bicep_curl": return 3.5
        case "lateral_raise": return 4.0
        case "overhead_press": return 6.0
        case "leg_raise": return 3.0
        case "knee_raise": return 4.0
        case "knee_press": return 5.0
        case "crunch": return 6.0
        case "pullup": return 8.0
        default: return 5.0
        }
    }

    /// 估算卡路里（千卡）：MET × 体重(kg) × 小时数。默认体重 70kg。
    func estimatedCalories(duration: TimeInterval, weightKg: Double = 70) -> Double {
        metValue * weightKg * (duration / 3600.0)
    }

    static let placeholder = ExerciseConfig(
        id: "",
        nameZh: "未配置",
        nameEn: "Not configured",
        downAngle: 0,
        upAngle: 0,
        angleDirection: nil,
        keypoints: KeypointPair(left: [], right: []),
        isLegExercise: false,
        anglePoint: nil
    )
}
