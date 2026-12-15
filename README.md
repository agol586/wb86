<p align="center">
  <img src="Sources/Resources/MacWubi.svg" width="104" height="104" alt="Mac Wubi 86 图标">
</p>

# Mac Wubi 86

适用于 **Apple Silicon · macOS 13+** 的原生五笔 86 输入法。默认五笔优先，忘记编码时可以直接输入全拼。
输入、词库和学习数据都留在本机，无账号、联网查询或遥测。

[官网](https://agol586.github.io/wb86/) · [获取 v1.5.4 源码](https://github.com/agol586/wb86/releases/tag/v1.5.4) · [用户指南](Docs/UserGuide.md) · [隐私说明](Docs/Privacy.md)

## 安装

**[v1.5.5 预发布版](https://github.com/agol586/wb86/releases/tag/v1.5.5)**（构建 18）面向 Apple Silicon Mac。
下载 ZIP 和同名 `.sha256` 文件，按[安装说明](Docs/ReleaseNotes-v1.5.5.md)校验并安装。稳定版仍为 v1.5.4 源码。

从源码安装需要 Xcode 和本机可用的 Apple Development 签名身份。在仓库根目录执行以下命令，
将签名名称替换为钥匙串中的完整名称。

```sh
MACWUBI_CODE_SIGN_IDENTITY="Apple Development: Name (TEAMID)" Scripts/build-release.sh
Scripts/install.sh "$PWD/.build/xcode/Build/Products/Release/MacWubi.app"
```

在「系统设置 → 键盘 → 文本输入 → 编辑」中添加 **Mac Wubi 86**，切换到该输入源，输入
`wqvb` 后按空格试打「你好」。已有签名包、升级或无法切换时，请看[安装与启用](Docs/UserGuide.md#安装与启用)。

## 常用输入

| 输入 | 结果 |
| --- | --- |
| `sm` | 首选「机」，还可选「机会」「机构」等词组 |
| `shenm` | 全拼未输完即可预测「什么」 |
| `xi'an` | 指定音节边界，得到「西安」，排除「先」（1.5.5） |

空格提交首选，数字或鼠标选词，退格修码，Esc 取消。1.5.5 支持用 `-` 和 `+` 翻页，
到达边界时保留当前输入。开启候选 2/3 快捷键后，单引号用于选择第三项。

## 开发与发布

纯 Swift 引擎位于 `Sources/Core/`，InputMethodKit 适配和界面位于 `Sources/InputMethod/`。
运行 `Scripts/test.sh` 执行测试。Debug 使用本机签名，无需加入发布团队。
发布要求正常输入内存低于 15 MiB，每个首候选查询样本低于 2 ms。

- [构建与签名](Docs/SigningAndDistribution.md) · [测试与验证](Docs/Validation.md) · [发布清单](Docs/ReleaseChecklist.md) · [实机矩阵](Docs/ReleaseMatrix.md)
- [词库来源与许可](Docs/LexiconProvenance.md) · [简繁转换数据](Docs/ScriptConversionProvenance.md) · [工程约束](AGENTS.md)

支持普通键盘和鼠标操作。暂不支持 Intel Mac、五笔 98/新世纪、双拼、模糊音、VoiceOver、
旁白实用工具、Accessibility Inspector 及屏幕阅读器专用的朗读、焦点、选择或设置导航。
Swift 源码许可证尚未确定，第三方数据遵循各自的许可证。
