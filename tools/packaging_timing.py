"""Opt-in monotonic phase receipts; never part of a playable package or proof."""
import json
import os
import time


class PackagingTiming:
    def __init__(self, kind, identity, *, clock=time.perf_counter_ns, enabled=None):
        self.enabled = os.getenv("STARFALL_PACKAGE_TIMINGS") == "1" if enabled is None else enabled
        self.kind, self.identity, self.clock = kind, dict(identity), clock
        self.last = self.clock() if self.enabled else None
        self.phases = []

    def mark(self, label):
        if self.enabled:
            now = self.clock()
            self.phases.append({"phase": label, "elapsed_ns": now - self.last})
            self.last = now

    def emit(self, output, proof=None):
        if not self.enabled:
            return
        self.mark("final_bookkeeping")
        proof = proof or {}
        row = {"schema": 1, "kind": self.kind, **self.identity,
               "cpu_count": os.cpu_count(), "phases": self.phases,
               "total_elapsed_ns": sum(x["elapsed_ns"] for x in self.phases)}
        for key in ("pack_sha256", "exe_sha256"):
            if key in proof:
                row[key] = proof[key]
        payload = json.dumps(row, indent=2) + "\n"
        try:
            tmp = output / "packaging-timing.json.tmp"
            tmp.write_text(payload, encoding="utf-8")
            tmp.replace(output / "packaging-timing.json")
        except OSError:
            print("PACKAGING TIMING unavailable (sidecar write failed)", flush=True)
            return
        print("PACKAGING TIMING " + json.dumps(row, separators=(",", ":")), flush=True)
