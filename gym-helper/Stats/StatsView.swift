import SwiftUI

struct StatsView: View {
    @State private var period: String = "今日"
    @State private var todayProgress: [ExerciseProgress] = []
    @State private var weekProgress: [ExerciseProgress] = []
    @State private var weekDays: (done: Int, goal: Int) = (0, 0)
    @State private var recentSessions: [WorkoutSession] = []

    private var weekRate: Double {
        Double(weekDays.done) / Double(max(weekDays.goal, 1))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Card {
                        SegmentedControl(items: ["今日", "本周"], selection: $period) { $0 }
                    }
                    if period == "今日" {
                        todaySection
                    } else {
                        weekSection
                    }
                }
                .padding(16)
            }
            .navigationTitle("统计")
            .navigationBarTitleDisplayMode(.large)
            .background(Theme.background.ignoresSafeArea())
            .onAppear { reload() }
        }
    }

    private func reload() {
        todayProgress = StatsAggregator.todayProgress()
        weekProgress = StatsAggregator.weekProgress()
        weekDays = StatsAggregator.weeklyWorkoutDays()
        recentSessions = SessionStore.shared.recent
    }

    private var todaySection: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "今日进度", icon: "target")
                if todayProgress.isEmpty {
                    EmptyHint(text: "今天还没有训练记录", icon: "target")
                } else {
                    ForEach(todayProgress) { p in
                        ProgressRow(progress: p)
                    }
                }
            }
        }
    }

    private var weekSection: some View {
        VStack(spacing: 16) {
            weekGoalCard
            Card {
                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "本周各动作", icon: "list.bullet")
                    if weekProgress.isEmpty {
                        EmptyHint(text: "本周还没有训练记录", icon: "list.bullet")
                    } else {
                        ForEach(weekProgress) { p in
                            ProgressRow(progress: p)
                        }
                    }
                }
            }
            recentCard
        }
    }

    private var weekGoalCard: some View {
        Card {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("本周训练天数").font(.footnote).foregroundStyle(.secondary)
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(weekDays.done)").font(.system(size: 30, weight: .bold)).foregroundStyle(Theme.primary)
                        Text("/ \(weekDays.goal)").font(.subhead).foregroundStyle(.secondary)
                    }
                    Text("目标完成度 \(Int(min(weekRate, 1) * 100))%")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Spacer()
                ActivityRing(progress: min(weekRate, 1),
                             gradient: AppGradient.primary,
                             center: "\(Int(min(weekRate, 1) * 100))",
                             sub: "%")
                    .frame(width: 88, height: 88)
            }
        }
    }

    private var recentCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "近期记录", icon: "clock")
                if recentSessions.isEmpty {
                    EmptyHint(text: "暂无记录", icon: "clock")
                } else {
                    ForEach(recentSessions) { s in
                        SessionRow(model: s)
                    }
                }
            }
        }
    }
}

/// 进度行（动作 + 当前/目标 + 进度条）。
struct ProgressRow: View {
    let progress: ExerciseProgress

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                if let ex = ExerciseLibrary.shared.exercise(withId: progress.exerciseId) {
                    Image(systemName: ex.iconName)
                        .font(.subhead).foregroundStyle(Theme.primary)
                        .frame(width: 20)
                }
                Text(ExerciseLibrary.shared.exercise(withId: progress.exerciseId)?.localizedName ?? "动作")
                    .font(.subhead).foregroundStyle(Theme.textPrimary)
                Spacer()
                Text("\(progress.current)/\(progress.goal)")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            ProgressView(value: progress.ratio).tint(Theme.primary)
        }
    }
}

/// 近期记录行。
struct SessionRow: View {
    let model: WorkoutSession

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Theme.primary.opacity(0.14)
                    .frame(width: 38, height: 38)
                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                Image(systemName: ExerciseLibrary.shared.exercise(withId: model.exerciseId)?.iconName ?? "figure.walk")
                    .foregroundStyle(Theme.primary)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(model.exerciseName).font(.subhead).foregroundStyle(Theme.textPrimary)
                Text(model.start, style: .date).font(.footnote).foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text("\(model.reps) 次").font(.subhead).foregroundStyle(Theme.textPrimary)
                Text(model.durationText).font(.footnote).foregroundStyle(.secondary)
            }
        }
    }
}
