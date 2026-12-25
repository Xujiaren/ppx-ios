import SwiftUI
import UIKit

// MARK: - 商品订单详情

struct GoodsOrderInfoScreen: View {
    @EnvironmentObject var router: Router
    let orderNo: String
    @State private var order: JO?
    @State private var loading = true
    @State private var showPay = false
    @State private var balance: Double = 0
    @State private var paying = false
    @State private var confirmKind: String?
    @State private var reloadTick = 0

    private var status: Int { order?.int("orderStatus") ?? 0 }
    private var statusText: String {
        switch status {
        case 10: return "待付款"
        case 20: return "待发货"
        case 30: return "待收货"
        case 40: return "已完成"
        case 50: return "已取消"
        case 60: return "售后中"
        default: return order?.str("orderStatusDesc") ?? ""
        }
    }
    private var statusDesc: String {
        switch status {
        case 10: return "请尽快完成支付，超时订单将自动取消"
        case 20: return "商家正在准备发货，请耐心等待"
        case 30: return "商品已发出，请注意查收快递"
        case 40: return "交易已完成，感谢您的购买"
        case 50: return "订单已取消"
        default: return ""
        }
    }
    private var hasAddress: Bool {
        !(order?.str("receiverPhone") ?? "").isEmpty && !(order?.str("receiverAddress") ?? "").isEmpty
    }
    private var confirmMessage: String {
        if confirmKind == "取消订单" { return "确认取消该订单吗？取消后不可恢复" }
        if confirmKind == "提示" {
            if !hasAddress { return "您还未填写收货地址，是否去添加？" }
            if status == 30 { return "确认已收到商品吗？" }
        }
        return "确认删除该订单吗？"
    }

