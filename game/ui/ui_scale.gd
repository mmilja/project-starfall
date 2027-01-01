extends RefCounted

# Scale only UI font/layout. The viewport and world coordinates are untouched.
static func apply(root: Control, percent: int, base_size := 16) -> void:
	var local_theme := Theme.new()
	local_theme.default_font_size = roundi(base_size * percent / 100.0)
	root.theme = local_theme
	_scale_overrides(root, percent)


static func _scale_overrides(node: Node, percent: int) -> void:
	if node is Control:
		if node.has_theme_font_size_override("font_size"):
			if not node.has_meta("unscaled_font"):
				node.set_meta("unscaled_font", node.get_theme_font_size("font_size"))
			node.add_theme_font_size_override("font_size", roundi(float(node.get_meta("unscaled_font")) * percent / 100.0))
		# A visible empty Label can retain its previous font minimum after
		# a live theme shrink. Recalculate its single-line layout without
		# changing text, visibility, alignment or the reserved HUD row.
		if node is Label and node.text.is_empty() and node.is_visible_in_tree():
			node.update_minimum_size()
	for child in node.get_children():
		_scale_overrides(child, percent)


static func wrap_text(button: Button, width: float) -> void:
	var font := button.get_theme_font("font")
	var font_size := button.get_theme_font_size("font_size")
	if not button.has_meta("unwrapped_text"):
		button.set_meta("unwrapped_text", button.text)
	var wrapped := PackedStringArray()
	for paragraph in String(button.get_meta("unwrapped_text")).split("\n"):
		var line := ""
		for word in paragraph.split(" ", false):
			var next := word if line.is_empty() else line + " " + word
			if not line.is_empty() and font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
				wrapped.append(line)
				line = word
			else:
				line = next
		wrapped.append(line)
	button.text = "\n".join(wrapped)
