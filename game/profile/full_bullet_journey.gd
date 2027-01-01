extends RefCounted

## Four-mode private campaign authority: a separate record bucket and
## parent witness for each Bullet campaign. No new Normal unlock path.
const Records := preload("res://profile/full_bullet_records.gd")
const Stage := preload("res://profile/full_bullet_stage.gd")
const Normal := preload("res://profile/normal_campaign_session.gd")
const Fit := preload("res://profile/core_fit_contract.gd")
const Frozen := preload("res://profile/expert_campaign_records.gd")
const Seed := preload("res://combat/core_attempt_seed.gd")
const Scope := preload("res://rc/private_scope.gd")
var _store:Node
var _stage:Stage
var _scene_id:=0
var _parent:Dictionary={}
var _replay_of:=""
var _revision:=0
var _roots:Dictionary={}
var _closed:=false
var _settled:=false
var _frozen:Dictionary={}
var _panel:CanvasLayer

static func campaign(store:Node,mode:String,fit:Dictionary,roots:Dictionary={})->RefCounted:
	var parent:=Records.parent_witness(store,mode)
	if parent.is_empty():return null
	for route in roots:
		if route not in Normal.CHAIN or roots[route] is not String or Seed.derive(roots[route],Records.domain(mode)).is_empty():return null
	return _new_journey(store,mode,0,fit,parent,"",roots)

static func standalone(store:Node,mode:String,route:String,fit:Dictionary,root_id:="")->RefCounted:
	if not Records.unlocked(store,mode,route):return null
	var parent:Dictionary=store.profile[Records.KEY][mode].campaigns.back()
	return _new_journey(store,mode,Normal.CHAIN.find(route),fit,Frozen.deep_freeze(parent.parent),parent.origin.id,{} if root_id.is_empty() else {route:root_id})

static func _new_journey(store:Node,mode:String,index:int,fit:Dictionary,parent:Dictionary,replay_of:String,roots:Dictionary)->RefCounted:
	var origin:Dictionary=Frozen.deep_freeze({"version":Records.VERSION,"id":Crypto.new().generate_random_bytes(16).hex_encode(),"mode":mode,"kind":"campaign" if replay_of.is_empty() else "standalone","qualification":Records.CLASS,"public_eligible":false})
	var stage:=Stage.make(store,mode,index,fit,parent,origin,[],roots.get(Normal.CHAIN[index],"")) as Stage
	if stage==null:return null
	var journey:=new();journey._store=store;journey._parent=parent;journey._stage=stage;journey._roots=roots.duplicate();journey._replay_of=replay_of
	journey._revision=int(store.profile.get(Records.KEY,{}).get(mode,{}).get("revision",0))
	return journey

func origin()->Dictionary:return _stage.origin()
func frozen_record()->Dictionary:return _frozen
func settled()->bool:return _settled
func completed_rows()->Array:return _stage._prior_stages.duplicate()
func _matches(scene:Node)->bool:return not _closed and Scope.integrated_identity(_store) and is_instance_valid(scene) and scene.get_instance_id()==_scene_id and scene._expert_journey==self and scene._expert_foundation==_stage

func _mount(stage:Stage)->Node:
	var fit:Dictionary=stage._entry.fitting
	var scene:=Fit.scene_for(fit).instantiate()
	scene.sector_id=stage.stage_route();scene.encounter=stage.stage_source()
	if not scene.configure_expert_stage_control(_store,stage,fit):scene.free();return null
	scene._expert_journey=self;_stage=stage;_scene_id=scene.get_instance_id()
	return scene

func first_scene()->Node:
	if _closed or _scene_id!=0:return null
	return _mount(_stage)

func next_route(scene:Node)->String:
	if not _matches(scene) or not scene.expert_diagnostic_completed() or _stage.stage_receipt().is_empty() or origin().kind!="campaign" or not _frozen.is_empty():return ""
	var i:=Normal.CHAIN.find(_stage.stage_route())
	return Normal.CHAIN[i+1] if i>=0 and i+1<6 else ""

