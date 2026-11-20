# 《雨界回声》第一章 · 第 0 批美术交付

2026-11-18 · 制作基线 `main@4e3e62a`

## 风格审阅

- [璃安设定板](../art_source/concept/lian_turnaround.png)含正、右侧、背视图，警惕、安抚和决意三种表情，旧银吊坠特写，以及持剑、持书的同一角色。
- **铃 A** 是棕色短发、肉桂色雨工装、赭色围裙和方形斜挎笔记包。剪影紧凑，值守钥匙挂在腰间。[铃 A 设定板](../art_source/concept/ling_a.png)
- **铃 B** 是低编发、鼠尾草色背心、砖红开衩围裙和腰间竖置笔记本。剪影偏直长，怀表体现值守工作。[铃 B 设定板](../art_source/concept/ling_b.png)
- 雨眠镇用冷青灰石板、雾中钟塔和低亮度琥珀暖窗。中景建筑下移 80 源像素，让钟塔能从屋脊后露出。远、中景分别交付 S2/S3 的审阅候选。静态试排见链接。[雨眠镇试排](../build/art-preview/town_visual_test_fit.png)

## 帧条和瓦片

| 素材 | 世界帧 | 源帧 | 帧数 @ fps | 事件 |
|---|---:|---:|---|---|
| 璃安 `idle` | 48×64 | 96×128 | 6 @ 6，循环 | 呼吸与披风微动 |
| 璃安 `run` | 48×64 | 96×128 | 8 @ 12，循环 | 左右脚交替，脚线固定 |
| 璃安 `attack_1` | 48×64 | 96×128 | 5 @ 24 | 第 3 帧 `hit`。帧 3 从 83.3 ms 开始，代码判定从 80 ms 开始 |
| 雨蚀狼 `telegraph` | 64×40 | 128×80 | 4 @ 9 | 第 4 帧 `telegraph_end`，保持至 0.45 s 预警结束 |
| 雨蚀狼 `pounce` | 64×40 | 128×80 | 4 @ 12 | 第 1 帧 `takeoff`、`hit`，主动判定持续至 0.35 s |

角色与狼逐帧按源像素坐标绘制，图层保留在同路径的 OpenRaster 源稿。雨蚀狼先压低前肩、张嘴露齿，再向右正面扑出。雨眠镇图集为 8 列 × 4 行，每格 64×64 源像素。清单列出 22 种用途，按清单次序零基逐行登记，余下 10 格透明保留，`use: null`。

## 验收记录

- **通过 · 资源检查。** 5 条帧条共 27 帧，逐帧检查尺寸、0/255 二值 Alpha、底行中线着地点及顶边和左右边裁切。璃安 19 帧均检查银灰发、深藏蓝披风、灰蓝瞳色及银坠色值，接触表并排核对外形。逐层还原的 8 份 OpenRaster 源稿与游戏 PNG 的 RGBA 像素完全一致。[独立检查日志](../build/art-preview/check_batch0.log)
- **通过 · 场景检查。** S2/S3 均为 1920×1080。首列和尾列的 RGBA 逐行相同，已目视两层的首尾拼接与叠层。远景不透明，中景屋顶上方是真 Alpha。已查看地面和木板的 3×3 样张。
- **通过 · 隔离导入。** Godot `4.7.2.stable.official.ed1daf0bf` 经 `sh tools/godot_isolated.sh --headless --path game --import` 导入 8 张 PNG，退出码 0。Godot 报告的用户目录与配置目录均位于 `build/art-preview/isolated`。[导入日志](../build/art-preview/godot_import.log)
- **失败 · 原 Godot 动画预览。** 经指定隔离入口执行以下命令。璃安 3 个和雨蚀狼 2 个 `SIZE_MISMATCH`，两次退出码均为 1。`anim_preview.gd` 直接用世界 `frame_size` 作为源纹理的切片尺寸，也没有输出接触表。原生截图切片错误，仅保留作诊断。Claude Code 接入时须在源像素网格用 `frame_size × density` 切片，以 `1 / density` 绘制精灵，判定框保持世界尺寸。[璃安日志](../build/art-preview/godot_preview_lian_warrior.log) · [雨蚀狼日志](../build/art-preview/godot_preview_rain_wolf.log)
- **通过 · 独立 2× 预览。** 已查看两套完整帧条与带框接触表。图中以 2 源像素表示 1 世界单位。绿为碰撞、蓝为受击、红为主动攻击、金为脚线。雨蚀狼的碰撞与受击框同为 40×26，完全重合。文件见下表。
- **未验证 · 真实战斗和视差。** 静态预览核对了尺寸、构图与锚点。运行速度下的脚步滑动、真实判定触发与视差滑动留待接入后实机检查。璃安帧画布从脚锚点向右最多 24 世界单位，首击判定框右缘为 +48，完整触及距离由后续的独立挥砍特效表现。
- **通过 · 保护目录核对。** 运行导入、预览前后的 `game/assets/placeholder` 与 `build/playtest-web` 文件路径及 SHA-256 清单一致。本机的 `build/playtest-profile` 在两次检查时均不存在。

