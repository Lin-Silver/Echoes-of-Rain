# 璃安 A · 双职业动画重绘

用户在主帧审阅后回复「A，通过」。战士 18 条共 75 帧，法师 16 条共 62 帧。每格为 96×128 源像素，游戏内占 48×64。战士沿用 A，法师沿用 A 的持书草帧。两者 idle 首格的透明轮廓及可见像素与各自主帧一致。

[比例与配色表](../art_source/sprites/lian_redraw/model_sheet_a.png) · [三击命中帧与弧光](../build/art-preview/lian_redraw/combo_hits.png) · [战士官方总表](../build/art-preview/lian_redraw/godot/lian_warrior/contact_sheet.png) · [法师官方总表](../build/art-preview/lian_redraw/godot/lian_mage/contact_sheet.png)

## 制作与复核

从主帧拆取头身、发束、披风、手臂、分段腿部和职业道具。对关节位移和转角分别设定动作，逐帧修整握柄与剑尖，再合成横条。首轮官方预览中第一击的剑与面部重叠，调整三击的握位与刀尖后重新导入，并核对第 3、3、4 帧刀尖接上原弧光。格挡剑位抬起，法师的抬书、前送与回收随施法动作和释放帧变化。

- 读取最终两份 manifest，逐条比较当前分支基线的 frames、fps、loop 和 events，34 条一致。工作区原有的 manifest VFX 配置改动留给其原任务。
- 重新合成 34 份 OpenRaster 的实际图层，逐像素核对导入 PNG。137 帧 alpha 均为 0 或 255，两职业单帧最多使用 27 / 24 个可见色。每条帧条内部逐帧像素不同。
- 重新读取 34 张 4× 帧条、34 个 2× GIF 和 34 行官方接触表，核对尺寸、GIF 帧数及顺序。GIF 的帧间隔以 10 ms 精度分配。逐行动作索引见下表。
- 两职业跑步的第 1→2、5→6 帧以支撑脚贴底。当前横移速度 210 世界像素/秒，12 fps 对应每帧 35 源像素。以鞋底前缘核对，两段接地位移均为 35 源像素。移动平台、加速与战斗打断的实际关卡体验待集成后验收。
- 本次执行 Godot 4.7.2 导入和项目官方试穿场景。输出报告战士 18 行、法师 16 行，各 0 errors。三条普通攻击同步加载 5、5、7 帧弧光。官方逐行动作接触表为对应总表的原尺寸裁切。
- 本次范围为图像、分层源稿、预览、报告和[授权台账](../Asset_License_Register.md)。游戏代码、存档、试玩包及发布流程均未操作。整章试玩、浏览器导出和战斗接入为 **NOT RUN**。已存在的战士 skill_spin 未提交输入在替换前保存在本地 build/lian-redraw-work/prior_spin.png 与 prior_spin.ora。

实际执行的预览入口（在仓库根目录）：

```sh
sh tools/godot_isolated.sh --headless --path game --import
sh tools/godot_isolated.sh --path game res://tests/anim_preview.tscn -- --sprites=res://assets/art/sprites/lian_warrior --vfx=res://assets/art/vfx/warrior_slashes "--out=D:/Echoes of Rain/build/art-preview/lian_redraw/godot/lian_warrior"
sh tools/godot_isolated.sh --path game res://tests/anim_preview.tscn -- --sprites=res://assets/art/sprites/lian_mage "--out=D:/Echoes of Rain/build/art-preview/lian_redraw/godot/lian_mage"
```

## 动作审阅索引

事件帧从 1 开始计数。授权台账 LR2-001 至 LR2-069 列出全部正式帧条、分层源稿和比例配色表的路径与 SHA-256。

