import SwiftUI

// MARK: - 我的钱包

struct MoneyScreen: View {
    @EnvironmentObject var router: Router
    private let t = T("money")
    @State private var balance = 0.0
    @State private var totalRecharge = 0.0
    @State private var totalGift = 0.0
    @State private var status = 1
    @State private var page = 1
    @State private var loading = true
    @State private var noMore = false
    @State private var list: [JO] = []
    @State private var packages: [JO] = []
    @State private var showRecharge = false
    @State private var showPay = false
    @State private var packageId = ""
    @State private var rechargeAmount = 0.0
    @State private var paying = false
    @State private var cancelOrder: JO?

    private let payWays: [PayWay] = [
        PayWay("wechat", T("money")["wechatPayName"], "/static/wepay.png", T("money")["wechatSafePay"]),
        PayWay("alipay", T("money")["alipayPayName"], "/static/alipay.png", T("money")["alipaySafePay"])
    ]

    var body: some View {
        AppPage(title: t["title"], onBack: { router.back() }) {
            ZStack {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        assetsCard.padding(16)

                        HStack(spacing: 6) {
                            RoundedRectangle(cornerRadius: 2).fill(Primary).frame(width: 4, height: 15)
                            Text(t["amountDetail"]).font(.system(size: 15, weight: .bold)).foregroundColor(TextMain)
                            Spacer()
                        }
                        .padding(.horizontal, 16)

                        HStack(spacing: 24) {
                            ForEach(Array([(1, t["paid"]), (0, t["pending"])].enumerated()), id: \.offset) { _, pair in
                                let v = pair.0
                                let label = pair.1
                                VStack(spacing: 0) {
                                    Text(label)
                                        .font(.system(size: 14, weight: status == v ? .bold : .regular))
                                        .foregroundColor(status == v ? Primary : TextSub)
                                    Rectangle().fill(status == v ? Primary : Color.clear).frame(width: 20, height: 2).padding(.top, 4)
                                }
                                .contentShape(Rectangle())
                                .onTapGesture { status = v }
                                Spacer(minLength: 0)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(16)

                        if loading && list.isEmpty {
                            LoadingBox()
                        } else if list.isEmpty {
                            EmptyBox(text: t["noMoreData"])
                        } else {
                            ForEach(Array(list.enumerated()), id: \.offset) { index, item in
                                recordCard(item)
                                    .padding(.horizontal, 16).padding(.vertical, 5)
                                    .onAppear {
                                        if index == list.count - 3 && !loading && !noMore && !list.isEmpty {
                                            loadMore()
                                        }
                                    }
                            }
                        }
                        if noMore && !list.isEmpty {
                            Text(t["noMoreData"]).foregroundColor(TextSub).font(.system(size: 12)).padding(12)
                        }
                    }
                    .padding(.bottom, 20 + safeAreaBottom)
                }

                LoadingDialog(show: paying, text: t["loading"])

                RechargeSheet(show: showRecharge, packages: packages, onDismiss: { showRecharge = false }) { pkg in
                    packageId = pkg.str("packageId")
                    rechargeAmount = pkg.num("rechargeAmount")
                    showRecharge = false
                    showPay = true
                }

                PaySelectSheet(show: showPay, amount: fmt2(rechargeAmount), payWays: payWays,
                               onDismiss: { showPay = false }, onConfirm: { recharge($0) })

                ConfirmDialog(show: cancelOrder != nil, title: t["tip"], message: t["confirmCancelOrder"],
                              onConfirm: confirmCancelOrder, onDismiss: { cancelOrder = nil })
            }
        }
        .task {
            async let pkgTask: Void = loadPackages()
            await loadInfo()
            await pkgTask
        }
        .task(id: status) {
            page = 1
            noMore = false
            await loadList()
        }
    }

