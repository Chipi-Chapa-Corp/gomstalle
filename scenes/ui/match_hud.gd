class_name MatchHud
extends CanvasLayer

const COLOR_BG := Color("111726", 0.92)
const COLOR_BG_SOLID := Color("111726")
const COLOR_SURFACE := Color("182136", 0.94)
const COLOR_CARD := Color("1d2740", 0.95)
const COLOR_GOLD := Color("f3c465")
const COLOR_BORDER := Color("2d3a59")
const COLOR_TEXT := Color("f2ecdc")
const COLOR_TEXT_MUTED := Color("9aa6bf")
const COLOR_GNOME := Color("4de094")
const COLOR_KNIGHT := Color("f4665c")
const COLOR_CYAN := Color("57dcf2")
const COLOR_DIMMER := Color(0.03, 0.05, 0.09, 0.78)

const MAX_TOASTS := 4
const TOAST_DURATION := 4.2
const TOAST_FADE_TIME := 0.8

class MatchMenu extends ColorRect:
	signal resume_requested

	func _unhandled_input(event: InputEvent) -> void:
		if is_visible_in_tree() and get_tree().paused and event.is_action_pressed("menu"):
			get_viewport().set_input_as_handled()
			resume_requested.emit()

class MarkerPointer extends Control:
	var direction := Vector2.ZERO:
		set(value):
			if not direction.is_equal_approx(value):
				direction = value
				queue_redraw()

	func _draw() -> void:
		var center := size * 0.5
		if direction == Vector2.ZERO:
			draw_circle(center, 3.5, Color.WHITE, true, -1.0, true)
		else:
			var back := center - direction * 4.0
			var wing := direction.orthogonal() * 5.0
			draw_colored_polygon(PackedVector2Array([center + direction * 6.0, back + wing, back - wing]), Color.WHITE)

class SkillCheckBar extends Control:
	var cursor_value: float = 0.0
	var zone_start_value: float = 0.4
	var zone_end_value: float = 0.65
	var great_start_value: float = 0.5
	var great_end_value: float = 0.56

	func _draw() -> void:
		var track_rect := Rect2(Vector2.ZERO, size)
		draw_rect(track_rect, Color("0b101c", 0.96), true)
		draw_rect(track_rect, Color("49587a"), false, 2.0)

		var safe_start := clampf(zone_start_value, 0.0, 1.0)
		var safe_end := clampf(zone_end_value, safe_start, 1.0)
		var success_rect := Rect2(
			Vector2(size.x * safe_start, 3.0),
			Vector2(maxf(2.0, size.x * (safe_end - safe_start)), size.y - 6.0)
		)
		draw_rect(success_rect, Color("2fb975", 0.85), true)

		var bonus_start := clampf(great_start_value, safe_start, safe_end)
		var bonus_end := clampf(great_end_value, bonus_start, safe_end)
		var great_rect := Rect2(
			Vector2(size.x * bonus_start, 2.0),
			Vector2(maxf(2.0, size.x * (bonus_end - bonus_start)), size.y - 4.0)
		)
		draw_rect(great_rect, Color("f3c465", 0.98), true)

		var needle_pos := clampf(cursor_value, 0.0, 1.0) * size.x
		var glow_rect := Rect2(Vector2(needle_pos - 4.0, -3.0), Vector2(8.0, size.y + 6.0))
		draw_rect(glow_rect, Color("f3c465", 0.35), true)
		var needle_rect := Rect2(Vector2(needle_pos - 2.0, -4.0), Vector2(4.0, size.y + 8.0))
		draw_rect(needle_rect, Color.WHITE, true)

var _root: Control
var _marker_layer: Control
var _hud_group: Control

var _is_knight := false
var _phase_label: Label
var _timer_label: Label
var _sunstone_pips_label: Label
var _counts_label: Label
var _role_badge_panel: PanelContainer
var _role_badge_label: Label
var _perk_badges_row: HBoxContainer

var _crosshair_dot: ColorRect
var _prompt_center: CenterContainer
var _prompt_panel: PanelContainer
var _prompt_label: Label

var _skill_panel: PanelContainer
var _skill_bar: SkillCheckBar

var _stamina_bar: ProgressBar
var _power_chip: Dictionary = {}
var _snare_chip: Dictionary = {}
var _freeze_chip: Dictionary = {}
var _gadget_chip: Dictionary = {}
var _cam_chip: Dictionary = {}
var _mushrooms_label: Label
var _relics_label: Label

var _toast_column: VBoxContainer
var _toast_entries: Array[Dictionary] = []

var _marker_pool: Array[Dictionary] = []

var _lobby_overlay: ColorRect
var _lobby_peers_box: VBoxContainer
var _lobby_status_label: Label
var _lobby_start_button: Button
var _lobby_quit_button: Button
var _lobby_perk_picker: PerkPicker
var _lobby_start_cb: Callable
var _lobby_quit_cb: Callable
var _lobby_peers_cache: Array = []
var _balance_queued := false
var _lobby_loading := false
var _lobby_margin: MarginContainer
var _roster_panel: PanelContainer

var _results_overlay: ColorRect
var _results_title_label: Label
var _results_reason_label: Label
var _results_stats_box: VBoxContainer
var _results_waiting_label: Label
var _results_replay_button: Button
var _results_lobby_button: Button
var _results_menu_button: Button
var _results_replay_cb: Callable
var _results_lobby_cb: Callable
var _results_menu_cb: Callable

var _pause_overlay: MatchMenu
var _pause_title: Label
var _gnome_guide: VBoxContainer
var _knight_guide: VBoxContainer
var _pause_settings_box: VBoxContainer
var _pause_settings_panel: SettingsPanel
var _pause_settings_open := false
var _pause_resume_button: Button
var _pause_settings_button: Button
var _pause_lobby_button: Button
var _pause_menu_button: Button
var _pause_resume_cb: Callable
var _pause_lobby_cb: Callable
var _pause_menu_cb: Callable

func _ready() -> void:
	layer = 10
	_build_root()
	_build_top_bar()
	_build_center_elements()
	_build_skill_check_overlay()
	_build_bottom_bar()
	_build_toast_feed()
	_build_lobby_overlay()
	_build_pause_overlay()
	_build_results_overlay()
	set_prompt("")
	set_skill_check(false, 0.0, 0.4, 0.65, 0.5, 0.56)
	update_stamina(1.0)
	update_abilities({})
	GameState.loadouts_changed.connect(_on_loadouts_changed)
	_sync_initial_from_game_state()

func _exit_tree() -> void:
	if GameState.match_settings_changed.is_connected(_update_lobby_balance):
		GameState.match_settings_changed.disconnect(_update_lobby_balance)
	if GameState.loadouts_changed.is_connected(_on_loadouts_changed):
		GameState.loadouts_changed.disconnect(_on_loadouts_changed)

func _process(delta: float) -> void:
	if _toast_entries.is_empty():
		return
	var index := _toast_entries.size() - 1
	while index >= 0:
		var entry: Dictionary = _toast_entries[index]
		var remaining: float = entry["remaining"] - delta
		entry["remaining"] = remaining
		var node: Control = entry["node"]
		if remaining <= 0.0:
			node.queue_free()
			_toast_entries.remove_at(index)
		elif remaining < TOAST_FADE_TIME:
			node.modulate.a = clampf(remaining / TOAST_FADE_TIME, 0.0, 1.0)
		index -= 1

