extends RefCounted

## Explicit private Expanded Expert campaign and replay authority. No
## public title links; actual same-store completed Normal is required.
const Normal := preload("res://profile/normal_campaign_session.gd")
const NormalRecords := preload("res://profile/core_mode_records.gd")
const Fit := preload("res://profile/core_fit_contract.gd")
const Seed := preload("res://combat/core_attempt_seed.gd")
const Records := preload("res://profile/expert_campaign_records.gd")
const Scope := preload("res://rc/private_scope.gd")
const CampaignFitView := preload("res://rc/campaign_fit_view.gd")
const ConsoleSkin := preload("res://rc/console_theme.gd")

var _store:Node
# Keep the former Stage-typed assignment restriction at the actual
# live-session boundary without loading that script on title entry.
var _stage:RefCounted:
	set(value):
		if value==null or is_instance_of(value,Records.stage_script(0)):
			_stage=value
		else:
			push_error("Invalid Expert journey stage identity")
var _scene_id:=0
var _roots:Dictionary={}
var _record_revision:=0
var _parent:=""
var _frozen:Dictionary={}
var _settled:=false
var _closed:=false
var _panel:CanvasLayer
var _briefing_scale_override:=0

static func campaign(store:Node,normal:RefCounted,fit:Dictionary,diagnostic_roots:Dictionary={})->RefCounted:
	if normal==null or not Normal.isolated(store) or not Fit.verify(store,Fit.ROUTE,fit,true):return null
	for route in diagnostic_roots:
		if route not in Normal.CHAIN or diagnostic_roots[route] is not String or Seed.derive(diagnostic_roots[route],Seed.EXPERT).is_empty():return null
	var next:RefCounted=Records.stage_script(0).start_orbital(store,normal,fit,diagnostic_roots.get(Fit.ROUTE,""))
	if next==null or not is_instance_of(next,Records.stage_script(0)):return null
	var journey:=new()
	journey._store=store;journey._stage=next;journey._roots=diagnostic_roots.duplicate();journey._record_revision=int(store.profile.get(Records.KEY,{}).get("revision",0))
	return journey


static func from_saved_normal(store:Node,fit:Dictionary)->RefCounted:
	var next:RefCounted=Records.stage_script(0).start_saved_normal(store,fit)
	if next==null or not is_instance_of(next,Records.stage_script(0)):return null
	var journey:=new()
	journey._store=store;journey._stage=next;journey._record_revision=int(store.profile.get(Records.KEY,{}).get("revision",0))
	return journey

static func open_saved_campaign(scene:Node,store:Node,opener:Button)->bool:
	if not preload("res://rc/private_scope.gd").campaign_store(store) or not NormalRecords.private_live_candidate_completed(store):return false
	var holder:=new();holder._store=store
	return holder._build_briefing(scene,Fit.ROUTE,Fit.current_draft(store),func(fit:Dictionary):
		var journey:=from_saved_normal(store,fit)
		if journey==null:return null
		store.set_meta("rc2_return_page","campaign");store.set_meta("rc2_return_focus",String(opener.name))
		return journey.first_scene(),opener)

static func open_saved_replay(scene:Node,store:Node,route:String,opener:Button)->bool:
	if not preload("res://rc/private_scope.gd").campaign_store(store) or not Records.unlocked(store,route):return false
	var holder:=new();holder._store=store
	return holder._build_briefing(scene,route,Fit.current_draft(store),func(fit:Dictionary):
		var journey:=standalone(store,route,fit)
		if journey==null:return null
		store.set_meta("rc2_return_page","campaign");store.set_meta("rc2_return_focus",String(opener.name))
		return journey.first_scene(),opener)

