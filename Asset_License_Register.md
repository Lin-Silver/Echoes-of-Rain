# Echoes of Rain — Asset and Dependency License Register

> **模板**，并非已取得许可或已经使用资源的证明。任何真实产物进入最终公开构建前填写且保留证据。该文件不自行选择仓库开源许可证；源码/素材是否需要全部开放待 `Contest_QA.md` 官答确认。

## 审查准则

- 每张 GPT 生成图、每条程序生成图、每个第三方字体/音效/图标/库都应有单独记录，含工具/模型名称、生成日期、输入参考图来源、修改历史、许可证与是否允许公开展示/商业使用/修改/再分发。
- 参赛公开展示和未来商用是两种用途，分别核对；仅“可以免费下载”≠“可以商用或二次分发”。
- 若参考图来自其他游戏、插画师或未授权素材，不能仅凭生成模型的重新绘制就认定原始权利风险已消失。
- 原始图、人工校准后 PNG、sprite sheet、图集导出保留关联 ID 和哈希；可将有明确授权的文件列入最终构建。
- 字体要核对网页嵌入/打包权限；音乐和音效要核对同步使用与再发行许可。
- 外部依赖记录版本/许可证/上游地址/构建使用方式，核对开源许可冲突、署名和 NOTICE。

## 待填登记表

| ID | 类别 | 文件或依赖 | 创作者/模型 | 来源 URL | 授权名称/具体版本 | 商用 | 修改 | 再分发 | 署名要求 | 证据 URL/文件 | 审查状态 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `ASSET-000` | 模板占位 | `TO_BE_REPLACED` | 待填写 | 待填写 | 未核实 | ? | ? | ? | ? | 待填写 | **不得分发** |
| `DEP-001` | 引擎 | Godot Engine 4.7.2-stable (official build `ed1daf0bf`) | Godot Engine contributors | https://godotengine.org / https://github.com/godotengine/godot | MIT (+ bundled third-party notices in engine) | 是 | 是 | 是 | 发布版需附 Godot 许可与第三方声明 | `Godot_v4.7.2-stable_win64.exe` (local, git-ignored); `--version` = 4.7.2.stable.official.ed1daf0bf | 已核对来源；发布前需附 NOTICE |
| `FONT-001` | 字体 | `game/assets/fonts/fusion-pixel-12px-proportional-zh_hans.ttf` (release 2026.10.25, sha256 `58a0ac87…12e3d6`) | TakWolf 等（Fusion Pixel Font；含 Ark Pixel、Cubic 11、Galmuri 字形） | https://github.com/TakWolf/fusion-pixel-font/releases/tag/2026.10.25 | SIL OFL 1.1（各上游字形均为 OFL 1.1） | 是 | 是（改名限制见 OFL） | 是（不可单独售卖字体） | 随附 OFL 文本 | `game/assets/fonts/licenses/*.txt` | 已核对许可文件；用户 2026-11-14 批准使用 |
| `ART-TMP-001` | 临时美术 | `game/assets/placeholder/*.png` | 项目程序生成（`tools/gen_placeholders.py`） | 本仓库 | 项目自有 | — | — | — | — | `game/assets/placeholder/PLACEHOLDER_README.txt` | **临时占位，正式版必须替换，不得当作成品美术** |

## 发版门禁

- [ ] 最终构建素材与本台账逐项对应。
- [ ] 未核实授权的文件已经删除/替换/获得正式授权。
- [ ] 必需署名与 NOTICE 已纳入可发现的游戏说明或源码文档。
- [ ] 参赛规则、华硕许可适用范围与开源边界经官方答复核对。
- [ ] GPT 概念图、临时占位图和真实游戏截图严格区分。

**严禁**将「模型能生成」「公开平台上找得到」「他人游戏也用了」当作授权依据。
