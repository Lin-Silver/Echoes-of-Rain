# 《雨界回声》第一章 · 第 1 批美术交付

2026-11-19 · 制作基线 `main@de0a400`。素材已制作并通过下列资源检查。官方动画预览待工具修复。

## 资产

- 璃安·战士 18 条、75 帧，璃安·法师 16 条、62 帧。每帧为 48×64 世界单位、96×128 源像素。采用[第 0 批修订](Art_Delivery_Report_0_Revision.md)的银灰腰长发、灰蓝眼、深藏蓝披风与旧银坠。战士持同一把剑，法师持同一册书。
- 璃安、铃、祈、岩、黎、顾、阿澈，各一张中性和两张表情胸像，共 21 张 256×256 真 Alpha PNG。铃沿用 A。其余角色按照剧本职责选剪影与衣装。七组生图原件和三表情分层 OpenRaster 源文件均随交付保留。[胸像总览](../build/art-preview/batch1/portraits_contact.png)
- 战士三段挥砍弧光随本批交付。源帧 264×144，世界帧 132×72，`density: 2`、`blend: add`。脚底对齐点在每帧源像素坐标 `[132,144]`，与璃安的世界脚锚点重合。第一帧与攻击帧条同时启动，只有命中阶段有主弧，最后一帧为空。向左时绕同一脚锚点镜像。

| 弧光 | 命中帧 @ 24 fps | 判定框实测前缘 | 弧光实测最远亮像素 |
|---|---:|---:|---:|
| `attack_1` | 3 | +48 | +48 |
| `attack_2` | 3 | +52.8 | +53 |
| `attack_3` | 4 | +62.4 | +62.5 |

`Hitbox.setup` 将形状放在 `(28,-28)`，`PlayerCombat._warrior` 用全盒 X 缩放扩大后两段，中心和宽度随之改变。隔离 Godot 用项目的 Hitbox 节点测得实际形状外缘，弧光取最接近的半世界单位源网格。[Godot 判定框测量](../build/art-preview/batch1/reach.log)

## 接入约定

- `block` 2 帧接 `block_hold` 2 帧循环。`charge` 2 帧为蓄力起始，维持末帧至逻辑满蓄，再切 `charge_hold` 4 帧亮态循环。普通蓄力弹门槛 0.45 s，火弹及雷击技能门槛 0.5 s。
- 连击的命中帧按规格为 3、3、4。法师 `cast`、`cast_charged`、`skill_ring` 和 `skill_chain` 释放在第 2 帧，`skill_area` 第 3 帧。事件编号从 1 开始。攻击、释放、格挡、蓄力阈值以现有模拟状态为准。
- `skill_heavy` 的画面关键帧按规格取第 4 帧。该条由不同出手时长的技能重用，接入应在技能出手状态对齐到关键帧。`skill_multi` 的三个事件以 `hit`、`hit_2` 和 `hit_3` 保存，接入按实际三次出手推进。

## 验收状态

- **通过 · 资源级自检。** 两职业完整清单 34 条帧条共 137 帧，核对源帧尺寸、帧数、帧率、事件、真 Alpha、底行脚锚点、裁边、发束对比和角色固定色。核对游戏图与 OpenRaster 图层重合。逐张复核胸像，检查 21 张画布、透明边、同组基线。弧光验证三段的命中帧、发光尖端、未出手及收招空帧。[检查日志](../build/art-preview/batch1/check_assets.log)
- **通过 · Godot 隔离导入。** 55 张新增 PNG 由 Godot 4.7.2 导入，修订后的三条光效已复导入，退出码 0。用户目录和配置目录均位于 `build/art-preview/batch1/isolated`。隔离运行前后，受保护目录的文件路径和 SHA-256 清单一致。[首次导入](../build/art-preview/batch1/import.log) · [最终导入](../build/art-preview/batch1/import_final.log)
- **未验证 · 官方动画截图、接触表与游戏内接入。** 截止交付检查，`game/tests/anim_preview.gd` 仍用世界尺寸直接切源图，并设定 `spr.scale = Vector2.ONE`，当前跑出来的截图不会代表 2× 帧条。按约定等待 Claude Code 修复，修复后通过隔离入口运行原预览场景。两职业的官方图、脚步滑动及模拟事件同屏时序留待复核。

```sh
EOR_ISOLATED_DIR=build/art-preview/batch1/isolated sh tools/godot_isolated.sh --path game res://tests/anim_preview.tscn -- --sprites=res://assets/art/sprites/lian_warrior "--out=D:/Echoes of Rain/build/art-preview/batch1/godot/lian_warrior"
EOR_ISOLATED_DIR=build/art-preview/batch1/isolated sh tools/godot_isolated.sh --path game res://tests/anim_preview.tscn -- --sprites=res://assets/art/sprites/lian_mage "--out=D:/Echoes of Rain/build/art-preview/batch1/godot/lian_mage"
```

## 文件、尺寸及 SHA-256

JSON 哈希采用 Git 的 LF 字节。授权条件、生成文件 ID 及编辑详见[授权台账](../Asset_License_Register.md)。

### 游戏图和 manifest

