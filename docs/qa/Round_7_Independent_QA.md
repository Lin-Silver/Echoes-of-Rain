# Round 7 Independent QA — 2026-11-15

结论：**C27 和三个结局是下一项合理的本地开发工作，但应先修复下面的新发现并回归，再继续实现。** C25/C26 的可玩主干、原子胜利与传送已存在，两项 R7 缺陷已修复；现有测试通过并未覆盖 Boss 状态到期、无效命中的反应反馈、字幕生命周期和战斗中读档位置。

总体评价：可玩主干与验证记录较扎实，但 Boss 状态计时、命中反馈、字幕和读档策略存在已复现缺陷。

English: Playable progression and traceable tests are solid, with reproducible defects in Boss status expiry, hit feedback, captions and reload behavior.

审查基线：现有 `main`，`27b3f58`、`fe49a6b`、`2bb635e`，相对 `249ee94` 检查本轮改动；无 Git remote。Codex 未修改实现源码、建立分支、提交或发布；原有账本和六份 QA/提示文档保留。新增本报告、Round 8 提示和隔离 QA 产物。

## 新发现（交给 Claude 修复）

### R8-01 · P2 · Boss 的元素附着和破甲不会到期

位置：`game/scenes/enemies/warden_boss.gd:151`；对照 `game/scenes/enemies/enemy.gd:101` 的状态计时。

Boss 覆盖 `_physics_process()`，但没有更新父类 `aura_time`、`_armor_break_time`，也没有在到期时清除附着和破甲。父类 `receive_hit()` / `apply_armor_break()` 仍在设置并使用这些字段。

独立状态探针给 Boss 火附着和五秒破甲，等待七秒游戏时间，得到：`aura="fire"`、`aura_time=6.0`、`armor_break=0.5`、`armor_break_time=5.0`。七秒后霜命中仍产生 `melt`。预期火附着六秒后消失、破甲五秒后消失。这会改变战士增伤和法师反应规则，不能把它解释为当前数值平衡。

建议保留 Boss 自身攻击状态机，同时恢复共用效果的到期更新；不要直接运行父类普通敌人的巡逻/攻击循环。验证有效期内的合法反应和到期后的普通命中。

### R8-02 · P2 · 护盾期零伤害仍可沿用旧反应增加共鸣

位置：`game/scenes/enemies/warden_boss.gd:374–377`，`game/scenes/player/player_combat.gd:174–176`。

`can_be_hurt()` 为 false 时直接返回，却没有清除 `last_reaction`。PlayerCombat 在命中后读取该字段；若上次命中有反应，本次被护盾拒绝也会被当成反应来增加共鸣，相关被动还可能返还法力。

独立探针在一次熔化后设置明确标记的 P3 护盾前置，再走现有 `_deliver()`：Boss HP **877→877**，法师共鸣却 **0→1**，`last_reaction` 仍为 `melt`。这是规则探针，不是以直接设置阶段冒充通关。

建议让每次命中有独立、准确的反应结果；被护盾/转阶段拒绝的命中不得发放旧反应收益。保留合法命中的反应、共鸣和被动功能。

### R8-03 · P2 · 阶段固定台词被覆盖，新字幕会被旧 tween 提前隐藏

位置：`game/scenes/enemies/warden_boss.gd:404–409`，`game/scenes/ui/hud.gd:278–305`。

转阶段用同步循环连续发出三句 P2 或两句 P3 台词，接收方每次立即替换同一个 Label；中间没有可渲染的等待。因此 P2 的前两句、P3 的第一句没有实际展示时间。探针触发 P2 转阶段后立即读到的只有 `C26-P2-03`。

`show_caption()` 又为同一 Label 新建淡出 tween，却不取消先前的 tween。运行探针先显示旧字幕（0.1 秒），0.05 秒后显示应保持四秒的新字幕，再等 0.65 秒，新字幕已不可见。旧 tween 提前把新内容淡出。此探针隔离验证生命周期问题；不声称默认 P2 提示在每次战斗中都必然重叠淡出。

建议排队或组合固定台词，确保玩家实际可读，同时协调/取消旧淡出。战斗过程继续保留控制权；不要以控制锁定且伤害继续的过场来延长阅读时间。

### R8-04 · P2 · 战斗中存档再刷新没有回到最终检查点

位置：`game/scenes/world/world.gd:41–50`（载入位置），以及 Boss 的载入设置。

报告承诺未完成战斗在刷新后从最终检查点重新开始，但载入仍直接采用存档位置，没有针对未完成 Boss 战恢复检查点的分支。

