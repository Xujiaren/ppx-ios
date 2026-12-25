import SwiftUI

private let CUSTOMER_SERVICE_URL = "https://work.weixin.qq.com/kfid/kfcbf5405cc827b67f1"

func openCustomerService() {
    if let url = URL(string: CUSTOMER_SERVICE_URL) {
        UIApplication.shared.open(url, options: [:], completionHandler: nil)
    } else {
        toast("没有可打开客服链接的应用")
    }
}

// MARK: - 洗护下单

struct WashServiceScreen: View {
    @EnvironmentObject var router: Router
    let sn: String
    var presetSize: String = ""
    private let t = T("washService")

    @State private var select: Int
    @State private var machineId = ""
    @State private var washPrice = 0.0
    @State private var dryPrice = 0.0
    @State private var washDuration = 20
    @State private var dryDuration = 30
    @State private var currentService = ""
    @State private var currentPrice = "0.00"
    @State private var customPrice = "0.00"
    @State private var balance = 0.0
    @State private var loading = false
    @State private var serviceList: [JO] = []
    @State private var showPay = false
    @State private var paying = false
    @State private var payWays: [PayWay] = []
    @State private var showSuccess = false

    init(sn: String, presetSize: String = "") {
        self.sn = sn
        self.presetSize = presetSize
        _select = State(initialValue: Int(presetSize) ?? 1)
    }

    private var sizeItems: [(Int, String, String)] {
        [(1, t["ranch1"], "25KG以上"), (4, t["ranch2"], "10-25KG"), (2, t["ranch3"], "10KG以下"), (3, t["ranch4"], t["con"])]
    }

    private func petSize() -> String {
        switch select {
        case 1: return "L"
        case 2: return "S"
        case 4: return "M"
        default: return ""
        }
    }

    private func calcCustom() {
        customPrice = String(format: "%.2f", Double(washDuration) * washPrice + Double(dryDuration) * dryPrice)
    }

    var body: some View {
        ZStack {
            verticalGradient([Primary, Color.white])
                .ignoresSafeArea()

            VStack(spacing: 0) {
                AppTopBar(title: t["navTitle"], onBack: { router.back() }, background: .clear)

                ScrollView {
                    VStack(spacing: 0) {
                        Text(t["title"])
                            .font(.system(size: rpxSp(48), weight: .bold))
                            .foregroundColor(Color(hex: 0xFF247FFF))
                            .padding(.top, rpx(34))

                        HStack(alignment: .top, spacing: 0) {
                            SizeCardView(item: sizeItems[0], select: select, icon: "/static/wash/pet1.png", width: rpx(220), height: rpx(204),
                                         accent: Color(hex: 0xFFBFDAFF), titleColor: Color(hex: 0xFF247FFF), subColor: Color(hex: 0xFF6C9AD9),
                                         iconW: rpx(144), iconH: rpx(122)) {
                                select = $0; currentService = ""; Task { await loadList() }
                            }
                            Spacer()
                            SizeCardView(item: sizeItems[1], select: select, icon: "/static/wash/pet4.png", width: rpx(220), height: rpx(204),
                                         accent: Color(hex: 0xFFFFD1D1), titleColor: Color(hex: 0xFFFF4C24), subColor: Color(hex: 0xFFD96C6C),
                                         iconW: rpx(144), iconH: rpx(122)) {
                                select = $0; currentService = ""; Task { await loadList() }
                            }
                            Spacer()
                            SizeCardView(item: sizeItems[2], select: select, icon: "/static/wash/pet2.png", width: rpx(220), height: rpx(204),
                                         accent: Color(hex: 0xFFFFF4EC), titleColor: Color(hex: 0xFFF98130), subColor: Color(hex: 0xFFBF825A),
                                         iconW: rpx(158), iconH: rpx(122)) {
                                select = $0; currentService = ""; Task { await loadList() }
                            }
                        }
                        .padding(.top, rpx(94))

                        SizeCardView(item: sizeItems[3], select: select, icon: "/static/wash/pet3.png", width: nil, height: rpx(138),
                                     accent: Color(hex: 0xFFD9DFFF), titleColor: Color(hex: 0xFF324ECF), subColor: Color(hex: 0xFF828EC2),
                                     iconW: rpx(128), iconH: rpx(124), horizontal: true) { _ in
                            select = 3
                            washDuration = 20
                            dryDuration = 30
                            calcCustom()
                        }
                        .padding(.top, rpx(22))

                        if select != 3 {
                            serviceListSection.padding(.top, rpx(40))
                        } else {
                            customSection.padding(.top, rpx(40))
                        }

                        Text(t["msg"])
                            .font(.system(size: rpxSp(28)))
                            .foregroundColor(Color(hex: 0xFF949599))
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                            .padding(.top, rpx(94))

                        Button(action: { Task { await openPay() } }) {
                            Text(t["pay"]).font(.system(size: rpxSp(36))).foregroundColor(.white)
                                .frame(width: rpx(400), height: rpx(80))
                                .background(Color(hex: 0xFF549BFF))
                                .clipShape(Capsule())
                        }.buttonStyle(.plain)
                        .padding(.top, rpx(94))

                        Button(action: { router.push(.washOrder) }) {
                            Text(t["order"]).font(.system(size: rpxSp(36))).foregroundColor(Color(hex: 0xFF549BFF))
                                .frame(width: rpx(400), height: rpx(80))
                                .background(Color.white)
                                .overlay(Capsule().stroke(Color(hex: 0xFF549BFF), lineWidth: rpx(2)))
                        }.buttonStyle(.plain)
                        .padding(.top, rpx(32))
                        .padding(.bottom, rpx(40) + safeAreaBottom)
                    }
                    .padding(.horizontal, rpx(32)).padding(.top, rpx(40))
                }
            }

            LoadingDialog(show: paying, text: t["paying"])

            PaySelectSheet(show: showPay, amount: select == 3 ? customPrice : currentPrice, payWays: payWays,
                           onDismiss: { showPay = false },
                           onConfirm: { way in doPay(way) })

            ConfirmDialog(show: showSuccess, title: t["paySuccess"], message: t["deviceStarting"],
                          confirmText: t["viewOrder"], showCancel: false,
                          onConfirm: {
                              showSuccess = false
                              router.toHomeThen(.washOrder)
                          },
                          onDismiss: { showSuccess = false })
        }
        .task { await initialLoad() }
        .onReceive(NotificationCenter.default.publisher(for: AppEvents.douyinCouponSelected)) { _ in
            checkPendingCoupon()
        }
        .onAppear { checkPendingCoupon() }
    }

