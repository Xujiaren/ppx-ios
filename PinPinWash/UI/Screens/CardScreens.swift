import SwiftUI

private let CardBlue = Color(hex: 0xFF549BFF)
private let CardBlueNav = Color(hex: 0xFF5EA1FF)
private let CardTextBlue = Color(hex: 0xFF5576A6)
private let CardOrange = Color(hex: 0xFFF98130)
private let CardTextOrange = Color(hex: 0xFFB36836)

private struct DashedLineView: View {
    var color: Color = TextSub
    var body: some View {
        GeometryReader { geo in
            Path { p in
                p.move(to: CGPoint(x: 0, y: 0))
                p.addLine(to: CGPoint(x: geo.size.width, y: 0))
            }
            .stroke(color.opacity(0.35), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
        }
        .frame(height: 1)
        .padding(.vertical, rpx(30))
    }
}

private struct CardBox<Right: View, Body: View>: View {
    let type2: Bool
    let name: String
    let right: Right
    let bodyContent: Body

    init(type2: Bool, name: String, @ViewBuilder right: () -> Right, @ViewBuilder body: () -> Body) {
        self.type2 = type2
        self.name = name
        self.right = right()
        self.bodyContent = body()
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                Text(name)
                    .font(.system(size: rpxSp(40), weight: .bold))
                    .foregroundColor(type2 ? CardOrange : CardBlue)
                    .lineLimit(1)
                Spacer(minLength: 0)
                right
            }
            .padding(.horizontal, rpx(32))
            .frame(height: rpx(100))
            .frame(maxWidth: .infinity)
            .background(cssGradient(angle: 136.6, colors: [type2 ? Color(hex: 0xFFFFF5EB) : Color(hex: 0xFFEBF3FF), type2 ? Color(hex: 0xFFFF9B54) : CardBlue]))
            .clipShape(UnevenRoundedRectangle(topLeadingRadius: rpx(24), topTrailingRadius: rpx(24)))

            VStack(alignment: .leading, spacing: 0) {
                bodyContent
            }
            .padding(.horizontal, rpx(32)).padding(.vertical, rpx(24))
            .frame(maxWidth: .infinity, minHeight: rpx(168), alignment: .topLeading)
            .background(
                LinearGradient(
                    stops: [
                        .init(color: .white, location: 0),
                        .init(color: type2 ? Color(hex: 0xFFFFE2BF) : Color(hex: 0xFFBFDAFF), location: type2 ? 0.48 : 0.49),
                        .init(color: type2 ? Color(hex: 0xFFFFE2BF) : Color(hex: 0xFFBFDAFF), location: 0.59),
                        .init(color: .white, location: 1)
                    ],
                    startPoint: UnitPoint(x: 0.14, y: 0.15), endPoint: UnitPoint(x: 0.86, y: 0.85)
                )
            )
            .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: rpx(24), bottomTrailingRadius: rpx(24)))
        }
        .padding(.bottom, rpx(32))
    }
}

private struct CardButton: View {
    let text: String
    let type2: Bool
    let onClick: () -> Void
    var body: some View {
        Button(action: onClick) {
            Text(text)
                .font(.system(size: rpxSp(36), weight: .bold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: rpx(80))
                .background(horizontalGradient([type2 ? Color(hex: 0xFFFFCD8F) : Color(hex: 0xFF8FBEFF), type2 ? Color(hex: 0xFFFF7F0F) : Color(hex: 0xFF0F73FF)]))
                .clipShape(Capsule())
        }.buttonStyle(.plain)
        .padding(.top, rpx(20))
    }
}

private func validPeriodText(_ card: JO, _ t: Section) -> String {
    guard let raw = card["validPeriodType"], !(raw is NSNull) else { return t["unlimited"] }
    let s = asString(raw)
    if s.isEmpty || s == "0" { return t["unlimited"] }
    if s == "1" { return card.str("endFixedDate") }
    return s
}

// MARK: - 我的卡包

struct MyCardScreen: View {
    @EnvironmentObject var router: Router
    private let t = T("myCard")
    @State private var status = 1
    @State private var list: [JO] = []
    @State private var loading = true
    @State private var copyTip = false

