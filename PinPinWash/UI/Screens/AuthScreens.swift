import SwiftUI
import PhotosUI

func appVersion() -> String {
    (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "1.0.3"
}

private func formatCacheSize(_ bytes: Int64) -> String {
    if bytes < 1024 { return "\(bytes)B" }
    if bytes < 1024 * 1024 { return String(format: "%.2fKB", Double(bytes) / 1024.0) }
    return String(format: "%.2fMB", Double(bytes) / (1024.0 * 1024.0))
}

// MARK: - 实名认证

struct AuthScreen: View {
    @EnvironmentObject var router: Router
    private let t = T("auth")
    @State private var realName = ""
    @State private var idCardNo = ""
    @State private var front = ""
    @State private var back = ""
    @State private var agreed = false
    @State private var submitting = false
    @State private var uploading = ""
    @State private var preview = ""
    @State private var frontItem: PhotosPickerItem?
    @State private var backItem: PhotosPickerItem?

    private var canSubmit: Bool {
        !realName.trimmingCharacters(in: .whitespaces).isEmpty && !idCardNo.isEmpty && !front.isEmpty && !back.isEmpty && agreed && !submitting
    }

    var body: some View {
        ZStack {
            AppPage(title: t["title"], onBack: { router.back() }, background: PageBg) {
                ScrollView {
                    VStack(spacing: 0) {
                        HStack(spacing: 0) {
                            Text("🔒").font(.system(size: 22))
                            VStack(alignment: .leading, spacing: 0) {
                                Text(t["tipTitle"]).font(.system(size: 14, weight: .bold)).foregroundColor(TextMain)
                                Text(t["tipDesc"]).font(.system(size: 11)).foregroundColor(TextSub).padding(.top, 3)
                            }.padding(.leading, 10)
                            Spacer()
                        }
                        .padding(14)
                        .background(Color(hex: 0xFFEAF2FF))
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                        VStack(alignment: .leading, spacing: 0) {
                            Text(t["realName"]).font(.system(size: 12)).foregroundColor(TextSub)
                            AppTextField(text: BoundStr($realName, max: 20), placeholder: t["realNamePlaceholder"], height: 46, fontSize: 14)
                            Spacer().frame(height: 10)
                            Text(t["idCardNo"]).font(.system(size: 12)).foregroundColor(TextSub)
                            AppTextField(text: BoundStr($idCardNo, max: 18), placeholder: t["idCardPlaceholder"], height: 46, fontSize: 14)
                        }
                        .padding(14)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .padding(.top, 12)

                        Text(t["uploadIdCardTitle"]).font(.system(size: 14, weight: .bold)).foregroundColor(TextMain)
                            .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 16).padding(.bottom, 10)

                        HStack(spacing: 12) {
                            uploadBox(title: t["idCardFront"], hint: t["uploadFrontHint"], url: front, uploading: uploading == "front",
                                      onPick: { frontItem = nil; showPhotoPicker = "front" }) {
                                front = ""
                            }
                            uploadBox(title: t["idCardBack"], hint: t["uploadBackHint"], url: back, uploading: uploading == "back",
                                      onPick: { backItem = nil; showPhotoPicker = "back" }) {
                                back = ""
                            }
                        }

                        Text(t["uploadNotice"]).font(.system(size: 10)).foregroundColor(TextSub)
                            .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 8)

                        HStack(spacing: 6) {
                            Button(action: { agreed.toggle() }) {
                                ZStack {
                                    Circle().fill(agreed ? Primary : Color.white).frame(width: 18, height: 18)
                                        .overlay(Circle().stroke(agreed ? Primary : Color(hex: 0xFFCCCCCC), lineWidth: 1))
                                    if agreed { Text("✓").foregroundColor(.white).font(.system(size: 11)) }
                                }
                            }.buttonStyle(.plain)
                            Text("\(t["agreeText"]) \(t["authAgreement"])").font(.system(size: 11)).foregroundColor(TextSub)
                            Spacer()
                        }.padding(.top, 18)

                        PrimaryButton(submitting ? t["submitting"] : t["submitAuth"], enabled: canSubmit, loading: submitting, action: submit)
                            .padding(.top, 20)
                        Spacer().frame(height: 20)
                    }
                    .padding(14)
                }
            }

            if !preview.isEmpty {
                ZStack {
                    Color.black.opacity(0.4).ignoresSafeArea().onTapGesture { preview = "" }
                    VStack(spacing: 12) {
                        Text(t["uploadIdCardTitle"]).font(.system(size: 16, weight: .bold)).foregroundColor(TextMain)
                        NetImage(preview, contentMode: .fit).frame(height: 200).frame(maxWidth: .infinity)
                        Button(action: { preview = "" }) {
                            Text(t["tip"]).font(.system(size: 15)).foregroundColor(Primary).frame(maxWidth: .infinity).frame(height: 40)
                        }.buttonStyle(.plain)
                    }
                    .padding(18)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .padding(.horizontal, 30)
                }.zIndex(800)
            }
        }
        .photosPicker(isPresented: photoPickerBinding, selection: pickerBinding, matching: .images)
        .task {
            if let data = try? await Api.getMyAuth(), let obj = asJO(data) {
                if obj.int("status") != 0 || !obj.str("realName").isEmpty {
                    realName = obj.str("realName")
                    idCardNo = obj.str("idCardNo")
                    front = obj.str("idCardFrontImg")
                    back = obj.str("idCardBackImg")
                }
            }
        }
    }

    @State private var showPhotoPicker: String? = nil

    private var photoPickerBinding: Binding<Bool> {
        Binding(get: { showPhotoPicker != nil }, set: { if !$0 { showPhotoPicker = nil } })
    }

    private var pickerBinding: Binding<PhotosPickerItem?> {
        Binding(get: {
            showPhotoPicker == "front" ? frontItem : (showPhotoPicker == "back" ? backItem : nil)
        }, set: { item in
            guard let item = item, let target = showPhotoPicker else { return }
            if target == "front" { frontItem = item } else { backItem = item }
            upload(item, target: target)
        })
    }

    private func uploadBox(title: String, hint: String, url: String, uploading: Bool, onPick: @escaping () -> Void, onDelete: @escaping () -> Void) -> some View {
        ZStack(alignment: .topTrailing) {
            if !url.isEmpty {
                NetImage(url)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
                    .contentShape(Rectangle())
                    .onTapGesture { preview = url }
                Button(action: onDelete) {
                    Text("×").foregroundColor(.white).font(.system(size: 13))
                        .frame(width: 20, height: 20).background(Color.black.opacity(0.6)).clipShape(Circle())
                }.buttonStyle(.plain).padding(4)
            } else {
                Button(action: onPick) {
                    VStack(spacing: 0) {
                        Text("📷").font(.system(size: 24))
                        Text(title).font(.system(size: 12)).foregroundColor(TextMain).padding(.top, 4)
                        Text(hint).font(.system(size: 9)).foregroundColor(TextSub).padding(.top, 2).multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }.buttonStyle(.plain)
            }
            if uploading {
                Color.black.opacity(0.4)
                Text(t["uploading"]).foregroundColor(.white).font(.system(size: 12)).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 120)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color(hex: 0xFFE5E5E5), lineWidth: 1))
    }

    private func upload(_ item: PhotosPickerItem, target: String) {
        Task {
            uploading = target
            if let data = try? await item.loadTransferable(type: Data.self) {
                let name = "\(Int(Date().timeIntervalSince1970 * 1000)).jpg"
                if let res = try? await Api.getOss(name), let url = asJO(res)?.str("url"), !url.isEmpty,
                   await Http.putBinary(url, data) {
                    let clean = url.components(separatedBy: "?").first ?? url
                    if target == "front" { front = clean } else { back = clean }
                } else {
                    toast("上传失败")
                }
            }
            uploading = ""
        }
    }

    private func submit() {
        if realName.trimmingCharacters(in: .whitespaces).isEmpty { toast(t["nameRequired"]); return }
        let reg = "^[1-9]\\d{5}(18|19|20)\\d{2}((0[1-9])|(1[0-2]))(([0-2][1-9])|10|20|30|31)\\d{3}[0-9Xx]$"
        if idCardNo.range(of: reg, options: .regularExpression) == nil { toast(t["idCardInvalid"]); return }
        if front.isEmpty { toast(t["frontImgRequired"]); return }
        if back.isEmpty { toast(t["backImgRequired"]); return }
        if !agreed { toast(t["agreeRequired"]); return }
        if submitting { return }
        Task {
            submitting = true
            do {
                _ = try await Api.addMyAuth([
                    "realName": realName.trimmingCharacters(in: .whitespaces),
                    "idCardNo": idCardNo.trimmingCharacters(in: .whitespaces),
                    "idCardFrontImg": front,
                    "idCardBackImg": back
                ])
                submitting = false
                toast(t["authSuccess"])
                router.back()
            } catch {
                submitting = false
                toast(error.apiMessage)
            }
        }
    }
}

