import json
import unittest
from rc7_cert_codec_encode_bucket_report import compare


class EncodeReceipt(unittest.TestCase):
    def test_exact_rows_and_negative_controls(self):
        entries = [{'route':'route','root':f'{i:032x}','sha256':'a'*64,'bytes':100+i} for i in range(48)]
        rows = [{**{k:e[k] for k in ('route','root','sha256')},'graph_bytes':e['bytes'],
                 'arms_usec':[100,30,31,101]} for e in entries]
        def log(seq):
            return '\n'.join(['ENCODE BUCKET CONTROL exact=true'] +
                ['ENCODE BUCKET ROW '+json.dumps(x) for x in seq] + ['ENCODE BUCKET DONE roots=48 failures=0'])
        actual = compare(log(rows), entries)
        self.assertEqual(actual['calls'],192)
        self.assertTrue(actual['material_both_arms'])
        for seq in (rows[:-1], rows[::-1], rows+[rows[-1]]):
            with self.assertRaises(ValueError): compare(log(seq), entries)
        for key,bad in {'root':'bad','sha256':'b'*64,'graph_bytes':0,'arms_usec':[1,1,1,False]}.items():
            mutated = [dict(row) for row in rows]; mutated[0][key] = bad
            with self.assertRaises(ValueError): compare(log(mutated), entries)
        with self.assertRaises(ValueError): compare(log(rows)+'\nERROR: unexpected', entries)
        with self.assertRaises(ValueError): compare(log(rows).replace('ENCODE BUCKET CONTROL exact=true',''), entries)


if __name__ == '__main__': unittest.main()
