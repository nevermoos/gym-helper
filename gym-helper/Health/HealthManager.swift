import Foundation
import HealthKit

/// HealthKit 数据层（基于 AthletlQ 改写为 async/await，并补充心率与距离类型，修复原映射缺陷）。
@MainActor
final class HealthManager: ObservableObject {
    static let shared = HealthManager()
    private let healthStore = HKHealthStore()

    @Published var isAuthorized = false
    @Published var errorMessage: String?

    private init() {}

    // MARK: - 授权

    func requestAuthorization() async {
        guard HKHealthStore.isHealthDataAvailable() else { return }
        let types: Set<HKObjectType> = [
            HKQuantityType(.activeEnergyBurned),
            HKQuantityType(.appleExerciseTime),
            HKCategoryType(.appleStandHour),
            HKQuantityType(.stepCount),
            HKQuantityType(.heartRate),
            HKQuantityType(.distanceWalkingRunning),
            .workoutType()
        ]
        // 训练记录需要写入「体能训练」样本，因此需要 workout 与 活动能量 的写入权限。
        let toShare: Set<HKSampleType> = [
            .workoutType(),
            HKQuantityType(.activeEnergyBurned)
        ]
        do {
            try await healthStore.requestAuthorization(toShare: toShare, read: types)
            isAuthorized = true
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - 今日概览

    func fetchTodayEnergy() async -> Double {
        await sumQuantity(HKQuantityType(.activeEnergyBurned), from: .startOfDay, to: Date(), unit: .kilocalorie())
    }

    func fetchTodayExercise() async -> Double {
        await sumQuantity(HKQuantityType(.appleExerciseTime), from: .startOfDay, to: Date(), unit: .minute())
    }

    func fetchTodaySteps() async -> Int {
        Int(await sumQuantity(HKQuantityType(.stepCount), from: .startOfDay, to: Date(), unit: .count()))
    }

    func fetchTodayStandHours() async -> Int {
        await standHours(from: .startOfDay, to: Date())
    }

    /// 最新心率（bpm）。
    func fetchLatestHeartRate() async -> Double? {
        await latestQuantity(HKQuantityType(.heartRate), unit: HKUnit(from: "count/min"))
    }

    func fetchSteps(from start: Date, to end: Date) async -> Int {
        Int(await sumQuantity(HKQuantityType(.stepCount), from: start, to: end, unit: .count()))
    }

    // MARK: - 锻炼记录

    func fetchWorkouts(from start: Date, to end: Date) async -> [Workout] {
        await withCheckedContinuation { continuation in
            let predicate = HKQuery.predicateForSamples(withStart: start, end: end)
            let sort = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)
            let query = HKSampleQuery(sampleType: .workoutType(), predicate: predicate,
                                      limit: HKObjectQueryNoLimit, sortDescriptors: [sort]) { _, results, _ in
                let hk = (results as? [HKWorkout]) ?? []
                let mapped = hk.map { w in
                    Workout(title: w.workoutActivityType.name,
                            image: w.workoutActivityType.image,
                            tintColor: w.workoutActivityType.color,
                            duration: "\(Int(w.duration) / 60) min",
                            date: w.startDate,
                            calories: "\((w.totalEnergyBurned?.doubleValue(for: .kilocalorie()) ?? 0).formattedNumberString()) kcal")
                }
                continuation.resume(returning: mapped)
            }
            healthStore.execute(query)
        }
    }

    // MARK: - 写入训练记录

    /// 将一次训练会话写入健康 App。返回是否写入成功。
    /// - Parameters:
    ///   - calories: 估算的消耗卡路里（千卡），为 nil 时不记录能量。
    @discardableResult
    func saveWorkout(exerciseId: String,
                     title: String,
                     start: Date,
                     end: Date,
                     duration: TimeInterval,
                     reps: Int,
                     calories: Double? = nil) async -> Bool {
        guard isAuthorized else { return false }
        let activity = Self.activityType(for: exerciseId)

        let config = HKWorkoutConfiguration()
        config.activityType = activity
        let builder = HKWorkoutBuilder(healthStore: healthStore, configuration: config, device: nil)

        let metadata: [String: Any] = [
            "com.gymhelper.workoutType": activity.rawValue,
            "com.gymhelper.exerciseId": exerciseId,
            "com.gymhelper.reps": reps
        ]

        do {
            try await builder.startCollection(at: start)
            if let calories, calories > 0 {
                let energy = HKQuantity(unit: .kilocalorie(), doubleValue: calories)
                let sample = HKQuantitySample(type: HKQuantityType(.activeEnergyBurned),
                                              quantity: energy,
                                              start: start,
                                              end: end)
                try await builder.addSamples([sample])
            }
            try await builder.addMetadata(metadata)
            try await builder.endCollection(at: end)
            let workout = try await builder.finishWorkout()
            return workout != nil
        } catch {
            return false
        }
    }

    /// 将动作类型映射到 HealthKit 训练类型。
    static func activityType(for exerciseId: String) -> HKWorkoutActivityType {
        switch exerciseId {
        case "pullup":
            return .functionalStrengthTraining
        case "squat", "pushup", "situp", "bicep_curl", "lateral_raise",
             "overhead_press", "leg_raise", "knee_raise", "knee_press", "crunch":
            return .traditionalStrengthTraining
        default:
            return .mixedCardio
        }
    }

    // MARK: - 趋势（图表）

    /// 每日序列（步数或活动能量）。
    func fetchDailySeries(_ type: HKQuantityType, unit: HKUnit, from start: Date, to end: Date) async -> [DailyStepModel] {
        await withCheckedContinuation { continuation in
            let query = HKStatisticsCollectionQuery(quantityType: type,
                                                    quantitySamplePredicate: nil,
                                                    anchorDate: start,
                                                    intervalComponents: DateComponents(day: 1))
            query.initialResultsHandler = { _, result, _ in
                var arr: [DailyStepModel] = []
                result?.enumerateStatistics(from: start, to: end) { stats, _ in
                    let count = Int(stats.sumQuantity()?.doubleValue(for: unit) ?? 0)
                    arr.append(DailyStepModel(date: stats.startDate, count: count))
                }
                continuation.resume(returning: arr)
            }
            healthStore.execute(query)
        }
    }

    /// 每月序列（步数或活动能量）。
    func fetchMonthlySeries(_ type: HKQuantityType, unit: HKUnit, from start: Date, to end: Date) async -> [MonthlyStepModel] {
        await withCheckedContinuation { continuation in
            let query = HKStatisticsCollectionQuery(quantityType: type,
                                                    quantitySamplePredicate: nil,
                                                    anchorDate: Date.startOfMonth,
                                                    intervalComponents: DateComponents(month: 1))
            query.initialResultsHandler = { _, result, _ in
                var arr: [MonthlyStepModel] = []
                result?.enumerateStatistics(from: start, to: end) { stats, _ in
                    let count = Int(stats.sumQuantity()?.doubleValue(for: unit) ?? 0)
                    arr.append(MonthlyStepModel(date: stats.startDate, count: count))
                }
                continuation.resume(returning: arr)
            }
            healthStore.execute(query)
        }
    }

    // MARK: - 底层查询

    private func sumQuantity(_ type: HKQuantityType, from start: Date, to end: Date, unit: HKUnit) async -> Double {
        await withCheckedContinuation { continuation in
            let predicate = HKQuery.predicateForSamples(withStart: start, end: end)
            let query = HKStatisticsQuery(quantityType: type, quantitySamplePredicate: predicate) { _, result, _ in
                continuation.resume(returning: result?.sumQuantity()?.doubleValue(for: unit) ?? 0)
            }
            healthStore.execute(query)
        }
    }

    private func latestQuantity(_ type: HKQuantityType, unit: HKUnit) async -> Double? {
        await withCheckedContinuation { continuation in
            let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
            let query = HKSampleQuery(sampleType: type, predicate: nil, limit: 1, sortDescriptors: [sort]) { _, results, _ in
                guard let sample = (results as? [HKQuantitySample])?.first else {
                    continuation.resume(returning: nil)
                    return
                }
                continuation.resume(returning: sample.quantity.doubleValue(for: unit))
            }
            healthStore.execute(query)
        }
    }

    private func standHours(from start: Date, to end: Date) async -> Int {
        await withCheckedContinuation { continuation in
            let predicate = HKQuery.predicateForSamples(withStart: start, end: end)
            let query = HKSampleQuery(sampleType: HKCategoryType(.appleStandHour), predicate: predicate,
                                      limit: HKObjectQueryNoLimit, sortDescriptors: nil) { _, results, _ in
                let samples = (results as? [HKCategorySample]) ?? []
                // 站立小时以 value == 0 记录
                continuation.resume(returning: samples.filter { $0.value == 0 }.count)
            }
            healthStore.execute(query)
        }
    }
}
