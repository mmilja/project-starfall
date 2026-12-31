extends "r32_integrated_candidate_smoke.gd"
const CurrentJourney := preload("res://profile/expert_journey.gd")
const FittingScene := preload("res://art/vanguard/fittings.tscn")
const RankArt := preload("res://art/vanguard/tier_visual.gd")
const FittingArt := preload("res://art/vanguard/fittings.gd")

func verify_mount_milestones()->void:
	var signatures: Dictionary = {}
	for weapon in Fit.Modules.SLOT_MODULES.primary:
		var previous := PackedVector2Array()
		for tier in range(1,31):
			var shape := RankArt.mount_outline(weapon,tier)
			var boundary := tier in RankArt.MOUNT_MILESTONES
			check((shape!=previous)==boundary,"Only a named milestone changes "+weapon+" hardware")
			if boundary:
				check(not signatures.has(str(shape)),"Distinct module and milestone silhouette")
				signatures[str(shape)]=true
			for point in shape:
				check(point.x>=7.0 and point.x<=18.0 and point.y>=-32.0 and point.y<=-10.0,
					"Mounted details stay within their ship-local artwork window")
			previous=shape
	check(signatures.size()==42,"Seven physical hardware milestones for each primary")


func verify_hardware_atlas()->void:
	var ids: Array[String] = []
	for weapon in Fit.Modules.SLOT_MODULES.primary:
		for tier in [1,2,3]:
			ids.append("%s_t%d"%[weapon,tier])
	for slot in ["secondary","utility"]:
		for item in Fit.Modules.SLOT_MODULES[slot]:
			ids.append(item)
	var areas: Array[Rect2] = []
	for id in ids:
		var texture := FittingArt.core_hardware_texture(id)
		check(texture!=null and texture.get_size()==Vector2(128,128),"Existing module has centered Core hardware: "+id)
		if texture == null: continue
		check(not areas.has(texture.region),"Each body gets a distinct atlas cell")
		areas.append(texture.region)
		var art := texture.atlas.get_image().get_region(Rect2i(texture.region))
		check(art.get_used_rect().has_area() and Rect2i(0,0,128,128).encloses(art.get_used_rect()),"Actual Ceramic fixture cell is populated")
	check(areas.size()==34,"All six primaries' three bodies, eight secondaries and eight utilities")
	var ship := FittingScene.instantiate()
	root.add_child(ship)
	var gear := {"primary":"pulse_cannon","secondary":"missile_burst","utility":"standard_shield"}
	ship.fit("ceramic_patrol",gear,1,{})
	var original := ship.get_node("Primary").texture as Texture2D
	var cue := ship.get_node("Primary/Cue").texture as Texture2D
	var original_scale: Vector2 = ship.get_node("Primary").scale
	check(original!=null and cue!=null,"Legacy Ceramic art installed")
	ship.fit_core("ceramic_patrol",gear,1,{})
	check(ship.get_node("Primary").texture==FittingArt.core_hardware_texture("pulse_cannon_t1") and
		ship.get_node("Primary/Cue").texture==cue and ship.get_node("Primary").scale==original_scale,
		"Switching the same fit to Core changes only the visible hardware body")
	ship.fit("ceramic_patrol",gear,1,{})
	check(ship.get_node("Primary").texture==original,"Switching the same fit back restores legacy texture")
	ship.free()


