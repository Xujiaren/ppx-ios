import Foundation
import SwiftUI

struct ApiException: Error, LocalizedError {
    let status: Int
    let message: String
    var errorDescription: String? { message }
}

extension Error {
    /// 业务错误统一展示 message
    var apiMessage: String {
        if let e = self as? ApiException { return e.message }
        return localizedDescription
    }
}

enum AppEvents {
    /// token 失效，需要重新登录
    static let sessionExpired = Notification.Name("ppx.sessionExpired")
    /// 优惠券页选中抖音团购券
    static let douyinCouponSelected = Notification.Name("ppx.douyinCouponSelected")
}

/// 全局轻提示
@MainActor
final class ToastCenter: ObservableObject {
    static let shared = ToastCenter()
    @Published var message: String?
    private var hideTask: Task<Void, Never>?

    func show(_ msg: String) {
        let text = msg.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty { return }
        hideTask?.cancel()
        withAnimation(.easeOut(duration: 0.18)) { message = text }
        hideTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            if !Task.isCancelled { withAnimation(.easeIn(duration: 0.2)) { self.message = nil } }
        }
    }
}

func toast(_ msg: String?) {
    guard let msg = msg, !msg.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
    let text = msg
    Task { @MainActor in ToastCenter.shared.show(text) }
}

/// 网络请求，对应 common/request.js 的 globalRequest
/// power: 1=免鉴权 2=鉴权(表单/下载) 3=鉴权(JSON)
enum Http {

    static let BASE = "https://app-test.shuchongpet.com"
    // 正式环境：static let BASE = "https://shuchongpet.com"

    private static let session: URLSession = {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 30
        cfg.timeoutIntervalForResource = 30
        cfg.requestCachePolicy = .reloadIgnoringLocalCacheData
        return URLSession(configuration: cfg)
    }()

    private static let queryAllowed: CharacterSet = {
        var set = CharacterSet.urlQueryAllowed
        set.remove(charactersIn: "+&=/?#%")
        return set
    }()

    private static func encode(_ s: String) -> String {
        s.addingPercentEncoding(withAllowedCharacters: queryAllowed) ?? s
    }

    private static func withQuery(_ url: String, _ params: JO?) -> String {
        guard let params = params, !params.isEmpty else { return url }
        var parts: [String] = []
        for (k, v) in params {
            if v is NSNull { continue }
            parts.append("\(encode(k))=\(encode(asString(v)))")
        }
        if parts.isEmpty { return url }
        return url + (url.contains("?") ? "&" : "?") + parts.joined(separator: "&")
    }

    private static func withForm(_ params: JO?) -> String {
        guard let params = params, !params.isEmpty else { return "" }
        return params.compactMap { (k, v) -> String? in
            if v is NSNull { return nil }
            return "\(encode(k))=\(encode(asString(v)))"
        }.joined(separator: "&")
    }

    static func call(_ path: String, _ method: String = "GET", _ params: JO? = nil, power: Int = 3) async throws -> Any? {
        let token = Store.token
        var headers: [String: String] = [:]
        switch power {
        case 1:
            headers["content-type"] = "application/json"
        case 2:
            if !token.isEmpty { headers["Authorization"] = "Bearer \(token)" }
            headers["content-type"] = "application/x-www-form-urlencoded"
        default:
            headers["content-type"] = "application/json"
            if !token.isEmpty { headers["Authorization"] = "Bearer \(token)" }
        }
        if path.contains("/wash/package/") {
            let code = Store.lang
            headers["Accept-Language"] = code.isEmpty ? "zh-CN" : code
        }

        let m = method.uppercased()
        var finalUrl = path.hasPrefix("http") ? path : BASE + path
        var body: Data?
        if m == "GET" || m == "DELETE" {
            if m == "GET" || (params != nil && !(params?.isEmpty ?? true)) {
                finalUrl = withQuery(finalUrl, params)
            }
        } else {
            if power == 2 {
                body = withForm(params).data(using: .utf8)
            } else {
                body = try? JSONSerialization.data(withJSONObject: params ?? [:], options: [.fragmentsAllowed])
            }
        }

        guard let url = URL(string: finalUrl) else { throw ApiException(status: -1, message: "请求地址异常") }
        var req = URLRequest(url: url)
        req.httpMethod = m
        for (k, v) in headers { req.setValue(v, forHTTPHeaderField: k) }
        if m == "POST" || m == "PUT" { req.httpBody = body ?? "{}".data(using: .utf8) }

        let data: Data
        let resp: URLResponse
        do {
            (data, resp) = try await session.data(for: req)
        } catch {
            throw ApiException(status: -1, message: "网络异常，请稍后重试")
        }
        let httpCode = (resp as? HTTPURLResponse)?.statusCode ?? 0
        let text = String(data: data, encoding: .utf8) ?? ""

        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            if (200..<300).contains(httpCode) { return nil }
            throw ApiException(status: httpCode, message: "请求失败")
        }
        guard let root = (try? JSONSerialization.jsonObject(with: data)) as? JO else {
            throw ApiException(status: httpCode, message: "数据解析失败")
        }
        let status = root["status"] != nil ? root.int("status") : httpCode
        if status == 200 {
            let d = root["data"]
            if d is NSNull { return nil }
            return d
        }
        var message = root.str("message")
        if message.isEmpty { message = "请求失败" }
        if status == 401 || status == 410 || message == "请先登录" {
            Store.clearSession()
            DispatchQueue.main.async {
                NotificationCenter.default.post(name: AppEvents.sessionExpired, object: nil)
            }
        }
        throw ApiException(status: status, message: message)
    }

    /// PUT 二进制（OSS 上传）
    static func putBinary(_ urlString: String, _ data: Data) async -> Bool {
        guard let url = URL(string: urlString) else { return false }
        var req = URLRequest(url: url)
        req.httpMethod = "PUT"
        req.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
        req.httpBody = data
        do {
            let (_, resp) = try await session.data(for: req)
            return (resp as? HTTPURLResponse).map { (200..<300).contains($0.statusCode) } ?? false
        } catch {
            return false
        }
    }
}