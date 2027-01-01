"""Read-only exact native qualification log observation; no CI scheduling."""
import argparse
from datetime import datetime
import hashlib
import json
from pathlib import Path
import re

from ci_qualification_timing_report import observe_log, to_ms, hex_digest
from ci_timing_report import TIMESTAMP
from rc7_certified_sources_package import ROUTES, strict_json, require

ORDERS=[('normal','certified'),('normal','fallback'),('expert','fallback'),('expert','certified'),
        ('bullet_campaign','certified'),('bullet_campaign','fallback'),
        ('expert_bullet_campaign','fallback'),('expert_bullet_campaign','certified')]
STEPS=['Run actions/checkout@v4','Install exact Godot editor and export template',
       'Verify pinned generated profile','Build a single exact local native certified package',
       'Verify four-mode real entry and fallback on the same pack','Run actions/upload-artifact@v4']

PACKAGE_PHASES = ('archive_and_extract', 'stage_and_profile_setup', 'staged_import',
                  'certified_base_export', 'certified_source_generation', 'bind_certified_settings',
                  'final_export', 'verify_final_pack', 'actual_export_binding',
                  'extracted_entry_and_profile_proof', 'notices_and_manifest',
                  'archive_and_checksum', 'final_bookkeeping')


def verify_package_timing(package, identity, enclosing_ms):
    require(isinstance(package, dict) and set(package) == {
        'schema','kind','commit','tree','game_tree','engine','cpu_count','phases',
        'total_elapsed_ns','pack_sha256','exe_sha256'
    } and all(package[k] == v for k,v in identity.items()) and package['kind']=='rc7_native_certified'
            and type(package['schema']) is int and package['schema']==1
            and type(package['cpu_count']) is int and package['cpu_count']>0
            and all(hex_digest(package[k],64) for k in ('pack_sha256','exe_sha256'))
            and isinstance(package['phases'],list)
            and all(isinstance(r,dict) and set(r)=={'phase','elapsed_ns'}
                    and type(r['elapsed_ns']) is int and r['elapsed_ns']>=0 for r in package['phases'])
            and tuple(r['phase'] for r in package['phases']) == PACKAGE_PHASES
            and type(package['total_elapsed_ns']) is int and package['total_elapsed_ns']>0
            and sum(r['elapsed_ns'] for r in package['phases']) == package['total_elapsed_ns']
            and package['total_elapsed_ns'] <= (enclosing_ms+1)*1_000_000,
            'Wrong actual package observation identity, exact phase inventory or enclosing interval')


