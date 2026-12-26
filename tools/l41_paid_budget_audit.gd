extends SceneTree
# Source-only evidence: measured real additions, independent of global HP
# repricing. Rebuild the exact selected packet with and without only new
# physical slots; keep all old actors, definitions and source clocks.
const D:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const C:=preload("res://combat/encounters/encounter_catalog.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
func _initialize()->void:
	var requested:=OS.get_cmdline_user_args()
	var failures:=0
	for route:String in D.NormalRecipes:
		if not requested.is_empty() and route not in requested:continue
		var attempt:=Seed.derive("%032x"%240001,Seed.NORMAL)
		var prev:=D.compile(route,"%016x"%attempt.enemy,D.NormalRecipes[route],false,false,17)
		var next:=D.compile(route,"%016x"%attempt.enemy,D.NormalRecipes[route],false,false,19)
		if not prev.ok or not next.ok:
			printerr("L41 paid source compile failed ",route);failures+=1;continue
		var old:=C.new(prev.encounter);var now:=C.new(next.encounter)
		var previous:={};var current:={};var paid:=0;var new_actors:=0;var hp_old:=0;var hp_new:=0;var hp_added:=0
		for w in prev.encounter.waves:
			for a in w.spawns:previous[String(w.id)+"/"+String(a.id)]=[a,old.enemies[a.enemy_id]]
		for w in next.encounter.waves:
			var before:=w.duplicate(false) as WaveDefinition
			before.spawns=w.spawns.duplicate()
			for a in w.spawns:
				var k:=String(w.id)+"/"+String(a.id)
				current[k]=[a,now.enemies[a.enemy_id]]
				if not previous.has(k):
					if not String(a.id).begins_with(String(w.id)+"_count_"):
						printerr("Unexpected new slot ",k);failures+=1
					before.spawns.erase(a);new_actors+=1;hp_added+=now.enemies[a.enemy_id].health
			if before.spawns.size()!=w.spawns.size():
				var p:=D.new_price(w,now);var b:=D.new_price(before,now)
				if not p.ok or not b.ok or p.total<=b.total:printerr("L41 unpaid addition ",w.id);failures+=1
				else:paid+=p.total-b.total
		for k in previous:
			if not current.has(k):printerr("L41 lost prior actor ",k);failures+=1;continue
			var a:Array=previous[k];var b:Array=current[k]
			hp_old+=a[1].health;hp_new+=b[1].health
			if a[0].enemy_id!=b[0].enemy_id or b[1].health<a[1].health or b[0].firing_interval_scale>a[0].firing_interval_scale:
				printerr("L41 prior source weakened ",k);failures+=1
		print("L41 paid budget "+JSON.stringify({"route":route,"prior_q":prev.total_q,"candidate_q":next.total_q,"new_paid_q":paid,"new_actors":new_actors,"prior_actors":previous.size(),"candidate_actors":current.size(),"prior_hp":hp_old,"retained_hp":hp_new,"new_hp":hp_added}))
	print("L41 paid source failures=",failures);quit(int(failures>0))
