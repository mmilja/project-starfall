"""Exact periodic schedule search for *reconstructed* recurring source envelopes.

Diagnostic planning companion, not game admission. Initial finite geometry
must already be qualified. Every adjusted runtime circuit period is at least
the authored motion and physical return time. All periods divide a common
period, allowing a finite transient + full periodic steady state proof.
The conditional limit accounts for owners that may die: an active channel
can only guarantee a higher allowance if its actual owner survived to its
known earliest cue beyond the corresponding threshold. A channel can remain
after an owner's death, so an unlock is monotonic for the wave.
"""
import json
import math
import sys
from collections import defaultdict
from cyclic_occupancy_analysis import GRID, ALL, MARGIN, owner

TICK_RATE=60
BASE=5
EXTRA_AFTER=(15*TICK_RATE,30*TICK_RATE,45*TICK_RATE)
MAX=BASE+len(EXTRA_AFTER)
REACTION=15

def allowed_level(cue, first_completed):
    if first_completed is None: return BASE
    return BASE+sum(cue-first_completed>=threshold for threshold in EXTRA_AFTER)

def step_forward(reach, clear, move=True):
    reach &= clear
    return ((reach | reach<<1 | reach>>1) & clear & ALL) if move else reach

def step_backward(reach, clear):
    reach &= clear
    return (reach | reach<<1 | reach>>1) & clear & ALL

