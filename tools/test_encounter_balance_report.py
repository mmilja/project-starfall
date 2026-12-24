"""Synthetic contract tests only: no game data is produced or asserted."""
import contextlib
import copy
import io
import json
import tempfile
import unittest
from pathlib import Path
import encounter_balance_report as rep

GEAR_A={"primary":"pulse_cannon","secondary":"missile_burst","utility":"standard_rig",
        "secondary_path":"A","utility_path":"A"}
GEAR_B={"primary":"plasma_spreader","secondary":"missile_burst","utility":"standard_rig",
        "secondary_path":"B","utility_path":"B"}

def synthetic_plan():
    return {
        "expected_models":["scout","rook","reserve_model"],
        "expected_families":["intercept","escort"],
        "full_sector_only_models":["reserve_model"],
        "projectile_models":["scout"],
        "situations":[
            {"route":"orbital_defense","mode":"Normal","packet":"synthetic_packet","seed":seed,
             "family":["intercept"],"target_models":["scout"],
             "model_composition":{"scout":1},"ranks":{"low":1,"expected":3,"high":6},
             "fits":{"A":GEAR_A,"B":GEAR_B},"policies":list(rep.POLICIES),
             "variant":"synthetic","source_signature":"same-manifest","packet_signature":"same-packet","debit_q":4}
            for seed in (1,2)
        ]+[
            {"route":"the_hive","mode":"Expert","packet":"synthetic_packet_2","seed":1,
             "family":"escort","target_models":["rook"],"ranks":{"expected":11},
             "fits":{"A":GEAR_A},"policies":["commander","center"],
             "variant":"synthetic","source_signature":"other-manifest","packet_signature":"other-packet","debit_q":5}
        ]
    }

def make_rows(plan_rows):
    out=[]
    for p in plan_rows.values():
        r=copy.deepcopy(p)
        clear = r["policy"]!="center"
        r.update({
            "clear":clear,"alive":clear,"seconds":6.0 if r["fit"]=="A" else 8.0,
            "visible":1,"kills":1 if clear else 0,"exits":0,"first_damage_kill_median":.3 if clear else None,
            "bolt_commits":2,"peak_bolts":2,"bolt_occupancy_seconds":2.5,
            "unshielded_contacts":0 if clear else 1,"shields_spent":0,
            "pickup_offered":1,"pickup_collected":int(clear),"end_tier":r["rank"],
            "enemy_attack_counts":{},"model_seen_counts":{r["target_models"][0]:1},
            "warning_count":1,"observed_safe_rail_ticks":3,"rail_contact_ticks":0,
            "error":"","policy_fallback":r["policy"]=="escort","effective_policy":"threat" if r["policy"]=="escort" else r["policy"],
            "capsules_collected":0,"secondary_spent":1,
            "primary_fire_seconds":2.5,"primary_volley_events":3,"primary_projectile_damage_events":5,
            "accepted_enemy_hit_events":6,"beam_lock_seconds":0.0,"source_kind_counts":{"0":2},
            "observation_hold_ticks":30,"model_attack_opportunity_counts":{r["target_models"][0]:1},
        })
        out.append(r)
    return out