    var body: some View {
        ZStack {
            AppPage(title: t["title"], onBack: { router.back() }, background: .white, topBarColor: CardBlue) {
                ZStack(alignment: .bottom) {
                    VStack(spacing: 0) {
                        HStack(spacing: 0) {
                            ForEach(Array([(1, t["redeemed"]), (0, t["unredeemed"])].enumerated()), id: \.offset) { _, pair in
                                let v = pair.0
                                let label = pair.1
                                let on = status == v
                                Text(label)
                                    .font(.system(size: rpxSp(24)))
                                    .foregroundColor(on ? CardBlue : Color(hex: 0xFFF0F6FF))
                                    .padding(.horizontal, rpx(28))
                                    .frame(height: rpx(36))
                                    .background(on ? Color(hex: 0xFFF0F6FF) : Color.clear)
                                    .clipShape(Capsule())
                                    .contentShape(Rectangle())
                                    .onTapGesture { status = v }
                                Spacer(minLength: 0)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(.leading, rpx(100)).padding(.trailing, rpx(100)).padding(.top, rpx(46))
                        .frame(maxWidth: .infinity)
                        .frame(height: rpx(100), alignment: .top)
                        .background(CardBlue.ignoresSafeArea(edges: .top))

                        if loading {
                            Spacer()
                            ProgressView().padding(.bottom, 200)
                            Spacer()
                        } else if list.isEmpty {
                            Text(t["noMoreData"]).foregroundColor(TextSub).font(.system(size: rpxSp(24)))
                                .padding(.top, rpx(32))
                            Spacer()
                        } else {
                            ScrollView {
                                LazyVStack(spacing: 0) {
                                    ForEach(Array(list.enumerated()), id: \.offset) { _, card in
                                        cardItem(card)
                                    }
                                    Text(t["noMoreData"]).foregroundColor(TextSub).font(.system(size: rpxSp(24)))
                                        .frame(maxWidth: .infinity).padding(.top, rpx(120))
                                }
                                .padding(.horizontal, rpx(32)).padding(.top, rpx(32)).padding(.bottom, rpx(300))
                            }
                        }
                    }

                    HStack(spacing: 0) {
                        Button(action: { router.push(.cardBuy(packageId: "")) }) {
                            Text(t["buyNewCard"]).foregroundColor(.white).font(.system(size: rpxSp(36)))
                                .frame(width: rpx(280), height: rpx(80))
                                .background(CardBlue)
                                .clipShape(UnevenRoundedRectangle(topLeadingRadius: rpx(40), bottomLeadingRadius: rpx(40)))
                        }.buttonStyle(.plain)
                        Spacer().frame(width: rpx(20))
                        Button(action: { router.push(.cardRedeem) }) {
                            Text(t["bindNewCard"]).foregroundColor(.white).font(.system(size: rpxSp(36)))
                                .frame(width: rpx(280), height: rpx(80))
                                .background(CardBlue)
                                .clipShape(UnevenRoundedRectangle(bottomTrailingRadius: rpx(40), topTrailingRadius: rpx(40)))
                        }.buttonStyle(.plain)
                    }
                    .padding(.bottom, rpx(94) + safeAreaBottom)
                }
            }

            ConfirmDialog(show: copyTip, title: t["copySuccess"], message: t["goRedeemTip"],
                          onConfirm: { copyTip = false; router.push(.cardRedeem) },
                          onDismiss: { copyTip = false })
        }
        .task(id: status) { await load() }
    }

    private func cardItem(_ card: JO) -> some View {
        let type2 = card.int("cardType") == 2
        let isUse = card.bool("isUse")
        let remain = isUse ? card.int("remainingUses") : (card.int("washTimes") - card.int("useTime"))
        let fg = type2 ? CardTextOrange : CardTextBlue
        return CardBox(type2: type2, name: card.str("cardName")) {
            HStack(alignment: .center, spacing: 0) {
                Text(t["remainingTimes"]).foregroundColor(.white).font(.system(size: rpxSp(36)))
                Text("\(remain)").foregroundColor(.white).font(.system(size: rpxSp(36), weight: .bold))
                Text(t["timesUnit"]).foregroundColor(.white).font(.system(size: rpxSp(36)))
            }
        } body: {
            HStack(alignment: .bottom, spacing: 0) {
                Text(t["availableTimes"]).foregroundColor(fg).font(.system(size: rpxSp(28)))
                Spacer().frame(width: rpx(8))
                Text("\(remain)").foregroundColor(fg).font(.system(size: rpxSp(32), weight: .bold))
                Spacer().frame(width: rpx(8))
                Text(t["timesUnit"]).foregroundColor(fg).font(.system(size: rpxSp(28)))
            }
            DashedLineView(color: fg)
            HStack(spacing: 0) {
                Text("\(t["validPeriod"])\(validPeriodText(card, t))").foregroundColor(fg).font(.system(size: rpxSp(28)))
                Spacer().frame(width: rpx(20))
                Text(t["validDay"]).foregroundColor(fg).font(.system(size: rpxSp(28)))
            }
            if !isUse {
                CardButton(text: t["copyCode"], type2: type2) {
                    UIPasteboard.general.string = card.str("redeemCode")
                    copyTip = true
                }
            }
        }
    }

    private func load() async {
        loading = true
        do {
            let data = try await Api.getMyRedeemCodes(["pageNum": 1, "pageSize": 1000, "isUse": status])
            list = asJO(data)?.arr("list") ?? []
        } catch {
            toast(error.apiMessage)
        }
        loading = false
    }
}

// MARK: - 购买洗宠卡

struct BuyCardScreen: View {
    @EnvironmentObject var router: Router
    let packageId: String
    private let t = T("byCard")
    @State private var list: [JO] = []
    @State private var loading = true
    @State private var showPay = false
    @State private var current: JO?
    @State private var balance = 0.0
    @State private var paying = false
    @State private var success = false

    private var payWays: [PayWay] {
        [
            PayWay("wechat", t["wechatPayName"], "/static/wepay.png", t["wechatSafePay"]),
            PayWay("balance", t["balancePayName"], "/static/balance.png", "\(t["accountBalance"])\(fmt2(balance))"),
            PayWay("alipay", t["alipayPayName"], "/static/alipay.png", t["alipaySafePay"])
        ]
    }

    var body: some View {
        ZStack {
            AppPage(title: t["title"], onBack: { router.back() }, background: .white, topBarColor: CardBlueNav) {
                ZStack {
                    VStack(spacing: 0) {
                        verticalGradient([CardBlueNav, CardBlueNav.opacity(0)]).frame(height: rpx(880)).frame(maxWidth: .infinity)
                        Spacer()
                    }

                    if loading {
                        LoadingBox()
                    } else if list.isEmpty {
                        Text(t["noMoreData"]).foregroundColor(TextSub).font(.system(size: rpxSp(24))).padding(.top, rpx(32))
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 0) {
                                ForEach(Array(list.enumerated()), id: \.offset) { _, card in
                                    buyCardItem(card)
                                }
                                Text(t["noMoreData"]).foregroundColor(TextSub).font(.system(size: rpxSp(24)))
                                    .frame(maxWidth: .infinity).padding(.top, rpx(120))
                            }
                            .padding(rpx(32))
                        }
                    }
                }
            }

            LoadingDialog(show: paying, text: t["loading"])
            PaySelectSheet(show: showPay, amount: current?.money("cardAmount") ?? "0.00", payWays: payWays,
                           onDismiss: { showPay = false }, onConfirm: { pay($0) })
            ConfirmDialog(show: success, title: t["paySuccess"], message: t["paySuccess"], showCancel: false,
                          onConfirm: { success = false }, onDismiss: { success = false })
        }
        .task { await loadAll() }
    }

