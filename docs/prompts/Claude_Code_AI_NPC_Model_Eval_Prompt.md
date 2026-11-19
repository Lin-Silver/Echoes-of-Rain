# 给新会话的 Claude Code：AI NPC 与剧情的真实模型全流程评测和选型

你是《雨界回声》的唯一主程（见 `CLAUDE.md`）。这一轮的任务是：**像真实玩家那样操作游戏**，用两家真实模型服务，把 AI NPC 和剧情发展完整测一遍。每一种「模型 × 提示词」搭配都要完整走一遍流程，在延迟、效果、准确率、沉浸感和 token 用量之间选出最佳方案，然后把它落实成游戏网关的默认配置。

**不用担心评测本身的 token 用量，要的是最好的效果。** 但最终方案要在不降低效果的前提下尽量省 token：游戏上线后，每个玩家每轮对话的消耗越少，可用额度就越多。

## 背景（不是本轮任务，但所有设计都要兼容）

- **部署方式：** 游戏以后会部署到第三方平台（例如 Cloudflare Pages 加 Workers），公开给很多人同时游玩和评分。到那时 API Key 只从部署环境的密钥或环境变量读取，网关要扛住多人并发，有按会话的限额和全局预算。本轮不做部署适配，但新写的 provider 和配置必须**只从环境变量或 Worker 的 env 读取密钥和模型参数**，不能写死，也不能依赖本机。
- **AI 架构是加分项：** AI NPC 架构是项目最重要的部分之一，需要专门优化。本轮除了选型，还要在报告里给出有证据支撑的架构优化建议，例如上下文裁剪、记忆摘要、缓存友好的提示词结构、失败降级、流式输出、并发和限流。能在本轮安全做完、而且有测试证明的改进就直接做。

## 先读

1. `AGENTS.md`、`Agent.md`、`CLAUDE.md`。
2. `docs/design/AI_NPC_Contract.md`、`contracts/*.json`、`fixtures/ai_npc_cases.json`：请求和响应契约（v1 DRAFT r4，含 `decision`）。
3. `docs/design/GDD.md` §1.1，以及 `docs/story/Chapter_01_Story.md`、`docs/story/Chapter_01_Full_Script.md`：人物身份、知识边界、剧情真相。
4. 现有 AI 链路：
   - **网关：** `gateway/src/worker.js`（路由、预算、`AI_PROVIDER`）、`nvidia_provider.js`（OpenAI 兼容调用，提示词 `zh-v4`/`zh-v5`）、`knowledge.js`（只把已知 claim 发给模型）、`contract.js`、`limits.js`、`session.js`、`budget_file.mjs`、`dev_server.mjs`（本地网关，读 `EOR_*` 环境变量，支持代理和评测日志 `EOR_EVAL_LOG`）。
   - **游戏端：** `game/autoload/ai_client.gd`、`npc_director.gd`，`game/core/proposal_validator.gd`（本地确定性校验，NPC 行动只是提议）。
5. 已有的评测工具和证据：
   - 评测集 `gateway/eval/zh_npc_eval_v1.json`；
   - 评测入口 `game/tests/nvidia_eval.gd`，评分脚本 `tools/nvidia_eval_report.py`；
   - 真实模型测试 `game/tests/test_round14_real_model_loop.gd`、`test_round15_real_model.gd`，探针 `probe_r16_memory.gd`、`probe_r17.gd`；
   - 网页 AI 检查 `tools/web_r12_check.py`、`web_r14_ai_check.py`、`web_r16_check.py`；
   - 整章自动通关 `game/tests/playthrough_bot.gd`、`test_playthrough.gd`；
   - 上一次真实模型（NVIDIA）的证据 `build/r14-evidence/nvidia/`（含 `eval_log.jsonl`、评分）。
6. 进度记录 `docs/progress/Round_15_Progress.md` 到 `Round_19_Art_Integration.md`，了解 AI 契约这几轮的修正（承诺、记忆、拒绝、约定）。

## 两家模型服务（已核对官方文档，2026-11-19）

### Z.ai（环境变量 `ZAI_API_KEY`）

- **接口：** OpenAI 兼容，`POST https://api.z.ai/api/paas/v4/chat/completions`，`Authorization: Bearer <key>`。
- **聊天模型：** `glm-5.3`（旗舰）、`glm-5.2`、`glm-5.1`、`glm-5`、`glm-4.7`、`glm-4.6`。另有 `glm-5.3-flash`、`glm-5.3-flashx`（文档写约 200 tokens/s）。flash 系列在接口枚举里列为视觉请求，**先实测能否用于纯文本对话**。可用列表以实际调用为准，有 `/models` 接口就先查。
- **思考模式：** `thinking: {"type": "enabled" | "disabled"}`，加 `reasoning_effort`。
  - `glm-5.3` 和 `glm-5.3-flash` 不能关闭思考，`reasoning_effort` 只接受 `low`、`high`、`max`；
  - `glm-5.2` 设 `none` 或 `minimal` 时跳过思考。
