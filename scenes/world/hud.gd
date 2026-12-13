class_name CastleHud
extends CanvasLayer

const UI := preload("res://theme/castle/castle_theme.gd")
const Meter := preload("res://theme/castle/meter.gd")
const RoundMenu := preload("res://theme/castle/round_menu.gd")
const Pile := preload("res://scenes/pile/script.gd")

var world: Node3D
var _play: MarginContainer
var _menu: RoundMenu
var _local_player: CharacterBody3D
var _objective: Label
var _sigil: TextureRect
var _ritual_meter: Meter
var _clock: Label
var _phase: Label
var _room: Label
var _team: VBoxContainer
var _supplies: PanelContainer
var _counter: Label
var _counter_icon: TextureRect
var _eye: TextureRect
var _hidden_eye: TextureRect
var _context: Label
var _abilities: PanelContainer
var _skill: TextureRect
var _skill_key: Label
var _stamina: Meter
var _prompt: Label
var _prompt_panel: PanelContainer
var _refresh_elapsed := 0.0

func _init(node: Node3D) -> void:
	world = node
	layer = 8

func _ready() -> void:
	var root := Control.new()
	UI.full_rect(root)
	root.theme = UI.create()
	add_child(root)
	_play = MarginContainer.new()
	UI.full_rect(_play)
	_play.add_theme_constant_override("margin_top", 17)
	_play.add_theme_constant_override("margin_bottom", 15)
	root.add_child(_play)
	_build_play()
	_menu = RoundMenu.new(world)
	root.add_child(_menu)
	GameState.state_changed.connect(_state_changed)
	GameState.round_changed.connect(_refresh_team)
	_state_changed(GameState.game_state)

func _plate(parent: Control, horizontal: Control.SizeFlags, vertical: Control.SizeFlags, style: StyleBoxTexture = UI.band(UI.BAND)) -> PanelContainer:
	var plate := PanelContainer.new()
	plate.size_flags_horizontal = horizontal
	plate.size_flags_vertical = vertical
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", style)
	parent.add_child(plate)
	return plate

func _build_play() -> void:
	var left := UI.column(_play, 12)
	left.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var tasks := UI.row(_plate(left, Control.SIZE_SHRINK_BEGIN, Control.SIZE_SHRINK_BEGIN, UI.band(UI.RIBBON)), 13)
	_sigil = UI.image(UI.icon(UI.Icon.RITUAL), Vector2(43, 43), UI.MINT)
	tasks.add_child(_sigil)
	var objective := UI.column(tasks, 4)
	_objective = UI.label("", 23, UI.PAPER, true)
	objective.add_child(_objective)
	_ritual_meter = Meter.new(172, 3)
	objective.add_child(_ritual_meter)
	var inset := MarginContainer.new()
	inset.add_theme_constant_override("margin_left", 18)
	left.add_child(inset)
	_team = UI.column(inset, 9)
	_team.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var time := UI.row(_plate(_play, Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_BEGIN, UI.frame(20, 9)))
	time.add_child(UI.image(UI.icon(UI.Icon.CLOCK), Vector2(23, 23), UI.GOLD))
	_clock = UI.label("", 26)
	time.add_child(_clock)
	_phase = UI.label("", 17, UI.GOLD)
	time.add_child(_phase)
	var corner := MarginContainer.new()
	corner.size_flags_horizontal = Control.SIZE_SHRINK_END
	corner.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	corner.add_theme_constant_override("margin_right", 18)
	_play.add_child(corner)
	var location := UI.row(corner, 12)
	_room = UI.label("", 26, UI.PAPER, true)
	_room.add_theme_color_override("font_outline_color", UI.INK)
	_room.add_theme_constant_override("outline_size", 4)
	location.add_child(_room)
	var menu := UI.button("Esc", toggle_pause)
	menu.focus_mode = Control.FOCUS_NONE
	menu.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	menu.add_theme_font_size_override("font_size", 16)
	menu.custom_minimum_size.y = 36
	location.add_child(menu)
	_supplies = _plate(_play, Control.SIZE_SHRINK_BEGIN, Control.SIZE_SHRINK_END)
	var inventory := UI.row(_supplies, 9)
	_counter_icon = UI.image(UI.icon(UI.Icon.WOOD), Vector2(27, 27), UI.GOLD)
	inventory.add_child(_counter_icon)
	_counter = UI.label("", 20)
	inventory.add_child(_counter)
	inventory.add_child(VSeparator.new())
	_eye = UI.image(UI.icon(UI.Icon.EYE), Vector2(24, 24), UI.MUTED)
	_hidden_eye = UI.image(UI.icon(UI.Icon.HIDDEN), Vector2(24, 24), UI.MINT)
	inventory.add_child(_eye)
	inventory.add_child(_hidden_eye)
	_context = UI.label("", 17)
	inventory.add_child(_context)
	_abilities = _plate(_play, Control.SIZE_SHRINK_END, Control.SIZE_SHRINK_END)
	var actions := UI.row(_abilities, 10)
	actions.add_child(UI.image(UI.icon(UI.Icon.SPRINT), Vector2(26, 26), UI.GOLD))
	_stamina = Meter.new(140, 1)
	actions.add_child(_stamina)
	actions.add_child(UI.keycap("Shift"))
	actions.add_child(VSeparator.new())
	_skill = UI.image(UI.icon(UI.Icon.SLIDE), Vector2(30, 30), UI.MINT)
	actions.add_child(_skill)
	_skill_key = UI.keycap("")
	actions.add_child(_skill_key)
	_prompt_panel = _plate(_play, Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_END)
	_prompt = UI.label("", 18)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_panel.add_child(_prompt)

