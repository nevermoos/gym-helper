import SwiftUI

struct StatsView: View {
    @State private var segment: StatsSegment = .today
    @State private var progress: [ExerciseProgress] = []
    @State private var workoutDays: (done: Int, goal: Int) = (0, 0)

    enum StatsSegment: String, CaseIterable, Identifiable {
        case today = "今日"
        case week = "本周"
        case month = "本月"
        var id: String { rawValue }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Picker("范围", selection: $segment) {
                        ForEach(StatsSegment.allCases) { s in
                            Text(s.rawValue).tag(s)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)

                    if segment != .today {
                        weekGoalCard
                    }

                    LazyVStack(spacing: 12) {
                        ForEach(progress) { p in
                            ProgressRow(progress: p)
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical)
            }
            .navigationTitle("统计")
            .background(Theme.background.ignoresSafeArea())
            .onAppear { reload() }
            .onChange(of: segment) { _ in reload() }
        }
    }

    private var weekGoalCard: some View {
        let ratio = workoutDays.goal > 0 ? min(1, Double(workoutDays.done) / Double(workoutDays.goal)) : 0
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("训练天数")
                Spacer()
                Text("\(workoutDays.done)/\(workoutDays.goal) 天").font(.caption)
            }
            ProgressView(value: ratio).tint(Theme.primary)
        }
        .padding()
        .background(Theme.secondaryBackground, in: RoundedRectangle(cornerRadius: Theme.cornerRadius))
        .padding(.horizontal)
    }

    private func reload() {
        switch segment {
        case .today: progress = StatsAggregator.todayProgress()
        case .week: progress = StatsAggregator.weekProgress()
        case .month: progress = StatsAggregator.monthProgress()
        }
        workoutDays = StatsAggregator.weeklyWorkoutDays()
    }
}

struct ProgressRow: View {
    let progress: ExerciseProgress

    var body: some View {
        HStack(spacing: 10) {
            Text(ExerciseLibrary.shared.exercise(withId: progress.exerciseId)?.localizedName ?? progress.exerciseId)
                .frame(width: 80, alignment: .leading)
            ProgressView(value: progress.ratio).tint(Theme.primary)
            Text("\(progress.current)").font(.caption).foregroundStyle(.secondary)
                .frame(width: 44, alignment: .trailing)
        }
    }
}
