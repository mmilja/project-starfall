"""Require exact matched natural terminal art evidence, never publish a pack."""
import argparse
import hashlib
import json
from pathlib import Path


def require(condition, detail):
    if not condition:
        raise ValueError(detail)


def read(folder):
    lines = (folder / "probe.log").read_text(encoding="utf-8-sig").splitlines()
    rows = [json.loads(line[len("LAZY FLAGSHIP RESULT "):]) for line in lines if line.startswith("LAZY FLAGSHIP RESULT ")]
    require(len(rows) == 1, f"{folder}: exact one result required")
    row = rows[0]
    require(row["failures"] == 0 and not row["logic_only"] and row["capture"], f"{folder}: actual native proof missing")
    for name in ("boss.png", "frame.png"):
        require((folder / name).read_bytes().startswith(b"\x89PNG\r\n\x1a\n"), f"{folder}: missing PNG {name}")
    return row


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--evidence", type=Path, required=True)
    parser.add_argument("--candidate", required=True)
    parser.add_argument("--baseline", required=True)
    args = parser.parse_args()
    pairs = []
    for route in ("orbital_defense", "crimson_nebula", "final_armada"):
        for variant in ("Normal", "Expert", "Legacy-Normal"):
            folder = args.evidence / route / variant
            base, candidate = [read(folder / arm) for arm in ("baseline", "candidate")]
            for key in ("mode", "route", "legacy", "source_before", "source_after", "geometry", "texture", "mounted_at", "capture"):
                require(base[key] == candidate[key], f"{route} {variant}: mismatched {key}")
            require(base["baseline"] and not candidate["baseline"], "Wrong arm identity")
            require(candidate["route"] == route and candidate["legacy"] == (variant == "Legacy-Normal"), "Wrong route/legacy arm")
            require(candidate["mode"] == ("Expert" if variant == "Expert" else "Normal"), "Wrong mode")
            require(not candidate["title_cache"] and not candidate["returned_cache"] and len(candidate["mounted_cache"]) == 1, "Wrong residency")
            png = [hashlib.sha256((folder / arm / "boss.png").read_bytes()).hexdigest() for arm in ("baseline", "candidate")]
            require(png[0] == png[1], f"{route} {variant}: exact boss ROI PNG differs")
            pairs.append({"route": route, "variant": variant, "boss_png_sha256": png[0], "title_static_bytes_saved": base["title_counts"]["static_bytes"] - candidate["title_counts"]["static_bytes"]})
    require(len(pairs) == 9, "Missing native pairs")
    result = {"baseline": args.baseline, "candidate": args.candidate, "pairs": pairs}
    (args.evidence / "matched.json").write_text(json.dumps(result, indent=2) + "\n", encoding="utf-8")
    print("LAZY FLAGSHIP MATCHED", json.dumps(result))


if __name__ == "__main__":
    main()
