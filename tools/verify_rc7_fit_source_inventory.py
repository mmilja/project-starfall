"""Validate the exact real fitting-source evidence matrix, not just row totals."""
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


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--scale", required=True, choices=SCALES, type=int)
    parser.add_argument("log", type=Path)
    args = parser.parse_args()
    count = validate(args.log.read_text(encoding="utf-8-sig"), args.scale)
    print(f"FIT SOURCE INVENTORY scale={args.scale} exact={count} failures=0")


if __name__ == "__main__":
    main()
