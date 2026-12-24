platform :ios, '16.0'
inhibit_all_warnings!
use_frameworks!

# 拼拼洗 iOS 端依赖（与 Android 原生端第三方 SDK 一一对应）
# 若暂时不安装某些 SDK，工程仍可编译：Swift 代码通过 `#if canImport(...)` 做了降级处理（扫码/IM/支付/定位）。
target 'PinPinWash' do
  # 微信 OpenSDK：登录、微信支付、分享（模块名 WechatOpenSDK）
  pod 'WechatOpenSDK', '~> 2.0.4'
  # 支付宝 SDK：支付宝支付（模块名 AlipaySDK；若你的 Pod 源只提供 AlipaySDK-iOS，请改用该名称并在 Pay.swift 同步 canImport）
  # pod 'AlipaySDK-iOS', '~> 15.8'
  # 腾讯云 IM：客服会话（模块名 ImSDK_Plus）
  pod 'TencentIMSDK', '~> 8.0'

  # 高德地图（可选）：当前定位/地图选择使用系统 MapKit 实现，如需与 Android 高德完全一致可启用：
  # pod 'AMap3DMap-NO-IDFA', '~> 10.0'
end

post_install do |installer|
  installer.pods_project.targets.each do |t|
    t.build_configurations.each do |config|
      config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '16.0'
    end
  end
end