extends Node

const CUES := [
	[0.08, "breath.ogg", -3, 0.9], [0.81, "step_armor_1.wav", -14, 0.78],
	[1.68, "breath_1.ogg", -7, 0.93], [2.83, "heartbeat.ogg", -7, 0.85],
	[3.46, "step_armor_3.wav", -13, 0.74], [4.23, "breath_2.ogg", -3, 1.07],
	[4.78, "dash.wav", -6, 1.08], [5.82, "roll.wav", -4, 0.94],
	[5.99, "swing_1.wav", -2, 0.87], [6.53, "land.wav", -6, 1.12],
	[7.02, "breath.ogg", -9, 1.05], [8.14, "slide.wav", -5, 0.97],
	[8.69, "vault_2.wav", -9, 0.89], [8.88, "step_armor_3.wav", -7, 0.83],
	[9.53, "breath_2.ogg", -9, 0.93], [10.78, "step_wood_3.wav", -9, 0.73],
	[11.36, "embers.ogg", -7, 0.88], [11.77, "step_wood_5.wav", -8, 0.7],
	[12.48, "step_cloth_1.wav", -10, 0.88], [13.26, "clock.ogg", -13, 0.74],
	[14.45, "step_wood_2.wav", -10, 0.81], [15.78, "step_cloth_0.wav", -9, 0.84],
	[16.48, "step_wood_3.wav", -7, 0.73], [17.36, "breath_1.ogg", -5, 1.04],
	[17.99, "dash_2.wav", -3, 0.87], [18.72, "jump.wav", -5, 1.07],
	[18.96, "vault.wav", -3, 0.95], [19.25, "siphon_1.wav", -4, 0.86],
	[19.59, "land_1.wav", -4, 0.82], [20.17, "roll_2.wav", -3, 0.86], [20.29, "swing_1.wav", -3, 0.96],
	[20.85, "land_2.wav", -4, 0.82], [21.24, "jump_1.wav", -3, 0.91],
	[21.56, "swing.wav", -2, 0.72], [21.76, "deposit_2.wav", -4, 0.89],
	[21.88, "siphon_2.wav", -5, 1.08], [22.3, "slide_1.wav", -7, 0.84],
	[22.74, "step_wood_0.wav", -8, 0.81], [23.19, "step_cloth_2.wav", -9, 0.87]
]
const STEPS := [5.03, 5.29, 5.54, 5.8, 6.61, 6.87, 7.12, 7.38, 7.63, 7.89, 8.15, 8.4, 14.46, 14.84, 15.18, 15.52, 15.86, 16.2, 16.54, 16.88, 17.22, 18.18, 18.43, 18.69, 19.82, 20.08, 21.02, 21.28]

var cue := 0
var step := 0

func _play(clip: String, level: float, pitch: float) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = load("res://assets/sounds/castle/" + clip)
	player.volume_db = level
	player.pitch_scale = pitch
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()

func follow(time: float, knight: Node3D) -> void:
	while cue < CUES.size() and time >= CUES[cue][0]:
		_play(CUES[cue][1], CUES[cue][2], CUES[cue][3])
		cue += 1
	if step >= STEPS.size() or time < STEPS[step]:
		return
	var quiet := time > 14.0 and time < 18.0
	var surface := "rug" if knight.position.z < -1.7 else "wood"
	_play("step_%s_%d.wav" % [surface, step % 6], -12 if quiet else -5, 0.97 + 0.03 * (step % 4))
	_play("step_armor_%d.wav" % (step % 4), -15 if quiet else -6, 0.95 + 0.06 * (step % 3))
	if not quiet:
		var print_node := preload("res://scenes/player/step.tscn").instantiate() as MeshInstance3D
		add_child(print_node)
		print_node.global_transform = knight.global_transform.translated_local(Vector3(-0.17 if step % 2 else 0.17, 0.035, -0.15))
		var dust: CPUParticles3D = print_node.get_node("Dust")
		dust.emitting = true
		var fade := print_node.create_tween()
		fade.tween_property(print_node, "transparency", 1.0, 0.55)
		fade.tween_callback(print_node.queue_free)
	step += 1
