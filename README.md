# Fun_G

[项目进度](PROJECT.md) · [GitHub 同步](PROJECT.md#通过-github-同步) · [游戏设计纲要](docs/game-design.md) · [大陆地图](docs/world-map.svg) · [北岸路书](docs/north-shore.svg)

一款开发中的原创 2.5D 废土角色扮演游戏，首选平台为 PC。两次文明崩溃后，人们正艰难复苏。荒野依然危险，玩家是这片废土上希望的星火。

> [近处有人间烟火，远处有文明遗迹，天地之间留有想象](docs/game-design.md#美术方向与世界观)

[灰石镇 · 两只碗 v0.6 · 运行与操作](desktop/README.md) · [实机截图](desktop/previews/people/xu.png) · [Godot 工程](desktop/godot/project.godot)

首趟远征用 Godot 开发。目前可以在镇里帮梁师傅取张拓印，顺路看看面摊那两只碗是给谁留的。按 J 翻手记，按 I 切换简体中文和英文。镇外的西岸货站还没开放。

**开发进度**　v0.6.x 工程整理已完成。下一步在 v0.7 前验证灰石镇画面品质，随后优先打通首趟完整远征，等垂直切片验收后再批量制作地图和内容。

[开发路线与验收](docs/roadmap.md) · [工程说明](docs/technical-design.md) · [美术方向与验证草案](docs/art-bible.md) · [研究样片归档](desktop/studies/v06/README.md)

**在这片废土上，成为什么样的人、做哪些事、过怎样的一生，都由你自己选。**

你可以驾驶车队跑商、追踪悬赏，也可以深入遗迹，寻找旧文明的秘密。有时你只是从一座废弃货站拉回一台旧电机。下次经过镇口，那辆天天往镇里送水的车，已经装满了水，准备去更远的村子。

## 故事发生在哪里

纪年 157 年。世界有原创的地理与历史，沿途却能认出熟悉的收费站、旧铁路和港口。当前提案从「旧岸大陆」的灰石镇开始。镇外那片白得晃眼的平地曾是一座内海。有人靠沿岸公路运盐，有人循着旧航标把车开上干湖床，也有人想查清最后一班列车究竟去了哪里。

[查看大陆与首趟远征示意图](docs/world-map.svg) · [阅读八个地区的聚落、商路与历史线索](docs/game-design.md#世界历史与地图)

大陆图只标出八座代表聚落。放大 [灰石镇到白盐港的北岸路书](docs/game-design.md#北岸路书)，可以看到同一段旅程里的集市、驿站、旧车场、两处高危区，以及一条藏在干湖床上的回家近路。

## 一次远征

> 车上已经装了一台能让镇里水泵重新运转的旧电机。隔壁站台上，失踪商队的货车还在发出求救信号。车上的装甲大概只够再撑一场遭遇。现在把电机送回去，还是冒险过去看看？

这是想用原型验证的选择。玩家以自己的方式在废土生活，每次出发时的准备、途中承担的风险和最终带回的东西，都会影响下一次旅行。

## 设计文档

[《Fun_G 游戏设计纲要》](docs/game-design.md) 记录当前共识、建议和待定问题。讨论重要系统时，按[讨论规范](AGENTS.md#游戏设计讨论规范)查证案例、比较方案，逐项给出推荐理由和验证方法。

最新内容以 GitHub 的 `main` 分支为准。[v0.5 离线阅读版](docs/archives/Fun_G-design-v0.5.html) 内嵌两张地图，下载后可直接用浏览器打开。它保留发布时的内容。

- [设计原则与开发顺序](docs/game-design.md#设计原则与开发顺序) · [数值推导与验证](docs/balance.md)
- [研究笔记 · 玩家为什么还想再出发](docs/long-term-play.md) · [废土人生与远征收获](docs/expedition-rewards.md) · [人物装备与战利品](docs/gear-and-loot.md) · [装备品质、稀有度与等级](docs/equipment-quality.md)
- [一次远征与首个原型](docs/game-design.md#一次远征与首个原型) · [远征中的 Roguelike 元素](docs/game-design.md#远征中的随机性与物品组合) · [永久性遗迹与特殊高危区域](docs/game-design.md#永久性遗迹与可反复挑战的高危区域)
- [世界基调 · 艰难复苏与希望的星火](docs/game-design.md#艰难复苏与希望的星火)
- [世界规模、探索节奏与参考作品](docs/game-design.md#世界规模与探索节奏)
- [灰石镇与首趟远征](docs/game-design.md#灰石镇与首趟远征)
- [两次崩溃与隐藏主线](docs/game-design.md#两次崩溃与隐藏主线)
- [人物与伙伴](docs/game-design.md#人物与伙伴) · [职业身份与自学](docs/game-design.md#职业身份与自学) · [六项专业熟练度](docs/game-design.md#专业熟练度) · [四维基础属性与后天特质](docs/game-design.md#基础属性与后天特质)
- [人物防御与装备](docs/game-design.md#人物防御与装备) · [装备的四种乐趣](docs/game-design.md#装备的四种乐趣) · [独特装备与随机生成装备](docs/game-design.md#独特装备与随机生成装备) · [装备部位方案](docs/game-design.md#装备部位方案) · [人物防御试算](docs/balance.md#人物防御试算)
- [装备品质、稀有度与等级的共识](docs/game-design.md#装备品质稀有度与等级) · [装备外观与功能改造](docs/game-design.md#装备外观与功能改造) · [地区装备改造文化](docs/game-design.md#地区装备改造文化)
- [装备词条与随机生成](docs/game-design.md#装备词条与随机生成) · [词条研究笔记](docs/equipment-affixes.md) · [西岸货站的配装选择](docs/equipment-affixes.md#西岸货站的配装选择) · [指定词条组合的获取试算](docs/equipment-affixes.md#多等一条指定词条要付出什么)
- [装备制作与地方手艺](docs/game-design.md#装备制作与地方手艺) · [打造、培养和委托研究](docs/equipment-crafting.md)
- [技能学习与装备](docs/game-design.md#技能学习与装备) · [回合制战斗](docs/game-design.md#回合制战斗) · [技能消耗与恢复](docs/game-design.md#技能消耗与恢复) · [角色技能与车辆改装](docs/game-design.md#角色技能与车辆改装)
- [战斗节奏与 Boss 分级](docs/game-design.md#战斗节奏与-boss-分级) · [弱敌快速处理](docs/game-design.md#弱敌快速处理) · [战斗用时试算](docs/balance.md#战斗用时试算)
- [伤害属性与异常状态](docs/game-design.md#伤害属性与异常状态) · [废土生物与机械图鉴](docs/game-design.md#废土生物与机械图鉴) · [命中、闪避与暴击](docs/game-design.md#命中闪避与暴击)
- [生命值、倒地与重伤](docs/game-design.md#生命值倒地与重伤) · [医疗、救援与重伤恢复](docs/game-design.md#医疗救援与重伤恢复) · [伤员运输与外部救援](docs/game-design.md#伤员运输与外部救援)
- [车队编成与共乘](docs/game-design.md#车队编成与共乘) · [车辆成长与改装](docs/game-design.md#车辆成长与改装) · [两种基地](docs/game-design.md#两种基地的分工)
- [下一轮需要决定的事](docs/game-design.md#下一轮需要决定的事)

当前可以在灰石镇前街、南街和盐工巷步行、上下车和试驾，靠近店铺可查看当地人的生活线索。完整远征仍在设计与验证中，文档里的情境和数值需要通过后续试玩检验。
