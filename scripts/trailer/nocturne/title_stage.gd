extends Node2D

const UI := preload("res://theme/castle/castle_theme.gd")
const FRAMES := 135
const SIZE := Vector2(1920, 1080)
const GOLD := Color("ffda91")

var veil := ShaderMaterial.new()
var caption := UI.display_font.duplicate() as FontVariation
var frame := -10

func _ready() -> void:
	CastleAudio.music.stop()
	var plate := ColorRect.new()
	veil.shader = preload("res://scripts/trailer/nocturne/filigree.gdshader")
	veil.set_shader_parameter("crest", UI.CREST)
	plate.material = veil
	plate.size = SIZE
	plate.show_behind_parent = true
	add_child(plate)
	caption.spacing_glyph = 7

func _process(_delta: float) -> void:
	if frame == 0:
		print("FILM_IN ", Engine.get_process_frames())
	if frame == FRAMES:
		set_process(false)
		await CastleAudio.shutdown()
		get_tree().quit()
		return
	veil.set_shader_parameter("seconds", maxf(0.0, frame / 60.0))
	queue_redraw()
	frame += 1

func _draw() -> void:
	var seconds := maxf(0.0, (frame - 1) / 60.0)
	var fade := 1.0 - smoothstep(2.04, 2.24, seconds)
	var glow := smoothstep(0.2, 0.56, seconds) * fade
	var baseline := 822.0 - glow * 10
	var tint := Color("fae3b9", glow)
	draw_string(caption, Vector2(0, baseline), "4–6 PLAYERS     ·     ONE HUNTER", HORIZONTAL_ALIGNMENT_CENTER, 1920, 39, tint)
	for direction in [-1, 1]:
		var origin := Vector2(960 + direction * 446, baseline - 12)
		draw_line(origin, origin + Vector2(direction * 137 * glow, 0), Color(GOLD, glow * 0.65), 1.2, true)
		draw_set_transform(origin, PI / 4)
		draw_rect(Rect2(-4, -4, 8, 8), Color(GOLD, glow))
		draw_set_transform(Vector2.ZERO)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8145
	for index in 215:
		var point := Vector2(rng.randf_range(-80, 2000), rng.randf_range(0, 1320))
		var radius := 0.5 + 2.7 * pow(rng.randf(), 4)
		point -= Vector2(20 * sin(seconds * 1.7 + index), 84.0 * seconds) * radius
		var alpha := fade * (0.32 + 0.3 * sin(seconds * 3.2 + index))
		alpha *= smoothstep(270, 790, point.distance_to(SIZE / 2))
		draw_circle(point, radius * 5, Color("f49e42", alpha * 0.08), true, -1, true)
		draw_circle(point, radius * 2.5, Color("ff8527", alpha * 0.22), true, -1, true)
		draw_circle(point, radius, Color(GOLD, alpha), true, -1, true)
