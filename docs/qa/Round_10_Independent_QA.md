# Round 10 Independent QA — 2026-11-17

## 审查结论

基线为现有 `main` 的 `60bd6ca590e168cb154e04eed7c289a451076ca8`。本轮实现有实质进步：C32 中断恢复、剧情接管时重验旧计划、剧情步行到场门禁、NPC 请求上下文过滤，以及离线可达的自然 P / I_ACCEPT 同行路线，都有代码和独立运行证据。新增回归中的生产存档捕获也比单纯设置结果 flag 更有价值。

**建议下一轮先修 R11-01 至 R11-05，完成 NPC 运行与尾声恢复的稳定性验收，再推进剩余敌人和技能验收。** 主套件通过不代表所有流程通过：本次独立边界测试发现 C30 可被合法 NPC 行动锁住、普通行动的到场判断仍不可靠、跨区 NPC 不移动/不生成实体、同行交互误选和 S04 Esc 失效。

这是代码审查、原生自动化和本机浏览器键盘自动化，**没有人工试玩或人工计时**。未修改 `game/**`、`web/**`、`gateway/**`、`contracts/**` 或生产测试；未建分支、提交、推送、发布或调用付费模型。

## 基线、构建与保护

- 审查差异：`ebd22c3..60bd6ca`，27 个文件，3981 行新增、190 行删除；其中 1877 行是旧尾声存档 fixture。重点阅读了 world、NPC director/validator、知识过滤、对话输入、剧情数据、相关测试和浏览器驱动。
- 提交：`1c2bf67` 修复与知识过滤；`af0cbad` S04/关系/闭环测试；`3fa7801` 观察台词 ID 和驱动；`b99a5b8` 浏览器驱动；`60bd6ca` 进度记录。
- 独立 Godot 导入、Web 导出均 exit 0。引擎：`4.7.2.stable.official.ed1daf0bf`。
- 独立构建：`D:\Echoes of Rain\build\codex_r10_review_20261117\web\index.html`。
- PCK SHA256：`df3ba2511b25bfc1e246f3dd026b8952cd47c4dbbf8aa5cb4145e3dac2267a87`。
- WASM SHA256：`fc74679e3b97f76878947fcd4fbe1268cbfa6188182a2e33bbc3f5dc9bfa57d0`。两者均与 Claude 的 Round 10 BUILD_INFO 对应产物一致。
- 浏览器：Chrome `157.0.8103.78`；Edge `157.0.4341.60`，独立 profile，headless，真实键盘事件，读取现有 opt-in 只读 `?qa_observe=1`。没有写入式观察 hook。
- 写盘的 Godot 测试使用项目内隔离 APPDATA / TestSandbox；浏览器 profiles 留在证据目录。
- 原有 13 个受保护文档和默认 Godot 玩家目录中原先记录的 12 个文件，哈希均未改变。默认主存档存在；备份是否存在也按初始状态保护。隔离自检另用主档、备份和 settings 三个哨兵覆盖全部入口。
- 用户账本 SHA256 保持 `EB4D164DF37C33C525C627125FD904F610D8527F8E0C56380FFB721F92A60FB2`。

完整初始状态、构建和结束核对位于 `D:\Echoes of Rain\build\codex_r10_review_20261117\REVIEW_INFO.json`、`BUILD_INFO.json` 和 `review-summary.json`。

## 独立运行结果

