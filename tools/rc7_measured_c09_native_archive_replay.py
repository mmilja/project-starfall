"""Optional actual certified-pack final ZIP verification replay.

Uses the complete independently verified current certified PCK and the exact
matching Linux editor bytes in a test-only archive executable slot. Never
produces a Windows EXE, playable package, release, or replacement proof.
"""
import argparse
import ast
import hashlib
import json
from pathlib import Path
import shutil
import struct
import subprocess
import tempfile
import time
import zipfile

from package_rc7_l42_cyclic import (
    REQUIRED_NATIVE_ARCHIVE_MEMBERS, sha, staged_native_archive_inventory,
    verify_final_native_archive, verify_matching_pack_copy,
)
from rc7_certified_sources_package import require, strict_json
from rc7_measured_c08_private_archive_replay import create_archive, attempt
from run_rc7_certified_entry_gate import committed_bank_and_generator, verified_certificate_inventory

ROOT=Path(__file__).resolve().parents[1]
ENGINE='4.7.2.stable.official.ed1daf0bf'


def previous_verification(source):
    """Mechanically replay exact prior producer final archive check."""
    parsed=ast.parse(source)
    main=next(n for n in parsed.body if isinstance(n,ast.FunctionDef) and n.name=='main')
    matches=[n for n in ast.walk(main) if isinstance(n,ast.With) and len(n.items)==1 and
             ast.unparse(n.items[0].context_expr)=='zipfile.ZipFile(archive)' and
             'z.testzip()' in ast.unparse(n) and 'z.read(pack.name)' in ast.unparse(n)]
    require(len(matches)==1,'Previous exact producer archive verification anchor changed')
    code=compile(ast.fix_missing_locations(ast.Module(body=matches,type_ignores=[])),
                 'previous-exact-rc7-final-archive','exec')
    def execute(archive,proof):
        exec(code,dict(hashlib=hashlib,zipfile=zipfile,archive=archive,
                       proof=proof,pack=Path('ProjectStarfall.pck'),exe=Path('ProjectStarfall.exe')))
    return execute