    private func buyCardItem(_ card: JO) -> some View {
        let type2 = card.int("cardType") == 2
        let fg = type2 ? CardTextOrange : CardTextBlue
        return CardBox(type2: type2, name: card.str("cardName")) {
            HStack(alignment: .bottom, spacing: 0) {
                Text("￥").foregroundColor(.white).font(.system(size: rpxSp(24), weight: .bold)).padding(.bottom, rpx(6))
                Text(card.money("cardAmount")).foregroundColor(.white).font(.system(size: rpxSp(48), weight: .bold))
            }
        } body: {
            Text(card.str("purchaseTip")).foregroundColor(fg).font(.system(size: rpxSp(28)))
            DashedLineView(color: fg)
            HStack(spacing: 0) {
                Text("\(t["deadlineLabel"])\(card.str("endPurchaseDate"))").foregroundColor(fg).font(.system(size: rpxSp(28)))
                Spacer().frame(width: rpx(20))
                Text(t["validDay"]).foregroundColor(fg).font(.system(size: rpxSp(28)))
            }
            CardButton(text: t["buyNow"], type2: type2) {
                current = card
                showPay = true
            }
        }
    }

    private func loadAll() async {
        async let balanceTask: Void = {
            if let data = try? await Api.MyPackage() { balance = asJO(data)?.num("balance") ?? 0 }
        }()
        await load()
        await balanceTask
    }

