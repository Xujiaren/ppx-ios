import SwiftUI
import UIKit

@main
struct PinPinWashApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var router = Router()
    @StateObject private var toastCenter = ToastCenter.shared
    @StateObject private var scan = ScanCoordinator.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(router)
                .environmentObject(toastCenter)
                .environmentObject(scan)
                .onOpenURL { url in
                    if Pay.handleOpen(url) { return }
                    _ = WxCenter.shared.handleOpen(url)
                }
                .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { activity in
                    _ = WxCenter.shared.handleUniversalLink(activity)
                }
        }
    }
}

class AppDelegate: NSObject, UIApplicationDelegate {

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        WxCenter.shared.register()
        return true
    }

    func application(_ app: UIApplication, open url: URL, options: [UIApplication.OpenURLOptionsKey: Any] = [:]) -> Bool {
        if Pay.handleOpen(url) { return true }
        if WxCenter.shared.handleOpen(url) { return true }
        return false
    }

    func application(_ application: UIApplication, continue userActivity: NSUserActivity,
                     restorationHandler: @escaping ([UIUserActivityRestoring]?) -> Void) -> Bool {
        return WxCenter.shared.handleUniversalLink(userActivity)
    }
}

struct RootView: View {
    @EnvironmentObject var router: Router
    @EnvironmentObject var toastCenter: ToastCenter
    @EnvironmentObject var scan: ScanCoordinator

    var body: some View {
        ZStack {
            NavigationStack(path: $router.path) {
                rootScreen()
                    .navigationDestination(for: Route.self) { route in
                        RouteScreen(route: route)
                    }
                    .toolbar(.hidden, for: .navigationBar)
            }
            .tint(Primary)

            if let msg = toastCenter.message {
                VStack {
                    Spacer()
                    Text(msg)
                        .font(.system(size: 14))
                        .foregroundColor(.white)
                        .padding(.horizontal, 18).padding(.vertical, 10)
                        .background(Color.black.opacity(0.78))
                        .cornerRadius(8)
                        .padding(.horizontal, 30)
                    Spacer().frame(height: 120 + safeAreaBottom)
                }
                .allowsHitTesting(false)
                .transition(.opacity)
                .zIndex(2000)
            }
        }
        .fullScreenCover(isPresented: $scan.presenting) {
            ScanView { value in
                scan.onResult?(value)
            }
        }
        .onChange(of: scan.presenting) { presenting in
            if !presenting { scan.onResult = nil }
        }
        .onReceive(NotificationCenter.default.publisher(for: AppEvents.sessionExpired)) { _ in
            router.toLogin()
        }
    }

    @ViewBuilder
    private func rootScreen() -> some View {
        switch router.root {
        case .home: HomeScreen()
        case .mall: MallScreen()
        case .user: UserScreen()
        case .login: LoginScreen()
        }
    }
}

struct RouteScreen: View {
    let route: Route

    var body: some View {
        Group {
            switch route {
        case .login: LoginScreen()
        case .loginEdit: LoginEditScreen()
        case .agreement(let type): AgreementScreen(type: type)
        case .webview(let url, let title): WebViewScreen(url: url, title: title)
        case .money: MoneyScreen()
        case .withdraw: WithdrawScreen()
        case .washService(let sn, let size): WashServiceScreen(sn: sn, presetSize: size)
        case .washInfo(let orderNo): WashInfoScreen(orderNo: orderNo)
        case .washOrder: WashOrderScreen()
        case .cardMy: MyCardScreen()
        case .cardBuy(let packageId): BuyCardScreen(packageId: packageId)
        case .cardRedeem: BindCardScreen()
        case .addressList(let type, let orderId): AddressListScreen(type: type, orderId: orderId)
        case .addressEdit(let id): AddressEditScreen(id: id)
        case .auth: AuthScreen()
        case .settings: SettingsScreen()
        case .feedback: FeedbackScreen()
        case .petList: PetListScreen()
        case .petDetail(let id): PetDetailScreen(id: id)
        case .petAdd(let id): PetAddScreen(id: id)
        case .petDeworming(let petId): PetRecordScreen(petId: petId, kind: "deworming")
        case .petVaccine(let petId): PetRecordScreen(petId: petId, kind: "vaccine")
        case .petBath(let petId): PetRecordScreen(petId: petId, kind: "bath")
        case .goodsInfo(let id): GoodsInfoScreen(id: id)
        case .goodsOrder(let status): GoodsOrderScreen(status: status)
        case .goodsOrderInfo(let orderNo): GoodsOrderInfoScreen(orderNo: orderNo)
        case .logistics(let orderId): LogisticsScreen(orderId: orderId)
        case .afterAdd(let orderId): AfterAddScreen(orderId: orderId)
        case .afterInfo(let orderId): AfterInfoScreen(orderId: orderId)
        case .arbitration(let afterSaleId): ArbitrationScreen(afterSaleId: afterSaleId)
        case .customer(let merchantId): CustomerScreen(merchantId: merchantId)
        case .reviewList(let orderId): ReviewListScreen(orderId: orderId)
        case .reviewWrite(let orderId): ReviewWriteScreen(orderId: orderId)
        case .invoiceCenter: InvoiceCenterScreen()
        case .invoiceApply(let orderIds): InvoiceApplyScreen(orderIds: orderIds)
        case .invoiceInfo(let id): InvoiceInfoScreen(id: id)
        case .invoiceTitle: InvoiceTitleScreen()
        case .machineMy: MyMachineScreen()
        case .machineList(let merchantId): MachineListScreen(merchantId: merchantId)
        case .machineOrder(let sn): MachineOrderScreen(sn: sn)
        case .bindList: BindListScreen()
        case .bindService(let sn, let machineId): BindServiceScreen(sn: sn, machineId: machineId)
        case .bindReport: ReportListScreen()
        case .bindReportAdd(let sn): ReportAddScreen(sn: sn)
        case .bindReportInfo(let id): ReportInfoScreen(id: id)
        case .couponList(let select): CouponListScreen(select: select)
        case .bridge(let q): BridgeScreen(q: q)
        case .cart: CartScreen()
            }
        }
        // 所有二级页使用自绘 AppTopBar，隐藏系统导航栏，避免出现双层导航栏
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden(true)
    }
}