| 文件 | 源像素 | SHA-256 |
|---|---:|---|
| [`game/assets/art/portraits/ache/neutral.png`](../game/assets/art/portraits/ache/neutral.png) | 256×256 | `bfda1ca62f699f841b8272fa1090a530a5b58e8dd8967f1d07070757577a0254` |
| [`game/assets/art/portraits/ache/relieved.png`](../game/assets/art/portraits/ache/relieved.png) | 256×256 | `950824eb197652e976f7ae22e41e146ad02d289cf949b55320e254c38dae0981` |
| [`game/assets/art/portraits/ache/worried.png`](../game/assets/art/portraits/ache/worried.png) | 256×256 | `52e494bcf2d61da69a9332b3d6e64bfb9b40ea8b3f457e6c613fcda81c38d1f8` |
| [`game/assets/art/portraits/gu/apprehensive.png`](../game/assets/art/portraits/gu/apprehensive.png) | 256×256 | `af3caaf0c5ac7cf897a877d1639721e34ecd7a458bb4acd8802cd64323cf1077` |
| [`game/assets/art/portraits/gu/neutral.png`](../game/assets/art/portraits/gu/neutral.png) | 256×256 | `2267eab1a12ab13caac3e16e248a522e4269f3b18c2b1974e9f70ede302cae0a` |
| [`game/assets/art/portraits/gu/reassuring.png`](../game/assets/art/portraits/gu/reassuring.png) | 256×256 | `554dadca4e69f0839a774373effc59ddc304aba67e33386d62988a7117fc6df7` |
| [`game/assets/art/portraits/li/approving.png`](../game/assets/art/portraits/li/approving.png) | 256×256 | `db1d6c84f2cac23c0419fca959e73679fcc82e858f9ae238bdb4833b220f504a` |
| [`game/assets/art/portraits/li/guarded.png`](../game/assets/art/portraits/li/guarded.png) | 256×256 | `6db1796d4a54d301632cc3b245c29a85b854ff237215c2ff4e43136af7975658` |
| [`game/assets/art/portraits/li/neutral.png`](../game/assets/art/portraits/li/neutral.png) | 256×256 | `536f9eb79382f4a195ce85b735b26fc7e2e82d42c543a5cf1cd7b9a306fc2cb4` |
| [`game/assets/art/portraits/lian/determined.png`](../game/assets/art/portraits/lian/determined.png) | 256×256 | `328496fc6ea8e1788f4db5233413603d33c9c453b90f7d99df35ac8048c6d212` |
| [`game/assets/art/portraits/lian/neutral.png`](../game/assets/art/portraits/lian/neutral.png) | 256×256 | `d3754a4fb339bb8dce58b99ef8ab86df3cf40ff0ec10f9318278b88010e1c31b` |
| [`game/assets/art/portraits/lian/reassuring.png`](../game/assets/art/portraits/lian/reassuring.png) | 256×256 | `ce61328bb1d26cf16d6e8bd21f58ae24d361758f6639efb1dcb1d565b88c3435` |
| [`game/assets/art/portraits/ling/neutral.png`](../game/assets/art/portraits/ling/neutral.png) | 256×256 | `051189f7425b6e1c9cf0ff08cfc69d4b4b7f85745a6fa8a52f2a0950dc4d0ba2` |
| [`game/assets/art/portraits/ling/relieved.png`](../game/assets/art/portraits/ling/relieved.png) | 256×256 | `8468b88cf7b4318c30bebc65045719e981a9469a62104ce77a57c11d45135fde` |
| [`game/assets/art/portraits/ling/worried.png`](../game/assets/art/portraits/ling/worried.png) | 256×256 | `0f8a31fce1c0cfa4c2e12c8c8c56c4ece093c77313201c7300d7653e174c504e` |
| [`game/assets/art/portraits/qi/compassionate.png`](../game/assets/art/portraits/qi/compassionate.png) | 256×256 | `d166f613b2a2504f7bdc454a1f15467c0cc0f78303b8de755215773199f774c2` |
| [`game/assets/art/portraits/qi/neutral.png`](../game/assets/art/portraits/qi/neutral.png) | 256×256 | `0d1cdeb42e65715165a595bca7b28f603aec03634dc592d9342dd275162e6aa5` |
| [`game/assets/art/portraits/qi/skeptical.png`](../game/assets/art/portraits/qi/skeptical.png) | 256×256 | `5484f17b6c9da90692a8f99e0c0cd1558e032add978f10718e4bbf36f2d18244` |
| [`game/assets/art/portraits/yan/concerned.png`](../game/assets/art/portraits/yan/concerned.png) | 256×256 | `cb42b65a0057ad854aee96505464b5738ae234b9291b0675d7a2cec14b23e3ca` |
| [`game/assets/art/portraits/yan/neutral.png`](../game/assets/art/portraits/yan/neutral.png) | 256×256 | `f7ca3b5529eabf7760ed127709e51b71443c0cbab0ff25c6d3ae1bfc76d1b934` |
| [`game/assets/art/portraits/yan/reassuring.png`](../game/assets/art/portraits/yan/reassuring.png) | 256×256 | `60034e7bdbd8fdfbdd190b8f6c37f28b6ec8199301c950b67dd31ab1a30e9d50` |
| [`game/assets/art/sprites/lian_mage/cast.png`](../game/assets/art/sprites/lian_mage/cast.png) | 384×128 | `4020f9adc574aa105a9e42c533c7c42266cbc9e5c2007c9875cf6e1eb2c2430a` |
| [`game/assets/art/sprites/lian_mage/cast_charged.png`](../game/assets/art/sprites/lian_mage/cast_charged.png) | 480×128 | `3b689b029a92a5056fdc1cd8694c0dbdeb3dcc27192be8c9f092a31154721246` |
| [`game/assets/art/sprites/lian_mage/charge.png`](../game/assets/art/sprites/lian_mage/charge.png) | 192×128 | `23d0a5618bf6495d5eb277b2bed5caf3643c88d7c94a43d64a7dc6bdbf9a1352` |
| [`game/assets/art/sprites/lian_mage/charge_hold.png`](../game/assets/art/sprites/lian_mage/charge_hold.png) | 384×128 | `043d16f2be28b2611d38b1ec72612b7bb0930f359dc486f455d506b7ecefada3` |
| [`game/assets/art/sprites/lian_mage/death.png`](../game/assets/art/sprites/lian_mage/death.png) | 576×128 | `625ddd0d3c83583d9e9b8d755d9d33e265b5d382cccff68c81738378ae09d443` |
| [`game/assets/art/sprites/lian_mage/dodge.png`](../game/assets/art/sprites/lian_mage/dodge.png) | 384×128 | `4087d436852182363e3ddefa297a7bf7783347701839852a108b4b452dc50d03` |
| [`game/assets/art/sprites/lian_mage/fall.png`](../game/assets/art/sprites/lian_mage/fall.png) | 192×128 | `1d8429a4d4fb4312385601064ac400ce7f798abab44a7a0b288307ab96e78ad3` |
| [`game/assets/art/sprites/lian_mage/hurt.png`](../game/assets/art/sprites/lian_mage/hurt.png) | 192×128 | `cb2fe000ed6329f3ae4803b65bb1cfca10154d9033ea8eb48ab6dc7d3cd24edb` |
| [`game/assets/art/sprites/lian_mage/idle.png`](../game/assets/art/sprites/lian_mage/idle.png) | 576×128 | `e4b4b904981ed82a8db5498b816ba3bbb1779f003127385750012c1e5119abaa` |
| [`game/assets/art/sprites/lian_mage/interact.png`](../game/assets/art/sprites/lian_mage/interact.png) | 192×128 | `98ccafda8833be60263d4a1d879ae0c2c8344ac71589c0a344adaf16da5cba34` |
| [`game/assets/art/sprites/lian_mage/jump.png`](../game/assets/art/sprites/lian_mage/jump.png) | 192×128 | `f044e8384675f36c875621cfa3dd6ffb36f1979c8955841a43bee4b99b0ff39e` |
| [`game/assets/art/sprites/lian_mage/land.png`](../game/assets/art/sprites/lian_mage/land.png) | 192×128 | `b1917a17b96f68acead3348a912a76c4210adf34bd5aad511a6a170059d520ac` |
| [`game/assets/art/sprites/lian_mage/manifest.json`](../game/assets/art/sprites/lian_mage/manifest.json) | — | `336a373cd9edc46aa25a8039748a09fc75de98ff73964c387e26c8ec0d7178c0` |
| [`game/assets/art/sprites/lian_mage/run.png`](../game/assets/art/sprites/lian_mage/run.png) | 768×128 | `bc21b1d7f75d8f2b1b45aceaf0d0a334acd7820a8e6498c6cac83808f5b24615` |
| [`game/assets/art/sprites/lian_mage/skill_area.png`](../game/assets/art/sprites/lian_mage/skill_area.png) | 480×128 | `0aa7014ef0e5c2e6875933ae1a7da252ea03f08ae1df5c2efe8feed75d9398e8` |
| [`game/assets/art/sprites/lian_mage/skill_chain.png`](../game/assets/art/sprites/lian_mage/skill_chain.png) | 384×128 | `e3ec91cb09868f38ddca587cf860d3e1bd33c20684d8ba29904036fcc49b1858` |
| [`game/assets/art/sprites/lian_mage/skill_ring.png`](../game/assets/art/sprites/lian_mage/skill_ring.png) | 384×128 | `e7f08a97c7fe5c8cd0349f7370fdf10051385d7802f41de8d673017c7fe38b7e` |
| [`game/assets/art/sprites/lian_warrior/attack_1.png`](../game/assets/art/sprites/lian_warrior/attack_1.png) | 480×128 | `d70e52e8c27aa6c3a243ab75046279731a331e37a86f7ba5b6596230fd34dd8b` |
| [`game/assets/art/sprites/lian_warrior/attack_2.png`](../game/assets/art/sprites/lian_warrior/attack_2.png) | 480×128 | `39c4a52705623ecf49d16ed021e810bad01f100d40863c57370441ac7cfd8e53` |
| [`game/assets/art/sprites/lian_warrior/attack_3.png`](../game/assets/art/sprites/lian_warrior/attack_3.png) | 672×128 | `c4760cb35c05028768bdb0ad86af3beca92387e403a7908b445976e418435b8e` |
| [`game/assets/art/sprites/lian_warrior/block.png`](../game/assets/art/sprites/lian_warrior/block.png) | 192×128 | `13b295e52f9fd07e6c71dba50078b760a782e6dbe17943e98d40c60fafc98f87` |
| [`game/assets/art/sprites/lian_warrior/block_hold.png`](../game/assets/art/sprites/lian_warrior/block_hold.png) | 192×128 | `ad49d947c2a7c5070f2e361838b424e6e38ac1490f4288afca9edf64cb4b0edf` |
| [`game/assets/art/sprites/lian_warrior/death.png`](../game/assets/art/sprites/lian_warrior/death.png) | 576×128 | `09791cc1cec4a16c3045e32097e73b1d3d76e58246403b5eb03ba8a8b5bdeb45` |
| [`game/assets/art/sprites/lian_warrior/dodge.png`](../game/assets/art/sprites/lian_warrior/dodge.png) | 384×128 | `a824fbc141957aa2d0046cfd9f5297bc9a9a8ca40434eba724bc061fca19f64e` |
| [`game/assets/art/sprites/lian_warrior/fall.png`](../game/assets/art/sprites/lian_warrior/fall.png) | 192×128 | `cac4ced250b9a4053a3a5186d00c40feab3041e4711c9c1b606945439079b957` |
| [`game/assets/art/sprites/lian_warrior/hurt.png`](../game/assets/art/sprites/lian_warrior/hurt.png) | 192×128 | `a3b680f98cd46af2c3578adeabca0462bcf3f318d776f10c811807223b44ba25` |
| [`game/assets/art/sprites/lian_warrior/idle.png`](../game/assets/art/sprites/lian_warrior/idle.png) | 576×128 | `183c2fae4b01633e882b421e5872b2a7b8d7f49c4fd6682ca7c47cf426398d1e` |
| [`game/assets/art/sprites/lian_warrior/interact.png`](../game/assets/art/sprites/lian_warrior/interact.png) | 192×128 | `ce6467cb74820cd1f031d6885449453deb95b69b90997d9a8da5ed0f6ef45a4a` |
| [`game/assets/art/sprites/lian_warrior/jump.png`](../game/assets/art/sprites/lian_warrior/jump.png) | 192×128 | `37b9551f29fdf5792ba24aed97d00e29c7c0223061ee5f3dbd6f3298a25f1961` |
| [`game/assets/art/sprites/lian_warrior/land.png`](../game/assets/art/sprites/lian_warrior/land.png) | 192×128 | `618bf5456957b3ef627b7e14d0eac821b5f47a081525c5d0e9e3949eb9668f89` |
| [`game/assets/art/sprites/lian_warrior/manifest.json`](../game/assets/art/sprites/lian_warrior/manifest.json) | — | `de018d51394dd45edd5709e572c229a1bb0d92f7f4aa21598dd36094c6371c3e` |
| [`game/assets/art/sprites/lian_warrior/run.png`](../game/assets/art/sprites/lian_warrior/run.png) | 768×128 | `9bc75a61b1180a6d31a8d3254e300f35c6b58d6c84eb704946f7193d7d81e727` |
| [`game/assets/art/sprites/lian_warrior/skill_dash.png`](../game/assets/art/sprites/lian_warrior/skill_dash.png) | 384×128 | `db8342dd7300193ccce5442820cb5f57b5103040ae0b49a3d31ea15d13e4298f` |
| [`game/assets/art/sprites/lian_warrior/skill_heavy.png`](../game/assets/art/sprites/lian_warrior/skill_heavy.png) | 576×128 | `829352f0d3a286de5cc0136b9214aa0e248a1bc6a39833006c8b31f3c3650564` |
| [`game/assets/art/sprites/lian_warrior/skill_multi.png`](../game/assets/art/sprites/lian_warrior/skill_multi.png) | 576×128 | `89f3283ec64fef85d3856584169ed1f378cc5afc2b08fb6334ddd5400fcc5164` |
| [`game/assets/art/sprites/lian_warrior/skill_spin.png`](../game/assets/art/sprites/lian_warrior/skill_spin.png) | 384×128 | `573ec5f96d21ba6d3b9dc6d7cd47a0b9762223bf0ecafbe52eeb249da5583e9c` |
| [`game/assets/art/vfx/warrior_slashes/attack_1.png`](../game/assets/art/vfx/warrior_slashes/attack_1.png) | 1320×144 | `b8f821542474679e0526c9912983bef481b747aadca5c8e775b81974946a1a6d` |
| [`game/assets/art/vfx/warrior_slashes/attack_2.png`](../game/assets/art/vfx/warrior_slashes/attack_2.png) | 1320×144 | `38196b6ccb1062213627f065e3beb0919f55caaf7c40a037a9cde29dcffb51da` |
| [`game/assets/art/vfx/warrior_slashes/attack_3.png`](../game/assets/art/vfx/warrior_slashes/attack_3.png) | 1848×144 | `4b4c1d3a499e22de74284ed3758efbdeaf8ef9c235c93196e55ec530bc39794b` |
| [`game/assets/art/vfx/warrior_slashes/manifest.json`](../game/assets/art/vfx/warrior_slashes/manifest.json) | — | `24eb540ca87233c73e54facec2d99782b9423a851f5dd433833192a495fd8f09` |