func set_hud_visible(should_show: bool) -> void:
	_hud_group.visible = should_show
	_marker_layer.visible = should_show

func update_top_bar(phase: GameState.MatchPhase, time_left: float, sunstones_lit: int, total_sunstones: int = 4, captive_count: int = 0, escaped_count: int = 0) -> void:
	if phase == GameState.MatchPhase.ENDGAME:
		_phase_label.text = "ФАЗА 2 · ПЕРЕКРОЙ ВЫХОД" if _is_knight else "ФАЗА 2 · БЕГИ В НОРУ!"
		_phase_label.add_theme_color_override("font_color", COLOR_GOLD)
	elif phase == GameState.MatchPhase.RITUAL:
		_phase_label.text = "ФАЗА 1 · ЗАЩИТИ КАМНИ" if _is_knight else "ФАЗА 1 · ПРОБУДИ %d ИЗ %d" % [GameState.SUNSTONES_REQUIRED, total_sunstones]
		_phase_label.add_theme_color_override("font_color", COLOR_TEXT)
	elif phase == GameState.MatchPhase.FINISHED:
		_phase_label.text = "МАТЧ ЗАВЕРШЁН"
		_phase_label.add_theme_color_override("font_color", COLOR_GOLD)
	else:
		_phase_label.text = "ПОДГОТОВКА К ОХОТЕ"
		_phase_label.add_theme_color_override("font_color", COLOR_TEXT_MUTED)

	var clamped_time := ceilf(maxf(0.0, time_left))
	var minutes := int(clamped_time) / 60
	var seconds := int(clamped_time) % 60
	_timer_label.text = "%02d:%02d" % [minutes, seconds]
	if clamped_time <= 15.0:
		_timer_label.add_theme_color_override("font_color", COLOR_KNIGHT)
	elif phase == GameState.MatchPhase.ENDGAME:
		_timer_label.add_theme_color_override("font_color", COLOR_GOLD)
	else:
		_timer_label.add_theme_color_override("font_color", COLOR_TEXT)

	var pips: PackedStringArray = PackedStringArray()
	for pip_index in total_sunstones:
		pips.append("✦" if pip_index < sunstones_lit else "◇")
	_sunstone_pips_label.text = " ".join(pips)
	_sunstone_pips_label.add_theme_color_override("font_color", COLOR_GOLD if sunstones_lit > 0 else COLOR_TEXT_MUTED)
	_counts_label.text = "Плен: %d  ·  Спаслись: %d" % [captive_count, escaped_count]

func set_player_loadout(is_knight: bool, perks: Array, role_subtitle: String = "") -> void:
	_is_knight = is_knight
	var accent := COLOR_KNIGHT if is_knight else COLOR_GNOME
	var role_name := "⚔️ РЫЦАРЬ" if is_knight else "🍄 ГНОМ"
	_role_badge_label.text = "%s · %s" % [role_name, role_subtitle] if not role_subtitle.is_empty() else role_name
	_role_badge_label.add_theme_color_override("font_color", accent)
	_role_badge_panel.add_theme_stylebox_override("panel", _make_box(Color(accent.r, accent.g, accent.b, 0.16), accent, 1, 6, 8, 3))

	for child in _perk_badges_row.get_children():
		_perk_badges_row.remove_child(child)
		child.queue_free()

	for raw_perk in perks:
		var perk_data := PerkCatalog.find_perk(StringName(raw_perk))
		if perk_data.is_empty():
			continue
		var perk_accent: Color = perk_data["accent"]
		var badge := PanelContainer.new()
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_theme_stylebox_override("panel", _make_box(Color(perk_accent.r, perk_accent.g, perk_accent.b, 0.14), COLOR_GOLD, 1, 6, 8, 3))
		var badge_label := Label.new()
		badge_label.text = "✦ %s" % String(perk_data["name"])
		badge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge_label.add_theme_font_size_override("font_size", 12)
		badge_label.add_theme_color_override("font_color", COLOR_TEXT)
		badge.add_child(badge_label)
		_perk_badges_row.add_child(badge)

func set_prompt(text: String) -> void:
	var clean_text := text.strip_edges()
	_prompt_label.text = clean_text
	_prompt_panel.visible = not _skill_panel.visible and not clean_text.is_empty()

func set_skill_check(active: bool, cursor: float, zone_start: float, zone_end: float, great_start: float, great_end: float) -> void:
	_skill_panel.visible = active
	_prompt_panel.visible = not active and not _prompt_label.text.is_empty()
	if not active:
		return
	_skill_bar.cursor_value = cursor
	_skill_bar.zone_start_value = zone_start
	_skill_bar.zone_end_value = zone_end
	_skill_bar.great_start_value = great_start
	_skill_bar.great_end_value = great_end
	_skill_bar.queue_redraw()

func update_stamina(ratio: float) -> void:
	var clamped := clampf(ratio, 0.0, 1.0)
	_stamina_bar.value = clamped * 100.0
	var fill_color := COLOR_KNIGHT if clamped < 0.2 else (COLOR_GOLD if clamped < 0.45 else COLOR_GNOME)
	_stamina_bar.add_theme_stylebox_override("fill", _make_box(fill_color, fill_color, 0, 5, 0, 0))

func update_abilities(state: Dictionary) -> void:
	var power_label: String = String(state.get("power_label", "Рывок"))
	var power_cd: float = float(state.get("power_cd", 0.0))
	_set_ability_chip(_power_chip, power_label, power_cd, true)

	var snare_visible: bool = bool(state.get("snare_visible", true))
	var snare_label: String = String(state.get("snare_label", "Лиана"))
	var snare_cd: float = float(state.get("snare_cd", 0.0))
	_set_ability_chip(_snare_chip, snare_label, snare_cd, snare_visible)

	var freeze_visible: bool = bool(state.get("freeze_visible", false))
	var freeze_active: bool = bool(state.get("freeze_active", false))
	var freeze_cd: float = float(state.get("freeze_cd", 0.0))
	if freeze_active:
		_set_gadget_chip(_freeze_chip, "Статуя · ЗАМЕР", true)
		(_freeze_chip["panel"] as Control).visible = freeze_visible
	else:
		_set_ability_chip(_freeze_chip, "Статуя", freeze_cd, freeze_visible)

	var gadget_name: String = String(state.get("gadget_name", "Пусто"))
	var gadget_icon: String = String(state.get("gadget_icon", "🎒"))
	var gadget_active := gadget_name != "Пусто" and not gadget_name.is_empty()
	_set_gadget_chip(_gadget_chip, "%s %s" % [gadget_icon, gadget_name], gadget_active)

	var cam_visible: bool = bool(state.get("cam_visible", false))
	var cam_mode: String = String(state.get("cam_mode", "Камера"))
	_set_gadget_chip(_cam_chip, cam_mode, cam_visible)
	(_cam_chip["panel"] as Control).visible = cam_visible

	var mushrooms := int(state.get("mushrooms", 0))
	var relics := int(state.get("relics", 0))
	_mushrooms_label.text = "🍄 %d" % mushrooms
	_relics_label.text = "✦ %d" % relics

