# 璃安 A 清理修订

以 e4974b4 为对照，清理战士 75 帧与法师 62 帧。保留原 ORA 的层名、顺序和姿态编辑依据。头顶、后发左缘的暖色高光归入冷灰发色；战士外衣使用法师灰褐色阶，腰带、手套和靴子保留皮革色。原审批候选图保留作历史依据，后续编辑以本批 ORA 为准。

[双职业前后对照](../build/art-preview/lian_cleanup/comparison.png) · [战士官方接触表（含三击弧光）](../build/art-preview/lian_cleanup/godot/lian_warrior/contact_sheet.png) · [法师官方接触表](../build/art-preview/lian_cleanup/godot/lian_mage/contact_sheet.png)

## 像素与图层检查

孤立像素定义为一个不透明像素的上、下、左、右均没有同色可见邻居。边界按透明处理，各帧独立计数；动画比例按可见像素加权，保留的眼部高光、吊坠或剑刃亮点也计入分子。基线首帧实数为 627/3221（19.47%），修订后为 9/3221（0.28%）。137 帧合计从 19.28% 降至 0.33%，最高单帧为 1.10%。逐帧独立复算通过。

每个前后对照链接内上排为原图、下排为修订，官方链接为对应动作从完整接触表按原尺寸裁出的全部格子。

| 职业 | 动作 | 帧数 | 修订前 孤点/可见 | 修订后 孤点/可见 | 最高单帧 | 审阅图 |
|---|---|---:|---:|---:|---:|---|
| 战士 | idle | 6 | 3831/19222 · 19.93% | 56/19222 · 0.29% | 0.31% | [前后](../build/art-preview/lian_cleanup/lian_warrior/idle_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_warrior/idle_contact.png) |
| 战士 | run | 8 | 4529/23304 · 19.43% | 164/23304 · 0.70% | 0.92% | [前后](../build/art-preview/lian_cleanup/lian_warrior/run_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_warrior/run_contact.png) |
| 战士 | jump | 2 | 1209/6270 · 19.28% | 30/6270 · 0.48% | 0.48% | [前后](../build/art-preview/lian_cleanup/lian_warrior/jump_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_warrior/jump_contact.png) |
| 战士 | fall | 2 | 1200/6338 · 18.93% | 38/6338 · 0.60% | 0.63% | [前后](../build/art-preview/lian_cleanup/lian_warrior/fall_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_warrior/fall_contact.png) |
| 战士 | land | 2 | 1149/6129 · 18.75% | 26/6129 · 0.42% | 0.54% | [前后](../build/art-preview/lian_cleanup/lian_warrior/land_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_warrior/land_contact.png) |
| 战士 | dodge | 4 | 1978/11495 · 17.21% | 50/11535 · 0.43% | 0.57% | [前后](../build/art-preview/lian_cleanup/lian_warrior/dodge_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_warrior/dodge_contact.png) |
| 战士 | hurt | 2 | 1156/6357 · 18.18% | 34/6357 · 0.53% | 0.59% | [前后](../build/art-preview/lian_cleanup/lian_warrior/hurt_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_warrior/hurt_contact.png) |
| 战士 | death | 6 | 3146/15905 · 19.78% | 85/15788 · 0.54% | 0.80% | [前后](../build/art-preview/lian_cleanup/lian_warrior/death_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_warrior/death_contact.png) |
| 战士 | interact | 2 | 1167/6200 · 18.82% | 37/6200 · 0.60% | 0.64% | [前后](../build/art-preview/lian_cleanup/lian_warrior/interact_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_warrior/interact_contact.png) |
| 战士 | attack_1 | 5 | 2770/15116 · 18.32% | 88/15116 · 0.58% | 0.74% | [前后](../build/art-preview/lian_cleanup/lian_warrior/attack_1_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_warrior/attack_1_contact.png) |
| 战士 | attack_2 | 5 | 2808/15175 · 18.50% | 72/15175 · 0.47% | 0.61% | [前后](../build/art-preview/lian_cleanup/lian_warrior/attack_2_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_warrior/attack_2_contact.png) |
| 战士 | attack_3 | 7 | 3894/20978 · 18.56% | 115/20978 · 0.55% | 0.76% | [前后](../build/art-preview/lian_cleanup/lian_warrior/attack_3_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_warrior/attack_3_contact.png) |
| 战士 | block | 2 | 1195/6398 · 18.68% | 29/6398 · 0.45% | 0.47% | [前后](../build/art-preview/lian_cleanup/lian_warrior/block_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_warrior/block_contact.png) |
| 战士 | block_hold | 2 | 1207/6387 · 18.90% | 32/6387 · 0.50% | 0.53% | [前后](../build/art-preview/lian_cleanup/lian_warrior/block_hold_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_warrior/block_hold_contact.png) |
| 战士 | skill_dash | 4 | 2166/12010 · 18.03% | 33/12010 · 0.27% | 0.43% | [前后](../build/art-preview/lian_cleanup/lian_warrior/skill_dash_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_warrior/skill_dash_contact.png) |
| 战士 | skill_heavy | 6 | 3301/17934 · 18.41% | 92/17934 · 0.51% | 0.96% | [前后](../build/art-preview/lian_cleanup/lian_warrior/skill_heavy_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_warrior/skill_heavy_contact.png) |
| 战士 | skill_multi | 6 | 3404/18140 · 18.77% | 107/18140 · 0.59% | 1.10% | [前后](../build/art-preview/lian_cleanup/lian_warrior/skill_multi_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_warrior/skill_multi_contact.png) |
| 战士 | skill_spin | 4 | 2267/12149 · 18.66% | 56/12149 · 0.46% | 0.73% | [前后](../build/art-preview/lian_cleanup/lian_warrior/skill_spin_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_warrior/skill_spin_contact.png) |
| 法师 | idle | 6 | 3995/19924 · 20.05% | 30/19924 · 0.15% | 0.21% | [前后](../build/art-preview/lian_cleanup/lian_mage/idle_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_mage/idle_contact.png) |
| 法师 | run | 8 | 4970/24746 · 20.08% | 37/24746 · 0.15% | 0.25% | [前后](../build/art-preview/lian_cleanup/lian_mage/run_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_mage/run_contact.png) |
| 法师 | jump | 2 | 1338/6486 · 20.63% | 11/6486 · 0.17% | 0.22% | [前后](../build/art-preview/lian_cleanup/lian_mage/jump_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_mage/jump_contact.png) |
| 法师 | fall | 2 | 1293/6401 · 20.20% | 8/6401 · 0.12% | 0.16% | [前后](../build/art-preview/lian_cleanup/lian_mage/fall_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_mage/fall_contact.png) |
| 法师 | land | 2 | 1325/6455 · 20.53% | 10/6455 · 0.15% | 0.18% | [前后](../build/art-preview/lian_cleanup/lian_mage/land_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_mage/land_contact.png) |
| 法师 | dodge | 4 | 2460/12664 · 19.43% | 21/12699 · 0.17% | 0.23% | [前后](../build/art-preview/lian_cleanup/lian_mage/dodge_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_mage/dodge_contact.png) |
| 法师 | hurt | 2 | 1281/6382 · 20.07% | 11/6382 · 0.17% | 0.22% | [前后](../build/art-preview/lian_cleanup/lian_mage/hurt_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_mage/hurt_contact.png) |
| 法师 | death | 6 | 3333/15816 · 21.07% | 26/15816 · 0.16% | 0.22% | [前后](../build/art-preview/lian_cleanup/lian_mage/death_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_mage/death_contact.png) |
| 法师 | interact | 2 | 1240/6392 · 19.40% | 6/6392 · 0.09% | 0.12% | [前后](../build/art-preview/lian_cleanup/lian_mage/interact_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_mage/interact_contact.png) |
| 法师 | cast | 4 | 2558/12966 · 19.73% | 15/12966 · 0.12% | 0.16% | [前后](../build/art-preview/lian_cleanup/lian_mage/cast_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_mage/cast_contact.png) |
| 法师 | charge | 2 | 1307/6359 · 20.55% | 7/6359 · 0.11% | 0.16% | [前后](../build/art-preview/lian_cleanup/lian_mage/charge_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_mage/charge_contact.png) |
| 法师 | charge_hold | 4 | 2581/12650 · 20.40% | 17/12650 · 0.13% | 0.22% | [前后](../build/art-preview/lian_cleanup/lian_mage/charge_hold_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_mage/charge_hold_contact.png) |
| 法师 | cast_charged | 5 | 3018/16102 · 18.74% | 18/16102 · 0.11% | 0.15% | [前后](../build/art-preview/lian_cleanup/lian_mage/cast_charged_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_mage/cast_charged_contact.png) |
| 法师 | skill_area | 5 | 3135/16176 · 19.38% | 22/16176 · 0.14% | 0.19% | [前后](../build/art-preview/lian_cleanup/lian_mage/skill_area_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_mage/skill_area_contact.png) |
| 法师 | skill_ring | 4 | 2466/12816 · 19.24% | 13/12816 · 0.10% | 0.12% | [前后](../build/art-preview/lian_cleanup/lian_mage/skill_ring_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_mage/skill_ring_contact.png) |
| 法师 | skill_chain | 4 | 2484/13114 · 18.94% | 14/13114 · 0.11% | 0.19% | [前后](../build/art-preview/lian_cleanup/lian_mage/skill_chain_before_after.png) · [官方](../build/art-preview/lian_cleanup/lian_mage/skill_chain_contact.png) |