    private var serviceListSection: some View {
        VStack(spacing: rpx(30)) {
            if loading { LoadingBox() }
            ForEach(Array(serviceList.enumerated()), id: \.offset) { _, item in
                let active = currentService == item.str("packageId")
                let shape = RoundedRectangle(cornerRadius: rpx(24))
                HStack(alignment: .bottom, spacing: 0) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(Store.langCode == "zh" ? item.str("packageName") : "\(select == 1 ? t["ranch1"] : (select == 2 ? t["ranch3"] : t["ranch2"]))\(t["package"])")
                            .font(.system(size: rpxSp(36), weight: .semibold))
                            .foregroundColor(Color(hex: 0xFF222222))
                        Text(packageDurationText(item))
                            .font(.system(size: rpxSp(24)))
                            .foregroundColor(Color(hex: 0xFF949599))
                            .padding(.top, rpx(32))
                        HStack(spacing: 0) {
                            Text(t["serviceSend"]).font(.system(size: rpxSp(24))).foregroundColor(Color(hex: 0xFF949599))
                            ZStack {
                                Circle().fill(Color(hex: 0xFF549BFF)).frame(width: rpx(36), height: rpx(36))
                                Text("!").font(.system(size: rpxSp(24), weight: .semibold)).foregroundColor(.white)
                            }.padding(.leading, rpx(10))
                        }
                        .padding(.top, rpx(16))
                    }
                    Spacer()
                    HStack(alignment: .bottom, spacing: 0) {
                        Text("¥").font(.system(size: rpxSp(24))).foregroundColor(Color(hex: 0xFFE33C64))
                        Text(item.money("price")).font(.system(size: rpxSp(48))).foregroundColor(Color(hex: 0xFFE33C64))
                    }
                }
                .padding(.horizontal, rpx(40)).padding(.vertical, rpx(36))
                .background(Color(hex: 0xFFF7F7F7))
                .clipShape(shape)
                .overlay(shape.stroke(active ? Color(hex: 0xFFFFB042) : Color(hex: 0xFFF0E6D6), lineWidth: rpx(2)))
                .contentShape(Rectangle())
                .onTapGesture {
                    currentService = item.str("packageId")
                    washDuration = item.int("washDuration")
                    dryDuration = item.int("dryDuration")
                    currentPrice = item.money("price")
                }
            }
        }
    }

    private func packageDurationText(_ item: JO) -> String {
        var s = ""
        if item.int("washDuration") > 0 { s += "\(t["service1"]) \(item.int("washDuration")) \(t["time1"])" }
        if item.int("washDuration") > 0 && item.int("dryDuration") > 0 { s += "+" }
        if item.int("dryDuration") > 0 { s += "\(t["service2"]) \(item.int("dryDuration")) \(t["time1"])" }
        return s
    }

    private var customSection: some View {
        let shape = RoundedRectangle(cornerRadius: rpx(24))
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                Text(t["serviceTitle"]).font(.system(size: rpxSp(36), weight: .semibold)).foregroundColor(Color(hex: 0xFF222222))
                Spacer()
                HStack(alignment: .bottom, spacing: 0) {
                    Text("¥").font(.system(size: rpxSp(24))).foregroundColor(Color(hex: 0xFFE33C64))
                    Text(customPrice).font(.system(size: rpxSp(48))).foregroundColor(Color(hex: 0xFFE33C64))
                }
            }
            Text("\(t["service1"])：").font(.system(size: rpxSp(28))).foregroundColor(Color(hex: 0xFF303133)).padding(.top, rpx(12))
            ServiceDurationGrid(options: [0, 20, 25, 30, 35, 40], current: washDuration, text: { v in v == 0 ? t["time2"] : "\(v)\(t["time1"])" }) { v in
                washDuration = v
                calcCustom()
            }
            Text("\(t["service2"])：").font(.system(size: rpxSp(28))).foregroundColor(Color(hex: 0xFF303133)).padding(.top, rpx(12))
            ServiceDurationGrid(options: [30, 40, 50, 60, 70, 80], current: dryDuration, text: { "\($0)\(t["time1"])" }) { v in
                dryDuration = v
                calcCustom()
            }
        }
        .padding(.horizontal, rpx(40)).padding(.vertical, rpx(36))
        .background(Color(hex: 0xFFF7F7F7))
        .clipShape(shape)
        .overlay(shape.stroke(Color(hex: 0xFFF0E6D6), lineWidth: rpx(2)))
    }

    private func initialLoad() async {
        async let machineTask: Bool = loadMachine()
        async let balanceTask: Void = {
            if let data = try? await Api.MyPackage() {
                balance = asJO(data)?.num("balance") ?? 0
            }
        }()
        async let listTask: Void = loadList()
        _ = await (machineTask, balanceTask, listTask)
    }

    private func loadList() async {
        if select == 3 { return }
        loading = true
        do {
            let data = try await Api.getSelect(sn, petSize())
            serviceList = asJOs(data)
        } catch {
            serviceList = []
            toast(error.apiMessage)
        }
        loading = false
    }

    private func loadMachine() async -> Bool {
        guard let data = try? await Api.getMachineInfo(sn), let obj = asJO(data) else { return false }
        machineId = obj.str("machineId")
        let cfg = obj.obj("priceConfig")
        dryPrice = cfg?.num("dry") ?? 0
        washPrice = cfg?.num("wash") ?? 0
        calcCustom()
        return !machineId.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func buildPayWays(_ cards: [JO]) {
        var list: [PayWay] = [
            PayWay("wechat", t["wechatPayName"], "/static/wepay.png", t["wechatSafePay"]),
            PayWay("balance", t["balancePayName"], "/static/balance.png", "\(t["accountBalance"])\(fmt2(balance))"),
            PayWay("douyin", t["douyinPayName"], "/static/pay-card.png", t["douyinSafePay"])
        ]
        let today = Fmt.today("yyyy-MM-dd")
        for card in cards {
            let period = card.str("usagePeriod")
            let expired = !period.isEmpty && period.replacingOccurrences(of: "T", with: " ").prefix(10) < today
            list.append(PayWay("washcard", card.str("cardName"), "/static/pay-card.png",
                               (t["remainingTimes"]) + "\(card.int("remainingUses"))" + t["timesUnit"] + (expired ? t["expiredSuffix"] : ""),
                               disabled: expired, extra: card.str("redeemCodeId")))
        }
        list.append(PayWay("alipay", t["alipayPayName"], "/static/alipay.png", t["alipaySafePay"]))
        payWays = list
    }

    private func openPay() async {
        var cards: [JO] = []
        if select != 3 && !currentService.isEmpty {
            if let data = try? await Api.getCanUseCard(currentService) {
                cards = asJOs(data)
            }
        }
        buildPayWays(cards)
        showPay = true
    }

    private func doPay(_ way: PayWay) {
        if way.value == "douyin" {
            showPay = false
            Task {
                if machineId.isEmpty { _ = await loadMachine() }
                if machineId.isEmpty { toast(t["deviceUnavailableTip"]); return }
                if select != 3 && currentService.isEmpty { toast(t["selectPackage"]); return }
                router.push(.couponList(select: true))
            }
            return
        }
        if paying { return }
        Task {
            if machineId.isEmpty { _ = await loadMachine() }
            if machineId.isEmpty { toast(t["deviceUnavailableTip"]); return }
            if select != 3 && currentService.isEmpty { toast(t["selectPackage"]); return }
            if select == 3 && washDuration == 0 && dryDuration == 0 { toast(t["selectDuration"]); return }
            showPay = false
            paying = true
            var doPayParam: JO = ["payType": way.value, "platform": "app"]
            if way.value == "washcard", let extra = way.extra, !extra.isEmpty { doPayParam["redeemCodeId"] = extra }
            var params: JO = ["machineId": machineId, "doPayParam": doPayParam]
            if select == 3 {
                params["washDuration"] = washDuration
                params["dryDuration"] = dryDuration
            } else {
                params["packageId"] = currentService
            }
            do {
                let res = try await Api.washOrder(params)
                paying = false
                if Pay.isThirdParty(way.value) {
                    Pay.request(type: way.value, data: res) { ok in
                        DispatchQueue.main.async {
                            if ok { showSuccess = true } else { router.push(.washOrder) }
                        }
                    }
                } else {
                    showSuccess = true
                }
            } catch {
                paying = false
                toast(error.apiMessage.isEmpty ? "支付失败" : error.apiMessage)
            }
        }
    }

    private func checkPendingCoupon() {
        if let coupon = Store.consumeDouyinCoupon() {
            Task { await douyinVerify(coupon) }
        }
    }

    @MainActor
    private func douyinVerify(_ coupon: JO) async {
        if machineId.isEmpty { _ = await loadMachine() }
        if machineId.isEmpty { toast(t["deviceUnavailableTip"]); return }
        if select != 3 && currentService.isEmpty { toast(t["selectPackage"]); return }
        paying = true
        var params: JO = ["machineId": machineId, "memberCouponId": coupon.str("id"), "platform": "app"]
        if select != 3 { params["packageId"] = currentService }
        do {
            _ = try await Api.douyinOrder(params)
            paying = false
            showSuccess = true
        } catch {
            paying = false
            let status = (error as? ApiException)?.status ?? -1
            if status == 31015 {
                toast(t["douyinVerifying"])
                router.toHomeThen(.washOrder)
            } else if status == 1212 {
                toast(t["douyinCodeInvalid"])
            } else {
                toast(error.apiMessage)
            }
        }
    }
}

