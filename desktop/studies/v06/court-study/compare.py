from pathlib import Path
import base64,json
photos={k+'/'+n:'data:image/png;base64,'+base64.b64encode(Path(k,n+'.png').read_bytes()).decode('ascii') for k in ['a','b'] for n in ['street','close','town']}
doc="""<!doctype html><html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>灰石镇　·　从水塔旁穿过去</title><style>
*{box-sizing:border-box}body{background:#192127;color:#f8f1de;font:16px/1.76 system-ui,"PingFang SC",sans-serif;margin:0}main{margin:auto;width:min(960px,92%);padding:32px 0 60px}header,nav,section,.row{display:flex;gap:10px;flex-wrap:wrap;align-items:center}header,.row{justify-content:space-between}header,section{padding-bottom:13px;border-bottom:1px solid #526065}small,header,strong{color:#ffbc6e}header,small{letter-spacing:.09em;font-weight:600;font-size:13px}section{display:block;margin-top:32px}h1,h2{font-family:serif;line-height:1.25;margin:12px 0}h1{font-size:clamp(29px,5vw,46px)}h2{font-size:26px}p{color:#c9d2cf;margin:8px 0 18px}button,a{font:inherit;color:#ffcd8e;text-underline-offset:5px}button{padding:5px 14px;font-size:15px;background:#263439;border:1px solid #455359;cursor:pointer;border-radius:3px}button[aria-pressed="true"]{background:#ffc17a;color:#1f252b;border-color:#ffc17a}button:hover{border-color:#ffc17a}#compare{margin:13px 0 5px;position:relative;aspect-ratio:16/9;overflow:hidden}#compare img{position:absolute;inset:0;width:100%;image-rendering:pixelated}#seam{position:absolute;background:#ffe1af;width:2px;inset-block:0;pointer-events:none}#slide{width:100%;accent-color:#ffb560;cursor:ew-resize;margin:13px 0 10px}figcaption{font-size:14px;color:#aebeb9}figure{margin:0}svg{display:block;width:100%;background:#212e34}video{width:100%;margin-bottom:5px;background:#1e252c;aspect-ratio:16/9;display:block}.cols{display:grid;grid-template-columns:1fr 1fr;gap:16px}article{padding:12px 0;border-top:1px solid #425359}article p{font-size:15px;margin-bottom:2px}#tip{min-height:3.4em}footer{color:#aabbbe;font-size:14px;margin-top:16px}@media(max-width:680px){.cols{grid-template-columns:1fr}button{padding:5px 8px}nav{gap:5px}}
</style>
<main><header>FUN_G　 /　灰石镇街区研究<span>GODOT　·　38° 正向俯视</span></header>
<h1>从水塔旁穿过去</h1><p>同一个路口，赶路的司机沿主街走，想逛的人可以从面摊背后绕到钟楼下。这是独立搭景，未接入正式地图。</p>
<div class="row"><nav id="views"><button>街景</button><button>近看</button><button>全镇</button></nav><nav><button id="prev">原样片</button><button id="next">院落试验</button></nav></div>
<figure><div id="compare"><img id="b" alt="院落试验"><img id="a" alt="原样片"><span id="seam"></span></div><input id="slide" min="0" max="100" type="range" aria-label="画面左侧为原样片，右侧为院落试验" value="34"><figcaption id="tip"></figcaption></figure>
<section><small>01　 /　两条实测路线</small><h2>同一片街区，开车和下车各有去处</h2>
<div class="cols"><figure><video controls muted playsinline preload="metadata" src="walk.mp4" poster="tests/p94.png"></video><figcaption>从修车铺走到水塔旁，从摊后绕到配水站。留意遮住人物的棚顶怎样淡出。</figcaption></figure><figure><video controls muted playsinline preload="metadata" src="car.mp4" poster="tests/frame273.png"></video><figcaption>上车后按 D → S → D，从北街进入盐工巷，再转上南街。相机一直朝同一个方向。</figcaption></figure></div>
<p>两段都用固定的键盘输入在 Godot 中录制。已验证这两条路线可以通过。第一次来能不能找对入口，还需要真人试玩。这次只试室外通行，建筑内部尚未开放。</p></section>
<section><small>02　 /　下一步提案　·　尚未建造</small><h2>如果连南街也一起改</h2>
<p>原来的两条直街都保留给车。北边靠旧收费广场聚起摊位，南边让诊所、盐工房、邮局各自留出不同形状的院子。下面是俯视草图，位置和尺度待试走。</p>
<svg id="map" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 960 490" font-size="17" font-family="PingFang SC,system-ui,sans-serif" text-anchor="middle" fill="#f8ebce" role="img" aria-label="灰石镇空间方案。北边有旧收费广场，南边有诊所小院、盐工房、邮局卸货院。两条街有纵巷相通。">
<defs><pattern width="24" height="24" id="grid" patternUnits="userSpaceOnUse"><path d="M0 24V0H24" fill="none" stroke="#b7d1bb" opacity=".06"/></pattern>
<marker id="van" orient="auto" markerWidth="3" markerHeight="3" refX="2.25" refY="1.5"><path d="M0 0L3 1.5L0 3Z" fill="#ffb556"/></marker>
<marker id="shoe" orient="auto" markerWidth="3" markerHeight="3" refX="2.25" refY="1.5"><path d="M0 0L3 1.5L0 3Z" fill="#78dfd2"/></marker></defs>
<path fill="#2a383c" d="M0 50L184 27L230 41L345 31L402 49L565 23L743 40L860 25L960 48V490H0Z"/>
<rect width="960" height="490" fill="url(#grid)"/>
<path fill="none" stroke="#a4b3a1" opacity=".6" d="M0 50L184 27L230 41L345 31L402 49L565 23L743 40L860 25L960 48"/>
<text x="481" y="22" font-size="14" fill="#a2bcb7">旧岸 · 干湖床</text>
<path d="M0 199H960M0 419H960M113 199V419M812 199V419" stroke-width="47" fill="none" stroke="#506064"/>
<path d="M594 199V419" stroke-width="30" fill="none" stroke="#506064"/>
<path d="M0 199H960M0 419H960M113 199V419M812 199V419M594 199V419" stroke-width="2" stroke-dasharray="13 10" fill="none" stroke="#829193"/>
<path d="M245 172L235 140L369 89L398 62H521V94L643 102L701 170Z" fill="#776049" opacity=".67"/>
<g fill="#825b44" stroke="#db9e6b" stroke-width="2"><path d="M34 86H210V157H125V131H34Z"/><path d="M237 52H331V113H264V84H237Z"/><path d="M513 53H631V111H566V90H513Z"/><path d="M670 71H791V144H740V119H670Z"/><path d="M833 53H927V167H855V118H833Z"/><rect x="392" y="110" width="103" height="43" transform="rotate(8 443 131)"/></g>
<g><text x="125" y="115">旧货市场</text><text x="292" y="77">修车铺</text><text x="570" y="78">钟楼</text><text x="725" y="102">配水站</text><text x="883" y="99">货栈</text><text x="443" y="137">面摊</text></g>
<g fill="#456056" stroke="#819684" stroke-width="1.5"><path d="M155 258H333V375H203V337H155Z"/><rect x="635" y="280" width="139" height="111"/></g>
<g fill="#4d6970" stroke="#9abdb7" stroke-width="2"><path d="M160 241H310V286H211V318H160Z"/><path d="M350 239H419V302H504V353H350Z"/><path d="M528 244H559V307H528Z"/><path d="M645 238H704V264H781V327H738V297H645Z"/></g>
<g><text x="232" y="270">诊所</text><text x="272" y="319">小院</text><text x="418" y="334">盐工房</text><text x="684" y="287">邮局</text><text x="712" y="347">卸货院</text></g>
<g fill="none" stroke-linejoin="round" stroke-linecap="round"><path id="carroute" d="M22 199H579Q594 199 594 214V401Q594 419 611 419H923" stroke="#ffb556" stroke-width="7" marker-end="url(#van)"/>
<path id="footroute" d="M286 134H358V80H505V131H548V154H690" stroke="#78dfd2" stroke-width="6" stroke-dasharray="5 10" marker-end="url(#shoe)"/></g>
<g fill="#ffb556"><text x="92" y="176">北街</text><text x="79" y="397">南街</text><text x="578" y="282" text-anchor="end" writing-mode="tb">盐工巷</text></g>
<text x="277" y="473" fill="#ffb556">━━　驾车过镇</text><text x="687" y="473" fill="#78dfd2">┄┄　步行逛摊</text></svg>
<div class="cols"><article><strong>先看路口，再看店门</strong><p>走出盐工巷，先看到卸货院里晾着的信件，往里走才看清邮局窗口。车可以临停，行人能从棚下绕过。</p></article><article><strong>街上有直线，院子里有转折</strong><p>诊所把入口让到安静的院里。盐工房顺着旧墙修成折角。问路时，镇民可以说“从风泵旁绕进去”。</p></article></div></section>
<section><small>03　 /　跨世代对照</small><h2>同样用方向键，为什么每座镇走起来不一样？</h2>
<div class="cols">
<article><a href="https://zelda.fandom.com/wiki/Hyrule_Town_Square">GBA · 缩小帽　海拉鲁镇</a><p>沿广场开店，中央摆摊。灰石镇的收费岛也能把一处空地变成人们碰面的地方。</p></article>
<article><a href="https://bulbapedia.bulbagarden.net/wiki/Fortree_City">GBA · 宝可梦 绿宝石　茵郁市</a><p>树屋之间以吊桥相连。可以想想天梯镇的升降货梯和上层街的栈桥各自怎样改变路线。</p></article>
<article><a href="https://bulbapedia.bulbagarden.net/wiki/Canalave_City">NDS · 宝可梦 白金　水脉市</a><p>运河把城市分成两边，小桥把它们接起来。在灰石镇，人们能不能靠停摆的钟楼和盐工巷报出自己的位置？</p></article>
<article><a href="https://wikiwiki.jp/metalmax3/攻略チャート/01">NDS · 重装机兵 3　ワラ</a><p>常用服务集中在车辆商店。尽量把高频补给放在司机顺路能办到的地方。</p></article>
<article><a href="https://www.ndw.jp/eastward_220321/">风来之国 · 像素美术访谈</a><p>美术师洪摩然谈到旧港失水后，居民把船改成住所。我们从旧收费亭为什么还在、司机为什么停在这里出发。</p></article>
<article><a href="https://www.unrealengine.com/developer-interviews/octopath-traveler-ii-builds-a-bigger-bolder-world-in-its-stunning-hd-2d-style">歧路旅人Ⅱ · Acquire 访谈</a><p>固定机位下，玩家有机会同时看见想去的地方和路线线索。让人看到水塔边的小路，再猜它通到哪里。</p></article>
<article><a href="https://blog.playstation.com/?p=382678">星之海 · 关卡设计师的复盘</a><p>短路线和可见的落脚点能引人探索。先试着让普通步行也能绕一圈回来，暂不增加跳跃和攀爬。</p></article>
</div></section>
<footer>案例仅用于比较空间组织。旧作链接为地图或攻略记录，现代作品链接为开发者访谈与文章。对 Fun_G 的应用均为提案。视频使用自动键盘操作，固定 60 帧录制，不能用于评估运行帧率。</footer></main>
<script type="application/json" id="data">FILES</script>
<script>
const id=s=>document.getElementById(s),pics=JSON.parse(id("data").textContent),btns=[...id("views").children],keys=["street","close","town"];
const notes=["留意蓝色面摊和钟楼之间的距离。对照时，横条左侧为原样片，右侧为院落试验。","两版都使用 30 米水平视野。摊位向前错开，后面露出一条步道。","拉远后仍能看出两排房子的旧轮廓。南边需要更大幅度的空间调整。"];
function set(v){id("slide").value=v;id("a").style.clipPath="inset(0 "+(100-v)+"% 0 0)";id("seam").style.left=v+"%";id("seam").style.display=v==0||v==100?"none":"block";id("prev").setAttribute("aria-pressed",v==100);id("next").setAttribute("aria-pressed",v==0)}
function show(i){for(const n of ["a","b"])id(n).src=pics[n+"/"+keys[i]];btns.forEach((b,j)=>b.setAttribute("aria-pressed",i==j));id("tip").textContent=notes[i]+" 拖动横条或点击按钮对照。"}
btns.forEach((b,i)=>b.onclick=()=>show(i));id("prev").onclick=()=>set(100);id("next").onclick=()=>set(0);id("slide").oninput=e=>set(e.target.value);show(0);set(0)
</script></html>"""
doc=doc.replace('美术师洪摩然','美术师 Moran').replace('Moran谈','Moran 谈')
Path('Greystone.html').write_text(doc.replace('FILES',json.dumps(photos)))
Path('next-plan.svg').write_text('<svg '+doc.split('<svg ')[1].split('</svg>')[0].replace('<defs>','<rect width="960" height="490" fill="#212e34"/><defs>')+'</svg>')
