extends Control

const UI := preload("res://theme/castle/castle_theme.gd")
const Stage := preload("res://theme/castle/gathering_stage.gd")
const MARK := preload("res://theme/castle/gathering_mark.svg")
const SEATING := {4: [1, 0, 2, 3], 5: [1, 2, 0, 3, 4], 6: [1, 2, 0, 3, 4, 5]}

var _world: Node3D
var _stage: Stage
var _overlay := Control.new()
var _count := UI.label("", 20, UI.PAPER)
var _status := UI.label("", 19, UI.MUTED)
var _start: Button
var _guide: Button
var _seats: HBoxContainer
var _dirty := true
var _humans := 0

func _init(world: Node3D) -> void:
	_world = world

func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		_stage = Stage.new()
		add_child(_stage)
	UI.full_rect(_overlay)
	add_child(_overlay)
	var veil := ColorRect.new()
	var shade := ShaderMaterial.new()
	shade.shader = preload("res://theme/castle/gathering.gdshader")
	veil.material = shade
	UI.full_rect(veil)
	_overlay.add_child(veil)
	var header := UI.row(_overlay, 23)
	header.position = Vector2(49, 23)
	header.add_child(UI.label(tr("Steam lobby") if NetworkManager.is_using_steam() else tr("LAN lobby"), 46, UI.GOLD, true))
	header.add_child(UI.image(UI.icon(UI.Icon.PARTY), Vector2(25, 25), UI.GOLD))
	header.add_child(_count)
	_status.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_status.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_status.offset_right = -50
	_status.offset_left = -50
	_status.offset_top = 41
	_overlay.add_child(_status)
	_seats = UI.row(_overlay, 0)
	_seats.anchor_top = 0.748
	_seats.anchor_bottom = 0.748
	var footer := UI.row(_overlay)
	footer.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	footer.offset_left = 56
	footer.offset_right = -56
	footer.offset_top = -115
	footer.offset_bottom = -15
	var leave := UI.button(tr("Leave lobby"), _world._on_quit_pressed, &"Quiet", UI.Icon.BACK)
	leave.size_flags_horizontal = SIZE_EXPAND | SIZE_SHRINK_BEGIN
	leave.size_flags_vertical = SIZE_SHRINK_CENTER
	footer.add_child(leave)
	_start = UI.button(tr("Start game"), _world._on_start_pressed, &"Play")
	_start.custom_minimum_size = Vector2(482, 94)
	_start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_start.visible = NetworkManager.is_host()
	_start.disabled = true
	footer.add_child(_start)
	if not NetworkManager.is_host():
		footer.add_child(UI.label(tr("Waiting for the host to start…"), 32, UI.GOLD, true))
	_guide = UI.button(tr("Field guide"), _world.castle_hud.toggle_pause, &"Quiet", UI.Icon.BOOK)
	_guide.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_guide.size_flags_horizontal = SIZE_EXPAND | SIZE_SHRINK_END
	_guide.size_flags_vertical = SIZE_SHRINK_CENTER
	footer.add_child(_guide)
	_world.player_container.child_order_changed.connect(_mark_dirty)
	NetworkManager.peer_list_changed.connect(_mark_dirty.unbind(1))
	resized.connect(_layout)
	_layout()

func _layout() -> void:
	var width := Stage.seat_width(size) * GameState.target_player_count
	_seats.offset_left = (size.x - width) * 0.5
	_seats.offset_right = (size.x + width) * 0.5

func set_paused(paused: bool) -> void:
	_overlay.visible = not paused
	if _stage:
		_stage.modulate = Color("65677a") if paused else Color.WHITE
	if not paused:
		if not _start.disabled:
			_start.grab_focus()
		elif not _start.visible:
			_guide.grab_focus()

func _mark_dirty() -> void:
	_dirty = true

func refresh(can_start: bool) -> void:
	if _dirty:
		_dirty = false
		_fill_seats()
	var focus_start := can_start and _start.disabled and not get_viewport().gui_get_focus_owner()
	_start.disabled = not can_start
	if focus_start:
		_start.grab_focus()
	if _start.visible and not can_start:
		_status.text = tr("Waiting for players to load…")
	else:
		_status.text = tr("Friends replace bots as they join.") if _humans < GameState.target_player_count else tr("Lobby full")

func _rank(player: Node) -> int:
	if player.peer_id == MultiplayerPeer.TARGET_PEER_SERVER:
		return 0
	return -player.peer_id if player.is_bot else GameState.target_player_count + player.peer_id

func _fill_seats() -> void:
	UI.clear(_seats)
	var players: Array[Node] = _world.player_container.get_children()
	players.sort_custom(func(first: Node, second: Node) -> bool: return _rank(first) < _rank(second))
	_humans = 0
	for index in SEATING[GameState.target_player_count]:
		var column := UI.column(_seats, 0)
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var slot := column.get_index()
		if index >= players.size():
			if _stage:
				_stage.clear_seat(slot)
			continue
		var player := players[index]
		if _stage:
			_stage.dress(slot, player.looks.outfit_index, player.peer_id)
		var local: bool = player.is_local_player()
		column.add_child(UI.image(MARK, Vector2(184, 16), UI.MINT if local else Color(UI.GOLD, 0.61)))
		var nameplate := UI.label(player.label.text, 33, UI.MINT if local else UI.PAPER, true)
		nameplate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nameplate.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nameplate.tooltip_text = nameplate.text
		nameplate.mouse_filter = MOUSE_FILTER_PASS
		column.add_child(nameplate)
		var badges := UI.row(column, 7)
		badges.alignment = BoxContainer.ALIGNMENT_CENTER
		if player.is_bot:
			badges.add_child(UI.label(tr("Bot"), 17, UI.MUTED))
		else:
			_humans += 1
			var badge := tr("Host") if player.peer_id == MultiplayerPeer.TARGET_PEER_SERVER else tr("Guest")
			if local:
				badge = tr("You · %s") % badge
			badges.add_child(UI.label(badge, 17, UI.GOLD))
			badges.add_child(UI.image(UI.icon(UI.Icon.CHECK), Vector2(18, 18), UI.MINT))
			badges.add_child(UI.label(tr("Ready"), 17, UI.MINT))
	_count.text = tr("%d / %d players") % [_humans, GameState.target_player_count]
