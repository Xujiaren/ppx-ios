import SwiftUI

// MARK: - 首页

struct HomeScreen: View {
    @EnvironmentObject var router: Router
    @EnvironmentObject var scan: ScanCoordinator
    @State private var goods: [JO] = []
    @State private var loading = true
    private let t = T("index")

    var body: some View {
        // 整页 edge-to-edge（对齐 Android：渐变从屏幕顶开始、列表从屏幕顶按 rpx 留白，
        // 底部安全区由 TabBar 的 #F7F7F7 占位条承担）。此前在 ScrollView 上又叠加了一次 safeAreaTop，
        // 内容被往下推了约一个状态栏高度，渐变也被 offset 截短。
        ZStack(alignment: .bottom) {
            Color.white

            verticalGradient([Primary, Color.clear])
                .frame(height: rpx(880))
                .frame(maxWidth: .infinity)
                .frame(maxHeight: .infinity, alignment: .top)

            ScrollView {
                VStack(spacing: 0) {
                    header
                    if loading {
                        LoadingBox()
                    } else if goods.isEmpty {
                        VStack(spacing: 0) {
                            NetImage("/static/none_page.png", contentMode: .fit)
                                .frame(width: rpx(340), height: rpx(370))
                            Text(t["noMoreData"]).font(.system(size: rpxSp(24))).foregroundColor(TextSub)
                        }
                        .padding(.top, rpx(50)).padding(.bottom, rpx(20))
                        .frame(maxWidth: .infinity)
                    } else {
                        ForEach(Array(goods.chunked(2).enumerated()), id: \.offset) { _, row in
                            HStack(spacing: rpx(22)) {
                                ForEach(Array(row.enumerated()), id: \.offset) { _, item in
                                    HomeGoodsCard(item: item)
                                        .onTapGesture { router.push(.goodsInfo(id: "\(item.long("id"))")) }
                                }
                                if row.count == 1 { Spacer() }
                            }
                            .padding(.top, rpx(16))
                        }
                    }
                }
                .padding(.horizontal, rpx(32))
                // Android LazyColumn contentPadding.top = rpx(145)，从屏幕顶端算起
                .padding(.top, rpx(145))
                .padding(.bottom, tabPageBottomPadding(128))
            }
            .scrollIndicators(.hidden)

            MainTabBar(current: .home, onSelect: { router.switchTab($0) }, onCart: { router.push(.cart) }, onScan: doScan)
        }
        .ignoresSafeArea()
        .task { await load() }
    }

    private func load() async {
        loading = true
        if let data = try? await Api.getGoodsRecommend(["limit": 10, "nonce": 0]) {
            goods = asJOs(data)
        }
        loading = false
    }

    private func doScan() {
        scan.scan { raw in openScan(raw, router: router, fallback: t["scanHint"]) }
    }

