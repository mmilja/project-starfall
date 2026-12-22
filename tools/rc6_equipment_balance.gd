extends "e17r_selected_fit_smoke.gd"

const Burst := preload("res://shared/missile_burst_profile.gd")
const Disc := preload("res://shared/sweep_disc_profile.gd")
const Rack := preload("res://shared/warden_rack_rank_profile.gd")
const Relay := preload("res://shared/relay_pod_rank_profile.gd")
const Rail := preload("res://shared/rail_capacitor_profile.gd")
const Interceptor := preload("res://shared/interceptor_rank_profile.gd")
const Dart := preload("res://shared/signal_dart_rank_profile.gd")
const Anchor := preload("res://shared/anchor_shot_profile.gd")
const N03_PROFILE := "user://c16-probe/rc6-equipment.save"
const SINGLE_CHARGE := ["rail_capacitor", "warden_missile_rack", "interceptor_pod", "sweep_disc"]
var rows := 0

func clean(value: Variant) -> Variant:
	if value is float and is_inf(value):
		return "instant" if value > 0 else "negative_infinity"
	if value is Dictionary:
		var result := {}
		for k in value: result[String(k)] = clean(value[k])
		return result
	if value is Array:
		var result := []
		for v in value: result.append(clean(v))
		return result
	return value

func row(kind: String, module: String, path: String, rank: int, metric: Dictionary) -> void:
	rows += 1
	print("N03 row ", JSON.stringify({"id":"%s/%s/%s/%d" % [kind,module,path,rank], "kind":kind,"module":module,"path":path,"rank":rank,"metric":clean(metric)}))

func secondary_snapshot(module: String, path: String, rank: int) -> Dictionary:
	var branch := Fit.secondary_enum(path)
	var shorthand := &"stock" if path == "Stock" else StringName(path)
	var data: Dictionary = {}
	match module:
		"missile_burst": data = {"volley":Burst.volley(branch,rank),"payload":Burst.PAYLOAD,"shots":3,"damage_ceiling":9}
		"sweep_disc":
			data = Disc.snapshot(shorthand,rank).duplicate()
			data.merge({"payload":Sortie.MISSILE_DAMAGE,"damage_ceiling":"one contact per eligible target; terminates on boss"})
		"warden_missile_rack": data = Rack.rank(branch,rank).merged({"damage_ceiling":3})
		"relay_pod": data = Relay.rank(branch,rank).merged({"damage_ceiling":9})
		"rail_capacitor":
			data = Rail.profile(shorthand,rank).duplicate()
			data.merge({"payload":Sortie.MISSILE_DAMAGE,"damage_ceiling_ordinary":6,"damage_ceiling_boss":3,"arrival_400px_seconds":data.lead+400.0/data.speed})
		"interceptor_pod":
			data = Interceptor.rank(branch,rank)
			data["half_angle_degrees"] = rad_to_deg(data.half_angle)
			data["damage_ceiling"] = 0
		"signal_dart": data = Dart.rank(branch,rank).merged({"bonus_ceiling":3})
		"anchor_shot":
			data = Anchor.profile(shorthand,rank).duplicate()
			data["damage_ceiling"] = Sortie.AnchorLine.DAMAGE
	check(not data.is_empty(), "Secondary snapshot exists: " + module)
	data["charge_capacity"] = 1 if module in SINGLE_CHARGE else Run.MAX_MISSILE_CHARGES
	data["active_ledger_path"] = path != "Stock"
	return data

func utility_row(module: String, path: String, rank: int, utility: Utility) -> void:
	var speed := 1.25 if module == Utility.ENGINE and path == "Stock" else 1.0
	var metric := {"active_ledger_path":path != "Stock","steering_transit":speed,"steering_firing":speed,
		"primary_width":1.0,"heading_right_degrees":0.0,"weapon_reach":0.0,"shield_reach":0.0,"ammo_reach":0.0,"score_reach":0.0,
		"weapon_fall_px_s":200.0,"ammo_fall_px_s":200.0,"shield_capacity":3}
	if path != "Stock":
		check(utility.rank == rank, "Authoritative utility row rank")
		metric.merge({"steering_transit":utility.steering(false),"steering_firing":utility.steering(true),"primary_width":utility.primary_width(),
			"heading_right_degrees":rad_to_deg(utility.moving_heading(1.0)),"weapon_reach":utility.reach_bonus(Run.Pickup.WEAPON),
			"shield_reach":utility.reach_bonus(Run.Pickup.SHIELD),"ammo_reach":utility.reach_bonus(Run.Pickup.MISSILE),"score_reach":utility.reach_bonus(Run.Pickup.SCORE),
			"weapon_fall_px_s":utility.fall_speed(Run.Pickup.WEAPON,200.0),"ammo_fall_px_s":utility.fall_speed(Run.Pickup.MISSILE,200.0)},true)
		if module == Utility.Induction.ID:
			metric["travel_by_stock_secondary"] = {}
			for secondary in Utility.Induction.COMPATIBLE:
				metric.travel_by_stock_secondary[secondary] = utility.secondary_travel(secondary)
	metric["weapon_fall_500px_seconds"] = 500.0 / metric.weapon_fall_px_s
	metric["ammo_fall_500px_seconds"] = 500.0 / metric.ammo_fall_px_s
	row("utility_profile",module,path,rank,metric)

