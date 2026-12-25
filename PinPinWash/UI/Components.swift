import SwiftUI
import UIKit

// MARK: - 图片

struct NetImage: View {
    let url: String?
    var contentMode: ContentMode = .fill

    init(_ url: String?, contentMode: ContentMode = .fill) {
        self.url = url
        self.contentMode = contentMode
    }

    init(url: String?, contentMode: ContentMode = .fill) {
        self.url = url
        self.contentMode = contentMode
    }

    var body: some View {
        Group {
            if let u = url, !u.isEmpty {
                if u.hasPrefix("http://") || u.hasPrefix("https://") {
                    AsyncImage(url: URL(string: u)) { phase in
                        switch phase {
                        case .success(let image):
                            image.resizable().aspectRatio(contentMode: contentMode)
                        default:
                            Color(hex: 0xFFF2F3F5)
                        }
                    }
                } else if u.hasPrefix("file://") {
                    let path = String(u.dropFirst("file://".count))
                    if let img = UIImage(contentsOfFile: path) {
                        Image(uiImage: img).resizable().aspectRatio(contentMode: contentMode)
                    } else {
                        Color(hex: 0xFFF2F3F5)
                    }
                } else if u.hasPrefix("/") && FileManager.default.fileExists(atPath: u),
                          let img = UIImage(contentsOfFile: u) {
                    Image(uiImage: img).resizable().aspectRatio(contentMode: contentMode)
                } else if let img = localUIImage(u) {
                    Image(uiImage: img).resizable().aspectRatio(contentMode: contentMode)
                } else {
                    Color.clear
                }
            } else {
                Color.clear
            }
        }
    }
}

// MARK: - 顶部栏 / 页面

struct AppTopBar: View {
    let title: String
    var onBack: (() -> Void)? = nil
    var background: Color = Primary
    var contentColor: Color = Color.white
    var actions: AnyView? = nil

    var body: some View {
        ZStack {
            if let onBack = onBack {
                HStack(spacing: 0) {
                    Button(action: onBack) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 28, weight: .semibold))
                            .foregroundColor(contentColor)
                            .frame(width: 48, height: 44, alignment: .leading)
                            .padding(.leading, 4)
                    }
                    Spacer()
                }
            }
            Text(title)
                .font(.system(size: 17, weight: .medium))
                .foregroundColor(contentColor)
                .lineLimit(1)
                .padding(.horizontal, 56)
            HStack(spacing: 0) {
                Spacer()
                if let actions = actions { actions }
            }.padding(.trailing, 12)
        }
        .frame(height: 44)
        .frame(maxWidth: .infinity)
        .background(background.ignoresSafeArea(edges: .top))
    }
}

struct AppPage<Content: View>: View {
    let title: String
    var onBack: (() -> Void)? = nil
    var background: Color = PageBg
    var topBarColor: Color = Primary
    var actions: AnyView? = nil
    @ViewBuilder let content: () -> Content

    init(title: String, onBack: (() -> Void)? = nil, background: Color = PageBg, topBarColor: Color = Primary, actions: AnyView? = nil, @ViewBuilder content: @escaping () -> Content) {
        self.title = title
        self.onBack = onBack
        self.background = background
        self.topBarColor = topBarColor
        self.actions = actions
        self.content = content
    }

    var body: some View {
        VStack(spacing: 0) {
            AppTopBar(title: title, onBack: onBack, background: topBarColor, actions: actions)
            content()
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .background(background.ignoresSafeArea())
    }
}

// MARK: - 按钮 / 文本

struct PrimaryButton: View {
    let text: String
    var height: CGFloat = 46
    var fontSize: CGFloat = 16
    var fontSizeRpx: CGFloat? = nil
    var enabled: Bool = true
    var loading: Bool = false
    var background: Color = Primary
    let action: () -> Void

    init(_ text: String, height: CGFloat = 46, fontSize: CGFloat = 16, fontSizeRpx: CGFloat? = nil,
         enabled: Bool = true, loading: Bool = false, background: Color = Primary, action: @escaping () -> Void) {
        self.text = text
        self.height = height
        self.fontSize = fontSize
        self.fontSizeRpx = fontSizeRpx
        self.enabled = enabled
        self.loading = loading
        self.background = background
        self.action = action
    }