    private var header: some View {
        VStack(spacing: 0) {
            NetImage("/static/home/logo.png", contentMode: .fit)
                .frame(width: rpx(268), height: rpx(40))
                .frame(maxWidth: .infinity, alignment: .leading)

            // 顶部 Banner + 搜索
            ZStack(alignment: .topLeading) {
                NetImage("/static/home/home_1.png")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
                HStack(spacing: 0) {
                    Spacer()
                    NetImage("/static/home/home_2.png", contentMode: .fit)
                        .frame(width: rpx(198), height: rpx(220))
                        .offset(y: -rpx(40))
                        .padding(.trailing, rpx(100))
                }
                VStack(alignment: .leading, spacing: 0) {
                    Text(t["brandTitle"])
                        .font(.system(size: rpxSp(36), weight: .bold))
                        .foregroundColor(.white)
                    Text(t["brandSubtitle"])
                        .font(.system(size: rpxSp(20)))
                        .foregroundColor(Color.white.opacity(0.6))
                        .lineSpacing(rpx(10))
                        .padding(.top, rpx(10))
                }
                .frame(width: rpx(330), alignment: .leading)
                .padding(.leading, rpx(32))
                .padding(.top, rpx(40))

                // 搜索框
                HStack(spacing: 0) {
                    NetImage("/static/home/search.png", contentMode: .fit)
                        .frame(width: rpx(32), height: rpx(32))
                    Text(t["searchPlaceholder"])
                        .font(.system(size: rpxSp(24)))
                        .foregroundColor(Color(hex: 0xFFD8DDE8))
                        .padding(.leading, rpx(20))
                    Spacer()
                }
                .padding(.horizontal, rpx(24))
                .frame(width: rpx(638), height: rpx(72))
                .background(Color.white)
                .clipShape(Capsule())
                .padding(.leading, rpx(24))
                .frame(maxHeight: .infinity, alignment: .bottom)
                .padding(.bottom, rpx(32))
            }
            .frame(height: rpx(280))
            .padding(.top, rpx(30))

            // 四个功能入口
            HStack(spacing: 0) {
                HomeMenuItem(label: t["scanWash"], icon: "/static/home/menu1.png") { doScan() }
                HomeMenuItem(label: t["prepaidValue"], icon: "/static/home/menu2.png") { router.push(.money) }
                HomeMenuItem(label: t["cardRedeem"], icon: "/static/home/menu7.png") { router.push(.cardRedeem) }
                HomeMenuItem(label: t["myCard"], icon: "/static/home/menu8.png") { router.push(.cardMy) }
            }
            .frame(width: rpx(552))
            .frame(maxWidth: .infinity)

            // 宠物信息 + 两张小卡
            HStack(spacing: 0) {
                ZStack(alignment: .topLeading) {
                    NetImage("/static/home/card1.png")
                        .frame(width: rpx(332), height: rpx(184))
                        .clipped()
                    VStack(alignment: .leading, spacing: 0) {
                        Text(t["petInfo"])
                            .font(.system(size: rpxSp(28), weight: .bold))
                            .foregroundColor(PrimaryDark)
                        Spacer()
                        VStack(alignment: .leading, spacing: 0) {
                            Text(t["fillIn"]).font(.system(size: rpxSp(20))).foregroundColor(Color(hex: 0xFF6C9AD9))
                            Text(t["petInfo"]).font(.system(size: rpxSp(20))).foregroundColor(Color(hex: 0xFF6C9AD9))
                            Text(t["getExclusiveId"]).font(.system(size: rpxSp(20))).foregroundColor(Color(hex: 0xFF6C9AD9))
                        }
                    }
                    .padding(rpx(24))
                }
                .frame(width: rpx(332), height: rpx(184))
                .clipShape(RoundedRectangle(cornerRadius: rpx(24)))
                .onTapGesture { router.push(.petList) }

                Spacer()

                VStack(spacing: 0) {
                    SmallCard(text: t["petCharity"], color: Color(hex: 0xFFF98130), bg: "/static/home/card3.png")
                    Spacer()
                    SmallCard(text: t["vipMall"], color: Color(hex: 0xFF4367D3), bg: "/static/home/card2.png")
                }
                .frame(width: rpx(332), height: rpx(184))
            }
            .padding(.top, rpx(24))

            // 商品推荐标题
            HStack(spacing: 0) {
                RoundedRectangle(cornerRadius: rpx(4)).fill(PrimaryDark)
                    .frame(width: rpx(8), height: rpx(32))
                Text(t["productRecommend"])
                    .font(.system(size: rpxSp(32), weight: .bold))
                    .foregroundColor(TextMain)
                    .padding(.leading, rpx(10))
                Spacer()
                Text(t["viewAll"])
                    .font(.system(size: rpxSp(24)))
                    .foregroundColor(TextSub)
                    .onTapGesture { router.switchTab(.mall) }
                NetImage("/static/more.png", contentMode: .fit)
                    .frame(width: rpx(36), height: rpx(36))
                    .padding(.leading, rpx(4))
            }
            .padding(.top, rpx(30)).padding(.bottom, rpx(20))
        }
    }
}

private struct SmallCard: View {
    let text: String
    let color: Color
    let bg: String
    var body: some View {
        ZStack(alignment: .topLeading) {
            NetImage(bg).frame(maxWidth: .infinity, maxHeight: .infinity).clipped()
            Text(text)
                .font(.system(size: rpxSp(28), weight: .bold))
                .foregroundColor(color)
                .padding(.leading, rpx(24)).padding(.top, rpx(24))
        }
        .frame(height: rpx(84))
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: rpx(24)))
    }
}

private struct HomeMenuItem: View {
    let label: String
    let icon: String
    let onClick: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                RoundedRectangle(cornerRadius: rpx(24)).fill(Color.white).frame(width: rpx(108), height: rpx(108))
                NetImage(icon, contentMode: .fit).frame(width: rpx(66), height: rpx(66))
            }
            Text(label)
                .font(.system(size: rpxSp(24)))
                .foregroundColor(TextMain)
                .lineLimit(1)
                .padding(.top, rpx(10))
        }
        .padding(.top, rpx(24))
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
        .onTapGesture { onClick() }
    }
}

private struct HomeGoodsCard: View {
    let item: JO
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack {
                verticalGradient([Color(hex: 0xFFD9DFFF), .white])
                NetImage(item.str("mainImage")).frame(maxWidth: .infinity, maxHeight: .infinity).clipped()
            }
            .frame(height: rpx(216))
            .clipShape(UnevenRoundedRectangle(topLeadingRadius: rpx(24), topTrailingRadius: rpx(24)))

            VStack(alignment: .leading, spacing: 0) {
                Text(item.str("productName"))
                    .font(.system(size: rpxSp(24)))
                    .foregroundColor(TextMain)
                    .lineLimit(1)
                Spacer()
                HStack(alignment: .bottom, spacing: 0) {
                    Text("￥").font(.system(size: rpxSp(20))).foregroundColor(Danger)
                    Text(item.money("minPrice")).font(.system(size: rpxSp(24))).foregroundColor(Danger)
                }
            }
            .padding(.horizontal, rpx(16)).padding(.vertical, rpx(20))
            .frame(height: rpx(116), alignment: .top)
        }
        .frame(width: rpx(332), height: rpx(318))
        .background(Color(hex: 0xFFF7F7F7))
        .clipShape(RoundedRectangle(cornerRadius: rpx(24)))
        .contentShape(Rectangle())
    }
}

// MARK: - 商城

