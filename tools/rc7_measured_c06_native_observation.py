"""Read-only exact native qualification log observation; no CI scheduling."""
import argparse
from datetime import datetime
import hashlib
import json
from pathlib import Path
import re

from ci_qualification_timing_report import observe_log
from ci_timing_report import TIMESTAMP
from rc7_certified_sources_package import ROUTES, strict_json, require

ORDERS=[('normal','certified'),('normal','fallback'),('expert','fallback'),('expert','certified'),
        ('bullet_campaign','certified'),('bullet_campaign','fallback'),
        ('expert_bullet_campaign','fallback'),('expert_bullet_campaign','certified')]
STEPS=['Run actions/checkout@v4','Install exact Godot editor and export template',
       'Verify pinned generated profile','Build a single exact local native certified package',
       'Verify four-mode real entry and fallback on the same pack','Run actions/upload-artifact@v4']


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
    package_rows=[strict_json(l.removeprefix('PACKAGING TIMING ')) for _,l in rows
                  if l.startswith('PACKAGING TIMING {')]
    require(len(package_rows)==1,'Missing exact monotonic packaging row')
    package=package_rows[0]
    require(all(package[k]==v for k,v in identity.items()) and package['kind']=='rc7_native_certified'
            and package['schema']==1 and all(type(r['elapsed_ns']) is int and r['elapsed_ns']>=0 for r in package['phases'])
            and sum(r['elapsed_ns'] for r in package['phases'])==package['total_elapsed_ns'],
            'Wrong actual package observation identity or partition')
    names=[r['phase'] for r in package['phases']]
    require(len(names)==len(set(names)) and 'certified_source_generation' in names,'Wrong package phase inventory')
    shards={}
    for _,l in rows:
        match=re.fullmatch(r'RC7 certified (\w+): 8 exact source roots, ([0-9.]+)s',l)
        if match:
            route=match[1]
            require(route in ROUTES and route not in shards,'Wrong exact route shard')
            shards[route]=float(match[2])
    require(set(shards)==set(ROUTES),'Incomplete actual shard markers')
    total=[re.fullmatch(r'RC7 certified source set: 48 roots, 1769608 graph bytes, ([0-9.]+)s \(2 workers\)',l)
           for _,l in rows]
    total=[m for m in total if m]
    require(len(total)==1 and sum(shards.values())<=float(total[0][1])*2+.04,
            'Invalid actual two-worker generation scope or occupancy')
    require(sum(l=='CERTIFIED PHASE REPORT roots=48' for _,l in rows)==1 and
            sum(l=='CERTIFIED ENTRY 4 modes, 16 certified and 16 original fallback transitions verified' for _,l in rows)==1,
            'Missing actual certificate gate completion')
    lifecycle=[]
    for stamp,l in rows:
        start=re.fullmatch(r'Starting (\w+)/final_armada (certified|fallback)',l)
        end=re.fullmatch(r'(certified|fallback) launch=([0-9.]+)ms retry=([0-9.]+)ms',l)
        if start:
            if lifecycle:require('result' in lifecycle[-1],'Incomplete native lifecycle')
            lifecycle.append(dict(mode=start[1],variant=start[2],start=stamp,frame_labels=[]))
        elif l.startswith('LIFECYCLE STAGE frames '):
            require(bool(lifecycle) and 'result' not in lifecycle[-1],'Unexpected frame marker')
            lifecycle[-1]['frame_labels'].append(l.split()[3])
        elif end:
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
            'package':package,'generation_wall_seconds_rounded':float(total[0][1]),'route_shard_seconds_rounded':shards,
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
