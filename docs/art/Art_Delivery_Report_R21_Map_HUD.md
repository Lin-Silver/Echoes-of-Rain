# R21 地图框与 HUD 图标 · 2026-11-20

5 张原创 PNG 加 1 个九宫格 JSON；完整路径与逐文件 SHA-256 见授权总账 R21 节。未使用第三方图形或图标库。

| 文件（相对 game/assets/art/ui） | 尺寸／用途 | 来源 |
|---|---|---|
| menus/map.png、menus/map.json | 288×192 RGBA；density 2，四侧各 20 源像素 | 原创测绘角钉与纯色内底；元数据沿用 journal.json |
| icons/hud/inventory.png | 64×64 RGBA · 皮挎包 | 原创提手、翻盖和搭扣 |
| icons/hud/journal.png | 64×64 RGBA · 调查簿 | 原创书脊、页边与书签 |
| icons/hud/map.png | 64×64 RGBA · 地图 | 原创三折纸与路线 |
| icons/hud/pause.png | 64×64 RGBA · 菜单 | 原创三条金属横片 |

自检：重新读取 PNG，尺寸及模式正确；四枚图标仅含 0/255 Alpha，无底框、文字或字母。以 28 px 最近邻预览检查轮廓，挎包提手、书签、折页和三横线均可区分。地图框中心为单色，灰度不高于调查簿；按 JSON 边距离线拉伸到 880×492，四角与原图逐字节一致。预览在 build/art-preview/r21/icons.png 与 panel.png，非游戏截图。未启动游戏；双语 HUD、地形、图例和人名的实机验收留给 Claude Code。