private struct SizeCardView: View {
    let item: (Int, String, String)
    let select: Int
    let icon: String
    let width: CGFloat?
    let height: CGFloat
    let accent: Color
    let titleColor: Color
    let subColor: Color
    let iconW: CGFloat
    let iconH: CGFloat
    var horizontal = false
    let onClick: (Int) -> Void

    var body: some View {
        let active = select == item.0
        let shape = RoundedRectangle(cornerRadius: rpx(24))
        Button(action: { onClick(item.0) }) {
            Group {
                if horizontal {
                    HStack(spacing: 0) {
                        VStack(spacing: 0) {
                            Text(item.1).font(.system(size: rpxSp(24), weight: .bold)).foregroundColor(titleColor)
                            Text(item.2).font(.system(size: rpxSp(20))).foregroundColor(subColor).padding(.top, rpx(4))
                        }
                        Spacer().frame(width: rpx(24))
                        NetImage(icon, contentMode: .fit).frame(width: iconW, height: iconH)
                    }
                    .padding(.horizontal, rpx(24))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    VStack(spacing: 0) {
                        Text(item.1).font(.system(size: rpxSp(24), weight: .bold)).foregroundColor(titleColor)
                        Text(item.2).font(.system(size: rpxSp(20))).foregroundColor(subColor).padding(.top, rpx(4))
                        NetImage(icon, contentMode: .fit).frame(width: iconW, height: iconH)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .frame(width: width, height: height)
            .frame(maxWidth: width == nil ? .infinity : nil)
            .background(cssGradient(angle: 135, colors: [accent, .white]))
            .clipShape(shape)
            .overlay(Group {
                if active { shape.stroke(titleColor, lineWidth: rpx(2)) }
            })
        }
        .buttonStyle(.plain)
    }
}

private struct ServiceDurationGrid: View {
    let options: [Int]
    let current: Int
    let text: (Int) -> String
    let onClick: (Int) -> Void

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(options.chunked(3).enumerated()), id: \.offset) { _, row in
                HStack(spacing: 0) {
                    ForEach(row, id: \.self) { v in
                        let active = current == v
                        let shape = RoundedRectangle(cornerRadius: rpx(28))
                        Button(action: { onClick(v) }) {
                            Text(text(v))
                                .font(.system(size: rpxSp(24)))
                                .foregroundColor(active ? Color(hex: 0xFFE33C64) : Color(hex: 0xFF949599))
                                .frame(width: rpx(184), height: rpx(56))
                                .background(active ? Color(hex: 0xFFFFEBEF) : Color.white)
                                .clipShape(shape)
                                .overlay(shape.stroke(active ? Color(hex: 0xFFE33C64) : Color(hex: 0xFF949599), lineWidth: rpx(2)))
                        }.buttonStyle(.plain)
                    }
                }
                .padding(.top, rpx(10))
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

// MARK: - 洗护进度

struct WashInfoScreen: View {
    @EnvironmentObject var router: Router
    let orderNo: String
    private let t = T("washInfo")
    @State private var status = 0

    private func stepText(_ s: Int) -> String {
        switch s {
        case 0: return t["machinePreparing"]
        case 1: return t["firstRinse"]
        case 2: return t["shampooSpray"]
        case 3: return t["secondRinse"]
        case 4: return t["conditionerSpray"]
        case 5: return t["finalRinse"]
        case 6: return t["blowDrying"]
        case 7: return t["serviceCompleted"]
        default: return ""
        }
    }

    var body: some View {
        AppPage(title: t["title"], onBack: { router.back() }, background: .white, topBarColor: Color(hex: 0xFFEAF1FF)) {
            ZStack {
                verticalGradient([Color(hex: 0xFFDCEBFF), Color.white]).ignoresSafeArea()
                VStack(spacing: 0) {
                    Spacer().frame(height: 30)
                    Text(t["washTip"]).font(.system(size: 17, weight: .bold)).foregroundColor(PrimaryDark)
                    Spacer().frame(height: 20)
                    NetImage("/static/wash/dog.png", contentMode: .fit).frame(width: 180, height: 180)
                    Spacer().frame(height: 24)
                    Text(stepText(status)).font(.system(size: 18, weight: .bold)).foregroundColor(PrimaryDark)
                    if (1...6).contains(status) {
                        Text("......").font(.system(size: 14)).foregroundColor(TextSub).padding(.top, 6)
                    }
                    if status < 7 {
                        NetImage("/static/wash/clock.png", contentMode: .fit).frame(width: 28, height: 28).padding(.top, 14)
                    }
                    Spacer().frame(height: 30)
                    if status >= 7 {
                        PrimaryButton(t["title"], action: { router.push(.washOrder) })
                            .padding(.horizontal, 40)
                    }
                    Spacer()
                }
                .frame(maxWidth: .infinity)
            }
        }
        .task(id: orderNo) {
            var running = true
            while running && !Task.isCancelled {
                if let data = try? await Api.getWashInfo(orderNo) {
                    status = asJO(data)?.int("washStatus") ?? 0
                    if status >= 7 { running = false; break }
                }
                try? await Task.sleep(nanoseconds: 10_000_000_000)
            }
        }
    }
}

// MARK: - 洗护订单

struct WashOrderScreen: View {
    @EnvironmentObject var router: Router
    private let t = T("order")
    @State private var list: [JO] = []
    @State private var statusIndex = -1
    @State private var loading = true
    @State private var page = 1
    @State private var noMore = false
    @State private var balance = 0.0
    @State private var showPay = false
    @State private var currentOrder: JO?
    @State private var payWays: [PayWay] = []
    @State private var cancelOrder: JO?
    @State private var paying = false
    @State private var success = false

    private let statusKeys = ["pending", "paid", "servicing", "completed", "cancelled", "refunded"]

    var body: some View {
        AppPage(title: t["title"], onBack: {
            if router.path.isEmpty { router.toHome() } else { router.back() }
        }) {
            ZStack {
                VStack(spacing: 0) {
                    statusTabs
                    if loading && list.isEmpty {
                        LoadingBox()
                        Spacer()
                    } else if list.isEmpty {
                        EmptyBox(text: t["noMoreData"])
                        Spacer()
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 0) {
                                ForEach(Array(list.enumerated()), id: \.offset) { index, item in
                                    orderCard(item).padding(.bottom, 10)
                                        .onAppear {
                                            if index == list.count - 3 && !loading && !noMore && !list.isEmpty {
                                                loadMore()
                                            }
                                        }
                                }
                                if noMore {
                                    Text(t["noMoreData"]).foregroundColor(TextSub).font(.system(size: 12)).padding(12)
                                }
                            }
                            .padding(12)
                        }
                    }
                }

                LoadingDialog(show: paying, text: t["loading"])

                PaySelectSheet(show: showPay, amount: currentOrder?.money("orderAmount") ?? "0.00", payWays: payWays,
                               onDismiss: { showPay = false }, onConfirm: { way in pay(way) })

                ConfirmDialog(show: success, title: t["paySuccess"], message: t["deviceStarting"], showCancel: false,
                              onConfirm: { success = false; Task { await load(reset: true) } },
                              onDismiss: { success = false })

                ConfirmDialog(show: cancelOrder != nil, title: t["cancelOrderTitle"], message: t["confirmCancel"],
                              onConfirm: confirmCancel, onDismiss: { cancelOrder = nil })
            }
        }
        .task {
            if let data = try? await Api.MyPackage() {
                balance = asJO(data)?.num("balance") ?? 0
            }
        }
        .onChange(of: statusIndex) { _ in
            page = 1
            noMore = false
            Task { await load(reset: true) }
        }
        .task { await load(reset: true) }
    }

    private var statusTabs: some View {
        let labels = [t["all"]] + statusKeys.map { t[$0] }
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 16) {
                ForEach(Array(labels.enumerated()), id: \.offset) { index, label in
                    let active = statusIndex == index - 1
                    Button(action: { statusIndex = index - 1 }) {
                        Text(label)
                            .font(.system(size: 13, weight: active ? .bold : .regular))
                            .foregroundColor(active ? Primary : TextSub)
                    }.buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12).padding(.vertical, 10)
        }
        .background(Color.white)
    }

    private func orderCard(_ item: JO) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                NetImage("/static/wash/order1.png", contentMode: .fit).frame(width: 18, height: 18)
                Text(t["officialStore"]).font(.system(size: 13, weight: .medium)).foregroundColor(TextMain).padding(.leading, 6)
                Spacer()
                Text(item.str("orderStatusDesc"))
                    .font(.system(size: 12))
                    .foregroundColor(item.int("orderStatus") == 0 ? Danger : (item.int("orderStatus") == 2 ? Primary : TextSub))
            }
            .padding(14)

