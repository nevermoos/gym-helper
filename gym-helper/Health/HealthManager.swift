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
        do {
            try await healthStore.requestAuthorization(toShare: [], read: types)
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