func _process(delta: float) -> void:
	_refresh_elapsed += delta
	if _refresh_elapsed < 0.05:
		return
	_refresh_elapsed = 0.0
	if not is_instance_valid(_local_player):
		for player in world.player_container.get_children():
			if player.is_local_player():
				_local_player = player
				player.hud.hide()
				_refresh_team()
				break
	if GameState.is_paused:
		return
	if GameState.game_state == GameState.State.LOBBY and not GameState.solo_session:
		_menu.refresh_lobby()
	_play.visible = GameState.game_state in [GameState.State.HIDING, GameState.State.STARTED] and is_instance_valid(_local_player) and not GameState.portal_cinematic_active
	if _play.visible:
		_refresh_play()

func _refresh_team() -> void:
	UI.clear(_team)
	if not is_instance_valid(_local_player) or _local_player.peer_id == GameState.hunter_peer_id or GameState.game_state not in [GameState.State.HIDING, GameState.State.STARTED]:
		return
	for player in world.player_container.get_children():
		if player == _local_player or player.peer_id == GameState.hunter_peer_id:
			continue
		var escaped := GameState.escaped_peer_ids.has(player.peer_id)
		var caught := GameState.captured_peer_ids.has(player.peer_id)
		var slot := PanelContainer.new()
		slot.add_theme_stylebox_override("panel", UI.panel(UI.INK, UI.GOLD.darkened(0.23), 3, 3))
		slot.tooltip_text = player.label.text
		_team.add_child(slot)
		var portrait := UI.image(UI.portrait(false, player.looks.outfit_index), Vector2(46, 46))
		slot.add_child(portrait)
		if escaped or caught:
			portrait.self_modulate = Color(0.35, 0.35, 0.4)
			var marker := UI.Icon.PORTAL if escaped else UI.Icon.GHOST
			slot.add_child(UI.image(UI.icon(marker), Vector2(28, 28), UI.MINT if escaped else UI.PAPER))
		else:
			var pip := Panel.new()
			pip.add_theme_stylebox_override("panel", UI.panel(UI.MINT, UI.INK, 0, 0, 2))
			pip.position = Vector2(34, 34)
			pip.size = Vector2(13, 13)
			pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			portrait.add_child(pip)

func _refresh_play() -> void:
	var hunter: bool = _local_player.is_hunter
	var hiding := GameState.game_state == GameState.State.HIDING
	var seconds := ceili(GameState.remaining_seconds)
	_clock.text = "%02d:%02d" % [seconds / 60, seconds % 60]
	_clock.self_modulate = UI.DANGER if not hiding and seconds <= 30 else Color.WHITE
	if _ritual_meter.visible == GameState.portal_active:
		_sigil.texture = UI.icon(UI.Icon.PORTAL if GameState.portal_active else UI.Icon.RITUAL)
		_ritual_meter.visible = not GameState.portal_active
	if GameState.portal_active:
		_objective.text = tr("GUARD THE PORTAL") if hunter else tr("REACH THE PORTAL")
	else:
		_objective.text = tr("RITUALS    %d / %d") % [GameState.shrines_completed, GameState.shrines_total]
		_ritual_meter.divisions = GameState.shrines_total
		_ritual_meter.fraction = float(GameState.shrines_completed) / maxi(1, GameState.shrines_total)
	var escaped := GameState.escaped_peer_ids.has(_local_player.peer_id)
	var caught: bool = _local_player.is_dead or GameState.captured_peer_ids.has(_local_player.peer_id)
	var watching: CharacterBody3D = _local_player.camera_utils.watching
	var location: Vector3 = watching.global_position if is_instance_valid(watching) else _local_player.global_position
	_room.text = tr(CastleDressing.get_room_name(location))
	_supplies.visible = not (escaped or caught)
	_abilities.visible = _supplies.visible and not (hunter and hiding)
	if escaped or caught:
		var outcome := tr("Escaped") if escaped else tr("Caught")
		_phase.text = tr("WATCH")
		_prompt.text = tr("%s     ·     ←   %s   →") % [outcome, watching.label.text] if is_instance_valid(watching) else outcome
	else:
		if hiding:
			_phase.text = tr("WAIT") if hunter else tr("HIDE")
		else:
			_phase.text = tr("HUNT") if hunter else tr("SURVIVE")
		_refresh_resources(hunter)
		_prompt.text = _interaction_prompt(hiding)
	_prompt_panel.visible = not _prompt.text.is_empty()

