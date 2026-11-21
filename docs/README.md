# 文档目录

根目录只保留 Agent 入口：`README.md`、`AGENTS.md`、`CLAUDE.md`、`Agent.md`。其余文档按用途放在以下子目录。

| 目录 | 内容 |
|---|---|
| `design/` | 玩法与技术规格：`GDD.md`、`Implementation_Plan.md`、`AI_NPC_Contract.md`、`Verification_Plan.md`、`Godot_Local_Setup.md` |
| `story/` | 剧情：`Chapter_01_Story.md`（剧情圣经）、`Chapter_01_Full_Script.md`（逐场剧本）、`Narrative_Audit_v4.md`、`Story_Scene_Index.csv` |
| `art/` | 美术/音频规范与交付：`Art_Production_Guide.md`、`Asset_License_Register.md`、`Art_Audio_Production_List.md`、`Animation_Integration_Spec.md`、`Art_Delivery_Report_*.md` |
| `project/` | 项目管理与对外事项：`Dev_Progress_Ledger.md`、`Agent_Handoff_Prompts.md`、`Contest_QA.md`、`History_Audit.md`、`Document_Validation.md`、`Solo_Development_ChangeLog.md`、`Post_Release_WeChat_Prompt.md` |
| `prompts/` | 每轮下发的提示词：`Claude_Code_Next_Prompt_Round_*.md`、`Codex_*_Prompt*.md` |
| `qa/` | 独立审查与试玩：`Round_*_Independent_QA.md`、`Claude_Code_Review_*.md`、`Playtest_Chapter1.md`、[真实 AI 浏览器通关记录](qa/Real_AI_Browser_QA_20261120.md) |
| `progress/` | 每轮开发进度报告：`Round_*_Progress.md`、`Round_18_Audio.md` |

旧文档里只写文件名（如 `GDD.md`）的引用仍指同一文件，按上表找对应目录即可。新的美术交付报告放 `art/`，新一轮的进度/QA/提示词分别放 `progress/`、`qa/`、`prompts/`。

项目根目录的 `build/` 存放 Git 忽略的本地生成物。`build/playtest-web/` 是试玩器读取的构建，`build/evidence/` 收录新一轮 QA 截图、测量和复现存档，`build/test-logs/` 保存运行日志。已归档的测试沙盒位于 `build/archive/test-runs/`，其中 `moved-directories.txt` 可查原路径。旧报告直接引用的生成目录保留原路径。