static func standalone(store:Node,route:String,fit:Dictionary,root_id:="")->RefCounted:
	if not Records.unlocked(store,route) or not Fit.verify(store,route,fit,true):return null
	var source:Dictionary=store.profile[Records.KEY].campaigns.back()
	var index:=Normal.CHAIN.find(route)
	var seed:=Seed.derive(root_id,Seed.EXPERT) if not root_id.is_empty() else {}
	if not root_id.is_empty() and seed.is_empty():return null
	var stage:RefCounted=Records.stage_script(index).new()
	if not is_instance_of(stage,Records.stage_script(0)):return null
	stage._store=store;stage._normal_witness=Records.deep_freeze(source.normal_witness);stage._armed_module=fit.gear.primary;stage._diagnostic_seed=seed
	var witness:Dictionary=stage._normal_witness
	stage._origin=Records.deep_freeze({"version":Records.VERSION,"id":Crypto.new().generate_random_bytes(16).hex_encode(),"mode":"expert","kind":"standalone","qualification":Records.CLASS,"public_eligible":false,"normal_origin":witness.origin_id,"normal_final_receipt":witness.ordered_receipts.back().receipt})
	stage._entry=Records.deep_freeze({"route":route,"gear":fit.gear,"owned":store.profile.owned_modules.duplicate(),"style":fit.style,"choices":fit.choices,"recovery":Records.entry(index,fit,bool(store.get_meta("starfall_rc2_paced_expert",false))),"fitting":fit})
	var journey:=new()
	journey._store=store;journey._stage=stage;journey._record_revision=store.profile[Records.KEY].revision;journey._parent=source.origin.id
	return journey

func origin()->Dictionary:return _stage.origin() if _stage!=null else {}
func frozen_record()->Dictionary:return _frozen
func settled()->bool:return _settled
func completed_rows()->Array:return _stage._prior_stages.duplicate() if _stage!=null else []

func _matches(scene:Node)->bool:
	return not _closed and Normal.isolated(_store) and is_instance_valid(scene) and scene.get_instance_id()==_scene_id and scene._expert_journey==self and scene._expert_foundation==_stage

func _mount(stage:RefCounted)->Node:
	if not is_instance_of(stage,Records.stage_script(0)):return null
	var fit:Dictionary=stage._entry.fitting
	var scene:=Fit.scene_for(fit).instantiate()
	scene.sector_id=stage.stage_route();scene.encounter=stage.stage_source()
	if not scene.configure_expert_stage_control(_store,stage,fit):
		scene.free();return null
	scene._expert_journey=self
	_scene_id=scene.get_instance_id();_stage=stage
	return scene

func first_scene()->Node:
	if _closed or _scene_id!=0 or _stage==null:return null
	return _mount(_stage)

func next_route(scene:Node)->String:
	if not _matches(scene) or not scene.expert_diagnostic_completed() or _stage.stage_receipt().is_empty() or origin().kind!="campaign" or not _frozen.is_empty():return ""
	var i:=Normal.CHAIN.find(_stage.stage_route())
	return Normal.CHAIN[i+1] if i>=0 and i+1<Normal.CHAIN.size() else ""

func next_scene(scene:Node,fit:Dictionary)->Node:
	var route:=next_route(scene)
	if route.is_empty() or not Fit.verify(_store,route,fit,true):return null
	var index:=Normal.CHAIN.find(route)
	var next=Records.stage_script(index).from_previous(_store,_stage,scene,fit,_roots.get(route,""))
	if next==null or not is_instance_of(next,Records.stage_script(0)):return null
	return _mount(next)

func can_retry_combat(scene:Node)->bool:
	return _matches(scene) and _frozen.is_empty()

func abandon(scene:Node)->void:
	if not _matches(scene) or (not _frozen.is_empty() and not _settled):return
	_closed=true;_stage.abandon()

