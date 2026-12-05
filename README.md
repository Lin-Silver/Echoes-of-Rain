# Echoes of Rain / 《雨界回声》— Development Handoff

> **2026-11-20 · 第一章本地可玩，进入人工验收。** Godot 工程、本地 Web 构建和 AI NPC 网关已通过自动化检查。双职业真人主线计时、目标浏览器验收与公开发布仍待完成。

## 本地试玩

运行 [`tools/playtest_web.bat`](tools/playtest_web.bat)，使用项目内的 Web 试玩包与独立浏览器配置。构建标识、操作和真人计时表见[第一章试玩说明](docs/qa/Playtest_Chapter1.md)。战士路线的完整 Chrome 通关、六个可选人物事件和真实 SenseNova 对话见[浏览器 QA 记录](docs/qa/Real_AI_Browser_QA_20261120.md)。各任务的余项见[开发进度台账](docs/project/Dev_Progress_Ledger.md)。

## 从哪里开始

1. **Claude Code 主开发者首先读取** `CLAUDE.md` 和 `AGENTS.md`，再按其中顺序读取 `Agent.md`、`docs/design/GDD.md`、`docs/story/Chapter_01_Story.md`、**`docs/story/Chapter_01_Full_Script.md`**。
2. **先读 `docs/story/Chapter_01_Full_Script.md` 与 `docs/story/Narrative_Audit_v4.md`**：原剧情圣经保留事实权威，新文件补齐制作文本；若冲突需报告，不得以新编对白推翻43项已确认设计。
3. **第一次真正动手前**，执行 `docs/project/Agent_Handoff_Prompts.md` 的「首次启动：审计与最小可行原型」提示词。先识别真实仓库状态、锁定 Godot 版本、验证目标平台，再开始代码变更。
4. `docs/design/Implementation_Plan.md` 给出可执行任务、依赖关系、负责人、客观完成标准。每次只认领明确边界的一个任务或小任务包。
5. `docs/design/AI_NPC_Contract.md` 记录 AI 业务接口约束。`contracts/` 存放契约 schema，`fixtures/` 存放合成测试样例。接口变更须同步 Godot 与 Worker。
6. `docs/art/Art_Production_Guide.md` 是 GPT 生图、素材审查、切图及引擎导入规范；`docs/art/Asset_License_Register.md` 记录资产来源和发版前许可门禁。
7. `docs/design/Verification_Plan.md` 是真实测试/发布门禁；`docs/project/Post_Release_WeChat_Prompt.md` 只能在游戏完成之后执行。
8. `docs/project/Contest_QA.md` 记录官方群/技术支持需确认的问题；没有官方答复的都标为未确认。

## 已确认的作品边界

- 目标：Godot 4、GDScript、960×540、32×32 瓦片、高精度冷雨暖灯像素动作 RPG；第一章完整可玩，**不计支线主线实测约 1 小时为最低验收目标**；约 6 小时仅为愿景。
- 女主璃安：银灰**长发**、灰蓝眼、深藏蓝短披风、旧银吊坠。伙伴铃：友情为先，可有条件自然发展感情、可拒绝同行。
- 三条非线性调查 F 森林、M 矿坑、S 镇档案；任两类独立有效证据可前往钟塔；救出阿澈、击败三阶段 **守钟者·残响**、选择三个有代价的本地结局；Boss 胜利后开启**已发现并激活的固定节点间**传送。
- 双职业战士/法师，本章不转职；每职业六可学主动、装备三主动，另 1 终极+2 被动；首章**不做符文**；六普通+两精英+一 Boss；随机数值装备词条、四品质；死亡遗失少量可回收货币。第一章固定标准难度。
- 六位主要 NPC（铃、祈、岩、黎、顾、阿澈）；自由输入、隐藏信任、结构化长期记忆、知识边界、事件驱动 B2 多步骤自主行动与传播；**游戏规则权威验证**。
- Godot Web + 轻量 HTML/JS 启动层→魔搭 Static；存档/绝大多数 NPC 状态在浏览器本地；Cloudflare Workers 只提供**游戏专用 AI 业务 API**，不做公开通用模型代理；无自有 VPS；AI 故障时预设剧情仍可通关；角色**不配音、不使用 TTS**。
- 公开参赛还需实际源代码许可/第三方资源许可核查、真实截图、演示视频、官方创作手记和公众号文章。

## 决策与实现状态

