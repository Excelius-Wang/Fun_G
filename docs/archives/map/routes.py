"""北岸路书纸面试验。只比较拓扑，不给路长、风险或工时赋值。"""

from itertools import permutations

NAMES = dict(G="灰石镇", M="桥下集", S="盐灯驿", P="白盐港", T="双塔", W="搁浅拖船")
# 对照 docs/north-shore.svg。只取贯通两镇的路段，省略尽头支线。
BASE = ("GM", "MS", "SP", "GT", "TW", "WP")
RAMP = "MT"


def network(edges):
    adj = {node: [] for node in NAMES}
    for a, b in edges:
        adj[a].append(b)
        adj[b].append(a)
    return adj


def routes(adj, path="G"):
    if path[-1] == "P":
        yield path
        return
    for node in adj[path[-1]]:
        if node not in path:
            yield from routes(adj, path + node)


def compare(edges):
    adj = network(edges)
    trips = list(routes(adj))
    # 每条边往返各一次。只查改动两端，两方向分开，不含原地掉头。
    directions = sum(map(len, adj.values()))
    turns = sum(1 for node in RAMP for _ in permutations(adj[node], 2))
    print(f"{len(edges)} 段，{directions} 个行驶方向，坡道两端共 {turns} 种转向")
    print(f"{len(trips)} 条不重复节点的单程走法")
    for path in trips:
        print("  ", path, " → ".join(NAMES[n] for n in path))
    return set(trips)


if __name__ == "__main__":
    original = compare(BASE)
    proposal = compare((*BASE, RAMP))
    assert original == {"GMSP", "GTWP"}
    assert proposal == original | {"GMTWP", "GTMSP"}