static func marker_slot(ideal: Rect2, safe: Rect2, occupied: Array[Rect2]) -> Rect2:
	if ideal.size.x > safe.size.x or ideal.size.y > safe.size.y:
		return Rect2()
	ideal.position = ideal.position.clamp(safe.position, safe.end - ideal.size).round()
	var best := Rect2()
	for direction in [-1, 1]:
		var candidate := ideal
		for placement_attempt in occupied.size() + 1:
			if not safe.encloses(candidate):
				break
			var clear := true
			for obstacle in occupied:
				if not candidate.intersects(obstacle):
					continue
				candidate.position.y = floorf(obstacle.position.y - candidate.size.y) if direction < 0 else ceilf(obstacle.end.y)
				clear = false
				break
			if clear:
				if candidate == ideal:
					return ideal
				if not best.has_area() or absf(candidate.position.y - ideal.position.y) < absf(best.position.y - ideal.position.y):
					best = candidate
				break
	return best

func update_markers(camera: Camera3D, player_position: Vector3, markers: Array[Dictionary]) -> void:
	if not is_instance_valid(camera) or not _marker_layer.visible:
		for pooled in _marker_pool:
			(pooled["panel"] as Control).visible = false
		return

	var viewport_size := get_viewport().get_visible_rect().size
	var center := viewport_size * 0.5
	var display_scale := _hud_group.scale.x
	var safe := Rect2(14.0, 98.0 * display_scale, viewport_size.x - 28.0, viewport_size.y - 200.0 * display_scale)
	var occupied: Array[Rect2] = [Rect2(center - Vector2(48, 34), Vector2(96, 34 + viewport_size.y * 0.17))]
	for overlay: Control in [_prompt_panel, _skill_panel]:
		if overlay.visible:
			var holder := overlay.get_parent() as CenterContainer
			var extent := (overlay.get_combined_minimum_size() * display_scale).ceil()
			var origin := holder.get_global_rect().get_center() - extent * 0.5
			occupied.append(Rect2(origin.floor(), extent).grow(6))
	if not _toast_entries.is_empty():
		var feed := _toast_column.get_global_rect()
		feed.size.y = _toast_column.get_combined_minimum_size().y * display_scale
		occupied.append(feed.grow(6))

	while _marker_pool.size() < markers.size():
		_marker_pool.append(_create_marker_widget())

	for pool_index in _marker_pool.size():
		var widget: Dictionary = _marker_pool[pool_index]
		var panel: PanelContainer = widget["panel"]
		if pool_index >= markers.size():
			panel.visible = false
			continue
		var marker_data := markers[pool_index]
		var target_position: Vector3 = marker_data["pos"]
		var world_pos := target_position + Vector3.UP * float(marker_data.get("height", 0.0))
		var behind := camera.is_position_behind(world_pos)
		var screen_pos: Vector2
		var direction := Vector2.ZERO
		if behind:
			var relative := camera.to_local(world_pos)
			direction = Vector2(relative.x, maxf(0.01, relative.z)).normalized()
			screen_pos = Vector2(center.x * (1.0 + direction.x), viewport_size.y)
		else:
			screen_pos = camera.unproject_position(world_pos)
			if not Rect2(Vector2.ZERO, viewport_size).has_point(screen_pos):
				direction = center.direction_to(screen_pos)
		if direction != Vector2.ZERO and not marker_data["clamp"]:
			panel.visible = false
			continue

		var distance := roundi(player_position.distance_to(target_position))
		var label: Label = widget["label"]
		var pointer: MarkerPointer = widget["pointer"]
		var color: Color = marker_data["color"]
		if pointer.modulate != color:
			pointer.modulate = color
			panel.add_theme_stylebox_override("panel", _make_box(Color("0e1422", 0.91), color, 1, 6, 7, 3))
		var caption := String(marker_data["label"])
		var rise := target_position.y - player_position.y
		if marker_data.get("floor_hint", false) and distance <= 18 and absf(rise) >= 2.0:
			caption += " · выше" if rise > 0.0 else " · ниже"
		label.text = "%s · %d м" % [caption, distance]
		panel.visible = true
		panel.reset_size()
		var slot := marker_slot(Rect2(screen_pos - panel.size * 0.5, panel.size), safe, occupied)
		panel.visible = slot.has_area()
		if not panel.visible:
			continue
		panel.position = slot.position
		occupied.append(slot.grow(4.0))
		if direction == Vector2.ZERO and not slot.has_point(screen_pos):
			direction = slot.get_center().direction_to(screen_pos)
		pointer.direction = direction

func push_toast(text: String, color: Color = COLOR_GOLD) -> void:
	for entry in _toast_entries:
		if entry["text"] == text:
			entry["remaining"] = TOAST_DURATION
			(entry["node"] as Control).modulate.a = 1.0
			return
	var limit := clampi(floori(get_viewport().get_visible_rect().size.y / 210.0), 2, MAX_TOASTS)
	while _toast_entries.size() >= limit:
		var oldest: Dictionary = _toast_entries.pop_front()
		(oldest["node"] as Control).queue_free()

	var toast_panel := PanelContainer.new()
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_panel.add_theme_stylebox_override("panel", _make_box(COLOR_BG, color, 2, 8, 12, 8))

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	toast_panel.add_child(row)

	var accent_bar := ColorRect.new()
	accent_bar.custom_minimum_size = Vector2(4.0, 18.0)
	accent_bar.color = color
	accent_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(accent_bar)

	var message_label := Label.new()
	message_label.text = text
	message_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.custom_minimum_size = Vector2(240.0, 0.0)
	message_label.add_theme_font_size_override("font_size", 14)
	message_label.add_theme_color_override("font_color", COLOR_TEXT)
	row.add_child(message_label)

	_toast_column.add_child(toast_panel)
	_toast_entries.append({"node": toast_panel, "remaining": TOAST_DURATION, "text": text})

func show_lobby_panel(is_host: bool, peers: Array, start_cb: Callable, quit_cb: Callable) -> void:
	_lobby_start_cb = start_cb
	_lobby_quit_cb = quit_cb
	_lobby_peers_cache = peers.duplicate(true)
	if _lobby_perk_picker.host_controls_enabled != is_host:
		_lobby_status_label.text = ""
	_lobby_perk_picker.set_host_controls_enabled(is_host)
	_lobby_perk_picker.refresh_state()
	_lobby_start_button.visible = is_host
	if is_host:
		_update_lobby_balance()
	elif _lobby_status_label.text.is_empty():
		_lobby_status_label.text = "Ожидание хоста…"
	_populate_lobby_peers(_lobby_peers_cache)
	_pause_overlay.visible = false
	_results_overlay.visible = false
	_lobby_overlay.visible = true
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func set_start_readiness(loaded: bool, enough_players: bool) -> void:
	if _lobby_loading != (not loaded):
		_lobby_loading = not loaded
		_update_lobby_balance()
	if _results_overlay.visible and _results_replay_button.visible:
		_results_replay_button.disabled = not loaded or not enough_players
		_results_replay_button.text = "СЫГРАТЬ СНОВА" if not _results_replay_button.disabled else "ЖДЁМ ИГРОКОВ"