struct MallScreen: View {
    @EnvironmentObject var router: Router
    @EnvironmentObject var scan: ScanCoordinator
    @State private var categories: [JO] = []
    @State private var goods: [JO] = []
    @State private var currentTab = 0
    @State private var currentSub = 0
    @State private var categoryId: Int64 = 0
    @State private var page = 1
    @State private var loading = true
    @State private var noMore = false
    @State private var keyword = ""
    @State private var searchKey = ""
    @State private var reqSeq = 0
    @State private var searchTask: Task<Void, Never>?
    private let t = T("mall")

    private var searching: Bool { !searchKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    private let columns = [GridItem(.flexible(), spacing: rpx(30)), GridItem(.flexible(), spacing: rpx(30))]

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.white.ignoresSafeArea()
            VStack(spacing: 0) {
                AppTopBar(title: t["title"])

                ZStack(alignment: .top) {
                    verticalGradient([Primary, Color.clear])
                        .frame(height: rpx(880))
                        .frame(maxWidth: .infinity)

                    VStack(spacing: 0) {
                        searchAndTabs

                        ScrollView {
                            LazyVGrid(columns: columns, spacing: rpx(32)) {
                                ForEach(Array(goods.enumerated()), id: \.offset) { index, item in
                                    MallGoodsCard(item: item)
                                        .onTapGesture { router.push(.goodsInfo(id: "\(item.long("id"))")) }
                                        .onAppear {
                                            if index == goods.count - 3 && !loading && !noMore && !goods.isEmpty {
                                                loadMore()
                                            }
                                        }
                                }
                                if !loading && goods.isEmpty {
                                    VStack(spacing: 0) {
                                        NetImage("/static/none_page.png", contentMode: .fit)
                                            .frame(width: rpx(340), height: rpx(370))
                                        Text(t["noMoreData"]).font(.system(size: rpxSp(24))).foregroundColor(TextSub)
                                    }
                                    .gridCellColumns(2)
                                    .padding(.top, rpx(50))
                                }
                                if loading {
                                    LoadingBox().gridCellColumns(2)
                                }
                            }
                            .padding(.horizontal, rpx(32))
                            .padding(.top, rpx(20))
                            .padding(.bottom, tabPageBottomPadding(32))
                        }
                        .scrollIndicators(.hidden)
                    }
                }
            }
            MainTabBar(current: .mall, onSelect: { router.switchTab($0) }, onCart: { router.push(.cart) }, onScan: {
                scan.scan { raw in openScan(raw, router: router, fallback: t["scanHint"]) }
            })
        }
        // 只放开底部：顶栏仍由系统安全区定位（AppTopBar 背景自动延伸到状态栏），
        // 底部由 TabBar 铺满到屏幕最底，避免手势条区域露出白色。
        .ignoresSafeArea(edges: .bottom)
        .task { await initialLoad() }
        .onChange(of: keyword) { value in onKeywordChange(value) }
    }

    private var searchAndTabs: some View {
        VStack(spacing: 0) {
            // 搜索胶囊
            HStack(spacing: 0) {
                SearchGlassIcon()
                ZStack(alignment: .leading) {
                    if keyword.isEmpty {
                        Text(t["searchPlaceholder"]).font(.system(size: rpxSp(28))).foregroundColor(Color(hex: 0xFF99A1B2)).lineLimit(1)
                    }
                    TextField("", text: Binding(get: { keyword }, set: { if $0.count <= 40 { keyword = $0 } }))
                        .font(.system(size: rpxSp(28)))
                        .foregroundColor(Color(hex: 0xFF333333))
                        .submitLabel(.search)
                        .onSubmit {
                            let kw = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
                            if kw != searchKey {
                                searchTask?.cancel()
                                searchKey = kw
                                page = 1
                                Task { await fetch(reset: true) }
                            }
                        }
                }
                .padding(.leading, rpx(16))
                if !keyword.isEmpty {
                    Button(action: { keyword = "" }) {
                        Text("✕").font(.system(size: rpxSp(28))).foregroundColor(Color(hex: 0xFF99A1B2))
                            .padding(.horizontal, rpx(10)).padding(.vertical, rpx(6))
                    }.buttonStyle(.plain)
                }
            }
            .padding(.horizontal, rpx(30))
            .frame(height: rpx(80))
            .background(Color.white)
            .clipShape(Capsule())

            // 一级分类
            HStack(spacing: 0) {
                ForEach(Array(categories.enumerated()), id: \.offset) { index, item in
                    let active = !searching && currentTab == index
                    VStack(spacing: 0) {
                        Text(item.str("categoryName"))
                            .font(.system(size: rpxSp(28), weight: active ? .medium : .regular))
                            .foregroundColor(active ? Color(hex: 0xFF4080FF) : Color(hex: 0xFF333333))
                        RoundedRectangle(cornerRadius: rpx(2))
                            .fill(active ? Color(hex: 0xFF4080FF) : Color.clear)
                            .frame(width: rpx(40), height: rpx(4))
                            .padding(.top, rpx(4))
                    }
                    .padding(.bottom, rpx(8))
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        currentTab = index
                        currentSub = 0
                        categoryId = item.long("id")
                        page = 1
                        searchTask?.cancel()
                        keyword = ""
                        searchKey = ""
                        Task { await fetch(reset: true) }
                    }
                }
            }
            .padding(.top, rpx(40))

            // 二级分类
            let children = currentTab < categories.count ? categories[currentTab].arr("children") : []
            if !searching && !children.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: rpx(20)) {
                        ForEach(Array(children.enumerated()), id: \.offset) { index, item in
                            let active = currentSub == index
                            Text(item.str("categoryName"))
                                .font(.system(size: rpxSp(26), weight: active ? .medium : .regular))
                                .foregroundColor(active ? Color(hex: 0xFF4080FF) : Color(hex: 0xFF667085))
                                .padding(.horizontal, rpx(28)).padding(.vertical, rpx(10))
                                .background(active ? Color(hex: 0xFFE8F0FF) : Color(hex: 0xFFF5F7FA))
                                .clipShape(Capsule())
                                .onTapGesture {
                                    currentSub = index
                                    categoryId = item.long("id")
                                    page = 1
                                    Task { await fetch(reset: true) }
                                }
                        }
                    }
                }
                .padding(.top, rpx(24))
            }
        }
        .padding(.horizontal, rpx(32))
        .padding(.top, rpx(30))
    }

    private func initialLoad() async {
        loading = true
        if let data = try? await Api.getGoodsCategory() {
            categories = asJOs(data)
            if let first = categories.first {
                categoryId = first.long("id")
                page = 1
                await fetch(reset: true)
            } else {
                loading = false
            }
        } else {
            loading = false
        }
    }

    private func onKeywordChange(_ value: String) {
        let kw = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if kw == searchKey { return }
        searchTask?.cancel()
        searchTask = Task {
            if !kw.isEmpty {
                try? await Task.sleep(nanoseconds: 400_000_000)
                if Task.isCancelled { return }
            }
            await MainActor.run {
                searchKey = kw
                page = 1
            }
            await fetch(reset: true)
        }
    }

    private func loadMore() {
        page += 1
        Task { await fetch(reset: false) }
    }

    private func fetch(reset: Bool) async {
        reqSeq += 1
        let seq = reqSeq
        loading = true
        let kw = searchKey.trimmingCharacters(in: .whitespacesAndNewlines)
        var params: JO = ["pageNum": page, "pageSize": 10, "sort": 0]
        if !kw.isEmpty { params["keyword"] = kw } else { params["categoryId"] = categoryId }
        do {
            let data = try await Api.getGoods(params)
            if seq != reqSeq { return }
            let obj = asJO(data)
            let list = obj?.arr("list") ?? []
            if reset { goods = [] }
            goods.append(contentsOf: list)
            noMore = (obj?.int("totalPage") ?? 0) <= page
        } catch {
            if seq == reqSeq {
                if page > 1 { page -= 1 }
                toast(error.apiMessage)
            }
        }
        if seq == reqSeq { loading = false }
    }
}

