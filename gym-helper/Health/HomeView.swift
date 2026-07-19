import SwiftUI

struct HomeView: View {
    @StateObject private var viewModel = HomeViewModel()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    ringSection
                    HStack(spacing: 12) {
                        stepCard
                        heartCard
                    }
                    todayTrainingSection
                    recentWorkoutsSection
                }
                .padding()
            }
            .navigationTitle("今日")
            .background(Theme.background.ignoresSafeArea())
            .task { await viewModel.load() }
            .refreshable { await viewModel.load() }
        }
    }

    private var ringSection: some View {
        HStack(spacing: 16) {
            RingView(progress: viewModel.energy / viewModel.energyGoal, color: Theme.primary,
                     center: "\(Int(viewModel.energy))", sub: "千卡")
            RingView(progress: viewModel.exercise / viewModel.exerciseGoal, color: .orange,
                     center: "\(Int(viewModel.exercise))", sub: "分钟")
            RingView(progress: Double(viewModel.stand) / viewModel.standGoal, color: .green,
                     center: "\(viewModel.stand)", sub: "站立")
        }
        .padding()
        .background(Theme.secondaryBackground, in: RoundedRectangle(cornerRadius: Theme.cornerRadius))
    }

    private var stepCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("步数", systemImage: "figure.walk").font(.caption).foregroundStyle(.secondary)
            Text(Double(viewModel.steps).formattedNumberString()).font(.titleMedium)
            Text("今日累计").font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Theme.secondaryBackground, in: RoundedRectangle(cornerRadius: Theme.cornerRadius))
    }

    private var heartCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("心率", systemImage: "heart.fill").font(.caption).foregroundStyle(.secondary)
            if let hr = viewModel.heartRate {
                Text("\(Int(hr))").font(.titleMedium)
                Text("bpm 最新").font(.caption).foregroundStyle(.secondary)
            } else {
                Text("--").font(.titleMedium)
                Text("暂无数据").font(.caption).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Theme.secondaryBackground, in: RoundedRectangle(cornerRadius: Theme.cornerRadius))
    }

    private var todayTrainingSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("今日训练").font(.titleMedium)
            if viewModel.todayTraining.isEmpty {
                Text("暂无记录，去“训练”页开始计数吧")
                    .font(.caption).foregroundStyle(.secondary)
            } else {
                ForEach(viewModel.todayTraining) { p in
                    TrainingRow(progress: p)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Theme.secondaryBackground, in: RoundedRectangle(cornerRadius: Theme.cornerRadius))
    }

    private var recentWorkoutsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("近期锻炼").font(.titleMedium)
            if viewModel.workouts.isEmpty {
                Text("暂无 HealthKit 锻炼记录")
                    .font(.caption).foregroundStyle(.secondary)
            } else {
                ForEach(viewModel.workouts.prefix(5)) { w in
                    HStack(spacing: 12) {
                        Image(systemName: w.image).foregroundStyle(w.tintColor)
                            .frame(width: 24)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(w.title).font(.bodyRegular)
                            Text(w.date, style: .date).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(w.duration).font(.caption)
                            Text(w.calories).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Theme.secondaryBackground, in: RoundedRectangle(cornerRadius: Theme.cornerRadius))
    }
}

struct RingView: View {
    let progress: Double
    let color: Color
    let center: String
    let sub: String

    var body: some View {
        VStack {
            ZStack {
                Circle().stroke(color.opacity(0.15), lineWidth: 10)
                Circle()
                    .trim(from: 0, to: CGFloat(min(max(progress, 0), 1)))
                    .stroke(color, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 0) {
                    Text(center).font(.headline)
                    Text(sub).font(.caption2).foregroundStyle(.secondary)
                }
            }
            .frame(width: 84, height: 84)
        }
    }
}

struct TrainingRow: View {
    let progress: ExerciseProgress

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(ExerciseLibrary.shared.exercise(withId: progress.exerciseId)?.localizedName ?? progress.exerciseId)
                Spacer()
                Text("\(progress.current)/\(progress.goal)").font(.caption).foregroundStyle(.secondary)
            }
            ProgressView(value: progress.ratio)
                .tint(Theme.primary)
        }
    }
}
