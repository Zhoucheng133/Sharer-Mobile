<p align="center"><img src="assets/icon.png" width="96" alt="Sharer"></p>

# Sharer Mobile

[English](documents/en.md) · [桌面版](https://github.com/Zhoucheng133/Sharer-App) · [Sharer Core](https://github.com/Zhoucheng133/Sharer-Core) · [Sharer Web](https://github.com/Zhoucheng133/Sharer-Web)

把 Android 手机上的文件共享给同一局域网内的设备。手机运行内置的文件服务，接收方用浏览器即可预览、下载或上传文件。传输无需互联网或云端账号。

**支持 Android 7.0 及以上的 ARM64、ARMv7 和 x86_64 设备。** 本项目只维护 Android 版本。

## 开始共享

1. 将手机和接收设备连接到同一可信网络。
2. 在「文件」中点「添加文件」，从文件选择器或相册导入，也可以先新建文件夹。导入会在应用内创建副本。
3. 在「设置」中检查访问权限。新安装默认允许匿名只读访问。需要接收文件时，建议先添加账号，再关闭全局只读。
4. 在「共享」中点「开始共享」。在另一台设备上扫码，或在浏览器输入完整地址，例如 `http://192.168.1.20:8080`。点二维码可放大。
5. 传输期间请保持应用运行，完成后点「停止共享」。更改端口、账号或权限前也要先停止共享。

<p align="center">
  <img src="screenshots/cn/1.png" width="31%" alt="正在共享和访问二维码">
  <img src="screenshots/cn/2.png" width="31%" alt="共享目录中的文件">
  <img src="screenshots/cn/3.png" width="31%" alt="端口与账号权限设置">
</p>

长按文件可多选，再从菜单中复制、移动、分享或删除。复制或移动时，进入目标文件夹后再确认。搜索仅作用于当前目录。网页支持列表与网格视图、图片和文档预览，以及打包下载。

![浏览器中的共享目录](screenshots/cn/web.png)

## 谁可以访问

| 设置 | 浏览器权限 |
| --- | --- |
| 无账号 | 能连接到手机服务的任何人都可以访问 |
| 添加账号 | 所有访客必须登录。可以为各账号设置只读和已有子目录，如 `Photos/2026`。目录留空表示整个共享目录 |
| 全局只读 | 覆盖账号设置，只允许浏览、预览和下载 |
| 允许读写 | 访客还可以上传、新建文件夹、重命名、复制、移动和删除 |

服务监听所有网络接口，切换地址只改变显示的链接。HTTP 不加密密码或文件内容，请只在可信网络中使用。共享范围包含隐藏文件。应用使用 Android Keystore 保护本地账号配置。停止服务后登录会话失效。

升级会沿用原共享目录、有效端口、语言和已启用的旧账号。未启用账号时默认改为只读。卸载应用或清除数据会删除应用内副本，请先导出重要文件。

如果浏览器无法连接，先检查共享是否已启动，再刷新地址并选择同一网络的 IP。访客 Wi-Fi 的设备隔离、VPN 或系统后台限制也可能中断连接。端口被占用时可以改用 1024–65535 范围内的其他端口。

## 构建与验证

仓库已包含 ARM64 动态库。使用 Flutter 3.41.6、Dart 3.11.4、JDK 17 和 Android SDK 36 验证。

```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --release --target-platform android-arm64
```

APK 位于 `build/app/outputs/flutter-apk/app-release.apk`。当前 release 构建使用调试密钥，本地测试可用，发布前请配置自己的签名。调试版使用独立的 `.debug` 包名。更新 `assets/icon.png` 后运行 `dart run flutter_launcher_icons` 重新生成 Android 图标。

### 从源码更新内核

构建多架构 APK 或修改内核、网页时需要。macOS 或 Linux 上准备 Go 1.26、Bun 1.4、Node.js 22.13+ 和 Android NDK 28.2.13676358。如安装在其他位置，请设置 `ANDROID_NDK_HOME`。

```sh
git submodule update --init --recursive
./tool/build_core.sh
flutter build apk --release --target-platform android-arm64
```

脚本构建并嵌入网页，运行 Go 测试，交叉编译并检查导出符号，再将 `core/build/libserver.so` 复制到 `android/app/src/main/jniLibs/arm64-v8a/libserver.so`。Flutter 绑定见 [server.dart](lib/data/server.dart)，与 [library.go](core/library.go) 的账号 JSON 和只读整数指针接口配套。

## 手动发布 Android 版本

在 GitHub 的 Actions → [Android release](.github/workflows/android-release.yml) → Run workflow 中选择要发布的分支并手动运行。推送代码或标签不会触发发布。工作流固定使用 Flutter 3.41.6，构建三个架构的内核，执行测试并运行 `flutter build apk --split-per-abi --release`。签名校验通过后，GitHub Release 会单独附上 `armeabi-v7a`、`arm64-v8a` 和 `x86_64` 的 APK。

首次发布前，在仓库的 Settings → Secrets and variables → Actions 配置以下仓库密钥。后续版本请沿用同一签名，缺少密钥时工作流会停止。

| Secret | 内容 |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | 发布密钥库文件的单行 Base64 |
| `ANDROID_STORE_PASSWORD` | 密钥库密码 |
| `ANDROID_KEY_ALIAS` | 签名密钥别名 |
| `ANDROID_KEY_PASSWORD` | 签名密钥密码 |

先提交 `pubspec.yaml` 和 [documents/changelog.md](documents/changelog.md)。工作流从所选分支读取版本号，`2.0.0` 和 `2.0.0+42` 都对应 `v2.0.0`。如果 Release 已存在，工作流会报错退出。否则会复用已有标签或在所选提交上创建新标签，使用标签中的代码构建 APK，并以该标签中的更新日志全文作为发布正文。Android 构建号优先使用版本号中 `+` 后的数字，未指定时使用工作流运行序号加 2。
