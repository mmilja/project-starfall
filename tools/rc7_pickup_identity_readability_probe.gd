extends "rc7_dense_effects_readability_probe.gd"
## Genuine falling pickups and accepted benefit feedback, plus isolated
## production-renderer art gallery. No synthetic rewards or ownership changes.
const PickupArt := preload("res://combat/pickup_presentation.gd")
const Gear := preload("res://profile/module_catalog.gd")
const PickupRange := preload("res://combat/weapon_range.gd")
const PickupState := preload("res://combat/run_state.gd")
const DROP_ROUTES:=["orbital_defense","dead_colony","the_hive","final_armada"]
const DROP_SEARCH_STEPS:=7200
var drop_rows:Array[Dictionary]=[]
var benefit_rows:Array[Dictionary]=[]
var drop_coverage:Array[Dictionary]=[]
var gallery_rows:Array[Dictionary]=[]
var observed_drops:Dictionary={}
var observed_benefits:Dictionary={}
var observed_capsules:Dictionary={}

class ArtGallery:
	extends Node2D
	const Art := preload("res://combat/pickup_presentation.gd")
	const Catalog := preload("res://profile/module_catalog.gd")
	const RangeArt := preload("res://combat/weapon_range.gd")
	const BG:=Color("050c19")
	var style:="standard"
	func _draw()->void:
		draw_rect(Rect2(0,0,720,960),BG)
		var high:bool=style=="contrast"
		var reduced:bool=style=="reduced" or style=="low"
		draw_string(ThemeDB.fallback_font,Vector2(24,30),"ART ONLY / ORIGINAL PHYSICAL DROP RENDERER",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color.WHITE)
		for kind in 4:
			var at:=Vector2(90+160*kind,105)
			Art.icon(self,at,kind,RangeArt.PICKUP_COLORS[kind],high)
			draw_string(ThemeDB.fallback_font,at+Vector2(-45,40),["Tier","Shield","Charge","Score"][kind],HORIZONTAL_ALIGNMENT_CENTER,90,14,Color.WHITE)
		draw_string(ThemeDB.fallback_font,Vector2(24,190),"Capsule / separate exact 16 px glyph reference",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color.WHITE)
		for row in Art.GEAR_SLOTS.size():
			var ids:Array=Catalog.SLOT_MODULES[Art.GEAR_SLOTS[row]]
			for column in ids.size():
				var id:=StringName(ids[column])
				var at:=Vector2(53+88*column,280+190*row)
				var ink:Color=Art.gear_ink(id,high)
				Art.capsule(self,at,ink,.25,reduced,id)
				draw_texture_rect_region(Art.gear_atlas(),Rect2(at+Vector2(-8,47),Vector2(16,16)),Rect2(Art.gear_symbol_source(id)),ink)
				draw_string(ThemeDB.fallback_font,at+Vector2(-20,-32),str(row+1)+"."+str(column+1),HORIZONTAL_ALIGNMENT_CENTER,40,13,Color.WHITE)