func launch_shell(panel:Node, launch_name:String)->Button:
	var launch:=panel.find_child(launch_name,true,false) as Button
	check(launch!=null and not launch.disabled,"Equipped owned configuration is launchable")
	check(panel.find_child("FitSource",true,false) is OptionButton, "Shared current fitting source")
	var roadmap:=panel.find_child("RecoveryRoadmap",true,false) as Button
	var roadmap_panel:=panel.find_child("RecoveryRoadmapPanel",true,false) as VBoxContainer
	check(roadmap!=null and roadmap_panel!=null and not roadmap_panel.visible,"Shared recovery roadmap collapsed by default")
	if roadmap!=null and roadmap_panel!=null:
		roadmap.pressed.emit()
		check(roadmap_panel.visible,"Explicitly opened recovery roadmap")
		var count:=0
		for slot in Fit.Modules.SLOT_MODULES:
			for id in Fit.Modules.SLOT_MODULES[slot]:
				var row:=roadmap_panel.find_child("Recovery_"+id,true,false)
				check(row!=null and row.get_child(0) is TextureRect and row.get_child(1) is Label,"Each existing module has actual roadmap icon and status")
				if row!=null:count+=1
		check(count==22 and Fit.Modules.RECOVERY_CUE.size()==22,"Exactly 22 existing roadmap rows and compact source cues")
		var pulse:Label=roadmap_panel.find_child("Recovery_pulse_cannon",true,false).get_child(1)
		var sweep:Label=roadmap_panel.find_child("Recovery_sweep_disc",true,false).get_child(1)
		check("Owned" in pulse.text and "Sector locked" in sweep.text,"Real owned and future locked states")
		var spread:Label=roadmap_panel.find_child("Recovery_plasma_spreader",true,false).get_child(1)
		check("Marked Rook" in spread.text and "Recoverable" in spread.text and not "Relay Gantry" in sweep.text,"Visible exact reachable source, no premature locked-source reveal")
		var selector:OptionButton=roadmap_panel.find_child("RecoveryFilter",true,false)
		selector.select(1);selector.item_selected.emit(1)
		check(not pulse.get_parent().visible and spread.get_parent().visible and not sweep.get_parent().visible,"Recoverable filter shows only actionable unowned sources")
		selector.select(2);selector.item_selected.emit(2)
		check(pulse.get_parent().visible and not spread.get_parent().visible,"Owned filter excludes unowned sources")
		selector.select(3);selector.item_selected.emit(3)
		check(sweep.get_parent().visible and not pulse.get_parent().visible,"Locked filter shows future sources")
		selector.select(0);selector.item_selected.emit(0)
		check(pulse.get_parent().visible and spread.get_parent().visible and sweep.get_parent().visible,"All filter restores complete roadmap")
		roadmap.pressed.emit()
		check(not roadmap_panel.visible,"Roadmap collapses without changing selected or launch authority")

	# Both current paths are direct controls; adapters are not duplicate UI.
	for picker_name in ["FitSecondaryPath","FitUtilityPath"] if launch_name=="LaunchLiveRoute" else ["ExpertSecondaryPath","ExpertUtilityPath"]:
		var adapter:OptionButton=panel.find_child(picker_name,true,false)
		var cards:VBoxContainer=panel.find_child(picker_name+"Cards",true,false)
		check(adapter!=null and not adapter.visible and cards!=null and cards.visible,"Visible path cards with a hidden single signal adapter")
		if cards==null:continue
		for branch in Fit.PATHS:
			var row:=cards.get_node("Choice"+branch)
			check(row.get_child(0) is Button and not row.get_child(1).text.is_empty(),"Direct choice has a legible effect")

	var util:OptionButton=panel.find_child("FitUtility" if launch_name=="LaunchLiveRoute" else "ExpertFitUtility",true,false)
	check(util!=null and util.item_count==6,"Current Hangar offers six utility bodies only")
	if util!=null:
		for i in util.item_count:check(util.get_item_metadata(i) not in Fit.Modules.RIG_UPGRADES,"Recovered parts are not selectable utility bodies")

	var display:=panel.find_child("FitPreview",true,false)
	var rank:=panel.find_child("PreviewWeaponTier",true,false) as SpinBox
	check(display!=null and rank!=null and display.find_child("ActualFittings",true,false)!=null, "Shared real fitted ship and rank preview")
	if display!=null:
		var fit := display.find_child("ActualFittings",true,false) as Node2D
		var mount := fit.get_node("MountBed") as Sprite2D
		for slot in ["Primary","Secondary","Utility"]:
			var texture := fit.get_node(slot).texture as AtlasTexture
			check(texture!=null and texture.atlas.resource_path==FittingArt.CORE_HARDWARE_PATH,"Actual shared Hangar uses Ceramic "+slot+" hardware")
		check(mount.visible and mount.texture!=null and mount.get_index()<fit.get_node("Primary").get_index(),
			"Modern Core preview draws the shared hardware below the fittings")
		check(fit.get_node("Primary").position==Vector2(0,-16) and fit.get_node("Secondary").position==Vector2(13,12) and fit.get_node("Utility").position==Vector2(0,13),
			"All authored mount centers remain unchanged")
	if rank!=null and display!=null:
		rank.value=18
		check(display.preview_tier==18 and not display.tier_model.is_empty(),"Live rank illustration updates without changing the game")
		var actual := display.find_child("CoreRankVisual",true,false) as RankArt
		check(actual!=null and actual.model.tier==18 and RankArt.mount_step(actual.model.tier)==4,
			"Actual Hangar updates the shared physical mount, not just the tier label")
	return launch

const SecondaryArt := preload("res://art/vanguard/friendly_secondary_art.gd")

const UtilityArt := preload("res://art/vanguard/core_utility_art.gd")