func _update_lobby_balance() -> void:
	if not _lobby_perk_picker.host_controls_enabled:
		return
	var players := _lobby_peers_cache.size()
	var total := maxi(players, WorldPlayerListUtils.MIN_BOT_MATCH_ACTORS) if GameState.fill_with_bots else players
	var hunters := GameState.resolved_hunter_count(total)
	_lobby_start_button.disabled = total < 2 or _lobby_loading
	_set_lobby_balance(players, total, hunters)
	if not _balance_queued and not GameState.solo_practice_mode and NetworkManager.is_host():
		_balance_queued = true
		_send_lobby_balance.call_deferred()

func _send_lobby_balance() -> void:
	_balance_queued = false
	if not is_inside_tree() or not _lobby_overlay.visible or not NetworkManager.is_host():
		return
	if GameState.game_state != GameState.State.LOBBY or GameState.solo_practice_mode:
		return
	var players := _lobby_peers_cache.size()
	var total := maxi(players, WorldPlayerListUtils.MIN_BOT_MATCH_ACTORS) if GameState.fill_with_bots else players
	var hunters := GameState.resolved_hunter_count(total)
	var connected := multiplayer.get_peers()
	for peer_id in NetworkManager.get_ready_world_peers():
		if connected.has(peer_id):
			_set_lobby_balance.rpc_id(peer_id, players, total, hunters)

@rpc("authority", "call_remote", "reliable")
func _set_lobby_balance(players: int, total: int, hunters: int) -> void:
	var host := _lobby_perk_picker.host_controls_enabled
	if host and _lobby_loading:
		_lobby_status_label.text = "Ждём загрузки игроков…"
		return
	if total < 2:
		_lobby_status_label.text = "Дождитесь второго игрока или включите ботов." if host else "Ждём ещё одного игрока…"
		return
	var layout := "Охотники: %d  ·  Гномы: %d" % [hunters, total - hunters]
	var roster := "Игроки: %d  ·  Боты: %d" % [players, total - players]
	_lobby_status_label.text = layout + "\n" + roster + ("" if host else "\nОжидание хоста…")

func hide_lobby_panel() -> void:
	_lobby_perk_picker.cancel_replacement()
	_lobby_overlay.visible = false

func clear_round_messages() -> void:
	for entry in _toast_entries:
		var toast: Control = entry["node"]
		toast.visible = false
		toast.queue_free()
	_toast_entries.clear()
	set_prompt("")

func show_pause_menu(resume_cb: Callable, lobby_cb: Callable, menu_cb: Callable) -> void:
	_pause_resume_cb = resume_cb
	_pause_lobby_cb = lobby_cb
	_pause_menu_cb = menu_cb
	_pause_lobby_button.visible = lobby_cb.is_valid()
	_pause_title.text = "ПАУЗА" if GameState.solo_practice_mode else "МАТЧ ИДЁТ"
	_pause_settings_open = false
	_sync_pause_side_panel()
	_pause_overlay.visible = true
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func hide_pause_menu() -> void:
	_pause_settings_open = false
	_pause_overlay.visible = false

func _sync_pause_side_panel() -> void:
	_pause_settings_box.visible = _pause_settings_open
	_knight_guide.visible = not _pause_settings_open and _is_knight
	_gnome_guide.visible = not _pause_settings_open and not _is_knight
	_pause_settings_button.text = "ПОДСКАЗКА" if _pause_settings_open else "НАСТРОЙКИ"
	if _pause_settings_open and _pause_settings_panel != null:
		_pause_settings_panel.refresh()

func show_results(gnomes_won: bool, summary: Dictionary, replay_cb: Callable, lobby_cb: Callable, menu_cb: Callable) -> void:
	_results_replay_cb = replay_cb
	_results_lobby_cb = lobby_cb
	_results_menu_cb = menu_cb
	var accent := COLOR_GNOME if gnomes_won else COLOR_KNIGHT
	_results_title_label.text = "ПОБЕДА ГНОМОВ" if gnomes_won else "ПОБЕДА РЫЦАРЕЙ"
	_results_title_label.add_theme_color_override("font_color", accent)
	_results_reason_label.text = String(summary.get("reason", ""))
	_results_reason_label.visible = not _results_reason_label.text.is_empty()

	for child in _results_stats_box.get_children():
		_results_stats_box.remove_child(child)
		child.free()

	var stat_rows: Array[Dictionary] = [
		{"label": "Камни Солнца", "value": "%d / %d" % [int(summary.get("sunstones", 0)), GameState.SUNSTONES_REQUIRED]},
		{"label": "Спаслись", "value": str(int(summary.get("escaped", 0)))},
	]
	if summary.has("captured"):
		stat_rows.append({"label": "Поймано", "value": str(int(summary["captured"]))})
	if summary.has("duration"):
		var elapsed := int(summary["duration"])
		stat_rows.append({"label": "Время", "value": "%02d:%02d" % [elapsed / 60, elapsed % 60]})

	for stat_entry in stat_rows:
		var stat_row := HBoxContainer.new()
		stat_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var name_label := Label.new()
		name_label.text = String(stat_entry["label"])
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.add_theme_font_size_override("font_size", 15)
		name_label.add_theme_color_override("font_color", COLOR_TEXT_MUTED)
		stat_row.add_child(name_label)

		var value_label := Label.new()
		value_label.text = String(stat_entry["value"])
		value_label.add_theme_font_size_override("font_size", 17)
		value_label.add_theme_color_override("font_color", COLOR_GOLD)
		stat_row.add_child(value_label)
		_results_stats_box.add_child(stat_row)

	var has_host_actions := replay_cb.is_valid() or lobby_cb.is_valid()
	_results_replay_button.visible = replay_cb.is_valid()
	_results_lobby_button.visible = lobby_cb.is_valid()
	_results_waiting_label.visible = not has_host_actions
	_pause_overlay.visible = false
	_lobby_overlay.visible = false
	_results_overlay.visible = true
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func hide_results() -> void:
	_results_overlay.visible = false

func _on_loadouts_changed() -> void:
	if _lobby_overlay.visible:
		_populate_lobby_peers(_lobby_peers_cache)

func _local_peer_id() -> int:
	if GameState.solo_practice_mode or multiplayer.multiplayer_peer == null:
		return 1
	return multiplayer.get_unique_id()

func _sync_initial_from_game_state() -> void:
	update_top_bar(
		GameState.match_phase,
		GameState.phase_timer,
		GameState.lit_sunstone_count(),
		GameState.sunstone_progress.size(),
		0,
		GameState.escaped_peer_ids.size()
	)
	var is_knight := GameState.local_role_preference == "knight"
	var perks := GameState.local_knight_perks if is_knight else GameState.local_gnome_perks
	set_player_loadout(is_knight, perks)

func _build_root() -> void:
	_root = Control.new()
	_root.theme = StorybookTheme.shared
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_marker_layer = Control.new()
	_marker_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_marker_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_marker_layer)

	_hud_group = Control.new()
	_hud_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_hud_group)
	_fit_to_view(_hud_group, Vector2(900.0, 500.0))