func capture_falling(scene:Sortie,item,gear:bool)->void:
	var before:Dictionary=projectile_state(scene)
	var was_processing:bool=scene._fittings.is_processing()
	scene._fittings.set_process(false)
	var at:Vector2=item.position
	var row:Dictionary={"route":scene.sector_id,"source":scene.private_strategy_manifest().source_signature,
		"receipts_sha256":before.game.receipts_sha256,"time":scene.run.elapsed_time,"at":str(at),
		"birth_at":str(item.birth_position),"birth_time":item.birth_time,"gear":gear,"styles":[]}
	var label:String=""
	if gear:
		row.merge({"gear_id":str(item.id),"category":PickupArt.gear_slot(item.id),"proof":str(item.proof)})
		label="gear-"+str(item.id)
	else:
		row.merge({"kind":item.kind,"origin_id":str(item.origin_id),"proof":str(item.provenance),"physical":item.physical})
		label="kind-"+str(item.kind)
	set_style(scene,"standard")
	var original:Image=await rendered(scene)
	var full:=Rect2i(Vector2i.ZERO,original.get_size())
	var standard_hash:String=region_hash(original,full)
	for style:String in ["standard","contrast","reduced","low"]:
		set_style(scene,style)
		var image:Image=await rendered(scene)
		var area:Rect2i=roi(scene,image,at,36.0 if gear else 22.0)
		row.styles.append({"style":style,"full_sha256":region_hash(image,full),"roi_sha256":region_hash(image,area),"roi":str(area)})
		save_png(image,scene.sector_id+"-falling-"+label+"-"+style)
		set_style(scene,"standard")
		var restored:Image=await rendered(scene)
		check(region_hash(restored,full)==standard_hash,"Actual falling pickup Standard restored "+label+" "+style)
		if style!="standard":save_png(restored,scene.sector_id+"-falling-"+label+"-restored-"+style)
	set_style(scene,"standard")
	scene._fittings.set_process(was_processing)
	check(projectile_state(scene)==before,"Actual falling source/receipts/state unchanged by style sampling")
	check(row.styles.size()==4,"Four real graphical falling pickup styles")
	row["restored_full_sha256"]=standard_hash
	drop_rows.append(row)

func capture_benefit(scene:Sortie,receipt:Dictionary,removed:Array)->void:
	var kind:int=receipt.kind
	var before:Dictionary=receipt.before
	var after:Dictionary=receipt.after
	var actual_kind:int=PickupState.Pickup.SCORE if kind==PickupState.Pickup.WEAPON and int(before.primary)==int(after.primary) else kind
	var label:String="benefit-"+str(kind)+"-as-"+str(actual_kind) if before!=after else "no-benefit-"+str(kind)
	if observed_benefits.has(label):return
	var candidates:Array=[]
	for item in removed:
		if item.kind==kind and item.physical and not str(item.origin_id).is_empty() and not str(item.provenance).is_empty():candidates.append(item)
	if candidates.size()!=1:return # no unambiguous actual physical source; keep sampling
	var item=candidates[0]
	var visual:Array=[]
	for event:Dictionary in scene._range._visual_events:
		if event.recovery and absf(float(event.time)-scene.run.elapsed_time)<0.00001:visual.append(event)
	var row:Dictionary={"label":label,"route":scene.sector_id,"kind":kind,"actual_kind":actual_kind,
		"origin_id":str(item.origin_id),"proof":str(item.provenance),"at":str(item.position),
		"birth_at":str(item.birth_position),"before":before,"after":after,"time":scene.run.elapsed_time,
		"source":scene.private_strategy_manifest().source_signature,
		"receipts_sha256":snapshot(scene).receipts_sha256,"styles":[]}
	if before==after:
		# Only measure once an unambiguous consumed physical pickup had no
		# actual benefit and no coincident recovery feedback from another item.
		for event:Dictionary in visual:
			if event.at==item.position and event.ink==PickupRange.PICKUP_COLORS[actual_kind]:
				check(false,"Actual consumed no-benefit pickup produced false matching recovery feedback")
				return
		if not visual.is_empty():return # unrelated simultaneous accepted benefit
		row["feedback_present"]=false
	else:
		var matching:Array=[]
		for event:Dictionary in visual:
			if event.at==item.position and event.ink==PickupRange.PICKUP_COLORS[actual_kind]:matching.append(event)
		if matching.size()!=1:
			var at_item:=false
			for event:Dictionary in visual:
				if event.at==item.position:at_item=true
			if visual.is_empty() or at_item:
				check(false,"Actual accepted physical pickup lacks matching outcome feedback")
			return # unrelated simultaneous accepted pickups remain ambiguous
		var state:Dictionary=projectile_state(scene)
		var pixel_start:int=pixel_cases.size()
		await compare_event(scene,matching[0],label)
		check(projectile_state(scene)==state,"Actual accepted pickup frozen projectile/source/receipt values unchanged")
		row["styles"]=pixel_cases.slice(pixel_start)
		row["feedback_present"]=true
		row["actual_ink"]=str(matching[0].ink)
	observed_benefits[label]=true
	benefit_rows.append(row)

