"""Offline replay of the actual numeric/log-only certified native CI artifact.

Does not execute/obtain a game pack, re-certify its bytes, remeasure timings,
or start CI. Validate the downloaded artifact digest, original 48 generator
rows/index, 32 actual lifecycle result/marker receipts and 9 native boot logs.
"""
import argparse
import hashlib
import json
import math
from pathlib import Path, PurePosixPath
import statistics
import zipfile

from rc7_certified_sources_package import (
    ROUTES, canonical_json, require, strict_json, validate_row_identity,
)
from rc7_cert_phase_report import collect
from rc7_native_boot_measurement import ENTRY_READY, READY, POLL_SECONDS
from run_rc7_certified_entry_gate import (
    DIRECTORS, MODES, ROUTE, FIXTURE_SHA, committed_bank_and_generator, verify_certified_lifecycle_receipt,
    verify_certified_pair_receipts,
)

ROOT=Path(__file__).resolve().parents[1]
ENGINE='4.7.2.stable.official.ed1daf0bf'


def sha(data):
    return hashlib.sha256(data).hexdigest()


def finite(x):
    return type(x) in (int,float) and math.isfinite(x) and x >= 0


def verify_boot_receipt(boot, build, logs):
    require(all(boot[k]==build[k] for k in ('commit','tree','game_tree','exe_sha256','pack_sha256'))
            and boot['fixture_sha256']==FIXTURE_SHA and boot['audio_driver']=='Dummy'
            and boot['poll_seconds']==POLL_SECONDS,'Wrong actual boot receipt identity')
    names=('graphical_fresh','graphical_populated','headless_fresh')
    require(set(boot['results'])==set(names),'Wrong actual boot sample groups')
    for name in names:
        group=boot['results'][name];samples=group['samples']
        require(len(samples)==3,'Missing actual native boot sample')
        for i,row in enumerate(samples):
            raw=logs[f'{name}-{i}.log']; lines=raw.splitlines()
            require(lines.count(ENTRY_READY)==lines.count(READY)==1 and
                    not any(l.startswith(('SCRIPT ERROR:','ERROR:')) and 'resources still in use at exit' not in l for l in lines),
                    'Wrong exact native boot log marker')
            render=[l for l in lines if l.startswith('OpenGL API ')]
            require(row['renderer_line']==(render[0] if render else None) and
                    row['angle_fallback'] is ('switching to ANGLE' in raw) and
                    row['populated_profile_unchanged'] is (True if name=='graphical_populated' else None),
                    'Wrong actual renderer/profile boot marker')
            require(all(finite(row[k]) for k in ('first_log_observed_ms','entry_observed_ms','ready_observed_ms','exit_observed_ms'))
                    and row['first_log_observed_ms']<=row['entry_observed_ms']<=row['ready_observed_ms']<=row['exit_observed_ms']
                    and type(row['ready_observed_while_running']) is bool,
                    'Impossible actual boot timestamp order')
            if render:
                require(finite(row['renderer_observed_ms']) and
                        row['first_log_observed_ms']<=row['renderer_observed_ms']<=row['ready_observed_ms'],
                        'Wrong actual graphical boot renderer time')
            else:
                require(row['renderer_observed_ms'] is None,'Headless boot invented renderer sample')
        live=all(r['ready_observed_while_running'] for r in samples)
        median=statistics.median(r['ready_observed_ms'] for r in samples) if live else None
        require(group['all_ready_observed_while_running'] is live and group['median_live_ready_observed_ms']==median,
                'Wrong actual live boot sample aggregate')