func _fit_to_view(content: Control, minimum: Vector2) -> void:
	var resize_content := func() -> void:
		var extent := _root.size
		if extent.x <= 0.0 or extent.y <= 0.0:
			return
		var factor := minf(1.0, minf(extent.x / minimum.x, extent.y / minimum.y))
		content.scale = Vector2.ONE * factor
		content.size = extent / factor
	_root.resized.connect(resize_content)
	resize_content.call()

func _build_top_bar() -> void:
	var top_margin := MarginContainer.new()
	top_margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.add_theme_constant_override("margin_left", 18)
	top_margin.add_theme_constant_override("margin_right", 18)
	top_margin.add_theme_constant_override("margin_top", 14)
	_hud_group.add_child(top_margin)

	var top_row := HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_theme_constant_override("separation", 12)
	top_margin.add_child(top_row)

	var left_panel := PanelContainer.new()
	left_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_panel.add_theme_stylebox_override("panel", _make_box(COLOR_BG, COLOR_BORDER, 1, 10, 12, 8))
	top_row.add_child(left_panel)

	var left_column := VBoxContainer.new()
	left_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_column.add_theme_constant_override("separation", 5)
	left_panel.add_child(left_column)

	_role_badge_panel = PanelContainer.new()
	_role_badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_column.add_child(_role_badge_panel)

	_role_badge_label = Label.new()
	_role_badge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_role_badge_label.add_theme_font_size_override("font_size", 13)
	_role_badge_panel.add_child(_role_badge_label)

	_perk_badges_row = HBoxContainer.new()
	_perk_badges_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_perk_badges_row.add_theme_constant_override("separation", 6)
	left_column.add_child(_perk_badges_row)

	var left_spacer := Control.new()
	left_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(left_spacer)

	var center_panel := PanelContainer.new()
	center_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_panel.add_theme_stylebox_override("panel", _make_box(COLOR_BG, COLOR_GOLD, 2, 12, 22, 8))
	top_row.add_child(center_panel)

	var center_column := VBoxContainer.new()
	center_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_column.alignment = BoxContainer.ALIGNMENT_CENTER
	center_column.add_theme_constant_override("separation", 2)
	center_panel.add_child(center_column)

	_phase_label = Label.new()
	_phase_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_phase_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_phase_label.add_theme_font_size_override("font_size", 13)
	center_column.add_child(_phase_label)

	var timer_row := HBoxContainer.new()
	timer_row.alignment = BoxContainer.ALIGNMENT_CENTER
	timer_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	timer_row.add_theme_constant_override("separation", 18)
	center_column.add_child(timer_row)

	_sunstone_pips_label = Label.new()
	_sunstone_pips_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sunstone_pips_label.add_theme_font_size_override("font_size", 22)
	timer_row.add_child(_sunstone_pips_label)

	_timer_label = Label.new()
	_timer_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_timer_label.add_theme_font_size_override("font_size", 28)
	timer_row.add_child(_timer_label)

	var right_spacer := Control.new()
	right_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(right_spacer)

	var right_panel := PanelContainer.new()
	right_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_panel.add_theme_stylebox_override("panel", _make_box(COLOR_BG, COLOR_BORDER, 1, 10, 14, 10))
	top_row.add_child(right_panel)

	_counts_label = Label.new()
	_counts_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_counts_label.add_theme_font_size_override("font_size", 14)
	_counts_label.add_theme_color_override("font_color", COLOR_TEXT)
	right_panel.add_child(_counts_label)

func _build_center_elements() -> void:
	_crosshair_dot = ColorRect.new()
	_crosshair_dot.custom_minimum_size = Vector2(4.0, 4.0)
	_crosshair_dot.size = Vector2(4.0, 4.0)
	_crosshair_dot.color = Color(1.0, 0.96, 0.85, 0.72)
	_crosshair_dot.anchor_left = 0.5
	_crosshair_dot.anchor_top = 0.5
	_crosshair_dot.anchor_right = 0.5
	_crosshair_dot.anchor_bottom = 0.5
	_crosshair_dot.offset_left = -2.0
	_crosshair_dot.offset_top = -2.0
	_crosshair_dot.offset_right = 2.0
	_crosshair_dot.offset_bottom = 2.0
	_crosshair_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_group.add_child(_crosshair_dot)

	_prompt_center = CenterContainer.new()
	_prompt_center.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_prompt_center.offset_top = -154.0
	_prompt_center.offset_bottom = -106.0
	_prompt_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_group.add_child(_prompt_center)

	_prompt_panel = PanelContainer.new()
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.add_theme_stylebox_override("panel", _make_box(COLOR_BG, COLOR_GOLD, 2, 10, 18, 8))
	_prompt_center.add_child(_prompt_panel)

	_prompt_label = Label.new()
	_prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_label.add_theme_font_size_override("font_size", 16)
	_prompt_label.add_theme_color_override("font_color", COLOR_TEXT)
	_prompt_panel.add_child(_prompt_label)

func _build_skill_check_overlay() -> void:
	var holder := CenterContainer.new()
	holder.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	holder.offset_top = -192.0
	holder.offset_bottom = -106.0
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_group.add_child(holder)

	_skill_panel = PanelContainer.new()
	_skill_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_skill_panel.add_theme_stylebox_override("panel", _make_box(Color("0e1422", 0.96), COLOR_GOLD, 2, 12, 18, 12))
	holder.add_child(_skill_panel)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 8)
	_skill_panel.add_child(column)

	var title_row := HBoxContainer.new()
	title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.add_theme_constant_override("separation", 12)
	column.add_child(title_row)

	var skill_label := Label.new()
	skill_label.text = "ДЕРЖИТЕ [E]  ·  [SPACE] В ЗОНЕ"
	skill_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skill_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	skill_label.add_theme_font_size_override("font_size", 14)
	skill_label.add_theme_color_override("font_color", COLOR_GOLD)
	title_row.add_child(skill_label)

	for result: String in ["■ Успех", "■ Идеал"]:
		var legend_label := Label.new()
		legend_label.text = result
		legend_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		legend_label.add_theme_font_size_override("font_size", 12)
		legend_label.add_theme_color_override("font_color", COLOR_GNOME if result == "■ Успех" else COLOR_GOLD)
		title_row.add_child(legend_label)

	_skill_bar = SkillCheckBar.new()
	_skill_bar.custom_minimum_size = Vector2(360.0, 26.0)
	_skill_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_skill_bar)

