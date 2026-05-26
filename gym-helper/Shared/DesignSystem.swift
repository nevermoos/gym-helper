import SwiftUI

// MARK: - 设计系统（还原 ardot 视觉交互稿）

/// 主题色板与渐变。主题主色为橘黄 #FF7A1A，配套暖色渐变与语义化辅助色。
enum AppGradient {
    /// 主渐变（亮橘 → 深橘），用于主要按钮、选中态、强调。
    static let primary = LinearGradient(
        colors: [Color(hex: "FF9A3D"), Color(hex: "FF6A00")],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )
    static let primaryVertical = LinearGradient(
        colors: [Color(hex: "FF9A3D"), Color(hex: "FF6A00")],
        startPoint: .top, endPoint: .bottom
    )
    /// 柔和橘色渐变，用于卡片底纹 / 空状态背景。
    static let soft = LinearGradient(
        colors: [Color(hex: "FFF1E6"), Color(hex: "FFE3CC")],
        startPoint: .top, endPoint: .bottom
    )
    /// 活动圆环渐变：能量 / 锻炼 / 站立。
    static let ringEnergy = LinearGradient(colors: [Color(hex: "FFC24B"), Color(hex: "FF6A00")], startPoint: .top, endPoint: .bottom)
    static let ringExercise = LinearGradient(colors: [Color(hex: "FF9A6B"), Color(hex: "FF5E3A")], startPoint: .top, endPoint: .bottom)
    static let ringStand = LinearGradient(colors: [Color(hex: "34D399"), Color(hex: "059669")], startPoint: .top, endPoint: .bottom)
}

extension Theme {
    /// 设计稿统一的圆角尺寸（卡片 20，小块 14）。
    static let cardRadius: CGFloat = 20
    static let smallRadius: CGFloat = 14

    /// 卡片阴影（柔和、向下偏移，营造层次）。
    static let cardShadow: (color: Color, radius: CGFloat, y: CGFloat) = (Color.black.opacity(0.07), 14, 6)

    /// 字号层级（在原有层级基础上补充展示/说明字号）。
    static let display = Font.system(size: 34, weight: .bold)
    static let headline = Font.system(size: 17, weight: .semibold)
    static let subhead = Font.system(size: 15, weight: .medium)
    static let footnote = Font.system(size: 12, weight: .regular)
}

extension Color {
    /// 由十六进制字符串构造颜色，支持 `#RRGGBB` 与 `RRGGBB`。
    init(hex: String) {
        let h = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: h).scanHexInt64(&int)
        let r, g, b: UInt64
        switch h.count {
        case 8:
            r = (int >> 16) & 0xFF; g = (int >> 8) & 0xFF; b = int & 0xFF
        case 6:
            r = (int >> 16) & 0xFF; g = (int >> 8) & 0xFF; b = int & 0xFF
        default:
            r = 0; g = 0; b = 0
        }
        self.init(.sRGB,
                  red: Double(r) / 255,
                  green: Double(g) / 255,
                  blue: Double(b) / 255,
                  opacity: 1)
    }
}

// MARK: - 卡片 / 容器

/// 统一卡片样式：浅底、大圆角、柔和阴影。
struct Card<Content: View>: View {
    let content: Content
    var radius: CGFloat
    var showShadow: Bool

    init(radius: CGFloat = Theme.cardRadius, showShadow: Bool = true, @ViewBuilder content: () -> Content) {
        self.radius = radius
        self.showShadow = showShadow
        self.content = content()
    }

    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.secondaryBackground, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .if(showShadow) { view in
                view.shadow(color: Theme.cardShadow.color, radius: Theme.cardShadow.radius, y: Theme.cardShadow.y)
            }
    }
}

extension View {
    /// 条件修饰符。
    @ViewBuilder func `if`<Content: View>(_ condition: Bool, transform: (Self) -> Content) -> some View {
        if condition { transform(self) } else { self }
    }

    /// 套用统一卡片外观，不改变内部 padding。
    func cardBackground(radius: CGFloat = Theme.cardRadius) -> some View {
        self.background(
            Theme.secondaryBackground,
            in: RoundedRectangle(cornerRadius: radius, style: .continuous)
        )
        .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
        .shadow(color: Theme.cardShadow.color, radius: Theme.cardShadow.radius, y: Theme.cardShadow.y)
    }
}

// MARK: - 按钮