func on_stage_result(scene:Node,valid:bool)->void:
	if not _matches(scene) or not valid:return
	var route:=next_route(scene)
	if not route.is_empty():
		scene.get_node("%NextSector").text=("Continue to %s" if Scope.cyclic_active() else "Continue to Expert %s briefing")%_store.catalog.sectors[route].display_name
		scene.get_node("%NextSector").show();scene.get_node("%NextSector").grab_focus()
		scene._final_score.text="Actual stage complete · same campaign origin · No bank until final stage"
		if scene.private_core_ui():
			scene.get_node("%ResultTitle").text = "Expert sector cleared"
			scene.get_node("%ResultTitle").add_theme_color_override("font_color", Color("9be7e2"))
			scene._final_score.text = scene.private_result_summary() + "\nContinue the campaign to save the full run."
			scene._private_result_actions()
		return
	var current:Dictionary=_stage.stage_receipt()
	if current.is_empty() or not _stage.diagnostic_completed(scene,scene._terminal,scene._core_record_probe_context):return
	if _frozen.is_empty():
		var rows:Array=_stage._prior_stages.duplicate();rows.append(current)
		if rows.size()!=(6 if origin().kind=="campaign" else 1):return
		_frozen=Records.deep_freeze({"version":Records.VERSION,"revision":_record_revision,"origin":origin(),"normal_witness":_stage._normal_witness,"qualification":Records.CLASS,"parent":_parent,"stages":rows,"public_eligible":false})
	retry_save(scene)

func retry_save(scene:Node)->void:
	if not _matches(scene) or _frozen.is_empty():return
	var result:Error=_store.bank_expert_expanded(_frozen,self)
	scene._victory_saved=result==OK and _settled
	scene.get_node("%SaveRetry").visible=not scene._victory_saved
	scene.get_node("%NextSector").hide()
	scene.get_node("%RetryButton").hide()
	scene.get_node("%DefeatReturnButton").visible=scene._victory_saved
	scene.get_node("%SectorSelect").visible=scene._victory_saved
	scene._final_score.text="Private %s · Exact record banked"%origin().kind if scene._victory_saved else "Exact result pending · Retry Save only"
	if scene.private_core_ui():
		scene.get_node("%ResultTitle").text = "Expert sector cleared" if Scope.cyclic_active() and origin().kind=="standalone" else "Expert complete"
		scene.get_node("%ResultTitle").add_theme_color_override("font_color", Color("9be7e2"))
		scene._final_score.text = scene.private_result_summary() + ("\nProgress saved" if scene._victory_saved else "\nSave pending · Retry Save")
		scene.get_node("%SectorSelect").hide()
		scene.get_node("%DefeatReturnButton").text = "Back to Campaign"
		scene._private_result_actions()
	if Scope.cyclic_active() and result==ERR_INVALID_DATA and not scene._victory_saved:
		scene._final_score.text=scene.private_result_summary()+"\nResult not saved · Record validation rejected this result."
		var save_action:=scene.get_node("%SaveRetry") as Button
		save_action.tooltip_text="Retry validation and save. This result has not been saved."
		save_action.accessibility_description=save_action.tooltip_text
	if scene._victory_saved:
		_offer_standalone(scene)
		if origin().kind=="campaign" and preload("res://rc/private_scope.gd").integrated_store(_store):
			load("res://profile/full_bullet_journey.gd").offer_after_parent(scene,_store,"expert_bullet_campaign")
	else:scene.get_node("%SaveRetry").grab_focus()

func authorized(store:Node,snapshot:Dictionary)->bool:
	return store==_store and Normal.isolated(store) and not _closed and not _frozen.is_empty() and is_same(snapshot,_frozen) and snapshot.origin==origin() and _stage.stage_receipt()==snapshot.stages.back() and _stage._active

func accepted(store:Node,snapshot:Dictionary)->bool:
	if not authorized(store,snapshot):return false
	var rows:Array=store.profile.get(Records.KEY,{}).get("campaigns" if origin().kind=="campaign" else "standalone",[])
	if not rows.has(snapshot):return false
	_settled=true
	return true

func show_next_briefing(scene:Node)->bool:
	var route:=next_route(scene)
	if route.is_empty():return false
	var rank:int=Records.ENTRIES[Normal.CHAIN.find(route)]
	if _stage.rank_carry_enabled():rank=maxi(rank,_stage.stage_receipt().get("rank_carry",{}).get("end",rank))
	return _build_briefing(scene,route,_draft_from_fit(_stage._entry.fitting),func(fit:Dictionary):return next_scene(scene,fit),null,{"entry":rank})

