"""The people on the sea wall, moving: Nora, Toby and his dog, and four who dig salt. Cut from the pictures we have, the rest painted (puppet.py and one rig for each).

    python3 move_people.py [--only=toby] [--sheet=FOLDER] [--out=FOLDER]

writes nora_moves.png, toby_moves.png, rusty_moves.png, diggers_moves.png and moves.json into godot/opening/art. --sheet: every picture enlarged, to look for faults."""
import importlib
import json
import os
import sys
from multiprocessing import Pool
from puppet import contact, pack

HERE = os.path.dirname(os.path.abspath(__file__))
opt = {a[2:].split("=", 1)[0]: a.split("=", 1)[1] for a in sys.argv[1:] if "=" in a}
OUT = opt.get("out", os.path.join(HERE, "../../../godot/opening/art"))
WHO = opt["only"].split(",") if "only" in opt else ["nora", "toby", "rusty", "diggers"]


def one(who):
    rig = importlib.import_module("move_" + who)
    moves = rig.moves()
    if "sheet" in opt:
        os.makedirs(opt["sheet"], exist_ok=True)
        contact(who, moves, opt["sheet"], 4, ground=rig.FOOT)
    return pack(who, rig.CELL, rig.FOOT, moves, OUT)


def write(book, path):
    with open(path, "w") as f:
        f.write("{\n" + ",\n".join(f'"{who}": {{"cell": {b["cell"]}, "foot": {b["foot"]}, "columns": {b["columns"]}, "rows": {b["rows"]}, "soles": {json.dumps(b["soles"])}, "moves": {{\n' + ",\n".join(f'  "{k}": {json.dumps(v)}' for k, v in b["moves"].items()) + "\n}}" for who, b in book.items()) + "\n}\n")


if __name__ == "__main__":
    path = os.path.join(OUT, "moves.json")
    book = json.load(open(path)) if os.path.exists(path) else {}
    with Pool(len(WHO)) as p:
        book.update(zip(WHO, p.map(one, WHO)))
    write(book, path)
