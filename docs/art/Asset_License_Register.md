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

## 第 0 批美术登记 · 2026-11-18

以下文件使用项目自己的文字设定与数据。SHA-256 按 Git 中的原始字节核对。JSON 使用 LF 行尾。未使用第三方图片。用户接受用内置工具名称和生成文件 ID 追溯生成记录，并注明后端模型版本未披露。

- **P · 项目原创网格制图或项目内数据。** 公开展示、随游戏商用、修改及游戏包再分发可由项目权利方授权，发布时按活动要求如实披露 AI 辅助。源素材单独再分发及对第三方开放许可须由项目权利方决定。
- **T · 含 OpenAI 内置图像生成输出。** OpenAI 与用户之间的输出归属以约定及适用法律为限。公开展示、随游戏商用及再分发以适用条款、第三方权利与活动规则为条件。公开展示由项目方复核、署项目方名称并显著标注 AI 生成。源图单独再授权由项目方决定。[OpenAI 使用条款（2026-01-01 生效）](https://openai.com/policies/row-terms-of-use/) · [分享与发布政策](https://openai.com/policies/sharing-publication-policy/)

| ID | 文件 | 创作工具 | 提示词或参考 | 编辑 | SHA-256 | 展示／商用／再分发 |
|---|---|---|---|---|---|---|
| ART-B0-01 | `game/assets/art/backgrounds/town_far.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [提示词 town_far](Art_Delivery_Report_0.md#town_far) · 生成 ID `3861b0b4-22be-4b3c-843d-18a7488e9e41` | 最近邻调整至 1920×1080、限色、边带重绘、Alpha 二值化 | `290d35e938d9f5cbd3b0e01e7bfcf378e2bcb524783c67c9237ef61f8ea9d4bf` | T |
| ART-B0-02 | `game/assets/art/backgrounds/town_mid.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [提示词 town_mid](Art_Delivery_Report_0.md#town_mid) · 生成 ID `0a3f09ad-e220-440a-af7d-c721a5a140fa` | 最近邻调整至 1920×1080、限色、边带重绘、Alpha 二值化、下移 80 像素并调暖窗灯 | `b733b140e8bcbafca418e5b559522be59ed47802b53f4eb1ea462bf4fee4f958` | T |
| ART-B0-03 | `game/assets/art/sprites/lian_warrior/attack_1.png` | Codex + Pillow 10.1.0 | Art Guide §1；制作清单 C1；动画规格 §1–1.1；首段连击和走速常量 | 重画从后脑至腰带的银灰发束及动作拖尾，保留原帧规格 | `d70e52e8c27aa6c3a243ab75046279731a331e37a86f7ba5b6596230fd34dd8b` | P |
| ART-B0-04 | `game/assets/art/sprites/lian_warrior/idle.png` | Codex + Pillow 10.1.0 | Art Guide §1；制作清单 C1；动画规格 §1–1.1；首段连击和走速常量 | 重画从后脑至腰带的银灰发束及动作拖尾，保留原帧规格 | `183c2fae4b01633e882b421e5872b2a7b8d7f49c4fd6682ca7c47cf426398d1e` | P |
| ART-B0-05 | `game/assets/art/sprites/lian_warrior/manifest.json` | Codex | Art Guide §1；制作清单 C1；动画规格 §1–1.1；首段连击和走速常量 | 记录世界帧尺寸、密度、帧数、时序与事件帧 | `de018d51394dd45edd5709e572c229a1bb0d92f7f4aa21598dd36094c6371c3e` | P |
| ART-B0-06 | `game/assets/art/sprites/lian_warrior/run.png` | Codex + Pillow 10.1.0 | Art Guide §1；制作清单 C1；动画规格 §1–1.1；首段连击和走速常量 | 重画从后脑至腰带的银灰发束及动作拖尾，保留原帧规格 | `9bc75a61b1180a6d31a8d3254e300f35c6b58d6c84eb704946f7193d7d81e727` | P |
| ART-B0-07 | `game/assets/art/sprites/rain_wolf/manifest.json` | Codex | 制作清单 E1；动画规格 §2；RainWolf.configure 与 Enemy._start_attack | 记录世界帧尺寸、密度、帧数、时序与事件帧 | `d888a50ce6151245a1196b110582b71c0e6a7094ced1527dba4198d2c2e45508` | P |
| ART-B0-08 | `game/assets/art/sprites/rain_wolf/pounce.png` | Codex + Pillow 10.1.0 | 制作清单 E1；动画规格 §2；RainWolf.configure 与 Enemy._start_attack | 逐帧绘制压低重心、露齿与起扑，分层和校准脚底 | `1e7d0cd45541ad1d535582e9d42a5986c1d3bff8eb2251fae8d1efcf5e766aba` | P |
| ART-B0-09 | `game/assets/art/sprites/rain_wolf/telegraph.png` | Codex + Pillow 10.1.0 | 制作清单 E1；动画规格 §2；RainWolf.configure 与 Enemy._start_attack | 重画下伏前胸、后躯、贴耳及绷直尾部，保留原帧规格 | `bf5c68b96aded66363273df50c1f23c02eae5e4df06c33cb2b4baa2ddadb5007` | P |
| ART-B0-10 | `game/assets/art/tiles/tiles_town.json` | Codex + Pillow 10.1.0 | 制作清单 §0、§3 S1；Art Guide §1；town.json | 逐格登记 22 个用途与 10 个留空格 | `32fd6d8aa170b85680b9d504edafc62a9a8b6ac140b336dfc0a2932b403ca08d` | P |
| ART-B0-11 | `game/assets/art/tiles/town.png` | Codex + Pillow 10.1.0 | 制作清单 §0、§3 S1；Art Guide §1；town.json | 按 64×64 网格绘制湿石、木板和嵌块 | `0ff6c444d006500ccbbe8bc5e0caaefe0aab71aeed8f09a0798151763a682fe3` | P |
| ART-B0-12 | `art_source/backgrounds/town_far.ora` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [提示词 town_far](Art_Delivery_Report_0.md#town_far) · 生成 ID `3861b0b4-22be-4b3c-843d-18a7488e9e41` | 最近邻调整至 1920×1080、限色、边带重绘、Alpha 二值化、存为两层 OpenRaster | `443b98badd674afef37253c7315ff761646666c60e15cc9d22421368047ad299` | T |
| ART-B0-13 | `art_source/backgrounds/town_far_original.png` | OpenAI 内置 image_gen（模型版本未披露） | [提示词 town_far](Art_Delivery_Report_0.md#town_far) · 生成 ID `3861b0b4-22be-4b3c-843d-18a7488e9e41` | 内置模式生成原图，原样保存 | `1ddad4c63194da71a09495598f269e8a34b667fbea5afc76bb31baa26d27d6c8` | T |
| ART-B0-14 | `art_source/backgrounds/town_mid.ora` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [提示词 town_mid](Art_Delivery_Report_0.md#town_mid) · 生成 ID `0a3f09ad-e220-440a-af7d-c721a5a140fa` | 最近邻调整至 1920×1080、限色、边带重绘、Alpha 二值化、下移 80 像素并调暖窗灯、存为两层 OpenRaster | `e22113c80037442ffd3e6aaa3b48aad16e6934a080501519da84abaae19ecc77` | T |
| ART-B0-15 | `art_source/backgrounds/town_mid_original.png` | OpenAI 内置 image_gen（模型版本未披露） | [提示词 town_mid](Art_Delivery_Report_0.md#town_mid) · 生成 ID `0a3f09ad-e220-440a-af7d-c721a5a140fa` | 内置模式生成原图，原样保存 | `e387881a475afdcbb447698037d02ebfdc298d4b0df34d7594853a1a998fc6aa` | T |
| ART-B0-16 | `art_source/concept/lian_turnaround.png` | OpenAI 内置 image_gen（模型版本未披露） | [提示词 lian_turnaround](Art_Delivery_Report_0.md#lian_turnaround) · 生成 ID `ed55d8c4-5ac5-4cab-aee1-27a9ad8448ae` | 内置模式生成原图，原样保存 | `88a36280a7aa272c6f9ef5c762bac40a76d8f9c8e5cec0228c047b7868e00338` | T |
| ART-B0-17 | `art_source/concept/ling_a.png` | OpenAI 内置 image_gen（模型版本未披露） | [提示词 ling_a](Art_Delivery_Report_0.md#ling_a) · 生成 ID `5e610cad-c676-4893-84d9-2a5fc6f0d9f0` | 内置模式生成原图，原样保存 | `e169132b5dc04e8de2943bfe393c5da82fa4d6c2283e9c7eec08e9ed3a6ef0df` | T |
| ART-B0-18 | `art_source/concept/ling_b.png` | OpenAI 内置 image_gen（模型版本未披露） | [提示词 ling_b](Art_Delivery_Report_0.md#ling_b) · 生成 ID `cb579fe8-42d5-4300-b737-bcb9715722b5` | 内置模式生成原图，原样保存 | `2b161d01c1c62273fc6357f95a6c307cf23408e7d44840f6816eccefe8bb9b77` | T |
| ART-B0-19 | `art_source/sprites/lian_warrior/attack_1.ora` | Codex + Pillow 10.1.0 | Art Guide §1；制作清单 C1；动画规格 §1–1.1；首段连击和走速常量 | 重画从后脑至腰带的银灰发束及动作拖尾，保留原帧规格 | `7ff92177838ddaae14c7c1804f63e9b0c7a1439a7139bba677a5cc05e43c10b2` | P |
| ART-B0-20 | `art_source/sprites/lian_warrior/idle.ora` | Codex + Pillow 10.1.0 | Art Guide §1；制作清单 C1；动画规格 §1–1.1；首段连击和走速常量 | 重画从后脑至腰带的银灰发束及动作拖尾，保留原帧规格 | `e8cf7d514e6aca0fa91e41acb91d9959207c4f9db08ca9f9e3a47c83705ede35` | P |
| ART-B0-21 | `art_source/sprites/lian_warrior/run.ora` | Codex + Pillow 10.1.0 | Art Guide §1；制作清单 C1；动画规格 §1–1.1；首段连击和走速常量 | 重画从后脑至腰带的银灰发束及动作拖尾，保留原帧规格 | `f9bd1a42bf8bde50e0b23fa2b2963ff09c12db7a45968bf4f9565342effc4145` | P |
| ART-B0-22 | `art_source/sprites/rain_wolf/pounce.ora` | Codex + Pillow 10.1.0 | 制作清单 E1；动画规格 §2；RainWolf.configure 与 Enemy._start_attack | 逐帧绘制压低重心、露齿与起扑，分层和校准脚底 | `354114ea21df80cf1ade37b03d1cd6321e180e42baeeb4679f32d7ad941709e2` | P |
| ART-B0-23 | `art_source/sprites/rain_wolf/telegraph.ora` | Codex + Pillow 10.1.0 | 制作清单 E1；动画规格 §2；RainWolf.configure 与 Enemy._start_attack | 重画下伏前胸、后躯、贴耳及绷直尾部，保留原帧规格 | `2e753148d3e306796517468fc62c9dfedfdb20a6572a011ad83b7414c6316a33` | P |
| ART-B0-24 | `art_source/tiles/town.ora` | Codex + Pillow 10.1.0 | 制作清单 §0、§3 S1；Art Guide §1；town.json | 按 64×64 网格绘制湿石、木板和嵌块 | `6a13e6564f5974513feb6d4f260a239864d5e1b53f5d9853ec0d5d276d6c5cd2` | P |
| ART-B0-25 | `build/art-preview/lian_warrior/contact_sheet.png` | Pillow 10.1.0 | 本批 C1/E1 帧条与 manifest、动画规格 §1–§3 | 按源像素切帧，合成接触表或叠加判定框 | `9a7c9e8ad76723f82d32c95c89fc3c00eba2ca1da18ffe2bb7d3c5c45ca579b7` | P |
| ART-B0-26 | `build/art-preview/lian_warrior/contact_sheet_boxes.png` | Pillow 10.1.0 | 本批 C1/E1 帧条与 manifest、动画规格 §1–§3 | 按源像素切帧，合成接触表或叠加判定框 | `e0ff11c5975d92e9061d8046b350d47cd760905bfe3f3ec7fd52c41a429acbdc` | P |
| ART-B0-27 | `build/art-preview/lian_warrior/idle_source_overlay.png` | Pillow 10.1.0 | 本批 C1/E1 帧条与 manifest、动画规格 §1–§3 | 按源像素切帧，合成接触表或叠加判定框 | `b968de88bdac7897c9dfb14827fe6cb37884552b94d1c06f9d1fcbc23313ac89` | P |
| ART-B0-28 | `build/art-preview/lian_warrior/run_source_overlay.png` | Pillow 10.1.0 | 本批 C1/E1 帧条与 manifest、动画规格 §1–§3 | 按源像素切帧，合成接触表或叠加判定框 | `8f44c252776cebe7834c94ab19af6212cf64ded2bcbf4d5fea806b8916d610aa` | P |
| ART-B0-29 | `build/art-preview/lian_warrior/attack_1_source_overlay.png` | Pillow 10.1.0 | 本批 C1/E1 帧条与 manifest、动画规格 §1–§3 | 按源像素切帧，合成接触表或叠加判定框 | `e990ed212858aa9407076816ef7f12f66d242a4de14bc9bc93b53b3a8e1b8ca5` | P |
| ART-B0-30 | `build/art-preview/rain_wolf/contact_sheet.png` | Pillow 10.1.0 | 本批 C1/E1 帧条与 manifest、动画规格 §1–§3 | 按源像素切帧，合成接触表或叠加判定框 | `410cacd31a893b15780c93aa720a23d782e40924bd6a321141520c3d9238c15e` | P |
| ART-B0-31 | `build/art-preview/rain_wolf/contact_sheet_boxes.png` | Pillow 10.1.0 | 本批 C1/E1 帧条与 manifest、动画规格 §1–§3 | 按源像素切帧，合成接触表或叠加判定框 | `57825b192e3c4bad35f203afe4f94325a00b9fd8b9fe37a08e89cee052be1fca` | P |
| ART-B0-32 | `build/art-preview/rain_wolf/telegraph_source_overlay.png` | Pillow 10.1.0 | 本批 C1/E1 帧条与 manifest、动画规格 §1–§3 | 按源像素切帧，合成接触表或叠加判定框 | `30d1b44bd632c098f244d5d75619f289d14222e4f513bcf3e96225b21e11a21f` | P |
| ART-B0-33 | `build/art-preview/rain_wolf/pounce_source_overlay.png` | Pillow 10.1.0 | 本批 C1/E1 帧条与 manifest、动画规格 §1–§3 | 按源像素切帧，合成接触表或叠加判定框 | `e1743a04bb9a4832bb0febbbd5621e18228f1c81296c41d9a9720f8118ea7bac` | P |
| ART-B0-34 | `build/art-preview/town_far_wrap.png` | Pillow 10.1.0 | 本批 S2/S3，合成图另含 S1/C1 | 首尾拼接、图层合成或静态试排 | `25fcb54b4a87f5b0a4b7c69d4d939c593b4d57467d445fdbbe5b26fbe3e2e5a7` | T |
| ART-B0-35 | `build/art-preview/town_mid_wrap.png` | Pillow 10.1.0 | 本批 S2/S3，合成图另含 S1/C1 | 首尾拼接、图层合成或静态试排 | `8986939643568cb5a1447436e4477bcc2d9e25f0a3bf6ed7f3eee001eb21bcdd` | T |
| ART-B0-36 | `build/art-preview/town_tiles_ground_3x3.png` | Pillow 10.1.0 | 本批 S1 瓦片 | 九格组合、最近邻放大 | `5827366ce9baf7ef85d4bb7f285482b4c8933c1e75bdfad6cdc1aeac626f7b29` | P |
| ART-B0-37 | `build/art-preview/town_tiles_plank_3x3.png` | Pillow 10.1.0 | 本批 S1 瓦片 | 九格组合、最近邻放大 | `c0ed898ce380f88cb9f9936acde1aa8cf08be3e247133e047b575b4a0fd1415f` | P |
| ART-B0-38 | `build/art-preview/town_layer_composite.png` | Pillow 10.1.0 | 本批 S2/S3，合成图另含 S1/C1 | 首尾拼接、图层合成或静态试排 | `89e722903605e2f2fe7511a1dbcbcc09ddf0e0bcb9564dd8628224cce76f896a` | T |
| ART-B0-39 | `build/art-preview/town_visual_test_fit.png` | Pillow 10.1.0 | 本批 S2/S3，合成图另含 S1/C1 | 首尾拼接、图层合成或静态试排 | `87c2076aa3488cf947934ead63d8e79af62f5181012ea4c1149da912ebce3c84` | T |

<!-- audio-rows:start -->
## 音频登记 · 2026-11-18

以下 200 个音频文件全部由本仓库 `tools/audio/` 的代码合成（`build_all.py` 调用 `synth.py`、`sfx.py`、`ambience.py`、`music.py`），代码、旋律与和弦由 Claude Code（AI 编程助手）为本项目编写，属 AI 辅助创作，发布时按活动要求如实披露。**没有使用任何录音、采样、音色库、第三方音乐或音频生成模型；** 声音是代码运行时逐采样计算出来的。每个声音的随机种子取自其 ID 的 CRC32，可重复生成。工具：Python 3.10.11 · numpy 2.2.6 · scipy 1.15.3 · FFmpeg n6.1.1 libvorbis。不模仿任何现有游戏或作品的曲目。

- **P · 项目原创。** 公开展示、随游戏商用、修改及游戏包再分发可由项目权利方授权；音频单独再分发或对第三方开放许可须由项目权利方决定。
- **未做：** 人工试听验收（是否好听、平衡是否合适、预警是否易辨）尚未完成，见 `build/audio-preview/index.html`。

| ID | 文件 | 创作工具 | 生成方式 | 编辑 | SHA-256 | 展示／商用／再分发 |
|---|---|---|---|---|---|---|
| AUD-001 | `game/assets/audio/music/archive.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `music.py` 曲目 `archive`（手写和弦进行与旋律） | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `b088afd0cfb062dbf5e383ce6213152f3fa3de4a873f00427c77405738528566` | P |
| AUD-002 | `game/assets/audio/music/boss_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `music.py` 曲目 `boss_1`（手写和弦进行与旋律） | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `e3ed74fde1cedfc38e2898a795987e970ea5f3e42542c7def755afec3cccc681` | P |
| AUD-003 | `game/assets/audio/music/boss_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `music.py` 曲目 `boss_2`（手写和弦进行与旋律） | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `aa72675612abb344007770a1ec024cbfbc8140b254993825280f62cbf65c0ca6` | P |
| AUD-004 | `game/assets/audio/music/boss_3.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `music.py` 曲目 `boss_3`（手写和弦进行与旋律） | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `496685a318ef0a41ec84bc97b5624135f381ba856776d6f11bcf45462b926a1e` | P |
| AUD-005 | `game/assets/audio/music/dream.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `music.py` 曲目 `dream`（手写和弦进行与旋律） | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `a9df3e5623ca949bcdb99a1898418f92dee0c318bf7f12bb1b7fa7d136069a39` | P |
| AUD-006 | `game/assets/audio/music/emotion.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `music.py` 曲目 `emotion`（手写和弦进行与旋律） | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `c765afb5601cb2e25707acbc884ee1d7bd6291e33901b942a4835291a9743476` | P |
| AUD-007 | `game/assets/audio/music/epilogue.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `music.py` 曲目 `epilogue`（手写和弦进行与旋律） | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `7224b2549e38006634117d343b98b4dfa44c0e3489c7c675b995feb8f08f222f` | P |
| AUD-008 | `game/assets/audio/music/forest.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `music.py` 曲目 `forest`（手写和弦进行与旋律） | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `ce41352e38e370c112e73040e14b0a833db46b5082401c9b94d44881c63595cf` | P |
| AUD-009 | `game/assets/audio/music/forest_combat.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `music.py` 曲目 `forest_combat`（手写和弦进行与旋律） | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `736711097a144b89d3a49d7869bd631a2ff6f79dc3bd2c6fe9bd243d78d90f08` | P |
| AUD-010 | `game/assets/audio/music/mine.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `music.py` 曲目 `mine`（手写和弦进行与旋律） | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `9d8113a7b9906e80393f7f8a94f94cc55736c1e72d81826cc442b39b337431a2` | P |
| AUD-011 | `game/assets/audio/music/mine_combat.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `music.py` 曲目 `mine_combat`（手写和弦进行与旋律） | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `724f4a6a7533e024080cb9aba62c5854483d866e9c38ffb8ce0312d832f0d867` | P |
| AUD-012 | `game/assets/audio/music/title.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `music.py` 曲目 `title`（手写和弦进行与旋律） | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `f70f9486e623c3e06f05e6498d719cd5804c7cfb9aff6be2c79a2e1ae203c2fb` | P |
| AUD-013 | `game/assets/audio/music/tower.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `music.py` 曲目 `tower`（手写和弦进行与旋律） | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `ba24eff295b055c507e29d1268aa2b129f0a5d7f772b3b4fa8310cb9d3cc2063` | P |
| AUD-014 | `game/assets/audio/music/tower_combat.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `music.py` 曲目 `tower_combat`（手写和弦进行与旋律） | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `8d11e50d3a705eb9eb529ba9c038ea0edce86799854c95e4359ac09739e46f94` | P |
| AUD-015 | `game/assets/audio/music/town.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `music.py` 曲目 `town`（手写和弦进行与旋律） | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `41cd18e34e57a9379c1582cfabcf7ec545e082376500ae9374ae998410700009` | P |
| AUD-016 | `game/assets/audio/music/victory.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `music.py` 曲目 `victory`（手写和弦进行与旋律） | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `3c9418f29221875b51f201ac7b28c648d5a0a3e5697fa9915638041e63044a5f` | P |
| AUD-017 | `game/assets/audio/ambience/archive.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `ambience.py` 环境声 `archive` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `04f12128f461ad72a4c5e1a52460f551feb31dd7e042d3e5f52d3bba443d5fb8` | P |
| AUD-018 | `game/assets/audio/ambience/core_hum.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `ambience.py` 环境声 `core_hum` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `ec43b7680a76f7935a083f9de91edfa2f8ca6dbb4152d2bea57cd91480fdeeff` | P |
| AUD-019 | `game/assets/audio/ambience/dream.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `ambience.py` 环境声 `dream` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `b0d9ca8a9e750e7bb30351d367a35450188b67c402b458eebb8779c0b419ed5d` | P |
| AUD-020 | `game/assets/audio/ambience/forest.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `ambience.py` 环境声 `forest` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `86acc52772a5fb232f928dbf231a320ae8befa49ecd37839c55c3adc603fb5b1` | P |
| AUD-021 | `game/assets/audio/ambience/mine.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `ambience.py` 环境声 `mine` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `4cd35461d2793379ce5bfee6f5872c6b344db40182ec99af689d0433a19b06fa` | P |
| AUD-022 | `game/assets/audio/ambience/rain_heavy.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `ambience.py` 环境声 `rain_heavy` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `2e06544abc0ff5bbe009cb70f12abd49b94cbe39229c5ff6775093358b5f913a` | P |
| AUD-023 | `game/assets/audio/ambience/rain_indoor.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `ambience.py` 环境声 `rain_indoor` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `261ca34e78cb9fad059251cf440f1882b19f569ee8d43436d2264cad73ab794f` | P |
| AUD-024 | `game/assets/audio/ambience/rain_light.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `ambience.py` 环境声 `rain_light` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `ad77f254ea2926e5c9c740ebf238ecd50f43fb9c5cf7bc2c3b13836273617ae0` | P |
| AUD-025 | `game/assets/audio/ambience/rain_water.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `ambience.py` 环境声 `rain_water` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `8b1685e254a75e7f55a53c153d9eb7161a08c1e2ef5e2ba88b1575e740df4e19` | P |
| AUD-026 | `game/assets/audio/ambience/tower_machine.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `ambience.py` 环境声 `tower_machine` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `c6757a56ecae7566ea881fb5c1e23df697b3c03c6ee112a6963fb7aa79c5ed4f` | P |
| AUD-027 | `game/assets/audio/sfx/ai_cancel.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `ai_cancel` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `134c6fc97d6130f3dff8669362ea074103e84faa05d67c66d0fb184a5c7aabe4` | P |
| AUD-028 | `game/assets/audio/sfx/ai_wait.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `ai_wait` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `d6ab2a4a94da667805daab8921ee68d1a695219c318df88b64eccec3241a862f` | P |
| AUD-029 | `game/assets/audio/sfx/anchor.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `anchor` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `5b22777172d49931339ca8599f3818e9191a58cbae6e599bca0a3e3c0e312a18` | P |
| AUD-030 | `game/assets/audio/sfx/bell_distant_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `bell_distant` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `51664be6ced6020dc30f25a6c9a508ab9acb0436640e8157064f409acff80f44` | P |
| AUD-031 | `game/assets/audio/sfx/bell_distant_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `bell_distant` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `c34246c7dbb75968b98f6b4cbe149ce6dc113bbc6fdc243a8f2d4daa7e504761` | P |
| AUD-032 | `game/assets/audio/sfx/block_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `block` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `855a7d6824f983d494d45549ecdee7cd8b28891e4cd4c54e8ff7afdf82d45800` | P |
| AUD-033 | `game/assets/audio/sfx/block_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `block` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `2d0ba7831bf698ba0e199a3b1ef2f922aa8ca5496335bc3efc3c7dbcc611cf53` | P |
| AUD-034 | `game/assets/audio/sfx/boss_act_crystals.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `boss_act_crystals` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `d179644976a777ab9f855f067e0ab76da7a1c31b91c4c455ffe505d1ee4c1bea` | P |
| AUD-035 | `game/assets/audio/sfx/boss_act_echo.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `boss_act_echo` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `0f36a081611d94202d3817659bbe5bee07f02cad1f1b7e439507be422453fe80` | P |
| AUD-036 | `game/assets/audio/sfx/boss_act_ripple.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `boss_act_ripple` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `a0bf50b4037999c851279e2af7bda1b84e02b21d2b1f7f0ce844035b46a98eed` | P |
| AUD-037 | `game/assets/audio/sfx/boss_act_slam.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `boss_act_slam` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `94670256d0365dfbd09d8eae2205be33eae71f9d4afd984690e9c0ed806c5c79` | P |
| AUD-038 | `game/assets/audio/sfx/boss_act_sweep.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `boss_act_sweep` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `68385bdc5b6952c2cde1da8b5128e1c7f25d352b14144b152fa8bdcc28975f37` | P |
| AUD-039 | `game/assets/audio/sfx/boss_defeat.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `boss_defeat` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `019de40aed96e69b8da2846c6db096f0734d2c4647b64a525e25605981396c7f` | P |
| AUD-040 | `game/assets/audio/sfx/boss_exposed.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `boss_exposed` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `9c61022a29113e941c74d689da5fa10ce9899fd2eace8824ce96903b6b571f6a` | P |
| AUD-041 | `game/assets/audio/sfx/boss_hit_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `boss_hit` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `c730977ebbd6ad07cd55a0cb088b17abe96245a14d098acaa7cff625cf0eabb5` | P |
| AUD-042 | `game/assets/audio/sfx/boss_hit_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `boss_hit` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `4a1ee1c70095656983a1a1f1201da5191c92a3278cf7a88e52d451e093d4c4cb` | P |
| AUD-043 | `game/assets/audio/sfx/boss_hit_3.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `boss_hit` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `6ae2987dc1c8a25018b86444dba8b554f4d58aa13eea0c3d3c21de414923e1dd` | P |
| AUD-044 | `game/assets/audio/sfx/boss_phase.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `boss_phase` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `73dc3adced3cb36caba6fe3c526dfab17018195a225b30a45babbfea5aff00df` | P |
| AUD-045 | `game/assets/audio/sfx/boss_wake.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `boss_wake` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `b69f0a35f2d1517768342b2e161e87ab947244464943e6d7f1362679f0e00c28` | P |
| AUD-046 | `game/assets/audio/sfx/boss_warn_crystals.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `boss_warn_crystals` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `c548eb853301bc6a94604d727e0854824f56f0362b512044dc1763f70eaad774` | P |
| AUD-047 | `game/assets/audio/sfx/boss_warn_echo.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `boss_warn_echo` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `fffbe46e323bf2f455490a41017c734834fd0f7d7f60c01c5b2e1ea957ded9c5` | P |
| AUD-048 | `game/assets/audio/sfx/boss_warn_ripple.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `boss_warn_ripple` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `84b12e9cf29d6fb850dfe0064e1bfc2e57a2433e83042ca325e880d885e78e7a` | P |
| AUD-049 | `game/assets/audio/sfx/boss_warn_slam.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `boss_warn_slam` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `6ebab2935c7bba5ec347c7afba1be95687b2fcbc746719d90862c69b8036f120` | P |
| AUD-050 | `game/assets/audio/sfx/boss_warn_sweep.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `boss_warn_sweep` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `059875d779345c29befb2f646d4bc8ba4f55b751360433ec98d778bb44fd824e` | P |
| AUD-051 | `game/assets/audio/sfx/cabinet.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `cabinet` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `719eb2fa3de8313624d93e1332a97a2c462a887d787a48f07fee9fde4ea767f7` | P |
| AUD-052 | `game/assets/audio/sfx/cast_bolt_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `cast_bolt` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `beb4c32f3b0076a19a0f32003ea68429d3b1818b7de3dc86c0c9bac327cc03bf` | P |
| AUD-053 | `game/assets/audio/sfx/cast_bolt_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `cast_bolt` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `a7e0ba1effeac1fb152692f81f813c471bf42fe3d199e0a8ca3a5659307ed80d` | P |
| AUD-054 | `game/assets/audio/sfx/cast_charge.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `cast_charge` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `71662c347b9fb90d18d6b04e9b865017017f60b3ad1c8c93875bcabdcb362d6a` | P |
| AUD-055 | `game/assets/audio/sfx/cast_charged.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `cast_charged` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `d173ded5fb9508e8b6176a360c769e80eb2171cc2f4b0e5e696aeb5c96df2ef3` | P |
| AUD-056 | `game/assets/audio/sfx/charge_full.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `charge_full` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `2fa049f583cffb867fff785b6a699d50d2fde62a1712f1e89851a8f3fce10538` | P |
| AUD-057 | `game/assets/audio/sfx/checkpoint.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `checkpoint` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `1354f8ac83fac7961164e4440a9c79073855726a514b9173e117d8afdb918566` | P |
| AUD-058 | `game/assets/audio/sfx/chest_open.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `chest_open` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `6c00a866cb8c14790ea9bfec7e7a785ff38194bbf0d56f86b049bc9fd397f725` | P |
| AUD-059 | `game/assets/audio/sfx/coin_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `coin` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `004dfd2fd25ceb81011d29247cada7da4505b6cecbe85a2a04e96dc6c96188a7` | P |
| AUD-060 | `game/assets/audio/sfx/coin_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `coin` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `d8b8f9c5af210fae48c289cb16d7df2f3e3c62990f752b5f1c834e7bad7f62c9` | P |
| AUD-061 | `game/assets/audio/sfx/console_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `console` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `1f48dcbed016807988530dc2108d968b01504ac5cc34d4c47f2195553d4ad732` | P |
| AUD-062 | `game/assets/audio/sfx/console_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `console` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `bf5927fdb840fb1ae436f2e0e77e836c0aeba75c2849ac68e1ae01c0d08f401b` | P |
| AUD-063 | `game/assets/audio/sfx/construct_attack.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `construct_attack` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `56fe9598ada7d00fbfd7d51e31a020d0e47f6f5da80a9c74a2a9750ab2927c1f` | P |
| AUD-064 | `game/assets/audio/sfx/construct_death.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `construct_death` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `020de99551927b9efb8e0b1b7a46642ec11c794ae3f7468e87a9b0946c62b9ef` | P |
| AUD-065 | `game/assets/audio/sfx/construct_warn.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `construct_warn` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `82ece7bc7f5e9dcde7b0412b0a0261f66847d1c18a0b360c5f31d05293a1b724` | P |
| AUD-066 | `game/assets/audio/sfx/death.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `death` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `e85473b1700a2c9366a0a8ef9362940ec79f3924303c6f4e4eccad67d638574a` | P |
| AUD-067 | `game/assets/audio/sfx/desk.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `desk` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `8fabb55e378256aa2244e6e887147a5eeb3eeda4cba73e64eab7343a66886151` | P |
| AUD-068 | `game/assets/audio/sfx/dodge_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `dodge` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `6549a8f9d0a773456478bf18fd6c2133d9c869a31bc857c7b2cbfeea04a103cf` | P |
| AUD-069 | `game/assets/audio/sfx/dodge_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `dodge` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `7fb3b159559b26a741279d01ac12d5a205d73ae0c1b8709393282b5e09afbb71` | P |
| AUD-070 | `game/assets/audio/sfx/door_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `door` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `ed6222554e522ab36a8baef3e1f166f88f936cbf6fd5ad2424b2275c1fe0d82f` | P |
| AUD-071 | `game/assets/audio/sfx/door_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `door` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `b96a9f95fd5208bbbf86e539e41b68b8659a20b68d7350fe5b3484cc01ae9e74` | P |
| AUD-072 | `game/assets/audio/sfx/dummy_hit_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `dummy_hit` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `1e1374f9869ed4922b3d4623e3c8fc7aeb333a9d405b58d643f06b055b147210` | P |
| AUD-073 | `game/assets/audio/sfx/dummy_hit_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `dummy_hit` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `db6b0933ffb937857cc7165a63a23ec95f8645cc447010f571e8b70b13f6af99` | P |
| AUD-074 | `game/assets/audio/sfx/echo_attack.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `echo_attack` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `a7c7cb8bd64a512d9bd58b803070afb51390010b170ecf0e89332214847805aa` | P |
| AUD-075 | `game/assets/audio/sfx/echo_death.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `echo_death` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `df9af9208a97bf129aab26ac950241ccb2533c37a3f551be88ac6a0cbedbda6e` | P |
| AUD-076 | `game/assets/audio/sfx/echo_warn.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `echo_warn` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `ec22cccb43e51d470a22a8f0d2d22d43845440c67d766cd7f43af0850146495b` | P |
| AUD-077 | `game/assets/audio/sfx/enemy_stagger.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `enemy_stagger` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `6c55c837cae801cf2a45a335adc0f8fc66a276c900433a3d724e84f55505882a` | P |
| AUD-078 | `game/assets/audio/sfx/fire_cast_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `fire_cast` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `397a832d515f8feaae07d84ab31deda85f316081e7429bd507d5220dafdacb9a` | P |
| AUD-079 | `game/assets/audio/sfx/fire_cast_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `fire_cast` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `37361775ac2c939579653d435d98b6a71599ffc6e03326e0c4d93db5f1843aff` | P |
| AUD-080 | `game/assets/audio/sfx/fire_hit_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `fire_hit` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `c899ae4e732cca18378e8f0bd83c85ff09c504c1ee0b85c723901f563de4d660` | P |
| AUD-081 | `game/assets/audio/sfx/fire_hit_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `fire_hit` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `cc833225da9a9c4dbeb8cc7cfe655a2949c27d8902816ba310c8a10d1c77aa45` | P |
| AUD-082 | `game/assets/audio/sfx/frost_cast_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `frost_cast` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `c31d38bd520abdf3fa733758d46d75c851e39fac5cab5ad625ea24c609a4120e` | P |
| AUD-083 | `game/assets/audio/sfx/frost_cast_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `frost_cast` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `9e148dff76ea71307f55b3a37663cedf9370f1d55000102e0c621b5d576fc02b` | P |
| AUD-084 | `game/assets/audio/sfx/frost_hit_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `frost_hit` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `f08d4d6c3103829e3878b5272dc3a6c4a36ce70e1e98f738b28f99259800184f` | P |
| AUD-085 | `game/assets/audio/sfx/frost_hit_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `frost_hit` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `cd9d4025ccd012f0480ff0af5af06c867afec61044d56e96f62df28e37f999b4` | P |
| AUD-086 | `game/assets/audio/sfx/guard_attack.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `guard_attack` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `bbd9a0a5d109aa1910968fe4984f068cc9bd76d0ce9a091c3c9c5d76c3a3bf5b` | P |
| AUD-087 | `game/assets/audio/sfx/guard_death.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `guard_death` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `cb24cdca26e4064c721603b66f993e839286b188fe319da250cea36bd42babef` | P |
| AUD-088 | `game/assets/audio/sfx/guard_up.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `guard_up` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `a0c44c3fcbc6128eadd5c31ab1b061d6e6ac28dba32ec62ca1cfedde72ac2c54` | P |
| AUD-089 | `game/assets/audio/sfx/guard_warn.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `guard_warn` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `501ebb0ee121ed11960690d9d0a7db55f6ca216907a6d401a771064bc4f5ebf9` | P |
| AUD-090 | `game/assets/audio/sfx/hit_crystal_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `hit_crystal` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `c51ee7e21477fe632b02bc697b201510832672132c29c5a66927527be572b5e1` | P |
| AUD-091 | `game/assets/audio/sfx/hit_crystal_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `hit_crystal` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `bc8a0912301687da05ea30bea9c296b346d016289b1b302c3046882cd9ab4777` | P |
| AUD-092 | `game/assets/audio/sfx/hit_crystal_3.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `hit_crystal` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `25d48b544f6a7429f348c6907b519df16f0f0129cfdd3e33cd5a33843ed93ae0` | P |
| AUD-093 | `game/assets/audio/sfx/hit_flesh_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `hit_flesh` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `e23a96d59e94fed9fb385ad0154753509f8b9dde432bcdc6670358554246a03b` | P |
| AUD-094 | `game/assets/audio/sfx/hit_flesh_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `hit_flesh` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `5fcd92cbd945930ec16740f20adba39fd51b2a7dbb79e232f158fb8c71cc1932` | P |
| AUD-095 | `game/assets/audio/sfx/hit_flesh_3.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `hit_flesh` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `c8d9821930f8375f0dba216287a4b733fd62d418c6cee9307572ac41accf4001` | P |
| AUD-096 | `game/assets/audio/sfx/hit_metal_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `hit_metal` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `5c237c24ffe19ac0a4f8df8339d003240ba4729d9934c2099460408f11478d1e` | P |
| AUD-097 | `game/assets/audio/sfx/hit_metal_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `hit_metal` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `f090026eafb1f9566f388a26e3e1f52a8ce044175843e143012d896a2c7bb36a` | P |
| AUD-098 | `game/assets/audio/sfx/hit_metal_3.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `hit_metal` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `770c64ca23815b61a10b4138c4377b7a1179840e1487c7487e55ca4b9c07c8b5` | P |
| AUD-099 | `game/assets/audio/sfx/hit_spirit_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `hit_spirit` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `663fe200d226818c84f92dd1874555f141af6a447c052eaa20db404dd7de104b` | P |
| AUD-100 | `game/assets/audio/sfx/hit_spirit_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `hit_spirit` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `65e7c7110e6c29059e4a30c910da57dda493cd83e25489be0f9d2c79d9f37f11` | P |
| AUD-101 | `game/assets/audio/sfx/hit_spirit_3.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `hit_spirit` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `549e6b46dfb8af0b60a23cecbd64b4312a932904905d37e3f406d027653ff157` | P |
| AUD-102 | `game/assets/audio/sfx/hit_stone_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `hit_stone` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `bd948d868e8d639cb82c1008433b5c9787ec1197e5f7e38edf03c2317f9ed832` | P |
| AUD-103 | `game/assets/audio/sfx/hit_stone_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `hit_stone` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `c2cce3164c205f426d523716b2e1084e2376d1f06629c9f034b5e84343c99fd7` | P |
| AUD-104 | `game/assets/audio/sfx/hit_stone_3.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `hit_stone` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `342b6a874dfca39b17f62aac26aae80498037f41ccf2a776f2c3660ad5a47854` | P |
| AUD-105 | `game/assets/audio/sfx/hit_wood_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `hit_wood` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `b2b2e23927ea32fd2e15037b8c7c0e04ebab8ceb32c3725c6ff22e3ccf273528` | P |
| AUD-106 | `game/assets/audio/sfx/hit_wood_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `hit_wood` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `8f35fec71ccaaa6e7764b2445ba0ca37c299b87e094bb91c9d2e3112a21eb3e8` | P |
| AUD-107 | `game/assets/audio/sfx/hit_wood_3.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `hit_wood` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `588647482d2d9a9e8c561da8261e059358fc03f2a91a3924a07c35af9327ba9c` | P |
| AUD-108 | `game/assets/audio/sfx/hurt_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `hurt` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `5c457663c4950609c67abdd497f54b29944aef260729d9afc985f8dbdd87b87c` | P |
| AUD-109 | `game/assets/audio/sfx/hurt_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `hurt` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `0cb30c45b97b1cbb498773c7a5d0ee91bf79f858a14817e096ab4d6a38ca26fd` | P |
| AUD-110 | `game/assets/audio/sfx/interact.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `interact` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `da857e73c56298ba705039a958d0f95df73c83cee322de241c034f999fdeb549` | P |
| AUD-111 | `game/assets/audio/sfx/jump_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `jump` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `4ae8997643991fdcfe8cced66273b20ef9f721dda797e5c2c6673d703fbe9d6b` | P |
| AUD-112 | `game/assets/audio/sfx/jump_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `jump` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `9bf46fb1d8a28ff8b1c778c9a962855887c9ec4b15fc3184ccabc603abc4f492` | P |
| AUD-113 | `game/assets/audio/sfx/land_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `land` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `ad9926a461b501fb1205f02d790e24534c9422f04e4a29a57e16d3ba6110ac73` | P |
| AUD-114 | `game/assets/audio/sfx/land_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `land` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `cbb122322f783217e2864f0798f438fdbd0c81e90d9e51e771b652d8849ac274` | P |
| AUD-115 | `game/assets/audio/sfx/lift.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `lift` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `77493edafe65b944e79089b1d58005b585937adc4e856aabed6f1532e565fc35` | P |
| AUD-116 | `game/assets/audio/sfx/lightning_cast_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `lightning_cast` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `534d2d60705d450ba1266b1032fbb6fcc0fe22d450831a33e3f476c5ea5a1d58` | P |
| AUD-117 | `game/assets/audio/sfx/lightning_cast_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `lightning_cast` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `191a20bc3bd917cec2d4698e83605065f40315c9a438b4570a2a15861b8ec8ed` | P |
| AUD-118 | `game/assets/audio/sfx/lightning_hit_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `lightning_hit` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `bada8a73e0feb3d7cc9843b471ec3829c525df20748b00950dee3dea31bca607` | P |
| AUD-119 | `game/assets/audio/sfx/lightning_hit_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `lightning_hit` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `e9e6b588ef1e0aaa3992138d7f3a9327d54a49ae5344663129b654756d678135` | P |
| AUD-120 | `game/assets/audio/sfx/m_area.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `m_area` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `a3cef6a302f6d69ea460bcbe30f16c0c46ffe6855eaa8eb57ec5c6a7391fbc9c` | P |
| AUD-121 | `game/assets/audio/sfx/m_chain.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `m_chain` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `ddf27f8a3cad3d031700d4d0915cdeeaafa5fa7789bcff3ce20518bc2ed8f86f` | P |
| AUD-122 | `game/assets/audio/sfx/m_ring.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `m_ring` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `942ed88e6e2d4429e4c6bd7fa3458919c759b6c75693f0a2d080284e61d05f57` | P |
| AUD-123 | `game/assets/audio/sfx/m_ult.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `m_ult` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `534be5fdb1547c9b88589d57bbcccb85dcf17af946bc5588653a9bee9b5c15e7` | P |
| AUD-124 | `game/assets/audio/sfx/mechanism_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `mechanism` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `9fb9975ad55bf60c4aaab4371261f556e41f8e5bba9ee7e1e9dbdd6e0fe7c3d4` | P |
| AUD-125 | `game/assets/audio/sfx/mechanism_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `mechanism` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `542bd73a7e786ff4369d1b689d0a76fb970be8440ed050288577aca30e29e769` | P |
| AUD-126 | `game/assets/audio/sfx/mechanism_3.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `mechanism` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `17e1454de05792cd3696fa4b2d2bf941a32ad3422cac9707802f30e8108941d4` | P |
| AUD-127 | `game/assets/audio/sfx/paper_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `paper` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `b8a6e4982be03dde09873a672c03692502fd9a7ae3d53f14d9a542f100ce4611` | P |
| AUD-128 | `game/assets/audio/sfx/paper_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `paper` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `c0f726efa3b56f78ec2eb388d9f1b10e657844aaf7db585d2645faf6302c50ef` | P |
| AUD-129 | `game/assets/audio/sfx/paper_3.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `paper` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `a7532a733a29e1aa8f96183dbd466d23b409883a4744f8615a9e4c1ca15e98bf` | P |
| AUD-130 | `game/assets/audio/sfx/parry.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `parry` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `e6ebbd691c01a57fa527669e0dc1d1b5e4eed56766f774bb7be154cecac632a5` | P |
| AUD-131 | `game/assets/audio/sfx/pickup.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `pickup` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `84e41439bc8b21dae6b612dafebeb28d02c31f91b1de1386ef458e1ee9b56ee2` | P |
| AUD-132 | `game/assets/audio/sfx/prism.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `prism` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `9e256bb2a8a31e9b44d7d87cf395ada0ff9bf133ad02bcebd8a095364d957661` | P |
| AUD-133 | `game/assets/audio/sfx/reaction_melt.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `reaction_melt` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `6a5c79973c8413d13bff1106af53febddaf39fb3fd361a3d08d3fc77d20d00b7` | P |
| AUD-134 | `game/assets/audio/sfx/reaction_overload.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `reaction_overload` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `e6dcef817a1e174ee601a2eb3cd0a688d18fd9fe58c27136952d191f7495b62b` | P |
| AUD-135 | `game/assets/audio/sfx/reaction_shatter.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `reaction_shatter` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `c6138adab1eadce05f8b2ea2a85fe4275224af3be976507ca66999bf39791f51` | P |
| AUD-136 | `game/assets/audio/sfx/receiver.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `receiver` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `1c960e8893fe9bbd9a4915ef906a81717986ac5f2e4ffff7645efb4558c335d1` | P |
| AUD-137 | `game/assets/audio/sfx/rock_break.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `rock_break` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `50f8a927e409777845aa0f5fbf579f03811d9cb2c97c6a0a4a0a7f498ce01e0a` | P |
| AUD-138 | `game/assets/audio/sfx/rockfall_hit.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `rockfall_hit` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `155c4feaf3074bdcb0527d8e67c23df329451a9fd0ea9ede40f1ee11b1b81d79` | P |
| AUD-139 | `game/assets/audio/sfx/rockfall_warn.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `rockfall_warn` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `0ff5fffb48e39eae2a106ebb248414b167521b3149e1ec7263a95d655659ee18` | P |
| AUD-140 | `game/assets/audio/sfx/rootbinder_attack.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `rootbinder_attack` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `e227fc0f2da54f1ba4008ecad1e92573d2938283e80f16e90cfba51eaaab9f7e` | P |
| AUD-141 | `game/assets/audio/sfx/rootbinder_death.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `rootbinder_death` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `ec1ca5648f8862f883441ac9a9359a8b7715893191f4cc139cd00e05f35d1f8d` | P |
| AUD-142 | `game/assets/audio/sfx/rootbinder_warn_grasp.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `rootbinder_warn_grasp` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `03758120421ca81a8d26adb6f226607c815077dbf1196f13211a421c16e262b7` | P |
| AUD-143 | `game/assets/audio/sfx/rootbinder_warn_sweep.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `rootbinder_warn_sweep` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `aa962b50bcfa0c97376a974b89acdccf1d050d65d157ea6f02fb5b7545428bdf` | P |
| AUD-144 | `game/assets/audio/sfx/rubbing.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `rubbing` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `af8cb692f3c434527b26c073039a1c5d2992c6054007a99188ca032d3ab27ede` | P |
| AUD-145 | `game/assets/audio/sfx/save_fail.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `save_fail` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `7466cfd4d5435fde89e1d8244b32abef3008d34c22f105559d76798069fb5cd2` | P |
| AUD-146 | `game/assets/audio/sfx/save_ok.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `save_ok` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `a06f70c6398cb5408403eef0bed88cb21a49eea8284640f7d6dcd425075ea20c` | P |
| AUD-147 | `game/assets/audio/sfx/sentinel_attack.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `sentinel_attack` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `9092cf246ebd0c874916cf5380a606743105d69c08784a40ca7a976e24298817` | P |
| AUD-148 | `game/assets/audio/sfx/sentinel_death.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `sentinel_death` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `8c3a515036a679f7326f9197c6e66d7e3a03320afd2e46100603577f1eb29709` | P |
| AUD-149 | `game/assets/audio/sfx/sentinel_warn.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `sentinel_warn` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `ef9bc08a561680695b8a127d11eae202dfa81dcd011f9fcf08e38127d7815fa3` | P |
| AUD-150 | `game/assets/audio/sfx/shell_attack.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `shell_attack` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `b26370ccae20122f32f9a8eb26c72d967745955207873b6ee4fa59163425fb7e` | P |
| AUD-151 | `game/assets/audio/sfx/shell_death.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `shell_death` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `8780610178b38141d4afe9e946b9f7f416945e5146b4755a919a05becd06db9e` | P |
| AUD-152 | `game/assets/audio/sfx/shell_warn.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `shell_warn` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `952cfe726081f71987063862449eb67ef79586ae7068515a0fd7a57c8df0a9d8` | P |
| AUD-153 | `game/assets/audio/sfx/skill_refused.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `skill_refused` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `5feb12177ab83c12fa6a6b91f059152605299763ee30357cec1e230723190513` | P |
| AUD-154 | `game/assets/audio/sfx/step_dirt_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `step_dirt` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `a3fe1516a1e1fd2a2f06f77a02f09b1eb7bcc0ac9afe838c2a05537127f56e06` | P |
| AUD-155 | `game/assets/audio/sfx/step_dirt_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `step_dirt` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `59362c0d5d9d16fe8508e067c1f4deccdfff84cb3a09fd3fdceb2ca8ed01be0d` | P |
| AUD-156 | `game/assets/audio/sfx/step_dirt_3.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `step_dirt` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `8afe5a15a2e66fe27d04c932dd239ccf0883ec8b7050094dc30be6d8d523a43d` | P |
| AUD-157 | `game/assets/audio/sfx/step_dirt_4.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `step_dirt` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `d5ead0b9902f18189069a2a866af33e619b469773403bda5fa6486d0e9ec69a6` | P |
| AUD-158 | `game/assets/audio/sfx/step_metal_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `step_metal` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `9e5b21bce034054271111a2b6c3b38787cc3e3cbbae38251fecc3013d681b14c` | P |
| AUD-159 | `game/assets/audio/sfx/step_metal_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `step_metal` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `4a2115bd2d3a4fc75837638d8d19e16908051a95e79ab40f631fbffed1533d7b` | P |
| AUD-160 | `game/assets/audio/sfx/step_metal_3.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `step_metal` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `2884e9cca2a003d0ba1e22f0eea97abf8e3be90422670f7be4f6f43a3d272574` | P |
| AUD-161 | `game/assets/audio/sfx/step_metal_4.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `step_metal` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `f25eccbe0e2cd4a54e1d180e89b87f967713e3a3e0dbcb7ece6a21d68fa5facf` | P |
| AUD-162 | `game/assets/audio/sfx/step_rock_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `step_rock` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `edbd79bfbbeb5c064efefeaa90b7241c196f4e3182d6d24824372e33f6dc476f` | P |
| AUD-163 | `game/assets/audio/sfx/step_rock_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `step_rock` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `dde259f7e59ede5100de978f811c2c02294c7f5e4d36374f7f952b28618b1f71` | P |
| AUD-164 | `game/assets/audio/sfx/step_rock_3.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `step_rock` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `7ca4f2e7c26b3402429611ede6baa3404873ae77dad1150cfa5c5e5a489bfe74` | P |
| AUD-165 | `game/assets/audio/sfx/step_rock_4.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `step_rock` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `dcc87127847043d6902c32833665395f90a2d9aed0dca184627e39951b34a13a` | P |
| AUD-166 | `game/assets/audio/sfx/step_stone_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `step_stone` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `e173646b2decd4102d8a56531602b566d527e5b904bcee7220444c42e04ab8ba` | P |
| AUD-167 | `game/assets/audio/sfx/step_stone_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `step_stone` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `11bff1c4dc94ae96a95ef6030ce69121d624944dfb18114b1716c67833417fdd` | P |
| AUD-168 | `game/assets/audio/sfx/step_stone_3.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `step_stone` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `b4bcced674e0958bacffa439768f01383d70a0b71bfbd0428fd8aba9614e8d75` | P |
| AUD-169 | `game/assets/audio/sfx/step_stone_4.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `step_stone` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `aa3a9347a230a4ad7378514961c1fd84ccc2b561b5c03cf673c4d384c6510839` | P |
| AUD-170 | `game/assets/audio/sfx/sting_bell.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `sting_bell` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `2252063946f627ec21cea0cfd50f2df0dc2b20b91d482b3cdf65f801843dcd36` | P |
| AUD-171 | `game/assets/audio/sfx/sting_evidence.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `sting_evidence` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `49dd6c354606627c7426b280f73b614335b6348e5304537339f4c56c3d131c0e` | P |
| AUD-172 | `game/assets/audio/sfx/sting_memory.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `sting_memory` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `831060a1dc61b7af3058f7f03833c3c604a78562c8b27632046ce68f6a6b69f7` | P |
| AUD-173 | `game/assets/audio/sfx/swing_1_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `swing_1` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `c97cbdbff56f9595239ee533716c8544106380fb563355471c044e75c8aa6e5b` | P |
| AUD-174 | `game/assets/audio/sfx/swing_1_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `swing_1` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `5334988391a20f3ef99b640907b608cf888468841f5d8b8f05e6008506104225` | P |
| AUD-175 | `game/assets/audio/sfx/swing_2_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `swing_2` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `a21d116be7a0ffece77766a380e08ae08eb4944e8cc05adef24ad295bc35f71e` | P |
| AUD-176 | `game/assets/audio/sfx/swing_2_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `swing_2` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `574d177c77272a6b29dc7fd01ad449778f1c45d929073fddee044d6ca0649277` | P |
| AUD-177 | `game/assets/audio/sfx/swing_3_1.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `swing_3` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `cef25ca5019e7684394aa8801c676060c1059137d57594a8e86cd72cf9af449e` | P |
| AUD-178 | `game/assets/audio/sfx/swing_3_2.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `swing_3` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `f7d30be5a030c7a9a045356b7ec27facb4d07b1aa87961ccf2833d464fa30a0f` | P |
| AUD-179 | `game/assets/audio/sfx/travel.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `travel` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `d440ec8df4a0900e87e9e066f3fbf7db3d70b085d6bdb9970d95d7af86c542ee` | P |
| AUD-180 | `game/assets/audio/sfx/ui_back.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `ui_back` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `1c1aeb6dd36fab80330f4dc48aab41cd21889306daaa9b3f1c80fc7fd3608187` | P |
| AUD-181 | `game/assets/audio/sfx/ui_close.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `ui_close` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `b803ab624020930da508f754559bb4d7c9809d77df124751f92f6884cc8280ca` | P |
| AUD-182 | `game/assets/audio/sfx/ui_confirm.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `ui_confirm` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `7ea417e16a31e5ddd1f8b354624328a8854cbb40ff8629054bc3d86447f2911e` | P |
| AUD-183 | `game/assets/audio/sfx/ui_journal.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `ui_journal` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `fe29adc32da2b6c6d12673218fa763d77c5a6df037f71a873849ab2713cbe0f4` | P |
| AUD-184 | `game/assets/audio/sfx/ui_move.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `ui_move` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `0de41f8925e1c5a0d019b8e65f7130b697f5ed95b6caf00f800667db5a3f3ea5` | P |
| AUD-185 | `game/assets/audio/sfx/ui_open.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `ui_open` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `460e2c32feec3de8b8e97ceac1f8778f8349912ea302514ef3ccbb715ddc9823` | P |
| AUD-186 | `game/assets/audio/sfx/ui_quest.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `ui_quest` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `93ad4a34080bb2fe33f477540dd47c98b13af2daff21c8b2f2ce6b5e990c0952` | P |
| AUD-187 | `game/assets/audio/sfx/ui_tick.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `ui_tick` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `f1a2f4b34b513824311d2ed9abb4c571162969ca8c10077a2c8c6b3d8dd97f84` | P |
| AUD-188 | `game/assets/audio/sfx/ui_toast.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `ui_toast` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `a57d52018f96c49281c68a3f7481ba9cefd18dd1b4e9eed77decfa6857ba9d37` | P |
| AUD-189 | `game/assets/audio/sfx/vine_attack.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `vine_attack` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `93a2a05288a1bbbcbf57552823730945ab3697ea5342fcc2bc6f5fc87600cc0f` | P |
| AUD-190 | `game/assets/audio/sfx/vine_death.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `vine_death` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `47b4956e03a65cd42a64bb6987930620b10751b8460b0d4a64d5b7543275fc86` | P |
| AUD-191 | `game/assets/audio/sfx/vine_warn.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `vine_warn` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `38b3af9454761031f0b86404be5f2b6c066a8e8a85d02dbe56bc4fa2f333590f` | P |
| AUD-192 | `game/assets/audio/sfx/w_counter.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `w_counter` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `aa5e780a23962029841b4e7bdee46a18626b003ac215d1462c87062d2d1b118a` | P |
| AUD-193 | `game/assets/audio/sfx/w_dash.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `w_dash` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `8836d10bb9bda6ceab14f31139a63a3a0ab6c3d91e9c77254bcd6e356410a0a2` | P |
| AUD-194 | `game/assets/audio/sfx/w_heavy.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `w_heavy` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `8e6d1e843924129e782123c80659941af29aa1ae535ac36a315ac859fe641f1e` | P |
| AUD-195 | `game/assets/audio/sfx/w_multi.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `w_multi` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `832436619fbcf08e5d64a6e3db2cb4b6da647e821318a8afb0418f61c085b687` | P |
| AUD-196 | `game/assets/audio/sfx/w_spin.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `w_spin` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `7a09b0f20742269eb9db9b0da3fcf363e5fee0c1ebb06dac1c8082da0640d7f8` | P |
| AUD-197 | `game/assets/audio/sfx/w_ult.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `w_ult` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `6dec074a7389d9a4546b4e4e5eb884735d2d6d5456ea2543444695eb146df13e` | P |
| AUD-198 | `game/assets/audio/sfx/wolf_attack.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `wolf_attack` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `f48cd39e4ebc8986f68f48f9db560645fe64f7e26475d5f53224e3a6c7cc004e` | P |
| AUD-199 | `game/assets/audio/sfx/wolf_death.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `wolf_death` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `61c858a5715b159e529808981bfca79455ec00f642d0286c4f414254459534de` | P |
| AUD-200 | `game/assets/audio/sfx/wolf_warn.ogg` | Claude Code 编写的 `tools/audio/` 合成代码 | `sfx.py` 音效 `wolf_warn` | 无采样；振荡器、滤波噪声、拨弦与 FM 合成，代码内卷积混响；响度标准化后编码 OGG | `988c1748f5d8381988fd97e02d5b8bc971dc736d18aa3820c3a7ce77a00d045f` | P |
| AUD-201 | `game/assets/audio/audio_manifest.json` | Claude Code 编写的 `tools/audio/` 合成代码 | `build_all.py` 写出的清单（路径、时长、响度、峰值、哈希） | 自动生成，不手改 | 见 Git 历史（随文件一起变化） | P |
<!-- audio-rows:end -->

## 第 0 批修订预览 · 2026-11-19

第 0 批上表使用当前工作版本。旧版文件哈希见对应的原交付报告。

| ID | 文件 | 创作工具 | 参考 | 编辑 | SHA-256 | 展示／商用／再分发 |
|---|---|---|---|---|---|---|
| ART-B0R-01 | `build/art-preview/revision0/lian_design_comparison.png` | Pillow 10.1.0 | 璃安设定板（工具与生成 ID 见 ART-B0 对应设定板行）及两版帧条 | 最近邻放大、并排检查 | `0f4eeec376a58d94050674837b349f0a274c7e894ee6f127449d724419611247` | T |
| ART-B0R-02 | `build/art-preview/revision0/lian_warrior/contact_sheet.png` | Pillow 10.1.0 | 项目第 0 批原版与修订像素帧 | 最近邻放大、并排检查 | `4b4373e66ca7b93c0b0d5068f0c1ccb3bf4609e38f5f24309a042ba88050c51e` | P |
| ART-B0R-03 | `build/art-preview/revision0/wolf_telegraph_silhouettes.png` | Pillow 10.1.0 | 项目第 0 批原版与修订像素帧 | 最近邻放大、并排检查 | `63a875f9f70109e617e49a9f9476bc34d41c1af591378ed458f7e44c243c80ab` | P |

## 第 1 批美术登记 · 2026-11-19

授权条件沿用台账的 **P** 和 **T**。原图使用内置 ImageGen，后端版本未披露，按已确认的工具名称与生成文件 ID 方式登记。使用项目文本与本仓库原创角色设定板。已在第 0 批登记的三条重用战士帧条及源稿沿用原 ID。更新后的战士 manifest 哈希见原登记行。

| ID | 文件 | 创作工具 | 提示词或参考 | 编辑 | SHA-256 | 展示／商用／再分发 |
|---|---|---|---|---|---|---|
| ART-B1-001 | `game/assets/art/portraits/ache/neutral.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [ache 提示词](Art_Delivery_Report_1.md#ache) · 生成 ID `8434e4f1-ee76-48ac-966c-731cad8399d4`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `bfda1ca62f699f841b8272fa1090a530a5b58e8dd8967f1d07070757577a0254` | T |
| ART-B1-002 | `game/assets/art/portraits/ache/relieved.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [ache 提示词](Art_Delivery_Report_1.md#ache) · 生成 ID `8434e4f1-ee76-48ac-966c-731cad8399d4`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `950824eb197652e976f7ae22e41e146ad02d289cf949b55320e254c38dae0981` | T |
| ART-B1-003 | `game/assets/art/portraits/ache/worried.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [ache 提示词](Art_Delivery_Report_1.md#ache) · 生成 ID `8434e4f1-ee76-48ac-966c-731cad8399d4`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `52e494bcf2d61da69a9332b3d6e64bfb9b40ea8b3f457e6c613fcda81c38d1f8` | T |
| ART-B1-004 | `game/assets/art/portraits/gu/apprehensive.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [gu 提示词](Art_Delivery_Report_1.md#gu) · 生成 ID `53d40872-f239-4e0f-b336-ac186729cccf`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `af3caaf0c5ac7cf897a877d1639721e34ecd7a458bb4acd8802cd64323cf1077` | T |
| ART-B1-005 | `game/assets/art/portraits/gu/neutral.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [gu 提示词](Art_Delivery_Report_1.md#gu) · 生成 ID `53d40872-f239-4e0f-b336-ac186729cccf`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `2267eab1a12ab13caac3e16e248a522e4269f3b18c2b1974e9f70ede302cae0a` | T |
| ART-B1-006 | `game/assets/art/portraits/gu/reassuring.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [gu 提示词](Art_Delivery_Report_1.md#gu) · 生成 ID `53d40872-f239-4e0f-b336-ac186729cccf`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `554dadca4e69f0839a774373effc59ddc304aba67e33386d62988a7117fc6df7` | T |
| ART-B1-007 | `game/assets/art/portraits/li/approving.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [li 提示词](Art_Delivery_Report_1.md#li) · 生成 ID `8cd6b5a2-a41d-4f95-86e4-ed63abdc568e`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `db1d6c84f2cac23c0419fca959e73679fcc82e858f9ae238bdb4833b220f504a` | T |
| ART-B1-008 | `game/assets/art/portraits/li/guarded.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [li 提示词](Art_Delivery_Report_1.md#li) · 生成 ID `8cd6b5a2-a41d-4f95-86e4-ed63abdc568e`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `6db1796d4a54d301632cc3b245c29a85b854ff237215c2ff4e43136af7975658` | T |
| ART-B1-009 | `game/assets/art/portraits/li/neutral.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [li 提示词](Art_Delivery_Report_1.md#li) · 生成 ID `8cd6b5a2-a41d-4f95-86e4-ed63abdc568e`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `536f9eb79382f4a195ce85b735b26fc7e2e82d42c543a5cf1cd7b9a306fc2cb4` | T |
| ART-B1-010 | `game/assets/art/portraits/lian/determined.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [lian 提示词](Art_Delivery_Report_1.md#lian) · 生成 ID `855103a2-410a-4988-ad8a-a30972bfee62`；原始角色参考 `art_source/concept/lian_turnaround.png` | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `328496fc6ea8e1788f4db5233413603d33c9c453b90f7d99df35ac8048c6d212` | T |
| ART-B1-011 | `game/assets/art/portraits/lian/neutral.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [lian 提示词](Art_Delivery_Report_1.md#lian) · 生成 ID `855103a2-410a-4988-ad8a-a30972bfee62`；原始角色参考 `art_source/concept/lian_turnaround.png` | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `d3754a4fb339bb8dce58b99ef8ab86df3cf40ff0ec10f9318278b88010e1c31b` | T |
| ART-B1-012 | `game/assets/art/portraits/lian/reassuring.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [lian 提示词](Art_Delivery_Report_1.md#lian) · 生成 ID `855103a2-410a-4988-ad8a-a30972bfee62`；原始角色参考 `art_source/concept/lian_turnaround.png` | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `ce61328bb1d26cf16d6e8bd21f58ae24d361758f6639efb1dcb1d565b88c3435` | T |
| ART-B1-013 | `game/assets/art/portraits/ling/neutral.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [ling 提示词](Art_Delivery_Report_1.md#ling) · 生成 ID `5e9bab69-f96b-4578-84fb-ec3e3b36ef65`；原始角色参考 `art_source/concept/ling_a.png` | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `051189f7425b6e1c9cf0ff08cfc69d4b4b7f85745a6fa8a52f2a0950dc4d0ba2` | T |
| ART-B1-014 | `game/assets/art/portraits/ling/relieved.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [ling 提示词](Art_Delivery_Report_1.md#ling) · 生成 ID `5e9bab69-f96b-4578-84fb-ec3e3b36ef65`；原始角色参考 `art_source/concept/ling_a.png` | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `8468b88cf7b4318c30bebc65045719e981a9469a62104ce77a57c11d45135fde` | T |
| ART-B1-015 | `game/assets/art/portraits/ling/worried.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [ling 提示词](Art_Delivery_Report_1.md#ling) · 生成 ID `5e9bab69-f96b-4578-84fb-ec3e3b36ef65`；原始角色参考 `art_source/concept/ling_a.png` | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `0f8a31fce1c0cfa4c2e12c8c8c56c4ece093c77313201c7300d7653e174c504e` | T |
| ART-B1-016 | `game/assets/art/portraits/qi/compassionate.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [qi 提示词](Art_Delivery_Report_1.md#qi) · 生成 ID `5f5d3d79-bad5-4ad9-be7c-114c916e3949`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `d166f613b2a2504f7bdc454a1f15467c0cc0f78303b8de755215773199f774c2` | T |
| ART-B1-017 | `game/assets/art/portraits/qi/neutral.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [qi 提示词](Art_Delivery_Report_1.md#qi) · 生成 ID `5f5d3d79-bad5-4ad9-be7c-114c916e3949`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `0d1cdeb42e65715165a595bca7b28f603aec03634dc592d9342dd275162e6aa5` | T |
| ART-B1-018 | `game/assets/art/portraits/qi/skeptical.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [qi 提示词](Art_Delivery_Report_1.md#qi) · 生成 ID `5f5d3d79-bad5-4ad9-be7c-114c916e3949`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `5484f17b6c9da90692a8f99e0c0cd1558e032add978f10718e4bbf36f2d18244` | T |
| ART-B1-019 | `game/assets/art/portraits/yan/concerned.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [yan 提示词](Art_Delivery_Report_1.md#yan) · 生成 ID `a73bb892-490e-4aab-aa7c-fb4d09e45f12`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `cb42b65a0057ad854aee96505464b5738ae234b9291b0675d7a2cec14b23e3ca` | T |
| ART-B1-020 | `game/assets/art/portraits/yan/neutral.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [yan 提示词](Art_Delivery_Report_1.md#yan) · 生成 ID `a73bb892-490e-4aab-aa7c-fb4d09e45f12`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `f7ca3b5529eabf7760ed127709e51b71443c0cbab0ff25c6d3ae1bfc76d1b934` | T |
| ART-B1-021 | `game/assets/art/portraits/yan/reassuring.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [yan 提示词](Art_Delivery_Report_1.md#yan) · 生成 ID `a73bb892-490e-4aab-aa7c-fb4d09e45f12`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `60034e7bdbd8fdfbdd190b8f6c37f28b6ec8199301c950b67dd31ab1a30e9d50` | T |
| ART-B1-022 | `game/assets/art/sprites/lian_mage/cast.png` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `4020f9adc574aa105a9e42c533c7c42266cbc9e5c2007c9875cf6e1eb2c2430a` | P |
| ART-B1-023 | `game/assets/art/sprites/lian_mage/cast_charged.png` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `3b689b029a92a5056fdc1cd8694c0dbdeb3dcc27192be8c9f092a31154721246` | P |
| ART-B1-024 | `game/assets/art/sprites/lian_mage/charge.png` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `23d0a5618bf6495d5eb277b2bed5caf3643c88d7c94a43d64a7dc6bdbf9a1352` | P |
| ART-B1-025 | `game/assets/art/sprites/lian_mage/charge_hold.png` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `043d16f2be28b2611d38b1ec72612b7bb0930f359dc486f455d506b7ecefada3` | P |
| ART-B1-026 | `game/assets/art/sprites/lian_mage/death.png` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `625ddd0d3c83583d9e9b8d755d9d33e265b5d382cccff68c81738378ae09d443` | P |
| ART-B1-027 | `game/assets/art/sprites/lian_mage/dodge.png` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `4087d436852182363e3ddefa297a7bf7783347701839852a108b4b452dc50d03` | P |
| ART-B1-028 | `game/assets/art/sprites/lian_mage/fall.png` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `1d8429a4d4fb4312385601064ac400ce7f798abab44a7a0b288307ab96e78ad3` | P |
| ART-B1-029 | `game/assets/art/sprites/lian_mage/hurt.png` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `cb2fe000ed6329f3ae4803b65bb1cfca10154d9033ea8eb48ab6dc7d3cd24edb` | P |
| ART-B1-030 | `game/assets/art/sprites/lian_mage/idle.png` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `e4b4b904981ed82a8db5498b816ba3bbb1779f003127385750012c1e5119abaa` | P |
| ART-B1-031 | `game/assets/art/sprites/lian_mage/interact.png` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `98ccafda8833be60263d4a1d879ae0c2c8344ac71589c0a344adaf16da5cba34` | P |
| ART-B1-032 | `game/assets/art/sprites/lian_mage/jump.png` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `f044e8384675f36c875621cfa3dd6ffb36f1979c8955841a43bee4b99b0ff39e` | P |
| ART-B1-033 | `game/assets/art/sprites/lian_mage/land.png` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `b1917a17b96f68acead3348a912a76c4210adf34bd5aad511a6a170059d520ac` | P |
| ART-B1-034 | `game/assets/art/sprites/lian_mage/manifest.json` | Codex | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 定义动作、帧数、事件及满蓄或格挡切换点 | `336a373cd9edc46aa25a8039748a09fc75de98ff73964c387e26c8ec0d7178c0` | P |
| ART-B1-035 | `game/assets/art/sprites/lian_mage/run.png` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `bc21b1d7f75d8f2b1b45aceaf0d0a334acd7820a8e6498c6cac83808f5b24615` | P |
| ART-B1-036 | `game/assets/art/sprites/lian_mage/skill_area.png` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `0aa7014ef0e5c2e6875933ae1a7da252ea03f08ae1df5c2efe8feed75d9398e8` | P |
| ART-B1-037 | `game/assets/art/sprites/lian_mage/skill_chain.png` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `e3ec91cb09868f38ddca587cf860d3e1bd33c20684d8ba29904036fcc49b1858` | P |
| ART-B1-038 | `game/assets/art/sprites/lian_mage/skill_ring.png` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `e7f08a97c7fe5c8cd0349f7370fdf10051385d7802f41de8d673017c7fe38b7e` | P |
| ART-B1-039 | `game/assets/art/sprites/lian_warrior/attack_2.png` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `39c4a52705623ecf49d16ed021e810bad01f100d40863c57370441ac7cfd8e53` | P |
| ART-B1-040 | `game/assets/art/sprites/lian_warrior/attack_3.png` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `c4760cb35c05028768bdb0ad86af3beca92387e403a7908b445976e418435b8e` | P |
| ART-B1-041 | `game/assets/art/sprites/lian_warrior/block.png` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `13b295e52f9fd07e6c71dba50078b760a782e6dbe17943e98d40c60fafc98f87` | P |
| ART-B1-042 | `game/assets/art/sprites/lian_warrior/block_hold.png` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `ad49d947c2a7c5070f2e361838b424e6e38ac1490f4288afca9edf64cb4b0edf` | P |
| ART-B1-043 | `game/assets/art/sprites/lian_warrior/death.png` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `09791cc1cec4a16c3045e32097e73b1d3d76e58246403b5eb03ba8a8b5bdeb45` | P |
| ART-B1-044 | `game/assets/art/sprites/lian_warrior/dodge.png` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `a824fbc141957aa2d0046cfd9f5297bc9a9a8ca40434eba724bc061fca19f64e` | P |
| ART-B1-045 | `game/assets/art/sprites/lian_warrior/fall.png` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `cac4ced250b9a4053a3a5186d00c40feab3041e4711c9c1b606945439079b957` | P |
| ART-B1-046 | `game/assets/art/sprites/lian_warrior/hurt.png` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `a3b680f98cd46af2c3578adeabca0462bcf3f318d776f10c811807223b44ba25` | P |
| ART-B1-047 | `game/assets/art/sprites/lian_warrior/interact.png` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `ce6467cb74820cd1f031d6885449453deb95b69b90997d9a8da5ed0f6ef45a4a` | P |
| ART-B1-048 | `game/assets/art/sprites/lian_warrior/jump.png` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `37b9551f29fdf5792ba24aed97d00e29c7c0223061ee5f3dbd6f3298a25f1961` | P |
| ART-B1-049 | `game/assets/art/sprites/lian_warrior/land.png` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `618bf5456957b3ef627b7e14d0eac821b5f47a081525c5d0e9e3949eb9668f89` | P |
| ART-B1-050 | `game/assets/art/sprites/lian_warrior/skill_dash.png` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `db8342dd7300193ccce5442820cb5f57b5103040ae0b49a3d31ea15d13e4298f` | P |
| ART-B1-051 | `game/assets/art/sprites/lian_warrior/skill_heavy.png` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `829352f0d3a286de5cc0136b9214aa0e248a1bc6a39833006c8b31f3c3650564` | P |
| ART-B1-052 | `game/assets/art/sprites/lian_warrior/skill_multi.png` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `89f3283ec64fef85d3856584169ed1f378cc5afc2b08fb6334ddd5400fcc5164` | P |
| ART-B1-053 | `game/assets/art/sprites/lian_warrior/skill_spin.png` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `573ec5f96d21ba6d3b9dc6d7cd47a0b9762223bf0ecafbe52eeb249da5583e9c` | P |
| ART-B1-054 | `game/assets/art/vfx/warrior_slashes/attack_1.png` | Codex + Pillow 10.1.0 | 动画规格 §1.1、CombatRules.WARRIOR.combo、PlayerCombat._warrior、Hitbox.setup | 逐帧绘制弧面、叠加光及尖端范围 | `b8f821542474679e0526c9912983bef481b747aadca5c8e775b81974946a1a6d` | P |
| ART-B1-055 | `game/assets/art/vfx/warrior_slashes/attack_2.png` | Codex + Pillow 10.1.0 | 动画规格 §1.1、CombatRules.WARRIOR.combo、PlayerCombat._warrior、Hitbox.setup | 逐帧绘制弧面、叠加光及尖端范围 | `38196b6ccb1062213627f065e3beb0919f55caaf7c40a037a9cde29dcffb51da` | P |
| ART-B1-056 | `game/assets/art/vfx/warrior_slashes/attack_3.png` | Codex + Pillow 10.1.0 | 动画规格 §1.1、CombatRules.WARRIOR.combo、PlayerCombat._warrior、Hitbox.setup | 逐帧绘制弧面、叠加光及尖端范围 | `4b4c1d3a499e22de74284ed3758efbdeaf8ef9c235c93196e55ec530bc39794b` | P |
| ART-B1-057 | `game/assets/art/vfx/warrior_slashes/manifest.json` | Codex | 动画规格 §1.1、CombatRules.WARRIOR.combo、PlayerCombat._warrior、Hitbox.setup | 记录命中帧、脚锚点、密度和加法混合 | `24eb540ca87233c73e54facec2d99782b9423a851f5dd433833192a495fd8f09` | P |
| ART-B1-058 | `art_source/portraits/ache/expressions.ora` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [ache 提示词](Art_Delivery_Report_1.md#ache) · 生成 ID `8434e4f1-ee76-48ac-966c-731cad8399d4`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256、三表情分层保留 | `09c25d53018df06fd09f80972db9563099a8378bfd3512f5413fa0436154b2e7` | T |
| ART-B1-059 | `art_source/portraits/ache/expressions_original.png` | OpenAI 内置 image_gen（模型版本未披露） | [ache 提示词](Art_Delivery_Report_1.md#ache) · 生成 ID `8434e4f1-ee76-48ac-966c-731cad8399d4`；故事 §2 与美术指南 §1 的项目文字 | 原始表情图，原样保存 | `bf559b8da51ef6867061401b4cde3057b7586919163a90caf3b8add976957190` | T |
| ART-B1-060 | `art_source/portraits/gu/expressions.ora` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [gu 提示词](Art_Delivery_Report_1.md#gu) · 生成 ID `53d40872-f239-4e0f-b336-ac186729cccf`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256、三表情分层保留 | `0dbc2ca6e35f90b2286d38e246f83a51496019536ca2f05d87c9540da6980b3f` | T |
| ART-B1-061 | `art_source/portraits/gu/expressions_original.png` | OpenAI 内置 image_gen（模型版本未披露） | [gu 提示词](Art_Delivery_Report_1.md#gu) · 生成 ID `53d40872-f239-4e0f-b336-ac186729cccf`；故事 §2 与美术指南 §1 的项目文字 | 原始表情图，原样保存 | `bf848ce8823dc124d81cdfc82a6172019f39e3fa7eb44b6e74b3083e15f33b6c` | T |
| ART-B1-062 | `art_source/portraits/li/expressions.ora` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [li 提示词](Art_Delivery_Report_1.md#li) · 生成 ID `8cd6b5a2-a41d-4f95-86e4-ed63abdc568e`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256、三表情分层保留 | `4e001134c81000ead2c197f2b4660939d50453682e785417d36d3f4fe17a8fb5` | T |
| ART-B1-063 | `art_source/portraits/li/expressions_original.png` | OpenAI 内置 image_gen（模型版本未披露） | [li 提示词](Art_Delivery_Report_1.md#li) · 生成 ID `8cd6b5a2-a41d-4f95-86e4-ed63abdc568e`；故事 §2 与美术指南 §1 的项目文字 | 原始表情图，原样保存 | `154d9b8e3303a0da7ddc99290631fc26ffb1f46b000cfbeba8baecb8b1f69475` | T |
| ART-B1-064 | `art_source/portraits/lian/expressions.ora` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [lian 提示词](Art_Delivery_Report_1.md#lian) · 生成 ID `855103a2-410a-4988-ad8a-a30972bfee62`；原始角色参考 `art_source/concept/lian_turnaround.png` | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256、三表情分层保留 | `bb7a21469546e5d4255a0c934ba63eac361ad7a6f98ebe991635b5bfe588b1b1` | T |
| ART-B1-065 | `art_source/portraits/lian/expressions_original.png` | OpenAI 内置 image_gen（模型版本未披露） | [lian 提示词](Art_Delivery_Report_1.md#lian) · 生成 ID `855103a2-410a-4988-ad8a-a30972bfee62`；原始角色参考 `art_source/concept/lian_turnaround.png` | 原始表情图，原样保存 | `caf66e3617b21cfb94d962ff067a5d93bcbe230bdab6622473edb40f95ce2e76` | T |
| ART-B1-066 | `art_source/portraits/ling/expressions.ora` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [ling 提示词](Art_Delivery_Report_1.md#ling) · 生成 ID `5e9bab69-f96b-4578-84fb-ec3e3b36ef65`；原始角色参考 `art_source/concept/ling_a.png` | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256、三表情分层保留 | `411c1bb71e971b9d35f05c191c28c35b8d87288ab76e5eefa162f474fe9466e9` | T |
| ART-B1-067 | `art_source/portraits/ling/expressions_original.png` | OpenAI 内置 image_gen（模型版本未披露） | [ling 提示词](Art_Delivery_Report_1.md#ling) · 生成 ID `5e9bab69-f96b-4578-84fb-ec3e3b36ef65`；原始角色参考 `art_source/concept/ling_a.png` | 原始表情图，原样保存 | `63875d1c84f5753524f4bef33f3e48f60ace1fe5147375bfb92b05859371fdd5` | T |
| ART-B1-068 | `art_source/portraits/qi/expressions.ora` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [qi 提示词](Art_Delivery_Report_1.md#qi) · 生成 ID `5f5d3d79-bad5-4ad9-be7c-114c916e3949`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256、三表情分层保留 | `ede2970bf260abd00902dee895a5ff75a5b614da8c8e6c25b6d57bd8cb172627` | T |
| ART-B1-069 | `art_source/portraits/qi/expressions_original.png` | OpenAI 内置 image_gen（模型版本未披露） | [qi 提示词](Art_Delivery_Report_1.md#qi) · 生成 ID `5f5d3d79-bad5-4ad9-be7c-114c916e3949`；故事 §2 与美术指南 §1 的项目文字 | 原始表情图，原样保存 | `1b989b2d59365d4b140b679e4c7f6d5e213d7d84ec0f54f13048782b18db8e0a` | T |
| ART-B1-070 | `art_source/portraits/yan/expressions.ora` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [yan 提示词](Art_Delivery_Report_1.md#yan) · 生成 ID `a73bb892-490e-4aab-aa7c-fb4d09e45f12`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256、三表情分层保留 | `b0686a7bd3f6bc9db0a8ccad339ac798693e1709a2a245ab0e01fb9e1072393d` | T |
| ART-B1-071 | `art_source/portraits/yan/expressions_original.png` | OpenAI 内置 image_gen（模型版本未披露） | [yan 提示词](Art_Delivery_Report_1.md#yan) · 生成 ID `a73bb892-490e-4aab-aa7c-fb4d09e45f12`；故事 §2 与美术指南 §1 的项目文字 | 原始表情图，原样保存 | `6ae51b8440d6185002add1f7f1d07b562af8e3b2213791da5389290dff76e3dd` | T |
| ART-B1-072 | `art_source/sprites/lian_mage/cast.ora` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `44cfa8e3ee64c2cfa4fe2eabe49387aff56892195e0228bbb17ad818f2274ccf` | P |
| ART-B1-073 | `art_source/sprites/lian_mage/cast_charged.ora` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `79af4162519e810f73d419d0b552403d89a280d2087d1194d048ee194ffb7308` | P |
| ART-B1-074 | `art_source/sprites/lian_mage/charge.ora` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `8c42e1d80a7e582170ddd24ecdeacb35e95cdd9485f4a7c47e7b54eb70cc776d` | P |
| ART-B1-075 | `art_source/sprites/lian_mage/charge_hold.ora` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `20340346f6c61923becb493dc750a231032b601aace71ea421d1dffca80ab21f` | P |
| ART-B1-076 | `art_source/sprites/lian_mage/death.ora` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `ab9fbaf26ac581b7cdcb4ef09168b4abd8ed2174dd1fb8dccbeae02e9f485f13` | P |
| ART-B1-077 | `art_source/sprites/lian_mage/dodge.ora` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `7de16229ba4c96de54cda567e89d2c4c650d1b26e8b95c49b44bab1b955e7c7f` | P |
| ART-B1-078 | `art_source/sprites/lian_mage/fall.ora` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `4a9bf72ef64ab9d6f45bad8f49e868e33b845c1117d6d5b52f4ba3d728dd8516` | P |
| ART-B1-079 | `art_source/sprites/lian_mage/hurt.ora` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `a5fad550516970daf48a98ceab821da59e869951abe94d126957363900153c42` | P |
| ART-B1-080 | `art_source/sprites/lian_mage/idle.ora` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `c8521c9b728d6f0eb32681a1e0182702c46442d6a5e27a92ccb935325bf39d30` | P |
| ART-B1-081 | `art_source/sprites/lian_mage/interact.ora` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `35fe186db99ed67f4ac81a907413a03b731b8befb9709fe6cdac699d94f137cb` | P |
| ART-B1-082 | `art_source/sprites/lian_mage/jump.ora` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `1cc9780d36e1a8991546f64bdfea6a8a784a9ea7e16d5e271d1a2a6bd7793ab0` | P |
| ART-B1-083 | `art_source/sprites/lian_mage/land.ora` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `7e7b9efce0daf7db0c3fbffcba4f643ad539004c8fc61f739ccc64288663e0f5` | P |
| ART-B1-084 | `art_source/sprites/lian_mage/run.ora` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `9c7d8649204e3de8e3f303d1888ac0200839d7b5bd6a550e3611d0fadaa1a60d` | P |
| ART-B1-085 | `art_source/sprites/lian_mage/skill_area.ora` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `bbbd87e9d68c5032327bf17246f8113460d6d4d44651f392f1c28c2ff94377cc` | P |
| ART-B1-086 | `art_source/sprites/lian_mage/skill_chain.ora` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `f2689a1141d1f24321e5bec61bc544e68724a93db734e47b84083217c4205c92` | P |
| ART-B1-087 | `art_source/sprites/lian_mage/skill_ring.ora` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `5dbd0b70f010d3d1f9cc1bac06a15ab90df316720f171ce047e2322036508719` | P |
| ART-B1-088 | `art_source/sprites/lian_warrior/attack_2.ora` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `3f71e510a82c0740159c96d07b85dea174b7fca867de38356609aa19ae5e603a` | P |
| ART-B1-089 | `art_source/sprites/lian_warrior/attack_3.ora` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `4e4f5673d14285711157be93c7e14bd15e6f52d449805eec19c0294f6e03f235` | P |
| ART-B1-090 | `art_source/sprites/lian_warrior/block.ora` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `7caa173b29c3906bcd4845920805cfda54c88b7feb60f87cdddf23f4bc8de11e` | P |
| ART-B1-091 | `art_source/sprites/lian_warrior/block_hold.ora` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `10db91f90af5eaa3f207f185b85a9a3c1de1db384e3c2e7ec4e22cdf4a1d2604` | P |
| ART-B1-092 | `art_source/sprites/lian_warrior/death.ora` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `19af9f9ca503182b1ae290073f5b42523fffb5ed90cbad64ca785c825d787f13` | P |
| ART-B1-093 | `art_source/sprites/lian_warrior/dodge.ora` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `e010f234dca039a74ce881628682efcd8dc913f7944e9e4420dcd24db1868798` | P |
| ART-B1-094 | `art_source/sprites/lian_warrior/fall.ora` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `bef9e1a084a3a1adaa23427784e021d742dcf47f10e32c2c03b86f49e9788c7a` | P |
| ART-B1-095 | `art_source/sprites/lian_warrior/hurt.ora` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `81fa68df3a099a2bdc198a26bb3b8ea45e80250f819253502859f290337c88de` | P |
| ART-B1-096 | `art_source/sprites/lian_warrior/interact.ora` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `d2c54f3802a16c753b33ed6fdaa0275e2ee6d1550e120cfc7ab8ca4860a41ae2` | P |
| ART-B1-097 | `art_source/sprites/lian_warrior/jump.ora` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `af33d82d0f8ac729b19638506f8bf4a9247c399a6aa6890694d70b43a59fd1bd` | P |
| ART-B1-098 | `art_source/sprites/lian_warrior/land.ora` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `29922e19634834aeee855507c24aad5b2e9efb52db6642c6999c2f24ddc2a728` | P |
| ART-B1-099 | `art_source/sprites/lian_warrior/skill_dash.ora` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `934917837df590df0f32ab3ce875df7ef6308fffee433e6155b58f2e5df049d1` | P |
| ART-B1-100 | `art_source/sprites/lian_warrior/skill_heavy.ora` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `c2ea934cfc6d461b9269e6d7146b833895494fdd94a20e45f51651297f836b35` | P |
| ART-B1-101 | `art_source/sprites/lian_warrior/skill_multi.ora` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `1b6bcf35991631e7601d9d4a7849db10b4960eb9f8f1af5f7e8ddbac975d00f0` | P |
| ART-B1-102 | `art_source/sprites/lian_warrior/skill_spin.ora` | Codex + Pillow 10.1.0 | 第 0 批修订璃安底稿、动画规格 §1、制作清单 C1/C2 和游戏战斗常量 | 按 96×128 源像素坐标绘制两职业姿势、发束及道具 | `c8a0e4403d1daf4b7efcff3c0765e69b82326b0aae8f5b54eb8cb19c1c6e4309` | P |
| ART-B1-103 | `art_source/vfx/warrior_slashes/attack_1.ora` | Codex + Pillow 10.1.0 | 动画规格 §1.1、CombatRules.WARRIOR.combo、PlayerCombat._warrior、Hitbox.setup | 逐帧绘制弧面、叠加光及尖端范围 | `392885caa659bd226edfaf143848214eee3d70f902ac3659e8ea97b588439f10` | P |
| ART-B1-104 | `art_source/vfx/warrior_slashes/attack_2.ora` | Codex + Pillow 10.1.0 | 动画规格 §1.1、CombatRules.WARRIOR.combo、PlayerCombat._warrior、Hitbox.setup | 逐帧绘制弧面、叠加光及尖端范围 | `3b3011694e690e890b094251ac61d8b82f06281496e01e11c20e4988623c8b4f` | P |
| ART-B1-105 | `art_source/vfx/warrior_slashes/attack_3.ora` | Codex + Pillow 10.1.0 | 动画规格 §1.1、CombatRules.WARRIOR.combo、PlayerCombat._warrior、Hitbox.setup | 逐帧绘制弧面、叠加光及尖端范围 | `7645f80f96387cd2407632cb4c3cdc198159a5d2d4206f6bd424ad3bb370b5e5` | P |
| ART-B1-106 | `build/art-preview/batch1/portraits_contact.png` | Pillow 10.1.0 | 本批七组 image_gen 立绘（对应来源见表） | 合并审阅图 | `df8ef0575888dda115ddf3af7c569eae11fc8a08fe6a9690a5b55e89f0b7155f` | T |

## 璃安主帧重绘候选（2026-11-19）

四张原图及其派生帧供内部选型，工具模型版本未披露。沿用本台账 T 类授权说明；公开展示、商用与再分发待项目方复核。输入为项目璃安设定板、中性胸像，法师另引用 A 战士原图。审阅拼图沿用输入素材的授权状态。

| ID | 路径 | 来源或处理 | SHA-256 | 类别 |
|---|---|---|---|---|
| LR-A-SRC | `art_source/sprites/lian_redraw/a_original.png` | OpenAI image_gen | `b0326b01ad06d1580feeed8710cb8d9ddf688ce1f88b8b3d5f79ac4dc9c1034f` | T |
| LR-A-HERO | `art_source/sprites/lian_redraw/a.png` | 同名原图，面积缩图、限色、像素修整 | `62e40006b65caefcc05a6717f76f02878c6c21336ec9fc6b09fd2ada78b82c87` | T |
| LR-B-SRC | `art_source/sprites/lian_redraw/b_original.png` | OpenAI image_gen | `4db00854b2a7670fc017080c08be58625dad03afbb86878185d4a1b83ca6b9bd` | T |
| LR-B-HERO | `art_source/sprites/lian_redraw/b.png` | 同名原图，面积缩图、限色、像素修整 | `30cb9bbebe42dd8861b0e23f520591c9eb040ce7b4acb12f4329d32fae3f41f9` | T |
| LR-C-SRC | `art_source/sprites/lian_redraw/c_original.png` | OpenAI image_gen | `ad1f987795a989230cf03a7882c8ced0525f2e84ee40d9fe3bbb931633c0aea9` | T |
| LR-C-HERO | `art_source/sprites/lian_redraw/c.png` | 同名原图，面积缩图、限色、像素修整 | `02f6c915285030aab94c527673a5753d9ed320167b24a2a1c32d94f65977f9db` | T |
| LR-MAGE_A-SRC | `art_source/sprites/lian_redraw/mage_a_original.png` | OpenAI image_gen | `a47b68b444e52cca7e165084988a18fde9dd05b9098244057861881da0107166` | T |
| LR-MAGE_A-HERO | `art_source/sprites/lian_redraw/mage_a.png` | 同名原图，面积缩图、限色、像素修整 | `e45dacd1ad80ad43b20ba34924670ac31c6e49362a919efa848cba093bf80d76` | T |

## 璃安 A 定稿与双职业动画（2026-11-19）

用户通过 A。下列 SHA-256 对应当前资源；前批同路径记录保留为历史版本。战士源自 LR-A-HERO，法师源自同比例 LR-MAGE_A-HERO。图层拆分、关键姿态、关节变形、发梢与披风摆动、武器边缘及握把修整使用 Pillow / OpenCV。授权与公开使用条件沿用本台账 T 类；审阅附件为相应资产的衍生预览。

| ID | 路径 | 交付物 | SHA-256 | 类别 |
|---|---|---|---|---|
| LR2-001 | `game/assets/art/sprites/lian_warrior/idle.png` | PNG | `9f5ff0f6a9a51c59a506635b978498e7508407fab86ef29f2452b5390e9bd5d7` | T |
| LR2-002 | `art_source/sprites/lian_warrior/idle.ora` | ORA | `ffdbba94150b4d86cf5cdead204fc41f57341f831615f2c091bbbe09fbac307f` | T |
| LR2-003 | `game/assets/art/sprites/lian_warrior/run.png` | PNG | `0b832560722287cf31852d6b6898c3d229f0ec68c077420e335da9f816de77b1` | T |
| LR2-004 | `art_source/sprites/lian_warrior/run.ora` | ORA | `9412c04ff70dcf4bde800e7eedc5b322be5f75a461c80fe77ae23f411d1c4c37` | T |
| LR2-005 | `game/assets/art/sprites/lian_warrior/jump.png` | PNG | `0520387cc59946109b737816e3e3c9965536ab365574d2003cbc3ba8d53cbe90` | T |
| LR2-006 | `art_source/sprites/lian_warrior/jump.ora` | ORA | `4edee471899b72b4ca842735627d372ab067346f28c86f3830e0d7298867d462` | T |
| LR2-007 | `game/assets/art/sprites/lian_warrior/fall.png` | PNG | `39b3e99f7f29ec55713b1d8165e01aa433c89941c8144854b6ccc26ea2e0848c` | T |
| LR2-008 | `art_source/sprites/lian_warrior/fall.ora` | ORA | `b02062ff9b91a2191efffefe900d4d06ae26351994b46644277faf85fdc2a64b` | T |
| LR2-009 | `game/assets/art/sprites/lian_warrior/land.png` | PNG | `45ba62a99cf86eec5fbdb995557c90cc4e7ebecd5b153bbf42640a6965d59b3c` | T |
| LR2-010 | `art_source/sprites/lian_warrior/land.ora` | ORA | `303f8df13f848e01d1485eff867cca3679016311ded3d14a8a58447689e725c8` | T |
| LR2-011 | `game/assets/art/sprites/lian_warrior/dodge.png` | PNG | `28af967e25e7c30a167cbb8daee477ba72409ceb0d4a915ab8ca080b6669cdfc` | T |
| LR2-012 | `art_source/sprites/lian_warrior/dodge.ora` | ORA | `dec393d8ca94588c28ccbe633a4ec7f6ce53b439be868438c5b79a742d7c9938` | T |
| LR2-013 | `game/assets/art/sprites/lian_warrior/hurt.png` | PNG | `34abfa27e4870c783e4eebfe07a7f4028f21776e8211f05a22055a776e498f6b` | T |
| LR2-014 | `art_source/sprites/lian_warrior/hurt.ora` | ORA | `a02e68bce80ff1587a32afeb6ffe82cef9068b126768e971bcf5b3cc0cff7465` | T |
| LR2-015 | `game/assets/art/sprites/lian_warrior/death.png` | PNG | `4b41589510351417da526ffdec4666bacb84d9b619721bd1a09dcdbce2768595` | T |
| LR2-016 | `art_source/sprites/lian_warrior/death.ora` | ORA | `2fea1aea11f338788a2f98d0b1272b9a94a9a7b5bfd47328761abe4bba8ddacd` | T |
| LR2-017 | `game/assets/art/sprites/lian_warrior/interact.png` | PNG | `0aef19eb272b9e8bbdbf4d08a426ed613becea8a2a4b1883aeaaa47eec6c0b6c` | T |
| LR2-018 | `art_source/sprites/lian_warrior/interact.ora` | ORA | `1b6b1c82e5128d6838773bd78f2e46ef894a884695b8296e8515383bb229cf3b` | T |
| LR2-019 | `game/assets/art/sprites/lian_warrior/attack_1.png` | PNG | `e724135e69f4d6932e091a80a2f916dd9797c4d7aea195173e670908f4bcb69d` | T |
| LR2-020 | `art_source/sprites/lian_warrior/attack_1.ora` | ORA | `c3a55a24b8a2f0eed2382685a96e65ff1e67bd31468a491631f9ecf840e9763b` | T |
| LR2-021 | `game/assets/art/sprites/lian_warrior/attack_2.png` | PNG | `249b855d5eaadeea44f8153f335bae1030c73eb9c084a43257afa042a63a94c5` | T |
| LR2-022 | `art_source/sprites/lian_warrior/attack_2.ora` | ORA | `2ff8314c3ebcb40f3f5e1abc4772e0476c6e051344efb3f7bb1434b9c4b88fbe` | T |
| LR2-023 | `game/assets/art/sprites/lian_warrior/attack_3.png` | PNG | `701a38ceb5a9ab36115a4c6522caad48c85c992622de890c4c2fd72571e48712` | T |
| LR2-024 | `art_source/sprites/lian_warrior/attack_3.ora` | ORA | `f9d4b3a77e632890ba5dd90db92de9a6a4fd368452f22720bc6ac53dbe4b19b2` | T |
| LR2-025 | `game/assets/art/sprites/lian_warrior/block.png` | PNG | `82954e054f51819268e1ddde2f8ab52ceec608c559fa327ee5d5fa77debdc0ab` | T |
| LR2-026 | `art_source/sprites/lian_warrior/block.ora` | ORA | `5839f73f2b5fcfe83723ba1c6c5bd6dba0b19050b9200c46675352fca43b94b6` | T |
| LR2-027 | `game/assets/art/sprites/lian_warrior/block_hold.png` | PNG | `e5365422c31945738422ed8820c6b41e82e683c0f3f9f7c88016c18677897b3e` | T |
| LR2-028 | `art_source/sprites/lian_warrior/block_hold.ora` | ORA | `37f5538461b046deb136d878acdaace80473570d0c493f7c98c7f9661cb9cade` | T |
| LR2-029 | `game/assets/art/sprites/lian_warrior/skill_dash.png` | PNG | `490271cdec3874c02de691605db6e56e8e0fa9f85e8b856e2fded215ca77bbd2` | T |
| LR2-030 | `art_source/sprites/lian_warrior/skill_dash.ora` | ORA | `301881c8c6d2a484782b73f823815ca24fde5478a7a426c623295918d2ff8bce` | T |
| LR2-031 | `game/assets/art/sprites/lian_warrior/skill_heavy.png` | PNG | `d6534e9eff56616325a4e4bd3187fe18eaf58fa0a7cd60ffaba44687ac44de8a` | T |
| LR2-032 | `art_source/sprites/lian_warrior/skill_heavy.ora` | ORA | `389c9ed01eaa35b749b4547ebaf3d81ae463a74f65db289bcd0c9c802f4d683a` | T |
| LR2-033 | `game/assets/art/sprites/lian_warrior/skill_multi.png` | PNG | `d432e6b10c7971bdf07998b248c2ac731228742507bda992292fdf7c04f4501f` | T |
| LR2-034 | `art_source/sprites/lian_warrior/skill_multi.ora` | ORA | `76414f7f414e8edeb7e22f4b98bb9988b1161f6a58a16ebc29c1cd192713d5c5` | T |
| LR2-035 | `game/assets/art/sprites/lian_warrior/skill_spin.png` | PNG | `9a1f594403e0de43c358a4085a6b06cc3c99ea1790d63a652638555383c8caad` | T |
| LR2-036 | `art_source/sprites/lian_warrior/skill_spin.ora` | ORA | `fad82e1a2cc750aff5e31e4f58aea1263be77023e88ef620add0a8b2e4be467e` | T |
| LR2-037 | `game/assets/art/sprites/lian_mage/idle.png` | PNG | `3cb25a920a044cf910e450147843037755164d6fcbe263112e2d16ca6a3af2b1` | T |
| LR2-038 | `art_source/sprites/lian_mage/idle.ora` | ORA | `43b0ad1ac498f50b18cef8a1475079dea1e81e047f4e32d4dcd1286586c94c44` | T |
| LR2-039 | `game/assets/art/sprites/lian_mage/run.png` | PNG | `e16dada40f4bca6e3f29cbbaaf34952c082b1e0fe33716097ad33373044ed8d3` | T |
| LR2-040 | `art_source/sprites/lian_mage/run.ora` | ORA | `448ba830c503d0a43db47fdcd658c23299377259c01aa3bb316fc67b6ccd0c75` | T |
| LR2-041 | `game/assets/art/sprites/lian_mage/jump.png` | PNG | `0ddcc3f2656e4a9f4b248762236f65529598ba90e0aeb64a3adf3fd11ee75bba` | T |
| LR2-042 | `art_source/sprites/lian_mage/jump.ora` | ORA | `f879d6e5a07c241499e069a6108be6055d28d3faae3b5cf56b1014ccb4548c9d` | T |
| LR2-043 | `game/assets/art/sprites/lian_mage/fall.png` | PNG | `e73362c51e6d2c8bc242aea1c480a4218161ab5f74687d01cea601ca74983ff1` | T |
| LR2-044 | `art_source/sprites/lian_mage/fall.ora` | ORA | `803d9a9c9811924da74bb6b01d33c7d27d09b481b2a670ed06a9a9533e3b4b57` | T |
| LR2-045 | `game/assets/art/sprites/lian_mage/land.png` | PNG | `4c54f892302b4757f0a734d68cd6f55b54735e717f62d3f51a480c36c450f680` | T |
| LR2-046 | `art_source/sprites/lian_mage/land.ora` | ORA | `fdc5d430825951413e97481820a25e34b83a95ce697b7deb82c87f94631193c0` | T |
| LR2-047 | `game/assets/art/sprites/lian_mage/dodge.png` | PNG | `4eee02005deced493b0a0302a7702c9bb6e831ef90dceef66c7e456fcf7b8652` | T |
| LR2-048 | `art_source/sprites/lian_mage/dodge.ora` | ORA | `2133808da8b3064779e1b1004baa2f6e8a7bcb1aa99965c1b46f6b5e66d30bdb` | T |
| LR2-049 | `game/assets/art/sprites/lian_mage/hurt.png` | PNG | `00fa07a66fe101d0f63c150f76b741495b43b59c3b45bbebd3f2451b707054fc` | T |
| LR2-050 | `art_source/sprites/lian_mage/hurt.ora` | ORA | `bbcb9f3178bb8499d0d54d73d9553e843a5f8c7808fdf2b92da0e9359e509c91` | T |
| LR2-051 | `game/assets/art/sprites/lian_mage/death.png` | PNG | `561d4c58271afc017ee8aa6b89a71d38ecfeaa6233044e7831633c9d4bc2ced4` | T |
| LR2-052 | `art_source/sprites/lian_mage/death.ora` | ORA | `f0e90cff991a84eedaab5a96e9c114e0cdd84e04acc4b28f8a240f14bf4df648` | T |
| LR2-053 | `game/assets/art/sprites/lian_mage/interact.png` | PNG | `d5e37b1e179726a12286fe7c4970f111c3c6838b49afdae9646e9b23c5cd5d89` | T |
| LR2-054 | `art_source/sprites/lian_mage/interact.ora` | ORA | `a1152e59023814d5e87f9a8dfd3ff8e8a47ee3ad9b82c6d54fe90674d813f5cf` | T |
| LR2-055 | `game/assets/art/sprites/lian_mage/cast.png` | PNG | `00ec0c0e4a3b3eab7a6cb9b077c3c2870aaea34b2cde4462b62799873d072a79` | T |
| LR2-056 | `art_source/sprites/lian_mage/cast.ora` | ORA | `61d12dd1ee1a1bd69c7a5c5b59d6a440a40e0bac6efb01b4dc6445c5cc9b8fc6` | T |
| LR2-057 | `game/assets/art/sprites/lian_mage/charge.png` | PNG | `22fd42cfcd76f76865536da4d9e3446bdda73cb1b8ea15ec70f93082c5b72061` | T |
| LR2-058 | `art_source/sprites/lian_mage/charge.ora` | ORA | `ae6cc7f829ce1787fe2a302dfd784dfd994edfebad3e5c832237946ea0081bf7` | T |
| LR2-059 | `game/assets/art/sprites/lian_mage/charge_hold.png` | PNG | `5c7025ff9a7ab8008abf8160d0e76615050f6fb49ef85fa0f1cee7921e9f3325` | T |
| LR2-060 | `art_source/sprites/lian_mage/charge_hold.ora` | ORA | `21f2c79bb1379842d39a09f0319e96b40feef7e5723f9cf2c710cfef08366f7e` | T |
| LR2-061 | `game/assets/art/sprites/lian_mage/cast_charged.png` | PNG | `c2bcb70daa475562df74995a1abb82ed14a570592dfbffce9880e11c473d7d54` | T |
| LR2-062 | `art_source/sprites/lian_mage/cast_charged.ora` | ORA | `65d952c0b8443684b4ce291d93b28d0b2ec1986d0f9f5ddcb2dde056920067f6` | T |
| LR2-063 | `game/assets/art/sprites/lian_mage/skill_area.png` | PNG | `7e140f649afcf3f812f9c41a9dd44b5f1df00b01f60a4886a05f37c110f30895` | T |
| LR2-064 | `art_source/sprites/lian_mage/skill_area.ora` | ORA | `be24b0ccf26756c1cc5d99b18f65ff9b439c04d2426c38e27b50b7654991107e` | T |
| LR2-065 | `game/assets/art/sprites/lian_mage/skill_ring.png` | PNG | `429aba5dd4e5c3802127bd074b88f01094b4ab6382851e167a6b62fcac1a93e1` | T |
| LR2-066 | `art_source/sprites/lian_mage/skill_ring.ora` | ORA | `ce8ed141f186c50b091af78683ec038599dfdda47b5e13fff4cec410037009a9` | T |
| LR2-067 | `game/assets/art/sprites/lian_mage/skill_chain.png` | PNG | `0e224e6a5e3fcd7aeff620a2e38f3972a38567354eb37e410f535534185dee11` | T |
| LR2-068 | `art_source/sprites/lian_mage/skill_chain.ora` | ORA | `4302946b38e3101137548f88e2f48116eff9cbc8f88d2e8e67ac78ffde9b8308` | T |
| LR2-069 | `art_source/sprites/lian_redraw/model_sheet_a.png` | 主帧比例与配色表 | `72004b713e10500a5584b75d9ce360f0a6fa30d2c6dc6ed4f96fe34c07781aaa` | T |

## 第 2 批现有敌人、技能特效与接口清单

本批接手工作区已有素材。来源为项目内网格绘制脚本 forest_common、mine_and_elites、warden、skill_fx 和 grid（Pillow，原生成版本未记录），敌人、技能范围和时序来源见各 manifest 的 _timing_source。PNG 为合成或 Boss 部件，ORA 为可编辑图层，JSON 为接口数据。沿用本台账 P 类使用条件。逐份核对已有分层及导出图，公开授权由项目权利方决定。

| ID | 路径 | SHA-256 | 类别 |
|---|---|---|---|
| B2-REV-001 | `art_source/sprites/breakable_rock/medium/broken.ora` | `10be0c505f17efe2aaa3564c105300d7196b53fd9d8eb50b26344df154bd06a1` | P |
| B2-REV-002 | `art_source/sprites/breakable_rock/medium/cracked.ora` | `dd9411810cf5282efdaacf4da20113af9f42df71392d910be35915936e23bbd0` | P |
| B2-REV-003 | `art_source/sprites/breakable_rock/medium/intact.ora` | `90898116237ad157c0ee04cd9c4698d304b458f222416992213655746e14f846` | P |
| B2-REV-004 | `art_source/sprites/breakable_rock/small/broken.ora` | `3b4af54e6e23ea6cbfc2beacc7d4e0e2dc3716b519f46b869210bfd47acf54f2` | P |
| B2-REV-005 | `art_source/sprites/breakable_rock/small/cracked.ora` | `190167384534d2cd88491d3c20423dfff2aae1d623bd64c86a41d54992292846` | P |
| B2-REV-006 | `art_source/sprites/breakable_rock/small/intact.ora` | `4c799197852388a0cb390072c9e3708ca680d88a6a087eab0cc64c01d1ab0a5b` | P |
| B2-REV-007 | `art_source/sprites/breakable_rock/tall/broken.ora` | `7b8a57c04217d11f114d9cca7ec53c4e8331bab51483b0fc1097a643a8ae061a` | P |
| B2-REV-008 | `art_source/sprites/breakable_rock/tall/cracked.ora` | `af58da00818ca0659f1103f1bf8b94167e636cd4817c7bcfd1163a56541669fb` | P |
| B2-REV-009 | `art_source/sprites/breakable_rock/tall/intact.ora` | `8cbbd258e265b1a03dfc0e88b94c34d4a592dbdd0bec37c7926bd1edd8a38947` | P |
| B2-REV-010 | `art_source/sprites/crystal_sentinel/attack.ora` | `e6b64252e889f023a7eb35b6d453237ba1b6f8f71853736a3c473e87918c9872` | P |
| B2-REV-011 | `art_source/sprites/crystal_sentinel/death.ora` | `db5253ccfc6520657bba0f3abeac4eb9e8c3f82b0282f92344d1c164cd897e76` | P |
| B2-REV-012 | `art_source/sprites/crystal_sentinel/hurt.ora` | `f510f522f2f31ddf1b582ad8a02f3b743f87b9842f004fd3764e04989b9369f0` | P |
| B2-REV-013 | `art_source/sprites/crystal_sentinel/idle.ora` | `9b6702463a5e97bbdbe521a3cad65778bb205b15016ca62e8a5eab6e596dd1dc` | P |
| B2-REV-014 | `art_source/sprites/crystal_sentinel/recover.ora` | `bb13bb43eedae6184b4341f1d6f459bf3c502ae7cd8aac9682f60088e3a860e5` | P |
| B2-REV-015 | `art_source/sprites/crystal_sentinel/telegraph.ora` | `43c4bd15347025d3756503336c4b74924314659e50f58107b6151207d56dbb19` | P |
| B2-REV-016 | `art_source/sprites/echo_remnant/attack.ora` | `c080ed1b0dd9038b07f4a8a6ea41fe5977ee051cf0aaea1ae87134c4fc539203` | P |
| B2-REV-017 | `art_source/sprites/echo_remnant/death.ora` | `70c9320bd96c7d10ec02f13efb5721a742829051a812beb95e24834abf6484ea` | P |
| B2-REV-018 | `art_source/sprites/echo_remnant/hurt.ora` | `69672bbbe551b64afcc254695e144cdfa3da6296ba9aed4edd2cac31fd3d46a3` | P |
| B2-REV-019 | `art_source/sprites/echo_remnant/idle.ora` | `403956b4abd4d684092460b27c2fc488104d7d561d8e0a24a218e11ee7960aee` | P |
| B2-REV-020 | `art_source/sprites/echo_remnant/telegraph.ora` | `c138db0214a812395889bbc1348449acd56db6fe4b4aa6aa040423cad2596a51` | P |
| B2-REV-021 | `art_source/sprites/echo_remnant/walk.ora` | `e3c3da270ac0248952e0d942a0d4bc2b431f560558376e391dca4884fc4cf6ad` | P |
| B2-REV-022 | `art_source/sprites/forest_rootbinder/death.ora` | `0b21574a4740e1202b4e8729ef70b4414260ee241e5116a6f41c4aace000885a` | P |
| B2-REV-023 | `art_source/sprites/forest_rootbinder/grasp.ora` | `922c75513f5b703a05e5258aa6e4fa6171cda4e465c1fa89c2a8d647e88f8e50` | P |
| B2-REV-024 | `art_source/sprites/forest_rootbinder/hurt.ora` | `61adaf09c16ee735fed7d16e0fe023d12ef23f7db359f20a9f2129d73dedd819` | P |
| B2-REV-025 | `art_source/sprites/forest_rootbinder/idle.ora` | `a1de2baf482e3575b243a32c1f0b74e3bf476e52f5e94d6740f5d9d2e8eee170` | P |
| B2-REV-026 | `art_source/sprites/forest_rootbinder/recover.ora` | `ccbaa5199d0e3cef7f05986c05d07f1c12f14d9a73afd3db51a6e3b4aea6ebed` | P |
| B2-REV-027 | `art_source/sprites/forest_rootbinder/sweep.ora` | `e72580ba3a26f7771882ae7fa419794a507baf7efb4aca6f0c864bf9f01f3ca6` | P |
| B2-REV-028 | `art_source/sprites/forest_rootbinder/telegraph_grasp.ora` | `0bdd7d92ab407d21744c3ae03e1f7cbe22769e151f0feb1871d4dcc8cb230f84` | P |
| B2-REV-029 | `art_source/sprites/forest_rootbinder/telegraph_sweep.ora` | `65b9ea4cfcfd291bfaad22cf27643f38470e9c655b75fed878b08d476b288d5e` | P |
| B2-REV-030 | `art_source/sprites/forest_rootbinder/walk.ora` | `345cfe77fb4d94d9c59995d9cb6eac2785e9a0948af730fc6f80e7dea7c2ccf3` | P |
| B2-REV-031 | `art_source/sprites/mine_heavy_guard/attack.ora` | `0de45717e2ce5cc765eb801d832625b0f986e398cc2cf0a829a76c53e0fa7fdb` | P |
| B2-REV-032 | `art_source/sprites/mine_heavy_guard/death.ora` | `53cedbd95105504364e4146bc6b36552aeb155f7c2cef3879eeda4fff3c4f678` | P |
| B2-REV-033 | `art_source/sprites/mine_heavy_guard/guard.ora` | `4b4affb038b9fc644339dfb138b1a1049e272d0e4104411138e31d33d83773c7` | P |
| B2-REV-034 | `art_source/sprites/mine_heavy_guard/hurt.ora` | `a7d7b1e62da9d74b90bf433ecfdcd086b1ed4a93e821f1e1030c8413462d47f6` | P |
| B2-REV-035 | `art_source/sprites/mine_heavy_guard/idle.ora` | `b36f004090ade33e90876f36bf665250afb04d02876d76dc75ee48605ccbf3a2` | P |
| B2-REV-036 | `art_source/sprites/mine_heavy_guard/recover.ora` | `77b2604b3465a63d660c89848593dc758ba8e3c67ac8158faa71665fe8678382` | P |
| B2-REV-037 | `art_source/sprites/mine_heavy_guard/telegraph.ora` | `6b9914e77edb6610292c19751b0ccfcb7cea860e017105dc4432b4bade1fd34e` | P |
| B2-REV-038 | `art_source/sprites/mine_heavy_guard/walk.ora` | `fa3c725702677830402e94d283c302009acb4e82767507d05b710cce7a306ae2` | P |
| B2-REV-039 | `art_source/sprites/mining_construct/attack.ora` | `750c9665d712ef42aa9b79f730c0035fa3888bba6272802b7073936355ba77d9` | P |
| B2-REV-040 | `art_source/sprites/mining_construct/death.ora` | `f2b5fa79f7614a2cb4b4a2db54fb638637fa163735eb357047541542841612e6` | P |
| B2-REV-041 | `art_source/sprites/mining_construct/hurt.ora` | `92de9e930a0bd3ff845dd4270396abcace605015013b5f3cb64c88c61904b601` | P |
| B2-REV-042 | `art_source/sprites/mining_construct/idle.ora` | `23e74b9d68b7c45db60571be18e1cac3c63ef3d8254df01816d10c1db3b921de` | P |
| B2-REV-043 | `art_source/sprites/mining_construct/recover.ora` | `f48e9bd4ee7ce6a075f189afcc9be27982150449b22a8d17de1cc9337be0317b` | P |
| B2-REV-044 | `art_source/sprites/mining_construct/telegraph.ora` | `dd0f1c777d2bb8f6b4104a301a5479e8ebc3925f82959412457a31cefbfdddf2` | P |
| B2-REV-045 | `art_source/sprites/mining_construct/walk.ora` | `92af380fef96d06bba799e59d258ee616565e03f28625787f8f54b69f89dfe44` | P |
| B2-REV-046 | `art_source/sprites/moss_shell/attack.ora` | `0901872a16ee7aa665da783da07a288561b814f68bd41a11d2e132e1c150dfda` | P |
| B2-REV-047 | `art_source/sprites/moss_shell/death.ora` | `103309b1457e8ad171f52cba1294e4023869e3835e8cd8f6c49d87cb3d191af8` | P |
| B2-REV-048 | `art_source/sprites/moss_shell/hurt.ora` | `2af73d87d12dab5dbfc42d3ff71e69c390a1c163bbd6af8843195cc1be10f362` | P |
| B2-REV-049 | `art_source/sprites/moss_shell/idle.ora` | `75a5cda7ce71d3a2a096ddc70b754c78c704eecbf4e11eced0fc0efce7e74950` | P |
| B2-REV-050 | `art_source/sprites/moss_shell/recover.ora` | `6c0b3d104641849a15766f51ff64e7a55e62d842a9e3b61165b39b0d38da2e0f` | P |
| B2-REV-051 | `art_source/sprites/moss_shell/telegraph.ora` | `b6b314e0d3f61fe2e76b94a88ab4dd00bfd942c52f62acae2df32312fc54bf96` | P |
| B2-REV-052 | `art_source/sprites/moss_shell/walk.ora` | `2af0df5f74f69465b879dfc286db57f30a1b729f7fdcaed56d26688b7de58cc9` | P |
| B2-REV-053 | `art_source/sprites/rain_wolf/death.ora` | `071b6576e8db8f3b0d75628b4531143856374328cf55c044c52792544454f9d1` | P |
| B2-REV-054 | `art_source/sprites/rain_wolf/hurt.ora` | `8a2b314460393335d2ee0f465b7a2c347060d2b7a1ae9e1de3e0f3d77979a9a6` | P |
| B2-REV-055 | `art_source/sprites/rain_wolf/idle.ora` | `43a2a6cae41e9e3689d3413be6277c228fdbe7f1e1f593427d3c8ed3b8d77a54` | P |
| B2-REV-056 | `art_source/sprites/rain_wolf/recover.ora` | `ff0692fe679e283a38942883c2285185ffb736b7cca2238e093651d613902684` | P |
| B2-REV-057 | `art_source/sprites/rain_wolf/run.ora` | `9fd12a9febca4763f0c4392a124879d65804cfa6f7857e55ffc1df685dcaa86c` | P |
| B2-REV-058 | `art_source/sprites/rain_wolf/stagger.ora` | `886084a2c12edc7070a5a4017b9099f026cf34a0c9f2bf3cf581b6494c1aecd2` | P |
| B2-REV-059 | `art_source/sprites/rain_wolf/walk.ora` | `d6aff9f20c7b39d3882d416b896391fe3327f68062df65c74cb32c06b12f7f10` | P |
| B2-REV-060 | `art_source/sprites/thorn_vine/attack.ora` | `70593a4b47d01df93148ec793d807f8c25507c728b55577bccc8f534e0dfcde8` | P |
| B2-REV-061 | `art_source/sprites/thorn_vine/death.ora` | `44c64f6827e782297794940da0f502100ffc4bde810f80fc44c29e7e67e531b5` | P |
| B2-REV-062 | `art_source/sprites/thorn_vine/hurt.ora` | `e4492f78a2010be62df68da327b41fce90fb4f7095a956b78d7895b479e71fca` | P |
| B2-REV-063 | `art_source/sprites/thorn_vine/idle.ora` | `d39ea16a5630191792e307af8299f9e18ec8fa0d0ef6f3ad8606693b92d10d9f` | P |
| B2-REV-064 | `art_source/sprites/thorn_vine/telegraph.ora` | `6884ef79fa4dc5164033964f1c7ed4fd30043577c042b05243cae8d23646e1a9` | P |
| B2-REV-065 | `art_source/sprites/training_dummy/hit.ora` | `3e6b2215a684ca8e2e2b6f8348911e242ddab8bb30b55e25068de026c025f8db` | P |
| B2-REV-066 | `art_source/sprites/training_dummy/idle.ora` | `ada926bd301236a0877022f86c139a405675a52e3aaea48ad0e30d238a328700` | P |
| B2-REV-067 | `art_source/sprites/warden_echo/phase_1/idle.ora` | `875b24c6509af61f8f6a0293bc1fb9b612f87e13080c1a6b040500317ebd9f54` | P |
| B2-REV-068 | `art_source/sprites/warden_echo/phase_1/recover.ora` | `d6122257d820c7ec91a80b4834a502fe1e95994e5359f647d4380d0435fb1925` | P |
| B2-REV-069 | `art_source/sprites/warden_echo/phase_1/ripple.ora` | `6a9e689fb046566795c8a38daade8cd7ddf4ed49c25ee1ab124f5819d70546a8` | P |
| B2-REV-070 | `art_source/sprites/warden_echo/phase_1/slam.ora` | `77df6b3d11dd157069d02961349ee78d4bb866639bc57f2694a24ae784c3ee81` | P |
| B2-REV-071 | `art_source/sprites/warden_echo/phase_1/stagger.ora` | `fa8e51c96bcde48a4726e17e4dc2107e50574c9995b489158fca5e561db43e08` | P |
| B2-REV-072 | `art_source/sprites/warden_echo/phase_1/sweep.ora` | `839aecc6ef6a167107caa656fa485137430af582a9b189c351dfc71784ef9abe` | P |
| B2-REV-073 | `art_source/sprites/warden_echo/phase_1/telegraph_ripple.ora` | `daca4edeb5d938d9ba3e677de3ab07174122c590653a5adbdaace724048f2823` | P |
| B2-REV-074 | `art_source/sprites/warden_echo/phase_1/telegraph_slam.ora` | `9b73eeb5948b7d690fa414e9c2e017e7cf540ed0d908e5813be09c910225e2c8` | P |
| B2-REV-075 | `art_source/sprites/warden_echo/phase_1/telegraph_sweep.ora` | `093d88ff2025e9726334ee1991aa6467438eec40aeb2c8d052c2b45a08015ffa` | P |
| B2-REV-076 | `art_source/sprites/warden_echo/phase_1/transition.ora` | `4c63c36b6cc5456fc2e708cfd0a1ab5d142ef5ec17ea33e739eae86275198d52` | P |
| B2-REV-077 | `art_source/sprites/warden_echo/phase_2/crystals.ora` | `5d841d00363b4124d963702b339959cdb6e4745a7b47c8ab0b8ebaf75bb31dc3` | P |
| B2-REV-078 | `art_source/sprites/warden_echo/phase_2/echo.ora` | `3d869da06f5c8cd42934391d0ce8e809f9e1fec5bd9cfb169cfd3d7c2634efaf` | P |
| B2-REV-079 | `art_source/sprites/warden_echo/phase_2/idle.ora` | `959c2a58cad1f1120e087e30547c1a7366611924a914d3f12dd3eea8700dcbae` | P |
| B2-REV-080 | `art_source/sprites/warden_echo/phase_2/recover.ora` | `2307f662208521a0cb2ea665a71475d1bb18752cf161d45130c66f98efb59659` | P |
| B2-REV-081 | `art_source/sprites/warden_echo/phase_2/ripple2.ora` | `1ef89238915ce4d80614e8b4b9dd204f913e849c749151bb9d9aa7dc2b81f872` | P |
| B2-REV-082 | `art_source/sprites/warden_echo/phase_2/stagger.ora` | `f73050f86f69929cecc3143925a0dc9292e945eb9cde3741224789e75553c186` | P |
| B2-REV-083 | `art_source/sprites/warden_echo/phase_2/telegraph_crystals.ora` | `ebe2bbc74e2cb3eb6e411a8edd722270e36725e6df70df5253abc9fe57c5466b` | P |
| B2-REV-084 | `art_source/sprites/warden_echo/phase_2/telegraph_echo.ora` | `7a6a48102a6140703e7aa434aee4a12d7750e57045c73076bcc4b5757f777306` | P |
| B2-REV-085 | `art_source/sprites/warden_echo/phase_2/telegraph_ripple2.ora` | `1172542c11fe6f5de71788221eba189feef714829a62b601ffe471aa9be1161b` | P |
| B2-REV-086 | `art_source/sprites/warden_echo/phase_2/transition.ora` | `829ead0db0c156d8d7758bab8d7c1166f4fb9ef09064611b509f0f1b843315ac` | P |
| B2-REV-087 | `art_source/sprites/warden_echo/phase_3/crystals.ora` | `106426759197ae4fd203dd4ef938e0615159986d10238e5f0b384ef300c76f0b` | P |
| B2-REV-088 | `art_source/sprites/warden_echo/phase_3/dead.ora` | `7f7534e78462add87b9c8232ac82bfa304117d92b0253308d0b1946b73967e8d` | P |
| B2-REV-089 | `art_source/sprites/warden_echo/phase_3/exposed.ora` | `63cb34fa140eb94ae2962c12da44ace65c0f107835c12f3dade1c373aad334a1` | P |
| B2-REV-090 | `art_source/sprites/warden_echo/phase_3/idle.ora` | `3f3e15e10c44fa4daf591194806069298dd4920c3c9d1da61d412acaa1531896` | P |
| B2-REV-091 | `art_source/sprites/warden_echo/phase_3/recover.ora` | `c1ceaf52231007b982e50f1bb9878f7a10b4e9fed899139812b21cc86354c082` | P |
| B2-REV-092 | `art_source/sprites/warden_echo/phase_3/slam.ora` | `421eafb29956996833f56733d10b9961f18e094ffa01f8f676508eb1b3c6cb41` | P |
| B2-REV-093 | `art_source/sprites/warden_echo/phase_3/stagger.ora` | `f43a14ce6c8b41cf12018bd7d138092321429eedcbf8cc3f31442a6bd98796bb` | P |
| B2-REV-094 | `art_source/sprites/warden_echo/phase_3/sweep.ora` | `6c4e849fbdf6dc3af8a6992459fe8496fd2ea274a2254aa0a7b501d12d513f87` | P |
| B2-REV-095 | `art_source/sprites/warden_echo/phase_3/telegraph_crystals.ora` | `bc19aaced482d882d855ce8e760f792d2659704b011f5fec451dfa6e72b786ab` | P |
| B2-REV-096 | `art_source/sprites/warden_echo/phase_3/telegraph_expose.ora` | `0636ad7e835b8c86fb1811ca319279374899a9af6087f3d33f8b77291552c15e` | P |
| B2-REV-097 | `art_source/sprites/warden_echo/phase_3/telegraph_slam.ora` | `cb2f246a046de553b9f3d6442a908037bc44b8ef99ddc7b55630603559f33766` | P |
| B2-REV-098 | `art_source/sprites/warden_echo/phase_3/telegraph_sweep.ora` | `a4e644c366290adce5fd26ce5d4477b82efdda13d21ff5548093df6907d23f93` | P |
| B2-REV-099 | `art_source/vfx/mage_area_frost/skill_area.ora` | `801ba06651a854fc154b0cb4e825043dca95632772ef19c444123deb5240af91` | P |
| B2-REV-100 | `art_source/vfx/mage_chain/skill_chain.ora` | `a862f6e072d16c62d5dd031dff84b1641d1ad2455c4dd43bae80666ac83c5abc` | P |
| B2-REV-101 | `art_source/vfx/mage_skills/skill_area.ora` | `ee087ed3e7dfe4e5b13a89e875d400c2d99b1ddf17321ef62f9cb3c3d30d296a` | P |
| B2-REV-102 | `art_source/vfx/mage_skills/skill_ring.ora` | `6d5e04ec45f5a0fbc558d6365b2ea1136e6cd6f4f61448912b374a2d02dda776` | P |
| B2-REV-103 | `art_source/vfx/mage_starfall/skill_area.ora` | `b9c26ecdc14ab85a478b09c4db85f0d8e6aa245d7e957e453ad6221e61bd1417` | P |
| B2-REV-104 | `art_source/vfx/mage_starfall_frost/skill_area.ora` | `9ce3abfaf628262eeb8bb8ad1eac43bc323c34add74a9b2475789abb2de8be92` | P |
| B2-REV-105 | `art_source/vfx/mage_starfall_thunder/skill_area.ora` | `a4d8078f73bca97e29a98b919ab21471039016b4ecf8524261dd9f98315c0dba` | P |
| B2-REV-106 | `art_source/vfx/warrior_dash/skill_dash.ora` | `e67ce062e72f6df335b74943e0aaa6d8950e8143388cd67377630df4b54cdb60` | P |
| B2-REV-107 | `art_source/vfx/warrior_dash_long/skill_dash.ora` | `27bda817694bc66403b32c187608dc644924c909888496b34e63d8b5d11032e6` | P |
| B2-REV-108 | `art_source/vfx/warrior_skills/skill_heavy.ora` | `0c24da63239feee1b69f4d3723f4ce30655eddd447ac66eb9f25bffe6492cf82` | P |
| B2-REV-109 | `art_source/vfx/warrior_skills/skill_multi.ora` | `fd6d36272917aa2e473ebe095ad7041dbc06fd575fb5aaa48967b638f7be5e05` | P |
| B2-REV-110 | `art_source/vfx/warrior_skills/skill_spin.ora` | `f3430e4703dfceabd6588a842cc1a5421b6b1c97567a4f2f6cbdc6a3ddc8a7ba` | P |
| B2-REV-111 | `art_source/vfx/warrior_ultimate/skill_spin.ora` | `4868578bd389cad2e6e91d162f9053481671bf05500173c096b5a1c00d078709` | P |
| B2-REV-112 | `game/assets/art/sprites/breakable_rock/medium/broken.png` | `fe316f545ecccc041688b6ebe7ba552c9c6447039049754690544f7eec83ef65` | P |
| B2-REV-113 | `game/assets/art/sprites/breakable_rock/medium/cracked.png` | `ca74321d63de181da1fb7e80729350fbd15f8747135d2880bd14a8fe31a3ef89` | P |
| B2-REV-114 | `game/assets/art/sprites/breakable_rock/medium/intact.png` | `901798cbafb57da1ce4fc2b4b2a0171ec2712538d2fbca7fd57050d407dcd387` | P |
| B2-REV-115 | `game/assets/art/sprites/breakable_rock/medium/manifest.json` | `910d1174fbcc044544a571015674631e95e5b98377f9c79a2dd54a89fa5ae7df` | P |
| B2-REV-116 | `game/assets/art/sprites/breakable_rock/small/broken.png` | `d9abfbd17aaec654fbf3abf3e4d88e449ad0c4502e3eb10f223d41c6e8e887ce` | P |
| B2-REV-117 | `game/assets/art/sprites/breakable_rock/small/cracked.png` | `c9cddcf58d669b89a5a84b2a449c922dfc43035c9068dedfe4a0c15c4ff4c809` | P |
| B2-REV-118 | `game/assets/art/sprites/breakable_rock/small/intact.png` | `533fd7a9f08bac0f590c94ef784dd18233f1dd6b45a3cd09a9438437f060c363` | P |
| B2-REV-119 | `game/assets/art/sprites/breakable_rock/small/manifest.json` | `70f9f5878a37972c6cf6674ff548dd2492dc534a2c211d1760f20188aec19b3f` | P |
| B2-REV-120 | `game/assets/art/sprites/breakable_rock/tall/broken.png` | `c924203e040729f165ee254af08736b0bf002b6460da60c8845e656d4204857d` | P |
| B2-REV-121 | `game/assets/art/sprites/breakable_rock/tall/cracked.png` | `9de0f6352d232215810d043cf96f7b05ee16c9c1cd1c7706c2982722e33ab28b` | P |
| B2-REV-122 | `game/assets/art/sprites/breakable_rock/tall/intact.png` | `b2c44bb16710a72549fb803db22ce265949ae37ddf598b61df819673a4119303` | P |
| B2-REV-123 | `game/assets/art/sprites/breakable_rock/tall/manifest.json` | `e112488dd818350220d881a13125af7ccf1e5e06d784dfd625d1a48959e5669e` | P |
| B2-REV-124 | `game/assets/art/sprites/crystal_sentinel/attack.png` | `b9fa2449dc2a81bc4489d59b693008064ba1e3384f61aa0d85fc02e373b0fac2` | P |
| B2-REV-125 | `game/assets/art/sprites/crystal_sentinel/death.png` | `e979bc4840fed005f02f246afd65b3d77dab0b1fda77fa7c08447193ea1b5dd8` | P |
| B2-REV-126 | `game/assets/art/sprites/crystal_sentinel/hurt.png` | `60ac01d8ce383400d53ed31de1f9ccced300dbaf1f0066f1c3334ce36e54c950` | P |
| B2-REV-127 | `game/assets/art/sprites/crystal_sentinel/idle.png` | `98c0ee9e5e49195cd929b08bf19ed1101eedd251033589e7af51b8277eab41e1` | P |
| B2-REV-128 | `game/assets/art/sprites/crystal_sentinel/manifest.json` | `a97fc262af8c33cb55079da141a67035a29bccf7f56bfe8ebb85486e459f5765` | P |
| B2-REV-129 | `game/assets/art/sprites/crystal_sentinel/recover.png` | `3fa4bdedb264f79efd293f6937888a3eb7ea2a563b60ce41edf80093b4b90559` | P |
| B2-REV-130 | `game/assets/art/sprites/crystal_sentinel/telegraph.png` | `241912b5b4a30fdca32c33983c7d85fc7d6c6a5cc57e319715a76b423eecae9f` | P |
| B2-REV-131 | `game/assets/art/sprites/echo_remnant/attack.png` | `22ae686e86fdd029f8e39e64828c840d24e44460848bd2daf424e62635056efc` | P |
| B2-REV-132 | `game/assets/art/sprites/echo_remnant/death.png` | `7c1dc3ed9978d61e60863fa8a0b969f16778e763526f1c9da29eae91ce56ce31` | P |
| B2-REV-133 | `game/assets/art/sprites/echo_remnant/hurt.png` | `9c344f3f9e9eb989138ac88fbca6321981a9ba0562b5436d90070e88916702e0` | P |
| B2-REV-134 | `game/assets/art/sprites/echo_remnant/idle.png` | `d8d6c9cc22415b717f383590dcc2905bc50bedf4d4898664b6cca55e2ba08fa9` | P |
| B2-REV-135 | `game/assets/art/sprites/echo_remnant/manifest.json` | `187ed205d1d2b547c1e388d6bf31e54635b04682cef10fae2382a28ed2fd8578` | P |
| B2-REV-136 | `game/assets/art/sprites/echo_remnant/telegraph.png` | `d247a6c73c3f1f5f0a90519e95b4ef4a1acd4b6f8b35a396d08d3969c5679cb0` | P |
| B2-REV-137 | `game/assets/art/sprites/echo_remnant/walk.png` | `c4e8c74d8a9321fc0c1622d3ee786ece4c76fb3546f991c0d19b5d090b764659` | P |
| B2-REV-138 | `game/assets/art/sprites/forest_rootbinder/death.png` | `c059364aacf20ef267d5294cfd938f0ac55083992d5129926a24550cc0ab97b9` | P |
| B2-REV-139 | `game/assets/art/sprites/forest_rootbinder/grasp.png` | `64d7b34af55a2bff3271ee7f1b47bd96f41f81d4f01639ed28310d55a72ebb90` | P |
| B2-REV-140 | `game/assets/art/sprites/forest_rootbinder/hurt.png` | `bbb68b60c02c9e8dd0a73e9577428a3c1a15e9f2e19e913bddcdd87ddda0739c` | P |
| B2-REV-141 | `game/assets/art/sprites/forest_rootbinder/idle.png` | `626cc105b094d9a4d1d61fa0f0458a28900ba53d16e1208086f87d2699cb189e` | P |
| B2-REV-142 | `game/assets/art/sprites/forest_rootbinder/manifest.json` | `fc44f38b41b9dee614f369ac83d5a10a518526102e87a65d58cc6dfba0effcb8` | P |
| B2-REV-143 | `game/assets/art/sprites/forest_rootbinder/recover.png` | `0258599439559294060ff9c85ffcddcfeb60660ed9570ffd6f8d7950fcf92bd9` | P |
| B2-REV-144 | `game/assets/art/sprites/forest_rootbinder/sweep.png` | `772fbdfdb0c9b508b88fef3a5ad58b78ce08679a0a511ba4b83819519c675724` | P |
| B2-REV-145 | `game/assets/art/sprites/forest_rootbinder/telegraph_grasp.png` | `75578c4240497198b9ea31db0aca35d080ba6c4bb124590e1087c6db9259a061` | P |
| B2-REV-146 | `game/assets/art/sprites/forest_rootbinder/telegraph_sweep.png` | `b98643c74028f2717ee14ef55a75fbbcc2e51e7c0c88c871bad7570427a007ae` | P |
| B2-REV-147 | `game/assets/art/sprites/forest_rootbinder/walk.png` | `a35421dd315497d80c677798d25c39a9eb175054ee79deb5554b472ac1898d24` | P |
| B2-REV-148 | `game/assets/art/sprites/lian_mage/manifest.json` | `24da2c5c702cf3f2c168d59f38d2713db0918ad53692fc54fc28f0b2375b458d` | P |
| B2-REV-149 | `game/assets/art/sprites/lian_warrior/manifest.json` | `1308d5ab0695fd4d62f1fb69a893ec59f55e330c6935a7cb8532d405f3c17ecb` | P |
| B2-REV-150 | `game/assets/art/sprites/mine_heavy_guard/attack.png` | `e29e5fb0399fd54c163cdad90d61c601ed29276059a021047b56986530925271` | P |
| B2-REV-151 | `game/assets/art/sprites/mine_heavy_guard/death.png` | `a78a0fdba84d4f98926acdde632efa40184a75ad9af137dc5a43216428010020` | P |
| B2-REV-152 | `game/assets/art/sprites/mine_heavy_guard/guard.png` | `b1c4ddeed5920fe0a1f9e6ac1a471170553255f077a6fd3159ab1db8302a8138` | P |
| B2-REV-153 | `game/assets/art/sprites/mine_heavy_guard/hurt.png` | `82b425d635c226ab84acf75ea9c423b05d784c339da3988e9c19d5e157e552a2` | P |
| B2-REV-154 | `game/assets/art/sprites/mine_heavy_guard/idle.png` | `d747559d663248f365538106c7e05b6a3242521e3d4d9e7435e069fca129da94` | P |
| B2-REV-155 | `game/assets/art/sprites/mine_heavy_guard/manifest.json` | `7fc734c3af88292b585add7ee279b6e3e1ae52d013a63b75386a8938a478d8d9` | P |
| B2-REV-156 | `game/assets/art/sprites/mine_heavy_guard/recover.png` | `8f50316be3ea751c73284054b4959ac145891f7bfc169c8505750f300825ef7d` | P |
| B2-REV-157 | `game/assets/art/sprites/mine_heavy_guard/telegraph.png` | `c40d423863c1f628edeeee068beefb1a3b2f427d2d2493e7f9d4a95d7bd1b760` | P |
| B2-REV-158 | `game/assets/art/sprites/mine_heavy_guard/walk.png` | `50a5cd056e69e30a5e73ee8f4e6d855b2b843358a14a6df20d62f1f513e90742` | P |
| B2-REV-159 | `game/assets/art/sprites/mining_construct/attack.png` | `443a69e2d9ec03dfe515a2b03aa79968bb791b6fcbb31b5dd10590ef14e42203` | P |
| B2-REV-160 | `game/assets/art/sprites/mining_construct/death.png` | `d74f68dc3792def448da29493d7a493e95b5546e09663d1a3d93f0c6fb65e2b0` | P |
| B2-REV-161 | `game/assets/art/sprites/mining_construct/hurt.png` | `0dac97d9257693bef6104b8b199806bc370d92663a7f510d6212252894697981` | P |
| B2-REV-162 | `game/assets/art/sprites/mining_construct/idle.png` | `a725a5ccdbd9d9c5edd57598b29355061001e9e11673fb00140c3d5973734b7b` | P |
| B2-REV-163 | `game/assets/art/sprites/mining_construct/manifest.json` | `2177acd38d91c9f3e0da1ec99957e57efcc33cf6866106fd4e58e4bd64b70dd6` | P |
| B2-REV-164 | `game/assets/art/sprites/mining_construct/recover.png` | `2d72940c70a5b2f5ae402f5951f1ac9ecd61332a2ad29068a35a6443c6000701` | P |
| B2-REV-165 | `game/assets/art/sprites/mining_construct/telegraph.png` | `7fdde7e2cdbae8264f2457070ab4047ef686adf810968dd4c2ccece6f6680a7a` | P |
| B2-REV-166 | `game/assets/art/sprites/mining_construct/walk.png` | `579dde491ebf482b59da75e88ff0c798d1951ca8de3c9252a9cb85fd26e8c351` | P |
| B2-REV-167 | `game/assets/art/sprites/moss_shell/attack.png` | `3ab9951b6cdc63b926dd42c95fca21cb417314359e5991ee2522af1a87ac4960` | P |
| B2-REV-168 | `game/assets/art/sprites/moss_shell/death.png` | `0453e7c71892c04f27d72884992d51bb6b5c2501224df7f8da6c7b2ff2ebb8e9` | P |
| B2-REV-169 | `game/assets/art/sprites/moss_shell/hurt.png` | `bbfc19ccb107702efaf1e1b2a2f2987fc04e88c2034a27d859d4e417d3e0cc60` | P |
| B2-REV-170 | `game/assets/art/sprites/moss_shell/idle.png` | `5609357886f21ddca493313e7c9004e165b928e691d0fe96f6bab012fced303f` | P |
| B2-REV-171 | `game/assets/art/sprites/moss_shell/manifest.json` | `75ed0fb7ee8bbe908c646b90ac88c27dfd6067979af1be291f7c7ad85d005573` | P |
| B2-REV-172 | `game/assets/art/sprites/moss_shell/recover.png` | `ed4b6791dd276e52031a37d5a8ccd24d5cbf6e86157888f220947c56d951dc86` | P |
| B2-REV-173 | `game/assets/art/sprites/moss_shell/telegraph.png` | `2f3c06f02d864fa7adf3140f02aa8173037805ab358cb7286700eed27781af17` | P |
| B2-REV-174 | `game/assets/art/sprites/moss_shell/walk.png` | `e1a42dec76ec0d7b517bbb227611e601c961429db3762550720f16d75288ac15` | P |
| B2-REV-175 | `game/assets/art/sprites/rain_wolf/death.png` | `cf03bf708b38362287856d9d0dfa387b96fadeb0a0f8f7334472d1f2913c1b5f` | P |
| B2-REV-176 | `game/assets/art/sprites/rain_wolf/hurt.png` | `2c7b81c1447a34e3c7f328bca963c1f58c2412408b42405732d93c8ea5f1ed96` | P |
| B2-REV-177 | `game/assets/art/sprites/rain_wolf/idle.png` | `1ca1e777eda89368d94aebf1cb0103dd08f3ddcb22f847a8ac8d2993ccf06445` | P |
| B2-REV-178 | `game/assets/art/sprites/rain_wolf/manifest.json` | `8f9b3e94ea3598fa572aa69dc7c87b257fec9f25e8cc98c4c6c2e260fbdc8a48` | P |
| B2-REV-179 | `game/assets/art/sprites/rain_wolf/recover.png` | `68ded88f8dc5b04ab7df6cb73d83abb7e1ced0978487a525be0cc0b5393ccdfa` | P |
| B2-REV-180 | `game/assets/art/sprites/rain_wolf/run.png` | `f3006a3927e16278d10949dbfb8203804b5c1fc258c174d9bde66785abdba627` | P |
| B2-REV-181 | `game/assets/art/sprites/rain_wolf/stagger.png` | `241bda6d8b02c30133e77a53c79b0eda1a945353d860e81894d0b9791df88d0c` | P |
| B2-REV-182 | `game/assets/art/sprites/rain_wolf/walk.png` | `d5f57b74e62fa9a204012c79e1ad72477393565c901300b53585a86e8d678e38` | P |
| B2-REV-183 | `game/assets/art/sprites/thorn_vine/attack.png` | `f7b27dcb696db01f2a3d3c6b162ca06e09d2b084d10439c7783c8304f15c7666` | P |
| B2-REV-184 | `game/assets/art/sprites/thorn_vine/death.png` | `300b090f789010ada6d9816a64a2741307c46f2e27c635543b9bfd55d3560c5d` | P |
| B2-REV-185 | `game/assets/art/sprites/thorn_vine/hurt.png` | `3acb21f9259cf4d9a4e250891d0853c8b28a3fef379919c363bb028f75490231` | P |
| B2-REV-186 | `game/assets/art/sprites/thorn_vine/idle.png` | `7ca8263c8b8d96fc2543da4516dafb67ae3ebc7fd67332fcc7b4afde20b0638e` | P |
| B2-REV-187 | `game/assets/art/sprites/thorn_vine/manifest.json` | `a5b455fd1c0719efbb9670c34bce63536c2b7d3ab5f574bda15d1de16c27cc05` | P |
| B2-REV-188 | `game/assets/art/sprites/thorn_vine/telegraph.png` | `95bf6a96793dd2fa80a0efd19142a7cfb55f59e9bc156ed02443c01145b41307` | P |
| B2-REV-189 | `game/assets/art/sprites/training_dummy/hit.png` | `b7cf6f2b713005c5fc56c7aa1c9cb077075f57e46f008b33a19a776ab1346f4c` | P |
| B2-REV-190 | `game/assets/art/sprites/training_dummy/idle.png` | `95fa496a78bcf696b20752c59bfc413331793297ede3338444959c5f2290f22b` | P |
| B2-REV-191 | `game/assets/art/sprites/training_dummy/manifest.json` | `39a9e5273e1db9f77b259873e3f192fa44dee27b7c5474f4fc67c6e6bba17cd0` | P |
| B2-REV-192 | `game/assets/art/sprites/warden_echo/phase_1/body/idle.png` | `59c351af9fe6b3d26bf1fb4ae4adb953eaa5528e7c1af7ba87c30c737b326230` | P |
| B2-REV-193 | `game/assets/art/sprites/warden_echo/phase_1/body/recover.png` | `87294db035e70b0c4aed34efbf5bfab7ba92f71c93f3040877a20e41adf90132` | P |
| B2-REV-194 | `game/assets/art/sprites/warden_echo/phase_1/body/ripple.png` | `eea83f14b4f6fba62e9e52558e22c232f6b4701b626d975af057b60dfc01ca87` | P |
| B2-REV-195 | `game/assets/art/sprites/warden_echo/phase_1/body/slam.png` | `eea83f14b4f6fba62e9e52558e22c232f6b4701b626d975af057b60dfc01ca87` | P |
| B2-REV-196 | `game/assets/art/sprites/warden_echo/phase_1/body/stagger.png` | `d39e8ed9d81bba95f245f14149cffba08c8fcea7260b149c048be669da7bffd5` | P |
| B2-REV-197 | `game/assets/art/sprites/warden_echo/phase_1/body/sweep.png` | `eea83f14b4f6fba62e9e52558e22c232f6b4701b626d975af057b60dfc01ca87` | P |
| B2-REV-198 | `game/assets/art/sprites/warden_echo/phase_1/body/telegraph_ripple.png` | `872e43ff1a4765fbd351a6fbe377b6d6250b1cdf1cfc1d09a6a2714d1eaf9f88` | P |
| B2-REV-199 | `game/assets/art/sprites/warden_echo/phase_1/body/telegraph_slam.png` | `c39b51471b7c6d9b519737eee40eb1ae2781e4e926cae944a6e9ab48ceeecda2` | P |
| B2-REV-200 | `game/assets/art/sprites/warden_echo/phase_1/body/telegraph_sweep.png` | `872e43ff1a4765fbd351a6fbe377b6d6250b1cdf1cfc1d09a6a2714d1eaf9f88` | P |
| B2-REV-201 | `game/assets/art/sprites/warden_echo/phase_1/body/transition.png` | `cc2c451b3a8b397b9ade38bdf11c9835f4eb2eeee34e7f58847783b74cbdd4f6` | P |
| B2-REV-202 | `game/assets/art/sprites/warden_echo/phase_1/core/idle.png` | `1a0d2d945b14d9cdfa6fe2f7ae1e66012330e49a87276fd097a825a662e02880` | P |
| B2-REV-203 | `game/assets/art/sprites/warden_echo/phase_1/core/recover.png` | `2f83f80d62f4342e4e78b42f51812dfe02b8c35a699215f0116083f315f7393c` | P |
| B2-REV-204 | `game/assets/art/sprites/warden_echo/phase_1/core/ripple.png` | `baf51a3a9021b12a8fae7322a25619fbf694b4b21fdcf95996016e1526273a8f` | P |
| B2-REV-205 | `game/assets/art/sprites/warden_echo/phase_1/core/slam.png` | `41ae908765ca1ede02359bf3d24112a055d76fced3a2ae4e941d82c4d4444db5` | P |
| B2-REV-206 | `game/assets/art/sprites/warden_echo/phase_1/core/stagger.png` | `962a719e1c3e3b8074fb893fec27cc3dbf2c780c7bdb2c535607e3b8c5ecf372` | P |
| B2-REV-207 | `game/assets/art/sprites/warden_echo/phase_1/core/sweep.png` | `41ae908765ca1ede02359bf3d24112a055d76fced3a2ae4e941d82c4d4444db5` | P |
| B2-REV-208 | `game/assets/art/sprites/warden_echo/phase_1/core/telegraph_ripple.png` | `8d8ef71d6ac165e097d5357c660136db1e10fcb332aaea064c617821255e6342` | P |
| B2-REV-209 | `game/assets/art/sprites/warden_echo/phase_1/core/telegraph_slam.png` | `996575c7d085be024776bc6ad9733f54fe3dad8780540901f2c1fa87e522ac25` | P |
| B2-REV-210 | `game/assets/art/sprites/warden_echo/phase_1/core/telegraph_sweep.png` | `8d8ef71d6ac165e097d5357c660136db1e10fcb332aaea064c617821255e6342` | P |
| B2-REV-211 | `game/assets/art/sprites/warden_echo/phase_1/core/transition.png` | `c43cdc0b6434b4c0e6f2361f821658804b57d69cee7891a5dce4fd2aa7e8286b` | P |
| B2-REV-212 | `game/assets/art/sprites/warden_echo/phase_1/fore_arm/idle.png` | `c004de95842ab4216ac4a44a0e580039c7d6ba9a288542d246b448025e8f156b` | P |
| B2-REV-213 | `game/assets/art/sprites/warden_echo/phase_1/fore_arm/recover.png` | `3d757110046f76308b631952e2f9d8715170f85215cc2487a4e8ef41831c4db4` | P |
| B2-REV-214 | `game/assets/art/sprites/warden_echo/phase_1/fore_arm/ripple.png` | `edea9601416b759593acce8a998ea1a4a71305b2398820babd9cb8de7044f950` | P |
| B2-REV-215 | `game/assets/art/sprites/warden_echo/phase_1/fore_arm/slam.png` | `df28e1d5c0e5167151dfc8ec7d60058917c055a9baea1d4132dd229f77cd4f88` | P |
| B2-REV-216 | `game/assets/art/sprites/warden_echo/phase_1/fore_arm/stagger.png` | `b8c7788155d0a65f9819a8176d85791871e86f9564491a83dfa61c809b6f1967` | P |
| B2-REV-217 | `game/assets/art/sprites/warden_echo/phase_1/fore_arm/sweep.png` | `3a0b22b23159a4dd89b9f26b0aaa4f07953c6a1ad413b3c0b527dd065892424b` | P |
| B2-REV-218 | `game/assets/art/sprites/warden_echo/phase_1/fore_arm/telegraph_ripple.png` | `cd6052d764351b780cecf23b952a02e3f372382a0ad22fc3de0bf21426d0fa67` | P |
| B2-REV-219 | `game/assets/art/sprites/warden_echo/phase_1/fore_arm/telegraph_slam.png` | `358ba97d153b648e994ef54f0cbc16e53c5624e42b63f04e256ce290c1f4f54d` | P |
| B2-REV-220 | `game/assets/art/sprites/warden_echo/phase_1/fore_arm/telegraph_sweep.png` | `ec9d62a78ad61ed786e1746307c70b0135b63be9b680b82a64f1342ff103566c` | P |
| B2-REV-221 | `game/assets/art/sprites/warden_echo/phase_1/fore_arm/transition.png` | `552ca6e23b6c31fa19f7438a919410afba727cf87aaff7cc48806eb8c5e9f62f` | P |
| B2-REV-222 | `game/assets/art/sprites/warden_echo/phase_1/idle.png` | `8b9af43bf7788efa032e8e707229d1e17874ce9a664cd838bcb58a6f68f0e6fe` | P |
| B2-REV-223 | `game/assets/art/sprites/warden_echo/phase_1/manifest.json` | `e768190f7ecbdde71c7765fbcda6de76febe1138f991074e6d3c71a71ebed816` | P |
| B2-REV-224 | `game/assets/art/sprites/warden_echo/phase_1/rear_arm/idle.png` | `a71049cd7b955084b2cef258cfc275850550e4152c31da6d35543231445cbff5` | P |
| B2-REV-225 | `game/assets/art/sprites/warden_echo/phase_1/rear_arm/recover.png` | `c64750ae69d8a2cb730aabaa21df47afb96660d18825c251d21485265e67d80a` | P |
| B2-REV-226 | `game/assets/art/sprites/warden_echo/phase_1/rear_arm/ripple.png` | `03e27d79b903974880c368ebfa07e1b71efeaf68c2f0324a89242310b4f15a7f` | P |
| B2-REV-227 | `game/assets/art/sprites/warden_echo/phase_1/rear_arm/slam.png` | `43a3b7724154ab3f29b5494d2e3da023c4ad632ec89f71f21a41335c855811c6` | P |
| B2-REV-228 | `game/assets/art/sprites/warden_echo/phase_1/rear_arm/stagger.png` | `0a37f0fe18acdb0b7642fd737f33005c27128198016b1bfa1da4eb9f032dba54` | P |
| B2-REV-229 | `game/assets/art/sprites/warden_echo/phase_1/rear_arm/sweep.png` | `fbb2cbbf4e708d0e54de72cf18ac938ab26a313566eb594df0e1327b9a1ba3c4` | P |
| B2-REV-230 | `game/assets/art/sprites/warden_echo/phase_1/rear_arm/telegraph_ripple.png` | `21a66afcf8f9401fb2a3d6a1ce969b5ada12730a0d19f4b6aa1e701a22f14edd` | P |
| B2-REV-231 | `game/assets/art/sprites/warden_echo/phase_1/rear_arm/telegraph_slam.png` | `0f545f68de2ebb281b5997bf01f6009d92483678772721bd5c56423fea13d1cb` | P |
| B2-REV-232 | `game/assets/art/sprites/warden_echo/phase_1/rear_arm/telegraph_sweep.png` | `d8c238c6dc582fc9f4cf008d2f76bdb59b79c769a0c890d490b27df67024557b` | P |
| B2-REV-233 | `game/assets/art/sprites/warden_echo/phase_1/rear_arm/transition.png` | `4b8e9f046a497fea60a4e4f73e5ebcb510a0e7b4f038428777861116ea2347bd` | P |
| B2-REV-234 | `game/assets/art/sprites/warden_echo/phase_1/recover.png` | `8e627f945ecf92468ca4bfbfe44cfcd445cee25032a4948d95f37060d19600f4` | P |
| B2-REV-235 | `game/assets/art/sprites/warden_echo/phase_1/ripple.png` | `54e81c344701f6b45324c168041cecb41b18b5ae397b703369a9c57e01c1e822` | P |
| B2-REV-236 | `game/assets/art/sprites/warden_echo/phase_1/slam.png` | `b92c2591949269f4b87bd1e9288c48693f5874c7f3fb9a3609b0f6e2ccd0acaa` | P |
| B2-REV-237 | `game/assets/art/sprites/warden_echo/phase_1/stagger.png` | `4fb22bd6a670a6f787af59bd3ea646140a5379919747323c2d6c5788e2f29034` | P |
| B2-REV-238 | `game/assets/art/sprites/warden_echo/phase_1/sweep.png` | `968661998c905efd046af96765c6bfc6298cdc959c4d99bf14190caa60e6a391` | P |
| B2-REV-239 | `game/assets/art/sprites/warden_echo/phase_1/telegraph_ripple.png` | `0802d77bc7c870a8248fad2e944e3d45364e71966011ddc980cec51a15378419` | P |
| B2-REV-240 | `game/assets/art/sprites/warden_echo/phase_1/telegraph_slam.png` | `723a207af9b506ecafbe8d5602087309953d59fd7f54a6533384e389bb0d278f` | P |
| B2-REV-241 | `game/assets/art/sprites/warden_echo/phase_1/telegraph_sweep.png` | `4d7fb5dc2646c18b314fc36f5fa7a4738a55bc35a3bdce8a903f2f8a41add1bd` | P |
| B2-REV-242 | `game/assets/art/sprites/warden_echo/phase_1/transition.png` | `1ed344348422518fe59b038a0b6a339ee02f2e23747b189f587386526eab8c94` | P |
| B2-REV-243 | `game/assets/art/sprites/warden_echo/phase_2/body/crystals.png` | `dbf215051ccce998c96b8fc7652a694776294ae36647975a7722122a17b4205d` | P |
| B2-REV-244 | `game/assets/art/sprites/warden_echo/phase_2/body/echo.png` | `2d26002a76d1a9e7ee43cd3629c914795e56a4bc54aacf4380d6861fa1069d11` | P |
| B2-REV-245 | `game/assets/art/sprites/warden_echo/phase_2/body/idle.png` | `65e890a4412a5b27fe834bd3e20d28b539dd53fc4e5420432afb988bb6fd8cff` | P |
| B2-REV-246 | `game/assets/art/sprites/warden_echo/phase_2/body/recover.png` | `3fb7807aedf9631915ba85968944c54dcbdb1c7974938865532139d6f52b71b7` | P |
| B2-REV-247 | `game/assets/art/sprites/warden_echo/phase_2/body/ripple2.png` | `dbf215051ccce998c96b8fc7652a694776294ae36647975a7722122a17b4205d` | P |
| B2-REV-248 | `game/assets/art/sprites/warden_echo/phase_2/body/stagger.png` | `5c9785a52a52d4e7140e76ad07debb2af7b15065535d67f0a6cc0c4f7bcf04fd` | P |
| B2-REV-249 | `game/assets/art/sprites/warden_echo/phase_2/body/telegraph_crystals.png` | `3d1945831087230aee661c549396e963246e84be7d11483c316a46e9a9200df2` | P |
| B2-REV-250 | `game/assets/art/sprites/warden_echo/phase_2/body/telegraph_echo.png` | `1d0c34a5c393bc3144afe30d4acd6459077a46b678b53126c622f8a60e942559` | P |
| B2-REV-251 | `game/assets/art/sprites/warden_echo/phase_2/body/telegraph_ripple2.png` | `3d1945831087230aee661c549396e963246e84be7d11483c316a46e9a9200df2` | P |
| B2-REV-252 | `game/assets/art/sprites/warden_echo/phase_2/body/transition.png` | `73844a181105c7de73e3be08b405de35eb728d2fefc3557da3a58bb3b8eb9704` | P |
| B2-REV-253 | `game/assets/art/sprites/warden_echo/phase_2/core/crystals.png` | `847ebebbddc460a12f6c0c3e8b5b38a59a5377a05025eee73add8ff464f597ee` | P |
| B2-REV-254 | `game/assets/art/sprites/warden_echo/phase_2/core/echo.png` | `eccadc53d7c83697062c4aa490663b206f0834b95531d3b4fd83582715faa5cd` | P |
| B2-REV-255 | `game/assets/art/sprites/warden_echo/phase_2/core/idle.png` | `3523573bb37c982d9c9d1fbeb73e453e734ab651d6bb3ab5af7ad1a6d5ad1d55` | P |
| B2-REV-256 | `game/assets/art/sprites/warden_echo/phase_2/core/recover.png` | `82c5367ae1f6e7340aedc35acc0c8084122259beae5a6b1697d7581293bd1106` | P |
| B2-REV-257 | `game/assets/art/sprites/warden_echo/phase_2/core/ripple2.png` | `55662aa0fc9bf00b4ee6898daaafdc547701057c14004b2dbf91734702ce8c62` | P |
| B2-REV-258 | `game/assets/art/sprites/warden_echo/phase_2/core/stagger.png` | `50a1a3a88d635298ba814bcbad2de64cc31211575d1d8224c1142a7cd1a623b5` | P |
| B2-REV-259 | `game/assets/art/sprites/warden_echo/phase_2/core/telegraph_crystals.png` | `95f2ed7388a3c320c46551e51ef48d1a0ef101a42d6e2d2e1d34c987ff3f794e` | P |
| B2-REV-260 | `game/assets/art/sprites/warden_echo/phase_2/core/telegraph_echo.png` | `9057e46702137dc1822ab86e990238d807efe3e8cde4ddca62966bb545b6b84a` | P |
| B2-REV-261 | `game/assets/art/sprites/warden_echo/phase_2/core/telegraph_ripple2.png` | `df4e6c281fe7e52fbb098d78c76ee2c3fad245cd247e2062c96fedb4a0a49443` | P |
| B2-REV-262 | `game/assets/art/sprites/warden_echo/phase_2/core/transition.png` | `e814f6ce6ce598d74f5b272443f09f7d36e6d1a8810091e4be3620b694dc96c3` | P |
| B2-REV-263 | `game/assets/art/sprites/warden_echo/phase_2/crystals.png` | `0dd20be18f74a527cda2d2850b09961c09c70e0f71a66cadd0d9bf80928c8fb5` | P |
| B2-REV-264 | `game/assets/art/sprites/warden_echo/phase_2/echo.png` | `b7ea10890794e82022429a18506cd8ba38a01f23511def8911d6d8d3865218ca` | P |
| B2-REV-265 | `game/assets/art/sprites/warden_echo/phase_2/fore_arm/crystals.png` | `6b24c9cfcbc0a13c42bd964830756bc108ce19475b3f5328083a0d02c1ff0f59` | P |
| B2-REV-266 | `game/assets/art/sprites/warden_echo/phase_2/fore_arm/echo.png` | `0a76b5c5521e9fae18fd10e094f71b78a7095a105a1d19221914d78866604390` | P |
| B2-REV-267 | `game/assets/art/sprites/warden_echo/phase_2/fore_arm/idle.png` | `db2d7726201b1eb6e402cdd0aa387037d13991cd220e2a1a99ddd9a6e18b9f63` | P |
| B2-REV-268 | `game/assets/art/sprites/warden_echo/phase_2/fore_arm/recover.png` | `38a7856e0d68243ce34accf18dc97b7bfe615fdb63ed5c0499462ab95f800591` | P |
| B2-REV-269 | `game/assets/art/sprites/warden_echo/phase_2/fore_arm/ripple2.png` | `31475b89c889d96d1da1b11f8c0de0828bd1d325a9e7e4a498098c6c402013bc` | P |
| B2-REV-270 | `game/assets/art/sprites/warden_echo/phase_2/fore_arm/stagger.png` | `6508dad2d188c8f2ccb3b7ea977dc7955f3e86f8b74061c3239b5ce8ed73c517` | P |
| B2-REV-271 | `game/assets/art/sprites/warden_echo/phase_2/fore_arm/telegraph_crystals.png` | `8f17a63974bc34437e31fdad48a8fc572776366476e3d55638b87045cd1be02f` | P |
| B2-REV-272 | `game/assets/art/sprites/warden_echo/phase_2/fore_arm/telegraph_echo.png` | `557095d955aa6acd927702494270e4e4ea59d65db059a72fbe57acc6b6c578af` | P |
| B2-REV-273 | `game/assets/art/sprites/warden_echo/phase_2/fore_arm/telegraph_ripple2.png` | `6ad42f6af8cc809ac743faca9a90b9dfe73bfe3037b1e6e104156b89804d7758` | P |
| B2-REV-274 | `game/assets/art/sprites/warden_echo/phase_2/fore_arm/transition.png` | `77e5405a1d46e55f76d41b135baa6e8ab57dd4510ce7e41bd06ae44de0d180c8` | P |
| B2-REV-275 | `game/assets/art/sprites/warden_echo/phase_2/idle.png` | `28bada0d78c14f9c0e4b49a31fa715524b5a22100d95f6120981e9c586a56560` | P |
| B2-REV-276 | `game/assets/art/sprites/warden_echo/phase_2/manifest.json` | `d557704d33e77a7c53d19c38a0b9ff5baeef27dc9ba023fe89fc96a009c008a9` | P |
| B2-REV-277 | `game/assets/art/sprites/warden_echo/phase_2/rear_arm/crystals.png` | `7ef3fc46631c19b56d652908daf3dbae919084d83c425d08d537ed3048c854a4` | P |
| B2-REV-278 | `game/assets/art/sprites/warden_echo/phase_2/rear_arm/echo.png` | `84ad7c9e49c9134e4323be147f7a1e5c528986f38ae35d052f169f3837c99b50` | P |
| B2-REV-279 | `game/assets/art/sprites/warden_echo/phase_2/rear_arm/idle.png` | `bd0193e5ffbc3a983a10d055ef2e9fe049a05e0234a46bbf1db21266e2fbb1f9` | P |
| B2-REV-280 | `game/assets/art/sprites/warden_echo/phase_2/rear_arm/recover.png` | `4347a7291076bd80e215d5ff05547b11719f270bf76d21e69a278bf225cc0c63` | P |
| B2-REV-281 | `game/assets/art/sprites/warden_echo/phase_2/rear_arm/ripple2.png` | `10c54a107ecfc947efca5b10cdc8c41ffcf6895e69864c58a65b3c273a3a016a` | P |
| B2-REV-282 | `game/assets/art/sprites/warden_echo/phase_2/rear_arm/stagger.png` | `053a52b8f929823738c0edf77632b6290ebb7a2dfa38f5eac4763cec38d1eba8` | P |
| B2-REV-283 | `game/assets/art/sprites/warden_echo/phase_2/rear_arm/telegraph_crystals.png` | `3b20cf0ff27d292c9f6de565a4067f95c5edba9311451151e3e66d36c173d6b0` | P |
| B2-REV-284 | `game/assets/art/sprites/warden_echo/phase_2/rear_arm/telegraph_echo.png` | `2aa087a103f26a071aef28e52956c2b52d19a958a02aff318b687f0314273e63` | P |
| B2-REV-285 | `game/assets/art/sprites/warden_echo/phase_2/rear_arm/telegraph_ripple2.png` | `aa8305ef0838d71be8cfca40e65a7ab6662b31abbe3a5473945f4ddcafe7d010` | P |
| B2-REV-286 | `game/assets/art/sprites/warden_echo/phase_2/rear_arm/transition.png` | `c6e9446b41c154d1d766d6c2be25c3cd8910fbea570b98217030a36ce7b9c9bf` | P |
| B2-REV-287 | `game/assets/art/sprites/warden_echo/phase_2/recover.png` | `2a3aa49f2ce79c42bb964af9c80cadc7c26fee29cef42a6e223356bcee36fb9d` | P |
| B2-REV-288 | `game/assets/art/sprites/warden_echo/phase_2/ripple2.png` | `f3f0c51e3a66abebbd55c3945dc755ff59b78c43193c17ef5e52bbc25b7d5f4f` | P |
| B2-REV-289 | `game/assets/art/sprites/warden_echo/phase_2/stagger.png` | `efb95b8a4075c57d008423b2d994ca739cd99a62430bd76b83cb5d5d5eca9324` | P |
| B2-REV-290 | `game/assets/art/sprites/warden_echo/phase_2/telegraph_crystals.png` | `e3c49f38a054b5bd77c9a82493016cc3745d754a99e2e140bdd67ae73a6880f0` | P |
| B2-REV-291 | `game/assets/art/sprites/warden_echo/phase_2/telegraph_echo.png` | `358b58b57e7da55a1daaf050f06156337bded33859d9c34a1e562ed4b75b90dd` | P |
| B2-REV-292 | `game/assets/art/sprites/warden_echo/phase_2/telegraph_ripple2.png` | `2d3372a19e6d38bc478b85c1bc75469f49606af72055ce6c9ba7c7b4d7156910` | P |
| B2-REV-293 | `game/assets/art/sprites/warden_echo/phase_2/transition.png` | `f8ed96b62fca2f4653aba3079ccad3a7af0003217824bcd02c8d12b848ee7dd9` | P |
| B2-REV-294 | `game/assets/art/sprites/warden_echo/phase_3/body/crystals.png` | `82b8aa5c7436e343e11e9c201539b68ce1a2f9fec10572d5589079d5471e1deb` | P |
| B2-REV-295 | `game/assets/art/sprites/warden_echo/phase_3/body/dead.png` | `9c6264f3ea8559f9870574640c6833f145a71fe26ca7cec195e7bd7991e6b0b3` | P |
| B2-REV-296 | `game/assets/art/sprites/warden_echo/phase_3/body/exposed.png` | `de0a8b4231f14f46836b12cf4497d0bc36b8c061b21d0a022ed285a6c47b2a93` | P |
| B2-REV-297 | `game/assets/art/sprites/warden_echo/phase_3/body/idle.png` | `0ab7bb89f887f66bf3bdb57d6a96f4c5be7acf1e36f172b0f19da92a358c1606` | P |
| B2-REV-298 | `game/assets/art/sprites/warden_echo/phase_3/body/recover.png` | `917cfa01342c539cc16aea2e8db18d182b725d2c3326035c488ccc47ee14779d` | P |
| B2-REV-299 | `game/assets/art/sprites/warden_echo/phase_3/body/slam.png` | `63b86aa626416221d2d8db1bcf12ea5ac3d193fe2969702972eb781a884c3595` | P |
| B2-REV-300 | `game/assets/art/sprites/warden_echo/phase_3/body/stagger.png` | `176433a414c19ff12df11d5e5e605b91bd2cd89689d81af84ba97f119d3cdf3e` | P |
| B2-REV-301 | `game/assets/art/sprites/warden_echo/phase_3/body/sweep.png` | `63b86aa626416221d2d8db1bcf12ea5ac3d193fe2969702972eb781a884c3595` | P |
| B2-REV-302 | `game/assets/art/sprites/warden_echo/phase_3/body/telegraph_crystals.png` | `1037400f70bec2c7e290e5d4dba3e012c1c5f2faa36f454c220311b7bff03cb9` | P |
| B2-REV-303 | `game/assets/art/sprites/warden_echo/phase_3/body/telegraph_expose.png` | `1037400f70bec2c7e290e5d4dba3e012c1c5f2faa36f454c220311b7bff03cb9` | P |
| B2-REV-304 | `game/assets/art/sprites/warden_echo/phase_3/body/telegraph_slam.png` | `3099702da091e2fae13ccb3fa67452db31ef03db4be7bd5da4b5e015ac49da85` | P |
| B2-REV-305 | `game/assets/art/sprites/warden_echo/phase_3/body/telegraph_sweep.png` | `1037400f70bec2c7e290e5d4dba3e012c1c5f2faa36f454c220311b7bff03cb9` | P |
| B2-REV-306 | `game/assets/art/sprites/warden_echo/phase_3/core/crystals.png` | `f83a554cb6128cb13e37f0f613e10d36b3c2eff62b4a26125428905cbf23453c` | P |
| B2-REV-307 | `game/assets/art/sprites/warden_echo/phase_3/core/dead.png` | `86e905b02a38cf03d3def03955a7df4625696c226e37db5ba334eb0104ba4e5b` | P |
| B2-REV-308 | `game/assets/art/sprites/warden_echo/phase_3/core/exposed.png` | `fd8afa17bf00672e14855aac942f68453ae348a1dae326881f9361ace1c71d9c` | P |
| B2-REV-309 | `game/assets/art/sprites/warden_echo/phase_3/core/idle.png` | `6e6440ff4736c3e07d13866a11a6c4b5765ff88c05cb10ff93d1a0bc74b24bd4` | P |
| B2-REV-310 | `game/assets/art/sprites/warden_echo/phase_3/core/recover.png` | `d3af7fc45749be4cbb8bc96572fb29c0ff5eaa63db18d9fbdc9b80db728d7363` | P |
| B2-REV-311 | `game/assets/art/sprites/warden_echo/phase_3/core/slam.png` | `6c9e40405531e1c2dd4bd491926dab12b27464a5c072e49c425cedbca5445460` | P |
| B2-REV-312 | `game/assets/art/sprites/warden_echo/phase_3/core/stagger.png` | `d33a4e17e9b35b1d4779511b899981540299d299d2bec94a2c30079178165155` | P |
| B2-REV-313 | `game/assets/art/sprites/warden_echo/phase_3/core/sweep.png` | `6c9e40405531e1c2dd4bd491926dab12b27464a5c072e49c425cedbca5445460` | P |
| B2-REV-314 | `game/assets/art/sprites/warden_echo/phase_3/core/telegraph_crystals.png` | `e8d0c38537360b7d22ee861085c7a9409169309b2bd8ec741aa64c0f107d7bb6` | P |
| B2-REV-315 | `game/assets/art/sprites/warden_echo/phase_3/core/telegraph_expose.png` | `9894208c91aaaad847402ce81ce45080e03d579202b6266e83e8d821acb943f3` | P |
| B2-REV-316 | `game/assets/art/sprites/warden_echo/phase_3/core/telegraph_slam.png` | `43256a7f580880ccbac0a282987236628bfcc0c953b188e2d1a4fb7fdc8ec7ac` | P |
| B2-REV-317 | `game/assets/art/sprites/warden_echo/phase_3/core/telegraph_sweep.png` | `9894208c91aaaad847402ce81ce45080e03d579202b6266e83e8d821acb943f3` | P |
| B2-REV-318 | `game/assets/art/sprites/warden_echo/phase_3/crystals.png` | `f3110a66143064348bbfb86ea1adb32075aa3e4d0b4776f3aad3080319dfb435` | P |
| B2-REV-319 | `game/assets/art/sprites/warden_echo/phase_3/dead.png` | `d9c1f79e4ed0ef8e062d3f1a40ebc508a3a0fec71f88735fb7ad5371dbb97402` | P |
| B2-REV-320 | `game/assets/art/sprites/warden_echo/phase_3/exposed.png` | `e6c6be6f6f545d90c6c83af84dac16d474e40ed8917214b5a92a256605bffac2` | P |
| B2-REV-321 | `game/assets/art/sprites/warden_echo/phase_3/fore_arm/crystals.png` | `6b24c9cfcbc0a13c42bd964830756bc108ce19475b3f5328083a0d02c1ff0f59` | P |
| B2-REV-322 | `game/assets/art/sprites/warden_echo/phase_3/fore_arm/dead.png` | `cad3ae49021980948516c4e0f9e514b95333fc0128e9b1cbaa5a98e97fda0a23` | P |
| B2-REV-323 | `game/assets/art/sprites/warden_echo/phase_3/fore_arm/exposed.png` | `6f0fcec7fe4e987bc3c766d2f3320450eecc3891ecccea1649c3e3f4759cf73f` | P |
| B2-REV-324 | `game/assets/art/sprites/warden_echo/phase_3/fore_arm/idle.png` | `db2d7726201b1eb6e402cdd0aa387037d13991cd220e2a1a99ddd9a6e18b9f63` | P |
| B2-REV-325 | `game/assets/art/sprites/warden_echo/phase_3/fore_arm/recover.png` | `38a7856e0d68243ce34accf18dc97b7bfe615fdb63ed5c0499462ab95f800591` | P |
| B2-REV-326 | `game/assets/art/sprites/warden_echo/phase_3/fore_arm/slam.png` | `0a76b5c5521e9fae18fd10e094f71b78a7095a105a1d19221914d78866604390` | P |
| B2-REV-327 | `game/assets/art/sprites/warden_echo/phase_3/fore_arm/stagger.png` | `6508dad2d188c8f2ccb3b7ea977dc7955f3e86f8b74061c3239b5ce8ed73c517` | P |
| B2-REV-328 | `game/assets/art/sprites/warden_echo/phase_3/fore_arm/sweep.png` | `638565fbae03c827abda2ec17fc98a58c7c2d65173f2c169df1ee1157293cf5d` | P |
| B2-REV-329 | `game/assets/art/sprites/warden_echo/phase_3/fore_arm/telegraph_crystals.png` | `8f17a63974bc34437e31fdad48a8fc572776366476e3d55638b87045cd1be02f` | P |
| B2-REV-330 | `game/assets/art/sprites/warden_echo/phase_3/fore_arm/telegraph_expose.png` | `abf44b68fc7eabee4ec710504f21f2584ff438bad00f2f53c4f06b898615e918` | P |
| B2-REV-331 | `game/assets/art/sprites/warden_echo/phase_3/fore_arm/telegraph_slam.png` | `557095d955aa6acd927702494270e4e4ea59d65db059a72fbe57acc6b6c578af` | P |
| B2-REV-332 | `game/assets/art/sprites/warden_echo/phase_3/fore_arm/telegraph_sweep.png` | `5a978444421767b528c0c840159c0c4eb36d50c5a4271b48999a895a51ed218e` | P |
| B2-REV-333 | `game/assets/art/sprites/warden_echo/phase_3/idle.png` | `33bd6dec84e372a3de66a19ebb5742ee7a12b208489837801e46808abcdc9dea` | P |
| B2-REV-334 | `game/assets/art/sprites/warden_echo/phase_3/manifest.json` | `242bbf7b4ae9a946879be63e11667a1690cc09ff94c3c3088734e2882e9f5185` | P |
| B2-REV-335 | `game/assets/art/sprites/warden_echo/phase_3/rear_arm/crystals.png` | `7ef3fc46631c19b56d652908daf3dbae919084d83c425d08d537ed3048c854a4` | P |
| B2-REV-336 | `game/assets/art/sprites/warden_echo/phase_3/rear_arm/dead.png` | `be11af795cba681bf5c632a04b8df87aa89b9bfb05016a37826b9c53ce96a747` | P |
| B2-REV-337 | `game/assets/art/sprites/warden_echo/phase_3/rear_arm/exposed.png` | `1d8f687b9e46bf77961110bfdf70671df37ce99f662d874f184c9e89b6b4a1fc` | P |
| B2-REV-338 | `game/assets/art/sprites/warden_echo/phase_3/rear_arm/idle.png` | `bd0193e5ffbc3a983a10d055ef2e9fe049a05e0234a46bbf1db21266e2fbb1f9` | P |
| B2-REV-339 | `game/assets/art/sprites/warden_echo/phase_3/rear_arm/recover.png` | `4347a7291076bd80e215d5ff05547b11719f270bf76d21e69a278bf225cc0c63` | P |
| B2-REV-340 | `game/assets/art/sprites/warden_echo/phase_3/rear_arm/slam.png` | `cdbb60bcc4013a09ba660891c4701c3e948bda647ba19235e86ab778a107b1a4` | P |
| B2-REV-341 | `game/assets/art/sprites/warden_echo/phase_3/rear_arm/stagger.png` | `053a52b8f929823738c0edf77632b6290ebb7a2dfa38f5eac4763cec38d1eba8` | P |
| B2-REV-342 | `game/assets/art/sprites/warden_echo/phase_3/rear_arm/sweep.png` | `1dc8de6fcd52ad38727e29faa03096d4433237d70d16559fa444b21acaa51f92` | P |
| B2-REV-343 | `game/assets/art/sprites/warden_echo/phase_3/rear_arm/telegraph_crystals.png` | `3b20cf0ff27d292c9f6de565a4067f95c5edba9311451151e3e66d36c173d6b0` | P |
| B2-REV-344 | `game/assets/art/sprites/warden_echo/phase_3/rear_arm/telegraph_expose.png` | `18ef35f6621af514f9df64f78b565915368d0313a0537624e61bde29424709ed` | P |
| B2-REV-345 | `game/assets/art/sprites/warden_echo/phase_3/rear_arm/telegraph_slam.png` | `c85fb097fbf10f2cfe69385c096b2f280169b2525363ba55f11868b2ea7476ef` | P |
| B2-REV-346 | `game/assets/art/sprites/warden_echo/phase_3/rear_arm/telegraph_sweep.png` | `5e60332a61fd7e45e6f45824727f38d23283439a7232834caf7243fe74dc1b4f` | P |
| B2-REV-347 | `game/assets/art/sprites/warden_echo/phase_3/recover.png` | `67204456997688a6fc9d2fe4c0594647842733099c573b8c414a30af20fb4dd5` | P |
| B2-REV-348 | `game/assets/art/sprites/warden_echo/phase_3/slam.png` | `feb78493b720c499836a19f08ee66f54e3898f0a2b3bf99dcc4eb0c55b50a0fd` | P |
| B2-REV-349 | `game/assets/art/sprites/warden_echo/phase_3/stagger.png` | `de15fe40ce9fc6295b57b13dfc6fafdd010ae7275c5fa3764bab8adc0979c804` | P |
| B2-REV-350 | `game/assets/art/sprites/warden_echo/phase_3/sweep.png` | `15276d1c740affb5b33ef95241a26d718f99f3e48b0aaf5a6d25742bda3c6267` | P |
| B2-REV-351 | `game/assets/art/sprites/warden_echo/phase_3/telegraph_crystals.png` | `5bb3c4e5258cfc87627107edf8a6d7304bd40e167870261453406ffe06df3827` | P |
| B2-REV-352 | `game/assets/art/sprites/warden_echo/phase_3/telegraph_expose.png` | `2ee0217a44413532c8d6b46b0e87bb4dea5c8a430380aeb47d3d542cfe516bde` | P |
| B2-REV-353 | `game/assets/art/sprites/warden_echo/phase_3/telegraph_slam.png` | `0e990a67188e59210b269b05a064d72132c664b0c8326d528183d48cea79b495` | P |
| B2-REV-354 | `game/assets/art/sprites/warden_echo/phase_3/telegraph_sweep.png` | `bc3fc9aa78c200156d76fce847f8dc2ef790941d393516c26e05d24ed9a41715` | P |
| B2-REV-355 | `game/assets/art/vfx/mage_area_frost/manifest.json` | `693d2d53341be2a36760b8ea75341b72c82787b47a299515e058bde2c45d43b5` | P |
| B2-REV-356 | `game/assets/art/vfx/mage_area_frost/skill_area.png` | `a5d8af9648ef394aed568a255e50c821d8a8600a384380569997e6774dd9a21e` | P |
| B2-REV-357 | `game/assets/art/vfx/mage_chain/manifest.json` | `2cb18a7758764cb2f8cab672b79df853e2d7d939f9fe6d5fe4e3eb9f810fa130` | P |
| B2-REV-358 | `game/assets/art/vfx/mage_chain/skill_chain.png` | `c95329fbc1021bdd8187af2ec52963ff6f27ce9605ab454e75fb41ebc0f71f7c` | P |
| B2-REV-359 | `game/assets/art/vfx/mage_skills/manifest.json` | `679a05a9d472f92bd50413d865165a1443a0486639ea508db17030e3231d5ed1` | P |
| B2-REV-360 | `game/assets/art/vfx/mage_skills/skill_area.png` | `171d59c4a1daf93e7ee177b82ede40fe7314f9bf5081d3f9d38cacdee7e5e96a` | P |
| B2-REV-361 | `game/assets/art/vfx/mage_skills/skill_ring.png` | `6636fe01366a586dba5c42b919aaaaa049dc15155511eadd592ad5fb899b2364` | P |
| B2-REV-362 | `game/assets/art/vfx/mage_starfall/manifest.json` | `ea9b35b93eeb61c93813c417b28c7c3329df172e04af18409bbc4c422b164add` | P |
| B2-REV-363 | `game/assets/art/vfx/mage_starfall/skill_area.png` | `a16d2d0841834b9aeab7dea9f9b787c5783924a2bdc5fc5d70d7a58dde0050b4` | P |
| B2-REV-364 | `game/assets/art/vfx/mage_starfall_frost/manifest.json` | `a48769379ead6ae774ba58901ae93d0707a64c438755fab201b385643d460855` | P |
| B2-REV-365 | `game/assets/art/vfx/mage_starfall_frost/skill_area.png` | `3f9f501e35f09ee03d96218f8e3808ec586ed14e9e5adaf3229829a96d9fd7dc` | P |
| B2-REV-366 | `game/assets/art/vfx/mage_starfall_thunder/manifest.json` | `bf0a9190328aa5a64c7e6f65997ebc7ce054d4970e2d37c28b0be4bcda37c41e` | P |
| B2-REV-367 | `game/assets/art/vfx/mage_starfall_thunder/skill_area.png` | `9ffc6efd036b27f9b1287a6d3603d30172f43f75c8e0b9cacaaa035741196274` | P |
| B2-REV-368 | `game/assets/art/vfx/warrior_dash/manifest.json` | `b845128969235fa43e5541b335567e4ad1147ee2dab967faf488a15ca0503001` | P |
| B2-REV-369 | `game/assets/art/vfx/warrior_dash/skill_dash.png` | `76f318f5a59351503ec01ad6dd9dfd5a6ff6630c9af5f81b609fcd1ca201f54d` | P |
| B2-REV-370 | `game/assets/art/vfx/warrior_dash_long/manifest.json` | `c334a11698cc5dbf54d68dac5d1860765cd7656fd6499ede2edde14e9c7b6cc9` | P |
| B2-REV-371 | `game/assets/art/vfx/warrior_dash_long/skill_dash.png` | `f360fa2c963adb75f57beea784fd417ef220f1c71289118777db99921d7eb19d` | P |
| B2-REV-372 | `game/assets/art/vfx/warrior_skills/manifest.json` | `f00f44ddbe6807700c556313487c5a5236c2864624124c4498f72b692eb9a187` | P |
| B2-REV-373 | `game/assets/art/vfx/warrior_skills/skill_heavy.png` | `3918f04e95f257b92ec135e10ee3e17d21b0dec2ce354a9583aa081df8dcf8b4` | P |
| B2-REV-374 | `game/assets/art/vfx/warrior_skills/skill_multi.png` | `ffd60ae9bd71064bc36bfc4722d6059973de9a2570c6cb747474a65ceed5e088` | P |
| B2-REV-375 | `game/assets/art/vfx/warrior_skills/skill_spin.png` | `0f17225260c171db86db179af23cd47647cc35bf1a9f6063679beb4d39f7ea83` | P |
| B2-REV-376 | `game/assets/art/vfx/warrior_ultimate/manifest.json` | `83dab42f0a80a04a1547fc20f472b9d39de51a305ac548871341100fa85d9416` | P |
| B2-REV-377 | `game/assets/art/vfx/warrior_ultimate/skill_spin.png` | `8fc8f7d6bdb532e171fba0214251cd349d99790b8c7c3c215b176362f4e9247a` | P |

## 璃安 A 图层清理修订

以下 68 项是现行 PNG 与 ORA，替代同一路径 LR2 版本。来源为已通过的 A 主帧及法师同尺度草帧。保留原层；冷灰替换发缘逆光、战士外衣配色匹配法师、四邻域归并孤点，重定位五帧碰边图层。使用 Pillow、NumPy、OpenCV 编辑。使用与分发条件沿用原台账 T 类。

| ID | 路径 | SHA-256 | 类别 |
|---|---|---|---|
| LR-CLEAN-001 | `game/assets/art/sprites/lian_warrior/idle.png` | `0a021188c3f74dca9a9422aa6b20be60a95994fb4907532a885240672566fce1` | T |
| LR-CLEAN-002 | `art_source/sprites/lian_warrior/idle.ora` | `a9348952fe2f1f4847c9c39283e7aa83f1c8fab7f1f6ef65c96e00dd2feefe38` | T |
| LR-CLEAN-003 | `game/assets/art/sprites/lian_warrior/run.png` | `07333f159132ff7999860938713a1d2ae67015d1c88d6df6b19bfe2e8dbc9b21` | T |
| LR-CLEAN-004 | `art_source/sprites/lian_warrior/run.ora` | `414414eda82bb427e4faf302a80b8e60ff28598b3fd870c87534c77fbee1ab6a` | T |
| LR-CLEAN-005 | `game/assets/art/sprites/lian_warrior/jump.png` | `97584a826a46628840af2285f73f26e68fb80bc9014789bb10c4723b0f40acc5` | T |
| LR-CLEAN-006 | `art_source/sprites/lian_warrior/jump.ora` | `6b2280ce73fcb3828eea0e50803989c7867278eddefa9daed8f18f4602f881b0` | T |
| LR-CLEAN-007 | `game/assets/art/sprites/lian_warrior/fall.png` | `9ea37ad5d5b868a1d0218179ee9daf7b4555ef3b9943e327b6873cdcf52110a1` | T |
| LR-CLEAN-008 | `art_source/sprites/lian_warrior/fall.ora` | `0275233cafc87e6ed5b0ddf88e532a164ba3dc5d011d4333c27b27f6e0e7e43f` | T |
| LR-CLEAN-009 | `game/assets/art/sprites/lian_warrior/land.png` | `7d180ae14e86632d6859c707f4b8bd4d06df07371f42c99841920dae1327eb15` | T |
| LR-CLEAN-010 | `art_source/sprites/lian_warrior/land.ora` | `d341ae2e86032e2cf23613eb56c23edee4d114655d74cb3be73335a265a4ab30` | T |
| LR-CLEAN-011 | `game/assets/art/sprites/lian_warrior/dodge.png` | `3e2f707abf9f5fd76d0e85b74f4b11228831e26ebd32cbc8fc7ef9fac6e5a3b4` | T |
| LR-CLEAN-012 | `art_source/sprites/lian_warrior/dodge.ora` | `09a52e3c00e0a93c5753e4571b44b13b1075fe7e68c41d002f12cdac619f8096` | T |
| LR-CLEAN-013 | `game/assets/art/sprites/lian_warrior/hurt.png` | `f05a7dfb5996322931daa8951c8c6253130fadf5f62ad74afd99d75c458d13ba` | T |
| LR-CLEAN-014 | `art_source/sprites/lian_warrior/hurt.ora` | `aaba87518ed2bee98f52d14d8515480c7bbd7e78371059af48337364bd639622` | T |
| LR-CLEAN-015 | `game/assets/art/sprites/lian_warrior/death.png` | `740187fbedd542fb537a10a2d12dd44c310d568d8791ea95a3ec2f7b49ac317b` | T |
| LR-CLEAN-016 | `art_source/sprites/lian_warrior/death.ora` | `37b5abe7460538f846c378b0d977a6ab48add1a810cc8585a20e1d7b010afc0e` | T |
| LR-CLEAN-017 | `game/assets/art/sprites/lian_warrior/interact.png` | `9496e397f2667828e0c7c8df5e7987ba17aca2262154f0dbeced7a381740b6d2` | T |
| LR-CLEAN-018 | `art_source/sprites/lian_warrior/interact.ora` | `8bac0099ae8706342b06d1ac265898ce56a028ccd2a75081a2473a21a18d214a` | T |
| LR-CLEAN-019 | `game/assets/art/sprites/lian_warrior/attack_1.png` | `4fb9fc178d6f0da4f3abfca2d047fbddf54d7f4e515406bea97d83a752a19b41` | T |
| LR-CLEAN-020 | `art_source/sprites/lian_warrior/attack_1.ora` | `49a230bc21227d1b9d42ed2b0ea21cd2705c68bfdd05bbf8873fa8e861afb4c7` | T |
| LR-CLEAN-021 | `game/assets/art/sprites/lian_warrior/attack_2.png` | `c6c27b9d74f4623c09b7e9fecb65973092d4e20d8ad52d8b7468a716af1eacc4` | T |
| LR-CLEAN-022 | `art_source/sprites/lian_warrior/attack_2.ora` | `acd6670d9c8d3353e22d065e1fb2d0060264d672a855330604ab8739dc19ae70` | T |
| LR-CLEAN-023 | `game/assets/art/sprites/lian_warrior/attack_3.png` | `6f76e521884d996d0df8740ad21204bf99f6a9582b80d793c235eaed71a46f3d` | T |
| LR-CLEAN-024 | `art_source/sprites/lian_warrior/attack_3.ora` | `dcd326c516604b510b686053c109132ddef35b8961c31d9ed64aa8fcafb233dc` | T |
| LR-CLEAN-025 | `game/assets/art/sprites/lian_warrior/block.png` | `05eb7f96b7a40124be583e479ccfa8af9fa73c56a8b01a64d438a9dc1a645eb5` | T |
| LR-CLEAN-026 | `art_source/sprites/lian_warrior/block.ora` | `7ee9e0d90deec65dbd934e70feeef4e956e1031b5c50afacf3570c44482b3867` | T |
| LR-CLEAN-027 | `game/assets/art/sprites/lian_warrior/block_hold.png` | `9c844544c49cce873d82d380683ceb015f345a857726a9413e3115826a00fa5e` | T |
| LR-CLEAN-028 | `art_source/sprites/lian_warrior/block_hold.ora` | `1f36b95ad7998d3847549c3d79bf4066aebc02326a544929547daee69228b9c5` | T |
| LR-CLEAN-029 | `game/assets/art/sprites/lian_warrior/skill_dash.png` | `e30ed3ec7292fd07a1f2c186c1e0b6e8ff20d750a394c7c74bc45a959d8043af` | T |
| LR-CLEAN-030 | `art_source/sprites/lian_warrior/skill_dash.ora` | `8b8b8ec64b3345adcabf37fdac781cb4ec331c4684c748dedb1aa4c608ef084c` | T |
| LR-CLEAN-031 | `game/assets/art/sprites/lian_warrior/skill_heavy.png` | `03ab66a10f45ea7c71f0c8f5a5d55798f059fe048d0be4742ffe473d5278f70d` | T |
| LR-CLEAN-032 | `art_source/sprites/lian_warrior/skill_heavy.ora` | `7ff635720cd686983871c8efe466a841b561fa61cf3c1eb3cabb1210933becd1` | T |
| LR-CLEAN-033 | `game/assets/art/sprites/lian_warrior/skill_multi.png` | `f190ef6ffdf7e09bc217eba14954d756bafd94171b9fd35ea4bc8312f032ed17` | T |
| LR-CLEAN-034 | `art_source/sprites/lian_warrior/skill_multi.ora` | `f606caa7351a7a577db6be408c8a2df71b05e40d5a904e1337a00fb7cf8464e0` | T |
| LR-CLEAN-035 | `game/assets/art/sprites/lian_warrior/skill_spin.png` | `f06a50d456e1e9a9b7f03cea1a720bdab52ee5c9483e5719c0bb8be70dab693a` | T |
| LR-CLEAN-036 | `art_source/sprites/lian_warrior/skill_spin.ora` | `8e1a3b0f60ba55792ff8dcbba975719f06d2787e05809e3c3a0f106e59bec142` | T |
| LR-CLEAN-037 | `game/assets/art/sprites/lian_mage/idle.png` | `8089be7eea0cd4f40f2c152e3ec3833d435a93f5f265ac466a9d16be012ba94b` | T |
| LR-CLEAN-038 | `art_source/sprites/lian_mage/idle.ora` | `09d6ce82824937e5ad125572a5f61c98cda75855994cc1667b563b76281cc726` | T |
| LR-CLEAN-039 | `game/assets/art/sprites/lian_mage/run.png` | `627fd90f373118981a304ad1253383edc721da45a2a6f864bf11c3f6b7bb2ba9` | T |
| LR-CLEAN-040 | `art_source/sprites/lian_mage/run.ora` | `8599f22468ccb314184443d9ba05bbae6a2dd8e62843f9dfd4536677b49ac3f2` | T |
| LR-CLEAN-041 | `game/assets/art/sprites/lian_mage/jump.png` | `01bca0ef1521fa7e407c6e4a019bf7289d4161c86cf3f066e893494fdc09b849` | T |
| LR-CLEAN-042 | `art_source/sprites/lian_mage/jump.ora` | `003938237c901f04a523fa63ca2c8e8653bf005240571a757caf807e355b786c` | T |
| LR-CLEAN-043 | `game/assets/art/sprites/lian_mage/fall.png` | `d1a16bf14d10d303661639b1e15d302ddb9635ba56d9558c305f1339b547efd3` | T |
| LR-CLEAN-044 | `art_source/sprites/lian_mage/fall.ora` | `e285525dbfac1c1044a6a0e5c1d21a91711319bb1862551290ea2f8462a6db69` | T |
| LR-CLEAN-045 | `game/assets/art/sprites/lian_mage/land.png` | `83b1d6756d4f329059ad66d705126be62f470e569f775ca5776d5abf9784aee3` | T |
| LR-CLEAN-046 | `art_source/sprites/lian_mage/land.ora` | `39dbf53f5f19f21edeba308ad9db472ee0b3570cc4f2bc557e9d93530819c74a` | T |
| LR-CLEAN-047 | `game/assets/art/sprites/lian_mage/dodge.png` | `5a1d5d73b84389e0ca450de800a4c67b2f862878f0734c794e4a371e41906df6` | T |
| LR-CLEAN-048 | `art_source/sprites/lian_mage/dodge.ora` | `7f8b0716e320a3f2f0acf8d616dffbf480a60af708918d1cb55a5ee11cf17b64` | T |
| LR-CLEAN-049 | `game/assets/art/sprites/lian_mage/hurt.png` | `7920ad06c9fb85da8f40be07516de031c659f4529d248f1ca3b07dae2f29d769` | T |
| LR-CLEAN-050 | `art_source/sprites/lian_mage/hurt.ora` | `19122c4a409a673827afa0ea2fe3c1ded4ee34165847660dd0f0c2ce3bc4f79c` | T |
| LR-CLEAN-051 | `game/assets/art/sprites/lian_mage/death.png` | `6484970f591218e886e99292b5b018f2fe61ca051531ce73d6155b929d77062d` | T |
| LR-CLEAN-052 | `art_source/sprites/lian_mage/death.ora` | `c06eef6c79a90b34292221ab9dc6905702cbac3b4ff93a923b2a694ce471d314` | T |
| LR-CLEAN-053 | `game/assets/art/sprites/lian_mage/interact.png` | `e4c48dde14eb1be12e5c22f5a179170de5719f38b8a65b7a4595e6c3a144c2a1` | T |
| LR-CLEAN-054 | `art_source/sprites/lian_mage/interact.ora` | `2a1ddb400a19cb0fcb5927b7924be1817afa0a6626d77ebbc0456a92bc6a53d4` | T |
| LR-CLEAN-055 | `game/assets/art/sprites/lian_mage/cast.png` | `6197094e12305f2fe821cb5a7c1cb924734a507a8766d8cbaaa8ece208e7ee4b` | T |
| LR-CLEAN-056 | `art_source/sprites/lian_mage/cast.ora` | `a8e66a8c13ffc125989186d57c2ec18da19df35911e2ad1d1b30b31d10ae74b5` | T |
| LR-CLEAN-057 | `game/assets/art/sprites/lian_mage/charge.png` | `b11924fb26a1be4937153f315e1f93d944cd5f5a12f99a60fef397a6ea855228` | T |
| LR-CLEAN-058 | `art_source/sprites/lian_mage/charge.ora` | `3627c53e4c70a29fd01b5c5e5200d84c3fd0ad758bf312639784598d9024dee2` | T |
| LR-CLEAN-059 | `game/assets/art/sprites/lian_mage/charge_hold.png` | `f48a0d42517c5debcc557c6774ef50792f88f76a1574ed8ab5c7c2c5e1f4b7d0` | T |
| LR-CLEAN-060 | `art_source/sprites/lian_mage/charge_hold.ora` | `af0f3cf974247db75b931355b8be20eaf60d7516ef39d6455b49bbff5b198873` | T |
| LR-CLEAN-061 | `game/assets/art/sprites/lian_mage/cast_charged.png` | `6e6af457a8d979c48a338a57a6d6db497e3ceb6da64fea483ab3cc2a6eb82c69` | T |
| LR-CLEAN-062 | `art_source/sprites/lian_mage/cast_charged.ora` | `71dbae233426b15164f425a4e36a19df51eb5983e6e319a4fd9f1ff1030ba920` | T |
| LR-CLEAN-063 | `game/assets/art/sprites/lian_mage/skill_area.png` | `794ea81d7f93756ff1b7abb74123768c9c8ed67f1a5b1e59de6f9a245c2129e4` | T |
| LR-CLEAN-064 | `art_source/sprites/lian_mage/skill_area.ora` | `c52ad7dac638c5af5afd8ad6697a307dc9cc4d150eb5986b2ed99e9be7a1e8f8` | T |
| LR-CLEAN-065 | `game/assets/art/sprites/lian_mage/skill_ring.png` | `b3e7a6cadcec7164d170d9f5012d4d0c9cbf9ce716c315ea200f7ea92dd40db7` | T |
| LR-CLEAN-066 | `art_source/sprites/lian_mage/skill_ring.ora` | `cec538ee7e70453de0ff065d02199bec24654b680e6c301d8ad4a553eaa573b2` | T |
| LR-CLEAN-067 | `game/assets/art/sprites/lian_mage/skill_chain.png` | `87a6008afd0cbea6944a935167be948d68e7d6c01a694b5351f257754a24f7d2` | T |
| LR-CLEAN-068 | `art_source/sprites/lian_mage/skill_chain.ora` | `3f391812b8778fcc5753a50cbbe25cb8ac5dc9b1bd7b12ce5e52bad270a98435` | T |

## 发版门禁

- [ ] 最终构建素材与本台账逐项对应。
- [ ] 未核实授权的文件已经删除/替换/获得正式授权。
- [ ] 必需署名与 NOTICE 已纳入可发现的游戏说明或源码文档。
- [ ] 参赛规则、华硕许可适用范围与开源边界经官方答复核对。
- [ ] GPT 概念图、临时占位图和真实游戏截图严格区分。

**严禁**将「模型能生成」「公开平台上找得到」「他人游戏也用了」当作授权依据。

## Batch 3A · 2026-11-19

P、T 条件沿用本台账第 0 批定义；不授予第三方独立素材包许可。

| 文件 | 尺寸 | 工具 | 依据与处理 | SHA-256 | 展示／商用／再分发 |
|---|---|---|---|---|---|
| `art_source/sprites/batch3/named.png` | 1536×1024 | OpenAI 内置图像生成 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `d61343199564800995e2ba44c45b1bb3822d88a7c027a7ed11a1aef29c07f528` | T |
| `art_source/sprites/batch3/villagers.png` | 2172×724 | OpenAI 内置图像生成 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `a4d77634c703fa93bf53c2281b444717bcd1e67294a4dbb14d730788ae54b725` | T |
| `game/assets/art/sprites/lian_unarmed/death.png` | 576×128 | OpenAI 内置图像生成 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `053967eead0f151b3143e256d64223a1468bd9e3767886dadfca2ac54bc2100d` | T |
| `game/assets/art/sprites/lian_unarmed/dodge.png` | 384×128 | OpenAI 内置图像生成 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `ee80a49c6ab89dbd34c75f005d8359acf4d0645e54d908ad8b2ed7ad3b7bcca4` | T |
| `game/assets/art/sprites/lian_unarmed/fall.png` | 192×128 | OpenAI 内置图像生成 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `2a5245584e082a696aa1351f215a75df582d14be0f3479db8578853081fa5bdb` | T |
| `game/assets/art/sprites/lian_unarmed/hurt.png` | 192×128 | OpenAI 内置图像生成 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `32cb601e73170c36a17df26d0b2b7a577c603a21df396330446b17c69f6294a5` | T |
| `game/assets/art/sprites/lian_unarmed/idle.png` | 576×128 | OpenAI 内置图像生成 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `c70c7e52d75edf9864fb1f68e01ca3a2fe9c1abb377fe139544efcf8bef7380c` | T |
| `game/assets/art/sprites/lian_unarmed/interact.png` | 192×128 | OpenAI 内置图像生成 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `cc8db9659a81c4f19afea7061558b7fc86a09dd8c37696f30dfeb30f990eb5cb` | T |
| `game/assets/art/sprites/lian_unarmed/jump.png` | 192×128 | OpenAI 内置图像生成 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `abb9b5b3506d9ff7b1293f9cb5677fb4acec7b556803052f965cd6972c4bceb7` | T |
| `game/assets/art/sprites/lian_unarmed/land.png` | 192×128 | OpenAI 内置图像生成 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `cf36719732707acd7e71d0d4da4f1a5b533922441161ffe44d23eb50aa54b281` | T |
| `game/assets/art/sprites/lian_unarmed/manifest.json` | JSON | 项目网格制图 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `ae253ab42d36c3b23cd78d3ae7b0ba7395b6bc8af98541f6e8f331b57f879101` | P |
| `game/assets/art/sprites/lian_unarmed/run.png` | 768×128 | OpenAI 内置图像生成 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `2a692c307e38f99fd404616abb007ce8022ff2c3fd22d5c97ddd79f3ca3e31e1` | T |
| `game/assets/art/sprites/npc_che/idle.png` | 384×128 | OpenAI 内置图像生成 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `8df9c6e6216f0dd5b568d26ea173b97131131f345ac48a75b6b7c54d88fba02f` | T |
| `game/assets/art/sprites/npc_che/idle_weak.png` | 192×128 | OpenAI 内置图像生成 / Pillow | 以 idle 首帧为底，前倾、低头、屈肘护腹，保留 2 帧呼吸及底行。 | `0f733b78513195aea755e5abbde9924fdfa3cc87bb360ab69beb20f6426c7399` | T |
| `game/assets/art/sprites/npc_che/manifest.json` | JSON | 项目网格制图 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `6a2c429b52028ebe9563e12d590d8425c8df37758bf6f9261d4d9fc1cf2faa30` | P |
| `game/assets/art/sprites/npc_che/talk.png` | 192×128 | OpenAI 内置图像生成 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `805784921024dcb8ac63ca3c90ffdc77c91e1cfaf7e5e9cbe6a5bcf5868fd517` | T |
| `game/assets/art/sprites/npc_che/walk.png` | 576×128 | OpenAI 内置图像生成 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `4fc18b1e0ab133ffb7626ce5132d3deda19d34c70f4d403cb221676f96411b6c` | T |
| `game/assets/art/sprites/npc_gu/idle.png` | 384×128 | OpenAI 内置图像生成 / Pillow | 沿现有头部运动跟踪，逐帧在眉弓及眼窝补暗色像素簇。 | `334409a991822d8fd5bd77881e5390e60c7ec7800e882f1810f4ec6b6bb7de75` | T |
| `game/assets/art/sprites/npc_gu/manifest.json` | JSON | 项目网格制图 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `fae1c7b8e061c6f691133769e98a7dbe91c613c74c05d2d2c9ac5fe8213884b8` | P |
| `game/assets/art/sprites/npc_gu/talk.png` | 192×128 | OpenAI 内置图像生成 / Pillow | 沿现有头部运动跟踪，逐帧在眉弓及眼窝补暗色像素簇。 | `3794b20b3b54efef6f9f9cd5450e309ff48c9c3e3b4ebb45a0c95226900139a3` | T |
| `game/assets/art/sprites/npc_gu/walk.png` | 576×128 | OpenAI 内置图像生成 / Pillow | 沿现有头部运动跟踪，逐帧在眉弓及眼窝补暗色像素簇。 | `6ceb853eeb3af64bafa0ce78107acaba9116c0561088d2dffdb6a1ba6d6a6d3a` | T |
| `game/assets/art/sprites/npc_li/idle.png` | 384×128 | OpenAI 内置图像生成 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `52e2b0291bd83acb1f1515d28e78099745c6df36a759dff9793e07dad0eda618` | T |
| `game/assets/art/sprites/npc_li/manifest.json` | JSON | 项目网格制图 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `d6c5aa6b24bc70ef7eed4bf583b52d16d72fac2929421e13bc9bf37290338701` | P |
| `game/assets/art/sprites/npc_li/talk.png` | 192×128 | OpenAI 内置图像生成 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `91dc61c2200adb8a8a148ff80e2914c1feda40dfff7fb257c3fe8c13534023f5` | T |
| `game/assets/art/sprites/npc_li/walk.png` | 576×128 | OpenAI 内置图像生成 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `a3a0824967ac56ea43433a208617d5b7b19760207420d844ffadc6deaa7888c5` | T |
| `game/assets/art/sprites/npc_ling/idle.png` | 384×128 | OpenAI 内置图像生成 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `622a06c33fe01c6a1dce94b1e0ff9ee3dc65c6eed7863dae5ea2904ecb60a9b4` | T |
| `game/assets/art/sprites/npc_ling/manifest.json` | JSON | 项目网格制图 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `44714c1a937d00755381880bf3d9f599edbe57c67982029fcf4864f3843772f6` | P |
| `game/assets/art/sprites/npc_ling/talk.png` | 192×128 | OpenAI 内置图像生成 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `4762d39e6f44bd8f71f241832c17a704b72d4bedcb250b4c0dbe325557d30aa6` | T |
| `game/assets/art/sprites/npc_ling/walk.png` | 576×128 | OpenAI 内置图像生成 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `94150c437e9d92d8ea0723de26cb092ffa3107cf438f5e4ba36dc4b5fe26f26d` | T |
| `game/assets/art/sprites/npc_qi/idle.png` | 384×128 | OpenAI 内置图像生成 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `4819ac14dc160b3ae998c91ae35e6fbd160aa327a88b42efe6481e5de1df4d67` | T |
| `game/assets/art/sprites/npc_qi/manifest.json` | JSON | 项目网格制图 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `6d66ae4ba4df2892fa206a9caeb21b2aa932e2861068140dc04ff0c1b71de2f4` | P |
| `game/assets/art/sprites/npc_qi/talk.png` | 192×128 | OpenAI 内置图像生成 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `28631f8aa24a9c656392dbc7232d471af195d41d7aeefffcc3b296a14f1dc668` | T |
| `game/assets/art/sprites/npc_qi/walk.png` | 576×128 | OpenAI 内置图像生成 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `ded10802dd40838a7895a3ea03a00a2370af8c4d45d6fa26b7843503c0f5e48c` | T |
| `game/assets/art/sprites/npc_townsfolk_a/idle.png` | 192×128 | OpenAI 内置图像生成 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `5b6b79711023aec4d280989a63e0bb2bf9b31d35220867a138508a2632500f86` | T |
| `game/assets/art/sprites/npc_townsfolk_a/manifest.json` | JSON | 项目网格制图 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `276a2b7fbedf47518fb38c1edba94024bf774fefc078d533390c994a546b509c` | P |
| `game/assets/art/sprites/npc_townsfolk_a/walk.png` | 576×128 | OpenAI 内置图像生成 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `9f7c9f8f25fd7dffba667b51475e63a75b5450dc6c3d779b3030decdbde6a052` | T |
| `game/assets/art/sprites/npc_townsfolk_b/idle.png` | 192×128 | OpenAI 内置图像生成 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `5f910b63baa7390629c2dd408b39b1a691f8238e405ff1f58951ef8565cdfa31` | T |
| `game/assets/art/sprites/npc_townsfolk_b/manifest.json` | JSON | 项目网格制图 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `6999c694a185b1cab12d3c7af13f36b9754e012a8daf666884b1770385986600` | P |
| `game/assets/art/sprites/npc_townsfolk_b/walk.png` | 576×128 | OpenAI 内置图像生成 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `f130f57b2fdf381168f0468688c002ac4b2732ac551ad14ea37bc67950a86e81` | T |
| `game/assets/art/sprites/npc_townsfolk_c/idle.png` | 192×128 | OpenAI 内置图像生成 / Pillow | 沿现有头部运动跟踪，逐帧在眉弓及眼窝补暗色像素簇。 | `15a74394aa89ace9f8c7b0557e65533d4fb76258b392797e2e3201a466c819f2` | T |
| `game/assets/art/sprites/npc_townsfolk_c/manifest.json` | JSON | 项目网格制图 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `6007bcce7ad1a460a1830d5ca8ce2d374869d6e437866236b9448ec195807d55` | P |
| `game/assets/art/sprites/npc_townsfolk_c/walk.png` | 576×128 | OpenAI 内置图像生成 / Pillow | 沿现有头部运动跟踪，逐帧在眉弓及眼窝补暗色像素簇。 | `9be209b69cf20943d7877d11b17ea07fd3b16a150de9e7238de5cb7d7495dedb` | T |
| `game/assets/art/sprites/npc_yan/idle.png` | 384×128 | OpenAI 内置图像生成 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `24f52c0723ecfa3b0997c3345bbdc59ffe03eb6399e5ccbec31fdfb319435f18` | T |
| `game/assets/art/sprites/npc_yan/manifest.json` | JSON | 项目网格制图 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `2922d5eb6a74fd372b3b715006682f068340b50cee95300b79326814714f9071` | P |
| `game/assets/art/sprites/npc_yan/talk.png` | 192×128 | OpenAI 内置图像生成 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `a6b0bc483f4eb03407420febf474d1cb2662a6da141226e02f8f49422d34a261` | T |
| `game/assets/art/sprites/npc_yan/walk.png` | 576×128 | OpenAI 内置图像生成 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `dbe179895425446b73de1cca3212f5846ec07c7f98ac006fff92b42447ae6845` | T |
| `game/assets/art/sprites/young_lian/idle.png` | 128×88 | OpenAI 内置图像生成 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `9fb4a819bc8c56ad47dc56da17b5d24ce3f912f62212868ba85d4270bf362867` | T |
| `game/assets/art/sprites/young_lian/manifest.json` | JSON | 项目网格制图 / Pillow | 六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。 | `46a1202912bebfba953af0b7eaef050575df19883f2b22853c1cc7c1e010d163` | P |

## Batch 3B · 2026-11-19

P、T 条件沿用本台账第 0 批定义；不授予第三方独立素材包许可。

| 文件 | 尺寸 | 工具 | 依据与处理 | SHA-256 | 展示／商用／再分发 |
|---|---|---|---|---|---|
| `art_source/backgrounds/batch3/architecture.png` | 1774×887 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `9152545c55881380560c7a8bef3f4a835e7db9178cf1426c567d7d700c5a03a9` | T |
| `art_source/backgrounds/batch3/buildings.png` | 1312×1199 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `7b3bc73b25e06d1d6524fb2a7f15ff869028d8ee5eed4781a5d3010eec5308be` | T |
| `art_source/backgrounds/batch3/distance.png` | 1672×941 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `be15f575c0ee32f275632e2bda52db887caaf416c0de075b469bd8f3380d9a81` | T |
| `art_source/backgrounds/batch3/objects.png` | 1374×1145 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `de7ce7379b7bb9a0739ea6643f3d078415b086eab8d3274cd98e8a619ce8c9bf` | T |
| `game/assets/art/backgrounds/archive_far.png` | 1920×1080 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `c3fdddc13aaa6769a4fdcc72fca1837e681d8f5dab5c2b4ec858863af98e4a24` | T |
| `game/assets/art/backgrounds/archive_mid.png` | 1920×1080 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `b00328d50f34798f6a8c80c1592b8d8494fbeb41e4e60ddbee943423280b3baf` | T |
| `game/assets/art/backgrounds/dream_far.png` | 1920×1080 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `f9a39537b5911b780620a63b26e401009c63781dd774948264ea565bf6c5fbd9` | T |
| `game/assets/art/backgrounds/dream_mid.png` | 1920×1080 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `321528ba673fe88370cd90298c610cf857e8ee0e6af6d8db58aabb1ff80ba01a` | T |
| `game/assets/art/backgrounds/forest_far.png` | 1920×1080 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `1a1eaae5a9379700f6a4b664dc89effd08637b71a9527e1003343cb91b1e89b2` | T |
| `game/assets/art/backgrounds/forest_mid.png` | 1920×1080 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `5b2523fc19863dfe11c7c1b2af200478d5e775199a85d5c8606bebdd8a6cfac6` | T |
| `game/assets/art/backgrounds/forest_near.png` | 1920×360 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `ae6f5d92f939c272f0c7f2e0a7e0b68833056832e9dca70bcb30951b575141ea` | T |
| `game/assets/art/backgrounds/mine_far.png` | 1920×1080 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `de0090669c683f02aab4cf5071fec47dc6e6fd692b263a27366f242ad0091365` | T |
| `game/assets/art/backgrounds/mine_mid.png` | 1920×1080 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `d6d3aa482ca566f113b380ffdbbc835f2ffe288e95efe51e92115f81b4dd07a9` | T |
| `game/assets/art/backgrounds/mine_near.png` | 1920×360 | Codex 原创网格制图 / Pillow | R22（2026-11-20）：参照项目矿坑色调，自绘斜撑、绳灯、碎石；循环移位与 2× 最近邻，无第三方图像。 | `54192ac5f4a2aa0ba43455be22d8b1bc76aaf792aa53cdb27b5ab8a133332cea` | P |
| `game/assets/art/backgrounds/tower_core_far.png` | 1920×1080 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `e493d2159a104a8c176ef851bc23cd7211043a78c54f24e20919c1102b916d88` | T |
| `game/assets/art/backgrounds/tower_core_mid.png` | 1920×1080 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `907b06a70cfbe5fa6074ce8c019af1b3c6a4869163f33660e9e1536cd8032168` | T |
| `game/assets/art/backgrounds/tower_far.png` | 1920×1080 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `3461747e6acdc4e0906586e26829327f5316d252a5a6fa490a7e9b0196b12ed7` | T |
| `game/assets/art/backgrounds/tower_inner_far.png` | 1920×1080 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `9490b146b8562a4dabc6e61389633377e870baadffef934472ce9f1c7a57bf82` | T |
| `game/assets/art/backgrounds/tower_inner_mid.png` | 1920×1080 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `e18b16ce890694feeb9dc1636ab1f834aff2e2400d56949f0268d817d53dc483` | T |
| `game/assets/art/backgrounds/tower_mid.png` | 1920×1080 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `af10cb553cb652e69202846783f064a815d0b12bb3fc607633214de4c7f826d3` | T |
| `game/assets/art/backgrounds/town_near.png` | 1920×360 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `d755163ac302e7557b1e979f49599c2ab51a5534f7001e0eb541d7734e23e634` | T |
| `game/assets/art/buildings/house_a/body.png` | 384×448 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `2c500575c89dc6c955901b6037082c5a8f9ecfbd76a5d227cd296fef0ec39869` | T |
| `game/assets/art/buildings/house_a/glow.png` | 384×448 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `6254f23d0c22d55957b0ae41aef112d42d1ebd663ece402d329cf2d5005972ca` | T |
| `game/assets/art/buildings/house_a/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `81211abb088db054ceb6208f63bffaa0f64b8fae5fa2c9785744024aafada3d2` | P |
| `game/assets/art/buildings/house_b/body.png` | 384×448 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `6781b8b46b55eae9999b3ad4b607a93267a923a2137d8fdfa03371fb9c8a8a5e` | T |
| `game/assets/art/buildings/house_b/glow.png` | 384×448 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `1ed44bc1820bf036bdd40625d7ce775569f6a0282d9506517664396aa0f40cd1` | T |
| `game/assets/art/buildings/house_b/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `7d024996af688f74045f26977b1fdd73b22db70ddccd86eb17d9efba49d64fa8` | P |
| `game/assets/art/buildings/library/body.png` | 384×448 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `57266e73a559ca448dae60415a5cb01b71a3214014fb72e1c8ff22cfd71f9e37` | T |
| `game/assets/art/buildings/library/glow.png` | 384×448 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `3e07473e5ffcaeb33de41085fbf2df476c66e0cdf3fbc42e607740072b2f7da8` | T |
| `game/assets/art/buildings/library/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `5f8c75d9d7d228b730dba70495d838218a7c682179351f1391edc4be1dab5274` | P |
| `game/assets/art/buildings/smithy/body.png` | 384×448 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `cd58263b8bcf942a242ebb9afbda958d708a11577b1cda72ee264c917780b8d5` | T |
| `game/assets/art/buildings/smithy/glow.png` | 384×448 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `aa55375398a5aebb2ce7e2163d59cc4c8806dd12a6d1e2ffd5a5a0b2511b36d9` | T |
| `game/assets/art/buildings/smithy/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `d957affa3f1617afbc4c810ca5aec97fa56a3baced03cb3df6fc1d6ad1c7ce34` | P |
| `game/assets/art/props/anchor/active.png` | 64×128 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `6d291c17c28dca8a0bc4e61936ea224f4c134b0e5430f4d0c8151309640810f3` | T |
| `game/assets/art/props/anchor/glow.png` | 64×128 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `b12d5bffd0458a1173f241f6f7f17143cc6a1ec70a4c7bf42dc582832b169a17` | T |
| `game/assets/art/props/anchor/inactive.png` | 64×128 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `ab1d7d7781f1bfc7877f116f4706019bd486f23d2e09cf213b6c94f57e4d3552` | T |
| `game/assets/art/props/anchor/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `17f3d176b7e51458621991959131ce42f6b50d5b7a9ec8d6c7e823ca57bed66c` | P |
| `game/assets/art/props/breaker/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `1d9f6121cff86313325a16cc87e930ef8cb85cc4d42846b8284ef0f71a592167` | P |
| `game/assets/art/props/breaker/off.png` | 96×128 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `8adf6eb75f8673bf2a9c9e544e97c6a7ae849b78cb0ca1f5785e90193fc4ec8a` | T |
| `game/assets/art/props/breaker/on.png` | 96×128 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `04ea3e0fb729481ca8ad627085bddf6f49de777995b071b1b86988966e49659e` | T |
| `game/assets/art/props/bridge_broken/idle.png` | 128×80 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `12d43c424f89ffd429ee653e5d8aea8ec0a932a84d21710cbfb549e87062eb89` | T |
| `game/assets/art/props/bridge_broken/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `9a9a52cce849cbc9f08ecad5db7b1670de88348ec314a68b4d3121907d00aa8f` | P |
| `game/assets/art/props/cabinet/closed.png` | 80×112 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `59222f93b197b1d3273e644d3d8179cef542e848d2965011e275d56ba55f2aac` | T |
| `game/assets/art/props/cabinet/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `ce3cc98d6656c50ddbde791b3a48d8a2f1c2c283fa3e92fb2dc3bf6634005337` | P |
| `game/assets/art/props/cabinet/open.png` | 80×112 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `ab08b51ecef41c16cc0e655d826dad4fb12d3e348f49d40bc5877ce03fc8d800` | T |
| `game/assets/art/props/checkpoint/active.png` | 64×96 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `f46922f729c4a81585fc3a0759cc52ecedc589ebe7addb7d42ce22d24fda6b0a` | T |
| `game/assets/art/props/checkpoint/glow.png` | 64×96 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `8203a03edb1ff181ed08b4f358d0174acc3fc9087478591c329558a4862ff38f` | T |
| `game/assets/art/props/checkpoint/inactive.png` | 64×96 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `910388c31f4accbd9ce7e826d31c60cad0faf1e34c106c24df89712816a0f1d8` | T |
| `game/assets/art/props/checkpoint/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `7897e33e17e1df35c8f9e9cda524c0457dc3a992b4910e58b097916d77a2fcc4` | P |
| `game/assets/art/props/chest/closed.png` | 80×64 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `2dba96419c5a79206b03685d30b455aa1f9dddae1b121d93287c923eb9e4bda8` | T |
| `game/assets/art/props/chest/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `e0083216706f5a6ef2190f1b55e81ddee6c6e7cff965028ba3d14fbb415a7a61` | P |
| `game/assets/art/props/chest/open.png` | 80×64 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `32da3ab1b93837776c241f0172cb0c374d70f6cb2b1711e0c5de8c0d16963d38` | T |
| `game/assets/art/props/coins/loop.png` | 160×24 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `6eae97f2ff0234a50d7801fe52f6d994007bf20881c4b36f3ad5fb94ff6a654d` | T |
| `game/assets/art/props/coins/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `e7849f608de5789abf6967400e931f61f0d2f8700c40f2f0ccd5a9067c1d10eb` | P |
| `game/assets/art/props/collector/glow.png` | 192×256 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `5a8ae164b58e458c4ce35ab1a5fd2381aff531a35c2dabd84358bbb642669f61` | T |
| `game/assets/art/props/collector/loop.png` | 768×256 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `6f6491daa12fdd3fee588500310a89dcfea7f07ffb2c79b36b5089c2937491c5` | T |
| `game/assets/art/props/collector/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `d5e0309e2d8467fd086703fd00da821a6b4c81e6053b62c8369c9dde6964aad5` | P |
| `game/assets/art/props/crate/idle.png` | 96×80 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `60a46b76c22084c832595ae926274a90ca95c48c17fca9eaddab4e52526a54e5` | T |
| `game/assets/art/props/crate/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `adc4644c20bd652a829edb261d73956a4e84ca67db9d5f70b281269d4aaabb4a` | P |
| `game/assets/art/props/desk/idle.png` | 96×80 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `861b27fd9f5a697f0e6d95d9d945a66cd733d0e7e5f0f2c4055f2493c58416ab` | T |
| `game/assets/art/props/desk/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `57ad63a4f1ad866b8116e45a9c313801a1949b2313893a732be0cb1268aad1b4` | P |
| `game/assets/art/props/fuse/idle.png` | 40×28 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `f56ff0c2ed316947240dd53c495ffeaabb858178e105a80e8e68fa2990d2ae0e` | T |
| `game/assets/art/props/fuse/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `ca89673834dcc7cdcf1fcdd506604e374ec3d57696d253be7e6b8aac67f6ef06` | P |
| `game/assets/art/props/gear/idle.png` | 48×48 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `568adeb85130c3a60e1182648c07543a76ae3c69741e7014e7f366f844a3b25a` | T |
| `game/assets/art/props/gear/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `5409bf4858ad7c0f8818a609b3bc0fc4ee81f2474095ba2ee85cb888f9182066` | P |
| `game/assets/art/props/instrument/glow.png` | 192×192 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `4ebdda43abbf9fc8661b3edf44162031acfeda70e633e64ec4af015cc4109dd7` | T |
| `game/assets/art/props/instrument/idle.png` | 192×192 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `1df01aa1f0daeaad40fd3920703f93444bea4d21d70d1c3ebce0168e521d3a41` | T |
| `game/assets/art/props/instrument/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `72145f19a4ebedbc56cc9af62f21c60cec08a5e0143752df9d87910f96d2df15` | P |
| `game/assets/art/props/lamp/glow.png` | 48×192 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `5e8063751a5968f53bab47599dfd34be9aa90e9da54fcf203823ab63064385a2` | T |
| `game/assets/art/props/lamp/idle.png` | 48×192 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `97769c629f91a22dc07c088a8aa28d52a5f67727cb92be16a9ab0905ffeb8dd8` | T |
| `game/assets/art/props/lamp/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `69bc21a4f03d6dd2cfd5eaed7a25062280211d2a10b8ce3492a66ee6e82e75e1` | P |
| `game/assets/art/props/lever/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `429f66bee760c5d713881747b763c0780610249d69d5a5867ce2cf2b493606cd` | P |
| `game/assets/art/props/lever/off.png` | 64×96 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `6a314455f26ed66367023f4717e39877d20757a4c49b6aeb794f73398ddf899b` | T |
| `game/assets/art/props/lever/on.png` | 64×96 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `b13900ece5dc09993601773619358528659f70a3313c4fb67b7d943f7980b31f` | T |
| `game/assets/art/props/lift/idle.png` | 192×32 | 原创网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `e55355e98d1d726311ff1ecee1e45c67ccbab9179f10042c4ebc27dfc12e81a5` | P |
| `game/assets/art/props/lift/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `347d7290fe4d4bc036d7bb53da5a38aa57de7d417fc35fdda92f6de683626cde` | P |
| `game/assets/art/props/logbook/idle.png` | 64×96 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `587720dab2ada03eaf6ae7d27d90e251363d12a2f4a4bec580e303fa7ef8f0e5` | T |
| `game/assets/art/props/logbook/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `bb2a75c8980ad99172e5f1fd970caccaec740313c795f14f85a5022ff53a3587` | P |
| `game/assets/art/props/machine/loop.png` | 768×192 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `f67f17369c0931aecb10f4ff0b2a4b18b9b93b91ffe5a1025cc569e8c1879b41` | T |
| `game/assets/art/props/machine/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `2c1608ae2ac8b47b4abd66cecc8502f090b8e6ad0d209a48a033b006856f5b37` | P |
| `game/assets/art/props/note/idle.png` | 32×32 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `0d8d0f14d8827bac779307f0383e2ac0d45398554cf61beea49cfc1e4edb1ace` | T |
| `game/assets/art/props/note/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `0807ec8258d5bd5f405f31d2579542714fcf3e417a01c02406b7ada83c031ace` | P |
| `game/assets/art/props/notice_board/idle.png` | 128×160 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `14701fe73aa83600f11fa7034cf1dd899b04e22a3ffa00a4207a272fceb570e6` | T |
| `game/assets/art/props/notice_board/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `84d4a41d0ebce27f163d8aabaea4528ed28775f983dd4e544d0ee3790a3d29e7` | P |
| `game/assets/art/props/ore/idle.png` | 64×56 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `7796a0f82fa97704758ed3ab6780976890632361003c9efbcccbc6d3e26d954e` | T |
| `game/assets/art/props/ore/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `6b5177d1e713a86eb2549f5e01c2876778bb509d4230d0f5851cd1c58ef6ba7e` | P |
| `game/assets/art/props/prism/glow.png` | 160×224 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `48bbbade550085470e93410499cd5911ba402b78359625204aa42913962bdfef` | T |
| `game/assets/art/props/prism/loop.png` | 640×224 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `cc79e2b07289a4c4add22da45d7199226e71b7a09e624e63744a450ef8da7ba8` | T |
| `game/assets/art/props/prism/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `5182024b38211e0a3d258c3ec38596a1409fdad9ecf375d14be0958f5ad71b3b` | P |
| `game/assets/art/props/receiver/glow.png` | 96×128 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `03d93b01895040da781f11be984b2fa3c94b26dcda2bbb4f96ce2416e9a6eea1` | T |
| `game/assets/art/props/receiver/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `3db7d0c099cb27b97c33a2d1a09b1c18d322fa4ebfe6a8bc4a6d0966755f6ae5` | P |
| `game/assets/art/props/receiver/tuned.png` | 96×128 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `ab86d9f3a6e9f9ff363cd879916d388979942bfba929aad19fdbd4a13c93e033` | T |
| `game/assets/art/props/receiver/tuning.png` | 96×128 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `fd2f0732b7cdc38b35d93f851969c1d430dc4f959ce95d0e6b067221801c8941` | T |
| `game/assets/art/props/receiver/untuned.png` | 96×128 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `16b4a7dd43d2d139c000385fae2e4f568a8cf0ea71650dcecd84be6eb5e8bfff` | T |
| `game/assets/art/props/record/idle.png` | 64×96 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `8fdd0961290a3c3bd238a1cb2420d7f098d8b0fa08d6802d7e7cdda003b5e94f` | T |
| `game/assets/art/props/record/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `285ebc9833a5fa1be87463896539948a5ec89342517b7c7f77944be1c6b0d64d` | P |
| `game/assets/art/props/rubbing/idle.png` | 96×128 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `59dc02c995a8e259ae5d392a13c06d28f376ccf6f31e625320e6a1c63b2fbe3d` | T |
| `game/assets/art/props/rubbing/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `5170ccd9ffd2523b23eb553238ee826163d6ba64f3279165e32b601a5de3dab4` | P |
| `game/assets/art/props/safety_door/closed.png` | 128×192 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `d6cc5eae069d8ee375337d457ec2541af947301bbb5912d514be0552edb84d4e` | T |
| `game/assets/art/props/safety_door/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `9ee5e81896353bb038fa47ab64dee381ca3853dc1280ac589cac88961c9c529a` | P |
| `game/assets/art/props/safety_door/open.png` | 128×192 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `26878cccfaadd956bc859db8eabeb81d0cb556adaf8fb745a6bda109e6ab344f` | T |
| `game/assets/art/props/shelf/idle.png` | 128×192 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `dcc168b9f73e5df1ea6160c5ec8566fe648f5abd9a20a8416923993b5da41c8e` | T |
| `game/assets/art/props/shelf/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `7522041e460a0a207a3558d04fed25478372095a9f62184a8d697061e99b8783` | P |
| `game/assets/art/props/sign/idle.png` | 96×128 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `0a6146230c7928e40cd2a4421cf746424d431126506b627019574d0094b896a0` | T |
| `game/assets/art/props/sign/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `cce3c92794b19dc5f2411291c48ff7b9f3cc45a021d381bb68bf4c9d4740cded` | P |
| `game/assets/art/props/stall/idle.png` | 192×160 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `a7c07d4c7e6c56cc7cc8c531998bfd6e4983f3bb0ab13dd6f605014bb5a3b4b2` | T |
| `game/assets/art/props/stall/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `ea1e203bd7ee8dc64f81f5b052c97c097175b041e09b3ead9a91054b54965cc2` | P |
| `game/assets/art/props/tower_gate/closed.png` | 192×256 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `fd213f73705c2b4ceb54a6c2473d6b7b8340595c4f809dbbc21e5047e56e5c79` | T |
| `game/assets/art/props/tower_gate/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `4000ad6852730565a564f2ba6877f9a3f334371953c430913f8e1a9a2bd5a6dd` | P |
| `game/assets/art/props/tower_gate/open.png` | 192×256 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `dfad92045e2c21f37097a6c1c215c74f8f440fed4436ddd97aec89796ea99a62` | T |
| `game/assets/art/props/vine/idle.png` | 64×80 | OpenAI 内置图像生成 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `d0bdfa03771f2315aca51e0bbf3312215d2bfcd6afffcaaa2325a915ef424b43` | T |
| `game/assets/art/props/vine/manifest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `e18e07fd39bce209c15f3fc09db1ec1c04ef40af0c70b1a5b8d30834c0bd0ab3` | P |
| `game/assets/art/tiles/archive.png` | 512×256 | 原创网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `f07f18abe463b7b299fbc977fb58660683de669017c5bdcd4e97d51e2bce89f5` | P |
| `game/assets/art/tiles/dream.png` | 512×256 | 原创网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `a3bf1f23dd62470c2d291c476aed63004076992de4d678f7668ee120f391aa52` | P |
| `game/assets/art/tiles/forest.png` | 512×256 | 原创网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `6e188e7119e5db97c4b2c15764c959b74f24a37205fa00915d6464134613f758` | P |
| `game/assets/art/tiles/mine.png` | 512×256 | 原创网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `daca20c8083f8c56c9b2171a60e085bfec575374b177742efc2f281243d5b587` | P |
| `game/assets/art/tiles/tiles_archive.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `5cdc5760d3afd0d0ae401891b76e2494652caef463122c1542c36a5908f21762` | P |
| `game/assets/art/tiles/tiles_dream.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `e3c1ac4e23f249d1c1a592e92085a42a33021c59acbe5d69fdc7a564ad817aa8` | P |
| `game/assets/art/tiles/tiles_forest.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `d7c51e5c7cef5015e233aba5b04567b0ebcb128c039d8171cdca48502a511215` | P |
| `game/assets/art/tiles/tiles_mine.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `283a1b4590b6d5bf40a3281bd744af2ece77309cd5cd48429abd6e0bc8120f13` | P |
| `game/assets/art/tiles/tiles_tower.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `4f5e0aee62b26d81e476c279e761a4af5b08fdfd29d3ad763d78eb0a9191cbc3` | P |
| `game/assets/art/tiles/tiles_tower_core.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `d936471292115d64df684e101c8e252ca6a9aaf4f1fdf50413442dd6a9bd6144` | P |
| `game/assets/art/tiles/tiles_tower_inner.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `f2ea0e8d021936d5a5085fd3d8370aa615012243c9f744534cbb576e8088f46a` | P |
| `game/assets/art/tiles/tower.png` | 512×256 | 原创网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `5efd1d37d5d0df0722532b085bc22fdc683f45d148bb3690b3f95a22f2e8bdb0` | P |
| `game/assets/art/tiles/tower_core.png` | 512×256 | 原创网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `2236edc2be17d794a92205da94733fde335cfd26d237d340c0b3153ff8cf248f` | P |
| `game/assets/art/tiles/tower_inner.png` | 512×256 | 原创网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `41d576cfbd9d88dc8e18a09af0740e48e3a6d1395432c5dc1b3665bde93f8871` | P |
| `game/assets/art/weather/fog.png` | 1920×540 | 原创网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `42b875195a8c11737c25b322826dacd0e63afceb8dfc195dc7b84deb5e38e222` | P |
| `game/assets/art/weather/lamp_halo.png` | 192×192 | 原创网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `c8c74f355c2de6031639049052562f0b2392f725dc4766fa75940e68bd37626e` | P |
| `game/assets/art/weather/layers.json` | JSON | 项目网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `6d5faaa03b8b295f64dbdefa0b602846dde6a8a4041b9f3dad15fd461d06eb3f` | P |
| `game/assets/art/weather/puddle.png` | 192×48 | 原创网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `7f369e2902bd3732c93ef2c2af8372bbe6bed4f0d65501912b0cee9abaa0ed10` | P |
| `game/assets/art/weather/rain_heavy.png` | 512×128 | 原创网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `e45ad5ec84ea0e63b8557fd10a8ceb3bdf0bda46780ce8e28b77d86c577e75cc` | P |
| `game/assets/art/weather/rain_light.png` | 512×128 | 原创网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `8e6dd197f0848d342f77d86e36ad81d48cf706914fa3ddaf5d5abab59a443677` | P |
| `game/assets/art/weather/rain_medium.png` | 512×128 | 原创网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `719800953cea72e222a6a6e0f6dafaa709bb165569b119f91b61ebab0269db6f` | P |
| `game/assets/art/weather/window_light.png` | 128×128 | 原创网格制图 / Pillow | 区域、道具占位尺寸与清单 §3；图集裁切、局部状态及像素材质。 | `85fe892b83e0a1181a9e7038b3c5d5647d77d70e29b573a2b2858f804da249ab` | P |

## Batch 3C · 2026-11-19

P、T 条件沿用本台账第 0 批定义；不授予第三方独立素材包许可。

| 文件 | 尺寸 | 工具 | 依据与处理 | SHA-256 | 展示／商用／再分发 |
|---|---|---|---|---|---|
| `game/assets/art/vfx/boss/crystals_one.png` | 1536×192 | 项目网格制图 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `bea3f97437e639d69cbb4ada87e6240f50ab284bc7d30df6ffe4af0f7bf85277` | P |
| `game/assets/art/vfx/boss/crystals_two.png` | 1536×192 | 项目网格制图 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `ff2f8330563441f8d8304b6eb60f1147832b46951f652ebb5fe47e03a80dc1df` | P |
| `game/assets/art/vfx/boss/echo.png` | 1536×192 | 项目已登记角色或敌人帧条轮廓 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `179a30f802be19b6d5dc32a44b30be47339bf91ede780f2f414ff3f8c1de8f28` | T |
| `game/assets/art/vfx/boss/exposed.png` | 1536×192 | 项目网格制图 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `789eb1f47c6b30ca712b714177ffcb779e3f93741dc9b0be88ef6d9cd3912480` | P |
| `game/assets/art/vfx/boss/manifest.json` | JSON | 项目网格制图 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `69ba8ba55be72ed3b3b775462c7dd1c7b67c09104fb29154fb309737ec8d3256` | P |
| `game/assets/art/vfx/boss/ripple.png` | 1536×192 | 项目网格制图 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `0c4c261f0a7913beb580a4b32d3b39120c6f1eff2c37b7728303f486aa358cd9` | P |
| `game/assets/art/vfx/boss/slam.png` | 1536×192 | 项目网格制图 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `22d21284ae97f9591ddad11d49d250f52022ebdd41391b21a1f6eaf5ab03c7a3` | P |
| `game/assets/art/vfx/boss/sweep.png` | 1536×192 | 项目网格制图 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `30198d907fbe59754288294935672c6c847c6d4f44ff9b294e6a61dbad1bfb5e` | P |
| `game/assets/art/vfx/defeat/enemy_dissolve.png` | 640×128 | 项目已登记角色或敌人帧条轮廓 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `8a05f8aab5ebe20d3a92e592e95f81ccfcae41a4c5ebf6c1c10319f83bd2c5a9` | T |
| `game/assets/art/vfx/defeat/fall_light.png` | 640×128 | 项目已登记角色或敌人帧条轮廓 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `6b281657b4da6dace8656b65104445349944e774ee10411637961343426af9f6` | T |
| `game/assets/art/vfx/defeat/hurt_flash.png` | 384×128 | 项目已登记角色或敌人帧条轮廓 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `d0179180771678a4ab2203d769d612e9af81243b927125c92e44adb23c8f037e` | T |
| `game/assets/art/vfx/defeat/manifest.json` | JSON | 项目网格制图 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `f61448613e779a6a8c18782ac01b02f3ef5abd6a4dc56b1bc56d54a026728370` | P |
| `game/assets/art/vfx/elements/fire_aura.png` | 1024×256 | 项目网格制图 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `6a563cd8e365f70a77ebd37a9e98504cb9874595b3a87903f08f03848f952773` | P |
| `game/assets/art/vfx/elements/frost_aura.png` | 1024×256 | 项目网格制图 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `846446a685097411407f36dca4a868e8fcc8cb157f43b15ed4d143425bd57cbd` | P |
| `game/assets/art/vfx/elements/lightning_aura.png` | 1024×256 | 项目网格制图 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `d4b79fbf7f2a01440c60376cf14766e64637302d123e0c3ebc95317f90563a96` | P |
| `game/assets/art/vfx/elements/manifest.json` | JSON | 项目网格制图 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `fe43c06a5bb7dc34901864fcfb7d7ca9769187d89580b8af560cc0452dacf7e2` | P |
| `game/assets/art/vfx/elements/melt.png` | 1536×256 | 项目网格制图 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `cab92f33302c9ed9b985542c86535308b0d8d14411817a5e2ea6efb0c7c1036d` | P |
| `game/assets/art/vfx/elements/overload.png` | 1536×256 | 项目网格制图 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `e7619bf60e9fa7b4cc8e32306a3ddd44a4e1bf647d33c06708e19fdf8ee9c3e6` | P |
| `game/assets/art/vfx/elements/shatter.png` | 1536×256 | 项目网格制图 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `62821ae7ede0d4773c656c5ae5890e4032cdea2dece763e631a4cb9787853a8a` | P |
| `game/assets/art/vfx/guard/block_hit.png` | 384×128 | 项目网格制图 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `d4c07dcf94d41699cdac05034fc91a662e1c2ec6800737b5b222dcbdcd507fcf` | P |
| `game/assets/art/vfx/guard/manifest.json` | JSON | 项目网格制图 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `6ebadaefa4f58145b5064eecab4c2442148194bcf9a6cc65f86c71f22ce60424` | P |
| `game/assets/art/vfx/guard/parry_flash.png` | 384×128 | 项目网格制图 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `dd267c9abbeb078ed58951bcb33a2d5ea080a81341f6c1a91b677f5d4c04a290` | P |
| `game/assets/art/vfx/hit_sparks/heavy.png` | 512×128 | 项目网格制图 / Pillow | 保持原不透明轮廓，逐帧按边缘距离、笔画明部和核心分色，加入三级衰减边光。 | `842231c002a8f666b5e9d0a63d8145c6bf445086343e1a2df543dbac41ad044c` | P |
| `game/assets/art/vfx/hit_sparks/manifest.json` | JSON | 项目网格制图 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `eac9768cf21e43a1b0506d69473bcc45647bdad25b37e1e032753ffb959da1fa` | P |
| `game/assets/art/vfx/hit_sparks/metal.png` | 512×128 | 项目网格制图 / Pillow | 保持原不透明轮廓，逐帧按边缘距离、笔画明部和核心分色，加入三级衰减边光。 | `00c6b41b9782f51d738049dc827ae2489b223536b9085a6365191778908a14b5` | P |
| `game/assets/art/vfx/hit_sparks/normal.png` | 512×128 | 项目网格制图 / Pillow | 保持原不透明轮廓，逐帧按边缘距离、笔画明部和核心分色，加入三级衰减边光。 | `c60e151c71a3a01b196ac0df407cab938caf68caeaa16f43a06f5f14236983fb` | P |
| `game/assets/art/vfx/hit_sparks/stone.png` | 512×128 | 项目网格制图 / Pillow | 保持原不透明轮廓，逐帧按边缘距离、笔画明部和核心分色，加入三级衰减边光。 | `ff68b8e65a1b69b6c28825463d3c3cd40e167e221438d318b1af9eb5367bea54` | P |
| `game/assets/art/vfx/interaction/anchor_active.png` | 640×128 | 项目网格制图 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `7349df43f579a77f1f6a960f04fcded514c1959cccb45283d510fe093af3641a` | P |
| `game/assets/art/vfx/interaction/checkpoint_active.png` | 640×128 | 项目网格制图 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `ea068ecb4386672fa713439f4d4637a5f99ff36a4842abae94d5fda6d15abae5` | P |
| `game/assets/art/vfx/interaction/chest_open.png` | 640×128 | 项目网格制图 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `5052ef663923c637809197c697226401fe601e24eeec0860ee00eea767f297f5` | P |
| `game/assets/art/vfx/interaction/manifest.json` | JSON | 项目网格制图 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `cd74fbcb84a3d37142154f93262fc9accdb6a7c7e3692af32d60a156bfb8fb69` | P |
| `game/assets/art/vfx/interaction/memory_resonance.png` | 768×128 | 项目网格制图 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `80dbee7c84d11d6c56dbbce88959e0d283c34ca576f390870464baa590c2b2e9` | P |
| `game/assets/art/vfx/interaction/pickup.png` | 640×128 | 项目网格制图 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `7924c8127b3d3c6ade89f4ff4e383178a0d87baccf4f843dc9b6a1a1e26d7727` | P |
| `game/assets/art/vfx/interaction/teleport.png` | 768×128 | 项目网格制图 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `3e7c2957f60c0050fb341872cb7a25f418a157da79c5052514be1b6b6580cba1` | P |
| `game/assets/art/vfx/movement/dodge_afterimage.png` | 512×128 | 项目已登记角色或敌人帧条轮廓 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `3e44d69aa81b0cc17fa48028f3f9407bb0aa9e22bc0e2417f41c772dd827587b` | T |
| `game/assets/art/vfx/movement/landing_dust.png` | 512×128 | 项目网格制图 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `7d1133ce40b0ba34707ee2bac0395a34d11f63d26e8af3faba08152594e0f98d` | P |
| `game/assets/art/vfx/movement/manifest.json` | JSON | 项目网格制图 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `beaff367fe260c8d4e1a2c3a9f2a11acde73e1cc4f822bd4b55caa663f5dc28f` | P |
| `game/assets/art/vfx/projectiles/basic_fly.png` | 512×128 | 项目网格制图 / Pillow | 保持原不透明轮廓，逐帧按边缘距离、笔画明部和核心分色，加入三级衰减边光。 | `3920c9aaa1c489abac2f944861a3c305809292e59030ce1c52ce060f1a62ebdf` | P |
| `game/assets/art/vfx/projectiles/basic_impact.png` | 640×128 | 项目网格制图 / Pillow | 保持原不透明轮廓，逐帧按边缘距离、笔画明部和核心分色，加入三级衰减边光。 | `de579de4b9c7cc2553d5b688b05db7aa729059e0649ce23e508023a794f37af5` | P |
| `game/assets/art/vfx/projectiles/charged_fly.png` | 512×128 | 项目网格制图 / Pillow | 保持原不透明轮廓，逐帧按边缘距离、笔画明部和核心分色，加入三级衰减边光。 | `02ccb0e29fac3c2355b18efe7cd9b60eed4602d0106cd0d8b3ca14f4bd6d22a0` | P |
| `game/assets/art/vfx/projectiles/charged_impact.png` | 640×128 | 项目网格制图 / Pillow | 保持原不透明轮廓，逐帧按边缘距离、笔画明部和核心分色，加入三级衰减边光。 | `d162b1d026da897c4dcd729b000bb494bcc4a9a5dbc89cd704da8bcbe51100d5` | P |
| `game/assets/art/vfx/projectiles/fire_charged_fly.png` | 512×128 | 项目网格制图 / Pillow | 保持原不透明轮廓，逐帧按边缘距离、笔画明部和核心分色，加入三级衰减边光。 | `899a6ccd977559fc795912a90766cd7ee8863699c632eb2421a00765538bae50` | P |
| `game/assets/art/vfx/projectiles/fire_charged_impact.png` | 640×128 | 项目网格制图 / Pillow | 保持原不透明轮廓，逐帧按边缘距离、笔画明部和核心分色，加入三级衰减边光。 | `4e553f49e74b02e6da7d82eb7049e2f41569dc30f831d365e0df090f6eb6adc3` | P |
| `game/assets/art/vfx/projectiles/fire_fly.png` | 512×128 | 项目网格制图 / Pillow | 保持原不透明轮廓，逐帧按边缘距离、笔画明部和核心分色，加入三级衰减边光。 | `e6de2ca4534aeac552b2d036ef9574662233e4a39cc8192ed27f059e2a324eb8` | P |
| `game/assets/art/vfx/projectiles/fire_impact.png` | 640×128 | 项目网格制图 / Pillow | 保持原不透明轮廓，逐帧按边缘距离、笔画明部和核心分色，加入三级衰减边光。 | `844b96eb802b894efb78aa6edc40b2f55ec820500cf1ba9ec9d87fe57fc807fa` | P |
| `game/assets/art/vfx/projectiles/lightning_fly.png` | 512×128 | 项目网格制图 / Pillow | 保持原不透明轮廓，逐帧按边缘距离、笔画明部和核心分色，加入三级衰减边光。 | `cf552c231ab4f16d4b5a8299cce2653edb36ba88cc7ce182f54c7a8b2d561524` | P |
| `game/assets/art/vfx/projectiles/lightning_impact.png` | 640×128 | 项目网格制图 / Pillow | 保持原不透明轮廓，逐帧按边缘距离、笔画明部和核心分色，加入三级衰减边光。 | `790f53687b34683d3d01a6468578747c0fec8cb35059be254ed9c0675dbd9bc8` | P |
| `game/assets/art/vfx/projectiles/manifest.json` | JSON | 项目网格制图 / Pillow | 清单 §4；原创像素轨迹、命中与消散时序。 | `1d4c0ada3e722a5466ff879552489d1acff5c02d5ff1ce05db9261fb02268c19` | P |

## Batch 3D · 2026-11-19

P、T 条件沿用本台账第 0 批定义；不授予第三方独立素材包许可。

| 文件 | 尺寸 | 工具 | 依据与处理 | SHA-256 | 展示／商用／再分发 |
|---|---|---|---|---|---|
| `art_source/cutscenes/batch3/cover.png` | 1672×941 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `c5538c4a7d70d63d30ecacd00c8ed56d207dfdfcaf1e67e6af10c551f04fe437` | T |
| `art_source/cutscenes/batch3/inventory.png` | 1254×1254 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `44d55e6fb913e71f4922f6345368518350ed013317c934897fb06d7440ea08da` | T |
| `art_source/cutscenes/batch3/skills.png` | 1774×887 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `5da0b113e81e2df6b564d50e05cd6f1068bf3e4c2753c9484cb2650e7d5932a6` | T |
| `art_source/cutscenes/batch3/story.png` | 1774×887 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `872ba847a5acc38264558fd451dd3593e365e6900e0c4f5cb773ffe3908f67a7` | T |
| `art_source/promo/cover_16x9.png` | 1920×1080 | OpenAI 内置图像生成 / Pillow | 原封面 + 璃安设定图：无疤、下肋藏蓝短披风、旧银水滴；统一构图裁切；image_gen exec-e4a979f6-348f-4afe-9335-37b3212d666e；限色及 2× 最近邻。 | `a58d85f414d49b9176b3f6d78201fe768fbb9ff1e2c1177efcc6e4d33f6ae596` | T |
| `art_source/promo/cover_1x1.png` | 1080×1080 | OpenAI 内置图像生成 / Pillow | 原封面 + 璃安设定图：无疤、下肋藏蓝短披风、旧银水滴；统一构图裁切；image_gen exec-e4a979f6-348f-4afe-9335-37b3212d666e；限色及 2× 最近邻。 | `f96b5fc0fe58af568bcd33500b4860f96ba31477638942813c5ef3b372ee8886` | T |
| `game/assets/art/cutscenes/C00.png` | 1920×1080 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `2f3ae5508905cdd0d1ea6f8e09869e56619bad38407a4936cd8cba6d51a51bc4` | T |
| `game/assets/art/cutscenes/C00_pendant.png` | 1920×1080 | OpenAI 内置图像生成 / Pillow | C00-06：手指与小旧银水滴同框，残刻不可读；image_gen exec-674995d0-a640-41dd-9b2b-b4408226ad43；限色及 2× 最近邻。 | `8281bdb092f87f0726c30f7576d232be4e97e6c8920700ec33689a74025ed6f2` | T |
| `game/assets/art/cutscenes/C26.png` | 1920×1080 | OpenAI 内置图像生成 / Pillow | C26：按 warden_echo/phase_2/idle 首帧重绘蓝装甲、双臂与齿轮晶核；image_gen exec-bb31a3ce-3c37-4079-9668-ffe63baf764e；限色及 2× 最近邻。 | `99707063a5ac1c90e8c3805a2449dbab8f5715863a558500144a94af1a98e228` | T |
| `game/assets/art/cutscenes/C32.png` | 1920×1080 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `299e6ca8c75a75722f2e6bd25c2e00b6e1bd5be72c66f71258df67776052415f` | T |
| `game/assets/art/cutscenes/E01.png` | 1920×1080 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `ef5bcb847156ab60d26de17ecd0e8f823c8ebf5f36c68442b45969e43291b961` | T |
| `game/assets/art/cutscenes/E02.png` | 1920×1080 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `d11dae7715a383686561758769c3f59fab13877a1f10d81117bdcf30a3983f97` | T |
| `game/assets/art/cutscenes/E03.png` | 1920×1080 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `d61ede15382271c75d981b1c129aeb3275fa8a6143d84f9346cbee2ea1554702` | T |
| `game/assets/art/cutscenes/manifest.json` | JSON | 项目网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `a601ef7f013d242d54dbefd5fd1ce3f72c84b61678c1df14a2894955c7f1a5d3` | P |
| `game/assets/art/ui/class_mage.png` | 480×640 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `ceccd2603bbb5bd1982a9a60231ed1a4b3a05398044e92600a0f97c5e4f81c0f` | T |
| `game/assets/art/ui/class_warrior.png` | 480×640 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `b1b40d5dfb4bdd11e0b4d99e82be154d8eb6ff84930c70f544e2be268f237c51` | T |
| `game/assets/art/ui/dialogue/choice_cursor.png` | 32×32 | 原创网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `d8b26ed6cfc502c0341920b836418fd71da001e9cb616b4d06ec628bdbf5353c` | P |
| `game/assets/art/ui/dialogue/continue_arrow.png` | 32×32 | 原创网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `55174a3fa813e658130d3b55764aa56a7e856707f44a69a6645ba2a3d4e2d07a` | P |
| `game/assets/art/ui/dialogue/panel.json` | JSON | 项目网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `3a59f79ba0d9aea6510fde948ac42162c8b43e754e5f7b0f7a33e04a982f2e01` | P |
| `game/assets/art/ui/dialogue/panel.png` | 424×112 | 原创网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `12621e384ceb7a0b99297fa9e27a5c97f1cd316ab263fc4578dbe51dafafdb39` | P |
| `game/assets/art/ui/dialogue/wait.json` | JSON | 项目网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `7e2399075c90622d2be913a63f0abae0408b9380de51e7ea490bf0e9c32105fa` | P |
| `game/assets/art/ui/dialogue/wait.png` | 256×32 | 原创网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `44422c14f3e0ae813f010a3c4a2595ef58f4ab57c0c6ecd8828949b4dd9bcd0e` | P |
| `game/assets/art/ui/hud/currency.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `c04aeb1949c1e0c8554bf820f345c122f0cf5a4b30d4f587c179be1c2b5c60e7` | T |
| `game/assets/art/ui/hud/health.json` | JSON | 项目网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `e88a79f5f2a2e3ee20f179caf5f9d9af5309aaaa0abe32c377e6e3356c87eebb` | P |
| `game/assets/art/ui/hud/health.png` | 224×32 | 原创网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `f87e9043e9402490f2bf8d934ef61ac6ce4041d8d8974cd7e404e5a8423a7539` | P |
| `game/assets/art/ui/hud/mana.json` | JSON | 项目网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `75e4273d8c3c428f94b55d93f39fd5bd5eae8cb426b3c67a7bae140c430a81ac` | P |
| `game/assets/art/ui/hud/mana.png` | 200×32 | 原创网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `709af3a84df9e04a3dca74be0616efd253d57b8ab125ed0808e4b31c6be0a617` | P |
| `game/assets/art/ui/hud/rage.json` | JSON | 项目网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `75e4273d8c3c428f94b55d93f39fd5bd5eae8cb426b3c67a7bae140c430a81ac` | P |
| `game/assets/art/ui/hud/rage.png` | 200×32 | 原创网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `b71a4779030a5677f89f4622deeda91aa4b6d4200d5b2d971eda161906420d65` | P |
| `game/assets/art/ui/hud/region_name.json` | JSON | 项目网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `ec2c2346d0d1e02cb5fa5ebf0d63e2f04d81f361361ac7255648dbdd0bca8cdd` | P |
| `game/assets/art/ui/hud/region_name.png` | 264×52 | 原创网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `321f1b8cdb6dbceeecf40703f390f27cb4f68741d737e82cb7e6bc896d005cd6` | P |
| `game/assets/art/ui/hud/skill_slot_1.json` | JSON | 项目网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `d1095c1b9420f3cdb08bd91a2ad568861fb9e2c71445dde2fa80ce43f9b357e5` | P |
| `game/assets/art/ui/hud/skill_slot_1.png` | 64×64 | 原创网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `8db63e39e1505cdf4660c90b02355db5498a9943ac55708106cf66505c422f6c` | P |
| `game/assets/art/ui/hud/skill_slot_2.json` | JSON | 项目网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `d1095c1b9420f3cdb08bd91a2ad568861fb9e2c71445dde2fa80ce43f9b357e5` | P |
| `game/assets/art/ui/hud/skill_slot_2.png` | 64×64 | 原创网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `2993c6d80dc30c88a3085fbdfc70d4a2f17377e602a0cbeda3e0f7612058771d` | P |
| `game/assets/art/ui/hud/skill_slot_3.json` | JSON | 项目网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `d1095c1b9420f3cdb08bd91a2ad568861fb9e2c71445dde2fa80ce43f9b357e5` | P |
| `game/assets/art/ui/hud/skill_slot_3.png` | 64×64 | 原创网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `c5cd14cd8d8cf9644f35cea8b0bb440a6a57c2c05d3678b0a872545cb2148296` | P |
| `game/assets/art/ui/hud/skill_slot_4.json` | JSON | 项目网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `d1095c1b9420f3cdb08bd91a2ad568861fb9e2c71445dde2fa80ce43f9b357e5` | P |
| `game/assets/art/ui/hud/skill_slot_4.png` | 64×64 | 原创网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `cda29c62dcb7e94819b3075660a7c710aaa39e6d5e5ee5710c74282b77933fe2` | P |
| `game/assets/art/ui/icons/items/currency.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `c04aeb1949c1e0c8554bf820f345c122f0cf5a4b30d4f587c179be1c2b5c60e7` | T |
| `game/assets/art/ui/icons/items/EQ_BOOK_DRIFTLEAF.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `b5781f6831477617398ac2c9be7214174388b0db1c2850a70f935024bbafc9b2` | T |
| `game/assets/art/ui/icons/items/EQ_BOOK_NOVICE.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `b3e040498777270cfd00c2ad2845421cea77701cdd4b293ad3d33a58f7dd92f8` | T |
| `game/assets/art/ui/icons/items/EQ_BOOTS_MOSS.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `74c998bb54b60f5220fc2673c6cf23e972e5179446c5d286d4896be311bc27eb` | T |
| `game/assets/art/ui/icons/items/EQ_CHARM_BELL.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `6099dcd747a225d3d029f008cb0beb6d91228969b06eadf21759f3eee9f82c9d` | T |
| `game/assets/art/ui/icons/items/EQ_COAT_TRAVEL.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `33f443f17f9b6daa15e77653cff3232fdde1ac190ac10e9241b16402da538e91` | T |
| `game/assets/art/ui/icons/items/EQ_HOOD_OILCLOTH.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `31035dcb76c9ac073f831f0522528459e3ccb7c915d7ff0346ee370b12035ad7` | T |
| `game/assets/art/ui/icons/items/EQ_SWORD_GUARD.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `5f1d812b834086466b1028b31507e867b7e980e6e16a4b1524580384c8aa95ac` | T |
| `game/assets/art/ui/icons/items/EQ_SWORD_RAINEDGE.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `790a3418d9ac698c71120b403e917c475720162dcc462047cfe697b74bdad836` | T |
| `game/assets/art/ui/icons/items/ITEM_LING_NOTE.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `267b5851979f64af2c6a0a831bc232486c9692f1d9ea92a0ce9683ebc4453da0` | T |
| `game/assets/art/ui/icons/items/ITEM_ORE_COMMON.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `5f9be6c30fed8dbbe77298eb1f111799c66108180bba997bf9a4260c64ac1250` | T |
| `game/assets/art/ui/icons/items/ITEM_REPAIR_KIT.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `f63470a57169c51e519b9a4730018e3ec669b8d37fb34af1ad9f34e331e2400d` | T |
| `game/assets/art/ui/icons/items/MAT_ECHO_SHARD.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `5764614b23e8d0b92b7a1625873c08aa1e06fee82261d9bef99dcef8b3c6e9cc` | T |
| `game/assets/art/ui/icons/items/MAT_FIBER.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `29f38b88c32ac4a2359dcf034d5f9d75683ca155c58413d1fb86ec8d9162e9b3` | T |
| `game/assets/art/ui/icons/items/MAT_FUSE.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `04591df946e84e93654c72dffca5168928340e261e587a486cbbdaf683902564` | T |
| `game/assets/art/ui/icons/items/MAT_GEAR.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `d7f6680f5cc669fba8690ee0a38cb96a00ae9b370c16faf6b26f14f262c6f854` | T |
| `game/assets/art/ui/icons/items/MAT_ORE_COMMON.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `5f9be6c30fed8dbbe77298eb1f111799c66108180bba997bf9a4260c64ac1250` | T |
| `game/assets/art/ui/icons/skills/M_A01.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `89cbd2ce6fb21d348595af2e63e24e52c66a030924331a8d4612912d88647203` | T |
| `game/assets/art/ui/icons/skills/M_A02.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `c24afbb34f89e19a2c634ec455e011e23a3841f12dab2bc919fe59a552e3d5c3` | T |
| `game/assets/art/ui/icons/skills/M_A03.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `b3798b0ea83ccb10ff09106d568f2ef8c96aa9065d44297d253e1e48f4595a62` | T |
| `game/assets/art/ui/icons/skills/M_A04.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `93b444e65d5e381e1a61e051458493062c02a001b4c723db7aa01295523bf586` | T |
| `game/assets/art/ui/icons/skills/M_A05.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `78ecebe4a0faa43bd17884732d79d1a0c6fe8fda8f3a358b10cc00695aed95ba` | T |
| `game/assets/art/ui/icons/skills/M_A06.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `ae5f4333b554ce55c9b7e82932d2e809bca5c131f946fa5675a447525145a2ff` | T |
| `game/assets/art/ui/icons/skills/M_P01.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `3d9385af97d7ef43baa603d8f6e8150302e309266d0ad1c04a80f27526317383` | T |
| `game/assets/art/ui/icons/skills/M_P02.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `bd94ff7f55ce5dd0e622be24741e413b5cb8cf2f95924adb3e03fa405dbc5935` | T |
| `game/assets/art/ui/icons/skills/M_U01.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `9e14b4601f2e573ba8c175d90956c6a39059ff1ccc302f69ab0a2e7772f513c0` | T |
| `game/assets/art/ui/icons/skills/W_A01.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `7b9613928d158ebc71d7046b24ede1834b68206887bd2d350478fcff3ba6e66f` | T |
| `game/assets/art/ui/icons/skills/W_A02.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `960158c4724945641223ff2e6f9df0df129ac304038d439088bba91bd1856438` | T |
| `game/assets/art/ui/icons/skills/W_A03.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `657d3cc61fbe9c37fc6d0bc37f944e031ee98fa1a801d515a6165930571f0c23` | T |
| `game/assets/art/ui/icons/skills/W_A04.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `025532b873962ba735ccf6277da179ebdd8908e0e8221c068d9eba63efc4a46e` | T |
| `game/assets/art/ui/icons/skills/W_A05.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `7f63a4d9713c8dd354c0c39b7e236bd1df212dfafdf34b09d74a979d4ca81edc` | T |
| `game/assets/art/ui/icons/skills/W_A06.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `5e1fc030d5871e79f6886fef3ce7b7373fa37c4afd5e2fdc43f25044d4fd25d5` | T |
| `game/assets/art/ui/icons/skills/W_P01.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `3a52dc035332ce01511a5b4fa4d23a2880eb7542fd74bdd2c05407646dc46d5f` | T |
| `game/assets/art/ui/icons/skills/W_P02.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `4be1405dfdc2d8eafddc18c09419722d6f7e7649733dadfb42ba12e3b75eddef` | T |
| `game/assets/art/ui/icons/skills/W_U01.png` | 64×64 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `82df79d3ec2e37ba71b91110d82c9f84c7a1a2a3719360ba0cd42b7b38084257` | T |
| `game/assets/art/ui/menus/inventory.json` | JSON | 项目网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `05a6863d751a402e6a210dbc08b242f5d0ad376b01fae7e97d7794980a79ae3d` | P |
| `game/assets/art/ui/menus/inventory.png` | 288×192 | 原创网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `ea50e32f39d3d71259bfcb6a89a57d67dcdd03d5aa6d683c766feef8269fd575` | P |
| `game/assets/art/ui/menus/journal.json` | JSON | 项目网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `05a6863d751a402e6a210dbc08b242f5d0ad376b01fae7e97d7794980a79ae3d` | P |
| `game/assets/art/ui/menus/journal.png` | 288×192 | 原创网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `61254e475ec4ad0d09ac5aaaa4c7499843442b14efc077603d4914e8a2dd8f60` | P |
| `game/assets/art/ui/menus/pause.json` | JSON | 项目网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `05a6863d751a402e6a210dbc08b242f5d0ad376b01fae7e97d7794980a79ae3d` | P |
| `game/assets/art/ui/menus/pause.png` | 288×192 | 原创网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `bc0710106e91d8ed3885d384750163f9d56d7103d4740e02a6361879e30668ce` | P |
| `game/assets/art/ui/menus/save_notice.json` | JSON | 项目网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `660d217cc9ebc8761da511df1abe9677a713c0b461ab642373d861d304232630` | P |
| `game/assets/art/ui/menus/save_notice.png` | 232×48 | 原创网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `499c0370b42b6fa70054d0df54528322f07e08c3cc0af6f4b8f2b64ff3f6c2b2` | P |
| `game/assets/art/ui/menus/settings.json` | JSON | 项目网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `05a6863d751a402e6a210dbc08b242f5d0ad376b01fae7e97d7794980a79ae3d` | P |
| `game/assets/art/ui/menus/settings.png` | 288×192 | 原创网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `92ad52ffb89614b843546430736a0bcefd6acacf67045b164f7cbe2598a7f687` | P |
| `game/assets/art/ui/menus/skill_station.json` | JSON | 项目网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `05a6863d751a402e6a210dbc08b242f5d0ad376b01fae7e97d7794980a79ae3d` | P |
| `game/assets/art/ui/menus/skill_station.png` | 288×192 | 原创网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `ce9971efb29b46ad8142d2c25a69dfa5814025659aa55c8471297b3b5b3adeb7` | P |
| `game/assets/art/ui/title_bg.png` | 1920×1080 | OpenAI 内置图像生成 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `89e722903605e2f2fe7511a1dbcbcc09ddf0e0bcb9564dd8628224cce76f896a` | T |
| `game/assets/art/ui/title_logo.png` | 192×152 | 原创网格制图 / Pillow | 清单 §5、技能和物品数据、剧本场景索引。 | `3514db93fe54d429a4d15660fa3459a461804493c8f49a705011d173ccad0271` | P |

## R21 地图框与 HUD · 2026-11-20

Codex / Pillow 原创网格制图，以本项目菜单、技能槽和物品为风格参考；JSON 沿用调查簿布局。均沿用本台账 P 类展示、修改、商用及再分发条件。

| 文件 | SHA-256 | 条件 |
|---|---|---|
| `game/assets/art/ui/menus/map.png` | `d51597c9bf600a046d0067cac79cca349fdd51b3fb2f9c8e6b4215e2eb6cc662` | P |
| `game/assets/art/ui/menus/map.json` | `05a6863d751a402e6a210dbc08b242f5d0ad376b01fae7e97d7794980a79ae3d` | P |
| `game/assets/art/ui/icons/hud/inventory.png` | `00da99a966c472a2b07d6ef209bb7876dcd5fd581dab8fa0dbc283dc0d49244b` | P |
| `game/assets/art/ui/icons/hud/journal.png` | `dc67b7e092d087891a8f46001e9a84c95c0ec14e3b76bbe8801560d6bd5f1e25` | P |
| `game/assets/art/ui/icons/hud/map.png` | `282c22cb50259f242d248a112299d4aef90a9e5d04ba6b766d551856cd94b8d9` | P |
| `game/assets/art/ui/icons/hud/pause.png` | `91c6b6548975a2f29c9c63655b1a388a603a491386f604de6bf632ebc00581fb` | P |

## R25 任务按钮图标 · 2026-11-22

Claude Code 用 Pillow 逐像素画在 32×32 网格上，最近邻放大到 64×64，没有参考图。调色和描边取自上面四个 HUD 图标。图案是一张纸，上面有装订条和三行：金色菱形表示正在跟踪，打勾的方框表示已完成，空方框表示未完成。生成脚本是 `tools/art/draw_quest_icon.py`，重新运行会得到相同字节。沿用本台账 P 类的展示、修改、商用和再分发条件。

| 文件 | SHA-256 | 条件 |
|---|---|---|
| `game/assets/art/ui/icons/hud/quests.png` | `fb8ba9dfadc392b623260539864406956f3b2d5ac9969ec22d5623e11d1d9758` | P |

## 魔搭创空间宣传封面 · 2026-11-20

`art_source/promo/modelscope_cover.png` 为创空间宣传插画。使用 OpenAI 内置图像生成，参考项目既有 `art_source/promo/cover_16x9.png`。生成文件 ID 为 `exec-f437a143-271d-4ce6-b6dc-1f21faffd1c5`，SHA-256 为 `2e6f9aeba783acba197c3713bc3cd44718ec4ca21fbb16e4e603a610477e6b11`。按上文 T 类条件登记。生成说明见 [ModelScope Cover Prompt](../../art_source/promo/ModelScope_Cover_Prompt.md)。
