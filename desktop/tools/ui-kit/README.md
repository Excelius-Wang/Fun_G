# 界面工具

[界面的样子和规则](../../../docs/design/presentation.md#界面) · 图片进 `godot/assets/ui/kit`，字体进 `godot/assets/ui/fonts`

- [pixels.py](pixels.py) 画全部图片：纸条、送货单、深色底、货签、地名牌、键帽、灯、手记、格子、小头像。全部重画约 4 秒。
- [things.py](things.py) 画行囊里的东西，先画大，再由 `pixels.py` 缩成 32 格的小图。
- `art/crab_*.png` 是四只螃蟹的头像底图，由[大蟹](../../studies/first-fight/crab-concept/drawn/README.md)和[小蟹](../../studies/first-fight/crab-concept/small/README.md)的 `atlas.py` 从原画里裁出来，再由 `pixels.py` 装进框里。
- `cut_cal.png` 是开炮前闪过的那条卡尔的眼睛，由 `pixels.py` 从他的立绘上裁下来缩成像素。换人时加一行 `cut(...)`。
- [fonts.py](fonts.py) 把像素字体裁到需要的字：国标 2312 的汉字、拉丁字母，加上翻译目录里用到的字。
- 游戏里由 [signs.gd](../../godot/interface/signs.gd) 提供画法，位置都按 704×396 的格子算。[hud.gd](../../godot/interface/hud.gd) 管走路和开车时的提示，[voices.gd](../../godot/interface/voices.gd) 画对话。[fieldbook.gd](../../godot/interface/fieldbook.gd) 决定说什么、选什么，也画手记、行囊和菜单。

```sh
python3 desktop/tools/ui-kit/pixels.py
python3 desktop/tools/ui-kit/fonts.py fusion-pixel-12px-proportional-{zh_hans,latin}.ttf.woff2   # 读 woff2 要先装 brotli
godot --headless --path desktop/godot --script "$PWD/desktop/tools/ui_checks.gd"   # 每页每种进度，中英文都放得下，不缺字
```

新物品要在 `things.py` 里加一个 `icon_<物品标识>`，占两格的画成两格宽。少了图，界面检查会报错。

## 字体

| 用在 | 原字体 | 来源 | 许可 |
| --- | --- | --- | --- |
| 中文 `pixel.ttf`、英文 `pixel_latin.ttf` | 缝合像素字体 12px 比例版 2026.11.10 | [TakWolf/fusion-pixel-font](https://github.com/TakWolf/fusion-pixel-font/releases/tag/2026.11.10) | [SIL OFL 1.1，含所用字形各自的许可](../../godot/assets/ui/fonts/OFL-pixel.txt) |

可以商用、可以随游戏分发，要附上许可。裁过的字体改名为 Oldshore Pixel。

字只按 12 的大小画，再整体放大，导入时关掉抗锯齿、微调和子像素（见两份 `.import`）。英文字体的引号和省略号是窄的。
