#!/usr/bin/env python3
"""Build the in-game Chinese font subset.

Downloads Noto Sans SC (variable), instantiates weight 600 and subsets it down to
the glyphs that actually appear in scripts/*.gd plus printable ASCII.

Usage:  pip install fonttools && python tools/make_font.py
Output: assets/font_sc.ttf  (about 40 KB)
"""

import glob
import os
import subprocess
import sys
import tempfile
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC_URL = "https://raw.githubusercontent.com/google/fonts/main/ofl/notosanssc/NotoSansSC%5Bwght%5D.ttf"
OUT = os.path.join(ROOT, "assets", "font_sc.ttf")
WEIGHT = 600


def main() -> int:
    from fontTools.ttLib import TTFont
    from fontTools.varLib.instancer import instantiateVariableFont

    chars = set()
    for path in glob.glob(os.path.join(ROOT, "scripts", "*.gd")):
        with open(path, encoding="utf-8") as fh:
            chars |= set(fh.read())
    chars = {c for c in chars if c.isprintable() or c == "\u3000"}
    chars |= {chr(i) for i in range(32, 127)}
    chars |= set("　，。！？、：；·—…（）《》%+-×")

    tmp = tempfile.mkdtemp()
    src = os.path.join(tmp, "nsc.ttf")
    print("download", SRC_URL)
    urllib.request.urlretrieve(SRC_URL, src)

    print("subset", len(chars), "chars")
    inst = instantiateVariableFont(TTFont(src), {"wght": WEIGHT})
    inst.save(os.path.join(tmp, "nsc_w.ttf"))

    chars_file = os.path.join(tmp, "chars.txt")
    with open(chars_file, "w", encoding="utf-8") as fh:
        fh.write("".join(sorted(chars)))

    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    subprocess.run(
        [sys.executable, "-m", "fontTools.subset", os.path.join(tmp, "nsc_w.ttf"),
         "--text-file=" + chars_file, "--output-file=" + OUT,
         "--layout-features=", "--no-hinting", "--desubroutinize"],
        check=True,
    )
    print("wrote", OUT, os.path.getsize(OUT), "bytes")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
