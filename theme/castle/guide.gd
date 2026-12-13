extends VBoxContainer

const UI := preload("res://theme/castle/castle_theme.gd")

func _init() -> void:
	add_theme_constant_override("separation", 14)
	var heading := UI.row(self)
	heading.add_child(UI.image(UI.icon(UI.Icon.HIDER), Vector2(26, 26), UI.MINT))
	heading.add_child(UI.label(tr("Hiders"), 22, UI.MINT))
	add_child(UI.paragraph(tr("One escape wins for the team. Hold E by a flame to draw embers. Offer 3 at each ritual with E. Finish all three and escape through the gate.")))
	add_child(UI.paragraph(tr("Use the arrow keys to stir the brew, repeat the book’s runes from memory and catch the star in gold."), 18, UI.GOLD))
	heading = UI.row(self)
	heading.add_child(UI.image(UI.icon(UI.Icon.HUNTER), Vector2(26, 26), UI.DANGER))
	heading.add_child(UI.label(tr("Hunter"), 22, UI.DANGER))
	add_child(UI.paragraph(tr("Hiders get a head start. Catch them all or keep everyone inside until time runs out. Hold the right mouse button to face your cursor.")))
	var controls := GridContainer.new()
	controls.columns = 4
	controls.add_theme_constant_override("h_separation", 15)
	controls.add_theme_constant_override("v_separation", 8)
	add_child(controls)
	for entry in [
		["WASD", tr("Move")], ["E", tr("Use, pick up or throw")],
		["Shift", tr("Sprint")], [tr("Left click"), tr("Strike as hunter")],
		["Space", tr("Jump or vault low cover")], ["F", tr("Roll, air dash or hunter power")],
		["Ctrl / C", tr("Crouch or slide at speed")], ["Q", tr("Cheer")],
		["Tab", tr("Hold for map and wide view")], ["←  →", tr("Switch spectator target")],
		["Esc", tr("Open menu")], [tr("Right click"), tr("Hold to aim")],
	]:
		controls.add_child(UI.keycap(entry[0]))
		var action := UI.label(entry[1], 17)
		action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		controls.add_child(action)