```sh
EOR_ISOLATED_DIR=build/art-preview/isolated sh tools/godot_isolated.sh --path game res://tests/anim_preview.tscn -- --sprites=res://assets/art/sprites/lian_warrior "--out=D:/Echoes of Rain/build/art-preview/godot/lian_warrior"
EOR_ISOLATED_DIR=build/art-preview/isolated sh tools/godot_isolated.sh --path game res://tests/anim_preview.tscn -- --sprites=res://assets/art/sprites/rain_wolf "--out=D:/Echoes of Rain/build/art-preview/godot/rain_wolf"
```

## 文件、尺寸与哈希

SHA-256 按 Git 中的原始字节核对。JSON 使用 LF 行尾。

### 游戏资源

| 文件 | 源像素 | SHA-256 |
|---|---:|---|
| [`game/assets/art/backgrounds/town_far.png`](../game/assets/art/backgrounds/town_far.png) | 1920×1080 | `290d35e938d9f5cbd3b0e01e7bfcf378e2bcb524783c67c9237ef61f8ea9d4bf` |
| [`game/assets/art/backgrounds/town_mid.png`](../game/assets/art/backgrounds/town_mid.png) | 1920×1080 | `b733b140e8bcbafca418e5b559522be59ed47802b53f4eb1ea462bf4fee4f958` |
| [`game/assets/art/sprites/lian_warrior/attack_1.png`](../game/assets/art/sprites/lian_warrior/attack_1.png) | 480×128 | `ef5b2e5347a8e3e78c74623fdf74dc02e24cb8cf793646d080cff58718ce3849` |
| [`game/assets/art/sprites/lian_warrior/idle.png`](../game/assets/art/sprites/lian_warrior/idle.png) | 576×128 | `fa57b5095784ccff72a56e0efd04e417ff63673b2da382a9c72736581343386d` |
| [`game/assets/art/sprites/lian_warrior/manifest.json`](../game/assets/art/sprites/lian_warrior/manifest.json) | — | `47821958cd0b87aa905fb052ab98b58d2c042bdb67c2bb9f6704dde9428e2596` |
| [`game/assets/art/sprites/lian_warrior/run.png`](../game/assets/art/sprites/lian_warrior/run.png) | 768×128 | `9308cd9e3b7236568fd3360eb70e33a61fb4b361d5c0bf524193a56687426349` |
| [`game/assets/art/sprites/rain_wolf/manifest.json`](../game/assets/art/sprites/rain_wolf/manifest.json) | — | `d888a50ce6151245a1196b110582b71c0e6a7094ced1527dba4198d2c2e45508` |
| [`game/assets/art/sprites/rain_wolf/pounce.png`](../game/assets/art/sprites/rain_wolf/pounce.png) | 512×80 | `1e7d0cd45541ad1d535582e9d42a5986c1d3bff8eb2251fae8d1efcf5e766aba` |
| [`game/assets/art/sprites/rain_wolf/telegraph.png`](../game/assets/art/sprites/rain_wolf/telegraph.png) | 512×80 | `8d8e77817c9e9e59be975eae74be7af63b64116230e78b4ebcdfff447f28117e` |
| [`game/assets/art/tiles/tiles_town.json`](../game/assets/art/tiles/tiles_town.json) | — | `32fd6d8aa170b85680b9d504edafc62a9a8b6ac140b336dfc0a2932b403ca08d` |
| [`game/assets/art/tiles/town.png`](../game/assets/art/tiles/town.png) | 512×256 | `0ff6c444d006500ccbbe8bc5e0caaefe0aab71aeed8f09a0798151763a682fe3` |

### 设定图和可编辑源文件

`.ora` 含可单独修改的 PNG 图层与合成预览。场景原始生成文件也保存在源稿目录。角色概念板保留原尺寸和底色。

