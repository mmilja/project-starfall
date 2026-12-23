extends SceneTree
const Present:=preload("res://combat/enemy_presentation.gd")
const Models:=preload("res://combat/encounters/enemy_definition.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
var failures:=0
func require(ok:bool,label:String)->void:
	if not ok:failures+=1;printerr(label)
func _initialize()->void:
	var cases:=0;var adjusted:=0;var seen:Dictionary={}
	for route in Dynamic.NormalRecipes:
		var candidate:=Dynamic.compile(route,"00000000000042c1",Dynamic.NormalRecipes[route])
		require(candidate.get("ok",false) and Dynamic.verify(candidate),"Exact production source remains intact "+route)
		if not candidate.get("ok",false):continue
		var catalog:=Catalog.new(candidate.encounter)
		for resource in catalog.enemies.values():
			var def:EnemyDefinition=resource
			var key:=Present.role_key(def);var art:=Present.role_hull(def)
			require(art!=null,"Real role texture "+key)
			if art==null:continue
			var before:float=def.sprite_size if def.sprite!=null else def.radius*2.0
			var radius:float=def.radius;var size:=Present.hull_draw_size(def,art)
			require(is_equal_approx(def.radius,radius) and size>=before,"No collision edit or art shrink "+key)
			if size>before+.001:
				var img:=art.get_image();var used:=img.get_used_rect();var center:=Vector2(img.get_size())*.5
				var extent:=maxf(maxf(absf(used.position.x-center.x),absf(used.end.x-center.x)),maxf(absf(used.position.y-center.y),absf(used.end.y-center.y)))
				require(size<=def.sprite_size+.01 and size*extent/float(img.get_width())<=radius+.01,"Opaque enlarged hull remains within source radius footprint "+key)
				require(Present.hull_draw_size(def,null)==before,"Legacy/default no-role texture unchanged")
				adjusted+=1;seen[key]=true
			cases+=1
	require(adjusted>0 and seen.has("picket") and seen.has("ghostwing"),"Small source-only models gain visible fitted area")
	print("V26 role hull sizes cases=%d adjusted=%d models=%d failures=%d"%[cases,adjusted,seen.size(),failures]);quit(int(failures>0))
