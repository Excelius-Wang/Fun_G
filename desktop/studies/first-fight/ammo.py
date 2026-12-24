#!/usr/bin/env python3
"""What is a shell worth? Two people, a cannon of 120 (one foe) and a free machine gun of 40 (a whole rank), no weapon
twice a turn. How many turns a group takes when only so many shells may be spent on it. Foes do not hit back.
Trial figures only.

  python3 ammo.py            some seconds, no dependencies"""
from functools import lru_cache
from weapons import groups, moves

ARMS = (("cannon", 120, 1, "one"), ("mg", 40, 1, "fan"))


def turns(foes, shells):
    @lru_cache(None)
    def go(life, left):
        if not any(life):
            return 0
        found = 99
        after = {(life, left)}
        for a in ARMS:                      # each weapon once or not at all; the order does not matter much, try both
            after |= {(l, s - (a[0] == "cannon")) for v, s in after if a[0] != "cannon" or s for l in moves(foes, v, *a)}
        for a in reversed(ARMS):
            after |= {(l, s - (a[0] == "cannon")) for v, s in {(life, left)} | {x for x in after if x[1] == left} if a[0] != "cannon" or s for l in moves(foes, v, *a)}
        for l, s in after:
            if l != life:
                found = min(found, 1 + go(l, s))
        return found
    return go(tuple(f[0] for f in foes), shells)


if __name__ == "__main__":
    many = list(groups(160))
    soft = [g for g in many if not any(f[1] for f in g)]
    print(f"{len(soft)} groups without a hard shell, {len(many) - len(soft)} with one")
    for name, some in (("soft", soft), ("hard", [g for g in many if g not in soft])):
        for shells in (0, 1, 2, 3, 4, 6, 12):
            r = [turns(g, shells) for g in some]
            ok = [x for x in r if x < 99]
            print(f"  {name}  {shells:>2} shells: {len(ok) / len(r):>5.0%} can be won" + (f", {sum(ok) / len(ok):.2f} turns" if ok else ""))
