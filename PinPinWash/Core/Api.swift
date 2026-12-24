import Foundation

/// 全部接口，对应原项目 api/index.js（与 Android core/Api.kt 一一对应）
enum Api {

    private static let MEM = "/member-service/api/pinpinxi/member"
    private static let ADM = "/admin-service/api/pinpinxi/admin"
    private static let AGT = "/agent-service/api/pinpinxi/agent"

    private static func get(_ path: String, _ params: JO? = nil, power: Int = 2) async throws -> Any? {
        try await Http.call(path, "GET", params, power: power)
    }
    private static func post(_ path: String, _ params: JO? = nil, power: Int = 3) async throws -> Any? {
        try await Http.call(path, "POST", params, power: power)
    }
    private static func put(_ path: String, _ params: JO? = nil, power: Int = 3) async throws -> Any? {
        try await Http.call(path, "PUT", params, power: power)
    }
    private static func delete(_ path: String, _ params: JO? = nil, power: Int = 3) async throws -> Any? {
        try await Http.call(path, "DELETE", params, power: power)
    }

    // ===== 登录 / 账号 =====
    static func login(_ code: String) async throws -> Any? {
        try await post("\(MEM)/member/login/wechat", ["code": code], power: 1)
    }
    static func loginOut() async throws -> Any? { try await delete("\(MEM)/member/login/logout") }
    static func cancleSend() async throws -> Any? { try await post("\(MEM)/member/user/cancel/sendCode") }
    static func cancleAccount(_ captcha: String) async throws -> Any? {
        try await delete("\(MEM)/member/user/cancel/account", ["captcha": captcha])
    }
    static func appWeixinLogin(_ code: String, _ registrationId: String?) async throws -> Any? {
        try await post("\(MEM)/member/login/app/wechat", ["code": code, "registrationId": registrationId ?? ""], power: 1)
    }
    static func getPhoneCode(_ phone: String, _ captchaType: Int) async throws -> Any? {
        try await post("\(MEM)/common/sms/sendCode", ["phone": phone, "captchaType": captchaType], power: 1)
    }
    static func appBindPhone(_ phone: String, _ captcha: String) async throws -> Any? {
        try await post("\(MEM)/member/user/phone/bind", ["phone": phone, "captcha": captcha])
    }
    static func appEditPwd(_ oldPwd: String, _ newPwd: String) async throws -> Any? {
        try await put("\(MEM)/member/user/change/pwd", ["oldPwd": oldPwd, "newPwd": newPwd])
    }
    static func appPhoneEditPwd(_ params: JO) async throws -> Any? {
        try await put("\(MEM)/member/user/forget/resetPwd", params)
    }
    static func phoneLogin(_ phone: String, _ captcha: String, _ registrationId: String?) async throws -> Any? {
        try await post("\(MEM)/member/login/phone", ["phone": phone, "captcha": captcha, "registrationId": registrationId ?? ""], power: 1)
    }
    static func pwdLogin(_ phoneNumber: String, _ password: String, _ registrationId: String?) async throws -> Any? {
        try await post("\(MEM)/member/login/pwd", ["phoneNumber": phoneNumber, "password": password, "registrationId": registrationId ?? ""], power: 1)
    }
    static func bindPhone(_ params: JO) async throws -> Any? {
        try await post("\(MEM)/member/user/wehchat/phone/bind", params)
    }
    static func getUser() async throws -> Any? { try await get("\(MEM)/member/user/info") }

    // ===== 洗护订单 =====
    static func getSelect(_ machineSnCode: String, _ petSize: Any?) async throws -> Any? {
        var p: JO = [:]
        if let petSize = petSize { p["petSize"] = petSize }
        return try await get("\(ADM)/wash/package/\(machineSnCode)/select", p, power: 1)
    }
    static func washOrder(_ params: JO) async throws -> Any? { try await post("\(MEM)/wash/order", params) }

    // ===== 抖音团购券 =====
    static func douyinOrder(_ params: JO) async throws -> Any? { try await post("\(MEM)/wash/order/douyin", params) }
    static func bindDouyinCoupon(_ params: JO) async throws -> Any? { try await post("\(MEM)/member/coupon/douyin/bind", params) }
    static func getDouyinBindings(_ params: JO? = nil) async throws -> Any? {
        try await get("\(MEM)/member/coupon/douyin/bindings", params)
    }
    static func unbindDouyinCoupon(_ id: Any?) async throws -> Any? {
        try await delete("\(MEM)/member/coupon/douyin/bindings/\(asString(id))")
    }