// MARK: - 设置

struct SettingsScreen: View {
    @EnvironmentObject var router: Router
    private let t = T("setting")
    @State private var settings: JO = Store.settings()
    @State private var cacheSize = "0KB"
    @State private var showLang = false
    @State private var showLogout = false
    @State private var showCancel = false
    @State private var showVerify = false
    @State private var versionTip = false

    private let langList: [(String, String)] = [
        ("简体中文", "zh"), ("English", "en"), ("اللغة العربية", "ar"), ("French", "fr"), ("русский язык", "ru")
    ]

    private var phone: String { Store.user()?.str("phone") ?? "" }

    var body: some View {
        ZStack {
            AppPage(title: t["title"], onBack: { router.back() }, background: PageBg) {
                ScrollView {
                    VStack(spacing: 0) {
                        SectionCard(title: t["accountSecurity"]) {
                            SettingItem(label: t["bindPhone"], value: phone, onClick: {})
                            SettingItem(label: t["modifyPassword"], onClick: { router.push(.loginEdit) })
                        }
                        SectionCard(title: t["generalSettings"]) {
                            SettingSwitchRow(label: t["messageNotify"], checked: settings.bool("notify", def: true)) { checked in
                                update { $0["notify"] = checked }
                            }
                            SettingSwitchRow(label: t["personalizedRecommend"], checked: settings["personalized"] != nil ? settings.bool("personalized", def: true) : settings.bool("personalizedRecommend", def: true)) { checked in
                                update { $0["personalized"] = checked }
                                toast(checked ? t["recommendOpened"] : t["recommendClosed"])
                            }
                            let currentCode = settings.str("code").isEmpty ? "zh" : settings.str("code")
                            SettingItem(label: t["languageSettings"], value: langList.first(where: { $0.1 == currentCode })?.0 ?? "简体中文", onClick: { showLang = true })
                            SettingItem(label: t["clearCache"], value: cacheSize, onClick: {
                                Store.clearCache()
                                cacheSize = "0KB"
                                toast(t["cacheCleared"])
                            })
                        }
                        SectionCard(title: t["privacyAgreement"]) {
                            SettingItem(label: t["privacyPolicy"], onClick: { router.push(.agreement(type: "2")) })
                            SettingItem(label: t["userAgreement"], onClick: { router.push(.agreement(type: "1")) })
                        }
                        SectionCard(title: t["about"]) {
                            SettingItem(label: t["feedback"], onClick: { router.push(.feedback) })
                            SettingItem(label: t["versionInfo"], value: "v\(appVersion())", onClick: { versionTip = true })
                        }

                        Button(action: { showCancel = true }) {
                            Text(t["cancelAccount"]).font(.system(size: 14)).foregroundColor(TextSub)
                                .frame(maxWidth: .infinity).padding(.vertical, 12)
                                .background(Color.white).clipShape(RoundedRectangle(cornerRadius: 22))
                        }.buttonStyle(.plain)
                        .padding(.horizontal, 14).padding(.vertical, 8)

                        Button(action: { showLogout = true }) {
                            Text(t["logout"]).font(.system(size: 14)).foregroundColor(Danger)
                                .frame(maxWidth: .infinity).padding(.vertical, 12)
                                .background(Color.white).clipShape(RoundedRectangle(cornerRadius: 22))
                        }.buttonStyle(.plain)
                        .padding(.horizontal, 14).padding(.vertical, 4)

                        Text("\(t["copyright"]) v\(appVersion())")
                            .font(.system(size: 10)).foregroundColor(TextSub)
                            .frame(maxWidth: .infinity).padding(.vertical, 20)
                    }
                    .padding(.bottom, safeAreaBottom)
                }
            }

            if showLang {
                ZStack(alignment: .bottom) {
                    Color.black.opacity(0.4).ignoresSafeArea().onTapGesture { showLang = false }
                    VStack(spacing: 0) {
                        Text(t["selectLanguage"]).font(.system(size: rpxSp(30), weight: .semibold)).foregroundColor(Color(hex: 0xFF333333))
                            .frame(maxWidth: .infinity).padding(.vertical, rpx(20)).padding(.top, rpx(20))
                        Rectangle().fill(Color(hex: 0xFFF0F0F0)).frame(height: 0.5)
                        ForEach(Array(langList.enumerated()), id: \.offset) { _, item in
                            let active = (settings.str("code").isEmpty ? "zh" : settings.str("code")) == item.1
                            Button(action: {
                                update { $0["code"] = item.1 }
                                Store.lang = item.1
                                showLang = false
                                toast(item.0)
                            }) {
                                Text(item.0)
                                    .font(.system(size: rpxSp(28), weight: active ? .medium : .regular))
                                    .foregroundColor(active ? Primary : Color(hex: 0xFF333333))
                                    .frame(maxWidth: .infinity).padding(.vertical, rpx(32))
                            }.buttonStyle(.plain)
                            Rectangle().fill(Color(hex: 0xFFF5F5F5)).frame(height: 0.5)
                        }
                        Spacer().frame(height: rpx(20))
                        Button(action: { showLang = false }) {
                            Text(t["cancel"]).font(.system(size: rpxSp(28))).foregroundColor(Color(hex: 0xFF999999))
                                .frame(maxWidth: .infinity).padding(.vertical, rpx(32))
                        }.buttonStyle(.plain).background(Color(hex: 0xFFF5F7FA))
                        Spacer().frame(height: rpx(20) + safeAreaBottom)
                    }
                    .background(Color.white)
                    .clipShape(TopRoundedShape(radius: rpx(24)))
                }
                .ignoresSafeArea(edges: .bottom)
                .zIndex(800)
            }

            ConfirmDialog(show: showLogout, title: t["tip"], message: t["confirmLogout"], onConfirm: logout, onDismiss: { showLogout = false })
            ConfirmDialog(show: showCancel, title: t["tip"], message: t["cancelAccountTip"], confirmText: t["confirmCancel"], cancelText: t["cancel"],
                          onConfirm: { showCancel = false; showVerify = true }, onDismiss: { showCancel = false })
            ConfirmDialog(show: versionTip, title: t["versionTitle"], message: "\(t["alreadyLatestVersion"])v\(appVersion())", showCancel: false,
                          onConfirm: { versionTip = false }, onDismiss: { versionTip = false })
            if showVerify {
                VerifyCodeDialog(title: t["smsVerify"], tip: "\(t["codeSentTo"])\(phone)",
                                 onSend: { _ = try? await Api.cancleSend() },
                                 onDismiss: { showVerify = false }) { code in
                    _ = try await Api.cancleAccount(code)
                    showVerify = false
                    Store.clearSession()
                    toast(t["accountCanceled"])
                    router.toLogin()
                }
            }
        }
        .task { cacheSize = formatCacheSize(Store.cacheSizeBytes()) }
    }

