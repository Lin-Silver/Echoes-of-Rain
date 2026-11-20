# Round 9 Independent QA — 2026-11-15

结论：**C28–C32 的正常剧情主干已存在，但章节恢复与 NPC 行动边界仍有已复现缺陷，当前不能视为完成或发布验收通过。** 优先修 R10-01–R10-03；随后补 S04、自然关系增长与 NPC 记忆/行动闭环，再处理剩余玩法、美术音频及实际性能/时长验收。

一句话评价：本轮修复有针对性，尾声主干已贯通，但中断恢复和 NPC 的真实到场、执行约束还不够可靠。

English: Focused fixes and the epilogue backbone are in place, but interruption recovery and NPC arrival and execution boundaries remain unreliable.

基线：现有 `main`，HEAD `ebd22c3`，相对 `60ed046` 检查 31 个改动文件；本轮实现提交为 `250c6c7`、`2a08635`、`c98ec37`，后续 `376b86e` 修浏览器测试脚本，`8cd2fb9`/`ebd22c3` 为记录/测试 UID。Codex 没有改生产源码、测试源码、接口、账本或旧 QA 文档，也没有建分支、提交、推送或发布。新增本报告、Round 10 提示词及项目内隔离 QA 产物。

审查验收顺序：核对提交与设计 → 复验 R9 修复 → 运行构建和原生/浏览器套件 → 补查中断存档及已有 NPC 计划 → 记录准确范围、证据与下一轮工作。以下“通过”区分正常路径、规则前置、负向故障注入和实际浏览器输入。

证据根目录：`build/codex_r9_review_20261115/`。

## R10-01 · P2 · C32 自动存档后中断，读档无法再完成章节标记

位置：`game/scenes/world/world.gd:2228–2236`（PROMISE 提交后才播放 C32、提交 FREE）；`:2160–2162`（PROMISE 已完成后不再进入 C31）；`:1964–1971`（加载入口没有恢复 C32）。

`C31:PROMISE` 先提交 `PROMISE_9` 并请求自动存档，再等待同行说明/C32 的玩家确认，最后才提交 `FREE_EXPLORE_10`。玩家在 C32 台词上停留超过两秒，自动存档就能写入合法的 `PROMISE_9=true`、`FREE_EXPLORE_10=false` 状态。读档后原来的协程消失；C31 因 PROMISE 已完成而被拦截，加载入口也不会续播 C32。

独立原生探针采用**明确标记的尾声规则前置**，随后通过真实 C31/C32 和生产自动存档，在 `C32-01` 停留 3.3 秒、读取真实磁盘文件，再导入该原样文件、加载和重访镇口：

- 正常不中断时 FREE 为 true。
- 中断存档 PROMISE 为 true、FREE 为 false，文件通过 contracts。
- 读档、镇口重访后 FREE 仍为 false，`C32:FREE` 事件数为 0。

玩家仍可移动和探索；问题是最终演出/章节完成状态不能续办，**不是角色完全不能操作的永久软锁**。建议持久化并恢复待完成 C32，不重复关系选择、同行加入或奖励。覆盖 P、R、I_ACCEPT、I_DECLINE、N，以及同行说明和 C32 各台词之间的中断。

真实 Chrome 补核也复现：输入本次路线输出的 `browser-boss/chrome/save-87-solo-promise.json`（虽然文件名含 promise，内容尚未提交 PROMISE；trust=43、无 RULE_SETUP 事件），原样导入后用键盘完成 C30/C31，停在 `C32-01`，等待生产自动存档 3.4 秒再刷新、Continue。读档和重访镇口后仍是 PROMISE=true、FREE=false、C32 事件数 0。另将同一原样输入重新导入、不中断完成，得到 `PROMISE_PATH_R=true`、FREE=true，排除了独行分支本身不可完成的解释。全程没有编辑存档、改信任或向游戏状态注入值。此补核使用 8065，AI 网关在该来源不可用，画面如实显示 offline。

证据：`probe_c32_reload.gd`、`c32-reload.log`、`c32-reload-result.json`、`c32-interrupted-save.json`、`contracts-c32.log`；浏览器为 `probe_browser_c32.py`、`browser-c32-retry.log`、`browser-c32-retry/result.json`、其中三张真实截图和三份导出存档。

