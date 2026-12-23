# 场景工具

`godot/world/scenic/` 里是主游戏也在用的部分，这个文件夹只留起稿、出图和检查的工具。做法看[场景工作流 v2.0](../../../docs/art/scene-workflow.md)，成品例子看[修理铺](../greystone-garage/README.md)。

| 文件 | 干什么 |
| --- | --- |
| [new.sh](new.sh) | 用[模板](template/place/place.gd)起一个能直接跑的新场景 |
| [run.sh](run.sh) | 试玩、检查、出图、分步出图、录像、定镜头看动效、和标杆并排 |
| [stage.gd](stage.gd) | 试玩、出图、录像和走路检查。新场景的 `stage.gd` 继承它 |
| [scene.gd](../../godot/world/scenic/scene.gd) | 镜头、落日、像素合成、人物、走路，还有接主游戏的部分。新场景的 `place.gd` 继承它 |
| [plan.gd](../../godot/world/scenic/plan.gd) | 哪里能走、哪里能开车、地面多高。只有数字，检查时不用开窗 |
| [mesh.gd](../../godot/world/scenic/mesh.gd) | 基本构件：方块、梁、圆管、旋转体、轮胎、油桶、木箱、砖墙、石墙、瓦楞铁、平面剪影 |
| [walls.gd](../../godot/world/scenic/walls.gd) | 开门窗洞的整面墙、亮灯的窗、铁丝网 |
| [tones.gd](../../godot/world/scenic/tones.gd) | 调色板 |
| [wind.gd](../../godot/world/scenic/wind.gd) | 全场共用的一阵阵风，管吊着的、转的、会掀的东西 |
| [folk.gd](../../godot/world/scenic/folk.gd) | 镇民：给一串事情，按顺序反复做 |
| [folk/cut_folk.py](folk/cut_folk.py) | 把已有镇民图拆开，拼出干活和走路的几帧 |
| [birds.gd](../../godot/world/scenic/birds.gd) | 小鸟：起风、铁皮响或有人走近就飞，转一圈回来 |
| [sound.gd](../../godot/world/scenic/sound.gd)、[sound/](sound/README.md) | 环境声、脚步声和背景音乐。离得近就响，风停了跟着静下来。场景自己的声音写在 `noises()` 里，哪里是石板、哪里是沙地写在 `underfoot()` 里 |
| [flecks.gdshader](../../godot/world/scenic/flecks.gdshader) | 空中的尘粒、草屑和灯边的飞虫 |
| [pixel.gdshader](../../godot/world/scenic/pixel.gdshader) | 按材料画出砖、石、木纹、掉漆、锈迹和灰皮，带分步显示 |
| [compare.py](compare.py) | 和标杆截图并排，上排整屏，下排原尺寸，并量出亮和细碎的面积。裁哪一块用 `--here x,y --ref x,y` 指定 |

远景图由 [paint_far.py](../greystone-garage/art/paint_far.py) 画，成品在主游戏的 `world/places/garage/art/`，是从北街望向盐滩。

2026-12-22 从修理铺里拆出来。拆前拆后各出十张图，逐像素比较全部相同。用模板新起的房子也跑通了出图和走路检查。同日加上风、镇民和小动静，做法见[让场景活起来](../../../docs/art/scene-workflow.md#让场景活起来)。

2026-12-23 修理铺搬进主游戏，公共部分跟着搬到 `godot/world/scenic/`。只搬文件的那一步，搬前搬后各出四张图，逐像素相同。模板改过后重新起了一个毛坯，出图和走路检查都通过。