            VStack(alignment: .leading, spacing: 0) {
                Text(item.str("packageName")).font(.system(size: 14, weight: .medium)).foregroundColor(TextMain)
                HStack(spacing: 0) {
                    Text(t["serviceInsuranceSnapshot"]).font(.system(size: 11)).foregroundColor(TextSub)
                    Spacer()
                    Text("￥\(item.money("orderAmount"))").font(.system(size: 15, weight: .bold)).foregroundColor(Danger)
                }.padding(.top, 6)
                HStack(spacing: 0) {
                    Text(item.str("payTime")).font(.system(size: 11)).foregroundColor(TextSub)
                    Spacer()
                    Text(payTypeText(item.str("payType"))).font(.system(size: 11)).foregroundColor(TextSub)
                }.padding(.top, 4)
                Text("\(t["orderNo"])：\(item.str("orderNo"))").font(.system(size: 11)).foregroundColor(TextSub)
                    .padding(.top, 4).padding(.bottom, 12)
            }
            .padding(.horizontal, 14)

            HStack(spacing: 0) {
                Spacer()
                OrderBtn(text: t["contactService"], danger: false) { openCustomerService() }
                if item.int("orderStatus") == 0 {
                    OrderBtn(text: t["continuePay"], danger: false) { continuePay(item) }
                    OrderBtn(text: t["cancelOrder"], danger: true) { cancelOrder = item }
                }
                if item.int("orderStatus") == 2 {
                    OrderBtn(text: t["viewProgress"], danger: false) { router.push(.washInfo(orderNo: item.str("orderNo"))) }
                }
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
        }
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func payTypeText(_ type: String) -> String {
        switch type {
        case "wechat": return t["wechatPay"]
        case "alipay": return t["alipay"]
        case "balance": return t["balancePay"]
        case "washcard": return t["washCard"]
        case "coupon": return "抖音券"
        default: return t["other"]
        }
    }

