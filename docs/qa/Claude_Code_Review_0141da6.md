# Claude Code 代码审查与下一轮建议

审查日期：2026-11-14（America/Denver）。源码基线：`0141da6c1287e4ba59b0cc8f9af2ee10ebc8d128`，包含矿坑提交 `182c649`。本次由 Codex 独立审查、复跑和制作交接文档；未修改游戏、网关或契约源码，未提交、推送、发布。

**结论：已有可运行的镇内、森林和矿坑调查切片，工程方向可以保留；目前不满足完整第一章验收。下一轮应先修复存档与测试可靠性，再补档案线、铃的雨夜戏、梦开场及真实塔前汇合。**

完整可复制提示词见 [Claude_Code_Next_Prompt_Round_5.md](Claude_Code_Next_Prompt_Round_5.md)。本报告补充、而不覆盖已有未提交的 `Round_4_Independent_QA.md` 和 `Dev_Progress_Ledger.md`。

## 1. 审查依据与范围

对照 `Agent.md`、`GDD.md`、`Chapter_01_Story.md`、`Chapter_01_Full_Script.md`、`Implementation_Plan.md`、`AI_NPC_Contract.md`、`Verification_Plan.md`，并检查现有独立 QA、进度台账、资源许可和本地运行资料。

源码重点检查：状态事务与存档编解码、AI 请求/Validator/NPC 执行器、区域与剧情路由、对话和菜单、装备与技能规则、敌人及命中载荷、Worker 会话/限流/输出过滤、测试入口、Web shell 和导出配置。没有逐项验证全部技能手感、全部对白演出和全部平台行为，不作全面无缺陷结论。

入口规则与部分 README 仍保留“仅设计目录”的历史描述；当前实际已有源码。进度台账的后续轮次已更新部分状态，不能只读取最早的任务表。`Animation_Integration_Spec.md` 的 Codex 美术导入措辞与现行唯一开发者分工不一致，后续交接应以现行规则为准，不据此让 Codex 接管开发。

## 2. 本次实际验证

Godot：`4.7.2.stable.official.ed1daf0bf`。全部写盘运行使用项目 `build/claude_review_20261114/` 下独立 APPDATA；浏览器也使用独立配置目录。测试没有访问玩家正式存档槽。

| 项目 | 实际结果与边界 |
|---|---|
| Godot `--headless --import --path game` | 退出码 0。 |
| Godot 全量 `--headless --fixed-fps 60 --path game res://tests/test_runner.tscn` | 退出码 0；打印 65 PASS，实际 3 个 HTTP 用例跳过；零断言失败，**748 条释放后回调错误**。另有 3 条刻意坏 JSON 负例产生的解析错误，`SCRIPT ERROR` 为 0。整体判定 **FAIL**，不能称无错误通过。 |
| Godot HTTP `EOR_GATEWAY_E2E=1`，实时时钟，`--filter=test_ai_integration` | 连接已存在的本地 mock 网关，3/3，零断言失败。不是生产模型调用。 |
| `node --test test/`，工作目录 `gateway/` | 14/14，零失败。仅当前 mock/单 isolate 行为。 |
| `python -I tools/check_contracts.py` | Schema 及合成样例检查通过；不是完整存档或运行时权限证明。 |
| 从当前源码重新导出 Web release | Godot 导出退出码 0，生成 HTML/JS/PCK/WASM。单线程、Compatibility、无 GDExtension。 |
| 本地 Chrome `157.0.8103.78` | 浏览器自动化观察了加载、新游戏、键盘移动、暂停、JSON 下载、合法旧档导入及格式错误 v0 导入；复现暂停无法双 Esc 关闭及坏导入覆盖有效进度。不是人工长时间试玩。 |
| 补充规则反例 | 实跑复现远程便条、过期披露条件、两个计划覆盖、v1 非法位置接受、共享 Hit 被修改。NPC 反例是确定性执行器调用，**不是已在正常玩家路径中完成顾的剧情**。 |

