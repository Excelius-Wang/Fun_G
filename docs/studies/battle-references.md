# 战斗界面和动效的参考游戏

[品质标准](../design/principles.md#品质标准) · [界面](../design/presentation.md#界面) · [第一场小车战](../../desktop/studies/first-fight/README.md) · [场景参考](visual-references.md)

用户 2026-12-24 提出，界面、战斗画面和动效也参考更现代的回合制游戏，例如《歧路旅人》系列和《崩坏：星穹铁道》。下面是调研后的名单。

**用户 2026-12-24 看过以后定的。** 战斗动画要精简，不能拖沓。特效和其余的设计由制作方按自己的审美去做，做出来一起看效果。

看的是官方商店页的截图、预告片和开发者访谈，没有实际上手玩。《星穹铁道》只看了 App Store 的宣传图，它的动作快慢没有量过。

## 看下来最明显的一件事

**现代回合制游戏把命令菜单放在行动的人身边，底下不再摆一排大框。** 《Threads of Time》《33号远征队》《女神异闻录3 Reload》《暗喻幻想》的截图都是这样。队伍状态缩成小头像加细条，靠在角落。《Threads of Time》和《33号远征队》一到打击画面就收起命令菜单，只留状态和行动顺序。

我们现在是底下三张纸条一字排开，更像上一代的摆法。这也是“留给场景的空间”只有 7 分的原因（设计推论）。

## 建议名单

| 游戏 | 学什么 | 不学什么 |
| --- | --- | --- |
| **[Threads of Time](https://store.steampowered.com/app/2090210/)**（2027 年发售） | 界面怎么摆：命令贴着角色，状态靠角落，底下一条细时间轴。打中时技能的颜色照亮半个场地 | 平滑的细字，我们用像素字 |
| **《歧路旅人》[Ⅱ](https://store.steampowered.com/app/1971650/)、[0](https://store.steampowered.com/app/3014320/)** | 打中那一下：光从目标身上炸开，场景压暗，近处光斑虚化，数字又大又斜 | 光太满，会把目标吞掉 |
| **[最终幻想 Resonance](https://store.steampowered.com/app/3259780/)**（用户 2026-12-26 加） | 放技能时命令菜单和队伍状态都收起，整个场地染上技能的颜色，连远处的树和草都亮了。行动顺序是顶上一条细线，头像挂在线的上下，一眼看出我方和敌方 | 光圈和射线铺满画面，看不清谁打了谁（官方截图里有一张）。人物的长特写。平滑字和半透明蓝面板 |
| **[崩坏：星穹铁道](https://hsr.hoyoverse.com/)** | 节奏和镜头：放大招先切近景，再回到全场 | 手机上的按钮摆法，3D 人物的长特写 |
| [合金弹头战略版](https://store.steampowered.com/app/1590760/) | 像素爆炸和像素坦克怎么画：火柱往上卷，底下一圈黑烟，白色尖角往外冲 | 四角都是厚框的界面 |
| [陷阵之志](https://store.steampowered.com/app/590380/) | 下令前把敌人要做什么、会伤多少全摆出来 | 棋盘和冷色面板 |
| [光与影：33号远征队](https://store.steampowered.com/app/1903340/) | 菜单跟着角色斜放，敌人出手时命令菜单收起，只留状态和按键提示 | 实时格挡，写实画风 |
| [超级机器人大战Y](https://store.steampowered.com/app/1909950/) | 开炮前驾驶员露脸喊一句，再切到机体 | 每次都放一整段的长动画 |

前四款是主标杆，逐项打分用。后四款各管一件事，做到那一项时才拿出来比。[《最终幻想战略版》](https://blog.playstation.com/?p=407831)继续当“下令前看得清”的标杆。它的新版把行动顺序[一直显示在画面上](https://noisypixel.net/final-fantasy-tactics-ivalice-chronicles-interview/)，导演说原版要翻菜单才看得到。

## 开发者怎么说

- **先看得懂，再谈花样。** 《陷阵之志》的 Justin Ma 说，为了清楚，他们[每次都愿意放弃很酷的点子](https://gamedeveloper.com/design/-i-into-the-breach-i-dev-on-ui-design-sacrifice-cool-ideas-for-the-sake-of-clarity-every-time-)（原文打不开，引自搜索摘要）。
- **按键反应不一定让回合制更爽。** 《星穹铁道》试过击破弱点时让玩家临场按键，主设计师 Chengnan An 说[实际玩起来拖慢了战斗](https://www.pockettactics.com/honkai-star-rail/quick-time-events)，后来去掉了。大招则可以[不按行动顺序，随时放出来](https://www.techradar.com/gaming/how-honkai-star-rail-rejuvenated-turn-based-rpgs-with-the-feel-of-action-games)。
- **运镜本身就是难点。** 《星穹铁道》制作人把[角色依次行动时的运镜](https://www.taptap.cn/moment/399955715017410932)列进开发中的难题。
- **像素画很花时间。** 《合金弹头战略版》的 Aurélien Loos 说[等距视角的像素画非常费时](https://www.kakuchopurei.com/?p=218691)，这是游戏延期的原因之一。

## 轮到谁谁动，还是全队先下令

**用户 2026-12-24 定：默认轮到谁谁动，全队先下令留作设置。** 两种都做出来了，中间一度改成默认先下令，当天又定回来。起因是用户看片子时发现“好像都是我们在打，怪物都没怎么打”。原来的写法是米娜、卡尔、小蟹、大蟹固定排队，我们总在前面。

**客观事实。**

- 《勇气默示录》初代和续作[四个人一次选完再一起打](https://goombastomp.com/whats-new-for-the-series-in-the-bravely-default-ii-demo/)，《勇气默示录2》改成各按速度行动。《勇者斗恶龙11》也从全员先选[改成轮到谁谁动](https://turnbasedlovers.com/originals/from-dd-to-today-the-shifts-of-turn-based-combat-in-rpgs/)。
- 早期《最终幻想》里几个人选了同一个敌人，它先倒了，[后面的人会打空](https://turnbasedlovers.com/originals/from-dd-to-today-the-shifts-of-turn-based-combat-in-rpgs/)。

**玩家和评测。** 上面那篇《勇气默示录2》试玩文章说，新做法让人更能掌控局面，再也不会选好了治疗，人却先倒下。它也抱怨看不到行动顺序，不好计划。另一位评测者觉得[随机感变强，策略变弱](https://www.nintendoworldreport.com/review/56530)。

**开发者观点。** 《勇气默示录2》的制作人高桥真志说，去掉顺序表是[怕玩家为了猜先后想得太复杂](https://gonintendo.com/stories/377206-bravely-default-ii-devs-explain-why-they-dropped-the-traditional)，后来不少玩家希望加回来。《暗喻幻想》的战斗策划后藤健一说，回合制不受欢迎的一个原因是[战斗变得像做杂活](https://www.rpgsite.net/feature/17065-atlus-discusses-the-potential-of-turn-based-battle-systems-through-the-lens-of-metaphor-refantazio)。没查到《勇气默示录2》和《勇者斗恶龙11》解释为什么改成轮流行动。

**设计推论。** 先下令的乐趣，一半来自“不知道计划成不成”。我们下令前就把伤害和结果都标出来，悬念没了，松手以后只剩等。轮到谁谁动，按下去就响，怪也能插进来还手。代价是一回合要弹几次菜单，所以怪的动作要短，顺序要一直显示。

**先下令留作设置，也要补上它的短处。** 选完到人动起来，中间不能有空等，卡尔最久等 1.9 秒，原来是 2.6 秒。给后面的人下令时，要看得出前面的怪会先咬到、前面的人选了什么。

## 看过但不建议

- **《女神异闻录》系列、《暗喻幻想》**：界面很有个性，可它靠大字、斜切和红黑撞色，用户已确认不适合我们的像素画风。Atlus 的桥野桂也说这样做[很麻烦、很花时间](https://80.lv/articles/persona-director-says-making-stylish-ui-is-really-annoying/)。只留“命令贴着角色”这一点，《Threads of Time》里也有。
- **《Chained Echoes》**：像素画很好，但底下仍是大框，和我们现在的问题一样。
- **《Metal Max Xeno Reborn》**：题材最近，但[评测说画面和菜单是它最大的短板](https://gamingbolt.com/metal-max-xeno-reborn-review-rough-around-the-edges)（引自搜索摘要）。

## 一个动作该多长

2026-12-24 逐格量了两款游戏的官方预告片。预告片会剪短，只能当下限看。

- **《合金弹头战略版》坦克开炮**：炮口火光 0.2 秒，打中后头两格是一个黑心黄边的圆和一团白光，接着火柱往上卷，0.35 秒时最大，0.7 秒散成红色碎片。从开炮到炸完约 1.2 秒。
- **《Threads of Time》重砸**：选定技能到砸下约 2 秒，中间推近一次。砸中那一下的白刃 0.17 秒铺到最大，0.4 秒全收干净。

**我们第一版拖在哪**：一炮 2.3 秒才轮到下一个，一回合 4～7 秒。慢的不是炸，是炸前的瞄准、炸后的等待，还有每只蟹都要走回原位才轮到下一个。

## 用到小车战上（2026-12-24 按用户意见做完，用户看过片子，待 Mac 试玩）

实际做法和结果见[第一场小车战](../../desktop/studies/first-fight/README.md#动作要短)。下面是动手前的提案，留着对照。


1. **命令挂到车旁边。** 拿掉底下中间那张纸条，命令直接写在车的左上方，像从车窗里递出来的单子。左边讲蟹的纸条并进蟹头顶的牌子。底下只剩右下角一小块车况。
2. **开炮分三步。** 炮口顿一下，切到近景。卡尔的头像框闪出来，喊一句短的。炮弹出膛后镜头回到全场，打中时停一停，火光把盐滩和车身照亮。
3. **爆炸重画。** 现在是一团圆火球。改成火柱往上卷，底下压一圈黑烟，盐块成片往外飞。
4. **大动作才切近景。** 主炮、大蟹冲撞和掀门用。机枪、补车不切。按住空格照样加快。

第 1 条主要补空间和小字，第 2、3 条补打击场面和做工。改完用同一批截图重新比，再请用户看。
