# Oldshore《旧岸》探索步态 v1

已确认采用灰石镇对照里的 **B 版**。行走时保持头肩平稳，手臂轻摆。跑步保留 Quaternius 原版的前倾、蹬地与摆臂。后续角色适配以 [ual.bin](ual.bin) 为准。调整时另存新版本，保留这一版用于对照。

| 采样索引（从 0 起） | 动作 | 样片一轮时长 | 处理 |
| --- | --- | --- | --- |
| 0–47 | Idle_Loop | 2.5 秒 | 随包保留原待机 |
| 48–71 | Walk_Loop | 4/3 秒 | B 版，减小横移、起伏、转肩和摆臂 |
| 72–95 | Sprint_Loop | 2/3 秒 | 原跑姿不变 |

样片行走和跑步一轮分别前进 2.178125 米和 3.2725 米。正式玩法移速另行验证。收步由播放器按落脚相位过渡到待机。这里保存身体运动，不包含测试角色、贴图、发丝和衣物动画。

## 使用与核验

把 ual.bin 作为姿势输入，按循环相位读取所在片段，末尾回到首格。文件为小端 float32，按 96 个采样 × 22 个关节 × 12 个数排列。每关节先存相对绑定姿势的世界旋转矩阵（按列），再存源动作的世界位置（米，Y 向上，负 Z 朝前）。调整后的上肢随旋转和目标骨长连接，不能直接用源手腕位置替代。骨盆位置与足端目标用于步态定位。

关节顺序为 pelvis、spine01、spine02、spine03、neck、head，随后先左后右，每侧为 clavicle、upperarm、lowerarm、hand、thigh、calf、foot、toes。

在本目录运行 `shasum -a 256 -c SHA256SUMS` 校验文件。用装有 NumPy 的 Python 运行 `python3 refine.py`，可从 [原始采样](original.bin) 重新计算并逐字节核对 B 版。无需模型和构建目录。不同平台的浮点计算可能有末位差异，直接使用已保存的 ual.bin 即可。

动作来源为 [Quaternius Universal Animation Library Standard](https://quaternius.com/packs/universalanimationlibrary.html)（CC0）。原 GLB 的 SHA-256 为 `69591853d817488edaa8fd9bf8fc1d821eaeaf789f8627b3cd23b41c4ed67997`。