## R10-02 · P2 · 结局前已经获准的计划可在返乡期间改派阿澈

位置：`game/core/proposal_validator.gd:166–172`（只拦新计划）；`:212–263`（执行时共用检查缺少返乡/同行限制）；`game/autoload/npc_director.gd:78–115`（已有计划继续执行）。

本轮新增的返乡和同行保护放在 `validate_plan()`，能拒绝新的计划，却没有约束结局前已经接受、或存档中已有的 `planned/in_progress` 计划。NpcDirector 执行时调用 `check_step_target()`；那里不检查返乡或同行状态。

独立探针从本次真实路线生成的 Boss 胜利存档开始，在**决议尚未完成时**验证合法 `EV_CHE_REUNION` / MOVE_TO_KNOWN_LOCATION → TOWN_LIBRARY，验证理由为空并成功提交。这是规则许可的计划前置，不是绕过 Validator 强塞非法计划。随后实际操作 ISOLATE，回到核心，再等待七秒：

- 决议完成后，阿澈尚未回镇，位置为 TOWER_WATCH_ROOM。
- 同一时点新计划被正确拒绝为 `on_the_way_home`。
- 原来已获准的计划仍执行并完成，`...:s0` 已提交，阿澈位置变成 TOWN_LIBRARY；`CHE_ARRIVED_TOWN` 仍为 false。

这直接违背“AI 计划不能改派返乡中的阿澈”。还应对铃已接受同行前的旧计划补同类测试，不能仅验证新提议会被拒绝。修复须覆盖开始、持续执行、临近提交和读档恢复，并给受阻计划明确的取消/暂停语义，保留其他 NPC 的合法自主行动。

证据：`probe_existing_che_plan.gd`、`existing-che-plan.log`、`existing-che-plan-result.json`。第一次自写探针用 `:=` 推断动态加载 Node，产生 harness parse error；修正为明确 Node 类型后 exit 0，原日志保留为 `existing-che-plan-harness-first.log`，不计为产品错误。

## R10-03 · P2 · 重逢按目标位置触发，角色实体尚未到场也开始并记录重逢

位置：`game/scenes/world/world.gd:1998–2009`（先提交目标位置）；`:2043–2045`（仅按状态位置判定重逢）；`:2055–2068`（未等待两人实体到场便播放）；`:2072–2088`（重逢记忆/值守交接）。

地点字段被当作已经到达的位置，而可见 NPC 仍在沿地图走向该地点。`_reunion_due()` 只比较两人的 `location_id == TOWN_SQUARE`。演出检查的 `npc_here()` 也只涉及阿澈与玩家距离；阿澈未到时移动的是璃安，仍未等待阿澈、铃在广场真正会合。

独立规则前置后走生产返乡步骤，在原生 `C28-01` 和 `C28-07` 捕获实际实体位置：

- 璃安 x=1318；C28-01 阿澈 x≈3390.67，铃 x≈1807.33，两人均仍在 walking。
- 两人的状态位置都已是 TOWN_SQUARE，但 `npc_here()` 对两人均为 false。
- C28-07 阿澈仍 x≈3349.83、铃 x≈1799.17；快速正常确认可把整段重逢结束，角色还在赶路。

探针没有注入实体位置，采用与现有返乡测试相同的路线步骤；它补看了原测试没有断言的“身体是否到场”。建议把旅行目标与实际到达分开，至少等两人真实到达、有效同场后才能播放或后台提交重逢。离屏情况下也应由合法行程完成信号推进，不依赖玩家慢慢读台词替 NPC 等待。顺带检查交记录和值守交接是否也仅凭目标位置提前宣称完成。

证据：`probe_reunion_presence.gd`、`reunion-presence.log`、`reunion-presence-result.json`，exit 0、无 SCRIPT ERROR。

## 已确认修复与实现范围

