# 给 Codex：《雨界回声》第一章美术收尾批（全部完成）

这是第一章**最后一个美术制作批次**。请把 `docs/art/Art_Audio_Production_List.md` §1–§5 中所有还没交付的图像一次做完。

本批交付并验收后，美术进入维护阶段：只做修复、维护、更新和优化，不再开新的制作批次。之后的需求会以具体修改单的形式给你，例如「某图某帧修正」「某资产重画」「压缩或性能优化」。

## 先读（按新的文档目录）

1. 仓库规则：`AGENTS.md`、`Agent.md`。
2. 美术圣经：`docs/art/Art_Production_Guide.md`。
3. 制作清单：`docs/art/Art_Audio_Production_List.md`，规格以它为准。
4. 帧条、锚点、时序和 manifest 格式：`docs/art/Animation_Integration_Spec.md`。
5. 人物和场景氛围：`docs/story/Chapter_01_Story.md`、`docs/story/Chapter_01_Full_Script.md`、`docs/story/Story_Scene_Index.csv`。只用来定外观，不改剧情。
6. **项目技能 `pixel-character-sprites`**（`.agents/skills/pixel-character-sprites/SKILL.md`）。所有人形角色都按它的比例、头发、脸、描边、配色和动画规则来做。
7. 已经通过并接入游戏的参照：
   - 璃安：`game/assets/art/sprites/lian_warrior/`、`lian_mage/`，比例表 `art_source/sprites/lian_redraw/model_sheet_a.png`；
   - 胸像：`game/assets/art/portraits/`；
   - 雨眠镇远景、中景和瓦片：`game/assets/art/backgrounds/town_*.png`、`game/assets/art/tiles/town.png` 和 `tiles_town.json`；
   - 敌人、Boss 和技能光效：`game/assets/art/sprites/*`、`game/assets/art/vfx/*`。
8. 游戏里实际用到的位置和尺寸：
   - `game/data/world/areas/*.json` 里的 `decor`、`interactables`、`chests`、`pickups`、`extras`、`breakables`、`lift`；
   - 占位图 `game/assets/placeholder/`。名称和世界尺寸以占位图为准，源图 = 世界 × 2。
9. 交付报告和授权台账的格式：`docs/art/Art_Delivery_Report_2.md`、`docs/art/Asset_License_Register.md`。

## 已完成（不要重做）

- **璃安：** 战士和法师两套 34 条动画。
- **胸像：** 七人各三张。
- **敌人与 Boss：** 10 种敌人（含训练木桩）、可破岩 3 种尺寸、守钟者三阶段。
- **技能光效：** 战士三段挥砍弧光，以及 10 组技能光效（冲刺 ×2、重击、连斩、旋斩、终极旋斩、爆炎、霜环、寒地、连锁闪电、星落三波）。
- **雨眠镇：** 远景、中景和瓦片。

以上都已接入游戏（`6415026`），后续只按修改单修。

## 本批要做的全部内容

### A. 角色

| 资产 | 目录 | 规格 |
|---|---|---|
| A1 · 铃、祈、岩、黎、顾、阿澈 | `game/assets/art/sprites/npc_ling`、`npc_qi`、`npc_yan`、`npc_li`、`npc_gu`、`npc_che` | 48×64 世界（96×128 源），`idle` 4@4、`walk` 6@8、`talk` 2@4；阿澈另加 `idle_weak` 2@4（获救后的虚弱状态）。外观与胸像一致，比例用璃安的 A 预设（约 5.5 头身）。 |
| A2 · 镇民三种外观 | `npc_townsfolk_a`、`_b`、`_c` | 同上，`idle` 2@3、`walk` 6@8。剪影、年龄和职业要明显不同。 |
| A3 · 幼年璃安剪影 | `sprites/young_lian` | 32×44 世界（64×88 源），`idle` 2@3，梦境用，银白偏冷。 |
| A4 · **璃安·未选职业**（新增） | `sprites/lian_unarmed` | 选职业前没有剑也没有书。从已通过的战士帧条去掉武器、修正手形，做 `idle`、`run`、`jump`、`fall`、`land`、`dodge`、`hurt`、`death`、`interact`；帧数、帧率和事件与战士相同。 |

### B. 场景（另外 7 个区域，加上镇的补齐部分）

区域：梦境 `dream`、森林 `forest`、矿坑 `mine`、档案馆 `archive`、钟塔前庭 `tower`、钟塔内部 `tower_inner`、钟塔核心 `tower_core`。镇 `town` 只补近景、建筑、道具和光层。

