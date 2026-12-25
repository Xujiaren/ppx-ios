import SwiftUI

private let USER_AGREEMENT = "https://app-test.shuchongpet.com/service.html"
private let PRIVACY_POLICY = "https://app-test.shuchongpet.com/Privacy.html"
private let FEEDBACK_URL = "https://www.shuchongpet.com/#target"

// MARK: - 登录

struct LoginScreen: View {
    @EnvironmentObject var router: Router
    @ObservedObject var wx = WxCenter.shared
    private let t = T("appLogin")

    @State private var tab = "wechat"
    @State private var wechatLoading = false
    @State private var phone = ""
    @State private var smsCode = ""
    @State private var account = ""
    @State private var loginPwd = ""
    @State private var agree = false
    @State private var countdown = 0
    @State private var codeSending = false
    @State private var loading = false
    @State private var bindSubmitting = false
    @State private var showBindPhone = false
    @State private var bindPhone = ""
    @State private var bindCode = ""

    var body: some View {
        // 与 Android 一致：整页从屏幕顶部开始布局（edge-to-edge），420rpx 渐变贴顶，
        // 内容顶部间距 120rpx 从屏幕顶算起。此前额外叠加 safeAreaTop 导致 logo/标题整体下移，
        // 白色「欢迎登录」文字掉出了蓝色渐变区，看起来几乎透明。
        ZStack(alignment: .top) {
            Color(hex: 0xFFF5F7FA).ignoresSafeArea()

            verticalGradient([Primary, Color(hex: 0xFF8FC2FF)])
                .frame(height: rpx(420))
                .frame(maxWidth: .infinity)
                .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: rpx(80), bottomTrailingRadius: rpx(80)))