private struct MallGoodsCard: View {
    let item: JO
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack {
                verticalGradient([Color(hex: 0xFFE0E3FF), Color(hex: 0xFFF0F2FF)])
                NetImage(item.str("mainImage")).frame(maxWidth: .infinity, maxHeight: .infinity).clipped()
            }
            .frame(height: rpx(216))

            VStack(alignment: .leading, spacing: 0) {
                Text(item.str("productName"))
                    .font(.system(size: rpxSp(28)))
                    .foregroundColor(Color(hex: 0xFF333333))
                    .lineLimit(2)
                    .padding(.bottom, rpx(12))
                Text("¥" + item.money("minPrice"))
                    .font(.system(size: rpxSp(32), weight: .medium))
                    .foregroundColor(Color(hex: 0xFFFF4D4F))
            }
            .padding(.horizontal, rpx(24)).padding(.vertical, rpx(20))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(hex: 0xFFF7F8FA))
        .clipShape(RoundedRectangle(cornerRadius: rpx(20)))
        .contentShape(Rectangle())
    }
}

private struct SearchGlassIcon: View {
    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Circle().stroke(Color(hex: 0xFFB0B7C3), lineWidth: rpx(3))
                .frame(width: rpx(28), height: rpx(28))
            Rectangle().fill(Color(hex: 0xFFB0B7C3))
                .frame(width: rpx(12), height: rpx(3))
                .rotationEffect(.degrees(45))
                .offset(x: rpx(4), y: rpx(2))
        }
        .frame(width: rpx(32), height: rpx(32))
    }
}

// MARK: - 购物车

struct CartScreen: View {
    @EnvironmentObject var router: Router
    @State private var shops: [JO] = []
    @State private var loading = true
    @State private var editMode = false
    @State private var deleteTarget: JO?
    @State private var showDeleteConfirm = false
    @State private var changingIds: Set<Int64> = []
    @State private var settling = false
    private let t = T("shopCar")

    private var allValidItems: [(Int, Int, JO)] {
        var out: [(Int, Int, JO)] = []
        for (si, shop) in shops.enumerated() {
            for (ii, item) in shop.arr("items").enumerated() where !item.bool("invalid") {
                out.append((si, ii, item))
            }
        }
        return out
    }

    private var allChecked: Bool {
        let valid = allValidItems
        return !valid.isEmpty && valid.allSatisfy { $0.2.int("checked") == 1 }
    }

    private var checkedItems: [(Int, Int, JO)] {
        allValidItems.filter { $0.2.int("checked") == 1 }
    }