    var body: some View {
        ZStack {
            AppPage(title: "订单详情", onBack: { router.back() }) {
                if loading {
                    LoadingBox()
                } else {
                    VStack(spacing: 0) {
                        ScrollView {
                            VStack(spacing: 0) {
                                // 状态头
                                VStack(alignment: .leading, spacing: 0) {
                                    Text(statusText).font(.system(size: 18, weight: .bold)).foregroundColor(.white)
                                    if !statusDesc.isEmpty {
                                        Text(statusDesc).font(.system(size: 11)).foregroundColor(.white.opacity(0.9)).padding(.top, 6)
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 16).padding(.vertical, 18)
                                .background(horizontalGradient([Primary, Color(hex: 0xFF8FC0FF)]))

                                // 收货地址
                                Group {
                                    let phone = order?.str("receiverPhone") ?? ""
                                    let address = order?.str("receiverAddress") ?? ""
                                    if !phone.isEmpty && !address.isEmpty {
                                        VStack(alignment: .leading, spacing: 0) {
                                            HStack(spacing: 0) {
                                                Text(order?.str("receiverName") ?? "").font(.system(size: 14, weight: .bold)).foregroundColor(TextMain)
                                                Text(phone).font(.system(size: 12)).foregroundColor(TextSub).padding(.leading, 10)
                                                Spacer()
                                                if status <= 20 {
                                                    Text("修改").font(.system(size: 11)).foregroundColor(Primary)
                                                        .onTapGesture {
                                                            router.push(.addressList(type: "1", orderId: order?.str("orderId") ?? ""))
                                                        }
                                                }
                                            }
                                            Text(address).font(.system(size: 12)).foregroundColor(TextSub).padding(.top, 6)
                                        }
                                    } else {
                                        Text("+ 添加收货地址").font(.system(size: 13)).foregroundColor(Primary)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                            .onTapGesture {
                                                router.push(.addressList(type: "1", orderId: order?.str("orderId") ?? ""))
                                            }
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(14)
                                .background(Color.white)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .padding(10)

                                // 商品
                                VStack(alignment: .leading, spacing: 0) {
                                    Text(order?.str("merchantName") ?? "").font(.system(size: 13, weight: .bold)).foregroundColor(TextMain)
                                    ForEach(Array((order?.arr("items") ?? []).enumerated()), id: \.offset) { _, item in
                                        HStack(alignment: .top, spacing: 0) {
                                            NetImage(item.str("productImage"))
                                                .frame(width: 72, height: 72)
                                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                            VStack(alignment: .leading, spacing: 0) {
                                                Text(item.str("productName")).font(.system(size: 12)).foregroundColor(TextMain).lineLimit(2)
                                                Text(specText(item.str("skuSpec"))).font(.system(size: 10)).foregroundColor(TextSub).padding(.top, 3)
                                                HStack(spacing: 0) {
                                                    Text("￥\(fmt2(item.num("price")))").font(.system(size: 12)).foregroundColor(Danger)
                                                    Spacer()
                                                    Text("x\(item.int("quantity"))").font(.system(size: 11)).foregroundColor(TextSub)
                                                }.padding(.top, 6)
                                                if status == 40 {
                                                    HStack(spacing: 0) {
                                                        Spacer()
                                                        Text(item.bool("reviewed") ? "查看评价" : "评价商品")
                                                            .font(.system(size: 11)).foregroundColor(Primary)
                                                            .frame(maxWidth: .infinity).padding(.vertical, 5)
                                                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Primary, lineWidth: 0.5))
                                                            .contentShape(Rectangle())
                                                            .onTapGesture {
                                                                if item.bool("reviewed") { router.push(.reviewList(orderId: order?.str("orderId") ?? "")) }
                                                                else { router.push(.reviewWrite(orderId: item.str("itemId"))) }
                                                            }
                                                    }.padding(.top, 6)
                                                }
                                            }
                                            .padding(.leading, 10)
                                        }
                                        .padding(.top, 10)
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(14)
                                .background(Color.white)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .padding(.horizontal, 10)

                                // 金额
                                VStack(spacing: 0) {
                                    amountRow("商品金额", "￥\(order?.money("totalAmount") ?? "0.00")", 12, 12, false, top: 0)
                                    amountRow("运费", "￥\(order?.money("freightAmount") ?? "0.00")", 12, 12, false, top: 6)
                                    HStack(spacing: 0) {
                                        Text("实付款").font(.system(size: 13, weight: .bold)).foregroundColor(TextMain)
                                        Spacer()
                                        Text("￥\(order?.money("payAmount") ?? "0.00")").font(.system(size: 16, weight: .bold)).foregroundColor(Danger)
                                    }.padding(.top, 8)
                                }
                                .padding(14)
                                .background(Color.white)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .padding(10)

                                // 订单信息
                                VStack(alignment: .leading, spacing: 0) {
                                    HStack(spacing: 0) {
                                        Text("订单编号").font(.system(size: 12)).foregroundColor(TextSub)
                                        Spacer()
                                        Text(order?.str("orderNo") ?? "").font(.system(size: 12)).foregroundColor(TextMain)
                                        Text("复制").font(.system(size: 11)).foregroundColor(Primary).padding(.leading, 8)
                                            .onTapGesture {
                                                UIPasteboard.general.string = order?.str("orderNo") ?? ""
                                                toast("订单号已复制")
                                            }
                                    }
                                    InfoRow("下单时间", order?.str("createdTime") ?? "")
                                    InfoRow("支付方式", order?.str("payTypeDesc") ?? "")
                                    InfoRow("支付时间", order?.str("payTime") ?? "")
                                    InfoRow("发货时间", order?.str("shipTime") ?? "")
                                    InfoRow("买家留言", order?.str("memberRemark") ?? "")
                                }
                                .padding(14)
                                .background(Color.white)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .padding(.horizontal, 10)

                                Spacer().frame(height: 10)
                            }
                        }

                        // 底部操作
                        if [10, 20, 30, 40, 50, 60].contains(status) {
                            HStack(spacing: 0) {
                                Spacer()
                                switch status {
                                case 10:
                                    actionBtn("取消订单", primary: false) { confirmKind = "取消订单" }
                                    actionBtn("立即支付", primary: true) {
                                        if (order?.str("receiverPhone") ?? "").isEmpty || (order?.str("receiverAddress") ?? "").isEmpty {
                                            confirmKind = "提示"
                                        } else { showPay = true }
                                    }
                                case 20:
                                    actionBtn("联系商家", primary: false) { router.push(.customer(merchantId: order?.str("merchantId") ?? "")) }
                                    actionBtn("提醒发货", primary: true) { remind() }
                                case 30:
                                    actionBtn("查看物流", primary: false) { router.push(.logistics(orderId: order?.str("orderId") ?? "")) }
                                    actionBtn("确认收货", primary: true) { confirmKind = "提示" }
                                case 40:
                                    actionBtn("申请售后", primary: false) { router.push(.afterAdd(orderId: order?.str("orderId") ?? "")) }
                                    actionBtn("查看物流", primary: false) { router.push(.logistics(orderId: order?.str("orderId") ?? "")) }
                                    actionBtn("再次购买", primary: true) { rebuy() }
                                case 50:
                                    actionBtn("删除订单", primary: false) { confirmKind = "提示" }
                                default:
                                    actionBtn("售后详情", primary: true) { router.push(.afterInfo(orderId: order?.str("orderId") ?? "")) }
                                }
                            }
                            .padding(.horizontal, 12).padding(.vertical, 10)
                            .background(Color.white)
                        }
                    }
                }

                LoadingDialog(show: paying, text: "加载中...")

                PaySelectSheet(
                    show: showPay,
                    amount: order?.money("payAmount") ?? "0.00",
                    payWays: [
                        PayWay("wechat", "微信支付", "/static/wepay.png", "微信安全支付"),
                        PayWay("alipay", "支付宝支付", "/static/alipay.png", "支付宝安全支付"),
                        PayWay("balance", "余额支付", "/static/balance.png", "账户余额 ￥\(fmt2(balance))")
                    ],
                    onDismiss: { showPay = false },
                    onConfirm: { way in doPay(way) }
                )

                ConfirmDialog(show: confirmKind != nil, title: confirmKind ?? "", message: confirmMessage,
                              onConfirm: { runConfirm() },
                              onDismiss: { confirmKind = nil })
            }
        }
        .task(id: orderNo) { await initialLoad() }
        .onChange(of: reloadTick) { _ in Task { await load(silent: true) } }
    }

    private func amountRow(_ label: String, _ value: String, _ lf: CGFloat, _ vf: CGFloat, _ bold: Bool, top: CGFloat) -> some View {
        HStack(spacing: 0) {
            Text(label).font(.system(size: lf)).foregroundColor(TextSub)
            Spacer()
            Text(value).font(.system(size: vf, weight: bold ? .bold : .regular)).foregroundColor(TextMain)
        }.padding(.top, top)
    }

    private func actionBtn(_ text: String, primary: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(text)
                .font(.system(size: 12))
                .foregroundColor(primary ? .white : TextSub)
                .padding(.horizontal, 16).padding(.vertical, 7)
                .background(primary ? Primary : Color.clear)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(primary ? Color.clear : Color(hex: 0xFFDDDDDD), lineWidth: 0.5))
        }.buttonStyle(.plain)
        .padding(.leading, 8)
    }

    private func initialLoad() async {
        async let bal: Void = {
            if let d = try? await Api.MyPackage() { balance = asJO(d)?.num("balance") ?? 0 }
        }()
        await load()
        await bal
    }

    private func load(silent: Bool = false) async {
        if !silent { loading = true }
        do {
            order = asJO(try await Api.getGoodOrderInfo(orderNo))
            loading = false
        } catch {
            loading = false
            if !silent { toast(error.apiMessage) }
        }
    }

    private func loadUntilPaid() async {
        await load(silent: true)
        for _ in 0..<3 {
            if (order?.int("orderStatus") ?? 0) != 10 { return }
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            await load(silent: true)
        }
    }

    private func doPay(_ way: PayWay) {
        guard let o = order else { return }
        if paying { return }
        if way.value == "balance" && balance + 0.001 < o.num("payAmount") {
            toast("余额不足")
            return
        }
        showPay = false
        paying = true
        Task {
            do {
                let res = try await Api.payMoney(["orderId": o.str("orderId"), "payType": way.value, "platform": "app"])
                paying = false
                if Pay.isThirdParty(way.value) {
                    Pay.request(type: way.value, data: res) { success in
                        if success { Task { await loadUntilPaid() } }
                    }
                } else {
                    toast("支付成功")
                    await load()
                }
            } catch {
                paying = false
                toast(error.apiMessage)
            }
        }
    }

    private func runConfirm() {
        let kind = confirmKind
        confirmKind = nil
        guard let kind = kind else { return }
        if kind == "取消订单" {
            Task {
                do {
                    _ = try await Api.calGoodOrder(order?.str("orderId") ?? "")
                    toast("已取消")
                    router.back()
                } catch { toast(error.apiMessage.isEmpty ? "操作失败" : error.apiMessage) }
            }
            return
        }
        if kind == "提示" {
            if !hasAddress {
                router.push(.addressList(type: "1", orderId: order?.str("orderId") ?? ""))
                return
            }
            if status == 30 {
                Task {
                    do {
                        _ = try await Api.receiveGood(order?.str("orderId") ?? "")
                        toast("确认收货成功")
                        await load()
                    } catch { toast(error.apiMessage.isEmpty ? "操作失败" : error.apiMessage) }
                }
                return
            }
            Task {
                do {
                    _ = try await Api.delGoodOrder(order?.str("orderId") ?? "")
                    toast("已删除")
                    router.back()
                } catch { toast(error.apiMessage.isEmpty ? "操作失败" : error.apiMessage) }
            }
        }
    }

    private func remind() {
        Task {
            do {
                _ = try await Api.urgeOrder(order?.str("orderId") ?? "")
                toast("已提醒商家发货")
            } catch { toast(error.apiMessage.isEmpty ? "操作失败" : error.apiMessage) }
        }
    }

    private func rebuy() {
        Task {
            do {
                _ = try await Api.reBuyOrder(order?.str("orderId") ?? "")
                router.push(.cart)
            } catch { toast(error.apiMessage) }
        }
    }
}

struct InfoRow: View {
    let label: String
    let value: String
    init(_ label: String, _ value: String) {
        self.label = label
        self.value = value
    }
    var body: some View {
        if !value.isEmpty {
            HStack(spacing: 0) {
                Text(label).font(.system(size: 12)).foregroundColor(TextSub)
                Spacer()
                Text(value).font(.system(size: 12)).foregroundColor(TextMain).multilineTextAlignment(.trailing)
            }.padding(.top, 6)
        }
    }
}

// MARK: - 物流详情

struct LogisticsScreen: View {
    @EnvironmentObject var router: Router
    let orderId: String
    @State private var data: JO?
    @State private var loading = true

