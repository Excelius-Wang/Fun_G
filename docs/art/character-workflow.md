# HD-2D 角色生产、入景与探索手感最佳实践 v2.2（角色工厂手册）

[HD-2D 美术规范](../art-bible.md#制作分册) · [人物与怪物](characters.md) · [动作与动画](animation.md) · [光影与材质](lighting.md) · [中英专名表](../names.md) · [参数化工具链](../../desktop/tools/char-pipeline/README.md)

**已确认（2026-12-20，方案 W2-A ＋ K1 全员比例统一版定型）。** 本手册整合了卡尔（Tier S 暗色衣装，41 帧）、米娜（Tier S 浅白制服与银发，41 帧）与诺拉婶（Tier A 暗轮廓配白碗毛巾，8 帧 `v4` 统一修长版）三类真实通关样本的完整经验，将**「全员统一修长头身比与双轨分工红线 → 立绘先行出图 → 三档材质预设与 5 道自动门禁 → 方案 I-1 世界光影融合 → 探索与队列手感运行契约」**收口为全作唯一真源。

核心目标：**零付费、全球 Steam 可商用、Codex 可独立完成打包、5 门禁质检与方案 I-1 2K `60fps` 实机试镜，彻底杜绝大头娃娃、主角与 NPC 风格割裂、立绘与小人不像、白衣破洞、黑衣移动白点、阴影发光贴纸、SSAO 脏黑圈、18px 抖动与靴底折平九类历史事故。**

---

## 一、三档预算分级与「像素上限 ＋ 全员统一比例」红线

按叙事与出镜权重将全作角色分为三档，不在低频角色上浪费主力档预算：

| 档位 | 适用角色 | 探索像素图集规格 | v4 对话半身立绘 | 视觉分工铁律（双轨制） |
| :--- | :--- | :--- | :--- | :--- |
| **Tier S（主力档）** | 主角、核心可入队伙伴（卡尔、米娜等 4～6 人） | **41 帧全功能探索图集**（4 帧微风待机 + 眨眼 + 侧／背待机 + 8 帧侧步 + 8 帧真奔跑 + 正／背 4 帧步 + 2 帧急停 + 2 帧跃车 + 4 帧专属 L3 长待机） | **4 套锁头对齐表情**（平静／严肃／惊讶／大笑） | 大地图像素小人严格锁死修长头身比（`~4.3–5.0` 头身），用肢体动作、L3 长待机与头顶气泡演戏；所有细腻面部表情 100% 交给 v4 高清立绘 |
| **Tier A（关键 NPC 档）** | 固定店主／关键配角与宿敌（诺拉、老麦克、芬恩、范斯等） | 驻点型：**1 张 2×4（8 帧）克制日常交互循环**（如干活眨眼 ＋ 迎客挥手／温和点点头）；行走型再补 4～8 帧步行，不做奔跑与跃车 | **2～3 套锁头对齐表情**（如温和微笑／爽朗大笑） | **必须与主角保持完全一致的修长头身比与克制像素五官**，严禁把 NPC 画成更大头、更夸张卡通大笑的风格，避免全屏主角与 NPC 像两套美术 |
| **Tier B（群像居民档）** | 普通镇民、商贩、过场路人（后续按需启用） | **6～10 帧极简复古图集**（2 帧呼吸／干活 ＋ 4 帧极简步行） | 无独立半身立绘 | 同等修长头身比，成本压至主力档的 1/5 |

> **像素信息量物理上限红线（方案 K1 实证定案）**：实测证明，强行在 `96～108px` 修长角色（原生脸宽仅 `9～13px`）的像素小人上画「挑眉 ＋ 眼白 ＋ 开口红唇白牙」等复杂表情，必然诱发 **+27% 头部膨胀**（米娜从 4.36 头身塌成 3.43 头身大头娃娃），而若只给 NPC 做大头精细表情又会导致主角与 NPC 全屏不协调。**全作铁律**：不论 Tier S、Tier A 还是 Tier B，大地图像素小人一律采用克制精致的经典 HD-2D 五官（清晰眼点、自然眨眼、1～2px 柔和微笑），情绪靠**肢体动作 ＋ 头顶像素气泡 ＋ v4 高清对话立绘**分工完成。

---

## 二、`B-Type-8` 体型与原生像素高基准表

L1 动捕母机（[render_l1_guide.py](../../desktop/tools/char-pipeline/render_l1_guide.py)）已内置全部 8 套核心人形体型，新建角色必须先查表定体型与基准高度（注：若有高发髻、高帽等头顶饰物，按实际增加的像素高度如实微调 `target_h`，例如诺拉含高发髻为 `105px`，对应裸头高约 `99px`）：

| 体型代号 | 典型角色 | 相对身高 | 裸颅球半径 | 建议待机原生高 | 步行／奔跑建议原生高 |
| :--- | :--- | :---: | :---: | :---: | :---: |
| `M_Lean` | 卡尔、范斯 | `1.00` | `1.52` | `108px` | `104px` / `95px` |
| `F_Tall` | 成年高挑女性伙伴／干员 | `0.96` | `1.46` | `104px` | `100px` / `92px` |
| `F_Youth` | 米娜、清甜少女伙伴 | `0.89` | `1.44` | `96px` | `94px` / `88px` |
| `M_Stout` | 壮汉工匠／老麦克类 | `1.05` | `1.56` | `114px` | `110px` / `100px` |
| `M_Mid` | 普通成年男性镇民／芬恩 | `0.98` | `1.52` | `106px` | `102px` / — |
| `F_Mid` | 诺拉、普通成年女性镇民 | `0.93` | `1.46` | `100px`（含高发髻 `105px`） | `96px` / — |
| `N_Elder` | 年长者 | `0.90` | `1.48` | `98px` | `94px` / — |
| `N_Child` | 小孩 | `0.68` | `1.42` | `74px` | `71px` / — |

---

## 三、六阶段端到端生产与质检流程

### Stage 0：世界观核对与「立绘先行」定妆
1. 先核对[中英专名表](../names.md)、当地地理生计与角色性格，明确服装材质、风尘感与标志性随身物件。
2. **先出高清对话半身立绘排表**（Tier S 为 2×2 四表情或 1×3 三表情，Tier A 为 1×2 二表情，纯平 `#E6E6E6` 灰底，间距宽松无重叠，同轮廓锁头）。
   - **原因**：先立绘后像素，能一次性锁死发饰位置（如头巾结在脑后而非额顶）、眉眼年龄感与服装细节，避免后续返工重画整张像素图集。
- **版权红线**：严禁使用第三方版权 3D 模型拆件魔改，严禁引入存在地区商用限制的权重。

### Stage 1：L1 巨人动捕母机出骨骼底稿（仅行走／奔跑角色需要）
```bash
/usr/bin/python3 desktop/tools/char-pipeline/render_l1_guide.py \
  --body-type F_Youth --mode all
```
- 驻点型 Tier A NPC（如诺拉）可跳过此步，直接进入 Stage 2。
- 移动型角色读取仓库内 CC0 `desktop/motion/exploration-v1/ual.bin`，以 38° 正交机位输出瘦头红／绿分区 8 帧步跑底稿，保留真实前倾与大跨距负空间（绝不为压抖动改成直身碎步）。

### Stage 2：像素图集出图（双参考锁风格 ＋ 声明式帧序复用）
- **双参考铁律**：无论 Tier S 还是 Tier A，生成像素图时必须**同时喂入**：
  1. 本角色刚通过的 **v4 高清立绘**（锁身份、五官与服饰细节）；
  2. 已定档的 **卡尔／米娜 35° 像素锚点表**（锁 `~4.1～4.3` 头身比、1px `#19172B` 深靛蓝描边与 32-bit HD-2D 像素集群质感，防止跑偏成大头或欧美卡通）。
- **底色要求**：纯平 `#DCDCDC` 浅灰底，无字、无框、无地影、无遮挡家具，行列间留足空白。
- **抠完查残边**：图集打好后跑 `desktop/tools/clean_cutout.py <图集> <输出> --mark <标记图>`，清掉臂弯、衣摆下的小块灰底和外沿灰边，再放大看标记图。拿着灰白东西的角色要加 `--within` 限定范围，否则会伤到扳手和碗。
- **声明式帧序复用（省工时技巧）**：生图偶发单帧微小不连贯（如某格多眨眼或道具小变动）时，先看能否在 JSON `anims` 中用无瑕疵帧重新编排循环（例如诺拉用 `[0, 3, 0, 2]` 和 `[5, 6, 5, 7]` 达成零跳变循环），避免无谓重抽。

### Stage 3：选定 `material_profile` 材质预设并写入 JSON 规格
复制入门模板 [\_template_tier_s.json](../../desktop/tools/char-pipeline/specs/_template_tier_s.json) 或 [\_template_tier_a.json](../../desktop/tools/char-pipeline/specs/_template_tier_a.json)，**只需声明一行 `material_profile`**，严禁手猜底层容差参数：

| `material_profile` 预设 | 适用角色 | 内置参数与保护机制 |
| :--- | :--- | :--- |
| **`dark_garment`** | 卡尔、老麦克等暗发暗衣角色 | `tol=44, hole_tol=34, remove_interior_holes=true, clean_dark_edge_halo=true`。执行 4 轮收敛外缘剥离 ＋ 发顶孤立灰点清理，自动保护暖肤色与沙米围巾，并强制跑第 4 道白点门禁 |
| **`white_garment`** | 米娜、范斯等浅白／银灰高城制服或白发角色 | `tol=28, remove_interior_holes=false, clean_dark_edge_halo=false`。保护浅白衣褶阴影与银发外缘零误抠、零破洞 |
| **`dark_with_white_props`** | 诺拉（白瓷碗＋白毛巾）、麦克师傅（银钢扳手＋表盘）、芬恩（米白水泵记录板）等暗轮廓携浅白／金属道具角色 | `tol=24, hole_tol=14, remove_interior_holes=true, clean_dark_edge_halo=head_and_legs`。窄容差阻断外底渗入浅白／金属道具，清净头／发与裤／靴灰边（同时剥离躯干浮尘孤点、完整保留实心白道具与银钢扳手），并强制跑第 4 道白点门禁 |

### Stage 4：打包与 5 道自动化硬门禁
```bash
desktop/tools/char-pipeline/verify_character.sh desktop/tools/char-pipeline/specs/<id>.json pack
```
[pack_character.py](../../desktop/tools/char-pipeline/pack_character.py) 自动执行整表统一缩放、原生中心采样、2D 圆柱＋穹顶法线图生成、头部＋领口 2D RGB 模板互相关配准，以及 **5 道必过硬门禁**：
1. **门禁 1（防靴底踩穿折平）**：断言全帧 `max(boot_bot) <= foot_y`（`268`）；
2. **门禁 2（防上下抖动）**：断言所有循环帧相邻头顶跃变 `max(|Δhair_top|) <= 4px`（不通过直接报错中断）；
3. **门禁 3（三张必看视觉质检板）**：自动产出 `face_autopsy.png`（7× 五官解剖）、`size_audit.png`（1:1 身高标尺）、`trajectory_audit.png`（眼线与中轴平直轨线）及 `busts/<id>_bust_qa.png`；
4. **门禁 4（防暗色轮廓移动白点）**：对 `dark_garment` 与 `dark_with_white_props` 自动扫描 1× 原生网格，断言平均中性灰边缘残点 `<= 1.0 px/帧`（不通过直接中断）；
5. **门禁 5（防大头娃娃与主角／NPC 比例割裂）**：自动测算基准待机帧 `body_h / chin_y` 头身比并断言 `>= min_head_ratio`（主力成人角色 `>= 4.0`，带高发髻与 V 领角色 `>= 3.4`），彻底阻断大头漂移。

### Stage 5：方案 I-1 实景光影试镜与 2K `60fps` 验收
```bash
# 1. 一键打包 + 4 道门禁 + 方案 I-1 2K Metal 离屏零报错冒烟（Tier S 自动跑待机/步/跑，Tier A 自动跑驻点多态）
desktop/tools/char-pipeline/verify_character.sh desktop/tools/char-pipeline/specs/<id>.json smoke

# 2. 录制真实 60fps 实速跟踪近景试镜 MP4（绝不慢放）
desktop/tools/char-pipeline/verify_character.sh desktop/tools/char-pipeline/specs/<id>.json video

# 3. 2K 最大化窗口交互试玩（仅用户主动试玩时传 FUN_G_BUILTIN_ONLY=0）
FUN_G_BUILTIN_ONLY=0 desktop/tools/char-pipeline/verify_character.sh desktop/tools/char-pipeline/specs/<id>.json play
```

---

## 四、方案 I-1 场景光影与粒子融合契约（引擎入景铁律）

任何角色进入正式 3D HD-2D 场景，必须成套挂接以下 4 份着色器规范（现行参考实现位于 [desktop/studies/party-duo/](../../desktop/studies/party-duo/README.md)，下一步迁入 `desktop/godot/`）：

1. **角色材质（`i1_people_integrated.gdshader`）**：
   - 环境自发光严格匹配 3D 建筑 `paint.gdshader` 暮色靛蓝，确保角色步入桥荫与檐下立刻沉入阴影，绝不成「发光贴纸」；
   - 所有日光漫射、1 原生像素（`2.0 * tex_px`）逆光勾边、地面暖反光与受光侧色线柔化，全部放入 `light()` 并乘以真实阴影图 `ATTENUATION`；
   - 金属／黄铜高光上限锁在 **`v_brass * 0.14`**（防奔跑时罗盘、搭扣炸出白点）；面摊暖灯与米娜测绘平板等点光源保持实时响应。
2. **全屏后处理（`i1_sunset_integrated.gdshader`）**：
   - 所有同屏 2D 角色（主角、跟随伙伴、关键近景 NPC）坐标必须传入屏幕空间避让守卫（`actor_guard`），屏蔽 3D 建筑深度描边与 SSAO 对 2D 纸片边缘的脏黑晕圈污染。
3. **双层接地软影（`i1_contact_shadow.gdshader`）**：
   - 紧贴鞋底的深核 ＋ 外扩暮色冷青半影，随起跳／跃车 `lift` 自动收淡。
4. **空气光尘粒子（`i1_motes_integrated.gdshader`，方案 M1）**：
   - 光尘缩为暖琥珀金细尘，并用 `smoothstep(2.05, 2.95, world.y)` 强制在角色头顶以上渐入，彻底杜绝地面高度白点穿身。

---

## 五、引擎探索、队列与手感运行契约（直接对接 `desktop/godot/`）

合入正式工程时，所有探索角色统一复用以下参数与接口，不再另起炉灶：

- **几何与帧率铁律**：折叠公告板网格 `PIX_PER_UNIT = 98.0`、`foot_y = 268`、全程 `scale = Vector3.ONE`（严禁非等比像素挤压）；基准步频为微风待机 `2.6 FPS`、步行 `7.5 FPS`、真奔跑 `12.0 FPS`、驻点 NPC 干活 `2.2 FPS` / 迎客谈笑 `4.2 FPS`。
- **起停与队列联动**：步行急停 `0.095s` 软收脚；奔跑急停或反向折返触发 `0.17s` 刹步与分路面（柏油／荒土）扬尘；队友沿领队路径足迹队列平滑跟随（间距 `1.36m`，绝不穿墙卡凳），并在领队急停后延迟 `+0.15s` 惯性刹步起尘。
- **独立生机与双轨反馈**：队内成员错峰眨眼与错峰 `0.5s+` 触发各自专属 L3 长待机；头顶像素情绪气泡净空锚点为 `y + 2.72m`（绝不压额发）；双立绘对话框当前说话者全亮、听者压暗至 `0.56×`，由 4 表情高清立绘承担细腻情绪演技。

---

## 六、边界约定与 v2.2 三角色全绿回归基线（2026-12-20）

- **防过度设计边界**：本 v2.2 仅覆盖已 100% 实机验证的「全员统一修长比例、城镇探索、队列跟队与双立绘对话」闭环。v0.8 斜侧战斗技能图集、Tier B 城镇群像与战车／动力装甲组装流程待对应里程碑开跑时再增补实证条款，不提前写空头规范。
- **当前 v2.2 全绿回归样本（灰石镇全员 5 名角色 ＋ 方案 L-1 2.5D 动态立绘）**：
  - **卡尔（[cal.json](../../desktop/tools/char-pipeline/specs/cal.json) · Tier S · `M_Lean` · `dark_garment`）**：41 帧（`head_ratio=4.70`、`edge_halo=0.17 px/帧`）+ 4 立绘 + L-1 动态遮罩／眨眼／口型包；
  - **米娜（[mina.json](../../desktop/tools/char-pipeline/specs/mina.json) · Tier S · `F_Youth` · `white_garment`）**：41 帧（`head_ratio=5.05`、零白衣破洞）+ 4 立绘 + L-1 动态遮罩／眨眼／口型包；
  - **麦克师傅（[mack.json](../../desktop/tools/char-pipeline/specs/mack.json) · Tier A · `M_Stout` · `dark_with_white_props`）**：8 帧（`114px`、`head_ratio=4.38`、`edge_halo=0.00 px/帧`）+ 2 立绘 + L-1 动态包；
  - **芬恩（[finn.json](../../desktop/tools/char-pipeline/specs/finn.json) · Tier A · `M_Mid` · `dark_with_white_props`）**：8 帧（`106px`、`head_ratio=5.58`、`edge_halo=0.00 px/帧`）+ 2 立绘 + L-1 动态包；
  - **诺拉婶（[nora.json](../../desktop/tools/char-pipeline/specs/nora.json) · Tier A · `F_Mid` · `dark_with_white_props` · `v4` 修长统一版）**：8 帧（`100px`、`head_ratio=4.50`、`edge_halo=0.00 px/帧`）+ 2 立绘 + L-1 动态包。
- **方案 L-1 2.5D 动态立绘资产一键生成**：运行 `/usr/bin/python3 desktop/tools/char-pipeline/build_live_busts.py`，自动产出 `*_live_mask.png`（R=胸肩呼吸、G=头部刚性随动、B=围巾／发梢微风、A=微倾轴）、`*_live_blink.png`（自然放松闭眼）与 `*_live_talk.png`（NCC 亚像素对齐开口嘴型），并输出全员 `live_bust_qa.png` 视觉质检板。