    private var totalPrice: Double {
        checkedItems.reduce(0) { $0 + $1.2.num("salePrice") * Double($1.2.int("quantity")) }
    }

    private var totalCount: Int {
        checkedItems.reduce(0) { $0 + $1.2.int("quantity") }
    }

    var body: some View {
        ZStack {
            Color(hex: 0xFFF5F6F8).ignoresSafeArea()
            VStack(spacing: 0) {
                AppTopBar(title: t["title"], onBack: {
                    if router.path.isEmpty { router.switchTab(.home) } else { router.back() }
                })

                if loading {
                    LoadingBox()
                    Spacer()
                } else if shops.isEmpty {
                    VStack(spacing: 0) {
                        Text("🛒").font(.system(size: rpxSp(120))).opacity(0.4).padding(.bottom, rpx(30))
                        Text(t["emptyTip"]).font(.system(size: rpxSp(28))).foregroundColor(Color(hex: 0xFF999999)).padding(.bottom, rpx(50))
                        Button(action: { router.switchTab(.mall) }) {
                            Text(t["goShop"]).font(.system(size: rpxSp(28))).foregroundColor(.white)
                                .padding(.horizontal, rpx(60)).frame(height: rpx(72))
                                .background(Primary).clipShape(Capsule())
                        }.buttonStyle(.plain)
                    }
                    .padding(.top, rpx(180))
                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(Array(shops.enumerated()), id: \.offset) { si, shop in
                                shopCard(si: si, shop: shop).padding(.bottom, rpx(24))
                            }
                        }
                        .padding(.horizontal, rpx(24)).padding(.vertical, rpx(20))
                    }
                }

                if !shops.isEmpty { bottomBar }
            }

