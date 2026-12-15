# T117 / T118 拼音分音与翻页边界验证

2026-12-15，Mac15,12，arm64，macOS 27.2.1 (26B131)，Xcode 27.2 (27B52)。

## T117 初次验证

- 修复前，95 项针对性测试中出现 24 个失败断言，包括单引号清屏、候选越界返回未处理、
  Shift+= 清屏及分音信息丢失。补测发现仅交付文本回调时也会漏处理这几种符号。
- 修复后，130 项针对性测试、完整套件 286 + 10 项和确定性词库夹具全部通过。覆盖精确与预测候选、
  同一连续键的不同音节边界、多处分音、原码与退格、快捷键优先级、损坏资源、单页和多页边界、
  大写原样输入、按键及文本回调、设置提示和隐私控制。
- 单引号选第三项为显式设置，优先于分音。已启用的各组翻页键在候选边界均由输入法消费。
  此处遵循 001 输入事件规则 4 和 002 研究第 7 节，更新了此前与这两处不一致的 002 事件合同。
- 本地 ad-hoc Release 构建、arm64、Hardened Runtime、签名、静态隐私和依赖检查通过。
  Release 探针 physical footprint 为 8,848,104 字节，MWPY 单映射。没有改变权限、存储、网络、
  输入法注册或用户数据。损坏的拼音资源仍按域禁用，原码候选不学习。
- 未安装或操作用户当前输入源。尚未复验真实编辑器和浏览器输入、macOS 13、百万字长测、
  Developer ID、公证及 Gatekeeper。此记录不作为发布结论。

## 数据及性能

拼音源、LICENSE 和 AUTHORS 的 SHA-256 与 [来源记录](../../../Sources/Resources/ThirdParty/rime-pinyin-simp/SOURCE.md)
一致。原始词库保留 Apache-2.0 许可。新旧 MWPY 大小均为 2,856,609 字节，38,999 键，
60,742 条候选。两次独立编译的二进制和清单分别逐字节一致，Release 包内拼音词库与生成文件相同。

| 文件 | SHA-256 |
| --- | --- |
| pinyin-simp.bin | `022b333d4fe062500e4aaaeec3ba451f36d6ff75898a62bcb761ffccaad83abd` |
| pinyin-simp.manifest.json | `37c37bf30ee1c2263954a5dd80d608f7cb5cbf6cc5eda4d3ada50e675e0e03c5` |
| wb86.manifest.json | `9b6a6c4cb186fb3f24b9d7409866ca12ef5e8a762fe5e82ec01c8b8afe9ced62` |
| wb86-acceptance.tsv | `96028a39c0615632d4f826c7e1a05f53fe631a9c7ade3e23ffb8ce5b4f9eb97b` |

## T118 审查修复与复测

- 修改前 3 个回归测试均失败。共享索引在验证资源时生成，按音节边界跳过不相关的键。
  多处分音要求同一条候选满足全部边界。已有词库文件、学习键和 24 键、24 候选上限不变。
- 当前页通过单独文本回调提交第二、第三项的测试通过。缺项保持原组合，大写原样组合仍保留符号。
- 151 项针对性测试复测通过，完整测试 289 + 10 项及确定性夹具通过。首次 Debug 针对性测试中，
  普通拼音预测有一个样本达 2,240,375 ns，超过 2 ms。未修改代码或门限，重跑同组和完整套件时
  该组最大值分别为 1,446,958 ns 和 1,525,125 ns。
- 本地 ad-hoc Release 构建、arm64、Hardened Runtime、签名和静态隐私审计通过。共享索引不引入
  新依赖、权限、本地写入或额外日志，损坏词库继续整域拒绝。未安装输入法或修改用户数据。
- Release 探针实测 physical footprint 9,093,888 字节，低于 15 MiB，MWPY 映射 1 次。
  重新编译两遍词库，两份二进制和清单均与工作区逐字节一致。

