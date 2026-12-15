# 1.5.5 (17) 本地归档与分发检查

2026-12-15，macOS 27.2.1 (26B131)，Mac15,12，Apple M3，24 GiB，Xcode 27.2 (27B52)。
T119 已完成本地检查。T120 的实机矩阵尚未完成。已按用户要求在本机安装 Apple Development 试用版。

## 本地归档

```sh
xcodebuild archive -project MacWubi.xcodeproj -scheme MacWubi -configuration Release \
  -destination 'generic/platform=macOS' -derivedDataPath .build/t119-xcode \
  -archivePath "$PWD/.build/MacWubi-1.5.5-17.xcarchive"
app="$PWD/.build/MacWubi-1.5.5-17.xcarchive/Products/Applications/MacWubi.app"
codesign --verify --deep --strict --verbose=2 "$app"
codesign -dv --verbose=4 "$app"
lipo -archs "$app/Contents/MacOS/MacWubi"
Scripts/privacy-audit.sh "$app"
Scripts/test.sh
Scripts/verify-release.sh "$app"
```

版本测试先在 1.5.4 (16) 失败。更新后 289 项功能测试、10 项发布测试与词库夹具通过。
归档为纯 arm64，Apple Development 签名，团队 Y9L4G2WAGN，已启用 Hardened Runtime。
沙盒外严格签名校验和静态隐私审计通过。发布脚本保留输入法发现检查，通过新标识的本地校验，分发模式正确拒绝开发签名。

## 输入源对照

分别把下列两个标识传给同一构建命令。每个包的 TISInputSourceID 与标识一致，
InputMethodConnectionName 为标识后接 `_Connection`。

```sh
xcodebuild build -project MacWubi.xcodeproj -scheme MacWubi -configuration Release \
  -destination 'platform=macOS,arch=arm64' -derivedDataPath .build/t119-xcode \
  PRODUCT_BUNDLE_IDENTIFIER="$id"
```

对严格签名校验通过的临时副本，在用户输入法目录调用 TISRegisterInputSource，
再按输入源 ID 用 TISCreateInputSourceList 查询全部已安装源，每隔 0.5 秒一次，共四次。
原系统级输入源每次均为 1。测试副本已清理，没有启用或选择它们。

| 标识 | 注册返回值 | 四次匹配数 |
| --- | --- | --- |
| `agol586.MacWubi` | 0 | 0, 0, 0, 0 |
| `agol586.inputmethod.MacWubi` | 0 | 1, 1, 1, 1 |

对照仅证明本机能枚举第二个标识。经确认选择第二个标识。
数据目录、故障恢复逻辑和依赖不变。

## 分发签名

本机缺少该团队的 Developer ID Application 证书与私钥，仅本地导出返回 70。
在用户授权后启用 Xcode 自动管理签名。先使用 destination=export 验证 Developer ID 签名，
再以 destination=upload 提交公证。两份应用的 CDHash 均为
`3a73a4f1fe6e4a3f93bf21b19f41e8c9963982dd`，团队为 `Y9L4G2WAGN`。

```sh
archive="$PWD/.build/MacWubi-1.5.5-17.xcarchive"
plutil -replace destination -string export -o .build/t119-export.plist Scripts/DeveloperIDUpload.plist
xcodebuild -exportArchive -allowProvisioningUpdates -archivePath "$archive" \
  -exportPath "$PWD/.build/t119-cloud" -exportOptionsPlist .build/t119-export.plist
app="$PWD/.build/t119-cloud/MacWubi.app"
Scripts/verify-release.sh "$app"
Scripts/privacy-audit.sh "$app"
Scripts/measure-memory.sh "$app"
Scripts/run-long-stress.sh "$app" 1000000
xcodebuild -exportArchive -allowProvisioningUpdates -archivePath "$archive" \
  -exportPath "$PWD/.build/t119-notary" -exportOptionsPlist Scripts/DeveloperIDUpload.plist
xcodebuild -exportNotarizedApp -archivePath "$archive" -exportPath "$PWD/.build/t119-notarized"
```

## 性能样本

