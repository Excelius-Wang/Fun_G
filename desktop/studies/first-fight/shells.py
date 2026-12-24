#!/usr/bin/env python3
"""One magazine shared by several kinds of shell: which split is best, and does one kind drive out the others?
A trip is six fights with groups made up by weapons.py. Two people, a cannon and a free machine gun (40, a rank), no weapon twice
a turn. Every split of twelve shells is tried on forty trips. A foe that is alive at the end of a turn bites for a seventh of its life;
a chilled one misses one bite. Trial figures only.

  python3 shells.py [quick]      no dependencies"""
import itertools, random, sys
from functools import lru_cache
from weapons import KINDS, groups

ROOM, FIGHTS = 12, 6
#        power, goes through hardness, shape, chills
SETS = {
    "piercing simply better": {"plain": (120, 0, "one", 0), "pierce": (120, 1, "one", 0), "chill": (80, 0, "one", 1)},
    "piercing weaker":        {"plain": (120, 0, "one", 0), "pierce": (80, 1, "one", 0), "chill": (80, 0, "one", 1)},
    "piercing weaker, burst": {"plain": (120, 0, "one", 0), "pierce": (80, 1, "one", 0), "blast": (60, 0, "fan", 0)},
}


def road(n, weights, seed):
    """n groups of one to three foes from a road where small, middle, big and hard-shelled ones are this common."""
    r = random.Random(seed)
    for _ in range(n):
        cells = r.sample([(a, b) for a in range(2) for b in range(3)], r.choice([1, 2, 3]))
        yield tuple((*KINDS[r.choices(list(KINDS), weights)[0]], *c) for c in cells)


def aim(foes, life, power, through, shape):
    alive = [i for i, v in enumerate(life) if v]
    whom = [[i] for i in alive] if shape == "one" else [[i for i in alive if foes[i][2] == r] for r in {foes[i][2] for i in alive}]
    for who in whom:
        yield who, tuple(max(0, v - max(0, power - (0 if through else foes[i][1]))) if i in who else v for i, v in enumerate(life))


def fight(foes, kinds):
    """Every sensible way to win: {shells used of each kind: least harm + 10 a turn}."""
    names = list(kinds)
    @lru_cache(None)
    def go(life, depth):
        if not any(life):
            return {(0,) * len(names): 0}
        if depth == 7:
            return {}
        out = {}
        for k in [None] + names:
            shots = [((), life)] if k is None else list(aim(foes, life, *kinds[k][:3]))
            for who, l in shots:
                cold = set(who) if k and kinds[k][3] else set()
                for _, m in ([((), l)] if not any(l) else list(aim(foes, l, 40, 0, "fan"))):
                    if m == life and not cold:
                        continue
                    harm = 10 + sum(foes[i][0] // 7 for i, v in enumerate(m) if v and i not in cold)
                    for used, h in go(m, depth + 1).items():
                        u = tuple(n + (names[j] == k) for j, n in enumerate(used))
                        if sum(u) <= 6 and h + harm < out.get(u, 9e9):
                            out[u] = h + harm
        return {u: h for u, h in out.items() if not any(w != u and all(a <= b for a, b in zip(w, u)) and g <= h for w, g in out.items())}
    return go(tuple(f[0] for f in foes), 0)


def trip(fights, room):
    """Least harm over the trip with this split. A fight that cannot be won is run from, at a price of 120."""
    state = {room: 0}
    for f in fights:
        new = {}
        for left, h in state.items():
            for used, more in list(f.items()) + [((0,) * len(room), 120)]:
                l = tuple(a - b for a, b in zip(left, used))
                if min(l) >= 0 and h + more < new.get(l, 9e9):
                    new[l] = h + more
        state = new
    return min(state.values())


if __name__ == "__main__":
    trips = 8 if "quick" in sys.argv else 24
    pool = [g for g in groups(400) if len(g) <= 3][:trips * FIGHTS]
    for title, kinds in SETS.items():
        table = [fight(g, kinds) for g in pool]
        runs = [table[i * FIGHTS:(i + 1) * FIGHTS] for i in range(trips)]
        splits = [s for s in itertools.product(range(0, ROOM + 1, 3), repeat=len(kinds)) if sum(s) == ROOM]
        cost = {s: [trip(r, s) for r in runs] for s in splits}
        mean = {s: sum(c) / trips for s, c in cost.items()}
        blind = min(mean, key=mean.get)
        knowing = sum(min(cost[s][i] for s in splits) for i in range(trips)) / trips
        print(f"\n{title}: {', '.join(kinds)}")
        for i, k in enumerate(kinds):
            only = tuple(ROOM if j == i else 0 for j in range(len(kinds)))
            print(f"  only {k:8}{mean[only]:>7.0f}")
        print(f"  best one split for every trip {blind}{mean[blind]:>7.0f}\n  the right split for each trip{'':10}{knowing:>7.0f}")

    # What if a special shell takes more room than a plain one? Two roads, best split on each, and what the other road's split costs.
    kinds = SETS["piercing weaker"]
    roads = {"soft road": (5, 3, 3, 0), "shell road": (3, 1, 0, 7), "both": (5, 3, 2, 3)}
    runs = {}
    for name, w in roads.items():
        table = [fight(g, kinds) for g in road(trips * FIGHTS, w, 3)]
        runs[name] = [table[i * FIGHTS:(i + 1) * FIGHTS] for i in range(trips)]
    for size in (1, 1.5, 2):
        cost = {n: {} for n in roads}
        for pierce in range(0, int(ROOM / size) + 1):
            for chill in range(0, int(ROOM / size) + 1 - pierce):
                split = (int(ROOM - size * (pierce + chill)), pierce, chill)
                for n in roads:
                    cost[n][split] = sum(trip(r, split) for r in runs[n]) / trips
        right = {n: min(c, key=c.get) for n, c in cost.items()}
        print(f"\na special shell takes {size} of {ROOM}, piercing weaker ({', '.join(kinds)})")
        for n in roads:
            rest = "".join(f"  {m} split {cost[n][right[m]]:.0f}" for m in roads if m != n)
            print(f"  {n:11} best {right[n]} {cost[n][right[n]]:.0f}  all plain {cost[n][(ROOM, 0, 0)]:.0f}{rest}")
