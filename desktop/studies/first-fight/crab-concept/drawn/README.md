# 手绘大铁背蟹

游戏里那只大蟹的原画、提示词和拼图脚本。用户看过整场录像，认为已经相当不错（2026-12-25）。盲评分数见[小车战](../../README.md#对照标杆打分)。

改了 `poses/` 里任何一张画，在仓库根目录跑这几条，游戏里就换成新的：

```bash
python3 -I desktop/studies/first-fight/crab-concept/drawn/atlas.py   # 约 5 秒，拼大图、单独的舱门和行动顺序用的头像
python3 desktop/tools/ui-kit/pixels.py                               # 头像进界面
godot --headless --path desktop/godot --import
```

`poses/` 有十六张画，画布都是 640×540，脚站在同一条线上，叠起来不用挪。`atlas.py` 从这十六张拼出 21 格：门后的半闭眼、闭眼、往旁边瞄、小眼缩回去，都是在 `hide.png` 上改几个像素得来的。脚底和门底的暗影也由它压上去。有两张出图后手改过，照提示词重画会丢：`flinch.png` 圆窗里挤紧的眼睛是补画的，`torn.png` 整张往下挪了 26 像素，免得大钳出屏幕。

怎么动写在 [big_crab.gd](../../../../godot/battle/big_crab.gd)：每个动作是一张节奏表，写明第几秒换哪张画、身子推多远。从伸手到砸地 0.6 秒。身子上下只按整格走，让出来的行都在小腿上。

## 加一张新动作

1. 给生图模型两张图：`poses/carry.png` 管长相，一张草图只管姿势。底色纯灰 `#E4E4E4`，一个像素画成 3×3 的方块，出图 1920×1620。提示词由 `common.txt`、这个动作自己的一段和 `tail.txt` 拼成。
2. `keep.py <出图的文件夹> <out.png>` 按方块取色、抠掉底色。它不居中，免得动作之间跳。打印出来的 `broken blocks` 要是 0。
3. 放大三四倍看一遍，坏了就重画。
4. 放进 `poses/`，在 `atlas.py` 的 `STANDS` 里写上哪几个横坐标有脚着地，再在 `big_crab.gd` 的 `PICTURES` 同一位置加上名字。

## 站姿是怎么来的

生图模型照着战车和小蟹的截图画，提示词是 `prompt_reach.txt` 和 `prompt_limbs.txt`。出图后依次过 `cut.py`（取色抠底）、`ink.py`（补一像素宽的深棕边线，把红色收到六级）、`door.py`（门板压暗一级）。`blobs.py` 是它们共用的连通块工具。

`grid.py` 量图上的像素和画面的像素有没有对齐。`prompt_judges.txt` 是盲评用的提示词。标杆截图不进仓库。
