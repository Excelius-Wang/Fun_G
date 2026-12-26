"""Fetches the recordings the music and the sounds are made from into raw/, which stays out of git.
All of them are CC0, see README.md. Needs curl and `pip install py7zr`."""
import json
import re
import subprocess
import sys
import urllib.parse
import zipfile
from pathlib import Path

RAW = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent / "raw"
OGA = "https://opengameart.org/sites/default/files/"
PACKS = {
    "accordion": "https://github.com/freepats/button-accordion-HN/releases/download/2024-03-29/ButtonAccordionHN-SFZ+WAV-20240329.7z",
    "guitar": "https://freepats.zenvoid.org/Guitar/SpanishClassicalGuitar/SpanishClassicalGuitar-SFZ+FLAC-20190618.7z",
    "steps": OGA + "Fantozzi-footsteps.7z",
    "metal": OGA + "100-CC0-wood-metal-SFX.zip",
    "things": OGA + "100-CC0-SFX_0.zip",
    "chain": OGA + "80-CC0-RPG-SFX_0.zip",
    "water": OGA + "water-splash-slime-sfx.zip",
    "guns": OGA + "Prepared%20SFX%20Library.7z",
}
VSCO = "https://raw.githubusercontent.com/sgossner/VSCO-2-CE/master/"
WANT = {"Strings/Cello Section/susvib/": "_v1_1.", "Strings/Solo Contrabass/Pizz/": "_v1_rr1.", "Keys/Upright Nr1/": "_pp_RR1.",
        "Percussion/Marimba/": "loud_01", "VSCO 1 Percussion/drums/other/ethnic/giant/hand/": "_hit_"}


def fetch(url, to):
    to.parent.mkdir(parents=True, exist_ok=True)
    if not to.exists():
        subprocess.run(["curl", "-fsSL", "-o", str(to), url], check=True)
    return to


def unpack(pack, to):
    if to.exists():
        return
    if pack.suffix == ".zip":
        box = zipfile.ZipFile(pack)
        names = box.namelist()
    else:
        import py7zr
        box = py7zr.SevenZipFile(pack)
        names = box.getnames()
    assert not any(n.startswith("/") or ".." in n.split("/") for n in names), "path leaves the folder"
    box.extractall(to)


for name, url in PACKS.items():
    unpack(fetch(url, RAW / "packs" / url.split("/")[-1]), RAW / name)
fetch(OGA + "storm_arwen_2022.flac", RAW / "storm.flac")
fetch(OGA + "birds-isaiah658_0.ogg", RAW / "birds.ogg")
fetch(OGA + "loop_generator_1.mp3", RAW / "motor.mp3")
fetch(OGA + "cannon_fire_0.ogg", RAW / "cannon_fire.ogg")
tree = json.loads(fetch("https://api.github.com/repos/sgossner/VSCO-2-CE/git/trees/master?recursive=1", RAW / "packs/vsco.json").read_text())["tree"]
for path in (t["path"] for t in tree):
    if any(path.startswith(d) and w in path for d, w in WANT.items()):
        fetch(VSCO + urllib.parse.quote(path), RAW / "vsco" / path.split("/")[-1])

# For the music to come: harmonica and brake drum, guitars, bass and drum kit
RAW_GIT = "https://raw.githubusercontent.com/"
DUST = {
    "sgossner/VCSL": [(r".*Special20.*/Sustains/(?:Normal|HandVib|Vib|Soft)/(.+\.wav)", ""), (r".*/Brake Drum/(BrakeDrum\d_(?:Hammer|YarnM).+\.wav)", ""),
                      (r".*/Grand Piano, Kawai/Sustains/(GPiano_sus_[A-G]#?[0-5]_v[23]_rr1_Player\.wav)", "")],
    "sfzinstruments/karoryfer.shinyguitar": [(r"Samples/acoustic/([a-g]b?\d_vl[23]_rr[12])_1(\.wav)", "arch_")],
    "sfzinstruments/karoryfer.black-and-green-guitars": [(r"Samples/black/ord/(twang_[a-g]b?[3456]_(?:mf|f)_rr[12]\.wav)", "")],
    "sfzinstruments/karoryfer.growlybass": [(r"sustain/([a-g]b?\d_p_rr[12]\.wav)", "bass_")],
    "sfzinstruments/karoryfer.swirly-drums": [(r"Samples/(?:marching_kick|snare_main|hat_closed|hat_foot|tom_floor)/((?:marching_kick_vl8|snare_hit_vl[37]|hh_closed_vl4|hh_foot_vl5|tom_floor_vl6)_rr.+\.wav)", "kit_")],
}
for repo, wanted in DUST.items():
    listing = fetch("https://api.github.com/repos/%s/git/trees/HEAD?recursive=1" % repo, RAW / "packs" / (repo.split("/")[1] + ".json"))
    for path in (t["path"] for t in json.loads(listing.read_text())["tree"]):
        for pattern, front in wanted:
            m = re.fullmatch(pattern, path)
            if m:
                fetch(RAW_GIT + repo + "/HEAD/" + urllib.parse.quote(path), RAW / "dust" / (front + "".join(m.groups())))
print("ready in", RAW)
