# Oldshore《旧岸》HD-2D 制作中哪些成果值得复用

**研究提案，已做局部试验。** 对照[现行美术规范](../art-bible.md)与[工程现状](../technical-design.md)。已在独立的 Last Bus Noodles 末班车面摊样片中试用 Kenney 图块、Pixelorama 分层导出及两段开源着色器。[看街景对照](../../desktop/previews/reuse-street/index.html)或[查制作记录与来源](../../desktop/studies/reuse-street/README.md)。随后另做了 [LPC 角色同帧对照](../../desktop/previews/cast-call/index.html)。主角定稿、跨地点复用和节省工时仍待验证。

[二维角色素材候选](character-sources.md)另列 LPC 试镜后筛选的免费与付费素材、作者动图、改造范围和购买建议。

## 现有工程复用了什么

**结论。** 先找能直接解决当前问题的现成资源，再决定改造、借鉴或自制。优先复用工作中反复出现的部分，尤其是像素编辑与导出、基础图块、地表铺设、动作分层。保留能识别《旧岸》的角色、美术取舍和地点故事。这样也符合[设计原则](../design/principles.md#长期遵循的五条原则)中减少重复工作、优先打磨核心体验的要求。

- **已有复用。** [离屏测试引擎](../../desktop/studies/greystone-dusk/engine/build.sh)基于 Godot 上游源码打补丁。早期还在[已结束的三维路线](art-history.md#已结束的三维试验)中使用过现成的人体与动作。两类经验都值得保留，不重启建模。
- **最值得改变的环节。** [桌面原型资源说明](../../desktop/README.md#资源及边界)列明街景、人物、车辆、地表及材质主要由项目代码构建。[人物稿](../../desktop/godot/actors/scavenger.gd)用脚本生成姿势，[路面](../../desktop/godot/shaders/basin.gdshader#L22-L60)在同一段逻辑里处理街道位置、磨损、标线与砂石。这样易于复现，但改一块补丁的形状或一条衣褶也常要改代码。建议让可编辑的画稿和分层图块承担造型，让代码控制状态、接触、遮挡和光照。
- **已做好的部分继续用。** [人车移动、道路与存档](../technical-design.md#v06-目前怎么运行)互有依赖。整套换成另一个 RPG 模板，要重新验证车宽、过弯、上下车与回档位置。先保留这些行为，单独换一个视觉部件，便于判断收益。

## 能直接改什么

**街道先试一小块。** Kenney 在 [Roguelike Modern City](https://opengameart.org/content/roguelike-modern-city-pack) 发布页列出 1,036 个图块，含道路、不同标线、停车区、建筑和细部。标注 CC0，作者说明署名可选。建议从停车标线和路面接缝开始，沿用 Greystone 灰石镇现有车道宽度，校正投影，重画褪色、修补和盐迹。若整片图块放大后与车轮颗粒差距太大，保留组合方式，按目标尺寸重画。

**角色先借动作与分层。** 本轮从 [LPC 角色生成器](https://liberatedpixelcup.github.io/Universal-LPC-Spritesheet-Character-Generator/)取了 20 个部件的四向待机、行走和奔跑素材，按[逐件来源](../../desktop/studies/cast-call/CREDITS.csv)保留署名。实机对照显示，原比例偏圆短，调整比例后也需要单独处理面部和工衣。建议先借用动作分层，按 Cal Mercer 卡尔·默瑟的体格、职业和动作习惯重绘。[试镜记录](../../desktop/studies/cast-call/README.md)保留了步频计算和未解决的脚底滑移风险。

角色各层许可有差别。上述男体列有 OGA-BY 3.0、CC BY-SA 3.0、GPL 3.0，马尾两层只列后两种。若直接改图，按[项目说明](https://github.com/LiberatedPixelCup/Universal-LPC-Spritesheet-Character-Generator#licensing-and-attribution-credits)导出选用部件的署名表，逐件核对所选许可、修改记录和发布条件。不能给整个人物套用男体的许可。

## 哪些工具能替我们省事

[Pixelorama](https://github.com/Orama-Interactive/Pixelorama#readme)提供逐层逐帧时间轴、洋葱皮、帧标签、图集及命令行导出。建议把身体、近侧手臂、马尾前后层和衣摆保留为独立图层，先试调整一次步幅并重新导出。Godot 中仍需检查脚底锚点、转向和阴影。这条路径有利于保留可编辑画稿和自动导出的能力。编辑器采用 [MIT 许可](https://github.com/Orama-Interactive/Pixelorama/blob/master/LICENSE)，分发其软件副本或实质部分须保留声明，导入的美术仍按各自许可管理。

## 两个能直接读源码的 Godot 项目

对照 [Godot 4.8 Mobile 的现状](../technical-design.md#当前先验证灰石镇整景)。以下是逐文件阅读后的判断。尚未在本机载入上游工程或验证性能。

### 第一优先，试一段可以手工控制分布的路面

[Jeff Studio Scene](https://github.com/jeffstudio-dev/jeff-studio-scene/blob/31623b7810e4eb37fbeea05dc046a257616538ca/README.md) 是 HD-2D 编辑器插件。作者列出的验证环境为 Godot 4.7.2 的 Compatibility 与 Forward+。代码采用 [MIT](https://github.com/jeffstudio-dev/jeff-studio-scene/blob/31623b7810e4eb37fbeea05dc046a257616538ca/addons/hd2d_scene_tools/LICENSE)，[第三方组件和纹理](https://github.com/jeffstudio-dev/jeff-studio-scene/blob/31623b7810e4eb37fbeea05dc046a257616538ca/THIRD_PARTY_NOTICES.md)另列来源。只评估需要的代码，保留版权与许可声明。暂不引入整套插件、建筑生成器、天空资源和天气。

- [分层地表](https://github.com/jeffstudio-dev/jeff-studio-scene/blob/31623b7810e4eb37fbeea05dc046a257616538ca/addons/hd2d_scene_tools/shaders/layered_ground.gdshader#L21-L36)按控制图的颜色通道依次混合地表贴图。我们可沿用旧岸自己画的道路范围，只把沙土覆盖、盐边和维修补丁的位置交给可编辑的图。画师可以把砂砾从脚下挪到路肩，不必改整条路的噪声参数。示例中的绿色调、重复尺度、云影和湿润效果不照搬。
- [人物遮挡](https://github.com/jeffstudio-dev/jeff-studio-scene/blob/31623b7810e4eb37fbeea05dc046a257616538ca/addons/hd2d_scene_tools/shaders/character_upright.gdshader#L10-L58)分开处理人物的画面轮廓和深度，包含正交相机分支。现有[人物位置补偿](../../desktop/godot/world/stage.gd#L187-L191)沿镜头方向移动整个人物平面。若薄墙、店檐仍切进头发，可单独对照深度算法。先核对人物与墙的接触数据，不能同时叠两套偏移。

### 第二优先，研究人物被遮住时该显示什么

[Whisperwood Travelers 森语旅人](https://github.com/Return7-T/whisperwood-travelers/blob/4ced7dd5d718f4f9998b697e700cb65f76b3debd/README.md)有城镇、室内、队伍移动和回合战斗。项目同用 Godot 4.8，但其[桌面配置](https://github.com/Return7-T/whisperwood-travelers/blob/4ced7dd5d718f4f9998b697e700cb65f76b3debd/godot_project/project.godot#L8-L22)与[透视镜头](https://github.com/Return7-T/whisperwood-travelers/blob/4ced7dd5d718f4f9998b697e700cb65f76b3debd/godot_project/scripts/core/hd2d_camera_rig.gd#L38-L46)有别于《旧岸》的 Mobile 渲染和 38° 正交镜头。

[队伍控制器](https://github.com/Return7-T/whisperwood-travelers/blob/4ced7dd5d718f4f9998b697e700cb65f76b3debd/godot_project/scripts/exploration/party_controller.gd#L81-L117)给角色附加轮廓，并随当前动画帧更新。[着色器](https://github.com/Return7-T/whisperwood-travelers/blob/4ced7dd5d718f4f9998b697e700cb65f76b3debd/godot_project/shaders/occluded_silhouette.gdshader)比较场景深度，仅让被遮住的部分显出剪影。适合比较“淡出局部屋顶”与“墙后显示人物轮廓”。若人物轮廓让玩家误认墙体可穿过，保留现有屋顶淡出。注意匹配两边人物朝向相机的方式。

[作者分开标注了代码和素材](https://github.com/Return7-T/whisperwood-travelers/blob/4ced7dd5d718f4f9998b697e700cb65f76b3debd/README.md#代码和素材许可)。代码为 MIT，部分角色美术为 CC BY-NC-SA 4.0，其余素材另有说明。这里仅研究代码，不把上游美术、语音和配乐纳入正式资产。

## 如何判断究竟省不省工

**同一段路，三个版本。** 选 Greystone Garage 灰石修理铺到 Last Bus Noodles 末班车面摊的路肩，保留原路宽和碰撞。甲为当前版。乙只把一小段标线、接缝换成适配过的开放图块。丙在乙的基础上加入控制图决定砂土和磨损分布。这样能分别判断现成素材与新代码的价值。人物遮挡另测，不同时改光、车、镜头和人物。

1. **先看玩家能否更好地找路。** 按[统一路线](../art-bible.md#建议的试玩检查项)检查空景和人车同框。正常距离能否分清停车位置、通行边界，移动时是否出现闪动、图案重复或比例不合。改图不增加额外操作。
2. **再改一次。** 用同样方法重做 Water Station 配水站的一段路肩。记录查找与来源核对、首次导入、重画、接入、复测、二次修改的工时。同步记录同机帧耗时和问题。原版过去耗费的时间不能算成今后能省下的钱。
3. **按余下工作量算。** 令 F 为一次性接入与维护准备工时，R 为复用后每处制作及复测工时，S 为按现有办法达到同一质量的每处工时，N 为计划复用次数。比较 F + N × R 与 N × S。只有同等质量下 R < S，才可能在 N > F ÷ (S − R) 时收回前期投入。数据还没有实测。若换色、修投影与重画所需的时间已经接近重做，保留工具和方法，放弃这套成品图。

完整路线和第二处路肩仍为建议。独立样片未改动已确认的制作规范、正式地图、游戏工程和资产。
