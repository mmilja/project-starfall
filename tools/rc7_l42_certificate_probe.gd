extends SceneTree
# Candidate preparation, not a production authority. Authenticate real campaign
# manifest and prove each physical source before producing a seed-bank receipt.
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Recipe:=preload("res://combat/strategy/campaign_strategy_recipe.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
const Evidence:=preload("res://profile/strategy_source_evidence.gd")
const Plan:=preload("res://combat/strategy/cyclic_source_plan.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Cycle:=preload("res://combat/strategy/cyclic_flight.gd")
const Rewards:=preload("res://combat/core_sector_rewards.gd")
func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=3:quit(2);return
	var route:=args[0]
	var mode:=StringName(args[1])
	var root:=args[2]
	var seed:=Seed.derive(root,mode)
	if seed.is_empty():quit(2);return
	var expert:=mode in [Seed.EXPERT,Seed.EXPERT_BULLET_CAMPAIGN]
	var dense:=mode in [Seed.BULLET_CAMPAIGN,Seed.EXPERT_BULLET_CAMPAIGN]
	var enemy:="%016x"%seed.enemy
	var base:=Density.compile(route,enemy,expert,expert,false,false,20) if dense else Dynamic.compile(route,enemy,"r38_expert" if expert else Dynamic.NormalRecipes[route],false,false,20)
	var campaign:=Recipe.compile(base,seed)
	if not Recipe.verify(campaign,base,seed):
		printerr("Banking source failed ",campaign.get("reason","unknown"));quit(1);return
	var rewards:={}
	if mode==Seed.NORMAL:
		var b:=Rewards.bind(route,campaign.encounter,[],campaign.get("demo_specs",[]).any(func(s):return s.module==&"sweep_disc"),campaign.get("demo_specs",[]).any(func(s):return s.module==&"signal_dart"))
		if not b.ok:printerr("Reward source failed ",b);quit(1);return
		rewards=b.rows
	var catalog:=Catalog.new(campaign.encounter)
	for wave in campaign.encounter.waves:
		if wave.terminal_encounter!=null:continue
		var required:WaveClear=catalog.clears[wave.clear_id]
		for actor in wave.spawns:
			if rewards.get(wave.id,{}).has(actor.id) and Cycle.completion(wave,actor,actor.id in required.required_carriers)!=Cycle.completion(wave,actor,true):
				printerr("Reward ownership affects cyclic source ",wave.id," ",actor.id);quit(1);return
	var result:=Plan.build_route(campaign,rewards)
	if not result.ok:printerr("Candidate source failed ",result.failures);quit(1);return
	var periods:={}
	for wave in result.certified:periods[wave]=result.certified[wave].proof.periods
	# During exact release CI, the generated bank is present. Exercise the
	# shipped runtime admission against the very same compiled source and
	# each ownership extreme; never accept altered signatures.
	if ResourceLoader.exists("res://rc/rc7_cyclic_seed_bank.gd"):
		var bank=load("res://rc/rc7_cyclic_seed_bank.gd")
		var actual:Dictionary=bank.admit(campaign,rewards)
		var empty:Dictionary=bank.admit(campaign,{})
		var changed:Dictionary=campaign.duplicate()
		changed.source_signature="0".repeat(64)
		if actual.get("periods",{})!=periods or empty.get("periods",{})!=periods or not bank.admit(changed,rewards).is_empty():
			printerr("Shipped runtime seed admission mismatch");quit(1);return
		print("RC7 L42 runtime admission and rejection verified")
	print("RC7 L42 CYCLIC BANK "+JSON.stringify({"route":route,"director":mode,"root":root,"source_signature":campaign.source_signature,"total_q":campaign.total_q,"version":Plan.VERSION,"periods":periods,"unchanged":result.unchanged}))
	print("RC7 L42 CYCLIC BANK CERTIFIED")
	quit()
