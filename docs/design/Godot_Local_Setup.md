# 《雨界回声》本地 Godot、Claude Code 与 Codex 环境配置

> **2026-11-14 技术说明｜安装指导，不是已在用户电脑执行的操作。** 用户的操作系统、Godot 当前安装情况和项目实际源码未获证实。本文件引用的官方文档应以安装当日版本为准。**结论：在执行 Claude Code 的那台机器或远程开发机上安装 Godot 原生编辑器与匹配的 Web Export Templates；MCP 不属于必需依赖。** Codex 需要实机检查时，其能运行游戏的实际测试环境也应具备 Godot 或可打开的 Web 构建。

## 1. 必装与可选

| 项目 | 建议 | 原因 |
|---|---|---|
| **Godot 4 原生标准版（非 .NET 版）** | **必需（在实际执行开发/构建的机器）** | 本项目使用 GDScript；需要真实导入场景、编译/运行、执行编辑器命令行和导出；网页版编辑器不能导出项目 |
| **与所用 Godot 版本一致的 Web Export Templates** | **必需（做 Web 构建时）** | 没有匹配模板无法可靠生成 Godot Web 导出产物 |
| Git、一个可用代码编辑器/终端 | 推荐 | Claude Code 文件管理、审查、版本控制 |
| Node.js / Cloudflare Wrangler | AI 网关开发阶段需要 | Workers 本地测试/部署，与 Godot 无关 |
| Python 或其他本地静态 HTTP 服务 | Web 冒烟测试时需要一种即可 | 不应直接双击 `index.html` 用 `file://` 打开 WASM 游戏 |
| Chrome/Edge/Firefox 浏览器 | 发布前必须在支持目标中实测 | 检查 WebGL、WASM、索引数据库、音频、输入、CORS |
| **Godot MCP 服务器 / 编辑器插件** | **可选，首次开发不需要** | 官方 Godot CLI + 文件系统足以启动大部分开发/测试；社区 MCP 插件可辅助场景和节点检查，但有额外风险与维护成本 |

## 2. 在 Windows 安装（若使用 Windows）

