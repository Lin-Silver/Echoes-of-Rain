# Round 5 独立复审与继续开发建议

日期：2026-11-15（America/Denver）。审查基线：`4a47b27`，内容源码为 `d6b262d`，修复提交为 `ff16878`、`8d0ea45`。现有分支 `main`，无 Git remote。

**建议：同意下一轮执行，先修复 R6-01、R6-02，再继续 C22–C24。常规回归和浏览器检查确有进展，但不能把本轮记为全部验收完成。**

本次仅独立审查、运行测试、导出构建和写 QA 文档；未修改游戏、网关或契约源码，未提交、推送、部署。原有台账修改及三份未跟踪 QA/提示词文件保留。

## 已独立验证

测试使用项目内独立 APPDATA、测试存档目录及浏览器 profile。证据主要位于 `build/codex_r5_review_20261115/`。

| 项目 | 本次实际结果 |
|---|---|
| Godot 导入及全量回归 | 导入后执行 91 项，88 PASS、3 SKIP、0 FAIL；完整日志没有 ERROR 或 SCRIPT ERROR。六种双路线 bot 测试在本轮实际执行。 |
| 实时 HTTP 筛选 | 已确认本地 provider 为 mock，`EOR_GATEWAY_E2E=1`、实时时钟运行 3/3，退出 0。 |
| Worker 单测 | `node --test test/`，14/14，退出 0。网关源码本轮未变。 |
| 契约检查 | schema、fixtures 通过；另外用本次 Chrome 导出的真实塔前庭存档执行 `--save`，通过。 |
| 正式槽隔离 | `python -I tools/check_test_isolation.py --skip-visual`：full、filtered、http_filter 均退出 0，预置的主档、备份、settings.cfg 哈希未改变。此次未重跑视觉入口的隔离矩阵；Claude 留存的视觉隔离报告另有记录。 |
| Web 导出 | 从当前源码重新导出 release，Godot 退出 0；HTML、PCK、WASM 哈希与 Claude 的 d6b262d 包一致。 |
| Chrome / Edge | 本次重新导出包，各 26/26，退出 0；全部事件日志无 Godot SCRIPT ERROR、无 pageerror。包含坏 v0 拒绝、旧档导入、刷新及重开续玩、键盘/Esc、网关不可达、进入档案室和塔前庭。仍为脚本自动化。 |
| 模板 | `.cache/templates.tpz` 实际 SHA-512 与项目内保存的校验清单一致；无全局安装。未在本次重新获取远程校验清单。 |
| 视觉抽查 | 查看档案证据选择、S04 四选项的原生截图和本次 Chrome 档案室截图；文字可读，资产为明确标记的占位资源。没有正式美术验收。 |

PCK SHA-256：`61ff56157a1e653a51c0a47db1283cb5fd4d9781751e398392ac8a1c2f1c7d9b`。

上一轮的坏 v0 Web 导入覆盖、共享 Hit、过期披露、隔空便条、多计划覆盖、矿坑回调和 Esc 缺陷，在本轮常规回归中的正确行为断言通过。这里不宣称所有相关边界都已覆盖。

## R6-01 · P2 · 存档默认补齐仍先消费未校验的 NPC 库存

位置：`game/core/save_codec.gd:119`、`:155`、`:157`。

`decode()` 先调用 `fill_defaults()`，再运行字段校验；`_check_sections()` 仅检查 NPC 外层字典。默认补齐直接将 `inventory` 赋给 Dictionary，并对旧矿石数量调用 `int()`。

独立反例使用生产 `SaveCodec.encode()` 生成有效哈希，再调用生产 `decode()`：

- `NPC_LING.inventory = []`：原生运行触发 `Trying to assign value of type 'Array' to a variable of type 'Dictionary'`；随后返回拒绝。没有满足“错误输入不产生脚本错误”。
- `NPC_YAN.inventory = {"ITEM_ORE_COMMON": "not-a-number"}`：被接受，迁移后变为 `{"MAT_ORE_COMMON": 0}`。
- 旧数量字符串 `"7"` 也被接受并转换为 7，没有按数量类型要求拒绝。

证据：`probe_save_edges.gd`、`probe-save-edges.log`。反例退出 0 表示观察完成，不是产品通过。这些新反例此次只运行原生 decoder，没有通过 Web 文件选择器复测；不能据此声称上一轮的 Web 进度覆盖又发生。