    var body: some View {
        AppPage(title: "物流详情", onBack: { router.back() }) {
            if loading {
                LoadingBox()
            } else {
                ScrollView {
                    VStack(spacing: 0) {
                        VStack(alignment: .leading, spacing: 0) {
                            HStack(spacing: 0) {
                                Text(data?.str("expressCompanyName") ?? "").font(.system(size: 14, weight: .bold)).foregroundColor(TextMain)
                                Text("  运单号：\(data?.str("trackingNo") ?? "")").font(.system(size: 12)).foregroundColor(TextSub)
                                Spacer()
                                Text("复制").font(.system(size: 11)).foregroundColor(Primary)
                                    .onTapGesture {
                                        UIPasteboard.general.string = data?.str("trackingNo") ?? ""
                                        toast("单号已复制")
                                    }
                            }
                            if !(data?.str("stateDesc") ?? "").isEmpty {
                                Text(data?.str("stateDesc") ?? "").font(.system(size: 12)).foregroundColor(Primary).padding(.top, 8)
                            }
                            if let latest = data?.arr("traces").first {
                                Text(latest.str("context")).font(.system(size: 12)).foregroundColor(TextMain).padding(.top, 8)
                                Text(latest.str("time")).font(.system(size: 10)).foregroundColor(TextSub).padding(.top, 3)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14).background(Color.white)

                        let traces = data?.arr("traces") ?? []
                        Group {
                            if traces.isEmpty {
                                EmptyBox(text: "暂无物流轨迹").padding(.vertical, 30)
                            } else {
                                VStack(alignment: .leading, spacing: 0) {
                                    ForEach(Array(traces.enumerated()), id: \.offset) { index, trace in
                                        HStack(alignment: .top, spacing: 0) {
                                            VStack(spacing: 0) {
                                                Circle()
                                                    .fill(index == 0 ? Primary : Color(hex: 0xFFCCCCCC))
                                                    .frame(width: index == 0 ? 9 : 7, height: index == 0 ? 9 : 7)
                                                    .padding(.top, 4)
                                                if index != traces.count - 1 {
                                                    Rectangle().fill(Color(hex: 0xFFEEEEEE)).frame(width: 1, height: 52)
                                                }
                                            }
                                            .frame(width: 24)
                                            VStack(alignment: .leading, spacing: 0) {
                                                Text(trace.str("context"))
                                                    .font(.system(size: 12, weight: index == 0 ? .bold : .regular))
                                                    .foregroundColor(index == 0 ? TextMain : TextSub)
                                                Text(trace.str("time")).font(.system(size: 10)).foregroundColor(TextSub).padding(.top, 3)
                                            }
                                            .padding(.leading, 8).padding(.bottom, 14)
                                            Spacer(minLength: 0)
                                        }
                                    }
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14).background(Color.white).padding(.top, 10)

                        Text("联系快递客服 95311")
                            .font(.system(size: 12)).foregroundColor(Primary)
                            .frame(maxWidth: .infinity).padding(16)
                    }
                }
            }
        }
        .task(id: orderId) { await load() }
    }

    private func load() async {
        loading = true
        async let baseReq = try? await Api.getExpress(orderId)
        async let mapReq = try? await Api.getExpressMap(orderId)
        let base = asJO(await baseReq)
        if let map = asJO(await mapReq) {
            var merged: JO = base ?? [:]
            for (k, v) in map { merged[k] = v }
            data = merged
        } else {
            data = base
        }
        loading = false
    }
}

// MARK: - 申请售后

struct AfterAddScreen: View {
    @EnvironmentObject var router: Router
    let orderId: String
    @State private var type = 1
    @State private var reason = ""
    @State private var desc = ""
    @State private var submitting = false
    @State private var showReason = false
    @State private var items: [JO] = []
    @StateObject private var picker = ImagePickerModel(max: 9)

    private let reasonList = ["商品质量问题", "商品与描述不符", "发错货/漏发货", "不想要了/拍错了", "其他原因"]

    var body: some View {
        AppPage(title: "申请售后", onBack: { router.back() }) {
            ZStack {
                ScrollView {
                    VStack(spacing: 0) {
                        VStack(spacing: 0) {
                            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                                HStack(alignment: .top, spacing: 0) {
                                    NetImage(item.str("productImage")).frame(width: 60, height: 60).clipShape(RoundedRectangle(cornerRadius: 8))
                                    VStack(alignment: .leading, spacing: 0) {
                                        Text(item.str("productName")).font(.system(size: 12)).foregroundColor(TextMain).lineLimit(2)
                                        Text(specText(item.str("skuSpec"))).font(.system(size: 10)).foregroundColor(TextSub)
                                    }.padding(.leading, 10)
                                    Spacer(minLength: 0)
                                    Text("x\(item.int("quantity"))").font(.system(size: 11)).foregroundColor(TextSub)
                                }.padding(.bottom, 8)
                            }
                        }
                        .padding(14).background(Color.white).clipShape(RoundedRectangle(cornerRadius: 12))

                        VStack(alignment: .leading, spacing: 0) {
                            Text("售后类型").font(.system(size: 13, weight: .bold)).foregroundColor(TextMain)
                            HStack(spacing: 10) {
                                ForEach(Array([(1, "仅退款"), (2, "退货退款")].enumerated()), id: \.offset) { _, pair in
                                    let v = pair.0
                                    let label = pair.1
                                    Text(label).font(.system(size: 12)).foregroundColor(type == v ? Primary : TextMain)
                                        .frame(maxWidth: .infinity).padding(.vertical, 10)
                                        .background(type == v ? Primary.opacity(0.1) : Color(hex: 0xFFF5F6FA))
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(type == v ? Primary : Color.clear, lineWidth: 1))
                                        .onTapGesture { type = v }
                                }
                            }.padding(.top, 10)

                            Text("售后原因").font(.system(size: 13, weight: .bold)).foregroundColor(TextMain).padding(.top, 16)
                            HStack(spacing: 0) {
                                Text(reason.isEmpty ? "请选择售后原因" : reason)
                                    .font(.system(size: 12)).foregroundColor(reason.isEmpty ? TextSub : TextMain)
                                Spacer()
                                Text("›").foregroundColor(TextSub)
                            }
                            .padding(12).background(Color(hex: 0xFFF7F8FA)).clipShape(RoundedRectangle(cornerRadius: 8))
                            .padding(.top, 8)
                            .onTapGesture { showReason = true }

                            Text("问题描述").font(.system(size: 13, weight: .bold)).foregroundColor(TextMain).padding(.top, 16)
                            AppTextField(text: Binding(get: { desc }, set: { desc = String($0.prefix(200)) }),
                                         placeholder: "请描述遇到的问题（选填）", height: 88, fontSize: 13)
                                .padding(.top, 8)

                            Text("上传凭证（最多9张）").font(.system(size: 13, weight: .bold)).foregroundColor(TextMain)
                                .padding(.top, 14).padding(.bottom, 8)
                            ImageGrid(picker: picker)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14).background(Color.white).clipShape(RoundedRectangle(cornerRadius: 12)).padding(.top, 10)

                        PrimaryButton("提交申请", height: 44, loading: submitting || picker.uploading) { submit() }
                            .padding(.top, 16).padding(.bottom, 20)
                    }.padding(10)
                }

                AppBottomSheet(show: showReason, onDismiss: { showReason = false }) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("选择售后原因").font(.system(size: 16, weight: .bold)).foregroundColor(TextMain).padding(.bottom, 8)
                        ForEach(reasonList, id: \.self) { item in
                            Text(item).font(.system(size: 14)).foregroundColor(TextMain)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 12)
                                .contentShape(Rectangle())
                                .onTapGesture { reason = item; showReason = false }
                        }
                        Spacer().frame(height: 10)
                    }.padding(.horizontal, 16)
                }
            }
        }
        .task(id: orderId) {
            if let d = try? await Api.getGoodOrderInfo(orderId) {
                items = asJO(d)?.arr("items") ?? []
            }
        }
    }

    private func submit() {
        if reason.isEmpty { toast("请选择售后原因"); return }
        if submitting { return }
        submitting = true
        Task {
            do {
                _ = try await Api.addAfterSale([
                    "orderId": orderId, "afterSaleType": type, "reason": reason,
                    "description": desc, "images": picker.urls
                ])
                toast("提交成功")
                router.replaceTop(.afterInfo(orderId: orderId))
            } catch { toast(error.apiMessage) }
            submitting = false
        }
    }
}

