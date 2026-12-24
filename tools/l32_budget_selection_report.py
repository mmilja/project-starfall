"""Reconcile the selected L32 source layouts against the saved proof options.
This is source evidence, not a gameplay outcome or a proof bypass.
"""
import json,re,pathlib,collections
ROOT=pathlib.Path(__file__).resolve().parents[1]
EVIDENCE=ROOT/'docs/design/evidence/base-difficulty'
initial=json.loads((EVIDENCE/'L32-Initial-Budget-Selection.json').read_text())
raw=(ROOT/'game/combat/pressure/budget_increment_layouts.gd').read_text()
layouts={k:json.loads(v) for k,v in re.findall(r'&"([^"]+)":(\[.*\]),',raw)}
out=[];seen=set()
for route in initial:
    chosen=[r for r in route['options'] if r['wave'] in layouts]
    for r in chosen:
        assert r['layouts']==layouts[r['wave']] and r['evidence']['ok']
        seen.add(r['wave'])
    out.append(dict(route=route['route'],prior_q=route['source_q'],target_delta_q=route['target_q'],
        selected_extra_q=sum(r['evidence']['deltas'][0] for r in chosen),selected_actors=len(chosen),
        roles=dict(collections.Counter(r['layouts'][0][0] for r in chosen)),
        selected_waves=[r['wave'] for r in chosen]))
assert seen==set(layouts)
(EVIDENCE/'L32-Directed-Budget-Selection.json').write_text(json.dumps(out,indent=2)+'\n')
for r in out:print(r['route'],r['prior_q'],r['target_delta_q'],r['selected_extra_q'],r['selected_actors'])
old=sum(x['prior_q'] for x in out);extra=sum(x['selected_extra_q'] for x in out)
print(f"TOTAL {sum(x['selected_actors'] for x in out)} actors, +{extra}q / {old}q = {extra/old*100:.2f}%")