### T118 分组耗时

T117 的独立 Release XCTest 宿主未正常启动测试，等待约 165 秒后手动中止。T118 保持产品签名配置，
使用 Debug 测试宿主配合 `-O`、wholemodule 复测，4 项通过。以下为同一次运行的实测值，单位为 ns。
每组预热 20 次，独立采样 100 次。排序后取第 50、95、99、100 个样本，各组分别计算。
`pinyin-separated-prefix` 对应分音前缀预测，`pinyin-separated` 对应完整分音查询。

| 查询组 | p50 | p95 | p99 | 最大值 |
| --- | ---: | ---: | ---: | ---: |
| wubi-only | 2209 | 2250 | 2375 | 3042 |
| wubi-short-code-association | 685792 | 702041 | 716084 | 729000 |
| wubi-largest-short-code-association-range | 303250 | 304125 | 305333 | 310458 |
| pinyin-prefix | 382375 | 389542 | 392542 | 396625 |
| pinyin-prefix-prediction | 876250 | 890167 | 892875 | 893583 |
| pinyin-separated-prefix | 204375 | 204791 | 206500 | 210250 |
| pinyin-separated | 89917 | 90292 | 93791 | 100375 |
| pinyin-exact | 44875 | 45041 | 45083 | 45084 |
| merge-dedupe-traditional-first-page | 480416 | 484000 | 493125 | 496375 |
| merge-dedupe-traditional-next-page | 479875 | 484709 | 491458 | 491709 |
| all-settings-enabled | 44625 | 44750 | 44792 | 51500 |

单独的五笔夹具共 18 码、每码 100 次，共 1,800 个样本，预热 20 轮。
p50 / p95 / p99 / 最大值分别为 959 / 2,166 / 2,208 / 2,375 ns。
以上耗时不含真实客户端绘制，仍需在正式发布候选上复验。

## 复现命令

```sh
xcodebuild build -project MacWubi.xcodeproj -scheme MacWubiDictionaryCompiler -configuration Release -destination 'platform=macOS,arch=arm64' -derivedDataPath .build/tests CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual
shasum -a 256 Sources/Resources/ThirdParty/rime-pinyin-simp/{LICENSE,AUTHORS,pinyin_simp.dict.yaml}
for dir in .build/t118-a .build/t118-b; do
  mkdir -p "$dir"
  .build/tests/Build/Products/Release/macwubi-dictionary-compiler pinyin --input Sources/Resources/ThirdParty/rime-pinyin-simp/pinyin_simp.dict.yaml --wubi-image Sources/Resources/wb86.bin --script-conversion Sources/Resources/script-conversion.bin --output "$dir/pinyin-simp.bin" --manifest "$dir/pinyin-simp.manifest.json" --license-id Apache-2.0 --source-revision 0c6861ef7420ee780270ca6d993d18d4101049d0 --upstream-sha256 e341598343a0f0f2035bb1aafc34a7f3bb7887deeecb3f60796262aaa2983e6b
done
for file in pinyin-simp.bin pinyin-simp.manifest.json; do
  cmp ".build/t118-a/$file" ".build/t118-b/$file"
done
shasum -a 256 .build/t118-a/*
cat .build/t118-a/pinyin-simp.manifest.json
cmp .build/t118-a/pinyin-simp.bin Sources/Resources/pinyin-simp.bin
cmp .build/t118-a/pinyin-simp.manifest.json Sources/Resources/pinyin-simp.manifest.json
xcodebuild test -project MacWubi.xcodeproj -scheme MacWubi -destination 'platform=macOS,arch=arm64' -derivedDataPath .build/tests -only-testing:MacWubiTests/InputEngineTests -only-testing:MacWubiTests/InputModeTests -only-testing:MacWubiTests/ModeInputIntegrationTests -only-testing:MacWubiTests/PersonalizationIntegrationTests -only-testing:MacWubiTests/PinyinDictionaryFormatTests -only-testing:MacWubiTests/PinyinDictionaryCompilerTests -only-testing:MacWubiTests/SettingsWindowTests -only-testing:MacWubiTests/LookupPerformanceTests -only-testing:MacWubiTests/InputControllerContractTests -only-testing:MacWubiTests/CandidateQueryTests
Scripts/test.sh
Scripts/build-release.sh
Scripts/verify-release.sh "$PWD/.build/xcode/Build/Products/Release/MacWubi.app"
Scripts/privacy-audit.sh "$PWD/.build/xcode/Build/Products/Release/MacWubi.app"
Scripts/measure-memory.sh "$PWD/.build/xcode/Build/Products/Release/MacWubi.app"
cmp Sources/Resources/pinyin-simp.bin .build/xcode/Build/Products/Release/MacWubi.app/Contents/Resources/pinyin-simp.bin
xcodebuild test -project MacWubi.xcodeproj -scheme MacWubi -configuration Debug -destination 'platform=macOS,arch=arm64' -derivedDataPath .build/t117-opt SWIFT_OPTIMIZATION_LEVEL=-O SWIFT_COMPILATION_MODE=wholemodule -only-testing:MacWubiTests/LookupPerformanceTests -only-testing:MacWubiTests/ReleasePerformanceTests
git diff --check
```