func _build_bottom_bar() -> void:
	var bottom_anchor := CenterContainer.new()
	bottom_anchor.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_anchor.offset_top = -108.0
	bottom_anchor.offset_bottom = -14.0
	bottom_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_group.add_child(bottom_anchor)

	var bar_panel := PanelContainer.new()
	bar_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_panel.add_theme_stylebox_override("panel", _make_box(COLOR_BG, COLOR_BORDER, 2, 12, 16, 10))
	bottom_anchor.add_child(bar_panel)

	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 8)
	bar_panel.add_child(column)

	_stamina_bar = ProgressBar.new()
	_stamina_bar.custom_minimum_size = Vector2(540.0, 10.0)
	_stamina_bar.show_percentage = false
	_stamina_bar.min_value = 0.0
	_stamina_bar.max_value = 100.0
	_stamina_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stamina_bar.add_theme_stylebox_override("background", _make_box(Color("090d16"), COLOR_BORDER, 1, 5, 0, 0))
	column.add_child(_stamina_bar)

	var chips_row := HBoxContainer.new()
	chips_row.alignment = BoxContainer.ALIGNMENT_CENTER
	chips_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chips_row.add_theme_constant_override("separation", 10)
	column.add_child(chips_row)

	_power_chip = _create_ability_chip("[F]", "Рывок")
	chips_row.add_child(_power_chip["panel"])

	_snare_chip = _create_ability_chip("[Q]", "Лиана")
	chips_row.add_child(_snare_chip["panel"])

	_freeze_chip = _create_ability_chip("[C]", "Статуя")
	chips_row.add_child(_freeze_chip["panel"])
	(_freeze_chip["panel"] as Control).visible = false

	_gadget_chip = _create_ability_chip("[RMB]", "🎒 Пусто")
	chips_row.add_child(_gadget_chip["panel"])

	_cam_chip = _create_ability_chip("[V]", "Камера")
	chips_row.add_child(_cam_chip["panel"])

	var counter_panel := PanelContainer.new()
	counter_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	counter_panel.add_theme_stylebox_override("panel", _make_box(COLOR_SURFACE, COLOR_BORDER, 1, 8, 10, 6))
	chips_row.add_child(counter_panel)

	var counter_row := HBoxContainer.new()
	counter_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	counter_row.add_theme_constant_override("separation", 12)
	counter_panel.add_child(counter_row)

	_mushrooms_label = Label.new()
	_mushrooms_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mushrooms_label.add_theme_font_size_override("font_size", 14)
	_mushrooms_label.add_theme_color_override("font_color", COLOR_GNOME)
	counter_row.add_child(_mushrooms_label)

	_relics_label = Label.new()
	_relics_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_relics_label.add_theme_font_size_override("font_size", 14)
	_relics_label.add_theme_color_override("font_color", COLOR_GOLD)
	counter_row.add_child(_relics_label)

func _create_ability_chip(key_text: String, initial_name: String) -> Dictionary:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _make_box(COLOR_SURFACE, COLOR_BORDER, 1, 8, 10, 6))

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 7)
	panel.add_child(row)

	var key_badge := PanelContainer.new()
	key_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	key_badge.add_theme_stylebox_override("panel", _make_box(Color("0b0f19"), COLOR_GOLD, 1, 4, 5, 2))
	row.add_child(key_badge)

	var key_label := Label.new()
	key_label.text = key_text
	key_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	key_label.add_theme_font_size_override("font_size", 11)
	key_label.add_theme_color_override("font_color", COLOR_GOLD)
	key_badge.add_child(key_label)

	var title_label := Label.new()
	title_label.text = initial_name
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_label.add_theme_font_size_override("font_size", 13)
	title_label.add_theme_color_override("font_color", COLOR_TEXT)
	row.add_child(title_label)

	var state_label := Label.new()
	state_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	state_label.add_theme_font_size_override("font_size", 12)
	state_label.add_theme_color_override("font_color", COLOR_GNOME)
	row.add_child(state_label)

	return {
		"panel": panel,
		"title": title_label,
		"state": state_label,
	}

func _set_ability_chip(chip: Dictionary, title_text: String, cooldown: float, is_visible: bool) -> void:
	var panel: PanelContainer = chip["panel"]
	var title_label: Label = chip["title"]
	var state_label: Label = chip["state"]
	panel.visible = is_visible
	title_label.text = title_text
	var is_ready := cooldown <= 0.05
	state_label.text = "ГОТОВО" if is_ready else "%.1fс" % cooldown
	state_label.add_theme_color_override("font_color", COLOR_GNOME if is_ready else COLOR_TEXT_MUTED)
	panel.add_theme_stylebox_override("panel", _make_box(COLOR_SURFACE, COLOR_GOLD if is_ready else COLOR_BORDER, 1, 8, 10, 6))

func _set_gadget_chip(chip: Dictionary, title_text: String, highlighted: bool) -> void:
	var panel: PanelContainer = chip["panel"]
	var title_label: Label = chip["title"]
	var state_label: Label = chip["state"]
	title_label.text = title_text
	state_label.text = ""
	title_label.add_theme_color_override("font_color", COLOR_GOLD if highlighted else COLOR_TEXT_MUTED)
	panel.add_theme_stylebox_override("panel", _make_box(COLOR_SURFACE, COLOR_GOLD if highlighted else COLOR_BORDER, 1, 8, 10, 6))

func _build_toast_feed() -> void:
	_toast_column = VBoxContainer.new()
	_toast_column.anchor_left = 1.0
	_toast_column.anchor_right = 1.0
	_toast_column.anchor_top = 0.0
	_toast_column.anchor_bottom = 0.0
	_toast_column.offset_left = -330.0
	_toast_column.offset_right = -18.0
	_toast_column.offset_top = 98.0
	_toast_column.offset_bottom = 420.0
	_toast_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_column.add_theme_constant_override("separation", 8)
	_hud_group.add_child(_toast_column)

func _create_marker_widget() -> Dictionary:
	var panel := PanelContainer.new()
	panel.visible = false
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marker_layer.add_child(panel)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	panel.add_child(row)

	var pointer := MarkerPointer.new()
	pointer.custom_minimum_size = Vector2(12, 12)
	pointer.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pointer.modulate = Color.TRANSPARENT
	row.add_child(pointer)

	var text_label := Label.new()
	text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_label.add_theme_font_size_override("font_size", 12)
	text_label.add_theme_color_override("font_color", COLOR_TEXT)
	row.add_child(text_label)

	return {
		"panel": panel,
		"pointer": pointer,
		"label": text_label,
	}