要求：在任何默认补齐/迁移消费库存前校验其容器及旧、新数量类型，保留合法旧档兼容；错误类型明确拒绝，不静默修成 0。补正式回归，并用 Web release 文件选择器确认拒绝后内存、主档和备份不变。

## R6-02 · P2 · 测试准备阶段的错误仍可被清掉

位置：`game/tests/test_runner.gd:47`、`:70`、`:71`。

Logger 已能记录测试方法中的错误，PASS/FAIL/SKIP 也已分开。但 runner 在启动后，以及每次 `GameState.new_game()` 后直接 `_tap.take()` 并丢弃结果。因此新游戏重置、信号回调及部分套件准备阶段的错误不一定进入失败统计。

独立反例：在 `GameState.state_changed` 的 NEW_GAME 回调中产生 `QA_RUNNER_SETUP_ERROR`，随后运行现有正常的存档解析测试。日志出现真实 ERROR 和回溯，runner 仍打印 1 PASS、0 FAIL，退出 0。

证据：`probe_runner_setup.gd`、`probe-runner-setup.log`。本次常规 91 项日志本身没有错误；这个反例证明统计器仍有盲区，不代表常规回归全部失效。

要求：把测试准备、重置、套件生命周期中的未预期错误计入失败；不要通过清空日志规避。只有明确声明且匹配的负例允许接受。加入验证非零退出的测试入口检查。

## 内容及验收限制

- **S04 自由输入仍未实现**：Claude 已如实标 PARTIAL。保留四个固定回应作离线回退，后续补受约束的意图判定，不能把它们永久替代剧本允许的自由输入。
- **铃离镇的 S04 回退仍有缺口**：`world.gd:1004` 要求 `_ling_in_town()`。现有测试把铃设在塔前庭后，明确断言不提供回退，随后进入有铃的塔前庭；塔前庭当前也未提供 S04。主线可继续，但核心情感戏存在漏供路径。下一轮需安排合理到场/延期邀请，不瞬移角色，不强迫参加。此位置设定来自规则测试，未通过正常 AI 行程玩家路径专项复验。
- **顾的 min_trust 60→40**：剧情文档把精确阈值列为待验证参数，暂用 40 不直接冲突。建议维持为试验值，保留知识、合法物证、披露许可及去重条件；不是最终平衡验收。
- **新增 `-X-` 台词、机关和布局**仍是工程提案。本次核查剧情骨架及条件，不等于逐句批准全部新增文案。
- **窗口失焦仍未验证**：额外 headless 标签切换尝试没有观察到真实 blur（`blur_observed=false`），该检查失败于验证前提。不能把后续位置变化当作已复现的产品失焦 Bug，也不能报失焦通过。证据在 `tab-focus/` 和 `tab-focus.log`。
- **重要长期记忆的裁剪**仍需专项验证；已有实现会裁剪摘要列表，不能把只留下 event_id 等同于能恢复承诺/关系事件内容。
- C22–C24、Boss、结局、尾声、正式美术和完整一小时主线验收均未完成。真实模型、魔搭部署、人工完整试玩未验证。

## 建议给 Claude 的下一轮要求

同意推进本地 C22–C24，但先修 R6-01、R6-02 并回归，然后直接继续：

1. C22：真实塔内值守间、两份计时记录、手摇接收器和可操作调频。视觉/字幕传达节奏；E_T 只证明求救信号来源，尚不确认阿澈当前生命状态。
2. C23：先断辅助负载、再操作两闸开门。错序可复位重试，不能伤死阿澈、丢证据或锁死任何职业/双路线。
3. C24：门实际打开后才确认阿澈存活并提交救援；日志和 NPC 信息有来源、幂等、可存读档。阿澈转移到实际可达安全区；铃的接应依赖真实到场。
4. 六种双路线进入救援，覆盖两职业、AI 关闭/低信任/顾拒绝及新旧档。真实 Web release 验证错误导入保护、存读档及新区域。Boss 未击败前传送始终锁定。
5. 把 S04 自由输入、离镇回退、新增文案和失焦验证保留在 backlog，继续安全可做的本地工作；使用项目内模板，不以全局安装为前置要求，不公开发布或调用付费模型。

主要日志：`godot-import.log`、`godot-full.log`、`godot-http.log`、`web-export.log`、`browser-{chrome,edge}.log`、`browser-check/{chrome,edge}/results.json`。隔离结果另在 `build/isolation-check-461acf98/result.json`。