            ScrollView {
                VStack(spacing: 0) {
                    // logo
                    ZStack {
                        RoundedRectangle(cornerRadius: rpx(32)).fill(Color.white)
                            .frame(width: rpx(140), height: rpx(140))
                            .shadow(color: Primary.opacity(0.45), radius: 8, x: 0, y: 4)
                        NetImage("/static/logo.png", contentMode: .fit)
                            .frame(width: rpx(144), height: rpx(144))
                    }
                    .padding(.top, rpx(120))

                    Text(t["welcomeTitle"])
                        .font(.system(size: rpxSp(48), weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.top, rpx(32))
                    Text(t["welcomeSub"])
                        .font(.system(size: rpxSp(28)))
                        .foregroundColor(Color.white.opacity(0.85))
                        .frame(maxWidth: .infinity)
                        .padding(.top, rpx(12))

                    // tab
                    HStack(spacing: 0) {
                        loginTab("wechat", t["wechatQuickLogin"])
                        loginTab("sms", t["smsLogin"])
                        loginTab("password", t["passwordLogin"])
                    }
                    .padding(rpx(8))
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: rpx(20)))
                    .padding(.top, rpx(80))

                    // form
                    VStack(spacing: 0) {
                        if tab == "wechat" {
                            wechatForm
                        } else if tab == "sms" {
                            smsForm
                        } else {
                            passwordForm
                        }
                    }
                    .padding(.horizontal, rpx(40)).padding(.vertical, rpx(50))
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: rpx(24)))
                    .padding(.top, rpx(60))

                    // agreement
                    agreementView.padding(.top, rpx(50)).padding(.horizontal, rpx(10))
                    Spacer().frame(height: rpx(60))
                }
                .padding(.horizontal, rpx(60))
            }
            .scrollDismissesKeyboard(.interactively)

            if showBindPhone {
                bindPhoneView
                    .transition(.opacity)
                    .zIndex(500)
            }
        }
        .ignoresSafeArea(edges: .top)
        .onChange(of: wx.code) { code in
            guard let code = code, !code.isEmpty else { return }
            wx.consumeCode()
            handleWechatCode(code)
        }
        .onChange(of: wx.error) { message in
            guard let message = message, !message.isEmpty else { return }
            wx.consumeError()
            wechatLoading = false
            toast(message)
        }
    }

    private func loginTab(_ key: String, _ label: String) -> some View {
        Button(action: { tab = key }) {
            Text(label)
                .font(.system(size: rpxSp(28), weight: tab == key ? .medium : .regular))
                .foregroundColor(tab == key ? .white : Color(hex: 0xFF999999))
                .frame(maxWidth: .infinity)
                .frame(height: rpx(72))
                .background(tab == key ? Primary : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: rpx(16)))
        }.buttonStyle(.plain)
    }

    private var wechatForm: some View {
        VStack(spacing: 0) {
            Button(action: {
                if !agree { toast(t["agreeFirst"]); return }
                if let tip = wx.sendAuth() { toast(tip) } else { wechatLoading = true }
            }) {
                HStack(spacing: 0) {
                    if wechatLoading {
                        ProgressView().progressViewStyle(CircularProgressViewStyle(tint: .white)).scaleEffect(0.9)
                    } else {
                        NetImage("/static/wx.png", contentMode: .fit)
                            .frame(width: rpx(46), height: rpx(46))
                            .padding(.trailing, rpx(16))
                        Text(t["wechatOneClickLogin"]).font(.system(size: rpxSp(32))).foregroundColor(.white)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: rpx(96))
                .background(Color(hex: 0xFF07C160))
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(wechatLoading)

            Text(t["wechatTip"])
                .font(.system(size: rpxSp(26)))
                .foregroundColor(Color(hex: 0xFF999999))
                .padding(.top, rpx(30))
        }
        .padding(.vertical, rpx(40))
    }

    private var smsForm: some View {
        VStack(spacing: 0) {
            AppTextField(text: BoundStr($phone, max: 11), placeholder: t["phonePlaceholder"], height: rpx(96), fontSize: 16, keyboard: .phonePad, leading: "📱", leadingSize: rpxSp(32))
            Spacer().frame(height: rpx(32))
            HStack(spacing: 0) {
                AppTextField(text: BoundStr($smsCode, max: 6), placeholder: t["codePlaceholder"], height: rpx(96), fontSize: 16, keyboard: .numberPad, leading: "🔐", leadingSize: rpxSp(32))
                Button(action: { sendCode(1) }) {
                    Text(countdown > 0 ? "\(countdown)s" : t["getCode"])
                        .font(.system(size: rpxSp(26)))
                        .foregroundColor(countdown > 0 ? Color(hex: 0xFFBBBBBB) : Primary)
                        .padding(.horizontal, rpx(24))
                        .frame(height: rpx(64))
                        .background(countdown > 0 ? Color(hex: 0xFFF0F0F0) : Color(hex: 0xFFE8F3FF))
                        .clipShape(RoundedRectangle(cornerRadius: rpx(12)))
                }.buttonStyle(.plain)
                .padding(.leading, rpx(20))
            }
            PrimaryButton(t["login"], height: rpx(88), fontSize: 16, loading: loading, action: doSmsLogin)
                .padding(.top, rpx(20))
        }
    }

    private var passwordForm: some View {
        VStack(spacing: 0) {
            AppTextField(text: $account, placeholder: t["accountPlaceholder"], height: rpx(96), fontSize: 16, keyboard: .phonePad, leading: "👤", leadingSize: rpxSp(32))
            Spacer().frame(height: rpx(32))
            AppTextField(text: $loginPwd, placeholder: t["passwordPlaceholder"], height: rpx(96), fontSize: 16, secure: true, leading: "🔒", leadingSize: rpxSp(32))
            HStack(spacing: 0) {
                Spacer()
                Button(action: { router.push(.loginEdit) }) {
                    Text(t["forgetPassword"]).font(.system(size: rpxSp(26))).foregroundColor(Primary)
                        .padding(.top, rpx(30)).padding(.bottom, rpx(30))
                }.buttonStyle(.plain)
            }
            PrimaryButton(t["login"], height: rpx(88), fontSize: 16, loading: loading, action: doPasswordLogin)
        }
    }

    private var agreementView: some View {
        HStack(alignment: .top, spacing: rpx(16)) {
            Button(action: { agree.toggle() }) {
                ZStack {
                    Circle()
                        .fill(agree ? Primary : Color.clear)
                        .overlay(Circle().stroke(agree ? Primary : Color(hex: 0xFFE5E7EB), lineWidth: rpx(2)))
                        .frame(width: rpx(36), height: rpx(36))
                    if agree {
                        Text("✓").font(.system(size: rpxSp(24), weight: .bold)).foregroundColor(.white)
                    }
                }
            }.buttonStyle(.plain)
            .padding(.top, rpx(4))

            // 富文本：与 Android 一致，单段文字内「用户协议」「隐私政策」可点击
            Text(agreementAttr)
                .font(.system(size: rpxSp(26)))
                .lineSpacing(rpx(12))
                .fixedSize(horizontal: false, vertical: true)
                .environment(\.openURL, OpenURLAction { url in
                    if url.scheme == "ppx", url.host == "agreement", let type = url.pathComponents.last {
                        router.push(.agreement(type: type))
                        return .handled
                    }
                    return .systemAction
                })
        }
    }

    private var agreementAttr: AttributedString {
        let normal = Color(hex: 0xFF999999)
        var s = AttributedString(t["agreeText"] + " ")
        s.foregroundColor = normal
        var ua = AttributedString(t["userAgreement"])
        ua.foregroundColor = Color(hex: 0xFF5EA1FF)
        ua.link = URL(string: "ppx://agreement/1")
        s += ua
        var and = AttributedString(" " + t["andText"] + " ")
        and.foregroundColor = normal
        s += and
        var pp = AttributedString(t["privacyPolicy"])
        pp.foregroundColor = Color(hex: 0xFF5EA1FF)
        pp.link = URL(string: "ppx://agreement/2")
        s += pp
        return s
    }

    private var bindPhoneView: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                Button(action: { showBindPhone = false }) {
                    Text("←").font(.system(size: 20)).foregroundColor(TextMain).frame(width: 40, height: 44)
                }.buttonStyle(.plain)
                Text(t["bindPhoneTitle"]).font(.system(size: 16, weight: .bold)).foregroundColor(TextMain).frame(maxWidth: .infinity)
                Spacer().frame(width: 20)
            }
            .padding(16)

            VStack(alignment: .leading, spacing: 0) {
                Text(t["bindPhoneTip"]).font(.system(size: 12)).foregroundColor(TextSub)
                Spacer().frame(height: 16)
                AppTextField(text: BoundStr($bindPhone, max: 11), placeholder: t["phonePlaceholder"], height: 48, keyboard: .phonePad)
                Spacer().frame(height: 10)
                HStack(spacing: 0) {
                    AppTextField(text: BoundStr($bindCode, max: 6), placeholder: t["codePlaceholder"], height: 48, keyboard: .numberPad)
                    Button(action: { sendBindCode() }) {
                        Text(countdown > 0 ? "\(countdown)s" : t["getCode"])
                            .font(.system(size: 12))
                            .foregroundColor(countdown > 0 ? TextSub : Primary)
                            .padding(.leading, 10)
                    }.buttonStyle(.plain)
                }
                PrimaryButton(t["nextStep"], loading: bindSubmitting, action: submitBind).padding(.top, 20)
            }
            .padding(.horizontal, 28)
            Spacer()
        }
        .padding(.top, safeAreaTop)
        .background(Color.white.ignoresSafeArea())
    }

    private func sendCode(_ type: Int) {
        guard phone.range(of: "^1[3-9]\\d{9}$", options: .regularExpression) != nil else {
            toast(t["phoneFormatError"]); return
        }
        if countdown > 0 || codeSending { return }
        codeSending = true
        Task {
            do {
                _ = try await Api.getPhoneCode(phone, type)
                countdown = 60
                toast(t["codeSent"])
                startCountdown()
            } catch { toast(error.apiMessage) }
            codeSending = false
        }
    }

    private func sendBindCode() {
        if countdown > 0 || codeSending { return }
        guard bindPhone.range(of: "^1[3-9]\\d{9}$", options: .regularExpression) != nil else {
            toast(t["phoneFormatError"]); return
        }
        codeSending = true
        Task {
            do {
                _ = try await Api.getPhoneCode(bindPhone, 4)
                countdown = 60
                toast(t["codeSent"])
                startCountdown()
            } catch { toast(error.apiMessage) }
            codeSending = false
        }
    }

    private func startCountdown() {
        Task {
            while countdown > 0 {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                countdown -= 1
            }
        }
    }

    private func doSmsLogin() {
        if !agree { toast(t["agreeFirst"]); return }
        guard phone.range(of: "^1[3-9]\\d{9}$", options: .regularExpression) != nil else {
            toast(t["phoneFormatError"]); return
        }
        if smsCode.isEmpty { toast(t["codeRequired"]); return }
        Task {
            loading = true
            do {
                let res = try await Api.phoneLogin(phone, smsCode, Store.pushRegistrationId)
                let token = asJO(res)?.str("tokenValue") ?? ""
                if !token.isEmpty { Store.token = token }
                await afterLogin()
            } catch { toast(error.apiMessage) }
            loading = false
        }
    }

    private func doPasswordLogin() {
        if !agree { toast(t["agreeFirst"]); return }
        if account.isEmpty { toast(t["accountRequired"]); return }
        if loginPwd.isEmpty { toast(t["passwordRequired"]); return }
        Task {
            loading = true
            do {
                let res = try await Api.pwdLogin(account, loginPwd, Store.pushRegistrationId)
                let token = asJO(res)?.str("tokenValue") ?? ""
                if !token.isEmpty { Store.token = token }
                await afterLogin()
            } catch { toast(error.apiMessage) }
            loading = false
        }
    }

    private func handleWechatCode(_ code: String) {
        Task {
            do {
                let res = try await Api.appWeixinLogin(code, Store.pushRegistrationId)
                let token = asJO(res)?.str("tokenValue") ?? ""
                if token.isEmpty { wechatLoading = false; return }
                Store.token = token
                let data = try await Api.getUser()
                let obj = asJO(data)
                if let obj = obj, !obj.str("phone").isEmpty {
                    Store.saveUser(obj)
                    toast(t["loginSuccess"])
                    router.toHome()
                } else {
                    Store.saveUser(nil)
                    showBindPhone = true
                }
            } catch { toast(error.apiMessage) }
            wechatLoading = false
        }
    }

    private func afterLogin() async {
        do {
            let data = try await Api.getUser()
            let obj = asJO(data)
            Store.saveUser((obj != nil && !(obj!.str("phone").isEmpty)) ? obj : nil)
            toast(t["loginSuccess"])
            router.toHome()
        } catch { toast(error.apiMessage) }
    }

    private func submitBind() {
        guard bindPhone.range(of: "^1[3-9]\\d{9}$", options: .regularExpression) != nil else {
            toast(t["phoneFormatError"]); return
        }
        if bindCode.isEmpty { toast(t["codeRequired"]); return }
        if bindSubmitting { return }
        bindSubmitting = true
        Task {
            do {
                _ = try await Api.appBindPhone(bindPhone, bindCode)
                showBindPhone = false
                await afterLogin()
            } catch { toast(error.apiMessage) }
            bindSubmitting = false
        }
    }
}