func _build_lobby_overlay() -> void:
	_lobby_overlay = ColorRect.new()
	_lobby_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lobby_overlay.color = COLOR_DIMMER
	_lobby_overlay.visible = false
	_lobby_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_lobby_overlay)

	_lobby_margin = MarginContainer.new()
	_lobby_overlay.add_child(_lobby_margin)
	_lobby_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var columns := HBoxContainer.new()
	columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 14)
	_lobby_margin.add_child(columns)

	_roster_panel = PanelContainer.new()
	_roster_panel.add_theme_stylebox_override("panel", _make_box(COLOR_BG_SOLID, COLOR_GOLD, 2, 12, 16, 16))
	columns.add_child(_roster_panel)

	var roster_column := VBoxContainer.new()
	roster_column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	roster_column.add_theme_constant_override("separation", 12)
	_roster_panel.add_child(roster_column)

	var header_label := Label.new()
	header_label.text = "ЛОББИ БАЗАРА"
	header_label.add_theme_font_size_override("font_size", 24)
	header_label.add_theme_color_override("font_color", COLOR_GOLD)
	roster_column.add_child(header_label)

	_lobby_status_label = Label.new()
	_lobby_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lobby_status_label.add_theme_font_size_override("font_size", 14)
	_lobby_status_label.add_theme_color_override("font_color", COLOR_TEXT_MUTED)
	roster_column.add_child(_lobby_status_label)

	var peer_scroll := ScrollContainer.new()
	peer_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	peer_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	roster_column.add_child(peer_scroll)

	_lobby_peers_box = VBoxContainer.new()
	_lobby_peers_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lobby_peers_box.add_theme_constant_override("separation", 8)
	peer_scroll.add_child(_lobby_peers_box)

	_lobby_start_button = _make_action_button("НАЧАТЬ МАТЧ", COLOR_GOLD, Color("1a2234"))
	_lobby_start_button.pressed.connect(func() -> void:
		if _lobby_start_cb.is_valid():
			_lobby_start_cb.call()
	)
	roster_column.add_child(_lobby_start_button)

	_lobby_quit_button = _make_action_button("ВЫЙТИ В МЕНЮ", COLOR_BORDER, COLOR_SURFACE)
	_lobby_quit_button.pressed.connect(func() -> void:
		if _lobby_quit_cb.is_valid():
			_lobby_quit_cb.call()
	)
	roster_column.add_child(_lobby_quit_button)

	_lobby_perk_picker = PerkPicker.new()
	_lobby_perk_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lobby_perk_picker.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_child(_lobby_perk_picker)
	_lobby_overlay.resized.connect(_fit_lobby)
	_fit_lobby()
	GameState.match_settings_changed.connect(_update_lobby_balance)

func _fit_lobby() -> void:
	var viewport_size := _lobby_overlay.size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	var menu_scale := minf(1.0, minf(viewport_size.x / 800.0, viewport_size.y / 450.0))
	var extent := viewport_size / menu_scale
	_lobby_margin.scale = Vector2.ONE * menu_scale
	_lobby_margin.offset_right = extent.x - viewport_size.x
	_lobby_margin.offset_bottom = extent.y - viewport_size.y
	var horizontal := clampi(roundi((extent.x - 736.0) / 12.0), 10, 42)
	var vertical := clampi(roundi((extent.y - 400.0) / 9.0), 10, 32)
	_lobby_margin.add_theme_constant_override("margin_left", horizontal)
	_lobby_margin.add_theme_constant_override("margin_right", horizontal)
	_lobby_margin.add_theme_constant_override("margin_top", vertical)
	_lobby_margin.add_theme_constant_override("margin_bottom", vertical)
	_roster_panel.custom_minimum_size.x = clampf(roundf(extent.x * 0.29), 220.0, 360.0)

func _populate_lobby_peers(peers: Array) -> void:
	for child in _lobby_peers_box.get_children():
		_lobby_peers_box.remove_child(child)
		child.queue_free()

	if peers.is_empty():
		var empty_label := Label.new()
		empty_label.text = "Ожидание игроков..."
		empty_label.add_theme_font_size_override("font_size", 14)
		empty_label.add_theme_color_override("font_color", COLOR_TEXT_MUTED)
		_lobby_peers_box.add_child(empty_label)
		return

	for peer_item in peers:
		var peer_name := ""
		var peer_id := 0
		if peer_item is Dictionary:
			peer_id = int(peer_item.get("peer_id", 0))
			peer_name = String(peer_item.get("name", "Игрок %d" % peer_id))
		else:
			peer_name = String(peer_item)

		var default_role := GameState.local_role_preference if peer_id == _local_peer_id() else "auto"
		var role_pref := String(GameState.peer_roles.get(peer_id, default_role))
		var role_tag := "Авто"
		if role_pref == "gnome":
			role_tag = "🍄 Гном"
		elif role_pref == "knight":
			role_tag = "⚔️ Рыцарь"

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_box(COLOR_CARD, COLOR_BORDER, 1, 8, 12, 8))
		var row := HBoxContainer.new()
		card.add_child(row)

		var name_label := Label.new()
		name_label.text = peer_name
		name_label.tooltip_text = peer_name
		name_label.mouse_filter = Control.MOUSE_FILTER_PASS
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.add_theme_font_size_override("font_size", 15)
		name_label.add_theme_color_override("font_color", COLOR_TEXT)
		row.add_child(name_label)

		var tag_label := Label.new()
		tag_label.text = role_tag
		tag_label.add_theme_font_size_override("font_size", 13)
		tag_label.add_theme_color_override("font_color", COLOR_GOLD)
		row.add_child(tag_label)

		_lobby_peers_box.add_child(card)

func _make_role_guide(hunter: bool) -> VBoxContainer:
	var guide := VBoxContainer.new()
	guide.custom_minimum_size.x = 370.0
	guide.add_theme_constant_override("separation", 9)
	var title := Label.new()
	title.text = "РЫЦАРЬ" if hunter else "ГНОМ"
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", COLOR_KNIGHT if hunter else COLOR_GNOME)
	guide.add_child(title)
	var goal := Label.new()
	goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal.text = "Сорви зарядку Камней. Если Нора открылась, перехвати гномов у выхода." if hunter else "Пробуди %d Камня из %d. Когда Нора откроется, добеги до неё за %d секунд." % [GameState.SUNSTONES_REQUIRED, BazaarLayout.SUNSTONES.size(), int(GameState.ENDGAME_DURATION)]
	goal.add_theme_color_override("font_color", COLOR_TEXT)
	goal.add_theme_font_size_override("font_size", 15)
	guide.add_child(goal)
	var controls := GridContainer.new()
	controls.columns = 2
	controls.add_theme_constant_override("h_separation", 16)
	controls.add_theme_constant_override("v_separation", 6)
	var bindings := {
		"WASD · Shift": "Двигаться и бежать",
		"Пробел": "Прыгнуть",
		"ЛКМ": "Схватить гнома, статую или Камень",
		"E": "Запереть пленника в Загоне",
		"F": "Применить способность рыцаря",
		"V": "Сменить вид камеры",
	}
	if not hunter:
		bindings = {
			"WASD · Shift": "Двигаться и бежать",
			"Ctrl · C": "Красться · Замереть статуей",
			"E": "Камень, спасение или отмычка в Загоне",
			"Пробел": "Прыжок или удар в цветной зоне",
			"F": "Рывок, в мешке — брыкаться",
			"Q · ПКМ": "Поставить лиану · Предмет",
		}
	for binding: String in bindings:
		var key := Label.new()
		key.text = binding
		key.add_theme_font_size_override("font_size", 14)
		key.add_theme_color_override("font_color", COLOR_GOLD)
		controls.add_child(key)
		var action := Label.new()
		action.text = bindings[binding]
		action.add_theme_font_size_override("font_size", 14)
		action.add_theme_color_override("font_color", COLOR_TEXT)
		controls.add_child(action)
	guide.add_child(controls)
	return guide