1. 打开 [Godot 官方下载页](https://godotengine.org/download/)；选择稳定版 **Godot 4 Standard**（GDScript 项目不要额外选择 .NET/C# 分发版）。首次开发在 `project.godot` 中锁定版本和 Web 导出配置，后续不要轻率跨大版本升级。
2. 下载后解压并运行 Godot 可执行文件。Godot 是自包含发行，无须安装向导。建议放到一个稳定路径，例如 `C:\Tools\Godot\`，避免移动文件后脚本找不到编辑器。
3. 在 Godot 编辑器中选择 **Editor → Manage Export Templates**，安装与你使用的编辑器**同版本**的 Web 导出模板。官方导出说明：<https://docs.godotengine.org/en/stable/tutorials/export/exporting_projects.html>。
4. 打开实际游戏根目录中的 `project.godot`。注意：文档包没有游戏源码；若还只有 Markdown，需要 Claude Code 创建工程后才会出现 `project.godot`。
5. 在本机终端测试（需自己将 `godot` 配置为 PATH 中的命令，或替换成 Godot exe 完整路径）：

```powershell
# 仅在你已经正确设置 PATH 或使用完整 exe 路径时有效
godot --version
# 在实际 Godot 项目根目录执行；用于导入/静态解析，不是 GUI 试玩
godot --headless --editor --path . --quit
# 只有在 project.godot 和 Web export preset 已由 Claude Code 配置、
# 对应模板也已安装之后，才能执行下一个命令：
godot --headless --path . --export-release "Web" ./build/web/index.html
```

`Web` 是推荐的 export preset 名称示例；必须与实际 `export_presets.cfg` 中的名称匹配。输出目录要预先存在。若命令失败，优先查看 Godot 的真实终端日志，不要假设是源码可构建。

## 3. macOS / Linux

同样从官方下载匹配平台的标准版，确保可执行文件在 PATH 或使用完整路径，然后运行上述 Godot CLI（PowerShell 命令示例中的注释语法在 Shell 上同样可读，文件路径需自行替换）。对无桌面环境的 CI，允许 `--headless` 执行**导入与导出**，但它不等于实际可视化操作或完整游戏试玩。

官方命令行文档：<https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html>。

## 4. 本项目实际 Web 构建要求

- 优先 Godot 4 的 **Compatibility** 渲染器、**单线程** Web 导出、`GDScript`；Godot 4 的 C# 项目 Web 导出仍有官方限制。
- 导出 `index.html`、相关 `.wasm` / `.pck` / JS 文件，不要随意重命名会相互引用的资源。
- Godot 官方：Web 版本要求浏览器支持 WebAssembly 和 WebGL 2.0；Web 导出模板和正确 MIME/压缩配置非常重要。
- 项目有轻量 HTML/JS 启动层，可使用 Godot 支持的 Custom HTML Shell；先验证单线程导出基本运行，再加入访客验证和其他跨源内容。
- 用本地 HTTP 服务器访问，例如在已导出的 `build/web` 目录运行 `python -m http.server 8000`，再访问 `http://localhost:8000`；**实际浏览器测试**还需要检查脚本错误、音频解锁、IndexedDB 存档和 Worker 的 CORS。
- 最终魔搭 Static 的 iframe、storage 和缓存行为必须在真实公开链接独立验证；本地成功不等于魔搭成功。

参考官方：<https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html>。

## 5. 需不需要 Godot MCP？

**不需要强制安装。** 这是工具便利性问题，而不是 Godot 游戏能否运行的前置条件。

Claude Code 的主要开发路径可以是：读取/修改 GDScript、`.tscn`、`.tres` 等文本工程文件 → Godot 原生编辑器/CLI 解析 → 真机运行/浏览器测试 → 记录日志与失败项。Codex 作为独立 QA，也可以直接审查源码、构建和网页，并不依赖 Godot MCP。

如果之后发现 Claude Code 需要频繁通过工具读取当前编辑器里的场景树、运行时节点状态或编辑器资源，可以评估社区插件。例如 Godot Asset Store 收录了 **Funplay MCP for Godot**，称支持本地 Editor MCP Server、Claude Code/Codex 客户端配置和节点/场景检查。该条目属于**第三方产品信息**，不意味着 Godot 官方自带、我们已经安装或其安全性已经审计：<https://store.godotengine.org/asset/funplay/funplay-godot-mcp/>。

**引入 MCP 前必须核实：**

1. 插件来源、维护状态、许可证、Godot 版本及安装说明，禁止执行来源不明的脚本。
2. MCP 能调用的工具列表与最小权限；最好只访问当前游戏项目目录，不能随意访问用户电脑其他资料。
3. 不让 MCP 拿到 Cloudflare/API 明文密钥、私人资料或真实生产部署权限。
4. 禁止 MCP 未经批准对外网络连接、发布或自动更改安全相关配置。
5. 运行 MCP 时实测它真的能读取场景/节点；不因为安装说明写着“支持”就标记为测试通过。

**建议顺序：先只装原生 Godot + Web 模板，Claude Code 做好第一个可运行场景。只有真实遇到工作流痛点时，再决定是否加 Godot MCP。**

## 6. 与 Claude Code / Codex 的现实能力边界

- **Claude Code** 如果运行在能访问该 Godot 安装、项目源码和终端的机器上，可以使用命令行工具导入、构建、运行测试；是否能够操作可见游戏窗口取决于实际连接/自动化能力，不能预先声称一定可以。
- **Codex** 作为独立 QA，应获得同一源码版本和可用图形测试环境，才可能实际试玩。仅有无头 CLI 或 Web 构建日志不等于真实试玩；无法控制窗口时报告 `NOT TESTED`。
- 不要求用户在“本机”和“云端”都安装 Godot；**安装在实际执行编译和 GUI 测试的机器上即可**。如果开发 Agent 运行于云环境，需要由该云环境单独提供或安装 Godot，本机安装不能自动被远程工具使用。
- `Godot MCP` 只能扩展编辑器交互，不能替代真实浏览器测试、两职业通关、全剧情分支测试或 Cloudflare 网关安全测试。

## 7. 第一轮环境检查的验收记录

请让 Claude Code 在真实项目目录记录：

- 实际操作系统与 Godot 完整版本号；GDScript、Compatibility、Web export preset 的真实配置。
- `godot --version` 真实输出和 `--headless --editor --path . --quit` 的真实退出码、导入错误。
- Web 模板是否安装；`--export-release "Web"` 输出文件树及大小（如果已配置）。
- 本地网页是否能由浏览器打开、是否能操作角色，是否有截图或日志。
- 对 MCP 的决定：未安装（不必阻断）/已测试可用/已安装但未验证。

**当前本文只是安装建议；没有连接或审计你的电脑、Godot 安装或任何本地仓库。**