def parse(text, identity):
    observation = observe_log(text, STEPS)
    groups=observation['group_start_ms']
    require(len(groups)==len(STEPS),'Unmapped actual native qualification steps')
    rows=[(m[1],m[2].rstrip()) for line in text.splitlines() if (m:=TIMESTAMP.match(line))]
    starts=[l for _,l in rows if l.startswith('##[group]Run ')]
    prefixes=('##[group]Run actions/checkout@v4',"##[group]Run $ErrorActionPreference = 'Stop'",
              "##[group]Run $fixtureZip = 'tools/fixtures/rc7-l42-historical-progression.zip'",
              '##[group]Run if ((git rev-parse HEAD).Trim() -ne $env:HEAD_SHA)',
              '##[group]Run $archives = @(Get-ChildItem', '##[group]Run actions/upload-artifact@v4')
    require(len(starts)==len(prefixes) and all(l.startswith(prefix) for l,prefix in zip(starts,prefixes)),
            'Unexpected runner step order')
    package_rows=[(stamp,strict_json(l.removeprefix('PACKAGING TIMING '))) for stamp,l in rows
                  if l.startswith('PACKAGING TIMING {')]
    require(len(package_rows)==1,'Missing exact monotonic packaging row')
    package_stamp,package=package_rows[0]
    require(groups[3] <= to_ms(package_stamp) < groups[4], 'Package timing marker outside actual build step')
    verify_package_timing(package, identity, groups[4]-groups[3])
    shards={}
    for stamp,l in rows:
        match=re.fullmatch(r'RC7 certified (\w+): 8 exact source roots, ([0-9.]+)s',l)
        if match:
            route=match[1]
            require(route in ROUTES and route not in shards and groups[3] <= to_ms(stamp) < groups[4],
                    'Wrong exact route shard or build step')
            shards[route]=float(match[2])
    require(set(shards)==set(ROUTES),'Incomplete actual shard markers')
    total=[(stamp,m) for stamp,l in rows if (m:=re.fullmatch(
        r'RC7 certified source set: 48 roots, 1769608 graph bytes, ([0-9.]+)s \(2 workers\)',l))]
    require(len(total)==1 and groups[3] <= to_ms(total[0][0]) < groups[4]
            and sum(shards.values())<=float(total[0][1][1])*2+.04
            and float(total[0][1][1]) <= next(r['elapsed_ns']/1e9 for r in package['phases']
                                             if r['phase']=='certified_source_generation')+.005,
            'Invalid actual two-worker generation scope or occupancy')
    require(sum(l=='CERTIFIED PHASE REPORT roots=48' for _,l in rows)==1 and
            sum(l=='CERTIFIED ENTRY 4 modes, 16 certified and 16 original fallback transitions verified' for _,l in rows)==1,
            'Missing actual certificate gate completion')
    lifecycle=[]
    for stamp,l in rows:
        start=re.fullmatch(r'Starting (\w+)/final_armada (certified|fallback)',l)
        end=re.fullmatch(r'(certified|fallback) launch=([0-9.]+)ms retry=([0-9.]+)ms',l)
        if start:
            require(groups[4] <= to_ms(stamp) < groups[5], 'Lifecycle start outside actual verification step')
            if lifecycle:require('result' in lifecycle[-1],'Incomplete native lifecycle')
            lifecycle.append(dict(mode=start[1],variant=start[2],start=stamp,frame_labels=[]))
        elif l.startswith('LIFECYCLE STAGE frames '):
            require(groups[4] <= to_ms(stamp) < groups[5], 'Lifecycle frame outside actual verification step')
            require(bool(lifecycle) and 'result' not in lifecycle[-1],'Unexpected frame marker')
            lifecycle[-1]['frame_labels'].append(l.split()[3])
        elif end:
            require(groups[4] <= to_ms(stamp) < groups[5], 'Lifecycle result outside actual verification step')
            require(bool(lifecycle) and lifecycle[-1]['variant']==end[1] and 'result' not in lifecycle[-1],
                    'Wrong lifecycle end marker')
            lifecycle[-1].update(result=dict(launch_ms=float(end[2]),retry_ms=float(end[3])),
                                 elapsed_seconds=(datetime.fromisoformat(stamp.replace('Z','+00:00'))-
                                                  datetime.fromisoformat(lifecycle[-1]['start'].replace('Z','+00:00'))).total_seconds())
    require([(r['mode'],r['variant']) for r in lifecycle]==ORDERS and
            all('result' in r and r['frame_labels']==['launch_fresh_process','retry_other_root','retry_warm_root_1','retry_warm_root_2']
                for r in lifecycle),'Incomplete actual eight-process/32-transition receipt')
    return {'raw_log_sha256_utf8':hashlib.sha256(text.encode('utf-8')).hexdigest(),
            'timestamp_rows':observation['timestamp_rows'],
            'observed_job_seconds':(observation['last_ms']-observation['first_ms'])/1000,
            'group_seconds':{name:(end-start)/1000 for name,start,end in zip(STEPS,groups,groups[1:]+[observation['last_ms']])},
            'package':package,'generation_wall_seconds_rounded':float(total[0][1][1]),'route_shard_seconds_rounded':shards,
            'lifecycle':lifecycle,'native_transition_markers':sum(len(r['frame_labels']) for r in lifecycle),
            'limitations':['Runner log observed bounds and rounded console markers; not queue or billable time.',
                           'Whole package monotonic intervals are separate hosted runs on different exact source trees.',
                           'Receipt does not read graphical artifact payloads or independently re-certify a package.']}


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('log',type=Path)
    for k in ('commit','tree','game-tree'):
        parser.add_argument('--'+k,required=True)
    parser.add_argument('--output',type=Path)
    args=parser.parse_args()
    report=parse(args.log.read_bytes().decode('utf-8'),{'commit':args.commit,'tree':args.tree,
          'game_tree':args.game_tree,'engine':'4.7.2.stable.official.ed1daf0bf'})
    encoded=json.dumps(report,indent=2)+'\n'
    if args.output:args.output.write_text(encoded,encoding='utf-8')
    else:print(encoded,end='')


if __name__=='__main__':main()