func _build_pause_overlay() -> void:
	_pause_overlay = MatchMenu.new()
	_pause_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	_pause_overlay.resume_requested.connect(func() -> void:
		if _pause_resume_cb.is_valid():
			_pause_resume_cb.call()
	)
	_pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.color = Color(0.03, 0.05, 0.09, 0.68)
	_pause_overlay.visible = false
	_pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_pause_overlay)

	var center := CenterContainer.new()
	_pause_overlay.add_child(center)
	_fit_to_view(center, Vector2(720.0, 420.0))

	var panel := PanelContainer.new()
	var pause_box := _make_box(COLOR_BG_SOLID, COLOR_GOLD, 2, 14, 24, 22)
	pause_box.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
	pause_box.shadow_size = 18
	panel.add_theme_stylebox_override("panel", pause_box)
	center.add_child(panel)

	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation", 22)
	panel.add_child(layout)

	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 220.0
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 10)
	layout.add_child(column)
	layout.add_child(VSeparator.new())
	_gnome_guide = _make_role_guide(false)
	_knight_guide = _make_role_guide(true)
	layout.add_child(_gnome_guide)
	layout.add_child(_knight_guide)
	_pause_settings_box = VBoxContainer.new()
	_pause_settings_box.custom_minimum_size.x = 370.0
	_pause_settings_box.visible = false
	_pause_settings_box.add_theme_constant_override("separation", 10)
	var settings_title := Label.new()
	settings_title.text = "НАСТРОЙКИ"
	settings_title.add_theme_font_size_override("font_size", 19)
	settings_title.add_theme_color_override("font_color", COLOR_GOLD)
	_pause_settings_box.add_child(settings_title)
	_pause_settings_panel = SettingsPanel.new()
	_pause_settings_box.add_child(_pause_settings_panel)
	layout.add_child(_pause_settings_box)

	_pause_title = Label.new()
	_pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_title.add_theme_font_size_override("font_size", 22)
	_pause_title.add_theme_color_override("font_color", COLOR_GOLD)
	column.add_child(_pause_title)

	var divider := ColorRect.new()
	divider.custom_minimum_size = Vector2(0.0, 1.0)
	divider.color = Color(COLOR_GOLD.r, COLOR_GOLD.g, COLOR_GOLD.b, 0.35)
	column.add_child(divider)

	_pause_resume_button = _make_action_button("ПРОДОЛЖИТЬ", COLOR_GOLD, Color("1a2234"))
	_pause_resume_button.pressed.connect(func() -> void:
		if _pause_resume_cb.is_valid():
			_pause_resume_cb.call()
	)
	column.add_child(_pause_resume_button)

	_pause_settings_button = _make_action_button("НАСТРОЙКИ", COLOR_BORDER, COLOR_SURFACE)
	_pause_settings_button.pressed.connect(func() -> void:
		_pause_settings_open = not _pause_settings_open
		_sync_pause_side_panel()
	)
	column.add_child(_pause_settings_button)

	_pause_lobby_button = _make_action_button("В ЛОББИ", COLOR_BORDER, COLOR_SURFACE)
	_pause_lobby_button.pressed.connect(func() -> void:
		if _pause_lobby_cb.is_valid():
			_pause_lobby_cb.call()
	)
	column.add_child(_pause_lobby_button)

	_pause_menu_button = _make_action_button("ГЛАВНОЕ МЕНЮ", COLOR_BORDER, COLOR_BG)
	_pause_menu_button.pressed.connect(func() -> void:
		if _pause_menu_cb.is_valid():
			_pause_menu_cb.call()
	)
	column.add_child(_pause_menu_button)

func _build_results_overlay() -> void:
	_results_overlay = ColorRect.new()
	_results_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_results_overlay.color = COLOR_DIMMER
	_results_overlay.visible = false
	_results_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_results_overlay)

	var center := CenterContainer.new()
	_results_overlay.add_child(center)
	_fit_to_view(center, Vector2(720.0, 420.0))

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(440.0, 0.0)
	var results_box := _make_box(COLOR_BG_SOLID, COLOR_GOLD, 2, 14, 28, 24)
	results_box.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	results_box.shadow_size = 20
	panel.add_theme_stylebox_override("panel", results_box)
	center.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)

	_results_title_label = Label.new()
	_results_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_results_title_label.add_theme_font_size_override("font_size", 30)
	column.add_child(_results_title_label)

	_results_reason_label = Label.new()
	_results_reason_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_results_reason_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_results_reason_label.add_theme_font_size_override("font_size", 14)
	_results_reason_label.add_theme_color_override("font_color", COLOR_TEXT_MUTED)
	column.add_child(_results_reason_label)

	var divider := ColorRect.new()
	divider.custom_minimum_size = Vector2(0.0, 1.0)
	divider.color = Color(COLOR_GOLD.r, COLOR_GOLD.g, COLOR_GOLD.b, 0.35)
	column.add_child(divider)

	_results_stats_box = VBoxContainer.new()
	_results_stats_box.add_theme_constant_override("separation", 8)
	column.add_child(_results_stats_box)

	_results_waiting_label = Label.new()
	_results_waiting_label.text = "Ожидание хоста..."
	_results_waiting_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_results_waiting_label.add_theme_font_size_override("font_size", 13)
	_results_waiting_label.add_theme_color_override("font_color", COLOR_TEXT_MUTED)
	_results_waiting_label.visible = false
	column.add_child(_results_waiting_label)

	_results_replay_button = _make_action_button("СЫГРАТЬ СНОВА", COLOR_GOLD, Color("1a2234"))
	_results_replay_button.pressed.connect(func() -> void:
		if _results_replay_cb.is_valid():
			_results_replay_cb.call()
	)
	column.add_child(_results_replay_button)

	var secondary_row := HBoxContainer.new()
	secondary_row.add_theme_constant_override("separation", 10)
	column.add_child(secondary_row)

	_results_lobby_button = _make_action_button("В ЛОББИ", COLOR_BORDER, COLOR_SURFACE)
	_results_lobby_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_results_lobby_button.pressed.connect(func() -> void:
		if _results_lobby_cb.is_valid():
			_results_lobby_cb.call()
	)
	secondary_row.add_child(_results_lobby_button)

	_results_menu_button = _make_action_button("ГЛАВНОЕ МЕНЮ", COLOR_BORDER, COLOR_BG)
	_results_menu_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_results_menu_button.pressed.connect(func() -> void:
		if _results_menu_cb.is_valid():
			_results_menu_cb.call()
	)
	secondary_row.add_child(_results_menu_button)

func _make_action_button(caption: String, border_color: Color, bg_color: Color) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0.0, 44.0)
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", COLOR_GOLD if border_color == COLOR_GOLD else COLOR_TEXT)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	var normal_box := _make_box(bg_color, border_color, 2 if border_color == COLOR_GOLD else 1, 8, 16, 10)
	var hover_box := _make_box(bg_color.lightened(0.12), COLOR_GOLD, 2, 8, 16, 10)
	button.add_theme_stylebox_override("normal", normal_box)
	button.add_theme_stylebox_override("hover", hover_box)
	button.add_theme_stylebox_override("pressed", normal_box)
	return button

func _make_box(bg_color: Color, border_color: Color, border_width: int, radius: int, pad_horizontal: int, pad_vertical: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg_color
	box.border_color = border_color
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(radius)
	box.content_margin_left = float(pad_horizontal)
	box.content_margin_right = float(pad_horizontal)
	box.content_margin_top = float(pad_vertical)
	box.content_margin_bottom = float(pad_vertical)
	return box
