import SwiftUI

private func stripHtml(_ html: String) -> String {
    if html.isEmpty { return "" }
    let withoutTags = html.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
    let text = withoutTags
        .replacingOccurrences(of: "&nbsp;", with: " ")
        .replacingOccurrences(of: "&amp;", with: "&")
        .replacingOccurrences(of: "&lt;", with: "<")
        .replacingOccurrences(of: "&gt;", with: ">")
        .replacingOccurrences(of: "&quot;", with: "\"")
        .replacingOccurrences(of: "&#39;", with: "'")
    return text.trimmingCharacters(in: .whitespacesAndNewlines)
}

// MARK: - 商品详情

struct GoodsInfoScreen: View {
    @EnvironmentObject var router: Router
    let id: String
    private let t = T("goodInfo")
    @State private var product: JO?
    @State private var loading = true
    @State private var skus: [JO] = []
    @State private var selected: JO?
    @State private var buyNum = 1
    @State private var showSku = false
    @State private var skuMode = "cart"
    @State private var review: JO?
    @State private var showThirdTip = false
    @State private var previewImages: [String] = []
    @State private var previewIndex = 0
    @StateObject private var reviewActions = ReviewActionsState()
    @State private var submitting = false
    @State private var imagePage = 0

    private var images: [String] {
        guard let p = product else { return [] }
        return [p.str("mainImage")] + p.strArr("images")
    }

