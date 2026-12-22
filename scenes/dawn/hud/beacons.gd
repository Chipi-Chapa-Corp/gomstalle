extends Control

const DawnTheme := preload("res://theme/dawn/dawn_theme.gd")
const Night := preload("../night.gd")
const Map := preload("../clearing.gd")
const ACTIONS := preload("actions.svg")
const ORBIT := Vector2(0.35, 0.33)
const NEAR := 3.2

enum Sign { SEED = 7, LAMP = 8, DOOR = 11, CAGE = 12 }

class Beacon:
	var spot: Vector2
	var alpha: float
	var kind: Sign
	var onscreen: bool
	var heading: Vector2

var _beacons: Array[Beacon] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func point_out(night: Night, slot: int, lens: Camera3D) -> void:
	_beacons.clear()
	var local := night.actors[slot]
	if local.away():
		queue_redraw()
		return
	var hunter := slot == Night.TROLL
	if night.harvest.full():
		for exit in Map.EXITS:
			_mark(exit, 2.4, Sign.DOOR, local.pos, lens)
	elif not hunter and local.load > 0:
		_mark(Map.PLAZA, 3.0, Sign.LAMP, local.pos, lens)
	if not hunter and local.load == 0 and not night.harvest.full():
		var nearest := Vector2.INF
		for seed_at in night.harvest.loose:
			if local.pos.distance_to(seed_at) < local.pos.distance_to(nearest):
				nearest = seed_at
		if nearest.is_finite():
			_mark(nearest, 0.75, Sign.SEED, local.pos, lens)
	if not night.den.is_empty() if not hunter else not night.sack.is_empty() or night.lock > Night.LOCK_ALARM:
		_mark(Map.DEN, 1.9, Sign.CAGE, local.pos, lens)
	queue_redraw()

func _mark(at: Vector2, height: float, kind: Sign, from: Vector2, lens: Camera3D) -> void:
	var world := Map.point(at, height)
	var beacon := Beacon.new()
	beacon.kind = kind
	beacon.alpha = smoothstep(NEAR, NEAR + 2.0, from.distance_to(at))
	var center := size * 0.5
	var spot := lens.unproject_position(world)
	var behind := lens.is_position_behind(world)
	beacon.onscreen = not behind and ((spot - center) / (size * 0.44)).length_squared() < 1.0
	if beacon.onscreen:
		beacon.spot = spot
	else:
		var flat := lens.global_transform.affine_inverse() * world
		beacon.heading = Vector2(flat.x, flat.z if behind else -flat.y).normalized()
		if behind and absf(beacon.heading.y) < 0.35:
			beacon.heading = Vector2(signf(flat.x), 0.35).normalized()
		beacon.spot = center + beacon.heading * size * ORBIT
	_beacons.append(beacon)

func _draw() -> void:
	for beacon in _beacons:
		if beacon.alpha <= 0.0:
			continue
		var tone := DawnTheme.LEAF if beacon.kind == Sign.DOOR else DawnTheme.RED if beacon.kind == Sign.CAGE else DawnTheme.GOLD
		var radius := 19.0 if beacon.onscreen else 25.0
		draw_circle(beacon.spot + Vector2(0, 2), radius + 2.0, Color(DawnTheme.INK, 0.35 * beacon.alpha), true, -1, true)
		draw_circle(beacon.spot, radius, Color(DawnTheme.INK, 0.78 * beacon.alpha), true, -1, true)
		draw_circle(beacon.spot, radius, Color(tone, beacon.alpha), false, 2.0, true)
		var icon := Vector2.ONE * radius * 1.25
		var tint := Color(Color.WHITE if beacon.kind in [Sign.SEED, Sign.LAMP] else tone, beacon.alpha)
		draw_texture_rect_region(ACTIONS, Rect2(beacon.spot - icon * 0.5, icon), Rect2(beacon.kind * 128, 0, 128, 128), tint)
		var facing := beacon.heading if not beacon.onscreen else Vector2.DOWN
		var tip := beacon.spot + facing * (radius + 11.0)
		var root := beacon.spot + facing * (radius + 3.0)
		draw_colored_polygon(PackedVector2Array([tip, root + facing.orthogonal() * 7.0, root - facing.orthogonal() * 7.0]), Color(tone, beacon.alpha))
