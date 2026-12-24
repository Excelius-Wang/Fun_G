#!/usr/bin/env python3
# One car, a gun of 120 on one foe and a machine gun of 40 over a rank. n people act each turn. Who may fire what?
#  one   = a weapon serves one person a turn     free = everybody may use the same weapon
# Fewest turns, then fewest shells, for made-up groups of foes; and how the actions split. Trial figures only.

from functools import lru_cache
from weapons import groups, moves
ARMS={'cannon':('cannon',120,1,'one'),'mg':('mg',40,1,'fan'),'burst':('burst',40,3,'burst'),'big':('big',160,1,'one')}
def solve(foes,arms,n,free):
    @lru_cache(None)
    def turn(life,left,used):           # (turns, shells, shots by weapon)
        if not any(life): return (0,0,())
        out=None
        for a in arms:
            if not free and a in used: continue
            if left==0: break
            for l in moves(foes,life,*ARMS[a]):
                if l==life: continue
                t,s,w=turn(l,left-1,used+(a,) if not free else ())
                c=(t,s+(a!='mg'),w+(a,))
                if out is None or c[:2]<out[:2]: out=c
        if left<n:                      # end the turn here
            t,s,w=turn(life,n,())
            c=(t+1,s,w)
            if out is None or c[:2]<out[:2]: out=c
        return out or (99,0,())
    t,s,w=turn(tuple(f[0] for f in foes),n,())
    return t+1,s,w
many=list(groups(120))
for n,arms in ((2,('cannon','mg')),(4,('cannon','mg')),(4,('cannon','mg','burst','big'))):
    for free in (False,True):
        r=[x for x in (solve(g,arms,n,free) for g in many) if x[0]<90]
        tot=sum(len(x[2]) for x in r)
        print(n,'people',len(arms),'weapons','free' if free else 'one ',' turns %.2f shells %.2f'%(sum(x[0] for x in r)/len(r),sum(x[1] for x in r)/len(r)),' won in one turn %.0f%%'%(100*sum(x[0]==1 for x in r)/len(r)),{a:'%.0f%%'%(100*sum(x[2].count(a) for x in r)/tot) for a in arms},len(r))
