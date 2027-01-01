"""Optional extraction replay on real pack bytes and non-Windows test payload.

The editor executable supplied is a Linux matching-engine binary placed only
in a test ZIP component slot. The result is not a Windows EXE, playable
package, release candidate or native verification. No test archive persists.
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
import warnings
import zipfile

from package_private_rc import (
    PRIVATE_ARCHIVE_MEMBERS, digest, extract_verified_private_archive,
    staged_archive_inventory, verify_copied_private_pack,
)
from rc7_certified_sources_package import require, strict_json

ROOT=Path(__file__).resolve().parents[1]
ENGINE='4.7.2.stable.official.ed1daf0bf'


def previous_extraction(source):
    """Mechanically execute the exact prior extraction block and digest."""
    tree=ast.parse(source)
    old_digest=next(n for n in tree.body if isinstance(n,ast.FunctionDef) and n.name=='digest')
    old_package=next(n for n in tree.body if isinstance(n,ast.FunctionDef) and n.name=='package')
    candidates=[]
    for node in ast.walk(old_package):
        if isinstance(node,ast.If) and isinstance(node.test,ast.UnaryOp):
            for i,stmt in enumerate(node.body):
                if isinstance(stmt,ast.With) and 'z.testzip()' in ast.unparse(stmt):
                    candidates.append(node.body[i:i+3])
    require(len(candidates)==1 and len(candidates[0])==3 and
            all(isinstance(n,ast.Assert) for n in candidates[0][1:]),
            'Previous exact extraction anchors changed')
    code=compile(ast.fix_missing_locations(ast.Module(body=[old_digest,*candidates[0]],type_ignores=[])),
                 'previous-exact-private-archive','exec')
    def execute(archive,extracted,proof):
        exec(code,dict(hashlib=hashlib,zipfile=zipfile,archive=archive,extracted=extracted,
                       proof=proof,pack=Path('ProjectStarfall.pck'),exe=Path('ProjectStarfall.exe')))
    return execute


def create_archive(path,stage,*,replace=None,omit=None,extra=None,duplicate=None,compression=zipfile.ZIP_DEFLATED):
    with zipfile.ZipFile(path,'w',compression) as z:
        for member in sorted(stage.iterdir()):
            if member.name==omit:continue
            if replace is not None and member.name==replace[0]:
                z.writestr(member.name,replace[1])
            else:z.write(member,member.name)
        if extra:z.writestr(*extra)
        if duplicate:
            with warnings.catch_warnings():
                warnings.simplefilter('ignore',UserWarning)
                z.writestr(*duplicate)


def all_output_digests(folder):
    return {f.name:(f.stat().st_size,digest(f)) for f in folder.iterdir()}


def attempt(fn):
    try:fn()
    except (AssertionError,RuntimeError,zipfile.BadZipFile,OSError) as exc:
        return {'accepted':False,'error':str(exc)}
    return {'accepted':True}


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    for key in ('pack','godot','output'):
        parser.add_argument('--'+key,type=Path,required=True)
    parser.add_argument('--reference-head',required=True)
    args=parser.parse_args()
    pack,godot,out=(getattr(args,k).resolve() for k in ('pack','godot','output'))
    receipt=strict_json(pack.with_name('packaging-timing.json').read_bytes())
    identity={k:subprocess.check_output(['git','rev-parse',ref],cwd=ROOT,text=True).strip()
              for k,ref in [('commit',args.reference_head),('tree',args.reference_head+'^{tree}'),
                            ('game_tree',args.reference_head+':game')]}
    require(all(receipt[k]==v for k,v in identity.items()) and receipt['kind']=='private_pack'
            and receipt['pack_only'] is True and receipt['engine']==ENGINE and receipt['pack_sha256']==digest(pack)
            and any(p['phase']=='extracted_entry_proof' and p['elapsed_ns']>0 for p in receipt['phases']),
            'Wrong exact actual verified private matching-editor pack')
    with godot.open('rb') as binary:
        linux_elf=binary.read(4)==b'\x7fELF'
    require(subprocess.check_output([str(godot),'--version'],text=True).strip()==ENGINE and linux_elf,
            'This local replay requires the exact Linux editor, not a purported Windows EXE')
    reference_source=subprocess.check_output(['git','show',args.reference_head+':tools/package_private_rc.py'],cwd=ROOT,text=True)
    original=previous_extraction(reference_source)
    out.mkdir(parents=True,exist_ok=False)
    with tempfile.TemporaryDirectory(prefix='starfall-c08-test-archive-',dir=out) as name:
        work=Path(name);stage=work/'stage';stage.mkdir()
        shutil.copyfile(pack,stage/'ProjectStarfall.pck')
        shutil.copyfile(godot,stage/'ProjectStarfall.exe')
        for n in PRIVATE_ARCHIVE_MEMBERS-{'ProjectStarfall.exe','ProjectStarfall.pck','Build.json'}:
            (stage/n).write_text('Test-only exact archive extraction witness: '+n+'\n',encoding='utf-8')
        proof={'test_only':True,'native_windows_exe':False,**identity,
               'pack_sha256':digest(stage/'ProjectStarfall.pck'),'exe_sha256':digest(stage/'ProjectStarfall.exe')}
        (stage/'Build.json').write_text(json.dumps(proof)+'\n')
        expected=staged_archive_inventory(stage,proof)
        require(expected==all_output_digests(stage),'Staged exact component digest mismatch')
        archive=work/'test-only.zip';create_archive(archive,stage)
        archive_sha=digest(archive);archive_size=archive.stat().st_size
        def candidate(archive,extracted):
            extract_verified_private_archive(archive,extracted,expected)
        def reference(archive,extracted):
            original(archive,extracted,proof)
        trials=[]
        for i in range(3):
            times=[]
            for arm,fn in [('serial',reference),('single',candidate),('single',candidate),('serial',reference)]:
                extracted=work/'extracted';extracted.mkdir()
                start=time.perf_counter_ns();fn(archive,extracted);elapsed=time.perf_counter_ns()-start
                require(all_output_digests(extracted)==expected,'Actual extracted bytes differ')
                shutil.rmtree(extracted)
                times.append({'arm':arm,'elapsed_ns':elapsed})
            trials.append(times)
        totals=[sum(t[i]['elapsed_ns'] for t in trials) for i in range(4)]
        require(digest(archive)==archive_sha and all_output_digests(stage)==expected,'Exact archive/stage changed')
        controls=[]
        altered=work/'control.zip'
        for label,kwargs in [
            ('missing_notice',{'omit':'Credits.txt'}),
            ('duplicate_notice',{'duplicate':('Credits.txt',(stage/'Credits.txt').read_bytes())}),
            ('extra_member',{'extra':('Unexpected.txt',b'test-only unexpected')}),
            ('changed_manifest',{'replace':('Build.json',b'x'+(stage/'Build.json').read_bytes()[1:])}),
            ('changed_notice',{'replace':('Readme.txt',b'x'+(stage/'Readme.txt').read_bytes()[1:])}),
            ('changed_notice_size',{'replace':('Godot-LICENSE.txt',b'x')}),
        ]:
            # One archive per control, stored for faster creation. Its actual
            # pack and engine payload bytes remain identical to the ABBA input.
            create_archive(altered,stage,compression=zipfile.ZIP_STORED,**kwargs)
            results=[]
            for fn in (reference,candidate):
                extracted=work/'extracted';extracted.mkdir()
                result=attempt(lambda:fn(altered,extracted));results.append(result)
                shutil.rmtree(extracted)
            require(results[0]['accepted'] and not results[1]['accepted'],'Actual prior gap not reproduced: '+label)
            controls.append({'control':label,'previous':results[0],'candidate':results[1]})
            altered.unlink()
        # Wrong CRC of a stored member: ZIP remains readable but its content
        # differs from declared checksum. Both old and new must fail.
        for victim in ('Credits.txt','ProjectStarfall.pck','ProjectStarfall.exe'):
            create_archive(altered,stage,compression=zipfile.ZIP_STORED)
            with zipfile.ZipFile(altered) as z:member=z.getinfo(victim)
            with altered.open('r+b') as f:
                f.seek(member.header_offset+26);name_len,extra_len=struct.unpack('<HH',f.read(4))
                pos=member.header_offset+30+name_len+extra_len
                f.seek(pos);b=f.read(1);require(bool(b),'Empty CRC control');f.seek(pos);f.write(bytes([b[0]^1]))
            results=[]
            for fn in (reference,candidate):
                extracted=work/'extracted';extracted.mkdir()
                result=attempt(lambda:fn(altered,extracted));results.append(result);shutil.rmtree(extracted)
            require(not results[0]['accepted'] and not results[1]['accepted'],'CRC corruption accepted '+victim)
            controls.append({'control':'crc_'+victim,'previous':results[0],'candidate':results[1]})
            altered.unlink()
        copied=work/'copied.pck';shutil.copyfile(pack,copied)
        verify_copied_private_pack(copied,receipt['pack_sha256'])
        with copied.open('r+b') as f:
            f.seek(-1,2);b=f.read(1);f.seek(-1,2);f.write(bytes([b[0]^1]))
        copy_control=attempt(lambda:verify_copied_private_pack(copied,receipt['pack_sha256']))
        require(not copy_control['accepted'],'Changed matching pack accepted')
        result={'schema':1,'scope':'Actual independently verified private PCK plus Linux editor bytes in a test-only non-Windows ZIP; no playable archive or native timing claim.',
                'identity':identity,'matching_editor':ENGINE,'pack_sha256':receipt['pack_sha256'],
                'packaged_proof_receipt_sha256':digest(pack.with_name('packaging-timing.json')),
                'linux_editor_sha256':digest(godot),'archive_sha256':archive_sha,'archive_bytes':archive_size,
                'staged_members':expected,'previous_source_sha256':hashlib.sha256(reference_source.encode()).hexdigest(),
                'candidate_source_sha256':digest(ROOT/'tools/package_private_rc.py'),'trials':trials,'arm_totals_ns':totals,
                'paired_reductions':[1-totals[1]/totals[0],1-totals[2]/totals[3]],
                'all_extracted_member_hashes_equal':True,'actual_controls':controls,'copied_pack_mutation':copy_control}
        (out/'report.json').write_text(json.dumps(result,indent=2)+'\n',encoding='utf-8')
    print('C08 exact archive extraction 12 arms, 9 archive controls and changed copied pack verified')


if __name__=='__main__':main()
