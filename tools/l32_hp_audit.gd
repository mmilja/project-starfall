extends SceneTree
const D:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const C:=preload("res://combat/encounters/encounter_catalog.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
func _initialize()->void:
	var hist:={};var before:=0;var after:=0;var actors:=0;var changed:=0
	for route:String in D.NormalRecipes:
		var attempt:=Seed.derive("%032x"%240001,Seed.NORMAL)
		var m:=D.compile(route,"%016x"%attempt.enemy,D.NormalRecipes[route],false,false,8)
		if not m.ok:printerr(m.reason);quit(1);return
		var c:=C.new(m.encounter)
		var sums:=[0,0,0,0]
		for w in m.encounter.waves:
			for a in w.spawns:
				var hp:int=c.enemies[a.enemy_id].health
				hist[hp]=hist.get(hp,0)+1
				var next:=D.Calibration.hp(hp,a.id if m.added.has(w.id) else a.enemy_id,12)
				sums[0]+=hp;sums[1]+=next;sums[2]+=1;sums[3]+=int(hp!=next)
		before+=sums[0];after+=sums[1];actors+=sums[2];changed+=sums[3]
		print("L32 hp ",route," ",sums)
	print("L32 histogram ",hist)
	print("L32 HP total ",before," -> ",after," (",100.0*(float(after)/before-1),"%); ",changed,"/",actors," hulls changed")
	quit()
