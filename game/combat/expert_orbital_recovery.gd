extends "res://combat/orbital_recovery_pilot.gd"

## X08 exact-source cap15 profile. The original C04 tokens retain their
## canonical IDs and finite source slots; two new physical kill tokens
## are mapped to independently priced extra packets.
const Library := preload("res://combat/pressure/expert_orbital_library.gd")
const ID := "expert_orbital_x08_recovery_v1"
const ENTRY := 8
const EXPECTED := 11
const EXPERT_ANCHORS := [Vector2i(0,800),Vector2i(102,875),Vector2i(170,925),Vector2i(358,1050),Vector2i(419,1100)]
const EXTRA_SLOTS := [
	[&"expert.orbital.flank.rook",9,&"x08_flank_rook",370,245.0,false],
	[&"expert.orbital.escape.rook",10,&"x08_cross_rook",406,550.0,false],
]
var _expert_right:=false
var _all_slots:Array=[]


static func validated_profile(manifest:Dictionary)->RefCounted:
	if not Library.verify(manifest) or manifest.total_q!=419 or manifest.receipts[9].start_q!=358 or manifest.receipts[9].end_q!=394 or manifest.receipts[10].start_q!=394 or manifest.receipts[10].end_q!=419:return null
	var opportunities:Array[Dictionary]=[]
	for slot in SLOTS+EXTRA_SLOTS:
		if not manifest.encounter.waves[slot[1]].spawns.any(func(spawn):return spawn.id==slot[2]):return null
		opportunities.append({"id":slot[0],"source":slot[2],"branch":&"expert_orbital_fixed","progress_quarters":slot[3]})
	return Profile.create(Profile.VERSION,15,EXPERT_ANCHORS,opportunities)


func _init(manifest:Dictionary,loot_seed:int)->void:
	var profile:=validated_profile(manifest) as Profile
	assert(profile!=null,"Named exact Expert recovery profile only")
	_all_slots=SLOTS+EXTRA_SLOTS
	_right_first=manifest.normal_choice=="right_first"
	_expert_right=manifest.choice=="right_first"
	_evaluator=Drop.new(profile,loot_seed,Drop.BASE)


func _lane(slot:Array)->float:
	if slot[1]>=9:return 720.0-float(slot[4]) if _expert_right else float(slot[4])
	return super._lane(slot)


func enemy_killed(wave:int,source:StringName,position:Vector2)->void:
	for slot in _all_slots:
		if slot[1]==wave and slot[2]==source:
			var lane:=_lane(slot)
			_queue(slot,&"kill",Vector2(clampf(position.x,lane-LANE_DRIFT,lane+LANE_DRIFT),FALL_Y))


func wave_cleared(wave:int,pickup_range:PickupRange)->void:
	pickup_range.expire_adaptive_offers(wave,&"wave_clear")
	for slot in _all_slots:
		if slot[1]==wave and slot[5]:_queue(slot,&"clear",Vector2(_lane(slot),FALL_Y))


func settle(run:State,pickup_range:PickupRange,current_wave:int)->void:
	if not run.is_alive():pickup_range.expire_adaptive_offers(Library.LAST_ORDINARY_WAVE,&"fatal")
	var ids:=_queued.keys()
	ids.sort_custom(func(a:StringName,b:StringName):return String(a)<String(b))
	for id:StringName in ids:
		var candidate:Dictionary=_queued[id]
		var result:=_evaluator.evaluate(id,run.primary_tier,int(pickup_range.has_adaptive_offer()),run.is_alive(),current_wave<=Library.LAST_ORDINARY_WAVE)
		if result.outcome==Drop.Outcome.DUPLICATE:continue
		var event:=result.duplicate()
		event.merge({"id":id,"proof":candidate.proof,"position":candidate.position,"source_wave":candidate.wave,"offer_wave":current_wave})
		trace.append(event)
		if result.outcome==Drop.Outcome.OFFERED:pickup_range.add_adaptive_offer(id,candidate.position,current_wave)
	_queued.clear()