| 检查 | 独立结果 | 证据 |
|---|---|---|
| 全原生套件 | 183 run / 180 pass / 0 fail / 3 skip，0 failure messages；未见 engine/script error | `D:\Echoes of Rain\build\isolation-check-b33bd86d\full.log` |
| 网络三项，真实时间 | 3/3，本机 mock gateway | 同目录 `http_filter.log` |
| 隔离入口 | full、filtered、HTTP、visual_mine 全部 exit 0；三个哨兵逐字节不变 | 同目录 `result.json` |
| Gateway | 14/14 | QA 目录 `logs\gateway.log` |
| 契约 | schemas、fixtures、自然路线存档、真实 mock 请求/响应及祈离镇探针存档均通过 | `logs\contracts.log`、`logs\contracts-qi-away.log` |
| 汇总存档检查 | 112 份实际导出/探针存档均通过 schema，applied_event_ids 无重复；不代替剧情恢复验证 | `review-summary.json` 的 exported_save_checks |
| 键盘/驱动/runner 自检 | 5/5、6/6、4/4 | `logs\keyboard.log`、`keyboard-selfcheck.log`、`runner-selfcheck.log` |
| 浏览器主套件 | Chrome 52/52；Edge 52/52 | `browser-main\{chrome,edge}\results.json` |
| S04 逐键输入复测 | **各 49 项，48 pass / 1 fail**；失败为 Esc 没有返回选择 | `browser-s04-real-keys\{chrome,edge}\results.json` |
| 最终 NPC/交互浏览器探针 | **各 12 项，9 pass / 3 fail**；两项 C30 恢复、一次同行抢柱交互 | `browser-context-final\{chrome,edge}\results.json` |
| 自然关系浏览器步骤 | Chrome P：41 个带该流程标签的断言全部通过；Edge I_ACCEPT：39 个全部通过，均达到 55 | `browser-boundaries\{chrome,edge}\results.json` 中对应标签；这不是整个组合脚本全绿 |
| 上轮真实 C32 中断档 | 两浏览器各 4/4；自动续播，PROMISE 和 FREE 各一次 | 同目录 `old-c32-*` 存档/图片及 results |
| 独立原生边界探针 | R11-01、R11-02、R11-04、R11-05 均复现；harness 前置断言无失败，未见 engine/script error | `npc-boundaries-final.json`、`s04-escape-native.json`、`cross-area-move.json` |

证据表中的 QA 目录统一指 `D:\Echoes of Rain\build\codex_r10_review_20261117`。

### 失败记录与测试工具问题

原始组合浏览器探针是 Chrome **99/105**、Edge **96/103**，exit 1，完整保留，没有改写为绿灯。

