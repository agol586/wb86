# T121–T122 布局与 Xcode 工程验证

2026-12-15，Apple Silicon，macOS 27.2.1，Xcode 27.2。仅验证源码，未替换已安装的
输入法或 [1.5.5 (17) 公证 ZIP](t119-distribution.md)。

- T121 新布局测试先有 4 个断言失败。修复后，组合中的分号和单引号按翻译结果选词，
  原美式键位映射为字母或死键时不再误选。覆盖固定 US、跟随系统、关闭快捷选词和文本回调。
- T122 核对 Xcode 导航路径和 Swift 编译清单，应用仍编译 55 个 Swift 文件。
  发布测试的 4 个文件从主测试目标移除，独立目标保留全部 4 个文件。对比前次测试日志，
  289 个原有用例全部保留，移除 10 次重复执行并增加 1 个布局用例。
- Debug 宿主和两个测试包均使用本机签名。全部 Release 配置与修改前一致。
  Release 本地构建的资源目录与公证包逐文件一致。未更改依赖、数据恢复或权限配置。

```sh
plutil -lint MacWubi.xcodeproj/project.pbxproj
xcodebuild test -project MacWubi.xcodeproj -scheme MacWubi -configuration Debug \
  -destination 'platform=macOS,arch=arm64' -derivedDataPath .build/tests \
  -only-testing:MacWubiTests/KeyboardLayoutTranslatorTests \
  -only-testing:MacWubiTests/ModeInputIntegrationTests \
  -only-testing:MacWubiTests/InputControllerContractTests -only-testing:MacWubiReleaseTests
Scripts/test.sh
Scripts/build-release.sh
app="$PWD/.build/xcode/Build/Products/Release/MacWubi.app"
Scripts/verify-release.sh "$app"
Scripts/privacy-audit.sh "$app"
diff -qr "$app/Contents/Resources" "$PWD/.build/t119-ticket/MacWubi.app/Contents/Resources"
git diff --check
```

目标测试 52 项通过。完整测试 280 + 10 项通过，词库夹具、arm64 构建、严格签名和静态隐私检查通过。
非美式布局使用测试快照，未在真实 Dvorak 键盘上试打。未重跑长期压力测试或 T120 实机矩阵。
