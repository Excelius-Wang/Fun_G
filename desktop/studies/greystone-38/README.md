# 灰石镇 · 正向俯视 38° 实机对照

[第二轮人物试作](people/README.md)保留本页的 B 版街景，单独对照人物和表情。

**首轮街景试作。** 探索镜头已确认。画质目标约 80 分，由用户看连续画面、实际操作后判断。可玩的 v0.6 原版和原有存档都保留。见[画面目标和两支参考视频](../../../docs/art-bible.md#画面品质目标)。

| Godot 原尺寸实机图 | A · 灰石镇 v0.6 | B · 画面试作 |
| --- | --- | --- |
| 修理铺前的横向主街 | [原版](../../previews/greystone-38/street-a.png) | [试作](../../previews/greystone-38/street-b.png) |
| 从主街驶入纵向盐工巷 | [原版](../../previews/greystone-38/alley-a.png) | [试作](../../previews/greystone-38/alley-b.png) |

![试作的正向主街与修理铺](../../previews/greystone-38/street-b.png)

![同一机位朝向下，车头已经朝向南街](../../previews/greystone-38/alley-b.png)

## 这次怎样比较

A 从 Git 提交 `d186e4f` 提取桌面版。B 沿用[旧岸研究](../v06/README.md)的部分造型、配色、面摊和盐滩，加入本轮的[低角度日光](shaders/low_sun.gdshader)、招牌、岸线过渡、路边草、围巾与步态，以及按四个车轮位置触发的水波和飞溅。保留双语标牌。两版均采用正交投影，水平旋转 0°，俯角 38°，取景宽 30 米。两版的路网、碰撞、行走和驾驶规则相同。

[对照路线](route.gd)以每秒 60 步驱动原有移动和场景逻辑，隐藏界面，直接记录 Godot 的 960 × 540 世界画面。两版逐帧检查相机角度、投影和路轴，比较人物、车、乘坐状态与相机变换。并排观察时留意下列位置。

| 片段 | 观察点 |
| --- | --- |
| 0～4 秒 | 从修理铺回到车边。檐下能否看清人物？奔跑时能否分辨落脚和围巾摆动？ |
| 4～9 秒 | 沿面摊驶向配水站。前后轮经过浅水，观察余波、车身暗部和路面反光。 |
| 9～13 秒 | 停车，下车走到配水站，再返回车边。检查盐滩是否读作退水后的旧岸。 |
| 13～16 秒 | 车辆掉头、转向南方驶入窄巷。主街仍水平，巷道仍竖直。观察车头与墙角是否清楚。 |

一次同时比较多项画面改动，只能判断整体偏好。角色原画和动作仍沿用原骨架，镜像换边等问题未在本轮解决。远处地标、店铺外观和光线仍属视觉试验。

## 在 Mac 上复现

需要完整 Git 历史、Godot 4.8 与 Swift。默认仅在独立、非主屏的内建屏幕启动图形进程，找不到时取消开窗。脚本在仓库根目录运行，每次打印一个新的 `desktop/build/greystone-38.随机后缀/` 路径。

```sh
desktop/studies/greystone-38/macos.sh test
desktop/studies/greystone-38/macos.sh stills
desktop/studies/greystone-38/macos.sh film
desktop/studies/greystone-38/macos.sh play
desktop/studies/greystone-38/macos.sh build
```

- `test` 无窗口检查两版路线。`stills` 另存两组 PNG。`film` 录制两段 16 秒无声视频和上下对照，`a.mp4` 原版，`b.mp4` 试作，`compare.mp4` 上 A 下 B。需要支持 libx264 的 ffmpeg，可用 `FFMPEG` 指定路径。编码前需约 3 GB 临时空间。
- `play` 启动 B，使用[原版操作](../../README.md#从修理铺开始)，可按 H 隐藏界面。`build` 使用 macOS 导出模板打包 B 并验证。试作用独立用户目录 `Fun_G_Greystone38_b`。直接双击应用不会经过脚本的屏幕选择，限定内屏试玩请使用 `play`。
- **2026-12-16 Mac 验证。** A、B 各 960 帧，轨迹记录相同。B 在 Apple M5 Pro、Metal 下完成导出、本地签名检查、驾驶回放、送面与跨进程续玩。另用成品按[原版测帧路线](../../../docs/archives/desktop-v0.3-v0.6.md#工程整理复测)单独运行一次 `--resolution 1920x1080 -- --bench-fine`。960 × 540 世界画面下共 1,244 个帧间隔，中位数 8.328 ms，第 95 百分位 10.342 ms，最长 12.312 ms。单次结果不能外推到完整远征或 Windows。固定时间步的录像仅用于比较画面和动作。
