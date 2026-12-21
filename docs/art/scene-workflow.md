# Oldshore《旧岸》场景工厂最佳实践 v1.0

[HD-2D 美术规范](../art-bible.md) · [建筑与街区](architecture.md) · [光影与材质](lighting.md) · [角色工厂 v2.2](character-workflow.md) · [项目进度](../../PROJECT.md)

> **一套底景骨架，三档废土衰败，五道自动门禁，让每一处新房间与遗迹像灰石镇一样稳、快、可复现。**

本手册沉淀于 **2026-12-21** 的灰石镇方案 C ＋ V2 色彩校准、Stage 1 单件道具实测 A/B 对照，以及 `v0.7` 首两处新空间（**灰石修理铺内间 `garage_room`** 与 **西岸货站 `west_depot`**）的实战验证。目标是把「手写一套灰石镇耗费上千行孤立代码」的作坊方式，收敛为可复用到北岸乃至全大陆的**三层混合场景管线（Scene Factory v1.0）**。

## 为什么不用开源 AI 3D 直接铺整张场景

从第一性原理出发，游戏场景资产同时承载四件事：碰撞与通行可读性、40 px/m 统一像素密度、V2 统一定光与阴影投射，以及后续可维护的局部状态切换（拾取物件、修好水泵、留灯）。

2026-12-21 在灰石镇北街做了同机位三路对照试验（对象为西岸货站工业水泵电机，分别对比原始 AI 3D GLB、像素量化 3D GLB 与 38° 2.5D 法线像素片）：

| 路线 | 体积 | 实测画面与融合表现 | 结论与适用边界 |
| --- | ---: | --- | --- |
| 原始 AI 3D GLB（未改材质） | ~4.0 MB | **失败。** 主工程不设全局环境光，依赖 `hd2d_light.gdshaderinc` 半球环境注入，默认 PBR 材质直接塌成纯黑剪影。 | **严禁**把未经着色器与贴图改造的 AI 3D 模型直接拖入场景。 |
| 路线 A：减面 3D GLB ＋ 量化像素贴图 ＋ 统一 V2 着色器 | ~4.0 MB（贴图 160px） | 具备真实 3D 投射阴影与任意朝向旋转；但在 `1m` 小道具近景下，多边形抗锯齿边缘缺少像素阶梯与 `#19172B` 轮廓，与 `hd2d_actor.gd` 同屏有轻微 3D 拼接感。 | 仅用于 **> 2 米的大型异形地标与残骸**（脱轨车厢、倾倒吊车、搁浅拖船、大型雷达），且**商用正式资产必须使用 MIT 许可模型（如 `TRELLIS`）或自建模型，不得采用限区许可权重**。 |
| 路线 B：38° 2.5D 法线像素片（`hd2d_prop.gdshader`） | **~6.8 KB**（54×40 px） | **胜出。** `52 art px/m` 颗粒、1 像素 `#19172B` 描边、圆柱法线受光与暮色暗部阴影与卡尔、米娜、麦克、半履带车融为一体；可直接从原创概念图生成，零第三方 3D 权重许可风险。 | **中小型英雄道具与拾取物（≤ 1.8 米）默认主力方案**：电机、工具箱、油桶、改造核心、摊位器物、路牌柱。 |

## 三层混合架构（80 / 15 / 5 分工）

每张新地图均由同一套[地图空间契约](../../desktop/godot/world/world_map.gd)（`WorldMap`）驱动，视觉层按体量分三层分工：

1. **80% 架构与通行骨架：参数化 GDScript 3D 套件（`desktop/godot/world/kit/`）**
   - 负责建筑墙体、凹陷门窗、波纹铁皮屋顶、室内工作台、防撞墩、护栏、铁轨枕木与差异化风化招牌。
   - 直接复用 `Parts`（`paint.gdshader`、`40 px/m` 世界米制 UV、`Finish` 材质标签），与 `WorldMap.obstacles` 保持毫米级对齐，天然零浮空、零穿墙。
2. **15% 中小型英雄道具与可拾取物件：路线 B 2.5D 法线像素片（`prop_card_kit.gd`）**
   - 统一通过 `Showcase.make_prop_sprite`（`hd2d_prop.gdshader` ＋ `hd2d_contact_shadow.gdshader`）落地，垂直投影按 `1 / cos(38°)` 补偿。
   - 与 `CargoLedger` 容器项一一绑定：玩家取走电机或零件后，实景道具即时隐去；读回取物前的手动书签时自动恢复。
3. **5% 超大异形地标与载具残骸：路线 A 像素化统一着色 3D 网格（按需）**
   - 当单一曲面残骸超过 2 米且需要真实 3D 投射阴影与多朝向复用时启用，强制套用 `hd2d_light.gdshaderinc` 统一光照并量化贴图至 16～20 色无抖动最近邻。

