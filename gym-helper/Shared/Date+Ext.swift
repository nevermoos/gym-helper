import Foundation

/// 日期区间辅助（移植自 AthletlQ，统一以周一为一周起点）。
extension Date {
    static var startOfDay: Date {
        Calendar.current.startOfDay(for: Date())
    }

    /// 周一为起点的一周开始时间。
    static var startOfWeek: Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = 2 // Monday
        let components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: Date())
        return calendar.date(from: components) ?? Date()
    }

    static var startOfMonth: Date {
        let components = Calendar.current.dateComponents([.year, .month], from: Date())
        return Calendar.current.date(from: components) ?? Date()
    }

    static var endOfMonth: Date {
        var components = DateComponents()
        components.month = 1
        components.day = -1
        let start = Calendar.current.date(from: Calendar.current.dateComponents([.year, .month], from: Date())) ?? Date()
        return Calendar.current.date(byAdding: components, to: start) ?? Date()
    }

    static var oneWeekAgo: Date {
        Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
    }

    static var oneMonthAgo: Date {
        Calendar.current.date(byAdding: .month, value: -1, to: Date()) ?? Date()
    }

    static var threeMonthsAgo: Date {
        Calendar.current.date(byAdding: .month, value: -3, to: Date()) ?? Date()
    }

    static var oneYearAgo: Date {
        Calendar.current.date(byAdding: .year, value: -1, to: Date()) ?? Date()
    }

    static var startOfYear: Date {
        let components = Calendar.current.dateComponents([.year], from: Date())
        return Calendar.current.date(from: components) ?? Date()
    }

    /// 指定日期所在月份的起止（用于历史聚合）。
    static func monthRange(for date: Date) -> (start: Date, end: Date) {
        let start = Calendar.current.date(from: Calendar.current.dateComponents([.year, .month], from: date)) ?? date
        var components = DateComponents()
        components.month = 1
        components.day = -1
        let end = Calendar.current.date(byAdding: components, to: start) ?? date
        return (start, end)
    }

    /// 指定日期所在周（周一~周日）的起止。
    static func weekRange(for date: Date) -> (start: Date, end: Date) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = 2
        let components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        let start = calendar.date(from: components) ?? date
        let end = calendar.date(byAdding: .day, value: 7, to: start) ?? date
        return (start, end)
    }

    var dayKey: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: self)
    }
}
