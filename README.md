# Oldshore《旧岸》

[游戏设计纲要](docs/game-design.md) · [王道主线总纲与三代文明史](docs/design/story.md#王道主线总纲) · [世界与多大陆海图](docs/design/world.md) · [故事与文案索引](docs/story-guide.md)

[English names · 中英专名表](docs/names.md) · [项目进度](PROJECT.md) · [开发路线与验收](docs/roadmap.md) · [带标注海图](docs/world-map-labeled.png) · [矢量海图](docs/world-map.svg)

《旧岸》是一款面向 PC 开发的原创科幻废土王道战车 RPG（传统指令回合制，兼有约 20% 有限载重与高危古遗迹见好就收策略层）。全作采用 [HD-2D 美术方向](docs/art-bible.md)（主要参考《Threads of Time》，辅以《歧路旅人Ⅱ》《星之海》《勇者斗恶龙Ⅲ HD-2D》，见[画面参考](docs/studies/visual-references.md)），人物采用 2K 精绘像素精灵与高清半身立绘。两次文明崩溃后，人们正艰难复苏。荒野依然危险，玩家是这片废土上希望的星火。

> [近处有人间烟火，远处有文明遗迹，天地之间留有想象](docs/design/presentation.md#美术方向与世界观)

[灰石镇 v0.7 原型 · 运行与操作](desktop/README.md) · [实机截图](desktop/previews/people/xu.png) · [Godot 工程](desktop/godot/project.godot)

首趟远征用 Godot 开发。目前可以在镇里帮麦克师傅取张拓印，顺路看看面摊那两只碗是给谁留的。也能进修理铺、公共宿舍和看守人废屋，开车去西岸货站搬货回来。按 J 翻手记，按 B 看行囊，按 I 切换简体中文和英文。

**开发进度**　v0.7 物品与往返已在开发机跑通，等 Mac 实机验收。随后接通电机交付与回合战斗，走完首趟远征，等垂直切片验收后再批量制作地图和内容。

[开发路线与验收](docs/roadmap.md) · [工程说明](docs/technical-design.md) · [HD-2D 制作规范与验收](docs/art-bible.md) · [历史归档](docs/archives/README.md)

**在这片废土上，成为什么样的人、做哪些事、过怎样的一生，都由你自己选。**

> 这片废土足够辽阔，容得下这些不同的梦想。
>
> 而你，想要过怎样的一生？

[阅读完整创作宣言](docs/game-design.md#创作宣言) · [故事主题](docs/game-design.md#故事主题)

我们希望你愿意花上百小时经营自己的废土人生，也能在主线里感受到王道日式 RPG 的热血与感动。多年以后，或许你还记得曾和谁一起出发，为什么有一次非得掉头回去。

你可以驾驶车队跑商、追踪悬赏，也可以深入遗迹，寻找旧文明的秘密。有时你只是从一座废弃货站拉回一台旧电机。下次经过镇口，那辆天天往镇里送水的车，已经装满了水，准备去更远的村子。

主线围绕文明复苏、旧设施重启与两次文明崩溃的真相展开。不同出身的主角各有上路的理由。路上有变异怪物、失联的车队，也有值得专程回来一趟的发现。你可以把主线放下很久，回头再接着走。故事有结局，结局之后仍可以在废土生活。

## 故事发生在哪里

纪年 157 年。世界有原创的地理与历史，沿途却能认出熟悉的收费站、旧铁路和港口。当前提案从「旧岸大陆」的灰石镇开始。镇外那片白得晃眼的平地曾是一座内海。有人靠沿岸公路运盐，有人循着旧航标把车开上干湖床，也有人想查清最后一班列车究竟去了哪里。

[查看大陆与首趟远征示意图](docs/world-map.svg) · [阅读各地区的聚落、商路与历史线索](docs/design/world.md)

大陆图标出三块主大陆和主要地区。放大 [灰石镇到白盐港的北岸路书](docs/design/exploration.md#北岸路书)，可以看到同一段旅程里的集市、驿站、旧车场、两处高危区，以及一条藏在干湖床上的回家近路。

## 一次远征

> 车上已经装了一台能让镇里水泵重新运转的旧电机。隔壁站台上，失踪商队的货车还在发出求救信号。车上的装甲大概只够再撑一场遭遇。现在把电机送回去，还是冒险过去看看？

这是想用原型验证的选择。玩家以自己的方式在废土生活，每次出发时的准备、途中承担的风险和最终带回的东西，都会影响下一次旅行。

## 设计文档

[游戏设计纲要](docs/game-design.md)介绍核心体验、创作宣言和故事主题。[分册目录](docs/game-design.md#设计分册)按主题收录设计共识、可选方案和待验证问题。

- **世界与故事**　[世界与地图](docs/design/world.md) · [主线与文明史](docs/design/story.md) · [故事原稿与文案](docs/story-guide.md)
- **首趟远征**　[灰石镇与西岸货站](docs/design/expedition.md#灰石镇与首趟远征) · [城镇与旅行](docs/design/exploration.md) · [车队与家园](docs/design/convoy.md)
- **角色与遭遇**　[人物与伙伴](docs/design/characters.md) · [装备](docs/design/equipment.md) · [战斗](docs/design/combat.md) · [医疗与救援](docs/design/recovery.md)
- **设计与验证**　[设计原则](docs/design/principles.md) · [美术与操作](docs/design/presentation.md) · [待验证的问题](docs/design/playtests.md) · [数值推导](docs/balance.md) · [讨论规范](AGENTS.md#游戏设计讨论规范)

**哪份文档算数。** `docs/` 根目录、`docs/design/` 和 `docs/art/` 是现行文档。`docs/studies/` 是参考研究。`docs/archives/` 是历史记录，不作依据。最新内容以 GitHub 的 `main` 分支为准。[v0.5 离线阅读版](docs/archives/Fun_G-design-v0.5.html)内嵌两张地图，保留当时的设计，下载后可直接用浏览器打开。
