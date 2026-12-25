import SwiftUI
import UIKit

private let invoiceStatusText: [Int: String] = [10: "开票中", 20: "已开票", 30: "已驳回", 40: "已撤销"]

private struct InvoiceInfoRow: View {
    let label: String
    let value: String
    init(_ label: String, _ value: String) {
        self.label = label
        self.value = value
    }
    var body: some View {
        if !value.isEmpty {
            HStack(spacing: 0) {
                Text(label).font(.system(size: 12)).foregroundColor(TextSub).frame(width: 72, alignment: .leading)
                Text(value).font(.system(size: 12)).foregroundColor(TextMain)
                    .frame(maxWidth: .infinity, alignment: .trailing).multilineTextAlignment(.trailing)
            }.padding(.top, 6)
        }
    }
}

// MARK: - 发票中心

struct InvoiceCenterScreen: View {
    @EnvironmentObject var router: Router
    @State private var status = ""
    @State private var orderNo = ""
    @State private var page = 1
    @State private var totalPage = 1
    @State private var loading = true
    @State private var list: [JO] = []
    @State private var cancelTarget: JO?
    @State private var loaded = false

    private let statusOptions: [(String, String)] = [("", "全部"), ("10", "开票中"), ("20", "已开票"), ("30", "已驳回"), ("40", "已撤销")]

    var body: some View {
        AppPage(title: "发票中心", onBack: { router.back() }) {
            VStack(spacing: 0) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(Array(statusOptions.enumerated()), id: \.offset) { _, pair in
                            let v = pair.0
                            let label = pair.1
                            Text(label).font(.system(size: 11))
                                .foregroundColor(status == v ? .white : TextSub)
                                .padding(.horizontal, 10).padding(.vertical, 5)
                                .background(status == v ? Primary : Color(hex: 0xFFF5F6FA))
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    if status != v {
                                        status = v
                                        Task { await fetch(reset: true) }
                                    }
                                }
                        }
                    }.padding(.horizontal, 12)
                }
                .padding(.vertical, 8).background(Color.white)

                HStack(spacing: 0) {
                    AppTextField(text: $orderNo, placeholder: "输入订单号搜索", height: 36, fontSize: 12)
                    Text("搜索").font(.system(size: 12)).foregroundColor(Primary).padding(.leading, 10).padding(.top, 8)
                        .contentShape(Rectangle())
                        .onTapGesture { Task { await fetch(reset: true) } }
                }
                .padding(.horizontal, 12).padding(.vertical, 4).background(Color.white)

                HStack(spacing: 0) {
                    Text("发票抬头管理").font(.system(size: 12)).foregroundColor(TextMain)
                    Spacer()
                    Text("去管理 ›").font(.system(size: 12)).foregroundColor(Primary)
                        .contentShape(Rectangle())
                        .onTapGesture { router.push(.invoiceTitle) }
                }
                .padding(.horizontal, 12).padding(.vertical, 8).background(Color.white)

                if loading && list.isEmpty {
                    LoadingBox()
                    Spacer()
                } else if list.isEmpty {
                    EmptyBox(text: "暂无发票")
                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(Array(list.enumerated()), id: \.offset) { index, item in
                                let st = item.int("status")
                                VStack(alignment: .leading, spacing: 0) {
                                    HStack(spacing: 0) {
                                        Text(item.str("title")).font(.system(size: 13, weight: .bold)).foregroundColor(TextMain)
                                        Spacer()
                                        Text(invoiceStatusText[st] ?? item.str("statusDesc"))
                                            .font(.system(size: 12))
                                            .foregroundColor(st == 10 ? Primary : (st == 20 ? Color(hex: 0xFF19BE6B) : (st == 30 ? Danger : TextSub)))
                                    }
                                    Text("订单号：\(item.str("orderNo"))").font(.system(size: 11)).foregroundColor(TextSub).padding(.top, 6)
                                    Text("金额：￥\(item.money("invoiceAmount"))").font(.system(size: 11)).foregroundColor(TextSub).padding(.top, 3)
                                    HStack(spacing: 0) {
                                        Spacer()
                                        if st == 10 {
                                            Text("撤销申请").font(.system(size: 11)).foregroundColor(TextSub)
                                                .contentShape(Rectangle())
                                                .onTapGesture { cancelTarget = item }
                                        }
                                        if st == 20 {
                                            Text("查看发票").font(.system(size: 11)).foregroundColor(Primary).padding(.leading, 14)
                                                .contentShape(Rectangle())
                                                .onTapGesture { router.push(.invoiceInfo(id: item.str("invoiceId"))) }
                                        }
                                    }.padding(.top, 10)
                                }
                                .padding(14).background(Color.white).clipShape(RoundedRectangle(cornerRadius: 12))
                                .padding(.bottom, 10)
                                .onAppear {
                                    if index == list.count - 2 && !loading && page < totalPage {
                                        page += 1
                                        Task { await fetch(reset: false) }
                                    }
                                }
                            }
                            Button(action: {
                                if page < totalPage && !loading { page += 1; Task { await fetch(reset: false) } }
                            }) {
                                Text(page >= totalPage ? "没有更多了" : "加载更多")
                                    .font(.system(size: 11)).foregroundColor(TextSub).padding(12)
                            }.buttonStyle(.plain)
                        }.padding(10)
                    }
                }
            }
        }
        .task {
            if !loaded { loaded = true; await fetch(reset: true) }
        }
        .overlay {
            ConfirmDialog(show: cancelTarget != nil, title: "提示", message: "确认是否撤销申请",
                          onConfirm: {
                              guard let target = cancelTarget else { return }
                              cancelTarget = nil
                              Task {
                                  do {
                                      _ = try await Api.delInvoiceInfo(target.str("invoiceId"))
                                      toast("撤销成功")
                                      await fetch(reset: true)
                                  } catch { toast(error.apiMessage) }
                              }
                          },
                          onDismiss: { cancelTarget = nil })
        }
    }

    private func fetch(reset: Bool) async {
        if reset { page = 1 }
        loading = true
        var params: JO = ["pageNum": page, "pageSize": 10]
        if !status.isEmpty { params["status"] = status }
        if !orderNo.isEmpty { params["orderNo"] = orderNo }
        do {
            let data = try await Api.getInvoiceList(params)
            let obj = asJO(data)
            if reset { list = [] }
            list.append(contentsOf: obj?.arr("list") ?? [])
            totalPage = obj?.int("totalPage") ?? 1
            loading = false
        } catch {
            loading = false
            if page > 1 { page -= 1 }
            toast(error.apiMessage)
        }
    }
}