/// 把 String Binding 包装成带长度限制的 Binding（避免每个输入框手写截断）
func BoundStr(_ binding: Binding<String>, max: Int) -> Binding<String> {
    Binding(get: { binding.wrappedValue }, set: { v in
        binding.wrappedValue = v.count > max ? String(v.prefix(max)) : v
    })
}

// MARK: - 找回 / 修改密码

struct LoginEditScreen: View {
    @EnvironmentObject var router: Router
    private let t = T("editPass")
    @State private var phone = ""
    @State private var captcha = ""
    @State private var newPwd = ""
    @State private var confirmPwd = ""
    @State private var countdown = 0
    @State private var codeSending = false
    @State private var submitting = false

    private var level: Int {
        if newPwd.isEmpty { return 0 }
        if newPwd.count < 6 { return 1 }
        let hasLetter = newPwd.rangeOfCharacter(from: .letters) != nil
        let hasDigit = newPwd.rangeOfCharacter(from: .decimalDigits) != nil
        if hasLetter && hasDigit {
            let hasUpper = newPwd.rangeOfCharacter(from: .uppercaseLetters) != nil
            let hasLower = newPwd.rangeOfCharacter(from: .lowercaseLetters) != nil
            let hasSymbol = newPwd.rangeOfCharacter(from: CharacterSet.alphanumerics.inverted) != nil
            if newPwd.count >= 12 || hasSymbol { return 3 }
            return (hasUpper && hasLower) ? 2 : 2
        }
        return 1
    }
    private var mismatch: Bool { !confirmPwd.isEmpty && newPwd != confirmPwd }
    private var canSubmit: Bool {
        phone.range(of: "^1[3-9]\\d{9}$", options: .regularExpression) != nil && captcha.count == 6 &&
        newPwd.count >= 6 && newPwd.count <= 20 && newPwd == confirmPwd && !submitting
    }

