# Round 6 Independent QA — 2026-11-15

结论：**建议同意开始本地 C25–C26 开发。** R6-01、R6-02 已独立复验修复，C22–C24 已形成可操作的救援流程。本轮发现两处非阻断的一致性问题，应在下一轮顺手修正。此结论是开发推进建议，不是首章完成、人工试玩或发布验收通过证明。

审查版本：现有 `main`，`df48b7a`（修复）、`46d23ec`（塔内内容）、`249ee94`（进度记录）；相对 `4a47b27` 检查改动。仓库没有配置 Git remote。Codex 未修改 game/web/gateway/contracts 源码，未建立分支、提交或发布；保留原有未提交账本及四份 QA/提示文档。本次只新增本报告、下一轮提示和隔离 QA 产物。

## 新发现

### R7-01 · P2 · 接收器灯光周期与现场计时、字幕不一致

位置：`game/scenes/world/world.gd:1109–1128`、`game/data/dialogue/c22_c24_tower.json:79–82`。

现场记录乙的五次击打是 5/6/7/9/10 秒，再于 25/26/27/29/30 秒重发；字幕明确说“二十秒后”。`C22_SIGNAL` 有八个槽，而 `_blink_receiver()` 每槽使用 0.28 + 0.16 秒，再加 0.9 秒间隔，脚本设定的循环周期是 **8 × 0.44 + 0.9 = 4.42 秒**。这也压缩了记录中的槽间距。当前字幕没有说明这是加速预览。

这是一项可由源码直接确定的一致性缺陷；本次没有通过录像测量墙钟周期。它不会封死主线，玩家仍可从两份记录算出正确答案，键盘解码也已通过。建议统一灯光、记录与字幕；若保留快速演示，明确标成加速的节奏示意，不再把灯光演示描述为实时二十秒周期。再次交互时应取消旧灯光 tween，再开始新演示，避免多个 tween 同时控制同一盏灯；后一点是源码审查发现的风险，本次未专门复现重叠灯光。

### R7-02 · P3 · 阿澈仍在走路时，HUD 已称他在值守间休息

位置：`game/scenes/ui/hud.gd:119–120`、`game/data/i18n/ui.json:1258–1260`、`game/scenes/world/world.gd:1204`。

`RESCUE_5` 一提交，HUD 就显示“阿澈在值守间歇着”。此时阿澈的身体才开始从维护舱走向值守间。独立浏览器截图 `build/codex_r6_review_20261115/c23-keyboard-corrected/rescue-by-keyboard.png` 同时显示该提示和仍在维护舱方向行走的阿澈，确认了短暂的显示与实际位置不符。其状态位置先写目的地，是当前 NPC 动画实现方式；本报告不要求为此重构整个 NPC 系统。

建议用“阿澈已获救，正前往值守间休息”等准确表述，或等可见到达后才显示正在休息。原有路线测试另验证了身体最终走到值守间，因此这不是未完成转移或主线卡死。

## 已独立验证

Godot：`4.7.2.stable.official.ed1daf0bf`，使用项目内的 console executable。原生运行隔离 APPDATA，测试本身也使用 TestSandbox；浏览器使用新建的项目内 profile。未导入或使用玩家正式存档。

| 检查 | 实际结果 | 独立证据（相对项目根目录） |
|---|---|---|
| Godot headless import | exit 0 | `build/codex_r6_review_20261115/godot-import.log` |
| 原生全套 | **101 run / 98 passed / 0 failed / 3 skipped**，exit 0 | 同目录 `godot-full.log`、`native-result.json` |
| 实时 HTTP 集成，连接现有本地 mock gateway | **3/3**，exit 0；填补上面三个网络 SKIP | 同目录 `godot-http.log` |
| R6-01 上轮独立反例重测 | NPC inventory `[]`、旧矿石计数 `"not-a-number"`、`"7"` 均返回 `bad_npc_*`；无 script error | 同目录 `save-edge-retest.log` |
| R6-01 新回归 | 非法容器、字符串/负数/小数计数拒绝；合法旧 ID 迁移；导入失败不改内存、主档、备份 | `test_round6_regressions.gd` 在全套通过；浏览器对应检查通过 |
| R6-02 runner selfcheck | **4/4**；注入 NEW_GAME setup error 时被测 runner exit **1** | 同目录 `runner-selfcheck.log`；`build/runner-selfcheck-fd55a268/runner.log` |
| Gateway unit tests | `node --test test/`，**14/14**，exit 0 | 本次执行工具输出；Claude 原始日志另在 `build/r6-evidence/logs/test_log_gateway.txt` |
| 独立 Web release 导出 | exit 0；PCK 与 Claude 构建完全一致 | 同目录 `web-export.log`、`web/` |
| Chrome 重跑作者浏览器套件 | **43/43**，exit 0 | 同目录 `browser-chrome.log`、`browser-check/chrome/results.json` |
| Edge 重跑作者浏览器套件 | **43/43**，exit 0 | 同目录 `browser-edge.log`、`browser-check/edge/results.json` |
| 额外 Chrome 完整键盘 C22→C23→C24 | **12/12**，exit 0；实际跳台、两闸开门后才救援 | 同目录 `c23-keyboard-corrected.log`、`c23-keyboard-corrected/results.json` |
| 新导出的键盘救援存档 + contracts | schema、fixtures、`08-rescued.json` 全部 PASS，exit 0 | 同目录 `contracts-final.log` |

