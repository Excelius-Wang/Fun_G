# 场景工具

做法看[场景工作流 v2.0](../../../docs/art/scene-workflow.md)，成品例子看[修理铺](../greystone-garage/README.md)。

| 文件 | 干什么 |
| --- | --- |
| [new.sh](new.sh) | 用[模板](template/set/building.gd)起一个能直接跑的新场景 |
| [run.sh](run.sh) | 试玩、检查、出图、分步出图、录像、定镜头看动效、和标杆并排 |
| [stage.gd](stage.gd) | 镜头、落日、像素合成、人物、走路、出图。新场景继承它 |
| [kit/mesh.gd](kit/mesh.gd) | 基本构件：方块、梁、圆管、旋转体、轮胎、油桶、木箱、砖墙、石墙、瓦楞铁、平面剪影 |
| [kit/walls.gd](kit/walls.gd) | 开门窗洞的整面墙、亮灯的窗、铁丝网 |
| [kit/tones.gd](kit/tones.gd) | 调色板 |
| [kit/wind.gd](kit/wind.gd) | 全场共用的一阵阵风，管吊着的、转的、会掀的东西 |
| [kit/folk.gd](kit/folk.gd) | 镇民：给一串事情，按顺序反复做 |
| [folk/cut_folk.py](folk/cut_folk.py) | 把已有镇民图拆开，拼出干活和走路的几帧 |
| [kit/birds.gd](kit/birds.gd) | 小鸟：起风、铁皮响或有人走近就飞，转一圈回来 |
| [kit/sound.gd](kit/sound.gd)、[sound/](sound/README.md) | 环境声、脚步声和背景音乐。离得近就响，风停了跟着静下来。场景自己的声音写在 `noises()` 里，哪里是石板、哪里是沙地写在 `underfoot()` 里 |
| [kit/flecks.gdshader](kit/flecks.gdshader) | 空中的尘粒、草屑和灯边的飞虫 |
| [kit/pixel.gdshader](kit/pixel.gdshader) | 按材料画出砖、石、木纹、掉漆、锈迹和灰皮，带分步显示 |
| [compare.py](compare.py) | 和标杆截图并排，上排整屏，下排原尺寸，并量出亮和细碎的面积。裁哪一块用 `--here x,y --ref x,y` 指定 |

远景图在修理铺的 [art/](../greystone-garage/art/paint_far.py) 里，画的是从北街望向盐滩。

2026-12-22 从修理铺里拆出来。拆前拆后各出十张图，逐像素比较全部相同。用模板新起的房子也跑通了出图和走路检查。同日加上风、镇民和小动静，做法见[让场景活起来](../../../docs/art/scene-workflow.md#让场景活起来)。
