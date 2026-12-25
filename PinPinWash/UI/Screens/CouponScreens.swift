import SwiftUI

private let CouponBg = Color(hex: 0xFFFFF9EF)
private let CouponGreyStart = Color(hex: 0xFFC3C8D4)
private let CouponGreyEnd = Color(hex: 0xFFAAB1C2)
private let CouponTitleText = Color(hex: 0xFF303133)
private let CouponSubText = Color(hex: 0xFF828AAB)
private let CouponTimeText = Color(hex: 0xFFB0B6C9)

private func fenToYuan(_ fen: Double) -> String {
    if fen.truncatingRemainder(dividingBy: 100.0) == 0 { return String(Int(fen) / 100) }
    return String(format: "%.2f", fen / 100.0)
}

// MARK: - 优惠券（抖音团购券）

struct CouponListScreen: View {
    @EnvironmentObject var router: Router
    var select: Bool = false
    private let t = T("coupon")
    @State private var list: [JO] = []
    @State private var status = 1
    @State private var loading = true
    @State private var showBind = false
    @State private var bindCode = ""
    @State private var unbinding: JO?
    @State private var submitting = false

    private func statusKey() -> String {
        switch status {
        case 1: return "available"
        case 2: return "used"
        default: return "invalid"
        }
    }

    var body: some View {
        ZStack {
            AppPage(title: t["title"], onBack: { router.back() }, background: CouponBg, topBarColor: Primary) {
                ZStack(alignment: .top) {
                    verticalGradient([Color(hex: 0x5EA1FF, alpha: 0.26), Color(hex: 0x5EA1FF, alpha: 0)])
                        .frame(height: rpx(360))
                        .frame(maxWidth: .infinity, alignment: .top)

                    VStack(spacing: 0) {
                        // 双壳胶囊 Tab
                        HStack(spacing: 0) {
                            ForEach(Array([(1, t["tabUsable"]), (2, t["tabUsed"]), (3, t["tabExpired"])].enumerated()), id: \.offset) { _, pair in
                                let value = pair.0
                                let label = pair.1
                                let active = status == value
                                Text(label)
                                    .font(.system(size: rpxSp(26), weight: active ? .bold : .regular))
                                    .foregroundColor(active ? .white : CouponSubText)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: rpx(72))
                                    .background(active ? AnyView(horizontalGradient([Primary, PrimaryDeep])) : AnyView(Color.clear))
                                    .clipShape(Capsule())
                                    .contentShape(Rectangle())
                                    .onTapGesture { if status != value { status = value } }
                            }
                        }
                        .padding(rpx(8))
                        .background(Color.white.opacity(0.8))
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(Color(hex: 0x5EA1FF, alpha: 0.14), lineWidth: rpx(2)))
                        .padding(.top, rpx(32))

                        if loading {
                            LoadingBox()
                            Spacer()
                        } else if list.isEmpty {
                            EmptyCouponView(status: status, t: t)
                            Spacer()
                        } else {
                            ScrollView {
                                LazyVStack(spacing: 0) {
                                    ForEach(Array(list.enumerated()), id: \.offset) { _, item in
                                        CouponCardView(
                                            item: item,
                                            enabled: status == 1,
                                            stampText: status == 2 ? t["tabUsed"] : t["tabExpired"],
                                            t: t,
                                            onUse: { useCoupon(item) },
                                            onUnbind: { unbinding = item }
                                        )
                                    }
                                }
                                .padding(.top, rpx(36))
                                .padding(.bottom, rpx(160) + safeAreaBottom)
                            }
                        }
                    }
                    .padding(.horizontal, rpx(32))

                    // 右下悬浮绑定按钮
                    HStack(spacing: 0) {
                        Spacer()
                        Button(action: { bindCode = ""; showBind = true }) {
                            HStack(spacing: 0) {
                                ZStack {
                                    Circle().fill(Color.white.opacity(0.22)).frame(width: rpx(76), height: rpx(76))
                                    Text("＋").font(.system(size: rpxSp(44), weight: .semibold)).foregroundColor(.white)
                                }
                                Text(t["fabBind"]).font(.system(size: rpxSp(26), weight: .bold)).foregroundColor(.white)
                                    .padding(.leading, rpx(14))
                            }
                            .padding(.leading, rpx(10)).padding(.trailing, rpx(24))
                            .frame(height: rpx(96))
                            .background(horizontalGradient([Primary, PrimaryDeep]))
                            .clipShape(Capsule())
                        }.buttonStyle(.plain)
                        .padding(.trailing, rpx(32))
                    }
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .padding(.bottom, rpx(60) + safeAreaBottom)
                }

                // 绑定弹窗
                if showBind {
                    ZStack {
                        Color.black.opacity(0.4).ignoresSafeArea().onTapGesture { showBind = false }
                        VStack(spacing: 0) {
                            Text(t["bindTitle"]).font(.system(size: rpxSp(34), weight: .bold)).foregroundColor(CouponTitleText)
                                .frame(maxWidth: .infinity)
                            Text(t["bindSub"]).font(.system(size: rpxSp(22))).foregroundColor(CouponSubText)
                                .multilineTextAlignment(.center).lineSpacing(rpx(11))
                                .frame(maxWidth: .infinity).padding(.top, rpx(12))
                            AppTextField(text: $bindCode, placeholder: t["bindPlaceholder"], height: rpx(96), fontSize: 14)
                                .padding(.top, rpx(40))
                            HStack(spacing: rpx(24)) {
                                Button(action: { showBind = false }) {
                                    Text(t["bindCancel"]).font(.system(size: rpxSp(28))).foregroundColor(CouponSubText)
                                        .frame(maxWidth: .infinity).frame(height: rpx(84))
                                        .background(Color(hex: 0xFFF2F4F8)).clipShape(Capsule())
                                }.buttonStyle(.plain)
                                PrimaryButton(t["bindBtn"], height: rpx(84), fontSize: 14, loading: submitting) { submitBind() }
                                    .frame(width: rpx(370))
                            }.padding(.top, rpx(48))
                        }
                        .padding(.leading, rpx(40)).padding(.trailing, rpx(40))
                        .padding(.top, rpx(48)).padding(.bottom, rpx(40))
                        .frame(width: rpx(600))
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: rpx(32)))
                    }
                    .zIndex(950)
                }

                ConfirmDialog(show: unbinding != nil, title: t["unbindTitle"], message: t["unbindConfirm"],
                              confirmText: t["unbind"],
                              onConfirm: {
                                  guard let item = unbinding else { return }
                                  unbinding = nil
                                  doUnbind(item)
                              },
                              onDismiss: { unbinding = nil })
            }
        }
        .task(id: status) { await fetch() }
    }

    private func useCoupon(_ item: JO) {
        if select {
            Store.selectedDouyinCoupon = joToJsonString(item)
            router.back()
            // 通知洗护页（对应 Android 的 ON_RESUME 回来自动核销抖音券）
            NotificationCenter.default.post(name: AppEvents.douyinCouponSelected, object: nil)
            return
        }
        toast(t["useHint"])
        Task {
            try? await Task.sleep(nanoseconds: 1_400_000_000)
            router.toHome()
        }
    }

    private func doUnbind(_ item: JO) {
        Task {
            submitting = true
            do {
                _ = try await Api.unbindDouyinCoupon(item.str("id"))
                submitting = false
                toast(t["unbindOk"])
                await fetch()
            } catch {
                submitting = false
                toast(error.apiMessage)
            }
        }
    }

    private func submitBind() {
        let code = bindCode.replacingOccurrences(of: "\\s+", with: "", options: .regularExpression)
        if code.isEmpty { toast(t["bindCodeEmpty"]); return }
        Task {
            submitting = true
            do {
                _ = try await Api.bindDouyinCoupon(["couponPlatform": "douyin", "code": code])
                submitting = false
                showBind = false
                bindCode = ""
                toast(t["bindOk"])
                if status == 1 { await fetch() } else { status = 1 }
            } catch {
                submitting = false
                toast(error.apiMessage)
            }
        }
    }

    private func fetch() async {
        loading = true
        do {
            let data = try await Api.getDouyinBindings(["couponStatus": statusKey()])
            var items: [JO] = []
            if let arr = data as? [Any] {
                items = arr.compactMap { $0 as? JO }
            } else if let obj = data as? JO, let l = obj["list"] as? [Any] {
                items = l.compactMap { $0 as? JO }
            }
            list = items
            loading = false
        } catch {
            loading = false
            list = []
            toast(error.apiMessage)
        }
    }
}

