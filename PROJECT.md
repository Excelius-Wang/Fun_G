# Fun_G 项目进度

当前处于概念设计阶段。第一份 Git 存档为 `design-v0.5`，包含游戏设计纲要与两张地图。项目尚未选定引擎，没有可运行的游戏程序。

## 接手时从这里开始

先读 [README](README.md)，再查 [游戏设计纲要](docs/game-design.md)。设计方向以纲要中的「共识」为准，路名、数量、时长等提案仍可调整。保持「艰难复苏，玩家是希望的星火」的基调，控制系统复杂度。

| 状态 | 工作 | 结果或下一步 |
| --- | --- | --- |
| 已整理 | 世界观、玩法和设计原则 | [设计纲要](docs/game-design.md#设计原则与开发顺序) |
| 已绘制 | 大陆与北岸路线草图 | [大陆地图](docs/world-map.svg) 和 [北岸路书](docs/north-shore.svg) |
| 已确认 | [车队编成与共乘](docs/game-design.md#车队编成与共乘) | 4 个正式出战名额由各类伙伴平等使用。已确定座位与载重、动物同行、共乘参战和自动编成的基本规则。 |
| 待讨论 | 共乘时怎样分配战斗行动 | 用三人一犬走一回合，比较驾驶员和乘员各能做什么、需要几次操作，见[待定问题](docs/game-design.md#下一轮需要决定的事)。 |
| 待讨论 | 载重、撤离与战败回收 | 用[灰石镇电机委托](docs/game-design.md#灰石镇与首趟远征)走一遍成功与失败的路径 |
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