    private func load(reset: Bool) async {
        if loading && !reset && list.isEmpty { return }
        loading = true
        var params: JO = ["pageNum": page, "pageSize": 10]
        params["orderStatus"] = statusIndex >= 0 ? statusIndex : ""
        do {
            let data = try await Api.getOrder(params)
            let obj = asJO(data)
            let items = obj?.arr("list") ?? []
            if reset { list = [] }
            list.append(contentsOf: items)
            noMore = (obj?.int("totalPage") ?? 0) <= page
        } catch {
            if page > 1 { page -= 1 }
            toast(error.apiMessage)
        }
        loading = false
    }

    private func loadMore() {
        if loading || noMore { return }
        page += 1
        Task { await load(reset: false) }
    }

    private func continuePay(_ item: JO) {
        Task {
            var cards: [JO] = []
            if !item.str("packageId").isEmpty {
                if let data = try? await Api.getCanUseCard(item.str("packageId")) { cards = asJOs(data) }
            }
            buildPayWays(cards, order: item)
            showPay = true
        }
    }

    private func buildPayWays(_ cards: [JO], order: JO) {
        var l: [PayWay] = [
            PayWay("wechat", t["wechatPayName"], "/static/wepay.png", t["wechatSafePay"]),
            PayWay("balance", t["balancePayName"], "/static/balance.png", "\(t["accountBalance"])\(fmt2(balance))")
        ]
        for card in cards {
            l.append(PayWay("washcard", card.str("cardName"), "/static/pay-card.png",
                            "\(t["remainingTimes"])\(card.int("remainingUses"))\(t["timesUnit"])"))
        }
        l.append(PayWay("alipay", t["alipayPayName"], "/static/alipay.png", t["alipaySafePay"]))
        payWays = l
        currentOrder = order
    }