| 文件 | 源像素 | SHA-256 |
|---|---:|---|
| [`art_source/backgrounds/town_far.ora`](../art_source/backgrounds/town_far.ora) | 1920×1080 | `443b98badd674afef37253c7315ff761646666c60e15cc9d22421368047ad299` |
| [`art_source/backgrounds/town_far_original.png`](../art_source/backgrounds/town_far_original.png) | 1672×941 | `1ddad4c63194da71a09495598f269e8a34b667fbea5afc76bb31baa26d27d6c8` |
| [`art_source/backgrounds/town_mid.ora`](../art_source/backgrounds/town_mid.ora) | 1920×1080 | `e22113c80037442ffd3e6aaa3b48aad16e6934a080501519da84abaae19ecc77` |
| [`art_source/backgrounds/town_mid_original.png`](../art_source/backgrounds/town_mid_original.png) | 1672×941 | `e387881a475afdcbb447698037d02ebfdc298d4b0df34d7594853a1a998fc6aa` |
| [`art_source/concept/lian_turnaround.png`](../art_source/concept/lian_turnaround.png) | 1536×1024 | `88a36280a7aa272c6f9ef5c762bac40a76d8f9c8e5cec0228c047b7868e00338` |
| [`art_source/concept/ling_a.png`](../art_source/concept/ling_a.png) | 1536×1024 | `e169132b5dc04e8de2943bfe393c5da82fa4d6c2283e9c7eec08e9ed3a6ef0df` |
| [`art_source/concept/ling_b.png`](../art_source/concept/ling_b.png) | 1536×1024 | `2b161d01c1c62273fc6357f95a6c307cf23408e7d44840f6816eccefe8bb9b77` |
| [`art_source/sprites/lian_warrior/attack_1.ora`](../art_source/sprites/lian_warrior/attack_1.ora) | 480×128 | `590ed0084809f3492869586905c205e838d43694fa2a05a27bf03c1a6e234cd8` |
| [`art_source/sprites/lian_warrior/idle.ora`](../art_source/sprites/lian_warrior/idle.ora) | 576×128 | `3a3d69d77c5ea52a0e4ae08623daf6952c54ab8351adb8c1fadd090cd761ae32` |
| [`art_source/sprites/lian_warrior/run.ora`](../art_source/sprites/lian_warrior/run.ora) | 768×128 | `ee1a98669ed5bfb988ee61a5ba3a4c94e54cad8c08924a3152b2429ad321036e` |
| [`art_source/sprites/rain_wolf/pounce.ora`](../art_source/sprites/rain_wolf/pounce.ora) | 512×80 | `354114ea21df80cf1ade37b03d1cd6321e180e42baeeb4679f32d7ad941709e2` |
| [`art_source/sprites/rain_wolf/telegraph.ora`](../art_source/sprites/rain_wolf/telegraph.ora) | 512×80 | `8d6a6361a5b5ea324f0b57965daee9efc69496c25056bf6bef632b6de94f71a8` |
| [`art_source/tiles/town.ora`](../art_source/tiles/town.ora) | 512×256 | `6a13e6564f5974513feb6d4f260a239864d5e1b53f5d9853ec0d5d276d6c5cd2` |

### 本地验收图

`build/art-preview/` 由 Git 忽略，下列链接指向同机本地文件。攻击关键帧图分别取第 3 帧和第 1 帧，狼的预警图取第 4 帧。