// MARK: - 售后详情

struct AfterInfoScreen: View {
    @EnvironmentObject var router: Router
    let orderId: String
    @State private var detail: JO?
    @State private var loading = true
    @State private var cancelTip = false
    @State private var showLogistics = false
    @State private var company = ""
    @State private var trackingNo = ""
    @State private var submitting = false

    private let companies = ["顺丰速运", "中通快递", "圆通速递", "申通快递", "韵达快递", "极兔速递", "邮政EMS", "京东物流"]

    private var status: Int { detail?.int("afterSaleStatus") ?? 10 }
    private var tip: String {
        switch status {
        case 10: return "商家正在审核您的申请，请耐心等待"
        case 20: return "商家已同意退货，请尽快寄回商品并填写物流信息"
        case 30: return "商品已发出，等待商家收货确认"
        case 40: return "商家已收货，正在处理退款"
        case 50: return "退款已完成，请注意查收"
        case -1: return "售后申请已撤销"
        case -2: return "售后申请已被拒绝"
        default: return detail?.str("afterSaleStatusDesc") ?? ""
        }
    }

    var body: some View {
        ZStack {
            AppPage(title: "售后详情", onBack: { router.back() }) {
                if loading {
                    LoadingBox()
                } else {
                    VStack(spacing: 0) {
                        ScrollView {
                            VStack(spacing: 0) {
                                VStack(alignment: .leading, spacing: 0) {
                                    Text(detail?.str("afterSaleStatusDesc") ?? "").font(.system(size: 17, weight: .bold)).foregroundColor(.white)
                                    Text(tip).font(.system(size: 11)).foregroundColor(.white.opacity(0.9)).padding(.top, 6)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(16)
                                .background(horizontalGradient([Primary, Color(hex: 0xFF8FC0FF)]))

                                VStack(spacing: 0) {
                                    InfoRow("售后单号", detail?.str("afterSaleNo") ?? "")
                                    InfoRow("售后类型", detail?.str("afterSaleTypeDesc") ?? "")
                                    InfoRow("退款金额", "￥\(detail?.money("refundAmount") ?? "0.00")")
                                    InfoRow("申请时间", detail?.str("createdTime") ?? "")
                                    InfoRow("售后原因", detail?.str("reason") ?? "")
                                    InfoRow("问题描述", detail?.str("description") ?? "")
                                    InfoRow("商家备注", detail?.str("auditRemark") ?? "")
                                    if !(detail?.str("returnTrackingNo") ?? "").isEmpty {
                                        InfoRow("退货物流", "\(detail?.str("returnExpressCompanyName") ?? "") \(detail?.str("returnTrackingNo") ?? "")")
                                    }
                                    let images = detail?.strArr("images") ?? []
                                    if !images.isEmpty {
                                        ScrollView(.horizontal, showsIndicators: false) {
                                            HStack(spacing: 6) {
                                                ForEach(Array(images.enumerated()), id: \.offset) { _, img in
                                                    NetImage(img).frame(width: 64, height: 64).clipShape(RoundedRectangle(cornerRadius: 6))
                                                }
                                            }
                                        }.padding(.top, 10)
                                    }
                                }
                                .padding(14).background(Color.white).clipShape(RoundedRectangle(cornerRadius: 12)).padding(10)

                                let items = detail?.arr("items") ?? []
                                if !items.isEmpty {
                                    VStack(spacing: 0) {
                                        ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                                            HStack(alignment: .top, spacing: 0) {
                                                NetImage(item.str("productImage")).frame(width: 56, height: 56).clipShape(RoundedRectangle(cornerRadius: 6))
                                                VStack(alignment: .leading, spacing: 0) {
                                                    Text(item.str("productName")).font(.system(size: 12)).foregroundColor(TextMain).lineLimit(2)
                                                    Text(specText(item.str("skuSpec"))).font(.system(size: 10)).foregroundColor(TextSub)
                                                }.padding(.leading, 10)
                                                Spacer(minLength: 0)
                                                Text("x\(item.int("quantity"))").font(.system(size: 11)).foregroundColor(TextSub)
                                            }.padding(.bottom, 8)
                                        }
                                    }
                                    .padding(14).background(Color.white).clipShape(RoundedRectangle(cornerRadius: 12)).padding(.horizontal, 10)
                                }
                                Spacer().frame(height: 10)
                            }
                        }

                        HStack(spacing: 0) {
                            Spacer()
                            if [10, 20].contains(status) {
                                Text("撤销申请").font(.system(size: 12)).foregroundColor(TextSub)
                                    .padding(.horizontal, 16).padding(.vertical, 7)
                                    .overlay(Capsule().stroke(Color(hex: 0xFFDDDDDD), lineWidth: 0.5))
                                    .contentShape(Rectangle())
                                    .onTapGesture { cancelTip = true }
                            }
                            if detail?.int("afterSaleType") == 2 && status == 20 && (detail?.str("returnTrackingNo") ?? "").isEmpty {
                                Text("填写退货物流").font(.system(size: 12)).foregroundColor(.white)
                                    .padding(.horizontal, 16).padding(.vertical, 7)
                                    .background(Primary).clipShape(Capsule())
                                    .contentShape(Rectangle())
                                    .onTapGesture { showLogistics = true }
                                    .padding(.leading, 10)
                            }
                            if status == 50 || status == 21 {
                                Text("申请平台介入").font(.system(size: 12)).foregroundColor(.white)
                                    .padding(.horizontal, 16).padding(.vertical, 7)
                                    .background(Primary).clipShape(Capsule())
                                    .contentShape(Rectangle())
                                    .onTapGesture { router.push(.arbitration(afterSaleId: detail?.str("afterSaleId") ?? "")) }
                                    .padding(.leading, 10)
                            }
                        }
                        .padding(12).background(Color.white)
                    }
                }

                ConfirmDialog(show: cancelTip, title: "提示", message: "确定要撤销此次售后申请吗？撤销后可重新发起",
                              onConfirm: {
                                  cancelTip = false
                                  Task {
                                      do {
                                          _ = try await Api.delAfterSale(detail?.str("afterSaleId") ?? "")
                                          toast("撤销成功")
                                          router.back()
                                      } catch { toast(error.apiMessage) }
                                  }
                              },
                              onDismiss: { cancelTip = false })

                AppBottomSheet(show: showLogistics, onDismiss: { showLogistics = false }) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("填写退货物流").font(.system(size: 16, weight: .bold)).foregroundColor(TextMain)
                        Text("快递公司").font(.system(size: 12)).foregroundColor(TextSub).padding(.top, 12)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(companies, id: \.self) { name in
                                    Text(name).font(.system(size: 11)).foregroundColor(company == name ? Primary : TextMain)
                                        .padding(.horizontal, 10).padding(.vertical, 6)
                                        .background(company == name ? Primary.opacity(0.1) : Color(hex: 0xFFF5F6FA))
                                        .clipShape(Capsule())
                                        .contentShape(Rectangle())
                                        .onTapGesture { company = name }
                                }
                            }
                        }.padding(.top, 6)
                        AppTextField(text: $trackingNo, placeholder: "请输入快递单号", height: 44, fontSize: 13).padding(.top, 12)
                        PrimaryButton("提交", height: 44, loading: submitting) { submitLogistics() }
                            .padding(.top, 14).padding(.bottom, 16)
                    }.padding(.horizontal, 16)
                }
            }
        }
        .task(id: orderId) { await load() }
    }

    private func load() async {
        loading = true
        do {
            detail = asJO(try await Api.getAfterSale(orderId))
            loading = false
        } catch {
            loading = false
            toast(error.apiMessage)
        }
    }

    private func submitLogistics() {
        if company.isEmpty { toast("请选择快递公司"); return }
        if trackingNo.isEmpty { toast("请输入快递单号"); return }
        if submitting { return }
        submitting = true
        Task {
            do {
                _ = try await Api.returnAfterSale(["afterSaleId": detail?.str("afterSaleId") ?? "", "expressCompany": company, "trackingNo": trackingNo])
                toast("提交成功")
                showLogistics = false
                await load()
            } catch { toast(error.apiMessage) }
            submitting = false
        }
    }
}

