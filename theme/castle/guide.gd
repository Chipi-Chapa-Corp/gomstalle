extends VBoxContainer

const UI := preload("res://theme/castle/castle_theme.gd")

func _init() -> void:
	add_theme_constant_override("separation", 14)
	var heading := UI.row(self)
	heading.add_child(UI.image(UI.icon(UI.Icon.HIDER), Vector2(26, 26), UI.MINT))
	heading.add_child(UI.label(tr("Hiders"), 22, UI.MINT))
	add_child(UI.paragraph(tr("One escape wins for the team. Press E at a woodpile. Hold Tab to find a ritual and press E to offer 3 wood. Finish it with F on the ground or offer 3 more. Complete all three rituals and follow the portal marker.")))
	add_child(UI.paragraph(tr("Hold F to brew at the cauldron, tap F to turn three pages, or press F when the orrery star reaches gold."), 18, UI.GOLD))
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
		["Space", tr("Jump")], ["F", tr("After jumping, slide as hider")],
		["Ctrl / C", tr("Crouch as hider")], ["Q", tr("Cheer")],
		["Tab", tr("Hold for map and wide view")], ["←  →", tr("Switch spectator target")],
		["Esc", tr("Open menu")], [tr("Right click"), tr("Hold to aim")],
	]:
		controls.add_child(UI.keycap(entry[0]))
		var action := UI.label(entry[1], 17)
		action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		controls.add_child(action)