func next_scene(scene:Node,fit:Dictionary)->Node:
	var route:=next_route(scene)
	if route.is_empty() or not Fit.verify(_store,route,fit,true):return null
	var prior:=_stage.consume_stage(_store,scene,route)
	if prior.is_empty():return null
	var stage:=Stage.make(_store,origin().mode,Normal.CHAIN.find(route),fit,_parent,origin(),prior.stages,_roots.get(route,"")) as Stage
	if stage==null:return null
	return _mount(stage)

func can_retry_combat(scene:Node)->bool:return _matches(scene) and _frozen.is_empty()
func abandon(scene:Node)->void:
	if _matches(scene) and (_frozen.is_empty() or _settled):_closed=true;_stage.abandon()

func on_stage_result(scene:Node,valid:bool)->void:
	if not _matches(scene) or not valid or not _stage.diagnostic_completed(scene,scene._terminal,scene._core_record_probe_context):return
	var route:=next_route(scene)
	if not route.is_empty():
		scene.get_node("%NextSector").text="Continue to %s"%_store.catalog.sectors[route].display_name
		scene.get_node("%NextSector").show();scene.get_node("%NextSector").grab_focus()
		scene._final_score.text=scene.private_result_summary()+"\nContinue the same campaign to save the full run."
		if scene.private_core_ui():scene._private_result_actions()
		return
	if _frozen.is_empty():
		var rows:=completed_rows();rows.append(_stage.stage_receipt())
		if rows.size()!=(6 if origin().kind=="campaign" else 1):return
		_frozen=Frozen.deep_freeze({"version":Records.VERSION,"revision":_revision,"origin":origin(),"qualification":Records.CLASS,"parent":_parent,"replay_of":_replay_of,"stages":rows,"public_eligible":false})
	retry_save(scene)

func retry_save(scene:Node)->void:
	if not _matches(scene) or _frozen.is_empty():return
	var result:Error=_store.bank_full_bullet(_frozen,self)
	scene._victory_saved=result==OK and _settled
	scene.get_node("%SaveRetry").visible=not scene._victory_saved
	scene.get_node("%NextSector").hide();scene.get_node("%RetryButton").hide();scene.get_node("%SectorSelect").hide()
	scene.get_node("%DefeatReturnButton").visible=scene._victory_saved
	scene.get_node("%DefeatReturnButton").text="Back to Campaign"
	scene.get_node("%ResultTitle").text=_stage.diagnostic_label()+(" sector cleared" if Scope.cyclic_active() and origin().kind=="standalone" else " complete")
	scene._final_score.text=scene.private_result_summary()+("\nProgress saved" if scene._victory_saved else "\nSave pending · Retry Save")
	if not scene._victory_saved:scene.get_node("%SaveRetry").grab_focus()
	elif origin().kind=="standalone":
		var i:=Normal.CHAIN.find(_stage.stage_route())+1
		if i<Normal.CHAIN.size() and Records.unlocked(_store,origin().mode,Normal.CHAIN[i]):
			scene.get_node("%NextSector").text="Replay next unlocked sector"
			scene.get_node("%NextSector").show()
	if scene.private_core_ui():scene._private_result_actions()
	if Scope.cyclic_active() and result==ERR_INVALID_DATA and not scene._victory_saved:
		scene._final_score.text=scene.private_result_summary()+"\nResult not saved · Record validation rejected this result."
		var save_action:=scene.get_node("%SaveRetry") as Button
		save_action.tooltip_text="Retry validation and save. This result has not been saved."
		save_action.accessibility_description=save_action.tooltip_text
	if scene._cyclic_result_layout():scene._focus_visible_result_action()

func authorized(store:Node,snapshot:Dictionary)->bool:
	return store==_store and Scope.integrated_identity(store) and not _closed and not _frozen.is_empty() and is_same(snapshot,_frozen) and snapshot.origin==origin() and _stage.stage_receipt()==snapshot.stages.back() and _stage._active

func accepted(store:Node,snapshot:Dictionary)->bool:
	if not authorized(store,snapshot):return false
	var rows:Array=store.profile.get(Records.KEY,{}).get(origin().mode,{}).get("campaigns" if origin().kind=="campaign" else "standalone",[])
	if not rows.has(snapshot):return false
	_settled=true;return true

static func _label(mode:String)->String:return "Expert Bullet Hell" if mode==Records.MODES[1] else "Bullet Hell"