Web release 使用已有 QA 目录内的 `web_nothreads_release.zip`，本次重新检查内层 ZIP 全成员 CRC，结果无坏条目；SHA-256：`d3ee2f08cef0cf3cf6678a6355a92a8db48ccdd35cbd2e8bfd5f0e8a0b4032a0`。复制到本轮独立 APPDATA，未全局安装模板。整包 `.cache/templates.tpz` 检查时仍为 915,304,448 字节，**未验证整包 SHA-512**。不能再把整包未下载完视为所有本地 Web 验证都不可进行。

本轮 PCK SHA-256：`404d08b8291e6895c78c507fcb97a6b57ee2fd6131f6dd00259caa7395fa6151`。导出 shell 命令最后的 `rg` 因无错误匹配返回 1，Godot 自身导出退出码为 0，两者应分开解释。

本轮静态网页用 `127.0.0.1:8062`。已有 mock 网关仅允许其他本地 Origin，因此浏览器中出现预期 CORS 拒绝并显示 AI offline；**此轮浏览器测试不构成 Web→mock 联调通过**。原有 Round 4 Chrome/Edge 保存、刷新、关闭重开等结果为此前 QA 证据，本次没有重新完整执行该矩阵。

## 3. 已复现的修复项

### R5-01 · P1 · 测试入口删除正式槽文件

位置：`game/tests/test_runner.gd:9`，`game/tests/test_mine_rules.gd:26`，`game/autoload/save_manager.gd:9–12,91`。

只关闭 autosave 没有隔离显式保存和删除。在独立 APPDATA 的默认正式槽预放有效 fixture 主档、备份，运行筛选矿坑套件：测试退出 0，两个文件均消失。两者原始 SHA-256 均为 `46926183b535b3f3ea992b0f396863d1812a85f25f4e7b40262effed88b84466`。

修复验收：任何测试、筛选、HTTP、会写盘的视觉入口，只使用独立测试数据；预置正式主档、备份及设置不被改变。不能只修一个调用脚本而保留不安全的直接入口。

### R5-02 · P1 · 格式错误的旧档在 Web release 覆盖有效进度

位置：`game/core/save_codec.gd:141,155,162`，`game/autoload/save_manager.gd:82`。

复现：先通过正常文件选择器导入 `save_forest_milestone_4f0e540.json`，确认职业 WARRIOR、证据 E_F；再导入以下文件：

```json
{"save_version":0,"trust":[]}
```

实际 Web release 导出后的职业为 UNCHOSEN，证据列表为空，有效旧进度已被新状态替换。相同输入在编辑器原生无头运行中产生两个脚本错误并返回 `{}`，没有正常的结构化失败结果。**必须同时验证原生与发布构建，不能靠 debug 的类型检查保护导入。**

另一个反例：把当前 v1 的 `player.position` 改成字符串，再通过生产 `SaveCodec.encode()` 生成有效哈希，`decode()` 仍返回成功。哈希不能替代结构验证。源码还显示导入先替换内存再保存，写盘失败时没有回滚；这一写盘失败分支本次未模拟，需修复者测试。

修复验收：迁移前类型/形状验证；合法旧档和新增默认字段仍兼容；坏档返回明确错误；失败不改内存、主档、备份。覆盖 raw 非 JSON、错误 v0 容器、错误 v1 字段、较新版本、写入失败，并用 Web release 文件选择器复验。

### R5-03 · P1 · 测试统计与退出码掩盖运行错误

位置：`game/tests/test_runner.gd:39–48`，`game/tests/test_ai_integration.gd:13`，`tools/run_tests.bat`。

`await suite.call()` 后只检查断言列表，跳过的用例仍打印 PASS；引擎回调错误也不会影响退出码。全量实际打印 65 PASS 和 748 条错误。原先“65 通过，0 SCRIPT ERROR”的说法虽然匹配部分日志，却不足以证明无运行错误。

修复验收：PASS/FAIL/SKIP 分开统计；未预期脚本/引擎错误、加载失败、超时、空筛选令执行入口非零退出；批处理正确传播失败。预期坏 JSON 负例须单独说明或正常返回解析错误，不能全局屏蔽 `ERROR`。

### R5-04 · P2 · 矿坑释放后的匿名回调捕获失效节点

位置：`game/scenes/world/world.gd:603`。

匿名回调捕获升降梯交互节点，旧矿坑场景释放后信号仍触发，出现 `Lambda capture at index 0 was freed`。当前全量复跑 748 条，预置旧档筛选运行也复现。原报告中的 `lift-callback-candidate.diff` 可参考，但没有合入当前源码，不能视为修复。