| 文件 | 源像素 | SHA-256 |
|---|---:|---|
| [`build/art-preview/lian_warrior/contact_sheet.png`](../build/art-preview/lian_warrior/contact_sheet.png) | 1408×530 | `9a7c9e8ad76723f82d32c95c89fc3c00eba2ca1da18ffe2bb7d3c5c45ca579b7` |
| [`build/art-preview/lian_warrior/contact_sheet_boxes.png`](../build/art-preview/lian_warrior/contact_sheet_boxes.png) | 1408×530 | `e0ff11c5975d92e9061d8046b350d47cd760905bfe3f3ec7fd52c41a429acbdc` |
| [`build/art-preview/lian_warrior/idle_source_overlay.png`](../build/art-preview/lian_warrior/idle_source_overlay.png) | 528×492 | `b968de88bdac7897c9dfb14827fe6cb37884552b94d1c06f9d1fcbc23313ac89` |
| [`build/art-preview/lian_warrior/run_source_overlay.png`](../build/art-preview/lian_warrior/run_source_overlay.png) | 528×492 | `8f44c252776cebe7834c94ab19af6212cf64ded2bcbf4d5fea806b8916d610aa` |
| [`build/art-preview/lian_warrior/attack_1_source_overlay.png`](../build/art-preview/lian_warrior/attack_1_source_overlay.png) | 528×492 | `e990ed212858aa9407076816ef7f12f66d242a4de14bc9bc93b53b3a8e1b8ca5` |
| [`build/art-preview/rain_wolf/contact_sheet.png`](../build/art-preview/rain_wolf/contact_sheet.png) | 704×366 | `410cacd31a893b15780c93aa720a23d782e40924bd6a321141520c3d9238c15e` |
| [`build/art-preview/rain_wolf/contact_sheet_boxes.png`](../build/art-preview/rain_wolf/contact_sheet_boxes.png) | 704×366 | `57825b192e3c4bad35f203afe4f94325a00b9fd8b9fe37a08e89cee052be1fca` |
| [`build/art-preview/rain_wolf/telegraph_source_overlay.png`](../build/art-preview/rain_wolf/telegraph_source_overlay.png) | 528×492 | `30d1b44bd632c098f244d5d75619f289d14222e4f513bcf3e96225b21e11a21f` |
| [`build/art-preview/rain_wolf/pounce_source_overlay.png`](../build/art-preview/rain_wolf/pounce_source_overlay.png) | 528×492 | `e1743a04bb9a4832bb0febbbd5621e18228f1c81296c41d9a9720f8118ea7bac` |
| [`build/art-preview/town_far_wrap.png`](../build/art-preview/town_far_wrap.png) | 1920×540 | `25fcb54b4a87f5b0a4b7c69d4d939c593b4d57467d445fdbbe5b26fbe3e2e5a7` |
| [`build/art-preview/town_mid_wrap.png`](../build/art-preview/town_mid_wrap.png) | 1920×540 | `8986939643568cb5a1447436e4477bcc2d9e25f0a3bf6ed7f3eee001eb21bcdd` |
| [`build/art-preview/town_tiles_ground_3x3.png`](../build/art-preview/town_tiles_ground_3x3.png) | 576×576 | `5827366ce9baf7ef85d4bb7f285482b4c8933c1e75bdfad6cdc1aeac626f7b29` |
| [`build/art-preview/town_tiles_plank_3x3.png`](../build/art-preview/town_tiles_plank_3x3.png) | 576×576 | `c0ed898ce380f88cb9f9936acde1aa8cf08be3e247133e047b575b4a0fd1415f` |
| [`build/art-preview/town_layer_composite.png`](../build/art-preview/town_layer_composite.png) | 1920×1080 | `89e722903605e2f2fe7511a1dbcbcc09ddf0e0bcb9564dd8628224cce76f896a` |
| [`build/art-preview/town_visual_test_fit.png`](../build/art-preview/town_visual_test_fit.png) | 1920×1080 | `87c2076aa3488cf947934ead63d8e79af62f5181012ea4c1149da912ebce3c84` |

## 授权与出处

逐文件的工具、原始调用 ID、编辑、SHA-256 和发布条件见[授权登记](../Asset_License_Register.md)。设定板与两张场景底图使用内置 ImageGen。工具响应和 PNG 元数据未披露具体后端模型版本。用户确认可用工具名称、生成文件 ID 和条款登记。角色帧条和瓦片按像素网格绘制，再用 Pillow 10.1.0 出图。仅使用项目文字资料作为生图输入。

## 待确认

1. 铃选 **A 短发工装** 或 **B 低编发长围裙**。
2. 璃安剪影、雨眠镇冷雨暖窗以及雨蚀狼预警满足风格目标后，回复「通过，铃选 A」或「通过，铃选 B」。第 1 批及后续批次未做。

## 内置 ImageGen 原始提示词

### `lian_turnaround`

```text
Use case: stylized-concept. Asset type: character design board, 3:2 wide. Draw Lian, the young adult woman traveler of Echoes of Rain. Three large matching orthographic full-body views from the front, right side and back. She has straight/slightly broken silver-gray hair to her waist, smoky gray-blue eyes, an asymmetrical deep navy short shoulder cape reaching the lower ribs, pale charcoal traveling tunic, leather belt and boots, and one small aged silver drop pendant at her sternum. Below the turnaround, three separate expression head studies (contained watchfulness, gentle reassurance, and determined concentration), a close-up of the worn faceted pendant and cord, a practical straight sword with bronze-wrapped grip and a navy travel spellbook with silver corners, and two small matching holding poses (sword or book). Same costume and facial proportions in every view. Keep the board airy, neutral muted rain slate background, restrained warm side light, full silhouettes separated and readable. Original Echoes of Rain game art, no visual reference to any existing IP, game or artist. Deliberately clustered cinematic pixel drawing, limited palette, clean hard pixels, no smoothing, no typography, labels, watermark, UI, or ground shadow.
```