            ConfirmDialog(show: showDeleteConfirm, title: t["tip"], message: t["confirmDelete"],
                          onConfirm: confirmDelete, onDismiss: { showDeleteConfirm = false }).zIndex(100)
        }
        .task { await load() }
    }

    private func shopCard(si: Int, shop: JO) -> some View {
        let items = shop.arr("items")
        let valid = items.filter { !$0.bool("invalid") }
        let shopChecked = !valid.isEmpty && valid.allSatisfy { $0.int("checked") == 1 }
        return VStack(spacing: 0) {
            HStack(spacing: 0) {
                CheckBoxMark(checked: shopChecked) {
                    let target = shopChecked ? 0 : 1
                    updateItems(si) { list in
                        for i in list.indices where !list[i].bool("invalid") { list[i]["checked"] = target }
                    }
                }
                Text("🏪").font(.system(size: rpxSp(32))).padding(.horizontal, rpx(12))
                Text(shop.str("merchantName")).font(.system(size: rpxSp(28), weight: .medium)).foregroundColor(Color(hex: 0xFF222222))
                Spacer()
            }
            .padding(.horizontal, rpx(20)).padding(.vertical, rpx(24))

            ForEach(Array(items.enumerated()), id: \.offset) { ii, item in
                itemRow(si: si, ii: ii, item: item)
            }
        }
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: rpx(16)))
    }

    private func itemRow(si: Int, ii: Int, item: JO) -> some View {
        let invalid = item.bool("invalid")
        let spec = JO.specText(item.obj("specValues"))
        return ZStack {
            HStack(spacing: 0) {
                CheckBoxMark(checked: item.int("checked") == 1) {
                    if !invalid {
                        let target = item.int("checked") == 1 ? 0 : 1
                        updateItem(si, ii) { $0["checked"] = target }
                    }
                }
                NetImage(item.str("productImage"))
                    .frame(width: rpx(160), height: rpx(160))
                    .clipShape(RoundedRectangle(cornerRadius: rpx(12)))
                    .padding(.leading, rpx(20))
                VStack(alignment: .leading, spacing: 0) {
                    Text(item.str("productName"))
                        .font(.system(size: rpxSp(28)))
                        .foregroundColor(Color(hex: 0xFF222222))
                        .lineLimit(2)
                        .padding(.trailing, rpx(80))
                    if !spec.isEmpty {
                        Text(spec).font(.system(size: rpxSp(24))).foregroundColor(Color(hex: 0xFF999999)).padding(.top, rpx(8))
                    }
                    HStack(spacing: 0) {
                        Text("¥\(item.money("salePrice"))")
                            .font(.system(size: rpxSp(32), weight: .semibold))
                            .foregroundColor(Color(hex: 0xFFFF3B30))
                        Spacer()
                        StepperView(value: item.int("quantity"), onMinus: { changeQuantity(si, ii, delta: -1) }, onPlus: { changeQuantity(si, ii, delta: 1) })
                    }
                    .padding(.top, 6)
                }
                .padding(.leading, 10)
                if editMode {
                    Button(action: {
                        deleteTarget = item
                        showDeleteConfirm = true
                    }) {
                        Text(t["deleteBtn"]).font(.system(size: rpxSp(22))).foregroundColor(TextSub)
                            .padding(.leading, rpx(12))
                    }.buttonStyle(.plain)
                }
            }
            .padding(.horizontal, rpx(20)).padding(.vertical, rpx(24))

            if invalid {
                ZStack {
                    Color.white.opacity(0.6)
                    Text(t["invalidText"])
                        .font(.system(size: rpxSp(24))).foregroundColor(.white)
                        .padding(.horizontal, rpx(24)).padding(.vertical, rpx(8))
                        .background(Color(hex: 0xFF999999))
                        .clipShape(Capsule())
                }
            }
        }
    }

    private var bottomBar: some View {
        HStack(spacing: 0) {
            CheckBoxMark(checked: allChecked) {
                let target = allChecked ? 0 : 1
                updateItems(0) { _ in }
                for si in shops.indices {
                    updateItems(si) { list in
                        for i in list.indices where !list[i].bool("invalid") { list[i]["checked"] = target }
                    }
                }
            }
            Text(t["selectAll"]).font(.system(size: rpxSp(26))).foregroundColor(Color(hex: 0xFF333333)).padding(.leading, rpx(12))
            Button(action: { editMode.toggle() }) {
                Text(editMode ? t["finish"] : t["manage"])
                    .font(.system(size: rpxSp(26))).foregroundColor(Primary).padding(.leading, rpx(30))
            }.buttonStyle(.plain)
            Spacer()
            if !editMode {
                Text(t["totalLabel"]).font(.system(size: rpxSp(26))).foregroundColor(Color(hex: 0xFF333333))
                Text("¥\(fmt2(totalPrice))")
                    .font(.system(size: rpxSp(36), weight: .semibold))
                    .foregroundColor(Color(hex: 0xFFFF3B30))
                    .padding(.leading, rpx(8))
                PrimaryButton("\(t["settle"])(\(totalCount))", height: rpx(72), fontSizeRpx: rpxSp(28), action: settle)
                    .frame(width: rpx(220))
                    .padding(.leading, rpx(24))
            } else {
                PrimaryButton(t["deleteBtn"], height: rpx(72), fontSizeRpx: rpxSp(28), action: batchDelete)
                    .frame(width: rpx(188))
            }
        }
        .padding(.horizontal, rpx(30)).padding(.vertical, rpx(20))
        // 安全区由系统自动让位给底部白条，不再额外叠加 safeAreaBottom；白色背景延伸到手势条区域
        .background(Color.white.ignoresSafeArea(edges: .bottom))
    }

    private func updateItem(_ si: Int, _ ii: Int, _ body: (inout JO) -> Void) {
        guard shops.indices.contains(si) else { return }
        var items = shops[si].arr("items")
        guard items.indices.contains(ii) else { return }
        body(&items[ii])
        shops[si]["items"] = items
    }

    private func updateItems(_ si: Int, _ body: (inout [JO]) -> Void) {
        guard shops.indices.contains(si) else { return }
        var items = shops[si].arr("items")
        body(&items)
        shops[si]["items"] = items
    }

    private func load() async {
        loading = true
        do {
            let data = try await Api.getCart()
            shops = asJOs(data)
        } catch {
            toast(error.apiMessage)
        }
        loading = false
    }

    private func changeQuantity(_ si: Int, _ ii: Int, delta: Int) {
        guard shops.indices.contains(si) else { return }
        let items = shops[si].arr("items")
        guard items.indices.contains(ii) else { return }
        let item = items[ii]
        let id = item.long("id")
        let quantity = item.int("quantity")
        let stock = item.int("availableStock")
        if delta > 0 && quantity >= stock {
            toast(t["stockLimitTip"])
            return
        }
        if delta < 0 && quantity <= 1 { return }
        if changingIds.contains(id) { return }
        let target = quantity + delta
        changingIds.insert(id)
        Task {
            do {
                _ = try await Api.editCartNum(["id": id, "quantity": target])
                updateItem(si, ii) { $0["quantity"] = target }
            } catch {
                toast(error.apiMessage.isEmpty ? "操作失败" : error.apiMessage)
            }
            changingIds.remove(id)
        }
    }

    private func settle() {
        if totalCount == 0 {
            toast(t["selectGoodsTip"])
            return
        }
        if settling { return }
        settling = true
        Task {
            do {
                let addrData = try await Api.getMyAddress()
                guard let addr = asJOs(addrData).first else {
                    settling = false
                    toast("请先添加收货地址")
                    router.push(.addressList(type: "0", orderId: ""))
                    return
                }
                let ids = checkedItems.map { $0.2.long("id") }
                let res = try await Api.addOrderSubmit(["cartIds": ids, "addressId": addr.long("id")])
                settling = false
                let orderId = asJO(res)?.arr("orders").first?.str("orderId") ?? ""
                if !orderId.isEmpty { router.push(.goodsOrderInfo(orderNo: orderId)) }
            } catch {
                settling = false
                toast(error.apiMessage)
            }
        }
    }

    private func batchDelete() {
        let ids = checkedItems.map { $0.2.long("id") }
        if ids.isEmpty {
            toast(t["selectGoodsTip"])
            return
        }
        Task {
            do {
                _ = try await Api.delCarts(["ids": ids])
                toast(t["deleteSuccess"])
                await load()
            } catch {
                toast(error.apiMessage.isEmpty ? "操作失败" : error.apiMessage)
            }
        }
    }

    private func confirmDelete() {
        showDeleteConfirm = false
        guard let item = deleteTarget else { return }
        deleteTarget = nil
        Task {
            do {
                _ = try await Api.delCart(item.long("id"))
                toast(t["deleteSuccess"])
                await load()
            } catch {
                toast(error.apiMessage.isEmpty ? "操作失败" : error.apiMessage)
            }
        }
    }
}