func verify() -> void:
	for module in Fit.Modules.SLOT_MODULES.secondary:
		for path in Fit.PATHS:
			for rank in range(1,6):
				row("secondary_profile",module,path,rank,secondary_snapshot(module,path,rank))
	for module in Fit.Modules.SLOT_MODULES.utility:
		for path in Fit.UTILITY_PATHS[module]:
			var utility := Utility.new()
			if path == "Stock":
				utility_row(module,path,1,utility)
				continue
			check(utility.configure(module,path),"Admitted utility path")
			var state := Run.new()
			utility_row(module,path,1,utility)
			for wave in Utility.WAVE_PROOFS:
				utility.wing_clear(wave)
				check(utility.settle(state),"Unique wing proof")
				utility_row(module,path,utility.rank,utility)
			for wave in Utility.PRIORITY_PROOFS:
				utility.priority_defeat(wave,Utility.PRIORITY_PROOFS[wave],true)
				check(utility.settle(state),"Unique priority proof")
				utility_row(module,path,utility.rank,utility)
	check(rows == 197,"Exact source profile count")
	var live := root.get_node("LocalProfile")
	var untouched: Dictionary = live.profile.duplicate(true)
	var store := fresh(N03_PROFILE)
	var owned: Dictionary = store.profile.duplicate(true)
	owned.owned_modules.append_array(Fit.Modules.RECOVERIES)
	check(store.save_profile(owned) == OK and store.load_profile() == OK,"Isolated ownership for controlled bolt cluster")
	var stable: Dictionary = store.profile.duplicate(true)
	for path in Fit.PATHS:
		for rank in [1,5]:
			var scene := mount(store,draft(store,"pulse_cannon","interceptor_pod","standard_shield",path,"Stock"))
			if scene == null: quit(1);return
			if rank == 5: earn(scene)
			check(scene._ledger.rank() == rank,"Actual selected Interceptor proof rank")
			var origin := scene.to_local(scene._muzzle.global_position)
			scene._bolts.clear()
			var identities := []
			for offset in [Vector2(0,-195),Vector2(30,-185),Vector2(-113,-55),Vector2(113,-55),Vector2(-16,-70)]:
				scene._launch_terminal_bolt(origin+offset,Vector2.DOWN)
				identities.append(scene._bolts.back().serial)
			scene._launch_heavy(origin+Vector2(12,-102))
			var heavy_serial: int = scene._bolts.back().serial
			var charge := scene.run.missile_charges
			secondary_input(scene,false)
			scene._physics_process(STEP)
			var remains: Array = scene._bolts.map(func(bolt): return bolt.serial)
			var removed := []
			for i in identities.size():
				if identities[i] not in remains: removed.append(i)
			var expected := [0,1,4] if rank == 5 and path == "A" else ([2,3,4] if rank == 5 and path == "B" else [4])
			check(removed == expected and heavy_serial in remains and scene.run.missile_charges == charge-1,"Actual named cluster and one paid charge: %s/%d" % [path,rank])
			row("paid_intercept_cluster","interceptor_pod",path,rank,{"removed_indices":removed,"removed_count":removed.size(),"heavy_preserved":heavy_serial in remains,"spent":charge-scene.run.missile_charges,"shieldable_initial":5})
			await dispose(scene)
	check(store.profile == stable and live.profile == untouched,"No live or isolated ownership mutation")
	store.free()
	check(rows == 203,"Complete evidence row count")
	print("N03 complete rows=%d failures=%d" % [rows,failures])
	quit(int(failures > 0))
