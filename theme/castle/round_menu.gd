extends MarginContainer

const UI := preload("res://theme/castle/castle_theme.gd")
const Guide := preload("res://theme/castle/guide.gd")

var world: Node3D
var _panel: PanelContainer
var _content: VBoxContainer
var _roster: VBoxContainer
var _start: Button
var _lobby_state: Label
var _roster_dirty := true

func _init(node: Node3D) -> void:
	world = node
	UI.full_rect(self)
	_panel = PanelContainer.new()
	_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(_panel)
	_content = UI.column(_panel, 16)

func _ready() -> void:
	world.player_container.child_order_changed.connect(_mark_roster_dirty)
	NetworkManager.peer_list_changed.connect(_mark_roster_dirty.unbind(1))

func _mark_roster_dirty() -> void:
	_roster_dirty = true

func _draw() -> void:
	if GameState.game_state != GameState.State.LOBBY or GameState.is_paused:
		draw_rect(Rect2(Vector2.ZERO, size), Color("0509138c"))

func update_view() -> void:
	var lobby := GameState.game_state == GameState.State.LOBBY and not GameState.solo_session
	var results := GameState.game_state == GameState.State.RESULTS
	visible = GameState.is_paused or lobby or results
	UI.clear(_content)
	if not visible:
		return
	queue_redraw()
	var side_panel := lobby and not GameState.is_paused
	add_theme_constant_override("margin_right", 36 if side_panel else 0)
	_panel.size_flags_horizontal = Control.SIZE_SHRINK_END if side_panel else Control.SIZE_SHRINK_CENTER
	var actions: HBoxContainer
	if results:
		_panel.custom_minimum_size.x = 630
		var hiders_won := GameState.winner == 1
		_content.add_child(UI.label(tr("Hiders win") if hiders_won else tr("Hunter wins"), 50, UI.GOLD, true))
		_content.add_child(UI.label(tr("%d escaped    ·    %d caught    ·    %d/%d rituals") % [
			GameState.escaped_peer_ids.size(), GameState.captured_peer_ids.size(), GameState.shrines_completed, GameState.shrines_total,
		], 19, UI.MUTED))
		_roster = UI.column(_content, 6)
		_fill_roster(true)
		if not NetworkManager.is_host():
			_content.add_child(UI.label(tr("Waiting for the host to start a new lobby…"), 18, UI.MUTED))
		actions = UI.row(_content)
		if NetworkManager.is_host():
			var replay := UI.button(tr("Play again") if GameState.solo_session else tr("Back to lobby"), GameState.restart_round, &"Primary")
			actions.add_child(replay)
			replay.grab_focus()
	elif side_panel:
		_panel.custom_minimum_size.x = 446
		_content.add_child(UI.label(tr("Steam lobby") if NetworkManager.is_using_steam() else tr("LAN lobby"), 40, UI.GOLD, true))
		_lobby_state = UI.paragraph("")
		_content.add_child(_lobby_state)
		_roster = UI.column(_content, 6)
		_roster_dirty = true
		_start = UI.button(tr("Start game"), world._on_start_pressed, &"Primary")
		_start.visible = NetworkManager.is_host()
		_start.disabled = true
		_content.add_child(_start)
		refresh_lobby()
		actions = UI.row(_content)
	else:
		_panel.custom_minimum_size.x = 845
		var heading := UI.row(_content, 30)
		heading.add_child(UI.label(tr("Field guide"), 38, UI.GOLD, true))
		if not lobby:
			heading.add_child(UI.label(tr("The clock keeps running."), 18, UI.MUTED))
		_content.add_child(Guide.new())
		actions = UI.row(_content)
		var resume := UI.button(tr("Resume"), world.castle_hud.toggle_pause, &"Primary")
		actions.add_child(resume)
		resume.grab_focus()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	var quit := UI.button(tr("Main menu"), world._on_quit_pressed, &"Quiet", UI.Icon.BACK)
	quit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	quit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	actions.add_theme_constant_override("separation", 35)
	actions.add_child(quit)

func refresh_lobby() -> void:
	if _roster_dirty:
		_roster_dirty = false
		_fill_roster(false)
	if NetworkManager.is_host():
		var can_start: bool = world.round_utils.can_start()
		var focus_start := can_start and _start.disabled and get_viewport().gui_get_focus_owner() == null
		_start.disabled = not can_start
		if focus_start:
			_start.grab_focus()
		_lobby_state.text = tr("Waiting for players to load…") if _start.disabled else tr("Friends replace bots as they join.")
	else:
		_lobby_state.text = tr("Waiting for the host to start…")

func _fill_roster(results: bool) -> void:
	UI.clear(_roster)
	for player in world.player_container.get_children():
		var hunter: bool = results and player.peer_id == GameState.hunter_peer_id
		var row := UI.row(_roster, 12)
		row.add_child(UI.image(UI.portrait(hunter, player.looks.outfit_index), Vector2(44, 44)))
		var player_name := UI.label(player.label.text, 19, UI.MINT if player.is_local_player() else UI.PAPER)
		player_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		player_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(player_name)
		var note := UI.label("", 17, UI.MUTED)
		if not results:
			if player.is_bot:
				note.text = tr("Bot")
			elif player.is_local_player():
				note.text = tr("You")
			else:
				note.text = tr("Host") if player.peer_id == MultiplayerPeer.TARGET_PEER_SERVER else tr("Ready")
		elif hunter:
			note.text = tr("Hunter")
			note.add_theme_color_override("font_color", UI.GOLD)
		elif GameState.escaped_peer_ids.has(player.peer_id):
			note.text = tr("Escaped")
			note.add_theme_color_override("font_color", UI.MINT)
		elif GameState.captured_peer_ids.has(player.peer_id):
			note.text = tr("Caught")
			note.add_theme_color_override("font_color", UI.DANGER)
		else:
			note.text = tr("Inside")
		row.add_child(note)
