import Foundation
import HealthKit

@MainActor
final class ChartsViewModel: ObservableObject {
    @Published var points: [DailyStepModel] = []
    @Published var range: ChartRange = .oneWeek
    @Published var metric: ChartMetric = .steps
    @Published var isLoading = false

    func load() async {
        isLoading = true
        let manager = HealthManager.shared
        let type: HKQuantityType = metric == .steps
            ? HKQuantityType(.stepCount)
            : HKQuantityType(.activeEnergyBurned)
        let unit: HKUnit = metric == .steps ? .count() : .kilocalorie()
        let (start, end) = rangeBounds

        if range.isMonthly {
            let monthly = await manager.fetchMonthlySeries(type, unit: unit, from: start, to: end)
            points = monthly.map { DailyStepModel(date: $0.date, count: $0.count) }
        } else {
            points = await manager.fetchDailySeries(type, unit: unit, from: start, to: end)
        }
        isLoading = false
    }

    private var rangeBounds: (Date, Date) {
        switch range {
        case .oneWeek: return (.oneWeekAgo, Date())
        case .oneMonth: return (.oneMonthAgo, Date())
        case .threeMonths: return (.threeMonthsAgo, Date())
        case .ytd: return (.startOfYear, Date())
        case .oneYear: return (.oneYearAgo, Date())
        }
    }
}
