#!/usr/bin/env python3
"""Builds CharacterIndex.tsv (иероглиф, номер ключа, число черт, частотность).

The last column is a rough frequency tier taken from legacy national encodings:
0 = level 1 of GB 2312 or Big5 (the few thousand everyday characters),
1 = elsewhere in GB 2312 / Big5, 2 = everything else (rare, variant, archaic).

Inputs
  --dictionary  dictionary.txt from Make Me a Hanzi (one JSON object per line,
                fields "character", "decomposition", "radical")
  --strokes     StrokeAssets/Characters (hanzi-writer-data: <HEX>.json with "strokes")
  --catalog     Features/RadicalCatalog.swift (the 214 Kangxi radicals)
  --out         CharacterIndex.tsv

The stroke count is the number of strokes in the hanzi-writer data, so the index
covers exactly the characters the app can animate.
"""
import argparse
import json
import re
import sys
from pathlib import Path


def load_catalog(path):
    text = Path(path).read_text(encoding="utf-8")
    rows = re.findall(r'\("(.)", (\d+), "[^"]*", "([^"]*)"\)', text)
    if len(rows) != 214:
        sys.exit(f"catalog has {len(rows)} radicals, expected 214")
    by_form = {}
    for number, (glyph, _strokes, _variants) in enumerate(rows, 1):
        by_form[glyph] = number
    for number, (_glyph, _strokes, variants) in enumerate(rows, 1):
        for form in variants:
            by_form.setdefault(form, number)
    return by_form, {glyph: n for n, (glyph, _s, _v) in enumerate(rows, 1)}


# Radical forms of Make Me a Hanzi that are not Kangxi forms or variants listed in
# the catalogue; each is mapped to the Kangxi radical that dictionaries use.
EXTRA_FORMS = {
    "兀": "儿", "⺀": "冫", "刁": "刀", "⺊": "卜", "孑": "子", "民": "氏",
    "炏": "火", "⺳": "网", "羋": "羊", "肀": "聿", "虎": "虍", "龶": "生",
}


def tier(char):
    """0 common, 1 known, 2 rare (see the module docstring)."""
    known = False
    try:
        data = char.encode("gb2312")
        if 0xB0 <= data[0] <= 0xD7:
            return 0
        known = True
    except UnicodeEncodeError:
        pass
    try:
        data = char.encode("big5")
        if 0xA4 <= data[0] <= 0xC5 or (data[0] == 0xC6 and data[1] <= 0x7E):
            return 0
        known = True
    except UnicodeEncodeError:
        pass
    return 1 if known else 2


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dictionary", required=True)
    ap.add_argument("--strokes", required=True)
    ap.add_argument("--catalog", required=True)
    ap.add_argument("--out", required=True)
    args = ap.parse_args()

    by_form, by_glyph = load_catalog(args.catalog)
    for form, glyph in EXTRA_FORMS.items():
        by_form.setdefault(form, by_glyph[glyph])
    fu = by_glyph["阜"]
    yi = by_glyph["邑"]

    radicals = {}
    decomp = {}
    with open(args.dictionary, encoding="utf-8") as fh:
        for line in fh:
            line = line.strip()
            if not line:
                continue
            item = json.loads(line)
            radicals[item["character"]] = item.get("radical", "")
            decomp[item["character"]] = item.get("decomposition", "")

    rows, unmapped, no_radical = [], [], []
    for file in sorted(Path(args.strokes).glob("*.json")):
        char = chr(int(file.stem, 16))
        # Radical-supplement and other non-hanzi blocks are not searchable.
        cp = ord(char)
        if not (0x3400 <= cp <= 0x4DBF or 0x4E00 <= cp <= 0x9FFF or 0x20000 <= cp <= 0x2FA1F
                or 0xF900 <= cp <= 0xFAFF):
            continue
        strokes = len(json.loads(file.read_text(encoding="utf-8"))["strokes"])
        form = radicals.get(char)
        if form is None or form == "":
            no_radical.append(char)
            continue
        if form == "阝":
            # Left 阝 is 阜 (hill), right 阝 is 邑 (city).
            number = fu if decomp.get(char, "").startswith("⿰阝") else yi
        else:
            number = by_form.get(form)
        if number is None:
            unmapped.append((char, form))
            continue
        rows.append((char, number, strokes, tier(char)))

    rows.sort(key=lambda r: ord(r[0]))
    Path(args.out).write_text("".join(f"{c}\t{n}\t{s}\t{t}\n" for c, n, s, t in rows), encoding="utf-8")
    print(f"written {len(rows)} characters")
    for level in (0, 1, 2):
        print(f"tier {level}: {sum(1 for r in rows if r[3] == level)}")
    print(f"no radical in dictionary: {len(no_radical)} {''.join(no_radical[:40])}")
    print(f"unmapped radical forms: {len(unmapped)} {unmapped[:40]}")


if __name__ == "__main__":
    main()