    var body: some View {
        AppPage(title: t["resetPasswordTitle"], onBack: { router.back() }) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text(t["resetPasswordTitle"]).font(.system(size: 20, weight: .bold)).foregroundColor(TextMain)
                    Text(t["resetPasswordSubtitle"]).font(.system(size: 12)).foregroundColor(TextSub)
                        .padding(.top, 6).padding(.bottom, 20)

                    VStack(spacing: 0) {
                        AppTextField(text: BoundStr($phone, max: 11), placeholder: t["phonePlaceholder"], height: 46, keyboard: .phonePad)
                        Spacer().frame(height: 10)
                        HStack(spacing: 0) {
                            AppTextField(text: BoundStr($captcha, max: 6), placeholder: t["codePlaceholder"], height: 46, keyboard: .numberPad)
                            Button(action: sendCode) {
                                Text(countdown > 0 ? "\(countdown)s" : t["getCode"])
                                    .font(.system(size: 12)).foregroundColor(countdown > 0 ? TextSub : Primary)
                                    .padding(.leading, 10)
                            }.buttonStyle(.plain)
                        }
                        Spacer().frame(height: 10)
                        AppTextField(text: BoundStr($newPwd, max: 20), placeholder: t["newPasswordPlaceholder"], height: 46, secure: true)

                        if !newPwd.isEmpty {
                            HStack(spacing: 4) {
                                ForEach(0..<3, id: \.self) { index in
                                    RoundedRectangle(cornerRadius: 2)
                                        .fill(level > index ? Primary : Color(hex: 0xFFE5E5E5))
                                        .frame(height: 3)
                                }
                                Text([t["strengthWeak"], t["strengthMedium"], t["strengthStrong"]].indices.contains(level - 1) ? [t["strengthWeak"], t["strengthMedium"], t["strengthStrong"]][level - 1] : "")
                                    .font(.system(size: 10)).foregroundColor(TextSub).padding(.leading, 8)
                            }
                            .padding(.top, 8)
                        }

                        Spacer().frame(height: 10)
                        AppTextField(text: BoundStr($confirmPwd, max: 20), placeholder: t["confirmPasswordPlaceholder"], height: 46, secure: true)
                        if mismatch {
                            Text(t["passwordMismatch"]).font(.system(size: 11)).foregroundColor(Danger).padding(.top, 6)
                        }
                        PrimaryButton(submitting ? t["submitting"] : t["confirmModify"], enabled: canSubmit, loading: submitting, action: submit)
                            .padding(.top, 18)
                    }
                    .padding(16)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))

                    Text(t["passwordRuleTip"]).font(.system(size: 11)).foregroundColor(TextSub).padding(.top, 16)
                }
                .padding(20)
            }
        }
    }

    private func sendCode() {
        if countdown > 0 || codeSending { return }
        guard phone.range(of: "^1[3-9]\\d{9}$", options: .regularExpression) != nil else {
            toast(t["phoneInvalid"]); return
        }
        codeSending = true
        Task {
            do {
                _ = try await Api.getPhoneCode(phone, 3)
                countdown = 60
                toast(t["codeSent"])
                startCountdown()
            } catch { toast(error.apiMessage) }
            codeSending = false
        }
    }

    private func startCountdown() {
        Task {
            while countdown > 0 {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                countdown -= 1
            }
        }
    }

    private func submit() {
        if newPwd.range(of: "^(?=.*[a-z])(?=.*[A-Z])(?=.*\\d).{8,}$", options: .regularExpression) == nil {
            toast(t["passwordRuleError"]); return
        }
        Task {
            submitting = true
            do {
                _ = try await Api.appPhoneEditPwd(["phone": phone, "captcha": captcha, "newPassword": newPwd])
                toast(t["passwordModifySuccess"])
                router.back()
            } catch { toast(error.apiMessage) }
            submitting = false
        }
    }
}