| 职业 | 动作 | 帧数 / fps | 事件帧 | 审阅与源稿 |
|---|---|---|---|---|
| 战士 | idle | 6 / 6 |  | [分层](../art_source/sprites/lian_warrior/idle.ora) · [4×](../build/art-preview/lian_redraw/lian_warrior/idle_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_warrior/idle_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_warrior/idle_contact.png) |
| 战士 | run | 8 / 12 |  | [分层](../art_source/sprites/lian_warrior/run.ora) · [4×](../build/art-preview/lian_redraw/lian_warrior/run_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_warrior/run_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_warrior/run_contact.png) |
| 战士 | jump | 2 / 10 |  | [分层](../art_source/sprites/lian_warrior/jump.ora) · [4×](../build/art-preview/lian_redraw/lian_warrior/jump_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_warrior/jump_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_warrior/jump_contact.png) |
| 战士 | fall | 2 / 10 |  | [分层](../art_source/sprites/lian_warrior/fall.ora) · [4×](../build/art-preview/lian_redraw/lian_warrior/fall_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_warrior/fall_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_warrior/fall_contact.png) |
| 战士 | land | 2 / 15 |  | [分层](../art_source/sprites/lian_warrior/land.ora) · [4×](../build/art-preview/lian_redraw/lian_warrior/land_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_warrior/land_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_warrior/land_contact.png) |
| 战士 | dodge | 4 / 18 |  | [分层](../art_source/sprites/lian_warrior/dodge.ora) · [4×](../build/art-preview/lian_redraw/lian_warrior/dodge_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_warrior/dodge_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_warrior/dodge_contact.png) |
| 战士 | hurt | 2 / 10 |  | [分层](../art_source/sprites/lian_warrior/hurt.ora) · [4×](../build/art-preview/lian_redraw/lian_warrior/hurt_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_warrior/hurt_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_warrior/hurt_contact.png) |
| 战士 | death | 6 / 10 |  | [分层](../art_source/sprites/lian_warrior/death.ora) · [4×](../build/art-preview/lian_redraw/lian_warrior/death_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_warrior/death_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_warrior/death_contact.png) |
| 战士 | interact | 2 / 8 |  | [分层](../art_source/sprites/lian_warrior/interact.ora) · [4×](../build/art-preview/lian_redraw/lian_warrior/interact_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_warrior/interact_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_warrior/interact_contact.png) |
| 战士 | attack_1 | 5 / 24 | hit 3 | [分层](../art_source/sprites/lian_warrior/attack_1.ora) · [4×](../build/art-preview/lian_redraw/lian_warrior/attack_1_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_warrior/attack_1_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_warrior/attack_1_contact.png) |
| 战士 | attack_2 | 5 / 24 | hit 3 | [分层](../art_source/sprites/lian_warrior/attack_2.ora) · [4×](../build/art-preview/lian_redraw/lian_warrior/attack_2_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_warrior/attack_2_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_warrior/attack_2_contact.png) |
| 战士 | attack_3 | 7 / 24 | hit 4 | [分层](../art_source/sprites/lian_warrior/attack_3.ora) · [4×](../build/art-preview/lian_redraw/lian_warrior/attack_3_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_warrior/attack_3_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_warrior/attack_3_contact.png) |
| 战士 | block | 2 / 12 | guard_up 1 | [分层](../art_source/sprites/lian_warrior/block.ora) · [4×](../build/art-preview/lian_redraw/lian_warrior/block_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_warrior/block_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_warrior/block_contact.png) |
| 战士 | block_hold | 2 / 12 |  | [分层](../art_source/sprites/lian_warrior/block_hold.ora) · [4×](../build/art-preview/lian_redraw/lian_warrior/block_hold_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_warrior/block_hold_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_warrior/block_hold_contact.png) |
| 战士 | skill_dash | 4 / 24 | hit 2 | [分层](../art_source/sprites/lian_warrior/skill_dash.ora) · [4×](../build/art-preview/lian_redraw/lian_warrior/skill_dash_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_warrior/skill_dash_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_warrior/skill_dash_contact.png) |
| 战士 | skill_heavy | 6 / 20 | hit 4 | [分层](../art_source/sprites/lian_warrior/skill_heavy.ora) · [4×](../build/art-preview/lian_redraw/lian_warrior/skill_heavy_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_warrior/skill_heavy_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_warrior/skill_heavy_contact.png) |
| 战士 | skill_multi | 6 / 20 | hit 1, hit_2 3, hit_3 5 | [分层](../art_source/sprites/lian_warrior/skill_multi.ora) · [4×](../build/art-preview/lian_redraw/lian_warrior/skill_multi_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_warrior/skill_multi_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_warrior/skill_multi_contact.png) |
| 战士 | skill_spin | 4 / 24 | hit 1 | [分层](../art_source/sprites/lian_warrior/skill_spin.ora) · [4×](../build/art-preview/lian_redraw/lian_warrior/skill_spin_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_warrior/skill_spin_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_warrior/skill_spin_contact.png) |
| 法师 | idle | 6 / 6 |  | [分层](../art_source/sprites/lian_mage/idle.ora) · [4×](../build/art-preview/lian_redraw/lian_mage/idle_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_mage/idle_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_mage/idle_contact.png) |
| 法师 | run | 8 / 12 |  | [分层](../art_source/sprites/lian_mage/run.ora) · [4×](../build/art-preview/lian_redraw/lian_mage/run_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_mage/run_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_mage/run_contact.png) |
| 法师 | jump | 2 / 10 |  | [分层](../art_source/sprites/lian_mage/jump.ora) · [4×](../build/art-preview/lian_redraw/lian_mage/jump_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_mage/jump_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_mage/jump_contact.png) |
| 法师 | fall | 2 / 10 |  | [分层](../art_source/sprites/lian_mage/fall.ora) · [4×](../build/art-preview/lian_redraw/lian_mage/fall_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_mage/fall_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_mage/fall_contact.png) |
| 法师 | land | 2 / 15 |  | [分层](../art_source/sprites/lian_mage/land.ora) · [4×](../build/art-preview/lian_redraw/lian_mage/land_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_mage/land_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_mage/land_contact.png) |
| 法师 | dodge | 4 / 18 |  | [分层](../art_source/sprites/lian_mage/dodge.ora) · [4×](../build/art-preview/lian_redraw/lian_mage/dodge_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_mage/dodge_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_mage/dodge_contact.png) |
| 法师 | hurt | 2 / 10 |  | [分层](../art_source/sprites/lian_mage/hurt.ora) · [4×](../build/art-preview/lian_redraw/lian_mage/hurt_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_mage/hurt_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_mage/hurt_contact.png) |
| 法师 | death | 6 / 10 |  | [分层](../art_source/sprites/lian_mage/death.ora) · [4×](../build/art-preview/lian_redraw/lian_mage/death_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_mage/death_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_mage/death_contact.png) |
| 法师 | interact | 2 / 8 |  | [分层](../art_source/sprites/lian_mage/interact.ora) · [4×](../build/art-preview/lian_redraw/lian_mage/interact_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_mage/interact_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_mage/interact_contact.png) |
| 法师 | cast | 4 / 20 | release 2 | [分层](../art_source/sprites/lian_mage/cast.ora) · [4×](../build/art-preview/lian_redraw/lian_mage/cast_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_mage/cast_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_mage/cast_contact.png) |
| 法师 | charge | 2 / 12 |  | [分层](../art_source/sprites/lian_mage/charge.ora) · [4×](../build/art-preview/lian_redraw/lian_mage/charge_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_mage/charge_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_mage/charge_contact.png) |
| 法师 | charge_hold | 4 / 12 |  | [分层](../art_source/sprites/lian_mage/charge_hold.ora) · [4×](../build/art-preview/lian_redraw/lian_mage/charge_hold_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_mage/charge_hold_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_mage/charge_hold_contact.png) |
| 法师 | cast_charged | 5 / 20 | release 2 | [分层](../art_source/sprites/lian_mage/cast_charged.ora) · [4×](../build/art-preview/lian_redraw/lian_mage/cast_charged_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_mage/cast_charged_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_mage/cast_charged_contact.png) |
| 法师 | skill_area | 5 / 16 | release 3 | [分层](../art_source/sprites/lian_mage/skill_area.ora) · [4×](../build/art-preview/lian_redraw/lian_mage/skill_area_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_mage/skill_area_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_mage/skill_area_contact.png) |
| 法师 | skill_ring | 4 / 20 | release 2 | [分层](../art_source/sprites/lian_mage/skill_ring.ora) · [4×](../build/art-preview/lian_redraw/lian_mage/skill_ring_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_mage/skill_ring_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_mage/skill_ring_contact.png) |
| 法师 | skill_chain | 4 / 20 | release 2 | [分层](../art_source/sprites/lian_mage/skill_chain.ora) · [4×](../build/art-preview/lian_redraw/lian_mage/skill_chain_4x.png) · [GIF](../build/art-preview/lian_redraw/lian_mage/skill_chain_2x.gif) · [接触表](../build/art-preview/lian_redraw/lian_mage/skill_chain_contact.png) |