// MARK: - 我的

struct UserScreen: View {
    @EnvironmentObject var router: Router
    @EnvironmentObject var scan: ScanCoordinator
    @State private var user: JO?
    @State private var balance = 0.0
    @State private var authStatus = 0
    @State private var cardCount = 0
    @State private var couponCount = 0
    @State private var showComing = false
    private let t = T("user")

    private let customerServiceURL = "https://work.weixin.qq.com/kfid/kfcbf5405cc827b67f1"

    private let homeMenu: [(String, String, Route?)] = [
        ("bindCard", "/static/user/menu1.png", .cardRedeem),
        ("cardPack", "/static/user/menu2.png", .cardMy),
        ("buyCard", "/static/user/menu3.png", .cardBuy(packageId: "")),
        ("profitWithdraw", "/static/user/menu8.png", .withdraw),
        ("washOrder", "/static/user/menu4.png", .washOrder),
        ("order", "/static/user/menu5.png", .goodsOrder(status: "0")),
        ("machine", "/static/user/menu1.png", .bindList)
    ]
    private let serviceMenu: [(String, String, Route?)] = [
        ("shippingAddress", "/static/user/menu11.png", .addressList(type: "0", orderId: "")),
        ("invoiceManage", "/static/user/menu12.png", .invoiceCenter),
        ("customerService", "/static/user/menu15.png", .customer(merchantId: "")),
        ("systemSetting", "/static/user/menu14.png", .settings)
    ]

    var body: some View {
        // 与 Android 一致：整页 edge-to-edge，880rpx 渐变从屏幕顶开始，内容顶部留白 206rpx
        ZStack(alignment: .bottom) {
            Color.white

            verticalGradient([Primary, Color.clear])
                .frame(height: rpx(880))
                .frame(maxWidth: .infinity)
                .frame(maxHeight: .infinity, alignment: .top)

            ScrollView {
                VStack(spacing: 0) {
                    userHeader
                    walletCard.padding(.top, rpx(32))
                    MenuPanel(title: t["homeMenuTitle"], entries: homeMenu) { label, route in
                        if user == nil { router.push(.login) }
                        else if let route = route { router.push(route) }
                        else { showComing = true }
                    }
                    MenuPanel(title: t["serviceMenuTitle"], entries: serviceMenu) { label, route in
                        if user == nil {
                            router.push(.login)
                        } else if label == "customerService" {
                            openCustomerService()
                        } else if let route = route {
                            router.push(route)
                        }
                    }
                }
                .padding(.horizontal, rpx(32))
                // Android LazyColumn contentPadding.top = rpx(206)
                .padding(.top, rpx(206))
                .padding(.bottom, tabPageBottomPadding(38))
            }
            .scrollIndicators(.hidden)

            MainTabBar(current: .user, onSelect: { router.switchTab($0) }, onCart: { router.push(.cart) }, onScan: {
                scan.scan { raw in openScan(raw, router: router, fallback: t["scanHint"]) }
            })

            ConfirmDialog(show: showComing, title: t["warmTip"], message: t["functionComingSoon"], showCancel: false,
                          onConfirm: { showComing = false }, onDismiss: { showComing = false }).zIndex(100)
        }
        .ignoresSafeArea()
        .task { await load() }
    }

