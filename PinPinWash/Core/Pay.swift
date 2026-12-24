import Foundation

#if canImport(AlipaySDK)
import AlipaySDK
#endif
#if canImport(WechatOpenSDK)
import WechatOpenSDK
#endif

/// 支付通道，对应原项目各页面的 uni.requestPayment：
///  - 微信 App 支付：provider 'wxpay'
///  - 支付宝 App 支付：provider 'alipay'
///  - 余额 / 洗护卡：服务端直接扣款，不走本类
enum Pay {

    static func isThirdParty(_ type: String) -> Bool {
        type == "wechat" || type == "alipay"
    }

    /// @param data 服务端 doPay / pay 接口返回的 data
    /// @param onResult true=用户已完成支付，false=取消或失败
    static func request(type: String, data: Any?, onResult: @escaping (Bool) -> Void) {
        guard let data = data, !(data is NSNull) else {
            toast("支付参数为空，请重试")
            onResult(false)
            return
        }
        switch type {
        case "wechat":
            wechatPay(data, onResult)
        case "alipay":
            alipayPay(data, onResult)
        default:
            onResult(false)
        }
    }

    // ---------------- 微信 App 支付 ----------------

    private static func wechatPay(_ data: Any, _ onResult: @escaping (Bool) -> Void) {
        if !WxCenter.shared.isInstalled() {
            toast("未检测到微信客户端，请先安装微信")
            onResult(false)
            return
        }
        let values = collectValues(data)
        if values.isEmpty {
            toast("微信支付参数异常，请重试")
            onResult(false)
            return
        }
        func pick(_ keys: String...) -> String {
            for k in keys {
                if let v = values[k], !v.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return v }
            }
            return ""
        }
        #if canImport(WechatOpenSDK)
        let req = PayReq()
        req.appId = pick("appid").isEmpty ? WxCenter.APP_ID : pick("appid")
        req.partnerId = pick("partnerid", "partner_id", "mchid", "mch_id")
        req.prepayId = pick("prepayid", "prepay_id")
        req.nonceStr = pick("noncestr", "nonce_str")
        req.timeStamp = UInt32(pick("timestamp", "time_stamp")) ?? 0
        let pkg = pick("package", "packagevalue")
        req.package = pkg.isEmpty ? "Sign=WXPay" : pkg
        req.sign = pick("sign", "paysign", "pay_sign")

        if req.partnerId.isEmpty || req.prepayId.isEmpty || req.sign.isEmpty {
            toast("微信支付下单参数不完整，请稍后重试")
            onResult(false)
            return
        }
        if WXApi.send(req) {
            wxPending = onResult
        } else {
            toast("唤起微信失败，请重试")
            onResult(false)
        }
        #else
        toast("未接入微信 SDK，请先配置 WechatOpenSDK")
        onResult(false)
        #endif
    }

    /// 微信支付回调（PayResp）统一写入这里
    private static var wxPending: ((Bool) -> Void)?

    static func onWechatPayResp(_ errCode: Int) {
        guard let cb = wxPending else { return }
        wxPending = nil
        switch errCode {
        case 0:
            toast("支付成功")
            cb(true)
        case -2:
            toast("已取消支付")
            cb(false)
        default:
            toast("微信支付失败（errCode=\(errCode)）")
            cb(false)
        }
    }

    // ---------------- 支付宝 App 支付 ----------------

    /// 支付宝 SDK 回调（payOrder 直接回调 / 返回 App 后经 processOrder 回调，统一走这里，只触发一次）
    private static var alipayPending: ((Bool) -> Void)?

    /// 处理支付宝支付返回 App 时的 URL（scheme=pinpinxi 或 host=safepay）
    static func handleOpen(_ url: URL) -> Bool {
        #if canImport(AlipaySDK)
        let isAlipay = url.scheme?.lowercased() == "pinpinxi" || url.host?.lowercased() == "safepay"
        if isAlipay {
            AlipaySDK.defaultService()?.processOrder(withPaymentResult: url, standbyCallback: { result in
                DispatchQueue.main.async { handleAlipayResult(result) }
            })
            return true
        }
        #endif
        return false
    }

    private static func handleAlipayResult(_ result: [AnyHashable: Any]?) {
        guard let cb = alipayPending else { return }
        alipayPending = nil
        let status = (result?["resultStatus"] as? String) ?? ""
        switch status {
        case "9000":
            toast("支付成功")
            cb(true)
        case "6001", "8000":
            toast("已取消支付")
            cb(false)
        case "":
            toast("支付宝支付失败，请重试")
            cb(false)
        default:
            let memo = (result?["memo"] as? String) ?? ""
            toast(memo.isEmpty ? "支付宝支付失败" : memo)
            cb(false)
        }
    }

    private static func alipayPay(_ data: Any, _ onResult: @escaping (Bool) -> Void) {
        let orderInfo = orderString(data)
        if orderInfo.isEmpty || !orderInfo.contains("=") {
            toast("支付宝支付参数异常，请重试")
            onResult(false)
            return
        }
        #if canImport(AlipaySDK)
        alipayPending = onResult
        AlipaySDK.defaultService()?.payOrder(orderInfo, fromScheme: "pinpinxi", callback: { result in
            DispatchQueue.main.async { handleAlipayResult(result) }
        })
        #else
        toast("未接入支付宝 SDK，请先配置 AlipaySDK")
        onResult(false)
        #endif
    }

    /// 支付宝订单串；兼容 data 直接是字符串、字符串里再包一层 JSON、对象里带 orderInfo
    private static func orderString(_ data: Any) -> String {
        if let raw = data as? String {
            let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            if t.hasPrefix("{"), let d = t.data(using: .utf8),
               let obj = (try? JSONSerialization.jsonObject(with: d)) as? JO {
                for k in ["orderInfo", "data", "payInfo", "orderStr"] {
                    if let v = obj[k], !(v is NSNull) { return orderString(v) }
                }
            }
            return t
        }
        if let obj = data as? JO {
            for k in ["orderInfo", "data", "payInfo", "orderStr"] {
                if let v = obj[k], !(v is NSNull) { return orderString(v) }
            }
        }
        return ""
    }

    /// 把微信支付参数摊平成「小写键 -> 值」，兼容 camelCase 与小写下划线
    private static func collectValues(_ data: Any) -> [String: String] {
        var root: JO?
        if let s = data as? String, let d = s.data(using: .utf8) {
            root = (try? JSONSerialization.jsonObject(with: d)) as? JO
        } else if let obj = data as? JO {
            root = obj
        }
        guard var current = root else { return [:] }
        var out: [String: String] = [:]
        func walk(_ obj: JO, _ depth: Int) {
            if depth > 3 { return }
            for (k, v) in obj {
                if let sub = v as? JO {
                    walk(sub, depth + 1)
                } else if let s = v as? String {
                    out[k.lowercased()] = s
                } else if let n = v as? NSNumber {
                    out[k.lowercased()] = n.stringValue
                }
            }
        }
        walk(current, 0)
        return out
    }
}