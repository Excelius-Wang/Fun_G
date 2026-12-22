# Oldshore《旧岸》场景工厂最佳实践 v1.2

> **已归档（2026-12-22）。** 新场景按[场景工作流 v2.0](../art/scene-workflow.md)做。主游戏里的旧场景在重做前，仍按这一份维护。

[HD-2D 美术规范](../art-bible.md) · [工具链与模板](../../desktop/tools/scene-pipeline/README.md) · [建筑与街区](../art/architecture.md) · [光影与材质](../art/lighting.md) · [角色工厂 v2.2](../art/character-workflow.md) · [项目进度](../../PROJECT.md)

> **真 3D 骨架扛立体与阴影，2D AI → 2.5D 工具流扛废土细节与手绘质感，五道自动门禁守底线。**

本手册沉淀自 2026-12-21 至 12-22 在灰石镇与西岸货站完成的三轮实证：（1）水泵电机三路对照（原始 AI 3D GLB vs. 像素化 3D GLB vs. 路线 B 2.5D 法线像素片）；（2）`pack_prop_card.py` 零白边与内收 Sel-Out 升级；（3）西岸货站 `wall_patch` 墙面挂件与 **方案 3 整墙镂空蒙皮（`facade_skin`）** 同机位实测。目标是将单处新房间、城镇或遗迹的制作完全工业化，做到与角色工厂 v2.2 一样可复用、可复现、可控工时。

## 核心结论：为什么采用「真 3D 骨架 + 2D AI → 2.5D 像素工厂」

| 资产分层 | 制作方式 | 像素密度 | 引擎着色器 | 为什么这样分 |
| --- | --- | ---: | --- | --- |
| **建筑骨架、屋顶、碰撞、开放内景** | 代码参数化套件 [architecture_kit.gd](../../desktop/godot/world/kit/architecture_kit.gd) + `Parts` | 40 art px/m | `paint.gdshader` | 锁定 38° 正交镜头下保证真 3D 屋檐斜影、凹陷门窗阴影、人车遮挡挖空与毫米级碰撞 |
| **80% 常规建筑／废墟／货棚整墙与月台** | AI 0° 平光正立面 → [pack_prop_card.py](../../desktop/tools/pack_prop_card.py) `--mode facade_skin` | **40 art px/m** | `hd2d_facade.gdshader` | 连通暗腔泛洪自动镂空门窗洞口，贴在真 3D 镂空盒体上；兼得真 3D 进深与手绘废土肌理，单栋仅 ~30–65 KB |
| **建筑立面挂件（配电箱、告示架、徽记）** | AI 0° 平光正视图 → `pack_prop_card.py --mode wall_patch` | **52 art px/m** | `hd2d_facade.gdshader` | 柔和接触暗边 + 高浮雕平法线，紧贴 3D 墙体吃落日斜影与暮色暗部，无贴纸感 |
| **≤ 1.8m 地面独立道具与拾取物** | AI 38° 俯视概念图 → `pack_prop_card.py --mode prop` | **52 art px/m** | `hd2d_prop.gdshader` | 前景加权缩图 + 内收 Sel-Out 轮廓 + 无悬崖圆柱法线，单件仅 ~6–8 KB，与角色完全同源 |
| **远景不可绕行废墟剪影** | AI 概念图 → `pack_prop_card.py --mode ruin_backdrop` | 32～40 art px/m | `hd2d_facade.gdshader` | 低反差大气边缘，零 3D 建模成本 |
| **> 2m 大型曲面异形残骸（按需）** | MIT 许可 3D 模型（如 `TRELLIS`）减面 + 像素贴图 + 统一 V2 着色器 | 40～48 art px/m | `hd2d_light.gdshaderinc` | 仅用于需要多朝向复用与真实 3D 阴影的超大残骸；严禁未改材质直出，严禁限区许可权重入正式库 |

**保留边界**：核心开放式互动铺面（如灰石修理铺 2.48m 开放维修间、末班车面摊开放后厨，玩家直接看进屋里干活）保持 T-1 全 3D 开放内景，不用整墙贴皮覆盖内部。

## 复用工具链目录（与角色工厂对称）

| 组件 | 路径 | 职责 |
| --- | --- | --- |
| 2.5D 场景资产打包器 | [pack_prop_card.py](../../desktop/tools/pack_prop_card.py) | 支持 `prop` / `wall_patch` / `facade_skin` / `ruin_backdrop` 四模式与 `--manifest` 批量打包；内置 3 道图片硬门禁（`white_halo_px == 0`、`orphan_spikes == 0`、`S_med <= max_sat`） |
| 场景工厂手册与规格模板 | [desktop/tools/scene-pipeline/](../../desktop/tools/scene-pipeline/README.md) | 含标准提示词配方、像素换算公式、[`_template.json`](../../desktop/tools/scene-pipeline/specs/_template.json)、[`west_depot.json`](../../desktop/tools/scene-pipeline/specs/west_depot.json) 与一键验收脚本 [`verify_scene.sh`](../../desktop/tools/scene-pipeline/verify_scene.sh) |
| 地区预设与建筑套件 | [region_preset.gd](../../desktop/godot/world/kit/region_preset.gd) · [architecture_kit.gd](../../desktop/godot/world/kit/architecture_kit.gd) · [prop_card_kit.gd](../../desktop/godot/world/kit/prop_card_kit.gd) | 提供 `oldshore_arid` 三档废土衰败预设（`0.40 / 0.60 / 0.90`）、5 件参数化建筑基元，以及 `place_prop` / `place_wall_patch` / `place_facade_skin` 挂载接口 |
| 地图空间契约 | [world_map.gd](../../desktop/godot/world/world_map.gd) | 登记每张地图的 `yard`、`obstacles`、`water`、`vehicle_allowed`、`portals` 与 `containers`，供 `Travel`、`SaveStore v2` 与自动门禁共用 |
| 空间与翻译硬门禁 | [scene_checks.gd](../../desktop/tools/scene_checks.gd) | 无窗口校验出生点通畅、出入口双向防软锁、容器唯一可达、中英翻译全覆盖与建造器零报错实例化 |

