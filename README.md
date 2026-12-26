# MoleDesk

**免费的 Mole 原生 Mac 图形界面。** 基于你电脑上通过 Homebrew 安装的免费开源
[Mole](https://github.com/tw93/Mole)（本项目开发时版本 **1.78.0**）构建。

![MoleDesk 总览](docs/screenshots/overview.png)

源码仓库：<https://github.com/DZHAPPY/MoleDesk>  
版本发布：<https://github.com/DZHAPPY/MoleDesk/releases>

> MoleDesk 是独立的社区图形前端，**不是 Mole 官方应用**。Mole 官方另有单独的
> 图形应用；MoleDesk 不包含、解锁或绕过它的任何功能，只调用 `brew install mole`
> 所安装的免费开源命令行引擎。

## 1.1.0 更新

- **主要英文提示已中文化。** 清理、优化、安装包、项目构建产物、应用瘦身和卸载预览
  的分类标题、项目说明、统计、警告、确认提示和卸载结果会优先显示中文；软件名、插件
  名、文件名、路径、命令和常用技术缩写保留原文。Mole 的英文原始输出仍可随时查看。
- **普通应用可以在应用内直接卸载。** 生成只读预览后点击“直接卸载…”，在原生确认框
  点击“确认卸载”，Mole 会在应用内完成卸载并刷新应用列表，不再跳转终端。
  Homebrew 管理的应用和需要管理员授权的位置仍保留“终端继续…”入口。

## 立即使用

- **下载 Mac 应用包**：[MoleDesk-1.1.0-macOS-arm64.zip](https://github.com/DZHAPPY/MoleDesk/releases/download/v1.1.0/MoleDesk-1.1.0-macOS-arm64.zip)
- 解压后把 `MoleDesk.app` 拖到“应用程序”文件夹，即可从启动台、程序坞或访达双击
  打开。本机已安装一份到“应用程序”文件夹。
- **从源码构建**：先克隆仓库，再按下方“构建”一节执行 `./Scripts/build_app.sh`。

本构建为 **Apple Silicon（arm64）**，最低 macOS 13。已在 macOS 27.3.1 的
Mac mini（Apple M4）上用 Mole 1.78.0 实测。

没有账号、订阅、应用内购买、付费解锁、联网激活或使用期限。源代码以
GPL-3.0-or-later 发布，可以自行审计、修改和重建。“永久免费”指本应用不设置
任何收费或解锁机制；上游 Mole 是 GPLv3 开源项目。

## 它能做什么

![MoleDesk 清理预览](docs/screenshots/clean-preview.png)

| 页面 | 能做的事 | 调用的 Mole 命令 |
| --- | --- | --- |
| **总览** | 健康评分、CPU、内存、磁盘、网络、设备信息、最近会话；每 6 秒刷新 | `mole status --json`、`mole history --json` |
| **智能清理** | 生成结构化只读预览；逐项查看可清理、已跳过、建议复核项目；确认后执行清理 | `mole clean --dry-run` → 明确确认后 `mole clean` |
| **空间分析** | 按大小列出目录/文件；点文件夹继续深入；点文件在 Finder 中显示；显示部分可读状态 | `mole analyze --json <path>` |
| **优化维护** | 预览 Mole 可执行的维护任务；查看跳过、不可用和失败项；确认后执行优化 | `mole optimize --dry-run` → 明确确认后 `mole optimize` |
| **活动记录** | 查看操作会话摘要，以及删除明细、方式、时间和路径 | `mole history --json --limit 200` |
| **更多工具** | 查看已安装应用、只读卸载预览，并在应用内确认卸载普通应用；安装包、构建产物、应用瘦身可先预览，再在终端逐项选择 | `mole uninstall --list`、`uninstall --dry-run --keep-data`，确认后应用内运行 `uninstall --keep-data`；其它交互任务在终端运行 |

应用内卸载流程：

1. 在“更多工具 → 卸载应用”中选择应用，点击 **预览卸载**。
2. 查看中文翻译后的只读清单（文件名、路径、软件名保持原样）。
3. 点击 **直接卸载…**，在原生确认框点击 **确认卸载**。
4. Mole 在应用内重新校验并卸载；完成后显示中文结果，安装列表和活动记录自动刷新。

![MoleDesk 应用内卸载成功结果](docs/screenshots/uninstall-success.png)

其他入口：

- 在“终端”中打开 Mole 的交互式磁盘浏览器、清理/优化保护名单、Touch ID for sudo、
  `mole update` 和完整主菜单。
- 活动记录采用“操作会话 / 删除明细”两个页签，日志来自
  `~/Library/Logs/mole/`，不会上传。
- 实际 `clean` / `optimize` 的输出可展开查看和复制；完整英文原始输出始终可查。

![MoleDesk 空间分析](docs/screenshots/analyze.png)

![MoleDesk 卸载应用](docs/screenshots/uninstaller.png)

*文档截图使用 `Tests/Fixtures` 中的演示数据，不包含本机真实历史或文件信息。*

## 界面中文化

`Sources/MoleLocalizer.swift` 是针对 Mole 1.78.0 固定文案的本地翻译层，不联网、
不调用外部翻译服务。

- **会翻译：** 分类标题、项目名称、结果与数量说明、英文状态词（skipped / dry /
  would clean 等）、常见警告、安装包来源、应用瘦身说明，以及卸载预览和卸载结果。
- **会保留：** 软件名、插件名、文件名、路径、命令、bundle ID、`--keep-data`、
  DNS、QuickLook、Spotlight、Intel、Homebrew、Launch Agents 等技术名称。
- **可核对：** 主界面的中文内容来自 Mole 的原始输出；所有预览和卸载结果页都有
  “查看英文原文”/“Mole 英文原始输出”，方便核对或反馈解析问题。
- **覆盖边界：** 这是针对 Mole 1.78.0 和常见输出的词条/短语翻译，不保证未来版本
  或罕见输出的每个英文单词都命中；未收录内容会保留英文并可查看原文。

## 安全边界

MoleDesk 不重新实现清理或删除规则。**判定、白名单保护、校验和最终执行都以
Mole 1.78.0 为准**，MoleDesk 只负责原生界面、状态展示、中文化和明确的操作确认。

1. **先预览，后执行。** `clean`、`optimize` 和应用内卸载的确认按钮，只有在本次只读
   预览生成后才可用；执行前会再次弹出原生确认框。执行完成后旧预览被清除，需要重新
   扫描才能再次执行。
2. **`clean` 的注意事项。** `mole clean` 判定可清理的缓存、日志等会被**永久删除**，
   且按 Mole 1.78.0 的默认行为会清空 `~/.Trash`。如果不想让某些项目被清理（包括
   废纸篓），请先到“更多工具 → 清理保护名单”设置。没有可用管理员授权时，Mole 会
   跳过系统级缓存，预览和结果中会标明。
3. **`optimize` 的注意事项。** 部分任务可能需要管理员权限。Mole 可能会自行弹出
   系统授权对话框；MoleDesk 不读取、不保存、不代填密码。取消授权后，Mole 会跳过
   需要权限的任务；跳过、不可用或失败项会如实显示。
4. **应用内卸载的确认方式。** Mole 1.78.0 的真实卸载需要一个终端确认提示。MoleDesk
   在你点击原生“确认卸载”之前不会启动卸载，也不会发送任何输入；确认后才通过
   `/usr/bin/script` 创建伪终端运行 `mole uninstall --keep-data -- "<应用名>"`。
   运行器只在观察到 Mole 完整的 `Enter confirm, ESC cancel:` 提示后，等待片刻并向
   该伪终端写入一次回车（Mole 在打印提示后会清空待处理输入，过早写入会被它丢弃）。
   不传 `--yes`，也不模拟任何其它按键。Mole 会重新扫描、校验并输出完整清单。
   - 卸载默认通过 Mole 的 Trash 模式：**应用移到废纸篓（可在废纸篓恢复）**，并移除
     预览列出的、归 Mole 处理的普通关联文件。
   - 应用内流程固定使用 `--keep-data`，**不会清理个人数据**；预览会列出保留的个人
     数据路径。
   - Homebrew 管理的应用、所在目录需要管理员写入权限的应用不会显示为可直接卸载。
     如果 Mole 在运行中意外要求管理员授权（例如 “Admin required…”/密码提示），
     运行器会在 Mole 移除任何文件之前发送 Ctrl-C 并停止，不读取、不发送、不保存
     密码，并提示改用“终端继续…”。管理员授权与密码交互仍由系统终端/Mole 处理。
5. **其它需要逐项选择的 Mole 功能继续在终端运行。** 安装包清理、项目构建产物清理、
   应用瘦身、保护名单、Touch ID 等会打开系统自带“终端”，由 Mole 原生交互界面
   逐项选择和确认；MoleDesk 不向这些流程发送输入，也不绕过确认。
6. **没有隐藏提权或外发。** 应用不包含联网代码、统计上报、账号、自动更新或后台
   服务。Mole 的日志只写入本机 `~/Library/Logs/mole/`。终端启动脚本位于
   `~/Library/Application Support/MoleDesk/Launchers/`，创建 7 天后自动清理。
7. **只读分析。** 空间分析只调用 `mole analyze --json`，不会删除文件。安装列表和
   卸载预览都是只读的；只有你确认直接卸载后，才会向 Mole 的交互卸载进程发送确认。

应用没有沙盒限制，因为系统沙盒会阻止它调用 Mole、读取 `~/Library/Logs/mole` 和
访问任意用户选择的目录。权限提示与 Mole CLI 在终端中运行时相同。

## 如何调用你本机安装的 Mole

启动时按以下顺序探测并验证 `mole --version`：

1. 环境变量 `MOLEDESK_MOLE_PATH`（自定义/测试用）
2. `/opt/homebrew/bin/mole`
3. `/usr/local/bin/mole`
4. `/opt/mole/bin/mole`
5. `~/.local/bin/mole`
6. 应用内置的后备引擎 `Contents/Resources/Engine/bin/mole`

在这台电脑上实际探测到的是 **`/opt/homebrew/bin/mole`，Mole 1.78.0，来源“本机安装”**。
所以以后 `brew upgrade mole` 更新本机 CLI 后，MoleDesk 会继续优先使用更新后的
版本。只有本机安装全部不可用时才使用内置后备引擎。

内置后备引擎是构建时从这台 Mac 的
`/opt/homebrew/Cellar/mole/1.78.0` 复制的完整快照（约 14 MB），包括上游 LICENSE、
README 和辅助程序，保证本机 CLI 被卸载后应用仍能打开和使用。

普通显示/预览调用通过参数数组执行，不拼接用户输入到 shell 命令；终端交接脚本经过
单引号转义。给 Mole 的输出强制设置 `NO_COLOR=1`、`TERM=dumb`，界面解析其纯文本/
JSON；解析失败时仍会显示原始输出，不会把解析失败伪装成成功。

## 构建

环境：macOS 13+、Xcode Command Line Tools（Swift 5.7+）、已安装的免费 Mole CLI。

```bash
brew install mole
git clone https://github.com/DZHAPPY/MoleDesk.git
cd MoleDesk
./Scripts/build_app.sh
```

生成（`Release/` 是本地构建产物，不提交到 Git；正式应用包通过 GitHub Releases 发布）：

- `Release/MoleDesk.app`
- `Release/MoleDesk-1.1.0-macOS-arm64.zip`

构建脚本会：

1. 从已安装的 Command Line Tools 中自动选择与当前 `swiftc` 兼容的最新 SDK。
   本机的默认 SDK（27.3）比 `swiftc` 的 Swift 前端略新，因此脚本自动使用了兼容的
   MacOSX 26.5 SDK；也可以用 `MOLEDESK_SDK=/path/to/MacOSX.sdk` 指定。
2. 用 `swiftc` 编译原生 SwiftUI/AppKit 程序（部署目标 macOS 13）。
3. 从 `Scripts/make_icon.swift` 重新生成 `.icns` 图标。
4. 复制本机 Mole 1.78.0 引擎、Info.plist、LICENSE 和第三方声明。
5. 做 **ad-hoc 签名**并校验，然后生成 zip。

本构建**没有** Developer ID 签名，也**没有**经过 Apple 公证。在这台电脑本地构建、
本地打开不需要额外操作；如果将来把这个 zip 发给其他 Mac（从互联网下载会带隔离
属性），首次打开可能需要在 Finder 中右键 → 打开。要面向公众分发，请用自己的
Developer ID 签名并公证，并保留 GPL 许可证与对应源代码。

## 测试

```bash
./Scripts/test.sh             # 解析器、本地化、模型状态机、shell 引用测试
./Scripts/test.sh --snapshots # 另外离屏渲染所有页面/弹窗的演示快照
```

测试夹具位于 `Tests/Fixtures/`，包括从真实 Mole 1.78.0 只读 dry-run 捕获后保存的
清理、优化、安装包、应用瘦身输出，以及人工演示数据。`Tests/SnapshotMain.swift`
用离屏 `NSHostingView` 渲染演示快照；`Tests/ProbeMain.swift` 是只读集成检查。
`Tests/ModelMain.swift` 通过 `Tests/fake_mole.sh` 假引擎测试 AppModel 状态机。

本次 1.1.0 交付前的实测结果：

- 98 项解析/本地化/模型断言通过：73 项解析、ANSI 清理、JSON 模型、中文化、shell
  引用断言，加上 25 项 AppModel 假引擎状态机断言。
- `Tests/UninstallProbeMain.swift` 配合 `Tests/fake_pty_mole.sh` 的 31 项应用内卸载
  安全断言通过。覆盖：预览前禁止执行；确认提示出现前不发送输入；观察到提示后才发送
  一次回车；正常流程成功并刷新应用列表；管理员提示出现时在移除前停止且不发送密码；
  没有确认提示时不发送输入；PTY 输出清理和中文化。
- 用真实 Mole 对三个普通应用（名称不公开）做只读卸载预览检查：预览退出码均为 0，
  主界面中文、路径/名称保留，且都符合应用内卸载条件。测试夹具中的本机应用标识已
  替换为示例名称，只保留输出结构。
- 用真实 Mole 对一个由测试创建、名称唯一的 20 KB 临时演示应用
  `/Applications/MoleDesk Uninstall Test 20261226.app` 做了一次真实应用内卸载：
  预览退出码 0 → 原生确认状态 → 应用内直接运行 → 退出码 0、用时约 8.7 秒；应用包
  从 `/Applications` 消失，安装列表从 39 个刷新为 38 个，Mole 的删除日志记录为
  `trash / ok`。14 项检查中有 13 项通过；唯一未通过的是“列出 `~/.Trash` 确认文件”
  这一项——macOS 隐私保护不允许测试进程枚举废纸篓，因此这个 20 KB 测试应用**可能
  仍在你的废纸篓里**，可直接手动移除；不影响应用本身的卸载结果。MoleDesk 的正式
  功能不依赖探针。
- 原生 `.app` 通过 `codesign --verify --deep --strict`，能从 LaunchServices 正常
  启动并保持运行。
- 真实 Mole 的 `status --json`、`history --json`、`analyze --json`、
  `clean/optimize/installer/purge/slim --dry-run` 均已验证成功。

除上述唯一一次针对测试临时应用的卸载外，验证中没有对任何已有应用执行卸载，也没有
真实执行 `clean`、`optimize`、`purge`、`installer`、`slim`、`remove`、`update` 或
其它实际删除。真实清理/优化由你在应用里预览并确认后才会运行。

更详细的记录见 [`docs/VALIDATION.md`](docs/VALIDATION.md)。

## 项目结构

```text
MoleDesk/
├── Sources/                 SwiftUI/AppKit 源码
│   ├── MoleDeskApp.swift     应用入口、窗口和菜单
│   ├── AppModel.swift        状态、异步流程、确认后的 Mole 调用
│   ├── MoleRunner.swift      引擎探测、普通子进程、终端交接
│   ├── MoleUninstallRunner.swift  应用内卸载的伪终端驱动、确认与安全中止
│   ├── MoleLocalizer.swift   Mole 输出的本地中文化
│   ├── Models.swift          JSON 模型、解析器、格式化辅助
│   ├── Theme.swift / Components.swift
│   ├── RootView.swift        侧栏、启动/缺失引擎状态
│   ├── OverviewView.swift
│   ├── OperationView.swift   clean / optimize 预览与执行界面
│   ├── AnalyzeView.swift
│   ├── HistoryView.swift
│   ├── ToolsView.swift       更多工具、卸载表单、工具预览
│   └── UninstallExecutionView.swift  应用内卸载进度、成功与安全停止结果
├── Tests/                   Swift 断言、夹具、离屏快照、只读/卸载探针
├── Scripts/                 构建、图标生成、测试脚本
├── Resources/               Info.plist、应用图标
├── docs/screenshots/        演示截图
├── LICENSE                  GPL-3.0
└── THIRD_PARTY_NOTICES.md
```

## 已知限制

- 当前发布包是 arm64（Apple Silicon）；本机 Mole 的 `status-go`/`analyze-go` 也是
  arm64。没有在本机验证 Intel 构建或 Apple 公证。
- 中文化是基于 Mole 1.78.0 常见文案的本地词条/短语翻译，不是完整的机器翻译引擎。
  未来上游 Mole 改变文本格式或出现未收录的新提示时，部分句子可能保留英文；主界面
  始终保留“英文原文”入口。
- 应用内直接卸载适用于放在可写目录的普通应用；**Homebrew 管理的应用、需要管理员
  写入权限的应用**仍应使用“终端继续…”，因为管理员授权和密码/触控 ID 交互保留在
  Mole/系统终端中。应用内卸载使用 `--keep-data`，保留个人数据；默认先移到废纸篓，
  不会自动清倒废纸篓。
- 直接执行 `clean` / `optimize` 时通过非交互输入运行 Mole：`clean` 不会主动请求
  管理员密码（因此系统级缓存通常会被跳过）；`optimize` 可能由 Mole 自己发起系统
  授权。如果想逐项控制管理员级清理/优化，请使用页面底部“在终端中运行交互版”。
- `purge` 的自定义扫描路径、白名单等高级配置在 Mole 原生终端界面中管理，MoleDesk
  不提供配置编辑器。
- 本应用不是 Mole 官方应用，也不包含 Mole 官方商业图形应用的任何功能。

## 许可证

本项目代码和随附的封装以 **GPL-3.0-or-later** 发布。Mole 同样使用
GPL-3.0-or-later；详见 [`LICENSE`](LICENSE) 与
[`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md)。

Mole 上游：<https://github.com/tw93/Mole> · <https://mole.fit/>