### 可编辑源稿及原图

| 文件 | 源像素 | SHA-256 |
|---|---:|---|
| [`art_source/portraits/ache/expressions.ora`](../art_source/portraits/ache/expressions.ora) | 768×256 | `09c25d53018df06fd09f80972db9563099a8378bfd3512f5413fa0436154b2e7` |
| [`art_source/portraits/ache/expressions_original.png`](../art_source/portraits/ache/expressions_original.png) | 2172×724 | `bf559b8da51ef6867061401b4cde3057b7586919163a90caf3b8add976957190` |
| [`art_source/portraits/gu/expressions.ora`](../art_source/portraits/gu/expressions.ora) | 768×256 | `0dbc2ca6e35f90b2286d38e246f83a51496019536ca2f05d87c9540da6980b3f` |
| [`art_source/portraits/gu/expressions_original.png`](../art_source/portraits/gu/expressions_original.png) | 1774×887 | `bf848ce8823dc124d81cdfc82a6172019f39e3fa7eb44b6e74b3083e15f33b6c` |
| [`art_source/portraits/li/expressions.ora`](../art_source/portraits/li/expressions.ora) | 768×256 | `4e001134c81000ead2c197f2b4660939d50453682e785417d36d3f4fe17a8fb5` |
| [`art_source/portraits/li/expressions_original.png`](../art_source/portraits/li/expressions_original.png) | 1774×887 | `154d9b8e3303a0da7ddc99290631fc26ffb1f46b000cfbeba8baecb8b1f69475` |
| [`art_source/portraits/lian/expressions.ora`](../art_source/portraits/lian/expressions.ora) | 768×256 | `bb7a21469546e5d4255a0c934ba63eac361ad7a6f98ebe991635b5bfe588b1b1` |
| [`art_source/portraits/lian/expressions_original.png`](../art_source/portraits/lian/expressions_original.png) | 1774×887 | `caf66e3617b21cfb94d962ff067a5d93bcbe230bdab6622473edb40f95ce2e76` |
| [`art_source/portraits/ling/expressions.ora`](../art_source/portraits/ling/expressions.ora) | 768×256 | `411c1bb71e971b9d35f05c191c28c35b8d87288ab76e5eefa162f474fe9466e9` |
| [`art_source/portraits/ling/expressions_original.png`](../art_source/portraits/ling/expressions_original.png) | 1774×887 | `63875d1c84f5753524f4bef33f3e48f60ace1fe5147375bfb92b05859371fdd5` |
| [`art_source/portraits/qi/expressions.ora`](../art_source/portraits/qi/expressions.ora) | 768×256 | `ede2970bf260abd00902dee895a5ff75a5b614da8c8e6c25b6d57bd8cb172627` |
| [`art_source/portraits/qi/expressions_original.png`](../art_source/portraits/qi/expressions_original.png) | 1774×887 | `1b989b2d59365d4b140b679e4c7f6d5e213d7d84ec0f54f13048782b18db8e0a` |
| [`art_source/portraits/yan/expressions.ora`](../art_source/portraits/yan/expressions.ora) | 768×256 | `b0686a7bd3f6bc9db0a8ccad339ac798693e1709a2a245ab0e01fb9e1072393d` |
| [`art_source/portraits/yan/expressions_original.png`](../art_source/portraits/yan/expressions_original.png) | 2172×724 | `6ae51b8440d6185002add1f7f1d07b562af8e3b2213791da5389290dff76e3dd` |
| [`art_source/sprites/lian_mage/cast.ora`](../art_source/sprites/lian_mage/cast.ora) | 384×128 | `44cfa8e3ee64c2cfa4fe2eabe49387aff56892195e0228bbb17ad818f2274ccf` |
| [`art_source/sprites/lian_mage/cast_charged.ora`](../art_source/sprites/lian_mage/cast_charged.ora) | 480×128 | `79af4162519e810f73d419d0b552403d89a280d2087d1194d048ee194ffb7308` |
| [`art_source/sprites/lian_mage/charge.ora`](../art_source/sprites/lian_mage/charge.ora) | 192×128 | `8c42e1d80a7e582170ddd24ecdeacb35e95cdd9485f4a7c47e7b54eb70cc776d` |
| [`art_source/sprites/lian_mage/charge_hold.ora`](../art_source/sprites/lian_mage/charge_hold.ora) | 384×128 | `20340346f6c61923becb493dc750a231032b601aace71ea421d1dffca80ab21f` |
| [`art_source/sprites/lian_mage/death.ora`](../art_source/sprites/lian_mage/death.ora) | 576×128 | `ab9fbaf26ac581b7cdcb4ef09168b4abd8ed2174dd1fb8dccbeae02e9f485f13` |
| [`art_source/sprites/lian_mage/dodge.ora`](../art_source/sprites/lian_mage/dodge.ora) | 384×128 | `7de16229ba4c96de54cda567e89d2c4c650d1b26e8b95c49b44bab1b955e7c7f` |
| [`art_source/sprites/lian_mage/fall.ora`](../art_source/sprites/lian_mage/fall.ora) | 192×128 | `4a9bf72ef64ab9d6f45bad8f49e868e33b845c1117d6d5b52f4ba3d728dd8516` |
| [`art_source/sprites/lian_mage/hurt.ora`](../art_source/sprites/lian_mage/hurt.ora) | 192×128 | `a5fad550516970daf48a98ceab821da59e869951abe94d126957363900153c42` |
| [`art_source/sprites/lian_mage/idle.ora`](../art_source/sprites/lian_mage/idle.ora) | 576×128 | `c8521c9b728d6f0eb32681a1e0182702c46442d6a5e27a92ccb935325bf39d30` |
| [`art_source/sprites/lian_mage/interact.ora`](../art_source/sprites/lian_mage/interact.ora) | 192×128 | `35fe186db99ed67f4ac81a907413a03b731b8befb9709fe6cdac699d94f137cb` |
| [`art_source/sprites/lian_mage/jump.ora`](../art_source/sprites/lian_mage/jump.ora) | 192×128 | `1cc9780d36e1a8991546f64bdfea6a8a784a9ea7e16d5e271d1a2a6bd7793ab0` |
| [`art_source/sprites/lian_mage/land.ora`](../art_source/sprites/lian_mage/land.ora) | 192×128 | `7e7b9efce0daf7db0c3fbffcba4f643ad539004c8fc61f739ccc64288663e0f5` |
| [`art_source/sprites/lian_mage/run.ora`](../art_source/sprites/lian_mage/run.ora) | 768×128 | `9c7d8649204e3de8e3f303d1888ac0200839d7b5bd6a550e3611d0fadaa1a60d` |
| [`art_source/sprites/lian_mage/skill_area.ora`](../art_source/sprites/lian_mage/skill_area.ora) | 480×128 | `bbbd87e9d68c5032327bf17246f8113460d6d4d44651f392f1c28c2ff94377cc` |
| [`art_source/sprites/lian_mage/skill_chain.ora`](../art_source/sprites/lian_mage/skill_chain.ora) | 384×128 | `f2689a1141d1f24321e5bec61bc544e68724a93db734e47b84083217c4205c92` |
| [`art_source/sprites/lian_mage/skill_ring.ora`](../art_source/sprites/lian_mage/skill_ring.ora) | 384×128 | `5dbd0b70f010d3d1f9cc1bac06a15ab90df316720f171ce047e2322036508719` |
| [`art_source/sprites/lian_warrior/attack_1.ora`](../art_source/sprites/lian_warrior/attack_1.ora) | 480×128 | `7ff92177838ddaae14c7c1804f63e9b0c7a1439a7139bba677a5cc05e43c10b2` |
| [`art_source/sprites/lian_warrior/attack_2.ora`](../art_source/sprites/lian_warrior/attack_2.ora) | 480×128 | `3f71e510a82c0740159c96d07b85dea174b7fca867de38356609aa19ae5e603a` |
| [`art_source/sprites/lian_warrior/attack_3.ora`](../art_source/sprites/lian_warrior/attack_3.ora) | 672×128 | `4e4f5673d14285711157be93c7e14bd15e6f52d449805eec19c0294f6e03f235` |
| [`art_source/sprites/lian_warrior/block.ora`](../art_source/sprites/lian_warrior/block.ora) | 192×128 | `7caa173b29c3906bcd4845920805cfda54c88b7feb60f87cdddf23f4bc8de11e` |
| [`art_source/sprites/lian_warrior/block_hold.ora`](../art_source/sprites/lian_warrior/block_hold.ora) | 192×128 | `10db91f90af5eaa3f207f185b85a9a3c1de1db384e3c2e7ec4e22cdf4a1d2604` |
| [`art_source/sprites/lian_warrior/death.ora`](../art_source/sprites/lian_warrior/death.ora) | 576×128 | `19af9f9ca503182b1ae290073f5b42523fffb5ed90cbad64ca785c825d787f13` |
| [`art_source/sprites/lian_warrior/dodge.ora`](../art_source/sprites/lian_warrior/dodge.ora) | 384×128 | `e010f234dca039a74ce881628682efcd8dc913f7944e9e4420dcd24db1868798` |
| [`art_source/sprites/lian_warrior/fall.ora`](../art_source/sprites/lian_warrior/fall.ora) | 192×128 | `bef9e1a084a3a1adaa23427784e021d742dcf47f10e32c2c03b86f49e9788c7a` |
| [`art_source/sprites/lian_warrior/hurt.ora`](../art_source/sprites/lian_warrior/hurt.ora) | 192×128 | `81fa68df3a099a2bdc198a26bb3b8ea45e80250f819253502859f290337c88de` |
| [`art_source/sprites/lian_warrior/idle.ora`](../art_source/sprites/lian_warrior/idle.ora) | 576×128 | `e8cf7d514e6aca0fa91e41acb91d9959207c4f9db08ca9f9e3a47c83705ede35` |
| [`art_source/sprites/lian_warrior/interact.ora`](../art_source/sprites/lian_warrior/interact.ora) | 192×128 | `d2c54f3802a16c753b33ed6fdaa0275e2ee6d1550e120cfc7ab8ca4860a41ae2` |
| [`art_source/sprites/lian_warrior/jump.ora`](../art_source/sprites/lian_warrior/jump.ora) | 192×128 | `af33d82d0f8ac729b19638506f8bf4a9247c399a6aa6890694d70b43a59fd1bd` |
| [`art_source/sprites/lian_warrior/land.ora`](../art_source/sprites/lian_warrior/land.ora) | 192×128 | `29922e19634834aeee855507c24aad5b2e9efb52db6642c6999c2f24ddc2a728` |
| [`art_source/sprites/lian_warrior/run.ora`](../art_source/sprites/lian_warrior/run.ora) | 768×128 | `f9bd1a42bf8bde50e0b23fa2b2963ff09c12db7a45968bf4f9565342effc4145` |
| [`art_source/sprites/lian_warrior/skill_dash.ora`](../art_source/sprites/lian_warrior/skill_dash.ora) | 384×128 | `934917837df590df0f32ab3ce875df7ef6308fffee433e6155b58f2e5df049d1` |
| [`art_source/sprites/lian_warrior/skill_heavy.ora`](../art_source/sprites/lian_warrior/skill_heavy.ora) | 576×128 | `c2ea934cfc6d461b9269e6d7146b833895494fdd94a20e45f51651297f836b35` |
| [`art_source/sprites/lian_warrior/skill_multi.ora`](../art_source/sprites/lian_warrior/skill_multi.ora) | 576×128 | `1b6bcf35991631e7601d9d4a7849db10b4960eb9f8f1af5f7e8ddbac975d00f0` |
| [`art_source/sprites/lian_warrior/skill_spin.ora`](../art_source/sprites/lian_warrior/skill_spin.ora) | 384×128 | `c8a0e4403d1daf4b7efcff3c0765e69b82326b0aae8f5b54eb8cb19c1c6e4309` |
| [`art_source/vfx/warrior_slashes/attack_1.ora`](../art_source/vfx/warrior_slashes/attack_1.ora) | 1320×144 | `392885caa659bd226edfaf143848214eee3d70f902ac3659e8ea97b588439f10` |
| [`art_source/vfx/warrior_slashes/attack_2.ora`](../art_source/vfx/warrior_slashes/attack_2.ora) | 1320×144 | `3b3011694e690e890b094251ac61d8b82f06281496e01e11c20e4988623c8b4f` |
| [`art_source/vfx/warrior_slashes/attack_3.ora`](../art_source/vfx/warrior_slashes/attack_3.ora) | 1848×144 | `7645f80f96387cd2407632cb4c3cdc198159a5d2d4206f6bd424ad3bb370b5e5` |