static func _briefing(scene:Node,store:Node,mode:String,route:String,draft:Dictionary,admit:Callable,opener:Button=null,carried_rank:=0)->bool:
	var holder=load("res://profile/expert_journey.gd").new();holder._store=store
	var index:=Normal.CHAIN.find(route)
	var entry:int=Frozen.ENTRIES[index] if mode==Records.MODES[1] else Records.NORMAL_ENTRY[index]
	return holder._build_briefing(scene,route,draft,admit,opener,{"panel":"FullBulletBriefing","label":_label(mode)+" briefing","launch_name":"LaunchFullBulletStage","launch_label":"Launch "+_label(mode)+" sector","entry":maxi(entry,carried_rank),"cap":(30 if mode==Records.MODES[1] else 20) if bool(store.get_meta("starfall_rc2_paced_expert",false)) else (15 if mode==Records.MODES[1] else 10)})

static func open_saved_campaign(scene:Node,store:Node,mode:String,opener:Button)->bool:
	if Records.parent_witness(store,mode).is_empty():return false
	return _briefing(scene,store,mode,Fit.ROUTE,Fit.current_draft(store),func(fit:Dictionary):
		var j:=campaign(store,mode,fit)
		if j==null:return null
		if Scope.cyclic_active():
			var next:Node=j.first_scene()
			if next!=null:
				store.set_meta("rc2_return_page","campaign");store.set_meta("rc2_return_focus","ExpertBulletHellCampaign" if mode==Records.MODES[1] else "BulletHellCampaign")
			return next
		store.set_meta("rc2_return_page","campaign");store.set_meta("rc2_return_focus",String(opener.name))
		return j.first_scene(),opener)

static func open_saved_replay(scene:Node,store:Node,mode:String,route:String,opener:Button)->bool:
	if not Records.unlocked(store,mode,route):return false
	return _briefing(scene,store,mode,route,Fit.current_draft(store),func(fit:Dictionary):
		var j:=standalone(store,mode,route,fit)
		if j==null:return null
		store.set_meta("rc2_return_page","campaign");store.set_meta("rc2_return_focus",String(opener.name))
		return j.first_scene(),opener)

static func offer_after_parent(scene:Node,store:Node,mode:String)->Button:
	if not Scope.integrated_store(store) or not scene._victory_saved or Records.parent_witness(store,mode).is_empty():return null
	var parent:=scene.get_node("%RetryButton").get_parent()
	var name:="StartExpertBulletBriefing" if mode==Records.MODES[1] else "StartBulletHellBriefing"
	if parent.has_node(name):return parent.get_node(name)
	var button:=Button.new();button.name=name;button.text="Start "+_label(mode)+" campaign";parent.add_child(button)
	button.pressed.connect(func():open_saved_campaign(scene,store,mode,button))
	return button

func show_next_briefing(scene:Node)->bool:
	var route:=next_route(scene)
	var replay:bool=_matches(scene) and _settled and origin().kind=="standalone"
	if replay:
		var i:=Normal.CHAIN.find(_stage.stage_route())+1
		if i<Normal.CHAIN.size() and Records.unlocked(_store,origin().mode,Normal.CHAIN[i]):route=Normal.CHAIN[i]
	if route.is_empty():return false
	var fit:Dictionary=_stage._entry.fitting
	var draft:Dictionary={"gear":fit.gear.duplicate(true),"style":fit.style,"choices":fit.choices.duplicate(true),"secondary_path":fit.secondary_path,"utility_path":fit.utility_path}
	return _briefing(scene,_store,origin().mode,route,draft,func(next_fit:Dictionary):
		if not replay:return next_scene(scene,next_fit)
		var j:=standalone(_store,origin().mode,route,next_fit)
		if j==null:return null
		var next:Node=j.first_scene()
		if next!=null and Scope.cyclic_active():
			_store.set_meta("rc2_return_page","campaign");_store.set_meta("rc2_return_focus",origin().mode.to_pascal_case()+"Replay"+route.to_pascal_case())
		return next,scene.get_node("%NextSector"),0 if replay or not _stage.rank_carry_enabled() else int(_stage.stage_receipt().get("rank_carry",{}).get("end",0)))
