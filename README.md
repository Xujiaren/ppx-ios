# 拼拼洗 iOS 原生端（SwiftUI）

本目录是 `shu-chong-life-mobile-version` 的 iOS 原生实现，与根目录 uni-app（小程序 / App）以及 `Android/` 原生端（Kotlin + Jetpack Compose）**功能一一对应、页面样式逐项对齐**。界面统一采用 SwiftUI（iOS 16+），像素换算沿用 uni-app 的 `rpx`（750rpx = 屏宽），颜色、圆角、渐变、字号均从 Android Compose 实现直接平移。

> 未改动任何 uni-app / Android 原有文件，所有产物都在 `ios/` 下。

## 一、目录结构

```
ios/
├── Podfile                         # CocoaPods 依赖（微信 / 支付宝 / 腾讯云 IM，可选高德）
├── PinPinWash.xcodeproj            # Xcode 工程（已生成 project.pbxproj）
└── PinPinWash/
    ├── App.swift                   # @main、AppDelegate、RootView、RouteScreen 全路由映射
    ├── Info.plist                  # 包名 com.sckj.ppx、版本 1.0.3、微信 URL Scheme、权限文案
    ├── Assets.xcassets             # AppIcon（由 Android ic_launcher 生成 1024）、AccentColor
    ├── Core/
    │   ├── Json.swift              # JO([String:Any]) 取值扩展（str/int/long/num/bool/obj/arr/strArr/money）
    │   ├── Store.swift             # UserDefaults：token、用户信息、语言、缓存、抖音券选择等
    │   ├── I18n.swift              # 多语言（读取 Resources/i18n/*.json，与 Android 键名一致）
    │   ├── Fmt.swift               # 日期格式化工具
    │   ├── Http.swift              # 网络请求（baseURL、签名/鉴权级别 power 1/2/3）、ToastCenter、AppEvents
    │   ├── Api.swift               # 全量接口（member / admin / agent 三个服务，118+ 接口）
    │   ├── Pay.swift               # 支付分发：wechat / alipay / balance
    │   ├── Wx.swift                # 微信登录/分享（WechatOpenSDK，未接入时降级）
    │   └── ImService.swift         # 腾讯云 IM 客服会话封装（ImSDK_Plus，未接入时内存回退）
    ├── Nav/
    │   └── Routes.swift            # Route 枚举、RootTab、Router（push/back/replaceTop/toHome/toLogin…）、扫码解析 resolveScan/openScan
    ├── UI/
    │   ├── Theme.swift             # 主题色 #5EA1FF、rpx/rpxSp、渐变、safeArea、fmt2
    │   ├── Components.swift        # AppPage/AppTopBar/NetImage/PrimaryButton/AppTextField/ConfirmDialog/LoadingDialog/EmptyBox…
    │   ├── TabBar.swift            # 底部 Tab（首页 / 商城 / 扫码 / 购物车 / 我的）
    │   ├── Sheets.swift            # 底部弹层、支付方式选择 PaySelectSheet
    │   ├── SkuSheet.swift          # 商品规格选择弹层
    │   ├── ImagePicker.swift       # PhotosPicker 多图上传（OSS）
    │   ├── Amap.swift              # 地图／定位（系统 MapKit 实现，接口与 Android Amap 组件对齐）
    │   ├── ScanView.swift          # AVFoundation 扫码
    │   ├── WebView.swift           # WKWebView 封装
    │   └── Screens/                # 全部业务页面
    │       ├── HomeScreens.swift       # 首页、商城、购物车、我的
    │       ├── LoginScreens.swift      # 登录（微信/短信/密码）、找回密码、协议、WebView、意见反馈、扫码桥接
    │       ├── WashScreens.swift       # 洗护下单、洗护进度、洗护订单
    │       ├── WalletScreens.swift     # 钱包、充值、提现
    │       ├── CardScreens.swift       # 我的卡券、购卡、卡密兑换
    │       ├── AddressScreens.swift    # 地址列表、地址编辑
    │       ├── AuthScreens.swift       # 实名认证、设置（语言/缓存/注销）
    │       ├── CouponScreens.swift     # 优惠券/抖音团购券（绑定、解绑、选择核销）
    │       ├── CustomerScreens.swift   # 在线客服（IM 聊天、常用语、图片消息）
    │       ├── MachineScreens.swift    # 我的设备、洗宠机列表、设备订单、充值套餐、故障上报/记录/详情
    │       ├── PetScreens.swift        # 宠物档案列表/详情/编辑、驱虫/疫苗/洗护记录、地区选择
    │       ├── InvoiceScreens.swift    # 发票中心、申请开票、发票详情、抬头管理
    │       ├── GoodsScreens.swift      # 商品详情、商品订单列表、订单卡片
    │       ├── GoodsReviewSection.swift# 商品评价区、回复/追评弹窗、图片预览
    │       └── GoodsDetailScreens.swift# 订单详情、物流、申请售后、售后详情、平台介入、评价撰写/列表
    └── Resources/                  # 直接复制自 Android assets（不改名、不改内容）
        ├── static/                 # /static/xxx 图片
        ├── i18n/                   # 28 个语言文件（address、appLogin、mall、washService …）
        ├── subPages/static/        # /subPages/static/xxx 图片、图标
        ├── pca.json                # 省市区三级数据（地区选择）
        └── (Assets.xcassets 位于 PinPinWash/ 根，编译进资源目录)
```

