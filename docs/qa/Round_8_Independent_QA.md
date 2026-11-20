# Round 8 Independent QA — 2026-11-15

结论：**同意把 C28–C32 作为下一轮本地开发范围，但应先修复 R9-01、R9-02、R9-03，通过针对性回归，再继续。** C27 和三个结局的正常路径已实现，R8-01–R8-05 及连续选项的键盘焦点修复有源码和独立运行证据。正常路径通过不等于结局恢复路径已完备。

一句话评价：本轮定点修复和三结局主干较扎实，但存档恢复边界与测试失败判定仍需修正。

English: Focused fixes and the three resolution flows are solid, but save recovery and test failure detection still need correction.

审查基线：现有 `main`，`a36e813`（实现）、`60ed046`（记录），相对 `2bb635e` 检查 26 个改动文件。Codex 未修改游戏、网关、接口或生产测试源码，未建立分支、提交、推送或发布；保留原有账本改动和八份 QA/prompt 文档。新增本报告、Round 9 提示词和项目内隔离 QA 产物。

## R9-01 · P2 · 最后一步的自动存档可使稳定/隔离方案停在“操作已做完、结局未提交”

位置：`game/scenes/world/world.gd:1772`（线）、`:1798`（栓）、`:1758`（重复操作拦截）、`:1848`（结果提交）。

最后一项操作先提交自己的完成标志，再等待玩家关闭确认台词，最后才调用 `_finish_resolution()`。前一项提交会请求自动存档，存档管理器在台词打开期间仍可写入。因此以下状态可以来自正常游戏的自动存档：

- STABILIZE：`PLAN_STABILIZE`、`LINE_A_SET`、`LINE_B_SET` 为 true，`RESOLUTION_7` 尚未设置。
- ISOLATE：`PLAN_ISOLATE`、`BRIDGE_REMOVED`、`BOLT_LOCKED` 为 true，`RESOLUTION_7` 尚未设置。

读档后原来的协程消失。再次使用线机关或隔离栓时，`_station_ok()` 因完成标志已经存在而返回，只显示“这一步已经完成”，不能再到达结局提交。

独立原生边界探针取得真实机关操作生成的未修改生产存档，再加载和重访，两个方案均保持 `RESOLUTION_7=false`、`E:RESOLUTION` 事件数为 0。随后独立 Chrome 实际键盘流程也复现：从本次独立路线生成的 Boss 胜利存档开始，选方案、执行最后一步，在确认台词上等待真实自动存档，然后刷新、Continue、重访机关；两个方案均没有结算。浏览器流程没有改存档、写入运行状态、调用游戏内部机关函数或注入完成标志。

这是进度恢复缺陷，**不是不可恢复的永久软锁**：控制台“更换方案”、重新选同一方案并重做机关，可以恢复。要求玩家把已经保存的完成操作全部重做，仍违背连贯恢复的承诺。

建议使最终操作和决议提交的边界可恢复：持久化的已完成操作必须能正常进入剩余结算，不能被“已完成”提示挡住。保留玩家明确选案、实际机关操作、唯一 `E:RESOLUTION` 事务和成功存档后演出的约束。不要只移除断言或改口称该存档路径不支持。

需要增加的回归：E01 的最后一条线（两种操作顺序）、E02 的最后隔离栓，在确认台词打开时保存/刷新；读档后能完成一次决议、不重复奖励、不改变所选结局。也检查 E03 最后环、环中途、存档失败、反复重访和已完成结局的加载。

证据根目录：`build/codex_r8_review_20261115/`。

- `probe_resolution_last_step.gd`、`last-step-probe.log`、`last-step-probe-result.json`、`last-step-STABILIZE.json`、`last-step-ISOLATE.json`。
- `probe_browser_last_step.py`、`browser-last-step.log`、`browser-last-step/result.json`。
- 浏览器目录中的 `01-*-last-step-ack.png`、`02-*-reloaded.json`、`03-*-revisit-*.png`、`04-*-after-revisit.json`、`05-*-reset-and-redo.json`。