## 核心套件清单

| 模块 | 文件路径 | 作用 |
| --- | --- | --- |
| 地区视觉预设 | [region_preset.gd](../../desktop/godot/world/kit/region_preset.gd) | 固化 `oldshore_arid` 调色板与 V2 校准暖灯／地面生成；内置三档衰败度：`0.40` 活聚落、`0.60` 镇郊边缘、`0.90` 荒废遗迹。 |
| 五件参数化建筑套件 | [architecture_kit.gd](../../desktop/godot/world/kit/architecture_kit.gd) | `wall_bay`（断墙与裸露钢筋）、`recessed_opening`（≥0.25m 真凹陷门窗与破损木板）、`corrugated_roof`（修补铁皮或坍塌露椽顶）、`highway_debris`（防撞墩、W 型护栏、枕木铁轨、碎砖、管堆、木箱）、`weathered_sign`（锈搪瓷、木板、混凝土喷字、立柱铁牌 4 类不重样招牌）。 |
| 2.5D 道具与入口标注 | [prop_card_kit.gd](../../desktop/godot/world/kit/prop_card_kit.gd) · [pack_prop_card.py](../../desktop/tools/pack_prop_card.py) | `pack_prop_card.py` 将原创概念图自动转为零白边、内收 Sel-Out 轮廓且法线边缘零尖峰的 `52 art px/m` 道具卡（硬门禁 `white_halo_px == 0`、`orphan_spikes == 0`），由 `prop_card_kit.gd` 落地摆放。 |
| 地图空间契约 | [world_map.gd](../../desktop/godot/world/world_map.gd) | 单一真相源：登记每张图的 `yard`、`obstacles`、`water`、`vehicle_allowed`、`portals` 与 `containers`，供 `Travel`、`SaveStore v2`、场景建造器与自动门禁共享。 |

## 新建一张地图的 5 步标准流程

1. **先写空间契约（`world_map.gd`）**：定好地图 `id`、边界、碰撞块、出入口（标注 `allow_vehicle` 与目标落点）与容器位置。
2. **登记容器与物品（`cargo_ledger.gd`）**：给容器配唯一 `id` 与初始库存；需要新道具卡时按路线 B 产出 `prop_<name>.png` 与 `prop_<name>_normal.png`。
3. **用套件拼装场景（`world/maps/<map>_stage.gd`）**：选定地区预设与衰败度，按 `WorldMap.obstacles` 坐标调用 `ArchKit` 与 `PropKit`，返回 `{root, road?, item_nodes}` 并挂入 `stage.gd`。
4. **补齐双语文本（`i18n/zh_CN.po`、`en.po`）**：登记地图名、出入口提示、容器名、招牌字与新物品名。
5. **通过 5 道自动化门禁与视觉验图**：
   - 无窗口运行 `desktop/tools/macos.sh test`，必须全绿通过 `scene_checks.gd`（门禁 1～4：出生点通畅、出入口双向防软锁、容器可达与唯一性、中英翻译全覆盖、建造器零报错实例化）。
   - 在开发机用 Lavapipe Mobile（或 Mac Metal）跑 `desktop/tools/capture_v07_tour.gd`，核查空景／带人画面、V2 饱和度区间、道具拾取显隐与中英界面零溢出。

## 首批实战复用数据（2026-12-21 实测）

| 地图 | 建造方式 | 场景脚本行数 | 套件复用率 | 衰败档位 | 自动化检查 |
| --- | --- | ---: | --- | --- | --- |
| 灰石镇北街与南街（`greystone`） | 早期逐项手写（8 个场景脚本） | ~1,800 行 | 基线 | `0.40` 活聚落 | 1,525 项既有检查全绿 |
| 灰石修理铺内间（`garage_room`） | Scene Factory v1.0 | **106 行** | 墙体、凹窗、木箱、道具卡、灯光 100% 复用套件 | 室内工坊（干净工作核心） | 纳入 `v07_checks` ＋ `scene_checks` |
| 西岸货站车行货场（`west_depot`） | Scene Factory v1.0 | **119 行** | 断墙、破窗、塌顶、路障、铁轨、招牌、英雄电机卡 100% 复用套件 | `0.90` 废土遗迹 | 纳入 `v07_checks` ＋ `scene_checks` |

**待 Mac 实机复核项**：上述两处新空间已在 Linux 开发机通过全部无窗口逻辑／门禁测试与 Lavapipe Mobile 实渲染验图，正式帧率（60fps）、Metal 着色细节与实际操控手感待 Mac 实机拉取后终审。
