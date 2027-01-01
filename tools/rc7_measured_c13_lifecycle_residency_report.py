"""Optional replay of actual streamed local headless certified residency logs."""
import argparse
import hashlib
import json
from pathlib import Path
from rc7_measured_c12_certified_phase_report import identity, git, require, sha
from run_rc7_certified_entry_gate import committed_bank_and_generator


def digest(value):
    return hashlib.sha256(json.dumps(value, ensure_ascii=False, separators=(",", ":"),
                                     sort_keys=True).encode()).hexdigest()


def compact(snapshot, baseline):
    result = {k: v for k, v in snapshot.items() if k not in ("cached_paths", "cached_textures", "static_caches")}
    result.update(cached_path_count=len(snapshot["cached_paths"]), cached_paths_sha256=digest(snapshot["cached_paths"]),
                  cached_added_paths=sorted(set(snapshot["cached_paths"]) - set(baseline["cached_paths"])),
                  cached_removed_paths=sorted(set(baseline["cached_paths"]) - set(snapshot["cached_paths"])),
                  cached_texture_count=len(snapshot["cached_textures"]),
                  cached_added_textures=[v for v in snapshot["cached_textures"] if v not in baseline["cached_textures"]],
                  static_caches=snapshot["static_caches"])
    return result


def read_log(path, mode):
    lines=path.read_text().splitlines()
    summaries=[json.loads(l.removeprefix("C13 RESIDENCY ")) for l in lines if l.startswith("C13 RESIDENCY ")]
    rounds=[json.loads(l.removeprefix("C13 ROUND ")) for l in lines if l.startswith("C13 ROUND ")]
    require(len(summaries)==1 and len(rounds)==4, "Missing exact streamed actual rows")
    s=summaries[0]
    require(s["mode"]==mode and s["completed_rounds"]==4 and not s["failures"] and s["profile_unchanged"],
            "Actual lifecycle failed")
    require(not any(l.startswith(("SCRIPT ERROR:", "ERROR:", "C12 FAIL"))
                    and "resources still in use at exit" not in l for l in lines), "Actual probe error")
    bank=committed_bank_and_generator()[0]
    route,director=("orbital_defense","normal_campaign_contract_v1") if mode=="normal" else (
                    "final_armada","expert_bullet_campaign_contract_v1")
    root=rounds[0]["source"]["root"]
    expected=bank[(route,director,root)]
    markers=[l for l in lines if l.startswith("RC7 CERTIFIED SOURCE READY ")]
    require(markers==[f"RC7 CERTIFIED SOURCE READY {route} {root}"]*4, "Wrong actual certified markers")
    baseline=s["baseline"];page=s["baseline_page"];source0=rounds[0]["source"]
    graph_ids=set();dynamic_ids=set();results=[]
    for i,r in enumerate(rounds):
        require(r["round"]==i and r["retired"] and r["returned_page"]["page"]==page["page"] and
                r["returned_page"]["control_projection"]==page["control_projection"] and
                r["returned_page"]["control_sha256"]==page["control_sha256"],
                "Different actual visible Campaign controls or old graph retained")
        source=r["source"]
        require(source["certified_active"] and source["alias_ok"] and source["root"]==root and
                source["source"]==expected["source_signature"] and source["q"]==expected["total_q"] and
                all(source[k]==source0[k] for k in ("source","q","rank","receipts")),
                "Different actual live source authority")
        graph_ids.add(source["graph_id"]);dynamic_ids.add(source["dynamic_id"])
        result={k:v for k,v in r.items() if k not in ("fitting","live","return_immediate","return_settled")}
        for key in ("fitting","live","return_immediate","return_settled"):
            result[key]=compact(r[key],baseline)
        result["raw_row_sha256"]=digest(r)
        results.append(result)
    require(len(graph_ids)==len(dynamic_ids)==4, "Live generated graph instance reused")
    return {"mode":mode,"logical_inventory":s["logical_inventory"],"profile_unchanged":True,
            "baseline":compact(baseline,baseline),"baseline_page":page,"raw_log_sha256":sha(path),"rounds":results}


def main():
    p=argparse.ArgumentParser(description=__doc__)
    for name in ("pack","normal-log","ebh-log","output"):
        p.add_argument("--"+name,type=Path,required=True)
    p.add_argument("--base-head",required=True)
    a=p.parse_args()
    proof=json.loads(a.pack.with_name("Build.json").read_text())
    original=identity(a.pack.resolve(),proof["commit"],True)
    base={"commit":a.base_head,"tree":git("rev-parse",a.base_head+"^{tree}"),"game_tree":git("rev-parse",a.base_head+":game")}
    require(base["game_tree"]==original["game_tree"], "Prior exact pack game differs from current game")
    result={"current_base":base,"original_exact_pack":original,
            "runs":[read_log(a.normal_log,"normal"),read_log(a.ebh_log,"expert_bullet_campaign")],
            "scope":"Actual matching-game headless local PCK; no native memory/startup claim. All raw rows streamed, not retained across rounds by probe.",
            "decision":"No production change; old actual scenes and generated graphs retired. Static and resident memory observations are not proof of a production leak or identified engine allocator cause."}
    a.output.write_text(json.dumps(result,indent=2)+"\n")
    print("Eight actual launches and returns, all exact normalized same-page controls, fresh graph identities and receipts; no source mutation")


if __name__=="__main__":
    main()
