#!/usr/bin/env python3
"""Cut the static font instances Deadbolt bundles from the OFL variable fonts.

Sources (all SIL Open Font License 1.1, from github.com/google/fonts):
  ofl/fraunces/Fraunces[SOFT,WONK,opsz,wght].ttf
  ofl/instrumentsans/InstrumentSans[wdth,wght].ttf
  ofl/jetbrainsmono/JetBrainsMono[wght].ttf

Usage (from the repo root):
  python3 -m venv tools/.venv && tools/.venv/bin/pip install fonttools
  # download the three files above into tools/.cache/ as Fraunces.ttf,
  # InstrumentSans.ttf, JetBrainsMono.ttf (see README "Regenerating assets")
  tools/.venv/bin/python tools/make_fonts.py

Static instances keep runtime simple: every face has its own PostScript name,
so SwiftUI's Font.custom(_:size:relativeTo:) picks it up with Dynamic Type.
"""
from pathlib import Path

from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

ROOT = Path(__file__).resolve().parent.parent
CACHE = ROOT / "tools" / ".cache"
OUT = ROOT / "Deadbolt" / "Resources" / "Fonts"

# (source, family, style, postscript, axis locations)
INSTANCES = [
    ("Fraunces.ttf", "Fraunces Deadbolt", "SemiBold", "FrauncesDeadbolt-SemiBold",
     {"wght": 600, "opsz": 48, "SOFT": 0, "WONK": 1}),
    ("Fraunces.ttf", "Fraunces Deadbolt", "Black", "FrauncesDeadbolt-Black",
     {"wght": 900, "opsz": 144, "SOFT": 0, "WONK": 1}),
    ("InstrumentSans.ttf", "Instrument Sans Deadbolt", "Regular", "InstrumentSansDeadbolt-Regular",
     {"wght": 400, "wdth": 100}),
    ("InstrumentSans.ttf", "Instrument Sans Deadbolt", "Medium", "InstrumentSansDeadbolt-Medium",
     {"wght": 500, "wdth": 100}),
    ("InstrumentSans.ttf", "Instrument Sans Deadbolt", "SemiBold", "InstrumentSansDeadbolt-SemiBold",
     {"wght": 600, "wdth": 100}),
    ("JetBrainsMono.ttf", "JetBrains Mono Deadbolt", "Medium", "JetBrainsMonoDeadbolt-Medium",
     {"wght": 500}),
    ("JetBrainsMono.ttf", "JetBrains Mono Deadbolt", "ExtraBold", "JetBrainsMonoDeadbolt-ExtraBold",
     {"wght": 800}),
]


def set_names(font: TTFont, family: str, style: str, postscript: str) -> None:
    name = font["name"]
    full = f"{family} {style}"
    # Drop typographic family/subfamily + variation names, then write clean ones.
    for nid in (1, 2, 3, 4, 6, 16, 17, 25):
        name.removeNames(nameID=nid)
    for platform in ((3, 1, 0x409), (1, 0, 0)):
        name.setName(family, 1, *platform)
        name.setName("Regular", 2, *platform)
        name.setName(f"{postscript};deadbolt", 3, *platform)
        name.setName(full, 4, *platform)
        name.setName(postscript, 6, *platform)
        name.setName(family, 16, *platform)
        name.setName(style, 17, *platform)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for src, family, style, ps, axes in INSTANCES:
        vf = TTFont(CACHE / src)
        inst = instantiateVariableFont(vf, axes)
        for tag in ("STAT", "fvar", "avar", "HVAR", "MVAR", "gvar"):
            if tag in inst:
                del inst[tag]
        set_names(inst, family, style, ps)
        dest = OUT / f"{ps}.ttf"
        inst.save(dest)
        print(f"wrote {dest.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