## Actual current admission and physical pickup construction, driven to R5
## with the existing named proof callbacks. Historical authored E09/E14/E15
## cases remain in the full gate.
func verify_rig_upgrade_admission()->void:
	var R:=preload("res://combat/run_state.gd")
	for path in ["A","B"]:
		for earned in [false,true]:
			var test_store:=Store.new()
			test_store.save_path=Scope.campaign_path()
			set_integrated(test_store)
			test_store.profile=test_store.fresh_profile()
			var token:String=Fit.Utility.FLUX if path=="A" else Fit.Utility.SUPPLY
			if earned:test_store.profile.owned_modules.append(token)
			# Old owned equipped IDs migrate only their live draft, never the
			# historical equipment or reward data on disk.
			if earned:
				test_store.profile.equipment.utility=token
				var previous:Dictionary=test_store.profile.duplicate(true)
				var migrated:=Fit.current_draft(test_store)
				check(migrated.gear.utility==Fit.Utility.RIG and migrated.utility_path==path and test_store.profile==previous,"Owned retired fit maps to its Rig path without rewriting career")
				var retired:=migrated.duplicate(true)
				retired.gear.utility=token
				check(not Fit.inspect(test_store,Fit.ROUTE,retired,true).ok,"Current admission rejects retired selectable utility")
				test_store.profile.preset_slots[0]={"gear":test_store.profile.equipment.duplicate(),"style":test_store.profile.equipped_style,"choices":test_store.profile.appearance_choices.duplicate()}
				check(Fit.preset_draft(test_store,0).gear.utility==Fit.Utility.RIG and Fit.preset_draft(test_store,0).utility_path==path,"Owned old preset maps to canonical path")
			var chosen:=Fit.current_draft(test_store)
			chosen.utility_path=path
			var actual:=Fit.inspect(test_store,Fit.ROUTE,chosen,true)
			check(actual.ok,"Both basic Rig paths available before or after recovery")
			if not actual.ok:test_store.free();continue
			var session:=Session.from_title(test_store,Fit.ROUTE,false,false,true,"",false,{},true) as Session
			var craft:=Fit.scene_for(actual.fit).instantiate() as Sortie
			craft.sector_id=Fit.ROUTE
			craft.encounter=test_store.catalog.sectors[Fit.ROUTE].encounter
			check(craft.configure_core_campaign_sortie(test_store,"",{},session,actual.fit),"Actual current sortie accepts Rig fitting")
			root.add_child(craft)
			await quiet(craft)
			var original:Dictionary=craft.qualification_attempt().entry
			check(original.owned.has(token)==earned and original.owned.is_read_only(),"Authenticated owned recovery is frozen at admission")
			# Existing named proof hooks drive only utility rank; no reward
			# ownership, drop probability or campaign results are synthesized.
			for wing in craft._utility._wave_proofs:craft._utility.wing_clear(wing)
			for wave in craft._utility._priority_proofs:craft._utility.priority_defeat(wave,craft._utility._priority_proofs[wave],true)
			craft._settle_tier_progression()
			check(craft._utility.rank==5,"Current Rig reaches R5 on named proof callbacks")
			var kind:int=R.Pickup.WEAPON if path=="A" else R.Pickup.MISSILE
			var physical=craft._range._pickup_at(kind,Vector2(360,500))
			var other=craft._range._pickup_at(R.Pickup.SHIELD,Vector2(360,500))
			check(physical.fall_speed==(140.0 if path=="A" else 245.0) if earned else physical.fall_speed==200.0,"Earned enhancement changes only its physical drop timing")
			check(other.fall_speed==200.0 and craft._utility.reach_bonus(kind)==8.0 and craft.run.passive_shield_cap==3,"Reach ceiling and shield cap preserved")
			check(physical.reach_at_spawn==8.0 if earned and path=="B" else physical.reach_at_spawn<0.0,"Ammo timing and bounded reach snapshot at creation")
			craft.retry()
			await quiet(craft)
			check(craft._utility.rank==1 and craft.qualification_attempt().entry.owned.has(token)==earned,"Retry preserves recovered part authority but resets run rank")
			var nav:=craft.get_node("Navigation")
			nav._pause()
			check(paused and nav.options.get_node("Settings").icon!=null and nav.options.get_node("Resume").has_focus(),"Pause offers styled Settings and focused Resume")
			nav._settings("Audio");nav._menu(true)
			check(nav.options.get_node("Settings").has_focus(),"Settings return restores its pause focus")
			nav._resume()
			check(not paused,"Resume keeps normal pause semantics")
			craft._show_results()
			var results:=craft.get_node("%FinalScore").get_parent().get_node_or_null("ResultsProgress")
			check(results!=null and results.has_node("RunRank") and results.has_node("RemainingRecovery"),"Actual current result panel distinguishes resources and sector recovery")
			if results!=null:check(results.get_index()>craft._retry_button.get_parent().get_index(),"Actual result actions appear before recovery details")
			await close_scene(craft)
			test_store.free()

