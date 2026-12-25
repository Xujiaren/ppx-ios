import SwiftUI
import PhotosUI
import UIKit

/// 商家在线客服（对应 uniapp subPages/goods/customer.vue，Android 实现见 CustomerChatScreen.kt）
struct CustomerScreen: View {
    @EnvironmentObject var router: Router
    let merchantId: String
    @State private var messages: [ChatMsg] = []
    @State private var input = ""
    @State private var showQuick = false
    @State private var loading = true
    @State private var tip: String?
    @State private var targetId = ""
    @State private var previewUrl: String?
    @State private var photoItem: PhotosPickerItem?
    @State private var showPhotoPicker = false

    private let quickPhrases = [
        "请问我的订单什么时候发货？",
        "商品有质量问题怎么办？",
        "可以修改收货地址吗？",
        "支持七天无理由退换吗？",
        "发什么快递？",
        "转人工",
        "退出人工"
    ]

    var body: some View {
        ZStack {
            AppPage(title: "客服", onBack: { router.back() }, background: Color(hex: 0xFFF5F7FA)) {
                VStack(spacing: 0) {
                    ScrollViewReader { proxy in
                        ScrollView {
                            LazyVStack(spacing: 0) {
                                ForEach(messages) { msg in
                                    MessageRowView(msg: msg) { url in previewUrl = url }
                                        .id(msg.id)
                                        .padding(.bottom, rpx(32))
                                }
                            }
                            .padding(rpx(24))
                        }
                        .scrollDismissesKeyboard(.interactively)
                        .onChange(of: messages.count) { _ in
                            if let last = messages.last {
                                withAnimation(.easeOut(duration: 0.2)) { proxy.scrollTo(last.id, anchor: .bottom) }
                            }
                        }
                    }

                    if showQuick {
                        VStack(spacing: 0) {
                            Rectangle().fill(DividerColor).frame(height: 0.5)
                            HStack(spacing: 0) {
                                Text("常用语").font(.system(size: rpxSp(26))).foregroundColor(TextMain)
                                Spacer()
                                Text("收起").font(.system(size: rpxSp(24))).foregroundColor(TextSub)
                                    .contentShape(Rectangle())
                                    .onTapGesture { showQuick = false }
                            }.padding(.horizontal, rpx(24)).padding(.vertical, rpx(20))
                            FlowLayout(spacing: rpx(16)) {
                                ForEach(quickPhrases, id: \.self) { phrase in
                                    Text(phrase).font(.system(size: rpxSp(26))).foregroundColor(TextMain)
                                        .padding(.horizontal, rpx(24)).padding(.vertical, rpx(16))
                                        .background(Color(hex: 0xFFF5F7FA))
                                        .clipShape(RoundedRectangle(cornerRadius: rpx(32)))
                                        .contentShape(Rectangle())
                                        .onTapGesture { sendText(phrase) }
                                }
                            }
                            .padding(.leading, rpx(24)).padding(.trailing, rpx(24)).padding(.bottom, rpx(16))
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .background(Color.white)
                    }

                    // 底部输入栏
                    VStack(spacing: 0) {
                        Rectangle().fill(DividerColor).frame(height: 0.5)
                        HStack(alignment: .bottom, spacing: rpx(12)) {
                            Button(action: { showQuick.toggle() }) {
                                Text("☰").font(.system(size: rpxSp(36))).foregroundColor(TextMain)
                                    .frame(width: rpx(64), height: rpx(64))
                                    .contentShape(Rectangle())
                            }.buttonStyle(.plain)

                            ZStack(alignment: .topLeading) {
                                if input.isEmpty {
                                    Text("请输入您的问题...").font(.system(size: rpxSp(28))).foregroundColor(TextLight)
                                        .padding(.top, rpx(14)).padding(.leading, rpx(24))
                                }
                                TextEditor(text: Binding(get: { input }, set: { input = String($0.prefix(500)) }))
                                    .font(.system(size: rpxSp(28)))
                                    .foregroundColor(TextMain)
                                    .lineSpacing(rpx(14))
                                    .scrollContentBackground(.hidden)
                                    .padding(.horizontal, rpx(18)).padding(.vertical, rpx(8))
                                    .frame(minHeight: rpx(64), maxHeight: rpx(160))
                            }
                            .background(Color(hex: 0xFFF5F7FA))
                            .clipShape(RoundedRectangle(cornerRadius: rpx(32)))
                            .padding(.vertical, 0)

                            PhotosPicker(selection: $photoItem, matching: .images) {
                                NetImage("/static/choosePic.png", contentMode: .fit)
                                    .frame(width: rpx(48), height: rpx(48))
                            }
                            .frame(width: rpx(64), height: rpx(64))
                            .onChange(of: photoItem) { item in
                                if let item = item { pickImage(item) }
                            }

                            Button(action: { sendText(input) }) {
                                Text("发送").font(.system(size: rpxSp(28))).foregroundColor(.white)
                                    .padding(.horizontal, rpx(32)).frame(height: rpx(64))
                                    .background(input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? Color(hex: 0xFFD9E6F5) : Primary)
                                    .clipShape(RoundedRectangle(cornerRadius: rpx(32)))
                            }.buttonStyle(.plain)
                        }
                        .padding(.horizontal, rpx(20)).padding(.vertical, rpx(16))
                        .background(Color.white)
                    }
                }
            }

            LoadingDialog(show: loading)

            ConfirmDialog(show: tip != nil, title: "提示", message: tip ?? "", onConfirm: {
                tip = nil
                router.back()
            }, onDismiss: {
                tip = nil
                router.back()
            })

            if let url = previewUrl {
                ZStack {
                    Color.black.ignoresSafeArea().onTapGesture { previewUrl = nil }
                    NetImage(url, contentMode: .fit).padding(.horizontal, 20)
                }
                .zIndex(980)
            }
        }
        .task(id: merchantId) { await setup() }
        .onDisappear {
            ImService.onNewMessages = nil
        }
    }

    private func setup() async {
        loading = true
        async let startReq = try? await Api.customerStart(merchantId)
        async let cfgReq = try? await Api.getCustomerConfig()
        let start = asJO(await startReq)
        let cfg = asJO(await cfgReq)
        let imUserId = start?.str("imUserId") ?? ""
        let userSig = start?.str("userSig") ?? ""
        let appId = Int(cfg?.str("sdkAppId") ?? "") ?? (cfg?.int("sdkAppId") ?? 0)
        let agents = cfg?.arr("csAgents") ?? []
        let adminUserId = cfg?.str("adminUserId") ?? ""

        let agentId = agents.first(where: { !$0.str("imUserId").isEmpty })?.str("imUserId")
            ?? agents.first(where: { !$0.str("userId").isEmpty })?.str("userId")
            ?? adminUserId

        if imUserId.isEmpty || userSig.isEmpty {
            loading = false
            toast("连接客服失败")
            return
        }
        if !ImService.ensureInit(appId: appId) {
            loading = false
            toast("连接客服失败")
            return
        }
        let logged: Bool = await withCheckedContinuation { cont in
            ImService.login(userId: imUserId, userSig: userSig) { ok, _ in cont.resume(returning: ok) }
        }
        if !logged {
            loading = false
            toast("连接客服失败")
            return
        }
        if agentId.isEmpty {
            loading = false
            tip = "当前没有客服在线"
            return
        }
        targetId = agentId

        ImService.addListener()
        ImService.onNewMessages = { list in
            for m in list {
                if !m.sender.isEmpty && m.sender != agentId { continue }
                if m.isSelf { continue }
                DispatchQueue.main.async { messages.append(m) }
            }
        }

        let history: [ChatMsg] = await withCheckedContinuation { cont in
            ImService.history(to: agentId, count: 100) { list, _ in
                cont.resume(returning: (list ?? []).reversed())
            }
        }
        messages = history
        if messages.isEmpty {
            messages.append(ChatMsg(id: "system_welcome", isSelf: false, type: "text", text: "您好，请问有什么可以帮您的？",
                                    timeSec: Int64(Date().timeIntervalSince1970)))
        }
        loading = false
    }

    private func sendText(_ text: String) {
        let content = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if content.isEmpty || targetId.isEmpty { return }
        let localId = "local-\(Int(Date().timeIntervalSince1970 * 1000))"
        messages.append(ChatMsg(id: localId, isSelf: true, type: "text", text: content,
                                timeSec: Int64(Date().timeIntervalSince1970), status: "sending"))
        input = ""
        showQuick = false
        ImService.sendText(content, to: targetId) { ok, _ in
            DispatchQueue.main.async {
                if let idx = messages.firstIndex(where: { $0.id == localId }) {
                    messages[idx].status = ok ? "success" : "fail"
                }
                if !ok { toast("发送失败"); return }
                if content.contains("转人工") {
                    Task { _ = try? await Api.toHuman(merchantId) }
                }
                if content.contains("退出人工") {
                    Task {
                        let user = asJO(try? await Api.getUser())
                        let memberId = user?.str("memberId") ?? ""
                        if !memberId.isEmpty { _ = try? await Api.closeHuman(memberId) }
                    }
                }
            }
        }
    }

    private func pickImage(_ item: PhotosPickerItem) {
        photoItem = nil
        Task {
            guard let data = try? await item.loadTransferable(type: Data.self), let ui = UIImage(data: data) else {
                toast("图片处理失败")
                return
            }
            guard let path = saveCompressed(ui) else { toast("图片处理失败"); return }
            await MainActor.run {
                if targetId.isEmpty { return }
                let localId = "local-\(Int(Date().timeIntervalSince1970 * 1000))"
                messages.append(ChatMsg(id: localId, isSelf: true, type: "image", localPath: path,
                                        timeSec: Int64(Date().timeIntervalSince1970), status: "sending"))
                ImService.sendImage(path, to: targetId) { ok, _ in
                    DispatchQueue.main.async {
                        if let idx = messages.firstIndex(where: { $0.id == localId }) {
                            messages[idx].status = ok ? "success" : "fail"
                        }
                        if !ok { toast("发送失败") }
                    }
                }
            }
        }
    }

    private func saveCompressed(_ image: UIImage, maxSide: CGFloat = 1080) -> String? {
        let w = image.size.width, h = image.size.height
        guard w > 0 && h > 0 else { return nil }
        let scale = min(1, maxSide / max(w, h))
        let target = CGSize(width: max(1, (w * scale).rounded()), height: max(1, (h * scale).rounded()))
        let renderer = UIGraphicsImageRenderer(size: target)
        let scaled = renderer.image { _ in image.draw(in: CGRect(origin: .zero, size: target)) }
        guard let data = scaled.jpegData(compressionQuality: 0.85) else { return nil }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("chat_\(Int(Date().timeIntervalSince1970 * 1000)).jpg")
        do {
            try data.write(to: url)
            return url.path
        } catch { return nil }
    }
}

private struct MessageRowView: View {
    let msg: ChatMsg
    let onImageClick: (String) -> Void