    var body: some View {
        ZStack {
            AppPage(title: t["title"], onBack: { router.back() }, background: PageBg) {
                ZStack {
                    if loading {
                        LoadingBox()
                    } else {
                        VStack(spacing: 0) {
                            ScrollView {
                                VStack(spacing: 0) {
                                    // 轮播
                                    TabView(selection: $imagePage) {
                                        ForEach(Array(images.enumerated()), id: \.offset) { index, img in
                                            NetImage(img)
                                                .frame(width: screenW, height: 330)
                                                .clipped()
                                                .tag(index)
                                        }
                                    }
                                    .tabViewStyle(.page(indexDisplayMode: .never))
                                    .frame(width: screenW, height: 330)

                                    // 价格与名称
                                    VStack(alignment: .leading, spacing: 0) {
                                        HStack(alignment: .bottom, spacing: 0) {
                                            PriceText(amount: selected?.money("salePrice") ?? "0", symbolSize: 13, amountSize: 24)
                                            Text("￥\(selected?.money("marketPrice") ?? "")")
                                                .font(.system(size: 11)).foregroundColor(TextSub).strikethrough()
                                                .padding(.leading, 8).padding(.bottom, 3)
                                        }
                                        Text(product?.str("productName") ?? "")
                                            .font(.system(size: 16, weight: .bold)).foregroundColor(TextMain).padding(.top, 8)
                                        HStack(spacing: 12) {
                                            Text("\(t["salesLabel"]) \(product?.int("sales") ?? 0)").font(.system(size: 11)).foregroundColor(TextSub)
                                            Text(product?.str("shopName") ?? "").font(.system(size: 11)).foregroundColor(TextSub)
                                        }.padding(.top, 6)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(14)
                                    .background(Color.white)

                                    // 规格入口
                                    Button(action: { skuMode = "cart"; showSku = true }) {
                                        HStack(spacing: 0) {
                                            Text(t["specSelect"]).font(.system(size: 13)).foregroundColor(TextSub)
                                            Text("\(specText(selected?.obj("specValues")))  ×\(buyNum)")
                                                .font(.system(size: 13)).foregroundColor(TextMain).padding(.leading, 12)
                                            Spacer()
                                            Text("›").foregroundColor(TextSub)
                                        }
                                        .padding(14)
                                        .background(Color.white)
                                    }.buttonStyle(.plain)
                                    .padding(.top, 8)

                                    // 商品详情
                                    VStack(alignment: .leading, spacing: 0) {
                                        UniSectionTitle(title: t["productDetail"])
                                        Text(stripHtml(product?.str("detail") ?? ""))
                                            .font(.system(size: 12)).foregroundColor(TextSub).lineSpacing(4)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(14).background(Color.white).padding(.top, 8)

                                    // 评价区
                                    GoodsReviewSection(data: review, myId: Store.user()?.long("memberId") ?? 0, actions: reviewActions) { list, index in
                                        previewImages = list
                                        previewIndex = index
                                    }
                                    Spacer().frame(height: 10)
                                }
                            }

                            // 底部操作栏
                            HStack(spacing: 0) {
                                Button(action: { router.push(.customer(merchantId: product?.str("merchantId") ?? "")) }) {
                                    VStack(spacing: 0) {
                                        Text("💬").font(.system(size: 16))
                                        Text(t["service"]).font(.system(size: 9)).foregroundColor(TextSub)
                                    }
                                }.buttonStyle(.plain)

                                Button(action: { router.push(.cart) }) {
                                    VStack(spacing: 0) {
                                        Text("🛒").font(.system(size: 16))
                                        Text(t["cart"]).font(.system(size: 9)).foregroundColor(TextSub)
                                    }
                                }.buttonStyle(.plain)
                                .padding(.leading, 16)

                                Spacer()

                                Button(action: { skuMode = "cart"; showSku = true }) {
                                    Text(t["addToCart"]).font(.system(size: rpxSp(28), weight: .medium))
                                        .foregroundColor(Color(hex: 0xFF5EA1FF))
                                        .padding(.horizontal, rpx(38)).frame(height: rpx(70))
                                        .background(Color(hex: 0x1A5EA1FF))
                                        .overlay(Capsule().stroke(Color(hex: 0xFF5EA1FF), lineWidth: rpx(1)))
                                        .clipShape(Capsule())
                                }.buttonStyle(.plain)

                                Button(action: { skuMode = "buy"; showSku = true }) {
                                    Text(t["buyNow"]).font(.system(size: rpxSp(28), weight: .medium)).foregroundColor(.white)
                                        .padding(.horizontal, rpx(38)).frame(height: rpx(70))
                                        .background(horizontalGradient([Color(hex: 0xFF5EA1FF), Color(hex: 0xFF4A90E2)]))
                                        .clipShape(Capsule())
                                }.buttonStyle(.plain)
                                .padding(.leading, rpx(20))
                            }
                            .padding(.horizontal, rpx(32)).padding(.vertical, rpx(32))
                            .background(Color.white.ignoresSafeArea(edges: .bottom))
                            .overlay(Rectangle().fill(DividerColor).frame(height: 0.5), alignment: .top)
                        }
                    }

                    ConfirmDialog(show: showThirdTip, title: "收货地址", message: "是否去添加收货地址",
                                  onConfirm: { showThirdTip = false; router.push(.addressList(type: "0", orderId: "")) },
                                  onDismiss: { showThirdTip = false })

                    SkuSelectSheet(
                        show: showSku, skus: skus, selected: selected, buyNum: buyNum,
                        submitting: submitting,
                        confirmText: skuMode == "cart" ? t["addToCart"] : t["buyNow"],
                        fallbackImage: product?.str("mainImage") ?? "",
                        onDismiss: { showSku = false },
                        onSelect: { sku in
                            selected = sku
                            if buyNum > sku.int("stock") { buyNum = max(1, sku.int("stock")) }
                        },
                        onMinus: { if buyNum > 1 { buyNum -= 1 } },
                        onPlus: {
                            let stock = selected?.int("stock") ?? 0
                            if buyNum < stock { buyNum += 1 } else { toast(t["stockLimitTip"]) }
                        },
                        onConfirm: confirmSku
                    )

                    ReviewReplyOverlay(actions: reviewActions, onReload: {
                        Task {
                            if let data = try? await Api.getGoodsProduct(id) { review = asJO(data) }
                        }
                    })

                    if !previewImages.isEmpty {
                        ImagePreviewOverlay(images: previewImages, initialIndex: previewIndex) {
                            previewImages = []
                        }
                        .zIndex(970)
                    }
                }
            }
        }
        .task(id: id) { await load() }
    }

    private func load() async {
        loading = true
        async let infoReq = try? await Api.getGoodInfo(id)
        async let reviewReq = try? await Api.getGoodsProduct(id)
        let infoData = await infoReq
        let reviewData = await reviewReq
        if let data = infoData {
            let obj = asJO(data)
            product = obj
            skus = obj?.arr("skus") ?? []
            selected = skus.first
        }
        review = asJO(reviewData)
        loading = false
    }

    private func confirmSku() {
        guard let sku = selected else { return }
        let skuId = sku.str("id")
        if submitting { return }
        Task {
            submitting = true
            if skuMode == "cart" {
                do {
                    _ = try await Api.addCart(["skuId": skuId, "quantity": buyNum])
                    showSku = false
                    toast(t["addedToCart"])
                    router.push(.cart)
                } catch { toast(error.apiMessage) }
            } else {
                do {
                    let data = try await Api.getMyAddress()
                    guard let addr = asJOs(data).first else {
                        showSku = false
                        showThirdTip = true
                        submitting = false
                        return
                    }
                    let res = try await Api.addOrderSubmit(["skuId": skuId, "quantity": buyNum, "addressId": addr.long("id")])
                    let orderNo = asJO(res)?.arr("orders").first?.str("orderId") ?? ""
                    showSku = false
                    if !orderNo.isEmpty { router.push(.goodsOrderInfo(orderNo: orderNo)) }
                } catch { toast(error.apiMessage) }
            }
            submitting = false
        }
    }
}

// MARK: - 商品订单列表

struct GoodsOrderScreen: View {
    @EnvironmentObject var router: Router
    var status: String = "0"
    @State private var current = 0
    @State private var page = 1
    @State private var keyword = ""
    @State private var loading = true
    @State private var noMore = false
    @State private var list: [JO] = []
    @State private var cancelTarget: JO?
    @State private var confirmTarget: JO?
    @State private var deleteTarget: JO?
    @State private var invoiceTip: (String, String, String)?
    @State private var actionBusy = false

    private let statusOptions: [(Int, String)] = [
        (0, "全部"), (10, "待付款"), (20, "待发货"), (30, "待收货"), (40, "已完成"), (50, "已关闭"), (60, "售后中")
    ]

    var body: some View {
        ZStack {
            AppPage(title: "我的订单", onBack: { router.back() }) {
                VStack(spacing: 0) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(Array(statusOptions.enumerated()), id: \.offset) { _, pair in
                                let value = pair.0
                                let label = pair.1
                                Text(label)
                                    .font(.system(size: 12))
                                    .foregroundColor(current == value ? .white : TextSub)
                                    .padding(.horizontal, 14).padding(.vertical, 6)
                                    .background(current == value ? Primary : Color(hex: 0xFFF5F6FA))
                                    .clipShape(Capsule())
                                    .onTapGesture { current = value }
                            }
                        }.padding(.horizontal, 12)
                    }
                    .padding(.vertical, 10).background(Color.white)

                    HStack(spacing: 0) {
                        AppTextField(text: $keyword, placeholder: "搜索订单号", height: 38, fontSize: 12)
                        Button(action: { Task { await fetch(reset: true) } }) {
                            Text("搜索").font(.system(size: 12)).foregroundColor(Primary).padding(.leading, 12)
                        }.buttonStyle(.plain)
                    }
                    .padding(.horizontal, 12).padding(.vertical, 8).background(Color.white)

                    if loading && list.isEmpty {
                        LoadingBox()
                        Spacer()
                    } else if list.isEmpty {
                        EmptyBox(text: "暂无订单")
                        Spacer()
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 0) {
                                ForEach(Array(list.enumerated()), id: \.offset) { index, order in
                                    OrderCard(order: order,
                                              onOpen: { router.push(.goodsOrderInfo(orderNo: order.str("orderId"))) },
                                              onPay: { router.push(.goodsOrderInfo(orderNo: order.str("orderId"))) },
                                              onCancel: { cancelTarget = order },
                                              onConfirm: { confirmTarget = order },
                                              onRebuy: { rebuy(order) },
                                              onRefund: { router.push(.afterAdd(orderId: order.str("orderId"))) },
                                              onAfter: { router.push(.afterInfo(orderId: order.str("orderId"))) },
                                              onInvoice: { openInvoice(order) },
                                              onDelete: { deleteTarget = order },
                                              onCustomer: { router.push(.customer(merchantId: order.str("merchantId"))) },
                                              onRemind: { remind(order) },
                                              onLogistics: { router.push(.logistics(orderId: order.str("orderId"))) })
                                        .padding(.bottom, 10)
                                        .onAppear {
                                            if index == list.count - 3 && !loading && !noMore && !list.isEmpty {
                                                loadMore()
                                            }
                                        }
                                }
                                if noMore {
                                    Text("没有更多了").font(.system(size: 11)).foregroundColor(TextSub).padding(12)
                                } else {
                                    Button(action: loadMore) {
                                        Text("上拉加载更多").font(.system(size: 11)).foregroundColor(Primary).padding(12)
                                    }.buttonStyle(.plain)
                                }
                            }
                            .padding(10)
                        }
                    }
                }
            }

            ConfirmDialog(show: cancelTarget != nil, title: "取消订单", message: "确认取消该订单吗？取消后不可恢复", onConfirm: {
                guard let order = cancelTarget else { return }
                cancelTarget = nil
                if actionBusy { return }
                actionBusy = true
                Task {
                    do {
                        _ = try await Api.calGoodOrder(order.str("orderId"))
                        toast("已取消")
                        await fetch(reset: true)
                    } catch { toast(error.apiMessage) }
                    actionBusy = false
                }
            }, onDismiss: { cancelTarget = nil })

            ConfirmDialog(show: confirmTarget != nil, title: "提示", message: "确认已收到商品吗？", onConfirm: {
                guard let order = confirmTarget else { return }
                confirmTarget = nil
                if actionBusy { return }
                actionBusy = true
                Task {
                    do {
                        _ = try await Api.receiveGood(order.str("orderId"))
                        toast("确认收货成功")
                        await fetch(reset: true)
                    } catch { toast(error.apiMessage.isEmpty ? "操作失败" : error.apiMessage) }
                    actionBusy = false
                }
            }, onDismiss: { confirmTarget = nil })

            ConfirmDialog(show: deleteTarget != nil, title: "提示", message: "确认删除该订单吗？", onConfirm: {
                guard let order = deleteTarget else { return }
                deleteTarget = nil
                if actionBusy { return }
                actionBusy = true
                Task {
                    do {
                        _ = try await Api.delGoodOrder(order.str("orderId"))
                        toast("已删除")
                        await fetch(reset: true)
                    } catch { toast(error.apiMessage.isEmpty ? "操作失败" : error.apiMessage) }
                    actionBusy = false
                }
            }, onDismiss: { deleteTarget = nil })

            ConfirmDialog(show: invoiceTip != nil, title: invoiceTip?.0 ?? "", message: invoiceTip?.1 ?? "",
                          confirmText: (invoiceTip?.1.contains("正在开票") ?? false) ? "查看" : "去开票",
                          onConfirm: {
                              guard let tip = invoiceTip else { return }
                              invoiceTip = nil
                              if tip.1.contains("正在开票") { router.push(.invoiceCenter) }
                              else { router.push(.invoiceApply(orderIds: tip.2)) }
                          },
                          onDismiss: { invoiceTip = nil })
        }
        .task {
            current = Int(status) ?? 0
            await fetch(reset: true)
        }
        .onChange(of: current) { _ in Task { await fetch(reset: true) } }
    }

    private func fetch(reset: Bool) async {
        if reset { page = 1; noMore = false }
        loading = true
        let statusParam: Any = current == 0 ? "" : current
        let params: JO = ["pageNum": page, "pageSize": 10, "orderStatus": statusParam, "orderNo": keyword]
        do {
            let data = try await Api.getGoodOrder(params)
            let obj = asJO(data)
            if reset { list = [] }
            list.append(contentsOf: obj?.arr("list") ?? [])
            noMore = page >= (obj?.int("totalPage") ?? 1)
        } catch {
            if page > 1 { page -= 1 }
            toast(error.apiMessage)
        }
        loading = false
    }

    private func loadMore() {
        if loading || noMore { return }
        page += 1
        Task { await fetch(reset: false) }
    }

    private func rebuy(_ order: JO) {
        if actionBusy { return }
        actionBusy = true
        Task {
            do {
                _ = try await Api.reBuyOrder(order.str("orderId"))
                router.push(.cart)
            } catch { toast(error.apiMessage.isEmpty ? "操作失败" : error.apiMessage) }
            actionBusy = false
        }
    }

    private func remind(_ order: JO) {
        if actionBusy { return }
        actionBusy = true
        Task {
            do {
                _ = try await Api.urgeOrder(order.str("orderId"))
                toast("已提醒商家发货")
            } catch { toast(error.apiMessage.isEmpty ? "操作失败" : error.apiMessage) }
            actionBusy = false
        }
    }

    private func openInvoice(_ order: JO) {
        if actionBusy { return }
        actionBusy = true
        Task {
            do {
                let data = try await Api.getInvoiceOrder(["orderId": order.str("orderId")])
                switch asJO(data)?.str("statusDesc") ?? "" {
                case "已开票": router.push(.invoiceInfo(id: order.str("orderId")))
                case "开票中": invoiceTip = ("提示", "该订单发票正在开票中", order.str("orderId"))
                default: invoiceTip = ("提示", "该订单未开发票，是否前往开发票", order.str("orderId"))
                }
            } catch { toast(error.apiMessage.isEmpty ? "操作失败" : error.apiMessage) }
            actionBusy = false
        }
    }
}

