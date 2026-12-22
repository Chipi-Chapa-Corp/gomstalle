extends SceneTree

const Night := preload("res://scenes/dawn/night.gd")
const HATS: Array[int] = [0, 1, 2, 3, 4, 0]

var _slot := 0
var _kind := 0
var _limit := 60.0
var _start := 0.0
var _seed := 7
var _game: Node

func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		var pair := argument.trim_prefix("--").split("=")
		match pair[0]:
			"slot":
				_slot = int(pair[1])
			"kind":
				_kind = int(pair[1])
			"limit":
				_limit = float(pair[1])
			"start":
				_start = float(pair[1])
			"seed":
				_seed = int(pair[1])
	_run.call_deferred()

func _run() -> void:
	_game = load("res://scenes/dawn/scene.tscn").instantiate()
	root.add_child(_game)
	await process_frame
	seed(_seed)
	var hats := HATS.duplicate()
	hats[Night.TROLL] = _kind
	_game._start(_slot, hats)
	_game.night.actors[_slot].bot = true
	while _game.night.elapsed < _start and not _game.night.outcome:
		_game.bots.think(_game.night, 1.0 / 60.0)
		_game.night.step(1.0 / 60.0)
	_game.grove.begin(_game.night, hats, _slot)
	process_frame.connect(_steer)
	while not _game.results and _game.night.elapsed < _start + _limit:
		await process_frame
	for frame in 45 * int(_game.results):
		await process_frame
	var night: Night = _game.night
	print("outcome %d at %.1f s, delivered %d, home %d, rescued %d" % [night.outcome, night.elapsed, night.harvest.delivered, night.home_count(), night.rescued])
	quit()

func _steer() -> void:
	var actor: Night.Actor = _game.night.actors[_slot]
	if actor.away() or not actor.face:
		return
	var heading := atan2(-actor.face.x, -actor.face.y)
	_game.yaw = lerp_angle(_game.yaw, heading, 1.0 - exp(-root.get_process_delta_time() * (9.0 if _slot == Night.TROLL else 2.6)))
