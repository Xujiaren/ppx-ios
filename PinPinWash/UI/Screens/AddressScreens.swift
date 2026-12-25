import SwiftUI

// MARK: - 收货地址列表

struct AddressListScreen: View {
    @EnvironmentObject var router: Router
    var type: String = "0"
    var orderId: String = ""
    private let t = T("address")
    @State private var list: [JO] = []
    @State private var loading = true
    @State private var deleting: JO?
    @State private var choosing: JO?
    @State private var actionBusy = false

    var body: some View {
        ZStack {
            AppPage(title: t["title"], onBack: { router.back() }) {
                VStack(spacing: 0) {
                    if loading {
                        LoadingBox()
                        Spacer()
                    } else if list.isEmpty {
                        Spacer()
                        VStack(spacing: 0) {
                            Text("📍").font(.system(size: 34))
                            Text(t["emptyText"]).foregroundColor(TextSub).font(.system(size: 13)).padding(.top, 8)
                            PrimaryButton(t["addAddress"], height: 38, fontSize: 13, action: { router.push(.addressEdit(id: "")) })
                                .frame(width: 140).padding(.top, 14)
                        }
                        Spacer()
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 0) {
                                ForEach(Array(list.enumerated()), id: \.offset) { _, item in
                                    addressCard(item).padding(.bottom, rpx(24))
                                }
                            }
                            .padding(12)
                        }
                    }

                    PrimaryButton("+ \(t["addNewAddress"])", action: { router.push(.addressEdit(id: "")) })
                        .padding(14)
                }
            }

            ConfirmDialog(show: deleting != nil, title: t["tip"], message: t["confirmDelete"],
                          onConfirm: confirmDelete, onDismiss: { deleting = nil })
            ConfirmDialog(show: choosing != nil, title: t["choose"], message: choosing?.str("fullAddress") ?? "",
                          onConfirm: confirmChoose, onDismiss: { choosing = nil })
        }
        .task { await load() }
    }

    private func addressCard(_ item: JO) -> some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 0) {
                    Text(item.str("receiverName")).font(.system(size: rpxSp(32), weight: .semibold)).foregroundColor(Color(hex: 0xFF222222))
                    Text(item.str("phone")).font(.system(size: rpxSp(30))).foregroundColor(Color(hex: 0xFF555555)).padding(.leading, rpx(24))
                    if item.int("isDefault") == 1 {
                        Text(t["defaultTag"])
                            .font(.system(size: rpxSp(22))).foregroundColor(.white)
                            .padding(.horizontal, rpx(16)).padding(.vertical, rpx(4))
                            .background(horizontalGradient([Color(hex: 0xFF5EA1FF), Color(hex: 0xFF4A90E2)]))
                            .clipShape(Capsule())
                            .padding(.leading, rpx(20))
                    }
                }
                Text(item.str("fullAddress")).font(.system(size: rpxSp(28))).foregroundColor(Color(hex: 0xFF666666)).padding(.top, rpx(16))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(rpx(32))
            .contentShape(Rectangle())
            .onTapGesture { if type == "1" { choosing = item } }

            Rectangle().fill(DividerColor).frame(height: 0.5)

            HStack(spacing: 0) {
                Button(action: { setDefault(item) }) {
                    HStack(spacing: 0) {
                        ZStack {
                            Circle()
                                .stroke(item.int("isDefault") == 1 ? Primary : Color(hex: 0xFFDDDDDD), lineWidth: rpx(2))
                                .frame(width: rpx(36), height: rpx(36))
                            if item.int("isDefault") == 1 {
                                Circle().fill(Primary).frame(width: rpx(20), height: rpx(20))
                            }
                        }
                        Text(t["setDefault"]).font(.system(size: rpxSp(26))).foregroundColor(Color(hex: 0xFF666666)).padding(.leading, rpx(12))
                    }
                }.buttonStyle(.plain)
                .disabled(actionBusy)
                Spacer()
                Button(action: { router.push(.addressEdit(id: item.str("id"))) }) {
                    Text(t["edit"]).font(.system(size: rpxSp(26))).foregroundColor(Color(hex: 0xFF666666))
                }.buttonStyle(.plain)
                Button(action: { deleting = item }) {
                    Text(t["delete"]).font(.system(size: rpxSp(26))).foregroundColor(Color(hex: 0xFF999999)).padding(.leading, rpx(40))
                }.buttonStyle(.plain)
            }
            .padding(.horizontal, rpx(32)).padding(.vertical, rpx(24))
        }
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: rpx(20)))
    }

    private func load() async {
        loading = true
        do {
            let data = try await Api.getMyAddress()
            var items = asJOs(data)
            items.sort { $0.int("isDefault") > $1.int("isDefault") }
            list = items
        } catch { toast(error.apiMessage) }
        loading = false
    }

    private func setDefault(_ item: JO) {
        if actionBusy { return }
        actionBusy = true
        Task {
            do {
                _ = try await Api.setMyAddress(item.str("id"))
                _ = try await Api.setMyAddressTop(item.str("id"))
                toast(t["setSuccess"])
                await load()
            } catch {
                toast(error.apiMessage.isEmpty ? "操作失败" : error.apiMessage)
            }
            actionBusy = false
        }
    }

    private func confirmDelete() {
        guard let item = deleting else { return }
        deleting = nil
        if actionBusy { return }
        actionBusy = true
        Task {
            do {
                _ = try await Api.delMyAddress(item.str("id"))
                toast(t["deleteSuccess"])
                await load()
            } catch {
                toast(error.apiMessage.isEmpty ? "操作失败" : error.apiMessage)
            }
            actionBusy = false
        }
    }

    private func confirmChoose() {
        guard let item = choosing else { return }
        choosing = nil
        Task {
            do {
                _ = try await Api.editGoodOrder(["orderId": orderId, "addressId": item.long("id")])
                router.back()
            } catch { toast(error.apiMessage) }
        }
    }
}

