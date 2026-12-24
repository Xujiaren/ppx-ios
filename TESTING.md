# 没有 Mac 怎么测试 iOS 端

本文件给出一套「Windows 上能做的验证」+「不买 Mac 也能跑起来看界面」的路线。所有命令都假设在仓库根目录执行。

---

## 0. 已在本机（Windows）完成的验证

Windows 上没有 Xcode / SwiftUI，无法做**类型检查**和**运行**，但可以做**语法级验证**：

```powershell
# 首次安装解析器（已装过可跳过）
python -m pip install tree-sitter tree-sitter-swift
# 解析 ios/PinPinWash 下全部 .swift，报告 ERROR / MISSING 节点
python ios\tools\swift_syntax_check.py
```

当前结果：`checked 35 files, files with syntax errors: 0`。该检查已经实际抓出并修掉 4 处问题（`PetScreens.swift` 一处括号写错、一处参数名 `any` 与 Swift 关键字冲突、3 处 `if let x = await ...` 写法改为先取值再判断）。

如果想再进一步：

- 安装 Swift for Windows 工具链（`winget install Swift.Toolchain`，需管理员权限），执行 `swiftc -parse ios\PinPinWash\**\*.swift` 可用官方解析器再扫一遍语法；`Core\Json.swift`、`Core\Fmt.swift` 这类纯 Foundation 文件还能在 Windows 上直接编译跑小测试。
- 但 `import SwiftUI / UIKit` 的文件在 Windows 上无法通过类型检查，**真正的编译和界面验证必须用 macOS 环境**。

---

## 1. 方案一（推荐，0 成本起）：云端 macOS 构建 + 浏览器里点界面

思路：用云端 macOS 机器把工程**免签名编译成模拟器包 `PinPinWash.app`**（不需要 Apple 开发者账号），下载 zip 后上传到 Appetize.io，在 Windows 浏览器里直接操作 iOS 模拟器。

### 1.1 让代码能进入云端 CI

当前仓库远端是 Gitee，而 GitHub Actions / Codemagic 不直接支持 Gitee，需要先把 `ios/` 目录推一份到 GitHub（新建一个临时仓库即可，注意别把 Android 的 `.gradle` 缓存推上去，或直接用 `git subtree`/单独建仓库只放 `ios/`）。

### 1.2 两条 CI 路线（配置已写好，复制到对应位置即可）

**A. GitHub Actions**（私有库每月约 200 分钟 macOS 额度，公开库免费不限）

1. 仓库（`ppx-ios`）已内置 `.github/workflows/ios-build.yml`，无需再复制；推送到 `main` 或手动 Run workflow 即可。
2. 进入 GitHub 仓库 Actions → `iOS Simulator Build` → Run workflow。
3. 构建完成后在该次运行页面底部下载 Artifact：`PinPinWash-simulator.zip`。
4. 构建日志里如果出现 Swift 编译错误，就是需要修的类型问题；Pod 安装失败时工作流会自动回退为「不装 Pod 直接编译」（代码里微信/支付宝/IM 都有 `#if canImport` 降级分支，不影响其它页面）。

**B. Codemagic**（每月约 500 分钟免费 macOS M2 额度，构建日志和产物更直观）

1. 用 GitHub 登录 Codemagic，授权仓库，选择「Use codemagic.yaml」。
2. 把 `ios/ci/codemagic.yaml` 复制到 GitHub 仓库根目录（Codemagic 只读仓库根目录的 `codemagic.yaml`）。
3. 启动 `ios-simulator-build` 工作流，结束后在 Artifacts 下载 `PinPinWash-simulator.zip`。

> 国内另有腾讯云 CODING、阿里云效等提供 macOS 构建节点的服务，同样可导入 Gitee 仓库，命令与本文件中的 `xcodebuild` 一行相同；计费/是否有免费额度以各家当期页面为准。

### 1.3 在 Windows 浏览器里运行

