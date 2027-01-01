"""Local optional exact PCK preflight comparison. No executable/native claim or playable output."""
import argparse
import copy
import hashlib
import json
from pathlib import Path
import struct
import subprocess
import time
import textwrap
import types

from hardening_pck_inventory import pack_directory, require, sha
from rc7_certified_sources_package import INDEX_DIR, MODES, strict_json
from run_rc7_certified_entry_gate import _damaged_pack, committed_bank_and_generator, verified_certificate_inventory, ROUTE

ROOT = Path(__file__).resolve().parents[1]
PATH = 'tools/run_rc7_certified_entry_gate.py'


def reference(head):
    source = subprocess.check_output(['git', 'show', head+':'+PATH],cwd=ROOT,text=True)
    code = textwrap.dedent(source[source.index('    cert = proof["certified_sources"]'):source.index('    bank, _, _ = load_seed_bank(')])
    require('pack_directory(data)' in code and 'Missing exact native certification' in code, 'Wrong original gate source')
    module = types.ModuleType('original_certified_gate')
    module.__file__ = str(ROOT/PATH)
    exec(compile(source,'original_certified_gate.py','exec'),module.__dict__)
    def validate(data,proof):
        scope = dict(module.__dict__,data=data,proof=proof)
        exec(compile(code,'original_certified_gate_checks.py','exec'),scope)
    return source, module.damaged_pack, validate


def mutate_nonfinal(data, victim, corrupt):
    before = pack_directory(data)
    modified = bytearray(data)
    _, directory = struct.unpack_from('<QQ',data,24)
    count, = struct.unpack_from('<I',data,directory)
    pos = directory+4
    found = False
    for _ in range(count):
        size, = struct.unpack_from('<I',data,pos); pos += 4
        name_pos = pos
        path = data[pos:pos+size].rstrip(b'\0').decode();pos += size
        if path == victim:
            require(not found,'Duplicate target')
            found = True
            if corrupt:
                payload, info = before[path]
                offset = info['offset']; modified[offset+len(payload)-1] ^= 1
                modified[pos+16:pos+32] = hashlib.md5(modified[offset:offset+len(payload)]).digest()
            else:
                renamed = path[:-6]+'xgraph'
                require(renamed not in before and len(renamed)==len(path),'Wrong test name')
                modified[name_pos:name_pos+len(path)] = renamed.encode()
        pos += 36
    require(found,'No actual non-Final Armada target')
    return bytes(modified)


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--reference-head',required=True)
    p.add_argument('--pack',type=Path,required=True)
    p.add_argument('--output',type=Path,required=True)
    args=p.parse_args()
    proof=strict_json(args.pack.with_name('Build.json').read_bytes())
    data=args.pack.read_bytes()
    def git(*args):return subprocess.check_output(['git',*args],cwd=ROOT,text=True).strip()
    require(proof['commit']==args.reference_head and proof['tree']==git('rev-parse',args.reference_head+'^{tree}') and
            proof['game_tree']==git('rev-parse',args.reference_head+':game') and proof['isolated_export_entry_verified'] is True and
            sha(data)==proof['pack_sha256'],'Wrong exact locally verified source pack')
    source, old_damage, old_validate = reference(args.reference_head)
    authority=committed_bank_and_generator();bank=authority[0]
    pairs={mode:[k[2] for k in bank if k[:2]==(ROUTE,director)] for director,(mode,_) in MODES.items()}
    require(all(len(v)==2 for v in pairs.values()),'Wrong exact pairs')
    expected = old_damage(data,pairs)
    old_validate(data,proof)
    inventory=verified_certificate_inventory(data,proof,*authority)
    require(_damaged_pack(data,pairs,inventory)==expected,'Exact damaged pack differs')
    victim=next(name for name in sorted(inventory) if name.startswith(INDEX_DIR+'/dead_colony-'))
    negatives=[]
    for corrupt in (False,True):
        invalid=mutate_nonfinal(data,victim,corrupt)
        bound=copy.deepcopy(proof);bound['pack_sha256']=sha(invalid);bound['certified_sources']['final_pack_sha256']=sha(invalid)
        old_validate(invalid,bound)
        require(old_damage(invalid,pairs),'Original mutation path failed before lifecycle')
        try: verified_certificate_inventory(invalid,bound,*authority)
        except ValueError as e: negatives.append({'case':'corrupt_nonfinal_graph' if corrupt else 'missing_nonfinal_graph','old_metadata_accepted':True,'new_rejected':True,'reason':str(e)})
        else: raise RuntimeError('Mutated non-Final Armada graph accepted')
    for field,bad in (('actual_native_entry_roots_verified',['1'*32,'2'*32]),('source_commit','f'*40),('generator_sha256','f'*64),('bank_sha256','f'*64)):
        bad_proof=copy.deepcopy(proof);bad_proof['certified_sources'][field]=bad
        old_validate(data,bad_proof)
        try: verified_certificate_inventory(data,bad_proof,*authority)
        except ValueError as e: negatives.append({'case':'wrong_'+field,'old_metadata_accepted':True,'new_rejected':True,'reason':str(e)})
        else: raise RuntimeError('Mutated receipt accepted: '+field)
    samples=[]
    for trial in range(5):
        arms=[]
        for optimized in (False,True,True,False):
            start=time.perf_counter_ns()
            if optimized:
                # Revalidate every row and payload, reusing this inventory only
                # to avoid parsing the exact immutable original a second time.
                actual=_damaged_pack(data,pairs,verified_certificate_inventory(data,proof,*authority))
            else:
                old_validate(data,proof);actual=old_damage(data,pairs)
            elapsed=time.perf_counter_ns()-start
            require(actual==expected,'Actual mutated bytes differ')
            arms.append(elapsed)
        samples.append(arms)
    sums=[sum(r[i] for r in samples) for i in range(4)]
    receipt={'schema':1,'scope':'Local exact same PCK preflight only; no native EXE, no graphical timing, no whole-CI claim',
             'identity':proof,'reference_gate_sha256':sha(source.encode()),'candidate_gate_sha256':sha((ROOT/PATH).read_bytes()),
             'actual_pack_paths':len(inventory),'actual_certified_roots':48,'actual_graph_bytes':proof['certified_sources']['graph_bytes'],
             'exact_damaged_pack_sha256':sha(expected),'exact_damaged_bytes_equal':True,'mutated_nonfinal_victim':victim,
             'negative_controls':negatives,'abba_trials_ns':samples,'arm_totals_ns':sums,'paired_reductions':[1-sums[1]/sums[0],1-sums[2]/sums[3]]}
    args.output.write_text(json.dumps(receipt,indent=2)+'\n')
    print({k:v for k,v in receipt.items() if k!='identity'},flush=True)


if __name__=='__main__':main()