static func offer_campaign(candidate:Node,store:Node,normal:RefCounted,diagnostic_roots:Dictionary={},diagnostic_scale:=0)->Button:
	if not Normal.isolated(store) or normal==null or not is_instance_valid(candidate) or candidate._core_record_probe_store!=store or candidate._normal_campaign!=normal or not candidate._victory_saved or normal.attest_live_completion(store).is_empty() or diagnostic_scale not in [0,100,125,150,175]:return null
	var parent:=candidate.get_node("%RetryButton").get_parent()
	if parent.has_node("StartExpertBriefing"):return parent.get_node("StartExpertBriefing")
	var holder:=new();holder._store=store;holder._briefing_scale_override=diagnostic_scale
	var button:=Button.new();button.name="StartExpertBriefing";button.text="Start Expert briefing (internal)";parent.add_child(button)
	button.pressed.connect(func():
		if normal.attest_live_completion(store).is_empty():return
		holder._build_briefing(candidate,Fit.ROUTE,Fit.current_draft(store),func(fit:Dictionary):
			var journey:=campaign(store,normal,fit,diagnostic_roots)
			if journey==null:return null
			journey._briefing_scale_override=diagnostic_scale
			var next:Node=journey.first_scene()
			if next!=null and Scope.cyclic_active():
				store.set_meta("rc2_return_page","campaign");store.set_meta("rc2_return_focus","ExpertCampaign")
			return next))
	return button

func _offer_standalone(scene:Node)->void:
	var parent:=scene.get_node("%RetryButton").get_parent()
	if parent.has_node("ExpertReplay"):return
	var button:=Button.new();button.name="ExpertReplay";button.text="Replay Expert sector (internal)";parent.add_child(button);button.grab_focus()
	button.pressed.connect(func():
		if not _matches(scene) or not settled() or is_instance_valid(_panel):return
		if Scope.cyclic_active():
			_open_current_replay_picker(scene,button)
			return
		_panel=CanvasLayer.new();_panel.name="ExpertReplayPicker";_panel.layer=20;scene.add_child(_panel)
		var frame:=PanelContainer.new();frame.position=Vector2(50,200);frame.size=Vector2(620,300);_panel.add_child(frame)
		var box:=VBoxContainer.new();frame.add_child(box)
		var picker:=OptionButton.new();picker.name="ExpertReplayRoute";box.add_child(picker)
		for route in Normal.CHAIN:
			if Records.unlocked(_store,route):picker.add_item(_store.catalog.sectors[route].display_name);picker.set_item_metadata(picker.item_count-1,route)
		var launch:=Button.new();launch.text="Open replay briefing";box.add_child(launch)
		launch.pressed.connect(func():
			if picker.selected<0:return
			var route:String=picker.get_item_metadata(picker.selected)
			_panel.queue_free();_panel=null
			_build_briefing(scene,route,_draft_from_fit(_stage._entry.fitting),func(fit:Dictionary):
				var journey:=standalone(_store,route,fit)
				return null if journey==null else journey.first_scene()))
		var back:=Button.new();back.text="Back";box.add_child(back);back.pressed.connect(func():_panel.queue_free();_panel=null;button.grab_focus())
		picker.grab_focus())