    private func load() async {
        loading = true
        do {
            let data = try await Api.getAllCard(["pageNum": 1, "pageSize": 50])
            list = asJO(data)?.arr("list") ?? []
        } catch { toast(error.apiMessage) }
        loading = false
    }

    private func pay(_ way: PayWay) {
        guard let card = current else { return }
        if paying { return }
        if way.value == "balance" && balance < card.num("cardAmount") {
            toast(t["balanceInsufficient"]); return
        }
        showPay = false
        Task {
            paying = true
            do {
                let data = try await Api.getMyCard(["pageNum": 1, "pageSize": 1000])
                let pending = asJO(data)?.arr("list").first { $0.int("orderStatus") == 0 && $0.str("cardId") == card.str("cardId") }
                let res: Any?
                if let pending = pending {
                    res = try await Api.continueByCard(["orderId": pending.str("id"), "payType": way.value, "platform": "app"])
                } else {
                    res = try await Api.byCard(["cardId": card.str("cardId"), "quantity": 1, "doPayParam": ["payType": way.value, "platform": "app"]])
                }
                paying = false
                if Pay.isThirdParty(way.value) {
                    Pay.request(type: way.value, data: res) { ok in if ok { Task { await load() } } }
                } else {
                    success = true
                    await load()
                }
            } catch {
                paying = false
                toast(error.apiMessage)
            }
        }
    }
}

// MARK: - 卡密兑换

struct BindCardScreen: View {
    @EnvironmentObject var router: Router
    private let t = T("bindCard")
    @State private var code = ""
    @State private var submitting = false