// MARK: - 协议 / 网页

struct WebViewScreen: View {
    @EnvironmentObject var router: Router
    let url: String
    var title: String = ""

    var body: some View {
        AppPage(title: title.isEmpty ? "详情" : title, onBack: { router.back() }, background: Color.white) {
            WebView(urlString: url).ignoresSafeArea(edges: .bottom)
        }
    }
}

struct AgreementScreen: View {
    let type: String
    private let t = T("appLogin")
    var body: some View {
        WebViewScreen(url: type == "2" ? PRIVACY_POLICY : USER_AGREEMENT,
                      title: type == "2" ? t["privacyPolicy"] : t["userAgreement"])
    }
}

struct FeedbackScreen: View {
    private let t = T("setting")
    var body: some View {
        WebViewScreen(url: FEEDBACK_URL, title: t["feedback"])
    }
}

// MARK: - 桥接页

struct BridgeScreen: View {
    @EnvironmentObject var router: Router
    let q: String

    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()
            Text("加载中…").font(.system(size: 13)).foregroundColor(TextSub)
        }
        .task {
            let decoded = q.removingPercentEncoding ?? q
            if let route = resolveScan(decoded) {
                if case .washService = route {
                    router.reset(route)
                } else {
                    router.toHome()
                }
            } else {
                router.toHome()
            }
        }
    }
}