- R9-01：新的最后一步不再单独保存为“全部已做但未结算”；最后确认中断可重新执行，旧的两份 stuck save 可经控制台/机关继续。独立原生全套覆盖四个最后操作、旧档恢复和幂等；浏览器另核。
- R9-02：新 wrapper 确认退出码、成功标记和 engine/script errors；独立真实五次 5/5，六个负向/正常 wrapper 自检 6/6。
- R9-03：保存最终结果时清队列并 hold 自动存档，重试/放弃后 release；原生延迟重试、立即/延迟标题、Boss 共用边界均通过。浏览器失败写入仍没有实测。
- C28 返乡步骤、出席/跳过、后台重逢；C29 两种吊坠选择；C30 条件记录；C31 五种关系结果；同行和 C32 的正常分支已存在。固定剧情、未公开声音身份、没有角色配音/TTS、未开放第二章均有源码支持。
- 新场景的精确信任阈值、按场景切换推进的休息/行程、`-X-` 台词和占位表现仍是开发方案，不等于人工叙事/可读性/难度验收。R10-03 说明“存在行程字段”也不等于真实会合。

## 项目尚未闭环的内容

**自然同行：** P/I 的规则逻辑可在 labelled trust=80 fixture 中运行，不能据此声称自然路线已能体验。当前铃初始 trust=40；生产固定剧情里能增加铃信任的只有一次 S04 +3（各态度选择共用唯一事件），普通离线对话不增加信任。正常新档、AI 关闭时当前可达到的固定剧情上限为 43，低于接受门槛 55+library night 或 70，也低于主动提议 70。六种路线结果及 Claude 自述与此一致。需通过真实已实现关系事件/职责完成取得高关系，或合理调整尚未确认的阈值；不能靠改档、刷重复对话或付费模型填补可玩分支，也不能强制同行或惩罚拒绝。

**内容与验收：** 实际敌人工厂/地图目前有 4 普通敌人、1 精英、1 Boss；训练假人和可破坏石头不计普通敌人。配置有两职业各 6 active + 1 ultimate + 2 passive、3 主动槽、library 装配条件，但全部技能记录获取/实战效果并未在本次新增范围内逐项验收。S04 自由文本/铃离镇、N01–N06 和 NPC 记忆/行动闭环仍在 backlog。美术为占位图；音频、人工约六十分钟主线、实际性能、ModelScope 和真实模型均未作为已通过项目处理。

**已确认的上下文接口缺口，非实测 AI 泄密：** `AiClient.build_request()` 把全部 milestones 放入每个 NPC 的 `world_event_ids`，再补全局 flags 到 48 项。用本次真实浏览器正常结尾存档，实际调用生产请求构造器，为祈构造“你好”请求：祈没有 C29/PROMISE 记忆，known_claim_ids 只有 `CLAIM_CHE_MISSING`，但请求仍含 `PENDANT_8` 和 `PROMISE_9`。这两个玩家私有场景没有按接收 NPC 的见证/披露范围过滤。当前网关仅支持 mock，mock 不读取 world_event_ids，因此没有证据声称真实模型已经说出秘密；接真实模型前必须过滤所有上下文字段，不只过滤 known_claim_ids。证据：`probe_ai_context.gd`、`ai-context.log`、`ai-context-result.json`，exit 0，纯构造、0 HTTP/模型调用。它不是本轮修改的 AiClient 行，但本轮新增私有里程碑让这个既有接口缺口具体暴露出来。

**总体状态：** 故事主干可走到尾声，距离“全部确认设计已实现、可公开提交的大型第一章 Demo”仍有上述内容和门禁；不能因 `FREE_EXPLORE_10` 存在就关闭 T15/T16/T20。

网关目前只接受 mock，非 mock 配置返回 503，真实 Provider 适配 **NOT IMPLEMENTED**；`gateway/src/limits.js` 明确是单个 Worker isolate 内的本地预算实现，生产全局预算仍依赖 T05 的 Durable Object 原子预留。14/14 是当前本地测试结果，不能替代真实收费模型、跨实例限额或公开部署验收。

## 独立运行记录

Godot `4.7.2.stable.official.ed1daf0bf`；APPDATA、浏览器 profile 和产物全部在 QA 目录。使用既有 8787 mock gateway，未重启服务或调用付费模型，玩家正式存档未作为测试输入。

