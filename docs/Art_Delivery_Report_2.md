# 第 2 批资产与 manifest 交接

在璃安清理修订期间复核并收录此前留在工作区的第 2 批产物。战士、法师与雨蚀狼三份 manifest 按接手时的内容提交。资产、分层源稿、清单路径及 SHA-256 见 [B2-REV 台账](../Asset_License_Register.md)。

| 核对项 | 实际结果 |
|---|---|
| 敌人、训练木桩及可破坏岩石 | 100 条合成帧条、419 帧，含雨蚀狼已有两条；Boss 三阶段另有 128 条部件帧条 |
| 技能特效 | 10 组、13 条帧条、61 帧；两职业 manifest 的 16 个基础或变体引用均能解析，帧数、帧率及事件匹配 |
| 文件验证 | 执行现有 check_art.py，敌人和 VFX 的尺寸、事件、锚点、分层重建、特效范围断言均通过 |
| 官方预览 | 15 组敌人、木桩、岩石与 Boss 分型，10 组技能光效叠加，另有两职业预览。共 27 次，均为 ANIM_PREVIEW: 0 error(s) |
| 运行边界 | 本批核验了资产与预览场景。实际关卡中的 AI、玩家技能挂接与战斗流程待接入验证 |

旧检查脚本整体返回 **FAILURES 4**，均来自其末尾对璃安旋斩的附加条件：每一帧的源坐标 (48, 127) 必须不透明。对照通过稿 e4974b4，四帧的该像素原本就透明；当前帧的鞋底仍碰到底行，manifest 仍按底边中心定位。此差异单列，未调整测试或向透明处补点。

## 官方接触表（本地）

- [breakable_rock_medium](../build/art-preview/lian_cleanup/godot/breakable_rock_medium/contact_sheet.png)
- [breakable_rock_small](../build/art-preview/lian_cleanup/godot/breakable_rock_small/contact_sheet.png)
- [breakable_rock_tall](../build/art-preview/lian_cleanup/godot/breakable_rock_tall/contact_sheet.png)
- [crystal_sentinel](../build/art-preview/lian_cleanup/godot/crystal_sentinel/contact_sheet.png)
- [echo_remnant](../build/art-preview/lian_cleanup/godot/echo_remnant/contact_sheet.png)
- [forest_rootbinder](../build/art-preview/lian_cleanup/godot/forest_rootbinder/contact_sheet.png)
- [lian_mage](../build/art-preview/lian_cleanup/godot/lian_mage/contact_sheet.png)
- [lian_warrior](../build/art-preview/lian_cleanup/godot/lian_warrior/contact_sheet.png)
- [mage_area_frost](../build/art-preview/lian_cleanup/godot/mage_area_frost/contact_sheet.png)
- [mage_chain](../build/art-preview/lian_cleanup/godot/mage_chain/contact_sheet.png)
- [mage_skills](../build/art-preview/lian_cleanup/godot/mage_skills/contact_sheet.png)
- [mage_starfall](../build/art-preview/lian_cleanup/godot/mage_starfall/contact_sheet.png)
- [mage_starfall_frost](../build/art-preview/lian_cleanup/godot/mage_starfall_frost/contact_sheet.png)
- [mage_starfall_thunder](../build/art-preview/lian_cleanup/godot/mage_starfall_thunder/contact_sheet.png)
- [mine_heavy_guard](../build/art-preview/lian_cleanup/godot/mine_heavy_guard/contact_sheet.png)
- [mining_construct](../build/art-preview/lian_cleanup/godot/mining_construct/contact_sheet.png)
- [moss_shell](../build/art-preview/lian_cleanup/godot/moss_shell/contact_sheet.png)
- [rain_wolf](../build/art-preview/lian_cleanup/godot/rain_wolf/contact_sheet.png)
- [thorn_vine](../build/art-preview/lian_cleanup/godot/thorn_vine/contact_sheet.png)
- [training_dummy](../build/art-preview/lian_cleanup/godot/training_dummy/contact_sheet.png)
- [warden_echo_phase_1](../build/art-preview/lian_cleanup/godot/warden_echo_phase_1/contact_sheet.png)
- [warden_echo_phase_2](../build/art-preview/lian_cleanup/godot/warden_echo_phase_2/contact_sheet.png)
- [warden_echo_phase_3](../build/art-preview/lian_cleanup/godot/warden_echo_phase_3/contact_sheet.png)
- [warrior_dash](../build/art-preview/lian_cleanup/godot/warrior_dash/contact_sheet.png)
- [warrior_dash_long](../build/art-preview/lian_cleanup/godot/warrior_dash_long/contact_sheet.png)
- [warrior_skills](../build/art-preview/lian_cleanup/godot/warrior_skills/contact_sheet.png)
- [warrior_ultimate](../build/art-preview/lian_cleanup/godot/warrior_ultimate/contact_sheet.png)
