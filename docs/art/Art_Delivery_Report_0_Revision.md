# 《雨界回声》第一章 · 第 0 批修订

2026-11-19 · 铃的外观定为 A。雨眠镇本批远景和中景已获接受，后续场景直接按目标网格绘制或采用整数倍最近邻，并提高剧情关键钟塔的可见高度。

- 璃安战士 `idle`、`run`、`attack_1` 的 19 帧重画长发。银灰发束与后脑连为整体，从披风外垂至腰带附近。跑动和出剑时发尾向后。对照图包含设定板侧面、旧帧与修订帧。
- 雨蚀狼 `telegraph` 的 4 帧加强前胸下伏、后躯抬高、耳朵后贴、尾巴绷直。用纯剪影复核四阶段读法。后续狼的 `idle`、`walk`、`run` 采用闭口。
- 受影响的帧条通过尺寸、二值 Alpha、脚底锚点及分层还原检查。Godot 4.7.2 经隔离入口导入 4 张修订 PNG，退出码 0。官方动画预览的 2× 切片修复仍由 Claude Code 负责。
- 原始记录保留在[第 0 批交付报告](Art_Delivery_Report_0.md)。当前文件见[授权台账](../Asset_License_Register.md)。

| 修订文件和预览 | SHA-256 |
|---|---|
| [`game/assets/art/sprites/lian_warrior/idle.png`](../game/assets/art/sprites/lian_warrior/idle.png) | `183c2fae4b01633e882b421e5872b2a7b8d7f49c4fd6682ca7c47cf426398d1e` |
| [`game/assets/art/sprites/lian_warrior/run.png`](../game/assets/art/sprites/lian_warrior/run.png) | `9bc75a61b1180a6d31a8d3254e300f35c6b58d6c84eb704946f7193d7d81e727` |
| [`game/assets/art/sprites/lian_warrior/attack_1.png`](../game/assets/art/sprites/lian_warrior/attack_1.png) | `d70e52e8c27aa6c3a243ab75046279731a331e37a86f7ba5b6596230fd34dd8b` |
| [`game/assets/art/sprites/rain_wolf/telegraph.png`](../game/assets/art/sprites/rain_wolf/telegraph.png) | `bf5c68b96aded66363273df50c1f23c02eae5e4df06c33cb2b4baa2ddadb5007` |
| [`art_source/sprites/lian_warrior/idle.ora`](../art_source/sprites/lian_warrior/idle.ora) | `e8cf7d514e6aca0fa91e41acb91d9959207c4f9db08ca9f9e3a47c83705ede35` |
| [`art_source/sprites/lian_warrior/run.ora`](../art_source/sprites/lian_warrior/run.ora) | `f9bd1a42bf8bde50e0b23fa2b2963ff09c12db7a45968bf4f9565342effc4145` |
| [`art_source/sprites/lian_warrior/attack_1.ora`](../art_source/sprites/lian_warrior/attack_1.ora) | `7ff92177838ddaae14c7c1804f63e9b0c7a1439a7139bba677a5cc05e43c10b2` |
| [`art_source/sprites/rain_wolf/telegraph.ora`](../art_source/sprites/rain_wolf/telegraph.ora) | `2e753148d3e306796517468fc62c9dfedfdb20a6572a011ad83b7414c6316a33` |
| [`build/art-preview/revision0/lian_design_comparison.png`](../build/art-preview/revision0/lian_design_comparison.png) | `0f4eeec376a58d94050674837b349f0a274c7e894ee6f127449d724419611247` |
| [`build/art-preview/revision0/lian_warrior/contact_sheet.png`](../build/art-preview/revision0/lian_warrior/contact_sheet.png) | `4b4373e66ca7b93c0b0d5068f0c1ccb3bf4609e38f5f24309a042ba88050c51e` |
| [`build/art-preview/revision0/wolf_telegraph_silhouettes.png`](../build/art-preview/revision0/wolf_telegraph_silhouettes.png) | `63a875f9f70109e617e49a9f9476bc34d41c1af591378ed458f7e44c243c80ab` |
