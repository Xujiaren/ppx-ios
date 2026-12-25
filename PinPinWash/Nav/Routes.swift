import Foundation
import SwiftUI
import Combine

/// 原生路由表，对应原项目的 pages.json 与 Android 的 nav/Routes.kt
enum Route: Hashable {
    case login
    case loginEdit
    case agreement(type: String)
    case webview(url: String, title: String)

    case money
    case withdraw

    case washService(sn: String, size: String)
    case washInfo(orderNo: String)
    case washOrder

    case cardMy
    case cardBuy(packageId: String)
    case cardRedeem

    case addressList(type: String, orderId: String)
    case addressEdit(id: String)

    case auth
    case settings
    case feedback

    case petList
    case petDetail(id: String)
    case petAdd(id: String)
    case petDeworming(petId: String)
    case petVaccine(petId: String)
    case petBath(petId: String)

    case goodsInfo(id: String)
    case goodsOrder(status: String)
    case goodsOrderInfo(orderNo: String)
    case logistics(orderId: String)
    case afterAdd(orderId: String)
    case afterInfo(orderId: String)
    case arbitration(afterSaleId: String)
    case customer(merchantId: String)
    case reviewList(orderId: String)
    case reviewWrite(orderId: String)

    case invoiceCenter
    case invoiceApply(orderIds: String)
    case invoiceInfo(id: String)
    case invoiceTitle

    case machineMy
    case machineList(merchantId: String)
    case machineOrder(sn: String)

    case bindList
    case bindService(sn: String, machineId: String)
    case bindReport
    case bindReportAdd(sn: String)
    case bindReportInfo(id: String)

    case couponList(select: Bool)
    case bridge(q: String)
    case cart
}

enum RootTab: Hashable {
    case home, mall, user, login
}

final class Router: ObservableObject {
    @Published var root: RootTab
    @Published var path: [Route] = []

    init() {
        // CI 冒烟截图用：通过启动参数 -PPX_PREVIEW home|mall|user 直接进入指定 Tab，不影响正常启动。
        let preview = UserDefaults.standard.string(forKey: "PPX_PREVIEW") ?? ProcessInfo.processInfo.environment["PPX_PREVIEW"] ?? ""
        switch preview {
        case "home": root = .home; return
        case "mall": root = .mall; return
        case "user": root = .user; return
        default: break
        }
        root = Store.isLogin() ? .home : .login
    }

    func push(_ route: Route) {
        path.append(route)
    }

    func back() {
        if !path.isEmpty { path.removeLast() }
    }

    /// 底部 tab 切换：保留首页作为栈底
    func switchTab(_ tab: RootTab) {
        if root == tab && path.isEmpty { return }
        path = []
        root = tab
    }

    func toHome() {
        path = []
        root = .home
    }

    func toLogin() {
        path = []
        root = .login
    }

    /// 清空到首页栈底后打开指定页（对应 Android 的 popUpTo(Routes.HOME) + navigate）
    func toHomeThen(_ route: Route) {
        root = .home
        path = [route]
    }

    /// 清空全部并打开指定页（对应 popUpTo(0) + navigate）
    func reset(_ route: Route) {
        path = [route]
    }

    /// 替换栈顶页面（对应 navigate(new) { popUpTo(old) { inclusive = true } }）
    func replaceTop(_ route: Route) {
        if path.isEmpty { path = [route] } else { path[path.count - 1] = route }
    }
}

func openScan(_ raw: String, router: Router, fallback: String) {
    let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    if trimmed.contains("pages/index/index") { router.switchTab(.home); return }
    if trimmed.contains("pages/index/mall") { router.switchTab(.mall); return }
    if trimmed.contains("pages/index/user") { router.switchTab(.user); return }
    if let route = resolveScan(trimmed) {
        router.push(route)
    } else {
        toast(fallback)
    }
}

extension Array {
    func chunked(_ size: Int) -> [[Element]] {
        guard size > 0 else { return [self] }
        return stride(from: 0, to: count, by: size).map { Array(self[$0..<Swift.min($0 + size, count)]) }
    }
}

/// 解析扫码内容，返回原生路由（与 Android nav/Routes.kt 的 resolveScan 完全一致）
func resolveScan(_ rawIn: String) -> Route? {
    let raw = rawIn.trimmingCharacters(in: .whitespacesAndNewlines)
    if raw.isEmpty { return nil }

    var path: String?
    var query = ""

    if let range = raw.range(of: "?page=") {
        let rest = String(raw[range.upperBound...])
        if let cut = rest.firstIndex(where: { $0 == "?" || $0 == "&" }) {
            path = String(rest[..<cut])
            query = String(rest[rest.index(after: cut)...])
        } else {
            path = rest
        }
    } else if let regex = try? NSRegularExpression(pattern: "pages/[A-Za-z0-9_]+(?:/[A-Za-z0-9_]+)*"),
              let m = regex.firstMatch(in: raw, range: NSRange(raw.startIndex..., in: raw)),
              let r = Range(m.range, in: raw) {
        path = String(raw[r])
        query = String(raw[r.upperBound...]).trimmingCharacters(in: CharacterSet(charactersIn: "?&#/"))
    }

    var params: [String: String] = [:]
    for seg in query.components(separatedBy: CharacterSet(charactersIn: "&?#")) {
        let t = seg.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let eq = t.firstIndex(of: "=") else { continue }
        let key = String(t[..<eq])
        let value = String(t[t.index(after: eq)...])
        params[key] = value.removingPercentEncoding ?? value
    }

    var sn = params["scene"] ?? ""
    if sn.isEmpty { sn = params["machineSnCode"] ?? "" }
    if sn.isEmpty { sn = params["sn"] ?? "" }
    let size = params["petSize"] ?? ""

    var norm = path ?? ""
    if let r = norm.range(of: "pages/") { norm = String(norm[r.lowerBound...]) }

    if norm.hasSuffix("wash/service") { return .washService(sn: sn, size: size) }
    if norm.hasSuffix("wash/washInfo") { return .washInfo(orderNo: params["orderNo"] ?? "") }
    if norm.hasSuffix("goods/info") { return .goodsInfo(id: params["id"] ?? "0") }
    if norm.hasSuffix("card/bindCard") { return .cardRedeem }
    if norm.hasSuffix("index/index") { return nil /* 首页由调用方处理 */ }
    if norm.hasSuffix("index/mall") { return nil }
    if norm.hasSuffix("index/shopCar") { return .cart }
    if norm.hasSuffix("index/user") { return nil }
    if !sn.isEmpty { return .washService(sn: sn, size: size) }
    if raw.range(of: "^[A-Za-z0-9_-]{6,64}$", options: .regularExpression) != nil {
        return .washService(sn: raw, size: "")
    }
    return nil
}