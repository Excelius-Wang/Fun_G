# 场景工具

做法看[场景工作流 v2.0](../../../docs/art/scene-workflow.md)，成品例子看[修理铺](../greystone-garage/README.md)。

| 文件 | 干什么 |
| --- | --- |
| [new.sh](new.sh) | 用[模板](template/set/building.gd)起一个能直接跑的新场景 |
| [run.sh](run.sh) | 试玩、检查、出图、分步出图、录像、并排比较 |
| [stage.gd](stage.gd) | 镜头、落日、像素合成、人物、走路、出图。新场景继承它 |
| [kit/mesh.gd](kit/mesh.gd) | 基本构件：方块、梁、圆管、旋转体、轮胎、油桶、木箱、砖墙、石墙、瓦楞铁、平面剪影 |
| [kit/walls.gd](kit/walls.gd) | 开门窗洞的整面墙、亮灯的窗、铁丝网 |
| [kit/tones.gd](kit/tones.gd) | 调色板 |
| [kit/pixel.gdshader](kit/pixel.gdshader) | 按材料画出砖、石、木纹、掉漆、锈迹和灰皮，带分步显示 |
| [compare.py](compare.py) | 和早期版本并排。默认裁修理铺的位置，别的楼用 `--early x,y --here x,y` 指定 |

远景图在修理铺的 [art/](../greystone-garage/art/paint_far.py) 里，画的是从北街望向盐滩。

2026-12-22 从修理铺里拆出来。拆前拆后各出十张图，逐像素比较全部相同。用模板新起的房子也跑通了出图和走路检查。