1. 打开 https://appetize.io ，注册后上传 `PinPinWash-simulator.zip`（里面是 `PinPinWash.app`）。
2. 选择一个 iPhone 机型（建议 iPhone 14/15，iOS 16+），浏览器里就会出现一台可点击的 iOS 模拟器。
3. 可以测：启动流程、首页/商城/购物车/我的、登录页交互、洗护下单、钱包、卡包、地址、优惠券、宠物档案、设备列表、发票中心、订单/售后/评价等**界面样式和接口联调**（模拟器能访问 `https://app-test.shuchongpet.com`）。
4. 注意 Appetize 免费档有使用时长限制（用完后需要等重置或付费），Codemagic 同理按分钟计费，先点主流程。

---

## 2. 方案二：按小时租一台云 Mac（体验最完整）

想在 Xcode 里看预览、打断点、连真机，可以按小时租云 Mac：

- MacinCloud（Pay-As-You-Go，按小时计费，远程桌面连接）
- 或淘宝/支付宝上按天租实体 Mac mini（国内更省心，装好 Xcode 就能用）

连上后步骤和本机 Mac 一样：

```bash
cd ios
pod install
open PinPinWash.xcworkspace   # 选模拟器 Cmd+R；真机需在 Signing 里选自己的 Team
```

首次打开工程若 Xcode 提示转换/升级工程设置，直接确认即可。

---

## 3. 方案三：借一台 Mac

把 `ios/` 目录拷给有 Mac 的朋友/同事，执行 `pod install` → 打开 `PinPinWash.xcworkspace` → 模拟器运行即可。`PinPinWash.xcodeproj`、共享 Scheme（`PinPinWash.xcscheme`）、`Podfile`、`Info.plist`、资源都已备好，不需要额外配置。

---

## 4. 各能力在不同环境下的可测程度

| 能力 | 云端编译 + Appetize 模拟器 | 云 Mac 模拟器 | 真机 |
|---|---|---|---|
| 页面样式 / 交互 / 路由 | ✅ | ✅ | ✅ |
| 真实接口联调（登录、商城、洗护、宠物、发票…） | ✅（验证码登录可测；微信登录不行） | ✅ | ✅ |
| 多语言切换 / 缓存清理 / 实名上传 | ✅ | ✅ | ✅ |
| 扫码 | ⚠️ 模拟器无摄像头；可在代码里临时喂测试串，或直接走「扫一扫」外的入口 | ⚠️ 同左 | ✅ |
| 微信登录 / 微信支付 / 支付宝支付 | ❌ 只能看到「未集成/未安装」降级提示 | ❌（需真机 + 微信开放平台/支付宝后台配置） | ✅ 需 Apple 开发者签名 + 对应后台 |
| 腾讯云 IM 客服 | ⚠️ 未装 Pod 时是本地内存回退；装了 Pod 可连真实 IM | 同左 | ✅ |
| 地图定位 | ⚠️ 模拟器默认位置可在 Xcode 里模拟 | 可模拟位置 | ✅ 真实 GPS |
| 推送通知 | ❌ 未接入 APNs | 同左 | 待接入 |

> 真机安装需要 Apple 签名：免费 Apple ID 也可以签名装到自己手机（需 Xcode/云 Mac），上架或 TestFlight 则需要 99 美元/年的 Apple Developer 账号。

---

## 5. CI 上最常见的问题与处理

1. **`pod install` 失败**（如某个 SDK 版本在当前 Xcode 下不可用）
   - 工作流已做回退：装不上就直接编译 `PinPinWash.xcodeproj`，代码里的 `#if canImport(WechatOpenSDK/AlipaySDK/ImSDK_Plus)` 会自动走降级分支。
   - 想彻底解决：在 `ios/Podfile` 里调整版本号或注释掉对应 `pod` 行再提交。
2. **`Signing for "PinPinWash" requires a development team`**
   - 模拟器构建已传 `CODE_SIGNING_ALLOWED=NO`，不需要团队；真机才需要。
3. **Swift 类型错误**
   - 把 Xcode/Codemagic 的报错日志（文件名 + 行号 + 报错文本）贴回来，对照修改即可。这也是本项目当前唯一还没做过的验证环节（本机无编译器）。
4. **模拟器秒退**
   - 看日志里是否 `dyld: Library not loaded`（Pod 未装/未嵌入），改用 `-project` 无 Pod 构建即可。