// MARK: - 平台介入（仲裁）

struct ArbitrationScreen: View {
    @EnvironmentObject var router: Router
    let afterSaleId: String
    @State private var reason = ""
    @State private var submitting = false
    @StateObject private var picker = ImagePickerModel(max: 9)

    var body: some View {
        AppPage(title: "申请平台介入", onBack: { router.back() }) {
            ScrollView {
                VStack(spacing: 0) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("介入原因").font(.system(size: 13, weight: .bold)).foregroundColor(TextMain)
                        AppTextField(text: Binding(get: { reason }, set: { reason = String($0.prefix(200)) }),
                                     placeholder: "请说明需要平台介入的原因", height: 100, fontSize: 13)
                            .padding(.top, 8)
                        Text("上传凭证（最多9张）").font(.system(size: 13, weight: .bold)).foregroundColor(TextMain)
                            .padding(.top, 14).padding(.bottom, 8)
                        ImageGrid(picker: picker)
                    }
                    .padding(14).background(Color.white).clipShape(RoundedRectangle(cornerRadius: 12))

                    PrimaryButton("提交申请", height: 44, loading: submitting || picker.uploading) { submit() }
                        .padding(.top, 16)
                }.padding(12)
            }
        }
    }

    private func submit() {
        if reason.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { toast("请填写介入原因"); return }
        if submitting { return }
        submitting = true
        Task {
            do {
                _ = try await Api.toArbitration(["afterSaleId": afterSaleId, "reason": reason.trimmingCharacters(in: .whitespacesAndNewlines), "images": picker.urls])
                toast("提交成功")
                router.back()
            } catch { toast(error.apiMessage) }
            submitting = false
        }
    }
}

