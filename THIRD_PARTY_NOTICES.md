# 第三方组件与商标说明

## Mole

- 项目：Mole — Deep clean and optimize your Mac.
- 上游作者：tw93 与 Mole contributors
- 上游地址：https://github.com/tw93/Mole
- 项目主页：https://mole.fit/
- 本应用使用并随应用附带的本机引擎版本：**Mole 1.78.0**
- 许可证：**GNU General Public License v3.0 or later**

Mole 是独立的上游项目。MoleDesk 是免费的社区图形前端，**不是 Mole 官方应用**，也不代表上游对 MoleDesk 的认可。MoleDesk 没有解锁、绕过或重新分发 Mole 的付费版本功能；它只调用 `brew install mole` 所提供的免费开源命令行引擎。

`Contents/Resources/Engine` 是构建时从本机 Homebrew 安装的 Mole 1.78.0
复制的完整引擎快照（包括脚本、Go 辅助程序、README、LICENSE、SBOM 等），
用作本机安装不可用时的后备。构建应用的电脑上运行的应用优先调用
`/opt/homebrew/bin/mole` 或其它检测到的本机安装，因此 Homebrew 升级后
会继续使用更新后的本机引擎。

Mole 的源代码与许可证:

- https://github.com/tw93/Mole
- `Contents/Resources/Engine/LICENSE`

## MoleDesk

MoleDesk 的图形界面与封装代码同样以 **GPL-3.0-or-later** 发布，详见本仓库的 `LICENSE`。你可以查看、修改、重新构建并再分发它；没有订阅、账号、应用内购买或功能解锁。

## Apple 系统组件

MoleDesk 使用 macOS 自带的 SwiftUI、AppKit、UniformTypeIdentifiers 和系统“终端”应用。它不会下载或捆绑任何额外商业组件。