private struct OrderCard: View {
    let order: JO
    let onOpen: () -> Void
    let onPay: () -> Void
    let onCancel: () -> Void
    let onConfirm: () -> Void
    let onRebuy: () -> Void
    let onRefund: () -> Void
    let onAfter: () -> Void
    let onInvoice: () -> Void
    let onDelete: () -> Void
    let onCustomer: () -> Void
    let onRemind: () -> Void
    let onLogistics: () -> Void

    private var status: Int { order.int("orderStatus") }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                Text(order.str("merchantName")).font(.system(size: 13, weight: .bold)).foregroundColor(TextMain)
                Spacer()
                let desc = order.str("orderStatusDesc").isEmpty ? (status == 10 ? "待付款" : "") : order.str("orderStatusDesc")
                Text(desc)
                    .font(.system(size: 12))
                    .foregroundColor(status == 10 ? Danger : ((status == 20 || status == 30) ? Primary : TextSub))
            }
            .padding(12)

            ForEach(Array(order.arr("items").enumerated()), id: \.offset) { _, item in
                HStack(spacing: 0) {
                    NetImage(item.str("productImage")).frame(width: 64, height: 64).clipShape(RoundedRectangle(cornerRadius: 8))
                    VStack(alignment: .leading, spacing: 0) {
                        Text(item.str("productName")).font(.system(size: 12)).foregroundColor(TextMain).lineLimit(2)
                        Text(specText(item.str("skuSpec"))).font(.system(size: 10)).foregroundColor(TextSub).padding(.top, 2)
                        HStack(spacing: 0) {
                            Text("￥\(moneyString(item.num("price")))").font(.system(size: 12)).foregroundColor(Danger)
                            Spacer()
                            Text("x\(item.int("quantity"))").font(.system(size: 11)).foregroundColor(TextSub)
                        }.padding(.top, 4)
                    }.padding(.leading, 8)
                }
                .padding(.horizontal, 12).padding(.vertical, 6)
            }

            HStack(spacing: 0) {
                Spacer()
                Text("共\(order.arr("items").reduce(0) { $0 + $1.int("quantity") })件  实付").font(.system(size: 11)).foregroundColor(TextSub)
                Text("￥\(order.money("payAmount"))").font(.system(size: 14, weight: .bold)).foregroundColor(Danger)
            }
            .padding(.horizontal, 12).padding(.vertical, 6)

            HStack(spacing: 0) {
                Spacer()
                switch status {
                case 10:
                    orderBtn("取消订单", primary: false, action: onCancel)
                    orderBtn("立即支付", primary: true, action: onPay)
                case 20:
                    orderBtn("提醒发货", primary: false, action: onRemind)
                case 30:
                    orderBtn("查看物流", primary: false, action: onLogistics)
                    orderBtn("联系商家", primary: false, action: onCustomer)
                    orderBtn("确认收货", primary: true, action: onConfirm)
                case 40:
                    orderBtn("查看发票", primary: false, action: onInvoice)
                    orderBtn("申请售后", primary: false, action: onRefund)
                    orderBtn("再次购买", primary: true, action: onRebuy)
                case 50:
                    orderBtn("联系商家", primary: false, action: onCustomer)
                    orderBtn("删除订单", primary: true, action: onDelete)
                case 60:
                    orderBtn("售后详情", primary: true, action: onAfter)
                default: EmptyView()
                }
            }
            .padding(.horizontal, 12).padding(.vertical, 10)
        }
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .contentShape(Rectangle())
        .onTapGesture { onOpen() }
    }

    private func orderBtn(_ text: String, primary: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(text)
                .font(.system(size: 11))
                .foregroundColor(primary ? .white : TextSub)
                .padding(.horizontal, 14).padding(.vertical, 6)
                .background(primary ? Primary : Color.clear)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(primary ? Color.clear : Color(hex: 0xFFDDDDDD), lineWidth: 0.5))
        }.buttonStyle(.plain)
        .padding(.leading, 8)
    }
}