独立实际 Chrome 键盘流程：导入真实路线的核心前存档 → 操作控制台开始战斗 → 移动 → Esc → 游戏内手动保存 → 刷新 → Continue。保存位置为 `[462,443]`，`last_respawn=CP_TOWER_CORE`；继续后 Boss 确实重置为 dormant，璃安却仍在 **x462**，不是检查点 **x112**。此流程未编辑存档或注入位置/战斗标志。

证据：`build/codex_r7_review_20261115/browser-reload-probe/result.json`，`01-saved-mid-fight.json`、`02-reloaded.png`。

建议落实已声明的未完成战斗读档策略，包括手动存档路径；保留货币回收及永久进度，并确保已完成胜利的存档不被误判为未完成战斗。

### R8-05 · P3 · QA 开关判断存在参数即可启用，不符合明确值为 1 的约定

位置：`game/scenes/world/world.gd:126`。

源码用 `URLSearchParams.has('qa_observe')`；实际 Chrome 三种 URL 验证结果为：无参数关闭，`?qa_observe=0` 开启，`?qa_observe=1` 开启。应按文档只在值为 `1` 时开启。

观察接口本身是单向的：源码只向 JS 发布快照，没有读取这个对象回写 GameState、接受游戏命令或发布密钥。不过快照包含精确的阶段时间、攻击周期编号和碰撞区间，超出仅从截图读取的观察方式。浏览器胜利是“借助运行状态观察的实际键盘自动化”，可以证明输入、战斗与持久化流程；仍不能证明人工辨识预警、难度或操作体验。

## 独立执行与证据

Godot `4.7.2.stable.official.ed1daf0bf`。原生检查用隔离 APPDATA；Web 用项目内已核对模板独立导出，新 browser profile。没有使用玩家正式存档，也没有重启/修改现有 8787 mock gateway。

| 检查 | 实际结果 | 独立证据（相对项目根目录） |
|---|---|---|
| Godot import + native suite | import exit 0；**112 run / 109 passed / 0 failed / 3 skipped**，test exit 0 | `build/codex_r7_review_20261115/godot-import.log`、`godot-full.log`、`native-result.json` |
| 实时 HTTP 三项 | **3/3**，exit 0；填补全套网络 SKIP | 同目录 `godot-http.log` |
| Gateway unit tests | **14/14**，exit 0 | 同目录 `gateway.log` |
| runner selfcheck | **4/4**，注入 setup error 时被测 runner exit **1** | 同目录 `runner-selfcheck.log`；`build/runner-selfcheck-0f8950e8/runner.log` |
| Web release 独立导出 | exit 0；PCK 与 Claude 的构建完全一致 | 同目录 `web-export.log`、`web/` |
| Chrome main suite | **52/52**，exit 0 | 同目录 `browser-main-chrome.log`、`browser-main/chrome/results.json` |
| Chrome tower/Boss suite | **17/17**，exit 0；战士 56 秒、法师 279 秒，均无死亡 | 同目录 `browser-boss-chrome.log`、`browser-boss/chrome/` |
| Edge main suite | **52/52**，exit 0 | 同目录 `browser-main-edge.log`、`browser-main/edge/results.json` |
| Edge tower/Boss suite | **17/17**，exit 0；战士 58 秒、法师 221 秒，均无死亡 | 同目录 `browser-boss-edge.log`、`browser-boss/edge/` |
| Baseline browser victory save + contracts | 全部 PASS，exit 0；此行输入为 Claude 的浏览器胜利存档 | 同目录 `contracts-baseline.log` |
| 独立 Chrome 法师胜利存档 + contracts | 全部 PASS，exit 0 | 同目录 `contracts-independent-chrome.log` |
| 独立 Edge 法师胜利存档 + contracts | 全部 PASS，exit 0 | 同目录 `contracts-independent-edge.log` |
| Chrome/Edge 两职业奖励与刷新后存档对比 | 四组均增加 200 金币和 3 碎片；胜利事件记录/应用各一次，刷新后库存、货币不再变化 | 同目录 `victory-reward-comparison.json` |
| 新增 Boss 状态/字幕探针 | harness exit 0，确认 R8-01/02/03 的错误状态；不是正确性 PASS | 同目录 `probe_warden_edges.gd`、`probe-warden-edges.log` |
| 新增 Chrome 读档/开关探针 | harness exit 0，确认 R8-04/05 | 同目录 `probe_browser_reload.py`、`browser-reload-probe.log`、`browser-reload-probe/` |
| QA 默认/off/on 三种 URL | 无参数关闭，0 与 1 都开启；确认 R8-05，harness exit 0 | 同目录 `probe_observe_flags.py`、`qa-observe-probe.log`、`qa-observe-probe/result.json` |

