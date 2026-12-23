"""The first ordinary fight on paper. Everything here is a trial assumption; nothing is random.
One machine-gun burst does 1. A shell does 3 to the open belly and 1 to the shut hatch. The big crab has 3 and opens every second round to charge for 3.
Each small one bites for 1 a round, one burst sweeps them all. The car acts before the crabs."""
from itertools import product
def run(small, plan, graze):
    b, s, up, r, sh, dmg = 3, small, False, 0, 0, 0
    while (b > 0 or s > 0) and r < 12:
        act, pry = plan(b, s, up, r); opened = up or pry
        if act == "gun":
            if s: s = 0
            elif opened: b -= 1
        elif act == "shell": b -= 3 if opened else 1; sh += 1
        dmg += s + ((graze if act == "dodge" else 3) if up and b > 0 else 0); r += 1; up = not up
    return r, sh, dmg
plans = {
 "cannon only": lambda b, s, up, r: ("shell" if b > 0 else "gun", False),
 "machine gun only": lambda b, s, up, r: ("gun", False),
 "gun + evade every charge": lambda b, s, up, r: ("gun" if s else "dodge" if up else "gun", not up and not s),
 "wait for the opening": lambda b, s, up, r: ("gun" if s else "shell" if up else "gun", False),
 "Mina opens, shell at once": lambda b, s, up, r: ("shell" if b > 0 else "gun", True)}
for graze in (0, 1, 2):
    print("evade still costs", graze)
    for small in (0, 1, 3):
        print("  small ones", small, " | ".join("%s %s" % (n, run(small, p, graze)) for n, p in plans.items()))