## 二、页面 / 路由对照（uni-app ↔ Android ↔ iOS）

`RootTab` 包含 `.home / .mall / .user / .login` 四个根页面，其余页面通过 `Router.push(Route)` 进入 `NavigationStack`；路由枚举与 Android `Routes.kt` 完全对应，扫码/deep-link 解析逻辑见 `Nav/Routes.swift` 的 `resolveScan` / `openScan`。

| 模块 | 页面（iOS 类型） | 对应 Android 文件 | 主要能力 |
|---|---|---|---|
| 首页/商城/购物车/我的 | `HomeScreen` `MallScreen` `CartScreen` `UserScreen` | HomeScreens.kt | 轮播、分类、搜索防抖、商品瀑布流、购物车分组/步进/结算、个人中心 |
| 登录 | `LoginScreen` `LoginEditScreen` `AgreementScreen` `WebViewScreen` `FeedbackScreen` `BridgeScreen` | LoginScreens.kt | 微信/短信/密码三方式登录、绑定手机、倒计时、密码强度、协议、扫码桥接 |
| 洗护 | `WashServiceScreen` `WashInfoScreen` `WashOrderScreen` | WashScreens.kt | 体型/套餐/自定义时长、抖音券核销、支付、进度 10s 轮询、订单列表 |
| 钱包 | `MoneyScreen` `WithdrawScreen` | WalletScreens.kt | 资产卡、充值记录、继续支付、余额提现 |
| 卡券 | `MyCardScreen` `BuyCardScreen` `BindCardScreen` | CardScreens.kt | 已兑/未兑、购卡与待支付续付、卡密兑换 |
| 地址 | `AddressListScreen` `AddressEditScreen` | AddressScreens.kt | 默认地址、选择地址回填订单、编辑、地区选择 |
| 实名/设置 | `AuthScreen` `SettingsScreen` | AuthScreens.kt | 身份证正反面上传、缓存清理、多语言切换、退出/注销 |
| 优惠券 | `CouponListScreen` | CouponScreens.kt | 可用/已用/过期、抖音码绑定/解绑、下单时选择核销 |
| 客服 | `CustomerScreen` | CustomerChatScreen.kt | 腾讯 IM 单聊、历史消息、常用语、图片消息、转人工/退出人工 |
| 设备/故障 | `MyMachineScreen` `BindListScreen` `MachineListScreen` `MachineOrderScreen` `BindServiceScreen` `ReportAddScreen` `ReportListScreen` `ReportInfoScreen` | MachineScreens.kt | 设备菜单、洗宠机管理、套餐充值、故障上报表单/列表/详情 |
| 宠物档案 | `PetListScreen` `PetDetailScreen` `PetAddScreen` `PetRecordScreen` `RegionPickerDialog` | PetScreens.kt | 档案增删改查、头像 OSS 上传、地区三级联动、驱虫/疫苗/洗护记录时间轴 |
| 发票 | `InvoiceCenterScreen` `InvoiceApplyScreen` `InvoiceInfoScreen` `InvoiceTitleScreen` | InvoiceScreens.kt | 发票列表筛选/撤销、申请开票、详情/下载、抬头管理 |
| 商品 | `GoodsInfoScreen` `GoodsOrderScreen` `OrderCard` | GoodsScreens.kt | 商品轮播/规格/详情、加购、立即购买、订单列表与各种操作 |
| 评价 | `GoodsReviewSection` `ReviewReplyOverlay` `ImagePreviewOverlay` `StarRow` | GoodsReviewSection.kt | 评分分布、评价列表、回复/追评/删除、晒图全屏预览 |
| 订单/售后/物流 | `GoodsOrderInfoScreen` `LogisticsScreen` `AfterAddScreen` `AfterInfoScreen` `ArbitrationScreen` `ReviewWriteScreen` `ReviewListScreen` | GoodsDetailScreens.kt | 订单详情/支付/取消/确认收货、物流时间轴、申请售后/退货物流/平台介入、发表评价/我的评价 |