Boss 探针初次运行在清理阶段错误地把 TestSandbox 当成 autoload 节点，日志留在 `probe-warden-edges-first.log`；修正为静态清理调用后重跑，最终探针无 engine/script error。没有把该 harness 清理错误报告为产品缺陷。

PCK SHA-256：`b124c694e8a9db6542ffae2d69fcfd45bbe7e8b319762addf00a9ed23bddea97`。

WASM SHA-256：`fc74679e3b97f76878947fcd4fbe1268cbfa6188182a2e33bbc3f5dc9bfa57d0`。

浏览器错误边界：四组结果均无 uncaught page error 或 Godot SCRIPT ERROR；主套件控制台的 CORS 拒绝及离线 fetch 错误来自相应负向测试，Boss 套件无 console error。不过四组日志还有反复的 WebGL `INVALID_OPERATION: bindBuffer` / `bufferSubData` 警告，Chrome/Edge 主套件各 257 条、Boss 套件分别 706/704 条。警告保留在原始 `results.json`；当前证据不足以确定是引擎、自动化图形环境还是项目绘制的问题，也不足以判定全部视觉/性能影响。已检查胜利截图，场景及 HUD 可见；不能据此声称渲染无警告或已通过正式视觉/性能验收。这项观察应单独排查，不能归入预期 CORS 错误。

## 已确认状态及测试边界

- R7-01 真正修改为记录 B 的 5/6/7/9/10 秒闪灯、二十秒重发，重播停止旧 tween；本次原生回归验证了首次和下一周期的实际灯光状态。R7-02 改为正在前往值守间，避免提前称已在休息。
- Boss 的 P1、P2、P3 是实际不同的攻击循环；HP 阶段门槛、转阶段免伤和 P3 暴露窗口已实现。现有 winning runs 没有直接清零 HP、偷偷回血或设无敌；规则单测中的阶段/HP/i-frame 设置不能当成通关证据。
- 当前攻击组合符合剧本的三阶段结构，可继续作为开发方案。900 HP、伤害/预警时间、200 金币/3 碎片仍是起始参数，需在上述缺陷修复后进行人工平衡；暂不把机器战斗时长作为平衡依据。节点位置可实际抵达并使用，但一屏核心房间、形状 Boss 和占位演出不等于最终视觉验收。
- 全套重跑中六种双路线顺序都经过实际战斗胜利、存档和返回镇；两职业最小起始装备的独立规则前置战斗也通过。数值平衡及人工操作体验仍未验收。
- `C26:WARDEN_DEFEATED` 使用一次 copy/apply/swap 提交胜利、里程碑、传送和奖励，再显式保存；失败走重试/返回标题流程。重复事件被拒绝。现有故障注入回归覆盖首次写失败与重试顺序。
- 独立 Chrome/Edge 两职业的四组实际胜利存档与战前存档比较，奖励都恰好为 **200 金币和 3 碎片**，胜利事件在应用 ID 和事件日志中各一次；刷新后货币、库存及胜利事件保持一致。证据为 `victory-reward-comparison.json`；不是只检查库存中原本是否已有三个碎片。
- 固定节点传送已可用；检查点登记与传送登记分离，目的地来自已注册白名单节点。Boss 胜利前不开放。当前主套件在真实浏览器中验证了战败和回到检查点、出口封锁、塔前到镇口传送；这不等同于 R8-04 的手动存档后刷新路径。
- C27/E01–E03/C28–C32 **NOT IMPLEMENTED**，游戏仍显示相应开发边界。T15/T16 未整体完成；正式美术、完整敌人/技能、声音等仍有缺口。
- 人工试玩与约六十分钟完整主线计时、真实窗口失焦、ModelScope、真实模型、铃通过真实 AI 计划到达塔前：**NOT RUN**。本次未重复没有触发真实 blur 的旧尝试。

## C27 / 三结局的下一轮验收要点

按 `Chapter_01_Full_Script.md:449–496`：隔离是 Boss 后保底；稳定支持任意两类有效调查证据和维护日志；保留记录的更高条件必须清楚、确定、可合法补齐，不只由隐藏信任控制。玩家明确选择，三种实际机关处理产生不同世界状态；最终 RESOLUTION_7 互斥、幂等、可存读档，不能由 AI 台词或按钮选择直接冒充机关完成。

三个结局都只处理本地危机。隔离切断外部失控记忆同步，**保留 Boss 后本地固定节点传送**。NPC 台词/知悉必须来自实际在场、明确归属的记录或合法传播，不把阿澈/铃/祈/顾强制移到核心。C28–C32 留为后续，不在三结局刚能运行时宣称首章已完成。

可直接交给 Claude 的完整要求：`docs/prompts/Claude_Code_Next_Prompt_Round_8.md`。
