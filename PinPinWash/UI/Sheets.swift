import SwiftUI

struct PayWay: Identifiable {
    var id: String { value + "|" + name + "|" + (extra ?? "") }
    let value: String
    let name: String
    var icon: String?
    var desc: String?
    var disabled: Bool
    var extra: String?

    init(_ value: String, _ name: String, _ icon: String? = nil, _ desc: String? = nil, disabled: Bool = false, extra: String? = nil) {
        self.value = value
        self.name = name
        self.icon = icon
        self.desc = desc
        self.disabled = disabled
        self.extra = extra
    }
}

struct TopRoundedShape: Shape {
    var radius: CGFloat
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + radius))
        p.addQuadCurve(to: CGPoint(x: rect.minX + radius, y: rect.minY), control: CGPoint(x: rect.minX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX - radius, y: rect.minY))
        p.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY + radius), control: CGPoint(x: rect.maxX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

struct AppBottomSheet<Content: View>: View {
    let show: Bool
    let onDismiss: () -> Void
    @ViewBuilder let content: () -> Content

    var body: some View {
        if show {
            ZStack(alignment: .bottom) {
                Color.black.opacity(0.35).ignoresSafeArea().onTapGesture { onDismiss() }
                VStack(spacing: 0) {
                    content()
                    Spacer().frame(height: safeAreaBottom + 12)
                }
                .frame(maxWidth: .infinity)
                .background(Color.white)
                .clipShape(TopRoundedShape(radius: 18))
            }
            .zIndex(900)
            // 弹层需要铺到屏幕最底（手势条区域也保持白色），safeAreaBottom 只作为底部留白
            .ignoresSafeArea(edges: .bottom)
        }
    }
}

struct SheetTitle: View {
    let title: String
    let onClose: () -> Void
    var body: some View {
        HStack(spacing: 0) {
            Text(title).font(.system(size: 16, weight: .bold)).foregroundColor(TextMain)
            Spacer()
            Button(action: onClose) {
                Text("×").font(.system(size: 24)).foregroundColor(TextSub)
            }.buttonStyle(.plain)
        }
        .padding(.leading, 18).padding(.trailing, 12).padding(.top, 18).padding(.bottom, 10)
    }
}

struct PaySelectSheet: View {
    let show: Bool
    let amount: String
    let payWays: [PayWay]
    var defaultPay: String = "wechat"
    let onDismiss: () -> Void
    let onConfirm: (PayWay) -> Void

    @State private var current: String = "wechat"
    private let t = T("pay")

    var body: some View {
        AppBottomSheet(show: show, onDismiss: onDismiss) {
            SheetTitle(title: t["title"], onClose: onDismiss)
            HStack(spacing: 0) {
                Text(t["amountLabel"]).foregroundColor(TextSub).font(.system(size: 13))
                Spacer()
                Text("¥\(amount)").foregroundColor(TextMain).font(.system(size: 20, weight: .bold))
            }
            .padding(.horizontal, 18).padding(.vertical, 6)

            VStack(spacing: 8) {
                ForEach(payWays) { way in
                    let selected = current == way.value
                    Button(action: { if !way.disabled { current = way.value } }) {
                        HStack(spacing: 0) {
                            if let icon = way.icon {
                                NetImage(icon, contentMode: .fit).frame(width: 26, height: 26)
                                Spacer().frame(width: 10)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(way.name).font(.system(size: 14)).foregroundColor(way.disabled ? TextLight : TextMain)
                                if let desc = way.desc {
                                    Text(desc).font(.system(size: 11)).foregroundColor(TextSub)
                                }
                            }
                            Spacer()
                            ZStack {
                                Circle()
                                    .stroke(selected ? Primary : DividerColor, lineWidth: 1.5)
                                    .frame(width: 18, height: 18)
                                if selected {
                                    Circle().fill(Primary).frame(width: 10, height: 10)
                                }
                            }
                        }
                        .padding(.horizontal, 12).padding(.vertical, 10)
                        .background(selected ? Primary.opacity(0.06) : Color(hex: 0xFFF7F8FA))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(selected ? Primary : Color.clear, lineWidth: 1))
                        .cornerRadius(12)
                    }
                    .buttonStyle(.plain)
                    .disabled(way.disabled)
                }
            }
            .padding(.horizontal, 14).padding(.vertical, 6)

            PrimaryButton(t["confirmPay"], action: {
                if let way = payWays.first(where: { $0.value == current }) { onConfirm(way) }
            })
            .padding(.horizontal, 18).padding(.vertical, 12)
        }
        .onAppear { current = defaultPay }
        .onChange(of: show) { shown in if shown { current = defaultPay } }
    }
}