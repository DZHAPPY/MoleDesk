# 交付前验证记录（MoleDesk 1.1.0）

日期：2026-12-26（Asia/Shanghai）  
测试机器：Mac mini（Apple M4，16 GB），macOS 27.3.1  
测试引擎：本机 `/opt/homebrew/bin/mole`，Mole 1.78.0（Homebrew，arm64）

## 构建与启动

- `Release/MoleDesk.app` 成功构建（1.1.0 / build 2，约 20 MB）。
- `codesign --verify --deep --strict --verbose=2`：`valid on disk`，满足 designated
  requirement（ad-hoc 签名，未公证）。
- 从 zip 重新解压后的 `.app` 再次通过签名校验；内置引擎
  `Contents/Resources/Engine/bin/mole --version` 返回 Mole 1.78.0。
- 通过 LaunchServices 启动 `/Applications/MoleDesk.app`，进程保持运行，未产生
  MoleDesk 崩溃报告。

## 1.1.0 中文化

- 清理、优化、安装包和瘦身预览已用 Mole 输出夹具重新渲染；分类标题、行标题、
  统计、提示和说明以中文显示。夹具中的本机应用标识已替换为示例名称，只保留输出结构。
- 安装包文件（`ExampleBrowser.dmg` 等）和瘦身目标应用名（`Demo App` 等）保持原样；
  `Downloads` 等来源标签显示为“下载文件夹”。
- 真实 Mole 卸载预览抽查了三个普通应用（名称不公开），显示中文标题与说明，路径和
  软件名保持原样；三个应用均通过应用内卸载条件检查。
- “Mole 英文原始输出”仍可展开查看并复制未翻译的 Mole 原始文本。
- 98 项解析/本地化/模型断言通过（73 项解析、中文化、JSON 与 shell 引用断言；
  25 项 AppModel 假引擎断言）。

## 应用内卸载：隔离假引擎

`Tests/UninstallProbeMain.swift` 在单独的 LSUIElement app 中运行，只用
`Tests/fake_pty_mole.sh`，不调用真实卸载。31 项检查全部通过：

- 在生成预览之前，应用内卸载被禁止；预览生成后，正常可写应用才可执行。
- AppModel 完整流程：预览 → 应用内确认状态 → PTY 卸载 → 中文成功结果 → 应用列表
  刷新，目标应用选择被清除。
- 运行器在 `Enter confirm, ESC cancel:` 提示出现之前不发送回车；看到完整提示后等待
  0.45 秒（Mole 会 drain_pending_input），只发送一次换行。
- 管理员提示“Admin required to uninstall selected apps / Password:”出现后，运行器
  发送 Ctrl-C 并在约 2.6 秒内结束；没有出现“Uninstall complete”，假引擎也没有
  收到任何密码或后续输入。
- 对不存在的 `NoPrompt Demo`，没有确认提示时不发送任何输入，退出码 1。
- PTY 输出中的 ANSI 序列、光标控制、Braille 旋转动画和多余的 CR 重绘已清理；中文
  翻译覆盖提示行、完成结果与密码中断提示。

## 应用内卸载：真实 Mole 端到端

`Tests/RealUninstallProbeMain.swift` 只针对它自己创建的唯一临时应用
`/Applications/MoleDesk Uninstall Test 20261226.app`（20 KB，bundle ID
`com.moledesk.uninstall-probe.20261226`）操作，不包含任何已有应用。

- 真实 Mole 1.78.0 的只读列表识别到新增的测试应用。
- 真实预览退出码 0，含 `Files to be removed:`；本地化文本含“将移除的文件”等中文，
  且测试应用的名称和路径保持原样。
- 应用内卸载（真实 `mole uninstall --keep-data -- <name>`，经 `/usr/bin/script`
  伪终端）在约 8.7 秒内成功，退出码 0；Mole 输出“Uninstall complete / Removed 1 app”，
  测试应用从 `/Applications` 消失，卸载后应用列表已刷新。
- 14 项探针检查中 13 项通过。唯一未通过项是尝试列出 `~/.Trash` 核实文件：macOS
  隐私保护拒绝了测试进程读取废纸篓，并非卸载失败。
- Mole 自己的 `~/Library/Logs/mole/deletions.log` 记录
  `2026-12-26T03:00:07+0800  trash  20  ok  /Applications/MoleDesk Uninstall Test 20261226.app`，
  `operations.log` 也记录为 `TRASHED ... (20KB)`，确认采用了默认 Trash 模式。
- 因为探针无法读取废纸篓，也未能删除废纸篓里的测试残留；如果它仍在废纸篓中，可
  手动移除。这是验证过程留下的唯一临时应用，大小约 20 KB。

真实 Mole 只读卸载预览另外抽查了三个普通应用（名称不公开）：

- 三个预览均退出码 0、`previewName` 匹配、主界面中文化、无英文段标题残留。
- 三个应用均满足“可应用内直接卸载”（父目录可写、非 Homebrew、Mole 预览给出移除计划）。

## 真实 Mole 只读集成（1.0.0 记录）

| 检查 | 结果 |
| --- | --- |
| 引擎探测 | 2.08 秒完成 bootstrap，选择 `/opt/homebrew/bin/mole` 1.78.0，来源“本机安装” |
| `status --json` | 成功解码：主机、CPU、内存、磁盘、网络、健康评分、运行时间等 |
| `history --json --limit 200` | 成功解码：当时读取到 18 个会话、85 条删除明细 |
| `analyze --json <project>` | `scan_status=complete`，8 个条目，1.22 秒 |
| `clean --dry-run` | 退出码 0，13.26 秒，14 个分区；标题“预计可释放 1.55GB” |
| `optimize --dry-run` | 退出码 0，3.32 秒，19 个分区；3 项可执行 |
| `installer --dry-run` | 退出码 0，2.05 秒，检测到 8 个安装包 |
| `slim --dry-run` | 退出码 0，14.30 秒；列出 19 个含 Intel 代码的应用，共 2.21GB |
| `purge --dry-run` | 退出码 0，1.31 秒；当时没有发现可清理构建产物 |
| `uninstall --list` | 退出码 0；读取到普通安装的应用列表 |
| `uninstall --dry-run --keep-data <普通应用>` | 退出码 0；只读预览成功返回，无改动 |

## 界面验证

- 使用离屏 `NSHostingView` 渲染 12 张 2x 分辨率快照：六个主页面、清理首次进入页、
  安装包预览弹窗、卸载浏览/预览弹窗、应用内卸载进行中、卸载成功、管理员提示安全
  停止。
- 修复了此前侧栏装饰尺寸挤压导航内容的问题，以及卸载预览按钮启用条件中演示夹具
  路径不存在的测试夹具问题。
- 文档截图使用 `Tests/Fixtures` 的演示数据和临时演示路径，不包含本机真实历史或
  用户信息。

## 没有执行的操作

- 没有对任何已有用户应用执行真实卸载。唯一真实卸载目标是本记录所述的 20 KB 临时
  测试 bundle，已不在 `/Applications`。
- 没有真实执行 `clean`、`optimize`、`installer`（交互删除）、`purge`（不带
  dry-run）、`slim`（交互执行）、`touchid enable/disable`、`update`、`remove`。
- 没有读取、输入或保存任何密码；管理员提示安全测试只使用假引擎和 Ctrl-C 中断。
*** End Patch