    static func getMachineInfo(_ machineSnCode: String) async throws -> Any? {
        try await get("\(MEM)/pet/wash/machine/\(machineSnCode)")
    }
    static func getOrder(_ params: JO) async throws -> Any? { try await get("\(MEM)/wash/order", params) }
    static func delOrder(_ orderId: Any?) async throws -> Any? {
        try await delete("\(MEM)/wash/order/\(asString(orderId))/cancel")
    }
    static func getWashInfo(_ orderNo: String) async throws -> Any? {
        try await get("\(MEM)/wash/order/process/\(orderNo)")
    }
    static func payOrder(_ params: JO) async throws -> Any? { try await post("\(MEM)/wash/order/doPay", params) }

    // ===== 代理 / 收益 =====
    static func getAvailableBalance(_ params: JO? = nil) async throws -> Any? {
        try await get("\(MEM)/agent/transfer/availableBalance", params)
    }
    static func getTransferList(_ params: JO) async throws -> Any? { try await get("\(MEM)/agent/transfer/page", params) }
    static func applyAgent(_ params: JO) async throws -> Any? { try await post("\(MEM)/agent/transfer/apply", params) }
    static func getMachineList(_ params: JO) async throws -> Any? { try await get("\(AGT)/pet/wash/machine/page", params) }
    static func getMachineOrder(_ params: JO) async throws -> Any? { try await get("\(AGT)/wash/order/page", params) }

    // ===== 卡 / 套餐 =====
    static func getMyCard(_ params: JO) async throws -> Any? { try await get("\(MEM)/wash/card/purchase/orders", params) }
    static func getAllCard(_ params: JO) async throws -> Any? { try await get("\(MEM)/wash/card/purchasable", params) }
    static func getPackage(_ params: JO) async throws -> Any? { try await get("\(MEM)/recharge/package/select", params) }
    static func getMyPackage(_ params: JO) async throws -> Any? { try await get("\(MEM)/recharge/order", params) }
    static func byPackage(_ params: JO) async throws -> Any? { try await post("\(MEM)/recharge/order", params) }
    static func MyPackage() async throws -> Any? { try await get("\(MEM)/member/user/balance") }
    static func continueByPackage(_ params: JO) async throws -> Any? { try await post("\(MEM)/recharge/order/doPay", params) }
    static func deletePackage(_ orderId: Any?) async throws -> Any? {
        try await delete("\(MEM)/recharge/order/\(asString(orderId))/cancel")
    }
    static func byCard(_ params: JO) async throws -> Any? { try await post("\(MEM)/wash/card/purchase", params) }
    static func continueByCard(_ params: JO) async throws -> Any? { try await post("\(MEM)/wash/card/doPay", params) }
    static func cardInfo(_ orderId: Any?) async throws -> Any? {
        try await get("\(MEM)/wash/card/purchase/\(asString(orderId))")
    }
    static func redemCard(_ redeem: String) async throws -> Any? {
        try await post("\(MEM)/wash/card/redemption?redeem=\(redeem)")
    }
    static func getCanUseCard(_ packageId: Any?) async throws -> Any? {
        try await get("\(MEM)/wash/card/available/\(asString(packageId))")
    }
    static func getMyRedeemCodes(_ params: JO? = nil) async throws -> Any? {
        try await get("\(MEM)/wash/card/myRedeemCodes", params)
    }

    // ===== 地址 =====
    static func getMyAddress(_ params: JO? = nil) async throws -> Any? { try await get("\(MEM)/member/address/list", params) }
    static func addMyAddress(_ params: JO) async throws -> Any? { try await post("\(MEM)/member/address/add", params) }
    static func editMyAddress(_ params: JO) async throws -> Any? { try await put("\(MEM)/member/address/update", params) }
    static func delMyAddress(_ id: Any?) async throws -> Any? {
        try await delete("\(MEM)/member/address/delete/\(asString(id))")
    }
    static func setMyAddress(_ id: Any?) async throws -> Any? {
        try await put("\(MEM)/member/address/setDefault/\(asString(id))")
    }
    static func setMyAddressTop(_ id: Any?) async throws -> Any? {
        try await put("\(MEM)/member/address/setTop/\(asString(id))")
    }

    // ===== 实名 =====
    static func getMyAuth() async throws -> Any? { try await get("\(MEM)/member/user/realName") }
    static func addMyAuth(_ params: JO) async throws -> Any? { try await post("\(MEM)/member/user/realName", params) }
    static func getOss(_ filename: String) async throws -> Any? {
        try await get("\(MEM)/common/oss/policy", ["filename": filename])
    }