### 本地胸像审阅图

| 文件 | 源像素 | SHA-256 |
|---|---:|---|
| [`build/art-preview/batch1/portraits_contact.png`](../build/art-preview/batch1/portraits_contact.png) | 786×1960 | `df8ef0575888dda115ddf3af7c569eae11fc8a08fe6a9690a5b55e89f0b7155f` |

## 内置 ImageGen 原始提示词

### lian

```text
Use case: stylized-concept. Asset type: production game dialogue bust expression sheet for original Echoes of Rain. Make a 3-column horizontal strip with exactly three equally spaced separate chest-up bust cutouts of the exact same person. The same right-facing three-quarter angle, head size, collar, chest and hand-free pose, same light direction, no overlapping, leave a medium empty gutter between the three cutouts and a safe margin all around. The bottom of each bust is intentionally cut in a clean shallow angled cut very near the bottom of the image. Busts each centered on x=1/6, 1/2, 5/6. Absolutely transparent genuine alpha sky around the silhouettes, no colored backdrop or grounds, no drop shadow or halo. High-detail original cinematic pixel art, visible carefully clustered hard pixels, compact sculpted light and limited palette, muted cold rain colors with restrained amber rim light. Target placement into 256x256 game dialogue portraits. No text, watermark, frame, graphic decorations, existing IP, named artist style, weapons or hands. Keep at least 8 percent transparent horizontal spacing between each silhouette. Facial expression differences should be distinct but subtle and grounded. Reference only for original character identity and visual style. Traveler Lian, young adult female protagonist. Copy her exact waist-long silver gray hair with angled parted bangs, cool grey-blue eyes, deep navy short cloak with modest silver fastener, gray practical tunic, small visibly worn faceted silver drop pendant on sternum. Silver locks drape past both shoulders toward the bottom of the bust. From left to right neutral wary, gentle reassuring half smile, eyebrows drawn in quiet determination.
```

