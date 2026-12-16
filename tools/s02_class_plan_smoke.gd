extends SceneTree
const Plan := preload("res://combat/strategy/class_action_plan.gd")
const Runtime := preload("res://combat/strategy/class_plan_instance.gd")
const Registry := preload("res://combat/strategy/wave_plan_registry.gd")
const Enemy := preload("res://combat/encounters/enemy_definition.gd")
const Director := preload("res://combat/wave_director.gd")
const Threats := preload("res://combat/enemy_threats.gd")
const Source := preload("res://combat/threat_source.gd")
const Seed := preload("res://combat/core_attempt_seed.gd")

var failures := 0
var valid_roles := 0
var rejects := 0
var actual_commits := 0
var actual_cancels := 0
var support_commits := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr(label)

func action(effect: StringName, ticks: Array = [1,1,1,1,1,1,1], recipients: Array = []) -> Dictionary:
	return {"id": &"first", "effect":effect, "tell": &"existing_cue", "ticks":ticks, "recipients":recipients, "tail_ticks":1}

func plan(role: Enemy.Behavior, a: Dictionary) -> Plan:
	var out := Plan.new()
	out.id = &"class_plan"
	out.behavior = role
	out.branches = [{"id": &"base", "actions":[a]}]
	return out

func reject(p: Plan, label: String, members: Array = [&"actor", &"other"]) -> void:
	check(p.admit(&"actor", members).is_empty(),label)
	rejects += 1

func validate_contract() -> void:
	for role in Plan.EFFECTS:
		var effect: StringName = Plan.EFFECTS[role][0]
		var recipients := [&"other"] if effect in Plan.LOCAL_MEMBERS else []
		var p := plan(role, action(effect,[1,1,1,1,1,1,1],recipients))
		var admitted := p.admit(&"actor",[&"actor",&"other"])
		check(not admitted.is_empty() and admitted.is_read_only() and admitted.branches.is_read_only(), "Role " + str(role))
		valid_roles += 1
		var nested: Dictionary = admitted.branches[0].actions[0]
		check(nested.is_read_only() and nested.ticks.is_read_only() and nested.recipients.is_read_only(), "Deep frozen plan")
		p.branches[0].actions[0].ticks[0] = 100
		check(nested.ticks[0] == 1, "Authoring mutation does not alter admitted plan")
	var cases := [
		[&"effect", &"unknown"], [&"id", &""], [&"tell", &""], [&"ticks", [1,1,1,1,0,1,1]],
		[&"ticks", [1,1,1,1,1,1]], [&"ticks", [1,1,1,1,1.0,1,1]], [&"ticks", [21600,1,1,1,1,1,1]],
		[&"recipients", [&"other"]], [&"tail_ticks",-1], [&"tail_ticks",Plan.MAX_TICKS+1], [&"extra",true]
	]
	for item in cases:
		var a := action(&"volley")
		a[String(item[0])] = item[1]
		reject(plan(Enemy.Behavior.ROOK,a),"Malformed action " + str(item))
	var p := plan(Enemy.Behavior.RELAY, action(&"protect"))
	reject(p,"Support needs declared recipient")
	p = plan(Enemy.Behavior.RELAY,action(&"protect",[1,1,1,1,1,1,1],[&"actor"]))
	reject(p,"No self recipient")
	p = plan(Enemy.Behavior.RELAY,action(&"protect",[1,1,1,1,1,1,1],[&"other",&"other"]))
	reject(p,"No repeated recipient")
	p = plan(Enemy.Behavior.RELAY,action(&"protect",[1,1,1,1,1,1,1],[&"outside"]))
	reject(p,"No outside wave recipient")
	p = plan(Enemy.Behavior.ROOK,action(&"volley"))
	p.branches.append(p.branches[0].duplicate(true))
	reject(p,"No duplicate branch")
	p = plan(Enemy.Behavior.ROOK,action(&"volley"))
	p.branches[0].actions.append(p.branches[0].actions[0].duplicate(true))
	reject(p,"No duplicate action")
	p = plan(Enemy.Behavior.ROOK,action(&"volley"))
	reject(p,"No duplicate source IDs",[&"actor",&"actor"])
	reject(p,"Missing owner slot",[&"other"])
	p.branches[0]["unknown"] = true
	reject(p,"Strict branch schema")
	var roots := {}
	for i in 64:
		var seed := Seed.derive("%032x"%(2800+i),Seed.NORMAL)
		var before: int = seed.loot
		var a := Plan.select_index(seed,&"orbital",&"wave",&"actor",&"plan",3)
		check(a == Plan.select_index(seed,&"orbital",&"wave",&"actor",&"plan",3) and seed.loot == before and Seed.reproduce(seed) == seed, "Repeatable independent choice")
		roots[a] = true
	check(roots.size() == 3 and Plan.select_index({},&"orbital",&"wave",&"actor",&"plan",3) == -1, "Fresh roots choose distinct finite branches")