private func joToJsonString(_ obj: JO) -> String {
    if let data = try? JSONSerialization.data(withJSONObject: obj), let s = String(data: data, encoding: .utf8) {
        return s
    }
    return ""
}

private struct CouponCardView: View {
    let item: JO
    let enabled: Bool
    let stampText: String
    let t: Section
    let onUse: () -> Void
    let onUnbind: () -> Void

    var body: some View {
        ZStack(alignment: .topLeading) {
            HStack(spacing: 0) {
                // 左侧金额 / 次数
                VStack(spacing: 0) {
                    if item.num("grouponType") == 2 {
                        HStack(alignment: .bottom, spacing: 0) {
                            Text("¥").font(.system(size: rpxSp(28), weight: .semibold)).foregroundColor(.white)
                            Text(fenToYuan(item.num("marketPrice")))
                                .font(.system(size: rpxSp(64), weight: .bold)).foregroundColor(.white)
                                .lineLimit(1).minimumScaleFactor(0.5)
                        }
                        Text(t["cashCoupon"]).font(.system(size: rpxSp(20))).foregroundColor(.white.opacity(0.85))
                            .padding(.top, rpx(14))
                    } else {
                        Text(item.str("remainingUses").isEmpty ? "次" : item.str("remainingUses"))
                            .font(.system(size: rpxSp(44), weight: .bold)).foregroundColor(.white)
                        Text(t["timesCard"]).font(.system(size: rpxSp(20))).foregroundColor(.white.opacity(0.85))
                            .padding(.top, rpx(14))
                    }
                }
                .frame(width: rpx(200))
                .frame(maxHeight: .infinity)
                .background(horizontalGradient(enabled ? [Primary, PrimaryDeep] : [CouponGreyStart, CouponGreyEnd]))
                .padding(.vertical, rpx(44))

                // 虚线分隔
                DashedDivider(color: Color(hex: 0x828AAB, alpha: 0.35), width: rpx(2))
                    .padding(.vertical, rpx(28))

                // 右侧信息
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 0) {
                        if enabled {
                            Text(t["douyinTag"])
                                .font(.system(size: rpxSp(18), weight: .bold)).foregroundColor(Color(hex: 0xFFFF6A3D))
                                .padding(.horizontal, rpx(14)).padding(.vertical, rpx(4))
                                .background(Color(hex: 0xFFFFF0E6)).clipShape(Capsule())
                                .padding(.trailing, rpx(12))
                        }
                        Text(item.str("skuTitle").isEmpty ? t["grouponScope"] : item.str("skuTitle"))
                            .font(.system(size: rpxSp(30), weight: .bold)).foregroundColor(CouponTitleText)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                    }
                    .padding(.trailing, rpx(130))
                    Text(item.str("couponPlatform") == "douyin" ? t["douyinScope"] : t["grouponScope"])
                        .font(.system(size: rpxSp(22))).foregroundColor(CouponSubText).padding(.top, rpx(10))
                    let expire = item.str("expireTime")
                    if !expire.isEmpty {
                        Text("\(t["validUntil"]) \(String(expire.prefix(10)))")
                            .font(.system(size: rpxSp(20))).foregroundColor(CouponTimeText).padding(.top, rpx(8))
                    }
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, rpx(28)).padding(.trailing, rpx(30))
                .padding(.top, rpx(34)).padding(.bottom, rpx(70))
            }
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: rpx(32)))
            .shadow(color: Color.black.opacity(0.06), radius: 8, x: 0, y: 4)

            // 票券缺口
            Circle().fill(CouponBg).frame(width: rpx(24), height: rpx(24))
                .offset(x: rpx(200) - rpx(12), y: -rpx(12))
            Circle().fill(CouponBg).frame(width: rpx(24), height: rpx(24))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                .offset(x: rpx(200) - rpx(12), y: rpx(12))

            if enabled {
                // 右上角解绑
                Text(t["unbind"])
                    .font(.system(size: rpxSp(22))).foregroundColor(CouponSubText)
                    .frame(height: rpx(56))
                    .padding(.horizontal, rpx(18))
                    .background(Color(hex: 0xFFF2F4F8)).clipShape(Capsule())
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.top, rpx(30)).padding(.trailing, rpx(30))
                    .contentShape(Rectangle())
                    .onTapGesture { onUnbind() }

                // 右下角立即使用
                Button(action: onUse) {
                    HStack(spacing: 0) {
                        Text(t["useNow"]).font(.system(size: rpxSp(24), weight: .semibold)).foregroundColor(.white)
                        ZStack {
                            Circle().fill(Color.white.opacity(0.22)).frame(width: rpx(44), height: rpx(44))
                            Text("→").font(.system(size: rpxSp(24))).foregroundColor(.white)
                        }.padding(.leading, rpx(14))
                    }
                    .padding(.leading, rpx(28)).padding(.trailing, rpx(12))
                    .frame(height: rpx(64))
                    .background(horizontalGradient([Primary, PrimaryDeep]))
                    .clipShape(Capsule())
                }.buttonStyle(.plain)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                .padding(.trailing, rpx(30)).padding(.bottom, rpx(26))
            } else {
                // 印章
                Text(stampText)
                    .font(.system(size: rpxSp(24), weight: .bold)).foregroundColor(Color(hex: 0xFFB8BCC9))
                    .padding(.horizontal, rpx(18)).padding(.vertical, rpx(6))
                    .background(Color.white.opacity(0.6))
                    .overlay(RoundedRectangle(cornerRadius: rpx(12)).stroke(Color(hex: 0xFFB8BCC9), lineWidth: rpx(3)))
                    .clipShape(RoundedRectangle(cornerRadius: rpx(12)))
                    .rotationEffect(.degrees(-14))
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.top, rpx(32)).padding(.trailing, rpx(36))
            }
        }
        .padding(.bottom, rpx(28))
    }
}