    // ===== 宠物档案 =====
    static func getPet(_ params: JO? = nil) async throws -> Any? { try await get("\(MEM)/member/pet/profile", params) }
    static func addPet(_ params: JO) async throws -> Any? { try await post("\(MEM)/member/pet/profile", params) }
    static func delPet(_ id: Any?) async throws -> Any? { try await delete("\(MEM)/member/pet/profile/\(asString(id))") }
    static func addDeworming(_ params: JO) async throws -> Any? { try await post("\(MEM)/member/pet/deworming", params) }
    static func addVaccine(_ params: JO) async throws -> Any? { try await post("\(MEM)/member/pet/vaccine", params) }
    static func addBath(_ params: JO) async throws -> Any? { try await post("\(MEM)/member/pet/bath", params) }
    static func delDeworming(_ id: Any?) async throws -> Any? { try await delete("\(MEM)/member/pet/deworming/\(asString(id))") }
    static func delVaccine(_ id: Any?) async throws -> Any? { try await delete("\(MEM)/member/pet/vaccine/\(asString(id))") }
    static func delBath(_ id: Any?) async throws -> Any? { try await delete("\(MEM)/member/pet/bath/\(asString(id))") }
    static func getDeworming(_ params: JO) async throws -> Any? { try await get("\(MEM)/member/pet/deworming", params) }
    static func getVaccine(_ params: JO) async throws -> Any? { try await get("\(MEM)/member/pet/vaccine", params) }
    static func getBath(_ params: JO) async throws -> Any? { try await get("\(MEM)/member/pet/bath", params) }

    // ===== 商城 =====
    static func getGoodsRecommend(_ params: JO) async throws -> Any? { try await get("\(MEM)/mall/home/recommend", params) }
    static func getGoodsCategory() async throws -> Any? { try await get("\(MEM)/mall/home/category/tree") }
    static func getGoods(_ params: JO) async throws -> Any? { try await get("\(MEM)/mall/home/product/page", params) }
    static func getGoodInfo(_ id: Any?) async throws -> Any? {
        try await get("\(MEM)/mall/home/product/\(asString(id))")
    }
    static func addCart(_ params: JO) async throws -> Any? { try await post("\(MEM)/mall/cart/add", params) }
    static func getCart() async throws -> Any? { try await get("\(MEM)/mall/cart/list") }
    static func addOrderSubmit(_ params: JO) async throws -> Any? { try await post("\(MEM)/mall/order/submit", params) }
    static func getGoodOrderInfo(_ orderNo: Any?) async throws -> Any? {
        try await get("\(MEM)/mall/order/detail/\(asString(orderNo))")
    }
    static func getGoodOrder(_ params: JO) async throws -> Any? { try await get("\(MEM)/mall/order/page", params) }
    static func calGoodOrder(_ orderNo: Any?) async throws -> Any? {
        try await delete("\(MEM)/mall/order/cancel/\(asString(orderNo))")
    }
    static func editGoodOrder(_ params: JO) async throws -> Any? { try await put("\(MEM)/mall/order/modify", params) }
    static func receiveGood(_ orderId: Any?) async throws -> Any? {
        try await put("\(MEM)/mall/order/confirm/\(asString(orderId))")
    }
    static func payMoney(_ params: JO) async throws -> Any? { try await post("\(MEM)/mall/order/pay", params) }
    static func delGoodOrder(_ orderNo: Any?) async throws -> Any? {
        try await delete("\(MEM)/mall/order/delete/\(asString(orderNo))")
    }
    static func editCartNum(_ params: JO) async throws -> Any? { try await put("\(MEM)/mall/cart/quantity", params) }
    static func delCart(_ id: Any?) async throws -> Any? { try await delete("\(MEM)/mall/cart/\(asString(id))") }
    static func delCarts(_ params: JO) async throws -> Any? { try await delete("\(MEM)/mall/cart/batch", params) }
    static func urgeOrder(_ orderId: Any?) async throws -> Any? {
        try await post("\(MEM)/mall/order/urge/\(asString(orderId))")
    }
    static func getExpress(_ orderId: Any?) async throws -> Any? {
        try await get("\(MEM)/mall/order/express/\(asString(orderId))")
    }
    static func getExpressMap(_ orderId: Any?) async throws -> Any? {
        try await get("\(MEM)/mall/order/express/map/\(asString(orderId))")
    }

