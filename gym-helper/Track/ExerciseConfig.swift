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
