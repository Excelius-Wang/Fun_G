# Oldshore 角色工厂工具链 v2.2 (`char-pipeline`)

本目录存放全作通用的参数化 HD-2D 角色生产、5 门禁质检与方案 I-1 实机试镜工具链，完整规范见 [HD-2D 角色生产、入景与探索手感最佳实践 v2.2](../../../docs/art/character-workflow.md)。

## 文件一览

| 文件 | 职责 |
| :--- | :--- |
| `render_l1_guide.py` | 按 `B-Type-8` 体型参数化读取 CC0 `ual.bin`，输出 38° 瘦头彩色分区 L1 步／跑骨骼底稿 |
| `pack_character.py` | 读取角色 JSON 规格表，内置 3 套 `material_profile` 材质预设（`dark_garment` / `white_garment` / `dark_with_white_props`），自动执行无损提取、2D 法线生成、2D 头部模板互相关对齐、**5 道自动化硬门禁**（防踩穿、防抖、3 张视觉质检板、暗色轮廓零白点审计、防大头比例失衡 `min_head_ratio` 审计）与锁头透明立绘打包 |
| `build_live_busts.py` | 方案 L-1 2.5D 动态立绘资产生成器：为全员自动生成呼吸／微风遮罩（`*_live_mask.png`）、自然闭眼补丁（`*_live_blink.png`）、NCC 对齐说话口型补丁（`*_live_talk.png`）与 5 人质检板 |
| `audition_actor.gd` | 通用 2K 灰石镇角色试镜运行器（默认挂接 **方案 I-1 正式光影四件套**，自动兼容 Tier S 移动角色与 Tier A 驻点 NPC，动态加载全部对话立绘） |
| `verify_character.sh` | 一键打包、4 门禁检查、方案 I-1 无窗 Metal 冒烟、真实 `60fps` 试镜录像与 2K 交互试玩入口 |
| `specs/cal.json` | 主角卡尔 Tier S 回归标准配置表（`M_Lean` / `dark_garment`） |
| `specs/mina.json` | 伙伴米娜 Tier S 回归标准配置表（`F_Youth` / `white_garment`） |
| `specs/nora.json` | 诺拉婶 Tier A 回归标准配置表（`F_Mid` / `dark_with_white_props`） |
| `specs/mack.json` | 麦克师傅 Tier A 回归标准配置表（`M_Stout` / `dark_with_white_props`） |
| `specs/finn.json` | 芬恩 Tier A 回归标准配置表（`M_Mid` / `dark_with_white_props`） |
| `specs/_template_tier_s.json` | 新建主力／伙伴角色的即用配置模板 |
| `specs/_template_tier_a.json` | 新建关键 NPC 的即用配置模板 |

## 常用命令

```bash
# 1. 为新体型（如老麦克 M_Stout）生成 38° L1 步/跑骨骼底稿（驻点 Tier A 可跳过）
/usr/bin/python3 desktop/tools/char-pipeline/render_l1_guide.py --body-type M_Stout --mode all

# 2. 按 JSON 规格打包角色图集、法线图、立绘并执行 4 道硬门禁
desktop/tools/char-pipeline/verify_character.sh desktop/tools/char-pipeline/specs/cal.json pack

# 3. 打包并在方案 I-1 2K 离屏 Metal 下跑快速零报错冒烟验证（自动区分 Tier S 移动 / Tier A 驻点）
desktop/tools/char-pipeline/verify_character.sh desktop/tools/char-pipeline/specs/nora.json smoke

# 4. 打包并录制真实 60fps 实速跟踪近景试镜 MP4
desktop/tools/char-pipeline/verify_character.sh desktop/tools/char-pipeline/specs/mina.json video

# 5. 2K 最大化窗口交互试玩（仅用户主动试玩时传 FUN_G_BUILTIN_ONLY=0）
FUN_G_BUILTIN_ONLY=0 desktop/tools/char-pipeline/verify_character.sh desktop/tools/char-pipeline/specs/cal.json play
```