## 防裁切检查

在原图层调小闪避第 2 帧的躯干倾角，并收回战士死亡第 3–5 帧的持剑角度。以下为修订后的不透明包围框，右、下端点不包含在内，画布为 96×128。底行用于接地。

| 职业 | 帧号（从 1 起） | [左, 上, 右, 下] |
|---|---|---|
| lian_warrior | dodge 2 | [17, 32, 93, 127] |
| lian_warrior | death 3 | [19, 45, 85, 128] |
| lian_warrior | death 4 | [6, 59, 90, 128] |
| lian_warrior | death 5 | [3, 63, 92, 128] |
| lian_mage | dodge 2 | [16, 31, 92, 124] |

其余 132 帧的透明轮廓与 e4974b4 逐像素一致。34 份 ORA 重新合成后与最终 PNG 逐像素相等；137 帧均为二值透明，头部与左右边界均有留白。

## 实机预览与交接

通过 sh tools/godot_isolated.sh 导入并运行 res://tests/anim_preview.tscn。战士带 warrior_slashes，三击命中帧依次为 3、3、4；法师独立预览。两组均 0 错误。两个职业的动画帧数、帧率、loop 和事件帧保留通过稿时序。每个官方输出目录保留 preview.log。新审阅图仅存本地，e4974b4 的既有 build 索引条目留待接入时处理。

[第 2 批报告](Art_Delivery_Report_2.md) 单列 27 次官方预览、三份 manifest 与旧旋斩断言差异。正式关卡接入与浏览器验收待后续执行。清理后的 34 条 PNG、34 份 ORA 路径及哈希见[授权台账](../Asset_License_Register.md)的 LR-CLEAN 段。