| 类别 | 状态 | 证据/下一动作 |
|---|---|---|
| 43 项策划选择 | **已由用户确认** | `docs/design/GDD.md` §1.1 |
| 剧情圣经 | **已记录固定世界真相及角色知识** | `docs/story/Chapter_01_Story.md` |
| 第一章剧情 | **主线、三种结局和六个可选人物事件已接入**，可选事件的衔接对白仍待编剧复核 | [第 21 轮记录](docs/progress/Round_21_Optional_Events_Map_HUD.md) |
| Godot 游戏与 AI NPC 网关 | **本地自动化及 Chrome 真实对话已验证**，SenseNova 固定使用 `sensenova-6.8-flash`，凭据来自服务端的 `SENSENOVAAI_API_KEY` | [浏览器 QA 记录](docs/qa/Real_AI_Browser_QA_20261120.md) |
| Web 构建与生产部署 | **本地 Web 与 IndexedDB 已验证**，魔搭 Static、生产 Worker 和 Turnstile 线上验收延期 | [验收计划](docs/design/Verification_Plan.md) |
| 赛规官方问答 | **未取得本项目官方群专门答复** | `docs/project/Contest_QA.md` |
| 真人计时、性能和发布材料 | **局部验证**，已有 Chrome 前台场景及 Boss 战采样，目标设备矩阵、双职业真人计时、发布材料待验收 | [开发进度台账](docs/project/Dev_Progress_Ledger.md) |

## 文档权威与冲突处理

法律/适用平台条款/当期官方赛规 > `Agent.md` 的安全和验收约束 > `docs/story/Chapter_01_Story.md` 的世界事实与剧情不变量 > `docs/design/GDD.md` **已确认**的 43 项选择 > 已批准的接口契约 > 具体任务建议。若发现互相冲突，记录冲突并协调，不能凭模型个人喜好隐式更改。凡未被 43 项确认的具体数值、技能名字、故事台词、文件夹和 UI 结构，都是工程建议/候选，不自动升级为用户确定要求。

## 文件清单

| 文件 | 作用 |
|---|---|
| `docs/README.md` | 文档目录索引（各子目录用途） |
| `docs/project/History_Audit.md` | 43 项历史复核、旧版冲突与未定事项 |
| `AGENTS.md` | 全部开发 Agent 的共享规则入口 |
| `CLAUDE.md` | Claude Code 精简入口（链接同一份规范） |
| `Agent.md` | 完整 Agent 开发规则、Git/版权/安全不变量 |
| `docs/design/GDD.md` | 43 项决策登记、玩法与技术规格 |
| `docs/story/Chapter_01_Story.md` | 作者固定世界真相、角色知识与主线 DAG |
| `docs/story/Chapter_01_Full_Script.md` | 新编完整逐场剧情、固定对白、分支、三结局与NPC个人事件的制作输入 |
| `docs/design/Godot_Local_Setup.md` | 本地Godot安装、导出模板、CLI和可选MCP说明 |
| `docs/story/Narrative_Audit_v4.md` | 剧情覆盖、冲突检查、未证实与待用户审阅项 |
| `docs/story/Story_Scene_Index.csv` | 剧情场景索引，43条制作状态均为SPEC_ONLY，不代表已实现 |
| `docs/project/Document_Validation.md` | 此次文档结构和JSON Schema实际静态核查记录 |
| `docs/design/Implementation_Plan.md` | 可认领的任务、依赖与交付次序 |
| `docs/design/AI_NPC_Contract.md` | 客户端/Worker/模型边界、Schema、事件验收 |
| `contracts/*.json` | 存档及 NPC 对话的 JSON Schema |
| `fixtures/*.json` | 供实现后转化为自动化用例的模拟数据 |
| `docs/art/Art_Production_Guide.md` | GPT 视觉生产、切图与像素资产质量门槛 |
| `docs/project/Agent_Handoff_Prompts.md` | Claude Code 独立开发、GPT 编剧/美术与 Codex 独立实机QA提示词 |
| `docs/design/Verification_Plan.md` | 测试证据、验收用例与发布门禁 |
| `docs/art/Asset_License_Register.md` | 资产许可台账及发布前复核事项 |
| `docs/project/Contest_QA.md` | 官网依据、35 项赛事/部署待确认 Q&A |
| `docs/project/Post_Release_WeChat_Prompt.md` | 实机截图/视频/创作手记/公众号执行提示词 |

## 外部官方信息（核查于 2026-11-12）

- 比赛专题：https://mseo-ai-inf.ms.show/ （报名 12 月 1 日 12:00、作品提交 18:00；其他索引有 10:00 显示差异，需提前报名并询问）
- Godot Web：https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html
- Workers Secrets：https://developers.cloudflare.com/workers/configuration/secrets/
- Turnstile server-side：https://developers.cloudflare.com/turnstile/get-started/server-side-validation/
- Claude Code `CLAUDE.md`：https://docs.anthropic.com/zh-CN/docs/claude-code/memory
- Codex `AGENTS.md`：https://developers.openai.com/cookbook/examples/codex/iterating-development-workflows-with-codex

## 许可证 / License

本项目**不可商用**（non-commercial only）。

- 源代码（场景、脚本、游戏数据、工具、网关、契约、测试等）：[PolyForm Noncommercial 1.0.0](LICENSE)
- 美术、音频、剧情与文档（`art_source/`、`game/assets/`、`docs/`）：[CC BY-NC 4.0](LICENSE-ASSETS.md)
- 第三方字体 `game/assets/fonts/`：SIL OFL 1.1，许可文本见 `game/assets/fonts/licenses/`
