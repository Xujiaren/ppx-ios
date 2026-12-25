import SwiftUI
import UIKit

// MARK: - 我的设备

struct MyMachineScreen: View {
    @EnvironmentObject var router: Router
    @State private var tip = false

    private let menus: [(String, String, Route?)] = [
        ("设备列表", "/subPages/static/menu1.png", .machineList(merchantId: "")),
        ("订单记录", "/subPages/static/menu2.png", .machineOrder(sn: "")),
        ("收益记录", "/subPages/static/menu3.png", nil),
        ("结算记录", "/subPages/static/menu4.png", nil),
        ("故障记录", "/subPages/static/menu5.png", .bindReport),
        ("保修记录", "/subPages/static/menu6.png", nil),
        ("物料记录", "/subPages/static/menu7.png", nil),
        ("系统公告", "/subPages/static/menu8.png", nil)
    ]

    var body: some View {
        ZStack {
            AppPage(title: "我的设备", onBack: { router.back() }) {
                ScrollView {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
                        ForEach(Array(menus.enumerated()), id: \.offset) { _, menu in
                            VStack(spacing: 0) {
                                NetImage(menu.1, contentMode: .fit).frame(width: 28, height: 28)
                                Text(menu.0).font(.system(size: 11)).foregroundColor(TextMain).padding(.top, 8)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .contentShape(Rectangle())
                            .onTapGesture {
                                if let route = menu.2 { router.push(route) } else { tip = true }
                            }
                        }
                    }.padding(12)
                }
                .background(PageBg)

                ConfirmDialog(show: tip, title: "温馨提示", message: "该功能暂未开放，敬请期待", showCancel: false,
                              onConfirm: { tip = false }, onDismiss: { tip = false })
            }
        }
    }
}

// MARK: - 洗宠机（我的洗宠机列表）

struct BindListScreen: View {
    @EnvironmentObject var router: Router
    @State private var list: [JO] = []
    @State private var loading = true
    @State private var page = 1
    @State private var totalPage = 1
    @State private var showFilter = false
    @State private var machineName = ""
    @State private var machineSnCode = ""
    @State private var machineStatus = ""
    @State private var draftSn = ""
    @State private var draftStatus = ""
    @State private var loaded = false

