class_name CastleHud
extends CanvasLayer

const UI := preload("res://theme/castle/castle_theme.gd")
const Art := preload("res://theme/castle/hud_art.gd")
const RoundMenu := preload("res://theme/castle/round_menu.gd")
const Pile := preload("res://scenes/pile/script.gd")

class Action extends VBoxContainer:
	var key := Art.key("")
	var caption := Art.title("", 17)
	var symbol := UI.image(null, Vector2(42, 42))
	var _icon := -1

	func _init() -> void:
		add_theme_constant_override("separation", 0)
		var badge := Control.new()
		badge.custom_minimum_size = Vector2(92, 63)
		add_child(badge)
		var inset := UI.image(Art.SOCKET, Vector2(61, 61))
		inset.position.x = 5
		badge.add_child(inset)
		symbol.position = Vector2(14, 9)
		badge.add_child(symbol)
		key.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		key.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		key.grow_vertical = Control.GROW_DIRECTION_BEGIN
		badge.add_child(key)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(caption)

	func bind(icon: Art.Icon, shortcut: String, description: String, cooldown := 0.0) -> void:
		if _icon != icon:
			_icon = icon
			symbol.texture = Art.icon(icon)
			key.text = shortcut
		caption.text = tr("%.1fs") % (ceilf(cooldown * 10.0) * 0.1) if cooldown > 0 else description

var world: Node3D
var _shadow := Art.shadow()
var _play: MarginContainer
var _menu: RoundMenu
var _local_player: CharacterBody3D
var _objective: Label
var _sigil: TextureRect
var _ritual_meter: ColorRect
var _progress: Label
var _clock: Label
var _alert: HBoxContainer
var _room: Label
var _map: HBoxContainer
var _team: HBoxContainer
var _supplies: HBoxContainer
var _counter: Label
var _counter_icon: TextureRect
var _eye: TextureRect
var _hidden_eye: TextureRect
var _context: Label
var _abilities: HBoxContainer
var _stance := Action.new()
var _skill := Action.new()
var _power := Action.new()
var _sprint_key: Label
var _stamina: ColorRect
var _prompt: Label
var _interact_key: Label
var _subject: Label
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
	_play.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_play.add_theme_constant_override("margin_left", 24)
	_play.add_theme_constant_override("margin_right", 24)
	_play.add_theme_constant_override("margin_bottom", 22)
	root.add_child(_play)
	_build_play()
	_menu = RoundMenu.new(world)
	root.add_child(_menu)
	GameState.state_changed.connect(_state_changed)
	GameState.round_changed.connect(_refresh_team)
	_state_changed(GameState.game_state)

func _dock(horizontal: Control.SizeFlags, vertical: Control.SizeFlags, top := 0) -> MarginContainer:
	var dock := MarginContainer.new()
	dock.size_flags_horizontal = horizontal
	dock.size_flags_vertical = vertical
	dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock.add_theme_constant_override("margin_top", top)
	dock.draw.connect(func():
		if dock.size.x > 0.0:
			var bounds := Rect2(Vector2.ZERO, dock.size).grow_individual(115, 64, 115, 64)
			dock.draw_texture_rect(_shadow, bounds, false))
	_play.add_child(dock)
	return dock