class ReportContract(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory()
        self.path=Path(self.tmp.name)
        self.plan=self.path/"plan.json"
        self.plan.write_text(json.dumps(synthetic_plan()))
        self.expanded,self.meta=rep.expand_plan(str(self.plan))
        self.rows=make_rows(self.expanded)
        self.base=self.path/"base.jsonl"
        self.post=self.path/"post.jsonl"
        self.md=self.path/"report.md"
        self.js=self.path/"summary.json"
        self.write_rows(self.base,self.rows)
    def tearDown(self):
        self.tmp.cleanup()
    def write_rows(self,path,rows,prefix=""):
        path.write_text("\n".join(prefix+json.dumps(r) for r in rows)+"\n")
    def cli(self,extra=(),with_plan=True):
        args=["--baseline",str(self.base),"--markdown",str(self.md),"--json",str(self.js)]
        if with_plan:args+=["--plan",str(self.plan)]
        with contextlib.redirect_stderr(io.StringIO()) as err, contextlib.redirect_stdout(io.StringIO()):
            rc=rep.main(args+list(extra))
        return rc,err.getvalue()
    def test_exact_variable_plan_and_losses_are_outcomes(self):
        rc,err=self.cli(["--attack-key-space","model"])
        self.assertEqual(rc,0,err)
        data=json.loads(self.js.read_text())
        self.assertEqual(data["baseline_guard"]["planned"],50)
        self.assertEqual(data["baseline"]["overall"]["loss"],13)
        self.assertAlmostEqual(data["baseline"]["overall"]["median_damage_events_per_volley"],5/3)
        self.assertTrue(data["baseline_guard"]["complete"])
        self.assertEqual(data["baseline"]["coverage"]["full_sector_only_models_declared"],["reserve_model"])
        self.assertEqual(data["baseline"]["coverage"]["expected_models_not_observed"],["reserve_model"])
        self.assertEqual(len(data["baseline"]["coverage"]["duplicate_situations"]),1)
        self.assertEqual(len(data["baseline"]["coverage"]["potential_structural_duplicate_clusters"]),1)
        flags=[f for f in data["baseline"]["review_flags"] if f["kind"]=="attack_demonstration_review"]
        self.assertEqual([f["model"] for f in flags],["scout"])
        self.assertIn("Complete independently planned matrix", self.md.read_text())
    def test_post_changes_disclosed_and_control_guard(self):
        rows=copy.deepcopy(self.rows)
        for r in rows:
            if r["route"]=="orbital_defense" and r["seed"]==2:
                r["packet_signature"]="new-packet"
                r["debit_q"]=6
                r["seconds"]+=1
        self.write_rows(self.post,rows)
        rc,err=self.cli(["--post",str(self.post),"--attack-key-space","model"])
        self.assertEqual(rc,0,err)
        data=json.loads(self.js.read_text())
        self.assertEqual(data["matched"]["matched_valid"],50)
        self.assertEqual(data["matched"]["source_changed_situations"],1)
        self.assertEqual(data["matched"]["changed_source_pairs"]["n"],24)
        self.assertEqual(data["matched"]["unchanged_source_pairs"]["n"],26)
        rows[0]["primary"]="untracked"
        self.write_rows(self.post,rows)
        self.assertEqual(self.cli(["--post",str(self.post)])[0],2)
    def test_explicit_baseline_pins(self):
        plan = synthetic_plan()
        for sit in plan["situations"]:
            for f in rep.SOURCE_PIN_FIELDS:
                sit["baseline_" + f] = sit.pop(f)
        self.plan.write_text(json.dumps(plan))
        expanded, _ = rep.expand_plan(str(self.plan))
        self.assertEqual(expanded, self.expanded)
        self.assertEqual(self.cli()[0], 0)
        # Entire situations may drift consistently, but must not pass baseline pins.
        for field, value in (("variant", "other-variant"), ("source_signature", "new-source"),
                             ("packet_signature", "new-packet"), ("debit_q", 8)):
            rows = copy.deepcopy(self.rows)
            for r in rows:
                if r["route"] == "orbital_defense" and r["seed"] == 2:
                    r[field] = value
            self.write_rows(self.base, rows)
            rc, err = self.cli()
            self.assertEqual(rc, 2)
            self.assertIn("baseline source pin differs", err)
            self.assertIn(field, err)
            self.write_rows(self.base, self.rows)
            self.write_rows(self.post, rows)
            self.assertEqual(self.cli(["--post", str(self.post)])[0], 0)
        plan["situations"][0]["variant"] = "conflicting"
        self.plan.write_text(json.dumps(plan))
        self.assertEqual(self.cli()[0], 2)

    def test_source_seed_specific_ranks_rejected(self):
        plan = synthetic_plan()
        plan["situations"][1]["ranks"] = {"low": 2, "expected": 4, "high": 7}
        self.plan.write_text(json.dumps(plan))
        with self.assertRaisesRegex(rep.EvidenceError, "rank changed within band"):
            rep.expand_plan(str(self.plan))

    def test_missing_and_duplicate(self):
        self.write_rows(self.base,self.rows[:-1])
        self.assertEqual(self.cli()[0],2)
        self.assertEqual(self.cli(["--partial"])[0],0)
        data=json.loads(self.js.read_text())
        self.assertTrue(data["partial"])
        self.assertEqual(data["baseline_guard"]["missing"],1)
        self.assertIn("EXPLORATORY/PARTIAL",self.md.read_text())
        self.write_rows(self.base,self.rows+[self.rows[0]])
        self.assertEqual(self.cli(["--partial"])[0],2)
    def test_no_plan_no_full_claim(self):
        self.assertEqual(self.cli(with_plan=False)[0],2)
        self.assertEqual(self.cli(["--partial"],with_plan=False)[0],0)
    def test_source_inconsistent_and_error_rows(self):
        rows=copy.deepcopy(self.rows)
        rows[0]["source_signature"]="drift"
        self.write_rows(self.base,rows)
        self.assertEqual(self.cli()[0],2)
        rows=copy.deepcopy(self.rows);rows[0]["error"]="synthetic admission failure"
        self.write_rows(self.base,rows)
        self.assertEqual(self.cli()[0],2)
        self.assertEqual(self.cli(["--partial"])[0],0)
        d=json.loads(self.js.read_text())
        self.assertEqual(d["baseline_guard"]["valid"],49)
    def test_mixed_log_prefix_and_unknown_attack_namespace(self):
        self.write_rows(self.base,self.rows,"LAB result ")
        with self.base.open("a") as out:out.write("unrelated log line\n")
        rc,err=self.cli(["--row-prefix","LAB result "])
        self.assertEqual(rc,0,err)
        data=json.loads(self.js.read_text())
        self.assertFalse(any(f["kind"]=="attack_demonstration_review" for f in data["baseline"]["review_flags"]))
    def test_no_model_attack_verdict_without_preserved_opportunity(self):
        rows=copy.deepcopy(self.rows)
        for r in rows:
            r.pop("model_attack_opportunity_counts",None)
            r.pop("observation_hold_ticks",None)
        self.write_rows(self.base,rows)
        rc,err=self.cli(["--attack-key-space","model"])
        self.assertEqual(rc,0,err)
        data=json.loads(self.js.read_text())
        self.assertFalse(any(f["kind"]=="attack_demonstration_review" for f in data["baseline"]["review_flags"]))
        self.assertEqual([f["model"] for f in data["baseline"]["coverage"]["projectile_commit_evidence_gaps"]],["scout"])
    def test_cases_shape_and_declared_source_baseline_pin(self):
        explicit={"cases":list(self.expanded.values())}
        self.plan.write_text(json.dumps(explicit))
        self.assertEqual(self.cli()[0],0)
        rows=copy.deepcopy(self.rows)
        for r in rows:
            if r["route"]=="orbital_defense" and r["seed"]==1:r["packet_signature"]="drift"
        self.write_rows(self.base,rows)
        self.assertEqual(self.cli()[0],2)

if __name__=="__main__":
    unittest.main()