def exact_archive_hashes(archive):
    # Independent full archive readback outside every timed verification.
    with zipfile.ZipFile(archive) as z:
        return {member.filename:(member.file_size, hashlib.sha256(z.read(member)).hexdigest())
                for member in z.infolist()}


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    for key in ('pack','godot','output'):
        parser.add_argument('--'+key,type=Path,required=True)
    parser.add_argument('--reference-head',required=True)
    args=parser.parse_args()
    pack,godot,out=(getattr(args,k).resolve() for k in ('pack','godot','output'))
    proof=strict_json(pack.with_name('Build.json').read_bytes())
    identity={k:subprocess.check_output(['git','rev-parse',ref],cwd=ROOT,text=True).strip()
              for k,ref in [('commit',args.reference_head),('tree',args.reference_head+'^{tree}'),
                            ('game_tree',args.reference_head+':game')]}
    require(all(proof[k]==v for k,v in identity.items()) and proof['pack_sha256']==sha(pack)
            and proof['engine']==ENGINE and proof['isolated_export_entry_verified'] is True
            and proof['native_windows_entry_verified'] is False,
            'Wrong actual matching-editor certified pack')
    bank,bank_sha,valid_sources,generator_sha=committed_bank_and_generator()
    inventory=verified_certificate_inventory(pack.read_bytes(),proof,bank,bank_sha,valid_sources,generator_sha)
    cert=proof['certified_sources']
    require(cert['roots']==48 and len(inventory)==cert['base_program_payloads_verified']+50,
            'Incomplete independently verified full exact packed source inventory')
    with godot.open('rb') as binary:
        linux_elf=binary.read(4)==b'\x7fELF'
    require(subprocess.check_output([str(godot),'--version'],text=True).strip()==ENGINE and linux_elf,
            'Replay requires the exact Linux editor, never a purported Windows executable')
    prior_source=subprocess.check_output(['git','show',args.reference_head+':tools/package_rc7_l42_cyclic.py'],cwd=ROOT,text=True)
    previous=previous_verification(prior_source)
    out.mkdir(parents=True,exist_ok=False)
    with tempfile.TemporaryDirectory(prefix='starfall-c09-test-archive-',dir=out) as name:
        work=Path(name);stage=work/'stage';stage.mkdir()
        shutil.copyfile(pack,stage/'ProjectStarfall.pck')
        shutil.copyfile(godot,stage/'ProjectStarfall.exe')
        for n in REQUIRED_NATIVE_ARCHIVE_MEMBERS-{'ProjectStarfall.exe','ProjectStarfall.pck','Build.json'}:
            (stage/n).write_text('Test-only exact final archive witness: '+n+'\n',encoding='utf-8')
        test_proof=dict(proof,test_only=True,native_windows_exe=False,exe_sha256=sha(stage/'ProjectStarfall.exe'))
        (stage/'Build.json').write_text(json.dumps(test_proof)+'\n')
        expected=staged_native_archive_inventory(stage,test_proof)
        archive=work/'test-only.zip';create_archive(archive,stage)
        archive_sha,archive_size=sha(archive),archive.stat().st_size
        require(exact_archive_hashes(archive)==expected,'Wrong independent actual archive inventory')
        def original(path):previous(path,test_proof)
        def candidate(path):verify_final_native_archive(path,expected)
        trials=[]
        for i in range(3):
            times=[]
            for arm,fn in [('serial',original),('single',candidate),('single',candidate),('serial',original)]:
                start=time.perf_counter_ns();fn(archive);elapsed=time.perf_counter_ns()-start
                require(exact_archive_hashes(archive)==expected,'Actual archive member contents differ')
                times.append({'arm':arm,'elapsed_ns':elapsed})
            trials.append(times)
        totals=[sum(t[i]['elapsed_ns'] for t in trials) for i in range(4)]
        require(sha(archive)==archive_sha and exact_archive_hashes(archive)==expected and
                staged_native_archive_inventory(stage,test_proof)==expected,'Exact archive/stage changed')
        controls=[];altered=work/'control.zip'
        for label,kwargs in [
            ('missing_notice',{'omit':'Credits.txt'}),
            ('duplicate_notice',{'duplicate':('Credits.txt',(stage/'Credits.txt').read_bytes())}),
            ('extra_member',{'extra':('Unexpected.txt',b'test-only unexpected')}),
            ('changed_manifest_same_length',{'replace':('Build.json',b'x'+(stage/'Build.json').read_bytes()[1:])}),
            ('changed_notice_same_length',{'replace':('Readme.txt',b'x'+(stage/'Readme.txt').read_bytes()[1:])}),
            ('changed_notice_size',{'replace':('Godot-LICENSE.txt',b'x')}),
        ]:
            create_archive(altered,stage,compression=zipfile.ZIP_STORED,**kwargs)
            a,b=(attempt(lambda fn=fn:fn(altered)) for fn in (original,candidate))
            require(a['accepted'] and not b['accepted'],'Actual prior gap not reproduced: '+label)
            controls.append({'control':label,'previous':a,'candidate':b});altered.unlink()
        for victim in ('Credits.txt','ProjectStarfall.pck','ProjectStarfall.exe'):
            create_archive(altered,stage,compression=zipfile.ZIP_STORED)
            with zipfile.ZipFile(altered) as z:member=z.getinfo(victim)
            with altered.open('r+b') as f:
                f.seek(member.header_offset+26);name_len,extra_len=struct.unpack('<HH',f.read(4))
                pos=member.header_offset+30+name_len+extra_len
                f.seek(pos);b=f.read(1);require(bool(b),'Empty CRC control');f.seek(pos);f.write(bytes([b[0]^1]))
            a,b=(attempt(lambda fn=fn:fn(altered)) for fn in (original,candidate))
            require(not a['accepted'] and not b['accepted'],'CRC corruption accepted '+victim)
            controls.append({'control':'crc_'+victim,'previous':a,'candidate':b});altered.unlink()
        # Additional same-size CRC-valid component tampering remains rejected
        # on both paths by the original proof SHA checks.
        for victim in ('ProjectStarfall.pck','ProjectStarfall.exe'):
            raw=(stage/victim).read_bytes()
            create_archive(altered,stage,compression=zipfile.ZIP_STORED,
                           replace=(victim,bytes([raw[0]^1])+raw[1:]))
            a,b=(attempt(lambda fn=fn:fn(altered)) for fn in (original,candidate))
            require(not a['accepted'] and not b['accepted'],'Changed actual component accepted '+victim)
            controls.append({'control':'sha_'+victim,'previous':a,'candidate':b});altered.unlink()
        copied=work/'copy';copied.mkdir()
        shutil.copyfile(pack,copied/'ProjectStarfall.pck')
        shutil.copyfile(pack.with_name('Build.json'),copied/'Build.json')
        verify_matching_pack_copy(copied,proof)
        p=copied/'ProjectStarfall.pck'
        with p.open('r+b') as f:
            f.seek(-1,2);b=f.read(1);f.seek(-1,2);f.write(bytes([b[0]^1]))
        pack_control=attempt(lambda:verify_matching_pack_copy(copied,proof))
        require(not pack_control['accepted'],'Changed copied certified pack accepted')
        shutil.copyfile(pack,p)
        b=dict(proof,native_windows_entry_verified=True)
        (copied/'Build.json').write_text(json.dumps(b)+'\n')
        manifest_control=attempt(lambda:verify_matching_pack_copy(copied,proof))
        require(not manifest_control['accepted'],'Changed copied native claim accepted')
        b=dict(proof,native_windows_entry_verified=0)
        (copied/'Build.json').write_text(json.dumps(b)+'\n')
        type_control=attempt(lambda:verify_matching_pack_copy(copied,proof))
        require(not type_control['accepted'],'Copied native Boolean type was coerced')
        result={'schema':1,'scope':'Actual independently generated and checked certified PCK plus Linux editor bytes in test-only non-Windows ZIP; no playable/archive/native speed claim.',
                'identity':identity,'matching_editor':ENGINE,'pack_sha256':proof['pack_sha256'],
                'packaged_proof_sha256':sha(pack.with_name('Build.json')),'linux_editor_sha256':sha(godot),
                'certified_roots':cert['roots'],'graph_bytes':cert['graph_bytes'],'actual_pack_payloads':len(inventory),
                'archive_sha256':archive_sha,'archive_bytes':archive_size,'staged_members':expected,
                'previous_source_sha256':hashlib.sha256(prior_source.encode()).hexdigest(),
                'candidate_source_sha256':sha(ROOT/'tools/package_rc7_l42_cyclic.py'),
                'trials':trials,'arm_totals_ns':totals,'paired_reductions':[1-totals[1]/totals[0],1-totals[2]/totals[3]],
                'all_archive_member_hashes_equal':True,'actual_controls':controls,
                'copied_pack_mutation':pack_control,'copied_manifest_mutation':manifest_control,
                'copied_manifest_type_mutation':type_control}
        (out/'report.json').write_text(json.dumps(result,indent=2)+'\n',encoding='utf-8')
    print('C09 exact final archive verification 12 arms, 11 archive controls and 3 copied-output controls passed')


if __name__=='__main__':main()
