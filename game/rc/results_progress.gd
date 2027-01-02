extends RefCounted
## Pure result presentation: callers supply facts from frozen attempt and bank
## state. Drawing this panel never grants a reward or advances a record.
const Console:=preload("res://rc/console_theme.gd")
const Gear:=preload("res://combat/pickup_presentation.gd")
const View:=preload("res://rc/campaign_fit_view.gd")

# Terminal salvage presentation only. The caller retains authoritative part
# identity, signal ownership and the original selection/settlement callbacks.
static func style_salvage_choice(button:Button,source:Node,id:String,percent:int)->VBoxContainer:
	var upgrade:=Gear.Modules.rig_upgrade_label(id)
	button.text=upgrade if not upgrade.is_empty() else View.module_label(id)
	button.accessibility_name=button.text
	var effect:String=Gear.Modules.EFFECTS.get(id,button.text)
	if not upgrade.is_empty():effect="Standard Rig upgrade. "+effect
	button.tooltip_text=effect
	button.accessibility_description=effect
	var results:=button.get_parent() as VBoxContainer
	if results==null:return null
	if not results.has_meta("current_salvage_presentation"):
		results.set_meta("current_salvage_presentation",true)
		Console.apply(results,percent,true)
		var title:=results.get_node_or_null("Title") as Label
		if title!=null:
			if source.has_method("is_private_lab") and source.is_private_lab():
				title.text="Practice salvage · select one"
			title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	Console.action(button,percent,"secondary","",true)
	button.icon=View._equipment_icon(id)
	button.expand_icon=true
	button.add_theme_constant_override("icon_max_width",roundi(24*percent/100.0))
	button.add_theme_constant_override("h_separation",roundi(9*percent/100.0))
	Console.require_full_caption(button)
	return results

static func _text(parent:BoxContainer,text:String,scale:int,ink:Color)->Label:
	var label:=Label.new()
	label.text=text
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	label.add_theme_font_size_override("font_size",int(16*scale/100.0))
	label.add_theme_color_override("font_color",ink)
	parent.add_child(label)
	return label

static func _row(parent:BoxContainer,texture:Texture2D,ink:Color,text:String,scale:int)->HBoxContainer:
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",8)
	parent.add_child(row)
	var icon:=TextureRect.new()
	icon.texture=texture
	icon.modulate=ink
	icon.custom_minimum_size=Vector2.ONE*int(25*scale/100.0)
	icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)
	_text(row,text,scale,Console.TEXT if ink!=Color.WHITE else Color.WHITE)
	return row

# Remaining gear was previously available only as a tooltip on a
# non-interactive label. Keep the summary compact, and build the real
# icon/name list only on an explicit disclosure action.
static func _remaining_recovery(parent:VBoxContainer,remaining:Array,scale:int,high:bool,scroll:ScrollContainer)->void:
	var names:=PackedStringArray()
	for id in remaining:
		var upgrade:=Gear.Modules.rig_upgrade_label(id)
		names.append(View.module_label(id) if upgrade.is_empty() else upgrade+" upgrade")
	var count_label:="%d remaining %s"%[remaining.size(),"recovery" if remaining.size()==1 else "recoveries"]
	var caption:="Show "+count_label
	var expanded_caption:="Hide "+count_label
	var opener:=Button.new()
	opener.name="RemainingRecovery"
	opener.text=caption
	opener.toggle_mode=true
	opener.accessibility_name="Remaining sector recoveries"
	opener.accessibility_description="Collapsed. "+", ".join(names)+". Not yet recovered."
	opener.tooltip_text="\n".join(names)
	opener.add_theme_font_size_override("font_size",int(16*scale/100.0))
	parent.add_child(opener)
	Console.ceramic_briefing_button(opener,false)
	opener.alignment=HORIZONTAL_ALIGNMENT_LEFT
	Console.require_full_caption(opener,expanded_caption)
	var items:=VBoxContainer.new()
	items.name="RemainingRecoveryItems"
	items.add_theme_constant_override("separation",4)
	parent.add_child(items)
	items.hide()
	opener.toggled.connect(func(expanded:bool):
		if expanded and items.get_child_count()==0:
			for i in remaining.size():
				var id:String=String(remaining[i])
				var atlas:=AtlasTexture.new()
				atlas.atlas=Gear.gear_atlas()
				atlas.region=Rect2(Gear.gear_symbol_source(id))
				_row(items,atlas,Gear.gear_ink(id,high),names[i],scale).name="Remaining_"+id
		items.visible=expanded
		opener.text=expanded_caption if expanded else caption
		opener.accessibility_description=("Expanded. " if expanded else "Collapsed. ")+", ".join(names)+". Not yet recovered."
		if expanded and scroll!=null and items.get_child_count()>0:
			View.reveal_disclosure_item(scroll,opener,items.get_child(0) as Control,true))
	# A keyboard/controller player focused on the disclosure can enter the
	# long details without moving away or relying on a mouse wheel.
	if scroll!=null:
		opener.gui_input.connect(func(event:InputEvent):
			if not opener.has_focus() or not event.is_pressed():return
			var direction:=int(event.is_action_pressed("ui_down",true))-int(event.is_action_pressed("ui_up",true))
			if direction==0 or (direction>0 and not items.visible):return
			var bar:=scroll.get_v_scroll_bar()
			var target:=clampi(scroll.scroll_vertical+direction*roundi(48*scale/100.0),0,maxi(0,roundi(bar.max_value-bar.page)))
			if target!=scroll.scroll_vertical:
				scroll.grab_focus()
				scroll.scroll_vertical=target
				opener.accept_event())

