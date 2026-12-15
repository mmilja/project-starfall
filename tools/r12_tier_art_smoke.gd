extends "c29r_horizon_qualification_smoke.gd"
const Art := preload("res://art/vanguard/tier_visual.gd")
const Preview := preload("res://rc/fit_preview.gd")
const Lab := preload("res://rc/test_lab.gd")
const Scope := preload("res://rc/private_scope.gd")
const Ship := preload("res://prototype/vanguard.gd")

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	check(Scope.editor_requested(),"Private source scope")
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var store:=Lab.fresh()
	if store==null:quit(1);return
	var before:Dictionary=store.profile.duplicate(true)
	var preview:=Preview.new();root.add_child(preview)
	var rows:=0
	var actual_fired:=0
	for module in Fit.Modules.SLOT_MODULES.primary:
		var draft:=Fit.current_draft(store)
		draft.gear.primary=module
		var scene:=Lab.mount(store,"Expert",Fit.ROUTE,1,draft) as Sortie
		if scene==null:check(false,"Mount real Expert fitting "+module);quit(1);return
		root.add_child(scene)
		scene.set_physics_process(false);scene._ship.set_physics_process(false)
		check(scene.run.primary_tier==1 and scene.run.primary_tier_cap==15,"Actual Expert entry and ladder")
		var at:=scene._ship.position
		var muzzle:Transform2D=scene._muzzle.global_transform
		var box:=scene.field_rect
		var fire:=scene.control_action(&"primary_fire")
		for tier in range(1,16):
			var model:=Art.describe(module,tier)
			preview.set_preview_tier(tier);preview.set_draft(draft)
			check(preview._valid and preview.tier_model==model and preview._fittings._core_rank_visual.model==model,"Actual Hangar art matches live model")
			check(scene._fittings._core_rank_visual.model==model and scene.run.primary_tier==tier and model.tier==tier,"Actual accepted rank art")
			if module=="threadbeam" and tier>3:
				var profile:=Art.ExpertBeam.rank(tier) if tier>10 else Art.Beam.rank(tier)
				check(model.beam==profile and model.label==profile.label,"Canonical beam row")
			elif tier>3:
				check(model.label==scene._cannon.feature_label(tier) and not model.events.is_empty(),"Actual enabled canonical firing row")
			# Actual cannon emission or beam advance from the real equipped
			# muzzle, not a bespoke visual projectile. This is diagnostic
			# contact-isolated rank-by-rank proof, not a campaign clear.
			scene._cannon.reset()
			scene._cannon.require_fresh_fire()
			Input.action_press(fire)
			if module=="threadbeam":
				scene._advance_beam(STEP,muzzle,box)
				check(scene._beam_visible,"Actual beam emits")
				if scene._beam_visible:actual_fired+=1
				scene._reset_beam()
			else:
				scene._cannon.advance(STEP,muzzle,box,Callable(),tier,Callable())
				var fired:=scene._cannon.pulses.any(func(shot):return shot.launch_tier==tier)
				check(fired,"Actual rank projectile launch");actual_fired+=int(fired)
			Input.action_release(fire)
			check(scene._ship.position==at and scene._muzzle.global_transform==muzzle and Ship.CONTACT_RADIUS==12.0,"Rank visuals preserve hull geometry")
			scene._fittings.set_reduced_effects(tier%2==0)
			check(scene._fittings._core_rank_visual.model==model,"Reduced effects preserve fitting rank and profile")
			if tier<15:
				# Actual physical collection of a diagnostic falling pickup.
				scene._range._pickups.append(scene._range._pickup_at(Run.Pickup.WEAPON,at))
				scene._range.advance_pickups(STEP,box,at,at)
				check(scene.run.primary_tier==tier+1,"Actual swept pickup raises rank")
			rows+=1
		scene.run.advance(.1)
		scene.run.queue_core_contact(Run.ContactSource.BOLT,1,&"r12-rank-loss",&"Diagnostic contact")
		scene.run.settle_core_contacts()
		check(scene.run.primary_tier==14 and scene._fittings._core_rank_visual.model==Art.describe(module,14),"Actual accepted hit immediately downgrades ship art")
		check(scene._ship.position==at and scene._muzzle.global_transform==muzzle,"Damage rank loss keeps contact geometry")
		scene.queue_free();await process_frame
	check(store.profile==before and live.profile==untouched and actual_fired==90,"All paired tiers and no bank")
	print("R12 actual six weapon tier fittings and preview rows=%d fired=%d failures=%d"%[rows,actual_fired,failures])
	preview.queue_free();await process_frame;store.free();quit(int(failures>0))