WB86 清单 SHA-256 为 `9b6a6c4cb186fb3f24b9d7409866ca12ef5e8a762fe5e82ec01c8b8afe9ced62`，
MWPY 为 `37c37bf30ee1c2263954a5dd80d608f7cb5cbf6cc5eda4d3ada50e675e0e03c5`。
以下为 1.5.5 (17) 的 Debug 测试宿主运行 LookupPerformanceTests 的结果，单位为纳秒。
完整的 Release 延迟验收仍需独立验证。

```text
MACWUBI_LOOKUP_NS group=wubi-only warmup=20 samples=100 p50=6625 p95=6708 p99=6792 max=7125
MACWUBI_LOOKUP_NS group=wubi-short-code-association warmup=20 samples=100 p50=822417 p95=824292 p99=826250 max=826375
MACWUBI_LOOKUP_NS group=wubi-largest-short-code-association-range warmup=20 samples=100 p50=496250 p95=497417 p99=500708 max=501167
MACWUBI_LOOKUP_NS group=pinyin-prefix warmup=20 samples=100 p50=639959 p95=656542 p99=668250 max=692417
MACWUBI_LOOKUP_NS group=pinyin-prefix-prediction warmup=20 samples=100 p50=1435666 p95=1444417 p99=1449334 max=1451291
MACWUBI_LOOKUP_NS group=pinyin-separated-prefix warmup=20 samples=100 p50=579333 p95=601208 p99=613708 max=618500
MACWUBI_LOOKUP_NS group=pinyin-separated warmup=20 samples=100 p50=291458 p95=298333 p99=301042 max=305584
MACWUBI_LOOKUP_NS group=pinyin-exact warmup=20 samples=100 p50=159333 p95=159791 p99=161500 max=164458
MACWUBI_LOOKUP_NS group=merge-dedupe-traditional-first-page warmup=20 samples=100 p50=480500 p95=485917 p99=486542 max=486875
MACWUBI_LOOKUP_NS group=merge-dedupe-traditional-next-page warmup=20 samples=100 p50=479791 p95=487208 p99=493667 max=495333
MACWUBI_LOOKUP_NS group=all-settings-enabled warmup=20 samples=100 p50=162167 p95=162875 p99=169000 max=170459
```

1.5.5 的开发归档和 Developer ID 签名包分别运行内存探针，均为 9,061,096 字节，
低于 15,728,640 字节的预算。拼音映像为 2,856,609 字节，各有一个映射区域。

独立 Release 测试宿主未连接 XCTest，已停止该测试实例。保留发布安全配置，另用
Debug 测试宿主加优化参数，四项性能测试通过。实际优化测试结果如下。

```sh
xcodebuild test -project MacWubi.xcodeproj -scheme MacWubi -configuration Debug \
  SWIFT_OPTIMIZATION_LEVEL=-O -destination 'platform=macOS,arch=arm64' \
  -derivedDataPath .build/t119-test-opt ENABLE_TESTABILITY=YES \
  -only-testing:MacWubiTests/ReleasePerformanceTests -only-testing:MacWubiTests/LookupPerformanceTests
```

```text
MACWUBI_LOOKUP_NS group=wubi-only warmup=20 samples=100 p50=7417 p95=7541 p99=7625 max=9333
MACWUBI_LOOKUP_NS group=wubi-short-code-association warmup=20 samples=100 p50=880875 p95=912833 p99=913750 max=917000
MACWUBI_LOOKUP_NS group=wubi-largest-short-code-association-range warmup=20 samples=100 p50=528208 p95=549750 p99=550542 max=551042
MACWUBI_LOOKUP_NS group=pinyin-prefix warmup=20 samples=100 p50=666916 p95=710666 p99=711917 max=714750
MACWUBI_LOOKUP_NS group=pinyin-prefix-prediction warmup=20 samples=100 p50=1497375 p95=1591375 p99=1592875 max=1593500
MACWUBI_LOOKUP_NS group=pinyin-separated-prefix warmup=20 samples=100 p50=608459 p95=643250 p99=643625 max=645334
MACWUBI_LOOKUP_NS group=pinyin-separated warmup=20 samples=100 p50=305167 p95=313541 p99=314500 max=315083
MACWUBI_LOOKUP_NS group=pinyin-exact warmup=20 samples=100 p50=166000 p95=170500 p99=170750 max=172292
MACWUBI_LOOKUP_NS group=merge-dedupe-traditional-first-page warmup=20 samples=100 p50=513125 p95=536667 p99=537583 max=537625
MACWUBI_LOOKUP_NS group=merge-dedupe-traditional-next-page warmup=20 samples=100 p50=495250 p95=532958 p99=533250 max=547000
MACWUBI_LOOKUP_NS group=all-settings-enabled warmup=20 samples=100 p50=162042 p95=166417 p99=170417 max=175708
```

