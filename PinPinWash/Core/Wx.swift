import Foundation

/// 微信登录 / 支付
/// 对应原项目 manifest.json 的 app-plus.distribute.sdkConfigs.oauth.weixin.appid。
/// iOS 需要在 Podfile 引入 WechatOpenSDK，并在 Info.plist 配置 URL Scheme `wxfc90f34c918f407d`
/// 以及 Universal Link（见 ios/README.md）。
#if canImport(WechatOpenSDK)
import WechatOpenSDK
#endif

final class WxCenter: NSObject, ObservableObject {

    static let shared = WxCenter()
    static let APP_ID = "wxfc90f34c918f407d"

    /// 微信授权拿到的临时 code（一次性消费）
    @Published var code: String?
    /// 微信授权失败原因（取消 / 未安装 / 签名不对等）
    @Published var error: String?

    func register() {
        #if canImport(WechatOpenSDK)
        WXApi.registerApp(Self.APP_ID, universalLink: "https://app-test.shuchongpet.com/")
        #endif
    }

    func isInstalled() -> Bool {
        #if canImport(WechatOpenSDK)
        return WXApi.isWXAppInstalled()
        #else
        return false
        #endif
    }

    /// 发起微信授权：成功返回 nil，失败返回给用户看的提示
    func sendAuth() -> String? {
        #if canImport(WechatOpenSDK)
        if !WXApi.isWXAppInstalled() { return "未检测到微信客户端，请先安装微信" }
        let req = SendAuthReq()
        req.scope = "snsapi_userinfo"
        req.state = "pinpinxi_login"
        return WXApi.send(req) ? nil : "唤起微信失败，请重试"
        #else
        return "未接入微信 SDK，请先执行 pod install 配置 WechatOpenSDK"
        #endif
    }

    func consumeCode() { code = nil }
    func consumeError() { error = nil }

    #if canImport(WechatOpenSDK)
    /// 微信授权 / 支付回调统一入口
    func handleOpen(_ url: URL) -> Bool {
        WXApi.handleOpen(url, delegate: self)
    }

    func handleUniversalLink(_ userActivity: NSUserActivity) -> Bool {
        WXApi.handleOpenUniversalLink(userActivity, delegate: self)
    }

    func onResp(_ resp: BaseResp) {
        if let auth = resp as? SendAuthResp {
            if auth.errCode == 0, let c = auth.code, !c.isEmpty {
                code = c
            } else if auth.errCode == -2 {
                error = "已取消微信授权"
            } else {
                error = "微信授权失败（errCode=\(auth.errCode)）"
            }
        } else if let pay = resp as? PayResp {
            Pay.onWechatPayResp(Int(pay.errCode))
        }
    }
    #else
    /// 未接入 WechatOpenSDK（未执行 pod install）时的占位实现，保证工程可编译
    func handleOpen(_ url: URL) -> Bool { false }
    func handleUniversalLink(_ userActivity: NSUserActivity) -> Bool { false }
    #endif
}

#if canImport(WechatOpenSDK)
extension WxCenter: WXApiDelegate {}
#endif