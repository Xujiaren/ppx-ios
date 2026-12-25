import SwiftUI

/// 商品评价区的回复 / 追评 / 删除状态（由详情页持有，弹窗挂在页面根 ZStack 上）
final class ReviewActionsState: ObservableObject {
    @Published var replyOpen = false
    @Published var replyAppend = false
    @Published var replyReview: JO?
    @Published var replyTo: JO?
    @Published var replyText = ""
    @Published var submitting = false
    @Published var deleteTarget: JO?

    func openReply(review: JO, to: JO?, append: Bool) {
        replyReview = review
        replyTo = to
        replyAppend = append
        replyText = ""
        replyOpen = true
    }

    func closeReply() {
        replyOpen = false
        replyText = ""
        replyReview = nil
        replyTo = nil
    }
}

/// uniapp `.section-title`：左侧 6rpx 蓝条 + 30rpx #222 标题 + 底部 1rpx 分隔线
struct UniSectionTitle: View {
    let title: String
    var trailing: String? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                RoundedRectangle(cornerRadius: rpx(3)).fill(Primary).frame(width: rpx(6), height: rpx(30))
                Text(title).font(.system(size: rpxSp(30), weight: .medium)).foregroundColor(Color(hex: 0xFF222222))
                    .padding(.leading, rpx(14))
                if let trailing = trailing {
                    Text(trailing).font(.system(size: rpxSp(26))).foregroundColor(Color(hex: 0xFF999999)).padding(.leading, rpx(10))
                }
                Spacer(minLength: 0)
            }
            Rectangle().fill(Color(hex: 0xFFF0F0F0)).frame(height: rpx(1)).padding(.top, rpx(20))
        }
        .padding(.bottom, rpx(20))
    }
}

/// "红 / L" 形式规格文案（skuSpec 可能是 JSON 字符串）
func specText(_ raw: String) -> String {
    if raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return "" }
    if let data = raw.data(using: .utf8), let obj = (try? JSONSerialization.jsonObject(with: data)) as? JO {
        return JO.specText(obj)
    }
    return raw
}

func specText(_ obj: JO?) -> String { JO.specText(obj) }

private func reviewTime(_ t: String) -> String {
    if t.isEmpty { return "" }
    return String(t.replacingOccurrences(of: "T", with: " ").prefix(16))
}

struct StarRow: View {
    let rating: Int
    var starRpx: Int = 20
    var activeColor: Color = Color(hex: 0xFFFF9500)
    var gapRpx: Int = 2

    var body: some View {
        HStack(spacing: rpx(gapRpx)) {
            ForEach(1...5, id: \.self) { n in
                Text("★")
                    .font(.system(size: rpxSp(CGFloat(starRpx))))
                    .foregroundColor(n <= rating ? activeColor : Color(hex: 0xFFDDDDDD))
            }
        }
    }
}

struct GoodsReviewSection: View {
    let data: JO?
    let myId: Int64
    @ObservedObject var actions: ReviewActionsState
    let onPreview: ([String], Int) -> Void

    private var total: Int { data?.int("totalCount") ?? 0 }
    private var avg: Double { data?.num("avgRating") ?? 0 }
    private var dist: JO? { data?.obj("ratingDistribution") }
    private var reviews: [JO] { data?.arr("reviews") ?? [] }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            UniSectionTitle(title: "商品评价", trailing: "(\(total))")

