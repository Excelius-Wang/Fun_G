# Fun_G 项目进度

当前处于概念设计阶段。第一份 Git 存档为 `design-v0.5`，包含游戏设计纲要与两张地图。项目尚未选定引擎，没有可运行的游戏程序。

## 接手时从这里开始

先读 [README](README.md)，再查 [游戏设计纲要](docs/game-design.md)。设计方向以纲要中的「共识」为准，路名、数量、时长等提案仍可调整。保持「艰难复苏，玩家是希望的星火」的基调，控制系统复杂度。

| 状态 | 工作 | 结果或下一步 |
| --- | --- | --- |
| 已整理 | 世界观、玩法和设计原则 | [设计纲要](docs/game-design.md#设计原则与开发顺序) |
| 已确认 | [原创性原则](docs/game-design.md#原创性) | 以 Fun_G 的设计共识为先，借鉴体验、独立设计规则。后续讨论按[三项检查](AGENTS.md#原创性)评估每个系统。 |
| 已绘制 | 大陆与北岸路线草图 | [大陆地图](docs/world-map.svg) 和 [北岸路书](docs/north-shore.svg) |
| 已确认 | [车队编成与共乘](docs/game-design.md#车队编成与共乘) | 4 个正式出战名额由各类伙伴平等使用。已确定座位与载重、动物同行、共乘参战和自动编成的基本规则。 |
| 已确认 | [回合制战斗](docs/game-design.md#回合制战斗) | 全队下指令，按速度执行。每名可行动的角色默认一回合一次行动。战斗撤退和远征撤离分开处理。 |
| 已确认 | [角色技能与车辆改装](docs/game-design.md#角色技能与车辆改装) | 角色学技能，车辆靠装备、改装和少量固有特性成长。单人可用完整基础功能，共乘者可以使用自己的技能。 |
| 已确认 | [车辆成长与改装](docs/game-design.md#车辆成长与改装) | 通过更换零件和改装车体改变用途与可达路线。货物计入载重，每辆车保留自己的履历。车型有性能差距，旧车可深度改装。 |
| 已确认 | [基础属性与后天特质](docs/game-design.md#基础属性与后天特质) | 力量影响搬运，体质影响承伤，反应影响行动先后，感知影响线索察觉。亲和、技艺、意志不单列。角色可以通过亲身经历获得后天特质。 |
| 已确认 | [人物成长](docs/game-design.md#角色从哪里来又能成为什么人) | 保留人物等级，结合力量、体质、反应、感知四项基础属性和专业熟练度培养角色。 |
| 已确认 | [职业身份与自学](docs/game-design.md#职业身份与自学) | 取消独立职业等级和职业经验条，保留职业身份。可以自学成才，凭本领与经历获得认可，也可以拜师或取得认证。 |
| 已确认 | [专业熟练度](docs/game-design.md#专业熟练度) | 驾驶、徒步战斗、机械、医疗、探索、商贸共六项。通过有效实践和学习成长，以开放新技能的学习机会为主，数值提升为辅。 |
| 待验证 | [熟练度与技能学习](docs/game-design.md#下一轮需要决定的事) | 用电机委托和北岸跑商比较学会进阶技能前后的选择，验证各阶段门槛和成长速度。 |
| 待验证 | [共乘与分乘](docs/game-design.md#下一轮需要决定的事) | 纸面推演三人一犬的一回合，检查每名伙伴能做什么、要下几次指令。 |
| 待验证 | 改装、载重与撤离 | 用同一辆车的两种配置跑[灰石镇电机委托](docs/game-design.md#灰石镇与首趟远征)，比较能带回的货物和撤离时机，检查交付记录是否归到实际运送电机的车辆。 |
| 待讨论 | 战败回收 | 走一遍战败后找回第一辆车的流程，确认没有现金和备用车时也能再出发。 |
| 尚未开始 | 引擎选型与 PC 原型 | 用[首趟远征的验证目标](docs/game-design.md#怎么判断这轮原型值得继续扩展)检验方案 |

## 通过 GitHub 同步

云端和本地通过 [Excelius-Wang/Fun_G](https://github.com/Excelius-Wang/Fun_G) 的 `main` 分支交换已提交的改动。只保存文件或在本地提交，另一台电脑还看不到更新。保留 `.git` 目录，在本地 Codex 或编辑器中打开项目根目录。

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