### ling

```text
Use case: stylized-concept. Asset type: production game dialogue bust expression sheet for original Echoes of Rain. Make a 3-column horizontal strip with exactly three equally spaced separate chest-up bust cutouts of the exact same person. The same right-facing three-quarter angle, head size, collar, chest and hand-free pose, same light direction, no overlapping, leave a medium empty gutter between the three cutouts and a safe margin all around. The bottom of each bust is intentionally cut in a clean shallow angled cut very near the bottom of the image. Busts each centered on x=1/6, 1/2, 5/6. Absolutely transparent genuine alpha sky around the silhouettes, no colored backdrop or grounds, no drop shadow or halo. High-detail original cinematic pixel art, visible carefully clustered hard pixels, compact sculpted light and limited palette, muted cold rain colors with restrained amber rim light. Target placement into 256x256 game dialogue portraits. No text, watermark, frame, graphic decorations, existing IP, named artist style, weapons or hands. Keep at least 8 percent transparent horizontal spacing between each silhouette. Facial expression differences should be distinct but subtle and grounded. Reference only for original character identity and visual style. Ling as approved in the reference, a gentle and stubborn young adult bell tower watch apprentice with chestnut chin-length bob, warm brown eyes, boxy cinnamon waxed work jacket and rolled cuffs, muted ochre apron with rectangular satchel strap across chest, tiny brass watch winding key fastened to jacket strap. From left to right neutral attentive, worried, a small relieved smile. Preserve short bob throughout.
```

