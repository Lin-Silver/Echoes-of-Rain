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
| ART-B0-03 | `game/assets/art/sprites/lian_warrior/attack_1.png` | Codex + Pillow 10.1.0 | Art Guide §1；制作清单 C1；动画规格 §1–1.1；首段连击和走速常量 | 逐帧绘制像素、分层和校准脚底，校验眼睛、吊坠、披风与长发 | `ef5b2e5347a8e3e78c74623fdf74dc02e24cb8cf793646d080cff58718ce3849` | P |
| ART-B0-04 | `game/assets/art/sprites/lian_warrior/idle.png` | Codex + Pillow 10.1.0 | Art Guide §1；制作清单 C1；动画规格 §1–1.1；首段连击和走速常量 | 逐帧绘制像素、分层和校准脚底，校验眼睛、吊坠、披风与长发 | `fa57b5095784ccff72a56e0efd04e417ff63673b2da382a9c72736581343386d` | P |
| ART-B0-05 | `game/assets/art/sprites/lian_warrior/manifest.json` | Codex | Art Guide §1；制作清单 C1；动画规格 §1–1.1；首段连击和走速常量 | 记录世界帧尺寸、密度、帧数、时序与事件帧 | `47821958cd0b87aa905fb052ab98b58d2c042bdb67c2bb9f6704dde9428e2596` | P |
| ART-B0-06 | `game/assets/art/sprites/lian_warrior/run.png` | Codex + Pillow 10.1.0 | Art Guide §1；制作清单 C1；动画规格 §1–1.1；首段连击和走速常量 | 逐帧绘制像素、分层和校准脚底，校验眼睛、吊坠、披风与长发 | `9308cd9e3b7236568fd3360eb70e33a61fb4b361d5c0bf524193a56687426349` | P |
| ART-B0-07 | `game/assets/art/sprites/rain_wolf/manifest.json` | Codex | 制作清单 E1；动画规格 §2；RainWolf.configure 与 Enemy._start_attack | 记录世界帧尺寸、密度、帧数、时序与事件帧 | `d888a50ce6151245a1196b110582b71c0e6a7094ced1527dba4198d2c2e45508` | P |
| ART-B0-08 | `game/assets/art/sprites/rain_wolf/pounce.png` | Codex + Pillow 10.1.0 | 制作清单 E1；动画规格 §2；RainWolf.configure 与 Enemy._start_attack | 逐帧绘制压低重心、露齿与起扑，分层和校准脚底 | `1e7d0cd45541ad1d535582e9d42a5986c1d3bff8eb2251fae8d1efcf5e766aba` | P |
| ART-B0-09 | `game/assets/art/sprites/rain_wolf/telegraph.png` | Codex + Pillow 10.1.0 | 制作清单 E1；动画规格 §2；RainWolf.configure 与 Enemy._start_attack | 逐帧绘制压低重心、露齿与起扑，分层和校准脚底 | `8d8e77817c9e9e59be975eae74be7af63b64116230e78b4ebcdfff447f28117e` | P |
| ART-B0-10 | `game/assets/art/tiles/tiles_town.json` | Codex + Pillow 10.1.0 | 制作清单 §0、§3 S1；Art Guide §1；town.json | 逐格登记 22 个用途与 10 个留空格 | `32fd6d8aa170b85680b9d504edafc62a9a8b6ac140b336dfc0a2932b403ca08d` | P |
| ART-B0-11 | `game/assets/art/tiles/town.png` | Codex + Pillow 10.1.0 | 制作清单 §0、§3 S1；Art Guide §1；town.json | 按 64×64 网格绘制湿石、木板和嵌块 | `0ff6c444d006500ccbbe8bc5e0caaefe0aab71aeed8f09a0798151763a682fe3` | P |
| ART-B0-12 | `art_source/backgrounds/town_far.ora` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [提示词 town_far](docs/Art_Delivery_Report_0.md#town_far) · 生成 ID `3861b0b4-22be-4b3c-843d-18a7488e9e41` | 最近邻调整至 1920×1080、限色、边带重绘、Alpha 二值化、存为两层 OpenRaster | `443b98badd674afef37253c7315ff761646666c60e15cc9d22421368047ad299` | T |
| ART-B0-13 | `art_source/backgrounds/town_far_original.png` | OpenAI 内置 image_gen（模型版本未披露） | [提示词 town_far](docs/Art_Delivery_Report_0.md#town_far) · 生成 ID `3861b0b4-22be-4b3c-843d-18a7488e9e41` | 内置模式生成原图，原样保存 | `1ddad4c63194da71a09495598f269e8a34b667fbea5afc76bb31baa26d27d6c8` | T |
| ART-B0-14 | `art_source/backgrounds/town_mid.ora` | OpenAI 内置 image_gen（模型版本未披露） + Pillow 10.1.0 | [提示词 town_mid](docs/Art_Delivery_Report_0.md#town_mid) · 生成 ID `0a3f09ad-e220-440a-af7d-c721a5a140fa` | 最近邻调整至 1920×1080、限色、边带重绘、Alpha 二值化、下移 80 像素并调暖窗灯、存为两层 OpenRaster | `e22113c80037442ffd3e6aaa3b48aad16e6934a080501519da84abaae19ecc77` | T |
| ART-B0-15 | `art_source/backgrounds/town_mid_original.png` | OpenAI 内置 image_gen（模型版本未披露） | [提示词 town_mid](docs/Art_Delivery_Report_0.md#town_mid) · 生成 ID `0a3f09ad-e220-440a-af7d-c721a5a140fa` | 内置模式生成原图，原样保存 | `e387881a475afdcbb447698037d02ebfdc298d4b0df34d7594853a1a998fc6aa` | T |
| ART-B0-16 | `art_source/concept/lian_turnaround.png` | OpenAI 内置 image_gen（模型版本未披露） | [提示词 lian_turnaround](docs/Art_Delivery_Report_0.md#lian_turnaround) · 生成 ID `ed55d8c4-5ac5-4cab-aee1-27a9ad8448ae` | 内置模式生成原图，原样保存 | `88a36280a7aa272c6f9ef5c762bac40a76d8f9c8e5cec0228c047b7868e00338` | T |
| ART-B0-17 | `art_source/concept/ling_a.png` | OpenAI 内置 image_gen（模型版本未披露） | [提示词 ling_a](docs/Art_Delivery_Report_0.md#ling_a) · 生成 ID `5e610cad-c676-4893-84d9-2a5fc6f0d9f0` | 内置模式生成原图，原样保存 | `e169132b5dc04e8de2943bfe393c5da82fa4d6c2283e9c7eec08e9ed3a6ef0df` | T |
| ART-B0-18 | `art_source/concept/ling_b.png` | OpenAI 内置 image_gen（模型版本未披露） | [提示词 ling_b](docs/Art_Delivery_Report_0.md#ling_b) · 生成 ID `cb579fe8-42d5-4300-b737-bcb9715722b5` | 内置模式生成原图，原样保存 | `2b161d01c1c62273fc6357f95a6c307cf23408e7d44840f6816eccefe8bb9b77` | T |
| ART-B0-19 | `art_source/sprites/lian_warrior/attack_1.ora` | Codex + Pillow 10.1.0 | Art Guide §1；制作清单 C1；动画规格 §1–1.1；首段连击和走速常量 | 逐帧绘制像素、分层和校准脚底，校验眼睛、吊坠、披风与长发 | `590ed0084809f3492869586905c205e838d43694fa2a05a27bf03c1a6e234cd8` | P |
| ART-B0-20 | `art_source/sprites/lian_warrior/idle.ora` | Codex + Pillow 10.1.0 | Art Guide §1；制作清单 C1；动画规格 §1–1.1；首段连击和走速常量 | 逐帧绘制像素、分层和校准脚底，校验眼睛、吊坠、披风与长发 | `3a3d69d77c5ea52a0e4ae08623daf6952c54ab8351adb8c1fadd090cd761ae32` | P |
| ART-B0-21 | `art_source/sprites/lian_warrior/run.ora` | Codex + Pillow 10.1.0 | Art Guide §1；制作清单 C1；动画规格 §1–1.1；首段连击和走速常量 | 逐帧绘制像素、分层和校准脚底，校验眼睛、吊坠、披风与长发 | `ee1a98669ed5bfb988ee61a5ba3a4c94e54cad8c08924a3152b2429ad321036e` | P |
| ART-B0-22 | `art_source/sprites/rain_wolf/pounce.ora` | Codex + Pillow 10.1.0 | 制作清单 E1；动画规格 §2；RainWolf.configure 与 Enemy._start_attack | 逐帧绘制压低重心、露齿与起扑，分层和校准脚底 | `354114ea21df80cf1ade37b03d1cd6321e180e42baeeb4679f32d7ad941709e2` | P |
| ART-B0-23 | `art_source/sprites/rain_wolf/telegraph.ora` | Codex + Pillow 10.1.0 | 制作清单 E1；动画规格 §2；RainWolf.configure 与 Enemy._start_attack | 逐帧绘制压低重心、露齿与起扑，分层和校准脚底 | `8d6a6361a5b5ea324f0b57965daee9efc69496c25056bf6bef632b6de94f71a8` | P |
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

## 发版门禁

- [ ] 最终构建素材与本台账逐项对应。
- [ ] 未核实授权的文件已经删除/替换/获得正式授权。
- [ ] 必需署名与 NOTICE 已纳入可发现的游戏说明或源码文档。
- [ ] 参赛规则、华硕许可适用范围与开源边界经官方答复核对。
- [ ] GPT 概念图、临时占位图和真实游戏截图严格区分。

**严禁**将「模型能生成」「公开平台上找得到」「他人游戏也用了」当作授权依据。
