extends SceneTree
const Codec:=preload("res://rc/certified_source_graph.gd")
const Sig:=preload("res://combat/pressure/hardening_pacing.gd")
class FastSig:
	const MAX_STATIC_SCHEMAS:=64
	static var _static_property_schemas:Dictionary={}
	static func _live_property_names(value:Resource)->Array[StringName]:
		var names:Array[StringName]=[]
		for property in value.get_property_list():
			if (int(property.usage)&PROPERTY_USAGE_SCRIPT_VARIABLE)!=0:names.append(property.name)
		return names

	static func _property_names(value:Resource,allow_schema:bool)->Array[StringName]:
		var script:Script=value.get_script()
		if not allow_schema or value.get_class()!="Resource" or script==null or not script.resource_path.begins_with("res://combat/encounters/"):return _live_property_names(value)
		if _static_property_schemas.has(script):return _static_property_schemas[script]
		var names:=_live_property_names(value)
		if value.has_method("_get_property_list") or value.has_method("_validate_property"):return names
		var declared:Array[StringName]=[]
		for property in script.get_script_property_list():
			if (int(property.usage)&PROPERTY_USAGE_SCRIPT_VARIABLE)!=0:declared.append(property.name)
		if names==declared and _static_property_schemas.size()<MAX_STATIC_SCHEMAS:
			names.make_read_only()
			_static_property_schemas[script]=names
		return names

	# Fixed plain Resource leaves: exact scripts and complete ordered property
	# schemas, never an identity-based value cache. All field reads are current.
	# Primitive typed arrays still pass through the original recursive snapshot;
	# every other resource (including subclasses and changed schemas) uses the
	# generic path. The historical/editor reference path remains unchanged.
	const SPAWN_EVENT_SCRIPT := preload("res://combat/encounters/spawn_event.gd")
	const SPAWN_EVENT_FIELDS := [
		&"id",&"at_seconds",&"enemy_id",&"route_id",&"reward_id",&"jammed_intent",
		&"jammer_source_id",&"attack_at_seconds",&"dive_seconds",&"protection_starts_at_seconds",&"protection_seconds",&"protected_spawn_ids",
		&"attack_interval_seconds",&"core_open_seconds",&"controlled_attack_id",&"escort_id",&"repair_fraction",&"repair_range",
		&"mine_fuse",&"mine_duration",&"mine_width",&"broadside_lanes",&"starting_damage",&"plate_normals",
		&"plate_hold_seconds",&"plate_recovery_seconds",&"plate_phase_seconds",&"reinforcement_ids",&"field_shield_seconds",&"convoy_deployment",
		&"demonstration_module",&"demo_rail_panel_for",&"expert_defense_cycles",&"rook_cadence_multiplier",&"firing_rate_multiplier",&"firing_interval_scale",
	]
	const FLIGHT_ROUTE_SCRIPT := preload("res://combat/encounters/flight_route.gd")
	const FLIGHT_ROUTE_FIELDS := [
		&"id",&"points",&"travel_seconds",&"exits_on_completion",
	]
	const ENCOUNTER_REWARD_SCRIPT := preload("res://combat/encounters/encounter_reward.gd")
	const ENCOUNTER_REWARD_FIELDS := [
		&"id",&"kind",&"unlock_id",&"unlock_name",&"drops_pickup_with_recovery",
	]
	const WAVE_CLEAR_SCRIPT := preload("res://combat/encounters/wave_clear.gd")
	const WAVE_CLEAR_FIELDS := [
		&"id",&"required_carriers",
	]
	const TIMED_DROP_SCRIPT := preload("res://combat/encounters/timed_drop.gd")
	const TIMED_DROP_FIELDS := [
		&"at_seconds",&"reward_id",&"position",
	]
	const AMBUSH_EVENT_SCRIPT := preload("res://combat/encounters/ambush_event.gd")
	const AMBUSH_EVENT_FIELDS := [
		&"spawn_id",&"side",&"reveal_start",&"reveal_end",&"first_attack",
	]
	const CONDUCTOR_GROUP_SCRIPT := preload("res://combat/encounters/conductor_group.gd")
	const CONDUCTOR_GROUP_FIELDS := [
		&"coordinator",&"escorts",&"first_cue",&"lead",&"rest",&"withdraw_on_coordinator_loss",
		&"finite_exit_withdrawal",&"firing_rate_multiplier",&"firing_interval_scale",
	]
	const TETHER_SWEEP_SCRIPT := preload("res://combat/encounters/tether_sweep.gd")
	const TETHER_SWEEP_FIELDS := [
		&"id",&"owner_id",&"anchor_id",&"warning_at",&"warning_seconds",&"active_seconds",
		&"from_x",&"to_x",&"top",&"bottom",&"width",&"escape_x",
		&"cadence_parent_id",
	]
	const ESCORT_RELEASE_SCRIPT := preload("res://combat/encounters/escort_release.gd")
	const ESCORT_RELEASE_FIELDS := [
		&"id",&"owner_id",&"escort_id",&"warning_at",&"release_at",
	]

	const ENEMY_SCRIPT:=preload("res://combat/encounters/enemy_definition.gd")
	const ENEMY_FIELDS:=[&"id",&"model_id",&"health",&"radius",&"behavior",&"picket_aim_slope",&"sprite",&"sprite_size"]
	const ENCOUNTER_SCRIPT:=preload("res://combat/encounters/combat_encounter.gd")
	const ENCOUNTER_FIELDS:=[&"id",&"enemies",&"routes",&"rewards",&"clear_conditions",&"requires_terminal",&"waves",&"timed_drops"]
	const WAVE_SCRIPT:=preload("res://combat/encounters/wave_definition.gd")
	const WAVE_FIELDS:=[&"id",&"curves",&"tethers",&"escort_releases",&"groups",&"ambushes",&"drops",&"rails",&"terminal_encounter",&"spawns",&"minimum_survival_seconds",&"clear_id",&"clear_reward_id",&"clear_reward_position"]
	const RAIL_SCRIPT:=preload("res://combat/encounters/rail_pulse.gd")
	const RAIL_FIELDS:=[&"attack_id",&"left",&"right",&"warning_at",&"warning_seconds",&"active_seconds",&"escape_x",&"debris_passage",&"cadence_parent_id",&"cadence_charge_seconds"]
	const CURVE_SCRIPT:=preload("res://combat/encounters/curve_event.gd")
	const CURVE_FIELDS:=[&"attack_id",&"warning_at",&"lead",&"additional_mirrors",&"mirrored",&"emitter",&"physical_origin",&"cadence_repeat",&"cadence_parent_id"]

	static func _static_leaf_facts(value:Resource,script:Script)->Dictionary:
		match script:
			ENEMY_SCRIPT:
				if _property_names(value,true)==ENEMY_FIELDS:
					var obj:EnemyDefinition=value
					var result:Dictionary={"script":script.resource_path,&"id":obj.id,&"health":obj.health,&"radius":obj.radius,&"behavior":obj.behavior,&"sprite":_facts(obj.sprite,true),&"sprite_size":obj.sprite_size}
					if not obj.model_id.is_empty():result[&"model_id"]=obj.model_id
					if obj.picket_aim_slope!=0.0:result[&"picket_aim_slope"]=obj.picket_aim_slope
					return result
			ENCOUNTER_SCRIPT:
				if _property_names(value,true)==ENCOUNTER_FIELDS:
					var obj:CombatEncounter=value
					var result:Dictionary={"script":script.resource_path,&"id":obj.id,&"enemies":_facts(obj.enemies,true),&"routes":_facts(obj.routes,true),&"rewards":_facts(obj.rewards,true),&"clear_conditions":_facts(obj.clear_conditions,true),&"requires_terminal":obj.requires_terminal,&"waves":_facts(obj.waves,true),&"timed_drops":_facts(obj.timed_drops,true)}
					return result
			WAVE_SCRIPT:
				if _property_names(value,true)==WAVE_FIELDS:
					var obj:WaveDefinition=value
					var result:Dictionary={"script":script.resource_path,&"id":obj.id,&"curves":_facts(obj.curves,true),&"tethers":_facts(obj.tethers,true),&"escort_releases":_facts(obj.escort_releases,true),&"groups":_facts(obj.groups,true),&"ambushes":_facts(obj.ambushes,true),&"drops":_facts(obj.drops,true),&"rails":_facts(obj.rails,true),&"terminal_encounter":_facts(obj.terminal_encounter,true),&"spawns":_facts(obj.spawns,true),&"minimum_survival_seconds":obj.minimum_survival_seconds,&"clear_id":obj.clear_id,&"clear_reward_id":obj.clear_reward_id,&"clear_reward_position":obj.clear_reward_position}
					return result
			RAIL_SCRIPT:
				if _property_names(value,true)==RAIL_FIELDS:
					var obj:WaveDefinition.Rail=value
					var result:Dictionary={"script":script.resource_path,&"attack_id":obj.attack_id,&"left":obj.left,&"right":obj.right,&"warning_at":obj.warning_at,&"warning_seconds":obj.warning_seconds,&"active_seconds":obj.active_seconds,&"escape_x":obj.escape_x,&"debris_passage":obj.debris_passage}
					if not obj.cadence_parent_id.is_empty():result[&"cadence_parent_id"]=obj.cadence_parent_id
					if obj.cadence_charge_seconds!=0.0:result[&"cadence_charge_seconds"]=obj.cadence_charge_seconds
					return result
			CURVE_SCRIPT:
				if _property_names(value,true)==CURVE_FIELDS:
					var obj:WaveDefinition.CurveEvent=value
					var result:Dictionary={"script":script.resource_path,&"attack_id":obj.attack_id,&"warning_at":obj.warning_at,&"lead":obj.lead,&"additional_mirrors":_facts(obj.additional_mirrors,true),&"mirrored":obj.mirrored,&"emitter":obj.emitter,&"physical_origin":obj.physical_origin}
					if obj.cadence_repeat:result[&"cadence_repeat"]=obj.cadence_repeat
					if not obj.cadence_parent_id.is_empty():result[&"cadence_parent_id"]=obj.cadence_parent_id
					return result
			SPAWN_EVENT_SCRIPT:
				if _property_names(value,true)==SPAWN_EVENT_FIELDS:
					var obj:SpawnEvent=value
					var result:Dictionary={
						"script":script.resource_path,
						&"id":obj.id,
						&"at_seconds":obj.at_seconds,
						&"enemy_id":obj.enemy_id,
						&"route_id":obj.route_id,
						&"reward_id":obj.reward_id,
						&"jammed_intent":obj.jammed_intent,
						&"jammer_source_id":obj.jammer_source_id,
						&"attack_at_seconds":obj.attack_at_seconds,
						&"dive_seconds":obj.dive_seconds,
						&"protection_starts_at_seconds":obj.protection_starts_at_seconds,
						&"protection_seconds":obj.protection_seconds,
						&"protected_spawn_ids":_facts(obj.protected_spawn_ids,true),
						&"attack_interval_seconds":obj.attack_interval_seconds,
						&"core_open_seconds":obj.core_open_seconds,
						&"controlled_attack_id":obj.controlled_attack_id,
						&"escort_id":obj.escort_id,
						&"repair_fraction":obj.repair_fraction,
						&"repair_range":obj.repair_range,
						&"mine_fuse":obj.mine_fuse,
						&"mine_duration":obj.mine_duration,
						&"mine_width":obj.mine_width,
						&"broadside_lanes":obj.broadside_lanes,
						&"starting_damage":obj.starting_damage,
						&"plate_normals":obj.plate_normals,
						&"plate_hold_seconds":obj.plate_hold_seconds,
						&"plate_recovery_seconds":obj.plate_recovery_seconds,
						&"plate_phase_seconds":obj.plate_phase_seconds,
						&"reinforcement_ids":_facts(obj.reinforcement_ids,true),
						&"field_shield_seconds":obj.field_shield_seconds,
						&"convoy_deployment":obj.convoy_deployment,
						&"demonstration_module":obj.demonstration_module,
						&"demo_rail_panel_for":obj.demo_rail_panel_for,
						&"expert_defense_cycles":obj.expert_defense_cycles,
						&"rook_cadence_multiplier":obj.rook_cadence_multiplier
					}
					if obj.firing_rate_multiplier!=1:result[&"firing_rate_multiplier"]=obj.firing_rate_multiplier
					if obj.firing_interval_scale!=1.0:result[&"firing_interval_scale"]=obj.firing_interval_scale
					return result
			FLIGHT_ROUTE_SCRIPT:
				if _property_names(value,true)==FLIGHT_ROUTE_FIELDS:
					var obj:FlightRoute=value
					var result:Dictionary={
						"script":script.resource_path,
						&"id":obj.id,
						&"points":obj.points,
						&"travel_seconds":obj.travel_seconds,
						&"exits_on_completion":obj.exits_on_completion
					}
					return result
			ENCOUNTER_REWARD_SCRIPT:
				if _property_names(value,true)==ENCOUNTER_REWARD_FIELDS:
					var obj:EncounterReward=value
					var result:Dictionary={
						"script":script.resource_path,
						&"id":obj.id,
						&"kind":obj.kind,
						&"unlock_id":obj.unlock_id,
						&"unlock_name":obj.unlock_name,
						&"drops_pickup_with_recovery":obj.drops_pickup_with_recovery
					}
					return result
			WAVE_CLEAR_SCRIPT:
				if _property_names(value,true)==WAVE_CLEAR_FIELDS:
					var obj:WaveClear=value
					var result:Dictionary={
						"script":script.resource_path,
						&"id":obj.id,
						&"required_carriers":_facts(obj.required_carriers,true)
					}
					return result
			TIMED_DROP_SCRIPT:
				if _property_names(value,true)==TIMED_DROP_FIELDS:
					var obj:TimedDrop=value
					var result:Dictionary={
						"script":script.resource_path,
						&"at_seconds":obj.at_seconds,
						&"reward_id":obj.reward_id,
						&"position":obj.position
					}
					return result
			AMBUSH_EVENT_SCRIPT:
				if _property_names(value,true)==AMBUSH_EVENT_FIELDS:
					var obj:AmbushEvent=value
					var result:Dictionary={
						"script":script.resource_path,
						&"spawn_id":obj.spawn_id,
						&"side":obj.side,
						&"reveal_start":obj.reveal_start,
						&"reveal_end":obj.reveal_end,
						&"first_attack":obj.first_attack
					}
					return result
			CONDUCTOR_GROUP_SCRIPT:
				if _property_names(value,true)==CONDUCTOR_GROUP_FIELDS:
					var obj:ConductorGroup=value
					var result:Dictionary={
						"script":script.resource_path,
						&"coordinator":obj.coordinator,
						&"escorts":_facts(obj.escorts,true),
						&"first_cue":obj.first_cue,
						&"lead":obj.lead,
						&"rest":obj.rest,
						&"withdraw_on_coordinator_loss":_facts(obj.withdraw_on_coordinator_loss,true),
						&"finite_exit_withdrawal":obj.finite_exit_withdrawal
					}
					if obj.firing_rate_multiplier!=1:result[&"firing_rate_multiplier"]=obj.firing_rate_multiplier
					if obj.firing_interval_scale!=1.0:result[&"firing_interval_scale"]=obj.firing_interval_scale
					return result
			TETHER_SWEEP_SCRIPT:
				if _property_names(value,true)==TETHER_SWEEP_FIELDS:
					var obj:TetherSweep=value
					var result:Dictionary={
						"script":script.resource_path,
						&"id":obj.id,
						&"owner_id":obj.owner_id,
						&"anchor_id":obj.anchor_id,
						&"warning_at":obj.warning_at,
						&"warning_seconds":obj.warning_seconds,
						&"active_seconds":obj.active_seconds,
						&"from_x":obj.from_x,
						&"to_x":obj.to_x,
						&"top":obj.top,
						&"bottom":obj.bottom,
						&"width":obj.width,
						&"escape_x":obj.escape_x
					}
					if not obj.cadence_parent_id.is_empty():result[&"cadence_parent_id"]=obj.cadence_parent_id
					return result
			ESCORT_RELEASE_SCRIPT:
				if _property_names(value,true)==ESCORT_RELEASE_FIELDS:
					var obj:EscortRelease=value
					var result:Dictionary={
						"script":script.resource_path,
						&"id":obj.id,
						&"owner_id":obj.owner_id,
						&"escort_id":obj.escort_id,
						&"warning_at":obj.warning_at,
						&"release_at":obj.release_at
					}
					return result
		return {}

	static func signature(value:Variant)->String:
		var allow_schema:=OS.has_feature("starfall_rc7_l42_cyclic") and not OS.has_feature("editor")
		return JSON.stringify(_facts(value,allow_schema),"",true).sha256_text()
	static func _facts(value:Variant,allow_schema:=false)->Variant:
		if value is Resource:
			if value.get_script()==null:return {"resource_path":value.resource_path,"class":value.get_class()}
			if allow_schema and value.get_class()=="Resource":
				var leaf:=_static_leaf_facts(value,value.get_script())
				if not leaf.is_empty():return leaf
			var result:Dictionary={"script":value.get_script().resource_path}
			for property_name in _property_names(value,allow_schema):
				# The exact old resource facts remain unchanged for unannotated
				# historical definitions. Explicit model identity is authenticated.
				# Most script variables are ordinary fields. Dispatch by exact field
				# name before checking the resource class; keep the same default
				# exclusions, recursive values and serialized property keys.
				match property_name:
					&"model_id":
						if value is EnemyDefinition and value.model_id.is_empty():continue
					&"picket_aim_slope":
						if value is EnemyDefinition and value.picket_aim_slope==0.0:continue
					&"cadence_repeat":
						if value is WaveDefinition.CurveEvent and not value.cadence_repeat:continue
					&"cadence_parent_id":
						if (value is WaveDefinition.CurveEvent or value is WaveDefinition.Rail or value is TetherSweep) and value.cadence_parent_id.is_empty():continue
					&"cadence_charge_seconds":
						if value is WaveDefinition.Rail and value.cadence_charge_seconds==0:continue
					&"firing_rate_multiplier":
						if (value is SpawnEvent or value is ConductorGroup) and value.firing_rate_multiplier==1:continue
					&"firing_interval_scale":
						if (value is SpawnEvent or value is ConductorGroup) and value.firing_interval_scale==1.0:continue
				result[property_name]=_facts(value.get(property_name),allow_schema)
			return result
		if value is Array:
			var rows:Array=[]
			for row in value:rows.append(_facts(row,allow_schema))
			return rows
		if value is Dictionary:
			var rows:Dictionary={}
			for key in value:rows[key]=_facts(value[key],allow_schema)
			return rows
		return value