// MARK: - 新增 / 编辑地址

struct AddressEditScreen: View {
    @EnvironmentObject var router: Router
    let id: String
    private let t = T("editAddress")
    @State private var receiver = ""
    @State private var phone = ""
    @State private var province = ""
    @State private var city = ""
    @State private var district = ""
    @State private var detail = ""
    @State private var isDefault = false
    @State private var isTop = 0
    @State private var showRegion = false
    @State private var saving = false

    var body: some View {
        ZStack {
            AppPage(title: t["title"], onBack: { router.back() }, background: PageBg) {
                ScrollView {
                    VStack(spacing: 0) {
                        VStack(spacing: 0) {
                            LabeledInput(label: t["receiver"], value: $receiver, placeholder: t["receiverPlaceholder"])
                            LabeledInput(label: t["phone"], value: $phone, placeholder: t["phonePlaceholder"], keyboard: .phonePad, max: 11)
                            Button(action: { showRegion = true }) {
                                HStack(spacing: 0) {
                                    Text(t["region"]).font(.system(size: 13)).foregroundColor(TextMain).frame(width: 76, alignment: .leading)
                                    Text(province.isEmpty ? t["regionPlaceholder"] : "\(province) \(city) \(district)")
                                        .font(.system(size: 13))
                                        .foregroundColor(province.isEmpty ? TextSub : TextMain)
                                    Spacer()
                                    Text("›").foregroundColor(TextSub)
                                }
                                .padding(.vertical, 8)
                            }.buttonStyle(.plain)

                            Text(t["detailAddress"]).font(.system(size: 13)).foregroundColor(TextMain)
                                .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 6)
                            ZStack(alignment: .topLeading) {
                                if detail.isEmpty {
                                    Text(t["detailAddressPlaceholder"]).font(.system(size: 14)).foregroundColor(TextLight)
                                }
                                TextEditor(text: $detail)
                                    .font(.system(size: 14))
                                    .frame(height: 76)
                                    .scrollContentBackground(.hidden)
                            }
                            .padding(8)
                            .background(Color(hex: 0xFFF5F7FA))
                            .cornerRadius(12)
                            .padding(.top, 6)
                        }
                        .padding(14)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                        Button(action: { isDefault.toggle() }) {
                            HStack(spacing: 0) {
                                Text(t["setDefaultAddress"]).font(.system(size: 13)).foregroundColor(TextMain)
                                Spacer()
                                // 整行由 Button 接管点击，避免 Toggle 自身与行手势重复触发导致状态被切换两次
                                Toggle("", isOn: $isDefault).labelsHidden().tint(Primary).allowsHitTesting(false)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .padding(14)
                        .background(Color.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .padding(.top, 10)

                        PrimaryButton(t["saveAddress"], loading: saving, action: save).padding(.top, 20)
                    }
                    .padding(12)
                    .padding(.bottom, safeAreaBottom)
                }
            }

            if showRegion {
                RegionPickerDialog(onDismiss: { showRegion = false }) { p, c, d in
                    province = p; city = c; district = d; showRegion = false
                }
            }
        }
        .task(id: id) {
            if !id.isEmpty {
                if let data = try? await Api.getMyAddress() {
                    if let addr = asJOs(data).first(where: { $0.str("id") == id }) {
                        receiver = addr.str("receiverName")
                        phone = addr.str("phone")
                        province = addr.str("province")
                        city = addr.str("city")
                        district = addr.str("district")
                        detail = addr.str("detailAddress")
                        isDefault = addr.int("isDefault") == 1
                        isTop = addr.int("isTop")
                    }
                }
            }
        }
    }

    private func save() {
        if saving { return }
        if receiver.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { toast(t["nameRequired"]); return }
        if phone.range(of: "^1[3-9]\\d{9}$", options: .regularExpression) == nil { toast(t["phoneInvalid"]); return }
        if province.isEmpty { toast(t["regionRequired"]); return }
        if detail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { toast(t["detailRequired"]); return }
        saving = true
        var form: JO = [
            "receiverName": receiver.trimmingCharacters(in: .whitespacesAndNewlines),
            "phone": phone,
            "province": province,
            "city": city,
            "district": district,
            "detailAddress": detail.trimmingCharacters(in: .whitespacesAndNewlines),
            "isDefault": isDefault ? 1 : 0,
            "isTop": isDefault ? 1 : isTop
        ]
        Task {
            do {
                if !id.isEmpty {
                    form["id"] = Int(id) ?? 0
                    _ = try await Api.editMyAddress(form)
                } else {
                    _ = try await Api.addMyAddress(form)
                }
                saving = false
                toast(t["saveSuccess"])
                router.back()
            } catch {
                saving = false
                toast(error.apiMessage)
            }
        }
    }
}

private struct LabeledInput: View {
    let label: String
    @Binding var value: String
    let placeholder: String
    var keyboard: UIKeyboardType = .default
    var max: Int? = nil

    var body: some View {
        HStack(spacing: 0) {
            Text(label).font(.system(size: 13)).foregroundColor(TextMain).frame(width: 76, alignment: .leading)
            AppTextField(text: max.map { m in BoundStr($value, max: m) } ?? $value, placeholder: placeholder, height: 42, fontSize: 13, keyboard: keyboard)
        }
        .padding(.vertical, 4)
    }
}