"""Generate disposable local-only nested observers for exact C13 game callbacks."""
import argparse
from pathlib import Path
import re
import subprocess

GAME = "7a404202fb776cbf29a44b0f836b8a6e694e3333"
TRACKER = """extends RefCounted
# Optional local diagnostic only; not a production authority or cache.
static var enabled:=false
static var scopes:Array=[]
static var rows:Dictionary={}
static func start()->void:
	scopes.clear();rows.clear();enabled=true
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
SPECS={
 "combat/sortie.gd":[
  ("_physics_process","delta","void","sortie"),
  ("_advance_bolts","delta,bounds,ship_position,sector_cleared","void","hostile_bolts"),
  ("_advance_core_dive_sources","ship_position","void","dive_sources"),
  ("_advance_secondary_projectiles","delta,bounds","void","secondary_projectiles"),
  ("_advance_discs","delta","void","secondary_discs"),
  ("_advance_anchors","delta,previous_parts","void","secondary_anchors"),
  ("_show_damage_feedback","","void","feedback"),
  ("_apply_scenery","settings","void","scenery_settings"),
  ("_update_objective","","void","objective"),
  ("_update_clear_hint","","void","clear_hint"),
  ("_settle_tier_progression","","void","tier_settle"),
 ],
 "combat/wave_director.gd":[
  ("advance","time","void","wave_advance"),
  ("resolve_controllers","","void","controllers"),
  ("resolve_belt","","void","belt"),
  ("resolve_specials","","void","specials"),
  ("resolve_groups","","void","groups"),
  ("resolve_clear","terminal_destroyed","void","wave_clear"),
  ("visible_clear_hint","","Dictionary","wave_clear_hint"),
  ("clear_blockers","","Array[LiveEnemy]","clear_blockers"),
  ("damage","enemy,amount","void","enemy_damage"),
  ("_update_cyclic_pressure","","void","cyclic_pressure"),
  ("_step_curves","","void","curves"),
 ],
 "combat/weapon_range.gd":[
  ("update_mark","","void","weapon_mark"),
  ("hit_target","from,to,damage,terminal,primary,dart,shot,duration,t0,t1","bool","primary_contact"),
  ("advance_pickups","delta,bounds,ship_from,ship_to","void","pickups"),
 ],
 "shared/pulse_cannon.gd":[("advance","delta,muzzle,bounds,hit_test,tier,profile_hit_test","void","primary_advance")],
 "combat/enemy_threats.gd":[("advance","enemies,time,ship_from,ship_to","void","enemy_threat_update")],
 "combat/run_state.gd":[("settle_core_contacts","core_destroyed","void","contacts_settle")],
}


def instrument(root, light=False):
    assert subprocess.check_output(["git","rev-parse","HEAD:game"],cwd=root,text=True).strip()==GAME
    assert not subprocess.check_output(["git","status","--porcelain","--","game"],cwd=root,text=True)
    tracker=root/"game/rc/c14_local_frame_observer.gd"
    assert not tracker.exists()
    updates={}
    for rel,specs in SPECS.items():
        p=root/"game"/rel
        source=p.read_text()
        first,rest=source.split("\n",1)
        assert first.startswith("extends ")
        source=first+'\nconst C14Observer:=preload("res://rc/c14_local_frame_observer.gd")\n'+rest
        for name,call,ret,label in specs:
            if light and label=="primary_contact":continue
            pattern=r"^func "+re.escape(name)+r"\([\s\S]*?\)\s*->\s*"+re.escape(ret)+r":\n"
            matches=list(re.finditer(pattern,source,re.M))
            assert len(matches)==1, f"Unexpected exact anchor {rel}:{name} ({len(matches)})"
            match=matches[0];header=match.group(0)
            assert "\nfunc " not in header and "\n\n" not in header, f"Unexpected multiline anchor {name}"
            body_name="_c14_"+name+"_body"
            outer=header+f'\tvar c14_token:=C14Observer.enter("{label}")\n'
            if ret=="void":
                outer+=f"\t{body_name}({call})\n\tC14Observer.finish(c14_token)\n\n"
            else:
                outer+=f"\tvar result:{ret}={body_name}({call})\n\tC14Observer.finish(c14_token)\n\treturn result\n\n"
            replacement=outer+header.replace("func "+name+"(","func "+body_name+"(",1)
            source=source[:match.start()]+replacement+source[match.end():]
        updates[p]=source
    for p,s in updates.items():p.write_text(s)
    tracker.write_text(TRACKER)


if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__);p.add_argument("--disposable-checkout",type=Path,required=True)
    p.add_argument("--light",action="store_true",help="Leave high-frequency primary hit_target body completely unwrapped")
    a=p.parse_args();instrument(a.disposable_checkout.resolve(),a.light)
