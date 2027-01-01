"""Generate LOCAL-ONLY nested timing wrappers on the exact C10 game tree.

The original method bodies and every return value stay unchanged.
Use a disposable checkout and temporary matching pack, never publish its
game source modifications or use its measurements as native qualification.
"""
import argparse
import pathlib
import subprocess

GAME = "d9e7211fc23a9e1ba411221d01476455a02081af"
TRACKER = """extends RefCounted
# Optional local diagnostic only; not a production authority or cache.
static var enabled:=false
static var scopes:Array=[]
static var rows:Dictionary={}
static func start()->void:
	scopes.clear(); rows.clear(); enabled=true
static func enter(label:String)->bool:
	if not enabled:return false
	scopes.append({"label":label,"start":Time.get_ticks_usec(),"children":0})
	return true
static func finish(token:bool)->void:
	if not token:return
	var now:=Time.get_ticks_usec()
	var frame:Dictionary=scopes.pop_back()
	var elapsed:int=now-int(frame.start)
	var self_usec:=maxi(0,elapsed-int(frame.children))
	if not scopes.is_empty():scopes.back().children+=elapsed
	var acc:Dictionary=rows.get(frame.label,{"calls":0,"inclusive_us":0,"self_us":0,"max_us":0})
	acc.calls+=1;acc.inclusive_us+=elapsed;acc.self_us+=self_usec;acc.max_us=maxi(acc.max_us,elapsed)
	rows[frame.label]=acc
static func take()->Dictionary:
	enabled=false
	var result:Dictionary={"balanced":scopes.is_empty(),"rows":rows.duplicate(true)}
	scopes.clear();rows.clear()
	return result
"""
SPECS = {
 "combat/pressure/hardening_pacing.gd":[
  ("signature","value:Variant","String","value","signature"),
 ],
 "combat/pressure/rc2_dynamic_library.gd":[
  ("compile",'route:String,seed:String,recipe:String,historical_normal:=false,historical_paced:=false,pressure_revision:=0',"Dictionary","route,seed,recipe,historical_normal,historical_paced,pressure_revision","dynamic_compile"),
  ("verify","candidate:Dictionary","bool","candidate","dynamic_verify"),
 ],
 "combat/pressure/bullet_campaign_library.gd":[
  ("compile",'route:String,seed:String,expert:=false,paced_expert:=false,historical_normal:=false,historical_paced:=false,pressure_revision:=0,density_level:=1',"Dictionary","route,seed,expert,paced_expert,historical_normal,historical_paced,pressure_revision,density_level","density_compile"),
  ("verify","candidate:Dictionary","bool","candidate","density_verify"),
 ],
 "combat/strategy/strategy_grammar.gd":[
  ("compile","base:Dictionary,seed:Dictionary,rules:Dictionary,lab_seed:=false,return_rules:Array=[],demo_rules:Array=[],normal_ramp:=false","Dictionary","base,seed,rules,lab_seed,return_rules,demo_rules,normal_ramp","strategy_compile"),
  ("verify","candidate:Dictionary","bool","candidate","strategy_verify"),
  ("_pool","base:Dictionary,root:Dictionary,wave_id:StringName,rule:Dictionary,seed:Dictionary,reprise:Dictionary={}","Dictionary","base,root,wave_id,rule,seed,reprise","strategy_pool"),
  ("_return_pool","root:Dictionary,wave_id:StringName,ids:Array,mode_source:Dictionary={}","Dictionary","root,wave_id,ids,mode_source","return_pool"),
  ("_demo_pool","root:Dictionary,rule:Dictionary,strategic:Dictionary","Dictionary","root,rule,strategic","demo_pool"),
 ],
 "combat/strategy/strategy_packet_compiler.gd":[
  ("compile","source:CombatEncounter,route_id:StringName,wave_id:StringName,seed:Dictionary,spec:Dictionary,available_q:int,early:=false,compound_demo_safe_x:=-1.0","Dictionary","source,route_id,wave_id,seed,spec,available_q,early,compound_demo_safe_x","packet_compile"),
 ],
 "combat/strategy/cyclic_source_plan.gd":[
  ("build","manifest:Dictionary,wave_id:StringName,recovery:Dictionary","Dictionary","manifest,wave_id,recovery","cyclic_wave_plan"),
  ("build_route","manifest:Dictionary,recoveries:Dictionary","Dictionary","manifest,recoveries","cyclic_route_plan"),
 ],
 "combat/strategy/cyclic_pressure_proof.gd":[
  ("prove","hazards:Array,minima:Dictionary,periods:Dictionary,common:int","Dictionary","hazards,minima,periods,common","cyclic_proof"),
  ("choose","hazards:Array,minima:Dictionary","Dictionary","hazards,minima","cyclic_choice"),
 ],
 "combat/pressure/static_legality.gd":[
  ("validate","packet: Dictionary, field: Vector2, speed: float, hull_radius: float","Dictionary","packet,field,speed,hull_radius","static_legality"),
 ],
 "combat/pressure/quarter_pricing.gd":[
  ("price","rows: Array, links: Array = []","Dictionary","rows,links","quarter_pricing"),
 ],
}

def instrument(root):
    assert subprocess.check_output(["git","rev-parse","HEAD:game"],cwd=root,text=True).strip()==GAME
    assert not subprocess.check_output(["git","status","--porcelain","--","game"],cwd=root,text=True)
    tracker=root/"game/rc/c11_local_timing_observer.gd"
    assert not tracker.exists()
    updates={}
    for rel, specs in SPECS.items():
        p=root/"game"/rel
        source=p.read_text()
        # Insert preload after extends. This script has no dependencies.
        first, rest=source.split("\n",1)
        assert first.startswith("extends ")
        source=first+'\nconst C11Observer:=preload("res://rc/c11_local_timing_observer.gd")\n'+rest
        for name,args,ret,call,label in specs:
            # Existing source sometimes places spaces around the arrow.
            import re
            pattern=r"^static func "+re.escape(name)+r"\("+re.escape(args)+r"\)\s*->\s*"+re.escape(ret)+r":\n"
            matches=list(re.finditer(pattern,source,re.M))
            assert len(matches)==1, f"Unexpected exact anchor {rel}:{name} ({len(matches)})"
            match=matches[0]
            replacement=(f"static func {name}({args})->{ret}:\n"
                         f'\tvar c11_token:=C11Observer.enter("{label}")\n'
                         f"\tvar result:{ret}=_c11_{name}_body({call})\n"
                         "\tC11Observer.finish(c11_token)\n\treturn result\n\n"
                         f"static func _c11_{name}_body({args})->{ret}:\n")
            source=source[:match.start()]+replacement+source[match.end():]
        updates[p]=source
    for p,s in updates.items():p.write_text(s)
    tracker.write_text(TRACKER)

if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--disposable-checkout",type=pathlib.Path,required=True)
    instrument(p.parse_args().disposable_checkout.resolve())
