extends "c29r_horizon_qualification_smoke.gd"
const Present := preload("res://combat/enemy_presentation.gd")
const Lab := preload("res://rc/test_lab.gd")
const Scope := preload("res://rc/private_scope.gd")
const ModelDef := preload("res://combat/encounters/enemy_definition.gd")
const ModelPacing := preload("res://combat/pressure/hardening_pacing.gd")

func verify() -> void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	check(Scope.editor_requested(),"Private editor scope")
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var store:=Lab.fresh()
	if store==null:quit(1);return
	var before:Dictionary=store.profile.duplicate(true)
	var signatures:={}
	for key in Present.ROLE_KEYS+["coordinator","escort","lens"]:
		var shape:=Present.fitting(key)
		check(shape.size()>=3 and not signatures.has(str(shape)),"Distinct role fitting "+key)
		for point in shape:check(absf(point.x)<=0.5 and absf(point.y)<=0.5,"Role art inside authored footprint")
		signatures[str(shape)]=true
	var hulls := {}
	for role in Present.PRIMARY_ROLE_KEYS+Present.SUPPORT_ROLE_KEYS:
		var texture := Present.role_hull_by_key(role)
		check(texture!=null and texture.get_size()==Vector2(100,100), "Ceramic role texture has the canonical footprint")
		if texture != null:
			check(texture.resource_path.ends_with("/ceramic/"+role+".png"), "Default Core role chooses Ceramic art: "+role)
			var baseline_image := Image.new()
			var base_path: String = "res://rc/art/enemy_roles/"+str(role)+".svg"
			var has_baseline := baseline_image.load_svg_from_string(FileAccess.get_file_as_string(base_path)) == OK
			var art_image := texture.get_image()
			check(has_baseline and art_image != null and art_image.detect_alpha() != Image.ALPHA_NONE, "Canonical visual proof exists: "+role)
			if has_baseline and art_image != null:
				check(alpha_box(baseline_image).encloses(alpha_box(art_image)), "Visible ship stays inside RC5 bounds: "+role)
		hulls[role]=texture
	check(hulls.size()==18, "All eighteen original role hulls resolve without a geometric placeholder")
	# A materialized definition ID is not a model identity. A copied and
	# renamed TARGET must retain its actual authored hull and source fact.
	var model:=ModelDef.new();model.id=&"generated_packet_actor"
	var historical:=ModelPacing.signature(model)
	for key in [&"coordinator",&"escort",&"lens"]:
		model.model_id=key
		var copied:=model.duplicate(false) as EnemyDefinition
		copied.id=&"different_packet_actor"
		check(Present.role_key(copied)==String(key) and Present.role_hull(copied)==hulls[String(key)],"Explicit TARGET model survives copying and renaming")
		check(ModelPacing.signature(model)!=historical,"Explicit model participates in source signature")
	model.model_id=&"rook"
	check(not model.model_compatible(),"Incompatible model cannot impersonate another behavior")
	# The exact authored direction determines a bounded entrance arrow;
	# Low and Reduced Flash use the same steady luminance.
	for direction in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN, Vector2(1,1).normalized()]:
		var origin := Vector2(100,100)
		var points := Present.arrival_arrow(origin, direction)
		check(points.size()==3 and points[1]==origin and absf((origin-points[0]).dot(direction)-7.0)<.001 and absf((origin-points[2]).dot(direction)-7.0)<.001 and absf((points[0]-points[2]).length()-10.0)<.001,"Compact arrow points toward the scheduled route, not a closed danger shape")
	check(Present.arrival_strength(.1,{"Gameplay Effects":"Low"})==Present.arrival_strength(.6,{"Gameplay Effects":"Low"}) and Present.arrival_strength(.1,{"Reduced flash":true})==Present.arrival_strength(.6,{"Gameplay Effects":"Low"}),"Low and reduced entry guide use the same steady brightness")
	check(Present.arrival_strength(.1,{"High contrast":true})==Present.arrival_strength(.6,{"High contrast":true,"Gameplay Effects":"Low"}),"High Contrast retains steady entry signal")
	check(Present.arrival_strength(.1,{})>Present.arrival_strength(.6,{}),"Standard entry grows only in brightness, not timing")
	check(is_equal_approx(Present.arrival_strength(Present.ARRIVAL_LEAD,{}),.42) and is_equal_approx(Present.arrival_strength(0.0,{}),.53),"Standard arrival floor and original peak")
	check(is_equal_approx(Present.arrival_strength(.35,{"Gameplay Effects":"Low"}),.48) and is_equal_approx(Present.arrival_strength(.35,{"Reduced flash":true}),.48) and is_equal_approx(Present.arrival_strength(.35,{"High contrast":true}),.68),"Original static accessibility brightness retained")
	var total_cues:=0
	var actual_arrivals:=0
	var hidden:=0
	var observed:={}
	var rows:=0
	for mode in ["Normal","Expert","Bullet Hell"]:
		for route in (Session.CHAIN if mode!="Bullet Hell" else [Fit.ARMADA]):
			var scene:=Lab.mount(store,mode,route,9,Fit.current_draft(store)) as Sortie
			if scene==null:check(false,"Actual route mount");quit(1);return
			root.add_child(scene)
			scene.set_physics_process(false);scene._ship.set_physics_process(false)
			var director:=scene._waves
			var pending:={}
			var witnessed:={}
			var fire:=scene.control_action(&"primary_fire")
			for tick in 960:
				if not scene.run.is_alive() or scene._terminal!=null:break
				var wave:=director.wave_index
				var cues:=Present.arrivals(director)
				for cue in cues:
					check(cue.lead>0.0 and cue.lead<=Present.ARRIVAL_LEAD and not director._ambushes.has(cue.id),"Only actual nonambush scheduled arrival")
					var key:="%d:%s"%[wave,cue.id]
					if not pending.has(key):
						pending[key]=cue;total_cues+=1
				for enemy in director.live_enemies:
					var key:="%d:%s"%[wave,enemy.spawn.id]
					var art:=Present.role_key(enemy.definition)
					observed[art]=true
					if hulls.has(art):
						check(Present.role_hull(enemy.definition)==hulls[art], "Actual runtime class uses its exact original hull")
					check(enemy.radius==enemy.definition.radius and enemy.position.is_finite(),"Actual body unchanged")
					if enemy.ambush!=null and enemy.visibility<1.0:
						hidden+=1
						check(not cues.any(func(c):return c.id==enemy.spawn.id),"Hidden ambush still hidden")
					if pending.has(key) and not witnessed.has(key):
						check(pending[key].origin==enemy.route.points[0],"Cue at exact real mirrored route origin")
						var expected_direction:=Vector2.DOWN
						if enemy.route.points.size()>1 and not enemy.route.points[1].is_equal_approx(enemy.route.points[0]):
							expected_direction=enemy.route.points[0].direction_to(enemy.route.points[1])
						check(pending[key].direction.is_equal_approx(expected_direction),"Actual cue direction matches the same mirrored route segment")
						witnessed[key]=true;actual_arrivals+=1
				var target:=360.0
				for enemy in director.live_enemies:
					if director.can_damage(enemy) and enemy.visibility>=1.0:target=enemy.position.x;break
				target=curve_safe_target(scene,target)
				steer(scene,target,false)
				Input.action_press(fire)
				scene._physics_process(STEP)
			for action in [fire,&"steer_left",&"steer_right"]:Input.action_release(action)
			check(director.validation_errors.is_empty() and not director.budget.failed,"Actual route budget unchanged")
			rows+=1
			scene.queue_free();await process_frame
	check(total_cues>0 and actual_arrivals>0 and hidden>0 and observed.size()>=5,"Actual arrivals and hidden ambush witnessed")
	check(store.profile==before and live.profile==untouched and not FileAccess.file_exists(store.save_path),"No lab or real profile banking")
	print("R10 actual Core role art, arrivals and ambush rows=%d cues=%d arrivals=%d hidden=%d roles=%d failures=%d"%[rows,total_cues,actual_arrivals,hidden,observed.size(),failures])
	store.free();quit(int(failures>0))


# Ignore subpixel antialias fringe; measure the actual silhouette.
func alpha_box(image: Image) -> Rect2i:
	var result := Rect2i()
	for y in range(image.get_height()):
		for x in range(image.get_width()):
			if image.get_pixel(x,y).a <= 0.15: continue
			var pixel := Rect2i(x,y,1,1)
			result = result.merge(pixel) if result.has_area() else pixel
	return result