未能取得 Release 测量的尝试使用以下命令，性能测试实际位于 MacWubiTests。

```sh
xcodebuild test -project MacWubi.xcodeproj -scheme MacWubi -configuration Release -destination 'platform=macOS,arch=arm64' -derivedDataPath .build/t117-perf ENABLE_TESTABILITY=YES -only-testing:MacWubiTests/LookupPerformanceTests -only-testing:MacWubiReleaseTests/ReleasePerformanceTests
```

## 变更文件

- `Docs/LexiconProvenance.md`
- `Docs/UserGuide.md`
- `README.md`
- `Sources/Core/CompositionKeySequence.swift`
- `Sources/Core/CompositionState.swift`
- `Sources/Core/InputEngine.swift`
- `Sources/Core/PinyinDictionaryFormat.swift`
- `Sources/Core/PinyinDictionaryIndex.swift`
- `Sources/Core/PinyinDictionaryLoader.swift`
- `Sources/DictionaryCompiler/PinyinDictionaryCompiler.swift`
- `Sources/InputMethod/InputController.swift`
- `Sources/InputMethod/InputEventMapper.swift`
- `Sources/InputMethod/SettingsWindowController.swift`
- `Sources/Resources/README.md`
- `Sources/Resources/pinyin-simp.bin`
- `Sources/Resources/pinyin-simp.manifest.json`
- `Tests/AdapterContractTests/SettingsWindowTests.swift`
- `Tests/CoreTests/CandidateQueryTests.swift`
- `Tests/CoreTests/InputEngineTests.swift`
- `Tests/CoreTests/InputModeTests.swift`
- `Tests/DictionaryTests/PinyinDictionaryCompilerTests.swift`
- `Tests/DictionaryTests/PinyinDictionaryFormatTests.swift`
- `Tests/IntegrationTests/ModeInputIntegrationTests.swift`
- `Tests/IntegrationTests/PersonalizationIntegrationTests.swift`
- `Tests/PerformanceTests/LookupPerformanceTests.swift`
- `specs/002-settings-experience/contracts/input-events.md`
- `specs/002-settings-experience/contracts/mixed-candidates.md`
- `specs/002-settings-experience/contracts/pinyin-resource.md`
- `specs/002-settings-experience/contracts/settings-ui.md`
- `specs/002-settings-experience/data-model.md`
- `specs/002-settings-experience/quickstart.md`
- `specs/002-settings-experience/spec.md`
- `specs/002-settings-experience/tasks.md`
- `specs/002-settings-experience/evidence/t117-pinyin-paging.md`