### 30 个模拟日

压力探针在命令沙盒内启动时退出，随后在本机正常环境运行。Developer ID 版本完成
1,000,000 字、每天 8 个会话、共 600,000 次迭代，耗时 773.20 秒。预热 64 轮，
内存峰值 9,290,472 字节，稳态前后窗口从 7,324,392 到 7,373,544 字节。
按键处理平均耗时从 0.231 到 0.233 ms，长期漂移检查通过。单次按键处理最大耗时
9.499 ms，超出 2 ms 数值。该探针计时覆盖完整按键处理，与独立候选查找计时口径不同。
本次长测不能证明每次首候选都低于 2 ms。

## 本机试用

等待 Apple 处理期间，未装订的 Developer ID 副本未通过 Gatekeeper。用户明确选择本机开发版。
已备份并验证原 1.5.4 (16) ZIP，在系统管理员授权下分阶段复制、签名复验并替换
`/Library/Input Methods/MacWubi.app`。安装版 CDHash 为
`7fd5bcd1452ccd7ec57b082ace95349532afb9aa`，签名为 Apple Development，团队 Y9L4G2WAGN。
未修改安全设置或用户数据。已停止旧进程，未替换 `/Applications` 下的独立副本。

```sh
Scripts/verify-release.sh "/Library/Input Methods/MacWubi.app"
codesign -dv --verbose=4 "/Library/Input Methods/MacWubi.app"
```

系统注册返回 0。初次枚举的新源与旧 bundle ID 关联，定向刷新后 ID 匹配。
自动启用返回 0，但启用标记仍为 0，选择返回 -50。已打开系统键盘设置以便手动添加。
安装目录的新版进程已启动，进程隐私审计通过。初次核对 macOS 第三方输入源设置时，
启用记录仍指向旧的 `org.macwubi.inputmethod.MacWubi`。未直接修改系统偏好。

用户反馈注销并重新登录 macOS 后输入恢复。通过 TIS 复查，全部及已启用列表各有一个
匹配项，输入源与应用标识均为 `agol586.inputmethod.MacWubi`，启用和选中状态均为 1。
运行进程来自系统安装目录，仍为上述 Apple Development 签名。尚未独立复现 Codex 输入故障。

## 本地公证 ZIP

Xcode 自动导出曾报告无法找到团队账户。2026-12-15 重新登录后，直接使用已提交归档的
应用副本取得 Apple 票据，没有重新上传。以下检查全部通过。

```sh
app="$PWD/.build/t119-ticket/MacWubi.app"
xcrun stapler staple "$app"
xcrun stapler validate "$app"
MACWUBI_REQUIRE_DISTRIBUTION=1 Scripts/verify-release.sh "$app"
Scripts/privacy-audit.sh "$app"
checkdir="$(mktemp -d "$PWD/.build/t119-roundtrip.XXXXXX")"
name=MacWubi-1.5.5-17-arm64
ditto -c -k --sequesterRsrc --keepParent "$app" "$checkdir/$name.zip"
ditto -x -k "$checkdir/$name.zip" "$checkdir"
MACWUBI_REQUIRE_DISTRIBUTION=1 Scripts/verify-release.sh "$checkdir/MacWubi.app"
Scripts/privacy-audit.sh "$checkdir/MacWubi.app"
(cd .build/releases && shasum -a 256 -c MacWubi-1.5.5-17-arm64.zip.sha256)
```

应用与 ZIP 解压副本的 Gatekeeper 结果均为 `accepted`、`Notarized Developer ID`。
本地交付文件为 `.build/releases/MacWubi-1.5.5-17-arm64.zip`，SHA-256 为
`bc378dc6cb1c60f368ca71269d16c8944f40baf757ba0095b501b3276483ae12`。
未用公证版替换当前试用版，未推送仓库或公开发布。
