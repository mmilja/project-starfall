"""Inventory game-facing Starfall assets without claiming every path is loaded.

Direct references are parsed from project runtime source/scene files. The
Vanguard fitter constructs paths at runtime, so it has its own explicit
evidence category. Unknown usage is a review queue, never a deletion rule.
"""
import argparse
import collections
import csv
import re
import subprocess
from pathlib import Path


EXTENSIONS = {".png", ".svg", ".webp", ".wav", ".ogg"}
RUNTIME = {".gd", ".tscn", ".tres", ".godot"}
TEXTURE = re.compile(r'res://((?:art|rc/art)/[A-Za-z0-9_./-]+\.(?:png|svg|webp|wav|ogg))')
STYLE = re.compile(r"^game/art/vanguard/([^/]+)/([^/]+)/")
REPO = Path(__file__).resolve().parents[1]


def tracked(root):
    result = subprocess.check_output(["git", "ls-files", "-z", "game"], cwd=root)
    return [Path(p.decode()) for p in result.split(b"\0") if p]


def classify(path):
    part = path.parts
    if part[1:4] == ("rc", "art", "sectors"):
        return "sector backdrop", "repair / A14–A19", "docs in game/rc/art/sectors"
    if part[1:4] == ("rc", "art", "flagships"):
        return ("boss part" if path.stem.startswith("part_") else "boss hull",
                "repair / A14–A19", "docs in game/rc/art/flagships")
    if part[1:4] == ("rc", "art", "world_sources"):
        return "owned threat source", "keep anchor / A12–A19", "docs in game/rc/art/world_sources"
    if path.suffix in {".ogg", ".wav"}:
        return "audio", "keep for balance review / A20", "verify in notices"
    style = STYLE.match(path.as_posix())
    if style:
        theme, layer = style.groups()
        weapons = any(word in path.stem for word in ("cannon", "beam", "spreader"))
        if layer in {"parts", "effects"}:
            return f"{theme}: {layer}", "repair / A02–A11" if weapons else "review / A09–A11", "Vanguard kit rights: verify"
        return f"{theme}: {layer}", "review / A02", "Vanguard kit rights: verify"
    if path.as_posix().startswith("game/art/enemies/") or "/sprites/enemies/" in path.as_posix():
        return "enemy silhouette", "repair / A12–A13", "verify in notices"
    if path.as_posix().startswith("game/rc/art/"):
        return "interface art", "repair / A21", "verify in notices"
    if part[2] == "derelict_belt":
        return "historical sector", "retirement review only", "verify references and rights before any change"
    return f"{part[2]}: sector or shared art", "review / A12–A21", "verify in notices"


def inventory(root):
    files = tracked(root)
    references = collections.defaultdict(set)
    for path in files:
        if path.suffix not in RUNTIME:
            continue
        for match in TEXTURE.finditer((root / path).read_text(encoding="utf-8")):
            references["game/" + match.group(1)].add(path.as_posix())
    for path in sorted(files):
        if not path.as_posix().startswith(("game/art/", "game/rc/art/")) or path.suffix not in EXTENSIONS:
            continue
        label = path.as_posix()
        role, decision, provenance = classify(path)
        if label in references:
            evidence = "literal runtime source: " + "; ".join(sorted(references[label]))
        elif STYLE.match(label):
            evidence = "dynamic Vanguard fitting family; confirm variant admission"
        else:
            evidence = "not matched literally; resolve indirect usage before considering retirement"
        yield (label, (root / path).stat().st_size, role, decision, provenance, evidence)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=REPO)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    rows = list(inventory(args.root))
    assert len(rows) == len({row[0] for row in rows})
    assert sum(row[2] == "sector backdrop" for row in rows) == 6
    assert sum(row[2] == "boss hull" for row in rows) == 12
    with args.out.open("w", encoding="utf-8", newline="") as out:
        writer = csv.writer(out, lineterminator="\n", delimiter="\t")
        writer.writerow(("file", "bytes", "role", "proposed disposition", "provenance lead", "reference evidence"))
        writer.writerows(rows)
    print(f"RC5 art inventory: {len(rows)} files, {sum(row[1] for row in rows):,} bytes")
    counts = collections.Counter(row[5].split(":")[0] for row in rows)
    print(dict(counts))


if __name__ == "__main__":
    main()