func actual_rook() -> void:
	var encounter: CombatEncounter = load("res://combat/encounters/opening_waves.tres")
	var director := Director.new(encounter)
	var threats := Threats.new()
	var state := [null,null,-1,null]
	var phases: Array[StringName] = []
	var witness: Array[Dictionary] = []
	var seed := Seed.derive("%032x"%2900,Seed.NORMAL)
	threats.lane_fired.connect(func(at: Vector2):
		var source := threats.emitting_source
		if state[1] == null or source == null or source.instance_serial != state[0].serial: return
		var instance: Runtime = state[1]
		check(instance.phase() == &"commit" and source.launch_anchor == at,"Actual Rook commit matches plan window and muzzle")
		check(instance.confirm(&"first",source),"Accept matching actual source signal")
		check(not instance.confirm(&"first",source),"Reject duplicate actual commitment")
		actual_commits += 1
		witness.append(instance.commitments()[0]))
	director.reset()
	for frame in range(1,1800):
		var t:=frame/60.0
		director.advance(t)
		for actor in director.live_enemies.duplicate():
			if actor.definition.behavior != Enemy.Behavior.ROOK and director.can_damage(actor):
				director.damage(actor,actor.health)
		if state[0] == null:
			for actor in director.live_enemies:
				if actor.definition.behavior != Enemy.Behavior.ROOK: continue
				var due := roundi((actor.next_attack_at-actor.started_at)*60.0)
				if due <= 38: continue
				var a := action(&"volley",[1,1,due-38,36,2,2,1])
				var p := plan(Enemy.Behavior.ROOK,a)
				var registry := Registry.new(&"orbital_defense",encounter.waves[director.wave_index],seed)
				var instance: Runtime = registry.attach(p,actor)
				check(instance != null and registry.attach(p,actor) == null, "Exactly one plan for real source serial")
				check(registry.attach(plan(Enemy.Behavior.NEEDLE,action(&"dive")),actor) == null, "Wrong class rejected")
				if instance == null: return
				instance.phase_entered.connect(func(event): phases.append(event.phase))
				instance.canceled.connect(func(_event): actual_cancels += 1)
				state[0]=actor;state[1]=instance;state[2]=-1;state[3]=registry
				break
		if state[0] != null:
			var instance: Runtime = state[1]
			state[2] += 1
			check(instance.tick(state[2],state[0]),"Consecutive actor-local ticks")
			if instance.phase() == &"telegraph":
				var wrong := Source.new(Source.Kind.ENEMY_MUZZLE,&"wrong",state[0].serial,Vector2.ZERO,t)
				check(not instance.confirm(&"first",wrong),"No early or wrong source commit")
		threats.advance(director.live_enemies,t,Vector2(360,864),Vector2(360,864))
		if not witness.is_empty():
			var instance: Runtime = state[1]
			var committed_record: Dictionary = witness[0]
			check(phases == [&"enter",&"orient",&"ready",&"telegraph",&"commit"],"Actual local phase order")
			state[3].close()
			check(instance.is_finished() and instance.commitments() == [committed_record] and committed_record.is_read_only(),"Closing wave preserves committed source record")
			check(threats.emitting_source == null,"No leaked live source")
			# New registration attempts on the same actor have a distinct local
			# unit-test registry, with no authority in the closed registry.
			check(state[3].get_instance(state[0].serial) == null and state[3].attach(plan(Enemy.Behavior.ROOK,action(&"volley")),state[0]) == null,"Old registry detached and permanently closed")
			break
		director.resolve_clear()
	check(witness.size() == 1,"One actual Rook source witnessed")