func _refresh_resources(hunter: bool) -> void:
	_stamina.fraction = _local_player.stamina / _local_player.max_stamina
	var spotted: bool = not hunter and _local_player.sight.spotted
	_context.self_modulate = UI.MUTED
	var cooldown: float
	if hunter:
		_counter.text = tr("%d caught") % GameState.captured_peer_ids.size()
		_context.text = tr("%d escaped") % GameState.escaped_peer_ids.size()
		cooldown = _local_player.attack_cooldown_timer.time_left
		_skill_key.text = tr("LMB")
	else:
		_counter.text = str(_local_player.inventory.items[CharacterInventory.InventoryItem.WOOD])
		_context.text = tr("C  ·  Crouch")
		if spotted:
			_context.text = tr("Spotted")
			_context.self_modulate = UI.DANGER
		elif _local_player.is_crouching:
			_context.text = tr("Concealed") if _local_player.is_concealed else tr("Crouching")
			if _local_player.is_concealed:
				_context.self_modulate = UI.MINT
		cooldown = _local_player.ability_cooldown_timer.time_left
		_skill_key.text = tr("%.1fs") % cooldown if cooldown > 0 else tr("F")
	_eye.visible = spotted or not hunter and _local_player.is_crouching and not _local_player.is_concealed
	_eye.self_modulate = UI.DANGER if spotted else UI.MUTED
	_hidden_eye.visible = not hunter and not spotted and _local_player.is_concealed
	var exhausted: bool = not hunter and _local_player.stamina < CharacterMovement.AIR_SLIDE_STAMINA
	_skill.self_modulate = UI.DANGER if exhausted else UI.MUTED.darkened(0.45) if cooldown > 0.0 else UI.MINT

func _interaction_prompt(hiding: bool) -> String:
	if _local_player.is_stunned:
		return tr("Stunned")
	if hiding and _local_player.is_hunter:
		return tr("Hunter    ·    Hold right click to aim, left click to strike")
	if is_instance_valid(_local_player.item):
		return tr("E  ·  Throw the bell to distract") if _local_player.item is EchoBell else tr("E  ·  Throw")
	if is_instance_valid(_local_player.closest_item):
		var target: PhysicsBody3D = _local_player.closest_item
		if target is RitualStation:
			if not _local_player.inventory.has_item(CharacterInventory.InventoryItem.WOOD, target.required_amount_per_use):
				var action: String = target.skill_prompt() if target.current_amount > 0 else tr("Gather %d wood to begin") % target.required_amount_per_use
				return "%s    ·    %s" % [target.task_name, action]
			return "%s    ·    %s" % [target.task_name, target.interaction_prompt()]
		if target is Pile:
			if not GameState.portal_active and _local_player.inventory.has_item(CharacterInventory.InventoryItem.WOOD, RitualStation.required_amount_per_use):
				return tr("E  ·  Gather wood      Tab  ·  Find a ritual")
			return tr("E  ·  Gather wood")
		if target is Door:
			return tr("E  ·  Open door") if is_zero_approx(target.open_target_degrees) else tr("E  ·  Close door")
		if target is EchoBell:
			return tr("E  ·  Pick up echo bell")
		return tr("E  ·  Pick up")
	if hiding:
		if GameState.remaining_seconds > GameState.HIDING_SECONDS * 0.5:
			return tr("WASD  ·  Move      E  ·  Gather wood      Tab  ·  Map")
		return tr("Space  ·  Jump      F  ·  Air slide      C  ·  Crouch")
	return ""

func toggle_pause() -> void:
	if GameState.game_state == GameState.State.RESULTS:
		return
	GameState.set_local_paused(not GameState.is_paused)
	_play.hide()
	_menu.update_view()

func _state_changed(state: GameState.State) -> void:
	if state in [GameState.State.RESULTS, GameState.State.IDLE]:
		GameState.set_local_paused(false)
	_play.hide()
	_menu.update_view()
	if state == GameState.State.HIDING:
		var hunter := multiplayer.get_unique_id() == GameState.hunter_peer_id
		_counter_icon.texture = UI.icon(UI.Icon.HUNTER if hunter else UI.Icon.WOOD)
		_skill.texture = UI.icon(UI.Icon.STRIKE if hunter else UI.Icon.SLIDE)
		_refresh_elapsed = 1.0