    var body: some View {
        AppPage(title: "洗宠机", onBack: { router.back() }) {
            VStack(spacing: 0) {
                // 搜索区
                VStack(spacing: 0) {
                    HStack(spacing: 0) {
                        AppTextField(text: $machineName, placeholder: "搜索设备名称", height: 38, fontSize: 12)
                        Text("筛选").font(.system(size: 12)).foregroundColor(Primary)
                            .padding(.horizontal, 14).padding(.vertical, 8)
                            .background(Primary.opacity(0.1)).clipShape(Capsule())
                            .padding(.leading, 10)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                draftSn = machineSnCode
                                draftStatus = machineStatus
                                showFilter.toggle()
                            }
                        Text("上报记录").font(.system(size: 12)).foregroundColor(Primary)
                            .padding(.horizontal, 14).padding(.vertical, 8)
                            .background(Primary.opacity(0.1)).clipShape(Capsule())
                            .padding(.leading, 8)
                            .contentShape(Rectangle())
                            .onTapGesture { router.push(.bindReport) }
                    }

                    if showFilter {
                        VStack(alignment: .leading, spacing: 0) {
                            Text("设备编号").font(.system(size: 12)).foregroundColor(TextSub)
                            AppTextField(text: $draftSn, placeholder: "请输入设备编号", height: 38, fontSize: 12).padding(.top, 6)
                            Text("设备状态").font(.system(size: 12)).foregroundColor(TextSub).padding(.top, 12)
                            HStack(spacing: 8) {
                                ForEach(Array([("", "全部"), ("1", "已启用"), ("0", "未启用")].enumerated()), id: \.offset) { _, pair in
                                    let value = pair.0
                                    let label = pair.1
                                    let active = draftStatus == value
                                    Text(label).font(.system(size: 12)).foregroundColor(active ? Primary : TextSub)
                                        .frame(maxWidth: .infinity).frame(height: 30)
                                        .background(active ? Primary.opacity(0.1) : Color(hex: 0xFFF5F7FA))
                                        .clipShape(Capsule())
                                        .onTapGesture { draftStatus = value }
                                }
                            }.padding(.top, 6)
                            HStack(spacing: 10) {
                                Button(action: { draftSn = ""; draftStatus = "" }) {
                                    Text("重置").font(.system(size: 13)).foregroundColor(TextSub)
                                        .frame(maxWidth: .infinity).frame(height: 38)
                                        .background(Color(hex: 0xFFF5F7FA)).clipShape(Capsule())
                                }.buttonStyle(.plain)
                                PrimaryButton("确定", height: 38, fontSize: 13) {
                                    machineSnCode = draftSn
                                    machineStatus = draftStatus
                                    showFilter = false
                                    Task { await fetch(reset: true) }
                                }
                            }.padding(.top, 14)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 14)
                    }
                }
                .padding(12).background(Color.white)

                if loading && list.isEmpty {
                    LoadingBox()
                    Spacer()
                } else if list.isEmpty {
                    EmptyBox(text: "暂无洗宠机设备")
                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(Array(list.enumerated()), id: \.offset) { index, item in
                                machineCard(item)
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
                                Text(page >= totalPage ? "已经到底啦" : (loading ? "加载中..." : "加载更多"))
                                    .font(.system(size: 11)).foregroundColor(TextSub).padding(12)
                            }.buttonStyle(.plain)
                        }.padding(12)
                    }
                }
            }
        }
        .task {
            if !loaded { loaded = true; await fetch(reset: true) }
        }
    }

    private func machineCard(_ item: JO) -> some View {
        let mqtt = item.obj("machineMqttReport")
        let enabled = item.int("machineStatus") == 1
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                Text(item.str("machineName").isEmpty ? "洗宠机" : item.str("machineName"))
                    .font(.system(size: 15, weight: .bold)).foregroundColor(TextMain)
                Spacer()
                Text(enabled ? "已启用" : "未启用").font(.system(size: 11)).foregroundColor(enabled ? Primary : TextSub)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(enabled ? Primary.opacity(0.1) : Color(hex: 0xFFF5F5F5))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            DividerLine().padding(.vertical, 10)
            MachineInfoRow(label: "设备编号", value: item.str("machineSnCode"))
            MachineInfoRow(label: "安装地址", value: item.str("machineAddress").isEmpty ? (mqtt?.str("address") ?? "") : item.str("machineAddress"))
            MachineInfoRow(label: "洗涤时长", value: "\(item.int("washDuration")) 分钟")
            MachineInfoRow(label: "烘干时长", value: "\(item.int("dryDuration")) 分钟")
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                Text("剩余可用次数").font(.system(size: 12)).foregroundColor(TextSub)
                Spacer()
                Text("\(item.int("remainingTimes"))").font(.system(size: 16, weight: .bold)).foregroundColor(Primary)
                Text(" 次").font(.system(size: 11)).foregroundColor(Primary)
            }.padding(.top, 10)
            HStack(spacing: 0) {
                Spacer()
                Text("故障上报").font(.system(size: 11)).foregroundColor(Primary)
                    .frame(width: 90, height: 28)
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Primary, lineWidth: 1))
                    .contentShape(Rectangle())
                    .onTapGesture { router.push(.bindReportAdd(sn: item.str("machineSnCode"))) }
                Text("去充值").font(.system(size: 11)).foregroundColor(.white)
                    .frame(width: 90, height: 28)
                    .background(Primary).clipShape(RoundedRectangle(cornerRadius: 14))
                    .contentShape(Rectangle())
                    .onTapGesture { router.push(.bindService(sn: item.str("machineSnCode"), machineId: item.str("id"))) }
                    .padding(.leading, 10)
            }.padding(.top, 12)
        }
        .padding(14).background(Color.white).clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func fetch(reset: Bool) async {
        if reset { page = 1 }
        loading = true
        do {
            let data = try await Api.getMyMachine([
                "pageNum": page, "pageSize": 10, "machineName": machineName,
                "machineSnCode": machineSnCode, "isBindReal": "", "machineStatus": machineStatus
            ])
            let obj = asJO(data)
            let items = obj?.arr("list") ?? []
            if reset { list = [] }
            list.append(contentsOf: items)
            totalPage = obj?.int("totalPage") ?? 1
            loading = false
        } catch {
            loading = false
            if page > 1 { page -= 1 }
            toast(error.apiMessage)
        }
    }
}