func verify_result_visual()->void:
	var presentation:=preload("res://rc/results_progress.gd")
	var box:=VBoxContainer.new()
	var score:=Label.new();score.name="FinalScore";box.add_child(score)
	var actions:=HBoxContainer.new();actions.name="Actions";box.add_child(actions)
	root.add_child(box)
	var stats:={"tier":7,"peak":9,"ammo":1,"ammo_cap":2,"shield":0,"shield_cap":3,"spent":2}
	var id:=Fit.Utility.FLUX
	presentation.render(box,stats,[id],[],[],[id],true,false,false,175,true)
	var panel:=box.get_node("ResultsProgress")
	var row:=panel.get_node("Result_"+id)
	check(panel.get_index()>actions.get_index() and panel.get_node("RemainingRecovery").get_theme_color("font_color")==Color.WHITE,"Important actions precede details with high-contrast recovery text")
	check("Pending save" in row.get_child(1).text and row.get_child(0).modulate==Color.WHITE,"Pending result never claims permanent unlock and uses accessible gear glyph")
	check("tier 7" in panel.get_node("RunRank").get_child(1).text and "peak 9" in panel.get_node("RunRank").get_child(1).text,"Temporary rank and peak represented separately")
	presentation.render(box,stats,[id],[],[id],[],true,true,false,175,true)
	panel=box.get_node("ResultsProgress")
	check("Unlocked" in panel.get_node("Result_"+id).get_child(1).text and not panel.has_node("RemainingRecovery") and panel.get_index()>actions.get_index(),"Banked owned component distinct from remaining recovery; repeated render preserves action order")
	presentation.render(box,stats,[],[],[],[id],false,false,true,100,false)
	panel=box.get_node("ResultsProgress")
	check(not panel.has_node("Result_"+id) and not panel.has_node("RemainingRecovery"),"Lab never presents permanent reward")
	box.free()

