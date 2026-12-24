#!/usr/bin/env python3
"""Summarize L06 observations, preserving sampling/commit limitations."""
import collections
import json
import pathlib
import sys

def rows(path, label):
    prefix = 'L06 '+label+' '
    with open(path) as stream:
        return [json.loads(line[len(prefix):]) for line in stream if line.startswith(prefix)]

def summarize(source, live):
    packets = [p for r in source for p in r['packets']]
    models = sorted(set(m for p in packets for m in p['actors']))
    flags = collections.Counter((f['wave'], f['hazard']['gap']['spare_s']) for r in source for f in r['flags'])
    observations = collections.defaultdict(collections.Counter)
    bolt_kinds = collections.Counter()
    for r in live:
        bolt_kinds.update(r['bolt_kinds'])
        for model, result in r['models'].items():
            observations[model].update(result)
    demos = []
    match = {(r['mode'], r['route'],r['seed']):r for r in source}
    for r in live:
        for spec in match[(r['mode'],r['route'],r['seed'])]['demo_specs']:
            actors = [a for a in r['entered'].values() if a['actor']==spec['owner'] and a['wave']==spec['wave']]
            events = [e for e in r['demo_events'] if e['module']==spec['module']]
            demos.append(dict(mode=r['mode'],route=r['route'],seed=r['seed'],spec=spec,actors=actors,launches=r['demo_launches'].get(spec['owner'],0),witnesses=sum(e['kind']=='committed' for e in events),events=events))
    return dict(source_scans=len(source),packet_instances=len(packets),unique_route_packet_ids=len(set((r['route'],p['id']) for r in source for p in r['packets'])),models=models,groups=sum(len(p['groups']) for p in packets),hazards={k:sum(r[k] for r in source) for k in ('rails','tethers','curves')},source_advisories=[dict(packet=k[0],margin_s=k[1],occurrences=v) for k,v in sorted(flags.items())],live_flights=len(live),clears=sum(r['outcome']['clear'] for r in live),accepted_hits=sum(r['outcome']['hits'] for r in live),direct_cue_commits=sum(r['direct_commits'] for r in live),short_cues=[dict(route=r['route'],mode=r['mode'],seed=r['seed'],cue=x) for r in live for x in r['short_cues']],observed_hazards={k:sum(len(r[k]) for r in live) for k in ('rails','tethers','mines','curve_warnings')},bolt_kinds=dict(bolt_kinds),model_observations=observations,demos=demos,flights=[{k:r[k] for k in ('route','mode','seed','rank','outcome')} for r in live])

if __name__ == '__main__':
    if len(sys.argv)!=3:
        raise SystemExit('Usage: summarize_l06.py source-all.log live-all.log')
    print(json.dumps(summarize(rows(sys.argv[1],'source'),rows(sys.argv[2],'live')),indent=2,sort_keys=True))
