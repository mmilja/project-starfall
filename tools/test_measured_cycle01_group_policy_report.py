import copy
import unittest
from measured_cycle01_group_policy_report import validate_linked, validate_hold_timing


def fixture():
    groups=[dict(coordinator="lead",escorts=["escort"],lead=.25,rate=1,interval_scale=1)]
    cue=dict(id="escort",serial=2,coordinator="lead",coordinator_serial=1,time=1.,key="escort/2/1000000")
    cease=dict(id="escort",serial=2,coordinator="lead",coordinator_serial=1,time=1.5,key="escort/2/1500000")
    fire=dict(id="escort",serial=2,coordinator="lead",coordinator_serial=1,time=1.25,lead=.25,anchor=[10.,20.],cue_key=cue["key"],key="escort/2/1250000")
    bolt=dict(id="escort",serial=2,time=1.25,anchor=[10.,20.],bolt_serial=7,key=fire["key"])
    return dict(actual_source_slots=[dict(slot="lead",model="coordinator"),dict(slot="escort",model="escort")],
                groups=groups,hazard_census=dict(groups=1),linked_cues=[cue,cease],linked_fires=[fire],linked_bolts=[bolt],
                linked_errors=[],bolt_commits=1,seconds=2.,group_departures=[dict(id="lead",kind="defeated",time=1.6)])


class LinkedPolicyReceiptTest(unittest.TestCase):
    def test_exact_held_fifo(self):
        r=dict(seconds=5,primary_fire_seconds=1.7,reaction=dict(delay_ticks=18,submitted=300,applied=282,pending=18,violations=0,first_applied_tick=18,min_delay=18,max_delay=18))
        validate_hold_timing(r,180)
        r["primary_fire_seconds"]=4.7
        with self.assertRaises(ValueError):validate_hold_timing(r,180)

    def test_exact_linked_and_unmatched_departure(self):
        self.assertEqual(validate_linked(fixture()),dict(cues=2,fires=1,unmatched=1,departure_before_due=1))

    def test_unmatched_without_departure_is_not_a_defect(self):
        r=fixture();r["group_departures"]=[]
        self.assertEqual(validate_linked(r)["departure_before_due"],0)

    def test_missing_duplicate_bolt(self):
        for value in ([],[fixture()["linked_bolts"][0]]*2):
            r=fixture();r["linked_bolts"]=value
            with self.assertRaises(ValueError):validate_linked(r)

    def test_mutated_fire_or_source(self):
        cases=( ("linked_fires","serial",3),("linked_fires","coordinator_serial",5),("linked_fires","lead",.1),
                ("linked_fires","cue_key","missing"),("linked_fires","time",1.4),("linked_bolts","anchor",[10.,21.]),
                ("linked_bolts","id","lead"),("linked_bolts","bolt_serial",-1),("linked_cues","coordinator","other"))
        for array,key,value in cases:
            with self.subTest(array=array,key=key):
                r=fixture();r[array][0][key]=value
                with self.assertRaises(ValueError):validate_linked(r)

    def test_reused_cue(self):
        r=fixture();f=copy.deepcopy(r["linked_fires"][0]);f["key"]="duplicate-commit"
        b=copy.deepcopy(r["linked_bolts"][0]);b.update(key=f["key"],bolt_serial=8)
        r["linked_fires"].append(f);r["linked_bolts"].append(b);r["bolt_commits"]=2
        with self.assertRaises(ValueError):validate_linked(r)

    def test_invalid_group_ownership(self):
        r=fixture();r["groups"][0]["escorts"].append("escort")
        with self.assertRaises(ValueError):validate_linked(r)

    def test_impossible_departure_and_total(self):
        r=fixture();r["group_departures"][0]["time"]=3
        with self.assertRaises(ValueError):validate_linked(r)
        r=fixture();r["bolt_commits"]=0
        with self.assertRaises(ValueError):validate_linked(r)

if __name__=="__main__":unittest.main()
