# v0.6 视觉研究归档

[可玩版本](../../README.md)位于 `desktop/godot/`。这里保留用来做比较的 Godot 源码，方便复查当时看过的光照、视角和空间。试画的地标、室内陈设、网页里的建议和按脚本摆出的动作都不代表已实装的玩法。取舍见[设计纲要](../../../docs/design/presentation.md#美术方向与世界观)。

## 从仓库根目录还原

```sh
desktop/studies/v06/restore.sh
```

只需要 Bash、Git 和 tar，无窗口运行。脚本打印本次生成的 `desktop/build/studies.随机后缀/` 绝对路径。每次新建独立目录，不读写旧样片或玩家存档。每组的 `source/` 是还原后的完整 Godot 工程。

[还原脚本](restore.sh)从本地 Git 提取固定的 v0.6 [基线](../../godot/project.godot)（提交 `f9c9bf1`），再按下表应用每组的 `changes.patch` 和新增源码。需要保留该提交历史，只有下载的 ZIP 无法还原。后续正式工程改动不会改变基线。

| 目录 | 比较内容 | 基于 | 重放后可看 |
| --- | --- | --- | --- |
| `shore-light` | 街面亮暗、画面层次 | v0.6 | `stills/balance.png` |
| `old-shore` | 旧岸街景、光照、留白 | v0.6 | `Old-Shore.html`，内嵌上一组的对比图 |
| `world-style` | 地区画法、道路与镜头朝向 | old-shore | `Fun_G-world.html`、`views/world.png`。另用 old-shore 拍摄 `straight/player.png` |
| `court-study` | 原街道与错落的院落 | old-shore | `compare.png`，上为旧街，下为改动版 |
| `home-study` | 小屋开墙和独立室内 | old-shore | `shots/street.png`、`inside.png`、`drawer.png` |

## 重放主要机位

在有 Godot 4.8 和 Python 3 的 Mac 上运行。命令会自行还原到新目录、导入工程、逐组打开渲染窗口、生成 PNG 和两份离线对照页。不会打开浏览器。与[正式版测试](../../README.md#复现)使用同一个屏幕选择器和 `GODOT` 路径。下面的写法要求有独立且非主屏的内建屏幕。

```sh
FUN_G_BUILTIN_ONLY=1 desktop/studies/v06/replay.sh
```

[重放脚本](replay.sh)只生成定帧对照。保留的 `reel.gd`、`walk.gd`、`route.gd`、早期 shader 与录像页面用于追溯，默认不录视频。`court-study/compare.py` 依赖另行录制的 `walk.mp4` 和 `car.mp4`。不同硬件、字体和帧时序可能影响最终像素。

新增研究时，先把可复现的脚本放到独立目录。编译缓存、录像、导出包和大批截图放在 `desktop/build/`。研究成果进入正式版时，只移入已选中的改动，重跑移动、遮挡和存读档检查。