            // 评分概览
            HStack(alignment: .center, spacing: 0) {
                VStack(spacing: 0) {
                    Text(String(format: "%.1f", avg))
                        .font(.system(size: rpxSp(56), weight: .bold))
                        .foregroundColor(Color(hex: 0xFFFF9500))
                    Spacer().frame(height: rpx(10))
                    StarRow(rating: Int(avg.rounded()), starRpx: 24, activeColor: Color(hex: 0xFFFF9500), gapRpx: 4)
                    Spacer().frame(height: rpx(8))
                    Text("共\(total)条评价").font(.system(size: rpxSp(22))).foregroundColor(Color(hex: 0xFF999999))
                }
                .frame(width: rpx(220))

                Rectangle().fill(Color(hex: 0xFFF0F0F0)).frame(width: rpx(1)).frame(maxHeight: .infinity)

                VStack(spacing: rpx(12)) {
                    ForEach(1...5, id: \.self) { star in
                        let count = dist?.int("\(star)") ?? 0
                        HStack(spacing: 0) {
                            Text("\(star)星").font(.system(size: rpxSp(22))).foregroundColor(Color(hex: 0xFF666666))
                                .frame(width: rpx(60), alignment: .leading)
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    RoundedRectangle(cornerRadius: rpx(6)).fill(Color(hex: 0xFFF0F0F0))
                                    if total > 0 && count > 0 {
                                        RoundedRectangle(cornerRadius: rpx(6)).fill(Color(hex: 0xFFFF9500))
                                            .frame(width: geo.size.width * CGFloat(count) / CGFloat(total))
                                    }
                                }
                            }
                            .frame(height: rpx(12))
                            .padding(.horizontal, rpx(16))
                            Text("\(count)").font(.system(size: rpxSp(22))).foregroundColor(Color(hex: 0xFF666666))
                                .frame(width: rpx(40), alignment: .trailing)
                        }
                    }
                }
                .padding(.leading, rpx(30))
                .frame(maxWidth: .infinity)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, rpx(20)).padding(.bottom, rpx(30))
            .frame(minHeight: rpx(150))

            Rectangle().fill(Color(hex: 0xFFF0F0F0)).frame(height: rpx(1))
            Spacer().frame(height: rpx(30))

            ForEach(Array(reviews.enumerated()), id: \.offset) { index, item in
                ReviewItemView(item: item, myId: myId, actions: actions, onPreview: onPreview)
                if index < reviews.count - 1 {
                    Rectangle().fill(Color(hex: 0xFFF5F5F5)).frame(height: rpx(1))
                    Spacer().frame(height: rpx(40))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(rpx(30))
        .background(Color.white)
    }
}