// MARK: - 发表评价

struct ReviewWriteScreen: View {
    @EnvironmentObject var router: Router
    let orderId: String
    @State private var rating = 0
    @State private var content = ""
    @State private var submitting = false
    @StateObject private var picker = ImagePickerModel(max: 9)

    private let scoreText = ["非常差", "较差", "一般", "满意", "非常满意"]

    var body: some View {
        AppPage(title: "发表评价", onBack: { router.back() }) {
            ScrollView {
                VStack(spacing: 0) {
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(spacing: 0) {
                            Text("商品评分").font(.system(size: 13, weight: .bold)).foregroundColor(TextMain)
                            Spacer()
                            Text(rating > 0 ? scoreText[rating - 1] : "请选择").font(.system(size: 12)).foregroundColor(Primary)
                        }
                        HStack(spacing: 10) {
                            ForEach(1...5, id: \.self) { star in
                                Text("★").font(.system(size: 26))
                                    .foregroundColor(star <= rating ? Color(hex: 0xFFFFB300) : Color(hex: 0xFFDDDDDD))
                                    .onTapGesture { rating = star }
                            }
                        }.padding(.top, 10)

                        AppTextField(text: Binding(get: { content }, set: { content = String($0.prefix(200)) }),
                                     placeholder: "说说这件商品怎么样吧～", height: 100, fontSize: 13)
                            .padding(.top, 12)
                        Text("\(content.count)/200").font(.system(size: 10)).foregroundColor(TextSub)
                            .frame(maxWidth: .infinity, alignment: .trailing)

                        Text("上传图片（最多9张）").font(.system(size: 13, weight: .bold)).foregroundColor(TextMain)
                            .padding(.top, 12).padding(.bottom, 8)
                        ImageGrid(picker: picker)
                    }
                    .padding(14).background(Color.white).clipShape(RoundedRectangle(cornerRadius: 12))

                    PrimaryButton("提交评价", height: 44, loading: submitting || picker.uploading) { submit() }
                        .padding(.top, 16)
                }.padding(12)
            }
        }
    }

    private func submit() {
        if rating == 0 { toast("请先对商品评分"); return }
        if content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { toast("请输入评价内容"); return }
        if submitting { return }
        submitting = true
        Task {
            do {
                _ = try await Api.addGoodsProduct([
                    "orderItemId": orderId, "rating": rating,
                    "content": content.trimmingCharacters(in: .whitespacesAndNewlines), "images": picker.urls
                ])
                toast("评价成功")
                router.back()
            } catch { toast(error.apiMessage) }
            submitting = false
        }
    }
}