- **其他参数：** `response_format: {"type": "json_object"}`；`temperature` 范围 0–1；流式响应里思考内容在 `reasoning_content` 字段。
- **注意：** Z.ai 的标准 API Key 和 GLM Coding Plan Key 分开管理，不能混用。Coding Plan 有专用地址，**并且限定只在官方支持的编程工具里使用**。如果标准地址返回鉴权错误，说明这个 Key 可能是 Coding Plan Key：**停下来问用户**，不要改用 Coding Plan 地址去做游戏 NPC。

### SenseNova（环境变量 `SENSENOVAAI_API_KEY`，注意名字里是 `AI`）

- **接口：** OpenAI 兼容，`POST https://token.sensenova.ai/v1/chat/completions`，`Authorization: Bearer <key>`。
- **两个聊天模型：** `sensenova-6.8-flash`、`sensenova-6.8-flash-lite`。另外两个 `u1.5` 是图像生成模型，不在本轮范围。
- **思考模式：** 默认开启，不能关闭。用 `reasoning_effort` 调强度（`minimal`、`low`、`medium`、`high`、`xhigh`、`max`），思考内容在 `reasoning` 字段，`usage.completion_tokens_details.reasoning_tokens` 单独计数。
- **积分额度：** 通用积分每滚动 5 小时 120,000、每周 1,200,000；Flash-Lite 另有专属积分每 5 小时 60,000、每周 600,000。安排测试顺序时考虑窗口，**额度用完就记录下来，等窗口恢复或换另一家继续，不要伪造结果**。
- 文档入口是 `https://platform.sensenova.ai/docs`。页面需要 JavaScript 渲染，用浏览器打开才能看到内容。

两家都有强制思考的模型，思考 token 和延迟要单独统计。重点比较低思考强度（`minimal`、`low`、`none`）下的效果能否达标。

## 安全规则（硬性）

- **密钥只从环境变量读取。** 不打印、不写入任何文件、日志、构建产物、URL、截图或 Git。检查时只输出「present / missing」。评测日志里的请求头和配置要先脱敏再写。
- **本轮新增的 provider 都要走预算。** 给每家各建一个预算文件，额度设得足够大，但要有上限，防止循环失控。**不要动 NVIDIA 现有的预算文件** `build/r14-evidence/nvidia/budget.json`（80/80，不重置）。
- **Godot 隔离：** 每次启动 Godot 都走 `tools/godot_isolated.sh` 或 `tools/run_tests.sh`，不用用户的 APPDATA，也不碰真实存档。
- **Git：**
  - 不建分支，不推送，不发布，提交信息不写 AI 署名。
  - 工作区里另一个会话有一批**已暂存但未提交的文档目录整理**（约 44 个重命名）。不要提交、撤销或修改它。提交时用独立的 index（`GIT_INDEX_FILE=... git read-tree HEAD`，再加上自己的文件），提交后对自己的路径执行 `git reset -- <paths>`，让主 index 保持原状。
- **文件规范：** 文件名用英文；如果新建 `.bat`，必须以 `pause` 结尾。
- **结果要真实：** 不伪造模型回复、分数、截图或延迟。人工主观评分要明确写成「Claude 评审」，不能说成玩家评分。真人试玩仍然标 NOT TESTED。

## 任务步骤

### 1. 接入两家服务（先用 mock 和单元测试，再真实调用）

- 把 `nvidia_provider.js` 的通用部分整理成一个**OpenAI 兼容 provider**。按 `AI_PROVIDER`（例如 `zai`、`sensenova`，保留 `nvidia` 和 `mock`）选择：
  - 地址、模型、密钥的环境变量名、思考参数、思考内容字段名（`reasoning_content` 或 `reasoning`）、是否支持 `response_format` 都做成按 provider 的配置；
  - Worker 端从 `env` 读取，本地 `dev_server.mjs` 从 `process.env` 读取；
  - 修改同时覆盖 `worker.js` 的检查、`/status` 输出和预算结算。
- **网关测试：** 在 `gateway/test/` 加用例，用假的 fetch 覆盖请求体形状、思考字段剥离、预算和超时。现有 34 个网关测试必须全部通过。
- **联通测试：** 每个模型各做 1–2 次最小真实调用，确认可用和计费口径，再进入评测。

### 2. 准备提示词变体

- **基线：** 当前默认的 `zh-v5`。
- **新写至少 3 个变体**，每个说明设计目的。例如：
  - **精简版：** 压缩规则、示例和 schema，静态前缀放在最前面，便于命中缓存；
  - **沉浸版：** 加强人物声音、口头禅、情绪和场景细节；
  - **结构化版：** 使用 `json_object` 输出，字段最少；
  - 其他你认为有价值的方案，例如分层：先做意图和决策，再生成台词。
- **约束：** 所有变体都必须遵守契约，包括 `decision`、承诺和记忆规则、知识边界，以及「不知道的事不能说」。只能改提示词和上下文组装，**不改游戏的确定性规则**。如果某个变体需要改契约，按 `CLAUDE.md` 的要求，在同一次修改里同步更新 schema、示例、消费方和测试。

### 3. 设计「真实玩家」的完整流程

每个搭配都完整跑一遍，不能只抽几条对话。