    private var assetsCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                Text(t["totalAssets"]).foregroundColor(.white).font(.system(size: 13))
                Spacer()
                Button(action: { showRecharge = true }) {
                    Text(t["recharge"]).foregroundColor(Primary).font(.system(size: 12))
                        .padding(.horizontal, 12).padding(.vertical, 4)
                        .background(Color.white).clipShape(RoundedRectangle(cornerRadius: 12))
                }.buttonStyle(.plain)
            }
            Text(fmt2(balance)).foregroundColor(.white).font(.system(size: 30, weight: .bold)).padding(.vertical, 6)
            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(t["totalRechargeLabel"]).foregroundColor(.white.opacity(0.8)).font(.system(size: 11))
                    Text(fmt2(totalRecharge)).foregroundColor(.white).font(.system(size: 15))
                }.frame(maxWidth: .infinity, alignment: .leading)
                VStack(alignment: .leading, spacing: 2) {
                    Text(t["totalGiftLabel"]).foregroundColor(.white.opacity(0.8)).font(.system(size: 11))
                    Text(fmt2(totalGift)).foregroundColor(.white).font(.system(size: 15))
                }.frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(18)
        .background(horizontalGradient([Primary, Color(hex: 0xFF87B9FF)]))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func recordCard(_ item: JO) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                Text(item.str("orderNo")).font(.system(size: 12)).foregroundColor(TextSub)
                Spacer()
                Text(item.str("orderStatusDesc"))
                    .font(.system(size: 12))
                    .foregroundColor(item.str("orderStatusDesc") == "已支付" ? Color(hex: 0xFF52C41A) : Danger)
            }
            Text(item.str("packageName")).font(.system(size: 14, weight: .medium)).foregroundColor(TextMain).padding(.top, 8)
            HStack(spacing: 0) {
                Text("￥\(item.money("rechargeAmount"))").foregroundColor(Danger).font(.system(size: 16, weight: .bold))
                Spacer()
                Text(item.str("payType") == "wechat" ? t["wechatPay"] : t["alipay"]).font(.system(size: 11)).foregroundColor(TextSub)
            }.padding(.top, 6)
            Text(item.str("createdTime")).font(.system(size: 11)).foregroundColor(TextSub).padding(.top, 6)
            if item.str("orderStatusDesc") == "待支付" {
                HStack(spacing: 0) {
                    Spacer()
                    OrderBtn(text: t["continuePay"], danger: false) { continuePay(item) }
                    OrderBtn(text: t["cancelOrder"], danger: true) { cancelOrder = item }
                }.padding(.top, 10)
            }
        }
        .padding(14)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func loadPackages() async {
        if let data = try? await Api.getPackage([:]) {
            packages = asJOs(data)
        }
    }

    private func loadInfo() async {
        if let data = try? await Api.MyPackage(), let o = asJO(data) {
            balance = o.num("balance")
            totalRecharge = o.num("totalRecharge")
            totalGift = o.num("totalGiftAmount")
        }
    }

    private func loadList() async {
        loading = true
        do {
            let data = try await Api.getMyPackage(["pageNum": page, "pageSize": 10, "orderStatus": status])
            let o = asJO(data)
            if page == 1 { list = [] }
            list.append(contentsOf: o?.arr("list") ?? [])
            noMore = (o?.int("totalPage") ?? 0) <= page
        } catch {
            if page > 1 { page -= 1 }
            toast(error.apiMessage)
        }
        loading = false
    }

    private func loadMore() {
        if loading || noMore { return }
        page += 1
        Task { await loadList() }
    }

    private func recharge(_ way: PayWay) {
        if paying { return }
        showPay = false
        Task {
            paying = true
            do {
                let res = try await Api.byPackage(["packageId": packageId, "doPayParam": ["payType": way.value, "platform": "app"]])
                paying = false
                Pay.request(type: way.value, data: res) { ok in
                    if ok { Task { await loadInfo(); await loadList() } }
                }
            } catch {
                paying = false
                toast(error.apiMessage)
            }
        }
    }

    private func continuePay(_ item: JO) {
        if paying { return }
        Task {
            paying = true
            do {
                let res = try await Api.continueByPackage(["orderId": item.str("orderId"), "payType": "wechat", "platform": "app"])
                paying = false
                Pay.request(type: "wechat", data: res) { ok in
                    if ok { Task { await loadList() } }
                }
            } catch {
                paying = false
                toast(error.apiMessage)
            }
        }
    }

    private func confirmCancelOrder() {
        guard let o = cancelOrder else { return }
        cancelOrder = nil
        Task {
            do {
                _ = try await Api.deletePackage(o.str("orderId"))
                toast(t["cancelSuccess"])
                await loadList()
                await loadInfo()
            } catch {
                toast(error.apiMessage.isEmpty ? "操作失败" : error.apiMessage)
            }
        }
    }
}

private struct RechargeSheet: View {
    let show: Bool
    let packages: [JO]
    var onDismiss: () -> Void = {}
    let onConfirm: (JO) -> Void
    @State private var selected = ""
    private let t = T("recharge")