原生探针的最初两版在独立 `--script` 的加载时机上错误地提前引用 autoload/PlaythroughBot，相关 harness 编译错误保留在 `last-step-probe-first.log` 和 `last-step-probe-second.log`。改为 autoload 初始化后的动态加载，最终探针 exit 0、无 SCRIPT ERROR；没有把早期探针错误计作游戏缺陷。探针 exit 0 表示成功完成观察，不代表被观察的恢复行为正确。

## R9-02 · P2 · 新键盘回归脚本能把失败进程计为通过

位置：`tools/check_keyboard_choices.py:25`。

脚本只检查日志包含成功标记和不含 `SCRIPT ERROR`，忽略 `subprocess.run()` 的 `returncode` 和普通 `ERROR:`。因此在按键流程打印标记后崩溃/非零退出，或之后出现 Godot 普通引擎错误时，外层仍可能把这一轮算作 PASS 并以 0 退出。

独立负向自检仅替换子进程返回结果，**没有运行 Godot，也不把模拟结果当真实游戏故障**：

- 返回码 9、stdout 含 `KEYBOARD CHOICES RESULT plan=STABILIZE` → wrapper 仍 5/5 PASS、exit 0。
- 返回码 0、上述成功标记后带 `ERROR: injected late engine error` → wrapper 仍 5/5 PASS、exit 0。

证据：`probe_keyboard_check_failure.py`、`keyboard-negative.log`、`keyboard-negative-result.json` 及两个 `keyboard-negative-*.log`。本次独立真实五次检查仍是 5/5，日志未见上述错误；本发现针对失败判定漏洞，不能被说成真实五次测试已经失败。

要求检查实际子进程成功退出，并让未预期的 Godot engine/script errors 失败；为“标记后非零退出”“标记后错误”“正常成功”保留 wrapper 自检，确保失败时外层也非零退出。无需将普通 warning 一律当失败。

## R9-03 · P2 · 排队的自动存档绕过最终存档失败后的“返回标题、不保存”选择

位置：`game/scenes/world/world.gd:1583–1597`（失败后的重试/标题策略）、`:1859–1862`（决议已提交内存，随后尝试落盘）；`game/autoload/save_manager.gd:49–53`（排队存档延迟写当前状态）。

最后一次机关操作留下待处理自动存档。`_finish_resolution()` 不再申请新的自动存档，但不会清除或隔离此前请求。最终写入失败后，`_persist_or_title()` 等待玩家读错误台词、选择重试或“返回标题、不保存”；这期间旧请求仍可在两秒后写入当前已经包含决议的内存状态。因此错误恢复选择尚未作出，磁盘就可能获得了新结局；选返回标题也无法保留之前的存档。

独立原生故障注入使用正常路线生成的 Boss 胜利存档，开启生产默认的自动存档，真实操作 ISOLATE。最后确认台词处注入一次 `fail_next="write"`，在真实 `SAVE-X-FAILED` 提示停留三秒，不选重试：

- 待处理理由为 `E:ISOLATE:BOLT:88`，错误提示刚打开时磁盘 `RESOLUTION_7=false`。
- 提示仍打开、没有重试时，磁盘已变成 `RESOLUTION_7=true`。
- 选择返回标题后，实际 `current_scene` 为 `res://scenes/main/boot.tscn`；随后读档成功，仍为 `RESOLUTION_7=true`。

日志只有预期的故障注入 warning，探针 exit 0。证据：`probe_pending_autosave_failure.gd`、`pending-autosave-failure.log`、`pending-autosave-failure-result.json`、`pending-autosave-after-title.json`。标题检查在初稿中只等一帧，导致暂时观察为 false；最终探针等待实际场景完成切换，确认标题确实打开。没有把早期观测时机错误算作产品缺陷。