func capture_gear_benefit(scene:Sortie,id:String,removed:Array,pending_before:Dictionary)->void:
	var label:="gear-benefit-"+id
	if observed_benefits.has(label) or pending_before.has(id) or not scene.run.pending_unlocks.has(id):return
	var candidates:Array=[]
	for item in removed:
		if str(item.id)==id and not str(item.proof).is_empty():candidates.append(item)
	if candidates.size()!=1:return
	var item=candidates[0]
	var matching:Array=[]
	for event:Dictionary in scene._range._visual_events:
		if event.recovery and absf(float(event.time)-scene.run.elapsed_time)<0.00001 and event.at==item.position and event.ink==PickupArt.gear_ink(item.id,false):matching.append(event)
	if matching.size()!=1:
		var at_item:=false
		for event:Dictionary in scene._range._visual_events:
			if event.recovery and absf(float(event.time)-scene.run.elapsed_time)<0.00001 and event.at==item.position:at_item=true
		if at_item:check(false,"Actual accepted gear recovery has mismatched feedback")
		return
	var state:Dictionary=projectile_state(scene)
	var pixel_start:int=pixel_cases.size()
	await compare_event(scene,matching[0],label)
	check(projectile_state(scene)==state,"Actual gear recovery frozen projectile/source/receipt values unchanged")
	observed_benefits[label]=true
	benefit_rows.append({"label":label,"route":scene.sector_id,"gear_id":id,"category":PickupArt.gear_slot(item.id),
		"proof":str(item.proof),"at":str(item.position),"birth_at":str(item.birth_position),
		"before_pending":pending_before,"after_pending":scene.run.pending_unlocks.duplicate(true),
		"time":scene.run.elapsed_time,"source":scene.private_strategy_manifest().source_signature,
		"receipts_sha256":state.game.receipts_sha256,"feedback_present":true,"actual_ink":str(matching[0].ink),
		"styles":pixel_cases.slice(pixel_start)})

func observe_drops(scene:Sortie)->void:
	var applied:Array[Dictionary]=[]
	var acquired:Array[String]=[]
	var on_pickup:=func(kind:int,before:Dictionary,after:Dictionary):applied.append({"kind":kind,"before":before,"after":after})
	var on_gear:=func(id:StringName,_label:String):acquired.append(str(id))
	scene.run.pickup_applied.connect(on_pickup)
	scene._range.equipment_collected.connect(on_gear)
	var samples:=0
	var seen_kinds:Dictionary={}
	var seen_gear:Dictionary={}
	for tick in DROP_SEARCH_STEPS:
		if not scene.run.is_alive() or scene._terminal!=null:break
		applied.clear();acquired.clear()
		var old_pickups:Array=scene._range._pickups.duplicate()
		var old_capsules:Array=scene._range._capsules.duplicate()
		var pending_before:Dictionary=scene.run.pending_unlocks.duplicate(true)
		pilot_step(scene,false)
		if not scene.run.is_alive():break
		var removed:Array=[]
		for item in old_pickups:
			if not scene._range._pickups.has(item):removed.append(item)
		for receipt:Dictionary in applied:
			await capture_benefit(scene,receipt,removed)
		var removed_capsules:Array=[]
		for item in old_capsules:
			if not scene._range._capsules.has(item):removed_capsules.append(item)
		for id:String in acquired:
			await capture_gear_benefit(scene,id,removed_capsules,pending_before)
		for item in scene._range._pickups:
			if not item.physical or str(item.origin_id).is_empty() or str(item.provenance).is_empty() or not scene.field_rect.has_point(item.position):continue
			samples+=1
			seen_kinds[item.kind]=true
			if not observed_drops.has(item.kind):
				observed_drops[item.kind]=true
				await capture_falling(scene,item,false)
		for item in scene._range._capsules:
			if str(item.id).is_empty() or str(item.proof).is_empty() or not scene.field_rect.has_point(item.position):continue
			seen_gear[str(item.id)]=true
			if not observed_capsules.has(str(item.id)):
				observed_capsules[str(item.id)]=true
				await capture_falling(scene,item,true)
		if not failures.is_empty():break
	release_controls(scene)
	scene.run.pickup_applied.disconnect(on_pickup)
	scene._range.equipment_collected.disconnect(on_gear)
	var trace_counts:Dictionary={}
	for event:Dictionary in scene._range.capsule_trace:
		var outcome:String=event.outcome
		trace_counts[outcome]=int(trace_counts.get(outcome,0))+1
	drop_coverage.append({"route":scene.sector_id,"sampled_physical_pickups":samples,"observed_kinds":seen_kinds.keys(),
		"observed_capsules":seen_gear.keys(),"capsule_trace_counts":trace_counts,"elapsed":scene.run.elapsed_time,
		"alive":scene.run.is_alive(),"terminal_reached":scene._terminal!=null})

