extends "c29r_horizon_qualification_smoke.gd"
const Backdrop := preload("res://rc/sector_backdrop.gd")
const Lab := preload("res://rc/test_lab.gd")
const Scope := preload("res://rc/private_scope.gd")

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	check(Scope.editor_requested(),"Private source scope")
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var store:=Lab.fresh()
	if store==null:quit(1);return
	var before:Dictionary=store.profile.duplicate(true)
	var names:={}
	var rows:=0
	var peak:=0.0
	for route in Session.CHAIN:
		var scene:=Lab.mount(store,"Normal",route,9,Fit.current_draft(store)) as Sortie
		if scene==null:quit(1);return
		root.add_child(scene)
		scene.set_physics_process(false);scene._ship.set_physics_process(false)
		var layer:=scene._core_backdrop
		var art:Texture2D=scene.get_node("Backdrop/Planet").texture
		check(layer!=null and layer.get_parent()==scene.get_node("Backdrop") and scene.get_node("Backdrop").z_index<0,"Actual decorative background behind combat")
		check(art==Backdrop.texture_for(route) and not names.has(art.resource_path),"Distinct actual sector texture")
		names[art.resource_path]=true
		var bitmap:=art.get_image()
		check(bitmap!=null and bitmap.get_size()==Vector2i(720,960),"Actual imported art dimensions")
		if bitmap!=null:
			for y in range(0,960,12):
				for x in range(0,720,12):
					var c:=bitmap.get_pixel(x,y)
					peak=maxf(peak,maxf(c.r,maxf(c.g,c.b)))
			check(peak<=.36,"Subdued artwork below gameplay cue colors")
		var ship:=scene._ship.position
		var field:=scene.field_rect
		var seed:Dictionary=scene.qualification_attempt().seed.duplicate(true)
		var ledger:=scene._waves.budget.events().duplicate(true)
		for low in [false,true]:
			var settings:Dictionary=untouched.settings.duplicate(true)
			settings["Background Motion"]=not low
			settings["Gameplay Effects"]="Low" if low else "Standard"
			settings["Background Brightness"]=50 if low else 100
			scene._apply_scenery(settings)
			layer.compose(0.0,settings)
			var start:=layer.particle_position(1)
			var orbital_start: Vector2 = Vector2(layer.orbital_truss_offset(0),layer.orbital_truss_offset(1))
			var colony_start: Vector2 = Vector2(layer.colony_conveyor_offset(0),layer.colony_conveyor_offset(1))
			var crimson_start: Vector2 = Vector2(layer.crimson_filament_offset(0),layer.crimson_filament_offset(1))
			var hive_start: Vector2 = Vector2(layer.hive_rib_offset(0),layer.hive_rib_offset(1))
			var horizon_start: Vector2 = Vector2(layer.horizon_echo_offset(0),layer.horizon_echo_offset(1))
			var fleet_start: Vector2 = Vector2(layer.armada_fleet_offset(0),layer.armada_fleet_offset(1))
			layer.compose(12.0,settings)
			check((start==layer.particle_position(1))==low and layer.density==(24 if low else 48),"Actual low/static and standard parallax")
			if route==Session.CHAIN[0]:
				var delta := Vector2(layer.orbital_truss_offset(0),layer.orbital_truss_offset(1))-orbital_start
				check(delta==Vector2.ZERO if low else delta.y>delta.x and delta.x>0.0,"Orbital truss layers move at distinct speeds, static with motion off")
			if route==Session.CHAIN[1]:
				var delta := Vector2(layer.colony_conveyor_offset(0),layer.colony_conveyor_offset(1))-colony_start
				check(delta==Vector2.ZERO if low else delta.y>delta.x and delta.x>0.0,"Colony machinery respects static and depth settings")
			if route==Session.CHAIN[2]:
				var delta := Vector2(layer.crimson_filament_offset(0),layer.crimson_filament_offset(1))-crimson_start
				check(delta==Vector2.ZERO if low else delta.y>delta.x and delta.x>0.0,"Crimson nebulosity respects static and depth settings")
			if route==Session.CHAIN[3]:
				var delta := Vector2(layer.hive_rib_offset(0),layer.hive_rib_offset(1))-hive_start
				check(delta==Vector2.ZERO if low else delta.y>delta.x and delta.x>0.0,"Hive shell respects static and depth settings")
			if route==Session.CHAIN[4]:
				var delta := Vector2(layer.horizon_echo_offset(0),layer.horizon_echo_offset(1))-horizon_start
				check(delta==Vector2.ZERO if low else delta.y>delta.x and delta.x>0.0,"Horizon lensing bands respect static and depth settings")
			if route==Session.CHAIN[5]:
				var delta := Vector2(layer.armada_fleet_offset(0),layer.armada_fleet_offset(1))-fleet_start
				check(delta==Vector2.ZERO if low else delta.y>delta.x and delta.x>0.0,"Armada fleets respect static and depth settings")
			check(is_equal_approx(scene.get_node("Backdrop/Planet").modulate.r,.5 if low else 1.0),"Actual background brightness")
			check(scene._ship.position==ship and scene.field_rect==field and scene._waves.budget.events()==ledger and scene.qualification_attempt().seed==seed,"No gameplay or RNG state change from scenery")
			rows+=1
		scene.queue_free();await process_frame
	check(store.profile==before and live.profile==untouched and names.size()==6,"Private backgrounds no profile mutation")
	print("R11 actual six sector backdrops and static/moving parity rows=%d peak=%.3f failures=%d"%[rows,peak,failures])
	store.free();quit(int(failures>0))