// MARK: - 我的评价（指定订单）

struct ReviewListScreen: View {
    @EnvironmentObject var router: Router
    let orderId: String
    @State private var list: [JO] = []
    @State private var loading = true
    @State private var page = 1
    @State private var hasMore = true
    @State private var deleteTarget: JO?
    @State private var previewImages: [String] = []
    @State private var previewIndex = 0

    var body: some View {
        ZStack {
            AppPage(title: "我的评价", onBack: { router.back() }) {
                if loading && list.isEmpty {
                    LoadingBox()
                } else if list.isEmpty {
                    EmptyBox(text: "暂无评价")
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(Array(list.enumerated()), id: \.offset) { index, item in
                                VStack(alignment: .leading, spacing: 0) {
                                    HStack(spacing: 0) {
                                        let n = max(0, min(5, item.int("rating")))
                                        Text(String(repeating: "★", count: n)).font(.system(size: 12)).foregroundColor(Color(hex: 0xFFFFB300))
                                        Spacer()
                                        Text(String(item.str("createdTime").replacingOccurrences(of: "T", with: " ").prefix(16)))
                                            .font(.system(size: 10)).foregroundColor(TextSub)
                                    }
                                    Text(item.str("content")).font(.system(size: 12)).foregroundColor(TextMain).padding(.top, 6)
                                    let imgs = item.strArr("images")
                                    if !imgs.isEmpty {
                                        ScrollView(.horizontal, showsIndicators: false) {
                                            HStack(spacing: 6) {
                                                ForEach(Array(imgs.enumerated()), id: \.offset) { idx, img in
                                                    NetImage(img).frame(width: 64, height: 64).clipShape(RoundedRectangle(cornerRadius: 6))
                                                        .onTapGesture { previewImages = imgs; previewIndex = idx }
                                                }
                                            }
                                        }.padding(.top, 6)
                                    }
                                    Text("删除评价").font(.system(size: 11)).foregroundColor(Danger)
                                        .frame(maxWidth: .infinity, alignment: .trailing).padding(.top, 8)
                                        .onTapGesture { deleteTarget = item }
                                }
                                .padding(12).background(Color.white).clipShape(RoundedRectangle(cornerRadius: 12))
                                .padding(.bottom, 10)
                                .onAppear {
                                    if index == list.count - 2 && hasMore && !loading {
                                        page += 1
                                        Task { await load(reset: false) }
                                    }
                                }
                            }
                            Text(hasMore ? "加载更多" : "没有更多了")
                                .font(.system(size: 11)).foregroundColor(TextSub)
                                .frame(maxWidth: .infinity).padding(12)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    if hasMore && !loading { page += 1; Task { await load(reset: false) } }
                                }
                        }.padding(10)
                    }
                }