private struct ReviewItemView: View {
    let item: JO
    let myId: Int64
    @ObservedObject var actions: ReviewActionsState
    let onPreview: ([String], Int) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                let avatar = item.str("memberAvatar").isEmpty ? "/static/user/avatar.png" : item.str("memberAvatar")
                NetImage(avatar).frame(width: rpx(72), height: rpx(72)).clipShape(Circle()).background(Color(hex: 0xFFF5F5F5))
                VStack(alignment: .leading, spacing: 0) {
                    Text(item.str("memberNickname")).font(.system(size: rpxSp(28), weight: .medium)).foregroundColor(Color(hex: 0xFF222222)).lineLimit(1)
                    HStack(spacing: 0) {
                        StarRow(rating: item.int("rating"), starRpx: 20, activeColor: Color(hex: 0xFFFF9500), gapRpx: 2)
                        Spacer().frame(width: rpx(16))
                        Text(reviewTime(item.str("createdTime"))).font(.system(size: rpxSp(22))).foregroundColor(Color(hex: 0xFF999999))
                    }.padding(.top, rpx(6))
                }.padding(.leading, rpx(20))
                Spacer(minLength: 0)
            }

            VStack(alignment: .leading, spacing: 0) {
                Text(item.str("content")).font(.system(size: rpxSp(28))).foregroundColor(Color(hex: 0xFF333333)).lineSpacing(rpx(10))

                let imgs = item.strArr("images")
                if !imgs.isEmpty {
                    FlowLayout(spacing: rpx(12)) {
                        ForEach(Array(imgs.enumerated()), id: \.offset) { idx, img in
                            NetImage(img)
                                .frame(width: rpx(160), height: rpx(160))
                                .clipShape(RoundedRectangle(cornerRadius: rpx(8)))
                                .background(Color(hex: 0xFFF5F5F5))
                                .onTapGesture { onPreview(imgs, idx) }
                        }
                    }
                    .padding(.top, rpx(16))
                }

                if !item.str("skuSpec").isEmpty {
                    Text("规格：\(specText(item.str("skuSpec")))").font(.system(size: rpxSp(24))).foregroundColor(Color(hex: 0xFF999999))
                        .padding(.top, rpx(16))
                }

                let shopReply = item.obj("reply")?.str("content") ?? ""
                if !shopReply.isEmpty {
                    (Text("商家回复：").foregroundColor(Color(hex: 0xFF5EA1FF)).font(.system(size: rpxSp(24), weight: .medium)) +
                     Text(shopReply).foregroundColor(Color(hex: 0xFF666666)).font(.system(size: rpxSp(24))))
                        .lineSpacing(rpx(8))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(rpx(20))
                        .background(Color(hex: 0xFFF8F9FB))
                        .clipShape(RoundedRectangle(cornerRadius: rpx(8)))
                        .padding(.top, rpx(16))
                }

                let appendObj = item.obj("additional")
                if let appendObj = appendObj, !appendObj.str("content").isEmpty {
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(spacing: 0) {
                            Text("追评").font(.system(size: rpxSp(22))).foregroundColor(Color(hex: 0xFFFF9500))
                                .padding(.horizontal, rpx(12)).padding(.vertical, rpx(4))
                                .background(Color(hex: 0x1AFF9500)).clipShape(RoundedRectangle(cornerRadius: rpx(4)))
                            Text(reviewTime(appendObj.str("createdTime"))).font(.system(size: rpxSp(22))).foregroundColor(Color(hex: 0xFF999999))
                                .padding(.leading, rpx(12))
                        }.padding(.bottom, rpx(10))
                        Text(appendObj.str("content")).font(.system(size: rpxSp(26))).foregroundColor(Color(hex: 0xFF666666)).lineSpacing(rpx(10))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(rpx(20))
                    .background(Color(hex: 0xFFFFFBF0))
                    .clipShape(RoundedRectangle(cornerRadius: rpx(8)))
                    .padding(.top, rpx(16))
                }

                let replies = item.arr("userReplies")
                if !replies.isEmpty {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(replies.enumerated()), id: \.offset) { ri, r in
                            let own = myId != 0 && r.long("memberId") == myId
                            HStack(alignment: .top, spacing: 0) {
                                VStack(alignment: .leading, spacing: 0) {
                                    let toName = r.str("replyToMemberNickname")
                                    (Text(r.str("memberNickname")).foregroundColor(Color(hex: 0xFF5EA1FF)).font(.system(size: rpxSp(24), weight: .medium)) +
                                     Text(toName.isEmpty ? "" : " 回复 \(toName)").foregroundColor(Color(hex: 0xFF999999)).font(.system(size: rpxSp(24))) +
                                     Text("：\(r.str("content"))").foregroundColor(Color(hex: 0xFF333333)).font(.system(size: rpxSp(24))))
                                        .lineSpacing(rpx(9))
                                    Text(reviewTime(r.str("createdTime"))).font(.system(size: rpxSp(20))).foregroundColor(Color(hex: 0xFFBBBBBB)).padding(.top, rpx(4))
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(Rectangle())
                                .onTapGesture { if own { actions.deleteTarget = r } }

                                Button(action: { actions.openReply(review: item, to: r, append: false) }) {
                                    Text("回复").font(.system(size: rpxSp(22))).foregroundColor(Color(hex: 0xFF5EA1FF)).padding(.leading, rpx(16))
                                }.buttonStyle(.plain)
                            }
                            .padding(.bottom, ri == replies.count - 1 ? 0 : rpx(16))
                        }
                    }
                    .padding(rpx(20))
                    .background(Color(hex: 0xFFF8F9FB))
                    .clipShape(RoundedRectangle(cornerRadius: rpx(8)))
                    .padding(.top, rpx(16))
                }

                HStack(spacing: 0) {
                    Spacer()
                    Button(action: { actions.openReply(review: item, to: nil, append: false) }) {
                        Text("回复").font(.system(size: rpxSp(24))).foregroundColor(Color(hex: 0xFF666666))
                    }.buttonStyle(.plain)
                    if myId != 0 && item.long("memberId") == myId {
                        Button(action: { actions.openReply(review: item, to: nil, append: true) }) {
                            Text("追评").font(.system(size: rpxSp(24))).foregroundColor(Color(hex: 0xFF666666)).padding(.leading, rpx(30))
                        }.buttonStyle(.plain)
                    }
                }.padding(.top, rpx(10))
            }
            .padding(.top, rpx(20))
        }
        .padding(.bottom, rpx(30))
    }
}

/// 回复 / 追评弹窗 + 删除回复确认
struct ReviewReplyOverlay: View {
    @ObservedObject var actions: ReviewActionsState
    let onReload: () -> Void

