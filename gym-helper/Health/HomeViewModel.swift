import Foundation

@MainActor
final class HomeViewModel: ObservableObject {
    @Published var energy: Double = 0
    @Published var exercise: Double = 0
    @Published var stand: Int = 0
    @Published var steps: Int = 0
    @Published var heartRate: Double?
    @Published var workouts: [Workout] = []
    @Published var todayTraining: [ExerciseProgress] = []
    @Published var isLoading = false

    let energyGoal: Double = 500
    let exerciseGoal: Double = 30
    let standGoal: Double = 12

    func load() async {
        isLoading = true
        let hm = HealthManager.shared
        async let e = hm.fetchTodayEnergy()
        async let ex = hm.fetchTodayExercise()
        async let st = hm.fetchTodayStandHours()
        async let stp = hm.fetchTodaySteps()
        async let hr = hm.fetchLatestHeartRate()
        async let wk = hm.fetchWorkouts(from: .oneMonthAgo, to: Date())
        (energy, exercise, stand, steps, heartRate, workouts) = await (e, ex, st, stp, hr, wk)
        todayTraining = StatsAggregator.todayProgress()
        isLoading = false
    }
}