| 资产 | 目录与规格 |
|---|---|
| B1 · 瓦片集 ×7 | `game/assets/art/tiles/<area>.png`，8×4 格，每格 64×64 源。`tiles_<area>.json` **完全沿用 `tiles_town.json` 的结构和 22 个 `use` 名称**（`ground_top_left`…`inset_repair`），按区域换材质。顶面要有湿润高光；矿坑、档案馆、钟塔核心不下雨，不要画雨水。 |
| B2 · 远景、中景 ×7 | `game/assets/art/backgrounds/<area>_far.png`、`<area>_mid.png`，各 1920×1080，左右无缝。**图的下边缘就是可行走的地面线**（游戏把下边缘对齐到地面）。中景的房屋、树干、支架从下边缘长出来，天空部分用真 Alpha。直接按目标网格绘制或只用整数倍最近邻，**不要用非整数倍缩放**。 |
| B3 · 近景 ×3 | `town_near.png`、`forest_near.png`、`mine_near.png`，各 1920×360，下缘贴底，左右无缝，视差 1.2。只放边缘的雨帘、枝叶、支架，中间 60% 要稀疏，不能挡住战斗和交互。 |
| B4 · 建筑 | `game/assets/art/buildings/<name>/`：`library`、`smithy`（各 192×224 世界），另做 2–3 栋镇屋 `house_a…c`。每栋有主体帧条和单独的窗光层 `glow`（加法混合）。 |
| B5 · 道具 | `game/assets/art/props/<name>/`，名称取自占位图去掉 `placeholder_prop_` 前缀，共 31 种：`anchor`、`breaker`、`bridge_broken`、`cabinet`、`chest`、`coins`、`collector`、`crate`、`desk`、`fuse`、`gear`、`instrument`、`lamp`、`lever`、`lift`、`logbook`、`machine`、`notice_board`、`note`、`ore`、`prism`、`receiver`、`record`、`rubbing`、`safety_door`、`shelf`、`sign`、`stall`、`tower_gate`、`vine`、`checkpoint`（新增）。世界尺寸和状态按清单 §3.1；状态写成 manifest 里的动画名，例如 `closed`/`open`、`off`/`on`、`inactive`/`active`、`loop`；会发光的另给 `glow`（加法混合）。锚点在底边中心（游戏把道具底边放在地面上）。 |
| B6 · 天气与光层 | `game/assets/art/weather/`：雨丝 3 种密度（可循环帧条）、雾层（1920×540 源，可平铺）、灯晕和窗光（加法混合）、水洼反光。雨和光层不能盖住无敌帧闪烁或 Boss 预警。 |

### C. 特效（光效清单里还没做的部分）

每组放在 `game/assets/art/vfx/<set>/`，带 manifest，需要叠加的写 `"blend": "add"`。

| 资产 | 内容 |
|---|---|
| C1 · `hit_sparks` | 普通、重击、打在石头上、打在金属上，各 4–5 帧。锚点用 `"anchor": "center"`，放在命中点。 |
| C2 · `guard` | 完美弹反闪光 `parry_flash` 3 帧（必须一眼就能认出来）、格挡受击 3 帧。 |
| C3 · `movement` | 闪避残影 4 帧、跳跃落地尘 4 帧。 |
| C4 · `projectiles` | 法师普通弹、蓄力弹、火弹（M_A01）和蓄力火弹、雷击（M_A05）。每种有飞行循环 4 帧和命中 5 帧，朝右飞。**火、霜、雷用形状和运动区分**，不能只换颜色。 |
| C5 · `elements` | 火、霜、雷三种附着光环（套在敌人身上，循环 4 帧）；三种反应：融化 `melt`、超载 `overload`（范围 64 世界）、碎冰 `shatter`，各爆发 6 帧。 |
| C6 · `boss` | SWEEP 扫击、SLAM 落点柱、RIPPLE 地波、CRYSTALS 两波地块（编号用形状表示）、ECHO 回放残影、核心暴露光，各 4–8 帧。代码画的地面区块会保留，作为第二信号。 |
| C7 · `interaction` | 宝箱开启光、拾取闪光、检查点激活、旅行柱激活与传送、记忆晶体共鸣，各 4–6 帧。 |
| C8 · `defeat` | 受伤闪白（璃安）、倒地化光（璃安）、敌人死亡溃散，各 3–5 帧。 |

### D. UI 与演出

| 资产 | 目录与规格 |
|---|---|
| D1 · 标题背景 | `game/assets/art/ui/title_bg.png`，1920×1080，不含文字；另给一张无字 Logo 图形 `title_logo.png`（真 Alpha）。 |
| D2 · 职业选择卡 | `ui/class_warrior.png`、`ui/class_mage.png`，各 480×640。 |
| D3 · HUD | `ui/hud/`：血条框、怒势或法力条、技能槽框 ×4、货币图标、区域名底框。9-slice 的边距写进同名 `.json`。 |
| D4 · 技能图标 18 个 | `ui/icons/skills/<ID>.png`，64×64，ID 以 `game/data/skills.json` 为准。法师图标按元素区分形状。 |
| D5 · 物品图标 | `ui/icons/items/<id>.png`，64×64，覆盖装备、材料、钱币和关键道具，id 以 `game/data/world/registry.json` 和装备数据为准。报告里列出 id 与文件的对照表。 |
| D6 · 对话框 | `ui/dialogue/`：9-slice 框体、选项光标、继续箭头、等待旋转图标（循环帧条）。 |
| D7 · 菜单 | `ui/menus/`：暂停、设置、背包、技能台、日志的框体，以及存档提示条，都是 9-slice。 |
| D8 · 演出图 | `game/assets/art/cutscenes/<scene_id>.png`，各 1920×1080：开场梦境 2–3 张、Boss 登场 1 张、三种结局各 1 张、尾声 1–2 张。`scene_id` 取自 `docs/story/Story_Scene_Index.csv`。附 `cutscenes/manifest.json`，写明每张对应的剧情节点。是否剧透按剧本处理。 |
| D9 · 宣传封面 | `art_source/promo/cover_16x9.png`、`cover_1x1.png`，**标注为宣传插画**，不进游戏包，也不说成实机截图。 |