    private func pay(_ way: PayWay) {
        guard let order = currentOrder else { return }
        if way.value == "balance" && balance < order.num("orderAmount") {
            toast(t["balanceInsufficient"])
            return
        }
        showPay = false
        if paying { return }
        Task {
            paying = true
            do {
                let res = try await Api.payOrder(["orderId": order.str("orderId"), "payType": way.value, "platform": "app"])
                paying = false
                if Pay.isThirdParty(way.value) {
                    Pay.request(type: way.value, data: res) { ok in
                        if ok { Task { await load(reset: true) } }
                    }
                } else {
                    success = true
                }
            } catch {
                paying = false
                toast(error.apiMessage)
            }
        }
    }

    private func confirmCancel() {
        guard let order = cancelOrder else { return }
        cancelOrder = nil
        Task {
            do {
                _ = try await Api.delOrder(order.str("orderId"))
                toast(t["cancelSuccess"])
                await load(reset: true)
            } catch {
                toast(error.apiMessage.isEmpty ? "操作失败" : error.apiMessage)
            }
        }
    }
}

struct OrderBtn: View {
    let text: String
    var danger = false
    let onClick: () -> Void

    var body: some View {
        Button(action: onClick) {
            Text(text)
                .font(.system(size: 12))
                .foregroundColor(danger ? TextSub : Primary)
                .padding(.horizontal, 12).padding(.vertical, 5)
                .overlay(Capsule().stroke(danger ? Color(hex: 0xFFDDDDDD) : Primary, lineWidth: 1))
        }.buttonStyle(.plain)
        .padding(.leading, 10)
    }
}