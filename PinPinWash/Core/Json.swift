import Foundation

/// 与 Android 端 Gson JsonObject 对应的便捷取值扩展。
/// 接口返回统一用 `[String: Any]` 表示（JSONSerialization 的结果）。
typealias JO = [String: Any]

extension Dictionary where Key == String, Value == Any {

    func str(_ key: String) -> String {
        guard let v = self[key], !(v is NSNull) else { return "" }
        if let s = v as? String { return s }
        if let n = v as? NSNumber { return n.stringValue }
        return ""
    }

    func num(_ key: String, def: Double = 0.0) -> Double {
        guard let v = self[key], !(v is NSNull) else { return def }
        if let n = v as? NSNumber { return n.doubleValue }
        if let s = v as? String { return Double(s) ?? def }
        return def
    }

    func int(_ key: String, def: Int = 0) -> Int {
        guard let v = self[key], !(v is NSNull) else { return def }
        if let n = v as? NSNumber { return n.intValue }
        if let s = v as? String { return Int(s) ?? def }
        return def
    }

    /// 雪花 ID 等大整数按 Int64 读取，避免溢出
    func long(_ key: String, def: Int64 = 0) -> Int64 {
        guard let v = self[key], !(v is NSNull) else { return def }
        if let n = v as? NSNumber { return n.int64Value }
        if let s = v as? String { return Int64(s) ?? def }
        return def
    }

    /// 宽松布尔：兼容 true/false、1/0、"1"/"true"
    func bool(_ key: String, def: Bool = false) -> Bool {
        guard let v = self[key], !(v is NSNull) else { return def }
        if let n = v as? NSNumber {
            if CFGetTypeID(n) == CFBooleanGetTypeID() { return n.boolValue }
            return n.doubleValue != 0
        }
        if let s = v as? String {
            let t = s.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            return t == "1" || t == "true"
        }
        return def
    }

    func obj(_ key: String) -> JO? {
        self[key] as? JO
    }

    func arr(_ key: String) -> [JO] {
        guard let raw = self[key] else { return [] }
        if let list = raw as? [Any] {
            return list.compactMap { $0 as? JO }
        }
        return []
    }

    /// 字符串数组字段（兼容后端把数组序列化成 JSON 字符串）
    func strArr(_ key: String) -> [String] {
        guard let raw = self[key], !(raw is NSNull) else { return [] }
        if let list = raw as? [Any] {
            return list.compactMap {
                if let s = $0 as? String { let t = s.trimmingCharacters(in: .whitespacesAndNewlines); return t.isEmpty ? nil : t }
                if let n = $0 as? NSNumber { return n.stringValue }
                return nil
            }
        }
        if let s = raw as? String {
            let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
            if t.isEmpty { return [] }
            if t.hasPrefix("["), let data = t.data(using: .utf8),
               let list = try? JSONSerialization.jsonObject(with: data) as? [Any] {
                return list.compactMap { ($0 as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
            }
            return [t]
        }
        return []
    }

    /// 金额展示：整数不带小数，否则保留两位
    func money(_ key: String) -> String {
        let v = num(key, def: 0)
        if v.truncatingRemainder(dividingBy: 1) == 0 { return String(Int64(v)) }
        return String(format: "%.2f", v)
    }

    /// {颜色:红, 尺寸:L} -> "红 / L"
    static func specText(_ obj: JO?) -> String {
        guard let obj = obj else { return "" }
        return obj.keys.sorted().map { k -> String in
            let v = obj[k]
            if v is NSNull { return "" }
            if let s = v as? String { return s }
            if let n = v as? NSNumber { return n.stringValue }
            return ""
        }.joined(separator: " / ")
    }
}

extension Array where Element == Any {
    func compactObjects() -> [JO] { compactMap { $0 as? JO } }
}

/// 从任意 JSON 值安全取出对象 / 数组
func asJO(_ v: Any?) -> JO? {
    if let d = v as? JO { return d }
    if let s = v as? String, let data = s.data(using: .utf8),
       let obj = try? JSONSerialization.jsonObject(with: data) as? JO { return obj }
    return nil
}

func asArray(_ v: Any?) -> [Any] {
    if let a = v as? [Any] { return a }
    if let s = v as? String, let data = s.data(using: .utf8),
       let a = try? JSONSerialization.jsonObject(with: data) as? [Any] { return a }
    return []
}

func asJOs(_ v: Any?) -> [JO] { asArray(v).compactMap { $0 as? JO } }

func asString(_ v: Any?) -> String {
    guard let v = v, !(v is NSNull) else { return "" }
    if let s = v as? String { return s }
    if let n = v as? NSNumber { return n.stringValue }
    return ""
}

func moneyString(_ v: Double) -> String {
    if v.truncatingRemainder(dividingBy: 1) == 0 { return String(Int64(v)) }
    return String(format: "%.2f", v)
}