private struct MachineInfoRow: View {
    let label: String
    let value: String
    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            Text(label).font(.system(size: 12)).foregroundColor(TextSub).frame(width: 72, alignment: .leading)
            Text(value.isEmpty ? "--" : value).font(.system(size: 12)).foregroundColor(TextMain)
                .frame(maxWidth: .infinity, alignment: .trailing).multilineTextAlignment(.trailing)
        }.padding(.vertical, 3)
    }
}

// MARK: - 设备列表

struct MachineListScreen: View {
    @EnvironmentObject var router: Router
    var merchantId: String = ""
    @State private var list: [JO] = []
    @State private var loading = true
    @State private var page = 1
    @State private var totalPage = 1
    @State private var sn = ""
    @State private var showFilter = false
    @State private var filterSn = ""
    @State private var loaded = false

    var body: some View {
        AppPage(title: "设备列表", onBack: { router.back() }) {
            ZStack {
                VStack(spacing: 0) {
                    HStack(spacing: 0) {
                        AppTextField(text: $sn, placeholder: "输入设备编码搜索", height: 38, fontSize: 12)
                        Text("筛选").font(.system(size: 12)).foregroundColor(Primary).padding(.leading, 10)
                            .contentShape(Rectangle())
                            .onTapGesture { filterSn = sn; showFilter = true }
                        Text("故障记录").font(.system(size: 12)).foregroundColor(TextSub).padding(.leading, 12)
                            .contentShape(Rectangle())
                            .onTapGesture { router.push(.bindReport) }
                    }
                    .padding(12).background(Color.white)

                    if loading && list.isEmpty {
                        LoadingBox()
                        Spacer()
                    } else if list.isEmpty {
                        EmptyBox(text: "暂无设备")
                        Spacer()
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 0) {
                                ForEach(Array(list.enumerated()), id: \.offset) { index, item in
                                    let mqtt = item.obj("machineMqttReport")
                                    let status = mqtt?.str("machineStatus") ?? ""
                                    VStack(alignment: .leading, spacing: 0) {
                                        HStack(spacing: 0) {
                                            Text(item.str("machineName").isEmpty ? "洗宠机" : item.str("machineName"))
                                                .font(.system(size: 14, weight: .bold)).foregroundColor(TextMain)
                                            Spacer()
                                            Text(status).font(.system(size: 11))
                                                .foregroundColor(status == "未使用" ? TextSub : Color(hex: 0xFF19BE6B))
                                                .padding(.horizontal, 6).padding(.vertical, 2)
                                                .background(Color(hex: 0xFFF0F3F8))
                                                .clipShape(RoundedRectangle(cornerRadius: 4))
                                        }
                                        Text("设备编码：\(item.str("machineSnCode"))").font(.system(size: 11)).foregroundColor(TextSub).padding(.top, 6)
                                        Text("设备地址：\(mqtt?.str("address") ?? "")").font(.system(size: 11)).foregroundColor(TextSub).padding(.top, 3)
                                        HStack(spacing: 0) {
                                            Spacer()
                                            Text("故障上报").font(.system(size: 11)).foregroundColor(TextSub)
                                                .contentShape(Rectangle())
                                                .onTapGesture { router.push(.bindReportAdd(sn: item.str("machineSnCode"))) }
                                            Text("充值").font(.system(size: 11)).foregroundColor(Primary).padding(.leading, 14)
                                                .contentShape(Rectangle())
                                                .onTapGesture { router.push(.bindService(sn: item.str("machineSnCode"), machineId: item.str("id"))) }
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

                AppBottomSheet(show: showFilter, onDismiss: { showFilter = false }) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("筛选设备").font(.system(size: 16, weight: .bold)).foregroundColor(TextMain)
                        AppTextField(text: $filterSn, placeholder: "设备编码", height: 44, fontSize: 13).padding(.top, 12)
                        PrimaryButton("查询", height: 44) {
                            sn = filterSn
                            showFilter = false
                            Task { await fetch(reset: true) }
                        }.padding(.top, 14).padding(.bottom, 16)
                    }.padding(.horizontal, 16)
                }
            }
        }
        .task {
            if !loaded { loaded = true; await fetch(reset: true) }
        }
    }

    private func fetch(reset: Bool) async {
        if reset { page = 1 }
        loading = true
        do {
            let data = try await Api.getMyMachine([
                "pageNum": page, "pageSize": 10, "machineSnCode": sn,
                "machineName": "", "isBindReal": "", "machineStatus": ""
            ])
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

// MARK: - 设备订单记录

struct MachineOrderScreen: View {
    @EnvironmentObject var router: Router
    var sn: String = ""
    @State private var tabs = ["全部", "今天", "昨天", "最近7天", "本月", "本年"]
    @State private var tabIndex = 1
    @State private var page = 1
    @State private var totalPage = 1
    @State private var loading = true
    @State private var list: [JO] = []

    var body: some View {
        AppPage(title: "订单记录", onBack: { router.back() }) {
            VStack(spacing: 0) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(Array(tabs.enumerated()), id: \.offset) { index, label in
                            Text(label).font(.system(size: 11))
                                .foregroundColor(tabIndex == index ? .white : TextSub)
                                .padding(.horizontal, 12).padding(.vertical, 5)
                                .background(tabIndex == index ? Primary : Color(hex: 0xFFF5F6FA))
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    tabIndex = index
                                    Task { await fetch(reset: true) }
                                }
                        }
                    }.padding(.horizontal, 12)
                }
                .padding(.vertical, 8).background(Color.white)

                if loading && list.isEmpty {
                    LoadingBox()
                    Spacer()
                } else if list.isEmpty {
                    EmptyBox(text: "暂无订单")
                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(Array(list.enumerated()), id: \.offset) { index, item in
                                VStack(alignment: .leading, spacing: 0) {
                                    Text("设备编码：\(item.str("machineSnCode"))").font(.system(size: 12, weight: .bold)).foregroundColor(TextMain)
                                    Text("类型：\(item.int("washDuration") > 0 ? "烘洗" : "烘干")").font(.system(size: 11)).foregroundColor(TextSub).padding(.top, 4)
                                    Text("订单金额：￥\(item.money("orderAmount"))").font(.system(size: 11)).foregroundColor(TextSub).padding(.top, 2)
                                    Text("状态：\(item.str("orderStatusDesc"))").font(.system(size: 11)).foregroundColor(TextSub).padding(.top, 2)
                                    Text("套餐名称：\(item.str("packageName").isEmpty ? "自定义套餐" : item.str("packageName"))").font(.system(size: 11)).foregroundColor(TextSub).padding(.top, 4)
                                    Text(item.str("startTime")).font(.system(size: 10)).foregroundColor(TextSub).padding(.top, 4)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(14).background(Color.white).clipShape(RoundedRectangle(cornerRadius: 12))
                                .padding(.bottom, 10)
                                .onAppear {
                                    if index == list.count - 2 && !loading && page < totalPage {
                                        page += 1
                                        Task { await fetch(reset: false) }
                                    }
                                }
                            }
                        }.padding(10)
                    }
                }
            }
        }
        .task { await fetch(reset: true) }
    }

    private func fetch(reset: Bool) async {
        if reset { page = 1 }
        loading = true
        do {
            let data = try await Api.getMachineOrder(["pageNum": page, "pageSize": 10])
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

// MARK: - 设备充值（套餐）

struct BindServiceScreen: View {
    @EnvironmentObject var router: Router
    let sn: String
    var machineId: String = ""
    @State private var packages: [JO] = []
    @State private var loading = true
    @State private var selectedId = ""
    @State private var balance: Double = 0
    @State private var showPay = false
    @State private var current: JO?
    @State private var paying = false
    @State private var success = false

    var body: some View {
        ZStack {
            AppPage(title: "套餐", onBack: { router.back() }) {
                if loading {
                    LoadingBox()
                } else {
                    ScrollView {
                        VStack(spacing: 0) {
                            VStack(spacing: 0) {
                                Text("充值套餐").font(.system(size: rpxSp(42), weight: .bold)).foregroundColor(Color(hex: 0xFF2C3E50))
                                Text("选择套餐，畅享专属洗护优惠").font(.system(size: rpxSp(26))).foregroundColor(Color(hex: 0xFF909399)).padding(.top, rpx(16))
                            }
                            .padding(.top, rpx(40)).padding(.bottom, rpx(50))

                            if packages.isEmpty {
                                EmptyBox(text: "暂无可充值套餐").padding(.vertical, 30)
                            }

                            ForEach(Array(packages.enumerated()), id: \.offset) { _, pkg in
                                packageCard(pkg)
                                    .padding(.bottom, rpx(32))
                            }

                            VStack(alignment: .leading, spacing: 0) {
                                Text("· 套餐永久有效，不予退款").font(.system(size: rpxSp(24))).foregroundColor(Color(hex: 0xFF909399))
                                Text("· 如有疑问请联系客服").font(.system(size: rpxSp(24))).foregroundColor(Color(hex: 0xFF909399)).padding(.top, rpx(28))
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, rpx(70)).padding(.horizontal, rpx(20))
                        }
                        .padding(rpx(30))
                    }
                    .background(Color(hex: 0xFFF5F7FA))
                }

                PaySelectSheet(
                    show: showPay,
                    amount: current?.money("amount") ?? "0.00",
                    payWays: [
                        PayWay("wechat", "微信支付", "/static/wepay.png", "微信安全支付"),
                        PayWay("alipay", "支付宝支付", "/static/alipay.png", "支付宝安全支付"),
                        PayWay("balance", "余额支付", "/static/balance.png", "账户余额 ￥\(fmt2(balance))")
                    ],
                    onDismiss: { showPay = false },
                    onConfirm: { way in buy(way) }
                )
                LoadingDialog(show: paying, text: "加载中...")
                ConfirmDialog(show: success, title: "支付成功", message: "充值已到账", showCancel: false,
                              onConfirm: { success = false }, onDismiss: { success = false })
            }
        }
        .task(id: sn) { await load() }
    }

    private func packageCard(_ pkg: JO) -> some View {
        let active = pkg.str("id") == selectedId
        let enabled = pkg.int("enabled") == 1
        return ZStack(alignment: .topTrailing) {
            VStack(alignment: .leading, spacing: 0) {
                Text(pkg.str("packageName").isEmpty ? "充值套餐" : pkg.str("packageName"))
                    .font(.system(size: rpxSp(34), weight: .semibold)).foregroundColor(Color(hex: 0xFF303133))
                HStack(alignment: .bottom, spacing: 0) {
                    Text("\(pkg.int("times"))").font(.system(size: rpxSp(68), weight: .bold)).foregroundColor(Color(hex: 0xFF303133))
                    Text("次").font(.system(size: rpxSp(28))).foregroundColor(Color(hex: 0xFF606266))
                        .padding(.leading, rpx(10)).padding(.bottom, rpx(6))
                    if pkg.int("bonusTimes") > 0 {
                        Text("赠\(pkg.int("bonusTimes"))次").font(.system(size: rpxSp(24), weight: .medium)).foregroundColor(Primary)
                            .padding(.horizontal, rpx(18)).padding(.vertical, rpx(8))
                            .background(Primary.opacity(0.12)).clipShape(RoundedRectangle(cornerRadius: rpx(10)))
                            .padding(.leading, rpx(24)).padding(.bottom, rpx(8))
                    }
                }.padding(.top, rpx(32))
                HStack(alignment: .bottom, spacing: 0) {
                    Text("¥").font(.system(size: rpxSp(30), weight: .semibold)).foregroundColor(Color(hex: 0xFFF56C6C))
                    Text(pkg.money("amount")).font(.system(size: rpxSp(52), weight: .bold)).foregroundColor(Color(hex: 0xFFF56C6C))
                        .padding(.leading, rpx(6))
                }.padding(.top, rpx(32)).padding(.bottom, rpx(36))
                Button(action: { if enabled { current = pkg; showPay = true } }) {
                    Text(enabled ? "立即充值" : "已下架")
                        .font(.system(size: rpxSp(30), weight: .medium))
                        .foregroundColor(!enabled ? Color(hex: 0xFF909399).opacity(0.5) : (active ? .white : Color(hex: 0xFF909399)))
                        .frame(maxWidth: .infinity).frame(height: rpx(92))
                        .background(horizontalGradient(active ? [Color(hex: 0xFF5EA1FF), Color(hex: 0xFF4A90E2)] : [Color(hex: 0xFFF0F2F5), Color(hex: 0xFFF0F2F5)]))
                        .clipShape(RoundedRectangle(cornerRadius: rpx(46)))
                }.buttonStyle(.plain).disabled(!enabled)
            }
            .padding(.horizontal, rpx(36)).padding(.vertical, rpx(44))
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: rpx(24)))
            .overlay(RoundedRectangle(cornerRadius: rpx(24)).stroke(active ? Primary : Color.clear, lineWidth: rpx(2)))
            .contentShape(Rectangle())
            .onTapGesture { selectedId = pkg.str("id") }

            if pkg.int("sort") == 1 {
                Text("推荐").font(.system(size: rpxSp(22), weight: .medium)).foregroundColor(.white)
                    .padding(.horizontal, rpx(22)).padding(.vertical, rpx(8))
                    .background(horizontalGradient([Color(hex: 0xFF5EA1FF), Color(hex: 0xFF4A90E2)]))
                    .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: rpx(18), bottomTrailingRadius: rpx(18)))
                    .padding(.trailing, rpx(48))
            }
        }
    }

