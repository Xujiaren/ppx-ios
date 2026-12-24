import Foundation

/// 日期格式化的轻量缓存
enum Fmt {
    private static var formatters: [String: DateFormatter] = [:]
    private static let lock = NSLock()

    static func of(_ pattern: String) -> DateFormatter {
        lock.lock(); defer { lock.unlock() }
        if let f = formatters[pattern] { return f }
        let f = DateFormatter()
        f.dateFormat = pattern
        f.locale = Locale(identifier: "zh_CN")
        f.calendar = Calendar(identifier: .gregorian)
        formatters[pattern] = f
        return f
    }

    static func format(_ pattern: String, _ date: Date) -> String { of(pattern).string(from: date) }
    static func format(_ pattern: String, _ time: TimeInterval) -> String { format(pattern, Date(timeIntervalSince1970: time)) }
    static func today(_ pattern: String = "yyyy/MM/dd") -> String { format(pattern, Date()) }
}