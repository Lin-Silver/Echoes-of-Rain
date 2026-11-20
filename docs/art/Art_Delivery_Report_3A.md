# 第一章收尾批 3A · 2026-11-19

六人胸像及璃安 A 原稿；角色图集裁切、调色、肢体网格变形；未选职业取战士原稿去剑。

完整文件清单、尺寸、SHA-256 及授权：[逐文件登记](Art_License_3A.md)。共 48 个 PNG / JSON。

- `build/art-preview/batch3/lian_unarmed/contact_sheet.png`：ANIM_PREVIEW: 0 error(s)
- `build/art-preview/batch3/npc_che/contact_sheet.png`：ANIM_PREVIEW: 0 error(s)
- `build/art-preview/batch3/npc_gu/contact_sheet.png`：ANIM_PREVIEW: 0 error(s)
- `build/art-preview/batch3/npc_li/contact_sheet.png`：ANIM_PREVIEW: 0 error(s)
- `build/art-preview/batch3/npc_ling/contact_sheet.png`：ANIM_PREVIEW: 0 error(s)
- `build/art-preview/batch3/npc_qi/contact_sheet.png`：ANIM_PREVIEW: 0 error(s)
- `build/art-preview/batch3/npc_townsfolk_a/contact_sheet.png`：ANIM_PREVIEW: 0 error(s)
- `build/art-preview/batch3/npc_townsfolk_b/contact_sheet.png`：ANIM_PREVIEW: 0 error(s)
- `build/art-preview/batch3/npc_townsfolk_c/contact_sheet.png`：ANIM_PREVIEW: 0 error(s)
- `build/art-preview/batch3/npc_yan/contact_sheet.png`：ANIM_PREVIEW: 0 error(s)
- `build/art-preview/batch3/young_lian/contact_sheet.png`：ANIM_PREVIEW: 0 error(s)

| 动画 | 帧数 | 二值 Alpha | 每帧底行有像素 | 最差帧孤立同色像素 |
|---|---:|---|---|---:|
| lian_unarmed/idle | 6 | True | True | 0.26% |
| lian_unarmed/run | 8 | True | True | 0.64% |
| lian_unarmed/jump | 2 | True | True | 0.46% |
| lian_unarmed/fall | 2 | True | True | 0.58% |
| lian_unarmed/land | 2 | True | True | 0.39% |
| lian_unarmed/dodge | 4 | True | True | 0.72% |
| lian_unarmed/hurt | 2 | True | True | 0.45% |
| lian_unarmed/death | 6 | True | True | 0.76% |
| lian_unarmed/interact | 2 | True | True | 0.39% |
| npc_che/idle | 4 | True | True | 0.00% |
| npc_che/walk | 6 | True | True | 0.00% |
| npc_che/talk | 2 | True | True | 0.00% |
| npc_che/idle_weak | 2 | True | True | 0.00% |
| npc_gu/idle | 4 | True | True | 0.00% |
| npc_gu/walk | 6 | True | True | 0.00% |
| npc_gu/talk | 2 | True | True | 0.00% |
| npc_li/idle | 4 | True | True | 0.00% |
| npc_li/walk | 6 | True | True | 0.00% |
| npc_li/talk | 2 | True | True | 0.00% |
| npc_ling/idle | 4 | True | True | 0.00% |
| npc_ling/walk | 6 | True | True | 0.00% |
| npc_ling/talk | 2 | True | True | 0.00% |
| npc_qi/idle | 4 | True | True | 0.00% |
| npc_qi/walk | 6 | True | True | 0.00% |
| npc_qi/talk | 2 | True | True | 0.00% |
| npc_townsfolk_a/idle | 2 | True | True | 0.00% |
| npc_townsfolk_a/walk | 6 | True | True | 0.00% |
| npc_townsfolk_b/idle | 2 | True | True | 0.00% |
| npc_townsfolk_b/walk | 6 | True | True | 0.00% |
| npc_townsfolk_c/idle | 2 | True | True | 0.00% |
| npc_townsfolk_c/walk | 6 | True | True | 0.00% |
| npc_yan/idle | 4 | True | True | 0.00% |
| npc_yan/walk | 6 | True | True | 0.00% |
| npc_yan/talk | 2 | True | True | 0.00% |
| young_lian/idle | 2 | True | True | 0.00% |

仅素材预览；未接入正式游戏，未验证实际游玩。
胸像对照：`build/art-preview/batch3/portrait_comparison.png`。战士逐帧对照（上有剑、下空手）：`build/art-preview/batch3/unarmed_comparison.png`。

## 维护期修改单 01 · 2026-11-19

顾的 idle、walk、talk 与镇民 C 的 idle、walk 按每帧头部位置补眉和眼窝暗点。阿澈原 idle_weak 和 idle 有位移区别，但同为双手下垂；仅重绘 idle_weak，改为明显低头前倾、屈肘护腹的两帧呼吸，普通 idle 未改。6 条 PNG 的新哈希与来源已同步到两份台账，沿用 T 条件。尺寸、二值 Alpha、逐帧脚底与孤立像素均通过；三个角色的官方预览各 0 错误。对照：`build/art-preview/maintenance1/npc_before_after.png`（上旧下新）；官方预览：同目录下 `npc_gu`、`npc_townsfolk_c`、`npc_che` 的 `contact_sheet.png`。