func verify_persistent_fit()->void:
	var cold_profile:=Store.new()
	cold_profile.save_path=Scope.campaign_path()
	set_integrated(cold_profile)
	cold_profile.profile=cold_profile.fresh_profile()
	var path:=Fit.preference_path(cold_profile)
	check(not path.is_empty(),"Only canonical current profile has a durable preference path")
	var original:Dictionary=cold_profile.profile.duplicate(true)
	var desired:=Fit.current_draft(cold_profile)
	desired.secondary_path="A"
	desired.utility_path="B"
	check(Fit.inspect(cold_profile,Fit.ROUTE,desired,true).ok,"Test owned fitting is actually admissible")
	Fit.remember_valid_draft(cold_profile,Fit.ROUTE,desired)
	check(FileAccess.file_exists(path) and cold_profile.profile==original,"Durable preference sidecar is independent of career")
	var fresh_store:=Store.new()
	fresh_store.save_path=Scope.campaign_path()
	set_integrated(fresh_store)
	fresh_store.profile=original.duplicate(true)
	check(not fresh_store.has_meta(Fit.LAST_FIT_META) and Fit.last_valid_draft(fresh_store,Fit.ROUTE)==desired,"Cold store restores exact primary, secondary, utility and both paths")
	var invalid:=desired.duplicate(true)
	invalid.gear.primary="threadbeam"
	Fit.remember_valid_draft(fresh_store,Fit.ROUTE,invalid)
	check(Fit.last_valid_draft(fresh_store,Fit.ROUTE)==desired,"Invalid unowned selection cannot overwrite a valid preference")
	var isolated:=Store.new()
	isolated.save_path="user://c16-probe/another-profile.save"
	set_integrated(isolated)
	isolated.profile=original.duplicate(true)
	check(Fit.preference_path(isolated).is_empty() and Fit.last_valid_draft(isolated,Fit.ROUTE).is_empty(),"Noncanonical diagnostics cannot consume current saved fit")
	isolated.free()
	# Deliberately fail the real optional sidecar write, never the career.
	var pending:=desired.duplicate(true);pending.secondary_path="B";pending.utility_path="A"
	check(Fit.inspect(fresh_store,Fit.ROUTE,pending,true).ok,"Actual distinct owned fitting is admissible")
	var temporary:="%s.%d.tmp"%[path,OS.get_process_id()]
	var previous_hash:=FileAccess.get_sha256(path)
	var blocked:=not FileAccess.file_exists(temporary) and not DirAccess.dir_exists_absolute(temporary) and DirAccess.make_dir_absolute(temporary)==OK
	check(blocked,"Isolated fixture blocks exact temporary sidecar file with its own directory")
	if blocked:
		Fit.remember_valid_draft(fresh_store,Fit.ROUTE,pending)
		check(Fit.last_valid_draft(fresh_store,Fit.ROUTE)==pending and FileAccess.get_sha256(path)==previous_hash and fresh_store.profile==original,"Actual failed preference retains memory, previous disk bytes and career")
		check(DirAccess.remove_absolute(temporary)==OK,"Remove only isolated fixture's blocker")
		Fit.remember_valid_draft(fresh_store,Fit.ROUTE,pending)
		var retry_store:=Store.new();retry_store.save_path=Scope.campaign_path();set_integrated(retry_store);retry_store.profile=original.duplicate(true)
		check(Fit.last_valid_draft(retry_store,Fit.ROUTE)==pending and retry_store.profile==original,"Actual later identical valid fitting retries sidecar and cold store recall")
		retry_store.free()
	var deferred:=Fit.current_draft(fresh_store)
	var before_deferred:=FileAccess.get_sha256(path)
	fresh_store.save_path="user://c16-probe/another-profile.save"
	Fit.remember_valid_draft(fresh_store,Fit.ROUTE,deferred)
	check(Fit.preference_path(fresh_store).is_empty() and FileAccess.get_sha256(path)==before_deferred and fresh_store.profile==original,"Temporary noncanonical fitting cannot write canonical sidecar")
	fresh_store.save_path=Scope.campaign_path()
	Fit.remember_valid_draft(fresh_store,Fit.ROUTE,deferred)
	var deferred_store:=Store.new();deferred_store.save_path=Scope.campaign_path();set_integrated(deferred_store);deferred_store.profile=original.duplicate(true)
	check(Fit.last_valid_draft(deferred_store,Fit.ROUTE)==deferred and deferred_store.profile==original,"Same valid selection persists after return to canonical path")
	deferred_store.free()
	var file:=FileAccess.open(path,FileAccess.WRITE)
	file.store_string("{invalid")
	file.close()
	fresh_store.remove_meta(Fit.LAST_FIT_META)
	check(Fit.last_valid_draft(fresh_store,Fit.ROUTE).is_empty(),"Corrupted preference fails closed without altering career")
	file=FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify({"version":1,"draft":invalid}))
	file.close()
	check(Fit.last_valid_draft(fresh_store,Fit.ROUTE).is_empty(),"Syntactically valid but unowned preference is ignored")
	var stock:=Fit.current_draft(fresh_store)
	Fit.remember_valid_draft(fresh_store,Fit.ROUTE,stock)
	cold_profile.remove_meta(Fit.LAST_FIT_META)
	check(Fit.last_valid_draft(cold_profile,Fit.ROUTE)==stock and fresh_store.profile==original and cold_profile.profile==original,"Replaced preference reads cold and career remains unchanged")
	var lab:=preload("res://rc/test_lab.gd").fresh()
	check(lab!=null and Fit.preference_path(lab).is_empty(),"Lab never gets a persisted career preference path")
	if lab!=null:
		Fit.remember_valid_draft(lab,Fit.ROUTE,desired)
		check(Fit.last_valid_draft(lab,Fit.ROUTE).is_empty() and Fit.last_valid_draft(cold_profile,Fit.ROUTE)==stock,"Lab cannot consume or change career fitting")
		lab.free()
	Fit.remember_valid_draft(fresh_store,Fit.ROUTE,desired)
	cold_profile.free()
	fresh_store.free()