func _build_play() -> void:
	var left := UI.column(_dock(Control.SIZE_SHRINK_BEGIN, Control.SIZE_SHRINK_BEGIN, 18), 9)
	var tasks := UI.row(left, 9)
	_sigil = UI.image(Art.icon(Art.Icon.RITUAL), Vector2(56, 56))
	tasks.add_child(_sigil)
	var objective := UI.column(tasks, 0)
	objective.alignment = BoxContainer.ALIGNMENT_CENTER
	var score := UI.row(objective, 14)
	_objective = Art.title("", 25)
	_objective.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	score.add_child(_objective)
	_progress = Art.title("", 23, UI.MINT)
	score.add_child(_progress)
	_ritual_meter = Art.gauge(184)
	objective.add_child(_ritual_meter)
	_team = UI.row(left, 3)
	var center := UI.column(_dock(Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_BEGIN), 0)
	var dial := MarginContainer.new()
	center.add_child(dial)
	dial.add_child(UI.image(Art.DIAL, Vector2(180, 68)))
	var time := UI.row(dial, 5)
	time.custom_minimum_size.y = 48
	time.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	time.alignment = BoxContainer.ALIGNMENT_CENTER
	time.add_child(UI.image(Art.icon(Art.Icon.HOURGLASS), Vector2(27, 27)))
	_clock = Art.title("", 31)
	time.add_child(_clock)
	_alert = UI.row(center, 6)
	_alert.alignment = BoxContainer.ALIGNMENT_CENTER
	_eye = UI.image(Art.icon(Art.Icon.EYE), Vector2(36, 36))
	_hidden_eye = UI.image(Art.icon(Art.Icon.CROUCH), Vector2(36, 36), UI.MINT)
	_context = Art.title("", 21)
	_alert.add_child(_eye)
	_alert.add_child(_hidden_eye)
	_alert.add_child(_context)
	var location := UI.row(_dock(Control.SIZE_SHRINK_END, Control.SIZE_SHRINK_BEGIN, 21), 19)
	_room = Art.title("", 22)
	location.add_child(_room)
	_map = UI.row(location, 6)
	_map.add_child(UI.image(Art.icon(Art.Icon.MAP), Vector2(40, 40)))
	_map.add_child(Art.key(tr("Tab")))
	var menu := UI.button("", toggle_pause, &"Quiet", UI.Icon.GEAR)
	menu.tooltip_text = tr("Pause  ·  Esc")
	menu.focus_mode = Control.FOCUS_NONE
	menu.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	menu.add_theme_constant_override("icon_max_width", 26)
	menu.custom_minimum_size = Vector2(38, 40)
	menu.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	location.add_child(menu)
	_supplies = UI.row(_dock(Control.SIZE_SHRINK_BEGIN, Control.SIZE_SHRINK_END), 8)
	_counter_icon = UI.image(Art.icon(Art.Icon.WOOD), Vector2(48, 48))
	_supplies.add_child(_counter_icon)
	_counter = Art.title("", 23)
	_supplies.add_child(_counter)
	_abilities = UI.row(_dock(Control.SIZE_SHRINK_END, Control.SIZE_SHRINK_END), 13)
	var endurance := UI.column(_abilities, 0)
	endurance.size_flags_vertical = Control.SIZE_SHRINK_END
	var sprint := UI.row(endurance, 7)
	sprint.add_child(UI.image(Art.icon(Art.Icon.SPRINT), Vector2(46, 46)))
	sprint.add_child(Art.title(tr("Sprint"), 18))
	_sprint_key = Art.key(tr("Shift"))
	sprint.add_child(_sprint_key)
	_stamina = Art.gauge(178)
	endurance.add_child(_stamina)
	_abilities.add_child(_stance)
	_abilities.add_child(_skill)
	_abilities.add_child(_power)
	var prompt := UI.column(_dock(Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_END), 1)
	_subject = Art.title("", 19, UI.GOLD)
	_subject.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_child(_subject)
	var instruction := UI.row(prompt, 9)
	instruction.alignment = BoxContainer.ALIGNMENT_CENTER
	_interact_key = Art.key(tr("E"))
	instruction.add_child(_interact_key)
	_prompt = Art.title("", 21)
	instruction.add_child(_prompt)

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
		var slot := Art.portrait(player.looks.outfit_index, caught, escaped)
		slot.tooltip_text = player.label.text
		if caught or escaped:
			slot.tooltip_text += "   ·   " + (tr("Caught") if caught else tr("Escaped"))
		_team.add_child(slot)