/// 主按钮：橘黄渐变胶囊，白字。
struct PrimaryButton: View {
    let title: String
    var icon: String? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon { Image(systemName: icon) }
                Text(title)
            }
            .font(.headline)
            .foregroundStyle(.white)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity)
            .background(AppGradient.primary, in: Capsule())
            .shadow(color: Theme.primary.opacity(0.35), radius: 10, y: 4)
        }
        .buttonStyle(.plain)
    }
}

/// 次按钮：描边 / 浅底胶囊。
struct SecondaryButton: View {
    let title: String
    var icon: String? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let icon { Image(systemName: icon) }
                Text(title)
            }
            .font(.subhead)
            .foregroundStyle(Theme.primary)
            .padding(.vertical, 10)
            .padding(.horizontal, 16)
            .background(Theme.primary.opacity(0.1), in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

/// 圆形图标按钮（控制坞工具）。
struct IconButton: View {
    let systemImage: String
    var filled: Bool = false
    var active: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(active ? .white : Theme.textPrimary)
                .frame(width: 46, height: 46)
                .background(
                    active ? AnyShapeStyle(AppGradient.primary) : AnyShapeStyle(Color(.tertiarySystemFill)),
                    in: Circle()
                )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 选择标签（Chip）

struct Chip: View {
    let title: String
    var icon: String? = nil
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let icon {
                    Image(systemName: icon).font(.system(size: 13, weight: .semibold))
                }
                Text(title).font(.subhead)
            }
            .foregroundStyle(isSelected ? .white : Theme.textPrimary)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(
                isSelected ? AnyShapeStyle(AppGradient.primary) : AnyShapeStyle(Color(.tertiarySystemFill)),
                in: Capsule()
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 分段控件（滑块胶囊）

struct SegmentedControl<T: Hashable & Identifiable>: View {
    let items: [T]
    @Binding var selection: T
    let title: (T) -> String
    @Namespace private var ns

    var body: some View {
        HStack(spacing: 0) {
            ForEach(items) { item in
                Button {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.72)) { selection = item }
                } label: {
                    Text(title(item))
                        .font(.subhead)
                        .foregroundStyle(selection == item ? .white : Theme.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background {
                            if selection == item {
                                Capsule()
                                    .fill(AppGradient.primary)
                                    .matchedGeometryEffect(id: "segment", in: ns)
                            }
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(Color(.tertiarySystemFill), in: Capsule())
    }
}

// MARK: - 骨架屏

struct Skeleton: View {
    var radius: CGFloat = 10
    @State private var phase: CGFloat = -1

    var body: some View {
        Color(.systemFill)
            .overlay(
                LinearGradient(
                    colors: [.clear, .white.opacity(0.55), .clear],
                    startPoint: .leading, endPoint: .trailing
                )
                .frame(width: 180)
                .offset(x: phase * 200)
            )
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .onAppear {
                withAnimation(.linear(duration: 1.3).repeatForever(autoreverses: false)) {
                    phase = 1
                }
            }
    }
}

// MARK: - 活动圆环

/// 渐变描边活动圆环，进入时从 0 动画到目标进度。
struct ActivityRing: View {
    let progress: Double
    let gradient: LinearGradient
    let center: String
    let sub: String
    var lineWidth: CGFloat = 12

    @State private var animated: Double = 0

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color(.systemFill), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: min(max(animated, 0), 1))
                .stroke(gradient, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 2) {
                Text(center).font(.system(size: 18, weight: .bold)).foregroundStyle(Theme.textPrimary)
                Text(sub).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .onAppear { withAnimation(.easeOut(duration: 0.9)) { animated = progress } }
        .onChange(of: progress) { _ in withAnimation(.easeOut(duration: 0.6)) { animated = progress } }
    }
}

// MARK: - 运动图标映射（设计稿动作 chip 图标）

extension ExerciseConfig {
    /// 各动作对应的 SF Symbol（用于 chip / 列表图标）。
    var iconName: String {
        switch id {
        case "squat": return "figure.strengthtraining.traditional"
        case "pushup": return "figure.push.up"
        case "situp": return "figure.core.training"
        case "bicep_curl": return "dumbbell"
        case "lateral_raise": return "figure.arms.open"
        case "overhead_press": return "figure.strengthtraining.traditional"
        case "leg_raise": return "figure.walk"
        case "knee_raise": return "figure.walk"
        case "knee_press": return "figure.walk"
        case "crunch": return "figure.core.training"
        case "pullup": return "figure.pull.up"
        default: return "figure.walk"
        }
    }
}