这是**原生故障注入已验证**，不是浏览器写入失败实测。现有失败回归只验证迅速重试，而测试 runner 关闭自动存档，覆盖不到该窗口。建议在最终持久化与失败选择期间隔离待处理自动存档，确保重试成功后才继续，放弃时磁盘保留上次有效状态；不能让提示停留时间决定是否保存。补自动存档开启时立即/延迟选择标题、延迟重试、跨读档的回归，并检查 Boss 胜利共享的 `_persist_or_title()` 边界。

## 独立验证与实际范围

Godot `4.7.2.stable.official.ed1daf0bf`，项目内隔离 APPDATA、浏览器 profile；使用现有 `8787` 本地 mock gateway，状态接口确认 `provider=mock`，未重启服务、调用付费模型或接触玩家正式存档。

| 检查 | 独立结果 | 证据（相对 QA 根目录） |
|---|---|---|
| Godot import / Web release export | exit 0；PCK 与 Claude 构建一致 | `godot-import.log`、`web-export.log`、`BUILD_INFO.json` |
| 全套原生测试 | **126 run / 123 passed / 0 failed / 3 skipped**，exit 0 | `godot-full.log` |
| 实时 HTTP | **3/3**，exit 0，补齐全套的网络 SKIP | `godot-http.log` |
| Gateway `node --test test/` | **14/14**，exit 0 | `gateway.log` |
| 连续选项键盘检查 | **5/5** 实时运行，exit 0 | `keyboard-choices.log`；`build/keyboard-choices-b8a339c8/` |
| Runner selfcheck | **4/4**；错误注入的被测 runner exit **1** | `runner-selfcheck.log`；`build/runner-selfcheck-ccc02263/runner.log` |
| 独立生成路线存档 | 战士 F+S、法师 F+S、战士 F+S+M，均 exit 0；正常战斗打败 Boss | `fixtures-{warrior,mage,three}/make-fixture.log` |
| Chrome main | **52/52**，exit 0 | `browser-main-chrome.log`、`browser-main/chrome/results.json` |
| Chrome tower/Boss/endings | **26/26**，exit 0；两职业均胜利，三个结局实际键盘操作 | `browser-boss-chrome.log`、`browser-boss/chrome/results.json` |
| Edge main | **52/52**，exit 0 | `browser-main-edge.log`、`browser-main/edge/results.json` |
| Edge tower/Boss/endings | **26/26**，exit 0；两职业均胜利，三个结局实际键盘操作 | `browser-boss-edge.log`、`browser-boss/edge/results.json` |
| 独立路线胜利存档 + contracts | 全部 PASS，exit 0 | `contracts-baseline.log` |
| 独立浏览器结局存档 + contracts | Chrome/Edge 的 E01、E02、E03 **六份均 PASS**，各 exit 0 | `contracts-{chrome,edge}-e0{1,2,3}.log` |
| 原生最后一步恢复探针 | harness exit 0，确认缺陷 | `last-step-probe.log` |
| Chrome 最后一步自动存档/刷新 | 两种方案已复现；重选并重做可恢复 | `browser-last-step/` |
| 键盘 wrapper 负向自检 | 两种模拟失败均被误判 PASS，确认 R9-02；不属于真实键盘实跑 | `keyboard-negative-result.json` |
| 最终写入失败 + 排队自动存档 | 原生一次失败注入，确认 R9-03；返回标题后读档仍有结局 | `pending-autosave-failure.log`、`pending-autosave-failure-result.json` |

存档格式通过仅证明结构合法；R9-01 的未完成存档、R9-03 的错误后存档也通过 contracts（`contracts-last-step.log`、`contracts-pending-failure.log`），不能据此推断恢复逻辑正确。

独立构建关联：HEAD `60ed046`，游戏源码 `a36e813`；PCK SHA-256 `ab578720f7a9f671cf5638511393a84e82f51218f70d97d74946a1aa069a53bd`，WASM SHA-256 `fc74679e3b97f76878947fcd4fbe1268cbfa6188182a2e33bbc3f5dc9bfa57d0`。模板哈希与实际引擎版本记录在 `BUILD_INFO.json`。

