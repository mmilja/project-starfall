extends SceneTree
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
var rng:=RandomNumberGenerator.new()
func _initialize()->void:
	rng.seed=729501
	var fail:=0;var valid:=0;var cases:=500;var optimized_usec:=0
	for trial in cases:
		var cat:=Catalog.new(null);var wave:=WaveDefinition.new();wave.id=&"probe"
		for i in rng.randi_range(2,7):
			var enemy:=EnemyDefinition.new();enemy.id=StringName("e%d"%i);enemy.radius=rng.randf_range(4.0,40.0)
			var path:=FlightRoute.new();path.id=StringName("p%d"%i);path.travel_seconds=rng.randf_range(0.1,3.0)
			var x:=rng.randf_range(-50,770);var y:=rng.randf_range(-50,1010)
			path.points=PackedVector2Array([Vector2(x,y),Vector2(x+rng.randf_range(-100,100),y+rng.randf_range(-200,200)),Vector2(x+rng.randf_range(-100,100),y+rng.randf_range(-200,200))])
			var actor:=SpawnEvent.new();actor.id=StringName("probe_count_%d"%i if i<2 else "probe_other_%d"%i);actor.route_id=path.id;actor.enemy_id=enemy.id;actor.at_seconds=rng.randf_range(-0.2,0.5)
			cat.enemies[enemy.id]=enemy;cat.routes[path.id]=path;wave.spawns.append(actor)
		var reference:=Dynamic._clean_count_ingress_reference(wave,cat)
		var started:=Time.get_ticks_usec()
		var optimized:=Dynamic.clean_count_ingress(wave,cat)
		optimized_usec+=Time.get_ticks_usec()-started
		valid+=int(reference);if reference!=optimized:fail+=1;printerr("Bounds parity mismatch ",trial)
	print("RC7 INGRESS BOUNDS cases=",cases," valid=",valid," failures=",fail," optimized_ms=",float(optimized_usec)/1000.0)
	quit(int(fail>0))
