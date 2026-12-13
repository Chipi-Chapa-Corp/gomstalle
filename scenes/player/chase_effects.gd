extends Node3D
class_name ChaseEffects

const STRIDE := 1.22
const PRINT_COUNT := 4
const STEP := preload("res://scenes/player/step.tscn")
const HunterMotion := preload("res://scenes/player/hunter_motion.gd")

@onready var player := get_parent() as CharacterBody3D
var _arc: MeshInstance3D
var _edge: ColorRect
var _prints: Array[MeshInstance3D] = []
var _previous_position: Vector3
var _distance := 0.0
var _next_print := 0

func _ready() -> void:
	name = "ChaseEffects"
	process_physics_priority = 1
	_previous_position = global_position
	if player.is_local_player():
		CastleAudio.listener = player
		_edge = ColorRect.new()
		_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_edge.material = ShaderMaterial.new()
		_edge.material.shader = preload("res://scenes/player/pulse.gdshader")
		_edge.hide()
		add_child(_edge)

func _physics_process(delta: float) -> void:
	var travel := global_position - _previous_position
	_previous_position = global_position
	travel.y = 0.0
	if _edge != null:
		_edge.visible = CastleAudio.pulse > 0.0 and not player.is_dead and GameState.can_player_act(player.peer_id)
		if _edge.visible:
			_edge.modulate.a = CastleAudio.pulse
	if not CastleAudio.can_perceive_motion(player):
		if visible:
			hide()
			_distance = 0.0
			player.movement_audio_player.stop()
			player.attack_audio_player.stop()
			for imprint in _prints:
				imprint.hide()
		return
	show()
	if player.is_hunter or _arc != null:
		_update_arc()
	for imprint in _prints:
		if imprint.visible:
			imprint.transparency = minf(1.0, imprint.transparency + delta * 1.85)
			if imprint.transparency == 1.0:
				imprint.hide()
	if player.anim_tree.get("parameters/IW/MovementState/blend_amount") < 0.55 \
		or player.anim_tree.get("parameters/IW/Falling_B/blend_amount") > 0.0 or travel.length_squared() > 9.0:
		_distance = 0.0
		return
	_distance += travel.length()
	if _distance >= STRIDE:
		_distance = fmod(_distance, STRIDE)
		_stamp(travel)

func _update_arc() -> void:
	var elapsed: float = (GameState.simulation_msec - player._attack_started_msec) * 0.001
	var progress: float = (elapsed - CharacterActions.ATTACK_STARTUP) / player.attack_time
	if progress < 0.0 or progress >= 1.0 or player.is_stunned or not player.is_hunter:
		if _arc != null:
			_arc.hide()
		return
	if _arc == null:
		var strip := PlaneMesh.new()
		strip.subdivide_width = 64
		strip.subdivide_depth = 8
		var material := ShaderMaterial.new()
		material.shader = preload("res://scenes/player/slash.gdshader")
		strip.material = material
		_arc = MeshInstance3D.new()
		_arc.name = "Sweep"
		_arc.mesh = strip
		_arc.custom_aabb = AABB(Vector3(-2.1, 0, -0.5), Vector3(4.2, 2.8, 2.9))
		_arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_arc)
	_arc.show()
	_arc.basis = player.model.basis.orthonormalized()
	_arc.set_instance_shader_parameter(&"outfit", player.looks.outfit_index)
	_arc.set_instance_shader_parameter(&"progress", progress)
	_arc.set_instance_shader_parameter(&"sweep", HunterMotion.swing(progress))

func _stamp(travel: Vector3) -> void:
	if _prints.size() < PRINT_COUNT:
		var instance := STEP.instantiate() as MeshInstance3D
		add_child(instance)
		_prints.append(instance)
	var imprint := _prints[_next_print]
	var side := 1.0 if _next_print % 2 == 0 else -1.0
	_next_print = (_next_print + 1) % PRINT_COUNT
	var facing := Basis.looking_at(travel, Vector3.UP, true)
	var offset := facing.x * side * 0.17 - facing.z * 0.22 + Vector3.UP * 0.035
	imprint.global_transform = Transform3D(facing.rotated(Vector3.UP, side * 0.12), global_position + offset)
	imprint.transparency = 0.0
	imprint.show()
	var dust := imprint.get_node("Dust") as CPUParticles3D
	dust.restart()
	dust.emitting = true
