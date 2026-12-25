import SwiftUI
import UIKit

/// 主题色与 rpx 换算，和 Android ui/theme 完全保持一致
let Primary = Color(hex: 0xFF5EA1FF)
let PrimaryDeep = Color(hex: 0xFF549BFF)
let PrimaryDark = Color(hex: 0xFF247FFF)
let PageBg = Color(hex: 0xFFF8F8F8)
let TextMain = Color(hex: 0xFF303133)
let TextSub = Color(hex: 0xFF949599)
let TextLight = Color(hex: 0xFFB8BCC4)
let Danger = Color(hex: 0xFFE33C64)
let Orange = Color(hex: 0xFFF98130)
let DividerColor = Color(hex: 0xFFEEEEEE)
let HomeBg = Color(hex: 0xFFFFF9EF)

/// 屏幕宽度（pt）
let screenW: CGFloat = UIScreen.main.bounds.width
let screenH: CGFloat = UIScreen.main.bounds.height

/// uni-app 的 rpx 换算：750rpx = 屏幕宽度
func rpx(_ value: CGFloat) -> CGFloat { value * screenW / 750 }
func rpx(_ value: Int) -> CGFloat { rpx(CGFloat(value)) }
func rpxSp(_ value: CGFloat) -> CGFloat { rpx(value) }

extension Color {
    /// 支持 0xRRGGBB（不透明）与 Android 风格的 0xAARRGGBB（带 alpha）
    init(hex: UInt32, alpha: Double = 1.0) {
        let hasAlpha = hex > 0xFFFFFF
        let a = hasAlpha ? Double((hex >> 24) & 0xFF) / 255.0 : alpha
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
    }
}

/// 按 CSS linear-gradient 角度语义生成渐变（近似）
func cssGradient(angle: Double, colors: [Color]) -> LinearGradient {
    let rad = angle * .pi / 180
    let dx = sin(rad), dy = -cos(rad)
    let start = UnitPoint(x: 0.5 - dx / 2, y: 0.5 - dy / 2)
    let end = UnitPoint(x: 0.5 + dx / 2, y: 0.5 + dy / 2)
    return LinearGradient(colors: colors, startPoint: start, endPoint: end)
}

func verticalGradient(_ colors: [Color]) -> LinearGradient {
    LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
}

func horizontalGradient(_ colors: [Color]) -> LinearGradient {
    LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing)
}

/// /static/xxx 转为 bundle 资源
func localUIImage(_ url: String) -> UIImage? {
    let rel = url.hasPrefix("/") ? String(url.dropFirst()) : url
    let candidates = ["Resources/\(rel)", rel]
    for path in candidates {
        if let p = Bundle.main.path(forResource: path, ofType: nil), let img = UIImage(contentsOfFile: p) {
            return img
        }
    }
    if let img = UIImage(named: rel) { return img }
    return nil
}

/// 数字转两位小数字符串
func fmt2(_ v: Double) -> String { String(format: "%.2f", v) }

/// 状态栏 / 底部安全区高度
var safeAreaTop: CGFloat {
    UIApplication.shared.connectedScenes
        .compactMap { $0 as? UIWindowScene }
        .flatMap { $0.windows }
        .first(where: { $0.isKeyWindow })?.safeAreaInsets.top ?? 44
}

var safeAreaBottom: CGFloat {
    UIApplication.shared.connectedScenes
        .compactMap { $0 as? UIWindowScene }
        .flatMap { $0.windows }
        .first(where: { $0.isKeyWindow })?.safeAreaInsets.bottom ?? 0
}