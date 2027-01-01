import json
from pathlib import Path
import unittest
from benchmark_rc7_cert_topology_buckets import candidate_source,isolate_topology,reference_source,source_variants,validate_log

ROOT=Path(__file__).resolve().parents[1]


class CertTopologyBuckets(unittest.TestCase):
    def test_exact_lookup_candidate_and_reference(self):
        source,candidate=source_variants((ROOT/'tools/rc7_certified_sources_generate.gd').read_text())
        self.assertEqual(reference_source(candidate),source)
        self.assertEqual(source_variants(candidate),(source,candidate))
        self.assertIn('is_same(row[0],v)',candidate)
        self.assertIn('Vector2i(typeof(v),v.size())',candidate)
        self.assertNotEqual(isolate_topology(source),isolate_topology(candidate))
        self.assertEqual(source[source.index('func checked('):],candidate[candidate.index('func checked('):])
        for mutate in ('containers:Array', 'containers.append([v,path])', 'container_count":containers.size()'):
            with self.assertRaises(ValueError):candidate_source(source.replace(mutate,'bad-anchor'))

    def test_complete_comparison_and_mutations(self):
        entries=[{'route':'route','root':f'{i:032x}','mode':'test','topology_signature':'a'*64,
                  'alias_witnesses':12,'external_witnesses':3} for i in range(48)]
        rows=[{**{k:e[k] for k in ('route','root','mode','topology_signature')},'aliases':12,'external':3,
               'containers':5,'arms_usec':[100,50,51,101]} for e in entries]
        def log(r):return '\n'.join(['TOPOLOGY BUCKET CONTROL containers=3 exact=true']+
            ['TOPOLOGY BUCKET ROW '+json.dumps(x) for x in r]+['TOPOLOGY BUCKET DONE roots=48 failures=0'])
        r=validate_log(log(rows),entries);self.assertEqual(r['compared_topology_calls'],192)
        self.assertTrue(r['material_both_arms'])
        with self.assertRaises(ValueError):validate_log(log(rows[:-1]),entries)
        with self.assertRaises(ValueError):validate_log(log(rows[::-1]),entries)
        for key,bad in {'root':'bad','topology_signature':'b'*64,'aliases':11,'external':4,'containers':0,'arms_usec':[100,50,0,100]}.items():
            changed=[dict(row) for row in rows];changed[0][key]=bad
            with self.assertRaises(ValueError):validate_log(log(changed),entries)
        with self.assertRaises(ValueError):validate_log(log(rows)+'\nERROR: bad',entries)


if __name__=='__main__':unittest.main()
