# 首趟远征工程说明

[开发路线](roadmap.md) · [运行与复现](../desktop/README.md#复现) · [HD-2D 美术规范](art-bible.md)

## 现在怎么运行

[项目配置](../desktop/godot/project.godot)使用 Godot 4.8，GDScript，Mobile 渲染器，Mac 使用 Metal。这里的 Mobile 是渲染器名称。开发与无头自测在 Linux 开发机完成，3D 资产模型在独立任务机上运行，图形验证与试玩在 Mac 实机完成，发行优先兼顾 Windows PC。当前为本地单机。

| 职责 | 代码入口 | 已有边界 |
| --- | --- | --- |
| 运行与输入 | [yard.tscn](../desktop/godot/yard.tscn)、[yard.gd](../desktop/godot/yard.gd) | 连接键盘、菜单、对话、手记、行囊/货舱面板（`B` 键）、出入口切换、人车与画面。测试时切换到专用存档目录或关闭保存。 |
| 地图契约与人车 | [world_map.gd](../desktop/godot/world/world_map.gd)、[travel.gd](../desktop/godot/actors/travel.gd)、[streets.gd](../desktop/godot/world/streets.gd) | `WorldMap` 统一登记 `greystone`、`garage_yard`、`garage_room`、`bunkhouse`、`keeper_ruin`、`west_depot` 的边界、障碍、水洼、出入口（区分徒步门户与车辆门户）与容器。`Travel` 分开记录 `person_map` 与 `car_map`，徒步进室内时车留原处。 |
| 新画法的场景 | [scene.gd](../desktop/godot/world/scenic/scene.gd)、[plan.gd](../desktop/godot/world/scenic/plan.gd)、[places/garage/](../desktop/godot/world/places/garage/place.gd)、[pickup.gd](../desktop/godot/actors/pickup/pickup.gd) | 每个场景自带镜头、灯光、像素合成和声音，不经过 `stage.gd`。地图登记里写了 `scene`，`yard.gd` 就改显示它，旧画面停止渲染。`plan.gd` 只有数字，管地面高低、挡人的块和只拦车的边，人车规则仍由 `Travel` 判断。场景第一次到才搭，搭好后留着。 |
| 委托与货舱 | [pump_order.gd](../desktop/godot/gameplay/pump_order.gd)、[cargo_ledger.gd](../desktop/godot/gameplay/cargo_ledger.gd) | `PumpOrder` 保存委托进度；`CargoLedger` 统一管理容器、随身背包与车厢货舱的原子转运（容量为试验输入，任务道具零占格零负重，失败原子回滚、总量守恒）。 |
| 世界与场景工厂 | [stage.gd](../desktop/godot/world/stage.gd)、[locals.gd](../desktop/godot/world/locals.gd)、[world/kit/](../desktop/godot/world/kit/architecture_kit.gd)、[world/maps/](../desktop/godot/world/maps/west_depot_stage.gd) | 正交 38° 镜头、像素人物与多地图根节点切换；现有空间用[场景工厂 v1.2](archives/scene-workflow-v1.2.md)的参数化套件与 2.5D 英雄道具卡，新做或重做的室外场景改按[场景工作流 v2.0](art/scene-workflow.md)，实景拾取物显隐随 `CargoLedger` 同步。 |
| 界面与语言 | [fieldbook.gd](../desktop/godot/interface/fieldbook.gd)（手记、行囊、菜单）、[voices.gd](../desktop/godot/interface/voices.gd)（对话）、[hud.gd](../desktop/godot/interface/hud.gd)（走路和开车时的提示）、[界面工具](../desktop/tools/ui-kit/README.md)、[翻译目录](../desktop/godot/i18n/) | 文本键、占位符、选项动作、货舱转运提示与任务标识分开。中文与英文可随时切换。偏好独立保存在设置中。 |
| 存读档 | [save_store.gd](../desktop/godot/persistence/save_store.gd) | JSON v2 持久化 `map`（人物所在图）、`car_map`（车辆所在图）、人车位置、委托与 `cargo` 快照，并在内存中无损迁移合法 v1 灰石镇存档。新模型校验成功后才替换运行状态，保留临时写入、`.bak` 备份与未知高版本锁护。 |

**一个例子。** 玩家选送面时，对话界面把动作交给委托规则。规则根据当前进度决定是否接受，镇民和手记读取进度更新表现，存档写入任务标识。读回后可以重新生成灯、碗和饭盒。无需保存对话控件、当前动画帧或显示语言。

**当前限制。** 地图清单写在 `WorldMap` 里，新增地图要同时登记边界、障碍、出入口和容器。电机交给麦克之后的剧情还没做。电机在谁手里由货舱记录算出来，不另存一份，交付时从货舱扣掉，坏档里两边对不上就拒读。汉克、薇拉等新街坊只是立牌，不能对话。游戏里还没有战斗代码。

## 画面改动怎样接入

试作沿用现有道路、碰撞、存档与镜头方向，把绘制改动同玩法变化分开。按[统一路线](art-bible.md#建议的试玩检查项)记录整段移动、实际操作、性能和用户判断。未验收的独立样片不接入正式包。

| 主工程现状 | 接入画面前核对什么 |
| --- | --- |
| [世界视口](../desktop/godot/yard.gd)为 2560 × 1440，低档 1280 × 720。窗口另行缩放。 | 分别记录源图、世界视口、窗口和投影尺寸。两档都要在 Mac 实机测帧。 |
| [探索人物](../desktop/godot/actors/traveller.gd)使用朝向相机的平面、最近邻采样，关闭常规受光，左右翻转。 | [人物](art/characters.md)的左右标志、[道具受光](art/lighting.md)和[动作](art/animation.md)要在正式镜头复查。单向独立回放不能证明任意方向可控。 |
| [场景](../desktop/godot/world/stage.gd)跟随连续模拟位置，镜头对齐投影像素。 | 分别查人车锚点、接触影、轮迹、遮挡和实际通行。对齐画面时保留连续的模拟坐标，不凭画稿改碰撞。 |

## 物品与往返的规则依据

目标是[从柜子搬到车上再回来](roadmap.md#画面验证后建议先做的第一步)。v0.7 已按下表接入 `CargoLedger`、`WorldMap` 与 SaveStore v2，由 [v07_checks.gd](../desktop/tools/v07_checks.gd) 检查。以后新增物品和地图时继续对照。

| 遇到的风险 | 建议做法 | 必须能重现的情况 |
| --- | --- | --- |
| 搬运时复制或丢失 | 物品定义给出稳定型号、文本键与单重。运行数据记录实际持有位置与数量。把柜子、随身携带和车内装载作为不同位置，同一次操作校验来源、权限和容量，再一起提交。 | 重复点击、容量不足、取消、读回拿取前的书签。失败后两边不变，成功后总量守恒。 |
| 负重算两遍 | 用各位置的物品记录计算负重。穿戴计入实际携带，换装、上车不复制物品。物理位置与产权分开。 | 同一件物品从柜子到背包再到货舱，每一步核对来源和去向。谁有权取用、谁看到了，另按[居民反应](design/exploration.md#物品所有权与居民反应)验证。 |
| 换场后车跟人进房间 | 保留当前人车模拟，先把地图边界、障碍和入口从灰石镇常量中分离出来。为人、车与固定容器分别记录所属地点和稳定标识。室内可复用镇内坐标，也能有独立入口。 | 步行进出时车留原处。跨图前验证目的地及安全落点，失败仍在原地。重进已取空的房间不能刷出第二份物品。 |
| 旧档丢进度 | 新字段确实落盘时再升级版本。为合法 v1 构造默认位置和初始容器，保留旧委托与手动档。先在内存迁移并按所属地点校验，再写新档。 | 旧版两条分支、损坏主档与有效备份、未来版本、错误地点和非法持有位置。失败不覆盖原档，不替换当前游戏。 |

新功能先放在对应规则、存档或画面文件旁。等第二处场景出现相同需求时再抽取共用部分。首轮保留现有脚本和存档入口，避免在一次改动里同时重写移动、任务与界面。未来评估引擎时可复用数据约定、用例和对照路线，GDScript 与着色器仍需移植。

## 多机协作与验证边界

项目分三端协作，通过 Git（`origin/main`）交换代码、文档与轻量化成品资产：

| 环境 | 承担工作 | 常用检查与交接方式 | 边界与限制 |
| --- | --- | --- | --- |
| **Linux 开发机** | 主力写代码、写文档、调用 Agy（Gemini）、运行 Python 资产打包脚本与 Godot 4.8 无头检查 | `desktop/tools/macos.sh test`（已实测通过全部 1,753 项检查：原 1,525 项 ＋ `v07_checks` 97 项 ＋ `scene_checks` 131 项）及 Lavapipe Mobile 视觉验图 | 不跑 Metal 实机渲染、不执行 `proof`/`build`/`bench`/`all`，不能替代 Mac 实机 60fps 与手感验收 |
| **独立 3D 资产任务机** | 按需运行 3D 资产生成、重建、减面或离线烘焙等重算力模型任务 | 只把可入库的轻量化成品（如烘焙图集、规范网格）与生成脚本提交回仓库，并记录模型来源与商用许可边界 | 大体积模型权重与中间产物不进 Git（放 `desktop/build/` 或机内缓存），严禁直接入库带地域或版权限制的第三方模型 |
| **Mac 实机** | 拉取最新提交后执行 Metal 图形验证、录像、真人试玩、测帧与 `Oldshore.app` 打包签名 | `FUN_G_BUILTIN_ONLY=1 desktop/tools/macos.sh proof` 与 `all`；按 [试玩检查项](art-bible.md#建议的试玩检查项) 人工判断 | 尽量少在 Mac 侧依赖需代理的云端大模型；开窗限定在独立非主屏内屏，无法确认时保持无窗口 |

## 每轮怎样验证

- **规则（开发机与 Mac 均可）**用 [test](../desktop/tools/macos.sh) 跑无窗口检查。开发机提交前必须保证 `test` 零报错通过。为新动作补正常、拒绝、重复和读档用例。平衡参数按[数值推导](balance.md)留依据，例子里的数字仅用于测试。
- **3D 资产（任务机产出、开发机集成、Mac 验收）**核对许可范围、尺寸锚点与导出导入配置，脚本与规格表随资产同步留档，原始中间文件留在构建目录外或忽略目录。
- **画面和输入（Mac 实机）**拉取开发机提交后，用 [proof](../desktop/README.md#复现) 重跑拐角、屋顶、远景和[任务按键回放](../desktop/godot/check/town_walk.gd)。检查长译文、切换语言、按键冲突和真实可通行区域。Mac 实机按复现说明启用 `FUN_G_BUILTIN_ONLY=1`，无法确认独立非主屏内屏时保持无窗口，画面结果写入[试玩记录](art-bible.md#记录与判定)。
- **可交付版本（Mac 实机）**从干净副本执行 `all`，核对导出、签名、许可文本、成品启动、退出再读档、测帧。录像与固定时间步回放只说明动作顺序。性能记录设备、分辨率、帧间隔分布与异常，保留复测结果。
- **跨平台风险**优先查大小写敏感的资源路径、字体与换行、着色器和存档目录。Windows 导出及实机验证单列。自动检查无法判断手感、角色口吻或是否还想再跑一趟。

[独立样片](../desktop/studies/v06/README.md)可单独还原。正式运行和导出不读取研究目录或旧的构建输出。