def build(row, periods, common):
    actors={a["id"]:a for a in row["actors"]}
    events=[]
    source=[]
    first_end=max((h["span"][1] for h in row["hazards"]),default=0)
    # All finite one-shot tails and all possible staged thresholds have
    # expired before the final periodic observation window begins.
    max_tail=max((h["span"][1]-h["cue"] for h in row["hazards"]),default=0)+2
    latest_unlock=max((math.ceil(a["start"]*60)+a["returns"]["period_ticks"]-a["returns"]["return_ticks"]+EXTRA_AFTER[-1] for a in actors.values() if a.get("returns")),default=0)
    transient=math.ceil(max(first_end,latest_unlock+max_tail)/common)*common
    end=transient+common
    for h in row["hazards"]:
        a=owner(row,h,actors)
        if a and a not in actors or not a and not h["id"].startswith(("rail:","curve:")):
            return None,"unmapped hazard "+h["id"]
        period=periods.get(a,0)
        first_complete=None
        if period:
            actor=actors[a]
            first_complete=math.ceil(actor["start"]*60)+actor["returns"]["period_ticks"]-actor["returns"]["return_ticks"]
        low,high=h["band"]
        mask=sum(1<<i for i,x in enumerate(GRID) if low-MARGIN<=x<=high+MARGIN)
        if h["span"][0]-h["cue"]<REACTION:return None,"short source tell "+h["id"]
        for cycle in range(1 if not period else 1+end//period):
            offset=cycle*period
            start=max(0,h["span"][0]+offset-int(cycle>0))
            stop=min(end,h["span"][1]+offset+int(cycle>0))
            if start>=stop:continue
            cue=h["cue"]+offset-int(cycle>0)
            channel=h["channel"]+(f"/{cycle}" if h["channel"]==h["id"] else "")
            guarantee=allowed_level(cue,first_complete) if cycle else BASE
            events.append((start,stop,channel,guarantee,h["independent"],h["closure"],mask))
    return (events,transient,end),None

def prove(row,periods,common,full=True):
    result,reason=build(row,periods,common)
    if result is None:return {"ok":False,"reason":reason}
    events,transient,end=result
    starts,stops=defaultdict(list),defaultdict(list)
    for i,ev in enumerate(events):
        starts[ev[0]].append(i);stops[ev[1]].append(i)
    active=set()
    clear_masks=[]
    peak=0;peak_closure=0
    peak_delta=0
    for tick in range(end):
        active.difference_update(stops[tick]);active.update(starts[tick])
        channels={}
        closure=blocked=0
        for i in active:
            _,_,channel,guarantee,independent,strong,mask=events[i]
            closure+=bool(strong);blocked|=mask
            if independent:channels[channel]=min(channels.get(channel,MAX),guarantee)
        peak=max(peak,len(channels));peak_closure=max(peak_closure,closure)
        if closure>1:return {"ok":False,"reason":"overlapping strong closures","tick":tick}
        # If higher-guarantee owners were absent, lower-guarantee active
        # channels could still remain. Check every possible conditional cap.
        # If enough active hazards guarantee an unlock, monotonicity means
        # the allowance cannot be lower at this contact tick.
        for limit in range(BASE,MAX+1):
            count=sum(level<=limit for level in channels.values())
            if count>limit:
                return {"ok":False,"reason":f"conditional cap {limit} exceeded","count":count,"tick":tick}
        clear_masks.append(ALL&~blocked)
    if not full:return {"ok":True,"peak":peak,"closures":peak_closure}
    # Compute the greatest periodic invariant set. A state in this set can
    # traverse the entire period, end in the same set, and do so forever.
    sustainable=ALL
    period_masks=clear_masks[transient:end]
    for _ in range(len(GRID)+1):
        reach=sustainable
        for clear in reversed(period_masks):reach=step_backward(reach,clear)
        new=sustainable&reach
        if new==sustainable:break
        sustainable=new
        if not sustainable:return {"ok":False,"reason":"no sustainable periodic corridor"}
    else:raise AssertionError("finite grid invariant did not converge")
    reach=[1,1<<(len(GRID)-1)]
    for tick,clear in enumerate(clear_masks[:transient]):
        reach=[step_forward(r,clear,tick>=REACTION) for r in reach]
        if not all(reach):return {"ok":False,"reason":"no reachable transient corridor","tick":tick}
    if not all(r&sustainable for r in reach):return {"ok":False,"reason":"initial ingress cannot enter sustainable corridor"}
    return {"ok":True,"peak":peak,"closures":peak_closure,"transient_ticks":transient,"common_period":common,"sustainable_cells":sustainable.bit_count()}

def solve(row):
    if not row["finite_geometry"]:return {"status":"not_reconstructed","reason":row["reason"]}
    mins={a["id"]:a.get("returns",{}).get("period_ticks",0) for a in row["actors"] if a.get("returns")}
    if not mins:return {"status":"no_recurring_source"}
    largest=max(mins.values())
    first_end=max((h["span"][1] for h in row["hazards"]),default=0)
    # The upper candidate is derived from the largest actual cycle and
    # first-wave tail, not a sector-specific arbitrary time limit.
    lower=math.ceil(largest/30)*30
    upper=max(lower,math.ceil((first_end+largest)/30)*30)
    # Try shortest compatible integral periods over a common lattice.
    # Uniform full-period fallback is another legal physical return phase,
    # never an artificial enemy lifetime or count/HP adjustment.
    choices=[]
    for common in range(lower,upper+1,30):
        divisors=[d for d in range(1,common+1) if common%d==0]
        periods={a:min(d for d in divisors if d>=mn) for a,mn in mins.items()}
        extra=sum(periods[a]-mn for a,mn in mins.items())
        choices.append((extra,common,periods))
    periods={a:upper for a in mins}
    choices.append((sum(upper-mn for mn in mins.values()),upper,periods))
    choices.sort(key=lambda t:(t[0],t[1]))
    fails=defaultdict(int)
    for extra,common,periods in choices:
        proof=prove(row,periods,common)
        if proof["ok"]:
            return {"status":"periodic_diagnostic","periods":periods,"minimum_periods":mins,
                    "mean_extra_return_s":extra/len(mins)/60,"max_extra_return_s":max(periods[a]-mn for a,mn in mins.items())/60,
                    "proof":proof,"earlier_rejections":dict(fails)}
        fails[proof["reason"]]+=1
    return {"status":"no_proven_schedule","failures":dict(fails)}

if __name__=="__main__":
    for path in sys.argv[1:]:
        for line in open(path,encoding="utf-8"):
            if not line.startswith("CYCLE CENSUS {"):continue
            row=json.loads(line.removeprefix("CYCLE CENSUS "))
            try: result=solve(row)
            except (KeyError,IndexError,ValueError) as err:result={"status":"incomplete","reason":str(err)}
            print(json.dumps({"route":row["route"],"mode":row["mode"],"wave":row["wave"],**result},sort_keys=True),flush=True)
