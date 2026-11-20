# Round 4 — 独立验证与修复交接

验证日期：2026-11-14。基线：`0141da6c1287e4ba59b0cc8f9af2ee10ebc8d128`（包含 `182c649`）。Godot `4.7.2.stable.official.ed1daf0bf`。原版实测与隔离副本里的修复试验分开记录。

## 实测结果

| 项目 | 结果 |
| --- | --- |
| Windows 桌面 GUI | 启动原版，点击新游戏进入雨眠镇，看到检查点提示及 AI 离线提示。仅验证到开场；下列路线验证是脚本实跑。 |
| Godot 导入与回归 | 导入退出码 0；回归报告 65 项、0 断言失败，其中 3 项 HTTP 用例在快速轮跳过，另行连接本地模拟网关执行 3/3。矿坑先行、森林先行、低信任且关 AI 不找岩三组均通过断言；旧森林档可进入矿坑并重存。原版有 748 条释放后回调错误，整体不能作为无错误通过。 |
| 补充矿坑实跑 | 两个新档从镇内开场走到矿坑。战士修梯、法师走侧井，两者均用正常攻击击败重装守卫，均未使用控制台，随后取得 `E_M`。M04 分别选择请岩检查和留守镇里：状态互斥、未发矿石，存读档后保留；检查选项以玩家转述记录棱镜裂纹。2 项、0 断言失败，原版回调错误仍存在。 |
| Worker 与契约 | Node 单测 14/14；`python -I tools/check_contracts.py` 通过。Godot HTTP 联调使用本地 mock，无生产模型调用。 |
| 本地 Web | 用原版源码导出单线程 Compatibility 构建。Chrome 157.0.8103.78 与 Edge 157.0.4341.60 均用真实浏览器引擎验证 WASM/PCK 加载、开新档、键盘移动、菜单下载 JSON、刷新后续玩、选择文件导入旧森林档、坏 JSON 拒绝且保留当前档、关闭浏览器后同一配置目录重开、阻断 mock 网关后仍可续玩和导出。Chrome 另用键盘完成了雨眠镇 → 矿坑 → 雨眠镇的切换。两者为本地自动化操作，非人工长时间试玩。 |

Web 构建使用从 [Godot 4.7.2 官方下载入口](https://godotengine.org/download/archive/4.7.2-stable/) 定位的镜像。下载并校验了 TPZ 内 `web_nothreads_release.zip` 的精确字节范围、条目长度和 CRC，以及内层 ZIP 的所有成员 CRC。仅将模板放进本项目 QA 专用 APPDATA。原有整包下载继续运行；未验证整包 SHA-512，也未执行全局安装。

## 已复现缺陷

1. **P1 · 测试可删除玩家存档。** `game/tests/test_runner.gd:9` 只关闭自动存档；`game/tests/test_mine_rules.gd:26,52` 等测试仍直接操作 `game/autoload/save_manager.gd:10–12,91` 的默认主档和备份。复现：在隔离 APPDATA 的正式槽放入有效旧档，运行 `--filter=test_mine_rules`，进程返回 0，槽文件已消失。期望：从任何入口运行测试都只使用测试槽，现有主档及备份的哈希保持一致。首轮独立回归按项目现有命令使用了默认目录，存在触碰原有存档的可能；此前没有存档快照，无法确认原先是否存在个人进度或是否受影响。之后涉及写盘的 Godot QA 使用独立 APPDATA。修复前不要直接用正式目录运行回归；修复验收需覆盖全量、筛选、HTTP 和可写盘的视觉测试入口。
2. **P2 · 离开矿坑后状态变更触发失效回调。** `game/scenes/world/world.gd:603` 的匿名回调捕获升降梯交互节点，信号发出时节点可能已随旧场景释放。最小复现命令见下方，旧档测试释放矿坑场景后，下一项 `GameState.new_game()` 起出现 `Lambda capture at index 0 was freed`，该筛选轮报 45 条。Chrome 通过旧档进矿坑、返回镇上、退出到标题并继续游戏，也在控制台捕获相同错误。隔离副本改为绑定世界节点的具名方法后，扩展套件 67 项、0 断言失败，释放后回调错误降为 0；剩下 3 条 JSON 解析错误来自刻意送入坏档的负例。用候选源码重新导出 Web 并在 Chrome 重做同一路线，未再出现回调错误。候选差异已通过 `git apply --check`，仍待 Claude Code 合入及针对合入版本复验。
3. **P3 · Esc 可暂停，第二次 Esc 不恢复。** Chrome 960×540 中进入游戏后按 Esc 两次，暂停菜单仍在，仍能点击导出；点 Resume 可以恢复。期望：同一键能开关暂停。检查 `game/scenes/world/world.gd:105,759,798`，暂停期间接收按键的是仍在运行的菜单层，而世界节点上的切换处理不会运行。修复后应验收键盘可开、可关且不会触发两次。
4. **P3 · 英文键位栏右端裁切。** 桌面窗口和 Chrome 960×540 中可见末尾 Esc 提示越过画面边缘；`game/scenes/ui/hud.gd:40–45` 给提示栏设置了左边距和底部位置，未将整行约束在可用宽度。期望：默认视口可读到完整键位提示。浏览器运行截图可复核。

## 复跑与证据

在项目目录执行。修复 P1 之前，先给 Godot 子进程指定独立、唯一的 APPDATA，例如在新 PowerShell 进程执行以下命令：

```powershell
$env:APPDATA = Join-Path (Get-Location).Path ("build\qa-appdata-" + [guid]::NewGuid())
New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
$godot = Resolve-Path 'Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe'
& $godot --headless --import --path game
& $godot --headless --fixed-fps 60 --path game res://tests/test_runner.tscn -- --filter=test_mine_rules
```

- 全量回归用同一命令去掉 `-- --filter=test_mine_rules`；HTTP 联调用 mock 网关加 `EOR_GATEWAY_E2E=1`，用实时时钟运行 `--filter=test_ai_integration`。快速轮的测试器会为 3 个跳过的 HTTP 用例同时打印 PASS，因此应以独立联调记录为准。
- 本地证据目录 `build/qa-0141da6/`：`godot-tests.log`、`isolated-slot-evidence.txt`、`godot-isolated-save-repro.log`、`godot-mine-extra-final.log`、`godot-callback-candidate.log`、`lift-callback-candidate.diff`、`chrome-e2e.log`、`edge-e2e.log`、`chrome-mine-ui-events.json`、`chrome-mine-candidate.log`、`chrome-bad-import.png`、`chrome-escape-twice.png`。Web 原版导出在同目录的 `web/`；PCK SHA-256 `6fc1aeba1121b8c18aa05ae8afc8af1e870ccbca8ca3dd51a605d741a5a04a52`。
- 尚未验收：Firefox、隐私模式、限制第三方存储和正式魔搭 iframe/Worker；本地浏览器通过不能替代这些场景。档案路线、钟塔、Boss、结局、剩余敌人与音频不在此轮可玩构建内。没有真人从新档通关计时，不能据脚本帧数判断 60 分钟指标。未发布。
