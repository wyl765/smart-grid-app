# 聪明格

一款面向亲子共玩的离线聪明格（Calcudoku）闯关游戏。项目不使用 KenKen 等注册商标，
题目、图形与界面均为原创实现，支持 Android、iOS、Web 与 Windows。

## 特色

- 3×3 到 9×9 盘面，支持仅加法、加减、四则混合与隐藏运算符盲算。
- 约束传播 + MRV + 回溯求解器，每道生成题都通过 `countSolutions(limit: 2)` 验证唯一解。
- 确定性种子：30 个闯关关卡与每日一题可以稳定复现。
- 中文“讲人话”提示、笼子合法组合小帮手、草稿、撤销、冲突提示与自动存档。
- 运行时合成的原创卡通 WAV 音效、轻触觉反馈、填数 Q 弹、笼子金色微光与全屏通关礼花。
- 进度、星级、每日记录、最佳时间及家长设置仅保存在本机。
- 纯 Flutter 绘制界面与动效，不依赖外部图片素材。

## 目录

```text
lib/
  engine/        纯 Dart 题目模型、求解、生成与提示
  data/          关卡目录和本地状态
  screens/       主城、地图、游戏、成就与设置
  theme/         颜色、字体、卡片和交互动效
  widgets/       棋盘及通用冒险组件
test/
  engine/        唯一解、生成、运算与提示测试
  widgets/       关键页面和棋盘交互测试
```

## 本地运行

本任务使用 Flutter stable，SDK 位于 `C:\src\flutter`。在新的 PowerShell 中可临时加入 PATH：

```powershell
$env:PATH = "C:\src\flutter\bin;$env:PATH"
cd C:\Users\yonwa\workspace\smart-grid-app
flutter pub get
flutter run
```

指定设备：

```powershell
flutter devices
flutter run -d windows
flutter run -d chrome
flutter run -d <android-device-id>
```

## Android 真机与上架

1. 安装 Android Studio、Android SDK 与平台工具，并在手机开启 USB 调试。
2. 执行 `flutter doctor -v`，确认 Android toolchain 可用。
3. 调试运行：`flutter run -d <device-id>`。
4. 在 `android/app/build.gradle.kts` 配置正式签名后执行：

```powershell
flutter build appbundle --release
```

将 `build/app/outputs/bundle/release/app-release.aab` 上传到 Google Play Console。

## iOS 真机与上架

iOS 构建必须在安装 Xcode 的 macOS 上进行：

1. `open ios/Runner.xcworkspace`，设置唯一 Bundle Identifier、开发团队与签名。
2. 连接 iPhone，在 Xcode 中信任设备并运行，或执行 `flutter run -d <device-id>`。
3. 发布前更新 `pubspec.yaml` 中的 `version`，然后执行：

```bash
flutter build ipa --release
```

在 Xcode Organizer 或 Transporter 中上传生成的 IPA，并在 App Store Connect 完成隐私、
年龄分级、截图与审核资料。

## 质量检查

```powershell
flutter test
flutter analyze
flutter build web
```

算法完全离线；7×7 到 9×9 的出题通过 Isolate 执行，避免阻塞界面。
