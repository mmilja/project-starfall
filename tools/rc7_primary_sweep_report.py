"""Compare unmodified C14 timings and independent every-step projectile witnesses."""
import argparse
import json
import re
from pathlib import Path

from rc7_measured_c14_frame_attribution_report import MODES, differences, digest, read

# ticks, terminal wave, root, Q, entry rank, pickups
EXPECTED = {"BulletCampaign": (21042, 26, "70d", 8115, 9, 5),
            "ExpertBulletCampaign": (22695, 28, "6a9", 9754, 14, 6)}


def load_run(path, mode, traced):
    lines = path.read_text().splitlines()
    if any("ERROR:" in line or "WARNING:" in line or "leaked" in line for line in lines):
        raise ValueError(f"Unclean run {path}")
    if sum(line.startswith("Godot Engine v4.7.2.stable.official.ed1daf0bf - ") for line in lines) != 1:
        raise ValueError(f"Unexpected engine {path}")
    row = read(path)
    ticks, wave, root, q, tier, pickups = EXPECTED[mode]
    source = row["source"]
    if (row["mode"] != mode or row["observed"] or row["phases"] or row["raw_prefix_samples"]
            or not row["alive"] or not row["terminal_mounted"] or row["wave"] != wave
            or row["ticks"] != ticks or row["samples"] != ticks // 120
            or len(row["sample_digests"]) != ticks // 120
            or len(row["accepted_contacts"]) != 5 or len(row["pickup_events"]) != pickups
            or source["mode"] != mode or source["route"] != "final_armada"
            or source["root"] != root.zfill(32) or source["total_q"] != q or source["entry_tier"] != tier):
        raise ValueError(f"Wrong route, input or incomplete flight {path}")
    markers = [line for line in lines if line.startswith("DENSE TRACE")]
    if len(markers) != int(traced) or (traced and not re.fullmatch(f"DENSE TRACE {ticks} [0-9a-f]{{64}}", markers[0])):
        raise ValueError(f"Invalid trace marker {path}")
    row["trace"] = markers[0].split()[-1] if traced else None
    return row


def compare(original, candidate):
    unequal = differences(original, candidate)
    unequal.extend(k for k in ("trace", "sample_digests") if original[k] != candidate[k])
    if unequal:
        raise ValueError(f"Trajectory mismatch in {unequal}")


def report(folder):
    result = {}
    for mode in MODES:
        def load(prefix, traced=False):
            return load_run(folder / f"{prefix}-{mode}.log", mode, traced)

        x, y = load("trace-A", True), load("trace-B", True)
        compare(x, y)
        # Instrumentation can affect allocation and equal-clock actor order.
        # Never compare one instrumented arm to an uninstrumented counterpart.
        pairs = []
        for i in range(1, 5):
            a, b = load(f"A{i}"), load(f"B{i}")
            compare(a, b)
            if any(a[k] != x[k] for k in ("source", "last_state_sha", "accepted_contacts", "pickup_events")):
                raise ValueError("Timing and trace runs differ in source, terminal state or outcomes")
            pairs.append({"pair": i, "state": a["state_sha"],
                          "log_sha256": [r["raw_log_sha256"] for r in (a, b)],
                          "original_us": a["combined"], "candidate_us": b["combined"],
                          "reduction_pct": round(100 * (1 - b["combined"]["total_us"] / a["combined"]["total_us"]), 3)})
        result[mode] = {"pairs": pairs, "source": x["source"], "ticks": x["ticks"],
                        "trace_sha256": x["trace"], "trace_state": x["state_sha"],
                        "trace_logs": [x["raw_log_sha256"], y["raw_log_sha256"]],
                        "last_state": x["last_state_sha"], "contacts": digest(x["accepted_contacts"]),
                        "pickups": digest(x["pickup_events"])}
    return result


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    print(json.dumps(report(parser.parse_args().folder), indent=2))
