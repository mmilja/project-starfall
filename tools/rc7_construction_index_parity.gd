extends SceneTree
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
var checks:=0;var failures:=0
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("CONSTRUCTION INDEX FAIL ",label)
func compare(enc:CombatEncounter,label:String,valid:bool)->void:
	var index:=Catalog.construction_indexes(enc)
	var catalog:=Catalog.new(enc)
	check(index.enemies==catalog.enemies and index.routes==catalog.routes and index.clears==catalog.clears,label+" exact first-by-ID lookup")
	check(not index.has("ok") and not index.has("errors"),label+" no validity claim")
	check(catalog.errors.is_empty()==valid,label+" complete validation retained")
func _initialize()->void:
	var enc:=CombatEncounter.new();enc.id=&"probe"
	var wave:=Dynamic.add_packet(enc,"probe", "patrol_pair","base",false);enc.waves.append(wave)
	compare(enc,"valid authored packet",true)
	var enemy:EnemyDefinition=enc.enemies[0];var path:FlightRoute=enc.routes[0];var clear:WaveClear=enc.clear_conditions[0]
	var duplicate_hull:=enemy.duplicate(false) as EnemyDefinition
	duplicate_hull.health+=1;enc.enemies.append(duplicate_hull)
	var duplicate_path:=path.duplicate(false) as FlightRoute;enc.routes.append(duplicate_path)
	var duplicate_clear:=clear.duplicate(false) as WaveClear;enc.clear_conditions.append(duplicate_clear)
	compare(enc,"duplicates",false)
	var lookup:=Catalog.construction_indexes(enc)
	check(is_same(lookup.enemies[enemy.id],enemy) and is_same(lookup.routes[path.id],path) and is_same(lookup.clears[clear.id],clear),"first resource identity preserved")
	enc.enemies.erase(duplicate_hull);enc.routes.erase(duplicate_path);enc.clear_conditions.erase(duplicate_clear)
	var blank:=EnemyDefinition.new();blank.id=&"  ";enc.enemies.append(blank);enc.routes.append(null);enc.clear_conditions.append(null)
	compare(enc,"missing and whitespace IDs",false)
	enc.enemies.erase(blank);enc.routes.erase(null);enc.clear_conditions.erase(null)
	enemy.health=0;compare(enc,"invalid hull health still rejected",false);enemy.health=4
	var original_route:=wave.spawns[0].route_id;wave.spawns[0].route_id=&"missing"
	compare(enc,"missing live actor source still rejected",false);wave.spawns[0].route_id=original_route
	var previous_id:=path.id;path.id=&"changed_route"
	compare(enc,"mutated live route identity",false)
	check(not Catalog.construction_indexes(enc).routes.has(previous_id) and Catalog.construction_indexes(enc).routes.has(&"changed_route"),"no cached map after mutation")
	path.id=previous_id
	compare(enc,"restored actual source",true)
	print("RC7 CONSTRUCTION INDEX checks=",checks," failures=",failures)
	quit(int(failures>0))
