import copy
import unittest
from post_c25_matched_latency_report import validate_triplet, validate_derived_modes


def fixture():
    out = []
    for ms in (0,150,300):
        delay = ms * 60 // 1000
        row = dict(cohort=0, root_index=0, root=240001, route="orbital_defense", packet="r18_dive_screen", mode="Normal",
                   reaction_ms=ms, entry_rank=3, fit_primary="flare_cannon", fit_secondary="missile_burst", fit_utility="standard_shield",
                   fit=dict(primary="flare_cannon", secondary="missile_burst", utility="standard_shield", secondary_path="Stock", utility_path="Stock"),
                   source_signature="a"*64, base_signature="b"*64, variant="sample", debit_q=100, enemy_seed=123,
                   pressure_revision=20, actual_source_slots=[dict(slot="s",model="rook")], actual_source_tuning=[dict(slot="s", health=4, interval_scale=1, attack_interval=0, rate=1)],
                   hazard_census=dict(groups=1), certificate=dict(ok=True,source_signature="a"*64,wave="r18_dive_screen"),
                   effective_policy="threat", policy_fallback=False, error="", observation_hold_ticks=0,
                   observation_limit_seconds=180, seconds=1, primary_fire_seconds=(60-delay)/60,
                   clear=True, alive=True, unfinished=False, unshielded_contacts=0, shields_spent=0, bolt_commits=10,peak_bolts=1,
                   hazard_observation=dict(accepted_contacts=[]), crowd=dict(total=dict(ticks=60)),
                   stagnation=dict(ticks=60,live_ticks=40,max_without_progress_ticks=25,last_progress_tick=60))
        if delay:
            row["reaction"] = dict(delay_ticks=delay,submitted=60,applied=60-delay,pending=delay,violations=0,
                                    first_applied_tick=delay,min_delay=delay,max_delay=delay)
        out.append(row)
    return out


class MatchedLatencyReportTest(unittest.TestCase):
    def test_exact_triplet(self):
        self.assertEqual(len(validate_triplet(fixture(),0,0,0)),3)

    def test_missing_or_duplicate_delay(self):
        for rows in (fixture()[:2], [fixture()[0],fixture()[1],fixture()[1]]):
            with self.assertRaises(ValueError):
                validate_triplet(rows,0,0,0)

    def test_negative_mutations(self):
        def set_value(row,k,v): row[k] = v
        changes = [
            (2,"root",250001),(2,"entry_rank",4),(1,"source_signature","d"*64),
            (1,"fit",dict(primary="pulse_cannon")),(1,"policy_fallback",True),
            (1,"primary_fire_seconds",1),(2,"reaction",dict(fixture()[2]["reaction"],min_delay=17)),
            (2,"unshielded_contacts",1),(2,"stagnation",dict(fixture()[2]["stagnation"],live_ticks=61)),
            (2,"crowd",dict(total=dict(ticks=59))),
            (2,"clear",False),
        ]
        for i,k,v in changes:
            with self.subTest(field=k):
                rows = fixture()
                set_value(rows[i],k,v)
                with self.assertRaises(ValueError):
                    validate_triplet(rows,0,0,0)

    def test_incomplete_censor_rejected(self):
        rows = fixture()
        rows[2].update(clear=False, unfinished=True)
        with self.assertRaises(ValueError):
            validate_triplet(rows,0,0,0)

    def test_derived_mode_parent(self):
        base,stress=fixture(),fixture()
        validate_derived_modes({(0,0,1):base,(0,0,2):stress})
        for k,v in (("base_signature","c"*64),("enemy_seed",124),("actual_source_slots",[]),("debit_q",99)):
            with self.subTest(field=k):
                bad=copy.deepcopy(stress);bad[0][k]=v
                with self.assertRaises(ValueError):
                    validate_derived_modes({(0,0,1):base,(0,0,2):bad})


if __name__ == "__main__":
    unittest.main()
