extends RefCounted

const Normal:=preload("res://profile/normal_campaign_session.gd")
const Mode:=preload("res://profile/core_mode_records.gd")
const Fit:=preload("res://profile/core_fit_contract.gd")
const Probe:=preload("res://profile/bullet_pressure_session.gd")
const Records:=preload("res://profile/bullet_hell_records.gd")
const Frozen:=preload("res://profile/expert_campaign_records.gd")

var _store:Node
var _stage:Probe
var _scene_id:=0
var _revision:=0
var _closed:=false
var _settled:=false
var _frozen:Dictionary={}
var _panel:CanvasLayer
var _scale_override:=0

static func start(store:Node,normal:RefCounted,fit:Dictionary,root_id:="")->RefCounted:
	if normal==null or not Normal.isolated(store):return null
	return _from_witness(store,normal.attest_live_completion(store),fit,root_id)

static func _from_witness(store:Node,witness:Dictionary,fit:Dictionary,root_id:String)->RefCounted:
	var stage:=Probe.from_witness(store,witness,fit,2,root_id,true) as Probe
	if stage==null:return null
	var journey:=new();journey._store=store;journey._stage=stage;journey._revision=int(store.profile.get(Records.KEY,{}).get("revision",0))
	return journey

static func replay(store:Node,fit:Dictionary,root_id:="")->RefCounted:
	if not Normal.isolated(store):return null
	var records:Dictionary=store.profile.get(Records.KEY,{})
	if not Records.valid(records,store.profile,store):return null
	return _from_witness(store,records.runs.back().normal_witness,fit,root_id)


static func from_saved_normal(store:Node,fit:Dictionary)->RefCounted:
	if not preload("res://rc/private_scope.gd").campaign_store(store) or not Mode.private_live_candidate_completed(store):return null
	return _from_witness(store,Frozen.deep_freeze(store.profile[Mode.KEY].internal_completion),fit,"")

static func open_saved_campaign(scene:Node,store:Node,opener:Button)->bool:
	if not preload("res://rc/private_scope.gd").campaign_store(store) or not Mode.private_live_candidate_completed(store):return false
	var holder:=new();holder._store=store
	holder._briefing(scene,Fit.current_draft(store),func(fit:Dictionary):
		var journey:=from_saved_normal(store,fit)
		if journey!=null:
			store.set_meta("rc2_return_page","campaign");store.set_meta("rc2_return_focus",String(opener.name))
		return journey,opener)
	return true

func first_scene()->Node:
	if _closed or _scene_id!=0 or _stage==null:return null
	var fit:Dictionary=_stage._entry.fitting
	var scene:=Fit.scene_for(fit).instantiate()
	scene.sector_id=Fit.ARMADA;scene.encounter=_stage.stage_source()
	if not scene.configure_expert_stage_control(_store,_stage,fit):scene.free();return null
	scene._expert_journey=self;_scene_id=scene.get_instance_id()
	return scene

func origin()->Dictionary:return _stage.origin()
func frozen_record()->Dictionary:return _frozen
func settled()->bool:return _settled
func _matches(scene:Node)->bool:return not _closed and Normal.isolated(_store) and is_instance_valid(scene) and scene.get_instance_id()==_scene_id and scene._expert_journey==self and scene._expert_foundation==_stage
func can_retry_combat(scene:Node)->bool:return _matches(scene) and _frozen.is_empty()
func abandon(scene:Node)->void:
	if _matches(scene) and (_frozen.is_empty() or _settled):_closed=true;_stage.abandon()
func show_next_briefing(_scene:Node)->bool:return false

func on_stage_result(scene:Node,valid:bool)->void:
	if not _matches(scene) or not valid or not _stage.diagnostic_completed(scene,scene._terminal,scene._core_record_probe_context):return
	if _frozen.is_empty():
		var row:=_stage.stage_receipt().duplicate(true);row.revision=_revision
		_frozen=Frozen.deep_freeze(row)
	retry_save(scene)

func retry_save(scene:Node)->void:
	if not _matches(scene) or _frozen.is_empty():return
	var result:Error=_store.bank_bullet_hell(_frozen,self)
	scene._victory_saved=result==OK and _settled
	scene.get_node("%SaveRetry").visible=not scene._victory_saved
	scene.get_node("%NextSector").hide();scene.get_node("%RetryButton").hide()
	scene.get_node("%DefeatReturnButton").visible=scene._victory_saved
	scene.get_node("%SectorSelect").visible=scene._victory_saved
	scene._final_score.text=("Private Bullet Hell · Exact record banked" if scene._victory_saved else "Exact result pending · Retry Save only")+"\n196q settled · %.1fs · Tier %d · %d unshielded contacts"%[scene.run.elapsed_time,scene.run.primary_tier,scene.run.core_unshielded_contacts]
	if scene.private_core_ui():
		scene.get_node("%ResultTitle").text = "Bullet Hell cleared"
		scene.get_node("%ResultTitle").add_theme_color_override("font_color", Color("9be7e2"))
		scene._final_score.text = scene.private_result_summary() + ("\nProgress saved" if scene._victory_saved else "\nSave pending · Retry Save")
		scene.get_node("%SectorSelect").hide()
		scene.get_node("%DefeatReturnButton").text = "Return to Campaign"
	if scene._victory_saved:_offer_replay(scene)
	else:scene.get_node("%SaveRetry").grab_focus()