### qi

```text
Use case: stylized-concept. Asset type: production game dialogue bust expression sheet for original Echoes of Rain. Make a 3-column horizontal strip with exactly three equally spaced separate chest-up bust cutouts of the exact same person. The same right-facing three-quarter angle, head size, collar, chest and hand-free pose, same light direction, no overlapping, leave a medium empty gutter between the three cutouts and a safe margin all around. The bottom of each bust is intentionally cut in a clean shallow angled cut very near the bottom of the image. Busts each centered on x=1/6, 1/2, 5/6. Absolutely transparent genuine alpha sky around the silhouettes, no colored backdrop or grounds, no drop shadow or halo. High-detail original cinematic pixel art, visible carefully clustered hard pixels, compact sculpted light and limited palette, muted cold rain colors with restrained amber rim light. Target placement into 256x256 game dialogue portraits. No text, watermark, frame, graphic decorations, existing IP, named artist style, weapons or hands. Keep at least 8 percent transparent horizontal spacing between each silhouette. Facial expression differences should be distinct but subtle and grounded. Qi, a composed and exacting middle-aged woman library archivist with a straight rectangular silhouette, narrow face, short dark hair brushed back to a low neat knot, small oval steel spectacles, a tall ash-gray folded collar and plum wool archivist's waistcoat, small capped pen clipped at the chest. From left to right neutral attentive, precise skepticism with one lifted eyebrow, quiet compassion with a softened mouth.
```