func gallery_mask(image:Image,rect:Rect2i)->PackedInt32Array:
	var result:=PackedInt32Array()
	for y in range(rect.size.y):
		for x in range(rect.size.x):
			var c:Color=image.get_pixel(rect.position.x+x,rect.position.y+y)
			var delta:float=absf(c.r-ArtGallery.BG.r)+absf(c.g-ArtGallery.BG.g)+absf(c.b-ArtGallery.BG.b)
			if delta>=0.25:result.append(y*rect.size.x+x)
	return result

func mask_iou(a:PackedInt32Array,b:PackedInt32Array)->float:
	var overlap:=0
	for p:int in a:
		if b.has(p):overlap+=1
	var total:int=a.size()+b.size()-overlap
	return float(overlap)/float(total) if total>0 else 0.0

func capture_original_gallery()->void:
	var canvas:=CanvasLayer.new()
	canvas.layer=100
	root.add_child(canvas)
	var gallery:=ArtGallery.new()
	canvas.add_child(gallery)
	for style:String in ["standard","contrast","reduced","low"]:
		gallery.style=style
		gallery.queue_redraw()
		await frames(3)
		await RenderingServer.frame_post_draw
		var image:Image=root.get_texture().get_image()
		check(image.get_size()==Vector2i(720,960),"Actual 1:1 native artwork gallery frame")
		save_png(image,"original-pickup-art-"+style)
		var ordinary:Array=[]
		for kind in 4:
			var at:=Vector2i(90+160*kind,105)
			var rect:=Rect2i(at-Vector2i(16,16),Vector2i(32,32))
			ordinary.append({"kind":kind,"rect":str(rect),"sha256":region_hash(image,rect),"mask_pixels":gallery_mask(image,rect).size()})
		var gear_rows:Array=[]
		var masks:Array[PackedInt32Array]=[]
		for row in PickupArt.GEAR_SLOTS.size():
			var ids:Array=Gear.SLOT_MODULES[PickupArt.GEAR_SLOTS[row]]
			for column in ids.size():
				var id:=StringName(ids[column])
				var at:=Vector2i(53+88*column,280+190*row)
				var glyph:=Rect2i(at+Vector2i(-8,47),Vector2i(16,16))
				var capsule:=Rect2i(at-Vector2i(23,23),Vector2i(46,46))
				var mask:PackedInt32Array=gallery_mask(image,glyph)
				masks.append(mask)
				gear_rows.append({"id":str(id),"category":row,"glyph_rect":str(glyph),"glyph_sha256":region_hash(image,glyph),
					"capsule_rect":str(capsule),"capsule_sha256":region_hash(image,capsule),"mask_pixels":mask.size()})
		var pairs:Array=[]
		for i in masks.size():
			for j in range(i+1,masks.size()):
				pairs.append({"a":gear_rows[i].id,"b":gear_rows[j].id,"same_category":gear_rows[i].category==gear_rows[j].category,
					"mask_iou":mask_iou(masks[i],masks[j]),"same_glyph_pixels":gear_rows[i].glyph_sha256==gear_rows[j].glyph_sha256})
		pairs.sort_custom(func(a:Dictionary,b:Dictionary)->bool:return float(a.mask_iou)>float(b.mask_iou))
		check(ordinary.size()==4 and gear_rows.size()==22 and pairs.size()==231,"Actual original artwork gallery covers four drop sprites and 22 equipment glyphs")
		gallery_rows.append({"style":style,"art_only":true,"actual_scale":"32px ordinary / 16px glyph",
			"full_sha256":region_hash(image,Rect2i(Vector2i.ZERO,image.get_size())),"ordinary":ordinary,"gear":gear_rows,
			"pairs":pairs,"human_recognition_qualified":false})
	canvas.free()
	await frames(2)

