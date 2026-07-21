import SwiftUI
import UIKit

/// 外观模式（跟随系统 / 浅色 / 深色）。
enum SettingsAppearance: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var title: String {
        switch self {
        case .system: return "跟随系统"
        case .light: return "浅色"
        case .dark: return "深色"
        }
    }
    var uiStyle: UIUserInterfaceStyle {
        switch self {
        case .system: return .unspecified
        case .light: return .light
        case .dark: return .dark
        }
    }
    func apply() {
        if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
            scene.windows.forEach { $0.overrideUserInterfaceStyle = uiStyle }
        }
    }
}

struct SettingsView: View {
    @AppStorage("user_nickname") private var nickname = "健身伙伴"
    @AppStorage("exercise_goal") private var exerciseGoal = 30
    @AppStorage("sound_enabled") private var soundEnabled = true
    @AppStorage("appearance") private var appearanceRaw = SettingsAppearance.system.rawValue

    @State private var showAbout = false
    @State private var showClearConfirm = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                generalCard
                experienceCard
                aboutCard
            }
            .padding(16)
        }
        .navigationTitle("设置")
        .navigationBarTitleDisplayMode(.inline)
        .background(Theme.background.ignoresSafeArea())
        .sheet(isPresented: $showAbout) { AboutSheet() }
        .alert("清除数据", isPresented: $showClearConfirm) {
            Button("取消", role: .cancel) {}
            Button("清除", role: .destructive) { SessionStore.shared.clearAll() }
        } message: {
            Text("将删除全部本地训练记录，此操作不可撤销。")
        }
    }

    private var generalCard: some View {
        Card {
            VStack(spacing: 14) {
                SectionHeader(title: "通用", icon: "gearshape")
                VStack(alignment: .leading, spacing: 6) {
                    Text("昵称").font(.footnote).foregroundStyle(.secondary)
                    TextField("昵称", text: $nickname)
                        .textFieldStyle(.roundedBorder)
                }
                Divider()
                VStack(alignment: .leading, spacing: 6) {
                    Text("每日锻炼目标：\(exerciseGoal) 分钟")
                        .font(.footnote).foregroundStyle(.secondary)
                    Stepper(value: $exerciseGoal, in: 5...180, step: 5) { EmptyView() }
                        .labelsHidden()
                }
            }
        }
    }

    private var experienceCard: some View {
        Card {
            VStack(spacing: 14) {
                SectionHeader(title: "体验", icon: "slider.horizontal.3")
                Toggle(isOn: $soundEnabled) {
                    Label("计数提示音", systemImage: "speaker.wave.2.fill")
                        .foregroundStyle(Theme.textPrimary)
                }
                .tint(Theme.primary)
                Divider()
                VStack(alignment: .leading, spacing: 8) {
                    Text("外观").font(.footnote).foregroundStyle(.secondary)
                    Picker("外观", selection: $appearanceRaw) {
                        ForEach(SettingsAppearance.allCases) { a in
                            Text(a.title).tag(a.rawValue)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: appearanceRaw) { newValue in
                        if let a = SettingsAppearance(rawValue: newValue) { a.apply() }
                    }
                }
            }
        }
    }

    private var aboutCard: some View {
        Card {
            VStack(spacing: 12) {
                SectionHeader(title: "关于", icon: "info.circle")
                Button {
                    showAbout = true
                } label: {
                    HStack {
                        Text("关于 Gym Helper").foregroundStyle(Theme.textPrimary)
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(.secondary)
                    }
                }
                .buttonStyle(.plain)
                Divider()
                Button(role: .destructive) {
                    showClearConfirm = true
                } label: {
                    HStack {
                        Text("清除训练数据").foregroundStyle(.red)
                        Spacer()
                        Image(systemName: "trash").foregroundStyle(.red)
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// 关于弹窗。
struct AboutSheet: View {
    @Environment(\.dismiss) private var dismiss

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }
    private var build: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    ZStack {
                        AppGradient.primary
                            .frame(width: 84, height: 84)
                            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        Image(systemName: "figure.strengthtraining.traditional")
                            .font(.system(size: 40, weight: .bold))
                            .foregroundStyle(.white)
                    }
                    Text("Gym Helper").font(.titleMedium)
                    Text("用摄像头 AI 实时计数，让每一次训练都被看见。")
                        .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    VStack(spacing: 8) {
                        HStack {
                            Text("版本").foregroundStyle(.secondary)
                            Spacer()
                            Text(appVersion).foregroundStyle(Theme.textPrimary)
                        }
                        HStack {
                            Text("构建").foregroundStyle(.secondary)
                            Spacer()
                            Text(build).foregroundStyle(Theme.textPrimary)
                        }
                    }
                    .font(.subhead)
                    .padding(16)
                    .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: Theme.smallRadius, style: .continuous))
                }
                .padding(24)
            }
            .navigationTitle("关于")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}
