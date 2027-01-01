"""Compare complete exact-PR runner-log observations offline.

Observed runner-relative start offsets are not Actions queue metadata. Different
commits/runners cannot establish causal performance gains. All 43 actual job
identities are matched by workflow/name, never by ordinal or job ID. Step spans
are compared only when that job's original reported step sequence is identical.
"""
import argparse
import json
from pathlib import Path

from ci_qualification_timing_report import AGGREGATE, FOCUSED, FULL, require, validate, summarize
from rc7_certified_sources_package import strict_json


def sample(receipt, identity):
    rows = validate(receipt,*identity)
    full_workers = [r for r in rows if r['workflow'] == FULL and r['job'] != AGGREGATE]
    label_origin = min(r['first_ms'] for r in rows if r['workflow'] != FOCUSED)
    full_origin = min(r['first_ms'] for r in full_workers)
    stamps = {(r['workflow'],r['job']):r for r in rows}
    evidence = {j['id']:j['log_observation']['sha256_utf8'] for run in receipt['runs'] for j in run['jobs']}
    require(len(stamps) == len(evidence) == 43 and len(set(evidence.values())) == 43,
            'Each exact job must have an independently observed decoded log')
    return stamps, evidence, label_origin, full_origin, summarize(receipt,*identity)


def seconds(value):
    return round(value/1000,3)


def fields(row, evidence, origin, full_origin):
    return {'job_id':row['job_id'],'log_sha256_utf8':evidence[row['job_id']],
            'start_offset_seconds':seconds(row['first_ms']-origin),
            'execution_seconds':seconds(row['last_ms']-row['first_ms']),
            'finish_offset_seconds':seconds(row['last_ms']-origin),
            'full_worker_start_offset_seconds':seconds(row['first_ms']-full_origin)
               if row['workflow']==FULL and row['job']!=AGGREGATE else None}


def phase_rows(a,b):
    if not a['mapped'] or not b['mapped'] or [n for n,_ in a['intervals']] != [n for n,_ in b['intervals']]:
        return None
    # Ordinals retain repeated step names (e.g. distinct checkouts).
    return [{'ordinal':i+1,'name':n,'previous_seconds':seconds(x),'current_seconds':seconds(y),
             'current_minus_previous_seconds':seconds(y-x)}
            for i,((n,x),(_,y)) in enumerate(zip(a['intervals'],b['intervals']))]


def comparison(previous, current, previous_identity, current_identity):
    require(previous_identity != current_identity and previous_identity[0]!=current_identity[0]
            and previous_identity[2]!=current_identity[2],'Distinct exact historical observations required')
    left,lh,lo,lf,ls=sample(previous,previous_identity)
    right,rh,ro,rf,rs=sample(current,current_identity)
    require(set(left)==set(right) and not set(lh.values()) & set(rh.values()),
            'Missing matched jobs or reused raw decoded log between distinct runs')
    rows=[]
    for key in sorted(left):
        a,b=left[key],right[key]
        old=fields(a,lh,lo,lf);new=fields(b,rh,ro,rf)
        start_delta=(b['first_ms']-ro)-(a['first_ms']-lo)
        execution_delta=(b['last_ms']-b['first_ms'])-(a['last_ms']-a['first_ms'])
        finish_delta=(b['last_ms']-ro)-(a['last_ms']-lo)
        require(start_delta+execution_delta==finish_delta,'Invalid observed finish partition')
        phases=phase_rows(a,b)
        rows.append(dict(workflow=key[0],job=key[1],previous=old,current=new,
                         current_minus_previous_start_seconds=seconds(start_delta),
                         current_minus_previous_execution_seconds=seconds(execution_delta),
                         current_minus_previous_finish_seconds=seconds(finish_delta),
                         same_mapped_step_sequence=phases is not None,step_spans=phases))
    def critical(report):
        return {k:report[k] for k in ('all_workflows','six_label_activated_workflows','full_windows_workers','critical_labeled_tail')}
    return {'schema':1,'previous':{'head':previous_identity[0],'merge':previous_identity[1],'pr':previous_identity[2],
                                  'summary':critical(ls)},
            'current':{'head':current_identity[0],'merge':current_identity[1],'pr':current_identity[2],
                       'summary':critical(rs)},
            'matched_jobs':len(rows),'same_mapped_step_sequence_jobs':sum(r['same_mapped_step_sequence'] for r in rows),
            'changed_or_unmapped_step_sequence':[dict(workflow=r['workflow'],job=r['job']) for r in rows if not r['same_mapped_step_sequence']],
            'rows':rows,
            'limitations':['Different commits, runners and run scheduling; observed comparison is not causal speed attribution.',
                           'Offsets relative to first observed labeled runner (focused job may be earlier), not queue or billable duration.',
                           'Within-job step interval includes handoff/cleanup; repeated names retain ordinal, changed step sequences are not paired.',
                           'No raw log is re-fetched by this offline tool; existing exact receipt validation is retained.']}


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('previous',type=Path);parser.add_argument('current',type=Path)
    for side in ('previous','current'):
        parser.add_argument('--'+side+'-head',required=True)
        parser.add_argument('--'+side+'-merge',required=True)
        parser.add_argument('--'+side+'-pr',type=int,required=True)
    parser.add_argument('--output',type=Path)
    parser.add_argument('--summary-only',action='store_true',help='Omit reproducible per-step rows; keep top absolute step changes and exact per-job partitions')
    args=parser.parse_args()
    identity=lambda side:tuple(getattr(args,side+'_'+k) for k in ('head','merge','pr'))
    result=comparison(strict_json(args.previous.read_bytes()),strict_json(args.current.read_bytes()),
                      identity('previous'),identity('current'))
    if args.summary_only:
        for row in result['rows']:
            spans=row.pop('step_spans')
            row['largest_step_changes']=None if spans is None else sorted(spans,key=lambda s:-abs(s['current_minus_previous_seconds']))[:3]
        result['summary_only']=True
    encoded=json.dumps(result,indent=2)+'\n'
    if args.output:args.output.write_text(encoded,encoding='utf-8')
    else:print(encoded,end='')


if __name__=='__main__':main()