    private func load() async {
        loading = true
        async let pkgReq = try? await Api.getMyMachinePackage(sn.isEmpty ? nil : sn)
        async let balReq = try? await Api.MyPackage()
        let pkgData = await pkgReq
        let balData = await balReq
        if let data = pkgData {
            let items = (data as? [Any])?.compactMap { $0 as? JO } ?? []
            packages = items.filter { $0.int("enabled") == 1 }.sorted { $0.int("sort") < $1.int("sort") }
            selectedId = packages.first?.str("id") ?? ""
        }
        if let b = balData { balance = asJO(b)?.num("balance") ?? 0 }
        loading = false
    }

    private func buy(_ way: PayWay) {
        guard let pkg = current else { return }
        if way.value == "balance" && balance < pkg.num("amount") { toast("余额不足"); return }
        showPay = false
        if paying { return }
        paying = true
        Task {
            do {
                let res = try await Api.buyMachinePackage([
                    "machineId": machineId.isEmpty ? sn : machineId,
                    "machineSnCode": sn,
                    "packageId": pkg.str("id"),
                    "doPayParam": ["payType": way.value, "platform": "app"]
                ])
                paying = false
                if Pay.isThirdParty(way.value) {
                    Pay.request(type: way.value, data: res) { ok in
                        if ok {
                            success = true
                            Task {
                                if let b = try? await Api.MyPackage() { balance = asJO(b)?.num("balance") ?? 0 }
                            }
                        }
                    }
                } else {
                    success = true
                }
            } catch {
                paying = false
                toast(error.apiMessage)
            }
        }
    }
}