    var body: some View {
        AppBottomSheet(show: show, onDismiss: onDismiss) {
            SheetTitle(title: t["title"], onClose: onDismiss)
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                    ForEach(Array(packages.enumerated()), id: \.offset) { _, pkg in
                        let active = selected == pkg.str("packageId")
                        VStack(spacing: 0) {
                            Text("¥\(pkg.money("rechargeAmount"))").font(.system(size: 16, weight: .bold)).foregroundColor(TextMain)
                            if pkg.num("giftAmount") > 0 {
                                Text("\(t["giftPrefix"])\(pkg.money("giftAmount"))\(t["yuanUnit"])").font(.system(size: 10)).foregroundColor(Danger)
                            }
                            Text(pkg.str("packageName")).font(.system(size: 10)).foregroundColor(TextSub).padding(.top, 3)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                        .background(active ? Primary.opacity(0.08) : Color(hex: 0xFFF6F7F9))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(active ? Primary : Color.clear, lineWidth: 1))
                        .contentShape(Rectangle())
                        .onTapGesture { selected = pkg.str("packageId") }
                    }
                }
            }
            .frame(height: 220)
            .padding(.horizontal, 14)

            PrimaryButton(t["rechargeNow"], enabled: !selected.isEmpty, action: {
                if let pkg = packages.first(where: { $0.str("packageId") == selected }) { onConfirm(pkg) }
            })
            .padding(16)
        }
        .onChange(of: show) { shown in if shown { selected = "" } }
    }
}

// MARK: - 收益提现

struct WithdrawScreen: View {
    @EnvironmentObject var router: Router
    private let t = T("widthDraw")
    @State private var balance = 0.0
    @State private var page = 1
    @State private var loading = true
    @State private var noMore = false
    @State private var showAmount = false
    @State private var showType = false
    @State private var amount = ""
    @State private var submitting = false
    @State private var list: [JO] = []

    var body: some View {
        ZStack {
            AppPage(title: t["title"], onBack: { router.back() }, background: .white) {
                ZStack {
                    VStack(spacing: 0) {
                        verticalGradient([Primary, Color.clear]).frame(height: rpx(880)).frame(maxWidth: .infinity)
                        Spacer()
                    }

                    ScrollView {
                        LazyVStack(spacing: 0) {
                            balanceCard
                            HStack(spacing: 0) {
                                RoundedRectangle(cornerRadius: rpx(4)).fill(Color(hex: 0xFF247FFF)).frame(width: rpx(8), height: rpx(32))
                                Text(t["withdrawRecord"]).font(.system(size: rpxSp(32), weight: .bold)).foregroundColor(Color(hex: 0xFF303133))
                                    .padding(.leading, rpx(10))
                                Spacer()
                            }
                            .padding(.top, rpx(32))

                            if loading && list.isEmpty { LoadingBox() }
                            ForEach(Array(list.enumerated()), id: \.offset) { index, item in
                                recordCard(item)
                                    .padding(.top, rpx(32))
                                    .onAppear {
                                        if index == list.count - 3 && !loading && !noMore && !list.isEmpty { loadMore() }
                                    }
                            }
                            if noMore && !list.isEmpty {
                                Text(t["noMoreData"]).font(.system(size: rpxSp(24))).foregroundColor(Color(hex: 0xFF949599))
                                    .frame(maxWidth: .infinity).padding(.top, rpx(120))
                            }
                        }
                        .padding(.horizontal, rpx(32))
                        .padding(.top, rpx(100)).padding(.bottom, rpx(100) + safeAreaBottom)
                    }
                }
            }

            if showAmount { amountDialog }
            if showType { typeSheet }
        }
        .task { await loadInfo(); await loadList() }
    }