// MARK: - 申请开票

struct InvoiceApplyScreen: View {
    @EnvironmentObject var router: Router
    let orderIds: String
    @State private var titles: [JO] = []
    @State private var selected: JO?
    @State private var email = ""
    @State private var remark = ""
    @State private var showTitle = false
    @State private var submitting = false

    var body: some View {
        ZStack {
            AppPage(title: "申请开票", onBack: { router.back() }) {
                ScrollView {
                    VStack(spacing: 0) {
                        VStack(spacing: 0) {
                            HStack(spacing: 0) {
                                Text("发票抬头").font(.system(size: 13)).foregroundColor(TextMain).frame(width: 76, alignment: .leading)
                                Text(selected?.str("title") ?? "请选择发票抬头")
                                    .font(.system(size: 13)).foregroundColor(selected == nil ? TextSub : TextMain)
                                Spacer()
                                Text("›").foregroundColor(TextSub)
                            }
                            .contentShape(Rectangle())
                            .onTapGesture { showTitle = true }
                            Spacer().frame(height: 10)
                            AppTextField(text: $email, placeholder: "请输入收票邮箱", height: 46, fontSize: 13)
                            Spacer().frame(height: 10)
                            AppTextField(text: Binding(get: { remark }, set: { remark = String($0.prefix(100)) }),
                                         placeholder: "备注（选填）", height: 70, fontSize: 13)
                        }
                        .padding(14).background(Color.white).clipShape(RoundedRectangle(cornerRadius: 12))

                        Text("开票金额以订单实际支付金额为准，提交后可在发票中心查看进度。")
                            .font(.system(size: 11)).foregroundColor(TextSub).padding(.top, 10)

                        PrimaryButton("提交申请", height: 46, loading: submitting) { submit() }.padding(.top, 18)
                    }.padding(12)
                }

                AppBottomSheet(show: showTitle, onDismiss: { showTitle = false }) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("选择发票抬头").font(.system(size: 16, weight: .bold)).foregroundColor(TextMain).padding(.bottom, 8)
                        if titles.isEmpty {
                            Text("暂无发票抬头，请先去添加").font(.system(size: 12)).foregroundColor(TextSub).padding(.vertical, 14)
                            PrimaryButton("去添加", height: 46) {
                                showTitle = false
                                router.push(.invoiceTitle)
                            }.padding(.bottom, 16)
                        } else {
                            ForEach(Array(titles.enumerated()), id: \.offset) { _, item in
                                HStack(spacing: 0) {
                                    VStack(alignment: .leading, spacing: 0) {
                                        Text(item.str("title")).font(.system(size: 13, weight: .bold)).foregroundColor(TextMain)
                                        Text("税号：\(item.str("taxNo"))").font(.system(size: 11)).foregroundColor(TextSub)
                                    }
                                    Spacer()
                                    if item.str("id") == selected?.str("id") {
                                        Text("✓").foregroundColor(Primary).font(.system(size: 15))
                                    }
                                }
                                .padding(.vertical, 12)
                                .contentShape(Rectangle())
                                .onTapGesture { selected = item; showTitle = false }
                                Rectangle().fill(DividerColor).frame(height: 0.5)
                            }
                        }
                    }.padding(.horizontal, 16)
                }
            }
        }
        .task { await loadTitles() }
    }

    private func loadTitles() async {
        if let data = try? await Api.getInvoice() {
            titles = asJOs(data)
            selected = titles.first(where: { $0.int("isDefault") == 1 }) ?? titles.first
        }
    }

    private func submit() {
        guard let title = selected else { toast("请选择发票抬头"); return }
        let mail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        if mail.range(of: "^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\\.[a-zA-Z]{2,}$", options: .regularExpression) == nil {
            toast("请输入正确的邮箱格式")
            return
        }
        if submitting { return }
        submitting = true
        Task {
            do {
                _ = try await Api.addInvoiceOrder([
                    "orderId": orderIds.components(separatedBy: ",").first ?? "",
                    "titleId": title.str("id"),
                    "receiverEmail": mail,
                    "remark": remark.trimmingCharacters(in: .whitespacesAndNewlines)
                ])
                toast("开票申请提交成功")
                router.replaceTop(.invoiceCenter)
            } catch { toast(error.apiMessage) }
            submitting = false
        }
    }
}