func _refresh_play() -> void:
	var hunter: bool = _local_player.is_hunter
	var hiding := GameState.game_state == GameState.State.HIDING
	var seconds := ceili(GameState.remaining_seconds)
	_clock.text = "%d:%02d" % [seconds / 60, seconds % 60]
	_clock.self_modulate = UI.DANGER if not hiding and seconds <= 30 else Color.WHITE
	if _ritual_meter.visible == GameState.portal_active:
		_sigil.texture = Art.icon(Art.Icon.PORTAL if GameState.portal_active else Art.Icon.RITUAL)
		_ritual_meter.visible = not GameState.portal_active
		_progress.visible = _ritual_meter.visible
	if GameState.portal_active:
		_objective.text = tr("Guard the portal") if hunter else tr("Reach the portal")
	else:
		_objective.text = tr("Rituals")
		_progress.text = "%d/%d" % [GameState.shrines_completed, GameState.shrines_total]
		var total := maxi(1, GameState.shrines_total)
		_ritual_meter.material.set_shader_parameter("divisions", total)
		_ritual_meter.material.set_shader_parameter("fraction", float(GameState.shrines_completed) / total)
	var escaped := GameState.escaped_peer_ids.has(_local_player.peer_id)
	var caught: bool = _local_player.is_dead or GameState.captured_peer_ids.has(_local_player.peer_id)
	var watching: CharacterBody3D = _local_player.camera_utils.watching
	_room.visible = _local_player.camera_utils.surveying
	_map.visible = not _room.visible and not (hunter and hiding)
	if _room.visible:
		_room.text = tr(CastleDressing.get_room_name(_local_player.camera_utils.focus_position()))
	_supplies.visible = not (escaped or caught)
	_abilities.visible = _supplies.visible and not (hunter and hiding)
	if escaped or caught:
		var outcome := tr("Escaped") if escaped else tr("Caught")
		_alert.hide()
		_interact_key.hide()
		_subject.text = tr("Spectating") if is_instance_valid(watching) else ""
		_prompt.text = tr("%s    ·    ←   %s   →") % [outcome, watching.label.text] if is_instance_valid(watching) else outcome
	else:
		_refresh_status(hunter, hiding)
		var target: PhysicsBody3D
		if is_instance_valid(_local_player.closest_item) and not is_instance_valid(_local_player.item):
			target = _local_player.closest_item
			if target is Pile and target.current_amount == 0:
				target = null
		if _abilities.visible:
			_refresh_actions(hunter, target)
		_prompt.text = _interaction_prompt(hiding, target)
	_subject.visible = not _subject.text.is_empty()
	_prompt.visible = not _prompt.text.is_empty()

func _refresh_status(hunter: bool, hiding: bool) -> void:
	if hunter:
		var caught := GameState.captured_peer_ids.size()
		var escaped := GameState.escaped_peer_ids.size()
		var left := GameState.participant_peer_ids.size() - 1 - caught - escaped
		_counter.text = tr("%d caught   ·   %d escaped") % [caught, escaped] if GameState.portal_active else tr("%d caught   ·   %d left") % [caught, left]
	else:
		var embers: int = _local_player.inventory.items[CharacterInventory.InventoryItem.WOOD]
		_counter.text = tr_n("%d ember", "%d embers", embers) % embers
	_eye.visible = not hunter and _local_player.sight.spotted
	_hidden_eye.visible = not hunter and not _eye.visible and _local_player.is_concealed
	var status: int = _local_player.hunter_power.status
	if status >= 0:
		_context.text = tr(HunterPower.CONDITIONS[status])
		_context.self_modulate = UI.MINT if status == HunterPower.Kind.FROST else UI.DANGER
	elif _eye.visible:
		_context.text = tr("Spotted")
		_context.self_modulate = UI.DANGER
	elif _local_player.is_crouching:
		_context.text = tr("Concealed") if _hidden_eye.visible else tr("Crouching")
		_context.self_modulate = UI.MINT if _hidden_eye.visible else UI.MUTED
	elif hiding:
		_context.text = tr("Get ready") if hunter else tr("Hide")
		_context.self_modulate = UI.GOLD
	else:
		_context.text = ""
	_alert.visible = not _context.text.is_empty()

