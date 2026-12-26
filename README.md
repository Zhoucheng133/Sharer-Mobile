<p align="center"><img src="assets/icon.png" width="96" alt="Sharer"></p>

# Sharer Mobile

[English](documents/en.md) · [桌面版](https://github.com/Zhoucheng133/Sharer-App) · [Sharer Core](https://github.com/Zhoucheng133/Sharer-Core) · [Sharer Web](https://github.com/Zhoucheng133/Sharer-Web)

把 Android 手机上的文件共享给同一局域网内的设备。手机运行内置的文件服务，接收方用浏览器即可预览、下载或上传文件。传输无需互联网或云端账号。

> [!NOTE]
> 本项目主要由 **Vibe Coding** 完成。如果你发现问题，欢迎提交 Issue 或 PR。

**支持 Android 7.0 及以上的 ARM64设备。** 本项目只维护 Android 版本。

## 开始共享

1. 将手机和接收设备连接到同一可信网络。
2. 在「文件」中点「添加文件」，从文件选择器或相册导入，也可以先新建文件夹。导入会在应用内创建副本。
3. 在「设置」的「共享服务」中选择网页、WebDAV 或同时开启两者，再检查访问权限。新安装默认允许匿名读写。开启共享前，建议添加账号限制访问，或开启全局只读以防止文件被修改和删除。
4. 在「共享」中点「开始共享」。网页可扫码或在浏览器中打开，例如 `http://192.168.1.20:8080`。使用 WebDAV 时，将对应地址（例如 `http://192.168.1.20:8080/dav`）复制到 WebDAV 客户端。点二维码可放大。
5. 传输期间请保持应用运行，完成后点「停止共享」。更改服务、端口、账号或权限前也要先停止共享。

<p align="center">
  <img src="screenshots/cn/1.png" width="31%" alt="正在共享和访问二维码">
  <img src="screenshots/cn/2.png" width="31%" alt="共享目录中的文件">
  <img src="screenshots/cn/3.png" width="31%" alt="端口与账号权限设置">
</p>

长按文件可多选，再从菜单中复制、移动、分享或删除。复制或移动时，进入目标文件夹后再确认。搜索仅作用于当前目录。网页支持列表与网格视图、图片和文档预览，以及打包下载。

![浏览器中的共享目录](screenshots/cn/web.png)

## 谁可以访问

网页和 WebDAV 共用端口、目录、账号和权限。默认只开启网页，升级也沿用此模式。仅开启 WebDAV 时，可以在设置中省略地址中的 `/dav`。WebDAV 用户名不能包含英文冒号。

| 设置 | 访问权限 |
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
./rebuild-core.sh
flutter build apk --release --target-platform android-arm64
```

脚本构建并嵌入网页，运行 Go 测试，交叉编译并检查导出符号，再将 `core/build/<abi>/libserver.so` 复制到 `android/app/src/main/jniLibs/<abi>/libserver.so`。Flutter 绑定见 [server.dart](lib/data/server.dart)，与 [library.go](core/library.go) 的 `StartServices` 接口配套，传入账号 JSON、只读标志和服务位掩码。

在 macOS 上可额外构建本机动态库，运行包含实际网页和 WebDAV 请求的集成测试。

```sh
(cd core && go build -buildmode=c-shared -o build/test-server.dylib .)
flutter test --dart-define=TEST_SERVER_LIBRARY=core/build/test-server.dylib
```
