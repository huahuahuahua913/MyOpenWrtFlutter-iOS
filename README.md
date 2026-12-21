# MyOpenWrtFlutter

一款基于 Flutter 的 OpenWrt / ImmortalWrt 路由器管理应用，通过 ubus JSON-RPC 获取路由器状态并执行管理操作，支持深色与浅色主题，界面采用 iOS 26 Liquid Glass（液态玻璃）风格：悬浮胶囊导航、玻璃卡片与镜面高光描边。

## 下载

[下载最新 app-release.apk](https://github.com/xumks/MyOpenWrtFlutter/releases/latest/download/app-release.apk)

当前版本：`0.1.0+1`

## 功能

- **系统概览**：设备型号、固件与内核版本、运行时间、系统负载、内存及 Swap 使用情况
- **网络接口**：接口状态、IPv4/IPv6 地址和收发流量统计，支持重启接口
- **设备管理**：DHCP 客户端查询、静态 IP 绑定、按 MAC 地址拉黑或解除拉黑
- **WiFi 状态**：SSID、信道、加密方式、已连接客户端及信号强度，支持修改 WiFi 名称与密码
- **服务与插件**：搜索和筛选服务，查看运行状态，管理启停、重启及开机自启
- **OpenClash**：运行状态、代理模式、订阅新增/编辑/启停/删除及订阅更新
- **连接设置**：路由器地址、端口、账号密码、HTTPS 与自签名证书支持

## 页面截图

| 系统概览 | 网络接口 | 设备管理 |
| --- | --- | --- |
| ![系统概览](https://raw.githubusercontent.com/xumks/MyOpenWrtFlutter/main/screenshots/01_dashboard.png) | ![网络接口](https://raw.githubusercontent.com/xumks/MyOpenWrtFlutter/main/screenshots/02_network.png) | ![设备管理](https://raw.githubusercontent.com/xumks/MyOpenWrtFlutter/main/screenshots/03_devices.png) |

| WiFi 状态 | 服务与插件 | OpenClash |
| --- | --- | --- |
| ![WiFi 状态](https://raw.githubusercontent.com/xumks/MyOpenWrtFlutter/main/screenshots/04_wifi.png) | ![服务与插件](https://raw.githubusercontent.com/xumks/MyOpenWrtFlutter/main/screenshots/05_services.png) | ![OpenClash](https://raw.githubusercontent.com/xumks/MyOpenWrtFlutter/main/screenshots/06_openclash.png) |

## 技术栈

- Flutter / Dart
- iOS 26 Liquid Glass 风格界面（BackdropFilter 模糊 + 饱和度提升 + 镜面高光）
- `shared_preferences` 本地配置存储
- ubus JSON-RPC over HTTP

## 构建

建议使用 Flutter 3.44.8 或兼容版本，并配置 Android SDK 与 JDK 17。

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

发布版 APK 输出路径：

```text
build/app/outputs/flutter-apk/app-release.apk
```

### iOS 构建

iOS 版需要 macOS + Xcode（建议 Xcode 26，以获得 iOS 26 SDK 与液态玻璃图标渲染）。

```bash
pip install pillow && python3 tool/install_icons.py  # 生成图标（仓库不存二进制 PNG）
flutter pub get
open ios/Runner.xcworkspace
```

在 Xcode 里选择 Runner target → Signing & Capabilities，勾选
Automatically manage signing 并选择你的 Apple ID 团队，然后连接 iPhone 运行。
免费 Apple ID 签名的应用约 7 天后过期，需要重新安装；
长期使用或 TestFlight 需要付费开发者账号。

没有 Mac 时，可以用仓库自带的 GitHub Actions 工作流
（`.github/workflows/ios.yml`）在 macOS runner 上编译未签名 IPA，
再用 AltStore / SideStore / Sideloadly 以自己的 Apple ID 签名安装。

首次连接路由器时，iOS 会弹出「本地网络」权限请求，请选择允许，
否则无法访问 192.168.x.x 等局域网地址（可在系统设置 → 隐私与安全性
→ 本地网络中重新开启）。应用已在 Info.plist 中声明本地网络用途，
并允许局域网 HTTP 连接（`NSAllowsLocalNetworking`）。

## 使用

安装后进入「设置」，填写路由器地址、端口和登录凭据。凭据仅保存在本机应用的 SharedPreferences 中，不包含在源码仓库内。

> 管理操作会直接修改路由器配置，请确认目标路由器与操作内容后再执行。