def replay(archive, expected_sha, identity):
    data=archive.read_bytes()
    require(sha(data)==expected_sha,'Wrong exact downloaded CI artifact bytes')
    with zipfile.ZipFile(archive) as z:
        names=z.namelist()
        require(len(names)==len(set(names)) and all(not PurePosixPath(n).is_absolute() and
                '..' not in PurePosixPath(n).parts and '\\' not in n and not n.endswith('/') for n in names),
                'Unexpected artifact member path')
        require(z.testzip() is None,'Artifact CRC error')
        members={n:z.read(n) for n in names}
    entry='certified-entry-evidence/'
    package='certified-native-package/'
    expected={entry+'Build.json',entry+'certified-entry-summary.json',entry+'native-boot/native-startup.json'}
    expected|={entry+f'{m}-{ROUTE}/{v}/{f}' for m in MODES for v in ('certified','fallback') for f in ('result.json','run.log')}
    expected|={entry+f'native-boot/{n}-{i}.log' for n in ('graphical_fresh','graphical_populated','headless_fresh') for i in range(3)}
    expected|={package+f'certified-{r}.log' for r in ROUTES}
    expected|={package+n for n in ('certified-base-export.log','certified-package-binding.log','certified-phase-timing.json',
               'certified-source-proof.json','console.log','export.log','import.log','native-entry.log','packaging-timing.json')}
    require(set(names)==expected and len(names)==43,'Wrong exact numeric/log-only artifact inventory')
    def j(path):return strict_json(members[path])
    def t(path):return members[path].decode('utf-8-sig')
    build=j(entry+'Build.json'); cert=build['certified_sources']
    require(all(build[k]==v for k,v in identity.items()) and build['engine']==ENGINE and
            build['native_windows_entry_verified'] is True and build['isolated_export_entry_verified'] is True and
            cert['actual_export_binding_verified'] is True and cert['roots']==48 and cert['verified_payloads']==49 and
            cert['final_pack_sha256']==build['pack_sha256'],'Wrong exact native Build receipt')
    proof=j(package+'certified-source-proof.json')
    require(all(canonical_json(proof[k])==canonical_json(cert[k]) for k in proof if k!='timings'),
            'Actual generator proof differs from native Build receipt')
    bank,bank_sha,valid_bank_sources,generator_sha=committed_bank_and_generator()
    require(bank_sha==cert['bank_sha256'] and cert['bank_source_sha256'] in valid_bank_sources and
            generator_sha==cert['generator_sha256'],'Wrong exact current committed seed bank/generator')
    actual={}; logs=[]
    for route in ROUTES:
        log=t(package+f'certified-{route}.log');logs.append(log)
        require(not any(l.startswith(('CERTIFIED FAIL','SCRIPT ERROR:','ERROR:')) and
                        'resources still in use at exit' not in l for l in log.splitlines()),
                'Actual generator log error')
        require(log.splitlines().count(f'CERTIFIED DONE {route} count=8')==1,'Missing exact actual shard completion')
        for line in log.splitlines():
            if line.startswith('CERTIFIED ROW '):
                key,row=validate_row_identity(strict_json(line.removeprefix('CERTIFIED ROW ')),bank)
                require(key[0]==route and key not in actual,'Wrong/duplicate actual generator bank row')
                actual[key]=row
    require(set(actual)==set(bank) and sum(r['bytes'] for r in actual.values())==proof['graph_bytes'],
            'Incomplete exact actual 48 generator receipts')
    index={k:proof[k] for k in ('schema','codec','pressure_revision','engine','features','bank_sha256',
            'bank_source_sha256','generator_sha256','base_pack_sha256','game_tree')}
    index.update(commit=proof['source_commit'],tree=proof['source_tree'],entries=[actual[k] for k in sorted(actual)])
    encoded=canonical_json(index)
    require(sha(encoded)==proof['index_sha256'] and len(encoded)==proof['index_bytes'],
            'Reconstructed actual certificate index differs')
    phases=collect(proof,logs); original=j(package+'certified-phase-timing.json')
    require(all(phases[k]==v for k,v in original.items()),'Old actual phase report fields changed')
    binding=t(package+'certified-package-binding.log').splitlines()
    require(binding.count('RC7 CERTIFIED PACKAGE BINDING VERIFIED '+proof['index_sha256'])==1,
            'Missing actual final pack index binding')
    roots=sorted(k[2] for k in bank if k[:2]==('orbital_defense','normal_campaign_contract_v1'))
    log=t(package+'native-entry.log')
    require(cert['actual_native_entry_roots_verified']==roots and
            [l for l in log.splitlines() if l.startswith('RC7 CERTIFIED SOURCE READY ')]==
            [f'RC7 CERTIFIED SOURCE READY orbital_defense {root}' for root in roots] and
            sum(l.startswith('RC7 L42 cyclic exported real Normal entry revision=20') and
                l.endswith('Classic isolated=true retry=true') for l in log.splitlines())==1,
            'Missing actual native Orbital Entry/Retry proof')
    timing=j(package+'packaging-timing.json')
    require(all(timing[k]==build[k] for k in ('commit','tree','game_tree','engine','pack_sha256','exe_sha256'))
            and timing['kind']=='rc7_native_certified' and timing['total_elapsed_ns']==sum(r['elapsed_ns'] for r in timing['phases']),
            'Actual native package timing scope differs')
    pairs={m:[k[2] for k in bank if k[:2]==(ROUTE,DIRECTORS[m])] for m in MODES}
    summary=j(entry+'certified-entry-summary.json')
    require(set(summary)==set(MODES),'Incomplete actual lifecycle mode summary')
    transitions=[];marker_projection=[]
    for mode in MODES:
        rows={}
        require(set(summary[mode])=={'certified','fallback'},'Missing actual lifecycle variant summary')
        for variant in ('certified','fallback'):
            prefix=entry+f'{mode}-{ROUTE}/{variant}/'
            row=j(prefix+'result.json');lines=t(prefix+'run.log').splitlines()
            require(canonical_json(row)==canonical_json(summary[mode][variant]),'Actual lifecycle individual and summary receipt differ')
            require(not any(l.startswith(('SCRIPT ERROR:','ERROR:','LIFECYCLE FAIL')) and 'resources still in use at exit' not in l for l in lines),
                    'Actual lifecycle run log error')
            verify_certified_lifecycle_receipt(row,mode,variant,pairs,bank,lines)
            rows[variant]=row
            transition_rows=row['measurements']['transitions']
            transitions.append({'mode':mode,'variant':variant,'raw_log_sha256':sha(members[prefix+'run.log']),
                                'raw_result_file_sha256':sha(members[prefix+'result.json']),
                                'sum_transition_elapsed_ms':sum(r['elapsed_ms'] for r in transition_rows),
                                'max_observed_frame_ms':max(r['wall']['max_ms'] for r in transition_rows),
                                'actual_roots':[r['root'] for r in transition_rows]})
            marker_projection.append({'mode':mode,'variant':variant,
                                      'raw_log_sha256':sha(members[prefix+'run.log']),
                                      'raw_result_file_sha256':sha(members[prefix+'result.json']),
                                      'marker_lines':[l for l in lines if l.startswith(('RC7 CERTIFIED SOURCE ','LIFECYCLE STAGE frames ','LIFECYCLE RESULT '))]})
        verify_certified_pair_receipts(rows)
    boot=j(entry+'native-boot/native-startup.json')
    boot_logs={n.removeprefix(entry+'native-boot/'):t(n) for n in names if n.startswith(entry+'native-boot/') and n.endswith('.log')}
    verify_boot_receipt(boot,build,boot_logs)
    result={'identity':identity,'artifact_sha256':expected_sha,'artifact_bytes':len(data),'artifact_members':len(names),
            'all_member_sha256':{k:sha(v) for k,v in sorted(members.items())},
            'package_timing':timing,'certificate_index_sha256':proof['index_sha256'],
            'certificate_index_rows_sha256':sha(canonical_json(index['entries'])),
            'actual_generator_roots':len(actual),'actual_graph_bytes':proof['graph_bytes'],
            'prior_phase_report_fields_equal':True,'phase_report':phases,
            'actual_native_entry_roots':roots,'actual_lifecycle_processes':len(transitions),'actual_transitions':len(transitions)*4,
            'lifecycle_observations':transitions,'native_boot_samples':sum(len(v['samples']) for v in boot['results'].values()),
            'native_boot_median_ms':{k:v['median_live_ready_observed_ms'] for k,v in boot['results'].items()},
            'limitations':['Artifact is logs/numeric only; actual PCK/EXE bytes are not downloaded or reverified.',
                           'Original native gate reported actual checks; this detached replay validates their artifacts and canonical receipt/marker identities, not gameplay or live timing again.',
                           'Native boot ready-while-running is the actual reported observation; raw file marks cannot independently reconstruct polling. Separate hosted runs are not causal A/B comparisons.']}
    return result,marker_projection


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('archive',type=Path)
    for k in ('sha','commit','tree','game-tree'):
        parser.add_argument('--'+k,required=True)
    parser.add_argument('--output',type=Path,required=True)
    parser.add_argument('--markers-output',type=Path,required=True)
    a=parser.parse_args()
    result,markers=replay(a.archive,a.sha,dict(commit=a.commit,tree=a.tree,game_tree=a.game_tree))
    a.output.write_text(json.dumps(result,indent=2)+'\n')
    a.markers_output.write_text(json.dumps(markers,separators=(',',':'))+'\n')
    print('Actual native artifact replay: 48 generator rows, 32 transitions, 9 boot samples')


if __name__=='__main__':main()