独立浏览器战斗时间：战士 Chrome/Edge 均 **57 s**，法师分别 **296 s / 385 s**，四次均无死亡。与 Claude 的自动化时间不同，没有据此判断人工难度或主线时长。四份胜利存档的增量均为 **200 coins + 3 echo shards**，刷新后的数量保持一致，胜利事件各一个；六份结局存档均只有所选结果和一个 `E:RESOLUTION`，传送保持开启，C28–C32 标志尚未设置。解析证据：`analyze_browser_results.py`、`browser-summary.json`、`{chrome,edge}-save-analysis.json`。

本次独立 WebGL 控制台计数如下。计数按 warning 条目，不含限额提示；限额出现后还可能有未记录的警告，不能把计数视为全部 GPU 错误总数。

| 套件 | Chrome WebGL warning | Edge WebGL warning | 控制台 error / 未捕获页面异常 |
|---|---:|---:|---|
| main | 256，另 1 条限额提示 | 256，另 1 条限额提示 | 各 4 条预期 CORS/断网负向用例 error；页面异常各 0 |
| tower/Boss/endings | 1150，另 3 条限额提示 | 1192，另 3 条限额提示 | 两浏览器 error / 页面异常均 0 |

含限额提示的 warning 条目分别为 main **257 / 257**、tower/Boss/endings **1153 / 1195**。本次未建立警告根因或独立量测性能，也不把部分截图没有明显破图当成警告无害的证明。

本次实际入口及参数：

```text
Godot console --headless --editor --path game --quit
Godot console --headless --path game --export-release Web <QA-root>/web/index.html
Godot console --headless --fixed-fps 60 --path game res://tests/test_runner.tscn
EOR_GATEWAY_E2E=1: Godot console --headless --path game res://tests/test_runner.tscn -- --filter=test_ai_integration
python -I tools/check_keyboard_choices.py
python -I tools/check_runner_selfcheck.py
gateway cwd: node --test test/
python -I tools/check_contracts.py --save build/codex_r8_review_20261115/fixtures-three/route_core_won.json
Godot console --headless --path game --script <QA-root>/probe_resolution_last_step.gd
Godot console --headless --path game --script <QA-root>/probe_pending_autosave_failure.gd
python -I -B build/codex_r8_review_20261115/probe_browser_last_step.py
python -I build/codex_r8_review_20261115/probe_keyboard_check_failure.py
python -I build/codex_r8_review_20261115/analyze_browser_results.py
python -I -B tools/web_browser_check.py --build build/codex_r8_review_20261115/web --out build/codex_r8_review_20261115/browser-main --browser chrome|edge --fixtures build/codex_r8_review_20261115/fixtures-warrior
python -I -B tools/web_boss_check.py --build build/codex_r8_review_20261115/web --out build/codex_r8_review_20261115/browser-boss --browser chrome|edge --fixtures build/codex_r8_review_20261115/fixtures-warrior --mage-fixtures build/codex_r8_review_20261115/fixtures-mage --three-fixtures build/codex_r8_review_20261115/fixtures-three
```

`chrome|edge` 表示两次分别运行的参数值，并非实际向工具传递的 shell 管道。完整 Godot 路径是 `D:/Echoes of Rain/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe`。三组 fixture 使用 `make_route_fixture.tscn` 的 `--out/--tower-out/--door-out/--core-out/--won-out/--travel-out/--bad-out`；法师另加 `--class=MAGE`，三路线另加 `--third=mine`。

## 已确认实现与设计判断

