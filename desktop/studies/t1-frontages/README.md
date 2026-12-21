# Greystone 灰石镇北街 · T-1 店铺进深检查

## 方案 C 北街复建

2026-12-21 在 Linux 上用 Godot 4.8 对照同一工作区改造前的 T-1。街区父节点继续按 1.14 倍拉高，镜头为水平 0°、俯角 38° 的正交投影。两处街隙和三家店的建模沿用原有通行数据。招牌保留四个翻译键，修理铺的铁板和字共用一个倾斜变换。外墙在 [Parts](../../godot/world/parts.gd) 中用 UV2 高度的负号标记，着色器仍用绝对高度估算材料纹理强度。工作台面和仪表不带室外标记。

在仓库根目录重建枯草并复测。旧花箱和垂藤的贴图与导入设置已转存到 [legacy](legacy/)。

```bash
python3 desktop/tools/build_t1_organic_assets.py
desktop/tools/macos.sh test
godot --headless --path desktop/godot --script ../studies/t1-frontages/review.gd -- desktop/build/plan-c-compare/recess
```

本次沙箱禁止创建本地监听套接字，默认导入检查会在测试前退出。实际复测在上面两条 Godot 验收命令之前设置以下环境，日志和编辑器缓存均在构建目录内。

```bash
out="$PWD/desktop/build/plan-c-compare"
export XDG_DATA_HOME="$out/runtime/data" XDG_CACHE_HOME="$out/runtime/cache"
export XDG_CONFIG_HOME="$out/runtime/config" FUN_G_OFFLINE_IMPORT=1
mkdir -p "$XDG_DATA_HOME" "$XDG_CACHE_HOME" "$XDG_CONFIG_HOME"
```

离线开关只影响 `test` 的导入准备。Godot 以恢复模式执行导入。完成扫描和编辑器布局后，若只有一次 Unix 本地监听失败，脚本报告该问题，保留 `desktop/build/people/import.log` 原文，再无窗口启动主场景核对资源。其他报错仍会终止检查。三套测试的调用、日志检查和通过条件与原版一致。使用本次日志和八组变体检查过该分支，包括脚本、着色器、资源错误及重复或不完整的监听报错。

| 自测 | 本轮结果 |
| --- | --- |
| 移动、路口、剧情 | 分别为 152、864、509 项，共 1,525 项零失败 |
| 射线与窗口 | 改造前后相同。维修间 2.480 m，办公室门 0.350 m，三根窗中梃各 0.317 m，六组各 9/9 可见。后厨 1.945 m，面摊门 0.320 m，泵房门 0.360 m，中控窗横档 0.288 m，玻璃 0.450 m。后厨和横档各比标称值低 0.001 m，保留原几何与容差 |
| 街隙和植被 | 堤顶及设施最高 1.2303 m，路沿含垫板最高 0.0715 m。5 丛枯草各按 40 px/m 绘制，3 缕蒸汽与堤灯存在。两张底色各 7 种不透明色，透明度只有 0 和 255。4 张 PNG 与导入缓存校验一致 |
| 状态回放 | 按下方 `walk.gd` 的 check、reload 和 `--tour` 路径实测，送面、中英切换、跨进程读回、留灯与驾驶检查通过。Linux 字体命中 WenQuanYi Zen Hei |