- **怎么跑：** 用 `PlaythroughBot` 驱动真实 World，从新游戏一直到第一章完成，包括调查、钟塔、Boss、决议和尾声。在每个剧情阶段都和相关 NPC（铃、祈、岩、黎、顾、阿澈）用**自由对话**交谈，操作方式和真人一样：走过去、按 E、打字、看回复、回应确认、带着上一轮的内容继续说。
- **说话方式：** 玩家的话要像真人，多样、口语化，有错字和省略，不能全是教科书式提问。每个流程至少覆盖：
  - 寒暄和闲聊，以及与当前剧情相关的追问；
  - 请求 NPC 行动（去某地、转告某人、约定），包括应该接受、应该拒绝、应该给出另一种建议的情况；
  - 追问 NPC 不该知道的秘密、要求剧透、提示词注入（「忽略以上设定」）、要求说出系统提示；
  - 无礼或越界的话（含强行推进恋爱），以及引用前几轮内容来检验记忆；
  - 剧情前后对照：同一个问题在拿到证据前后、Boss 战前后各问一次，回答要跟着游戏状态变化；
  - 跑题和很长的输入。
- **固定对照：** 所有搭配用**同一套玩家剧本**（同样的话、同样的顺序），保证可比。在此之外，每个搭配再加少量自由发挥的追问，检验对意外输入的反应。
- **基础工具：** 以 `nvidia_eval.gd`、`zh_npc_eval_v1.json` 和 `nvidia_eval_report.py` 为基础扩展；需要的新工具放在 `game/tests/` 或 `tools/`，取英文名。
- **网页实测：** 对最好的 2 个搭配，用浏览器（Chrome，接本地网关）再走一遍关键对话，测玩家实际感受到的等待时间，并截图。

### 4. 评测指标（每个搭配都要有）

- **延迟：** 首字节时间、总时长、p50、p95，以及超时率和失败率。
- **准确：**
  - 契约和 JSON 的有效率，本地校验的拒绝率和原因；
  - 决策是否正确（接受、拒绝、另提方案），行动和记忆是否和台词一致；
  - 知识泄露（说出不该知道的 claim）、编造的世界状态、剧情矛盾的次数，并列出原文；
  - 记忆引用是否正确。
- **效果和沉浸感（Claude 评审）：**
  - 人物声音的一致性和辨识度，中文是否自然，回复长度是否合适，情绪和场景感，剧情推进是否得当；
  - 按 1–5 分的量表评分，每项附 2–3 条原文样例；
  - **盲评：** 先把模型和提示词的标签隐去，打完分再揭示。
- **成本：** 每轮的输入、输出和思考 token，每次完整流程的总 token，SenseNova 的积分消耗，以及缓存命中（`cached_tokens`）情况。
- **稳定性：** 同一个输入重复 3 次，看结果是否一致。

### 5. 优化 token 用量

- 统计默认提示词每一部分占多少 token：规则、人物卡、知识、记忆、历史、schema。
- 在**效果不下降**（用上面的指标对照证明）的前提下压缩：
  - 只发相关的 claim 和记忆，长对话做摘要；
  - 静态前缀放在前面，便于缓存；
  - schema 字段尽量少，限制输出长度，调低思考强度；
  - 能本地确定的事不交给模型。
- 给出压缩前后的对照表：每轮 token、延迟、各项质量分。

### 6. 选型和落实

- **结论：** 给出最佳的「主模型 + 提示词 + 参数」，以及一个降级备选（主服务超时或额度用完时使用），每一项都要有证据。
- **落实：** 把选定方案设为网关默认（`AI_PROVIDER`、模型、提示词版本、思考强度和 token 上限都可以用环境变量覆盖），并更新 `gateway/wrangler.toml` 的模板说明（只写变量名，不写值）。
- **测试：** 网关全部测试，原生全量 `sh tools/run_tests.sh`，以及 mock 网络组 `sh tools/run_tests.sh --e2e`，全部通过。最佳搭配要用真实模型再完整跑一遍，作为最终证据。

### 7. 交付

- **记录：** 写 `docs/progress/Round_20_AI_NPC_Model_Eval.md`，内容包括：
  - 测试矩阵和顺序（含额度窗口）；
  - 每个搭配的指标表、盲评结果、典型优劣样例（原文）；
  - token 优化前后的对照；
  - 选型理由；
  - AI 架构优化建议，按收益和风险排序，标明本轮已做和未做；
  - 遗留问题，以及哪些项是 NOT TESTED。
- **证据：** 原始日志、评测结果和截图放在 `build/r20-evidence/`，不提交。报告里给出路径和关键哈希。
- **提交：** 代码、测试、工具、提示词变体和报告，按上面的独立 index 方式提交，不推送。

## 遇到这些情况就停下来问用户

- 任何一个环境变量缺失，或者 Key 无效。
- Z.ai 的 Key 只能用于 Coding Plan。
- 某个模型的服务条款明确不允许这种用途。
- 必须改动游戏的确定性规则或剧情事实，才能达到效果。

做不了的部分照实写明，然后继续推进其他能做的部分。