func actual_protection() -> void:
	var source: CombatEncounter = load("res://combat/encounters/opening_waves.tres")
	var selected := source.waves.filter(func(w): return w.id == &"relay_formation")
	if selected.size() != 1:check(false,"Authored Relay wave exists");return
	# Use the actual authored packet/actors and real protection rule,
	# isolated from unrelated gates and terminal authority in this fixture.
	var fixture := source.duplicate(false) as CombatEncounter
	fixture.waves = [selected[0]]
	fixture.requires_terminal = false
	var director := Director.new(fixture)
	check(director.validation_errors.is_empty(),"Actual Relay source fixture")
	var seed := Seed.derive("%032x"%3000,Seed.NORMAL)
	var registry := Registry.new(&"orbital_defense",selected[0],seed)
	var actor: Director.LiveEnemy
	var instance: Runtime
	var tick := -1
	director.reset()
	for f in 1000:
		director.advance(f/60.0)
		if actor == null:
			for live in director.live_enemies:
				if live.definition.behavior != Enemy.Behavior.RELAY:continue
				actor = live
				var due := roundi(actor.spawn.protection_starts_at_seconds*60.0)
				var a := action(&"protect",[1,1,due-38,36,2,2,1],actor.spawn.protected_spawn_ids)
				instance = registry.attach(plan(Enemy.Behavior.RELAY,a),actor)
				if instance == null:check(false,"Actual Relay plan bound");return
				break
		if instance == null:continue
		tick += 1
		check(instance.tick(tick,actor),"Actual Relay consecutive phase")
		if instance.phase() == &"commit":
			if not instance.confirm_protection(&"first",director):continue
			check(instance.commitments()[0].source_kind == &"protection_fact" and instance.commitments()[0].recipients == actor.spawn.protected_spawn_ids,"Real protected members, not fake projectile")
			check(not instance.confirm_protection(&"first",director),"No repeated support fact")
			support_commits += 1
			registry.close()
			check(instance.commitments().size() == 1,"Support commitment survives wave registry closure")
			break
	check(support_commits == 1,"One actual Relay protection witness")

func unit_lifecycle() -> void:
	var definition := Enemy.new()
	definition.id = &"rook"
	definition.behavior = Enemy.Behavior.ROOK
	var spawn := SpawnEvent.new()
	spawn.id = &"actor"
	var route := FlightRoute.new()
	route.points = PackedVector2Array([Vector2(10,10),Vector2(10,30)])
	route.travel_seconds = 1.0
	var actor := Director.LiveEnemy.new(1,spawn,definition,route,false,0.0)
	var seed := Seed.derive("%032x"%1,Seed.NORMAL)
	var p := plan(Enemy.Behavior.ROOK,action(&"volley"))
	var runtime: Runtime = Runtime.bind(p,actor,&"orbital",&"wave",[&"actor"],seed)
	check(runtime != null,"Bound unit instance")
	if runtime == null: return
	for i in 5:check(runtime.tick(i,actor),"Exact phase tick")
	var old_source := Source.new(Source.Kind.ENEMY_MUZZLE,actor.spawn.id,actor.serial,Vector2.ZERO,0.0)
	check(not runtime.confirm(&"first",old_source),"Reject stale event")
	var invalid := Source.new(Source.Kind.PRACTICE_EMITTER,actor.spawn.id,actor.serial,Vector2(10,20),4.0/60.0)
	check(not runtime.confirm(&"first",invalid),"Wrong source kind rejected")
	var source := Source.new(Source.Kind.ENEMY_MUZZLE,actor.spawn.id,actor.serial,Vector2(10,20),4.0/60.0)
	check(runtime.confirm(&"first",source),"Unit matching source")
	source.launch_anchor = Vector2(0,0)
	check(runtime.commitments()[0].launch_anchor == Vector2(10,20),"Source snapshot immutable")
	for i in range(5,8):check(runtime.tick(i,actor),"Finite recovery and exit")
	check(runtime.is_finished() and runtime.commitments().size() == 1 and not runtime.tick(8,actor),"Finite finished plan")
	runtime = Runtime.bind(p,actor,&"orbital",&"wave",[&"actor"],seed)
	check(runtime.tick(0,actor) and not runtime.tick(2,actor) and runtime.is_finished(),"Skipped clock fails closed")
	runtime = Runtime.bind(p,actor,&"orbital",&"wave",[&"actor"],seed)
	for i in 5:check(runtime.tick(i,actor),"Unconfirmed window entered")
	check(not runtime.tick(5,actor) and runtime.is_finished() and runtime.commitments().is_empty(),"No commit invented by clock")
	runtime = Runtime.bind(p,actor,&"orbital",&"wave",[&"actor"],seed)
	actor.visibility = 0.0
	for i in 3:check(runtime.tick(i,actor),"Hidden source before tell")
	check(not runtime.tick(3,actor) and runtime.is_finished() and runtime.commitments().is_empty(),"No hidden tell/commit")
	actor.visibility = 1.0
	runtime = Runtime.bind(p,actor,&"orbital",&"wave",[&"actor"],seed)
	check(runtime.tick(0,actor),"Begin actor")
	actor.health = 0
	check(not runtime.tick(1,actor) and runtime.is_finished(),"Precommit death cancels finite plan")

func _initialize() -> void:
	validate_contract()
	unit_lifecycle()
	actual_rook()
	actual_protection()
	check(valid_roles == 15 and actual_commits == 1 and actual_cancels == 1 and support_commits == 1,"Actual contract results")
	print("S02 finite class plan roles=%d rejected=%d real_commits=%d real_cancels=%d support_commits=%d failures=%d" % [valid_roles,rejects,actual_commits,actual_cancels,support_commits,failures])
	quit(int(failures > 0))
