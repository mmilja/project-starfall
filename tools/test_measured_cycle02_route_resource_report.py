import copy
import unittest
from measured_cycle02_route_resource_report import validate_ledger, validate_ranks, validate_budget, validate_fifo, validate_supply


def state(p=3,s=0,m=2,score=0):return dict(primary=p,shield=s,missiles=m,score=score)


def resource_fixture():
    initial=state();shield=state(s=1);spend=state(s=1,m=1);absorb=state(m=1);reload=state();upgrade=state(p=4);final=state(score=50)
    contact_a=dict(step=20,source=2,serial=1,id="bolt:1",cause="Incoming shot",fraction=.5,before=3,after=3,shield_before=1,shield_after=0,absorbed=True,fatal=False)
    contact_b=dict(step=40,source=2,serial=2,id="bolt:2",cause="Incoming shot",fraction=.5,before=4,after=3,shield_before=0,shield_after=0,absorbed=False,fatal=False)
    changes=[dict(step=t,before=b,after=a) for t,b,a in ((10,initial,shield),(18,shield,spend),(20,spend,absorb),(25,absorb,reload),(30,reload,upgrade),(40,upgrade,initial))]
    pickups=[dict(step=t,kind=k,before=b,after=a) for t,k,b,a in ((10,1,initial,shield),(25,2,absorb,reload),(30,0,reload,upgrade),(45,3,initial,final))]
    return dict(caps=dict(primary=20,shield=3,missiles=2),initial=initial,final=final,rank=3,seconds=1.,alive=True,hits=2,shields_spent=1,
                resource_changes=changes,pickup_receipts=pickups,contact_receipts=[contact_a,contact_b],
                secondary_commands=[dict(decided=0,applied=18,step=18,ammo_before=2)],fit=dict(secondary="missile_burst"))


def rank_fixture():
    initial=dict(secondary_rank=1,secondary_consumed=[],utility_rank=1,utility_accepted=[])
    secondary=dict(secondary_rank=2,secondary_consumed=["late"],utility_rank=1,utility_accepted=[])
    both=dict(secondary_rank=2,secondary_consumed=["late"],utility_rank=2,utility_accepted=["priority:early_wave"])
    rules=[dict(id="late",wave="late_wave",kind="priority",source="late_actor"),
           dict(id="clear1",wave="other1",kind="clear",source=""),
           dict(id="clear2",wave="other2",kind="clear",source=""),
           dict(id="priority2",wave="other3",kind="priority",source="other_actor")]
    return dict(initial_ranks=initial,final_ranks=both,seconds=1.,alive=True,fit=dict(utility_path="B"),
                rank_changes=[dict(step=20,state=secondary),dict(step=30,state=both)],
                proof_rules=dict(secondary=rules,utility_waves=["w1","w2"],utility_priority=dict(late_wave="late_actor",early_wave="early_actor")),
                proof_facts=[dict(step=20,wave="late_wave",kind="defeat",source="late_actor"),dict(step=30,wave="early_wave",kind="priority",source="early_actor")])


class ResourceLedgerTest(unittest.TestCase):
    def test_supply_census_separates_emission_and_observation(self):
        r=dict(seconds=1.,authored_supply_offers=[dict(kind=1,step=5,position=[20,0],proof="kill",source="enemy")],observed_supply=[dict(index=0,kind=1,first_step=5,last_step=20,birth_time=5/60,birth=[20,0],source="enemy",proof="kill",min_sampled_distance=10)])
        self.assertEqual(validate_supply(r)[0][1],1)
        bad=copy.deepcopy(r);bad["observed_supply"][0]["source"]="other"
        with self.assertRaises(ValueError):validate_supply(bad)
        r["observed_supply"][0]["min_sampled_distance"]=-1
        with self.assertRaises(ValueError):validate_supply(r)

    def test_exact_conservation(self):
        c=validate_ledger(resource_fixture())
        self.assertEqual((c["shield_gain"],c["shield_loss"],c["missiles_gain"],c["missiles_loss"],c["primary_gain"],c["primary_loss"]),(1,1,1,1,1,1))

    def test_interceptor_spend_on_physics_step(self):
        r=resource_fixture();r["fit"]["secondary"]="interceptor_pod";r["resource_changes"][1]["step"]=19
        self.assertEqual(validate_ledger(r)["missiles_loss"],1)
        r["resource_changes"][1]["step"]=18
        with self.assertRaises(ValueError):validate_ledger(r)

    def test_missing_paid_command(self):
        r=resource_fixture();r["secondary_commands"]=[]
        with self.assertRaises(ValueError):validate_ledger(r)

    def test_injected_or_wrong_pickup(self):
        r=resource_fixture();r["pickup_receipts"][0]["after"]["shield"]=2
        with self.assertRaises(ValueError):validate_ledger(r)

    def test_wrong_delay(self):
        r=resource_fixture();r["secondary_commands"][0]["decided"]=1
        with self.assertRaises(ValueError):validate_ledger(r)

    def test_duplicate_change_and_wrong_final(self):
        r=resource_fixture();r["resource_changes"].insert(1,copy.deepcopy(r["resource_changes"][0]))
        with self.assertRaises(ValueError):validate_ledger(r)
        r=resource_fixture();r["final"]["missiles"]=1
        with self.assertRaises(ValueError):validate_ledger(r)

    def test_duplicate_contact(self):
        r=resource_fixture();r["contact_receipts"][1]["id"]="bolt:1"
        with self.assertRaises(ValueError):validate_ledger(r)

    def test_distinct_secondary_and_utility_priority(self):
        self.assertEqual(validate_ranks(rank_fixture()),(1,1))
        r=rank_fixture();r["proof_facts"][0]["kind"]="priority"
        with self.assertRaises(ValueError):validate_ranks(r)
        r=rank_fixture();r["proof_facts"][1]["kind"]="defeat"
        with self.assertRaises(ValueError):validate_ranks(r)

    def test_no_utility_credit_for_late_defeat(self):
        r=rank_fixture();state=r["rank_changes"][0]["state"]
        state["utility_rank"]=2;state["utility_accepted"]=["priority:late_wave"]
        with self.assertRaises(ValueError):validate_ranks(r)

    def test_exact_fifo(self):
        t=dict(delay_ticks=18,submitted=60,applied=42,pending=18,violations=0,first_applied_tick=18,min_delay=18,max_delay=18)
        validate_fifo(t,1.)
        t["min_delay"]=17
        with self.assertRaises(ValueError):validate_fifo(t,1.)

    def test_exact_paid_prefix(self):
        r=dict(source_q=5,settled_q=5,outcome="boss_entry",alive=True,clear=False,budget_events=[
            dict(packet="p",variant="v",kind="packet",event="commit",committed_q=5,resolved_q=0),
            dict(packet="p",variant="v",kind="packet",event="settle",committed_q=5,resolved_q=5),
            dict(packet="b",variant="boss",kind="terminal",event="commit",committed_q=5,resolved_q=5)])
        self.assertEqual(validate_budget(r),1)
        r["budget_events"][1]["packet"]="wrong"
        with self.assertRaises(ValueError):validate_budget(r)

if __name__=="__main__":unittest.main()