### yan

```text
Use case: stylized-concept. Asset type: production game dialogue bust expression sheet for original Echoes of Rain. Make a 3-column horizontal strip with exactly three equally spaced separate chest-up bust cutouts of the exact same person. The same right-facing three-quarter angle, head size, collar, chest and hand-free pose, same light direction, no overlapping, leave a medium empty gutter between the three cutouts and a safe margin all around. The bottom of each bust is intentionally cut in a clean shallow angled cut very near the bottom of the image. Busts each centered on x=1/6, 1/2, 5/6. Absolutely transparent genuine alpha sky around the silhouettes, no colored backdrop or grounds, no drop shadow or halo. High-detail original cinematic pixel art, visible carefully clustered hard pixels, compact sculpted light and limited palette, muted cold rain colors with restrained amber rim light. Target placement into 256x256 game dialogue portraits. No text, watermark, frame, graphic decorations, existing IP, named artist style, weapons or hands. Keep at least 8 percent transparent horizontal spacing between each silhouette. Facial expression differences should be distinct but subtle and grounded. Yan, a stocky middle-aged male smith with swept-back charcoal hair at his temples, thick dark graying eyebrows, blunt broad face, short grizzled stubble, burnt brown heavy blacksmith apron over an indigo rolled-sleeve linen shirt, visible oversize brass apron rivets. Warm working hands type of face, practical and broad shouldered. From left to right neutral direct, concerned frown with brows knit, quiet reassuring smile.
```