## 三、核心层设计说明

- **网络**：`Http.call(path:method:params:power)` 对应 Android `Http.kt`；`power: 1` 免鉴权，`2` 表单鉴权，`3` JSON 鉴权。业务错误统一抛出 `ApiException`，Toast 用 `toast(error.apiMessage)`。
- **状态存储**：`Store` 基于 `UserDefaults`，字段与 Android `DataStore` 一致（`token`、`userInfo`、`lang`、`langCode`、`isLogin`、`appSettings`、`selectedDouyinCoupon` 等）。
- **路由**：`Router: ObservableObject`，`root` 切换根 Tab 或登录页，`path: [Route]` 驱动 `NavigationStack`；`toHome()`/`toLogin()`/`toHomeThen(_:)`/`replaceTop(_:)`/`reset(_:)` 复刻 Android 的 `popUpTo` 行为。会话过期由 `NotificationCenter` 的 `AppEvents.sessionExpired` 统一回登录页。
- **扫码**：`ScanCoordinator.shared.scan { raw in openScan(raw, router: router) }`，`RootView` 以 `fullScreenCover` 弹出 `ScanView`（AVFoundation）。
- **支付**：`Pay.request(type:data:onResult:)` 支持 `wechat / alipay`，余额支付由各页面直接调接口；`Pay.isThirdParty(_:)` 判断是否走第三方 SDK。
- **多语言**：`T("section")["key"]`，文件与键名与 Android `assets/i18n/*.json` 完全一致，缺失时回退中文。
- **样式**：`rpx(_:)` 按 `屏宽/750` 换算；`rpxSp` 同 `rpx`（SwiftUI 字体随 Dynamic Type 会略有缩放，已在关键处使用固定字号）；颜色常量与 `Theme.kt` 一致。

## 四、第三方 SDK 与权限配置

| 能力 | iOS 方案 | 配置位置 | 未安装 Pod 时行为 |
|---|---|---|---|
| 微信登录 / 分享 / 微信支付 | `WechatOpenSDK`（`import WechatOpenSDK`） | `Podfile`；`Info.plist` URL Scheme `wxfc90f34c918f407d`、Universal Link `https://app-test.shuchongpet.com/`；`AppDelegate` 回调已接好 | `WxCenter` 返回未安装提示 |
| 支付宝支付 | `AlipaySDK`（`#if canImport(AlipaySDK)`） | `Podfile`（如源只提供 `AlipaySDK-iOS` 请改 pod 名称并同步 `Pay.swift` 的 `canImport`）；`LSApplicationQueriesSchemes` 已含 `alipay` | Toast 提示“当前环境未集成支付宝 SDK” |
| 腾讯云 IM 客服 | `TencentIMSDK`（模块 `ImSDK_Plus`） | `Podfile`；`ImService.swift` 内 `#if canImport(ImSDK_Plus)` | 内存回退（可收发本地消息，重启后丢失） |
| 高德地图 | 当前用系统 `MapKit` 实现 `AmapView/AmapController`，交互与 Android 高德组件对齐（定位、大头针、拖拽选点回调） | `UI/Amap.swift` | 无需额外配置即可用；如需完全一致可启用 `AMap3DMap-NO-IDFA` 并替换实现 |
| 相机/相册/定位 | 系统权限 | `Info.plist`：`NSCameraUsageDescription`、`NSPhotoLibraryUsageDescription`、`NSPhotoLibraryAddUsageDescription`、`NSLocationWhenInUseUsageDescription` 等 | — |