func _initialize()->void:call_deferred("measure")
func measure()->void:
	var args:=OS.get_cmdline_user_args()
	if not OS.has_feature("starfall_rc7_l42_cyclic"):printerr("Exact PCK required");quit(1);return
	for obj:Resource in [EnemyDefinition.new(),CombatEncounter.new(),WaveDefinition.new(),WaveDefinition.Rail.new(),WaveDefinition.CurveEvent.new()]:
		if FastSig._static_leaf_facts(obj,obj.get_script()).is_empty() or JSON.stringify(FastSig._facts(obj,true),"",true)!=JSON.stringify(Sig._facts(obj,false),"",true):printerr("EXACT SCHEMA FAIL ",obj.get_script().resource_path);quit(1);return
	var count:=0
	for line in FileAccess.get_file_as_string(args[0]).split("\n"):
		if not line.begins_with("CERTIFIED ROW "):continue
		var row:Dictionary=JSON.parse_string(line.substr(14));var data:=FileAccess.get_file_as_bytes(String(args[1]).path_join(row.file))
		var codec:=Codec.new();var graph:Dictionary=codec.decode(data,row.sha256);codec=null
		if graph.is_empty():printerr("Decode failed ",row.root);quit(1);return
		var oracle:=JSON.stringify(Sig._facts(graph,false),"",true)
		if oracle.sha256_text()!=row.manifest_signature or JSON.stringify(Sig._facts(graph,true),"",true)!=oracle or JSON.stringify(FastSig._facts(graph,true),"",true)!=oracle:printerr("Exact facts mismatch ",row.root);quit(1);return
		var timings:Array=[]
		for variant in [false,true,true,false,true,false,false,true]:
			var t:=Time.get_ticks_usec()
			var digest:String=JSON.stringify(FastSig._facts(graph,true),"",true).sha256_text() if variant else JSON.stringify(Sig._facts(graph,true),"",true).sha256_text()
			var elapsed:=Time.get_ticks_usec()-t
			if digest!=row.manifest_signature:printerr("Signature mismatch ",row.root);quit(1);return
			timings.append([variant,elapsed])
		count+=1
		print("SIG MATCHED ",JSON.stringify({"root":row.root,"director":row.director,"canonical_bytes":oracle.to_utf8_buffer().size(),"timings":timings}))
	print("SIG DONE count=",count);quit(int(count!=8))