- R8-01/02：Boss 自身计时确实清除元素附着和破甲；拒绝命中清空旧反应，合法反应保留。R8-03：字幕顺序队列及正确生命周期已实现，P2 三句有展示时间，战斗不锁控制。R8-04：未胜利的核心读档恢复最终检查点，胜利后的存档保留位置。R8-05：明确比较参数值 `'1'`。本次原生回归覆盖相应规则；浏览器结果区分实际覆盖项。
- 连续选项修复即时移除旧按钮，再按新按钮引用聚焦，解决把焦点放到待删除按钮上的竞态；没有放宽键盘断言。
- C27 展示阿澈预存纸条、条件和代价；选择只设置 plan，机关完成后才设置结果。三结局在核心有不同对象、操作和标志；ISOLATE 使灯暗下、PRESERVE 生成晶簇，固定节点传送不被隔离结局取消。E01 的恢复节律目前主要由结果标志和台词表达，正式声画表现仍在后续美术/声音范围。
- `E:RESOLUTION` 将唯一结果、里程碑、结果标志及日志在一个 copy/apply/swap 事务提交，明确存档成功后才演出。正常成功路径的互斥和幂等成立；R9-01 是此前最后操作的恢复窗口，不能被这些成功路径覆盖。
- NPC 反应先由璃安当面报告，再播放该 NPC 的固定台词和提交记忆，未遇到的 NPC 不自动知悉；顾的 E03 台词另要求 `GU_CONFESSION`。阿澈保持值守间位置。延迟当面反应符合知识边界，可作为继续开发方案；C28–C32 接入时仍要保留尚未听到的结局反应与来源。
- 条件方案符合当前制作草案：ISOLATE 保底；STABILIZE 任意两类 verified 的 F/M/S 加维护日志；PRESERVE 三类加日志和可当面取得的校准卡。校准卡不依赖高信任、职业、随机掉落或 AI。精确阈值、刻度、环顺序和占位视觉属于开发方案，尚非人工难度/视觉最终验收。
- 六种双路线正常 bot 顺序均经过 Boss 和一种合法结局再返镇；规则测试带直接前置状态，不能算从零游玩。浏览器也从独立生成的真实路线存档开始；动作使用真实键盘，但观察接口给出精确内部信息，不能证明人的预警辨识速度。

## 未完成与下一阶段边界

C28–C32 **NOT IMPLEMENTED**，没有把 `EV_CHE_REUNION`、`PENDANT_8`、`PROMISE_9`、`FREE_EXPLORE_10` 写成已完成。叙事推进至三结局不等于 T16 或完整第一章验收完成。

真实窗口失焦、人工从新存档完成主线及约六十分钟计时、ModelScope、真实模型、浏览器失败写入恢复、铃由真实 AI 计划到塔前：本轮 **NOT TESTED**。尝试通过 Computer Use 补实际窗口切换，但自动 URL 安全检查拒绝选择隔离 Chrome 窗口，理由是无法验证当前浏览器 URL 是否允许；立即终止该路径并清理本次专用进程，没有改用其他 UI 自动化绕过阻止。`focus-cua/result.json` 的 TargetClosedError 来自清理被终止的探针，不是游戏失焦测试结果。

WebGL 警告原因仍未建立；Claude 的单场景/单独路线零警告和多上下文突发的记录支持“自动化环境有关”的假设，不构成已定位或已修复证明。

C28–C32 的核心要求见 `Chapter_01_Full_Script.md:498–599`、`Chapter_01_Story.md` 和 `Verification_Plan.md` 的 NAR-07：真实安全回镇与重逢；吊坠保持未知身份、仅字幕无配音；C30 尊重真实前置和 NPC 到场；C31 支持双方自愿、职责交接与各拒绝路径；同行必须有实际跟随、换场景和持久化；C32 保留自由探索和固定节点传送，第二章不开放。

完整下一轮提示词：`docs/prompts/Claude_Code_Next_Prompt_Round_9.md`。S04 自由文本/铃离镇回退、持久 NPC 记忆与动作闭环、剩余普通敌人/精英/技能验证、美术声音、性能和发布验收仍应保留在未完成清单。
