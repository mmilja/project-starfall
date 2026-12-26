"""Bounded conservative recurrence diagnostic, not release qualification.

Consumes exact finite geometry envelopes emitted by the source probe. Expands
at least three circuits of each independent recurring owner, then checks the
existing concurrency ceiling and a slower-than-baseline adjacent 6px grid
corridor from both original entry edges. This deliberately does not treat an
unreconstructed held/gated/compound wave as a proof pass, and does not model
unbounded asynchronous phase combinations or volatile-death alternatives.
"""
import json
import sys
from collections import defaultdict

GRID = list(range(72, 649, 6))
ALL = (1 << len(GRID)) - 1
MARGIN = 20

def owner(row, h, actors):
    key = h["id"]
    if key.startswith("rail:"):
        return row["rails"][int(key.split(":")[1])]
    if key.startswith("curve:"):
        return row["curves"][int(key.split(":")[1])]
    if key.startswith("tether:"):
        return row["tethers"].get(key.split(":", 1)[1], "")
    return next((a for a in sorted(actors, key=len, reverse=True)
                 if key == a or key.startswith(a + ":")), "")

def analyze(row):
    if not row["finite_geometry"]:
        return {"wave": row["wave"], "status": "not_reconstructed", "reason": row["reason"]}
    actors = {a["id"]: a for a in row["actors"]}
    period = lambda a: a.get("returns", {}).get("period_ticks", 0)
    end = max((round(a["start"]*60)+period(a)*3 for a in actors.values()), default=0)
    end = max(end, max((h["span"][1] for h in row["hazards"]), default=0))
    events, unknown = [], []
    permanent_blocked=0
    for h in row["hazards"]:
        a = owner(row, h, actors)
        if a and a not in actors:
            unknown.append(h["id"])
        # Unowned world rails/curves are one-time authored fixtures.
        if not a and not h["id"].startswith(("rail:", "curve:")):
            unknown.append(h["id"])
        p = period(actors.get(a, {}))
        for cycle in range(1 if not p else 1 + end // p):
            offset = cycle*p
            # One-tick padding accounts for the authored fractional first
            # source tick versus integral repeated cycle start.
            start = max(0, h["span"][0]+offset-(1 if cycle else 0))
            stop = min(end, h["span"][1]+offset+(1 if cycle else 0))
            if start >= stop: continue
            channel = h["channel"]
            if channel == h["id"]: channel += f"/{cycle}"
            low, high = h["band"]
            mask = sum(1 << i for i, x in enumerate(GRID)
                       if low-MARGIN <= x <= high+MARGIN)
            events.append((start, stop, channel, h["independent"], h["closure"], mask))
            if p: permanent_blocked |= mask
    starts, stops = defaultdict(list), defaultdict(list)
    for i, event in enumerate(events):
        starts[event[0]].append(i); stops[event[1]].append(i)
    active = set()
    reach = [1, 1 << (len(GRID)-1)]
    peak = peak_closures = 0
    peak_tick = -1
    lost = [None, None]
    for tick in range(end):
        active.difference_update(stops[tick]); active.update(starts[tick])
        channels = set()
        closures = mask = 0
        for i in active:
            _, _, channel, independent, closure, blocked = events[i]
            if independent: channels.add(channel)
            closures += bool(closure); mask |= blocked
        if len(channels)>peak: peak, peak_tick=len(channels),tick
        peak_closures=max(peak_closures,closures)
        clear = ALL & ~mask
        for i in range(2):
            reach[i] &= clear
            if tick>=15:
                reach[i]=(reach[i] | reach[i]<<1 | reach[i]>>1)&clear
            if reach[i]==0 and lost[i] is None:lost[i]=tick
    return {"wave":row["wave"],"status":"bounded_diagnostic","ticks":end,"peak_channels":peak,
            "peak_tick":peak_tick,"peak_closures":peak_closures,"left_lost_tick":lost[0],
            "right_lost_tick":lost[1],"unknown":unknown,
            "permanent_safe_grid_cells":(ALL & ~permanent_blocked).bit_count(),
            "both_can_reach_permanent":all(bool(r & (ALL & ~permanent_blocked)) for r in reach)}

if __name__=="__main__":
    rows=[]
    for path in sys.argv[1:]:
        for line in open(path, encoding="utf-8"):
            if line.startswith("CYCLE CENSUS {"): rows.append(json.loads(line.removeprefix("CYCLE CENSUS ")))
    for row in rows:
        try: result=analyze(row)
        except (IndexError, ValueError, KeyError) as err: result={"wave": row["wave"],"status":"incomplete","reason":str(err)}
        print(json.dumps({"route":row["route"],"mode":row["mode"],**result},sort_keys=True))