    private var balanceCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                Text(t["withdrawable"]).foregroundColor(.white).font(.system(size: rpxSp(24)))
                Spacer()
                Button(action: { showAmount = true }) {
                    Text(t["withdraw"]).foregroundColor(Color(hex: 0xFF549BFF)).font(.system(size: rpxSp(24), weight: .bold))
                        .frame(width: rpx(118), height: rpx(40))
                        .background(Color.white).clipShape(Capsule())
                }.buttonStyle(.plain)
            }
            Text(fmt2(balance)).foregroundColor(.white).font(.system(size: rpxSp(72), weight: .bold)).padding(.top, rpx(20))
            HStack(alignment: .top, spacing: 0) {
                Text(t["withdrawRule"]).foregroundColor(.white).font(.system(size: rpxSp(20))).frame(width: rpx(150), alignment: .leading)
                Text(t["withdrawRules"]).foregroundColor(.white).font(.system(size: rpxSp(20)))
                Spacer(minLength: 0)
            }.padding(.top, rpx(30))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(minHeight: rpx(244), alignment: .topLeading)
        .padding(rpx(40))
        .background(Color(hex: 0xFF549BFF))
        .clipShape(RoundedRectangle(cornerRadius: rpx(24)))
    }

    private func recordCard(_ item: JO) -> some View {
        let desc = item.str("transferStatusDesc")
        let statusColor: Color = (desc == t["withdrawSuccess"] || desc == "提现成功") ? Color(hex: 0xFF06B249)
            : ((desc == t["withdrawing"] || desc == "提现中") ? Color(hex: 0xFF549BFF) : Color(hex: 0xFFE33C64))
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                Text(item.str("transferNo")).font(.system(size: rpxSp(28))).foregroundColor(Color(hex: 0xFF303133))
                    .padding(.leading, rpx(16))
                Spacer()
                Text(desc).font(.system(size: rpxSp(32))).foregroundColor(statusColor)
            }
            VStack(alignment: .leading, spacing: 0) {
                Text(item.str("packageName")).font(.system(size: rpxSp(24))).foregroundColor(Color(hex: 0xFF303133))
                HStack(alignment: .bottom, spacing: 0) {
                    HStack(alignment: .bottom, spacing: 0) {
                        Text("￥").font(.system(size: rpxSp(20))).foregroundColor(Color(hex: 0xFF303133))
                        Text(item.money("transferAmount")).font(.system(size: rpxSp(28))).foregroundColor(Color(hex: 0xFF303133))
                    }
                    Spacer()
                    Text(item.str("transferType") == "wechat" ? t["wechat"] : t["alipay"])
                        .font(.system(size: rpxSp(24))).foregroundColor(Color(hex: 0xFF949599))
                }.padding(.top, rpx(4))
                Text(item.str("createdTime")).font(.system(size: rpxSp(24))).foregroundColor(Color(hex: 0xFF949599)).padding(.top, rpx(4))
            }
            .padding(.leading, rpx(36)).padding(.top, rpx(26)).padding(.bottom, rpx(26))
        }
        .padding(rpx(24))
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: rpx(24)))
        .overlay(RoundedRectangle(cornerRadius: rpx(24)).stroke(Color(hex: 0x1F549BFF), lineWidth: rpx(2)))
    }

    private var amountDialog: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea().onTapGesture { showAmount = false; amount = "" }
            VStack(spacing: 0) {
                Text(t["amountPopupTitle"])
                    .font(.system(size: rpxSp(32), weight: .medium))
                    .foregroundColor(Color(hex: 0xFF333333))
                    .frame(maxWidth: .infinity)
                    .padding(.leading, rpx(30)).padding(.trailing, rpx(30)).padding(.top, rpx(40)).padding(.bottom, rpx(20))
                HStack(spacing: 0) {
                    Text("¥").font(.system(size: rpxSp(36))).foregroundColor(Color(hex: 0xFF333333)).padding(.trailing, rpx(10))
                    ZStack(alignment: .leading) {
                        if amount.isEmpty {
                            Text(t["amountPlaceholder"]).font(.system(size: rpxSp(36))).foregroundColor(Color(hex: 0xFF999999))
                        }
                        TextField("", text: Binding(get: { amount }, set: { amount = filterAmount($0) }))
                            .font(.system(size: rpxSp(36)))
                            .foregroundColor(Color(hex: 0xFF333333))
                            .keyboardType(.decimalPad)
                    }
                }
                .padding(.leading, rpx(40)).padding(.trailing, rpx(40)).padding(.top, rpx(20))
                Rectangle().fill(Color(hex: 0xFFEEEEEE)).frame(height: rpx(2)).padding(.horizontal, rpx(40))
                Spacer().frame(height: rpx(40))
                HStack(spacing: 0) {
                    Button(action: { showAmount = false; amount = "" }) {
                        Text(t["cancel"]).font(.system(size: rpxSp(30))).foregroundColor(Color(hex: 0xFF666666))
                            .frame(maxWidth: .infinity).frame(height: rpx(77)).background(Color(hex: 0xFFF5F5F5))
                    }.buttonStyle(.plain)
                    Button(action: confirmAmount) {
                        Text(t["confirm"]).font(.system(size: rpxSp(30))).foregroundColor(.white)
                            .frame(maxWidth: .infinity).frame(height: rpx(77)).background(Color(hex: 0xFF007AFF))
                    }.buttonStyle(.plain)
                }
            }
            .frame(width: rpx(520))
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: rpx(16)))
        }
        .zIndex(700)
    }

    private var typeSheet: some View {
        ZStack(alignment: .bottom) {
            Color.black.opacity(0.35).ignoresSafeArea().onTapGesture { showType = false }
            VStack(spacing: 0) {
                Text(t["withdrawTo"]).font(.system(size: rpxSp(26))).foregroundColor(Color(hex: 0xFF999999))
                    .frame(maxWidth: .infinity).padding(.vertical, rpx(28)).background(Color.white)
                Rectangle().fill(Color(hex: 0xFFEEEEEE)).frame(height: 1)
                Button(action: { apply("wechat") }) {
                    Text(t["wechat"]).font(.system(size: rpxSp(32))).foregroundColor(Color(hex: 0xFF333333))
                        .frame(maxWidth: .infinity).frame(height: rpx(100)).background(Color.white)
                }.buttonStyle(.plain)
                Rectangle().fill(Color(hex: 0xFFEEEEEE)).frame(height: 1)
                Button(action: { apply("alipay") }) {
                    Text(t["alipay"]).font(.system(size: rpxSp(32))).foregroundColor(Color(hex: 0xFF333333))
                        .frame(maxWidth: .infinity).frame(height: rpx(100)).background(Color.white)
                }.buttonStyle(.plain)
                Spacer().frame(height: rpx(16))
                Button(action: { showType = false }) {
                    Text(t["cancel"]).font(.system(size: rpxSp(32))).foregroundColor(Color(hex: 0xFF333333))
                        .frame(maxWidth: .infinity).frame(height: rpx(100)).background(Color.white)
                }.buttonStyle(.plain)
            }
            .padding(.bottom, safeAreaBottom)
            .background(Color(hex: 0xFFF7F7F7))
        }
        .ignoresSafeArea(edges: .bottom)
        .zIndex(710)
    }

    private func filterAmount(_ raw: String) -> String {
        var v = raw.filter { $0.isNumber || $0 == "." }
        if let dot = v.firstIndex(of: ".") {
            let head = String(v[..<v.index(after: dot)])
            let tail = v[v.index(after: dot)...].filter { $0 != "." }
            v = head + String(tail.prefix(2))
        }
        return v
    }

    private func confirmAmount() {
        let v = Double(amount) ?? 0
        let maxAmount = (balance > 0 && balance < 500) ? floor(balance * 100) / 100 : 500.0
        if v <= 0 { toast(t["invalidAmount"]); return }
        if v > maxAmount { toast("\(t["maxAmountTip"])\(fmt2(maxAmount))"); return }
        showAmount = false
        showType = true
    }

    private func loadInfo() async {
        if let data = try? await Api.getAvailableBalance() {
            balance = asJO(data)?.num("balance") ?? 0
        }
    }

    private func loadList() async {
        loading = true
        do {
            let data = try await Api.getTransferList(["pageNum": page, "pageSize": 10])
            let o = asJO(data)
            if page == 1 { list = [] }
            list.append(contentsOf: o?.arr("list") ?? [])
            noMore = (o?.int("totalPage") ?? 0) <= page
        } catch {
            if page > 1 { page -= 1 }
            toast(error.apiMessage)
        }
        loading = false
    }

    private func loadMore() {
        if loading || noMore { return }
        page += 1
        Task { await loadList() }
    }

    private func apply(_ type: String) {
        let value = Double(amount) ?? 0
        if submitting { return }
        if value < 1 || value > 500 { toast(t["amountRangeTip"]); return }
        if value > balance { toast(t["balanceNotEnough"]); return }
        showType = false
        submitting = true
        Task {
            do {
                let data = try await Api.applyAgent(["amount": value, "transferType": type])
                let obj = asJO(data)
                if let obj = obj, obj.str("appId").isEmpty && type == "wechat" {
                    toast(obj.str("subMsg"))
                } else {
                    toast(t["withdrawSuccess"])
                }
                amount = ""
                showAmount = false
                submitting = false
                await loadInfo()
                await loadList()
            } catch {
                submitting = false
                toast(error.apiMessage)
            }
        }
    }
}