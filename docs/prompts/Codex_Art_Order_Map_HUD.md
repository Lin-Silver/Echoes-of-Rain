# 给 Codex：美术修改单 R21 · 地图面板与 HUD 菜单图标

美术已进入维护阶段，这是一张具体修改单，只做下面两项。游戏里的地图（M 键）和 HUD 菜单按钮已经能用：地图按区域瓦片数据实时绘制，按钮暂时显示文字。下面的图交付后，游戏会自动换上，**不需要改代码**。没有这些图时，游戏继续用现在的绘制和文字。

## 先读

1. `AGENTS.md`、`Agent.md`（仓库规则、版权和交付约束）。
2. `docs/art/Art_Production_Guide.md`（美术圣经：冷雨暖灯、像素密度、描边）。
3. 已接入的同类参照：
   - 面板：`game/assets/art/ui/menus/journal.png` + `journal.json`、`pause.png` + `pause.json`；
   - 图标：`game/assets/art/ui/icons/skills/*.png`、`icons/items/*.png`（64×64 源，游戏里按 32 px 显示）；
   - 技能槽框：`game/assets/art/ui/hud/skill_slot_1.png` 到 `_4.png`。
4. 交付报告和授权台账的格式：`docs/art/Art_Delivery_Report_2.md`、`docs/art/Asset_License_Register.md`。

## R21-A1 · 地图面板框

| 项 | 规格 |
|---|---|
| 文件 | `game/assets/art/ui/menus/map.png` 和 `map.json` |
| 尺寸 | 288×192 源，RGBA，`density` 2（与 `journal.png` 相同） |
| 用法 | 九宫格拉伸到约 880×492 屏幕像素（全屏地图面板）。`map.json` 的格式与 `journal.json` 完全相同：`source_size`、`density`、`margins`（左右上下，源像素）。四角和四边要能无缝拉伸，中间区域用纯色或很弱的纹理，因为中间会画地图。 |
| 风格 | 与调查簿、暂停菜单同一套框：深蓝灰底，细边，四角可以加小的测绘图元素（指南针刻度、钉子、折痕），但不能抢地图内容。中间底色的明度不要高于现在的面板，否则地图上的灰色地形和白色人名会看不清。 |

## R21-A2 · HUD 菜单图标 ×4

| 文件（`game/assets/art/ui/icons/hud/`） | 内容 |
|---|---|
| `inventory.png` | 背包：旅行挎包或皮质背囊 |
| `journal.png` | 调查簿：带书签的笔记本 |
| `map.png` | 地图：折叠的纸地图，可带一枚图钉 |
| `pause.png` | 菜单：齿轮或三道横线，二选一 |

- 64×64 源，RGBA，**透明背景**（按钮自带底框，图标不要再画圆底或方框）。
- 游戏里显示在 36×36 的按钮中，图标最大 28 px 宽，所以剪影要在 28 px 下也一眼能认出：粗轮廓、两到三个色阶、1 px 深色描边。
- 四个图标同一光源（左上）、同一描边和饱和度，与技能图标并排时不能显得更亮或更花。
- 不要画文字或按键字母，按键（Tab、L、M、Esc）由游戏写在图标下面。

## 约束

- 全部原创，不临摹、不借用任何现有游戏或图标库的图形。
- 只交付上面 1 张面板（含 json）和 4 个图标，不改其他文件。
- 在 `docs/art/Asset_License_Register.md` 登记这 5 个文件，写一份简短交付报告 `docs/art/Art_Delivery_Report_R21_Map_HUD.md`（文件、尺寸、来源、自检结果）。

## 验收（由 Claude Code 审查）

1. 尺寸、RGBA、透明背景、`map.json` 的边距与图一致。
2. 游戏内实际截图：地图面板拉伸后四角和四边不变形，中间地图、人名和图例清楚。
3. 四个图标在 28 px 下可辨认，与技能槽、技能图标并排时风格统一，中英文界面下都看不到残留文字。
4. 不通过的会以修改单退回，写明哪一项、哪个文件。