修复验收：重复进矿坑、返镇、回标题、继续、读档以及整套回归均无失效回调；同类全局信号连接也需检查生命周期。

### R5-05 · P2 · 等待期间失效的披露条件仍被执行

位置：`game/autoload/npc_director.gd:63,78,101`。

计划在步骤开始时校验，等待收信人期间没有在提交前再校验。反例：顾满足条件时开始向祈分享旧回路信息；等待时信任下降到 0，随后祈到达；此时 `can_disclose()` 为 false，祈却收到信息，计划 completed。

这是受限执行器的真实反例；顾在当前正常场景尚未完整实装，不能冒称已通过玩家路径泄露。修复验收需在实际副作用提交前按当前知识、披露、可达、接收条件检查，条件失效使该步失败并取消后续，不留下消息或记忆。

### R5-06 · P2 · 便条绕过地点与移动条件

位置：`game/autoload/npc_director.gd:113`。

仅提议在 TOWN_LIBRARY 留便条，不含 MOVE。经过约 6.67 秒执行器推进，铃仍在 TOWN_NOTICE_BOARD，图书馆便条已经出现，计划 completed。`LEAVE_NOTE` 的计时回退代替了实际到达，没有许可通信事件作依据。

修复验收：合法移动后的便条可出现；未到达且无明确许可渠道的便条不能产生；失败、存读档、重放均不产生幽灵副作用。

### R5-07 · P2 · 一个响应内两个计划隐式互相覆盖

位置：`game/core/proposal_validator.gd:54,148`，`game/core/state_ops.gd:102`。

同一响应包含去图书馆和去广场两个 `action_plan`，都针对响应前的无计划状态验证；两个事件均 committed，第一计划被第二计划覆盖，没有拒绝或取消记录。

修复验收：按当前单活动计划设计明确处理冲突，不能把两个“已接受”事件记录成只有一个可执行计划。无需因此新增通用任务队列。

### R5-08 · P2 · 敌人修改共享 Hit，使多目标伤害受命中顺序影响

位置：`game/scenes/enemies/enemy_types.gd:126,152,201`，`game/scenes/combat/hitbox.gd:47`，`game/scenes/combat/projectile.gd:48`。

重装守卫直接修改 `hit.damage *= 0.5`，哨兵暴露核心直接乘 2，岩石修改击退；普通 Hitbox 与穿透 Projectile 把同一对象交给后续目标。实跑把 23 点 Hit 依次给正面守卫和狼：守卫受 9，狼受 12，原 Hit 变为 11.5；狼单独应受 23。

修复验收：目标护甲、弱点和障碍不能改变后续目标的伤害/击退；覆盖不同目标顺序、同时近战命中与穿透弹，仍保持每目标每次命中去重。

### R5-09 · P3 · 暂停键和提示栏

位置：`game/scenes/world/world.gd:105,762`，`game/scenes/ui/hud.gd:40`。

本次 Chrome 用双 Esc 后仍可点击 Export 并下载，确认暂停没有关闭；发布截图也可见英文控制提示末尾裁切。原 Round 4 有同类桌面/浏览器证据。

修复验收：Esc 开关一次且不连跳，日志/设置/对话的关闭规则不互相抢输入；960×540 下中英文提示完整可读。

## 4. 实现与验收缺口

