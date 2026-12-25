import SwiftUI

/// 简单流式布局（对应 Compose 的 FlowRow）
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxW = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0
        for s in subviews {
            let size = s.sizeThatFits(.unspecified)
            if x + size.width > maxW && x > 0 {
                x = 0
                y += rowH + spacing
                rowH = 0
            }
            x += size.width + spacing
            rowH = max(rowH, size.height)
        }
        return CGSize(width: maxW == .infinity ? max(0, x - spacing) : maxW, height: y + rowH)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let maxW = bounds.width
        var x = bounds.minX, y = bounds.minY, rowH: CGFloat = 0
        for s in subviews {
            let size = s.sizeThatFits(.unspecified)
            if x + size.width > bounds.minX + maxW && x > bounds.minX {
                x = bounds.minX
                y += rowH + spacing
                rowH = 0
            }
            s.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowH = max(rowH, size.height)
        }
    }
}

/// 商品详情 SKU 选择弹窗（对齐 uniapp subPages/goods/info.vue 的 .sku-popup）
struct SkuSelectSheet: View {
    let show: Bool
    let skus: [JO]
    let selected: JO?
    let buyNum: Int
    let submitting: Bool
    let confirmText: String
    var fallbackImage: String = ""
    let onDismiss: () -> Void
    let onSelect: (JO) -> Void
    let onMinus: () -> Void
    let onPlus: () -> Void
    let onConfirm: () -> Void

    private let t = T("goodInfo")

