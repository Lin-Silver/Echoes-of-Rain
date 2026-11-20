# 第一章收尾批 3C · 2026-11-19

清单 §4；原创像素轨迹、命中与消散时序。

完整文件清单、尺寸、SHA-256 及授权：[逐文件登记](Art_License_3C.md)。共 48 个 PNG / JSON。

- `build/art-preview/batch3/boss/contact_sheet.png`：ANIM_PREVIEW: 0 error(s)
- `build/art-preview/batch3/defeat/contact_sheet.png`：ANIM_PREVIEW: 0 error(s)
- `build/art-preview/batch3/elements/contact_sheet.png`：ANIM_PREVIEW: 0 error(s)
- `build/art-preview/batch3/guard/contact_sheet.png`：ANIM_PREVIEW: 0 error(s)
- `build/art-preview/batch3/hit_sparks/contact_sheet.png`：ANIM_PREVIEW: 0 error(s)
- `build/art-preview/batch3/interaction/contact_sheet.png`：ANIM_PREVIEW: 0 error(s)
- `build/art-preview/batch3/movement/contact_sheet.png`：ANIM_PREVIEW: 0 error(s)
- `build/art-preview/batch3/projectiles/contact_sheet.png`：ANIM_PREVIEW: 0 error(s)

| 动画 | 帧数 | 二值 Alpha | 每帧底行有像素 | 最差帧孤立同色像素 |
|---|---:|---|---|---:|
| boss/sweep | 6 | True | False | 0.00% |
| boss/slam | 6 | True | False | 0.00% |
| boss/ripple | 6 | True | False | 0.00% |
| boss/crystals_one | 6 | True | False | 0.00% |
| boss/crystals_two | 6 | True | False | 0.00% |
| boss/echo | 6 | True | False | 0.00% |
| boss/exposed | 6 | True | False | 0.00% |
| defeat/hurt_flash | 3 | True | True | 0.00% |
| defeat/fall_light | 5 | True | False | 0.00% |
| defeat/enemy_dissolve | 5 | True | False | 0.00% |
| elements/fire_aura | 4 | True | False | 0.00% |
| elements/frost_aura | 4 | True | False | 0.00% |
| elements/lightning_aura | 4 | True | False | 0.00% |
| elements/melt | 6 | True | False | 0.00% |
| elements/overload | 6 | True | False | 0.00% |
| elements/shatter | 6 | True | False | 0.00% |
| guard/parry_flash | 3 | True | False | 0.00% |
| guard/block_hit | 3 | True | False | 0.00% |
| hit_sparks/normal | 4 | True | False | 0.00% |
| hit_sparks/heavy | 4 | True | False | 0.00% |
| hit_sparks/stone | 4 | True | False | 0.00% |
| hit_sparks/metal | 4 | True | False | 0.00% |
| interaction/chest_open | 5 | True | False | 0.00% |
| interaction/pickup | 5 | True | False | 0.00% |
| interaction/checkpoint_active | 5 | True | False | 0.00% |
| interaction/anchor_active | 5 | True | False | 0.00% |
| interaction/teleport | 6 | True | False | 0.00% |
| interaction/memory_resonance | 6 | True | False | 0.00% |
| movement/dodge_afterimage | 4 | True | True | 0.00% |
| movement/landing_dust | 4 | True | False | 0.00% |
| projectiles/basic_fly | 4 | True | False | 0.00% |
| projectiles/basic_impact | 5 | True | False | 0.00% |
| projectiles/charged_fly | 4 | True | False | 0.00% |
| projectiles/charged_impact | 5 | True | False | 0.00% |
| projectiles/fire_fly | 4 | True | False | 0.00% |
| projectiles/fire_impact | 5 | True | False | 0.00% |
| projectiles/fire_charged_fly | 4 | True | False | 0.00% |
| projectiles/fire_charged_impact | 5 | True | False | 0.00% |
| projectiles/lightning_fly | 4 | True | False | 0.00% |
| projectiles/lightning_impact | 5 | True | False | 0.00% |

仅素材预览；未接入正式游戏，未验证实际游玩。

## 维护期修改单 01 · 2026-11-19

projectiles 的 5 种飞行和 5 种命中，加上 hit_sparks 的普通、重击、石头、金属，共 14 条。增加阴影、中间色、亮芯和三级透明边光；逐帧对比，不透明轮廓与原帧一致。动画名、时序、manifest 和叠加方式均未改。两组官方预览各 0 错误。对照：`build/art-preview/maintenance1/fx_before_after.png`（上旧下新）；完整官方预览见同目录 `projectiles/contact_sheet.png` 和 `hit_sparks/contact_sheet.png`。各 PNG 已更新两份台账，沿用 P 条件；未验证实际战斗叠加。