    private var bubbleShape: UnevenRoundedRectangle {
        if msg.isSelf {
            UnevenRoundedRectangle(topLeadingRadius: rpx(24), bottomLeadingRadius: rpx(24),
                                   bottomTrailingRadius: rpx(8), topTrailingRadius: rpx(24))
        } else {
            UnevenRoundedRectangle(topLeadingRadius: rpx(24), bottomLeadingRadius: rpx(8),
                                   bottomTrailingRadius: rpx(24), topTrailingRadius: rpx(24))
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            if msg.isSelf { Spacer(minLength: 0) }
            if !msg.isSelf {
                NetImage("/static/user/customer.png")
                    .frame(width: rpx(72), height: rpx(72)).clipShape(Circle())
            }
            VStack(alignment: msg.isSelf ? .trailing : .leading, spacing: 0) {
                if msg.type == "image" {
                    let model: String = {
                        if !msg.localPath.isEmpty {
                            if msg.localPath.hasPrefix("file://") || msg.localPath.hasPrefix("http") { return msg.localPath }
                            return "file://\(msg.localPath)"
                        }
                        return msg.imageUrl
                    }()
                    NetImage(model)
                        .frame(width: rpx(300))
                        .fixedSize(horizontal: false, vertical: true)
                        .clipShape(RoundedRectangle(cornerRadius: rpx(12)))
                        .padding(rpx(8))
                        .background(msg.isSelf ? Primary : Color.white)
                        .clipShape(bubbleShape)
                        .contentShape(Rectangle())
                        .onTapGesture { onImageClick(model) }
                } else {
                    Text(msg.text)
                        .font(.system(size: rpxSp(28)))
                        .lineSpacing(rpx(14))
                        .foregroundColor(msg.isSelf ? .white : Color(hex: 0xFF333333))
                        .padding(.horizontal, rpx(24)).padding(.vertical, rpx(20))
                        .background(msg.isSelf ? Primary : Color.white)
                        .clipShape(bubbleShape)
                }
                if msg.isSelf && msg.status != "success" {
                    Text(msg.status == "sending" ? "发送中" : "发送失败")
                        .font(.system(size: rpxSp(20)))
                        .foregroundColor(msg.status == "sending" ? TextSub : Color(hex: 0xFFFF4D4F))
                        .padding(.top, rpx(8))
                }
            }
            .padding(.horizontal, rpx(16))
            .frame(maxWidth: rpx(525), alignment: msg.isSelf ? .trailing : .leading)

            if msg.isSelf {
                NetImage("/static/user/avatar.png")
                    .frame(width: rpx(72), height: rpx(72)).clipShape(Circle())
                    .padding(.leading, 0)
            }
            if !msg.isSelf { Spacer(minLength: 0) }
        }
        .frame(maxWidth: .infinity)
    }
}