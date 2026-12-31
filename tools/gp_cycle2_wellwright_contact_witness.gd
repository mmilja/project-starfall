extends "v09_wellwright_smoke.gd"
const State:=preload("res://combat/run_state.gd")

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(0,true)
	for rate in [1,2]:
		for lens_index in [0,1]:
			# Keep ordinary .55s grace and exercise the existing .35s
			# comparison fixture, shorter than an actual .5s pulse.
			for grace in [.55,.35]:
				var enc:=source(false)
				enc.waves[0].spawns[0].firing_rate_multiplier=rate
				var scene:=load("res://combat/c01_survival_fixture.tscn").instantiate() as Sortie
				scene.encounter=enc;scene.fixture_hazards=false;scene.fixture_results=true;scene.preserve_curved_fixture=false
				root.add_child(scene);await quiet(scene)
				var d:=scene._waves
				check(d.validation_errors.is_empty(),"Admitted Wellwright at rate "+str(rate))
				check(d.enable_cyclic_flight_fixture(),"Cyclic actual fixture")
				scene.run.configure_rules(State.Rules.CORE_V1,State.TerminalTie.FATAL_CONTACT,3,grace)
				for i in 3:scene.run.collect_pickup(State.Pickup.SHIELD)
				var lens:=Pattern.lens(enc.routes[0].position_at(3.0),34.0,lens_index)
				scene._ship.position=Vector2(lens.x,864);scene._previous_ship_position=scene._ship.position
				var physical:=[];var accepted:=[];var seen:={}
				var hit:=func(row:Dictionary):accepted.append({"time":scene.run.elapsed_time,"row":row.duplicate()})
				scene.run.core_damage_accepted.connect(hit)
				for tick in range(1,2701):
					scene._physics_process(STEP)
					for pulse in d.mines:
						if pulse.field_pulse_index!=lens_index or not pulse.active or seen.has(pulse.threat_source.committed_at):continue
						if absf(scene._ship.position.x-pulse.origin.x)>24.0:continue
						seen[pulse.threat_source.committed_at]=true
						physical.append({"time":scene.run.elapsed_time,"cycle":d.live_enemies[0].cycle_index,"source":pulse.threat_source.authored_id,"serial":pulse.threat_source.instance_serial,"pulse":pulse.field_pulse_index,"committed":pulse.threat_source.committed_at})
					if physical.size()>=3:break
				check(physical.size()==3 and d.validation_errors.is_empty(),"Actual distinct pulse clock witnesses")
				var ids:=accepted.map(func(row):return row.row.id)
				check(accepted.size()==3 and ids[0]==StringName("well:0:wellwright_01:%d"%lens_index) and ids[0]!=ids[1] and ids[1]!=ids[2] and ids[0]!=ids[2] and scene.run.primary_tier==3 and scene.run.passive_shields==0,"Each distinct pulse spends one shield; first lens receipt retained")
				for row in accepted:
					check(row.row.absorbed and row.row.before==3 and row.row.after==3,"Ordinary rank and shield rules preserved")
				print("GP WELLWRIGHT "+JSON.stringify({"rate":rate,"lens":lens_index,"grace":grace,"physical":physical,"accepted":accepted,"rank":scene.run.primary_tier,"shield":scene.run.passive_shields,"errors":d.validation_errors}))
				scene.run.core_damage_accepted.disconnect(hit)
				await close_scene(scene)
	print("GP WELLWRIGHT WITNESS failures=",failures)
	quit(int(failures>0))