    var body: some View {
        AppPage(title: t["title"], onBack: { router.back() }, background: .white) {
            ZStack {
                VStack(spacing: 0) {
                    verticalGradient([Primary, Color.clear]).frame(height: rpx(880)).frame(maxWidth: .infinity)
                    Spacer()
                }

                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        // 示例卡
                        HStack(spacing: 0) {
                            VStack(alignment: .leading, spacing: 0) {
                                Text(t["cardGuideTitle"])
                                    .font(.system(size: rpxSp(28), weight: .bold)).foregroundColor(.white)
                                    .padding(.horizontal, rpx(14)).frame(height: rpx(44))
                                    .background(CardOrange).clipShape(Capsule())
                                    .padding(.top, rpx(10))
                                Text("\(t["cardNoLabel"])88888888888").font(.system(size: rpxSp(24))).foregroundColor(Color(hex: 0xFF303133)).padding(.top, rpx(26))
                                Text("\(t["cardPwdLabel"])88888").font(.system(size: rpxSp(24))).foregroundColor(Color(hex: 0xFF303133)).padding(.top, rpx(20))
                            }
                            Spacer()
                            NetImage("/subPages/static/card_vip.png", contentMode: .fit).frame(width: rpx(186), height: rpx(176))
                        }
                        .padding(rpx(32))
                        .frame(maxWidth: .infinity)
                        .frame(height: rpx(244))
                        .background(cssGradient(angle: 18.8, colors: [Color(hex: 0xFFFFE3D1), .white, Color(hex: 0xFFFFE3D1)]))
                        .clipShape(RoundedRectangle(cornerRadius: rpx(24)))

                        BindHeadTitle(title: t["bindCardTitle"], topMargin: rpx(120))

                        ZStack(alignment: .leading) {
                            if code.isEmpty {
                                Text(t["redeemPlaceholder"]).font(.system(size: rpxSp(24))).foregroundColor(Color(hex: 0xFF949599))
                            }
                            TextField("", text: $code)
                                .font(.system(size: rpxSp(24)))
                                .foregroundColor(Color(hex: 0xFF303133))
                        }
                        .padding(10)
                        .frame(height: rpx(96))
                        .frame(maxWidth: .infinity)
                        .background(Color(hex: 0xFFF7F7F7))
                        .clipShape(RoundedRectangle(cornerRadius: rpx(24)))
                        .overlay(RoundedRectangle(cornerRadius: rpx(24)).stroke(Color(hex: 0xFF949599), lineWidth: rpx(2)))
                        .padding(.top, rpx(14))

                        HStack(spacing: 0) {
                            Spacer()
                            Button(action: submit) {
                                Text(t["bindBtn"]).font(.system(size: rpxSp(36))).foregroundColor(.white)
                                    .frame(width: rpx(400), height: rpx(80))
                                    .background((submitting ? CardBlue.opacity(0.6) : CardBlue))
                                    .clipShape(Capsule())
                            }.buttonStyle(.plain)
                            .disabled(submitting)
                            Spacer()
                        }.padding(.top, rpx(100))

                        BindHeadTitle(title: t["useProcessTitle"], topMargin: rpx(120))

                        HStack(alignment: .top, spacing: 0) {
                            ForEach(Array([("/subPages/static/card-use1.png", t["step1"]),
                                           ("/subPages/static/card-use2.png", t["step2"]),
                                           ("/subPages/static/card-use3.png", t["step3"])].enumerated()), id: \.offset) { index, item in
                                VStack(spacing: 0) {
                                    NetImage(item.0, contentMode: .fit)
                                        .frame(width: rpx(84), height: rpx(84))
                                        .background(CardBlue).clipShape(Circle())
                                    Text(item.1).font(.system(size: rpxSp(24))).foregroundColor(Color(hex: 0xFF303133)).padding(.top, rpx(8))
                                }
                                Spacer(minLength: 0)
                                if index < 2 {
                                    NetImage("/subPages/static/use-r.png", contentMode: .fit)
                                        .frame(width: rpx(42), height: rpx(42)).padding(.top, rpx(21))
                                    Spacer(minLength: 0)
                                }
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, rpx(60)).padding(.vertical, rpx(40))
                        .frame(maxWidth: .infinity)
                        .frame(height: rpx(212), alignment: .top)
                        .background(Color(hex: 0xFFF7F7F7))
                        .clipShape(RoundedRectangle(cornerRadius: rpx(24)))
                        .padding(.top, rpx(14))

                        Spacer().frame(height: rpx(60))
                    }
                    .padding(.horizontal, rpx(32)).padding(.vertical, rpx(60))
                }
            }
        }
    }

    private func submit() {
        if code.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            toast(t["redeemRequired"]); return
        }
        if submitting { return }
        Task {
            submitting = true
            do {
                _ = try await Api.redemCard(code)
                submitting = false
                toast(t["redeemSuccess"])
                try? await Task.sleep(nanoseconds: 2_000_000_000)
                router.back()
            } catch {
                submitting = false
                toast(error.apiMessage)
            }
        }
    }
}

private struct BindHeadTitle: View {
    let title: String
    let topMargin: CGFloat
    var body: some View {
        HStack(spacing: 0) {
            RoundedRectangle(cornerRadius: rpx(4)).fill(Color(hex: 0xFF247FFF)).frame(width: rpx(8), height: rpx(32))
            Text(title).font(.system(size: rpxSp(32), weight: .bold)).foregroundColor(Color(hex: 0xFF303133)).padding(.leading, rpx(10))
        }
        .padding(.top, topMargin)
    }
}