// MARK: - 故障上报

struct ReportAddScreen: View {
    @EnvironmentObject var router: Router
    let sn: String
    @State private var machineSn: String = ""
    @State private var faultDesc = ""
    @State private var contactPhone = Store.user()?.str("phone") ?? ""
    @State private var submitting = false
    @StateObject private var picker = ImagePickerModel(max: 6)

    var body: some View {
        AppPage(title: "故障上报", onBack: { router.back() }) {
            ScrollView {
                VStack(spacing: 0) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("设备编号").font(.system(size: 12)).foregroundColor(TextSub)
                        AppTextField(text: $machineSn, placeholder: "请输入设备编号", height: 44, fontSize: 13)
                        Text("故障描述").font(.system(size: 12)).foregroundColor(TextSub).padding(.top, 10)
                        AppTextField(text: Binding(get: { faultDesc }, set: { faultDesc = String($0.prefix(300)) }),
                                     placeholder: "请描述故障现象", height: 96, fontSize: 13).padding(.top, 6)
                        Text("故障照片（最多6张）").font(.system(size: 12)).foregroundColor(TextSub).padding(.top, 10).padding(.bottom, 8)
                        ImageGrid(picker: picker)
                        Text("联系电话").font(.system(size: 12)).foregroundColor(TextSub).padding(.top, 10)
                        AppTextField(text: $contactPhone, placeholder: "请输入联系电话", height: 44, fontSize: 13, keyboard: .phonePad)
                    }
                    .padding(14).background(Color.white).clipShape(RoundedRectangle(cornerRadius: 12))

                    PrimaryButton("提交上报", height: 44, loading: submitting || picker.uploading) { submit() }
                        .padding(.top, 16)
                }.padding(12)
            }
        }
        .onAppear { machineSn = sn }
    }

    private func submit() {
        if machineSn.isEmpty { toast("请输入设备编号"); return }
        if faultDesc.isEmpty { toast("请描述故障现象"); return }
        if contactPhone.range(of: "^1[3-9]\\d{9}$", options: .regularExpression) == nil { toast("请输入正确的手机号"); return }
        if submitting { return }
        submitting = true
        Task {
            do {
                _ = try await Api.addReport([
                    "machineSnCode": machineSn, "faultDesc": faultDesc,
                    "faultImages": picker.urls, "contactPhone": contactPhone
                ])
                toast("故障上报成功")
                router.back()
            } catch { toast(error.apiMessage) }
            submitting = false
        }
    }
}