private struct EmptyCouponView: View {
    let status: Int
    let t: Section
    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                RoundedRectangle(cornerRadius: rpx(48)).fill(Color.white.opacity(0.8))
                RoundedRectangle(cornerRadius: rpx(48)).strokeBorder(Color(hex: 0x5EA1FF, alpha: 0.45),
                                                                   style: StrokeStyle(lineWidth: rpx(3), dash: [rpx(12), rpx(8)]))
                Text("券").font(.system(size: rpxSp(64), weight: .bold)).foregroundColor(Primary.opacity(0.75))
            }
            .frame(width: rpx(160), height: rpx(160))
            Text(t["emptyTip"]).font(.system(size: rpxSp(30), weight: .semibold)).foregroundColor(CouponTitleText)
                .padding(.top, rpx(36))
            Text(status == 1 ? t["bindSub"] : t["emptySubTip"])
                .font(.system(size: rpxSp(24))).foregroundColor(CouponSubText)
                .multilineTextAlignment(.center).padding(.top, rpx(12))
        }
        .frame(maxWidth: .infinity)
        .padding(.top, rpx(180))
        .padding(.horizontal, rpx(40))
    }
}

/// 竖向虚线
struct DashedDivider: View {
    var color: Color = Color(hex: 0x828AAB, alpha: 0.35)
    var width: CGFloat = rpx(2)
    var body: some View {
        GeometryReader { geo in
            Path { p in
                p.move(to: CGPoint(x: width / 2, y: 0))
                p.addLine(to: CGPoint(x: width / 2, y: geo.size.height))
            }
            .stroke(color, style: StrokeStyle(lineWidth: width, lineCap: .round, dash: [6, 8]))
        }
        .frame(width: width)
    }
}