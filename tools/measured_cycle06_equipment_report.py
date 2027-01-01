"""Validate observed C6 route-prefix gear receipts. No balance scoring."""
import argparse
import json
import re
from pathlib import Path

COHORTS = {
    0: ("dead_colony", "Normal", 2002, 6, "pulse_cannon"),
    1: ("crimson_nebula", "Normal", 2003, 8, "plasma_spreader"),
    2: ("the_hive", "Normal", 2004, 8, "pulse_cannon"),
    3: ("final_armada", "Normal", 2006, 9, "crossline_cannon"),
    4: ("dead_colony", "Bullet Hell", 2002, 6, "pulse_cannon"),
}
RUNS = {(i, "ordinary") for i in COHORTS} | {(0, "recovery_focus")}


def require(ok, label):
    if not ok:
        raise ValueError(label)


def one(rows, label):
    require(len(rows) == 1, label)
    return rows[0]


def validate(row):
    c = row["cohort"]
    require(c in COHORTS and (c, row["policy"]) in RUNS, "cohort/policy")
    require((row["route"], row["mode"], row["root"], row["rank"], row["fit"]["primary"]) == COHORTS[c], "source cohort")
    require(row["fit"] == {
        "primary": COHORTS[c][-1], "secondary": "missile_burst",
        "utility": "standard_shield", "secondary_path": "Stock", "utility_path": "Stock",
    }, "fitted authority")
    require(row["pressure_revision"] == 20 and row["failures"] == 0 and not row["clear"], "scope/outcome")
    for field in ("source_signature", "certificate_hash"):
        require(re.fullmatch(r"[a-f0-9]{64}", row[field]), "source digest")
    require(bool(row["certified"]) and len(set(row["certified"])) == len(row["certified"]), "certified packets")
    r = row["reaction"]
    require(r["delay_ticks"] == 18 and r["first_applied_tick"] == 18 and r["min_delay"] == r["max_delay"] == 18 and r["pending"] == 18 and r["violations"] == 0 and r["applied"] + 18 == r["submitted"] and abs(row["seconds"] - r["submitted"]/60) <= .001, "300ms FIFO")
    require(row["initial"] == {"primary": row["rank"], "missiles": 2, "shield": 0, "score": 0}, "no initial recovery credit")
    require(row["final"]["primary"] == row["end_tier"] and row["final"]["missiles"] == 2, "final resource state")
    require(row["stage"] in ("boss_entry", "defeat", "censored"), "stage")
    if row["stage"] == "boss_entry":
        require(row["alive"] and row["source_q"] == row["settled_q"], "actual boss entry")
    elif row["stage"] == "censored":
        require(row["alive"] and r["submitted"] == 72000, "actual censor")
    else:
        require(not row["alive"], "actual defeat")
    actors = {a["serial"]: a for a in row["actors"]}
    require(len(actors) == len(row["actors"]), "unique actors")
    for k in row["defeats"]:
        a = actors.get(k["serial"])
        require(a is not None and (a["wave"], a["actor"]) == (k["wave"], k["actor"]) and a["step"] <= k["step"], "actual lethal actor")
    require(len({k["serial"] for k in row["defeats"]}) == len(row["defeats"]), "unique lethal actor")
    specs = {s["module"]: s for s in row["specs"]}
    require(len(specs) == len(row["specs"]), "unique gate")
    events = row["demonstration_events"]
    require(all(e["module"] in specs for e in events), "unknown demo gate")
    for module, s in specs.items():
        require(s["valid"] and s["intro_wave"] < s["carrier_wave"] and s["required"] > 0, "distinct later carrier")
        evs = [e for e in events if e["module"] == module]
        commits = [e for e in evs if e["kind"] == "committed"]
        recovered = [e for e in evs if e["kind"] == "recovered"]
        require(len(commits)+len(recovered) == len(evs) and len(recovered) <= 1, "prefix recovery events")
        for e in commits:
            a = actors.get(e["serial"])
            require(a is not None and a["actor"] == s["intro_actor"] == e["actor"] and a["wave"] == s["intro_wave"] == e["wave"] and a["module"] == module and a["step"] <= e["step"], "actual demonstration actor")
        if module == "interceptor_pod":
            require(len(commits) <= 1 and all(0 <= e["index"] < s["required"] and 0 < e["removed"] <= 4 for e in commits), "one genuine intercept witness in finite attempts")
            ready = len(commits) == 1
        else:
            require([e["index"] for e in commits] == list(range(len(commits))) and len(commits) <= s["required"], "ordered unique demo commitments")
            ready = len(commits) == s["required"]
        require(len({e["serial"] for e in commits}) <= 1, "same demonstrator")
        for e in recovered:
            require(ready and not s["terminal"] and e["actor"] == s["carrier_actor"] and e["wave"] == s["carrier_wave"] and e["demonstration_serial"] == commits[0]["serial"] != e["serial"] and all(z["step"] < e["step"] for z in commits), "later distinct recovery after complete demonstration")
            one([k for k in row["defeats"] if (k["serial"], k["step"], k["wave"], k["actor"]) == (e["serial"], e["step"], e["wave"], e["actor"])], "carrier lethal event")
            one([x for x in row["capsule_signals"] if x["id"] == module and x["step"] == e["step"]], "gated physical capsule")
    bolts = {b["serial"]: b for b in row["demonstrator_bolts"]}
    require(len(bolts) == len(row["demonstrator_bolts"]), "unique physical demo bolts")
    for b in bolts.values():
        a = actors.get(b["source_serial"])
        require(a is not None and b["source"] == a["actor"] and a["module"] and a["step"] <= b["step"] and b["valid"], "actual bolt source")
    for e in events:
        if e["kind"] != "committed":
            continue
        physical = e.get("bolts", []) + ([e["bolt"]] if "bolt" in e else [])
        for bid in physical:
            b = bolts.get(bid)
            require(b is not None and b["source_serial"] == e["serial"] and b["step"] <= e["step"], "committed physical bolt")
    signals = row["capsule_signals"]
    trace = row["capsule_trace"]
    require(len(set(x["id"] for x in signals)) == len(signals), "unique physical capsule")
    require(all(x["outcome"] in ("spawned", "collected", "missed", "fatal", "victory", "retry") for x in trace), "physical trace outcomes")
    for s in signals:
        require(s["proof"] == "kill", "kill-only gear materialization")
        one([k for k in row["defeats"] if (k["wave"],k["step"],k["position"]) == (s["wave"],s["step"],s["position"])], "exact physical kill origin")
        birth = one([x for x in trace if x["id"] == s["id"] and x["outcome"] == "spawned"], "one physical birth")
        require((birth["step"],birth["position"],birth["proof"]) == (s["step"],s["position"],s["proof"]), "physical birth identity")
        if s["id"] in specs:
            one([e for e in events if e["module"] == s["id"] and e["kind"] == "recovered" and e["step"] == s["step"]], "gated spawn after receipt")
        ending = [x for x in trace if x["id"] == s["id"] and x["outcome"] != "spawned"]
        require(len(ending) <= 1 and all(x["step"] > birth["step"] for x in ending), "finite physical lifecycle")
    require(all(x["id"] in {s["id"] for s in signals} for x in trace), "no orphan resting gear")
    collected = {x["id"]: x for x in trace if x["outcome"] == "collected"}
    require(len(collected) == len(row["collection_signals"]) == row["capsules"], "physical collection count")
    require(set(row["pending"]) == (set() if row["stage"] == "defeat" else set(collected)), "pending ownership only after collection; fatal clears")
    for s in row["collection_signals"]:
        require(s["id"] in collected and s["pending"] and collected[s["id"]]["step"] == s["step"], "actual physical collection signal")
    require({s["id"] for s in row["collection_signals"]} == set(collected), "unique physical collection")
    return {"cohort":c, "policy":row["policy"], "route":row["route"], "mode":row["mode"], "seconds":row["seconds"], "stage":row["stage"], "hits":row["hits"], "actors":len(actors), "defeats":len(row["defeats"]), "gates":len(specs), "committed":sum(e["kind"] == "committed" for e in events), "gated_recoveries":sum(e["kind"] == "recovered" for e in events), "terminal_gates":sum(bool(s["terminal"]) for s in specs.values()), "physical_bolts":len(bolts), "capsules":len(signals), "collected":sorted(collected), "missed":sorted(x["id"] for x in trace if x["outcome"] == "missed")}


