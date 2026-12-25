<p align="center"><img src="../assets/icon.png" width="96" alt="Sharer"></p>

# Sharer Mobile

[简体中文](../README.md) · [Desktop app](https://github.com/Zhoucheng133/Sharer-App) · [Sharer Core](https://github.com/Zhoucheng133/Sharer-Core) · [Sharer Web](https://github.com/Zhoucheng133/Sharer-Web)

Share files from an Android phone with devices on the same local network. The phone hosts the web interface. Visitors can preview, download or upload files in a browser without an internet connection or a cloud account.

**Android only. Requires Android 7.0 or later on ARM64, ARMv7 or x86_64.**

## Start sharing

1. Connect both devices to the same trusted network.
2. In **Files**, tap **Add files** to import files or photos, or create a folder first. Imports are copies stored inside the app.
3. Check **Settings**. New installations allow anonymous, read-only access. To receive uploads, add an account first, then turn off **Read only for everyone**.
4. In **Sharing**, tap **Start sharing**. Scan the QR code or open the full address in another device's browser, such as `http://192.168.1.20:8080`. Tap the code to enlarge it.
5. Keep the app running during transfers. Tap **Stop sharing** when finished or before changing the port, accounts or permissions.

<p align="center">
  <img src="../screenshots/en/1.png" width="31%" alt="Active sharing and QR code">
  <img src="../screenshots/en/2.png" width="31%" alt="Shared files on the phone">
  <img src="../screenshots/en/3.png" width="31%" alt="Port and account permissions">
</p>

Long-press to select multiple items and use the menu to copy, move, share or delete them. For a copy or move, open the destination folder and confirm. Search covers the current folder. The browser supports list and grid views, image and document previews, and ZIP downloads.

![Shared files in a desktop browser](../screenshots/en/web.png)

## Access controls

| Setting | Browser access |
| --- | --- |
| No accounts | Anyone who can reach the server can connect |
| One or more accounts | Visitors must sign in. Each account can be read-only or restricted to an existing subfolder such as `Photos/2026`. Leave the folder blank to share the entire library |
| Read only for everyone | Overrides account permissions. Visitors can browse, preview and download |
| Read and write | Visitors can also upload, create folders, rename, copy, move and delete items |

The server listens on all interfaces. Switching addresses only changes the displayed link. HTTP sends passwords and files without encryption. Use a trusted network and check the shared folder for hidden files. Android Keystore protects the local account configuration. Stopping the server ends login sessions.

Upgrades keep the existing shared directory, valid port, language and enabled login. Anonymous access defaults to read-only after migration. Export important files before uninstalling or clearing app data, which removes the local copies.

If the browser cannot connect, confirm that sharing is on, refresh the address and select the IP for the same network. Guest Wi-Fi isolation, VPNs and background restrictions may interrupt access. If the port is busy, choose another from 1024 to 65535.

## Build and test

The ARM64 library is included. The build was tested with Flutter 3.41.6, Dart 3.11.4, JDK 17 and Android SDK 36.

```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --release --target-platform android-arm64
```

Find the APK at `build/app/outputs/flutter-apk/app-release.apk`. Release builds currently use the debug key for local testing. Configure your own signing key before publishing. Debug builds use a separate `.debug` application ID. After replacing `assets/icon.png`, run `dart run flutter_launcher_icons` to regenerate the Android icons.

### Rebuild the core

Required for multi-ABI builds and after changing the core or web interface. On macOS or Linux, install Go 1.26, Bun 1.4, Node.js 22.13+ and Android NDK 28.2.13676358. Set `ANDROID_NDK_HOME` for a custom installation.

```sh
git submodule update --init --recursive
./tool/build_core.sh
flutter build apk --release --target-platform android-arm64
```

The script builds and embeds the web UI, runs Go tests, cross-compiles the library, checks exports and copies `core/build/libserver.so` to `android/app/src/main/jniLibs/arm64-v8a/libserver.so`. The [Flutter bindings](../lib/data/server.dart) use the JSON account list and read-only integer pointer defined by [library.go](../core/library.go).

## Publish Android releases manually

In GitHub Actions, open [Android release](../.github/workflows/android-release.yml), select **Run workflow**, choose a branch and start the run. Pushes and tags do not trigger publication. The workflow pins Flutter 3.41.6, rebuilds the core for all three ABIs, runs tests and executes `flutter build apk --split-per-abi --release`. After signature checks it publishes separate APKs for `armeabi-v7a`, `arm64-v8a` and `x86_64` on GitHub Releases.

Before the first release, add these repository secrets under Settings → Secrets and variables → Actions. Reuse the signing key for updates. Missing secrets stop publication.

| Secret | Value |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | Release keystore encoded as a single Base64 line |
| `ANDROID_STORE_PASSWORD` | Keystore password |
| `ANDROID_KEY_ALIAS` | Signing key alias |
| `ANDROID_KEY_PASSWORD` | Signing key password |

Commit `pubspec.yaml` and [documents/changelog.md](changelog.md) before starting. Both `2.0.0` and `2.0.0+42` map to `v2.0.0`. An existing release fails the run. Otherwise the workflow reuses the existing tag or creates it at the selected commit. The APKs and full changelog come from the tagged revision. The Android build number uses the numeric suffix when present, otherwise the workflow run number plus 2.
