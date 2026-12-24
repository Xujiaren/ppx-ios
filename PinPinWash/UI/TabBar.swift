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
                // 背景：tabbar.png（含中间内凹缺口）按宽度等比缩放贴底裁切
                Color(hex: 0xFFF7F7F7)
                GeometryReader { geo in
                    if let img = localUIImage("/static/tab/tabbar.png") {
                        let width = geo.size.width * 590 / 750
                        let height = img.size.height * (width / img.size.width)
                        Image(uiImage: img)
                            .resizable()
                            .frame(width: width, height: height)
                            .offset(x: (geo.size.width - width) / 2, y: -(113.0 / 209.0) * height)
                    }
                }
                .clipped()

                // Tab 主体：100rpx 高，图标 margin-top 30rpx
                HStack(alignment: .top, spacing: 0) {
                    tabItem(.home, label: t["home"], icon: "/static/tab/home_none.png", activeIcon: "/static/tab/home.png")
                    tabItem(.mall, label: t["mall"], icon: "/static/tab/mall_none.png", activeIcon: "/static/tab/mall.png")
                    Color.clear.frame(width: screenW / 5, height: rpx(100))
                    Button(action: onCart) {
                        tabContent(label: t["cart"], icon: "/static/tab/shop_none.png", activeIcon: "/static/tab/shop.png", active: false)
                    }.buttonStyle(.plain)
                    tabItem(.user, label: t["mine"], icon: "/static/tab/user_none.png", activeIcon: "/static/tab/user.png")
                }
                .frame(height: rpx(100))

                // 中间凸起扫码按钮：top -76rpx、120rpx 圆、#549BFF、图标 56rpx
                Button(action: onScan) {
                    ZStack {
                        Circle().fill(PrimaryDeep).frame(width: rpx(120), height: rpx(120))
                        NetImage("/static/tab/sarw.png", contentMode: .fit).frame(width: rpx(56), height: rpx(56))
                    }
                }
                .buttonStyle(.plain)
                .offset(y: -rpx(76))
            }
            .frame(height: rpx(168))
            .frame(maxWidth: .infinity)

            // 系统手势条区域
            Color(hex: 0xFFF7F7F7).frame(height: safeAreaBottom).ignoresSafeArea(edges: .bottom)
        }
    }

    @ViewBuilder
    private func tabItem(_ tab: RootTab, label: String, icon: String, activeIcon: String) -> some View {
        let active = current == tab
        Button(action: { if !active { onSelect(tab) } }) {
            tabContent(label: label, icon: icon, activeIcon: activeIcon, active: active)
        }.buttonStyle(.plain)
    }

    private func tabContent(label: String, icon: String, activeIcon: String, active: Bool) -> some View {
        VStack(spacing: 0) {
            NetImage(active ? activeIcon : icon, contentMode: .fit)
                .frame(width: rpx(44), height: rpx(44))
                .padding(.top, rpx(30))
            Text(label)
                .font(.system(size: rpxSp(24), weight: active ? .medium : .regular))
                .foregroundColor(active ? Color(hex: 0xFF222222) : Color(hex: 0xFF999999))
                .padding(.top, rpx(2))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}