### li

```text
Use case: stylized-concept. Asset type: production game dialogue bust expression sheet for original Echoes of Rain. Make a 3-column horizontal strip with exactly three equally spaced separate chest-up bust cutouts of the exact same person. The same right-facing three-quarter angle, head size, collar, chest and hand-free pose, same light direction, no overlapping, leave a medium empty gutter between the three cutouts and a safe margin all around. The bottom of each bust is intentionally cut in a clean shallow angled cut very near the bottom of the image. Busts each centered on x=1/6, 1/2, 5/6. Absolutely transparent genuine alpha sky around the silhouettes, no colored backdrop or grounds, no drop shadow or halo. High-detail original cinematic pixel art, visible carefully clustered hard pixels, compact sculpted light and limited palette, muted cold rain colors with restrained amber rim light. Target placement into 256x256 game dialogue portraits. No text, watermark, frame, graphic decorations, existing IP, named artist style, weapons or hands. Keep at least 8 percent transparent horizontal spacing between each silhouette. Facial expression differences should be distinct but subtle and grounded. Li, a lean adult woman forest ranger with a weathered angular face, dark moss eyes, dark undercut hair cropped close at the temples with a small brushed forward asymmetric top, high waxed moss-green storm collar and olive ranger mantle angled across one shoulder, strap and worn cord loop. Sharp triangular silhouette. From left to right neutral observant, narrowed and guarded, subdued approval.
```

### gu

```text
Use case: stylized-concept. Asset type: production game dialogue bust expression sheet for original Echoes of Rain. Make a 3-column horizontal strip with exactly three equally spaced separate chest-up bust cutouts of the exact same person. The same right-facing three-quarter angle, head size, collar, chest and hand-free pose, same light direction, no overlapping, leave a medium empty gutter between the three cutouts and a safe margin all around. The bottom of each bust is intentionally cut in a clean shallow angled cut very near the bottom of the image. Busts each centered on x=1/6, 1/2, 5/6. Absolutely transparent genuine alpha sky around the silhouettes, no colored backdrop or grounds, no drop shadow or halo. High-detail original cinematic pixel art, visible carefully clustered hard pixels, compact sculpted light and limited palette, muted cold rain colors with restrained amber rim light. Target placement into 256x256 game dialogue portraits. No text, watermark, frame, graphic decorations, existing IP, named artist style, weapons or hands. Keep at least 8 percent transparent horizontal spacing between each silhouette. Facial expression differences should be distinct but subtle and grounded. Gu, elderly retired bellmaker, small sharp silver-white beard and mustache, heavy lids and bushy salt-white brows, swept-back thin gray hair, rounded shoulders, weathered sage long shawl over old slate and coarse tobacco vest, discreet brass clock key hanging off one strap. Tired kind face, warm brown eyes. From left to right neutral composed, gaze lowered apprehension, edges of a hard-won and gentle smile.
```

### ache

```text
Use case: stylized-concept. Asset type: production game dialogue bust expression sheet for original Echoes of Rain. Make a 3-column horizontal strip with exactly three equally spaced separate chest-up bust cutouts of the exact same person. The same right-facing three-quarter angle, head size, collar, chest and hand-free pose, same light direction, no overlapping, leave a medium empty gutter between the three cutouts and a safe margin all around. The bottom of each bust is intentionally cut in a clean shallow angled cut very near the bottom of the image. Busts each centered on x=1/6, 1/2, 5/6. Absolutely transparent genuine alpha sky around the silhouettes, no colored backdrop or grounds, no drop shadow or halo. High-detail original cinematic pixel art, visible carefully clustered hard pixels, compact sculpted light and limited palette, muted cold rain colors with restrained amber rim light. Target placement into 256x256 game dialogue portraits. No text, watermark, frame, graphic decorations, existing IP, named artist style, weapons or hands. Keep at least 8 percent transparent horizontal spacing between each silhouette. Facial expression differences should be distinct but subtle and grounded. A-Che, earnest young adult male apprentice repairer with wiry build, chestnut short wavy hair with broken asymmetric forelock, expressive dark eyes, a creased slate-blue mechanic's short jacket, diagonal leather tool strap and slightly rumpled ivory neckcloth, looks exhausted from being trapped in a bell tower maintenance chamber but recovering. From left to right neutral alert, tired worried with brows gathered, faint sheepish relieved smile.
```