// MARK: - 故障记录

struct ReportListScreen: View {
    @EnvironmentObject var router: Router
    private static let dayFmt: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()
    @State private var list: [JO] = []
    @State private var loading = true
    @State private var page = 1
    @State private var totalPage = 1
    @State private var startDate: String = ""
    @State private var endDate: String = ""
    @State private var loaded = false

    var body: some View {
        AppPage(title: "故障记录", onBack: { router.back() }) {
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    AppTextField(text: $startDate, placeholder: "开始日期", height: 36, fontSize: 11)
                    Text("~").padding(.horizontal, 6).foregroundColor(TextSub)
                    AppTextField(text: $endDate, placeholder: "结束日期", height: 36, fontSize: 11)
                    Text("查询").font(.system(size: 12)).foregroundColor(Primary).padding(.leading, 10)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if startDate > endDate { toast("开始日期不能晚于结束日期") }
                            else { Task { await fetch(reset: true) } }
                        }
                    Text("上报").font(.system(size: 12)).foregroundColor(TextSub).padding(.leading, 10)
                        .contentShape(Rectangle())
                        .onTapGesture { router.push(.bindReportAdd(sn: "")) }
                }
                .padding(12).background(Color.white)

                if loading && list.isEmpty {
                    LoadingBox()
                    Spacer()
                } else if list.isEmpty {
                    EmptyBox(text: "暂无故障记录")
                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(Array(list.enumerated()), id: \.offset) { index, item in
                                VStack(alignment: .leading, spacing: 0) {
                                    HStack(spacing: 0) {
                                        Text("设备编号：\(item.str("machineSnCode"))").font(.system(size: 12, weight: .bold)).foregroundColor(TextMain)
                                        Spacer()
                                        Text(item.int("status") == 2 ? "已处理" : "待处理")
                                            .font(.system(size: 11)).foregroundColor(item.int("status") == 2 ? Color(hex: 0xFF19BE6B) : Danger)
                                    }
                                    Text(item.str("faultDesc")).font(.system(size: 12)).foregroundColor(TextMain).padding(.top, 6)
                                    Text("联系电话：\(item.str("contactPhone"))").font(.system(size: 10)).foregroundColor(TextSub).padding(.top, 4)
                                    Text("上报时间：\(item.str("createdTime"))").font(.system(size: 10)).foregroundColor(TextSub).padding(.top, 2)
                                }
                                .padding(14).background(Color.white).clipShape(RoundedRectangle(cornerRadius: 12))
                                .padding(.bottom, 10)
                                .contentShape(Rectangle())
                                .onTapGesture { router.push(.bindReportInfo(id: item.str("id"))) }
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
                                Text(page >= totalPage ? "没有更多了" : (loading ? "加载中..." : "加载更多"))
                                    .font(.system(size: 11)).foregroundColor(TextSub).padding(12)
                            }.buttonStyle(.plain)
                        }.padding(10)
                    }
                }
            }
        }
        .task {
            if loaded { return }
            loaded = true
            let now = Date()
            endDate = Self.dayFmt.string(from: now)
            let cal = Calendar.current
            let comps = cal.dateComponents([.year, .month], from: now)
            let first = cal.date(from: comps) ?? now
            startDate = Self.dayFmt.string(from: first)
            await fetch(reset: true)
        }
    }

    private func fetch(reset: Bool) async {
        if reset { page = 1 }
        loading = true
        do {
            let data = try await Api.getReportList(["pageNum": page, "pageSize": 10, "startDate": startDate, "endDate": endDate])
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

// MARK: - 故障详情

struct ReportInfoScreen: View {
    @EnvironmentObject var router: Router
    let id: String
    @State private var data: JO?
    @State private var loading = true
    @State private var previewUrl: String?

    private var statusText: String {
        switch data?.int("status") ?? -1 {
        case 0: return "待处理"
        case 1: return "处理中"
        case 2: return "已处理"
        case 3: return "已忽略"
        default: return ""
        }
    }

    var body: some View {
        ZStack {
            AppPage(title: "故障详情", onBack: { router.back() }) {
                if loading {
                    LoadingBox()
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 0) {
                            HStack(spacing: 0) {
                                Text(statusText).font(.system(size: 14, weight: .bold)).foregroundColor(Primary)
                                Spacer()
                                Text(data?.str("createdTime") ?? "").font(.system(size: 10)).foregroundColor(TextSub)
                            }
                            Text("设备编号：\(data?.str("machineSnCode") ?? "")").font(.system(size: 12)).foregroundColor(TextSub).padding(.top, 6)
                            Text("设备类型：\(data?.int("machineType") == 1 ? "共享版" : "门店版")").font(.system(size: 12)).foregroundColor(TextSub).padding(.top, 3)
                            Text("故障描述").font(.system(size: 13, weight: .bold)).foregroundColor(TextMain).padding(.top, 12)
                            Text(data?.str("faultDesc") ?? "").font(.system(size: 12)).foregroundColor(TextMain).padding(.top, 4)
                            let images = data?.strArr("faultImages") ?? []
                            if !images.isEmpty {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 6) {
                                        ForEach(Array(images.enumerated()), id: \.offset) { _, img in
                                            NetImage(img).frame(width: 68, height: 68).clipShape(RoundedRectangle(cornerRadius: 6))
                                                .onTapGesture { previewUrl = img }
                                        }
                                    }
                                }.padding(.top, 8)
                            }
                            Text("联系电话：\(data?.str("contactPhone") ?? "")").font(.system(size: 12)).foregroundColor(Primary)
                                .padding(.top, 12)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    let phone = data?.str("contactPhone") ?? ""
                                    if let url = URL(string: "tel:\(phone)") { UIApplication.shared.open(url) }
                                }
                            if !(data?.str("handleRemark") ?? "").isEmpty {
                                Text("处理备注：\(data?.str("handleRemark") ?? "")").font(.system(size: 12)).foregroundColor(TextSub).padding(.top, 10)
                            }
                            if !(data?.str("handleTime") ?? "").isEmpty {
                                Text("处理时间：\(data?.str("handleTime") ?? "")").font(.system(size: 11)).foregroundColor(TextSub).padding(.top, 6)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14).background(Color.white).clipShape(RoundedRectangle(cornerRadius: 12))
                        .padding(12)
                    }
                }
            }
            if let url = previewUrl {
                ImagePreviewOverlay(images: [url], initialIndex: 0) { previewUrl = nil }.zIndex(980)
            }
        }
        .task(id: id) { await load() }
    }

    private func load() async {
        loading = true
        do {
            data = asJO(try await Api.getReportInfo(id))
            loading = false
        } catch {
            loading = false
            toast(error.apiMessage)
        }
    }
}