## 制作顺序和提交

按 **A → B → C → D** 的顺序做，每完成一组就提交一次，写一份报告 `docs/art/Art_Delivery_Report_3<组>.md`（例如 `_3A.md`）。**中途不需要停下来等确认**，一路做完全部内容。

只有遇到真正需要用户决定的事，才在报告的「待决定」里写清楚，并先按最合理的方案做完，不要因此停工。例如剧本没有写明的结局画面内容。

## 每个文件的要求（与之前相同）

- **画法：**
  - 硬像素边，无抗锯齿毛边，Alpha 只有 0 或 255（光效层除外）；
  - 孤立像素低于 5%；
  - 不要整幅非整数倍缩放；
  - 冷雨暖灯，按区域限定色板。
- **方向和锚点：** 角色和敌人一律朝右，脚底贴最底行，水平居中；道具和建筑底边中心为锚点。
- **manifest：** `frame_size` 写世界尺寸，加 `"density": 2`；`events` 从 1 开始计数；`_timing_source` 写明依据的代码文件和常量。
- **授权：** 每个交付文件在 `docs/art/Asset_License_Register.md` 加一行：作者或生成工具、提示词或参考、编辑过程、SHA-256、展示／商用／再分发条件。只要有一项不清楚，就不交付那个文件。
- **原创：** 不模仿任何现有游戏、IP 或画师。

## 验收（每组都做，写进报告）

1. **尺寸和像素检查：** 帧条宽 = 帧数 × 源帧宽；二值 Alpha；脚底或底边位置正确；孤立像素比例。
2. **官方预览（角色、NPC、动画道具）：**

   ```
   sh tools/godot_isolated.sh --path game res://tests/anim_preview.tscn -- --sprites=res://assets/art/<目录> [--vfx=res://assets/art/vfx/<组>] "--out=D:/Echoes of Rain/build/art-preview/batch3/<名称>"
   ```

   附 `contact_sheet.png` 路径，0 错误。
3. **场景检查：**
   - 背景首尾拼接图；
   - 瓦片 3×3 拼接样张；
   - 每个区域一张「远景 + 中景 + 瓦片 + 璃安」静态合成图，地面线对齐；
   - 近景遮挡检查。
4. **一致性：** NPC 与胸像并排；`lian_unarmed` 与战士帧条逐帧并排。
5. **报告：** 写明文件清单、哈希、尺寸、预览路径、已知问题和待决定事项。只写真实做完、看过的内容；没做或没验证的标「未做」或「未验证」。最后一份报告附一张**全清单完成矩阵**，逐项对应 §1–§5 的每个编号：已交付 / 不适用（写原因）。

## 边界

- **只做美术交付：** 只做图像、manifest、授权登记和报告。不改 `game/scenes/`、`game/core/`、`game/autoload/`、`game/data/`、测试、网关和 `contracts/`。把这些资产接进游戏（道具和建筑替换、瓦片自动拼接、NPC、天气、特效、UI 皮肤、演出触发）由 Claude Code 完成；你交付后不必等它接入。
- **Godot：** 一律走 `sh tools/godot_isolated.sh`，不用用户的 APPDATA。
- **Git：** 不建分支，不推送，不发布，提交信息不写 AI 署名。**不要 `git add -f` 提交 `build/` 下的任何文件**；预览留在本地，报告里链接即可。
- **文件保护：** 不覆盖或删除 `game/assets/placeholder/`、`build/playtest-web`、`build/playtest-profile` 和任何存档。
- **只提交自己的文件：** 工作区如果有其他人未提交的改动（例如文档整理），不要把它们一起提交。

## 本批之后

全部交付后，美术资产进入维护期。以后只处理修复、维护、更新和优化：

- 按用户或 Claude Code 给的修改单修正具体问题，例如实机里发现的穿帮、对齐、可读性、色彩问题；
- 资产更新，例如剧情或数值改动带来的图标或道具变化；
- 优化，例如包体大小、图集合并、导入设置。

每次修复都更新授权台账的哈希，并在对应报告后追加修订记录。
