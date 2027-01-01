"""Optional replay of actual matched frame diagnostics; serial mismatches remain failures of full parity."""
import argparse
import hashlib
import json
from pathlib import Path

MODES=("BulletCampaign","ExpertBulletCampaign")
FIELDS=("ticks","seconds","wave","alive","terminal_mounted","peak_enemies","peak_friendly",
        "peak_hostile","peak_combined","state_sha","last_state_sha","accepted_contacts",
        "pickup_events","source","profile_unchanged")


def sha_bytes(data):
    return hashlib.sha256(data).hexdigest()


def digest(value):
    return sha_bytes(json.dumps(value,ensure_ascii=False,sort_keys=True,separators=(",",":")).encode())


def read(path):
    lines=path.read_text().splitlines()
    rows=[json.loads(l.removeprefix("C14 FRAME ")) for l in lines if l.startswith("C14 FRAME ")]
    if len(rows)!=1 or rows[0]["failures"] or not rows[0]["profile_unchanged"]:
        raise ValueError(f"Actual existing probe failed: {path}")
    if any(l.startswith(("SCRIPT ERROR:", "ERROR:", "VFX FAIL")) and "resources still in use at exit" not in l for l in lines):
        raise ValueError(f"Actual runtime probe error: {path}")
    r=rows[0];r["raw_log_sha256"]=sha_bytes(path.read_bytes())
    return r


def differences(a,b):
    return [k for k in FIELDS if a[k]!=b[k]]


def compact(r):
    s={k:v for k,v in r.items() if k not in ("sample_digests","raw_prefix_samples","slow_over_4ms")}
    s["sample_digest_vector_sha256"]=digest(r.get("sample_digests",[]))
    s["slow_over_4ms_count"]=len(r["slow_over_4ms"])
    s["slow_over_4ms_vector_sha256"]=digest(r["slow_over_4ms"])
    s["slow_over_4ms_largest"]=sorted(r["slow_over_4ms"],key=lambda v:v[1],reverse=True)[:5]
    return s


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument("--logs",type=Path,required=True);p.add_argument("--output",type=Path,required=True)
    a=p.parse_args();d=a.logs
    result={"scope":"Actual local headless original and local-only observer PCKs; no native, CPU-only, GPU, speedup or full EBH parity claim.",
            "runs":{}}
    for mode in MODES:
        arms={name:read(d/f"{name}-{mode}.log") for name in ("base","observer","light")}
        matches={name:differences(arms["base"],row) for name,row in arms.items() if name!="base"}
        if any(set(diff)-{"state_sha"} for diff in matches.values()):
            raise ValueError("Unexpected actual source/outcome divergence")
        if mode=="BulletCampaign" and any(matches.values()):raise ValueError("Unexpected BH trajectory difference")
        if not arms["observer"]["phases"]["balanced"] or not arms["light"]["phases"]["balanced"]:
            raise ValueError("Unbalanced actual phase observer")
        if "primary_contact" not in arms["observer"]["phases"]["rows"] or "primary_contact" in arms["light"]["phases"]["rows"]:
            raise ValueError("Wrong matched heavy vs light contact wrapper")
        result["runs"][mode]={"exact_differing_fields":matches,"arms":{k:compact(v) for k,v in arms.items()}}
    trace_a,trace_b=(read(d/f"trace-{name}.log") for name in ("base","observer"))
    trace_diff=[{"sample":i,"fields":[k for k in l if l[k]!=r[k]]}
                for i,(l,r) in enumerate(zip(trace_a["sample_digests"],trace_b["sample_digests"])) if l!=r]
    result["ebh_repeat_trace"]={"base":compact(trace_a),"observer":compact(trace_b),"differing_fields":differences(trace_a,trace_b),
                                "actual_component_differences":trace_diff,
                                "original_repeat_differing_fields":differences(read(d/"base-ExpertBulletCampaign.log"),trace_a)}
    raw={name:read(d/f"{name}.log") for name in ("raw-base-a","raw-base-b","raw-observer")}
    base=raw["raw-base-a"]["raw_prefix_samples"];obs=raw["raw-observer"]["raw_prefix_samples"]
    details=[]
    for i,(l,r) in enumerate(zip(base,obs)):
        if l==r:continue
        row={"sample":i,"fields":[k for k in l if l[k]!=r[k]]}
        for key in ("actors","actor_pose_damage"):
            if l[key]!=r[key]:
                row[key+"_authored_id_projection_equal_ignoring_serial"]=sorted([v[1:] for v in l[key]],key=lambda v:v[0])==sorted([v[1:] for v in r[key]],key=lambda v:v[0])
        if i==1:row.update(actual_left_actors=l["actors"],actual_right_actors=r["actors"])
        if l["hostile"]!=r["hostile"]:row.update(actual_left_hostile=l["hostile"],actual_right_hostile=r["hostile"])
        details.append(row)
    result["ebh_raw_prefix"]={"arms":{k:compact(v) for k,v in raw.items()},"original_raw_prefix_equal":base==raw["raw-base-b"]["raw_prefix_samples"],
                              "observed_differences":details,"full_serial_parity":base==obs,
                              "warning":"Authored-ID projection comparison is explanatory only; serial identity is authoritative, never normalized for parity."}
    a.output.write_text(json.dumps(result,indent=2)+"\n")
    print("Actual BH full parity; EBH intermediate serial provenance difference explicitly retained. Primary parent timing identified; no production optimization.")


if __name__=="__main__":main()