func _open_current_replay_picker(scene:Node,opener:Button)->void:
	var scale:int=scene.get_node("/root/LocalProfile").profile.settings.get("UI scale",100)
	var overlay:=preload("res://rc/fit_overlay.gd").new()
	_panel=overlay;_panel.name="ExpertReplayPicker";_panel.layer=20;scene.add_child(_panel)
	var shell:Dictionary=overlay.build(scene,scale)
	var header:VBoxContainer=shell.header
	var title:=Label.new();title.text="Replay Expert sector";title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size",roundi(32*scale/100.0));title.add_theme_color_override("font_color",ConsoleSkin.TEXT)
	header.add_child(title);header.move_child(title,0)
	var launch:=Button.new();launch.name="OpenReplayBriefing";launch.text="Open replay briefing"
	header.add_child(launch);header.move_child(launch,1);ConsoleSkin.action(launch,scale,"primary","forward",true);ConsoleSkin.require_full_caption(launch)
	var back:=Button.new();back.name="Back";back.text="Back to results"
	back.accessibility_name=back.text
	header.add_child(back);header.move_child(back,2);ConsoleSkin.action(back,scale,"back","back",true);ConsoleSkin.require_full_caption(back)
	var picker:=OptionButton.new();picker.name="ExpertReplayRoute"
	picker.accessibility_name="Replay sector";picker.fit_to_longest_item=false
	picker.get_popup().add_theme_font_size_override("font_size",roundi(18*scale/100.0))
	shell.body.add_child(picker)
	for route in Normal.CHAIN:
		if Records.unlocked(_store,route):picker.add_item(_store.catalog.sectors[route].display_name);picker.set_item_metadata(picker.item_count-1,route)
	launch.disabled=picker.selected<0
	var close:=func():
		if not is_instance_valid(_panel) or _panel!=overlay:return
		overlay.release_underlay();overlay.queue_free();_panel=null
		opener.grab_focus();scene.get_node("/root/Access").require_fresh_confirm()
	back.pressed.connect(close);overlay.set_close(close)
	launch.pressed.connect(func():
		if picker.selected<0:return
		var route:String=picker.get_item_metadata(picker.selected)
		close.call()
		_build_briefing(scene,route,_draft_from_fit(_stage._entry.fitting),func(fit:Dictionary):
			var journey:=standalone(_store,route,fit)
			if journey==null:return null
			var next:Node=journey.first_scene()
			if next!=null:
				_store.set_meta("rc2_return_page","campaign");_store.set_meta("rc2_return_focus","ExpertReplay"+route.to_pascal_case())
			return next,opener))
	scene.get_node("/root/Access").require_fresh_confirm()
	if picker.selected>=0:picker.grab_focus()
	else:back.grab_focus()

static func _draft_from_fit(fit:Dictionary)->Dictionary:
	return {"gear":fit.gear.duplicate(true),"style":fit.style,"choices":fit.choices.duplicate(true),"secondary_path":fit.secondary_path,"utility_path":fit.utility_path}

func _picker(box:VBoxContainer,name:String,label:String,ids:Array,selected:String)->OptionButton:
	var caption:=Label.new();caption.text=label;box.add_child(caption)
	var p:=OptionButton.new();p.name=name;box.add_child(p)
	p.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	for id in ids:
		p.add_item(String(id).replace("_"," ").capitalize());p.set_item_metadata(p.item_count-1,id)
		if id==selected:p.select(p.item_count-1)
	return p