func verify()->void:
	if not check(Scope.cyclic_active(),"Expected exact cyclic exported current entry"):quit(2);return
	if not check(not logic_only and DisplayServer.get_name()!="headless","Expected graphical renderer for falling pickup witness"):quit(2);return
	var fixture:String=OS.get_environment("PERF_FIXTURE")
	if not check(FileAccess.get_sha256(fixture)==FIXTURE_SHA,"Pinned generated profile"):quit(2);return
	output_dir=OS.get_environment("RC7_PICKUP_IDENTITY_CAPTURE_DIR")
	if not check(not output_dir.is_empty() and DirAccess.make_dir_recursive_absolute(output_dir)==OK,"Native pickup evidence output directory"):quit(2);return
	root.size=Vector2i(720,960)
	live=root.get_node("LocalProfile");live_before=live.profile.duplicate(true)
	store=Store.new();store.save_path=Scope.campaign_path()
	for key in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(key,true)
	store.profile=store._read_valid(fixture)
	if not check(not store.profile.is_empty(),"Actual validated historical profile"):await finish();quit(2);return
	profile_before=store.profile.duplicate(true)
	save_existed=FileAccess.file_exists(store.save_path)
	save_sha=FileAccess.get_sha256(store.save_path) if save_existed else ""
	for route:String in DROP_ROUTES:
		var scene:Sortie=await open_route(route)
		if scene==null:break
		set_style(scene,"standard")
		await observe_drops(scene)
		await leave(scene)
		if not failures.is_empty():break
	await capture_original_gallery()
	live.profile.settings=live_before.settings
	var unchanged:bool=store.profile==profile_before and live.profile==live_before and FileAccess.file_exists(store.save_path)==save_existed and (not save_existed or FileAccess.get_sha256(store.save_path)==save_sha) and FileAccess.get_sha256(fixture)==FIXTURE_SHA
	check(unchanged,"Fixture, save bytes and memory unchanged")
	check(sources.size()==DROP_ROUTES.size() and drop_coverage.size()==DROP_ROUTES.size() and gallery_rows.size()==4,"All requested genuine routes and original artwork gallery styles accounted for")
	print("PICKUP IDENTITY WITNESS "+JSON.stringify({"engine":Engine.get_version_info().string,"display":DisplayServer.get_name(),
		"renderer":RenderingServer.get_video_adapter_name(),"logic_only":logic_only,"sources":sources,"coverage":drop_coverage,
		"falling":drop_rows,"benefits":benefit_rows,"gallery":gallery_rows,"profile_unchanged":unchanged,"failures":failures,
		"production_mutation":false,"human_recognition_qualified":false}))
	await finish()
	quit(int(not failures.is_empty()))