static func render(parent:VBoxContainer,stats:Dictionary,rewards:Array,previous_owned:Array,owned_now:Array,remaining:Array,normal:bool,banked:bool,practice:bool,scale:int,high:bool,scroll_height:=0)->void:
	var old:=parent.get_node_or_null("ResultsProgress")
	if old!=null:
		parent.remove_child(old)
		old.free()
	var panel:=VBoxContainer.new()
	panel.add_theme_constant_override("separation",4)
	var current:=preload("res://rc/private_scope.gd").cyclic_active()
	var detail_scroll:ScrollContainer
	if scroll_height>0:
		# The title, status and real actions remain in the outer fixed card.
		# Only the informational resources/recovery panel scrolls.
		var scroll:=ScrollContainer.new()
		scroll.name="ResultsProgress"
		scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
		scroll.custom_minimum_size.y=scroll_height
		scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		if current:
			detail_scroll=scroll
			scroll.follow_focus=true
			scroll.focus_mode=Control.FOCUS_ALL
			scroll.accessibility_name="Run resources and permanent recovery" if normal and not practice else "Run resources"
			scroll.accessibility_description="Use Up and Down to scroll details."
			scroll.draw_focus_border=true
			scroll.gui_input.connect(func(event:InputEvent):
				if not scroll.has_focus() or not event.is_pressed():return
				var direction:=int(event.is_action_pressed("ui_down",true))-int(event.is_action_pressed("ui_up",true))
				if direction==0:return
				var bar:=scroll.get_v_scroll_bar()
				var delta:=roundi(48*scale/100.0)
				var target:=clampi(scroll.scroll_vertical+direction*delta,0,maxi(0,roundi(bar.max_value-bar.page)))
				if target!=scroll.scroll_vertical:
					scroll.scroll_vertical=target
					scroll.accept_event()
				elif direction>0:
					var more:=scroll.find_child("RemainingRecovery",true,false) as Button
					if more!=null and more.is_visible_in_tree() and not more.disabled:
						scroll.accept_event()
						more.grab_focus())
		parent.add_child(scroll)
		panel.name="ResultDetails"
		panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		scroll.add_child(panel)
	else:
		panel.name="ResultsProgress"
		parent.add_child(panel)
	# The result's onward/retry/return action flow comes first. Appending
	# also preserves this order when the result panel is rendered again.
	var tint:=Color.WHITE if high else Console.CYAN
	var body_ink:=Color.WHITE if high else Console.TEXT
	_text(panel,"Run resources",scale,tint)
	_row(panel,Console.glyph("rank"),tint,"Weapon tier %d · peak %d"%[stats.tier,stats.peak],scale).name="RunRank"
	_row(panel,Console.glyph("ammo"),tint,"Secondary %d/%d"%[stats.ammo,stats.ammo_cap],scale).name="RunAmmo"
	_row(panel,Console.glyph("shield"),tint,"Shield %d/%d · %d spent"%[stats.shield,stats.shield_cap,stats.spent],scale).name="RunShield"
	# The nonbanking modes have only one factual line, not a second
	# recovery heading followed by text saying there is no recovery.
	if not current or (normal and not practice):_text(panel,"Permanent recovery",scale,tint)
	if practice:
		_text(panel,"Practice only · no permanent rewards",scale,body_ink)
	elif not normal:
		_text(panel,"Gear recovery belongs to Normal campaign",scale,body_ink)
	elif rewards.is_empty():
		_text(panel,"No gear recovered",scale,body_ink)
	else:
		for id in rewards:
			var atlas:=AtlasTexture.new()
			atlas.atlas=Gear.gear_atlas()
			atlas.region=Rect2(Gear.gear_symbol_source(id))
			var upgrade:=Gear.Modules.rig_upgrade_label(id)
			var label:=View.module_label(id) if upgrade.is_empty() else upgrade+" upgrade"
			# Only an authenticated bank and actual post-bank ownership merit
			# a permanent "unlocked" label. A failed save remains pending.
			var status:="Already owned" if id in previous_owned else ("Unlocked" if banked and id in owned_now else "Pending save")
			_row(panel,atlas,Gear.gear_ink(id,high),label+" · "+status,scale).name="Result_"+id
	# A collected but unbanked reward is pending, not still to recover.
	# Keep snapshot and ownership authority with the caller; this is presentation only.
	var still_to_recover:Array=remaining.filter(func(id):return id not in rewards) if current else remaining
	if normal and not practice and not still_to_recover.is_empty():
		if current:
			_remaining_recovery(panel,still_to_recover,scale,high,detail_scroll)
			return
		var names:=PackedStringArray()
		for id in remaining:
			var upgrade:=Gear.Modules.rig_upgrade_label(id)
			names.append(View.module_label(id) if upgrade.is_empty() else upgrade+" upgrade")
		var more:=_text(panel,"%d sector recoveries remain · see Hangar"%remaining.size(),scale,body_ink)
		more.name="RemainingRecovery"
		more.tooltip_text="\n".join(names)
		more.accessibility_description=more.tooltip_text
