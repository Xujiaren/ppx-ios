import SwiftUI

struct MainTabBar: View {
    let current: RootTab
    let onSelect: (RootTab) -> Void
    let onCart: () -> Void
    let onScan: () -> Void

    private let t = T("tabbar")

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .top) {
                // 背景与 Android TabBar.kt 完全一致：
                // 1) tabbar.png（425x209，含中间内凹缺口）并不是被拉成 168rpx，而是按 590/750 屏宽等比缩放、贴底裁切，
                //    只露出缺口所在的下半部分；
                // 2) png 只占屏宽 78.7%，两侧以及 png 底边以下的区域用 #F7F7F7 补齐；
                // 3) 中间缺口保持透明，让页面内容透出来（不能整块铺灰，否则缺口变成实心灰）。
                GeometryReader { geo in
                    Canvas { context, size in
                        let grey = Color(hex: 0xFFF7F7F7)
                        guard let ui = localUIImage("/static/tab/tabbar.png") else {
                            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(grey))
                            return
                        }
                        let dstW = size.width * (590 / 750)
                        let scale = dstW / ui.size.width
                        let dstH = ui.size.height * scale
                        let dstTop = -(113.0 / 209.0) * dstH
                        let dstLeft = (size.width - dstW) / 2
                        if dstLeft > 0 {
                            context.fill(Path(CGRect(x: 0, y: 0, width: dstLeft, height: size.height)), with: .color(grey))
                            context.fill(Path(CGRect(x: dstLeft + dstW, y: 0, width: size.width - dstLeft - dstW, height: size.height)), with: .color(grey))
                        }
                        let greyFrom = dstTop + dstH
                        if greyFrom < size.height {
                            context.fill(Path(CGRect(x: 0, y: greyFrom, width: size.width, height: size.height - greyFrom)), with: .color(grey))
                        }
                        context.draw(Image(uiImage: ui), in: CGRect(x: dstLeft, y: dstTop, width: dstW, height: dstH))
                    }
                }
                .frame(height: rpx(168))
                .clipped()

                // Tab 主体：100rpx 高，图标 margin-top 30rpx
                HStack(alignment: .top, spacing: 0) {
                    tabItem(.home, label: t["home"], icon: "/static/tab/home_none.png", activeIcon: "/static/tab/home.png")
                    tabItem(.mall, label: t["mall"], icon: "/static/tab/mall_none.png", activeIcon: "/static/tab/mall.png")
                    Color.clear.frame(maxWidth: .infinity).frame(height: rpx(100))
                    Button(action: onCart) {
                        tabContent(label: t["cart"], icon: "/static/tab/shop_none.png", activeIcon: "/static/tab/shop.png", active: false)
                    }
                    .buttonStyle(TabPressStyle(scale: 0.88, alpha: 0.78))
                    .frame(maxWidth: .infinity)
                    tabItem(.user, label: t["mine"], icon: "/static/tab/user_none.png", activeIcon: "/static/tab/user.png")
                }
                .frame(maxWidth: .infinity)
                .frame(height: rpx(100))

                // 中间凸起扫码按钮：top -76rpx、120rpx 圆、#549BFF、图标 56rpx
                Button(action: onScan) {
                    ZStack {
                        Circle().fill(PrimaryDeep).frame(width: rpx(120), height: rpx(120))
                        NetImage("/static/tab/sarw.png", contentMode: .fit).frame(width: rpx(56), height: rpx(56))
                    }
                }
                .buttonStyle(TabPressStyle(scale: 0.90, alpha: 1))
                .offset(y: -rpx(76))
            }
            .frame(height: rpx(168))
            .frame(maxWidth: .infinity)

            // 系统导航条/手势条区域：与 Android navigationBarsPadding 一致，背景 #F7F7F7
            Color(hex: 0xFFF7F7F7).frame(height: safeAreaBottom)
        }
    }

    @ViewBuilder
    private func tabItem(_ tab: RootTab, label: String, icon: String, activeIcon: String) -> some View {
        let active = current == tab
        Button(action: { if !active { onSelect(tab) } }) {
            tabContent(label: label, icon: icon, activeIcon: activeIcon, active: active)
        }
        .buttonStyle(TabPressStyle(scale: 0.88, alpha: 0.78))
        .frame(maxWidth: .infinity)
    }

    private func tabContent(label: String, icon: String, activeIcon: String, active: Bool) -> some View {
        VStack(spacing: 0) {
            NetImage(active ? activeIcon : icon, contentMode: .fit)
                .frame(width: rpx(44), height: rpx(44))
                .padding(.top, rpx(30))
            Text(label)
                .font(.system(size: rpxSp(24), weight: active ? .medium : .regular))
                .lineSpacing(0)
                .foregroundColor(active ? Color(hex: 0xFF222222) : Color(hex: 0xFF999999))
                .padding(.top, rpx(2))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .contentShape(Rectangle())
    }
}

/// 对应 Android Tab 的按压缩放 / 透明度回弹（替代系统默认的水波纹/高亮）
private struct TabPressStyle: ButtonStyle {
    let scale: CGFloat
    let alpha: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .opacity(configuration.isPressed ? alpha : 1)
            .animation(.spring(response: 0.28, dampingFraction: 0.6), value: configuration.isPressed)
    }
}