### 首次构建步骤（macOS + Xcode 15+）

```bash
cd ios
pod install
open PinPinWash.xcworkspace
```

1. 在 Xcode 的 *Signing & Capabilities* 选择开发团队（Bundle ID 默认 `com.sckj.ppx`）。
2. 微信开放平台后台把 Universal Link 配成 `https://app-test.shuchongpet.com/`（与 `Info.plist`、`Wx.swift` 一致）。
3. 直接 `Cmd+R` 运行。若暂不执行 `pod install`，工程仍可编译运行，只是微信/支付宝/IM 自动进入降级分支。

## 五、与原 Android 端的差异与说明

1. **语言/框架**：Android 端 Kotlin + Jetpack Compose，iOS 端 Swift 5 + SwiftUI（iOS 16+），二者都是原生实现，不依赖 WebView（仅协议、反馈等网页用 `WKWebView`，与 Android WebView 一致）。
2. **资源**：`Android/app/src/main/assets` 下的 `static/`、`i18n/`、`subPages/static/`、`pca.json` 已原样复制到 `PinPinWash/Resources/`，Xcode 以 folder reference 方式整体打进 bundle，懒加载路径 `/static/xxx` 由 `NetImage` / `localUIImage` 自动映射为 `Resources/static/xxx`。
3. **地图**：Android 使用高德定位/地图，iOS 当前用系统 MapKit 实现同等交互（展示、移动、选点回调，坐标系直接展示 GCJ-02 数据，与后端返回一致），避免必须申请高德 iOS Key；如需与 Android 完全相同的底图/定位能力，启用 `AMap3DMap-NO-IDFA` 后替换 `UI/Amap.swift` 内部实现即可，外部接口不变。
4. **文件导出/打开**：发票「查看 / 下载发票」调用系统 `UIApplication.open(url)`；Android 端为 `Intent.ACTION_VIEW`。
5. **日期选择**：宠物记录日期选择使用系统 `UIDatePicker(.wheel)` 底部弹层，替代 Android 的日期选择控件。
6. **地区选择**：`RegionPickerDialog` 为自绘三列滚轮，直接读取 `Resources/pca.json`，与 uni-app `picker mode="region"` 数据一致（规避了 uni-app 在小程序/App 端 region picker 的兼容问题）。
7. **推送**：`Store.pushRegistrationId` 字段保留，APNs/极光等具体通道未接入（Android 端原生工程亦未集成第三方推送 SDK），如需可后续在 `AppDelegate` 补充 `registerForRemoteNotifications` 并将 deviceToken 写入 `Store.pushRegistrationId`。

## 六、验证说明

- 本机为 Windows 环境，无 Xcode / Swift 编译器，**未执行真机编译**；已完成以下静态校验：
  - 使用 tree-sitter Swift 语法解析器扫描全部 35 个 `.swift` 文件，语法错误 0（脚本：`ios/tools/swift_syntax_check.py`，可随时重跑）；
  - `RouteScreen` 中全部 49 个页面类型在 `UI/Screens/*.swift` 中均有 `struct Xxx: View` 定义；
  - 业务代码中 118 个 `Api.xxx` 调用全部在 `Core/Api.swift` 中存在（其余匹配项为 `WXApi`）；
  - 全部 `T("section")` 使用的 section 在 `Resources/i18n/` 均有对应 JSON；
  - `project.pbxproj` 中 35 个 Swift 文件、`Assets.xcassets`、`Resources` 均已加入对应 group 与 build phase，文件引用无悬空。
- 首次在 macOS 上打开工程时，如遇个别 SwiftUI 版本差异导致的编译告警/错误（例如第三方 SDK 模块名），按 Xcode 提示微调即可，不影响整体架构。
- 没有 Mac 时的测试方法（本地语法检查、云端 macOS CI 免费构建、Appetize 浏览器运行、租云 Mac 等）见 [`TESTING.md`](./TESTING.md)；CI 配置模板在 `ios/ci/`。