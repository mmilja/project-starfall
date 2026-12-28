"""Synthetic receipt validation tests; never report these as game evidence."""
import copy
import json
import pathlib
import tempfile
import unittest

from rc7_parallel_campaign_receipts import (
    CASE_CHECKS, MODES, CONTRACT_CHECKS, TRANSITION_CHECKS, NORMAL_TRANSITION_CHECKS, HISTORICAL_SOURCE, HISTORICAL_FIXTURE_SHA, HISTORICAL_LOG_SHA, ROUTES, aggregate, load_expected,
)

SOURCE, TREE, ARCHIVE = "a"*40, "b"*40, "c"*64

class ReceiptTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = pathlib.Path(self.temp.name)
        self.expected = {}
        self.rows = []
        identity = dict(schema_version=1, source=SOURCE, game_tree=TREE,
                        archive_sha256=ARCHIVE, failures=0)
        bank = []
        for mode, domain in MODES.items():
            for i, route in enumerate(ROUTES):
                dense = mode in ("bullet", "expert_bullet")
                root = "%032x" % (2 * len(self.rows) + 1)
                signature = "%064x" % (len(self.rows) + 1)
                spec = dict(root=root, signature=signature, total_q=200 if dense else 100,
                            entry_tier=i+1 if mode in ("normal", "bullet") else i+8)
                for root_number in (int(root,16), int(root,16)+1):
                    bank.append(dict(route=route,director=domain, root="%032x"%root_number,
                                     source_signature=signature,total_q=spec["total_q"]))
                self.expected[route, mode] = spec
                self.rows.append(dict(identity, **spec, route=route, mode=mode,
                                 evidence_kind="actual_exported_minimum_entry_sector",
                                 clear=True, unfinished=False, settled_q=spec["total_q"],
                                 checks=dict.fromkeys(CASE_CHECKS, True), seconds=150,
                                 quiet=2, wall_seconds=20, source_bolts=1,
                                 cyclic_repeats=1, source_kinds=[0,1,2,3,4,5]))
        ref = dict(identity, evidence_kind="actual_progression_contract_with_historical_fixture",
                   historical_source=HISTORICAL_SOURCE, historical_fixture_sha256=HISTORICAL_FIXTURE_SHA,
                   actual_log_sha256="f"*64, historical_log_sha256=HISTORICAL_LOG_SHA, test_source=SOURCE, wall_seconds=20)
        self.progress = [dict(ref, mode="contracts", checks=dict.fromkeys(CONTRACT_CHECKS,True),
                              historical_rank_links=dict.fromkeys(MODES,5))]
        for mode in MODES:
            self.progress.append(dict(ref, mode=mode, actual_current_transitions=1,
                                      checks=dict.fromkeys(NORMAL_TRANSITION_CHECKS if mode=="normal" else TRANSITION_CHECKS,True)))
        bank_path = self.root/"bank.gd"
        rank_path = self.root/"ranks.gd"
        bank_path.write_text('const DATA := """'+json.dumps(bank)+'"""')
        rank_path.write_text("const NORMAL_BASE:=[1,2,3,4,5,6]\nconst EXPERT_BASE:=[8,9,10,11,12,13]")
        self.assertEqual(self.expected,load_expected(bank_path,rank_path))

    def run_aggregate(self, rows=None, progress=None):
        rows = self.rows if rows is None else rows
        paths = []
        for i,row in enumerate(rows):
            path = self.root/f"{i:02}.json"
            path.write_text(json.dumps(row))
            paths.append(path)
        progress_paths = []
        for i,row in enumerate(self.progress if progress is None else progress):
            path = self.root/f"progress-{i}.json"
            path.write_text(json.dumps(row))
            progress_paths.append(path)
        return aggregate(paths,progress_paths,self.expected,SOURCE,TREE,ARCHIVE)

    def test_complete(self):
        result = self.run_aggregate()
        self.assertEqual((24,4,20,0),(result["full_sector_cases"],result["actual_current_progression_transitions"],result["historical_rank_links_validated"],result["failures"]))
        self.assertTrue(result["parallel_candidate_checks_passed"])
        self.assertFalse(result["qualification"])

    def test_missing_and_duplicate(self):
        for rows in (self.rows[:-1],self.rows+[self.rows[0]]):
            with self.assertRaises(ValueError): self.run_aggregate(rows)

    def test_bad_case_fields(self):
        changes = dict(source="d"*40, game_tree="d"*40,archive_sha256="d"*64,
                       failures=1,root="0"*32,signature="0"*64,entry_tier=999,
                       clear=False,unfinished=True,settled_q=0,seconds=119,
                       quiet=6.01,wall_seconds=float("nan"),source_bolts=0)
        for key,value in changes.items():
            with self.subTest(key=key):
                rows=copy.deepcopy(self.rows)
                rows[0][key]=value
                with self.assertRaises(ValueError): self.run_aggregate(rows)

    def test_missing_check(self):
        rows=copy.deepcopy(self.rows)
        rows[0]["checks"].pop("fixed_terminal_parts")
        with self.assertRaises(ValueError): self.run_aggregate(rows)

    def test_mode_pacing_and_density(self):
        rows=copy.deepcopy(self.rows)
        rows[12]["seconds"]=190
        with self.assertRaises(ValueError): self.run_aggregate(rows)
        rows=copy.deepcopy(self.rows)
        row=rows[12]
        row["total_q"]=row["settled_q"]=100
        self.expected[row["route"],row["mode"]]["total_q"]=100
        with self.assertRaises(ValueError): self.run_aggregate(rows)
        self.expected[row["route"],row["mode"]]["total_q"]=200
        rows=copy.deepcopy(self.rows)
        for row in rows: row["cyclic_repeats"]=0
        with self.assertRaises(ValueError): self.run_aggregate(rows)

    def test_progression_incomplete(self):
        for index,key,value in ((0,"evidence_kind","actual_sector"),
                                (0,"historical_rank_links",{"normal":5}),
                                (0,"checks",{}),(0,"failures",1),
                                (1,"actual_current_transitions",5),
                                (1,"historical_fixture_sha256","d"*64),
                                (1,"archive_sha256","d"*64),
                                (1,"historical_log_sha256","d"*64),
                                (1,"test_source","d"*40),
                                (1,"historical_rank_links",dict.fromkeys(MODES,5)),
                                (0,"actual_current_transitions",20)):
            with self.subTest(key=key):
                p=copy.deepcopy(self.progress);p[index][key]=value
                with self.assertRaises(ValueError): self.run_aggregate(progress=p)
        for p in (self.progress[:-1], self.progress+[self.progress[0]]):
            with self.assertRaises(ValueError): self.run_aggregate(progress=p)