### `ling_a`

```text
Use case: stylized-concept. Asset type: candidate A, character design board 3:2 wide. Draw Ling, a serious, gentle, stubborn young adult woman bell tower watch apprentice; she refuses to let a missing friend be forgotten and carefully records dates in a little weathered notebook. Original design with a dark chestnut chin-length bob, warm brown eyes, cinnamon short waxed work jacket with rolled cuffs, muted ochre apron and rectangular cross-body notebook satchel, charcoal trousers and work boots. Small tower winding key on a belt loop. Compact boxy silhouette, active hands, grounded stance. Three matching full-body orthographic views front, right side, back; below, three portrait studies (calm, worried, quietly resolute), study of the well-used notebook being held and the winding key. Neutral muted rain slate backdrop, small warm accents. Original Echoes of Rain game art, no visual reference to any existing IP, game or artist. Deliberately clustered cinematic pixel drawing, limited palette, clean hard pixels, no smoothing, no typography, labels, watermark, UI, or ground shadow.
```

### `ling_b`

```text
Use case: stylized-concept. Asset type: candidate B, character design board 3:2 wide. Draw Ling, a serious, gentle, stubborn young adult woman bell tower watch apprentice; she keeps a notebook on her missing friend and works in a rainy old town. Original design: warm black hair in a single low braid, warm dark eyes, sage work vest over a parchment-gray roll-sleeve shirt, long muted brick-red split work apron, visible narrow belt with a small corded watch and vertical book holster. Worn ankle boots. Tall slim silhouette, slightly forward, practiced worker's stance. Three matching full-body orthographic views front, right side, back, plus three portrait studies (calm, worried, quietly resolute) and a detail of hands and notebook. Neutral muted rain slate backdrop, small warm accents. Original Echoes of Rain game art, no visual reference to any existing IP, game or artist. Deliberately clustered cinematic pixel drawing, limited palette, clean hard pixels, no smoothing, no typography, labels, watermark, UI, or ground shadow.
```

### `town_far`

```text
Use case: stylized-concept. Asset type: 16:9 horizontal looping far parallax background plate for a side-view original cinematic pixel-art game, Rain-Sleep Town. Full-bleed sky, heavy muted blue-gray rain clouds, fog layered against a low old town silhouette and a single distant hand-built stone bell tower with slate roof and a tiny warm slit window at x=52%, tower softened by distance. Camera horizontal side elevation, bottom third low slate silhouettes and mist, large atmospheric negative space, atmospheric depth through discrete pixel clusters. Far edges left and right have the same cool horizontal sky and fog bands, minimal detail in the outer fifth, tileable horizontally edge to edge. Sparse rain texture and very muted window hints. Keep no visible ground path or foreground objects. Original Echoes of Rain game art, no visual reference to any existing IP, game or artist. Deliberately clustered cinematic pixel drawing, limited palette, clean hard pixels, no smoothing, no typography, labels, watermark, UI, or ground shadow.
```

### `town_mid`

```text
Use case: stylized-concept. Asset type: 16:9 horizontal looping MID parallax asset, actively ask for genuinely transparent alpha. Side-elevation row of old rain-dark teal-gray slate and timber townhouses against transparent sky, no sky painted in. Roofline starts about 48% down image, some chimneys, warm amber windows only small portions of facade. Bottom of houses extends below the frame, no external paving or detached foreground objects. A continuous low dark stone terrace wall across whole bottom. Outer edges left and right use indistinguishable dark wall equal in height with no windows, horizontal wrap uninterrupted. Very sparse sloping roofs, deep blue slate, muted aged oak, low contrast in shadow, small warm window reflection stripes on stone. Hard pixel corners with limited palette. No checkerboard pattern in content. Original Echoes of Rain game art, no visual reference to any existing IP, game or artist. Deliberately clustered cinematic pixel drawing, limited palette, clean hard pixels, no smoothing, no typography, labels, watermark, UI, or ground shadow.
```