def load_logs(path):
    rows = []
    for log in sorted(path.glob("*/flight.log")):
        data = log.read_text().splitlines()
        require((log.parent/"exit").read_text().strip() == "0", "process exit")
        require(not any(line.startswith(("ERROR:", "SCRIPT ERROR:", "WARNING:", "FAIL")) for line in data), "clean process log")
        row = json.loads(one([l.removeprefix("EQUIPMENT_ROW ") for l in data if l.startswith("EQUIPMENT_ROW ")], "one completed row"))
        complete = f'EQUIPMENT_COMPLETE cohort={row["cohort"]} policy={row["policy"]} rows=1 failures=0'
        require(data.count(complete) == 1, "completion receipt")
        rows.append(row)
    require(len(rows) == len(RUNS) and {(r["cohort"],r["policy"]) for r in rows} == RUNS, "complete unique cohort receipts")
    return rows


def summarize(rows):
    results = [validate(r) for r in rows]
    require(len(rows) == len(RUNS) and {(r["cohort"],r["policy"]) for r in rows} == RUNS, "complete unique cohort receipts")
    matched = [r for r in rows if r["cohort"] == 0]
    require(len(matched) == 2 and all(matched[0][f] == matched[1][f] for f in ("fit", "root", "mode", "source_signature", "certificate_hash", "specs", "certified")), "matched focus control")
    return sorted(results, key=lambda x:(x["cohort"],x["policy"]))


if __name__ == "__main__":
    p=argparse.ArgumentParser()
    p.add_argument("--logs",type=Path,required=True)
    args=p.parse_args()
    print(json.dumps(summarize(load_logs(args.logs)),indent=2,sort_keys=True))
