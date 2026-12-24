import Foundation

/// 本地存储，对应 uniapp 的 uni.getStorageSync / setStorageSync。
/// Android 端用 SharedPreferences("ppx_store")，iOS 用 UserDefaults 同名键。
enum Store {

    private static let d = UserDefaults.standard
    private static var langCodeCache: String?

    static var token: String {
        get { d.string(forKey: "token") ?? "" }
        set { d.set(newValue, forKey: "token") }
    }

    static var userInfoJson: String {
        get { d.string(forKey: "userInfo") ?? "" }
        set { d.set(newValue, forKey: "userInfo") }
    }

    static var pushRegistrationId: String {
        get { d.string(forKey: "push_registration_id") ?? "" }
        set { d.set(newValue, forKey: "push_registration_id") }
    }

    /// 语言代码：zh / en / ar / fr / ru
    static var lang: String {
        get { d.string(forKey: "lang") ?? "" }
        set { d.set(newValue, forKey: "lang"); langCodeCache = nil }
    }

    /// 优惠券页回传选中的抖音券（对应 uni.setStorageSync('selectedDouyinCoupon')）
    static var selectedDouyinCoupon: String {
        get { d.string(forKey: "selected_douyin_coupon") ?? "" }
        set { d.set(newValue, forKey: "selected_douyin_coupon") }
    }

    /// 取出并清空选中的抖音券，避免重复核销
    static func consumeDouyinCoupon() -> JO? {
        let raw = selectedDouyinCoupon
        if raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return nil }
        selectedDouyinCoupon = ""
        guard let data = raw.data(using: .utf8) else { return nil }
        return (try? JSONSerialization.jsonObject(with: data)) as? JO
    }

    /// 对应 appSettings { notify, darkMode, language, code }
    static var appSettings: String {
        get { d.string(forKey: "appSettings") ?? "" }
        set { d.set(newValue, forKey: "appSettings"); langCodeCache = nil }
    }

    static var langCode: String {
        if let c = langCodeCache { return c }
        var code = ""
        let s = appSettings
        if !s.isEmpty, let data = s.data(using: .utf8),
           let obj = (try? JSONSerialization.jsonObject(with: data)) as? JO {
            code = obj.str("code")
        }
        if code.isEmpty { code = lang.isEmpty ? "zh" : lang }
        langCodeCache = code
        return code
    }

    static func user() -> JO? {
        let raw = userInfoJson
        if raw.isEmpty { return nil }
        guard let data = raw.data(using: .utf8) else { return nil }
        return (try? JSONSerialization.jsonObject(with: data)) as? JO
    }

    static func saveUser(_ obj: JO?) {
        if let obj = obj, let data = try? JSONSerialization.data(withJSONObject: obj) {
            userInfoJson = String(data: data, encoding: .utf8) ?? ""
        } else {
            userInfoJson = ""
        }
    }

    static func isLogin() -> Bool { !token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    /// 读取 appSettings，缺省值与原项目一致
    static func settings() -> JO {
        let raw = appSettings
        if !raw.isEmpty, let data = raw.data(using: .utf8),
           let obj = (try? JSONSerialization.jsonObject(with: data)) as? JO {
            return obj
        }
        return [
            "notify": true,
            "personalized": true,
            "personalizedRecommend": true,
            "darkMode": false,
            "code": "zh"
        ]
    }

    static func saveSettings(_ obj: JO) {
        if let data = try? JSONSerialization.data(withJSONObject: obj) {
            appSettings = String(data: data, encoding: .utf8) ?? ""
        }
    }

    /// 缓存目录大小（对应 plus.cache.calculate）
    static func cacheSizeBytes() -> Int64 {
        func sizeOf(_ url: URL?) -> Int64 {
            guard let url = url else { return 0 }
            if let vals = try? url.resourceValues(forKeys: [.isDirectoryKey, .fileSizeKey]) {
                if vals.isDirectory == true {
                    let files = (try? FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil)) ?? []
                    return files.reduce(0) { $0 + sizeOf($1) }
                }
                return Int64(vals.fileSize ?? 0)
            }
            return 0
        }
        let cache = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
        return sizeOf(cache)
    }

    static func clearCache() {
        URLCache.shared.removeAllCachedResponses()
        if let cache = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first,
           let files = try? FileManager.default.contentsOfDirectory(at: cache, includingPropertiesForKeys: nil) {
            for f in files {
                // 只清理缓存目录里的内容，不删除系统重建所需目录本身
                try? FileManager.default.removeItem(at: f)
            }
        }
    }

    static func clearSession() {
        token = ""
        userInfoJson = ""
    }
}