    private func update(_ block: (inout JO) -> Void) {
        var obj = settings
        block(&obj)
        settings = obj
        Store.saveSettings(obj)
    }

    private func logout() {
        showLogout = false
        Task {
            _ = try? await Api.loginOut()
            Store.clearSession()
            toast(t["loggedOut"])
            router.toLogin()
        }
    }
}

struct SectionCard<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title).font(.system(size: 12)).foregroundColor(TextSub).padding(.leading, 4).padding(.bottom, 6)
            VStack(spacing: 0) { content() }
                .frame(maxWidth: .infinity)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .padding(.horizontal, 14).padding(.vertical, 6)
    }
}

struct SettingItem: View {
    let label: String
    var value: String = ""
    let onClick: () -> Void
    var body: some View {
        VStack(spacing: 0) {
            Button(action: onClick) {
                HStack(spacing: 0) {
                    Text(label).font(.system(size: 14)).foregroundColor(TextMain)
                    Spacer()
                    if !value.isEmpty {
                        Text(value).font(.system(size: 12)).foregroundColor(TextSub).padding(.trailing, 4)
                    }
                    Text("›").font(.system(size: 16)).foregroundColor(TextSub)
                }
                .padding(.horizontal, 14).padding(.vertical, 14)
            }.buttonStyle(.plain)
            Rectangle().fill(DividerColor).frame(height: 0.5).padding(.leading, 14)
        }
    }
}