func verify()->void:
	verify_persistent_fit()
	verify_hardware_atlas()
	verify_mount_milestones()
	var fan_a := SecondaryArt.preview("missile_burst","A",5)
	var fan_b := SecondaryArt.preview("missile_burst","B",5)
	check(fan_a.rows.size()==3 and fan_b.rows.size()==3 and fan_a.rows[2].angle<fan_b.rows[2].angle, "Burst depiction follows the three actual precision or coverage angles")
	var sweep_a := SecondaryArt.preview("sweep_disc","A",5)
	var sweep_b := SecondaryArt.preview("sweep_disc","B",5)
	check(sweep_a.route.size()==34 and sweep_b.route.size()==34 and sweep_a.reach<sweep_b.reach, "Sweep depiction samples actual outward and return routes")
	var fast_rack: Dictionary = SecondaryArt.preview("warden_missile_rack","A",5).firing
	var slow_rack: Dictionary = SecondaryArt.preview("warden_missile_rack","B",5).firing
	check(fast_rack.half_angle<slow_rack.half_angle and fast_rack.guidance_delay<slow_rack.guidance_delay, "Rack preview keeps real lock and guidance differences")
	var near: Dictionary = SecondaryArt.preview("relay_pod","A",5).firing
	var far: Dictionary = SecondaryArt.preview("relay_pod","B",5).firing
	check(near.anchor<far.anchor and near.delay<far.delay and near.count==3 and far.count==3, "Relay preview keeps actual anchor and delay differences")
	var rail_a: Dictionary = SecondaryArt.preview("rail_capacitor","A",5).firing
	var rail_b: Dictionary = SecondaryArt.preview("rail_capacitor","B",5).firing
	check(rail_a.lead < rail_b.lead and rail_a.one_pierce and rail_b.one_pierce, "Rail model reads its real lead and contact profile")
	var narrow: Dictionary = SecondaryArt.preview("interceptor_pod","A",5).firing
	var wide: Dictionary = SecondaryArt.preview("interceptor_pod","B",5).firing
	check(narrow.range > wide.range and narrow.half_angle < wide.half_angle and narrow.cap == wide.cap, "Interceptor diagram reads the real cone and finite cap")
	var short_mark: Dictionary = SecondaryArt.preview("signal_dart","A",5).firing
	var long_mark: Dictionary = SecondaryArt.preview("signal_dart","B",5).firing
	check(short_mark.mark_seconds < long_mark.mark_seconds and short_mark.on_launch_damage==0, "Signal model reads actual mark windows and no immediate damage")
	var early: Dictionary = SecondaryArt.preview("anchor_shot","A",5).firing
	var planned: Dictionary = SecondaryArt.preview("anchor_shot","B",5).firing
	check(early.arm < planned.arm and early.half_length < planned.half_length, "Anchor model reads actual arming time and segment width")
	check(UtilityArt.LABELS.size()==8 and UtilityArt.LABELS.keys().all(func(id):return id in Fit.Modules.SLOT_MODULES.utility), "Six equipment bodies and two recovery components retain distinct visual symbols")
	var utility_draft := {"gear":{"utility":"reflection_lens","primary":"threadbeam","secondary":"missile_burst"},"utility_path":"A","secondary_path":"Stock"}
	check(UtilityArt.preview_id(utility_draft).is_empty(), "No icon promises an effect for an incompatible Threadbeam lens")
	utility_draft.gear.primary="pulse_cannon"
	check(UtilityArt.preview_id(utility_draft)=="reflection_lens", "Compatible Focus lens icon describes its real role")
	utility_draft.utility_path="Stock"
	check(UtilityArt.preview_id(utility_draft).is_empty(), "Neutral Stock has no active utility effect badge")
	root.size=Vector2i(720,960)
	var store:=Store.new()
	store.save_path=Scope.campaign_path()
	set_integrated(store)
	store.profile=store.fresh_profile()
	# Test-owned inventory only: no records, unlock grants or profile writes.
	for id in Fit.Modules.SLOT_MODULES.utility + ["threadbeam"]:
		if id not in store.profile.owned_modules: store.profile.owned_modules.append(id)
	var before:Dictionary=store.profile.duplicate(true)
	var high_box:=VBoxContainer.new()
	root.add_child(high_box)
	store.profile.settings["High contrast"]=true
	var high_button:=preload("res://rc/campaign_fit_view.gd").recovery_roadmap(high_box,store,175)
	high_button.pressed.emit()
	var high_icon:TextureRect=high_box.find_child("Recovery_pulse_cannon",true,false).get_child(0)
	check(high_icon.modulate==Color.WHITE and high_icon.custom_minimum_size==Vector2(49,49),"175% high contrast recovery icon uses white distinct glyph")
	high_box.free()
	store.profile.settings=before.settings.duplicate(true)
	check(store.profile==before,"Roadmap does not mutate career on display")
	Route.open_normal_title(self,store)
	await scene_changed
	var menu:=current_scene
	if not menu.options.has_node("StartNormalRouteQualification"):
		menu.options.get_node("Campaign").pressed.emit()
		await process_frame
	menu.options.get_node("StartNormalRouteQualification").pressed.emit()
	await scene_changed
	var normal_menu:=current_scene
	check(normal_menu.options.has_node("LaunchLiveRoute"),"Actual Normal campaign launch authority")
	launch_shell(normal_menu.options,"LaunchLiveRoute")
	var cold_source:OptionButton=normal_menu.options.find_child("FitSource",true,false)
	var cold_secondary:OptionButton=normal_menu.options.find_child("FitSecondaryPath",true,false)
	var cold_utility:OptionButton=normal_menu.options.find_child("FitUtilityPath",true,false)
	check(cold_source.get_selected_metadata()==-3 and cold_secondary.get_selected_metadata()=="A" and cold_utility.get_selected_metadata()=="B","Actual cold Normal Hangar selects durable saved paths")
	cold_source.select(0);cold_source.item_selected.emit(0)
	check(cold_secondary.get_selected_metadata()=="Stock" and cold_utility.get_selected_metadata()=="Stock","Equipped remains distinct from saved preference")
	var normal_utility: OptionButton = normal_menu.options.find_child("FitUtility", true, false)
	var normal_path: OptionButton = normal_menu.options.find_child("FitUtilityPath", true, false)
	_select_value(normal_utility, Fit.Utility.SHIELD)
	check(normal_path.is_item_disabled(0) and normal_path.is_item_disabled(1) and not normal_path.is_item_disabled(2) and normal_path.selected==0,
		"Normal preserves the selected path and shows the one legal shield retrieval path")
	check(normal_menu.options.find_child("LaunchLiveRoute", true, false).disabled, "Inadmissible shield stock does not launch")
	var shield_b:Button=normal_menu.options.find_child("FitUtilityPathCards",true,false).get_node("ChoiceB/SelectB")
	shield_b.pressed.emit()
	check(normal_path.selected==2 and shield_b.button_pressed,"Direct B choice updates exact selected path")
	check(not normal_menu.options.find_child("LaunchLiveRoute", true, false).disabled, "Passive shield retrieval B stays launchable")
	normal_menu.options.find_child("CompareEquippedFit",true,false).pressed.emit()
	var comparison: Label = normal_menu.options.find_child("FitComparison",true,false)
	check(comparison.visible and "Path stats · Stock or rank 5 preview" in comparison.text,"Normal comparison labels independent rank preview")
	check(comparison.visible and "preview tier 18" in comparison.text and "Secondary stock: 2 → 2" in comparison.text,
		"Comparison reports representative count and true equipped versus selected charge stocks")
	var rank: SpinBox = normal_menu.options.find_child("PreviewWeaponTier",true,false)
	rank.value=7
	check("preview tier 7" in comparison.text, "Comparison follows preview without changing the actual fit")
	var scene:=Node.new()
	root.add_child(scene)
	var result_action:=Button.new()
	result_action.text="Continue to next sector"
	scene.add_child(result_action)
	for spec in [["ExpertJourneyBriefing","LaunchExpertStage",8],["FullBulletBriefing","LaunchFullBulletStage",3],["ExpertBulletShell","LaunchExpertBulletShell",8]]:
		# Exercise the common live shell without inventing record or unlock
		# authority. R37 and the full campaign cover the real mode admissions.
		var remembered:=Fit.last_valid_draft(store,Fit.ROUTE)
		var holder:=CurrentJourney.new()
		holder._store=store
		holder._briefing_scale_override=130
		var calls:=[0,{}]
		var admit:=func(fit:Dictionary):calls[0]+=1;calls[1]=fit;return null
		result_action.grab_focus()
		check(holder._build_briefing(scene,Fit.ROUTE,Fit.current_draft(store),admit,null,{"panel":spec[0],"launch_name":spec[1],"entry":spec[2]}),"Current shared mode briefing")
		var panel:=scene.get_node_or_null(spec[0])
		if panel==null:continue
		check(result_action.focus_mode==Control.FOCUS_NONE,"Underlying result action cannot receive focus during fitting")
		var launch:=launch_shell(panel,spec[1])
		var fit_source:OptionButton=panel.find_child("FitSource",true,false)
		var prev_utility:OptionButton=panel.find_child("ExpertFitUtility",true,false)
		check(not remembered.is_empty() and fit_source.get_selected_metadata()==-3 and prev_utility.get_selected_metadata()==remembered.gear.utility,"Last valid fitting offered directly without changing saved gear")
		fit_source.select(0);fit_source.item_selected.emit(0)
		check(prev_utility.get_selected_metadata()==Fit.current_draft(store).gear.utility,"Explicit equipped source switches in the same Hangar")
		var compare:Button=panel.find_child("CompareEquippedFit",true,false)
		var compare_text:Label=panel.find_child("FitComparison",true,false)
		check(compare!=null and compare_text!=null and not compare_text.visible,"Shared numerical comparison collapsed")
		compare.pressed.emit()
		check(compare_text.visible and "preview tier 18" in compare_text.text and "Path stats · Stock or rank 5 preview" in compare_text.text,"Alternate mode uses actual same comparison")
		var primary:=panel.find_child("ExpertFitPrimary",true,false) as OptionButton
		var owned:=primary.selected
		var locked:=range(primary.item_count).filter(func(i):return primary.is_item_disabled(i))
		check(not locked.is_empty(),"Visible unowned equipment is locked")
		if not locked.is_empty():
			primary.select(locked[0]);primary.item_selected.emit(locked[0]);launch.pressed.emit()
			check(launch.disabled and calls[0]==0,"Disabled choice cannot reach mode admission")
		primary.select(owned);primary.item_selected.emit(owned);launch.pressed.emit()
		check(launch.disabled and launch.text=="Preparing sector…" and calls[0]==0,"Immediate preparation feedback before any expensive admission")
		launch.pressed.emit() # repeated confirm cannot start another admission
		await process_frame;await process_frame;await process_frame
		check(calls[0]==1 and calls[1].gear==Fit.current_draft(store).gear,"Shared preview does not rewrite the exact admitted gear")
		var utility: OptionButton = panel.find_child("ExpertFitUtility",true,false)
		var path: OptionButton = panel.find_child("ExpertUtilityPath",true,false)
		_select_value(utility, Fit.Utility.ENGINE)
		var engine_stock:Label=panel.find_child("ExpertUtilityPathCards",true,false).get_node("ChoiceStock/Effect")
		check("125% steering" in engine_stock.text,"Engine Stock shows its real steering bonus")
		var engine_b:Button=panel.find_child("ExpertUtilityPathCards",true,false).get_node("ChoiceB/SelectB")
		engine_b.pressed.emit()
		check(path.selected==2 and engine_b.button_pressed,"Alternate mode direct B selection updates exact path")
		check("145% transit, 110% firing" in compare_text.text,"Actual Engine B path values used, separate from preview weapon tier")
		_select_value(utility, Fit.Utility.Focus.ID)
		check(utility.get_item_text(utility.selected) == "Focus Lens" and path.is_item_disabled(0) and not path.is_item_disabled(1),
			"Former Reflection Lens has a real Core role and no misleading Stock path")
		_select_value(path, "A")
		check(not launch.disabled, "Owned compatible Focus Lens path launches")
		_select_value(primary, "threadbeam")
		check(launch.disabled and path.is_item_disabled(1) and path.is_item_disabled(2), "Threadbeam cannot select a projectile-spread path")
		check("Threadbeam" in path.get_popup().get_item_tooltip(1), "Disabled option tells the player how to fix the pairing")
		_select_value(primary, "pulse_cannon")
		check(not launch.disabled and path.selected == 1, "Fix pairing without silently switching the selected utility path")
		_select_value(utility, Fit.Utility.Induction.ID)
		var secondary_path: OptionButton = panel.find_child("ExpertSecondaryPath",true,false)
		var secondary_a:Button=panel.find_child("ExpertSecondaryPathCards",true,false).get_node("ChoiceA/SelectA")
		secondary_a.pressed.emit()
		check(secondary_path.selected==1 and secondary_a.button_pressed,"Direct secondary selection preserves A/B authority")
		check(launch.disabled and path.is_item_disabled(1), "Induction cannot attach to a ranked secondary")
		_select_value(secondary_path, "Stock")
		check(not launch.disabled and not path.is_item_disabled(1), "Stock compatible secondary restores admitted Induction")
		panel.find_child("Back",true,false).pressed.emit()
		await process_frame
		check(result_action.has_focus() and result_action.focus_mode==Control.FOCUS_ALL,"Back without explicit opener restores actual focused result action")
	check(store.profile==before,"Hangar does not mutate career save")
	check(Fit.Modules.ACTIVE_UTILITIES.size()==6 and Fit.Modules.RIG_UPGRADES.size()==2,"Six active utility bodies and two distinct recovery upgrades")
	await verify_rig_upgrade_admission()
	verify_result_visual()
	print("Q15 current shared Hangar presentations=4 failures=%d"%failures)
	scene.free()
	await close_scene(current_scene)
	store.free()
	await process_frame
	quit(int(failures>0))


func _select_value(picker: OptionButton, value: String) -> void:
	for i in picker.item_count:
		if picker.get_item_metadata(i) == value:
			picker.select(i)
			picker.item_selected.emit(i)
			return
	check(false, "Expected selection is present: " + value)
