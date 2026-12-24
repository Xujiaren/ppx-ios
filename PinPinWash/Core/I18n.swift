import Foundation

/// 多语言：文案来自 Resources/i18n/<section>.json（从原项目 utils/lang/*.js 转换而来）。
/// 用法：I18n.t("appLogin", "welcomeTitle")，或 T("appLogin")["welcomeTitle"]
enum I18n {

    private static var cache: [String: [String: [String: String]]] = [:]
    private static let lock = NSLock()

    private static func load(_ section: String) -> [String: [String: String]] {
        lock.lock()
        if let c = cache[section] { lock.unlock(); return c }
        lock.unlock()

        var map: [String: [String: String]] = [:]
        let candidates: [(String?, String)] = [("i18n", "json"), ("Resources/i18n", "json"), (nil, "json")]
        var loaded = false
        for (dir, ext) in candidates {
            let url = dir == nil ? Bundle.main.url(forResource: section, withExtension: ext)
                                 : Bundle.main.url(forResource: section, withExtension: ext, subdirectory: dir)
            guard let u = url, let data = try? Data(contentsOf: u),
                  let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { continue }
            for (lang, value) in obj {
                if let dict = value as? [String: Any] {
                    map[lang] = dict.mapValues { "\($0)" }
                }
            }
            loaded = true
            break
        }
        if !loaded {
            let jsonPath = "Resources/i18n/\(section).json"
            if let p = Bundle.main.path(forResource: jsonPath, ofType: nil), let data = try? Data(contentsOf: URL(fileURLWithPath: p)),
               let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] {
                for (lang, value) in obj {
                    if let dict = value as? [String: Any] { map[lang] = dict.mapValues { "\($0)" } }
                }
            }
        }
        lock.lock()
        cache[section] = map
        lock.unlock()
        return map
    }

    static func t(_ section: String, _ key: String) -> String {
        let all = load(section)
        let code = Store.langCode
        if let v = all[code]?[key] { return v }
        if let v = all["zh"]?[key] { return v }
        return key
    }
}

/// 简写：T("appLogin")["login"]
struct Section {
    let name: String
    subscript(key: String) -> String { I18n.t(name, key) }
}

func T(_ section: String) -> Section { Section(name: section) }