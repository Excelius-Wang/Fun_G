# Oldshore《旧岸》项目进度

首趟远征进入原型开发。当前为 [灰石镇 · 两只碗 v0.6](desktop/README.md)，用 Godot 4.8 在 Apple 芯片 Mac 上试玩。早期的设计快照 `design-v0.5` 与桌面样片 [回潮 v0.5](https://github.com/Excelius-Wang/Fun_G/commit/dca4fc8107436cbf8ec84d45ee128e1972a84132) 分别留档。

## 当前阶段

**2026-12-22 · 新版灰石镇方案 A 阶段 1（一轴四块＋双新室内＋干盐滩远景）与阶段 2（Scene Factory v1.2 全镇 16 套 2.5D 精绘换皮与 2K 像素街坊铺开）全部落盘并通过全量测试与 Lavapipe Mobile 实渲验收。** 按[灰石镇设定档案](docs/design/greystone.md)完成全镇重构：（1）**阶段 1（`80f2230`）**将灰石镇默认远景切回干涸白盐盆地盐滩＋白盐港远岸吊机剪影，补建旧收费亭断桩、老麦克侧院帆布蒙布武装半履带车（前轮＋后履带，纠偏概念图坦克误差）、钟楼风力机、拆车行吊臂废车院、配水站南口水车停靠位、盐工巷晒盐架与轮胎葱箱，以及两间全新可进入室内（[灰石公共宿舍大通铺](desktop/godot/world/maps/bunkhouse_stage.gd)含卡尔角落床位与旧铁盒、[老灯塔看守人半塌废屋盲盒](desktop/godot/world/maps/keeper_ruin_stage.gd)含《双塔维护日志》与旧航标透镜）；（2）**阶段 2**通过清单 [greystone_v2.json](desktop/tools/scene-pipeline/specs/greystone_v2.json) 批量打包 16 套无损资产（6 套 40 px/m 建筑立面皮覆盖公共宿舍、南街诊所、旧邮站、西口客栈、拆车行与盐工巷联排民居，含宿舍门洞镂空；7 名 2K HD-2D 像素街坊汉克、加里克、薇拉医生、玛莎婆婆、老巴特、克拉拉、小托比与废土灰犬锈耳；以及赏金公告栏与压水井 2 件院落英雄道具），全部 `white_halo_px=0 / orphan_spikes=0`，32 份纹理锁定 `compress/mode=0`，`macos.sh test` 全部 **1,845 项检查零失败**与 14 机位 Lavapipe Mobile 实渲全绿通关，待 Mac 实机拉取复核 Metal 60fps 与手感。

**2026-12-22 · 《灰石镇城镇与居民设定档案》定稿（[greystone.md](docs/design/greystone.md)）。** 从第一性原理补全灰石镇水／电／采盐经济／夜防避难／「三老一账」公议五大支柱，克服纯功能商场感：设定常住 50～55 人、实机以约 15 名活人＋1 只废土灰犬（锈耳）呈现马多村式活人感；在东区南侧正式增设**可进入的灰石公共大通铺宿舍大院**（原二文明旧公路养护队二层水泥掩体楼，主角卡尔住靠窗角落帆布帘床位）与**盐工巷 2～3 户贴墙普通平房及晒盐院落**，并定稿汉克、加里克、薇拉、玛莎婆婆及普通街坊代表，已同步更新 [中英专名表](docs/names.md) 与 [游戏设计纲要](docs/game-design.md)。

**2026-12-22 · 新版灰石镇「一轴三区」复合职能格局（方案 C）与远景「所见即可达」真地理红线（方案 A）确认落盘。** 明确初始中心城镇须 100% 覆盖基础生存与探索闭环（修车补甲、拖车回收、医疗解重伤、过夜回血、酒馆传闻、赏金与入门补给），服务档次锁定初级，按废土生计整合为 **7 栋职能建筑（灰石修理铺、末班车面摊、西口客栈兼公路小酒馆、拆车行、配水站、南街诊所、旧邮站兼杂货铺与赏金板）＋ 1 处半塌盲盒探索屋**；同步确立全作城镇远景「所见即可达」红线，纠正首版 AI 概念图的蓝海浪花穿帮，锁定灰石镇面北望向**干涸白盐盆地盐滩**与 4 处大地图真实可探索地标（西北旧铁路断桥、正北搁浅拖船、北偏东盐地双塔、东北白盐港远岸雾影），已同步写入 [城镇探索](docs/design/exploration.md#城镇布局与人车通行) 与 [游戏设计纲要](docs/game-design.md)。另已推送徒步默认奔跑与米娜防抽搐滞回跟跑修复（`00f4120`，1,759 项无窗口检查全绿）。

**2026-12-22 · 进屋探索与通行视觉契约确认（方案 C）。** 明确可进建筑必须有清晰门洞与门槛垫、封死口以木板／塌方示警；v0.7 已跑通首间样本（灰石修理铺内间），下一步进 v0.8 时优先开放西岸货站旧调度室室内盲盒房（承接下车搜索与室内徒步遭遇），灰石镇其余民宅待垂直切片与居民目击规则定案后按场景工厂 v1.2 批量铺开，已同步写入 [游戏设计纲要](docs/game-design.md) 与 [城镇探索](docs/design/exploration.md#进入建筑与室内探索)。

**2026-12-22 · Scene Factory v1.2（真 3D 骨架 ＋ 2D AI → 2.5D 四模式资产工厂）定型并完成西岸货站两栋主建筑全覆盖。** 经用户确认方案 3，将 [pack_prop_card.py](desktop/tools/pack_prop_card.py) 升级为与角色工厂对称的可复用工具链 [desktop/tools/scene-pipeline/](desktop/tools/scene-pipeline/README.md)（支持 `prop`、`wall_patch`、`facade_skin`、`ruin_backdrop` 四模式、`--manifest` 批量打包与 `white_halo_px == 0` / `orphan_spikes == 0` / V2 饱和度硬门禁），并沉淀为 [场景工厂最佳实践 v1.2](docs/art/scene-workflow.md)。已按同一清单 [west_depot.json](desktop/tools/scene-pipeline/specs/west_depot.json) 一键产出西岸货站全部 7 套 2.5D 无损资产（一站台 0.70m 真 3D 镂空货棚整墙与月台皮、旧调度室破窗砖墙皮、配电箱、调度告示架、货站绞盘与水泵电机），通过 `verify_scene.sh --visual` 全量 1,753 项无窗口检查与 Lavapipe Mobile 实渲染验收，待 Mac 实机拉取复核 Metal 60fps 与手感。

**2026-12-21 · Scene Factory v1.0 ＋ v0.7 物品往返闭环已于 Linux 开发机全绿跑通，待 Mac 实机 Metal 复核。** 按用户确认的四阶段方案推进并全部落地：（1）**Stage 1 单件英雄道具实证**：在灰石镇北街同机位实测原始 AI 3D GLB（因无环境光塌成纯黑）、路线 A 像素化 3D GLB 与路线 B 38° 2.5D 法线像素片，确认中小型拾取道具（≤1.8m）采用路线 B（`~6.8 KB`，52 art px/m，与角色及半履带车无缝融合，且零第三方 3D 权重许可风险），>2m 大型异形残骸按需走路线 A（正式商用资产须用 MIT 许可模型或自建）；（2）**Stage 2 v0.7 核心规则（TDD 垂直切片）**：新增地图空间契约 [world_map.gd](desktop/godot/world/world_map.gd)（解耦 `Travel` 对灰石镇常量的硬编码）、原子库存账本 [cargo_ledger.gd](desktop/godot/gameplay/cargo_ledger.gd)（容器、随身 4 格/25 kg 试验背包、车厢 6 格/60 kg 试验货舱、任务道具零负重零占格与总量守恒）及向后兼容 v1 无损迁移的 [SaveStore v2](desktop/godot/persistence/save_store.gd)（人车分图、书签回滚与未来版本锁护）；（3）**Stage 3 Scene Factory v1.0 实战建图**：抽出地区预设 [region_preset.gd](desktop/godot/world/kit/region_preset.gd)、5 件参数化废土建筑套件 [architecture_kit.gd](desktop/godot/world/kit/architecture_kit.gd) 与道具卡套件 [prop_card_kit.gd](desktop/godot/world/kit/prop_card_kit.gd)，仅以 106 行与 119 行脚本搭通可进入的**灰石修理铺内间（`garage_room`）**与 **90% 废土衰败档西岸货站车行货场（`west_depot`）**，接通实景道具拾取显隐、中英文行囊/货舱装卸面板（`B` 键）与门户切换，并沉淀[场景工厂最佳实践 v1.0](docs/art/scene-workflow.md)。Linux 开发机 `desktop/tools/macos.sh test` 全部 **1,753 项检查零失败**（原 1,525 项零回归 ＋ `v07_checks` 97 项 ＋ `scene_checks` 131 项），Lavapipe Mobile 实渲染两处新地图与双语 UI 零溢出通过。待 Mac 实机拉取执行 Metal 60fps 验真与试玩。

**2026-12-21 · Greystone 灰石镇北街方案 C ＋ 色彩校准 V2 已获开发机对比图认可，待 Mac 实机 Metal 复核。** [旧骨新补、里净外糙](docs/art/architecture.md)的建筑方向与 [V2 色彩校准](docs/art/lighting.md)（保留扎实暗部与暮色暖意、收回过溢红橙，全图中位饱和度由 `0.611` 回调至 `0.481`）均已在开发机 3×2 同机位软渲染对比中获用户认可。北街两处观景台已改为断裂混凝土海堤与旧公路护栏，三家铺面各自换成焊补铁皮牌、旧巴士车壳木牌和工业搪瓷牌，保留暖窗、工具台、灶台和仪表。T-1 真 3D 进深、38° 正交镜头与 40 px/m 保持不变。Linux 开发机运行 `macos.sh test` 全部 1,525 项检查零失败，几何检查零失败，办公室窗口 54/54 可见，中英切换、送面、读档、留灯和驾驶回放通过。下一步在 Mac 实机拉取跑 Metal 验真与 60fps 录像，确认后收口清理封存目录并进入 v0.7 首趟远征闭环。详见[复现与限制](desktop/studies/t1-frontages/README.md)。

**2026-12-21 · T-1 北街真 3D 进深与 40 px/m 像素对齐（Astra 6.3 xhigh 重建 ＋ 本机 Metal 60fps 实机验真通过，待用户验收）。** 按用户确认撤回方案 V-A 长焦透视，回归锁定 `38°` 正交镜头；调度本机 `Astra 6.3 xhigh` 将灰石修理铺（实测进深 2.48m，含开放维修间、洞洞板与扳手、红工具柜、轮胎与西侧避让砖柱的三扇暖窗，54/54 视线采样通过）、末班车面摊（实测进深 1.95m，含汤锅、挂勺、碗架、6 片立体门帘与凹陷四格玻璃木门）与配水站（0.45m 凹陷四联中控窗房、室内压力表盘、外露管道与 3 个立体红色手轮阀门）全部改为真 3D 凹陷立体结构（[shop_details.gd](desktop/godot/world/shop_details.gd)、[garage.gd](desktop/godot/world/garage.gd)、[frontages.gd](desktop/godot/world/frontages.gd)、[parts.gd](desktop/godot/world/parts.gd)），同时将 6 套无缝建筑与路面材质（[build_arch_textures.py](desktop/tools/build_arch_textures.py)）和钟面重绘为每套 13–24 色的硬边缘原生像素图，在 [paint.gdshader](desktop/godot/shaders/paint.gdshader) 与 [basin.gdshader](desktop/godot/shaders/basin.gdshader) 中统一对齐至 **40 美术像素/米**。旧立面贴图已归档至 [desktop/studies/t1-frontages/](desktop/studies/t1-frontages/README.md)。Apple M5 Pro 无头 Metal 已完成 `--town-check`／`--town-reload`（中英切换与读档全绿 `failures=0`）、新旧 2×2 同机位对比板与 31.1 秒 60fps 全屏／2× 近景实机录像，`macos.sh test` 全部 1,525 项检查零回归。待用户看图看片验收后推进下一步（v0.7 首趟远征闭环）。

**全作已确认采用 HD-2D，人物路线已调整为「原创模块化 3D 素体 + 离线烘焙二维像素图集」。** [游戏设计纲要](docs/game-design.md)统一范围。[美术总则与六册制作规范](docs/art-bible.md)已同步更新。正式角色由权限清晰、可商用的原创模块化 3D 素体配合独立可拆换的头、发、工装与装备部件驱动动作，离线烘焙为二维像素图集进入引擎；头像与必要局部保留二维绘制。已有立体街景与车辆数据保留，场景与载具暂不新增或精修三维模型。第三方版权模型仅作本机非商业视觉对照，严禁拆件或魔改用于正式角色。

**独立小样，待试玩**　在 Greystone 灰石镇的 Last Bus Noodles 末班车面摊试了分层标线、旧路面和屋檐遮挡。[同机位对照与录像](desktop/previews/reuse-street/index.html)可切换原版与改造版。[制作与实测](desktop/studies/reuse-street/README.md)记录了素材、代码来源和局限。只改了面摊试作的副本，未接入正式地图。

**角色试镜，待评议**　用户认为上面的街景有进步，旧人物造型和动作仍不满意。已在同一个面摊场景对照旧版、Universal LPC 原比例与两种改绘。[四版动作同帧回放](desktop/previews/cast-call/index.html)可半速或逐帧查看。[制作记录](desktop/studies/cast-call/README.md)附逐件许可和步频推算。未选定人物资产。

**角色精度反馈。** 用户认可[Calcharo 卡卡罗在灰石镇的本地样片](desktop/studies/pmx-screen/README.md)中的模型精细度，认为裙摆不够流畅。样片使用用户提供的普通版模型和自行编写的动作，尚未使用模型自带的裙摆物理约束。动作、正式角色资产与制作路线分开评议。

**探索步态与动作方法论已确认。** 采用[同机位对照](desktop/studies/pmx-screen/walk/README.md)右侧 B 版作为 L1 物理底座（[探索步态 v1](desktop/motion/exploration-v1/README.md)已独立保存）。队列同行与性格差异确认为[方案 C 三层复用方法论](docs/art/animation.md#三层动作复用与队列方法论)（L1 物理底座全员共用 + L2 性格原型叠加 + L3 核心角色专属待机与战斗），动作按「探索与基础交互 → 斜侧战斗 → 跳跃/翻越等按需预留」三批解锁并拆独立图集。原创素体适配、L2 距离辨识度与衣摆动态仍待验收。

**裙摆穿插修正，待试玩。** [灰石镇本地修正版](desktop/studies/pmx-screen/hem/README.md)依据每个姿势的裤腿和靴子轮廓调整下摆，探索步态 v1 保持不变。144 个姿势的几何检查未再检出裤腿或靴子与裙摆相交。仍需观察抬膝时的布料形状和收步过渡。

**全身穿插检查，待试玩。** [头发和挂饰修正版](desktop/studies/pmx-screen/hair/README.md)沿用上述动作与裙摆。已扫描 8 个方向共 1152 格，修正头发穿肩背、手臂和衣摆以及挂饰与手、衣摆的穿插。[明细](desktop/studies/pmx-screen/hair/audit.md)区分原始接合、动作新增相交和可能露出的交点。衣片、发束、肩带、袖口和靴筒仍有待人工判读的局部交叠。

**通用语义骨骼烘焙管线与钟离本机对照，待试看。** 已从硬编码的 `pmx-screen` 抽出模型无关的[通用离线像素烘焙管线](desktop/studies/sprite-baker/README.md)（按语义骨骼名映射、自动反算 A-Pose 手臂倾角与身高缩放、支持 PMX 单面剔除及基于骨骼权重的通用衣摆/后发避让），沿用[探索步态 v1](desktop/motion/exploration-v1/README.md)。用用户提供的《原神》钟离模型仅作本机非商业视觉基准验证（产物全在 Git 忽略的 `desktop/build/zhongli-local/` 内，不进入正式库、绝不魔改做正式主角），1,152 格零裁切，灰石镇 600 帧离屏实录和视频解码通过。下一步基于权限清晰的原创模块化素体搭建正式主角与换装最小闭环。

**下一项验收**　在 Greystone 灰石镇沿[同一条路线](docs/art-bible.md#建议的试玩检查项)看街景、徒步、驾驶、停车和交互。先保留原版作对照，用户试玩通过后再确认具体画法。整景、正式精度、自由操控下的动作和制作成本都待验证。

**已知反馈**　Cal Mercer 卡尔·默瑟的二维底稿获肯定，入景观感未通过。Jiyan 忌炎的两张站姿中，用户偏好 136 格版。其定线动作仅作研究。旧人物和建模选型均已归档，详见[各版画面、反馈与来源](docs/studies/art-history.md)和[清理前核查](docs/studies/hd-2d-audit.md)。

**[世界类型已确认](docs/game-design.md)。** 在《重装机兵》式的科幻废土里讲一场王道日式 RPG 的冒险。保留战车、各类战斗与辅助职业，以及[可以独立成篇或与主线交汇的区域赏金首](docs/design/world.md#荒野里的怪物与对手)。人用动力外骨骼仍待讨论。

**历史镜头试验封存（2026-12-21 方案 V-A 长焦透视）。** 曾在 `T-1` 上验证 `FOV 21° / 俯角 30.5°` 长焦透视，用户实看后反馈长焦压缩显得奇怪且不立体，已干净撤回至锁定的 `38°` 正交镜头。

**历史对比实验封存（2026-12-21 路子 A 与 Blender 3D Phase 1A）。** 独立目录 [desktop/godot/greystone_2d_proto/](desktop/godot/greystone_2d_proto/greystone_2d_proto.gd) 与 [desktop/godot/greystone_v2/](desktop/godot/greystone_v2/greystone_v2.gd) 经用户对比评议后均未采纳（前者缺乏像素颗粒与立体探索感，后者呈程序几何块感），全作已确认回归正式主工程 `desktop/godot/`（T-1 版 HD-2D）迭代。

**历史探索基线（2026-12-21 方案 T-1／T-2／S-1，旧 v0.6 场景补丁验证封存）。** 旧 `v0.6` 场景上完成了去 3D 描边、PCF13 软影、GGX PBR、移轴散景、海岸石阶与配水站手绘立面验证（1,525 项检查全绿），实证结论为旧程序方块骨架与正交镜头本身制约商业上限，已转为方案 R-A 从零重构，旧工程暂作代码与数值测试对照。

**方案 S-1（灰石镇北岸主街导演级重构 ＋ 官方 AgX Punchy 去灰通透曲线 ＋ 配水站精绘立面 ＋ 8 套人尺 2.5D 道具 ＋ 二文明半履带工程车）已升级至 T-2（2026-12-21）。** 全面摆脱旧版程序积木摆件并彻底消除基础 AgX 的灰雾暗脚：（1）在共享光照库 [hd2d_light.gdshaderinc](desktop/godot/shaders/hd2d_light.gdshaderinc) 加入 Blender 4.0 官方 `AgX Punchy` Look（`power=1.24, sat=1.14`）并抬高宽泛光阈值至 `0.94`，全画面暗部灰脚下降约 14 阶（路面 `p10: 28.8 → 17.6`、修理铺 `31.7 → 17.0`），米娜／路面／车辆／卡尔暖度集中在 `+27.6～+30.4` 严丝合缝；（2）将夹在修理铺与面摊之间的旧水塔西移打通直望白盐港与海面的留白走廊，拆掉旧巨型光面油桶、方块油泵与 40cm 灰圆柱碗，换成 [build_s1_props_and_water.py](desktop/tools/build_s1_props_and_water.py) 与 [hd2d_prop.gdshader](desktop/godot/shaders/hd2d_prop.gdshader) 打造的 8 套 1:1 人尺无损 2.5D 像素道具（复古手摇油泵、3 张面摊木凳、2 只冒热气蓝边拉面碗、班车时刻表站牌、工具箱＋油壶、锈油桶、备胎堆、海风盆栽）；（3）补齐配水站 32-bit 精绘立面与屋顶（北岸三店 100% 同级），并将 [hauler.gd](desktop/godot/actors/hauler.gd) 升级为风化钢青＋铁锈橙二文明后半履带工程越野车。

**方案 H-1（物理统一光照 ＋ 灰石修理铺／末班车面摊精绘 32-bit 像素示范区）已升级为 W-1（2026-12-21）。** 保留全部 H-1 精绘示范区资产（[showcase.gd](desktop/godot/world/showcase.gd)、[pack_showcase_facades.py](desktop/tools/pack_showcase_facades.py)、6 套 `256×256` 无损像素材质）与 5 盏真实 3D 店铺暖光 `OmniLight3D`，底层着色与色调映射已由 W-1 统一收口。

**方案 C-1（已由 H-1 取代）＋ 方案 P-2（已锁定沿用，2026-12-21）。** C-1 的明度提亮压掉了建筑像素细节并偏粉过亮，已在 H-1 中全面替换为物理统一光照与精绘示范区；P-2（静态高清 v4 立绘 ＋ 0.18 秒表情柔切，不做动态立绘）继续保持锁定（卡尔 5 层原型归档留存于 `desktop/studies/live2d-cal-proto/`）。

**方案 V2 完成：灰石镇全员 5 名角色 100% 统一 2K HD-2D 视觉锁并全绿通关，正式清零所有旧版 64px 镇民精灵（2026-12-21）。** 用角色工厂 v2.2 补齐最后两名灰石镇常驻 NPC：**麦克师傅**（[mack.json](desktop/tools/char-pipeline/specs/mack.json) · `M_Stout` · `114px` · `4.38` 头身 · `dark_with_white_props` · 8 帧扳手检修／暖笑迎客 ＋ 2 表情锁头 v4 半身立绘）与**芬恩**（[finn.json](desktop/tools/char-pipeline/specs/finn.json) · `M_Mid` · `106px` · `5.58` 头身 · `dark_with_white_props` · 8 帧水泵记录板巡检／招手微笑 ＋ 2 表情锁头 v4 半身立绘），两角色均 `max_step=0px`、`edge_halo=0.00 px/帧`，5 道自动门禁与离屏 Metal 试镜首跑全绿。两份无损包已锁定 `compress/mode=0` 合入 [desktop/godot/assets/actors/](desktop/godot/assets/actors/)（5 名角色合计 `9.2 MB`），在 [locals.gd](desktop/godot/world/locals.gd) 与 [fieldbook.gd](desktop/godot/interface/fieldbook.gd) 全量替换旧 `neighbour.gd` 精灵并接通全部三场「卡尔 × 麦克／芬恩／诺拉」双立绘对话，同步把 [yard.gd](desktop/godot/yard.gd) 顶部指引菱形抬升至头顶上方避免遮脸。`desktop/tools/macos.sh test` 全部 1,525 项检查与离屏 Metal `--town-check`／`--town-reload` 均 `failures=0` 通关。下一步立即在当前 100% 统一画面的正式工程中推进 **v0.7 首趟远征闭环**。

**方案 G1 第一步落地：2K HD-2D 统一视觉锁正式合入主工程 `desktop/godot/` 并全绿通关（2026-12-20）。** 已将角色工厂 v2.2 产出的无损资产（卡尔 41 帧、米娜 41 帧、诺拉 `v4` 8 帧及 10 张 v4 高清半身立绘，共 `7.0 MB` 锁定无损导入）与方案 I-1 正式四件套着色器（[hd2d_actor.gdshader](desktop/godot/shaders/hd2d_actor.gdshader)、[hd2d_contact_shadow.gdshader](desktop/godot/shaders/hd2d_contact_shadow.gdshader)、[hd2d_post.gdshader](desktop/godot/shaders/hd2d_post.gdshader)、[hd2d_dust.gdshader](desktop/godot/shaders/hd2d_dust.gdshader)）正式合入主工程 [desktop/godot/](desktop/godot/yard.gd)，新增通用生产角色组件 [hd2d_actor.gd](desktop/godot/actors/hd2d_actor.gd)，并在 [stage.gd](desktop/godot/world/stage.gd)、[locals.gd](desktop/godot/world/locals.gd) 与 [fieldbook.gd](desktop/godot/interface/fieldbook.gd) 中接通 2K 渲染基线、米娜路径跟队（`P` 键可切换）与诺拉双立绘中英文对话。实测 `desktop/tools/macos.sh test` 全部 1,525 项无窗口检查零报错通过（移动 152 + 路口 864 + 剧情存档翻译 509），无窗口 Metal 实机 `town-check` 与 `town-reload` 全程逛镇、切换中英文与存读档均 `Town walk ok=true failures=0`。下一步在现有正式 2K 主工程内直接推进 **v0.7 首趟远征闭环**（柜子拾取 → 背包与战车有限载重转运 → 小屋进出 → 出镇往返与存读档），并择机按同套角色工厂替换麦克师傅与芬恩旧版 NPC 精灵。

**高墙终极宿敌高概念锚点已确认（2026-12-20，方案 D-A）。** 在[王道主线总纲](docs/design/story.md#王道主线总纲)的高墙理事会支点下补记 1 段「高墙首席铁腕执政官」方向锚点（救世暴君理念 ＋ 亲穿旧纪元残片顶级单人动力装甲亲征 ＋ 与卡尔构成「暴君铁笼 vs 普通人星火」理念对撞；严禁魔法、无敌挂逼与外部外观照搬，姓名与细节冻结至中后期章节解冻），随即按方案 G1 启动正式工程 `desktop/godot/` 2K 视觉锁迁入与 v0.7 首趟远征开发。

**方案 K1 全员头身比例统一与角色工厂 v2.2 定型通过（2026-12-20）。** 实证发现强行在大地图修长小人上绘制复杂露齿微表情必然诱发 +27% 头部膨胀（米娜由 `4.36` 头身塌为 `3.43` 头身），故全作正式确立**「全员统一修长比例 ＋ 双轨分工」红线**：撤回卡尔与米娜的 `emotes_8f` 回归 41 帧修长版（卡尔 `head_ratio=4.70`、米娜 `5.05`），并同步把诺拉婶翻新为同款修长克制五官的 `v4` 版（`100px`，脸部画布由 `203px` 收窄至 `139px` 与卡尔 `123px` 同级，消除 NPC 与主角的风格割裂），精细情绪演技统一交由 v4 高清对话立绘承担。打包器新增第 5 道自动化头身比门禁（`min_head_ratio`），卡尔、米娜、诺拉婶三角色 5 门禁与灰石镇 1050 帧 2K Metal 实录全绿通过，[角色工厂最佳实践 v2.2](docs/art/character-workflow.md) 同步定稿。

**HD-2D 角色工厂与入景最佳实践 v2.0 全绿回归通过（2026-12-20，方案 W2-A）。** 将三类实机样本的防踩坑经验直接固化进代码与手册：[pack_character.py](desktop/tools/char-pipeline/pack_character.py) 内置 `dark_garment`／`white_garment`／`dark_with_white_props` 三套材质预设与第 4 道自动化边缘白点门禁；[audition_actor.gd](desktop/tools/char-pipeline/audition_actor.gd) 全面切换至方案 I-1 正式四件套着色器并原生兼容 Tier A 驻点角色试镜；升级[角色生产、入景与探索手感最佳实践 v2.0](docs/art/character-workflow.md) 并新增 Tier S／Tier A 配置模板。卡尔、米娜、诺拉婶全部通过 v2.0 四门禁打包与方案 I-1 2K Metal 离屏回归，准备按方案 G1 迁入 `desktop/godot/` 开工 v0.7。

**路线 A 阶段 1 灰石镇统一视觉锁实机通过（2026-12-20）。** 按用户确认的路线 A 完成三处移动白点根治（`pack_character.py` 新增 4 轮收敛外缘剥离将卡尔图集中性灰残点由 782 压至 8、新增 [i1_motes_integrated.gdshader](desktop/studies/party-duo/i1_motes_integrated.gdshader) 将光尘改为 2.05m 高空暖金细尘、黄铜罗盘高光系数压至 `0.14`）并顺手抬高 `?` 情绪气泡避开额发；同时用角色工厂 v1.0 完成**首单 Tier A 关键 NPC 诺拉婶翻新**（[nora.json](desktop/tools/char-pipeline/specs/nora.json) · `F_Mid` · 擦蓝边碗／欢笑招手 9 帧 `max_step=0px` + 2 表情锁头高清立绘），接入末班车面摊并加入三角色后处理避让（`nora_boots`）。1050 帧真实 `60fps` 2K Metal 实录零报错通过（`party-duo PASS`），待用户确认即进入路线 A 阶段 2：将这套统一 2K HD-2D 视觉锁合入正式工程 `desktop/godot/` 并启动 **v0.7 首趟远征闭环**。

**方案 I-1 人物与 3D 环境光影同源融合实证通过（2026-12-20）。** 针对双人跟队初版暴露的「进阴影仍像发光贴纸」与「后处理深度检测在 2D 人物边缘叠加脏黑 SSAO 圈和 0.5px 锯齿毛边」问题，新增三套融合着色器（[i1_people_integrated.gdshader](desktop/studies/party-duo/i1_people_integrated.gdshader)、[i1_sunset_integrated.gdshader](desktop/studies/party-duo/i1_sunset_integrated.gdshader)、[i1_contact_shadow.gdshader](desktop/studies/party-duo/i1_contact_shadow.gdshader)）并写入[光影与材质](docs/art/lighting.md#方案-i-12d-像素人物与-3d-环境光影同源融合标准2026-12-20-实证通过)：角色环境自发光与 3D 建筑暮色靛蓝同源、所有阳光与 1 原生像素逆光边严格受 `ATTENUATION` 真实阴影图门控、后处理建筑描边与 SSAO 自动避让双角色轮廓、补齐地面暖／冷反光、受光侧色线柔化与双层暮色接地软影，并适度拉深暮色暗部与面摊暖灯对比。同机位新旧对照图（`integration_before_after.png`）与 1050 帧真实 `60fps` 2K Metal 实录零报错通过。

**角色工厂 v1.0 首单量产验厂与「卡尔 × 米娜」2K 双人跟队实机一次跑通，待试玩验收（2026-12-20）。** 沿[HD-2D 角色生产标准工作流 v1.0](docs/art/character-workflow.md)与参数化工具链 [desktop/tools/char-pipeline/](desktop/tools/char-pipeline/README.md)，**一轮一次性**产出第一位核心伙伴米娜（[mina.json](desktop/tools/char-pipeline/specs/mina.json) · Tier S · `F_Youth` · `96px` · 41 帧全探索图集 + 4 表情锁头透明半身像），全部三道硬门禁首跑通过（`idle_breeze max_step=0px`、`walk_side max_step=1px`、`run_side max_step=3px`、全帧靴底 `<= 267`），并同步把浅白制服防误抠规则（`remove_interior_holes: false, tol: 28`）固化进工具链与手册。新建[卡尔 × 米娜双人跟队实证](desktop/studies/party-duo/README.md)，在灰石镇 2K HD-2D 街景中跑通路径足迹跟队、跨体型身高差（`108px` vs `96px`）、急停后米娜延迟 `0.15s` 伴随刹步扬尘、错峰独立 L3 长待机（卡尔看护目镜罗盘／米娜掏青光测绘平板）、双人协同跃入红卡车点亮双大灯与左右双立绘对话切换，1050 帧真实 `60fps` 离屏 Metal 实录零报错通过（`party-duo PASS`）。

**HD-2D 角色生产标准工作流 v1.0 与参数化「角色工厂」工具链已落地通过回归验证（2026-12-20，方案 W-A）。** 卡尔 41 帧真奔跑去抖版（`run_side` 单帧起伏仅 `1px`、全帧靴底 `<= 268`、4 套锁头立绘、双大灯与诺拉致意）获用户认可达到 85 分，确认暂留 85 分定档封板。已将整套方法论沉淀为正式手册[角色生产标准工作流 v1.0](docs/art/character-workflow.md)（含 Tier S／A／B 三档分级、`B-Type-8` 像素身高表、6 阶段流水线与 3 道自动化门禁），并抽成配置驱动工具链 [desktop/tools/char-pipeline/](desktop/tools/char-pipeline/README.md)（支持 `--body-type` 切体型的 `render_l1_guide.py`、`pack_character.py --spec <char>.json`、`audition_actor.gd` 与 `verify_character.sh`）。卡尔标准配置 [cal.json](desktop/tools/char-pipeline/specs/cal.json) 已跑通全自动回归与 2K 离屏 Metal 180 帧零报错试镜（`QA PASS` 与原 85 分版逐像素一致），同时已预生成第一位伙伴米娜 `F_Youth`（`96px`）的 L1 步／跑骨骼底稿，可随时开跑米娜首单量产与双人跟队验证。

**方案 R1 沉稳王道 JRPG 仪态重构已实机跑通，待试玩验收（2026-12-20）。** 针对方案 P1 初版暴露的「垂直起伏过大（`6～16px`）、百米冲刺弯腰缩水 22% 与步频偏急」问题，按用户认可的**方案 R1**完成全链路收稳并同步至[动作与动画](docs/art/animation.md#探索动画方案-p1--r1-沉稳王道-jrpg-仪态与预算分配标准2026-12-20-确认)与[实证目录](desktop/studies/cal-w1-polish/README.md)：在 L1 母机新增约 `10°～12°` 挺拔轻快慢跑姿态并重绘 8 帧防闪烁慢跑图集，统一待机（`108px`）／步行（`104px`）／慢跑（`103px`）三态身高；改用下巴底缘几何不变配准将头部起伏压回真 HD-2D 云台级标准（步行 `1` 原生像素、慢跑 `2` 原生像素），彻底取消引擎非等比像素挤压；节奏收稳至微风 `2.6 FPS`／步行 `7.5 FPS`／慢跑 `10.8 FPS`，并缩小收敛情绪气泡、扬尘与车身悬挂幅度。保留 4 套头部对齐卡尔 v4 对话表情立绘、红卡车双卤素大灯与诺拉转头致意，990 帧真实 `60fps` 2K Metal 实录零报错通过。同步保留已确认的**预算分配红线**与**队列同行微联动**规范。

**方案 A「巨人动捕母机 × W1 108px 精绘像素」动作升级实证跑通，待试玩验收（2026-12-20）。** 新建可复用 L1 动作母机 [render_l1_guide.py](desktop/studies/l1-motion-guide/render_l1_guide.py)，直接读取仓库内 CC0 `Quaternius ual.bin`，按严格 3.8 头身与 38° 正交相机输出彩色分区骨骼底稿，成功产出[卡尔 37 帧动作升级版](desktop/studies/cal-w1-polish/README.md)：**零顺拐 8 帧精准步行 + 8 帧精准奔跑 + 2 帧急停刹步与灰石镇沙尘粒子 + 4 帧卡尔 L3 长待机（拨护目镜望海 + 看腰间罗盘）+ 2 帧跃入红车动画与车身悬挂阻尼回弹及排气管冒烟**。7× 面部质检全过，2K 离屏 Metal 实录 900 帧（15 秒全景与跟踪近景视频）通过。待用户看完视频并实机试玩通过后，即把这套 L1 母机与动作标准推广至米娜、范斯与新版城镇 NPC，并正式合入 `desktop/godot/` 启动 v0.7。

**2K HD-2D 视觉双轨标准与工作流 W1 + 方案 V1（卡尔首套 25 帧探索多帧动画）已实机跑通（2026-12-20）。** 经三档比例对比、2K 原生无损修复（[tier2plus-2k](desktop/studies/tier2plus-2k/README.md)）及 **方案 V1（35° 微俯视透视 + 多帧摆臂运动视差 + 逐帧自动 2D 法线贴图 + 脚底接地阴影）** 验证，已用标准工作流 W1 完整跑通[卡尔 25 帧探索多帧动画实机](desktop/studies/cal-w1-anim/README.md)（正面呼吸／眼神／眨眼待机 3 帧 + 侧／背待机 + 侧向 6 帧步行 + 侧向 6 帧奔跑 + 正／背各 4 帧步行，2K 离屏 Metal 实录 660 帧全景与跟踪近景录像通过，7× 面部质检全过）。四条标准与 W1/V1 规范已同步写入[美术总则](docs/art-bible.md)、[人物与怪物](docs/art/characters.md)与[游戏设计纲要](docs/game-design.md)。待用户试玩验收后，即可沿同一套 W1+V1 流水线批量制作米娜（`F_Youth`）、范斯（`M_Lean`）与城镇 NPC，并合入正式 `desktop/godot/` 开启 v0.7。

**原创主角卡尔首轮开源 3D-to-2D 实机与灰石镇 HD-2D 光影升级对照（历史试验留档，2026-12-20）。** 已打通零付费开源生产链：基于定板[第一幕定妆图 v4](docs/art/act1-cast-concept-v4.png)生成标准 A-Pose 三视图（[cal-turnaround-v1.png](docs/art/cal-turnaround-v1.png)），经开源 `Hunyuan3D-2mv` 多视图建形与贴图生成原创 `.glb`，由新增的[GLB 通用提取与自动绑骨脚本](desktop/studies/sprite-baker/extract_glb.py)接入[像素烘焙管线](desktop/studies/sprite-baker/README.md)，完成 8 向 1,152 格零裁切烘焙与灰石镇 600 帧离屏 Metal 实录（`test PASS` / `film PASS`）。同时在不改动原版灰石镇的前提下，新建[灰石镇 HD-2D 整景光影对比实验](desktop/studies/hd2d-lookdev/README.md)（新增断桥丁达尔落日光束、冷暖双调影院分级、面摊暖灯漫射光池、移轴散景与角色像素级逆光勾边），支持实机窗口按 `V` 键实时切换原版与升级版。注意 `Hunyuan3D-2` 社区许可对商业发行排除欧盟／英国／韩国，若面向全球发行需在量产前改用 MIT 开源模型或 Blender 人工重拓扑。待用户实机试玩打分后，再批量复用至米娜与范斯，并推进 v0.7。

**第一幕定妆图 v4（5% 黄金拉长版）获用户高度满意定板（2026-12-20）。** [第一幕三人黄金比例精修版 v4](docs/art/act1-cast-concept-v4.png)（卡尔 `M_Lean` 约 7.7 头身 / 米娜 `F_Youth` 约 7.1 头身 / 范斯 `M_Lean` 约 7.9 头身）获用户确认满意定板，正式转入实机与开源 3D 制作阶段。全作确认**方案 B-Type-8 共 8 套常用核心人形体型**（4 套高精主力 + 4 套极简群像；动物骨架延后另议），同步写入[人物与怪物](docs/art/characters.md)与[游戏设计纲要](docs/game-design.md)。改装术语（6 槽直白方案 M-2）暂定写入[车队与家园](docs/design/convoy.md)。

**第一幕 30 分钟开场切片定稿与职业架构确认（2026-12-20）。** 已收口为 1 页纸[第一幕开场切片设计单](docs/design/act1-vertical-slice.md)：主角卡尔（游骑兵·外观 A）、首位伙伴米娜（工程师·沾灰高城短夹克）、第一章宿敌范斯（洁癖冷白高城首席稽查官）、首辆真战车（老麦克改装的二文明重型工程武装半履带车，无行驶油耗），同步登记暂用名至[中英专名表](docs/names.md)。职业体系确认为「固定主职 + 副职唯一证照制 + 2 个跨职被动槽」，14 职全景蓝图已暂定写入[人物与伙伴](docs/design/characters.md#职业体系与-14-职暂定蓝图2026-12-20-确认架构具体名单暂定)（切片只先实装 2 职，后续分批实装调整）。战车体系确认包含部分与战车共享统一改装逻辑的单人动力装甲，平衡细则待终审。

**主角背景外貌与无油耗规则已确认（2026-12-20）。** 确认**方案 F1**（彻底取消战车行驶油料／能源条，引擎只管载重与跨地形能力，消耗留在装甲 SP、重武器弹药、医疗与有限货舱）；确认**清爽版 B1 主角背景**（18～20 岁灰石镇吃百家饭长大的跑腿青年，账目分明、踏实护短、不油腻，心愿是攒钱买车去看真正的海）与**外观 A（清爽荒野旅人风）**（深炭灰／深靛蓝半长开衩风衣配暖锈橙里布 + 浅沙米色防沙围巾与挂颈风镜 + 跑腿小腰包），已同步写入[游戏设计纲要](docs/game-design.md)、[车队与家园](docs/design/convoy.md)与[人物与怪物](docs/art/characters.md)。

**画面校准与玩法定位纠偏（2026-12-20 确认：路线 A + 模式 E2 + 方案 L3）。** 画面表现回归 **《Threads of Time》与《歧路旅人》式 HD-2D 整景质感**，停止在第三方测试模型的局部穿插细节上继续内耗。玩法定位正式校准为**纯正王道废土战车 JRPG 为本（传统指令回合制 + 连贯大世界与主线），把「有限载重 + 高危古遗迹见好就收夺宝」降格为约 20% 轻度策略层**，不再采用「60% RPG / 40% 独立搜打撤循环」的旧口径；主线不靠刷遗迹卡进度（模式 E2），遗迹掉落采纳**方案 L3 总原则（砍掉碎材料配方树，以即用成品大件 + 极简通用稀罕改造核心／蓝图为主，辅以复兴大件与高价真相档案）**，具体清单与数值暂不定案，待垂直切片试玩后定。其余未写入代码的远期设定继续按**分层解冻**原则降级为草稿备查，用到再审。

**王道主线总纲与三代文明史已定案（2026-12-20 确认）。** 已写入[王道主线总纲](docs/design/story.md#王道主线总纲)：反派为「高墙／穹顶特权理事会 × 墙外执政代理势力」；怪物为世界原生古老异种经两次崩坏演化出多元生态；三代文明按**方案 H1** 衔接（第一文明同归于尽断能压入休眠 → 第二文明休眠期复兴却毁于内战并催生高墙权贵 → 当代高城强行重启第一文明深层能源奇观惊醒远古巨灾，引爆第三次崩坏）；主角为灰石镇普通跑腿／零活青年（取消修理工，无金手指）；核心剧情伙伴常驻车队营地，出战 4 席自由切换。已废弃的旧主线稿（《追山》《万家灯火》《铁棺里的人》、方案 E 及旧修理工兄弟故事）已从活跃文档库移除（留存于 Git 历史）。

**世界地图格局与三级探索分层已确认（2026-12-20）。** 废弃旧单陆块图，世界地图确认为非对称多大陆**方案 M1 · 布局 A**（[带标注概念海图](docs/world-map-labeled.png) · [无字原图](docs/world-map-concept.png) · [矢量图](docs/world-map.svg)）：偏西南狭长西陆起点、庞大东陆主大陆、偏西北破碎冰陆、偏东北深海裂谷旁孤立的高墙穹顶主岛与东南弧形外海岛链。跨海方式前期靠修通跨海残桥／滚装渡轮越过断桥海峡，中后期靠改装两栖战车／载车驳船自由跨海。探索密度确认为**方案 S2 三级点位分层法**（少而精的中心城镇 + 独立高危遗迹 + 不标海图的低成本荒野／外海小发现点），各层具体数量（`N_town / N_ruin / N_poi`）与总时长**均保留为变量**，待垂直切片实测单点工时与探索节奏后再定，不提前锁死配额。

**游戏名已确认为 Oldshore《旧岸》。** 人物和地点用英文原名、中文译名，见[中英专名表](docs/names.md)。角色具体名字为本轮工作用名。原仓库地址、应用标识、旧档路径与历史快照保留，避免影响跨机同步和续玩。

**[两次文明崩溃的大方向已确认](docs/design/story.md#历史时间线)。** 以[方案 A](docs/world-history.md#已确认的五项方向)为主，吸收 C 的师徒传承，保留 B 的局部兽群线索。第一次崩溃打断跨区制造，第二文明依靠工坊落地与技艺传承复兴，后来因地区分裂、交通和粮运危机下的过度集中再次瓦解。

**[第一文明与第一次崩溃已确认](docs/first-civilization.md#怪物怎样改变了第一次崩溃的结局)。** 第一文明在仿生、智能机械和工业上高度发达。自然灾害引发危机，怪物灾难是决定性因素之一。多地爆发战争，怪物没有统一指挥者。持续作战、灾害与人的选择共同瓦解了跨区工业。保留 Night of the Empty City「空城之夜」、战争遗迹与当代主线的呼应。具体灾种和场景演出仍可调整。

**[人类在世界中的位置已确认](docs/design/world.md#人类在世界中的位置)。** 人类曾在旧岸占据主导地位，世界上一直有更古老、超出人类理解的生命。少量非人智慧群体可以有自己的历史与文化。人类是否从诞生起就受到更庞大存在的影响，仍留作可能。这轮共识未指定最终敌人。

**[怪物与对手的设计方向已确认](docs/design/world.md#荒野里的怪物与对手)。** 怪物是核心冒险内容，起源多样，允许高度生物机械共生。人类对手有独立动机。[固定预设](docs/design/world.md#预设怪物与遭遇)按基础种、地区变种、特殊个体和传奇怪物扩充。游戏不模拟自主改装、进化或完整生态。数百种乃至上千种是远期设想，数量与[具体预设](docs/monsters-and-adversaries.md#预设怪物怎样保持新鲜感)待验证。首趟远征范围不变。

**更名复测。** 当前 Godot 项目、窗口标题、灰石镇中英文对白和手记已更新。无窗口检查通过，移动 152 项、路口 864 组、剧情与存档及翻译 509 项。Mac 重新导出 Oldshore.app，包名和本地签名检查通过，原应用标识不变。新译名的窗口排版与 Windows 实机尚未复测。

**[核心体验已确认](docs/design/principles.md#让自由生活和主线彼此支撑)。** 自由经营的废土人生和主线冒险同等重要。自由度以开放世界废土 RPG 为准，主线品质与情感投入向优秀的王道日式 RPG 看齐。希望玩家愿意在这里生活上百小时，也希望这段冒险能触动玩家自己的记忆，长久留在心里。完整游戏的实际游玩时长与情感体验仍待验证。

**[创作宣言](docs/game-design.md#创作宣言)与[故事主题](docs/game-design.md#故事主题)已确认。** 核心是人生只有一次，要有勇气去做自己真正想做的事。重新开始的希望和对陪伴之人的珍惜支撑故事的情感。对远方的向往、普通人也能留下的美好贯穿旅程。[主题推演](docs/story-theme.md)中的具体人物选择和情节仍待讨论。

**[创作时始终记住的五件事](docs/design/principles.md#创作时始终记住的五件事)已确认。** 有值得向往的远方、值得珍惜的人、值得骄傲的成长、愿意回去的地方，以及在旅途结束时仍会留恋的人生。

**已确认。** 暂停大规模设定讨论，由实际开发和试玩推动取舍。v0.6.x 工程整理后，在 v0.7 前验证画面品质，再优先打通首趟完整远征。垂直切片验收通过后才批量制作地图和内容。下表的待讨论项保留备查，当前顺序见[开发路线](docs/roadmap.md)。

**v0.6.x 工程整理已完成。** 已整理[工程与存档边界](docs/technical-design.md)、[美术规范与验收](docs/art-bible.md)和[开发验收流程](AGENTS.md#开发与验收)。[五组研究样片](desktop/studies/v06/README.md)已独立归档并重放。当前原型从干净副本完成 [Mac 检查与打包复测](desktop/README.md#工程整理复测)。低精度档一次长停顿待跟踪，Windows 实机和真人试玩仍待验证。

**人物美术目标已确认。** 远看有轮廓，近看有神情，静止有性格，行动有生命力，光影有立体感。[二维像素人物](docs/art/characters.md)的绘制尺寸、多方向动画与受光效果待验收。

**[世界主线方向已确认](docs/design/story.md)。** 文明复苏、旧设施重启、两次崩溃的历史真相和危险的废土冒险共同构成主线。不同出身带着各自的私人动机参与同一段故事。主线可以长期搁置，有完整结局，通关后继续自由生活。变异怪物和荒野奇遇也能让玩家专程出发。

**以下为已降级的旧主线与旧主角出身记录（2026-12-20 前，供追溯，不再约束现行开发）。** 原《追山 · 万家灯火》、吉迪恩与老猎人关系、方案 E，以及卡尔早期的修理工身份与双燕修理铺旧稿均保留在对应文档中备查。

**画面验收后的 v0.7 建议，尚未开发。** 先走通一件物品从柜子到背包再到车上的过程，接着验证小屋进出、出镇往返与读档。先检查重复领取、容量不足和切图丢货，沿用同一套规则到西岸货站。后续版本号与具体范围仍可调整。

## 接手时从这里开始

先读 [README](README.md) 和[游戏设计纲要](docs/game-design.md)。具体规则按[分册目录](docs/game-design.md#设计分册)查阅和更新。设计方向以各分册中的「共识」为准，路名、数量、时长等提案仍可调整。保持「艰难复苏，玩家是希望的星火」的基调，控制系统复杂度。

| 状态 | 工作 | 结果或下一步 |
| --- | --- | --- |
| 已整理 | 游戏设计纲要 | [总览与分册目录](docs/game-design.md#设计分册) · [世界观与剧情索引](docs/story-guide.md) · [设计原则](docs/design/principles.md) |
| 已确认 | [核心体验](docs/game-design.md) | 玩家可以自由选择在废土上成为什么样的人、做哪些事、过怎样的一生。 |
| 已确认 | [平台与画面形式](docs/design/principles.md#体验定位) | 在 Mac 上开发和试玩，优先兼顾 Windows PC 发行。全作采用 HD-2D，将像素美术与立体空间结合。 |
| 已确认 | [美术方向与世界观](docs/design/presentation.md#美术方向与世界观) | 近处有人间烟火，远处有文明遗迹，天地之间留有想象。以当地废土设定为先，宁可少画，也不添错。 |
| 已确认 | [全作画法、世界气质与地区差异](docs/design/presentation.md#美术方向与世界观) | 偏拟真的日系二次元像素美术，带有浪漫主义色彩的废土。全作统一画法，允许地区风格显著不同。 |
| 工作规范已整理，待试玩 | [灰石镇整景验收](docs/art-bible.md#建议的试玩检查项) | 按原机位与同一路线比较，记录操作误判、同屏风格、性能与返工成本。用户判断是否达到[画面品质目标](docs/art-bible.md#画面品质目标)。 |
| 已确认 | [探索视角](docs/design/presentation.md#探索镜头与街区驾驶) | 徒步和驾驶共用正向俯视的正交镜头，水平旋转 0°、俯角 38°。转弯、掉头时镜头朝向固定。取景远近和遮挡处理仍可验证。 |
| 已确认 | [城镇布局与人车通行](docs/design/exploration.md#城镇布局与人车通行) | 主干道清晰，内部街区自然生长。建筑可错落布置，朝向和进深各异。车辆可达主要设施，部分区域须下车探索。历史、地理和生计决定城镇形态，各地按需采用多楼层、坡道、屋顶和地下空间。 |
| 已确认 | [进入建筑与室内探索](docs/design/exploration.md#进入建筑与室内探索) | 大部分建筑可进入，普通民宅默认自由进出，少数地点可设任务或其他条件。允许翻找柜子、箱子并拿取居民物品。 |
| 已确认 | [建筑进出、尺度与制作方式](docs/design/exploration.md#进入建筑与室内探索) | 普通小型建筑优先无缝进入，大型复杂建筑采用独立场景。内外尺寸基本相符，独立室内可适度扩大。基础结构模块化，关键特色由人工设计。 |
| 待验证 | [灰石镇民宅试验](docs/design/exploration.md#进入建筑与室内探索) | 已对照两种进屋画面。实际加载、室内碰撞、物品状态存读档和出门时人车位置尚待验证。 |
| 已确认 | [物品所有权与居民反应](docs/design/exploration.md#物品所有权与居民反应) | 居民按物品意义和自身性格作出反应。被发现后执意拿走可影响人物关系、部分交易与委托，特殊事件另行设计。若无人发现，居民不知道是谁拿的，少量重要物品的缺失仍会产生实际影响。 |
| 待讨论 | [住宅与容器交互](docs/design/exploration.md#进入建筑与室内探索) | 具体进入条件、物品归属与拿取许可的提示、目击判定、归还与补偿、容器是否补充及补充时机。 |
| 已确认 | [游戏设计讨论规范](AGENTS.md#游戏设计讨论规范) | 从具体问题出发，查证相关作品，分析适用性，比较方案，说明推荐理由和验证方法。区分事实、开发者观点、设计推论与原创提案。 |
| 已确认 | [原创性原则](docs/design/principles.md#原创性) | 以 Oldshore 的设计共识为先，借鉴体验、独立设计规则。后续讨论按[三项检查](AGENTS.md#原创性)评估每个系统。 |
| 已绘制 | 大陆与北岸路线草图 | [大陆地图](docs/world-map.svg) 和 [北岸路书](docs/north-shore.svg) |
| 已确认 | [车队编成与共乘](docs/design/convoy.md#车队编成与共乘) | 4 个正式出战名额由各类伙伴平等使用。已确定座位与载重、动物同行、共乘参战和自动编成的基本规则。 |
| 已确认 | [回合制战斗](docs/design/combat.md) | 全队下指令，按速度执行。每名可行动的角色默认一回合一次行动。战斗撤退和远征撤离分开处理。 |
| 已确认 | [角色技能与车辆改装](docs/design/combat.md#角色技能与车辆改装) | 角色学技能，车辆靠装备、改装和少量固有特性成长。单人可用完整基础功能，共乘者可以使用自己的技能。 |
| 已确认 | [车辆成长与改装](docs/design/convoy.md#车辆成长与改装) | 通过更换零件和改装车体改变用途与可达路线。货物计入载重，每辆车保留自己的履历。车型有性能差距，旧车可深度改装。 |
| 已确认 | [基础属性与后天特质](docs/design/characters.md#基础属性与后天特质) | 力量影响搬运，体质影响承伤，反应影响行动先后，感知影响线索察觉。亲和、技艺、意志不单列。角色可以通过亲身经历获得后天特质。 |
| 已确认 | [人物成长](docs/design/characters.md#角色从哪里来又能成为什么人) | 保留人物等级，结合力量、体质、反应、感知四项基础属性和专业熟练度培养角色。 |
| 已确认 | [职业身份与自学](docs/design/characters.md#职业身份与自学) | 取消独立职业等级和职业经验条，保留职业身份。可以自学成才，凭本领与经历获得认可，也可以拜师或取得认证。 |
| 已确认 | [专业熟练度](docs/design/characters.md#专业熟练度) | 驾驶、徒步战斗、机械、医疗、探索、商贸共六项。通过有效实践和学习成长，以开放新技能的学习机会为主，数值提升为辅。 |
| 已确认 | [技能学习与装备](docs/design/characters.md#技能学习与装备) | 战斗技能有槽位限制，徒步与驾驶各存一套并自动切换。乘员使用徒步配置中标明「乘员可用」的技能。生活与探索技能学会后永久可用。 |
| 已确认 | [技能消耗与恢复](docs/design/combat.md#技能消耗与恢复) | 精简混合制。主动技能消耗一次行动，最多再加短冷却或物资消耗中的一项。大招只有在特定战斗条件下才能使用。 |
| 已确认 | [战后状态](docs/design/recovery.md#打完这一场以后) | 战斗结束时冷却清除，角色生命值完全不自动恢复。车况和剩余补给延续到下一场遭遇。 |
| 已确认 | [生命值、倒地与重伤](docs/design/recovery.md#生命值倒地与重伤) | 生命值之外只记录单一重伤状态。无重伤时倒地可在战斗中救起，救起后留下重伤。带着重伤倒地只能等到战后救起，换一场战斗或补满生命值都不会解除重伤。 |
| 已确认 | [医疗、救援与重伤恢复](docs/design/recovery.md#医疗救援与重伤恢复) | 基础治疗和救援不要求医师身份。按生命上限比例恢复，符合条件必定救起，战斗中被救起后下回合行动。重伤仅在战斗外通过城镇服务或野外专业技能解除。 |
| 已确认 | [伤员运输与外部救援](docs/design/recovery.md#伤员运输与外部救援) | 自动协助搬运倒地伙伴，减少徒步可带的货物。上车后伤员占座，体重不计入车辆载重。无法自行撤离时提供外部救援。 |
| 已确认 | [命中与闪避](docs/design/combat.md#命中闪避与暴击) | 人车共用规则，命中与闪避合并判定。常规结果为完整命中或擦中，特殊条件下才会完全闪避。差异优先来自专业熟练度、装备、技能与特质。 |
| 已确认 | [伤害浮动与暴击](docs/design/combat.md#命中闪避与暴击) | 普通伤害小幅浮动，技能稳定性有别。玩家自然暴击与条件暴击并存且不叠加。敌人以明确条件触发暴击为主，重要威胁提前预告。 |
| 已确认 | [伤害属性与异常状态](docs/design/combat.md#伤害属性与异常状态) | 常规、热能、低温、电能、声波、腐蚀六种属性，采用中等克制。伤害属性与异常状态独立判定，准备得当能明显提高效率。 |
| 已确认 | [废土生物与机械图鉴](docs/design/combat.md#废土生物与机械图鉴) | 纳入图鉴。记录哪些信息、怎样发现与解锁、如何帮助远征整备仍待讨论。 |
| 已确认 | [数值设计原则](docs/design/principles.md#数值设计原则) | 所有影响平衡的参数都要有可复算的依据。[数值推导与验证](docs/balance.md)记录试算过程和旧稿示例的验证条件。 |
| 已确认 | [战斗节奏与 Boss 分级](docs/design/combat.md#战斗节奏与-boss-分级) | 普通遭遇 1～3 回合，精英 4～6，普通 Boss 7～10，重要剧情 Boss 10～15，隐藏与终极 Boss 单独设计。徒步与车战共用目标，允许提前取胜。 |
| 已确认 | [弱敌快速处理](docs/design/combat.md#弱敌快速处理) | 支持战斗内自动战斗、加速与快速结算。后续验证实力明显领先时在大地图直接处理弱敌。 |
| 已确认（2026-12-20 校准） | [人物防御与装备（路线 A + 方案 L3）](docs/design/equipment.md) | 人物携带改用简洁有限格（任务物与货币不占格，不逐件算小数点重量）；遗迹掉落以即用成品大件 + 极简通用改造核心／蓝图为主，砍掉满地碎材料配方树。旧版词条、三档品质、九／十槽与复杂制作稿已移除或降级备查，待垂直切片后再定细节。 |
| 已确认 | [装备外观与功能改造](docs/design/equipment.md#装备外观与功能改造) | 真实穿戴（由原创模块化 3D 素体驱动换装），主要外套、围巾与装备轮廓在 38° 探索视角可辨认。具体地方手艺样式留待垂直切片后扩充。 |
| 已确认 | [后期探索区域](docs/design/expedition.md#永久性遗迹与可反复挑战的高危区域) | 永久性遗迹与可反复挑战的高危禁区并存（模式 E2：不锁主线，靠四类商店买不到的高回报驱动）。具体地点、清单与数值待定。 |
| 待讨论 | [玩家为什么还想再出发](docs/long-term-play.md) | 保留作中后期探索与重玩动机参考，待垂直切片后按实机反馈取舍。 |
| 待讨论 | [废土人生与远征收获](docs/expedition-rewards.md) | 保留作远期参考；现行掉落原则以方案 L3 为准。 |
| 待验证 | [人物防御试算](docs/balance.md#人物防御试算) | 复核防具能否多保留一次行动机会、预告暴击是否仍值得防御，以及穿戴、装包和上下车时是否重复计重。 |
| 待验证 | [战斗用时与远征节奏](docs/balance.md#战斗用时试算) | 区分下令、思考和演出用时。用西岸货站的不同路线核对累计战斗时间，重访时对比快速处理前后的损耗和收益。 |
| 待验证 | [命中与暴击试算](docs/balance.md#命中与暴击试算) | 比较不同编成下的暴击频率与多打一轮的风险。概率、倍率和浮动范围仅作试算，敌人自然暴击是否保留待定。 |
| 待验证 | [中等克制的实战收益](docs/balance.md#中等克制能省出一次行动吗) | 比较西岸货站车战、徒步与连续遭遇中的行动次数、补给消耗和撤离选择。属性倍率、命中、暴击和伤害浮动尚未定值。 |
| 待验证 | [医疗补给与伤员撤离](docs/design/playtests.md#医疗补给与撤离) | 在西岸货站比较不同熟练度、补给余量和搬运负担下的选择，验证无医师、无补给或无人能驾驶时的返程与救援流程。 |
| 待验证 | [大招与远征补给](docs/design/playtests.md#战斗节奏与技能) | 用西岸货站的两场连续遭遇验证大招条件是否清楚、冷却时长与物资用量是否合适，以及少量生命损耗会不会频繁迫使队伍回城。 |
| 待验证 | [熟练度与技能学习](docs/design/playtests.md#人物成长与装备) | 用电机委托和北岸跑商比较学会进阶技能前后的选择，验证各阶段门槛和成长速度。 |
| 待验证 | [共乘与分乘](docs/design/playtests.md#车队与回收) | 纸面推演三人一犬的一回合，检查每名伙伴能做什么、要下几次指令。 |
| 待验证 | 改装、载重与撤离 | 用同一辆车的两种配置跑[灰石镇电机委托](docs/design/expedition.md#灰石镇与首趟远征)，比较能带回的货物和撤离时机，检查交付记录是否归到实际运送电机的车辆。 |
| 待讨论 | 战败回收 | 走一遍战败后找回第一辆车的流程，确认没有现金和备用车时也能再出发。 |
| 已确认 | [开发分工与品质目标](docs/design/presentation.md#开发方式与实机验证) | Codex 主开发与自测，用户负责方向与试玩验收。小范围优先打磨画质，验证自动化能力。 |
| 已确认 | [街区驾驶](docs/design/presentation.md#探索镜头与街区驾驶)与[主角试作方向](docs/design/presentation.md#人物设计与试作) | 按屏幕方向行驶，开阔处自动短转身，窄巷直接退回。主角从个人背景和故事重新设计，服装和体态辨人，眉眼与神色传情。 |
| 已确认 | [灰石镇复建方向](docs/design/presentation.md#灰石镇的街景与远景) | 旧城骨架上复建，沿街开店，主路保持畅通。上层残楼要有高低变化，停车后远景依然有动静。 |
| 已跑通 | [灰石镇回潮 v0.5](desktop/README.md) | Godot 4.8，Apple 芯片 Mac。按 T 切换远景水位。固定机位检查鸟群、水面和楼体位置，保留 119 项移动检查和 864 组路口检查。 |
| 历史对照 | [晚风旧景](desktop/previews/tide/fine.png)、[回潮](desktop/previews/brine/fine.png)和[退水](desktop/previews/brine/dry.png) | 检查能否看出干湖床局部回潮，水面和厂房是否让人误认成东部沉没都市。具体水位和构图仍在试验，未接入远征路况。 |
| 已确认 | [首趟远征开发引擎](docs/design/presentation.md#开发方式与实机验证) | 采用 Godot，后续技术选择保留空间。Windows 尚待实机验证。 |
| 已实现，待试玩 | [灰石镇 · 两只碗 v0.6](desktop/README.md) | 麦克师傅、诺拉婶和芬恩在门前干活。玩家能取回电机铭牌拓印，另外可替司机捎话，留灯或送面。支持手记、自动与手动存档。人物、对白和分支均为本轮试作。 |
| 已实现，待试玩 | [步行、奔跑与驾驶](desktop/README.md#赶路与停车) | 徒步按住 Shift 奔跑。北岸公路同程 23.45 米，60 Hz 下步行 6.43 秒、奔跑 4.02 秒、汽车从静止起步 2.35 秒。转向和窄路保留原限速。 |
| 已实现，待校对 | [文案与多语言](desktop/README.md#扩展与本地化) | 简中与英文可在对话中切换。用两种语言检查对白、选项、招牌、手记和存档。正式发行语种待定。 |
| 待开发 | [出镇、找电机与返程](docs/design/expedition.md#灰石镇与首趟远征) | 优先接通整备、出镇、遭遇、装车、撤离或救援、回镇与再出发。按[首趟远征](docs/design/expedition.md#怎么判断这轮原型值得继续扩展)验收。 |

## 通过 GitHub 同步

Linux 开发机、独立 3D 资产任务机、Mac 验证机与 Windows 端都通过 [Excelius-Wang/Fun_G](https://github.com/Excelius-Wang/Fun_G) 的 `main` 分支交换已提交的改动（三端分工见[工程说明](docs/technical-design.md#多机协作与验证边界)）。只保存文件或在本地提交，另一台电脑还看不到更新。保留 `.git` 目录，在对应机器的代理或编辑器中打开项目根目录。大体积模型权重、中间 3D 文件与构建产物留在 Git 忽略目录，不提交仓库。

### 首次在 Windows 上使用

以下两种方式任选其一，需要安装 Git。

**电脑上还没有项目**，在 PowerShell 中克隆到指定位置。

```powershell
git clone --branch main https://github.com/Excelius-Wang/Fun_G.git D:\Projects\Fun_G
```

**已经解压了带 Git 历史的 v0.5 本地包**，先检查分支、工作区和远程名称。

```powershell
Set-Location D:\Projects\Fun_G
git status --short --branch
git remote
```

仅在当前分支为 `main`、没有未提交修改且尚无 `origin` 时执行下面三条命令。若已有同名远程仓库，先核对地址。若本地有修改，先保留并提交这些改动。

```powershell
git remote add origin https://github.com/Excelius-Wang/Fun_G.git
git fetch origin --tags
git branch --set-upstream-to=origin/main main
```

### 日常工作

1. 开始前用 `git status` 核对当前分支和改动。在干净的 `main` 上执行 `git pull --ff-only`。
2. 编辑 `docs/` 下的 Markdown 或 SVG 源文件。确定一项设计后，把结论和待验证部分写入纲要，同步更新本页进度。保留 [v0.5 离线快照](docs/archives/Fun_G-design-v0.5.html)。
3. 检查差异和文档链接，选择本次改动的文件提交，执行 `git push origin main`。切换电脑时，先在新电脑上拉取。
4. 如果分支已经分叉，先用 `git log --oneline --left-right HEAD...origin/main` 确认双方提交，再处理合并，避免强制推送覆盖另一端的工作。
