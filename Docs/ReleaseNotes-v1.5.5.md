# Mac Wubi 86 v1.5.5 预发布版

构建 18，适用于 Apple Silicon 和 macOS 13 及以上版本。macOS 13 实机兼容性及完整跨应用验收仍在进行，稳定版为 [v1.5.4](https://github.com/agol586/wb86/releases/tag/v1.5.4)。

## 更新

- 拼音混输支持半角单引号分音，例如 `xi'an`、`fan'gan` 和 `fang'an`。开启候选 2/3 快捷键时，分号和单引号按当前键盘布局选词。
- 输入过程中，`-`、`=` 和 `+` 在单页和翻页边界保留当前输入，结束组合后可正常输入符号。
- 整理 Xcode 目录，消除重复测试。Debug 本机测试无需发布团队账号。

## 安装或升级

1. 下载 `MacWubi-1.5.5-18-arm64.zip` 和同名 `.zip.sha256` 到同一目录。在该目录打开终端，运行
   `shasum -a 256 -c MacWubi-1.5.5-18-arm64.zip.sha256`。确认结果为 `OK` 后解压 ZIP。
2. 切换到其他输入源。在访达按 Shift+Command+G，前往 `/Library/Input Methods/`，把解压后的 `MacWubi.app` 复制进去。升级时替换旧版，并按 macOS 提示授权。
3. 在「系统设置 → 键盘 → 文本输入 → 编辑」添加并选择「Mac Wubi 86」。输入 `wqvb`，按空格确认能输入「你好」。

1.5.5 使用新输入源标识 `agol586.inputmethod.MacWubi`，保留原设置和用户词库。若无法选择或中文没有反应，请保存工作，注销并重新登录 macOS。无需关闭 Gatekeeper 或 SIP。