                ConfirmDialog(show: deleteTarget != nil, title: "提示", message: "确定删除这条评价吗？",
                              onConfirm: {
                                  guard let target = deleteTarget else { return }
                                  deleteTarget = nil
                                  Task {
                                      do {
                                          _ = try await Api.deleteReviews(target.str("commentId"))
                                          toast("删除成功")
                                          await load(reset: true)
                                      } catch { toast(error.apiMessage) }
                                  }
                              },
                              onDismiss: { deleteTarget = nil })
            }
            if !previewImages.isEmpty {
                ImagePreviewOverlay(images: previewImages, initialIndex: previewIndex) { previewImages = [] }
                    .zIndex(970)
            }
        }
        .task(id: orderId) { await load(reset: true) }
    }

    private func load(reset: Bool) async {
        if reset { page = 1; hasMore = true }
        loading = true
        do {
            let data = try await Api.getReviews(["pageNum": page, "pageSize": 10])
            let obj = asJO(data)
            let items = (obj?.arr("list") ?? []).filter { $0.str("orderId") == orderId }
            if reset { list = [] }
            list.append(contentsOf: items)
            hasMore = page < (obj?.int("totalPage") ?? 1)
            loading = false
        } catch {
            loading = false
            if page > 1 { page -= 1 }
            toast(error.apiMessage)
        }
    }
}