// MARK: - 发票详情

struct InvoiceInfoScreen: View {
    @EnvironmentObject var router: Router
    let id: String
    @State private var data: JO?
    @State private var loading = true

    var body: some View {
        AppPage(title: "发票详情", onBack: { router.back() }) {
            if loading {
                LoadingBox()
            } else {
                ScrollView {
                    VStack(spacing: 0) {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(data?.str("title") ?? "").font(.system(size: 15, weight: .bold)).foregroundColor(TextMain)
                            Text("￥\(data?.money("invoiceAmount") ?? "0")").font(.system(size: 22, weight: .bold)).foregroundColor(Danger).padding(.top, 8)
                            Spacer().frame(height: 10)
                            InvoiceInfoRow("发票类型", data?.str("invoiceTypeDesc") ?? "")
                            InvoiceInfoRow("抬头类型", data?.str("titleTypeDesc") ?? "")
                            InvoiceInfoRow("税号", data?.str("taxNo") ?? "")
                            InvoiceInfoRow("收票邮箱", data?.str("receiverEmail") ?? "")
                            InvoiceInfoRow("发票号码", data?.str("invoiceNo") ?? "")
                            InvoiceInfoRow("发票代码", data?.str("invoiceCode") ?? "")
                            InvoiceInfoRow("订单号", data?.str("orderNo") ?? "")
                            InvoiceInfoRow("状态", data?.str("statusDesc") ?? "")
                            InvoiceInfoRow("申请时间", data?.str("applyTime") ?? "")
                            InvoiceInfoRow("开票时间", data?.str("invoiceTime") ?? "")
                            InvoiceInfoRow("地址", data?.str("address") ?? "")
                            InvoiceInfoRow("开户行", data?.str("bankName") ?? "")
                            InvoiceInfoRow("账号", data?.str("bankAccount") ?? "")
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16).background(Color.white).clipShape(RoundedRectangle(cornerRadius: 12))

                        let items = data?.arr("items") ?? []
                        if !items.isEmpty {
                            VStack(alignment: .leading, spacing: 0) {
                                Text("开票明细").font(.system(size: 13, weight: .bold)).foregroundColor(TextMain)
                                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                                    HStack(spacing: 0) {
                                        Text(item.str("productName")).font(.system(size: 12)).foregroundColor(TextMain).lineLimit(1)
                                        Spacer(minLength: 0)
                                        Text("x\(item.int("quantity"))").font(.system(size: 11)).foregroundColor(TextSub)
                                        Text("￥\(item.money("price"))").font(.system(size: 12)).foregroundColor(TextMain).padding(.leading, 10)
                                    }.padding(.top, 8)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(14).background(Color.white).clipShape(RoundedRectangle(cornerRadius: 12)).padding(.top, 10)
                        }

                        let fileUrl = data?.str("invoiceFileUrl") ?? ""
                        if !fileUrl.isEmpty {
                            PrimaryButton("查看 / 下载发票", height: 46) {
                                if let url = URL(string: fileUrl) {
                                    UIApplication.shared.open(url, options: [:]) { ok in
                                        if !ok { toast("未找到可打开 PDF 的应用") }
                                    }
                                } else { toast("未找到可打开 PDF 的应用") }
                            }.padding(.top, 16)
                        }
                    }.padding(12)
                }
            }
        }
        .task(id: id) { await load() }
    }