func _build_briefing(scene:Node,route:String,draft:Dictionary,admit:Callable,opener:Button=null,descriptor:Dictionary={})->bool:
	if not Normal.isolated(_store) or is_instance_valid(_panel) or route not in Normal.CHAIN:return false
	var scale:=_briefing_scale_override if _briefing_scale_override>0 else int(scene.get_node("/root/LocalProfile").profile.settings.get("UI scale",100))
	var current:=Scope.integrated_store(_store)
	# A next-sector result briefing has no explicit opener. Capture the
	# actual focused action before suspending the underlying scene.
	var prior_focus:Control=scene.get_viewport().gui_get_focus_owner() if current else null
	if prior_focus!=null and not scene.is_ancestor_of(prior_focus):prior_focus=null
	var shell:Dictionary={}
	var box:VBoxContainer
	var header:VBoxContainer
	if current:
		var overlay:=preload("res://rc/fit_overlay.gd").new()
		_panel=overlay
		_panel.name=descriptor.get("panel","ExpertJourneyBriefing");_panel.layer=20;scene.add_child(_panel)
		shell=overlay.build(scene,scale)
		box=shell.body;header=shell.header
	else:
		_panel=CanvasLayer.new();_panel.name=descriptor.get("panel","ExpertJourneyBriefing");_panel.layer=20;scene.add_child(_panel)
		var frame:=PanelContainer.new();frame.position=Vector2(36,80);frame.size=Vector2(648,800);_panel.add_child(frame)
		var scroll:=ScrollContainer.new();scroll.custom_minimum_size=Vector2(620,740);scroll.follow_focus=true;frame.add_child(scroll)
		box=VBoxContainer.new();box.size_flags_horizontal=Control.SIZE_EXPAND_FILL;box.add_theme_constant_override("separation",10);scroll.add_child(box)
		header=box
	var title:=Label.new();title.name="HangarTitle";title.text="%s · %s"%[descriptor.get("label","Expert briefing"),_store.catalog.sectors[route].display_name];title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;header.add_child(title)
	if current:
		title.text=_store.catalog.sectors[route].display_name
		title.add_theme_font_size_override("font_size",roundi(32*scale/100.0))
		title.add_theme_color_override("font_color",ConsoleSkin.TEXT)
		header.move_child(title,0)
	var rows:=box
	var view:Dictionary={}
	var source:OptionButton
	var carried:Dictionary={}
	var previous:Dictionary={}
	if current:
		view=CampaignFitView.preview_row(box,scale,int(descriptor.get("entry",Records.ENTRIES[Normal.CHAIN.find(route)])),Callable(),true)
		rows=view.equipment
		if draft!=Fit.current_draft(_store):carried=draft.duplicate(true)
		previous=Fit.last_valid_draft(_store,route)
		if carried.is_empty() and not previous.is_empty():draft=previous.duplicate(true)
		source=CampaignFitView.fit_source(_store,carried,-2 if not carried.is_empty() else (-3 if not previous.is_empty() else -1),previous,scale)
		view.source_slot.add_child(source)
		CampaignFitView.attach_fit_source_details(view.source_slot,source,scale)
	var pickers:={}
	var cards:Dictionary={}
	for slot in ["primary","secondary","utility"]:
		var picker:OptionButton
		if current:
			var card:=CampaignFitView.equipment_card(rows,slot,scale)
			cards[slot]=card
			picker=OptionButton.new()
			picker.name="ExpertFit"+slot.capitalize()
			card.add_child(picker)
			CampaignFitView.owned_options(picker,slot,_store.profile.owned_modules,draft.gear[slot],scale)
		else:
			var ids:Array=Fit.Modules.SLOT_MODULES[slot].filter(func(id):return id in _store.profile.owned_modules)
			picker=_picker(rows,"ExpertFit"+slot.capitalize(),slot.capitalize(),ids,draft.gear[slot])
		pickers[slot]=picker
	var secondary:OptionButton
	var utility:OptionButton
	if current:
		for slot in ["secondary","utility"]:
			var picker:=OptionButton.new()
			picker.name="Expert"+slot.capitalize()+"Path"
			cards[slot].add_child(picker)
			for path in Fit.PATHS:
				picker.add_item(path)
				picker.set_item_metadata(picker.item_count-1,path)
				if path==draft[slot+"_path"]:picker.select(picker.item_count-1)
			if slot=="secondary":secondary=picker
			else:utility=picker
			CampaignFitView.attach_path_cards(picker,scale)
	else:
		secondary=_picker(rows,"ExpertSecondaryPath","Secondary path",Fit.PATHS,draft.secondary_path)
		utility=_picker(rows,"ExpertUtilityPath","Utility path",Fit.PATHS,draft.utility_path)

	var info:=Label.new();info.name="FitStatus";info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;header.add_child(info)
	var launch:=Button.new();launch.name=descriptor.get("launch_name","LaunchExpertStage");launch.text=descriptor.get("launch_label","Launch Expert sector");header.add_child(launch)
	var back:=Button.new();back.name="Back";back.text="Back";header.add_child(back)
	if current:
		# Keep the original action and callback outside the independently scrollable fitting body.
		launch.text="Launch sortie"
		header.move_child(info,1);header.move_child(launch,2);header.move_child(back,3)
		ConsoleSkin.action(launch,scale,"primary","forward",true)
		if Scope.cyclic_active():
			# The same actual overlay returns to a different visible screen
			# depending on its origin. Name that destination consistently.
			back.text="Back to results" if scene.has_method("leave_normal_campaign") else "Back to Campaign"
			back.accessibility_name=back.text
		ConsoleSkin.action(back,scale,"back","back",true)
		if Scope.cyclic_active():
			ConsoleSkin.require_full_caption(launch,"Preparing sector…")
			ConsoleSkin.require_full_caption(back)
		info.add_theme_color_override("font_color",ConsoleSkin.CYAN)
	var compare:Button
	var comparison:Label
	if current:
		compare=Button.new()
		comparison=Label.new()
		compare.name="CompareEquippedFit";compare.text="Compare with equipped";box.add_child(compare)
		if preload("res://rc/private_scope.gd").cyclic_active():CampaignFitView.refresh_comparison_disclosure(compare,false)
		comparison.name="FitComparison";comparison.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;comparison.visible=false;box.add_child(comparison)
		CampaignFitView.recovery_roadmap(box,_store,scale)
	var pending:=[false]
	var validate:=func():
		var next:=draft.duplicate(true)
		var locked:=false
		for slot in pickers:
			var p:OptionButton=pickers[slot]
			if p.selected<0:
				launch.disabled=true
				if current:
					info.text="Select all three owned equipment IDs and appearance."
					info.add_theme_color_override("font_color",ConsoleSkin.AMBER)
				return {}
			if p.is_item_disabled(p.selected):
				if not current:launch.disabled=true;return {}
				locked=true
			next.gear[slot]=p.get_item_metadata(p.selected)
		next.secondary_path=secondary.get_item_metadata(secondary.selected)
		next.utility_path=utility.get_item_metadata(utility.selected)
		if locked:
			launch.disabled=true
			var denial:=Fit.inspect(_store,route,next,true)
			info.text=CampaignFitView.utility_incompatibility(next,denial.reason) if not denial.ok else "Unavailable selected equipment. Select explicitly."
			info.add_theme_color_override("font_color",ConsoleSkin.AMBER)
			if Scope.cyclic_active():
				# Refresh presentation from the actual locked selection, never
				# the previous admitted fit. Admission and selected IDs stay.
				CampaignFitView.utility_options(utility,_store,route,next)
				CampaignFitView.refresh_path_cards(secondary,next,false)
				CampaignFitView.refresh_path_cards(utility,next,true,_store.profile.owned_modules)
				CampaignFitView.refresh_equipment_cards(rows,next,int(view.rank_control.value))
				view.preview.set_draft(next)
				if comparison.visible:comparison.text="Comparison unavailable: "+info.text
			return {}
		if current:
			CampaignFitView.utility_options(utility,_store,route,next)
			CampaignFitView.refresh_path_cards(secondary,next,false)
			CampaignFitView.refresh_path_cards(utility,next,true,_store.profile.owned_modules)
			CampaignFitView.refresh_equipment_cards(rows,next,int(view.rank_control.value))
		if not view.is_empty():
			view.preview.set_draft(next)
			if comparison.visible:comparison.text=CampaignFitView.compare_at_rank(Fit.current_draft(_store),next,int(view.rank_control.value),_store.profile.owned_modules)
		var proof:=Fit.inspect(_store,route,next,true)
		if current and proof.ok:Fit.remember_valid_draft(_store,route,next)
		launch.disabled=pending[0] or not proof.ok
		info.text="Entry tier %d · cap %d · zero shields · selected owned fitting"%[descriptor.get("entry",Records.ENTRIES[Normal.CHAIN.find(route)]),descriptor.get("cap",30 if bool(_store.get_meta("starfall_rc2_paced_expert",false)) else 15)] if proof.ok else (CampaignFitView.utility_incompatibility(next,proof.reason) if current else proof.reason)
		if current:
			var mode:String=String(descriptor.get("label","Expert briefing")).trim_suffix(" briefing")
			info.text=("%s · entry T%d / %d · ready"%[mode,descriptor.get("entry",Records.ENTRIES[Normal.CHAIN.find(route)]),descriptor.get("cap",30 if bool(_store.get_meta("starfall_rc2_paced_expert",false)) else 15)]) if proof.ok else info.text
			info.add_theme_color_override("font_color",ConsoleSkin.CYAN if proof.ok else ConsoleSkin.AMBER)
		return proof
	if current:
		compare.pressed.connect(func():
			comparison.visible=not comparison.visible
			if preload("res://rc/private_scope.gd").cyclic_active():CampaignFitView.refresh_comparison_disclosure(compare,comparison.visible)
			validate.call()
			if preload("res://rc/private_scope.gd").cyclic_active() and comparison.visible:CampaignFitView.reveal_comparison_start(compare,comparison))
		view.rank_control.value_changed.connect(func(_v):validate.call())
	for p in pickers.values():p.item_selected.connect(func(_i):validate.call())
	secondary.item_selected.connect(func(_i):validate.call());utility.item_selected.connect(func(_i):validate.call())
	if is_instance_valid(source):
		source.item_selected.connect(func(index:int):
			var fit:=CampaignFitView.source_draft(_store,int(source.get_item_metadata(index)),carried,previous)
			if fit.is_empty():return
			draft.clear()
			draft.merge(fit,true)
			for slot in pickers:CampaignFitView.owned_options(pickers[slot],slot,_store.profile.owned_modules,draft.gear[slot],scale)
			secondary.select(Fit.PATHS.find(draft.secondary_path))
			utility.select(Fit.PATHS.find(draft.utility_path))
			validate.call())

	var controls:=box.get_children()
	if rows!=box:controls.append_array(rows.get_children())
	if current:
		controls.append_array(header.get_children().filter(func(node):return node!=title and node!=launch and node!=back))
		controls.append(source)
	if current:
		for card in cards.values():controls.append_array(card.get_children())
	for child in controls:
		if current and child is Button: ConsoleSkin.ceramic_briefing_button(child, child==launch)
		if child is Label or child is Button:
			child.add_theme_font_size_override("font_size",int(18*scale/100.0))
		if child is OptionButton:
			child.get_popup().add_theme_font_size_override("font_size",roundi(18*scale/100.0) if Scope.cyclic_active() else int(18*scale/100.0))
	var launch_text:=launch.text
	if current:_panel.call("set_pending_accept",launch,func():return pending[0])
	launch.pressed.connect(func():
		if pending[0]:return
		var requested:Dictionary=validate.call()
		if not requested.get("ok",false):return
		pending[0]=true
		launch.disabled=true
		launch.text="Preparing sector…"
		await scene.get_tree().process_frame
		await scene.get_tree().process_frame
		if not is_instance_valid(launch) or not is_instance_valid(_panel) or not _panel.is_ancestor_of(launch):return
		var proof:Dictionary=validate.call()
		if not proof.get("ok",false) or proof.fit!=requested.fit:
			pending[0]=false
			launch.disabled=not proof.get("ok",false)
			launch.text=launch_text
			return
		var next:Node=admit.call(proof.fit)
		if next==null:
			pending[0]=false
			launch.disabled=false
			launch.text=launch_text
			info.text="Sector unavailable. Try again."
			return
		if scene.has_method("leave_normal_campaign"):scene._normal_transition=true
		scene.get_tree().change_scene_to_node(next))
	var close:=func():
		if not is_instance_valid(_panel):return
		if current:_panel.call("release_underlay")
		_panel.queue_free();_panel=null
		if current:
			var target:Control=opener if is_instance_valid(opener) else prior_focus
			if not is_instance_valid(target) or not target.is_visible_in_tree() or target.focus_mode==Control.FOCUS_NONE or (target is BaseButton and target.disabled):
				target=null
				# Continuing a cleared stage returns to Continue, never to the
				# hidden Retry action from an already settled result.
				for key in ["%NextSector","%RetryButton","%SaveRetry","%SectorSelect"]:
					var action:=scene.get_node_or_null(key) as Button
					if action!=null and action.is_visible_in_tree() and not action.disabled and action.focus_mode!=Control.FOCUS_NONE:
						target=action;break
			if is_instance_valid(target):target.grab_focus()
			scene.get_node("/root/Access").require_fresh_confirm()
		elif is_instance_valid(opener):opener.grab_focus()
		else:scene.get_node("%RetryButton").grab_focus()
	back.pressed.connect(close)
	if current:_panel.call("set_close",close)
	validate.call()
	if current:scene.get_node("/root/Access").require_fresh_confirm()
	if is_instance_valid(source):source.grab_focus()
	else:pickers.primary.grab_focus()
	return true
