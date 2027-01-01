# Measured cycle 15: sustained damage continuity and calibration limits

**Decision: no production change or benchmark-policy promotion.** C11–14 identify pilot and weapon-throughput confounds; the final gameplay audit independently replays the stored actual C14 receipts rather than re-running or retuning the campaign.

## Traceability

Exact scoped source parent `d33d63151e911f223ea1eaf37c1f57cf2579b1ba`, tree `26e618beed64ef65e7c659a1aa027cc476e69dc4`, game tree `06ba44259e5b59a47ce38ec7a23dc92ed341d8af`. Both independent offline analyses read the same actual C14 archive (SHA256 `8d689c72b318d05528fa9ae0484f0188a439cdd8eca55d7a30d5fb772e443c83`), invoke its existing row validator and verify all 24 rows. They agree numerically. These are stored real runs from C14's original game tree, NOT new current-runtime observations. The C14 UI-only changes do not relabel earlier receipts.

## New independent receipt reduction

For each stock fitting and matched packet/mode cohort, take each killed actor's longest interval between consecutive accepted HP-decrease events, then the median across those actors. One-hit kills contribute zero. Assert the set of damaged actor serials equals the killed set. All actual contexts cleared. Also report median actor targetable ticks divided by 60, and whole-packet hostile commits divided by actual duration. Never call these rates per-enemy fire frequency or infer target selection from HP events.

| Cohort | Stock Pulse / Crossline median longest damage gap (s) | Median actor targetable time (s) | Hostile commits / packet second |
|---|---:|---:|---:|
| Orbital Normal | 0.117 / 6.475 | 4.133 / 14.367 | 0.532 / 1.109 |
| Orbital BH | 0.250 / 11.167 | 2.183 / 19.633 | 0.659 / 1.701 |
| Orbital BH×2 | 0.250 / 11.167 | 2.183 / 19.633 | 0.898 / 2.842 |
| Colony Normal | 0.592 / 6.567 | 3.700 / 19.075 | 0.219 / 0.275 |
| Colony BH | 0.633 / 6.967 | 4.017 / 21.900 | 0.432 / 0.967 |
| Colony BH×2 | 0.933 / 6.967 | 4.200 / 21.900 | 1.190 / 1.796 |

C14 actual first-hit medians overlap, Pulse 1.317–4.667s vs Crossline 1.100–5.067s. However paired first-accepted-damage-to-lethal medians are 12.55–26.20 times longer for Crossline. All HP events count any source (10 of 3,220 callbacks were non-primary across the full C14 matrix). The new reduction supports sustained damage continuity as the next narrow investigation, not merely first-hit acquisition. Targetable time is aggregate and is not proven contiguous; intervals can include unavailability, steering or target switching. Longer hostile residence alone does not explain the whole-packet density difference, but no per-enemy fire-rate or causality claim follows.

## Decision and next test

C11 showed that a .3s aim forecast changed a selected regular BH failure to a clear without changing the 300ms command FIFO; BH×2 still defeated three selected low-rank primaries. C12 repeated on new roots and found Pulse cleared all four ordinary cases, Crossline failed all four, but one Pulse stress case cleared and one Crossline stress case was alive-censored. C13's two visible-motion/clamped-vs-feasible lane strategies did not improve real settled budget or fatalities. C14 confirmed all 24 isolated flights clear under the common policy; Focus A modestly reduced time in five of six cases, Engine A mixed. C15 independent archived reanalysis distinguishes inter-hit gaps and longer exposure. This supports neither a blanket damage increase nor a claim of passing the 50–60% calibration minimum.

Next narrow diagnostic: compare the existing C14 common policy against a persistent authored target choice while that target is visibly targetable, allowing normal safety overrides. Preserve exact same source, gear, rank, actual 300ms FIFO, and ordinary paid secondaries; separately record selected actor transitions, time targetable during inter-hit gaps, real HP events by source, resource pickups, contacts, clears and censors. Start with the same six packet/mode cohorts and stock primary pairs, before any full-route expansion. Do not equate long open/no-hit time with a collision defect without exact physical witnesses, and do not infer missed shots from volley count. Continue to require a real human playthrough before deciding balance.

## Reproduce read-only

From exact scoped checkout (no archive extraction required):

```sh
PYTHONPATH=$PWD/tools PYTHONDONTWRITEBYTECODE=1 python - <<'PY'
import json, statistics as s, collections, tarfile, hashlib
from measured_cycle14_crossline_fitting_report import validate
p='docs/design/evidence/measured-cycle14/Crossline-Fitting-Receipts.tar.xz'
assert hashlib.sha256(open(p,'rb').read()).hexdigest()=='8d689c72b318d05528fa9ae0484f0188a439cdd8eca55d7a30d5fb772e443c83'
rows=[]
with tarfile.open(p,'r:xz') as t:
    for m in t:
        if m.isfile():
            for line in t.extractfile(m).read().decode().splitlines():
                if line.startswith('FITTING_ROW '):
                    r=json.loads(line[12:]);validate(r);rows.append(r)
assert len(rows)==24
for r in sorted(rows,key=lambda a:(a['cohort'],a['fit_index'])):
    if r['fit_index']>1: continue
    hit=collections.defaultdict(list)
    for e in r['hp_events']:hit[e['serial']].append(e['step'])
    assert set(hit)=={e['serial'] for e in r['kill_events']}
    gaps=[max([b-a for a,b in zip(v,v[1:])],default=0)/60 for v in hit.values()]
    print(r['cohort'],r['fit']['primary'],len(gaps),
          round(s.median(gaps),3),
          round(s.median(a['targetable_ticks'] for a in r['actor_rows'])/60,3),
          round(len(r['actual_bolts'])/r['seconds'],3))
PY
```

All prior gates, balance, gameplay, evidence-source identity and previous denied fixes remain unchanged.
