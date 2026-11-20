# 璃安重绘 · 主帧选型

2026-11-19，第一阶段。三张战士 idle 首帧供选择，一张法师持书草帧按 A 的比例绘制。本阶段结束时待选，最终选型见文末。

![左起 A、B、C、A 比例法师](../build/art-preview/lian_redraw/lineup.png)

| 候选 | 源像素比例（身高 / 头高 / 裆至鞋底） | 不透明颜色数 | 选型时建议看的位置 |
|---|---|---:|---|
| A 风格化 | 118 / 22 / 54，约 5.4 头身 | 26 | 侧脸有空间表现眼眉，剑尖与前靴分开。推荐作为动画母帧。 |
| B 半写实 | 118 / 18 / 60，约 6.6 头身 | 26 | 四肢修长，最接近设定板；游戏尺寸下脸最小。 |
| C Q 版 | 118 / 34 / 39，约 3.5 头身 | 28 | 短腿与大头配套，眼睛最醒目。剑尖贴右界，后续动作需单独检查留边。 |
| A 比例法师草帧 | 118 / 22 / 54 | 23 | 双手在胸前托书，可与 A 并看分缝、耳侧发束、短披风及吊坠。 |

头高按发顶至下巴计，腿长按服装遮挡下的裆位估定。5.5、6.5、3.5 是风格目标，表内为整数网格落点。

## 审阅图

原尺寸并排图左侧是设定板侧面，右侧是候选。旧帧对比左侧取现有战士 idle 横条首格。场景试排使用 town_far、town_mid 与 town 地砖，按 960×540 内部分辨率将人物显示为 48×64，再原尺寸裁出局部。

| 战士 | 设定并排 | 明度 | 轮廓 | 镇内试排 | 旧帧并排 |
|---|---|---|---|---|---|
| A | [1×](../build/art-preview/lian_redraw/a_concept_1x.png) · [4×](../build/art-preview/lian_redraw/a_concept_4x.png) | [灰度](../build/art-preview/lian_redraw/a_grayscale.png) | [剪影](../build/art-preview/lian_redraw/a_silhouette.png) | [1×](../build/art-preview/lian_redraw/a_town_1x.png) | [旧 / 新](../build/art-preview/lian_redraw/a_old_1x.png) |
| B | [1×](../build/art-preview/lian_redraw/b_concept_1x.png) · [4×](../build/art-preview/lian_redraw/b_concept_4x.png) | [灰度](../build/art-preview/lian_redraw/b_grayscale.png) | [剪影](../build/art-preview/lian_redraw/b_silhouette.png) | [1×](../build/art-preview/lian_redraw/b_town_1x.png) | [旧 / 新](../build/art-preview/lian_redraw/b_old_1x.png) |
| C | [1×](../build/art-preview/lian_redraw/c_concept_1x.png) · [4×](../build/art-preview/lian_redraw/c_concept_4x.png) | [灰度](../build/art-preview/lian_redraw/c_grayscale.png) | [剪影](../build/art-preview/lian_redraw/c_silhouette.png) | [1×](../build/art-preview/lian_redraw/c_town_1x.png) | [旧 / 新](../build/art-preview/lian_redraw/c_old_1x.png) |

## 制作与验证

- 参考项目设定板与中性胸像，分别生成三个战士原图，以 A 原图和设定板派生法师。原始 PNG 与同名清理帧保存在 [源图目录](../art_source/sprites/lian_redraw/)。四张原图带后缀 _original，四张源尺寸帧分别为 a.png、b.png、c.png、mage_a.png。
- 使用 BOX 面积采样，按头、躯干、腿的目标高度落到网格，清理透明边缘，再调整发色、暗部轮廓、眼眉、嘴角、吊坠和剑刃。4× 并排检查中发现 A 初版的剑与腿重叠，已将剑移至前手。三个剪影均能看见独立的剑尖。小尺寸下，B 的细眉和吊坠仍需要放大辨认。
- 逐帧读取最终 PNG，确认四张均为 96×128 RGBA、顶行 y=10、鞋底 y=127、alpha 仅 0/255，实际用色见上表。原图和清理帧共八项的 SHA-256 已按文件核对，见[授权台账](../Asset_License_Register.md)。本地审阅目录共 19 张 PNG。
- 核对两份现有 manifest 的 idle 均为 6 帧、6 fps、循环。本阶段仅产出静态选型图。Godot 动画接触表、滑步、事件帧与弧光验证均为 **NOT RUN**，待定稿后的帧条阶段执行。镇内图为静态合成试排。
- 本次写入范围为上述源图目录、审阅目录、授权台账和本报告。当前 main 工作区原有修改保留；本轮无提交或推送。

**选型结果：用户回复「A，通过」。** [双职业动画交付报告](Art_Delivery_Report_Lian_Redraw.md) 收录后续结果。