    var body: some View {
        Button(action: { if enabled && !loading { action() } }) {
            ZStack {
                if loading {
                    ProgressView().progressViewStyle(CircularProgressViewStyle(tint: .white)).scaleEffect(0.8)
                } else {
                    Text(text)
                        .font(.system(size: fontSizeRpx ?? fontSize, weight: .medium))
                        .foregroundColor(.white)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background((enabled && !loading) ? background : background.opacity(0.5))
            .clipShape(RoundedRectangle(cornerRadius: height / 2))
        }
        .disabled(!enabled || loading)
        .buttonStyle(.plain)
    }
}

struct OutlineButton: View {
    let text: String
    var color: Color = Primary
    var height: CGFloat = 32
    var fontSize: CGFloat = 13
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(text)
                .font(.system(size: fontSize))
                .foregroundColor(color)
                .padding(.horizontal, 12)
                .frame(height: height)
                .overlay(RoundedRectangle(cornerRadius: height / 2).stroke(color, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

struct EmptyBox: View {
    let text: String
    var body: some View {
        VStack(spacing: 8) {
            NetImage("/static/none_page.png", contentMode: .fit)
                .frame(width: 150, height: 160)
            Text(text).foregroundColor(TextSub).font(.system(size: 13))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }
}

struct LoadingBox: View {
    var body: some View {
        HStack(spacing: 0) {
            Spacer()
            ProgressView().progressViewStyle(CircularProgressViewStyle(tint: Primary)).scaleEffect(0.9)
            Spacer()
        }
        .padding(.vertical, 60)
    }
}

struct SectionTitle: View {
    let text: String
    var trailing: AnyView? = nil
    var body: some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 2).fill(Primary).frame(width: 4, height: 15)
            Text(text).font(.system(size: 15, weight: .bold)).foregroundColor(TextMain)
            Spacer()
            if let trailing = trailing { trailing }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}

struct AppTextField: View {
    @Binding var text: String
    let placeholder: String
    var height: CGFloat = 46
    var fontSize: CGFloat = 14
    var keyboard: UIKeyboardType = .default
    var secure: Bool = false
    var maxLength: Int? = nil
    var textAlign: TextAlignment = .leading
    var leading: String? = nil
    var leadingSize: CGFloat? = nil
    var trailing: AnyView? = nil

    var body: some View {
        HStack(spacing: 0) {
            if let leading = leading {
                Text(leading).font(.system(size: leadingSize ?? rpxSp(30)))
                Spacer().frame(width: 8)
            }
            ZStack(alignment: .leading) {
                if text.isEmpty {
                    Text(placeholder)
                        .font(.system(size: fontSize))
                        .foregroundColor(TextLight)
                        .lineLimit(1)
                }
                if secure {
                    SecureField("", text: Binding(get: { text }, set: { v in
                        if let m = maxLength, v.count > m { text = String(v.prefix(m)) } else { text = v }
                    }))
                    .font(.system(size: fontSize))
                    .foregroundColor(TextMain)
                    .keyboardType(keyboard)
                } else {
                    TextField("", text: Binding(get: { text }, set: { v in
                        if let m = maxLength, v.count > m { text = String(v.prefix(m)) } else { text = v }
                    }))
                    .font(.system(size: fontSize))
                    .foregroundColor(TextMain)
                    .keyboardType(keyboard)
                    .multilineTextAlignment(textAlign)
                }
            }
            if let trailing = trailing {
                Spacer().frame(width: 8)
                trailing
            }
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .background(Color(hex: 0xFFF5F7FA))
        .cornerRadius(12)
    }
}

struct KeyValueRow: View {
    let label: String
    let value: String
    var valueColor: Color = TextMain
    var body: some View {
        HStack(spacing: 0) {
            Text(label).font(.system(size: 13)).foregroundColor(TextSub)
            Spacer()
            Text(value).font(.system(size: 13)).foregroundColor(valueColor)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 7)
    }
}

struct DividerLine: View {
    var body: some View {
        Rectangle().fill(DividerColor).frame(height: 0.5)
    }
}

struct ConfirmDialog: View {
    let show: Bool
    let title: String
    let message: String
    var confirmText: String = "确定"
    var cancelText: String = "取消"
    var showCancel: Bool = true
    let onConfirm: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        if show {
            ZStack {
                Color.black.opacity(0.35).ignoresSafeArea().onTapGesture { onDismiss() }
                VStack(alignment: .leading, spacing: 0) {
                    Text(title).font(.system(size: 16, weight: .bold)).foregroundColor(TextMain)
                    Text(message).font(.system(size: 14)).foregroundColor(TextSub).padding(.top, 10)
                    HStack(spacing: 4) {
                        Spacer()
                        if showCancel {
                            Button(action: onDismiss) {
                                Text(cancelText).font(.system(size: 15)).foregroundColor(TextSub)
                                    .padding(.horizontal, 14).padding(.vertical, 8)
                            }.buttonStyle(.plain)
                        }
                        Button(action: onConfirm) {
                            Text(confirmText).font(.system(size: 15, weight: .medium)).foregroundColor(Primary)
                                .padding(.horizontal, 14).padding(.vertical, 8)
                        }.buttonStyle(.plain)
                    }.padding(.top, 8)
                }
                .padding(.horizontal, 20).padding(.vertical, 18)
                .background(Color.white)
                .cornerRadius(16)
                .padding(.horizontal, 36)
            }
            .zIndex(1000)
        }
    }
}

struct LoadingDialog: View {
    let show: Bool
    var text: String = "加载中..."
    var body: some View {
        if show {
            ZStack {
                Color.clear.ignoresSafeArea()
                VStack(spacing: 10) {
                    ProgressView().progressViewStyle(CircularProgressViewStyle(tint: .white))
                    Text(text).font(.system(size: 13)).foregroundColor(.white)
                }
                .padding(.horizontal, 30).padding(.vertical, 20)
                .background(Color.black.opacity(0.8))
                .cornerRadius(12)
            }
            .zIndex(999)
        }
    }
}

struct TagView: View {
    let text: String
    var color: Color = Primary
    var background: Color? = nil
    var body: some View {
        Text(text)
            .font(.system(size: 10))
            .foregroundColor(color)
            .padding(.horizontal, 6).padding(.vertical, 2)
            .background((background ?? color.opacity(0.1)))
            .cornerRadius(4)
    }
}

struct PriceText: View {
    let amount: String
    var color: Color = Danger
    var symbolSize: CGFloat = 11
    var amountSize: CGFloat = 18
    var body: some View {
        HStack(alignment: .bottom, spacing: 0) {
            Text("￥").font(.system(size: symbolSize)).foregroundColor(color).padding(.bottom, 2)
            Text(amount).font(.system(size: amountSize, weight: .bold)).foregroundColor(color)
        }
    }
}

struct BadgeView: View {
    let text: String
    var color: Color = Danger
    var body: some View {
        Text(text)
            .font(.system(size: 9))
            .foregroundColor(.white)
            .padding(.horizontal, 5).padding(.vertical, 1)
            .background(color)
            .clipShape(Capsule())
    }
}

struct NoMoreView: View {
    var text: String = "没有更多数据了"
    var body: some View {
        Text(text).font(.system(size: 12)).foregroundColor(TextLight)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
    }
}

// MARK: - 选择框 / 步进器

struct CheckBoxMark: View {
    let checked: Bool
    let onClick: () -> Void
    var body: some View {
        Button(action: onClick) {
            ZStack {
                Circle()
                    .stroke(checked ? Primary : Color(hex: 0xFFCCCCCC), lineWidth: 1)
                    .background(Circle().fill(checked ? Primary : Color.clear))
                    .frame(width: 18, height: 18)
                if checked {
                    Text("✓").font(.system(size: 11)).foregroundColor(.white)
                }
            }
        }.buttonStyle(.plain)
    }
}

struct StepperView: View {
    let value: Int
    let onMinus: () -> Void
    let onPlus: () -> Void
    var body: some View {
        HStack(spacing: 0) {
            Button(action: onMinus) {
                Text("-").font(.system(size: 13)).foregroundColor(TextMain)
                    .frame(width: 22, height: 22)
                    .background(Color(hex: 0xFFF2F4F7))
                    .cornerRadius(4)
            }.buttonStyle(.plain)
            Text("\(value)").font(.system(size: 12)).foregroundColor(TextMain).padding(.horizontal, 9)
            Button(action: onPlus) {
                Text("+").font(.system(size: 13)).foregroundColor(TextMain)
                    .frame(width: 22, height: 22)
                    .background(Color(hex: 0xFFF2F4F7))
                    .cornerRadius(4)
            }.buttonStyle(.plain)
        }
    }
}

// MARK: - 底部安全区 / Tab 页留白

func tabPageBottomPadding(_ extraRpx: Int = 32) -> CGFloat {
    rpx(168 + extraRpx) + safeAreaBottom
}

// MARK: - 扫码

/// 扫码入口由 ScanCoordinator 统一驱动（iOS 使用 AVFoundation 摄像头扫码，见 ScanView.swift）
final class ScanCoordinator: ObservableObject {
    static let shared = ScanCoordinator()
    @Published var presenting = false
    var onResult: ((String) -> Void)?
    func scan(onResult: @escaping (String) -> Void) {
        self.onResult = onResult
        presenting = true
    }
}