| 检查 | 结果 | 证据（相对 QA 根） |
|---|---|---|
| Godot import | exit 0 | `godot-import.log` |
| Web release export | exit 0，PCK/WASM 与 Claude final 构建相同 | `web-export.log`、`BUILD_INFO.json` |
| 原生全套 | 153 run / 150 passed / 0 failed / 3 skipped，exit 0 | `godot-full.log` |
| 实时 HTTP mock | 3/3，exit 0 | `godot-http.log` |
| Gateway | 14/14，exit 0 | `gateway.log` |
| 键盘及 wrapper 自检 | 5/5、6/6，exit 0 | `keyboard-choices.log`、`keyboard-selfcheck.log` |
| Runner selfcheck | 4/4；被测错误 runner exit 1 | `runner-selfcheck.log` |
| 独立真实路线 fixture | 战士 F+S、法师 F+S、战士 F+S+M，均 exit 0 | `fixtures-*/make-fixture.log` |
| 同行规则 fixture | 从真实路线结局加 labelled trust/night 前置，不是自然关系增长 | `fixtures-warrior/make-fixture-companion.log`、`fixtures-warrior/route_companion.json` |
| Chrome main | 52/52，exit 0 | `browser-main-complete-chrome.log` |
| Chrome full tower/Boss/endings/epilogue | 45 run / 43 passed / 2 failed，exit 1；独行 C28/C31 两项未通过，不称全绿 | `browser-boss-chrome.log`、`browser-boss/chrome/results.json` |
| Edge main | 52/52，exit 0 | `browser-main-complete-edge.log` |
| Edge full tower/Boss/endings/epilogue | 41 run / 39 passed / 2 failed，exit 1；同行 C28/C31 两项未通过，另四项跟随断言未执行 | `browser-boss-edge.log`、`browser-boss/edge/results.json` |
| C32 中断存档 + contracts/live mock schema | PASS，格式合法而恢复仍有 R10-01 | `contracts-c32.log` |
| 独立 Chrome C32 中断 + 正常对照 | 探针 exit 0；中断后复现 R10-01，正常对照 R 路径完成；两种结果分开记录 | `browser-c32-retry/result.json`、`browser-c32-retry.log` |
| 独立 Edge 同行正常对照 | exit 0；原样 trust=80 labelled 规则档，C30→P→C32、换区、刷新、传送后跟随均通过；不计自然取得同行 | `browser-edge-companion-control/result.json`、`browser-edge-companion-control.log` |
| 所有本次实际浏览器导出存档 | 107 份，schema 和 event ID 唯一性检查全部通过；不代表所有剧情状态恢复正确 | `browser-save-summary.json`、`check_browser_saves.py` |

六条两路 playthrough 测试从新的 town 状态开始，没有逐条执行 C00；C00 在其他原生/浏览器检查单独覆盖，不能把六条都称为逐一从标题走完整前奏的人工通关。所有战斗时长均为脚本反应时间。Chrome 的两职业 Boss 都零败：战士 57 秒、法师 319 秒；两者实际导出文件均为 coins 133→333、echo shards 6→9，刷新后数值不再增加，胜利事件只有一次。

Edge 两职业 Boss 也零败：战士 56 秒、法师 136 秒；奖励与刷新幂等同样是 coins 133→333→333、echo shards 6→9→9、一次胜利事件。差异是机器输入及运行时表现，不是人类难度、平均时长或性能验收结论。

第一次 Web 导出缺少隔离目录中的模板，日志保留 `web-export-first.log`；复制此前核验过的项目内 release 模板到本次隔离目录后导出成功，未修改 export preset 或全局环境。第一次 main 浏览器尝试只跑了 26 项，其中 1 项失败：本次生成 fixture 时用了错误坏档文件名，且 generator 的 companion 分支提前 return，未产生 travel fixture。这是 Codex 测试准备错误；补齐独立真实路线 fixture 后完整重跑，第一份结果保留 `browser-main/chrome/`，不计产品缺陷，也不冒充完整 52 项通过。

