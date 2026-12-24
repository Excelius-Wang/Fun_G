#!/usr/bin/env python3
"""Which weapon is worth an action? Plays many made-up groups of foes with every weapon at hand and counts which ones
the shortest way of winning uses, and how much longer it takes without each. Every figure is a trial assumption.

  python3 weapons.py            about half a minute, no dependencies

A foe is (life, hardness, rank, lane). Three lanes, two ranks. A round does power - hardness, never less than nothing.
Shapes: one foe; burst = rounds one after the other, what is left of them goes on to the next foe; fan = a whole rank;
line = a whole lane; all = everybody."""
import random
from functools import lru_cache

KINDS = {"small": (40, 0), "middle": (80, 0), "big": (240, 0), "shell": (120, 80)}   # life, hardness
PRICE = {"heavy": 1.0, "burst": 1.0, "line": 1.0, "light": 0.0, "tactical": 3.0}     # what ammunition is worth when two ways are equally short


def groups(n, seed=7):
    """n groups of one to five foes. Small ones are the most common."""
    r = random.Random(seed)
    for _ in range(n):
        cells = r.sample([(a, b) for a in range(2) for b in range(3)], r.choice([1, 2, 3, 3, 4, 5]))
        yield tuple((*KINDS[r.choices(list(KINDS), [5, 3, 2, 2])[0]], *c) for c in cells)


def moves(foes, life, name, power, rounds, shape):
    """Every way of using the weapon once, as what everybody has left."""
    def hit(left, who, p):
        return tuple(max(0, v - max(0, p - foes[i][1])) if i in who else v for i, v in enumerate(left))
    alive = [i for i, v in enumerate(life) if v > 0]
    if shape == "all":
        yield hit(life, alive, power)
    elif shape == "fan":
        for rank in {foes[i][2] for i in alive}:
            yield hit(life, [i for i in alive if foes[i][2] == rank], power)
    elif shape == "line":
        for lane in {foes[i][3] for i in alive}:
            yield hit(life, [i for i in alive if foes[i][3] == lane], power)
    else:
        ways = {life}
        for _ in range(rounds):
            ways = {hit(w, [i], power) for w in ways for i, v in enumerate(w) if v > 0 and power > foes[i][1]} or ways
        yield from ways


def best(foes, arms):
    """(actions, ammunition, how often each weapon speaks) of the shortest way, the cheapest among equals."""
    @lru_cache(None)
    def go(life):
        if not any(life):
            return (0, 0.0, ())
        found = None
        for name, power, rounds, shape in arms:
            for left in moves(foes, life, name, power, rounds, shape):
                if left == life:
                    continue
                n, cost, used = go(left)
                now = (n + 1, cost + PRICE[name], used + (name,))
                if found is None or now[:2] < found[:2]:
                    found = now
        return found or (99, 0.0, ())
    return go(tuple(f[0] for f in foes))


def table(title, arms, many):
    names = [a[0] for a in arms]
    full = [best(g, arms) for g in many]
    said = sum(len(f[2]) for f in full)
    print(f"\n{title}\n  {'weapon':10}{'rounds':>10}{'share of actions':>18}{'longer without it':>19}")
    for a in arms:
        rest = tuple(b for b in arms if b[0] != a[0])
        without = [best(g, rest)[0] for g in many]
        ok = [(w, f[0]) for w, f in zip(without, full) if w < 99]
        stuck = len(without) - len(ok)
        share = sum(f[2].count(a[0]) for f in full) / said
        longer = sum(w - f for w, f in ok) / sum(f for _, f in ok)
        print(f"  {a[0]:10}{a[1]:>6} x{a[2]:<2}{share:>17.0%}{longer:>18.0%}" + (f"   {stuck} groups cannot be beaten" if stuck else ""))
    print(f"  {sum(f[0] for f in full) / len(full):.2f} actions a group")


if __name__ == "__main__":
    many = list(groups(160))
    table("A  as in MM2R: a burst or a wide shot is as strong per round as a single one",
          (("heavy", 120, 1, "one"), ("burst", 120, 2, "burst"), ("light", 60, 1, "fan"), ("tactical", 120, 1, "all")), many)
    for power in (40, 50, 60):
        table(f"B  a burst of 3 x {power} beside a single 120, no tactical weapon",
              (("heavy", 120, 1, "one"), ("burst", power, 3, "burst"), ("light", 40, 1, "fan")), many)
    for power in (80, 100, 120):
        table(f"C  the same with a gun that goes through a whole lane with {power}",
              (("heavy", 120, 1, "one"), ("burst", 40, 3, "burst"), ("line", power, 1, "line"), ("light", 40, 1, "fan")), many)
    print("\nE  shots with ammunition a group, and actions")
    big = (("heavy", 120, 1, "one"), ("burst", 40, 3, "burst"))
    for name, arms in (("heavy and burst", big), ("light as well", big + (("light", 40, 1, "fan"),)), ("light with 60", big + (("light", 60, 1, "fan"),))):
        f = [best(g, arms) for g in many]
        print(f"  {name:18}{sum(sum(PRICE[u] > 0 for u in x[2]) for x in f) / len(f):>6.2f}{sum(x[0] for x in f) / len(f):>8.2f}")
    for power in (40, 60, 80, 120):
        arms = (("heavy", 120, 1, "one"), ("light", 40, 1, "fan"))
        more = arms + (("tactical", power, 1, "all"),)
        a, b = [best(g, arms) for g in many], [best(g, more) for g in many]
        uses = sum(x[2].count("tactical") for x in b)
        print(f"\nD  a tactical {power} to all, beside heavy and light: each use saves {(sum(x[0] for x in a) - sum(x[0] for x in b)) / max(1, uses):.2f} actions, used {uses / len(many):.2f} times a group", end="")
    print()