- 两者各四项 S04 失败来自最初用了 `keyboard.insert_text()`：它没有把字符传给 Godot 的 LineEdit，空输入转入了四项 fallback。改为 `keyboard.type(..., delay=20)` 后，确认、拒绝匹配、无匹配的实际分支/信任/幂等测试通过；截图证明字符确实进入输入框。
- 两者各一项真实 S04 Esc 失败，在逐键复测和独立原生按键中继续复现。
- 初版 Chrome 一项、Edge 两项导出超时：驱动未完成 QI_TALK 的 Leave 选择，且按 E 后可能立即读到旧的 idle snapshot。修正导航与等待后重跑对应上下文；最终两个浏览器的 C30 断言仍失败，属于下述 R11-01。
- 中间上下文重跑 Chrome **6/8**、Edge **7/8** 也保留在 `browser-context-fixed\`。最终重跑为 **9/12**，失败已具体归属于游戏行为。
- 原始驱动源码留在 `browser_boundaries_initial.py`、中间版本留在 `browser_boundaries_context_r2.py`；最终驱动为 `browser_boundaries.py`。
- 汇总工具初版用错版本字段，选中 0 份存档，该初稿不作为验证证据。改为 save_version 并加非空断言后，实际核验 112 份；初稿汇总文件及日志也保留。

独立自然 P / I_ACCEPT 步骤通过、正常老档恢复通过，不能抵销整个组合脚本的失败。Claude 自己留存的旧失败证据和前轮 Codex 证据也没有被覆盖。

## 可复现缺陷

### R11-01 — P1：祈通过合法计划离镇后，C30 和首章完成被锁住

**源码：** [C30 门禁](<D:/Echoes of Rain/game/scenes/world/world.gd:2361>)要求祈逻辑地点等于 `TOWN_LIBRARY`；[铃去镇口](<D:/Echoes of Rain/game/scenes/world/world.gd:2326>)又要求 `C30_DONE`。前者没有祈缺席时的确定性恢复途径。

**复现：**

1. 用明确标记的已结局规则前置，使 RESOLUTION、重逢和吊坠条件成立，AI 关闭。
2. 对祈提交 `EV_QI_RECORD` 的 MOVE 到 `ARCHIVE_READING_ROOM`，正式 Validator 接受，NpcDirector 在离屏八秒内完成；没有直接改她的目标地点来伪造计划成功。
3. 回镇使用图书馆门；再进入档案室，找到真实祈实体，先完成她的结局反应、再交互。两处均只进入普通对话，`C30_DONE` 仍未出现；铃留在图书馆，PROMISE / FREE 不能完成。

**结果：** 原生复现，Chrome/Edge 各两项恢复断言失败。同前置下让祈留在图书馆的原生控制流程可以完成 C30。桌面留记录替代已经触发 `LING_RECORDS_ON_DESK`，但它只解除铃的交接职责，不能解除 C30 的地点硬门禁。

**修复要求：** 让祈处于每个合法地点、移动中、离屏或恢复旧计划时，尾声仍有可见、离线、确定性的完成路径；可让她真实返回或采用符合剧本的公共记录途径，不能虚构她在场/知悉，也不能靠随机模型回答把她叫回来。

**证据：** `npc-boundaries-final.json` 的 `c30_away_*` 和控制字段；可导入的 `qi-away-before-c30.json`（schema 已通过）；两个最终浏览器目录的 `c30-away-*`。

### R11-02 — P2：普通 MOVE 不参与真实到场门禁，交接和转告可虚构同场

**源码：** [交接判断](<D:/Echoes of Rain/game/scenes/world/world.gd:2313>)只检查剧情 `EN_ROUTE`；[NpcDirector._co_located](<D:/Echoes of Rain/game/autoload/npc_director.gd:141>)比较逻辑地点和同一标志。普通 AI MOVE 在到达前仍保留旧地点，且没有该标志。

**复现 A：** 铃按真实物理从广场走向图书馆。在她到达前，为祈提交合法的图书馆→广场 MOVE。交接提交时，祈还在走，已离开她的图书馆 anchor **110.83 px**，却获得 `C31:HANDOVER` 的“铃亲手给我记录”记忆。

**复现 B：** 正常可自由行动的尾声规则前置中，铃由合法 MOVE 离开图书馆；四秒后由祈提交合法 SHARE_CLAIM。两实体已相隔 **207.49 px**，铃还在走，两者逻辑地点仍是图书馆，SHARE 的 `:s0` 仍提交。

两次计划均经正式 Validator 和 director，无模型调用；不是把传闻升级成事实的问题，而是没有实际接触却提交了接触/交接。这些伪记忆还会成为新 KnowledgeFilter 的“来源”。

**修复要求：** 剧情移动、普通计划移动及保存后恢复应共同提供可信的位置/移动状态；同场门禁在提交前检查两人。区分移动的拥有者，不能简单给普通 MOVE 加现有 EN_ROUTE 后让它被自己的 `story_hold()` 取消；取消旧计划也不能覆盖新剧情行程。

**证据：** `npc-boundaries-final.json` 的 `handover_*`、`b2_*`；`handover-false-witness.json`；`probe_npc_boundaries.gd`。

### R11-03 — P2：同行铃抢占柱旁 E 键，先播放结局反应

**源码：** [最近目标选择](<D:/Echoes of Rain/game/scenes/player/player.gd:291>)没有同行 NPC 与地图设施的交互仲裁；[同行跟随](<D:/Echoes of Rain/game/scenes/world/world.gd:2523>)允许她自然停在玩家近旁。

**复现：** 导入 Claude 实际浏览器自然 P 完成存档，信任 55、没有 RULE_SETUP。按 A 接近镇口传送柱，释放，再按一次 E。Chrome 实测玩家 x=223.94、铃 x=235.83；Edge 玩家 x=227.44、铃 x=227.67；柱 x=208，仍在正常使用范围。两者都先打开铃的 `E01-05`，没有打开 TRAVEL-X-ASK。

这是实际键盘流程，未直接放置实体。其他靠近方法可以正常使用柱；问题是自然同行位置导致需要挪位或先处理另一段对话。最终浏览器探针各一项失败，与 Claude 报告的 UX 线索相符。

**修复要求：** 在地图设施与同行铃同时可交互时提供稳定、明确的选择（例如设施优先），保留主动和铃谈话的入口，HUD 与实际目标一致。回归门、机关、传送柱、安全技能点；不能在测试里自动先回答铃再把传送记成首按成功。

**证据：** `browser-context-final\{chrome,edge}\companion-pillar-208.json/.png`；同目录 results。

### R11-04 — P2：S04 输入框焦点下 Esc 不能返回四项选择

**源码：** [DialogueBox._unhandled_input](<D:/Echoes of Rain/game/scenes/ui/dialogue_box.gd:89>)期待在 unhandled 阶段收到 Esc；[实际 LineEdit 输入](<D:/Echoes of Rain/game/scenes/ui/dialogue_box.gd:235>)获得焦点后，Esc 没有到达取消逻辑。

**复现：** S04→留下→第 5 项自己的话→空输入框按一次 Esc。两浏览器等待 15 秒后仍 `mode=input`。独立原生按键探针在输入框稳定一秒后发送 KEY_ESCAPE，第一次和第二次后均 `awaiting_text=true`、`edit_has_focus=true`；没有夜晚提交。

当前 placeholder 明写“Esc: back to the choices”，实际行为不符。空 Enter 能走回 fallback，故本问题是取消键失效。[现有测试](<D:/Echoes of Rain/game/tests/test_round10_relationship.gd:80>)把空答案当作 Esc，bot 直接发文本完成信号，未覆盖这个 GUI 按键。

**修复要求：** 在真正获焦的输入控件上处理取消，单次 Esc 即回四项选择，不提交回应/信任/记忆，不打开暂停；同时回归输入为空、输入非空、Enter、连续选择与恢复焦点。

**证据：** `s04-escape-native.json`、`probe_s04_escape.gd`；`browser-s04-real-keys\{chrome,edge}\s04-escape-before-commit.json` 和 `s04-escape-confirmation.png`，各 49 项中的唯一失败。

### R11-05 — P2：可见 NPC 的跨区 MOVE 挂起；离屏提交后没有当前区实体

**源码：** [world 的移动请求](<D:/Echoes of Rain/game/scenes/world/world.gd:1461>)只处理当前区包含目标地点的情形；[director 的 MOVE 完成](<D:/Echoes of Rain/game/autoload/npc_director.gd:95>)只等 arrived 或 NPC 不在 present_npcs 后的离屏计时；[同步实体](<D:/Echoes of Rain/game/scenes/world/world.gd:1469>)只遍历已有实体。

**复现：** 祈真实在镇图书馆，玩家也在镇内。提交合法 `EV_QI_RECORD` MOVE→档案室。等 30 秒游戏时间，祈仍 x=1736、没有走，计划还是 planned，`:s0` 未提交。玩家换到档案室、再等八秒，该步骤完成，祈的逻辑地点变成档案室；然而玩家正在该区，`area.npcs` 和 director 的 present_npcs 都没有祈。

**修复要求：** 合法跨区动作应独立于玩家先换区而有有限、真实的进展/结束；目的区当前可见时同步生成/入场实体。覆盖离镇、进入正在游玩的区域、跨区途中保存/恢复、取消和失败；不能把“planned 没终止”当成功，或删合法目标来绕过测试。

**证据：** `cross-area-move.json`、`probe_cross_area_move.gd`。这是一份标记明确的规则探针；没有声称真实模型自然选择了这条计划。

## 对 Claude 状态记录的修正与未验收范围

- [Round 10 进度记录](<D:/Echoes of Rain/docs/progress/Round_10_Progress.md:161>)称六个原生二路线均无注入信任，但[低信任入口](<D:/Echoes of Rain/game/tests/test_playthrough.gd:20>)直接把所有 NPC trust_hidden 设为 0。应标为人工低信任规则前置；它仍有无软锁价值。**没有 FIXTURE 事件不能证明没有直接状态注入。** 其余自然正向路线及独立 P / I_ACCEPT 的 43→55 成长有证据，不受此分类修正影响。
- 知识请求过滤修复了上轮真实存档中祈看到 PENDANT/PROMISE 的缺口；真实模型仍 NOT TESTED。过滤依赖可信记忆来源，R11-02 必须在状态提交层修复。
- S04 确认、拒绝匹配、无匹配的本地分类和固定分支已通过逐键浏览器检查；AI 理解自由文本依然 NOT IMPLEMENTED，保留 local match 标签。中文输入法没有被本轮英文逐键用例覆盖。
- 两浏览器主套件各有 128 次 bindBuffer 与 128 次 bufferSubData WebGL 警告，另一次 cap notice；本轮没有建立根因或性能影响，不能称无害。没有测 FPS、内存或载入性能。
- 工厂仍只有四种普通敌人、一种精英和 Warden；训练靶和可破坏石块不能算补齐敌人。尚缺苔壳虫、荆棘藤怪及森域盘根者。
- 技能数据存在每职业六主动、终极和两被动；逐技能获取与效果、正式美术/音频、完整品质和平衡验收仍未关闭。
- gateway 非 mock provider 返回 503；Limits 的预算是单 isolate 内存状态。真实 provider 适配、跨实例原子费用门禁 T05、真实 AI NPC 选择和生产部署仍未完成/未验证。
- 本轮没有重试此前被阻止的窗口失焦操作。真实失焦、浏览器失败写盘恢复、ModelScope、人工约 60 分钟新档主线、人工可读性/难度均 **NOT TESTED**。
- 本轮浏览器主套件覆盖 Boss 入口、败北、重试和已胜利存档旅行；未重新运行完整浏览器 C23 双跳和双职业击败 Boss 的挑战套件。原生完整六路线仍实际打败 Boss。本轮新增浏览器实跑重点是 S04、NPC/尾声边界与自然 P/I。
- 新 -X- 台词、+6 信任增量、55/70 条件、来源表和步行读档从起点恢复仍是实现提案，未被这份 QA 变成用户最终定稿。

T10/T11/T15/T16/T20 与正式 Demo 完整验收均不能据此关闭。

## 可复现命令与交付

以下都从 `D:\Echoes of Rain` 执行；写盘的 Godot 命令先设置唯一项目内 APPDATA。模板从原有项目内隔离目录复制，没有全局安装。

```powershell
$env:APPDATA='D:\Echoes of Rain\build\codex_r10_review_20261117\appdata'
& '.\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' --headless --editor --import --path game
& '.\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' --headless --path game --export-release Web 'D:\Echoes of Rain\build\codex_r10_review_20261117\web\index.html'
python -I tools/check_test_isolation.py
# gateway 目录内执行：node --test test/
python -I tools/check_keyboard_choices.py
python -I tools/check_keyboard_choices.py --self-check
python -I tools/check_runner_selfcheck.py
python -I tools/check_contracts.py --save 'build/r10-evidence/web-fixture-natural/route_natural.json' --gateway http://127.0.0.1:8787
python -I tools/web_browser_check.py --build 'build/codex_r10_review_20261117/web' --out 'build/codex_r10_review_20261117/browser-main' --fixtures 'build/r9-evidence/web-fixture-2a08635' --browser chrome
# 同命令换 --browser edge，输出到各自新的 browser 子目录。
```

三个原生探针用同一 Godot CLI：`--headless --fixed-fps 60 --path game --script <absolute script path>`，各用独立 APPDATA。浏览器独立驱动：

```powershell
python -I build/codex_r10_review_20261117/browser_boundaries.py --browser chrome --natural
python -I build/codex_r10_review_20261117/browser_boundaries.py --browser chrome --only-s04
python -I build/codex_r10_review_20261117/browser_boundaries.py --browser chrome --only-context
# Edge 使用相同三个范围。已有结果目录禁止复用；重跑应选新目录/复制驱动调整输出。
```

以上首个组合命令运行时使用的是驱动修改前版本，原样副本为 `browser_boundaries_initial.py`；后两项对应修正范围。最终脚本的输出目录检查 `exist_ok=False`，会拒绝覆盖已有证据。

本次新建文档仅：

1. [本报告](<D:/Echoes of Rain/docs/qa/Round_10_Independent_QA.md>)。
2. [Round 11 Claude 提示词](<D:/Echoes of Rain/docs/prompts/Claude_Code_Next_Prompt_Round_11.md>)。

新 QA 脚本、隔离存档、浏览器 profile、日志、截图、独立 Web 构建和核对文件都在 ignored 的 `D:\Echoes of Rain\build\codex_r10_review_20261117\`；键盘/selfcheck/隔离工具另外输出其自身项目内目录，路径在对应日志中。