    private var userHeader: some View {
        HStack(spacing: 0) {
            NetImage("/static/user/avatar.png")
                .frame(width: rpx(120), height: rpx(120))
                .clipShape(Circle())
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 0) {
                    let phone = user?.str("phone") ?? ""
                    Text(phone.isEmpty ? t["notLoggedIn"] : phone)
                        .font(.system(size: rpxSp(32), weight: .bold))
                        .foregroundColor(TextMain)
                        .onTapGesture { if user == nil { router.push(.login) } }
                    if !phone.isEmpty && authStatus == 0 {
                        Text(t["auth1"])
                            .font(.system(size: rpxSp(20))).foregroundColor(Color(hex: 0xFF666666))
                            .padding(.horizontal, rpx(10)).frame(height: rpx(32))
                            .overlay(RoundedRectangle(cornerRadius: rpx(8)).stroke(Color(hex: 0xFF666666), lineWidth: rpx(2)))
                            .padding(.leading, rpx(30))
                            .onTapGesture { router.push(.auth) }
                    }
                    if !phone.isEmpty && authStatus > 0 {
                        HStack(spacing: 0) {
                            NetImage("/static/user/auth.png", contentMode: .fit)
                                .frame(width: rpx(24), height: rpx(24)).padding(.trailing, rpx(4))
                            Text(t["auth2"]).font(.system(size: rpxSp(20))).foregroundColor(Color(hex: 0xFF549BFF))
                        }
                        .padding(.horizontal, rpx(10)).frame(height: rpx(32))
                        .overlay(RoundedRectangle(cornerRadius: rpx(8)).stroke(Color(hex: 0xFF549BFF), lineWidth: rpx(2)))
                        .padding(.leading, rpx(30))
                    }
                }
                Spacer()
                HStack(spacing: 0) {
                    statItem("follow", "0")
                    statItem("fans", "0")
                    statItem("collect", "0")
                    Spacer()
                    NetImage("/static/user/raing.png", contentMode: .fit)
                        .frame(width: rpx(40), height: rpx(40)).padding(.leading, rpx(20))
                }
                Spacer()
            }
            .padding(.leading, rpx(20))
            .frame(height: rpx(120))
        }
    }

    private func statItem(_ key: String, _ value: String) -> some View {
        HStack(spacing: 0) {
            Text(t[key]).font(.system(size: rpxSp(20))).foregroundColor(Color(hex: 0xFF828AAB))
            Text(value).font(.system(size: rpxSp(24))).foregroundColor(TextMain).padding(.leading, rpx(10))
        }
        .padding(.trailing, rpx(40))
    }

    private var walletCard: some View {
        ZStack(alignment: .topLeading) {
            NetImage("/static/user/moneyBack.png").frame(maxWidth: .infinity, maxHeight: .infinity).clipped()
            VStack(alignment: .leading, spacing: 0) {
                Text(t["accountBalance"]).font(.system(size: rpxSp(24))).foregroundColor(.white)
                HStack(alignment: .bottom, spacing: 0) {
                    Text("￥").font(.system(size: rpxSp(24))).foregroundColor(.white)
                    Text(fmt2(balance)).font(.system(size: rpxSp(40), weight: .bold)).foregroundColor(.white)
                }
                HStack(spacing: 0) {
                    walletStat("points", "0") {}
                    walletStat("washCard", "\(cardCount)") { router.push(.cardMy) }
                    walletStat("goodsCoupon", "0") {}
                    walletStat("washCoupon", "\(couponCount)") {
                        if user == nil { router.push(.login) } else { router.push(.couponList(select: false)) }
                    }
                }
                .padding(.top, rpx(32))
            }
            .padding(.leading, rpx(34)).padding(.trailing, rpx(34)).padding(.top, rpx(12))
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

            HStack(spacing: 0) {
                Spacer()
                Text("· \(t["myWallet"])")
                    .font(.system(size: rpxSp(20))).foregroundColor(Color(hex: 0xFFF0C090))
                    .padding(.top, rpx(18)).padding(.trailing, rpx(196))
            }
        }
        .frame(height: rpx(224))
        .contentShape(Rectangle())
        .onTapGesture { router.push(.money) }
    }

    private func walletStat(_ key: String, _ value: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 0) {
                Text(value).font(.system(size: rpxSp(28))).foregroundColor(TextMain)
                Text(t[key]).font(.system(size: rpxSp(24))).foregroundColor(TextMain).padding(.top, rpx(4))
            }
            .frame(maxWidth: .infinity)
        }.buttonStyle(.plain)
    }

    private func openCustomerService() {
        if let url = URL(string: customerServiceURL) {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
        } else {
            toast("没有可打开客服链接的应用")
        }
    }

    private func load() async {
        async let userReq = try? await Api.getUser()
        async let balanceReq = try? await Api.MyPackage()
        async let authReq = try? await Api.getMyAuth()
        async let cardReq = try? await Api.getMyRedeemCodes(["pageNum": 1, "pageSize": 1000, "isUse": 1])
        async let couponReq = try? await Api.getDouyinBindings(["couponStatus": "available"])

        if let obj = asJO(await userReq) {
            user = obj
            Store.saveUser(obj)
        }
        balance = asJO(await balanceReq)?.num("balance") ?? 0
        authStatus = asJO(await authReq)?.int("status") ?? 0
        cardCount = asJO(await cardReq)?.arr("list").count ?? 0
        let couponData = await couponReq
        if let data = couponData {
            if let list = data as? [Any] {
                couponCount = list.count
            } else if let obj = asJO(data) {
                couponCount = obj.arr("list").count
            } else {
                couponCount = 0
            }
        } else {
            couponCount = 0
        }
    }
}

private struct MenuPanel: View {
    let title: String
    let entries: [(String, String, Route?)]
    let onClick: (String, Route?) -> Void
    private let t = T("user")

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(.system(size: rpxSp(28), weight: .bold))
                .foregroundColor(TextMain)
                .padding(.leading, rpx(40))
            let rows = stride(from: 0, to: entries.count, by: 4).map { Array(entries[$0..<min($0 + 4, entries.count)]) }
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                HStack(spacing: 0) {
                    ForEach(Array(row.enumerated()), id: \.offset) { _, entry in
                        Button(action: { onClick(entry.0, entry.2) }) {
                            VStack(spacing: 0) {
                                NetImage(entry.1, contentMode: .fit).frame(width: rpx(48), height: rpx(48))
                                Text(t[entry.0])
                                    .font(.system(size: rpxSp(24)))
                                    .foregroundColor(TextMain)
                                    .lineLimit(1)
                                    .padding(.top, rpx(8))
                            }
                            .frame(maxWidth: .infinity)
                        }.buttonStyle(.plain)
                    }
                    ForEach(Array(0..<max(0, 4 - row.count)), id: \.self) { _ in Spacer().frame(maxWidth: .infinity) }
                }
                .padding(.top, rpx(30))
            }
        }
        .padding(.vertical, rpx(34))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(hex: 0xFFF7F7F7))
        .clipShape(RoundedRectangle(cornerRadius: rpx(24)))
        .padding(.top, rpx(32))
    }
}