原生 import/full/HTTP 日志没有 `ERROR` 或 `SCRIPT ERROR`。全套中的 WARNING 来自非法操作拒绝和存档失败注入等负向测试。浏览器 event log 中的 CORS/connection-refused/fetch 错误来自明确设计的拒绝与断网检查，不是“控制台完全零错误”；两浏览器没有 uncaught page error 或 Godot script error。

独立构建 SHA-256：

- `index.pck`: `a65e372895b3008802e729ce5875fda00aac65214cb90d814132de56461125fc`
- `index.wasm`: `fc74679e3b97f76878947fcd4fbe1268cbfa6188182a2e33bbc3f5dc9bfa57d0`

## 流程与测试可信度

全套中六种双路线顺序都从新存档经实际玩家物理、战斗、交互和剧情推进到救援，覆盖战士/法师、低信任、AI 关闭、顾拒绝、错误调频/拉闸；随后存读档一致。规则单测会直接设置指定前置状态，不能把这种单测当成从零游玩证据。铃在塔前接应同样是直接设置位置的规则测试，尚未证明一条真实 AI 行动计划把她带到塔前。

作者原有 43 项 Web 检查在 C24 使用 bot 已开门的存档，所以单凭 43/43 不能证明浏览器 C23 的跳台与拉闸可玩。本次额外 Chrome 测试从真实路线的 `route_tower_inner_entry.json` 开始；未编辑存档、未注入开门/证据/救援标志，使用实际 A/D、Space、E、Enter 完成两份记录、解码、敌人处理、错序复位、辅助断电、下闸、两级跳台、上闸及救援。导出结果证明开门前未救援、救援事件一次且传送仍锁定。只在 Chrome 补了这条完整键盘路径；Edge 仍只有原有 43 项套件。

补充测试最初两次在第二平台失败，原日志、源脚本和截图保存在 `c23-keyboard/`、`c23-keyboard-retry/`。原因是 QA 坐标：目标 x1872，实际上层平台从第 59 列即 x1888 开始，角色未跳到平台下方。改为两层重叠区 x1904 后，原来的 450 ms Space 持续时间就完成了跳跃。最终全流程在 `check_c23_keyboard_corrected.py`。没有改游戏物理或放宽验收，没有将这两次 harness 失败报告成游戏缺陷。

## 剧情与方案审查

- C22 证据只定位求救信号，不提前确认阿澈现在存活；C23 门实际打开后才能 C24。这符合 `Verification_Plan.md` 的 NAR-04 和固定证据 DAG。
- 12 秒主钟与 20 秒信号可以从现有记录独立推导，作为开发参数合理；它们是新增提案，并非既有用户固定数值。需要解决 R7-01 的表现一致性。
- 开门前显示未知声音，有助于保留身份与当前生命状态的不确定性。此处“声音”是文字说话人标签，没有新增配音/TTS。
- 值守间作为实际可达安全区合理；阿澈确实可见地走回去。房间目前是开发布局与占位美术，不能视为最终房间设计/画面验收。
- 铃仅在真实位于塔前且玩家接近时接收有来源的消息，没有被剧情强制瞬移。她收到的是 reported claim，不是假装亲眼看见的 fact。
- C24 的坐下、递水等动作主要通过文字表达；当前占位角色和场景不能证明完整 S/A 级镜头、关键逐帧动作已完成。

## 下一轮边界

C25–C26 是合理的下一项内容工作，但 T15/T16 整体仍是 PARTIAL。下一轮须按 `Chapter_01_Full_Script.md:415–447` 实现三阶段真实战斗，而不是只加台词或胜利开关：两职业、任意两类有效调查证据、低信任/AI 关闭均有胜利路径；不依赖稀有随机掉落或第三条路线。Boss 实际三阶段完成且 HP 归零后，幂等原子提交 WARDEN_6/BOSS_DEFEATED、奖励和传送权限，存档成功后推进。必须有检查点、死亡/重试、重复回调和写档失败检查；传送只允许已激活固定节点之间，战斗和任意地点不能发起。

NOT IMPLEMENTED：C25 以后 Boss、结局、尾声；完整敌人/技能/正式美术与声音仍有缺口。S04 自由输入与铃离镇时的回退、重要 NPC 记忆内容被裁剪的既有问题继续留在 backlog。

NOT RUN：人工试玩、实际约 60 分钟主线计时、真实窗口失焦、ModelScope 公开部署、真实模型与生产账单风控验收。当前主线尚未结束，也不能测得完整首章时长。独立检查与本次截图全部来自自动化，不冒充人工试玩。

本次新文件：`docs/qa/Round_6_Independent_QA.md`、`docs/prompts/Claude_Code_Next_Prompt_Round_7.md`。隔离脚本、导出、截图、profile、日志位于 `build/codex_r6_review_20261115/`；runner selfcheck 自建隔离目录为 `build/runner-selfcheck-fd55a268/`。原有账本和 QA 文件保持原样。
