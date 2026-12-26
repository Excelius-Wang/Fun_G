# 声音

环境声和脚步声，所有场景共用。[sound.gd](../../../godot/world/scenic/sound.gd) 负责播放，[make.py](make.py) 负责制作。

```sh
pip install numpy scipy py7zr
python3 desktop/studies/scene-kit/sound/get.py                                          # 下载原始录音到 raw/，不进仓库
python3 desktop/studies/scene-kit/sound/make.py                                         # 做出这里的 82 个音效
```

## 素材来源

全部是 CC0，可以商用，不要求署名。2026-12-22 至 23 日逐页核对过授权。

| 来源 | 作者 | 用在哪 |
| --- | --- | --- |
| [Spanish classical guitar](https://freepats.zenvoid.org/Guitar/acoustic-guitar.html) | FreePats | 留给配乐：吉他 |
| [VCSL](https://github.com/sgossner/VCSL) | Versilian Studios | 留给配乐：三角钢琴、口琴、汽车刹车鼓 |
| [Black And Green Guitars](https://github.com/sfzinstruments/karoryfer.black-and-green-guitars)、[Shinyguitar](https://github.com/sfzinstruments/karoryfer.shinyguitar)、[Growlybass](https://github.com/sfzinstruments/karoryfer.growlybass)、[Swirly Drums](https://github.com/sfzinstruments/karoryfer.swirly-drums) | Karoryfer Lecolds | 留给配乐：电吉他、拱面吉他、贝斯、鼓组 |
| [Button Accordion HN](https://freepats.zenvoid.org/Organ/accordion.html) | FreePats，Jeff Stauffer 录音 | 留给配乐：手风琴 |
| [VSCO 2 Community Edition](https://github.com/sgossner/VSCO-2-CE) | Sam Gossner、Simon Dalzell | 留给配乐：立式钢琴、低音提琴、大提琴、马林巴、手鼓 |
| [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx)、[100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx)、[80 CC0 RPG SFX](https://opengameart.org/content/80-cc0-rpg-sfx) | rubberduck | 铁皮、扳手、链子、门轴、过磅板 |
| [40 CC0 water / splash / slime SFX](https://opengameart.org/content/40-cc0-water-splash-slime-sfx) | rubberduck | 开场：接水、漏水、车轮压进卤坑 |
| [Fantozzi's Footsteps](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone) | Fantozzi | 石头和沙地上的脚步 |
| [Storm Arwen 2022](https://opengameart.org/content/storm-arwen-2022) | Tsorthan Grove | 风和阵风 |
| [The Free Firearm Sound Library](https://opengameart.org/content/the-free-firearm-sound-library) | Ben Jaszczak 等 | 小车战：机枪，主炮里压低的一层 |
| [Cannon fire](https://opengameart.org/content/cannon-fire) | Thimras | 小车战：主炮 |
| [Generator loop](https://opengameart.org/content/generator-loop) | YCbCr | 发电机的底声，皮卡的怠速和轰油门 |
| [Ambient Bird Sounds](https://opengameart.org/content/ambient-bird-sounds) | isaiah658 | 鸟叫 |

发电机一下一下的爆缸声、帆布、流沙、刹步、耙盐和翅膀声没有合适的录音，由 make.py 合成。小车战的喇叭、炮塔转动、电焊和履带打滑也是合成的。开场的水车喇叭、地底的嗡嗡声和泵咳沙子也是合成的。FreePats 的钢弦吉他是 GPL，没有用。
