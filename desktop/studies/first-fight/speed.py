#!/usr/bin/env python3
"""Who should be quicker than whom? The crab fight in six orders: everybody acts when it is their turn, guarding and
swerving last until the same person acts again. For each order the best that can be done, and seven ways of playing.
Same trial figures as godot/battle/rules.gd, written down a second time so that tools/fight_checks.gd has something to agree with.

  python3 speed.py           some seconds, no dependencies"""
P={"plain":120,"pierce":80,"burst":40}
BITE,RAM,GRAZE,DOOR=40,120,40,80
START=dict(car=320,small=(40,40,40),big=120,open=False,rung=False,guard=frozenset(),dodge=False,used=frozenset(),plain=5,pierce=3,patch=2,turn=1,i=0,acts=0,harm=0)
def over(s): return "lost" if s["car"]<=0 else "won" if s["big"]<=0 and not any(s["small"]) else ""
def options(s,who):
    o=[("guard",)]
    if "shell" not in s["used"]:
        for l in("plain","pierce"):
            if s[l]:
                if s["big"]>0:o.append(("shell",l,"big"))
                if any(s["small"]):o.append(("shell",l,next(i for i in(0,1,2) if s["small"][i])))
    if "burst" not in s["used"]:
        if s["big"]>0:o.append(("burst","burst","big"))
        if any(s["small"]):o.append(("burst","burst","small"))
    if s["patch"] and s["car"]<320:o.append(("mend",))
    if who=="mina" and s["big"]>0 and not(s["open"] or s["rung"]):o.append(("ring",))
    if who=="cal":o.append(("swerve",))
    return o
def hand(s,who,o):
    s=dict(s); s["guard"]=s["guard"]-{who}
    if who=="cal": s["dodge"]=False
    k=o[0]
    if k=="guard": s["guard"]=s["guard"]|{who}
    elif k=="ring": s["rung"]=True
    elif k=="swerve": s["dodge"]=True
    elif k=="mend": s["patch"]-=1; s["car"]=min(320,s["car"]+80)
    else:
        s["used"]=s["used"]|{k}
        if k=="shell": s[o[1]]-=1
        if o[2]=="big":
            s["big"]=max(0,s["big"]-max(0,P[o[1]]-(0 if s["open"] or s["rung"] or o[1]=="pierce" else DOOR)))
        elif o[2]=="small": s["small"]=(0,0,0)
        else: s["small"]=tuple(0 if i==o[2] else v for i,v in enumerate(s["small"]))
    return s
def foe(s,w):
    s=dict(s); h=0
    if w=="big":
        if not s["open"]: s["open"]=True; s["rung"]=False; return s
        h=GRAZE if s["dodge"] else RAM; s["open"]=False
    else: h=BITE
    if s["guard"]: h//=2
    s["car"]=max(0,s["car"]-h); s["acts"]+=1; s["harm"]+=h
    return s
def on(s,line):
    "to the next of ours, or the end"
    while not over(s):
        if s["i"]>=len(line): s=dict(s,i=0,turn=s["turn"]+1,used=frozenset())
        w=line[s["i"]]
        if w in("mina","cal"): return s
        if (s["big"] if w=="big" else s["small"][w])>0: s=foe(s,w)
        if not over(s): s=dict(s,i=s["i"]+1)
    return s
def key(s): return tuple(sorted((k,tuple(sorted(v)) if isinstance(v,frozenset) else v) for k,v in s.items() if k not in("acts",)))
def best(line,turns=3):
    todo=[on(START,line)]; seen=set(); wins={}
    while todo:
        s=todo.pop(); who=line[s["i"]]
        for o in options(s,who):
            n=hand(s,who,o)
            if not over(n): n=on(dict(n,i=n["i"]+1),line)
            if over(n)=="won":
                k=(n["turn"],8-n["plain"]-n["pierce"]); v=(n["harm"],n["acts"])
                if k not in wins or v<wins[k]: wins[k]=v
            elif not over(n) and n["turn"]<=turns and key(n) not in seen: seen.add(key(n)); todo.append(n)
    return dict(sorted(wins.items()))
def play(line,how):
    s=on(START,line)
    while not over(s) and s["turn"]<14:
        who=line[s["i"]]; s=hand(s,who,how(s,who))
        if not over(s): s=on(dict(s,i=s["i"]+1),line)
    return "%s %d回合 炮弹%d 伤%d 怪动%d次"%({"won":"赢","lost":"输","":"没完"}[over(s)],s["turn"],8-s["plain"]-s["pierce"],s["harm"],s["acts"])
def crowd(s): return any(s["small"])
G=("guard",); MG=("burst","burst","small"); MB=("burst","burst","big"); PI=("shell","pierce","big"); PL=("shell","plain","big")
def bighit(s): return PL if s["open"] or s["rung"] else PI
WAYS={
 "米娜穿甲炮，卡尔机枪":lambda s,w:(bighit(s) if w=="mina" else MG if crowd(s) else MB if s["big"]>0 else G) if s["big"]>0 or w=="cal" else G,
 "米娜机枪，卡尔穿甲炮":lambda s,w:(MG if crowd(s) else MB) if w=="mina" else (bighit(s) if s["big"]>0 else G),
 "米娜普通弹打门，卡尔机枪":lambda s,w:(PL if s["big"]>0 else G) if w=="mina" else (MG if crowd(s) else MB),
 "米娜喇叭，卡尔普通弹，再机枪":lambda s,w:(("ring",) if s["turn"]==1 else MG) if w=="mina" else (PL if s["turn"]==1 else G),
 "米娜机枪，卡尔防御，等掀门再开炮":lambda s,w:(MG if crowd(s) else PL if s["open"] else G) if w=="mina" else G,
 "不开炮，用喇叭":lambda s,w:(MG if crowd(s) else ("ring",) if not s["open"] else MB) if w=="mina" else (MB if (s["open"] or s["rung"]) and "burst" not in s["used"] and not crowd(s) else ("swerve",) if s["open"] else G),
 "只防御和急转":lambda s,w:G if w=="mina" else ("swerve",),
}
LINES={"小 米娜 小 卡尔 小 大":[0,"mina",1,"cal",2,"big"],"小 米娜 小小 卡尔 大":[0,"mina",1,2,"cal","big"],"小小 米娜 卡尔 小 大":[0,1,"mina","cal",2,"big"],"米娜 小 卡尔 小小 大":["mina",0,"cal",1,2,"big"],"小 米娜 卡尔 小小 大":[0,"mina","cal",1,2,"big"],"小 米娜 大 小 卡尔 小":[0,"mina","big",1,"cal",2]}
if __name__=="__main__":
    for name,line in LINES.items():
        print("\n"+name); print("  最好(回合,炮弹):(伤,怪动几次)",best(line))
        for w,h in WAYS.items(): print("  %-22s %s"%(w,play(line,h)))
