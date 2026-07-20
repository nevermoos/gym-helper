import SwiftUI

struct HomeView: View {
    @StateObject private var viewModel = HomeViewModel()

    var body: some View {
        NavigationStack {
            ScrollView {
                if viewModel.isLoading {
                    loadingContent
                } else {
                    loadedContent
                }
            }
            .navigationTitle("今日")
            .navigationBarTitleDisplayMode(.large)
            .background(Theme.background.ignoresSafeArea())
            .task { await viewModel.load() }
            .refreshable { await viewModel.load() }
        }
    }

    // MARK: - 已加载

    private var loadedContent: some View {
        VStack(spacing: 16) {
            ringCard
            HStack(spacing: 12) {
                stepCard
                heartCard
            }
            todayTrainingCard
            recentWorkoutsCard
        }
        .padding(16)
    }

    private var ringCard: some View {
        Card {
            VStack(spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("今日活动").font(.titleMedium).foregroundStyle(Theme.textPrimary)
                        Text("完成你的三个圆环，保持好状态").font(.footnote).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "flame.fill")
                        .font(.titleMedium)
                        .foregroundStyle(Theme.primary)
                }
                HStack(spacing: 16) {
                    ring(progress: viewModel.energy / viewModel.energyGoal,
                         gradient: AppGradient.ringEnergy,
                         center: "\(Int(viewModel.energy))", sub: "千卡")
                    ring(progress: viewModel.exercise / viewModel.exerciseGoal,
                         gradient: AppGradient.ringExercise,
                         center: "\(Int(viewModel.exercise))", sub: "分钟")
                    ring(progress: Double(viewModel.stand) / viewModel.standGoal,
                         gradient: AppGradient.ringStand,
                         center: "\(viewModel.stand)", sub: "站立")
                }
            }
        }
    }

    private func ring(progress: Double, gradient: LinearGradient, center: String, sub: String) -> some View {
        ActivityRing(progress: progress, gradient: gradient, center: center, sub: sub)
            .frame(width: 88, height: 88)
    }

    private var stepCard: some View {
        MetricCard(icon: "figure.walk", tint: Color(hex: "FF6A00"),
                   label: "步数", value: Double(viewModel.steps).formattedNumberString(),
                   sub: "今日累计")
    }

    private var heartCard: some View {
        MetricCard(icon: "heart.fill", tint: .red,
                   label: "心率",
                   value: viewModel.heartRate.map { "\(Int($0))" } ?? "--",
                   sub: viewModel.heartRate != nil ? "bpm 最新" : "暂无数据")
    }

    private var todayTrainingCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "今日训练", icon: "figure.walk")
                if viewModel.todayTraining.isEmpty {
                    EmptyHint(text: "暂无记录，去“训练”页开始计数吧", icon: "figure.walk")
                } else {
                    ForEach(viewModel.todayTraining) { p in
                        TrainingRow(progress: p)
                    }
                }
            }
        }
    }

    private var recentWorkoutsCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "近期锻炼", icon: "waveform.path.ecg")
                if viewModel.workouts.isEmpty {
                    EmptyHint(text: "暂无健康 App 锻炼记录", icon: "heart.text.square")
                } else {
                    ForEach(viewModel.workouts.prefix(5)) { w in
                        WorkoutRow(workout: w)
                    }
                }
            }
        }
    }

    // MARK: - 加载骨架

    private var loadingContent: some View {
        VStack(spacing: 16) {
            Card {
                VStack(spacing: 14) {
                    HStack {
                        Skeleton(radius: 8).frame(width: 120, height: 18)
                        Spacer()
                    }
                    HStack(spacing: 16) {
                        ForEach(0..<3, id: \.self) { _ in
                            Skeleton(radius: 44).frame(width: 88, height: 88)
                        }
                    }
                }
            }
            HStack(spacing: 12) {
                Card { Skeleton().frame(height: 70) }
                Card { Skeleton().frame(height: 70) }
            }
            Card {
                VStack(alignment: .leading, spacing: 12) {
                    Skeleton(radius: 8).frame(width: 100, height: 18)
                    ForEach(0..<2, id: \.self) { _ in
                        Skeleton().frame(height: 28)
                    }
                }
            }
        }
        .padding(16)
    }
}

// MARK: - 小组件

/// 指标卡（图标徽标 + 数值）。
struct MetricCard: View {
    let icon: String
    let tint: Color
    let label: String
    let value: String
    let sub: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack {
                tint.opacity(0.14)
                    .frame(width: 34, height: 34)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                Image(systemName: icon).foregroundStyle(tint)
            }
            Text(label).font(.footnote).foregroundStyle(.secondary)
            Text(value).font(.titleMedium).foregroundStyle(Theme.textPrimary)
            Text(sub).font(.footnote).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Theme.secondaryBackground, in: RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
        .shadow(color: Theme.cardShadow.color, radius: Theme.cardShadow.radius, y: Theme.cardShadow.y)
    }
}

/// 卡片小标题（图标 + 文字）。
struct SectionHeader: View {
    let title: String
    var icon: String? = nil

    var body: some View {
        HStack(spacing: 6) {
            if let icon {
                Image(systemName: icon).font(.subhead).foregroundStyle(Theme.primary)
            }
            Text(title).font(.titleMedium).foregroundStyle(Theme.textPrimary)
        }
    }
}

/// 空状态提示。
struct EmptyHint: View {
    let text: String
    var icon: String = "tray"

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon).foregroundStyle(Theme.textSecondary)
            Text(text).font(.subhead).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 近期锻炼单行。
struct WorkoutRow: View {
    let workout: Workout

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                workout.tintColor.opacity(0.14)
                    .frame(width: 38, height: 38)
                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                Image(systemName: workout.image).foregroundStyle(workout.tintColor)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(workout.title).font(.bodyRegular).foregroundStyle(Theme.textPrimary)
                Text(workout.date, style: .date).font(.footnote).foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(workout.duration).font(.subhead).foregroundStyle(Theme.textPrimary)
                Text(workout.calories).font(.footnote).foregroundStyle(.secondary)
            }
        }
    }
}

/// 今日训练进度行。
struct TrainingRow: View {
    let progress: ExerciseProgress

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                let ex = ExerciseLibrary.shared.exercise(withId: progress.exerciseId)
                if let ex {
                    Image(systemName: ex.iconName)
                        .font(.subhead).foregroundStyle(Theme.primary)
                        .frame(width: 20)
                }
                Text(ex?.localizedName ?? progress.exerciseId)
                    .font(.subhead).foregroundStyle(Theme.textPrimary)
                Spacer()
                Text("\(progress.current)/\(progress.goal)")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            ProgressView(value: progress.ratio)
                .tint(Theme.primary)
        }
    }
}
