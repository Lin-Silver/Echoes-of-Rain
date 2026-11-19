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
| ART-B0-01 | `game/assets/art/backgrounds/town_far.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [提示词 town_far](docs/Art_Delivery_Report_0.md#town_far) · 生成 ID `3861b0b4-22be-4b3c-843d-18a7488e9e41` | 最近邻调整至 1920×1080、限色、边带重绘、Alpha 二值化 | `290d35e938d9f5cbd3b0e01e7bfcf378e2bcb524783c67c9237ef61f8ea9d4bf` | T |
| ART-B0-02 | `game/assets/art/backgrounds/town_mid.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [提示词 town_mid](docs/Art_Delivery_Report_0.md#town_mid) · 生成 ID `0a3f09ad-e220-440a-af7d-c721a5a140fa` | 最近邻调整至 1920×1080、限色、边带重绘、Alpha 二值化、下移 80 像素并调暖窗灯 | `b733b140e8bcbafca418e5b559522be59ed47802b53f4eb1ea462bf4fee4f958` | T |
| ART-B0-03 | `game/assets/art/sprites/lian_warrior/attack_1.png` | Codex + Pillow 10.1.0 | Art Guide §1；制作清单 C1；动画规格 §1–1.1；首段连击和走速常量 | 重画从后脑至腰带的银灰发束及动作拖尾，保留原帧规格 | `d70e52e8c27aa6c3a243ab75046279731a331e37a86f7ba5b6596230fd34dd8b` | P |
| ART-B0-04 | `game/assets/art/sprites/lian_warrior/idle.png` | Codex + Pillow 10.1.0 | Art Guide §1；制作清单 C1；动画规格 §1–1.1；首段连击和走速常量 | 重画从后脑至腰带的银灰发束及动作拖尾，保留原帧规格 | `183c2fae4b01633e882b421e5872b2a7b8d7f49c4fd6682ca7c47cf426398d1e` | P |
| ART-B0-05 | `game/assets/art/sprites/lian_warrior/manifest.json` | Codex | Art Guide §1；制作清单 C1；动画规格 §1–1.1；首段连击和走速常量 | 记录世界帧尺寸、密度、帧数、时序与事件帧 | `de018d51394dd45edd5709e572c229a1bb0d92f7f4aa21598dd36094c6371c3e` | P |
| ART-B0-06 | `game/assets/art/sprites/lian_warrior/run.png` | Codex + Pillow 10.1.0 | Art Guide §1；制作清单 C1；动画规格 §1–1.1；首段连击和走速常量 | 重画从后脑至腰带的银灰发束及动作拖尾，保留原帧规格 | `9bc75a61b1180a6d31a8d3254e300f35c6b58d6c84eb704946f7193d7d81e727` | P |
| ART-B0-07 | `game/assets/art/sprites/rain_wolf/manifest.json` | Codex | 制作清单 E1；动画规格 §2；RainWolf.configure 与 Enemy._start_attack | 记录世界帧尺寸、密度、帧数、时序与事件帧 | `d888a50ce6151245a1196b110582b71c0e6a7094ced1527dba4198d2c2e45508` | P |
| ART-B0-08 | `game/assets/art/sprites/rain_wolf/pounce.png` | Codex + Pillow 10.1.0 | 制作清单 E1；动画规格 §2；RainWolf.configure 与 Enemy._start_attack | 逐帧绘制压低重心、露齿与起扑，分层和校准脚底 | `1e7d0cd45541ad1d535582e9d42a5986c1d3bff8eb2251fae8d1efcf5e766aba` | P |
| ART-B0-09 | `game/assets/art/sprites/rain_wolf/telegraph.png` | Codex + Pillow 10.1.0 | 制作清单 E1；动画规格 §2；RainWolf.configure 与 Enemy._start_attack | 重画下伏前胸、后躯、贴耳及绷直尾部，保留原帧规格 | `bf5c68b96aded66363273df50c1f23c02eae5e4df06c33cb2b4baa2ddadb5007` | P |
| ART-B0-10 | `game/assets/art/tiles/tiles_town.json` | Codex + Pillow 10.1.0 | 制作清单 §0、§3 S1；Art Guide §1；town.json | 逐格登记 22 个用途与 10 个留空格 | `32fd6d8aa170b85680b9d504edafc62a9a8b6ac140b336dfc0a2932b403ca08d` | P |
| ART-B0-11 | `game/assets/art/tiles/town.png` | Codex + Pillow 10.1.0 | 制作清单 §0、§3 S1；Art Guide §1；town.json | 按 64×64 网格绘制湿石、木板和嵌块 | `0ff6c444d006500ccbbe8bc5e0caaefe0aab71aeed8f09a0798151763a682fe3` | P |
| ART-B0-12 | `art_source/backgrounds/town_far.ora` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [提示词 town_far](docs/Art_Delivery_Report_0.md#town_far) · 生成 ID `3861b0b4-22be-4b3c-843d-18a7488e9e41` | 最近邻调整至 1920×1080、限色、边带重绘、Alpha 二值化、存为两层 OpenRaster | `443b98badd674afef37253c7315ff761646666c60e15cc9d22421368047ad299` | T |
| ART-B0-13 | `art_source/backgrounds/town_far_original.png` | OpenAI 内置 image_gen（模型版本未披露） | [提示词 town_far](docs/Art_Delivery_Report_0.md#town_far) · 生成 ID `3861b0b4-22be-4b3c-843d-18a7488e9e41` | 内置模式生成原图，原样保存 | `1ddad4c63194da71a09495598f269e8a34b667fbea5afc76bb31baa26d27d6c8` | T |
| ART-B0-14 | `art_source/backgrounds/town_mid.ora` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [提示词 town_mid](docs/Art_Delivery_Report_0.md#town_mid) · 生成 ID `0a3f09ad-e220-440a-af7d-c721a5a140fa` | 最近邻调整至 1920×1080、限色、边带重绘、Alpha 二值化、下移 80 像素并调暖窗灯、存为两层 OpenRaster | `e22113c80037442ffd3e6aaa3b48aad16e6934a080501519da84abaae19ecc77` | T |
| ART-B0-15 | `art_source/backgrounds/town_mid_original.png` | OpenAI 内置 image_gen（模型版本未披露） | [提示词 town_mid](docs/Art_Delivery_Report_0.md#town_mid) · 生成 ID `0a3f09ad-e220-440a-af7d-c721a5a140fa` | 内置模式生成原图，原样保存 | `e387881a475afdcbb447698037d02ebfdc298d4b0df34d7594853a1a998fc6aa` | T |
| ART-B0-16 | `art_source/concept/lian_turnaround.png` | OpenAI 内置 image_gen（模型版本未披露） | [提示词 lian_turnaround](docs/Art_Delivery_Report_0.md#lian_turnaround) · 生成 ID `ed55d8c4-5ac5-4cab-aee1-27a9ad8448ae` | 内置模式生成原图，原样保存 | `88a36280a7aa272c6f9ef5c762bac40a76d8f9c8e5cec0228c047b7868e00338` | T |
| ART-B0-17 | `art_source/concept/ling_a.png` | OpenAI 内置 image_gen（模型版本未披露） | [提示词 ling_a](docs/Art_Delivery_Report_0.md#ling_a) · 生成 ID `5e610cad-c676-4893-84d9-2a5fc6f0d9f0` | 内置模式生成原图，原样保存 | `e169132b5dc04e8de2943bfe393c5da82fa4d6c2283e9c7eec08e9ed3a6ef0df` | T |
| ART-B0-18 | `art_source/concept/ling_b.png` | OpenAI 内置 image_gen（模型版本未披露） | [提示词 ling_b](docs/Art_Delivery_Report_0.md#ling_b) · 生成 ID `cb579fe8-42d5-4300-b737-bcb9715722b5` | 内置模式生成原图，原样保存 | `2b161d01c1c62273fc6357f95a6c307cf23408e7d44840f6816eccefe8bb9b77` | T |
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
| ART-B1-001 | `game/assets/art/portraits/ache/neutral.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [ache 提示词](docs/Art_Delivery_Report_1.md#ache) · 生成 ID `8434e4f1-ee76-48ac-966c-731cad8399d4`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `bfda1ca62f699f841b8272fa1090a530a5b58e8dd8967f1d07070757577a0254` | T |
| ART-B1-002 | `game/assets/art/portraits/ache/relieved.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [ache 提示词](docs/Art_Delivery_Report_1.md#ache) · 生成 ID `8434e4f1-ee76-48ac-966c-731cad8399d4`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `950824eb197652e976f7ae22e41e146ad02d289cf949b55320e254c38dae0981` | T |
| ART-B1-003 | `game/assets/art/portraits/ache/worried.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [ache 提示词](docs/Art_Delivery_Report_1.md#ache) · 生成 ID `8434e4f1-ee76-48ac-966c-731cad8399d4`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `52e494bcf2d61da69a9332b3d6e64bfb9b40ea8b3f457e6c613fcda81c38d1f8` | T |
| ART-B1-004 | `game/assets/art/portraits/gu/apprehensive.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [gu 提示词](docs/Art_Delivery_Report_1.md#gu) · 生成 ID `53d40872-f239-4e0f-b336-ac186729cccf`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `af3caaf0c5ac7cf897a877d1639721e34ecd7a458bb4acd8802cd64323cf1077` | T |
| ART-B1-005 | `game/assets/art/portraits/gu/neutral.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [gu 提示词](docs/Art_Delivery_Report_1.md#gu) · 生成 ID `53d40872-f239-4e0f-b336-ac186729cccf`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `2267eab1a12ab13caac3e16e248a522e4269f3b18c2b1974e9f70ede302cae0a` | T |
| ART-B1-006 | `game/assets/art/portraits/gu/reassuring.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [gu 提示词](docs/Art_Delivery_Report_1.md#gu) · 生成 ID `53d40872-f239-4e0f-b336-ac186729cccf`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `554dadca4e69f0839a774373effc59ddc304aba67e33386d62988a7117fc6df7` | T |
| ART-B1-007 | `game/assets/art/portraits/li/approving.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [li 提示词](docs/Art_Delivery_Report_1.md#li) · 生成 ID `8cd6b5a2-a41d-4f95-86e4-ed63abdc568e`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `db1d6c84f2cac23c0419fca959e73679fcc82e858f9ae238bdb4833b220f504a` | T |
| ART-B1-008 | `game/assets/art/portraits/li/guarded.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [li 提示词](docs/Art_Delivery_Report_1.md#li) · 生成 ID `8cd6b5a2-a41d-4f95-86e4-ed63abdc568e`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `6db1796d4a54d301632cc3b245c29a85b854ff237215c2ff4e43136af7975658` | T |
| ART-B1-009 | `game/assets/art/portraits/li/neutral.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [li 提示词](docs/Art_Delivery_Report_1.md#li) · 生成 ID `8cd6b5a2-a41d-4f95-86e4-ed63abdc568e`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `536f9eb79382f4a195ce85b735b26fc7e2e82d42c543a5cf1cd7b9a306fc2cb4` | T |
| ART-B1-010 | `game/assets/art/portraits/lian/determined.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [lian 提示词](docs/Art_Delivery_Report_1.md#lian) · 生成 ID `855103a2-410a-4988-ad8a-a30972bfee62`；原始角色参考 `art_source/concept/lian_turnaround.png` | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `328496fc6ea8e1788f4db5233413603d33c9c453b90f7d99df35ac8048c6d212` | T |
| ART-B1-011 | `game/assets/art/portraits/lian/neutral.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [lian 提示词](docs/Art_Delivery_Report_1.md#lian) · 生成 ID `855103a2-410a-4988-ad8a-a30972bfee62`；原始角色参考 `art_source/concept/lian_turnaround.png` | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `d3754a4fb339bb8dce58b99ef8ab86df3cf40ff0ec10f9318278b88010e1c31b` | T |
| ART-B1-012 | `game/assets/art/portraits/lian/reassuring.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [lian 提示词](docs/Art_Delivery_Report_1.md#lian) · 生成 ID `855103a2-410a-4988-ad8a-a30972bfee62`；原始角色参考 `art_source/concept/lian_turnaround.png` | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `ce61328bb1d26cf16d6e8bd21f58ae24d361758f6639efb1dcb1d565b88c3435` | T |
| ART-B1-013 | `game/assets/art/portraits/ling/neutral.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [ling 提示词](docs/Art_Delivery_Report_1.md#ling) · 生成 ID `5e9bab69-f96b-4578-84fb-ec3e3b36ef65`；原始角色参考 `art_source/concept/ling_a.png` | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `051189f7425b6e1c9cf0ff08cfc69d4b4b7f85745a6fa8a52f2a0950dc4d0ba2` | T |
| ART-B1-014 | `game/assets/art/portraits/ling/relieved.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [ling 提示词](docs/Art_Delivery_Report_1.md#ling) · 生成 ID `5e9bab69-f96b-4578-84fb-ec3e3b36ef65`；原始角色参考 `art_source/concept/ling_a.png` | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `8468b88cf7b4318c30bebc65045719e981a9469a62104ce77a57c11d45135fde` | T |
| ART-B1-015 | `game/assets/art/portraits/ling/worried.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [ling 提示词](docs/Art_Delivery_Report_1.md#ling) · 生成 ID `5e9bab69-f96b-4578-84fb-ec3e3b36ef65`；原始角色参考 `art_source/concept/ling_a.png` | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `0f8a31fce1c0cfa4c2e12c8c8c56c4ece093c77313201c7300d7653e174c504e` | T |
| ART-B1-016 | `game/assets/art/portraits/qi/compassionate.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [qi 提示词](docs/Art_Delivery_Report_1.md#qi) · 生成 ID `5f5d3d79-bad5-4ad9-be7c-114c916e3949`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `d166f613b2a2504f7bdc454a1f15467c0cc0f78303b8de755215773199f774c2` | T |
| ART-B1-017 | `game/assets/art/portraits/qi/neutral.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [qi 提示词](docs/Art_Delivery_Report_1.md#qi) · 生成 ID `5f5d3d79-bad5-4ad9-be7c-114c916e3949`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `0d1cdeb42e65715165a595bca7b28f603aec03634dc592d9342dd275162e6aa5` | T |
| ART-B1-018 | `game/assets/art/portraits/qi/skeptical.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [qi 提示词](docs/Art_Delivery_Report_1.md#qi) · 生成 ID `5f5d3d79-bad5-4ad9-be7c-114c916e3949`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `5484f17b6c9da90692a8f99e0c0cd1558e032add978f10718e4bbf36f2d18244` | T |
| ART-B1-019 | `game/assets/art/portraits/yan/concerned.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [yan 提示词](docs/Art_Delivery_Report_1.md#yan) · 生成 ID `a73bb892-490e-4aab-aa7c-fb4d09e45f12`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `cb42b65a0057ad854aee96505464b5738ae234b9291b0675d7a2cec14b23e3ca` | T |
| ART-B1-020 | `game/assets/art/portraits/yan/neutral.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [yan 提示词](docs/Art_Delivery_Report_1.md#yan) · 生成 ID `a73bb892-490e-4aab-aa7c-fb4d09e45f12`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `f7ca3b5529eabf7760ed127709e51b71443c0cbab0ff25c6d3ae1bfc76d1b934` | T |
| ART-B1-021 | `game/assets/art/portraits/yan/reassuring.png` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [yan 提示词](docs/Art_Delivery_Report_1.md#yan) · 生成 ID `a73bb892-490e-4aab-aa7c-fb4d09e45f12`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256 | `60034e7bdbd8fdfbdd190b8f6c37f28b6ec8199301c950b67dd31ab1a30e9d50` | T |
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
| ART-B1-058 | `art_source/portraits/ache/expressions.ora` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [ache 提示词](docs/Art_Delivery_Report_1.md#ache) · 生成 ID `8434e4f1-ee76-48ac-966c-731cad8399d4`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256、三表情分层保留 | `09c25d53018df06fd09f80972db9563099a8378bfd3512f5413fa0436154b2e7` | T |
| ART-B1-059 | `art_source/portraits/ache/expressions_original.png` | OpenAI 内置 image_gen（模型版本未披露） | [ache 提示词](docs/Art_Delivery_Report_1.md#ache) · 生成 ID `8434e4f1-ee76-48ac-966c-731cad8399d4`；故事 §2 与美术指南 §1 的项目文字 | 原始表情图，原样保存 | `bf559b8da51ef6867061401b4cde3057b7586919163a90caf3b8add976957190` | T |
| ART-B1-060 | `art_source/portraits/gu/expressions.ora` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [gu 提示词](docs/Art_Delivery_Report_1.md#gu) · 生成 ID `53d40872-f239-4e0f-b336-ac186729cccf`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256、三表情分层保留 | `0dbc2ca6e35f90b2286d38e246f83a51496019536ca2f05d87c9540da6980b3f` | T |
| ART-B1-061 | `art_source/portraits/gu/expressions_original.png` | OpenAI 内置 image_gen（模型版本未披露） | [gu 提示词](docs/Art_Delivery_Report_1.md#gu) · 生成 ID `53d40872-f239-4e0f-b336-ac186729cccf`；故事 §2 与美术指南 §1 的项目文字 | 原始表情图，原样保存 | `bf848ce8823dc124d81cdfc82a6172019f39e3fa7eb44b6e74b3083e15f33b6c` | T |
| ART-B1-062 | `art_source/portraits/li/expressions.ora` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [li 提示词](docs/Art_Delivery_Report_1.md#li) · 生成 ID `8cd6b5a2-a41d-4f95-86e4-ed63abdc568e`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256、三表情分层保留 | `4e001134c81000ead2c197f2b4660939d50453682e785417d36d3f4fe17a8fb5` | T |
| ART-B1-063 | `art_source/portraits/li/expressions_original.png` | OpenAI 内置 image_gen（模型版本未披露） | [li 提示词](docs/Art_Delivery_Report_1.md#li) · 生成 ID `8cd6b5a2-a41d-4f95-86e4-ed63abdc568e`；故事 §2 与美术指南 §1 的项目文字 | 原始表情图，原样保存 | `154d9b8e3303a0da7ddc99290631fc26ffb1f46b000cfbeba8baecb8b1f69475` | T |
| ART-B1-064 | `art_source/portraits/lian/expressions.ora` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [lian 提示词](docs/Art_Delivery_Report_1.md#lian) · 生成 ID `855103a2-410a-4988-ad8a-a30972bfee62`；原始角色参考 `art_source/concept/lian_turnaround.png` | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256、三表情分层保留 | `bb7a21469546e5d4255a0c934ba63eac361ad7a6f98ebe991635b5bfe588b1b1` | T |
| ART-B1-065 | `art_source/portraits/lian/expressions_original.png` | OpenAI 内置 image_gen（模型版本未披露） | [lian 提示词](docs/Art_Delivery_Report_1.md#lian) · 生成 ID `855103a2-410a-4988-ad8a-a30972bfee62`；原始角色参考 `art_source/concept/lian_turnaround.png` | 原始表情图，原样保存 | `caf66e3617b21cfb94d962ff067a5d93bcbe230bdab6622473edb40f95ce2e76` | T |
| ART-B1-066 | `art_source/portraits/ling/expressions.ora` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [ling 提示词](docs/Art_Delivery_Report_1.md#ling) · 生成 ID `5e9bab69-f96b-4578-84fb-ec3e3b36ef65`；原始角色参考 `art_source/concept/ling_a.png` | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256、三表情分层保留 | `411c1bb71e971b9d35f05c191c28c35b8d87288ab76e5eefa162f474fe9466e9` | T |
| ART-B1-067 | `art_source/portraits/ling/expressions_original.png` | OpenAI 内置 image_gen（模型版本未披露） | [ling 提示词](docs/Art_Delivery_Report_1.md#ling) · 生成 ID `5e9bab69-f96b-4578-84fb-ec3e3b36ef65`；原始角色参考 `art_source/concept/ling_a.png` | 原始表情图，原样保存 | `63875d1c84f5753524f4bef33f3e48f60ace1fe5147375bfb92b05859371fdd5` | T |
| ART-B1-068 | `art_source/portraits/qi/expressions.ora` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [qi 提示词](docs/Art_Delivery_Report_1.md#qi) · 生成 ID `5f5d3d79-bad5-4ad9-be7c-114c916e3949`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256、三表情分层保留 | `ede2970bf260abd00902dee895a5ff75a5b614da8c8e6c25b6d57bd8cb172627` | T |
| ART-B1-069 | `art_source/portraits/qi/expressions_original.png` | OpenAI 内置 image_gen（模型版本未披露） | [qi 提示词](docs/Art_Delivery_Report_1.md#qi) · 生成 ID `5f5d3d79-bad5-4ad9-be7c-114c916e3949`；故事 §2 与美术指南 §1 的项目文字 | 原始表情图，原样保存 | `1b989b2d59365d4b140b679e4c7f6d5e213d7d84ec0f54f13048782b18db8e0a` | T |
| ART-B1-070 | `art_source/portraits/yan/expressions.ora` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [yan 提示词](docs/Art_Delivery_Report_1.md#yan) · 生成 ID `a73bb892-490e-4aab-aa7c-fb4d09e45f12`；故事 §2 与美术指南 §1 的项目文字 | 切分三表情、Alpha 二值化、统一面积与基线、限色、最近邻规范到 256×256、三表情分层保留 | `b0686a7bd3f6bc9db0a8ccad339ac798693e1709a2a245ab0e01fb9e1072393d` | T |
| ART-B1-071 | `art_source/portraits/yan/expressions_original.png` | OpenAI 内置 image_gen（模型版本未披露） | [yan 提示词](docs/Art_Delivery_Report_1.md#yan) · 生成 ID `a73bb892-490e-4aab-aa7c-fb4d09e45f12`；故事 §2 与美术指南 §1 的项目文字 | 原始表情图，原样保存 | `6ae51b8440d6185002add1f7f1d07b562af8e3b2213791da5389290dff76e3dd` | T |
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

## 发版门禁

- [ ] 最终构建素材与本台账逐项对应。
- [ ] 未核实授权的文件已经删除/替换/获得正式授权。
- [ ] 必需署名与 NOTICE 已纳入可发现的游戏说明或源码文档。
- [ ] 参赛规则、华硕许可适用范围与开源边界经官方答复核对。
- [ ] GPT 概念图、临时占位图和真实游戏截图严格区分。

**严禁**将「模型能生成」「公开平台上找得到」「他人游戏也用了」当作授权依据。