func authorized(store:Node,snapshot:Dictionary)->bool:
	if store!=_store or not Normal.isolated(store) or _closed or _frozen.is_empty() or not is_same(snapshot,_frozen) or not _stage._active:return false
	var row:=snapshot.duplicate(true);row.erase("revision")
	return row==_stage.stage_receipt()

func accepted(store:Node,snapshot:Dictionary)->bool:
	if not authorized(store,snapshot) or not store.profile.get(Records.KEY,{}).get("runs",[]).has(snapshot):return false
	_settled=true;return true

static func offer_from_normal(scene:Node,store:Node,normal:RefCounted,root_id:="",scale:=0)->Button:
	if not Normal.isolated(store) or scene==null or normal==null or scene._normal_campaign!=normal or scene._core_record_probe_store!=store or not scene._victory_saved or normal.attest_live_completion(store).is_empty():return null
	var parent:=scene.get_node("%RetryButton").get_parent()
	if parent.has_node("StartBulletHellBriefing"):return parent.get_node("StartBulletHellBriefing")
	var holder:=new();holder._store=store;holder._scale_override=scale
	var button:=Button.new();button.name="StartBulletHellBriefing";button.text="Start Bullet Hell briefing (internal)";parent.add_child(button)
	button.pressed.connect(func():holder._briefing(scene,Fit.current_draft(store),func(fit:Dictionary):return start(store,normal,fit,root_id),button))
	return button

func _offer_replay(scene:Node)->void:
	var parent:=scene.get_node("%RetryButton").get_parent()
	if parent.has_node("BulletHellReplay"):return
	var button:=Button.new();button.name="BulletHellReplay";button.text="Replay Bullet Hell (internal)";parent.add_child(button);button.grab_focus()
	button.pressed.connect(func():_briefing(scene,Fit.current_draft(_store),func(fit:Dictionary):return replay(_store,fit),button))

func _briefing(scene:Node,draft:Dictionary,admit:Callable,opener:Button)->void:
	if not Normal.isolated(_store) or is_instance_valid(_panel):return
	_panel=CanvasLayer.new();_panel.name="BulletHellBriefing";_panel.layer=20;scene.add_child(_panel)
	var frame:=PanelContainer.new();frame.position=Vector2(36,80);frame.size=Vector2(648,800);_panel.add_child(frame)
	var scroll:=ScrollContainer.new();scroll.name="BulletHellScroll";scroll.custom_minimum_size=Vector2(620,740);scroll.follow_focus=true;frame.add_child(scroll)
	var box:=VBoxContainer.new();scroll.add_child(box);box.size_flags_horizontal=Control.SIZE_EXPAND_FILL;box.add_theme_constant_override("separation",14)
	var info:=Label.new();info.text="Private Bullet Hell · Final Armada · 196q · Entry 9 · Cap 10";info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;box.add_child(info)
	var pickers:={}
	for slot in ["primary","secondary","utility","secondary_path","utility_path"]:
		var caption:=Label.new();caption.text=slot.replace("_"," ").capitalize();box.add_child(caption)
		var p:=OptionButton.new();p.name="BulletFit"+slot.capitalize().replace(" ","");box.add_child(p);pickers[slot]=p
		var ids:Array=Fit.PATHS if slot=="secondary_path" else (Fit.PATHS if slot=="utility_path" else Fit.Modules.SLOT_MODULES[slot].filter(func(id):return id in _store.profile.owned_modules))
		var selected:String=draft.get(slot,"") if slot.ends_with("_path") else draft.gear[slot]
		for id in ids:
			p.add_item(String(id).replace("_"," ").capitalize());p.set_item_metadata(p.item_count-1,id)
			if id==selected:p.select(p.item_count-1)
	var launch:=Button.new();launch.name="LaunchBulletHell";launch.text="Launch Bullet Hell (internal)";box.add_child(launch)
	var back:=Button.new();back.name="BulletHellBack";back.text="Back";box.add_child(back)
	var validate:=func():
		var next:=draft.duplicate(true)
		for slot in pickers:
			var p:OptionButton=pickers[slot]
			if p.selected<0:launch.disabled=true;return {}
			if slot.ends_with("_path"):next[slot]=p.get_item_metadata(p.selected)
			else:next.gear[slot]=p.get_item_metadata(p.selected)
		var proof:=Fit.inspect(_store,Fit.ARMADA,next,true);launch.disabled=not proof.ok
		info.text="Private Bullet Hell · Final Armada · 196q · Entry 9 · Cap 10" if proof.ok else proof.reason
		return proof
	for p in pickers.values():p.item_selected.connect(func(_i):validate.call())
	var scale:=_scale_override if _scale_override in [100,125,150,175] else int(scene.get_node("/root/LocalProfile").profile.settings.get("UI scale",100))
	for item in box.get_children():
		if item is Label or item is Button:item.add_theme_font_size_override("font_size",int(18*scale/100.0))
		if item is OptionButton:item.get_popup().add_theme_font_size_override("font_size",int(18*scale/100.0))
	launch.pressed.connect(func():
		var proof:Dictionary=validate.call()
		if not proof.get("ok",false):return
		var journey=admit.call(proof.fit)
		var next:Node=null if journey==null else journey.first_scene()
		if next==null:return
		if scene.has_method("leave_normal_campaign"):scene._normal_transition=true
		scene.get_tree().change_scene_to_node(next))
	back.pressed.connect(func():_panel.queue_free();_panel=null;opener.grab_focus())
	validate.call();pickers.primary.grab_focus()
