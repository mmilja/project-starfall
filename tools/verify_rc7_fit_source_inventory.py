"""Validate exact fitting-source and roadmap evidence, not just row totals."""
from __future__ import annotations

import argparse
from collections import Counter
from pathlib import Path
import re

SCALES = (100, 125, 150, 175)
ROW = re.compile(
    r"FIT SOURCE READ ([0-3]) (keyboard|controller) scale=(100|125|150|175) slot=([01]) "
    r"popup=true input_selected=true metadata=([01]) need=\S+ available=\S+ "
    r"visible=true accessible=true bounds=true arrangement=true actual_rect=.+ viewport=.+ profile=true"
)
FINAL = "FIT SOURCE READ failures=0"


def validate(text: str, scale: int) -> int:
    if scale not in SCALES:
        raise ValueError(f"Unknown fitting-source scale: {scale}")
    expected = {(mode, method, scale, slot) for mode in range(4)
                for method in ("keyboard", "controller") for slot in range(2)}
    seen = Counter()
    final = 0
    for line in text.splitlines():
        if line == FINAL:
            final += 1
        elif line.startswith("FIT SOURCE READ "):
            match = ROW.fullmatch(line)
            if match is None:
                raise ValueError(f"Invalid fitting-source evidence row: {line}")
            mode, method, actual_scale, slot, metadata = match.groups()
            if slot != metadata:
                raise ValueError(f"Fitting-source selected metadata differs from slot: {line}")
            seen[int(mode), method, int(actual_scale), int(slot)] += 1
        elif line.startswith(("SCRIPT ERROR:", "ERROR:")):
            raise ValueError(f"Fitting-source execution error: {line}")
    if final != 1 or seen != Counter({case: 1 for case in expected}):
        raise ValueError(f"Fitting-source evidence inventory mismatch: scale={scale}, "
                         f"finals={final}, missing={sorted(expected-set(seen))}, "
                         f"unexpected={sorted(set(seen)-expected)}, "
                         f"duplicate={sorted(k for k, n in seen.items() if n != 1)}")
    return sum(seen.values())


ROADMAP_ROW = re.compile(
    r"ROADMAP READ ([0-3]) (keyboard|controller) scale=(100|125|150|175) "
    r"seen=22 total=22 focus=22 reverse=true filter=true fixed=true profile=true"
)
ROADMAP_FINAL = "ROADMAP READ failures=0"


def validate_roadmap(text: str, scale: int) -> int:
    if scale not in SCALES:
        raise ValueError(f"Unknown roadmap scale: {scale}")
    expected = {(mode, method, scale) for mode in range(4)
                for method in ("keyboard", "controller")}
    seen = Counter()
    final = 0
    for line in text.splitlines():
        if line == ROADMAP_FINAL:
            final += 1
        elif line.startswith("ROADMAP READ "):
            match = ROADMAP_ROW.fullmatch(line)
            if match is None:
                raise ValueError(f"Invalid roadmap evidence row: {line}")
            mode, method, actual_scale = match.groups()
            seen[int(mode), method, int(actual_scale)] += 1
        elif line.startswith(("SCRIPT ERROR:", "ERROR:")):
            raise ValueError(f"Roadmap execution error: {line}")
    if final != 1 or seen != Counter({case: 1 for case in expected}):
        raise ValueError(f"Roadmap evidence inventory mismatch: scale={scale}, "
                         f"finals={final}, missing={sorted(expected-set(seen))}, "
                         f"unexpected={sorted(set(seen)-expected)}, "
                         f"duplicate={sorted(k for k, n in seen.items() if n != 1)}")
    return sum(seen.values())


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--kind", choices=("fit-source", "roadmap"), default="fit-source")
    parser.add_argument("--scale", required=True, choices=SCALES, type=int)
    parser.add_argument("log", type=Path)
    args = parser.parse_args()
    text = args.log.read_text(encoding="utf-8-sig")
    validator, marker = ((validate, "FIT SOURCE INVENTORY") if args.kind == "fit-source"
                         else (validate_roadmap, "ROADMAP INVENTORY"))
    count = validator(text, args.scale)
    print(f"{marker} scale={args.scale} exact={count} failures=0")


if __name__ == "__main__":
    main()