    // ===== 发票 / 售后 =====
    static func getInvoice(_ params: JO? = nil) async throws -> Any? { try await get("\(MEM)/member/invoice/title/list", params) }
    static func addInvoice(_ params: JO) async throws -> Any? { try await post("\(MEM)/member/invoice/title/add", params) }
    static func editInvoice(_ params: JO) async throws -> Any? { try await put("\(MEM)/member/invoice/title/update", params) }
    static func delInvoice(_ id: Any?) async throws -> Any? { try await delete("\(MEM)/member/invoice/title/delete/\(asString(id))") }
    static func setInvoice(_ id: Any?) async throws -> Any? { try await put("\(MEM)/member/invoice/title/setDefault/\(asString(id))") }
    static func addAfterSale(_ params: JO) async throws -> Any? { try await post("\(MEM)/mall/after-sale/apply", params) }
    static func getAfterSale(_ orderId: Any?) async throws -> Any? { try await get("\(MEM)/mall/after-sale/latest/\(asString(orderId))") }
    static func delAfterSale(_ id: Any?) async throws -> Any? { try await delete("\(MEM)/mall/after-sale/cancel/\(asString(id))") }
    static func returnAfterSale(_ params: JO) async throws -> Any? { try await post("\(MEM)/mall/after-sale/return", params) }
    static func toArbitration(_ params: JO) async throws -> Any? { try await post("\(MEM)/mall/after-sale/arbitration", params) }
    static func getInvoiceList(_ params: JO) async throws -> Any? { try await get("\(MEM)/mall/order/invoice/page", params) }
    static func getInvoiceOrder(_ params: JO) async throws -> Any? { try await get("\(MEM)/mall/order/invoice/order", params) }
    static func getInvoiceInfo(_ id: Any?) async throws -> Any? {
        try await get("\(MEM)/mall/order/invoice/detail/\(asString(id))")
    }
    static func addInvoiceOrder(_ params: JO) async throws -> Any? { try await post("\(MEM)/mall/order/invoice/apply", params) }
    static func delInvoiceInfo(_ id: Any?) async throws -> Any? {
        try await delete("\(MEM)/mall/order/invoice/cancel/\(asString(id))")
    }
    static func reBuyOrder(_ orderId: Any?) async throws -> Any? {
        try await post("\(MEM)/mall/order/buy-again/\(asString(orderId))")
    }

    // ===== 我的设备 / 故障上报 =====
    static func getMyMachine(_ params: JO) async throws -> Any? { try await get("\(MEM)/store/wash/machine/page", params) }
    static func getMyMachinePackage(_ machineSnCode: String?) async throws -> Any? {
        try await get("\(MEM)/store/wash/recharge/package", machineSnCode == nil ? nil : ["machineSnCode": machineSnCode!])
    }
    static func buyMachinePackage(_ params: JO) async throws -> Any? {
        try await post("\(MEM)/store/wash/machine/recharge/order", params)
    }
    static func getReportList(_ params: JO) async throws -> Any? { try await get("\(MEM)/machine/fault/report/my/page", params) }
    static func addReport(_ params: JO) async throws -> Any? { try await post("\(MEM)/machine/fault/report", params) }
    static func getReportInfo(_ id: Any?) async throws -> Any? {
        try await get("\(MEM)/machine/fault/report/\(asString(id))")
    }

    // ===== 客服 =====
    static func customerStart(_ merchantId: String) async throws -> Any? {
        try await post("\(MEM)/member/customer-service/usersig?merchantId=\(merchantId)")
    }
    static func getCustomerConfig() async throws -> Any? { try await get("\(MEM)/member/customer-service/config") }
    static func toHuman(_ merchantId: String) async throws -> Any? {
        try await post("\(MEM)/member/customer-service/transfer-human?merchantId=\(merchantId)")
    }
    static func closeHuman(_ memberId: String) async throws -> Any? {
        try await post("\(MEM)/member/customer-service/exit-human?memberId=\(memberId)")
    }
    static func restartCustomer() async throws -> Any? { try await post("\(MEM)/member/customer-service/init-account") }

    // ===== 评价 =====
    static func getGoodsProduct(_ productId: Any?, _ params: JO? = nil) async throws -> Any? {
        try await get("\(MEM)/mall/review/product/\(asString(productId))", params)
    }
    static func addGoodsProduct(_ params: JO) async throws -> Any? { try await post("\(MEM)/mall/review", params) }
    static func additional(_ params: JO) async throws -> Any? { try await post("\(MEM)/mall/review/additional", params) }
    static func addReply(_ params: JO) async throws -> Any? { try await post("\(MEM)/mall/review/user-reply", params) }
    static func getReviews(_ params: JO) async throws -> Any? { try await get("\(MEM)/mall/review/page", params) }
    static func deleteReviews(_ id: Any?) async throws -> Any? {
        try await delete("\(MEM)/mall/review/\(asString(id))")
    }
    static func deleteReviewsReply(_ id: Any?) async throws -> Any? {
        try await delete("\(MEM)/mall/review/user-reply/\(asString(id))")
    }
}