| 内容 | 当前源码与证据支持的状态 |
|---|---|
| C01–C05、F00–F04、M00–M04 | 已有剧情数据、交互和自动实跑；本次回归仍有上述运行错误。 |
| 双职业移动、连招/格挡、法术与技能/装备基础 | 已有实现及部分测试；保留现有结构。部分主动技能没有逐项实测，不能称全部完成。 |
| 6 主动/职业、终极、被动 | 名单和执行逻辑存在；探索中的记录投放未覆盖全套，当前终极/被动缺游戏内获取来源。 |
| 三路任二 | 规则函数存在；S 尚无真实调查路径。合成提交 E_S 的测试不是六种实际路线通过。 |
| 敌人 | 4/6 普通、1/2 精英；假人、落石、可破坏岩石不计入正式敌人数。Boss 未实现。 |
| C00、S00–S04、C20–C32、三结局 | 未实现完整可玩内容；缺阿澈救援、真实 Boss、吊坠/铃尾声和传送玩法。 |
| 地图、音画 | M 键有映射，未找到已探索地图显示/记录的实际实现；未找到音频播放系统。当前为占位画面，许可证台账明确标注占位状态。 |
| NPC AI | 有 mock 请求、Validator、多步执行及传播基础；上述反例尚未修复。`/decide`、`/summarize` 返回 501。重要记忆摘要超过 60 条会被删、事件日志只记 op 名，是否能从原始事件恢复内容还需专项验证。 |
| 生产网关 | 当前禁止非 mock provider，风险边界明确。跨 isolate 全局预算未实现；Turnstile 代码只检查 success，未校验配置 hostname/action；重复请求调用前费用去重、超时与账单结算还需生产门禁。未接生产模型、未部署。 |
| 完整首章时长、目标平台 | 没有两职业新档通关或 60 分钟实测。Firefox、隐私/第三方存储限制、魔搭 iframe/正式 Worker、性能压力未在本次验证。 |

## 5. 下一轮的工程顺序

1. **T04/T10/T06 与测试工具修复**：存档不丢、坏导入不覆盖、结果可信；修复本报告的执行器/命中载荷和现有生命周期问题。验证见 R5-01 至 R5-09。
2. **T12/T13：S00–S04**：三份公开材料形成 E_S；顾的披露与 E_S 解锁分开；祈—顾分支有合法在场/传播；铃的雨夜戏由第一类有效证据触发，不能只限于 S 线。
3. **T13/T14：C00 与 C20/C21**：新游戏可控梦境、旧档不重置；任二调查通过真实证据关联和道路进入真实塔前庭，激活节点但不能使用传送。已有 GATHER_3 不能与演出重复提交冲突。
4. **验证与后续**：六种双路线顺序、双职业、低信任/AI 关闭、旧档、Web release 坏档保护；闭环后继续钟塔 C22–C24 救援，再做三阶段 Boss 和结局。保持全章目标，不以一个轮次的范围替代最终范围。

先补 S 的理由：它补齐非线性结构，也是祈—顾的事实/披露冲突和璃安—铃关系的承接点。先直接开发 Boss 会留下无法验证的第三路线与情感主轴；先大规模替换美术则不能解决当前进度安全和主线缺口。

## 6. 可复现材料

目录：`build/claude_review_20261114/`（git-ignored）。主要文件：

- `godot-import.log`、`godot-tests.log`、`godot-live-http.log`。
- `check_save_isolation.py`、`save-isolation-result.json`、`save-isolation.log`。
- `probe_npc.gd`、`probe-npc-final.log`、`probe_save_v0.gd`、`probe-save-v0.log`。
- `web-export.log`、`web/index.html`、`browser-review.cjs`、`browser-review-final.log`、`browser-events.json`。
- `chrome-before-malformed-import.json`、`chrome-after-malformed-import.json`、`chrome-malformed-v0-import.png`、`chrome-escape-twice.png`。

反例脚本退出 0 表示缺陷如期复现，不表示产品验收通过。首轮浏览器脚本期待 release 控制台打印原生类型错误，因此断言失败，保留在 `browser-review.log`；随后通过合法旧档与导出状态差异直接验证，得到上述更严重的覆盖行为，没有把首轮失败删掉或当作通过。

原生反例复跑需先设置唯一的项目内 APPDATA，再运行：

```powershell
$env:APPDATA = Join-Path (Get-Location).Path ("build\review-retest-" + [guid]::NewGuid())
New-Item -ItemType Directory -Force -Path $env:APPDATA | Out-Null
$qaGodot = Resolve-Path 'Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe'
& $qaGodot --headless --path game --script 'D:/Echoes of Rain/build/claude_review_20261114/probe_npc.gd'
& $qaGodot --headless --path game --script 'D:/Echoes of Rain/build/claude_review_20261114/probe_save_v0.gd'
```

浏览器脚本会创建独立 profile，要求本项目已导出的 `web/` 在 `127.0.0.1:8062` 提供静态 HTTP；仅用于检查未修复基线。修复后应按正确期望编写正式回归，而不是要求这些缺陷继续存在。