**浏览器套件限制：** 独立 Chrome 完整扩展套件的两项失败分别是独行 C28 已出席、独行 C31/C32 已完成。第一份 `save-85-solo-reunion.json` 实际在 forest 且未提交重逢，后面的 `save-87-solo-promise.json` 才有重逢，却没有 C30/PROMISE/FREE。脚本的换区 helper 没有检查区域结果，`walk_to()` 会在移动中自动回答选择，C31 helper 也没有等待铃实体到场后重新穿过触发区。后续独立补核显式检查换区、实际到场并直接用键盘进入触发区，能完成 C30→R→C32 的正常对照。不能把原始两项失败删除、与补核拼成一个完整全绿套件；原失败的每个输入时序还需开发者补日志、修测试并重跑。原套件“post-epilogue travel”只检查 travel 解锁和离开 town，没有证明 FREE 已完成，须补前置断言。

Edge 完整扩展套件的两项失败落在同行 C28/C31，独行 R 正常完成。同行 `save-87-companion-promise.json` 也没有 C30/PROMISE/FREE/JOINED；因此原脚本的四项“已加入后跟随”断言完全没执行，41 项不能称为完整 45 项通过。独立补核使用这份本次真实输出的原样规则档（trust=80、有 RULE_SETUP 事件），显式完成 C30、等待铃实体到镇口、用实际按键进入触发区，再走 P、C32、档案往返、刷新和传送；所有完成/跟随断言通过，exit 0。它补证正常同行流程可运行，仍不抹去原套件的两项失败，也不是自然挣到信任的游玩。证据：`probe_browser_companion_edge.py`、`browser-edge-companion-control/`。

第一次自写 C32 浏览器探针在 C31 邀请前置失败；输出保留 `browser-c32/result.json` / `browser-c32.log`。补齐实际到场和触发检查、避免移动 helper 自动回答目标选择后，在新的隔离 profile `browser-c32-retry/` 完整重跑成功。旧失败不计产品缺陷。首个顺序浏览器批次在 Chrome 扩展 suite exit 1 后结束，Edge 随后单独启动；按各自完整结果记录，不冒称原批次一直成功。

独立构建：PCK SHA-256 `cfdcfa71a732c0546c1a5aad1383e1e748107cdfbf9c1253a4520af13f3c0ba3`；WASM `fc74679e3b97f76878947fcd4fbe1268cbfa6188182a2e33bbc3f5dc9bfa57d0`。完整 commit、模板哈希与 Claude 构建对照在 `BUILD_INFO.json`。

真实窗口失焦 **NOT TESTED**：上轮 Computer Use 的自动 URL 安全检查因无法验证当前 URL 拒绝选择该窗口，本轮没有重试或绕过该路径。人工舒适度/时长、浏览器写入失败、真实模型、ModelScope、铃由实际 AI 计划到塔前仍 **NOT TESTED**。

本次控制台 WebGL warning 计数如下，排除正常的“OpenGL API … WebGL”启动日志，**单独列出**“too many errors”封顶提示。封顶后浏览器不再输出，所以这是已记录条数，不是 GPU 实际错误总数；根因、FPS/内存/加载影响仍未建立，不称无害或已修复。

| 完整运行 | WebGL warning（不含封顶提示） | 封顶提示 |
|---|---:|---:|
| Chrome main | 256 | 1 |
| Edge main | 256 | 1 |
| Chrome 扩展 | 1914 | 6 |
| Edge 扩展 | 1916 | 6 |

主要为 `bindBuffer: element array buffers can not be bound to a different target` 和 `bufferSubData: no buffer` 的 INVALID_OPERATION。四份完整结果都没有 uncaught page error 或 Godot SCRIPT ERROR；两份 main 各有 4 条 console error，来自明确测试的 CORS 拒绝/断网。Chrome C32 和 Edge 同行补核各因 8065 不在 mock 允许来源而出现预期 AI 状态获取失败，没有 page/脚本错误；补核不属于全量性能测量。详细分类在 `browser-summary.json`，原事件在各 `results.json`。

下一轮完整提示词：`docs/prompts/Claude_Code_Next_Prompt_Round_10.md`。