private struct SettingSwitchRow: View {
    let label: String
    let checked: Bool
    let onChange: (Bool) -> Void
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                Text(label).font(.system(size: 14)).foregroundColor(TextMain)
                Spacer()
                Toggle("", isOn: Binding(get: { checked }, set: { onChange($0) }))
                    .labelsHidden().tint(Primary)
            }
            .padding(.horizontal, 14).padding(.vertical, 8)
            Rectangle().fill(DividerColor).frame(height: 0.5).padding(.leading, 14)
        }
    }
}

struct VerifyCodeDialog: View {
    let title: String
    let tip: String
    let onSend: () async throws -> Void
    let onDismiss: () -> Void
    let onConfirm: (String) async throws -> Void
    private let t = T("setting")
    @State private var code = ""
    @State private var countdown = 0
    @State private var sending = false
    @State private var submitting = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.4).ignoresSafeArea().onTapGesture { onDismiss() }
            VStack(alignment: .leading, spacing: 0) {
                Text(title).font(.system(size: 17, weight: .bold)).foregroundColor(TextMain)
                Text(tip).font(.system(size: 12)).foregroundColor(TextSub).padding(.top, 10)
                AppTextField(text: BoundStr($code, max: 6), placeholder: "", height: 46, fontSize: 14, keyboard: .numberPad)
                    .padding(.top, 10)
                HStack(spacing: 0) {
                    Spacer()
                    Button(action: send) {
                        Text(countdown > 0 ? "\(countdown)s" : "获取验证码")
                            .font(.system(size: 12))
                            .foregroundColor(countdown == 0 && !sending ? Primary : TextSub)
                    }.buttonStyle(.plain)
                    .disabled(countdown > 0 || sending)
                }.padding(.top, 8)
                HStack(spacing: 0) {
                    Spacer()
                    Button(action: onDismiss) {
                        Text(t["cancel"]).font(.system(size: 15)).foregroundColor(TextSub).padding(8)
                    }.buttonStyle(.plain)
                    Button(action: confirm) {
                        Text("确定").font(.system(size: 15)).foregroundColor(submitting ? TextSub : Primary).padding(8)
                    }.buttonStyle(.plain).disabled(submitting)
                }.padding(.top, 10)
            }
            .padding(20)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .padding(.horizontal, 36)
        }.zIndex(900)
    }

    private func send() {
        if sending || countdown > 0 { return }
        sending = true
        Task {
            do {
                try await onSend()
                sending = false
                countdown = 60
                toast(t["codeSent"])
                startCountdown()
            } catch {
                sending = false
                toast(error.apiMessage.isEmpty ? t["codeSendFailed"] : error.apiMessage)
            }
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

    private func confirm() {
        if code.count < 6 { toast(t["pleaseInputFullCode"]); return }
        if submitting { return }
        submitting = true
        Task {
            do {
                try await onConfirm(code)
                submitting = false
            } catch {
                submitting = false
                toast(error.apiMessage.isEmpty ? "操作失败" : error.apiMessage)
            }
        }
    }
}