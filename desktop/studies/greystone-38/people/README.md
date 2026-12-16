# 灰石镇人物试作

[人物方向](../../../../docs/art-bible.md#人物的辨识度与神情) · [对照路线](../README.md) · [手记](../../../previews/greystone-38/people/journal-open.png) · [面摊](../../../previews/greystone-38/people/xu.png) · [送面](../../../previews/greystone-38/people/reply.deliver.png)

![四名角色的街头形象和两种神情。小人是实际纹理的四倍放大，头像在面板中并列供校对](../../../previews/greystone-38/people/portraits.png)

## 画面与动作

- [旧版小人](../../../previews/greystone-38/people/previous.png)与[新版小人](../../../previews/greystone-38/people/locals.png)都用第一轮 38° 街景。在高精度世界画面下，试作用每米 32 像素的实际显示尺寸重画小人，减少眉眼被缩掉的情况。没改变路网、人物碰撞、速度、镜头或任务。
- [头部像素](actors/portraits.gd)按行编排眼睛、头发和五官。人物待机时眨眼、稍稍移开视线。[主角](actors/scavenger.gd)的短外套正反面分画，围巾随脚步摆动，跑步时重心前移。[动作帧](../../../previews/greystone-38/people/hero.png)可对照五个方向的待机、步行和跑姿。镜像方向仍可能让挎包换边。
- [镇民](actors/neighbour.gd)按各自的体态与工作画。梁师傅戴护目镜、拿工具，许嫂扎红头巾、托蓝边碗，阿芦穿蓝工装、拿纸。面摊下人物沿镜头方向调整绘制深度，脚下位置不变。
- [界面和测试改动](people.patch)用角色 ID 与当前对白键选择静态表情。手记按委托进度展示主角。中英文共用相同的选择逻辑，存档不存头像。一个角色暂时只有两种表情，尚无口型动画。
- 对话头像使用内置图像生成工具制作。[第一张图集](art/greystone.png)对应[原始提示词](art/prompt.txt)，以此为输入生成[表情图集](art/expressions.png)，见[修改提示词](art/expressions.txt)。面部划痕、年龄细节与服装细节供评审，角色身世未作变更。街头小人由 Godot 代码绘制。

## 复现

在仓库根目录执行。依赖和屏幕选择见[街景试作](../README.md#在-mac-上复现)。加 `people` 时，A 是之前的 38° 街景，B 只替换人物及其展示方式。没有这个参数时原有对照保持不变。

```sh
desktop/studies/greystone-38/macos.sh test people
desktop/studies/greystone-38/macos.sh play people
desktop/studies/greystone-38/macos.sh film people
desktop/studies/greystone-38/macos.sh cast
desktop/studies/greystone-38/macos.sh build people
```

- `test people` 无窗口验证新旧人物纹理边界、相机和移动轨迹。[对照图脚本](lineup.gd)使用真实游戏资源，按前后版本分别输出到 `shots-a/` 和 `shots-b/`。
- `play people` 在笔记本内屏启动新人物试作，沿用原版操作，按 J 看手记。试作使用独立存档目录 `Fun_G_Greystone38_cast`。
- `film people` 按同一路线比较两版人物。`cast` 单独录制新版按键操作，覆盖取拓印、送面和交还拓印，在本轮输出目录生成 `people.mp4`。录像需要支持 libx264 的 ffmpeg 和约 9 GB 临时空间，按每秒 60 步固定时间录制，无声。
- `build people` 导出独立 Apple 芯片 Mac 应用。检查签名、驾驶、两次启动、存读档、中英文切换和另一条留灯分支。验证使用临时存档。

## 本轮验证

2026-12-16，Godot 4.8，Apple M5 Pro，Metal。每版检查 660 个角色帧的可见边界，960 帧的路线记录匹配。移动、路口、剧情与存档及翻译检查共 1,523 项通过。首次成品对话回放在送面后中断，没有记录报错。用新测试目录重跑成品，送面、手动档、重启、留灯和中英切换通过。另录制 3,026 帧对话回放。自动检查无法判断表情是否自然或角色是否好看。

**性能待跟踪。** 另在 1920 × 1080 窗口、960 × 540 世界画面下，用同一成品跑三轮 `-- --bench-fine`。每轮 1,244 个帧间隔。第 95 百分位分别为 10.508、7.516、8.553 ms，最长分别为 1,012.511、111.112、1,007.547 ms。两轮有约一秒停顿。此前 v0.6 也出现过长帧，目前无法确定触发原因和人物改动的关系。后续应记录帧号、前后台状态及资源加载时刻，并在同一机器交替复测两版。