    var body: some View {
        ZStack {
            if actions.replyOpen {
                ZStack(alignment: .bottom) {
                    Color.black.opacity(0.5).ignoresSafeArea()
                        .onTapGesture { if !actions.submitting { actions.closeReply() } }

                    VStack(spacing: 0) {
                        ZStack {
                            Text(actions.replyAppend ? "发表追评" : "回复评论")
                                .font(.system(size: rpxSp(30), weight: .medium)).foregroundColor(Color(hex: 0xFF222222))
                                .padding(.vertical, rpx(30))
                            HStack(spacing: 0) {
                                Spacer()
                                Button(action: { if !actions.submitting { actions.closeReply() } }) {
                                    Text("×").font(.system(size: rpxSp(48))).foregroundColor(Color(hex: 0xFFCCCCCC)).padding(8)
                                }.buttonStyle(.plain)
                            }
                        }
                        Rectangle().fill(Color(hex: 0xFFF5F5F5)).frame(height: rpx(1))

                        ZStack(alignment: .topLeading) {
                            let placeholder: String = {
                                if actions.replyAppend { return "写下你的追评内容..." }
                                if let to = actions.replyTo { return "回复 \(to.str("memberNickname"))" }
                                return "写下你的回复..."
                            }()
                            if actions.replyText.isEmpty {
                                Text(placeholder).font(.system(size: rpxSp(28))).foregroundColor(Color(hex: 0xFF999999))
                            }
                            TextEditor(text: Binding(get: { actions.replyText }, set: { actions.replyText = String($0.prefix(200)) }))
                                .font(.system(size: rpxSp(28)))
                                .foregroundColor(Color(hex: 0xFF333333))
                                .frame(minHeight: rpx(200))
                                .scrollContentBackground(.hidden)
                        }
                        .padding(rpx(20))
                        .frame(maxWidth: .infinity, minHeight: rpx(200), alignment: .topLeading)
                        .background(Color(hex: 0xFFF8F9FB))
                        .clipShape(RoundedRectangle(cornerRadius: rpx(8)))
                        .padding(rpx(30))

                        Rectangle().fill(Color(hex: 0xFFF5F5F5)).frame(height: rpx(1))

                        PrimaryButton(actions.replyAppend ? "提交追评" : "发送回复",
                                      height: rpx(80), fontSizeRpx: rpxSp(30), loading: actions.submitting,
                                      action: submit)
                            .padding(.leading, rpx(30)).padding(.trailing, rpx(30))
                            .padding(.top, rpx(20)).padding(.bottom, rpx(30) + safeAreaBottom)
                    }
                    .background(Color.white)
                    .clipShape(TopRoundedShape(radius: rpx(20)))
                }
                .ignoresSafeArea(edges: .bottom)
                .zIndex(960)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeOut(duration: 0.25), value: actions.replyOpen)
        .overlay {
            ConfirmDialog(show: actions.deleteTarget != nil, title: "提示", message: "确定删除这条回复吗？",
                          onConfirm: confirmDelete, onDismiss: { actions.deleteTarget = nil })
        }
    }

    private func submit() {
        guard let target = actions.replyReview else { return }
        let text = actions.replyText.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty { toast("内容不能为空"); return }
        if actions.submitting { return }
        actions.submitting = true
        Task {
            let append = actions.replyAppend
            do {
                if append {
                    _ = try await Api.additional(["commentId": target.str("commentId"), "content": text])
                } else {
                    var params: JO = ["commentId": target.str("commentId"), "content": text]
                    if let parent = actions.replyTo?.str("id"), !parent.isEmpty { params["parentId"] = parent }
                    _ = try await Api.addReply(params)
                }
                actions.submitting = false
                toast(append ? "追评成功" : "回复成功")
                actions.closeReply()
                onReload()
            } catch {
                actions.submitting = false
                toast(error.apiMessage)
            }
        }
    }

    private func confirmDelete() {
        guard let r = actions.deleteTarget else { return }
        actions.deleteTarget = nil
        Task {
            do {
                _ = try await Api.deleteReviewsReply(r.str("id"))
                toast("删除成功")
                onReload()
            } catch { toast(error.apiMessage) }
        }
    }
}

/// 评论晒图全屏预览：黑底、可左右滑动、底部页码、点击关闭（对应 uni.previewImage）
struct ImagePreviewOverlay: View {
    let images: [String]
    let initialIndex: Int
    let onDismiss: () -> Void
    @State private var current: Int = 0

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            TabView(selection: $current) {
                ForEach(Array(images.enumerated()), id: \.offset) { index, url in
                    NetImage(url, contentMode: .fit)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .tag(index)
                        .contentShape(Rectangle())
                        .onTapGesture { onDismiss() }
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .ignoresSafeArea()
            if images.count > 1 {
                VStack {
                    Spacer()
                    Text("\(current + 1)/\(images.count)")
                        .foregroundColor(.white)
                        .font(.system(size: rpxSp(26)))
                        .padding(.bottom, 40 + safeAreaBottom)
                }
            }
        }
        .onAppear { current = min(max(initialIndex, 0), max(images.count - 1, 0)) }
    }
}