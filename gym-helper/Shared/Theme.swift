import SwiftUI

/// 橘黄主题色与通用样式。
enum Theme {
    static let primary = Color("ThemePrimary")
    static let accentLight = Color("ThemeAccentLight")
    static let background = Color("ThemeBackground")
    static let secondaryBackground = Color("ThemeSecondaryBackground")
    static let textPrimary = Color("ThemeTextPrimary")
    static let textSecondary = Color("ThemeTextSecondary")

    static let success = Color("ThemeSuccess")
    static let danger = Color("ThemeDanger")
    static let warning = Color("ThemeWarning")

    static let cornerRadius: CGFloat = 16
    static let shadowRadius: CGFloat = 8
    static let shadowColor: Color = Color.black.opacity(0.06)
}

extension Font {
    static let titleLarge = Font.system(size: 28, weight: .bold)
    static let titleMedium = Font.system(size: 20, weight: .semibold)
    static let bodyRegular = Font.system(size: 16, weight: .regular)
    static let caption = Font.system(size: 13, weight: .regular)
    static let subhead = Font.system(size: 15, weight: .medium)
    static let footnote = Font.system(size: 12, weight: .regular)
    static let display = Font.system(size: 34, weight: .bold)
    static let headline = Font.system(size: 17, weight: .semibold)
}
