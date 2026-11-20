# 第一章收尾批 3D · 2026-11-19

最终核验：3A/3B/3C/3D 分别登记 48/134/48/88 个 PNG 或 JSON（合计 318，含源稿）；逐行核对 SHA-256。游戏用 PNG 和两张宣传成图均按四邻域同色像素检查，未发现孤立像素比例达到 5% 的文件；光层允许非二值透明度，生成源稿不是运行时图像。最终版经隔离 Godot 编辑器重新导入。54 份官方预览分属角色 11、道具及建筑 35、特效 8；UI 与演出不在该动画预览器的验收范围。UI 抽样图：`build/art-preview/batch3/interface.png`。这些检查不代替玩家在游戏里的可读性验收。

展示／商用／再分发条件按总台账第 0 批 P/T 定义。总台账所在路径正在被另一项未提交的文档迁移改名；四组逐文件行已追加在工作区，总表迁移不随本批提交。独立提交中的四份 `Art_License_3*.md` 保留同一批次的完整行。

清单 §5、技能和物品数据、剧本场景索引。

完整文件清单、尺寸、SHA-256 及授权：[逐文件登记](Art_License_3D.md)。共 88 个 PNG / JSON。



| 动画 | 帧数 | 二值 Alpha | 每帧底行有像素 | 最差帧孤立同色像素 |
|---|---:|---|---|---:|


仅素材预览；未接入正式游戏，未验证实际游玩。

## 物品 ID 与文件

| ID | 文件 |
|---|---|
| `EQ_SWORD_GUARD` | `game/assets/art/ui/icons/items/EQ_SWORD_GUARD.png` |
| `EQ_SWORD_RAINEDGE` | `game/assets/art/ui/icons/items/EQ_SWORD_RAINEDGE.png` |
| `EQ_BOOK_NOVICE` | `game/assets/art/ui/icons/items/EQ_BOOK_NOVICE.png` |
| `EQ_BOOK_DRIFTLEAF` | `game/assets/art/ui/icons/items/EQ_BOOK_DRIFTLEAF.png` |
| `EQ_HOOD_OILCLOTH` | `game/assets/art/ui/icons/items/EQ_HOOD_OILCLOTH.png` |
| `EQ_COAT_TRAVEL` | `game/assets/art/ui/icons/items/EQ_COAT_TRAVEL.png` |
| `EQ_BOOTS_MOSS` | `game/assets/art/ui/icons/items/EQ_BOOTS_MOSS.png` |
| `EQ_CHARM_BELL` | `game/assets/art/ui/icons/items/EQ_CHARM_BELL.png` |
| `MAT_ECHO_SHARD` | `game/assets/art/ui/icons/items/MAT_ECHO_SHARD.png` |
| `MAT_FIBER` | `game/assets/art/ui/icons/items/MAT_FIBER.png` |
| `MAT_FUSE` | `game/assets/art/ui/icons/items/MAT_FUSE.png` |
| `MAT_GEAR` | `game/assets/art/ui/icons/items/MAT_GEAR.png` |
| `MAT_ORE_COMMON` | `game/assets/art/ui/icons/items/MAT_ORE_COMMON.png` |
| `ITEM_REPAIR_KIT` | `game/assets/art/ui/icons/items/ITEM_REPAIR_KIT.png` |
| `ITEM_LING_NOTE` | `game/assets/art/ui/icons/items/ITEM_LING_NOTE.png` |
| `currency` | `game/assets/art/ui/icons/items/currency.png` |
| `ITEM_ORE_COMMON` | `game/assets/art/ui/icons/items/ITEM_ORE_COMMON.png` |

登记表实际包含 4 个 ID（含材料重叠项），不虚构旧文档设想的另外 5 个关键道具 ID。currency 取自 state_ops.gd。

## §1–§5 交付矩阵

| 编号 | 状态 | 对应批次或路径 |
|---|---|---|
| C1 | 已交付 | 既有 lian_warrior |
| C2 | 已交付 | 既有 lian_mage |
| C3 | 已交付 | 3A npc_ling |
| C4 | 已交付 | 3A npc_qi |
| C5 | 已交付 | 3A npc_yan |
| C6 | 已交付 | 3A npc_li |
| C7 | 已交付 | 3A npc_gu |
| C8 | 已交付 | 3A npc_che |
| C9 | 已交付 | 3A 三种镇民 |
| C10 | 已交付 | 3A young_lian |
| E1 | 已交付 | rain_wolf |
| E2 | 已交付 | moss_shell |
| E3 | 已交付 | thorn_vine |
| E4 | 已交付 | echo_remnant |
| E5 | 已交付 | mining_construct |
| E6 | 已交付 | crystal_sentinel |
| E7 | 已交付 | forest_rootbinder |
| E8 | 已交付 | mine_heavy_guard |
| E9 | 已交付 | warden_echo |
| E10 | 已交付 | training_dummy |
| E11 | 已交付 | breakable_rock |
| S1 | 已交付 | 3B tiles |
| S2 | 已交付 | 3B far |
| S3 | 已交付 | 3B mid |
| S4 | 已交付 | 3B near |
| S5 | 已交付 | 3B buildings |
| S6 | 已交付 | 3B props |
| S7 | 已交付 | 3B weather |
| V1 | 已交付 | 3C hit_sparks |
| V2 | 已交付 | 3C guard |
| V3 | 已交付 | 3C movement |
| V4 | 已交付 | 既有战士技能 |
| V5 | 已交付 | 既有法师技能 + 3C projectiles |
| V6 | 已交付 | 3C elements |
| V7 | 已交付 | 3C boss |
| V8 | 已交付 | 3C interaction |
| V9 | 已交付 | 3C defeat |
| U1 | 已交付 | 3D title |
| U2 | 已交付 | 3D class cards |
| U3 | 已交付 | 3D hud |
| U4 | 已交付 | 3D icons/skills |
| U5 | 已交付 | 3D icons/items（以实际 ID 为准） |
| U6 | 已交付 | 3D dialogue |
| U7 | 已交付 | 3D menus |
| U8 | 已交付 | 3D cutscenes |
| U9 | 已交付 | 3D art_source/promo |

新增 A4 空手璃安见 3A；七人胸像沿用既有交付。未制作可选地图专用框；当前批次 D7 未要求。宣传封面仅用于宣传，非实机截图。剧情节点按场景索引，C00 第二张用后缀防止覆盖。预览：`build/art-preview/batch3/cinematics.png`。

## 维护期修改单 01 · 2026-11-19

横版与方版宣传封面取自同一修正版：璃安无面疤、藏蓝短披风到下肋、腰带外露、胸前小旧银水滴。C00_pendant 以手指为比例参照重绘旧银水滴，不出现脸。C26 以游戏守钟者第二阶段 idle 首帧为准，重画蓝装甲、双机械臂及齿轮包围的晶核。4 张尺寸不变，封面保留宣传插画标记。逐文件来源、生成 ID、SHA-256 和 T 条件已核对更新；四图对照：`build/art-preview/maintenance1/paintings.png`。仅隔离编辑器导入与画面核验，未测试剧情播放。七个新区域远景与本次开始的 Git 基线逐字节相同；未做雾化或降对比。