## 复用工作流：6 步做出一处新建筑或新地图

1. **定空间契约（`world_map.gd` + `cargo_ledger.gd`）**
   - 先敲定地图 `id`、边界、建筑碰撞盒（宽 × 高 × 深）、出入口（标明是否通车）和容器库存。
2. **出平光 2D 概念原稿（存本地忽略目录 `${OLDSHORE_RAW_ART_DIR}`）**
   - `facade_skin` 必须要求 **0° 纯正交平光立视图（无透视、无屋顶天空、无斜射强阴影）**，并在 3D 凹槽位置留深色矩形窗／门洞。
   - `wall_patch` 必须要求 **0° 纯正交正面、平铺 `#E8E8E8` 纯灰底、零投射阴影**。
   - `prop` 必须要求 **38° 俯视 3/4 视角、紧凑实体剪影无细碎悬线、平铺 `#E8E8E8` 纯灰底、零地面阴影**。
3. **填规格清单（`desktop/tools/scene-pipeline/specs/<map>.json`）**
   - 按统一公式填像素宽：`prop / wall_patch` 用 `米 × 52`，`facade_skin` 用 `米 × 40`；窗门镂空填 `cutouts: [[u0, v0, u1, v1, 52]]`（从中心连通泛洪挖空暗腔，自动保留过梁与破损卷帘）。
4. **一键打包过像素门禁**
   - 运行 `OLDSHORE_RAW_ART_DIR=... python3 desktop/tools/pack_prop_card.py --manifest desktop/tools/scene-pipeline/specs/<map>.json`。
   - 打包器自动剥离棚拍白边、纯前景量化、内收 Sel-Out / 柔和暗边、外延补齐无悬崖法线，并在 `white_halo_px > 0`、`orphan_spikes > 0` 或 `S_med > 0.54` 时直接报错拦截。
5. **在地图脚本组合真 3D 骨架 + 2.5D 皮肤与道具（`world/maps/<map>_stage.gd`）**
   - 先用 `ArchKit` 搭好后退 `0.6～0.7m` 的 3D 镂空墙壳、凹陷窗内腔／斜木板和 3D 破损屋顶；
   - 再调用 `PropKit.place_facade_skin`（贴在墙前 `+0.02m`）、`PropKit.place_wall_patch`（贴在立面皮前 `+0.04m`）和 `PropKit.place_prop`（地面道具与可拾取物品，绑定 `item_nodes` 随拾取显隐）。
   - 补齐 `desktop/godot/i18n/{zh_CN,en}.po` 双语键。
6. **一键验收与同机位视觉复核**
   - 运行 `desktop/tools/scene-pipeline/verify_scene.sh --visual`（自动跑全量 `macos.sh test` 与 Lavapipe Mobile 实渲染），核对亮部中位饱和度落在 V2 目标带（约 `0.35～0.48`）、无白边、无文字溢出，最后交由 Mac 实机做 Metal 60fps 与手感终审。

## 实测复用数据（2026-12-21～22）

| 地图 / 建筑 | 方式 | 场景脚本行数 | 资产体积 | 饱和度与门禁 |
| --- | --- | ---: | ---: | --- |
| 灰石镇北街与南街（`greystone`） | 早期逐项手写（8 个脚本） | ~1,800 行 | 基线 | 1,525 项既有检查全绿 |
| 灰石修理铺内间（`garage_room`） | Scene Factory 套件 | **106 行** | 复用既有道具卡 | `LIT S_med=0.360`；全绿 |
| 西岸货站车行货场（`west_depot`） | Scene Factory v1.2（3D 镂空骨架 + 2 栋 `facade_skin` + 2 件 `wall_patch` + 2 件英雄 `prop`） | **~150 行** | 全部新增无损图合计 **< 280 KB** | `LIT S_med=0.351`，`white_halo_px=0`，`orphan_spikes=0`；1,753 项检查全绿 |

**待 Mac 实机复核项**：上述所有新空间与 2.5D 蒙皮资产均已在 Linux 开发机通过全部无窗口自动化门禁与 Lavapipe Mobile 实渲染验图，正式 Metal 着色细节、60fps 帧率与实际试玩手感待 Mac 实机拉取验收。
