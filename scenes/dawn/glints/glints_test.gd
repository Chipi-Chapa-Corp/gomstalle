extends SceneTree

const Night := preload("../night.gd")
const Map := preload("../clearing.gd")
const STEP := 1.0 / 60.0

var game: Node
var failures := PackedStringArray()

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	game = load("res://scenes/dawn/scene.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	_start(0)
	var moths: MultiMeshInstance3D = game.grove.moths
	var local: Night.Actor = game.night.actors[0]
	var other: Night.Actor = game.night.actors[1]
	var patch := Map.THICKETS[0]
	local.pos = patch + Vector2(0, 5)
	other.pos = patch
	other.hidden = true
	_present(60.0)
	_expect(not moths.visible, "Moths gave away another gnome in the leaves")
	local.pos = patch + Vector2(0, Map.thicket_radius(0) - 0.05)
	local.face = Vector2.UP
	_present(60.0)
	_expect(moths.visible and moths.multimesh.visible_instance_count == 15, "Brushing a thicket raised no moths")
	for perch: Vector3 in moths.leaves_near(0, local.pos, local.face):
		_expect(Vector2(perch.x, perch.z).distance_to(local.pos) < 2.1, "Moth started away from the player")
		_expect(perch.y > 0.35 and perch.y < 1.35, "Moth started off the leaves")
	for thicket in Map.THICKETS.size():
		var inside := Map.THICKETS[thicket] + Vector2(0, Map.thicket_radius(thicket) - 0.05)
		_expect(moths.leaves_near(thicket, inside, Vector2.UP).size() == 15, "Thicket %d has no leaves for moths" % thicket)
	for tick in 240:
		_present(60.0)
	_expect(not moths.visible, "Moths kept rising while the gnome stood still")
	_expect(not game.grove.flare.visible, "Lens flare at night")
	_expect(not game.grove.petrify.visible, "Gnome saw the troll turning to stone")
	_present(1.0)
	_expect(game.grove.flare.visible, "No lens flare at sunrise")
	_expect(not game.grove.petrify.visible, "Gnome saw the troll turning to stone at sunrise")
	_start(Night.TROLL)
	game.night.actors[Night.TROLL].pos = patch
	_present(30.0)
	_expect(not moths.visible, "Moths rose under the troll's feet")
	_expect(not game.grove.petrify.visible, "Troll turned to stone too early")
	game.night.seconds = 1.0
	game._present(0.0)
	_expect(game.grove.petrify.visible, "Troll had no warning before sunrise")
	game.night.outcome = 1
	_present(0.0)
	_expect(not game.grove.petrify.visible, "Stone stayed over the victory shot")
	for failure in failures:
		push_error(failure)
	print("Glints failures ", failures.size())
	await root.get_node("CastleAudio").shutdown()
	quit(int(not failures.is_empty()))

func _start(slot: int) -> void:
	game.hunter = slot == Night.TROLL
	game.front.solo.emit()
	game.night.harvest.delivered = Night.Harvest.NEED
	for actor: Night.Actor in game.night.actors:
		actor.bot = false

func _present(seconds: float) -> void:
	game.night.seconds = seconds
	game._present(STEP)

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