    var body: some View {
        if show {
            ZStack(alignment: .bottom) {
                Color.black.opacity(0.5).ignoresSafeArea()
                    .onTapGesture { onDismiss() }

                VStack(spacing: 0) {
                    // ---------- 头部：商品图 + 价格/库存/已选 + 关闭 ----------
                    ZStack(alignment: .topTrailing) {
                        HStack(alignment: .bottom, spacing: 0) {
                            // 商品图 180rpx，上探 60rpx
                            ZStack(alignment: .top) {
                                Color.clear.frame(width: rpx(180), height: rpx(120))
                                let img = (selected?.str("skuImage") ?? "").isEmpty ? fallbackImage : selected!.str("skuImage")
                                NetImage(img)
                                    .frame(width: rpx(180), height: rpx(180))
                                    .background(Color(hex: 0xFFF5F5F5))
                                    .cornerRadius(rpx(12))
                                    .overlay(RoundedRectangle(cornerRadius: rpx(12)).stroke(Color.white, lineWidth: rpx(4)))
                                    .shadow(color: Color.black.opacity(0.12), radius: 3, x: 0, y: 2)
                                    .offset(y: -rpx(60))
                            }
                            VStack(alignment: .leading, spacing: 0) {
                                Text("¥\(selected?.money("salePrice") ?? "0")")
                                    .font(.system(size: rpxSp(36), weight: .bold))
                                    .foregroundColor(Color(hex: 0xFFFF3B30))
                                Text("\(t["stockLabel"]) \(selected?.int("stock") ?? 0) \(t["unitPiece"])")
                                    .font(.system(size: rpxSp(24)))
                                    .foregroundColor(Color(hex: 0xFF999999))
                                    .padding(.top, rpx(10)).padding(.bottom, rpx(8))
                                Text("\(t["selectedLabel"])：\(JO.specText(selected?.obj("specValues")))")
                                    .font(.system(size: rpxSp(26)))
                                    .foregroundColor(Color(hex: 0xFF666666))
                            }
                            .padding(.leading, rpx(20))
                            Spacer(minLength: 0)
                        }
                        .padding(.leading, rpx(30)).padding(.trailing, rpx(30))
                        .padding(.top, rpx(30)).padding(.bottom, rpx(30))

                        Button(action: onDismiss) {
                            Text("×").font(.system(size: rpxSp(48))).foregroundColor(Color(hex: 0xFFCCCCCC))
                                .padding(8)
                        }.buttonStyle(.plain)
                        .padding(.top, rpx(10)).padding(.trailing, rpx(10))
                    }

                    Rectangle().fill(Color(hex: 0xFFF5F5F5)).frame(height: rpx(1))

                    // ---------- 主体：规格 + 数量 ----------
                    ScrollView {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(t["specSelect"])
                                .font(.system(size: rpxSp(28), weight: .medium))
                                .foregroundColor(Color(hex: 0xFF222222))

                            FlowLayout(spacing: rpx(20)) {
                                ForEach(Array(skus.enumerated()), id: \.offset) { _, sku in
                                    let active = sku.str("id") == selected?.str("id")
                                    Button(action: { onSelect(sku) }) {
                                        Text(JO.specText(sku.obj("specValues")))
                                            .font(.system(size: rpxSp(26)))
                                            .foregroundColor(active ? Primary : Color(hex: 0xFF555555))
                                            .padding(.horizontal, rpx(30)).padding(.vertical, rpx(12))
                                            .background(active ? Primary.opacity(0.1) : Color(hex: 0xFFF5F6F8))
                                            .cornerRadius(rpx(8))
                                            .overlay(RoundedRectangle(cornerRadius: rpx(8)).stroke(active ? Primary : Color.clear, lineWidth: rpx(1)))
                                    }.buttonStyle(.plain)
                                }
                            }
                            .padding(.top, rpx(20))

                            HStack(spacing: 0) {
                                Text(t["buyQuantity"])
                                    .font(.system(size: rpxSp(28), weight: .medium))
                                    .foregroundColor(Color(hex: 0xFF222222))
                                Spacer()
                                HStack(spacing: 0) {
                                    Button(action: onMinus) {
                                        Text("-").font(.system(size: rpxSp(32)))
                                            .foregroundColor(buyNum <= 1 ? Color(hex: 0xFFCCCCCC) : Color(hex: 0xFF555555))
                                            .frame(width: rpx(60), height: rpx(60))
                                            .background(Color(hex: 0xFFF5F6F8))
                                    }.buttonStyle(.plain)
                                    Text("\(buyNum)").font(.system(size: rpxSp(28))).foregroundColor(Color(hex: 0xFF222222))
                                        .frame(width: rpx(80), height: rpx(60))
                                    Button(action: onPlus) {
                                        let stock = selected?.int("stock") ?? 0
                                        Text("+").font(.system(size: rpxSp(32)))
                                            .foregroundColor(buyNum >= stock ? Color(hex: 0xFFCCCCCC) : Color(hex: 0xFF555555))
                                            .frame(width: rpx(60), height: rpx(60))
                                            .background(Color(hex: 0xFFF5F6F8))
                                    }.buttonStyle(.plain)
                                }
                                .cornerRadius(rpx(8))
                                .overlay(RoundedRectangle(cornerRadius: rpx(8)).stroke(Color(hex: 0xFFEEEEEE), lineWidth: rpx(1)))
                            }
                            .padding(.top, rpx(40))
                        }
                        .padding(rpx(30))
                    }

                    Rectangle().fill(Color(hex: 0xFFF5F5F5)).frame(height: rpx(1))

                    // ---------- 底部确认按钮 ----------
                    Button(action: { if !submitting { onConfirm() } }) {
                        ZStack {
                            if submitting {
                                ProgressView().progressViewStyle(CircularProgressViewStyle(tint: .white))
                            } else {
                                Text(confirmText).font(.system(size: rpxSp(30))).foregroundColor(.white)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: rpx(80))
                        .background(horizontalGradient([Color(hex: 0xFF5EA1FF), Color(hex: 0xFF4A90E2)]))
                        .clipShape(Capsule())
                    }.buttonStyle(.plain)
                    .padding(.horizontal, rpx(30)).padding(.top, rpx(20)).padding(.bottom, rpx(30) + safeAreaBottom)
                }
                .frame(maxWidth: .infinity)
                .background(Color.white)
                .clipShape(TopRoundedShape(radius: rpx(20)))
            }
            .zIndex(950)
            .ignoresSafeArea(edges: .bottom)
        }
    }
}