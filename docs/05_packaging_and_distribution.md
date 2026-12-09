# 第五章：单游与合集多端打包分发指南

本引擎面向“散装开发、整体编译分发”的独立发布流程。你可以随时在 **单款游戏独立分发** 与 **多款游戏合集启动器** 两种分发形态之间一键切换，并构建 Windows、macOS、Linux、Android、iOS 或 Web 发布包。

---

## 1. 选择你的分发形态

打开 `lib/main.dart`：

### 形态 A：多游戏合集主页（默认）

玩家打开应用先进入 `GameLibraryPage`，可以看到所有已装配游戏、本地存档摘要与「继续上次旅程」一键续玩：

```dart
void main() {
  runApp(const EraGameApp());
}
```

如果只需要分发自己制作的几款游戏，只需在 `lib/games/games.dart` 的 `installedGames` 列表中保留你要发布的游戏即可（不需要的示范游戏直接移除那一行，Dart tree-shaking 会自动剔除未引用代码）。

### 形态 B：单款游戏独立发行（推荐正式上架/单品分发）

将目标游戏的 `GameEntry` 传给 `initialGame`，应用启动即直达该游戏的标题页（或自定义 `titleSceneFactory`），同时自动隐藏顶栏的「游戏库」返回按钮：

```dart
import 'package:flutter/material.dart';
import 'games/my_game/my_game.dart';

void main() {
  runApp(const EraGameApp(initialGame: myNewGame));
}
```

---

## 2. 发布前配置检查清单

1. **应用名称与包名**：
   - `pubspec.yaml`：确认 `name`、`description`、`version`（如 `1.0.0+1`）。
   - Windows：`windows/runner/main.cpp` 与 `windows/runner/Runner.rc` 中的窗口标题与版本信息。
   - macOS：`macos/Runner/Configs/AppInfo.xcconfig` 中的 `PRODUCT_NAME` 与 `PRODUCT_BUNDLE_IDENTIFIER`。
   - Android：`android/app/src/main/AndroidManifest.xml` 中的 `android:label` 与 `android/app/build.gradle` 中的 `applicationId`。
   - iOS：`ios/Runner/Info.plist` 中的 `CFBundleDisplayName`。
   - Web：`web/index.html` 中的 `<title>` 与 `web/manifest.json`。
2. **确认 `GameEntry.id` 稳定**：`id` 用作本地持久化存档的命名空间前缀，正式发布后请勿更改，以免老玩家升级版本后读不到旧存档。
3. **验证 Release 行为**：
   - `DevDebugToolbar` 与 `F5`/`F6` 快捷键均受 `kDebugMode` 保护，Release 构建时会被 Dart 编译器彻底移除，玩家不会看到任何开发调试按钮。
4. **静态检查与自动化测试**：
   ```bash
   flutter analyze
   flutter test
   ```

---

## 3. 各平台 Release 打包命令

### Windows 桌面端（生成免安装可执行目录）

```bash
flutter build windows --release
# 产物位置：build/windows/x64/runner/Release/
# 将整个 Release 文件夹压缩为 .zip 即可直接分发给玩家双击运行
```

### macOS 桌面端

```bash
flutter build macos --release
# 产物位置：build/macos/Build/Products/Release/<AppName>.app
```

### Linux 桌面端

```bash
flutter build linux --release
# 产物位置：build/linux/x64/release/bundle/
```

### Android 移动端

```bash
# 生成直接可安装分享的 APK
flutter build apk --release
# 产物位置：build/app/outputs/flutter-apk/app-release.apk

# 或生成上架 Google Play 的 App Bundle
flutter build appbundle --release
```

### iOS 移动端

```bash
flutter build ios --release
# 随后使用 Xcode 打开 ios/Runner.xcworkspace 进行签名与归档分发
```

### Web 浏览器端（静态托管 / itch.io / GitHub Pages）

```bash
flutter build web --release
# 产物位置：build/web/（可整体上传至静态托管站点或打成 zip 发布到 itch.io）
```

---

## 4. 生成离线 API 文档站（`dart doc`）

引擎内核全部公开类型均已配备标准 DartDoc 注释。如需为团队或协作者生成可检索的 HTML API 文档站，在项目根目录执行：

```bash
dart doc
# 产物位置：doc/api/index.html
```

---

返回 [项目总览 README](../README.md)。
