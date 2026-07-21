import SwiftUI

struct ProfileView: View {
    @AppStorage("user_nickname") private var nickname = "健身伙伴"
    @AppStorage("steps_goal") private var stepsGoal = 10000
    @AppStorage("energy_goal") private var energyGoal = 500
    @AppStorage("exercise_goal") private var exerciseGoal = 30

    private var initial: String {
        let name = nickname.isEmpty ? "我" : nickname
        return String(name.prefix(1))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    profileHeader
                    settingsCard
                    goalsCard
                }
                .padding(16)
            }
            .navigationTitle("我的")
            .navigationBarTitleDisplayMode(.large)
            .background(Theme.background.ignoresSafeArea())
        }
    }

    private var profileHeader: some View {
        Card {
            HStack(spacing: 16) {
                ZStack {
                    AppGradient.primary
                        .frame(width: 64, height: 64)
                        .clipShape(Circle())
                    Text(initial)
                        .font(.titleMedium)
                        .foregroundStyle(.white)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(nickname.isEmpty ? "健身伙伴" : nickname)
                        .font(.titleMedium)
                        .foregroundStyle(Theme.textPrimary)
                    Text("加油，今天也要动起来")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
        }
    }

    private var settingsCard: some View {
        NavigationLink {
            SettingsView()
        } label: {
            Card {
                HStack(spacing: 12) {
                    ZStack {
                        Theme.primary.opacity(0.14)
                            .frame(width: 32, height: 32)
                            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                        Image(systemName: "gearshape.fill").foregroundStyle(Theme.primary)
                    }
                    Text("设置").foregroundStyle(Theme.textPrimary)
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(.secondary)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private var goalsCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeader(title: "我的目标", icon: "flag.fill")
                GoalRow(icon: "figure.walk", label: "每日步数", value: "\(stepsGoal)")
                GoalRow(icon: "flame.fill", label: "活动能量", value: "\(energyGoal) 千卡")
                GoalRow(icon: "timer", label: "锻炼时长", value: "\(exerciseGoal) 分钟")
            }
        }
    }
}

/// 目标行。
struct GoalRow: View {
    let icon: String
    let label: String
    let value: String

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Theme.primary.opacity(0.14)
                    .frame(width: 32, height: 32)
                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                Image(systemName: icon).foregroundStyle(Theme.primary)
            }
            Text(label).font(.subhead).foregroundStyle(Theme.textPrimary)
            Spacer()
            Text(value).font(.subhead).foregroundStyle(.secondary)
        }
    }
}