`desktop/build/plan-c-compare/recess/` 输出整段 `north.png` 及三家店、残堤和公路局部图。几何图只显示网格、部分材质和静态道具，省略字形、人物、地面着色、实时灯光和后处理。本机虚拟显示无法建立连接，尚未取得方案 C 运行截图。Mac 验收沿用[实机复现](../../README.md#复现)与原路线，复查门牌字形和暖窗、巴士车顶与钟楼遮挡、盐痕和积砂强度、路沿缺口是否误导通行、水洼反光与帧间隔。实机画质、性能、打包及用户验收均待验证。

## 改造前的 T-1 记录

2026-12-21，Godot 4.8。沿用水平 0°、俯角 38° 的正交镜头，徒步宽度 24.8 米，世界视口 2560 × 1440。建筑按原有局部坐标制作，纵向继续由街区父节点放大 1.14 倍。保留原有碰撞、任务位置与灯光。店内只供观察，未增加可进入区域。美术验收待实机试玩。

| 场景 | 实际网格的射线检查 | 仍需看 Metal 的位置 |
| --- | --- | --- |
| Greystone Garage 灰石修理铺 | 开口到后墙 2.48 米，办公室门退后 0.35 米。旧楼西柱东缘在修理铺局部 x ≈ −3.324，四根窗柱中心从 −3.235 排到 −1.285，间距 0.65 米。各扇上窗左右各取 9 点，54/54 可见 | 开场看条纹篷、窗台花箱和暖窗，走近 Mack 麦克时看吊灯、扳手和轮胎能否分开 |
| Last Bus Noodles 末班车面摊 | 结构墙退后 1.99 米，贴砖表面退后约 1.95 米，木门 0.32 米 | 从修理铺跑到柜台，检查六片门帘下方的锅沿、汤勺、两只任务碗和留灯 |
| Water Station 配水站 | 窗玻璃退后 0.45 米，钢门 0.36 米 | 透过窗看表针和控制杆，检查阀轮与 Finn 芬恩、值班桌及送到的饭盒是否重叠。横移时看屋面细肋闪烁和浅水反射 |

[检查脚本](review.gd)直接读场景生成的三角网格，用同角度的正交深度图检查上窗。射线距离从立面向内量到指定点的首个表面。局部检查图显示几何、指定的纹理、静止植被与街边道具，使用简化明暗，省略文字、角色、玻璃混合、实时灯光和后处理。图中的空招牌和灰底属于检查模式。

## 运行文件

- [garage.gd](../../godot/world/garage.gd)、[frontages.gd](../../godot/world/frontages.gd) 分别生成修理铺和另外两家店。[shop_details.gd](../../godot/world/shop_details.gd) 共用门框和铁皮屋面。[parts.gd](../../godot/world/parts.gd) 在不透明顶点颜色的 alpha 通道保存材质编号，UV 单位为米。
- [showcase.gd](../../godot/world/showcase.gd) 保留钟面与街边道具接口。[legacy](legacy/) 归档原来三套立面、两套屋顶、条纹篷及导入设置，均移出运行资源目录。旧版 S-1 道具脚本会另写旧水站图，本轮重建无需调用。
- [build_arch_textures.py](../../tools/build_arch_textures.py) 使用固定随机种子、有限色阶和跨边界绘制，独立高度场生成法线。[pack_showcase_facades.py](../../tools/pack_showcase_facades.py) 直接绘制 66 × 66 钟面及其法线和发光图。两者只需 Python、NumPy 与 Pillow。
- [paint.gdshader](../../godot/shaders/paint.gdshader) 和 [basin.gdshader](../../godot/shaders/basin.gdshader) 以 3.2 米重复一张 128 × 128 图，得到每米 40 个美术像素。六张底色图各用 13–15 色，钟面含透明色共 25 色。15 张 PNG 重建校验值一致，导入为无损、关闭 mipmap。

按每对水平相邻像素的 RGB 三通道绝对差均值，取整张底色图的第 95 百分位，单位为 8 位通道值。该指标只衡量局部反差。

| 材质 | 旧版 | 本轮 |
| --- | ---: | ---: |
| 柏油 | 0.0 | 23.3 |
| 步道 | 17.3 | 43.0 |
| 混凝土 | 25.3 | 51.3 |
| 砖 | 43.7 | 61.7 |
| 铁皮 | 45.0 | 59.0 |
| 木材 | 0.0 | 39.0 |

## 复现

在仓库根目录运行。输出使用独立的 `desktop/build/recess/`，基础测试仍写 `desktop/build/people/`。原始对照保存在 `desktop/build/t1-check/` 和 `desktop/build/t1-video/`。

```bash
export GODOT="$HOME/Applications/FunG-tools/Godot-4.8.app/Contents/MacOS/Godot"
/opt/homebrew/bin/python3.12 desktop/tools/build_arch_textures.py
/opt/homebrew/bin/python3.12 desktop/tools/pack_showcase_facades.py
desktop/tools/macos.sh test
out="$PWD/desktop/build/recess"
"$GODOT" --headless --path desktop/godot --script "$PWD/desktop/studies/t1-frontages/review.gd" -- "$out"
slots="$(mktemp -d "$out/walk.XXXXXX")"
for phase in check reload; do
  "$GODOT" --headless --text-driver Dummy --path desktop/godot --fixed-fps 60 --quit-after 2200 \
    --script "$PWD/desktop/studies/t1-frontages/walk.gd" -- "$slots" "$phase"
done
"$GODOT" --headless --text-driver Dummy --path desktop/godot --fixed-fps 60 --quit-after 1450 -- --tour
```

- `macos.sh test` 导入成功，移动 152、路口 864、剧情 509 项，合计 1,525 项零失败。五个场景脚本通过 `--check-only`，主场景启动通过。Godot 无窗口渲染器解析两份着色器分别得到 10 和 13 个参数。几何检查零失败。
- [walk.gd](walk.gd) 复用工程按键回放，用相机、四盏店灯和两种语言的招牌文本检查替代截屏。送面、跨进程读回、恢复书签、留灯分支分别通过。驾驶 `--tour` 通过水洼、倒车、转向、碰墙后驶离与安全落点检查。固定步进不计作帧率实测。
- 本次沙箱限制了系统证书和字体读取。测试用临时 HOME，Godot 编辑器和测试项目临时指定系统证书包 `/etc/ssl/cert.pem`，运行后移除项目覆盖文件。原生字体加载报错，主场景及按键验证使用 Dummy 文本驱动，未验证字形排版。
- 沙箱内 Metal 设备列表为空，系统默认设备为 nil，离屏程序未产出画面。无法确认独立非主屏内屏，全程无窗口。待按[桌面版复现步骤](../../README.md#复现)使用 `FUN_G_BUILTIN_ONLY=1 desktop/tools/macos.sh proof` 或项目离屏 Metal 程序完成原版 `--town-check` 和 `--town-reload` 截图。未验证 60 fps 录像、实机性能和打包。
