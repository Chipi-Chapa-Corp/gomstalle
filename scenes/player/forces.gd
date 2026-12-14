extends Node
class_name CharacterForces

const GHOST := preload("res://scenes/player/ghost.tres")
const CAPTURE_SECONDS := 0.65

var character: CharacterBody3D
var _living_material: Material
var _capture: Tween

func _init(node: CharacterBody3D) -> void:
	character = node

func handle(delta: float) -> void:
	var gravity_scale := 0.25 if character.movement.is_air_sliding else 1.0
	character.velocity.y -= character.gravity * gravity_scale * delta

	for collision_index in range(character.get_slide_collision_count()):
		var collision = character.get_slide_collision(collision_index)
		var collider = collision.get_collider()
		var normal = collision.get_normal()
		if collider != null and collider.is_in_group("stunning") and collider.get_can_stun(character, normal):
			var stun_time: float = collider.ally_stun_time if character.peer_id == GameState.hunter_peer_id else collider.enemy_stun_time
			character.request_stun(stun_time)
			collider.on_stun()

	if character.is_stunned or character.is_dead:
		character.velocity.x = 0.0
		character.velocity.z = 0.0

func set_dead(state: bool) -> void:
	if character.is_dead == state:
		return
	character.is_dead = state
	character.actions.cancel_attack()
	character.label.visible = not state and not character.is_local_player()
	var outfit := character.hider_parts.get_node("Outfit") as MeshInstance3D
	if state:
		_living_material = outfit.get_surface_override_material(0)
		character.is_concealed = false
		character.task_focus = null
		character.anim_tree.set("parameters/IW/Stun_OS/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
	outfit.set_surface_override_material(0, GHOST if state else _living_material)
	if _capture:
		_capture.kill()
		_capture = null
	if state:
		outfit.set_instance_shader_parameter(&"capture_phase", 0.0)
		_capture = outfit.create_tween()
		_capture.tween_method(func(phase: float): outfit.set_instance_shader_parameter(&"capture_phase", phase), 0.0, 1.0, CAPTURE_SECONDS)
	else:
		outfit.set_instance_shader_parameter(&"capture_phase", 1.0)