    private func load() async {
        loading = true
        do {
            if id.allSatisfy({ $0.isNumber }) {
                data = asJO(try await Api.getInvoiceInfo(id))
            } else {
                data = asJO(try await Api.getInvoiceOrder(["orderId": id]))
            }
            loading = false
        } catch {
            loading = false
            toast(error.apiMessage)
        }
    }
}

// MARK: - 发票抬头管理

struct InvoiceTitleScreen: View {
    @EnvironmentObject var router: Router
    @State private var list: [JO] = []
    @State private var loading = true
    @State private var showForm = false
    @State private var editTarget: JO?
    @State private var deleteTarget: JO?
    @State private var invoiceType = 1
    @State private var titleType = 1
    @State private var title = ""
    @State private var taxNo = ""
    @State private var address = ""
    @State private var phone = ""
    @State private var bankName = ""
    @State private var bankAccount = ""
    @State private var saving = false
    @State private var loaded = false

    var body: some View {
        ZStack {
            AppPage(title: "发票抬头", onBack: { router.back() }) {
                VStack(spacing: 0) {
                    if loading {
                        LoadingBox()
                        Spacer()
                    } else if list.isEmpty {
                        EmptyBox(text: "暂无发票抬头")
                        Spacer()
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 0) {
                                ForEach(Array(list.enumerated()), id: \.offset) { _, item in
                                    VStack(alignment: .leading, spacing: 0) {
                                        HStack(spacing: 0) {
                                            Text(item.str("title")).font(.system(size: 14, weight: .bold)).foregroundColor(TextMain)
                                            Spacer()
                                            if item.int("isDefault") == 1 {
                                                Text("默认").font(.system(size: 10)).foregroundColor(Primary)
                                            }
                                        }
                                        Text("\(item.str("titleTypeDesc")) · \(item.str("invoiceTypeDesc"))").font(.system(size: 11)).foregroundColor(TextSub).padding(.top, 4)
                                        Text("税号：\(item.str("taxNo"))").font(.system(size: 11)).foregroundColor(TextSub).padding(.top, 2)
                                        HStack(spacing: 0) {
                                            Spacer()
                                            if item.int("isDefault") != 1 {
                                                Text("设为默认").font(.system(size: 11)).foregroundColor(Primary)
                                                    .contentShape(Rectangle())
                                                    .onTapGesture { setDefault(item) }
                                            }
                                            Text("编辑").font(.system(size: 11)).foregroundColor(TextSub).padding(.leading, 14)
                                                .contentShape(Rectangle())
                                                .onTapGesture { resetForm(item) }
                                            Text("删除").font(.system(size: 11)).foregroundColor(Danger).padding(.leading, 14)
                                                .contentShape(Rectangle())
                                                .onTapGesture { deleteTarget = item }
                                        }.padding(.top, 10)
                                    }
                                    .padding(14).background(Color.white).clipShape(RoundedRectangle(cornerRadius: 12))
                                    .padding(.bottom, 10)
                                }
                            }.padding(12)
                        }
                    }
                    PrimaryButton("+ 新增发票抬头", height: 46) { resetForm(nil) }
                        .padding(12)
                }

                AppBottomSheet(show: showForm, onDismiss: { showForm = false }) {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(editTarget == nil ? "新增发票抬头" : "编辑发票抬头")
                                .font(.system(size: 16, weight: .bold)).foregroundColor(TextMain).padding(.bottom, 10)
                            HStack(spacing: 8) {
                                ForEach(Array([(1, "普通发票"), (2, "增值税专用发票")].enumerated()), id: \.offset) { _, pair in
                                    let v = pair.0
                                    let label = pair.1
                                    Text(label).font(.system(size: 11)).foregroundColor(invoiceType == v ? Primary : TextMain)
                                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                                        .background(invoiceType == v ? Primary.opacity(0.1) : Color(hex: 0xFFF5F6FA))
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                        .onTapGesture { invoiceType = v }
                                }
                            }
                            HStack(spacing: 8) {
                                ForEach(Array([(1, "企业"), (2, "个人")].enumerated()), id: \.offset) { _, pair in
                                    let v = pair.0
                                    let label = pair.1
                                    Text(label).font(.system(size: 11)).foregroundColor(titleType == v ? Primary : TextMain)
                                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                                        .background(titleType == v ? Primary.opacity(0.1) : Color(hex: 0xFFF5F6FA))
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                        .onTapGesture { titleType = v }
                                }
                            }.padding(.top, 8)
                            AppTextField(text: $title, placeholder: "抬头名称", height: 44, fontSize: 13).padding(.top, 10)
                            AppTextField(text: $taxNo, placeholder: "税号", height: 44, fontSize: 13).padding(.top, 8)
                            AppTextField(text: $address, placeholder: "注册地址（选填）", height: 44, fontSize: 13).padding(.top, 8)
                            AppTextField(text: $phone, placeholder: "注册电话（选填）", height: 44, fontSize: 13).padding(.top, 8)
                            AppTextField(text: $bankName, placeholder: "开户行（选填）", height: 44, fontSize: 13).padding(.top, 8)
                            AppTextField(text: $bankAccount, placeholder: "银行账号（选填）", height: 44, fontSize: 13).padding(.top, 8)
                            PrimaryButton("保存", height: 46, loading: saving) { saveForm() }
                                .padding(.top, 14).padding(.bottom, 16)
                        }.padding(.horizontal, 16)
                    }
                    .frame(maxHeight: 560)
                }
            }

            ConfirmDialog(show: deleteTarget != nil, title: "提示", message: "确认删除该发票抬头吗？",
                          onConfirm: {
                              guard let target = deleteTarget else { return }
                              deleteTarget = nil
                              Task {
                                  do {
                                      _ = try await Api.delInvoice(target.str("id"))
                                      toast("删除成功")
                                      await load()
                                  } catch { toast(error.apiMessage.isEmpty ? "操作失败" : error.apiMessage) }
                              }
                          },
                          onDismiss: { deleteTarget = nil })
        }
        .task {
            if !loaded { loaded = true; await load() }
        }
    }

    private func load() async {
        loading = true
        do {
            list = asJOs(try await Api.getInvoice())
            loading = false
        } catch {
            loading = false
            toast(error.apiMessage)
        }
    }

    private func resetForm(_ item: JO?) {
        editTarget = item
        invoiceType = item?.int("invoiceType") ?? 1
        titleType = item?.int("titleType") ?? 1
        title = item?.str("title") ?? ""
        taxNo = item?.str("taxNo") ?? ""
        address = item?.str("address") ?? ""
        phone = item?.str("phone") ?? ""
        bankName = item?.str("bankName") ?? ""
        bankAccount = item?.str("bankAccount") ?? ""
        showForm = true
    }

    private func setDefault(_ item: JO) {
        Task {
            do {
                _ = try await Api.setInvoice(item.str("id"))
                toast("设置成功")
                await load()
            } catch { toast(error.apiMessage.isEmpty ? "操作失败" : error.apiMessage) }
        }
    }

    private func saveForm() {
        if title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { toast("请输入抬头名称"); return }
        if taxNo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { toast("请输入税号"); return }
        if saving { return }
        saving = true
        Task {
            var form: JO = [
                "invoiceType": invoiceType,
                "invoiceTypeDesc": invoiceType == 1 ? "普通发票" : "增值税专用发票",
                "titleType": titleType,
                "titleTypeDesc": titleType == 1 ? "企业" : "个人",
                "title": title.trimmingCharacters(in: .whitespacesAndNewlines),
                "taxNo": taxNo.trimmingCharacters(in: .whitespacesAndNewlines),
                "address": address,
                "phone": phone,
                "bankName": bankName,
                "bankAccount": bankAccount,
                "isDefault": editTarget?.int("isDefault") ?? 0
            ]
            do {
                if let target = editTarget {
                    form["id"] = target.str("id")
                    _ = try await Api.editInvoice(form)
                    toast("修改成功")
                } else {
                    _ = try await Api.addInvoice(form)
                    toast("新增成功")
                }
                saving = false
                showForm = false
                await load()
            } catch {
                saving = false
                toast(error.apiMessage)
            }
        }
    }
}