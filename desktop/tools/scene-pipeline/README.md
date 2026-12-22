# Oldshore 场景工厂工具链（Scene Factory v1.2）

与角色工厂 [char-pipeline](../char-pipeline/README.md) 对称，用于批量把原创 2D AI 概念图转化为符合 Oldshore 38° HD-2D 像素密度、零白边与 V2 光照标准的 2.5D 场景资产，并自动执行空间与翻译门禁。

完整设计原则、适用边界与实测数据见 [场景工厂最佳实践 v1.2](../../../docs/archives/scene-workflow-v1.2.md)。

## 四种资产模式与像素标准

| 模式 (`mode`) | 适用对象 | 目标像素密度 | 引擎着色器 | 关键特性 |
| --- | --- | --- | --- | --- |
| `prop` | ≤ 1.8m 地面独立道具与拾取物（电机、绞盘、工具箱、油桶） | **52 art px/m** | `hd2d_prop.gdshader` | 泛洪去底 + 3px 剥离 + 前景量化 + 内收 Sel-Out 轮廓 + 圆柱无悬崖法线 |
| `wall_patch` | 贴在 3D 墙面的挂件（配电箱、调度告示架、徽记、管道阀） | **52 art px/m** | `hd2d_facade.gdshader` | 柔和接触暗边（无卡通粗框）+ 高浮雕平法线，承接真实屋檐斜影 |
| `facade_skin` | 80% 常规建筑、废墟、货棚整墙／月台蒙皮 | **40 art px/m** | `hd2d_facade.gdshader` | 连通暗腔泛洪自动镂空门窗洞口 + V2 饱和度护栏（`S_med <= 0.54`），露出背后真 3D 凹槽 |
| `ruin_backdrop` | 地图北缘／玩家不可绕行的远景废墟剪影 | **32～40 art px/m** | `hd2d_facade.gdshader` | 低反差大气边缘，零白边 |

## 快速复用 5 步走

### 第 1 步：生成原创 2D 概念原稿（存放在 Git 忽略的本地素材目录）

按资产类型套用固定提示词约束（关键约束**缺一不可**）：

- **地面道具（`prop`）**：`3/4 view from 38-degree elevated top-down orthographic RPG camera, compact solid silhouette with NO thin loose wires, centered on flat uniform #E8E8E8 light-gray background, ZERO ground shadow, grounded muted wasteland industrial palette, NO neon`。
- **墙面挂件（`wall_patch`）**：`strictly straight-on 0-degree flat orthographic front view, isolated on flat uniform #E8E8E8 light-gray background, ZERO drop shadow, ZERO wall backdrop, NO readable text`。
- **建筑整墙蒙皮（`facade_skin`）**：`strictly 0-degree flat orthographic front elevation filling image edge-to-edge, ZERO perspective, ZERO roof, ZERO sky, completely flat even overcast diffuse lighting (ZERO harsh directional sunlight or cast shadows), dark rectangular openings where 3D recessed doors/windows sit, muted dusty wasteland palette, NO readable text`。

### 第 2 步：编写清单规格文件（参考 `specs/_template.json`）

复制 [specs/_template.json](specs/_template.json) 为 `specs/<map_id>.json`，原图路径统一用 `${OLDSHORE_RAW_ART_DIR}` 环境变量，严禁写入本机绝对路径。

像素尺寸换算公式：
- `prop` / `wall_patch`：`width = round(真实宽度米数 × 52)`
- `facade_skin`：`width = round(墙宽米数 × 40)`，`height = round(墙高米数 × 40)`
- `cutouts`：`[u0, v0, u1, v1, dark_thresh]`（归一化范围；填第 5 个参数 `dark_thresh` 如 `52` 时，从洞口中心连通泛洪挖空暗腔，自动保留过梁与卷帘门残片）

### 第 3 步：一键批量打包与硬门禁质检

```bash
OLDSHORE_RAW_ART_DIR=/path/to/raw_art \
  python3 desktop/tools/pack_prop_card.py --manifest desktop/tools/scene-pipeline/specs/<map_id>.json
```

打包器会自动拦截以下问题：
- `white_halo_px > 0`（轮廓内侧存在被白底漂白的浅灰白边）
- `orphan_spikes > 0`（轮廓上存在 1px 游离线头或孤立噪点）
- `S_med > max_sat`（建筑蒙皮饱和度超出 V2 护栏）

### 第 4 步：在地图脚本挂载真 3D 骨架 + 2.5D 资产

1. 在 `desktop/godot/world/world_map.gd` 登记地图边界、障碍、双向出入口与容器。
2. 在 `desktop/godot/world/maps/<map_id>_stage.gd` 用 `ArchKit` 搭好 3D 镂空墙壳（`0.6～0.7m` 真凹槽）与 3D 斜屋顶，再调用：
   - `PropKit.place_facade_skin(...)` 贴上 40 px/m 镂空整墙皮；
   - `PropKit.place_wall_patch(...)` 贴上墙面挂件；
   - `PropKit.place_prop(...)` 摆上地面道具与可拾取物。
3. 在 `desktop/godot/i18n/{zh_CN,en}.po` 补齐地图名、出入口、招牌与容器译文。

### 第 5 步：一键全量验收（无窗口门禁 ＋ 可选 Lavapipe 验图）

```bash
desktop/tools/scene-pipeline/verify_scene.sh
# 如需在 Linux 开发机同时出图检查：
desktop/tools/scene-pipeline/verify_scene.sh --visual
```
