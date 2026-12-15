# 构建、签名与公证

所有命令在仓库根目录执行。Release 仅支持 Apple Silicon `arm64`，启用 Hardened Runtime，
使用系统动态库和空权限集。1.5.5 (18) 使用团队 `Y9L4G2WAGN`，Bundle ID 与 TIS 输入源标识
均为 `agol586.inputmethod.MacWubi`。

## 本地构建

```sh
Scripts/build-release.sh
app="$PWD/.build/xcode/Build/Products/Release/MacWubi.app"
Scripts/verify-release.sh "$app"
```

默认 ad-hoc 签名仅用于构建检查。安装试用请用 [Apple Development 签名](../README.md#安装)，
再按[用户指南](UserGuide.md#安装与启用)启用输入源。

## 公证

以下两种方式任选一种。请勿将开发者账户凭据、证书私钥或公证凭据提交到仓库。

### Xcode 自动签名

使用有 Developer ID 权限的团队账户。允许 Xcode 管理团队签名资源后，归档并提交一次。

```sh
mkdir -p .build
work="$(mktemp -d "$PWD/.build/notary.XXXXXX")"
archive="$work/MacWubi.xcarchive"
xcodebuild archive -project MacWubi.xcodeproj -scheme MacWubi -configuration Release \
  -destination 'generic/platform=macOS' -archivePath "$archive"
xcodebuild -exportArchive -allowProvisioningUpdates -archivePath "$archive" \
  -exportPath "$work/upload" -exportOptionsPlist Scripts/DeveloperIDUpload.plist
```

Apple 接受后执行导出。若状态仍为 Processing，稍后仅重试导出。

```sh
xcodebuild -exportNotarizedApp -archivePath "$archive" -exportPath "$work/notarized"
app="$work/notarized/MacWubi.app"
```

### 本地 Developer ID 证书

将签名名称和 `PROFILE` 换成本机完整证书名称和公证凭据配置名。

```sh
MACWUBI_CODE_SIGN_IDENTITY="Developer ID Application: Name (Y9L4G2WAGN)" Scripts/build-release.sh
app="$PWD/.build/xcode/Build/Products/Release/MacWubi.app"
work="$(mktemp -d "$PWD/.build/notary.XXXXXX")"
ditto -c -k --keepParent "$app" "$work/submission.zip"
xcrun notarytool submit "$work/submission.zip" --keychain-profile PROFILE --wait
```

确认返回 `Accepted` 后，执行 `xcrun stapler staple "$app"` 装订票据。

## 验证交付包

两种方式均需在同一终端中完成以下步骤。分发检查验证 Developer ID、团队、安全时间戳、
公证票据及 Gatekeeper。任一步失败都应停止交付。

```sh
(
  set -e
  MACWUBI_REQUIRE_DISTRIBUTION=1 Scripts/verify-release.sh "$app"
  Scripts/privacy-audit.sh "$app"
  zip="$work/MacWubi-1.5.5-18-arm64.zip"
  ditto -c -k --sequesterRsrc --keepParent "$app" "$zip"
  ditto -x -k "$zip" "$work/check"
  MACWUBI_REQUIRE_DISTRIBUTION=1 Scripts/verify-release.sh "$work/check/MacWubi.app"
  Scripts/privacy-audit.sh "$work/check/MacWubi.app"
  shasum -a 256 "$zip"
)
```

每个构建单独计算 SHA-256，预发布版的校验值见对应 GitHub Release 的同名 `.sha256` 文件。
正式发布前还需完成[发布清单](ReleaseChecklist.md)和[实机矩阵](ReleaseMatrix.md)。
