extends SceneTree
# Actual exported project; no profile mutation beyond ordinary disposable boot.
func _initialize()->void:
	call_deferred("_run")

func _run()->void:
	var status:=change_scene_to_file("res://rc/private_core_entry.tscn")
	if status!=OK:quit(1);return
	for i in 12:
		await process_frame
		if current_scene!=null and current_scene.has_method("campaign_tabs_control"):break
	var title:=current_scene
	if title==null or not title.has_method("campaign_tabs_control"):quit(2);return
	await process_frame;await process_frame
	var menu_cost:Array[float]=[]
	var back_cost:Array[float]=[]
	for i in 31:
		var start:=Time.get_ticks_usec()
		var menu:Button=title.options.get_node("Campaign")
		menu.pressed.emit()
		menu_cost.append((Time.get_ticks_usec()-start)/1000.0)
		await process_frame;await process_frame
		start=Time.get_ticks_usec()
		var back:Button=title.campaign_back_control()
		back.pressed.emit()
		back_cost.append((Time.get_ticks_usec()-start)/1000.0)
		await process_frame;await process_frame
	var Console:=load("res://rc/console_theme.gd")
	var samples:=[]
	var parent:=Control.new();root.add_child(parent)
	var receipt:=[]
	for ceramic in [true,false]:
		for scale in [100,125,150,175]:
			Console.apply(parent,scale,ceramic)
			var theme:=parent.theme
			var row:Dictionary={"ceramic":ceramic,"scale":scale,"font_size":theme.default_font_size}
			for key in ["normal","hover","pressed","disabled","focus","panel"]:
				var box:=theme.get_stylebox(key,"PanelContainer" if key=="panel" else "Button") as StyleBoxFlat
				var facts:Dictionary={}
				for prop in box.get_property_list():
					if prop.usage&PROPERTY_USAGE_STORAGE and prop.name not in ["resource_name","resource_path","resource_local_to_scene","script"]:
						facts[prop.name]=var_to_str(box.get(prop.name))
				row[key]=facts
			receipt.append(row)
		for j in 3:
			var start:=Time.get_ticks_usec()
			for i in 3000:Console.apply(parent,100,ceramic)
			samples.append({"ceramic":ceramic,"ms":(Time.get_ticks_usec()-start)/1000.0})
	print("THEME_COST ",JSON.stringify({"campaign_ms":menu_cost,"back_ms":back_cost,"construct":samples,"receipt":receipt}))
	parent.queue_free();await process_frame
	quit(0)
