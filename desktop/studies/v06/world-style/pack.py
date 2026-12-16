from pathlib import Path
import base64, json
names=['grey']+[n+t for n in ('coast','forest','frost','flats') for t in ('','-front','-iso','-high','-feet','-cruise')]+['flats-road','flats-aligned']
data={n:'data:image/png;base64,'+base64.b64encode(Path('views',n+'.png').read_bytes()).decode('ascii') for n in names}
html='''<!doctype html>
<html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Fun_G　世界美术与视角研究</title>
<style>
*{box-sizing:border-box}body{margin:0;background:#161d20;color:#f8f1dc;font:16px/1.7 system-ui,"PingFang SC",sans-serif}main{max-width:1230px;margin:auto;padding:36px 4vw 70px}header,nav,.line{display:flex;align-items:center;justify-content:space-between;gap:10px;flex-wrap:wrap}header{border-bottom:1px solid #485355;padding-bottom:12px}header b,small,h3{color:#efb667;letter-spacing:.095em}small{font:13px/1.5 ui-monospace,monospace}h1,h2{font-family:serif;letter-spacing:.04em;font-weight:650;line-height:1.32}h1{font-size:clamp(27px,4vw,48px);margin:28px 0 8px}h2{font-size:29px;margin:10px 0 15px}h3{font-size:18px;margin:8px 0}p{color:#c8d2cc;max-width:56em;margin:6px 0 18px}a{color:#f5bd70;text-underline-offset:4px}section{border-top:1px solid #475655;padding-top:24px;margin-top:36px}img{display:block;width:100%;height:auto;image-rendering:pixelated;aspect-ratio:16/9}figure{margin:0}figcaption{font-size:14px;margin-top:7px;color:#b5c6be}nav{justify-content:start;gap:6px;margin:10px 0}button{font:inherit;font-size:15px;cursor:pointer;color:#e7e5d9;background:#263237;padding:7px 14px;border:1px solid #435359;border-radius:2px}button[aria-pressed=true]{color:#192326;background:#f4bb6b;border-color:#f4bb6b;font-weight:650}button:hover{border-color:#f4bb6b}button:focus-visible{outline:2px solid white}.cols{display:grid;grid-template-columns:repeat(2,1fr);gap:16px}.tight{gap:14px 4px}article{padding:12px 0 10px;border-top:1px solid #475655}strong{color:#f8f1dc}footer{font-size:14px;margin-top:30px}#explain{margin-top:14px;min-height:3.5em}#shot,#asphalt{max-width:960px;margin:auto}.tag{font:13px/1.4 ui-monospace,monospace;color:#a8beb7}#bar{margin:16px 0} @media(max-width:720px){.cols{grid-template-columns:1fr}main{padding:18px 4vw}button{font-size:14px;padding:6px 10px}header{font-size:14px}}
</style>
<main><header><b>FUN_G　 /　美术研究</b><span class="tag">GODOT 4.8　 ·　 MAC　 /　 960 × 540 原始帧</span></header>
<h1>同一群旅人，走过不同的世界</h1>
<p>建议以半写实的精绘像素表现人物和机械，用大块明暗、层层淡去的远景和有意留下的空处表现辽阔。朝向固定，让玩家始终记得自己从哪儿来。以下为构图试验，候选地名与画面均未定稿。</p>
<div class="cols tight" id="mosaic"></div>
<section id="lab"><small>01　 /　镜头对照</small><h2>换地方，还是换机位？</h2>
<p>点上排换地点，保持机位。点下排换角度或远近，保持场景。先看沉没都市，找出脚下的岔路，再看远处还能看到几层旧楼。</p>
<nav aria-label="选择地点" id="places"></nav><nav aria-label="选择视角" id="lens"></nav>
<figure><img id="shot" alt="所选角度的游戏引擎渲染图"><figcaption class="line"><b id="caption"></b><span id="measure"></span></figcaption></figure>
<p role="status" id="explain"></p>
<p>选择 B 作为试验起点。探索时保持方向和俯角，按需要调远近。俯角从水平线向下量，水平转角以地图轴为基准。远近试验固定焦点和朝向。背景为分层构图草稿，未验证连续大地图的视差与遮挡。</p></section>
<section><small>02　 /　驾驶视野</small><h2>把长直路留给方向键</h2>
<p>在白盐盆地，把视野沿行驶方向往前带。两张图的机位相同，只变化道路、车身朝向与路旁设施的布局。留意远处船身仍有体积。</p>
<nav id="roads" aria-label="选择道路"></nav><figure><img id="asphalt" alt="白盐盆地的公路对照"><figcaption id="answer"></figcaption></figure>
<p id="bar">沿地图横轴取长 8 个场景单位的路段，投影在画面上的横向、纵向距离分别为 187.57、52.47 像素。反正切得到约 15.63°。将路段在地面转向 26° 后，投影约为 208.70、0 像素。只在长直路、窄入口等高频通行处优先这样布置。山路照样可以弯曲。</p></section>
<section><small>03　 /　全作共用的画法</small><h2>看衣料，看车身，再看山的轮廓</h2>
<div class="cols">
<article><h3>人物与伙伴</h3>成年人的重心和步态，略放大手、鞋和衣摆，让人远看能读懂动作。动物伙伴靠自己的骨架和步态。围巾、工具、包的位置要能表现一个人的生活。</article>
<article><h3>载具与机械</h3>用几块清楚的钣金区分车型，边缘亮线只落在转折和磨损处。当地修补的手艺、旅途中换上的部件跟车走。车身高度与门窗、护栏始终能互相对照。</article>
<article><h3>环境与留白</h3>近处靠轮廓和材质，中景把明暗对比留给动作与路线，远景降反差、合并小形。留白可以是雪原、水光，也可以是照进雨林的一束光。</article>
<article><h3>光色与运动</h3>每个地区自定冷暖和天色。同一束光照到人、车、墙时方向一致。衣摆、蒸汽、草叶服从同一阵风。优先做车轮经过、人物触碰时能看见的反应。</article>
</div></section>
<section><small>04　 /　地区构图提案</small><h2>把颜色拿掉，也该知道自己到了哪儿</h2>
<p>根据第一块大陆的八个候选地区试推。这里的空间安排都是提案。后续大陆也能沿用同一套画法。</p>
<div class="cols" id="places8"></div></section>
<section><small>05　 /　下一轮实机验收</small><h2>从静帧回到操作</h2>
<p>开车经过直路、贴墙转弯、停车，再步行穿过桥下或屋檐。看是否需要频繁修正方向，车头能否提前看到出口，屋檐让开时会不会丢失人物。最后看镜头跟随时人物边缘和车顶有没有像素跳动。若只在窄处失败，优先调整遮挡和道路。若开阔处也常错判方向，再降低水平转角。</p>
<p>这份研究使用灰石镇既有 B 机位及四组独立搭景。它们没有接入正式存档、碰撞或可玩地图。前四张刻意复用人车位置，便于比较，正式关卡需要有不同的路线与空间组织。</p>
<footer>研究参照　<a href="https://www.unrealengine.com/developer-interviews/octopath-traveler-ii-builds-a-bigger-bolder-world-in-its-stunning-hd-2d-style">《歧路旅人Ⅱ》旅行镜头</a>　 /　 <a href="https://automaton-media.com/articles/interviewsjp/20170525-47328/">《光明旅者》色彩与轮廓</a>　 /　 <a href="https://dengekionline.com/articles/151745/">《歧路旅人Ⅱ》人景比例</a></footer></section></main>
<script id="png" type="application/json">IMAGEDATA</script>
<script>
const el=id=>document.getElementById(id), images=JSON.parse(el("png").textContent);
const names={grey:"赤砂荒原 · 灰石镇",forest:"绿蚀森林 · 伞棚集",frost:"极昼冻土 · 冬线站",flats:"白盐盆地 · 旧航道",coast:"沉没都市 · 上层街"};
for(const key of ["grey","forest","frost","flats"]){
 const f=document.createElement("figure"),p=document.createElement("img"),c=document.createElement("figcaption");
 p.src=images[key];p.alt=c.textContent=names[key];f.append(p,c);el("mosaic").append(f)
}
const sites=["coast","forest","frost","flats"], views=["-front","","-iso","-high","-feet","-cruise"];
let site=0,view=1,way=0;
function tabs(id,labels,current,update){
 const group=el(id);
 labels.forEach((label,i)=>{let b=document.createElement("button");b.textContent=label;b.onclick=()=>{update(i);render()};group.append(b)});
 return ()=>Array.from(group.children).forEach((b,i)=>b.setAttribute("aria-pressed",String(i===current())))
}
const paint=[tabs("places",sites.map(k=>names[k].split(" · ")[0]),()=>site,i=>site=i),tabs("lens",["正看","B · 斜俯","斜向 45°","俯角 52°","B · 拉近","B · 拉远"],()=>view,i=>view=i),tabs("roads",["沿地图横轴铺路","让公路在屏幕上走平"],()=>way,i=>way=i)];
const angles=["正看时横向关系最直接，物体侧面会收窄。","推荐起点。地面有足够纵深，还能看见立面的细节。","斜向轮廓强，路与建筑也占用更多纵向空间。","更多地面露出来，远处景物和建筑正面被压缩。","可以观察动作和近处材质，需留意边缘的入口。","可以更早看见目的地，人物表情和小动作会变弱。"];
const prompts=["看木桥交接处的分岔，以及水面到屋顶的高度。","看温室拱架与树冠有没有把人物压住。","看供热管和铁路能否分清，入口在哪里。","看路标、船头与开阔盐地之间的距离。"];
function render(){
 paint.forEach(f=>f());
 const k=sites[site];el("shot").src=images[k+views[view]];el("caption").textContent=names[k];
 el("measure").textContent="水平 "+[0,26,45,26,26,26][view]+"°　俯角 "+(view===3?52:35)+"°　画面宽度 "+[29.4,29.4,29.4,29.4,22.05,36.8][view]+" 场景单位";
 el("explain").textContent=angles[view]+prompts[site];el("asphalt").src=images[way?"flats-aligned":"flats-road"];el("answer").textContent=way?"屏幕夹角约 0°　·　保留镜头与船的朝向，单独调整路线。":"屏幕夹角约 15.63°　·　仅按屏幕向右会逐渐偏离道路。"
}
["赤砂荒原｜低矮铺面留出宽阔出入口，旧城上层保留不齐的断面。","断脊高原｜先看崖壁上的上下两层灯，再沿升降货梯找路。","白盐盆地｜把亮地留给车队，让搁浅货轮的船腹压在地平线上。","锈河工业带｜用巨大的厂桥形成深色顶棚，人在桥下穿梭。","沉没都市｜水面隔开街区，楼顶和栈桥做出清楚的分岔。","绿蚀森林｜树冠压低天空，温室拱架在亮处露出，栽种作物的旧车厢从枝叶间穿过。","极昼冻土｜让雪面保持连续，供热管的方向把视线引向站房。","静默禁区｜站外逐步减少人造物，驿站黑板上还留着未归车队的位置。"].forEach(t=>{let a=document.createElement("article"),b=document.createElement("strong");b.textContent=t.split("｜")[0]+"　";a.append(b,t.split("｜")[1]);el("places8").append(a)});
render()
</script></html>'''
Path('Fun_G-world.html').write_text(html.replace('IMAGEDATA',json.dumps(data, separators=(',',':'))))