class ProgressionLogTests(unittest.TestCase):
    def setUp(self):
        self.row = dict(schema_version=1, mode="normal", failures=0,
                        evidence_kind="actual_progression_contract_with_historical_fixture",
                        checks=dict.fromkeys(NORMAL_TRANSITION_CHECKS, True),
                        actual_current_transitions=1, wall_seconds=10)
        self.history = ("RC7 L42 actual four mode strategy clears=24 max_delta=0.1 worst_quiet=5.0 failures=0\n"
                        "S09d2 actual four-mode rank carry stages=24 links=20 failures=0\n")

    def parse(self, row=None, log_suffix="", history=None, exit_code=0):
        from rc7_parallel_progression_receipt import extract, MARKER
        return extract(MARKER+json.dumps(self.row if row is None else row)+"\n"+log_suffix,
                       self.history if history is None else history,
                       HISTORICAL_SOURCE,"e"*64,dict(commit=SOURCE,game_tree=TREE),
                       ARCHIVE,"normal",exit_code,SOURCE)

    def test_binds_actual_identity(self):
        row=self.parse()
        self.assertEqual((SOURCE,TREE,ARCHIVE,HISTORICAL_SOURCE,"e"*64),
                         (row["source"],row["game_tree"],row["archive_sha256"],
                          row["historical_source"],row["historical_fixture_sha256"]))

    def test_rejects_bad_logs_and_fake_identity(self):
        for kwargs in ({"exit_code":1},{"log_suffix":"SCRIPT ERROR: bad"},
                       {"history":"only a clear"},
                       {"history":self.history+"ERROR: bad"},
                       {"log_suffix":"RC7 PROGRESSION RECEIPT "+json.dumps(self.row)},
                       {"row":dict(self.row,source=SOURCE)},
                       {"row":dict(self.row,actual_current_transitions=20)}):
            with self.subTest(kwargs=kwargs):
                with self.assertRaises(ValueError): self.parse(**kwargs)


if __name__ == "__main__":
    unittest.main()
