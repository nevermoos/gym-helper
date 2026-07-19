import SwiftUI

struct StatsView: View {
    @State private var segment: StatsSegment = .today
    @State private var progress: [ExerciseProgress] = []
    @State private var workoutDays: (done: Int, goal: Int) = (0, 0)
    @State private var recentSessions: [WorkoutSession] = []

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

                    recentSessionsSection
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

    private var recentSessionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("最近训练").font(.titleMedium).foregroundStyle(Theme.textPrimary)
            if recentSessions.isEmpty {
                Text("暂无记录，去「训练」页开始并保存吧～")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(Theme.secondaryBackground, in: RoundedRectangle(cornerRadius: Theme.cornerRadius))
            } else {
                ForEach(recentSessions) { session in
                    HStack(spacing: 12) {
                        Image(systemName: "figure.walk")
                            .foregroundStyle(Theme.primary)
                            .frame(width: 28)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(session.exerciseName).font(.headline)
                            Text(session.start.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("\(session.reps) 次")
                                .font(.headline).foregroundStyle(Theme.primary)
                            Text(session.durationText)
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .padding()
                    .background(Theme.secondaryBackground, in: RoundedRectangle(cornerRadius: Theme.cornerRadius))
                }
            }
        }
        .padding(.horizontal)
    }

    private func reload() {
        switch segment {
        case .today: progress = StatsAggregator.todayProgress()
        case .week: progress = StatsAggregator.weekProgress()
        case .month: progress = StatsAggregator.monthProgress()
        }
        workoutDays = StatsAggregator.weeklyWorkoutDays()
        recentSessions = SessionStore.shared.recent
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