func _refresh_actions(hunter: bool, target: PhysicsBody3D) -> void:
	var stamina: float = _local_player.stamina / _local_player.max_stamina
	_stamina.material.set_shader_parameter("fraction", stamina)
	_stamina.material.set_shader_parameter("tint", UI.DANGER if stamina < 0.25 else Color("75e4a8"))
	_sprint_key.self_modulate = UI.MINT if Input.is_action_pressed("run") else Color.WHITE
	var stance_active: bool = Input.is_action_pressed("aim") if hunter else _local_player.is_crouching
	_stance.key.self_modulate = UI.MINT if stance_active else Color.WHITE
	var cooldown := 0.0
	var exhausted := false
	_power.visible = hunter
	if hunter:
		var wait: float = _local_player.hunter_power.cooldown
		_power.bind(Art.Icon.HUNTER, tr("F"), tr(HunterPower.TITLES[_local_player.looks.outfit_index]), wait)
		_power.symbol.self_modulate = UI.MUTED.darkened(0.35) if wait > 0.0 else UI.DANGER
		cooldown = _local_player.attack_cooldown_timer.time_left
		_skill.bind(Art.Icon.STRIKE, tr("LMB"), tr("Strike"), cooldown)
	elif target is RitualStation and target.current_amount > 0 and not target.is_filled and _local_player.is_on_floor():
		_skill.bind(Art.Icon.RITUAL, "←↑↓→", tr("Ritual"))
	else:
		cooldown = _local_player.ability_cooldown_timer.time_left
		exhausted = _local_player.stamina < CharacterMovement.AIR_SLIDE_STAMINA
		_skill.bind(Art.Icon.SLIDE, tr("F"), tr("Roll") if _local_player.is_on_floor() else tr("Air dash"), cooldown)
	_skill.symbol.self_modulate = UI.MUTED.darkened(0.35) if exhausted or cooldown > 0.0 else Color.WHITE
	var pressing := Input.is_action_pressed("attack" if hunter else "skill_1")
	_skill.key.self_modulate = UI.DANGER if exhausted else UI.MINT if pressing else Color.WHITE

func _interaction_prompt(hiding: bool, target: PhysicsBody3D) -> String:
	var holding := is_instance_valid(_local_player.item)
	var can_act: bool = not _local_player.is_stunned and not (hiding and _local_player.is_hunter)
	_interact_key.visible = can_act and (holding or target != null and not target is RitualStation and not target is Pile)
	_subject.text = target.task_name if can_act and target is RitualStation else ""
	if _local_player.is_stunned:
		return tr("Stunned")
	if hiding and _local_player.is_hunter:
		return tr("F  ·  %s") % tr(HunterPower.HINTS[_local_player.looks.outfit_index])
	if holding:
		return tr("Throw the bell to distract") if _local_player.item is EchoBell else tr("Throw")
	if target != null:
		if target is RitualStation:
			if not _local_player.inventory.has_item(CharacterInventory.InventoryItem.WOOD, target.required_amount_per_use):
				return target.skill_prompt() if target.current_amount > 0 else tr("Gather %d embers to begin") % target.required_amount_per_use
			return target.interaction_prompt()
		if target is Pile:
			return target.interaction_prompt()
		if target is Door:
			return tr("Open door") if is_zero_approx(target.open_target_degrees) else tr("Close door")
		if target is EchoBell:
			return tr("Pick up echo bell")
		return tr("Pick up")
	if hiding:
		if GameState.remaining_seconds > GameState.HIDING_SECONDS * 0.5:
			return tr("Hold E at a flame  ·  Tab for routes")
		return tr("F  ·  Roll      Shift + C  ·  Slide")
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
		_counter_icon.texture = Art.icon(Art.Icon.HUNTER if hunter else Art.Icon.WOOD)
		if hunter:
			_stance.bind(Art.Icon.AIM, tr("RMB"), tr("Aim"))
		else:
			_stance.bind(Art.Icon.CROUCH, tr("C"), tr("Crouch"))
		_refresh_elapsed = 1.0
