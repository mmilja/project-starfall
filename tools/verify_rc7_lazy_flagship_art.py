"""Require exact matched natural terminal art evidence, never publish a pack."""
import argparse
import hashlib
import json
import re
from pathlib import Path
from rc7_arrival_pixel_scope_check import decode_png


def require(condition, detail):
    if not condition:
        raise ValueError(detail)


def capture_pixels(folder, capture, decoded):
    """Bind the saved PNGs to the actual probe's pixel receipt and crop.

    Each invocation has its own probe log and file checks. Only the pure PNG
    decode may be reused when the original encoded bytes are exactly equal
    within the same pair; no source, gameplay or capture receipt is reused.
    """
    viewport = capture.get("viewport")
    require(isinstance(viewport, list) and len(viewport) == 2 and
            all(type(n) is int and n > 0 for n in viewport), f"{folder}: invalid viewport receipt")
    rect = re.fullmatch(r"\[P: \((\d+), (\d+)\), S: \((\d+), (\d+)\)\]", capture.get("roi", ""))
    require(rect is not None, f"{folder}: missing exact ROI receipt")
    x, y, width, height = map(int, rect.groups())
    vw, vh = viewport
    # Godot roundi on a nonnegative coordinate rounds half up.
    expected = (0, (vh * 150 + 480) // 960, vw, (vh * 370 + 480) // 960)
    require((x, y, width, height) == expected and width > 0 and height > 0 and
            x + width <= vw and y + height <= vh, f"{folder}: wrong authored ROI")
    pixel_hash = capture.get("roi_sha256")
    require(isinstance(pixel_hash, str) and re.fullmatch("[0-9a-f]{64}", pixel_hash),
            f"{folder}: malformed actual ROI digest")

    def pixels(name):
        raw = (folder / name).read_bytes()
        require(raw.startswith(b"\x89PNG\r\n\x1a\n"), f"{folder}: missing PNG {name}")
        # A bytes dictionary compares the full key on hash collisions; no
        # digest-only trust. This cache lasts only for one matched pair.
        if raw not in decoded:
            decoded[raw] = decode_png(raw)
        return decoded[raw]

    frame = pixels("frame.png")
    boss = pixels("boss.png")
    require(frame[:2] == (vw, vh) and boss[:2] == (width, height),
            f"{folder}: saved PNG dimensions differ from actual receipt")
    expected_pixels = b"".join(frame[2][4 * (vw * row + x):4 * (vw * row + x + width)]
                               for row in range(y, y + height))
    require(expected_pixels == boss[2], f"{folder}: saved boss PNG is not the actual full-frame crop")
    require(hashlib.sha256(boss[2].hex().encode("ascii")).hexdigest() == pixel_hash,
            f"{folder}: native ROI pixel receipt differs from stored PNG")


def read(folder, decoded=None):
    lines = (folder / "probe.log").read_text(encoding="utf-8-sig").splitlines()
    rows = [json.loads(line[len("LAZY FLAGSHIP RESULT "):]) for line in lines if line.startswith("LAZY FLAGSHIP RESULT ")]
    require(len(rows) == 1, f"{folder}: exact one result required")
    row = rows[0]
    require(row["failures"] == 0 and not row["logic_only"] and row["capture"], f"{folder}: actual native proof missing")
    checks = row.get("checks")
    require(type(checks) is int and checks > 0 and
            lines.count(f"LAZY FLAGSHIP checks={checks} failures=0") == 1,
            f"{folder}: actual completed check marker differs from result")
    capture_pixels(folder, row["capture"], {} if decoded is None else decoded)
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
            decoded = {}
            base, candidate = [read(folder / arm, decoded) for arm in ("baseline", "candidate")]
            for key in ("mode", "route", "legacy", "source_before", "source_after", "geometry", "texture", "mounted_at", "capture"):
                require(base[key] == candidate[key], f"{route} {variant}: mismatched {key}")
            require(base["baseline"] and not candidate["baseline"], "Wrong arm identity")
            require(candidate["route"] == route and candidate["legacy"] == (variant == "Legacy-Normal"), "Wrong route/legacy arm")
            require(candidate["mode"] == ("Expert" if variant == "Expert" else "Normal"), "Wrong mode")
            require(not candidate["title_cache"] and not candidate["returned_cache"] and len(candidate["mounted_cache"]) == 1, "Wrong residency")
            png = [hashlib.sha256((folder / arm / "boss.png").read_bytes()).hexdigest() for arm in ("baseline", "candidate")]
            require(png[0] == png[1], f"{route} {variant}: exact boss ROI PNG differs")
            frame_equal = (folder / "baseline/frame.png").read_bytes() == (folder / "candidate/frame.png").read_bytes()
            pairs.append({"route": route, "variant": variant, "boss_png_sha256": png[0], "title_static_bytes_saved": base["title_counts"]["static_bytes"] - candidate["title_counts"]["static_bytes"], "pixel_receipts_bound": 2, "full_frame_png_equal": frame_equal})
    require(len(pairs) == 9, "Missing native pairs")
    result = {"baseline": args.baseline, "candidate": args.candidate, "pairs": pairs, "pixel_receipt_cases": 2 * len(pairs)}
    (args.evidence / "matched.json").write_text(json.dumps(result, indent=2) + "\n", encoding="utf-8")
    print("LAZY FLAGSHIP MATCHED", json.dumps(result))


if __name__ == "__main__":
    main()
